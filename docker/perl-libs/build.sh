#!/usr/bin/env bash
set -euo pipefail

: "${PKG_RELEASE:?}"
export DEBFULLNAME=centreon-ubuntu DEBEMAIL=noreply@github.com DEB_BUILD_OPTIONS=nocheck

work=$(mktemp -d)

# dh-make-perl dies if the host's uid has no passwd entry
echo "builder:x:$(id -u):$(id -g):builder:$work:/bin/sh" >"$work/passwd"
echo "builder:x:$(id -g):" >"$work/group"
export LD_PRELOAD=libnss_wrapper.so NSS_WRAPPER_PASSWD=$work/passwd NSS_WRAPPER_GROUP=$work/group HOME=$work

while read -r package version sha256 url; do
    mkdir "$work/$package"
    cd "$work/$package"
    curl -fsSLo source.tar.gz "$url"
    echo "$sha256  source.tar.gz" | sha256sum -c -
    mkdir source
    tar -xzf source.tar.gz -C source --strip-components=1
    dh-make-perl make --vcs none --no-network --packagename "$package" --version "$version" \
        --revision "$PKG_RELEASE+ubuntu26.04" source </dev/null
    # dh-make-perl leaves the licence empty for some modules: ship upstream's own text
    if [[ -f source/LICENSE ]]; then
        printf 'Source: %s\n\n' "$url" | cat - source/LICENSE >source/debian/copyright
    fi
        # -d: perl-xs-dev and friends are virtual names the image already satisfies
    (cd source && dpkg-buildpackage -b -us -uc -d)
    cp "$package"_*.deb /out/
done </sources.txt
