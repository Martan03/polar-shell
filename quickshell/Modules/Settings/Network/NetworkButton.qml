import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../../Services"
import "../../../Widgets"

Basic.Button {
    id: button

    property bool primary: false
    property bool loading: false

    implicitHeight: 30
    implicitWidth: contentItem.implicitWidth + 22
    opacity: enabled || loading ? 1 : 0.45
    padding: 0

    background: Rectangle {
        radius: 9
        color: button.hovered ? Theme.primaryHover : button.primary ? Theme.primary : Theme.border
        border.color: button.visualFocus ? Theme.primary : "transparent"
    }

    contentItem: StyledText {
        opacity: button.loading ? 0 : 1
        text: button.text
        font.pixelSize: 12
        horizontalAlignment: Text.AlignHCenter
        color: button.primary && !button.hovered ? Theme.surface : Theme.foreground
    }

    Basic.BusyIndicator {
        anchors.centerIn: parent
        width: 18
        height: 18
        padding: 0
        running: button.loading
        visible: running
        palette.dark: button.primary ? Theme.surface : Theme.primary
    }
}
