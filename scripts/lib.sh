# shellcheck shell=bash
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

require_docker() {
  command -v docker >/dev/null || die "docker is not installed"
  docker compose version >/dev/null 2>&1 || die "the Docker Compose plugin is not installed"
  docker info >/dev/null 2>&1 || die "the Docker engine is not running"
}

# read_var FILE NAME: last value of NAME in an env file, empty when missing.
read_var() {
  [ -f "$1" ] || return 0
  sed -n "s/^$2=//p" "$1" | tail -n 1
}

# set_var FILE NAME VALUE: replace NAME in an env file, or add it.
set_var() {
  local rest
  [ "$(read_var "$1" "$2")" != "$3" ] || return 0
  rest=$(grep -v "^$2=" "$1" || true)
  printf '%s\n' ${rest:+"$rest"} "$2=$3" >"$1"
}
