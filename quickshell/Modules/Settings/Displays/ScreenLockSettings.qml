import QtQuick
import QtQuick.Layouts
import QtQuick.Controls.Basic as Basic
import "../../../Services"
import "../../../Widgets"
import "../Components"

SettingsCard {
    id: card

    required property ScreenLockBackend backend
    readonly property var saved: backend.settings
    readonly property int seconds: Number(minutes.text) * 60 + Number(remainder.text)
    readonly property bool valid: minutes.acceptableInput && remainder.acceptableInput && seconds > 0
    readonly property bool dirty: !!saved && (toggle.checked !== saved.enabled || (toggle.checked && seconds !== saved.seconds))

    function reset() {
        toggle.checked = saved?.enabled ?? false;
        minutes.text = String(Math.floor((saved?.seconds ?? 300) / 60));
        remainder.text = String((saved?.seconds ?? 300) % 60);
    }

    Component.onCompleted: {
        reset();
        backend.request();
    }
    onSavedChanged: reset()

    component DurationField: Basic.TextField {
        id: field

        required property bool secondsField

        implicitWidth: secondsField ? 68 : 82
        implicitHeight: 34
        color: Theme.foreground
        font.family: Theme.font
        font.pixelSize: 12
        leftPadding: 10
        rightPadding: 34
        horizontalAlignment: TextInput.AlignRight
        inputMethodHints: Qt.ImhDigitsOnly

        validator: RegularExpressionValidator {
            regularExpression: field.secondsField ? /[0-5]?[0-9]/ : /[0-9]{1,4}/
        }
        onActiveFocusChanged: if (activeFocus)
            selectAll()

        background: Rectangle {
            radius: 10
            color: Theme.background
            border.color: !field.acceptableInput ? Theme.error : field.activeFocus ? Theme.primary : Theme.border

            StyledText {
                anchors.right: parent.right
                anchors.rightMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                text: field.secondsField ? "sec" : "min"
                color: Theme.muted
                font.pixelSize: 11
            }
        }
    }

    RowLayout {
        StyledText {
            Layout.fillWidth: true
            text: "Screen lock"
            font.bold: true
        }
        IconButton {
            icon: ""
            Accessible.name: "Refresh screen lock settings"
            enabled: !card.backend.running
            onClicked: card.backend.request()
        }
        SettingsSwitch {
            id: toggle
            Accessible.name: "Lock screen when idle"
            enabled: !!card.saved && !card.backend.running
        }
    }

    RowLayout {
        visible: !!card.saved
        spacing: 8
        RowLayout {
            enabled: toggle.checked && !card.backend.running
            opacity: toggle.checked ? 1 : 0.5
            spacing: 6
            StyledText {
                Layout.fillWidth: true
                text: "Lock after"
                color: Theme.muted
                font.pixelSize: 12
            }
            DurationField {
                id: minutes
                secondsField: false
                Accessible.name: "Idle minutes"
            }
            DurationField {
                id: remainder
                secondsField: true
                Accessible.name: "Idle seconds"
            }
        }
        SettingsButton {
            text: "Apply"
            Accessible.name: "Apply screen lock settings"
            primary: true
            enabled: card.dirty && (!toggle.checked || card.valid) && !card.backend.running
            onClicked: card.backend.request({
                original: card.saved,
                enabled: toggle.checked,
                seconds: toggle.checked ? card.seconds : card.saved.seconds
            })
        }
    }

    StyledText {
        Layout.fillWidth: true
        wrapMode: Text.Wrap
        textFormat: Text.PlainText
        font.pixelSize: 12
        color: card.backend.failed ? Theme.error : Theme.muted
        text: {
            if (card.backend.running)
                return "Updating screen lock…";
            if (card.backend.failed)
                return card.backend.message;
            if (toggle.checked && !card.valid)
                return "Enter a positive duration with 0–59 seconds.";
            return card.backend.message || "Only affects idle locking. Sleep and manual locking are unchanged.";
        }
    }
}
