#!/bin/bash

# omarchy:summary=Take one window out of the pocket, here or where it came from
# omarchy:args=<window-address> [here|origin] [workspace-id]

set -o pipefail

ADDRESS=${1:-}
MODE=${2:-here}
HERE=${3:-}
[[ $ADDRESS =~ ^0x[0-9a-fA-F]+$ ]] || exit 1

CLIENT=$(hyprctl clients -j | jq -r --arg address "$ADDRESS" 'first(.[] | select(.address == $address)) // empty')
[[ -n $CLIENT ]] || exit 1
[[ $(jq -r '.workspace.name // empty' <<<"$CLIENT") == "special:minimized" ]] || exit 1

TARGET=""
if [[ $MODE == origin ]]; then
  TARGET=$(jq -r '[.tags[]? | select(test("^omarchy-minimized-from-[0-9]+"))] | first // empty' <<<"$CLIENT" \
    | sed -E 's/\*$//; s/^omarchy-minimized-from-//')
else
  TARGET=$HERE
fi
# No origin tag, or no workspace passed in: use the focused one.
if [[ ! $TARGET =~ ^[0-9]+$ ]]; then
  TARGET=$(hyprctl activeworkspace -j | jq -r '.id // empty')
fi
[[ $TARGET =~ ^[0-9]+$ ]] || exit 1

window="address:$ADDRESS"

# A restored window is simply there again, without animating in.
hyprctl dispatch "hl.dsp.window.set_prop({ prop = \"no_anim\", value = \"1\", window = \"$window\" })" >/dev/null
hyprctl dispatch "hl.dsp.window.move({ workspace = \"$TARGET\", follow = false, window = \"$window\" })" >/dev/null
sleep 0.4
hyprctl dispatch "hl.dsp.window.set_prop({ prop = \"no_anim\", value = \"unset\", window = \"$window\" })" >/dev/null
hyprctl dispatch "hl.dsp.focus({ window = \"$window\" })" >/dev/null
hyprctl dispatch "hl.dsp.window.alter_zorder({ mode = \"top\", window = \"$window\" })" >/dev/null
