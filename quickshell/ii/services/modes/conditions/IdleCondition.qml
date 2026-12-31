import QtQuick
import Quickshell.Wayland
import ".."

/**
 * No input for `sec` seconds, as reported by the compositor's idle
 * notifier. Keep Awake (an idle inhibitor) counts as activity unless
 * `ignoreInhibitors` is set, so a movie with the inhibitor on is not "away".
 */
ModeCondition {
    id: root
    readonly property int sec: Math.max(5, Number(root.params?.sec) || 300)
    readonly property bool ignoreInhibitors: root.params?.ignoreInhibitors === true

    // Windows stub: Wayland IdleMonitor is not available in quickshell-windows
    readonly property QtObject monitor: QtObject {
        property bool enabled: true
        property int timeout: root.sec
        property bool respectInhibitors: !root.ignoreInhibitors
        property bool isIdle: false
    }

    satisfied: root.monitor.isIdle
    reason: root.satisfied ? "idle" : "active"
}
