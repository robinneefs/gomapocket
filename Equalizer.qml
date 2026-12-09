import QtQuick

// Three bars that rise and fall, for sound that is playing. Still, they are a
// level meter at rest; nothing is drawn or animated while `running` is off.
Row {
  id: root
  property bool running: false
  property color color: "white"
  property real size: 14       // the height of the whole thing
  readonly property real bar: Math.max(2, Math.round(size / 5))

  spacing: Math.max(1, Math.round(size / 9))
  height: size

  Repeater {
    model: [{ rest: 0.55, low: 0.25, high: 0.85, ms: 380 },
            { rest: 1.0, low: 0.4, high: 1.0, ms: 520 },
            { rest: 0.7, low: 0.2, high: 0.75, ms: 430 }]
    Rectangle {
      id: bar
      required property var modelData
      property real level: modelData.rest
      width: root.bar
      height: Math.max(2, Math.round(root.size * level))
      anchors.bottom: parent.bottom
      radius: width / 2
      color: root.color

      SequentialAnimation on level {
        running: root.running && root.visible
        loops: Animation.Infinite
        NumberAnimation { to: bar.modelData.high; duration: bar.modelData.ms; easing.type: Easing.InOutSine }
        NumberAnimation { to: bar.modelData.low; duration: bar.modelData.ms * 1.2; easing.type: Easing.InOutSine }
      }
      // Back to rest when the sound stops.
      onVisibleChanged: if (!root.running) level = modelData.rest
    }
  }
  onRunningChanged: if (!running) for (var i = 0; i < children.length; ++i) if (children[i].modelData) children[i].level = children[i].modelData.rest
}
