# Pulse-Eight USB-CEC adapter: console-style power sync

Goal: behave like a game console. The PC wakes or boots → the TV and receiver turn on
and switch to the PC. The PC sleeps or powers off → the TV and receiver go to standby,
unless another source is on screen. The Xbox button switches to the PC. The full spec
is [`BEHAVIOR.md`](../../BEHAVIOR.md); each host's README has its status table.

The Pulse-Eight USB-CEC adapter (`2548:1002`) sits inline on the HDMI cable, usually
between the PC and the receiver, and gives the PC a CEC device. Most PC GPUs have no
CEC of their own.

Install with the repo's `install.sh`, which installs the host's `host.conf` and then
this component's `install.sh`. Both run as your user and call sudo where needed. Quirks of
the TVs and receivers this has been used with are in [`av/`](../../av/).

## Host settings

From `hosts/<host>/host.conf`, installed at `/etc/bazzite-console/host.conf`:

| Setting | What it is |
|---|---|
| `CEC_FALLBACK_PA` | The PC's physical address (e.g. `1.5.0.0` for receiver input 5 on TV input 1). Used when there's no EDID to read it from: see **No HDMI connection** below |
| `CEC_LOGICAL_ADDRESS` | Device type for cecd and `cec-power`: `playback`, or `record` when the Playback addresses are full (below) |
| `CEC_TTY` | The adapter's serial device, normally `ttyACM0` |

To find the physical address, run `cec-ctl -d /dev/cec0` while the receiver is on and
read `Physical Address`.

## How it works

Base: Bazzite's `ujust cec-mode native` (run as your user, **not** with sudo). That
runs Valve's `cecd` user daemon on the kernel CEC device, which
`pulse8-cec-inputattach@ttyACM0` creates (usually `/dev/cec0`). On top of that:

- **`cecd/99-zz-local.toml.in`**, generated into `~/.config/cecd/config.d/` with the
  host's settings. It sorts after Steam's `99-steamos-manager.toml`, which Steam
  rewrites.
  - `logical_address`: the host's `CEC_LOGICAL_ADDRESS`. Three Playback logical
    addresses exist (4, 8, 11). If other boxes have taken all three, Playback falls back
    to CEC 2.0 "Backup" addresses (12/13), which CEC 1.4 TVs and receivers ignore. Use
    `record` (Recorder 1, logical address 1) then.
  - `allow_standby = false`: a Standby on the bus doesn't suspend the PC. Our own
    standby to the TV can echo back and re-suspend the PC right after a wake.
  - `wake_tv = false`, `suspend_tv = false`: `cec-power` does these instead (below).
- **`systemd/pulse8-cec-inputattach@.service.d/10-restart.conf`**: inputattach exits
  on resume from suspend and the adapter doesn't re-enumerate, so the CEC device
  vanished until a replug. `Restart=always` fixes it.
- **`bin/cec-power`** with **`systemd/cec-power-{boot,sleep,resume}.service`**: wake
  and standby with explicit waits. cecd's own handling queued standby ~100 ms before
  suspend (never sent), and fired the wake before the adapter was back after resume.
  - **Wake** (`on`): Image View On to the TV, then Active Source. If the receiver is in
    standby, also a System Audio Mode Request: some receivers, the Marantz among them,
    don't wake on the other two. Then it re-announces Active Source at 15 s and 30 s
    while the receiver boots.
  - **Standby** (`off`): asks the bus for the active source first. If another device
    answers (for example an Apple TV), it leaves the TV and receiver alone.
    Otherwise it sends standby to the TV and, 3 s later, to the receiver if it's still on.
  - **Shutdown** (`shutdown`): standby only when powering off, not on reboot.
  - It also handles the cases in **Problems found** below: no HDMI connection, a
    masked inputattach, a missing or renamed CEC device.

