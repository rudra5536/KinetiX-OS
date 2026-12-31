import QtQuick

Rectangle {
    id: root

    property string fontName: ""
    property string ownerName: "Rudra"
    property int selectedProfile: 0
    property bool ready: false

    signal profileChosen(int index)

    color: "#0D141D"
        Image {
            anchors.fill: parent
            source: "../assets/Fjord.png"
            fillMode: Image.PreserveAspectCrop
            clip: true
            smooth: true
        }
        Rectangle {
            anchors.fill: parent
            color: "#48061019"
        }

    Image {
        x: 42
        y: 34
        width: 42
        height: 42

        source: "../mark.png"
        fillMode: Image.PreserveAspectFit
        smooth: true
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 170

        text: "Who's playing?"

        font.family: root.fontName
        font.pixelSize: 38
        font.weight: Font.Medium

        color: "#F5F7FA"
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 270

        spacing: 60

        Repeater {
            model: 2

            Item {
                id: profile

                required property int index

                width: 170
                height: 210

                property bool selected:
                    root.selectedProfile === index

                Rectangle {
                    anchors.horizontalCenter:
                        parent.horizontalCenter

                    width: 138
                    height: 138

                    radius: width / 2

                    color: "transparent"

                    border.width: 3
                    border.color: profile.selected
                        ? "#FFFFFF"
                        : "transparent"

                    scale: profile.selected ? 1.04 : 1

                    Behavior on scale {
                        NumberAnimation {
                            duration: 150
                            easing.type: Easing.OutCubic
                        }
                    }

                    Behavior on border.color {
                        ColorAnimation {
                            duration: 120
                        }
                    }

                    Rectangle {
                        anchors.centerIn: parent

                        width: 124
                        height: 124
                        radius: 62

                        color: profile.index === 0
                            ? "#344A61"
                            : "#343C49"

                        Text {
                            anchors.centerIn: parent

                            text: profile.index === 0
                                ? root.ownerName.slice(0,1).toUpperCase()
                                : "G"

                            font.family: root.fontName
                            font.pixelSize: 50
                            font.weight: Font.Medium

                            color: "#FFFFFF"
                        }
                    }
                }

                Text {
                    anchors.horizontalCenter:
                        parent.horizontalCenter

                    y: 160

                    text: profile.index === 0
                        ? root.ownerName
                        : "Guest"

                    font.family: root.fontName
                    font.pixelSize: 21
                    font.weight: Font.Medium

                    color: profile.selected
                        ? "#FFFFFF"
                        : "#A5AFBC"

                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent

                    enabled: root.ready

                    cursorShape: Qt.PointingHandCursor

                    onClicked: root.profileChosen(profile.index)
                }
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 45

        visible: !root.ready

        text: "Loading profiles..."

        font.family: root.fontName
        font.pixelSize: 16

        color: "#909CAA"
    }
}
