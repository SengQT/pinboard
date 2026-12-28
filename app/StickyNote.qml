import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    property bool open: false
    property bool hidden: false
    property bool history: false
    readonly property string today: Qt.formatDate(clock.date, "yyyy-MM-dd")
    readonly property bool loaded: backingWindowVisible && (Todos.ready || Todos.error !== "")
    readonly property int shownAtRest: 3

    function toggleHidden() {
        if (hidden) return pin()
        open = false
        hidden = true
        drop.complete()
        unpin.restart()
    }
    function pin() {
        hidden = false
        unpin.stop()
        drop.restart()
    }
    function dayName(day) {
        if (day === "") return "Earlier"
        const days = Math.round((Date.parse(today) - Date.parse(day)) / 86400000)
        if (days === 0) return "Today"
        if (days === 1) return "Yesterday"
        return Qt.formatDate(new Date(day + "T12:00:00"), "ddd d MMM yyyy")
    }

    function stampText(stamp) {
        return Qt.formatDateTime(new Date(stamp.includes("T") ? stamp : stamp + "T12:00"), stamp.includes("T") ? "d MMM yyyy, hh:mm AP" : "d MMM yyyy")
    }
    function detail(item) {
        return [item.created && "Added " + stampText(item.created), item.done && "Done " + stampText(item.done)].filter(Boolean).join("  ·  ")
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Connections {
        target: Todos
        function onExported() { root.open = false }
    }
    onLoadedChanged: if (loaded && !hidden) drop.restart()
    onOpenChanged: {
        history = false
        Todos.deleted = []
        if (!open) return
        input.forceActiveFocus()
    }

    screen: Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusiveZone: 0
    color: "transparent"
    mask: Region { item: root.open ? board : clickArea }
    WlrLayershell.namespace: "pinboard-note"
    WlrLayershell.layer: open ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea {
        id: board
        anchors.fill: parent
        enabled: root.open
        onClicked: root.open = false
    }

    NumberAnimation { id: unpin; target: note; property: "lift"; to: 1; duration: 260; easing.type: Easing.InCubic }
    SequentialAnimation {
        id: drop
        PropertyAction { target: note; property: "lift"; value: 1 }
        PropertyAction { target: note; property: "swing"; value: -9 }
        PropertyAction { target: tack; property: "opacity"; value: 0 }
        PropertyAction { target: tack; property: "scale"; value: 3 }
        NumberAnimation { target: note; property: "lift"; to: 0; duration: 480; easing.type: Easing.OutCubic }
        ParallelAnimation {
            NumberAnimation { target: tack; property: "opacity"; to: 1; duration: 120 }
            NumberAnimation { target: tack; property: "scale"; to: 1; duration: 200; easing.type: Easing.InQuad }
        }
        NumberAnimation { target: note; property: "swing"; from: 8; to: 0; duration: 1100; easing.type: Easing.OutElastic }
    }

    Item { id: clickArea; x: note.x; y: note.y; width: note.width; height: note.height }
    Item {
        id: note
        Keys.onEscapePressed: root.open = false
        property real swing: 0
        property real lift: 1
        property real travel: root.open ? 1 : 0
        readonly property real shownLift: lift * (1 - travel)
        Behavior on travel { NumberAnimation { duration: 280; easing.type: Easing.InOutCubic } }
        x: (root.width - width - 28) * (1 - travel) + (root.width - width) / 2 * travel
        y: 8 * (1 - travel) + (root.height - height) / 2 * travel - shownLift * (height + 80)
        width: 290 + 190 * travel
        height: paper.y + paper.height
        rotation: (swing - 4) * (1 - travel)
        transformOrigin: Item.Top

        Rectangle {
            anchors { fill: paper; topMargin: 4; bottomMargin: -4 }
            radius: paper.radius
            color: Qt.alpha("#000000", 0.3)
            antialiasing: true
        }
        Rectangle {
            id: paper
            y: 14
            width: parent.width
            height: body.implicitHeight + 34
            radius: Math.min(10, Theme.radius)
            color: Theme.mist
            border.width: 1
            border.color: Qt.alpha(Theme.slate, 0.18)
            clip: true
            antialiasing: true
            Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                cursorShape: root.open ? Qt.ArrowCursor : Qt.PointingHandCursor
                onClicked: root.open = true
            }

            Column {
                id: body
                anchors { top: parent.top; left: parent.left; right: parent.right; topMargin: 20; leftMargin: 16; rightMargin: 16 }
                spacing: 8

                Rectangle {
                    visible: root.open
                    width: parent.width
                    height: 36
                    radius: Math.min(8, Theme.radius)
                    color: "transparent"
                    border.width: input.activeFocus ? 2 : 1
                    border.color: input.activeFocus ? Theme.accentText : Theme.steel
                    TextInput {
                        id: input
                        anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        activeFocusOnTab: true
                        maximumLength: 300
                        color: Theme.slate
                        selectionColor: Theme.accentText
                        selectedTextColor: Theme.mist
                        font { family: Theme.textFont; pixelSize: 15 }
                        Accessible.role: Accessible.EditableText
                        Accessible.name: "Add something to do"
                        Keys.onDownPressed: list.forceActiveFocus()
                        onAccepted: {
                            if (text.trim() === "" || !Todos.add(text)) return
                            clear()
                            root.history = false
                            list.positionViewAtEnd()
                        }
                        Text {
                            anchors.fill: parent
                            verticalAlignment: Text.AlignVCenter
                            visible: input.text === "" && input.preeditText === ""
                            text: "Add something, then Enter"
                            color: Theme.steel
                            font: input.font
                        }
                    }
                }

                Row {
                    visible: root.open
                    spacing: 18
                    TextButton { text: "To do " + Todos.open.length; tab: true; selected: !root.history; onClicked: root.history = false }
                    TextButton { text: "Done " + Todos.done.length; tab: true; selected: root.history; onClicked: root.history = true }
                    TextButton { visible: Todos.items.length > 0; text: "Export to spreadsheet"; onClicked: Todos.exportSheet() }
                }

                ErrorText { message: Todos.error; width: parent.width }

                TextButton {
                    visible: root.open && Todos.deleted.length > 0
                    width: parent.width
                    elide: Text.ElideRight
                    text: "Undo delete: " + (Todos.deleted[Todos.deleted.length - 1]?.item.text ?? "")
                    onClicked: Todos.undoDelete()
                }

                Text {
                    visible: list.count === 0 && Todos.ready
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: root.history ? "Nothing finished yet" : root.open ? "Nothing to do" : "Nothing to do. Click to add something."
                    color: Theme.steel
                    font { family: Theme.textFont; pixelSize: 14 }
                }

                ListView {
                    id: list
                    width: parent.width
                    height: root.open ? Math.min(contentHeight, root.height - 260) : Math.min(count, root.shownAtRest) * 32
                    clip: true
                    interactive: root.open
                    boundsBehavior: Flickable.StopAtBounds
                    activeFocusOnTab: root.open
                    model: root.history ? doneModel : openModel
                    delegate: row
                    displaced: Transition { NumberAnimation { property: "y"; duration: 180; easing.type: Easing.OutCubic } }
                    Accessible.role: Accessible.List
                    Accessible.name: root.history ? "Done" : "To do"
                    Keys.onDeletePressed: event => { if (!event.isAutoRepeat) currentItem?.remove() }
                    Keys.onSpacePressed: event => { if (!event.isAutoRepeat) currentItem?.tick() }
                    Keys.onReturnPressed: event => { if (!event.isAutoRepeat) currentItem?.tick() }
                    Keys.onEnterPressed: event => { if (!event.isAutoRepeat) currentItem?.tick() }
                    Keys.onUpPressed: event => {
                        if (event.modifiers & Qt.ControlModifier) currentItem?.raise()
                        else if (currentIndex <= 0) input.forceActiveFocus()
                        else event.accepted = false
                    }
                    ScrollMark { view: list }
                    Connections {
                        target: root
                        function onOpenChanged() { if (!root.open) list.positionViewAtBeginning() }
                    }
                }

                TextButton {
                    visible: !root.open && Todos.open.length > root.shownAtRest
                    text: "+" + (Todos.open.length - root.shownAtRest) + " more"
                    onClicked: root.open = true
                }
            }
        }

        Text {
            id: tack
            anchors.horizontalCenter: parent.horizontalCenter
            text: Theme.glyph(0xF0403)
            color: Theme.sakuraDk
            style: Text.Outline
            styleColor: Theme.mist
            font { family: Theme.iconFont; pixelSize: 28 }
            transformOrigin: Item.Bottom
        }
    }

    ScriptModel { id: openModel; objectProp: "id"; values: Todos.open }
    ScriptModel { id: doneModel; objectProp: "id"; values: Todos.done }

    Component {
        id: row
        Item {
            id: entry
            required property var modelData
            required property int index
            property real strike: 0
            readonly property bool focusedRow: ListView.isCurrentItem && list.activeFocus
            readonly property string heading: modelData.isDone && (index === 0 || Todos.done[index - 1]?.done.slice(0, 10) !== modelData.done.slice(0, 10))
                                              ? root.dayName(modelData.done.slice(0, 10)) : ""
            width: list.width
            focus: ListView.isCurrentItem
            height: line.y + line.height
            Accessible.role: Accessible.CheckBox
            Accessible.name: modelData.text
            Accessible.description: root.detail(modelData)
            Accessible.checkable: true
            Accessible.checked: modelData.isDone
            Accessible.onPressAction: tick()
            function tick() { if (!leave.running) Todos.toggle(modelData.id) }
            function raise() { if (!leave.running && !modelData.isDone) Todos.moveToTop(modelData.id) }
            function remove() { if (!leave.running) Todos.remove(modelData.id) }

            ListView.onRemove: {
                leave.finished = !modelData.isDone && Todos.done.some(item => item.id === modelData.id)
                leave.start()
            }
            SequentialAnimation {
                id: leave
                property bool finished: false
                PropertyAction { target: entry; property: "ListView.delayRemove"; value: true }
                NumberAnimation { target: entry; property: "strike"; to: leave.finished ? 1 : 0; duration: leave.finished ? 260 : 0; easing.type: Easing.OutCubic }
                NumberAnimation { target: entry; property: "opacity"; to: 0; duration: 220 }
                PropertyAction { target: entry; property: "ListView.delayRemove"; value: false }
            }

            Text {
                id: day
                visible: entry.heading !== ""
                height: visible ? 26 : 0
                verticalAlignment: Text.AlignBottom
                text: entry.heading
                color: Theme.steel
                font { family: Theme.textFont; pixelSize: 12; weight: Font.Bold }
            }
            Rectangle {
                id: line
                y: day.height
                width: parent.width
                height: Math.max(32, words.height + 10) + (when.visible ? when.height : 0)
                radius: 6
                color: hover.hovered || entry.focusedRow ? Qt.alpha(Theme.sakura, 0.22) : "transparent"
                HoverHandler { id: hover }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (root.open || mouse.x < 32) entry.tick()
                        else root.open = true
                    }
                }
                Rectangle {
                    id: box
                    readonly property bool ticked: entry.modelData.isDone || entry.strike > 0
                    x: 4
                    y: 7
                    width: 18
                    height: 18
                    radius: Math.min(5, Theme.radius)
                    color: "transparent"
                    border.width: 2
                    border.color: ticked ? Theme.accentText : Theme.steel
                    Text {
                        anchors.centerIn: parent
                        visible: box.ticked
                        text: Theme.glyph(0xF012C)
                        color: Theme.accentText
                        font { family: Theme.iconFont; pixelSize: 14 }
                    }
                }
                Text {
                    id: words
                    anchors { left: box.right; leftMargin: 10; right: parent.right; rightMargin: root.open ? 62 : 4 }
                    y: 5
                    text: entry.modelData.text
                    textFormat: Text.PlainText
                    wrapMode: root.open ? Text.Wrap : Text.NoWrap
                    elide: root.open ? Text.ElideNone : Text.ElideRight
                    color: entry.modelData.isDone ? Theme.steel : Theme.slate
                    font { family: Theme.textFont; pixelSize: 16 }
                    Repeater {
                        model: words.lineCount
                        Rectangle {
                            required property int index
                            y: (index + 0.55) * words.height / words.lineCount
                            width: words.contentWidth * entry.strike
                            height: 2
                            color: Theme.accentText
                        }
                    }
                }
                Text {
                    id: when
                    visible: root.open && text !== ""
                    anchors { left: words.left; top: words.bottom }
                    text: root.detail(entry.modelData)
                    color: hover.hovered || entry.focusedRow ? Theme.slate : Theme.steel
                    font { family: Theme.textFont; pixelSize: 12 }
                }
                Row {
                    anchors { right: parent.right; rightMargin: 4 }
                    y: 5
                    spacing: 6
                    visible: root.open
                    IconButton {
                        visible: !entry.modelData.isDone && entry.index > 0
                        glyph: 0xF005D
                        label: "Move to top"
                        lit: entry.focusedRow
                        onClicked: entry.raise()
                    }
                    IconButton {
                        glyph: 0xF0A7A
                        label: "Delete"
                        lit: entry.focusedRow
                        onClicked: entry.remove()
                    }
                }
            }
        }
    }
}
