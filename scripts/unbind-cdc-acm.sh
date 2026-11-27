#!/bin/sh
# Detach ONLY the cdc_acm driver from MediaTek/OPPO USB devices (VID 22d9 or 0e8d).
# Never touches usbhid, never touches any other vendor's device.
# Set DRY_RUN=1 to print intended actions without writing.
while :; do
    for vidfile in /sys/bus/usb/devices/*/idVendor; do
        [ -e "$vidfile" ] || continue
        vid=$(cat "$vidfile" 2>/dev/null)
        case "$vid" in
            22d9|0e8d) ;;
            *) continue ;;
        esac
        devdir=$(dirname "$vidfile")
        for itf in "$devdir"/*:*; do
            [ -e "$itf" ] || continue
            [ -e "$itf/driver" ] || continue
            drv=$(basename "$(readlink -f "$itf/driver" 2>/dev/null)" 2>/dev/null)
            [ "$drv" = "cdc_acm" ] || continue
            name=$(basename "$itf")
            if [ "${DRY_RUN:-0}" = "1" ]; then
                echo "would unbind $name from cdc_acm"
            else
                printf '%s' "$name" > "/sys/bus/usb/drivers/cdc_acm/unbind" 2>/dev/null
            fi
        done
    done
    sleep 0.02
done
