# Connecting a client

For browsers, scripts and AI agents that read results from this instance. `tests/e2e.sh` checks everything in the first table on every route.

| | |
|---|---|
| Address | `http://127.0.0.1:21010`, or the port saved as `SEARXNG_PORT` in `.env`. Only this computer can connect |
| Search | `GET /search?q=<query>&format=json`, answers `200` with `application/json`, no redirect |
| Time | An answer within 8 seconds. Engines get 6 |
| Size | Under 512 KiB |
| Which route | `instance_name` in `GET /config`: `SearXNG over Tor` for `tor` and `vpn-tor`, `SearXNG over VPN` for `vpn` |

Also useful:

- `GET /healthz` answers `OK` when SearXNG runs. It does not test the route.
- `unresponsive_engines` in a search answer lists each engine that failed, and why. When all fail, `results` is empty: show that as a failure, not as "no results".
- `instance_name` is a label from the settings file, not proof. `scripts/check.sh` is the proof.
- When the route is down, searches fail. Do not retry them on a direct connection.

## Stainless

1. Start this project with `scripts/up.sh`.
2. In Stainless open `stainless://search`, then **Sources and privacy**.
3. Enter `http://127.0.0.1:21010` as the address of your own SearXNG instance. If your version has **Test the instance**, choose it. Then save.
4. Turn off the Wikipedia and Wiktionary sources if they should not see your home address: Stainless asks them directly, not through this instance.

**Test the instance** sends no search, so it also succeeds while the route is down. A search then fails, and says so.

To use the SearXNG page itself instead, choose **Add the instance as a search engine** there, or add one in Settings with the address `http://127.0.0.1:21010/search?q=%s`.

If the Stainless profile uses its own proxy, add `127.0.0.1` to the sites that skip it.

Checked on 2026-12-30 with a build of Stainless's source and the `tor` route: test, search, and a search with Tor stopped.
