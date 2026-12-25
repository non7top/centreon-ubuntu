#!/usr/bin/env bash
# Attach dist/*.deb and their bundles to GitHub releases named after upstream's tags.
set -euo pipefail

: "${COLLECT_VERSION:?}" "${COMMON_VERSION:?}" "${GITHUB_SHA:?}"
cd dist

release() {
    local tag=$1
    shift
    if (($# == 0)); then
        echo "release.sh: no packages for $tag" >&2
        exit 1
    fi
    local files=()
    for deb in "$@"; do
        files+=("$deb" "$deb.sigstore")
    done
    gh release view "$tag" >/dev/null 2>&1 ||
        gh release create "$tag" --target "$GITHUB_SHA" --title "$tag" \
            --notes "Built from upstream $tag for Ubuntu 26.04 (resolute)."
    gh release upload "$tag" --clobber "${files[@]}"
}

shopt -s nullglob
release "centreon-common-$COMMON_VERSION" centreon-common_*.deb

collect=()
for deb in centreon-*.deb; do
    [[ $deb == centreon-common_* ]] || collect+=("$deb")
done
release "centreon-collect-$COLLECT_VERSION" "${collect[@]}"

pnp=(pnp4nagios_*.deb)
# pnp4nagios_<upstream version>-<our release>+ubuntu26.04_amd64.deb
version=${pnp[0]#pnp4nagios_}
release "v${version%-*}" "${pnp[@]}"
