import QtQuick
import Quickshell

ShellRoot {
    id: root
    property bool failed: false
    property Item list: null
    property var steps: [
        () => {
            note.open = true
            list = find(note.contentItem, item => item.highlightMoveDuration !== undefined)
        },
        () => {
            check("all rows shown", rows().length === 4)
            const first = rows()[0]
            Todos.moveToTop(Todos.open[2].id)
            list.forceLayout()
            check("the first row slides too", first.y > 0 && first.mapToItem(list.contentItem, 0, 0).y < first.y)
        },
        () => {
            check("third task is on top", settled("three,one,two,four"))
            Todos.moveToTop(Todos.open[2].id)
            Todos.moveToTop(Todos.open[2].id)
        },
        () => {
            Todos.remove(Todos.open[0].id)
        },
        () => {
            check("deleted row is gone and the rest closed the gap", settled("two,three,four"))
            Todos.undoDelete()
        },
        () => {
            check("undo puts the row back", settled("one,two,three,four"))
            Todos.toggle(Todos.open[1].id)
        },
        () => {
            check("ticked row leaves", settled("one,three,four"))
            Todos.moveToTop(Todos.open[2].id)
            const moved = rows().find(row => row.modelData.text === "one")
            list.forceLayout()
            check("other rows slide instead of jumping", moved.mapToItem(list.contentItem, 0, 0).y < moved.y)
        },
        () => {
            check("moved row is on top", settled("four,one,three"))
            note.open = false
        },
        () => {
            note.toggleHidden()
            note.open = true
        },
        () => note.open = false,
        () => {
            check("opening while it hides brings it back", !note.hidden && find(note.contentItem, item => item.shownLift !== undefined).y > 0)
            note.open = true
            for (let n = 0; n < 40; n++) Todos.add("long " + n)
            for (const item of Todos.open.slice(1, 4)) Todos.toggle(item.id)
        },
        () => {
            list.positionViewAtEnd()
            const before = Todos.open.length
            list.act({ isAutoRepeat: false }, item => item.tick())
            check("a key does not change a row out of sight", Todos.open.length === before)
            check("it shows that row first", list.contentY <= list.currentItem.y)
            list.act({ isAutoRepeat: false }, item => item.tick())
            check("the next press ticks it", Todos.open.length === before - 1)
            note.history = true
        },
        () => {
            const heading = rows()[2].heading
            const leaving = rows()[2]
            Todos.toggle(leaving.modelData.id)
            list.forceLayout()
            check("a leaving row gets no new date heading", heading === "" && leaving.heading === "")
            console.log(failed ? "note: FAILED" : "note: ok")
            Qt.quit()
        }
    ]

    function find(item, matches) {
        if (matches(item)) return item
        for (const child of item.children) {
            const found = find(child, matches)
            if (found) return found
        }
        return null
    }
    function rows() {
        return list.contentItem.children.filter(item => item.modelData !== undefined).sort((a, b) => a.y - b.y)
    }
    function settled(texts) {
        const shown = rows()
        return shown.map(row => row.modelData.text).join() === texts
            && shown.every((row, index) => row.opacity === 1 && row.mapToItem(list.contentItem, 0, 0).y === row.y
                && (index === 0 || row.y === shown[index - 1].y + shown[index - 1].height))
    }
    function check(name, passed) {
        if (passed) return
        failed = true
        console.log("FAIL:", name, "| rows:", rows().map(row => row.modelData.text + " " + row.y + " " + row.opacity).join(", "))
    }

    StickyNote { id: note }
    Timer {
        interval: 750
        running: Todos.ready
        repeat: true
        onTriggered: {
            const step = root.steps[0]
            root.steps = root.steps.slice(1)
            step()
        }
    }
}
