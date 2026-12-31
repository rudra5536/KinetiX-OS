import QtQuick
import "../theme"

Rectangle {
    id: root

    Theme { id: theme }

    property string fontName: ""
    property string actionText: "Select"

    signal menuRequested()
    signal backRequested()
    signal selectRequested()

    height: theme.footerHeight
    color: "#111C29"

    Rectangle {
        width: parent.width
        height: 1
        color: theme.divider
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 30
        anchors.verticalCenter: parent.verticalCenter

        spacing: 15

        Image {
            width: 29
            height: 29
            source: "../mark.png"
            fillMode: Image.PreserveAspectFit
        }

        Text {
            text: "Menu"
            color: "white"
            font.family: root.fontName
            font.pixelSize: 17
            font.weight: Font.Medium
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        width: 150
        height: parent.height
        onClicked: root.menuRequested()
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 30
        anchors.verticalCenter: parent.verticalCenter
        spacing: 30

        Repeater {
            model: ["B", "A"]

            Item {
                required property int index
                required property string modelData

                width: buttonRow.width
                height: 32

                Row {
                    id: buttonRow
                    spacing: 9

                    Rectangle {
                        width: 26
                        height: 26
                        radius: 13
                        color: "white"

                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            color: "#101922"
                            font.family: root.fontName
                            font.pixelSize: 16
                            font.weight: Font.Medium
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: index === 0 ? "Back" : root.actionText
                        color: "white"
                        font.family: root.fontName
                        font.pixelSize: 17
                        font.weight: Font.Medium
                    }
                }

                MouseArea {
                    anchors.fill: parent

                    onClicked: {
                        if (index === 0)
                            root.backRequested()
                        else
                            root.selectRequested()
                    }
                }
            }
        }
    }
}
