import QtQuick

Text {
    id: icon
    required property int glyph
    required property string label
    property bool lit: true
    signal clicked()
    width: 24
    horizontalAlignment: Text.AlignHCenter
    text: Theme.glyph(glyph)
    color: lit || hover.hovered ? Theme.accentText : Theme.steel
    font { family: Theme.iconFont; pixelSize: 18 }
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: clicked()
    HoverHandler { id: hover }
    MouseArea { anchors { fill: parent; margins: -3 } cursorShape: Qt.PointingHandCursor; onClicked: icon.clicked() }
}
