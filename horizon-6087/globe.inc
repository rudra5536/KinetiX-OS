                // Additional action beside the four centered tabs.
                Item {
                    id: kxBrowser
                    width: 48
                    height: 48
                    x: Math.min(parent.width - width, parent.width/2 + 152)
                    anchors.verticalCenter: parent.verticalCenter
                    z: 500
                    visible: win.modal === "" && !win.galleryOpen && !win.showMenu
                    Rectangle {
                        anchors.fill: parent
                        radius: 24
                        color: win.kxGlobe && win.navFocus || browserHit.pressed ? "#33ffffff" : "transparent"
                    }
                    Image {
                        anchors.centerIn: parent
                        width: 25
                        height: 25
                        source: "kx87-globe.png"
                        smooth: true
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: 22
                        height: 2
                        color: "#ffffff"
                        visible: browserHit.containsMouse
                    }
                    MouseArea {
                        id: browserHit
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.kxOpen(112,"Opening Firefox")
                    }
                }
