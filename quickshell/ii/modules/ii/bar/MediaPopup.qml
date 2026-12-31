import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.services
import "shared/cards"
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell.Services.Mpris

StyledPopup {
    id: root

    readonly property MprisPlayer player: MprisController.activePlayer
    readonly property bool hasTrack: (root.player?.trackTitle ?? "").length > 0
    readonly property real progress: (root.player && root.player.length > 0)
        ? Math.max(0, Math.min(1, root.player.position / root.player.length))
        : 0

    function formatTime(sec) {
        const s = Math.max(0, Math.floor(sec || 0));
        const m = Math.floor(s / 60);
        const r = s % 60;
        return `${m}:${String(r).padStart(2, "0")}`;
    }

    ColumnLayout {
        anchors.centerIn: parent
        implicitWidth: 320
        spacing: 10

        SectionCard {
            title: root.hasTrack ? (StringUtils.cleanMusicTitle(root.player?.trackTitle) || Translation.tr("Playing")) : Translation.tr("No media")
            subtitle: root.hasTrack ? (root.player?.trackArtist || root.player?.identity || "") : Translation.tr("Nothing is playing right now")
            shapeString: root.player?.isPlaying ? "Cookie9Sided" : "Circle"
            shapeSize: 42
            icon: root.player?.isPlaying ? "music_note" : "album"
            showDivider: false
            margins: 12
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Item {
                    visible: (root.player?.trackArtUrl ?? "") !== ""
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 56

                    Image {
                        id: coverImg
                        anchors.fill: parent
                        source: root.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: coverImg.width
                                height: coverImg.height
                                radius: Appearance.rounding.small
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    M3EWavyProgressBar {
                        Layout.fillWidth: true
                        value: root.progress
                        running: root.player?.isPlaying ?? false
                        strokeWidth: 4
                        amplitude: 2.5
                        wavelength: 18
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        StyledText {
                            text: root.formatTime(root.player?.position)
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            color: Appearance.colors.colSubtext
                            font.features: ({ "tnum": 1 })
                        }
                        Item { Layout.fillWidth: true }
                        StyledText {
                            text: root.formatTime(root.player?.length)
                            font.pixelSize: Appearance.font.pixelSize.smallest
                            color: Appearance.colors.colSubtext
                            font.features: ({ "tnum": 1 })
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                spacing: 8

                Item { Layout.fillWidth: true }

                RippleButton {
                    enabled: root.player?.canGoPrevious ?? false
                    implicitWidth: 38
                    implicitHeight: 38
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colSecondaryContainer
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    onClicked: root.player?.previous()
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "skip_previous"
                        fill: 1
                        iconSize: 20
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }

                RippleButton {
                    enabled: root.hasTrack
                    implicitWidth: 52
                    implicitHeight: 38
                    buttonRadius: (root.player?.isPlaying ?? false) ? Appearance.rounding.small : Appearance.rounding.full
                    colBackground: Appearance.colors.colPrimary
                    colBackgroundHover: Appearance.colors.colPrimaryHover
                    onClicked: root.player?.togglePlaying()
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: (root.player?.isPlaying ?? false) ? "pause" : "play_arrow"
                        fill: 1
                        iconSize: 22
                        color: Appearance.colors.colOnPrimary
                    }
                }

                RippleButton {
                    enabled: root.player?.canGoNext ?? false
                    implicitWidth: 38
                    implicitHeight: 38
                    buttonRadius: Appearance.rounding.full
                    colBackground: Appearance.colors.colSecondaryContainer
                    colBackgroundHover: Appearance.colors.colSecondaryContainerHover
                    onClicked: root.player?.next()
                    contentItem: MaterialSymbol {
                        anchors.centerIn: parent
                        text: "skip_next"
                        fill: 1
                        iconSize: 20
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }

                Item { Layout.fillWidth: true }
            }
        }
    }
}
