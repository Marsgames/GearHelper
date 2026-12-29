#!/usr/bin/env python3
"""
CurseForge uploader for GearHelper (mono-repo).

Packages and uploads one or more addons from this mono-repo to CurseForge.

USAGE
-----
Upload all addons:
    python deploy.py

Upload a specific addon:
    python deploy.py --addon GearHelper
    python deploy.py --addon GH_Social
    python deploy.py --addon GH_Utils

Dry-run (builds zips, prints what would be uploaded, no HTTP call):
    python deploy.py --dry-run

Skip addons unchanged since a tag or commit:
    python deploy.py --since 3.3.18

Check the token and game versions only (uploads nothing):
    python deploy.py --check

CF_API_KEY (or CF_PUBLIC_API_TOKEN) must be set as an environment variable.
Project IDs (hardcodés dans ADDONS, overridables via env vars) :
  GearHelper  : 101055   (CF_PROJECT_ID_GEARHELPER)
  GH_Utils    : 948634   (CF_PROJECT_ID_GH_UTILS)
  GH_Social   : 1623680  (CF_PROJECT_ID_GH_SOCIAL)
"""

import argparse
import io
import json
import os
import re
import ssl
import subprocess
import tempfile
import urllib.error
import urllib.request
import zipfile

# ── SSL ───────────────────────────────────────────────────────────────────────

def _ssl_ctx() -> ssl.SSLContext:
    try:
        import certifi
        return ssl.create_default_context(cafile=certifi.where())
    except ImportError:
        pass
    if os.path.exists("/etc/ssl/cert.pem"):
        return ssl.create_default_context(cafile="/etc/ssl/cert.pem")
    return ssl.create_default_context()

_SSL_CTX = _ssl_ctx()

# ── Constants ─────────────────────────────────────────────────────────────────

CF_BASE_URL = "https://wow.curseforge.com"
CF_GAME_VERSION_TYPE_RETAIL = 517

# CurseForge project IDs — set via env vars or edit here
ADDONS = {
    "GearHelper": {
        "toc":        "GearHelper/GearHelper.toc",
        "root":       "GearHelper",
        "cf_project": int(os.environ.get("CF_PROJECT_ID_GEARHELPER", "101055")),
    },
    "GH_Utils": {
        "toc":        "GH_Utils/GH_Utils.toc",
        "root":       "GH_Utils",
        "cf_project": int(os.environ.get("CF_PROJECT_ID_GH_UTILS", "948634")),
    },
    "GH_Social": {
        "toc":        "GH_Social/GH_Social.toc",
        "root":       "GH_Social",
        "cf_project": int(os.environ.get("CF_PROJECT_ID_GH_SOCIAL", "1623680")),
    },
}

REPO_ROOT = os.path.dirname(os.path.abspath(__file__))

# ── Token ─────────────────────────────────────────────────────────────────────

def _cf_token() -> str:
    token = os.environ.get("CF_API_KEY") or os.environ.get("CF_PUBLIC_API_TOKEN")
    if not token:
        raise RuntimeError(
            "CF_API_KEY not set.\n"
            "  export CF_API_KEY=your_token_here"
        )
    return token

# ── .toc helpers ──────────────────────────────────────────────────────────────

def _read_toc_field(toc_path: str, field: str) -> str:
    with open(toc_path) as f:
        for line in f:
            m = re.match(rf"##\s+{field}:\s+(.+)", line.strip())
            if m:
                return m.group(1).strip()
    raise RuntimeError(f"Field '{field}' not found in {toc_path}")

def _read_interfaces(toc_path: str) -> list:
    """'## Interface: 120107, 120200' -> [120107, 120200]"""
    return [int(v) for v in _read_toc_field(toc_path, "Interface").split(",")]

def _interface_to_semver(interface: int) -> str:
    major = interface // 10000
    minor = (interface % 10000) // 100
    patch = interface % 100
    return f"{major}.{minor}.{patch}"

# ── Game version lookup ────────────────────────────────────────────────────────

def _fetch_game_version_ids(token: str, interface: int) -> list:
    url = f"{CF_BASE_URL}/api/game/versions"
    req = urllib.request.Request(
        url, headers={"X-Api-Token": token, "Accept": "application/json"}
    )
    try:
        with urllib.request.urlopen(req, timeout=10, context=_SSL_CTX) as resp:
            versions = json.loads(resp.read())
    except urllib.error.HTTPError as e:
        body = e.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"CurseForge game/versions API — HTTP {e.code}: {body}")

    target = _interface_to_semver(interface)
    retail = [v for v in versions if v.get("gameVersionTypeID") == CF_GAME_VERSION_TYPE_RETAIL]
    exact  = [v for v in retail if v.get("name") == target]
    if exact:
        return [exact[0]["id"]]
    if retail:
        latest = retail[-1]
        print(f"  ⚠️  No exact match for {target}, using latest: {latest['name']}")
        return [latest["id"]]
    raise RuntimeError(f"No CurseForge game version found for interface {interfaces} ({target})")

