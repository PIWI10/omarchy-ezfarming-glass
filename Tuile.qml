import QtQuick
import qs.Commons

import "Icons.js" as Icons

// Petite tuile de verre : icône, valeur, étiquette. `accent` colore l'icône.
Rectangle {
  id: t

  property string icon: ""
  property string value: ""
  property string label: ""
  property color accent: Qt.rgba(1, 1, 1, 0.7)
  readonly property string sans: "Adwaita Sans"

  implicitHeight: 58
  radius: 16
  color: Qt.rgba(1, 1, 1, 0.045)
  border.width: 1
  border.color: Qt.rgba(1, 1, 1, 0.08)

  Text {
    id: glyph
    anchors.left: parent.left
    anchors.leftMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    text: t.icon
    textFormat: Text.PlainText
    font.family: Icons.font
    font.pixelSize: 20
    color: t.accent
    Behavior on color { ColorAnimation { duration: Style.duration(240) } }
  }

  Column {
    anchors.left: glyph.right
    anchors.leftMargin: 10
    anchors.right: parent.right
    anchors.rightMargin: 10
    anchors.verticalCenter: parent.verticalCenter
    spacing: 1

    Text {
      width: parent.width
      text: t.value
      textFormat: Text.PlainText
      font.family: t.sans
      font.pixelSize: 16
      font.weight: Font.DemiBold
      font.features: ({ "tnum": 1 })
      color: Qt.rgba(1, 1, 1, 0.94)
      elide: Text.ElideRight
    }
    Text {
      width: parent.width
      text: t.label.toUpperCase()
      textFormat: Text.PlainText
      font.family: t.sans
      font.pixelSize: 9
      font.weight: Font.DemiBold
      font.letterSpacing: 1.2
      color: Qt.rgba(1, 1, 1, 0.42)
      elide: Text.ElideRight
    }
  }
}
