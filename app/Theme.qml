pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string dir: Quickshell.env("HOME") + "/.config/sakura-themes/current/"
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"
    readonly property string textFont: "Adwaita Sans"
    readonly property var roles: ["mist", "steel", "slate", "sakura", "sakuraDk", "accentText", "sun"]

    property color mist: "#f2f2f0"
    property color steel: "#5e7181"
    property color slate: "#3d495b"
    property color sakura: "#f4a7b9"
    property color sakuraDk: "#d05474"
    property color accentText: "#a34660"
    property color sun: "#c7543a"
    property real radius: 14

    function glyph(code) { return String.fromCodePoint(code) }
    function reload() {
        colors.reload()
        shape.reload()
    }

    FileView {
        id: colors
        path: root.dir + "colors.css"
        printErrors: false
        onLoaded: {
            for (const line of text().split("\n")) {
                const [, name, value] = /^@define-color\s+([\w-]+)\s+([^;]+);/.exec(line) ?? []
                if (!name) continue
                const role = name.replace(/-(\w)/g, (_, letter) => letter.toUpperCase())
                if (root.roles.includes(role)) root[role] = value
            }
        }
    }
    FileView {
        id: shape
        path: root.dir + "bar.json"
        printErrors: false
        onLoaded: root.radius = JSON.parse(text()).radius ?? 14
    }
}
