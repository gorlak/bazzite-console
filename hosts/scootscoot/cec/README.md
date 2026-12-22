# scootscoot: HDMI-CEC power sync

Install or re-apply with `cec/install.sh` (or the host's `install.sh` for every topic).
It runs as your user and uses sudo where needed.

Goal: behave like a game console. PC wakes/boots → TV and receiver turn on and the
receiver switches to the PC. PC sleeps/powers off → TV and receiver go to standby.

Rows from [`BEHAVIOR.md`](../../../BEHAVIOR.md), as of 2026-12-08:

| Row | Status | How |
|---|---|---|
| P1 boot | verified with HDMI up. With HDMI down: failed 2026-12-22, fixed, **retest** (Notes) | `cec-power-boot` → `cec-power on` |
| P2 resume | verified | `cec-power-resume` → `cec-power on` |
| P3 sleep | verified | `cec-power-sleep` → `cec-power off` |
| P3a/P4a another source | P3a verified 2026-12-22 (Apple TV stayed on; P4a by the same code, not tested) | `cec-power off` asks for the active source first and skips standby if another device answers. A device can't answer its own request, so "no answer" means the PC *or nobody* is active, and gets standby. The TV's own apps/tuner or a non-CEC input probably also give no answer, so those get standby too. (cecd's D-Bus `Active` looks like adapter presence, not active source.) |
| P4 shut down | verified | `cec-power-boot` stop → `cec-power shutdown`; stays off since the adapter fix (X4) |
| P5 reboot | **not tested** | `cec-power shutdown` does nothing unless poweroff/halt is queued |
| C1 wake from controller | verified | `cec-guide-switch` → `cec-power switch` |
| C2 switch input | verified | same |
| C3 already on PC | by design, not tested | `switch` skips the receiver wake when it's on |
| C4 repeated presses | by design | 5 s cooldown |
| X1 other source | not tested | `cec-power` re-announces at 15 s and 30 s after a wake only |
| X2 TV off | by config, not tested | `allow_standby = false` |
| X4 stays off | verified | Pulse-Eight autonomous mode off (Notes) |

### Hardware

Pulse-Eight USB CEC adapter (`2548:1002`, `/dev/ttyACM0`) between the PC and the receiver.

| Phys addr | Device |
|---|---|
| 0.0.0.0 | LG TV (CEC 1.4; SIMPLINK on, Auto Power Sync on) |
| 1.0.0.0 | Marantz CINEMA 60 receiver, on TV HDMI 1 |
| 1.2 / 1.3 / 1.4 | Dune, Sony UBP-X1100ES, Apple TV |
| **1.5.0.0** | **this PC** (receiver input 5) |

### Setup

Bazzite's `ujust cec-mode native` (run as your user, **not** with sudo): Valve's `cecd`
user daemon on the kernel CEC device, via `pulse8-cec-inputattach@ttyACM0` → `/dev/cec0`.
On top of that:

- `cecd/99-zz-local.toml` → symlinked into `~/.config/cecd/config.d/`. Sorts after
  Steam's `99-steamos-manager.toml`, which Steam rewrites.
  - `logical_address = "record"`: all three Playback addresses are taken by the other
    boxes, so playback falls back to CEC 2.0 "Backup" addresses (12/13), which the
    CEC 1.4 TV/receiver ignore.
  - `allow_standby = false`: a Standby on the bus doesn't suspend the PC.
  - `wake_tv = false`, `suspend_tv = false`: done by `cec-power` instead (below).
- `systemd/pulse8-cec-inputattach@.service.d/10-restart.conf`: inputattach exits on
  resume from suspend and the adapter doesn't re-enumerate, so `/dev/cec0` vanished
  until replug. `Restart=always` fixes it.
- `bin/cec-power` + `systemd/cec-power-{boot,sleep,resume}.service`: wake/standby with
  explicit waits. `cecd`'s built-in handling queued standby ~100 ms before suspend (never
  sent) and fired wake before the adapter was back after resume. Wake also needs a
  System Audio Mode Request to turn the Marantz on; Image View On / Active Source alone
  don't.

### Xbox button switches input

Like an Apple TV remote: pressing the controller's Xbox (Guide) button, or turning
the controller on, switches the TV/receiver to the PC (waking them if needed).
`bin/cec-guide-switch` (user service `systemd/user/cec-guide-switch.service`) reads
the physical controller's evdev without grabbing it, so Steam still gets the button,
and runs `cec-power switch` (5 s cooldown). That only announces Active Source when
the receiver is already on, so pressing it mid-game causes no audio dropout.
Logs: `journalctl --user -u cec-guide-switch`.

### Notes

- The TV ignored direct Standby and power-status queries until a TV firmware update
  (2026-12-08).
- **TV and receiver turned back on ~30 s after power-off** (also on the other machine):
  the Pulse-Eight's own stored settings had *autonomous mode* and *auto power on*
  enabled, so with the PC off the adapter woke the TV and announced 1.5.0.0. Disabled
  in the adapter's EEPROM on 2026-12-08 with [`tools/pulse8-config`](../../../tools/pulse8-config)
  (a property of the adapter, not this machine: re-check if the adapter moves).
  To see the adapter's stored settings in the kernel log:
  `sudo sh -c "echo 'module pulse8_cec +p' > /sys/kernel/debug/dynamic_debug/control"`
  then restart `pulse8-cec-inputattach@ttyACM0`.
- **Boot with the receiver in standby did nothing** (2026-12-12; also a resume on
  12-08). The Marantz in standby often doesn't pass HDMI hotplug through, so there's
  no EDID and no physical address. cecd then resets the adapter to `f.f.f.f`, and
  without an address nothing can be sent. `cec-power` now falls back to `1.5.0.0`
  (`FALLBACK_PA`). That alone wasn't enough (2026-12-22 boot: fallback ran, nothing
  woke): cecd resets the address to `f.f.f.f` the moment it's set while there's no
  EDID, so the messages went out unaddressed. With HDMI down, `cec-power` now stops
  cecd for the wake (as root via `systemctl --user -M <user>@`), checks that the
  receiver isn't still reporting standby (no reply counts as waking: it often doesn't
  answer while booting), retries up to 3 times, and starts cecd again when done.
  Verified run as the user on 2026-12-22; the boot/resume path (root) is still to
  confirm. Log lines: `HDMI down: stopped cecd` … `started cecd again`.
