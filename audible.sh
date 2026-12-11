#!/bin/bash

# omarchy:summary=Print the process ids that are playing sound, with their parents
#
# A browser plays its sound from a helper process, not from the one that owns
# the window, so each stream's parents are listed too: a window is playing
# sound when its process is any of these. Apps that talk to PipeWire directly
# don't say which process they are on the stream, only on their client.

set -o pipefail

# Test hook: AUDIBLE_STREAMS and AUDIBLE_CLIENTS are JSON, in place of pactl.
streams=$(jq -r --slurpfile clients <(if [[ -n ${AUDIBLE_CLIENTS:-} ]]; then echo "$AUDIBLE_CLIENTS"; else pactl -f json list clients 2>/dev/null; fi) '
  ($clients[0] // [] | map({ key: (.index | tostring), value: .properties }) | from_entries) as $by
  | .[] | select(.corked == false and .mute == false)
  | .properties["application.process.id"]
    // ($by[(.client // "" | tostring)] | .["application.process.id"] // .["pipewire.sec.pid"])
    // empty' \
  <(if [[ -n ${AUDIBLE_STREAMS:-} ]]; then echo "$AUDIBLE_STREAMS"; else pactl -f json list sink-inputs 2>/dev/null; fi)) || exit 0

for pid in $streams; do
  while [[ $pid =~ ^[0-9]+$ && $pid -gt 1 ]]; do
    echo "$pid"
    pid=$(awk '/^PPid:/ { print $2 }' "/proc/$pid/status" 2>/dev/null)
  done
done | sort -un | paste -sd' '
