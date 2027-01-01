import QtQuick
import QtCore

Item {
    id: root

    property bool opened: false
    property bool reducedMotion: false

    property string fontName: ""

    property int selected: 0
    property bool performanceOpen: false

    property string systemStatus: ""
    property string storageName: ""
    property int freeStorage: 0

    property int brightness: preferences.brightness

    signal closeRequested()
    signal screenshotRequested()
    signal galleryRequested()
    signal switchRequested()
    signal powerRequested()
    signal restartRequested()

    Settings {
        id: preferences

        location: StandardPaths.writableLocation(
            StandardPaths.HomeLocation
        ) + "/.velocity-display.ini"

        property int brightness: 100
    }

    function setBrightness(value) {
        brightness = Math.max(
            20,
            Math.min(100, Math.round(value))
        )

        preferences.brightness = brightness
        preferences.sync()
    }

    function changeSelection(direction) {
        let available = [0,4,5,9,6,7,8]

        let pos = available.indexOf(selected)

        pos = (
            pos + direction + available.length
        ) % available.length

        selected = available[pos]
    }

    function activate(index) {
        selected = index

        switch(index) {
        case 4:
            performanceOpen = true
            break

        case 5:
            closeRequested()
            screenshotRequested()
            break


        case 9:
            closeRequested()
            galleryRequested()
            break

        case 6:
            closeRequested()
            switchRequested()
            break

        case 7:
            closeRequested()
            restartRequested()
            break

        case 8:
            closeRequested()
            powerRequested()
            break
        }
    }

    function handleKey(k) {
        if (performanceOpen) {
            if (k === "back" || k === "ok")
                performanceOpen = false
            return
        }

        if (k === "back") {
            closeRequested()
            return
        }

        if (k === "up")
            changeSelection(-1)

        if (k === "down")
            changeSelection(1)

        if (selected === 0) {
            if (k === "left")
                setBrightness(brightness - 5)

            if (k === "right")
                setBrightness(brightness + 5)
        }

        if (k === "ok")
            activate(selected)
    }

    onOpenedChanged: {
        if (opened) {
            selected = 0
            performanceOpen = false
        }
    }

    visible: opened || drawer.x < width
    enabled: opened

    Rectangle {
        anchors.fill: parent

        color: "#000000"
        opacity: root.opened ? 0.58 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: root.reducedMotion ? 0 : 180
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Rectangle {
        id: drawer

        width: 470
        height: parent.height

        x: root.opened
           ? root.width - width
           : root.width

        color: "#0D1722"

        Behavior on x {
            NumberAnimation {
                duration: root.reducedMotion ? 0 : 200
                easing.type: Easing.OutCubic
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        Rectangle {
            width: 1
            height: parent.height
            color: "#314252"
        }

        Text {
            x: 28
            y: 25

            text: root.performanceOpen
                ? "Performance"
                : "Quick access"

            font.family: root.fontName
            font.pixelSize: 29
            font.weight: Font.DemiBold

            color: "#FFFFFF"
        }

        Item {
            x: parent.width - 65
            y: 18
            width: 48
            height: 48

            QuickIcon {
                anchors.centerIn: parent
                icon: "close"
                width: 24
                height: 24
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                    if (root.performanceOpen)
                        root.performanceOpen = false
                    else
                        root.closeRequested()
                }
            }
        }

        Column {
            x: 20
            y: 88

            width: parent.width - 40
            spacing: 4

            visible: !root.performanceOpen

            // Brightness
            Rectangle {
                width: parent.width
                height: 88
                radius: 5

                color: root.selected === 0
                       ? "#202E3E"
                       : "transparent"

                border.width: root.selected === 0 ? 2 : 0
                border.color: "#FFFFFF"

                QuickIcon {
                    x: 16
                    y: 19
                    icon: "brightness"
                }

                Text {
                    x: 58
                    y: 15

                    text: "Brightness"

                    font.family: root.fontName
                    font.pixelSize: 19
                    font.weight: Font.Medium

                    color: "white"
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    y: 15

                    text: root.brightness + "%"

                    font.family: root.fontName
                    font.pixelSize: 18

                    color: "#FFFFFF"
                }

                Rectangle {
                    id: slider

                    x: 58
                    y: 57

                    width: parent.width - 81
                    height: 7

                    radius: 4
                    color: "#394857"

                    Rectangle {
                        width: parent.width *
                               root.brightness / 100

                        height: parent.height
                        radius: 4

                        color: "#39C6EE"
                    }

                    Rectangle {
                        x: parent.width *
                           root.brightness / 100 - 9

                        anchors.verticalCenter:
                            parent.verticalCenter

                        width: 18
                        height: 18
                        radius: 9

                        color: "#FFFFFF"
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.topMargin: -16
                        anchors.bottomMargin: -16

                        cursorShape: Qt.PointingHandCursor

                        onPressed: function(mouse) {
                            root.selected = 0

                            root.setBrightness(
                                mouse.x / width * 100
                            )
                        }

                        onPositionChanged: function(mouse) {
                            if (pressed)
                                root.setBrightness(
                                    mouse.x / width * 100
                                )
                        }
                    }
                }
            }

            // Hardware controls
            Repeater {
                model: [
                    {name:"Volume", icon:"volume"},
                    {name:"Wi-Fi", icon:"wifi"},
                    {name:"Bluetooth", icon:"bluetooth"}
                ]

                Rectangle {
                    required property var modelData

                    width: 430
                    height: 43

                    color: "transparent"
                    opacity: 0.45

                    QuickIcon {
                        x: 16
                        anchors.verticalCenter:
                            parent.verticalCenter

                        icon: modelData.icon
                    }

                    Text {
                        x: 58

                        anchors.verticalCenter:
                            parent.verticalCenter

                        text: modelData.name

                        font.family: root.fontName
                        font.pixelSize: 19

                        color: "white"
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 18

                        anchors.verticalCenter:
                            parent.verticalCenter

                        text: "Unavailable"

                        font.family: root.fontName
                        font.pixelSize: 15

                        color: "#B8C6D5"
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: "#344352"
            }

            Repeater {
                model: [
                    {
                        name:"Performance",
                        icon:"performance",
                        action:4
                    },
                    {
                        name:"Screenshot",
                        icon:"camera",
                        action:5
                    },
                    {
                        name:"Gallery",
                        icon:"images",
                        action:9
                    },
                    {
                        name:"Switch player",
                        icon:"user",
                        action:6
                    },
                    {
                        name:"Restart",
                        icon:"restart",
                        action:7
                    },
                    {
                        name:"Power off",
                        icon:"power",
                        action:8
                    }
                ]

                Rectangle {
                    id: option

                    required property var modelData

                    width: 430
                    height: 46

                    radius: 5

                    property bool active:
                        root.selected === modelData.action

                    color: active
                        ? "#202E3E"
                        : optionMouse.containsMouse
                            ? "#192634"
                            : "transparent"

                    border.width: active ? 2 : 0
                    border.color: "#FFFFFF"

                    Behavior on color {
                        ColorAnimation {
                            duration: root.reducedMotion ? 0 : 120
                        }
                    }

                    QuickIcon {
                        x: 16

                        anchors.verticalCenter:
                            parent.verticalCenter

                        icon: option.modelData.icon
                        visible: option.modelData.action !== 9

                    }


                    Image {
                        x: 16

                        anchors.verticalCenter:
                            parent.verticalCenter

                        width: 26
                        height: 26

                        visible: option.modelData.action === 9

                        source: "../assets/icons/images.png"

                        smooth: true
                    }

                    Text {
                        x: 58

                        anchors.verticalCenter:
                            parent.verticalCenter

                        text: option.modelData.name

                        font.family: root.fontName
                        font.pixelSize: 19
                        font.weight: Font.Medium

                        color: "#FFFFFF"
                    }

                    QuickIcon {
                        anchors.right: parent.right
                        anchors.rightMargin: 18

                        anchors.verticalCenter:
                            parent.verticalCenter

                        icon: "right"

                        width: 20
                        height: 20

                        visible: option.modelData.action === 4
                    }

                    MouseArea {
                        id: optionMouse

                        anchors.fill: parent
                        hoverEnabled: true

                        cursorShape: Qt.PointingHandCursor

                        onClicked: root.activate(
                            option.modelData.action
                        )
                    }
                }
            }
        }

        // Performance information
        Column {
            x: 30
            y: 100

            width: parent.width - 60

            spacing: 28

            visible: root.performanceOpen

            Repeater {
                model: [
                    {
                        label:"CPU cores",
                        value:root.systemStatus.match(
                            /([0-9]+)\s*CPU/
                        ) ? root.systemStatus.match(
                            /([0-9]+)\s*CPU/
                        )[1] : "—"
                    },
                    {
                        label:"Available memory",
                        value:root.systemStatus.match(
                            /([0-9]+)\s*MiB/
                        ) ? root.systemStatus.match(
                            /([0-9]+)\s*MiB/
                        )[1] + " MiB" : "—"
                    },
                    {
                        label:"Storage",
                        value:root.storageName
                    },
                    {
                        label:"Free space",
                        value:root.freeStorage + " MiB"
                    }
                ]

                Item {
                    required property var modelData

                    width: 410
                    height: 48

                    Text {
                        anchors.left: parent.left

                        text: modelData.label

                        font.family: root.fontName
                        font.pixelSize: 18

                        color: "#B6C4D2"
                    }

                    Text {
                        anchors.right: parent.right

                        text: modelData.value

                        font.family: root.fontName
                        font.pixelSize: 19
                        font.weight: Font.Medium

                        color: "#FFFFFF"
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom

                        width: parent.width
                        height: 1

                        color: "#344352"
                    }
                }
            }
        }

        Row {
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 24

            anchors.right: parent.right
            anchors.rightMargin: 28

            spacing: 10

            Rectangle {
                width: 24
                height: 24
                radius: 12

                color: "white"

                Text {
                    anchors.centerIn: parent

                    text: "B"

                    font.family: root.fontName
                    font.pixelSize: 15
                    font.bold: true

                    color: "#101820"
                }
            }

            Text {
                anchors.verticalCenter:
                    parent.verticalCenter

                text: root.performanceOpen
                      ? "Back" : "Close"

                font.family: root.fontName
                font.pixelSize: 17

                color: "white"
            }
        }
    }
}
