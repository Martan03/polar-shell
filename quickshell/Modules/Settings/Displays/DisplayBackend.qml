import QtQuick
import Quickshell.Io

Item {
    id: backend

    required property bool active

    property var outputs: []
    property string message: ""
    property bool failed: false
    property int seconds: 0
    property bool busy: false
    property bool testing: false
    property bool refreshPending: false

    function request(action, draft) {
        if (busy) {
            if (action === "list")
                refreshPending = true;
            return;
        }

        failed = false;
        message = "";
        testing = action === "apply";

        const path = decodeURIComponent(Qt.resolvedUrl("../../../scripts/displays.py").toString().slice(7));
        const args = ["python3", path, action];
        if (testing)
            args.push(JSON.stringify({
                original: outputs,
                draft
            }));

        busy = true;
        helper.exec(args);
    }

    function finish(keep) {
        helper.write(keep ? "keep\n" : "revert\n");
        seconds = 0;
    }

    Component.onCompleted: {
        if (!active)
            request("restore");
    }
    onActiveChanged: {
        if (active)
            request("list");
        else if (testing && busy)
            finish(false);
    }

    Timer {
        interval: 1000
        repeat: true
        running: backend.seconds > 0
        onTriggered: backend.seconds--
    }

    Process {
        id: helper
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                const result = JSON.parse(line);
                if (result.confirm) {
                    if (backend.active)
                        backend.seconds = result.confirm;
                    else
                        backend.finish(false);
                } else if (result.error) {
                    backend.failed = true;
                    backend.message = result.error;
                } else {
                    backend.outputs = result.outputs;
                    backend.message = result.message;
                }
            }
        }
        onExited: code => {
            backend.busy = false;
            backend.seconds = 0;
            backend.testing = false;

            if (backend.refreshPending) {
                backend.refreshPending = false;
                Qt.callLater(() => backend.request("list"));
            }
            if (code && !backend.message) {
                backend.failed = true;
                backend.message = "Could not read the display configuration.";
            }
        }
    }
}
