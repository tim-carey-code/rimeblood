#!/usr/bin/env python3
"""Turns the owner's Gemini UI images into the menu's texture slots (assets/ui/<slot>.png, see assets/ui/README.md and
scripts/ui/ui_skin.gd SLOTS). Deterministic (no randomness; same inputs, same PNGs). Needs numpy and ImageMagick 7
(`magick`); PIL is not used.

    python3 -I tools/art/process_ui_textures.py [src=<dir of the owner's originals>] [out=assets/ui] [only=a,b]

The originals stay outside the repo (default src: ~/.local/share/openclaw/rimeblood/ui-overhaul/texture-originals/;
their sha256 are in assets/AI_ASSETS.md). Every step is logged there per file.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import uitex_lib as L  # noqa: E402

PANEL_ALPHA = 0.92


def arg(name, default):
    for a in sys.argv[1:]:
        if a.startswith(name + "="):
            return a.split("=", 1)[1]
    return default


# --- Strips: lashing removal and periodic edge tiles --------------------------------------------------------------

def find_bright_runs(profile, thresh, pad, min_len=40):
    """Ranges (x0, x1) where `profile` stays above `thresh` for at least min_len, padded by `pad`."""
    above = profile > thresh
    runs, x = [], 0
    n = len(profile)
    while x < n:
        if above[x]:
            s = x
            while x < n and above[x]:
                x += 1
            if x - s >= min_len:
                runs.append((max(0, s - pad), min(n, x + pad)))
        else:
            x += 1
    return runs


def ssd(a, b):
    return float(((a - b) ** 2).mean())


def clone_over(strip, x0, x1, lo, feather=24):
    """Replace strip[:, x0:x1] with a copy from further back along the same strip (the stitching runs on), the shift
    picked so the copy's ends match the strip on both sides; feathered at both ends. `lo` = first usable column."""
    w = x1 - x0
    best, best_shift = None, None
    for shift in range(w + feather, w + 420):
        if x0 - feather - shift < lo:
            break
        c = ssd(strip[:, x0 - feather:x0], strip[:, x0 - feather - shift:x0 - shift]) + \
            ssd(strip[:, x1:x1 + feather], strip[:, x1 - shift:x1 + feather - shift])
        if best is None or c < best:
            best, best_shift = c, shift
    out = strip.copy()
    s = best_shift
    for x in range(x0 - feather, x1 + feather):
        if x < x0:
            t = (x - (x0 - feather)) / feather
        elif x >= x1:
            t = 1.0 - (x - x1 + 1) / feather
        else:
            t = 1.0
        t = t * t * (3 - 2 * t)
        out[:, x] = strip[:, x] * (1 - t) + strip[:, x - s] * t
    return out, s


def periodic_segment(strip, a, lmin, lmax, window=20, feather=28):
    """A piece of `strip` starting at column a, of the length in [lmin, lmax] whose end best matches its start, made to
    wrap: the first `feather` columns cross-fade from what follows the piece's end into the piece's own start."""
    best, best_len = None, None
    for ln in range(lmin, lmax + 1):
        c = ssd(strip[:, a:a + window], strip[:, a + ln:a + ln + window])
        if best is None or c < best:
            best, best_len = c, ln
    seg = strip[:, a:a + best_len].copy()
    for i in range(feather):
        t = i / feather
        t = t * t * (3 - 2 * t)
        seg[:, i] = strip[:, a + best_len + i] * (1 - t) + strip[:, a + i] * t
    return seg, best_len


# --- Sides of a framed source image ---------------------------------------------------------------------------------

def side_band(img, side, o, d):
    """The border band of one side, turned so the outer edge is row 0 and the band runs along x (clockwise order)."""
    h, w = img.shape[:2]
    if side == "top":
        return img[o:o + d, :].copy()
    if side == "bottom":
        return img[h - o - d:h - o, :][::-1].copy()
    if side == "left":
        return img[:, o:o + d].transpose(1, 0, 2).copy()
    if side == "right":
        return img[:, w - o - d:w - o][:, ::-1].transpose(1, 0, 2).copy()
    raise ValueError(side)


def place_band(out, band, side, m):
    """Put an output band (m rows, outer edge first, running along x) back on `side` of `out` between the corners."""
    h, w = out.shape[:2]
    if side == "top":
        out[0:m, m:w - m] = band
    elif side == "bottom":
        out[h - m:h, m:w - m] = band[::-1]
    elif side == "left":
        out[m:h - m, 0:m] = band.transpose(1, 0, 2)
    elif side == "right":
        out[m:h - m, w - m:w] = band.transpose(1, 0, 2)[:, ::-1]


