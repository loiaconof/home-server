#!/usr/bin/env bash
# Copy .env to the server, switch it to a release and start the enabled stacks.
# Usage: scripts/local/deploy.sh [BRANCH|TAG|COMMIT]
# Without arguments, deploy the latest stacks release.
set -euo pipefail

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
# shellcheck source=scripts/lib/repo.sh
source "$ROOT_DIR/scripts/lib/repo.sh"

check_env

# Sent through stdin, so the secrets never show up in a process list.
log "Copying .env"
connect_server "[ -d $APP_DIR/.git ] || { echo 'error: run scripts/local/bootstrap.sh first' >&2; exit 1; }
  umask 077 && cat >$APP_DIR/.env.tmp && mv $APP_DIR/.env.tmp $APP_DIR/.env" <"$ROOT_DIR/.env"

run_on_server \
  scripts/lib/common.sh \
  scripts/lib/repo.sh \
  scripts/lib/dns.sh \
  scripts/server/deploy.sh -- "$@"
