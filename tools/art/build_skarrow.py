"""Skarrow Hollowbelly (M4c boss): a Quaternius Universal Base Character (CC0) reshaped by script into a starved
giant: gaunt limbs pulled in to their bones, a swollen belly on its own deform bone (`belly`, which the game scales
for the Belly Roar's tell), ice along the spine and shoulders, cold glowing eyes, rags at the hips. Sockets: the
hands (`socket_hand_r` holds the hurled ice and pins a grabbed hero; `socket_hand_l`), the mouth (`socket_mouth`,
the feast). Clips: the owner's Mixamo downloads, read in place (never copied) and retargeted through the Mixamo
bone map, as M4b's hero clips. Built at human size: the game scales it 2.5x.
Output: assets/art/skarrow/skarrow.glb."""
import bpy, bmesh, math, os, sys
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A

CFG = A.load_json("skarrow.json")
COL = CFG["colors"]
SHAPE = CFG["shape"]
LIMBS = ("upperarm_", "lowerarm_", "thigh_", "calf_")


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


def smooth(a, b, x):
    t = min(1.0, max(0.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def thin_limbs(ob, arm, dom, k):
    """Pulls each limb vertex `k` of the way towards its bone's axis (the gaunt arms and legs of a starved giant)."""
    bones = arm.data.bones
    for v in ob.data.vertices:
        g = dom[v.index]
        if not g.startswith(LIMBS) or g not in bones:
            continue
        b = bones[g]
        a, c = b.head_local, b.tail_local
        ab = c - a
        t = max(0.0, min(1.0, (v.co - a).dot(ab) / max(1e-6, ab.length_squared)))
        axis = a + ab * t
        v.co = v.co + (axis - v.co) * k


def swell_belly(ob, centre_y, front_y):
    """Pushes the stomach forward into a round swelling; returns {vertex index: weight} for the belly bone."""
    z0, z1 = SHAPE["belly_z"]
    zc = (z0 + z1) * 0.5
    hw = SHAPE["belly_half_width"]
    push = SHAPE["belly_push"]
    out = {}
    for v in ob.data.vertices:
        co = v.co
        if co.z < z0 or co.z > z1 or co.y > centre_y:
            continue
        fz = math.cos((co.z - zc) / (z1 - z0) * math.pi) ** 2
        fx = math.exp(-(co.x / hw) ** 2)
        front = smooth(centre_y, front_y, co.y)
        w = fz * fx * front
        if w < 0.02:
            continue
        v.co = co + Vector((co.x * 0.25 * w, -push * w, -0.03 * w))
        out[v.index] = min(1.0, w * 1.4)
    return out


def bind_belly(ob, weights):
    """The belly vertices follow the belly bone by their weight; their other weights shrink to make room."""
    vg = ob.vertex_groups.get("belly") or ob.vertex_groups.new(name="belly")
    for i, w in weights.items():
        v = ob.data.vertices[i]
        for g in v.groups:
            g.weight *= (1.0 - w)
        vg.add([i], w, "REPLACE")


def slot_faces(ob, dom, mats, belly_w):
    me = ob.data
    me.materials.clear()
    for m in mats:
        me.materials.append(m)
    idx = {m.name: i for i, m in enumerate(mats)}
    for p in me.polygons:
        groups = [dom[v] for v in p.vertices]
        g = max(set(groups), key=groups.count)
        zc = sum(me.vertices[v].co.z for v in p.vertices) / len(p.vertices)
        bw = sum(belly_w.get(v, 0.0) for v in p.vertices) / len(p.vertices)
        if bw > 0.35:
            p.material_index = idx["skarrow_belly"]
        elif (g.startswith(("pelvis", "thigh_")) and 0.72 < zc < 0.95):
            p.material_index = idx["skarrow_rags"]
        else:
            p.material_index = idx["skarrow_skin"]


def spikes_bm(points):
    bm = bmesh.new()
    for base, h, r, lean_x, lean_y in points:
        res = bmesh.ops.create_cone(bm, cap_ends=True, segments=5, radius1=r, radius2=0.0, depth=h)
        m = Matrix.Translation(base) @ Matrix.Rotation(lean_y, 4, "Y") @ Matrix.Rotation(lean_x, 4, "X") @ Matrix.Translation((0, 0, h * 0.45))
        bmesh.ops.transform(bm, matrix=m, verts=res["verts"])
    return bm


def eyes_bm(points, r):
    bm = bmesh.new()
    for p in points:
        res = bmesh.ops.create_uvsphere(bm, u_segments=8, v_segments=5, radius=r)
        bmesh.ops.translate(bm, vec=p, verts=res["verts"])
    return bm


def build(out_dir):
    A.reset()
    body_objs = A.import_any(A.source_path(CFG["body_source"]))
    arm = A.armature_of(body_objs)
    arm.name = arm.data.name = "Skarrow"
    A.drop_objects([o for o in body_objs if o.name in CFG["drop_objects"]])
    body = bpy.data.objects[CFG["body_mesh"]]
    body.name = "SkarrowBody"
    dom = dominant_groups(body)
    bones = arm.data.bones
    head_b = bones["Head"].head_local.copy()
    spine3 = bones["spine_03"].head_local.copy()
    spine1 = bones["spine_01"].head_local.copy()
    pelvis = bones["pelvis"].head_local.copy()
    head_verts = [body.data.vertices[i].co.copy() for i in dom if dom[i] == "Head"]
    top_z = max(v.z for v in head_verts)
    face_y = min(v.y for v in head_verts if v.z > head_b.z + 0.04)
    torso = [body.data.vertices[i].co for i in dom if dom[i] in ("spine_01", "spine_02", "pelvis")]
    centre_y = sum(v.y for v in torso) / len(torso)
    front_y = min(v.y for v in torso)
    back_y = max(v.co.y for v in body.data.vertices if abs(v.co.z - spine3.z) < 0.05 and abs(v.co.x) < 0.1)
    print("skarrow: head top %.3f face %.3f torso centre %.3f front %.3f back %.3f" % (top_z, face_y, centre_y, front_y, back_y))

    thin_limbs(body, arm, dom, SHAPE["limb_thin"])
    belly_w = swell_belly(body, centre_y, front_y)
    mats = [A.material("skarrow_skin", COL["skin"], rough=0.85),
            A.material("skarrow_belly", COL["belly"], rough=0.7),
            A.material("skarrow_rags", COL["rags"], rough=0.95)]
    slot_faces(body, dom, mats, belly_w)

    # the belly bone (a deform bone under spine_01, at the front of the swelling)
    A.set_mode(arm, "EDIT")
    eb = arm.data.edit_bones.new("belly")
    bz = sum(SHAPE["belly_z"]) * 0.5
    eb.head = Vector((0.0, centre_y, bz))
    eb.tail = Vector((0.0, front_y - SHAPE["belly_push"], bz))
    eb.parent = arm.data.edit_bones["spine_01"]
    eb.use_deform = True
    eb.use_connect = False
    A.set_mode(arm, "OBJECT")
    bind_belly(body, belly_w)

    # ice along the spine and over the shoulders (rigid on spine_03 / the clavicles)
    pts = []
    for k in range(7):
        t = k / 6.0
        z = spine1.z + (head_b.z - 0.05 - spine1.z) * t
        h = 0.10 + 0.16 * math.sin(math.pi * min(1.0, t * 1.1)) ** 1.5
        pts.append((Vector((0.0, back_y - 0.03, z)), h, 0.035, -1.2, 0.0))
    for s in (1, -1):
        cl = bones["clavicle_" + ("l" if s > 0 else "r")].tail_local
        for k in range(3):
            pts.append((Vector((cl.x + s * 0.03 * k, cl.y + 0.02, cl.z + 0.05)), 0.12 - 0.025 * k, 0.03, -0.4, s * (0.5 + 0.25 * k)))
    ice = A.material("skarrow_ice", COL["ice"], rough=0.3)

    def spike_w(co):
        if abs(co.x) > 0.12:
            return {("clavicle_l" if co.x > 0 else "clavicle_r"): 1.0}
        return {("spine_03" if co.z > spine3.z - 0.05 else "spine_02"): 1.0}
    spikes = A.new_mesh_object("SkarrowIce", spikes_bm(pts), [ice], arm, weights=spike_w, smooth=False)
    # cold eyes (the night look reads enemies by their eyes, §9)
    ey = face_y - 0.005
    ez = head_b.z + (top_z - head_b.z) * 0.42
    glow = COL["eye_glow"]
    eye_m = A.material("skarrow_eye", glow, rough=0.4, emission=(glow[0], glow[1], glow[2], 6.0))
    eyes = A.new_mesh_object("SkarrowEyes", eyes_bm([Vector((0.035, ey, ez)), Vector((-0.035, ey, ez))], 0.009),
                             [eye_m], arm, weights="Head")

    # sockets: the palms (the hurled ice, the grab's pin), the mouth (the feast)
    for h in ("r", "l"):
        hand = bones["hand_" + h].head_local.copy()
        mid = bones["middle_01_" + h].head_local.copy()
        grip = hand + (mid - hand) * 0.8
        A.add_socket(arm, "socket_hand_" + h, "hand_" + h, grip, grip + (mid - hand).normalized() * 0.1)
    mouth = Vector((0.0, face_y - 0.01, head_b.z + (top_z - head_b.z) * 0.12))
    A.add_socket(arm, "socket_mouth", "Head", mouth, mouth + Vector((0, -0.1, 0)))

    # clips: the owner's Mixamo files, one armature each
    mx_dir = os.path.expanduser(os.environ.get("RIMEBLOOD_MIXAMO_SKARROW", CFG["mixamo_dir"]))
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
    keep = [c["name"] for c in CFG["mixamo_clips"]]
    for act in list(bpy.data.actions):
        if act.name not in keep:
            bpy.data.actions.remove(act)
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    out = os.path.join(out_dir, "skarrow", "skarrow.glb")
    A.export_glb(out, [arm, body, spikes, eyes])
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = argv[0] if argv else os.path.join(A.REPO, "assets", "art")
    print("wrote", build(out_dir))
