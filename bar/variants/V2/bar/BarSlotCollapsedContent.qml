import QtQuick
import ".."
import QtQuick.Shapes
import "../modules"
import "../motion"

Item {
    id: collapsedRoot
    required property var barSlot
    required property var island
    anchors.fill: parent

    property alias leftRowItem: leftRowItem
    property alias centerRowItem: centerRowItem
    property alias rightRowItem: rightRowItem
    property alias islandTimerItem: islandTimerItem

    // Left region: Launcher, Workspace Indicator, Status/Tray, Notifications
    BarSlotRow {
        id: leftRowItem
        barSlot: collapsedRoot.barSlot
        island: collapsedRoot.island
        height: 24
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        rmodel: collapsedRoot.barSlot.leftModel
        baseCount: collapsedRoot.barSlot.leftBaseSlotCount
        maxExtraCount: collapsedRoot.barSlot.leftExtraSlotLimit
        visible: opacity > 0.001
        opacity: collapsedRoot.island.islandCollapsedOpacity * (1.0 - collapsedRoot.island.overlayProgress)
        Component.onCompleted: collapsedRoot.barSlot.row1PriorityItem = leftRowItem
    }

    // Center region: Clock & Date (plus Weather & active status indicators)
    BarSlotRow {
        id: centerRowItem
        barSlot: collapsedRoot.barSlot
        island: collapsedRoot.island
        height: 24
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        rmodel: collapsedRoot.barSlot.centerModel
        baseCount: collapsedRoot.barSlot.centerBaseSlotCount
        maxExtraCount: collapsedRoot.barSlot.centerExtraSlotLimit
        visible: opacity > 0.001
        opacity: collapsedRoot.island.islandCollapsedOpacity * (1.0 - collapsedRoot.island.overlayProgress)
    }

    // Right region: Active Timer + Media/Secondary Widgets + Battery ALWAYS on top right
    Row {
        id: rightContainer
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        height: 24
        spacing: collapsedRoot.barSlot.root.v2WidgetSpacing
        visible: opacity > 0.001
        opacity: collapsedRoot.island.islandCollapsedOpacity * (1.0 - collapsedRoot.island.overlayProgress)

        Rectangle {
            id: islandTimerItem
            anchors.verticalCenter: parent.verticalCenter

            readonly property bool active: collapsedRoot.barSlot.root.timerActive
            readonly property real targetWidth: active ? (timerRow.implicitWidth + 12) : 0
            width: targetWidth
            Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

            height: 24
            radius: height / 2
            color: "transparent"
            border.width: 0
            clip: true
            opacity: active ? 1.0 : 0.0
            visible: opacity > 0.001

            Row {
                id: timerRow
                anchors.centerIn: parent
                spacing: 5

                Item {
                    width: 14
                    height: 14
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.color: Qt.rgba(collapsedRoot.barSlot.root.ink.r, collapsedRoot.barSlot.root.ink.g, collapsedRoot.barSlot.root.ink.b, 0.22)
                        border.width: 1.5
                    }

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: collapsedRoot.barSlot.root.timerPaused
                                ? Qt.rgba(collapsedRoot.barSlot.root.ink.r, collapsedRoot.barSlot.root.ink.g, collapsedRoot.barSlot.root.ink.b, 0.45)
                                : collapsedRoot.barSlot.accent
                            strokeWidth: 1.5
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap

                            PathAngleArc {
                                centerX: 7
                                centerY: 7
                                radiusX: 5.75
                                radiusY: 5.75
                                startAngle: -90
                                sweepAngle: {
                                    if (collapsedRoot.barSlot.root.timerMode === "stopwatch") {
                                        return ((collapsedRoot.barSlot.root.timerRemaining % 60) / 60.0) * 360
                                    }
                                    var init = Math.max(1, collapsedRoot.barSlot.root.timerInitial)
                                    var rem = Math.max(0, collapsedRoot.barSlot.root.timerRemaining)
                                    return (1.0 - (rem / init)) * 360
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        var sec = collapsedRoot.barSlot.root.timerRemaining
                        var h = Math.floor(sec / 3600)
                        var m = Math.floor((sec % 3600) / 60)
                        var s = sec % 60
                        function pad(n) { return n < 10 ? "0" + n : String(n) }
                        return h > 0 ? (h + ":" + pad(m) + ":" + pad(s)) : (pad(m) + ":" + pad(s))
                    }
                    font.family: "Plus Jakarta Sans"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: collapsedRoot.barSlot.root.timerPaused
                        ? Qt.rgba(collapsedRoot.barSlot.root.ink.r, collapsedRoot.barSlot.root.ink.g, collapsedRoot.barSlot.root.ink.b, 0.6)
                        : collapsedRoot.barSlot.accent
                }
            }

            TooltipMixin {
                id: timerTip
                root: collapsedRoot.barSlot.root
                owner: islandTimerItem
                text: collapsedRoot.barSlot.root.timerLabel + " · " + (collapsedRoot.barSlot.root.timerPaused ? "Paused" : "Running") + "\nLeft-click: Pause/Resume · Right-click: Reset"
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: timerTip.show()
                onExited: timerTip.hide()
                onClicked: function(mouse) {
                    if (mouse.button === Qt.RightButton) {
                        collapsedRoot.barSlot.root.resetTimer()
                    } else {
                        collapsedRoot.barSlot.root.toggleTimer()
                    }
                }
            }
        }

        BarSlotRow {
            id: rightRowItem
            barSlot: collapsedRoot.barSlot
            island: collapsedRoot.island
            height: 24
            anchors.verticalCenter: parent.verticalCenter
            rmodel: collapsedRoot.barSlot.rightModel
            baseCount: collapsedRoot.barSlot.rightBaseSlotCount
            maxExtraCount: collapsedRoot.barSlot.rightExtraSlotLimit
            Component.onCompleted: collapsedRoot.barSlot.row2SecondaryItem = rightRowItem
        }
    }
}
