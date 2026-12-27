# shellcheck shell=bash
# Key-based SSH access to the server, meant to be sourced after common.sh.

# Make sure the server accepts a key, or do nothing if it already does.
# Otherwise offer to create SSH_KEY and register it on the server.
ensure_ssh_key() {
  local answer
  local hint="If you just retried several times, wait a minute: the server may be refusing new connections"
  load_connection
  if can_login_with_key; then
    log "SSH key access already works"
    return
  fi

  if [[ ! -f $SSH_KEY ]]; then
    [[ -t 0 ]] || die "no SSH key works for $SERVER. Run this in a terminal to create one"
    read -r -p "No SSH key works for $SERVER. Create $SSH_KEY? [Y/n] " answer
    if [[ $answer == [nN]* ]]; then
      log "Continuing without a key: SSH may ask for the password each time"
      return
    fi
    (umask 077 && mkdir -p "$HOME/.ssh")
    log "Choose a passphrase to protect the key, or leave it empty"
    ssh-keygen -t ed25519 -f "$SSH_KEY" -C home-server
    load_connection
  fi

  log "Registering the key on $SERVER: enter the password of the server user"
  # Public key login is off here, so ssh does not ask to unlock unrelated keys.
  ssh-copy-id -i "$SSH_KEY.pub" -p "${SERVER_SSH_PORT:-22}" -o ConnectTimeout=10 \
    -o PubkeyAuthentication=no "$SERVER" || die "could not register the key on $SERVER. $hint"
  can_login_with_key || die "the key was registered, but the login with it failed. $hint"
  log "SSH key access works"
}

can_login_with_key() {
  if [[ -f $SSH_KEY ]]; then
    # May ask for the passphrase, but never for the server password.
    ssh "${SSH_ARGS[@]}" -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no -- "$SERVER" true
  else
    ssh "${SSH_ARGS[@]}" -o BatchMode=yes -- "$SERVER" true 2>/dev/null
  fi
}
