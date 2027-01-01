import QtQuick

Rectangle {
    id: root

    property string icon: ""
    property bool selected: false
    property bool destructive: false
    property int iconSize: 25

    signal clicked()

    width: 48
    height: 48

    radius: 24

    color: {
        if (pointer.pressed)
            return "#455363"

        if (pointer.containsMouse || selected)
            return destructive
                ? "#9F3442"
                : "#344252"

        return "transparent"
    }

    border.width: selected ? 2 : 0
    border.color: "#FFFFFF"

    Behavior on color {
        ColorAnimation {
            duration: 120
        }
    }

    Image {
        anchors.centerIn: parent

        width: root.iconSize
        height: root.iconSize

        source: "../assets/icons/" + root.icon + ".png"

        smooth: true

        opacity: pointer.containsMouse ||
                 root.selected ? 1 : 0.86
    }

    MouseArea {
        id: pointer

        anchors.fill: parent

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        onClicked: root.clicked()
    }
}
