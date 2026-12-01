"""M4e K1 (roadmap M4E_REGION1_PLAN.md, owner override of D5): the Rimeblood environment kit's sample set, for the owner's
art review before the full kit (K2). Modelled here, by script, to concept sheet 03 and ART_DIRECTION.md (three tones:
cold blue-grey for snow, rock and shadow; warm orange for firelight only; no red in props): stylised, chunky silhouettes
that read from the fixed high camera, snow lying on every upward face. No third-party mesh, no AI-made geometry.

Outputs (assets/art/kit/k1/): longhouse.glb, palisade.glb, frozen_pine.glb, rock_a.glb, rock_b.glb, rock_c.glb,
ruin_wall.glb. Material slots (the game may re-tint them): kit_wood, kit_wood_dark, kit_stone, kit_rock, kit_snow,
kit_needles, kit_window (warm, emissive), kit_ice. Deterministic: seeded.

    blender -b --factory-startup --python tools/art/build_kit_k1.py -- <repo>/assets/art
"""
import bpy, bmesh, math, os, random, sys
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A

# The palette (linear colours; the game's night look grades them): cold blue-greys, a dark wood, one warm window.
COL = {
    "kit_wood": (0.105, 0.075, 0.058),
    "kit_wood_dark": (0.055, 0.04, 0.034),
    "kit_stone": (0.085, 0.092, 0.11),
    "kit_rock": (0.035, 0.04, 0.05),
    "kit_snow": (0.62, 0.67, 0.75),
    "kit_needles": (0.018, 0.034, 0.036),
    "kit_ice": (0.34, 0.45, 0.58),
}


def mats():
    out = {k: A.material(k, v, rough=0.9 if k != "kit_ice" else 0.2) for k, v in COL.items()}
    out["kit_window"] = A.material("kit_window", (0.9, 0.42, 0.12), rough=0.6, emission=(1.0, 0.45, 0.12, 2.5))
    return out


def slot_index(names, name):
    return names.index(name)


# --- bmesh helpers --------------------------------------------------------------------------------------------------

def box(bm, centre, size, rot_z=0.0, mat=0):
    res = bmesh.ops.create_cube(bm, size=1.0)
    m = Matrix.Translation(centre) @ Matrix.Rotation(rot_z, 4, "Z") @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    bmesh.ops.transform(bm, matrix=m, verts=res["verts"])
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat
    return res["verts"]


def cyl(bm, a, b, r1, r2=None, seg=7, mat=0):
    r2 = r1 if r2 is None else r2
    d = Vector(b) - Vector(a)
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=d.length)
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_matrix().to_4x4()
    bmesh.ops.transform(bm, matrix=Matrix.Translation((Vector(a) + Vector(b)) * 0.5) @ rot, verts=res["verts"])
    for f in {f for v in res["verts"] for f in v.link_faces}:
        f.material_index = mat
    return res["verts"]


def snow_on_top(bm, snow, threshold=0.55):
    """Every face that looks up enough takes the snow material (snow lies on it)."""
    for f in bm.faces:
        if f.normal.z > threshold:
            f.material_index = snow


def obj(name, bm, mat_list, smooth=False):
    bm.normal_update()
    return A.new_mesh_object(name, bm, mat_list, smooth=smooth)


# --- The pieces -----------------------------------------------------------------------------------------------------

