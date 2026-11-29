"""The Sledge-Hound (M3 boss clip trial): the Quaternius Wolf (CC0) at its own size (about 2.2x a real wolf at the
shoulder, 1.5x the hero's height), recoloured cold, with ice spikes along the spine, bone plates on the shoulders
and a harness whose ring carries the chain socket (the chain lash is code-driven in the game). Its clips are
baked through the same retarget step as the hero's (tools/art/bonemaps/wolf_to_hound.json).
Output: assets/art/hound/sledge_hound.glb."""
import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A

CFG = A.load_json("hound.json")
COL = CFG["colors"]


def nearest_bone(arm, co, names):
    best, bd = names[0], 1e9
    for n in names:
        b = arm.data.bones[n]
        mid = (b.head_local + b.tail_local) * 0.5
        d = (mid - co).length
        if d < bd:
            best, bd = n, d
    return best


def top_of(mesh_ob, y, x=0.0, band=0.06):
    zs = [v.co.z for v in mesh_ob.data.vertices if abs(v.co.y - y) < band and abs(v.co.x - x) < 0.12]
    return max(zs) if zs else None


def width_at(mesh_ob, y, z0, z1, band=0.05):
    xs = [abs(v.co.x) for v in mesh_ob.data.vertices if abs(v.co.y - y) < band and z0 < v.co.z < z1]
    return max(xs) if xs else 0.3


def spikes_bm(points):
    """Ice spikes: a four-sided cone per (base, height, lean)."""
    bm = bmesh.new()
    for base, h, r, lean in points:
        res = bmesh.ops.create_cone(bm, cap_ends=True, segments=5, radius1=r, radius2=0.0, depth=h)
        m = Matrix.Translation(base) @ Matrix.Rotation(lean, 4, "X") @ Matrix.Translation((0, 0, h * 0.45))
        bmesh.ops.transform(bm, matrix=m, verts=res["verts"])
    return bm


def plates_bm(points):
    bm = bmesh.new()
    for at, r, rot in points:
        res = bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=6, radius=1.0)
        m = Matrix.Translation(at) @ rot @ Matrix.Diagonal((*r, 1.0))
        bmesh.ops.transform(bm, matrix=m, verts=res["verts"])
    return bm


