from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.basePen import BasePen
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont

from shapely.geometry import LineString, Point
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

from glyphs import GLYPHS

OUTPUT = Path("src/fonts")
OUTPUT.mkdir(parents=True, exist_ok=True)

UPM = 1000
SCALE = 47

WEIGHTS = {
    "Regular": (400, 1.48),
    "Medium": (500, 1.68),
    "SemiBold": (600, 1.90),
    "Bold": (700, 2.12),
}

class OutlineReader(BasePen):
    def __init__(self):
        super().__init__(None)
        self.paths = []
        self.points = []

    def finish(self):
        if self.points:
            self.paths.append(self.points)
        self.points = []

    def _moveTo(self, p):
        self.finish()
        self.points = [p]

    def _lineTo(self, p):
        self.points.append(p)

    def _qCurveToOne(self, control, end):
        start = self.points[-1]

        for i in range(1, 17):
            t = i / 16
            u = 1 - t

            x = (
                u*u*start[0]
                + 2*u*t*control[0]
                + t*t*end[0]
            )

            y = (
                u*u*start[1]
                + 2*u*t*control[1]
                + t*t*end[1]
            )

            self.points.append((x, y))

    def _curveToOne(self, p1, p2, p3):
        start = self.points[-1]

        for i in range(1, 21):
            t = i / 20
            u = 1 - t

            x = (
                u**3 * start[0]
                + 3*u*u*t*p1[0]
                + 3*u*t*t*p2[0]
                + t**3*p3[0]
            )

            y = (
                u**3 * start[1]
                + 3*u*u*t*p1[1]
                + 3*u*t*t*p2[1]
                + t**3*p3[1]
            )

            self.points.append((x,y))

    def _closePath(self):
        if self.points:
            self.points.append(self.points[0])
        self.finish()

    def _endPath(self):
        self.finish()


def build_glyph(path, stroke):
    pen = TTGlyphPen(None)

    if not path:
        return pen.glyph(), 0

    reader = OutlineReader()

    parse_path(path, reader)
    reader.finish()

    shapes = []

    for points in reader.paths:
        if len(points) < 2:
            continue

        if len(set(points)) == 1:
            shape = Point(points[0]).buffer(stroke / 2)
        else:
            shape = LineString(points).buffer(
                stroke / 2,
                cap_style=1,
                join_style=1,
                resolution=8
            )

        shapes.append(shape)

    if not shapes:
        return pen.glyph(), 0

    geometry = unary_union(shapes).simplify(
        0.018,
        preserve_topology=True
    )

    polygons = (
        list(geometry.geoms)
        if geometry.geom_type == "MultiPolygon"
        else [geometry]
    )

    left = round(geometry.bounds[0] * SCALE) + 28

    for polygon in polygons:
        polygon = orient(polygon, sign=-1.0)

        rings = [polygon.exterior, *polygon.interiors]

        for ring in rings:
            points = []

            for x,y in list(ring.coords)[:-1]:
                point = (
                    round(x * SCALE) + 28,
                    round(y * SCALE)
                )

                if not points or point != points[-1]:
                    points.append(point)

            if len(set(points)) < 3:
                continue

            pen.moveTo(points[0])

            for point in points[1:]:
                pen.lineTo(point)

            pen.closePath()

    return pen.glyph(), left


def compile_font(style, weight, stroke):
    fb = FontBuilder(UPM, isTTF=True)

    glyphs = {}
    metrics = {}
    cmap = {}

    missing, lsb = build_glyph(
        "M2 0 L2 14 L10 14 L10 0 Z M2 0 L10 14",
        stroke
    )

    glyphs[".notdef"] = missing
    metrics[".notdef"] = (620, lsb)

    for character, (width, path) in sorted(
        GLYPHS.items(),
        key=lambda item: ord(item[0])
    ):
        cp = ord(character)
        name = "space" if cp == 32 else f"uni{cp:04X}"

        glyph, left = build_glyph(path, stroke)

        glyphs[name] = glyph
        metrics[name] = (round(width * SCALE) + 56, left)
        cmap[cp] = name

    fb.setupGlyphOrder(list(glyphs.keys()))
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    fb.setupHorizontalMetrics(metrics)

    fb.setupHorizontalHeader(
        ascent=825,
        descent=-250,
        lineGap=30
    )

    family = "KinetiX Sans"

    fb.setupNameTable({
        "familyName": family,
        "styleName": style,
        "typographicFamily": family,
        "typographicSubfamily": style,
        "uniqueFontIdentifier": f"KinetiXSans-1.000-{style}",
        "fullName": f"KinetiX Sans {style}",
        "psName": f"KinetiXSans-{style}",
        "version": "Version 1.000",
        "designer": "KinetiX Project",
        "description": "Original geometric interface typeface for KinetiX OS."
    })

    fb.setupOS2(
        sTypoAscender=825,
        sTypoDescender=-250,
        sTypoLineGap=30,
        usWinAscent=825,
        usWinDescent=250,
        usWeightClass=weight,
        usWidthClass=5,
        sxHeight=494,
        sCapHeight=658,
        fsSelection=32 if weight == 700 else (
            64 if weight == 400 else 0
        )
    )

    fb.setupPost()
    fb.setupMaxp()

    if weight == 700:
        fb.font["head"].macStyle |= 1

    output = OUTPUT / f"KinetiXSans-{style}.ttf"

    fb.save(output)

    check = TTFont(output)
    mapped = check.getBestCmap()

    assert all(i in mapped for i in range(32,127))

    print(
        f"Generated {output.name} | "
        f"{len(mapped)} characters | "
        f"Weight {weight}"
    )

    check.close()


for style, (weight, stroke) in WEIGHTS.items():
    compile_font(style, weight, stroke)

print()
print("KinetiX Sans build complete.")
