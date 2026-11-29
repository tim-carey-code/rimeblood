"""M3 gear, modelled by script: the gutting lancet (the Leechwright's ritual lancet-blade, sheet 01), the skinning
knife, the hatchet (each in the right-hand socket's frame) and the wool hood (a helm on the head socket), plus
icon-only models for the armour bases (coat, mitten, boot, belt). Output: assets/art/gear/<base>.glb.
Icons are rendered from the same models by tools/art/render_icons.py."""
import bpy, bmesh, json, math, os, sys
from mathutils import Vector, Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A
import build_hero as H

CFG = A.load_json("gear.json")
COL = CFG["colors"]


class Builder:
    """One mesh, several materials: each add_* call tags its new faces with a material slot."""
    def __init__(self, mats):
        self.bm = bmesh.new()
        self.mats = mats
        self.slot = {m: i for i, m in enumerate(mats)}

    def _tag(self, before, mat):
        for f in self.bm.faces:
            if f not in before:
                f.material_index = self.slot[mat]

    def cyl(self, mat, r0, r1, z0, z1, seg=10, x=0.0, y=0.0, axis=None):
        before = set(self.bm.faces)
        res = bmesh.ops.create_cone(self.bm, cap_ends=True, segments=seg, radius1=r0, radius2=r1, depth=z1 - z0)
        m = Matrix.Translation((x, y, (z0 + z1) * 0.5))
        if axis is not None:
            m = axis @ m
        bmesh.ops.transform(self.bm, matrix=m, verts=res["verts"])
        self._tag(before, mat)

    def box(self, mat, size, at, rot=None):
        before = set(self.bm.faces)
        res = bmesh.ops.create_cube(self.bm, size=1.0)
        m = Matrix.Translation(at) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*size, 1.0))
        bmesh.ops.transform(self.bm, matrix=m, verts=res["verts"])
        self._tag(before, mat)

    def profile(self, mat, pts, thick, y=0.0):
        """A flat shape in the x-z plane, thick along y (a blade)."""
        before = set(self.bm.faces)
        vs = [self.bm.verts.new((x, y - thick * 0.5, z)) for x, z in pts]
        f = self.bm.faces.new(vs)
        ext = bmesh.ops.extrude_face_region(self.bm, geom=[f])
        nv = [g for g in ext["geom"] if isinstance(g, bmesh.types.BMVert)]
        bmesh.ops.translate(self.bm, vec=(0, thick, 0), verts=nv)
        self._tag(before, mat)

    def ellipsoid(self, mat, r, at, seg=16, rings=10, rot=None):
        before = set(self.bm.faces)
        res = bmesh.ops.create_uvsphere(self.bm, u_segments=seg, v_segments=rings, radius=1.0)
        m = Matrix.Translation(at) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((*r, 1.0))
        bmesh.ops.transform(self.bm, matrix=m, verts=res["verts"])
        self._tag(before, mat)

    def torus(self, mat, rx, ry, minor, z, minor_z=None, seg=32, mseg=8):
        before = set(self.bm.faces)
        minor_z = minor_z or minor
        rings = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            c = Vector((math.sin(a) * rx, -math.cos(a) * ry, z))
            n = Vector((math.sin(a) * ry, -math.cos(a) * rx, 0)).normalized()
            rings.append([self.bm.verts.new(c + n * math.cos(2 * math.pi * k / mseg) * minor
                                            + Vector((0, 0, math.sin(2 * math.pi * k / mseg) * minor_z))) for k in range(mseg)])
        for i in range(seg):
            for k in range(mseg):
                a, b = rings[i], rings[(i + 1) % seg]
                self.bm.faces.new((a[k], b[k], b[(k + 1) % mseg], a[(k + 1) % mseg]))
        self._tag(before, mat)

    def sheet(self, mat, bm2):
        """Merges another bmesh (from build_hero's parametric pieces) into this one."""
        before = set(self.bm.faces)
        me = bpy.data.meshes.new("tmp")
        bm2.to_mesh(me)
        bm2.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        self._tag(before, mat)

    def object(self, name, thickness=0.0):
        mats = [A.material(m, COL[m], rough=0.5 if "iron" in m else 0.85, metal=0.7 if "iron" in m else 0.0) for m in self.mats]
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        ob = A.new_mesh_object(name, self.bm, mats, None, thickness=thickness, smooth=False)
        return ob