def harness_bm(y, z, rx, rz, ring_at):
    """A broad strap round the chest (in the x-z plane at depth y) and an iron ring on the back."""
    bm = bmesh.new()
    seg = 32
    a_ring, b_ring = [], []
    for i in range(seg):
        a = 2 * math.pi * i / seg
        p = Vector((math.sin(a) * rx, y, z + math.cos(a) * rz))
        a_ring.append(bm.verts.new(p + Vector((0, -0.07, 0))))
        b_ring.append(bm.verts.new(p + Vector((0, 0.07, 0))))
    for i in range(seg):
        f = bm.faces.new((a_ring[i], a_ring[(i + 1) % seg], b_ring[(i + 1) % seg], b_ring[i]))
        f.material_index = 0
    before = set(bm.faces)
    seg2, mseg = 16, 6
    rings = []
    for i in range(seg2):
        a = 2 * math.pi * i / seg2
        c = ring_at + Vector((0, math.sin(a) * 0.09, math.cos(a) * 0.09))
        n = Vector((0, math.sin(a), math.cos(a)))
        rings.append([bm.verts.new(c + n * math.cos(2 * math.pi * k / mseg) * 0.02 + Vector((math.sin(2 * math.pi * k / mseg) * 0.02, 0, 0))) for k in range(mseg)])
    for i in range(seg2):
        for k in range(mseg):
            a, b = rings[i], rings[(i + 1) % seg2]
            bm.faces.new((a[k], b[k], b[(k + 1) % mseg], a[(k + 1) % mseg]))
    for f in bm.faces:
        if f not in before:
            continue
    for f in set(bm.faces) - before:
        f.material_index = 1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def build(out_dir):
    A.reset()
    src_objs = A.import_any(A.source_path(CFG["source"]))
    src = A.armature_of(src_objs)
    A.drop_objects([o for o in src_objs if o.name in CFG["drop_objects"]])
    wolf = bpy.data.objects[CFG["mesh"]]
    # the hound's own rig: a copy of the wolf's armature and mesh (the clips stay on the source)
    arm = src.copy()
    arm.data = src.data.copy()
    arm.animation_data_clear()
    arm.name = arm.data.name = "SledgeHound"
    bpy.context.scene.collection.objects.link(arm)
    body = wolf.copy()
    body.data = wolf.data.copy()
    body.name = "HoundBody"
    body.parent = arm
    body.modifiers["Armature"].object = arm if "Armature" in body.modifiers else None
    for m in body.modifiers:
        if m.type == "ARMATURE":
            m.object = arm
    bpy.context.scene.collection.objects.link(body)
    # cold recolour (new materials, so the source keeps its own)
    for i, m in enumerate(body.data.materials):
        nm = A.material("hound_" + m.name.lower(), COL[m.name], rough=0.9,
                        emission=CFG["eye_glow"] if m.name == "Eyes_Black" else None)
        body.data.materials[i] = nm

    bones = arm.data.bones
    spine = ["Back", "Torso", "Torso2", "Torso3", "Neck1", "Neck2", "Neck3"]
    # ice spikes along the back, tallest over the shoulders
    pts = []
    y0, y1 = bones["Back"].head_local.y + 0.1, bones["Neck2"].head_local.y
    n = 11
    for k in range(n):
        t = k / (n - 1)
        y = y0 + (y1 - y0) * t
        z = top_of(body, y)
        if z is None:
            continue
        h = 0.22 + 0.38 * math.sin(math.pi * min(1.0, t * 1.15)) ** 1.5
        pts.append((Vector((0.0, y, z - 0.05)), h, 0.07 + 0.03 * math.sin(math.pi * t), 0.5))
        if 0.2 < t < 0.85:
            for s in (1, -1):
                pts.append((Vector((s * 0.16, y + 0.05, z - 0.12)), h * 0.55, 0.05, 0.5))
    ice = A.material("hound_ice", COL["ice"], rough=0.3)
    spikes = A.new_mesh_object("IceSpikes", spikes_bm(pts), [ice], arm,
                               weights=lambda co: {nearest_bone(arm, co, spine): 1.0}, smooth=False)
    # bone plates over the shoulders
    plates = []
    for s in ("L", "R"):
        b = bones["FrontShoulder." + s].head_local
        x = (1 if s == "L" else -1)
        zt = top_of(body, b.y, x=0.0) or (b.z + 0.5)
        zp = b.z + (zt - b.z) * 0.6
        at = Vector((x * (width_at(body, b.y, zp - 0.1, zp + 0.1) - 0.02), b.y + 0.02, zp))
        plates.append((at, (0.10, 0.34, 0.24), Matrix.Rotation(x * 0.35, 4, "Y")))
    plate_m = A.material("hound_bone_plate", COL["bone_plate"], rough=0.6)
    pl = A.new_mesh_object("ShoulderPlates", plates_bm(plates), [plate_m], arm,
                           weights=lambda co: {("FrontShoulder.L" if co.x > 0 else "FrontShoulder.R"): 0.3, "Torso2": 0.7},
                           smooth=False)
    # the harness round the chest, its ring on the back carries the chain
    t2 = bones["Torso2"].head_local.copy()
    hy = t2.y + 0.05
    ztop = top_of(body, hy) or (t2.z + 0.4)
    zs = [v.co.z for v in body.data.vertices if abs(v.co.y - hy) < 0.06]
    zbot = min(zs)
    rx = width_at(body, hy, zbot, ztop) + 0.03
    hz = (ztop + zbot) * 0.5
    rz = (ztop - zbot) * 0.5 + 0.03
    ring_at = Vector((0.0, hy + 0.02, ztop + 0.10))
    harness = A.new_mesh_object("Harness", harness_bm(hy, hz, rx, rz, ring_at),
                                [A.material("hound_harness", COL["harness"], rough=0.85),
                                 A.material("hound_iron", COL["iron"], rough=0.4, metal=0.8)],
                                arm, weights=lambda co: {"Torso2": 1.0})
    # sockets: the chain on the harness ring; the jaw for bite effects (positions read before edit mode frees the
    # bone data)
    hh, ht = bones["Head"].head_local.copy(), bones["Head"].tail_local.copy()
    jaw = hh + (ht - hh) * 0.4 + Vector((0, -0.45, -0.25))
    A.add_socket(arm, "socket_chain", "Torso2", ring_at, ring_at + Vector((0, 0.15, 0)))
    A.add_socket(arm, "socket_jaw", "Head", jaw, jaw + Vector((0, -0.15, 0)))

    bm = A.load_json(CFG["bonemap"])
    A.retarget(src, arm, bm["map"], CFG["clips"], root_bone=bm["root_bone"], scale=1.0)
    keep = [c["name"] for c in CFG["clips"]]
    for act in list(bpy.data.actions):
        if act.name not in keep:
            bpy.data.actions.remove(act)
    A.drop_objects([src, wolf])
    out = os.path.join(out_dir, "hound", "sledge_hound.glb")
    A.export_glb(out, [arm, body, spikes, pl, harness])
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = argv[0] if argv else os.path.join(A.REPO, "assets", "art")
    print("wrote", build(out_dir))
