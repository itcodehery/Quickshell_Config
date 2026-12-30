import "../core"
import "../core/functions" as Functions
import "../services"
import "."
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell

import "./weather"

Rectangle {
    id: root
    implicitHeight: mainLayout.implicitHeight
    radius: Appearance.rounding.card
    color: Appearance.m3colors.m3surfaceContainerLow
    border.width: 1
    border.color: Functions.ColorUtils.applyAlpha(Appearance.m3colors.m3outlineVariant, 0.35)

    layer.enabled: true
    layer.effect: OpacityMask {
        maskSource: Rectangle {
            width: root.width
            height: root.height
            radius: root.radius
        }
    }

    readonly property string weatherIconsDir: "assets/icons/google-weather"
    readonly property bool showDailyForecast: Config.options.weather ? Config.options.weather.showDailyForecast : true

    readonly property color contentColor: Appearance.m3colors.m3onSurface
    readonly property color subContentColor: Appearance.m3colors.m3onSurfaceVariant
    readonly property string windUnit: (Config.ready && Config.options.weather && Config.options.weather.unit === "F") ? "mph" : "km/h"

    // Subtle primary ambient glow in top-right corner
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 1.0; color: Functions.ColorUtils.applyAlpha(Appearance.colors.colPrimary, 0.08) }
        }
    }

    Loader {
        active: root.visible
        anchors.fill: parent
        opacity: 0.35
        sourceComponent: WeatherAnimation {
            backgroundEnabled: false
        }
    }

    ColumnLayout {
        id: mainLayout
        anchors.fill: parent
        spacing: 12 * Appearance.effectiveScale

        // Hero Header
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 18 * Appearance.effectiveScale
            Layout.leftMargin: 18 * Appearance.effectiveScale
            Layout.rightMargin: 18 * Appearance.effectiveScale
            spacing: 12 * Appearance.effectiveScale

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 4 * Appearance.effectiveScale

                // Location chip
                RowLayout {
                    visible: Weather.location !== ""
                    spacing: 4 * Appearance.effectiveScale

                    MaterialSymbol {
                        text: "location_on"
                        iconSize: 13 * Appearance.effectiveScale
                        color: Appearance.colors.colPrimary
                    }

                    StyledText {
                        text: Weather.location
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.weight: Font.Medium
                        color: root.subContentColor
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                StyledText {
                    text: Weather.loading ? I18nService.tr("Updating...") : I18nService.tr(Weather.current.condition)
                    font.pixelSize: Appearance.font.pixelSize.larger
                    font.family: Appearance.font.family.title
                    font.weight: Font.Bold
                    color: root.contentColor
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                StyledText {
                    text: I18nService.tr("Feels like %1°").replace("%1", Weather.current.feelsLike)
                        + `  ·  H:${Weather.todayHigh}°  L:${Weather.todayLow}°`
                    font.pixelSize: Appearance.font.pixelSize.small
                    color: root.subContentColor
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            // Icon + Temperature
            RowLayout {
                Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
                spacing: 10 * Appearance.effectiveScale

                Rectangle {
                    width: 46 * Appearance.effectiveScale
                    height: 46 * Appearance.effectiveScale
                    radius: Appearance.rounding.normal
                    color: Functions.ColorUtils.applyAlpha(Appearance.colors.colPrimary, 0.14)

                    CustomIcon {
                        anchors.centerIn: parent
                        source: Weather.current.icon
                        iconFolder: root.weatherIconsDir
                        width: 28 * Appearance.effectiveScale
                        height: 28 * Appearance.effectiveScale
                        colorize: true
                        color: Appearance.colors.colPrimary
                    }
                }

                StyledText {
                    text: Weather.loading ? "--" : Weather.current.temp + "\u00b0"
                    font.pixelSize: Math.round(44 * Appearance.effectiveScale)
                    font.weight: Font.Bold
                    color: Appearance.colors.colPrimary
                }
            }
        }

        // Compact Humidity & Wind metrics strip
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 18 * Appearance.effectiveScale
            Layout.rightMargin: 18 * Appearance.effectiveScale
            spacing: 8 * Appearance.effectiveScale

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30 * Appearance.effectiveScale
                radius: Appearance.rounding.small
                color: Appearance.m3colors.m3surfaceContainer

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 6 * Appearance.effectiveScale

                    MaterialSymbol {
                        text: "water_drop"
                        iconSize: 14 * Appearance.effectiveScale
                        color: Appearance.colors.colPrimary
                    }
                    StyledText {
                        text: `${Weather.current.humidity}%`
                        font.pixelSize: Appearance.font.pixelSize.small
                        font.weight: Font.DemiBold
                        color: root.contentColor
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30 * Appearance.effectiveScale
                radius: Appearance.rounding.small
                color: Appearance.m3colors.m3surfaceContainer

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 6 * Appearance.effectiveScale

                    MaterialSymbol {
                        text: "air"
                        iconSize: 14 * Appearance.effectiveScale
                        color: Appearance.colors.colPrimary
                    }
                    StyledText {
                        text: `${Weather.current.windSpeed} ${root.windUnit}`
                        font.pixelSize: Appearance.font.pixelSize.small
                        font.weight: Font.DemiBold
                        color: root.contentColor
                    }
                }
            }
        }

        // Hourly Forecast Strip
        Rectangle {
            visible: Weather.hourly.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: 18 * Appearance.effectiveScale
            Layout.rightMargin: 18 * Appearance.effectiveScale
            implicitHeight: hourlyRow.implicitHeight + 16 * Appearance.effectiveScale
            radius: Appearance.rounding.normal
            color: Appearance.m3colors.m3surfaceContainer

            RowLayout {
                id: hourlyRow
                anchors.fill: parent
                anchors.margins: 8 * Appearance.effectiveScale
                spacing: 4 * Appearance.effectiveScale

                Repeater {
                    model: Weather.hourly
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 0
                        implicitHeight: hourCol.implicitHeight + 12 * Appearance.effectiveScale
                        radius: Appearance.rounding.small
                        color: index === 0
                            ? Functions.ColorUtils.applyAlpha(Appearance.colors.colPrimary, 0.14)
                            : "transparent"

                        ColumnLayout {
                            id: hourCol
                            anchors.centerIn: parent
                            spacing: 6 * Appearance.effectiveScale

                            StyledText {
                                text: index === 0 ? I18nService.tr("Now") : Weather.formatHour(modelData.rawHour ?? modelData.time)
                                font.pixelSize: Math.round(11 * Appearance.effectiveScale)
                                font.weight: index === 0 ? Font.Bold : Font.Medium
                                color: index === 0 ? Appearance.colors.colPrimary : root.subContentColor
                                Layout.alignment: Qt.AlignHCenter
                            }

                            CustomIcon {
                                source: modelData.icon
                                iconFolder: root.weatherIconsDir
                                width: 22 * Appearance.effectiveScale
                                height: 22 * Appearance.effectiveScale
                                colorize: true
                                color: index === 0 ? Appearance.colors.colPrimary : root.contentColor
                                Layout.alignment: Qt.AlignHCenter
                            }

                            StyledText {
                                text: modelData.temp + "\u00b0"
                                font.pixelSize: Math.round(12 * Appearance.effectiveScale)
                                font.weight: Font.Bold
                                color: index === 0 ? Appearance.colors.colPrimary : root.contentColor
                                Layout.alignment: Qt.AlignHCenter
                            }
                        }
                    }
                }
            }
        }

        // Daily Forecast
        Loader {
            visible: Weather.daily.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: 18 * Appearance.effectiveScale
            Layout.rightMargin: 18 * Appearance.effectiveScale
            Layout.bottomMargin: 18 * Appearance.effectiveScale
            sourceComponent: root.showDailyForecast ? dailyGrid : singleDay
        }

        Component {
            id: singleDay

            Rectangle {
                implicitHeight: Math.round(52 * Appearance.effectiveScale)
                radius: Appearance.rounding.normal
                color: Appearance.m3colors.m3surfaceContainer

                RowLayout {
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                    anchors.leftMargin: 14 * Appearance.effectiveScale
                    anchors.rightMargin: 14 * Appearance.effectiveScale

                    StyledText {
                        text: I18nService.tr(Weather.daily[0].date)
                        font.pixelSize: Appearance.font.pixelSize.normal
                        font.weight: Font.DemiBold
                        color: root.contentColor
                    }

                    Item { Layout.fillWidth: true }

                    RowLayout {
                        spacing: 8 * Appearance.effectiveScale

                        CustomIcon {
                            source: Weather.daily[0].icon
                            iconFolder: root.weatherIconsDir
                            width: 24 * Appearance.effectiveScale
                            height: 24 * Appearance.effectiveScale
                            colorize: true
                            color: Appearance.colors.colPrimary
                        }

                        StyledText {
                            text: Weather.daily[0].maxTemp + "\u00b0"
                            font.pixelSize: Appearance.font.pixelSize.normal
                            font.weight: Font.Bold
                            color: root.contentColor
                        }

                        StyledText {
                            text: Weather.daily[0].minTemp + "\u00b0"
                            font.pixelSize: Appearance.font.pixelSize.small
                            font.weight: Font.Medium
                            color: root.subContentColor
                        }
                    }
                }
            }
        }

        Component {
            id: dailyGrid

            Item {
                implicitHeight: dailyRow.implicitHeight

                RowLayout {
                    id: dailyRow
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    spacing: 8 * Appearance.effectiveScale

                    Repeater {
                        model: Weather.daily
                        delegate: Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: dayCol.implicitHeight + 16 * Appearance.effectiveScale
                            radius: Appearance.rounding.normal
                            color: index === 0
                                ? Functions.ColorUtils.applyAlpha(Appearance.colors.colPrimary, 0.12)
                                : Appearance.m3colors.m3surfaceContainer

                            ColumnLayout {
                                id: dayCol
                                anchors.centerIn: parent
                                spacing: 5 * Appearance.effectiveScale

                                StyledText {
                                    text: I18nService.tr(modelData.date)
                                    font.pixelSize: Math.round(11 * Appearance.effectiveScale)
                                    font.weight: index === 0 ? Font.Bold : Font.DemiBold
                                    color: index === 0 ? Appearance.colors.colPrimary : root.subContentColor
                                    Layout.alignment: Qt.AlignHCenter
                                }

                                CustomIcon {
                                    source: modelData.icon
                                    iconFolder: root.weatherIconsDir
                                    width: 24 * Appearance.effectiveScale
                                    height: 24 * Appearance.effectiveScale
                                    colorize: true
                                    color: Appearance.colors.colPrimary
                                    Layout.alignment: Qt.AlignHCenter
                                }

                                RowLayout {
                                    Layout.alignment: Qt.AlignHCenter
                                    spacing: 4 * Appearance.effectiveScale

                                    StyledText {
                                        text: modelData.maxTemp + "\u00b0"
                                        font.pixelSize: Math.round(12 * Appearance.effectiveScale)
                                        font.weight: Font.Bold
                                        color: root.contentColor
                                    }

                                    StyledText {
                                        text: modelData.minTemp + "\u00b0"
                                        font.pixelSize: Math.round(11 * Appearance.effectiveScale)
                                        font.weight: Font.Medium
                                        color: root.subContentColor
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
