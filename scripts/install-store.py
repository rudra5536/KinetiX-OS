from pathlib import Path

p = Path("src/Main.qml")

s = p.read_text()

if "id: storePage" in s:
    raise SystemExit("Store already installed.")

marker = "            BottomBar {"

if marker not in s:
    raise SystemExit("BottomBar not found.")

store = '''
            Store {
                id: storePage

                anchors.top: top.bottom
                anchors.bottom: bottom.top

                width: parent.width

                visible: win.page === 2

                fontName: mainFont.name
                navigationFocused: win.navFocus

                property bool fetching: false

                onNavigationRequested: {
                    win.tabFocus = 2
                    win.navFocus = true
                }

                onHomeRequested: win.navigate(0)

                onRequest: function(operation, data) {

                    if (operation === "store-list") {

                        if (fetching)
                            return

                        fetching = true

                        let r = new XMLHttpRequest()

                        r.open(
                            "POST",
                            "http://127.0.0.1:47823/store-list"
                        )

                        r.setRequestHeader(
                            "Content-Type",
                            "application/json"
                        )

                        r.onreadystatechange = function() {

                            if (r.readyState !== 4)
                                return

                            storePage.fetching = false
                            storePage.loading = false

                            try {
                                let result = JSON.parse(
                                    r.responseText
                                )

                                if (result.games)
                                    storePage.games =
                                        result.games

                            } catch(e) {
                                console.log(
                                    "Store service unavailable"
                                )
                            }
                        }

                        r.send("{}")

                    } else {

                        win.api(
                            operation,
                            data,
                            function(result) {
                                storePage.refresh()
                            }
                        )
                    }
                }
            }

'''

s = s.replace(marker, store + marker, 1)

old = "visible: win.page === 2"

position = s.find(old)

if position < 0:
    raise SystemExit("Store placeholder missing.")

s = s[:position] + s[position:].replace(
    old,
    "visible: false",
    1
)

marker = "        if (page === 3 && !navFocus) {"

if marker not in s:
    raise SystemExit("Settings navigation marker missing.")

s = s.replace(
    marker,
    '''
        if (page === 2 && !navFocus) {
            storePage.handleKey(k)
            return
        }

''' + marker,
    1
)

p.write_text(s)

print("KinetiX Store integrated.")
