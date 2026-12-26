#!/usr/bin/env bash
# Install the whole central on a clean system and ask the web server for the UI.
set -euo pipefail

: "${WEB_COMMIT:?}"

export DEBIAN_FRONTEND=noninteractive
rm -rf /var/lib/apt/lists/*
apt-get update -qq
apt-get install -y -qq --no-install-recommends ca-certificates curl >/dev/null

# PHP 8.4, as the README tells users to add it
curl -fsSLo /usr/share/keyrings/sury-php.gpg https://packages.sury.org/php/apt.gpg
echo "b486fd5488185c4c46467960fa69c53d5085fec492cf76b9eaf3db33561c9d7c  /usr/share/keyrings/sury-php.gpg" |
    sha256sum -c -
echo 'deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ resolute main' \
    >/etc/apt/sources.list.d/sury-php.list
apt-get update -qq

debs=()
for deb in /debs/centreon*.deb /debs/lib*.deb /debs/lua-curl*.deb; do
    # conflicts with centreon-mariadb
    [[ $deb == */centreon-mysql_* ]] || debs+=("$deb")
done
apt-get install -y -qq "${debs[@]}" >/tmp/apt.log || {
    tail -n 40 /tmp/apt.log
    exit 1
}
dpkg -l centreon centreon-central centreon-web | grep '^ii'

service mariadb start >/dev/null
mariadb -e "ALTER USER root@localhost IDENTIFIED BY 'centreon'"
php-fpm8.4 -t
php-fpm8.4 -D
apache2ctl configtest
apache2ctl start
trap 'tail -n 20 /var/log/centreon/*.log /var/log/apache2/*error.log >&2' ERR

page=$(curl -fsSL http://localhost/centreon/)
grep -qi 'Centreon Installation' <<<"$page" || {
    echo "not the setup wizard: ${page:0:500}" >&2
    exit 1
}

# run the setup wizard with the answers upstream's own images use
answers=/usr/share/centreon/www/install/tmp
upstream=https://raw.githubusercontent.com/centreon/centreon/$WEB_COMMIT/.github/docker/centreon-web/trixie/configuration
for name in configuration database broker engine; do
    curl -fsSL -o "$answers/$name.json" "$upstream/$name.json"
done
password='Test-only-pw.1'
hash=$(php -r "echo password_hash(\$argv[1], PASSWORD_BCRYPT);" "$password")
printf '{"admin_password":"%s","confirm_password":"%s","firstname":"admin","lastname":"admin","email":"admin@localhost.localdomain"}' \
    "$hash" "$hash" >"$answers/admin.json"
chown -R www-data:www-data "$answers"

cd /usr/share/centreon/www/install/steps/process
for step in configFileSetup installConfigurationDb installStorageDb createDbUser insertBaseConf \
    partitionTables generationCache createEngineContextConfiguration; do
    echo "wizard: $step"
    result=$(su www-data -s /bin/bash -c "SERVER_ADDR=127.0.0.1 php $step.php")
    # the steps report failures in their output, not in the exit status
    if grep -qE '"result" *: *1|Fatal error|Warning:' <<<"$result"; then
        printf '%s\n' "$result" >&2
        exit 1
    fi
done
cd /
rm -rf /usr/share/centreon/www/install

script=$(grep -o 'static/[^">]*\.js' /usr/share/centreon/www/index.html | head -n1)
curl -fsS -o /dev/null "http://localhost/centreon/$script"
token=$(curl -fsS -H 'Content-Type: application/json' \
    -d "{\"security\":{\"credentials\":{\"login\":\"admin\",\"password\":\"$password\"}}}" \
    http://localhost/centreon/api/latest/login)
grep -q '"token":"[^"]' <<<"$token" || {
    echo "login failed: $token" >&2
    exit 1
}
su -s /bin/bash www-data -c '/usr/share/centreon/bin/console cache:clear -q'
centengine -v /etc/centreon-engine/centengine.cfg | grep Total
echo "admin can log in to the web interface"
