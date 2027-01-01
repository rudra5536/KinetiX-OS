import "BootState.js" as BootState
import "GameCatalog.js" as GameCatalog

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
        source: "fonts/KinetiXSans-Regular.ttf"
    }

    FontLoader {
        id: boldFont
        source: "fonts/KinetiXSans-Bold.ttf"
    }


    FontLoader {
        id: mediumFont
        source: "fonts/KinetiXSans-Medium.ttf"
    }

    FontLoader {
        id: semiBoldFont
        source: "fonts/KinetiXSans-SemiBold.ttf"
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

    property bool galleryOpen: false

    function openMediaGallery() {
        if (modal !== "" || bootAnimating)
            return

        showMenu = false
        galleryOpen = true
        mediaGallery.openGallery()
    }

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

    Timer {
        interval: 3000
        repeat: true
        running: win.modal === "" && !storePage.visible
        onTriggered: if (!storePage.fetching) storePage.refresh()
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

        let seen = {}
        let additions = []
        for (let row of storePage.games || []) {
            let key = String(row.id)
            if (row.state !== "downloaded" || seen[key] ||
                (key !== "2048" && key !== "mrboom")) continue
            seen[key] = true
            let path = "assets/store/" + key + "/"
            additions.push(Object.assign({}, row, {
                id: "store-" + key, storeId: key, installed: true,
                subtitle: row.genre || "", logo: "",
                mode: row.mode || (key === "2048" ? "Single player" : ""),
                cover: Qt.resolvedUrl(path + "cover.png").toString(),
                hero: Qt.resolvedUrl(path + "hero.png").toString()
            }))
        }
        games = GameCatalog.games.concat(additions).map(function(item) {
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

        if (game.storeId === "2048" || game.storeId === "mrboom") {
            libraryPreferences.sync()
            storePage.launchRequested(game.storeId)
            return
        }
        if (game.launchCode < 40 ||
            game.launchCode >= 100)
            return

        libraryPreferences.sync()

        Qt.exit(game.launchCode)
    }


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

    property bool kxOwnerUnlocked: false
    KxAccount {
        anchors.fill: parent
        z: 10000
        face: mainFont.name
        owner: win.kxOwnerUnlocked && win.player === 0 && win.modal === "" && win.page === 0
    }

    function welcome(p) {
        kxOwnerUnlocked = (p === 0)

        player = p
        selectedTitle = null
        loadLibrary()
        storePage.refresh()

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

        if (bootAnimating)
            return

        if (modal === "power") {
            if (k === "back") modal = ""
            else if (k === "ok") {
                api(restartRequested ? "restart" : "stop", {}, function(j) {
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



        if (galleryOpen) {

            if (k === "menu") {
                galleryOpen = false
                return
            }

            mediaGallery.handleKey(k)
            return
        }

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



        if (page === 2 && !navFocus) {
            storePage.handleKey(k)
            return
        }

        if (page === 3 && !navFocus) {
            settingsPage.handleKey(k)
            return
        }

        if (page === 4) {
            detailsPage.handleKey(k)
            return
        }

        if (page === 1 && !navFocus) {
            libraryPage.handleKey(k)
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


    property bool bootAnimating: BootState.firstBoot

    Loader {
        id: bootLoader

        anchors.fill: parent

        z: 100000

        active: win.bootAnimating

        sourceComponent: Component {
            BootAnimation {
                systemReady: win.ready

                onFinished: {
                    console.log(
                        "[Velocity] Startup animation complete"
                    )

                    win.bootAnimating = false
                    stage.forceActiveFocus()
                }
            }
        }

        onStatusChanged: {
            if (status === Loader.Error) {
                win.bootAnimating = false
                stage.forceActiveFocus()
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
 function api(op,p,done,quiet){
   let r=new XMLHttpRequest()
   r.open("POST","http://127.0.0.1:47823/"+op)
   r.setRequestHeader("Content-Type","application/json")
   r.onreadystatechange=function(){
     if(r.readyState!==4)return
     let j={error:"Console service is starting"}
     try{if(r.status===200) j=JSON.parse(r.responseText)}catch(e){}
     busy=false
     if(j.error){if(!quiet)toast(j.error);return}
     done(j)
   }
   r.send(JSON.stringify(p))
 }
 function refresh(){api("info",{},j=>sys=j,true)}
 function signin(k){
   if(busy||!ready)return
   if(k==="guest"){busy=true;api(k,{},j=>welcome(1));return}
   modal=k;pin="";number=0
 }
 function digit(i){
   if(busy||!ready)return
   if(i===10){pin=pin.slice(0,-1);return}
   if(i===11){modal=modal==="pair"?"":"login";pin="";return}
   pin+=String((i+1)%10)
   if(pin.length===6){
     let code=pin;pin="";busy=true
     api(modal,{pin:code},j=>{sys=j;if(modal==="pair"){modal="";toast("Linked to "+j.name)}else welcome(0)})
   }
 }
 property bool pending:false
 Timer {interval:90;repeat:true;running:true
   onTriggered:{
     if(pending)return
     let req=new XMLHttpRequest()
     req.open("GET","http://127.0.0.1:47821/status")
     pending=true
     req.onreadystatechange=function(){
       if(req.readyState!==4)return
       pending=false
       if(req.status===200){
         let m=JSON.parse(req.responseText);statusText=m.cpu+" CPU    /    "+m.free+" MiB available"
         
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

       }else interval=3000
     }
     req.send()
   }
 }

    Item {
        id: stage

        anchors.centerIn: parent

        width: 1280
        height: 720

        scale: Math.min(win.width / 1280, win.height / 720)
        clip: true
        focus: true
  Keys.onPressed:event=>{

            if (win.modal === "" && !win.bootAnimating) {

                if (event.key === Qt.Key_F7) {

                    event.accepted = true

                    if (!event.isAutoRepeat) {
                        if (win.galleryOpen)
                            win.galleryOpen = false
                        else
                            win.openMediaGallery()
                    }

                    return
                }

                if (win.galleryOpen) {

                    if (event.key === Qt.Key_Delete) {
                        event.accepted = true

                        if (!event.isAutoRepeat)
                            win.key("trash")

                        return
                    }

                    if (event.key === Qt.Key_T) {
                        event.accepted = true

                        if (!event.isAutoRepeat)
                            win.key("toggleTrash")

                        return
                    }
                }
            }

   const keys={};keys[Qt.Key_Return]="ok";keys[Qt.Key_Enter]="ok";keys[Qt.Key_Space]="ok";keys[Qt.Key_Escape]="back";keys[Qt.Key_Backspace]="back";keys[Qt.Key_Left]="left";keys[Qt.Key_Right]="right";keys[Qt.Key_Up]="up";keys[Qt.Key_Down]="down";keys[Qt.Key_Home]="menu";keys[Qt.Key_Tab]="menu";keys[Qt.Key_M]="menu"
   keys[Qt.Key_F8]="capture";keys[Qt.Key_F9]="record";keys[Qt.Key_F10]="replay"
   if(event.key>=Qt.Key_0&&event.key<=Qt.Key_9){key(String(event.key-Qt.Key_0));event.accepted=true;return}
   if(keys[event.key]){event.accepted=true;if(!event.isAutoRepeat)key(keys[event.key])}
  }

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
                clock24: settingsPage.clock24


                width: parent.width
                anchors.top: parent.top

                currentTab: win.page === 4 ? 1 : win.page
                focusTab: win.tabFocus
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
                    win.openDetails(win.games[index])
                }
            }

            Item {
                anchors.top: top.bottom
                anchors.bottom: bottom.top

                width: parent.width
                visible: false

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
                    win.openDetails(game)
                }
            }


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


            Store {
                id: storePage

                property string kxLibraryStamp: ""
                onGamesChanged: {
                    let stamp = JSON.stringify((storePage.games || []).filter(
                        function(g) { return g.state === "downloaded" }))
                    if (stamp === kxLibraryStamp) return
                    kxLibraryStamp = stamp
                    win.loadLibrary()
                    if (win.selectedTitle && win.selectedTitle.storeId) {
                        let oldId = win.selectedTitle.id
                        let current = win.games.find(function(g) { return g.id === oldId })
                        if (!current && win.page === 4) win.page = 1
                        win.selectedTitle = current || null
                    }
                }

                onLaunchRequested: function(gameId) {

                    if (gameId === "2048") {

                        Qt.exit(110)

                    } else if (gameId === "mrboom") {

                        Qt.exit(111)

                    } else {

                        win.toast("Unsupported game")
                    }
                }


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

                                if (result.games &&
                                    JSON.stringify(storePage.games) !==
                                    JSON.stringify(result.games))
                                    storePage.games = result.games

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
            reducedMotion: settingsPage.reducedMotion


            anchors.fill: parent

            opened: win.showMenu

            fontName: mainFont.name

            systemStatus: win.statusText
            storageName: win.sys.storage || ""
            freeStorage: win.sys.free || 0

            onCloseRequested: win.showMenu = false

            onScreenshotRequested: screenshotDelay.restart()

            onGalleryRequested: win.openMediaGallery()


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

        Rectangle {
            anchors.fill: parent
            visible: win.modal !== ""
            color: "#0B1420"

            Tap {}

            Login {
                anchors.fill: parent

                visible: win.modal === "login"

                fontName: mainFont.name
                ownerName: win.sys.name
                selectedProfile: win.picked
                ready: win.ready

                onProfileChosen: function(index) {
                    win.picked = index
                    win.signin(index === 1 ? "guest" : win.entry)
                }
            }

   Item{visible:["pair","unlock","enroll"].indexOf(modal)>=0;anchors.fill:parent
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:70;text:modal==="pair"?"Link account":modal==="enroll"?"Create PIN":"Welcome, "+sys.name;font.bold:true;font.pixelSize:40}
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:145;text:modal==="pair"?"On the local portal, select Link console.":"Enter six digits";color:accent}
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:192;text:"* ".repeat(pin.length)+"_ ".repeat(6-pin.length);font.pixelSize:32}
    Grid{x:439;y:270;columns:3;spacing:12
     Repeater{model:12
       Rectangle{required property int index;width:126;height:66;radius:15;color:index===number?accent:"#26364b"
        Label{anchors.centerIn:parent;text:index===10?"Delete":index===11?"Cancel":(index+1)%10;color:index===number?"#081827":"white";font.bold:true}
        Tap{onClicked:digit(index)}
       }
     }
    }
    Label{anchors.horizontalCenter:parent.horizontalCenter;y:615;text:busy?"Checking...":""}
   }

            Column {
                anchors.centerIn: parent
                visible: win.modal === "power"
                spacing: 24

                Label {
                    text: win.restartRequested ? "Restart KinetiX?" : "Power off KinetiX?"
                    font.pixelSize: 34
                    font.bold: true
                }

                Label {
                    text: "Enter to confirm   ·   Esc to cancel"
                    color: theme.secondary
                }
            }
        }


        MediaGallery {
            id: mediaGallery

            anchors.fill: parent

            visible: win.galleryOpen &&
                     win.modal === ""

            fontName: mainFont.name

            z: 500

            onCloseRequested: {
                win.galleryOpen = false
                stage.forceActiveFocus()
            }

            onRequest: function(operation, data) {

                win.api(
                    operation,
                    data,
                    function(result) {

                        if (operation === "gallery-list") {
                            mediaGallery.receive(result)
                            return
                        }

                        if (result.ok) {
                            mediaGallery.refresh()
                        } else {
                            mediaGallery.errorText =
                                result.error ||
                                "Gallery operation failed"
                        }
                    }
                )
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


    PerformanceHUD {
        id: shellPerformanceHUD

        visible: win.modal === "" && !win.bootAnimating

        showCore: false
    }
}
