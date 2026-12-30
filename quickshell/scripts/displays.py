#!/usr/bin/env python3
import json
import os
import re
import select
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
SAVED = CONFIG / "polar-shell" / "displays.json"
TIMEOUT = 15
IDENTITY = ("name", "make", "model", "serial", "scale", "transform")
GEOMETRY = ("width", "height", "hz", "x", "y")


def hyprctl(*args):
    result = subprocess.run(
        ["hyprctl", *args], capture_output=True, text=True, timeout=4, check=False
    )

    if result.returncode:
        raise RuntimeError(
            "Hyprland did not respond. Check your session and try again."
        )
    return result.stdout.strip()


def read_outputs():
    outputs = []
    for m in json.loads(hyprctl("-j", "monitors")):
        if m.get("disabled"):
            continue
        if m.get("mirrorOf") not in (None, "", "none"):
            raise ValueError(
                "Turn off mirroring in Hyprland before editing this layout."
            )
        if not re.fullmatch(r"[a-zA-Z0-9._-]+", m["name"]):
            raise ValueError("Unsupported output name.")

        modes = set()
        for value in m["availableModes"]:
            match = re.fullmatch(r"(\d+)x(\d+)@([\d.]+)Hz", value)
            if match:
                w, h, hz = match.groups()
                modes.add((int(w), int(h), round(float(hz), 2)))

        current = (m["width"], m["height"], round(m["refreshRate"], 2))
        modes.add(current)
        outputs.append(
            {
                **{k: m.get(k, "") for k in IDENTITY},
                "x": m["x"],
                "y": m["y"],
                "width": current[0],
                "height": current[1],
                "hz": current[2],
                "modes": sorted(modes, reverse=True),
            }
        )

    if not outputs:
        raise ValueError("No active displays found.")
    return sorted(outputs, key=lambda m: m["name"])


def layout(outputs):
    return [{k: m[k] for k in IDENTITY + GEOMETRY} for m in outputs]


def validate(outputs, draft):
    if len(outputs) != len(draft):
        raise ValueError("Connected displays changed. Refresh and try again.")

    for m, new in zip(outputs, draft):
        if any(m[k] != new[k] for k in IDENTITY):
            raise ValueError("Display configuration changed. Refresh and try again.")
        if (new["width"], new["height"], new["hz"]) not in m["modes"]:
            raise ValueError(f"Unsupported mode for {m['name']}.")
        if any(type(new[k]) is not int or abs(new[k]) > 100000 for k in ("x", "y")):
            raise ValueError("Invalid display coordinates.")


def apply(targets, changed):
    rules = []
    for m in targets:
        if m["name"] not in changed:
            continue

        rules.append(
            f'hl.monitor({{ output="{m["name"]}", mode="{int(m["width"])}x{int(m["height"])}@{float(m["hz"]):.2f}", '
            f'position="{int(m["x"])}x{int(m["y"])}", scale={float(m["scale"])}, transform={int(m["transform"])} }})'
        )

    hyprctl("-r", "eval", "; ".join(rules))
    for _ in range(12):
        time.sleep(0.15)
        actual = read_outputs()
        if layout(actual) == layout(targets):
            return actual

    raise RuntimeError("Hyprland did not apply the requested layout.")


def save(outputs):
    SAVED.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(mode="w", dir=SAVED.parent, delete=False) as file:
        json.dump(layout(outputs), file)
    os.replace(file.name, SAVED)


def send(**data):
    print(json.dumps(data), flush=True)


def trial(outputs, draft, restore=False):
    changed = {m["name"] for m, new in zip(layout(outputs), layout(draft)) if m != new}
    if not changed:
        return outputs, ""

    confirmed = False
    try:
        actual = apply(draft, changed)
        if restore:
            confirmed = True
            return actual, ""

        send(confirm=TIMEOUT)
        if (
            select.select([sys.stdin], [], [], TIMEOUT)[0]
            and sys.stdin.readline().strip() == "keep"
        ):
            if layout(read_outputs()) != layout(actual):
                raise ValueError("Displays changed during the preview.")
            save(actual)
            confirmed = True
            return actual, "Display settings saved."
    finally:
        if not confirmed:
            signal.signal(signal.SIGTERM, signal.SIG_IGN)
            try:
                apply(outputs, changed)
            except Exception as error:
                raise RuntimeError(
                    "Could not verify the previous layout. Check Hyprland."
                ) from error

    return outputs, "Previous layout restored."


def main():
    action = sys.argv[1]
    if action == "restore" and not SAVED.exists():
        return

    outputs = read_outputs()
    message = ""
    if action == "restore":
        draft = json.loads(SAVED.read_text())
        try:
            validate(outputs, draft)
        except ValueError:
            return
        outputs, message = trial(outputs, draft, restore=True)
    elif action == "apply":
        request = json.loads(sys.argv[2])
        if layout(outputs) != layout(request["original"]):
            raise ValueError("Displays changed. Refresh before applying.")

        validate(outputs, request["draft"])
        outputs, message = trial(outputs, request["draft"])

    send(outputs=outputs, message=message)


if __name__ == "__main__":
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(1))
    try:
        main()
    except (
        RuntimeError,
        ValueError,
        OSError,
        KeyError,
        TypeError,
        subprocess.TimeoutExpired,
    ) as error:
        send(error=str(error))
        sys.exit(1)
