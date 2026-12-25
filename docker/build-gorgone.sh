#!/usr/bin/env bash
# Package centreon-gorgone and centreon-perl-libs into /out.
set -euo pipefail

: "${GORGONE_VERSION:?}" "${GORGONE_COMMIT:?}" "${COMMON_VERSION:?}" "${PKG_RELEASE:?}"

rm -rf /tmp/src
cp -r /opt/collect /tmp/src
for patch in /opt/patches/*.patch; do
    git -C /tmp/src apply "$patch"
done

# variables read by the upstream nfpm files; a deb carries the distro in RELEASE
export RELEASE="$PKG_RELEASE+ubuntu26.04" DIST="" ARCH=all COMMIT_HASH=$GORGONE_COMMIT
export PERL_VENDORLIB=/usr/share/perl5 RPM_SIGNING_KEY_FILE="" RPM_SIGNING_KEY_ID=""

package() {
    local dir=$1 version=$2 target=$3 config
    export VERSION=$version MAJOR_VERSION=${version%.*}
    for config in "$dir"/*.yaml; do
        printf '  - src: /tmp/src/LICENSE.md\n    dst: /usr/share/doc/%s/copyright\n' \
            "$(sed -n 's/^name: *"\?\([^"]*\)"\?$/\1/p' "$config")" >/tmp/copyright.yaml
        sed -i '/^contents:/r /tmp/copyright.yaml' "$config"
        grep -q /tmp/src/LICENSE.md "$config"
        (cd "$dir" && nfpm package --config "${config##*/}" --packager deb --target "$target")
    done
}

# loaded by the newtest plugin and the trap sender, not declared upstream
add_depends() {
    sed -i "/^      - $2\$/a\\      - $3" "$1"
    grep -qx "      - $3" "$1"
}
add_depends /tmp/src/gorgone/packaging/centreon-gorgone.yaml libzmq-ffi-perl libsoap-lite-perl
add_depends /tmp/src/perl-libs/packaging/centreon-perl-libs.yaml libgd-perl libnet-snmp-perl

rm -f /tmp/src/gorgone/packaging/*selinux*.yaml /tmp/src/packaging/centreon-common/*selinux*.yaml
package /tmp/src/gorgone/packaging "$GORGONE_VERSION" /out/
package /tmp/src/perl-libs/packaging "$GORGONE_VERSION" /out/

# only for the install test: the published centreon-common comes from build-collect
mkdir -p /out/testdeps
package /tmp/src/packaging/centreon-common "$COMMON_VERSION" /out/testdeps/
