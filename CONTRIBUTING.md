# Contributing

Bug reports, fixes, tests and better docs are welcome. Everyone follows the [Code of Conduct](CODE_OF_CONDUCT.md).

**Using a coding agent?** Have it read [AGENTS.md](AGENTS.md) first.

## Report a problem

Search the [issues](https://github.com/stainless-browser/stainless-searxng/issues), then open one with the route, your operating system, `docker version`, the steps, and the output of `scripts/up.sh` or `scripts/check.sh`.

**Remove your IP addresses, VPN config and searches first.** `scripts/check.sh` prints your home address, and `docker compose logs` can show it too.

A way around the route is a vulnerability: report it [privately](SECURITY.md).

## Change something

For more than a small fix, open an issue first.

1. Branch from `main`, one topic per pull request.
2. Read [how it works](docs/how-it-works.md).
3. Add or change tests in `tests/e2e.sh`. Never use a real VPN account, key or search in them.
4. Update the docs in the same pull request.
5. Run the checks below, and say in the pull request which ones you could not run.

```bash
shellcheck -x scripts/*.sh tests/*.sh tor/entrypoint.sh
actionlint
tests/e2e.sh tor
tests/e2e.sh vpn
tests/e2e.sh vpn-tor
```

You need Docker with Compose 2.24.4 or later, `curl`, `python3`, [ShellCheck](https://www.shellcheck.net) and [actionlint](https://github.com/rhysd/actionlint). No VPN account is needed. [CI](.github/workflows/ci.yml) runs ShellCheck and the three routes.

You are responsible for everything you contribute, AI-assisted or not. Test it, and be able to explain what it does and why.

## License

Contributions are accepted under the [Apache License 2.0](LICENSE), as section 5 of it describes. There is no separate agreement.
