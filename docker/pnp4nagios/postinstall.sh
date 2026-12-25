#!/bin/sh
set -e

for dir in lib/pnp4nagios spool/pnp4nagios log/pnp4nagios log/pnp4nagios/kohana cache/pnp4nagios; do
    install -d -m 0775 -o centreon-engine -g centreon-engine "/var/$dir"
done
usermod -a -G centreon-engine www-data

if command -v a2enconf >/dev/null; then
    a2enmod -q rewrite
    a2enconf -q pnp4nagios
fi
if [ -d /run/systemd/system ]; then
    systemctl daemon-reload
fi
