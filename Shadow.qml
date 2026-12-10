import QtQuick

// A soft drop shadow: a pre-blurred image stretched (nine-patch) to the shape
// it sits under. Far cheaper to create than a live blur, which matters for a
// fan of a dozen rows. Fill it to the shape's geometry, behind the shape.
Item {
  id: shadow

  // The softer, wider shadow, for panels.
  property bool large: false
  property real strength: 0.3
  property real offsetY: 3
  // Accepted for call sites that describe the shape; the image already
  // carries a rounded shape.
  property real radius: 0
  property color color: "transparent"

  readonly property int pad: large ? 56 : 32
  readonly property int edge: large ? 66 : 44

  BorderImage {
    anchors.fill: parent
    anchors.leftMargin: -shadow.pad
    anchors.rightMargin: -shadow.pad
    anchors.topMargin: -shadow.pad + shadow.offsetY
    anchors.bottomMargin: -shadow.pad - shadow.offsetY
    source: Qt.resolvedUrl(shadow.large ? "assets/shadow-lg.png" : "assets/shadow-sm.png")
    border { left: shadow.edge; right: shadow.edge; top: shadow.edge; bottom: shadow.edge }
    opacity: shadow.strength
    smooth: true
  }
}
