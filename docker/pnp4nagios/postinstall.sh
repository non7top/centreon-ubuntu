#!/bin/sh
set -e

for dir in lib spool log; do
    install -d -m 0775 -o centreon-engine -g centreon-engine "/var/$dir/pnp4nagios"
done
# owned by www-data: a running php-fpm does not see the new group until restarted
for dir in log/pnp4nagios/kohana cache/pnp4nagios; do
    install -d -m 0775 -o www-data -g centreon-engine "/var/$dir"
done
usermod -a -G centreon-engine www-data

if command -v a2enconf >/dev/null; then
    a2enmod -q rewrite
    a2enconf -q pnp4nagios
fi
if [ -d /run/systemd/system ]; then
    systemctl daemon-reload
fi
