#!/usr/bin/env python3
"""Cuts the owner's ChatGPT cursor sheet (direction A, "Lancet and coal"; brief: the project files' prompts/cursor-designs.md)
into the four cursor PNGs the game loads (scripts/ui/game_cursor.gd ART): pointer, use, attack, hold.

The sheet is a 2 x 2 grid on flat magenta: pointer top-left, use top-right, attack bottom-left, hold bottom-right.
Each cell is un-mixed from the magenta (alpha and grey solved exactly, so no pink fringe), cropped, put on a square
canvas (the blade's tip at the top-left corner; the attack cross centred on its coal), and the coal socket filled with a
small ember gradient (the game keeps saturated pixels and tints only the greys). Needs Pillow; no Blender.
  python3 tools/art/cut_cursors.py <sheet.png> assets/ui
"""
import sys
from collections import deque
from PIL import Image

OUT = 256
NAMES = ["cursor_pointer", "cursor_use", "cursor_attack", "cursor_hold"]


def unmix(cell):
    """RGBA from a cell on magenta: a = 1 - (r - g) / 255, grey = g / a (the art is greys and black only)."""
    w, h = cell.size
    src = cell.load()
    out = Image.new("RGBA", (w, h))
    dst = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = src[x, y][:3]
            a = 1.0 - max(0, min(255, ((r + b) / 2) - g)) / 255.0
            if a < 0.04:
                dst[x, y] = (0, 0, 0, 0)
                continue
            v = int(max(0, min(255, g / a)))
            dst[x, y] = (v, v, v, int(a * 255))
    return out


def components(img, test):
    w, h = img.size
    px = img.load()
    seen = set()
    comps = []
    for y in range(h):
        for x in range(w):
            if (x, y) in seen or not test(px[x, y]):
                continue
            q = deque([(x, y)])
            seen.add((x, y))
            pts = []
            while q:
                cx, cy = q.popleft()
                pts.append((cx, cy))
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and test(px[nx, ny]):
                        seen.add((nx, ny))
                        q.append((nx, ny))
            comps.append(pts)
    return comps


def socket(img):
    """The coal socket: the roundest solid dark blob that is not the outline. Returns (cx, cy, radius) or None."""
    dark = lambda p: p[3] > 230 and p[0] < 70
    best = None
    for pts in components(img, dark):
        if len(pts) < 60:
            continue
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        bw, bh = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
        fill = len(pts) / float(bw * bh)            # a disc fills about 0.785 of its box
        if abs(bw - bh) > 0.25 * max(bw, bh) or not 0.65 < fill < 0.9:
            continue
        if best is None or len(pts) > best[3]:
            best = ((min(xs) + max(xs)) / 2.0, (min(ys) + max(ys)) / 2.0, (bw + bh) / 4.0, len(pts))
    return best[:3] if best else None


def light_coal(img, s):
    cx, cy, r = s
    px = img.load()
    inner = r * 0.78                               # a dark rim stays round the coal
    hot, cool = (255, 222, 150), (214, 96, 28)
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            d = ((x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2) ** 0.5
            if d > inner:
                continue
            t = min(1.0, (d / inner) ** 1.4)
            c = tuple(int(hot[i] + (cool[i] - hot[i]) * t) for i in range(3))
            px[x, y] = c + (255,)


def square(img, centre=None, pad=4):
    box = img.getbbox()
    if centre is None:                             # the tip (top-left of the shape) goes to the canvas corner
        crop = img.crop(box)
        side = max(crop.size) + pad
        canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        canvas.paste(crop, (pad // 2, pad // 2))
        return canvas
    cx, cy = centre
    half = max(cx - box[0], box[2] - cx, cy - box[1], box[3] - cy) + pad
    return img.crop((int(cx - half), int(cy - half), int(cx + half), int(cy + half)))


def main(sheet_path, out_dir):
    sheet = Image.open(sheet_path).convert("RGB")
    w, h = sheet.size
    cells = [(0, 0), (1, 0), (0, 1), (1, 1)]
    for i, (gx, gy) in enumerate(cells):
        cell = sheet.crop((gx * w // 2, gy * h // 2, (gx + 1) * w // 2, (gy + 1) * h // 2))
        img = unmix(cell)
        s = socket(img)
        if s:
            light_coal(img, s)
        else:
            print("no socket found in", NAMES[i])
        img = square(img, (s[0], s[1]) if (i == 2 and s) else None)
        img = img.resize((OUT, OUT), Image.LANCZOS)
        path = "%s/%s.png" % (out_dir, NAMES[i])
        img.save(path)
        print("cut_cursors:", path, "socket" if s else "")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
