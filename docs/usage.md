# Usage and settings

Start with `scripts/up.sh [tor|vpn|vpn-tor]`. It saves the choice, so later starts need no argument.

## VPN

1. Download a **WireGuard** config from your provider and save it as `vpn/wg0.conf`. Its `Endpoint` must be an IP address, not a name.
2. Run `scripts/up.sh vpn` or `scripts/up.sh vpn-tor`.

No WireGuard file, or you want to choose countries? Edit `vpn.env` (created on first use) with the variables for [your provider](https://github.com/qdm12/gluetun-wiki/tree/latest/setup/providers).

## Everyday tasks

| Task | How |
|---|---|
| Stop | `docker compose down` |
| Switch route | `scripts/up.sh tor`, `vpn` or `vpn-tor` |
| Change engines | Edit `searxng/settings.tor.yml` or `searxng/settings.vpn.yml`, then `docker compose restart searxng` |
| Change VPN | Edit `vpn/wg0.conf` or `vpn.env`, then `docker compose down` and `scripts/up.sh` |
| Change port | Edit `SEARXNG_PORT` in `.env`, then `docker compose down` and `scripts/up.sh` |
| Update | `git pull`, then `scripts/up.sh --update`. Run it now and then even without changes: it also updates Tor |
| Page down after a reboot or a restart | `scripts/up.sh`. It notices and starts everything again |
| See what is wrong | `docker compose logs`, then `tor`, `gluetun` or `searxng` |

Your own Compose changes go in `compose.override.yaml`, which Git ignores. Start with `scripts/up.sh`, not `docker compose up`: it creates the settings and starts things in the right order.

## Files with your settings

Git ignores all of them. Do not share them.

| File | What is in it |
|---|---|
| `.env` | Route, port, and SearXNG's secret, made on the first start. `COMPOSE_FILE` is written by `scripts/up.sh` |
| `vpn.env` | Settings for Gluetun |
| `vpn/wg0.conf` | Your VPN's private key |
| `compose.override.yaml` | Your own Compose changes |

## Engines

Tor exits and VPN addresses are shared, so some engines refuse some searches. SearXNG lists those next to the results and uses the rest.

- **Tor routes:** Brave, Bing, Google and DuckDuckGo are on. In tests on 2026-12-29 each of them answered sometimes and refused at other times. Searches took 1 to 6 seconds.
- **VPN route:** Brave, Qwant and DuckDuckGo are on. Google is off because it often answers with a CAPTCHA.
- **Mojeek** is turned off by SearXNG itself, because it now asks for a costly proof-of-work CAPTCHA.
- **Wikipedia, Wikidata and OpenStreetMap** are off, because SearXNG wants a contact address to send with each request, and that would identify you. To accept that, set `SEARXNG_CONTACT_URL` for `searxng` in `compose.override.yaml`.

## Remove it

`docker compose down -v --rmi all` deletes the containers, their data and the images. Then delete the folder, which holds your settings.

## Coming from searxng-gluetun

That was this project's name until 2026-12-30. Stop the old containers once, or they keep the port: `docker compose -p searxng-gluetun down -v`. Your settings stay.
