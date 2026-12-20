import QtQuick

// Replaces LauncherItem of lipstick: records the launch
QtObject {
    property string filePath

    function launchApplication() {
        LaunchLog.launched.push(filePath)
    }
}
