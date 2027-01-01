from pathlib import Path
import re

src = Path("src")
main = src / "Main.qml"

s = main.read_text()

weights = ["Regular", "Medium", "SemiBold", "Bold"]

for weight in weights:
    font = src / "fonts" / f"KinetiXSans-{weight}.ttf"
    if not font.exists():
        raise SystemExit(f"Missing font: {font}")

s = s.replace(
    "OpenSans-Regular.ttf",
    "fonts/KinetiXSans-Regular.ttf"
)

s = s.replace(
    "OpenSans-Bold.ttf",
    "fonts/KinetiXSans-Bold.ttf"
)

if "id: mediumFont" not in s:
    position = s.index("    property color accent:")

    loaders = '''
    FontLoader {
        id: mediumFont
        source: "fonts/KinetiXSans-Medium.ttf"
    }

    FontLoader {
        id: semiBoldFont
        source: "fonts/KinetiXSans-SemiBold.ttf"
    }

'''

    s = s[:position] + loaders + s[position:]

main.write_text(s)

for path in src.rglob("*.qml"):
    text = path.read_text()

    if path.name == "TopBar.qml":
        text = text.replace(
            "font.pixelSize: 21",
            "font.pixelSize: 20"
        )

        text = text.replace(
            "font.bold: true",
            "font.weight: Font.Medium"
        )

    elif path.name == "BottomBar.qml":
        text = text.replace(
            "font.pixelSize: 18",
            "font.pixelSize: 17"
        )

        text = text.replace(
            "font.bold: true",
            "font.weight: Font.Medium"
        )

    elif path.name == "Home.qml":
        text = text.replace(
            "font.pixelSize: 28",
            "font.pixelSize: 26"
        )

        text = text.replace(
            "font.pixelSize: 26\n        font.bold: true",
            "font.pixelSize: 25\n        font.weight: Font.DemiBold"
        )

        text = text.replace(
            "font.bold: true",
            "font.weight: Font.DemiBold"
        )

    path.write_text(text)

    print("Updated", path)

print("KinetiX Sans applied to Velocity shell.")
