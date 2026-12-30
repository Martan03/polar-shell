import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Basic
import "../../Widgets"
import "../../Services"
import "WidgetGrid.js" as Grid

ColumnLayout {
    id: editor

    required property var catalog
    required property real availableHeight
    property var layout: []
    readonly property var draft: PowerState.hasBattery ? layout : Grid.compact(layout.filter(i => i.key !== "PowerSwitcher"))
    property bool adding: false

    signal finished

    readonly property int rows: 1 + draft.reduce((n, i) => Math.max(n, Math.floor(i.slot / 4) + 1), 0)
    readonly property real step: (width + 15) / 4

    spacing: 12
    Component.onCompleted: layout = Grid.restore(catalog, Config.controlCenterLayout)
    onAddingChanged: view.contentY = 0

    function updateDraft(items) {
        const power = layout.find(i => i.key === "PowerSwitcher");
        if (!PowerState.hasBattery && power) {
            const shifted = items.map(i => i.slot < power.slot ? i : Object.assign({}, i, {
                    slot: i.slot + 4
                }));
            layout = Grid.compact(shifted.concat(power));
        } else {
            layout = items;
        }
    }

    component Action: Basic.Button {
        id: action

        property bool primary: false

        implicitHeight: 32
        implicitWidth: contentItem.implicitWidth + 18

        background: Rectangle {
            radius: 10
            color: action.primary ? Theme.primary : action.hovered ? Theme.primaryHover : Theme.border
        }
        contentItem: StyledText {
            text: action.text
            color: action.primary ? Theme.surface : Theme.foreground
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 12
        }
    }

    RowLayout {
        spacing: 8
        Action {
            text: editor.adding ? "Back" : "Cancel"
            onClicked: editor.adding ? editor.adding = false : editor.finished()
        }
        Item {
            Layout.fillWidth: true
        }
        Action {
            visible: !editor.adding
            text: "Reset"
            onClicked: editor.layout = Grid.restore(editor.catalog, "")
        }
        Action {
            visible: !editor.adding
            text: "+ Add"
            onClicked: editor.adding = true
        }
        Action {
            primary: true
            text: "Done"
            onClicked: {
                Config.controlCenterLayout = Grid.serialize(editor.layout);
                editor.finished();
            }
        }
    }

    StyledText {
        text: editor.adding ? "Choose a widget" : "Drag to move · × to remove"
        color: Theme.muted
        font.pixelSize: 12
    }

    Flickable {
        id: view

        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, Math.max(100, editor.availableHeight - 75))
        contentHeight: editor.adding ? choices.height : editor.rows * 75 - 15

        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Basic.ScrollBar.vertical: Basic.ScrollBar {
            width: 4
        }

        Column {
            id: choices
            visible: editor.adding
            width: view.width
            spacing: 6
            Repeater {
                model: PowerState.hasBattery ? editor.catalog : editor.catalog.filter(i => i.key !== "PowerSwitcher")
                delegate: Rectangle {
                    id: option

                    required property var modelData
                    readonly property bool included: editor.draft.some(i => i.key === modelData.key)

                    width: choices.width
                    height: 40
                    radius: 10

                    color: hover.hovered && !included ? Theme.primaryHover : Theme.border
                    opacity: included ? 0.6 : 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        StyledText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                            text: option.modelData.title
                            font.pixelSize: 12
                        }
                        Row {
                            spacing: 2
                            Repeater {
                                model: 4
                                Rectangle {
                                    width: 6
                                    height: 9
                                    radius: 2
                                    color: index < option.modelData.span ? Theme.primary : Theme.surface
                                }
                            }
                        }
                        NerdIcon {
                            Layout.leftMargin: 6
                            icon: option.included ? "" : "+"
                        }
                    }
                    HoverHandler {
                        id: hover
                    }
                    TapHandler {
                        enabled: !option.included
                        onTapped: {
                            editor.updateDraft(Grid.place(editor.draft, option.modelData));
                            editor.adding = false;
                            const row = Math.floor(editor.draft[editor.draft.length - 1].slot / 4);
                            Qt.callLater(() => view.contentY = Math.max(0, row * 75 + 60 - view.height));
                        }
                    }
                }
            }
        }

        Item {
            id: board
            visible: !editor.adding
            width: view.width
            height: view.contentHeight

            Repeater {
                model: editor.rows * 4
                Rectangle {
                    x: index % 4 * editor.step
                    y: Math.floor(index / 4) * 75
                    width: editor.step - 15
                    height: 60
                    radius: 12
                    color: Qt.alpha(Theme.border, 0.35)
                    border.color: Theme.border
                }
            }

            Repeater {
                model: editor.draft
                delegate: Item {
                    id: tile

                    required property var modelData
                    readonly property int slot: modelData.slot
                    readonly property int targetColumn: Math.max(0, Math.min(4 - modelData.span, Math.round((x + face.x) / editor.step)))
                    readonly property int targetRow: Math.max(0, Math.min(editor.rows - 1, Math.round((y + face.y) / 75)))

                    x: slot % 4 * editor.step
                    y: Math.floor(slot / 4) * 75
                    width: modelData.span * editor.step - 15
                    height: 60
                    z: dragArea.drag.active ? 2 : 0

                    Rectangle {
                        visible: dragArea.drag.active
                        x: tile.targetColumn * editor.step - tile.x
                        y: tile.targetRow * 75 - tile.y
                        width: tile.width
                        height: tile.height
                        radius: 12
                        border.color: Theme.primary
                        border.width: 2
                        color: Qt.alpha(Theme.primary, 0.25)
                    }

                    Rectangle {
                        id: face
                        width: tile.width
                        height: tile.height
                        radius: 12
                        color: dragArea.drag.active ? Theme.primary : Theme.border
                        opacity: dragArea.drag.active ? 0.8 : 1
                        StyledText {
                            anchors.centerIn: parent
                            width: parent.width - 6
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: tile.modelData.label
                            font.pixelSize: tile.modelData.span === 1 ? 11 : 12
                            color: dragArea.drag.active ? Theme.surface : Theme.foreground
                        }
                        MouseArea {
                            id: dragArea
                            anchors.fill: parent
                            cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            preventStealing: true
                            drag.target: face
                            drag.axis: tile.modelData.span === 4 ? Drag.YAxis : Drag.XAndYAxis
                            onReleased: {
                                const target = tile.targetRow * 4 + tile.targetColumn;
                                face.x = face.y = 0;
                                if (target !== tile.slot)
                                    editor.updateDraft(Grid.move(editor.draft, tile.modelData, target));
                            }
                            onCanceled: face.x = face.y = 0
                        }
                        Timer {
                            interval: 16
                            repeat: true
                            running: dragArea.drag.active && view.contentHeight > view.height
                            onTriggered: {
                                const y = face.mapToItem(view, 0, face.height / 2).y;
                                const delta = y < 36 ? -5 : y > view.height - 36 ? 5 : 0;
                                const next = Math.max(0, Math.min(view.contentHeight - view.height, view.contentY + delta));
                                face.y += next - view.contentY;
                                view.contentY = next;
                            }
                        }
                        IconButton {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: 3
                            size: 20
                            iconSize: 16
                            hoverBg: Qt.alpha(Theme.primary, 0.16)
                            icon: ""
                            Accessible.name: "Remove " + tile.modelData.title
                            onClicked: editor.updateDraft(Grid.compact(editor.draft.filter(i => i.key !== tile.modelData.key)))
                        }
                    }
                }
            }
        }
    }
}
