"""M4e: the owner's AI props cleaned into game props. Two tools make the sources (ai_props.json "tool"): Meshy
(image-to-3D on the owner's paid Meshy plan; owner decision 2026-12-01), a .glb of one or two million triangles with a PBR
material (base colour, normal and metal-rough textures), and TRELLIS (MIT licence, run locally on the owner's PC; the
2026-12-03 prop plan's batch 1, stone and rock), a .glb of 20k-100k triangles with one 1024 px base colour, read from
its own folder (one folder per prop, RIMEBLOOD_DOWNLOADS/trellis/batch1/<id>/trellis_local.glb, with the owner's
ChatGPT image beside it). TRELLIS can leave small loose fragments round a model: "drop_loose" removes every loose part
under that share of the triangles. This makes each a low-poly prop in the K1 kit's terms (tools/art/build_kit_k1.py):

  import (merging the vertices glTF splits at UV seams), apply every transform, scale to the prop's height in metres,
  turn its front to -Y (Blender; +Z in Godot, as the K1 pieces), pivot at the base centre on the ground, decimate to the
  triangle budget (plan section 5.3), recentre the UVs on the 0-1 tile, smooth by angle, and replace Meshy's material
  with K1's palette slots: each face takes the slot of its colour class in the source's base colour (bright: frost and
  snow; warm: wood, hide, rope; neutral: iron, stone, ash), mapped per prop in ai_props.json. No red in props: the
  classes have no red slot.

The glb's look is textured (owner's art review, 2026-12-01): every slot carries the source's base colour, downsized to
texture_px (at most 1024), graded cool and with red pulled down to the other channels, embedded in the glb as the image
"albedo" (Godot's importer extracts it beside the glb as <id>_albedo.png, as it does KayKit's). The slot names stay, so
the game can still swap any slot to its flat K1 colour.

Outputs: assets/art/props/ai/<id>.glb and assets/art/props/ai/manifest.json (each prop's source and final triangles,
size in metres in Godot axes, collider, slots, texture). Deterministic: the same sources give the same manifest.
Sources: RIMEBLOOD_DOWNLOADS/<source_dirs[tool]>/ (ai_props.json; the owner's originals, never modified).

    blender -b --factory-startup --python tools/art/build_ai_props.py -- <repo>/assets/art [id ...]
"""
import bpy, colorsys, hashlib, json, math, os, sys
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A

# K1's palette (linear; build_kit_k1.COL) and the slots the Meshy props add: iron and bone, cold like the rest.
COL = {
    "kit_wood": (0.105, 0.075, 0.058),
    "kit_wood_dark": (0.055, 0.04, 0.034),
    "kit_stone": (0.085, 0.092, 0.11),
    "kit_rock": (0.035, 0.04, 0.05),
    "kit_snow": (0.62, 0.67, 0.75),
    "kit_iron": (0.04, 0.043, 0.05),
    "kit_bone": (0.36, 0.37, 0.38),
}
SLOT_ORDER = list(COL)                 # a prop's slots, in this order (stable material indices)
CLASSES = ("bright", "warm", "neutral")
SNOW_WHITE = (0.9, 0.94, 1.0)          # what "snow_lift" moves a TRELLIS prop's snow caps towards (sRGB)
SAMPLE_PX = 128                        # the base colour is classified on a copy this small (no fine noise)


def material(name):
    metal = 0.35 if name == "kit_iron" else 0.0
    return A.material(name, COL[name], rough=0.85 if name != "kit_iron" else 0.6, metal=metal)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def base_colour_image(objs):
    """The image feeding the Principled BSDF's Base Color in the imported material (Meshy has one material)."""
    for o in objs:
        for slot in getattr(o, "material_slots", []):
            m = slot.material
            if m is None or not m.use_nodes:
                continue
            for n in m.node_tree.nodes:
                if n.type == "BSDF_PRINCIPLED":
                    links = n.inputs["Base Color"].links
                    if links and links[0].from_node.type == "TEX_IMAGE":
                        return links[0].from_node.image
    raise SystemExit("build_ai_props: no base colour texture in the source")


