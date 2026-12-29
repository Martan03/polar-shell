import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as Controls
import QtQuick.Controls.Basic as Basic
import "../../../Services"
import "../../../Widgets"
import "DisplayLayout.js" as LayoutMath

ColumnLayout {
    id: page

    required property DisplayBackend backend
    property int selected: 0
    property var draft: []

    readonly property var current: draft[selected] ?? null
    readonly property string problem: LayoutMath.issue(draft)
    readonly property bool dirty: JSON.stringify(draft) !== JSON.stringify(backend.outputs)
    readonly property var resolutions: current ? [...new Set(current.modes.map(m => m[0] + " × " + m[1]))] : []
    readonly property var rates: current ? current.modes.filter(m => m[0] === current.width && m[1] === current.height).map(m => m[2]) : []

    spacing: 14

    function reset() {
        selected = Math.max(0, backend.outputs.findIndex(o => o.name === current?.name));
        draft = backend.outputs;
    }

    function edit(index, changes) {
        const updated = draft.slice();
        updated[index] = Object.assign({}, updated[index], changes);
        if (changes.width && updated.length > 1 && LayoutMath.issue(updated)) {
            const m = updated[index];
            Object.assign(m, LayoutMath.snap(updated, index, m.x, m.y, 0));
        }

        draft = updated;
        backend.message = "";
    }

    Component.onCompleted: reset()
    Connections {
        target: page.backend
        function onOutputsChanged() {
            page.reset();
        }
    }

    component Action: Controls.Button {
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

    component Choice: Basic.ComboBox {
        id: choice

        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: 36

        hoverEnabled: true
        leftPadding: 12
        rightPadding: 28

        background: Rectangle {
            radius: 10
            color: Theme.background
            border.color: choice.down || choice.hovered || choice.activeFocus ? Theme.primary : Theme.border
        }
        indicator: NerdIcon {
            x: parent.width - 22
            anchors.verticalCenter: parent.verticalCenter
            icon: choice.down ? "" : ""
        }
        contentItem: StyledText {
            text: choice.displayText
            elide: Text.ElideRight
            font.pixelSize: 12
        }

        delegate: Basic.ItemDelegate {
            id: option

            required property int index
            readonly property bool selected: choice.currentIndex === index

            text: choice.textAt(index)
            width: ListView.view.width - (options.contentHeight > options.height ? 7 : 0)
            height: 30
            leftPadding: 8
            rightPadding: 28

            hoverEnabled: true
            highlighted: choice.highlightedIndex === index

            background: Rectangle {
                radius: 6
                color: option.highlighted ? Theme.border : "transparent"
            }
            contentItem: StyledText {
                text: option.text
                elide: Text.ElideRight
                font.pixelSize: 12
                color: option.selected ? Theme.primary : Theme.foreground
            }
            NerdIcon {
                visible: option.selected
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                icon: ""
                size: 11
            }
        }
        popup: Basic.Popup {
            y: choice.height + 4
            width: choice.width
            padding: 5
            implicitHeight: Math.min(180, options.contentHeight) + topPadding + bottomPadding
            margins: 8
            background: Rectangle {
                color: Theme.background
                border.color: Theme.border
                radius: 10
            }
            contentItem: ListView {
                id: options
                clip: true
                model: choice.delegateModel
                currentIndex: choice.highlightedIndex
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds
                Basic.ScrollBar.vertical: Basic.ScrollBar {
                    padding: 0
                    background: null
                    contentItem: Rectangle {
                        implicitWidth: 3
                        radius: 2
                        color: Theme.muted
                    }
                }
            }
        }
    }

    component Coordinate: Controls.TextField {
        id: field

        required property string axis

        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: 36
        Accessible.name: "Position " + axis.toUpperCase()

        validator: RegularExpressionValidator {
            regularExpression: /-?[0-9]{1,5}/
        }

        color: Theme.foreground
        font.family: Theme.font
        font.pixelSize: 12
        leftPadding: 12

        background: Rectangle {
            radius: 10
            color: Theme.background
            border.color: field.activeFocus ? Theme.primary : Theme.border
        }
        text: String(page.current?.[axis] ?? 0)
        onTextEdited: {
            if (acceptableInput)
                page.edit(page.selected, {
                    [axis]: Number(text)
                });
        }
        onActiveFocusChanged: if (!activeFocus)
            text = Qt.binding(() => String(page.current?.[axis] ?? 0))
    }

    RowLayout {
        visible: !backend.testing
        StyledText {
            Layout.fillWidth: true
            text: "Arrangement"
            font.bold: true
        }
        IconButton {
            icon: ""
            Accessible.name: "Refresh displays"
            enabled: !backend.busy
            onClicked: backend.request("list")
        }
    }

    ColumnLayout {
        visible: !!page.current && !page.backend.testing
        enabled: !page.backend.busy
        spacing: 12
        DisplayPreview {
            Layout.fillWidth: true
            outputs: page.draft
            selected: page.selected
            onSelectOutput: index => page.selected = index
            onMoveOutput: (index, px, py) => page.edit(index, {
                    x: px,
                    y: py
                })
        }

        StyledText {
            visible: page.draft.length > 1
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            font.pixelSize: 11
            color: Theme.muted
            text: "Drag displays to arrange them. Edges snap together."
        }

        Choice {
            Accessible.name: "Selected display"
            model: page.draft.map((m, i) => (i + 1) + "   " + m.name + "  ·  " + (m.model || m.make || "Display"))
            currentIndex: page.selected
            onActivated: index => page.selected = index
        }

        GridLayout {
            columns: 2
            columnSpacing: 12
            rowSpacing: 7
            uniformCellWidths: true
            StyledText {
                text: "Resolution"
                color: Theme.muted
                font.pixelSize: 12
            }
            StyledText {
                text: "Refresh rate"
                color: Theme.muted
                font.pixelSize: 12
            }
            Choice {
                Accessible.name: "Resolution"
                model: page.resolutions
                currentIndex: page.current ? page.resolutions.indexOf(page.current.width + " × " + page.current.height) : -1
                onActivated: index => {
                    const modes = page.current.modes.filter(m => m[0] + " × " + m[1] === page.resolutions[index]);
                    const distance = mode => Math.abs(mode[2] - page.current.hz);
                    const [width, height, hz] = modes.reduce((a, b) => distance(a) <= distance(b) ? a : b);
                    page.edit(page.selected, {
                        width,
                        height,
                        hz
                    });
                }
            }
            Choice {
                Accessible.name: "Refresh rate"
                model: page.rates.map(hz => hz + " Hz")
                currentIndex: page.rates.indexOf(page.current?.hz)
                onActivated: index => page.edit(page.selected, {
                        hz: page.rates[index]
                    })
            }
            StyledText {
                text: "Position X"
                color: Theme.muted
                font.pixelSize: 12
            }
            StyledText {
                text: "Position Y"
                color: Theme.muted
                font.pixelSize: 12
            }
            Coordinate {
                axis: "x"
            }
            Coordinate {
                axis: "y"
            }
        }
    }

    StyledText {
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        visible: text.length > 0
        color: backend.failed || page.problem ? Theme.error : Theme.muted
        text: backend.seconds > 0 ? "Keep these settings? Reverting in " + backend.seconds + " s." : backend.busy ? (backend.testing ? "Updating displays…" : "Reading displays…") : backend.message || page.problem
    }

    RowLayout {
        visible: backend.seconds > 0 || (!backend.testing && !!page.current)
        Item {
            Layout.fillWidth: true
        }
        Action {
            text: backend.testing ? "Revert" : "Reset"
            enabled: backend.testing || (page.dirty && !backend.busy)
            onClicked: backend.testing ? backend.finish(false) : page.reset()
        }
        Action {
            text: backend.testing ? "Keep" : "Apply"
            primary: true
            enabled: backend.testing || (page.dirty && !page.problem && !backend.busy)
            onClicked: backend.testing ? backend.finish(true) : backend.request("apply", page.draft)
        }
    }
}
