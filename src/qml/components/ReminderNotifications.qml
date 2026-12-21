import QtQuick

import Nemo.Alarms
import Nemo.DBus
import Nemo.Notifications
import org.nemomobile.lipstick as Lipstick

// Shows calendar and reminder alarms as notifications instead of the full screen window.
// The timed dialog of a reminder stays open until the user answers in the notification:
// Open (tap), Snooze or Dismiss. Removing the notification dismisses the reminder.
Item {
    id: root

    // All active dialogs of the AlarmHandler
    property var dialogs: []

    // Clock alarms and countdowns: they stay in the full screen window
    readonly property var fullScreenDialogs: dialogs.filter(function (dialog) {
        return !isReminder(dialog)
    })

    readonly property string category: "x-nemo.calendar.reminder"
    readonly property string service: "com.nokia.voland"
    readonly property string path: "/com/nokia/voland/reminders"
    readonly property string iface: "org.nemomobile.alarmlistener.Reminders"

    // Published notifications by the cookie of the dialog (as a string)
    property var notifications: ({})

    function isReminder(dialog) {
        return dialog.type === Alarm.Calendar || dialog.type === Alarm.Reminder
    }

    function update() {
        var active = {}
        for (var i = 0; i < dialogs.length; i++) {
            var dialog = dialogs[i]
            if (!isReminder(dialog)) {
                continue
            }
            var cookie = String(dialog.id)
            active[cookie] = true
            if (notifications[cookie] === undefined) {
                var notification = notificationComponent.createObject(root, { dialog: dialog, cookie: cookie })
                notifications[cookie] = notification
                notification.publish()
            }
        }

        // Dialogs closed by timed, for example when the event was deleted
        for (var key in notifications) {
            if (!active[key]) {
                var old = notifications[key]
                delete notifications[key]
                old.close()
                old.destroy()
            }
        }
    }

    // action: "open", "snooze" or "dismiss"
    function answer(cookie, action) {
        var notification = notifications[String(cookie)]
        if (notification === undefined) {
            // Already answered, or a notification of an earlier run
            return
        }
        delete notifications[String(cookie)]
        var dialog = notification.dialog
        notification.close()
        notification.destroy()

        if (action === "snooze") {
            dialog.snooze()
        } else {
            dialog.dismiss()
        }
        if (action === "open") {
            calendar.launchApplication()
        }
    }

    function remoteAction(name, displayName, method, cookie) {
        return {
            "name": name,
            "displayName": displayName,
            "service": service,
            "path": path,
            "iface": iface,
            "method": method,
            "arguments": [cookie]
        }
    }

    function eventTime(dialog) {
        if (dialog.type !== Alarm.Calendar || isNaN(dialog.startDate.getTime())) {
            return ""
        }
        if (dialog.allDay) {
            return qsTr("All day")
        }
        var today = new Date()
        if (dialog.startDate.toDateString() === today.toDateString()) {
            return dialog.startDate.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
        }
        return dialog.startDate.toLocaleString(Qt.locale(), Locale.ShortFormat)
    }

    onDialogsChanged: update()

    // Notifications left by a previous run: timed opens their dialogs again, so they are posted again.
    // notifications() returns the notifications of this program; notificationsByCategory() works only for
    // privileged programs.
    Component.onCompleted: {
        var leftovers = cleanup.notifications()
        for (var i = 0; i < leftovers.length; i++) {
            if (leftovers[i].category === category) {
                leftovers[i].close()
            }
        }
    }

    Notification {
        id: cleanup
    }

    Component {
        id: notificationComponent

        Notification {
            property var dialog
            property string cookie

            category: root.category
            appName: qsTr("Calendar")
            appIcon: "calendar"
            summary: dialog.title
            body: root.eventTime(dialog)
            previewSummary: summary
            previewBody: body
            itemCount: 1
            remoteActions: [
                root.remoteAction("default", qsTr("Open"), "open", cookie),
                root.remoteAction("snooze", qsTr("Snooze"), "snooze", cookie),
                root.remoteAction("dismiss", qsTr("Dismiss"), "dismiss", cookie)
            ]

            // Swiped away or closed by the home screen
            onClosed: root.answer(cookie, "dismiss")
        }
    }

    Lipstick.LauncherItem {
        id: calendar
        filePath: "/usr/share/applications/glacier-calendar.desktop"
    }

    // No service: AlarmHandler owns com.nokia.voland. If this adaptor took the name first, timed could call
    // open() before AlarmHandler has registered /com/nokia/voland.
    DBusAdaptor {
        path: root.path
        iface: root.iface
        xml: '  <interface name="org.nemomobile.alarmlistener.Reminders">\n' +
             '    <method name="open"><arg name="cookie" type="s" direction="in"/></method>\n' +
             '    <method name="snooze"><arg name="cookie" type="s" direction="in"/></method>\n' +
             '    <method name="dismiss"><arg name="cookie" type="s" direction="in"/></method>\n' +
             '  </interface>\n'

        // Signals, not functions: DBusAdaptor cannot call a QML function with a QVariant parameter on Qt 6
        signal open(string cookie)
        signal snooze(string cookie)
        signal dismiss(string cookie)

        onOpen: (cookie) => root.answer(cookie, "open")
        onSnooze: (cookie) => root.answer(cookie, "snooze")
        onDismiss: (cookie) => root.answer(cookie, "dismiss")
    }
}
