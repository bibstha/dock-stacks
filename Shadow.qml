import QtQuick
import QtQuick.Effects

// A soft drop shadow: a copy of the shape it sits under, blurred and offset.
// Place it at the shape's geometry, behind it.
Rectangle {
  id: shadow
  property real blur: 0.7
  property real strength: 0.28
  property real offsetY: 3

  layer.enabled: visible && width > 0 && height > 0
  layer.effect: MultiEffect {
    autoPaddingEnabled: true
    shadowEnabled: true
    shadowColor: "#000000"
    shadowBlur: shadow.blur
    shadowOpacity: shadow.strength
    shadowVerticalOffset: shadow.offsetY
    shadowHorizontalOffset: 0
  }
}
