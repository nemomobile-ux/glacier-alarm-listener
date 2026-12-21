pragma Singleton
import QtQuick

// Delivers method calls to the DBusAdaptor objects, as the home screen calls a remote action of a notification
QtObject {
    property var adaptors: []
    // The bus name of the process: AlarmHandler registers it
    property string processName: "com.nokia.voland"

    // Returns false when no adaptor has the service, path, interface and method of the action
    function call(action) {
        for (var i = 0; i < adaptors.length; i++) {
            var adaptor = adaptors[i]
            var service = adaptor.service === "" ? processName : adaptor.service
            if (service === action.service && adaptor.path === action.path && adaptor.iface === action.iface
                    && typeof adaptor[action.method] === "function"
                    // DBusAdaptor of Qt 6 calls signals; a QML function with a var parameter fails
                    && typeof adaptor[action.method].connect === "function"
                    && adaptor.xml.indexOf('<method name="' + action.method + '">') >= 0) {
                adaptor[action.method].apply(adaptor, action.arguments)
                return true
            }
        }
        return false
    }
}
