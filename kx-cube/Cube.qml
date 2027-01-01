import QtQuick

Window {
    id: demo
    width: 1280
    height: 720
    visible: true
    color: "#0c141e"
    title: "KinetiX 3D"
    property string path: "file:///run/graphics/tmp/runtime/"
    property string renderer: "Initializing Mesa…"
    property string rate: "—"
    property int lastFrame: 0
    property bool pending: false
    property double lastUpdate: Date.now()
    property bool stalled: false
    FontLoader { id: sans; source: "fonts/KinetiXSans-Regular.ttf" }
    FontLoader { id: bold; source: "fonts/KinetiXSans-Bold.ttf" }
    Shortcut { sequence: "Escape"; onActivated: Qt.quit() }
    Shortcut { sequence: "F8"; onActivated: Qt.quit() }
    Timer {
        interval: 40; running: true; repeat: true
        onTriggered: {
            demo.stalled = Date.now() - demo.lastUpdate > 8000
            if (demo.pending) return
            demo.pending = true
            let req = new XMLHttpRequest()
            req.onreadystatechange = function() {
                if (req.readyState !== 4) return
                demo.pending = false
                let values = req.responseText.split("\n")
                let n = Number(values[0])
                if (!n || n === demo.lastFrame || values.length < 3) return
                demo.lastFrame = n
                demo.lastUpdate = Date.now()
                demo.renderer = values[2]
                demo.rate = Number(values[1]) > 0 ? values[1] : "—"
                frame.source = ""
                frame.source = demo.path + (n % 2) + ".bmp"
            }
            req.open("GET", demo.path + "info.txt")
            req.send()
        }
    }
    Text {
        x: 42; y: 32; text: "KinetiX   /   3D"
        font.family: bold.name; font.pixelSize: 26; color: "white"
    }
    Text {
        anchors.right: parent.right; anchors.rightMargin: 42; y: 35
        text: demo.stalled ? "Paused" : demo.rate + "   render FPS"
        color: "#30c5f4"; font.pixelSize: 21; font.family: sans.name
    }
    Image {
        id: frame; anchors.centerIn: parent; cache: false
        width: Math.min(520, parent.height * 0.72, parent.width * 0.78)
        height: width; smooth: true
    }
    Text {
        anchors.centerIn: parent; visible: frame.status !== Image.Ready || demo.stalled
        text: demo.stalled ? "No new frames. Check the boot log." : "Starting OpenGL…"
        color: "white"; font.pixelSize: 20
    }
    Text {
        anchors.left: parent.left; anchors.leftMargin: 42
        anchors.bottom: parent.bottom; anchors.bottomMargin: 39
        text: demo.renderer; color: "#a8b8c9"
        font.family: sans.name; font.pixelSize: 17
    }
    Rectangle {
        anchors.right: parent.right; anchors.rightMargin: 42
        anchors.bottom: parent.bottom; anchors.bottomMargin: 24
        radius: 6; width: 154; height: 48
        color: back.containsMouse ? "#365065" : "#1d2d3d"
        Text { anchors.centerIn: parent; color: "white"; text: "Esc    Return"; font.pixelSize: 17 }
        MouseArea { id: back; anchors.fill: parent; hoverEnabled: true; onClicked: Qt.quit() }
    }
}
