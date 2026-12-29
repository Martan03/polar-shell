import QtQuick
import Quickshell.Io

Item {
    id: backend

    visible: false

    property var state: null
    property string error: ""
    property string activity: ""
    property string vpnUuid: ""
    property bool awaitingStatus: false
    property bool editing: false

    readonly property bool busy: activity !== ""
    readonly property bool reading: poll.running

    function refresh() {
        if ((!busy || awaitingStatus) && !poll.running && !editing) {
            poll.verifying = awaitingStatus;
            poll.running = true;
        }
    }

    function run(label, args, options = {}) {
        if (busy)
            return;

        error = "";
        vpnUuid = options.vpnUuid || "";
        activity = label;

        const password = options.password || "";
        action.password = password;
        action.stdinEnabled = password !== "";
        action.exec(["nmcli", "--wait", "35"].concat(password ? ["--ask"] : [], args));
    }

    function setWifi(enabled) {
        run("Updating Wi-Fi…", ["radio", "wifi", enabled ? "on" : "off"]);
    }

    function join(iface, network, password = "") {
        const args = network.uuid ? ["connection", "up", "uuid", network.uuid, "ifname", iface] : ["device", "wifi", "connect", network.bssid, "ifname", iface, "private", "yes"];
        run("Connecting to " + network.name + "…", args, {
            password
        });
    }

    Component.onCompleted: refresh()

    Timer {
        interval: 6000
        repeat: true
        running: true
        onTriggered: backend.refresh()
    }

    Timer {
        id: afterAction
        interval: 1000
        onTriggered: backend.refresh()
    }

    Process {
        id: poll

        property bool verifying: false
        property string previous: ""

        command: ["python3", decodeURIComponent(Qt.resolvedUrl("../../../scripts/network.py").toString().slice(7))]
        stdout: SplitParser {
            onRead: line => {
                if (backend.editing || (backend.busy && !poll.verifying) || poll.previous === line)
                    return;
                if (!backend.state)
                    backend.error = "";

                backend.state = JSON.parse(line);
                poll.previous = line;
            }
        }
        stderr: StdioCollector {
            id: pollError
        }
        onExited: code => {
            if (verifying) {
                backend.awaitingStatus = false;
                backend.activity = "";
                backend.vpnUuid = "";
            } else if (backend.awaitingStatus) {
                Qt.callLater(backend.refresh);
                return;
            }

            if (code !== 0 && !backend.editing && !backend.busy) {
                previous = "";
                backend.state = null;
                backend.error = pollError.text.trim() || "NetworkManager is unavailable.";
            }
        }
    }

    Process {
        id: action
        property string password: ""

        onStarted: {
            if (password) {
                write(password + "\n");
                password = "";
                stdinEnabled = false;
            }
        }
        stdout: SplitParser {
            onRead: line => {}
        }
        stderr: StdioCollector {
            id: actionError
        }
        onExited: code => {
            password = "";
            backend.awaitingStatus = code === 0;
            if (code !== 0) {
                backend.activity = "";
                backend.error = actionError.text.trim() || "NetworkManager could not complete the request.";
            }

            backend.refresh();
            afterAction.restart();
        }
    }
}
