#!/usr/bin/env bash
# Usage: tests/e2e.sh tor|vpn|vpn-tor
# Runs the real start script for one route, in a temporary copy. The VPN routes
# use a local WireGuard server. The Tor routes use the real Tor network.
set -euo pipefail
cd "$(dirname "$0")/.."

ROUTE=${1:?usage: tests/e2e.sh tor|vpn|vpn-tor}
IMAGE="stainless-searxng-e2e-server-$$"
PYTHON=/usr/local/searxng/.venv/bin/python
work=$(mktemp -d)
export COMPOSE_PROJECT_NAME="stainless-searxng-e2e-$$" E2E_SERVER_IMAGE="$IMAGE"
# Used until up.sh writes .env.
export SEARXNG_SECRET=unused

cleanup() {
  (cd "$work" && docker compose down -v -t 2 --rmi local --remove-orphans >/dev/null 2>&1) || true
  docker image rm "$IMAGE" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT

pass() { echo "pass: $*"; }
flunk() {
  echo "FAIL: $*" >&2
  (cd "$work" && docker compose logs --tail 40 >&2) || true
  exit 1
}

start_vpn_server() {
  docker build -q --no-cache -t "$IMAGE" tests/wireguard-server >/dev/null
  cp tests/compose.e2e.yaml "$work/compose.override.yaml"
  mkdir "$work/e2e-server"
  cd "$work"

  if out=$(scripts/up.sh "$ROUTE" 2>&1); then flunk "up.sh started without a VPN config"; fi
  [[ $out == *"no VPN configured"* ]] || flunk "unclear error without a VPN config: $out"
  pass "refuses to start without a VPN config"

  server_key=$(wg genkey)
  client_key=$(wg genkey)
  server_pub=$(wg pubkey <<<"$server_key")
  client_pub=$(wg pubkey <<<"$client_key")
  cat >e2e-server/wg0.conf <<EOF
[Interface]
PrivateKey = $server_key
ListenPort = 51820
[Peer]
PublicKey = $client_pub
AllowedIPs = 10.99.0.2/32
EOF

  write_client vpn.example.com:51820
  if out=$(scripts/up.sh "$ROUTE" 2>&1); then flunk "up.sh accepted a host name as Endpoint"; fi
  [[ $out == *"must be an IP address"* ]] || flunk "unclear error for a host name Endpoint: $out"
  pass "rejects a host name Endpoint"

  local files=compose.yaml:compose.vpn.yaml:compose.override.yaml
  COMPOSE_FILE=$files docker compose up -d --wait --wait-timeout 60 vpn-server || flunk "the test VPN server did not start"
  server_ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$(COMPOSE_FILE=$files docker compose ps -q vpn-server)")
  [ -n "$server_ip" ] || flunk "the test VPN server has no address"
  write_client "$server_ip:51820"
}

wg() { docker run --rm -i "$IMAGE" wg "$@"; }

write_client() {
  cat >vpn/wg0.conf <<EOF
[Interface]
PrivateKey = $client_key
Address = 10.99.0.2/32
[Peer]
PublicKey = $server_pub
AllowedIPs = 0.0.0.0/0
Endpoint = $1
EOF
}

# reaches: SearXNG gets an answer from the internet, the way it asks engines.
reaches() {
  local proxy=
  [ "$ROUTE" = vpn ] || proxy=", proxy='socks5h://127.0.0.1:9050'"
  docker compose exec -T searxng "$PYTHON" -c "
from curl_cffi import requests
requests.get('https://check.torproject.org/api/ip', timeout=15$proxy).raise_for_status()" >/dev/null 2>&1
}

cp -R compose.yaml compose.*.yaml vpn.env.example searxng scripts tor "$work/"
mkdir "$work/vpn"
[ "$ROUTE" = tor ] || start_vpn_server
cd "$work"

unset SEARXNG_SECRET
scripts/up.sh "$ROUTE" || flunk "up.sh failed"
port=$(sed -n 's/^SEARXNG_PORT=//p' .env)
url="http://127.0.0.1:$port"
page=$(curl -fsS --max-time 10 "$url/") || flunk "nothing answers on port $port"
[[ $page == *SearXNG* ]] || flunk "no SearXNG page on port $port"
pass "serves the web page"

# What clients such as Stainless rely on, see docs/clients.md.
headers=$(curl -sS --max-time 8 -o answer.json -w '%{http_code} %{content_type} %{size_download}' \
  "$url/search?q=wikipedia&format=json") || flunk "no answer within 8 seconds"
read -r status type size <<<"$headers"
[ "$status" = 200 ] && [[ $type == application/json* ]] && [ "$size" -le 524288 ] ||
  flunk "unexpected JSON answer: $headers"
python3 -c 'import json; d=json.load(open("answer.json")); print("results:", len(d["results"]), "unresponsive:", d["unresponsive_engines"])'
curl -fsS --max-time 8 "$url/config" | python3 -c 'import json,sys; assert json.load(sys.stdin)["instance_name"] == sys.argv[1]' \
  "$([ "$ROUTE" = vpn ] && echo "SearXNG over VPN" || echo "SearXNG over Tor")" || flunk "wrong instance name"
pass "answers JSON searches the way clients need"

settings=$(cat .env)
scripts/up.sh >/dev/null || flunk "the second start failed"
[ "$(cat .env)" = "$settings" ] || flunk "a second start changed .env"
pass "second start keeps route, port and secret"

# What a crash or a reboot does: Compose does not restart the other containers.
owner=$([ "$ROUTE" = tor ] && echo tor || echo gluetun)
docker restart "$(docker compose ps -q "$owner")" >/dev/null || flunk "$owner did not restart"
scripts/up.sh >/dev/null || flunk "up.sh did not repair a restart of $owner"
curl -fsS --max-time 5 "$url/healthz" >/dev/null || flunk "no page after a restart of $owner"
[ "$(cat .env)" = "$settings" ] || flunk "the repair changed .env"
pass "up.sh repairs a restart of $owner"

if [ "$ROUTE" = vpn ]; then
  # The test server leaves through this computer, so the address check must
  # fail here while the leak check must pass.
  out=$(scripts/check.sh 2>&1) && flunk "check.sh missed that the public IP is the same"
  [[ $out == *"same public IP"* ]] || flunk "unexpected check.sh output: $out"
  [[ $out == *"ok:   blocked: the normal network card"* ]] || flunk "leak check failed: $out"
else
  scripts/check.sh || flunk "check.sh failed"
fi
pass "check.sh sees the right address, and nothing gets around the route"

reaches || flunk "no internet through the $ROUTE route"
if [ "$ROUTE" = tor ]; then
  docker compose exec -T tor sh -c 'iptables -I OUTPUT 1 -m owner --uid-owner tor ! -o lo -j DROP'
else
  docker compose stop -t 2 vpn-server >/dev/null 2>&1
fi
if reaches; then flunk "SearXNG reached the internet with the $ROUTE route down"; fi
pass "no internet when the route is down"
