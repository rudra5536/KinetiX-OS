import QtQuick

Canvas {
    id: root

    property int iconType: 0
    property color iconColor: "#FFFFFF"

    width: 26
    height: 26

    onIconTypeChanged: requestPaint()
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

        switch (root.iconType) {

        // All games
        case 0:
            c.moveTo(7, 5)
            c.lineTo(17, 5)
            c.bezierCurveTo(20, 5, 21, 8, 22, 15)
            c.bezierCurveTo(23, 20, 20, 21, 17, 17)
            c.lineTo(15, 15)
            c.lineTo(9, 15)
            c.lineTo(7, 17)
            c.bezierCurveTo(4, 21, 1, 20, 2, 15)
            c.bezierCurveTo(3, 8, 4, 5, 7, 5)
            c.closePath()

            c.moveTo(5.5, 10)
            c.lineTo(9.5, 10)
            c.moveTo(7.5, 8)
            c.lineTo(7.5, 12)

            c.moveTo(15, 11)
            c.lineTo(15.2, 11)

            c.moveTo(18, 9)
            c.lineTo(18.2, 9)
            break

        // Installed
        case 1:
            c.moveTo(12, 3)
            c.lineTo(12, 15)
            c.moveTo(7, 10)
            c.lineTo(12, 15)
            c.lineTo(17, 10)

            c.moveTo(3, 15)
            c.lineTo(3, 20)
            c.lineTo(21, 20)
            c.lineTo(21, 15)
            break

        // Favorites
        case 2:
            for (var i = 0; i < 10; i++) {
                var angle = -Math.PI / 2 + i * Math.PI / 5
                var radius = i % 2 === 0 ? 10 : 4.8

                var px = 12 + Math.cos(angle) * radius
                var py = 12 + Math.sin(angle) * radius

                if (i === 0)
                    c.moveTo(px, py)
                else
                    c.lineTo(px, py)
            }

            c.closePath()
            break

        // Collections
        case 3:
            c.moveTo(12, 2)
            c.lineTo(22, 7)
            c.lineTo(12, 12)
            c.lineTo(2, 7)
            c.closePath()

            c.moveTo(2, 12)
            c.lineTo(12, 17)
            c.lineTo(22, 12)

            c.moveTo(2, 17)
            c.lineTo(12, 22)
            c.lineTo(22, 17)
            break

        // Filter
        case 4:
            c.moveTo(3, 4)
            c.lineTo(21, 4)
            c.lineTo(14, 12)
            c.lineTo(14, 19)
            c.lineTo(10, 21)
            c.lineTo(10, 12)
            c.closePath()
            break

        // Chevron down
        case 5:
            c.moveTo(5, 9)
            c.lineTo(12, 16)
            c.lineTo(19, 9)
            break
        }

        c.stroke()
        c.restore()
    }
}
