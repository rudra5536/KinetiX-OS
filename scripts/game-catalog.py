from pathlib import Path
import json
import os
import re
import shutil
import sys

source = Path("games-local")
source.mkdir(exist_ok=True)

app = Path(sys.argv[1])

destination = app / "games"
destination.mkdir(parents=True, exist_ok=True)

catalog = []

for folder in sorted(source.iterdir()):

    if not folder.is_dir() or folder.is_symlink():
        continue

    if not re.fullmatch(r"[A-Za-z0-9_-]+", folder.name):
        print("Skipping invalid game directory:", folder.name)
        continue

    manifest = folder / "game.json"
    launcher = folder / "play"

    if not manifest.is_file():
        continue

    if not launcher.is_file():
        print("Missing launcher:", folder.name)
        continue

    if not os.access(launcher, os.X_OK):
        print("Launcher must be executable:", folder.name)
        continue

    if any(p.is_symlink() for p in folder.rglob("*")):
        print("Skipping package containing symbolic links:", folder.name)
        continue

    data = json.loads(manifest.read_text())

    title = data.get("title", "").strip()

    if not title:
        print("Missing game title:", folder.name)
        continue

    if len(catalog) >= 60:
        raise SystemExit("Current launcher supports 60 games.")

    target = destination / folder.name

    shutil.copytree(
        folder,
        target,
        dirs_exist_ok=True
    )

    def artwork(filename):
        if (folder / filename).is_file():
            return (
                "file:///run/kinetix/games/"
                + folder.name + "/" + filename
            )
        return ""

    entry = {
        "id": folder.name,
        "title": title,
        "developer": data.get("developer", ""),
        "genre": data.get("genre", ""),
        "mode": data.get("mode", ""),
        "description": data.get("description", ""),
        "version": data.get("version", ""),
        "cover": artwork("cover.jpg"),
        "hero": artwork("hero.jpg"),
        "logo": artwork("logo.png"),
        "installed": True,
        "favorite": False,
        "launchCode": 40 + len(catalog)
    }

    catalog.append(entry)

    print("Registered:", title)

(app / "GameCatalog.js").write_text(
    ".pragma library\n\nvar games = "
    + json.dumps(catalog, ensure_ascii=True, indent=2)
    + ";\n"
)

(app / "game-index.json").write_text(
    json.dumps(catalog, indent=2)
)

print("Total installed games:", len(catalog))
