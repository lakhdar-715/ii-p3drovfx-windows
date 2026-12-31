pragma Singleton
pragma ComponentBehavior: Bound
import qs
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * A nice wrapper for date and time strings.
 */
Singleton {
    property var clock: SystemClock {
        id: clock
        precision: {
            if (Config.options.time.secondPrecision || GlobalStates.screenLocked)
                return SystemClock.Seconds;
            return SystemClock.Minutes;
        }
    }
    property string time: Qt.locale().toString(clock.date, Config.options?.time.format ?? "hh:mm")
    property string seconds: Qt.locale().toString(clock.date, Config.options?.time.secondsFormat ?? "ss")
    property string shortDate: Qt.locale().toString(clock.date, Config.options?.time.shortDateFormat ?? "dd/MM")
    property string date: Qt.locale().toString(clock.date, Config.options?.time.dateWithYearFormat ?? "dd/MM/yyyy")
    property string longDate: Qt.locale().toString(clock.date, Config.options?.time.dateFormat ?? "dddd, dd/MM")
    property string longDateNoDayName: {
        const format = (Config.options?.time.dateFormat ?? "dddd, dd/MM")
            .replace(/d{3,4}/g, "")
            .replace(/^[\s,.\-\/]+|[\s,.\-\/]+$/g, "")
            .replace(/([,.])\s*[,.]/g, "$1");
        return Qt.locale().toString(clock.date, format.length > 0 ? format : "dd/MM");
    }
    property string collapsedCalendarFormat: Qt.locale().toString(clock.date, "dddd, MMMM dd")
    readonly property string dayNameShort: Qt.locale().toString(clock.date, "ddd")
    readonly property string dayNameShortPrev: Qt.locale().toString(new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate() - 1), "ddd")
    readonly property string dayNameShortNext: Qt.locale().toString(new Date(clock.date.getFullYear(), clock.date.getMonth(), clock.date.getDate() + 1), "ddd")
    readonly property string dayOfMonth: Qt.locale().toString(clock.date, "d")
    readonly property string dayOfMonthPadded: Qt.locale().toString(clock.date, "dd")
    readonly property string monthNumberPadded: Qt.locale().toString(clock.date, "MM")
    readonly property string monthNameShort: Qt.locale().toString(clock.date, "MMM")
    readonly property string monthNameLong: Qt.locale().toString(clock.date, "MMMM")
    readonly property string dayNameLong: Qt.locale().toString(clock.date, "dddd")
    readonly property string yearShort: Qt.locale().toString(clock.date, "yy")
    readonly property string yearLong: Qt.locale().toString(clock.date, "yyyy")
    readonly property bool use12HourFormat: (Config.options?.time.format ?? "hh:mm").toLowerCase().indexOf("ap") !== -1
    readonly property bool use12HourClock: /a/i.test(Config.options?.time.format ?? "hh:mm")
    readonly property string hours: use12HourClock
        ? ("0" + (clock.date.getHours() % 12 || 12)).slice(-2)
        : Qt.locale().toString(clock.date, "HH")
    readonly property string minutes: Qt.locale().toString(clock.date, "mm")
    readonly property string meridiem: use12HourClock
        ? Qt.locale().toString(clock.date, (Config.options?.time.format ?? "").includes("AP") ? "AP" : "ap").trim()
        : ""
    readonly property real minuteProgress: (clock.date.getMinutes() + clock.date.getSeconds() / 60) / 60
    readonly property real hourProgress: ((clock.date.getHours() % 12) + clock.date.getMinutes() / 60) / 12
    readonly property int dayNumber: clock.date.getDate()
    readonly property int daysInMonth: new Date(clock.date.getFullYear(), clock.date.getMonth() + 1, 0).getDate()
    readonly property real monthProgress: daysInMonth > 0 ? dayNumber / daysInMonth : 0
    readonly property int hour24: clock.date.getHours()
    readonly property int hour12: (hour24 % 12 === 0) ? 12 : hour24 % 12
    readonly property string hourStr: (use12HourFormat ? hour12 : hour24).toString().padStart(2, "0")
    readonly property string minuteStr: Qt.locale().toString(clock.date, "mm")
    readonly property string digitH0: hourStr.charAt(0)
    readonly property string digitH1: hourStr.charAt(1)
    readonly property string digitM0: minuteStr.charAt(0)
    readonly property string digitM1: minuteStr.charAt(1)
    property string uptime: "0h, 0m"
    property real uptimeSeconds: 0

    function formatUptime(uptimeSeconds) {
        // Convert seconds to days, hours, and minutes
        const days = Math.floor(uptimeSeconds / 86400);
        const hours = Math.floor((uptimeSeconds % 86400) / 3600);
        const minutes = Math.floor((uptimeSeconds % 3600) / 60);

        // Build the formatted uptime string
        let formatted = "";
        if (days > 0)
            formatted += `${days}d`;
        if (hours > 0)
            formatted += `${formatted ? ", " : ""}${hours}h`;
        if (minutes > 0 || !formatted)
            formatted += `${formatted ? ", " : ""}${minutes}m`;
        return formatted;
    }

    Timer {
        interval: 60000
        running: Platform.isWindows && !!WindowsNative.stats
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (WindowsNative.stats) {
                uptimeSeconds = WindowsNative.stats.uptimeSeconds;
                uptime = formatUptime(uptimeSeconds);
            }
        }
    }

    Timer {
        interval: 10
        running: !Platform.isWindows
        repeat: true
        onTriggered: {
            fileUptime.reload();
            const textUptime = fileUptime.text();
            uptimeSeconds = Number(textUptime.split(" ")[0] ?? 0);
            uptime = formatUptime(uptimeSeconds);
            interval = Config.options?.resources?.updateInterval ?? 3000;
        }
    }

    FileView {
        id: fileUptime

        path: Platform.isWindows ? "" : "/proc/uptime"
    }
}
