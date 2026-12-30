#!/usr/bin/env bash
# Manage the stacks on the server.
# Usage: stacks.sh up|down|status [STACK...]
# Without stack names, act on ENABLED_STACKS from .env. In that case "up" also
# stops the stacks that are no longer enabled. Their data is kept.
set -euo pipefail

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

action=${1:-}
[[ $# -eq 0 ]] || shift
case $action in
  up) args=(up -d --remove-orphans --wait --wait-timeout 180) ;;
  down) args=(down) ;;
  status) args=(ps --all) ;;
  *) die "usage: stacks.sh up|down|status [STACK...]" ;;
esac

load_env "$ROOT_DIR/.env"
require_var ENABLED_STACKS
disabled=()
if [[ $# -gt 0 ]]; then
  stacks=("$@")
else
  read -ra stacks <<<"$ENABLED_STACKS"
  if [[ $action == up ]]; then
    for file in "$ROOT_DIR"/stacks/*/compose.yaml; do
      stack=$(basename "$(dirname "$file")")
      [[ " ${stacks[*]} " == *" $stack "* ]] || disabled+=("$stack")
    done
  fi
fi

create_network() {
  ! sudo docker network inspect "$1" >/dev/null 2>&1 || return 0
  log "Creating the $1 network"
  sudo docker network create "$@" >/dev/null
}

# Shared by the reverse proxy and the stacks it serves. The torrent stack has
# its own, with a fixed subnet that its firewall rules refer to.
if [[ $action == up ]]; then
  create_network proxy
  create_network torrent --subnet 172.30.54.0/29
fi

# A broken stack must not stop the others from running.
failed=""
for stack in "${stacks[@]}"; do
  file=$ROOT_DIR/stacks/$stack/compose.yaml
  log "$stack: $action"
  if [[ ! -f $file ]]; then
    log "$stack: $file not found"
    failed+=" $stack"
  elif ! sudo docker compose --env-file "$ROOT_DIR/.env" -f "$file" "${args[@]}"; then
    failed+=" $stack"
  fi
done
# The project name of a stack is the name of its folder.
for stack in ${disabled[@]+"${disabled[@]}"}; do
  [[ -n $(sudo docker ps --all --quiet --filter "label=com.docker.compose.project=$stack") ]] || continue
  log "$stack: not enabled, stopping it"
  sudo docker compose --env-file "$ROOT_DIR/.env" -f "$ROOT_DIR/stacks/$stack/compose.yaml" down || failed+=" $stack"
done
[[ -z $failed ]] || die "failed stacks:$failed"
