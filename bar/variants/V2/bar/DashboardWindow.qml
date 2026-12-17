import QtQuick
import ".."
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: dashWin

    required property var root
    required property var mprisPanel

    readonly property string screenName: dashWin.screen ? dashWin.screen.name : ""
    readonly property color accent: dashWin.root.seal

    readonly property bool isTargetScreen: !dashWin.root.activePopupScreenName
        || dashWin.root.isActivePopupScreenName(dashWin.screenName)
    readonly property bool isDashboardActive: dashWin.root.dashboardExpanded && isTargetScreen
    property bool isDashboardClosing: false
    property bool dashboardEverActivated: false

    readonly property bool isPickerDetail: dashWin.root.dashboardDetail === "theme"
        || dashWin.root.dashboardDetail === "wallpaper"
    readonly property bool isSubPageOpen: dashWin.root.dashboardDetail !== ""
        && dashWin.root.dashboardDetail !== "workspaces"
    readonly property bool isHomescreenMediaShown: isDashboardActive && !isSubPageOpen
        && Boolean(expandedDashboardContainer
            && (expandedDashboardContainer.isMediaShown || expandedDashboardContainer.isPomodoroShown))
    readonly property bool isHomescreenMediaExpanded: isHomescreenMediaShown
        && Boolean(expandedDashboardContainer
            && (expandedDashboardContainer.isMediaExpanded || expandedDashboardContainer.isPomodoroExpanded))
    readonly property real dashboardCardBaseHeight: 376
    readonly property real dashboardMediaExtraHeight: isHomescreenMediaShown
        ? (isHomescreenMediaExpanded ? 140 : 88) : 0
    readonly property real dashboardExpandedWidth: Math.min(
        dashWin.isSubPageOpen
            ? ((dashWin.isPickerDetail ? 900 : 840) + 76)
            : 900,
        dashWin.width - 40
    )
    readonly property real dashboardExpandedHeight: Math.min(
        dashWin.height - 48,
        (dashWin.isPickerDetail || dashWin.isSubPageOpen)
            ? 440
            : (dashboardCardBaseHeight + dashboardMediaExtraHeight)
    )

    visible: isDashboardActive || isDashboardClosing
    color: "transparent"
    anchors { left: true; right: true; top: true; bottom: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-dashboard"
    WlrLayershell.keyboardFocus: isDashboardActive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // Dim backdrop; click outside to dismiss
    Rectangle {
        anchors.fill: parent
        color: dashWin.root.isLightMode
            ? Qt.rgba(dashWin.root.paper.r, dashWin.root.paper.g, dashWin.root.paper.b, 0.50)
            : Qt.rgba(dashWin.root.paper.r * 0.4, dashWin.root.paper.g * 0.4, dashWin.root.paper.b * 0.4, 0.72)
        opacity: dashWin.isDashboardActive ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        MouseArea {
            anchors.fill: parent
            enabled: dashWin.isDashboardActive
            onClicked: dashWin.root.dashboardExpanded = false
        }
    }

    // Standalone dashboard card surface (full height so media player card below is not clipped)
    Item {
        id: dashboardSurface
        anchors.horizontalCenter: parent.horizontalCenter
        y: dashWin.root.barPosition === "bottom"
            ? Math.max(24, parent.height - height - (dashWin.root.v2BarHeight + 16))
            : (dashWin.root.v2BarHeight + 12)
        width: dashWin.dashboardExpandedWidth
        height: dashWin.dashboardExpandedHeight

        opacity: dashWin.isDashboardActive ? 1.0 : 0.0
        scale: dashWin.isDashboardActive ? 1.0 : 0.96
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

        // Main dashboard card background (capped at dashboardCardBaseHeight when media card is shown below)
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: dashWin.isHomescreenMediaShown
                ? Math.min(parent.height, dashWin.dashboardCardBaseHeight)
                : parent.height
            radius: 28
            color: dashWin.isSubPageOpen ? dashWin.root.sidebarBg : dashWin.root.barBg
            border.width: 0
        }

        BarSlotDashboard {
            id: expandedDashboardContainer
            barSlot: dashWin
            anchors.fill: parent
        }
    }
}
