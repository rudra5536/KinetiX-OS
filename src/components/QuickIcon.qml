import QtQuick

Canvas {
    id: root

    property string icon: ""
    property color iconColor: "#FFFFFF"

    width: 26
    height: 26

    onIconChanged: requestPaint()
    onIconColorChanged: requestPaint()

    onPaint: {
        var c = getContext("2d")

        c.clearRect(0, 0, width, height)
        c.save()

        c.scale(width / 24, height / 24)

        c.strokeStyle = root.iconColor
        c.fillStyle = root.iconColor
        c.lineWidth = 1.7
        c.lineCap = "round"
        c.lineJoin = "round"

        c.beginPath()

        switch (root.icon) {

        case "brightness":
            c.arc(12,12,4,0,Math.PI*2)

            for (var i=0; i<8; i++) {
                var a = i*Math.PI/4

                c.moveTo(
                    12+Math.cos(a)*7,
                    12+Math.sin(a)*7
                )

                c.lineTo(
                    12+Math.cos(a)*10,
                    12+Math.sin(a)*10
                )
            }
            break

        case "volume":
            c.moveTo(3,9)
            c.lineTo(7,9)
            c.lineTo(12,5)
            c.lineTo(12,19)
            c.lineTo(7,15)
            c.lineTo(3,15)
            c.closePath()

            c.moveTo(16,8)
            c.quadraticCurveTo(20,12,16,16)

            c.moveTo(19,5)
            c.quadraticCurveTo(25,12,19,19)
            break

        case "wifi":
            for(var r=5; r<=15; r+=5) {
                c.moveTo(
                    12+Math.cos(-2.35)*r,
                    19+Math.sin(-2.35)*r
                )
                c.arc(12,19,r,-2.35,-0.79)
            }

            c.moveTo(12,19)
            c.lineTo(12.2,19.2)
            break

        case "bluetooth":
            c.moveTo(6,6)
            c.lineTo(17,17)
            c.lineTo(12,22)
            c.lineTo(12,2)
            c.lineTo(17,7)
            c.lineTo(6,18)
            break

        case "performance":

            c.lineWidth = 1.8

            // Outer gauge
            c.beginPath()
            c.arc(
                12, 13, 9.5,
                Math.PI * 0.78,
                Math.PI * 2.22
            )
            c.stroke()

            // Precision tick marks
            c.beginPath()
            c.lineWidth = 1.5

            for (var i = 0; i < 5; i++) {
                var angle = Math.PI * (1 + i * 0.25)

                c.moveTo(
                    12 + Math.cos(angle) * 7,
                    13 + Math.sin(angle) * 7
                )

                c.lineTo(
                    12 + Math.cos(angle) * 5.8,
                    13 + Math.sin(angle) * 5.8
                )
            }

            c.stroke()

            // Gauge needle
            c.beginPath()
            c.lineWidth = 1.9

            c.moveTo(12, 13)
            c.lineTo(17.8, 9)

            c.stroke()

            // Center pivot
            c.beginPath()
            c.arc(12, 13, 1.65, 0, Math.PI * 2)
            c.fill()

            c.beginPath()
            break

        case "camera":
            c.moveTo(3,7)
            c.lineTo(7,7)
            c.lineTo(9,4)
            c.lineTo(15,4)
            c.lineTo(17,7)
            c.lineTo(21,7)
            c.lineTo(21,20)
            c.lineTo(3,20)
            c.closePath()

            c.moveTo(16,13)
            c.arc(12,13,4,0,Math.PI*2)
            break

        case "user":
            c.arc(12,7,4,0,Math.PI*2)
            c.moveTo(4,21)
            c.quadraticCurveTo(4,14,12,14)
            c.quadraticCurveTo(20,14,20,21)
            break

        case "power":
            c.arc(12,13,9,-1.05,4.19)
            c.moveTo(12,2)
            c.lineTo(12,12)
            break

        case "restart":
            c.arc(12,12,9,-2.5,2.8)
            c.moveTo(4,3)
            c.lineTo(4,9)
            c.lineTo(10,9)
            break

        case "close":
            c.moveTo(5,5)
            c.lineTo(19,19)
            c.moveTo(19,5)
            c.lineTo(5,19)
            break

        case "right":
            c.moveTo(9,5)
            c.lineTo(16,12)
            c.lineTo(9,19)
            break
        }

        c.stroke()
        c.restore()
    }
}
