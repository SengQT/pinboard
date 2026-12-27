//@ pragma Env QT_QUICK_BACKEND=software
import Quickshell
import Quickshell.Io

ShellRoot {
    IpcHandler {
        target: "theme"
        function reload(): void { Theme.reload() }
    }
    IpcHandler {
        target: "note"
        function toggle(): void { note.toggleHidden() }
        function welcome(): void { note.open = false; note.pin() }
    }
    StickyNote { id: note }
}