def corner_piece(img, corner, o, d):
    h, w = img.shape[:2]
    ys = slice(o, o + d) if corner[0] == "t" else slice(h - o - d, h - o)
    xs = slice(o, o + d) if corner[1] == "l" else slice(w - o - d, w - o)
    return img[ys, xs].copy()


def framed_tile(src, size, m, o, d, *, stitch_rows, lash_thresh=None, centre_box=None, grade=None, edge_alpha=None,
                log=print):
    """Rebuild a framed source (a square with a border) as a 9-slice texture of `size` with margin `m` whose edges and
    centre tile: src border depth `d` (from offset `o`) becomes `m` px; each side's lashings (bright runs in the stitch
    rows) are cloned over; each side's edge is a periodic piece of that side starting right after the corner (so the
    corner-to-edge joint is continuous); the centre is offset-and-blended."""
    W, H = size
    s = m / d
    ew, eh = W - 2 * m, H - 2 * m
    out = np.zeros((H, W, 4), np.float32)
    for side, n_out in (("top", ew), ("bottom", ew), ("left", eh), ("right", eh)):
        band = side_band(src, side, o, d)
        lo = o + d + 4
        if lash_thresh is not None:
            prof = L.lum(band[stitch_rows[0]:stitch_rows[1], :, :3]).mean(0)
            prof = np.convolve(prof, np.ones(41) / 41, mode="same")
            for x0, x1 in find_bright_runs(prof[lo:-lo], lash_thresh, 30):
                band, shift = clone_over(band, x0 + lo, x1 + lo, lo)
                log(f"    {side}: lashing at {x0 + lo}..{x1 + lo} cloned over from {shift} px back")
        n_src = int(round(n_out / s))
        seg, ln = periodic_segment(band, o + d, n_src - 40, n_src + 40)
        log(f"    {side}: periodic piece {ln} src px -> {n_out} px")
        piece = L.resize(seg, n_out, m)
        place_band(out, piece, side, m)
    for c in ("tl", "tr", "bl", "br"):
        piece = L.resize(corner_piece(src, c, o, d), m, m)
        ys = slice(0, m) if c[0] == "t" else slice(H - m, H)
        xs = slice(0, m) if c[1] == "l" else slice(W - m, W)
        out[ys, xs] = piece
    if centre_box is not None:
        x0, y0, cw, ch = centre_box
        cen = src[y0:y0 + ch, x0:x0 + cw].copy()
        cen = L.roll_blend(cen)
        out[m:H - m, m:W - m] = L.resize(cen, ew, eh)
    if grade is not None:
        out[..., :3] = grade(out[..., :3])
    if edge_alpha is not None:
        out[..., 3] = edge_alpha(out)
    return out


# --- panel_hide ------------------------------------------------------------------------------------------------------

def cool_grade(rgb, gain=(0.6, 0.72, 0.8), keep_bright=(0.2, 0.38), keep_orange=False, warm_gain=0.82):
    """Cool, darker leather (the style sheet: "cool-leaning dark, not brown-black"): the leather's brown is pulled
    toward grey-blue and darkened; the bright sinew stitches (and, for the primary chip, the saturated orange rim and
    glow) keep their own colour, only dimmed a little."""
    lum = L.lum(rgb)[..., None]
    grey = lum * np.ones(3, np.float32)
    desat = rgb * 0.45 + grey * 0.55
    k = L.smoothstep(keep_bright[0], keep_bright[1], lum)
    if keep_orange:
        mx = rgb.max(axis=2, keepdims=True)
        mn = rgb.min(axis=2, keepdims=True)
        sat = (mx - mn) / np.maximum(mx, 1e-4)
        warm_hue = (rgb[..., 0:1] > rgb[..., 1:2]) & (rgb[..., 1:2] > rgb[..., 2:3])
        k = np.maximum(k, L.smoothstep(0.45, 0.7, sat) * L.smoothstep(0.12, 0.3, mx) * warm_hue)
    cool = desat * np.array(gain, np.float32)
    warm = rgb * warm_gain
    return cool * (1 - k) + warm * k


