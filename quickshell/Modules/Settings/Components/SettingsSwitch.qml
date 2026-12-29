import QtQuick
import QtQuick.Controls.Basic as Basic
import "../../../Services"

Basic.Switch {
    id: toggle
    padding: 2
    indicator: Rectangle {
        implicitWidth: 40
        implicitHeight: 22
        radius: 11
        color: toggle.checked ? Theme.primary : Theme.border
        Rectangle {
            x: 3 + toggle.visualPosition * 18
            y: 3
            width: 16
            height: 16
            radius: 8
            color: toggle.checked ? Theme.surface : Theme.foreground
        }
    }
}
