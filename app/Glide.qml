import QtQuick
import Quickshell

Timer {
    id: root
    property real value: 0
    property real from: 0
    property real to: 0
    property int duration: 1
    property var curve
    property ElapsedTimer clock: ElapsedTimer {}
    signal arrived()

    interval: Math.floor(1000 / Settings.fps)
    repeat: true
    function go(target, milliseconds, shape) {
        from = value
        to = target
        duration = milliseconds
        curve = shape
        clock.restart()
        start()
    }
    onTriggered: {
        const progress = Math.min(1, clock.elapsedMs() / duration)
        value = progress === 1 ? to : from + (to - from) * curve(progress)
        if (progress < 1) return
        stop()
        arrived()
    }
}
