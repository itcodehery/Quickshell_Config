pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

/**
 * ProjectService - Multi-monitor projection modes backed by ~/.config/quickshell/bin/qs-project-ctl.
 * Supports Windows-style modes: pc (PC screen only), mirror (Duplicate), extend (Extend), second (Second screen only).
 */
Singleton {
    id: root

    readonly property string ctlScript: Quickshell.env("HOME") + "/.config/quickshell/bin/qs-project-ctl"

    property string mode: "extend"
    property bool hasExternal: false
    property string internalName: ""
    property string externalName: ""
    property bool busy: false

    readonly property string shortLabel: {
        switch (mode) {
            case "pc": return "PC only";
            case "mirror": return "Duplicate";
            case "second": return "Second only";
            default: return "Extend";
        }
    }

    readonly property string fullLabel: {
        switch (mode) {
            case "pc": return "PC screen only";
            case "mirror": return "Duplicate (Mirror)";
            case "second": return "Second screen only";
            default: return "Extend";
        }
    }

    readonly property string icon: {
        switch (mode) {
            case "pc": return "laptop_chromebook";
            case "mirror": return "filter_none";
            case "second": return "connected_tv";
            default: return "splitscreen";
        }
    }

    readonly property string displaySummary: {
        if (hasExternal && externalName !== "") {
            return (internalName !== "" ? internalName + " + " : "") + externalName;
        }
        return internalName !== "" ? (internalName + " · No external display") : "Single display";
    }

    function _applyStatusJson(raw) {
        const txt = String(raw || "").trim();
        if (txt === "") return;
        try {
            const data = JSON.parse(txt);
            if (data.mode) root.mode = data.mode;
            root.hasExternal = !!data.has_external;
            root.internalName = data.internal || "";
            root.externalName = data.external || "";
        } catch (e) {
            console.warn("[ProjectService] Failed to parse status JSON:", e);
        }
    }

    function refresh() {
        statusProc.running = false;
        statusProc.running = true;
    }

    function setMode(targetMode) {
        if (!targetMode || root.busy) return;
        if (targetMode === "second" && !root.hasExternal) return;
        root.busy = true;
        actionProc.command = [root.ctlScript, "set", targetMode];
        actionProc.running = false;
        actionProc.running = true;
    }

    function cycle() {
        if (root.busy) return;
        root.busy = true;
        actionProc.command = [root.ctlScript, "cycle"];
        actionProc.running = false;
        actionProc.running = true;
    }

    Process {
        id: statusProc
        command: [root.ctlScript, "status"]
        stdout: StdioCollector {
            onStreamFinished: root._applyStatusJson(this.text)
        }
    }

    Process {
        id: actionProc
        command: [root.ctlScript, "status"]
        stdout: StdioCollector {
            onStreamFinished: root._applyStatusJson(this.text)
        }
        onExited: {
            root.busy = false;
            // Follow-up refresh once Hyprland finishes monitor reload
            settleTimer.restart();
        }
    }

    Timer {
        id: settleTimer
        interval: 400
        repeat: false
        onTriggered: root.refresh()
    }

    // Re-check when displays are connected/disconnected
    Connections {
        target: Quickshell
        function onScreensChanged() {
            settleTimer.restart();
        }
    }

    Component.onCompleted: refresh()
}
