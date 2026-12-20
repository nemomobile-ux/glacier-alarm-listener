import QtQuick
import QtTest
import Nemo.Alarms
import Nemo.DBus
import Nemo.Notifications
import org.nemomobile.lipstick as Lipstick
import "../src/qml/components"

Item {
    id: root

    // Replaces AlarmDialogObject of nemo-qml-plugin-alarms
    Component {
        id: dialogComponent
        QtObject {
            property int id
            property int type
            property string title
            property date startDate
            property date endDate
            property bool allDay
            property string answer
            function snooze() { answer = "snooze" }
            function dismiss() { answer = "dismiss" }
        }
    }

    Component {
        id: remindersComponent
        ReminderNotifications {}
    }

    TestCase {
        name: "ReminderNotifications"

        property ReminderNotifications reminders

        function dialog(id, type, title) {
            return createTemporaryObject(dialogComponent, root, {
                id: id,
                type: type,
                title: title,
                startDate: new Date(2026, 11, 20, 14, 30),
                endDate: new Date(2026, 11, 20, 15, 30)
            })
        }

        function notification(dialog) {
            return reminders.notifications[String(dialog.id)]
        }

        function action(notification, name) {
            for (var i = 0; i < notification.remoteActions.length; i++) {
                if (notification.remoteActions[i].name === name) {
                    return notification.remoteActions[i]
                }
            }
            return undefined
        }

        function init() {
            failOnWarning(/Error|Unable to assign|TypeError|ReferenceError/)
            FakeBus.adaptors = []
            NotificationStore.published = []
            NotificationStore.leftovers = []
            Lipstick.LaunchLog.launched = []
            reminders = createTemporaryObject(remindersComponent, root)
        }

        // The adaptor must not register com.nokia.voland: timed calls open() as soon as the name appears
        function test_adaptorLeavesTheNameToAlarmHandler() {
            compare(FakeBus.adaptors.length, 1)
            compare(FakeBus.adaptors[0].service, "")
        }

        function test_clockAlarmStaysFullScreen() {
            var clock = dialog(1, Alarm.Clock, "Wake up")
            var countdown = dialog(2, Alarm.Countdown, "Tea")
            reminders.dialogs = [clock, countdown]
            compare(NotificationStore.published.length, 0)
            compare(reminders.fullScreenDialogs.length, 2)
            compare(clock.answer, "")
        }

        function test_reminderBecomesNotification_data() {
            return [
                { tag: "calendar", type: Alarm.Calendar },
                { tag: "reminder", type: Alarm.Reminder }
            ]
        }

        function test_reminderBecomesNotification(data) {
            var event = dialog(7, data.type, "Meeting")
            reminders.dialogs = [event]
            compare(reminders.fullScreenDialogs.length, 0)
            compare(NotificationStore.published.length, 1)
            var n = notification(event)
            verify(n.published)
            compare(n.category, "x-nemo.calendar.reminder")
            compare(n.summary, "Meeting")
            compare(n.previewSummary, "Meeting")
            compare(action(n, "default").service, "com.nokia.voland")
            compare(action(n, "default").arguments, ["7"])
            verify(action(n, "snooze") !== undefined)
            verify(action(n, "dismiss") !== undefined)
            // The timed dialog stays open until the user answers
            compare(event.answer, "")
        }

        function test_mixed() {
            var clock = dialog(1, Alarm.Clock, "Wake up")
            var event = dialog(2, Alarm.Calendar, "Meeting")
            reminders.dialogs = [clock, event]
            compare(reminders.fullScreenDialogs, [clock])
            compare(NotificationStore.published.length, 1)
            compare(NotificationStore.published[0].summary, "Meeting")
        }

        function test_answer_data() {
            return [
                { tag: "open", name: "default", answer: "dismiss", launched: 1 },
                { tag: "snooze", name: "snooze", answer: "snooze", launched: 0 },
                { tag: "dismiss", name: "dismiss", answer: "dismiss", launched: 0 }
            ]
        }

        function test_answer(data) {
            var event = dialog(3, Alarm.Calendar, "Meeting")
            reminders.dialogs = [event]
            var n = notification(event)
            verify(FakeBus.call(action(n, data.name)))
            compare(event.answer, data.answer)
            compare(Lipstick.LaunchLog.launched.length, data.launched)
            if (data.launched > 0) {
                compare(Lipstick.LaunchLog.launched[0], "/usr/share/applications/glacier-calendar.desktop")
            }
            verify(n.closedByApp)
            compare(notification(event), undefined)
        }

        function test_swipedAwayDismisses() {
            var event = dialog(4, Alarm.Calendar, "Meeting")
            reminders.dialogs = [event]
            // Reason 2: dismissed by the user
            notification(event).closed(2)
            compare(event.answer, "dismiss")
            compare(notification(event), undefined)
        }

        function test_severalReminders() {
            var first = dialog(5, Alarm.Calendar, "First")
            var second = dialog(6, Alarm.Calendar, "Second")
            reminders.dialogs = [first, second]
            compare(NotificationStore.published.length, 2)
            var secondNotification = notification(second)
            verify(FakeBus.call(action(notification(first), "snooze")))
            compare(first.answer, "snooze")
            compare(second.answer, "")
            verify(!secondNotification.closedByApp)

            // The dialog list changes after the answer: nothing is posted twice
            reminders.dialogs = [second]
            compare(NotificationStore.published.length, 2)
            verify(!secondNotification.closedByApp)
        }

        function test_closedByTimed() {
            var event = dialog(8, Alarm.Calendar, "Deleted event")
            reminders.dialogs = [event]
            var n = notification(event)
            reminders.dialogs = []
            verify(n.closedByApp)
            compare(event.answer, "")
        }

        function test_unknownCookie() {
            var event = dialog(9, Alarm.Calendar, "Meeting")
            reminders.dialogs = [event]
            var stale = action(notification(event), "dismiss")
            stale.arguments = ["12345"]
            verify(FakeBus.call(stale))
            compare(event.answer, "")
        }

        function test_leftoversClosed() {
            var old = createTemporaryQmlObject('import Nemo.Notifications; Notification { category: '
                                               + '"x-nemo.calendar.reminder" }', root)
            var other = createTemporaryQmlObject('import Nemo.Notifications; Notification { category: "other" }',
                                                 root)
            NotificationStore.leftovers = [old, other]
            createTemporaryObject(remindersComponent, root)
            verify(old.closedByApp)
            verify(!other.closedByApp)
        }
    }
}
