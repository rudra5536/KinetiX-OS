from pathlib import Path
import threading
import urllib.request
import hashlib
import json
import shutil
import os
import time

ROOT = Path.home() / ".kinetix-store"
PACKAGES = ROOT / "packages"

PACKAGES.mkdir(parents=True, exist_ok=True)

MANIFEST = Path(__file__).with_name(
    "store-catalog.json"
)

CATALOG = json.loads(
    MANIFEST.read_text()
)["games"]

GAMES = {
    game["id"]: game
    for game in CATALOG
}

BASE = "http://10.0.2.2:47830/packages/"

lock = threading.Lock()
jobs = {}
cancelled = set()


def package_path(game):
    return PACKAGES / game["package"]


def status():

    result = []

    with lock:
        for game in CATALOG:

            item = dict(game)

            path = package_path(game)

            item.update({
                "state": "available",
                "progress": 0,
                "speed": 0,
                "error": ""
            })

            if path.exists():
                item["state"] = "downloaded"
                item["progress"] = 100

            if game["id"] in jobs:
                item.update(jobs[game["id"]])

            result.append(item)

    return {
        "games": result,
        "persistent": bool(os.getenv("KXDISK")),
        "free": shutil.disk_usage(ROOT).free
    }


def worker(game_id):

    game = GAMES[game_id]

    destination = package_path(game)

    temp = destination.with_suffix(".part")

    digest = hashlib.sha256()

    received = 0

    started = time.monotonic()

    try:
        if not os.getenv("KXDISK"):
            raise RuntimeError("Persistent storage required")

        if shutil.disk_usage(ROOT).free < game["size"] + 16777216:
            raise RuntimeError("Not enough free space")

        request = urllib.request.Request(
            BASE + game["package"],
            headers={
                "User-Agent": "KinetiX-Store/0.1"
            }
        )

        with urllib.request.urlopen(
            request,
            timeout=30
        ) as response:

            with temp.open("wb") as output:

                while True:

                    with lock:
                        if game_id in cancelled:
                            raise InterruptedError()

                    chunk = response.read(65536)

                    if not chunk:
                        break

                    received += len(chunk)

                    if received > game["size"]:
                        raise RuntimeError(
                            "Unexpected download size"
                        )

                    output.write(chunk)

                    digest.update(chunk)

                    elapsed = max(
                        0.1,
                        time.monotonic() - started
                    )

                    with lock:
                        jobs[game_id] = {
                            "state": "downloading",
                            "progress": round(
                                received * 100 / game["size"]
                            ),
                            "speed": round(
                                received / elapsed
                            )
                        }

                output.flush()
                os.fsync(output.fileno())

        if received != game["size"]:
            raise RuntimeError("Incomplete download")

        if digest.hexdigest() != game["sha256"]:
            raise RuntimeError("Checksum mismatch")

        with lock:

            if game_id in cancelled:
                raise InterruptedError()

            temp.replace(destination)

            jobs.pop(game_id, None)

            cancelled.discard(game_id)

        print(
            "[Store] Download verified:",
            game["title"],
            flush=True
        )

    except InterruptedError:

        temp.unlink(missing_ok=True)

        with lock:
            jobs.pop(game_id, None)
            cancelled.discard(game_id)

    except Exception as error:

        temp.unlink(missing_ok=True)

        with lock:
            jobs[game_id] = {
                "state": "error",
                "error": str(error),
                "progress": 0,
                "speed": 0
            }

        print(
            "[Store] Download failed:",
            str(error),
            flush=True
        )


def perform_store(op, data):

    if op == "store-list":
        return status()

    game_id = data.get("id", "")

    if game_id not in GAMES:
        return {"error": "Unknown game"}

    game = GAMES[game_id]

    if op == "store-download":

        with lock:

            if package_path(game).exists():
                return {"error": "Already downloaded"}

            if jobs.get(game_id, {}).get(
                "state"
            ) == "downloading":
                return {"error": "Download already running"}

            cancelled.discard(game_id)

            jobs[game_id] = {
                "state": "downloading",
                "progress": 0,
                "speed": 0
            }

        threading.Thread(
            target=worker,
            args=(game_id,),
            daemon=True
        ).start()

        return {"ok": True}

    if op == "store-cancel":

        with lock:
            if jobs.get(game_id, {}).get(
                "state"
            ) == "downloading":
                cancelled.add(game_id)

        return {"ok": True}

    if op == "store-remove":

        with lock:

            if jobs.get(game_id, {}).get(
                "state"
            ) == "downloading":
                return {"error": "Cancel the download first"}

            package_path(game).unlink(missing_ok=True)

            jobs.pop(game_id, None)

        return {"ok": True}

    return {"error": "Unknown Store operation"}
