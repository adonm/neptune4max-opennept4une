# Elegoo Neptune 4 Max — OpenNept4une + OrcaSlicer Setup

Reference configuration, Klipper macros, and tuned OrcaSlicer `2.5+` presets (**PLA+** & **PETG Pro**) for an **Elegoo Neptune 4 Max (`ZNP-K1-V2.0`, ribbon printhead)** running **OpenNept4une** + **Klipper `v0.14`**.

---

## Quick Install OrcaSlicer Profiles

### From GitHub (works anywhere, no printer LAN required)
**Linux / macOS (Flatpak, AppImage, Native):**
```bash
curl -fsSL https://raw.githubusercontent.com/adonm/neptune4max-opennept4une/main/orcaslicer/install.sh | bash
```
**Windows (PowerShell):**
```powershell
irm https://raw.githubusercontent.com/adonm/neptune4max-opennept4une/main/orcaslicer/install.ps1 | iex
```
*(Override the printer IP if needed with `PRINTER_HOST=192.168.x.y`.)*

### From the Printer Frontend (LAN)
- Landing page & ZIP download: `http://192.168.8.124/orcaslicer/` (also visible in Fluidd under **Configuration → `orcaslicer/`**)
- Linux / macOS: `curl -fsSL http://192.168.8.124/orcaslicer/install.sh | bash`
- Windows: `irm http://192.168.8.124/orcaslicer/install.ps1 | iex`

---

## What's Included

### OrcaSlicer Presets (`orcaslicer/`)
| Type | Preset | Key Settings |
| --- | --- | --- |
| **Machine** | `Elegoo Neptune 4 Max (OpenNept4une - 192.168.8.124)` | Klipper `PRINT_START` with auto **3 min (PLA+)** / **6 min (PETG Pro)** bed heat soak, `BED_MESH=adaptive`, KAMP `LINE_PURGE`, `250 mm/s` / `3000 mm/s²` limits, native `M106 P2` auxiliary fan (`auxiliary_fan: 1`). |
| **Filament** | `PLA+ @Neptune 4 Max (OpenNept4une)` | `220/215°C` nozzle, `65/60°C` Textured PEI, `0.98` flow, PA `0.030`, `21 mm³/s` max flow, `0.7 mm @ 45 mm/s` retract, `65–85%` toolhead (`100%` overhangs) + **`60%` big rear aux fan** (`M106 P2 S153`, off layer 1). |
| **Filament** | `PETG Pro @Neptune 4 Max (OpenNept4une)` | `248/240°C` nozzle, `85/80°C` Textured PEI (auto 6-min soak), `0.94` flow, PA `0.042`, `12 mm³/s` max flow, `0.8 mm @ 35 mm/s` retract + `0.4 mm` z-hop + `1.2 mm` wipe, auto `SET_GCODE_OFFSET Z_ADJUST=-0.06` for `80–85°C` probe thermal drift, crisp `35–60%` toolhead (`85%` overhangs, off layers 1–2), **big rear aux fan OFF** (`M106 P2 S0`). |
| **Process** | `0.20mm Quality @Neptune 4 Max Upgraded` | Everyday default: **Arachne** walls, `65 mm/s` outer / `100 mm/s` inner walls (`1200/1800 mm/s²`), `250 mm/s` travel, tuned overhang ramp (`50/35/25/15 mm/s`), `15 mm` small-perimeter slowdown, gentle `0.24 mm` first layer (`22 mm/s` walls, `100 mm/s` travel, `4 mm` `outer_only` brim), 3 walls, `inner-outer-inner`, `precise_outer_wall`, 15% gyroid, scarf external seam, arc fitting, `exclude_object`. |
| **Process** | `0.16mm Fine @Neptune 4 Max Upgraded` | Maximum fine detail (kit cards, snap fits, compliant parts): **Arachne** walls, `55 mm/s` outer / `85 mm/s` inner walls (`1000/1500 mm/s²`), `220 mm/s` travel, `45/35/25/15 mm/s` overhang ramp, same gentle `0.24 mm` first-layer defaults. |
| **Process** | `0.28mm Fast Structural @Neptune 4 Max Upgraded` | Large functional 420 mm parts: **Arachne** walls, `110 mm/s` outer / `150 mm/s` inner walls, `300 mm/s` travel, gentle `0.28 mm` first layer (`25 mm/s`), 3 walls, 20% gyroid, `0.28 mm` layers. |

