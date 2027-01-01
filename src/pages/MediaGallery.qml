import QtQuick
import "../components"

Rectangle {
    id: root

    property string fontName: ""

    property var items: []

    property int selectedIndex: 0
    property int confirmIndex: 0

    property bool viewer: false
    property bool confirming: false
    property bool trashMode: false

    property bool loading: false
    property bool hideControls: false

    property string errorText: ""

    readonly property var current:
        selectedIndex >= 0 &&
        selectedIndex < items.length
        ? items[selectedIndex] : null

    signal closeRequested()
    signal request(string operation, var data)

    color: "#0C141E"

    function refresh() {
        loading = true
        errorText = ""

        request(
            "gallery-list",
            {trash: trashMode}
        )
    }

    function receive(data) {
        loading = false

        if (data.error) {
            errorText = data.error
            return
        }

        items = data.items || []

        selectedIndex = Math.max(
            0,
            Math.min(
                selectedIndex,
                items.length - 1
            )
        )

        if (!items.length)
            viewer = false
    }

    function formatDate(timestamp) {

        if (!timestamp)
            return ""

        return Qt.formatDateTime(
            new Date(timestamp),
            "dd MMM yyyy, hh:mm AP"
        )
    }

    function formatSize(bytes) {

        if (bytes >= 1048576)
            return (bytes / 1048576).toFixed(1) + " MB"

        return Math.ceil(bytes / 1024) + " KB"
    }

    function openGallery() {

        selectedIndex = 0
        trashMode = false
        viewer = false
        confirming = false
        hideControls = false

        items = []

        refresh()
    }

    function switchTrash() {

        if (loading)
            return

        trashMode = !trashMode

        selectedIndex = 0
        viewer = false
        confirming = false
        items = []

        refresh()
    }

    function openImage(index) {

        if (!items[index])
            return

        selectedIndex = index
        hideControls = false
        viewer = true
    }

    function askRemove() {

        if (!current)
            return

        confirmIndex = 0
        confirming = true
    }

    function confirmAction() {

        confirming = false

        if (!current || confirmIndex !== 1)
            return

        request(
            trashMode
                ? "gallery-restore"
                : "gallery-trash",
            {name: current.name}
        )
    }

    function nextImage(direction) {

        if (!items.length)
            return

        selectedIndex = (
            selectedIndex + direction + items.length
        ) % items.length
    }

    function handleKey(k) {

        if (confirming) {

            if (k === "left")
                confirmIndex = 0

            if (k === "right")
                confirmIndex = 1

            if (k === "ok")
                confirmAction()

            if (k === "back")
                confirming = false

            return
        }

        if (k === "back") {

            if (viewer)
                viewer = false

            else if (trashMode)
                switchTrash()

            else
                closeRequested()

            return
        }

        if (k === "trash") {
            askRemove()
            return
        }

        if (k === "toggleTrash") {
            switchTrash()
            return
        }

        if (!items.length)
            return

        if (viewer) {

            if (k === "left")
                nextImage(-1)

            if (k === "right")
                nextImage(1)

            if (k === "ok")
                hideControls = !hideControls

            return
        }

        if (k === "left")
            selectedIndex = Math.max(
                0,selectedIndex-1
            )

        if (k === "right")
            selectedIndex = Math.min(
                items.length-1,selectedIndex+1
            )

        if (k === "up")
            selectedIndex = Math.max(
                0,selectedIndex-4
            )

        if (k === "down")
            selectedIndex = Math.min(
                items.length-1,selectedIndex+4
            )

        if (k === "ok")
            openImage(selectedIndex)
    }

    MouseArea {
        anchors.fill: parent
    }

    // Header

    Rectangle {
        id: header

        width: parent.width
        height: 86

        color: "#0D1722"

        VelocityIconButton {
            x: 25

            anchors.verticalCenter:
                parent.verticalCenter

            icon: "chevron-left"

            onClicked: root.handleKey("back")
        }

        Text {
            x: 91

            anchors.verticalCenter:
                parent.verticalCenter

            text: root.trashMode ? "Trash" : "Gallery"

            font.family: root.fontName
            font.pixelSize: 30
            font.weight: Font.DemiBold

            color: "#FFFFFF"
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 32

            anchors.verticalCenter:
                parent.verticalCenter

            spacing: 12

            Text {
                anchors.verticalCenter:
                    parent.verticalCenter

                text: root.items.length +
                      (root.items.length === 1
                       ? " image" : " images")

                font.family: root.fontName
                font.pixelSize: 17

                color: "#A8B7C7"
            }

            VelocityIconButton {
                icon: root.trashMode
                      ? "images" : "trash-2"

                onClicked: root.switchTrash()
            }

            VelocityIconButton {
                icon: "rotate-ccw"

                enabled: !root.loading

                onClicked: root.refresh()
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom

            width: parent.width
            height: 1

            color: "#293849"
        }
    }

    // Thumbnail grid

    GridView {
        id: grid

        x: 32
        y: 111

        width: parent.width - 64
        height: parent.height - 187

        clip: true

        model: root.items

        currentIndex: root.selectedIndex

        cellWidth: width / 4
        cellHeight: 203

        boundsBehavior: Flickable.StopAtBounds

        visible: root.items.length > 0

        onCurrentIndexChanged: {

            if (currentIndex >= 0)
                positionViewAtIndex(
                    currentIndex,
                    GridView.Contain
                )
        }

        delegate: Item {
            id: thumbnail

            required property int index
            required property var modelData

            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                id: frame

                x: 5
                y: 5

                width: parent.width - 10
                height: Math.round(width * 9 / 16)

                radius: 5

                color: "#172434"

                border.width:
                    root.selectedIndex === thumbnail.index
                    ? 3 : 0

                border.color: "#FFFFFF"

                Image {
                    anchors.fill: parent
                    anchors.margins: 5

                    source: thumbnail.modelData.url

                    sourceSize.width: 320

                    fillMode: Image.PreserveAspectCrop

                    asynchronous: true
                    smooth: true
                    cache: false
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 5

                    color: "#FFFFFF"

                    opacity: thumbMouse.containsMouse
                        ? 0.10 : 0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 110
                        }
                    }
                }

                MouseArea {
                    id: thumbMouse

                    anchors.fill: parent

                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onEntered: {
                        root.selectedIndex =
                            thumbnail.index
                    }

                    onClicked: root.openImage(
                        thumbnail.index
                    )
                }
            }

            Text {
                x: 10
                anchors.top: frame.bottom
                anchors.topMargin: 7

                text: root.formatDate(
                    thumbnail.modelData.timestamp
                )

                font.family: root.fontName
                font.pixelSize: 15

                color: "#AAB8C7"
            }
        }
    }

    // Empty state

    Column {
        anchors.centerIn: parent

        spacing: 20

        visible: root.items.length === 0

        Image {
            anchors.horizontalCenter:
                parent.horizontalCenter

            source: root.trashMode
                ? "../assets/icons/trash-2.png"
                : "../assets/icons/images.png"

            width: 60
            height: 60

            smooth: true
            opacity: 0.44
        }

        Text {
            anchors.horizontalCenter:
                parent.horizontalCenter

            text: root.loading
                ? "Loading..."
                : root.errorText !== ""
                    ? root.errorText
                    : root.trashMode
                        ? "Trash is empty"
                        : "No screenshots"

            font.family: root.fontName
            font.pixelSize: 23
            font.weight: Font.Medium

            color: "#BFCCDA"
        }
    }

    // Bottom action bar

    Rectangle {
        anchors.bottom: parent.bottom

        width: parent.width
        height: 68

        color: "#101B28"

        Rectangle {
            width: parent.width
            height: 1
            color: "#2B3A4A"
        }

        Text {
            x: 40

            anchors.verticalCenter:
                parent.verticalCenter

            text: root.current
                ? root.formatSize(root.current.size)
                : ""

            font.family: root.fontName
            font.pixelSize: 17

            color: "#B6C5D5"
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 35

            anchors.verticalCenter:
                parent.verticalCenter

            spacing: 15

            visible: root.current !== null

            VelocityIconButton {
                icon: "maximize"

                onClicked: root.openImage(
                    root.selectedIndex
                )
            }

            VelocityIconButton {
                icon: root.trashMode
                    ? "archive-restore"
                    : "trash-2"

                destructive: !root.trashMode

                onClicked: root.askRemove()
            }
        }
    }

    // Fullscreen viewer

    Rectangle {
        anchors.fill: parent

        visible: root.viewer
        color: "#000000"

        Image {
            anchors.fill: parent

            visible: root.viewer

            source: root.viewer && root.current
                ? root.current.url : ""

            fillMode: Image.PreserveAspectFit

            smooth: true
            asynchronous: true
            cache: false
        }

        MouseArea {
            anchors.fill: parent

            onClicked: root.hideControls =
                !root.hideControls
        }

        Item {
            anchors.fill: parent

            visible: opacity > 0

            opacity: root.hideControls ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }
            }

            Rectangle {
                anchors.top: parent.top

                width: parent.width
                height: 90

                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: "#C0000000"
                    }

                    GradientStop {
                        position: 1
                        color: "#00000000"
                    }
                }
            }

            Text {
                x: 35
                y: 28

                text: root.current
                    ? root.formatDate(
                        root.current.timestamp
                    ) : ""

                font.family: root.fontName
                font.pixelSize: 19

                color: "white"
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: 25

                y: 15
                spacing: 12

                VelocityIconButton {
                    icon: root.trashMode
                        ? "archive-restore"
                        : "trash-2"

                    destructive: !root.trashMode

                    onClicked: root.askRemove()
                }

                VelocityIconButton {
                    icon: "x"

                    onClicked: root.viewer = false
                }
            }

            VelocityIconButton {
                anchors.left: parent.left
                anchors.leftMargin: 24

                anchors.verticalCenter:
                    parent.verticalCenter

                icon: "chevron-left"

                visible: root.items.length > 1

                onClicked: root.nextImage(-1)
            }

            VelocityIconButton {
                anchors.right: parent.right
                anchors.rightMargin: 24

                anchors.verticalCenter:
                    parent.verticalCenter

                icon: "chevron-right"

                visible: root.items.length > 1

                onClicked: root.nextImage(1)
            }

            Text {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                anchors.bottom: parent.bottom
                anchors.bottomMargin: 26

                text: (root.selectedIndex + 1) +
                      " of " + root.items.length

                font.family: root.fontName
                font.pixelSize: 17

                color: "#FFFFFF"
            }
        }
    }

    // Delete and restore confirmation

    Rectangle {
        anchors.fill: parent

        visible: root.confirming

        color: "#B8000000"

        MouseArea {
            anchors.fill: parent
            onClicked: root.confirming = false
        }

        Rectangle {
            anchors.centerIn: parent

            width: 510
            height: 225

            radius: 8

            color: "#172331"

            MouseArea {
                anchors.fill: parent
            }

            Text {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                y: 43

                text: root.trashMode
                    ? "Restore screenshot?"
                    : "Move screenshot to trash?"

                font.family: root.fontName
                font.pixelSize: 25
                font.weight: Font.DemiBold

                color: "white"
            }

            Row {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                y: 125
                spacing: 16

                Repeater {
                    model: [
                        "Cancel",
                        root.trashMode
                            ? "Restore" : "Delete"
                    ]

                    Rectangle {
                        id: confirmButton

                        required property int index
                        required property string modelData

                        property bool active:
                            root.confirmIndex === index

                        width: 185
                        height: 52

                        radius: 5

                        color: {
                            if (index === 0)
                                return active
                                    ? "#43586F"
                                    : "#293747"

                            if (root.trashMode)
                                return active
                                    ? "#168EC8"
                                    : "#24506B"

                            return active
                                ? "#CE404F"
                                : "#732E38"
                        }

                        border.width: active ? 2 : 0
                        border.color: "#FFFFFF"

                        Behavior on color {
                            ColorAnimation {
                                duration: 110
                            }
                        }

                        Text {
                            anchors.centerIn: parent

                            text: confirmButton.modelData

                            font.family: root.fontName
                            font.pixelSize: 18
                            font.weight: Font.DemiBold

                            color: "white"
                        }

                        MouseArea {
                            anchors.fill: parent

                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onEntered: {
                                root.confirmIndex =
                                    confirmButton.index
                            }

                            onClicked: {
                                root.confirmIndex =
                                    confirmButton.index

                                root.confirmAction()
                            }
                        }
                    }
                }
            }
        }
    }
}
