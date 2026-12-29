import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import "../../../Services"
import "../../../Widgets"
import "../../ControlCenter/Widgets"

ColumnLayout {
    spacing: 12

    StyledText {
        text: Audio.device ? "Output device" : "No output device"
        color: Theme.muted
    }

    Flickable {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 128)
        contentHeight: outputs.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        AudioList {
            id: outputs
            width: parent.width
        }
    }

    VolumeSlider {
        Layout.fillWidth: true
        enabled: !!Audio.device
    }

    RowLayout {
        StyledText {
            Layout.fillWidth: true
            text: "Equalizer"
            font.bold: true
        }
        Controls.Switch {
            id: toggle
            implicitWidth: 50
            implicitHeight: 30
            text: "Equalizer"
            contentItem: Item {}
            padding: 3
            indicator: Rectangle {
                implicitWidth: 42
                implicitHeight: 24
                anchors.centerIn: parent
                radius: 12
                color: toggle.checked ? Theme.primary : Theme.border
                Rectangle {
                    width: 18
                    height: 18
                    x: 3 + toggle.visualPosition * 18
                    y: 3
                    radius: 9
                    color: toggle.checked ? Theme.surface : Theme.foreground
                    Behavior on x {
                        NumberAnimation {
                            duration: 140
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
            enabled: !!Audio.device
            checked: Audio.profile.enabled
            onToggled: Audio.saveEq(checked, Audio.profile.gains)
        }
    }

    Flow {
        Layout.fillWidth: true
        Layout.preferredHeight: childrenRect.height
        spacing: 6

        Repeater {
            model: Audio.eqPresets.concat([
                {
                    name: "Custom"
                }
            ])
            delegate: Controls.Button {
                id: preset

                required property int index
                required property var modelData
                readonly property bool custom: index === Audio.eqPresets.length
                readonly property bool selected: custom ? Audio.presetIndex < 0 : Audio.presetIndex === index

                text: modelData.name
                enabled: !!Audio.device && (!custom || !!Audio.customGains)
                opacity: enabled ? 1 : 0.45
                implicitWidth: contentItem.implicitWidth + 20
                implicitHeight: 30
                padding: 0
                Accessible.selected: selected

                background: Rectangle {
                    radius: height / 2
                    color: preset.selected ? Theme.primary : preset.hovered ? Theme.primaryHover : Theme.border
                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }
                }
                contentItem: StyledText {
                    text: preset.text
                    color: preset.selected ? Theme.surface : Theme.foreground
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignHCenter
                }
                onClicked: Audio.saveEq(Audio.profile.enabled, custom ? Audio.customGains : modelData.gains)
            }
        }
    }

    EqualizerGraph {
        Layout.fillWidth: true
    }

    StyledText {
        text: Audio.eqError || (Audio.profile.enabled ? "Drag to adjust · Double-click to reset a band" : "Turn on the equalizer to hear and edit the curve")
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.pixelSize: 11
        color: Audio.eqError ? Theme.error : Theme.muted
    }
}
