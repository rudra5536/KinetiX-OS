import QtQuick
import QtCore

Item {
    id: hud

    z: 999999

    anchors.fill: parent

    property int level: preferences.level

    property int frameCounter: 0
    property double lastSample: Date.now()

    property real fps: -1
    property real frameTime: -1

    property var metrics: ({})
    property var history: []

    property bool requestBusy: false
    property var pendingRequest: null
    property double lastMetrics: 0

    property bool showCore: false

    Settings {
        id: preferences

        location: StandardPaths.writableLocation(
            StandardPaths.HomeLocation
        ) + "/.velocity-performance-v2.ini"

        property int level: 0
    }

    FontLoader {
        id: hudFont

        source: "file:///run/kinetix/fonts/KinetiXSans-Medium.ttf"
    }

    function cycle() {

        level = (level + 1) % 4

        preferences.level = level
        preferences.sync()

        frameCounter = 0
        lastSample = Date.now()

        fps = -1
        frameTime = -1
        history = []

        if (level >= 2)
            fetchMetrics()
    }

    function metric(value, suffix) {

        if (value === undefined || value === null)
            return "—"

        return value + suffix
    }

    function fetchMetrics() {

        if (requestBusy || level < 2)
            return

        requestBusy = true

        let req = new XMLHttpRequest()

        pendingRequest = req

        req.open(
            "GET",
            "http://127.0.0.1:47832/metrics"
        )

        req.onreadystatechange = function() {

            if (req.readyState !== 4)
                return

            requestBusy = false
            pendingRequest = null

            if (req.status !== 200)
                return

            try {

                let data = JSON.parse(
                    req.responseText
                )

                if (data.timestamp &&
                    Math.abs(
                        Date.now() / 1000 -
                        data.timestamp
                    ) < 5) {

                    hud.metrics = data
                    hud.lastMetrics = Date.now()
                }

            } catch(e) {
                hud.metrics = {}
            }
        }

        req.send()
    }

    Shortcut {
        sequence: "F6"
        context: Qt.ApplicationShortcut
        autoRepeat: false

        onActivated: hud.cycle()
    }

    // Actual presentation events from the Qt window.

    Connections {

        target: hud.Window.window

        function onFrameSwapped() {

            if (hud.level > 0)
                hud.frameCounter++
        }
    }

    Timer {
        interval: 1000
        running: hud.level > 0
        repeat: true

        onTriggered: {

            let now = Date.now()
            let elapsed = now - hud.lastSample

            if (elapsed <= 0)
                return

            let count = hud.frameCounter

            hud.fps = count * 1000 / elapsed

            hud.frameTime = count > 0
                ? elapsed / count : -1

            hud.frameCounter = 0
            hud.lastSample = now

            if (hud.level >= 2) {

                if (now - hud.lastMetrics > 5000) {
                    hud.metrics = {}

                    if (hud.pendingRequest)
                        hud.pendingRequest.abort()

                    hud.requestBusy = false
                }

                hud.fetchMetrics()
            }

            if (hud.level === 3) {

                let values = hud.history.slice()

                values.push(hud.fps)

                if (values.length > 45)
                    values.shift()

                hud.history = values

                graph.requestPaint()
            }
        }
    }

    Rectangle {
        id: panel

        visible: hud.level !== 0

        x: 20
        y: 18

        width: hud.level === 1
            ? 115
            : hud.level === 2
                ? 450 : 300

        height: hud.level < 3
            ? 43
            : hud.showCore ? 245 : 216

        radius: 6

        color: "#D9090D12"

        border.width: 1
        border.color: "#26313D"

        // Compact mode

        Row {
            visible: hud.level < 3

            anchors.verticalCenter:
                parent.verticalCenter

            x: 15
            spacing: 24

            Row {
                spacing: 9

                Text {
                    text: "FPS"

                    font.family: hudFont.name
                    font.pixelSize: 16

                    color: "#B5C0CB"
                }

                Text {
                    text: hud.fps < 0
                        ? "—"
                        : Math.round(hud.fps)

                    font.family: hudFont.name
                    font.pixelSize: 17

                    color: "#76E3A4"
                }
            }

            Row {
                visible: hud.level >= 2
                spacing: 9

                Text {
                    text: "CPU"

                    font.family: hudFont.name
                    font.pixelSize: 16

                    color: "#B5C0CB"
                }

                Text {
                    text: hud.metric(
                        hud.metrics.cpu,
                        "%"
                    )

                    font.family: hudFont.name
                    font.pixelSize: 17

                    color: "#69CEFF"
                }
            }

            Row {
                visible: hud.level >= 2
                spacing: 9

                Text {
                    text: "RAM"

                    font.family: hudFont.name
                    font.pixelSize: 16

                    color: "#B5C0CB"
                }

                Text {
                    text: hud.metric(
                        hud.metrics.ramUsed,
                        " MiB"
                    )

                    font.family: hudFont.name
                    font.pixelSize: 17

                    color: "#D3B4FF"
                }
            }
        }

        // Detailed mode

        Column {
            visible: hud.level === 3

            x: 16
            y: 13

            spacing: 8

            Repeater {

                model: [
                    {
                        label: "Display FPS",
                        value: hud.fps < 0
                            ? "—"
                            : hud.fps.toFixed(1),
                        tint: "#76E3A4",
                        enabled: true
                    },
                    {
                        label: "Core FPS",
                        value: hud.metric(
                            hud.metrics.coreFps,
                            ""
                        ),
                        tint: "#92EACB",
                        enabled: hud.showCore
                    },
                    {
                        label: "Frame interval",
                        value: hud.frameTime < 0
                            ? "—"
                            : hud.frameTime.toFixed(1)
                              + " ms",
                        tint: "#FFFFFF",
                        enabled: true
                    },
                    {
                        label: "CPU",
                        value: hud.metric(
                            hud.metrics.cpu,
                            "%"
                        ),
                        tint: "#69CEFF",
                        enabled: true
                    },
                    {
                        label: "RAM",
                        value: hud.metric(
                            hud.metrics.ramUsed,
                            " MiB"
                        ),
                        tint: "#D3B4FF",
                        enabled: true
                    },
                    {
                        label: "Memory usage",
                        value: hud.metric(
                            hud.metrics.ramPercent,
                            "%"
                        ),
                        tint: "#D3B4FF",
                        enabled: true
                    }
                ]

                Item {

                    required property var modelData

                    visible: modelData.enabled

                    width: 268
                    height: 20

                    Text {
                        anchors.left: parent.left

                        text: modelData.label

                        font.family: hudFont.name
                        font.pixelSize: 16

                        color: "#C2CED9"
                    }

                    Text {
                        anchors.right: parent.right

                        text: modelData.value

                        font.family: hudFont.name
                        font.pixelSize: 16

                        color: modelData.tint
                    }
                }
            }

            Rectangle {
                width: 268
                height: 1

                color: "#34404C"
            }

            Canvas {
                id: graph

                width: 268
                height: 43

                onPaint: {

                    let c = getContext("2d")

                    c.clearRect(
                        0,0,width,height
                    )

                    let values = hud.history

                    if (values.length < 2)
                        return

                    let maximum = 60

                    for (let i=0; i<values.length; i++)
                        maximum = Math.max(
                            maximum,
                            values[i]
                        )

                    c.lineWidth = 1
                    c.strokeStyle = "#263541"

                    c.beginPath()

                    c.moveTo(0,height/2)
                    c.lineTo(width,height/2)

                    c.stroke()

                    c.beginPath()

                    c.lineWidth = 1.8

                    c.strokeStyle = "#76E3A4"
                    c.lineJoin = "round"

                    for (let i=0; i<values.length; i++) {

                        let x = i * width / 44

                        let y = height - 3 -
                            (values[i] / maximum)
                            * (height - 6)

                        if (i === 0)
                            c.moveTo(x,y)
                        else
                            c.lineTo(x,y)
                    }

                    c.stroke()
                }
            }
        }
    }
}
