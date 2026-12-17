import "../../core"
import "../../core/functions" as Functions
import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

/**
 * SessionPanel - Android 17 style right-edge Power Menu overlay.
 */
Variants {
    id: root
    model: Quickshell.screens

    delegate: PanelWindow {
        id: sessionWindow
        required property var modelData
        screen: modelData

        readonly property bool isActive: GlobalStates.activeScreen === modelData
        readonly property bool isOpen: GlobalStates.sessionOpen && isActive

        visible: isOpen || closeTimer.running

        WlrLayershell.layer: (isOpen || closeTimer.running) ? WlrLayer.Overlay : WlrLayer.Background
        WlrLayershell.namespace: "nandoroid:session"
        WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        color: "transparent"

        Timer {
            id: closeTimer
            interval: 260
            repeat: false
        }

        onIsOpenChanged: {
            if (isOpen) {
                closeTimer.stop();
                sessionContent.resetFocus();
            } else {
                closeTimer.restart();
            }
        }

        // ── Tonal Scrim (Backdrop) ──
        Rectangle {
            id: backdrop
            anchors.fill: parent
            color: Functions.ColorUtils.applyAlpha(Appearance.colors.colLayer0, 0.35)
            opacity: sessionWindow.isOpen ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: sessionWindow.isOpen ? 220 : 180
                    easing.type: Easing.OutCubic
                }
            }

            MouseArea {
                anchors.fill: parent
                onClicked: GlobalStates.sessionOpen = false
            }
        }

        // ── Android 17 Right-Edge Power Menu ──
        SessionContent {
            id: sessionContent
            isOpen: sessionWindow.isOpen
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 18 * Appearance.effectiveScale
        }
    }
}
