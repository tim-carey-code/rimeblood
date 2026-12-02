"""The Leechwright: a Quaternius Universal Base Character (CC0) dressed by script as the masked Leechwright
(ART_DIRECTION: dark hood with a near-black inner hood material, sheet 13's beaked mechanical mask with round dark
lenses and the breathing-coal in the beak, a ragged mantle, a long coat), with hand and head sockets, material slots the game tints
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


def mask_bm(c, w, h):
    """Sheet 13's beaked mechanical mask (owner, 2026-12-01; STORY_BIBLE "The mask"): a domed plate over the face, two
    round dark lenses in brass rims (dark glass with red depth, never glowing), a long beak curving down in banded
    segments, the breathing-coal showing through a vent on each side of the beak, a filter on each cheek, rivets.
    c is the plate's centre, w and h its half-width and half-height; the numbers are hero.json "mask".
    Materials: 0 mask (the plate and beak), 1 mask_eye (the lens glass), 2 mask_trim (brass: rims, bands, filters,
    rivets), 3 mask_coal (the coal behind the vents)."""
    M = CFG["mask"]
    MASK, EYE, TRIM, COAL = 0, 1, 2, 3
    d = M["plate_depth"]
    bm = bmesh.new()

    def surf(x, z):
        """The plate's front (y, local to c) at local (x, z)."""
        cv = math.sqrt(max(1e-6, 1.0 - (z / h) ** 2))
        su = max(-1.0, min(1.0, x / (w * cv)))
        return -d * math.sqrt(1.0 - su * su) * cv

    def face(verts, mat, out):
        """A face whose normal points along `out` (flipped if not)."""
        f = bm.faces.new(verts)
        f.normal_update()
        if f.normal.dot(out) < 0:
            f.normal_flip()
        f.material_index = mat
        return f

    def basis(a):
        p = a.cross(Vector((0, 0, 1)))
        if p.length < 1e-4:
            p = a.cross(Vector((1, 0, 0)))
        p.normalize()
        return p, p.cross(a).normalized()

    def ring(o, a, r, off, n):
        p, q = basis(a)
        return [bm.verts.new(o + a * off + (p * math.cos(2 * math.pi * i / n) + q * math.sin(2 * math.pi * i / n)) * r)
                for i in range(n)]

    def band(r0, r1, mat, out_fn):
        n = len(r0)
        for i in range(n):
            vs = (r0[i], r0[(i + 1) % n], r1[(i + 1) % n], r1[i])
            ctr = sum((v.co for v in vs), Vector()) / 4
            face(vs, mat, out_fn(ctr))

    def fan(r, tip, mat, out):
        n = len(r)
        for i in range(n):
            face((r[i], r[(i + 1) % n], tip), mat, out)

    def rivet(at, nrm, r=0.0032):
        p, q = basis(nrm)
        rr = [bm.verts.new(at + (p * math.cos(2 * math.pi * i / 5) + q * math.sin(2 * math.pi * i / 5)) * r) for i in range(5)]
        fan(rr, bm.verts.new(at + nrm * r * 0.9), TRIM, nrm)

    # the plate: the front half of an ellipsoid with a soft keel down the brow, solid (thickness inward)
    nu, nv = 24, 28
    grid = []
    for j in range(nv + 1):
        v = -math.pi / 2 + math.pi * j / nv
        row = []
        for i in range(nu + 1):
            u = -math.pi / 2 + math.pi * i / nu
            x = w * math.sin(u) * math.cos(v)
            z = h * math.sin(v)
            y = -d * math.cos(u) * math.cos(v)
            y -= M["plate_keel"] * math.exp(-(x / (0.12 * w)) ** 2) * smooth(-0.1 * h, 0.4 * h, z) * math.cos(v)
            row.append(bm.verts.new((c.x + x, c.y + y, c.z + z)))
        grid.append(row)
    plate = []
    for j in range(nv):
        for i in range(nu):
            vs = (grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i])
            ctr = sum((vv.co for vv in vs), Vector()) / 4
            plate.append(face(vs, MASK, ctr - c))
    bmesh.ops.solidify(bm, geom=plate, thickness=0.006)

    # the lenses: a brass rim standing off the plate, the dark glass sunk inside it, rivets round the lip
    R, depth, rec = M["lens_radius"], M["lens_depth"], M["lens_recess"]
    tilt = math.radians(M["lens_tilt_deg"])
    for s in (1, -1):
        ex, ez = s * M["lens_x_w"] * w, M["lens_z_h"] * h
        o = c + Vector((ex, surf(ex, ez) + 0.006, ez))
        a = Vector((s * math.sin(tilt), -math.cos(tilt), 0.0))
        n = 20
        out_r = lambda ctr, o=o, a=a: (ctr - o) - a * (ctr - o).dot(a)
        in_r = lambda ctr, o=o, a=a: -((ctr - o) - a * (ctr - o).dot(a))
        r_back, r_front = ring(o, a, R, 0.0, n), ring(o, a, R, depth, n)
        band(r_back, r_front, TRIM, out_r)
        r_lip = ring(o, a, 0.74 * R, depth, n)
        band(r_front, r_lip, TRIM, lambda ctr, a=a: a)
        r_in = ring(o, a, 0.74 * R, depth - rec, n)
        band(r_lip, r_in, TRIM, in_r)
        fan(r_in, bm.verts.new(o + a * (depth - rec + 0.003)), EYE, a)
        p, q = basis(a)
        for k in range(5):
            ang = 2 * math.pi * (k + 0.5) / 5
            rivet(o + a * depth + (p * math.cos(ang) + q * math.sin(ang)) * 0.87 * R, a, 0.0025)

    # the beak: a lofted section from between the lenses, forward and curving down to a point, banded in brass,
    # with a slit vent on each side where the coal shows
    zb = M["beak_z_h"] * h
    yb = surf(0.0, zb) + 0.012
    L, drop = M["beak_length"], M["beak_drop"]
    bw, bh, keel = M["beak_half_width"], M["beak_half_height"], M["beak_keel"]
    nt, na = 28, 20

    def path(t):
        return c + Vector((0.0, yb - L * t, zb - drop * t ** 1.8))

    def in_band(t):
        return any(t0 <= t <= t1 for t0, t1 in M["beak_bands"])

    v0, v1 = M["beak_vents"]
    # a slit on each upper side of the beak (angle from its top), so the coal shows from the high game camera too
    vang = math.radians(M["beak_vent_angle_deg"])
    vent_i = (round(vang / (2 * math.pi) * na), na - round(vang / (2 * math.pi) * na))
    rings = []
    for k in range(nt + 1):
        t = 0.96 * k / nt
        tan = (path(min(1.0, t + 0.01)) - path(max(0.0, t - 0.01))).normalized()
        up = tan.cross(Vector((1, 0, 0))).normalized()
        side = up.cross(tan).normalized()
        taper = (1.0 - t) ** M["beak_taper"]
        grow = 1.07 if in_band(t) else 1.0
        row = []
        for i in range(na):
            th = 2 * math.pi * i / na
            sx = bw * taper * math.sin(th)
            sz = bh * taper * (math.cos(th) * (1.0 if math.cos(th) > 0 else 0.8) + keel * math.exp(-(th if th <= math.pi else th - 2 * math.pi) ** 2 / 0.16))
            g = grow
            if v0 <= t <= v1 and i in vent_i:
                g *= 0.82                      # the vent's groove
            row.append(bm.verts.new(path(t) + (side * sx + up * sz) * g))
        rings.append((t, row))
    for k in range(nt):
        t0, ra = rings[k]
        t1, rb = rings[k + 1]
        tm = 0.5 * (t0 + t1)
        for i in range(na):
            vs = (ra[i], ra[(i + 1) % na], rb[(i + 1) % na], rb[i])
            ctr = sum((vv.co for vv in vs), Vector()) / 4
            thm = 2 * math.pi * (i + 0.5) / na
            mat = MASK
            if in_band(tm):
                mat = TRIM
            elif v0 <= tm <= v1 and abs(abs(math.atan2(math.sin(thm), math.cos(thm))) - vang) < 0.2:
                mat = COAL
            face(vs, mat, ctr - path(tm))
    tip = bm.verts.new(path(1.0))
    fan(rings[-1][1], tip, MASK, path(1.0) - path(0.95))

    # the filters: a brass can on each cheek, its face a dark plate
    for s in (1, -1):
        fx, fz = s * M["filter_x_w"] * w, M["filter_z_h"] * h
        o = c + Vector((fx, surf(fx, fz) + 0.004, fz))
        a = Vector((s * 0.6, -0.75, -0.25)).normalized()
        fr, fl = M["filter_radius"], M["filter_length"]
        out_r = lambda ctr, o=o, a=a: (ctr - o) - a * (ctr - o).dot(a)
        r0, r1 = ring(o, a, fr, 0.0, 16), ring(o, a, fr, fl, 16)
        band(r0, r1, TRIM, out_r)
        r2 = ring(o, a, 0.78 * fr, fl, 16)
        band(r1, r2, TRIM, lambda ctr, a=a: a)
        fan(r2, bm.verts.new(o + a * (fl - 0.002)), MASK, a)

    # rivets along the brow
    for k in range(7):
        x = (-0.62 + 1.24 * k / 6) * w
        z = 0.50 * h
        y = surf(x, z)
        nrm = Vector((x / w ** 2, y / d ** 2, z / h ** 2)).normalized()
        rivet(c + Vector((x, y, z)), nrm)

    # a front projection (UVMap): the pipeline's meshes all carry one
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for lp in f.loops:
            co = lp.vert.co
            lp[uv].uv = (0.5 + 0.5 * (co.x - c.x) / w, 0.5 + 0.5 * (co.z - c.z) / h)
    return bm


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
    mats["mask"] = A.material("mask", C["mask"], rough=0.5, metal=0.35)
    mats["mask_eye"] = A.material("mask_eye", C["mask_eye"], rough=0.08)
    mats["mask_trim"] = A.material("mask_trim", C["mask_trim"], rough=0.4, metal=0.7)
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
    mask = A.new_mesh_object("Mask", mask_bm(mc, r_head * 0.68, mh),
                             [mats["mask"], mats["mask_eye"], mats["mask_trim"], mats["mask_coal"]], arm, weights="Head")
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
