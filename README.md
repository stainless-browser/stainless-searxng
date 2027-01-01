# stainless-searxng

[![CI](https://github.com/stainless-browser/stainless-searxng/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/stainless-browser/stainless-searxng/actions/workflows/ci.yml) [![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)

[Docs](docs/README.md) · [Issues](https://github.com/stainless-browser/stainless-searxng/issues) · [Stainless](https://github.com/stainless-browser/stainless)

Self-host [SearXNG](https://github.com/searxng/searxng) at home without showing search engines your home address. Every search leaves through [Tor](https://www.torproject.org), a VPN ([Gluetun](https://github.com/passteque/gluetun)), or both. If that route drops, searches fail instead of using your home connection.

Made for the [Stainless](https://github.com/stainless-browser/stainless) browser. Any browser, script or AI agent can use it.

## Contents

- [Quickstart](#quickstart)
- [Why stainless-searxng](#why-stainless-searxng)
- [How it works](#how-it-works)
- [Use it](#use-it)
- [What it hides, and what it does not](#what-it-hides-and-what-it-does-not)
- [Documentation](#documentation)
- [AI policy](#ai-policy)
- [Contributing](#contributing)
- [Security](#security)
- [License](#license)

## Quickstart

You need Docker with a recent Compose (2.24.4 or later), on macOS or Linux.

```bash
git clone https://github.com/stainless-browser/stainless-searxng.git
cd stainless-searxng
scripts/up.sh
```

It prints the address, <http://127.0.0.1:21010> unless that port was busy on the first start. Then check what search engines see:

```bash
scripts/check.sh
```

With a VPN: save your provider's WireGuard config as `vpn/wg0.conf` and run `scripts/up.sh vpn`. [More about VPNs](docs/usage.md#vpn).

## Why stainless-searxng

SearXNG on your own computer removes cookies and fingerprints, but search engines still see your home address. A proxy setting alone does not fix that: parts of SearXNG ignore it.

| Route | Search engines see | Your internet provider sees | You need |
|---|---|---|---|
| `tor` (default) | A Tor exit | That you use Tor | Nothing |
| `vpn` | Your VPN's address | That you use a VPN | A VPN subscription |
| `vpn-tor` | A Tor exit | That you use a VPN | A VPN subscription |

Tor hides you among more people, but more engines refuse it. A VPN is usually faster.

Tor hides you among more people, but more engines refuse it. A VPN is usually faster.

## How it works

SearXNG has no network of its own. It shares the one of the Tor or VPN container, where a firewall lets nothing out around the route, name lookups included. The page is only published on this computer. [Details](docs/how-it-works.md).

## Use it

- **Browser:** add `http://127.0.0.1:21010/search?q=%s` as a search engine.
- **Stainless, scripts and AI agents:** see [connecting a client](docs/clients.md).
- **Phone, over Tailscale:** `tailscale serve --bg --https=8448 http://127.0.0.1:21010`. The port is only published on this computer, so nobody else on your network can reach it.

## What it hides, and what it does not

- Hidden from search engines: your home IP, cookies, browser fingerprint. Thumbnails also go through SearXNG.
- **This is not anonymity.** The search text itself can identify you, and clicking a result opens that site from your own connection. For anonymous browsing use Tor Browser.
- On the Tor routes a firewall lets only Tor out, name lookups included. This matters: parts of SearXNG ignore its proxy setting.
- `scripts/check.sh` asks `api.ipify.org` for your public IP, and `check.torproject.org` (or `api.ipify.org` on `vpn`) for the one SearXNG has.

## Documentation

- [Usage and settings](docs/usage.md): stop, update, switch route, engines, VPN, remove
- [Connecting a client](docs/clients.md): Stainless, scripts and AI agents
- [How it works](docs/how-it-works.md): for contributors

## AI policy

You are responsible for everything you contribute, including AI-assisted code and docs. Review and test it, and be able to explain what it does and why it is needed.

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md). Coding agents start with [AGENTS.md](AGENTS.md). Everyone follows the [Code of Conduct](CODE_OF_CONDUCT.md). See also [accessibility](ACCESSIBILITY.md).

## Security

Report vulnerabilities privately, as the [security policy](SECURITY.md) describes, never in public issues.

## License

[Apache License 2.0](LICENSE), copyright **Synctune Open**. This covers the scripts, settings and docs here. SearXNG (AGPL-3.0), Gluetun (MIT) and Tor (BSD-3-Clause) are downloaded when you start, are not part of this repository, and keep their own licenses.

This project is not made or endorsed by SearXNG, Gluetun or the Tor Project.
