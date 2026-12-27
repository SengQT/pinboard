import QtQuick

Rectangle {
    required property ListView view
    parent: view
    anchors.right: parent.right
    visible: view.interactive && view.contentHeight > view.height
    y: view.visibleArea.yPosition * view.height
    width: 3
    height: view.visibleArea.heightRatio * view.height
    radius: 1.5
    color: Theme.steel
}
