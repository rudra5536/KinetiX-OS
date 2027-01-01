import QtQuick

Item {
    id: root

    property string fontName: ""
    property string pairingCode: ""
    property string statusMessage: ""
    property int secondsLeft: 300

    signal cancelled()
    signal retryRequested()
    signal guestRequested()

    readonly property bool expired: secondsLeft <= 0

    function start(code, lifetime) {
        pairingCode = code
        secondsLeft = lifetime
        statusMessage = ""
    }

    Timer {
        interval: 1000
        repeat: true

        running: root.visible &&
                 root.pairingCode !== "" &&
                 root.secondsLeft > 0

        onTriggered: root.secondsLeft--
    }

    Rectangle {
        anchors.fill: parent
        color: "#D9080B10"
    }

    Item {
        anchors.centerIn: parent
        width: 850
        height: 420

        Rectangle {
            x: 0
            y: 50
            width: 300
            height: 300
            radius: 14
            color: "white"

            Image {
                anchors.centerIn: parent
                width: 280
                height: 280
                source: "../assets/account/link-qr.png"
                fillMode: Image.PreserveAspectFit
                smooth: false
                mipmap: false
            }
        }

        Column {
            x: 365
            y: 35
            width: 480
            spacing: 18

            Text {
                text: "Sign in to KinetiX"
                font.family: root.fontName
                font.pixelSize: 38
                font.bold: true
                color: "#FFFFFF"
            }

            Text {
                text: "Scan the QR code and enter this code."
                font.family: root.fontName
                font.pixelSize: 19
                color: "#B4BDC9"
            }

            Text {
                text: root.expired
                      ? "Code expired"
                      : root.pairingCode.length === 8
                      ? root.pairingCode.slice(0, 4)
                        + " " + root.pairingCode.slice(4)
                      : "— — — —"

                font.family: root.fontName
                font.pixelSize: 46
                font.bold: true
                font.letterSpacing: 4
                color: "#FFFFFF"
            }

            Text {
                text: root.statusMessage !== ""
                      ? root.statusMessage
                      : root.expired
                      ? "Request a new code."
                      : root.pairingCode === ""
                      ? "Connecting…"
                      : "Expires in "
                        + Math.floor(root.secondsLeft / 60)
                        + ":"
                        + ("0" + root.secondsLeft % 60).slice(-2)

                font.family: root.fontName
                font.pixelSize: 17
                color: "#AEB8C5"
            }

            Row {
                spacing: 12

                Repeater {
                    model: root.expired || root.statusMessage !== ""
                           ? ["Retry", "Cancel", "Guest"]
                           : ["Cancel", "Guest"]

                    delegate: Rectangle {
                        width: 125
                        height: 48
                        radius: 8

                        color: mouse.pressed
                               ? "#50545B"
                               : mouse.containsMouse
                               ? "#393D44"
                               : "#252931"

                        Behavior on color {
                            ColorAnimation {
                                duration: 120
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            font.family: root.fontName
                            font.pixelSize: 17
                            color: "#FFFFFF"
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            onClicked: {
                                if (modelData === "Retry")
                                    root.retryRequested()
                                else if (modelData === "Guest")
                                    root.guestRequested()
                                else
                                    root.cancelled()
                            }
                        }
                    }
                }
            }
        }
    }

    Keys.onEscapePressed: root.cancelled()
}
