#!/usr/bin/env bash
# Set up key-based SSH access, then prepare the server by running
# scripts/server/bootstrap.sh on it.
set -euo pipefail

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"
# shellcheck source=scripts/lib/ssh-key.sh
source "$ROOT_DIR/scripts/lib/ssh-key.sh"

ensure_ssh_key

# The server clones over HTTPS, without credentials.
url=$(git -C "$ROOT_DIR" remote get-url origin)
url=${url/#git@github.com:/https://github.com/}
url=$(sed -E 's#^(https://)[^/@]*@#\1#' <<<"$url")

run_on_server \
  scripts/lib/common.sh \
  scripts/lib/docker.sh \
  scripts/lib/repo.sh \
  scripts/lib/vnc.sh \
  scripts/lib/disk.sh \
  scripts/server/bootstrap.sh -- "$url" "${ENABLE_VNC:-false}" "${MEDIA_DISK:-/mnt/media}"
