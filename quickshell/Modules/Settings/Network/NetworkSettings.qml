import QtQuick
import QtQuick.Layouts
import "../../../Services"
import "../../../Widgets"
import "../Components"

ColumnLayout {
    id: page
    spacing: 14

    readonly property var network: backend.state
    property var expandedInterfaces: []

    onNetworkChanged: expandedInterfaces = expandedInterfaces.filter(iface => network?.wired.some(d => d.connected && d.iface === iface))

    NetworkBackend {
        id: backend
    }

    component Section: StyledText {
        Layout.fillWidth: true
        font.bold: true
    }

    component Note: StyledText {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        font.pixelSize: 12
        wrapMode: Text.Wrap
        color: Theme.muted
    }

    SettingsCard {
        RowLayout {
            Section {
                text: "Ethernet"
            }
            IconButton {
                icon: ""
                enabled: !backend.busy && !backend.reading && !backend.editing
                Accessible.name: "Refresh network status"
                onClicked: {
                    backend.error = "";
                    backend.refresh();
                }
            }
        }

        Note {
            visible: !page.network
            text: backend.error || "Reading network status…"
            color: backend.error ? Theme.error : Theme.muted
        }

        Note {
            visible: !!page.network && !page.network.wired.length
            text: "No wired adapter detected"
        }

        Repeater {
            model: page.network?.wired ?? []
            delegate: ColumnLayout {
                id: wired
                Layout.fillWidth: true
                spacing: 10

                required property var modelData
                readonly property var device: modelData
                readonly property var details: [
                    {
                        label: "IPv4",
                        value: wired.device.ip
                    },
                    {
                        label: "Gateway",
                        value: wired.device.gateway
                    },
                    {
                        label: "DNS",
                        value: wired.device.dns
                    },
                    {
                        label: "IPv6",
                        value: wired.device.ipv6
                    }
                ].filter(item => !!item.value)
                readonly property bool expanded: device.connected && page.expandedInterfaces.includes(device.iface)

                NetworkRow {
                    icon: "󰈀"
                    title: wired.device.name || wired.device.iface
                    connected: wired.device.connected
                    action: !connected || !wired.details.length ? "" : wired.expanded ? "Hide details" : "Show details"
                    onTriggered: {
                        const iface = wired.device.iface;
                        page.expandedInterfaces = wired.expanded ? page.expandedInterfaces.filter(i => i !== iface) : page.expandedInterfaces.concat(iface);
                    }
                    detail: {
                        const d = wired.device;
                        const status = !d.managed ? "Unmanaged" : connected ? "Connected" : d.connecting ? "Connecting" : !d.carrier ? "Cable unplugged" : "Disconnected";
                        const speed = d.speed >= 1000 ? d.speed / 1000 + " Gbps" : d.speed + " Mbps";
                        return [status, d.name ? d.iface : "", d.speed && connected ? speed : ""].filter(Boolean).join(" · ");
                    }
                }

                Rectangle {
                    visible: wired.expanded
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Theme.border
                }

                Repeater {
                    model: wired.expanded ? wired.details : []
                    delegate: RowLayout {
                        required property var modelData

                        Note {
                            Layout.preferredWidth: 72
                            Layout.fillWidth: false
                            text: modelData.label
                        }
                        Note {
                            text: modelData.value || ""
                            horizontalAlignment: Text.AlignRight
                            color: Theme.foreground
                        }
                    }
                }
            }
        }
    }

    SettingsCard {
        visible: !!page.network?.wifi.length

        RowLayout {
            Section {
                text: "Wi-Fi"
            }
            IconButton {
                icon: ""
                Accessible.name: "Scan for Wi-Fi networks"
                visible: !!page.network?.enabled
                enabled: !backend.busy && !backend.editing
                onClicked: backend.run("Scanning…", ["device", "wifi", "rescan"])
            }
            SettingsSwitch {
                Accessible.name: "Wi-Fi"
                checked: !!page.network?.enabled
                enabled: !!page.network?.hardwareEnabled && !backend.busy && !backend.editing
                onToggled: {
                    backend.setWifi(checked);
                    checked = Qt.binding(() => !!page.network?.enabled);
                }
            }
        }

        Note {
            visible: !backend.vpnUuid && text.length > 0
            text: backend.error || backend.activity
            color: backend.error ? Theme.error : Theme.muted
        }

        Note {
            visible: !page.network?.enabled || !page.network?.hardwareEnabled
            text: page.network?.hardwareEnabled ? "Wi-Fi is off" : "Wi-Fi is blocked by a hardware switch"
        }

        Repeater {
            model: page.network?.enabled ? page.network.wifi.length : 0
            delegate: WifiNetworks {
                required property int index

                Layout.fillWidth: true
                device: page.network.wifi[index]
                manager: backend
            }
        }

        SavedWifi {
            Layout.fillWidth: true
            manager: backend
            profiles: page.network?.savedWifi ?? []
        }
    }

    SettingsCard {
        visible: !!page.network

        Section {
            text: "VPN profiles"
        }

        Note {
            visible: !page.network?.vpns.length
            text: "No VPN or WireGuard profiles saved in NetworkManager."
        }

        Repeater {
            model: page.network?.vpns ?? []
            delegate: ColumnLayout {
                id: vpn
                Layout.fillWidth: true
                spacing: 8

                required property var modelData
                readonly property bool targeted: backend.vpnUuid === modelData.uuid

                NetworkRow {
                    enabled: !backend.busy && !backend.editing
                    loading: vpn.targeted && backend.busy
                    icon: "󰖂"
                    title: modelData.name
                    connected: modelData.connected
                    detail: {
                        const status = loading ? backend.activity : connected ? "Connected" : modelData.connecting ? "Connecting…" : "Disconnected";
                        return [modelData.type, status, modelData.ip].filter(Boolean).join(" · ");
                    }
                    action: connected || modelData.connecting ? "Disconnect" : "Connect"
                    onTriggered: {
                        const up = !connected && !modelData.connecting;
                        backend.run(up ? "Connecting…" : "Disconnecting…", ["connection", up ? "up" : "down", "uuid", modelData.uuid], {
                            vpnUuid: modelData.uuid
                        });
                    }
                }

                Note {
                    visible: vpn.targeted && text.length > 0
                    text: backend.error
                    color: Theme.error
                }
            }
        }
    }
}
