## Тело одной модели + руки и ноги другой, без сращивания: у тела свои руки и ноги вырезаются,
## у другой модели руки и ноги (с кистями и ступнями) вырезаются кусками и ставятся к телу так, что
## срезы уходят внутрь тела. Обе — рост 2.4, x — вправо, -y — вперёд, z — вверх. Тело — одним цветом.
##   python3 attach_limbs.py <тело.glb> <руки-ноги.glb> <выход.glb> <настройки.json>
## Настройки: BODY_X — |x| края тела (дальше — его руки), BODY_BOTTOM — ниже — его ноги, BODY_FACES —
## облегчить тело до стольких граней, BODY_SMOOTH — [|x|, z0, z1, проходов]: сгладить бок (след своей руки), BODY_RAW — тело уже в нужных осях и росте (не подгонять); ARM — у модели рук край тела [[z, |x|], …], ARM_TOP — до какой
## высоты рука, ARM_BOTTOM; ARM_SHIFT — куда сдвинуть правую руку [dx, dy, dz] (левая — зеркально);
## LEG_TOP — ноги ниже этой высоты, LEG_SHIFT — сдвиг правой ноги; ARM_ROT — [градусы, x, z]: правую руку
## (уже сдвинутую) повернуть вокруг точки (x, z) — кисть наружу, верх руки уходит в тело; LEG_STRETCH —
## [z0, z1]: голень выше z0 вытянуть, чтобы верх ноги (LEG_TOP) встал на z1.
import json
import sys

import bpy
import numpy as np

BODY, LIMBS, DST, CFG = sys.argv[1], sys.argv[2], sys.argv[3], json.load(open(sys.argv[4]))


def load(path, faces=0, raw=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    ob = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
    bpy.context.view_layer.objects.active = ob
    if faces and len(ob.data.polygons) > faces:
        m = ob.modifiers.new("Dec", 'DECIMATE')
        m.ratio = faces / len(ob.data.polygons)
        m.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier="Dec")
    me = ob.data
    v = np.array([(ob.matrix_world @ p.co)[:] for p in me.vertices])
    k = 2.4 / np.ptp(v[:, 2])
    c = np.array([(v[:, 0].max() + v[:, 0].min()) / 2, (v[:, 1].max() + v[:, 1].min()) / 2, v[:, 2].min()])
    if abs(k - 1) > 1e-3 and not raw:
        v = (v - c) * k
    me.calc_loop_triangles()
    t = np.zeros(len(me.loop_triangles) * 3, dtype=np.int64)
    me.loop_triangles.foreach_get("vertices", t)
    return v, t.reshape(-1, 3)


def pick(v, t, keep):
    """Треугольники, у которых все вершины в keep -> (вершины, треугольники) заново пронумерованные."""
    sel = t[keep[t].all(1)]
    used = np.unique(sel)
    remap = -np.ones(len(v), dtype=np.int64)
    remap[used] = np.arange(len(used))
    return v[used], remap[sel]


parts = []
v, t = load(BODY, CFG.get("BODY_FACES", 60000), CFG.get("BODY_RAW", False))
ax, z = np.abs(v[:, 0]), v[:, 2]
bv_, bt_ = pick(v, t, (ax < CFG["BODY_X"]) & (z > CFG["BODY_BOTTOM"]))
if "BODY_SMOOTH" in CFG:
    # Бок, где было своё плечо, — плоский срез с краем: сгладить там поверхность (соседями).
    x0, z0, z1, it = CFG["BODY_SMOOTH"]
    sel = (np.abs(bv_[:, 0]) > x0) & (bv_[:, 2] > z0) & (bv_[:, 2] < z1)
    nb = [[] for _ in range(len(bv_))]
    for a, b, c in bt_:
        nb[a] += [b, c]
        nb[b] += [a, c]
        nb[c] += [a, b]
    idx = np.nonzero(sel)[0]
    for _ in range(it):
        avg = np.array([bv_[list(set(nb[i]))].mean(0) for i in idx])
        bv_[idx] = bv_[idx] * 0.4 + avg * 0.6
parts.append((bv_, bt_))

