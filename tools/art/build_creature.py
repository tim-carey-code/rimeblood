"""C0, the creature spike: a Meshy creature that arrives rigged and animated (Meshy's auto-rig gives a Mixamo-named
skeleton, its animation library the clips) cleaned into a game creature. No retarget: the rig and clips are Meshy's own.

  import the owner's original (checked by sha256), drop the objects that are not the creature (an Icosphere rides
  along in the export), merge the vertices glTF splits at UV seams, decimate the skinned body to the triangle budget
  (vertex weights survive the collapse), replace Meshy's PBR material with one slot carrying the base colour only
  (downsized to texture_px and embedded; the normal and metal-rough maps go: the night look draws the base colour),
  rename the clips for the game, trim a clip to a frame window, keep root-motion clips in place, drop unused clips,
  measure each cycle's ground speed (for EnemyDef.walk_anim_speed), and export.

Front: Meshy's Mixamo rig faces -Y in Blender (+Z in Godot), as the game's models do; the size is the source's (the
game scales it with EnemyDef.model_scale). Outputs: assets/art/creatures/<id>.glb and assets/art/creatures/manifest.json.

    blender -b --factory-startup --python tools/art/build_creature.py -- <repo>/assets/art [id ...] [tris=N]

tris=N overrides the budget (C0's bench builds the same creature at several budgets into a scratch folder).
"""
import bpy, bmesh, hashlib, json, math, os, sys
from mathutils import Vector
from bpy_extras import anim_utils
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A

FPS = 30


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def fcurves(act):
    """An action's F-curves (Blender 5's slotted actions keep them in the first slot's channel bag)."""
    bag = anim_utils.action_get_channelbag_for_slot(act, act.slots[0])
    return bag.fcurves if bag else []


def tri_count(ob):
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)


def base_colour_image(ob):
    for slot in ob.material_slots:
        m = slot.material
        if not m or not m.node_tree:
            continue
        for n in m.node_tree.nodes:
            if n.type == "BSDF_PRINCIPLED":
                links = n.inputs["Base Color"].links
                if links and links[0].from_node.type == "TEX_IMAGE":
                    return links[0].from_node.image
    raise SystemExit("pipeline: the creature has no base colour texture")


def embedded_texture(img, px, cid):
    """The base colour resized to px x px, saved and packed so the exporter embeds it (named "albedo")."""
    c = img.copy()
    c.scale(px, px)
    tmp = os.path.join(os.environ.get("XDG_CACHE_HOME", os.path.expanduser("~/.cache")), "rimeblood-agents", "scratch",
                       "creature_" + cid, "albedo.png")
    os.makedirs(os.path.dirname(tmp), exist_ok=True)
    c.filepath_raw = tmp
    c.file_format = "PNG"
    c.save()
    bpy.data.images.remove(c)
    tex = bpy.data.images.load(tmp)
    tex.name = "albedo"
    tex.pack()
    os.remove(tmp)
    os.rmdir(os.path.dirname(tmp))
    return tex


