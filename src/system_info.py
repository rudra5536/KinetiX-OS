import json
import os
import platform
import shutil
from pathlib import Path


def read(path, fallback=""):
    try:
        return Path(path).read_text().strip()
    except OSError:
        return fallback



def internet_status():
    try:
        return json.loads(
            Path("/run/runtime/network.json").read_text()
        )
    except (OSError, ValueError):
        return {}


def system_info():


    home = Path.home()

    disk = shutil.disk_usage(home)

    memory = {}

    for line in read("/proc/meminfo").splitlines():
        parts = line.split()

        if len(parts) >= 2:
            memory[parts[0].rstrip(":")] = int(parts[1])

    processor = platform.machine()

    for line in read("/proc/cpuinfo").splitlines():
        if line.startswith("model name"):
            processor = line.split(":", 1)[1].strip()
            break

    interfaces = []

    network_root = Path("/sys/class/net")

    if network_root.exists():
        for device in sorted(network_root.iterdir()):

            if device.name == "lo":
                continue

            interfaces.append({
                "name": device.name,
                "state": read(
                    device / "operstate",
                    "unknown"
                ),
                "wireless": (device / "wireless").exists()
            })

    audio_devices = []

    for card in Path("/proc/asound").glob("card[0-9]*"):
        audio_devices.append(
            read(card / "id", card.name)
        )

    controllers = []

    for joystick in Path("/sys/class/input").glob("js*"):
        controllers.append(
            read(
                joystick / "device/name",
                joystick.name
            )
        )

    bluetooth = list(
        Path("/sys/class/bluetooth").glob("hci*")
    )

    return {
        "cpu": processor,
        "cores": os.cpu_count() or 1,
        "architecture": platform.machine(),
        "kernel": platform.release(),

        "memoryTotal": round(
            memory.get("MemTotal", 0) / 1024
        ),

        "memoryAvailable": round(
            memory.get("MemAvailable", 0) / 1024
        ),

        "storageTotal": round(
            disk.total / 1048576
        ),

        "storageUsed": round(
            disk.used / 1048576
        ),

        "storageFree": round(
            disk.free / 1048576
        ),

        "persistent": bool(
            os.getenv("KXDISK")
        ),

        "backup": bool(
            os.getenv("KXBACKUP")
        ),

        "network": interfaces,
        "internet": internet_status(),
        "audio": audio_devices,
        "controllers": controllers,

        "bluetooth": len(bluetooth),

        "screenshots": len(
            list(home.glob("capture-*.png"))
        )
    }