def longhouse(M):
    """A longhouse of sheet 03: log walls on a stone footing, a steep roof deep in snow, a stone chimney, a dark door
    and two small warm windows (the frame's orange). 10 x 6 m, ridge about 7 m."""
    names = ["kit_wood", "kit_wood_dark", "kit_stone", "kit_snow", "kit_window"]
    W, D, H = 10.0, 6.0, 2.6
    bm = bmesh.new()
    rnd = random.Random(301)
    # Stone footing.
    box(bm, (0, 0, 0.18), (W + 0.5, D + 0.5, 0.36), mat=2)
    # Log courses: long sides and short ends, ends crossing at the corners.
    r = 0.17
    z = 0.36 + r
    while z < H:
        for sy in (-1, 1):
            cyl(bm, (-W * 0.5 - 0.35, sy * D * 0.5, z), (W * 0.5 + 0.35, sy * D * 0.5, z), r, r * 0.95, seg=7, mat=0)
        for sx in (-1, 1):
            cyl(bm, (sx * W * 0.5, -D * 0.5 - 0.35, z + r), (sx * W * 0.5, D * 0.5 + 0.35, z + r), r * 0.95, r, seg=7, mat=0)
        z += 2 * r * 0.92
    # Gables: stacked logs shortening to the ridge.
    ridge = H + 3.9
    zz = H
    while zz < ridge - 0.3:
        t = (zz - H) / (ridge - H)
        half = D * 0.5 * (1.0 - t)
        for sx in (-1, 1):
            cyl(bm, (sx * W * 0.5, -half, zz), (sx * W * 0.5, half, zz), r * 0.9, seg=7, mat=1)
        zz += 2 * r * 0.9
    # Roof: dark planks (with barge boards at the gables) under a deep, lumpy snow layer that stops short of the eaves,
    # sags over them, and drips icicles (sheet 03's roofs).
    names.append("kit_ice")
    pitch = math.atan2(ridge - H, D * 0.5)
    slope = math.hypot(ridge - H, D * 0.5) + 0.9
    for sy in (-1, 1):
        rot = Matrix.Rotation(-sy * pitch, 4, "X")
        n = rot @ Vector((0, 0, 1))
        down = rot @ Vector((0, sy, 0))                  # along the slope, ridge to eave
        ridge_pt = Vector((0, 0, ridge + 0.05))
        c = ridge_pt + down * (slope * 0.5)
        res = bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.transform(bm, matrix=Matrix.Translation(c) @ rot @ Matrix.Diagonal((W + 1.4, slope, 0.16, 1.0)), verts=res["verts"])
        for f in {f for v in res["verts"] for f in v.link_faces}:
            f.material_index = 1
        for sx in (-1, 1):                               # barge boards
            a = ridge_pt + Vector((sx * (W * 0.5 + 0.72), 0, 0.12))
            cyl(bm, a, a + down * slope, 0.09, seg=5, mat=1)
        # The snow: a grid over the slope, lifted 0.1-0.4 m in soft lumps, ending 0.35 m short of the eave and
        # sagging over it.
        nx, ns = 22, 7
        grid = []
        for j in range(ns + 1):
            t = j / ns
            row = []
            for i in range(nx + 1):
                u = i / nx
                x = (u - 0.5) * (W + 1.1)
                lump = 0.16 + 0.12 * math.sin(u * 13.0 + sy) * math.sin(t * 5.0 + u * 3.0) + rnd.uniform(0.0, 0.08)
                sag = 0.22 * max(0.0, t - 0.8) / 0.2
                p = ridge_pt + Vector((x, 0, 0)) + down * (t * (slope - 0.35)) + n * (0.08 + lump - sag)
                row.append(bm.verts.new(p))
            grid.append(row)
        for j in range(ns):
            for i in range(nx):
                q = (grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i])
                f = bm.faces.new(q if sy > 0 else tuple(reversed(q)))
                f.material_index = 3
        # Icicles along the eave.
        eave = ridge_pt + down * slope + n * 0.02
        k = -W * 0.5 - 0.5
        while k < W * 0.5 + 0.5:
            top = eave + Vector((k, 0, 0))
            cyl(bm, top, top + Vector((0, 0, -rnd.uniform(0.15, 0.65))), 0.05, 0.004, seg=4, mat=5)
            k += rnd.uniform(0.25, 0.55)
    cyl(bm, (-W * 0.5 - 0.7, 0, ridge + 0.25), (W * 0.5 + 0.7, 0, ridge + 0.25), 0.2, seg=8, mat=3)
    # Chimney (stone) with a snow cap.
    box(bm, (W * 0.28, D * 0.18, ridge - 0.2), (0.9, 0.9, 2.4), mat=2)
    box(bm, (W * 0.28, D * 0.18, ridge + 1.05), (1.05, 1.05, 0.18), mat=3)
    # Door (dark, deep-set) and two small warm windows on the front (-y).
    box(bm, (-W * 0.18, -D * 0.5 - 0.12, 1.15), (1.1, 0.14, 1.9), mat=1)
    for x in (W * 0.12, W * 0.34):
        box(bm, (x, -D * 0.5 - 0.1, 1.55), (0.55, 0.12, 0.5), mat=4)
        box(bm, (x, -D * 0.5 - 0.16, 1.24), (0.75, 0.2, 0.1), mat=3)       # snow on the sill
    # A drift against the front wall and a few logs by the door.
    for i in range(5):
        cyl(bm, (-W * 0.42 + i * 0.05, -D * 0.5 - 0.7 - i * 0.03, 0.12 + i * 0.22), (-W * 0.42 + 1.6, -D * 0.5 - 0.75, 0.12 + i * 0.22), 0.11, seg=6, mat=0)
    return obj("Longhouse", bm, [M[n] for n in names])


