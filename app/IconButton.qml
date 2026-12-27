import QtQuick

Text {
    id: icon
    required property int glyph
    required property string label
    signal clicked()
    width: 24
    horizontalAlignment: Text.AlignHCenter
    text: Theme.glyph(glyph)
    color: Theme.accentText
    font { family: Theme.iconFont; pixelSize: 18 }
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: clicked()
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: icon.clicked() }
}
