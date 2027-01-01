from pathlib import Path
import re

main = Path("src/Main.qml")
quick = Path("src/components/QuickAccess.qml")

s = main.read_text()
q = quick.read_text()

if "id: mediaGallery" in s:
    raise SystemExit("Gallery already installed.")

marker = "    signal screenshotRequested()"

if marker not in q:
    raise SystemExit("Screenshot signal not found.")

q = q.replace(
    marker,
    marker + "\n    signal galleryRequested()",
    1
)

old = "let available = [0,4,5,6,7,8]"

if old not in q:
    raise SystemExit("Navigation list missing.")

q = q.replace(
    old,
    "let available = [0,4,5,9,6,7,8]",
    1
)

marker = "        case 6:"

if marker not in q:
    raise SystemExit("Quick action handler missing.")

q = q.replace(
    marker,
    '''
        case 9:
            closeRequested()
            galleryRequested()
            break

''' + marker,
    1
)

marker = '''                    {
                        name:"Switch player",'''

if marker not in q:
    raise SystemExit("Switch player row missing.")

q = q.replace(
    marker,
    '''                    {
                        name:"Gallery",
                        icon:"images",
                        action:9
                    },
''' + marker,
    1
)

marker = '''                        icon: option.modelData.icon'''

if marker not in q:
    raise SystemExit("Option icon marker missing.")

q = q.replace(
    marker,
    marker + '''
                        visible: option.modelData.action !== 9
''',
    1
)

marker = '''                    Text {
                        x: 58

                        anchors.verticalCenter:
                            parent.verticalCenter

                        text: option.modelData.name'''

if marker not in q:
    raise SystemExit("Quick Access label missing.")

q = q.replace(
    marker,
    '''
                    Image {
                        x: 16

                        anchors.verticalCenter:
                            parent.verticalCenter

                        width: 26
                        height: 26

                        visible: option.modelData.action === 9

                        source: "../assets/icons/images.png"

                        smooth: true
                    }

''' + marker,
    1
)

# Compact the drawer to accommodate the new row.

q = q.replace("height: 52", "height: 46")
q = q.replace("height: 49", "height: 43")
q = q.replace("            spacing: 6", "            spacing: 4")

marker = "    property bool showMenu: false"

if marker not in s:
    raise SystemExit("Menu property not found.")

s = s.replace(
    marker,
    marker + '''

    property bool galleryOpen: false

    function openMediaGallery() {
        if (modal !== "" || bootAnimating)
            return

        showMenu = false
        galleryOpen = true
        mediaGallery.openGallery()
    }
''',
    1
)

marker = "            onScreenshotRequested: screenshotDelay.restart()"

if marker not in s:
    raise SystemExit("Quick Access screenshot handler missing.")

s = s.replace(
    marker,
    marker + '''

            onGalleryRequested: win.openMediaGallery()
''',
    1
)

marker = "        if (k === \"menu\") {"

if marker not in s:
    raise SystemExit("Menu key handler missing.")

s = s.replace(
    marker,
    '''
        if (galleryOpen) {

            if (k === "menu") {
                galleryOpen = false
                return
            }

            mediaGallery.handleKey(k)
            return
        }

''' + marker,
    1
)

marker = '''        Rectangle {
            visible: win.notice !== ""'''

if marker not in s:
    raise SystemExit("Toast marker missing.")

gallery = '''
        MediaGallery {
            id: mediaGallery

            anchors.fill: parent

            visible: win.galleryOpen &&
                     win.modal === ""

            fontName: mainFont.name

            z: 500

            onCloseRequested: {
                win.galleryOpen = false
                stage.forceActiveFocus()
            }

            onRequest: function(operation, data) {

                win.api(
                    operation,
                    data,
                    function(result) {

                        if (operation === "gallery-list") {
                            mediaGallery.receive(result)
                            return
                        }

                        if (result.ok) {
                            mediaGallery.refresh()
                        } else {
                            mediaGallery.errorText =
                                result.error ||
                                "Gallery operation failed"
                        }
                    }
                )
            }
        }

'''

s = s.replace(marker, gallery + marker, 1)

# Keyboard shortcuts
pattern = r'Keys\.onPressed:\s*event\s*=>\s*\{'

match = re.search(pattern, s)

if not match:
    raise SystemExit(
        "Keyboard handler format differs. No UI changes made."
    )

shortcuts = '''

            if (win.modal === "" && !win.bootAnimating) {

                if (event.key === Qt.Key_F7) {

                    event.accepted = true

                    if (!event.isAutoRepeat) {
                        if (win.galleryOpen)
                            win.galleryOpen = false
                        else
                            win.openMediaGallery()
                    }

                    return
                }

                if (win.galleryOpen) {

                    if (event.key === Qt.Key_Delete) {
                        event.accepted = true

                        if (!event.isAutoRepeat)
                            win.key("trash")

                        return
                    }

                    if (event.key === Qt.Key_T) {
                        event.accepted = true

                        if (!event.isAutoRepeat)
                            win.key("toggleTrash")

                        return
                    }
                }
            }
'''

s = s[:match.end()] + shortcuts + s[match.end():]

main.write_text(s)
quick.write_text(q)

print("KinetiX Media Gallery integrated.")
print("Quick Access updated.")
print("F7 shortcut installed.")
