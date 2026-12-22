# scootscoot

Bazzite (KDE/Kinoite, Steam game mode) gaming appliance.

- **TV:** LG (CEC 1.4): [`av/lg-tv.md`](../../av/lg-tv.md)
- **Receiver:** Marantz CINEMA 60: [`av/marantz-receiver.md`](../../av/marantz-receiver.md)
- **CEC adapter:** Pulse-Eight USB (`2548:1002`), between the PC and the receiver:
  [`pc/pulse-eight-cec-adapter`](../../pc/pulse-eight-cec-adapter/)
- **Controller:** Xbox Wireless Controller via Xbox Wireless Adapter (`045e:02e6`), on
  its own extension cable to a motherboard port (no hub):
  [`pc/xbox-wireless-adapter`](../../pc/xbox-wireless-adapter/)
- **Board:** ASUS ROG STRIX X570-I GAMING (BIOS 4021), Ryzen 7 5800X3D, Radeon RX 9070-series

Full hardware and software versions: [`inventory.md`](inventory.md). Regenerate it with
`tools/inventory > hosts/scootscoot/inventory.md` after updates.

## Install

The repo's [`install.sh`](../../install.sh), run on scootscoot, installs
[`host.conf`](host.conf) at `/etc/bazzite-console/host.conf`, then each component it
lists. Re-run it after changing `host.conf` or any installed file, and after a Bazzite update
with a new kernel (for the xone build).

## CEC

| Phys addr | Device |
|---|---|
| 0.0.0.0 | LG TV (SIMPLINK on, Auto Power Sync on) |
| 1.0.0.0 | Marantz CINEMA 60, on TV HDMI 1 |
| 1.2 / 1.3 / 1.4 | Dune, Sony UBP-X1100ES, Apple TV |
| **1.5.0.0** | **this PC** (receiver input 5): `CEC_FALLBACK_PA` |

The Dune, Apple TV and Sony take all three Playback logical addresses, so the PC uses
`CEC_LOGICAL_ADDRESS=record`.

The adapter's stored settings, as of 2026-12-22: auto power on **off**, autonomous mode
saved **off** (it reads on while CEC runs: see the component README), device type
Record, physical address 1.5.0.0.

### Behavior status

Rows from [`BEHAVIOR.md`](../../BEHAVIOR.md), as of 2026-12-22. "How" refers to
[`pc/pulse-eight-cec-adapter`](../../pc/pulse-eight-cec-adapter/README.md).

| Row | Status | How |
|---|---|---|
| P1 boot | verified with HDMI up. HDMI down: fixed after a failure on 2026-12-22; the path has run from a Guide press, but not yet at boot or resume | `cec-power-boot` → `cec-power on` |
| P2 resume | verified | `cec-power-resume` → `cec-power on` |
| P3 sleep | verified | `cec-power-sleep` → `cec-power off` |
| P3a / P4a another source | P3a verified 2026-12-22 (Apple TV stayed on). P4a uses the same code, not tested | `cec-power off` asks for the active source first |
| P4 shut down | verified | `cec-power-boot` stop → `cec-power shutdown`. Stays off since the adapter fix (X4) |
| P5 reboot | verified 2026-12-22 (update reboot, TV stayed on) | `cec-power shutdown` does nothing unless poweroff/halt is queued |
| C1 wake from controller | verified | `cec-guide-switch` → `cec-power switch` |
| C2 switch input | verified | same |
| C3 already on PC | by design, not tested | `switch` skips the receiver wake when it's on |
| C4 repeated presses | by design | 5 s cooldown; a press while another run is active is skipped |
| X1 other source | not tested | `cec-power` re-announces only for ~30 s after a wake |
| X2 TV off | by config, not tested | `allow_standby = false` |
| X4 stays off | verified | Pulse-Eight auto power on and autonomous mode off in EEPROM |
| K1 controller reconnects | see [`pc/xbox-wireless-adapter`](../../pc/xbox-wireless-adapter/README.md#status) | upstream xone build |
