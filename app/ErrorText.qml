import QtQuick

Item {
    id: root
    required property string message
    visible: message !== ""
    height: words.height
    Accessible.role: Accessible.AlertMessage
    Accessible.name: message
    Rectangle { width: 3; height: parent.height; color: Theme.sun }
    Text {
        id: words
        x: 11
        width: parent.width - x
        wrapMode: Text.Wrap
        text: root.message
        textFormat: Text.PlainText
        color: Theme.slate
        font { family: Theme.textFont; pixelSize: 14 }
    }
}
