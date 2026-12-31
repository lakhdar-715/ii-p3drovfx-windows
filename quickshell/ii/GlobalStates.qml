import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
pragma Singleton
pragma ComponentBehavior: Bound

Singleton {
    id: root
    property bool barOpen: true
    property bool claudePanelOpen: false
    property bool colorPickerOpen: false
    property string colorPickerAction: "copy"
    property bool crosshairOpen: false
    property int dashboardPage: 0
    property string dashboardGroup: ""
    property bool desktopMenuOpen: false
    property var desktopMenuScreen: null
    property real desktopMenuX: 0
    property real desktopMenuY: 0
    property bool dropoverOpen: false
    property bool equalizerOpen: false
    property var dropoverScreen: null
    property real dropoverX: 0
    property real dropoverY: 0
    property bool sidebarLeftOpen: false
    readonly property bool sidebarLeftHasContent: Config.options.policies.ai !== 0
        || Config.options.policies.weeb !== 0
        || Config.options.sidebar.translator.enable
        || Config.options.sidebar.media.enable
    onSidebarLeftOpenChanged: if (sidebarLeftOpen && !sidebarLeftHasContent) sidebarLeftOpen = false
    property bool sidebarRightOpen: false
    property bool mediaControlsOpen: false
    property string mediaControlsAnchorScreen: ""
    property real mediaControlsAnchorX: -1
    property bool keybindsEditorOpen: false
    property bool nowPlayingShown: false
    property var nowPlayingSources: ({})
    signal nowPlayingSourceRequested()
    signal nowPlayingPositionRequested()
    property bool osdBrightnessOpen: false
    property bool osdVolumeOpen: false
    property bool oskOpen: false
    property bool overlayOpen: false
    property bool overviewOpen: false
    property bool regionSelectorOpen: false
    property bool searchOpen: false
    property bool screenLocked: false
    property bool screenLockContainsCharacters: false
    property bool screenUnlockFailed: false
    property bool screenTranslatorOpen: false
    property bool sessionOpen: false
    property bool superDown: false
    property bool superReleaseMightTrigger: true
    property bool spotlightOpen: false
    property string spotlightMode: ""
    property bool wallpaperSelectorOpen: false
    property string wallpaperSelectorTarget: "wallpaper"
    property bool welcomeScreenOpen: false
    property bool workspaceShowNumbers: false
    property bool barStyleEditorOpen: false
    property bool barCenterOnly: false
    property bool diSessionOpen: false
    property string osdIndicatorType: "volume"
    property var frameHover: ({})
    readonly property bool dynamicIslandEnabled: !Config.options.bar.vertical
        && Config.options.bar.layouts.middleLayout.includes("dynamicIsland")
    property var islandScreens: ({})
    readonly property bool islandsAllowed: root.dynamicIslandEnabled && root.barOpen && !root.screenLocked
        && !(Platform.isWindows && Config.options.windowsPort.nativeTaskbar)
    readonly property bool dynamicIslandActive: root.islandsAllowed && Object.keys(root.islandScreens).length > 0

    function setIslandShown(screenName, shown) {
        const next = Object.assign({}, root.islandScreens);
        const count = (next[screenName] ?? 0) + (shown ? 1 : -1);
        if (count > 0)
            next[screenName] = count;
        else
            delete next[screenName];
        root.islandScreens = next;
    }

    function islandShownOn(screenName) {
        return root.islandsAllowed && (root.islandScreens[screenName ?? ""] ?? 0) > 0;
    }

    property string nabyIslandScreen: ""
    property bool nabyIslandOsd: false
    property bool nabyIslandNotifications: false

    function nabyIslandTakes(kind, screenName) {
        if (root.nabyIslandScreen === "")
            return false;
        if (kind === "osd" ? !root.nabyIslandOsd : kind === "notifications" ? !root.nabyIslandNotifications : true)
            return false;
        return !screenName || screenName === root.nabyIslandScreen;
    }

    function setFrameHover(screenName, side, hovered) {
        const key = `${screenName}:${side}`;
        if ((root.frameHover[key] ?? false) === hovered)
            return;
        const next = Object.assign({}, root.frameHover);
        next[key] = hovered;
        root.frameHover = next;
    }

    function isFrameHovered(screenName, side) {
        return root.frameHover[`${screenName}:${side}`] ?? false;
    }

    property var barContentShown: ({})

    function setBarContentShown(screenName, shown) {
        const key = screenName ?? "";
        if ((root.barContentShown[key] ?? true) === shown)
            return;
        const next = Object.assign({}, root.barContentShown);
        next[key] = shown;
        root.barContentShown = next;
    }

    function isBarContentShown(screenName) {
        return root.barContentShown[screenName ?? ""] ?? true;
    }

    function toggleMediaControlsFrom(item) {
        if (!root.mediaControlsOpen) {
            const win = item?.QsWindow?.window ?? null;
            const scr = win?.screen ?? null;
            if (win && scr) {
                let x;
                if (Platform.isWindows) {
                    x = item.mapToGlobal(item.width / 2, 0).x - scr.x;
                } else {
                    const originX = win.anchors?.left ? (win.margins?.left ?? 0) : scr.width - win.width - (win.margins?.right ?? 0);
                    x = originX + item.mapToItem(null, item.width / 2, 0).x;
                }
                root.mediaControlsAnchorScreen = scr.name;
                root.mediaControlsAnchorX = x;
            }
        }
        root.mediaControlsOpen = !root.mediaControlsOpen;
    }
    property bool desktopWidgetKeyboardFocus: false

    readonly property var centeredShapeOptions: [
        "Circle", "Square", "Slanted", "Arch", "Arrow", "SemiCircle", "Oval", "Pill",
        "Triangle", "Diamond", "ClamShell", "Pentagon", "Gem", "Sunny", "VerySunny",
        "Cookie4Sided", "Cookie6Sided", "Cookie7Sided", "Cookie9Sided", "Cookie12Sided",
        "Ghostish", "Clover4Leaf", "Clover8Leaf", "Burst", "SoftBurst", "Flower",
        "Puffy", "PuffyDiamond", "PixelCircle", "Bun", "Heart"
    ]
    signal centeredWallpaperThumpRequested()
    property bool bluetoothDialogRequested: false

    readonly property var hotCornerOptions: [
        { displayName: Translation.tr("None"), value: "none" },
        { displayName: Translation.tr("Left Sidebar"), value: "sidebarLeftOpen" },
        { displayName: Translation.tr("Right Sidebar"), value: "sidebarRightOpen" },
        { displayName: Translation.tr("Overview"), value: "overviewOpen" },
        { displayName: Translation.tr("Spotlight search"), value: "spotlightOpen" },
        { displayName: Translation.tr("Wallpaper selector"), value: "wallpaperSelectorOpen" },
        { displayName: Translation.tr("Media Controls"), value: "mediaControlsOpen" },
        { displayName: Translation.tr("Overlay"), value: "overlayOpen" },
        { displayName: Translation.tr("Screenshot Region"), value: "regionSelectorOpen" },
        { displayName: Translation.tr("Screen Translator"), value: "screenTranslatorOpen" },
        { displayName: Translation.tr("On-screen keyboard"), value: "oskOpen" },
        { displayName: Translation.tr("Session Menu"), value: "sessionOpen" },
        { displayName: Translation.tr("Equalizer"), value: "equalizerOpen" }
    ]

    // ── p3drovfx compatibility state (barP3 & settingsP3) ────────────────────
    readonly property var allowedScreens: Quickshell.screens
    property bool editMode: false
    property int editTab: 0
    property bool connectModeActive: false
    property bool settingsOpen: false
    property bool settingsSuspendedForScreenshot: false
    property int settingsNavigationRequest: 0
    property string settingsPendingSection: ""
    property string settingsPendingSubPage: ""
    property string settingsNetworkTab: ""
    property string activeSearchMonitor: ""
    property string activeSearchQuery: ""
    property bool anyBarPopupOpen: false
    property int openBarPopups: 0
    property var lockEdges: []
    property real lockEdgeProgress: 0
    property var barIslands: ({})
    property var dockInsets: ({})
    property bool barWidgetsIntroduced: false
    function isNewBarWidget(id) { return false; }
    function isBarPopupOpen(id, screenName) { return false; }
    function clearDashboardAnchor(screenName, item) {}
    function setDashboardAnchor(screenName, item) {}
    property real barPlacementSwapProgress: 0
    property bool cheatsheetOpen: false
    property bool classicOverviewOpen: false
    property var dockContents: []
    property bool hubModePreview: false
    property bool islandOwnsOverview: false
    property string osdCurrentIndicator: "volume"
    property bool osdInteraction: false
    property bool osdInteractiveActive: false
    property bool presetBarHidden: false
    property bool scrollingLayoutActive: false
    property bool searchConnectActive: false
    property bool searchOnlyMode: false
    property var oledSaverMonitors: []

    // ── p3drovfx sidebars & dockP3 compatibility state ───────────────────────
    readonly property bool policiesEnabled: true
    readonly property bool dashboardEnabled: true
    readonly property bool connectSidebarsSeparate: false
    property bool alarmRinging: false
    property bool policiesPanelOpen: false
    property bool dashboardPanelOpen: false
    property bool controlCenterActive: false
    property bool policiesDetached: false
    property bool policiesExtended: false
    property bool policiesHoldOpen: false
    property bool policiesPinned: false
    property rect policiesPointerHole: Qt.rect(0, 0, 0, 0)
    property bool policiesPointerHoleActive: false
    property string policiesRequestTabIcon: ""
    property real policiesSlideProgress: root.sidebarLeftOpen ? 1 : 0
    Behavior on policiesSlideProgress {
        enabled: !Appearance.reducedMotion
        NumberAnimation {
            duration: Appearance.animation.elementMoveFast.duration
            easing.type: Appearance.animation.elementMoveFast.type
            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
        }
    }
    property string policiesSurfaceNamespace: "quickshell:sidebarLeft"
    property string policiesSurfaceScreen: ""
    property real policiesWidth: 460
    property real dashboardSlideProgress: root.sidebarRightOpen ? 1 : 0
    Behavior on dashboardSlideProgress {
        enabled: !Appearance.reducedMotion
        NumberAnimation {
            duration: Appearance.animation.elementMoveFast.duration
            easing.type: Appearance.animation.elementMoveFast.type
            easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
        }
    }
    property real dashboardWidth: 460
    property var dashboardAnchorItems: ({})
    property int dashboardAnchorRevision: 0
    property bool requestVolumeDialog: false
    property string activeLeftSidebarMonitor: ""
    property string activeRightSidebarMonitor: ""
    property real animatedLeftSidebarWidth: 460
    property real animatedRightSidebarWidth: 460
    property bool leftSidebarAnimating: false
    property bool rightSidebarAnimating: false
    property real leftSidebarTargetWidth: 460
    property real rightSidebarTargetWidth: 460
    readonly property string effectiveLeftMonitor: root.activeLeftSidebarMonitor
    readonly property string effectiveRightMonitor: root.activeRightSidebarMonitor
    readonly property bool effectiveLeftOpen: root.sidebarLeftOpen
    readonly property bool effectiveRightOpen: root.sidebarRightOpen
    property bool dockBandCover: false
    property var dockBandScreens: ({})
    property var dockPushCopies: ({})
    property var dockPushCopyShown: ({})
    property real editProgress: 0
    property bool fileDragActive: false
    property bool modesOpen: false
    property bool overviewSurfaceOpen: false
    property bool phoneCameraRunning: false
    property bool phoneMicRunning: false
    property bool phoneMirrorRunning: false
    property string colorPickerPopupColor: ""
    property int liveDrawSaveRequest: 0
    property bool localSendDialogPending: false
    property bool presetHoldMotion: false
    property bool snipForAiRequested: false

    function setDockInset(screenName, side, reserved) {
        const next = Object.assign({}, root.dockInsets);
        if (reserved > 0) next[screenName ?? ""] = { side: side, reserved: reserved };
        else delete next[screenName ?? ""];
        root.dockInsets = next;
    }
    function setDockPushCopy(screenName, val) {}
    function registerDockContent(item) {}
    function unregisterDockContent(item) {}
    function adjustDashboardBluetoothDialogOpenCount(delta) {}
    function adjustDashboardWifiDialogOpenCount(delta) {}
    function isMediaModeActiveForScreen(screenName) { return root.mediaModeOpen; }
    function verticalBarVisibleWidthFor(screenName) { return 0; }
    function lockLookFor(screenName) { return root.screenLocked; }
    function overviewBackgroundControllerFor(screenName) { return null; }
    function editHistoryPush(entry) {}
    function openEditCatalogue() {}
    function launchColorPicker() { root.colorPickerOpen = true; }
    function launchDesktopEntry(entry) {}
    function phoneRequestSubPage(page) {}
    function toggleOverview() { root.overviewOpen = !root.overviewOpen; }
    function toggleSettings() { root.settingsOpen = !root.settingsOpen; }

    function mediaEdgeHideFor(screenName) { return 0; }
    function lockBarProgressFor(screenName) { return 0; }
    function sidebarKeepsBarVisibleFor(screenName) { return false; }
    function setBarIsland(screenName, active) {
        const next = Object.assign({}, root.barIslands);
        next[screenName ?? ""] = !!active;
        root.barIslands = next;
    }
    function setHorizontalBarVisibleHeight(screenName, h) {}
    function consumePendingSettingsPage() { return ""; }
    function openSettingsPage(pageId, section, subPage) {
        root.settingsPendingSection = section ?? "";
        root.settingsPendingSubPage = subPage ?? "";
        root.settingsNavigationRequest++;
        root.settingsOpen = true;
    }
    function openEditMode(tab) { root.editTab = tab ?? 0; root.editMode = true; }
    function openDesktopMenu(screen, x, y) {
        root.desktopMenuScreen = screen;
        root.desktopMenuX = x ?? 0;
        root.desktopMenuY = y ?? 0;
        root.desktopMenuOpen = true;
    }
    function toggleCheatsheet() { root.cheatsheetOpen = !root.cheatsheetOpen; }
    function toggleLeftSidebar() { root.sidebarLeftOpen = !root.sidebarLeftOpen; }
    function toggleRightSidebar() { root.sidebarRightOpen = !root.sidebarRightOpen; }
    function toggleOledSaver() {}
    function toggleSearchOnly() { root.searchOnlyMode = !root.searchOnlyMode; }
    // ── p3drovfx Shell Apps & Media Mode (Music Mode) state ──────────────────
    property bool easyEffectsAppOpen: false
    property string easyEffectsAppPendingTab: ""
    property bool usageOpen: false
    property string usageAppPendingTab: ""
    property string modesAppPendingTab: ""
    property bool healthAppOpen: false
    property string healthAppPendingTab: ""
    property string healthAppPendingFinding: ""
    property bool mediaModeOpen: false
    property bool mediaModeActivatedKeepAwake: false
    property int mediaModeCount: 0
    property bool mediaModeImmersiveOptionsOpen: false

    function _launchShellApp(relPath) {
        const localApp = (Quickshell.env("LOCALAPPDATA") || "").replace(/\\/g, "/");
        const qsExe = localApp ? (localApp + "/ii-windows/qs.exe") : "qs.exe";
        const entry = Quickshell.shellPath(relPath).replace(/^file:\/\/\/?/, "");
        Quickshell.execDetached([qsExe, "-p", entry]);
    }

    function openCalculatorApp() { root._launchShellApp("apps/calculator.qml"); }
    function openCalendarApp(dateStr = "", mode = "") { root._launchShellApp("apps/calendar.qml"); }
    function openCameraApp() { root._launchShellApp("apps/camera.qml"); }
    function openClockApp(tab = "") { root._launchShellApp("apps/clock.qml"); }
    function openEmailApp(tab = "", composeTo = "", composeSubject = "") { root._launchShellApp("apps/email.qml"); }
    function openFileManagerApp(path = "", newTab = false) { root._launchShellApp("apps/filemanager.qml"); }
    function openGalleryApp(tab = "", path = "") { root._launchShellApp("apps/gallery.qml"); }
    function openMonitorApp(page = "") { root._launchShellApp("apps/monitor.qml"); }
    function openMusicApp() { root._launchShellApp("apps/music.qml"); }
    function openNotes(noteId = "") { root._launchShellApp("apps/notes.qml"); }
    function openProgramsApp(desktopId = "") { root._launchShellApp("apps/programs.qml"); }
    function openTextEditorApp(path = "") { root._launchShellApp("apps/texteditor.qml"); }
    function openVideoApp(path = "") { root._launchShellApp("apps/video.qml"); }
    function openVitalsApp(page = "") { root._launchShellApp("apps/vitals.qml"); }
    function openWeatherApp(page = "") { root._launchShellApp("apps/weather.qml"); }

    function openEasyEffectsApp(tab = "") {
        root.easyEffectsAppPendingTab = String(tab ?? "");
        root.easyEffectsAppOpen = true;
    }
    function openUsageApp(tab = "") {
        root.usageAppPendingTab = String(tab ?? "");
        root.usageOpen = true;
    }
    function openModesApp(tab = "") {
        root.modesAppPendingTab = String(tab ?? "");
        root.modesOpen = true;
    }
    function openHealthApp(tab = "", findingId = "") {
        root.healthAppPendingTab = String(tab ?? "");
        root.healthAppPendingFinding = String(findingId ?? "");
        root.healthAppOpen = true;
    }
    function toggleMediaMode() {
        root.mediaModeOpen = !root.mediaModeOpen;
        root.mediaModeCount = root.mediaModeOpen ? 1 : 0;
    }

    function toggleState(name) {
        if (!name || name === "none") return;
        root[name] = !root[name];
    }

    onSidebarRightOpenChanged: {
        root.dashboardPanelOpen = root.sidebarRightOpen;
        if (GlobalStates.sidebarRightOpen) {
            Notifications.timeoutAll();
            Notifications.markAllRead();
        }
    }

    IpcHandler {
        target: "background"
        function toggleCenteredWallpaper(): void {
            Config.options.background.centeredWallpaper = !Config.options.background.centeredWallpaper;
        }
    }

    GlobalShortcut {
        name: "centeredWallpaperToggle"
        description: "Toggles centered wallpaper"
        onPressed: {
            Config.options.background.centeredWallpaper = !Config.options.background.centeredWallpaper;
        }
    }

    GlobalShortcut {
        name: "workspaceNumber"
        description: "Hold to show workspace numbers, release to show icons"

        onPressed: {
            root.superDown = true
        }
        onReleased: {
            root.superDown = false
        }
    }

    // ── p3drovfx Standalone Shell App Shortcuts ──────────────────────────────
    GlobalShortcut { name: "appCalculator"; description: "Open Calculator app"; onPressed: root.openCalculatorApp() }
    GlobalShortcut { name: "appCalendar"; description: "Open Calendar app"; onPressed: root.openCalendarApp() }
    GlobalShortcut { name: "appCamera"; description: "Open Camera app"; onPressed: root.openCameraApp() }
    GlobalShortcut { name: "appClock"; description: "Open Clock app"; onPressed: root.openClockApp() }
    GlobalShortcut { name: "appEmail"; description: "Open Email app"; onPressed: root.openEmailApp() }
    GlobalShortcut { name: "appFileManager"; description: "Open File Manager app"; onPressed: root.openFileManagerApp() }
    GlobalShortcut { name: "appGallery"; description: "Open Gallery app"; onPressed: root.openGalleryApp() }
    GlobalShortcut { name: "appMonitor"; description: "Open System Monitor app"; onPressed: root.openMonitorApp() }
    GlobalShortcut { name: "appMusic"; description: "Open Music app"; onPressed: root.openMusicApp() }
    GlobalShortcut { name: "appNotes"; description: "Open Notes app"; onPressed: root.openNotes() }
    GlobalShortcut { name: "appPrograms"; description: "Open Programs app"; onPressed: root.openProgramsApp() }
    GlobalShortcut { name: "appTextEditor"; description: "Open Text Editor app"; onPressed: root.openTextEditorApp() }
    GlobalShortcut { name: "appVideo"; description: "Open Video app"; onPressed: root.openVideoApp() }
    GlobalShortcut { name: "appVitals"; description: "Open Vitals app"; onPressed: root.openVitalsApp() }
    GlobalShortcut { name: "appWeather"; description: "Open Weather app"; onPressed: root.openWeatherApp() }
}