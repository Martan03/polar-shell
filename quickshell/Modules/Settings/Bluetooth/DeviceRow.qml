import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth as Bluez
import "../Network"
import "../../../Services"

RowLayout {
    id: row

    required property Bluez.BluetoothDevice device
    readonly property bool activeRequest: Bluetooth.pairingPath === device.dbusPath
    readonly property bool pairing: activeRequest ? !Bluetooth.connecting : device.pairing
    readonly property bool connecting: activeRequest ? Bluetooth.connecting : device.state === Bluez.BluetoothDeviceState.Connecting
    readonly property bool disconnecting: device.state === Bluez.BluetoothDeviceState.Disconnecting
    property bool confirming: false

    Layout.fillWidth: true
    spacing: 8

    NetworkRow {
        id: entry
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        icon: "󰂯"
        title: row.device.name || row.device.address
        connected: row.device.bonded && row.device.connected && !row.activeRequest
        loading: !row.pairing && (row.connecting || row.disconnecting)
        enabled: row.confirming || (!loading && !row.device.blocked && (row.device.bonded || !Bluetooth.pairingPath || row.activeRequest))
        detail: {
            const device = row.device;
            const status = device.blocked ? "Blocked" : row.pairing ? "Pairing…"
                : row.connecting ? "Connecting…" : row.disconnecting ? "Disconnecting…"
                : entry.connected ? "Connected" : device.bonded ? "Paired" : "Available";
            return device.address + " · " + status;
        }
        action: row.confirming ? "Cancel" : row.pairing ? "Cancel pairing"
            : entry.connected ? "Disconnect" : row.device.bonded ? "Connect" : "Pair"
        onTriggered: {
            if (row.confirming)
                row.confirming = false;
            else if (row.activeRequest)
                Bluetooth.pairing.signal(15);
            else if (row.pairing)
                row.device.cancelPair();
            else if (entry.connected)
                row.device.disconnect();
            else if (row.device.bonded)
                row.device.connect();
            else
                Bluetooth.pair(row.device);
        }
    }
    NetworkButton {
        visible: row.device.bonded
        enabled: !row.connecting && !row.disconnecting && !row.pairing
        text: row.confirming ? "Confirm forget" : "Forget"
        onClicked: {
            if (row.confirming)
                row.device.forget();
            else
                row.confirming = true;
        }
    }
}
