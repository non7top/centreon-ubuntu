#!/usr/bin/env bash
# Build centreon-collect and its .deb packages into /out.
set -euo pipefail

: "${COLLECT_VERSION:?}" "${COMMON_VERSION:?}" "${COLLECT_COMMIT:?}" "${PKG_RELEASE:?}"
jobs=${BUILD_JOBS:-6}

export HOME=/tmp/home
mkdir -p "$HOME" "$VCPKG_DEFAULT_BINARY_CACHE" "$CCACHE_DIR"
rm -rf /tmp/src
cp -r /opt/collect /tmp/src
cd /tmp/src

cmake -S . -B build -GNinja \
    -DCMAKE_TOOLCHAIN_FILE="$VCPKG_ROOT/scripts/buildsystems/vcpkg.cmake" \
    -DVCPKG_OVERLAY_TRIPLETS=/tmp/src/custom-triplets \
    -DVCPKG_OVERLAY_PORTS=/tmp/src/overlays \
    -DVCPKG_TARGET_TRIPLET=x64-linux \
    -DVCPKG_INSTALL_OPTIONS=--clean-after-build \
    -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_C_COMPILER_LAUNCHER=ccache \
    -DCMAKE_CXX_COMPILER_LAUNCHER=ccache \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DDEBUG_ROBOT=OFF \
    -DWITH_TESTING=OFF \
    -DWITH_BENCH=OFF \
    -DWITH_MODULE_SIMU=OFF \
    -DWITH_STARTUP_SCRIPT=systemd \
    -DWITH_ENGINE_LOGROTATE_SCRIPT=ON \
    -DWITH_USER_BROKER=centreon-broker \
    -DWITH_GROUP_BROKER=centreon-broker \
    -DWITH_USER_ENGINE=centreon-engine \
    -DWITH_GROUP_ENGINE=centreon-engine \
    -DWITH_VAR_DIR=/var/log/centreon-engine \
    -DWITH_DAEMONS=ON \
    -DWITH_CREATE_FILES=OFF \
    -DWITH_CONFIG_FILES=ON \
    -DLEGACY_ENGINE=OFF \
    -DONLY_ROBOT_CMA=OFF
ninja -j "$jobs" -C build

find build -type f \( -name '*.so' -o -perm -u+x \) -print0 |
    while IFS= read -r -d '' f; do
        if [[ $(head -c4 "$f") == $'\x7fELF' ]]; then strip --strip-debug "$f"; fi
    done

rm -f packaging/centreon-collect/*{debuginfo,selinux}*.yaml packaging/centreon-common/*selinux*.yaml

# libraries the upstream deb configs use but do not depend on
add_depend() {
    sed -i "s/^\( *\)- $2\$/&\n\1- $3/" "packaging/centreon-collect/$1.yaml"
    grep -q -- "- $3\$" "packaging/centreon-collect/$1.yaml"
}
add_depend centreon-broker-core liblua5.4-0 librrd8t64
add_depend centreon-connector-perl perl-base libperl5.40

# variables read by the upstream nfpm files; a deb carries the distro in RELEASE
export RELEASE="$PKG_RELEASE+ubuntu26.04" DIST="" ARCH=amd64 COMMIT_HASH=$COLLECT_COMMIT
export RPM_SIGNING_KEY_FILE="" RPM_SIGNING_KEY_ID=""

# upstream versions each component on its own
for component in common:$COMMON_VERSION collect:$COLLECT_VERSION; do
    dir=packaging/centreon-${component%:*}
    export VERSION=${component#*:}
    export MAJOR_VERSION=${VERSION%.*}
    for config in "$dir"/*.yaml; do
        printf '  - src: /tmp/src/LICENSE.md\n    dst: /usr/share/doc/%s/copyright\n' \
            "$(sed -n 's/^name: *"\?\([^"]*\)"\?$/\1/p' "$config")" >/tmp/copyright.yaml
        if grep -q '^contents:' "$config"; then
            sed -i '/^contents:/r /tmp/copyright.yaml' "$config"
        else
            { echo 'contents:'; cat /tmp/copyright.yaml; } >>"$config"
        fi
        (cd "$dir" && nfpm package --config "${config##*/}" --packager deb --target /out/)
    done
done
