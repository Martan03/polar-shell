import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Basic
import "../../../Services"
import "../../../Widgets"

ColumnLayout {
    id: wifi

    required property var device
    required property NetworkBackend manager
    property string editingBssid: ""
    property bool expanded: false
    readonly property var networks: device.networks

    spacing: 14

    function edit(bssid) {
        editingBssid = bssid;
        manager.editing = !!bssid;
    }

    StyledText {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        visible: text !== ""
        color: Theme.muted
        font.pixelSize: 12
        text: !wifi.device.managed ? wifi.device.iface + " is unmanaged" : !wifi.networks.length ? "No networks found. Try scanning again." : wifi.manager.state.wifi.length > 1 ? wifi.device.iface : ""
    }

    Repeater {
        model: wifi.device.managed ? wifi.networks : []
        delegate: ColumnLayout {
            id: entry

            required property int index
            required property var modelData
            readonly property var ap: modelData
            readonly property bool editing: wifi.editingBssid === ap.bssid

            visible: index < 4 || wifi.expanded
            Layout.fillWidth: true
            spacing: 8

            NetworkRow {
                icon: entry.ap.signal > 75 ? "󰤨" : entry.ap.signal > 50 ? "󰤥" : entry.ap.signal > 25 ? "󰤢" : "󰤟"
                title: entry.ap.name
                connected: entry.ap.connected
                enabled: !wifi.manager.busy && !wifi.manager.editing

                readonly property bool needsProfile: !entry.ap.uuid && ["Enterprise", "WEP"].includes(entry.ap.security)

                detail: {
                    const ap = entry.ap;
                    const state = connected ? "Connected" : ap.uuid ? "Saved" : needsProfile ? "Profile required" : "";
                    const auth = ["Open", "Enhanced open"].includes(ap.security) ? "No password" : ap.security === "Enterprise" ? "Enterprise sign-in" : "Password protected";
                    return [state, ap.signal + "%", auth, ap.security === "Enterprise" ? "" : ap.security, connected ? wifi.device.ip : ""].filter(Boolean).join(" · ");
                }
                action: entry.editing ? "" : connected ? "Disconnect" : needsProfile ? "" : "Connect"
                onTriggered: {
                    if (connected)
                        wifi.manager.run("Disconnecting…", ["device", "disconnect", wifi.device.iface]);
                    else if (!entry.ap.uuid && entry.ap.security.startsWith("WPA"))
                        wifi.edit(entry.ap.bssid);
                    else
                        wifi.manager.join(wifi.device.iface, entry.ap);
                }
            }

            ColumnLayout {
                visible: entry.editing
                Layout.fillWidth: true
                onVisibleChanged: {
                    if (visible)
                        passphrase.forceActiveFocus();
                    else
                        passphrase.clear();
                }

                Basic.TextField {
                    id: passphrase

                    Layout.fillWidth: true
                    implicitHeight: 34
                    leftPadding: 10

                    echoMode: TextInput.Password
                    placeholderText: "Wi-Fi password"
                    color: Theme.foreground
                    placeholderTextColor: Theme.muted
                    font.family: Theme.font
                    font.pixelSize: 12

                    background: Rectangle {
                        color: Theme.surface
                        border.color: passphrase.activeFocus ? Theme.primary : Theme.border
                        radius: 8
                    }
                    onAccepted: if (join.enabled)
                        join.clicked()
                    Keys.onEscapePressed: wifi.edit("")
                }
                RowLayout {
                    Item {
                        Layout.fillWidth: true
                    }
                    NetworkButton {
                        text: "Cancel"
                        onClicked: wifi.edit("")
                    }
                    NetworkButton {
                        id: join
                        text: "Join"
                        primary: true
                        enabled: passphrase.text.length > 0 && !wifi.manager.busy
                        onClicked: {
                            wifi.manager.join(wifi.device.iface, entry.ap, passphrase.text);
                            wifi.edit("");
                        }
                    }
                }
            }
        }
    }

    NetworkButton {
        visible: wifi.networks.length > 4
        enabled: !wifi.manager.editing
        text: wifi.expanded ? "Show fewer" : "Show all " + wifi.networks.length + " networks"
        onClicked: wifi.expanded = !wifi.expanded
    }
}
