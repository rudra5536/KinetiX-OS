import QtQuick
import QtCore
import "../components"

Item {
    id: root

    property string fontName: ""
    property string profileName: ""

    property int brightness: 100

    property int displayWidth: 1280
    property int displayHeight: 720

    property int gameCount: 0

    property bool navigationFocused: false

    property int category: 0
    property int selectedRow: 0

    property bool sidebarFocused: true

    property var systemData: ({})

    property alias nightLight: prefs.nightLight
    property alias reducedMotion: prefs.reducedMotion
    property alias clock24: prefs.clock24
    property alias invertMenu: prefs.invertMenu

    signal brightnessRequested(int value)
    signal navigationRequested()
    signal homeRequested()
    signal switchRequested()
    signal restartRequested()
    signal powerRequested()
    signal refreshRequested()

    Settings {
        id: prefs

        location: StandardPaths.writableLocation(
            StandardPaths.HomeLocation
        ) + "/.velocity-settings.ini"

        property bool nightLight: false
        property bool reducedMotion: false
        property bool clock24: false
        property bool invertMenu: false
    }

    property var categories: [
        {name:"General", icon:"settings"},
        {name:"Display", icon:"monitor"},
        {name:"Audio", icon:"volume-2"},
        {name:"Network", icon:"wifi"},
        {name:"Controller", icon:"gamepad-2"},
        {name:"Storage", icon:"hard-drive"},
        {name:"System", icon:"cpu"}
    ]

    function storageSize(mib) {
        if (mib === undefined)
            return "—"

        if (mib >= 1024)
            return (mib / 1024).toFixed(1) + " GiB"

        return mib + " MiB"
    }

    function info(label, value) {
        return {
            label:label,
            value:String(value),
            kind:"info"
        }
    }

    function action(label, command, value) {
        return {
            label:label,
            value:value || "",
            kind:"action",
            command:command
        }
    }

    function toggle(label, command, checked) {
        return {
            label:label,
            value:"",
            kind:"toggle",
            command:command,
            checked:checked
        }
    }


    function networkRows() {
        let result = []

        let net = systemData.internet || {}
        let devices = systemData.network || []

        result.push(
            info(
                "Internet",
                net.online === undefined
                    ? "Checking"
                    : net.online
                        ? "Connected"
                        : "Offline"
            )
        )

        for (let device of devices) {
            result.push(
                info(
                    device.wireless ? "Wi-Fi" : "Ethernet",
                    device.state === "up"
                        ? "Connected"
                        : device.state
                )
            )
        }

        if (net.dns !== undefined) {
            result.push(
                info(
                    "DNS",
                    net.dns ? "Available" : "Unavailable"
                )
            )
        }

        if (net.https !== undefined) {
            result.push(
                info(
                    "HTTPS",
                    net.https ? "Verified" : "Unavailable"
                )
            )
        }

        if (net.online && net.latency !== null) {
            result.push(
                info(
                    "Request time",
                    net.latency + " ms"
                )
            )
        }

        result.push(
            info(
                "Bluetooth",
                systemData.bluetooth > 0
                    ? "Adapter detected"
                    : "No adapter"
            )
        )

        result.push(action("Refresh", "refresh"))

        return result
    }

    function audioRows() {
        let result = []

        if (!systemData.audio)
            return [info("Audio", "Checking")]

        if (!systemData.audio.length)
            result.push(
                info("Audio device", "No device detected")
            )

        for (let device of systemData.audio)
            result.push(info("Audio device", device))

        result.push(action("Refresh", "refresh"))

        return result
    }

    function controllerRows() {
        let result = []

        let devices = systemData.controllers || []

        if (!devices.length)
            result.push(
                info("Gamepad", "No device detected")
            )

        for (let device of devices)
            result.push(info("Gamepad", device))

        result.push(
            toggle(
                "Invert menu navigation",
                "invert",
                prefs.invertMenu
            )
        )

        result.push(action("Refresh", "refresh"))

        return result
    }

    readonly property var rows: {

        let d = systemData

        switch(category) {

        case 0:
            return [
                info("Player", profileName),

                toggle(
                    "24-hour clock",
                    "clock",
                    prefs.clock24
                ),

                action("Switch player", "switch")
            ]

        case 1:
            return [
                {
                    label:"Brightness",
                    value:brightness + "%",
                    kind:"slider",
                    command:"brightness",
                    progress:brightness / 100
                },

                info(
                    "Display size",
                    displayWidth + " × " + displayHeight
                ),

                toggle(
                    "Night light",
                    "night",
                    prefs.nightLight
                ),

                toggle(
                    "Reduced motion",
                    "motion",
                    prefs.reducedMotion
                )
            ]

        case 2:
            return audioRows()

        case 3:
            return networkRows()

        case 4:
            return controllerRows()

        case 5:
            return [
                info(
                    "Storage type",
                    d.storageTotal === undefined
                        ? "Checking"
                        : d.persistent
                            ? "Data disk"
                            : "Live RAM"
                ),

                info(
                    "Capacity",
                    storageSize(d.storageTotal)
                ),

                info(
                    "Used",
                    storageSize(d.storageUsed)
                ),

                info(
                    "Available",
                    storageSize(d.storageFree)
                ),

                info(
                    "Installed games",
                    gameCount
                ),

                info(
                    "Backup disk",
                    d.backup === undefined
                        ? "Checking"
                        : d.backup ? "Connected" : "Unavailable"
                ),

                action("Refresh", "refresh")
            ]

        case 6:
            return [
                info("System", "KinetiX Velocity"),

                info("Kernel", d.kernel || "—"),

                info("Architecture", d.architecture || "—"),

                info("CPU cores", d.cores || "—"),

                info(
                    "Memory",
                    storageSize(d.memoryTotal)
                ),

                info(
                    "Available memory",
                    storageSize(d.memoryAvailable)
                ),

                action("Restart", "restart"),

                action("Power off", "power")
            ]
        }

        return []
    }

    function chooseCategory(index) {
        category = index
        sidebarFocused = true
        selectedRow = 0

        settingsList.positionViewAtBeginning()
        refreshRequested()
    }

    function execute(index) {
        if (!rows[index])
            return

        let row = rows[index]

        if (row.kind === "info")
            return

        selectedRow = index
        sidebarFocused = false

        switch(row.command) {

        case "clock":
            prefs.clock24 = !prefs.clock24
            break

        case "night":
            prefs.nightLight = !prefs.nightLight
            break

        case "motion":
            prefs.reducedMotion = !prefs.reducedMotion
            break

        case "invert":
            prefs.invertMenu = !prefs.invertMenu
            break

        case "switch":
            switchRequested()
            break

        case "restart":
            restartRequested()
            break

        case "power":
            powerRequested()
            break

        case "refresh":
            refreshRequested()
            break
        }

        prefs.sync()
    }

    function selectFirst() {
        for (let i=0; i<rows.length; i++) {
            if (rows[i].kind !== "info") {
                selectedRow = i
                sidebarFocused = false
                return
            }
        }
    }

    function moveRow(direction) {
        let next = selectedRow + direction

        while (next >= 0 && next < rows.length) {
            if (rows[next].kind !== "info") {
                selectedRow = next

                settingsList.positionViewAtIndex(
                    next,
                    ListView.Contain
                )

                return
            }

            next += direction
        }
    }

    function handleKey(k) {

        if (k === "back") {
            if (!sidebarFocused)
                sidebarFocused = true
            else
                homeRequested()

            return
        }

        if (sidebarFocused) {

            if (k === "up") {
                if (category === 0)
                    navigationRequested()
                else
                    chooseCategory(category - 1)
            }

            if (k === "down")
                chooseCategory(
                    Math.min(categories.length-1, category+1)
                )

            if (k === "right" || k === "ok")
                selectFirst()

            return
        }

        if (k === "up")
            moveRow(-1)

        if (k === "down")
            moveRow(1)

        let row = rows[selectedRow]

        if (!row)
            return

        if (row.kind === "slider") {

            if (k === "left")
                brightnessRequested(
                    Math.max(20,brightness-5)
                )

            if (k === "right")
                brightnessRequested(
                    Math.min(100,brightness+5)
                )

        } else {

            if (k === "left")
                sidebarFocused = true

            if (k === "ok")
                execute(selectedRow)
        }
    }

    onVisibleChanged: {
        if (visible) {
            refreshRequested()
            sidebarFocused = true
        }
    }

    Timer {
        interval: 5000
        running: root.visible
        repeat: true

        onTriggered: root.refreshRequested()
    }

    Rectangle {
        anchors.fill: parent
        color: "#0C151F"
    }

    // Settings sidebar
    Rectangle {
        id: sidebar

        width: 330
        height: parent.height

        color: "#131F2C"

        Rectangle {
            anchors.right: parent.right

            width: 1
            height: parent.height

            color: "#334150"
        }

        Column {
            x: 12
            y: 25

            spacing: 6

            Repeater {
                model: root.categories

                Rectangle {
                    id: section

                    required property int index
                    required property var modelData

                    width: 306
                    height: 65

                    radius: 4

                    property bool active:
                        root.category === index

                    color: active
                        ? "#254157"
                        : sidebarMouse.containsMouse
                            ? "#1C2B3A"
                            : "transparent"

                    Behavior on color {
                        ColorAnimation {
                            duration: root.reducedMotion
                                      ? 0 : 130
                        }
                    }

                    Rectangle {
                        visible: section.active

                        width: 5
                        height: parent.height

                        radius: 2

                        color: "#35C3EF"
                    }

                    Image {
                        x: 24

                        anchors.verticalCenter:
                            parent.verticalCenter

                        width: 29
                        height: 29

                        source: "../assets/icons/" +
                                section.modelData.icon +
                                ".png"

                        smooth: true

                        opacity: section.active ? 1 : 0.88
                    }

                    Text {
                        x: 75

                        anchors.verticalCenter:
                            parent.verticalCenter

                        text: section.modelData.name

                        font.family: root.fontName
                        font.pixelSize: 22
                        font.weight: Font.Medium

                        color: "#FFFFFF"
                    }

                    MouseArea {
                        id: sidebarMouse

                        anchors.fill: parent

                        hoverEnabled: true

                        cursorShape: Qt.PointingHandCursor

                        onClicked: root.chooseCategory(
                            section.index
                        )
                    }
                }
            }
        }
    }

    // Settings content
    Item {
        anchors.left: sidebar.right
        anchors.leftMargin: 28

        anchors.right: parent.right
        anchors.rightMargin: 28

        height: parent.height

        Text {
            x: 10
            y: 26

            text: root.categories[root.category].name

            font.family: root.fontName
            font.pixelSize: 35
            font.weight: Font.DemiBold

            color: "#FFFFFF"
        }

        ListView {
            id: settingsList

            y: 91

            width: parent.width
            height: parent.height - 100

            clip: true

            model: root.rows

            currentIndex: root.selectedRow

            boundsBehavior: Flickable.StopAtBounds

            delegate: SettingsRow {
                required property int index
                required property var modelData

                width: settingsList.width

                fontName: root.fontName

                label: modelData.label
                value: modelData.value || ""

                kind: modelData.kind

                checked: modelData.checked === true
                progress: modelData.progress || 0

                selected:
                    !root.sidebarFocused &&
                    !root.navigationFocused &&
                    root.selectedRow === index

                onActivated: root.execute(index)

                onAdjusted: function(value) {
                    root.selectedRow = index
                    root.sidebarFocused = false

                    root.brightnessRequested(
                        Math.round(value * 100)
                    )
                }
            }
        }
    }
}
