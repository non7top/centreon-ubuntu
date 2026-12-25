# centreon-ubuntu

Centreon packages rebuilt for Ubuntu 26.04 (resolute).

**Status: scaffold only.** Nothing is built or published yet.

## Why

Centreon publishes `.deb` packages for Debian 13 (trixie) and RPMs for EL 9 and 10. Its apt repository has a `trixie-26.10-stable` suite and no `resolute-26.10-stable` one (checked 2026-12-23), so the vendor install steps fail on Ubuntu 26.04. Ubuntu is not in Centreon's supported OS list.

## Plan

- Rebuild the Centreon components from upstream sources for resolute, in a container, never on the host.
- Sign every file in the apt repository keylessly with [apt-cosign](https://github.com/non7top/apt-cosign) (Sigstore, GitHub Actions OIDC).
- Publish the signed repository on GitHub Pages from the `gh-pages` branch, using apt-cosign's `publish-apt-repo` action.
- Rebuild on a schedule when upstream tags a new release.
- Releases carry upstream's tag names (for example `centreon-collect-26.10.3`), and each package keeps its upstream version.

Planned consumer line, valid once the first release is published and apt-cosign is installed:

```
deb [trusted=yes] sigstore+https://non7top.github.io/centreon-ubuntu/ ./
```

`trusted=yes` is deliberate: trust comes from the Sigstore verification done by the `sigstore+https` apt method, not from an apt keyring.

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
