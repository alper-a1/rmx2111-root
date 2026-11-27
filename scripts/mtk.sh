#!/usr/bin/env bash
# Run mtkclient in the privileged container.
#
# Usage: scripts/mtk.sh printgpt --loader /da/DA_BR_MT6853.bin
#
# The container is privileged because it needs raw USB and a vendor-scoped
# /sys write (cdc_acm unbind). It never unbinds usbhid or another vendor.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/.." && pwd)"
image="${MTK_IMAGE:-rmx2111-mtk}"
work="${MTK_WORK:-$repo/work}"
da="${MTK_DA:-$repo/da}"

mkdir -p "$work" "$da"

if ! docker image inspect "$image" >/dev/null 2>&1; then
    echo "Container image '$image' missing; run scripts/build-container.sh" >&2
    exit 1
fi

exec docker run --rm -i --privileged \
    -v /dev/bus/usb:/dev/bus/usb \
    -v /sys:/sys:rw \
    -v "$work":/work \
    -v "$da":/da:ro \
    -w /work \
    "$image" "$@"
