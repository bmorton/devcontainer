#!/bin/sh
# Start this workspace's Rex server; run by postStartCommand after
# pin-machine-id. A server that is already running is left as it is.
#
# Rex's built-in Tailscale node is how devices that cannot use `coder ssh`,
# such as the Rex iPhone app, reach the server. It is opt-in per workspace:
# put the tailnet device name for this workspace in
#
#   ~/.config/devcontainer/rex-tailscale-hostname      (for example: rex-ee)
#
# and the server starts with --tailscale under that name. `rex server tailscale
# on` only lasts until the server stops, so without this a restarted workspace
# drops off the tailnet. The server keeps its Tailscale login in its state
# directory, so signing in is needed only the first time.
#
# Without the file (CI, VS Code, a workspace that has not opted in) the server
# starts without Tailscale.
set -eu

name_file="${HOME}/.config/devcontainer/rex-tailscale-hostname"
name=$(grep -E -x -m1 '[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?' "$name_file" 2>/dev/null || true)

if [ -n "$name" ]; then
  exec rex server start --tailscale --tailscale-hostname "$name"
fi
exec rex server start
