## Тело одной модели + руки и ноги другой (обе — рост 2.4, x — вправо, -y — вперёд, z — вверх):
## у тела свои руки и ноги отрезаются, чужие (с кистями и ступнями) переносятся к плечам и бёдрам,
## всё сращивается в одну гладкую поверхность (объёмом, без швов). Тело — одним цветом.
##   python3 compose_limbs.py <тело.glb> <руки-ноги.glb> <выход.glb> <настройки.json>
## Настройки: BODY_X — |x| края тела (дальше — его руки), BODY_BOTTOM — ниже — его ноги;
## BODY_EDGE — край тела по высоте [[z, |x|], …] (дальше — остатки своих рук); ARM — у модели рук: край тела [[z, |x|], …], выше ARM_TOP рука уходит в тело, ниже ARM_BOTTOM
## рук нет; ARM_SHIFT — куда сдвинуть правую руку [dx, dy, dz] (левая — зеркально);
## LEG_TOP — ноги модели ниже этой высоты, LEG_SHIFT — сдвиг правой ноги; BLEND — радиус сращивания.
import json
import os
import sys

import bpy
import numpy as np
from skimage import measure

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sdf_tools import mesh_sdf  # noqa: E402

BODY, LIMBS, DST, CFG = sys.argv[1], sys.argv[2], sys.argv[3], json.load(open(sys.argv[4]))
H = 0.007
LO, HI = np.array([-1.3, -0.75, -0.05]), np.array([1.3, 0.75, 2.47])


def load(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    ob = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
    me = ob.data
    v = np.array([(ob.matrix_world @ p.co)[:] for p in me.vertices])
    k = 2.4 / np.ptp(v[:, 2])
    c = np.array([(v[:, 0].max() + v[:, 0].min()) / 2, (v[:, 1].max() + v[:, 1].min()) / 2, v[:, 2].min()])
    if abs(k - 1) > 1e-3:
        v = (v - c) * k
    me.calc_loop_triangles()
    t = np.zeros(len(me.loop_triangles) * 3, dtype=np.int64)
    me.loop_triangles.foreach_get("vertices", t)
    return v[t.reshape(-1, 3)]


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def smax(a, b, k):
    """Гладкое объединение (+ внутри)."""
    h = np.clip(0.5 + 0.5 * (a - b) / k, 0, 1)
    return b + (a - b) * h + k * h * (1 - h)


P_body = load(BODY)
P_limb = load(LIMBS)
sd_body, _, gx, gy, gz = mesh_sdf(P_body, LO, HI, H)
X, Z = gx[:, None, None], gz[None, None, :]
AX = np.abs(X)
sd_body = sd_body.astype(np.float32)
# Тело без своих рук и ног: срезать по краю и снизу (срез уходит внутрь чужих конечностей).
cut = np.minimum(CFG["BODY_X"] - AX, Z - CFG["BODY_BOTTOM"])
if "BODY_EDGE" in CFG:
    # Край тела по высоте [[z, |x|], …] (снят с чистого бока): дальше — остатки своих рук и кистей.
    e = CFG["BODY_EDGE"]
    cut = np.minimum(cut, np.interp(Z, [p[0] for p in e], [p[1] for p in e]) - AX)
f = np.minimum(sd_body, cut)
del sd_body
if os.environ.get("ONLY") == "limbs":
    f = np.full_like(f, -1.0)

edge = CFG["ARM"]
for part in ("arm", "leg"):
    for sx in (1.0, -1.0):
        d = np.array(CFG["ARM_SHIFT" if part == "arm" else "LEG_SHIFT"], dtype=float)
        d[0] *= sx
        sd = mesh_sdf(P_limb + d, LO, HI, H)[0].astype(np.float32)
        # Где была конечность (в осях модели конечностей: сдвинуть обратно).
        x0, z0 = X - d[0], Z - d[2]
        side = (x0 * sx > 0)
        if part == "arm":
            e = np.interp(z0, [p[0] for p in edge], [p[1] for p in edge])
            region = side & (np.abs(x0) > e) & (z0 < CFG["ARM_TOP"]) & (z0 > CFG["ARM_BOTTOM"])
        else:
            region = side & (z0 < CFG["LEG_TOP"]) & (np.abs(x0) > 0.02) & (np.abs(x0) < 0.6) & np.ones_like(sd, dtype=bool)
        limb = np.where(region, sd, np.minimum(sd, -H))
        if os.environ.get("ONLY") != "body":
            f = smax(f, limb, CFG.get("BLEND", 0.05))
        del sd, limb, region
        print(part, sx, "готово")

verts, faces, _, _ = measure.marching_cubes(f, 0.0, spacing=(H, H, H))
verts += LO + 0.5 * H
print("сетка: вершин", len(verts), "граней", len(faces))
bpy.ops.wm.read_factory_settings(use_empty=True)
nm = bpy.data.meshes.new("Body")
nm.from_pydata(verts.tolist(), [], faces[:, ::-1].tolist())
nm.update()
ob = bpy.data.objects.new("Body", nm)
bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
sm = ob.modifiers.new("Smooth", 'SMOOTH')
sm.factor = 0.5
sm.iterations = 2
bpy.ops.object.modifier_apply(modifier="Smooth")
bpy.ops.object.shade_smooth()
mat = bpy.data.materials.new("Body")
mat.use_nodes = True
mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.92, 0.92, 0.92, 1)
mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6
nm.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=DST, export_format='GLB', use_selection=True)
print("ok", DST)
