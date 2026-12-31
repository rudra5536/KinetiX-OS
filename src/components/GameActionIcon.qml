import QtQuick

Canvas {
    id: root

    property string icon: "play"
    property color iconColor: "#FFFFFF"
    property bool filled: false

    width: 28
    height: 28

    onIconChanged: requestPaint()
    onIconColorChanged: requestPaint()
    onFilledChanged: requestPaint()

    onPaint: {
        var c = getContext("2d")

        c.clearRect(0, 0, width, height)

        c.save()
        c.scale(width / 24, height / 24)

        c.strokeStyle = root.iconColor
        c.fillStyle = root.iconColor

        c.lineWidth = 1.8
        c.lineJoin = "round"
        c.lineCap = "round"

        c.beginPath()

        if (root.icon === "play") {
            c.moveTo(5, 3)
            c.lineTo(21, 12)
            c.lineTo(5, 21)
            c.closePath()
            c.fill()
        }

        else if (root.icon === "heart") {
            c.moveTo(12, 21)

            c.bezierCurveTo(
                9, 18, 2, 13, 2, 8
            )

            c.bezierCurveTo(
                2, 2, 9, 1, 12, 6
            )

            c.bezierCurveTo(
                15, 1, 22, 2, 22, 8
            )

            c.bezierCurveTo(
                22, 13, 15, 18, 12, 21
            )

            c.closePath()

            if (root.filled)
                c.fill()
            else
                c.stroke()
        }

        else if (root.icon === "settings") {
            for (var i = 0; i < 32; i++) {
                var angle = i * Math.PI / 16
                var radius = i % 4 < 2 ? 10 : 8

                var x = 12 + Math.cos(angle) * radius
                var y = 12 + Math.sin(angle) * radius

                if (i === 0)
                    c.moveTo(x, y)
                else
                    c.lineTo(x, y)
            }

            c.closePath()
            c.stroke()

            c.beginPath()
            c.arc(12, 12, 3.5, 0, Math.PI * 2)
            c.stroke()
        }

        else if (root.icon === "info") {
            c.arc(12, 12, 10, 0, Math.PI * 2)
            c.stroke()

            c.beginPath()

            c.moveTo(12, 11)
            c.lineTo(12, 17)

            c.moveTo(12, 7)
            c.lineTo(12, 7.2)

            c.stroke()
        }

        c.restore()
    }
}
