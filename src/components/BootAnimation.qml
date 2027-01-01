import QtQuick

Rectangle {
    id: root

    anchors.fill: parent

    color: "#000000"
    z: 100000

    property bool systemReady: false
    property bool introComplete: false
    property bool finishing: false

    signal finished()

    function checkReady() {
        if (introComplete && systemReady && !finishing) {
            finishing = true
            exitAnimation.start()
        }
    }

    onSystemReadyChanged: checkReady()

    MouseArea {
        anchors.fill: parent
    }

    Item {
        id: logoContainer

        anchors.centerIn: parent
        anchors.verticalCenterOffset: -18

        width: 215
        height: 215

        opacity: 0
        scale: 0.91

        Image {
            id: logo

            anchors.fill: parent

            source: "../mark.png"

            fillMode: Image.PreserveAspectFit

            smooth: true
            mipmap: true

            opacity: 0.82
        }

        // Moving highlight
        Item {
            id: highlight

            x: -70
            y: 0

            width: 65
            height: parent.height

            clip: true
            opacity: 0

            Image {
                x: -highlight.x
                y: 0

                width: logoContainer.width
                height: logoContainer.height

                source: "../mark.png"

                fillMode: Image.PreserveAspectFit

                smooth: true
                mipmap: true
            }
        }
    }

    Row {
        id: loadingDots

        anchors.horizontalCenter:
            parent.horizontalCenter

        anchors.bottom: parent.bottom
        anchors.bottomMargin: 105

        spacing: 12
        opacity: 0

        Repeater {
            model: 3

            Rectangle {
                id: dot

                required property int index

                width: 7
                height: 7
                radius: 3.5

                color: "#FFFFFF"
                opacity: 0.22

                SequentialAnimation {
                    running: root.visible &&
                             !root.finishing

                    loops: Animation.Infinite

                    PauseAnimation {
                        duration: dot.index * 140
                    }

                    NumberAnimation {
                        target: dot
                        property: "opacity"

                        from: 0.22
                        to: 1

                        duration: 300
                        easing.type: Easing.InOutSine
                    }

                    NumberAnimation {
                        target: dot
                        property: "opacity"

                        from: 1
                        to: 0.22

                        duration: 300
                        easing.type: Easing.InOutSine
                    }

                    PauseAnimation {
                        duration: 600 - dot.index * 140
                    }
                }
            }
        }
    }

    SequentialAnimation {
        id: intro

        running: true

        PauseAnimation {
            duration: 300
        }

        ParallelAnimation {
            NumberAnimation {
                target: logoContainer
                property: "opacity"

                from: 0
                to: 1

                duration: 800
                easing.type: Easing.OutCubic
            }

            NumberAnimation {
                target: logoContainer
                property: "scale"

                from: 0.91
                to: 1

                duration: 800
                easing.type: Easing.OutQuart
            }
        }

        ParallelAnimation {
            NumberAnimation {
                target: highlight
                property: "x"

                from: -70
                to: 225

                duration: 800
                easing.type: Easing.InOutSine
            }

            SequentialAnimation {
                NumberAnimation {
                    target: highlight
                    property: "opacity"

                    to: 0.85
                    duration: 180
                }

                PauseAnimation {
                    duration: 440
                }

                NumberAnimation {
                    target: highlight
                    property: "opacity"

                    to: 0
                    duration: 180
                }
            }
        }

        NumberAnimation {
            target: loadingDots
            property: "opacity"

            to: 1
            duration: 250
        }

        PauseAnimation {
            duration: 650
        }

        ScriptAction {
            script: {
                root.introComplete = true
                root.checkReady()
            }
        }
    }

    ParallelAnimation {
        id: exitAnimation

        NumberAnimation {
            target: root
            property: "opacity"

            to: 0
            duration: 550
            easing.type: Easing.InOutCubic
        }

        NumberAnimation {
            target: logoContainer
            property: "scale"

            to: 1.04
            duration: 550
            easing.type: Easing.OutCubic
        }

        onFinished: root.finished()
    }

    // Avoid trapping the user behind a stalled splash.
    Timer {
        interval: 12000
        running: true
        repeat: false

        onTriggered: {
            if (!root.finishing) {
                root.finishing = true
                intro.stop()
                exitAnimation.start()
            }
        }
    }
}
