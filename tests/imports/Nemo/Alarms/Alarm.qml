import QtQuick

// Replaces the Alarm type of nemo-qml-plugin-alarms: only its type values
QtObject {
    enum Type {
        Calendar,
        Clock,
        Countdown,
        Reminder
    }
}
