"""Small numpy helpers for tools/art/process_ui_textures.py (image I/O and resampling through ImageMagick `magick`;
PIL is not installed). Deterministic: no randomness, PNGs written without time chunks."""
import subprocess

import numpy as np


def size_of(path):
    out = subprocess.run(["magick", "identify", "-format", "%w %h", path + "[0]"], check=True, capture_output=True, text=True).stdout
    w, h = out.split()
    return int(w), int(h)


def load(path):
    """RGBA float32 in 0..1, shape (h, w, 4)."""
    w, h = size_of(path)
    raw = subprocess.run(["magick", path + "[0]", "-colorspace", "sRGB", "-alpha", "on", "-endian", "MSB", "-depth", "16", "RGBA:-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=">u2").reshape(h, w, 4).astype(np.float32) / 65535.0


def _raw(arr):
    a = np.clip(arr, 0.0, 1.0)
    if a.shape[2] == 3:
        a = np.concatenate([a, np.ones(a.shape[:2] + (1,), np.float32)], axis=2)
    return (a * 65535.0 + 0.5).astype(">u2").tobytes(), a.shape[1], a.shape[0]


def save(arr, path):
    raw, w, h = _raw(arr)
    subprocess.run(["magick", "-size", f"{w}x{h}", "-endian", "MSB", "-depth", "16", "RGBA:-", "-depth", "8", "-strip",
                    "-define", "png:exclude-chunks=date,time", "-define", "png:color-type=6", path],
                   input=raw, check=True)


def resize(arr, w, h, filt="Lanczos"):
    """Resample to exactly w x h (alpha-weighted by ImageMagick)."""
    raw, sw, sh = _raw(arr)
    out = subprocess.run(["magick", "-size", f"{sw}x{sh}", "-endian", "MSB", "-depth", "16", "RGBA:-", "-filter", filt,
                          "-resize", f"{w}x{h}!", "-endian", "MSB", "-depth", "16", "RGBA:-"], input=raw, check=True, capture_output=True).stdout
    res = np.frombuffer(out, dtype=">u2").reshape(h, w, 4).astype(np.float32) / 65535.0
    if arr.shape[2] == 3:
        res = res[:, :, :3]
    return res


def blur(arr, sigma):
    raw, w, h = _raw(arr)
    out = subprocess.run(["magick", "-size", f"{w}x{h}", "-endian", "MSB", "-depth", "16", "RGBA:-", "-blur", f"0x{sigma}",
                          "-endian", "MSB", "-depth", "16", "RGBA:-"], input=raw, check=True, capture_output=True).stdout
    res = np.frombuffer(out, dtype=">u2").reshape(h, w, 4).astype(np.float32) / 65535.0
    return res[:, :, :arr.shape[2]]


def lum(rgb):
    return rgb[..., 0] * 0.2126 + rgb[..., 1] * 0.7152 + rgb[..., 2] * 0.0722


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def key_green(rgba, t0=0.04, t1=0.22):
    """Green-screen key with despill: alpha from how much green exceeds the larger of red and blue; green clamped to
    that larger channel so no green fringe survives on the kept edges."""
    r, g, b = rgba[..., 0], rgba[..., 1], rgba[..., 2]
    excess = g - np.maximum(r, b)
    alpha = 1.0 - smoothstep(t0, t1, excess)
    out = rgba.copy()
    out[..., 1] = np.minimum(g, np.maximum(r, b) * 1.0 + 0.0)
    out[..., 3] = alpha
    return out


def bbox(mask):
    ys, xs = np.nonzero(mask)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def components(mask):
    """Connected components (4-neighbour) of a boolean mask: a label image and the count. Plain BFS on runs."""
    h, w = mask.shape
    labels = np.zeros((h, w), np.int32)
    n = 0
    # union-find over row runs
    parent = [0]

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    prev_runs = []
    runs_all = []
    for y in range(h):
        row = mask[y]
        d = np.diff(np.concatenate([[0], row.astype(np.int8), [0]]))
        starts = np.nonzero(d == 1)[0]
        ends = np.nonzero(d == -1)[0]
        cur = []
        j = 0
        for s, e in zip(starts, ends):
            n += 1
            parent.append(n)
            lab = n
            while j < len(prev_runs) and prev_runs[j][1] <= s:
                j += 1
            k = j
            while k < len(prev_runs) and prev_runs[k][0] < e:
                ra, rb = find(prev_runs[k][2]), find(lab)
                if ra != rb:
                    parent[max(ra, rb)] = min(ra, rb)
                k += 1
            cur.append((s, e, lab))
            runs_all.append((y, s, e, lab))
        prev_runs = cur
    roots = {}
    for y, s, e, lab in runs_all:
        r = find(lab)
        if r not in roots:
            roots[r] = len(roots) + 1
        labels[y, s:e] = roots[r]
    return labels, len(roots)


def roll_blend(tile, frac=0.5):
    """Offset-and-blend (the cloth precedent): roll the tile half its size and blend it under the unrolled one with a
    mask that is 1 in the middle and 0 at the edges, so the result's edges are the rolled copy's (which wrap)."""
    h, w = tile.shape[:2]
    rolled = np.roll(np.roll(tile, h // 2, axis=0), w // 2, axis=1)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    dx = np.abs((xx + 0.5) / w - 0.5) * 2.0
    dy = np.abs((yy + 0.5) / h - 0.5) * 2.0
    m = (1.0 - smoothstep(1.0 - frac, 1.0, np.maximum(dx, dy)))[..., None]
    return tile * m + rolled * (1.0 - m)


def roll_blend_x(strip, frac=0.5):
    """Offset-and-blend along x only (strips that tile horizontally)."""
    h, w = strip.shape[:2]
    rolled = np.roll(strip, w // 2, axis=1)
    xx = np.arange(w, dtype=np.float32)
    dx = np.abs((xx + 0.5) / w - 0.5) * 2.0
    m = (1.0 - smoothstep(1.0 - frac, 1.0, dx))[None, :, None]
    return strip * m + rolled * (1.0 - m)
