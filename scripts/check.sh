#!/usr/bin/env bash
# Verify that SearXNG reaches the internet only through the VPN.
# Asks api.ipify.org for the public IP twice: from this computer and from SearXNG.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

IP_URL=https://api.ipify.org
failed=0

ok() { echo "ok:   $*"; }
fail() {
  echo "FAIL: $*" >&2
  failed=1
}

in_searxng() {
  docker compose exec -T searxng /usr/local/searxng/.venv/bin/python -c "$1"
}

require_docker
[ -n "$(docker compose ps -q --status running searxng)" ] || die "SearXNG is not running, start it with scripts/up.sh"

home_ip=$(curl -fsS --max-time 15 "$IP_URL") || die "could not get this computer's public IP"
if vpn_ip=$(in_searxng "import urllib.request as r; print(r.urlopen('$IP_URL', timeout=15).read().decode())"); then
  if [ "$vpn_ip" = "$home_ip" ]; then
    fail "SearXNG has the same public IP as this computer ($home_ip). Is this computer on the same VPN?"
  else
    ok "engines see $vpn_ip, not $home_ip"
  fi
else
  fail "SearXNG cannot reach the internet through the VPN"
fi

# Forces a connection out of the normal network card. The firewall must drop it.
result=$(in_searxng "
import socket
s = socket.socket()
s.settimeout(5)
s.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, b'eth0')
try:
    s.connect(('1.1.1.1', 443))
    print('leaked')
except OSError:
    print('blocked')
") || result=error
case "$result" in
  blocked) ok "traffic outside the VPN is blocked" ;;
  leaked) fail "SearXNG can reach the internet without the VPN" ;;
  *) fail "could not run the leak test" ;;
esac

exit "$failed"
