#!/bin/sh
# Keep /etc/machine-id the same across workspace restarts and image rebuilds.
#
# The ID in the image is baked in at build time, so it changes whenever the
# image is rebuilt and is shared by every workspace on the same image. Rex keys
# its saved sessions by /etc/machine-id: a workspace whose ID changed looks like
# a new machine and comes back with no sessions.
#
# The ID is kept in the home directory, which Coder persists. The first start
# of a workspace generates one, and every later start puts it back. Run as the
# workspace user, before `rex server start`; only the write to /etc uses sudo.
set -eu

saved="${HOME}/.config/devcontainer/machine-id"

if ! grep -Eqx '[0-9a-f]{32}' "$saved" 2>/dev/null; then
  mkdir -p "$(dirname "$saved")"
  tr -d '-' < /proc/sys/kernel/random/uuid > "$saved"
fi

if [ "$(cat /etc/machine-id 2>/dev/null || true)" != "$(cat "$saved")" ]; then
  sudo install -m 0444 -o root -g root "$saved" /etc/machine-id
fi
