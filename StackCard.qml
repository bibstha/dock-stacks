import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The panel Grid and List views live in: rises from the dock icon with a
// small notch pointing at it, a header with the folder's name, a back button
// inside subfolders, and "Open in Files" on the right.
Item {
  id: card

  required property var stack
  property int cardWidth: Style.space(320)
  property int bodyHeight: Style.space(200)
  default property alias content: body.data

  readonly property int pad: Style.space(8)
  readonly property int headerHeight: Math.max(Style.space(34), Style.font.subtitle + Style.space(14))
  readonly property int notch: Style.space(9)
  // The tallest body that still fits above the dock icon.
  readonly property int maxBodyHeight: Math.max(Style.space(120), stack.cardBottom - notch - Style.space(16) - headerHeight - pad * 3)

  width: cardWidth
  height: headerHeight + bodyHeight + pad * 3
  x: Math.max(Style.space(12), Math.min(stack.canvas.width - width - Style.space(12), stack.pointerLocalX - width / 2))
  y: stack.cardBottom - notch - height

  transformOrigin: Item.Bottom
  opacity: stack.revealed ? 1 : 0
  scale: stack.revealed ? 1 : 0.96
  visible: opacity > 0.01
  Behavior on opacity { NumberAnimation { duration: Style.duration(card.stack.revealed ? 180 : 120); easing.type: Easing.OutCubic } }
  Behavior on scale {
    NumberAnimation { duration: Style.duration(card.stack.revealed ? 180 : 120); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut }
  }

  // Clicks inside the card don't close the stack; a right click anywhere on
  // it opens the stack's options.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: function(mouse) {
      if (mouse.button !== Qt.RightButton) return
      var p = mapToItem(card.stack.canvas, mouse.x, mouse.y)
      card.stack.showOptions(p.x, p.y)
    }
  }

  Shadow {
    anchors.fill: surface
    radius: surface.radius
    color: Commons.Color.popups.background
    blur: 1.0
    strength: 0.3
    offsetY: 8
  }

  Rectangle {
    id: notchShape
    width: card.notch * 2
    height: width
    rotation: 45
    x: Math.max(card.pad * 2, Math.min(card.width - width - card.pad * 2, card.stack.pointerLocalX - card.x - width / 2))
    y: card.height - height / 2 - 1
    color: Commons.Color.popups.background
    border.width: Style.normalBorderWidth
    border.color: Commons.Color.popups.border
  }

  BorderSurface {
    id: surface
    anchors.fill: parent
    radius: Style.cornerRadius
    color: Commons.Color.popups.background
    borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Style.normalBorderWidth)
    padding: card.pad
  }

  // Covers the notch's inner half so it reads as part of the card.
  Rectangle {
    x: notchShape.x - 2
    width: notchShape.width + 4
    y: card.height - Style.normalBorderWidth - card.notch
    height: card.notch
    color: Commons.Color.popups.background
  }

  Item {
    id: header
    x: card.pad * 2
    y: card.pad
    width: card.width - card.pad * 4
    height: card.headerHeight

    Text {
      id: back
      visible: card.stack.canGoBack
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      width: visible ? implicitWidth + Style.space(10) : 0
      textFormat: Text.PlainText
      text: Commons.I18n.rightToLeft ? "›" : "‹"
      color: Commons.Color.accent
      opacity: backMouse.pressed ? 0.5 : backMouse.containsMouse ? 0.8 : 1
      font.family: Style.font.family
      font.pixelSize: Style.font.title
      MouseArea {
        id: backMouse
        anchors.fill: parent
        anchors.margins: -Style.space(6)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.stack.goBack()
      }
    }

    Text {
      anchors.left: back.right
      anchors.right: openButton.left
      anchors.rightMargin: Style.space(12)
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: card.stack.dirTitle
      elide: Text.ElideMiddle
      color: Commons.Color.popups.text
      font.family: Style.font.family
      font.pixelSize: Style.font.subtitle
      font.weight: Font.DemiBold
    }

    Text {
      id: openButton
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      textFormat: Text.PlainText
      text: strings.t("open") + " \u{F005C}"
      color: Commons.Color.accent
      opacity: openMouse.pressed ? 0.5 : openMouse.containsMouse ? 0.8 : 1
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      MouseArea {
        id: openMouse
        anchors.fill: parent
        anchors.margins: -Style.space(6)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.stack.openPath(card.stack.dir)
      }
    }
  }

  Rectangle {
    x: card.pad
    width: card.width - card.pad * 2
    y: header.y + header.height
    height: 1
    color: Commons.Color.popups.border
    opacity: 0.25
  }

  Item {
    id: body
    x: card.pad
    y: header.y + header.height + card.pad
    width: card.width - card.pad * 2
    height: card.bodyHeight
    clip: true
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
}
