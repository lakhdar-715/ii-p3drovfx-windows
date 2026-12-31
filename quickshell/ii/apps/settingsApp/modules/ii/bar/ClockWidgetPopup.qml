import qs.modules.common
import qs.modules.common.widgets
import qs.services
import "shared/cards"
import QtQuick
import QtQuick.Layouts

StyledPopup {
    id: root

    readonly property bool isExpressive: root.effectivePopupTheme === "expressive"
    readonly property string formattedDate: Qt.locale().toString(DateTime.clock.date, "dddd, MMMM dd, yyyy")
    readonly property string formattedTime: Qt.formatTime(DateTime.clock.date, Config.options?.time.format ?? "hh:mm")
    readonly property int dayPercent: {
        const d = DateTime.clock.date;
        return Math.floor(((d.getHours() * 3600 + d.getMinutes() * 60 + d.getSeconds()) / 86400) * 100);
    }

    Item {
        anchors.centerIn: parent
        implicitWidth: root.isExpressive ? expressiveClock.implicitWidth : columnLayout.implicitWidth
        implicitHeight: root.isExpressive ? expressiveClock.implicitHeight : columnLayout.implicitHeight

        ColumnLayout {
            id: expressiveClock
            visible: root.isExpressive
            implicitWidth: 340
            spacing: 8

            HeroCard {
                compactMode: true
                title: root.formattedTime
                subtitle: root.formattedDate
                shapeString: "Clover4Leaf"
                icon: "schedule"
                pillText: `${root.dayPercent}%`
                pillIcon: "timelapse"
                startAnim: root.isExpressive && root.wantOpen
            }

            InfoPill {
                shapeString: "Circle"
                shapeSize: 34
                icon: "timelapse"
                text: `${Translation.tr("Uptime")} · ${DateTime.uptime}`
                startAnim: root.isExpressive && root.wantOpen
                containerColor: Appearance.colors.colSurfaceContainerHighest
            }

            SectionCard {
                title: Translation.tr("Agenda & tasks")
                shapeString: "Cookie6Sided"
                shapeSize: 32
                icon: "checklist"
                margins: 12
                spacing: 6
                showDivider: false

                StyledText {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    color: Appearance.colors.colOnSurfaceVariant
                    text: columnLayout.todosSection
                }

                StyledText {
                    visible: CalendarEvents.available && columnLayout.remainingEvents.length > 0
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    color: Appearance.colors.colPrimary
                    text: columnLayout.remainingEvents.slice(0, 3).map(columnLayout.formatEventLine).join('\n')
                }
            }
        }

        ColumnLayout {
            id: columnLayout
            visible: !root.isExpressive
            property string formattedDate: root.formattedDate
            property string formattedUptime: DateTime.uptime
            property string todosSection: getUpcomingTodos()
            property var todaysEvents: {
                const _r = CalendarEvents.revision;
                return CalendarEvents.available ? CalendarEvents.eventsForDay(new Date()) : [];
            }
            property var remainingEvents: todaysEvents.filter(ev => ev.allDay || ev.end > new Date())

            function formatEventLine(ev) {
                if (ev.allDay) return `  • ${Translation.tr("All day")} · ${ev.title}`;
                return `  • ${Qt.locale().toString(ev.start, Config.options?.time.format ?? "hh:mm")} · ${ev.title}`;
            }

            function getUpcomingTodos() {
                const unfinishedTodos = Todo.list.filter(function (item) {
                    return !item.done;
                });
                if (unfinishedTodos.length === 0) {
                    return Translation.tr("No pending tasks");
                }

                const limitedTodos = unfinishedTodos.slice(0, 5);
                let todoText = limitedTodos.map(function (item, index) {
                    return `  ${index + 1}. ${item.content}`;
                }).join('\n');

                if (unfinishedTodos.length > 5) {
                    todoText += `\n  ${Translation.tr("... and %1 more").arg(unfinishedTodos.length - 5)}`;
                }

                return todoText;
            }

            spacing: 4

        Component.onCompleted: {
            if (CalendarEvents.available) CalendarEvents.markOpened();
        }

        StyledPopupHeaderRow {
            icon: "calendar_month"
            label: columnLayout.formattedDate
        }

        StyledPopupValueRow {
            icon: "timelapse"
            label: Translation.tr("System uptime:")
            value: columnLayout.formattedUptime
        }

        // Tasks
        Column {
            spacing: 0
            Layout.fillWidth: true

            StyledPopupValueRow {
                icon: "checklist"
                label: Translation.tr("To Do:")
                value: ""
            }

            StyledText {
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.Wrap
                color: Appearance.colors.colOnSurfaceVariant
                text: columnLayout.todosSection
            }
        }

        Column {
            spacing: 0
            Layout.fillWidth: true
            visible: CalendarEvents.available && columnLayout.remainingEvents.length > 0

            StyledPopupValueRow {
                icon: "event"
                label: Translation.tr("Today:")
                value: ""
            }

            StyledText {
                horizontalAlignment: Text.AlignLeft
                wrapMode: Text.Wrap
                color: Appearance.colors.colOnSurfaceVariant
                text: columnLayout.remainingEvents.slice(0, 3).map(columnLayout.formatEventLine).join('\n')
                    + (columnLayout.remainingEvents.length > 3
                        ? `\n  ${Translation.tr("... and %1 more").arg(columnLayout.remainingEvents.length - 3)}`
                        : "")
            }
        }
        }
    }
}
