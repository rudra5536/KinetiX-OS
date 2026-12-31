from pathlib import Path

p = Path("src/Main.qml")
s = p.read_text()

if "id: detailsPage" in s:
    raise SystemExit("Game Details already installed.")

s = 'import "GameCatalog.js" as GameCatalog\n' + s

old = "property var games: []"

if old not in s:
    raise SystemExit("Game model not found.")

s = s.replace(old, '''
    property var games: []
    property var selectedTitle: null
    property int previousPage: 1

    Settings {
        id: libraryPreferences

        location: StandardPaths.writableLocation(
            StandardPaths.HomeLocation
        ) + "/.kinetix-library.ini"

        property string ownerFavorites: "[]"
        property string guestFavorites: "[]"
    }

    function loadLibrary() {
        let favorites = []

        try {
            favorites = JSON.parse(
                player === 0
                ? libraryPreferences.ownerFavorites
                : libraryPreferences.guestFavorites
            )
        } catch (e) {
            favorites = []
        }

        games = GameCatalog.games.map(function(item) {
            let game = Object.assign({}, item)

            game.favorite =
                favorites.indexOf(game.id) !== -1

            return game
        })
    }

    function toggleFavorite(game) {
        if (!game)
            return

        let updated = games.map(function(item) {
            let copy = Object.assign({}, item)

            if (copy.id === game.id)
                copy.favorite = !copy.favorite

            return copy
        })

        let ids = updated.filter(function(item) {
            return item.favorite
        }).map(function(item) {
            return item.id
        })

        if (player === 0)
            libraryPreferences.ownerFavorites =
                JSON.stringify(ids)
        else
            libraryPreferences.guestFavorites =
                JSON.stringify(ids)

        libraryPreferences.sync()

        games = updated

        selectedTitle = games.find(function(item) {
            return item.id === game.id
        })
    }

    function openDetails(game) {
        if (!game)
            return

        previousPage = page
        selectedTitle = game

        page = 4
        tabFocus = 1
        navFocus = false
    }

    function launchTitle(game) {
        if (!game || !game.installed)
            return

        if (game.launchCode < 40 ||
            game.launchCode >= 100)
            return

        libraryPreferences.sync()

        Qt.exit(game.launchCode)
    }
''', 1)

welcome = "        player = p"

if welcome not in s:
    raise SystemExit("Login handler not found.")

s = s.replace(
    welcome,
    welcome + '''
        selectedTitle = null
        loadLibrary()
''',
    1
)

old_home = 'win.toast("Game details are not available yet")'

old_library = 'win.toast("Game details unavailable")'

if old_home not in s or old_library not in s:
    raise SystemExit("Game selection handlers not found.")

s = s.replace(
    old_home,
    "win.openDetails(win.games[index])",
    1
)

s = s.replace(
    old_library,
    "win.openDetails(game)",
    1
)

s = s.replace(
    "visible: win.page === 2 || win.page === 3",
    "visible: win.page === 2 || win.page === 3",
    1
)

marker = "            BottomBar {"

if marker not in s:
    raise SystemExit("Bottom navigation not found.")

details = '''
            GameDetails {
                id: detailsPage

                anchors.top: top.bottom
                anchors.bottom: bottom.top

                width: parent.width

                visible: win.page === 4

                game: win.selectedTitle
                fontName: mainFont.name

                onBackRequested: {
                    win.navigate(win.previousPage)
                }

                onPlayRequested: function(selectedGame) {
                    win.launchTitle(selectedGame)
                }

                onFavoriteRequested: function(selectedGame) {
                    win.toggleFavorite(selectedGame)
                }
            }

'''

s = s.replace(marker, details + marker, 1)

marker = "        if (page === 1 && !navFocus) {"

if marker not in s:
    raise SystemExit("Library navigation not found.")

s = s.replace(
    marker,
    '''
        if (page === 4) {
            detailsPage.handleKey(k)
            return
        }

''' + marker,
    1
)

s = s.replace(
    "currentTab: win.page",
    "currentTab: win.page === 4 ? 1 : win.page",
    1
)

p.write_text(s)

print("Game Details connected.")
print("Persistent favorites connected.")
