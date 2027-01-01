import QtQuick

Window {
    id: window

    width: 1280
    height: 720

    visible: true

    color: "black"

    title: "KinetiX Player"

    property int frameNumber: 0
    property int buttons: 0
    property bool sending: false
    property bool inputPending: false
    property int front: 0
    property bool loadingFrame: false

    function sendInput() {

        if (sending) {
            inputPending = true
            return
        }

        sending = true

        let request = new XMLHttpRequest()

        request.open(
            "POST",
            "http://127.0.0.1:47831/input"
        )

        request.onreadystatechange = function() {

            if (request.readyState !== 4)
                return

            sending = false

            if (inputPending) {
                inputPending = false
                sendInput()
            }
        }

        request.send(String(buttons))
    }

    function inputId(key) {

        switch (key) {

        case Qt.Key_Z:
            return 0

        case Qt.Key_A:
            return 1

        case Qt.Key_Shift:
            return 2

        case Qt.Key_Return:
        case Qt.Key_Enter:
            return 3

        case Qt.Key_Up:
            return 4

        case Qt.Key_Down:
            return 5

        case Qt.Key_Left:
            return 6

        case Qt.Key_Right:
            return 7

        case Qt.Key_X:
        case Qt.Key_Space:
            return 8

        case Qt.Key_S:
            return 9

        case Qt.Key_Q:
            return 10

        case Qt.Key_W:
            return 11
        }

        return -1
    }

    Item {
        anchors.fill: parent

        focus: true

        Keys.onPressed: function(event) {

            event.accepted = true

            if (event.isAutoRepeat)
                return

            if (event.key === Qt.Key_Escape) {
                window.buttons = 0
                window.sendInput()
                Qt.quit()
                return
            }

            let id = window.inputId(event.key)

            if (id >= 0) {

                window.buttons =
                    window.buttons | (1 << id)

                window.sendInput()
            }
        }

        Keys.onReleased: function(event) {

            event.accepted = true

            if (event.isAutoRepeat)
                return

            let id = window.inputId(event.key)

            if (id >= 0) {

                window.buttons =
                    window.buttons & ~(1 << id)

                window.sendInput()
            }
        }

        Image {
            id: frameA

            anchors.fill: parent

            fillMode: Image.PreserveAspectFit

            cache: false
            asynchronous: true
            smooth: false

            visible: window.front === 0

            onStatusChanged: {
                if (status === Image.Ready) {
                    window.front = 0
                    window.loadingFrame = false
                }

                if (status === Image.Error)
                    window.loadingFrame = false
            }
        }

        Image {
            id: frameB

            anchors.fill: parent

            fillMode: Image.PreserveAspectFit

            cache: false
            asynchronous: true
            smooth: false

            visible: window.front === 1

            onStatusChanged: {

                if (status === Image.Ready) {
                    window.front = 1
                    window.loadingFrame = false
                }

                if (status === Image.Error)
                    window.loadingFrame = false
            }
        }

        Timer {
            interval: 33

            running: true
            repeat: true

            onTriggered: {

                if (window.loadingFrame)
                    return

                window.loadingFrame = true

                window.frameNumber++

                let url =
                    "http://127.0.0.1:47831/frame?t=" +
                    window.frameNumber

                if (window.front === 0)
                    frameB.source = url
                else
                    frameA.source = url
            }
        }

        Timer {
            interval: 250

            running: true
            repeat: true

            onTriggered: {
                if (window.buttons !== 0)
                    window.sendInput()
            }
        }
    }


    PerformanceHUD {
        id: performanceHUD
        showCore: true
    }
}
