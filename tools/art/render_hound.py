"""Evidence renders (not shipped): one frame of each Sledge-Hound clip from the exported .glb, with the hero beside
it for scale, in Blender's background mode (Cycles, CPU). Usage:
  blender -b --factory-startup --python tools/art/render_hound.py -- <out_dir> [clip:seconds ...]"""
import bpy, math, os, sys
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A
import render_views as R

DEFAULT = ["idle:1.0", "run:0.2", "walk:0.4", "bite:0.45", "hit:0.25", "death:0.85", "pounce:0.35"]

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    out_dir = argv[0]
    os.makedirs(out_dir, exist_ok=True)
    for spec in (argv[1:] or DEFAULT):
        clip, t = spec.split(":")
        A.reset()
        R.setup_render(res=(960, 640), samples=24)
        objs = A.import_any(os.path.join(A.REPO, "assets/art/hound/sledge_hound.glb"))
        arm = A.armature_of(objs)
        act = bpy.data.actions.get(clip)
        arm.animation_data_create()
        arm.animation_data.action = act
        if act.slots:
            arm.animation_data.action_slot = act.slots[0]
        bpy.context.scene.frame_set(int(round(float(t) * 30)))
        hero, hobjs = R.load_hero(os.path.join(A.REPO, "assets/art/hero/leechwright.glb"))
        for o in hobjs:
            if o.parent is None:
                o.location = (2.2, -1.2, 0)
                o.rotation_euler = (0, 0, math.radians(200))
        R.light("key", "AREA", (-4, -5, 5), 900, (1.0, 0.85, 0.7), 3.0)
        R.light("rim", "AREA", (4, 5, 4), 900, (0.6, 0.75, 1.0), 3.0)
        R.light("fill", "AREA", (5, -4, 1.5), 150, (0.7, 0.8, 1.0), 3.0)
        R.camera((-7.5, -7.5, 3.2), (0, -0.4, 1.2), lens=40)
        bpy.context.scene.render.filepath = os.path.join(out_dir, "hound_%s.png" % clip)
        bpy.ops.render.render(write_still=True)
