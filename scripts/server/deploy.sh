#!/usr/bin/env bash
# Switch the clone to a release and start the enabled stacks.
# Do not run it directly: scripts/local/deploy.sh sends it to the server.
set -euo pipefail

checkout_release "${1:-}"
"$APP_DIR/scripts/server/stacks.sh" up