### Klipper Overrides (`klipper/user_settings.cfg`)
- **Auxiliary fan macro:** Maps OrcaSlicer's `M106 P2 Sxxx` / `M107 P2` commands to `[fan_generic fan3]` (`PC9`) while preserving normal `M106` / `M106 P0` on `[fan]` (`PB7`) and shutting off **both** fans on `M107`.
- **Y-axis TMC2209 thermal fix:** `[tmc2209 stepper_y]` set to `run_current: 1.2` + `stealthchop_threshold: 0` (SpreadCycle) to prevent `otpw` (`120°C`) on long prints with the heavy 420 mm bed.
- **Inductive probe repeatability:** `[probe]` tightened to `samples_tolerance: 0.015` with `samples_tolerance_retries: 5` so hot-bed thermal probe outliers are automatically re-sampled.

- **Stock wiring:** Elegoo splits the big rear gantry fan bar in parallel with `[fan]` (`PB7`) through its top toggle switch. Leave the switch **ON** for PLA+ and **OFF** for PETG Pro.
- **Independent software control:** Move the gantry fan bar's plug to the unused **`FAN3` (`PC9`)** header on the mainboard — Klipper + OrcaSlicer will then control it automatically per filament (`60%` PLA+, `0%` PETG Pro) with zero config changes.

---

## Deploying Updates to the Printer
```bash
./scripts/deploy-to-printer.sh mks@192.168.8.124
./scripts/harden-host.sh mks@192.168.8.124
```
- `deploy-to-printer.sh`: Rebuilds `Neptune4Max-OrcaSlicer-Profiles.zip`, uploads `orcaslicer/` and `klipper/user_settings.cfg`, ensures nginx serves `/orcaslicer/` on Fluidd & Mainsail, and restarts Klipper.
- `harden-host.sh`: Installs the low-IRQ RK3328 `ustreamer` USB webcam service (`host/start-webcam.sh` with `--slowdown`, `8 fps`, `3` buffers — cuts idle `xhci-hcd` IRQs >3× from `~1,550/s` to `~490/s`) and disables noisy Debian background timers (`apt-daily`, `apt-daily-upgrade`, `man-db`, `dpkg-db-backup`, `e2scrub_all`) so eMMC/RAM are never hammered mid-print.

---

## Hardware & OpenNept4une Notes (`ZNP-K1-V2.0`)
- **Board:** `ZNP-K1-V2.0` (RK3328 SoC + 8 GB eMMC + STM32F402 MCU on `/dev/ttyS0`).
- **STM32 Bootloader (`Simple Boot V0.8, 2023-03-01`):** TX-only debug UART (`115200 8N1`); flashes `elegoo_k1.bin` / `X_4.bin` from the onboard hidden microSD slot behind the front I/O bezel (FAT32).
- **`power_monitor.service` (OpenNept4une #458):** Disabled on this N4 Max due to false HIGH pulses on `gpiochip1` line 10 causing spurious power-offs.
- **Held Armbian packages:** Keep `linux-dtb-current-rockchip64`, `linux-image-current-rockchip64`, `linux-headers-current-rockchip64`, and `armbian-firmware` pinned via `apt-mark hold` so the custom `rk3328-znp-k1-v2x.dtb` is never overwritten.
- **Upstream bugfix PRs submitted to `OpenNeptune3D/OpenNept4une` (`dev`):** [#461](https://github.com/OpenNeptune3D/OpenNept4une/pull/461), [#462](https://github.com/OpenNeptune3D/OpenNept4une/pull/462), [#463](https://github.com/OpenNeptune3D/OpenNept4une/pull/463), [#464](https://github.com/OpenNeptune3D/OpenNept4une/pull/464).
