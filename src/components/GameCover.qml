import QtQuick

Item {
    id: root

    property string title: ""
    property string cover: ""
    property string fontName: ""

    property bool selected: false

    signal activated()

    width: 216
    height: 324

    Rectangle {
        id: outline

        anchors.fill: parent

        color: "transparent"

        radius: 6
        border.width: 3

        border.color: root.selected
                      ? "#FFFFFF"
                      : "transparent"

        Behavior on border.color {
            ColorAnimation {
                duration: 130
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 5

        radius: 4
        color: "#1A2837"

        clip: true

        Image {
            id: artwork

            anchors.fill: parent

            source: root.cover
            fillMode: Image.PreserveAspectCrop

            asynchronous: true
            smooth: true
            cache: true
        }

        Column {
            anchors.centerIn: parent

            spacing: 18

            visible: artwork.status !== Image.Ready

            LibraryIcon {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                width: 48
                height: 48

                iconType: 0
                iconColor: "#8190A1"
            }

            Text {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                width: root.width - 32

                text: root.title
                textFormat: Text.PlainText

                font.family: root.fontName
                font.pixelSize: 19
                font.weight: Font.Medium

                color: "#E0E8F0"

                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 5

        color: "#FFFFFF"
        opacity: pointer.containsMouse ? 0.07 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }
    }

    MouseArea {
        id: pointer

        anchors.fill: parent

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: root.activated()
    }
}
