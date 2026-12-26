#!/usr/bin/env bash
# Install Gorgone on a clean system and load every one of its Perl modules.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
rm -rf /var/lib/apt/lists/*
apt-get update -qq
apt-get install -y -qq --no-install-recommends \
    /debs/testdeps/*.deb /debs/lib*.deb /debs/centreon-gorgone*.deb /debs/centreon-perl-libs*.deb

failed=0
while read -r file; do
    module=${file#/usr/share/perl5/}
    module=${module%.pm}
    module=${module//\//::}
    # as gorgone loads modules: its die handler exits even on errors caught by eval
    if ! error=$(perl -e "require gorgone::class::script; local \$SIG{__DIE__} = 'IGNORE'; require $module" 2>&1); then
        printf '%s: %s\n' "$module" "$(head -n1 <<<"$error")" >&2
        failed=1
    fi
done < <(dpkg -L centreon-gorgone centreon-perl-libs centreon-perl-libs-common | grep '\.pm$')
((failed == 0))
echo "all modules load"
gorgoned --help >/dev/null 2>&1 || [[ $? == 1 ]]
