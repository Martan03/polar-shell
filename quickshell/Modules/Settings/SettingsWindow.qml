import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Basic
import "../../Services"
import "../../Widgets"
import "Components"
import "About"
import "Bluetooth"
import "Displays"
import "Network"
import "Sound"

Window {
    id: root

    title: "Polar Settings"
    color: Theme.background
    width: 800
    height: Math.min(760, Math.max(610, Screen.height - 100))
    minimumWidth: 580
    minimumHeight: 420
    visible: false

    readonly property var categories: [
        {
            title: "Network",
            icon: "󰈀",
            page: networkPage
        },
        {
            title: "Bluetooth",
            icon: "󰂯",
            page: bluetoothPage
        },
        {
            title: "Displays",
            icon: "",
            page: displayPage
        },
        {
            title: "Sound",
            icon: "",
            page: soundPage
        },
        {
            title: "About",
            icon: "",
            page: aboutPage
        },
    ]
    property int selected: 0

    Connections {
        target: Bluetooth
        function onHasDeviceChanged() {
            if (!Bluetooth.hasDevice && root.categories[root.selected].page === bluetoothPage)
                root.selected = 0;
        }
    }

    Component {
        id: aboutPage
        AboutSettings {}
    }

    Component {
        id: bluetoothPage
        BluetoothSettings {}
    }

    Component {
        id: soundPage
        SettingsCard {
            SoundSettings {
                Layout.fillWidth: true
            }
        }
    }

    DisplayBackend {
        id: displays
        active: root.visible && root.categories[root.selected].page === displayPage
    }

    ScreenLockBackend {
        id: screenLock
    }

    Component {
        id: displayPage
        ColumnLayout {
            spacing: 14
            SettingsCard {
                DisplaySettings {
                    Layout.fillWidth: true
                    backend: displays
                }
            }
            ScreenLockSettings {
                backend: screenLock
            }
        }
    }

    Component {
        id: networkPage
        NetworkSettings {}
    }

    Connections {
        target: GlobalState
        function onSettingsRequested() {
            root.show();
            root.raise();
            root.requestActivate();
        }
    }

    Shortcut {
        sequence: "Escape"
        onActivated: root.close()
    }

    Rectangle {
        id: sidebar
        width: 166
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        color: Theme.surface

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 4

            StyledText {
                Layout.leftMargin: 10
                Layout.topMargin: 14
                Layout.bottomMargin: 12
                text: "Settings"
                font.pixelSize: 20
                font.bold: true
            }

            Repeater {
                model: root.categories
                delegate: Rectangle {
                    id: category

                    required property int index
                    required property var modelData
                    readonly property bool selected: root.selected === index

                    visible: modelData.page !== bluetoothPage || Bluetooth.hasDevice
                    Layout.fillWidth: true
                    implicitHeight: 32
                    radius: 8
                    color: selected ? Theme.primary : hover.hovered ? Theme.border : "transparent"

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        NerdIcon {
                            width: 16
                            anchors.verticalCenter: parent.verticalCenter
                            icon: category.modelData.icon
                            color: category.selected ? Theme.surface : Theme.primary
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: category.modelData.title
                            font.pixelSize: 12
                            color: category.selected ? Theme.surface : Theme.foreground
                        }
                    }

                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: root.selected = category.index
                    }
                }
            }
            Item {
                Layout.fillHeight: true
            }
        }
    }

    ColumnLayout {
        anchors.left: sidebar.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 24
        spacing: 18

        RowLayout {
            StyledText {
                Layout.fillWidth: true
                text: root.categories[root.selected].title
                font.pixelSize: 22
                font.bold: true
            }
            IconButton {
                icon: ""
                size: 32
                onClicked: root.close()
            }
        }

        Flickable {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: page.height
            boundsBehavior: Flickable.StopAtBounds
            Basic.ScrollBar.vertical: Basic.ScrollBar {
                visible: size < 1
                padding: 2
                background: null
                contentItem: Rectangle {
                    implicitWidth: 4
                    radius: 2
                    color: Theme.muted
                }
            }

            Loader {
                id: page
                onLoaded: scroll.contentY = 0
                width: scroll.width
                active: root.visible
                sourceComponent: root.categories[root.selected].page
            }
        }
    }
}
