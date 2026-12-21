pragma Singleton
import QtQuick

QtObject {
    property int nextId: 1
    property var published: []
    // Notifications of an earlier run, returned by notifications()
    property var leftovers: []
}
