import "../../core"
import "../../core/functions" as Functions
import "../../services"
import "../../widgets"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

/**
 * Dashboard Tab 1: Schedule - "Today" timeline (Google Calendar style) with a floating "+" action.
 * State and actions live on the controller (`ctrl` = DashSchedule).
 */
Item {
    id: rootView
    property var ctrl: null
    anchors.fill: parent
    visible: ctrl._view === "timeline"

    // Normal event chip tone: a light tint of the Schedule accent over the
    // neutral layer, so events stay distinct from the hour islands below.
    readonly property color eventContainer: Functions.ColorUtils.mix(Appearance.colors.colSecondary, Appearance.colors.colLayer3, 0.14)

    function scrollToDayStart() {
        if (ctrl.dayOffset !== 0) {
            timelineFlickable.contentY = 0;
            return;
        }
        const target = ctrl.nowFrac * ctrl.timelineContentHeight;
        const maxScroll = Math.max(0, ctrl.timelineContentHeight - timelineFlickable.height);
        timelineFlickable.contentY = Math.max(0, Math.min(maxScroll, target - timelineFlickable.height / 2));
    }

    // ── Header island: day label + ‹ › (tinted with the Schedule accent) ──
    Rectangle {
        id: headerIsland

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        implicitHeight: 56 * Appearance.effectiveScale
        height: 56 * Appearance.effectiveScale
        color: Appearance.colors.colSecondaryContainer
        radius: Appearance.rounding.large

        // ── Day navigation header ──
        RowLayout {
            anchors.fill: parent
            anchors.margins: 12 * Appearance.effectiveScale
            spacing: 8 * Appearance.effectiveScale

            // Interactive day label — click returns to today
            Item {
                id: labelSlot

                implicitWidth: labelText.width + 18 * Appearance.effectiveScale
                implicitHeight: 32 * Appearance.effectiveScale

                Rectangle {
                    id: labelPill

                    anchors.fill: parent
                    radius: 16 * Appearance.effectiveScale
                    visible: ctrl.dayOffset !== 0
                    color: labelMouse.containsMouse ? Appearance.colors.colLayer2 : "transparent"

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }

                    }

                }

                StyledText {
                    id: labelText

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 9 * Appearance.effectiveScale
                    text: (ctrl.dayOffset !== 0 ? "• " : "") + ctrl._dayLabel
                    font.pixelSize: Appearance.font.pixelSize.normal
                    font.weight: Font.DemiBold
                    color: Appearance.m3colors.m3onSurface
                }

                MouseArea {
                    id: labelMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: ctrl.dayOffset !== 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: {
                        if (ctrl.dayOffset !== 0)
                            ctrl.dayOffset = 0;

                    }
                }

                StyledToolTip {
                    x: labelText.x + (labelText.width - width) / 2
                    y: 34 * Appearance.effectiveScale
                    text: I18nService.tr("Back to today")
                    alternativeVisibleCondition: labelMouse.containsMouse && ctrl.dayOffset !== 0
                }

            }

            Item {
                Layout.fillWidth: true
                implicitHeight: 32 * Appearance.effectiveScale
            }

            // Google Calendar sync / connect + Navigation group: ‹ ›
            RowLayout {
                spacing: 4 * Appearance.effectiveScale

                RippleButton {
                    implicitWidth: 32 * Appearance.effectiveScale
                    implicitHeight: 32 * Appearance.effectiveScale
                    buttonRadius: 16 * Appearance.effectiveScale
                    colBackground: "transparent"
                    colBackgroundHover: Appearance.colors.colLayer2
                    colRipple: Appearance.colors.colLayer2Active
                    onClicked: {
                        if (GoogleCalendarService.status === "needs_auth")
                            GoogleCalendarService.connect();
                        else
                            GoogleCalendarService.sync(true);
                    }

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: GoogleCalendarService.status === "needs_auth"
                            ? "link"
                            : (GoogleCalendarService.status === "error" ? "sync_problem" : "sync")
                        iconSize: 18 * Appearance.effectiveScale
                        color: GoogleCalendarService.status === "error"
                            ? Appearance.m3colors.m3error
                            : ((GoogleCalendarService.status === "needs_auth" || GoogleCalendarService.syncing)
                                ? Appearance.colors.colPrimary
                                : Appearance.m3colors.m3onSurface)
                    }

                    StyledToolTip {
                        text: {
                            if (GoogleCalendarService.syncing)
                                return I18nService.tr("Syncing Google Calendar...");
                            if (GoogleCalendarService.status === "needs_auth")
                                return I18nService.tr("Reconnect Google Calendar");
                            if (GoogleCalendarService.status === "error")
                                return I18nService.tr("Google sync error — click to retry");
                            return I18nService.tr("Sync Google Calendar");
                        }
                    }

                }

                RippleButton {
                    implicitWidth: 32 * Appearance.effectiveScale
                    implicitHeight: 32 * Appearance.effectiveScale
                    buttonRadius: 16 * Appearance.effectiveScale
                    colBackground: "transparent"
                    colBackgroundHover: Appearance.colors.colLayer2
                    colRipple: Appearance.colors.colLayer2Active
                    onClicked: ctrl.dayOffset -= 1

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "chevron_left"
                        iconSize: 20 * Appearance.effectiveScale
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledToolTip {
                        text: I18nService.tr("Previous day")
                    }

                }

                RippleButton {
                    implicitWidth: 32 * Appearance.effectiveScale
                    implicitHeight: 32 * Appearance.effectiveScale
                    buttonRadius: 16 * Appearance.effectiveScale
                    colBackground: "transparent"
                    colBackgroundHover: Appearance.colors.colLayer2
                    colRipple: Appearance.colors.colLayer2Active
                    onClicked: ctrl.dayOffset += 1

                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "chevron_right"
                        iconSize: 20 * Appearance.effectiveScale
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledToolTip {
                        text: I18nService.tr("Next day")
                    }

                }

            }

        }
    }

    Rectangle {
        id: timelineIsland

        anchors.fill: parent
        anchors.topMargin: (56 + 12) * Appearance.effectiveScale
        color: Appearance.m3colors.m3surfaceContainer
        radius: Appearance.rounding.large

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12 * Appearance.effectiveScale
            // No extra inset on the left: the centered hour labels then sit the
            // same distance from the card edge as the grid does on the right.
            anchors.leftMargin: 0
            spacing: 8 * Appearance.effectiveScale

            // ── Google Calendar Auth / Status Banner ──
            Rectangle {
                id: gcalBanner
                readonly property bool showBanner: GoogleCalendarService.status === "needs_auth"
                    || GoogleCalendarService.status === "needs_credentials"
                    || GoogleCalendarService.status === "error"
                visible: showBanner
                Layout.fillWidth: true
                Layout.leftMargin: 12 * Appearance.effectiveScale
                implicitHeight: bannerRow.implicitHeight + 14 * Appearance.effectiveScale
                radius: Appearance.rounding.normal
                color: GoogleCalendarService.status === "error"
                    ? Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3errorContainer, 0.7)
                    : Appearance.m3colors.m3surfaceContainerHigh

                RowLayout {
                    id: bannerRow
                    anchors.fill: parent
                    anchors.margins: 7 * Appearance.effectiveScale
                    anchors.leftMargin: 10 * Appearance.effectiveScale
                    anchors.rightMargin: 8 * Appearance.effectiveScale
                    spacing: 8 * Appearance.effectiveScale

                    MaterialSymbol {
                        text: GoogleCalendarService.status === "error" ? "warning" : "calendar_add_on"
                        iconSize: 16 * Appearance.effectiveScale
                        color: GoogleCalendarService.status === "error"
                            ? Appearance.m3colors.m3error
                            : Appearance.colors.colPrimary
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: {
                            if (GoogleCalendarService.status === "needs_credentials")
                                return I18nService.tr("Add google_calendar_credentials.json in ~/.config/quickshell/");
                            if (GoogleCalendarService.status === "needs_auth")
                                return GoogleCalendarService.error || I18nService.tr("Connect Google Calendar to sync events");
                            return I18nService.tr("Google Calendar sync error: ") + GoogleCalendarService.error;
                        }
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.m3colors.m3onSurface
                        elide: Text.ElideRight
                    }

                    RippleButton {
                        visible: GoogleCalendarService.status === "needs_auth" || GoogleCalendarService.status === "error"
                        implicitWidth: bannerBtnText.implicitWidth + 18 * Appearance.effectiveScale
                        implicitHeight: 26 * Appearance.effectiveScale
                        buttonRadius: 13 * Appearance.effectiveScale
                        colBackground: Appearance.colors.colPrimary
                        colBackgroundHover: Functions.ColorUtils.mix(Appearance.colors.colPrimary, Appearance.m3colors.m3onPrimary, 0.9)
                        onClicked: {
                            if (GoogleCalendarService.status === "needs_auth")
                                GoogleCalendarService.connect();
                            else
                                GoogleCalendarService.sync(true);
                        }

                        StyledText {
                            id: bannerBtnText
                            anchors.centerIn: parent
                            text: GoogleCalendarService.syncing
                                ? "..."
                                : (GoogleCalendarService.status === "needs_auth" ? I18nService.tr("Connect") : I18nService.tr("Retry"))
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            font.weight: Font.Medium
                            color: Appearance.m3colors.m3onPrimary
                        }
                    }
                }
            }

            // ── All-day Google Calendar strip (holidays, birthdays, tasks, all-day events) ──
            Flow {
                visible: ctrl.dayAllDayEvents.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: ctrl.gutterWidth
                spacing: 6 * Appearance.effectiveScale

                Repeater {
                    model: ctrl.dayAllDayEvents

                    delegate: Rectangle {
                        id: allDayChip
                        required property var modelData
                        readonly property color accent: GoogleCalendarService.kindAccentColor(modelData)
                        readonly property bool hasLink: Boolean(modelData.htmlLink)

                        height: 26 * Appearance.effectiveScale
                        width: Math.min(allDayChipRow.implicitWidth + 16 * Appearance.effectiveScale, parent.width)
                        radius: 13 * Appearance.effectiveScale
                        color: allDayMouse.containsMouse
                            ? Functions.ColorUtils.applyAlpha(accent, 0.24)
                            : Functions.ColorUtils.applyAlpha(accent, 0.14)
                        border.width: 1
                        border.color: Functions.ColorUtils.applyAlpha(accent, 0.3)

                        RowLayout {
                            id: allDayChipRow
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: 8 * Appearance.effectiveScale
                            anchors.rightMargin: 8 * Appearance.effectiveScale
                            width: Math.min(implicitWidth, allDayChip.width - 16 * Appearance.effectiveScale)
                            spacing: 5 * Appearance.effectiveScale

                            MaterialSymbol {
                                text: GoogleCalendarService.kindIcon(allDayChip.modelData.kind, allDayChip.modelData.done)
                                iconSize: 13 * Appearance.effectiveScale
                                color: allDayChip.accent
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: allDayChip.modelData.title
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                font.weight: Font.Medium
                                font.strikeout: allDayChip.modelData.kind === "task" && Boolean(allDayChip.modelData.done)
                                color: Appearance.m3colors.m3onSurface
                                opacity: (allDayChip.modelData.kind === "task" && Boolean(allDayChip.modelData.done)) ? 0.55 : 1.0
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: allDayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: allDayChip.hasLink ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: {
                                if (allDayChip.hasLink)
                                    GoogleCalendarService.openEvent(allDayChip.modelData.htmlLink);
                            }
                        }

                        StyledToolTip {
                            text: {
                                const parts = [allDayChip.modelData.title];
                                if (allDayChip.modelData.calendarName)
                                    parts.push(allDayChip.modelData.calendarName);
                                if (allDayChip.hasLink)
                                    parts.push(I18nService.tr("Click to open in Google Calendar"));
                                return parts.join(" · ");
                            }
                            alternativeVisibleCondition: allDayMouse.containsMouse
                        }
                    }
                }
            }

            // ── Hour grid timeline ──
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "transparent"
                clip: true

                Flickable {
                    id: timelineFlickable

                    anchors.fill: parent
                    clip: true
                    contentWidth: width
                    contentHeight: ctrl.timelineContentHeight
                    boundsBehavior: Flickable.StopAtBounds

                    Item {
                        width: timelineFlickable.width
                        height: ctrl.timelineContentHeight

                        // Hour islands: one rounded block per hour, with a small
                        // gap between rows instead of full-width grid lines.
                        Repeater {
                            model: 24

                            delegate: Rectangle {
                                required property int index

                                readonly property real rowGap: 4 * Appearance.effectiveScale

                                x: ctrl.gutterWidth
                                y: index * ctrl.hourHeight + rowGap / 2
                                width: parent.width - ctrl.gutterWidth
                                height: ctrl.hourHeight - rowGap
                                radius: Appearance.rounding.verysmall
                                color: Appearance.m3colors.m3surfaceContainerHigh
                            }

                        }

                        // Hour label gutter
                        Column {
                            x: 0
                            y: 0
                            width: ctrl.gutterWidth

                            Repeater {
                                model: 24

                                delegate: Item {
                                    required property int index

                                    width: ctrl.gutterWidth
                                    height: ctrl.hourHeight

                                    StyledText {
                                        // Midnight label omitted — the top of the
                                        // timeline reads as the day boundary, not an hour.
                                        visible: index !== 0
                                        text: ctrl._hourLabel(index)
                                        font.pixelSize: Appearance.font.pixelSize.smaller
                                        color: Appearance.colors.colSubtext
                                        // Center the label in the gutter so its left
                                        // and right padding match.
                                        horizontalAlignment: Text.AlignHCenter

                                        anchors {
                                            // Straddle the hour line so each label
                                            // lines up with the top edge of its island.
                                            verticalCenter: parent.top
                                            left: parent.left
                                            right: parent.right
                                        }

                                    }

                                }

                            }

                        }

                        // Unified event + reminder blocks (column-layout aware)
                        Item {
                            x: ctrl.gutterWidth
                            y: 0
                            width: parent.width - ctrl.gutterWidth
                            height: parent.height

                            Repeater {
                                model: ctrl.dayLayout

                                delegate: Item {

                                    id: blockDelegate
                                    required property var modelData
                                    readonly property bool isRem: modelData.isReminder
                                    readonly property var ev: modelData.isReminder ? ({"title": "", "time": "", "endTime": "", "id": "", "focus": false}) : modelData.item
                                    readonly property var rem: modelData.isReminder ? modelData.item : ({"text": "", "time": "", "id": "", "linkedTitle": ""})

                                    x: modelData.col / modelData.colCount * parent.width
                                    y: modelData.sf * ctrl.timelineContentHeight
                                    width: parent.width / modelData.colCount
                                    height: Math.max(ctrl.minBlockHeight, (modelData.ef - modelData.sf) * ctrl.timelineContentHeight)

                                    // ── Event block ──
                                    Rectangle {
                                        id: evBlock
                                        readonly property bool isGoogle: Boolean(blockDelegate.ev._isGoogle)
                                        readonly property color googleAccent: isGoogle ? GoogleCalendarService.kindAccentColor(blockDelegate.ev) : Appearance.colors.colSecondary
                                        visible: !blockDelegate.isRem
                                        radius: Appearance.rounding.small
                                        color: isGoogle
                                            ? Functions.ColorUtils.mix(googleAccent, Appearance.m3colors.m3surfaceContainerHigh, 0.18)
                                            : (blockDelegate.ev.focus ? Appearance.m3colors.m3tertiaryContainer : rootView.eventContainer)
                                        clip: true

                                        anchors {
                                            fill: parent
                                            topMargin: 1 * Appearance.effectiveScale
                                            bottomMargin: 3 * Appearance.effectiveScale
                                            leftMargin: 0
                                            rightMargin: 1 * Appearance.effectiveScale
                                        }

                                        // Subtle Google Calendar accent bar
                                        Rectangle {
                                            visible: evBlock.isGoogle
                                            width: 3 * Appearance.effectiveScale
                                            radius: 1.5 * Appearance.effectiveScale
                                            color: evBlock.googleAccent
                                            anchors {
                                                left: parent.left
                                                leftMargin: 3 * Appearance.effectiveScale
                                                top: parent.top
                                                topMargin: 4 * Appearance.effectiveScale
                                                bottom: parent.bottom
                                                bottomMargin: 4 * Appearance.effectiveScale
                                            }
                                        }

                                        property bool isCompact: height <= (ctrl.hourHeight * 1.05)
                                        property string timeStr: ctrl._displayTime(blockDelegate.ev.time) + (blockDelegate.ev.endTime && blockDelegate.ev.endTime !== blockDelegate.ev.time ? " - " + ctrl._displayTime(blockDelegate.ev.endTime) : "")

                                        Item {
                                            readonly property bool useFocusColors: !evBlock.isGoogle && blockDelegate.ev.focus
                                            anchors {
                                                fill: parent
                                                topMargin: evBlock.isCompact ? 0 : (6 * Appearance.effectiveScale)
                                                leftMargin: (evBlock.isGoogle ? 12 : 10) * Appearance.effectiveScale
                                                rightMargin: 8 * Appearance.effectiveScale
                                            }

                                            RowLayout {
                                                visible: evBlock.isCompact
                                                anchors {
                                                    verticalCenter: parent.verticalCenter
                                                    left: parent.left
                                                }
                                                width: Math.min(implicitWidth, parent.width)
                                                spacing: 4 * Appearance.effectiveScale

                                                StyledText {
                                                    text: blockDelegate.ev.title
                                                    font.pixelSize: Appearance.font.pixelSize.small
                                                    font.weight: Font.Medium
                                                    color: parent.parent.useFocusColors ? Appearance.m3colors.m3onTertiaryContainer : Appearance.m3colors.m3onSurface
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }

                                                StyledText {
                                                    visible: evBlock.timeStr !== ""
                                                    text: "\u00b7"
                                                    font.pixelSize: Appearance.font.pixelSize.small
                                                    font.weight: Font.Medium
                                                    color: parent.parent.useFocusColors ? Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onTertiaryContainer, 0.75) : Appearance.colors.colSubtext
                                                    Layout.alignment: Qt.AlignVCenter
                                                }

                                                StyledText {
                                                    visible: evBlock.timeStr !== ""
                                                    text: evBlock.timeStr
                                                    font.pixelSize: Appearance.font.pixelSize.smallest
                                                    color: parent.parent.useFocusColors ? Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onTertiaryContainer, 0.75) : Appearance.colors.colSubtext
                                                    Layout.alignment: Qt.AlignVCenter
                                                }
                                            }

                                            StyledText {
                                                id: evTitle
                                                visible: !evBlock.isCompact
                                                text: blockDelegate.ev.title
                                                font.pixelSize: Appearance.font.pixelSize.small
                                                font.weight: Font.Medium
                                                color: parent.useFocusColors ? Appearance.m3colors.m3onTertiaryContainer : Appearance.m3colors.m3onSurface
                                                wrapMode: Text.Wrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                                anchors {
                                                    top: parent.top
                                                    left: parent.left
                                                    right: parent.right
                                                }
                                            }

                                            StyledText {
                                                visible: !evBlock.isCompact
                                                text: evBlock.timeStr
                                                font.pixelSize: Appearance.font.pixelSize.smallest
                                                color: parent.useFocusColors ? Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onTertiaryContainer, 0.75) : Appearance.colors.colSubtext
                                                elide: Text.ElideRight
                                                anchors {
                                                    top: evTitle.bottom
                                                    topMargin: 1 * Appearance.effectiveScale
                                                    left: parent.left
                                                    right: parent.right
                                                }
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: (evBlock.isGoogle && !blockDelegate.ev.htmlLink) ? Qt.ArrowCursor : Qt.PointingHandCursor
                                            onClicked: {
                                                if (evBlock.isGoogle) {
                                                    GoogleCalendarService.openEvent(blockDelegate.ev.htmlLink);
                                                } else {
                                                    ctrl.openEditorEdit(blockDelegate.ev.id);
                                                }
                                            }
                                        }
                                    }

                                    // ── Reminder block ──
                                    Rectangle {
                                        id: remBlock
                                        visible: parent.isRem
                                        radius: Appearance.rounding.small
                                        color: Appearance.m3colors.m3secondaryContainer
                                        clip: true

                                        anchors {
                                            fill: parent
                                            topMargin: 1 * Appearance.effectiveScale
                                            bottomMargin: 3 * Appearance.effectiveScale
                                            leftMargin: 0
                                            rightMargin: 1 * Appearance.effectiveScale
                                        }

                                        property bool isCompact: height <= (ctrl.hourHeight * 1.05)
                                        property string timeStr: ctrl._displayTime(blockDelegate.rem.time) || ""

                                        Item {
                                            anchors {
                                                fill: parent
                                                topMargin: remBlock.isCompact ? 0 : (6 * Appearance.effectiveScale)
                                                leftMargin: 6 * Appearance.effectiveScale
                                                rightMargin: 6 * Appearance.effectiveScale
                                            }

                                            // Compact: icon + text + · + time inline
                                            RowLayout {
                                                visible: remBlock.isCompact
                                                anchors {
                                                    verticalCenter: parent.verticalCenter
                                                    left: parent.left
                                                }
                                                width: Math.min(implicitWidth, parent.width)
                                                spacing: 4 * Appearance.effectiveScale

                                                MaterialSymbol {
                                                    text: {
                                                        if (blockDelegate.rem.type === "notepad") return "edit_note";
                                                        if (blockDelegate.rem.type === "todo") return "check_box";
                                                        return "alarm";
                                                    }
                                                    iconSize: 12 * Appearance.effectiveScale
                                                    color: Appearance.m3colors.m3onSecondaryContainer
                                                    Layout.alignment: Qt.AlignVCenter
                                                }

                                                StyledText {
                                                    text: blockDelegate.rem.text
                                                    font.pixelSize: Appearance.font.pixelSize.small
                                                    font.weight: Font.Medium
                                                    color: Appearance.m3colors.m3onSecondaryContainer
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }

                                                StyledText {
                                                    visible: remBlock.timeStr !== ""
                                                    text: "\u00b7"
                                                    font.pixelSize: Appearance.font.pixelSize.small
                                                    font.weight: Font.Medium
                                                    color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onSecondaryContainer, 0.75)
                                                    Layout.alignment: Qt.AlignVCenter
                                                }

                                                StyledText {
                                                    visible: remBlock.timeStr !== ""
                                                    text: remBlock.timeStr
                                                    font.pixelSize: Appearance.font.pixelSize.smallest
                                                    color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onSecondaryContainer, 0.75)
                                                    Layout.alignment: Qt.AlignVCenter
                                                }
                                            }

                                            // Expanded: icon+text pinned top, time below
                                            RowLayout {
                                                id: remTitleRow
                                                visible: !remBlock.isCompact
                                                spacing: 4 * Appearance.effectiveScale
                                                anchors {
                                                    top: parent.top
                                                    left: parent.left
                                                    right: parent.right
                                                }

                                                MaterialSymbol {
                                                    text: {
                                                        if (blockDelegate.rem.type === "notepad") return "edit_note";
                                                        if (blockDelegate.rem.type === "todo") return "check_box";
                                                        return "alarm";
                                                    }
                                                    iconSize: 14 * Appearance.effectiveScale
                                                    color: Appearance.m3colors.m3onSecondaryContainer
                                                    Layout.alignment: Qt.AlignVCenter
                                                }

                                                StyledText {
                                                    text: blockDelegate.rem.text
                                                    font.pixelSize: Appearance.font.pixelSize.small
                                                    font.weight: Font.Medium
                                                    color: Appearance.m3colors.m3onSecondaryContainer
                                                    wrapMode: Text.Wrap
                                                    maximumLineCount: 2
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }
                                            }

                                            StyledText {
                                                id: remTimeText
                                                visible: !remBlock.isCompact
                                                text: remBlock.timeStr
                                                font.pixelSize: Appearance.font.pixelSize.smallest
                                                color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onSecondaryContainer, 0.75)
                                                elide: Text.ElideRight
                                                anchors {
                                                    top: remTitleRow.bottom
                                                    topMargin: 1 * Appearance.effectiveScale
                                                    left: parent.left
                                                    right: parent.right
                                                }
                                            }

                                            // Linked item subtitle (expanded only, notepad/todo)
                                            StyledText {
                                                visible: !remBlock.isCompact && !!blockDelegate.rem.linkedTitle
                                                text: blockDelegate.rem.linkedTitle || ""
                                                font.pixelSize: Appearance.font.pixelSize.smallest
                                                font.italic: true
                                                color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onSecondaryContainer, 0.6)
                                                elide: Text.ElideRight
                                                anchors {
                                                    top: remTimeText.bottom
                                                    topMargin: 1 * Appearance.effectiveScale
                                                    left: parent.left
                                                    right: parent.right
                                                }
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ctrl.openReminderEditorEdit(blockDelegate.rem.id)
                                        }
                                    }
                                }
                            }
                        }

                        // Current time indicator (today only)
                        Item {
                            visible: ctrl.dayOffset === 0
                            x: 0
                            y: ctrl.nowFrac * ctrl.timelineContentHeight - 1 * Appearance.effectiveScale
                            width: parent.width
                            height: 2 * Appearance.effectiveScale

                            Rectangle {
                                x: ctrl.gutterWidth + 5 * Appearance.effectiveScale
                                y: 0
                                width: parent.width - x
                                height: parent.height
                                radius: 1 * Appearance.effectiveScale
                                color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3onSurface, 0.85)
                            }

                            Rectangle {
                                width: 10 * Appearance.effectiveScale
                                height: 10 * Appearance.effectiveScale
                                radius: 5 * Appearance.effectiveScale
                                color: Appearance.m3colors.m3onSurface
                                x: ctrl.gutterWidth - 5 * Appearance.effectiveScale
                                y: -4 * Appearance.effectiveScale
                            }
                        }

                    }

                    ScrollBar.vertical: StyledScrollBar {
                    }

                }

                // ── Empty state overlay ──
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 8 * Appearance.effectiveScale
                    visible: ctrl.dayEvents.length === 0 && ctrl.dayAllDayEvents.length === 0 && ctrl.dayReminders.length === 0
                    opacity: visible ? 1 : 0

                    MaterialSymbol {
                        Layout.alignment: Qt.AlignHCenter
                        text: "event_busy"
                        iconSize: 40 * Appearance.effectiveScale
                        color: Appearance.colors.colSubtext
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: ctrl.dayOffset === 0 ? I18nService.tr("No schedule for today") : I18nService.tr("No schedule for this day")
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: Font.Medium
                        color: Appearance.m3colors.m3onSurface
                    }

                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: I18nService.tr("Tap + to add an event")
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        color: Appearance.colors.colSubtext
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: 200
                        }

                    }

                }

            }

        }

        // ── Speed Dial FAB ──
        FloatingActionButton {
            anchors.fill: parent
            tooltipText: I18nService.tr("Add")
            tooltipOpenText: I18nService.tr("Close")
            actions: [
                {
                    icon: "event",
                    label: I18nService.tr("New Event"),
                    callback: () => ctrl.openEditorNew()
                },
                {
                    icon: "alarm",
                    label: I18nService.tr("Reminder"),
                    callback: () => ctrl.openReminderEditorNew()
                }
            ]
        }


    }
}