About the active-source check: a CEC device can't answer its own request, so "no
answer" means the PC *or nobody* is active, and both get standby. The TV's own apps or
tuner, or a non-CEC input, probably also give no answer, so they get standby too.
(cecd's D-Bus `Active` property looks like adapter presence, not active source.)

### Xbox button switches input

Like an Apple TV remote: pressing the controller's Xbox (Guide) button, or turning
the controller on, switches the TV and receiver to the PC, waking them if needed.
`bin/cec-guide-switch` (user service `systemd/user/cec-guide-switch.service`) reads
the physical controller's evdev device without grabbing it, so Steam still gets the
button. It runs `cec-power switch`, with a 5 s cooldown. `switch` only announces
Active Source when the receiver is already on, so a press mid-game causes no audio
dropout. It's ignored while the PC is going to sleep or shutting down.

## Problems found

In the order they came up, all on scootscoot unless noted.

- **The TV and receiver turned back on ~30 s after power-off** (2026-12-08; piston did
  this too). The adapter's own stored settings had *autonomous mode* and *auto power
  on* enabled, so with the PC off the adapter woke the TV and announced itself.
  Disable both in the adapter's EEPROM with
  [`tools/pulse8-config`](../../tools/pulse8-config). They're stored in the adapter,
  so `install.sh` runs it on every install (CEC drops for a few seconds while it
  borrows the serial port).

  Autonomous mode always reads **on** while CEC is running, and that's expected. The
  kernel driver turns it on in the adapter's working memory every time it claims a
  logical address, and off when the adapter is unconfigured (`pulse8_cec_adap_log_addr`
  in `drivers/media/cec/usb/pulse8/pulse8-cec.c`). It writes the EEPROM only with
  `persistent_config=1`, which Bazzite leaves at 0. So the read can't show what's in the
  EEPROM, and the installer saves "off" every time (first seen 2026-12-22, when the new
  check reported it on). Auto power on, which the driver never touches, has read off
  since 2026-12-08, and is probably what stopped the TV waking after power-off.

  To see the stored settings in the kernel log at probe, run
  `sudo sh -c "echo 'module pulse8_cec +p' > /sys/kernel/debug/dynamic_debug/control"`,
  then restart `pulse8-cec-inputattach@ttyACM0`.
- **The CEC device was missing after resume** (2026-12-09). The driver's probe timed
  out (`pulse8-cec ... error -110`) and inputattach stayed up without a device, so
  `Restart=always` didn't help. `cec-power` (as root) now restarts inputattach if the
  device hasn't appeared after 8 s, and resets the adapter on USB
  (`usbreset 2548:1002`) if that doesn't bring it back either.
- **The whole CEC bus was dead** (noticed 2026-12-11): no CEC at all, not even Apple TV
  volume control of the receiver. Only cutting power to everything, PC and TV included,
  fixed it. Likely cause: the adapter wedged on the 12-09 resume above, then the PC
  slept again with the adapter still powered over USB, and a stuck adapter can hold the
  shared CEC line and silence every device. Not proven, because there were no bus logs
  from that time. If it happens again:
  1. Run `journalctl -b -k | grep -i pulse8 > ~/cec-dead.log` and look for `error -110`.
  2. Unplug the HDMI cable between the **adapter and the receiver**. The PC-side cable
     doesn't matter if the GPU has no CEC. Try another device's CEC (Apple TV volume,
     say). If it works now, the adapter was holding the bus. If it's still dead, it's
     the TV or the receiver.
  3. Plug that cable back in. If CEC dies again, unplug the adapter's USB for ~5 s and
     plug it back in, to see whether power-cycling just the adapter is enough.
- **No HDMI connection: boot with the receiver in standby did nothing** (2026-12-12,
  and a resume on 12-08). In standby some receivers don't pass HDMI hotplug through,
  so there's no EDID and no physical address, and without an address nothing can be
  sent. A fixed fallback address (`CEC_FALLBACK_PA`) wasn't enough on its own
  (2026-12-22): with no EDID, cecd resets the address to `f.f.f.f` the moment it's set.
  With HDMI down, `cec-power` now:
  1. stops cecd for the wake (as root, via `systemctl --user -M <user>@`);
  2. sets the fallback address and sends the wake;
  3. retries up to 3 times while the receiver still reports standby (no reply counts
     as waking: receivers often don't answer while they boot);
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
- Ask the bus directly, as your user (cecd keeps running). The adapter is usually
  `/dev/cec0`; `cec-ctl -d /dev/cec1` if it came back renamed after a resume:
  `cec-ctl -d /dev/cec0 -S` (topology) and
  `cec-ctl -d /dev/cec0 --to 5 --give-device-power-status` (receiver).

## Firmware

Firmware `000c` (**v12**), built 2020-04-28, USB rev 10.00, on scootscoot's adapter.
v12 is the version Pulse-Eight's support articles point to (there's one unconfirmed
mention of a v13). Updates are Windows-only, through CEC Tray from libcec 8.1.7
([Pulse-Eight: Upgrading the Firmware of the CEC Adapter](https://support.pulse-eight.com/support/solutions/articles/30000041207)):
only one adapter connected, an HDMI cable attached, run as Administrator.
