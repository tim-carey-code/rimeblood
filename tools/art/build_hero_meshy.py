"""The Leechwright from the owner's Meshy model (2026-12-02): the whole hero, hooded, in sheet 13's beaked mask, made by
the owner with Meshy image-to-3D (four ChatGPT views) and Meshy's auto-rig at 2.25 m (the hero's height, PR 31). It
replaces the dressed Quaternius body of build_hero.py when hero.json "body" is "meshy"; the game contract stays:

  - the bones are renamed from Meshy's Mixamo names to the Universal Base Character names the game and the bone maps
    use (pelvis, spine_01, hand_r, foot_l, Head ...), so the UAL and Mixamo clips retarget through the same maps;
  - the rig is re-rested from Meshy's A-pose into the library's T-pose (arms and legs turned onto the UBC rest
    directions, the mesh following) before the retarget, which carries each bone's change from rest;
  - the body is decimated to its budget with its skin weights, one base-colour texture shared by the material slots
    the game tints (coat, gloves, boots, belt; by each face's main bone and height), the untinted "hood" and the
    "mask" slot (the face plate in the hood's opening and the beak), split off as the "Mask" object the Player dresses;
  - the breathing-coal slits on the beak, the hand and head sockets, the gait and the landmarks as before.

Output: assets/art/hero/leechwright.glb, gait.json and landmarks.json (beside it)."""
import bpy, bmesh, json, math, os, sys
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A
import build_creature as BC
import build_hero as BH

CFG = A.load_json("hero.json")
M = CFG["meshy"]


def renamed(arm):
    """Meshy's Mixamo bone names -> the UBC names (the inverse of the Mixamo bone map, plus the end bones)."""
    inv = {k: v for k, v in A.load_json(CFG["mixamo_bonemap"])["map"].items()}
    inv.update(M["extra_bones"])
    for b in list(arm.data.bones):
        if b.name in inv:
            b.name = inv[b.name]           # Blender renames the skinned mesh's vertex groups with the bone
    missing = [n for n in M["required_bones"] if n not in arm.data.bones]
    if missing:
        raise SystemExit("pipeline: the Meshy rig lacks %s" % missing)


def ubc_rest_dirs(names):
    """The UBC body's rest direction (armature space) of each bone: the library's T-pose the clips start from."""
    before = set(bpy.data.objects)
    objs = A.import_any(A.source_path(CFG["body_source"]))
    arm = A.armature_of(objs)
    out = {n: (arm.data.bones[n].tail_local - arm.data.bones[n].head_local).normalized() for n in names}
    A.drop_objects([o for o in bpy.data.objects if o not in before])
    return out


def re_rest(arm, meshes, targets):
    """Turns each listed bone (parents first) onto its target direction, bakes that pose into the mesh and makes it
    the rest pose: Meshy's A-pose becomes the library's T-pose."""
    A.set_mode(arm, "POSE")
    for name in M["re_rest_bones"]:
        pb = arm.pose.bones[name]
        bpy.context.view_layer.update()
        head = pb.head.copy()
        cur = (pb.tail - pb.head).normalized()
        q = cur.rotation_difference(targets[name])
        pb.matrix = Matrix.Translation(head) @ q.to_matrix().to_4x4() @ Matrix.Translation(-head) @ pb.matrix
    bpy.context.view_layer.update()
    A.set_mode(arm, "OBJECT")
    for ob in meshes:                        # the meshes take the T-pose
        mod = next(m for m in ob.modifiers if m.type == "ARMATURE")
        A.apply_modifier(ob, mod.name)
    A.set_mode(arm, "POSE")
    bpy.ops.pose.select_all(action="SELECT")
    bpy.ops.pose.armature_apply(selected=False)
    A.set_mode(arm, "OBJECT")
    for ob in meshes:
        mod = ob.modifiers.new("Armature", "ARMATURE")
        mod.object = arm


