import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../../../Services"
import "../../../Widgets"
import "../Components"

ColumnLayout {
    id: page
    spacing: 14

    property var summary: null

    Process {
        id: reader
        command: ["python3", decodeURIComponent(Qt.resolvedUrl("../../../scripts/system_info.py").toString().slice(7))]
        running: true
        stdout: SplitParser {
            onRead: line => page.summary = JSON.parse(line)
        }
    }

    SettingsCard {
        RowLayout {
            spacing: 14
            Rectangle {
                implicitWidth: 48
                implicitHeight: 48
                radius: 14
                color: Qt.alpha(Theme.primary, 0.15)
                NerdIcon {
                    anchors.centerIn: parent
                    icon: ""
                    size: 23
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4
                StyledText {
                    text: "Polar Shell"
                    font.pixelSize: 18
                    font.bold: true
                }
                StyledText {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    text: reader.running ? "Reading system information…" : page.summary?.os ?? "Could not read system information."
                    color: Theme.muted
                }
            }
            IconButton {
                icon: ""
                Accessible.name: "Refresh system information"
                enabled: !reader.running
                onClicked: reader.running = true
            }
        }
    }

    component SummaryCard: SettingsCard {
        id: card

        required property string title
        required property var rows

        StyledText {
            text: card.title
            font.bold: true
        }
        Repeater {
            model: card.rows.filter(row => !!row[1])
            delegate: RowLayout {
                required property var modelData
                spacing: 12
                StyledText {
                    Layout.preferredWidth: 110
                    Layout.alignment: Qt.AlignTop
                    text: modelData[0]
                    color: Theme.muted
                    font.pixelSize: 12
                }
                StyledText {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: String(modelData[1])
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignRight
                    font.pixelSize: 12
                }
            }
        }
    }

    SummaryCard {
        visible: !!page.summary
        title: "Hardware"
        rows: page.summary?.hardware ?? []
    }

    SummaryCard {
        visible: !!page.summary
        title: "Software"
        rows: page.summary?.software ?? []
    }
}
