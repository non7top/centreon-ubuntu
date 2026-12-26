# centreon-ubuntu

Centreon packages rebuilt for Ubuntu 26.04 (resolute).

**Status:** `centreon-collect` (Engine, Broker, connectors), `centreon-common`, Gorgone, `centreon-perl-libs`, `lua-curl`, the Perl libraries missing from Ubuntu and `pnp4nagios` are published. The web interface installs, runs its setup wizard and accepts an admin login in a container test; it has not monitored anything yet. `pnp4nagios` has not been install-tested.

## Install

First install [apt-cosign](https://github.com/non7top/apt-cosign#install). Then:

```
echo 'deb [trusted=yes] sigstore+https://non7top.github.io/centreon-ubuntu/ ./' | sudo tee /etc/apt/sources.list.d/centreon-ubuntu.list
sudo apt-get update
sudo apt-get install centreon-collect centreon-common
```

`trusted=yes` is deliberate: trust comes from the Sigstore verification done by the `sigstore+https` apt method, not from an apt keyring.

## Web interface and central

`centreon-web` needs PHP 8.4, which Ubuntu 26.04 does not ship. Add [deb.sury.org](https://packages.sury.org/php/) first:

```
sudo curl -fsSLo /usr/share/keyrings/sury-php.gpg https://packages.sury.org/php/apt.gpg
echo 'deb [signed-by=/usr/share/keyrings/sury-php.gpg] https://packages.sury.org/php/ resolute main' | sudo tee /etc/apt/sources.list.d/sury-php.list
sudo apt-get update
sudo apt-get install centreon
```

Unlike upstream's, `centreon-central` does not depend on the license manager, plugin pack manager, auto discovery server or IT edition extensions: their sources are not in `centreon/centreon`.

## Why

Centreon publishes `.deb` packages for Debian 13 (trixie) and RPMs for EL 9 and 10. Its apt repository has a `trixie-26.10-stable` suite and no `resolute-26.10-stable` one (checked 2026-12-23), so the vendor install steps fail on Ubuntu 26.04. Ubuntu is not in Centreon's supported OS list.

## How it is built

- Upstream sources are built for resolute in containers (`make collect`, `make pnp4nagios`, `make perl-libs`, `make gorgone`, `make lua-curl`, `make web`) and tested by `make install-test`, `make perl-test`, `make gorgone-test`, `make lua-curl-test` and `make web-test`.
- `release.yml` signs every file keylessly (Sigstore, GitHub Actions OIDC) and publishes the apt repository to the `gh-pages` branch.
- Gorgone is patched where upstream's module does not compile (`docker/gorgone-patches/`).
- Releases carry upstream's tag names (for example `centreon-collect-26.10.3`), and each package keeps its upstream version.
- Planned: rebuild on a schedule when upstream tags a new release.

## pnp4nagios

The package only graphs RRD files you already have. Nothing feeds it new data: upstream's `npcdmod` broker module is not built, Centreon Engine 26.10 is not configured for performance data files, and `npcd` is not enabled.

It needs PHP 8.4, which Ubuntu 26.04 does not ship (deb.sury.org does). Its Apache alias `/pnp4nagios` has no authentication.

## Upstream

- [centreon/centreon](https://github.com/centreon/centreon) (web, has its own `packaging` directory)
- [centreon/centreon-collect](https://github.com/centreon/centreon-collect) (engine, broker, clib, gorgone, connectors, has its own `packaging` directory)
- [centreon/centreon-plugins](https://github.com/centreon/centreon-plugins)

This project is not affiliated with or endorsed by Centreon.

## License

Apache 2.0, see `LICENSE`. Upstream components keep their own licenses.
