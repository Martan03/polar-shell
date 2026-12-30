import QtQuick
import QtQuick.Layouts
import "../../../Services"

Rectangle {
    default property alias content: layout.data

    Layout.fillWidth: true
    implicitHeight: layout.implicitHeight + 40
    color: Theme.surface
    radius: 18

    ColumnLayout {
        id: layout
        x: 20
        y: 20
        width: parent.width - 40
        spacing: 14
    }
}
