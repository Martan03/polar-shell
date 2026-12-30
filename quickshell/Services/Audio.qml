pragma Singleton
import QtCore
import Quickshell.Io
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    PwObjectTracker {
        objects: {
            let targets = [];
            if (root.sink)
                targets.push(root.sink);
            if (root.source)
                targets.push(root.source);
            return targets;
        }
    }

    readonly property real volume: sink?.audio?.volume ?? 0.0
    readonly property string volumeStr: Math.round(volume * 100) + "%"
    readonly property bool muted: sink?.audio?.muted ?? false

    readonly property string icon: {
        if (muted)
            return "󰝟";
        if (volume > 0.6)
            return "";
        if (volume > 0.3)
            return "";
        return "";
    }

    readonly property real micVolume: source?.audio?.volume ?? 0.0
    readonly property string micVolumeStr: Math.round(micVolume * 100) + "%"
    readonly property bool micMuted: source?.audio?.muted ?? false

    readonly property string micIcon: micMuted ? "󰍭" : "󰍬"

    function setVolume(value) {
        _setVolume(sink, value);
    }

    function setMicVolume(value) {
        _setVolume(source, value);
    }

    function setMute() {
        _setMute(sink);
    }

    function setMicMute() {
        _setMute(source);
    }

    function _setVolume(device, value) {
        if (device && device.audio) {
            device.audio.volume = value;
            if (device.audio.muted && value > 0) {
                device.audio.muted = false;
            }
        }
    }

    function _setMute(device) {
        if (device && device.audio) {
            device.audio.muted = !device.audio.muted;
        }
    }

    Settings {
        id: settings
        location: Qt.resolvedUrl("../quickshell.conf")
        category: "Sound"
        property string profiles: "{}"
    }

    readonly property string device: sink?.name ?? ""
    readonly property var profile: JSON.parse(settings.profiles)[device] ?? {
        enabled: false,
        gains: [0, 0, 0, 0, 0]
    }

    readonly property var eqPresets: [
        {
            name: "Flat",
            gains: [0, 0, 0, 0, 0]
        },
        {
            name: "Bass boost",
            gains: [5, 2, 0, 0, 0]
        },
        {
            name: "Warm",
            gains: [2, 3, 0, -1, -2]
        },
        {
            name: "Vocals",
            gains: [-3, -1, 2, 3, 0]
        },
        {
            name: "Bright",
            gains: [-2, 0, 0, 2, 4]
        },
        {
            name: "Vivid",
            gains: [4, 1, -2, 2, 3]
        }
    ]
    readonly property int presetIndex: eqPresets.findIndex(preset => preset.gains.every((gain, i) => gain === profile.gains[i]))
    readonly property var customGains: presetIndex < 0 ? profile.gains : profile.customGains

    function saveEq(enabled, gains) {
        if (!device || device === "polar.eq")
            return;
        const profiles = JSON.parse(settings.profiles);
        profiles[device] = {
            enabled,
            gains,
            customGains: root.customGains
        };
        settings.profiles = JSON.stringify(profiles);
    }

    readonly property string eqTarget: profile.enabled || (activeTarget === device && filter.running) ? device : ""
    readonly property var appliedGains: profile.enabled ? profile.gains : [0, 0, 0, 0, 0]
    readonly property var filterNode: Pipewire.nodes.values.find(node => node.name === "polar.eq")

    property string activeTarget: ""
    property string eqError: ""

    onEqTargetChanged: reconcile.restart()
    onFilterNodeChanged: reconcile.restart()
    onAppliedGainsChanged: reconcile.schedule()
    Component.onCompleted: reconcile.restart()

    Timer {
        id: reconcile
        interval: 45
        function schedule() {
            if (!running)
                start();
        }
        onTriggered: {
            if (root.activeTarget !== root.eqTarget) {
                root.eqError = "";
                if (filter.running) {
                    filter.running = false;
                    return;
                }
                root.activeTarget = root.eqTarget;
                if (root.eqTarget) {
                    filter.command = ["python3", decodeURIComponent(Qt.resolvedUrl("../scripts/equalizer.py").toString().slice(7)), root.eqTarget, JSON.stringify(root.appliedGains)];
                    filter.running = true;
                }
            } else if (filter.running && root.filterNode) {
                if (update.running) {
                    restart();
                    return;
                }
                const params = root.appliedGains.map((gain, i) => '"b' + i + ':Gain" ' + gain.toFixed(1));
                update.command = ["pw-cli", "set-param", String(root.filterNode.id), "Props", "{ params = [ " + params.join(" ") + " ] }"];
                update.running = true;
            }
        }
    }

    Process {
        id: filter
        onExited: {
            if (root.activeTarget !== root.eqTarget)
                reconcile.restart();
            else
                root.eqError = "Could not start PipeWire EQ";
        }
    }

    Process {
        id: update
        onExited: code => root.eqError = code === 0 ? "" : "Could not update EQ"
    }
}
