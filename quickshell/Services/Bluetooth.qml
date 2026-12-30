pragma Singleton
import QtQuick
import Quickshell.Io
import Quickshell.Bluetooth as Bluez

QtObject {
    id: root

    property string pairingPath: ""
    property string pairingError: ""
    property bool connecting: false

    function pair(device) {
        if (pairingPath || device.bonded)
            return;

        pairingError = "";
        pairingPath = device.dbusPath;
        connecting = false;
        pairing.exec(["python3", decodeURIComponent(Qt.resolvedUrl("../scripts/bluetooth_pair.py").toString().slice(7)),
                      pairingPath, device.icon || "unknown"]);
    }

    // Keep the request alive while BlueZ moves the device between lists.
    readonly property Process pairing: Process {
        stdout: SplitParser {
            onRead: line => root.connecting = line === "connecting"
        }
        stderr: StdioCollector {
            id: failure
        }
        onExited: code => {
            if (code !== 0)
                root.pairingError = failure.text.trim() || "Pairing failed. Please try again.";
            root.pairingPath = "";
            root.connecting = false;
        }
    }

    readonly property Bluez.BluetoothAdapter adapter: Bluez.Bluetooth.defaultAdapter
    readonly property bool hasDevice: adapter !== null
    readonly property bool isEnabled: adapter?.enabled ?? false
    readonly property bool blocked: adapter?.state === Bluez.BluetoothAdapterState.Blocked
    readonly property bool canToggle: adapter?.state === Bluez.BluetoothAdapterState.Enabled
                                      || adapter?.state === Bluez.BluetoothAdapterState.Disabled
    readonly property string connectedName: adapter?.devices.values.find(device => device.connected)?.name ?? ""

    signal powerOffRequested()

    function toggle() {
        if (!canToggle)
            return;

        if (isEnabled)
            powerOffRequested();
        adapter.enabled = !isEnabled;
    }
}
