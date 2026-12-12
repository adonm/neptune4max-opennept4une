#!/usr/bin/env bash
# Install Neptune 4 Max (OpenNept4une) OrcaSlicer presets on Linux (Flatpak/Native) or macOS.
# Works both from the printer frontend (http://<printer>/orcaslicer/install.sh)
# and directly from GitHub (https://raw.githubusercontent.com/adonm/neptune4max-opennept4une/main/orcaslicer/install.sh).
set -euo pipefail

PRINTER_HOST="${PRINTER_HOST:-192.168.8.124}"
GITHUB_ZIP="https://github.com/adonm/neptune4max-opennept4une/archive/refs/heads/main.zip"
PRINTER_ZIP="${BASE_URL:-http://${PRINTER_HOST}/orcaslicer}/Neptune4Max-OrcaSlicer-Profiles.zip"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

extract_zip() {
    local zip_file="$1" out_dir="$2"
    if command -v unzip >/dev/null 2>&1; then
        unzip -q "$zip_file" -d "$out_dir"
    elif command -v python3 >/dev/null 2>&1; then
        python3 -m zipfile -e "$zip_file" "$out_dir"
    else
        echo "ERROR: Need either 'unzip' or 'python3' to extract profiles." >&2
        exit 1
    fi
}

SRC_DIR=""
if [ "${SOURCE:-auto}" != "github" ] && curl -fsSL --connect-timeout 3 "$PRINTER_ZIP" -o "$TMP_DIR/profiles.zip" 2>/dev/null; then
    echo "==> Downloaded profiles from printer (${PRINTER_ZIP})"
    extract_zip "$TMP_DIR/profiles.zip" "$TMP_DIR/extracted"
    SRC_DIR="$TMP_DIR/extracted"
else
    echo "==> Downloading profiles from GitHub (${GITHUB_ZIP})"
    curl -fsSL "$GITHUB_ZIP" -o "$TMP_DIR/repo.zip"
    extract_zip "$TMP_DIR/repo.zip" "$TMP_DIR/extracted"
    SRC_DIR="$TMP_DIR/extracted/neptune4max-opennept4une-main/orcaslicer"
fi

# Update print_host if user specified a custom PRINTER_HOST
if [ "$PRINTER_HOST" != "192.168.8.124" ]; then
    for f in "$SRC_DIR/machine/"*.json; do
        sed -i.bak "s|http://192.168.8.124|http://${PRINTER_HOST}|g" "$f" && rm -f "${f}.bak"
    done
fi

TARGETS=()
if [ -n "${ORCA_DIR:-}" ]; then
    TARGETS+=("$ORCA_DIR")
else
    for d in \
        "$HOME/.var/app/com.orcaslicer.OrcaSlicer/config/OrcaSlicer" \
        "$HOME/.config/OrcaSlicer" \
        "$HOME/Library/Application Support/OrcaSlicer"; do
        [ -d "$d" ] && TARGETS+=("$d")
    done
    if [ ${#TARGETS[@]} -eq 0 ]; then
        if [ "$(uname -s)" = "Darwin" ]; then
            TARGETS+=("$HOME/Library/Application Support/OrcaSlicer")
        elif command -v flatpak >/dev/null 2>&1 && flatpak info com.orcaslicer.OrcaSlicer >/dev/null 2>&1; then
            TARGETS+=("$HOME/.var/app/com.orcaslicer.OrcaSlicer/config/OrcaSlicer")
        else
            TARGETS+=("$HOME/.config/OrcaSlicer")
        fi
    fi
fi

for target in "${TARGETS[@]}"; do
    dest="$target/user/default"
    mkdir -p "$dest/machine" "$dest/filament" "$dest/process"
    cp -f "$SRC_DIR/machine/"*.json "$dest/machine/"
    cp -f "$SRC_DIR/filament/"*.json "$dest/filament/"
    cp -f "$SRC_DIR/process/"*.json "$dest/process/"
    echo "  -> Installed presets into: $dest"
done

echo ""
echo "Done! Restart OrcaSlicer and select:"
echo "  Printer:   Elegoo Neptune 4 Max (OpenNept4une - 192.168.8.124)"
echo "  Filaments: PLA+ @Neptune 4 Max (OpenNept4une)  |  PETG Pro @Neptune 4 Max (OpenNept4une)"
echo "  Processes: 0.20mm Quality / 0.16mm Fine / 0.28mm Fast Structural @Neptune 4 Max Upgraded"
