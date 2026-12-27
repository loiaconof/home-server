#!/usr/bin/env bash
# Prepare the server: Docker, a clone of the repository and optional VNC.
# Safe to run again.
# Do not run it directly: scripts/local/bootstrap.sh sends it to the server
# together with the lib files it needs, since the repository is not there yet.
set -euo pipefail

install_docker
docker compose version >/dev/null 2>&1 || die "Docker is installed, but the Compose plugin is missing"
sudo docker info >/dev/null || die "Docker is installed, but its service is not running"

install_repo "$1"
configure_vnc "$2"

log "Ready: $(docker --version), $(docker compose version)"
