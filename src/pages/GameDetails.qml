import QtQuick
import "../components"

Item {
    id: root

    property var game: null
    property string fontName: ""

    property int selectedAction: 0
    property bool showInformation: false

    signal backRequested()
    signal playRequested(var selectedGame)
    signal favoriteRequested(var selectedGame)

    readonly property color primary: "#FFFFFF"
    readonly property color secondary: "#B4C2D2"
    readonly property color divider: "#354353"

    function field(name) {
        return game && game[name] ? String(game[name]) : ""
    }

    function activate(index) {
        if (!game)
            return

        selectedAction = index

        if (index === 0)
            playRequested(game)

        if (index === 1)
            showInformation = true

        if (index === 2)
            favoriteRequested(game)
    }

    function handleKey(k) {
        if (showInformation) {
            if (k === "back" || k === "ok")
                showInformation = false
            return
        }

        if (k === "back") {
            backRequested()
            return
        }

        if (k === "left")
            selectedAction = Math.max(0, selectedAction - 1)

        if (k === "right")
            selectedAction = Math.min(2, selectedAction + 1)

        if (k === "ok")
            activate(selectedAction)
    }

    onVisibleChanged: {
        if (visible) {
            selectedAction = 0
            showInformation = false
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#0C151F"
    }

    // Cinematic hero artwork
    Item {
        id: hero

        width: parent.width
        height: parent.height * 0.76

        clip: true

        Image {
            id: heroArtwork

            anchors.fill: parent

            source: root.field("hero")
                    || "../assets/Fjord.png"

            fillMode: Image.PreserveAspectCrop

            asynchronous: true
            smooth: true

            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 260
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Left-side contrast
        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: "#EB07111C"
                }

                GradientStop {
                    position: 0.3
                    color: "#B008121D"
                }

                GradientStop {
                    position: 0.65
                    color: "#2508111C"
                }

                GradientStop {
                    position: 1
                    color: "#0008111C"
                }
            }
        }

        // Bottom fade
        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                GradientStop {
                    position: 0
                    color: "#000C151F"
                }

                GradientStop {
                    position: 0.65
                    color: "#000C151F"
                }

                GradientStop {
                    position: 1
                    color: "#E80C151F"
                }
            }
        }

        // Official game logo
        Image {
            id: gameLogo

            x: 58
            y: 92

            width: 520
            height: 130

            source: root.field("logo")

            visible: status === Image.Ready

            fillMode: Image.PreserveAspectFit

            horizontalAlignment: Image.AlignLeft
            verticalAlignment: Image.AlignBottom

            asynchronous: true
            smooth: true
        }

        // Title fallback
        Text {
            x: 58
            y: 100

            width: 610
            height: 120

            visible: gameLogo.status !== Image.Ready

            text: root.field("title")
            textFormat: Text.PlainText

            font.family: root.fontName
            font.pixelSize: 60
            font.weight: Font.DemiBold

            minimumPixelSize: 28
            fontSizeMode: Text.Fit

            verticalAlignment: Text.AlignBottom

            maximumLineCount: 2
            wrapMode: Text.WordWrap

            color: root.primary
        }

        Text {
            x: 60
            y: 244

            width: 620

            text: [
                root.field("genre"),
                root.field("mode")
            ].filter(function(value) {
                return value.length > 0
            }).join("   ·   ")

            textFormat: Text.PlainText

            font.family: root.fontName
            font.pixelSize: 21
            font.weight: Font.Medium

            color: root.secondary

            elide: Text.ElideRight
        }

        // Action row
        Row {
            x: 58
            y: 310

            spacing: 14

            Rectangle {
                id: playButton

                width: 208
                height: 62

                radius: 5

                color: playMouse.containsMouse
                    ? "#26B6F4"
                    : "#149FE1"

                border.width:
                    root.selectedAction === 0 ? 3 : 0

                border.color: "#FFFFFF"

                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 15

                    GameActionIcon {
                        anchors.verticalCenter:
                            parent.verticalCenter

                        icon: "play"

                        width: 24
                        height: 24
                    }

                    Text {
                        text: "Play"

                        color: "#FFFFFF"

                        font.family: root.fontName
                        font.pixelSize: 25
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    id: playMouse

                    anchors.fill: parent
                    hoverEnabled: true

                    cursorShape: Qt.PointingHandCursor

                    onClicked: root.activate(0)
                }
            }

            Repeater {
                model: ["settings", "heart"]

                Rectangle {
                    id: actionButton

                    required property int index
                    required property string modelData

                    width: 62
                    height: 62

                    radius: 5

                    color: actionMouse.containsMouse
                        ? "#CA304154"
                        : "#A0101B28"

                    border.width:
                        root.selectedAction === index + 1
                        ? 3 : 1

                    border.color:
                        root.selectedAction === index + 1
                        ? "#FFFFFF" : "#65778A"

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }

                    GameActionIcon {
                        anchors.centerIn: parent

                        width: 27
                        height: 27

                        icon: actionButton.modelData

                        filled: actionButton.index === 1 &&
                                root.game !== null &&
                                root.game.favorite === true
                    }

                    MouseArea {
                        id: actionMouse

                        anchors.fill: parent
                        hoverEnabled: true

                        cursorShape: Qt.PointingHandCursor

                        onClicked: root.activate(
                            actionButton.index + 1
                        )
                    }
                }
            }
        }
    }

    // Game metadata
    Rectangle {
        id: metadata

        anchors.top: hero.bottom

        width: parent.width
        height: parent.height - hero.height

        color: "#0C151F"

        Rectangle {
            width: parent.width
            height: 1
            color: root.divider
        }

        Row {
            x: 44
            y: 25

            spacing: 45

            Repeater {
                model: [
                    {
                        label: "Developer",
                        value: root.field("developer")
                    },
                    {
                        label: "Version",
                        value: root.field("version")
                    },
                    {
                        label: "Installation",
                        value: root.game &&
                               root.game.installed
                               ? "Installed" : ""
                    }
                ].filter(function(item) {
                    return item.value.length > 0
                })

                Column {
                    required property var modelData

                    width: 325
                    spacing: 7

                    Text {
                        text: modelData.label

                        font.family: root.fontName
                        font.pixelSize: 16

                        color: root.secondary
                    }

                    Text {
                        width: parent.width

                        text: modelData.value
                        textFormat: Text.PlainText

                        font.family: root.fontName
                        font.pixelSize: 21
                        font.weight: Font.Medium

                        color: root.primary

                        elide: Text.ElideRight
                    }
                }
            }
        }

        Text {
            x: 44
            y: 100

            width: parent.width - 88

            text: root.field("description")
            textFormat: Text.PlainText

            visible: text.length > 0

            font.family: root.fontName
            font.pixelSize: 17

            color: root.secondary

            maximumLineCount: 1
            elide: Text.ElideRight
        }
    }

    // Game information overlay
    Rectangle {
        visible: root.showInformation

        anchors.fill: parent
        color: "#AD000000"

        MouseArea {
            anchors.fill: parent
            onClicked: root.showInformation = false
        }

        Rectangle {
            anchors.centerIn: parent

            width: 650
            height: 350

            radius: 8
            color: "#152231"

            MouseArea {
                anchors.fill: parent
            }

            Column {
                x: 35
                y: 35

                spacing: 22

                Text {
                    width: 580

                    text: root.field("title")
                    textFormat: Text.PlainText

                    font.family: root.fontName
                    font.pixelSize: 29
                    font.weight: Font.DemiBold

                    color: root.primary
                    elide: Text.ElideRight
                }

                Text {
                    width: 580

                    text: root.field("description")
                    textFormat: Text.PlainText

                    font.family: root.fontName
                    font.pixelSize: 18

                    color: root.secondary

                    wrapMode: Text.WordWrap
                    maximumLineCount: 6
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 25
                anchors.right: parent.right
                anchors.rightMargin: 30

                width: 120
                height: 45

                radius: 4
                color: "#2A4055"

                Text {
                    anchors.centerIn: parent

                    text: "Close"

                    font.family: root.fontName
                    font.pixelSize: 18

                    color: root.primary
                }

                MouseArea {
                    anchors.fill: parent

                    cursorShape: Qt.PointingHandCursor

                    onClicked: root.showInformation = false
                }
            }
        }
    }
}
