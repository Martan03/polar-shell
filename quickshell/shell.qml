//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io
import "Services"
import qs.Modules.Bar
import qs.Modules.Settings

ShellRoot {
    id: root

    Variants {
        model: Quickshell.screens
        PowerMenu {}
    }

    Bar {}
    SettingsWindow {}

    IpcHandler {
        target: "myshell"

        function togglePowermenu(): void {
            GlobalState.powerMenuVisible = !GlobalState.powerMenuVisible;
        }
    }

    Connections {
        target: Quickshell

        function onReloadCompleted() {
            Quickshell.inhibitReloadPopup();
        }
    }
}
