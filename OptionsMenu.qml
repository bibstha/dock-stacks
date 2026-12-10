import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The stack's options, as a Mac shows on a right click: sort order and how to
// view the content, then a shortcut to the folder. Remembered per folder.
BorderSurface {
  id: menu

  required property var stack
  property real atX: 0
  property real atY: 0

  readonly property var sorts: [["name", "sort.name"], ["added", "sort.added"], ["modified", "sort.modified"], ["created", "sort.created"], ["kind", "sort.kind"]]
  readonly property var views: [["fan", "view.fan"], ["grid", "view.grid"], ["list", "view.list"], ["auto", "view.auto"]]

  width: Math.max(Style.space(200), column.implicitWidth) + padding * 2
  height: column.implicitHeight + padding * 2
  x: Math.max(Style.space(8), Math.min(stack.canvas.width - width - Style.space(8), atX))
  y: Math.max(Style.space(8), Math.min(stack.canvas.height - height - Style.space(8), atY - height))
  radius: Style.cornerRadius
  color: Commons.Color.popups.background
  borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Style.normalBorderWidth)
  padding: Style.spacing.sm

  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  Column {
    id: column
    x: menu.contentLeftInset
    y: menu.contentTopInset
    width: menu.width - menu.contentLeftInset - menu.contentRightInset

    SectionHeader { text: strings.t("sortBy") }
    Repeater {
      model: menu.sorts
      delegate: PopupMenuRow {
        required property var modelData
        text: strings.t(modelData[1])
        checked: menu.stack.settings.sort === modelData[0]
        onTriggered: menu.stack.setSetting("sort", modelData[0])
      }
    }

    Separator {}
    SectionHeader { text: strings.t("viewAs") }
    Repeater {
      model: menu.views
      delegate: PopupMenuRow {
        required property var modelData
        text: strings.t(modelData[1])
        checked: menu.stack.settings.view === modelData[0]
        onTriggered: menu.stack.setSetting("view", modelData[0])
      }
    }

    Separator {}
    PopupMenuRow {
      text: strings.t("openFolder").arg(menu.stack.title)
      onTriggered: menu.stack.openPath(menu.stack.rootDir)
    }
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  component SectionHeader: Text {
    width: parent ? parent.width : 0
    height: Style.spacing.popupRowHeight * 0.8
    leftPadding: Style.spacing.controlPaddingX
    verticalAlignment: Text.AlignVCenter
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    opacity: 0.55
    font.family: Style.font.family
    font.pixelSize: Math.round(Style.font.body * 0.9)
  }

  component Separator: Item {
    width: parent ? parent.width : 0
    height: Style.space(9)
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: parent.width
      height: 1
      color: Commons.Color.popups.border
      opacity: 0.25
    }
  }
}
