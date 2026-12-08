# sysadmin-bazzite

Configuration for Bazzite (Steam game mode) gaming appliances that sit under a TV,
meant to behave like a game console.

What every machine should do (power, input switching, controller) is in
[`BEHAVIOR.md`](BEHAVIOR.md): states and transitions that don't depend on the hardware.
Each host's topic READMEs record how they meet it and which rows are verified.

## Layout

```
hosts/<hostname>/            one directory per machine
  README.md                  hardware summary and a table of topics
  install.sh                 runs every topic's install.sh
  <topic>/                   e.g. cec/, controller/
    README.md                what it does, and why
    install.sh               installs just this topic
    ...                      scripts, units, config files
tools/                       hardware utilities that aren't tied to a host
BEHAVIOR.md                  desired behavior, the same for every host
```

## Hosts

| Host | Hardware | Topics |
|---|---|---|
| [`scootscoot`](hosts/scootscoot/) | LG TV, Marantz CINEMA 60, Pulse-Eight CEC adapter, Xbox controller (xone) | [`cec`](hosts/scootscoot/cec/), [`controller`](hosts/scootscoot/controller/) |
| *(second machine)* | Sony TV, Denon receiver | not added yet |

Hosts are kept separate on purpose: their TVs, receivers and adapters differ. Shared
pieces move into a common directory once a second host shows what really is shared.

## Install

On the machine itself, as your user (the scripts use sudo where needed and refuse to
run on the wrong hostname):

```
hosts/$(hostname -s)/install.sh          # every topic
hosts/$(hostname -s)/cec/install.sh      # one topic
```

Re-running is safe. Config that should track the repo (such as the `cecd` override) is
symlinked; files under `/etc` and `/usr/local` are copied, so re-run the installer
after changing them.

## Tools

- [`tools/inventory`](tools/inventory): hardware and software report as markdown (OS
  image, kernel, BIOS, USB devices, xone driver and dongle firmware, Pulse-Eight
  firmware, CEC bus). No sudo. Save it as `hosts/<hostname>/inventory.md` on each
  machine and diff them.
- [`tools/pulse8-config`](tools/pulse8-config): reads, and with `--disable` turns off,
  the Pulse-Eight CEC adapter's stored *autonomous mode* and *auto power on*. With them
  on, the adapter wakes the TV ~30 s after the PC shuts down.
