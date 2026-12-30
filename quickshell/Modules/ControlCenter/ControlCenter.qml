import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Basic
import Qt.labs.folderlistmodel
import Quickshell

import "../../Services"
import "../../Widgets"

import "Widgets" as Controls
import "WidgetGrid.js" as Grid

Popup {
    id: root

    anchorEdges: Qt.RightEdge | Qt.BottomEdge
    implicitWidth: 325
    implicitHeight: content.implicitHeight + 40 + popupGap

    property bool editing: false
    readonly property real availableHeight: Math.max(180, (screen?.height ?? 800) - 205)
    readonly property var catalog: {
        const files = [];
        for (let i = 0; i < directory.count; ++i)
            files.push(directory.get(i, "fileName"));
        return Grid.catalog(files);
    }

    FolderListModel {
        id: directory
        folder: Qt.resolvedUrl("Widgets")
        nameFilters: ["*.qml"]
        showDirs: false
    }

    ColumnLayout {
        id: content

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 20

        spacing: 20

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            visible: !root.editing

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
                Layout.minimumWidth: 0
                elide: Text.ElideRight
            }

            IconButton {
                icon: ""
                Accessible.name: "Edit Control Center"
                enabled: root.catalog.length > 0
                size: 32
                onClicked: root.editing = true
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

        Flickable {
            id: scroll
            visible: !root.editing && panel.rows.length > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, root.availableHeight)
            contentHeight: panel.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Basic.ScrollBar.vertical: Basic.ScrollBar {
                width: 4
            }

            WidgetPanel {
                id: panel
                width: scroll.width
                widgets: Grid.restore(root.catalog, Config.controlCenterLayout)
                onRequestHide: root.closePopup()
            }
        }

        Loader {
            active: root.editing
            visible: active
            Layout.fillWidth: true
            sourceComponent: GridEditor {
                catalog: root.catalog
                availableHeight: root.availableHeight
                onFinished: {
                    scroll.contentY = 0;
                    root.editing = false;
                }
            }
        }
    }

    onVisibleChanged: {
        if (visible) {
            Mako.register();
            Network.register();
            Vpn.register();
        } else {
            editing = false;
            Mako.unregister();
            Network.unregister();
            Vpn.unregister();
        }
    }
}
