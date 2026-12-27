#!/usr/bin/env bash
# Prepare the server over SSH by running scripts/server/bootstrap.sh on it.
set -euo pipefail

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

# The server clones over HTTPS, without credentials.
url=$(git -C "$ROOT_DIR" remote get-url origin)
url=${url/#git@github.com:/https://github.com/}
url=$(sed -E 's#^(https://)[^/@]*@#\1#' <<<"$url")

run_on_server \
  scripts/lib/common.sh \
  scripts/lib/docker.sh \
  scripts/lib/repo.sh \
  scripts/server/bootstrap.sh -- "$url"