def pixels(img, size):
    """The image's pixels (as stored: sRGB values for a colour texture) resized to size x size, as an (h, w, 4) array."""
    c = img.copy()
    c.scale(size, size)
    arr = np.empty(size * size * 4, dtype=np.float32)
    c.pixels.foreach_get(arr)
    bpy.data.images.remove(c)
    return arr.reshape(size, size, 4)


def colour_class(rgb):
    r, g, b = (float(x) for x in rgb)
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    if lum > 0.5 and s < 0.25:
        return "bright"
    if 10.0 / 360.0 <= h <= 55.0 / 360.0 and s > 0.2 and v > 0.12:
        return "warm"
    return "neutral"


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def grade(arr, p=None):
    """The source's base colour, graded to the game's cold palette: red pulled down to the other channels (no red in
    props), saturation halved, a cool cast. TRELLIS's textures come out darker than the owner's images, so two per-prop
    lifts (ai_props.json): "snow_lift" moves the pale, grey texels (the snow caps) that far towards SNOW_WHITE, so the
    caps match the ground's snow under the night look (PR 57); "dark_floor" lifts texels darker than it towards the
    texture's own median stone colour (an unseen back TRELLIS left near-black)."""
    p = p or {}
    out = arr.copy()
    rgb = out[..., :3]
    gb = np.maximum(rgb[..., 1], rgb[..., 2])
    rgb[..., 0] = np.minimum(rgb[..., 0], gb + 0.06)
    lum = (0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2])[..., None]
    rgb[:] = lum + (rgb - lum) * 0.5
    rgb *= np.array([0.94, 0.98, 1.06], dtype=np.float32)
    np.clip(rgb, 0.0, 1.0, out=rgb)
    lum = 0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]
    floor = float(p.get("dark_floor", 0.0))
    if floor > 0.0:
        stone = np.median(rgb[lum >= floor], axis=0)
        k = (1.0 - lum / floor).clip(0.0, 1.0)[..., None] * (lum < floor)[..., None]
        rgb[:] = rgb + (stone[None, None, :] * 0.8 - rgb) * k
        lum = 0.3 * rgb[..., 0] + 0.59 * rgb[..., 1] + 0.11 * rgb[..., 2]
    lift = float(p.get("snow_lift", 0.0))
    if lift > 0.0:
        sat = rgb.max(axis=-1) - rgb.min(axis=-1)
        mask = (smoothstep(0.38, 0.62, lum) * (1.0 - smoothstep(0.12, 0.3, sat)))[..., None]
        rgb[:] = rgb + (np.array(SNOW_WHITE, dtype=np.float32) - rgb) * mask * lift
    np.clip(rgb, 0.0, 1.0, out=rgb)
    out[..., 3] = 1.0
    return out


def write_png(arr, path):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=False)
    img.pixels.foreach_set(arr.reshape(-1).astype(np.float32))
    img.filepath_raw = path
    img.file_format = "PNG"
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save()
    bpy.data.images.remove(img)


def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def bounds(ob):
    vs = [v.co for v in ob.data.vertices]
    lo = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
    hi = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
    return lo, hi


def single_mesh(objs):
    """Every imported mesh unparented (world transform kept), joined into one object with its transforms applied."""
    meshes = [o for o in objs if o.type == "MESH"]
    for o in meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    A.drop_objects([o for o in objs if o.type != "MESH"])
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return ob


