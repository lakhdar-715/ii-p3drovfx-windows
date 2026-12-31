pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs
import qs.modules.common

/**
 * Host FloatingWindow wrapper for the full 1:1 ii-p3drovfx SettingsWindow.qml.
 * Keeps SettingsApp.qml's standard activate() / closeRequested() / goToTarget() contract.
 */
FloatingWindow {
    id: hostWin
    title: "p3drovfx Settings"
    implicitWidth: 1180
    implicitHeight: 780
    minimumSize: Qt.size(820, 540)
    color: Appearance.m3colors.m3surfaceContainerLowest
    visible: true

    signal closeRequested

    function activate() {
        GlobalStates.settingsOpen = true;
        hostWin.raise();
        hostWin.requestActivate();
    }

    function goToTarget(target) {
        if (!target || !target.page) return;
        const idx = settingsWin.pageIndexById ? settingsWin.pageIndexById(target.page) : -1;
        if (idx >= 0) settingsWin.currentPage = idx;
    }

    Component.onCompleted: GlobalStates.settingsOpen = true
    onClosed: {
        GlobalStates.settingsOpen = false;
        hostWin.closeRequested();
    }

    SettingsWindow {
        id: settingsWin
        anchors.fill: parent
        hostWindow: hostWin
    }
}
