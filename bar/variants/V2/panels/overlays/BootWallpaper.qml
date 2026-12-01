import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick

// Displays the current still wallpaper immediately at startup while
// omarchy-shell is still initializing its plugins, then hands off cleanly once
// omarchy-background is mapped.
Item {
    id: bootRoot

    required property var root
    required property var screens

    property bool active: false
    property string imagePath: ""

    readonly property string bgLinkPath: (root && root.currentBackgroundPath)
        ? root.currentBackgroundPath
        : (Quickshell.env("HOME") + "/.local/state/omarchy/current/background")

    function isVideoPath(path) {
        return /\.(mp4|m4v|mov|webm|mkv|avi)$/i.test(String(path || ""))
    }

    Component.onCompleted: startupCheckProc.running = true

    Process {
        id: startupCheckProc
        command: [
            "bash", "-c",
            'if hyprctl layers 2>/dev/null | grep -q "namespace: omarchy-background"; then exit 0; fi; ' +
            'readlink -f "$1" 2>/dev/null || true',
            "check", bootRoot.bgLinkPath
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                var resolved = String(this.text || "").trim()
                if (!resolved || bootRoot.isVideoPath(resolved)) return
                bootRoot.imagePath = resolved
                bootRoot.active = true
            }
        }
    }

    Process {
        id: layerPollProc
        command: ["bash", "-c", "hyprctl layers 2>/dev/null | grep -q 'namespace: omarchy-background' && echo ready || true"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (String(this.text || "").trim() === "ready" && bootRoot.active) {
                    handoffTimer.start()
                }
            }
        }
    }

    Timer {
        id: pollTimer
        interval: 1000
        repeat: true
        running: bootRoot.active && !handoffTimer.running
        onTriggered: if (!layerPollProc.running) layerPollProc.running = true
    }

    // Give omarchy-background time to finish probing and decoding its frame
    // before tearing down the fallback layer underneath it.
    Timer {
        id: handoffTimer
        interval: 2500
        repeat: false
        onTriggered: {
            bootRoot.active = false
            bootRoot.imagePath = ""
        }
    }

    Variants {
        model: bootRoot.active ? bootRoot.screens : []

        delegate: Component {
            PanelWindow {
                id: bootWin
                required property var modelData

                screen: modelData
                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.namespace: "qs-boot-wallpaper"
                WlrLayershell.layer: WlrLayer.Background
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

                readonly property real dpr: screen ? screen.devicePixelRatio : 1

                Image {
                    anchors.fill: parent
                    source: bootRoot.imagePath ? ("file://" + bootRoot.imagePath) : ""
                    sourceSize.width: bootWin.width > 0 ? Math.ceil(bootWin.width * bootWin.dpr) : 0
                    sourceSize.height: bootWin.height > 0 ? Math.ceil(bootWin.height * bootWin.dpr) : 0
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    smooth: true
                }
            }
        }
    }
}