# --- Weapons (grip at the origin; the blade +Z; the edge side +X; flat across Y) --------------------------------

def lancet():
    """The lancet-blade of sheet 01: a slender blade that curves to a hooked point, a notch near the hilt, a bone
    grip bound in dark cloth with a blood-dark stain."""
    b = Builder(["bone", "wrap", "iron", "dark_iron"])
    b.cyl("bone", 0.016, 0.014, -0.07, 0.06, seg=8)
    for z in (-0.04, -0.005, 0.03):
        b.cyl("wrap", 0.0175, 0.0175, z, z + 0.018, seg=8)
    b.cyl("dark_iron", 0.019, 0.019, -0.085, -0.07, seg=8)
    b.box("dark_iron", (0.05, 0.022, 0.014), (0.0, 0.0, 0.068))
    edge, spine = [], []
    n = 12
    for k in range(n + 1):
        t = k / n
        z = 0.075 + 0.25 * t
        bend = 0.05 * t ** 2.2                                 # curves towards the edge side
        w = 0.016 * (1.0 - t ** 1.6) + 0.002
        if 0.12 < t < 0.22:
            w *= 0.55                                          # the notch
        spine.append((bend - 0.012 * (1 - t), z))
        edge.append((bend + w, z))
    tip = (0.05 + 0.016, 0.075 + 0.25 + 0.025)                   # the hook
    b.profile("iron", spine + [tip] + list(reversed(edge)), 0.005)
    return b.object("gutting_lancet")


def knife():
    """A skinning knife: a short, broad, belly-curved blade, an iron bolster, a wooden grip."""
    b = Builder(["wood", "iron", "dark_iron"])
    b.cyl("wood", 0.015, 0.017, -0.06, 0.055, seg=8)
    b.cyl("dark_iron", 0.018, 0.016, 0.05, 0.07, seg=8)
    pts = []
    n = 10
    for k in range(n + 1):
        t = k / n
        pts.append((-0.010, 0.07 + 0.15 * t))
    belly = [(0.010 + 0.022 * math.sin(math.pi * min(1.0, (1 - t) * 0.9)) * (1 - t) ** 0.3, 0.07 + 0.15 * t) for t in [k / n for k in range(n, -1, -1)]]
    b.profile("iron", [(-0.010, 0.07)] + [(-0.010 + 0.004 * t, 0.07 + 0.16 * t) for t in (0.5, 1.0)] + [(0.004, 0.235)] + belly[1:], 0.006)
    return b.object("skinning_knife")


def hatchet():
    """A hatchet: a wooden haft held near its foot, a bearded iron head with the edge forward (+X), a small poll."""
    b = Builder(["wood", "iron", "dark_iron", "wrap"])
    b.cyl("wood", 0.017, 0.015, -0.09, 0.42, seg=8)
    b.cyl("wrap", 0.019, 0.019, -0.05, 0.05, seg=8)
    b.box("dark_iron", (0.05, 0.04, 0.07), (0.0, 0.0, 0.36))
    head = [(0.02, 0.33), (0.07, 0.31), (0.12, 0.25), (0.135, 0.27), (0.14, 0.36), (0.13, 0.42), (0.07, 0.40), (0.02, 0.395)]
    b.profile("iron", head, 0.014)
    b.box("dark_iron", (0.03, 0.03, 0.05), (-0.035, 0.0, 0.36))
    return b.object("hatchet")


# --- The helm (the head socket at the crown: up +Z, the face -Y) ----------------------------------------------------

def wool_hood(marks):
    """The Wool Hood: a thick hood of warm brown wool worn over (in place of) the hero's own hood, with a rolled
    collar on the shoulders. The face opening and the near-black inside are kept, so the mask still reads."""
    crown = Vector(marks["crown"])
    hc = Vector(marks["head_centre"]) - crown
    r = marks["head_radius"] + 0.022
    neck_z = marks["neck_z"] - crown.z
    peak = marks["top_z"] - crown.z + 0.17
    b = Builder(["wool", "hood_inner", "wool_dark"])
    b.sheet("wool", H.hood_bm(hc, hc.z - 0.005, peak, neck_z - 0.06, r, r + 0.06))
    ob = b.object("wool_hood", thickness=0.02)
    # the inner shell (solidify) takes hood_inner: faces facing the head
    me = ob.data
    for p in me.polygons:
        ctr = p.center
        to_c = (Vector((0, hc.y, ctr.z)) - ctr)
        if p.normal.dot(to_c) > 0 and to_c.length < r + 0.06:
            p.material_index = 1
    # the rolled collar
    c = Builder(["wool_dark"])
    c.torus("wool_dark", r + 0.045, r + 0.055, 0.028, neck_z - 0.04, minor_z=0.02, seg=36, mseg=8)
    col = c.object("collar")
    for m in col.data.materials:
        pass
    join(ob, [col])
    return ob


