import QtQuick

// Stops an alarm that nobody answers. After `interval` the dialogs get the timeout answer (AlarmDialog.close()):
// timed snoozes the alarm up to its maximalTimeoutSnoozeCount times, then closes it.
Timer {
    // The ringing dialogs: clock alarms and countdowns
    property var dialogs: []

    interval: 60 * 1000

    // A new alarm rings for the whole interval
    onDialogsChanged: {
        if (dialogs.length > 0) {
            restart()
        } else {
            stop()
        }
    }

    onTriggered: {
        // close() removes the dialog from the list
        const expired = dialogs.slice()
        for (let i = 0; i < expired.length; i++) {
            console.log("Alarm not answered, timeout: " + expired[i].title)
            expired[i].close()
        }
    }
}
