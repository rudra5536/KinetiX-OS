from pathlib import Path
import subprocess
import json
import os
import sys

BASE = Path("/run/kinetix")
GAMES = BASE / "games"

code = int(sys.argv[1])

catalog = json.loads(
    (BASE / "game-index.json").read_text()
)

game = next(
    (
        entry for entry in catalog
        if entry["launchCode"] == code
    ),
    None
)

if game is None:
    print("[Velocity] Unknown game selection", flush=True)
    sys.exit(1)

folder = (GAMES / game["id"]).resolve()

if folder.parent != GAMES.resolve():
    print("[Velocity] Invalid game directory", flush=True)
    sys.exit(1)

launcher = (folder / "play").resolve()

if (
    launcher.parent != folder
    or not launcher.is_file()
    or not os.access(launcher, os.X_OK)
):
    print("[Velocity] Missing executable", flush=True)
    sys.exit(1)

print(
    "[Velocity] Launching:",
    game["title"],
    flush=True
)

try:
    result = subprocess.run(
        [str(launcher)],
        cwd=str(folder),
        check=False
    )

    print(
        "[Velocity] Game exited:",
        result.returncode,
        flush=True
    )

except OSError as error:
    print(
        "[Velocity] Launch failed:",
        error,
        flush=True
    )

    sys.exit(1)
