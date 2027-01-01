import QtQuick
import Quickshell
import Quickshell.Hyprland
import "../Services"

PopupWindow {
    id: root

    required property Item pill
    required property int preferredHeight
    required property int preferredWidth
    required property real leftGrowth

    property bool isOpened: false
    property real progress: 0

    readonly property real reveal: smoothStep(progress / 0.28)
    readonly property real pillX: pill.parent.x + pill.x
    readonly property real pillHeight: pill.bubbleHeight
    readonly property real extra: implicitWidth - pill.width
    default property alias content: body.data

    implicitHeight: preferredHeight
    implicitWidth: Math.max(preferredWidth, Math.ceil(pill.width))
    anchor.edges: Qt.TopEdge | Qt.LeftEdge
    anchor.gravity: Qt.BottomEdge | Qt.RightEdge
    anchor.rect.x: Math.round(pillX - leftGrowth)
    anchor.rect.y: Math.round(pill.parent.y + pill.y)

    color: "transparent"
    mask: Region {
        item: surface
    }

    function smoothStep(value) {
        const t = Math.max(0, Math.min(1, value));
        return t * t * (3 - 2 * t);
    }

    function toggle() {
        if (isOpened)
            closePopup();
        else
            openPopup();
    }

    function openPopup() {
        visible = true;
        isOpened = true;
        Qt.callLater(() => {
            if (root.isOpened)
                focusGrab.active = true;
        });
    }

    function closePopup() {
        isOpened = false;
        focusGrab.active = false;
        if (progress === 0)
            visible = false;
    }

    Connections {
        target: root
        function onVisibleChanged() {
            if (!root.visible) {
                root.isOpened = false;
                morph.stop();
                focusGrab.active = false;
                root.progress = 0;
            }
        }
    }

    onIsOpenedChanged: {
        morph.stop();
        morph.easing.bezierCurve = isOpened ? [0.24, 0, 0.22, 1, 1, 1] : [0.34, 0, 0.3, 1, 1, 1];
        morph.to = isOpened ? 1 : 0;
        morph.duration = (isOpened ? 340 : 260) * Math.sqrt(Math.abs(morph.to - progress));
        morph.start();
    }

    NumberAnimation {
        id: morph
        target: root
        property: "progress"
        easing.type: Easing.BezierSpline
        onFinished: if (!root.isOpened)
            root.visible = false
    }

    HyprlandFocusGrab {
        id: focusGrab
        windows: [root]
        onCleared: if (root.isOpened)
            root.closePopup()
    }

    Shortcut {
        sequence: "Escape"
        onActivated: root.closePopup()
    }

    Rectangle {
        id: surface

        x: root.leftGrowth * (1 - root.progress)
        width: root.pill.width + root.extra * root.progress
        height: root.pillHeight + (root.preferredHeight - root.pillHeight) * root.progress

        radius: root.pillHeight / 2 + (16 - root.pillHeight / 2) * root.progress
        color: Qt.alpha(Theme.surface, 1 - 0.4 * root.progress)
        border.color: Theme.primary
        border.width: 1
        clip: true
        opacity: root.reveal

        Item {
            id: body

            x: -surface.x
            y: 4 * (1 - root.progress)
            width: surface.parent.width
            height: root.preferredHeight

            opacity: root.smoothStep((root.progress - 0.22) / 0.78)
            enabled: root.isOpened && root.progress > 0.85
        }
    }
}
