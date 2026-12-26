#!/usr/bin/env bash
# Attach dist/*.deb and their bundles to GitHub releases named after upstream's tags.
set -euo pipefail

: "${COLLECT_VERSION:?}" "${COMMON_VERSION:?}" "${GORGONE_VERSION:?}" "${LUACURL_VERSION:?}" "${WEB_VERSION:?}" "${GITHUB_SHA:?}"
cd dist

release() {
    local tag=$1
    shift
    if (($# == 0)); then
        echo "release.sh: no packages for $tag" >&2
        exit 1
    fi
    local published
    published=$(gh release view "$tag" --json assets --jq '.assets[].name' 2>/dev/null) || {
        gh release create "$tag" --target "$GITHUB_SHA" --title "$tag" \
            --notes "Built from upstream $tag for Ubuntu 26.04 (resolute)."
        published=
    }
    # a published package never changes: the rebuild is swapped for the released bytes
    local asset
    for deb in "$@"; do
        # GitHub rewrites characters such as ~ in asset names
        asset=${deb//\~/.}
        if grep -qxF "$asset.sigstore" <<<"$published"; then
            gh release download "$tag" --clobber --pattern "$asset" --output "$deb"
            gh release download "$tag" --clobber --pattern "$asset.sigstore" --output "$deb.sigstore"
        else
            gh release upload "$tag" --clobber "$deb" "$deb.sigstore"
        fi
    done
}

shopt -s nullglob
release "centreon-common-$COMMON_VERSION" centreon-common_*.deb

web=(centreon_*.deb centreon-web_*.deb centreon-central_*.deb centreon-poller_*.deb centreon-trap_*.deb
    centreon-mariadb_*.deb centreon-mysql_*.deb)
release "centreon-web-$WEB_VERSION" "${web[@]}"

collect=()
for deb in centreon-*.deb; do
    [[ " ${web[*]} " == *" $deb "* ]] && continue
    case $deb in
        centreon-common_* | centreon-gorgone* | centreon-perl-libs*) ;;
        *) collect+=("$deb") ;;
    esac
done
release "centreon-collect-$COLLECT_VERSION" "${collect[@]}"

# upstream builds perl-libs with gorgone and gives it no tag of its own
release "centreon-gorgone-$GORGONE_VERSION" centreon-gorgone*.deb centreon-perl-libs*.deb

release "lua-curl-$LUACURL_VERSION" lua-curl_*.deb

# CPAN libraries are tagged <package>-<CPAN version>
for deb in lib*.deb; do
    name=${deb%%_*}
    version=${deb#*_}
    release "$name-${version%%-*}" "$deb"
done

pnp=(pnp4nagios_*.deb)
# pnp4nagios_<upstream version>-<our release>+ubuntu26.04_amd64.deb
version=${pnp[0]#pnp4nagios_}
release "v${version%-*}" "${pnp[@]}"
