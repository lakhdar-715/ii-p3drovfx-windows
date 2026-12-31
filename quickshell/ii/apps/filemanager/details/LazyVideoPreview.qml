pragma ComponentBehavior: Bound

import QtQuick
// Windows stub: QtMultimedia is not installed in quickshell-windows

/**
 * Lazily loaded video preview stub (QtMultimedia is unavailable on Windows).
 */
Item {
    id: root

    property url sourceUrl: ""
    property bool playing: false

    Rectangle {
        anchors.fill: parent
        color: "#22000000"
    }
}
