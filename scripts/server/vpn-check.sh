#!/usr/bin/env bash
# Check that qBittorrent only reaches the internet through the VPN, also while
# the VPN is down. Interrupts the running downloads for a few seconds.
set -euo pipefail

# shellcheck source=scripts/lib/common.sh
source "$(dirname "${BASH_SOURCE[0]}")/../lib/common.sh"

url=https://api.ipify.org
inside() { sudo docker exec qbittorrent curl -fsS --max-time 8 "$@" 2>/dev/null; }

home=$(curl -4fsS --max-time 10 "$url") || die "the server cannot reach $url"
vpn=$(inside -4 "$url") || die "qBittorrent cannot reach the internet: check the logs of gluetun"
log "Address of the server:      $home"
log "Address of qBittorrent:     $vpn"
[[ $home != "$vpn" ]] || die "qBittorrent is NOT using the VPN: stop it now"

! inside -6 https://api6.ipify.org >/dev/null || die "qBittorrent can use IPv6 outside the VPN"
log "IPv6 is not reachable:      ok"

sudo docker exec qbittorrent grep -qxF 'Session\Interface=tun0' /config/qBittorrent/config/qBittorrent.conf ||
  die "qBittorrent is not bound to the VPN interface"
log "Bound to the VPN interface: ok"

# Gluetun notices that the tunnel is broken and is restarted to recover.
log "Turning the VPN off for a moment"
trap 'log "Restoring the VPN"; sudo docker restart gluetun >/dev/null; sudo docker restart qbittorrent >/dev/null' EXIT
sudo docker exec gluetun ip link set tun0 down
if leaked=$(inside -4 "$url"); then
  die "qBittorrent still reached the internet with the VPN off, as $leaked"
fi
log "Nothing leaves without VPN: ok"
