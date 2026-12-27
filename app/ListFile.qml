import Quickshell
import Quickshell.Io
import "todo.mjs" as Todo

Scope {
    id: root
    required property string name
    required property var parse
    required property var serialize
    property var items: []
    property var pending: []
    property bool ready: false
    property string error: ""
    property var deleted: null

    function save(next) {
        if (!ready) return false
        error = ""
        pending = next
        file.setText(serialize(next))
        return error === ""
    }
    function remove(id) {
        const index = items.findIndex(item => item.id === id)
        if (index < 0) return
        const item = items[index]
        if (save(Todo.remove(items, id))) deleted = { item, index }
    }
    function undoDelete() {
        if (deleted && save(Todo.putBack(items, deleted.item, deleted.index))) deleted = null
    }

    FileView {
        id: file
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/pinboard/" + root.name
        blockWrites: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.ready = true
            root.error = ""
            if (text() !== root.serialize(root.items)) root.items = root.parse(text())
        }
        onLoadFailed: error => {
            root.ready = error === FileViewError.FileNotFound
            root.items = []
            root.error = root.ready ? "" : "Couldn't read your list: " + FileViewError.toString(error)
        }
        onSaved: root.items = root.pending
        onSaveFailed: error => root.error = "Not saved: " + FileViewError.toString(error)
    }
}
