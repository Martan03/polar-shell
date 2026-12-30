import QtQuick
import QtQuick.Layouts
import "../../../Widgets"
import "../../../Services"

RowLayout {
    id: row

    required property string icon
    required property string title
    required property string detail
    required property bool connected

    property bool loading: false
    property string action: ""

    signal triggered

    spacing: 10

    Rectangle {
        implicitWidth: 34
        implicitHeight: 34
        radius: 10
        color: row.connected ? Qt.alpha(Theme.primary, 0.15) : Theme.border

        NerdIcon {
            anchors.centerIn: parent
            icon: row.icon
            color: row.connected ? Theme.primary : Theme.muted
            size: 16
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: 4

        StyledText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            textFormat: Text.PlainText
            text: row.title
            elide: Text.ElideRight
            font.bold: true
        }
        StyledText {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            textFormat: Text.PlainText
            text: row.detail
            color: row.loading ? Theme.primary : row.connected ? Theme.success : Theme.muted
            font.pixelSize: 11
            wrapMode: Text.Wrap
        }
    }

    NetworkButton {
        visible: row.action !== ""
        loading: row.loading
        text: row.action
        primary: !row.connected
        Accessible.name: (row.loading ? row.detail : row.action) + " " + row.title
        onClicked: row.triggered()
    }
}
