# Security policy

## Supported versions

Only the latest published package set receives fixes. A fix ships as a new rebuild, not as a backport.

## Reporting a vulnerability

Report it privately through GitHub: open the repository's **Security** tab and choose **Report a vulnerability**. Please do not open a public issue or pull request for it.

Include the package and version, the steps to reproduce, and what an attacker gains. You can expect an acknowledgement within a few days. Once a fix is published, the advisory is released and you are credited unless you ask otherwise.

## Scope

In scope: the build scripts, the signing and publishing workflows, and anything that lets a package in the apt repository differ from what the workflows built from the upstream sources.

Out of scope: vulnerabilities in Centreon itself. Report those to the Centreon project; a rebuild here picks up the fix when upstream releases it.
