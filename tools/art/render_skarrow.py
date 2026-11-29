"""Evidence renders (not shipped; M4c): frames of Skarrow's retargeted Mixamo clips from the exported .glb, for the owner's
by-eye review, in Blender's background mode (Cycles, CPU). Usage:
  blender -b --factory-startup --python "$PWD/tools/art/render_skarrow.py" -- <out_dir> [<skarrow.glb>] [clip ...]
Each clip at 20%, 50% and 80% of its length, from the front-left, one PNG per frame. `belly` renders the idle with the
belly bone scaled 1.5x (the Belly Roar's swell, which the game drives)."""
import bpy, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A
import render_views as R

CLIPS = ["idle", "walk", "run", "swipe", "slam", "throw", "roar", "feast", "hit", "death", "grab"]

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    out_dir = argv[0]
    glb = argv[1] if len(argv) > 1 and argv[1].endswith(".glb") else os.path.join(A.REPO, "assets/art/skarrow/skarrow.glb")
    clips = [a for a in argv[1:] if not a.endswith(".glb")] or CLIPS + ["belly"]
    os.makedirs(out_dir, exist_ok=True)
    for clip in clips:
        swell = clip == "belly"
        name = "idle" if swell else clip
        for k in ((0.5,) if swell else (0.2, 0.5, 0.8)):
            A.reset()
            R.setup_render(res=(480, 600), samples=12)
            arm, objs = R.load_hero(glb, name, 0.0)
            act = bpy.data.actions.get(name)
            length = (act.frame_range[1] - act.frame_range[0]) / 30.0
            bpy.context.scene.frame_set(int(round(k * length * 30)))
            if swell:
                # the export samples every bone, the belly too: drop its keys so the scale holds (the game does the same)
                bags = [act] if hasattr(act, "fcurves") else [cb for l in act.layers for st in l.strips for cb in st.channelbags]
                for bag in bags:
                    for fc in [f for f in bag.fcurves if '"belly"' in f.data_path]:
                        bag.fcurves.remove(fc)
                arm.pose.bones["belly"].scale = (1.5, 1.5, 1.5)
                bpy.context.view_layer.update()
            R.light("key", "AREA", (-3, -4, 4), 600, (1.0, 0.85, 0.7), 2.0)
            R.light("rim", "AREA", (3, 4, 3), 500, (0.6, 0.75, 1.0), 2.0)
            R.camera((-3.4, -4.4, 1.5), (0, 0, 0.9), lens=36)
            bpy.context.scene.render.filepath = os.path.join(out_dir, "skarrow_%s_%02d.png" % (clip, int(k * 100)))
            bpy.ops.render.render(write_still=True)
    print("render_skarrow: done ->", out_dir)
