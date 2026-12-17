import QtQuick
import ".."
import Quickshell
import Quickshell.Wayland
import "../../modules"
import "../../motion"

// Floating top-right notification toast stack, always above all windows.
// Borderless pill-shaped cards with tinted circular icon badges, stacked
// vertically below one another.
PanelWindow {
    id: notifWin
    required property var root
    required property var targetScreen

    screen: targetScreen
    color: "transparent"

    anchors {
        top: true
        bottom: true
        right: true
    }
    margins {
        top: root.barPosition === "top"
            ? (root.v2BarHeight + (root.isBarNotch ? 10 : 14))
            : 14
        right: 14
    }

    readonly property int cardWidth: 348
    readonly property var toastList: (root && root.notifToastList) ? root.notifToastList : []

    implicitWidth: cardWidth + 16

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region { item: notifStackColumn }

    visible: toastModel.count > 0

    ListModel { id: toastModel }

    onToastListChanged: syncToastModel()
    Component.onCompleted: syncToastModel()

    function syncToastModel() {
        var src = toastList || []
        var srcIds = {}
        for (var i = 0; i < src.length; i++) {
            if (src[i]) srcIds[String(src[i].id)] = true
        }
        // Remove items no longer in toastList
        for (var j = toastModel.count - 1; j >= 0; j--) {
            var existingId = String(toastModel.get(j).notifId)
            if (!srcIds[existingId]) {
                toastModel.remove(j)
            }
        }
        // Append or update items in order
        for (var k = 0; k < src.length; k++) {
            var item = src[k]
            if (!item) continue
            var sid = String(item.id)
            var foundIdx = -1
            for (var m = 0; m < toastModel.count; m++) {
                if (String(toastModel.get(m).notifId) === sid) {
                    foundIdx = m
                    break
                }
            }
            var entry = {
                notifId: Number(item.id || 0),
                app: String(item.app || "Notification"),
                summary: String(item.summary || ""),
                body: String(item.body || ""),
                icon: String(item.icon || "")
            }
            if (foundIdx === -1) {
                toastModel.append(entry)
            } else {
                toastModel.set(foundIdx, entry)
            }
        }
    }

    function formatTitleCase(str) {
        if (!str || typeof str !== "string") return ""
        return str.replace(/\w\S*/g, function(txt) {
            return txt.charAt(0).toUpperCase() + txt.substr(1).toLowerCase()
        })
    }

    function formatNotificationBody(str) {
        if (!str || typeof str !== "string") return ""
        var s = str.replace(/<a\b[^>]*>(.*?)<\/a>/gi, "$1")
                   .replace(/<br\s*\/?>/gi, " ")
                   .replace(/<[^>]*>/g, "")
                   .trim()
        if (s.length === 0) return ""
        if (s.length > 1 && s === s.toUpperCase()) {
            s = s.toLowerCase()
        }
        return s.charAt(0).toUpperCase() + s.slice(1)
    }

    function getNotifIcon(appName, iconHint) {
        var hint = (typeof iconHint === "string") ? iconHint.trim() : ""
        if (hint.length > 0 && /^[a-z0-9_]+$/.test(hint)) {
            var hl = hint.toLowerCase()
            if (hl !== "spotify" && hl !== "firefox" && hl !== "discord" && hl !== "telegram" && hl !== "whatsie" && hl !== "zen" && hl !== "kitty") {
                return hint
            }
        }
        var a = ((appName || "") + " " + hint).toLowerCase()
        if (a.indexOf("spotify") !== -1 || a.indexOf("music") !== -1) return "music_note"
        if (a.indexOf("screenshot") !== -1 || a.indexOf("capture") !== -1 || a.indexOf("action") !== -1 || a.indexOf("grim") !== -1) return "screenshot_monitor"
        if (a.indexOf("bluetooth") !== -1) return "bluetooth"
        if (a.indexOf("wifi") !== -1 || a.indexOf("network") !== -1) return "wifi"
        if (a.indexOf("battery") !== -1 || a.indexOf("power") !== -1) return "battery_charging_full"
        if (a.indexOf("volume") !== -1 || a.indexOf("audio") !== -1) return "volume_up"
        if (a.indexOf("terminal") !== -1 || a.indexOf("bash") !== -1 || a.indexOf("shell") !== -1 || a.indexOf("kitty") !== -1) return "terminal"
        if (a.indexOf("browser") !== -1 || a.indexOf("zen") !== -1 || a.indexOf("firefox") !== -1 || a.indexOf("chrome") !== -1) return "language"
        if (a.indexOf("whatsie") !== -1 || a.indexOf("whatsapp") !== -1 || a.indexOf("telegram") !== -1 || a.indexOf("signal") !== -1 || a.indexOf("discord") !== -1 || a.indexOf("slack") !== -1 || a.indexOf("chat") !== -1 || a.indexOf("message") !== -1 || a.indexOf("comment") !== -1) return "chat_bubble"
        if (a.indexOf("mail") !== -1) return "mail"
        if (a.indexOf("birthday") !== -1 || a.indexOf("cake") !== -1) return "cake"
        if (a.indexOf("task") !== -1) return "task_alt"
        if (a.indexOf("calendar") !== -1 || a.indexOf("event") !== -1 || a.indexOf("reminder") !== -1) return "alarm"
        if (a.indexOf("timer") !== -1 || a.indexOf("clock") !== -1) return "schedule"
        if (a.indexOf("build") !== -1 || a.indexOf("deploy") !== -1 || a.indexOf("update") !== -1 || a.indexOf("arch") !== -1 || a.indexOf("pacman") !== -1) return "settings"
        return "notifications"
    }

    function getNotifBadgeColor(appName, iconHint) {
        var a = ((appName || "") + " " + (iconHint || "")).toLowerCase()
        if (a.indexOf("whatsie") !== -1 || a.indexOf("whatsapp") !== -1 || a.indexOf("telegram") !== -1 || a.indexOf("signal") !== -1 || a.indexOf("discord") !== -1 || a.indexOf("slack") !== -1 || a.indexOf("chat") !== -1 || a.indexOf("message") !== -1 || a.indexOf("comment") !== -1) return root.color04
        if (a.indexOf("calendar") !== -1 || a.indexOf("event") !== -1 || a.indexOf("reminder") !== -1 || a.indexOf("timer") !== -1 || a.indexOf("clock") !== -1) return root.color03
        if (a.indexOf("build") !== -1 || a.indexOf("deploy") !== -1 || a.indexOf("update") !== -1 || a.indexOf("arch") !== -1 || a.indexOf("terminal") !== -1 || a.indexOf("kitty") !== -1) return root.color05
        if (a.indexOf("spotify") !== -1 || a.indexOf("music") !== -1 || a.indexOf("task") !== -1) return root.color02
        if (a.indexOf("battery") !== -1 || a.indexOf("power") !== -1 || a.indexOf("screenshot") !== -1 || a.indexOf("error") !== -1 || a.indexOf("warn") !== -1) return root.color01
        if (a.indexOf("mail") !== -1 || a.indexOf("wifi") !== -1 || a.indexOf("bluetooth") !== -1 || a.indexOf("browser") !== -1) return root.color06
        return root.seal
    }

    Column {
        id: notifStackColumn
        anchors.top: parent.top
        anchors.right: parent.right
        width: notifWin.cardWidth
        spacing: 8

        HoverHandler {
            id: stackHover
            onHoveredChanged: {
                if (notifWin.root) {
                    notifWin.root.notifToastHovered = hovered
                }
            }
        }

        Repeater {
            model: toastModel

            delegate: Rectangle {
                id: card
                required property int notifId
                required property string app
                required property string summary
                required property string body
                required property string icon
                required property int index

                readonly property string titleText: notifWin.formatTitleCase(summary !== "" ? summary : app)
                readonly property string bodyFormatted: notifWin.formatNotificationBody(body)
                readonly property string appFormatted: notifWin.formatTitleCase(app.replace(/[-_]/g, " "))
                readonly property string subtitleText: bodyFormatted !== ""
                    ? bodyFormatted
                    : ((app !== "" && app.toLowerCase() !== summary.toLowerCase()) ? appFormatted : "")
                readonly property bool hasSubtitle: subtitleText !== ""
                readonly property color badgeColor: notifWin.getNotifBadgeColor(app, icon)

                property real enterProgress: 0.0
                Component.onCompleted: enterProgress = 1.0
                Behavior on enterProgress {
                    SpringAnimation {
                        spring: Motion.spatialSpring
                        damping: Motion.spatialDamping
                        epsilon: 0.005
                    }
                }

                width: notifWin.cardWidth
                height: Math.max(58, textCol.implicitHeight + 22)
                radius: Math.min(30, height / 2)

                color: notifWin.root.barBg
                border.width: 0

                opacity: Math.max(0.0, Math.min(1.0, enterProgress))
                scale: cardMa.pressed ? 0.98 : (cardHov.hovered ? 1.012 : 1.0)
                Behavior on scale {
                    SpringAnimation {
                        spring: Motion.spatialFastSpring
                        damping: Motion.spatialFastDamping
                        epsilon: 0.005
                    }
                }

                transform: Translate {
                    x: (1.0 - card.enterProgress) * 32
                }

                // Subtle hover tint matching the bar's interactive fills
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    color: cardHov.hovered ? notifWin.root.fillIdle : "transparent"
                    Behavior on color { ColorAnimation { duration: 150 } }
                }

                HoverHandler { id: cardHov }

                MouseArea {
                    id: cardMa
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (notifWin.root) {
                            notifWin.root.invokeNotification(card.notifId, card.app)
                            notifWin.root.dismissNotifPeek(card.notifId)
                        }
                    }
                }

                Row {
                    id: cardRow
                    anchors.fill: parent
                    anchors.leftMargin: 11
                    anchors.rightMargin: 12
                    spacing: 12

                    // Borderless tinted circular icon badge
                    Rectangle {
                        id: iconBadge
                        width: 38
                        height: 38
                        radius: 19
                        anchors.verticalCenter: parent.verticalCenter
                        clip: true
                        color: Qt.rgba(card.badgeColor.r, card.badgeColor.g, card.badgeColor.b, notifWin.root.isLightMode ? 0.16 : 0.20)
                        border.width: 0

                        Image {
                            id: notifImg
                            anchors.fill: parent
                            anchors.margins: 6
                            visible: card.icon !== "" && (card.icon.startsWith("file://") || card.icon.startsWith("/"))
                            source: visible ? card.icon : ""
                            fillMode: Image.PreserveAspectFit
                            mipmap: true
                            smooth: true
                        }

                        IconText {
                            anchors.centerIn: parent
                            visible: !notifImg.visible
                            font.pixelSize: 18
                            color: card.badgeColor
                            text: notifWin.getNotifIcon(card.app, card.icon)
                        }
                    }

                    // Title + subtitle column
                    Column {
                        id: textCol
                        width: parent.width - iconBadge.width - closeBtn.width - cardRow.spacing * 2
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            width: parent.width
                            text: card.titleText
                            font.family: notifWin.root.barFont || "Plus Jakarta Sans"
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: notifWin.root.ink
                            elide: Text.ElideRight
                            maximumLineCount: card.hasSubtitle ? 1 : 2
                            wrapMode: Text.WordWrap
                        }

                        Text {
                            width: parent.width
                            visible: card.hasSubtitle
                            text: card.subtitleText
                            font.family: notifWin.root.barFont || "Plus Jakarta Sans"
                            font.pixelSize: 12
                            font.weight: Font.Normal
                            lineHeight: 1.2
                            color: Qt.rgba(notifWin.root.ink.r, notifWin.root.ink.g, notifWin.root.ink.b, 0.72)
                            linkColor: card.badgeColor
                            textFormat: Text.StyledText
                            elide: Text.ElideRight
                            maximumLineCount: 2
                            wrapMode: Text.WordWrap
                        }
                    }

                    // Individual dismiss button
                    Rectangle {
                        id: closeBtn
                        width: 24
                        height: 24
                        radius: 12
                        anchors.verticalCenter: parent.verticalCenter
                        color: closeHov.hovered ? notifWin.root.fillHover : "transparent"
                        Behavior on color { ColorAnimation { duration: 150 } }

                        IconText {
                            anchors.centerIn: parent
                            text: "close"
                            font.pixelSize: 13
                            color: Qt.rgba(notifWin.root.ink.r, notifWin.root.ink.g, notifWin.root.ink.b, closeHov.hovered ? 0.95 : 0.38)
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }

                        HoverHandler { id: closeHov }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (notifWin.root) {
                                    notifWin.root.dismissNotifPeek(card.notifId)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
