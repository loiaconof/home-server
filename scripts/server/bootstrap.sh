#!/usr/bin/env bash
# Prepare the server: install Docker if it is missing. Safe to run again.
# Do not run it directly: scripts/local/bootstrap.sh sends it to the server
# together with the lib files it needs, since the repository is not there yet.
set -euo pipefail

if command -v docker >/dev/null; then
  log "Docker is already installed"
else
  install_docker
fi

docker compose version >/dev/null 2>&1 || die "Docker is installed, but the Compose plugin is missing"
sudo docker info >/dev/null || die "Docker is installed, but its service is not running"
log "Ready: $(docker --version), $(docker compose version)"
