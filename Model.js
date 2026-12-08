// Pure helpers for the GomaPocket widget. No shell access, no network,
// and every string that reaches QML is length-bounded before display.

var MINIMIZED_WORKSPACE = "special:minimized"
var ORIGIN_TAG = /^omarchy-minimized-from-([0-9]+)\*?$/
var ADDRESS = /^0x[0-9a-fA-F]+$/

function clampText(value, limit) {
  var text = String(value === undefined || value === null ? "" : value)
  return text.length > limit ? text.slice(0, limit) + "…" : text
}

function isAddress(value) {
  return ADDRESS.test(String(value || ""))
}

// Quickshell's Hyprland toplevel address may arrive without the "0x" prefix
// (the built-in dock normalizes it the same way). Hyprland's raw IPC object
// keeps the prefix, so prefer that when it is available.
function normalizeAddress(value) {
  var text = String(value === undefined || value === null ? "" : value).trim()
  if (text === "") return ""
  return text.indexOf("0x") === 0 ? text : "0x" + text
}

// The stock minimize script tags a window with the workspace it left, so a
// restored window can go back there even from a tiled layout.
function originWorkspace(tags) {
  var list = tags || []
  for (var i = 0; i < list.length; i++) {
    var match = ORIGIN_TAG.exec(String(list[i]))
    if (match) return match[1]
  }
  return ""
}

function parkedWindows(toplevels) {
  var result = []
  var list = toplevels || []
  for (var i = 0; i < list.length; i++) {
    var item = list[i]
    var workspace = item ? item.workspace : null
    if (!workspace || String(workspace.name) !== MINIMIZED_WORKSPACE) continue

    var ipc = item.lastIpcObject || {}
    var wayland = item.wayland || {}
    var address = normalizeAddress(ipc.address || item.address)
    if (!isAddress(address)) continue

    var appId = String(wayland.appId || ipc.class || "")
    result.push({
      address: address,
      title: clampText(ipc.title || wayland.title || ipc.class || appId || "", 120),
      appClass: clampText(ipc.class || appId || "", 60),
      appId: clampText(appId, 60),
      origin: originWorkspace(ipc.tags),
      recency: typeof ipc.focusHistoryID === "number" ? ipc.focusHistoryID : Number.MAX_SAFE_INTEGER
    })
  }
  // The most recently used window was pocketed last.
  return result.sort(function(a, b) { return a.recency - b.recency })
}

if (typeof module !== "undefined") {
  module.exports = {
    clampText: clampText,
    isAddress: isAddress,
    normalizeAddress: normalizeAddress,
    originWorkspace: originWorkspace,
    parkedWindows: parkedWindows
  }
}
