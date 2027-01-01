import sys
import os
import json
import zipfile
import hashlib
import tempfile
import threading
import subprocess
import shutil

from pathlib import Path
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import urlparse

from retro_engine import Engine


ROOT = Path("/run/kinetix")

PACKAGES = (
    Path.home() /
    ".kinetix-store" /
    "packages"
)

SUPPORTED = {
    "2048": "2048_libretro.so",
    "mrboom": "mrboom_libretro.so"
}

game_id = sys.argv[1]

if game_id not in SUPPORTED:
    raise SystemExit("Unsupported game")

catalog = json.loads(
    (ROOT / "store-catalog.json").read_text()
)["games"]

game = next(
    (g for g in catalog if g["id"] == game_id),
    None
)

if not game:
    raise SystemExit("Missing game metadata")

expected = SUPPORTED[game_id]

if game["package"] != expected + ".zip":
    raise SystemExit("Unexpected package name")

archive_path = PACKAGES / game["package"]

if not archive_path.is_file():
    raise SystemExit("Game is not downloaded")

if archive_path.stat().st_size != game["size"]:
    raise SystemExit("Incorrect package size")

if game["size"] > 64 * 1024 * 1024:
    raise SystemExit("Package exceeds size limit")

raw = archive_path.read_bytes()

digest = hashlib.sha256(raw).hexdigest()

if digest != game["sha256"]:
    raise SystemExit("Package verification failed")

print(
    "[Runtime] Verified:",
    game["title"],
    flush=True
)

from io import BytesIO

with tempfile.TemporaryDirectory(
    prefix="kx-game-",
    dir="/run/runtime"
) as temp:

    lib = Path(temp) / expected

    with zipfile.ZipFile(BytesIO(raw)) as archive:

        member = archive.getinfo(expected)

        if member.file_size > 128 * 1024 * 1024:
            raise SystemExit("Core exceeds size limit")

        with archive.open(member) as source:
            with lib.open("wb") as output:
                shutil.copyfileobj(
                    source,
                    output
                )

    os.chmod(lib, 0o500)

    engine = Engine(lib, game_id)

    class Handler(BaseHTTPRequestHandler):

        def log_message(self, *args):
            pass

        def do_GET(self):

            path = urlparse(self.path).path

            if path != "/frame":
                self.send_error(404)
                return

            with engine.lock:
                frame = engine.frame

            if frame is None:
                self.send_error(503)
                return

            self.send_response(200)

            self.send_header(
                "Content-Type",
                "image/bmp"
            )

            self.send_header(
                "Content-Length",
                str(len(frame))
            )

            self.send_header(
                "Cache-Control",
                "no-store"
            )

            self.end_headers()

            try:
                self.wfile.write(frame)
            except BrokenPipeError:
                pass

        def do_POST(self):

            if self.path != "/input":
                self.send_error(404)
                return

            try:

                size = int(
                    self.headers.get(
                        "Content-Length",
                        "0"
                    )
                )

                if not 0 < size <= 10:
                    raise ValueError()

                value = int(self.rfile.read(size))

                engine.set_buttons(value)

            except ValueError:
                self.send_error(400)
                return

            self.send_response(200)
            self.send_header("Content-Length", "0")
            self.end_headers()

    with HTTPServer(
        ("127.0.0.1", 47831),
        Handler
    ) as server:

        threading.Thread(
            target=server.serve_forever,
            daemon=True
        ).start()

        game_thread = threading.Thread(
            target=engine.run,
            daemon=True
        )

        game_thread.start()

        print(
            "[Runtime] Starting video frontend",
            flush=True
        )

        library = "/usr/lib/kinetix/lib"

        qml = subprocess.Popen([
            library + "/ld-linux-x86-64.so.2",
            "--library-path",
            library,
            "/usr/lib/kinetix/bin/qml",
            str(ROOT / "RetroPlayer.qml")
        ])

        try:

            while qml.poll() is None:

                if not engine.running:
                    qml.terminate()
                    break

                game_thread.join(timeout=0.2)

                if not game_thread.is_alive():
                    qml.terminate()
                    break

        finally:

            engine.running = False

            server.shutdown()

            game_thread.join(timeout=3)

            if qml.poll() is None:
                qml.terminate()

            qml.wait()

            print(
                "[Runtime] Returning to KinetiX",
                flush=True
            )
