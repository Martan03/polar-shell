import QtQuick
import "../../Services"

Column {
    id: panel

    required property var widgets

    signal requestHide

    spacing: 15

    readonly property var rows: {
        const result = [];
        for (const widget of widgets) {
            if (widget.key === "PowerSwitcher" && !PowerState.hasBattery)
                continue;

            const row = Math.floor(widget.slot / 4);
            if (!result[row])
                result[row] = [];
            result[row].push(widget);
        }
        return result.filter(row => !!row);
    }

    Repeater {
        model: panel.rows
        delegate: Item {
            id: line

            required property var modelData

            width: panel.width
            height: childrenRect.height

            Repeater {
                model: line.modelData
                delegate: Loader {
                    required property var modelData
                    readonly property real step: (line.width + panel.spacing) / 4

                    x: modelData.slot % 4 * step
                    width: modelData.span * step - panel.spacing

                    Component.onCompleted: setSource(Qt.resolvedUrl("Widgets/" + modelData.file), modelData.properties)
                    onLoaded: {
                        if (item.requestHide)
                            item.requestHide.connect(panel.requestHide);
                    }
                }
            }
        }
    }
}
