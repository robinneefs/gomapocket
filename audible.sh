#!/bin/bash

# omarchy:summary=Print the process ids that are playing sound, with their parents
#
# A browser plays its sound from a helper process, not from the one that owns
# the window, so each stream's parents are listed too: a window is playing
# sound when its process is any of these.

set -o pipefail

streams=$(pactl -f json list sink-inputs 2>/dev/null \
  | jq -r '.[] | select(.corked == false and .mute == false) | .properties["application.process.id"] // empty') || exit 0

for pid in $streams; do
  while [[ $pid =~ ^[0-9]+$ && $pid -gt 1 ]]; do
    echo "$pid"
    pid=$(awk '/^PPid:/ { print $2 }' "/proc/$pid/status" 2>/dev/null)
  done
done | sort -un | paste -sd' '