v, t = load(LIMBS, CFG.get("LIMB_FACES", 80000))
# Ровный срез ног: разрезать сетку плоскостью на высоте LEG_TOP (по ней пройдут вершины).
import bmesh  # noqa: E402
bm = bmesh.new()
bv = [bm.verts.new(p) for p in v]
for tri in t:
    try:
        bm.faces.new([bv[j] for j in tri])
    except ValueError:
        pass
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, CFG["LEG_TOP"]), plane_no=(0, 0, 1))
geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, CFG["ARM_TOP"]), plane_no=(0, 0, 1))
bmesh.ops.triangulate(bm, faces=bm.faces[:])
bm.verts.index_update()
v = np.array([q.co[:] for q in bm.verts])
t = np.array([[q.index for q in f.verts] for f in bm.faces])
bm.free()
x, z = v[:, 0], v[:, 2]
edge = np.interp(z, [p[0] for p in CFG["ARM"]], [p[1] for p in CFG["ARM"]])
for sx in (1.0, -1.0):
    side = x * sx > 0
    arm = side & (np.abs(x) > edge - 1e-5) & (z < CFG["ARM_TOP"] + 1e-5) & (z > CFG["ARM_BOTTOM"])
    # Ноги: целиком (ступни — до середины).
    leg = side & (z < CFG["LEG_TOP"] + 1e-5) & (np.abs(x) > 0.004) & (np.abs(x) < 0.6)
    for keep, key in ((arm, "ARM_SHIFT"), (leg, "LEG_SHIFT")):
        pv, pt = pick(v, t, keep)
        d = np.array(CFG[key], dtype=float)
        d[0] *= sx
        pv = pv + d
        if key == "LEG_SHIFT" and "LEG_STRETCH" in CFG:
            # Ноги взяты ниже места, где они сходятся; прямой кусок голени (от z0 до верха) тянем
            # вверх до z1 — верх уходит в тело.
            z0, z1 = CFG["LEG_STRETCH"]
            top = CFG["LEG_TOP"] + d[2]
            pv = pv.copy()
            hi = pv[:, 2] > z0
            pv[hi, 2] = z0 + (pv[hi, 2] - z0) * (z1 - z0) / (top - z0)
        if key == "ARM_SHIFT" and "ARM_ROT" in CFG:
            a, px, pz = np.radians(CFG["ARM_ROT"][0]), CFG["ARM_ROT"][1] * sx, CFG["ARM_ROT"][2]
            rx, rz = pv[:, 0] - px, pv[:, 2] - pz
            pv = pv.copy()
            pv[:, 0] = px + rx * np.cos(a) - rz * np.sin(a) * sx
            pv[:, 2] = pz + rx * np.sin(a) * sx + rz * np.cos(a)
        parts.append((pv, pt))

# Срезы кусков (у рук и ног) закрыть: открытые края видны там, где срез не ушёл в тело.
import bmesh  # noqa: E402
closed = []
for i, (pv, pt) in enumerate(parts):
    if i == 0:
        closed.append((pv, pt))
        continue
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in pv]
    for tri in pt:
        try:
            bm.faces.new([vs[j] for j in tri])
        except ValueError:
            pass
    bm.verts.index_update()
    edges = [e for e in bm.edges if e.is_boundary]
    bmesh.ops.holes_fill(bm, edges=edges, sides=0)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.verts.ensure_lookup_table()
    nv = np.array([v.co[:] for v in bm.verts])
    nt = np.array([[v.index for v in f.verts] for f in bm.faces])
    print("кусок", i, "закрыто краёв", len(edges))
    closed.append((nv, nt))
    bm.free()
parts = closed

verts, tris, base = [], [], 0
for pv, pt in parts:
    verts.append(pv)
    tris.append(pt + base)
    base += len(pv)
verts, tris = np.concatenate(verts), np.concatenate(tris)
print("кусков:", len(parts), "вершин:", len(verts), "граней:", len(tris))

bpy.ops.wm.read_factory_settings(use_empty=True)
nm = bpy.data.meshes.new("Body")
nm.from_pydata(verts.tolist(), [], tris.tolist())
nm.update()
ob = bpy.data.objects.new("Body", nm)
bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
bpy.ops.object.shade_smooth()
mat = bpy.data.materials.new("Body")
mat.use_nodes = True
mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.92, 0.92, 0.92, 1)
mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6
nm.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=DST, export_format='GLB', use_selection=True)
print("ok", DST)
