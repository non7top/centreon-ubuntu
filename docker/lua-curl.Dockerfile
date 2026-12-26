FROM ubuntu:26.04
LABEL local.repo="non7top/centreon-ubuntu" local.purpose="build lua-curl" local.lifecycle="disposable"

ARG COLLECT_COMMIT
ARG LUACURL_COMMIT

RUN rm -rf /var/lib/apt/lists/* \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates gcc git libc6-dev \
        libcurl4-openssl-dev liblua5.4-dev libssl-dev lua5.4 make pkgconf \
    && rm -rf /var/lib/apt/lists/*

ADD --checksum=sha256:0a188f8bcf4ba4ba6414a514bc1f1d59f5cc92ba86160462d7aa7dab5930d327 \
    https://github.com/goreleaser/nfpm/releases/download/v2.41.1/nfpm_2.41.1_amd64.deb /tmp/nfpm.deb
RUN dpkg -i /tmp/nfpm.deb && rm /tmp/nfpm.deb

# collect carries the nfpm file, Lua-cURLv3 the code
RUN git init -q /opt/collect \
    && git -C /opt/collect fetch -q --depth 1 https://github.com/centreon/centreon-collect "$COLLECT_COMMIT" \
    && git -C /opt/collect checkout -q FETCH_HEAD \
    && git init -q /opt/lua-curl-src \
    && git -C /opt/lua-curl-src fetch -q --depth 1 https://github.com/Lua-cURL/Lua-cURLv3 "$LUACURL_COMMIT" \
    && git -C /opt/lua-curl-src checkout -q FETCH_HEAD

COPY build-lua-curl.sh /usr/local/bin/build-lua-curl
