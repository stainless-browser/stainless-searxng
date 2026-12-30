#!/usr/bin/env bash
# Start SearXNG, creating the local configuration on first run.
set -euo pipefail
# shellcheck source=scripts/lib.sh
. "$(dirname "$0")/lib.sh"

DEFAULT_PORT=21010
umask 077

usage() {
  cat <<EOF
Usage: scripts/up.sh [--update] [tor|vpn|vpn-tor]

  tor      search engines see a Tor exit. Needs no VPN (default)
  vpn      search engines see your VPN's address
  vpn-tor  search engines see a Tor exit, and Tor connects through your VPN

The choice is saved, so later starts need no argument.

  --update  stop first, get the image versions in the compose files, and build
            Tor again with the latest packages. Run it after git pull
EOF
}

port_busy() {
  (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null || (exec 3<>"/dev/tcp/::1/$1") 2>/dev/null
}

page_answers() {
  curl -fsS --max-time 5 --retry "$1" --retry-delay 1 --retry-all-errors \
    -o /dev/null "http://127.0.0.1:$PORT/healthz" 2>/dev/null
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

prepare_route() {
  local saved files
  touch .env
  saved=$(read_var .env SEARXNG_ROUTE)
  ROUTE=${1:-${saved:-tor}}

  case "$ROUTE" in
    tor) files=compose.yaml:compose.tor.yaml SERVICES="tor searxng" ;;
    vpn) files=compose.yaml:compose.vpn.yaml SERVICES="gluetun searxng" ;;
    vpn-tor) files=compose.yaml:compose.vpn.yaml:compose.tor.yaml:compose.vpn-tor.yaml SERVICES="gluetun tor searxng" ;;
    *)
      usage >&2
      die "unknown route: $ROUTE"
      ;;
  esac
  [ "$ROUTE" = tor ] || check_vpn_config
  [ ! -f compose.override.yaml ] || files=$files:compose.override.yaml

  # The routes share a port and a network, so the old one has to go first.
  if [ -n "$saved" ] && [ "$saved" != "$ROUTE" ]; then
    docker compose down --remove-orphans || die "could not stop the $saved route"
  fi
  set_var .env SEARXNG_ROUTE "$ROUTE"
  # Compose reads this, so plain "docker compose" commands work too.
  set_var .env COMPOSE_FILE "$files"
}

prepare_env() {
  if [ -z "$(read_var .env SEARXNG_SECRET)" ]; then
    local secret
    secret=$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')
    [ "${#secret}" -eq 64 ] || die "could not generate SEARXNG_SECRET"
    set_var .env SEARXNG_SECRET "$secret"
  fi

  PORT=$(read_var .env SEARXNG_PORT)
  if [ -n "$PORT" ]; then
    # A saved port may be in bookmarks or a Tailscale mount, so never move it.
    if [ -z "$(docker compose ps -q)" ] && port_busy "$PORT"; then
      die "port $PORT is used by another program. Stop it, or change SEARXNG_PORT in .env."
    fi
    return
  fi

  PORT=$DEFAULT_PORT
  while port_busy "$PORT"; do
    PORT=$((PORT + 1))
    [ "$PORT" -lt $((DEFAULT_PORT + 100)) ] || die "no free port from $DEFAULT_PORT up"
  done
  set_var .env SEARXNG_PORT "$PORT"
}

update=
route=
for arg in "$@"; do
  case "$arg" in
    -h | --help)
      usage
      exit
      ;;
    --update) update=1 ;;
    -*) die "unknown option: $arg, see scripts/up.sh --help" ;;
    *)
      [ -z "$route" ] || die "only one route at a time, see scripts/up.sh --help"
      route=$arg
      ;;
  esac
done

require_docker
prepare_route "$route"
prepare_env

if [ -n "$update" ]; then
  docker compose down --remove-orphans || die "could not stop the running version"
elif [ -n "$(docker compose ps -a -q searxng)" ] && ! page_answers 0; then
  # When tor or gluetun restarts on its own, the containers that share its
  # network keep the old one, and still look healthy.
  # shellcheck disable=SC2086
  docker compose rm -sf $SERVICES || die "could not stop the broken containers"
fi
if [ "$ROUTE" != vpn ]; then
  if [ -n "$update" ]; then
    docker compose build --quiet --pull --no-cache tor || die "could not build the Tor image"
  elif ! docker image inspect "$(docker compose config --images tor | grep -- '-tor$')" >/dev/null 2>&1; then
    docker compose build --quiet tor || die "could not build the Tor image"
  fi
fi

# One at a time, in order: some engines cannot create a container on the network
# of one that is not running yet.
for service in $SERVICES; do
  if ! docker compose up -d --wait --wait-timeout 90 "$service"; then
    docker compose logs --tail 40 "$service" >&2
    die "$service did not become healthy, see the output above. For gluetun the usual cause is wrong or expired VPN credentials, for tor a network that blocks Tor."
  fi
done
page_answers 10 || die "SearXNG runs, but http://127.0.0.1:$PORT does not answer. See docker compose logs."

echo "SearXNG is up, route $ROUTE: http://127.0.0.1:$PORT"
echo "Check what search engines see: scripts/check.sh"
