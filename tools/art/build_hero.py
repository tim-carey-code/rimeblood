"""The Leechwright: a Quaternius Universal Base Character (CC0) dressed by script as the masked Leechwright
(ART_DIRECTION: dark hood with a near-black inner hood material, sheet 13's beaked mechanical mask (the owner's Meshy
model) with the breathing-coal glowing on the beak, a ragged mantle, a long coat), with hand and head sockets, material slots the game tints
(coat, gloves, boots, belt), and clips retargeted from the Universal Animation Library by tools/art/bonemaps/.
Output: assets/art/hero/leechwright.glb."""
import bpy, bmesh, json, math, os, sys
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A

CFG = A.load_json("hero.json")
C = CFG["colors"]

HAND = ("hand_", "index_", "middle_", "pinky_", "ring_", "thumb_")
ARM = ("upperarm_", "lowerarm_", "clavicle_") + HAND


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def dominant_groups(ob):
    names = {g.index: g.name for g in ob.vertex_groups}
    dom = {}
    for v in ob.data.vertices:
        best, bw = "", -1.0
        for g in v.groups:
            if g.weight > bw:
                best, bw = names[g.group], g.weight
        dom[v.index] = best
    return dom


def measure(ob, dom, z, band=0.02, exclude=ARM):
    """The body's extent at height z (armature space; arms left out): (xmin, xmax, ymin, ymax)."""
    xs, ys = [], []
    for v in ob.data.vertices:
        if abs(v.co.z - z) < band and not dom[v.index].startswith(exclude):
            xs.append(v.co.x)
            ys.append(v.co.y)
    return min(xs), max(xs), min(ys), max(ys)


def split_body_slots(ob, dom, mats):
    """Material slots by region: gloves (hand and finger bones), boots (feet, and calves below 0.42 m), the head
    and neck (near-black: hidden by the hood and mask), the coat (the rest)."""
    me = ob.data
    me.materials.clear()
    for m in mats:
        me.materials.append(m)
    idx = {m.name: i for i, m in enumerate(mats)}
    for p in me.polygons:
        groups = [dom[v] for v in p.vertices]
        zc = sum(me.vertices[v].co.z for v in p.vertices) / len(p.vertices)
        g = max(set(groups), key=groups.count)
        if g.startswith(HAND):
            p.material_index = idx["gloves"]
        elif g.startswith(("foot_", "ball_")) or (g.startswith("calf_") and zc < 0.42):
            p.material_index = idx["boots"]
        elif g in ("Head", "neck_01"):
            p.material_index = idx["skin_dark"]
        else:
            p.material_index = idx["coat"]


def inflate(ob, amounts):
    """Pushes each slot's region out along its normals ({slot: metres}): the suit reads as a coat over a body, the
    feet as boots, the hands as gloves. A vertex shared by two slots takes the larger push."""
    me = ob.data
    push = {}
    for p in me.polygons:
        a = amounts.get(me.materials[p.material_index].name, 0.0)
        for i in p.vertices:
            push[i] = max(push.get(i, 0.0), a)
    normals = {i: me.vertices[i].normal.copy() for i in push}
    for i, a in push.items():
        me.vertices[i].co += normals[i] * a


# --- Parametric pieces (armature space, metres; the hero faces -Y, his left is +X) ------------------------------

