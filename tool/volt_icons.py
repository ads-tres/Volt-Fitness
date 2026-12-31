"""Builds the app's icon font from the outline icons below.

    python3 -m venv /tmp/icons && /tmp/icons/bin/pip install fonttools shapely
    /tmp/icons/bin/python tool/volt_icons.py

Writes assets/fonts/VoltIcons.ttf and lib/core/design/volt_icons.dart. Each
icon is drawn on a 24 x 24 grid with a round pen, as in an SVG: a string is a
path, `c(x, y, r)` a circle and `r(x, y, w, h, radius)` a rounded box. Add new
icons at the end, so the others keep their code points.
"""

import math
import pathlib

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.basePen import BasePen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path
from shapely.geometry import LineString, Point
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

PEN = 1.8
BOLD = 2.2
SCALE = 40
ROOT = pathlib.Path(__file__).resolve().parent.parent


def c(x, y, r):
    return f"M{x - r} {y}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0Z"


def r(x, y, w, h, q):
    return (
        f"M{x + q} {y}h{w - 2 * q}a{q} {q} 0 0 1 {q} {q}v{h - 2 * q}a{q} {q} 0 0 1 {-q} {q}"
        f"h{-(w - 2 * q)}a{q} {q} 0 0 1 {-q} {-q}v{-(h - 2 * q)}a{q} {q} 0 0 1 {q} {-q}Z"
    )


HOME = ["M4 10.8 12 4l8 6.8V20h-5.5v-5.5h-5V20H4Z"]
CARD = [r(3.5, 5.5, 17, 13, 2.5), "M3.5 10h17M7 14.5h4"]
WALLET = ["M4 7.5A2.5 2.5 0 0 1 6.5 5H17v3.5M4 7.5V17a2.5 2.5 0 0 0 2.5 2.5H20v-11H5M16 14h.5"]
PERSON = [c(12, 8, 3.8), "M4.5 20c.8-3.8 3.7-5.8 7.5-5.8s6.7 2 7.5 5.8"]
SCAN = [
    "M4 8V5.5A1.5 1.5 0 0 1 5.5 4H8M16 4h2.5A1.5 1.5 0 0 1 20 5.500V8M20 16v2.5a1.5 1.5 0 0 1-1.5 1.5H16"
    "M8 20H5.5A1.5 1.5 0 0 1 4 18.5V16M7.5 12h9"
]
SEARCH = [c(11, 11, 6.5), "m16 16 4.5 4.5"]
CALENDAR = [r(4, 5.5, 16, 14.5, 2.5), "M4 10h16M8.5 3.5v4M15.5 3.5v4"]
MENU = [r(x, y, 6.5, 6.5, 2) for x in (4, 13.5) for y in (4, 13.5)]
RING = c(12, 12, 8.5)

