import QtQuick
import ".."
import QtQuick.Controls
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import "../../modules"
import "../../modules/common"
import "../../motion"

Item {
    id: settingsSection
    anchors.fill: parent

    property var root: null
    property var panel: null
    property var dashboardContent: null

    // Robust theme fallback bindings (never throws TypeError even if bound asynchronously)
    readonly property var themeRoot: (root && root.ink) ? root : (dashboardContent && dashboardContent.root ? dashboardContent.root : null)
    readonly property color inkCol: (themeRoot && themeRoot.ink) ? themeRoot.ink : "#ded0bc"
    readonly property color paperCol: (themeRoot && themeRoot.paper) ? themeRoot.paper : "#181715"
    readonly property color sealCol: (themeRoot && themeRoot.seal) ? themeRoot.seal : "#de7e3b"
    readonly property color fillIdleCol: (themeRoot && themeRoot.fillIdle) ? themeRoot.fillIdle : Qt.rgba(0, 0, 0, 0.12)
    readonly property color fillHoverCol: (themeRoot && themeRoot.fillHover) ? themeRoot.fillHover : Qt.rgba(sealCol.r, sealCol.g, sealCol.b, 0.16)
    readonly property color cardBgCol: Qt.rgba(paperCol.r, paperCol.g, paperCol.b, 0.75)
    readonly property color cardBorderCol: "transparent"
    readonly property string fontFam: (themeRoot && themeRoot.barFont) ? themeRoot.barFont : "Google Sans"

    readonly property bool isBarPill: themeRoot ? themeRoot.isBarPill : true
    readonly property bool isBarNotch: themeRoot ? themeRoot.isBarNotch : false
    readonly property bool isBarVignette: themeRoot ? themeRoot.isBarVignette : false
    readonly property string currentSliderStyle: (themeRoot && themeRoot.sliderStyle) ? themeRoot.sliderStyle : "android17"
    property real demoSliderVal: 65

    readonly property string currentClockVizLabel: {
        var s = (themeRoot && themeRoot.clockVisualizerStyle) ? themeRoot.clockVisualizerStyle : "ticks"
        switch (s) {
            case "waveform": return "Wave"
            case "orbit": return "Orbit"
            case "constellation":
            case "aurora": return "Starweb"
            default: return "Ticks"
        }
    }

    // Display Projection state (via qs-project-ctl)
    readonly property string projectctlPath: Quickshell.env("HOME") + "/.config/quickshell/bin/qs-project-ctl"
    property string projectMode: "extend"
    property string projectLabel: "Extend"
    property bool projectHasExternal: false
    property string projectInternalName: ""
    property string projectExternalName: ""
    property string _pendingProjectMode: ""

    function applyProjectPayload(rawText) {
        try {
            var data = JSON.parse(rawText.trim())
            projectMode = data.mode || "extend"
            projectLabel = data.label || "Extend"
            projectHasExternal = (data.has_external === true)
            projectInternalName = data.internal || ""
            projectExternalName = data.external || ""
        } catch (e) {}
    }

    function setProjectMode(mode) {
        _pendingProjectMode = mode
        projectSetProc.running = false
        projectSetProc.running = true
    }

    Process {
        id: projectStatusProc
        command: [settingsSection.projectctlPath, "status"]
        stdout: StdioCollector {
            onStreamFinished: settingsSection.applyProjectPayload(this.text)
        }
    }

    Process {
        id: projectSetProc
        command: [settingsSection.projectctlPath, "set", settingsSection._pendingProjectMode]
        stdout: StdioCollector {
            onStreamFinished: settingsSection.applyProjectPayload(this.text)
        }
    }

    Component.onCompleted: projectStatusProc.running = true
    onVisibleChanged: {
        if (visible) {
            projectStatusProc.running = false
            projectStatusProc.running = true
        }
    }

    function setShellStyle(style) {
        if (themeRoot) {
            themeRoot.barShellStyle = style
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    function setSliderStyle(style) {
        if (themeRoot) {
            themeRoot.sliderStyle = style
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    function setBarColor(colorId) {
        if (themeRoot) {
            themeRoot.barColor = colorId
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    readonly property string currentWatchFaceStyle: (themeRoot && themeRoot.clockWatchFaceStyle) ? themeRoot.clockWatchFaceStyle : "chronometer"

    function setClockWatchFaceStyle(style) {
        if (themeRoot) {
            themeRoot.clockWatchFaceStyle = style
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    function setBarPosition(pos) {
        if (themeRoot) {
            themeRoot.barPosition = pos
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    function toggleBarBorder() {
        if (themeRoot) {
            themeRoot.barBorderEnabled = !themeRoot.barBorderEnabled
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    function toggleTooltipBorder() {
        if (themeRoot) {
            themeRoot.panelTooltipBorderEnabled = !themeRoot.panelTooltipBorderEnabled
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    function setClock12h(val) {
        if (themeRoot) {
            themeRoot.clock12h = val
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    function setClockVisualizerStyle(style) {
        if (themeRoot) {
            themeRoot.clockVisualizerStyle = style
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    function setWeatherImperial(val) {
        if (themeRoot) {
            themeRoot.weatherImperial = val
            if (typeof themeRoot.saveWidgets === "function") themeRoot.saveWidgets()
        }
    }

    function openThemes() {
        if (dashboardContent) dashboardContent.activeDetailView = "theme"
        if (themeRoot) themeRoot.dashboardDetail = "theme"
    }

    function openWallpapers() {
        if (dashboardContent) dashboardContent.activeDetailView = "wallpaper"
        if (themeRoot) themeRoot.dashboardDetail = "wallpaper"
    }

    signal closeRequested()

    property string selectedCat: "bar_style" // "bar_style", "layout", "appearance", "dashboard", "about"
    property string searchQuery: ""

    focus: visible
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape || event.key === Qt.Key_X) {
            closeRequested()
            event.accepted = true
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // ── TWO-COLUMN SETTINGS LAYOUT (Android / Material 3 Expressive Design) ──
    // ═════════════════════════════════════════════════════════════════════════
    Row {
        id: columnsRow
        anchors.fill: parent
        spacing: 12

        // ═════════════════════════════════════════════════════════════════════
        // ── LEFT COLUMN: CATEGORIES GROUPED LIST WITH ADAPTIVE CORNERS ──────
        // ═════════════════════════════════════════════════════════════════════
        Rectangle {
            id: leftColContainer
            width: 270
            height: columnsRow.height
            radius: 20
            color: settingsSection.cardBgCol
            border.width: 0
            border.color: "transparent"
            clip: true

            Column {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 8

                // ── Search Settings Bar (Pill with icon) ──
                Rectangle {
                    width: parent.width
                    height: 34
                    radius: 17
                    color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.06)
                    border.width: 0
                    border.color: "transparent"

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        IconText {
                            text: "search"
                            font.pixelSize: 15
                            color: searchInput.activeFocus ? settingsSection.sealCol : settingsSection.inkCol
                            opacity: searchInput.activeFocus ? 1.0 : 0.6
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        TextInput {
                            id: searchInput
                            width: parent.width - 24
                            anchors.verticalCenter: parent.verticalCenter
                            font.family: settingsSection.fontFam
                            font.pixelSize: 11
                            color: settingsSection.inkCol
                            clip: true
                            onTextChanged: settingsSection.searchQuery = text.trim().toLowerCase()

                            Text {
                                anchors.fill: parent
                                visible: !searchInput.text && !searchInput.activeFocus
                                text: "Search settings"
                                font.family: settingsSection.fontFam
                                font.pixelSize: 11
                                color: settingsSection.inkCol
                                opacity: 0.45
                            }
                        }
                    }
                }

                // ── Categories Scrollable List ──
                Flickable {
                    id: categoriesFlickable
                    width: parent.width
                    height: parent.height - 34 - parent.spacing
                    contentHeight: categoriesCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: categoriesCol
                        width: parent.width
                        spacing: 8

                        // ── GROUP 1: SHELL & BAR (Bar Style, Position & Layout) ──
                        Column {
                            width: parent.width
                            spacing: 2
                            visible: settingsSection.searchQuery === "" || "bar style notch frame pill position layout edge slider ios android minimal block".indexOf(settingsSection.searchQuery) >= 0

                            // Item 1: Bar Style (Top of Group 1)
                            CategoryTile {
                                catId: "bar_style"
                                catTitle: "Bar Style"
                                catSubtitle: settingsSection.isBarVignette ? "Vignette" : (settingsSection.isBarNotch ? "Notch" : "Pill")
                                catIcon: "view_quilt"
                                iconTint: settingsSection.sealCol
                                isFirstInGroup: true
                                isLastInGroup: false
                                currentSelectedCat: settingsSection.selectedCat
                                onTileClicked: settingsSection.selectCategory("bar_style")
                            }

                            // Item 2: Slider Style (Middle of Group 1)
                            CategoryTile {
                                catId: "slider_style"
                                catTitle: "Slider Style"
                                catSubtitle: {
                                    switch (settingsSection.currentSliderStyle) {
                                        case "android17": return "Android 17"
                                        case "ios": return "iOS Capsule"
                                        case "android12": return "Android 12"
                                        case "minimal": return "Comet Pulse"
                                        case "blocky": return "Kinetic Equalizer"
                                        default: return "Android 17"
                                    }
                                }
                                catIcon: "tune"
                                iconTint: (settingsSection.themeRoot && settingsSection.themeRoot.color02) ? settingsSection.themeRoot.color02 : "#60a5fa"
                                isFirstInGroup: false
                                isLastInGroup: false
                                currentSelectedCat: settingsSection.selectedCat
                                onTileClicked: settingsSection.selectCategory("slider_style")
                            }

                            // Item 3: Position & Borders (Bottom of Group 1)
                            CategoryTile {
                                catId: "layout"
                                catTitle: "Position & Borders"
                                catSubtitle: ((settingsSection.themeRoot ? settingsSection.themeRoot.barPosition : "top") === "top" ? "Top" : "Bottom") + ", borders"
                                catIcon: "dock_to_bottom"
                                iconTint: (settingsSection.themeRoot && settingsSection.themeRoot.color01) ? settingsSection.themeRoot.color01 : "#fbbf24"
                                isFirstInGroup: false
                                isLastInGroup: true
                                currentSelectedCat: settingsSection.selectedCat
                                onTileClicked: settingsSection.selectCategory("layout")
                            }
                        }

                        // ── GROUP 2: APPEARANCE (Wallpapers, Themes, Colors) ──
                        Column {
                            width: parent.width
                            spacing: 2
                            visible: settingsSection.searchQuery === "" || "wallpaper themes colors appearance scheme".indexOf(settingsSection.searchQuery) >= 0

                            CategoryTile {
                                catId: "appearance"
                                catTitle: "Wallpaper & Style"
                                catSubtitle: "Themes, colors, wallpaper"
                                catIcon: "palette"
                                iconTint: (settingsSection.themeRoot && settingsSection.themeRoot.color06) ? settingsSection.themeRoot.color06 : "#f472b6"
                                isFirstInGroup: true
                                isLastInGroup: true
                                currentSelectedCat: settingsSection.selectedCat
                                onTileClicked: settingsSection.selectCategory("appearance")
                            }
                        }

                        // ── GROUP 3: DISPLAY & DASHBOARD ──
                        Column {
                            width: parent.width
                            spacing: 2
                            visible: settingsSection.searchQuery === "" || "dashboard clock format visualizer weather temperature orbital pomodoro media display project mirror extend second pc screen monitor".indexOf(settingsSection.searchQuery) >= 0

                            // Item 1: Display & Projection
                            CategoryTile {
                                catId: "display"
                                catTitle: "Display & Project"
                                catSubtitle: settingsSection.projectLabel
                                catIcon: "cast"
                                iconTint: (settingsSection.themeRoot && settingsSection.themeRoot.color03) ? settingsSection.themeRoot.color03 : "#10b981"
                                isFirstInGroup: true
                                isLastInGroup: false
                                currentSelectedCat: settingsSection.selectedCat
                                onTileClicked: settingsSection.selectCategory("display")
                            }

                            // Item 2: Dashboard Customization
                            CategoryTile {
                                catId: "dashboard"
                                catTitle: "Dashboard"
                                catSubtitle: ((settingsSection.themeRoot ? settingsSection.themeRoot.clock12h : false) ? "12h" : "24h") + " • " + settingsSection.currentClockVizLabel
                                catIcon: "dashboard_customize"
                                iconTint: (settingsSection.themeRoot && settingsSection.themeRoot.color04) ? settingsSection.themeRoot.color04 : "#a78bfa"
                                isFirstInGroup: false
                                isLastInGroup: true
                                currentSelectedCat: settingsSection.selectedCat
                                onTileClicked: settingsSection.selectCategory("dashboard")
                            }
                        }

                        // ── GROUP 4: ABOUT SYSTEM ──
                        Column {
                            width: parent.width
                            spacing: 2
                            visible: settingsSection.searchQuery === "" || "about system desktop device shell specs".indexOf(settingsSection.searchQuery) >= 0

                            CategoryTile {
                                catId: "about"
                                catTitle: "About Shell"
                                catSubtitle: "Wayland, Quickshell V2"
                                catIcon: "info"
                                iconTint: (settingsSection.themeRoot && settingsSection.themeRoot.color04) ? settingsSection.themeRoot.color04 : "#34d399"
                                isFirstInGroup: true
                                isLastInGroup: true
                                currentSelectedCat: settingsSection.selectedCat
                                onTileClicked: settingsSection.selectCategory("about")
                            }
                        }
                    }
                }
            }
        } // end leftColContainer

        // ═════════════════════════════════════════════════════════════════════
        // ── RIGHT COLUMN: SETTINGS OPTIONS & DETAIL CARDS ───────────────────
        // ═════════════════════════════════════════════════════════════════════
        Rectangle {
            id: rightColContainer
            width: columnsRow.width - leftColContainer.width - columnsRow.spacing
            height: columnsRow.height
            radius: 20
            color: settingsSection.cardBgCol
            border.width: 0
            border.color: "transparent"
            clip: true

            // Top Header Bar
            Item {
                id: rightTopBar
                anchors.top: parent.top
                anchors.topMargin: 9
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.rightMargin: 14
                height: 28

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Text {
                        text: {
                            switch (settingsSection.selectedCat) {
                                case "bar_style": return "Bar Presentation Style"
                                case "slider_style": return "Slider Appearance Style"
                                case "display": return "Display & Projection"
                                case "layout": return "Position & Structural Borders"
                                case "appearance": return "Wallpaper & Color Scheme"
                                case "dashboard": return "Dashboard Customization"
                                case "about": return "About Shell & Desktop"
                                default: return "Settings"
                            }
                        }
                        font.family: settingsSection.fontFam
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: settingsSection.inkCol
                    }
                }

                // Done / Apply Pill
                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    height: 26
                    width: doneRow.implicitWidth + 18
                    radius: 13
                    color: doneMa.containsMouse ? settingsSection.fillHoverCol : Qt.rgba(settingsSection.sealCol.r, settingsSection.sealCol.g, settingsSection.sealCol.b, 0.15)
                    scale: doneMa.pressed ? 0.92 : 1.0
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
                    Behavior on color { ColorAnimation { duration: 150 } }

                    Row {
                        id: doneRow
                        anchors.centerIn: parent
                        spacing: 4
                        IconText {
                            text: "check"
                            font.pixelSize: 12
                            color: settingsSection.sealCol
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: "Done"
                            font.family: settingsSection.fontFam
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: settingsSection.sealCol
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: doneMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: settingsSection.closeRequested()
                    }
                }
            }

            // Options Body Container with Spring Page Transition
            Item {
                id: rightContentArea
                anchors.top: rightTopBar.bottom
                anchors.topMargin: 6
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 10
                clip: true

                // Spring transition animation when switching category
                transform: Translate {
                    id: catSlideTrans
                    y: 0
                }

                ParallelAnimation {
                    id: catSwitchAnim
                    NumberAnimation { target: rightContentArea; property: "opacity"; from: 0.1; to: 1.0; duration: 220; easing.type: Easing.OutQuad }
                    NumberAnimation { target: rightContentArea; property: "scale"; from: 0.97; to: 1.0; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.35 }
                    NumberAnimation { target: catSlideTrans; property: "y"; from: 12; to: 0; duration: 260; easing.type: Easing.OutBack; easing.overshoot: 1.35 }
                }

                // ─────────────────────────────────────────────────────────────
                // ── CATEGORY 1: BAR PRESENTATION STYLE (Pill / Notch / Frame) 
                // ─────────────────────────────────────────────────────────────
                Flickable {
                    anchors.fill: parent
                    visible: settingsSection.selectedCat === "bar_style"
                    contentHeight: barStyleCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: barStyleCol
                        width: parent.width
                        spacing: 8

                        // ── Pill Card (Floating Island) ──
                        StyleOptionCard {
                            title: "Pill (Floating Island)"
                            subtitle: "Signature centered floating pill with rounded borders"
                            badgeText: "Floating"
                            isSelected: settingsSection.isBarPill
                            onCardClicked: settingsSection.setShellStyle("pill")

                            // Preview box: floating pill
                            Rectangle {
                                width: 70; height: 38; radius: 6
                                color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.08)
                                border.width: 0
                                clip: true
                                Rectangle {
                                    anchors.top: parent.top; anchors.topMargin: 4
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 38; height: 7; radius: 3.5
                                    color: settingsSection.isBarPill ? settingsSection.sealCol : settingsSection.inkCol
                                }
                            }
                        }

                        // ── Notch Card (Attached Bezel) ──
                        StyleOptionCard {
                            title: "Notch (Attached Bezel)"
                            subtitle: "Flush against monitor edge with slanted bottom curves"
                            badgeText: "Bezel"
                            isSelected: settingsSection.isBarNotch
                            onCardClicked: settingsSection.setShellStyle("notch")

                            // Preview box: top notch flush to edge
                            Rectangle {
                                width: 70; height: 38; radius: 6
                                color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.08)
                                border.width: 0
                                clip: true
                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    width: 44; height: 9
                                    color: settingsSection.isBarNotch ? settingsSection.sealCol : settingsSection.inkCol
                                    bottomLeftRadius: 5; bottomRightRadius: 5
                                }
                            }
                        }

                        // ── Vignette Card (Cardless Edge Fade) ──
                        StyleOptionCard {
                            title: "Vignette (Cardless Edge)"
                            subtitle: "Dark edge gradient with floating cardless elements"
                            badgeText: "Cardless"
                            isSelected: settingsSection.isBarVignette
                            onCardClicked: settingsSection.setShellStyle("vignette")

                            // Preview box: dark top gradient with floating element dots
                            Rectangle {
                                width: 70; height: 38; radius: 6
                                color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.08)
                                border.width: 0
                                clip: true
                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 16
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.72) }
                                        GradientStop { position: 1.0; color: "transparent" }
                                    }
                                }
                                Row {
                                    anchors.top: parent.top; anchors.topMargin: 4
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: 6
                                    Rectangle { width: 10; height: 3; radius: 1.5; color: settingsSection.isBarVignette ? settingsSection.sealCol : settingsSection.inkCol }
                                    Rectangle { width: 14; height: 3; radius: 1.5; color: settingsSection.isBarVignette ? settingsSection.sealCol : settingsSection.inkCol }
                                    Rectangle { width: 8; height: 3; radius: 1.5; color: settingsSection.isBarVignette ? settingsSection.sealCol : settingsSection.inkCol }
                                }
                            }
                        }
                    }
                }

                // ─────────────────────────────────────────────────────────────
                // ── CATEGORY: SLIDER APPEARANCE STYLE (Android 17, iOS, Android 12, etc.)
                // ─────────────────────────────────────────────────────────────
                Flickable {
                    anchors.fill: parent
                    visible: settingsSection.selectedCat === "slider_style"
                    contentHeight: sliderStyleCol.implicitHeight + 20
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: sliderStyleCol
                        width: parent.width
                        spacing: 8

                        // ── Interactive Live Preview Box ──
                        Rectangle {
                            width: parent.width
                            height: 82
                            radius: 14
                            color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.05)
                            border.width: 0
                            border.color: Qt.rgba(settingsSection.sealCol.r, settingsSection.sealCol.g, settingsSection.sealCol.b, 0.25)

                            Column {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                Item {
                                    width: parent.width
                                    height: 16

                                    Row {
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 6
                                        IconText {
                                            text: "tune"
                                            font.pixelSize: 13
                                            color: settingsSection.sealCol
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                        Text {
                                            text: "Interactive Live Preview"
                                            font.family: settingsSection.fontFam
                                            font.pixelSize: 11
                                            font.weight: Font.Bold
                                            color: settingsSection.inkCol
                                            anchors.verticalCenter: parent.verticalCenter
                                        }
                                    }

                                    Text {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: Math.round(settingsSection.demoSliderVal) + "%"
                                        font.family: settingsSection.fontFam
                                        font.pixelSize: 11
                                        font.weight: Font.Bold
                                        color: settingsSection.sealCol
                                    }
                                }

                                Item {
                                    width: parent.width
                                    height: 34

                                    StyledSliderTrack {
                                        id: liveDemoTrack
                                        anchors.fill: parent
                                        root: settingsSection.themeRoot
                                        value: settingsSection.demoSliderVal
                                        sliding: liveDemoMa.pressed
                                        accentColor: settingsSection.sealCol
                                        style: settingsSection.currentSliderStyle
                                    }

                                    MouseArea {
                                        id: liveDemoMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor

                                        function updateVal(mouse) {
                                            var pct = Math.max(0, Math.min(100, Math.round((mouse.x / width) * 100)))
                                            settingsSection.demoSliderVal = pct
                                        }

                                        onPressed: (mouse) => updateVal(mouse)
                                        onPositionChanged: (mouse) => { if (pressed) updateVal(mouse) }
                                    }
                                }
                            }
                        }

                        // ── Style 1: Android 17 (Default Split Track) ──
                        StyleOptionCard {
                            title: "Android 17"
                            subtitle: "Modern split track with dynamic gap and taller accent pill handle"
                            badgeText: "Default"
                            isSelected: settingsSection.currentSliderStyle === "android17"
                            onCardClicked: settingsSection.setSliderStyle("android17")

                            Item {
                                anchors.centerIn: parent
                                width: 66
                                height: 26

                                StyledSliderTrack {
                                    anchors.fill: parent
                                    root: settingsSection.themeRoot
                                    value: 65
                                    accentColor: settingsSection.sealCol
                                    style: "android17"
                                }
                            }
                        }

                        // ── Style 2: iOS Fluid Capsule ──
                        StyleOptionCard {
                            title: "iOS Fluid Capsule"
                            subtitle: "Full-bleed continuous pill fill with spring dynamic expansion when touched"
                            badgeText: "Fluid"
                            isSelected: settingsSection.currentSliderStyle === "ios"
                            onCardClicked: settingsSection.setSliderStyle("ios")

                            Item {
                                anchors.centerIn: parent
                                width: 66
                                height: 26

                                StyledSliderTrack {
                                    anchors.fill: parent
                                    root: settingsSection.themeRoot
                                    value: 65
                                    accentColor: settingsSection.sealCol
                                    style: "ios"
                                }
                            }
                        }

                        // ── Style 3: Android 12 (Material You) ──
                        StyleOptionCard {
                            title: "Android 12 (Material You)"
                            subtitle: "Bold continuous thick track with recessed contrasting thumb pill indicator"
                            badgeText: "Material"
                            isSelected: settingsSection.currentSliderStyle === "android12"
                            onCardClicked: settingsSection.setSliderStyle("android12")

                            Item {
                                anchors.centerIn: parent
                                width: 66
                                height: 26

                                StyledSliderTrack {
                                    anchors.fill: parent
                                    root: settingsSection.themeRoot
                                    value: 65
                                    accentColor: settingsSection.sealCol
                                    style: "android12"
                                }
                            }
                        }

                        // ── Style 4: Comet Pulse ──
                        StyleOptionCard {
                            title: "Comet Pulse"
                            subtitle: "Sweeping energy shimmer fill with a breathing aura and morphing pill thumb"
                            badgeText: "Animated"
                            isSelected: settingsSection.currentSliderStyle === "minimal"
                            onCardClicked: settingsSection.setSliderStyle("minimal")

                            Item {
                                anchors.centerIn: parent
                                width: 66
                                height: 26

                                StyledSliderTrack {
                                    anchors.fill: parent
                                    root: settingsSection.themeRoot
                                    value: 65
                                    accentColor: settingsSection.sealCol
                                    style: "minimal"
                                }
                            }
                        }

                        // ── Style 5: Kinetic Equalizer ──
                        StyleOptionCard {
                            title: "Kinetic Equalizer"
                            subtitle: "Spring-scaled capsule bars with a magnetic proximity wave around the thumb"
                            badgeText: "Expressive"
                            isSelected: settingsSection.currentSliderStyle === "blocky"
                            onCardClicked: settingsSection.setSliderStyle("blocky")

                            Item {
                                anchors.centerIn: parent
                                width: 66
                                height: 26

                                StyledSliderTrack {
                                    anchors.fill: parent
                                    root: settingsSection.themeRoot
                                    value: 65
                                    accentColor: settingsSection.sealCol
                                    style: "blocky"
                                }
                            }
                        }
                    }
                }

                // ─────────────────────────────────────────────────────────────
                // ── CATEGORY: DISPLAY & PROJECTION (Extend, Mirror, Second, PC)
                // ─────────────────────────────────────────────────────────────
                Flickable {
                    anchors.fill: parent
                    visible: settingsSection.selectedCat === "display"
                    contentHeight: displayCol.implicitHeight + 12
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: displayCol
                        width: parent.width
                        spacing: 8

                        // Connected Displays Info Banner
                        Rectangle {
                            width: parent.width
                            height: 36
                            radius: 12
                            color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.05)

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 8

                                IconText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: settingsSection.projectHasExternal ? "monitor" : "laptop_chromebook"
                                    font.pixelSize: 15
                                    color: settingsSection.sealCol
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: settingsSection.projectHasExternal
                                        ? ("Internal: " + (settingsSection.projectInternalName || "eDP") + "  •  External: " + settingsSection.projectExternalName)
                                        : ("Internal: " + (settingsSection.projectInternalName || "eDP-1") + "  •  No external display detected")
                                    font.family: settingsSection.fontFam
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: settingsSection.inkCol
                                    opacity: 0.78
                                }
                            }
                        }

                        // Option 1: Extend
                        StyleOptionCard {
                            title: "Extend"
                            subtitle: "Extend desktop workspace across all connected displays"
                            badgeText: "Multi-screen"
                            isSelected: settingsSection.projectMode === "extend"
                            onCardClicked: settingsSection.setProjectMode("extend")

                            IconText {
                                anchors.centerIn: parent
                                text: "splitscreen"
                                font.pixelSize: 24
                                color: settingsSection.projectMode === "extend" ? settingsSection.sealCol : settingsSection.inkCol
                            }
                        }

                        // Option 2: Mirror
                        StyleOptionCard {
                            title: "Mirror"
                            subtitle: "Duplicate primary screen onto the external display"
                            badgeText: "Duplicate"
                            isSelected: settingsSection.projectMode === "mirror"
                            onCardClicked: settingsSection.setProjectMode("mirror")

                            IconText {
                                anchors.centerIn: parent
                                text: "filter_none"
                                font.pixelSize: 22
                                color: settingsSection.projectMode === "mirror" ? settingsSection.sealCol : settingsSection.inkCol
                            }
                        }

                        // Option 3: Second Screen Only
                        StyleOptionCard {
                            title: "Second Screen Only"
                            subtitle: settingsSection.projectHasExternal
                                ? "Use external display only and disable internal screen"
                                : "Requires an external display to be connected"
                            badgeText: "External"
                            isSelected: settingsSection.projectMode === "second"
                            opacity: settingsSection.projectHasExternal ? 1.0 : 0.48
                            enabled: settingsSection.projectHasExternal
                            onCardClicked: settingsSection.setProjectMode("second")

                            IconText {
                                anchors.centerIn: parent
                                text: "connected_tv"
                                font.pixelSize: 24
                                color: settingsSection.projectMode === "second" ? settingsSection.sealCol : settingsSection.inkCol
                            }
                        }

                        // Option 4: PC Screen Only
                        StyleOptionCard {
                            title: "PC Screen Only"
                            subtitle: "Use internal display only and disable external outputs"
                            badgeText: "Internal"
                            isSelected: settingsSection.projectMode === "pc"
                            onCardClicked: settingsSection.setProjectMode("pc")

                            IconText {
                                anchors.centerIn: parent
                                text: "laptop_chromebook"
                                font.pixelSize: 24
                                color: settingsSection.projectMode === "pc" ? settingsSection.sealCol : settingsSection.inkCol
                            }
                        }
                    }
                }

                // ─────────────────────────────────────────────────────────────
                // ── CATEGORY 2: POSITION & STRUCTURAL BORDERS 
                // ─────────────────────────────────────────────────────────────
                Flickable {
                    anchors.fill: parent
                    visible: settingsSection.selectedCat === "layout"
                    contentHeight: layoutCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: layoutCol
                        width: parent.width
                        spacing: 8

                        // Setting: Bar Screen Edge
                        SettingsOptionRow {
                            title: "Bar Edge Position"
                            description: "Anchor the bar and frame to the top or bottom of the screen"
                            Row {
                                spacing: 4

                                BouncyPillButton {
                                    label: "Top"
                                    isActive: (settingsSection.themeRoot ? settingsSection.themeRoot.barPosition : "top") === "top"
                                    onClicked: settingsSection.setBarPosition("top")
                                }
                                BouncyPillButton {
                                    label: "Bottom"
                                    isActive: (settingsSection.themeRoot ? settingsSection.themeRoot.barPosition : "top") === "bottom"
                                    onClicked: settingsSection.setBarPosition("bottom")
                                }
                            }
                        }

                        // Setting: Outer Bar Border
                        SettingsOptionRow {
                            title: "Outer Bar Border"
                            description: "Draw a crisp contrasting border line around the bar surface"
                            BouncySwitch {
                                checked: settingsSection.themeRoot ? settingsSection.themeRoot.barBorderEnabled : true
                                onToggled: settingsSection.toggleBarBorder()
                            }
                        }

                        // Setting: Panel & Tooltip Border
                        SettingsOptionRow {
                            title: "Panel & Tooltip Borders"
                            description: "Draw structural perimeter borders around popup cards and menus"
                            BouncySwitch {
                                checked: settingsSection.themeRoot ? settingsSection.themeRoot.panelTooltipBorderEnabled : true
                                onToggled: settingsSection.toggleTooltipBorder()
                            }
                        }
                    }
                }

                // ─────────────────────────────────────────────────────────────
                // ── CATEGORY 3: WALLPAPER & COLOR SCHEME 
                // ─────────────────────────────────────────────────────────────
                Flickable {
                    anchors.fill: parent
                    visible: settingsSection.selectedCat === "appearance"
                    contentHeight: appearanceCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: appearanceCol
                        width: parent.width
                        spacing: 8

                        // Setting: Themes Switcher
                        SettingsOptionRow {
                            title: "Color Schemes & Palettes"
                            description: "Switch active palette, accents, and contrast"
                            BouncyPillButton {
                                label: "Open Themes"
                                isActive: true
                                onClicked: settingsSection.openThemes()
                            }
                        }

                        // Setting: Wallpaper Gallery
                        SettingsOptionRow {
                            title: "Wallpaper Gallery"
                            description: "Browse and set desktop backgrounds with live transitions"
                            BouncyPillButton {
                                label: "Wallpapers"
                                isActive: true
                                onClicked: settingsSection.openWallpapers()
                            }
                        }

                        // Bar Accent Color Selector Card
                        Rectangle {
                            width: parent.width
                            height: 54
                            radius: 12
                            color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.05)
                            border.width: 0
                            border.color: "transparent"

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                spacing: 12

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 1

                                    Text {
                                        text: "Bar Accent Color"
                                        font.family: settingsSection.fontFam
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        color: settingsSection.inkCol
                                    }

                                    Text {
                                        text: settingsSection.themeRoot
                                            ? ("Active: " + settingsSection.themeRoot.barColorLabel(settingsSection.themeRoot.barColor))
                                            : "Select accent color"
                                        font.family: settingsSection.fontFam
                                        font.pixelSize: 10
                                        color: settingsSection.inkCol
                                        opacity: 0.62
                                    }
                                }

                                Item { width: Math.max(1, parent.width - 170 - swatchesRow.implicitWidth); height: 1 }

                                Row {
                                    id: swatchesRow
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 7

                                    Repeater {
                                        model: settingsSection.themeRoot
                                            ? settingsSection.themeRoot.barColorOptions
                                            : ["color01", "color02", "color03", "color04", "color05", "color06", "color07", "foreground"]
                                        delegate: Rectangle {
                                            id: swatchItem
                                            required property string modelData
                                            readonly property bool isActive: settingsSection.themeRoot && settingsSection.themeRoot.barColor === modelData
                                            width: 20; height: 20; radius: 10
                                            color: settingsSection.themeRoot ? settingsSection.themeRoot.paletteColor(modelData) : settingsSection.sealCol
                                            border.width: isActive ? 2 : 0
                                            border.color: isActive ? settingsSection.inkCol : "transparent"
                                            scale: swatchHov.hovered ? 1.18 : (isActive ? 1.1 : 0.94)
                                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack; easing.overshoot: 1.3 } }

                                            IconText {
                                                anchors.centerIn: parent
                                                visible: swatchItem.isActive
                                                text: "check"
                                                color: settingsSection.themeRoot ? settingsSection.themeRoot.paletteContrastColor(swatchItem.modelData) : "#121212"
                                                font.pixelSize: 10
                                                font.weight: Font.Bold
                                            }

                                            HoverHandler { id: swatchHov; cursorShape: Qt.PointingHandCursor }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: settingsSection.setBarColor(swatchItem.modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ─────────────────────────────────────────────────────────────
                // ── CATEGORY 4: DASHBOARD & TILES CUSTOMIZATION 
                // ─────────────────────────────────────────────────────────────
                Flickable {
                    anchors.fill: parent
                    visible: settingsSection.selectedCat === "dashboard"
                    contentHeight: dashboardCol.implicitHeight + 16
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: dashboardCol
                        width: parent.width
                        spacing: 8

                        // Setting: Clock Time Format
                        SettingsOptionRow {
                            title: "Clock Time Format"
                            description: "Select 12-hour AM/PM vs 24-hour military format"
                            Row {
                                spacing: 4

                                BouncyPillButton {
                                    label: "12h"
                                    isActive: settingsSection.themeRoot ? settingsSection.themeRoot.clock12h : false
                                    onClicked: settingsSection.setClock12h(true)
                                }
                                BouncyPillButton {
                                    label: "24h"
                                    isActive: !(settingsSection.themeRoot ? settingsSection.themeRoot.clock12h : false)
                                    onClicked: settingsSection.setClock12h(false)
                                }
                            }
                        }

                        // Setting: Temperature Unit
                        SettingsOptionRow {
                            title: "Temperature Scale"
                            description: "Format for weather forecast and thermal sensors"
                            Row {
                                spacing: 4

                                BouncyPillButton {
                                    label: "°C"
                                    isActive: !(settingsSection.themeRoot ? settingsSection.themeRoot.weatherImperial : false)
                                    onClicked: settingsSection.setWeatherImperial(false)
                                }
                                BouncyPillButton {
                                    label: "°F"
                                    isActive: settingsSection.themeRoot ? settingsSection.themeRoot.weatherImperial : false
                                    onClicked: settingsSection.setWeatherImperial(true)
                                }
                            }
                        }

                        // ── Watch Face Styles ──
                        Text {
                            text: "Watch Face Style"
                            font.family: settingsSection.fontFam
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: settingsSection.sealCol
                            topPadding: 4
                        }

                        StyleOptionCard {
                            title: "Chronometer"
                            subtitle: "Centered time pill with date and day progress"
                            badgeText: "Digital"
                            isSelected: settingsSection.currentWatchFaceStyle === "chronometer"
                            onCardClicked: settingsSection.setClockWatchFaceStyle("chronometer")

                            Item {
                                anchors.centerIn: parent; width: 42; height: 42
                                Rectangle {
                                    anchors.fill: parent; radius: 21
                                    color: Qt.rgba(settingsSection.paperCol.r, settingsSection.paperCol.g, settingsSection.paperCol.b, 0.85)
                                    border.width: 1
                                    border.color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.16)
                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 26; height: 11; radius: 5
                                        color: Qt.rgba(settingsSection.sealCol.r, settingsSection.sealCol.g, settingsSection.sealCol.b, 0.25)
                                        Text {
                                            anchors.centerIn: parent
                                            text: "10:10"
                                            font.family: settingsSection.fontFam
                                            font.pixelSize: 7
                                            font.weight: Font.Bold
                                            color: settingsSection.sealCol
                                        }
                                    }
                                }
                            }
                        }

                        StyleOptionCard {
                            title: "Telemetry Rings"
                            subtitle: "Digital time pill with battery, thermal, and day rings"
                            badgeText: "Complications"
                            isSelected: settingsSection.currentWatchFaceStyle === "complications"
                            onCardClicked: settingsSection.setClockWatchFaceStyle("complications")

                            Item {
                                anchors.centerIn: parent; width: 42; height: 42
                                Rectangle {
                                    anchors.fill: parent; radius: 21
                                    color: Qt.rgba(settingsSection.paperCol.r, settingsSection.paperCol.g, settingsSection.paperCol.b, 0.85)
                                    border.width: 1
                                    border.color: Qt.rgba(settingsSection.sealCol.r, settingsSection.sealCol.g, settingsSection.sealCol.b, 0.35)
                                    Rectangle {
                                        x: 6; anchors.verticalCenter: parent.verticalCenter
                                        width: 17; height: 9; radius: 4
                                        color: Qt.rgba(settingsSection.sealCol.r, settingsSection.sealCol.g, settingsSection.sealCol.b, 0.28)
                                        Text {
                                            anchors.centerIn: parent; text: "10:10"
                                            font.family: settingsSection.fontFam; font.pixelSize: 5; font.weight: Font.Bold
                                            color: settingsSection.sealCol
                                        }
                                    }
                                    Rectangle {
                                        x: 25; y: 8; width: 10; height: 10; radius: 5
                                        color: "transparent"; border.width: 2; border.color: settingsSection.sealCol
                                    }
                                    Rectangle {
                                        x: 27; y: 20; width: 10; height: 10; radius: 5
                                        color: "transparent"; border.width: 2
                                        border.color: (settingsSection.themeRoot && settingsSection.themeRoot.color03) ? settingsSection.themeRoot.color03 : "#10b981"
                                    }
                                    Rectangle {
                                        x: 18; y: 28; width: 9; height: 9; radius: 5
                                        color: "transparent"; border.width: 2; border.color: settingsSection.sealCol
                                    }
                                }
                            }
                        }

                        StyleOptionCard {
                            title: "Analog Bold"
                            subtitle: "Expressive chunky accent hour hand and sleek minute hand"
                            badgeText: "Expressive"
                            isSelected: settingsSection.currentWatchFaceStyle === "analog_bold"
                            onCardClicked: settingsSection.setClockWatchFaceStyle("analog_bold")

                            Item {
                                anchors.centerIn: parent; width: 42; height: 42
                                Canvas {
                                    anchors.fill: parent
                                    readonly property color sCol: settingsSection.sealCol
                                    readonly property color iCol: settingsSection.inkCol
                                    readonly property color pCol: settingsSection.paperCol
                                    onSColChanged: requestPaint()
                                    onIColChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.reset()
                                        var cx = 21, cy = 21
                                        ctx.beginPath(); ctx.arc(cx, cy, 20, 0, Math.PI * 2)
                                        ctx.fillStyle = Qt.rgba(pCol.r, pCol.g, pCol.b, 0.85); ctx.fill()
                                        ctx.strokeStyle = Qt.rgba(iCol.r, iCol.g, iCol.b, 0.16); ctx.lineWidth = 1; ctx.stroke()
                                        // Chunky hour hand (10 o'clock)
                                        ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(13, 15)
                                        ctx.strokeStyle = sCol; ctx.lineWidth = 5; ctx.lineCap = "round"; ctx.stroke()
                                        // Minute hand (2 o'clock)
                                        ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(31, 13)
                                        ctx.strokeStyle = iCol; ctx.lineWidth = 3; ctx.lineCap = "round"; ctx.stroke()
                                    }
                                }
                            }
                        }

                        StyleOptionCard {
                            title: "Analog Minimal"
                            subtitle: "Classic thin hands, sweep second hand, and battery stat"
                            badgeText: "Minimal"
                            isSelected: settingsSection.currentWatchFaceStyle === "analog_minimal"
                            onCardClicked: settingsSection.setClockWatchFaceStyle("analog_minimal")

                            Item {
                                anchors.centerIn: parent; width: 42; height: 42
                                Canvas {
                                    anchors.fill: parent
                                    readonly property color sCol: settingsSection.sealCol
                                    readonly property color iCol: settingsSection.inkCol
                                    readonly property color pCol: settingsSection.paperCol
                                    onSColChanged: requestPaint()
                                    onIColChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.reset()
                                        var cx = 21, cy = 21
                                        ctx.beginPath(); ctx.arc(cx, cy, 20, 0, Math.PI * 2)
                                        ctx.fillStyle = Qt.rgba(pCol.r, pCol.g, pCol.b, 0.85); ctx.fill()
                                        ctx.strokeStyle = Qt.rgba(iCol.r, iCol.g, iCol.b, 0.16); ctx.lineWidth = 1; ctx.stroke()
                                        // Hour hand
                                        ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(14, 16)
                                        ctx.strokeStyle = iCol; ctx.lineWidth = 3.5; ctx.lineCap = "round"; ctx.stroke()
                                        // Minute hand
                                        ctx.beginPath(); ctx.moveTo(cx, cy); ctx.lineTo(32, 12)
                                        ctx.strokeStyle = iCol; ctx.lineWidth = 1.8; ctx.lineCap = "round"; ctx.stroke()
                                        // Second hand
                                        ctx.beginPath(); ctx.moveTo(24, 19); ctx.lineTo(10, 26)
                                        ctx.strokeStyle = sCol; ctx.lineWidth = 1.2; ctx.lineCap = "round"; ctx.stroke()
                                        // Bottom dot
                                        ctx.beginPath(); ctx.arc(cx, 33, 1.8, 0, Math.PI * 2)
                                        ctx.fillStyle = sCol; ctx.fill()
                                    }
                                }
                            }
                        }

                        // ── Audio Visualizer Styles (with Live Previews) ──
                        Text {
                            text: "Audio Visualizer Style"
                            font.family: settingsSection.fontFam
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: settingsSection.sealCol
                            topPadding: 6
                        }

                        StyleOptionCard {
                            title: "Radial Ticks"
                            subtitle: "60-segment perimeter bars pulsing outward with audio"
                            badgeText: "Radial"
                            isSelected: !settingsSection.themeRoot || settingsSection.themeRoot.clockVisualizerStyle === "ticks"
                            onCardClicked: settingsSection.setClockVisualizerStyle("ticks")

                            Item {
                                anchors.centerIn: parent; width: 42; height: 42
                                Canvas {
                                    anchors.fill: parent
                                    readonly property color sCol: settingsSection.sealCol
                                    readonly property color iCol: settingsSection.inkCol
                                    onSColChanged: requestPaint()
                                    onIColChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.reset()
                                        var cx = 21, cy = 21, baseR = 13
                                        var amps = [0.2, 0.6, 0.9, 0.5, 0.3, 0.8, 1.0, 0.4, 0.2, 0.7, 0.9, 0.5, 0.3, 0.6, 0.8, 0.3, 0.2, 0.5, 0.9, 0.6, 0.3, 0.7, 0.4, 0.2]
                                        for (var i = 0; i < 24; i++) {
                                            var a = (i / 24.0) * Math.PI * 2 - Math.PI / 2
                                            var r1 = baseR
                                            var r2 = baseR + 2 + amps[i] * 5.5
                                            ctx.beginPath()
                                            ctx.moveTo(cx + Math.cos(a) * r1, cy + Math.sin(a) * r1)
                                            ctx.lineTo(cx + Math.cos(a) * r2, cy + Math.sin(a) * r2)
                                            ctx.strokeStyle = amps[i] > 0.55 ? sCol : Qt.rgba(iCol.r, iCol.g, iCol.b, 0.45)
                                            ctx.lineWidth = 1.6; ctx.lineCap = "round"; ctx.stroke()
                                        }
                                    }
                                }
                            }
                        }

                        StyleOptionCard {
                            title: "Waveform Ring"
                            subtitle: "Smooth closed spline wave rippling around the dial"
                            badgeText: "Smooth"
                            isSelected: settingsSection.themeRoot && settingsSection.themeRoot.clockVisualizerStyle === "waveform"
                            onCardClicked: settingsSection.setClockVisualizerStyle("waveform")

                            Item {
                                anchors.centerIn: parent; width: 42; height: 42
                                Canvas {
                                    anchors.fill: parent
                                    readonly property color sCol: settingsSection.sealCol
                                    onSColChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.reset()
                                        var cx = 21, cy = 21, baseR = 14
                                        var amps = [0.2, 0.8, 0.4, 0.9, 0.3, 0.7, 1.0, 0.3, 0.6, 0.8, 0.2, 0.7, 0.5, 0.9, 0.3, 0.6]
                                        var pts = []
                                        for (var i = 0; i < amps.length; i++) {
                                            var a = (i / amps.length) * Math.PI * 2 - Math.PI / 2
                                            var r = baseR + amps[i] * 5.5
                                            pts.push({ x: cx + Math.cos(a) * r, y: cy + Math.sin(a) * r })
                                        }
                                        ctx.beginPath()
                                        for (var p = 0; p < pts.length; p++) {
                                            var p0 = pts[p], p1 = pts[(p + 1) % pts.length]
                                            var mx = (p0.x + p1.x) / 2, my = (p0.y + p1.y) / 2
                                            if (p === 0) ctx.moveTo((pts[pts.length - 1].x + p0.x) / 2, (pts[pts.length - 1].y + p0.y) / 2)
                                            ctx.quadraticCurveTo(p0.x, p0.y, mx, my)
                                        }
                                        ctx.closePath()
                                        ctx.fillStyle = Qt.rgba(sCol.r, sCol.g, sCol.b, 0.14); ctx.fill()
                                        ctx.strokeStyle = sCol; ctx.lineWidth = 1.8; ctx.stroke()
                                    }
                                }
                            }
                        }

                        StyleOptionCard {
                            title: "Orbit Beads"
                            subtitle: "Floating frequency particles orbiting the watch perimeter"
                            badgeText: "Particles"
                            isSelected: settingsSection.themeRoot && settingsSection.themeRoot.clockVisualizerStyle === "orbit"
                            onCardClicked: settingsSection.setClockVisualizerStyle("orbit")

                            Item {
                                anchors.centerIn: parent; width: 42; height: 42
                                Canvas {
                                    anchors.fill: parent
                                    readonly property color sCol: settingsSection.sealCol
                                    readonly property color iCol: settingsSection.inkCol
                                    onSColChanged: requestPaint()
                                    onIColChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.reset()
                                        var cx = 21, cy = 21, baseR = 14
                                        var amps = [0.2, 0.8, 0.5, 0.9, 0.3, 0.7, 0.2, 0.9, 0.4, 0.7, 0.3, 0.8, 0.5, 0.9, 0.3, 0.6]
                                        for (var i = 0; i < amps.length; i++) {
                                            var a = (i / amps.length) * Math.PI * 2 - Math.PI / 2
                                            var r = baseR + amps[i] * 5.0
                                            ctx.beginPath()
                                            ctx.arc(cx + Math.cos(a) * r, cy + Math.sin(a) * r, 1.1 + amps[i] * 1.4, 0, Math.PI * 2)
                                            ctx.fillStyle = amps[i] > 0.5 ? sCol : Qt.rgba(iCol.r, iCol.g, iCol.b, 0.55)
                                            ctx.fill()
                                        }
                                    }
                                }
                            }
                        }

                        StyleOptionCard {
                            title: "Starweb Mesh"
                            subtitle: "Polygonal constellation with harmonic cross-chords"
                            badgeText: "Mesh"
                            isSelected: settingsSection.themeRoot && (settingsSection.themeRoot.clockVisualizerStyle === "constellation" || settingsSection.themeRoot.clockVisualizerStyle === "aurora")
                            onCardClicked: settingsSection.setClockVisualizerStyle("constellation")

                            Item {
                                anchors.centerIn: parent; width: 42; height: 42
                                Canvas {
                                    anchors.fill: parent
                                    readonly property color sCol: settingsSection.sealCol
                                    readonly property color c3Col: (settingsSection.themeRoot && settingsSection.themeRoot.color03) ? settingsSection.themeRoot.color03 : "#10b981"
                                    onSColChanged: requestPaint()
                                    onC3ColChanged: requestPaint()
                                    onPaint: {
                                        var ctx = getContext("2d"); ctx.reset()
                                        var cx = 21, cy = 21, baseR = 13
                                        var amps = [0.4, 0.9, 0.3, 0.8, 0.5, 0.9, 0.2, 0.7, 0.4, 0.8]
                                        var nodes = []
                                        for (var i = 0; i < amps.length; i++) {
                                            var a = (i / amps.length) * Math.PI * 2 - Math.PI / 2
                                            var r = baseR + amps[i] * 5.5
                                            nodes.push({ x: cx + Math.cos(a) * r, y: cy + Math.sin(a) * r, amp: amps[i] })
                                        }
                                        ctx.beginPath()
                                        for (var j = 0; j < nodes.length; j++) {
                                            if (j === 0) ctx.moveTo(nodes[j].x, nodes[j].y)
                                            else ctx.lineTo(nodes[j].x, nodes[j].y)
                                        }
                                        ctx.closePath(); ctx.strokeStyle = Qt.rgba(sCol.r, sCol.g, sCol.b, 0.65); ctx.lineWidth = 1.2; ctx.stroke()
                                        for (var k = 0; k < nodes.length; k++) {
                                            if (nodes[k].amp < 0.6) continue
                                            var nxt = nodes[(k + 3) % nodes.length]
                                            ctx.beginPath(); ctx.moveTo(nodes[k].x, nodes[k].y); ctx.lineTo(nxt.x, nxt.y)
                                            ctx.strokeStyle = Qt.rgba(c3Col.r, c3Col.g, c3Col.b, 0.6); ctx.lineWidth = 1.0; ctx.stroke()
                                        }
                                        for (var v = 0; v < nodes.length; v++) {
                                            ctx.beginPath(); ctx.arc(nodes[v].x, nodes[v].y, 1.5, 0, Math.PI * 2)
                                            ctx.fillStyle = sCol; ctx.fill()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ─────────────────────────────────────────────────────────────
                // ── CATEGORY 5: ABOUT SHELL (Reference Image Googlebook Style) 
                // ─────────────────────────────────────────────────────────────
                Flickable {
                    anchors.fill: parent
                    visible: settingsSection.selectedCat === "about"
                    contentHeight: aboutCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds
                    clip: true

                    Column {
                        id: aboutCol
                        width: parent.width
                        spacing: 8

                        // Section Tag: Shell details
                        Text {
                            text: "Shell & Environment Details"
                            font.family: settingsSection.fontFam
                            font.pixelSize: 10
                            font.weight: Font.DemiBold
                            color: settingsSection.sealCol
                        }

                        // Grouped Info Card (Matches reference image 'Device details' container)
                        Rectangle {
                            width: parent.width
                            height: aboutInfoCol.implicitHeight + 16
                            radius: 14
                            color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.05)
                            border.width: 0
                            border.color: "transparent"

                            Column {
                                id: aboutInfoCol
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                Row {
                                    width: parent.width
                                    Text { width: 140; text: "Desktop Shell"; font.family: settingsSection.fontFam; font.pixelSize: 11; font.weight: Font.DemiBold; color: settingsSection.inkCol }
                                    Text { text: "Quickshell V2 (Wayland)"; font.family: settingsSection.fontFam; font.pixelSize: 11; color: settingsSection.inkCol; opacity: 0.75 }
                                }
                                Rectangle { width: parent.width; height: 1; color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.08) }

                                Row {
                                    width: parent.width
                                    Text { width: 140; text: "Active Bar Style"; font.family: settingsSection.fontFam; font.pixelSize: 11; font.weight: Font.DemiBold; color: settingsSection.inkCol }
                                    Text { text: settingsSection.isBarVignette ? "Vignette (Cardless Edge)" : (settingsSection.isBarNotch ? "Notch (Attached Bezel)" : "Pill (Floating Island)"); font.family: settingsSection.fontFam; font.pixelSize: 11; font.weight: Font.Bold; color: settingsSection.sealCol }
                                }
                                Rectangle { width: parent.width; height: 1; color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.08) }

                                Row {
                                    width: parent.width
                                    Text { width: 140; text: "Compositor"; font.family: settingsSection.fontFam; font.pixelSize: 11; font.weight: Font.DemiBold; color: settingsSection.inkCol }
                                    Text { text: "Hyprland Wayland Compositor"; font.family: settingsSection.fontFam; font.pixelSize: 11; color: settingsSection.inkCol; opacity: 0.75 }
                                }
                                Rectangle { width: parent.width; height: 1; color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.08) }

                                Row {
                                    width: parent.width
                                    Text { width: 140; text: "Bar Position"; font.family: settingsSection.fontFam; font.pixelSize: 11; font.weight: Font.DemiBold; color: settingsSection.inkCol }
                                    Text { text: (settingsSection.themeRoot ? settingsSection.themeRoot.barPosition : "top") === "top" ? "Top Monitor Edge" : "Bottom Monitor Edge"; font.family: settingsSection.fontFam; font.pixelSize: 11; color: settingsSection.inkCol; opacity: 0.75 }
                                }
                            }
                        }
                    }
                }
            } // end rightContentArea
        } // end rightColContainer
    } // end Row

    function selectCategory(cat) {
        if (selectedCat !== cat) {
            selectedCat = cat
            catSwitchAnim.restart()
        }
    }

    // ═════════════════════════════════════════════════════════════════════════
    // ── INLINE COMPONENTS: CATEGORY TILE WITH ADAPTIVE CORNER SHAPING ────────
    // ═════════════════════════════════════════════════════════════════════════
    component CategoryTile: Item {
        id: tileItem
        width: parent.width
        height: 48

        required property string catId
        required property string catTitle
        required property string catSubtitle
        required property string catIcon
        required property color iconTint
        required property bool isFirstInGroup
        required property bool isLastInGroup
        required property string currentSelectedCat

        signal tileClicked()

        readonly property bool isSelected: currentSelectedCat === catId

        // Target Radii: Fully rounded all around (22px) when selected, flatter (4px) on adjacent edges when unselected
        readonly property real targetTopR: isSelected ? 22 : ((isFirstInGroup && isLastInGroup) ? 22 : (isFirstInGroup ? 22 : 4))
        readonly property real targetBotR: isSelected ? 22 : ((isFirstInGroup && isLastInGroup) ? 22 : (isLastInGroup ? 22 : 4))

        property real topR: targetTopR
        Behavior on topR {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutBack
                easing.overshoot: 1.5
            }
        }

        property real botR: targetBotR
        Behavior on botR {
            NumberAnimation {
                duration: 320
                easing.type: Easing.OutBack
                easing.overshoot: 1.5
            }
        }

        // Press Scale Feedback (no hover scale up)
        scale: tileMa.pressed ? 0.96 : 1.0
        Behavior on scale {
            NumberAnimation {
                duration: 160
                easing.type: Easing.OutQuad
            }
        }

        // Shape with Dynamic Corner Radii
        Shape {
            id: tileShape
            anchors.fill: parent
            antialiasing: true
            preferredRendererType: Shape.CurveRenderer

            readonly property real w: width
            readonly property real h: height
            readonly property real tr: tileItem.topR
            readonly property real br: tileItem.botR

            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 0
                fillColor: tileItem.isSelected
                    ? Qt.rgba(settingsSection.sealCol.r, settingsSection.sealCol.g, settingsSection.sealCol.b, 0.22)
                    : (tileMa.containsMouse ? settingsSection.fillHoverCol : Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.05))

                startX: tileShape.tr; startY: 0
                PathLine { x: tileShape.w - tileShape.tr; y: 0 }
                PathArc { x: tileShape.w; y: tileShape.tr; radiusX: tileShape.tr; radiusY: tileShape.tr }
                PathLine { x: tileShape.w; y: tileShape.h - tileShape.br }
                PathArc { x: tileShape.w - tileShape.br; y: tileShape.h; radiusX: tileShape.br; radiusY: tileShape.br }
                PathLine { x: tileShape.br; y: tileShape.h }
                PathArc { x: 0; y: tileShape.h - tileShape.br; radiusX: tileShape.br; radiusY: tileShape.br }
                PathLine { x: 0; y: tileShape.tr }
                PathArc { x: tileShape.tr; y: 0; radiusX: tileShape.tr; radiusY: tileShape.tr }
            }
        }

        // Tile Content
        Row {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 10

            // Pastel/Tinted Circle Container with Icon (Matches reference image)
            Rectangle {
                width: 30
                height: 30
                radius: 15
                anchors.verticalCenter: parent.verticalCenter
                color: Qt.rgba(tileItem.iconTint.r, tileItem.iconTint.g, tileItem.iconTint.b, tileItem.isSelected ? 0.35 : 0.18)
                Behavior on color { ColorAnimation { duration: 150 } }

                IconText {
                    anchors.centerIn: parent
                    text: tileItem.catIcon
                    font.pixelSize: 15
                    color: tileItem.iconTint
                }
            }

            // Title and Subtitle
            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 30 - 10
                spacing: 2

                Text {
                    text: tileItem.catTitle
                    font.family: settingsSection.fontFam
                    font.pixelSize: 11
                    font.weight: tileItem.isSelected ? Font.Bold : Font.DemiBold
                    color: settingsSection.inkCol
                    elide: Text.ElideRight
                    width: parent.width
                }
                Text {
                    text: tileItem.catSubtitle
                    font.family: settingsSection.fontFam
                    font.pixelSize: 9
                    color: settingsSection.inkCol
                    opacity: tileItem.isSelected ? 0.85 : 0.55
                    elide: Text.ElideRight
                    width: parent.width
                }
            }
        }

        MouseArea {
            id: tileMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tileItem.tileClicked()
        }
    }

    // ── Option Card for Bar Style Selection ──
    component StyleOptionCard: Rectangle {
        id: styleCard
        width: parent.width
        height: 56
        radius: 14

        required property string title
        required property string subtitle
        required property string badgeText
        required property bool isSelected
        default property alias contentData: previewContainer.data

        signal cardClicked()

        color: isSelected
            ? Qt.rgba(settingsSection.sealCol.r, settingsSection.sealCol.g, settingsSection.sealCol.b, 0.22)
            : (styleCardMa.containsMouse ? settingsSection.fillHoverCol : Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.05))
        border.width: 0
        border.color: "transparent"

        // Press scale feedback only (hovering does NOT scale)
        scale: styleCardMa.pressed ? 0.97 : 1.0
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }
        Behavior on color { ColorAnimation { duration: 150 } }

        Row {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 12

            Item {
                id: previewContainer
                width: 70
                height: 38
                anchors.verticalCenter: parent.verticalCenter
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 70 - 12 - 28
                spacing: 3

                Row {
                    spacing: 6
                    Text {
                        text: styleCard.title
                        font.family: settingsSection.fontFam
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: settingsSection.inkCol
                    }
                    Rectangle {
                        height: 14
                        radius: 7
                        width: badgeTextItem.implicitWidth + 8
                        color: styleCard.isSelected ? Qt.rgba(settingsSection.sealCol.r, settingsSection.sealCol.g, settingsSection.sealCol.b, 0.25) : Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.08)
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            id: badgeTextItem
                            anchors.centerIn: parent
                            text: styleCard.badgeText
                            font.family: settingsSection.fontFam
                            font.pixelSize: 9
                            font.weight: Font.Bold
                            color: styleCard.isSelected ? settingsSection.sealCol : settingsSection.inkCol
                            opacity: styleCard.isSelected ? 1.0 : 0.7
                        }
                    }
                }

                Text {
                    text: styleCard.subtitle
                    font.family: settingsSection.fontFam
                    font.pixelSize: 10
                    color: settingsSection.inkCol
                    opacity: 0.65
                    elide: Text.ElideRight
                    width: parent.width
                }
            }

            // Radio check indicator with lively bounce
            Rectangle {
                width: 20
                height: 20
                radius: 10
                anchors.verticalCenter: parent.verticalCenter
                color: styleCard.isSelected ? settingsSection.sealCol : Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.12)
                border.width: 0

                IconText {
                    anchors.centerIn: parent
                    text: "check"
                    font.pixelSize: 13
                    color: settingsSection.paperCol
                    visible: styleCard.isSelected
                    scale: styleCard.isSelected ? 1.0 : 0.0
                    Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2.0 } }
                }
            }
        }

        MouseArea {
            id: styleCardMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: styleCard.cardClicked()
        }
    }

    // ── Row Container for Generic Settings ──
    component SettingsOptionRow: Rectangle {
        id: optRow
        width: parent.width
        height: 44
        radius: 12
        color: Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.05)
        border.width: 0
        border.color: "transparent"

        required property string title
        required property string description
        default property alias trailingContent: trailingSlot.data

        Row {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - trailingSlot.width - 16
                spacing: 2

                Text {
                    text: optRow.title
                    font.family: settingsSection.fontFam
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: settingsSection.inkCol
                }
                Text {
                    text: optRow.description
                    font.family: settingsSection.fontFam
                    font.pixelSize: 9
                    color: settingsSection.inkCol
                    opacity: 0.6
                    elide: Text.ElideRight
                    width: parent.width
                }
            }

            Item {
                id: trailingSlot
                anchors.verticalCenter: parent.verticalCenter
                width: childrenRect.width
                height: childrenRect.height
            }
        }
    }

    // ── Bouncy Segmented Pill Button ──
    component BouncyPillButton: Rectangle {
        id: pillBtn
        height: 26
        width: btnText.implicitWidth + 18
        radius: 13

        required property string label
        required property bool isActive

        signal clicked()

        color: isActive ? settingsSection.sealCol : Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.08)
        Behavior on color { ColorAnimation { duration: 150 } }

        scale: pillBtnMa.pressed ? 0.92 : 1.0
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

        Text {
            id: btnText
            anchors.centerIn: parent
            text: pillBtn.label
            font.family: settingsSection.fontFam
            font.pixelSize: 11
            font.weight: Font.DemiBold
            color: pillBtn.isActive ? settingsSection.paperCol : settingsSection.inkCol
        }

        MouseArea {
            id: pillBtnMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pillBtn.clicked()
        }
    }

    // ── Bouncy Toggle Switch ──
    component BouncySwitch: Rectangle {
        id: switchRoot
        width: 38
        height: 20
        radius: 10

        required property bool checked
        signal toggled()

        color: checked ? settingsSection.sealCol : Qt.rgba(settingsSection.inkCol.r, settingsSection.inkCol.g, settingsSection.inkCol.b, 0.16)
        Behavior on color { ColorAnimation { duration: 150 } }

        scale: switchMa.pressed ? 0.92 : 1.0
        Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutQuad } }

        Rectangle {
            width: 14
            height: 14
            radius: 7
            anchors.verticalCenter: parent.verticalCenter
            x: switchRoot.checked ? parent.width - width - 3 : 3
            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
            color: settingsSection.paperCol
        }

        MouseArea {
            id: switchMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: switchRoot.toggled()
        }
    }
}
