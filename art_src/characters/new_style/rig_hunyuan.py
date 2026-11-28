## Модель Hunyuan -> модель для игры: облегчить сетку, уменьшить текстуру, надеть скелет старой
## модели (те же имена костей — позы игры работают), кости переставить под новое тело.
##   python3 rig_hunyuan.py <hunyuan.glb> <старая модель со скелетом.glb> <выход.glb> [граней] [настройки.json]
## Настройки (для других форм тела): JOINTS — суставы как ниже; ARM_EDGE — [[z, |x| края тела], …] (за ним —
## рука), ARM_TOP — выше рука переходит в тело; LEG_TOP — выше ноги нет; ARM_CUTS / LEG_CUTS — высоты локтя
## и запястья / колена и щиколотки; ROT_Z — повернуть модель (градусы) лицом к -y; MERGE — склеить швы сетки; DETACH_ARMS_BELOW — ниже этой высоты отделить руку от бока; ARM_BY_NORMAL — [|x| от, до, z до]: полоса у бока, где рука и бок
## различаются по направлению поверхности; ARM_SOFT — насколько мягче граница руки у плеча; BY_ISLANDS — руки и ноги отдельными кусками; ARM_BOTTOM — ниже руки нет; PLAIN — тело без текстуры (одним цветом).
import json
import sys

import bpy
import numpy as np

SRC, RIG, DST = sys.argv[1], sys.argv[2], sys.argv[3]
FACES = int(sys.argv[4]) if len(sys.argv) > 4 else 40000
CFG = json.load(open(sys.argv[5])) if len(sys.argv) > 5 else {}
TEX = 1024

# Суставы нового тела (м; x — вправо от гаврика, -y — вперёд, z — вверх), правая сторона:
# плечо у верха руки, рука висит почти отвесно, кисть 0.72–0.98; бедро, колено, щиколотка, носок.
JOINTS = {
    "Root": ((0, 0, 0), (0, 0, 0.78)),
    "Body": ((0, 0, 0.78), (0, 0, 1.6)),
    "Thigh": ((0.18, 0.02, 0.78), (0.19, 0.02, 0.48)),
    "Shin": ((0.19, 0.02, 0.48), (0.21, 0.02, 0.2)),
    "Foot": ((0.21, 0.02, 0.2), (0.26, -0.24, 0.08)),
    "UpperArm": ((0.86, 0.07, 1.7), (0.87, 0.0, 1.27)),
    "Forearm": ((0.87, 0.0, 1.27), (0.86, -0.04, 0.98)),
    "Hand": ((0.86, -0.04, 0.98), (0.87, -0.05, 0.86)),
}
JOINTS.update({k: tuple(tuple(p) for p in v) for k, v in CFG.get("JOINTS", {}).items()})
ARM_EDGE = CFG.get("ARM_EDGE", [[1.0, 0.54], [1.2, 0.62], [1.4, 0.68], [1.6, 0.74], [1.8, 0.8]])
ARM_TOP = CFG.get("ARM_TOP", 1.85)
LEG_TOP = CFG.get("LEG_TOP", 0.8)
ARM_BOTTOM = CFG.get("ARM_BOTTOM", 0.6)
ARM_CUTS = CFG.get("ARM_CUTS", [1.27, 0.98])
LEG_CUTS = CFG.get("LEG_CUTS", [0.48, 0.2])

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=RIG)
arm = [o for o in bpy.context.scene.objects if o.type == 'ARMATURE'][0]
for o in list(bpy.context.scene.objects):
    if o != arm:
        bpy.data.objects.remove(o, do_unlink=True)
arm.animation_data_clear()
for pb in arm.pose.bones:
    pb.matrix_basis.identity()

bpy.ops.import_scene.gltf(filepath=SRC)
ob = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
for o in bpy.context.scene.objects:
    o.select_set(o == ob)
bpy.context.view_layer.objects.active = ob
ob.parent = None
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
v = np.array([x.co[:] for x in ob.data.vertices])
if CFG.get("ROT_Z"):
    # Модель смотрит не прямо (картинка-исходник вполоборота): повернуть лицом к -y.
    t = np.radians(CFG["ROT_Z"])
    v = v @ np.array([[np.cos(t), -np.sin(t), 0], [np.sin(t), np.cos(t), 0], [0, 0, 1]]).T
