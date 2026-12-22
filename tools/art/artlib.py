"""Shared helpers for Rimeblood's headless Blender pipeline (tools/art/). Run only inside Blender 5.3
(`blender -b --factory-startup --python tools/art/build.py -- ...`). Nothing in the game or its tests imports
this; the pipeline's outputs (.glb, .png, manifest.json) are committed and the game loads those.

Steps: import a source model, retarget clips by a bone map kept as data, add sockets, split material slots for
tints, export a game-ready .glb, and describe what was written (manifest) so a test can compare a rebuild."""
import bpy, bmesh, json, math, os
from mathutils import Matrix, Vector, Quaternion, Euler

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))
DOWNLOADS = os.environ.get("RIMEBLOOD_DOWNLOADS",
                           os.path.expanduser("~/.local/share/rimeblood-agents/downloads"))


def load_json(rel):
    with open(os.path.join(HERE, rel)) as f:
        return json.load(f)


def source_path(rel):
    p = os.path.join(DOWNLOADS, rel)
    if not os.path.exists(p):
        raise SystemExit("pipeline: missing source %s (see tools/art/README.md for the download)" % p)
    return p


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.fps = 30
    s.unit_settings.scale_length = 1.0


def import_any(path):
    """Imports an FBX, glTF/GLB or .blend (appending its objects); returns the new objects."""
    before = set(bpy.data.objects)
    ext = os.path.splitext(path)[1].lower()
    if ext in (".glb", ".gltf"):
        bpy.ops.import_scene.gltf(filepath=path)
    elif ext == ".fbx":
        bpy.ops.import_scene.fbx(filepath=path, automatic_bone_orientation=False)
    elif ext == ".blend":
        with bpy.data.libraries.load(path) as (src, dst):
            dst.objects = list(src.objects)
            dst.actions = list(src.actions)
        for o in dst.objects:
            if o is not None:
                bpy.context.scene.collection.objects.link(o)
    else:
        raise SystemExit("pipeline: unknown source format " + path)
    return [o for o in bpy.data.objects if o not in before]


def armature_of(objs):
    for o in objs:
        if o.type == "ARMATURE":
            return o
    raise SystemExit("pipeline: no armature in the source")


def drop_objects(objs):
    for o in list(objs):
        bpy.data.objects.remove(o, do_unlink=True)


