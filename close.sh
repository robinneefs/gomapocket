#!/bin/bash

# omarchy:summary=Close a window that is in the pocket, without taking it out first
# omarchy:args=<window-address>
#
# Asks the window to close, as its own close button would, so an app with
# unsaved work can still ask about it, and then stays in the pocket.
# Anything that is not in the pocket is left alone.

set -o pipefail

ADDRESS=${1:-}
[[ $ADDRESS =~ ^0x[0-9a-fA-F]+$ ]] || exit 1

WORKSPACE=$(hyprctl clients -j | jq -r --arg address "$ADDRESS" 'first(.[] | select(.address == $address) | .workspace.name) // empty')
[[ $WORKSPACE == "special:minimized" ]] || exit 1

hyprctl dispatch "hl.dsp.window.close({ window = \"address:$ADDRESS\" })" >/dev/null
