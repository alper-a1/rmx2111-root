#!/usr/bin/env bash
# Build the mtkclient container image. Run once, from anywhere.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/.." && pwd)"
image="${MTK_IMAGE:-rmx2111-mtk}"
exec docker build -t "$image" -f "$repo/scripts/Dockerfile" "$repo"
