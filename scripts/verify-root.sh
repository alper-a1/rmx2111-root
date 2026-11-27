#!/usr/bin/env bash
# Read-only root verification for the Realme 7 5G (RMX2111).
#
# Usage: scripts/verify-root.sh [logfile]
#
# Preconditions: phone booted, USB debugging authorized. Writes nothing to the
# phone. Set EXPECTED_BOOT_SHA to compare the running 32 MiB boot partition
# against the Magisk image you flashed.
#
# Exit codes: 0 root verified (uid=0), 2 no authorized adb device,
#             3 device visible but no root.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="$(cd "$here/.." && pwd)"
stamp="$(date +%Y-%m-%d-%H%M%S)"
log="${1:-$repo/logs/root-verify-$stamp.log}"
mkdir -p "$(dirname "$log")"
exec > >(tee -a "$log") 2>&1

expected_boot="${EXPECTED_BOOT_SHA:-}"

section() { printf '\n===== %s =====\n' "$*"; }
adb_() { timeout 25 adb "$@" 2>&1; }

section "host"
date -Is
printf 'repo: %s\nlog:  %s\n' "$repo" "$log"

if ! command -v adb >/dev/null 2>&1; then
    echo "adb not found" >&2
    exit 2
fi

section "adb devices"
adb_ devices -l
state="$(timeout 10 adb get-state 2>/dev/null | tr -d '\r')"
if [ "$state" != "device" ]; then
    printf '\nRESULT: no authorized adb device (state=%s)\n' "${state:-none}"
    exit 2
fi

section "device properties"
for prop in \
    ro.product.model ro.product.device ro.build.display.id \
    ro.build.version.release ro.build.version.security_patch \
    ro.boot.flash.locked ro.boot.verifiedbootstate ro.boot.veritymode \
    ro.boot.slot_suffix ro.secure ro.debuggable ro.build.type \
    ro.boot.hardware ro.vendor.oplus.regionmark; do
    printf '%-34s %s\n' "$prop" \
        "$(timeout 10 adb shell getprop "$prop" 2>/dev/null | tr -d '\r')"
done

section "magisk presence"
adb_ shell 'ps -A 2>/dev/null | grep -i magisk' | tr -d '\r'
adb_ shell 'ls -ld /debug_ramdisk /data/adb /data/adb/magisk 2>&1' | tr -d '\r'
adb_ shell 'ls -l /product/bin/su /debug_ramdisk/su 2>&1' | tr -d '\r'
adb_ shell 'command -v su 2>&1' | tr -d '\r'

section "magisk app"
adb_ shell 'pm list packages 2>/dev/null | grep -i magisk' | tr -d '\r'
adb_ shell 'dumpsys package com.topjohnwu.magisk 2>/dev/null' \
    | grep -E 'versionName|versionCode|firstInstallTime' | tr -d '\r'

section "root: su -c id"
root_out="$(timeout 30 adb shell 'su -c id' 2>&1 | tr -d '\r')"
printf '%s\n' "$root_out"

if printf '%s' "$root_out" | grep -q 'uid=0(root)'; then
    section "privileged checks"
    adb_ shell 'su -c "id; getenforce; /debug_ramdisk/magisk -v"'
    adb_ shell 'su -c "ls /data/adb/magisk | head -20"'

    section "running boot image (32 MiB)"
    boot_sha="$(timeout 25 adb shell \
        'su -c "dd if=/dev/block/by-name/boot bs=1M count=32 2>/dev/null | sha256sum"' \
        | tr -d '\r' | awk '{print $1}')"
    printf 'running boot sha256: %s\n' "$boot_sha"
    if [ -n "$expected_boot" ]; then
        printf 'expected boot sha256: %s\n' "$expected_boot"
        if [ "$boot_sha" = "$expected_boot" ]; then
            echo "boot image matches the flashed image"
        else
            echo "WARNING: boot image does NOT match EXPECTED_BOOT_SHA"
        fi
    else
        echo "Set EXPECTED_BOOT_SHA to compare with the image you flashed."
    fi

    section "RESULT"
    echo "ROOT VERIFIED: su returned uid=0"
    exit 0
fi

section "RESULT"
echo "DEVICE VISIBLE, ROOT NOT VERIFIED"
echo "Next: install the Magisk app, accept 'Requires additional setup', grant"
echo "Shell in Superuser -> '+', then re-run this script. Do not flash more"
echo "images until the failure mode is understood."
exit 3