def drop_loose(ob, share):
    """Removes every loose part (faces joined through shared vertices) holding under `share` of the triangles."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    seen = set()
    parts = []
    for f0 in bm.faces:
        if f0.index in seen:
            continue
        stack, part = [f0], []
        seen.add(f0.index)
        while stack:
            f = stack.pop()
            part.append(f)
            for v in f.verts:
                for g in v.link_faces:
                    if g.index not in seen:
                        seen.add(g.index)
                        stack.append(g)
        parts.append(part)
    total = sum(len(f.verts) - 2 for f in bm.faces)
    gone = [f for part in parts if sum(len(f.verts) - 2 for f in part) < share * total for f in part]
    if gone:
        bmesh.ops.delete(bm, geom=gone, context="FACES")
        bm.to_mesh(ob.data)
    bm.free()
    return len(parts), len(gone)


def trim_apron(ob, spec):
    """Removes a skirt TRELLIS fused round a prop's foot (a snow drift spread on the ground): faces whose centre lies
    below spec["below"] of the height and outside the footprint of the body above spec["core_above"] of the height
    (grown by spec["grow"] of its size). Returns the faces removed."""
    import bmesh
    lo, hi = bounds(ob)
    h = hi.z - lo.z
    core = [v.co for v in ob.data.vertices if v.co.z > lo.z + h * spec["core_above"]]
    cx0, cx1 = min(c.x for c in core), max(c.x for c in core)
    cy0, cy1 = min(c.y for c in core), max(c.y for c in core)
    gx, gy = (cx1 - cx0) * spec["grow"], (cy1 - cy0) * spec["grow"]
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    gone = []
    for f in bm.faces:
        c = f.calc_center_median()
        if c.z < lo.z + h * spec["below"] and not (cx0 - gx <= c.x <= cx1 + gx and cy0 - gy <= c.y <= cy1 + gy):
            gone.append(f)
    if gone:
        bmesh.ops.delete(bm, geom=gone, context="FACES")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bm.to_mesh(ob.data)
    bm.free()
    return len(gone)


def recentre_uvs(me):
    """Shifts the UVs by whole tiles so their box's centre lies in the 0-1 tile (the texture maps the same)."""
    uv = me.uv_layers.active
    if uv is None:
        return
    n = len(uv.data)
    co = np.empty(n * 2, dtype=np.float32)
    uv.data.foreach_get("uv", co)
    co = co.reshape(n, 2)
    centre = (co.min(axis=0) + co.max(axis=0)) * 0.5
    shift = np.floor(centre)
    if shift.any():
        co -= shift
        uv.data.foreach_set("uv", co.reshape(-1))


def assign_slots(ob, px, mapping):
    """Each face takes the slot of its colour class, sampled at its UV centre on the small copy of the base colour."""
    me = ob.data
    uv = me.uv_layers.active.data
    size = px.shape[0]
    slots = []
    for cls in CLASSES:
        s = mapping.get(cls) or mapping["neutral"]
        if s not in slots:
            slots.append(s)
    slots.sort(key=SLOT_ORDER.index)
    me.materials.clear()
    for s in slots:
        me.materials.append(material(s))
    idx = []
    for p in me.polygons:
        u = sum(uv[i].uv.x for i in p.loop_indices) / p.loop_total
        v = sum(uv[i].uv.y for i in p.loop_indices) / p.loop_total
        x = min(size - 1, max(0, int((u % 1.0) * size)))
        y = min(size - 1, max(0, int((v % 1.0) * size)))
        s = mapping.get(colour_class(px[y, x, :3])) or mapping["neutral"]
        idx.append(slots.index(s))
    # Two passes of a majority vote over each face's edge neighbours: a lone face of another slot (a fleck of frost
    # in the ash) takes its neighbours' slot, so the slots read as areas at the game camera.
    nbrs = [[] for _ in me.polygons]
    by_edge = {}
    for p in me.polygons:
        for ek in p.edge_keys:
            by_edge.setdefault(ek, []).append(p.index)
    for faces in by_edge.values():
        for a in faces:
            for b in faces:
                if a != b:
                    nbrs[a].append(b)
    for _ in range(2):
        new = list(idx)
        for f, ns in enumerate(nbrs):
            if not ns:
                continue
            votes = {}
            for n in ns:
                votes[idx[n]] = votes.get(idx[n], 0) + 1
            best = max(sorted(votes), key=lambda k: votes[k])
            if best != idx[f] and votes[best] * 2 > len(ns):
                new[f] = best
        idx = new
    counts = {s: 0 for s in slots}
    for p, i in zip(me.polygons, idx):
        p.material_index = i
        counts[slots[i]] += 1
    return slots, counts


def collider(spec, lo, hi):
    """The collider the game would give the prop, in Godot axes (+Y up; Blender's -Y is Godot's +Z)."""
    sx, sy, h = hi.x - lo.x, hi.y - lo.y, hi.z - lo.z
    k = spec.get("shrink", 1.0)
    if spec["shape"] == "cylinder":
        return {"shape": "cylinder", "radius": round(max(sx, sy) * 0.5 * k, 3), "height": round(h, 3),
                "centre": [0.0, round(h * 0.5, 3), 0.0]}
    return {"shape": "box", "size": [round(sx * k, 3), round(h, 3), round(sy * k, 3)], "centre": [0.0, round(h * 0.5, 3), 0.0]}


