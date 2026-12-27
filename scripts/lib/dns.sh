# shellcheck shell=bash
# DNS settings of the server itself, meant to be sourced after common.sh.

DNS_CONF=/etc/NetworkManager/conf.d/90-home-server-dns.conf

# Make the server use its own Pi-hole. The public resolver is only a fallback:
# it is asked when Pi-hole does not answer, so a stopped Pi-hole cannot prevent
# the server from downloading what it needs to recover.
use_pihole_dns() {
  local conf
  conf="# Managed by home-server
[global-dns-domain-*]
servers=127.0.0.1,9.9.9.9"

  if ! systemctl is-active --quiet NetworkManager; then
    log "NetworkManager is not running: set the server DNS to 127.0.0.1 manually"
    return
  fi
  if [[ -f $DNS_CONF && $(<"$DNS_CONF") == "$conf" ]] && resolves_through_pihole; then
    log "The server already uses Pi-hole"
    return
  fi

  sudo tee "$DNS_CONF" >/dev/null <<<"$conf"
  sudo systemctl reload NetworkManager
  if ! resolves_through_pihole; then
    use_default_dns
    die "the server cannot use Pi-hole, its previous DNS settings were restored"
  fi
  log "The server now uses Pi-hole"
}

# Go back to the DNS servers provided by the network.
use_default_dns() {
  [[ -f $DNS_CONF ]] || return 0
  sudo rm "$DNS_CONF"
  sudo systemctl reload NetworkManager
  log "The server uses the DNS provided by the network"
}

# Only Pi-hole knows the name pi.hole.
resolves_through_pihole() {
  local _
  for _ in 1 2 3 4 5; do
    ! getent hosts pi.hole >/dev/null || return 0
    sleep 1
  done
  return 1
}
