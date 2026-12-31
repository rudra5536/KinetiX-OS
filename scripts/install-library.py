from pathlib import Path

p = Path("src/Main.qml")
s = p.read_text()

if "id: libraryPage" in s:
    raise SystemExit("Library already installed.")

marker = "            BottomBar {"

if marker not in s:
    raise SystemExit("BottomBar not found. No changes made.")

library = '''
            Library {
                id: libraryPage

                anchors.top: top.bottom
                anchors.bottom: bottom.top

                width: parent.width

                visible: win.page === 1

                fontName: mainFont.name
                games: win.games

                navigationFocused: win.navFocus

                onNavigationRequested: {
                    win.tabFocus = 1
                    win.navFocus = true
                }

                onHomeRequested: win.navigate(0)

                onGameRequested: function(game) {
                    win.toast("Game details unavailable")
                }
            }

'''

s = s.replace(marker, library + marker, 1)

old = "visible: win.page !== 0"

if old not in s:
    raise SystemExit("Placeholder marker not found.")

s = s.replace(
    old,
    "visible: win.page === 2 || win.page === 3",
    1
)

key_start = s.index("    function key(k) {")

marker = '''        if (k === "back") {
            navigate(0)
            return
        }'''

position = s.find(marker, key_start)

if position < 0:
    raise SystemExit("Navigation handler not found.")

handler = '''
        if (page === 1 && !navFocus) {
            libraryPage.handleKey(k)
            return
        }

'''

s = s[:position] + handler + s[position:]

p.write_text(s)

print("Library integrated into KinetiX Velocity.")
