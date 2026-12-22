import "../../core"
import "../../core/functions" as Functions
import "../../widgets"
import "../../services"
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Qt5Compat.GraphicalEffects

/**
 * Dashboard Tab 4: Omarchy Theme Switcher
 * Material 3 Expressive theme grid integrated with OmarchyThemeService.
 * Uses tonal surface hierarchy, expressive shape morphing, and zero borders.
 */
ColumnLayout {
    id: root
    spacing: 12 * Appearance.effectiveScale
    focus: true

    property string searchQuery: ""
    property string filterMode: "all" // "all" | "dark" | "light" | "custom"
    readonly property string activeSubTab: GlobalStates.themesSubTab || "themes"
    property int selectedIndex: 0

    function focusPanel() {
        root.forceActiveFocus();
    }

    function focusSearch() {
        searchInput.forceActiveFocus();
        searchInput.selectAll();
    }

    function clearSearch() {
        searchQuery = "";
        searchInput.text = "";
    }

    function toggleSubTab() {
        GlobalStates.themesSubTab = (root.activeSubTab === "themes") ? "wallpapers" : "themes";
        root.selectedIndex = 0;
        if (root.activeSubTab === "wallpapers") {
            OmarchyThemeService.refreshWallpapers();
        }
        themeGrid.positionViewAtBeginning();
    }

    function moveSelection(delta, wrap) {
        const count = root.currentItems.length;
        if (count <= 0) {
            root.selectedIndex = 0;
            return;
        }
        let next = root.selectedIndex + delta;
        if (wrap) {
            next = ((next % count) + count) % count;
        } else {
            next = Math.max(0, Math.min(count - 1, next));
        }
        root.selectedIndex = next;
        themeGrid.positionViewAtIndex(next, GridView.Contain);
    }

    function activateSelected() {
        const items = root.currentItems;
        if (!items || items.length === 0) return;
        const idx = Math.max(0, Math.min(items.length - 1, root.selectedIndex));
        const item = items[idx];
        if (!item) return;
        if (root.activeSubTab === "wallpapers") {
            OmarchyThemeService.applyOmarchyWallpaper(item.path);
        } else {
            OmarchyThemeService.applyOmarchyTheme(item.slug);
        }
    }

    onActiveSubTabChanged: {
        selectedIndex = 0;
        if (activeSubTab === "wallpapers" && (OmarchyThemeService.availableWallpapers || []).length === 0) {
            OmarchyThemeService.refreshWallpapers();
        }
        themeGrid.positionViewAtBeginning();
    }

    onSearchQueryChanged: selectedIndex = 0
    onFilterModeChanged: selectedIndex = 0

    Keys.onPressed: (event) => {
        if (!root.visible || !GlobalStates.dashboardOpen || GlobalStates.dashboardTab !== 4) {
            return;
        }
        if (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ControlModifier)) {
            root.toggleSubTab();
            event.accepted = true;
            return;
        }
        if (event.modifiers === Qt.NoModifier) {
            if (event.key === Qt.Key_Slash) {
                root.focusSearch();
                event.accepted = true;
            } else if (event.key === Qt.Key_J) {
                root.moveSelection(1, true);
                event.accepted = true;
            } else if (event.key === Qt.Key_K) {
                root.moveSelection(-1, true);
                event.accepted = true;
            } else if (event.key === Qt.Key_Right) {
                root.moveSelection(1, false);
                event.accepted = true;
            } else if (event.key === Qt.Key_Left) {
                root.moveSelection(-1, false);
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                root.moveSelection(themeGrid.columns, false);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                root.moveSelection(-themeGrid.columns, false);
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                root.activateSelected();
                event.accepted = true;
            }
        }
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

    readonly property var filteredWallpapers: {
        const list = OmarchyThemeService.availableWallpapers || [];
        const q = root.searchQuery.trim().toLowerCase();
        const activeUrl = OmarchyThemeService.currentWallpaperPath;

        let out = [];
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            if (q !== "" && !w.name.toLowerCase().includes(q) && !w.file.toLowerCase().includes(q)) continue;
            out.push(w);
        }

        if (q === "" && activeUrl !== "") {
            out.sort((a, b) => {
                if (a.url === activeUrl) return -1;
                if (b.url === activeUrl) return 1;
                return a.file.localeCompare(b.file);
            });
        }
        return out;
    }

    readonly property var currentItems: root.activeSubTab === "wallpapers" ? root.filteredWallpapers : root.filteredThemes

    // ── Header: M3 Expressive Search Bar + Morphing Filter Chips + Refresh ──
    RowLayout {
        Layout.fillWidth: true
        spacing: 8 * Appearance.effectiveScale

        // Borderless M3 Pill Search Field (tonal shift on focus)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 44 * Appearance.effectiveScale
            radius: searchInput.activeFocus ? Appearance.rounding.large : height / 2
            color: searchInput.activeFocus
                ? Appearance.m3colors.m3surfaceContainerHighest
                : Appearance.m3colors.m3surfaceContainerHigh

            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16 * Appearance.effectiveScale
                anchors.rightMargin: 10 * Appearance.effectiveScale
                spacing: 10 * Appearance.effectiveScale

                MaterialSymbol {
                    text: "search"
                    iconSize: 18 * Appearance.effectiveScale
                    color: searchInput.activeFocus ? Appearance.colors.colPrimary : Appearance.m3colors.m3onSurfaceVariant
                    Behavior on color { ColorAnimation { duration: 150 } }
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

                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ControlModifier)) {
                            root.toggleSubTab();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            root.moveSelection(themeGrid.columns, false);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            root.moveSelection(-themeGrid.columns, false);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Right && searchInput.text.length === 0) {
                            root.moveSelection(1, false);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Left && searchInput.text.length === 0) {
                            root.moveSelection(-1, false);
                            event.accepted = true;
                        }
                    }
                    Keys.onReturnPressed: root.activateSelected()
                    Keys.onEscapePressed: (event) => {
                        if (text.length > 0) {
                            root.clearSearch();
                            event.accepted = true;
                        } else {
                            root.focusPanel();
                            event.accepted = true;
                        }
                    }

                    StyledText {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: root.activeSubTab === "wallpapers"
                            ? I18nService.tr("Search theme wallpapers...")
                            : I18nService.tr("Search Omarchy themes...")
                        color: Appearance.m3colors.m3onSurfaceVariant
                        opacity: 0.72
                        font.pixelSize: Appearance.font.pixelSize.small
                        visible: searchInput.text.length === 0
                    }
                }

                RippleButton {
                    visible: searchInput.text.length > 0
                    implicitWidth: 28 * Appearance.effectiveScale
                    implicitHeight: 28 * Appearance.effectiveScale
                    buttonRadius: width / 2
                    colBackground: Appearance.m3colors.m3surfaceContainer
                    colBackgroundHover: Appearance.colors.colLayer3Hover
                    onClicked: {
                        root.clearSearch();
                        searchInput.forceActiveFocus();
                    }
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "close"
                        iconSize: 16 * Appearance.effectiveScale
                        color: Appearance.m3colors.m3onSurfaceVariant
                    }
                }
            }
        }

        // Themes / Wallpapers Segmented Toggle (Tab to switch)
        Rectangle {
            Layout.preferredHeight: 44 * Appearance.effectiveScale
            implicitWidth: modeToggleRow.implicitWidth + 8 * Appearance.effectiveScale
            radius: height / 2
            color: Appearance.m3colors.m3surfaceContainer

            Row {
                id: modeToggleRow
                anchors.centerIn: parent
                spacing: 4 * Appearance.effectiveScale

                Repeater {
                    model: [
                        { id: "themes", label: I18nService.tr("Themes"), icon: "palette" },
                        { id: "wallpapers", label: I18nService.tr("Wallpapers"), icon: "wallpaper" }
                    ]

                    delegate: RippleButton {
                        required property var modelData
                        readonly property bool selected: root.activeSubTab === modelData.id

                        implicitHeight: 36 * Appearance.effectiveScale
                        implicitWidth: modeRow.implicitWidth + 20 * Appearance.effectiveScale
                        padding: 0
                        buttonRadius: selected ? (12 * Appearance.effectiveScale) : (height / 2)
                        colBackground: selected
                            ? Appearance.colors.colPrimary
                            : "transparent"
                        colBackgroundHover: selected
                            ? Appearance.colors.colPrimary
                            : Appearance.m3colors.m3surfaceContainerHigh
                        colRipple: selected
                            ? Functions.ColorUtils.applyAlpha(Appearance.colors.colOnPrimary, 0.16)
                            : Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onSurface, 0.12)
                        onClicked: {
                            GlobalStates.themesSubTab = modelData.id;
                            root.focusPanel();
                        }

                        Behavior on buttonRadius {
                            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                        }

                        contentItem: Item {
                            Row {
                                id: modeRow
                                anchors.centerIn: parent
                                spacing: 5 * Appearance.effectiveScale

                                MaterialSymbol {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.icon
                                    iconSize: 15 * Appearance.effectiveScale
                                    color: selected
                                        ? Appearance.colors.colOnPrimary
                                        : Appearance.m3colors.m3onSurfaceVariant
                                }

                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.label
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    font.weight: selected ? Font.Bold : Font.Medium
                                    color: selected
                                        ? Appearance.colors.colOnPrimary
                                        : Appearance.m3colors.m3onSurfaceVariant
                                }
                            }
                        }

                        StyledToolTip {
                            text: I18nService.tr("Press Tab to toggle Themes / Wallpapers")
                        }
                    }
                }
            }
        }

        // Expressive Connected Tonal Filter Group (pill -> squircle morph on selection)
        Rectangle {
            visible: root.activeSubTab === "themes"
            Layout.preferredHeight: 44 * Appearance.effectiveScale
            implicitWidth: filterRow.implicitWidth + 8 * Appearance.effectiveScale
            radius: height / 2
            color: Appearance.m3colors.m3surfaceContainer

            Row {
                id: filterRow
                anchors.centerIn: parent
                spacing: 4 * Appearance.effectiveScale

                Repeater {
                    model: [
                        { id: "all", label: I18nService.tr("All"), icon: "apps" },
                        { id: "dark", label: I18nService.tr("Dark"), icon: "dark_mode" },
                        { id: "light", label: I18nService.tr("Light"), icon: "light_mode" },
                        { id: "custom", label: I18nService.tr("Custom"), icon: "tune" }
                    ]

                    delegate: RippleButton {
                        required property var modelData
                        readonly property bool selected: root.filterMode === modelData.id

                        implicitHeight: 36 * Appearance.effectiveScale
                        implicitWidth: chipRow.implicitWidth + 24 * Appearance.effectiveScale
                        padding: 0
                        buttonRadius: selected ? (12 * Appearance.effectiveScale) : (height / 2)
                        colBackground: selected
                            ? Appearance.colors.colPrimaryContainer
                            : "transparent"
                        colBackgroundHover: selected
                            ? Functions.ColorUtils.mix(Appearance.colors.colPrimaryContainer, Appearance.colors.colOnPrimaryContainer, 0.92)
                            : Appearance.m3colors.m3surfaceContainerHigh
                        colRipple: selected
                            ? Functions.ColorUtils.applyAlpha(Appearance.colors.colOnPrimaryContainer, 0.16)
                            : Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onSurface, 0.12)
                        onClicked: root.filterMode = modelData.id

                        Behavior on buttonRadius {
                            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                        }

                        contentItem: Item {
                            Row {
                                id: chipRow
                                anchors.centerIn: parent
                                spacing: 5 * Appearance.effectiveScale

                                MaterialSymbol {
                                    visible: selected
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.icon
                                    iconSize: 15 * Appearance.effectiveScale
                                    color: Appearance.colors.colOnPrimaryContainer
                                }

                                StyledText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.label
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    font.weight: selected ? Font.Bold : Font.Medium
                                    color: selected
                                        ? Appearance.colors.colOnPrimaryContainer
                                        : Appearance.m3colors.m3onSurfaceVariant
                                }
                            }
                        }
                    }
                }
            }
        }

        // Refresh themes list button (borderless tonal circle -> squircle on hover)
        RippleButton {
            id: refreshBtn
            implicitWidth: 44 * Appearance.effectiveScale
            implicitHeight: 44 * Appearance.effectiveScale
            padding: 0
            buttonRadius: refreshBtn.realHovered ? (14 * Appearance.effectiveScale) : (width / 2)
            colBackground: Appearance.m3colors.m3surfaceContainerHigh
            colBackgroundHover: Appearance.m3colors.m3surfaceContainerHighest
            onClicked: {
                if (root.activeSubTab === "wallpapers") {
                    OmarchyThemeService.refreshWallpapers();
                } else {
                    OmarchyThemeService.refreshThemes();
                }
            }

            Behavior on buttonRadius {
                NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
            }

            contentItem: Item {
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: "refresh"
                    iconSize: 19 * Appearance.effectiveScale
                    color: Appearance.m3colors.m3onSurfaceVariant

                    RotationAnimation on rotation {
                        running: root.activeSubTab === "wallpapers"
                            ? OmarchyThemeService.loadingWallpapers
                            : OmarchyThemeService.loadingThemes
                        from: 0
                        to: 360
                        duration: 800
                        loops: Animation.Infinite
                    }
                }
            }

            StyledToolTip {
                text: root.activeSubTab === "wallpapers"
                    ? I18nService.tr("Refresh wallpapers")
                    : I18nService.tr("Refresh themes")
            }
        }
    }

    // ── Theme Cards Grid (Borderless M3 Expressive Tonal Cards) ──
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        GridView {
            id: themeGrid
            anchors.fill: parent
            clip: true
            model: root.currentItems

            readonly property int columns: 3
            cellWidth: Math.floor((width - 4 * Appearance.effectiveScale) / columns)
            cellHeight: Math.round(146 * Appearance.effectiveScale)

            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: StyledScrollBar {}

            delegate: Item {
                id: cardCell
                required property int index
                required property var modelData

                width: themeGrid.cellWidth
                height: themeGrid.cellHeight

                readonly property bool isWallpaperMode: root.activeSubTab === "wallpapers"
                readonly property bool isActive: isWallpaperMode
                    ? (modelData.url === OmarchyThemeService.currentWallpaperPath)
                    : (modelData.slug === OmarchyThemeService.currentThemeName)
                readonly property bool isApplying: isWallpaperMode
                    ? (modelData.path === OmarchyThemeService.applyingWallpaper)
                    : (modelData.slug === OmarchyThemeService.applyingTheme)
                readonly property bool isSelected: cardCell.index === root.selectedIndex
                readonly property bool isHovered: cardMouse.containsMouse

                // Outer expressive tonal container
                Rectangle {
                    id: cardFrame
                    anchors.fill: parent
                    anchors.margins: 5 * Appearance.effectiveScale
                    radius: cardCell.isActive
                        ? (22 * Appearance.effectiveScale)
                        : (cardCell.isHovered || cardCell.isSelected ? (20 * Appearance.effectiveScale) : (18 * Appearance.effectiveScale))
                    color: cardCell.isActive
                        ? Appearance.colors.colPrimaryContainer
                        : (cardCell.isHovered || cardCell.isSelected
                            ? Appearance.m3colors.m3surfaceContainerHighest
                            : Appearance.m3colors.m3surfaceContainerHigh)
                    border.width: cardCell.isSelected ? (2 * Appearance.effectiveScale) : 0
                    border.color: Appearance.colors.colPrimary
                    scale: cardMouse.pressed ? 0.96 : 1.0

                    Behavior on color { ColorAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 6 * Appearance.effectiveScale
                        spacing: 6 * Appearance.effectiveScale

                        // ── Top Media Preview (Rounded, Borderless) ──
                        Item {
                            id: mediaLayer
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            readonly property real innerRadius: Math.max(10, cardFrame.radius - 6 * Appearance.effectiveScale)

                            Item {
                                id: clippedPreview
                                anchors.fill: parent
                                layer.enabled: true
                                layer.effect: OpacityMask {
                                    maskSource: Rectangle {
                                        width: clippedPreview.width
                                        height: clippedPreview.height
                                        radius: mediaLayer.innerRadius
                                    }
                                }

                                // Fallback expressive gradient if theme has no preview image
                                Rectangle {
                                    anchors.fill: parent
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: modelData.bg || Appearance.m3colors.m3surfaceContainer }
                                        GradientStop { position: 1.0; color: Functions.ColorUtils.mix(modelData.accent || Appearance.colors.colPrimary, modelData.bg || Appearance.m3colors.m3surfaceContainer, 0.42) }
                                    }
                                }

                                Image {
                                    id: previewImg
                                    anchors.fill: parent
                                    source: cardCell.isWallpaperMode ? (modelData.url || "") : (modelData.preview || "")
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                    smooth: true
                                    sourceSize: Qt.size(320, 180)
                                    opacity: status === Image.Ready ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 220 } }
                                }

                                // Subtle tonal hover state-layer
                                Rectangle {
                                    anchors.fill: parent
                                    color: Appearance.m3colors.m3onSurface
                                    opacity: cardCell.isHovered ? 0.06 : 0
                                    Behavior on opacity { NumberAnimation { duration: 140 } }
                                }
                            }

                            // Top-left borderless tonal palette pill (Themes mode)
                            Rectangle {
                                visible: !cardCell.isWallpaperMode
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.margins: 6 * Appearance.effectiveScale
                                height: 22 * Appearance.effectiveScale
                                width: swatchRow.implicitWidth + 12 * Appearance.effectiveScale
                                radius: height / 2
                                color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3surfaceContainerLowest, 0.88)

                                Row {
                                    id: swatchRow
                                    anchors.centerIn: parent
                                    spacing: 4 * Appearance.effectiveScale

                                    Repeater {
                                        model: cardCell.isWallpaperMode ? [] : [modelData.bg, modelData.accent, modelData.secondary]
                                        delegate: Rectangle {
                                            required property string modelData
                                            width: 10 * Appearance.effectiveScale
                                            height: 10 * Appearance.effectiveScale
                                            radius: width / 2
                                            color: modelData
                                        }
                                    }
                                }
                            }

                            // Top-right M3 Expressive Cookie7Sided Active / Applying badge
                            Item {
                                visible: cardCell.isActive || cardCell.isApplying
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 5 * Appearance.effectiveScale
                                width: 28 * Appearance.effectiveScale
                                height: 28 * Appearance.effectiveScale

                                MaterialShape {
                                    anchors.fill: parent
                                    shape: MaterialShape.Shape.Cookie7Sided
                                    color: Appearance.colors.colPrimary
                                }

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
                        }

                        // ── Bottom Tonal Title + Mode Row (High Contrast, Zero Scrim Needed) ──
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 6 * Appearance.effectiveScale
                            Layout.rightMargin: 6 * Appearance.effectiveScale
                            Layout.bottomMargin: 2 * Appearance.effectiveScale
                            spacing: 6 * Appearance.effectiveScale

                            StyledText {
                                Layout.fillWidth: true
                                text: modelData.name
                                font.family: Appearance.font.family.title
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.weight: cardCell.isActive ? Font.Bold : Font.DemiBold
                                color: cardCell.isActive
                                    ? Appearance.colors.colOnPrimaryContainer
                                    : Appearance.m3colors.m3onSurface
                                elide: Text.ElideRight
                            }

                            MaterialSymbol {
                                text: cardCell.isWallpaperMode ? "image" : (modelData.isDark ? "dark_mode" : "light_mode")
                                iconSize: 15 * Appearance.effectiveScale
                                color: cardCell.isActive
                                    ? Appearance.colors.colOnPrimaryContainer
                                    : Appearance.m3colors.m3onSurfaceVariant
                                opacity: cardCell.isActive ? 0.9 : 0.78
                            }
                        }
                    }

                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.selectedIndex = cardCell.index;
                            root.focusPanel();
                            if (cardCell.isWallpaperMode) {
                                OmarchyThemeService.applyOmarchyWallpaper(cardCell.modelData.path);
                            } else {
                                OmarchyThemeService.applyOmarchyTheme(cardCell.modelData.slug);
                            }
                        }
                    }
                }
            }
        }

        // Empty state (expressive MaterialShape backdrop)
        ColumnLayout {
            anchors.centerIn: parent
            visible: root.currentItems.length === 0 && !(root.activeSubTab === "wallpapers" ? OmarchyThemeService.loadingWallpapers : OmarchyThemeService.loadingThemes)
            spacing: 10 * Appearance.effectiveScale

            Item {
                Layout.alignment: Qt.AlignHCenter
                width: 56 * Appearance.effectiveScale
                height: 56 * Appearance.effectiveScale

                MaterialShape {
                    anchors.fill: parent
                    shape: MaterialShape.Shape.Cookie7Sided
                    color: Appearance.m3colors.m3surfaceContainerHigh
                }

                MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.activeSubTab === "wallpapers" ? "wallpaper" : "palette"
                    iconSize: 26 * Appearance.effectiveScale
                    color: Appearance.m3colors.m3onSurfaceVariant
                }
            }

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: root.activeSubTab === "wallpapers"
                    ? I18nService.tr("No wallpapers for current theme")
                    : I18nService.tr("No matching themes")
                font.pixelSize: Appearance.font.pixelSize.normal
                font.weight: Font.Medium
                color: Appearance.m3colors.m3onSurfaceVariant
            }
        }
    }
}
