#!/usr/bin/env bash
# Verify which address search engines see, and that nothing gets around the route.
# Asks api.ipify.org for this computer's public IP, and check.torproject.org or
# api.ipify.org for the one SearXNG has.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

failed=0

ok() { echo "ok:   $*"; }
fail() {
  echo "FAIL: $*" >&2
  failed=1
}

in_searxng() {
  docker compose exec -T searxng /usr/local/searxng/.venv/bin/python -c "$1"
}

# expect_blocked NAME PYTHON: the Python statement must fail with an OSError.
expect_blocked() {
  local result
  result=$(in_searxng "
import socket
s = socket.socket()
s.settimeout(5)
try:
    $2
    print('leaked')
except PermissionError:
    raise
except OSError:
    print('blocked')
") || result=error
  case "$result" in
    blocked) ok "blocked: $1" ;;
    leaked) fail "not blocked: $1" ;;
    *) fail "could not test: $1" ;;
  esac
}

require_docker
route=$(read_var .env SEARXNG_ROUTE)
[ -n "$route" ] && [ -n "$(docker compose ps -q --status running searxng)" ] ||
  die "SearXNG is not running, start it with scripts/up.sh"

home_ip=$(curl -fsS --max-time 15 https://api.ipify.org) || die "could not get this computer's public IP"

if [ "$route" = vpn ]; then
  seen_ip=$(in_searxng "
import urllib.request as r
print(r.urlopen('https://api.ipify.org', timeout=15).read().decode())") || seen_ip=
else
  # Prints the address only when the Tor Project confirms that it is an exit.
  seen_ip=$(in_searxng "
from curl_cffi import requests
d = requests.get('https://check.torproject.org/api/ip', proxy='socks5h://127.0.0.1:9050', timeout=30).json()
print(d['IP'] if d['IsTor'] else '')") || seen_ip=
fi

if [ -z "$seen_ip" ]; then
  fail "SearXNG cannot reach the internet through the $route route"
elif [ "$seen_ip" = "$home_ip" ]; then
  fail "SearXNG has the same public IP as this computer ($home_ip). Is this computer on the same VPN?"
elif [ "$route" = vpn ]; then
  ok "engines see the VPN's $seen_ip, not $home_ip"
else
  ok "engines see a Tor exit such as $seen_ip, not $home_ip"
fi

expect_blocked "the normal network card" \
  "s.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, b'eth0'); s.connect(('1.1.1.1', 443))"
if [ "$route" != vpn ]; then
  expect_blocked "connections outside Tor" "s.connect(('1.1.1.1', 443))"
  expect_blocked "name lookups outside Tor" "socket.getaddrinfo('example.com', 443)"
fi

exit "$failed"
