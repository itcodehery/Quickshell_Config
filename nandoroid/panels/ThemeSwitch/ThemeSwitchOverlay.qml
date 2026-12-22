import "../../core"
import "../../core/functions" as Functions
import "../../widgets"
import "../../services"
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

/**
 * Minimalist fullscreen foreground animation ("Chromatic Veil & Horizon Aperture")
 * triggered on Omarchy theme and wallpaper switches.
 * Renders on WlrLayer.Overlay with an empty input mask (100% click-through).
 */
Scope {
    id: root

    property bool overlayActive: false
    property string switchMode: "theme" // "theme" | "wallpaper"

    // Theme payload
    property string themeName: ""
    property color themeBg: "#181715"
    property color themeAccent: "#de7e3b"
    property color themeSecondary: "#888888"
    property bool themeIsDark: true

    // Wallpaper payload
    property string wallpaperUrl: ""
    property string wallpaperLabel: ""
    property string wallpaperTheme: ""

    // Shared animation progress values driven by a single timeline
    property real veilOpacity: 0.0
    property real ringProgress: 0.0
    property real sweepProgress: 0.0
    property real cardOpacity: 0.0
    property real cardScale: 0.88
    property real lineProgress: 0.0

    function _humanizeWallpaper(pathOrUrl) {
        const clean = String(pathOrUrl || "").replace(/^file:\/\//, "");
        const file = clean.split("/").pop() || "";
        const stem = file.replace(/\.[^.]+$/, "").replace(/^\d+[-_\s]*/, "");
        const words = stem.split(/[-_]+/).filter(Boolean).map(p => p.charAt(0).toUpperCase() + p.slice(1));
        return words.length > 0 ? words.join(" ") : (file || "Wallpaper");
    }

    function triggerTheme(data) {
        if (!data) return;
        switchMode = "theme";
        themeName = data.name || data.slug || "Omarchy";
        themeBg = data.bg || Appearance.m3colors.m3surface;
        themeAccent = data.accent || Appearance.colors.colPrimary;
        themeSecondary = data.secondary || Appearance.colors.colSecondary;
        themeIsDark = data.isDark !== false;
        _startAnimation();
    }

    function triggerWallpaper(pathOrUrl, tName) {
        if (!pathOrUrl) return;
        switchMode = "wallpaper";
        wallpaperUrl = String(pathOrUrl).startsWith("file://") ? String(pathOrUrl) : ("file://" + pathOrUrl);
        wallpaperLabel = _humanizeWallpaper(pathOrUrl);
        wallpaperTheme = tName || OmarchyThemeService.currentThemeName || "";
        themeAccent = Appearance.colors.colPrimary;
        themeSecondary = Appearance.colors.colSecondary;
        _startAnimation();
    }

    function _startAnimation() {
        playAnim.stop();
        veilOpacity = 0.0;
        ringProgress = 0.0;
        sweepProgress = 0.0;
        cardOpacity = 0.0;
        cardScale = 0.88;
        lineProgress = 0.0;
        overlayActive = true;
        playAnim.start();
    }

    Connections {
        target: OmarchyThemeService
        function onThemeSwitchVisual(themeData) {
            root.triggerTheme(themeData);
        }
        function onWallpaperSwitchVisual(path, themeName) {
            root.triggerWallpaper(path, themeName);
        }
    }

    SequentialAnimation {
        id: playAnim
        onFinished: root.overlayActive = false

        // Phase 1: Kinetic Entrance + Light Sweep (320ms)
        ParallelAnimation {
            NumberAnimation {
                target: root; property: "veilOpacity"; from: 0.0; to: 1.0
                duration: 280; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root; property: "ringProgress"; from: 0.0; to: 0.55
                duration: 340; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root; property: "sweepProgress"; from: 0.0; to: 1.0
                duration: 520; easing.type: Easing.InOutCubic
            }
            NumberAnimation {
                target: root; property: "cardOpacity"; from: 0.0; to: 1.0
                duration: 260; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root; property: "cardScale"; from: 0.88; to: 1.0
                duration: 340; easing.type: Easing.OutBack; easing.overshoot: 1.15
            }
        }

        // Phase 2: Hold + Horizon Ring Expansion (620ms)
        ParallelAnimation {
            NumberAnimation {
                target: root; property: "ringProgress"; from: 0.55; to: 1.0
                duration: 620; easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: root; property: "lineProgress"; from: 0.0; to: 1.0
                duration: 600; easing.type: Easing.InOutQuart
            }
        }

        // Phase 3: Minimalist Dissolve (360ms)
        ParallelAnimation {
            NumberAnimation {
                target: root; property: "veilOpacity"; to: 0.0
                duration: 360; easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: root; property: "cardOpacity"; to: 0.0
                duration: 320; easing.type: Easing.InCubic
            }
            NumberAnimation {
                target: root; property: "cardScale"; to: 1.04
                duration: 360; easing.type: Easing.InCubic
            }
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            readonly property var targetScreen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name)
                ?? GlobalStates.activeScreen
                ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
            readonly property bool isActiveScreen: modelData === targetScreen
            visible: root.overlayActive && isActiveScreen

        WlrLayershell.namespace: "nandoroid:theme-switch-overlay"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        // Fully click-through so it never intercepts mouse/touch events
        mask: Region {}

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // ── 1. Subtle Fullscreen Chromatic Veil & Kinetic Horizon Rings ──
        Item {
            anchors.fill: parent
            opacity: root.veilOpacity

            // Expanding concentric water-ripple rings with soft blur
            Item {
                anchors.fill: parent
                layer.enabled: true
                layer.effect: FastBlur {
                    radius: 22 * Appearance.effectiveScale
                }

                Repeater {
                    model: [
                        { delay: 0.0, maxScale: 1.30, alpha: 0.55, width: 8.0 },
                        { delay: 0.14, maxScale: 1.02, alpha: 0.42, width: 6.0 },
                        { delay: 0.28, maxScale: 0.76, alpha: 0.30, width: 4.5 }
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        readonly property real p: Math.max(0, Math.min(1, (root.ringProgress - modelData.delay) / (1.0 - modelData.delay)))
                        readonly property real diameter: Math.max(win.width, win.height) * modelData.maxScale * p
                        anchors.centerIn: parent
                        width: diameter
                        height: diameter
                        radius: diameter / 2
                        color: "transparent"
                        border.width: modelData.width * Appearance.effectiveScale
                        border.color: Functions.ColorUtils.applyAlpha(root.themeAccent, modelData.alpha * (1.0 - p))
                        visible: p > 0 && p < 1
                    }
                }
            }

            // Minimalist diagonal light sweep across the screen
            Item {
                anchors.fill: parent
                clip: true

                Rectangle {
                    width: win.width * 0.28
                    height: win.height * 1.6
                    y: -win.height * 0.3
                    x: -width + (win.width + width * 2) * root.sweepProgress
                    rotation: 18
                    opacity: Math.sin(root.sweepProgress * Math.PI) * 0.24
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop { position: 0.5; color: Functions.ColorUtils.applyAlpha(root.themeAccent, 0.55) }
                        GradientStop { position: 1.0; color: "transparent" }
                    }
                }
            }
        }

        // ── 2A. Theme Switch Centerpiece (Minimalist Chromatic Capsule) ──
        Item {
            anchors.centerIn: parent
            visible: root.switchMode === "theme"
            opacity: root.cardOpacity
            scale: root.cardScale
            width: themePill.implicitWidth
            height: themePill.implicitHeight

            Rectangle {
                id: themePill
                implicitWidth: Math.max(420 * Appearance.effectiveScale, themeRow.implicitWidth + 72 * Appearance.effectiveScale)
                implicitHeight: 108 * Appearance.effectiveScale
                radius: height / 2
                color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3surfaceContainerLowest, 0.94)

                layer.enabled: true
                layer.effect: DropShadow {
                    horizontalOffset: 0
                    verticalOffset: 14 * Appearance.effectiveScale
                    radius: 40 * Appearance.effectiveScale
                    samples: 32
                    color: Functions.ColorUtils.applyAlpha("#000000", 0.36)
                }

                RowLayout {
                    id: themeRow
                    anchors.centerIn: parent
                    spacing: 22 * Appearance.effectiveScale

                    // Expressive rotating Cookie7Sided emblem
                    Item {
                        width: 58 * Appearance.effectiveScale
                        height: 58 * Appearance.effectiveScale

                        MaterialShape {
                            anchors.fill: parent
                            shape: MaterialShape.Shape.Cookie7Sided
                            color: root.themeAccent
                            rotation: root.ringProgress * 60
                        }

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: root.themeIsDark ? "dark_mode" : "light_mode"
                            iconSize: 25 * Appearance.effectiveScale
                            color: Appearance.colors.colOnPrimary
                        }
                    }

                    ColumnLayout {
                        spacing: 3 * Appearance.effectiveScale

                        StyledText {
                            text: "THEME"
                            font.pixelSize: 12 * Appearance.effectiveScale
                            font.weight: Font.Bold
                            font.letterSpacing: 2.0
                            color: root.themeAccent
                        }

                        StyledText {
                            text: root.themeName
                            font.family: Appearance.font.family.title
                            font.pixelSize: Math.round(24 * Appearance.effectiveScale)
                            font.weight: Font.Bold
                            color: Appearance.m3colors.m3onSurface
                        }
                    }

                    // 3-dot chromatic palette swatch
                    Row {
                        spacing: 8 * Appearance.effectiveScale
                        Layout.leftMargin: 8 * Appearance.effectiveScale

                        Repeater {
                            model: [root.themeBg, root.themeAccent, root.themeSecondary]
                            delegate: Rectangle {
                                required property color modelData
                                width: 18 * Appearance.effectiveScale
                                height: 18 * Appearance.effectiveScale
                                radius: width / 2
                                color: modelData
                            }
                        }
                    }
                }

                // Bottom accent hairline sweep
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 3 * Appearance.effectiveScale
                    width: (parent.width - 80 * Appearance.effectiveScale) * root.lineProgress
                    radius: height / 2
                    color: root.themeAccent
                    opacity: 0.9
                }
            }
        }

        // ── 2B. Wallpaper Switch Centerpiece (Minimalist Framed Preview Card) ──
        Item {
            anchors.centerIn: parent
            visible: root.switchMode === "wallpaper"
            opacity: root.cardOpacity
            scale: root.cardScale
            width: 460 * Appearance.effectiveScale
            height: 300 * Appearance.effectiveScale

            Rectangle {
                id: wallCard
                anchors.fill: parent
                radius: 28 * Appearance.effectiveScale
                color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3surfaceContainerLowest, 0.94)

                layer.enabled: true
                layer.effect: DropShadow {
                    horizontalOffset: 0
                    verticalOffset: 14 * Appearance.effectiveScale
                    radius: 42 * Appearance.effectiveScale
                    samples: 32
                    color: Functions.ColorUtils.applyAlpha("#000000", 0.40)
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 10 * Appearance.effectiveScale
                    spacing: 10 * Appearance.effectiveScale

                    Item {
                        id: wallPreviewClip
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: wallPreviewClip.width
                                height: wallPreviewClip.height
                                radius: 20 * Appearance.effectiveScale
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: Appearance.m3colors.m3surfaceContainerHigh
                        }

                        Image {
                            anchors.fill: parent
                            source: root.wallpaperUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                            smooth: true
                            sourceSize: Qt.size(920, 600)
                        }

                        // Micro tag pill
                        Rectangle {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.margins: 10 * Appearance.effectiveScale
                            height: 26 * Appearance.effectiveScale
                            width: wallTagRow.implicitWidth + 16 * Appearance.effectiveScale
                            radius: height / 2
                            color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3surfaceContainerLowest, 0.88)

                            Row {
                                id: wallTagRow
                                anchors.centerIn: parent
                                spacing: 5 * Appearance.effectiveScale

                                MaterialSymbol {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "wallpaper"
                                    iconSize: 14 * Appearance.effectiveScale
                                    color: root.themeAccent
                                }

                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "WALLPAPER"
                                    font.pixelSize: 10 * Appearance.effectiveScale
                                    font.weight: Font.Bold
                                    font.letterSpacing: 1.5
                                    color: Appearance.m3colors.m3onSurface
                                }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 10 * Appearance.effectiveScale
                        Layout.rightMargin: 10 * Appearance.effectiveScale
                        Layout.bottomMargin: 6 * Appearance.effectiveScale
                        spacing: 10 * Appearance.effectiveScale

                        StyledText {
                            Layout.fillWidth: true
                            text: root.wallpaperLabel
                            font.family: Appearance.font.family.title
                            font.pixelSize: Math.round(18 * Appearance.effectiveScale)
                            font.weight: Font.Bold
                            color: Appearance.m3colors.m3onSurface
                            elide: Text.ElideRight
                        }

                        StyledText {
                            visible: root.wallpaperTheme !== ""
                            text: root.wallpaperTheme
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: root.themeAccent
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }
    }
    }
}
