import QtQuick
import "../../../Services"
import "../../../Widgets"

Rectangle {
    id: graph

    implicitHeight: 230
    radius: 14
    color: Theme.background
    enabled: Audio.profile.enabled

    readonly property var gains: Audio.profile.gains
    readonly property var frequencies: [80, 250, 1000, 4000, 12000]
    readonly property color accent: enabled ? Theme.primary : Theme.muted

    function setGain(index, value) {
        const gain = Math.max(-12, Math.min(12, Math.round(value)));
        if (!enabled || gain === gains[index])
            return;

        const next = gains.slice();
        next[index] = gain;
        Audio.saveEq(true, next);
    }

    Item {
        id: plot

        anchors.fill: parent
        anchors.leftMargin: 48
        anchors.rightMargin: 26
        anchors.topMargin: 20
        anchors.bottomMargin: 56

        function xAt(i) {
            return width * Math.log(graph.frequencies[i] / 80) / Math.log(12000 / 80);
        }

        function yAt(gain) {
            return height * (12 - gain) / 24;
        }

        Repeater {
            model: [12, 6, 0, -6, -12]
            Rectangle {
                required property int modelData

                y: Math.round(plot.yAt(modelData))
                width: plot.width
                height: 1
                color: modelData === 0 ? Theme.muted : Theme.border

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.left
                    anchors.rightMargin: 14
                    text: (parent.modelData > 0 ? "+" : "") + parent.modelData
                    color: Theme.muted
                    font.pixelSize: 11
                }
            }
        }

        Canvas {
            id: curve
            anchors.fill: parent

            readonly property color lineColor: graph.accent

            onLineColorChanged: requestPaint()
            onPaint: {
                const values = [];
                for (let i = 0; i < handles.count; i++)
                    values.push(handles.itemAt(i).displayedGain);
                if (!values.length)
                    return;

                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                ctx.beginPath();
                ctx.moveTo(0, plot.yAt(values[0]));
                for (let i = 1; i < values.length; i++) {
                    const mid = (plot.xAt(i - 1) + plot.xAt(i)) / 2;
                    ctx.bezierCurveTo(mid, plot.yAt(values[i - 1]), mid, plot.yAt(values[i]), plot.xAt(i), plot.yAt(values[i]));
                }

                ctx.strokeStyle = lineColor;
                ctx.lineWidth = 2.5;
                ctx.stroke();
                ctx.lineTo(width, height);
                ctx.lineTo(0, height);
                ctx.closePath();
                const fill = ctx.createLinearGradient(0, 0, 0, height);
                fill.addColorStop(0, Qt.alpha(lineColor, 0.4));
                fill.addColorStop(1, Qt.alpha(lineColor, 0.03));
                ctx.fillStyle = fill;
                ctx.fill();
            }
        }

        Repeater {
            id: handles
            model: graph.frequencies
            Item {
                id: band

                required property int index
                required property int modelData
                readonly property int gain: graph.gains[index]
                property real displayedGain: gain

                onDisplayedGainChanged: curve.requestPaint()
                Behavior on displayedGain {
                    enabled: !pointer.pressed
                    NumberAnimation {
                        duration: 180
                        easing.type: Easing.OutCubic
                    }
                }

                readonly property bool highlighted: activeFocus || pointer.highlight === index

                x: plot.xAt(index)
                height: plot.height
                activeFocusOnTab: true
                Accessible.role: Accessible.Slider
                Accessible.name: modelData + " Hz, " + gain + " dB"

                Keys.onUpPressed: graph.setGain(index, gain + 1)
                Keys.onDownPressed: graph.setGain(index, gain - 1)
                Keys.onSpacePressed: graph.setGain(index, 0)

                Rectangle {
                    width: 1
                    height: parent.height
                    color: graph.accent
                    opacity: band.highlighted ? 0.45 : 0.12
                }

                Rectangle {
                    x: -width / 2
                    y: plot.yAt(band.displayedGain) - height / 2
                    width: 14
                    height: width
                    radius: width / 2
                    color: graph.color
                    border.width: 3
                    border.color: graph.accent

                    scale: band.highlighted ? 1.25 : 1
                    Behavior on scale {
                        NumberAnimation {
                            duration: 100
                        }
                    }
                }

                Column {
                    y: plot.height + 13
                    x: -width / 2
                    spacing: 2
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: band.modelData >= 1000 ? band.modelData / 1000 + "k" : band.modelData
                        font.pixelSize: 12
                    }
                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: (band.gain > 0 ? "+" : "") + band.gain + " dB"
                        font.pixelSize: 11
                        color: graph.accent
                    }
                }
            }
        }

        MouseArea {
            id: pointer

            anchors.fill: parent
            anchors.margins: -12
            hoverEnabled: true
            preventStealing: true
            cursorShape: Qt.SizeVerCursor

            property int dragIndex: -1
            readonly property int highlight: pressed ? dragIndex : containsMouse ? nearest(mouseX + x) : -1

            function nearest(px) {
                for (let i = 1; i < handles.count; i++) {
                    if (px < (plot.xAt(i - 1) + plot.xAt(i)) / 2)
                        return i - 1;
                }
                return handles.count - 1;
            }

            function adjust(py) {
                graph.setGain(dragIndex, 12 - (py + y) * 24 / plot.height);
            }

            onPressed: mouse => {
                dragIndex = nearest(mouse.x + x);
                handles.itemAt(dragIndex).forceActiveFocus();
                adjust(mouse.y);
            }
            onPositionChanged: mouse => {
                if (pressed)
                    adjust(mouse.y);
            }
            onDoubleClicked: mouse => graph.setGain(dragIndex, 0)
        }
    }
}
