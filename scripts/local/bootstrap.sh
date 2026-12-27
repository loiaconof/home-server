#!/usr/bin/env bash
# Prepare the server over SSH by running scripts/server/bootstrap.sh on it.
set -euo pipefail

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# Everything is sent as an argument, not through stdin, so sudo can still ask
# for a password.
script=$(cat \
  "$ROOT_DIR/scripts/lib/common.sh" \
  "$ROOT_DIR/scripts/lib/docker.sh" \
  "$ROOT_DIR/scripts/server/bootstrap.sh")
connect_server "bash -c $(printf '%q' "$script")"
