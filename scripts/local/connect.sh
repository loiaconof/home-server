#!/usr/bin/env bash
# Connect to the server over SSH, using the settings in .env.
# Any arguments are run as a command on the server instead of opening a shell.
set -euo pipefail

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

connect_server "$@"
