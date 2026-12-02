"""Runs the whole art pipeline in one Blender process and writes the manifest the tests compare against.
  blender -b --factory-startup --python tools/art/build.py -- [out_dir]      (tools/art/build.sh does this)
Steps: the hero (import, retarget, sockets, tint slots), the gear, the hound, the M4a ward banner prop, M4c's Skarrow,
the icons, M4e's Meshy props (build_ai_props.py, which writes its own assets/art/props/ai/manifest.json), C0's Meshy
creatures (build_creature.py, its own assets/art/creatures/manifest.json), then manifest.json."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A
import build_hero, build_gear, build_hound, build_banner, build_skarrow, render_icons, build_ai_props, build_creature


def manifest(out_dir):
    m = {"glb": {}, "icons": {}}
    for sub in ("hero", "gear", "hound", "props", "props/ai", "skarrow", "creatures"):
        d = os.path.join(out_dir, sub)
        if not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if f.endswith(".glb"):
                m["glb"][sub + "/" + f] = A.glb_manifest(os.path.join(d, f))
    with open(os.path.join(out_dir, "hero", "gait.json")) as f:
        m["gait"] = json.load(f)
    import struct
    d = os.path.join(out_dir, "icons")
    for f in sorted(os.listdir(d)):
        if f.endswith(".png"):
            with open(os.path.join(d, f), "rb") as fh:
                head = fh.read(24)
            w, h = struct.unpack(">II", head[16:24])
            m["icons"][f] = [w, h]
    return m


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = os.path.abspath(argv[0]) if argv else os.path.join(A.REPO, "assets", "art")
    print("pipeline: hero ->", build_hero.build(out_dir))
    for o in build_gear.build(out_dir):
        print("pipeline: gear ->", o)
    print("pipeline: hound ->", build_hound.build(out_dir))
    print("pipeline: prop ->", build_banner.build(out_dir))
    print("pipeline: skarrow ->", build_skarrow.build(out_dir))
    for o in render_icons.build(out_dir):
        print("pipeline: icon ->", o)
    for o in build_ai_props.build(out_dir):
        print("pipeline: ai prop ->", o)
    for o in build_creature.build(out_dir):
        print("pipeline: creature ->", o)
    with open(os.path.join(out_dir, "manifest.json"), "w") as f:
        json.dump(manifest(out_dir), f, indent=1, sort_keys=True)
        f.write("\n")
    print("pipeline: done ->", out_dir)
