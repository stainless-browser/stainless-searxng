# Agent notes

Start with [how it works](docs/how-it-works.md) and [CONTRIBUTING.md](CONTRIBUTING.md).

- `scripts/up.sh` is the only supported way to start; `tests/e2e.sh` runs that same script.
- Before pushing: `shellcheck -x scripts/*.sh tests/*.sh tor/entrypoint.sh`, `actionlint`, and `tests/e2e.sh` for `tor`, `vpn` and `vpn-tor`. Run them one after the other: they restart containers, and another run could take the port meanwhile.
- `docs/clients.md` is a contract with other programs, such as the Stainless browser. Do not break it.
- The Tor routes rely on the firewall in `tor/entrypoint.sh`, not on SearXNG's proxy setting, which parts of SearXNG ignore. SearXNG must not run as root: the firewall tells programs apart by user.
- Scripts must run on the Bash 3.2 that macOS ships.
- Keep the Compose files portable: Porto (containerd) rejects `tag@digest` images, static container IPs and `logging` options, cannot replace a running container that holds a port, and prints nothing for `docker images -q NAME`.
- Never publish the port beyond `127.0.0.1`, and never commit `.env`, `vpn.env`, `compose.override.yaml` or `vpn/wg0.conf`.
- Tests, issues and logs never contain a real VPN config, home address or search.
- Prose here is plain and short, without em dashes.
