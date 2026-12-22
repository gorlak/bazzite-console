# CLAUDE.md

System configuration for Bazzite gaming appliances. See README.md for layout.

## Conventions

- One directory per machine (`hosts/<hostname>/`), one folder per topic inside it
  (`cec/`, `controller/`, ...). Each topic has a README (what and *why*: hardware
  quirks, what was tried, dates) and an idempotent `install.sh`.
- Don't share code between hosts yet. The second machine (Sony TV, Denon receiver) has
  different hardware; factor out common pieces only once both hosts exist in the repo.
  Hardware utilities that are genuinely host-independent go in `tools/`.
- `BEHAVIOR.md` is the hardware-independent spec. Topic READMEs map its rows to
  their implementation with a verified / not tested status. Change the spec only when
  the user changes what they want, not to match an implementation.
- Installers run as the user and call `sudo` themselves. Keep the hostname guard.
- Copy files into `/etc` and `/usr/local`; symlink user-level config into the repo only
  when the live file should track it. Installing a moved or renamed file means
  re-pointing symlinks.
- **Never commit or push.** The user makes all commits: leave changes in the working
  tree and summarize what changed. Put the reasoning in the topic README.
- Verify on the real hardware (ask the user to watch the TV etc.) before calling
  something fixed.
- **The repo is public.** Keep serial numbers, MAC addresses, IP addresses, home
  paths, usernames and anything about where the machines are out of committed files
  (logs, inventories, unit files). Device and model names are fine.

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
- Topic READMEs list their own log commands and debug switches.
