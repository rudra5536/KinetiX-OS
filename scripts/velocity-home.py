from pathlib import Path

source = Path("backups/Main-v0.2.qml").read_text()

def section(start, end):
    a = source.index(start)
    b = source.index(end, a)
    return source[a:b]

api = section(" function api(", " function catalog(")

signin = section(" function signin(", " function welcome(")

digit = section(" function digit(", " function info(")

login = section(
    '   Rectangle{anchors.fill:parent;visible:modal==="login"',
    '   Item{visible:modal==="info"'
)

controller = section(
    ' property bool pending:false',
    ' FontLoader{id:mainFont'
)

keyboard = section(
    '  Keys.onPressed:event=>',
    '  Repeater {model:5'
)

main = r'''
import QtQuick
import QtCore
import "components"
import "pages"
import "theme"

Window {
    id: win
    width: 1280
    height: 720
    visible: true
    color: "#0C141E"
    title: "KinetiX Velocity"

    Theme { id: theme }

    FontLoader {
        id: mainFont
        source: "OpenSans-Regular.ttf"
    }

    FontLoader {
        id: boldFont
        source: "OpenSans-Bold.ttf"
    }

    property color accent: "#30C5F4"
    property string modal: "login"
    property int picked: 0
    property int player: 0
    property int number: 0
    property string pin: ""
    property bool busy: false
    property string notice: ""
    property string statusText: ""
    property int page: 0
    property int tabFocus: 0
    property bool navFocus: false
    property bool showMenu: false
    property int menuIndex: 0

    property var sys: ({
        name: "Rudra",
        storage: "Connecting",
        free: 0,
        locked: false
    })

    property bool ready: sys.storage !== "Connecting"
    property string entry: sys.locked ? "unlock" : "enroll"
    property string profileName: player === 0 ? sys.name : "Guest"
    property var games: []

    component Label: Text {
        color: "white"
        font.family: mainFont.name
        font.pixelSize: 18
        textFormat: Text.PlainText
    }

    component Tap: MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
    }

    function toast(message) {
        notice = message
        hideNotice.restart()
    }

    Timer {
        id: hideNotice
        interval: 2800
        onTriggered: notice = ""
    }

    function welcome(p) {
        player = p
        modal = ""
        pin = ""
        page = 0
        tabFocus = 0
        navFocus = false
        showMenu = false
        refresh()
    }

    function logout() {
        showMenu = false
        api("logout", {}, function(j) {
            modal = "login"
            picked = 0
            refresh()
        })
    }

    function navigate(index) {
        page = index
        tabFocus = index
        navFocus = false
    }

    function menuAction(index) {
        if (index === 0) {
            showMenu = false
            navigate(0)
        } else if (index === 1) {
            logout()
        } else {
            showMenu = false
            modal = "power"
        }
    }

    function key(k) {
        if (modal === "power") {
            if (k === "back") modal = ""
            else if (k === "ok") {
                api("stop", {}, function(j) {
                    if (j.ok) Qt.quit()
                })
            }
            return
        }

        if (modal === "login") {
            if (k === "left" || k === "right" ||
                k === "up" || k === "down")
                picked = 1 - picked
            if (k === "ok")
                signin(picked ? "guest" : entry)
            return
        }

        if (modal !== "") {
            let dx = k === "left" ? -1 : k === "right" ? 1 : 0
            let dy = k === "up" ? -1 : k === "down" ? 1 : 0

            number = (number + dx + 3 * dy + 12) % 12

            if (k === "ok") digit(number)
            if (k === "back") digit(pin.length ? 10 : 11)
            if (/^[0-9]$/.test(k))
                digit((Number(k) + 9) % 10)
            return
        }

        if (k === "menu") {
            showMenu = !showMenu
            menuIndex = 0
            return
        }

        if (showMenu) {
            if (k === "back") showMenu = false
            if (k === "down") menuIndex = (menuIndex + 1) % 3
            if (k === "up") menuIndex = (menuIndex + 2) % 3
            if (k === "ok") menuAction(menuIndex)
            return
        }

        if (k === "back") {
            navigate(0)
            return
        }

        if (k === "up") {
            navFocus = true
            return
        }

        if (navFocus) {
            if (k === "left")
                tabFocus = (tabFocus + 3) % 4

            if (k === "right")
                tabFocus = (tabFocus + 1) % 4

            if (k === "ok" || k === "down")
                navigate(tabFocus)

            return
        }

        if (page === 0) {
            if (!games.length && k === "ok") {
                navigate(1)
                return
            }

            if (games.length) {
                if (k === "left")
                    home.selectedGame =
                        Math.max(0, home.selectedGame - 1)

                if (k === "right")
                    home.selectedGame =
                        Math.min(games.length - 1,
                                 home.selectedGame + 1)

                if (k === "ok")
                    home.gameRequested(home.selectedGame)
            }
        }
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 1600
        running: modal === "login"
        repeat: true
        onTriggered: refresh()
    }
'''

