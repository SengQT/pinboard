import QtQuick
import Quickshell
import "motion.mjs" as Motion

ShellRoot {
    Glide {
        id: glide
        property int steps: 0
        onValueChanged: steps++
        onArrived: {
            console.log("fps " + Settings.fps + " steps " + steps)
            Qt.quit()
        }
        Component.onCompleted: go(1, 900, Motion.outCubic)
    }
}
