pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "todo.mjs" as Todo

Singleton {
    id: root
    property alias items: file.items
    property alias ready: file.ready
    property alias error: file.error
    property alias deleted: file.deleted
    signal exported()
    readonly property var open: Todo.openItems(items)
    readonly property var done: Todo.doneItems(items)

    function now() { return Qt.formatDateTime(new Date(), "yyyy-MM-ddTHH:mm") }
    function reread() { file.reread() }
    function add(text) { return file.save(items => Todo.add(items, text, now())) }
    function toggle(id) { return file.save(items => Todo.toggle(items, id, now())) }
    function moveToTop(id) { return file.save(items => Todo.moveToTop(items, id)) }

    function remove(id) { file.remove(id) }
    function undoDelete() { file.undoDelete() }
    function exportSheet() {
        if (exporter.running) return
        error = ""
        exporter.stdinEnabled = true
        exporter.running = true
    }

    ListFile {
        id: file
        path: "pinboard/todo.txt"
        parse: Todo.parse
        serialize: Todo.serialize
    }
    Process {
        id: exporter
        command: [Quickshell.shellPath("scripts/export-todo.py")]
        onStarted: {
            write(JSON.stringify(root.items))
            stdinEnabled = false
        }
        stdout: StdioCollector { id: savedPath }
        stderr: StdioCollector { id: exportError }
        onExited: code => {
            if (code !== 0) {
                root.error = "Not exported: " + (exportError.text.trim().split("\n").pop() || "exit code " + code)
                return
            }
            const path = savedPath.text.trim()
            Quickshell.execDetached(["notify-send", "To-do list exported", path])
            Quickshell.execDetached(["env", "-u", "MALLOC_CONF", "xdg-open", path])
            root.exported()
        }
    }
}
