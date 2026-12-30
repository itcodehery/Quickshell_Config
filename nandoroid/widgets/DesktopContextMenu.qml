import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Widgets
import Qt.labs.folderlistmodel
import "../core"
import "../core/functions" as Functions
import "../services"


/**
 * DesktopContextMenu.qml
 * A modern, premium right-click menu for the desktop.
 * Uses PanelWindow pattern for better focus and auto-close behavior.
 */
PanelWindow {
    id: root
    visible: false
    
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "nandoroid:desktop-context-menu"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore
    
    property var activeConfigObject: null
    property string activeWidgetName: ""
    property string activeWidgetSearchKeyword: ""
    property real targetX: 0
    property real targetY: 0
    property real _mouseX: 0
    property real _mouseY: 0
    
    signal backgroundRightClicked(real x, real y)

    property int currentAnimDuration: Appearance.animation.elementMoveEnter.duration
    property var currentAnimEasing: Appearance.animationCurves.expressiveDefaultSpatial
    
    color: "transparent"

    // Click outside to close or move menu
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                root.backgroundRightClicked(mouse.x, mouse.y)
            } else {
                root.close()
            }
        }
    }

    // Wallpaper folder images (all wallpapers of the current theme when enabled)
    FolderListModel {
        id: wallpaperFolder
        folder: {
            if (OmarchyThemeService.enabled && Wallpapers.currentThemeDir) {
                return "file://" + Functions.FileUtils.trimFileProtocol(Wallpapers.currentThemeDir)
            }
            const wallPath = Functions.FileUtils.trimFileProtocol(Config.options?.appearance?.background?.wallpaperPath ?? "")
            if (!wallPath || wallPath.length === 0) return ""
            const lastSlash = wallPath.lastIndexOf("/")
            return lastSlash > 0 ? ("file://" + wallPath.substring(0, lastSlash)) : ""
        }
        showDirs: false
        sortField: FolderListModel.Name
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
    }

    property var carouselModel: {
        const current = Functions.FileUtils.trimFileProtocol(Config.options?.appearance?.background?.wallpaperPath ?? "")
        let others = []
        for (let i = 0; i < wallpaperFolder.count; i++) {
            const fp = Functions.FileUtils.trimFileProtocol(wallpaperFolder.get(i, "filePath").toString())
            if (fp !== current) others.push(fp)
        }
        if (!current || current.length === 0) return others
        return [current, ...others]
    }

    readonly property var quickApps: [
        { label: "Zen Browser", ids: ["zen", "zen-browser", "app.zen_browser.zen"], svgIcon: "zen-browser-symbolic", fallbackCmd: ["zen-browser"] },
        { label: "Spotify", ids: ["spotify", "com.spotify.Client"], svgIcon: "spotify-symbolic", fallbackCmd: ["spotify"] },
        { label: "Files", ids: ["folio", "org.gnome.Nautilus", "nautilus", "thunar", "dolphin"], svgIcon: "files-symbolic", fallbackCmd: ["folio"] },
        { label: "LocalSend", ids: ["localsend", "org.localsend.localsend_app"], svgIcon: "localsend-symbolic", fallbackCmd: ["localsend"] }
    ]

    function findDesktopEntry(ids, fallbackName) {
        for (let i = 0; i < ids.length; i++) {
            const entry = DesktopEntries.byId(ids[i])
            if (entry) return entry
        }
        return DesktopEntries.heuristicLookup(fallbackName)
    }

    function launchQuickApp(appConfig) {
        const entry = findDesktopEntry(appConfig.ids, appConfig.label)
        if (entry) {
            entry.execute()
        } else if (appConfig.fallbackCmd && appConfig.fallbackCmd.length > 0) {
            Quickshell.execDetached(appConfig.fallbackCmd)
        }
        root.close()
    }

    Rectangle {
        id: menuContainer
        x: root.targetX
        y: root.targetY
        implicitWidth: root.activeConfigObject === null 
            ? (348 * Appearance.effectiveScale) 
            : Math.max(Appearance.sizes.contextMenuWidth, menuLayout.implicitWidth + (12 * Appearance.effectiveScale))
        implicitHeight: menuLayout.implicitHeight + (12 * Appearance.effectiveScale)
        
        radius: Appearance.rounding.normal
        color: "transparent"
        
        // Glassmorphism effect
        opacity: (root.visible && !root.isClosing) ? 0.98 : 0
        scale: (root.visible && !root.isClosing) ? 1 : 0.95
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation {
                duration: root.currentAnimDuration
                easing.bezierCurve: root.currentAnimEasing
            }
        }
        
        Behavior on scale {
            NumberAnimation {
                duration: root.currentAnimDuration
                easing.bezierCurve: root.currentAnimEasing
            }
        }

        // Prevent clicks on the menu from closing it
        MouseArea {
            anchors.fill: parent
            onPressed: (mouse) => mouse.accepted = true
        }

        ColumnLayout {
            id: menuLayout
            anchors.fill: parent
            anchors.margins: 6 * Appearance.effectiveScale
            spacing: 4 * Appearance.effectiveScale

            // --- Wallpaper carousel (same card as menu, ala upstream end4) ---
            Rectangle {
                id: carouselWrapper
                visible: root.activeConfigObject === null && !(Config.options?.appearance?.background?.liveWallpaperPath ?? "")
                Layout.fillWidth: true
                Layout.preferredHeight: 160 * Appearance.effectiveScale
                radius: Appearance.rounding.extraLarge
                color: Appearance.colors.colLayer0
                clip: true

                Carousel {
                    id: wallpaperCarousel
                    anchors.fill: parent
                    anchors.margins: 10 * Appearance.effectiveScale
                    model: root.carouselModel
                    largeItemWidthRatio: 0.52
                    mediumItemWidthRatio: 0.30
                    smallItemWidthRatio: 0.14
                    isOpen: root.visible
                    showFooter: true
                    onWallpaperSelected: (path) => {
                        root._pendingWallpaper = path
                        root.close()
                    }
                    onOpenMoreWallpapers: {
                        GlobalStates.wallpaperSelectorOpen = true
                        root.close()
                    }
                }
            }

            // --- Quick Launch App Strip ---
            SegmentedWrapper {
                id: quickAppsStrip
                visible: root.activeConfigObject === null
                Layout.fillWidth: true
                Layout.preferredHeight: Appearance.sizes.contextMenuItemHeight + (12 * Appearance.effectiveScale)
                orientation: Qt.Vertical
                maxRadius: Appearance.rounding.normal
                smallRadius: Appearance.rounding.verysmall
                color: Appearance.colors.colLayer0
                hasShadow: true

                HoverHandler {
                    onHoveredChanged: if (hovered) root.openSubmenuComponent = null
                }

                content: RowLayout {
                    id: quickAppsRow
                    readonly property real pad: 4 * Appearance.effectiveScale
                    readonly property real innerRadius: 4 * Appearance.effectiveScale
                    anchors.fill: parent
                    anchors.margins: pad
                    spacing: pad

                    Repeater {
                        model: root.quickApps
                        delegate: RippleButton {
                            id: appBtn
                            required property var modelData
                            required property int index
                            readonly property bool isFirst: index === 0
                            readonly property bool isLast: index === root.quickApps.length - 1

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            buttonRadius: 0
                            topLeftRadius: isFirst ? Math.max(quickAppsRow.innerRadius, quickAppsStrip.rTopLeft - quickAppsRow.pad) : quickAppsRow.innerRadius
                            bottomLeftRadius: isFirst ? Math.max(quickAppsRow.innerRadius, quickAppsStrip.rBottomLeft - quickAppsRow.pad) : quickAppsRow.innerRadius
                            topRightRadius: isLast ? Math.max(quickAppsRow.innerRadius, quickAppsStrip.rTopRight - quickAppsRow.pad) : quickAppsRow.innerRadius
                            bottomRightRadius: isLast ? Math.max(quickAppsRow.innerRadius, quickAppsStrip.rBottomRight - quickAppsRow.pad) : quickAppsRow.innerRadius
                            colBackground: "transparent"
                            colBackgroundHover: Appearance.colors.colLayer1Hover
                            colRipple: Appearance.colors.colLayer1Active

                            onClicked: root.launchQuickApp(modelData)

                            contentItem: Item {
                                CustomIcon {
                                    anchors.centerIn: parent
                                    width: 22 * Appearance.effectiveScale
                                    height: 22 * Appearance.effectiveScale
                                    source: modelData.svgIcon
                                    colorize: true
                                    color: appBtn.hovered ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer0

                                    Behavior on color {
                                        ColorAnimation { duration: 150 }
                                    }
                                }
                            }

                            StyledToolTip {
                                text: modelData.label
                            }
                        }
                    }
                }
            }

            // --- Widget Specific Items ---
            MenuItem {
                visible: root.activeConfigObject !== null && root.activeConfigObject.locked !== undefined
                menuText: (root.activeConfigObject && root.activeConfigObject.locked) ? I18nService.tr("Unlock %1 Position").replace("%1", I18nService.tr(root.activeWidgetName)) : I18nService.tr("Lock %1 Position").replace("%1", I18nService.tr(root.activeWidgetName))
                menuIcon: (root.activeConfigObject && root.activeConfigObject.locked) ? "lock_open" : "lock"
                onClicked: {
                    if (root.activeConfigObject) {
                        root.activeConfigObject.locked = !root.activeConfigObject.locked
                    }
                    root.close()
                }
            }

            MenuItem {
                visible: root.activeConfigObject !== null && root.activeWidgetName !== ""
                menuText: I18nService.tr("%1 Settings").replace("%1", I18nService.tr(root.activeWidgetName))
                menuIcon: "settings" // Generic settings icon for widgets
                onClicked: {
                    GlobalStates.settingsPageIndex = 5 // Widgets panel is index 5
                    SearchRegistry.currentSearch = root.activeWidgetSearchKeyword
                    GlobalStates.activateSettings()
                    root.close()
                }
            }

            // --- General Desktop Items ---

            MenuItem {
                id: widgetsRow
                visible: root.activeConfigObject === null
                menuText: I18nService.tr("Widgets")
                menuIcon: "widgets"
                rightIcon: "chevron_right"
                
                Component {
                    id: widgetsSubmenu
                    DesktopWidgetsSubmenu {}
                }
                
                HoverHandler {
                    onHoveredChanged: {
                        if (hovered) {
                            submenuCloseTimer.stop()
                            root.openSubmenuComponent = widgetsSubmenu
                            root.submenuAnchorY = menuContainer.y + widgetsRow.mapToItem(menuContainer, 0, 0).y
                        } else {
                            submenuCloseTimer.restart()
                        }
                    }
                }
                
                onClicked: {
                    GlobalStates.settingsPageIndex = 5 // Widgets panel
                    SearchRegistry.currentSearch = ""
                    GlobalStates.activateSettings()
                    root.close()
                }
            }

            
            MenuItem {
                visible: root.activeConfigObject === null
                menuText: I18nService.tr("Display settings")
                menuIcon: "monitor"
                
                HoverHandler {
                    onHoveredChanged: if (hovered) root.openSubmenuComponent = null
                }
                
                onClicked: {
                    GlobalStates.settingsPageIndex = 3 // Display
                    SearchRegistry.currentSearch = ""
                    GlobalStates.activateSettings()
                    root.close()
                }
            }

            MenuItem {
                visible: root.activeConfigObject === null
                menuText: I18nService.tr("Theme switcher")
                menuIcon: "style"

                HoverHandler {
                    onHoveredChanged: if (hovered) root.openSubmenuComponent = null
                }

                onClicked: {
                    root._pendingThemeSwitcher = true
                    root.close()
                }
            }

            MenuItem {
                visible: root.activeConfigObject === null
                menuText: I18nService.tr("Customize")
                menuIcon: "palette"
                
                HoverHandler {
                    onHoveredChanged: if (hovered) root.openSubmenuComponent = null
                }
                
                onClicked: {
                    GlobalStates.settingsPageIndex = 4 // Customize
                    SearchRegistry.currentSearch = ""
                    GlobalStates.activateSettings()
                    root.close()
                }
            }
        }
    }

    Process {
        id: terminalProcess
        command: ["kitty"]
    }

    // Helper component for menu items
    component MenuItem : SegmentedWrapper {
        id: itemRoot
        property string menuText: ""
        property string menuIcon: ""
        property string rightIcon: ""
        
        Layout.fillWidth: true
        Layout.preferredHeight: Appearance.sizes.contextMenuItemHeight + (12 * Appearance.effectiveScale)
        
        // Expose implicitWidth so the parent layout can calculate dynamic width correctly
        implicitWidth: contentButton.implicitWidth
        
        orientation: Qt.Vertical
        maxRadius: Appearance.rounding.normal
        smallRadius: Appearance.rounding.verysmall
        
        color: Appearance.colors.colLayer0
        hasShadow: true
        
        signal clicked()
        
        content: RippleButton {
            id: contentButton
            anchors.fill: parent
            
            buttonRadius: 0
            topLeftRadius: itemRoot.rTopLeft
            topRightRadius: itemRoot.rTopRight
            bottomLeftRadius: itemRoot.rBottomLeft
            bottomRightRadius: itemRoot.rBottomRight
            
            colBackground: "transparent"
            
            onClicked: itemRoot.clicked()
            
            // Define padding for the content
            leftPadding: 12 * Appearance.effectiveScale
            rightPadding: 12 * Appearance.effectiveScale
            
            // Explicitly calculate implicit width to ensure parent layout sizes correctly
            implicitWidth: leftPadding + rightPadding + contentRow.implicitWidth
            
            contentItem: RowLayout {
            id: contentRow
            spacing: 12 * Appearance.effectiveScale
            
            MaterialSymbol {
                text: itemRoot.menuIcon
                iconSize: Appearance.sizes.iconSize * 0.9
                color: Appearance.colors.colOnLayer0
            }
            
            StyledText {
                text: itemRoot.menuText
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colOnLayer0
                Layout.fillWidth: true
            }
            
            MaterialSymbol {
                visible: itemRoot.rightIcon !== ""
                text: itemRoot.rightIcon
                iconSize: Appearance.sizes.iconSize * 0.9
                color: Appearance.colors.colOnLayer0
                Layout.alignment: Qt.AlignRight
            }
        }
    }
}

    Loader {
        id: submenuLoader
        active: root.openSubmenuComponent !== null && root.visible
        sourceComponent: root.openSubmenuComponent
        x: {
            let submenuWidth = item ? item.width : (348 * Appearance.effectiveScale);
            let rightPos = menuContainer.x + menuContainer.width + 12 * Appearance.effectiveScale;
            if (rightPos + submenuWidth + 12 * Appearance.effectiveScale <= root.screen.width) {
                return rightPos;
            } else {
                let leftPos = menuContainer.x - submenuWidth - 12 * Appearance.effectiveScale;
                return Math.max(12 * Appearance.effectiveScale, leftPos);
            }
        }
        y: Math.min(root.submenuAnchorY, root.screen.height - height - 12 * Appearance.effectiveScale)
        
        HoverHandler {
            onHoveredChanged: {
                if (hovered) submenuCloseTimer.stop()
                else submenuCloseTimer.restart()
            }
        }

        // Also block click-through on submenu background - only when submenu actually shown
        MouseArea {
            anchors.fill: parent
            enabled: submenuLoader.item !== null && root.openSubmenuComponent !== null
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: (mouse) => mouse.accepted = true
            // keep hover alive while over submenu chrome (behind ColumnLayout due to declaration order)
            z: -1
        }
        
        onLoaded: {
            item.opacity = 0
            item.scale = 0.95
            opacityAnim.start()
            scaleAnim.start()
        }
        
        NumberAnimation {
            id: opacityAnim
            target: submenuLoader.item
            property: "opacity"
            to: 1
            duration: Appearance.animation.elementMoveEnter.duration
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
        NumberAnimation {
            id: scaleAnim
            target: submenuLoader.item
            property: "scale"
            to: 1
            duration: Appearance.animation.elementMoveEnter.duration
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
    }

    // Hover bridge over 12px gap between menu and submenu - prevents flicker when crossing
    Item {
        id: submenuHoverBridge
        visible: root.openSubmenuComponent !== null && root.visible && submenuLoader.active && submenuLoader.item
        x: {
            let w = submenuLoader.item ? submenuLoader.item.width : (348 * Appearance.effectiveScale);
            let rightPos = menuContainer.x + menuContainer.width + 12 * Appearance.effectiveScale;
            if (rightPos + w + 12 * Appearance.effectiveScale <= root.screen.width) {
                return menuContainer.x + menuContainer.width;
            } else {
                return submenuLoader.x + w;
            }
        }
        y: submenuLoader.y
        width: 12 * Appearance.effectiveScale
        height: submenuLoader.height
        HoverHandler {
            // Only stop timer when over gap, don't restart on exit (submenuLoader/widgetsRow handle restart)
            onHoveredChanged: if (hovered) submenuCloseTimer.stop()
        }
        // Don't let clicks in the gap close the menu via background MouseArea
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onPressed: (mouse) => mouse.accepted = true
        }
    }

    Timer {
        id: submenuCloseTimer
        interval: 220
        onTriggered: root.openSubmenuComponent = null
    }

    // Animation state
    property bool isClosing: false
    property var openSubmenuComponent: null
    property real submenuAnchorY: 0

    property string _pendingWallpaper: ""
    property bool _pendingThemeSwitcher: false

    Timer {
        id: hideTimer
        interval: Appearance.animation.elementMoveExit.duration + 50
        onTriggered: {
            if (root._pendingWallpaper) {
                Wallpapers.select(root._pendingWallpaper, Appearance.m3colors.darkmode)
                root._pendingWallpaper = ""
            }
            const openThemeSwitcher = root._pendingThemeSwitcher
            root._pendingThemeSwitcher = false
            root.visible = false;
            root.isClosing = false;
            root.activeConfigObject = null;
            root.activeWidgetName = "";
            root.activeWidgetSearchKeyword = "";
            root.openSubmenuComponent = null;
            GlobalStates.desktopContextMenuOpen = false;
            if (openThemeSwitcher) {
                GlobalStates.openDashboardTab(4)
            }
        }
    }

    function openAt(x, y, configObject = null, widgetName = "", widgetSearchKeyword = "") {
        root._mouseX = x
        root._mouseY = y
        root.activeConfigObject = configObject
        root.activeWidgetName = widgetName
        root.activeWidgetSearchKeyword = widgetSearchKeyword
        hideTimer.stop();
        wallpaperCarousel.currentIndex = 0;
        
        // Ensure enter animation parameters
        root.currentAnimDuration = Appearance.animation.elementMoveEnter.duration;
        root.currentAnimEasing = Appearance.animationCurves.expressiveDefaultSpatial;
        
        // Target calculation
        const screenWidth = root.screen.width;
        const screenHeight = root.screen.height;
        const menuWidth = menuContainer.implicitWidth;
        const menuHeight = menuLayout.implicitHeight + (12 * Appearance.effectiveScale);
        
        // Constrain to screen
        root.targetX = Math.min(root._mouseX, screenWidth - menuWidth - 10 * Appearance.effectiveScale);
        if (root._mouseY + menuHeight > screenHeight - 10 * Appearance.effectiveScale) {
            root.targetY = root._mouseY - menuHeight;
        } else {
            root.targetY = root._mouseY;
        }
        root.targetY = Math.max(10 * Appearance.effectiveScale, root.targetY);
        
        root.isClosing = false;
        root.visible = true;
        GlobalStates.desktopContextMenuOpen = true;
    }

    function close() {
        if (!root.visible || root.isClosing) return
        
        // Ensure exit animation parameters FIRST
        root.currentAnimDuration = Appearance.animation.elementMoveExit.duration;
        root.currentAnimEasing = Appearance.animationCurves.emphasizedAccel;
        
        // Trigger bindings to evaluate to 0
        root.isClosing = true;
        hideTimer.start();
    }

    signal menuClosed()
    onVisibleChanged: {
        if (!visible) {
            menuClosed();
        }
    }

    HyprlandFocusGrab {
        id: focusGrab
        active: root.visible
        windows: [root]
        onCleared: root.close()
    }
}