# name: (what it is used for, shapes, pen)
ICONS = {
    "home": ("Home.", HOME, PEN),
    "homeOpen": ("Home, as the open tab.", HOME, BOLD),
    "card": ("A plan or membership.", CARD, PEN),
    "cardOpen": ("A plan, as the open tab.", CARD, BOLD),
    "wallet": ("Payments.", WALLET, PEN),
    "walletOpen": ("Payments, as the open tab.", WALLET, BOLD),
    "person": ("A person.", PERSON, PEN),
    "personOpen": ("Profile, as the open tab.", PERSON, BOLD),
    "scan": ("Scanning a QR.", SCAN, PEN),
    "scanOpen": ("Scan, as the open tab.", SCAN, BOLD),
    "search": ("Searching.", SEARCH, PEN),
    "searchOpen": ("The desk, as the open tab.", SEARCH, BOLD),
    "calendar": ("A day or date.", CALENDAR, PEN),
    "calendarOpen": ("Today, as the open tab.", CALENDAR, BOLD),
    "menu": ("Everything else.", MENU, PEN),
    "menuOpen": ("The menu, as the open tab.", MENU, BOLD),
    "qr": (
        "The check-in QR.",
        [r(3.5, 3.5, 6.5, 6.5, 1.2), r(14, 3.5, 6.5, 6.5, 1.2), r(3.5, 14, 6.5, 6.5, 1.2),
         "M14 14h2.5v2.5M14 20.5h2.5M20.5 17.5v3"],
        1.9,
    ),
    "bell": ("Notifications.", ["M6 9.5a6 6 0 0 1 12 0c0 5 2 6.5 2 6.5H4s2-1.5 2-6.5Z", "M10 19.5a2.2 2.2 0 0 0 4 0"], PEN),
    "globe": (
        "The language.",
        [RING, "M3.5 12h17M12 3.5c2.5 2.5 3.5 5.3 3.5 8.5s-1 6-3.5 8.500c-2.5-2.5-3.5-5.3-3.5-8.5s1-6 3.5-8.5Z"],
        PEN,
    ),
    "check": ("Done, booked, paid.", ["m5.5 12.5 4.2 4.2L18.5 8"], 2.4),
    "close": ("Close, or turned away.", ["M7 7l10 10M17 7 7 17"], 2.2),
    "plus": ("Add.", ["M12 5v14M5 12h14"], 2),
    "minus": ("Take away.", ["M5 12h14"], 2),
    "forward": ("Opens what it stands beside.", ["m9 5 7 7-7 7"], 2),
    "back": ("Back.", ["m15 5-7 7 7 7"], 2),
    "down": ("Opens below.", ["m5 9 7 7 7-7"], 2),
    "next": ("On to the next.", ["M5 12h14M13 6l6 6-6 6"], 2),
    "clock": ("A time.", [RING, "M12 7.5V12l3 2"], PEN),
    "bag": ("The shop.", ["M5 8h14l-1 12H6L5 8Z", "M9 10V7a3 3 0 0 1 6 0v3"], PEN),
    "cash": ("Cash.", [r(3.5, 6.5, 17, 11, 2), c(12, 12, 2.3), "M7 12h.1M17 12h.1"], PEN),
    "phone": ("A phone.", [r(7, 3, 10, 18, 2.5), "M11 18h2"], PEN),
    "call": (
        "Calling.",
        ["M6 4h3l1.5 4-2 1.5a11 11 0 0 0 6 6l1.5-2 4 1.5v3a1.5 1.5 0 0 1-1.5 1.5C11 19.5 4.5 13 4.5 5.5A1.5 1.5 0 0 1 6 4Z"],
        PEN,
    ),
    "download": ("Saving to the phone.", ["M12 4v11M7.5 11l4.5 4.5 4.5-4.5M5 20h14"], PEN),
    "upload": ("Sending what waited.", ["M12 15.5v-11M7.5 9 12 4.5 16.5 9M5 20h14"], PEN),
    "pin": ("A branch.", ["M12 21s6.5-5.7 6.5-11a6.5 6.5 0 0 0-13 0c0 5.3 6.5 11 6.5 11Z", c(12, 10, 2.3)], PEN),
    "swap": ("Swapping or changing.", ["M5 9h13l-3.5-3.5M19 15H6l3.5 3.5"], PEN),
    "receipt": ("A receipt or invoice.", ["M6 3.5h12v17l-3-2-3 2-3-2-3 2v-17Z", "M9.5 8.5h5M9.5 12.5h5"], PEN),
    "lead": ("A lead.", ["M12 4v5M12 15v5M4 12h5M15 12h5", c(12, 12, 3)], PEN),
    "door": ("The door.", ["M6 20.5V4.5A1 1 0 0 1 7 3.5h10a1 1 0 0 1 1 1v16M4 20.5h16M14.5 12v1"], PEN),
    "dumbbell": ("Training.", ["M3.5 12h17M6 8v8M18 8v8M8.5 6.5v11M15.5 6.5v11"], PEN),
    "people": (
        "A class, or more than one person.",
        [c(9, 8.5, 3.3), "M3 19c.6-3.2 2.9-5 6-5s5.4 1.8 6 5M16 5.5a3.3 3.3 0 0 1 0 6M18 14.5c1.7.7 2.7 2.3 3 4.5"],
        PEN,
    ),
    "gift": (
        "Something free.",
        [r(4, 9, 16, 11, 1.5),
         "M4 13h16M12 9v11M12 9c-2 0-4.5-.8-4.5-2.7C7.5 3.7 11 4 12 9c1-5 4.5-5.3 4.5-2.7C16.5 8.2 14 9 12 9Z"],
        PEN,
    ),
    "handOver": ("Handing cash over.", ["M12 20V9M7.5 12.5 12 8l4.5 4.5M5 4h14"], PEN),
    "bars": ("The numbers.", ["M5 20v-7M12 20V5M19 20v-10"], PEN),
    "checkCircle": ("Done.", [RING, "m8.2 12.3 2.7 2.7 5-5.6"], PEN),
    "closeCircle": ("Cancelled.", [RING, "M9.2 9.2l5.6 5.6M14.8 9.2l-5.6 5.6"], PEN),
    "block": ("Not allowed.", [RING, "M6.2 6.2l11.6 11.6"], PEN),
    "info": ("More about it.", [RING, "M12 11.5v4.7M12 7.9v.1"], PEN),
    "alert": ("Something went wrong.", [RING, "M12 7.5v5.3M12 16v.1"], PEN),
    "pause": ("Paused.", [RING, "M10 9.2v5.6M14 9.2v5.6"], PEN),
    "radioOff": ("Not the one chosen.", [RING], 1.5),
    "radioOn": ("The one chosen.", [c(12, 12, 6.5)], 5.5),
    "renew": ("Renews or repeats.", ["M19.5 12a7.5 7.5 0 1 1-2.2-5.3L19.5 9M19.5 4.5V9H15"], PEN),
    "undo": ("Takes it back.", ["M8 5 4 9l4 4M4 9h10a5.5 5.5 0 0 1 0 11H9"], PEN),
    "freeze": (
        "Frozen.",
        ["M12 3.5v17M4.6 7.75l14.8 8.5M19.4 7.75 4.6 16.25", "M9.8 5 12 7l2.2-2M9.8 19 12 17l2.2 2"],
        PEN,
    ),
    "lock": ("Locked or secured.", [r(5.5, 10.5, 13, 9.5, 2.5), "M8.5 10.5V8a3.5 3.5 0 0 1 7 0v2.5"], PEN),
    "edit": ("Changing it.", ["M5 19l.9-3.8L16 5.1a1.8 1.8 0 0 1 2.6 0l.3.3a1.8 1.8 0 0 1 0 2.6L8.8 18.1 5 19ZM14.4 6.7l2.9 2.9"], PEN),
    "trash": ("Taking it off.", ["M4.5 7h15M9.5 7V4.5h5V7M6.5 7l.8 12.5h9.4L17.5 7M10.2 10.5v5.500M13.8 10.5v5.5"], PEN),
    "camera": ("Taking a photo.", ["M5.500 8h2.3L9.3 5.500h5.4L16.200 8h2.300A1.500 1.500 0 0 1 20 9.500v8a1.500 1.500 0 0 1-1.500 1.500h-13A1.500 1.500 0 0 1 4 17.500v-8A1.500 1.500 0 0 1 5.500 8Z", c(12, 13.200, 3.1)], PEN),
    "photo": ("A photo.", [r(4, 5, 16, 14, 2.5), c(9, 9.8, 1.5), "M4.800 17l4.700-4.300 3.500 3 2.800-2.400 3.700 3.200"], PEN),
    "offline": ("No internet.", ["M9.2 6.7A5.500 5.500 0 0 1 17 10.500a4 4 0 0 1 2.900 6.300M16.500 18.500H7.500a4.300 4.300 0 0 1-1-8.400M4.500 4.500l15 15"], PEN),
    "openOutside": ("Opens outside the app.", ["M13.500 4.500h6v6M19.500 4.500 11 13M17 13.500v5a1.500 1.500 0 0 1-1.500 1.500h-10A1.500 1.500 0 0 1 4 18.500v-10A1.500 1.500 0 0 1 5.500 7h5"], PEN),
    "share": ("Sharing.", ["M12 15V4M8 7.500 12 3.500l4 4M7 11H5v9h14v-9h-2"], PEN),
    "link": ("A link.", ["M10 14a4 4 0 0 0 5.700 0l3-3a4 4 0 0 0-5.700-5.700l-1.200 1.200M14 10a4 4 0 0 0-5.700 0l-3 3a4 4 0 0 0 5.700 5.700l1.200-1.200"], PEN),
    "copy": ("Copying.", [r(8.5, 8.5, 11, 11, 2.5), "M15.500 8.500V6A1.500 1.500 0 0 0 14 4.500H6A1.500 1.500 0 0 0 4.500 6v8A1.500 1.500 0 0 0 6 15.500h2.500"], PEN),
    "signOut": ("Signing or clocking out.", ["M14 4.500H6.500A1.500 1.500 0 0 0 5 6v12a1.500 1.500 0 0 0 1.500 1.500H14M10.500 12H20M16.500 8.500 20 12l-3.500 3.500"], PEN),
    "signIn": ("Clocking in.", ["M10 4.500h7.500A1.500 1.500 0 0 1 19 6v12a1.500 1.500 0 0 1-1.500 1.500H10M4 12h10M10.500 8.500 14 12l-3.500 3.500"], PEN),
    "offer": ("A promo code or price.", ["M4.500 5.500a1 1 0 0 1 1-1h6l8 8-7 7-8-8Z", c(8.4, 8.4, 0.6)], PEN),
    "ticket": ("A class pass.", ["M4 7h16v3.200a1.900 1.900 0 0 0 0 3.600V17H4v-3.200a1.900 1.900 0 0 0 0-3.600ZM14 7.500V9M14 11.200v1.600M14 15v1.500"], PEN),
    "message": ("A text message.", ["M5 5.500h14A1.500 1.500 0 0 1 20.500 7v8.500A1.500 1.500 0 0 1 19 17h-7.500l-4 3.500V17H5a1.500 1.500 0 0 1-1.500-1.500V7A1.500 1.500 0 0 1 5 5.500ZM8 11.200h.1M12 11.200h.1M16 11.200h.1"], PEN),
    "mail": ("Email.", [r(3.5, 5.5, 17, 13, 2.5), "m5 8 7 5.500L19 8"], PEN),
    "news": ("News from the gym.", ["M4.500 10v4H8l8.500 4.500v-13L8 10ZM19.500 10v4M8 14l1 5h2.500"], PEN),
    "waiting": ("Waiting.", ["M7 4h10M7 20h10M8.200 4c0 4.500 3.800 5.500 3.800 8s-3.800 3.500-3.800 8M15.800 4c0 4.500-3.800 5.500-3.800 8s3.800 3.500 3.800 8"], PEN),
    "scale": ("Measurements.", [r(4, 4, 16, 16, 4), "M8 10a5.500 5.500 0 0 1 8 0l-2.200 2.200a2.600 2.600 0 0 0-3.600 0Z"], PEN),
    "sun": ("A day off, or a day pass.", [c(12, 12, 3.8), "M12 3.500v2M12 18.500v2M3.500 12h2M18.500 12h2M6 6l1.400 1.400M16.600 16.600 18 18M18 6l-1.400 1.400M7.400 16.600 6 18"], PEN),
    "bank": ("A bank, or wages.", ["M4.500 9.500 12 4.500l7.500 5ZM6.500 12.500V17M10.200 12.500V17M13.800 12.500V17M17.500 12.500V17M4.500 20h15"], PEN),
    "badge": ("Staff.", [r(4, 6.5, 16, 13, 2.5), "M10 6.500V4h4v2.500", c(9, 12.2, 1.7), "M6.500 16.500c.500-1.300 1.400-1.900 2.500-1.900s2 .600 2.500 1.900M14 12h3M14 15.300h3"], PEN),
    "bolt": ("Volt.", ["M13 3.500 5.500 13.500H11l-1 7 7.500-10H12Z"], PEN),
    "percent": ("A percentage.", ["M18 6 6 18", c(7.5, 7.5, 2), c(16.5, 16.5, 2)], PEN),
    "number": ("A reference number.", ["M9.500 4.500 7.500 19.500M16.500 4.500l-2 15M5 9.200h14.500M4.500 14.800H19"], PEN),
    "truck": ("Stock coming in.", ["M3.500 6.500h10v10h-10ZM13.500 10h4l3 3.200v3.300h-7", c(7.2, 17.5, 1.8), c(17, 17.5, 1.8)], PEN),
    "flag": ("A goal.", ["M6 20.500v-16M6 5c3-1.600 5.500 1.600 12 0v8c-6.500 1.600-9-1.600-12 0"], PEN),
    "cake": ("A birthday.", ["M5 19.500h14v-7a1.500 1.500 0 0 0-1.500-1.500h-11A1.500 1.500 0 0 0 5 12.500ZM12 11V7.800M12 4.600v.1M5 15.500c1.800 1.500 2.900 1.500 4.700 0 1.700 1.500 2.900 1.500 4.600 0 1.800 1.500 2.900 1.500 4.700 0"], PEN),
    "history": ("What happened before.", ["M4.500 12a7.500 7.500 0 1 0 2.200-5.300L4.500 9M4.500 4.500V9H9M12 8v4.300l2.800 1.700"], PEN),
    "personAdd": ("A new person.", [c(10, 8, 3.6), "M3 19.500c.700-3.500 3.400-5.300 7-5.300 1.300 0 2.500.200 3.500.700M18 14.500v6M15 17.500h6"], PEN),
    "allRead": ("Everything is read.", ["m3 12.500 4 4L15.500 8M11.600 15.200 12.900 16.500 21.400 8"], 2),
    "at": ("An email address.", [c(12, 12, 3.5), "M15.500 8.500v5a2.300 2.300 0 0 0 4.500.500v-2a8 8 0 1 0-3.200 6.400"], PEN),
}


