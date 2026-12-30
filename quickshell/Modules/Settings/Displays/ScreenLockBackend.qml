import QtQuick
import Quickshell.Io

Process {
    id: backend

    property var settings: null
    property string message: ""
    property bool failed: false

    function request(change) {
        if (running)
            return;
        failed = false;
        message = "";
        const path = decodeURIComponent(Qt.resolvedUrl("../../../scripts/screen_lock.py").toString().slice(7));
        const args = ["python3", path];
        if (change)
            args.push(JSON.stringify(change));
        exec(args);
    }

    stdout: SplitParser {
        onRead: line => {
            const result = JSON.parse(line);
            backend.failed = !!result.error;
            backend.message = result.error || result.message;
            if (result.state)
                backend.settings = result.state;
        }
    }

    onExited: code => {
        if (code) {
            failed = true;
            message = "Could not read the screen lock settings.";
        }
    }
}