def palisade(M):
    """A palisade run: nine sharpened stakes, lashed to two rails, each tip capped with snow; 8 m long."""
    names = ["kit_wood", "kit_wood_dark", "kit_snow"]
    bm = bmesh.new()
    rnd = random.Random(302)
    n = 9
    for i in range(n):
        x = -4.0 + i * 1.0 + rnd.uniform(-0.06, 0.06)
        h = rnd.uniform(3.0, 3.6)
        lean = rnd.uniform(-0.06, 0.06)
        r = rnd.uniform(0.2, 0.26)
        top = (x + lean, 0, h)
        cyl(bm, (x, 0, -0.3), top, r, r * 0.9, seg=7, mat=0)
        cyl(bm, top, (x + lean * 1.1, 0, h + 0.75), r * 0.9, 0.02, seg=7, mat=1)
        cyl(bm, (x + lean, 0, h + 0.05), (x + lean, 0, h + 0.28), r * 0.95, r * 0.55, seg=7, mat=2)  # snow on the cut
    for z in (1.1, 2.4):
        cyl(bm, (-4.4, 0.3, z), (4.4, 0.3, z), 0.1, seg=6, mat=1)
    # A low drift along its foot.
    for i in range(6):
        res = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        bmesh.ops.transform(bm, matrix=Matrix.Translation((-3.5 + i * 1.4, -0.5, 0.0)) @ Matrix.Diagonal((1.1, 0.7, 0.35, 1.0)), verts=res["verts"])
        for f in {f for v in res["verts"] for f in v.link_faces}:
            f.material_index = 2
    return obj("Palisade", bm, [M[n] for n in names])


def frozen_pine(M):
    """A frozen black pine: a dark trunk and seven drooping tiers of needles, each with a ragged star-shaped edge and a
    cap of snow on its upper face (sheet 03's left side). About 9 m."""
    names = ["kit_wood_dark", "kit_needles", "kit_snow"]
    bm = bmesh.new()
    rnd = random.Random(303)
    cyl(bm, (0, 0, -0.2), (0, 0, 8.6), 0.26, 0.06, seg=7, mat=0)
    tiers = 7
    for t in range(tiers):
        k = t / (tiers - 1)
        z = 1.3 + k * 6.6
        rad = 2.5 * (1.0 - k) + 0.45
        droop = 0.9 * (1.0 - k) + 0.25
        pts = 14
        top = bm.verts.new((0, 0, z + 0.55))
        rim = []
        for i in range(pts):
            a = math.tau * i / pts + rnd.uniform(-0.08, 0.08) + t * 0.37
            rr = rad * (1.0 if i % 2 == 0 else 0.62) * rnd.uniform(0.9, 1.08)
            rim.append(bm.verts.new((math.cos(a) * rr, math.sin(a) * rr, z - droop * (rr / rad))))
        under = bm.verts.new((0, 0, z - droop * 0.55))
        for i in range(pts):
            a, b = rim[i], rim[(i + 1) % pts]
            f = bm.faces.new((top, a, b))
            f.material_index = 1
            g = bm.faces.new((under, b, a))
            g.material_index = 1
        # Snow: a thinner star sitting on the tier's upper face, shrunk towards the trunk.
        stop = bm.verts.new((0, 0, z + 0.6))
        srim = []
        for i in range(pts):
            v = rim[i].co
            s = 0.78 if i % 2 == 0 else 0.86
            srim.append(bm.verts.new((v.x * s, v.y * s, v.z * s + (z + 0.62) * (1 - s) + 0.07)))
        for i in range(pts):
            f = bm.faces.new((stop, srim[i], srim[(i + 1) % pts]))
            f.material_index = 2
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
    return obj("FrozenPine", bm, [M[n] for n in names])