def source_path(p, src_dir):
    src = os.path.join(src_dir, p["source"])
    if not os.path.exists(src):
        raise SystemExit("pipeline: missing source %s (the owner's %s original; see tools/art/README.md)" % (
            src, p.get("tool", "meshy")))
    digest = sha256(src)
    if digest != p["sha256"]:
        raise SystemExit("pipeline: %s is not the logged original (sha256 %s)" % (src, digest))
    return src, digest


def atlas_tile(i, a):
    """Member i's tile (column, row) in an atlas of a["cols"] columns."""
    return i % a["cols"], i // a["cols"]


def build_atlas(name, a, members, src_dirs):
    """One texture shared by an atlas's members (props placed in the hundreds and merged per cell: one material per slot
    for all of them, so a merged cell draws one surface per slot, not one per model): each member's graded base colour
    at tile_px in its tile, in member order along the rows from the top; empty tiles are mid grey."""
    t = a["tile_px"]
    out = np.full((a["rows"] * t, a["cols"] * t, 4), 0.5, dtype=np.float32)
    for i, p in enumerate(members):
        A.reset()
        src, _ = source_path(p, src_dirs[p.get("tool", "meshy")])
        bpy.ops.import_scene.gltf(filepath=src, merge_vertices=True)
        tile = grade(pixels(base_colour_image(list(bpy.data.objects)), t), p)
        c, r = atlas_tile(i, a)
        y0 = (a["rows"] - 1 - r) * t          # Blender's pixel rows run from the bottom
        out[y0:y0 + t, c * t:(c + 1) * t] = tile
    print("build_ai_props: atlas %s: %s" % (name, ", ".join(p["id"] for p in members)))
    return out


def to_tile(me, c, r, a):
    """Moves the UVs (on the 0-1 tile) into tile (c, r) of the atlas, half a texel in from its edges."""
    uv = me.uv_layers.active
    n = len(uv.data)
    co = np.empty(n * 2, dtype=np.float32)
    uv.data.foreach_get("uv", co)
    co = co.reshape(n, 2)
    pad = 0.5 / a["tile_px"]
    co = np.clip(co, pad, 1.0 - pad)
    co[:, 0] = (co[:, 0] + c) / a["cols"]
    co[:, 1] = (co[:, 1] + (a["rows"] - 1 - r)) / a["rows"]
    uv.data.foreach_set("uv", co.reshape(-1))


