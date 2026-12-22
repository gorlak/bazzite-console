#!/usr/bin/bash
# Install scootscoot's HDMI-CEC config. Run as your user; it calls sudo where needed.
set -euo pipefail
if [[ "$(hostname -s)" != scootscoot && "${FORCE:-}" != 1 ]]; then
    echo "This is scootscoot's config; this machine is $(hostname -s). Set FORCE=1 to override." >&2
    exit 1
fi
cd "$(dirname "$(readlink -f "$0")")"
REPO=$PWD

# User-level: cecd override (symlink so the repo copy is the live one).
mkdir -p ~/.config/cecd/config.d
ln -sfn "$REPO/cecd/99-zz-local.toml" ~/.config/cecd/config.d/99-zz-local.toml

# System-level.
sudo install -D -m755 bin/cec-power /usr/local/bin/cec-power
sudo install -D -m755 bin/cec-guide-switch /usr/local/bin/cec-guide-switch
sudo install -D -m644 systemd/pulse8-cec-inputattach@.service.d/10-restart.conf \
    /etc/systemd/system/pulse8-cec-inputattach@.service.d/10-restart.conf
sudo install -m644 systemd/cec-power-boot.service systemd/cec-power-sleep.service \
    systemd/cec-power-resume.service /etc/systemd/system/
# Bazzite's hardware setup masks this after some updates; see cec-power.
sudo systemctl unmask pulse8-cec-inputattach@.service
sudo systemctl daemon-reload
sudo systemctl enable cec-power-boot.service cec-power-sleep.service cec-power-resume.service

install -D -m644 systemd/user/cec-guide-switch.service ~/.config/systemd/user/cec-guide-switch.service
systemctl --user daemon-reload
systemctl --user enable cec-guide-switch.service
systemctl --user restart cec-guide-switch.service
[[ -e /dev/cec0 ]] || sudo systemctl restart pulse8-cec-inputattach@ttyACM0.service
busctl --user call com.steampowered.CecDaemon1 /com/steampowered/CecDaemon1/Daemon \
    com.steampowered.CecDaemon1.Config1 Reload 2>/dev/null || true
echo "Installed."
