#!/bin/bash

# omarchy:summary=Bring the window pocketed last to the focused workspace

set -o pipefail

# The most recently used window in the pocket is the one that went in last.
ADDRESS=$(hyprctl clients -j | jq -r '[.[] | select(.workspace.name == "special:minimized")] | min_by(.focusHistoryID) | .address // empty')
[[ -n $ADDRESS ]] || exit 0

exec bash "$(dirname "$(readlink -f "$0")")/restore.sh" "$ADDRESS" here
