pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "motion.mjs" as Motion

Singleton {
    id: root
    property int fps: Motion.defaultFps

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/pinboard/config.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.fps = Motion.readFps(text())
            } catch (error) {
                root.fps = Motion.defaultFps
                console.warn("config.json not used, running at " + root.fps + " fps: " + error.message)
            }
        }
        onLoadFailed: error => {
            root.fps = Motion.defaultFps
            if (error !== FileViewError.FileNotFound) console.warn("Couldn't read config.json: " + FileViewError.toString(error))
        }
    }
}
