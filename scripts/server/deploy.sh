#!/usr/bin/env bash
# Switch the clone to a release, start the enabled stacks and make the server
# use its own Pi-hole.
# Do not run it directly: scripts/local/deploy.sh sends it to the server.
set -euo pipefail

checkout_release "${1:-}"
"$APP_DIR/scripts/server/stacks.sh" up

load_env "$APP_DIR/.env"
if [[ " $ENABLED_STACKS " == *" dns "* ]]; then
  use_pihole_dns
else
  use_default_dns
fi
