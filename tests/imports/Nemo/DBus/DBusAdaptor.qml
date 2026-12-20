import QtQuick

// Replaces DBusAdaptor of nemo-qml-plugin-dbus: registers itself in FakeBus
QtObject {
    property string service
    property string path
    property string iface
    property string xml

    Component.onCompleted: FakeBus.adaptors.push(this)
}
