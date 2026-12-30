import QtQuick
import QtQuick.Layouts
import "../../../Services"
import "../../../Widgets"

ColumnLayout {
    id: saved

    required property NetworkBackend manager
    required property var profiles
    property bool expanded: false
    property string pending: ""

    visible: profiles.length > 0
    spacing: 12

    NetworkButton {
        text: saved.expanded ? "Hide saved networks" : "Saved networks (" + saved.profiles.length + ")"
        enabled: !saved.manager.busy && !saved.manager.editing
        onClicked: saved.expanded = !saved.expanded
    }

    Repeater {
        model: saved.expanded ? saved.profiles : []
        delegate: ColumnLayout {
            id: entry

            required property var modelData
            readonly property bool confirming: saved.pending === modelData.uuid

            Layout.fillWidth: true
            spacing: 8

            NetworkRow {
                icon: "󰤨"
                title: entry.modelData.name
                connected: entry.modelData.active
                detail: [connected ? "Active" : "Saved", entry.modelData.ssid !== title ? entry.modelData.ssid : ""].filter(Boolean).join(" · ")
                enabled: !saved.manager.busy && !saved.manager.editing
                action: entry.confirming ? "" : "Forget"
                onTriggered: {
                    saved.pending = entry.modelData.uuid;
                    saved.manager.editing = true;
                }
            }

            StyledText {
                visible: entry.confirming
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                font.pixelSize: 12
                text: "Remove this profile and its saved credentials?" + (entry.modelData.active ? " This will disconnect you." : "")
            }

            RowLayout {
                visible: entry.confirming
                Item {
                    Layout.fillWidth: true
                }
                NetworkButton {
                    text: "Cancel"
                    onClicked: saved.cancel()
                }
                NetworkButton {
                    text: "Forget network"
                    onClicked: {
                        saved.manager.run("Forgetting " + entry.modelData.name + "…", ["connection", "delete", "uuid", entry.modelData.uuid]);
                        saved.cancel();
                    }
                }
            }
        }
    }

    function cancel() {
        pending = "";
        manager.editing = false;
    }
}
