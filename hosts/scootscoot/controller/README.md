# scootscoot: Xbox controller

Xbox Wireless Controller through the **Xbox Wireless Adapter for Windows**
(`045e:02e6`, "XBOX ACC", rev 1.00), driven by the out-of-tree **xone** driver
(`xone_dongle` / `xone_gip`). InputPlumber manages the controller for Steam.

Nothing to install yet: the fix so far is physical (see below). Hardware and versions
are in [`../inventory.md`](../inventory.md).

Target: row K1 in [`BEHAVIOR.md`](../../../BEHAVIOR.md) (reconnects after resume, never
needs a replug or re-pair). Status 2026-12-22: about nine clean resumes since the
hub was removed, but **failed after a warm reboot** (below). Not met.

## Problem

After suspend/resume the controller starts dropping, repeatedly. Only unplugging the
dongle, plugging it back in and re-pairing the controller makes it stable again. Seen
on both machines (same hub, motherboard, adapter and controller).

## What we found (2026-12-08)

- The dongle was behind an external **VIA Labs USB 2.0 hub** (`2109:2813`, port
  `5-1.2`, together with the Logitech receiver). On one resume (15:47) the hub failed to
  reset the dongle's port (`usb 5-1-port2: cannot reset (err = -71)`, "Maybe the USB
  cable is bad?"), dropped everything on it, and the dongle took 24 s to come back.
- **Change:** the hub is gone. The dongle and the Logitech receiver each have their own
  **passive extension cable** to a motherboard port. The dongle is now `5-2`, direct on
  the AMD Matisse xHCI root hub (480 Mb/s).
- **Result so far:** clean resumes at 16:10 (15 s asleep) and 16:21 (3.7 min asleep).
  The controller was back within ~3 s each time. Keep testing: the other machine
  showed the problem without the hub too.

## Driver status: the bug is still in Bazzite's xone

Checked against this machine's versions: Bazzite `45.20261207`, kernel
`7.3.6-ogc4.1`, `kmod-xone-1000.0.0.git.1442.85e53359`.

Fork tree (GitHub API, 2026-12-08):

```
medusalix/xone                     original, abandoned
└─ dlundqvist/xone                 main upstream now (~1000★, active)
   └─ OpenGamingCollective/xonedo  what Bazzite builds (ublue-os/packages akmods/xone/xone-kmod.spec)
      └─ jeanbottein/xonedo        one-person fork with resume fixes (0★)
```

- [ublue-os/bazzite#6526](https://github.com/ublue-os/bazzite/issues/6526) (opened
  2026-12-07, open): **same kmod version, kernel and adapter as here**; a controller
  is stuck until the dongle is replugged. It asks Bazzite to build from dlundqvist/xone
  or pick up its fixes.
