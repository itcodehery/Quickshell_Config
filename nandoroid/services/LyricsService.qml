pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import "../core"

/**
 * Synced lyrics service powered by direct LRCLIB XMLHttpRequest + live
 * 250ms position interpolation (ported from bar/V2 MprisService).
 * Feeds FloatingLyrics, DesktopMediaWidget, StatusBar, and LockSurface.
 */
Singleton {
    id: root

    readonly property MprisPlayer activePlayer: MprisController.activePlayer
    readonly property bool isPlaying: MprisController.isPlaying

    // ── Public lyrics state ──────────────────────────────────────────
    property var lyricsLines: []
    property int activeIndex: -1
    property string status: "no_info" // "ok" | "loading" | "not_found" | "no_info"
    property bool desktopWidgetLyricsActive: false
    property var slots: []

    readonly property bool hasLyrics: status === "ok" && lyricsLines.length > 0 && lyricsTrackId !== "" && lyricsTrackId === currentTrackId
    readonly property bool isFetching: _isFetchingLyrics
    readonly property string currentLine: {
        if (!hasLyrics || activeIndex < 0 || activeIndex >= lyricsLines.length) return ""
        const l = lyricsLines[activeIndex]
        if (!l) return ""
        return (l.originalText || "").trim()
    }
    readonly property string prevLine: {
        if (!hasLyrics || activeIndex <= 0 || activeIndex - 1 >= lyricsLines.length) return ""
        return (lyricsLines[activeIndex - 1]?.originalText || "").trim()
    }
    readonly property string nextLine: {
        if (!hasLyrics || activeIndex + 1 < 0 || activeIndex + 1 >= lyricsLines.length) return ""
        return (lyricsLines[activeIndex + 1]?.originalText || "").trim()
    }

    property int contextLines: (Config.ready && Config.options.appearance.lyrics) ? Config.options.appearance.lyrics.contextLines : 3
    readonly property int before: contextLines
    readonly property int after: contextLines
    readonly property int total: before + after + 1

    // ── Internal fetch / cache / retry state ─────────────────────────
    readonly property int maxLyricsRetries: 4
    property string lyricsTrackId: ""
    property string _lastAttemptedTrackId: ""
    property int _lyricsFetchSeq: 0
    property bool _isFetchingLyrics: false
    property int _lyricsRetryCount: 0
    property var _lyricsCache: ({})

    // ── Live position tracking & 250ms interpolation ─────────────────
    property real curPos: 0
    property real curLen: 0
    property real _lastRead: -1

    readonly property string currentTrackId: {
        if (!activePlayer) return ""
        const t = (activePlayer.trackTitle || "").trim()
        const a = (activePlayer.trackArtist || "").trim()
        if (!t || t.toLowerCase() === "no media") return ""
        return t + "||" + a
    }

    function getEmptySlots(centerText) {
        let arr = []
        for (let i = 0; i < root.total; i++) {
            if (i === root.before && centerText) {
                arr.push({ originalText: centerText, romajiText: centerText })
            } else {
                arr.push({ originalText: "", romajiText: "" })
            }
        }
        return arr
    }

    function buildSlots(idx) {
        let result = []
        for (let i = 0; i < root.total; i++) {
            const lineIdx = idx - root.before + i
            if (lineIdx >= 0 && lineIdx < root.lyricsLines.length) {
                const l = root.lyricsLines[lineIdx]
                result.push({ originalText: l.originalText || "♪", romajiText: l.romajiText || l.originalText || "♪" })
            } else {
                result.push({ originalText: "", romajiText: "" })
            }
        }
        return result
    }

    function cleanTrackTitle(str) {
        if (!str) return ""
        return str.replace(/\s*[\(\[](feat\.|ft\.|remaster|live|official|deluxe|bonus|version|radio|edit|mono|stereo|anniversary).*?[\)\]]/gi, "")
                  .replace(/\s*-\s*(remaster|live|radio|deluxe|bonus|anniversary).*$/gi, "")
                  .trim()
    }

    function parseLrc(lrcText) {
        if (!lrcText || typeof lrcText !== "string") return []
        let parsed = []
        let offsetSec = 0
        const offsetMatch = /\[offset:\s*([+-]?\d+)\]/i.exec(lrcText)
        if (offsetMatch) {
            offsetSec = (parseFloat(offsetMatch[1]) || 0) / 1000.0
        }

        const lines = lrcText.split("\n")
        const tagRegex = /\[(\d{1,2}):(\d{2}(?:\.\d+)?)\]/g
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim()
            if (!line || /^\[[a-zA-Z]+:/.test(line)) continue
            let timestamps = []
            let match
            tagRegex.lastIndex = 0
            while ((match = tagRegex.exec(line)) !== null) {
                const m = parseFloat(match[1])
                const s = parseFloat(match[2])
                timestamps.push((m * 60) + s)
            }
            if (timestamps.length > 0) {
                const txt = line.replace(/\[\d{1,2}:\d{2}(?:\.\d+)?\]/g, "").trim()
                if (txt.length > 0) {
                    for (let t = 0; t < timestamps.length; t++) {
                        const adjustedTime = Math.max(0, timestamps[t] + offsetSec)
                        parsed.push({ time: adjustedTime, originalText: txt, romajiText: txt })
                    }
                }
            }
        }
        parsed.sort((a, b) => a.time - b.time)
        return parsed
    }

    function syncPositionNow() {
        if (!root.activePlayer) {
            curPos = 0
            curLen = 0
            return
        }
        const p = root.activePlayer.position || 0
        curLen = root.activePlayer.length || 0
        if (Math.abs(p - _lastRead) > 0.05) {
            curPos = p
            _lastRead = p
        } else if (root.isPlaying) {
            const cap = curLen > 0 ? curLen : p + 1e9
            curPos = Math.min(cap, curPos + 0.25)
        }
    }

    function syncLyricIndex() {
        if (!root.lyricsLines || root.lyricsLines.length === 0) {
            if (root.activeIndex !== -1) root.activeIndex = -1
            return
        }
        const pos = root.curPos
        let idx = -1
        for (let i = 0; i < root.lyricsLines.length; i++) {
            if (pos >= root.lyricsLines[i].time) {
                idx = i
            } else {
                break
            }
        }
        if (idx !== root.activeIndex) {
            root.activeIndex = idx
            root.slots = root.buildSlots(idx)
        }
    }

    function triggerLyricsRefresh() {
        const trackId = root.currentTrackId
        if (trackId === "") {
            root.lyricsLines = []
            root.activeIndex = -1
            root.lyricsTrackId = ""
            root._lastAttemptedTrackId = ""
            root._lyricsRetryCount = 0
            root._isFetchingLyrics = false
            root.status = "no_info"
            root.slots = root.getEmptySlots("No track playing")
            return
        }

        if (root._lyricsCache[trackId]) {
            root.lyricsTrackId = trackId
            root._lastAttemptedTrackId = trackId
            root.lyricsLines = root._lyricsCache[trackId]
            root.status = "ok"
            root.activeIndex = -2 // force slot rebuild
            root.syncPositionNow()
            root.syncLyricIndex()
            if (root.activeIndex === -1) root.slots = root.buildSlots(-1)
            root._lyricsRetryCount = 0
            root._isFetchingLyrics = false
            return
        }

        if (root._lastAttemptedTrackId !== trackId) {
            root.lyricsLines = []
            root.activeIndex = -1
            root.lyricsTrackId = ""
            root._lastAttemptedTrackId = trackId
            root._lyricsRetryCount = 0
            root._isFetchingLyrics = false
            root.status = "loading"
            root.slots = root.getEmptySlots("Preparing lyrics...")
        }
        fetchLyrics()
    }

    function ensureLoaded() {
        if (root.currentTrackId !== "" && root.lyricsTrackId !== root.currentTrackId && !root._isFetchingLyrics) {
            root._lyricsRetryCount = 0
            triggerLyricsRefresh()
        }
    }

    function restartLyrics() {
        root._lyricsRetryCount = 0
        root._isFetchingLyrics = false
        triggerLyricsRefresh()
    }

    function fetchLyrics() {
        const p = root.activePlayer
        const title = p ? (p.trackTitle || "").trim() : ""
        const artist = p ? (p.trackArtist || "").trim() : ""
        const album = p ? (p.trackAlbum || "").trim() : ""
        const rawLen = p ? (p.length || root.curLen || 0) : (root.curLen || 0)
        // Guard against any player reporting microseconds vs seconds
        const dur = Math.round(rawLen > 100000 ? rawLen / 1000000.0 : rawLen)
        const trackId = root.currentTrackId

        if (!p || title === "" || trackId === "") {
            root._isFetchingLyrics = false
            root.status = "no_info"
            root.slots = root.getEmptySlots("No track playing")
            return
        }

        if (root._lyricsCache[trackId]) {
            root.lyricsTrackId = trackId
            root.lyricsLines = root._lyricsCache[trackId]
            root.status = "ok"
            root.activeIndex = -2
            root.syncLyricIndex()
            if (root.activeIndex === -1) root.slots = root.buildSlots(-1)
            root._isFetchingLyrics = false
            return
        }

        if (root._isFetchingLyrics || root._lyricsRetryCount >= root.maxLyricsRetries) return
        root._lastAttemptedTrackId = trackId
        root._isFetchingLyrics = true
        root.status = "loading"
        if (root.slots.length === 0) root.slots = root.getEmptySlots("Preparing lyrics...")

        const seq = ++root._lyricsFetchSeq
        root._lyricsRetryCount++

        const cleaned = cleanTrackTitle(title)
        const targetTitle = cleaned !== "" ? cleaned : title

        function finish(success, parsed) {
            root._isFetchingLyrics = false
            if (seq !== root._lyricsFetchSeq || root.currentTrackId !== trackId) return
            if (success && parsed && parsed.length > 0) {
                root._lyricsCache[trackId] = parsed
                root.lyricsTrackId = trackId
                root.lyricsLines = parsed
                root.status = "ok"
                root.activeIndex = -2
                root.syncPositionNow()
                root.syncLyricIndex()
                if (root.activeIndex === -1) root.slots = root.buildSlots(-1)
            } else if (root._lyricsRetryCount >= root.maxLyricsRetries) {
                root.status = "not_found"
                root.slots = root.getEmptySlots("No lyrics found")
            }
        }

        function pickBestResult(resp) {
            if (!resp) return null
            if (!Array.isArray(resp) && resp.syncedLyrics) {
                return parseLrc(resp.syncedLyrics)
            }
            if (Array.isArray(resp) && resp.length > 0) {
                let candidates = []
                for (let i = 0; i < resp.length; i++) {
                    const item = resp[i]
                    if (item && item.syncedLyrics && typeof item.syncedLyrics === "string" && item.syncedLyrics.trim().length > 0) {
                        const diff = dur > 0 && item.duration ? Math.abs(item.duration - dur) : 9999
                        candidates.push({ item: item, diff: diff })
                    }
                }
                if (candidates.length === 0) return null
                candidates.sort((a, b) => a.diff - b.diff)
                return parseLrc(candidates[0].item.syncedLyrics)
            }
            return null
        }

        function query(url, nextFallback) {
            let xhr = new XMLHttpRequest()
            xhr.open("GET", url, true)
            xhr.setRequestHeader("User-Agent", "Quickshell-Lyrics/2.0 (Linux)")
            xhr.timeout = 5000
            xhr.ontimeout = function() { if (nextFallback) nextFallback(); else finish(false, null) }
            xhr.onerror = function() { if (nextFallback) nextFallback(); else finish(false, null) }
            xhr.onreadystatechange = function() {
                if (xhr.readyState === XMLHttpRequest.DONE) {
                    if (seq !== root._lyricsFetchSeq || root.currentTrackId !== trackId) {
                        root._isFetchingLyrics = false
                        return
                    }
                    if (xhr.status === 200) {
                        try {
                            const resp = JSON.parse(xhr.responseText)
                            const parsed = pickBestResult(resp)
                            if (parsed && parsed.length > 0) {
                                finish(true, parsed)
                                return
                            }
                        } catch (e) {}
                    }
                    if (nextFallback) nextFallback()
                    else finish(false, null)
                }
            }
            xhr.send()
        }

        const getUrl = (dur > 0 && artist !== "")
            ? ("https://lrclib.net/api/get?track_name=" + encodeURIComponent(targetTitle)
                + "&artist_name=" + encodeURIComponent(artist)
                + (album ? "&album_name=" + encodeURIComponent(album) : "")
                + "&duration=" + dur)
            : ""
        const searchUrl1 = artist !== ""
            ? ("https://lrclib.net/api/search?track_name=" + encodeURIComponent(targetTitle) + "&artist_name=" + encodeURIComponent(artist))
            : ""
        const searchUrl2 = "https://lrclib.net/api/search?q=" + encodeURIComponent((targetTitle + " " + artist).trim())

        if (getUrl !== "") {
            query(getUrl, () => {
                if (searchUrl1 !== "") query(searchUrl1, () => query(searchUrl2, null))
                else query(searchUrl2, null)
            })
        } else if (searchUrl1 !== "") {
            query(searchUrl1, () => query(searchUrl2, null))
        } else {
            query(searchUrl2, null)
        }
    }

    // ── Timers & Reactive Connections ────────────────────────────────
    Timer {
        id: syncTimer
        interval: 250
        repeat: true
        running: root.activePlayer !== null && root.isPlaying
        triggeredOnStart: true
        onTriggered: root.syncPositionNow()
    }

    Timer {
        id: lyricsPollTimer
        interval: root._lyricsRetryCount < 4 ? 3000 : 6000
        repeat: true
        running: root.activePlayer !== null
                 && root.currentTrackId !== ""
                 && root.lyricsTrackId !== root.currentTrackId
                 && root._lyricsRetryCount < root.maxLyricsRetries
        onTriggered: {
            if (!root._isFetchingLyrics) root.fetchLyrics()
        }
    }

    onCurPosChanged: syncLyricIndex()

    onIsPlayingChanged: {
        _lastRead = -1
        syncPositionNow()
        syncLyricIndex()
    }

    onActivePlayerChanged: {
        _lastRead = -1
        _lyricsTarget = root.activePlayer
        syncPositionNow()
        triggerLyricsRefresh()
    }

    onCurrentTrackIdChanged: {
        _lastRead = -1
        syncPositionNow()
        triggerLyricsRefresh()
    }

    property var _lyricsTarget: root.activePlayer
    on_LyricsTargetChanged: lyricsConn.target = _lyricsTarget
    Connections {
        id: lyricsConn
        ignoreUnknownSignals: true
        function onTrackTitleChanged() { root.triggerLyricsRefresh() }
        function onTrackArtistChanged() { root.triggerLyricsRefresh() }
        function onPositionChanged() {
            root._lastRead = -1
            root.syncPositionNow()
        }
    }

    Connections {
        target: MprisController
        ignoreUnknownSignals: true
        function onPositionChanged() {
            if (root.activePlayer) {
                const p = MprisController.position || 0
                if (Math.abs(p - root.curPos) > 1.2) {
                    root._lastRead = p
                    root.curPos = p
                }
            }
        }
    }

    Connections {
        target: Config.ready && Config.options.appearance.lyrics ? Config.options.appearance.lyrics : null
        function onContextLinesChanged() {
            if (root.status === "ok") {
                root.slots = root.buildSlots(root.activeIndex)
            } else if (root.status === "loading") {
                root.slots = root.getEmptySlots("Preparing lyrics...")
            } else if (root.status === "not_found") {
                root.slots = root.getEmptySlots("No lyrics found")
            } else if (root.status === "no_info") {
                root.slots = root.getEmptySlots("No track playing")
            } else {
                root.slots = root.getEmptySlots("")
            }
        }
    }

    Component.onCompleted: {
        syncPositionNow()
        triggerLyricsRefresh()
    }
}
