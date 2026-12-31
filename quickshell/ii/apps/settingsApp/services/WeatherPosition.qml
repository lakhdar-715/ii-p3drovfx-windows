import QtQuick
// Windows stub: QtPositioning is not installed in quickshell-windows

QtObject {
    id: positionSource
    property int updateInterval: Weather.fetchInterval
    property bool valid: false

    function start(): void {}
    function stop(): void {}

    Component.onCompleted: {
        Weather.location.valid = false;
        Weather.gpsActive = false;
    }
}
