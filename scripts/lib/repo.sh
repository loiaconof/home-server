# shellcheck shell=bash
# Helpers for the repository clone on the server, meant to be sourced after
# common.sh.

APP_DIR=/opt/home-server

# Clone the repository into APP_DIR, or do nothing if it is already there.
install_repo() {
  local url=$1
  if [[ -d $APP_DIR/.git ]]; then
    log "Repository is already in $APP_DIR"
    return
  fi

  if ! command -v git >/dev/null; then
    sudo apt-get -o DPkg::Lock::Timeout=120 update
    sudo env DEBIAN_FRONTEND=noninteractive apt-get -o DPkg::Lock::Timeout=120 install -y git
  fi
  log "Cloning $url into $APP_DIR"
  sudo install -d -o "$(id -un)" -g "$(id -gn)" "$APP_DIR"
  git clone -q "$url" "$APP_DIR"
}

# Check out a branch, tag or commit. Without arguments, use the latest stacks
# release.
checkout_release() {
  local ref=${1:-}
  git -C "$APP_DIR" fetch -q --prune --tags --force origin

  if [[ -z $ref ]]; then
    ref=$(git -C "$APP_DIR" tag --list 'stacks-v*' --sort=-version:refname | head -n 1)
    [[ -n $ref ]] || die "there is no stacks release yet. Pass a branch or tag instead"
  elif git -C "$APP_DIR" rev-parse -q --verify "refs/remotes/origin/$ref" >/dev/null; then
    ref=origin/$ref
  fi

  git -C "$APP_DIR" rev-parse -q --verify "$ref^{commit}" >/dev/null || die "unknown branch, tag or commit: $ref"
  git -C "$APP_DIR" checkout -q --detach "$ref"
  log "Using $ref ($(git -C "$APP_DIR" rev-parse --short HEAD))"
}
