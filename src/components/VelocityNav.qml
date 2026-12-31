import QtQuick

Row {
    id: nav
    property int activePage: 0
    property int focusedPage: -1
    signal chosen(int page)
    spacing: 8
    Repeater {
        model: ["Home","Library","Store","Settings"]
        Item {
            id: button
            required property int index
            required property string modelData
            width: 54
            height: nav.height
            property bool active: nav.activePage === index
            property bool marked: pad.containsMouse || (!nav.pointerInside && nav.focusedPage === index)
            Accessible.name: modelData
            Accessible.role: Accessible.Button
            Accessible.onPressAction: nav.chosen(index)
            Rectangle {
                anchors.centerIn: parent
                width: 40; height: 40; radius: 20
                color: "#32ffffff"
                opacity: button.active ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }
            Canvas {
                width: 26; height: 26
                anchors.centerIn: parent
                opacity: button.active || button.marked ? 1 : 0.74
                Behavior on opacity { NumberAnimation { duration: 100 } }
                onPaint: {
                    var c = getContext("2d")
                    c.clearRect(0,0,26,26)
                    c.strokeStyle = "#ffffff"
                    c.lineWidth = 1.8
                    c.lineCap = "round"
                    c.lineJoin = "round"
                    c.beginPath()
                    switch (button.index) {
                    case 0:
                        c.moveTo(3,11); c.lineTo(13,3); c.lineTo(23,11)
                        c.lineTo(23,22); c.lineTo(16,22); c.lineTo(16,15)
                        c.lineTo(10,15); c.lineTo(10,22); c.lineTo(3,22)
                        c.closePath()
                        break
                    case 1:
                        c.rect(3.5,4,5,18); c.rect(11,4,4,18)
                        c.moveTo(17,5); c.lineTo(20,4); c.lineTo(24,21)
                        c.lineTo(21,22); c.closePath()
                        break
                    case 2:
                        c.moveTo(5,8); c.lineTo(21,8); c.lineTo(23,22)
                        c.lineTo(3,22); c.closePath()
                        c.moveTo(9,11); c.lineTo(9,7)
                        c.arc(13,7,4,Math.PI,2*Math.PI,false); c.lineTo(17,11)
                        break
                    case 3:
                        for (var j=0;j<32;j++) {
                            var a=(j-0.5)*Math.PI/16
                            var r=(j%4<2)?11:8.6
                            var px=13+r*Math.cos(a), py=13+r*Math.sin(a)
                            if(j===0)c.moveTo(px,py)
                            else c.lineTo(px,py)
                        }
                        c.closePath()
                        c.moveTo(16.5,13); c.arc(13,13,3.5,0,2*Math.PI,false)
                    }
                    c.stroke()
                }
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 2
                height: 2; radius: 1; color: "white"
                width: button.marked ? 24 : 0
                Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
            }
            MouseArea {
                id: pad
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: nav.hovered = button.index
                onExited: if (nav.hovered === button.index) nav.hovered = -1
                onClicked: nav.chosen(button.index)
            }
        }
    }
    property int hovered: -1
    readonly property bool pointerInside: hovered >= 0
}
