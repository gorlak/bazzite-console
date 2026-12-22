#!/usr/bin/bash
# Install the Pulse-Eight HDMI-CEC power sync. Run as your user; it calls sudo
# where needed. Normally run by the repo's install.sh, which installs the
# host's settings first; run alone, it reads them from HOST_CONF.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
HOST_CONF=${HOST_CONF:-/etc/bazzite-console/host.conf}
if [[ ! -r "$HOST_CONF" ]]; then
    echo "No host settings at $HOST_CONF. Run the repo's install.sh instead." >&2
    exit 1
fi
# shellcheck source=/dev/null
. "$HOST_CONF"
: "${CEC_LOGICAL_ADDRESS:?not set in $HOST_CONF}"
CEC_TTY=${CEC_TTY:-ttyACM0}
[[ -n "${CEC_FALLBACK_PA:-}" ]] ||
    echo "warning: no CEC_FALLBACK_PA in $HOST_CONF; waking with HDMI down won't work" >&2

# User-level: cecd override, generated from the template and host settings.
mkdir -p ~/.config/cecd/config.d
rm -f ~/.config/cecd/config.d/99-zz-local.toml   # was a symlink into the repo
sed "s/@CEC_LOGICAL_ADDRESS@/$CEC_LOGICAL_ADDRESS/" cecd/99-zz-local.toml.in \
    > ~/.config/cecd/config.d/99-zz-local.toml

# System-level.
sudo install -D -m755 bin/cec-power /usr/local/bin/cec-power
sudo install -D -m755 bin/cec-guide-switch /usr/local/bin/cec-guide-switch
sudo install -D -m644 systemd/pulse8-cec-inputattach@.service.d/10-restart.conf \
    /etc/systemd/system/pulse8-cec-inputattach@.service.d/10-restart.conf
for unit in cec-power-boot.service cec-power-sleep.service cec-power-resume.service; do
    sed "s/@CEC_TTY@/$CEC_TTY/g" "systemd/$unit" |
        sudo install -m644 /dev/stdin "/etc/systemd/system/$unit"
done
# Bazzite's hardware setup masks this after some updates; see cec-power.
sudo systemctl unmask pulse8-cec-inputattach@.service
sudo systemctl daemon-reload
sudo systemctl enable cec-power-boot.service cec-power-sleep.service cec-power-resume.service

install -D -m644 systemd/user/cec-guide-switch.service ~/.config/systemd/user/cec-guide-switch.service
systemctl --user daemon-reload
systemctl --user enable cec-guide-switch.service
systemctl --user restart cec-guide-switch.service
# The adapter's own EEPROM must have autonomous mode and auto power on off, or it
# wakes the TV by itself ~30 s after the PC powers off (BEHAVIOR.md X4). Check every
# install, so a new or reset adapter gets fixed too. Needs the serial port, so CEC
# drops for a few seconds while inputattach is stopped.
sudo systemctl stop "pulse8-cec-inputattach@$CEC_TTY.service"
if ! sudo ../../tools/pulse8-config "/dev/$CEC_TTY" --disable; then
    echo "warning: couldn't check the adapter's autonomous mode; see tools/pulse8-config" >&2
fi
sudo systemctl start "pulse8-cec-inputattach@$CEC_TTY.service"
busctl --user call com.steampowered.CecDaemon1 /com/steampowered/CecDaemon1/Daemon \
    com.steampowered.CecDaemon1.Config1 Reload 2>/dev/null || true
echo "Installed."
