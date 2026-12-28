import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root
    property string folder: Quickshell.env("T") + "/data/pinboard"
    property var steps: [
        () => {
            check("first save", Todos.add("one") && Todos.items.length === 1)
            run("echo '2026-12-27 from an editor' >> $F/todo.txt")
        },
        () => {
            check("outside edit after the very first save is kept", Todos.add("two") && texts() === "one,from an editor,two")
            Todos.remove(Todos.items[0].id)
            Todos.remove(Todos.items[0].id)
            check("two deletes", texts() === "two")
            Todos.undoDelete()
            Todos.undoDelete()
            check("both come back in place", texts() === "one,from an editor,two" && Todos.deleted.length === 0)
            run("chmod 500 $F")
        },
        () => {
            check("failed save says so", !Todos.add("lost?") && Todos.error !== "")
            check("trying again still says so", !Todos.add("lost?") && Todos.error !== "")
            check("failed save changes nothing", texts() === "one,from an editor,two")
            run("chmod 700 $F")
        },
        () => {
            check("works again", Todos.add("lost?") && Todos.error === "" && texts() === "one,from an editor,two,lost?")
            run("printf 'a\\342\\200\\250b\\nold\\rmac\\n' > $F/todo.txt")
        },
        () => {
            check("odd characters keep every line", Todos.items.length === 3 && Todos.add("new") && Todos.items.length === 4)
            run("rm $F/todo.txt; mkdir $F/todo.txt")
        },
        () => {
            check("an unreadable list is never written", !Todos.add("x") && Todos.error !== "" && !Todos.ready)
            run("rmdir $F/todo.txt; for i in 1 2 3 4 5; do echo \"x 2026-12-27 2026-12-27 $i\"; done > $F/todo.txt")
        },
        () => {
            check("equal times stay in order", Todos.add("z") && Todos.done.map(item => item.text).join("") === "54321")
            run("printf 'by hand\\n\\nother\\n' > $F/todo.txt; sleep 0.3")
        },
        () => {
            Todos.remove(Todos.items[0].id)
            check("first delete after an edit by hand works", texts() === "other")
            console.log(failed ? "saving: FAILED" : "saving: ok")
            Qt.quit()
        }
    ]
    property bool failed: false

    function texts() { return Todos.items.map(item => item.text).join() }
    function check(name, passed) {
        if (passed) return
        failed = true
        console.log("FAIL:", name, "| list:", texts(), "| error:", Todos.error)
    }
    function run(command) {
        shell.command = ["sh", "-c", "F=" + folder + "; " + command]
        shell.running = true
    }
    function next() {
        const step = steps[0]
        steps = steps.slice(1)
        step()
    }

    Process { id: shell; onExited: root.next() }
    Connections {
        target: Todos
        function onReadyChanged() { if (Todos.ready && root.steps.length === 8) root.next() }
    }
    Component.onCompleted: if (Todos.ready) next()
}
