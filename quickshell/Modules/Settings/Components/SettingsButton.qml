import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../../Services"
import "../../../Widgets"

Basic.Button {
    id: action

    property bool primary: false

    implicitWidth: contentItem.implicitWidth + 28
    implicitHeight: 34
    opacity: enabled ? 1 : 0.45
    background: Rectangle {
        radius: 11
        color: action.hovered ? Theme.primaryHover : action.primary ? Theme.primary : Theme.border
    }

    contentItem: StyledText {
        text: action.text
        color: action.primary && !action.hovered ? Theme.surface : Theme.foreground
        horizontalAlignment: Text.AlignHCenter
    }
}
