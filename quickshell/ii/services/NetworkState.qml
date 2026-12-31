pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
// Windows stub: Quickshell.Networking is not available on quickshell-windows
import qs.modules.common
import qs.services

/**
 * Live NetworkManager state, straight from Quickshell's native D-Bus backend.
 *
 * Read only on purpose: nothing here polls and nothing here parses text, so
 * signal strength, connectivity and per-network state stay correct without a
 * timer. Writes that a settings dictionary is needed for go through
 * NetworkCommands, and Network is the facade the rest of the shell binds to.
 *
 * The one exception is NetworkFallback, which this reads wherever the backend
 * enumerated no adapter of a kind. That is a machine whose NetworkManager works
 * — nmcli talks to it — but whose backend came up empty, and reading nmcli
 * there is the difference between a working Wi-Fi page and an empty one. Every
 * property below still answers the same question either way, so nothing that
 * binds to this has to know which source replied.
 */
Singleton {
    id: root

    readonly property bool backendAvailable: false

    /**
     * Whether NetworkManager itself can be reached, which is what the pages
     * offering to start the service actually want to know. A working nmcli is
     * as good an answer as a working backend, and someone whose Wi-Fi is up
     * should not be told to enable the service carrying it.
     */
    readonly property bool managerAvailable: root.backendAvailable || NetworkFallback.reachable

    // Devices show up a second or two after the shell starts. Latch readiness so
    // consumers can hold onto their startup values instead of flashing "no
    // adapter", and so a device disappearing later never sends them back there.
    property bool ready: false

    readonly property var devices: []
    onDevicesChanged: if (root.devices.length > 0) root.ready = true

    // A backend that never enumerates anything would otherwise leave the shell
    // on its startup seed forever, frozen at whatever was true a second after
    // login. The nmcli probe answering is just as good a reason to be ready.
    readonly property bool fallbackLoaded: NetworkFallback.loaded
    onFallbackLoadedChanged: if (root.fallbackLoaded) root.ready = true

    readonly property var wifiDevices: []
    readonly property var wiredDevices: []

    /**
     * True while a transport has to be read from nmcli because the backend
     * enumerated no adapter for it but NetworkManager has one. See
     * NetworkFallback for what puts a machine in that state.
     */
    readonly property bool wifiFromNmcli: root.clientWifiDevices.length === 0 && NetworkFallback.hasWifiDevice
    readonly property bool wiredFromNmcli: root.wiredDevices.length === 0 && NetworkFallback.hasWiredDevice

    readonly property bool hasWifiDevice: root.clientWifiDevices.length > 0 || NetworkFallback.hasWifiDevice
    // Deliberately not merged: this gates the settings tab that lists ports one
    // by one, and those rows are backend device objects with switches bound
    // straight to them. A tab of controls with nothing to control is worse than
    // no tab, so a fallback-only port is reported through the properties below
    // — which is what the bar and the connection indicator read — and not here.
    readonly property bool hasWiredDevice: root.wiredDevices.length > 0

    readonly property var clientWifiDevices: []
    readonly property var connectedAccessPoint: null
    readonly property var wifiDevice: null
    readonly property var wiredDevice: null
    readonly property string wifiInterface: root.wifiFromNmcli ? NetworkFallback.wifiInterface : (root.wifiDevice?.name ?? "")
    readonly property string wiredInterface: root.wiredFromNmcli ? NetworkFallback.wiredInterface : (root.wiredDevice?.name ?? "")

    // NetworkDevice.address is the hardware address, not an IP. Addressing comes
    // from NetworkCommands, which has to ask nmcli for it.
    readonly property string wifiMac: root.wifiFromNmcli ? NetworkFallback.wifiMac : (root.wifiDevice?.address ?? "")
    readonly property string wiredMac: root.wiredFromNmcli ? NetworkFallback.wiredMac : (root.wiredDevice?.address ?? "")

    // Networking.wifiEnabled is the radio as the backend sees it, which on a
    // backend with no adapter is a flat false rather than an answer.
    readonly property bool wifiEnabled: root.wifiFromNmcli ? NetworkFallback.radioEnabled : false
    readonly property bool wifiHardwareEnabled: root.wifiFromNmcli ? NetworkFallback.radioHardwareEnabled : false
    readonly property bool scannerEnabled: false
    readonly property int wifiMode: 0
    readonly property bool accessPointMode: false

    readonly property int connectivity: 0
    readonly property bool canCheckConnectivity: false
    readonly property bool captivePortal: false
    readonly property bool limited: false

    readonly property var wifiNetworks: root.wifiDevice?.networks?.values ?? []
    readonly property var activeWifiNetwork: root.wifiNetworks.find(n => n.connected) ?? null
    readonly property var wiredNetwork: root.wiredDevice?.network ?? null

    readonly property bool wifiConnected: root.wifiFromNmcli ? NetworkFallback.wifiConnected : false
    readonly property bool wifiConnecting: root.wifiFromNmcli ? NetworkFallback.wifiConnecting : false
    readonly property bool wiredConnected: root.wiredFromNmcli ? NetworkFallback.wiredConnected : false
    readonly property bool wiredConnecting: root.wiredFromNmcli ? NetworkFallback.wiredConnecting : false
    readonly property bool wiredHasLink: root.wiredFromNmcli ? NetworkFallback.wiredHasLink : false
    // Link speed has no nmcli equivalent worth the round trip, so a fallback
    // port reports none rather than a number that would be made up.
    readonly property int wiredLinkSpeed: root.wiredDevice?.linkSpeed ?? 0

    // The name of the connection in use on each transport, whichever source
    // knows it. Network collapses the two into the one name the bar shows.
    readonly property string wifiNetworkName: root.wifiFromNmcli ? NetworkFallback.wifiConnectionName : (root.activeWifiNetwork?.name ?? "")
    readonly property string wiredNetworkName: root.wiredFromNmcli ? NetworkFallback.wiredConnectionName : (root.wiredNetwork?.name ?? "")

    function setWifiEnabled(enabled: bool): void {
        if (root.wifiFromNmcli) {
            NetworkCommands.setWifiRadio(enabled);
        }
    }

    /**
     * Whether the adapter should keep looking for networks.
     *
     * NetworkManager only scans on its own occasionally, so the backend's list
     * is whatever it happened to have cached — often just the networks already
     * saved, and sometimes only the one in use. Nothing else fills that list,
     * so a surface showing networks has to ask for the scan while it is open.
     * Network owns that decision; this only carries it to the device.
     */
    property bool scanRequested: false

    onScanRequestedChanged: root.applyScanRequest()
    // An adapter that appears, or is swapped for another, has not been told.
    readonly property var scanTarget: root.wifiDevice
    onScanTargetChanged: root.applyScanRequest()

    function applyScanRequest(): void {
        if (root.wifiDevice)
            root.wifiDevice.scannerEnabled = root.scanRequested;
    }

    function setScannerEnabled(enabled: bool): void {
        root.scanRequested = enabled;
    }

    function checkConnectivity(): void {
    }

    function findNetwork(ssid: string): var {
        return root.wifiNetworks.find(n => n.name === ssid) ?? null;
    }

    function isEnterprise(security: int): bool {
        return false;
    }

    function isSecure(security: int): bool {
        return false;
    }

    function securityLabel(security: int): string {
        return "";
    }

    function connectivityLabel(value: int): string {
        return Translation.tr("Connected");
    }

    function failReasonLabel(reason: int): string {
        return Translation.tr("Could not connect");
    }
}
