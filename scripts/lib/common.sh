# shellcheck shell=bash
# Shared helpers, meant to be sourced. Compatible with Bash 3.2 (macOS).

log() { printf '==> %s\n' "$*" >&2; }
die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

# Load KEY=VALUE pairs from a file without executing its content.
load_env() {
  local file=$1 line key value
  [[ -f $file ]] || die "$file not found. Create it with: cp .env.example .env && chmod 600 .env"

  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    [[ $line =~ ^([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]] || continue
    key=${BASH_REMATCH[1]}
    value=${BASH_REMATCH[2]}
    if [[ $value =~ ^\"([^\"]*)\" || $value =~ ^\'([^\']*)\' ]]; then
      value=${BASH_REMATCH[1]}
    else
      value=${value%%[[:space:]]#*}
      value=${value%"${value##*[![:space:]]}"}
    fi
    export "$key=$value"
  done <"$file"
}

require_var() {
  local name
  for name in "$@"; do
    [[ -n ${!name:-} ]] || die "$name is not set in .env"
  done
}
