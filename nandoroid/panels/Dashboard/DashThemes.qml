import "../../core"
import "../../core/functions" as Functions
import "../../widgets"
import "../../services"
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects

/**
 * Dashboard Tab 5: Omarchy Theme Switcher
 * Material 3 theme grid integrated with OmarchyThemeService.
 */
ColumnLayout {
    id: root
    spacing: 12 * Appearance.effectiveScale

    property string searchQuery: ""
    property string filterMode: "all" // "all" | "dark" | "light" | "custom"

    function focusSearch() {
        searchInput.forceActiveFocus();
        searchInput.selectAll();
    }

    function clearSearch() {
        searchQuery = "";
        searchInput.text = "";
    }

    readonly property var filteredThemes: {
        const list = OmarchyThemeService.availableThemes || [];
        const q = root.searchQuery.trim().toLowerCase();
        const mode = root.filterMode;
        const activeSlug = OmarchyThemeService.currentThemeName;

        let out = [];
        for (let i = 0; i < list.length; i++) {
            const t = list[i];
            if (mode === "dark" && !t.isDark) continue;
            if (mode === "light" && t.isDark) continue;
            if (mode === "custom" && !t.isUser) continue;
            if (q !== "" && !t.name.toLowerCase().includes(q) && !t.slug.toLowerCase().includes(q)) continue;
            out.push(t);
        }

        // Keep active theme pinned first when not searching so it's immediately visible
        if (q === "" && activeSlug !== "") {
            out.sort((a, b) => {
                if (a.slug === activeSlug) return -1;
                if (b.slug === activeSlug) return 1;
                return a.name.localeCompare(b.name);
            });
        }
        return out;
    }

    // ── Header: Search Bar + Filter Chips + Refresh ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 8 * Appearance.effectiveScale

        // M3 Pill Search Field
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 42 * Appearance.effectiveScale
            radius: height / 2
            color: Appearance.m3colors.m3surfaceContainerHigh
            border.width: searchInput.activeFocus ? 2 : 0
            border.color: Appearance.colors.colPrimary

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14 * Appearance.effectiveScale
                anchors.rightMargin: 10 * Appearance.effectiveScale
                spacing: 8 * Appearance.effectiveScale

                MaterialSymbol {
                    text: "search"
                    iconSize: 18 * Appearance.effectiveScale
                    color: searchInput.activeFocus ? Appearance.colors.colPrimary : Appearance.colors.colSubtext
                }

                TextInput {
                    id: searchInput
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    verticalAlignment: TextInput.AlignVCenter
                    color: Appearance.m3colors.m3onSurface
                    selectionColor: Appearance.colors.colPrimaryContainer
                    selectedTextColor: Appearance.colors.colOnPrimaryContainer
                    font.family: Appearance.font.family.main
                    font.pixelSize: Appearance.font.pixelSize.small
                    clip: true
                    onTextChanged: root.searchQuery = text

                    Keys.onReturnPressed: {
                        if (root.filteredThemes.length > 0) {
                            OmarchyThemeService.applyOmarchyTheme(root.filteredThemes[0].slug);
                        }
                    }
                    Keys.onEscapePressed: (event) => {
                        if (text.length > 0) {
                            root.clearSearch();
                            event.accepted = true;
                        } else {
                            event.accepted = false; // Bubble up to close Dashboard
                        }
                    }

                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: I18nService.tr("Search Omarchy themes...")
                        color: Appearance.colors.colSubtext
                        font.pixelSize: Appearance.font.pixelSize.small
                        visible: searchInput.text.length === 0
                    }
                }

                RippleButton {
                    visible: searchInput.text.length > 0
                    implicitWidth: 26 * Appearance.effectiveScale
                    implicitHeight: 26 * Appearance.effectiveScale
                    buttonRadius: width / 2
                    colBackground: "transparent"
                    colBackgroundHover: Appearance.colors.colLayer3Hover
                    onClicked: {
                        root.clearSearch();
                        searchInput.forceActiveFocus();
                    }
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "close"
                        iconSize: 16 * Appearance.effectiveScale
                        color: Appearance.colors.colSubtext
                    }
                }
            }
        }

        // Filter Chips
        Row {
            spacing: 4 * Appearance.effectiveScale

            Repeater {
                model: [
                    { id: "all", label: I18nService.tr("All") },
                    { id: "dark", label: I18nService.tr("Dark") },
                    { id: "light", label: I18nService.tr("Light") },
                    { id: "custom", label: I18nService.tr("Custom") }
                ]

                delegate: RippleButton {
                    required property var modelData
                    readonly property bool selected: root.filterMode === modelData.id

                    implicitHeight: 36 * Appearance.effectiveScale
                    implicitWidth: chipLabel.implicitWidth + 24 * Appearance.effectiveScale
                    buttonRadius: height / 2
                    colBackground: selected ? Appearance.colors.colPrimary : Appearance.m3colors.m3surfaceContainerHigh
                    colBackgroundHover: selected
                        ? Appearance.colors.colPrimaryHover
                        : Functions.ColorUtils.mix(Appearance.m3colors.m3surfaceContainerHigh, Appearance.m3colors.m3onSurface, 0.90)
                    onClicked: root.filterMode = modelData.id

                    contentItem: StyledText {
                        id: chipLabel
                        anchors.centerIn: parent
                        text: modelData.label
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.weight: selected ? Font.DemiBold : Font.Medium
                        color: selected ? Appearance.colors.colOnPrimary : Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }
        }

        // Refresh themes list button
        RippleButton {
            implicitWidth: 38 * Appearance.effectiveScale
            implicitHeight: 38 * Appearance.effectiveScale
            buttonRadius: width / 2
            colBackground: Appearance.m3colors.m3surfaceContainerHigh
            colBackgroundHover: Functions.ColorUtils.mix(Appearance.m3colors.m3surfaceContainerHigh, Appearance.m3colors.m3onSurface, 0.90)
            onClicked: OmarchyThemeService.refreshThemes()

            contentItem: MaterialSymbol {
                anchors.centerIn: parent
                text: "refresh"
                iconSize: 18 * Appearance.effectiveScale
                color: Appearance.m3colors.m3onSurfaceVariant

                RotationAnimation on rotation {
                    running: OmarchyThemeService.loadingThemes
                    from: 0
                    to: 360
                    duration: 800
                    loops: Animation.Infinite
                }
            }
        }
    }

    // ── Theme Cards Grid ──
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        GridView {
            id: themeGrid
            anchors.fill: parent
            clip: true
            model: root.filteredThemes

            readonly property int columns: 3
            readonly property real cardGap: 10 * Appearance.effectiveScale
            cellWidth: Math.floor((width - 4 * Appearance.effectiveScale) / columns)
            cellHeight: Math.round(126 * Appearance.effectiveScale)

            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }

            delegate: Item {
                id: cardCell
                required property int index
                required property var modelData

                width: themeGrid.cellWidth
                height: themeGrid.cellHeight

                readonly property bool isActive: modelData.slug === OmarchyThemeService.currentThemeName
                readonly property bool isApplying: modelData.slug === OmarchyThemeService.applyingTheme
                readonly property bool isHovered: cardMouse.containsMouse

                Rectangle {
                    id: cardFrame
                    anchors.fill: parent
                    anchors.margins: 5 * Appearance.effectiveScale
                    radius: Appearance.rounding.normal
                    color: modelData.bg || Appearance.m3colors.m3surfaceContainerHigh
                    scale: cardMouse.pressed ? 0.97 : 1.0

                    Behavior on scale {
                        NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                    }

                    // Clipped wallpaper preview + bottom scrim
                    Item {
                        id: mediaLayer
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: mediaLayer.width
                                height: mediaLayer.height
                                radius: cardFrame.radius
                            }
                        }

                        // Fallback gradient if a theme has no preview image
                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: modelData.bg || "#181715" }
                                GradientStop { position: 1.0; color: Functions.ColorUtils.mix(modelData.accent || "#de7e3b", modelData.bg || "#181715", 0.35) }
                            }
                        }

                        Image {
                            id: previewImg
                            anchors.fill: parent
                            source: modelData.preview || ""
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                            smooth: true
                            sourceSize: Qt.size(320, 180)
                            opacity: status === Image.Ready ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                        }

                        // Bottom readability scrim
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: parent.height * 0.65
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "transparent" }
                                GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.48) }
                                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.84) }
                            }
                        }

                        // Subtle hover brightening veil
                        Rectangle {
                            anchors.fill: parent
                            color: "#ffffff"
                            opacity: cardCell.isHovered ? 0.07 : 0
                            Behavior on opacity { NumberAnimation { duration: 140 } }
                        }
                    }

                    // Top-left palette swatch pill (bg, accent, secondary)
                    Rectangle {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: 8 * Appearance.effectiveScale
                        height: 22 * Appearance.effectiveScale
                        width: swatchRow.implicitWidth + 12 * Appearance.effectiveScale
                        radius: height / 2
                        color: Qt.rgba(0, 0, 0, 0.52)
                        border.width: 1
                        border.color: Qt.rgba(1, 1, 1, 0.14)

                        Row {
                            id: swatchRow
                            anchors.centerIn: parent
                            spacing: 4 * Appearance.effectiveScale

                            Repeater {
                                model: [modelData.bg, modelData.accent, modelData.secondary]
                                delegate: Rectangle {
                                    required property string modelData
                                    width: 10 * Appearance.effectiveScale
                                    height: 10 * Appearance.effectiveScale
                                    radius: width / 2
                                    color: modelData
                                    border.width: 1
                                    border.color: Qt.rgba(1, 1, 1, 0.35)
                                }
                            }
                        }
                    }

                    // Top-right Active / Applying badge
                    Rectangle {
                        visible: cardCell.isActive || cardCell.isApplying
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 8 * Appearance.effectiveScale
                        width: 24 * Appearance.effectiveScale
                        height: 24 * Appearance.effectiveScale
                        radius: width / 2
                        color: Appearance.colors.colPrimary

                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: cardCell.isApplying ? "progress_activity" : "check"
                            iconSize: 15 * Appearance.effectiveScale
                            color: Appearance.colors.colOnPrimary

                            RotationAnimation on rotation {
                                running: cardCell.isApplying
                                from: 0
                                to: 360
                                duration: 900
                                loops: Animation.Infinite
                            }
                        }
                    }

                    // Bottom title + dark/light icon
                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 10 * Appearance.effectiveScale
                        anchors.rightMargin: 10 * Appearance.effectiveScale
                        anchors.bottomMargin: 8 * Appearance.effectiveScale
                        spacing: 6 * Appearance.effectiveScale

                        StyledText {
                            Layout.fillWidth: true
                            text: modelData.name
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: Font.DemiBold
                            color: "#f5f5f5"
                            elide: Text.ElideRight
                        }

                        MaterialSymbol {
                            text: modelData.isDark ? "dark_mode" : "light_mode"
                            iconSize: 14 * Appearance.effectiveScale
                            color: Qt.rgba(1, 1, 1, 0.78)
                        }
                    }

                    // Crisp selection / hover border overlay
                    Rectangle {
                        anchors.fill: parent
                        radius: cardFrame.radius
                        color: "transparent"
                        border.width: cardCell.isActive ? 2.5 : (cardCell.isHovered ? 1.5 : 1)
                        border.color: cardCell.isActive
                            ? Appearance.colors.colPrimary
                            : (cardCell.isHovered
                                ? Functions.ColorUtils.applyAlpha(Appearance.colors.colPrimary, 0.65)
                                : Qt.rgba(1, 1, 1, 0.10))

                        Behavior on border.color { ColorAnimation { duration: 150 } }
                    }

                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: OmarchyThemeService.applyOmarchyTheme(cardCell.modelData.slug)
                    }
                }
            }
        }

        // Empty state
        ColumnLayout {
            anchors.centerIn: parent
            visible: root.filteredThemes.length === 0 && !OmarchyThemeService.loadingThemes
            spacing: 8 * Appearance.effectiveScale

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                text: "palette"
                iconSize: 36 * Appearance.effectiveScale
                color: Appearance.colors.colSubtext
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: I18nService.tr("No matching themes")
                font.pixelSize: Appearance.font.pixelSize.normal
                color: Appearance.colors.colSubtext
            }
        }
    }
}
