#!/usr/bin/env bash
# Package lua-curl for Lua 5.4 into /out.
set -euo pipefail

: "${LUACURL_VERSION:?}" "${COLLECT_COMMIT:?}" "${LUACURL_RELEASE:?}"

rm -rf /tmp/src
cp -r /opt/collect /tmp/src
cp -r /opt/lua-curl-src /tmp/src/lua-curl-src
make -C /tmp/src/lua-curl-src LUA_IMPL=lua5.4 LUA_INC=/usr/include/lua5.4

config=/tmp/src/lua-curl/packaging/lua-curl.yaml
sed -i 's/@luaver@/5.4/g' "$config"
# upstream does not declare what lcurl.so links to
sed -i '/^      - lua5.4$/a\      - libcurl4t64' "$config"
grep -qx '      - libcurl4t64' "$config"
sed -i '/^contents:/a\  - src: /tmp/src/lua-curl-src/LICENSE\n    dst: /usr/share/doc/lua-curl/copyright' "$config"
grep -q /tmp/src/lua-curl-src/LICENSE "$config"

# variables read by the upstream nfpm file; a deb carries the distro in RELEASE
export VERSION=$LUACURL_VERSION RELEASE="$LUACURL_RELEASE+ubuntu26.04" DIST="" ARCH=amd64
export COMMIT_HASH=$COLLECT_COMMIT RPM_SIGNING_KEY_FILE="" RPM_SIGNING_KEY_ID=""
cd "${config%/*}"
nfpm package --config lua-curl.yaml --packager deb --target /out/