def _fetch_all_game_version_ids(token: str, interfaces: list) -> list:
    ids = [i for interface in interfaces for i in _fetch_game_version_ids(token, interface)]
    return list(dict.fromkeys(ids))

# ── Externals ─────────────────────────────────────────────────────────────────
# The CurseForge upload API does not run the packager: libraries listed in
# .pkgmeta have to be fetched and zipped here.

def _read_externals(addon_root: str) -> dict:
    externals, inside = {}, False
    with open(os.path.join(addon_root, ".pkgmeta")) as f:
        for line in f:
            if not line.startswith((" ", "\t")):
                inside = line.strip() == "externals:"
            elif inside and line.strip():
                path, url = line.strip().split(": ", 1)
                externals[path] = url.strip()
    return externals

def _fetch_external(url: str, destination: str) -> None:
    if url.startswith("https://repos.wowace.com/"):
        command = ["svn", "export", "--quiet", url, destination]
    else:
        command = ["git", "clone", "--quiet", "--depth", "1", url, destination]
    subprocess.run(command, check=True)

def _check_loaded_files(zf: zipfile.ZipFile, addon_name: str) -> None:
    """Fail if the .toc or embeds.xml loads a file that is not in the zip."""
    present = set(zf.namelist())
    toc = zf.read(f"{addon_name}/{addon_name}.toc").decode("utf-8")
    loaded = [line.strip() for line in toc.splitlines() if line.strip() and not line.startswith("#")]
    embeds = f"{addon_name}/embeds.xml"
    if embeds in present:
        content = re.sub(r"<!--.*?-->", "", zf.read(embeds).decode("utf-8"), flags=re.DOTALL)
        loaded += re.findall(r'<(?:Script|Include) file="([^"]+)"', content)

    missing = [path for path in loaded if f"{addon_name}/{path.replace(chr(92), '/')}" not in present]
    if missing:
        raise RuntimeError(f"Files loaded by the addon but not packaged: {', '.join(missing)}")

# ── Zip builder ───────────────────────────────────────────────────────────────

_IGNORED = {".git", ".github", ".vscode", ".gitattributes", ".gitignore",
            ".luacheckrc", "README.md", "ROADMAP.md", "deploy.py", "deploy.sh", "release.py", "tests",
            "__pycache__", ".pkgmeta", ".DS_Store", "Scraper"}

def _should_ignore(name: str) -> bool:
    return name in _IGNORED or name.endswith((".orig", ".zip", ".tar.gz"))

def _add_dir_to_zip(zf: zipfile.ZipFile, src_dir: str, zip_prefix: str) -> None:
    for entry in sorted(os.listdir(src_dir)):
        if _should_ignore(entry):
            continue
        src_path  = os.path.join(src_dir, entry)
        zip_path  = f"{zip_prefix}/{entry}"
        if os.path.isdir(src_path):
            _add_dir_to_zip(zf, src_path, zip_path)
        else:
            zf.write(src_path, zip_path)

def _build_zip(addon_name: str, addon_root: str) -> bytes:
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as zf:
        _add_dir_to_zip(zf, addon_root, addon_name)
        # A local Libs/ (dev environment) wins over the download
        if not os.path.isdir(os.path.join(addon_root, "Libs")):
            with tempfile.TemporaryDirectory() as workdir:
                for index, (path, url) in enumerate(_read_externals(addon_root).items()):
                    print(f"  📚 Fetching {path}")
                    destination = os.path.join(workdir, str(index))
                    _fetch_external(url, destination)
                    _add_dir_to_zip(zf, destination, f"{addon_name}/{path}")
    with zipfile.ZipFile(buf) as zf:
        _check_loaded_files(zf, addon_name)
    return buf.getvalue()

# ── Upload ────────────────────────────────────────────────────────────────────

