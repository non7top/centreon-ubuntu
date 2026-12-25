#!/bin/sh
set -e

for dir in lib spool log cache; do
    install -d -m 0775 -o centreon-engine -g centreon-engine "/var/$dir/pnp4nagios"
done
usermod -a -G centreon-engine www-data

if command -v a2enconf >/dev/null; then
    a2enmod -q rewrite
    a2enconf -q pnp4nagios
fi
if [ -d /run/systemd/system ]; then
    systemctl daemon-reload
fi
