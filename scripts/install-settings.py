from pathlib import Path

main = Path("src/Main.qml")
top = Path("src/components/TopBar.qml")
quick = Path("src/components/QuickAccess.qml")

s = main.read_text()
t = top.read_text()
q = quick.read_text()

if "id: settingsPage" in s:
    raise SystemExit("Settings already installed.")

marker = "            BottomBar {"

if marker not in s:
    raise SystemExit("BottomBar not found.")

page = '''
            SettingsPage {
                id: settingsPage

                anchors.top: top.bottom
                anchors.bottom: bottom.top

                width: parent.width

                visible: win.page === 3

                fontName: mainFont.name
                profileName: win.profileName

                brightness: quickAccess.brightness

                displayWidth: win.width
                displayHeight: win.height

                gameCount: win.games.filter(
                    function(game) {
                        return game.installed === true
                    }
                ).length

                navigationFocused: win.navFocus

                onBrightnessRequested: function(value) {
                    quickAccess.setBrightness(value)
                }

                onNavigationRequested: {
                    win.navFocus = true
                    win.tabFocus = 3
                }

                onHomeRequested: win.navigate(0)

                onSwitchRequested: win.logout()

                onRestartRequested: {
                    win.restartRequested = true
                    win.modal = "power"
                }

                onPowerRequested: {
                    win.restartRequested = false
                    win.modal = "power"
                }

                onRefreshRequested: {
                    win.api(
                        "system-info",
                        {},
                        function(data) {
                            settingsPage.systemData = data
                        },
                        true
                    )
                }
            }

'''

s = s.replace(marker, page + marker, 1)

old = "visible: win.page === 2 || win.page === 3"

if old not in s:
    raise SystemExit("Placeholder page not found.")

s = s.replace(
    old,
    "visible: win.page === 2",
    1
)

marker = "        if (page === 4) {"

if marker not in s:
    raise SystemExit("Game Details handler not found.")

s = s.replace(
    marker,
    '''
        if (page === 3 && !navFocus) {
            settingsPage.handleKey(k)
            return
        }

''' + marker,
    1
)

marker = "            id: screenDimmer"

if marker not in s:
    raise SystemExit("Quick Access dimmer not found.")

position = s.rfind(
    "        Rectangle {",
    0,
    s.index(marker)
)

night = '''
        Rectangle {
            id: nightLightOverlay

            anchors.fill: parent

            color: "#FF963D"

            opacity: settingsPage.nightLight ? 0.13 : 0

            visible: opacity > 0 && win.modal === ""

            Behavior on opacity {
                NumberAnimation {
                    duration: settingsPage.reducedMotion
                              ? 0 : 250
                }
            }
        }

'''

s = s[:position] + night + s[position:]

marker = "                id: top"

if marker not in s:
    raise SystemExit("TopBar instance not found.")

s = s.replace(
    marker,
    marker + '''
                clock24: settingsPage.clock24
''',
    1
)

marker = "            id: quickAccess"

if marker not in s:
    raise SystemExit("Quick Access instance not found.")

s = s.replace(
    marker,
    marker + '''
            reducedMotion: settingsPage.reducedMotion
''',
    1
)

marker = "    property int currentTab: 0"

if marker not in t:
    raise SystemExit("TopBar properties not found.")

t = t.replace(
    marker,
    marker + '''
    property bool clock24: false
    property date clockTime: new Date()
''',
    1
)

import re

clock_block = re.compile(
    r'text:\s*Qt\.formatTime\(new Date\(\),\s*"h:mm AP"\)'
)

t, count = clock_block.subn(
    'text: Qt.formatTime(root.clockTime, root.clock24 ? "HH:mm" : "h:mm AP")',
    t,
    count=1
)

if count != 1:
    raise SystemExit("Original clock binding not found.")

timer_block = re.compile(
    r'onTriggered:\s*clock\.text\s*=\s*'
    r'Qt\.formatTime\(new Date\(\),\s*"h:mm AP"\)'
)

t, count = timer_block.subn(
    "onTriggered: root.clockTime = new Date()",
    t,
    count=1
)

if count != 1:
    raise SystemExit("Clock timer not found.")

marker = "    property bool opened: false"

if marker not in q:
    raise SystemExit("Quick Access properties not found.")

q = q.replace(
    marker,
    marker + '''
    property bool reducedMotion: false
''',
    1
)

q = re.sub(
    r'duration:\s*(\d+)',
    r'duration: root.reducedMotion ? 0 : \1',
    q
)

# Affect directional navigation received from the controller.
old = "if(m.key)key(m.key)"

if old in s:
    s = s.replace(
        old,
        '''
        if(m.key) {
            let input = m.key

            if(settingsPage.invertMenu &&
               win.modal === "") {

                if(input === "up")
                    input = "down"
                else if(input === "down")
                    input = "up"
            }

            key(input)
        }
''',
        1
    )
else:
    raise SystemExit("Controller input handler not found.")

main.write_text(s)
top.write_text(t)
quick.write_text(q)

print("Velocity Settings integrated.")
