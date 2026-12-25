FROM ubuntu:26.04

# the lists are kept afterwards: apt-file's contents live there and dh-make-perl needs them
RUN rm -rf /var/lib/apt/lists/* \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        apt-file build-essential ca-certificates curl debhelper dh-make-perl fakeroot \
        libcrypt-openssl-guess-perl libcurl4-openssl-dev libextutils-pkgconfig-perl libmodule-build-tiny-perl \
        libmojolicious-perl libnss-wrapper libssh-dev libssl-dev pkgconf \
    && apt-file update

COPY docker/perl-libs/build.sh /build.sh
COPY docker/perl-libs/sources.txt /sources.txt
