from pathlib import Path

p = Path("src/Main.qml")
s = p.read_text()

if "id: quickAccess" in s:
    raise SystemExit("Quick Access already installed.")

start = s.index(
    '''        Rectangle {
            anchors.fill: parent
            color: "#99000000"
            visible: win.showMenu'''
)

end = s.index(
    '''        Rectangle {
            anchors.fill: parent
            visible: win.modal !== ""''',
    start
)

panel = '''
        Rectangle {
            id: screenDimmer

            anchors.fill: parent
            color: "black"

            opacity: (100 - quickAccess.brightness) / 100

            visible: opacity > 0 && win.modal === ""

            Behavior on opacity {
                NumberAnimation {
                    duration: 100
                }
            }
        }

        QuickAccess {
            id: quickAccess

            anchors.fill: parent

            opened: win.showMenu

            fontName: mainFont.name

            systemStatus: win.statusText
            storageName: win.sys.storage || ""
            freeStorage: win.sys.free || 0

            onCloseRequested: win.showMenu = false

            onScreenshotRequested: screenshotDelay.restart()

            onSwitchRequested: win.logout()

            onPowerRequested: {
                win.restartRequested = false
                win.modal = "power"
            }

            onRestartRequested: {
                win.restartRequested = true
                win.modal = "power"
            }
        }

'''

s = s[:start] + panel + s[end:]

marker = "    property bool showMenu: false"

if marker not in s:
    raise SystemExit("Menu property not found.")

s = s.replace(
    marker,
    marker + '''
    property bool restartRequested: false

    Timer {
        id: screenshotDelay
        interval: 350
        repeat: false

        onTriggered: {
            let file = StandardPaths.writableLocation(
                StandardPaths.HomeLocation
            ) + "/capture-" + win.player +
                "-" + Date.now() + ".png"

            let started = stage.grabToImage(function(result) {
                if (result.saveToFile(file))
                    win.toast("Screenshot saved")
                else
                    win.toast("Screenshot failed")
            }, Qt.size(1280,720))

            if (!started)
                win.toast("Screenshot failed")
        }
    }
''',
    1
)

start = s.index(
    '        if (k === "menu") {',
    s.index("    function key(k)")
)

end = s.index(
    '        if (page === 4)',
    start
)

replacement = '''
        if (k === "menu") {
            showMenu = !showMenu

            if (showMenu)
                refresh()

            return
        }

        if (showMenu) {
            quickAccess.handleKey(k)
            return
        }

        if (k === "capture") {
            screenshotDelay.restart()
            return
        }

'''

s = s[:start] + replacement + s[end:]

s = s.replace(
    'api("stop", {}, function(j)',
    'api(restartRequested ? "restart" : "stop", {}, function(j)',
    1
)

s = s.replace(
    'text: "Power off KinetiX?"',
    'text: win.restartRequested ? "Restart KinetiX?" : "Power off KinetiX?"',
    1
)

p.write_text(s)

print("Quick Access installed.")
