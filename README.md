# sysadmin-bazzite

Configuration for [Bazzite](https://bazzite.gg) PCs that sit under a TV in Steam game
mode, set up to behave like a game console:

- Turning the PC on, or waking it, turns on the TV and AV receiver and switches them to
  the PC. Sleeping or shutting down puts them in standby, unless you're watching
  something else.
- The Xbox button switches the TV and receiver to the PC, the way an Apple TV remote
  does.
- The Xbox Wireless Adapter keeps working across suspend and reboot.

This is one person's setup for specific hardware, shared in case the findings help
someone else. The scripts check the hostname and won't run on another machine without
`FORCE=1`. Read them before adapting them to your own hardware.

## Findings that may be useful elsewhere

Details, logs and dates are in the topic READMEs.

**HDMI-CEC with a Pulse-Eight USB adapter on Bazzite**
([`hosts/scootscoot/cec`](hosts/scootscoot/cec/))

- **TV turns itself back on ~30 s after shutdown:** the Pulse-Eight adapter's own
  EEPROM had *autonomous mode* and *auto power on* enabled. Neither the kernel driver
  nor cecd changes them. [`tools/pulse8-config`](tools/pulse8-config) reads and clears
  them.
- **TV and receiver ignore the PC:** on a bus where all three Playback logical
  addresses are taken, the PC falls back to CEC 2.0 "Backup" addresses, which CEC 1.4
  devices ignore. Using the Record device type works.
- **A Marantz receiver only wakes on System Audio Mode Request**, not on Image View On
  or Active Source.
- **No wake while the receiver is in standby:** without HDMI hotplug there's no EDID,
  so cecd resets the adapter's physical address to `f.f.f.f` as soon as anything sets
  it. Stop cecd briefly and set the address by hand.
- **CEC dead after a Bazzite update:** `bazzite-hardware-setup` masks
  `pulse8-cec-inputattach@.service` on desktop PCs, even in `ujust cec-mode native`.
- **`/dev/cec0` gone after resume:** inputattach exits on resume, so it needs
  `Restart=always`. And if anything holds the old node open across the suspend, the
  adapter comes back as `/dev/cec1`.

**Xbox Wireless Adapter (xone) on Bazzite**
([`hosts/scootscoot/controller`](hosts/scootscoot/controller/))

- Bazzite's `kmod-xone` (as of 2026-12) is xone 0.5.8, which predates the upstream
  warm-reset and reboot fixes. A dongle left powered through a reboot can get stuck
  until it's physically replugged; a USB reset or a driver re-probe doesn't help.
- dlundqvist/xone `master` fixes it. Building it locally is easy, because Bazzite
  ships the kernel headers. The catch is SELinux: udev's `modprobe` can only load
  modules labelled `modules_object_t`.
- A USB hub between the dongle and the PC caused separate resume failures
  (`cannot reset (err = -71)`).

## Layout

```
BEHAVIOR.md                  desired behavior, the same for every host
hosts/<hostname>/            one directory per machine
  README.md                  hardware summary and a table of topics
  inventory.md               hardware and software versions (tools/inventory)
  install.sh                 runs every topic's install.sh
  <topic>/                   e.g. cec/, controller/
    README.md                what it does, why, and what was found
    install.sh               installs just this topic
    ...                      scripts, units, config files
tools/                       hardware utilities that aren't tied to a host
```

[`BEHAVIOR.md`](BEHAVIOR.md) describes what every machine should do as states and
transitions, independent of the hardware. Each topic README maps those rows to its
implementation and records which ones have been verified on the real hardware.

## Hosts

| Host | Hardware | Topics |
|---|---|---|
| [`scootscoot`](hosts/scootscoot/) | LG TV, Marantz CINEMA 60, Pulse-Eight CEC adapter, Xbox Wireless Adapter | [`cec`](hosts/scootscoot/cec/), [`controller`](hosts/scootscoot/controller/) |
| *(second machine)* | Sony TV, Denon receiver | not added yet |

Hosts are kept separate on purpose, because their TVs, receivers and adapters differ.
Shared pieces will move into a common directory once a second host shows what really
is shared.

## Install

On the machine itself, as your user. The scripts call sudo where needed and refuse to
run on the wrong hostname.

```
hosts/$(hostname -s)/install.sh          # every topic
hosts/$(hostname -s)/cec/install.sh      # one topic
```

Re-running is safe. Config that should track the repo (such as the `cecd` override) is
symlinked. Files under `/etc` and `/usr/local` are copied, so re-run the installer
after changing them.

## Tools

- [`tools/inventory`](tools/inventory): hardware and software report as markdown: OS
  image, kernel, BIOS, USB devices, xone driver and dongle firmware, Pulse-Eight
  firmware, and the CEC bus. Needs no sudo and leaves out serial numbers. Save it as
  `hosts/<hostname>/inventory.md` on each machine and diff them.
- [`tools/pulse8-config`](tools/pulse8-config): reads, and with `--disable` turns off,
  the Pulse-Eight CEC adapter's stored *autonomous mode* and *auto power on*.

## License

[MIT](LICENSE).
