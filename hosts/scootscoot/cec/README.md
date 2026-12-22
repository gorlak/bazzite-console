# scootscoot: HDMI-CEC power sync

Goal: behave like a game console. The PC wakes or boots → the TV and receiver turn on
and the receiver switches to the PC. The PC sleeps or powers off → the TV and receiver
go to standby, unless another source is on screen. The Xbox button switches to the PC.

Install or re-apply with `cec/install.sh` (or the host's `install.sh` for every topic).
It runs as your user and uses sudo where needed.

## Hardware

Pulse-Eight USB CEC adapter (`2548:1002`, `/dev/ttyACM0`), inline on the HDMI cable
between the PC and the receiver. The GPU itself has no CEC.

| Phys addr | Device |
|---|---|
| 0.0.0.0 | LG TV (CEC 1.4; SIMPLINK on, Auto Power Sync on) |
| 1.0.0.0 | Marantz CINEMA 60 receiver, on TV HDMI 1 |
| 1.2 / 1.3 / 1.4 | Dune, Sony UBP-X1100ES, Apple TV |
| **1.5.0.0** | **this PC** (receiver input 5) |

## How it works

Base: Bazzite's `ujust cec-mode native` (run as your user, **not** with sudo). That
runs Valve's `cecd` user daemon on the kernel CEC device, which
`pulse8-cec-inputattach@ttyACM0` creates (usually `/dev/cec0`). On top of that:

- **`cecd/99-zz-local.toml`**, symlinked into `~/.config/cecd/config.d/`. It sorts
  after Steam's `99-steamos-manager.toml`, which Steam rewrites.
  - `logical_address = "record"`: all three Playback addresses are taken by the other
    boxes, so Playback falls back to CEC 2.0 "Backup" addresses (12/13), which the
    CEC 1.4 TV and receiver ignore.
  - `allow_standby = false`: a Standby on the bus doesn't suspend the PC.
  - `wake_tv = false`, `suspend_tv = false`: `cec-power` does these instead (below).
- **`systemd/pulse8-cec-inputattach@.service.d/10-restart.conf`**: inputattach exits
  on resume from suspend and the adapter doesn't re-enumerate, so the CEC device
  vanished until a replug. `Restart=always` fixes it.
- **`bin/cec-power`** with **`systemd/cec-power-{boot,sleep,resume}.service`**: wake
  and standby with explicit waits. cecd's own handling queued standby ~100 ms before
  suspend (never sent), and fired the wake before the adapter was back after resume.
  - **Wake** (`on`): Image View On to the TV, then Active Source. If the receiver is in
    standby, also a System Audio Mode Request: the Marantz doesn't wake on the other
    two. Then it re-announces Active Source at 15 s and 30 s while the receiver boots.
  - **Standby** (`off`): asks the bus for the active source first. If another device
    answers (for example the Apple TV), it leaves the TV and receiver alone.
    Otherwise it sends standby to the TV and, 3 s later, to the receiver if it's still on.
  - **Shutdown** (`shutdown`): standby only when powering off, not on reboot.
  - It also handles the cases in **Problems found** below: no HDMI connection, a
    masked inputattach, a missing or renamed CEC device.

### Xbox button switches input

Like an Apple TV remote: pressing the controller's Xbox (Guide) button, or turning
the controller on, switches the TV and receiver to the PC, waking them if needed.
`bin/cec-guide-switch` (user service `systemd/user/cec-guide-switch.service`) reads
the physical controller's evdev device without grabbing it, so Steam still gets the
button. It runs `cec-power switch`, with a 5 s cooldown. `switch` only announces
Active Source when the receiver is already on, so a press mid-game causes no audio
dropout. It's ignored while the PC is going to sleep or shutting down.

## Behavior status

Rows from [`BEHAVIOR.md`](../../../BEHAVIOR.md), as of 2026-12-22:

| Row | Status | How |
|---|---|---|
| P1 boot | verified with HDMI up. HDMI down: fixed after a failure on 2026-12-22; the path has run from a Guide press, but not yet at boot or resume | `cec-power-boot` → `cec-power on` |
| P2 resume | verified | `cec-power-resume` → `cec-power on` |
| P3 sleep | verified | `cec-power-sleep` → `cec-power off` |
| P3a / P4a another source | P3a verified 2026-12-22 (Apple TV stayed on). P4a uses the same code, not tested | `cec-power off` asks for the active source first (see the note below) |
| P4 shut down | verified | `cec-power-boot` stop → `cec-power shutdown`. Stays off since the adapter fix (X4) |
| P5 reboot | verified 2026-12-22 (update reboot, TV stayed on) | `cec-power shutdown` does nothing unless poweroff/halt is queued |
| C1 wake from controller | verified | `cec-guide-switch` → `cec-power switch` |
| C2 switch input | verified | same |
| C3 already on PC | by design, not tested | `switch` skips the receiver wake when it's on |
| C4 repeated presses | by design | 5 s cooldown; a press while another run is active is skipped |
| X1 other source | not tested | `cec-power` re-announces only for ~30 s after a wake |
| X2 TV off | by config, not tested | `allow_standby = false` |
| X4 stays off | verified | Pulse-Eight autonomous mode off (see Problems found) |

About the active-source check: a CEC device can't answer its own request, so "no
answer" means the PC *or nobody* is active, and both get standby. The TV's own apps or
tuner, or a non-CEC input, probably also give no answer, so they get standby too.
(cecd's D-Bus `Active` property looks like adapter presence, not active source.)

## Problems found

In the order they came up.

- **The TV ignored direct Standby and power-status queries** until a TV firmware
  update (2026-12-08).
- **The TV and receiver turned back on ~30 s after power-off** (the other machine did
  this too). The Pulse-Eight's own stored settings had *autonomous mode* and *auto
  power on* enabled, so with the PC off the adapter woke the TV and announced 1.5.0.0.
  Disabled in the adapter's EEPROM on 2026-12-08 with
  [`tools/pulse8-config`](../../../tools/pulse8-config). This is a property of the
  adapter, not the PC: re-check it if the adapter moves. To see the adapter's stored
  settings in the kernel log, run
  `sudo sh -c "echo 'module pulse8_cec +p' > /sys/kernel/debug/dynamic_debug/control"`,
  then restart `pulse8-cec-inputattach@ttyACM0`.
- **The CEC device was missing after resume** (2026-12-09). The driver's probe timed
  out (`pulse8-cec ... error -110`) and inputattach stayed up without a device, so
  `Restart=always` didn't help. `cec-power` (as root) now restarts inputattach if the
  device hasn't appeared after 8 s, and resets the adapter on USB
  (`usbreset 2548:1002`) if that doesn't bring it back either.
- **The whole CEC bus was dead** (noticed 2026-12-11): no CEC at all, not even Apple TV
  volume control of the Marantz. Only cutting power to everything, PC and TV included,
  fixed it. Likely cause: the adapter wedged on the 12-09 resume above, then the PC
  slept again with the adapter still powered over USB, and a stuck adapter can hold the
  shared CEC line and silence every device. Not proven, because there were no bus logs
  from that time. If it happens again:
  1. Run `journalctl -b -k | grep -i pulse8 > ~/cec-dead.log` and look for `error -110`.
  2. Unplug the HDMI cable between the **adapter and the Marantz**. The PC-side cable
     doesn't matter, because the GPU has no CEC. Try Apple TV volume. If it works now,
     the adapter was holding the bus. If it's still dead, it's the TV or the Marantz.
  3. Plug that cable back in. If CEC dies again, unplug the adapter's USB for ~5 s and
     plug it back in, to see whether power-cycling just the adapter is enough.
- **Boot with the receiver in standby did nothing** (2026-12-12, and a resume on
  12-08). In standby the Marantz often doesn't pass HDMI hotplug through, so there's
  no EDID and no physical address. Without an address nothing can be sent. A fixed
  fallback address (`FALLBACK_PA`, 1.5.0.0) wasn't enough on its own (2026-12-22): with
  no EDID, cecd resets the address to `f.f.f.f` the moment it's set. With HDMI down,
  `cec-power` now:
  1. stops cecd for the wake (as root, via `systemctl --user -M <user>@`);
  2. sets the fallback address and sends the wake;
  3. retries up to 3 times while the receiver still reports standby (no reply counts
     as waking: the Marantz often doesn't answer while it boots);
  4. starts cecd again at the end.

  Log lines: `HDMI down: stopped cecd` … `started cecd again`.
- **CEC was dead after a Bazzite update** (2026-12-19 → 12-22). The 45.20261217 update
  re-ran `/usr/libexec/bazzite-hardware-setup`, which on desktop PCs runs
  `systemctl mask pulse8-cec-inputattach@.service` whatever `ujust cec-mode` is set to.
  The running copy kept going until the first sleep and then couldn't restart, so every
  wake after that failed, and the recovery timeouts delayed each sleep by ~30 s.
  `cec-power` now unmasks it whenever it finds it masked (log line
  `was masked (Bazzite hardware setup), unmasking`), and `install.sh` unmasks it too.
  Worth reporting to Bazzite: the mask should respect `CEC_MODE=native`.
- **The Xbox button was pressed while the PC was going to sleep** (2026-12-22). The
  press started `cec-power switch`, which woke the TV and receiver again. It also held
  the CEC device open through the suspend (it used the device node as its lock), so
  after resume the adapter came back as `/dev/cec1`. Every run that looked for
  `/dev/cec0` then failed, and several Guide-triggered runs restarted and USB-reset the
  adapter in parallel. Now `cec-power`:
  - finds the adapter by driver name (`pulse8-cec`), so it works whatever the node is
    called;
  - locks `/dev/shm/cec-power.lock` instead of the device;
  - ignores `switch` while a sleep, shutdown or reboot is queued, and stops
    re-announcing if one starts;
  - skips `switch` if another run is active;
  - leaves adapter recovery (restart, USB reset) to the root-run boot and resume units.

## Debugging

- Logs: `journalctl -u cec-power-sleep -u cec-power-resume -u cec-power-boot`, and
  `journalctl --user -u cec-guide-switch` for the Xbox button.
- For full bus traffic in `journalctl --user -u cecd`, set `RUST_LOG=debug` on
  `cecd.service`.
- Ask the bus directly, as your user (cecd keeps running):
  `cec-ctl -d /dev/cec0 -S` (topology) and
  `cec-ctl -d /dev/cec0 --to 5 --give-device-power-status` (receiver).

## Firmware

- **Pulse-Eight adapter:** firmware `000c` (**v12**), built 2020-04-28, USB rev 10.00.
  v12 is the version Pulse-Eight's support articles point to (there's one unconfirmed
  mention of a v13). Updates are Windows-only, through CEC Tray from libcec 8.1.7
  ([Pulse-Eight: Upgrading the Firmware of the CEC Adapter](https://support.pulse-eight.com/support/solutions/articles/30000041207)):
  only one adapter connected, an HDMI cable attached, run as Administrator. Stored
  settings as of 2026-12-08: autonomous mode **off**, auto power on **off**, device
  type Record, physical address 1.5.0.0, OSD name `scootscoot`.
- **LG TV:** updated 2026-12-08 through the TV's own menu. Before that it ignored
  direct Standby and power-status queries from the PC.
- Versions for this host: [`../inventory.md`](../inventory.md), from `tools/inventory`.
