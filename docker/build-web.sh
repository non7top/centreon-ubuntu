#!/usr/bin/env bash
# Build centreon-web and its meta packages into /out, following upstream's web.yml.
set -euo pipefail

: "${WEB_VERSION:?}" "${WEB_COMMIT:?}" "${PKG_RELEASE:?}"

export HOME=/tmp/home COMPOSER_HOME=/cache/composer npm_config_store_dir=/cache/pnpm
major=${WEB_VERSION%.*}
minor=${WEB_VERSION##*.}

# build: where the generated files are made; src: a clean tree that gets packaged
rm -rf /tmp/build /tmp/src
mkdir -p "$HOME"
cp -r /opt/centreon /tmp/build
cp -r /opt/centreon /tmp/src

cd /tmp/build/centreon
# translations come first: the extractors scan every file, vendor and node_modules included
for dir in lang/*.UTF-8; do
    locale=${dir##*/}
    out=www/locale/$locale/LC_MESSAGES
    mkdir -p "$out"
    bash -e ../.github/scripts/translation/make_translation.sh centreon "${locale%%.*}"
    msgfmt "$dir/LC_MESSAGES/messages.po" -o "$out/messages.mo"
    msgfmt "$dir/LC_MESSAGES/help.po" -o "$out/help.mo"
    php bin/centreon-translations.php "${locale%%_*}" "$dir/LC_MESSAGES/messages.po" "$out/messages.json"
    test -s "$out/messages.json"
done

pnpm install --frozen-lockfile
pnpm centreon:build

cp config/centreon.config.php.template config/centreon.config.php
composer install --no-dev --optimize-autoloader --prefer-dist --no-interaction --no-progress --no-scripts

cp -r www/static www/index.html www/locale /tmp/src/centreon/www/
cp -r vendor /tmp/src/centreon/

cd /tmp/src
mv centreon/config/centreon.config.php.template centreon/config/centreon.config.php
rm -rf centreon/www/front_src centreon/www/widgets/src
find centreon/www/widgets/ -maxdepth 1 -type f ! -name '*.php' ! -name '*.ts' -delete

macros=centreon/packaging/src/centreon-macroreplacement.txt
echo 's#@WEB_USER@#www-data#g' >>"$macros"
find ./centreon -type f -not -path './vendor/*' | grep -v "$macros" | xargs --delimiter='\n' sed -i -f "$macros"

(cd centreon/install-poller && bash build.sh "$major" "$minor" stable)

find centreon -type f \( -name 'compose*.*' -o -name 'package*.*' -o -name 'pnpm*.*' \) -not -path '*vendor*' -delete
find centreon -type f -name symfony.lock -delete

cd centreon/packaging
rm -f ./*selinux*.yaml
grep -rl '@PHP_MIN_VERSION@' . | xargs sed -i 's/@PHP_MIN_VERSION@/8.4/g'

# these add-on modules are not part of the published sources
sed -i -E '/centreon-(license-manager|pp-manager|auto-discovery-server|it-edition-extensions) /d' centreon-central.yaml
if grep -qE '^ +- "?centreon-(license-manager|pp-manager|auto-discovery-server|it-edition)' centreon-central.yaml; then
    echo "build-web: centreon-central still depends on an add-on module" >&2
    exit 1
fi

# variables read by the upstream nfpm files; a deb carries the distro in RELEASE
export VERSION=$WEB_VERSION MAJOR_VERSION=$major NEXT_MAJOR_VERSION=27.04
export RELEASE="$PKG_RELEASE+ubuntu26.04" DIST="" COMMIT_HASH=$WEB_COMMIT
export PHP_MIN_VERSION=8.4 PHP_MAX_VERSION=8.5 RPM_SIGNING_KEY_FILE="" RPM_SIGNING_KEY_ID=""
for config in *.yaml; do
    name=$(sed -n 's/^name: *"\?\([^"]*\)"\?$/\1/p' "$config")
    grep -q '^contents:' "$config" || sed -i '/^overrides:/i\contents:\n' "$config"
    printf '  - src: /tmp/src/LICENSE.md\n    dst: /usr/share/doc/%s/copyright\n' "$name" >/tmp/copyright.yaml
    sed -i '/^contents:/r /tmp/copyright.yaml' "$config"
    grep -q /tmp/src/LICENSE.md "$config"
    nfpm package --config "$config" --packager deb --target /out/
done
