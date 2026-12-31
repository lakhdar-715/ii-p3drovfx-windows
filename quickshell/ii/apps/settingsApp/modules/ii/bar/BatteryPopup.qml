import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "shared/cards"
import QtQuick
import QtQuick.Layouts

StyledPopup {
    id: root

    readonly property bool isExpressive: root.effectivePopupTheme === "expressive"
    readonly property bool healthKnown: Battery.health > 0
    readonly property string timeSummary: {
        const timeValue = Battery.isCharging ? Battery.timeToFull : Battery.timeToEmpty;
        const power = Battery.energyRate;
        if (Battery.chargeState == 4) return Translation.tr("Fully charged");
        if (timeValue <= 0 || power <= 0.01) return Battery.isCharging ? Translation.tr("Plugged in") : Translation.tr("On battery");
        const h = Math.floor(timeValue / 3600);
        const m = Math.floor((timeValue % 3600) / 60);
        const span = h > 0 ? `${h}h ${m}m` : `${m}m`;
        return Battery.isCharging ? Translation.tr("%1 to full").arg(span) : Translation.tr("%1 remaining").arg(span);
    }

    Item {
        anchors.centerIn: parent
        implicitWidth: root.isExpressive ? expressiveLayout.implicitWidth : columnLayout.implicitWidth
        implicitHeight: root.isExpressive ? expressiveLayout.implicitHeight : columnLayout.implicitHeight

        ColumnLayout {
            id: expressiveLayout
            visible: root.isExpressive
            implicitWidth: 332
            spacing: 8

            HeroCard {
                compactMode: true
                title: `${Math.round(Battery.percentage * 100)}%`
                subtitle: root.timeSummary
                shapeString: Battery.isCharging ? "SoftBurst" : "Cookie9Sided"
                icon: Battery.isCharging ? "battery_charging_full" : "battery_android_full"
                pillText: Battery.chargeState == 4 ? "0 W" : `${Battery.energyRate.toFixed(1)} W`
                pillIcon: "bolt"
                startAnim: root.isExpressive && root.wantOpen
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                ResourceCard {
                    label: Translation.tr("Health")
                    iconText: "heart_check"
                    iconShape: MaterialShape.Shape.Clover4Leaf
                    value: root.healthKnown ? Battery.health / 100 : 0
                    valueText: root.healthKnown ? "" : "—"
                    sublabel: Battery.chargeCycles > 0 ? `${Battery.chargeCycles} ${Translation.tr("cycles")}` : Translation.tr("N/A")
                    sublabelColor: Appearance.colors.colOnSurfaceVariant
                    cardWidth: 162
                }

                ResourceCard {
                    label: Battery.isCharging ? Translation.tr("Charge rate") : Translation.tr("Draw")
                    iconText: "bolt"
                    iconShape: MaterialShape.Shape.Pentagon
                    value: Math.min(Battery.energyRate / 60, 1.0)
                    valueText: Battery.chargeState == 4 ? "0 W" : `${Battery.energyRate.toFixed(1)} W`
                    sublabel: Battery.chargeState == 4
                        ? Translation.tr("Full")
                        : Battery.isCharging ? Translation.tr("Plugged in") : Translation.tr("On battery")
                    sublabelColor: Appearance.colors.colOnSurfaceVariant
                    cardWidth: 162
                }
            }
        }

        ColumnLayout {
            id: columnLayout
            visible: !root.isExpressive
            spacing: 10

        StyledPopupHeaderRow {
            icon: "battery_android_full"
            label: Translation.tr("Battery")
        }

        StyledPopupValueRow {
            visible: {
                let timeValue = Battery.isCharging ? Battery.timeToFull : Battery.timeToEmpty;
                let power = Battery.energyRate;
                return !(Battery.chargeState == 4 || timeValue <= 0 || power <= 0.01);
            }
            icon: "schedule"
            label: Battery.isCharging ? Translation.tr("Time to full:") : Translation.tr("Time to empty:")
            value: {
                function formatTime(seconds) {
                    var h = Math.floor(seconds / 3600);
                    var m = Math.floor((seconds % 3600) / 60);
                    if (h > 0)
                        return `${h}h, ${m}m`;
                    else
                        return `${m}m`;
                }
                if (Battery.isCharging)
                    return formatTime(Battery.timeToFull);
                else
                    return formatTime(Battery.timeToEmpty);
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            ResourceCard {
                label: Translation.tr("Health")
                iconText: "heart_check"
                iconShape: MaterialShape.Shape.Clover4Leaf
                value: root.healthKnown ? Battery.health / 100 : 0
                valueText: root.healthKnown ? "" : "—"
                sublabel: Battery.chargeCycles > 0 ? `${Battery.chargeCycles} ${Translation.tr("cycles")}` : Translation.tr("N/A")
                sublabelColor: Appearance.colors.colOnSurfaceVariant
                cardWidth: 160
            }

            ResourceCard {
                label: Battery.isCharging ? Translation.tr("Charge rate") : Translation.tr("Draw")
                iconText: "bolt"
                iconShape: MaterialShape.Shape.Pentagon
                value: Math.min(Battery.energyRate / 60, 1.0)
                valueText: Battery.chargeState == 4 ? "0 W" : `${Battery.energyRate.toFixed(1)} W`
                sublabel: Battery.chargeState == 4
                    ? Translation.tr("Full")
                    : Battery.isCharging ? Translation.tr("Plugged in") : Translation.tr("On battery")
                sublabelColor: Appearance.colors.colOnSurfaceVariant
                cardWidth: 160
            }
        }
        }
    }
}
