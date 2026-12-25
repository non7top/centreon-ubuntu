#!/usr/bin/env bash
# Build the pnp4nagios .deb into /out.
set -euo pipefail

: "${PKG_RELEASE:?}"

work=$(mktemp -d)
root=$work/root
tar -xzf /opt/pnp4nagios.tar.gz -C "$work" --strip-components=1
cd "$work"

./configure \
    --prefix=/usr/local/pnp4nagios \
    --sysconfdir=/etc/pnp4nagios \
    --localstatedir=/var \
    --with-perfdata-dir=/var/lib/pnp4nagios \
    --with-perfdata-spool-dir=/var/spool/pnp4nagios \
    --with-nagios-user=centreon-engine \
    --with-nagios-group=centreon-engine \
    --with-http_user=www-data \
    --with-http_group=www-data \
    --with-http_server=apache \
    --with-http_server_base=/etc/apache2 \
    --with-http_confdir=/etc/apache2/conf-available \
    --with-init-type=systemd \
    --with-dist-type=debian
make all
# fakeroot: the Makefiles chown; NOSAMPLES: the samples are generated from a nagios.cfg
fakeroot make DESTDIR="$root" NOSAMPLES=1 install install-init

# a PHP 8 deprecation notice otherwise turns graph pages into "Unknown Error"
index=$root/usr/local/pnp4nagios/share/index.php
sed -i 's/^error_reporting(E_ALL & ~E_STRICT);$/error_reporting(E_ALL \& ~E_STRICT \& ~E_DEPRECATED);/' "$index"
grep -q '~E_DEPRECATED' "$index"
# pnp4nagios refuses to serve graphs while its installer page exists
rm -f "$root/usr/local/pnp4nagios/share/install.php"
install -D -m 0644 /opt/pnp4nagios/apache.conf "$root/etc/apache2/conf-available/pnp4nagios.conf"

config=$work/nfpm.yaml
cat >"$config" <<EOF
name: pnp4nagios
arch: amd64
platform: linux
version_schema: none
version: "0.6.27-5"
release: "$PKG_RELEASE+ubuntu26.04"
maintainer: "non7top/centreon-ubuntu"
description: PNP4Nagios performance graphs for Centreon Engine
homepage: https://github.com/pnp4nagios/pnp4nagios
license: GPL-2.0
depends:
  - centreon-engine-daemon
  - librrds-perl
  - libgd-perl
  - perl
  - php8.4-fpm
  - php8.4-gd
  - php8.4-mbstring
  - php8.4-xml
  - rrdtool
recommends:
  - apache2
scripts:
  postinstall: /opt/pnp4nagios/postinstall.sh
contents:
  - src: $work/COPYING
    dst: /usr/share/doc/pnp4nagios/copyright
EOF
(cd "$root" && find . \( -type f -o -type l \) -printf '%y %P\n') |
    while read -r kind path; do
        if [[ $kind == l ]]; then
            target=$(readlink "$root/$path")
            printf '  - src: "%s"\n    dst: "/%s"\n    type: symlink\n' "${target#"$root"}" "$path"
            continue
        fi
        printf '  - src: "%s"\n    dst: "/%s"\n' "$root/$path" "$path"
        if [[ $path == etc/* ]]; then echo '    type: config'; fi
    done >>"$config"

nfpm package --config "$config" --packager deb --target /out/
