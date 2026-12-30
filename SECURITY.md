# Security policy

## Supported versions

Only the current `main` branch gets fixes. Run `git pull` and `scripts/up.sh --update` before you report.

## Report a vulnerability

Report privately through [GitHub private vulnerability reporting](https://github.com/stainless-browser/stainless-searxng/security/advisories/new) (**Security > Report a vulnerability**). Do not open public issues, pull requests or discussions for it.

Include the route (`tor`, `vpn` or `vpn-tor`), your operating system and Docker version, the steps, and what you expected. Leave out your VPN config, `.env`, `vpn.env`, IP addresses and real searches.

In scope: anything that lets a search, a name lookup or your home address leave around the chosen route, the port being reachable from other computers, and secrets getting into logs or Git.

Not a vulnerability here: the [limits in the README](README.md#what-it-hides-and-what-it-does-not), such as a search text that identifies you.

## Problems in SearXNG, Gluetun or Tor

Report them to [SearXNG](https://github.com/searxng/searxng/security/policy), [Gluetun](https://github.com/passteque/gluetun) or the [Tor Project](https://support.torproject.org/misc/bug-or-feedback/). Their fixes arrive here with new image and package versions.

## What to expect

One maintainer handles reports on a best-effort basis. There is no guaranteed response time and no bug bounty. Please allow up to 90 days before you publish, or agree on another date in the report.
