pragma Singleton
import QtQuick
import Quickshell.Io

Item {
    id: root

    property bool hasBattery: false
    property int capacity: 100
    property string status: "Unknown"
    property string profile: "balanced"

    readonly property string icon: {
        let charging = status === "Charging";
        if (capacity <= 10)
            return charging ? "󰢜" : "󰁺";
        if (capacity <= 20)
            return charging ? "󰂆" : "󰁻";
        if (capacity <= 30)
            return charging ? "󰂇" : "󰁼";
        if (capacity <= 40)
            return charging ? "󰂈" : "󰁽";
        if (capacity <= 50)
            return charging ? "󰢝" : "󰁾";
        if (capacity <= 60)
            return charging ? "󰂉" : "󰁿";
        if (capacity <= 70)
            return charging ? "󰢞" : "󰂀";
        if (capacity <= 80)
            return charging ? "󰂊" : "󰂁";
        if (capacity <= 90)
            return charging ? "󰂋" : "󰂂";
        return charging ? "󰂅" : "󰁹";
    }

    function setProfile(profile) {
        setProfileProcess.command = ["powerprofilesctl", "set", profile];
        setProfileProcess.running = true;
        root.profile = profile;
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: batteryProcess.running = true
    }

    Process {
        id: batteryProcess
        command: ["bash", "-c", `
            for battery in /sys/class/power_supply/BAT*; do
                [[ -r "$battery/capacity" ]] || continue
                [[ -r "$battery/present" && $(<"$battery/present") == 0 ]] && continue
                echo "$(<"$battery/capacity")"
                echo "$(<"$battery/status")"
                break
            done
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const [capacity, status] = this.text.trim().split("\n");
                root.hasBattery = /^\d+$/.test(capacity);
                if (root.hasBattery) {
                    root.capacity = Number(capacity);
                    root.status = status || "Unknown";
                    profileProcess.running = true;
                }
            }
        }
    }

    Process {
        id: profileProcess
        command: ["powerprofilesctl", "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (this.text) {
                    root.profile = this.text.trim();
                }
            }
        }
    }

    Process {
        id: setProfileProcess
    }
}
