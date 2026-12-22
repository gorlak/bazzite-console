# CLAUDE.md

System configuration for Bazzite gaming appliances. See README.md for layout.

## Conventions

- Organised by hardware, named `<brand>-<device>`:
  - `pc/<brand>-<device>/`: hardware in the PC we install code for. A README (what and
    *why*: quirks, what was tried, dates) and an idempotent `install.sh`. No host
    specifics in the code: per-host values go in `hosts/<host>/host.conf`
    (`/etc/bazzite-console/host.conf` when installed).
  - `av/<brand>-<device>.md`: TVs and receivers. General CEC notes first, then one
    section per model with its quirks. No code.
  - `hosts/<hostname>/`: README (hardware, CEC topology, behavior status), `host.conf`,
    `inventory.md`. The root `install.sh` installs `hosts/$HOST/host.conf` (default:
    the hostname; another host needs `FORCE=1`), then runs the components it lists.
  - `tools/`: utilities run by hand.
- The other machine, piston (Sony TV, Denon receiver), has the same PC components. Add
  settings to `host.conf` when it needs them; don't guess them in advance.
- `BEHAVIOR.md` is the hardware-independent spec. Host READMEs map its rows to
  the implementation with a verified / not tested status. Change the spec only when
  the user changes what they want, not to match an implementation.
- Installers run as the user and call `sudo` themselves. Keep the hostname guard in
  the root installer.
- Copy or generate files into `/etc`, `/usr/local` and `~/.config`; don't symlink into
  the repo, so renaming or moving the checkout doesn't break anything.
- **Never commit or push.** The user makes all commits: leave changes in the working
  tree and summarize what changed. Put the reasoning in the component or host README.
- Verify on the real hardware (ask the user to watch the TV etc.) before calling
  something fixed.
- **The repo is public.** Keep serial numbers, MAC addresses, IP addresses, home
  paths, usernames and anything about where the machines are out of committed files
  (logs, inventories, unit files). Device and model names are fine.

## Setting up a new host

When asked to set up this machine, or when `hosts/$(hostname -s)/` doesn't exist,
follow "Bringing up a new host" in `BEHAVIOR.md`. Work out the facts from the machine
instead of asking for them, and ask the user only for what you can't see (which input
the PC is on, what's on screen, whether the TV came on).

1. Run `tools/inventory` (no sudo) and save it as `hosts/<hostname>/inventory.md`.
   Read it back for anything private before going on.
2. Match the hardware against `pc/` and `av/`. If the PC has hardware we have no
   component for (no Pulse-Eight, a different controller), say so: don't install a
   component for hardware that isn't there, and don't write a new one without asking.
3. Find the CEC facts, as the user:
   - `cec-ctl -d /dev/cec0 -S` for the topology. The receiver must be on: in standby
     it may not pass the PC's EDID, and then the physical address reads `f.f.f.f`.
   - The PC's physical address (`CEC_FALLBACK_PA`), from `cec-ctl -d /dev/cec0`.
   - Which Playback logical addresses (4, 8, 11) other devices hold. All three taken
     → `CEC_LOGICAL_ADDRESS=record`.
   - The adapter's stored settings: `./install.sh` turns off autonomous mode and auto
     power on (via `tools/pulse8-config --disable`). Check its output says so; autonomous mode reading 1 beforehand is normal (the kernel
     driver sets it while CEC runs), auto power on reading 1 is not.
4. Write `hosts/<hostname>/host.conf` and `README.md` from scootscoot's, with this
   host's topology and a behavior status table where every row starts "not tested".
5. For each TV and receiver, add a model section to its `av/<brand>-<device>.md`, or
   create the file (general notes first, then models). Record only what was observed.
6. Have the user run `./install.sh`, then walk the `BEHAVIOR.md` rows with them
   watching the TV, and fill in the status table as each row is verified.

## Bazzite specifics

- `/usr` is read-only (ostree). Use `/etc` for system config and units, `/usr/local`
  (writable) for scripts, `~/.config` for user config and user units.
- System groups such as `dialout` live in `/usr/lib/group`; copy the line into
  `/etc/group` before `usermod -aG`.
- Run `ujust` recipes as the user, **not** with sudo: they call sudo themselves and
  also manage `systemctl --user` units.
- Claude has no passwordless sudo here. Give the user exact commands to run.
- Suspend via `systemctl suspend` is denied from this session (polkit); ask the user to
  use Steam → Power instead.
- Steam rewrites some config (e.g. `~/.config/cecd/config.d/99-steamos-manager.toml`).
  Override with a file that sorts later rather than editing it.

## Debugging

- `journalctl -b -1` covers the previous boot, which is useful for shutdown behaviour.
- Component READMEs list their own log commands and debug switches.
