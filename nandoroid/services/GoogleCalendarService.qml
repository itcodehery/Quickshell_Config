pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import "../core"

/**
 * Read-only Google Calendar & Google Tasks integration service.
 *
 * Syncs via scripts/google_calendar_sync.py using:
 *   - Credentials: ~/.config/quickshell/google_calendar_credentials.json
 *   - OAuth token: ~/.local/state/quickshell_google_calendar_token.json
 *   - Cache:       ~/.local/state/quickshell_google_calendar.json
 */
Singleton {
    id: root

    readonly property string cachePath: Quickshell.env("HOME") + "/.local/state/quickshell_google_calendar.json"
    readonly property string syncScript: Quickshell.shellPath("scripts") + "/google_calendar_sync.py"

    property var eventsByDate: ({})
    property var events: []
    property string status: "unknown" // "ok" | "needs_auth" | "needs_credentials" | "error" | "unknown"
    property string error: ""
    property string lastSync: ""
    property bool syncing: false
    property double lastSyncMs: 0

    signal synced()

    function kindIcon(kind, done) {
        if (kind === "birthday") return "cake";
        if (kind === "task") return done ? "task_alt" : "radio_button_unchecked";
        if (kind === "ooo") return "beach_access";
        if (kind === "focus") return "psychology";
        if (kind === "holiday") return "celebration";
        return "event";
    }

    function kindLabel(kind) {
        if (kind === "birthday") return I18nService.tr("Birthday");
        if (kind === "task") return I18nService.tr("Task");
        if (kind === "ooo") return I18nService.tr("OOO");
        if (kind === "focus") return I18nService.tr("Focus");
        if (kind === "holiday") return I18nService.tr("Holiday");
        return "";
    }

    function kindAccentColor(item) {
        const k = item && item.kind ? item.kind : "event";
        if (k === "birthday") return "#f06292";
        if (k === "task") return "#34a853";
        if (k === "ooo") return "#fbbc04";
        if (k === "focus") return "#a142f4";
        if (k === "holiday") return "#24c1e0";
        return (item && item.color) ? item.color : "#4285f4";
    }

    function getEventsForDate(dateStr) {
        if (!dateStr || !root.eventsByDate) return [];
        const list = root.eventsByDate[dateStr];
        return Array.isArray(list) ? list : [];
    }

    function hasEventsOn(dateStr) {
        if (!dateStr || !root.eventsByDate) return false;
        const list = root.eventsByDate[dateStr];
        return Array.isArray(list) && list.length > 0;
    }

    function openEvent(htmlLink) {
        if (htmlLink && String(htmlLink).trim() !== "") {
            Qt.openUrlExternally(htmlLink);
        }
    }

    function sync(force) {
        if (syncProc.running || authProc.running) return;
        const nowMs = Date.now();
        if (!force && root.lastSyncMs > 0 && (nowMs - root.lastSyncMs) < 5 * 60 * 1000) return;
        root.syncing = true;
        syncProc.running = true;
    }

    function connect() {
        if (syncProc.running || authProc.running) return;
        root.syncing = true;
        authProc.running = true;
    }

    function _parseCache() {
        try {
            const txt = cacheFile.text().trim();
            if (!txt) {
                root.eventsByDate = {};
                root.events = [];
                root.status = "unknown";
                root.error = "";
                return;
            }
            const parsed = JSON.parse(txt);
            const rawByDate = (parsed && typeof parsed.byDate === "object" && parsed.byDate !== null)
                ? parsed.byDate
                : {};

            const normByDate = {};
            const flat = [];
            const dateKeys = Object.keys(rawByDate).sort();

            for (let di = 0; di < dateKeys.length; di++) {
                const dateStr = dateKeys[di];
                const rawList = rawByDate[dateStr];
                if (!Array.isArray(rawList) || rawList.length === 0) continue;

                const dayList = [];
                for (let i = 0; i < rawList.length; i++) {
                    const item = rawList[i];
                    if (!item) continue;
                    const kind = item.kind || "event";
                    const allDay = Boolean(item.allDay) || !item.startTime;
                    const location = item.location || "";
                    const calName = item.calendarName || "";
                    const desc = location || (kind !== "birthday" ? calName : "");
                    const normalized = {
                        id: (item.id || ("gcal_" + i)) + "_" + dateStr,
                        googleId: item.id || "",
                        _isGoogle: true,
                        kind: kind,
                        title: item.title || "(No title)",
                        description: desc,
                        location: location,
                        calendarName: calName,
                        color: item.color || "#4285f4",
                        allDay: allDay,
                        date: dateStr,
                        endDate: "",
                        time: allDay ? "" : (item.startTime || ""),
                        endTime: allDay ? "" : (item.endTime || ""),
                        recurrence: "once",
                        done: Boolean(item.done),
                        htmlLink: item.htmlLink || "",
                        focus: kind === "focus"
                    };
                    dayList.push(normalized);
                    flat.push(normalized);
                }
                if (dayList.length > 0) {
                    normByDate[dateStr] = dayList;
                }
            }

            root.eventsByDate = normByDate;
            root.events = flat;
            root.status = parsed.status || "unknown";
            root.error = parsed.error || "";
            root.lastSync = parsed.lastSync || "";
            root.synced();
        } catch (e) {
            console.warn("GoogleCalendarService: failed to parse cache:", e);
            root.eventsByDate = {};
            root.events = [];
        }
    }

    FileView {
        id: cacheFile
        path: root.cachePath
        watchChanges: true
        printErrors: false
        onLoaded: root._parseCache()
        onFileChanged: reload()
    }

    Process {
        id: syncProc
        command: ["python3", root.syncScript, "--sync"]
        onExited: {
            root.syncing = false;
            root.lastSyncMs = Date.now();
            cacheFile.reload();
        }
    }

    Process {
        id: authProc
        command: ["python3", root.syncScript, "--auth"]
        onExited: {
            root.syncing = false;
            root.lastSyncMs = Date.now();
            cacheFile.reload();
        }
    }

    Process {
        id: bootNotifProc
        command: ["python3", root.syncScript, "--notify-today"]
        onExited: {
            root.lastSyncMs = Date.now();
            cacheFile.reload();
        }
    }

    // Startup today's calendar & tasks notification + initial sync (once per boot)
    Timer {
        id: bootSyncTimer
        interval: 6000
        repeat: false
        running: true
        onTriggered: {
            if (!syncProc.running && !authProc.running) {
                bootNotifProc.running = true;
            }
        }
    }

    // Periodic background sync (every 15 minutes)
    Timer {
        id: periodicSyncTimer
        interval: 15 * 60 * 1000
        repeat: true
        running: true
        onTriggered: root.sync(true)
    }

    Connections {
        target: GlobalStates
        function onDashboardOpenChanged() {
            if (GlobalStates.dashboardOpen) {
                cacheFile.reload();
                root.sync(false);
            }
        }
    }

    IpcHandler {
        target: "gcal"
        function sync(): void {
            root.sync(true);
        }
        function auth(): void {
            root.connect();
        }
    }
}
