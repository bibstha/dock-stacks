import QtQuick
import qs.Commons
import qs.Commons as Commons
import "FanModel.js" as FanModel

// Fan: the first items of the stack rise from the dock icon on a gentle arc,
// name pills on their left, with a round "Open in Files" button on top.
Item {
  id: fan

  required property var stack
  readonly property int count: Math.min(stack.entries.length, stack.capacity)
  readonly property int more: stack.entries.length - count

  Repeater {
    model: fan.stack.entries.slice(0, fan.count)

    delegate: FanRow {
      required property var modelData
      required property int index
      slot: index
      label: modelData.name
      hot: handle.containsMouse || fan.stack.selected === index

      FileIcon {
        id: icon
        stack: fan.stack
        entry: modelData
        size: fan.stack.iconSize
        anchors.right: parent.right
        shadow: true
        pressed: handle.pressed
      }

      DragHandle {
        id: handle
        stack: fan.stack
        x: parent.hitX
        width: parent.width - parent.hitX
        height: parent.height
        path: modelData.path
        dragImage: icon.dragImage
        imageSize: fan.stack.iconSize
        onActivated: fan.stack.openPath(modelData.path)
      }
    }
  }

  // The button on top: "Open in Files", or how many more items the folder
  // has than the fan shows.
  FanRow {
    slot: fan.count
    label: fan.stack.entries.length === 0 ? strings.t("empty").arg(fan.stack.title)
      : fan.more > 0 ? strings.tn("more", fan.more).arg(Commons.I18n.formatNumber(fan.more))
      : strings.t("open")
    hot: folderHandle.containsMouse || fan.stack.selected === fan.count

    Shadow {
      anchors.fill: openCircle
      radius: openCircle.radius
      color: openCircle.color
    }

    Rectangle {
      id: openCircle
      anchors.right: parent.right
      anchors.rightMargin: (fan.stack.iconSize - width) / 2
      anchors.verticalCenter: parent.verticalCenter
      width: Math.round(fan.stack.iconSize * 0.62)
      height: width
      radius: width / 2
      color: parent.hot ? fan.stack.hotColor : fan.stack.pillColor
      border.width: 1
      border.color: parent.hot ? fan.stack.hotColor : fan.stack.pillBorder

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: "\u{F005C}"
        color: parent.parent.hot ? fan.stack.hotText : fan.stack.pillText
        font.family: Style.font.family
        font.pixelSize: Math.round(parent.width * 0.5)
      }
    }

    DragHandle {
      id: folderHandle
      stack: fan.stack
      x: parent.hitX
      width: parent.width - parent.hitX
      height: parent.height
      onActivated: fan.stack.openPath(fan.stack.dir)
    }
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // One row of the fan: a name pill with its icon to the right, placed on the
  // arc and tilted with it. `t` runs from 0 (folded into the dock icon) to 1.
  component FanRow: Item {
    id: row
    property int slot: 0
    property string label: ""
    property bool hot: false
    readonly property var point: FanModel.fanPoint(slot, fan.stack.step, fan.stack.radius)
    readonly property real hitX: pill.x
    property real t: fan.stack.revealed ? 1 : 0

    Behavior on t {
      SequentialAnimation {
        PauseAnimation { duration: fan.stack.revealed ? Style.duration(Math.min(row.slot, 12) * 5) : 0 }
        NumberAnimation {
          duration: Style.duration(fan.stack.revealed ? 170 : 120)
          easing.type: Easing.Bezier
          easing.bezierCurve: Style.easeOut
        }
      }
    }

    width: fan.stack.labelMax + Style.space(10) + fan.stack.iconSize
    height: fan.stack.iconSize
    x: fan.stack.baseX + row.point.x * t - (width - fan.stack.iconSize / 2)
    y: fan.stack.baseY + row.point.y * t - fan.stack.iconSize / 2
    opacity: t
    visible: t > 0.01
    transform: Rotation {
      origin.x: row.width - fan.stack.iconSize / 2
      origin.y: fan.stack.iconSize / 2
      angle: row.point.angle * 0.5 * row.t
    }

    Shadow {
      anchors.fill: pill
      radius: pill.radius
      color: pill.color
    }

    Rectangle {
      id: pill
      width: Math.min(fan.stack.labelMax, labelText.implicitWidth + Style.space(24))
      height: fan.stack.pillHeight
      radius: height / 2
      x: row.width - fan.stack.iconSize - Style.space(8) - width
      anchors.verticalCenter: parent.verticalCenter
      color: row.hot ? fan.stack.hotColor : fan.stack.pillColor
      border.width: row.hot ? 0 : 1
      border.color: fan.stack.pillBorder

      Text {
        id: labelText
        anchors.centerIn: parent
        width: Math.min(implicitWidth, parent.width - Style.space(24))
        textFormat: Text.PlainText
        text: row.label
        elide: Text.ElideMiddle
        color: row.hot ? fan.stack.hotText : fan.stack.pillText
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
    }
  }
}