def body_material(name, tex):
    m = A.material(name, (1.0, 1.0, 1.0), rough=0.85)
    nodes = m.node_tree.nodes
    node = nodes.new("ShaderNodeTexImage")
    node.image = tex
    m.node_tree.links.new(node.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    return m


def trim(act, f0, f1):
    """Keeps frames f0..f1 of the action and moves them to start at frame 0."""
    for fc in fcurves(act):
        pts = fc.keyframe_points
        for i in range(len(pts) - 1, -1, -1):
            if pts[i].co.x < f0 - 1e-3 or pts[i].co.x > f1 + 1e-3:
                pts.remove(pts[i])
        for k in pts:
            k.co.x -= f0
            k.handle_left.x -= f0
            k.handle_right.x -= f0
        fc.update()


def keep_in_place(arm, act, hips):
    """Removes the hips' horizontal travel (armature X and Y; Z, the bob, stays) at every keyed frame."""
    arm.animation_data.action = act
    pb = arm.pose.bones[hips]
    rest = arm.data.bones[hips].head_local
    frames = sorted({int(round(k.co.x)) for fc in fcurves(act) for k in fc.keyframe_points})
    poses = {}
    for f in frames:
        bpy.context.scene.frame_set(f)
        poses[f] = pb.matrix.copy()
    loc_path = 'pose.bones["%s"].location' % hips
    for fc in list(fcurves(act)):
        if fc.data_path == loc_path:
            fcurves(act).remove(fc)
    for f in frames:
        m = poses[f]
        m.translation.x = rest.x
        m.translation.y = rest.y
        pb.matrix = m
        bpy.context.view_layer.update()
        pb.keyframe_insert("location", frame=f)
    pb.location = (0.0, 0.0, 0.0)


def ground_speed(arm, act, foot):
    """A cycle's natural ground speed (m/s at scale 1): the foot sweeps its stride twice per cycle while planted."""
    arm.animation_data.action = act
    f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
    ys = []
    for f in range(f0, f1 + 1):
        bpy.context.scene.frame_set(f)
        ys.append(arm.pose.bones[foot].head.y)
    length = (f1 - f0) / float(FPS)
    return round(2.0 * (max(ys) - min(ys)) / length, 3) if length > 0 else 0.0


def build_one(c, src_dir, out_dir, tris_override=None):
    A.reset()
    bpy.context.scene.render.fps = FPS
    src = os.path.join(src_dir, c["source"])
    if not os.path.exists(src):
        raise SystemExit("pipeline: missing source %s (the owner's Meshy original; see tools/art/README.md)" % src)
    digest = sha256(src)
    if digest != c["sha256"]:
        raise SystemExit("pipeline: %s is not the logged original (sha256 %s)" % (src, digest))
    objs = A.import_any(src)
    for o in list(objs):
        if o.name in c.get("drop_objects", []):
            bpy.data.objects.remove(o, do_unlink=True)
    objs = [o for o in bpy.data.objects]
    arm = A.armature_of(objs)
    bodies = [o for o in objs if o.type == "MESH" and o.parent == arm]
    if len(bodies) != 1:
        raise SystemExit("pipeline: expected one skinned body under the armature, found %d" % len(bodies))
    body = bodies[0]
    body.name = c["id"]
    body.data.name = c["id"]
    img = base_colour_image(body)
    source_tris = tri_count(body)
    # Merge the seam-split vertices, then decimate to the budget (weights survive the collapse).
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(body.data)
    bm.free()
    budget = int(tris_override or c["tris"])
    mod = body.modifiers.new("Decimate", "DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = min(1.0, budget / float(max(1, tri_count(body))))
    mod.use_collapse_triangulate = True
    # The armature modifier must stay last and live; the decimate is applied under it.
    body.modifiers.move(body.modifiers.find("Decimate"), 0)
    A.apply_modifier(body, "Decimate")
    for poly in body.data.polygons:
        poly.use_smooth = True
    # One material slot: the base colour only.
    px = min(2048, int(c.get("texture_px", 1024)))
    tex = embedded_texture(img, px, c["id"])
    for im in list(bpy.data.images):
        if im != tex:
            bpy.data.images.remove(im)
    body.data.materials.clear()
    body.data.materials.append(body_material(c.get("material", c["id"]), tex))
    # Clips: rename, trim, in place; everything else goes.
    hips = "mixamorig:Hips"
    if hips not in arm.data.bones:
        raise SystemExit("pipeline: no %s bone (not a Meshy / Mixamo rig)" % hips)
    arm.animation_data_create()
    keep = {}
    for clip in c["clips"]:
        act = bpy.data.actions.get(clip["source"])
        if act is None:
            raise SystemExit("pipeline: no clip %s in %s" % (clip["source"], c["source"]))
        if "trim" in clip:
            trim(act, clip["trim"][0], clip["trim"][1])
        if clip.get("in_place"):
            keep_in_place(arm, act, hips)
        keep[clip["name"]] = act
    for act in list(bpy.data.actions):
        if act not in keep.values():
            bpy.data.actions.remove(act)
    for name, act in keep.items():
        act.name = name
        act.use_fake_user = True
    speeds = {}
    for clip in c["clips"]:
        if clip.get("loop") and clip["name"] in ("walk", "run", "shamble"):
            speeds[clip["name"]] = ground_speed(arm, keep[clip["name"]], "mixamorig:LeftFoot")
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.location = (0.0, 0.0, 0.0)
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)
    glb = os.path.join(out_dir, c["id"] + ".glb")
    A.export_glb(glb, [arm, body])
    tris = tri_count(body)
    lo = Vector((min(v.co.x for v in body.data.vertices), min(v.co.y for v in body.data.vertices),
                 min(v.co.z for v in body.data.vertices)))
    hi = Vector((max(v.co.x for v in body.data.vertices), max(v.co.y for v in body.data.vertices),
                 max(v.co.z for v in body.data.vertices)))
    print("build_creature: %s: %d -> %d triangles, %d vertices, %.2f m tall, clips %s -> %s" % (
        c["id"], source_tris, tris, len(body.data.vertices), hi.z - lo.z, ", ".join(keep), glb))
    return {
        "source": c["source"], "source_sha256": digest, "source_tris": source_tris, "tris": tris, "budget": budget,
        "vertices": len(body.data.vertices), "bones": len(arm.data.bones), "height_m": round(hi.z - lo.z, 3),
        "texture": {"px": px, "embedded": True}, "clips": [cl["name"] for cl in c["clips"]],
        "ground_speed": speeds,
    }


def build(art_dir, only=None, tris_override=None):
    cfg = A.load_json("creatures.json")
    src_dir = os.path.join(A.DOWNLOADS, cfg["source_dir"])
    out_dir = os.path.join(art_dir, cfg["out_dir"])
    os.makedirs(out_dir, exist_ok=True)
    man_path = os.path.join(out_dir, "manifest.json")
    man = {}
    if only and os.path.exists(man_path):
        with open(man_path) as f:
            man = json.load(f)
    out = []
    for c in cfg["creatures"]:
        if only and c["id"] not in only:
            continue
        man[c["id"]] = build_one(c, src_dir, out_dir, tris_override)
        out.append(os.path.join(out_dir, c["id"] + ".glb"))
    with open(man_path, "w") as f:
        json.dump(man, f, indent=1, sort_keys=True)
        f.write("\n")
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    tris = None
    rest = []
    for a in argv:
        if a.startswith("tris="):
            tris = int(a[5:])
        else:
            rest.append(a)
    art = os.path.abspath(rest[0]) if rest else os.path.join(A.REPO, "assets", "art")
    for o in build(art, set(rest[1:]) or None, tris):
        print("build_creature: ->", o)
