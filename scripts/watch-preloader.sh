#!/usr/bin/env bash
# Wait for the OPLUS preloader (22d9:0006), then run mtkclient once.
#
# Usage: scripts/watch-preloader.sh [seconds] <mtkclient args...>
#   scripts/watch-preloader.sh 300 printgpt --loader /da/DA_BR_MT6853.bin
#
# Start this first, then power off the phone, hold Vol-Up + Vol-Down + Power,
# and plug in USB. The container starts as soon as the preloader enumerates.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

secs="${1:-300}"
shift || true
if [ "$#" -eq 0 ]; then
    echo "usage: $0 [seconds] <mtkclient args...>" >&2
    exit 2
fi
if ! command -v lsusb >/dev/null 2>&1; then
    echo "lsusb not found; install usbutils" >&2
    exit 2
fi

echo "Power off the phone, hold Volume Up + Volume Down + Power, then plug in USB."
echo "Watching for 22d9:0006 for ${secs}s ..."
deadline=$((SECONDS + secs))
while (( SECONDS < deadline )); do
    if lsusb -d 22d9:0006 >/dev/null 2>&1; then
        echo "preloader detected; starting mtkclient"
        exec "$here/mtk.sh" "$@"
    fi
    sleep 0.05
done
echo "timed out without seeing 22d9:0006" >&2
exit 1
