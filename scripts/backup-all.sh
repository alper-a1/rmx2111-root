#!/usr/bin/env bash
# Back up all 59 non-userdata GPT partitions in one DA session.
#
# Usage: scripts/backup-all.sh [output-dir-under-work]
#
# This intentionally uses one batch `r` command. Do NOT use `rl` into a new
# directory during a live DA session: the connection code looks for `.state` in
# the output directory and desynchronises the session.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/.." && pwd)"
out="${1:-stock-backup}"

case "$out" in
    /*) echo "output must be relative to work/, e.g. stock-backup" >&2; exit 2 ;;
esac

mkdir -p "$repo/work/$out"
mapfile -t parts < "$here/partitions.txt"
if [ "${#parts[@]}" -eq 0 ]; then
    echo "no partitions in $here/partitions.txt" >&2
    exit 2
fi

names="$(IFS=,; echo "${parts[*]}")"
files=()
for p in "${parts[@]}"; do
    files+=("$out/$p.bin")
done
files="$(IFS=,; echo "${files[*]}")"

echo "Backing up ${#parts[@]} partitions to work/$out (about 10.5 GB)."
echo "Inspect the output: every partition must report success before trusting"
echo "these files. Compare every size with your printgpt output afterwards."
"$here/watch-preloader.sh" 900 r "$names" "$files" --loader /da/DA_BR_MT6853.bin

echo "Hashing..."
( cd "$repo/work/$out" && sha256sum ./*.bin > SHA256SUMS )

echo "Done. Keep these files offline: they contain IMEI/calibration data."
echo "Never upload them."
