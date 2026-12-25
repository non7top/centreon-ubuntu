FROM ubuntu:26.04
LABEL local.repo="non7top/centreon-ubuntu" local.purpose="build centreon-collect" local.lifecycle="disposable"

ARG COLLECT_COMMIT
ARG VCPKG_TAG=2026.05.25

RUN rm -rf /var/lib/apt/lists/* \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        autoconf automake bison ca-certificates ccache cmake curl flex g++ gcc git \
        libcurl4-openssl-dev libgcrypt20-dev libgnutls28-dev libhttp-daemon-ssl-perl \
        libjson-perl liblua5.4-dev libmariadb-dev libperl-dev librrd-dev libssh2-1-dev \
        libssl-dev libtool linux-libc-dev make ninja-build perl pkg-config python3 \
        tar unzip zip zlib1g-dev zstd \
    && rm -rf /var/lib/apt/lists/*

ADD --checksum=sha256:0a188f8bcf4ba4ba6414a514bc1f1d59f5cc92ba86160462d7aa7dab5930d327 \
    https://github.com/goreleaser/nfpm/releases/download/v2.41.1/nfpm_2.41.1_amd64.deb /tmp/nfpm.deb
RUN dpkg -i /tmp/nfpm.deb && rm /tmp/nfpm.deb

ENV VCPKG_ROOT=/opt/vcpkg \
    VCPKG_DEFAULT_BINARY_CACHE=/opt/vcpkg-cache \
    VCPKG_FORCE_SYSTEM_BINARIES=1 \
    VCPKG_DISABLE_METRICS=1 \
    VCPKG_MAX_CONCURRENCY=8

RUN git init -q /opt/collect \
    && git -C /opt/collect fetch -q --depth 1 https://github.com/centreon/centreon-collect "$COLLECT_COMMIT" \
    && git -C /opt/collect checkout -q FETCH_HEAD \
    && git clone -q --depth 1 -b "$VCPKG_TAG" https://github.com/microsoft/vcpkg "$VCPKG_ROOT" \
    && "$VCPKG_ROOT/bootstrap-vcpkg.sh" -disableMetrics \
    && mkdir "$VCPKG_DEFAULT_BINARY_CACHE" /ccache

# fills the binary cache, so a source rebuild does not recompile the dependencies
RUN cd /opt/collect \
    && "$VCPKG_ROOT/vcpkg" install --clean-after-build \
        --triplet x64-linux --overlay-triplets=custom-triplets --overlay-ports=overlays \
        --x-manifest-root=. --x-install-root=/tmp/vcpkg_installed \
    && rm -rf /tmp/vcpkg_installed \
    && chmod -R a+rwX "$VCPKG_ROOT" "$VCPKG_DEFAULT_BINARY_CACHE" \
    && chmod 1777 /ccache

COPY build-collect.sh /usr/local/bin/build-collect
