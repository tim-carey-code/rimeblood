"""Evidence renders (not shipped): the exported hero .glb from four angles, bare or wearing gear sets, in
Blender's background mode (Cycles on the CPU; no window). Usage:
  blender -b --factory-startup --python tools/art/render_views.py -- <out_dir> [set ...]
A set is "bare" or a comma list of gear ids from assets/art/gear (e.g. gutting_lancet,wool_hood) with an
optional tint "coat=rare". Frame: the idle clip at 0.5 s."""
import bpy, math, os, sys
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A


def setup_render(res=(640, 800), samples=24):
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.render.resolution_x, s.render.resolution_y = res
    s.render.film_transparent = False
    s.render.image_settings.file_format = "PNG"
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.06, 0.08, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = 1.0
    s.world = w


def light(name, kind, loc, energy, color=(1, 1, 1), size=1.0):
    ld = bpy.data.lights.new(name, kind)
    ld.energy = energy
    ld.color = color
    if kind == "AREA":
        ld.size = size
    ob = bpy.data.objects.new(name, ld)
    ob.location = loc
    bpy.context.scene.collection.objects.link(ob)
    d = Vector((0, 0, 1.0)) - Vector(loc)
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return ob


def camera(loc, target, lens=50):
    cd = bpy.data.cameras.new("cam")
    cd.lens = lens
    ob = bpy.data.objects.new("cam", cd)
    ob.location = loc
    d = Vector(target) - Vector(loc)
    ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.scene.camera = ob
    return ob


def load_hero(path, clip="idle", t=0.5):
    objs = A.import_any(path)
    arm = A.armature_of(objs)
    act = bpy.data.actions.get(clip)
    if act:
        arm.animation_data_create()
        arm.animation_data.action = act
        if act.slots:
            arm.animation_data.action_slot = act.slots[0]
        bpy.context.scene.frame_set(int(round(t * 30)))
    return arm, objs


def tint_colour(slot, tier, quality):
    """data/items/tints.json the way HeroTints.colour() reads it (sRGB), for evidence renders only."""
    import colorsys, json
    db = json.load(open(os.path.join(A.REPO, "data/items/tints.json")))
    hexrgb = lambda h: tuple(int(h.lstrip("#")[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    c = hexrgb(db["tiers"][min(tier, len(db["tiers"]) - 1)][slot])
    q = db["quality"].get(quality, db["quality"]["plain"])
    if "dye" in q:
        d = hexrgb(q["dye"])
        c = tuple(a + (b - a) * q["mix"] for a, b in zip(c, d))
    h, sat, v = colorsys.rgb_to_hsv(*c)
    c = colorsys.hsv_to_rgb(h, min(1, sat * q.get("sat", 1.0)), min(1, v * q.get("value", 1.0)))
    lin = lambda x: x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4
    return tuple(lin(x) for x in c)


def apply_tint(objs, slot, quality, tier=0):
    mat_slot = {"body": "coat", "gloves": "gloves", "boots": "boots", "belt": "belt"}[slot]
    col = tint_colour(slot, tier, quality)
    for o in objs:
        if o.type != "MESH":
            continue
        for i, m in enumerate(o.data.materials):
            if m and m.name.split(".")[0] == mat_slot:
                nm = m.copy()
                nm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*col, 1.0)
                o.data.materials[i] = nm


def attach(arm, socket, glb):
    objs = A.import_any(glb)
    roots = [o for o in objs if o.parent is None]
    pb = arm.pose.bones[socket]
    # the gear is authored in the socket's frame as Godot sees it (blade +Y, back of hand +Z), and the glTF
    # import put Godot's Y-up back to Blender's Z-up, so the bone's own frame lines up after this turn
    fix = Matrix.Rotation(math.radians(90), 4, "X")
    for o in roots:
        o.matrix_world = arm.matrix_world @ pb.matrix @ fix.inverted() @ o.matrix_world
    return objs


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    out_dir = argv[0]
    sets = argv[1:] or ["bare"]
    os.makedirs(out_dir, exist_ok=True)
    for st in sets:
        A.reset()
        setup_render()
        arm, objs = load_hero(os.path.join(A.REPO, "assets/art/hero/leechwright.glb"))
        if st != "bare":
            for g in st.split(","):
                if "=" in g:
                    slot, q = g.split("=")
                    for sl in (["body", "gloves", "boots", "belt"] if slot == "all" else [slot]):
                        apply_tint(objs, sl, q)
                    continue
                sock = "socket_head" if g in ("wool_hood",) else "socket_hand_r"
                if g == "wool_hood":            # the helm replaces the hero's own hood (as in the game)
                    for o in objs:
                        if o.name.startswith("Hood"):
                            o.hide_render = True
                attach(arm, sock, os.path.join(A.REPO, "assets/art/gear", g + ".glb"))
        light("key", "AREA", (-2.5, -3.0, 3.5), 260, (1.0, 0.85, 0.7), 2.0)
        light("rim", "AREA", (2.5, 3.0, 2.8), 320, (0.6, 0.75, 1.0), 2.0)
        light("fill", "AREA", (3.0, -2.0, 1.2), 50, (0.7, 0.8, 1.0), 2.0)
        for k, (name, ang) in enumerate([("front", 0), ("left", 90), ("back", 180), ("right", 270)]):
            a = math.radians(ang)
            camera((math.sin(a) * 4.2, -math.cos(a) * 4.2, 1.3), (0, 0, 0.95), lens=50)
            bpy.context.scene.render.filepath = os.path.join(out_dir, "hero_%s_%d_%s.png" % (st.replace(",", "+"), k, name))
            bpy.ops.render.render(write_still=True)
