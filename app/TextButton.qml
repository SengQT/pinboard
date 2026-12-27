import QtQuick

Text {
    id: button
    property bool selected: false
    property bool tab: false
    signal clicked()
    activeFocusOnTab: true
    textFormat: Text.PlainText
    color: selected || activeFocus ? Theme.accentText : Theme.steel
    font { family: Theme.textFont; pixelSize: 13; weight: selected ? Font.Bold : Font.Normal; underline: activeFocus }
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.checkable: tab
    Accessible.checked: tab && selected
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    MouseArea { anchors { fill: parent; margins: -6 } cursorShape: Qt.PointingHandCursor; onClicked: button.clicked() }
}
