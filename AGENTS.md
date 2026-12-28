# Agent notes

- `scripts/up.sh` is the only supported way to start; `tests/e2e.sh` runs that same script.
- Before pushing: `shellcheck -x scripts/*.sh tests/*.sh`, `actionlint`, `tests/e2e.sh`.
- Scripts must run on the Bash 3.2 that macOS ships.
- Keep `compose.yaml` portable: Porto (containerd) rejects `tag@digest` images, static container IPs and `logging` options.
- Never publish the port beyond `127.0.0.1`, and never commit `.env`, `vpn.env` or `vpn/wg0.conf`.
