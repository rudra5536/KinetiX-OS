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
        selectedTitle = null
        loadLibrary()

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
         if(m.key)key(m.key)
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
                visible: win.page === 2 || win.page === 3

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
                        text: "Menu"
                        font.pixelSize: 28
                        font.bold: true
                    }

                    Label {
                        text: win.profileName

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
                                   ? "#263442" : "transparent"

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