k = 2.4 / np.ptp(v[:, 2])
c = np.array([(v[:, 0].max() + v[:, 0].min()) / 2, (v[:, 1].max() + v[:, 1].min()) / 2, v[:, 2].min()])
if abs(k - 1) < 1e-3:
    c[:] = 0      # уже в нужных осях (тело без лица из smooth_face.py: без глаза рамка по глубине другая)
ob.data.vertices.foreach_set("co", ((v - c) * k).astype(np.float32).ravel())
ob.data.update()

if CFG.get("MERGE"):
    # Швы развёртки разрезают сетку на лоскуты: склеить совпадающие вершины (форма та же).
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-4)
    bm.to_mesh(ob.data)
    bm.free()
    ob.data.update()
m = ob.modifiers.new("Dec", 'DECIMATE')
m.ratio = min(1.0, FACES / len(ob.data.polygons))
m.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="Dec")
print("faces", len(ob.data.polygons))

# Материал: только цвет (матовый), текстура поменьше; карты нормалей и металла не нужны.
if CFG.get("PLAIN"):
    plain = bpy.data.materials.new("Body")
    plain.use_nodes = True
    plain.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.92, 0.92, 0.92, 1)
    plain.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6
    ob.data.materials.clear()
    ob.data.materials.append(plain)
for mat in ob.data.materials:
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    if not bsdf.inputs["Base Color"].links:
        continue                  # тело без текстуры (smooth_face.py)
    base = bsdf.inputs["Base Color"].links[0].from_node
    for n in list(nt.nodes):
        if n not in (bsdf, base) and n.type != 'OUTPUT_MATERIAL':
            nt.nodes.remove(n)
    bsdf.inputs["Roughness"].default_value = 0.6
    bsdf.inputs["Metallic"].default_value = 0.0
    base.image.scale(TEX, TEX)
    base.image.name = "buddy_triangle_color"
ob.name = ob.data.name = "Buddy_FinalBody"

# Кости — на новые суставы (пальцы — под кистью, тело не двигают).
bpy.context.view_layer.objects.active = arm
for o in bpy.context.scene.objects:
    o.select_set(o == arm)
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
for name, (h, t) in JOINTS.items():
    for sd, sx in ((".R", 1), (".L", -1)) if name not in ("Root", "Body") else (("", 1),):
        b = eb[name + sd]
        b.use_connect = False
        b.head = (h[0] * sx, h[1], h[2])
        b.tail = (t[0] * sx, t[1], t[2])
for sd, sx in ((".R", 1), (".L", -1)):
    for i in range(1, 5):
        b = eb["Finger%d%s" % (i, sd)]
        x = 0.8 + (i - 1) * 0.04 if sd == ".R" else 0.8 + (4 - i) * 0.04
        b.head = (x * sx, -0.05, 0.86)
        b.tail = (x * sx, -0.06, 0.76)
bpy.ops.object.mode_set(mode='OBJECT')
for b in arm.data.bones:
    b.use_deform = not b.name.startswith(("Finger", "Root"))

# Привязка: веса по геометрии (автоматические «по теплу» на этой сетке не находятся). Рука отделена
# от тела щелью ниже 1.45 м: всё, что дальше края тела, — рука (у плеча плавно переходит в тело);
# ниже 0.8 м — ноги (у середины — тело). Вдоль руки и ноги — по высоте суставов, с плавными стыками.
def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def split(z, cuts, names, blend):
    """Доли костей по высоте: cuts — высоты стыков сверху вниз."""
    out = {}
    prev = np.ones_like(z)
    for cut, name, bl in zip(cuts, names, blend):
        below = smooth((cut + bl - z) / (2 * bl))
        out[name] = prev * (1 - below)
        prev = prev * below
    out[names[-1]] = prev
    return out


