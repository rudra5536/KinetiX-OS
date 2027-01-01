import QtQuick
import QtQuick.Window

Item {
    id: panel
    property bool owner: false
    property string face: ""
    property bool opened: false
    property string stateName: "idle"
    property string nickname: ""
    property string photo: ""
    property int generation: 0
    property bool busy: false
    property bool confirmLogout: false
    property var previousFocus: null
    property string bridge: {
        let a = Qt.application.arguments
        for (let i=0;i<a.length;i++)
            if (/^kxbridge=[0-9]+-[a-f0-9]+$/.test(a[i])) return a[i].slice(9)
        return ""
    }
    function send(op) {
        if (!owner || busy) return
        if (!bridge) { stateName="bridge"; return }
        let a=bridge.split("-")
        let seq=++generation
        busy=true
        let r=new XMLHttpRequest()
        r.open("POST","http://127.0.0.1:"+a[0]+"/"+op)
        r.setRequestHeader("X-KX-Local",a[1])
        r.onreadystatechange=function() {
            if (r.readyState!==4 || seq!==generation || !owner) return
            busy=false
            let data={state:"offline"}
            try { if (r.status===200) data=JSON.parse(r.responseText) } catch(e) {}
            stateName=data.state
            if (data.state==="pending") {
                if (data.code) {
                    code.text=data.code.slice(0,4)+" "+data.code.slice(4)
                    clock.end=Date.now()+data.seconds*1000
                    clock.left=data.seconds
                }
                poll.interval=1000*Math.max(5,data.wait)
                poll.restart()
            } else {
                poll.stop()
                nickname=data.name || ""
                photo=data.avatar || ""
            }
        }
        r.send()
    }
    function closePanel() {
        if (stateName==="pending" || stateName==="starting") {
            generation++
            busy=false
            send("cancel")
            stateName="unlinked"
        }
        poll.stop()
        opened=false
        confirmLogout=false
        if (previousFocus && previousFocus.visible) previousFocus.forceActiveFocus()
    }
    function showPanel() {
        if (!owner || opened) return
        previousFocus=panel.Window.window.activeFocusItem
        opened=true
        panel.forceActiveFocus()
        if (!busy) send("status")
    }
    function action() {
        if (busy || stateName==="pending") return
        if (stateName==="linked") {
            if (!confirmLogout) { confirmLogout=true; return }
            confirmLogout=false
            send("logout")
        } else if (stateName==="unlinked" || stateName==="denied" || stateName==="expired" || stateName==="invalid_device" || stateName==="cancelled") {
            stateName="starting"
            send("start")
        } else send("status")
    }
    onOwnerChanged: {
        if (owner) send("status")
        else {
            generation++
            poll.stop()
            busy=false
            opened=false
            nickname=""
            photo=""
            stateName="idle"
            confirmLogout=false
        }
    }
    Timer { id: poll; onTriggered: if (panel.opened && panel.owner) panel.send("poll") }
    Timer {
        id: clock
        property double end: 0
        property int left: 0
        interval: 500
        repeat: true
        running: panel.opened && panel.stateName==="pending"
        onTriggered: {
            left=Math.max(0,Math.ceil((end-Date.now())/1000))
            if (!left && !panel.busy) { poll.stop(); panel.stateName="expired" }
        }
    }
    Timer {
        interval: 600000
        running: panel.owner && panel.stateName==="linked"
        repeat: true
        onTriggered: panel.send("status")
    }
    Shortcut { sequence: "F8"; enabled: panel.owner; onActivated: panel.opened ? panel.closePanel() : panel.showPanel() }
    Keys.onPressed: function(e) {
        if (!opened) return
        e.accepted=true
        if (e.isAutoRepeat) return
        if (e.key===Qt.Key_Escape || e.key===Qt.Key_Back) closePanel()
        if (e.key===Qt.Key_Return || e.key===Qt.Key_Enter) action()
    }
    Rectangle {
        visible: panel.owner && !panel.opened
        anchors.right: parent.right
        anchors.rightMargin: 32
        y: 108
        width: 164
        height: 40
        radius: 20
        color: chip.containsMouse ? "#45474b" : "#ee191c21"
        Text {
            anchors.centerIn: parent
            width: 142
            horizontalAlignment: Text.AlignHCenter
            text: panel.nickname || "Account"
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: "white"
            font.family: panel.face
            font.pixelSize: 17
        }
        MouseArea { id: chip; anchors.fill: parent; hoverEnabled: true; onClicked: panel.showPanel() }
    }
    Rectangle {
        anchors.fill: parent
        visible: panel.opened && panel.owner
        color: "#dc07090e"
        MouseArea { anchors.fill: parent; onClicked: panel.closePanel() }
        Rectangle {
            anchors.centerIn: parent
            width: 800
            height: 418
            radius: 20
            color: "#171a20"
            MouseArea { anchors.fill: parent }
            Rectangle {
                x: 42; y: 71; width: 276; height: 276; radius: 12
                color: panel.stateName==="pending" ? "white" : "#252931"
                Image {
                    anchors.centerIn: parent
                    width: 254; height: 254
                    source: panel.stateName==="pending" ? "assets/account/link-qr.png" : ""
                    smooth: false
                }
                Image {
                    id: avatar
                    anchors.fill: parent
                    source: panel.opened && panel.owner ? panel.photo : ""
                    sourceSize.width: 276
                    fillMode: Image.PreserveAspectCrop
                }
                Image {
                    anchors.centerIn: parent
                    width: 92; height: 92
                    source: "mark.png"
                    visible: avatar.status!==Image.Ready && panel.stateName!=="pending"
                }
            }
            Column {
                x: 362; y: 72; spacing: 20
                Text {
                    width: 410; elide: Text.ElideRight
                    text: panel.nickname || "KinetiX Account"
                    textFormat: Text.PlainText
                    font.family: panel.face; font.pixelSize: 34; color: "white"
                }
                Text {
                    width: 390; height: 62; wrapMode: Text.WordWrap
                    font.family: panel.face; font.pixelSize: 19; color: "#c7cbd2"
                    text: panel.confirmLogout ? "Sign out on this console?" :
                        ({pending:"Scan the QR code and enter this code on your phone.",
                          unlinked:"Link your account with your phone.",linked:"This console is linked.",
                          expired:"Code expired.",denied:"Request declined.",invalid_device:"Code no longer valid.",
                          limited:"Too many requests. Try again later.",setup:"Check the website deployment.",
                          bridge:"Account service unavailable.",offline:"Check your connection and try again.",
                          relink:"Refresh interrupted. Check status to link again.",error:"Could not verify your session.",
                          cancelled:"Linking cancelled."})[panel.stateName] || "Connecting…"
                }
                Text {
                    id: code
                    visible: panel.stateName==="pending"
                    font.family: panel.face; font.pixelSize: 42; font.letterSpacing: 4; color: "white"
                }
                Text {
                    visible: panel.stateName==="pending"
                    text: Math.floor(clock.left/60)+":"+("0"+clock.left%60).slice(-2)
                    font.family: panel.face; font.pixelSize: 17; color: "#ccd1da"
                }
                Row {
                    spacing: 12
                    Repeater {
                        model: 2
                        Rectangle {
                            visible: index===1 || panel.stateName!=="pending"
                            width: 166; height: 48; radius: 9
                            color: hit.containsMouse ? "#53565c" : "#30343b"
                            Text {
                                anchors.centerIn: parent
                                font.family: panel.face; font.pixelSize: 18; color: "white"
                                text: index===1 ? "Back" : panel.busy ? "Connecting…" :
                                      panel.stateName==="linked" ? (panel.confirmLogout ? "Confirm" : "Sign out") :
                                      ["unlinked","expired","invalid_device","denied","cancelled"].indexOf(panel.stateName)>=0 ? "Sign in" : "Check status"
                            }
                            MouseArea {
                                id: hit; anchors.fill: parent; hoverEnabled: true
                                onClicked: index===1 ? panel.closePanel() : panel.action()
                            }
                        }
                    }
                }
            }
        }
    }
}
