import QtQuick
import "../../../Widgets"
import "../../../Services"
import "DisplayLayout.js" as LayoutMath

Rectangle {
    id: view

    required property var outputs
    required property int selected

    signal selectOutput(int index)
    signal moveOutput(int index, int px, int py)

    implicitHeight: 168
    color: Theme.background
    radius: 14
    clip: true

    readonly property var bounds: outputs.length ? LayoutMath.bounds(outputs) : null
    readonly property real ratio: bounds ? Math.min((width - 48) / bounds.width, (height - 44) / bounds.height) : 1
    readonly property real originX: bounds ? (width - bounds.width * ratio) / 2 - bounds.x * ratio : 0
    readonly property real originY: bounds ? (height - bounds.height * ratio) / 2 - bounds.y * ratio : 0

    Repeater {
        id: tiles
        model: view.outputs.length
        delegate: Rectangle {
            id: tile

            required property int index
            readonly property var output: view.outputs[index]
            readonly property bool current: index === view.selected
            readonly property bool moving: pointer.dragIndex === index

            x: view.originX + output.x * view.ratio + 2 + (moving ? pointer.dx : 0)
            y: view.originY + output.y * view.ratio + 2 + (moving ? pointer.dy : 0)
            z: moving ? 2 : current ? 1 : 0

            width: Math.max(4, LayoutMath.width(output) * view.ratio - 4)
            height: Math.max(4, LayoutMath.height(output) * view.ratio - 4)
            radius: 9

            color: current ? Qt.tint(Theme.surface, Qt.alpha(Theme.primary, 0.18)) : Theme.surface
            border.width: current ? 2 : 1
            border.color: current ? Theme.primary : Theme.muted
            opacity: moving ? 0.88 : 1
            clip: true

            Column {
                anchors.centerIn: parent
                spacing: 5

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: tile.index + 1
                    color: tile.current ? Theme.primary : Theme.foreground
                    font.pixelSize: Math.min(24, Math.max(12, tile.height / 4))
                    font.bold: true
                }

                StyledText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: tile.height > 55 && tile.width > implicitWidth + 8
                    text: tile.output.name
                    font.pixelSize: 11
                }
            }
        }
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        z: 3

        preventStealing: true
        hoverEnabled: true

        property int dragIndex: -1
        property real startX
        property real startY
        property real dx: 0
        property real dy: 0

        cursorShape: dragIndex >= 0 ? Qt.ClosedHandCursor : view.outputs.length > 1 ? Qt.OpenHandCursor : Qt.ArrowCursor

        onPressed: mouse => {
            for (let i = 0; i < tiles.count; i++) {
                const tile = tiles.itemAt(i);
                if (!tile.contains(tile.mapFromItem(pointer, mouse.x, mouse.y)))
                    continue;

                view.selectOutput(i);
                if (tiles.count > 1) {
                    startX = mouse.x;
                    startY = mouse.y;
                    dx = dy = 0;
                    dragIndex = i;
                }
                return;
            }
            mouse.accepted = false;
        }

        onPositionChanged: mouse => {
            if (dragIndex >= 0) {
                dx = mouse.x - startX;
                dy = mouse.y - startY;
            }
        }
        onCanceled: dragIndex = -1
        onReleased: {
            const i = dragIndex;
            dragIndex = -1;
            if (i < 0 || Math.abs(dx) + Math.abs(dy) < 4)
                return;

            const m = view.outputs[i];
            const to = LayoutMath.snap(view.outputs, i, m.x + Math.round(dx / view.ratio), m.y + Math.round(dy / view.ratio), 8 / view.ratio);
            view.moveOutput(i, to.x, to.y);
        }
    }
}
