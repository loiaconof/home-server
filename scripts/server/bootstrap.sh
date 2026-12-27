#!/usr/bin/env bash
# Prepare the server: install Docker if it is missing. Safe to run again.
# Self-contained, because it runs before the repository is on the server.
set -euo pipefail

log() { printf '==> %s\n' "$*"; }
die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

# Follows https://docs.docker.com/engine/install/debian/ (same steps on Ubuntu).
install_docker() {
  local ID="" VERSION_CODENAME="" url
  # shellcheck source=/dev/null
  source /etc/os-release
  case $ID in
    debian | ubuntu) url=https://download.docker.com/linux/$ID ;;
    *) die "unsupported system: ${ID:-unknown}. Install Docker manually, then run this again" ;;
  esac
  [[ -n $VERSION_CODENAME ]] || die "VERSION_CODENAME is missing from /etc/os-release"

  log "Installing Docker for $ID $VERSION_CODENAME"
  local apt=(sudo env DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=120)
  "${apt[@]}" update
  "${apt[@]}" install -y ca-certificates curl
  curl -fsSL -o /dev/null "$url/dists/$VERSION_CODENAME/Release" ||
    die "Docker has no packages for $ID $VERSION_CODENAME, or download.docker.com is unreachable"

  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL "$url/gpg" -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc
  sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: $url
Suites: $VERSION_CODENAME
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

  "${apt[@]}" update
  "${apt[@]}" install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
}

if command -v docker >/dev/null; then
  log "Docker is already installed"
else
  install_docker
fi

docker compose version >/dev/null 2>&1 || die "Docker is installed, but the Compose plugin is missing"
sudo docker info >/dev/null || die "Docker is installed, but its service is not running"
log "Ready: $(docker --version), $(docker compose version)"
