"""Review frames (not shipped) for a creature .glb from build_creature.py: each clip at `n` evenly spaced times, a
three-quarter front view, Workbench (fast, no lights to tune: for judging shape and motion, not the night look).
One PNG per frame, <out_dir>/<clip>_<i>.png; tile them with `montage` for a sheet. Usage:
  blender -b --factory-startup --python "$PWD/tools/art/render_creature.py" -- <glb> <out_dir> [n=6] [clip ...]"""
import bpy, math, os, sys
from mathutils import Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    glb, out = argv[0], argv[1]
    n = 6
    only = []
    for a in argv[2:]:
        if a.startswith("n="):
            n = int(a[2:])
        else:
            only.append(a)
    A.reset()
    s = bpy.context.scene
    s.render.engine = "BLENDER_WORKBENCH"
    s.display.shading.light = "STUDIO"
    s.display.shading.color_type = "TEXTURE"
    s.render.resolution_x, s.render.resolution_y = 360, 420
    s.render.image_settings.file_format = "PNG"
    objs = A.import_any(glb)
    arm = A.armature_of(objs)
    cam_data = bpy.data.cameras.new("cam")
    cam_data.lens = 50
    cam = bpy.data.objects.new("cam", cam_data)
    s.collection.objects.link(cam)
    s.camera = cam
    target = Vector((0.0, 0.0, 0.85))
    cam.location = Vector((2.4, -3.6, 1.8))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    os.makedirs(out, exist_ok=True)
    for act in sorted(bpy.data.actions, key=lambda a: a.name):
        if only and act.name not in only:
            continue
        arm.animation_data.action = act
        f0, f1 = act.frame_range
        for i in range(n):
            f = f0 + (f1 - f0) * i / max(1, n - 1)
            s.frame_set(int(math.floor(f)), subframe=f - math.floor(f))
            s.render.filepath = os.path.join(out, "%s_%d.png" % (act.name, i))
            bpy.ops.render.render(write_still=True)
        print("render_creature: %s (%.2f s) x %d" % (act.name, (f1 - f0) / 30.0, n))


main()
