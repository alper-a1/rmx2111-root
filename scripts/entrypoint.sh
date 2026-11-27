#!/bin/sh
# Container entrypoint: start the vendor-scoped cdc_acm unbinder, then mtkclient.
# /sys must be mounted read-write for the unbinder; see scripts/mtk.sh.
/usr/local/bin/unbind-cdc-acm.sh >/dev/null 2>&1 &
exec /venv/bin/python /opt/mtkclient/mtk.py "$@"
