#!/usr/bin/env python3
"""C1 planning maps: the Falls Road, the Ice Mine and Act 1's route (docs/planning/c1-maps/).

Drawn by hand from the proposals in docs/planning/C1_LAYOUTS.md, in the style of the M4e plan's maps
(docs/planning/roadmap/m4e-maps/). Planning pictures only: nothing in the game or the tests reads them. When the
zones are built, tools/world/layout_map.gd draws them as built (docs/m4e/*.svg style) and replaces these.

    python3 tools/world/draw_c1_maps.py            # writes the three .svg files
Then render the .png copies with any SVG renderer (the C1 PR used headless Chromium).
"""
import math
import os
import random

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "docs", "planning", "c1-maps")
FONT = "DejaVu Sans, sans-serif"

# Colours (the M4e maps' palette).
BG, PANEL, PANEL_LINE = "#0f141c", "#18202b", "#2c3644"
TITLE, SUB, NOTE = "#f2f4f7", "#aab4c2", "#ff9d5c"
DROP, DROP_LINE = "#1d3550", "#3b5a7a"
MAIN, SIDE, SIDE_LINE = "#d9e2ee", "#6fa8d6", "#a9d2f2"
TROD, SIDE_C = "#ff9d5c", "#bfe3ff"
ISLAND, ISLAND_LINE = "#2f4034", "#6c8a6f"
ROCK, ROCK_LINE = "#3a3f47", "#7d848f"
HUT, HUT_LINE, HUT_TEXT = "#5a4632", "#d8c6a8", "#f2e6d0"
EDGE, CLOSED = "#e85bd8", "#e85bd8"
CHAMP, UNIQ, CACHE, LANTERN, LORE = "#4f7dff", "#e0b23c", "#d9a441", "#f0a040", "#cfd6df"
PAYS, EVENT, LANDMARK, WAYPT, CELLAR = "#79e0a0", "#f5c542", "#ff7a2f", "#bfe3ff", "#c8873a"
RED = "#c2352b"


class Svg:
    def __init__(self, w, h):
        self.w, self.h, self.parts = w, h, []
        self.add(f'<rect width="{w}" height="{h}" fill="{BG}"/>')

    def add(self, s):
        self.parts.append(s)

    def text(self, x, y, s, size=11, fill=TITLE, anchor="start", weight="normal", italic=False):
        s = s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
        st = ' font-style="italic"' if italic else ""
        self.add(f'<text x="{x:.1f}" y="{y:.1f}" font-family="{FONT}" font-size="{size}" fill="{fill}" '
                 f'text-anchor="{anchor}" font-weight="{weight}"{st}>{s}</text>')

    def lines(self, x, y, rows, size=11, fill=SUB, gap=None, anchor="start"):
        gap = gap or size * 1.45
        for i, r in enumerate(rows):
            self.text(x, y + i * gap, r, size, fill, anchor)
        return y + len(rows) * gap

    def poly(self, pts, fill, op=1.0, stroke="none", sw=1.0, dash=None):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        p = " ".join(f"{a:.1f},{b:.1f}" for a, b in pts)
        self.add(f'<polygon points="{p}" fill="{fill}" fill-opacity="{op}" stroke="{stroke}" stroke-width="{sw}"{d}/>')

    def pline(self, pts, stroke, sw=2.0, op=0.9, dash=None):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        p = " ".join(f"{a:.1f},{b:.1f}" for a, b in pts)
        self.add(f'<polyline points="{p}" fill="none" stroke="{stroke}" stroke-width="{sw}" stroke-opacity="{op}" '
                 f'stroke-linecap="round" stroke-linejoin="round"{d}/>')

    def save(self, name):
        os.makedirs(OUT, exist_ok=True)
        body = "\n".join(self.parts)
        with open(os.path.join(OUT, name), "w") as f:
            f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" '
                    f'viewBox="0 0 {self.w} {self.h}">\n{body}\n</svg>\n')


def band(pts, scale):
    """A road band: quads between centre points plus a disc at each point (a round-joined thick line)."""
    out = []
    for (x0, y0, h0), (x1, y1, h1) in zip(pts, pts[1:]):
        dx, dy = x1 - x0, y1 - y0
        n = math.hypot(dx, dy) or 1.0
        nx, ny = -dy / n, dx / n
        out.append(("poly", [(x0 + nx * h0 * scale, y0 + ny * h0 * scale), (x1 + nx * h1 * scale, y1 + ny * h1 * scale),
                             (x1 - nx * h1 * scale, y1 - ny * h1 * scale), (x0 - nx * h0 * scale, y0 - ny * h0 * scale)]))
    for x, y, h in pts:
        out.append(("circle", (x, y, h * scale)))
    return out


def draw_ground(svg, bands, fill, op, outline):
    """Several bands drawn as one shape: an outline pass a little wider, then the fill, each as one group."""
    for grow, colour, gop in ((1.6, outline, op + 0.25), (0.0, fill, op)):
        svg.add(f'<g opacity="{min(gop, 1.0):.2f}">')
        for kind, data in bands:
            if kind == "poly":
                if grow:
                    cx = sum(p[0] for p in data) / 4
                    cy = sum(p[1] for p in data) / 4
                    data = [(x + (x - cx) * 0.0, y + (y - cy) * 0.0) for x, y in data]
                    svg.add('<polygon points="%s" fill="%s" stroke="%s" stroke-width="%.1f" stroke-linejoin="round"/>'
                            % (" ".join(f"{a:.1f},{b:.1f}" for a, b in data), colour, colour, grow * 2))
                else:
                    svg.poly(data, colour)
            else:
                x, y, r = data
                svg.add(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r + grow:.1f}" fill="{colour}"/>')
        svg.add("</g>")


