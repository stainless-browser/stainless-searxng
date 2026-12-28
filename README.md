# searxng-gluetun

Self-host [SearXNG](https://github.com/searxng/searxng) at home, with every search leaving through a VPN ([Gluetun](https://github.com/qdm12/gluetun)). Search engines see the VPN's shared address, not yours. If the VPN drops, searches stop instead of falling back to your home connection.

## Start

You need Docker with Compose, and a VPN subscription.

1. Download a **WireGuard** config from your VPN provider and save it as `vpn/wg0.conf`. Its `Endpoint` must be an IP address, not a name.
2. Start it. The script prints the address, <http://127.0.0.1:21010> unless that port was busy on the first start:

   ```bash
   scripts/up.sh
   ```

3. Check that it hides you:

   ```bash
   scripts/check.sh
   ```

No WireGuard file, or you want to choose countries? Edit `vpn.env` (created on first start) with the variables for [your provider](https://github.com/qdm12/gluetun-wiki/tree/main/setup/providers).

## Use it

- **Browser:** add `http://127.0.0.1:21010/search?q=%s` as a search engine.
- **Scripts and AI agents:** `http://127.0.0.1:21010/search?q=hello&format=json`
- **Phone, over Tailscale:** `tailscale serve --bg --https=8445 http://127.0.0.1:21010`. The port is only published on this computer, so nobody else on your network can reach it.

## Everyday tasks

| Task | How |
|---|---|
| Stop | `docker compose down` |
| Change engines | Edit `searxng/settings.yml`, then `docker compose restart searxng` |
| Change VPN | Edit `vpn/wg0.conf` or `vpn.env`, then `docker compose down` and `scripts/up.sh` |
| Change port | Edit `SEARXNG_PORT` in `.env`, then `scripts/up.sh` |
| Update | `git pull`, then `scripts/up.sh`. Dependabot proposes new versions weekly |
| Page down after a reboot | `scripts/up.sh` |
| See what is wrong | `docker compose logs gluetun` or `docker compose logs searxng` |

Start with `scripts/up.sh` rather than `docker compose up`: it creates the settings and starts Gluetun first, which some container engines need.

## What it hides, and what it does not

- Hidden from search engines: your home IP, cookies, browser fingerprint. Thumbnails also go through SearXNG.
- Not hidden: the search text itself. Your VPN provider sees which engines you contact, but not what you search.
- Clicking a result opens that site from your own connection, as usual.
- `scripts/check.sh` asks `api.ipify.org` for your public IP, once directly and once through the VPN.

## Engines

Brave, Qwant and DuckDuckGo are on, together with SearXNG's other defaults. VPN addresses are shared, so an engine may refuse some searches: SearXNG lists those next to the results and uses the rest. Changing VPN server often helps.

- **Google** is off because it often answers with a CAPTCHA.
- **Mojeek** is turned off by SearXNG itself, because it now asks for a costly proof-of-work CAPTCHA.

## Development

`tests/e2e.sh` runs everything against a throwaway WireGuard server, so it needs no VPN account. It checks the start script, the page, JSON search, the leak check, and that nothing gets out when the VPN is down. It cannot test a real VPN provider.
