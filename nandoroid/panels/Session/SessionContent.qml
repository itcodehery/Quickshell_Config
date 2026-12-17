import "../../core"
import "../../core/functions" as Functions
import "../../services"
import "../../widgets"
import QtQuick
import QtQuick.Layouts

/**
 * SessionContent - Android 17 Material 3 Expressive right-edge Power Menu.
 * Features paired hero Power Off / Restart tiles above tactile Lock / Sleep / Log out pills,
 * with expressive corner morphing and full keyboard navigation.
 */
Item {
    id: root
    focus: true

    property bool isOpen: GlobalStates.sessionOpen
    property int selectedIndex: -1

    readonly property real s: Appearance.effectiveScale
    readonly property var actions: [
        {
            id: "poweroff",
            icon: "power_settings_new",
            label: I18nService.tr("Power off"),
            hero: true,
            destructive: true,
            exec: () => { GlobalStates.sessionOpen = false; Session.poweroff(); }
        },
        {
            id: "reboot",
            icon: "restart_alt",
            label: I18nService.tr("Restart"),
            hero: true,
            destructive: false,
            exec: () => { GlobalStates.sessionOpen = false; Session.reboot(); }
        },
        {
            id: "lock",
            icon: "lock",
            label: I18nService.tr("Lock"),
            hero: false,
            destructive: false,
            exec: () => { Session.lock(); GlobalStates.sessionOpen = false; }
        },
        {
            id: "suspend",
            icon: "bedtime",
            label: I18nService.tr("Sleep"),
            hero: false,
            destructive: false,
            exec: () => { GlobalStates.sessionOpen = false; Session.suspend(); }
        },
        {
            id: "logout",
            icon: "logout",
            label: I18nService.tr("Log out"),
            hero: false,
            destructive: false,
            exec: () => { GlobalStates.sessionOpen = false; Session.logout(); }
        }
    ]

    implicitWidth: 236 * s
    implicitHeight: menuCol.implicitHeight + 28 * s

    function resetFocus() {
        selectedIndex = -1;
        root.forceActiveFocus();
    }

    onIsOpenChanged: {
        if (isOpen) resetFocus();
    }

    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_Escape) {
            GlobalStates.sessionOpen = false;
            event.accepted = true;
            return;
        }
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
            selectedIndex = (selectedIndex + 1) % actions.length;
            event.accepted = true;
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
            selectedIndex = selectedIndex <= 0 ? (actions.length - 1) : (selectedIndex - 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
            if (selectedIndex === 0) selectedIndex = 1;
            else if (selectedIndex < 0) selectedIndex = 1;
            event.accepted = true;
        } else if (event.key === Qt.Key_Left) {
            if (selectedIndex === 1) selectedIndex = 0;
            else if (selectedIndex < 0) selectedIndex = 0;
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            const idx = selectedIndex >= 0 ? selectedIndex : 0;
            actions[idx].exec();
            event.accepted = true;
        } else if (event.key === Qt.Key_L) {
            actions[2].exec();
            event.accepted = true;
        } else if (event.key === Qt.Key_S) {
            actions[3].exec();
            event.accepted = true;
        } else if (event.key === Qt.Key_R) {
            actions[1].exec();
            event.accepted = true;
        } else if (event.key === Qt.Key_P) {
            actions[0].exec();
            event.accepted = true;
        }
    }

    // Slide-in from right edge + scale + fade
    opacity: root.isOpen ? 1 : 0
    scale: root.isOpen ? 1.0 : 0.94
    transform: Translate {
        x: root.isOpen ? 0 : 44 * root.s
        Behavior on x {
            NumberAnimation {
                duration: root.isOpen ? 320 : 200
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.isOpen
                    ? Appearance.animationCurves.expressiveDefaultSpatial
                    : Appearance.animationCurves.emphasizedAccel
            }
        }
    }

    Behavior on opacity {
        NumberAnimation { duration: root.isOpen ? 220 : 160; easing.type: Easing.OutCubic }
    }
    Behavior on scale {
        NumberAnimation {
            duration: root.isOpen ? 300 : 180
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.isOpen
                ? Appearance.animationCurves.expressiveDefaultSpatial
                : Appearance.animationCurves.emphasizedAccel
        }
    }

    StyledRectangularShadow {
        target: sheetBg
        radius: sheetBg.radius
    }

    Rectangle {
        id: sheetBg
        anchors.fill: parent
        radius: 32 * root.s
        color: Appearance.m3colors.m3surfaceContainerHigh
        border.width: 1
        border.color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3outlineVariant, 0.55)

        // Trap clicks so tapping inside sheet doesn't dismiss backdrop
        MouseArea {
            anchors.fill: parent
            onPressed: (mouse) => mouse.accepted = true
        }

        ColumnLayout {
            id: menuCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 14 * root.s
            spacing: 10 * root.s

            // ── Top Hero Pair: Power off + Restart ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 8 * root.s

                Repeater {
                    model: [0, 1]

                    delegate: RippleButton {
                        id: heroBtn
                        required property int modelData
                        readonly property var act: root.actions[modelData]
                        readonly property bool isSelected: root.selectedIndex === modelData
                        readonly property bool isHighlighted: isSelected || hovered

                        Layout.fillWidth: true
                        Layout.preferredHeight: 96 * root.s
                        buttonRadius: isHighlighted ? (16 * root.s) : (24 * root.s)

                        colBackground: act.destructive
                            ? (isSelected ? Appearance.m3colors.m3error : Appearance.m3colors.m3errorContainer)
                            : (isSelected ? Appearance.m3colors.m3primary : Appearance.m3colors.m3primaryContainer)
                        colBackgroundHover: act.destructive
                            ? Appearance.m3colors.m3error
                            : Appearance.m3colors.m3primary

                        onHoveredChanged: if (hovered) root.selectedIndex = modelData
                        onClicked: act.exec()

                        contentItem: ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 8 * root.s

                            MaterialSymbol {
                                Layout.alignment: Qt.AlignHCenter
                                text: heroBtn.act.icon
                                iconSize: 28 * root.s
                                fill: 1
                                color: heroBtn.act.destructive
                                    ? (heroBtn.isHighlighted ? Appearance.m3colors.m3onError : Appearance.m3colors.m3onErrorContainer)
                                    : (heroBtn.isHighlighted ? Appearance.m3colors.m3onPrimary : Appearance.m3colors.m3onPrimaryContainer)
                            }

                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: heroBtn.act.label
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.weight: Font.DemiBold
                                color: heroBtn.act.destructive
                                    ? (heroBtn.isHighlighted ? Appearance.m3colors.m3onError : Appearance.m3colors.m3onErrorContainer)
                                    : (heroBtn.isHighlighted ? Appearance.m3colors.m3onPrimary : Appearance.m3colors.m3onPrimaryContainer)
                            }
                        }
                    }
                }
            }

            // ── Secondary Expressive Pill Stack: Lock / Sleep / Log out ──
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6 * root.s

                Repeater {
                    model: [2, 3, 4]

                    delegate: RippleButton {
                        id: rowBtn
                        required property int modelData
                        readonly property var act: root.actions[modelData]
                        readonly property bool isSelected: root.selectedIndex === modelData
                        readonly property bool isHighlighted: isSelected || hovered

                        Layout.fillWidth: true
                        Layout.preferredHeight: 54 * root.s
                        buttonRadius: isHighlighted ? (14 * root.s) : (27 * root.s)

                        colBackground: isSelected
                            ? Appearance.m3colors.m3secondaryContainer
                            : Appearance.m3colors.m3surfaceContainerHighest
                        colBackgroundHover: Appearance.m3colors.m3secondaryContainer

                        onHoveredChanged: if (hovered) root.selectedIndex = modelData
                        onClicked: act.exec()

                        contentItem: RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16 * root.s
                            anchors.rightMargin: 16 * root.s
                            spacing: 12 * root.s

                            Rectangle {
                                width: 32 * root.s
                                height: 32 * root.s
                                radius: rowBtn.isHighlighted ? (10 * root.s) : (16 * root.s)
                                color: rowBtn.isHighlighted
                                    ? Appearance.m3colors.m3primary
                                    : Appearance.m3colors.m3surfaceContainerHigh

                                Behavior on radius { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                                Behavior on color { ColorAnimation { duration: 160 } }

                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    text: rowBtn.act.icon
                                    iconSize: 18 * root.s
                                    fill: 1
                                    color: rowBtn.isHighlighted
                                        ? Appearance.m3colors.m3onPrimary
                                        : Appearance.m3colors.m3onSurface
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: rowBtn.act.label
                                font.pixelSize: Appearance.font.pixelSize.small
                                font.weight: Font.Medium
                                color: rowBtn.isHighlighted
                                    ? Appearance.m3colors.m3onSecondaryContainer
                                    : Appearance.m3colors.m3onSurface
                            }
                        }
                    }
                }
            }
        }
    }
}
