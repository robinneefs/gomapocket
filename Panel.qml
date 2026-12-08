import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Popup hosted by the bar widget. Built on KeyboardPanel so it grows out of
// its bar icon, follows the shell's language/motion, and swaps with other
// bar popups the same way the built-in panels do.
Panel {
  id: root
  moduleName: "ggenie.gomapocket"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var windows: Model.parkedWindows(Hyprland.toplevels.values)
  readonly property var appLibrary: bar && bar.shell ? bar.shell.appLibrary : null
  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.55)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property int iconSize: Style.spacing.controlHeight

  property int cursorIndex: 0

  // Installing a plugin adds no shortcuts, so offer them until they are set up.
  property bool keysMissing: false
  readonly property string keysScript: String(Qt.resolvedUrl("keys.sh")).replace(/^file:\/\//, "")

  Process {
    id: keysProcess
    stdout: StdioCollector { onStreamFinished: root.keysMissing = String(text).trim() === "off" }
  }

  function checkKeys() {
    keysProcess.exec(["bash", root.keysScript, "status"])
  }

  function addKeys() {
    keysProcess.exec(["bash", "-c", 'bash "$1" on >/dev/null; bash "$1" status', "_", root.keysScript])
  }

  function open() {
    root.checkKeys()
    Hyprland.refreshToplevels()
    cursorIndex = 0
    root.controller.show()
  }

  function switchPanel(direction) {
    if (bar && typeof bar.switchPanelFrom === "function")
      return bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }

  function moveCursor(delta) {
    if (windows.length === 0) return
    cursorIndex = (cursorIndex + delta + windows.length) % windows.length
  }

  function activateIndex(index, toOrigin) {
    if (index < 0 || index >= windows.length) return
    var window = windows[index]
    if (hostWidget && typeof hostWidget.restore === "function") hostWidget.restore(window.address, toOrigin === true, hostWidget.visibleWorkspaceId())
    root.close()
  }

  function activate(toOrigin) { activateIndex(cursorIndex, toOrigin) }

  // Same resolution order as Omarchy's dock: find the desktop entry claimed
  // by the window's app id, then resolve its icon through the themed lookup.
  // The scoped shell given to third-party bar widgets has no appLibrary, so
  // the themed lookup is done here; a future facaded appLibrary is used when
  // present.
  function iconSource(icon) {
    var value = String(icon || "")
    if (value === "") return Quickshell.iconPath("application-x-executable", true)
    if (value.indexOf("file://") === 0 || value.indexOf("image://") === 0) return value
    if (value.charAt(0) === "/") return Util.fileUrl(value)
    if (root.appLibrary) return root.appLibrary.iconSource(value)
    var themed = Quickshell.iconPath(value, true)
    return themed !== "" ? themed : Quickshell.iconPath("application-x-executable", true)
  }

  // A couple of Omarchy apps report an internal app id that differs from
  // their desktop entry id, so try the known alias before the generic case.
  readonly property var appIdAliases: ({ "org.omarchy.agent": "ai.opencode" })

  function entryFor(window) {
    var appId = String((window && window.appId) || (window && window.appClass) || "")
    var candidates = []
    if (appId !== "") {
      candidates.push(appId)
      if (root.appIdAliases[appId]) candidates.push(root.appIdAliases[appId])
    }
    for (var i = 0; i < candidates.length; i++) {
      var entry = null
      try { entry = DesktopEntries.heuristicLookup(candidates[i]) } catch (error) { entry = null }
      if (entry) return entry
    }

    // Some windows carry only a custom class. As a last resort, match a
    // desktop entry name found in the window title. Prefer the longest match
    // so "OpenCode" wins over a generic "New Window" entry.
    var title = String((window && window.title) || "").toLowerCase()
    if (title !== "") {
      var values = DesktopEntries.applications.values || []
      var best = null
      for (var j = 0; j < values.length; j++) {
        var name = String(values[j].name || "").toLowerCase()
        if (name.length < 4 || title.indexOf(name) < 0) continue
        if (!best || name.length > best.length) best = { entry: values[j], length: name.length }
      }
      if (best) return best.entry
    }
    return null
  }

  function appNameFor(window) {
    var entry = root.entryFor(window)
    var fallback = String((window && window.appClass) || (window && window.title) || "")
    return Model.clampText((entry && entry.name) || fallback, 80)
  }

  // Windows-style "Document — App" titles, but only when the window title has
  // something useful to add. Shell prompts reduce to their cwd leaf, an app
  // name suffix is removed so it is not repeated, and app-branded titles that
  // carry no document stay as just the app name.
  function documentTitle(window, appName) {
    var text = String((window && window.title) || "").trim()
    if (text === "") return ""

    text = text.replace(/^[\s✳✱●•▪◈]+/, "").trim()
    if (text === "") return ""

    var lower = text.toLowerCase()
    var app = String(appName || "").toLowerCase()
    if (app !== "" && lower === app) return ""

    if (app !== "" && lower.indexOf(app) === 0) {
      var afterApp = text.slice(app.length).trim()
      if (afterApp === "") return ""
      if (/^[-—–:|]\s*/.test(afterApp))
        return afterApp.replace(/^[-—–:|]\s*/, "").trim()
      return ""
    }

    if (app !== "") {
      var separators = [" - ", " — ", " – ", " | "]
      for (var i = 0; i < separators.length; i++) {
        var suffix = separators[i] + app
        if (lower.slice(-suffix.length) === suffix) {
          text = text.slice(0, -suffix.length).trim()
          lower = text.toLowerCase()
          break
        }
      }
    }

    var prompt = /^[^@\s]+@[^:\s]+:\s*(.*)$/.exec(text)
    if (prompt) {
      var path = prompt[1].trim()
      if (path === "" || path === "~" || path === "." || path === "..") return ""
      var parts = path.split("/")
      var leaf = parts[parts.length - 1].trim()
      var user = String(Quickshell.env("USER") || "")
      if (leaf === "" || leaf === "~" || leaf === "." || leaf === ".."
          || (user !== "" && leaf === user)) return ""
      return leaf
    }

    return text === app ? "" : text
  }

  function displayName(window) {
    var app = root.appNameFor(window)
    var doc = root.documentTitle(window, app)
    if (doc === "" || doc.toLowerCase() === app.toLowerCase()) return app
    return Model.clampText(doc + " — " + app, 120)
  }

  function iconFor(window) {
    var appId = String((window && window.appId) || (window && window.appClass) || "")
    var entry = root.entryFor(window)
    return root.iconSource((entry && entry.icon) || appId)
  }

  onWindowsChanged: cursorIndex = Math.max(0, Math.min(cursorIndex, windows.length - 1))

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: false
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(380))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(460))

    content: PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      implicitHeight: mainColumn.implicitHeight + Style.space(8)

      onMoveRequested: function(dx, dy) { root.moveCursor(dy !== 0 ? dy : dx) }
      onActivateRequested: function(modifiers) { root.activate((modifiers & Qt.ShiftModifier) !== 0) }
      onCloseRequested: root.close()
      onTextKey: function(key) { if (/^[1-9]$/.test(key)) root.activateIndex(Number(key) - 1) }
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: mainColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(8)

        Text {
          width: parent.width
          textFormat: Text.PlainText
          text: strings.t("panel.title")
          color: root.foreground
          font.family: root.fontFamily
          font.pixelSize: Style.font.body
          font.bold: true
        }

        Text {
          visible: root.windows.length === 0
          width: parent.width
          textFormat: Text.PlainText
          text: strings.t("panel.empty")
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          wrapMode: Text.WordWrap
        }

        Text {
          visible: root.windows.length > 0
          width: parent.width
          textFormat: Text.PlainText
          text: strings.t("panel.hint")
          color: root.dim
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
        }

        Flickable {
          id: listFlick
          visible: root.windows.length > 0
          width: parent.width
          height: Math.min(rows.implicitHeight, Style.space(320))
          contentWidth: width
          contentHeight: rows.implicitHeight
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          flickableDirection: Flickable.VerticalFlick
          interactive: contentHeight > height
          ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

          Column {
            id: rows
            width: listFlick.width
            spacing: Style.space(4)

            Repeater {
              model: root.windows

              delegate: CursorSurface {
                required property var modelData
                required property int index

                width: rows.width
                implicitHeight: Math.max(root.iconSize, titleText.implicitHeight + subText.implicitHeight + Style.spacing.xs)
                  + Style.spacing.md
                hasCursor: root.cursorIndex === index
                foreground: root.foreground

                Image {
                  id: appIcon
                  anchors.left: parent.left
                  anchors.leftMargin: Style.spacing.md
                  anchors.verticalCenter: parent.verticalCenter
                  width: root.iconSize
                  height: root.iconSize
                  sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
                  source: root.iconFor(modelData)
                  fillMode: Image.PreserveAspectFit
                  asynchronous: true
                  smooth: true
                  mipmap: true
                }

                Text {
                  id: titleText
                  anchors.left: parent.left
                  anchors.leftMargin: Style.spacing.md + root.iconSize + Style.spacing.md
                  anchors.right: parent.right
                  anchors.rightMargin: Style.spacing.md * 2 + numberText.implicitWidth
                  anchors.top: parent.top
                  anchors.topMargin: Style.spacing.sm
                  textFormat: Text.PlainText
                  text: root.displayName(modelData)
                  color: root.foreground
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.body
                  elide: Text.ElideRight
                }

                Text {
                  id: subText
                  anchors.left: parent.left
                  anchors.leftMargin: Style.spacing.md + root.iconSize + Style.spacing.md
                  anchors.right: parent.right
                  anchors.rightMargin: Style.spacing.md * 2 + numberText.implicitWidth
                  anchors.bottom: parent.bottom
                  anchors.bottomMargin: Style.spacing.sm
                  textFormat: Text.PlainText
                  text: modelData.origin !== ""
                    ? strings.t("panel.from").arg(modelData.origin)
                    : modelData.appClass
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  elide: Text.ElideRight
                }

                Text {
                  id: numberText
                  visible: index < 9
                  anchors.right: parent.right
                  anchors.rightMargin: Style.spacing.md
                  anchors.verticalCenter: parent.verticalCenter
                  textFormat: Text.PlainText
                  text: String(index + 1)
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.body
                }

                MouseArea {
                  anchors.fill: parent
                  hoverEnabled: true
                  cursorShape: Qt.PointingHandCursor
                  acceptedButtons: Qt.LeftButton | Qt.RightButton
                  onEntered: root.cursorIndex = index
                  onClicked: function(mouse) {
                    root.activateIndex(index,
                      mouse.button === Qt.RightButton || (mouse.modifiers & Qt.ShiftModifier) !== 0)
                  }
                }
              }
            }
          }
        }

        Button {
          visible: root.keysMissing
          width: parent.width
          text: strings.t("panel.addKeys")
          foreground: root.foreground
          fontFamily: root.fontFamily
          onClicked: root.addKeys()
        }
      }
    }
  }
}
