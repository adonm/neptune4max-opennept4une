#!/usr/bin/env bash
# Apply RK3328 (ZNP-K1-V2.0) host stability & webcam hardening to OpenNept4une:
#  1. Installs low-IRQ ustreamer webcam launcher (--slowdown, 8 fps, 3 buffers)
#  2. Disables noisy Debian background timers that hammer eMMC/RAM mid-print
# Usage: ./scripts/harden-host.sh [user@host]
set -euo pipefail

TARGET="${1:-mks@192.168.8.124}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> Uploading hardened webcam launcher & service to ${TARGET}..."
scp "$ROOT/host/start-webcam.sh" "$ROOT/host/ustreamer.service" "${TARGET}:/tmp/"

ssh -t "$TARGET" '
set -euo pipefail
sudo mv /tmp/start-webcam.sh /usr/local/bin/start-webcam.sh
sudo chmod +x /usr/local/bin/start-webcam.sh
sudo chown root:root /usr/local/bin/start-webcam.sh

sudo mv /tmp/ustreamer.service /etc/systemd/system/ustreamer.service
sudo chown root:root /etc/systemd/system/ustreamer.service
sudo systemctl daemon-reload
sudo systemctl enable --now ustreamer.service
sudo systemctl restart ustreamer.service

echo "==> Disabling noisy background maintenance timers..."
sudo systemctl disable --now \
    apt-daily.timer \
    apt-daily-upgrade.timer \
    man-db.timer \
    dpkg-db-backup.timer \
    e2scrub_all.timer 2>/dev/null || true

echo "==> Done! Active timers:"
systemctl list-timers --no-pager
'
