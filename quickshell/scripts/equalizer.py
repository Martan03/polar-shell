"""Run a stereo PipeWire smart filter for the selected output."""

import json
import signal
import subprocess
import sys
import tempfile


def config(target, gains):
    bands = (80, 250, 1000, 4000, 12000)
    nodes = []
    links = []
    for i, (freq, gain) in enumerate(zip(bands, gains, strict=True)):
        label = "bq_lowshelf" if i == 0 else "bq_highshelf" if i == 4 else "bq_peaking"
        nodes.append(
            {
                "type": "builtin",
                "name": f"b{i}",
                "label": label,
                "control": {"Freq": freq, "Q": 0.8, "Gain": gain},
            }
        )
        if i:
            links.append({"output": f"b{i - 1}:Out", "input": f"b{i}:In"})

    args = {
        "node.description": "Polar Equalizer",
        "audio.channels": 2,
        "audio.position": ["FL", "FR"],
        "filter.graph": {"nodes": nodes, "links": links},
        "capture.props": {
            "node.name": "polar.eq",
            "media.class": "Audio/Sink",
            "filter.smart": True,
            "filter.smart.name": "polar.eq",
            "filter.smart.target": {"node.name": target},
            "priority.session": 0,
        },
        "playback.props": {"node.name": "polar.eq.output", "node.passive": True},
    }
    return {
        "context.spa-libs": {
            "audio.convert.*": "audioconvert/libspa-audioconvert",
            "support.*": "support/libspa-support",
        },
        "context.modules": [
            {"name": "libpipewire-module-" + name}
            for name in ("protocol-native", "client-node", "adapter")
        ]
        + [{"name": "libpipewire-module-filter-chain", "args": args}],
    }


if __name__ == "__main__":
    with tempfile.NamedTemporaryFile(mode="w", suffix=".conf") as file:
        for key, value in config(sys.argv[1], json.loads(sys.argv[2])).items():
            print(key, "=", json.dumps(value, indent=2), file=file)
        file.flush()
        with subprocess.Popen(["pipewire", "-c", file.name]) as child:
            signal.signal(signal.SIGTERM, lambda *_: child.terminate())
            sys.exit(child.wait())
