#!/usr/bin/env bash
# Install every .deb in /debs on a clean system and check that the result loads.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
rm -rf /var/lib/apt/lists/*
apt-get update -qq
shopt -s nullglob
apt-get install -y -qq --no-install-recommends /debs/centreon*.deb /debs/lib*.deb

missing=$(
    dpkg-query -W -f='${db:Status-Status} ${Package}\n' 'centreon*' |
        awk '$1 == "installed" {print $2}' | xargs dpkg -L | while read -r f; do
        if [[ -f $f && $(head -c4 "$f" | tr -d '\0') == $'\x7fELF' ]]; then
            ldd "$f" | grep 'not found' | sed "s|^|$f:|" || true
        fi
    done
)
if [[ -n $missing ]]; then
    printf 'unresolved libraries:\n%s\n' "$missing" >&2
    exit 1
fi

centengine -v /etc/centreon-engine/centengine.cfg
cbd -v
