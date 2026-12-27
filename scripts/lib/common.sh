# shellcheck shell=bash
# Shared helpers, meant to be sourced. Compatible with Bash 3.2 (macOS).

# An exported CDPATH would make cd resolve relative paths elsewhere.
ROOT_DIR=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)

log() { printf '==> %s\n' "$*" >&2; }
die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

# Load KEY=VALUE pairs from a file without executing its content.
load_env() {
  local file=$1 line key value
  [[ -f $file ]] || die "$file not found. Create it with: cp .env.example .env && chmod 600 .env"

  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ $line =~ ^([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]] || continue
    key=${BASH_REMATCH[1]}
    value=${BASH_REMATCH[2]}
    if [[ $value =~ ^\"([^\"]*)\" || $value =~ ^\'([^\']*)\' ]]; then
      value=${BASH_REMATCH[1]}
    else
      value=${value%%[[:space:]]#*}
      value=${value%"${value##*[![:space:]]}"}
    fi
    export "$key=$value"
  done <"$file"
}

require_var() {
  local name
  for name in "$@"; do
    [[ -n ${!name:-} ]] || die "$name is not set in .env"
  done
}

# Key used only for the server. scripts/local/bootstrap.sh creates it.
SSH_KEY=$HOME/.ssh/home_server

# Read the connection settings from .env into SERVER and SSH_ARGS.
load_connection() {
  load_env "$ROOT_DIR/.env"
  require_var SERVER_HOST SERVER_USER
  local port=${SERVER_SSH_PORT:-22}

  [[ $SERVER_HOST != 192.0.2.10 ]] || die "SERVER_HOST in .env is still the example value"
  [[ $port =~ ^[0-9]+$ ]] || die "SERVER_SSH_PORT must be a number, got: $port"

  SERVER=$SERVER_USER@$SERVER_HOST
  SSH_ARGS=(-p "$port" -o ConnectTimeout=10)
  if [[ -f $SSH_KEY ]]; then
    # UseKeychain stores the passphrase on macOS; other systems ignore it.
    SSH_ARGS+=(-i "$SSH_KEY" -o IdentitiesOnly=yes -o AddKeysToAgent=yes
      -o IgnoreUnknown=UseKeychain -o UseKeychain=yes)
  fi
}

# Open a shell on the server or, with arguments, run them as a remote command.
connect_server() {
  load_connection
  # Interactive commands such as htop or sudo need a terminal.
  if [[ $# -gt 0 && -t 0 && -t 1 ]]; then
    SSH_ARGS+=(-t)
  fi

  log "Connecting to $SERVER"
  ssh "${SSH_ARGS[@]}" -- "$SERVER" "$@"
}

# Join local script files, send them to the server and run them as one script.
# Usage: run_on_server FILE... [-- ARG...]
# The code travels as an argument, not through stdin, so sudo can still ask for
# a password.
run_on_server() {
  local files=() script command
  while [[ $# -gt 0 && $1 != -- ]]; do
    files+=("$ROOT_DIR/$1")
    shift
  done
  [[ $# -eq 0 ]] || shift

  script=$(cat "${files[@]}")
  command="bash -c $(printf '%q' "$script") bash"
  [[ $# -eq 0 ]] || command+=$(printf ' %q' "$@")
  connect_server "$command"
}

# Stop if .env lacks a variable of .env.example or still has example secrets.
check_env() {
  local key missing=""
  [[ -f $ROOT_DIR/.env ]] || die "$ROOT_DIR/.env not found. Create it with: cp .env.example .env && chmod 600 .env"
  while IFS= read -r key; do
    grep -q "^$key=" "$ROOT_DIR/.env" || missing+=" $key"
  done < <(sed -nE 's/^([A-Za-z_][A-Za-z0-9_]*)=.*/\1/p' "$ROOT_DIR/.env.example")
  [[ -z $missing ]] || die "missing from .env, see .env.example:$missing"
  ! grep -qE '^[A-Za-z_]+=.*change-me' "$ROOT_DIR/.env" || die ".env still contains the example value change-me"
}
