#!/bin/bash
# make.sh [OUT.png] [theme] — draws the pocket's list with made-up windows, from
# the real row code. Needs a running Omarchy session; a small floating window shows
# for a moment, and only the list itself is saved, never the screen.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
out=${1:-$here/pocket.png}; theme=${2:-catppuccin}
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p "$work/config" "$work/raw" "$work/home/.local/state/omarchy/current"
for item in /usr/share/omarchy/shell/*; do [[ $(basename "$item") == shell.qml ]] || ln -s "$item" "$work/config/$(basename "$item")"; done
ln -s "$root/WindowRow.qml" "$root/Equalizer.qml" "$root/Preview.qml" "$work/config/"
ln -sfn "/usr/share/omarchy/themes/$theme" "$work/home/.local/state/omarchy/current/theme"
sed -e "s|@OUT@|$work/raw|" -e "s|@ICONS@|$here/icons|" "$here/shell.qml.in" > "$work/config/shell.qml"
command="export HOME=${work@Q}/home OMARCHY_PATH=/usr/share/omarchy QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE=; exec timeout 40 quickshell -p ${work@Q}/config --no-color >${work@Q}/log 2>&1"
hyprctl dispatch "hl.dsp.exec_cmd($(jq -Rn --arg c "bash -c ${command@Q}" '$c'), { float = true, no_initial_focus = true })" >/dev/null
for _ in $(seq 80); do grep -qE "DONE|ERR |rror" "$work/log" 2>/dev/null && break; sleep 0.5; done
sleep 0.5
grep -q DONE "$work/log" || { echo "--- log:" >&2; cat "$work/log" >&2; exit 1; }
cp "$work/raw/pocket.png" "$out"; echo "Wrote $out"
