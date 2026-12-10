import QtQuick
import "FanModel.js" as FanModel

// A file's picture: a framed thumbnail for images, else its file-type icon.
Item {
  id: fileIcon

  required property var stack
  property var entry: null
  property int size: 64
  // A soft shadow under the picture, for the fan where icons float freely.
  property bool shadow: false
  // Dimmed while the pointer holds it down, as Finder does.
  property bool pressed: false

  readonly property string thumbnail: entry && !entry.isDir && FanModel.isImage(entry.name) ? FanModel.fileUrl(entry.path) : ""
  // A small cached copy when there is one (ours, or the freedesktop cache file
  // managers fill), since decoding a 4K screenshot per icon is slow; else the
  // image itself.
  readonly property var thumbSources: thumbnail ? stack.thumbnailSources(entry, thumbnail) : []
  property int thumbIndex: 0
  onThumbSourcesChanged: thumbIndex = 0
  readonly property bool thumbFailed: thumbnail !== "" && thumbIndex >= thumbSources.length
  readonly property var icons: entry ? stack.iconSources(entry) : []
  property int iconIndex: 0
  onEntryChanged: { iconIndex = 0; thumbIndex = 0 }
  // What a drag shows under the pointer.
  // The small cached copy when there is one.
  readonly property string dragImage: thumbSources.length ? thumbSources[0] : (icons.length > iconIndex ? icons[iconIndex] : "")

  width: size
  height: size
  opacity: pressed ? 0.6 : 1

  Shadow {
    visible: fileIcon.shadow && thumb.visible
    x: thumb.x + (thumb.width - thumb.paintedWidth) / 2
    y: thumb.y + (thumb.height - thumb.paintedHeight) / 2
    width: thumb.paintedWidth
    height: thumb.paintedHeight
    strength: 0.45
    offsetY: 2
  }

  Image {
    id: thumb
    anchors.fill: parent
    anchors.margins: Math.round(fileIcon.size * 0.04)
    visible: fileIcon.thumbnail !== "" && status === Image.Ready
    source: fileIcon.thumbIndex < fileIcon.thumbSources.length ? fileIcon.thumbSources[fileIcon.thumbIndex] : ""
    onStatusChanged: if (status === Image.Error) fileIcon.thumbIndex++
    sourceSize: Qt.size(fileIcon.size * 2, fileIcon.size * 2)
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    smooth: true
  }

  Rectangle {
    visible: thumb.visible
    anchors.centerIn: thumb
    width: thumb.paintedWidth + 4
    height: thumb.paintedHeight + 4
    color: "transparent"
    border.width: 2
    border.color: "#f2f2f2"
    radius: 2
  }

  Image {
    anchors.fill: parent
    visible: fileIcon.thumbnail === "" || fileIcon.thumbFailed
    source: fileIcon.icons.length > fileIcon.iconIndex ? fileIcon.icons[fileIcon.iconIndex] : ""
    sourceSize: Qt.size(fileIcon.size * 2, fileIcon.size * 2)
    fillMode: Image.PreserveAspectFit
    asynchronous: true
    onStatusChanged: if (status === Image.Error && fileIcon.iconIndex < fileIcon.icons.length - 1) fileIcon.iconIndex++
  }
}