# ---------------------------------------------------------------------------------------------------------------- icons

def icon(svg, kind, x, y, label=None, lx=None, ly=None, anchor="start", lsize=10.5, lfill=TITLE):
    if kind == "landmark":
        pts = []
        for i in range(10):
            r = 9 if i % 2 == 0 else 4
            a = -math.pi / 2 + i * math.pi / 5
            pts.append((x + r * math.cos(a), y + r * math.sin(a)))
        svg.poly(pts, LANDMARK)
    elif kind == "waypoint":
        svg.add(f'<circle cx="{x}" cy="{y}" r="7" fill="{WAYPT}" stroke="#ffffff" stroke-width="1.2"/>')
        svg.add(f'<path d="M{x},{y - 4} C{x + 3},{y} {x + 2},{y + 3} {x},{y + 4} C{x - 2},{y + 3} {x - 3},{y} {x},{y - 4}Z" fill="#ffffff"/>')
    elif kind == "cellar":
        svg.add(f'<rect x="{x - 6}" y="{y - 6}" width="12" height="12" fill="{CELLAR}" stroke="#f2e6d0" stroke-width="1"/>')
        svg.text(x, y + 3.5, "C", 9, "#20140a", "middle", "bold")
    elif kind == "dungeon":
        svg.add(f'<rect x="{x - 7}" y="{y - 7}" width="14" height="14" fill="#7a8ea8" stroke="#ffffff" stroke-width="1.2"/>')
        svg.text(x, y + 3.5, "M", 9, "#0f141c", "middle", "bold")
    elif kind == "event":
        svg.add(f'<circle cx="{x}" cy="{y}" r="7" fill="none" stroke="{EVENT}" stroke-width="2.2"/>')
        svg.add(f'<circle cx="{x}" cy="{y}" r="2.4" fill="{EVENT}"/>')
    elif kind == "champion":
        svg.poly([(x, y - 6), (x + 5, y), (x, y + 6), (x - 5, y)], CHAMP, 1.0, "#c9d6ff", 0.8)
    elif kind == "unique":
        svg.poly([(x, y - 7), (x + 6, y), (x, y + 7), (x - 6, y)], UNIQ, 1.0, "#fff2c4", 0.8)
    elif kind == "cache":
        svg.add(f'<rect x="{x - 4}" y="{y - 3.5}" width="8" height="7" fill="{CACHE}" stroke="#5a3a10" stroke-width="0.8"/>')
    elif kind == "lore":
        svg.add(f'<circle cx="{x}" cy="{y}" r="5.5" fill="#3a4250" stroke="{LORE}" stroke-width="1.2"/>')
        svg.text(x, y + 3, "L", 7.5, LORE, "middle", "bold")
    elif kind == "lantern":
        svg.add(f'<circle cx="{x}" cy="{y}" r="3.6" fill="{LANTERN}"/>')
    elif kind == "pays":
        svg.add(f'<circle cx="{x}" cy="{y}" r="5.5" fill="none" stroke="{PAYS}" stroke-width="1.6"/>')
    elif kind == "edge":
        svg.add(f'<rect x="{x - 10}" y="{y - 3}" width="20" height="6" fill="{EDGE}" stroke="#ffd0f6" stroke-width="0.8"/>')
    elif kind == "closed":
        svg.add(f'<rect x="{x - 10}" y="{y - 3}" width="20" height="6" fill="none" stroke="{CLOSED}" stroke-width="1.6" stroke-dasharray="3,2"/>')
    elif kind == "drag":
        svg.pline([(x - 9, y), (x + 9, y)], "#9a6b52", 2.4, 0.95, "2,2")
    elif kind == "stair":
        svg.add(f'<rect x="{x - 5}" y="{y - 5}" width="10" height="10" fill="#e9eef5" stroke="#0f141c" stroke-width="1"/>')
        svg.pline([(x - 3, y + 2), (x - 3, y - 1), (x, y - 1), (x, y - 3), (x + 3, y - 3)], "#0f141c", 1.2, 1)
    elif kind == "seam":
        svg.add(f'<circle cx="{x}" cy="{y}" r="6" fill="{RED}" fill-opacity="0.85" stroke="#ff9d8f" stroke-width="1"/>')
    if label:
        svg.text(lx if lx is not None else x + 11, ly if ly is not None else y + 4, label, lsize, lfill, anchor)


LEGEND = [
    ("ground", "main road (trodden path in orange)"),
    ("side", "side path, loop or spur"),
    ("island", "solid island (rock, ice blocks): makes the loop"),
    ("rock", "rock rib inside a bend (no path round it)"),
    ("drop", "drop: gorge, falls or bog below (vista)"),
    ("landmark", "landmark (one per zone)"),
    ("waypoint", "waypoint (ward flame)"),
    ("dungeon", "dungeon door (the Ice Mine)"),
    ("cellar", "cellar door"),
    ("event", "event"),
    ("champion", "champion pack (hand-placed)"),
    ("unique", "named unique (guards a dead end)"),
    ("cache", "cache chest"),
    ("lore", "lore find (Tim's line)"),
    ("lantern", "warm lantern at a junction"),
    ("pays", "dead end that pays"),
    ("drag", "the drag marks (sledge furrows)"),
    ("edge", "zone edge, open"),
    ("closed", "zone edge, closed until C2"),
]


