#!/usr/bin/env bash
# Deploy OrcaSlicer frontend bundle + Klipper user_settings.cfg to a Neptune 4 Max running OpenNept4une.
# Usage: ./scripts/deploy-to-printer.sh [user@host]
set -euo pipefail

TARGET="${1:-mks@192.168.8.124}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "==> Packaging Neptune4Max-OrcaSlicer-Profiles.zip..."
python3 - "$ROOT" "$TMP_DIR/Neptune4Max-OrcaSlicer-Profiles.zip" << 'PY'
import os, sys, zipfile
root, out_zip = sys.argv[1], sys.argv[2]
orca = os.path.join(root, "orcaslicer")
with zipfile.ZipFile(out_zip, "w", zipfile.ZIP_DEFLATED) as z:
    for rel in ["machine", "filament", "process"]:
        d = os.path.join(orca, rel)
        for fn in sorted(os.listdir(d)):
            if fn.endswith(".json"):
                z.write(os.path.join(d, fn), f"{rel}/{fn}")
    z.write(os.path.join(root, "README.md"), "README.md")
    z.write(os.path.join(orca, "install.sh"), "install.sh")
    z.write(os.path.join(orca, "install.ps1"), "install.ps1")
PY

echo "==> Uploading OrcaSlicer bundle to ${TARGET}:~/printer_data/config/orcaslicer/..."
ssh "$TARGET" 'mkdir -p ~/printer_data/config/orcaslicer'
scp -r "$ROOT/orcaslicer/"* "$TMP_DIR/Neptune4Max-OrcaSlicer-Profiles.zip" "$ROOT/README.md" "${TARGET}:~/printer_data/config/orcaslicer/"

echo "==> Uploading klipper/user_settings.cfg..."
scp "$ROOT/klipper/user_settings.cfg" "${TARGET}:~/printer_data/config/user_settings.cfg"

echo "==> Setting permissions and ensuring nginx /orcaslicer/ route..."
ssh "$TARGET" '
chmod a+rx "$HOME" "$HOME/printer_data" "$HOME/printer_data/config" "$HOME/printer_data/config/orcaslicer"
chmod -R a+rX "$HOME/printer_data/config/orcaslicer"
sudo python3 - << "PY"
from pathlib import Path
block = """    location /orcaslicer/ {
        alias /home/mks/printer_data/config/orcaslicer/;
        index index.html;
        add_header Cache-Control "no-store, no-cache, must-revalidate";
    }
"""
for site in ["/etc/nginx/sites-available/fluidd", "/etc/nginx/sites-available/mainsail"]:
    p = Path(site)
    if p.exists():
        text = p.read_text()
        if "location /orcaslicer/" not in text:
            p.write_text(text.replace("    location / {", block + "\n    location / {", 1))
            print("Updated", site)
PY
sudo nginx -t && sudo systemctl reload nginx
curl -s -X POST http://127.0.0.1:7125/printer/restart >/dev/null
'
echo "==> Done! Open http://${TARGET#*@}/orcaslicer/"
