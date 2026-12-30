pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth as Bluez
import "../../../Services"
import "../../../Widgets"
import "../Components"

ColumnLayout {
    id: root

    spacing: 14

    readonly property var adapter: Bluetooth.adapter
    property Bluez.BluetoothAdapter scanningAdapter: null

    function stopScan() {
        const current = scanningAdapter;
        scanningAdapter = null;
        scanTimer.stop();
        if (current && current.state === Bluez.BluetoothAdapterState.Enabled && current.discovering)
            current.discovering = false;
    }

    readonly property var poweredAdapter: adapter?.state === Bluez.BluetoothAdapterState.Enabled ? adapter : null

    function scan() {
        if (!poweredAdapter || poweredAdapter.discovering || scanningAdapter)
            return;

        scanningAdapter = poweredAdapter;
        scanningAdapter.discovering = true;
        scanTimer.restart();
    }

    Connections {
        target: Bluetooth
        function onPowerOffRequested() {
            root.stopScan();
        }
    }

    onPoweredAdapterChanged: {
        stopScan();
        scan();
    }
    Component.onCompleted: scan()
    Component.onDestruction: stopScan()

    Timer {
        id: scanTimer
        interval: 30000
        onTriggered: root.stopScan()
    }

    SettingsCard {
        RowLayout {
            Layout.fillWidth: true
            ColumnLayout {
                Layout.fillWidth: true
                StyledText {
                    text: "Bluetooth"
                    font.bold: true
                }
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    color: Theme.muted
                    text: !Bluetooth.hasDevice ? "No Bluetooth adapter found" : Bluetooth.blocked ? "Bluetooth is blocked" : !Bluetooth.canToggle ? "Changing power state…" : root.adapter?.enabled ? root.adapter.name : "Off"
                }
            }
            IconButton {
                icon: ""
                Accessible.name: "Scan for Bluetooth devices"
                visible: Bluetooth.isEnabled
                enabled: !!root.poweredAdapter && !root.poweredAdapter.discovering && !root.scanningAdapter
                opacity: enabled ? 1 : 0.45
                onClicked: root.scan()
            }
            SettingsSwitch {
                Accessible.name: "Bluetooth"
                checked: Bluetooth.isEnabled
                enabled: Bluetooth.canToggle
                opacity: enabled ? 1 : 0.45
                onToggled: Bluetooth.toggle()
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        color: Theme.error
        text: Bluetooth.pairingError
        visible: text !== "" && Bluetooth.isEnabled
    }

    component DeviceList: SettingsCard {
        id: section

        required property bool saved
        readonly property bool scanning: root.adapter?.discovering ?? false

        visible: Bluetooth.isEnabled

        RowLayout {
            StyledText {
                Layout.fillWidth: true
                text: section.saved ? "My devices" : "Nearby devices"
                font.bold: true
            }
            StyledText {
                visible: !section.saved && section.scanning
                text: "Scanning…"
                color: Theme.primary
                font.pixelSize: 12
            }
        }

        StyledText {
            visible: devices.count === 0 && (section.saved || !section.scanning)
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Theme.muted
            text: section.saved ? "No paired devices" : "Put your device in pairing mode and press refresh."
        }

        Repeater {
            id: devices
            model: root.adapter?.enabled ? root.adapter.devices.values.filter(device => device.bonded === section.saved) : []
            delegate: DeviceRow {
                required property var modelData
                device: modelData
            }
        }
    }

    DeviceList {
        saved: true
    }
    DeviceList {
        saved: false
    }
}
