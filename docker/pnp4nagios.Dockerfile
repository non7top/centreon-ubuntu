FROM ubuntu:26.04
LABEL local.repo="non7top/centreon-ubuntu" local.purpose="build pnp4nagios" local.lifecycle="disposable"

RUN rm -rf /var/lib/apt/lists/* \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates fakeroot gcc libc6-dev librrds-perl make patch perl rrdtool \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd -r centreon-engine \
    && useradd -r -g centreon-engine centreon-engine

ADD --checksum=sha256:0a188f8bcf4ba4ba6414a514bc1f1d59f5cc92ba86160462d7aa7dab5930d327 \
    https://github.com/goreleaser/nfpm/releases/download/v2.41.1/nfpm_2.41.1_amd64.deb /tmp/nfpm.deb
RUN dpkg -i /tmp/nfpm.deb && rm /tmp/nfpm.deb

ADD --checksum=sha256:23440cbfa3bb228e113a91058396f5f31a1c877b50060972bcba2ead1e9a955c --chmod=0644 \
    https://github.com/pnp4nagios/pnp4nagios/archive/refs/tags/v0.6.27-5.tar.gz /opt/pnp4nagios.tar.gz

COPY --chmod=0755 pnp4nagios/build.sh /usr/local/bin/build-pnp4nagios
# --chmod also applies to the created directory, which needs the x bit
COPY --chmod=0755 pnp4nagios/apache.conf pnp4nagios/postinstall.sh /opt/pnp4nagios/
COPY --chmod=0755 pnp4nagios/patches/ /opt/pnp4nagios/patches/
