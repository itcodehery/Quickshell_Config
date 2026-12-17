import QtQuick
import ".."
import "../../modules"
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: notesPanel
    required property var root

    screen: root.activePopupScreen
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omarchy-notes-panel"

    property real reveal: root.notesVisible ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: root.notesVisible ? 160 : 120
            easing.type: root.notesVisible ? Easing.OutCubic : Easing.InCubic
        }
    }
    visible: reveal > 0.001
    WlrLayershell.keyboardFocus: root.notesVisible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea {
        anchors.fill: parent
        onClicked: root.notesVisible = false
    }

    Rectangle {
        id: card
        readonly property real anchorX: notesPanel.root.panelAnchorX("notes", notesPanel.width - 420)
        x: Math.max(12, Math.min(notesPanel.width - width - 12, anchorX - width / 2))
        y: notesPanel.root.barPosition === "bottom"
            ? (notesPanel.height - height - notesPanel.root.v2BarHeight - 10)
            : (notesPanel.root.v2BarHeight + 10)
        width: Math.min(760, notesPanel.width - 24)
        height: Math.min(440, notesPanel.height - 64)
        radius: 24
        color: notesPanel.root.barBg
        border.color: notesPanel.root.panelOuterBorderColor
        border.width: notesPanel.root.panelOuterBorderW
        opacity: notesPanel.reveal
        scale: 0.96 + 0.04 * notesPanel.reveal

        MouseArea { anchors.fill: parent } // prevent click-through to backdrop

        NotesDetailSection {
            id: detailSection
            root: notesPanel.root
            panel: notesPanel
            onCloseRequested: notesPanel.root.notesVisible = false
        }

        Keys.onEscapePressed: notesPanel.root.notesVisible = false
    }
}
