"""The builder's own Mixamo clips on the committed model, for a checkout without the art pipeline's private sources
(tools/setup_mixamo.sh runs it; headless Blender 5.3, never the game or its tests). Imports the committed model,
retargets each Mixamo FBX of its art config ("mixamo_clips", read from mixamo_dir or $RIMEBLOOD_MIXAMO /
$RIMEBLOOD_MIXAMO_SKARROW) onto it with the pipeline's own retarget, and exports the model with only those clips to
the git-ignored local path in assets/art/mixamo.json. In the game MixamoClips (systems/mixamo_clips.gd) takes the
clips from there, retargeted rest-aware, so bones Blender re-orients on import still drive the committed skeleton.
Usage: blender -b --factory-startup --python tools/art/build_mixamo_local.py -- hero|skarrow"""
import bpy, os, sys
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A

MODELS = {
    "hero": ("hero.json", "res://assets/art/hero/leechwright.glb", "RIMEBLOOD_MIXAMO"),
    "skarrow": ("skarrow.json", "res://assets/art/skarrow/skarrow.glb", "RIMEBLOOD_MIXAMO_SKARROW"),
}


def build(which):
    cfg_file, res_path, env = MODELS[which]
    cfg = A.load_json(cfg_file)
    spec = A.load_json(os.path.join(A.REPO, "assets", "art", "mixamo.json"))[res_path]
    A.reset()
    objs = A.import_any(os.path.join(A.REPO, res_path.replace("res://", "")))
    arm = A.armature_of(objs)
    # the importer lays the committed CC0 clips on NLA tracks: clear them so only the retarget drives the rig
    for o in objs:
        if o.animation_data:
            o.animation_data_clear()
    for act in list(bpy.data.actions):
        bpy.data.actions.remove(act)
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    done = A.mixamo_retarget(cfg, arm, env)
    if sorted(done) != sorted(spec["clips"]):
        raise SystemExit("pipeline: the Mixamo clips are not all downloaded (tools/setup_mixamo.sh --list)")
    for act in list(bpy.data.actions):
        if act.name not in done:
            bpy.data.actions.remove(act)
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    out = os.path.join(A.REPO, spec["local"].replace("res://", ""))
    A.export_glb(out, [o for o in objs if o.type in ("ARMATURE", "MESH")])
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not argv or argv[0] not in MODELS:
        raise SystemExit("usage: blender -b --factory-startup --python tools/art/build_mixamo_local.py -- hero|skarrow")
    print("pipeline: wrote", build(argv[0]))
    print("pipeline: done")
