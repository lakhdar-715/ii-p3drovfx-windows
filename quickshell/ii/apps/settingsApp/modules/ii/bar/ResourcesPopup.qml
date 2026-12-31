import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "shared/cards"
import QtQuick
import QtQuick.Layouts

StyledPopup {
    id: root
    readonly property bool isExpressive: root.effectivePopupTheme === "expressive"

    // Helper function to format KB to GB
    function formatKB(kb) {
        return (kb / (1024 * 1024)).toFixed(1) + " GB";
    }

    Item {
        anchors.centerIn: parent
        implicitWidth: root.isExpressive ? expressiveCol.implicitWidth : classicRow.implicitWidth
        implicitHeight: root.isExpressive ? expressiveCol.implicitHeight : classicRow.implicitHeight

        ColumnLayout {
            id: expressiveCol
            visible: root.isExpressive
            implicitWidth: 320
            spacing: 8

            SectionCard {
                title: Translation.tr("System resources")
                shapeString: "Cookie7Sided"
                shapeSize: 36
                icon: "monitoring"
                margins: 12
                spacing: 8

                InfoPill {
                    shapeString: "Circle"
                    shapeSize: 34
                    icon: "memory"
                    text: `${Translation.tr("RAM")} · ${root.formatKB(ResourceUsage.memoryUsed)} / ${root.formatKB(ResourceUsage.memoryTotal)}`
                    startAnim: root.isExpressive && root.wantOpen
                    containerColor: Appearance.colors.colSurfaceContainerHighest
                }
                M3EWavyProgressBar {
                    Layout.fillWidth: true
                    value: ResourceUsage.memoryTotal > 0 ? ResourceUsage.memoryUsed / ResourceUsage.memoryTotal : 0
                    running: root.wantOpen
                    strokeWidth: 4
                    amplitude: 1.8
                }

                InfoPill {
                    shapeString: "Pentagon"
                    shapeSize: 34
                    icon: "planner_review"
                    text: Config.options.bar.resources.alwaysShowCpuTemp && ResourceUsage.cpuTempAvailable && ResourceUsage.cpuTempConsumers > 0
                        ? `${Translation.tr("CPU")} · ${Math.round(ResourceUsage.cpuUsage * 100)}% · ${Math.round(ResourceUsage.cpuTemp)}°C`
                        : `${Translation.tr("CPU")} · ${Math.round(ResourceUsage.cpuUsage * 100)}%`
                    startAnim: root.isExpressive && root.wantOpen
                    containerColor: Appearance.colors.colSurfaceContainerHighest
                }
                M3EWavyProgressBar {
                    Layout.fillWidth: true
                    value: ResourceUsage.cpuUsage
                    running: root.wantOpen
                    strokeWidth: 4
                    amplitude: 1.8
                    indicatorColor: Appearance.colors.colTertiary
                }

                InfoPill {
                    visible: ResourceUsage.swapTotal > 0
                    shapeString: "Clover4Leaf"
                    shapeSize: 34
                    icon: "swap_horiz"
                    text: `${Platform.isWindows ? "WinPageFile" : "Swap"} · ${root.formatKB(ResourceUsage.swapUsed)} / ${root.formatKB(ResourceUsage.swapTotal)}`
                    startAnim: root.isExpressive && root.wantOpen
                    containerColor: Appearance.colors.colSurfaceContainerHighest
                }

                InfoPill {
                    visible: Config.options.bar.resources.alwaysShowDisk && ResourceUsage.diskConsumers > 0
                    shapeString: "Square"
                    shapeSize: 34
                    icon: "hard_drive"
                    text: `${Translation.tr("Disk")} · ${root.formatKB(ResourceUsage.diskUsed)} / ${root.formatKB(ResourceUsage.diskTotal)}`
                    startAnim: root.isExpressive && root.wantOpen
                    containerColor: Appearance.colors.colSurfaceContainerHighest
                }
            }
        }

        Row {
            id: classicRow
            visible: !root.isExpressive
            spacing: 12

        Column {
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "memory"
                label: "RAM"
            }
            Column {
                spacing: 4
                StyledPopupValueRow {
                    icon: "clock_loader_60"
                    label: Translation.tr("Used:")
                    value: root.formatKB(ResourceUsage.memoryUsed)
                }
                StyledPopupValueRow {
                    icon: "check_circle"
                    label: Translation.tr("Free:")
                    value: root.formatKB(ResourceUsage.memoryFree)
                }
                StyledPopupValueRow {
                    icon: "empty_dashboard"
                    label: Translation.tr("Total:")
                    value: root.formatKB(ResourceUsage.memoryTotal)
                }
            }
        }

        Column {
            visible: ResourceUsage.swapTotal > 0
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "swap_horiz"
                label: Platform.isWindows ? "WinPageFile" : "Swap"
            }
            Column {
                spacing: 4
                StyledPopupValueRow {
                    icon: "clock_loader_60"
                    label: Translation.tr("Used:")
                    value: root.formatKB(ResourceUsage.swapUsed)
                }
                StyledPopupValueRow {
                    icon: "check_circle"
                    label: Translation.tr("Free:")
                    value: root.formatKB(ResourceUsage.swapFree)
                }
                StyledPopupValueRow {
                    icon: "empty_dashboard"
                    label: Translation.tr("Total:")
                    value: root.formatKB(ResourceUsage.swapTotal)
                }
            }
        }

        Column {
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "planner_review"
                label: "CPU"
            }
            Column {
                spacing: 4
                StyledPopupValueRow {
                    icon: "bolt"
                    label: Translation.tr("Load:")
                    value: `${Math.round(ResourceUsage.cpuUsage * 100)}%`
                }
                StyledPopupValueRow {
                    visible: Config.options.bar.resources.alwaysShowCpuTemp && ResourceUsage.cpuTempAvailable && ResourceUsage.cpuTempConsumers > 0
                    icon: "thermostat"
                    label: Translation.tr("Temperature:")
                    value: `${Math.round(ResourceUsage.cpuTemp)}°C`
                }
            }
        }

        Column {
            visible: Config.options.bar.resources.alwaysShowDisk && ResourceUsage.diskConsumers > 0
            anchors.top: parent.top
            spacing: 8

            StyledPopupHeaderRow {
                icon: "hard_drive"
                label: Translation.tr("Disk")
            }
            Column {
                spacing: 4
                StyledPopupValueRow {
                    icon: "clock_loader_60"
                    label: Translation.tr("Used:")
                    value: root.formatKB(ResourceUsage.diskUsed)
                }
                StyledPopupValueRow {
                    icon: "check_circle"
                    label: Translation.tr("Free:")
                    value: root.formatKB(ResourceUsage.diskFree)
                }
                StyledPopupValueRow {
                    icon: "empty_dashboard"
                    label: Translation.tr("Total:")
                    value: root.formatKB(ResourceUsage.diskTotal)
                }
            }
        }
        }
    }
}