def arm_leg_weights():
    """Доли руки и ноги каждой вершины (по месту, поверхности или кускам) -> co, z, armw, legw."""
    co = np.array([x.co[:] for x in ob.data.vertices])
    ax, z = np.abs(co[:, 0]), co[:, 2]
    # Граница — середина щели между телом и рукой (ниже 1.45 м), выше — плечо: шире и плавнее.
    edge = np.interp(z, [e[0] for e in ARM_EDGE], [e[1] for e in ARM_EDGE])
    width = 0.03 + smooth((z - (ARM_TOP - 0.45)) / 0.3) * CFG.get("ARM_SOFT", 0.1)
    armw = smooth((ax - edge) / width + 0.5) * smooth((ARM_TOP - z) / 0.25) * (z > ARM_BOTTOM)
    legw = smooth((LEG_TOP - z) / 0.15) * smooth(ax / 0.07) * (ax < 0.6)
    if "ARM_BY_NORMAL" in CFG:
        # Рука прилегает к боку по всей длине: в полосе у бока — по направлению поверхности: бок тела
        # смотрит наружу (+x), внутренняя сторона руки — к телу; дальше полосы — рука целиком.
        x_lo, x_hi, z_top = CFG["ARM_BY_NORMAL"]
        nx = np.array([vv.normal[0] for vv in ob.data.vertices]) * np.sign(co[:, 0])
        band = (ax > x_lo) & (ax < x_hi) & (z < z_top) & (z > ARM_BOTTOM)
        nz = np.array([vv.normal[2] for vv in ob.data.vertices])
        # Нижние скруглённые углы тела смотрят вбок-вниз — это тело, не рука.
        armw = np.where(band, ((nx < 0.25) & ~((nz < -0.35) & (ax < 0.835))).astype(float), armw)
        armw = np.where((ax >= x_hi) & (z < z_top) & (z > ARM_BOTTOM), 1.0, armw)
        # Внизу тело скругляется уже полосы — там всё, что в полосе, — кисть.
        armw = np.where((ax > x_lo) & (z < CFG.get("HAND_BELOW", 0.0)) & (z > ARM_BOTTOM), 1.0, armw)
    if CFG.get("BY_ISLANDS"):
        # Руки и ноги — отдельные куски сетки (attach_limbs.py): веса по кускам, а не по месту.
        from scipy.sparse import coo_matrix
        from scipy.sparse.csgraph import connected_components
        me = ob.data
        me.calc_loop_triangles()
        tt = np.zeros(len(me.loop_triangles) * 3, dtype=np.int64)
        me.loop_triangles.foreach_get("vertices", tt)
        tt = tt.reshape(-1, 3)
        r = np.concatenate([tt[:, 0], tt[:, 1], tt[:, 2]])
        c = np.concatenate([tt[:, 1], tt[:, 2], tt[:, 0]])
        nv = len(co)
        _, lab = connected_components(coo_matrix((np.ones(len(r)), (r, c)), shape=(nv, nv)), directed=False)
        sizes = np.bincount(lab)
        body_lab = int(np.argmax(sizes))
        armw = np.zeros(nv)
        legw = np.zeros(nv)
        for L in range(len(sizes)):
            m = lab == L
            if L == body_lab or sizes[L] < 30:
                continue
            if co[m, 2].max() < LEG_TOP + 0.05:
                legw[m] = 1.0
            else:
                armw[m] = 1.0
        print("кусков сетки:", len(sizes), "рук:", int((armw > 0).sum()), "ног:", int((legw > 0).sum()))
    return co, z, armw, legw


