import QtQuick
import "FanModel.js" as FanModel

// The pointer side of a file in any view: hover, click to activate, right
// click for the stack's options, and drag the file out into another app.
MouseArea {
  id: handle

  required property var stack
  property string path: ""
  property string dragImage: ""
  property int imageSize: 64
  signal activated()

  acceptedButtons: Qt.LeftButton | Qt.RightButton
  hoverEnabled: true
  drag.target: path ? proxy : null
  drag.threshold: 6

  onClicked: function(mouse) {
    if (mouse.button === Qt.RightButton) {
      var p = handle.mapToItem(stack.canvas, mouse.x, mouse.y)
      stack.showOptions(p.x, p.y)
    } else {
      handle.activated()
    }
  }

  drag.onActiveChanged: if (drag.active) {
    stack.dragging = true
    dragStart.restart()
  }

  onReleased: if (!proxy.Drag.active) { proxy.x = 0; proxy.y = 0 }

  Item {
    id: proxy
    width: 1
    height: 1
    Drag.dragType: Drag.Automatic
    Drag.supportedActions: Qt.CopyAction
    Drag.proposedAction: Qt.CopyAction
    Drag.mimeData: ({ "text/uri-list": FanModel.fileUrl(handle.path) + "\r\n" })
    // Set when a drag starts, not up front: the drag image loads
    // synchronously, and a dozen full-size screenshots stall the shell.
    Drag.imageSourceSize: Qt.size(handle.imageSize, handle.imageSize)
    Drag.onDragFinished: function(action) { handle.stack.dismiss() }
  }

  // Start the platform drag a moment after the stack stops taking input, so
  // the compositor already sees the windows below as drop targets.
  Timer {
    id: dragStart
    interval: 30
    onTriggered: {
      proxy.Drag.imageSource = handle.dragImage
      proxy.Drag.active = true
    }
  }
}
