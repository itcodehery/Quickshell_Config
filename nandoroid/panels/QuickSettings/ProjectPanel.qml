import "../../core"
import "../../core/functions" as Functions
import "../../services"
import "../../widgets"
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

/**
 * ProjectPanel - Android 16 style details panel for Windows-like display projection
 * (PC screen only, Duplicate / Mirror, Extend, Second screen only).
 */
Item {
    id: root

    anchors.fill: parent

    property bool isActive: true
    property bool navEngaged: false
    property bool inheritedNav: false
    property int navIndex: 0

    property string currentMode: ProjectService.mode
    signal selectMode(string modeId)
    signal openDisplaySettings()
    signal dismiss()

    readonly property var modes: [
        {
            id: "pc",
            name: I18nService.tr("PC screen only"),
            icon: "laptop_chromebook",
            description: I18nService.tr("Show desktop only on your primary screen."),
            requiresExternal: false
        },
        {
            id: "mirror",
            name: I18nService.tr("Duplicate"),
            icon: "filter_none",
            description: I18nService.tr("Mirror the same content across displays."),
            requiresExternal: false
        },
        {
            id: "extend",
            name: I18nService.tr("Extend"),
            icon: "splitscreen",
            description: I18nService.tr("Expand your workspace across all displays."),
            requiresExternal: false
        },
        {
            id: "second",
            name: I18nService.tr("Second screen only"),
            icon: "connected_tv",
            description: ProjectService.hasExternal
                ? I18nService.tr("Show desktop only on the external display.")
                : I18nService.tr("Connect an external display to use this mode."),
            requiresExternal: true
        }
    ]

    Component.onCompleted: {
        ProjectService.refresh();
        root.navEngaged = root.inheritedNav;
        for (var i = 0; i < root.modes.length; i++) {
            if (root.modes[i].id === root.currentMode) {
                root.navIndex = i;
                break;
            }
        }
        root.forceActiveFocus();
        Qt.callLater(() => root.syncNavRing());
    }

    function syncNavRing() {
        if (!root.navEngaged) {
            navRing.visible = false;
            return;
        }

        let targetItem = null;
        if (root.navIndex < modeRepeater.count) {
            targetItem = modeRepeater.itemAt(root.navIndex);
        } else if (root.navIndex === modeRepeater.count) {
            targetItem = displaySettingsBtn;
        } else {
            targetItem = doneBtn;
        }

        if (targetItem) {
            let p = targetItem.mapToItem(dialogBg, 0, 0);
            let newX = p.x - 4 * Appearance.effectiveScale;
            let newY = p.y - 4 * Appearance.effectiveScale;
            let newW = targetItem.width + 8 * Appearance.effectiveScale;
            let newH = targetItem.height + 8 * Appearance.effectiveScale;
            let newR = targetItem.buttonRadius ? targetItem.buttonRadius + 4 * Appearance.effectiveScale : 12 * Appearance.effectiveScale;

            if (!navRing.visible) {
                navRing.enableAnimation = false;
                navRing.x = newX;
                navRing.y = newY;
                navRing.width = newW;
                navRing.height = newH;
                navRing.radius = newR;
                Qt.callLater(() => { navRing.enableAnimation = true; });
            } else {
                navRing.enableAnimation = true;
                navRing.x = newX;
                navRing.y = newY;
                navRing.width = newW;
                navRing.height = newH;
                navRing.radius = newR;
            }

            navRing.visible = root.activeFocus && root.navEngaged;
        }
    }

    onActiveFocusChanged: {
        if (root.activeFocus) Qt.callLater(() => root.syncNavRing());
        else navRing.visible = false;
    }

    focus: true
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape) { root.dismiss(); event.accepted = true; return; }

        let totalItems = modeRepeater.count + 2; // +Display Settings +Done
        root.navEngaged = true;

        if (event.key === Qt.Key_Up) {
            if (root.navIndex > 0) { root.navIndex--; root.syncNavRing(); }
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            if (root.navIndex < totalItems - 1) { root.navIndex++; root.syncNavRing(); }
            event.accepted = true;
        } else if (event.key === Qt.Key_Left && root.navIndex === modeRepeater.count + 1) {
            root.navIndex = modeRepeater.count;
            root.syncNavRing();
            event.accepted = true;
        } else if (event.key === Qt.Key_Right && root.navIndex === modeRepeater.count) {
            root.navIndex = modeRepeater.count + 1;
            root.syncNavRing();
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Space) {
            let targetItem = null;
            if (root.navIndex < modeRepeater.count) {
                targetItem = modeRepeater.itemAt(root.navIndex);
            } else if (root.navIndex === modeRepeater.count) {
                targetItem = displaySettingsBtn;
            } else {
                targetItem = doneBtn;
            }

            if (targetItem && targetItem.enabled) {
                if (targetItem.toggleAction) targetItem.toggleAction();
                else if (targetItem.clicked) targetItem.clicked();
            }
            event.accepted = true;
        }
    }

    // --- Scrim (Click outside to close) ---
    Rectangle {
        anchors.fill: parent
        color: Functions.ColorUtils.applyAlpha(Appearance.colors.colLayer0, 0.6)
        radius: Appearance.rounding.panel
        opacity: root.isActive ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
        MouseArea {
            anchors.fill: parent
            onWheel: (wheel) => wheel.accepted = true
            hoverEnabled: true
            onClicked: root.dismiss()
        }
    }

    // --- Dialog Container ---
    Rectangle {
        id: dialogBg
        width: Math.min(parent.width - 24 * Appearance.effectiveScale, 380 * Appearance.effectiveScale)
        height: Math.min(parent.height - 48 * Appearance.effectiveScale, contentCol.implicitHeight + 48 * Appearance.effectiveScale)
        anchors.centerIn: parent
        radius: 28 * Appearance.effectiveScale
        color: Appearance.m3colors.m3surfaceContainerHigh
        clip: true

        opacity: root.isActive ? 1 : 0
        scale: root.isActive ? 1 : 0.95
        Behavior on opacity { NumberAnimation { duration: 200 } }
        Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        StyledRectangularShadow { target: dialogBg; z: -1 }

        // Trap clicks inside dialog
        MouseArea {
            anchors.fill: parent
            onWheel: (wheel) => wheel.accepted = true
            hoverEnabled: true
        }

        // --- Keyboard Focus Ring ---
        Rectangle {
            id: navRing
            property bool enableAnimation: false
            visible: false
            z: 999
            color: "transparent"
            border.width: Math.max(1, 2 * Appearance.effectiveScale)
            border.color: Appearance.m3colors.m3primary
            opacity: 0.9
            radius: 12 * Appearance.effectiveScale

            Behavior on x { enabled: navRing.enableAnimation; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on y { enabled: navRing.enableAnimation; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on width { enabled: navRing.enableAnimation; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on height { enabled: navRing.enableAnimation; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Behavior on radius { enabled: navRing.enableAnimation; NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }

        ColumnLayout {
            id: contentCol
            anchors.fill: parent
            anchors.margins: 24 * Appearance.effectiveScale
            spacing: 14 * Appearance.effectiveScale

            // Header
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: I18nService.tr("Project")
                    font.pixelSize: Appearance.font.pixelSize.huge
                    font.family: Appearance.font.family.title
                    font.weight: Font.Normal
                    color: Appearance.colors.colOnLayer1
                }

                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.fillWidth: true
                    Layout.topMargin: 4 * Appearance.effectiveScale
                    horizontalAlignment: Text.AlignHCenter
                    text: ProjectService.displaySummary
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: Appearance.colors.colSubtext
                }
            }

            // Projection Modes List
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.topMargin: 8 * Appearance.effectiveScale
                Layout.preferredHeight: Math.min(modeList.implicitHeight, 320 * Appearance.effectiveScale)
                clip: true
                contentWidth: width
                contentHeight: modeList.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: modeList
                    width: parent.width
                    spacing: 4 * Appearance.effectiveScale

                    Repeater {
                        id: modeRepeater
                        model: root.modes

                        delegate: RippleButton {
                            id: modeItem
                            required property var modelData
                            width: modeList.width
                            implicitHeight: 64 * Appearance.effectiveScale
                            buttonRadius: 28 * Appearance.effectiveScale

                            readonly property bool isDisabled: modelData.requiresExternal && !ProjectService.hasExternal
                            readonly property bool isSelected: root.currentMode === modelData.id

                            enabled: !isDisabled && !ProjectService.busy
                            opacity: isDisabled ? 0.45 : 1.0

                            colBackground: isSelected ? Appearance.colors.colPrimaryContainer : "transparent"
                            colBackgroundHover: isSelected ? Qt.darker(Appearance.colors.colPrimaryContainer, 1.1) : Appearance.colors.colLayer0Hover

                            onYChanged: if (root.navEngaged) Qt.callLater(() => root.syncNavRing())

                            function toggleAction() {
                                if (!modeItem.enabled) return;
                                root.selectMode(modelData.id);
                            }

                            onClicked: toggleAction()

                            contentItem: RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 20 * Appearance.effectiveScale
                                anchors.rightMargin: 20 * Appearance.effectiveScale
                                spacing: 14 * Appearance.effectiveScale

                                MaterialSymbol {
                                    text: modelData.icon
                                    iconSize: 24 * Appearance.effectiveScale
                                    fill: modeItem.isSelected ? 1 : 0
                                    color: modeItem.isSelected ? Appearance.m3colors.m3onPrimaryContainer : Appearance.colors.colOnLayer1
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2 * Appearance.effectiveScale

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: modelData.name
                                        font.pixelSize: Appearance.font.pixelSize.normal
                                        font.weight: modeItem.isSelected ? Font.DemiBold : Font.Normal
                                        color: modeItem.isSelected ? Appearance.m3colors.m3onPrimaryContainer : Appearance.colors.colOnLayer1
                                        elide: Text.ElideRight
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: modelData.description
                                        font.pixelSize: Appearance.font.pixelSize.smaller
                                        color: modeItem.isSelected ? Appearance.m3colors.m3onPrimaryContainer : Appearance.colors.colSubtext
                                        opacity: modeItem.isSelected ? 0.9 : 0.8
                                        wrapMode: Text.WordWrap
                                        maximumLineCount: 2
                                        elide: Text.ElideRight
                                    }
                                }

                                MaterialSymbol {
                                    visible: modeItem.isSelected
                                    text: "check_circle"
                                    iconSize: 20 * Appearance.effectiveScale
                                    fill: 1
                                    color: Appearance.m3colors.m3onPrimaryContainer
                                }
                            }
                        }
                    }
                }
            }

            // Footer Actions (Display Settings + Done)
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 8 * Appearance.effectiveScale
                spacing: 8 * Appearance.effectiveScale

                RippleButton {
                    id: displaySettingsBtn
                    implicitHeight: 40 * Appearance.effectiveScale
                    leftPadding: 16 * Appearance.effectiveScale
                    rightPadding: 16 * Appearance.effectiveScale
                    buttonRadius: 20 * Appearance.effectiveScale
                    colBackground: Appearance.m3colors.m3surfaceContainerHighest
                    colBackgroundHover: Appearance.colors.colLayer3Hover
                    onYChanged: if (root.navEngaged) Qt.callLater(() => root.syncNavRing())
                    onClicked: root.openDisplaySettings()

                    contentItem: RowLayout {
                        spacing: 6 * Appearance.effectiveScale
                        MaterialSymbol {
                            text: "monitor"
                            iconSize: 18 * Appearance.effectiveScale
                            color: Appearance.colors.colOnLayer1
                        }
                        StyledText {
                            text: I18nService.tr("Displays")
                            font.weight: Font.Medium
                            font.pixelSize: Appearance.font.pixelSize.small
                            color: Appearance.colors.colOnLayer1
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                RippleButton {
                    id: doneBtn
                    implicitHeight: 40 * Appearance.effectiveScale
                    leftPadding: 24 * Appearance.effectiveScale
                    rightPadding: 24 * Appearance.effectiveScale
                    buttonRadius: 20 * Appearance.effectiveScale
                    buttonText: I18nService.tr("Done")
                    colBackground: Appearance.colors.colPrimary
                    colBackgroundHover: Qt.darker(Appearance.colors.colPrimary, 1.1)
                    colText: Appearance.colors.colOnPrimary
                    font.weight: Font.DemiBold
                    font.pixelSize: Appearance.font.pixelSize.small

                    onYChanged: if (root.navEngaged) Qt.callLater(() => root.syncNavRing())

                    onClicked: root.dismiss()
                }
            }
        }
    }
}
