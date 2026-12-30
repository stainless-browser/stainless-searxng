# How it works

For people who change this project.

## Containers

| Route | Containers | Owns the network and the port |
|---|---|---|
| `tor` | `tor`, `searxng` | `tor` |
| `vpn` | `gluetun`, `searxng` | `gluetun` |
| `vpn-tor` | `gluetun`, `tor`, `searxng` | `gluetun` |

`searxng` joins the owner's network (`network_mode: service:...`). It has no other way out, so a route that drops leaves searches without a connection.

- **VPN:** Gluetun's own firewall blocks everything outside the tunnel.
- **Tor:** `tor/entrypoint.sh` adds firewall rules that let only the user `tor` out. SearXNG also gets Tor as its proxy, but some engines and its tracker list ignore that, so the firewall is what counts. It tells programs apart by user, so SearXNG must not run as root.
- **Both:** Gluetun runs as root in the same network, so its traffic is allowed too, and Gluetun's firewall limits it to the tunnel.

If the owner restarts on its own, the others keep the old network and look healthy while the page is dead. `scripts/up.sh` asks the page itself and then starts everything again.

## Files

| Path | What it is |
|---|---|
| `compose.yaml` | SearXNG |
| `compose.tor.yaml`, `compose.vpn.yaml`, `compose.vpn-tor.yaml` | What each route adds |
| `searxng/` | SearXNG's settings for each route |
| `tor/` | The Tor image: firewall, then Tor |
| `scripts/up.sh` | Settings on first use, route, start in order, repair |
| `scripts/check.sh` | Which address engines see, and three attempts to get around the route |
| `tests/e2e.sh` | One route from an empty folder to a dropped connection, in a temporary copy |
| `tests/wireguard-server/` | A throwaway VPN server for the tests |

## Tests

`tests/e2e.sh tor|vpn|vpn-tor` runs the real start script. The VPN routes use the throwaway WireGuard server, so a real provider is not tested. The Tor routes use the real Tor network, so they need a connection that allows it.

## Versions

Dependabot proposes new SearXNG and Gluetun images, Alpine and GitHub Actions. Tor comes from Alpine's packages when the image is built: `scripts/up.sh --update` builds it again.
