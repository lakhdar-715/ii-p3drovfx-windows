pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.services
import qs.modules.common
import qs.modules.common.functions

/**
 * Fullscreen host window for p3drovfx MediaMode (Music Mode).
 * Triggered via Ctrl+T (mediaModeToggle) or `ipc call mediaMode toggle`.
 */
Scope {
    id: scopeRoot

    Loader {
        active: GlobalStates.mediaModeOpen
        sourceComponent: PanelWindow {
            id: mediaWin
            visible: true
            color: "transparent"
            exclusiveZone: 0
            WlrLayershell.namespace: "quickshell:mediaMode"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // Blurred album art background behind Music Mode
            Rectangle {
                anchors.fill: parent
                color: "#101014"

                Image {
                    id: bgArt
                    anchors.fill: parent
                    source: {
                        const raw = MprisController.artUrl || "";
                        const resolved = (typeof CoverArt !== "undefined" && CoverArt.source) ? CoverArt.source(raw) : raw;
                        return resolved || raw;
                    }
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    visible: status === Image.Ready
                    opacity: status === Image.Ready ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.OutQuad } }
                    scale: 1.18
                    sourceSize: Qt.size(480, 270)
                    layer.enabled: status === Image.Ready
                    layer.effect: MultiEffect {
                        blurEnabled: true
                        blurMax: 96
                        blur: Math.min(1.0, ((Config.options?.background?.mediaMode?.backgroundBlurRadius ?? 72) / 96.0))
                        saturation: 0.35
                    }
                }

                // Balanced dark scrim so album art glows through while text stays crisp
                Rectangle {
                    anchors.fill: parent
                    color: "#440C0C10"
                }
            }

            MediaMode {
                id: mediaMode
                anchors.fill: parent
                opacity: 1
                focus: true
                onCloseRequested: allMonitors => {
                    GlobalStates.mediaModeOpen = false;
                    GlobalStates.mediaModeCount = 0;
                }
                Keys.onEscapePressed: {
                    GlobalStates.mediaModeOpen = false;
                    GlobalStates.mediaModeCount = 0;
                }
            }
        }
    }

    IpcHandler {
        target: "mediaMode"
        function toggle(): void { GlobalStates.toggleMediaMode(); }
        function open(): void { GlobalStates.mediaModeOpen = true; GlobalStates.mediaModeCount = 1; }
        function close(): void { GlobalStates.mediaModeOpen = false; GlobalStates.mediaModeCount = 0; }
    }

    GlobalShortcut {
        name: "mediaModeToggle"
        description: "Toggle Music / Media Mode fullscreen overlay"
        onPressed: GlobalStates.toggleMediaMode()
    }
}
