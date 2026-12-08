#!/usr/bin/bash
# Install all of scootscoot's topics. Each topic's install.sh can also be run alone.
set -euo pipefail
if [[ "$(hostname -s)" != scootscoot && "${FORCE:-}" != 1 ]]; then
    echo "This is scootscoot's config; this machine is $(hostname -s). Set FORCE=1 to override." >&2
    exit 1
fi
cd "$(dirname "$(readlink -f "$0")")"
for topic in */install.sh; do
    echo "== ${topic%/install.sh}"
    "./$topic"
done
