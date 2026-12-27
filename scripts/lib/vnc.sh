# shellcheck shell=bash
# Remote desktop on Raspberry Pi OS, meant to be sourced after common.sh.

# Turn VNC on (true) or off (false), or do nothing if it is already that way.
configure_vnc() {
  local wanted=$1 state desktop
  [[ $wanted == true || $wanted == false ]] || die "ENABLE_VNC must be true or false, got: $wanted"

  if ! command -v raspi-config >/dev/null; then
    [[ $wanted == false ]] || die "ENABLE_VNC only works on Raspberry Pi OS"
    return 0
  fi

  # raspi-config uses 0 for on and 1 for off.
  state=1
  if [[ $wanted == true ]]; then
    state=0
    desktop=$(find /usr/share/wayland-sessions /usr/share/xsessions -name '*.desktop' 2>/dev/null || true)
    [[ -n $desktop ]] || die "ENABLE_VNC needs a desktop, but this system has none"
  fi

  if [[ $(sudo raspi-config nonint get_vnc) != "$state" ]]; then
    sudo raspi-config nonint do_vnc "$state"
    [[ $(sudo raspi-config nonint get_vnc) == "$state" ]] || die "could not set VNC to $wanted"
  fi
  log "VNC enabled: $wanted"
}
