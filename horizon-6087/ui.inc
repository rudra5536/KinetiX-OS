    property string kxMessage: BootState.firstBoot ? "" : "Returning to KinetiX"
    property int kxCode: -1
    property bool kxGlobe: false
    function kxOpen(code, label) {
        if (kxCode !== -1 || modal !== "") return
        kxCode = code
        kxGlobe = false
        kxMessage = label
        kxDelay.restart()
    }
    Timer {
        id: kxDelay
        interval: 240
        onTriggered: Qt.exit(win.kxCode)
    }
    Timer {
        interval: 420
        running: !BootState.firstBoot
        onTriggered: if (win.kxCode === -1) win.kxMessage = ""
    }
    Rectangle {
        anchors.fill: parent
        z: 9999999
        color: "#0b1018"
        visible: win.kxMessage !== ""
        MouseArea { anchors.fill: parent }
        Column {
            anchors.centerIn: parent
            spacing: 20
            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "mark.png"
                width: 72
                height: 72
                fillMode: Image.PreserveAspectFit
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: win.kxMessage
                font.family: semiBoldFont.name
                font.pixelSize: 22
                color: "#f4f7fc"
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#30c5f4"
                width: 44
                height: 3
                radius: 1.5
            }
        }
    }
