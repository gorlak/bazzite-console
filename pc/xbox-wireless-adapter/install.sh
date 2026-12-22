#!/usr/bin/bash
# Run upstream xone instead of Bazzite's kmod-xone for the Xbox Wireless Adapter
# (see README.md). Run as your user; it calls sudo where needed. Needs no host
# settings, so it can be run alone as well as from the repo's install.sh.
#   ./install.sh           install, or re-run after a Bazzite update with a new kernel
#                          (until then the stock driver loads)
#   ./install.sh --remove  go back to Bazzite's stock xone
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

if [[ "${1:-}" == --remove ]]; then
    sudo rm -f /etc/modprobe.d/xone-override.conf
    if [[ -x /usr/local/bin/xone-override ]]; then
        sudo /usr/local/bin/xone-override swap || true   # hooks are gone, so this loads stock
    fi
    sudo rm -rf /usr/local/bin/xone-override /etc/xone-override /var/lib/xone-override
    sudo semanage fcontext -d '/var/lib/xone-override(/.*)?' 2>/dev/null || true
    echo "Removed. Bazzite's stock xone is loaded."
    exit 0
fi

sudo install -D -m755 bin/xone-override /usr/local/bin/xone-override
sudo install -D -m644 xone-commit /etc/xone-override/commit
sudo install -D -m644 xone-stock-baseline /etc/xone-override/stock-baseline
sudo install -D -m644 modprobe.d/xone-override.conf /etc/modprobe.d/xone-override.conf
# SELinux: let udev's modprobe load modules from our build directory.
sudo semanage fcontext -a -t modules_object_t '/var/lib/xone-override(/.*)?' &>/dev/null ||
    sudo semanage fcontext -m -t modules_object_t '/var/lib/xone-override(/.*)?'
[[ -d /var/lib/xone-override ]] && sudo restorecon -R /var/lib/xone-override
sudo /usr/local/bin/xone-override ensure
# The first install loaded a stock client module (SELinux denial, 2026-12-22):
# make sure everything that's loaded is ours.
grep -q 'running:  upstream build' <<<"$(sudo /usr/local/bin/xone-override status)" ||
    sudo /usr/local/bin/xone-override swap
sudo /usr/local/bin/xone-override status
