#!/bin/bash

# omarchy:summary=Pocket the active window from any workspace layout
#
# Omarchy's packaged minimizer only acts on floating workspaces, because the
# stock dock is the only way back. This wrapper works on tiled workspaces too:
# the GomaPocket bar widget is the way back from those.

set -o pipefail

if [[ -n ${1:-} ]]; then
  ADDRESS=$1
  WORKSPACE=$(hyprctl clients -j | jq -r --arg address "$ADDRESS" 'first(.[] | select(.address == $address) | .workspace.id) // empty')
else
  read -r ADDRESS WORKSPACE < <(hyprctl activewindow -j | jq -r '"\(.address // "") \(.workspace.id // "")"')
fi

[[ $ADDRESS =~ ^0x[0-9a-fA-F]+$ && $WORKSPACE =~ ^[0-9]+$ ]] || exit 1

# Already parked, or on a special workspace: nothing to do.
CURRENT=$(hyprctl clients -j | jq -r --arg address "$ADDRESS" 'first(.[] | select(.address == $address) | .workspace.name) // empty')
[[ $CURRENT == special:* ]] && exit 1

remember_minimized_from() {
  local address=$1 workspace=$2 clients tag
  if clients=$(hyprctl clients -j); then
    while read -r tag; do
      [[ $tag =~ ^omarchy-minimized-from-[0-9]+ && $tag != "omarchy-minimized-from-$workspace" ]] || continue
      hyprctl dispatch "hl.dsp.window.tag({ tag = \"-$tag\", window = \"address:$address\" })" >/dev/null
    done < <(jq -r --arg address "$address" '.[] | select(.address == $address) | (.tags // [])[]' <<<"$clients")
  fi
  hyprctl dispatch "hl.dsp.window.tag({ tag = \"+omarchy-minimized-from-$workspace\", window = \"address:$address\" })" >/dev/null
}

remember_minimized_from "$ADDRESS" "$WORKSPACE"
hyprctl dispatch "hl.dsp.window.move({ workspace = \"special:minimized\", follow = false, window = \"address:$ADDRESS\" })" >/dev/null

# Focus would otherwise stay with the parked window, and the next window
# opened would join it on the hidden workspace.
hyprctl dispatch "hl.dsp.focus({ workspace = \"$WORKSPACE\" })" >/dev/null
