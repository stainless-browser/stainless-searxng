#!/usr/bin/env bash
# Start SearXNG behind the VPN, creating the local configuration on first run.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

DEFAULT_PORT=21010
umask 077

port_busy() {
  (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null || (exec 3<>"/dev/tcp/::1/$1") 2>/dev/null
}

check_vpn_config() {
  if [ ! -f vpn.env ]; then
    cp vpn.env.example vpn.env
    echo "Created vpn.env"
  fi

  local provider type endpoint
  provider=$(read_var vpn.env VPN_SERVICE_PROVIDER)
  type=$(read_var vpn.env VPN_TYPE)
  [ -n "$provider" ] || die "VPN_SERVICE_PROVIDER is empty in vpn.env"

  if [ "$provider" = custom ] && [ "$type" = wireguard ] &&
    [ -z "$(read_var vpn.env WIREGUARD_PRIVATE_KEY)" ]; then
    [ -f vpn/wg0.conf ] || die "no VPN configured. Save a WireGuard config from your provider as vpn/wg0.conf, or set up a provider in vpn.env. Then run this again."
    endpoint=$(sed -n 's/^[[:space:]]*Endpoint[[:space:]]*=[[:space:]]*//p' vpn/wg0.conf | head -n 1)
    [ -n "$endpoint" ] || die "vpn/wg0.conf has no Endpoint line"
    case "$endpoint" in
      \[*) ;;
      *[!0-9.:]*) die "the Endpoint in vpn/wg0.conf must be an IP address, not a name (Gluetun limitation): $endpoint" ;;
    esac
  fi
}

prepare_env() {
  touch .env
  if [ -z "$(read_var .env SEARXNG_SECRET)" ]; then
    local secret
    secret=$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')
    [ "${#secret}" -eq 64 ] || die "could not generate SEARXNG_SECRET"
    echo "SEARXNG_SECRET=$secret" >>.env
  fi

  PORT=$(read_var .env SEARXNG_PORT)
  if [ -n "$PORT" ]; then
    # A saved port may be in bookmarks or a Tailscale mount, so never move it.
    if [ -z "$(docker compose ps -q gluetun)" ] && port_busy "$PORT"; then
      die "port $PORT is used by another program. Stop it, or change SEARXNG_PORT in .env."
    fi
    return
  fi

  PORT=$DEFAULT_PORT
  while port_busy "$PORT"; do
    PORT=$((PORT + 1))
    [ "$PORT" -lt $((DEFAULT_PORT + 100)) ] || die "no free port from $DEFAULT_PORT up"
  done
  echo "SEARXNG_PORT=$PORT" >>.env
}

require_docker
check_vpn_config
prepare_env

# Gluetun goes first: some engines cannot create a container on the network of
# one that is not running yet.
for service in gluetun searxng; do
  if ! docker compose up -d --wait --wait-timeout 90 "$service"; then
    docker compose logs --tail 40 "$service" >&2
    die "$service did not become healthy, see the output above. For gluetun the usual cause is wrong or expired VPN credentials."
  fi
done

echo "SearXNG is up: http://127.0.0.1:$PORT"
echo "Check that searches leave through the VPN: scripts/check.sh"
