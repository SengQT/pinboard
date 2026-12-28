import Quickshell
import Quickshell.Io

Scope {
    id: root
    required property string path
    required property var parse
    required property var serialize
    property var items: []
    property var deleted: []
    property bool ready: false
    property string error: ""
    property string loaded: ""

    function reread() {
        file.reload()
        file.waitForJob()
    }
    function save(change) {
        reread()
        if (!ready) return false
        const next = change(items)
        const text = serialize(next)
        file.failure = ""
        file.setText(text)
        const failure = file.failure
        if (failure === "") {
            items = next
            loaded = text
        }
        reread()
        if (failure === "" && file.text() === text) return true
        error = "Not saved: " + (failure || "the file did not change")
        return false
    }
    function remove(id) {
        let gone = null
        const saved = save(items => {
            const index = items.findIndex(item => item.id === id)
            if (index >= 0) gone = { item: items[index], index }
            return items.filter(item => item.id !== id)
        })
        if (saved && gone) deleted = [...deleted, gone]
    }
    function undoDelete() {
        const last = deleted[deleted.length - 1]
        if (last && save(items => [...items.slice(0, last.index), last.item, ...items.slice(last.index)])) deleted = deleted.slice(0, -1)
    }

    FileView {
        id: file
        property string failure: ""
        path: (Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/" + root.path
        blockWrites: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            if (text() !== root.loaded) {
                root.items = root.parse(text())
                root.loaded = text()
            }
            root.ready = true
            root.error = ""
        }
        onLoadFailed: error => {
            root.ready = error === FileViewError.FileNotFound
            root.items = []
            root.loaded = ""
            root.error = root.ready ? "" : "Couldn't read your list: " + FileViewError.toString(error)
        }
        onSaveFailed: error => failure = FileViewError.toString(error)
    }
}