def slot_faces(body):
    """The material slot of each face: its main bone, and for the boots and belt its height; the head's faces are the
    mask (inside an ellipse across the hood's opening, or forward of it: the beak) or the hood."""
    dom = BH.dominant_groups(body)
    me = body.data
    S = M["slots"]
    out = []
    for p in me.polygons:
        groups = [dom[v] for v in p.vertices]
        g = max(set(groups), key=groups.count)
        zc = sum(me.vertices[v].co.z for v in p.vertices) / len(p.vertices)
        if g in S["mask_bones"]:
            # the mask itself (the face plate inside the hood's opening, and the beak) or the hood round it
            c = p.center
            e = S["mask_face"]
            face = c.y < e["front_y"] and (c.x / e["rx"]) ** 2 + ((c.z - e["z"]) / e["rz"]) ** 2 < 1.0
            out.append("mask" if face or c.y < e["beak_y"] else "hood")
        elif g.startswith(tuple(S["glove_bones"])):
            out.append("gloves")
        elif g.startswith(tuple(S["boot_bones"])) or (g.startswith("calf_") and zc < S["boot_top_z"]):
            out.append("boots")
        elif g in S["belt_bones"] and S["belt_z"][0] <= zc <= S["belt_z"][1]:
            out.append("belt")
        else:
            out.append("coat")
    return out


