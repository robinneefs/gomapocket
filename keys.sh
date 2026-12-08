#!/bin/bash

# omarchy:summary=Add or remove GomaPocket's two shortcuts in Hyprland
# omarchy:args=<on|off|status>

set -euo pipefail

FILE="${XDG_CONFIG_HOME:-$HOME/.config}/hypr/bindings.lua"
START="-- >>> gomapocket"
END="-- <<< gomapocket"

# Set up by this script, or by hand with the plugin's scripts.
is_set() { [[ -f $FILE ]] && grep -q 'ggenie\.gomapocket' "$FILE"; }

case ${1:-status} in
  status) is_set && echo on || echo off ;;
  on)
    if is_set; then echo "The shortcuts are already set up in $FILE."; exit 0; fi
    [[ -f $FILE ]] || { echo "$FILE not found." >&2; exit 1; }
    # The file check keeps Super+M's usual action if the plugin is removed.
    cat >>"$FILE" <<LUA

$START (remove with: keys.sh off)
do
  local dir = os.getenv("HOME") .. "/.config/omarchy/plugins/ggenie.gomapocket/"
  local installed = io.open(dir .. "minimize.sh")
  if installed then
    installed:close()
    o.rebind("SUPER + M", "Pocket window", dir .. "minimize.sh")
    o.rebind("SUPER + ALT + M", "Take from pocket", dir .. "take.sh")
  end
end
$END
LUA
    hyprctl reload >/dev/null 2>&1 || true
    echo "Added Super+M and Super+Alt+M to $FILE." ;;
  off)
    if ! grep -q "^$START" "$FILE" 2>/dev/null || ! grep -q "^$END" "$FILE"; then
      echo "No block added by this script in $FILE."; exit 0
    fi
    sed -i "/^$START/,/^$END/d" "$FILE"
    hyprctl reload >/dev/null 2>&1 || true
    echo "Removed GomaPocket's shortcuts from $FILE." ;;
  *) echo "Usage: keys.sh <on|off|status>" >&2; exit 2 ;;
esac
