#!/usr/bin/env bash
# Install lua-curl on a clean system and load it.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
rm -rf /var/lib/apt/lists/*
apt-get update -qq
apt-get install -y -qq --no-install-recommends /debs/lua-curl_*.deb

lua5.4 -e 'local curl = require "cURL"; curl.easy():close(); print("loaded " .. curl.version())'
