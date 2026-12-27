#!/usr/bin/env bash
# Connect to the server over SSH, using the settings in .env.
# Any arguments are run as a command on the server instead of opening a shell.
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
# shellcheck source=scripts/lib/common.sh
source "$ROOT_DIR/scripts/lib/common.sh"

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