def hood_bm(head_c, opening_z, peak_z, cowl_z, r_head, r_cowl):
    """A pointed hood: rings from the cowl on the shoulders up to a peak pulled back, with an oval face opening.
    Faces: 0 = outer. The solidify adds the inner shell as material 1 (hood_inner)."""
    bm = bmesh.new()
    seg, rings = 40, 26
    grid = []
    for j in range(rings + 1):
        t = j / rings
        z = cowl_z + (peak_z - cowl_z) * t
        # radius: cowl -> neck pinch -> round over the head -> 0 at the peak
        if z < head_c.z - 0.10:
            k = smooth(cowl_z, head_c.z - 0.10, z)
            r = r_cowl + (r_head * 1.02 - r_cowl) * k
        else:
            u = (z - (head_c.z - 0.10)) / (peak_z - (head_c.z - 0.10))
            r = r_head * math.sqrt(max(0.0, 1.0 - max(0.0, u - 0.35) ** 2 / 0.65 ** 2)) * (1.0 + 0.12 * math.sin(u * math.pi))
        back = 0.09 * smooth(head_c.z, peak_z, z) ** 2
        row = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            x = math.sin(a) * r
            y = -math.cos(a) * r * 1.08 + back + head_c.y
            row.append(bm.verts.new((x + head_c.x, y, z)))
        grid.append(row)
    for j in range(rings):
        for i in range(seg):
            a = 2 * math.pi * (i + 0.5) / seg
            z = cowl_z + (peak_z - cowl_z) * (j + 0.5) / rings
            # the face opening: an oval in (angle, height) facing -Y
            dz = (z - opening_z) / 0.13
            amax = 0.88 * math.sqrt(max(0.0, 1.0 - dz * dz))
            ang = a if a <= math.pi else a - 2 * math.pi
            if abs(ang) < amax:
                continue
            bm.faces.new((grid[j][i], grid[j][(i + 1) % seg], grid[j + 1][(i + 1) % seg], grid[j + 1][i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def meshy_mask(mc, mats):
    """Sheet 13's beaked mechanical mask (owner, 2026-12-01; STORY_BIBLE "The mask") from the owner's Meshy model
    (image-to-3D from his ChatGPT source image, 2026-12-02; logged in assets/AI_ASSETS.md): imported, checked by sha256,
    decimated to its triangle budget, scaled to width_m, placed by its top and back against the head (mc is the old
    plate's centre), its base colour embedded as one texture on the "mask" slot. The breathing-coal is added on top: a
    small glowing slit on each side of the beak, laid on the surface where rays from the front hit it ("mask_coal").
    The lenses are in the texture: dark, never glowing. Returns the object (not yet bound to the rig)."""
    import build_ai_props as P
    from mathutils.bvhtree import BVHTree
    M = CFG["mask"]
    src = A.source_path(M["source"])
    if not os.path.exists(src):
        raise SystemExit("pipeline: missing source %s (the owner's Meshy original; see tools/art/README.md)" % src)
    digest = P.sha256(src)
    if digest != M["sha256"]:
        raise SystemExit("pipeline: %s is not the logged original (sha256 %s)" % (src, digest))
    before = set(bpy.data.objects)
    imgs_before = set(bpy.data.images)
    bpy.ops.import_scene.gltf(filepath=src, merge_vertices=True)
    objs = [o for o in bpy.data.objects if o not in before]
    albedo = P.pixels(P.base_colour_image(objs), int(M["texture_px"]))
    albedo[..., 3] = 1.0
    ob = P.single_mesh(objs)
    ob.name = "Mask"
    ob.data.name = "Mask"
    source_tris = P.tri_count(ob)
    lo, hi = P.bounds(ob)
    k = M["width_m"] / (hi.x - lo.x)
    ob.data.transform(Matrix.Rotation(math.radians(M.get("pitch_deg", 0.0)), 4, "X") @ Matrix.Scale(k, 4))
    lo, hi = P.bounds(ob)
    ob.data.transform(Matrix.Translation((mc.x - (lo.x + hi.x) * 0.5, mc.y + M["back_y"] - hi.y, mc.z + M["top_z"] - hi.z)))
    mod = ob.modifiers.new("Decimate", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = min(1.0, M["tris"] / float(max(1, source_tris)))
    mod.use_collapse_triangulate = True
    A.apply_modifier(ob, "Decimate")
    me = ob.data
    P.recentre_uvs(me)
    for poly in me.polygons:
        poly.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(40.0))
    # one material: the hero's "mask" slot with the source's base colour embedded (the source's images go)
    for im in [i for i in bpy.data.images if i not in imgs_before]:
        bpy.data.images.remove(im)
    for m in list(me.materials):
        if m and m.name != "mask":
            bpy.data.materials.remove(m)
    me.materials.clear()
    me.materials.append(mats["mask"])
    tmp = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "rimeblood-agents", "scratch",
                       "hero_mask", "mask_albedo.png")         # the exporter names the image after the file
    P.write_png(albedo, tmp)
    tex = bpy.data.images.load(tmp)
    tex.name = "mask_albedo"
    tex.pack()
    os.remove(tmp)
    nodes = mats["mask"].node_tree.nodes
    node = nodes.new("ShaderNodeTexImage")
    node.image = tex
    mats["mask"].node_tree.links.new(node.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    # the breathing-coal: a slit on each side of the beak where a ray from the front meets it
    lo, hi = P.bounds(ob)
    bvh = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new()
    L, W = M["coal_slit"]
    for xn, zn in M["coal_rays"]:
        o = Vector((lo.x + (hi.x - lo.x) * xn, lo.y - 0.1, lo.z + (hi.z - lo.z) * zn))
        hit, nrm, _, _ = bvh.ray_cast(o, Vector((0, 1, 0)))
        if hit is None:
            raise SystemExit("pipeline: the coal ray at %s misses the mask's beak" % ((xn, zn),))
        if nrm.y > 0:
            nrm = -nrm
        along = Vector((0, 0, 1))
        along = (along - nrm * along.dot(nrm)).normalized()     # up the beak's surface
        across = nrm.cross(along).normalized()
        c = hit + nrm * 0.0012
        vs = [bm.verts.new(c + along * (L * 0.5 * sx) + across * (W * 0.5 * sy)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        f = bm.faces.new(vs)
        f.normal_update()
        if f.normal.dot(nrm) < 0:
            f.normal_flip()
    coal = A.new_mesh_object("MaskCoal", bm, [mats["mask_coal"]], None, smooth=False)
    me.materials.append(mats["mask_coal"])
    for poly in coal.data.polygons:
        poly.material_index = 0
    bpy.ops.object.select_all(action="DESELECT")
    coal.select_set(True)
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    print("hero: mask from %s: %d -> %d triangles" % (M["source"], source_tris, P.tri_count(ob)))
    return ob


def mantle_bm(neck_c, neck_r, hem_z, out_x, out_y, top_z, rng_seed=7):
    """A ragged shoulder mantle: a cone from the collar out over the shoulders with a jagged hem (one rigid sheet;
    no cloth simulation)."""
    bm = bmesh.new()
    seg, rings = 48, 8
    teeth = [0.0, 0.05, 0.015, 0.075, 0.03, 0.0, 0.06, 0.02, 0.085, 0.01, 0.045, 0.07]
    grid = []
    for j in range(rings + 1):
        t = j / rings
        row = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            rx = neck_r + (out_x - neck_r) * (t ** 0.8)
            ry = neck_r * 1.05 + (out_y - neck_r) * (t ** 0.8)
            drop = teeth[i % len(teeth)] * (t ** 3)
            z = top_z + (hem_z - top_z) * (t ** 1.3) - drop
            row.append(bm.verts.new((neck_c.x + math.sin(a) * rx, neck_c.y - math.cos(a) * ry, z)))
        grid.append(row)
    for j in range(rings):
        for i in range(seg):
            bm.faces.new((grid[j][i], grid[j][(i + 1) % seg], grid[j + 1][(i + 1) % seg], grid[j + 1][i]))
    # M4a: a wrapped UVMap (4 repeats round, 2.5 per metre down) for the wool detail texture (assets/art/ai/).
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        ang = [math.atan2(lp.vert.co.x - neck_c.x, -(lp.vert.co.y - neck_c.y)) % (2 * math.pi) for lp in f.loops]
        wrap = max(ang) - min(ang) > math.pi          # the face across the seam: keep its corners together
        for lp, a in zip(f.loops, ang):
            if wrap and a < math.pi:
                a += 2 * math.pi
            lp[uv].uv = (a / (2 * math.pi) * 4.0, lp.vert.co.z * 2.5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def skirt_bm(top_z, hem_z, top, hem, cy):
    """The coat's long tails: a flared tube from the belt to the calf, split at the front below the knee, the hem
    a little ragged."""
    bm = bmesh.new()
    seg, rings = 40, 12
    teeth = [0.0, 0.03, 0.01, 0.045, 0.0, 0.02, 0.05, 0.015]
    grid = []
    for j in range(rings + 1):
        t = j / rings
        row = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            rx = top[0] + (hem[0] - top[0]) * t ** 1.2
            ry = top[1] + (hem[1] - top[1]) * t ** 1.2
            z = top_z + (hem_z - top_z) * t - teeth[i % len(teeth)] * t ** 4
            row.append(bm.verts.new((math.sin(a) * rx, cy - math.cos(a) * ry, z)))
        grid.append(row)
    for j in range(rings):
        for i in range(seg):
            a = 2 * math.pi * (i + 0.5) / seg
            ang = a if a <= math.pi else a - 2 * math.pi
            t = (j + 0.5) / rings
            if t > 0.45 and abs(ang) < 0.10 + 0.10 * (t - 0.45):     # the front split
                continue
            bm.faces.new((grid[j][i], grid[j][(i + 1) % seg], grid[j + 1][(i + 1) % seg], grid[j + 1][i]))
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def belt_bm(z, rx, ry, cy, pouches):
    """A belt band round the waist (material 0) with pouches (material 1) and a vial rack (material 1)."""
    bm = bmesh.new()
    seg = 40
    lo, hi = [], []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        lo.append(bm.verts.new((math.sin(a) * rx, cy - math.cos(a) * ry, z - 0.03)))
        hi.append(bm.verts.new((math.sin(a) * rx, cy - math.cos(a) * ry, z + 0.03)))
    for i in range(seg):
        bm.faces.new((lo[i], lo[(i + 1) % seg], hi[(i + 1) % seg], hi[i]))
    for (a, size) in pouches:
        px, py = math.sin(a) * (rx + size[1] * 0.5), cy - math.cos(a) * (ry + size[1] * 0.5)
        res = bmesh.ops.create_cube(bm, size=1.0)
        vs = res["verts"]
        bmesh.ops.scale(bm, vec=Vector(size), verts=vs)
        bmesh.ops.rotate(bm, cent=Vector((0, 0, 0)), matrix=Matrix.Rotation(-a, 3, "Z"), verts=vs)
        bmesh.ops.translate(bm, vec=Vector((px, py, z - 0.05)), verts=vs)
        for f in {f for v in vs for f in v.link_faces}:
            f.material_index = 1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def saw_bm():
    """The bone saw on the hero's back (ART_DIRECTION 12: the bone saw changes the outline): a long toothed blade."""
    bm = bmesh.new()
    pts = [(0.0, 0.0), (0.05, 0.0)]
    n = 14
    for k in range(n + 1):
        x = 0.05 + 0.30 * k / n
        pts.append((x, -0.012 if k % 2 else 0.0))
    pts += [(0.36, 0.05), (0.05, 0.06), (0.0, 0.05)]
    verts = [bm.verts.new((x, 0.0, y)) for x, y in pts]
    bm.faces.new(verts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def foot_plants(arm, clip, feet, threshold):
    """[(seconds, "l" | "r")] for one cycle of a clip: the moment each foot's lowest point (ankle or ball) drops into
    the lowest `threshold` of its travel, interpolated between frames."""
    act = bpy.data.actions[clip]
    arm.animation_data.action = act
    if act.slots:
        arm.animation_data.action_slot = act.slots[0]
    f0, f1 = int(round(act.frame_range[0])), int(round(act.frame_range[1]))
    low = {k: [] for k in feet}
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f)
        for k, names in feet.items():
            low[k].append(min((arm.matrix_world @ arm.pose.bones[n].head).z for n in names))
    out = []
    n = f1 - f0                       # the last frame repeats the first in a loop
    for k, h in low.items():
        lo, hi = min(h[:n]), max(h[:n])
        cut = lo + (hi - lo) * threshold
        for i in range(n):
            a, b = h[i - 1] if i > 0 else h[n - 1], h[i]
            if a > cut >= b:
                frac = (a - cut) / (a - b) if a != b else 1.0
                t = ((i - 1 + frac) % n) / bpy.context.scene.render.fps
                out.append((round(t, 4), k))
    arm.animation_data.action = None
    return sorted(out)


def ground_speeds(clips, hip_scale):
    """Each clip's natural ground speed (m/s) from the library's root-motion twin, scaled to the hero."""
    g = CFG["gait"]
    before = set(bpy.data.objects)
    acts_before = set(bpy.data.actions)
    objs = A.import_any(A.source_path(g["root_motion_source"]))
    rm = A.armature_of(objs)
    rm.animation_data_create()
    out = {}
    src_of = {c["name"]: c["source"] for c in CFG["clips"]}
    new_acts = [a for a in bpy.data.actions if a not in acts_before]
    for clip in clips:
        act = next(a for a in new_acts if a.name.split(".")[0] == src_of[clip])
        rm.animation_data.action = act
        if act.slots:
            rm.animation_data.action_slot = act.slots[0]
        f0, f1 = act.frame_range
        bpy.context.scene.frame_set(int(f0))
        p0 = (rm.matrix_world @ rm.pose.bones["pelvis"].head).copy()
        bpy.context.scene.frame_set(int(f1))
        p1 = (rm.matrix_world @ rm.pose.bones["pelvis"].head).copy()
        d = p1 - p0
        d.z = 0.0
        out[clip] = round(d.length / ((f1 - f0) / bpy.context.scene.render.fps) * hip_scale, 3)
    A.drop_objects([o for o in bpy.data.objects if o not in before])
    for a in new_acts:
        bpy.data.actions.remove(a)
    return out


def build(out_dir):
    if CFG.get("body") == "meshy":           # the owner's Meshy hero (2026-12-02): tools/art/build_hero_meshy.py
        import build_hero_meshy
        return build_hero_meshy.build(out_dir)
    A.reset()
    body_objs = A.import_any(A.source_path(CFG["body_source"]))
    arm = A.armature_of(body_objs)
    arm.name = "Leechwright"
    arm.data.name = "Leechwright"
    A.drop_objects([o for o in body_objs if o.name in CFG["drop_objects"]])
    body = bpy.data.objects[CFG["body_mesh"]]
    body.name = "Body"
    dom = dominant_groups(body)

    mats = {k: A.material(k, v, rough=0.9) for k, v in C.items()}
    mats["mask"] = A.material("mask", C["mask"], rough=0.6, metal=0.3)
    mats["mask_coal"] = A.material("mask_coal", C["mask_coal"], rough=0.9, emission=CFG["mask"]["coal_emission"])
    mats["saw"] = A.material("saw", C["saw"], rough=0.45, metal=0.6)
    split_body_slots(body, dom, [mats["coat"], mats["gloves"], mats["boots"], mats["skin_dark"]])
    inflate(body, {"coat": 0.010, "boots": 0.024, "gloves": 0.006})

    # landmarks from the rig and the mesh
    bones = arm.data.bones
    # copies: Blender frees bone data when the armature enters edit mode (the sockets below)
    head_b = bones["Head"].head_local.copy()
    neck_b = bones["neck_01"].head_local.copy()
    head_verts = [body.data.vertices[i].co for i in dom if dom[i] == "Head"]
    top_z = max(v.z for v in head_verts)
    front_y = min(v.y for v in head_verts if v.z > head_b.z + 0.04)
    head_c = Vector((0.0, sum(v.y for v in head_verts) / len(head_verts), (top_z + head_b.z) * 0.5 + 0.01))
    r_head = max(abs(v.x) for v in head_verts) + 0.035
    waist = measure(body, dom, 1.0)
    hips = measure(body, dom, 0.86, exclude=ARM + ("thigh_l",)) if False else measure(body, dom, 0.86)
    chest = measure(body, dom, 1.42)
    print("hero: head top %.3f front %.3f centre %s r %.3f; waist %s; chest %s" % (top_z, front_y, tuple(head_c), r_head, waist, chest))

    parts = [body]
    # the hood: rigid-ish on the head, the cowl on the upper spine
    hz0 = neck_b.z - 0.05
    hood = A.new_mesh_object("Hood", hood_bm(head_c, head_c.z - 0.005, top_z + 0.14, hz0, r_head, r_head + 0.07),
                             [mats["hood_outer"], mats["hood_inner"]], arm,
                             weights=lambda co: {"Head": smooth(hz0, head_b.z + 0.02, co.z),
                                                 "spine_03": 1.0 - smooth(hz0, head_b.z + 0.02, co.z)},
                             thickness=0.014, inner_offset=1)
    parts.append(hood)
    # the mask: one rigid mesh on the head bone
    # a little larger than a face and set forward in the opening: from the high game camera the hood's brim
    # would otherwise hide it (the 40 px read is the whole point)
    mh = (top_z - head_b.z) * 0.56
    mc = Vector((0.0, front_y + 0.020, head_c.z - 0.010))
    mask = meshy_mask(mc, mats)
    mask.parent = arm
    mod = mask.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    mask.vertex_groups.new(name="Head").add(list(range(len(mask.data.vertices))), 1.0, "REPLACE")
    parts.append(mask)
    # the mantle: one rigid sheet on the upper spine (clavicles carry its sides a little)
    nc = Vector((0.0, neck_b.y + 0.01, 0.0))
    mantle = A.new_mesh_object("Mantle", mantle_bm(nc, 0.10, chest[0] * -1 * 0 + 1.20, abs(chest[0]) + 0.17, (chest[3] - chest[2]) * 0.5 + 0.14, neck_b.z - 0.02),
                               [mats["mantle"]], arm,
                               weights=lambda co: {"spine_03": 1.0 - 0.4 * smooth(0.12, 0.32, abs(co.x)),
                                                   ("clavicle_l" if co.x > 0 else "clavicle_r"): 0.4 * smooth(0.12, 0.32, abs(co.x))},
                               thickness=0.012)
    parts.append(mantle)
    # the coat tails from the belt to the calf
    cy = (waist[2] + waist[3]) * 0.5
    sk_top = ((waist[1] - waist[0]) * 0.5 + 0.02, (waist[3] - waist[2]) * 0.5 + 0.02)

    def skirt_w(co):
        t = smooth(1.02, 0.45, co.z)
        side = smooth(-0.05, 0.05, co.x)
        return {"pelvis": 1.0 - 0.9 * t, "thigh_l": 0.9 * t * side, "thigh_r": 0.9 * t * (1.0 - side)}
    skirt = A.new_mesh_object("CoatTails", skirt_bm(1.02, 0.36, sk_top, (sk_top[0] + 0.10, sk_top[1] + 0.09), cy),
                              [mats["coat"]], arm, weights=skirt_w, thickness=0.01)
    parts.append(skirt)
    # the belt with 2 pouches and a vial rack
    belt = A.new_mesh_object("Belt", belt_bm(1.0, sk_top[0] + 0.012, sk_top[1] + 0.012, cy,
                                             [(0.9, (0.07, 0.04, 0.08)), (-1.2, (0.08, 0.045, 0.09)), (0.25, (0.09, 0.025, 0.06))]),
                             [mats["belt"], mats["pouch"]], arm,
                             weights=lambda co: {"pelvis": 0.7, "spine_01": 0.3})
    parts.append(belt)
    # the bone saw across the back
    saw = A.new_mesh_object("BoneSaw", saw_bm(), [mats["saw"]], None, thickness=0.006)
    saw.matrix_world = Matrix.Translation((0.16, chest[3] + 0.06, 1.05)) @ Matrix.Rotation(math.radians(115), 4, "Y")
    A.apply_transforms(saw)
    saw.parent = arm
    mod = saw.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    vg = saw.vertex_groups.new(name="spine_02")
    vg.add(list(range(len(saw.data.vertices))), 1.0, "REPLACE")
    parts.append(saw)

    # sockets: the grip in each palm, the crown of the head
    for name, s in CFG["sockets"].items():
        if "hand" in s:
            h = s["hand"]
            bones = arm.data.bones                               # fresh after the last edit-mode step
            hand = bones["hand_" + h].head_local.copy()
            mid = bones["middle_01_" + h].head_local.copy()
            idx = bones["index_01_" + h].head_local.copy()
            pky = bones["pinky_01_" + h].head_local.copy()
            thumb = bones["thumb_01_" + h].head_local.copy()
            across = (idx - pky).normalized()                    # pinky -> index: where a blade comes out of a fist
            along = (mid - hand).normalized()
            palm = along.cross(across).normalized()
            if palm.dot(thumb - hand) < 0:                       # the palm side is the thumb's side
                palm = -palm
            grip = hand + (mid - hand) * 0.8 + palm * 0.03
            A.add_socket(arm, name, s["parent"], grip, grip + across * 0.1, 0.0)
            A.set_mode(arm, "EDIT")
            arm.data.edit_bones[name].align_roll(-palm)        # the socket's Z is the back of the hand
            A.set_mode(arm, "OBJECT")
        else:
            crown = Vector((0.0, head_c.y, top_z + 0.01))
            A.add_socket(arm, name, s["parent"], crown, crown + Vector((0, 0, 0.1)), 0.0)
            A.set_mode(arm, "EDIT")
            arm.data.edit_bones[name].align_roll(Vector((0, -1, 0)))   # Z faces forward
            A.set_mode(arm, "OBJECT")

    # clips: retarget the library onto this rig
    lib = A.import_any(A.source_path(CFG["clip_source"]))
    src = A.armature_of(lib)
    bm = A.load_json(CFG["bonemap"])
    hip_scale = bones["pelvis"].head_local.z / src.data.bones["pelvis"].head_local.z
    A.retarget(src, arm, bm["map"], CFG["clips"], root_bone=bm["root_bone"])
    A.drop_objects(lib)
    # M4b: the owner's Mixamo clips (one FBX per clip, each with its own armature), through the Mixamo bone map
    mx_dir = os.path.expanduser(os.environ.get("RIMEBLOOD_MIXAMO", CFG.get("mixamo_dir", "")))
    if CFG.get("mixamo_clips"):
        mbm = A.load_json(CFG["mixamo_bonemap"])
        for c in CFG["mixamo_clips"]:
            path = os.path.join(mx_dir, c["file"])
            if not os.path.exists(path):
                raise SystemExit("pipeline: missing Mixamo clip %s (the owner's downloads; see tools/art/README.md)" % path)
            acts0 = set(bpy.data.actions)
            objs = A.import_any(path)
            msrc = A.armature_of(objs)
            new = [a for a in bpy.data.actions if a not in acts0]
            new[0].name = "mx_" + c["name"]
            A.retarget(msrc, arm, mbm["map"], [dict(c, source="mx_" + c["name"])], root_bone=mbm["root_bone"])
            A.drop_objects(objs)
    keep = [c["name"] for c in CFG["clips"]] + [c["name"] for c in CFG.get("mixamo_clips", [])]
    for act in list(bpy.data.actions):
        if act.name not in keep:
            bpy.data.actions.remove(act)
    # the gait: foot plants and ground speeds for the moving clips
    g = CFG["gait"]
    gait = {}
    speeds = ground_speeds(g["clips"], hip_scale)
    for clip in g["clips"]:
        act = bpy.data.actions[clip]
        gait[clip] = {"length": round((act.frame_range[1] - act.frame_range[0]) / bpy.context.scene.render.fps, 4),
                      "ground_speed": speeds[clip],
                      "plants": [{"t": t, "foot": k} for t, k in foot_plants(arm, clip, g["feet"], g["threshold"])]}
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    out = os.path.join(out_dir, "hero", "leechwright.glb")
    A.export_glb(out, [arm] + parts)
    with open(os.path.join(out_dir, "hero", "gait.json"), "w") as f:
        json.dump(gait, f, indent=1, sort_keys=True)
        f.write("\n")
    # where the gear builder fits the helm (the head socket is at the crown)
    crown = Vector((0.0, head_c.y, top_z + 0.01))
    marks = {"crown": list(crown), "head_centre": [round(x, 5) for x in head_c], "head_radius": round(r_head, 5),
             "neck_z": round(neck_b.z, 5), "head_bone_z": round(head_b.z, 5), "top_z": round(top_z, 5)}
    with open(os.path.join(out_dir, "hero", "landmarks.json"), "w") as f:
        json.dump({k: ([round(x, 5) for x in v] if isinstance(v, list) else v) for k, v in marks.items()}, f, indent=1, sort_keys=True)
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = argv[0] if argv else os.path.join(A.REPO, "assets", "art")
    print("wrote", build(out_dir))
