import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// One window in the pocket: its icon in a tile, its name, where it came from
// (or that it is playing sound), and the key that takes it out.
CursorSurface {
  id: row

  property string name
  property string where           // "From workspace 4", or what the window is
  property string playing         // "Playing sound"
  property string closeText: "Close"
  property url icon
  property int number: 0          // 1 to 9; 0 for no key
  property bool audible: false
  property color dim: foreground
  property string fontFamily: Style.font.family
  property int iconSize: Style.spacing.controlHeight

  signal pointed()
  signal chosen(bool toOrigin)
  signal closeRequested()

  readonly property int tile: iconSize + Style.space(10)

  implicitHeight: tile + Style.spacing.sm * 2

  // The icon, in a tile of its own so every window has the same footprint.
  Rectangle {
    id: tileBox
    anchors.left: parent.left
    anchors.leftMargin: Style.spacing.md
    anchors.verticalCenter: parent.verticalCenter
    width: row.tile
    height: row.tile
    radius: Math.min(Style.cornerRadius, row.tile / 4)
    color: Qt.alpha(row.foreground, 0.07)
    border.color: Qt.alpha(row.foreground, 0.08)

    Image {
      anchors.centerIn: parent
      width: row.iconSize
      height: row.iconSize
      sourceSize: Qt.size(row.iconSize * 2, row.iconSize * 2)
      source: row.icon
      fillMode: Image.PreserveAspectFit
      asynchronous: true
      smooth: true
      mipmap: true
    }

    // Sound, where the eye already is.
    Rectangle {
      visible: row.audible
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.rightMargin: -Style.space(4)
      anchors.bottomMargin: -Style.space(4)
      width: Style.space(20)
      height: Style.space(20)
      radius: width / 2
      color: row.accent
      border.width: Style.space(2)
      border.color: Commons.Color.background

      Equalizer {
        anchors.centerIn: parent
        size: Style.space(10)
        color: Qt.rgba(0, 0, 0, 0.82)
        running: row.audible
      }
    }
  }

  Column {
    anchors.left: tileBox.right
    anchors.leftMargin: Style.spacing.md
    anchors.right: controls.left
    anchors.rightMargin: Style.spacing.md
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.spacing.xs

    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: row.name
      color: row.foreground
      font.family: row.fontFamily
      font.pixelSize: Style.font.body
      elide: Text.ElideRight
    }
    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: row.audible && row.playing !== "" ? row.playing + (row.where !== "" ? "  ·  " + row.where : "") : row.where
      color: row.audible ? row.accent : row.dim
      font.family: row.fontFamily
      font.pixelSize: Style.font.caption
      elide: Text.ElideRight
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onEntered: row.pointed()
    onClicked: function(mouse) {
      row.chosen(mouse.button === Qt.RightButton || (mouse.modifiers & Qt.ShiftModifier) !== 0)
    }
  }

  // Two small boxes of one size on the right, over the row's own click: the
  // window's close button, and the key that takes it out.
  Column {
    id: controls
    anchors.right: parent.right
    anchors.rightMargin: Style.spacing.md
    anchors.verticalCenter: parent.verticalCenter
    spacing: Style.space(4)

    readonly property int box: Style.space(16)

    // Closes the window where it is, without taking it out of the pocket first.
    Rectangle {
      id: closeButton
      objectName: "close"
      width: controls.box
      height: controls.box
      radius: Math.min(Style.cornerRadius, Style.space(5))
      color: closeArea.containsMouse ? Qt.alpha(row.foreground, 0.16) : "transparent"
      border.color: Qt.alpha(row.foreground, closeArea.containsMouse ? 0.55 : (row.hasCursor ? 0.45 : 0.22))
      Accessible.role: Accessible.Button
      Accessible.name: row.closeText
      Behavior on color { ColorAnimation { duration: Style.duration(60) } }

      // A cross, drawn.
      Repeater {
        model: [45, -45]
        Rectangle {
          required property int modelData
          anchors.centerIn: parent
          width: Style.space(9)
          height: Math.max(1, Style.space(1.5))
          rotation: modelData
          radius: height / 2
          color: row.foreground
          opacity: closeArea.containsMouse ? 1 : (row.hasCursor ? 0.75 : 0.5)
        }
      }
      MouseArea {
        id: closeArea
        anchors.fill: parent
        anchors.margins: -Style.space(2)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.closeRequested()
      }
    }

    // The number that takes it out, drawn as a key.
    Rectangle {
      id: key
      visible: row.number > 0
      width: controls.box
      height: controls.box
      radius: closeButton.radius
      color: "transparent"
      border.color: Qt.alpha(row.foreground, row.hasCursor ? 0.45 : 0.22)

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: String(row.number)
        color: row.hasCursor ? row.foreground : row.dim
        font.family: row.fontFamily
        font.pixelSize: Style.font.caption - 1
      }
    }
  }
}
