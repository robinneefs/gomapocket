import QtQuick
import Quickshell.Wayland
import qs.Commons

// What a window in the pocket looks like right now, drawn from the compositor.
// A window on a hidden workspace can be copied like any other. It is copied
// once a second, and only while this is on screen.
Rectangle {
  id: card

  property var source: null            // the window's toplevel handle
  property color foreground: Commons.Color.foreground
  property real maxHeight: Style.space(190)
  // Shown in place of the window when there is none to copy.
  default property alias stand: standIn.data

  readonly property int pad: Style.space(6)
  readonly property real ratio: view.hasContent && view.sourceSize.width > 0
    ? view.sourceSize.height / view.sourceSize.width : 9 / 16

  implicitHeight: Math.min(maxHeight, Math.round((width - pad * 2) * ratio)) + pad * 2
  radius: Math.min(Style.cornerRadius, Style.space(8))
  color: Qt.alpha(foreground, 0.05)
  border.color: Qt.alpha(foreground, 0.12)
  clip: true

  Item {
    anchors.fill: parent
    anchors.margins: card.pad

    ScreencopyView {
      id: view
      visible: card.source !== null
      anchors.fill: parent
      captureSource: card.source
      live: false
      paintCursor: false
      onCaptureSourceChanged: if (captureSource) captureFrame()
    }
    Item { id: standIn; anchors.fill: parent; visible: card.source === null }
  }

  Timer {
    interval: 1000
    repeat: true
    running: card.visible && card.source !== null
    onTriggered: view.captureFrame()
  }
}
