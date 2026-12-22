# bazzite-console

Configuration for [Bazzite](https://bazzite.gg) PCs that sit under a TV in Steam game
mode, set up to behave like a game console:

- Turning the PC on, or waking it, turns on the TV and AV receiver and switches them to
  the PC. Sleeping or shutting down puts them in standby, unless you're watching
  something else.
- The Xbox button switches the TV and receiver to the PC, the way an Apple TV remote
  does.
- The Xbox Wireless Adapter keeps working across suspend and reboot.

This is one person's setup for specific hardware, shared in case the findings help
someone else. The installer picks the host config matching the machine's hostname and
won't install another host's config without `FORCE=1`. Read the scripts before
adapting them to your own hardware.

## Findings that may be useful elsewhere

Details, logs and dates are in the component READMEs.

**HDMI-CEC with a Pulse-Eight USB adapter on Bazzite**
([`pc/pulse-eight-cec-adapter`](pc/pulse-eight-cec-adapter/))

- **TV turns itself back on ~30 s after shutdown:** the Pulse-Eight adapter's own
  EEPROM had *auto power on* (and *autonomous mode*) enabled. cecd never changes them,
  and the kernel driver writes the EEPROM only with `persistent_config=1`.
  [`tools/pulse8-config`](tools/pulse8-config) reads and clears them. (The driver does
  turn autonomous mode on in the adapter's working memory whenever it claims a logical
  address, so a read while CEC is running always shows it on.)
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
([`pc/xbox-wireless-adapter`](pc/xbox-wireless-adapter/))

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
pc/<brand>-<device>/         hardware in the PC that we install code for
  README.md                  what it does, why, and what was found
  install.sh                 installs it, with settings from the host's host.conf
  ...                        scripts, units, config files
av/<brand>-<device>.md       TVs and receivers: general CEC notes, then per-model quirks
install.sh                   installs hosts/$HOST (default: this machine's hostname)
hosts/<hostname>/            one directory per machine
  README.md                  hardware, CEC topology, behavior status table
  host.conf                  the components it uses and their per-host settings
  inventory.md               hardware and software versions (tools/inventory)
tools/                       hardware utilities run by hand
```

[`BEHAVIOR.md`](BEHAVIOR.md) describes what every machine should do as states and
transitions, independent of the hardware. Each host README maps those rows to the
implementation and records which ones have been verified on its hardware.

## Hosts

| Host | TV and receiver | PC components |
|---|---|---|
| [`scootscoot`](hosts/scootscoot/) | [LG TV](av/lg-tv.md), [Marantz CINEMA 60](av/marantz-receiver.md) | [Pulse-Eight](pc/pulse-eight-cec-adapter/), [Xbox Wireless Adapter](pc/xbox-wireless-adapter/) |
| piston | Sony TV, Denon receiver | Pulse-Eight, Xbox Wireless Adapter. Not added yet |

The components are the same on both machines; what differs per host (physical
address, logical address type, serial device) is in its `host.conf`.

## Requirements

Everything the scripts use ships in the Bazzite image (tested on `bazzite-deck:stable`
45.20261221). No layered packages, `-dx` image, Homebrew (`ujust bazzite-cli`) or
containers are needed; the compiler, `make`, `git` and kernel headers used to build
xone are part of the base image. Beyond that:

- **CEC:** run `ujust cec-mode native` once, as your user, not with sudo. The CEC
  device is opened through the desktop session's device access, so no group is needed.
- **`tools/pulse8-config` run by hand** (the installer runs it with sudo): needs the
  serial port, so your user must be in `dialout`.
  On Bazzite the group is defined in `/usr/lib/group`, so copy its line into
  `/etc/group` first:
  `grep '^dialout:' /usr/lib/group | sudo tee -a /etc/group && sudo usermod -aG dialout $USER`,
  then log out and back in.
- **Controller (upstream xone build):** Secure Boot must be off, or the module must
  be signed with a key you've enrolled; the build doesn't sign it. You also need a
  network connection the first time it's installed, to clone dlundqvist/xone.

## Install

On the machine itself, as your user. The scripts call sudo where needed.

```
./install.sh                             # hosts/$(hostname -s): host.conf, then its components
HOST=<name> ./install.sh                 # pick the host explicitly (FORCE=1 if it isn't this machine)
pc/xbox-wireless-adapter/install.sh      # one component on its own
```

Re-running is safe. Everything is copied or generated (nothing is symlinked into the
repo), so re-run the installer after changing a file or `host.conf`.

To add a host, the easiest way is to open the repo in
[Claude Code](https://claude.com/claude-code) on the new machine and ask it to set the
machine up. [`CLAUDE.md`](CLAUDE.md) has the steps, and Claude will ask you to watch
the TV where it needs to. By hand, follow "Bringing up a new host" in
[`BEHAVIOR.md`](BEHAVIOR.md): copy `hosts/scootscoot/` to `hosts/<hostname>/`, fill in
`host.conf` (the physical address comes from `cec-ctl -d /dev/cec0` with the receiver
on), and replace `inventory.md` with `tools/inventory` output.

## Tools

- [`tools/inventory`](tools/inventory): hardware and software report as markdown: OS
  image, kernel, BIOS, USB devices, xone driver and dongle firmware, Pulse-Eight
  firmware, and the CEC bus. Needs no sudo and leaves out serial numbers. Save it as
  `hosts/<hostname>/inventory.md` on each machine and diff them.
- [`tools/pulse8-config`](tools/pulse8-config): reads, and with `--disable` turns off,
  the Pulse-Eight CEC adapter's stored *autonomous mode* and *auto power on*. The
  Pulse-Eight installer runs it on every install.

## License

[MIT](LICENSE).
