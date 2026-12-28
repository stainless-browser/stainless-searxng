# searxng-gluetun

Self-host [SearXNG](https://github.com/searxng/searxng) at home without showing search engines your home address. Every search leaves through [Tor](https://www.torproject.org), a VPN ([Gluetun](https://github.com/qdm12/gluetun)), or both. If that route drops, searches fail instead of using your home connection.

| Route | Search engines see | Your internet provider sees | You need |
|---|---|---|---|
| `tor` (default) | A Tor exit | That you use Tor | Nothing |
| `vpn` | Your VPN's address | That you use a VPN | A VPN subscription |
| `vpn-tor` | A Tor exit | That you use a VPN | A VPN subscription |

Tor hides you among more people, but more engines refuse it. A VPN is usually faster.

## Start

You need Docker with a recent Compose (2.24.4 or later).

```bash
scripts/up.sh
```

It prints the address, <http://127.0.0.1:21010> unless that port was busy on the first start. Then check what search engines see:

```bash
scripts/check.sh
```

### With a VPN

1. Download a **WireGuard** config from your provider and save it as `vpn/wg0.conf`. Its `Endpoint` must be an IP address, not a name.
2. Run `scripts/up.sh vpn` or `scripts/up.sh vpn-tor`. The choice is saved.

No WireGuard file, or you want to choose countries? Edit `vpn.env` (created on first use) with the variables for [your provider](https://github.com/qdm12/gluetun-wiki/tree/main/setup/providers).

## Use it

- **Browser:** add `http://127.0.0.1:21010/search?q=%s` as a search engine.
- **Stainless, scripts and AI agents:** see [connecting a client](docs/clients.md).
- **Phone, over Tailscale:** `tailscale serve --bg --https=8445 http://127.0.0.1:21010`. The port is only published on this computer, so nobody else on your network can reach it.

## Everyday tasks

| Task | How |
|---|---|
| Stop | `docker compose down` |
| Switch route | `scripts/up.sh tor`, `vpn` or `vpn-tor` |
| Change engines | Edit `searxng/settings.tor.yml` or `searxng/settings.vpn.yml`, then `docker compose restart searxng` |
| Change VPN | Edit `vpn/wg0.conf` or `vpn.env`, then `docker compose down` and `scripts/up.sh` |
| Change port | Edit `SEARXNG_PORT` in `.env`, then `docker compose down` and `scripts/up.sh` |
| Update | `git pull`, then `scripts/up.sh --update`. Run it now and then even without changes: it also updates Tor |
| Page down after a reboot | `scripts/up.sh` |
| See what is wrong | `docker compose logs`, then `tor`, `gluetun` or `searxng` |

Your own Compose changes go in `compose.override.yaml`, which Git ignores. Start with `scripts/up.sh`, not `docker compose up`: it creates the settings and starts things in the right order.

## What it hides, and what it does not

- Hidden from search engines: your home IP, cookies, browser fingerprint. Thumbnails also go through SearXNG.
- **This is not anonymity.** The search text itself can identify you, and clicking a result opens that site from your own connection. For anonymous browsing use Tor Browser.
- On the Tor routes a firewall lets only Tor out, name lookups included. This matters: parts of SearXNG ignore its proxy setting.
- `scripts/check.sh` asks `api.ipify.org` for your public IP, and `check.torproject.org` (or `api.ipify.org` on `vpn`) for the one SearXNG has.

## Engines

Tor exits and VPN addresses are shared, so some engines refuse some searches. SearXNG lists those next to the results and uses the rest.

- **Tor routes:** Brave, Bing, Google and DuckDuckGo are on. In tests on 2026-12-29 each of them answered sometimes and refused at other times. Searches took 1 to 6 seconds.
- **VPN route:** Brave, Qwant and DuckDuckGo are on. Google is off because it often answers with a CAPTCHA.
- **Mojeek** is turned off by SearXNG itself, because it now asks for a costly proof-of-work CAPTCHA.
- **Wikipedia, Wikidata and OpenStreetMap** are off, because SearXNG wants a contact address to send with each request, and that would identify you. To accept that, set `SEARXNG_CONTACT_URL` for `searxng` in `compose.override.yaml`.

## Development

`tests/e2e.sh tor|vpn|vpn-tor` tests one route from start to a dropped connection. The VPN routes use a throwaway WireGuard server, so no VPN account is needed, but a real provider is not tested. The Tor routes use the real Tor network.
