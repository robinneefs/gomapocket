import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// A small bar icon with a count of windows parked on special:minimized.
// Click it for a popup that brings any of them to the workspace you are on,
// or sends one back to the workspace it left. Tiling is untouched: a window only leaves its layout on SUPER+M.
BarWidget {
  id: root
  moduleName: "ggenie.gomapocket"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property var windows: Model.parkedWindows(Hyprland.toplevels.values)
  readonly property int count: windows.length
  readonly property string statusText: count === 0
    ? strings.t("bar.empty")
    : strings.tn("bar.count", count).arg(Commons.I18n.formatNumber(count))
      + (anyAudible ? " · " + strings.t("bar.playing") : "")

  // Which processes are playing sound. Looked up when something changes, and
  // only while the pocket is not empty; an empty pocket watches for nothing.
  property var audible: ({})
  readonly property bool anyAudible: root.windows.some(function(window) { return Model.isAudible(window, root.audible) })
  readonly property string audibleScript: String(Qt.resolvedUrl("audible.sh")).replace(/^file:\/\//, "")

  function listen() { if (count > 0 && !reader.running) reader.running = true }

  Process {
    id: reader
    command: ["bash", root.audibleScript]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.audible = Model.audiblePids(text)
    }
  }
  // PipeWire says when a stream starts, stops or pauses.
  Process {
    id: events
    running: root.count > 0
    command: ["pactl", "subscribe"]
    stdout: SplitParser {
      onRead: function(line) { if (line.indexOf("sink-input") >= 0) settle.restart() }
    }
  }
  Timer { id: settle; interval: 300; onTriggered: root.listen() }
  onCountChanged: { if (count > 0) listen(); else audible = ({}) }
  Component.onCompleted: listen()

  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false
  // No openPanelIndicatorItem: the bar would map its position once and keep it
  // when the icon changes width. Without one it centres on the widget.
  readonly property real openPanelIndicatorWidth: content.width
  readonly property real openPanelIndicatorHeight: button.height

  function open() { if (panelLoader.item) panelLoader.item.open() }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function togglePanel() { if (panelLoader.item) panelLoader.item.toggle() }
  function closeForPopoutSwitch() { if (panelLoader.item) panelLoader.item.closeForPopoutSwitch() }

  // The address comes from Hyprland, but is re-checked before it reaches a
  // subprocess. argv (not a shell string) keeps it inert either way.
  // By default the window comes to the workspace shown on this bar's monitor;
  // toOrigin sends it back to the one it was parked from.
  function restore(address, toOrigin, workspaceId) {
    var windowAddress = Model.normalizeAddress(address)
    if (!Model.isAddress(windowAddress)) return
    var dir = String(Qt.resolvedUrl("restore.sh"))
      .replace(/^file:\/\//, "")
      .replace(/\/restore\.sh$/, "")
    Quickshell.execDetached(["bash", dir + "/restore.sh", windowAddress,
      toOrigin ? "origin" : "here", String(workspaceId || "")])
    if (panelLoader.item) panelLoader.item.close()
  }

  // Asks a pocketed window to close; close.sh leaves anything outside the
  // pocket alone, so a stale address can't close the wrong window.
  function closeWindow(address) {
    var windowAddress = Model.normalizeAddress(address)
    if (!Model.isAddress(windowAddress)) return
    var dir = String(Qt.resolvedUrl("close.sh"))
      .replace(/^file:\/\//, "")
      .replace(/\/close\.sh$/, "")
    Quickshell.execDetached(["bash", dir + "/close.sh", windowAddress])
  }

  function visibleWorkspaceId() {
    var host = root.QsWindow.window
    var monitor = host ? Hyprland.monitorFor(host.screen) : null
    var workspace = monitor ? monitor.activeWorkspace : null
    return workspace && workspace.id > 0 ? workspace.id : 0
  }

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = button
    if ("hostWidget" in target) target.hostWidget = root
  }

  LayoutMirroring.enabled: Commons.I18n.rightToLeft

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onBarChanged: injectPanel()
  onSettingsChanged: injectPanel()

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  ShellIpc {
    target: "ggenie.gomapocket"

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.togglePanel() }
    function restore(address: string): void { root.restore(address) }
    function restoreToOrigin(address: string): void { root.restore(address, true) }
    function status(): string {
      var panel = panelLoader.item
      var windows = root.windows.map(function(window) {
        return {
          address: window.address,
          title: window.title,
          appId: window.appId,
          label: panel && typeof panel.displayName === "function" ? panel.displayName(window) : window.appClass,
          origin: window.origin,
          playing: Model.isAudible(window, root.audible),
          icon: panel && typeof panel.iconFor === "function" ? panel.iconFor(window) : ""
        }
      })
      return JSON.stringify({ count: root.count, windows: windows })
    }
  }

  // The GomaPocket mark, drawn here so it takes the theme's bar color: a pocket,
  // with a window sticking out of it while something is in it.
  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    dimmed: root.count === 0
    tooltipText: root.statusText
    fixedWidth: vertical ? -1 : Math.round(content.width + Style.space(12))
    fixedHeight: vertical ? Style.bar.iconSlot : -1
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton) root.togglePanel()
    }

    Row {
      id: content
      anchors.centerIn: parent
      spacing: Style.space(4)
      scale: button.pressScale

      Item {
        // The drawing fills 13 of its 16 units; match the neighbouring glyphs.
        // Only the drawn width (units 1.7 to 14.3) takes room, so the mark and
        // the underline beneath it share a center.
        readonly property real canvas: Math.round(Style.bar.iconSize * 16 / 13)
        width: Math.round(canvas * 12.6 / 16)
        height: canvas

        Shape {
          x: -parent.canvas * 1.7 / 16
          width: 16
          height: 16
          scale: parent.canvas / 16
          transformOrigin: Item.TopLeft
          preferredRendererType: Shape.CurveRenderer

          ShapePath {
            strokeColor: button.foreground
            strokeWidth: 1.6
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
              path: root.count > 0
                ? "M2.5 7.5H13.5V11.5L8 14.5L2.5 11.5Z M4.5 7.5V3L10.5 1.7L11.8 7.5"
                : "M2.5 4.5H13.5V10L8 13.5L2.5 10Z"
            }
          }
        }
      }

      // Still bars: sound is playing from something in the pocket.
      Equalizer {
        visible: root.anyAudible
        anchors.verticalCenter: parent.verticalCenter
        size: Math.round(Style.bar.iconSize * 0.8)
        color: button.foreground
        running: false
      }

      Text {
        visible: root.count > 0 && !button.vertical
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: Commons.I18n.formatNumber(root.count)
        color: button.foreground
        font.family: button.fontFamily
        font.pixelSize: Style.bar.iconFont
        renderType: Text.NativeRendering
      }
    }
  }
}