def upload_addon(addon_name: str, dry_run: bool = False) -> str:
    cfg        = ADDONS[addon_name]
    toc_path   = os.path.join(REPO_ROOT, cfg["toc"])
    addon_root = os.path.join(REPO_ROOT, cfg["root"])
    project_id = cfg["cf_project"]

    if project_id == 0:
        env_var = f"CF_PROJECT_ID_{addon_name.upper().replace('-', '_')}"
        print(f"\n⏭️  [{addon_name}] Skipped — no CurseForge project ID set (export {env_var}=your_project_id)")
        return "skipped"

    token     = _cf_token()
    interfaces = _read_interfaces(toc_path)
    version   = _read_toc_field(toc_path, "Version")

    print(f"\n📦 [{addon_name}] v{version} — interface {interfaces}")
    if dry_run:
        game_version_ids = ["(skipped in dry-run)"]
    else:
        print(f"  Fetching CurseForge game version IDs...")
        game_version_ids = _fetch_all_game_version_ids(token, interfaces)

    print(f"  Building zip...")
    zip_bytes = _build_zip(addon_name, addon_root)
    print(f"  Zip size: {len(zip_bytes) / 1024:.1f} KB")

    metadata = {
        "changelog":     f"Version {version}",
        "changelogType": "text",
        "displayName":   f"{addon_name} {version}",
        "gameVersions":  game_version_ids,
        "releaseType":   "release",
    }

    if dry_run:
        print(f"  [dry-run] Would POST to project {project_id} with: {metadata}")
        return "dry-run"

    boundary = "----GearHelperBoundary9z2m"
    body = (
        f"--{boundary}\r\n"
        f'Content-Disposition: form-data; name="metadata"\r\n'
        f"Content-Type: application/json\r\n\r\n"
        f"{json.dumps(metadata)}\r\n"
        f"--{boundary}\r\n"
        f'Content-Disposition: form-data; name="file"; filename="{addon_name}-{version}.zip"\r\n'
        f"Content-Type: application/zip\r\n\r\n"
    ).encode() + zip_bytes + f"\r\n--{boundary}--\r\n".encode()

    url = f"{CF_BASE_URL}/api/projects/{project_id}/upload-file"
    req = urllib.request.Request(
        url, data=body,
        headers={
            "X-Api-Token":  token,
            "Content-Type": f"multipart/form-data; boundary={boundary}",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=30, context=_SSL_CTX) as resp:
        result = json.loads(resp.read())

    file_id = str(result.get("id", "?"))
    print(f"  ✅ Uploaded — CurseForge file ID: {file_id}")
    return file_id

# ── Checks ────────────────────────────────────────────────────────────────────

def resolve_commit(ref: str) -> str:
    """Validate a tag or commit name and return its SHA, so user input never reaches git diff."""
    # A leading "-" would be read by git as an option
    if not re.fullmatch(r"[A-Za-z0-9_][A-Za-z0-9_./~^-]*", ref):
        raise SystemExit(f"❌ Invalid git reference: {ref!r}")
    result = subprocess.run(
        ["git", "-C", REPO_ROOT, "rev-parse", "--verify", "--quiet", "--end-of-options", f"{ref}^{{commit}}"],
        capture_output=True, text=True,
    )
    if result.returncode != 0:
        raise SystemExit(f"❌ Unknown git reference: {ref!r}")
    return result.stdout.strip()

def changed_since(addon_name: str, commit: str) -> bool:
    result = subprocess.run(
        ["git", "-C", REPO_ROOT, "diff", "--quiet", commit, "--", ADDONS[addon_name]["root"]]
    )
    if result.returncode not in (0, 1):
        raise SystemExit(f"❌ git diff against {commit} failed")
    return result.returncode == 1

def check(addon_name: str) -> None:
    toc_path  = os.path.join(REPO_ROOT, ADDONS[addon_name]["toc"])
    interfaces = _read_interfaces(toc_path)
    ids = _fetch_all_game_version_ids(_cf_token(), interfaces)
    print(f"✅ [{addon_name}] token accepted — interface {interfaces}, game versions: {ids}")

# ── CLI ───────────────────────────────────────────────────────────────────────

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Upload GearHelper addons to CurseForge")
    parser.add_argument("--addon",   default=None, choices=list(ADDONS.keys()),
                        help="Addon to upload (default: all)")
    parser.add_argument("--dry-run", action="store_true",
                        help="Build zips and print metadata without uploading")
    parser.add_argument("--check",   action="store_true",
                        help="Test the token and game versions without uploading")
    parser.add_argument("--since",   default=None, metavar="REF",
                        help="Skip addons unchanged since this tag or commit")
    parser.add_argument("--tag",     default=None,
                        help="Release tag: must match the GearHelper .toc version")
    args = parser.parse_args()

    if args.tag:
        version = _read_toc_field(os.path.join(REPO_ROOT, ADDONS["GearHelper"]["toc"]), "Version")
        if args.tag != version:
            raise SystemExit(f"❌ Tag {args.tag} does not match GearHelper version {version}")

    targets = [args.addon] if args.addon else list(ADDONS.keys())
    if args.since:
        commit = resolve_commit(args.since)
        targets = [name for name in targets if changed_since(name, commit)]
        print(f"Changed since {args.since}: {', '.join(targets) or 'nothing'}")
    errors  = []

    for name in targets:
        try:
            if args.check:
                check(name)
                continue
            result = upload_addon(name, dry_run=args.dry_run)
            if result == "skipped":
                continue
        except Exception as e:
            print(f"\n❌ [{name}] {e}")
            errors.append(name)

    if errors:
        print(f"\n❌ Failed: {', '.join(errors)}")
        raise SystemExit(1)
    else:
        print("\n✅ All done.")