def rock(M, seed, size, name):
    """A black rock: a lumpy, faceted block (flat-shaded, low-poly facets as ART_DIRECTION asks of ice), flat underneath,
    snow on every face that looks up."""
    names = ["kit_rock", "kit_snow"]
    bm = bmesh.new()
    rnd = random.Random(seed)
    res = bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1.0)
    # Broad lumps (a few random planes cut the sphere's bulges back) rather than per-vertex noise.
    cuts = [(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 1))).normalized(), rnd.uniform(0.62, 0.9)) for i in range(9)]
    for v in res["verts"]:
        p = v.co.normalized() * rnd.uniform(0.96, 1.04)
        for n, d in cuts:
            over = p.dot(n) - d
            if over > 0.0:
                p -= n * over
        v.co = p
    bmesh.ops.transform(bm, matrix=Matrix.Diagonal((size[0], size[1], size[2], 1.0)), verts=bm.verts)
    # Faceted: merge into broad planes by collapsing a share of the edges.
    edges = [e for e in bm.edges]
    rnd.shuffle(edges)
    bmesh.ops.collapse(bm, edges=edges[: len(edges) // 10])
    for v in bm.verts:
        if v.co.z < 0.0:
            v.co.z *= 0.25                  # sits flat, sunk a little into the snow
    bm.normal_update()
    snow_on_top(bm, 1, 0.62)
    return obj(name, bm, [M[n] for n in names])


def ruin_wall(M):
    """A ruined wall of the villages that died (sheet 09): dry-stone courses along 6 m, broken down towards one end,
    a fallen block, snow on every top."""
    names = ["kit_stone", "kit_snow"]
    bm = bmesh.new()
    rnd = random.Random(305)
    L = 6.0
    courses = 7
    for c in range(courses):
        z = 0.22 + c * 0.42
        reach = L * (1.0 - 0.11 * c) - rnd.uniform(0.0, 0.6) if c > 1 else L
        x = -L * 0.5 + (0.35 if c % 2 else 0.0)
        while x < -L * 0.5 + reach - 0.3:
            w = rnd.uniform(0.6, 1.1)
            box(bm, (x + w * 0.5, rnd.uniform(-0.05, 0.05), z), (w - 0.05, 0.75 + rnd.uniform(-0.08, 0.08), 0.4), rot_z=rnd.uniform(-0.05, 0.05), mat=0)
            x += w
    for i in range(4):
        box(bm, (L * 0.2 + i * 0.7, -1.0 - rnd.uniform(0, 0.6), 0.18), (0.8, 0.6, 0.36), rot_z=rnd.uniform(0, 1.2), mat=0)
    bm.normal_update()
    snow_on_top(bm, 1, 0.8)
    return obj("RuinWall", bm, [M[n] for n in names])


def build(out_dir):
    A.reset()
    M = mats()
    kit = os.path.join(out_dir, "kit", "k1")
    out = []
    for name, ob in [("longhouse", longhouse(M)), ("palisade", palisade(M)), ("frozen_pine", frozen_pine(M)),
                     ("rock_a", rock(M, 311, (1.6, 1.2, 1.0), "RockA")), ("rock_b", rock(M, 312, (2.4, 1.6, 1.5), "RockB")),
                     ("rock_c", rock(M, 313, (1.0, 0.9, 1.7), "RockC")), ("ruin_wall", ruin_wall(M))]:
        path = os.path.join(kit, name + ".glb")
        A.export_glb(path, [ob], animations=False)
        out.append(path)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        print("build_kit_k1: %s: %d triangles -> %s" % (name, tris, path))
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    build(argv[0] if argv else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "art"))
