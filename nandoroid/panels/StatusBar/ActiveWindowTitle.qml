import "../../core"
import "../../core/functions" as Functions
import "../../services"
import "../../widgets"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

/**
 * Shows the active window's app class and title, or seamlessly switches to
 * live synced karaoke lyrics while music is playing (matching V2 bar ticker).
 */
Item {
    id: root
    property HyprlandMonitor monitor
    property color color: Appearance.colors.colStatusBarText
    property color subtextColor: Appearance.colors.colStatusBarSubtext
    
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel
    readonly property bool focusingThisMonitor: HyprlandData.activeWorkspace?.monitor == monitor?.name

    property int textAlignment: Text.AlignLeft

    readonly property bool showingLyrics: MprisController.isPlaying
        && LyricsService.hasLyrics
        && LyricsService.currentLine !== ""

    property string appClassText: root.focusingThisMonitor && root.activeWindow?.activated ?
                (root.activeWindow?.appId ?? I18nService.tr("Desktop")) : (HyprlandData.activeWindow?.class ?? I18nService.tr("Desktop"))

    property string appTitleText: root.focusingThisMonitor && root.activeWindow?.activated ?
                (root.activeWindow?.title ?? I18nService.tr("Overview")) : (HyprlandData.activeWindow?.title ?? I18nService.tr("Workspace %1").replace("%1", monitor?.activeWorkspace?.id ?? 1))

    readonly property string displaySubText: showingLyrics
        ? ("♪ " + (Functions.StringUtils.cleanMusicTitle(MprisController.trackTitle) || MprisController.trackArtist || "Lyrics"))
        : appClassText

    readonly property string displayMainText: showingLyrics
        ? LyricsService.currentLine
        : appTitleText

    property real maxWidth: 400 * Appearance.effectiveScale

    implicitWidth: Math.min(Math.max(classText.implicitWidth, titleText.implicitWidth), root.maxWidth)
    implicitHeight: titleColumn.implicitHeight
    clip: true

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Appearance.animation.elementMoveFast.duration
            easing.type: Easing.OutCubic
        }
    }

    ColumnLayout {
        id: titleColumn
        anchors.verticalCenter: parent.verticalCenter
        spacing: -2 * Appearance.effectiveScale
        width: root.width

        StyledText {
            id: classText
            Layout.fillWidth: true
            Layout.maximumWidth: root.maxWidth
            font.pixelSize: Appearance.font.pixelSize.smallest
            color: root.showingLyrics ? Appearance.colors.colPrimary : root.subtextColor
            elide: Text.ElideRight
            horizontalAlignment: root.textAlignment
            text: root.displaySubText
            Behavior on color { ColorAnimation { duration: 200 } }
        }

        AnimatedLyricLine {
            id: titleText
            Layout.fillWidth: true
            Layout.maximumWidth: root.maxWidth
            fontFamily: Appearance.font.family.main
            fontPixelSize: Appearance.font.pixelSize.smaller
            fontWeight: root.showingLyrics ? Font.Medium : Font.Normal
            color: root.color
            elide: Text.ElideRight
            horizontalAlignment: root.textAlignment
            text: root.displayMainText
            animateChanges: root.showingLyrics
            animationDuration: 300
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.showingLyrics
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (Config.ready && Config.options.appearance?.lyrics) {
                Config.options.appearance.lyrics.showFloatingLyrics = !Config.options.appearance.lyrics.showFloatingLyrics
            }
        }
    }
}
