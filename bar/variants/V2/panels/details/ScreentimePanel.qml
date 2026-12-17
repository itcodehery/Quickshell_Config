import QtQuick
import ".."
import "../../modules"
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: stPanel
    required property var root

    screen: root.activePopupScreen
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omarchy-screentime-panel"

    property real reveal: root.screentimeVisible ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: root.screentimeVisible ? 160 : 120
            easing.type: root.screentimeVisible ? Easing.OutCubic : Easing.InCubic
        }
    }
    visible: reveal > 0.001
    WlrLayershell.keyboardFocus: root.screentimeVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea {
        anchors.fill: parent
        onClicked: root.screentimeVisible = false
    }

    Rectangle {
        id: card
        readonly property real anchorX: stPanel.root.panelAnchorX("screentime", stPanel.width - 420)
        x: Math.max(12, Math.min(stPanel.width - width - 12, anchorX - width / 2))
        y: stPanel.root.barPosition === "bottom"
            ? (stPanel.height - height - stPanel.root.v2BarHeight - 10)
            : (stPanel.root.v2BarHeight + 10)
        width: Math.min(780, stPanel.width - 24)
        height: Math.min(440, stPanel.height - 64)
        radius: 24
        color: stPanel.root.barBg
        border.color: stPanel.root.panelOuterBorderColor
        border.width: stPanel.root.panelOuterBorderW
        opacity: stPanel.reveal
        scale: 0.96 + 0.04 * stPanel.reveal

        MouseArea { anchors.fill: parent } // prevent click-through to backdrop

        ScreentimeDetailSection {
            id: detailSection
            root: stPanel.root
            panel: stPanel
            onCloseRequested: stPanel.root.screentimeVisible = false
        }

        Keys.onEscapePressed: stPanel.root.screentimeVisible = false
    }
}
