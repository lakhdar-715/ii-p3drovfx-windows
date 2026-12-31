import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

ColumnLayout {
    id: root
    property string title
    property string icon: ""
    property string tooltip: ""
    property bool searchResult: false
    property color customBackgroundColor: "transparent"
    property bool collapsible: false
    property bool expanded: true
    property real topLeftRadius: Appearance.rounding.large
    property real topRightRadius: Appearance.rounding.large
    property real bottomLeftRadius: Appearance.rounding.large
    property real bottomRightRadius: Appearance.rounding.large
    default property alias contentData: sectionContent.data

    Layout.fillWidth: true
    spacing: 6

    Item {
        Layout.fillWidth: true
        implicitWidth: headerRow.implicitWidth
        implicitHeight: headerRow.implicitHeight

        Rectangle {
            visible: PanelTheme.heading === "caption"
            x: -8
            y: -3
            width: headerRow.implicitWidth + 16
            height: headerRow.height + 6
            color: PanelTheme.headingColor
        }

        RowLayout {
            id: headerRow
            width: PanelTheme.heading === "rule" ? parent.width : implicitWidth
            spacing: 6
            OptionalMaterialSymbol {
                icon: root.icon
                iconSize: Appearance.font.pixelSize.hugeass
                color: PanelTheme.heading === "caption" ? PanelTheme.card(Appearance.colors.colLayer0) : PanelTheme.pick(Appearance.colors.colOnSecondaryContainer, PanelTheme.headingColor)
            }
            StyledText {
                text: PanelTheme.headingText(root.title)
                font.pixelSize: Appearance.font.pixelSize.larger
                font.family: Appearance.font.family.title
                font.weight: Font.Medium
                color: PanelTheme.heading === "caption" ? PanelTheme.card(Appearance.colors.colLayer0) : PanelTheme.headingColor
            }
            Rectangle {
                visible: PanelTheme.heading === "rule"
                Layout.fillWidth: true
                Layout.leftMargin: 4
                implicitHeight: 1
                color: PanelTheme.rule
            }
        }
    }

    StyleRule {
        Layout.fillWidth: true
        kind: PanelTheme.heading
    }

    ColumnLayout {
        id: sectionContent
        Layout.fillWidth: true
        spacing: 4

    }
}
