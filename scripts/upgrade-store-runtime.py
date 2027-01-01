from pathlib import Path

p = Path("src/pages/Store.qml")
s = p.read_text()

if "signal launchRequested" in s:
    raise SystemExit("Store runtime already installed.")

marker = "    property bool confirming: false"

if marker not in s:
    raise SystemExit("Confirmation property missing.")

s = s.replace(
    marker,
    marker + '''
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
''',
    1
)

start = s.index("    function activate(index) {")
end = s.index("    function handleKey(k) {", start)

new = '''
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

'''

s = s[:start] + new + s[end:]

start = s.index("    function handleKey(k) {")
end = s.index("    onVisibleChanged:", start)

new = '''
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

'''

s = s[:start] + new + s[end:]

marker = '''            Rectangle {
                id: downloadButton'''

if marker not in s:
    raise SystemExit("Download button not found.")

start = s.index(marker)

end = s.index(
    '''            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 30

                y: 118''',
    start
)

buttons = '''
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

'''

s = s[:start] + buttons + s[end:]

marker = '''    Rectangle {
        anchors.fill: parent

        visible: root.confirming'''

if marker not in s:
    raise SystemExit("Confirmation dialog not found.")

start = s.index(marker)

dialog = '''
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
'''

s = s[:start] + dialog

p.write_text(s)

print("Store Play and Remove interface upgraded.")
