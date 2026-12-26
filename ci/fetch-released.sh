#!/usr/bin/env bash
# Put the already released packages into dist/, to test centreon-web without rebuilding them.
set -euo pipefail

: "${COLLECT_VERSION:?}" "${COMMON_VERSION:?}" "${GORGONE_VERSION:?}"

mkdir -p dist
tags=("centreon-collect-$COLLECT_VERSION" "centreon-common-$COMMON_VERSION"
    "centreon-gorgone-$GORGONE_VERSION")
# CPAN libraries are tagged <package>-<CPAN version>
mapfile -t libs < <(gh release list --limit 100 --json tagName --jq '.[].tagName | select(startswith("lib"))')
for tag in "${tags[@]}" "${libs[@]}"; do
    gh release download "$tag" --dir dist --pattern '*.deb' --skip-existing
done
