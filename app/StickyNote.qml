import QtQuick
import Quickshell
import Quickshell.Wayland
import "motion.mjs" as Motion

PanelWindow {
    id: root
    property bool open: false
    property bool hidden: false
    property bool history: false
    readonly property string today: Qt.formatDate(clock.date, "yyyy-MM-dd")
    readonly property bool loaded: backingWindowVisible && (Todos.ready || Todos.error !== "")
    readonly property int shownAtRest: 3
    readonly property int restWidth: 290
    readonly property int openWidth: 480

    function toggleHidden() {
        if (hidden) return pin()
        open = false
        hidden = true
        tackIn.stop()
        tackIn.value = 1
        swing.stop()
        swing.value = 0
        lift.go(1, 260, Motion.inCubic)
    }
    function pin() {
        hidden = false
        tackIn.stop()
        tackIn.value = 0
        swing.stop()
        swing.value = -9
        if (!lift.running) lift.value = 1
        lift.go(0, 480, Motion.outCubic)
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
    onLoadedChanged: if (loaded && !hidden) pin()
    onOpenChanged: {
        travel.go(open ? 1 : 0, 280, Motion.inOutCubic)
        history = false
        Todos.deleted = []
        if (!open) return Todos.reread()
        if (hidden) {
            hidden = false
            lift.go(0, 280, Motion.inOutCubic)
        }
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

    Glide { id: travel }
    Glide { id: lift; value: 1; onArrived: if (!root.hidden) tackIn.go(1, 200, Motion.linear) }
    Glide { id: swing }
    Glide { id: paperHeight }
    Glide {
        id: tackIn
        onArrived: {
            swing.value = 8
            swing.go(0, 1100, Motion.outElastic)
        }
    }

    Item { id: clickArea; x: note.x; y: note.y; width: note.width; height: note.height }
    Item {
        id: note
        Keys.onEscapePressed: root.open = false
        readonly property real shownLift: lift.value * (1 - travel.value)
        x: (root.width - width - 28) * (1 - travel.value) + (root.width - width) / 2 * travel.value
        y: 8 * (1 - travel.value) + (root.height - height) / 2 * travel.value - shownLift * (height + 80)
        width: root.restWidth + (root.openWidth - root.restWidth) * travel.value
        height: paper.y + paper.height
        rotation: (swing.value - 4) * (1 - travel.value)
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
            readonly property real fitting: body.implicitHeight + 34
            onFittingChanged: paperHeight.go(fitting, 200, Motion.outCubic)
            height: paperHeight.value
            radius: Math.min(10, Theme.radius)
            color: Theme.mist
            border.width: 1
            border.color: Qt.alpha(Theme.slate, 0.18)
            clip: true
            antialiasing: true

            MouseArea {
                anchors.fill: parent
                cursorShape: root.open ? Qt.ArrowCursor : Qt.PointingHandCursor
                onClicked: root.open = true
            }

            Column {
                id: body
                x: 16
                y: 20
                width: (root.open ? root.openWidth : root.restWidth) - 32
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
                    onClicked: {
                        Todos.undoDelete()
                        if (Todos.deleted.length === 0) list.forceActiveFocus()
                    }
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
                    highlightMoveDuration: 0
                    highlightResizeDuration: 0
                    activeFocusOnTab: root.open
                    model: root.history ? doneModel : openModel
                    delegate: row
                    Accessible.role: Accessible.List
                    Accessible.name: root.history ? "Done" : "To do"
                    onActiveFocusChanged: if (activeFocus) positionViewAtIndex(currentIndex, ListView.Contain)
                    function act(event, action) {
                        if (event.isAutoRepeat || !currentItem) return
                        const top = currentItem.y - contentY
                        const shown = top + currentItem.height > 0 && top < height
                        positionViewAtIndex(currentIndex, ListView.Contain)
                        if (shown) action(currentItem)
                    }
                    Keys.onDeletePressed: event => act(event, item => item.remove())
                    Keys.onSpacePressed: event => act(event, item => item.tick())
                    Keys.onReturnPressed: event => act(event, item => item.tick())
                    Keys.onEnterPressed: event => act(event, item => item.tick())
                    Keys.onUpPressed: event => {
                        if (event.modifiers & Qt.ControlModifier) act(event, item => item.raise())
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
            opacity: Math.min(1, tackIn.value / 0.6)
            scale: 3 - 2 * tackIn.value ** 2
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
            property real lastY: NaN
            y: -1
            readonly property real strike: strikeOut.value
            readonly property bool focusedRow: ListView.isCurrentItem && list.activeFocus
            property string heading: ""
            Binding on heading {
                when: entry.index >= 0
                restoreMode: Binding.RestoreNone
                value: entry.modelData.isDone && (entry.index === 0 || Todos.done[entry.index - 1]?.done.slice(0, 10) !== entry.modelData.done.slice(0, 10))
                       ? root.dayName(entry.modelData.done.slice(0, 10)) : ""
            }
            width: list.width
            focus: ListView.isCurrentItem
            height: line.y + line.height
            Accessible.role: Accessible.CheckBox
            Accessible.name: modelData.text
            Accessible.description: root.detail(modelData)
            Accessible.checkable: true
            Accessible.checked: modelData.isDone
            Accessible.onPressAction: tick()
            function tick() { if (!ListView.delayRemove) Todos.toggle(modelData.id) }
            function raise() { if (!ListView.delayRemove && !modelData.isDone) Todos.moveToTop(modelData.id) }
            function remove() { if (!ListView.delayRemove) Todos.remove(modelData.id) }

            opacity: 1 - leave.value
            transform: Translate { y: slide.value }
            onYChanged: {
                const moved = lastY - y
                lastY = y
                if (isNaN(moved) || travel.running) return
                slide.value += moved
                slide.go(0, 180, Motion.outCubic)
            }

            ListView.onRemove: {
                ListView.delayRemove = true
                if (!modelData.isDone && Todos.done.some(item => item.id === modelData.id)) strikeOut.go(1, 260, Motion.outCubic)
                else leave.go(1, 220, Motion.linear)
            }
            Glide { id: slide }
            Glide { id: strikeOut; onArrived: leave.go(1, 220, Motion.linear) }
            Glide { id: leave; onArrived: entry.ListView.delayRemove = false }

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
