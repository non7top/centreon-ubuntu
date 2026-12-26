FROM ubuntu:26.04
LABEL local.repo="non7top/centreon-ubuntu" local.purpose="build centreon-gorgone" local.lifecycle="disposable"

ARG GORGONE_COMMIT

RUN rm -rf /var/lib/apt/lists/* \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git \
    && rm -rf /var/lib/apt/lists/*

ADD --checksum=sha256:0a188f8bcf4ba4ba6414a514bc1f1d59f5cc92ba86160462d7aa7dab5930d327 \
    https://github.com/goreleaser/nfpm/releases/download/v2.41.1/nfpm_2.41.1_amd64.deb /tmp/nfpm.deb
RUN dpkg -i /tmp/nfpm.deb && rm /tmp/nfpm.deb

RUN git init -q /opt/collect \
    && git -C /opt/collect fetch -q --depth 1 https://github.com/centreon/centreon-collect "$GORGONE_COMMIT" \
    && git -C /opt/collect checkout -q FETCH_HEAD

COPY gorgone-patches /opt/patches
COPY build-gorgone.sh /usr/local/bin/build-gorgone
