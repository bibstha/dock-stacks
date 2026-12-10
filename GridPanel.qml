import QtQuick
import qs.Commons
import qs.Commons as Commons
import "FanModel.js" as FanModel

// Grid: a scrolling panel of icons with names under them. Folders open in
// place; the back button returns.
StackCard {
  id: grid

  readonly property var items: stack.entries.slice(0, 600)
  readonly property int columns: FanModel.gridColumns(items.length)
  // Sizes come from the icon size (Ctrl or Super with + and - change it), and
  // the grid shows at most GRID_MAX_ROWS rows before it scrolls.
  readonly property int iconSize: Style.space(stack.gridIcon)
  readonly property int labelHeight: Math.ceil((Style.font.small || Math.round(Style.font.body * 0.85)) * 2.6)
  readonly property int cellWidth: iconSize + Style.space(56)
  readonly property int cellHeight: iconSize + Style.space(14) + labelHeight
  readonly property int fullHeight: Math.max(1, Math.ceil(items.length / columns)) * cellHeight

  cardWidth: columns * cellWidth + pad * 2
  bodyHeight: Math.min(fullHeight, cellHeight * FanModel.GRID_MAX_ROWS, maxBodyHeight)

  Text {
    visible: grid.items.length === 0
    anchors.centerIn: parent
    textFormat: Text.PlainText
    text: strings.t("emptyFolder")
    color: Commons.Color.popups.text
    opacity: 0.6
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  GridView {
    id: flick
    anchors.fill: parent
    cellWidth: grid.cellWidth
    cellHeight: grid.cellHeight
    model: grid.items
    boundsBehavior: Flickable.StopAtBounds
    interactive: false
    cacheBuffer: grid.cellHeight * 2
    currentIndex: grid.stack.selected
    onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, GridView.Contain)

    WheelHandler {
      onWheel: function(event) {
        var dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 2
        flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, flick.contentY - dy))
      }
    }

    delegate: Item {
      id: cell
      required property var modelData
      required property int index
      width: grid.cellWidth
      height: grid.cellHeight
      readonly property bool hot: handle.containsMouse || grid.stack.selected === index

      Rectangle {
        anchors.fill: parent
        anchors.margins: Style.space(2)
        radius: Math.max(Style.cornerRadius, Style.space(6))
        color: cell.hot ? Style.hoverFill : "transparent"
      }

      FileIcon {
        id: icon
        stack: grid.stack
        entry: cell.modelData
        size: grid.iconSize
        pressed: handle.pressed
        anchors.horizontalCenter: parent.horizontalCenter
        y: Style.space(8)
      }

      Text {
        anchors.top: icon.bottom
        anchors.topMargin: Style.space(5)
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - Style.space(10)
        horizontalAlignment: Text.AlignHCenter
        textFormat: Text.PlainText
        // Like Finder: break between words (and after - _ .), at most two
        // lines, shortening the middle so the end of the name stays.
        text: nameMetrics.elidedText(cell.modelData.name, Qt.ElideMiddle, width * 1.9)
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        maximumLineCount: 2
        elide: Text.ElideRight
        lineHeight: 1.05
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.small || Math.round(Style.font.body * 0.85)
      }

      DragHandle {
        id: handle
        stack: grid.stack
        anchors.fill: parent
        path: cell.modelData.path
        dragImage: icon.dragImage
        imageSize: grid.iconSize
        onActivated: cell.modelData.isDir ? grid.stack.enterFolder(cell.modelData.path) : grid.stack.openPath(cell.modelData.path)
      }
    }
  }

  FontMetrics {
    id: nameMetrics
    font.family: Style.font.family
    font.pixelSize: Style.font.small || Math.round(Style.font.body * 0.85)
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
}
