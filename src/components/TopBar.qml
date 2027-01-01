import QtQuick
import "../theme"

Rectangle {
    id: root

    Theme { id: theme }

    property int currentTab: 0
    property bool clock24: false
    property date clockTime: new Date()

    property int focusTab: 0
    property string profileName: "Guest"
    property string fontName: ""
    property bool navigationFocused: false

    signal selected(int index)

    height: theme.headerHeight
    color: "#0A121C"

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 30
        height: parent.height
        spacing: 36

        Item {
            width: 42
            height: parent.height

            Image {
                anchors.centerIn: parent
                width: 34
                height: 34
                source: "../mark.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
        }

        VelocityNav {
            height: root.height
            activePage: root.currentTab
            focusedPage: root.navigationFocused ? root.focusTab : -1
            onChosen: function(page) { root.selected(page) }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: 28
        anchors.verticalCenter: parent.verticalCenter
        spacing: 22

        Text {
            id: clock

            anchors.verticalCenter: parent.verticalCenter

            text: Qt.formatTime(root.clockTime, root.clock24 ? "HH:mm" : "h:mm AP")
            color: theme.primary
            font.family: root.fontName
            font.pixelSize: 18
            font.weight: Font.Medium

            Timer {
                interval: 1000
                running: true
                repeat: true

                onTriggered: root.clockTime = new Date()
            }
        }

        Rectangle {
            width: 36
            height: 36
            radius: 18
            color: "#287CBA"

            Text {
                anchors.centerIn: parent
                text: root.profileName.slice(0,1).toUpperCase()
                color: "white"
                font.family: root.fontName
                font.pixelSize: 18
                font.weight: Font.Medium
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: theme.divider
        z: -1
    }
}
