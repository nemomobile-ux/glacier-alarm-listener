import QtQuick
import QtQuick.Window

import Nemo.Controls
import Nemo.Alarms

import "pages"
import "components"

ApplicationWindow {
    id: app

    title: mainPage.title

    // Closed by the user without an answer: quit as before; timed opens the dialogs again
    onVisibleChanged: {
        if (!visible && reminders.fullScreenDialogs.length > 0) {
            Qt.quit()
        }
    }

    ReminderNotifications {
        id: reminders
        dialogs: alarmHandler.activeDialogs

        // The window starts hidden (--prestart) and shows only clock alarms and countdowns
        onFullScreenDialogsChanged: {
            if (fullScreenDialogs.length > 0) {
                app.show()
                app.raise()
            } else {
                app.hide()
            }
        }
    }

    RingTimeout {
        dialogs: reminders.fullScreenDialogs
    }

    AlarmHandler {
        id: alarmHandler
        property var activeClockDialogs: []

        onActiveDialogsChanged: {
            if (activeDialogs.length === 0) {
                console.log("All dialogs was dismissed or snozed")
                Qt.quit();
            }

            var wakeups = countDialogsIfType(activeDialogs, Alarm.WakeUp)
            var non_wakeups = (activeDialogs.length - wakeups);
            console.log("Number of non wakeup events: " + non_wakeups)
            if (non_wakeups <= 0) {

                console.log("Dismiss wakeUp events")
                while (activeDialogs.length > 0) {
                    activeDialogs[0].dismiss()
                }
            }
        }

        onError: {
            console.log("AlarmHandler error: " + message)
        }
    }

    function countDialogsIfType(dialogs, type) {
        var c = 0;
        for (var i = 0; i < dialogs.length; i++) {
            if (dialogs[i].type === type) {
                c = c + 1;
            }
        }
        return c;
    }



    initialPage: MainPage {
        id: mainPage
    }

}