def legend(svg, x, y, keys=None):
    svg.text(x, y, "Legend", 14, TITLE, weight="bold")
    y += 20
    for k, label in LEGEND:
        if keys and k not in keys:
            continue
        cx, cy = x + 9, y - 4
        if k == "ground":
            svg.poly([(cx - 9, cy - 5), (cx + 9, cy - 5), (cx + 9, cy + 5), (cx - 9, cy + 5)], MAIN, 0.45, "#ffffff", 1)
            svg.pline([(cx - 8, cy), (cx + 8, cy)], TROD, 2)
        elif k == "side":
            svg.poly([(cx - 9, cy - 5), (cx + 9, cy - 5), (cx + 9, cy + 5), (cx - 9, cy + 5)], SIDE, 0.55, SIDE_LINE, 1)
        elif k == "island":
            svg.poly([(cx - 9, cy - 5), (cx + 9, cy - 5), (cx + 9, cy + 5), (cx - 9, cy + 5)], ISLAND, 0.95, ISLAND_LINE, 1)
        elif k == "rock":
            svg.poly([(cx - 9, cy - 5), (cx + 9, cy - 5), (cx + 9, cy + 5), (cx - 9, cy + 5)], ROCK, 0.95, ROCK_LINE, 1)
        elif k == "drop":
            svg.poly([(cx - 9, cy - 5), (cx + 9, cy - 5), (cx + 9, cy + 5), (cx - 9, cy + 5)], DROP, 0.9, DROP_LINE, 1)
        else:
            icon(svg, k, cx, cy)
        svg.text(x + 26, y, label, 11, "#dfe5ee")
        y += 19
    return y


def compass(svg, x, y, note=True):
    svg.add(f'<circle cx="{x}" cy="{y}" r="22" fill="none" stroke="#5b6675" stroke-width="1"/>')
    # Screen-up in game is world (-x, -z): up and to the left on these north-up maps.
    svg.pline([(x, y), (x - 11, y - 11)], "#ffffff", 2, 1)
    svg.text(x, y - 26, "-z", 9, SUB, "middle")
    if note:
        svg.text(x + 34, y - 4, "white arrow = screen-up in game", 11, "#dfe5ee")
        svg.text(x + 34, y + 11, "(the camera looks along -x -z;", 10.5, SUB)
        svg.text(x + 34, y + 25, "vistas work on the up-left side)", 10.5, SUB)


def scale_bar(svg, x, y, s, metres=100):
    svg.add(f'<rect x="{x}" y="{y}" width="{s * metres / 2:.1f}" height="5" fill="#e9eef5"/>')
    svg.add(f'<rect x="{x + s * metres / 2:.1f}" y="{y}" width="{s * metres / 2:.1f}" height="5" fill="#5b6675"/>')
    svg.text(x, y + 20, "0", 10.5, "#dfe5ee", "middle")
    svg.text(x + s * metres / 2, y + 20, f"{metres // 2} m", 10.5, "#dfe5ee", "middle")
    svg.text(x + s * metres, y + 20, f"{metres} m", 10.5, "#dfe5ee", "middle")


# ------------------------------------------------------------------------------------------------------------ Falls Road

