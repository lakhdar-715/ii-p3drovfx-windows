pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

/**
 * Automatically reloads generated material colors.
 * It is necessary to run reapplyTheme() on startup because Singletons are lazily loaded.
 */
Singleton {
    id: root
    property string filePath: Directories.generatedMaterialThemePath
    property bool ready: false
    property bool _initialApplied: false
    property var activeColorAnimations: []

    readonly property var animatedColorRoles: ({
        m3background: true, m3onBackground: true, m3surface: true,
        m3surfaceContainerLow: true, m3surfaceContainer: true,
        m3surfaceContainerHigh: true, m3onSurface: true,
        m3onSurfaceVariant: true, m3outline: true, m3outlineVariant: true,
        m3primary: true, m3onPrimary: true, m3primaryContainer: true,
        m3onPrimaryContainer: true, m3secondary: true, m3onSecondary: true,
        m3secondaryContainer: true, m3onSecondaryContainer: true,
        m3tertiary: true, m3onTertiary: true, m3tertiaryContainer: true,
        m3onTertiaryContainer: true
    })

    readonly property var _intenseSurfaceRoles: [
        "m3background", "m3surface", "m3surfaceBright", "m3surfaceContainer",
        "m3surfaceContainerHigh", "m3surfaceContainerHighest",
        "m3surfaceContainerLow", "m3surfaceContainerLowest",
        "m3surfaceDim", "m3surfaceVariant"
    ]
    readonly property var _intenseAccentRoles: [
        "m3primary", "m3primaryContainer", "m3primaryFixed", "m3primaryFixedDim",
        "m3secondary", "m3secondaryContainer", "m3secondaryFixed", "m3secondaryFixedDim",
        "m3tertiary", "m3tertiaryContainer", "m3tertiaryFixed", "m3tertiaryFixedDim"
    ]

    function reapplyTheme() {
        themeFileView.reload()
        delayedFileRead.restart()
    }

    function stopColorAnimations() {
        for (const animation of root.activeColorAnimations) {
            animation.stop()
            animation.destroy()
        }
        root.activeColorAnimations = []
    }

    property int failedReads: 0
    property var generated: null
    property bool applying: false
    readonly property var styleScheme: StyleTheme.palette.scheme

    readonly property var _termKeys: ["term0", "term1", "term2", "term3", "term4", "term5", "term6", "term7",
        "term8", "term9", "term10", "term11", "term12", "term13", "term14", "term15"]
    property var _termDefaults: ({})

    Component.onCompleted: {
        for (const key of root._termKeys)
            root._termDefaults[key] = Appearance.m3colors[key]
    }

    onStyleSchemeChanged: {
        if (!root.applying && root.generated)
            root.applyGenerated(false)
    }

    Connections {
        target: Config.options?.appearance?.palette?.overrides?.dark ?? null
        function onPrimaryChanged() { if (!root.applying && root.generated) root.applyGenerated(true) }
        function onSecondaryChanged() { if (!root.applying && root.generated) root.applyGenerated(true) }
        function onTertiaryChanged() { if (!root.applying && root.generated) root.applyGenerated(true) }
        function onSurfaceChanged() { if (!root.applying && root.generated) root.applyGenerated(true) }
    }

    Connections {
        target: Config.options?.appearance?.palette?.overrides?.light ?? null
        function onPrimaryChanged() { if (!root.applying && root.generated) root.applyGenerated(true) }
        function onSecondaryChanged() { if (!root.applying && root.generated) root.applyGenerated(true) }
        function onTertiaryChanged() { if (!root.applying && root.generated) root.applyGenerated(true) }
        function onSurfaceChanged() { if (!root.applying && root.generated) root.applyGenerated(true) }
    }

    function updateDarkMode(json) {
        if (json && typeof json.darkmode === "boolean") {
            Appearance.m3colors.darkmode = json.darkmode
            return json.darkmode
        }
        const background = json?.background ?? json?.surface ?? Appearance.m3colors.m3background
        const isDark = background !== undefined && background !== null && background !== ""
            ? Qt.color(background).hslLightness < 0.5
            : Appearance.m3colors.darkmode
        Appearance.m3colors.darkmode = isDark
        return isDark
    }

    function _validHex(value) {
        const s = String(value ?? "").trim()
        if (!/^#?[0-9a-fA-F]{6}$/.test(s)) return ""
        return s.startsWith("#") ? s : `#${s}`
    }

    function applyColors(fileContent, animated = false) {
        if (!fileContent || fileContent.trim() === "") {
            if (root.failedReads++ < 20) {
                themeFileView.reload()
                delayedFileRead.restart()
            } else {
                root.ready = true
            }
            return
        }
        let json
        try {
            json = JSON.parse(fileContent)
        } catch (e) {
            if (root.failedReads++ < 20) {
                themeFileView.reload()
                delayedFileRead.restart()
            } else {
                root.ready = true
            }
            return
        }
        root.failedReads = 0
        root.applying = true
        root.generated = json
        root.applying = false
        root.applyGenerated(animated && root._initialApplied)
        root._initialApplied = true

        if (Platform.isWindows && json.primary)
            root.syncAccentColor(json.primary)
        root.ready = true
    }

    function _assignColor(m3Key, value, animate, animations) {
        if (Appearance.m3colors[m3Key] === undefined) return
        if (animate && root.animatedColorRoles[m3Key] === true
                && Appearance.m3colors[m3Key] != Qt.color(value)) {
            animations.push(Appearance.animation.elementMoveFast.colorAnimation.createObject(root, {
                target: Appearance.m3colors,
                property: m3Key,
                from: Appearance.m3colors[m3Key],
                to: value
            }))
        } else {
            Appearance.m3colors[m3Key] = value
        }
    }

    function applyGenerated(animated = false) {
        const json = root.generated
        if (!json) return
        root.applying = true
        root.stopColorAnimations()

        const skip = { "darkmode": true, "transparent": true }
        const resolved = {}
        for (const key in json) {
            if (!json.hasOwnProperty(key) || skip[key]) continue
            const camelCaseKey = key.replace(/_([a-z])/g, (g) => g[1].toUpperCase())
            resolved[`m3${camelCaseKey}`] = json[key]
        }

        let dark = root.updateDarkMode(json)

        // Pure QML/JS HSL chroma boost for `scheme-intense` (no Python dependency)
        if ((Config.options?.appearance?.palette?.type ?? "") === "scheme-intense") {
            const surfFactor = dark ? 2.4 : 2.8
            const surfMaxSat = dark ? 0.55 : 0.65
            const accFactor = dark ? 1.45 : 1.55
            const accMaxSat = 0.90
            for (const role of root._intenseSurfaceRoles) {
                if (resolved[role] !== undefined)
                    resolved[role] = ColorUtils.toHex(ColorUtils.boostChroma(resolved[role], surfFactor, surfMaxSat))
            }
            for (const role of root._intenseAccentRoles) {
                if (resolved[role] !== undefined)
                    resolved[role] = ColorUtils.toHex(ColorUtils.boostChroma(resolved[role], accFactor, accMaxSat))
            }
        }

        // Per-mode hand-picked key color overrides (surface first so accents follow it)
        const modeOverrides = Config.options?.appearance?.palette?.overrides?.[dark ? "dark" : "light"] ?? {}
        const surfaceOverride = root._validHex(modeOverrides.surface)
        if (surfaceOverride) {
            Object.assign(resolved, ColorUtils.deriveSurfaceLadder(surfaceOverride))
            dark = Qt.color(surfaceOverride).hslLightness < 0.5
            Appearance.m3colors.darkmode = dark
        }
        for (const role of ["primary", "secondary", "tertiary"]) {
            const hex = root._validHex(modeOverrides[role])
            if (hex)
                Object.assign(resolved, ColorUtils.deriveRoleFamily(role, hex, dark))
        }

        const hasNamedScheme = Platform.isWindows && (Config.options.appearance.palette.namedScheme ?? "") !== ""
        const animate = animated && Appearance.animationsEnabled && !hasNamedScheme
        const animations = []
        for (const m3Key in resolved) {
            root._assignColor(m3Key, resolved[m3Key], animate, animations)
        }
        root.activeColorAnimations = animations
        for (const animation of animations) animation.start()

        if (hasNamedScheme)
            ColorSchemes.applySecondaryOverride()

        const scheme = root.styleScheme ?? {}
        for (const key in scheme)
            Appearance.m3colors[key] = scheme[key]
        for (const key of root._termKeys)
            if (!(key in scheme) && root._termDefaults[key] !== undefined)
                Appearance.m3colors[key] = root._termDefaults[key]
        root.applying = false
        if (root.styleScheme !== scheme && !root.reapplied) {
            root.reapplied = true
            root.applyGenerated(false)
        }
        root.reapplied = false
    }

    property bool reapplied: false
    property string pendingAccentColor: ""

    function syncAccentColor(primary) {
        if (accentStartupDelay.waiting) {
            root.pendingAccentColor = primary
            return
        }
        if (WindowsNative.wallpaper)
            WindowsNative.wallpaper.setAccentColor(primary)
    }

    Timer {
        id: accentStartupDelay
        property bool waiting: Platform.isWindows
        running: Platform.isWindows
        interval: 10000
        onTriggered: {
            waiting = false
            const primary = root.pendingAccentColor
            root.pendingAccentColor = ""
            if (primary && WindowsNative.wallpaper)
                WindowsNative.wallpaper.setAccentColor(primary)
        }
    }

    function resetFilePathNextTime() {
        resetFilePathNextWallpaperChange.enabled = true
    }

    Connections {
        id: resetFilePathNextWallpaperChange
        enabled: false
        target: Config.options.background
        function onWallpaperPathChanged() {
            root.filePath = ""
            root.filePath = Directories.generatedMaterialThemePath
            resetFilePathNextWallpaperChange.enabled = false
        }
    }

    Timer {
        id: delayedFileRead
        interval: Config.options?.hacks?.arbitraryRaceConditionDelay ?? 100
        repeat: false
        running: false
        onTriggered: {
            root.applyColors(themeFileView.text(), true)
        }
    }

	FileView {
        id: themeFileView
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: true
        printErrors: !Platform.isWindows
        onFileChanged: {
            this.reload()
            delayedFileRead.start()
        }
        onLoadedChanged: {
            const fileContent = themeFileView.text()
            root.applyColors(fileContent, false)
        }
        onLoadFailed: {
            root.ready = true;
            root.resetFilePathNextTime();
        }
    }

    function toggleLightDark() {
        const currentlyDark = Appearance.m3colors.darkmode;
        Wallpapers.setMode(!currentlyDark);
    }

    GlobalShortcut {
        name: "toggleLightDark"
        description: "Toggles between dark theme and light theme"

        onPressed: {
            root.toggleLightDark();
        }
    }

    IpcHandler {
        target: "theme"

        function toggleLightDark(): void {
            root.toggleLightDark();
        }

        function reapplyTheme(): void {
            root.reapplyTheme();
        }
    }
}