main += api + signin + digit + controller

main += r'''
    Item {
        id: stage

        anchors.centerIn: parent

        width: 1280
        height: 720

        scale: Math.min(win.width / 1280, win.height / 720)
        clip: true
        focus: true
'''

main += keyboard

main += r'''
        Rectangle {
            anchors.fill: parent
            color: theme.background
        }

        Item {
            anchors.fill: parent

            visible: modal !== "login" &&
                     modal !== "unlock" &&
                     modal !== "enroll"

            TopBar {
                id: top

                width: parent.width
                anchors.top: parent.top

                currentTab: win.navFocus ? win.tabFocus : win.page
                navigationFocused: win.navFocus

                profileName: win.profileName
                fontName: mainFont.name

                onSelected: function(index) {
                    win.navigate(index)
                }
            }

            Home {
                id: home

                anchors.top: top.bottom
                anchors.bottom: bottom.top
                width: parent.width

                visible: win.page === 0

                fontName: mainFont.name
                games: win.games
                contentFocused: !win.navFocus

                onLibraryRequested: win.navigate(1)

                onGameRequested: function(index) {
                    win.toast("Game details are not available yet")
                }
            }

            Item {
                anchors.top: top.bottom
                anchors.bottom: bottom.top

                width: parent.width
                visible: win.page !== 0

                Column {
                    anchors.centerIn: parent
                    spacing: 18

                    Label {
                        anchors.horizontalCenter:
                            parent.horizontalCenter

                        text: ["Home", "Library",
                               "Store", "Settings"][win.page]

                        font.pixelSize: 32
                        font.bold: true
                    }

                    Label {
                        anchors.horizontalCenter:
                            parent.horizontalCenter

                        text: win.page === 1
                              ? "No games installed"
                              : "Not available in this development build"

                        color: theme.secondary
                    }
                }
            }

            BottomBar {
                id: bottom

                anchors.bottom: parent.bottom
                width: parent.width

                fontName: mainFont.name

                onMenuRequested: win.key("menu")
                onBackRequested: win.key("back")
                onSelectRequested: win.key("ok")
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "#99000000"
            visible: win.showMenu

            MouseArea {
                anchors.fill: parent
                onClicked: win.showMenu = false
            }

            Rectangle {
                width: 380
                height: parent.height
                anchors.right: parent.right
                color: "#111D2A"

                MouseArea {
                    anchors.fill: parent
                }

                Column {
                    x: 24
                    y: 60
                    spacing: 12

                    Label {
                        text: "KinetiX"
                        font.pixelSize: 28
                        font.bold: true
                    }

                    Label {
                        text: win.profileName + "  ·  " +
                              win.sys.storage

                        color: theme.secondary
                    }

                    Item {
                        width: 1
                        height: 20
                    }

                    Repeater {
                        model: ["Home", "Switch player", "Power off"]

                        Rectangle {
                            required property int index
                            required property string modelData

                            width: 332
                            height: 55
                            radius: 4

                            color: win.menuIndex === index
                                   ? theme.selected : "transparent"

                            border.width: win.menuIndex === index ? 2 : 0
                            border.color: "white"

                            Label {
                                x: 18
                                anchors.verticalCenter:
                                    parent.verticalCenter
                                text: modelData
                            }

                            Tap {
                                onClicked: win.menuAction(index)
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            visible: win.modal !== ""
            color: "#0B1420"

            Tap {}
'''

main += login

main += r'''
            Column {
                anchors.centerIn: parent
                visible: win.modal === "power"
                spacing: 24

                Label {
                    text: "Power off KinetiX?"
                    font.pixelSize: 34
                    font.bold: true
                }

                Label {
                    text: "Enter to confirm   ·   Esc to cancel"
                    color: theme.secondary
                }
            }
        }

        Rectangle {
            visible: win.notice !== ""
            anchors.horizontalCenter: parent.horizontalCenter

            y: 80
            width: Math.min(900, message.implicitWidth + 50)
            height: 55

            color: "#26394C"
            radius: 5

            Label {
                id: message
                anchors.centerIn: parent
                text: win.notice
            }
        }
    }
}
'''

Path("src/Main.qml").write_text(main)

print("KinetiX Velocity Home migration complete.")