def apply_transforms(obj):
    """Bakes an object's scale/rotation into its data (and its children's)."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def set_mode(obj, mode):
    bpy.context.view_layer.objects.active = obj
    if bpy.context.object and bpy.context.object.mode != mode:
        bpy.ops.object.mode_set(mode=mode)


def material(name, color, rough=0.8, metal=0.0, emission=None):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emission:
        bsdf.inputs["Emission Color"].default_value = (emission[0], emission[1], emission[2], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission[3] if len(emission) > 3 else 1.0
    m.diffuse_color = (color[0], color[1], color[2], 1.0)
    return m


# --- Retargeting ----------------------------------------------------------------------------------------------

def _rest_world(arm, name):
    return arm.matrix_world @ arm.data.bones[name].matrix_local


def retarget(src_arm, dst_arm, bonemap, clips, root_bone=None, scale=None):
    """Bakes each clip of `clips` ([{"name", "source", "loop"}]) from src_arm's action onto dst_arm, bone by bone
    through `bonemap` ({src_bone: dst_bone}). Rest-pose aware: each target bone gets the source bone's rotation
    *change from rest* in world space, so differing rest poses and bone rolls are handled. The root/hip bone also
    takes the source's translation, scaled by the ratio of the two rigs' hip heights. Returns {name: action}."""
    scene = bpy.context.scene
    pairs = [(s, d) for s, d in bonemap.items()
             if s in src_arm.data.bones and d in dst_arm.data.bones]
    missing = [s for s in bonemap if s not in src_arm.data.bones or bonemap[s] not in dst_arm.data.bones]
    if missing:
        print("retarget: %d mapped bones not on both rigs: %s" % (len(missing), missing[:8]))
    # parents first, so a child's world pose is computed after its parent's
    order = sorted(pairs, key=lambda p: len(dst_arm.data.bones[p[1]].parent_recursive))
    src_rest = {s: _rest_world(src_arm, s) for s, _ in pairs}
    dst_rest = {d: _rest_world(dst_arm, d) for _, d in pairs}
    if scale is None and root_bone and root_bone in bonemap:
        s_h = src_rest[root_bone].translation.z
        d_h = dst_rest[bonemap[root_bone]].translation.z
        scale = d_h / s_h if s_h > 1e-4 else 1.0
    scale = scale or 1.0
    out = {}
    src_arm.animation_data_create()
    dst_arm.animation_data_create()
    for clip in clips:
        act = bpy.data.actions.get(clip["source"])
        if act is None:
            raise SystemExit("retarget: no clip %s in the source" % clip["source"])
        src_arm.animation_data.action = act
        f0, f1 = int(math.floor(act.frame_range[0])), int(math.ceil(act.frame_range[1]))
        new = bpy.data.actions.new(clip["name"])
        new.use_fake_user = True
        dst_arm.animation_data.action = new
        for pb in dst_arm.pose.bones:
            pb.rotation_mode = "QUATERNION"
        for f in range(f0, f1 + 1):
            scene.frame_set(f)
            world = {}
            for s, d in order:
                spb = src_arm.pose.bones[s]
                s_pose = src_arm.matrix_world @ spb.matrix
                delta = s_pose.to_quaternion() @ src_rest[s].to_quaternion().inverted()
                rot = delta @ dst_rest[d].to_quaternion()
                if root_bone and s == root_bone:
                    move = (s_pose.translation - src_rest[s].translation) * scale
                    if clip.get("in_place"):
                        move.x = 0.0          # M4b: Mixamo clips walk off; the game moves the hero, so keep the hips over
                        move.y = 0.0          # the feet (height kept: a roll still dips)
                    loc = dst_rest[d].translation + move
                else:
                    dpb = dst_arm.data.bones[d]
                    if dpb.parent and dpb.parent.name in world:
                        par = world[dpb.parent.name]
                        loc = par @ (dpb.parent.matrix_local.inverted() @ dpb.matrix_local).translation
                    elif dpb.parent:
                        par_pb = dst_arm.pose.bones[dpb.parent.name]
                        loc = (dst_arm.matrix_world @ par_pb.matrix) @ (dpb.parent.matrix_local.inverted() @ dpb.matrix_local).translation
                    else:
                        loc = dst_rest[d].translation
                m = Matrix.Translation(loc) @ rot.to_matrix().to_4x4()
                world[d] = m
                dpb = dst_arm.pose.bones[d]
                dpb.matrix = dst_arm.matrix_world.inverted() @ m
                bpy.context.view_layer.update()
            for _, d in pairs:
                dpb = dst_arm.pose.bones[d]
                dpb.keyframe_insert("rotation_quaternion", frame=f - f0)
                if root_bone and d == bonemap.get(root_bone):
                    dpb.keyframe_insert("location", frame=f - f0)
        for pb in dst_arm.pose.bones:
            pb.matrix_basis = Matrix.Identity(4)
        out[clip["name"]] = new
    src_arm.animation_data.action = None
    dst_arm.animation_data.action = None
    return out


# --- Mixamo clips (never committed) --------------------------------------------------------------------------

def mixamo_retarget(cfg, arm, env="RIMEBLOOD_MIXAMO"):
    """Retargets the Mixamo clips of an art config (cfg "mixamo_clips", one FBX per clip from mixamo_dir, or $env)
    onto `arm` through cfg "mixamo_bonemap". Returns the clip names done: none when the downloads are not on this
    machine (the committed model never carries them; assets/art/mixamo.json)."""
    clips = cfg.get("mixamo_clips", [])
    mx_dir = os.path.expanduser(os.environ.get(env, cfg.get("mixamo_dir", "")))
    missing = [c["file"] for c in clips if not os.path.exists(os.path.join(mx_dir, c["file"]))]
    if missing:
        print("pipeline: %d of %d Mixamo clips are not in %s (tools/setup_mixamo.sh lists them); building without them"
              % (len(missing), len(clips), mx_dir))
        return []
    mbm = load_json(cfg["mixamo_bonemap"])
    for c in clips:
        acts0 = set(bpy.data.actions)
        objs = import_any(os.path.join(mx_dir, c["file"]))
        msrc = armature_of(objs)
        new = [a for a in bpy.data.actions if a not in acts0]
        new[0].name = "mx_" + c["name"]
        retarget(msrc, arm, mbm["map"], [dict(c, source="mx_" + c["name"])], root_bone=mbm["root_bone"])
        drop_objects(objs)
    return [c["name"] for c in clips]


def split_mixamo(out, res_path):
    """After a model's export: Mixamo's terms bar redistributing its animation files, so the whole model (Mixamo
    clips included) goes to the git-ignored local path assets/art/mixamo.json names for it, and `out` keeps the
    model without them. Writes the local file only when the clips were built (an export without them leaves the
    builder's local model alone). Plain file work, no Blender state."""
    import shutil, sys
    if HERE not in sys.path:
        sys.path.insert(0, HERE)
    import glb_strip
    spec = load_json(os.path.join(REPO, "assets", "art", "mixamo.json"))[res_path]
    names = set(spec["clips"])
    with open(out, "rb") as f:
        data = f.read()
    stripped = glb_strip.strip(data, names)
    if stripped != data:
        local = os.path.join(REPO, spec["local"].replace("res://", ""))
        os.makedirs(os.path.dirname(local), exist_ok=True)
        shutil.copyfile(out, local)
        with open(out, "wb") as f:
            f.write(stripped)
        print("pipeline: Mixamo clips split off %s -> %s (not committed)" % (os.path.basename(out), local))


# --- Sockets ----------------------------------------------------------------------------------------------------

def add_socket(arm, name, parent, head, tail, roll=0.0):
    """A socket is a deform-less bone under `parent` (armature space head/tail). glTF exports it as a joint, so
    Godot sees it as a bone of the Skeleton3D and a BoneAttachment3D can follow it."""
    set_mode(arm, "EDIT")
    eb = arm.data.edit_bones.get(name) or arm.data.edit_bones.new(name)
    eb.head = Vector(head)
    eb.tail = Vector(tail)
    eb.roll = roll
    eb.parent = arm.data.edit_bones[parent]
    eb.use_deform = False
    eb.use_connect = False
    set_mode(arm, "OBJECT")


# --- Mesh helpers -------------------------------------------------------------------------------------------------

def new_mesh_object(name, bm, mats, parent_arm=None, weights=None, thickness=0.0, inner_offset=0, smooth=True):
    """Creates an object from a bmesh. `mats`: materials (a face's material_index refers to the list).
    `thickness`: solidify the sheet (applied before binding); the new inner shell's faces take material index +
    `inner_offset`. `weights`: a bone name (rigid: every vertex 1.0 on that bone), a function
    (vertex co -> {bone: w}), or None."""
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = smooth
    if thickness:
        mod = ob.modifiers.new("Solidify", "SOLIDIFY")
        mod.thickness = thickness
        mod.offset = -1.0
        mod.material_offset = inner_offset
        mod.use_rim = True
        apply_modifier(ob, "Solidify")
    if parent_arm is not None:
        ob.parent = parent_arm
        mod = ob.modifiers.new("Armature", "ARMATURE")
        mod.object = parent_arm
        if isinstance(weights, str):
            vg = ob.vertex_groups.new(name=weights)
            vg.add(list(range(len(ob.data.vertices))), 1.0, "REPLACE")
        elif callable(weights):
            for v in ob.data.vertices:
                for g, w in weights(v.co).items():
                    if w > 1e-4:
                        vg = ob.vertex_groups.get(g) or ob.vertex_groups.new(name=g)
                        vg.add([v.index], w, "REPLACE")
    return ob


def apply_modifier(ob, name):
    with bpy.context.temp_override(object=ob, active_object=ob, selected_objects=[ob]):
        bpy.ops.object.modifier_apply(modifier=name)


# --- Export and manifest ------------------------------------------------------------------------------------------

def export_glb(path, objects, animations=True):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    kw = dict(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
              export_apply=True, export_animations=animations, export_texcoords=True, export_normals=True,
              export_materials="EXPORT", export_cameras=False, export_lights=False, export_extras=False)
    if animations:
        kw.update(export_animation_mode="ACTIONS", export_force_sampling=True, export_optimize_animation_size=False,
                  export_anim_single_armature=True, export_reset_pose_bones=True, export_def_bones=False,
                  export_frame_range=False)
    bpy.ops.export_scene.gltf(**kw)


def glb_manifest(path, fps=30.0):
    """Reads a .glb back (with plain json, no Blender state) and lists what a rebuild must reproduce: the joint
    names, the mesh primitives' material names, and every animation's name and length (s)."""
    import struct
    with open(path, "rb") as f:
        data = f.read()
    n = struct.unpack_from("<I", data, 12)[0]
    gl = json.loads(data[20:20 + n].decode("utf-8"))
    nodes = gl.get("nodes", [])
    joints = []
    for sk in gl.get("skins", []):
        joints += [nodes[j]["name"] for j in sk["joints"]]
    mats = gl.get("materials", [])
    meshes = {}
    for node in nodes:
        if "mesh" in node:
            m = gl["meshes"][node["mesh"]]
            meshes[node["name"]] = [mats[p["material"]]["name"] if "material" in p else "" for p in m["primitives"]]
    anims = {}
    acc = gl.get("accessors", [])
    for a in gl.get("animations", []):
        t = 0.0
        for s in a["samplers"]:
            t = max(t, acc[s["input"]]["max"][0])
        anims[a["name"]] = round(t, 3)
    return {"joints": joints, "meshes": meshes, "animations": anims}