- The OGC fork has had no driver fixes since 2026-03-13 (only README / "remove wired
  support" on 2026-12-07). It is **40 commits behind** dlundqvist/xone.
- Upstream fixes missing from Bazzite's build:
  - [dlundqvist/xone#243](https://github.com/dlundqvist/xone/pull/243) (merged
    2026-12-06): drop a controller that associates but never starts the GIP handshake,
    so it reconnects on its own instead of being stuck until the dongle is replugged.
  - #248 (ignore association requests for other stations), #244 (suspend during
    firmware load).
  - [#226](https://github.com/dlundqvist/xone/issues/226) (closed 2026-10-04): "OG
    wireless dongle repeatedly reconnect on boot and wakeup from sleep, unplug/replug
    stops the loop". That is this symptom on this adapter model.
- Still open upstream: [dlundqvist/xone#225](https://github.com/dlundqvist/xone/pull/225),
  "full firmware load after mt76 warm reset". It covers a dongle that stays powered
  through suspend ("warm"), whose firmware reload stalls with -71/-110/-121 until
  replugged.
- [jeanbottein/xonedo `26fc93f`](https://github.com/jeanbottein/xonedo/issues/33)
  (2026-12-07): reset the dongle after resume unless a pad is already connected
  (reported: 19 resumes, no deaf dongle). Evidence for a fix, not a fork to switch to.
- The OGC fork *does* have the March resume work (#184 "boot and resume reinit", #185
  "sleep-wake fix"). An older Bazzite image on the other machine wouldn't.

## Stuck after a warm reboot (2026-12-22)

- Rebooted into the UEFI setup (`systemctl reboot --firmware-setup`) and back.
  Bazzite 45.20261217, `kmod-xone` unchanged. No suspend involved.
- The dongle enumerated and `xone_dongle` bound to it, but the controller never
  connected: controller light flashing, dongle light **off**, no `gip0.0` client.
- `sudo usbreset 045e:02e6` (USB port reset): no change.
- Deauthorize/reauthorize `5-2` (`/sys/bus/usb/devices/5-2/authorized` 0 then 1,
  which makes the driver re-probe as if unplugged): no change, dongle light still off.
- **Physical replug fixed it**, with no re-pair needed: the controller connected 7 s
  after the dongle came back.
- Afterwards the dongle light kept flashing with the controller working: the dongle
  was left in pairing mode (`/sys/bus/usb/devices/5-2:1.0/pairing` = `1`). Harmless;
  `echo 0 | sudo tee /sys/bus/usb/devices/5-2:1.0/pairing` turns it off.
- Log: `~/xone-bad.log` (captured before the resets).

Takeaways: a warm reboot is a trigger too (the dongle stays powered, so it never
resets). And the stuck state survives both software resets, so it needs a **power
cut**. That rules out the sleep-hook option below.

## Options if drops come back

1. **Wait for Bazzite** to rebuild xone from dlundqvist/xone: watch #6526 and add
   versions and symptoms there. Building the kmod ourselves (Secure Boot signing,
   every kernel update) isn't worth it.
2. ~~**Sleep hook** that resets the dongle after resume.~~ Ruled out 2026-12-22: a
   USB reset and a deauthorize/re-probe both left the stuck dongle stuck.
   Upstream notes that a warm reset can itself stall, which is what #225 is about.
3. **Switchable USB power:** put the dongle on a hub that supports per-port power
   switching (`uhubctl` lists supported models), and cut its power from a boot and
   resume hook. That's what the replug does. (The old VIA hub caused the -71 resets;
   use a different one.)
4. **Not ErP:** the BIOS "ErP Ready" setting cuts USB power only in S4/S5 (off,
   hibernate), not in suspend (S3).

## After each Bazzite update

Check whether xone changed:

```
rpm -q kmod-xone          # was 1000.0.0.git.1442.85e53359-2
```

If it did, look at #6526, and drop anything above that the new build makes redundant.

## When it drops

Before replugging anything, capture the state:

```
journalctl -b -k --since -30min | grep -i -E 'xone|gip|usb 5-' > ~/xone-bad.log
```

## Firmware

- Dongle firmware is loaded by the driver at probe from
  `/usr/lib/firmware/xone_dongle_02e6.bin.xz` (part of the image; hash in the
  inventory). There's no persistent dongle firmware to update from Linux.
- The motherboard's **BIOS is 4021 (2021-08-09)**. Check ASUS's ROG STRIX X570-I
  GAMING support page (BIOS & FIRMWARE) for newer versions, since USB resume fixes
  sometimes ship there. The other machine has the same board: compare BIOS versions.

## Sources

Researched 2026-12-08. Fork and commit status checked with the GitHub API.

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
- [dlundqvist/xone#243: dongle: drop clients that never start the GIP handshake](https://github.com/dlundqvist/xone/pull/243)
- [dlundqvist/xone#225: fix: do a full firmware load after mt76 warm reset](https://github.com/dlundqvist/xone/pull/225)
- [dlundqvist/xone#226: OG wireless dongle repeatedly reconnect on boot and wakeup from sleep](https://github.com/dlundqvist/xone/issues/226)
- [jeanbottein/xonedo#33: Dongle deaf after a resume: pads can't connect until a replug](https://github.com/jeanbottein/xonedo/issues/33)
- [jeanbottein/xonedo#20: Dongle stops working after a reboot, resume or driver reload (warm start)](https://github.com/jeanbottein/xonedo/issues/20)
- [jeanbottein/xonedo PR #4: fix: warm restart and stuck pairing](https://github.com/jeanbottein/xonedo/pull/4)
- [jeanbottein/xonedo PR #7: supermcuack, the fork's main line](https://github.com/jeanbottein/xonedo/pull/7)

Other:
- [Linux Mint Forums: Xbox One Controller connected but not working after resume from suspend](https://forums.linuxmint.com/viewtopic.php?t=449360) (moving off a hub helped)
- [ASUS ROG STRIX X570-I GAMING support (BIOS & FIRMWARE)](https://www.asus.com/supportonly/ROG%20STRIX%20X570-I%20GAMING/HelpDesk_BIOS/)
- [GamingOnLinux: Open Gaming Collective formed](https://www.gamingonlinux.com/2026/01/open-gaming-collective-ogc-formed-to-push-linux-gaming-even-further/page=1/)
