#!/usr/bin/env python3
"""The pipeline script test's comparison (no Blender): a rebuild's manifest against the committed one. Prints
PASS/FAIL lines and exits with the failure count. Also checks that the committed manifest describes the committed
.glb files (so nobody edits an output by hand and forgets the manifest).
  python3 tools/art/compare_manifest.py <rebuilt_dir> [committed_dir]"""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

fails = 0


def check(ok, what):
    global fails
    print(("PASS " if ok else "FAIL ") + what)
    if not ok:
        fails += 1


def glb_manifest(path):
    # the same reader as artlib.glb_manifest, without importing bpy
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
    acc = gl.get("accessors", [])
    anims = {}
    for a in gl.get("animations", []):
        anims[a["name"]] = round(max(acc[s["input"]]["max"][0] for s in a["samplers"]), 3)
    return {"joints": joints, "meshes": meshes, "animations": anims}


def main():
    new_dir = sys.argv[1]
    old_dir = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), "..", "..", "assets", "art")
    old = json.load(open(os.path.join(old_dir, "manifest.json")))
    new = json.load(open(os.path.join(new_dir, "manifest.json")))
    for name, o in old["glb"].items():
        check(glb_manifest(os.path.join(old_dir, name)) == o, "%s: the committed file matches the committed manifest" % name)
        n = new["glb"].get(name)
        check(n is not None, "%s: the rebuild wrote it" % name)
        if n is None:
            continue
        check(n["joints"] == o["joints"], "%s: the same %d bones, in order (sockets included: %s)" % (
            name, len(o["joints"]), ", ".join(j for j in o["joints"] if j.startswith("socket_")) or "none"))
        check(n["meshes"] == o["meshes"], "%s: the same meshes and material slots (%s)" % (
            name, "; ".join("%s: %s" % (k, ",".join(v)) for k, v in sorted(o["meshes"].items()))))
        same_clips = sorted(n["animations"]) == sorted(o["animations"])
        check(same_clips, "%s: the same clips (%s)" % (name, ", ".join(sorted(o["animations"])) or "none"))
        if same_clips:
            check(all(abs(n["animations"][k] - o["animations"][k]) < 0.002 for k in o["animations"]),
                  "%s: the same clip lengths" % name)
    og, ng = old.get("gait", {}), new.get("gait", {})
    check(json.load(open(os.path.join(old_dir, "hero", "gait.json"))) == og, "hero/gait.json: the committed file matches the committed manifest")
    for clip, o in og.items():
        n = ng.get(clip, {})
        op = [(p["foot"], p["t"]) for p in o["plants"]]
        np_ = [(p["foot"], p["t"]) for p in n.get("plants", [])]
        same = len(op) == len(np_) and all(a[0] == b[0] and abs(a[1] - b[1]) < 1.0 / 30.0 for a, b in zip(op, np_))
        check(same, "gait %s: the same foot plants within a frame (%s)" % (clip, ", ".join("%s %.3f s" % p for p in op)))
        check(abs(n.get("ground_speed", 0) - o["ground_speed"]) < 0.01, "gait %s: the same ground speed (%.2f m/s)" % (clip, o["ground_speed"]))
    check(sorted(new["glb"]) == sorted(old["glb"]), "the rebuild wrote no extra or missing .glb (%d)" % len(old["glb"]))
    check(new["icons"] == old["icons"], "the same icons at the same pixel sizes (%s)" % ", ".join(
        "%s %dx%d" % (k, v[0], v[1]) for k, v in sorted(old["icons"].items())))
    for k in old["icons"]:
        check(os.path.exists(os.path.join(old_dir, "icons", k)), "icon %s is committed" % k)
    # M4e's Meshy props (build_ai_props.py): the rebuild reproduces each prop's triangles, size, collider and slots, and
    # every prop stays inside its budget (plan section 5.3: under 5k for a prop, 15k for a landmark).
    ai_rel = os.path.join("props", "ai", "manifest.json")
    if os.path.exists(os.path.join(old_dir, ai_rel)):
        oa = json.load(open(os.path.join(old_dir, ai_rel)))
        na_path = os.path.join(new_dir, ai_rel)
        na = json.load(open(na_path)) if os.path.exists(na_path) else {}
        check(sorted(na) == sorted(oa), "the rebuild wrote every Meshy prop (%s)" % ", ".join(sorted(oa)))
        for pid, o in sorted(oa.items()):
            n = na.get(pid, {})
            keys = ("source_sha256", "tris", "size_m", "collider", "slots", "texture")
            check(all(n.get(k) == o[k] for k in keys), "Meshy prop %s: the same triangles (%d), size %s m, collider (%s) and slots (%s)" % (
                pid, o["tris"], "x".join("%.2f" % v for v in o["size_m"]), o["collider"]["shape"], ", ".join(o["slots"])))
            check(o["tris"] < o["budget"], "Meshy prop %s: %d triangles, inside its %s budget of %d" % (pid, o["tris"], o["kind"], o["budget"]))
            for f in (pid + ".glb", o["texture"]["file"]):
                check(os.path.exists(os.path.join(old_dir, "props", "ai", f)), "Meshy prop %s: %s is committed" % (pid, f))
    # C0's Meshy creatures (build_creature.py): the same triangles, vertices, bones, clips and walk speeds, inside the
    # monster budget (docs/C0_RESULTS.md: 6,000 triangles for a trash monster).
    cr_rel = os.path.join("creatures", "manifest.json")
    if os.path.exists(os.path.join(old_dir, cr_rel)):
        oc = json.load(open(os.path.join(old_dir, cr_rel)))
        nc_path = os.path.join(new_dir, cr_rel)
        nc = json.load(open(nc_path)) if os.path.exists(nc_path) else {}
        check(sorted(nc) == sorted(oc), "the rebuild wrote every Meshy creature (%s)" % ", ".join(sorted(oc)))
        for cid, o in sorted(oc.items()):
            n = nc.get(cid, {})
            keys = ("source_sha256", "tris", "vertices", "bones", "clips", "texture", "ground_speed")
            check(all(n.get(k) == o[k] for k in keys), "Meshy creature %s: the same %d triangles, %d bones and clips (%s)" % (
                cid, o["tris"], o["bones"], ", ".join(o["clips"])))
            check(o["tris"] <= o["budget"], "Meshy creature %s: %d triangles, inside its budget of %d" % (cid, o["tris"], o["budget"]))
            check(os.path.exists(os.path.join(old_dir, "creatures", cid + ".glb")), "Meshy creature %s: its glb is committed" % cid)
    print("compare_manifest: %d failed" % fails)
    sys.exit(fails)


if __name__ == "__main__":
    main()
