#!/usr/bin/env python3
"""
Release a version: open the pull request to master, push the tag, then create
the GitHub release.
Pushing the tag makes the CI publish to CurseForge.

USAGE
-----
    python3 release.py 3.4.0 94d4d66
    python3 release.py 3.4.0 94d4d66 --dry-run

Running it again after a failure resumes where it stopped.
Requires git and an authenticated GitHub CLI (gh).
"""

import argparse
import re
import subprocess

from deploy import ADDONS, REPO_ROOT, resolve_commit

TAG_PATTERN = re.compile(r"(\d+)\.(\d+)\.(\d+)")


def run(*command: str, check: bool = True) -> subprocess.CompletedProcess:
    result = subprocess.run(command, cwd=REPO_ROOT, capture_output=True, text=True)
    if check and result.returncode != 0:
        raise SystemExit(f"❌ {' '.join(command[:3])} failed: {result.stderr.strip()}")
    return result


def is_ancestor(commit: str, branch: str) -> bool:
    return run("git", "merge-base", "--is-ancestor", commit, branch, check=False).returncode == 0


def toc_version(commit: str, addon: str) -> str:
    toc = run("git", "show", f"{commit}:{ADDONS[addon]['toc']}").stdout
    match = re.search(r"^## Version:\s*(\S+)", toc, re.MULTILINE)
    return match.group(1) if match else "?"


def as_numbers(tag: str) -> tuple:
    return tuple(int(part) for part in tag.split("."))


def previous_tag(tag: str) -> str:
    """Latest released tag, which must be lower than the new one."""
    tags = [t for t in run("git", "tag").stdout.split() if TAG_PATTERN.fullmatch(t) and t != tag]
    latest = max(tags, key=as_numbers)
    if as_numbers(latest) > as_numbers(tag):
        raise SystemExit(f"❌ {tag} is older than the released {latest}")
    return latest


def tagged_commit(tag: str) -> str:
    result = run("git", "rev-parse", "--verify", "--quiet", f"refs/tags/{tag}^{{commit}}", check=False)
    return result.stdout.strip()


def main() -> None:
    parser = argparse.ArgumentParser(description="Tag a release and open its pull request to master")
    parser.add_argument("tag", help="major.minor.fix, equal to the GearHelper .toc version")
    parser.add_argument("commit", help="commit of develop to release")
    parser.add_argument("--dry-run", action="store_true", help="check everything, change nothing")
    args = parser.parse_args()

    match = TAG_PATTERN.fullmatch(args.tag)
    if not match:
        raise SystemExit("❌ The tag must be major.minor.fix")
    tag = ".".join(match.groups())

    run("git", "fetch", "--quiet", "--tags", "origin")
    commit = resolve_commit(args.commit)
    if not is_ancestor(commit, "origin/develop"):
        raise SystemExit("❌ This commit is not on origin/develop")
    if toc_version(commit, "GearHelper") != tag:
        raise SystemExit(f"❌ GearHelper.toc says {toc_version(commit, 'GearHelper')} at this commit, not {tag}")
    existing = tagged_commit(tag)
    if existing and existing != commit:
        raise SystemExit(f"❌ {tag} already exists on another commit ({existing[:7]})")

    previous_tag(tag)  # refuses a tag older than the released ones
    # Same base as the CI: the closest tag in the history of the commit
    previous = run("git", "describe", "--tags", "--abbrev=0", f"{commit}^").stdout.strip()
    published = [
        f"{addon} {toc_version(commit, addon)}"
        for addon, config in ADDONS.items()
        if run("git", "diff", "--quiet", previous, commit, "--", config["root"], check=False).returncode == 1
    ]
    print(f"Release {tag} from {commit[:7]} (previous: {previous})")
    print(f"Will publish: {', '.join(published) or 'nothing'}")

    if args.dry_run:
        print("Dry run: nothing changed.")
        return
    if input(f"Type {tag} to publish on CurseForge: ").strip() != tag:
        raise SystemExit("Cancelled.")

    # The pull request comes first: if it fails, nothing has been published
    branch = f"release/{tag}"
    if is_ancestor(commit, "origin/master"):
        print("master already contains this commit, no pull request needed.")
    else:
        run("git", "push", "origin", f"{commit}:refs/heads/{branch}")
        opened = run("gh", "pr", "list", "--head", branch, "--base", "master", "--json", "url", "--jq", ".[].url")
        url = opened.stdout.strip() or run(
            "gh", "pr", "create", "--base", "master", "--head", branch,
            "--title", f"Release {tag}", "--body", f"Publishes: {', '.join(published)}",
        ).stdout.strip()
        print(f"Pull request: {url}")

    if not existing:
        run("git", "tag", "-a", tag, "-m", tag, commit)
    run("git", "push", "origin", f"refs/tags/{tag}")
    if run("gh", "release", "view", tag, check=False).returncode != 0:
        run("gh", "release", "create", tag, "--verify-tag", "--title", f"GearHelper {tag}",
            "--generate-notes", "--notes-start-tag", previous)
    print(f"✅ Tag {tag} pushed. Follow the publication in the GitHub Actions tab.")


if __name__ == "__main__":
    main()
