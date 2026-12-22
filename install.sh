#!/usr/bin/bash
# Install a host: its settings (hosts/<host>/host.conf), then each pc/ component it
# lists. Run as your user; the components call sudo where needed.
#   ./install.sh                 the host named like this machine
#   HOST=<name> ./install.sh     another host's config (needs FORCE=1 on the wrong machine)
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
this=$(hostname -s)
HOST=${HOST:-$this}
conf=hosts/$HOST/host.conf
if [[ ! -r "$conf" ]]; then
    echo "No $conf. Hosts: $(cd hosts && ls -d -- */ | tr -d / | tr '\n' ' ')" >&2
    exit 1
fi
if [[ "$HOST" != "$this" && "${FORCE:-}" != 1 ]]; then
    echo "This is $HOST's config; this machine is $this. Set FORCE=1 to override." >&2
    exit 1
fi
sudo install -D -m644 "$conf" /etc/bazzite-console/host.conf
# shellcheck source=/dev/null
. "$conf"
for c in "${COMPONENTS[@]}"; do
    echo "== $c"
    "pc/$c/install.sh"
done
