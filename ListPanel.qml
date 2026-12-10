import QtQuick
import qs.Commons
import qs.Commons as Commons
import "FanModel.js" as FanModel

// List: a menu-like column of small icons and names. Folders open in place
// (marked ›); the back button returns.
StackCard {
  id: list

  readonly property var items: stack.entries.slice(0, 600)
  readonly property int rowHeight: Math.max(Style.spacing.popupRowHeight, Style.space(30))
  readonly property int iconSize: Style.space(20)
  readonly property int fullHeight: Math.max(1, items.length) * rowHeight

  cardWidth: Style.space(360)
  bodyHeight: Math.min(fullHeight, rowHeight * FanModel.LIST_MAX_ROWS, maxBodyHeight)

  Text {
    visible: list.items.length === 0
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: strings.t("emptyFolder")
    color: Commons.Color.popups.text
    opacity: 0.6
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  ListView {
    id: flick
    anchors.fill: parent
    model: list.items
    boundsBehavior: Flickable.StopAtBounds
    interactive: false
    cacheBuffer: list.rowHeight * 6
    currentIndex: list.stack.selected
    onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)

    WheelHandler {
      onWheel: function(event) {
        var dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 2
        flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, flick.contentY - dy))
      }
    }

    delegate: Item {
      id: row
      required property var modelData
      required property int index
      width: flick.width
      height: list.rowHeight
      readonly property bool hot: handle.containsMouse || list.stack.selected === index

      Rectangle {
        anchors.fill: parent
        radius: Style.cornerRadius
        color: row.hot ? Style.hoverFill : "transparent"
      }

      FileIcon {
        id: icon
        stack: list.stack
        entry: row.modelData
        size: list.iconSize
        pressed: handle.pressed
        x: Style.space(8)
        anchors.verticalCenter: parent.verticalCenter
      }

      Text {
        anchors.left: icon.right
        anchors.leftMargin: Style.space(8)
        anchors.right: chevron.left
        anchors.rightMargin: Style.space(6)
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: row.modelData.name
        elide: Text.ElideMiddle
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      Text {
        id: chevron
        anchors.right: parent.right
        anchors.rightMargin: Style.spacing.controlPaddingX
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: row.modelData.isDir ? (Commons.I18n.rightToLeft ? "‹" : "›") : ""
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }

      DragHandle {
        id: handle
        stack: list.stack
        anchors.fill: parent
        path: row.modelData.path
        dragImage: icon.dragImage
        imageSize: 48
        onActivated: row.modelData.isDir ? list.stack.enterFolder(row.modelData.path) : list.stack.openPath(row.modelData.path)
      }
    }
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
}
