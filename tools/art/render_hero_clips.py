"""Evidence renders (not shipped; M4b): frames of the hero's clips from an exported .glb, for the owner's by-eye review of
the retargeted Mixamo clips, in Blender's background mode (Cycles, CPU). Usage:
  blender -b --factory-startup --python "$PWD/tools/art/render_hero_clips.py" -- <out_dir> [<hero.glb>] [clip ...]
Each clip is shown at 20%, 50% and 80% of its length, from the front-left, one PNG per frame."""
import bpy, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A
import render_views as R

CLIPS = ["burst", "ground", "raise", "buff", "dodge", "drink", "hit_heavy", "idle_hurt"]

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    out_dir = argv[0]
    glb = argv[1] if len(argv) > 1 and argv[1].endswith(".glb") else os.path.join(A.REPO, "assets/art/hero/leechwright.glb")
    clips = [a for a in argv[1:] if not a.endswith(".glb")] or CLIPS
    os.makedirs(out_dir, exist_ok=True)
    for clip in clips:
        for k in (0.2, 0.5, 0.8):
            A.reset()
            R.setup_render(res=(480, 600), samples=12)
            arm, objs = R.load_hero(glb, clip, 0.0)
            act = bpy.data.actions.get(clip)
            length = (act.frame_range[1] - act.frame_range[0]) / 30.0
            bpy.context.scene.frame_set(int(round(k * length * 30)))
            R.light("key", "AREA", (-3, -4, 4), 600, (1.0, 0.85, 0.7), 2.0)
            R.light("rim", "AREA", (3, 4, 3), 500, (0.6, 0.75, 1.0), 2.0)
            R.camera((-3.2, -4.2, 1.6), (0, 0, 0.95), lens=40)
            bpy.context.scene.render.filepath = os.path.join(out_dir, "hero_%s_%02d.png" % (clip, int(k * 100)))
            bpy.ops.render.render(write_still=True)
    print("render_hero_clips: done ->", out_dir)
