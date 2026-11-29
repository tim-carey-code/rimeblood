"""M4a: the one AI test prop (owner, plan question #28): a ward banner for Saltwick Hold. The mesh is modelled here, by
script: a pole, a cross-bar and the cloth hanging from it, a gently waved sheet with a UVMap over its whole face. The
cloth's picture is the AI-made texture (assets/art/ai/ward_banner.png, logged in assets/AI_ASSETS.md), laid on in the game
with an alpha cut so its torn hem stays torn; the .glb carries no image. Output: assets/art/props/ward_banner.glb
(material slots: banner_wood, banner_cloth). No third-party mesh."""
import bpy, bmesh, math, os, sys
from mathutils import Matrix
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import artlib as A

POLE_H = 3.4
CLOTH_W = 1.15
CLOTH_H = CLOTH_W * 977.0 / 512.0     # the texture's aspect
BAR_Z = POLE_H - 0.25


def cloth_bm():
    bm = bmesh.new()
    nx, nz = 10, 18
    uv = bm.loops.layers.uv.new("UVMap")
    grid = []
    for j in range(nz + 1):
        row = []
        for i in range(nx + 1):
            u = i / nx
            t = j / nz                                   # 0 at the bar, 1 at the hem
            x = (u - 0.5) * CLOTH_W
            y = 0.05 * math.sin(u * math.pi * 3.0) * (0.3 + t) + 0.04 * t * t   # a soft wave, hanging a little back
            z = BAR_Z - 0.04 - t * CLOTH_H
            row.append((bm.verts.new((x, y, z)), (u, 1.0 - t)))
        grid.append(row)
    for j in range(nz):
        for i in range(nx):
            q = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]]
            f = bm.faces.new([p[0] for p in q])
            for lp, p in zip(f.loops, q):
                lp[uv].uv = p[1]
    return bm


def wood_bm():
    bm = bmesh.new()
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=0.055, radius2=0.045, depth=POLE_H)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((0, 0.06, POLE_H * 0.5)), verts=res["verts"])
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.035, radius2=0.035, depth=CLOTH_W + 0.3)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((0, 0.02, BAR_Z)) @ Matrix.Rotation(math.pi * 0.5, 4, "Y"), verts=res["verts"])
    return bm


def build(out_dir):
    A.reset()
    wood = A.material("banner_wood", (0.22, 0.15, 0.10), rough=0.9)
    cloth = A.material("banner_cloth", (0.85, 0.8, 0.7), rough=0.95)
    pole = A.new_mesh_object("BannerPole", wood_bm(), [wood], smooth=False)
    sheet = A.new_mesh_object("BannerCloth", cloth_bm(), [cloth], smooth=True)
    path = os.path.join(out_dir, "props", "ward_banner.glb")
    A.export_glb(path, [pole, sheet], animations=False)
    return path
