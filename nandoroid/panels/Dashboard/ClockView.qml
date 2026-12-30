import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../core"
import "../../core/functions" as Functions
import "../../widgets"
import "../../services"

Item {
    id: root

    // ── Calendar accent family (matches DashClock / PomodoroView) ──
    readonly property color calAccent: Functions.ColorUtils.mix(Appearance.colors.colPrimary, Appearance.colors.colTertiary, 0.5)
    readonly property color calOnAccent: Functions.ColorUtils.mix(Appearance.colors.colOnPrimary, Appearance.colors.colOnTertiary, 0.5)

    readonly property bool is24Hour: Config.ready && Config.options.time ? Config.options.time.timeStyle === "24H" : true
    readonly property string displayHours: {
        const h = DateTime.hours
        if (root.is24Hour) return h.toString().padStart(2, "0")
        return (h % 12 || 12).toString().padStart(2, "0")
    }
    readonly property string displayMinutes: DateTime.minutes.toString().padStart(2, "0")
    readonly property string secondsText: DateTime.seconds.toString().padStart(2, "0")
    readonly property string amPmText: {
        if (root.is24Hour) return ""
        const upper = Config.ready && Config.options.time ? Config.options.time.timeStyle === "12H_PM" : true
        return DateTime.hours >= 12 ? (upper ? "PM" : "pm") : (upper ? "AM" : "am")
    }

    readonly property string fullDateText: {
        const d = DateTime.now
        const dayName = I18nService.tr(DateTime._longDays[d.getDay()])
        const monthName = I18nService.tr(DateTime._longMonths[d.getMonth()])
        return `${dayName}, ${monthName} ${d.getDate()}, ${d.getFullYear()}`
    }

    readonly property var nextAlarmInfo: {
        const list = AlarmService.alarms ?? []
        let enabledCount = 0
        let soonest = null
        let soonestDiff = Infinity
        const now = DateTime.now
        const nowMinutes = now.getHours() * 60 + now.getMinutes()

        for (let i = 0; i < list.length; i++) {
            const a = list[i]
            if (!a || !a.enabled) continue
            enabledCount++
            const alarmMinutes = (a.hour ?? 0) * 60 + (a.minute ?? 0)
            let diff = alarmMinutes - nowMinutes
            if (diff <= 0) diff += 1440
            if (diff < soonestDiff) {
                soonestDiff = diff
                soonest = a
            }
        }

        if (!soonest) {
            return { hasAlarm: false, text: I18nService.tr("No active alarms") }
        }
        const hh = (soonest.hour ?? 0)
        const mm = (soonest.minute ?? 0).toString().padStart(2, "0")
        let timeLabel = ""
        if (root.is24Hour) {
            timeLabel = `${hh.toString().padStart(2, "0")}:${mm}`
        } else {
            const h12 = hh % 12 || 12
            const ap = hh >= 12 ? "PM" : "AM"
            timeLabel = `${h12}:${mm} ${ap}`
        }
        const title = soonest.label ? ` · ${soonest.label}` : ""
        return { hasAlarm: true, text: `${timeLabel}${title}` }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16 * Appearance.effectiveScale
        spacing: 12 * Appearance.effectiveScale

        // ── Main Vertical Android 17 Clock & Date Display ──
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 10 * Appearance.effectiveScale

                // Vertical stacked HH / MM with seconds & AM/PM alongside
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 8 * Appearance.effectiveScale

                    ColumnLayout {
                        spacing: -20 * Appearance.effectiveScale

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.displayHours
                            color: Appearance.colors.colOnLayer1
                            font.family: Appearance.font.family.desktopTimeFont
                            font.pixelSize: Math.round(72 * Appearance.effectiveScale)
                            font.weight: Font.Bold
                            font.features: { "tnum": 1 }
                            font.hintingPreference: Font.PreferDefaultHinting
                            renderType: Text.NativeRendering
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.displayMinutes
                            color: root.calAccent
                            font.family: Appearance.font.family.desktopTimeFont
                            font.pixelSize: Math.round(72 * Appearance.effectiveScale)
                            font.weight: Font.Bold
                            font.features: { "tnum": 1 }
                            font.hintingPreference: Font.PreferDefaultHinting
                            renderType: Text.NativeRendering
                        }
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: 12 * Appearance.effectiveScale
                        spacing: 4 * Appearance.effectiveScale

                        StyledText {
                            text: ":" + root.secondsText
                            font.pixelSize: 16 * Appearance.effectiveScale
                            font.weight: Font.DemiBold
                            font.family: Appearance.font.family.numbers
                            font.features: { "tnum": 1 }
                            color: Appearance.colors.colSubtext
                        }

                        Rectangle {
                            visible: root.amPmText !== ""
                            implicitWidth: amPmLabel.implicitWidth + 10 * Appearance.effectiveScale
                            implicitHeight: amPmLabel.implicitHeight + 4 * Appearance.effectiveScale
                            radius: Appearance.rounding.verysmall
                            color: Appearance.m3colors.m3surfaceContainerHigh

                            StyledText {
                                id: amPmLabel
                                anchors.centerIn: parent
                                text: root.amPmText
                                font.pixelSize: 11 * Appearance.effectiveScale
                                font.weight: Font.DemiBold
                                color: Appearance.colors.colOnLayer1
                            }
                        }
                    }
                }

                // Full Date
                StyledText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.fullDateText
                    font.pixelSize: Appearance.font.pixelSize.normal
                    font.weight: Font.Medium
                    color: Appearance.colors.colSubtext
                }
            }
        }

        // ── Bottom Info Pills (Uptime & Next Alarm) ──
        RowLayout {
            Layout.fillWidth: true
            spacing: 8 * Appearance.effectiveScale

            // Uptime pill
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 44 * Appearance.effectiveScale
                radius: Appearance.rounding.small
                color: Appearance.m3colors.m3surfaceContainerHigh

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12 * Appearance.effectiveScale
                    anchors.rightMargin: 12 * Appearance.effectiveScale
                    spacing: 8 * Appearance.effectiveScale

                    MaterialSymbol {
                        text: "bolt"
                        iconSize: 18 * Appearance.effectiveScale
                        color: root.calAccent
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: I18nService.tr("Up ") + DateTime.uptime
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.weight: Font.Medium
                        color: Appearance.colors.colOnLayer1
                        elide: Text.ElideRight
                    }
                }
            }

            // Next Alarm pill (clicks through to Alarm tab)
            RippleButton {
                Layout.fillWidth: true
                Layout.preferredHeight: 44 * Appearance.effectiveScale
                buttonRadius: Appearance.rounding.small
                colBackground: Appearance.m3colors.m3surfaceContainerHigh
                colBackgroundHover: Appearance.colors.colLayer2Hover
                onClicked: GlobalStates.dashClockTab = 3

                contentItem: RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12 * Appearance.effectiveScale
                    anchors.rightMargin: 12 * Appearance.effectiveScale
                    spacing: 8 * Appearance.effectiveScale

                    MaterialSymbol {
                        text: root.nextAlarmInfo.hasAlarm ? "alarm_on" : "alarm"
                        iconSize: 18 * Appearance.effectiveScale
                        color: root.nextAlarmInfo.hasAlarm ? root.calAccent : Appearance.colors.colSubtext
                    }

                    StyledText {
                        Layout.fillWidth: true
                        text: root.nextAlarmInfo.text
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.weight: Font.Medium
                        color: root.nextAlarmInfo.hasAlarm ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }
}