def build_one(p, src_dir, out_dir, atlas=None):
    """atlas: (name, config, tile (c, r), the atlas's pixels) when the prop shares an atlas, else None."""
    A.reset()
    src, digest = source_path(p, src_dir)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=src, merge_vertices=True)
    objs = [o for o in bpy.data.objects if o not in before]
    img = base_colour_image(objs)
    small = pixels(img, SAMPLE_PX)
    tex_px = min(1024, int(p.get("texture_px", 512)))
    albedo = grade(pixels(img, tex_px), p) if atlas is None else atlas[3]
    ob = single_mesh(objs)
    ob.name = "AIProp_" + p["id"]
    ob.data.name = ob.name
    source_tris = tri_count(ob)
    if p.get("drop_loose"):
        n_parts, n_gone = drop_loose(ob, float(p["drop_loose"]))
        print("build_ai_props: %s: %d loose parts, %d faces dropped" % (p["id"], n_parts, n_gone))
    if p.get("trim_apron"):
        print("build_ai_props: %s: apron trimmed, %d faces" % (p["id"], trim_apron(ob, p["trim_apron"])))
    # Height, facing, pivot.
    lo, hi = bounds(ob)
    k = p["height_m"] / (hi.z - lo.z)
    ob.data.transform(Matrix.Rotation(math.radians(p.get("yaw_deg", 0)), 4, "Z") @ Matrix.Scale(k, 4))
    lo, hi = bounds(ob)
    ob.data.transform(Matrix.Translation((-(lo.x + hi.x) * 0.5, -(lo.y + hi.y) * 0.5, -lo.z)))
    # Decimate to the budget.
    mod = ob.modifiers.new("Decimate", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = min(1.0, p["tris"] / float(max(1, source_tris)))
    mod.use_collapse_triangulate = True
    A.apply_modifier(ob, "Decimate")
    me = ob.data
    recentre_uvs(me)
    for poly in me.polygons:
        poly.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(40.0))
    slots, counts = assign_slots(ob, small, p["slots"])
    if atlas is not None:
        to_tile(me, atlas[2][0], atlas[2][1], atlas[1])
    # The images of the source go; the graded base colour goes on every palette slot and is embedded in the glb.
    for im in list(bpy.data.images):
        bpy.data.images.remove(im)
    tmp = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "rimeblood-agents", "scratch",
                       "ai_props_" + p["id"], "albedo.png")       # the exporter names the image after the file
    write_png(albedo, tmp)
    tex = bpy.data.images.load(tmp)
    tex.name = "albedo"
    tex.pack()
    os.remove(tmp)
    os.rmdir(os.path.dirname(tmp))
    for m in me.materials:
        nodes = m.node_tree.nodes
        node = nodes.new("ShaderNodeTexImage")
        node.image = tex
        m.node_tree.links.new(node.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    lo, hi = bounds(ob)
    glb = os.path.join(out_dir, p["id"] + ".glb")
    A.export_glb(glb, [ob], animations=False)
    png = os.path.join(out_dir, p["id"] + "_albedo.png")
    tris = tri_count(ob)
    print("build_ai_props: %s: %d -> %d triangles, %.2f x %.2f x %.2f m, slots %s -> %s" % (
        p["id"], source_tris, tris, hi.x - lo.x, hi.z - lo.z, hi.y - lo.y,
        ", ".join("%s %d" % (s, counts[s]) for s in slots), glb))
    return {
        "source": p["source"], "source_sha256": digest, "source_tris": source_tris, "kind": p["kind"],
        "tool": p.get("tool", "meshy"),
        "tris": tris, "budget": int(p.get("budget", 15000 if p["kind"] == "landmark" else 5000)),
        "size_m": [round(hi.x - lo.x, 3), round(hi.z - lo.z, 3), round(hi.y - lo.y, 3)],
        "collider": collider(p["collider"], lo, hi), "slots": [s for s in slots if counts[s]],
        "texture": dict({"file": os.path.basename(png), "px": tex_px, "embedded": True}, **({} if atlas is None else {
            "atlas": atlas[0], "tile": list(atlas[2]), "atlas_px": [atlas[1]["cols"] * tex_px, atlas[1]["rows"] * tex_px]})),
    }


def build(art_dir, only=None):
    cfg = A.load_json("ai_props.json")
    out_dir = os.path.join(art_dir, cfg["out_dir"])
    os.makedirs(out_dir, exist_ok=True)
    man_path = os.path.join(out_dir, "manifest.json")
    man = {}
    if only and os.path.exists(man_path):
        with open(man_path) as f:
            man = json.load(f)
    out = []
    src_dirs = {k: os.path.join(A.DOWNLOADS, v) for k, v in cfg["source_dirs"].items()}
    atlases = {}
    for p in cfg["props"]:
        if only and p["id"] not in only:
            continue
        at = None
        if p.get("atlas"):
            name = p["atlas"]
            a = cfg["atlases"][name]
            members = [q for q in cfg["props"] if q.get("atlas") == name]
            if name not in atlases:
                atlases[name] = build_atlas(name, a, members, src_dirs)
            if int(p.get("texture_px", 0)) != a["tile_px"]:
                raise SystemExit("pipeline: %s: texture_px must be its atlas's tile_px (%d)" % (p["id"], a["tile_px"]))
            at = (name, a, atlas_tile(members.index(p), a), atlases[name])
        man[p["id"]] = build_one(p, src_dirs[p.get("tool", "meshy")], out_dir, at)
        out.append(os.path.join(out_dir, p["id"] + ".glb"))
    with open(man_path, "w") as f:
        json.dump(man, f, indent=1, sort_keys=True)
        f.write("\n")
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    art = os.path.abspath(argv[0]) if argv else os.path.join(A.REPO, "assets", "art")
    for o in build(art, set(argv[1:]) or None):
        print("build_ai_props: ->", o)
