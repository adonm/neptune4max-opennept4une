#!/usr/bin/env bash
# uStreamer USB webcam launcher tuned for RK3328 (ZNP-K1-V2.0) stability.
# Uses --slowdown (<=1 fps when idle) + 8 fps active cap to cut xhci-hcd IRQ
# load by >3x (~1550/s -> ~490/s) and prevent USB bus lockups during prints.
set -euo pipefail

DEV=""
for cand in /dev/v4l/by-id/*-video-index0; do
    if [ -e "$cand" ]; then
        DEV="$cand"
        break
    fi
done

if [ -z "$DEV" ]; then
    echo "No USB webcam found in /dev/v4l/by-id/*-video-index0; waiting..." >&2
    sleep 5
    exit 1
fi

exec /usr/bin/ustreamer \
    --device="$DEV" \
    --host=127.0.0.1 \
    --port=8080 \
    --format=MJPEG \
    --resolution=1280x720 \
    --desired-fps=8 \
    --slowdown \
    --buffers=3 \
    --workers=1 \
    --device-timeout=5 \
    --drop-same-frames=30