def falls_road():
    s = 1.55
    X0, Z0 = -300.0, -1625.0           # world corner at the panel's top-left
    PX, PY = 34, 110
    W, H = 345 * s, 540 * s

    def P(x, z):
        return (PX + (x - X0) * s, PY + (z - Z0) * s)

    def C(pts):
        return [(*P(x, z), h) for x, z, h in pts]

    svg = Svg(1180, int(PY + H + 90))
    svg.add(f'<rect x="{PX}" y="{PY}" width="{W:.1f}" height="{H:.1f}" fill="{PANEL}" stroke="{PANEL_LINE}"/>')
    svg.text(40, 34, "The Falls Road (outdoor, levels 11-12): PROPOSED", 22, TITLE, weight="bold")
    svg.text(40, 56, "From Frostgate Mill's yard (bottom) along the drag marks, past the Ice Mine and down beside", 12.5, SUB)
    svg.text(40, 72, "Weeping Falls to the Mirewold edge (top). 200 trash, 4 champion packs, 1 named unique, 1 cellar, The Lowering.", 12.5, SUB)
    svg.text(40, 94, "PROPOSED draft for Tim's sign-off of the shape (C1). Nothing is built. Hand-drawn, not from a layout script.", 11, NOTE)

    # Drops: the river gorge on the left (the millrace's river) and the falls' cascade, the bog beyond the edge.
    gorge = [(-300, -1180), (-140, -1180), (-134, -1215), (-130, -1250), (-140, -1290), (-138, -1330), (-128, -1370),
             (-130, -1410), (-150, -1440), (-152, -1470), (-140, -1500), (-140, -1540), (-150, -1570), (-176, -1600),
             (-300, -1600)]
    svg.poly([P(*q) for q in gorge], DROP, 0.9, DROP_LINE, 1)
    bog = [(-300, -1625), (45, -1625), (45, -1612), (-70, -1608), (-130, -1604), (-300, -1606)]
    svg.poly([P(*q) for q in bog], "#1b2a22", 0.95, "#3d5a45", 1)
    svg.text(*P(-290, -1616), "THE MIREWOLD (bog, fog, steam; C2)", 10.5, "#9cc5a6")
    # The cascade: stepped ice curtains down the escarpment.
    for k, z in enumerate((-1468, -1492, -1516, -1540, -1564, -1588)):
        a, b = P(-184 + k, z), P(-156 + k, z + 2)
        svg.add(f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="#e9f2ff" stroke-width="2.4" stroke-opacity="0.8"/>')
    svg.pline([P(-290, -1200), P(-200, -1250), P(-180, -1280), P(-176, -1340), P(-178, -1420), P(-170, -1460), P(-168, -1530), P(-166, -1604)], "#9fc3e6", 2.4, 0.7, "6,4")
    svg.text(*P(-290, -1236), "RIMEWATER GORGE", 11, "#cfe0f5", weight="bold")
    svg.text(*P(-290, -1222), "(the river, frozen, 20-30 m below)", 9.5, "#9fb4cc")

    # Rock ribs inside the descent's bends, and the Narrows' walls.
    for rib in ([(-92, -1478), (-84, -1494), (-92, -1506), (-100, -1492)],
                [(-116, -1518), (-110, -1536), (-104, -1544), (-108, -1528)],
                [(-126, -1388), (-122, -1412), (-118, -1426), (-122, -1400)],
                [(-96, -1392), (-92, -1416), (-88, -1412), (-91, -1392)]):
        svg.poly([P(*q) for q in rib], ROCK, 0.95, ROCK_LINE, 1)
    # The loop's island: stacked ice blocks and a rock bluff between the Gorge Rim and the Cutters' Track.
    island = [(-100, -1238), (-82, -1240), (-74, -1262), (-76, -1292), (-88, -1312), (-104, -1306), (-108, -1282),
              (-106, -1258)]

    main = [(-104, -1096, 4), (-106, -1112, 7), (-100, -1135, 8), (-88, -1160, 8), (-84, -1188, 8), (-92, -1212, 9),
            (-110, -1240, 8), (-120, -1270, 8), (-118, -1300, 8), (-104, -1324, 10), (-98, -1340, 14),
            (-102, -1362, 8), (-110, -1384, 7), (-108, -1404, 6.5), (-104, -1424, 7), (-108, -1448, 8),
            (-96, -1470, 7), (-78, -1488, 7), (-86, -1508, 7), (-108, -1520, 7), (-124, -1540, 7), (-118, -1562, 8),
            (-102, -1582, 10), (-98, -1600, 6), (-98, -1606, 5)]
    track = [(-90, -1214, 5), (-68, -1238, 5), (-58, -1268, 5.5), (-62, -1298, 5), (-84, -1326, 5)]
    mine = [(-86, -1342, 4.5), (-66, -1350, 4.5), (-54, -1352, 5)]
    haul = [(-104, -1430, 5), (-84, -1438, 5), (-66, -1442, 5), (-56, -1446, 9)]
    windlass = [(-110, -1446, 5.5), (-126, -1452, 6), (-140, -1458, 11)]
    under = [(-114, -1574, 5), (-130, -1580, 5), (-142, -1584, 6)]
    tally = [(-88, -1166, 4.5), (-68, -1172, 4.5), (-60, -1174, 5)]

    side_bands = []
    for p in (track, mine, haul, windlass, under, tally):
        side_bands += band(C(p), s)
    draw_ground(svg, side_bands, SIDE, 0.55, SIDE_LINE)
    draw_ground(svg, band(C(main), s), MAIN, 0.4, "#ffffff")
    svg.poly([P(*q) for q in island], ISLAND, 0.95, ISLAND_LINE, 1.2)
    svg.text(*P(-102, -1278), "ice blocks", 9, "#cfe3cf")
    svg.text(*P(-102, -1268), "and bluff", 9, "#cfe3cf")

    # The trodden main road and the side-path centre lines.
    svg.pline([P(x, z) for x, z, _ in main], TROD, 2.2)
    for p in (track, mine, haul, windlass, under, tally):
        svg.pline([P(x, z) for x, z, _ in p], SIDE_C, 1.4, 0.9, "4,3")
    # The drag marks: twin furrows alongside the trodden path, from the yard to the windlass and on down the falls.
    for off in (-3.0, 3.0):
        pts = [P(x + off, z) for x, z, _ in main[:16]]
        svg.pline(pts, "#9a6b52", 1.4, 0.85, "2,3")
    svg.pline([P(-110, -1446), P(-126, -1452), P(-140, -1458), P(-150, -1462)], "#9a6b52", 1.4, 0.85, "2,3")

    # Edges.
    icon(svg, "edge", *P(-104, -1096), "Mill Head gate (from Frostgate Mill's yard;", *P(-94, -1094))
    svg.text(*P(-94, -1084), "opens with quest 8, after Skarrow's Table)", 10, SUB)
    icon(svg, "closed", *P(-98, -1607), "Mirewold edge (closed until C2):", *P(-84, -1594))
    svg.text(*P(-84, -1585), "quest 8 ends here; the act card plays", 10, SUB)

    # Places.
    icon(svg, "champion", *P(-98, -1138), "Gate road: 14-16 m, champion pack", *P(-140, -1128), anchor="end")
    icon(svg, "lantern", *P(-92, -1206))
    svg.text(*P(-78, -1202), "Rimewater Fork", 11, "#ffd2b0", weight="bold")
    icon(svg, "pays", *P(-58, -1174))
    icon(svg, "lore", *P(-58, -1182), "Drovers' Post: the tally of the dead", *P(-50, -1180))
    svg.text(*P(-50, -1171), "hauled north (lore); a cache", 10, SUB)
    icon(svg, "cache", *P(-62, -1169))
    icon(svg, "champion", *P(-62, -1262), "Cutters' Track (loop, ~130 m):", *P(-50, -1270))
    svg.text(*P(-50, -1261), "ice-cutters' sheds and block stacks,", 10, SUB)
    svg.text(*P(-50, -1252), "champion pack, a cache", 10, SUB)
    icon(svg, "cache", *P(-60, -1290))
    svg.text(*P(-150, -1296), "Gorge Rim (main):", 11, "#ffd2b0", weight="bold", anchor="end")
    svg.text(*P(-150, -1287), "the drag marks along the lip", 10, SUB, anchor="end")
    icon(svg, "waypoint", *P(-104, -1342))
    icon(svg, "lantern", *P(-90, -1334))
    svg.text(*P(-150, -1346), "Cutters' Yard (~28 m clearing):", 11, "#ffd2b0", weight="bold", anchor="end")
    svg.text(*P(-150, -1337), "waypoint, lore, sledges of ice", 10, SUB, anchor="end")
    icon(svg, "lore", *P(-112, -1334))
    icon(svg, "dungeon", *P(-52, -1352), "ICE MINE door (2 floors, level 12)", *P(-46, -1356))
    svg.text(*P(-46, -1346), "an adit in the rock face, 30 m off the yard", 10, SUB)
    icon(svg, "champion", *P(-106, -1406), "The Narrows: 13 m between", *P(-150, -1410), anchor="end")
    svg.text(*P(-150, -1401), "ice-glazed rock, champion pack", 10, SUB, anchor="end")
    icon(svg, "lantern", *P(-104, -1440))
    icon(svg, "unique", *P(-56, -1446), "Haul Camp: sledges of the dead", *P(-46, -1452))
    svg.text(*P(-46, -1443), "waiting to be lowered; the named", 10, SUB)
    svg.text(*P(-46, -1434), "unique (Old Windlass, working name)", 10, SUB)
    icon(svg, "pays", *P(-56, -1458))
    icon(svg, "event", *P(-142, -1458))
    svg.text(*P(-146, -1478), "Windlass Head: THE LOWERING", 11, "#ffe39a", weight="bold", anchor="end")
    svg.text(*P(-146, -1469), "(break event) on the falls' lip", 10, SUB, anchor="end")
    icon(svg, "landmark", *P(-172, -1500))
    svg.text(*P(-290, -1530), "WEEPING FALLS", 12, TITLE, weight="bold")
    svg.text(*P(-290, -1521), "a stair of frozen cascades,", 9.5, "#cfe0f5")
    svg.text(*P(-290, -1512), "~40 m from lip to foot,", 9.5, "#cfe0f5")
    svg.text(*P(-290, -1503), "seen DOWN from the ledge", 9.5, "#cfe0f5")
    svg.text(*P(-60, -1508), "The Descent: two switchbacks", 11, "#ffd2b0", weight="bold")
    svg.text(*P(-60, -1499), "round rock ribs beside the falls", 10, SUB)
    svg.text(*P(-60, -1490), "(height: decision C1-4)", 10, SUB)
    icon(svg, "cellar", *P(-144, -1584), "Undercliff cellar (behind the", *P(-196, -1590), anchor="end")
    svg.text(*P(-196, -1581), "lowest ice curtain), champion", 10, SUB, anchor="end")
    icon(svg, "champion", *P(-128, -1580))
    icon(svg, "lantern", *P(-112, -1568))
    svg.text(*P(-88, -1574), "Falls Foot: peat under the snow,", 10, SUB)
    svg.text(*P(-88, -1565), "the drag marks go on into the fog", 10, SUB)

    # Right column: legend and notes.
    lx = PX + W + 62
    y = legend(svg, lx, 130)
    y += 14
    svg.text(lx, y, "Notes", 14, TITLE, weight="bold")
    y = svg.lines(lx, y + 20, [
        "Main road ~520 m; it turns up to 40 degrees, so",
        "the stick walks up, up-right and right (M4e rule 5).",
        "Side ground ~250 m: one loop, five spurs.",
        "",
        "Trash 200 (PROPOSED): main ~140, Cutters' Track",
        "~30, Haul Camp ~15 + the unique, Undercliff ~10,",
        "Drovers' Post ~5. Champions 4: two on the main",
        "road, two on side paths (M4e rule 7).",
        "",
        "Every dead end pays: the post's cache and lore,",
        "the mine, the unique, the event, the cellar.",
        "",
        "The gorge and the falls lie BELOW the road on the",
        "up-left side: the only way a fixed 55-degree",
        "camera sees far (M4e rule 2).",
        "",
        "Pack dots are not drawn; packs stand every",
        "15-20 m along whichever path you walk.",
    ], 11, "#dfe5ee")
    compass(svg, lx + 24, y + 30)
    scale_bar(svg, 40, PY + H + 30, s)
    svg.save("falls_road.svg")


# -------------------------------------------------------------------------------------------------------------- Ice Mine

MINE_SET = {
    "cutting": {"size": (26, 12), "shape": "rect", "pillars": [(-8, -3.5), (8, -3.5), (-8, 3.5), (8, 3.5)]},
    "hall": {"size": (24, 20), "shape": "rect", "pillars": [(-6, -5), (6, -5), (-6, 5), (6, 5)]},
    "store": {"size": (14, 14), "shape": "rect", "pillars": []},
    "shaft": {"size": (20, 20), "shape": "octagon", "pillars": [(-4, -4), (4, -4), (-4, 4), (4, 4)]},
    "seam": {"size": (26, 24), "shape": "cross", "arm": 11, "pillars": [(-4, -4), (4, 4)]},
}


def room_poly(kind, cx, cy):
    d = MINE_SET[kind]
    w, h = d["size"]
    if d["shape"] == "rect":
        return [(cx - w / 2, cy - h / 2), (cx + w / 2, cy - h / 2), (cx + w / 2, cy + h / 2), (cx - w / 2, cy + h / 2)]
    if d["shape"] == "octagon":
        r, c = w / 2, w / 2 * 0.41
        return [(cx - c, cy - r), (cx + c, cy - r), (cx + r, cy - c), (cx + r, cy + c), (cx + c, cy + r), (cx - c, cy + r),
                (cx - r, cy + c), (cx - r, cy - c)]
    a = d["arm"] / 2
    hw, hh = w / 2, h / 2
    return [(cx - a, cy - hh), (cx + a, cy - hh), (cx + a, cy - a), (cx + hw, cy - a), (cx + hw, cy + a), (cx + a, cy + a),
            (cx + a, cy + hh), (cx - a, cy + hh), (cx - a, cy + a), (cx - hw, cy + a), (cx - hw, cy - a), (cx - a, cy - a)]


def mine_floor(seed, count, end_kind=None):
    """An illustrative floor: a random tree of rooms on a 5 x 4 grid of 32 m cells, as barrow_layout.gd does."""
    rng = random.Random(seed)
    grid = (5, 4)
    start = (0, rng.randrange(grid[1]))
    cells = {start: {"parent": None, "depth": 0}}
    order = [start]
    while len(order) < count:
        frontier = []
        for c in order:
            for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (c[0] + d[0], c[1] + d[1])
                if 0 <= n[0] < grid[0] and 0 <= n[1] < grid[1] and n not in cells:
                    frontier.append((c, n))
        p, n = rng.choice(frontier)
        cells[n] = {"parent": p, "depth": cells[p]["depth"] + 1}
        order.append(n)
    end = max(order, key=lambda c: (cells[c]["depth"], c))
    kinds = ["cutting", "hall", "store", "shaft"]
    for c in order:
        cells[c]["kind"] = rng.choice(kinds)
    cells[start]["kind"] = "store"
    if end_kind:
        cells[end]["kind"] = end_kind
    return cells, order, start, end


def ice_mine():
    s = 3.1
    svg = Svg(1180, 980)
    svg.text(40, 34, "The Ice Mine (generated dungeon, 2 floors, level 12): PROPOSED", 22, TITLE, weight="bold")
    svg.text(40, 56, "Entered from the Falls Road's Cutters' Yard. An optional farming dungeon on the Barrows generator with its own", 12.5, SUB)
    svg.text(40, 72, "room set (the room set becomes a parameter in C1). 80 trash and 1 named unique a floor; floor 2 ends at the Red Seam.", 12.5, SUB)
    svg.text(40, 94, "ILLUSTRATIVE floors: the real ones come from the generator's seed at build time. Room sizes and pillars are the proposal.", 11, NOTE)

    for fi, (seed, count, end_kind, title, ox) in enumerate((
            (9101, 10, None, "Floor 1 (illustrative, 10 rooms)", 34),
            (9202, 12, "seam", "Floor 2 (illustrative, 12 rooms)", 560))):
        oy = 130
        pw, ph = 5 * 32 * s + 10, 4 * 32 * s + 10
        svg.add(f'<rect x="{ox}" y="{oy - 18}" width="{pw:.0f}" height="{ph + 18:.0f}" fill="{PANEL}" stroke="{PANEL_LINE}"/>')
        svg.text(ox + 8, oy - 4, title, 12, TITLE, weight="bold")
        cells, order, start, end = mine_floor(seed, count, end_kind)

        def at(c):
            return (ox + 5 + (c[0] + 0.5) * 32 * s, oy + 5 + (c[1] + 0.5) * 32 * s)

        svg.add('<g opacity="0.5">')
        for c in order:
            p = cells[c]["parent"]
            if p is None:
                continue
            (x0, y0), (x1, y1) = at(p), at(c)
            if x0 == x1:
                svg.add(f'<rect x="{x0 - 2.5 * s:.1f}" y="{min(y0, y1):.1f}" width="{5 * s:.1f}" height="{abs(y1 - y0):.1f}" fill="{MAIN}"/>')
            else:
                svg.add(f'<rect x="{min(x0, x1):.1f}" y="{y0 - 2.5 * s:.1f}" width="{abs(x1 - x0):.1f}" height="{5 * s:.1f}" fill="{MAIN}"/>')
        for c in order:
            k = cells[c]["kind"]
            cx, cy = at(c)
            svg.poly([(cx + x * s, cy + y * s) for x, y in room_poly(k, 0, 0)], MAIN)
        svg.add("</g>")
        # The sledge-runner ruts along each passage, and the room labels and pillars.
        for c in order:
            p = cells[c]["parent"]
            if p is not None:
                svg.pline([at(p), at(c)], "#9a6b52", 1.2, 0.8, "2,3")
        for c in order:
            k = cells[c]["kind"]
            cx, cy = at(c)
            fill = RED if k == "seam" else ("#6f8fb3" if k in ("hall", "shaft") else "#55657a")
            svg.poly([(cx + x * s, cy + y * s) for x, y in room_poly(k, 0, 0)], fill, 0.35 if k != "seam" else 0.45, "#e9f2ff", 1)
            for px, py in MINE_SET[k]["pillars"]:
                svg.add(f'<rect x="{cx + px * s - 2.2:.1f}" y="{cy + py * s - 2.2:.1f}" width="4.4" height="4.4" fill="#e9f2ff"/>')
            svg.text(cx, cy + 4, k, 9.5, "#f2f4f7", "middle")
        # Stairs, the unique, the waypoint, packs.
        sx, sy = at(start)
        ex, ey = at(end)
        icon(svg, "stair", sx - 14, sy - 14)
        svg.text(sx - 14, sy - 24, "up to the Falls Road" if fi == 0 else "up to floor 1", 9.5, "#dfe5ee", "middle")
        if fi == 0:
            icon(svg, "stair", ex + 14, ey + 14)
            svg.text(ex + 14, ey + 34, "down to floor 2", 9.5, "#dfe5ee", "middle")
            # The floor's unique stands in the biggest cutting hall halfway down the tree.
            mid = sorted(order, key=lambda c: (abs(cells[c]["depth"] - cells[end]["depth"] // 2), c))
            hall = next((c for c in mid if cells[c]["kind"] in ("hall", "cutting")), mid[0])
            hx, hy = at(hall)
            icon(svg, "unique", hx + 18, hy - 14)
            svg.text(hx + 18, hy - 26, "Splitmaul (working name)", 9.5, "#ffe39a", "middle")
        else:
            icon(svg, "waypoint", sx + 16, sy + 14)
            svg.text(sx + 16, sy + 32, "waypoint (farming starts here)", 9.5, "#dfe5ee", "middle")
            icon(svg, "seam", ex, ey - 12 * s * 0.9)
            icon(svg, "unique", ex + 22, ey + 10)
            svg.text(ex, ey + 12 * s + 14, "THE RED SEAM: Mother Seamfast", 9.5, "#ffb3a8", "middle")
            svg.text(ex, ey + 12 * s + 26, "(working name) and a chest", 9.5, "#ffb3a8", "middle")

    # The room set, drawn at the same scale, with sizes.
    y0 = 600
    svg.text(40, y0 - 14, "The room set (PROPOSED; the Barrows generator's PREFABS for this dungeon)", 14, TITLE, weight="bold")
    x = 60
    desc = {
        "cutting": ["26 x 12 m: a long cut gallery;", "block stacks along the walls"],
        "hall": ["24 x 20 m: a cutting hall;", "4 pillars of roof-ice left"],
        "store": ["14 x 14 m: the block store;", "the first room of each floor"],
        "shaft": ["20 x 20 m octagon: a hoist", "shaft's foot, 4 timber props"],
        "seam": ["26 x 24 m cross: floor 2's", "last room only; the red seam"],
    }
    for k in ("cutting", "hall", "store", "shaft", "seam"):
        w, h = MINE_SET[k]["size"]
        cx, cy = x + w * s / 2, y0 + 50 + 12 * s
        fill = RED if k == "seam" else "#6f8fb3"
        svg.poly([(cx + a * s, cy + b * s) for a, b in room_poly(k, 0, 0)], fill, 0.35, "#e9f2ff", 1)
        for px, py in MINE_SET[k]["pillars"]:
            svg.add(f'<rect x="{cx + px * s - 2.2:.1f}" y="{cy + py * s - 2.2:.1f}" width="4.4" height="4.4" fill="#e9f2ff"/>')
        svg.text(cx, y0 + 26, k, 12, TITLE, "middle", "bold")
        svg.lines(cx, cy + 12 * s + 26, desc[k], 10.5, SUB, anchor="middle")
        x += 220
    svg.text(40, y0 + 230, "Passages: 5 m wide (as the Barrows), sledge-runner ruts down the middle. Rooms 32 m apart on a 5 x 4 grid. A tree, so no loops: one walkable", 11, "#dfe5ee")
    svg.text(40, y0 + 246, "polygon, every room reachable, and the same seed always gives the same floor (test_ice_mine, 40+ seeds, like test_barrows).", 11, "#dfe5ee")
    svg.text(40, y0 + 266, "Pillars stay off the passage axes and 2.5 m from walls and each other (the collider spacing rule). Packs keep 12 m fight room in every big room.", 11, "#dfe5ee")
    svg.text(40, y0 + 290, "Light: pale white-blue ice and the cutters' cold lanterns; warm only at the stair; the one red accent is the seam (Art Director checks it).", 11, NOTE)
    legend_keys = ["stair"]
    icon(svg, "stair", 48, y0 + 318)
    svg.text(62, y0 + 322, "stair", 11, "#dfe5ee")
    icon(svg, "unique", 120, y0 + 318)
    svg.text(134, y0 + 322, "named unique", 11, "#dfe5ee")
    icon(svg, "waypoint", 240, y0 + 318)
    svg.text(254, y0 + 322, "waypoint", 11, "#dfe5ee")
    icon(svg, "seam", 330, y0 + 318)
    svg.text(344, y0 + 322, "the Red Seam (one red accent)", 11, "#dfe5ee")
    svg.pline([(530, y0 + 318), (556, y0 + 318)], "#9a6b52", 1.2, 0.8, "2,3")
    svg.text(564, y0 + 322, "sledge ruts (passages)", 11, "#dfe5ee")
    del legend_keys
    svg.save("ice_mine.svg")


# ------------------------------------------------------------------------------------------------------------- Act 1 route

def act1_route():
    svg = Svg(1000, 640)
    svg.text(40, 34, "Act 1 after C1: how the new places join (PROPOSED)", 22, TITLE, weight="bold")
    svg.text(40, 56, "Shipped places in grey, C1's in white. Levels are monster levels. Arrows are edges, doors and stairs.", 12.5, SUB)

    def box(x, y, w, name, sub, new=False, kind=""):
        fill = "#2a3444" if not new else "#3d4a5e"
        stroke = "#5b6675" if not new else "#ffffff"
        svg.add(f'<rect x="{x}" y="{y}" width="{w}" height="46" rx="6" fill="{fill}" stroke="{stroke}" stroke-width="{1.6 if new else 1}"/>')
        svg.text(x + w / 2, y + 19, name, 12.5, TITLE if new else "#c9d1dc", "middle", "bold")
        svg.text(x + w / 2, y + 36, sub, 10.5, NOTE if new else SUB, "middle")
        return (x, y, w)

    def arrow(a, b, label="", dashed=False, lx=0, ly=0):
        (x0, y0), (x1, y1) = a, b
        dash = ' stroke-dasharray="5,4"' if dashed else ""
        svg.add(f'<line x1="{x0}" y1="{y0}" x2="{x1}" y2="{y1}" stroke="#aab4c2" stroke-width="1.6"{dash}/>')
        ang = math.atan2(y1 - y0, x1 - x0)
        for da in (2.6, -2.6):
            svg.add(f'<line x1="{x1}" y1="{y1}" x2="{x1 - 9 * math.cos(ang + da / 3.0):.1f}" y2="{y1 - 9 * math.sin(ang + da / 3.0):.1f}" stroke="#aab4c2" stroke-width="1.6"/>')
        if label:
            svg.text((x0 + x1) / 2 + lx, (y0 + y1) / 2 + ly, label, 10, "#dfe5ee", "middle")

    box(40, 540, 170, "Saltwick Hold", "town")
    box(40, 430, 170, "Drift Road", "1-3")
    box(40, 320, 170, "Blackpine Wood", "4-7 (the Whiteout)")
    box(40, 210, 170, "Frostgate Mill", "7, the Sledge-Hound; town")
    box(290, 210, 170, "Thaw Barrows 1-3", "8 / 9 / 10")
    box(530, 210, 170, "The Gnawing Hall", "11, Skarrow")
    box(40, 100, 170, "The Falls Road", "11-12, NEW", True)
    box(290, 100, 170, "Ice Mine 1-2", "12 / 12, NEW (optional)", True)
    box(530, 100, 170, "Mirewold edge", "closed until C2", True)
    arrow((125, 540), (125, 476), "gate", lx=24)
    arrow((125, 430), (125, 366), "bridge", lx=28)
    arrow((125, 320), (125, 256), "pass", lx=24)
    arrow((210, 233), (290, 233), "Barrow Door", ly=-8)
    arrow((460, 233), (530, 233), "hall door", ly=-8)
    arrow((125, 210), (125, 146), "Mill Head gate", lx=48)
    arrow((210, 123), (290, 123), "mine door", ly=-8)
    svg.pline([(125, 100), (125, 80), (615, 80)], "#aab4c2", 1.6, 1.0, "5,4")
    arrow((615, 80), (615, 100), "", dashed=True)
    svg.text(370, 74, "the road on, down past Weeping Falls: quest 8 ends at the edge", 10, "#dfe5ee", "middle")

    x = 740
    y = svg.lines(x, 110, [
        "Quest order (Act 1):",
        "1 The Relief Sledge (Drift Road)",
        "2 The Quay Pot, 3 Tallow, Then Soot",
        "4 What the Ice Keeps (Blackpine)",
        "5 The Sledge Going North (the mill)",
        "6 The Kept Dead (the Barrows)",
        "7 Skarrow's Table (the Hall)",
        "8 The Drag Marks (the Falls Road):",
        "   NEW in C1; the gate opens here",
        "",
        "Waypoints: Saltwick, Drift Road,",
        "Blackpine, Frostgate, Barrows 1 and 3,",
        "the Gnawing Hall; C1 adds the",
        "Cutters' Yard (Falls Road) and",
        "Ice Mine floor 2.",
        "",
        "Leaving Act 1 (on today's XP curve):",
        "about level 12, or about 13 with",
        "the Ice Mine (C1_LAYOUTS.md §6).",
    ], 11, "#dfe5ee")
    svg.save("act1_route.svg")


if __name__ == "__main__":
    falls_road()
    ice_mine()
    act1_route()
    print("wrote", sorted(f for f in os.listdir(OUT) if f.endswith(".svg")))
