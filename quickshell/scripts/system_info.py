#!/usr/bin/env python3
import json
import os
import platform
import shutil
import subprocess
from pathlib import Path


def read(path):
    try:
        return Path(path).read_text(errors="replace").strip()
    except OSError:
        return ""


def field(path, key):
    for line in read(path).splitlines():
        name, _, value = line.partition(":")
        if name.strip() == key:
            return value.strip()
    return ""


def graphics():
    try:
        output = subprocess.check_output(
            ["lspci", "-vmm"],
            env={**os.environ, "LC_ALL": "C"},
            text=True,
            timeout=2,
            stderr=subprocess.DEVNULL,
        )
    except (OSError, subprocess.SubprocessError):
        return ""

    devices = []
    for block in output.split("\n\n"):
        info = dict(
            line.split(":\t", 1) for line in block.splitlines() if ":\t" in line
        )
        if info.get("Class") in (
            "VGA compatible controller",
            "3D controller",
            "Display controller",
        ):
            model = info.get("Device", "")
            if "/" in model and info.get("SDevice"):
                model = info["SDevice"]
            devices.append(model)
    return "\n".join(devices)


def uptime():
    try:
        minutes = int(float(read("/proc/uptime").split()[0])) // 60
    except (IndexError, ValueError):
        return ""
    days, minutes = divmod(minutes, 1440)
    hours, minutes = divmod(minutes, 60)
    return (f"{days}d " if days else "") + f"{hours}h {minutes}m"


def summary():
    try:
        distro = platform.freedesktop_os_release()["PRETTY_NAME"]
    except OSError:
        distro = platform.system()

    model = read("/sys/class/dmi/id/product_name")
    if model.lower() in (
        "system product name",
        "default string",
        "to be filled by o.e.m.",
    ):
        model = ""
    memory = field("/proc/meminfo", "MemTotal").split()
    disk = shutil.disk_usage("/")
    return {
        "os": distro,
        "hardware": [
            ["Model", model],
            ["Processor", field("/proc/cpuinfo", "model name") or platform.processor()],
            ["Logical CPUs", os.cpu_count()],
            ["Graphics", graphics()],
            ["Memory", f"{int(memory[0]) / 1024**2:.1f} GiB" if memory else ""],
            [
                "Root volume",
                f"{disk.free / 1024**3:.1f} GiB free of {disk.total / 1024**3:.1f} GiB",
            ],
        ],
        "software": [
            ["Kernel", f"{platform.system()} {platform.release()}"],
            ["Architecture", platform.machine()],
            ["Desktop", os.getenv("XDG_CURRENT_DESKTOP")],
            ["Session", os.getenv("XDG_SESSION_TYPE", "").capitalize()],
            ["Uptime", uptime()],
        ],
    }


if __name__ == "__main__":
    print(json.dumps(summary()))