def join(target, others):
    with bpy.context.temp_override(active_object=target, selected_editable_objects=[target] + others,
                                   selected_objects=[target] + others):
        bpy.ops.object.join()


# --- Icon-only models (never in the game as meshes) ----------------------------------------------------------------

def coat():
    """The Quilted Coat laid flat: a body with a flared skirt, sleeves hanging at the sides, a collar and a belt."""
    b = Builder(["wool", "leather", "dark_iron", "wool_dark"])
    b.cyl("wool", 0.12, 0.14, 0.0, 0.40, seg=16)
    b.cyl("wool", 0.14, 0.25, -0.48, 0.0, seg=16)
    for s in (1, -1):
        rot = Matrix.Rotation(s * 0.35, 4, "Y")
        b.cyl("wool", 0.055, 0.045, -0.36, 0.0, seg=10, axis=Matrix.Translation((s * 0.17, 0, 0.38)) @ rot)
    b.cyl("leather", 0.15, 0.15, -0.03, 0.03, seg=16)
    b.box("dark_iron", (0.05, 0.04, 0.05), (0, -0.15, 0.0))
    b.cyl("wool_dark", 0.13, 0.09, 0.40, 0.48, seg=16)
    for z in (0.3, 0.18, -0.15, -0.3):
        b.box("dark_iron", (0.015, 0.02, 0.015), (0.0, -0.135 - (0.0 if z > 0 else 0.03 * (-z)), z))
    return b.object("coat")


def mitten():
    b = Builder(["leather", "wool"])
    b.ellipsoid("leather", (0.07, 0.035, 0.10), (0, 0, 0.08))
    b.ellipsoid("leather", (0.022, 0.022, 0.05), (-0.07, 0, 0.06), rot=Matrix.Rotation(0.6, 4, "Y"))
    b.cyl("wool", 0.062, 0.07, -0.06, 0.0, seg=14)
    return b.object("mitten")


def boot():
    b = Builder(["leather", "fur", "dark_iron"])
    b.cyl("leather", 0.055, 0.06, 0.0, 0.22, seg=14)
    b.ellipsoid("leather", (0.06, 0.13, 0.05), (0, -0.06, 0.02))
    b.cyl("fur", 0.07, 0.072, 0.20, 0.26, seg=14)
    b.box("dark_iron", (0.12, 0.24, 0.015), (0, -0.05, -0.025))
    return b.object("boot")


def belt():
    b = Builder(["leather", "iron", "wrap"])
    b.torus("leather", 0.16, 0.10, 0.006, 0.0, minor_z=0.03, seg=32, mseg=6)
    b.box("iron", (0.06, 0.012, 0.06), (0.0, -0.105, 0.0))
    b.box("wrap", (0.07, 0.045, 0.08), (0.10, -0.08, -0.03), rot=Matrix.Rotation(0.5, 4, "Z"))
    return b.object("belt")


MODELS = {"lancet": lancet, "knife": knife, "hatchet": hatchet, "coat": coat, "mitten": mitten, "boot": boot, "belt": belt}


def make(model, marks):
    return wool_hood(marks) if model == "wool_hood" else MODELS[model]()


def build(out_dir):
    with open(os.path.join(out_dir, "hero", "landmarks.json")) as f:
        marks = json.load(f)
    outs = []
    for base, it in CFG["items"].items():
        A.reset()
        ob = make(it["model"], marks)
        ob.name = "Item_" + base
        out = os.path.join(out_dir, "gear", base + ".glb")
        A.export_glb(out, [ob], animations=False)
        outs.append(out)
    return outs


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out_dir = argv[0] if argv else os.path.join(A.REPO, "assets", "art")
    for o in build(out_dir):
        print("wrote", o)
