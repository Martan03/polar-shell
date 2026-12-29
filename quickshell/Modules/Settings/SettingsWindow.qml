import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import "../../Services"
import "../../Widgets"

Window {
    id: root

    title: "Polar Settings"
    color: Theme.background
    width: 800
    height: 610
    minimumWidth: 580
    minimumHeight: 420
    visible: false

    readonly property var categories: [
        { title: "Sound", icon: "", page: soundPage }
    ]
    property int selected: 0

    Component {
        id: soundPage
        SoundSettings {}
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
        width: 190
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        color: Theme.surface

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 22

            StyledText {
                Layout.leftMargin: 10
                Layout.topMargin: 10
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
                    Layout.fillWidth: true
                    implicitHeight: 42
                    radius: 12
                    color: selected ? Theme.primary : hover.hovered ? Theme.border : "transparent"

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 12
                        NerdIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            icon: category.modelData.icon
                            color: category.selected ? Theme.surface : Theme.primary
                        }
                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            text: category.modelData.title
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
            Item { Layout.fillHeight: true }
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
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentHeight: card.height
            boundsBehavior: Flickable.StopAtBounds
            Controls.ScrollBar.vertical: Controls.ScrollBar {}

            Rectangle {
                id: card
                width: parent.width
                height: page.height + 40
                color: Theme.surface
                radius: 18

                Loader {
                    id: page
                    x: 20
                    y: 20
                    width: parent.width - 40
                    active: root.visible
                    sourceComponent: root.categories[root.selected].page
                }
            }
        }
    }
}
