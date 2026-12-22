# Xbox Wireless Adapter: controller drops after resume or reboot

Xbox Wireless Controller through the **Xbox Wireless Adapter for Windows**
(`045e:02e6`, "XBOX ACC", rev 1.00), driven by the out-of-tree **xone** driver
(`xone_dongle` / `xone_gip`). InputPlumber manages the controller for Steam.

This component's `install.sh` (run by the repo's `install.sh` when the host lists it)
replaces Bazzite's xone with an upstream build (see **Current fix**);
`pc/xbox-wireless-adapter/install.sh --remove` goes back to the stock driver. Hardware and versions are in
[scootscoot's `inventory.md`](../../hosts/scootscoot/inventory.md).

## Status

Target: row K1 in [`BEHAVIOR.md`](../../BEHAVIOR.md): the controller reconnects
after resume and never needs the dongle replugged or the controller re-paired. On
scootscoot:

- With Bazzite's xone: about nine clean resumes once the USB hub was removed, but it
  got **stuck after a warm reboot** on 2026-12-22.
- With the upstream build (from 2026-12-22): a warm reboot with the controller
  connected and several suspend/resume cycles all reconnected without a replug, within
  ~2.5 s of waking. Still being watched, because the failures were intermittent.

## Problem

After suspend/resume, or a reboot, the controller keeps dropping or never connects.
Only unplugging the dongle and plugging it back in (sometimes re-pairing too) fixes
it. Seen on both scootscoot and piston (same hub, motherboard, adapter and controller).

## Current fix: upstream xone build

Bazzite's `kmod-xone` is xone 0.5.8 and won't get the warm-reset fixes until upstream
tags a newer release and Bazzite builds it (see **Driver research**). Until then this
runs upstream dlundqvist/xone `master`, pinned to the commit in
[`xone-commit`](xone-commit).

- **`bin/xone-override`** (installed to `/usr/local/bin`) builds the pinned commit
  against the running kernel's headers. Bazzite ships them in the image, and Secure
  Boot is off here, so the unsigned module loads. The source lives in
  `/var/lib/xone-override/src` and the modules in `/var/lib/xone-override/<kernel>/`.
  A build takes ~3 s.
- **`modprobe.d/xone-override.conf`**: `install` rules, so loading any xone module
  loads our build when one exists for the running kernel. Otherwise, or if anything
  fails, the stock module loads. `xone_wired` is never loaded, so wired pads stay on
  the kernel's `xpad`.
- **No automatic rebuild.** After a Bazzite update with a new kernel there's no build
  for it, so the stock driver loads (the old behaviour, bug included) until you re-run
  the installer. A kernel never loads a module built for another kernel.
- **`xone-stock-baseline`**: Bazzite's `kmod-xone` version when the pin was chosen.
  When Bazzite ships a different one, `install.sh` prints a WARNING.
- **SELinux:** udev's `modprobe` runs as `kmod_t`, which may only load files labelled
  `modules_object_t`. So `install.sh` adds a `semanage fcontext` rule for
  `/var/lib/xone-override`, and the build relabels its output. Without that, the first
  install (2026-12-22) loaded our `xone_gip` and `xone_dongle` from the sudo shell, but
  udev's later load of `xone_gip_gamepad` was denied (`avc: denied { module_load }`),
  and the stock gamepad module loaded on top of our bus module. Client modules now
  refuse to fall back to stock while our `xone_gip` is loaded.
- Status: `sudo xone-override status`. Logs: `journalctl -t xone-override`.

**When to remove it:** once Bazzite's `kmod-xone` is built from a dlundqvist tag after
0.5.8, or from a `master` commit that includes #225. Watch
[bazzite#6526](https://github.com/ublue-os/bazzite/issues/6526) and the
[dlundqvist/xone tags](https://github.com/dlundqvist/xone/tags). Then run
`pc/xbox-wireless-adapter/install.sh --remove` on each host, take
`xbox-wireless-adapter` out of their `host.conf` `COMPONENTS`, delete this component,
and test a warm reboot with the controller connected.

**To move the pin:** put a new commit in `xone-commit`, re-run the installer, and test.

### After each Bazzite update

Re-run the installer (the repo's `install.sh`, or just this component's). It builds
for the new kernel and switches over; the controller
drops once. If it prints a WARNING that `kmod-xone` changed, check #6526 and what the
new version is based on, and remove the override if the fixes are in.

### When it drops

Before replugging anything, capture the state:

```
journalctl -b -k --since -30min | grep -i -E 'xone|gip|usb 5-' > ~/xone-bad.log
```

## What happened

### USB hub (2026-12-08)

- The dongle was behind an external **VIA Labs USB 2.0 hub** (`2109:2813`, port
  `5-1.2`, together with the Logitech receiver). On one resume the hub failed to reset
  the dongle's port (`usb 5-1-port2: cannot reset (err = -71)`, "Maybe the USB cable
  is bad?"), dropped everything on it, and the dongle took 24 s to come back.
- **Change:** the hub is gone. The dongle and the Logitech receiver each have their
  own **passive extension cable** to a motherboard port. The dongle is now `5-2`,
  directly on the AMD Matisse xHCI root hub (480 Mb/s).
- After that, resumes on the stock driver were clean, but piston had shown the problem
  without a hub, and the next case proved the driver was still involved.

### Stuck after a warm reboot (2026-12-22)

- Rebooted into the UEFI setup (`systemctl reboot --firmware-setup`) and back, on
  Bazzite 45.20261217 with the stock `kmod-xone`. No suspend involved.
- The dongle enumerated and `xone_dongle` bound to it, but the controller never
  connected: controller light flashing, dongle light **off**, no `gip0.0` client.
- `sudo usbreset 045e:02e6` (USB port reset): no change.
- Deauthorizing and reauthorizing `5-2` (`/sys/bus/usb/devices/5-2/authorized` 0, then
  1), which makes the driver re-probe as if unplugged: no change, dongle light still
  off.
- **A physical replug fixed it**, with no re-pair needed. The controller connected 7 s
  after the dongle came back.
- Afterwards the dongle light kept flashing while the controller worked, because the
  dongle was left in pairing mode (`/sys/bus/usb/devices/5-2:1.0/pairing` = `1`). It's
  harmless; `echo 0 | sudo tee /sys/bus/usb/devices/5-2:1.0/pairing` turns it off.

Takeaways: a warm reboot is a trigger too, because the dongle stays powered and never
resets. And the stuck state survives both software resets, so only a **power cut**
clears it on the stock driver. That ruled out a software reset hook and led to the
upstream build.

## Driver research

Checked 2026-12-22 with the GitHub API. The stock driver here is
`kmod-xone-1000.0.0.git.1442.85e53359-2` (built 2026-12-16 from
OpenGamingCollective/xonedo), unchanged across Bazzite 45.20261207, 45.20261217 and
45.20261221 (kernels `7.3.6-ogc4.1` and `7.3.9-ogc1.1`).

Fork tree:

```
medusalix/xone                     original, abandoned
└─ dlundqvist/xone                 main upstream now (~1000★, active)
   └─ OpenGamingCollective/xonedo  what Bazzite builds (now via terrapkg)
      └─ jeanbottein/xonedo        one-person fork with resume fixes (0★)
```

- [ublue-os/bazzite#6526](https://github.com/ublue-os/bazzite/issues/6526) (open)
  asks Bazzite to build from dlundqvist/xone. Bazzite's reply (2026-12-07): the
  package now comes from terrapkg, built from the OGC xonedo branch, moving from xone
  0.5.7 to "the latest tagged xone release", **0.5.8**.
- **Moving to the OGC fork doesn't bring the fixes.** OGC's `v0.5.8-ogc1` is
  dlundqvist's `v0.5.8` (2026-03-13) plus "remove wired support" and a README change.
  dlundqvist `master` is **89 commits past v0.5.8**, with no newer tag, so a build of
  "the latest tag" gets none of them. An upstream maintainer said on 2026-12-17 that
  there's no release date yet; other distros' `xone-dkms-git` packages follow `master`.
- Fixes in dlundqvist `master` since v0.5.8 that matter here:
  - [#225](https://github.com/dlundqvist/xone/pull/225) (merged 2026-12-17): "full
    firmware load after mt76 warm reset", plus "stop the MAC and drain RX before a
    warm firmware reset" (12-15) and #272/#267 (firmware restart after a reset). A
    warm reset is exactly the reboot case: the dongle stays powered.
  - [#243](https://github.com/dlundqvist/xone/pull/243): drop clients that never start
    the GIP handshake. Also #248 (ignore associations for other stations), #244
    (suspend during firmware load) and #258 (ignore associations right after the radio
    starts).
  - "Remove auto pairing when the dongle is connected" (2026-12-17): probably why the
    stock driver leaves the dongle in pairing mode (flashing).
- [dlundqvist/xone#227](https://github.com/dlundqvist/xone/issues/227) (open):
  **"Reboot with a connected controller breaks dongle init … shutdown skips power-off
  on SYSTEM_RESTART"**. Same adapter (`045e:02e6`), AMD chipset xHCI, no hub, xone
  0.5.8: the 2026-12-22 failure here. The workaround reported there is to unload
  `xone_dongle` just before reboot, so the controller is powered off first. On
  2026-12-17 a reporter said `master` (51 commits past 0.5.8) fixed it for them with
  the workarounds removed.
- [dlundqvist/xone#226](https://github.com/dlundqvist/xone/issues/226) (closed
  2026-10-04): "OG wireless dongle repeatedly reconnect on boot and wakeup from sleep,
  unplug/replug stops the loop".
- Also upstream, 2026-12-22: "0.5.8 doesn't build on Linux 7.4" (#273/#274). Bazzite
  will need something newer than 0.5.8 once it moves to 7.4, which may force a tag.
- [jeanbottein/xonedo `26fc93f`](https://github.com/jeanbottein/xonedo/issues/33)
  (2026-12-07): reset the dongle after resume unless a pad is already connected.
  Evidence for a fix, not a fork to switch to.

## Other options considered

1. **Wait for Bazzite** to ship a build of dlundqvist `master` or a tag after 0.5.8.
   Still the long-term plan; the upstream build covers the meantime.
2. ~~**A sleep hook that resets the dongle after resume.**~~ Ruled out on 2026-12-22:
   a USB reset and a deauthorize/re-probe both left the stuck dongle stuck. Upstream
   notes that a warm reset can itself stall, which is what #225 is about.
3. **Switchable USB power:** put the dongle on a hub that supports per-port power
   switching (`uhubctl` lists supported models), and cut its power from a boot and
   resume hook. That's what the replug does. (The old VIA hub caused the -71 resets,
   so it would have to be a different one.)
4. **Unload `xone_dongle` before reboot or power-off** (the workaround from #227): a
   shutdown unit with `ExecStop=modprobe -r xone_gip_gamepad xone_dongle`, so the
   controller is powered off before the dongle goes through a warm reset. Covers reboot
   only, not resume. Untested here.
5. **Not ErP:** the BIOS "ErP Ready" setting cuts USB power only in S4/S5 (off,
   hibernate), not in suspend (S3).

## Firmware

- The driver loads the dongle's firmware at probe from
  `/usr/lib/firmware/xone_dongle_02e6.bin.xz`, which is part of the image (its hash is
  in the inventory). The upstream build uses the same file. There's no persistent
  dongle firmware to update from Linux.
- The motherboard's **BIOS is 4021 (2021-08-09)**. Check ASUS's ROG STRIX X570-I
  GAMING support page (BIOS & FIRMWARE) for newer versions, since USB resume fixes
  sometimes ship there. piston has the same board: compare BIOS versions.

## Sources

Researched 2026-12-08, updated 2026-12-22. Fork and commit status checked with the
GitHub API.

Bazzite:
- [ublue-os/bazzite#6526: xone: build from dlundqvist/xone to pick up fix for controllers stuck until dongle replug](https://github.com/ublue-os/bazzite/issues/6526)
- [ublue-os/bazzite#2367: Xbox Controller Unresponsive on Wake from Suspend](https://github.com/ublue-os/bazzite/issues/2367)
- [ublue-os/bazzite#3569: Xbox Wireless Adapter for Windows wakes PC but no control inputs](https://github.com/ublue-os/bazzite/issues/3569)
- [Bazzite help thread: Xbox Controller via Wireless Dongle Unresponsive after Wake from Suspend](https://www.answeroverflow.com/m/1344929160002535456)
- [Universal Blue help thread: USB Wake from Suspend, Driver or Device Responsibility?](https://www.answeroverflow.com/m/1344107800477040650)
- [DeckFilter: How I fixed my Xbox Wireless Adapter in Bazzite](https://deckfilter.app/blog/how-i-fixed-xbox-wireless-adapter-in-bazzite-linux/)
- Packaging: `akmods/xone/xone-kmod.spec` in [ublue-os/packages](https://github.com/ublue-os/packages)

Driver repositories:
- [dlundqvist/xone](https://github.com/dlundqvist/xone) (upstream),
  [OpenGamingCollective/xonedo](https://github.com/OpenGamingCollective/xonedo) (Bazzite's),
  [jeanbottein/xonedo](https://github.com/jeanbottein/xonedo)
- [dlundqvist/xone#225: fix: do a full firmware load after mt76 warm reset](https://github.com/dlundqvist/xone/pull/225)
- [dlundqvist/xone#227: Reboot with a connected controller breaks dongle init](https://github.com/dlundqvist/xone/issues/227)
- [dlundqvist/xone#243: dongle: drop clients that never start the GIP handshake](https://github.com/dlundqvist/xone/pull/243)
- [dlundqvist/xone#226: OG wireless dongle repeatedly reconnect on boot and wakeup from sleep](https://github.com/dlundqvist/xone/issues/226)
- [dlundqvist/xone#273: Error building on 7.4 kernel](https://github.com/dlundqvist/xone/issues/273)
- [jeanbottein/xonedo#33: Dongle deaf after a resume: pads can't connect until a replug](https://github.com/jeanbottein/xonedo/issues/33)
- [jeanbottein/xonedo#20: Dongle stops working after a reboot, resume or driver reload (warm start)](https://github.com/jeanbottein/xonedo/issues/20)
- [jeanbottein/xonedo PR #4: fix: warm restart and stuck pairing](https://github.com/jeanbottein/xonedo/pull/4)
- [jeanbottein/xonedo PR #7: supermcuack, the fork's main line](https://github.com/jeanbottein/xonedo/pull/7)

Other:
- [Linux Mint Forums: Xbox One Controller connected but not working after resume from suspend](https://forums.linuxmint.com/viewtopic.php?t=449360) (moving off a hub helped)
- [ASUS ROG STRIX X570-I GAMING support (BIOS & FIRMWARE)](https://www.asus.com/supportonly/ROG%20STRIX%20X570-I%20GAMING/HelpDesk_BIOS/)
- [GamingOnLinux: Open Gaming Collective formed](https://www.gamingonlinux.com/2026/01/open-gaming-collective-ogc-formed-to-push-linux-gaming-even-further/page=1/)
