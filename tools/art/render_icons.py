"""Item icons in the style of ART_DIRECTION sheet 07 (isolated objects, no frame, warm browns, bone, rust and iron,
lit from the upper left, a 2 px soft shadow, transparent background), rendered from the pipeline's own models
at the inventory's size (48 px a cell: `cells` in gear.json). Cycles on the CPU in background mode.
Output: assets/art/icons/<base>.png."""
import bpy, math, os, sys
import numpy as np
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A
import build_gear as G

CELL = 48
SS = 4          # rendered at 4x, then downsampled (cleaner edges at 48 px a cell)


def frame_object(ob, cells, cam):
    """Lays the item diagonally across its cells (tall items stand upright), and fits the camera to it."""
    bpy.context.view_layer.update()
    pts = [ob.matrix_world @ Vector(c) for c in ob.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    ctr = (lo + hi) * 0.5
    ob.location -= ctr
    bpy.context.view_layer.update()
    w, h = cells
    cam.data.type = "ORTHO"
    ext_x, ext_z = (hi.x - lo.x), (hi.z - lo.z)
    aspect = w / h
    scale = max(ext_x, ext_z * aspect) * 1.18
    cam.data.ortho_scale = scale if aspect >= 1 else max(ext_z, ext_x / aspect) * 1.18
    cam.location = (0, -5, 0)
    cam.rotation_euler = (math.radians(90), 0, 0)


def soft_shadow(path):
    """Adds sheet 07's 2 px soft shadow (down-right of the object), keeping the background transparent."""
    img = bpy.data.images.load(path)
    w, h = img.size
    px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
    a = px[:, :, 3]
    sh = np.zeros_like(a)
    sh[:-2, 2:] = a[2:, :-2]          # 2 px right and down (rows run bottom-up)
    k = np.array([1, 2, 1], dtype=np.float32) / 4
    for _ in range(2):
        sh = np.apply_along_axis(lambda r: np.convolve(r, k, mode="same"), 0, sh)
        sh = np.apply_along_axis(lambda r: np.convolve(r, k, mode="same"), 1, sh)
    sh *= 0.55
    out = px.copy()
    out_a = a + sh * (1 - a)
    for c in range(3):
        out[:, :, c] = np.where(out_a > 1e-6, px[:, :, c] * a / np.maximum(out_a, 1e-6), 0.0)
    out[:, :, 3] = out_a
    img.pixels[:] = out.reshape(-1)
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()


def render_icon(base, it, out_dir, marks):
    A.reset()
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = 32
    s.cycles.use_denoising = True
    s.render.film_transparent = True
    s.view_settings.view_transform = "AgX"
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    w, h = it["cells"]
    s.render.resolution_x, s.render.resolution_y = w * CELL * SS, h * CELL * SS
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.02, 0.02, 0.02, 1)
    s.world = world
    ob = G.make(it["model"], marks)
    # pose: hand items stand diagonally (point to the upper right), armour faces the viewer
    if it["model"] in ("lancet", "knife", "hatchet"):
        ob.rotation_euler = (math.radians(-12), math.radians(24 if h > 2 else 30), 0)
    elif it["model"] == "wool_hood":
        ob.rotation_euler = (0, 0, math.radians(-25))
    elif it["model"] == "belt":
        ob.rotation_euler = (math.radians(20), 0, 0)
    elif it["model"] == "boot":
        ob.rotation_euler = (0, 0, math.radians(60))
    cd = bpy.data.cameras.new("cam")
    cam = bpy.data.objects.new("cam", cd)
    s.collection.objects.link(cam)
    s.camera = cam
    frame_object(ob, it["cells"], cam)
    for name, loc, e, col in (("key", (-3, -4, 4), 1400, (1.0, 0.88, 0.75)), ("rim", (3, 3, 3), 500, (1.0, 0.9, 0.8)), ("fill", (3, -3, -1), 150, (0.8, 0.75, 0.7))):
        ld = bpy.data.lights.new(name, "AREA")
        ld.energy, ld.color, ld.size = e, col, 3.0
        lo = bpy.data.objects.new(name, ld)
        lo.location = loc
        lo.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        s.collection.objects.link(lo)
    big = os.path.join(out_dir, "_" + base + "_big.png")
    s.render.filepath = big
    bpy.ops.render.render(write_still=True)
    img = bpy.data.images.load(big)
    img.scale(w * CELL, h * CELL)
    out = os.path.join(out_dir, base + ".png")
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    os.remove(big)
    soft_shadow(out)
    return out


def build(out_root):
    import json
    with open(os.path.join(out_root, "hero", "landmarks.json")) as f:
        marks = json.load(f)
    out_dir = os.path.join(out_root, "icons")
    os.makedirs(out_dir, exist_ok=True)
    return [render_icon(b, it, out_dir, marks) for b, it in G.CFG["icons"].items()]


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_root = argv[0] if argv else os.path.join(A.REPO, "assets", "art")
    for o in build(out_root):
        print("wrote", o)
