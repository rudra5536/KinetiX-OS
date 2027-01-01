from pathlib import Path
import re
import time
import json

HOME = Path.home()

TRASH = HOME / ".kinetix-gallery-trash"

PATTERN = re.compile(
    r"capture-([01])-([0-9]{10,16})\.png"
)


def list_media(player, trash=False):

    directory = TRASH if trash else HOME

    if not directory.is_dir():
        return []

    result = []

    for path in directory.glob("capture-*.png"):

        match = PATTERN.fullmatch(path.name)

        if not match:
            continue

        if int(match.group(1)) != player:
            continue

        if path.is_symlink() or not path.is_file():
            continue

        try:
            size = path.stat().st_size

            timestamp = int(match.group(2))

            if size <= 0:
                continue

            result.append({
                "name": path.name,
                "url": path.as_uri(),
                "size": size,
                "timestamp": timestamp
            })

        except OSError:
            continue

    result.sort(
        key=lambda item: item["timestamp"],
        reverse=True
    )

    return result


def gallery_action(op, data, player):

    if player not in (0, 1):
        return {"error": "Invalid player"}

    if op == "gallery-list":

        return {
            "ok": True,
            "items": list_media(
                player,
                data.get("trash") is True
            )
        }

    name = data.get("name", "")

    if not isinstance(name, str):
        return {"error": "Invalid filename"}

    match = PATTERN.fullmatch(name)

    if not match:
        return {"error": "Invalid screenshot"}

    if int(match.group(1)) != player:
        return {"error": "Wrong player"}

    if TRASH.is_symlink():
        return {"error": "Invalid trash directory"}

    TRASH.mkdir(
        mode=0o700,
        exist_ok=True
    )

    if op == "gallery-trash":

        source = HOME / name
        destination = TRASH / name

    elif op == "gallery-restore":

        source = TRASH / name
        destination = HOME / name

    else:

        return {"error": "Unknown gallery operation"}

    if source.is_symlink() or not source.is_file():
        return {"error": "Screenshot unavailable"}

    if destination.exists() or destination.is_symlink():
        return {"error": "Screenshot already exists"}

    try:
        source.rename(destination)

        print(
            "[Gallery]",
            op,
            name,
            flush=True
        )

        return {"ok": True}

    except OSError:
        return {"error": "Unable to move screenshot"}
