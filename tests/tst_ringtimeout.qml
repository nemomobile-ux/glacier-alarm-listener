import QtQuick
import QtTest
import "../src/qml/components"

Item {
    id: root

    // Replaces AlarmDialogObject of nemo-qml-plugin-alarms
    Component {
        id: dialogComponent
        QtObject {
            property string title
            property int closes: 0
            function close() { closes++ }
        }
    }

    Component {
        id: timeoutComponent
        RingTimeout {
            interval: 200
        }
    }

    Component {
        id: defaultComponent
        RingTimeout {}
    }

    TestCase {
        name: "RingTimeout"

        function dialog(title) {
            return createTemporaryObject(dialogComponent, root, { title: title })
        }

        function test_defaultInterval() {
            var timeout = createTemporaryObject(defaultComponent, root)
            compare(timeout.interval, 60 * 1000)
        }

        function test_notRunningWithoutDialogs() {
            var timeout = createTemporaryObject(timeoutComponent, root)
            verify(!timeout.running)
        }

        // Nobody answers: every ringing dialog gets the timeout answer once
        function test_closeAfterInterval() {
            var timeout = createTemporaryObject(timeoutComponent, root)
            var first = dialog("first")
            var second = dialog("second")
            timeout.dialogs = [first, second]
            verify(timeout.running)
            compare(first.closes, 0)
            tryCompare(first, "closes", 1, 2000)
            compare(second.closes, 1)
            verify(!timeout.running)
            wait(400)
            compare(first.closes, 1)
        }

        // Answered by the user before the timeout: nothing is closed
        function test_answeredStops() {
            var timeout = createTemporaryObject(timeoutComponent, root)
            var first = dialog("first")
            timeout.dialogs = [first]
            verify(timeout.running)
            timeout.dialogs = []
            verify(!timeout.running)
            wait(400)
            compare(first.closes, 0)
        }

        // A new alarm while another rings: both ring the whole interval from the new one
        function test_newDialogRestarts() {
            var timeout = createTemporaryObject(timeoutComponent, root, { interval: 400 })
            var first = dialog("first")
            var second = dialog("second")
            timeout.dialogs = [first]
            wait(250)
            timeout.dialogs = [first, second]
            wait(250)
            compare(first.closes, 0)
            tryCompare(second, "closes", 1, 2000)
            compare(first.closes, 1)
        }
    }
}
