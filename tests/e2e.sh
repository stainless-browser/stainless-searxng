#!/usr/bin/env bash
# Runs the real start script against a local WireGuard server, in a temporary copy.
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGE=searxng-gluetun-e2e-server
work=$(mktemp -d)
export COMPOSE_PROJECT_NAME="searxng-gluetun-e2e-$$"
export COMPOSE_FILE=compose.yaml:tests/compose.e2e.yaml

cleanup() {
  (cd "$work" && SEARXNG_SECRET=unused docker compose down -v -t 2 --remove-orphans >/dev/null 2>&1) || true
  docker image rm "$IMAGE" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT

pass() { echo "pass: $*"; }
flunk() {
  echo "FAIL: $*" >&2
  (cd "$work" && SEARXNG_SECRET=unused docker compose logs --tail 40 >&2) || true
  exit 1
}

cp -R compose.yaml vpn.env.example searxng scripts tests "$work/"
mkdir "$work/vpn" "$work/e2e-server"
docker build -q --no-cache -t "$IMAGE" tests/wireguard-server >/dev/null
cd "$work"

if out=$(scripts/up.sh 2>&1); then flunk "up.sh started without a VPN config"; fi
[[ $out == *"no VPN configured"* ]] || flunk "unclear error without a VPN config: $out"
pass "refuses to start without a VPN config"

wg() { docker run --rm -i "$IMAGE" wg "$@"; }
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

write_client vpn.example.com:51820
if out=$(scripts/up.sh 2>&1); then flunk "up.sh accepted a host name as Endpoint"; fi
[[ $out == *"must be an IP address"* ]] || flunk "unclear error for a host name Endpoint: $out"
pass "rejects a host name Endpoint"

SEARXNG_SECRET=unused docker compose up -d --wait --wait-timeout 60 vpn-server || flunk "the test VPN server did not start"
server_ip=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$(SEARXNG_SECRET=unused docker compose ps -q vpn-server)")
[ -n "$server_ip" ] || flunk "the test VPN server has no address"
write_client "$server_ip:51820"
scripts/up.sh
port=$(sed -n 's/^SEARXNG_PORT=//p' .env)
page=$(curl -fsS --max-time 10 "http://127.0.0.1:$port/") || flunk "nothing answers on port $port"
[[ $page == *SearXNG* ]] || flunk "no SearXNG page on port $port"
pass "serves the web page"
curl -fsS --max-time 30 "http://127.0.0.1:$port/search?q=wikipedia&format=json" |
  python3 -c 'import json,sys; d=json.load(sys.stdin); print("results:", len(d["results"]), "unresponsive:", d["unresponsive_engines"])' ||
  flunk "no JSON answer"
pass "answers JSON searches"

settings=$(cat .env)
scripts/up.sh >/dev/null
[ "$(cat .env)" = "$settings" ] || flunk "a second start changed .env"
pass "second start keeps port and secret"

# The test server leaves through this computer, so the address check must fail
# here while the leak check must pass.
out=$(scripts/check.sh 2>&1) && flunk "check.sh missed that the public IP is the same"
[[ $out == *"same public IP"* ]] || flunk "unexpected check.sh output: $out"
[[ $out == *"traffic outside the VPN is blocked"* ]] || flunk "leak check failed: $out"
pass "check.sh spots an unhidden IP, and nothing bypasses the VPN"

reach='import urllib.request as r; r.urlopen("https://api.ipify.org", timeout=10)'
docker compose stop -t 2 vpn-server >/dev/null 2>&1
if docker compose exec -T searxng /usr/local/searxng/.venv/bin/python -c "$reach" >/dev/null 2>&1; then
  flunk "SearXNG reached the internet with the VPN down"
fi
pass "no internet when the VPN is down"
