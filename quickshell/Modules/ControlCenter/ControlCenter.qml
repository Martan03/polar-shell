import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../Services"
import "../../Widgets"
import "Widgets"

Popup {
    id: root

    anchorEdges: Qt.RightEdge | Qt.BottomEdge
    implicitWidth: 325
    implicitHeight: content.implicitHeight + 40 + popupGap

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 20

        spacing: 20

        RowLayout {
            Layout.fillWidth: true
            spacing: 15

            Rectangle {
                implicitWidth: 30
                implicitHeight: 30
                radius: width / 2
                color: Theme.primary

                StyledText {
                    anchors.centerIn: parent
                    text: ""
                    color: Theme.surface
                }
            }

            StyledText {
                Layout.fillWidth: true
                text: Quickshell.env("USER")
                font.pixelSize: 15
            }

            IconButton {
                icon: ""
                size: 36
                onClicked: {
                    root.closePopup();
                    GlobalState.settingsRequested();
                }
            }

            IconButton {
                icon: ""
                size: 40
                onClicked: {
                    root.visible = false;
                    GlobalState.powerMenuVisible = true;
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 15

            NetworkToggle {}

            BluetoothToggle {}
        }

        PowerSwitcher {}

        RowLayout {
            Layout.fillWidth: true
            spacing: 15

            DoNotDisturb {}
            VpnToggle {}
            CaptureToggle {}
            ColorPicker {
                onRequestHide: root.visible = false
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 15

            BrightnessSlider {
                Layout.fillWidth: true
                backend: "external"
                device: "1"
            }

            AudioWidget {
                Layout.fillWidth: true
            }

            AudioWidget {
                Layout.fillWidth: true
                type: "source"
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            Mako.register();
            Network.register();
            Vpn.register();
        } else {
            Mako.unregister();
            Network.unregister();
            Vpn.unregister();
        }
    }
}
