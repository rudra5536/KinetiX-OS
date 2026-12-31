import QtQuick
import "../theme"

Item {
    id: root

    Theme { id: theme }

    property string fontName: ""
    property var games: []
    property int selectedGame: 0
    property bool contentFocused: true

    signal libraryRequested()
    signal gameRequested(int index)


    Rectangle {
        anchors.fill: parent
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
            color: "#66061019"
        }
    }

    Text {
        x: 32
        y: 50

        visible: root.games.length > 0
        text: "Recently played"
        color: theme.primary

        font.family: root.fontName
        font.pixelSize: 25
        font.weight: Font.DemiBold
    }

    ListView {
        id: carousel

        x: 26
        y: 98

        width: parent.width - 52
        height: 368

        visible: root.games.length > 0

        orientation: ListView.Horizontal
        spacing: 12
        clip: true

        model: root.games
        currentIndex: root.selectedGame

        highlightMoveDuration: 160

        onCurrentIndexChanged: {
            if (currentIndex >= 0)
                positionViewAtIndex(currentIndex, ListView.Contain)
        }

        delegate: Item {
            required property int index
            required property var modelData

            width: 232
            height: 350

            Rectangle {
                anchors.fill: parent
                anchors.margins: 3

                color: theme.surface
                radius: 6

                border.width: root.selectedGame === index &&
                              root.contentFocused ? 3 : 0

                border.color: "white"

                Image {
                    anchors.fill: parent
                    anchors.margins: 5

                    source: modelData.cover || ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                }

                MouseArea {
                    anchors.fill: parent

                    onClicked: {
                        root.selectedGame = index
                        root.gameRequested(index)
                    }
                }
            }
        }
    }

    Column {
        visible: root.games.length === 0

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter

        spacing: 20

        Text {
            anchors.horizontalCenter: parent.horizontalCenter

            text: "No games installed"

            font.family: root.fontName
            font.pixelSize: 26
            font.weight: Font.DemiBold

            color: theme.primary
        }

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter

            width: 190
            height: 48
            radius: 5

            color: root.contentFocused ? "#263442" : "#1B2734"

            border.width: root.contentFocused ? 2 : 0
            border.color: "white"

            Text {
                anchors.centerIn: parent

                text: "Open Library"

                font.family: root.fontName
                font.pixelSize: 19
                font.weight: Font.DemiBold

                color: "white"
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.libraryRequested()
            }
        }
    }

    Column {
        x: 32
        y: 465
        spacing: 5

        visible: root.games.length > 0

        Text {
            text: root.games[root.selectedGame]
                  ? root.games[root.selectedGame].title : ""

            color: theme.primary
            font.family: root.fontName
            font.pixelSize: 30
            font.weight: Font.DemiBold
        }

        Text {
            text: root.games[root.selectedGame]
                  ? root.games[root.selectedGame].subtitle : ""

            color: theme.secondary
            font.family: root.fontName
            font.pixelSize: 17
        }
    }

}
