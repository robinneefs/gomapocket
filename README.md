<picture>
  <source media="(prefers-color-scheme: light)" srcset="icon-on-light.svg">
  <img src="icon-symbolic.svg" width="72" alt="">
</picture>

# GomaPocket

**Pocket a window, take it out wherever you are.** A bar widget for
[Omarchy](https://omarchy.org) that gets windows out of the way without losing
them, on tiled and floating workspaces alike.

![The GomaPocket list, with three windows in it](preview.png)

## Install

```bash
omarchy plugin add https://github.com/robinneefs/gomapocket --enable
```

Then click the pocket in the bar and press **Set up shortcuts**.

## Use

| Do | With |
| --- | --- |
| Pocket the active window | `Super + M` |
| Bring back the last one, to where you are | `Super + Alt + M` |
| See what's in the pocket | Click the bar icon |
| See what a window looks like | Rest the pointer on it, or arrow to it |
| Take one out, here | Click it, `Enter`, or `1`–`9` |
| Send one back to the workspace it came from | Right-click, `Shift`+click or `Shift`+`Enter` |
| Close a pocketed window, without taking it out | The ✕ on its row |
| Close the list | `Esc` |

The icon is an empty pocket, or a pocket with a window sticking out and a count.
The newest window is listed first.

**Preview:** the window under the cursor is drawn below the list, copied from the
compositor once a second while the list is open, so a window you can't see still
shows what it is doing. Nothing is copied when the list is closed.

**Sound:** a window whose app is playing sound shows a small level meter on its
icon and says so, and the bar icon shows still bars beside the count. Sound
belongs to an app, not a window, so every pocketed window of the same app (a
browser's, say) shows it. It needs `pactl` (PipeWire's PulseAudio support, which
Omarchy has), and it looks only while the pocket holds something.

## Shortcuts

**Set up shortcuts** adds a marked block to `~/.config/hypr/bindings.lua`. It
replaces Omarchy's `Super + M` (minimize to the dock) and whatever you have on
`Super + Alt + M`. The same from a terminal:

```bash
~/.config/omarchy/plugins/ggenie.gomapocket/keys.sh on    # or: off
```

To use other keys, add these to `bindings.lua` yourself instead:

```lua
local pocket = os.getenv("HOME") .. "/.config/omarchy/plugins/ggenie.gomapocket/"
o.rebind("SUPER + M", "Pocket window", pocket .. "minimize.sh")
o.rebind("SUPER + ALT + M", "Take from pocket", pocket .. "take.sh")
```

## How it works

To tell which windows are playing sound, it asks PipeWire which apps have a stream
that is running and not muted, and matches them to windows by process. A
browser plays from a helper process, so that process's parents count too.


A pocketed window moves to Hyprland's hidden `special:minimized` workspace,
tagged with the workspace it left, the same way Omarchy's dock does it. Nothing
runs in the background, and nothing uses the network.

## Remove

```bash
~/.config/omarchy/plugins/ggenie.gomapocket/keys.sh off
omarchy plugin remove ggenie.gomapocket
```

Take your windows out first: without the widget, they stay hidden.

## Known limits

Tried on one desktop with three monitors. English only for now.
