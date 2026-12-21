import QtQuick

// Replaces Notification of nemo-qml-plugin-notifications
QtObject {
    property string category
    property string appName
    property string appIcon
    property string summary
    property string body
    property string previewSummary
    property string previewBody
    property int itemCount
    property var remoteActions: []
    property int replacesId: 0
    property bool published: false
    property bool closedByApp: false

    signal closed(int reason)

    function publish() {
        published = true
        replacesId = NotificationStore.nextId++
        NotificationStore.published.push(this)
    }

    // Reason 3: closed by a call to CloseNotification
    function close() {
        closedByApp = true
        closed(3)
    }

    // The notifications of this program; notificationsByCategory() returns nothing to an unprivileged program
    function notifications() {
        return NotificationStore.leftovers
    }

    function notificationsByCategory(category) {
        return []
    }
}
