pragma ComponentBehavior: Bound

import "../core"
import "../core/functions" as Functions
import "../services"
import QtQuick

/**
 * Spotify-style vertically scrolling synced lyrics view.
 * Glides smoothly line-by-line as LyricsService.activeIndex advances, with
 * GPU-accelerated scale, opacity falloff, and active-line focus glow.
 */
Item {
    id: root

    property color activeColor: "white"
    property color inactiveColor: Functions.ColorUtils.applyAlpha(activeColor, 0.48)
    property int fontPixelSize: Appearance.font.pixelSize.large
    property string fontFamily: (Config.ready && Config.options.appearance.lyrics && Config.options.appearance.lyrics.fontFamily !== "")
        ? Config.options.appearance.lyrics.fontFamily
        : Appearance.font.family.main
    property int visibleContextLines: 2
    property real lineSpacing: 8 * Appearance.effectiveScale
    property int textStyle: Text.Normal
    property color styleColor: "transparent"
    property int horizontalAlignment: Text.AlignHCenter
    property bool showFallback: true

    readonly property bool useRomaji: Config.ready && Config.options.appearance.lyrics
        ? Config.options.appearance.lyrics.lyricsUseRomaji
        : true
    readonly property int activeIndex: LyricsService.activeIndex
    readonly property bool hasLines: LyricsService.hasLyrics && LyricsService.lyricsLines.length > 0

    clip: true

    function centerOnIndex(idx, instant) {
        if (!root.hasLines || listView.height <= 0) return
        const count = LyricsService.lyricsLines.length
        if (count <= 0) return

        const clamped = Math.max(0, Math.min(count - 1, idx < 0 ? 0 : idx))
        const item = listView.itemAtIndex(clamped)
        if (!item) {
            listView.positionViewAtIndex(clamped, ListView.Center)
            Qt.callLater(() => root.centerOnIndex(clamped, true))
            return
        }

        const targetY = item.y + (item.height / 2) - (listView.height / 2)
        if (instant || !root.visible) {
            scrollAnim.stop()
            listView.contentY = targetY
        } else {
            scrollAnim.stop()
            scrollAnim.from = listView.contentY
            scrollAnim.to = targetY
            scrollAnim.restart()
        }
    }

    NumberAnimation {
        id: scrollAnim
        target: listView
        property: "contentY"
        duration: 460
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1, 1]
    }

    Connections {
        target: LyricsService
        function onActiveIndexChanged() {
            root.centerOnIndex(LyricsService.activeIndex, false)
        }
        function onLyricsLinesChanged() {
            Qt.callLater(() => root.centerOnIndex(LyricsService.activeIndex, true))
        }
    }

    onHeightChanged: Qt.callLater(() => root.centerOnIndex(LyricsService.activeIndex, true))
    onVisibleChanged: {
        if (visible) Qt.callLater(() => root.centerOnIndex(LyricsService.activeIndex, true))
    }

    ListView {
        id: listView
        anchors.fill: parent
        visible: root.hasLines
        interactive: false
        clip: true
        spacing: root.lineSpacing
        cacheBuffer: Math.max(300, height * 2)
        model: root.hasLines ? LyricsService.lyricsLines : []

        header: Item {
            width: listView.width
            height: Math.max(0, listView.height / 2)
        }
        footer: Item {
            width: listView.width
            height: Math.max(0, listView.height / 2)
        }

        delegate: Item {
            id: lineItem
            required property int index
            required property var modelData

            readonly property int activeIdx: root.activeIndex < 0 ? 0 : root.activeIndex
            readonly property int dist: Math.abs(index - activeIdx)
            readonly property bool isActive: index === root.activeIndex

            width: listView.width
            height: lyricText.implicitHeight + (4 * Appearance.effectiveScale)

            Text {
                id: lyricText
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: root.horizontalAlignment
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight

                text: {
                    if (!lineItem.modelData) return ""
                    const raw = root.useRomaji
                        ? (lineItem.modelData.romajiText || lineItem.modelData.originalText || "")
                        : (lineItem.modelData.originalText || "")
                    return raw
                }

                font.family: root.fontFamily
                font.pixelSize: root.fontPixelSize
                font.weight: lineItem.isActive ? Font.Bold : Font.Medium

                color: lineItem.isActive ? root.activeColor : root.inactiveColor
                style: root.textStyle
                styleColor: root.styleColor
                renderType: Text.NativeRendering

                transformOrigin: root.horizontalAlignment === Text.AlignHCenter ? Item.Center : Item.Left
                scale: lineItem.isActive
                    ? 1.0
                    : (lineItem.dist === 1 ? 0.85 : 0.76)

                opacity: {
                    if (lineItem.isActive) return 1.0
                    if (lineItem.dist === 1) return 0.50
                    if (lineItem.dist <= root.visibleContextLines) return 0.24
                    return 0.0
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: 420
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1, 1]
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: 360
                        easing.type: Easing.OutCubic
                    }
                }
                Behavior on color {
                    ColorAnimation {
                        duration: 320
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }
    }

    // Fallback text while loading or when no lyrics exist
    StyledText {
        anchors.centerIn: parent
        width: parent.width
        visible: root.showFallback && !root.hasLines
        horizontalAlignment: root.horizontalAlignment
        wrapMode: Text.WordWrap
        text: LyricsService.status === "loading"
            ? I18nService.tr("Loading lyrics...")
            : I18nService.tr("No lyrics available")
        color: Functions.ColorUtils.applyAlpha(root.activeColor, 0.6)
        font.family: root.fontFamily
        font.pixelSize: Appearance.font.pixelSize.normal
        style: root.textStyle
        styleColor: root.styleColor
    }
}
