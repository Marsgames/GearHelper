#!/usr/bin/env bash
# deploy.sh — Upload GearHelper addons to CurseForge
#
# Required env vars:
#   CF_PUBLIC_API_TOKEN      — your CurseForge API token
#   CF_PROJECT_ID_GEARHELPER — CurseForge project ID for GearHelper
#   CF_PROJECT_ID_GH_SOCIAL  — CurseForge project ID for GH_Social
#   CF_PROJECT_ID_GH_UTILS   — CurseForge project ID for GH_Utils
#
# Usage:
#   ./deploy.sh                        # upload all addons
#   ./deploy.sh --addon GearHelper     # upload one addon
#   ./deploy.sh --dry-run              # dry run (no upload)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

exec python3 "$SCRIPT_DIR/deploy.py" "$@"
