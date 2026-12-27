#!/usr/bin/env bash
# Connect to the server over SSH, using the settings in .env.
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
# shellcheck source=scripts/lib/common.sh
source "$ROOT_DIR/scripts/lib/common.sh"

usage() {
  cat <<'USAGE'
Usage: scripts/local/connect.sh [COMMAND...]

Without arguments, open a shell on the server.
With arguments, run COMMAND on the server and return its exit code.

Examples:
  scripts/local/connect.sh
  scripts/local/connect.sh uptime
  scripts/local/connect.sh 'df -h | head'
USAGE
}

case ${1:-} in
  -h | --help)
    usage
    exit 0
    ;;
esac

load_env "$ROOT_DIR/.env"
require_var SERVER_HOST SERVER_USER
port=${SERVER_SSH_PORT:-22}

[[ $SERVER_HOST != 192.0.2.10 ]] || die "SERVER_HOST in .env is still the example value"
[[ $port =~ ^[0-9]+$ ]] || die "SERVER_SSH_PORT must be a number, got: $port"

ssh_args=(-p "$port" -o ConnectTimeout=10)
# Interactive commands such as htop need a terminal.
if [[ $# -gt 0 && -t 0 && -t 1 ]]; then
  ssh_args+=(-t)
fi

log "Connecting to $SERVER_USER@$SERVER_HOST:$port"
exec ssh "${ssh_args[@]}" -- "$SERVER_USER@$SERVER_HOST" "$@"
