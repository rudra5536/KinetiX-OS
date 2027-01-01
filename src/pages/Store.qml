import QtQuick
import "../components"

Item {
    id: root

    property string fontName: ""

    property var games: []

    property int selected: 0

    property bool navigationFocused: false

    property bool loading: true
    property bool confirming: false
    property int confirmSelection: 0
    property int selectedAction: 0
    property string pendingRemoval: ""

    signal launchRequested(string gameId)

    function askRemoval(index) {

        if (!games[index])
            return

        selected = index
        pendingRemoval = games[index].id

        confirmSelection = 0
        confirming = true
    }

    function confirmRemoval() {

        if (confirmSelection === 1 &&
            pendingRemoval !== "") {

            request(
                "store-remove",
                {id: pendingRemoval}
            )
        }

        confirming = false
        pendingRemoval = ""
        selectedAction = 0
    }


    property string message: ""

    signal request(string operation, var data)
    signal navigationRequested()
    signal homeRequested()

    function formatSize(bytes) {
        if (bytes >= 1048576)
            return (bytes / 1048576).toFixed(1) + " MB"

        return Math.ceil(bytes / 1024) + " KB"
    }

    function refresh() {
        request("store-list", {})
    }


    function activate(index) {

        if (!games[index])
            return

        selected = index

        let game = games[index]

        if (game.state === "downloading") {

            request(
                "store-cancel",
                {id: game.id}
            )

            return
        }

        if (game.state === "downloaded") {

            if (selectedAction === 1)
                askRemoval(index)
            else
                launchRequested(game.id)

            return
        }

        request(
            "store-download",
            {id: game.id}
        )
    }


    function handleKey(k) {

        if (confirming) {

            if (k === "back") {
                confirming = false
                pendingRemoval = ""
                return
            }

            if (k === "left")
                confirmSelection = 0

            if (k === "right")
                confirmSelection = 1

            if (k === "ok")
                confirmRemoval()

            return
        }

        if (k === "back") {
            homeRequested()
            return
        }

        if (k === "up") {

            selectedAction = 0

            if (selected === 0)
                navigationRequested()
            else
                selected--
        }

        if (k === "down") {

            selectedAction = 0

            selected = Math.min(
                Math.max(0,games.length-1),
                selected+1
            )
        }

        if (games[selected] &&
            games[selected].state === "downloaded") {

            if (k === "left")
                selectedAction = 0

            if (k === "right")
                selectedAction = 1
        }

        if (k === "ok")
            activate(selected)
    }

    onVisibleChanged: {
        if (visible)
            refresh()
        else
            confirming = false
    }

    Timer {
        interval: 700
        running: root.visible
        repeat: true

        onTriggered: root.refresh()
    }

    Rectangle {
        anchors.fill: parent
        color: "#0C151F"
    }

    Text {
        x: 40
        y: 30

        text: "Store"

        font.family: root.fontName
        font.pixelSize: 34
        font.weight: Font.DemiBold

        color: "#FFFFFF"
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: 42
        y: 43

        text: root.loading
            ? ""
            : root.games.length + " games"

        font.family: root.fontName
        font.pixelSize: 17

        color: "#A5B5C6"
    }

    Rectangle {
        x: 40
        y: 87

        width: parent.width - 80
        height: 1

        color: "#344352"
    }

    ListView {
        id: catalog

        x: 36
        y: 112

        width: parent.width - 72
        height: parent.height - 145

        model: root.games

        currentIndex: root.selected

        clip: true
        spacing: 14

        boundsBehavior: Flickable.StopAtBounds

        onCurrentIndexChanged: {
            if (currentIndex >= 0)
                positionViewAtIndex(
                    currentIndex,
                    ListView.Contain
                )
        }

        delegate: Rectangle {

            id: product

            required property int index
            required property var modelData

            width: catalog.width
            height: 156

            radius: 6

            property bool active:
                root.selected === index &&
                !root.navigationFocused

            color: active
                ? "#1B2A3B"
                : "#111E2B"

            border.width: active ? 2 : 0
            border.color: "#F5F7FA"

            Image {
                x: 37
                y: 16
                width: 82
                height: 124
                sourceSize.width: 164
                fillMode: Image.PreserveAspectFit
                smooth: true
                readonly property string artKey: String(product.modelData.id)
                source: (artKey === "2048" || artKey === "mrboom")
                    ? "../assets/store/" + artKey + "/cover.png"
                    : "../assets/icons/gamepad-2.png"
            }

            Text {
                x: 166
                y: 23

                text: product.modelData.title

                font.family: root.fontName
                font.pixelSize: 26
                font.weight: Font.DemiBold

                color: "#FFFFFF"
            }

            Text {
                x: 166
                y: 64

                text: product.modelData.genre

                font.family: root.fontName
                font.pixelSize: 17

                color: "#A9BCCA"
            }

            Text {
                x: 166
                y: 99

                width: parent.width - 490

                text: product.modelData.state === "error"
                    ? product.modelData.error
                    : product.modelData.description

                textFormat: Text.PlainText

                font.family: root.fontName
                font.pixelSize: 16

                color: product.modelData.state === "error"
                    ? "#F28B82"
                    : "#B6C4D2"

                elide: Text.ElideRight
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 35

                y: 23

                text: root.formatSize(
                    product.modelData.size
                )

                font.family: root.fontName
                font.pixelSize: 16

                color: "#A7B6C7"
            }


            Row {
                anchors.right: parent.right
                anchors.rightMargin: 30

                y: 57
                spacing: 12

                Rectangle {
                    id: playDownload

                    width: product.modelData.state ===
                           "downloaded" ? 125 : 190

                    height: 48
                    radius: 5

                    color: primaryMouse.containsMouse
                        ? "#32BAF2"
                        : "#148DCA"

                    border.width:
                        product.active &&
                        root.selectedAction === 0
                        ? 2 : 0

                    border.color: "#FFFFFF"

                    Behavior on color {
                        ColorAnimation {
                            duration: 100
                        }
                    }

                    Text {
                        anchors.centerIn: parent

                        text: {
                            let state =
                                product.modelData.state

                            if (state === "downloaded")
                                return "Play"

                            if (state === "downloading")
                                return "Cancel"

                            if (state === "error")
                                return "Retry"

                            return "Download"
                        }

                        font.family: root.fontName
                        font.pixelSize: 18
                        font.weight: Font.DemiBold

                        color: "#FFFFFF"
                    }

                    MouseArea {
                        id: primaryMouse

                        anchors.fill: parent

                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        onClicked: {
                            root.selectedAction = 0
                            root.activate(product.index)
                        }
                    }
                }

                Rectangle {
                    visible: product.modelData.state ===
                             "downloaded"

                    width: 120
                    height: 48
                    radius: 5

                    color: removeMouse.containsMouse
                        ? "#A53B45"
                        : "#293747"

                    border.width:
                        product.active &&
                        root.selectedAction === 1
                        ? 2 : 0

                    border.color: "#FFFFFF"

                    Behavior on color {
                        ColorAnimation {
                            duration: 100
                        }
                    }

                    Text {
                        anchors.centerIn: parent

                        text: "Remove"

                        font.family: root.fontName
                        font.pixelSize: 17
                        font.weight: Font.Medium

                        color: "#FFFFFF"
                    }

                    MouseArea {
                        id: removeMouse

                        anchors.fill: parent

                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        onClicked: {
                            root.selectedAction = 1
                            root.askRemoval(product.index)
                        }
                    }
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 30

                y: 118

                width: 190
                height: 5
                radius: 3

                visible:
                    product.modelData.state === "downloading"

                color: "#34495C"

                Rectangle {
                    width: parent.width *
                           product.modelData.progress / 100

                    height: parent.height
                    radius: 3

                    color: "#42CEF5"
                }
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 30

                y: 127

                visible:
                    product.modelData.state === "downloading"

                text: product.modelData.progress + "%"

                font.family: root.fontName
                font.pixelSize: 14

                color: "#C0CBD6"
            }
        }
    }

    Text {
        anchors.centerIn: parent

        visible: root.games.length === 0

        text: root.loading
            ? "Loading games..."
            : "No games available"

        font.family: root.fontName
        font.pixelSize: 21

        color: "#A3B4C5"
    }


    Rectangle {
        anchors.fill: parent

        visible: root.confirming

        color: "#B8000000"

        MouseArea {
            anchors.fill: parent

            onClicked: root.handleKey("back")
        }

        Rectangle {
            anchors.centerIn: parent

            width: 520
            height: 230

            color: "#172331"
            radius: 8

            MouseArea {
                anchors.fill: parent
            }

            Text {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                y: 45

                text: "Remove game?"

                font.family: root.fontName
                font.pixelSize: 28
                font.weight: Font.DemiBold

                color: "#FFFFFF"
            }

            Row {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                y: 130
                spacing: 18

                Repeater {
                    model: ["Cancel", "Remove"]

                    Rectangle {
                        id: confirmButton

                        required property int index
                        required property string modelData

                        width: 185
                        height: 52
                        radius: 5

                        property bool selected:
                            root.confirmSelection === index

                        color: {
                            if (index === 0)
                                return selected
                                    ? "#43586F"
                                    : "#293747"

                            return selected
                                ? "#D44550"
                                : "#743039"
                        }

                        border.width: selected ? 2 : 0
                        border.color: "#FFFFFF"

                        Behavior on color {
                            ColorAnimation {
                                duration: 100
                            }
                        }

                        Text {
                            anchors.centerIn: parent

                            text: confirmButton.modelData

                            font.family: root.fontName
                            font.pixelSize: 18
                            font.weight: Font.DemiBold

                            color: "#FFFFFF"
                        }

                        MouseArea {
                            anchors.fill: parent

                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onEntered: {
                                root.confirmSelection =
                                    confirmButton.index
                            }

                            onClicked: {
                                root.confirmSelection =
                                    confirmButton.index

                                root.confirmRemoval()
                            }
                        }
                    }
                }
            }
        }
    }
}
