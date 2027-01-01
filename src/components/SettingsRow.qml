import QtQuick

Rectangle {
    id: root

    property string label: ""
    property string value: ""
    property string fontName: ""

    property string kind: "info"

    property bool selected: false
    property bool checked: false

    property real progress: 0

    signal activated()
    signal adjusted(real value)

    width: 800
    height: 66

    radius: 5

    color: selected
        ? "#1C2A39"
        : pointer.containsMouse && kind !== "info"
            ? "#152231"
            : "transparent"

    border.width: selected ? 2 : 0
    border.color: "#F4F7FA"

    Behavior on color {
        ColorAnimation {
            duration: 110
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter:
            parent.horizontalCenter

        width: parent.width - 20
        height: 1

        visible: !root.selected

        color: "#344352"
    }

    Text {
        x: 20

        anchors.verticalCenter:
            parent.verticalCenter

        width: parent.width * 0.42

        text: root.label

        color: "#F4F7FA"

        font.family: root.fontName
        font.pixelSize: 20
        font.weight: Font.Medium

        elide: Text.ElideRight
    }

    Text {
        visible: root.kind === "info" ||
                 root.kind === "action"

        anchors.right: parent.right

        anchors.rightMargin:
            root.kind === "action" ? 52 : 22

        anchors.verticalCenter:
            parent.verticalCenter

        width: parent.width * 0.48

        text: root.value
        textFormat: Text.PlainText

        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight

        color: "#B6C5D5"

        font.family: root.fontName
        font.pixelSize: 18
    }

    Image {
        visible: root.kind === "action"

        anchors.right: parent.right
        anchors.rightMargin: 18

        anchors.verticalCenter:
            parent.verticalCenter

        width: 22
        height: 22

        source: "../assets/icons/chevron-right.png"

        smooth: true
    }

    Rectangle {
        visible: root.kind === "toggle"

        anchors.right: parent.right
        anchors.rightMargin: 22

        anchors.verticalCenter:
            parent.verticalCenter

        width: 54
        height: 30
        radius: 15

        color: root.checked
            ? "#23BCEA"
            : "#435263"

        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }

        Rectangle {
            width: 24
            height: 24

            radius: 12
            y: 3

            x: root.checked ? 27 : 3

            color: "#FFFFFF"

            Behavior on x {
                NumberAnimation {
                    duration: 150
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    MouseArea {
        id: pointer

        anchors.fill: parent

        enabled: root.kind === "action" ||
                 root.kind === "toggle"

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: root.activated()
    }

    Item {
        visible: root.kind === "slider"

        anchors.right: parent.right
        anchors.rightMargin: 22

        anchors.verticalCenter:
            parent.verticalCenter

        width: parent.width * 0.52
        height: 45

        Rectangle {
            id: track

            anchors.verticalCenter:
                parent.verticalCenter

            width: parent.width - 85
            height: 8
            radius: 4

            color: "#435263"

            Rectangle {
                width: parent.width *
                    Math.max(0,Math.min(1,root.progress))

                height: parent.height
                radius: 4

                color: "#31C1EF"
            }

            Rectangle {
                width: 20
                height: 20
                radius: 10

                x: (parent.width - width) *
                   Math.max(0,Math.min(1,root.progress))

                anchors.verticalCenter:
                    parent.verticalCenter

                color: "white"
            }

            MouseArea {
                anchors.fill: parent

                anchors.topMargin: -16
                anchors.bottomMargin: -16

                cursorShape: Qt.PointingHandCursor

                onPressed: function(mouse) {
                    root.adjusted(
                        Math.max(0,Math.min(1,mouse.x / width))
                    )
                }

                onPositionChanged: function(mouse) {
                    if (pressed)
                        root.adjusted(
                            Math.max(0,Math.min(1,mouse.x / width))
                        )
                }
            }
        }

        Text {
            anchors.right: parent.right

            anchors.verticalCenter:
                parent.verticalCenter

            text: root.value

            font.family: root.fontName
            font.pixelSize: 18

            color: "white"
        }
    }
}