def panel_hide(src_dir, out_dir, log):
    src = L.load(os.path.join(src_dir, "ui_panel.png"))
    log("panel_hide: ui_panel.png", src.shape[1], "x", src.shape[0])
    # Border: leather from ~12 px in (the black outside is the background), the stitched band and its inner groove end
    # ~110 px in; o=12, d=116 -> margin 28 (scale ~0.24).
    o, d, m = 12, 116, 28

    def grade(rgb):
        c = cool_grade(rgb)
        return c

    def alpha(img):
        # the outer black (between the wavy leather edge and the crop) keyed out; the rest 92% opaque
        a = L.smoothstep(0.012, 0.05, L.lum(img[..., :3]))
        h, w = a.shape
        yy, xx = np.mgrid[0:h, 0:w]
        edge = np.minimum(np.minimum(xx, yy), np.minimum(w - 1 - xx, h - 1 - yy))
        a = np.where(edge < 4, a, 1.0)
        return a * PANEL_ALPHA

    # centre: an 800 px crop (-> 200 px) from the panel's middle, its large light and shade levelled first
    cen = src.copy()
    box = (624, 624, 800, 800)
    x0, y0, cw, ch = box
    crop = cen[y0:y0 + ch, x0:x0 + cw, :3]
    low = L.blur(crop, 60)
    flat = crop - low + crop.mean((0, 1))
    flat = crop.mean((0, 1)) + (flat - crop.mean((0, 1))) * 0.8
    cen[y0:y0 + ch, x0:x0 + cw, :3] = flat
    img = framed_tile(cen, (256, 256), m, o, d, stitch_rows=(36, 80), lash_thresh=0.235, centre_box=box,
                      grade=grade, edge_alpha=alpha, log=log)
    L.save(img, os.path.join(out_dir, "panel_hide.png"))
    return img


# --- The green-screen sheets -----------------------------------------------------------------------------------------

def keyed_pieces(path, n, log):
    """Keys the green out (with despill) and returns the keyed image and the bounding boxes of its `n` largest
    connected shapes (the sheet's letters and stray specks are smaller, so they drop out)."""
    k = L.key_green(L.load(path))
    lab, cnt = L.components(k[..., 3] > 0.5)
    sizes = np.bincount(lab.ravel())
    sizes[0] = 0
    order = np.argsort(-sizes)[:n]
    boxes = []
    for i in order:
        x0, y0, x1, y1 = L.bbox(lab == i)
        boxes.append((int(x0), int(y0), int(x1), int(y1)))
        log(f"    shape {len(boxes)}: {sizes[i]} px, box {x0},{y0} .. {x1},{y1}")
    # only the chosen shapes survive (letters, specks: alpha 0); a 3 px grown mask keeps their soft edges
    keep = np.isin(lab, order)
    grown = L.blur(np.repeat(keep[..., None].astype(np.float32), 3, axis=2), 2.0)[..., 0] > 0.02
    k[..., 3] *= grown
    return k, boxes


