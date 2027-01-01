import QtQuick
import QtQuick.Layouts
import "../../Widgets"

Popup {
    id: root

    preferredWidth: 400
    preferredHeight: content.implicitHeight + 40

    ColumnLayout {
        id: content

        anchors.fill: parent
        anchors.margins: 20
        spacing: 20

        WeatherView {
            Layout.fillWidth: true
        }
    }
}