def coal(mask, mats):
    """The breathing-coal: a small glowing slit each side of the beak, where a ray from the front at (x, z) (metres in
    the hero's frame) first meets the mask."""
    from mathutils.bvhtree import BVHTree
    bvh = BVHTree.FromObject(mask, bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new()
    L, W = M["coal_slit"]
    lo_y = min(v.co.y for v in mask.data.vertices)
    for x, z in M["coal_points"]:
        o = Vector((x, lo_y - 0.2, z))
        hit, nrm, _, _ = bvh.ray_cast(o, Vector((0, 1, 0)))
        if hit is None:
            raise SystemExit("pipeline: the coal ray at %s misses the mask" % ((x, z),))
        if nrm.y > 0:
            nrm = -nrm
        along = Vector((0, 0, 1))
        along = (along - nrm * along.dot(nrm)).normalized()
        across = nrm.cross(along).normalized()
        c = hit + nrm * 0.0015
        vs = [bm.verts.new(c + along * (L * 0.5 * sx) + across * (W * 0.5 * sy)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        f = bm.faces.new(vs)
        f.normal_update()
        if f.normal.dot(nrm) < 0:
            f.normal_flip()
    ob = A.new_mesh_object("MaskCoal", bm, [mats["mask_coal"]], None, smooth=False)
    return ob


def build(out_dir):
    A.reset()
    src = A.source_path(M["source"])
    digest = BC.sha256(src)
    if digest != M["sha256"]:
        raise SystemExit("pipeline: %s is not the logged original (sha256 %s)" % (src, digest))
    objs = A.import_any(src)
    for o in list(objs):
        if o.name in M["drop_objects"]:
            bpy.data.objects.remove(o, do_unlink=True)
    objs = list(bpy.data.objects)
    arm = A.armature_of(objs)
    arm.name = "Leechwright"
    arm.data.name = "Leechwright"
    body = next(o for o in objs if o.type == "MESH" and o.parent == arm)
    body.name = "Body"
    body.data.name = "Body"
    img = BC.base_colour_image(body)
    source_tris = BC.tri_count(body)
    for act in list(bpy.data.actions):          # Meshy's own walk and run: the game's clips are retargeted below
        bpy.data.actions.remove(act)
    if arm.animation_data:
        arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    renamed(arm)

    # merge the seam-split vertices
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(body.data)
    bm.free()

    # one texture, shared by the tint slots and the mask slot; each face's slot from its main bone (full resolution)
    px = int(M["texture_px"])
    tex = BC.embedded_texture(img, px, "hero")
    for im in list(bpy.data.images):
        if im != tex:
            bpy.data.images.remove(im)
    slots = ["coat", "gloves", "boots", "belt", "hood", "mask"]
    mats = {}
    for s in slots:
        m = BC.body_material(s, tex)
        if s == "mask":
            p = m.node_tree.nodes["Principled BSDF"]
            p.inputs["Metallic"].default_value = 0.3
            p.inputs["Roughness"].default_value = 0.6
        mats[s] = m
    mats["mask_coal"] = A.material("mask_coal", CFG["colors"]["mask_coal"], rough=0.9, emission=M["coal_emission"])
    per_face = slot_faces(body)
    me = body.data
    me.materials.clear()
    for s in slots:
        me.materials.append(mats[s])
    for p, s in zip(me.polygons, per_face):
        p.material_index = slots.index(s)

    # the mask becomes its own object, "Mask", which the Player dresses (the coal joins it below); the hood stays on
    # the body, untinted, so the mask's faint self-light does not light it
    A.set_mode(body, "EDIT")
    bpy.ops.mesh.select_mode(type="FACE")      # by face: vertex mode would also take faces bordering the head
    bpy.ops.mesh.select_all(action="DESELECT")
    body.active_material_index = slots.index("mask")
    bpy.ops.object.material_slot_select()
    bpy.ops.mesh.separate(type="SELECTED")
    A.set_mode(body, "OBJECT")
    mask = next(o for o in bpy.data.objects if o.type == "MESH" and o not in (body,) and o.name.startswith("Body"))
    mask.name = "Mask"
    mask.data.name = "Mask"
    for ob in (body, mask):                  # each keeps only the slots its faces use, in slot order
        used = sorted({p.material_index for p in ob.data.polygons})
        keep = [ob.data.materials[i] for i in used]
        remap = {old: new for new, old in enumerate(used)}
        idx = [remap[p.material_index] for p in ob.data.polygons]
        ob.data.materials.clear()
        for m in keep:
            ob.data.materials.append(m)
        for p, i in zip(ob.data.polygons, idx):
            p.material_index = i

    # decimate each to its budget under the live armature modifier (the weights survive): the mask first, to at
    # most mask_tris (it keeps more than its share, so the beak and lenses hold their shape in the close camera),
    # then the body to the rest of the hero's budget
    for ob in (mask, body):
        budget = M["mask_tris"] if ob == mask else M["tris"] - BC.tri_count(mask)
        mod = ob.modifiers.new("Decimate", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = min(1.0, budget / float(max(1, BC.tri_count(ob))))
        mod.use_collapse_triangulate = True
        ob.modifiers.move(ob.modifiers.find("Decimate"), 0)
        A.apply_modifier(ob, "Decimate")
    print("hero: Meshy body %d -> %d + %d (mask) triangles" % (source_tris, BC.tri_count(body), BC.tri_count(mask)))

    re_rest(arm, [body, mask], ubc_rest_dirs(M["re_rest_bones"]))
    for ob in (body, mask):
        for poly in ob.data.polygons:
            poly.use_smooth = True

    if M["coal_points"]:
        cl = coal(mask, mats)
        mask.data.materials.append(mats["mask_coal"])
        bpy.ops.object.select_all(action="DESELECT")
        cl.select_set(True)
        mask.select_set(True)
        bpy.context.view_layer.objects.active = mask
        bpy.ops.object.join()
        mask = bpy.context.view_layer.objects.active
        head_vg = mask.vertex_groups.get("Head") or mask.vertex_groups.new(name="Head")
        coal_verts = [v.index for v in mask.data.vertices if not v.groups]
        head_vg.add(coal_verts, 1.0, "REPLACE")
    parts = [body, mask]

    # landmarks
    bones = arm.data.bones
    head_b = bones["Head"].head_local.copy()
    neck_b = bones["neck_01"].head_local.copy()
    top_z = max(v.co.z for ob in (body, mask) for v in ob.data.vertices)    # the hood's peak
    head_c = Vector((0.0, head_b.y, head_b.z + M["head_centre_up"]))
    r_head = M["head_radius"]

    # sockets: the grip in each palm (palms face down in the T-pose: the back of the hand is +Z), the crown
    for name, s in CFG["sockets"].items():
        bones = arm.data.bones
        if "hand" in s:
            h = s["hand"]
            hand = bones["hand_" + h].head_local.copy()
            tip = bones["hand_tip_" + h].head_local.copy()
            along = (tip - hand).normalized()
            across = Vector((0.0, -1.0, 0.0))              # the thumb and index side: the hero's front
            across = (across - along * across.dot(along)).normalized()
            palm = along.cross(across).normalized()
            if palm.z > 0:
                palm = -palm
            grip = hand + (tip - hand) * M["grip_along"] + palm * M["grip_palm"]
            A.add_socket(arm, name, s["parent"], grip, grip + across * 0.1, 0.0)
            A.set_mode(arm, "EDIT")
            arm.data.edit_bones[name].align_roll(-palm)
            A.set_mode(arm, "OBJECT")
        else:
            crown = Vector((0.0, head_c.y, top_z + 0.01))
            A.add_socket(arm, name, s["parent"], crown, crown + Vector((0, 0, 0.1)), 0.0)
            A.set_mode(arm, "EDIT")
            arm.data.edit_bones[name].align_roll(Vector((0, -1, 0)))
            A.set_mode(arm, "OBJECT")

    # clips: the library's and the owner's Mixamo clips, retargeted as for the old body
    bones = arm.data.bones
    lib = A.import_any(A.source_path(CFG["clip_source"]))
    srca = A.armature_of(lib)
    bmap = A.load_json(CFG["bonemap"])
    hip_scale = bones["pelvis"].head_local.z / srca.data.bones["pelvis"].head_local.z
    A.retarget(srca, arm, bmap["map"], CFG["clips"], root_bone=bmap["root_bone"])
    A.drop_objects(lib)
    mx_dir = os.path.expanduser(os.environ.get("RIMEBLOOD_MIXAMO", CFG.get("mixamo_dir", "")))
    mbm = A.load_json(CFG["mixamo_bonemap"])
    for c in CFG.get("mixamo_clips", []):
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
    g = CFG["gait"]
    gait = {}
    speeds = BH.ground_speeds(g["clips"], hip_scale)
    for clip in g["clips"]:
        act = bpy.data.actions[clip]
        gait[clip] = {"length": round((act.frame_range[1] - act.frame_range[0]) / bpy.context.scene.render.fps, 4),
                      "ground_speed": speeds[clip],
                      "plants": [{"t": t, "foot": k} for t, k in BH.foot_plants(arm, clip, g["feet"], g["threshold"])]}
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    out = os.path.join(out_dir, "hero", "leechwright.glb")
    os.makedirs(os.path.dirname(out), exist_ok=True)
    A.export_glb(out, [arm] + parts)
    with open(os.path.join(out_dir, "hero", "gait.json"), "w") as f:
        json.dump(gait, f, indent=1, sort_keys=True)
        f.write("\n")
    crown = Vector((0.0, head_c.y, top_z + 0.01))
    marks = {"crown": list(crown), "head_centre": [round(x, 5) for x in head_c], "head_radius": round(r_head, 5),
             "neck_z": round(neck_b.z, 5), "head_bone_z": round(head_b.z, 5), "top_z": round(top_z, 5)}
    with open(os.path.join(out_dir, "hero", "landmarks.json"), "w") as f:
        json.dump({k: ([round(x, 5) for x in v] if isinstance(v, list) else v) for k, v in marks.items()}, f, indent=1, sort_keys=True)
    lo = min(v.co.z for v in body.data.vertices)
    print("hero: Meshy hero %.3f m tall, %d + %d triangles -> %s" % (top_z - lo, BC.tri_count(body), BC.tri_count(mask), out))
    return out
