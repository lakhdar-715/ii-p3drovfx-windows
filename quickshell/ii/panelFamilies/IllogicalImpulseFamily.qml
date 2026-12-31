import QtQuick
import Quickshell

import qs.modules.common

Scope {
    PanelLoader { deferred: false; extraCondition: !Config.options.bar.vertical && !(Platform.isWindows && Config.options.windowsPort.nativeTaskbar) && (Config.options.appearance.settingsLayout ?? "ii") !== "p3drovfx"; panelSource: "../modules/ii/bar/Bar.qml" }
    PanelLoader { deferred: false; extraCondition: !Config.options.bar.vertical && !(Platform.isWindows && Config.options.windowsPort.nativeTaskbar) && (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/barP3/Bar.qml" }
    PanelLoader { deferPriority: 2; panelSource: "../modules/ii/background/Background.qml" }
    PanelLoader { panelSource: "../modules/ii/cheatsheet/Cheatsheet.qml" }
    PanelLoader { extraCondition: Config.options.ai.claudePanel.enable; panelSource: "../modules/ii/claudePanel/ClaudePanel.qml" }
    PanelLoader { extraCondition: Platform.isWindows; panelSource: "../modules/ii/keybindsEditor/KeybindsEditor.qml" }
    PanelLoader { deferPriority: 1; panelSource: "../modules/ii/desktopMenu/DesktopMenu.qml" }
    PanelLoader { deferPriority: 1; panelSource: "../modules/ii/dropover/DropShelfPanel.qml" }
    PanelLoader { extraCondition: Platform.isWindows; panelSource: "../modules/ii/colorPicker/ColorPicker.qml" }
    PanelLoader { deferPriority: 1; extraCondition: Config.options.dock.enable && (Config.options.appearance.settingsLayout ?? "ii") !== "p3drovfx"; panelSource: "../modules/ii/dock/Dock.qml" }
    PanelLoader { deferPriority: 1; extraCondition: Config.options.dock.enable && (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/dockP3/Dock.qml" }
    PanelLoader { deferPriority: 2; extraCondition: Config.options.bar.showFrame; panelSource: "../modules/ii/frame/ScreenFrame.qml" }
    PanelLoader { deferred: Platform.isWindows && !Config.options.lock.launchOnStartup; panelSource: "../modules/ii/lock/Lock.qml" }
    PanelLoader { panelSource: "../modules/ii/equalizer/EqualizerPopup.qml" }
    PanelLoader { panelSource: "../modules/ii/mediaControls/MediaControls.qml" }
    PanelLoader { extraCondition: Config.options.nabyIsland.enable; panelSource: "../modules/ii/nabyIsland/NabyIsland.qml" }
    PanelLoader { panelSource: "../modules/ii/notificationPopup/NotificationPopup.qml" }
    PanelLoader { panelSource: "../modules/ii/nowPlaying/NowPlaying.qml" }
    PanelLoader { panelSource: "../modules/ii/onScreenDisplay/OnScreenDisplay.qml" }
    PanelLoader { panelSource: "../modules/ii/onScreenKeyboard/OnScreenKeyboard.qml" }
    PanelLoader { panelSource: "../modules/ii/overlay/Overlay.qml" }
    PanelLoader { deferPriority: 1; panelSource: "../modules/ii/overview/Overview.qml" }
    PanelLoader { deferPriority: 1; extraCondition: Config.options.search.spotlight; panelSource: "../modules/ii/spotlight/Spotlight.qml" }
    PanelLoader { panelSource: "../modules/ii/polkit/Polkit.qml" }
    PanelLoader { panelSource: "../modules/ii/regionSelector/RegionSelector.qml" }
    PanelLoader { deferPriority: 1; panelSource: "../modules/ii/screenCorners/ScreenCorners.qml" }
    PanelLoader { panelSource: "../modules/ii/screenTranslator/ScreenTranslator.qml" }
    PanelLoader { panelSource: "../modules/ii/sessionScreen/SessionScreen.qml" }
    PanelLoader { deferPriority: 1; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") !== "p3drovfx"; panelSource: "../modules/ii/sidebarLeft/SidebarLeft.qml" }
    PanelLoader { deferPriority: 1; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") !== "p3drovfx"; panelSource: "../modules/ii/sidebarRight/SidebarRight.qml" }
    PanelLoader { deferPriority: 1; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/sidebarPolicies/SidebarPolicies.qml" }
    PanelLoader { deferPriority: 1; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/sidebarDashboard/SidebarDashboard.qml" }
    PanelLoader { deferPriority: 1; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/sidebarDashboard/ControlCenter.qml" }
    PanelLoader { deferPriority: 1; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/background/MediaModeWindow.qml" }
    PanelLoader { deferPriority: 2; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/usage/UsageApp.qml" }
    PanelLoader { deferPriority: 2; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/modes/ModesApp.qml" }
    PanelLoader { deferPriority: 2; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/health/HealthApp.qml" }
    PanelLoader { deferPriority: 2; extraCondition: (Config.options.appearance.settingsLayout ?? "ii") === "p3drovfx"; panelSource: "../modules/ii/easyEffects/EasyEffectsApp.qml" }
    PanelLoader { deferred: false; extraCondition: Config.options.bar.vertical && !(Platform.isWindows && Config.options.windowsPort.nativeTaskbar); panelSource: "../modules/ii/verticalBar/VerticalBar.qml" }
    PanelLoader { panelSource: "../modules/ii/wallpaperSelector/WallpaperSelector.qml" }
    PanelLoader { panelSource: "../modules/ii/welcome/WelcomeScreen.qml" }
}
