#!/usr/bin/env python3

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
CONF = CONFIG / "hypr/hypridle.conf"
HOST = os.uname().nodename
DISABLED = "# polar-shell disabled: "
GUARD = re.compile(
    r'\[\s*"?\$\((?:hostname|uname -n)\)"?\s*=\s*"?([\w.-]+)"?\s*\]\s*&&\s*'
)
LOCK = re.compile(r"loginctl\s+lock-sessions?|(?:pidof\s+hyprlock\s*\|\|\s*)?hyprlock")


def listeners(lines):
    start = None
    for i, raw in enumerate(lines):
        line = raw.removeprefix(DISABLED).split("#", 1)[0].strip()
        if re.fullmatch(r"listener\s*\{", line):
            start = i
            options = {}
        elif start is not None and line == "}":
            yield slice(start, i + 1), options
            start = None
        elif start is not None and "=" in line:
            key, value = line.split("=", 1)
            options.setdefault(key.strip(), []).append((i, value.strip()))

    if start is not None:
        raise ValueError("Unclosed listener in hypridle.conf.")


def lock_rule(lines):
    found = None
    scoped = False
    for block, options in listeners(lines):
        commands = options.get("on-timeout", [])
        if not any(
            re.search(r"\b(?:lock-sessions?|hyprlock)\b", c) for _, c in commands
        ):
            continue

        command = commands[0][1]
        guard = GUARD.match(command)
        if guard:
            scoped = True
            if guard[1] != HOST:
                continue
            command = command[guard.end() :]

        timeouts = options.get("timeout", [])
        if (
            len(commands) != 1
            or not LOCK.fullmatch(command)
            or "on-resume" in options
            or len(timeouts) != 1
            or not timeouts[0][1].isdigit()
        ):
            raise ValueError("This lock rule needs to be edited in hypridle.conf.")

        if found:
            raise ValueError(
                "Multiple lock rules match this computer. Check hypridle.conf."
            )

        disabled = lines[block.start].startswith(DISABLED)
        if any(row.startswith(DISABLED) != disabled for row in lines[block]):
            raise ValueError("Incomplete lock rule in hypridle.conf.")

        index, value = timeouts[0]
        found = (block, index, int(value), not disabled)
    return found, scoped


def configure(text, change=None):
    lines = text.splitlines(keepends=True)
    rule, scoped = lock_rule(lines)
    if rule:
        block, index, seconds, enabled = rule
    else:
        if not re.search(r"(?m)^[ \t]*lock_cmd\s*=[ \t]*[^#\s]", text):
            raise ValueError("Configure a lock_cmd in hypridle.conf first.")
        seconds, enabled = 300, False

    state = {"seconds": seconds, "enabled": enabled}
    if change is None:
        return text, state
    if change["original"] != state:
        raise ValueError("The lock settings changed. Refresh and try again.")

    seconds, enabled = change["seconds"], change["enabled"]
    if (
        type(enabled) is not bool
        or type(seconds) is not int
        or not 1 <= seconds <= 599999
    ):
        raise ValueError("Enter a positive timeout in minutes and seconds.")

    if rule:
        if seconds != state["seconds"]:
            lines[index] = re.sub(
                r"(timeout\s*=\s*)\d+", rf"\g<1>{seconds}", lines[index], count=1
            )

        prefix = "" if enabled else DISABLED
        lines[block] = [prefix + line.removeprefix(DISABLED) for line in lines[block]]
        text = "".join(lines)
    elif enabled:
        guard = ""
        if scoped:
            if not re.fullmatch(r"[\w.-]+", HOST):
                raise ValueError(
                    "Cannot create a host-specific rule for this hostname."
                )
            guard = f'[ "$(uname -n)" = "{HOST}" ] && '
        text += (
            f"\nlistener {{\n    timeout = {seconds}\n"
            f"    on-timeout = {guard}loginctl lock-session\n}}\n"
        )
    return text, {"seconds": seconds, "enabled": enabled}


def replace(path, original, updated):
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as tmp:
        name = Path(tmp.name)
        try:
            tmp.write(updated.encode())
            tmp.flush()
            shutil.copymode(path, name)
            if path.read_bytes() != original.encode():
                raise ValueError("hypridle.conf changed. Refresh and try again.")
            name.replace(path)
        finally:
            name.unlink(missing_ok=True)


def service(action):
    try:
        return (
            subprocess.run(
                ["systemctl", "--user", action, "hypridle.service"],
                capture_output=True,
                timeout=6,
            ).returncode
            == 0
        )
    except (OSError, subprocess.TimeoutExpired):
        return False


def main():
    if not CONF.is_file():
        raise ValueError("Set up ~/.config/hypr/hypridle.conf to manage idle locking.")

    path = CONF.resolve()
    text = path.read_bytes().decode()
    change = json.loads(sys.argv[1]) if len(sys.argv) > 1 else None
    updated, state = configure(text, change)
    active = service("is-active")
    message = ""

    if not active:
        message = "Start or restart hypridle manually for changes to take effect."

    if updated != text:
        replace(path, text, updated)
        if active and not service("restart"):
            replace(path, updated, text)
            if not service("restart"):
                raise RuntimeError(
                    "Restored hypridle.conf. Restart hypridle to restore idle actions."
                )
            raise RuntimeError(
                "Could not apply changes. Restored the previous lock settings."
            )
    return {"state": state, "message": message}


if __name__ == "__main__":
    try:
        print(json.dumps(main()))
    except (OSError, ValueError, RuntimeError, KeyError, TypeError) as error:
        print(json.dumps({"error": str(error)}))
