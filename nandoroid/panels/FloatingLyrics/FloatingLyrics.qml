import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../../core"
import "../../core/functions" as Functions
import "../../services"
import "../../widgets"

/**
 * Floating Lyrics Pill — compact, movable Material 3 pill that appears right
 * below the status bar and stays above all open windows (WlrLayer.Overlay),
 * matching the Volume / Brightness OSD indicator style.
 *
 * - Drag anywhere on the pill to reposition (persisted in config).
 * - Double-click to snap back to top-center below the status bar.
 * - Right-click or click the hover close button to dismiss.
 */
Scope {
    id: scope

    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
        ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

    readonly property bool shouldShow: Config.ready
        && Config.options.appearance?.lyrics?.showFloatingLyrics === true
        && !GlobalStates.screenLocked

    PanelWindow {
        id: root
        screen: scope.focusedScreen
        visible: scope.shouldShow || pillContainer.opacity > 0.01

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "nandoroid:floating-lyrics"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        // Only intercept input inside the pill itself; clicks pass through everywhere else
        mask: Region {
            item: pillContainer
        }

        readonly property string displayLyricText: {
            if (!MprisController.activePlayer) return I18nService.tr("No track playing")
            if (LyricsService.hasLyrics) {
                const idx = LyricsService.activeIndex
                if (idx >= 0 && idx < LyricsService.lyricsLines.length) {
                    const line = LyricsService.lyricsLines[idx]
                    const raw = (Config.ready && Config.options.appearance.lyrics.lyricsUseRomaji)
                        ? (line.romajiText || line.originalText || "")
                        : (line.originalText || "")
                    if (raw.trim() !== "") return raw.trim()
                }
                const first = LyricsService.lyricsLines[0]
                if (first && first.originalText) return "♪  " + first.originalText
            }
            if (LyricsService.status === "loading") return I18nService.tr("Preparing lyrics...")
            const title = Functions.StringUtils.cleanMusicTitle(MprisController.trackTitle)
            if (title) return "♪  " + title
            return I18nService.tr("No lyrics found")
        }

        // Hidden metrics probe so pill width smoothly adapts to the current line
        Text {
            id: pillTextProbe
            visible: false
            text: root.displayLyricText
            font.family: (Config.ready && Config.options.appearance.lyrics?.fontFamily !== "")
                ? Config.options.appearance.lyrics.fontFamily
                : Appearance.font.family.main
            font.pixelSize: Appearance.font.pixelSize.normal
            font.weight: Font.DemiBold
        }

        Item {
            id: pillContainer

            readonly property real minW: 190 * Appearance.effectiveScale
            readonly property real maxW: Math.min(740 * Appearance.effectiveScale, root.width * 0.86)
            readonly property real chromeW: (10 + 30 + 10 + 18 + (pillHover.hovered ? 36 : 8)) * Appearance.effectiveScale
            readonly property real targetW: Math.max(minW, Math.min(maxW, Math.ceil(pillTextProbe.implicitWidth) + chromeW))

            width: targetW
            height: 44 * Appearance.effectiveScale

            Behavior on width {
                enabled: !dragArea.dragging
                NumberAnimation {
                    duration: 300
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1, 1]
                }
            }

            readonly property real defaultCenterX: root.width / 2
            readonly property real defaultCenterY: Appearance.sizes.statusBarHeightCurrent
                + (12 * Appearance.effectiveScale)
                + (height / 2)

            readonly property real savedCenterX: (Config.ready && Config.options.appearance.lyrics.desktopCenterX >= 0)
                ? Config.options.appearance.lyrics.desktopCenterX
                : defaultCenterX
            readonly property real savedCenterY: (Config.ready && Config.options.appearance.lyrics.desktopCenterY >= 0)
                ? Config.options.appearance.lyrics.desktopCenterY
                : defaultCenterY

            function clampX(val) {
                const pad = 8 * Appearance.effectiveScale
                return Math.max(pad, Math.min(root.width - width - pad, val))
            }

            function clampY(val) {
                const pad = 8 * Appearance.effectiveScale
                return Math.max(pad, Math.min(root.height - height - pad, val))
            }

            property real manualX: 0
            property real manualY: 0
            property bool hasManualPos: false

            x: dragArea.dragging
                ? manualX
                : clampX(savedCenterX - width / 2)
            y: dragArea.dragging
                ? manualY
                : clampY(savedCenterY - height / 2)

            Behavior on x {
                enabled: !dragArea.dragging
                NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
            }
            Behavior on y {
                enabled: !dragArea.dragging
                NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
            }

            // OSD-matching appearance transition
            opacity: scope.shouldShow ? 1 : 0
            scale: scope.shouldShow ? 1 : 0.92
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutQuint } }
            Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutQuint } }

            StyledRectangularShadow {
                target: pillBg
                z: -1
            }

            Rectangle {
                id: pillBg
                anchors.fill: parent
                radius: height / 2
                color: Appearance.m3colors.m3surfaceContainer
                border.width: 1
                border.color: dragArea.dragging
                    ? Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3primary, 0.7)
                    : Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3outlineVariant, 0.35)

                Behavior on border.color { ColorAnimation { duration: 180 } }

                HoverHandler {
                    id: pillHover
                }

                // Drag + reset + right-click close area
                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    hoverEnabled: true
                    cursorShape: dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                    property bool dragging: false
                    property real pressGlobalX: 0
                    property real pressGlobalY: 0
                    property real startX: 0
                    property real startY: 0

                    onPressed: (mouse) => {
                        if (mouse.button === Qt.RightButton) {
                            Config.options.appearance.lyrics.showFloatingLyrics = false
                            return
                        }
                        const pt = mapToItem(null, mouse.x, mouse.y)
                        pressGlobalX = pt.x
                        pressGlobalY = pt.y
                        startX = pillContainer.x
                        startY = pillContainer.y
                        pillContainer.manualX = startX
                        pillContainer.manualY = startY
                        dragging = true
                    }

                    onPositionChanged: (mouse) => {
                        if (!dragging) return
                        const pt = mapToItem(null, mouse.x, mouse.y)
                        pillContainer.manualX = pillContainer.clampX(startX + (pt.x - pressGlobalX))
                        pillContainer.manualY = pillContainer.clampY(startY + (pt.y - pressGlobalY))
                    }

                    onReleased: (mouse) => {
                        if (!dragging) return
                        const moved = Math.abs(pillContainer.manualX - startX) > 3
                            || Math.abs(pillContainer.manualY - startY) > 3
                        if (moved) {
                            Config.options.appearance.lyrics.desktopCenterX = pillContainer.manualX + pillContainer.width / 2
                            Config.options.appearance.lyrics.desktopCenterY = pillContainer.manualY + pillContainer.height / 2
                            Config.options.appearance.lyrics.desktopX = -1
                            Config.options.appearance.lyrics.desktopY = -1
                        }
                        dragging = false
                    }

                    onCanceled: dragging = false

                    onDoubleClicked: (mouse) => {
                        if (mouse.button === Qt.LeftButton) {
                            // Snap back to top-center right below the status bar
                            Config.options.appearance.lyrics.desktopCenterX = -1
                            Config.options.appearance.lyrics.desktopCenterY = -1
                            Config.options.appearance.lyrics.desktopX = -1
                            Config.options.appearance.lyrics.desktopY = -1
                        }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 7 * Appearance.effectiveScale
                    anchors.rightMargin: (pillHover.hovered ? 8 : 14) * Appearance.effectiveScale
                    spacing: 10 * Appearance.effectiveScale

                    // Left OSD-style primary icon badge
                    Rectangle {
                        Layout.preferredWidth: 30 * Appearance.effectiveScale
                        Layout.preferredHeight: 30 * Appearance.effectiveScale
                        Layout.alignment: Qt.AlignVCenter
                        radius: height / 2
                        color: Appearance.m3colors.m3primaryContainer

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: MprisController.isPlaying ? "lyrics" : "music_note"
                            iconSize: 17 * Appearance.effectiveScale
                            fill: 1
                            color: Appearance.m3colors.m3onPrimaryContainer
                        }
                    }

                    // Center Spotify-style animated single-line lyrics
                    AnimatedLyricLine {
                        id: lyricLine
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        text: root.displayLyricText
                        fontFamily: (Config.ready && Config.options.appearance.lyrics?.fontFamily !== "")
                            ? Config.options.appearance.lyrics.fontFamily
                            : Appearance.font.family.main
                        fontPixelSize: Appearance.font.pixelSize.normal
                        fontWeight: Font.DemiBold
                        color: Appearance.m3colors.m3onSurface
                        horizontalAlignment: Text.AlignLeft
                        elide: Text.ElideRight
                        animateChanges: true
                        animationDuration: 340
                    }

                    // Right hover close button
                    Rectangle {
                        id: closeBtn
                        Layout.preferredWidth: pillHover.hovered ? 26 * Appearance.effectiveScale : 0
                        Layout.preferredHeight: 26 * Appearance.effectiveScale
                        Layout.alignment: Qt.AlignVCenter
                        radius: height / 2
                        opacity: pillHover.hovered ? 1 : 0
                        visible: opacity > 0.01
                        color: closeMouse.containsMouse
                            ? Appearance.m3colors.m3surfaceContainerHighest
                            : "transparent"

                        Behavior on Layout.preferredWidth { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                        Behavior on color { ColorAnimation { duration: 120 } }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "close"
                            iconSize: 16 * Appearance.effectiveScale
                            color: Appearance.m3colors.m3onSurfaceVariant
                        }

                        MouseArea {
                            id: closeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Config.options.appearance.lyrics.showFloatingLyrics = false
                        }
                    }
                }
            }
        }
    }
}