def by_position(boxes):
    """Sorts boxes into reading order (rows of the sheet, then left to right)."""
    return sorted(boxes, key=lambda b: (b[1] // 900, b[0]))


def despill(img):
    """After resampling: no channel overshoot may bring green back on keyed edges."""
    img[..., 1] = np.minimum(img[..., 1], np.maximum(img[..., 0], img[..., 2]))
    return img


def crop(img, box, pad=0):
    x0, y0, x1, y1 = box
    h, w = img.shape[:2]
    return img[max(0, y0 - pad):min(h, y1 + pad), max(0, x0 - pad):min(w, x1 + pad)].copy()


def nine_crop(src, d, size, m):
    """A stretched 9-slice texture from a framed source: its corners (d x d source px) become m x m; the edges and the
    centre are the source's middle pieces at the same scale (the game stretches them, so they need not tile)."""
    W, H = size
    s = m / d
    h, w = src.shape[:2]
    ew, eh = W - 2 * m, H - 2 * m
    # the middle pieces at the corners' scale, or all there is between the corners (then squeezed; they stretch anyway)
    sw, sh = min(int(round(ew / s)), w - 2 * d), min(int(round(eh / s)), h - 2 * d)
    cx0 = (w - sw) // 2
    cy0 = (h - sh) // 2
    xs = [(0, d, 0, m), (cx0, cx0 + sw, m, W - m), (w - d, w, W - m, W)]
    ys = [(0, d, 0, m), (cy0, cy0 + sh, m, H - m), (h - d, h, H - m, H)]
    out = np.zeros((H, W, 4), np.float32)
    for sy0, sy1, dy0, dy1 in ys:
        for sx0, sx1, dx0, dx1 in xs:
            out[dy0:dy1, dx0:dx1] = L.resize(src[sy0:sy1, sx0:sx1], dx1 - dx0, dy1 - dy0)
    return out


def graded(img, **kw):
    out = img.copy()
    out[..., :3] = cool_grade(img[..., :3], **kw)
    return out


def pieces(src_dir, out_dir, log):
    log("pieces: ui_pieces.png (A slot_frame, B panel_inset, C chip, D chip_primary)")
    k, boxes = keyed_pieces(os.path.join(src_dir, "ui_pieces.png"), 4, log)
    a, b, c, d = by_position(boxes)
    # A -> slot_frame (64, margin 12, stretched): the whole frame scaled down (its rim ~50 src px -> ~7 px), neutral
    # and cool; the rarity border is drawn over it in code.
    fa = crop(k, a)
    img = graded(L.resize(fa, 64, 64), gain=(0.62, 0.72, 0.8), warm_gain=0.75)
    img[..., 3] *= 0.97
    L.save(despill(img), os.path.join(out_dir, "slot_frame.png"))
    log(f"  slot_frame.png 64 x 64 from {fa.shape[1]} x {fa.shape[0]}")
    # B -> panel_inset (128, margin 14, tiled): border depth 66 src px (outer edge, stitches, groove) -> 14 px; edges
    # periodic, centre levelled and offset-and-blended; darker and cooler than the panels (a sunken box).
    fb = crop(k, b)
    box = (140, 140, fb.shape[1] - 280, fb.shape[0] - 280)
    x0, y0, cw, ch = box
    cr = fb[y0:y0 + ch, x0:x0 + cw, :3]
    mean = cr.mean((0, 1))
    fb[y0:y0 + ch, x0:x0 + cw, :3] = mean + (cr - L.blur(cr, 40)) * 0.8
    img = framed_tile(fb, (128, 128), 14, 0, 66, stitch_rows=(28, 44), centre_box=box,
                      grade=lambda rgb: cool_grade(rgb, gain=(0.36, 0.45, 0.52), warm_gain=0.6), log=log)
    img[..., 3] = np.minimum(img[..., 3], 0.95)
    L.save(despill(img), os.path.join(out_dir, "panel_inset.png"))
    log(f"  panel_inset.png 128 x 128, margin 14, from {fb.shape[1]} x {fb.shape[0]}")
    # C, D -> chip, chip_primary (96 x 48, margin 14, stretched): the ends are round (radius ~110 src px), so the
    # corners are 115 src px -> 14 px; the middle pieces between them are squeezed to fit.
    for name, box_, kw in (("chip", c, dict(gain=(0.55, 0.64, 0.72), warm_gain=0.78)),
                           ("chip_primary", d, dict(gain=(0.55, 0.64, 0.72), warm_gain=1.0, keep_orange=True))):
        f = crop(k, box_, pad=4)
        img = graded(nine_crop(f, 115, (96, 48), 14), **kw)
        img[..., 3] *= 0.97
        L.save(despill(img), os.path.join(out_dir, name + ".png"))
        log(f"  {name}.png 96 x 48, margin 14, from {f.shape[1]} x {f.shape[0]}")


def corners(src_dir, out_dir, log):
    log("corners: ui_corners.png (left corner_bone, right corner_bone_vein)")
    k, boxes = keyed_pieces(os.path.join(src_dir, "ui_corners.png"), 2, log)
    left, right = sorted(boxes, key=lambda b: b[0])
    # both cut to one shared box size (the right one is the same corner with veins), so they line up when swapped
    bw = max(left[2] - left[0], right[2] - right[0])
    bh = max(left[3] - left[1], right[3] - right[1])
    for name, bx in (("corner_bone", left), ("corner_bone_vein", right)):
        f = k[bx[1]:bx[1] + bh, bx[0]:bx[0] + bw].copy()
        # premultiply-safe: zero the colour where alpha is 0 so resampling never pulls background colour in
        f[..., :3] *= (f[..., 3:4] > 0)
        sc = 72 / max(bw, bh)
        nw, nh = int(round(bw * sc)), int(round(bh * sc))
        small = L.resize(f, nw, nh)
        out = np.zeros((72, 72, 4), np.float32)
        out[0:nh, 0:nw] = small
        L.save(despill(out), os.path.join(out_dir, name + ".png"))
        log(f"  {name}.png 72 x 72 (art {nw} x {nh}, top-left) from {bw} x {bh}")


def frost(src_dir, out_dir, log):
    src = L.load(os.path.join(src_dir, "ui_frost.png"))
    log("frost: ui_frost.png", src.shape[1], "x", src.shape[0])
    W, H, m = 1920, 1080, 240
    img = L.resize(src, W, H)
    lum = L.lum(img[..., :3])
    a = L.smoothstep(0.03, 0.6, lum) * 0.62     # softer than the raw image: the look target's frost is a teal haze
    # cold blue-teal: deep teal in the thin frost, pale rime where it is dense
    deep = np.array([0.16, 0.33, 0.41], np.float32)
    rime = np.array([0.56, 0.75, 0.83], np.float32)
    t = L.smoothstep(0.1, 0.75, lum)[..., None]
    rgb = deep * (1 - t) + rime * t
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    # the bottom edge is heavier than the top: scale the lower half's alpha so its margin band matches the top's
    top_mean = a[:m, m:W - m].mean()
    bot_mean = a[H - m:, m:W - m].mean()
    gain = min(1.0, top_mean / max(bot_mean, 1e-4))
    wy = L.smoothstep(H * 0.5, H - m * 0.5, yy)
    a = a * (1 - wy + wy * gain)
    log(f"    margin band mean alpha: top {top_mean:.3f}, bottom {bot_mean:.3f} -> bottom x {gain:.2f}")
    # fading out over the margin's inner two thirds, fully transparent from 95% of it inward (the 9-slice centre is not drawn; nothing may reach it)
    depth = np.minimum(np.minimum(xx, yy), np.minimum(W - 1 - xx, H - 1 - yy))
    a = a * (1 - L.smoothstep(m * 0.3, m * 0.95, depth))
    out = np.concatenate([rgb, a[..., None]], axis=2)
    L.save(out, os.path.join(out_dir, "frost_edge.png"))
    log(f"  frost_edge.png {W} x {H}, margin {m}")


def bar(src_dir, out_dir, log):
    src = L.load(os.path.join(src_dir, "ui_bar.png"))
    log("bar: ui_bar.png", src.shape[1], "x", src.shape[0])
    h = src.shape[0]
    d = 132                       # top band: leather, stitches (~60) and the dark groove (~126); bottom mirrored
    W, H, m = 256, 84, 20
    s = m / d
    mid_src = int(round((H - 2 * m) / s))
    c0 = h // 2 - mid_src // 2
    mid = src[c0:c0 + mid_src, :, :3].copy()
    mean = mid.mean((0, 1))
    mid = mean + (mid - L.blur(mid, 50)) * 0.85
    # vertically periodic centre: offset-and-blend along y
    mid = L.roll_blend_x(mid.transpose(1, 0, 2)).transpose(1, 0, 2)
    full = np.concatenate([src[:d, :, :3], mid, src[h - d:, :, :3]], axis=0)
    period = W - 2 * m           # 216: the tiled centre; the margins continue it so the bar has no side edges
    n_src = int(round(period / s))
    seg, ln = periodic_segment(full, 200, n_src - 60, n_src + 60, window=24, feather=40)
    log(f"    periodic piece {ln} src px -> {period} px")
    tile = L.resize(seg, period, H)
    tile = cool_grade(tile)
    cols = (np.arange(W) - m) % period
    out = np.concatenate([tile[:, cols], np.full((H, W, 1), PANEL_ALPHA, np.float32)], axis=2)
    L.save(out, os.path.join(out_dir, "bar_hide.png"))
    log(f"  bar_hide.png {W} x {H}, margin {m}")


STEPS = {"panel_hide": panel_hide, "pieces": pieces, "corners": corners, "frost": frost, "bar": bar}


def main():
    src_dir = arg("src", os.path.expanduser("~/.local/share/openclaw/rimeblood/ui-overhaul/texture-originals"))
    out_dir = arg("out", "assets/ui")
    only = [s for s in arg("only", "").split(",") if s]
    os.makedirs(out_dir, exist_ok=True)
    for name, fn in STEPS.items():
        if only and name not in only:
            continue
        fn(src_dir, out_dir, print)


if __name__ == "__main__":
    main()