co, z, armw, legw = arm_leg_weights()
def islands(obj):
    """Номер куска сетки у каждой вершины и номер самого большого (тела)."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    m = obj.data
    m.calc_loop_triangles()
    tt = np.zeros(len(m.loop_triangles) * 3, dtype=np.int64)
    m.loop_triangles.foreach_get("vertices", tt)
    tt = tt.reshape(-1, 3)
    nv = len(m.vertices)
    rr = np.concatenate([tt[:, 0], tt[:, 1], tt[:, 2]])
    cc = np.concatenate([tt[:, 1], tt[:, 2], tt[:, 0]])
    _, lab = connected_components(coo_matrix((np.ones(len(rr)), (rr, cc)), shape=(nv, nv)), directed=False)
    return lab, int(np.argmax(np.bincount(lab)))


def final_arm(co, z, armw, legw, zd):
    """Доли руки после разреза: за краем бока ниже плеча — рука; куски, отделённые от тела (не ноги), —
    рука; кусочки тела, окружённые рукой, — рука."""
    ax = np.abs(co[:, 0])
    armw = np.where((ax > 0.84) & (z < zd) & (z > ARM_BOTTOM), 1.0, armw)
    lab, main = islands(ob)
    loose = (lab != main) & (z > LEG_TOP) & (ax > 0.6)
    armw = np.where(loose, 1.0, armw)
    legw = np.where(loose, 0.0, legw)
    return armw, legw


if "DETACH_ARMS_BELOW" in CFG:
    # Рука срослась с боком (одна поверхность): ниже плеча разрезать — грани, где рука и тело
    # вместе, удалить, срезы закрыть; иначе поднятая рука тянет за собой полоску бока. Несколько
    # проходов: после разреза доли руки уточняются — пока смешанных граней не останется.
    import bmesh
    zd = CFG["DETACH_ARMS_BELOW"]
    for it in range(4):
        armw, legw = final_arm(co, z, armw, legw, zd)
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bm.verts.ensure_lookup_table()
        # Кусочки тела, со всех сторон окружённые рукой (остаются висеть каплей), — тоже рукой.
        for _ in range(3):
            for vv in bm.verts:
                if armw[vv.index] < 0.5 and abs(vv.co.x) > 0.7 and vv.co.z < zd:
                    nb = [e.other_vert(vv).index for e in vv.link_edges]
                    if nb and np.mean([armw[i] > 0.5 for i in nb]) > 0.6:
                        armw[vv.index] = 1.0
        kill = [f for f in bm.faces if len({armw[v.index] > 0.5 for v in f.verts}) > 1
                and max(v.co.z for v in f.verts) < zd and min(abs(v.co.x) for v in f.verts) > 0.6]
        if not kill:
            bm.free()
            break
        around = {e for f in kill for e in f.edges}
        bmesh.ops.delete(bm, geom=kill, context='FACES')
        # Закрыть только новые срезы (у импортированной сетки есть и швы развёртки).
        edges = [e for e in around if e.is_valid and e.is_boundary]
        bmesh.ops.holes_fill(bm, edges=edges, sides=0)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        keep = np.array([armw[v.index] for v in bm.verts])
        bm.to_mesh(ob.data)
        bm.free()
        ob.data.update()
        print("проход", it, "рука отделена от бока: удалено граней", len(kill), "закрыто краёв", len(edges))
        co, z, armw0, legw = arm_leg_weights()
        # Доли руки — те, по которым резали (вершины после разреза те же).
        armw = np.maximum(armw0, keep[:len(armw0)])
    armw, legw = final_arm(co, z, armw, legw, zd)
w = {"Body": 1 - armw - legw}
for sd, on in ((".R", co[:, 0] > 0), (".L", co[:, 0] <= 0)):
    for n, part in split(z, tuple(ARM_CUTS), ("UpperArm", "Forearm", "Hand"), (0.07, 0.04)).items():
        w[n + sd] = part * armw * on
    for n, part in split(z, tuple(LEG_CUTS), ("Thigh", "Shin", "Foot"), (0.06, 0.04)).items():
        w[n + sd] = part * legw * on
for o in bpy.context.scene.objects:
    o.select_set(o in (arm, ob))
ob.parent = arm
mod = ob.modifiers.new("Armature", 'ARMATURE')
mod.object = arm
for name, ws in w.items():
    g = ob.vertex_groups.new(name=name)
    for i in np.nonzero(ws > 0.002)[0]:
        g.add([int(i)], float(ws[i]), 'REPLACE')
    print(name, int((ws > 0.5).sum()))

for o in bpy.context.scene.objects:
    o.select_set(o in (arm, ob))
bpy.ops.export_scene.gltf(filepath=DST, export_format='GLB', use_selection=True, export_animations=False,
                          export_image_format='JPEG', export_jpeg_quality=90, export_skins=True)
print("ok", DST)
