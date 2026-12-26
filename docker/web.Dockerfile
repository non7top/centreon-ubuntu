FROM ubuntu:26.04
LABEL local.repo="non7top/centreon-ubuntu" local.purpose="build centreon-web" local.lifecycle="disposable"

ARG WEB_COMMIT

# PHP 8.4, which Ubuntu 26.04 does not ship
ADD --checksum=sha256:b486fd5488185c4c46467960fa69c53d5085fec492cf76b9eaf3db33561c9d7c --chmod=644 \
    https://packages.sury.org/php/apt.gpg /usr/share/keyrings/sury-php.gpg

RUN rm -rf /var/lib/apt/lists/* \
    && apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && echo 'deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ resolute main' \
        >/etc/apt/sources.list.d/sury-php.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends gettext git unzip php8.4-cli php8.4-curl php8.4-gd \
        php8.4-intl php8.4-ldap php8.4-mbstring php8.4-mysql php8.4-snmp php8.4-sqlite3 php8.4-xml \
        php8.4-zip \
    && rm -rf /var/lib/apt/lists/*

COPY --from=node:24-bookworm-slim /usr/local/bin/node /usr/local/bin/node
COPY --from=node:24-bookworm-slim /usr/local/lib/node_modules /usr/local/lib/node_modules
COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer
RUN /usr/local/bin/node /usr/local/lib/node_modules/npm/bin/npm-cli.js install -g pnpm@10

ADD --checksum=sha256:0a188f8bcf4ba4ba6414a514bc1f1d59f5cc92ba86160462d7aa7dab5930d327 \
    https://github.com/goreleaser/nfpm/releases/download/v2.41.1/nfpm_2.41.1_amd64.deb /tmp/nfpm.deb
RUN dpkg -i /tmp/nfpm.deb && rm /tmp/nfpm.deb

RUN git init -q /opt/centreon \
    && git -C /opt/centreon fetch -q --depth 1 https://github.com/centreon/centreon "$WEB_COMMIT" \
    && git -C /opt/centreon checkout -q FETCH_HEAD \
    && install -d -m 1777 /cache

COPY build-web.sh /usr/local/bin/build-web