class Lines(BasePen):
    """Flattens a path into the points of each of its lines."""

    def __init__(self):
        super().__init__(None)
        self.lines = []

    def _moveTo(self, p):
        self.lines.append([p])

    def _lineTo(self, p):
        self.lines[-1].append(p)

    def _curveToOne(self, a, b, d):
        o = self.lines[-1][-1]
        for i in range(1, 17):
            t = i / 16
            u = 1 - t
            self.lines[-1].append(
                tuple(u**3 * o[k] + 3 * u * u * t * a[k] + 3 * u * t * t * b[k] + t**3 * d[k] for k in (0, 1))
            )

    def _closePath(self):
        self.lines[-1].append(self.lines[-1][0])

    def _endPath(self):
        pass


def outline(shapes, pen):
    drawn = Lines()
    for shape in shapes:
        parse_path(shape, drawn)
    parts = []
    for line in drawn.lines:
        points = [p for i, p in enumerate(line) if i == 0 or math.dist(p, line[i - 1]) > 1e-6]
        shape = Point(points[0]) if len(points) == 1 else LineString(points)
        parts.append(shape.buffer(pen / 2, quad_segs=12))
    joined = unary_union(parts).simplify(0.008)
    return list(getattr(joined, "geoms", [joined]))


def glyph(polygons):
    pen = TTGlyphPen(None)
    for polygon in polygons:
        # Fonts fill clockwise outlines and leave holes the other way round;
        # turning the y axis over flips both.
        polygon = orient(polygon, 1)
        for ring in (polygon.exterior, *polygon.interiors):
            points = [(round(x * SCALE), round((24 - y) * SCALE)) for x, y in list(ring.coords)[:-1]]
            pen.moveTo(points[0])
            for point in points[1:]:
                pen.lineTo(point)
            pen.closePath()
    return pen.glyph()


