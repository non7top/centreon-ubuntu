#!/usr/bin/env bash
# Install the Perl library packages on a clean system and load each module.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
rm -rf /var/lib/apt/lists/*
apt-get update -qq
apt-get install -y -qq --no-install-recommends /debs/lib*.deb

for module in Net::Curl::Easy Libssh::Session Crypt::OpenSSL::AES Mojo::IOLoop::Signal; do
    perl -M"$module" -e1
    echo "loaded $module"
done
