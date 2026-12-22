pragma Singleton
pragma ComponentBehavior: Bound

import "../core"
import "../core/functions" as Functions
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Integrates NAnDoroid Shell with the Omarchy theme system.
 *
 * Watches Omarchy's active theme state (~/.local/state/omarchy/current or
 * legacy ~/.config/omarchy/current), parses theme/colors.toml, derives a
 * full Material 3 palette (dark or light with contrast-checked foregrounds),
 * applies it live to Appearance.m3colors / Appearance.lockM3colors, and
 * persists it to Directories.generatedMaterialThemePath.
 */
Singleton {
    id: root

    readonly property bool enabled: Config.ready && Config.options.appearance && Config.options.appearance.background
        ? (Config.options.appearance.background.omarchyTheme !== false)
        : true

    property string omarchyCurrentRoot: Quickshell.env("HOME") + "/.local/state/omarchy/current"
    property bool rootResolved: false
    property string currentThemeName: ""
    property string currentWallpaperPath: ""
    property bool active: enabled && rootResolved && currentThemeName !== ""
    property var availableThemes: []
    property bool loadingThemes: false
    property string applyingTheme: ""
    property var availableWallpapers: []
    property bool loadingWallpapers: false
    property string applyingWallpaper: ""

    property bool _hasInitialTheme: false
    property bool _hasInitialWallpaper: false
    property double _lastThemeSwitchTime: 0
    property string _lastVisualWallpaperPath: ""

    signal themeReloaded()
    signal themeSwitchVisual(var themeData)
    signal wallpaperSwitchVisual(string path, string themeName)

    readonly property string themeScannerScript: Quickshell.shellPath("scripts") + "/omarchy_themes.py"

    function refreshThemes() {
        loadingThemes = true;
        themeListProc.running = false;
        themeListProc.running = true;
    }

    function _findThemeMeta(slug) {
        const list = root.availableThemes || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i].slug === slug) return list[i];
        }
        const pretty = String(slug || "").split(/[-_]+/).filter(Boolean).map(p => p.charAt(0).toUpperCase() + p.slice(1)).join(" ");
        return {
            slug: slug,
            name: pretty || slug,
            bg: Appearance.m3colors ? Appearance.m3colors.m3surface : "#181715",
            accent: Appearance.colors ? Appearance.colors.colPrimary : "#de7e3b",
            secondary: Appearance.colors ? Appearance.colors.colSecondary : "#888888",
            isDark: true,
            preview: ""
        };
    }

    function applyOmarchyTheme(slug) {
        if (!slug || slug === "") return;
        if (Config.ready && Config.options.appearance && Config.options.appearance.background) {
            if (!Config.options.appearance.background.omarchyTheme) {
                Config.options.appearance.background.omarchyTheme = true;
            }
        }
        applyingTheme = slug;
        _lastThemeSwitchTime = Date.now();
        applyClearTimer.restart();
        themeSwitchVisual(_findThemeMeta(slug));
        Quickshell.execDetached(["omarchy-theme-set", slug]);
    }

    function refreshWallpapers() {
        loadingWallpapers = true;
        wallpaperListProc.running = false;
        wallpaperListProc.running = true;
    }

    function applyOmarchyWallpaper(path) {
        if (!path || path === "") return;
        const cleanPath = String(path).replace(/^file:\/\//, "");
        applyingWallpaper = cleanPath;
        _lastVisualWallpaperPath = cleanPath;
        applyWallpaperClearTimer.restart();
        wallpaperSwitchVisual("file://" + cleanPath, root.currentThemeName);
        Quickshell.execDetached(["omarchy-theme-bg-set", cleanPath]);
    }

    readonly property string themeGenerationPath: omarchyCurrentRoot + "/theme.generation"
    readonly property string themeNamePath: omarchyCurrentRoot + "/theme.name"
    readonly property string colorsPath: omarchyCurrentRoot + "/theme/colors.toml"
    readonly property string backgroundLinkPath: omarchyCurrentRoot + "/background"

    function refreshBackground() {
        backgroundReader.running = false;
        backgroundReader.running = true;
    }

    function reload() {
        if (!root.enabled) return;
        if (!root.rootResolved) {
            rootProbe.running = false;
            rootProbe.running = true;
            return;
        }
        reloadDebounce.restart();
    }

    // ── Color Math Helpers ──

    function _validHex(value) {
        return typeof value === "string" && /^#[0-9A-Fa-f]{6}$/.test(value.trim());
    }

    function _parseHex(hex) {
        const s = String(hex || "").trim().replace(/^#/, "");
        if (s.length !== 6) return { r: 0, g: 0, b: 0 };
        return {
            r: parseInt(s.slice(0, 2), 16),
            g: parseInt(s.slice(2, 4), 16),
            b: parseInt(s.slice(4, 6), 16)
        };
    }

    function _clamp255(n) {
        return Math.max(0, Math.min(255, Math.round(n)));
    }

    function _toHex(r, g, b) {
        const h = (n) => _clamp255(n).toString(16).padStart(2, "0");
        return "#" + h(r) + h(g) + h(b);
    }

    function _mix(hexA, hexB, weightA) {
        const a = _parseHex(hexA);
        const b = _parseHex(hexB);
        const w = Math.max(0, Math.min(1, weightA));
        return _toHex(
            a.r * w + b.r * (1 - w),
            a.g * w + b.g * (1 - w),
            a.b * w + b.b * (1 - w)
        );
    }

    function _luminance(hex) {
        const c = _parseHex(hex);
        const lin = (v) => {
            const s = v / 255.0;
            return s <= 0.03928 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
        };
        return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    }

    function _contrastRatio(hexA, hexB) {
        const l1 = _luminance(hexA);
        const l2 = _luminance(hexB);
        const hi = Math.max(l1, l2);
        const lo = Math.min(l1, l2);
        return (hi + 0.05) / (lo + 0.05);
    }

    function _colorDistance(hexA, hexB) {
        const a = _parseHex(hexA);
        const b = _parseHex(hexB);
        const dr = a.r - b.r;
        const dg = a.g - b.g;
        const db = a.b - b.b;
        return Math.sqrt(dr * dr + dg * dg + db * db);
    }

    function _saturation(hex) {
        const c = _parseHex(hex);
        const r = c.r / 255.0, g = c.g / 255.0, b = c.b / 255.0;
        const max = Math.max(r, g, b), min = Math.min(r, g, b);
        if (max === 0) return 0;
        return (max - min) / max;
    }

    function _bestOnColor(bgHex, darkCandidate, lightCandidate) {
        const darkC = _contrastRatio(bgHex, darkCandidate);
        const lightC = _contrastRatio(bgHex, lightCandidate);
        if (Math.max(darkC, lightC) >= 4.5) {
            return darkC >= lightC ? darkCandidate : lightCandidate;
        }
        const pureDark = "#111111";
        const pureLight = "#ffffff";
        return _contrastRatio(bgHex, pureDark) >= _contrastRatio(bgHex, pureLight) ? pureDark : pureLight;
    }

    function _ensureContrast(fgHex, bgHex, minRatio, fallbackDark, fallbackLight) {
        if (_contrastRatio(fgHex, bgHex) >= minRatio) return fgHex;
        const target = _luminance(bgHex) < 0.5 ? fallbackLight : fallbackDark;
        for (let step = 1; step <= 8; step++) {
            const candidate = _mix(target, fgHex, step / 8.0);
            if (_contrastRatio(candidate, bgHex) >= minRatio) return candidate;
        }
        return _bestOnColor(bgHex, fallbackDark, fallbackLight);
    }

    // ── TOML Parser & Material 3 Palette Derivation ──

    function parseColorsToml(raw) {
        const out = {};
        const lines = String(raw || "").split("\n");
        const kvRe = /^\s*([A-Za-z0-9_-]+)\s*=\s*(?:"([^"]+)"|'([^']+)'|([^\s#]+))/;
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line || line.startsWith("#")) continue;
            const m = line.match(kvRe);
            if (!m) continue;
            const key = m[1].toLowerCase();
            const val = (m[2] || m[3] || m[4] || "").trim();
            out[key] = val;
        }
        return out;
    }

    function _pick(raw, keys, fallback) {
        for (let i = 0; i < keys.length; i++) {
            const val = raw[keys[i]];
            if (_validHex(val)) return val.toLowerCase();
        }
        return fallback;
    }

    function buildM3Palette(raw) {
        const bg = _pick(raw, ["background", "color0", "bg"], "#181715");
        const fg = _pick(raw, ["foreground", "color7", "fg"], "#e8ded1");
        const isDark = raw.mode === "light"
            ? false
            : (raw.mode === "dark" ? true : _luminance(bg) < 0.45);

        const bgDark = _pick(raw, ["dark_background"], isDark ? _mix("#000000", bg, 0.18) : _mix("#000000", bg, 0.05));
        const bgDarker = _pick(raw, ["darker_background"], isDark ? _mix("#000000", bg, 0.32) : _mix("#000000", bg, 0.10));
        const bgLighter = _pick(raw, ["lighter_background"], isDark ? _mix(fg, bg, 0.08) : _mix("#000000", bg, 0.06));
        const selection = _pick(raw, ["selection"], isDark ? _mix(fg, bg, 0.16) : _mix(fg, bg, 0.12));
        const muted = _pick(raw, ["muted", "color8", "dark_foreground"], _mix(fg, bg, 0.45));

        const fgBright = _pick(raw, ["bright_foreground", "color15", "bright_fg"], isDark ? _mix("#ffffff", fg, 0.35) : fg);
        const fgLight = _pick(raw, ["light_foreground", "light_fg"], _mix(fg, bg, 0.85));

        const red = _pick(raw, ["red", "color1"], "#d15842");
        const green = _pick(raw, ["green", "color2"], "#759c77");
        const yellow = _pick(raw, ["yellow", "color3"], "#dca85b");
        const blue = _pick(raw, ["blue", "color4"], "#55889e");
        const magenta = _pick(raw, ["magenta", "color5"], "#af6b80");
        const cyan = _pick(raw, ["cyan", "color6"], "#449dab");
        const orange = _pick(raw, ["orange"], yellow);

        const brightRed = _pick(raw, ["bright_red", "color9"], red);
        const brightGreen = _pick(raw, ["bright_green", "color10"], green);
        const brightYellow = _pick(raw, ["bright_yellow", "color11"], yellow);
        const brightBlue = _pick(raw, ["bright_blue", "color12"], blue);
        const brightMagenta = _pick(raw, ["bright_magenta", "color13"], magenta);
        const brightCyan = _pick(raw, ["bright_cyan", "color14"], cyan);

        const accentRaw = _pick(raw, ["accent", "blue", "color4"], blue);
        const primary = _ensureContrast(accentRaw, bg, 3.0, "#111111", "#ffffff");

        // Secondary: harmonious muted companion tinted with accent
        const secondarySeed = isDark
            ? _mix(primary, fgLight, 0.42)
            : _mix(primary, fg, 0.55);
        const secondary = _ensureContrast(secondarySeed, bg, 3.0, "#111111", "#ffffff");

        // Tertiary: pick the first distinct chromatic palette color from Omarchy
        const tertiaryPool = isDark
            ? [brightCyan, brightMagenta, brightBlue, orange, brightYellow, brightGreen, cyan, magenta, blue]
            : [cyan, magenta, blue, orange, yellow, green];
        let tertiarySeed = magenta;
        for (let i = 0; i < tertiaryPool.length; i++) {
            const c = tertiaryPool[i];
            if (_colorDistance(c, primary) >= 65 && _saturation(c) >= 0.18) {
                tertiarySeed = c;
                break;
            }
        }
        const tertiary = _ensureContrast(tertiarySeed, bg, 3.0, "#111111", "#ffffff");

        const error = _ensureContrast(isDark ? brightRed : red, bg, 3.0, "#4a0000", "#ffb4ab");
        const success = _ensureContrast(isDark ? brightGreen : green, bg, 3.0, "#003314", "#b5f0c0");

        // Surface elevation ladder
        let surfaceDim, surfaceBright;
        let containerLowest, containerLow, container, containerHigh, containerHighest;
        let surfaceVariant, onSurfaceVariant, outline, outlineVariant;

        if (isDark) {
            surfaceDim = bgDark;
            containerLowest = bgDarker;
            containerLow = _mix(bgLighter, bg, 0.45);
            container = bgLighter;
            containerHigh = _colorDistance(selection, bgLighter) >= 14
                ? _mix(selection, bgLighter, 0.55)
                : _mix(fg, bgLighter, 0.08);
            containerHighest = _colorDistance(selection, containerHigh) >= 10
                ? selection
                : _mix(fg, containerHigh, 0.10);
            surfaceBright = _mix(fg, containerHighest, 0.12);
            surfaceVariant = _mix(muted, container, 0.45);
            onSurfaceVariant = _ensureContrast(_mix(fgLight, muted, 0.72), containerHigh, 4.5, "#111111", fgBright);
            outline = _mix(muted, fg, 0.55);
            outlineVariant = _mix(muted, container, 0.55);
        } else {
            surfaceBright = _mix("#ffffff", bg, 0.65);
            containerLowest = "#ffffff";
            containerLow = _mix(bg, bgDark, 0.55);
            container = _colorDistance(bgDark, bg) >= 8 ? bgDark : _mix(fg, bg, 0.05);
            containerHigh = _colorDistance(bgDarker, container) >= 8 ? bgDarker : _mix(fg, container, 0.06);
            containerHighest = _colorDistance(selection, containerHigh) >= 8 ? selection : _mix(fg, containerHigh, 0.08);
            surfaceDim = containerHigh;
            surfaceVariant = containerHighest;
            onSurfaceVariant = _ensureContrast(_mix(fgLight, muted, 0.78), containerHigh, 4.5, fg, "#ffffff");
            outline = _mix(muted, fg, 0.55);
            outlineVariant = _mix(muted, bg, 0.55);
        }

        // Container colors & guaranteed contrasting "on" colors
        const primaryContainer = isDark
            ? _mix(primary, container, 0.28)
            : _mix(primary, "#ffffff", 0.20);
        const secondaryContainer = isDark
            ? _mix(secondary, containerHigh, 0.28)
            : _mix(secondary, "#ffffff", 0.18);
        const tertiaryContainer = isDark
            ? _mix(tertiary, container, 0.28)
            : _mix(tertiary, "#ffffff", 0.20);
        const errorContainer = isDark
            ? _mix(error, container, 0.30)
            : _mix(error, "#ffffff", 0.18);
        const successContainer = isDark
            ? _mix(success, container, 0.30)
            : _mix(success, "#ffffff", 0.18);

        const darkInk = isDark ? bgDarker : fg;
        const lightInk = isDark ? fgBright : "#ffffff";

        const onPrimary = _bestOnColor(primary, darkInk, lightInk);
        const onPrimaryContainer = _ensureContrast(
            isDark ? _mix(fgBright, primary, 0.65) : _mix(fg, primary, 0.70),
            primaryContainer, 4.5, darkInk, lightInk
        );
        const onSecondary = _bestOnColor(secondary, darkInk, lightInk);
        const onSecondaryContainer = _ensureContrast(
            isDark ? _mix(fgBright, secondary, 0.70) : _mix(fg, secondary, 0.70),
            secondaryContainer, 4.5, darkInk, lightInk
        );
        const onTertiary = _bestOnColor(tertiary, darkInk, lightInk);
        const onTertiaryContainer = _ensureContrast(
            isDark ? _mix(fgBright, tertiary, 0.65) : _mix(fg, tertiary, 0.70),
            tertiaryContainer, 4.5, darkInk, lightInk
        );
        const onError = _bestOnColor(error, darkInk, lightInk);
        const onErrorContainer = _ensureContrast(
            isDark ? _mix(fgBright, error, 0.65) : _mix(fg, error, 0.70),
            errorContainer, 4.5, darkInk, lightInk
        );
        const onSuccess = _bestOnColor(success, darkInk, lightInk);
        const onSuccessContainer = _ensureContrast(
            isDark ? _mix(fgBright, success, 0.65) : _mix(fg, success, 0.70),
            successContainer, 4.5, darkInk, lightInk
        );

        const inverseSurface = fg;
        const inverseOnSurface = _bestOnColor(inverseSurface, bgDarker, "#ffffff");
        const inversePrimary = isDark ? _mix(primary, "#000000", 0.65) : _mix(primary, "#ffffff", 0.60);

        const primaryFixed = _mix(primary, "#ffffff", 0.75);
        const primaryFixedDim = primary;
        const secondaryFixed = _mix(secondary, "#ffffff", 0.75);
        const secondaryFixedDim = secondary;
        const tertiaryFixed = _mix(tertiary, "#ffffff", 0.75);
        const tertiaryFixedDim = tertiary;

        return {
            background: bg,
            surface: bg,
            surface_dim: surfaceDim,
            surface_bright: surfaceBright,
            surface_container_lowest: containerLowest,
            surface_container_low: containerLow,
            surface_container: container,
            surface_container_high: containerHigh,
            surface_container_highest: containerHighest,
            surface_variant: surfaceVariant,
            surface_tint: primary,
            on_background: fg,
            on_surface: fg,
            on_surface_variant: onSurfaceVariant,
            inverse_surface: inverseSurface,
            inverse_on_surface: inverseOnSurface,
            outline: outline,
            outline_variant: outlineVariant,
            shadow: "#000000",
            scrim: "#000000",

            primary: primary,
            on_primary: onPrimary,
            primary_container: primaryContainer,
            on_primary_container: onPrimaryContainer,
            inverse_primary: inversePrimary,
            primary_fixed: primaryFixed,
            primary_fixed_dim: primaryFixedDim,
            on_primary_fixed: _bestOnColor(primaryFixed, "#111111", "#ffffff"),
            on_primary_fixed_variant: _bestOnColor(primaryFixedDim, "#111111", "#ffffff"),

            secondary: secondary,
            on_secondary: onSecondary,
            secondary_container: secondaryContainer,
            on_secondary_container: onSecondaryContainer,
            secondary_fixed: secondaryFixed,
            secondary_fixed_dim: secondaryFixedDim,
            on_secondary_fixed: _bestOnColor(secondaryFixed, "#111111", "#ffffff"),
            on_secondary_fixed_variant: _bestOnColor(secondaryFixedDim, "#111111", "#ffffff"),

            tertiary: tertiary,
            on_tertiary: onTertiary,
            tertiary_container: tertiaryContainer,
            on_tertiary_container: onTertiaryContainer,
            tertiary_fixed: tertiaryFixed,
            tertiary_fixed_dim: tertiaryFixedDim,
            on_tertiary_fixed: _bestOnColor(tertiaryFixed, "#111111", "#ffffff"),
            on_tertiary_fixed_variant: _bestOnColor(tertiaryFixedDim, "#111111", "#ffffff"),

            error: error,
            on_error: onError,
            error_container: errorContainer,
            on_error_container: onErrorContainer,

            success: success,
            on_success: onSuccess,
            success_container: successContainer,
            on_success_container: onSuccessContainer,

            // Base16 tokens
            base00: bg,
            base01: containerLow,
            base02: container,
            base03: muted,
            base04: onSurfaceVariant,
            base05: fg,
            base06: fgLight,
            base07: fgBright,
            base08: red,
            base09: orange,
            base0a: yellow,
            base0b: green,
            base0c: cyan,
            base0d: blue,
            base0e: magenta,
            base0f: primary,

            name: root.currentThemeName || "Omarchy",
            isDark: isDark,
            source_color: primary
        };
    }

    function applyParsedColors(rawText) {
        if (!root.enabled) return;
        const parsed = parseColorsToml(rawText);
        if (!parsed.background && !parsed.color0 && !parsed.foreground && !parsed.color7) return;

        const m3 = buildM3Palette(parsed);
        const jsonText = JSON.stringify(m3, null, 2);

        // Apply immediately to both desktop & lockscreen palettes
        MaterialThemeLoader.applyColors(jsonText);

        // Sync darkmode config flag with Omarchy's active theme mode
        if (Config.ready && Config.options.appearance && Config.options.appearance.background) {
            if (Config.options.appearance.background.darkmode !== m3.isDark) {
                Config.options.appearance.background.darkmode = m3.isDark;
            }
        }

        // Persist to colors.json so MaterialThemeLoader's FileView & external tools stay synced
        const targetPath = Directories.generatedMaterialThemePath;
        Quickshell.execDetached([
            "sh", "-c",
            'mkdir -p "$(dirname "$2")" && tmp="${2}.tmp.$$" && printf "%s\n" "$1" > "$tmp" && mv -f "$tmp" "$2"',
            "sh", jsonText, targetPath
        ]);
    }

    // ── Omarchy Root Discovery & File Watchers ──

    Process {
        id: rootProbe
        command: [
            "bash", "-c",
            'state="$HOME/.local/state/omarchy/current"; legacy="$HOME/.config/omarchy/current"; ' +
            'if [ -d "$state/theme" ]; then printf "%s" "$state"; ' +
            'elif [ -d "$legacy/theme" ]; then printf "%s" "$legacy"; ' +
            'else printf "%s" "$state"; fi'
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const resolved = this.text.trim();
                if (resolved !== "") root.omarchyCurrentRoot = resolved;
                root.rootResolved = true;
                themeNameWatcher.reload();
                themeGenerationWatcher.reload();
                if (root.enabled) reloadDebounce.restart();
            }
        }
    }

    Timer {
        id: reloadDebounce
        interval: 60
        repeat: false
        onTriggered: {
            if (!root.enabled) return;
            colorsReader.running = false;
            colorsReader.running = true;
            root.refreshBackground();
            // omarchy-theme-set updates the background symlink slightly after
            // theme.name / theme.generation; re-read it once it settles.
            backgroundFollowupTimer.restart();
            root.themeReloaded();
        }
    }

    Timer {
        id: backgroundFollowupTimer
        interval: 650
        repeat: false
        onTriggered: {
            if (root.enabled) root.refreshBackground();
        }
    }

    // Omarchy bumps theme.generation on every theme swap (even re-applying same theme)
    FileView {
        id: themeGenerationWatcher
        path: root.themeGenerationPath
        watchChanges: root.rootResolved
        printErrors: false
        onLoaded: {
            if (root.enabled) reloadDebounce.restart();
        }
        onFileChanged: {
            reload();
            if (root.enabled) reloadDebounce.restart();
        }
    }

    // Omarchy writes theme.name immediately after the atomic theme dir swap
    FileView {
        id: themeNameWatcher
        path: root.themeNamePath
        watchChanges: root.rootResolved
        printErrors: false
        onLoaded: {
            const name = text().trim();
            if (name !== "") {
                const changed = root.currentThemeName !== "" && root.currentThemeName !== name;
                root.currentThemeName = name;
                if (root.applyingTheme === name) root.applyingTheme = "";
                if (changed && root._hasInitialTheme && (Date.now() - root._lastThemeSwitchTime) > 2500) {
                    root._lastThemeSwitchTime = Date.now();
                    root.themeSwitchVisual(root._findThemeMeta(name));
                }
                root._hasInitialTheme = true;
                root.refreshWallpapers();
            }
            if (root.enabled) reloadDebounce.restart();
        }
        onFileChanged: {
            reload();
            if (root.enabled) reloadDebounce.restart();
        }
    }

    // Read colors.toml via Process so directory swaps never stale an inotify watch
    Process {
        id: colorsReader
        command: ["cat", root.colorsPath]
        stdout: StdioCollector {
            onStreamFinished: {
                if (this.text.trim() !== "") {
                    root.applyParsedColors(this.text);
                }
            }
        }
    }

    // Resolve Omarchy's active background symlink so Lockscreen & previews stay synced
    Process {
        id: backgroundReader
        command: ["readlink", "-f", root.backgroundLinkPath]
        stdout: StdioCollector {
            onStreamFinished: {
                const resolved = this.text.trim();
                if (resolved === "") return;
                // Only sync static images (skip videos handled by OWE)
                const lower = resolved.toLowerCase();
                const isStaticImage = lower.endsWith(".jpg") || lower.endsWith(".jpeg")
                    || lower.endsWith(".png") || lower.endsWith(".webp") || lower.endsWith(".avif");
                if (isStaticImage) {
                    const targetUrl = "file://" + resolved;
                    const changed = root.currentWallpaperPath !== "" && root.currentWallpaperPath !== targetUrl;
                    root.currentWallpaperPath = targetUrl;
                    if (root.applyingWallpaper === resolved) root.applyingWallpaper = "";
                    if (changed && root._hasInitialWallpaper
                        && (Date.now() - root._lastThemeSwitchTime) > 2500
                        && root._lastVisualWallpaperPath !== resolved) {
                        root._lastVisualWallpaperPath = resolved;
                        root.wallpaperSwitchVisual(targetUrl, root.currentThemeName);
                    }
                    root._hasInitialWallpaper = true;
                    if (Config.ready && Config.options.appearance && Config.options.appearance.background) {
                        if (Config.options.appearance.background.wallpaperPath !== targetUrl) {
                            Config.options.appearance.background.wallpaperPath = targetUrl;
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: GlobalStates
        function onScreenLockedChanged() {
            if (GlobalStates.screenLocked && root.enabled) {
                root.refreshBackground();
            }
        }
    }

    Process {
        id: themeListProc
        command: ["python3", root.themeScannerScript]
        stdout: StdioCollector {
            onStreamFinished: {
                root.loadingThemes = false;
                try {
                    const parsed = JSON.parse(this.text);
                    if (Array.isArray(parsed)) root.availableThemes = parsed;
                } catch (e) {
                    console.warn("[OmarchyThemeService] Failed to parse theme list:", e);
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) root.loadingThemes = false;
        }
    }

    Timer {
        id: applyClearTimer
        interval: 8000
        repeat: false
        onTriggered: root.applyingTheme = ""
    }

    Timer {
        id: applyWallpaperClearTimer
        interval: 5000
        repeat: false
        onTriggered: root.applyingWallpaper = ""
    }

    Process {
        id: wallpaperListProc
        command: [
            "python3", "-c",
            "import json, os, re, sys\n" +
            "root_dir, theme_name = sys.argv[1], sys.argv[2]\n" +
            "exts = ('.jpg', '.jpeg', '.png', '.webp', '.avif', '.bmp', '.gif')\n" +
            "dirs = [\n" +
            "    os.path.expanduser(os.path.join('~/.config/omarchy/backgrounds', theme_name)) if theme_name else '',\n" +
            "    os.path.join(root_dir, 'theme', 'backgrounds'),\n" +
            "]\n" +
            "seen, out = set(), []\n" +
            "for d in dirs:\n" +
            "    if not d or not os.path.isdir(d): continue\n" +
            "    for entry in sorted(os.listdir(d)):\n" +
            "        if not entry.lower().endswith(exts): continue\n" +
            "        full = os.path.realpath(os.path.join(d, entry))\n" +
            "        if full in seen or not os.path.isfile(full): continue\n" +
            "        seen.add(full)\n" +
            "        stem = os.path.splitext(entry)[0]\n" +
            "        stem = re.sub(r'^\\d+[-_\\s]*', '', stem)\n" +
            "        label = ' '.join(p.capitalize() for p in re.split(r'[-_]+', stem) if p) or entry\n" +
            "        out.append({'name': label, 'file': entry, 'path': full, 'url': 'file://' + full})\n" +
            "print(json.dumps(out))\n",
            root.omarchyCurrentRoot,
            root.currentThemeName
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                root.loadingWallpapers = false;
                try {
                    const parsed = JSON.parse(this.text);
                    if (Array.isArray(parsed)) root.availableWallpapers = parsed;
                } catch (e) {
                    console.warn("[OmarchyThemeService] Failed to parse wallpaper list:", e);
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) root.loadingWallpapers = false;
        }
    }

    onEnabledChanged: {
        if (enabled) reload();
    }

    Component.onCompleted: {
        refreshThemes();
    }

    Connections {
        target: Config
        function onReadyChanged() {
            if (Config.ready && root.enabled) {
                root.reload();
            }
        }
    }
}
