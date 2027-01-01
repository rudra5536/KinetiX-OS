import QtQuick
import "../components"

Item {
    id: root

    property string fontName: ""
    property var games: []

    property bool navigationFocused: false

    property int category: 0
    property int selectedGame: 0
    property int zone: 0

    property bool ascending: true
    property bool installedOnly: false

    property var categories: [
        "All games",
        "Installed",
        "Favorites",
        "Collections"
    ]

    readonly property color background: "#0C151F"
    readonly property color primary: "#F5F7FA"
    readonly property color secondary: "#A6B4C3"
    readonly property color divider: "#344250"
    readonly property color accent: "#36C4F2"

    readonly property int sidebarWidth: 275

    signal gameRequested(var game)
    signal navigationRequested()
    signal homeRequested()

    function gameCount(index) {
        if (index === 0)
            return games.length

        if (index === 1)
            return games.filter(
                g => g.installed === true
            ).length

        if (index === 2)
            return games.filter(
                g => g.favorite === true
            ).length

        return 0
    }

    readonly property var filteredGames: {
        let result = games.slice()

        if (category === 1)
            result = result.filter(
                g => g.installed === true
            )

        if (category === 2)
            result = result.filter(
                g => g.favorite === true
            )

        if (category === 3)
            result = []

        if (installedOnly)
            result = result.filter(
                g => g.installed === true
            )

        result.sort(function(a, b) {
            let first = String(a.title || "").toLowerCase()
            let second = String(b.title || "").toLowerCase()

            return ascending
                ? first.localeCompare(second)
                : second.localeCompare(first)
        })

        return result
    }

    function selectCategory(index) {
        category = index
        selectedGame = 0
        installedOnly = false
        zone = 0
        grid.positionViewAtBeginning()
    }

    onFilteredGamesChanged: {
        selectedGame = Math.max(0, Math.min(selectedGame, filteredGames.length - 1))
        if (!filteredGames.length && zone === 1) zone = 0
    }

    function openGame(index) {
        if (index < 0 || index >= filteredGames.length)
            return

        selectedGame = index
        zone = 1

        gameRequested(filteredGames[index])
    }

    function handleKey(k) {
        if (k === "back") {
            if (zone !== 0)
                zone = 0
            else
                homeRequested()

            return
        }

        // Sidebar
        if (zone === 0) {
            if (k === "up") {
                if (category === 0)
                    navigationRequested()
                else
                    selectCategory(category - 1)
            }

            if (k === "down")
                selectCategory(
                    Math.min(3, category + 1)
                )

            if (k === "right" || k === "ok") {
                if (filteredGames.length > 0)
                    zone = 1
                else if (category !== 3 && games.length > 0)
                    zone = 2
            }

            return
        }

        // Game grid
        if (zone === 1) {
            if (k === "left") {
                if (selectedGame % 4 === 0)
                    zone = 0
                else
                    selectedGame--
            }

            if (k === "right") {
                if (selectedGame % 4 !== 3)
                    selectedGame = Math.min(
                        filteredGames.length - 1,
                        selectedGame + 1
                    )
            }

            if (k === "up") {
                if (selectedGame < 4)
                    zone = 2
                else
                    selectedGame -= 4
            }

            if (k === "down") {
                if (selectedGame + 4 < filteredGames.length)
                    selectedGame += 4
            }

            if (k === "ok")
                openGame(selectedGame)

            return
        }

        // Sorting
        if (zone === 2) {
            if (k === "left")
                zone = 0

            if (k === "right")
                zone = 3

            if (k === "up")
                navigationRequested()

            if (k === "down")
                zone = filteredGames.length ? 1 : 0

            if (k === "ok") {
                ascending = !ascending
                selectedGame = 0
            }

            return
        }

        // Installed filter
        if (zone === 3) {
            if (k === "left")
                zone = 2

            if (k === "up")
                navigationRequested()

            if (k === "down")
                zone = filteredGames.length ? 1 : 0

            if (k === "ok") {
                installedOnly = !installedOnly
                selectedGame = 0
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: root.background
    }

    // Left navigation
    Rectangle {
        id: sidebar

        width: root.sidebarWidth
        height: parent.height

        color: "#0E1823"

        Text {
            x: 28
            y: 30

            text: "Library"

            color: root.primary

            font.family: root.fontName
            font.pixelSize: 28
            font.weight: Font.DemiBold
        }

        Column {
            x: 16
            y: 92

            spacing: 5

            Repeater {
                model: root.categories

                Rectangle {
                    id: categoryButton

                    required property int index
                    required property string modelData

                    width: root.sidebarWidth - 32
                    height: 52

                    radius: 4

                    property bool active:
                        root.category === index

                    color: active
                        ? "#26394B"
                        : categoryMouse.containsMouse
                            ? "#182532"
                            : "transparent"

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }

                    Rectangle {
                        width: 4
                        height: parent.height

                        radius: 2

                        visible: categoryButton.active

                        color: root.zone === 0 &&
                               !root.navigationFocused
                               ? root.accent : "#65788C"
                    }

                    LibraryIcon {
                        x: 15

                        anchors.verticalCenter:
                            parent.verticalCenter

                        width: 25
                        height: 25

                        iconType: categoryButton.index

                        iconColor: categoryButton.active
                            ? root.primary
                            : "#C1CEDB"
                    }

                    Text {
                        x: 53

                        anchors.verticalCenter:
                            parent.verticalCenter

                        text: categoryButton.modelData

                        color: categoryButton.active
                            ? root.primary
                            : "#D4DEE8"

                        font.family: root.fontName
                        font.pixelSize: 19
                        font.weight: Font.Medium
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16

                        anchors.verticalCenter:
                            parent.verticalCenter

                        visible: categoryButton.index !== 3

                        text: root.gameCount(
                            categoryButton.index
                        )

                        font.family: root.fontName
                        font.pixelSize: 17
                        font.weight: Font.Medium

                        color: root.secondary
                    }

                    MouseArea {
                        id: categoryMouse

                        anchors.fill: parent

                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor

                        onClicked: root.selectCategory(
                            categoryButton.index
                        )
                    }
                }
            }
        }

        Rectangle {
            anchors.right: parent.right

            width: 1
            height: parent.height

            color: root.divider
        }
    }

    // Main content
    Item {
        id: content

        anchors.left: sidebar.right
        anchors.leftMargin: 30

        anchors.right: parent.right
        anchors.rightMargin: 30

        height: parent.height

        Text {
            x: 0
            y: 30

            text: root.categories[root.category]

            font.family: root.fontName
            font.pixelSize: 27
            font.weight: Font.DemiBold

            color: root.primary
        }

        Row {
            anchors.right: parent.right
            y: 24

            spacing: 18

            visible: root.category !== 3

            opacity: root.games.length > 0 ? 1 : 0.38

            Rectangle {
                width: 96
                height: 44

                radius: 4

                color: sortMouse.containsMouse
                    ? "#202F3E"
                    : "transparent"

                border.width: root.zone === 2 &&
                              !root.navigationFocused ? 2 : 0

                border.color: "white"

                Text {
                    x: 12

                    anchors.verticalCenter:
                        parent.verticalCenter

                    text: root.ascending ? "A–Z" : "Z–A"

                    font.family: root.fontName
                    font.pixelSize: 19
                    font.weight: Font.Medium

                    color: root.primary
                }

                LibraryIcon {
                    anchors.right: parent.right
                    anchors.rightMargin: 10

                    anchors.verticalCenter:
                        parent.verticalCenter

                    width: 19
                    height: 19

                    iconType: 5
                }

                MouseArea {
                    id: sortMouse

                    anchors.fill: parent

                    enabled: root.games.length > 0
                    hoverEnabled: true

                    cursorShape: Qt.PointingHandCursor

                    onClicked: {
                        root.ascending = !root.ascending
                        root.selectedGame = 0
                        root.zone = 2
                    }
                }
            }

            Rectangle {
                anchors.verticalCenter:
                    parent.verticalCenter

                width: 1
                height: 29

                color: root.divider
            }

            Rectangle {
                width: 44
                height: 44

                radius: 4

                color: filterMouse.containsMouse
                    ? "#202F3E"
                    : "transparent"

                border.width: root.zone === 3 &&
                              !root.navigationFocused ? 2 : 0

                border.color: "white"

                LibraryIcon {
                    anchors.centerIn: parent

                    width: 24
                    height: 24

                    iconType: 4

                    iconColor: root.installedOnly
                        ? root.accent : root.primary
                }

                MouseArea {
                    id: filterMouse

                    anchors.fill: parent

                    enabled: root.games.length > 0
                    hoverEnabled: true

                    cursorShape: Qt.PointingHandCursor

                    onClicked: {
                        root.installedOnly =
                            !root.installedOnly

                        root.selectedGame = 0
                        root.zone = 3
                    }
                }
            }
        }

        Rectangle {
            y: 82

            width: parent.width
            height: 1

            color: root.divider
        }

        GridView {
            id: grid

            y: 105

            width: parent.width
            height: parent.height - 105

            clip: true

            cellWidth: width / 4
            cellHeight: (cellWidth - 14) * 1.5 + 18

            model: root.filteredGames

            currentIndex: root.selectedGame

            boundsBehavior: Flickable.StopAtBounds

            visible: root.filteredGames.length > 0

            onCurrentIndexChanged: {
                if (currentIndex >= 0)
                    positionViewAtIndex(
                        currentIndex,
                        GridView.Contain
                    )
            }

            delegate: GameCover {
                required property int index
                required property var modelData

                width: grid.cellWidth - 14
                height: width * 1.5

                title: modelData.title || ""
                cover: modelData.cover || ""

                fontName: root.fontName

                selected: root.zone === 1 &&
                          root.selectedGame === index &&
                          !root.navigationFocused

                onActivated: root.openGame(index)
            }
        }

        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 30

            spacing: 20

            visible: root.filteredGames.length === 0

            LibraryIcon {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                iconType: root.category

                width: 54
                height: 54

                iconColor: "#607387"
            }

            Text {
                anchors.horizontalCenter:
                    parent.horizontalCenter

                text: {
                    if (root.category === 1)
                        return "No installed games"

                    if (root.category === 2)
                        return "No favorites"

                    if (root.category === 3)
                        return "No collections"

                    if (root.installedOnly)
                        return "No matching games"

                    return "No games yet"
                }

                color: "#A6B4C3"

                font.family: root.fontName
                font.pixelSize: 21
                font.weight: Font.Medium
            }
        }
    }
}