def main():
    names = list(ICONS)
    first = 0xE000
    glyphs = {".notdef": TTGlyphPen(None).glyph()}
    for name, (_, shapes, pen) in ICONS.items():
        glyphs[name] = glyph(outline(shapes, pen))
    font = FontBuilder(24 * SCALE, isTTF=True)
    font.setupGlyphOrder([".notdef", *names])
    font.setupCharacterMap({first + i: name for i, name in enumerate(names)})
    font.setupGlyf(glyphs)
    # A glyph is placed by its left bearing: at 0 each icon would sit left of
    # its middle.
    drawn = font.font["glyf"]
    font.setupHorizontalMetrics({name: (24 * SCALE, getattr(drawn[name], "xMin", 0)) for name in glyphs})
    font.setupHorizontalHeader(ascent=24 * SCALE, descent=0)
    font.setupNameTable({"familyName": "VoltIcons", "styleName": "Regular"})
    font.setupOS2(sTypoAscender=24 * SCALE, sTypoDescender=0, usWinAscent=24 * SCALE, usWinDescent=0)
    font.setupPost()
    font.font["head"].created = font.font["head"].modified = 0
    font.font.recalcTimestamp = False
    font.save(ROOT / "assets/fonts/VoltIcons.ttf")

    rows = "\n\n".join(
        f"  /// {use}\n  static const {name} = IconData(0x{first + i:x}, fontFamily: 'VoltIcons');"
        for i, (name, (use, _, _)) in enumerate(ICONS.items())
    )
    (ROOT / "lib/core/design/volt_icons.dart").write_text(
        "import 'package:flutter/widgets.dart';\n\n"
        "/// The app's thin outline icons, for `Icon`. Made by `tool/volt_icons.py`,\n"
        "/// which draws them: change them there, not here.\n"
        "abstract final class VoltIcons {\n" + rows + "\n}\n"
    )
    print(len(names), "icons")


main()
