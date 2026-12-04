#!/bin/sh
# Keep /etc/machine-id the same across workspace restarts and image rebuilds.
#
# The ID in the image is baked in at build time, so it changes whenever the
# image is rebuilt and is shared by every workspace on the same image. Rex keys
# its saved sessions by /etc/machine-id: a workspace whose ID changed looks like
# a new machine and comes back with no sessions.
#
# The ID is, in order:
#   1. the Coder workspace ID, a UUID, with its dashes removed. It comes from
#      $CODER_WORKSPACE_ID if the template sets it, else from the pod's host
#      name, which the template makes `coder-<workspace id>-<pod suffix>`.
#   2. outside Coder (VS Code, CI), an ID generated once and kept in the home
#      directory, so it lasts as long as the home directory does.
#
# Run as the workspace user, before `rex server start`; only the write to /etc
# uses sudo. `pin-machine-id --print` prints the ID and changes nothing in /etc.
set -eu

uuid='[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}'

# workspace_id prints the Coder workspace ID as 32 hex digits, or nothing.
workspace_id() {
  id=$(printf '%s\n' "${CODER_WORKSPACE_ID:-}" | tr 'A-F' 'a-f' | grep -Ex "$uuid" || true)
  if [ -z "$id" ]; then
    host=$(hostname 2>/dev/null || cat /etc/hostname 2>/dev/null || true)
    id=$(printf '%s\n' "$host" | sed -n -E "s/^coder-($uuid)(-.*)?\$/\\1/p")
  fi
  printf '%s' "$id" | tr -d '-'
}

# saved_id prints the ID kept in the home directory, generating it if needed.
saved_id() {
  saved="${HOME}/.config/devcontainer/machine-id"
  if ! grep -Eqx '[0-9a-f]{32}' "$saved" 2>/dev/null; then
    mkdir -p "$(dirname "$saved")"
    tr -d '-' < /proc/sys/kernel/random/uuid > "$saved"
  fi
  cat "$saved"
}

want=$(workspace_id)
[ -n "$want" ] || want=$(saved_id)

if [ "${1:-}" = "--print" ]; then
  printf '%s\n' "$want"
  exit 0
fi

if [ "$(cat /etc/machine-id 2>/dev/null || true)" != "$want" ]; then
  tmp=$(mktemp)
  printf '%s\n' "$want" > "$tmp"
  sudo install -m 0444 -o root -g root "$tmp" /etc/machine-id
  rm -f "$tmp"
fi