- **`/dev/cec0` missing after resume** (2026-12-09): the driver's probe timed out
  (`pulse8-cec ... error -110`) and inputattach stayed up without a device, so
  `Restart=always` didn't help. `cec-power` now restarts inputattach if `/dev/cec0`
  hasn't appeared after 8 s, and resets the adapter on USB (`usbreset 2548:1002`) if
  that doesn't bring it back either.
- **CEC dead after a Bazzite update** (2026-12-19 → 12-22): the 45.20261217 update
  re-ran `/usr/libexec/bazzite-hardware-setup`, which on desktop PCs runs
  `systemctl mask pulse8-cec-inputattach@.service` whatever `ujust cec-mode` says.
  The running copy kept going until the first sleep, then couldn't restart, so
  every wake after that failed (`/dev/cec0 missing`). Its timeouts also delayed
  each sleep by ~30 s. `cec-power` now unmasks it when it finds it masked (log line
  `was masked (Bazzite hardware setup), unmasking`), and `install.sh` unmasks it
  too. (The boot unit briefly waited for `bazzite-hardware-setup.service`; dropped
  because it delayed the wake ~3.5 s and the per-run check already covers it.) Worth
  reporting to Bazzite: the mask should respect `CEC_MODE=native`.
- **Xbox button pressed while going to sleep** (2026-12-22): the Guide press started
  `cec-power switch`, which woke the TV and receiver again and held `/dev/cec0` open
  (it used the device node as its lock) through the suspend. After resume the adapter
  came back as `/dev/cec1`, so every run looking for `/dev/cec0` failed, and several
  Guide-triggered runs restarted and USB-reset the adapter in parallel. Now:
  `cec-power` finds the adapter by driver name (`pulse8-cec`), locks
  `/dev/shm/cec-power.lock` instead of the device, ignores `switch` while a
  sleep/shutdown/reboot job is queued (and stops re-announcing if one starts), skips
  `switch` if another run is active, and leaves adapter recovery (restart, USB reset)
  to the root-run boot/resume units.
- **Whole CEC bus dead** (noticed 2026-12-11: no CEC at all, not even Apple TV volume
  to the Marantz). Only a full power cut of everything, PC and TV mains included,
  fixed it. Likely cause: the adapter wedged on that 12-09 resume (probe timeout
  above), then the PC slept again with it still powered over USB, and a stuck adapter
  can hold the shared CEC line and silence every device. Not proven: no bus logs from
  that time. If it recurs:
  1. `journalctl -b -k | grep -i pulse8 > ~/cec-dead.log` (look for `error -110`).
  2. Unplug the HDMI cable between the **adapter and the Marantz** (not the PC side:
     the GPU has no CEC, so that cable doesn't matter). Try Apple TV volume. Working
     now means the adapter was holding the bus. Still dead means it's the TV or the
     Marantz.
  3. Plug that cable back in. If CEC dies again, unplug the adapter's USB for ~5 s
     and replug, to see whether power-cycling just the adapter is enough.
- For full bus traffic in `journalctl --user -u cecd`, set `RUST_LOG=debug` on `cecd.service`.
- Logs: `journalctl -u cec-power-sleep -u cec-power-resume -u cec-power-boot`.

### Firmware

- **Pulse-Eight adapter:** firmware `000c` (**v12**), built 2020-04-28, USB rev 10.00.
  v12 is the version Pulse-Eight's support articles point to (one unconfirmed mention
  of a v13). Updates are Windows-only, through CEC Tray from libcec 8.1.7 ([Pulse-Eight:
  Upgrading the Firmware of the CEC Adapter](https://support.pulse-eight.com/support/solutions/articles/30000041207)):
  only one adapter connected, an HDMI cable attached, run as Administrator. Stored
  settings as of 2026-12-08: autonomous mode **off**, auto power on **off**, device
  type Record, physical address 1.5.0.0, OSD name `scootscoot`.
- **LG TV:** updated 2026-12-08 through the TV's own menu. Before that it ignored
  direct Standby and power-status queries from the PC.
- Versions for both machines: `tools/inventory` (this host: [`../inventory.md`](../inventory.md)).
