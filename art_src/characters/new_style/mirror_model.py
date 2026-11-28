## Сделать модель симметричной: повернуть лицом к -y и отразить одну половину (правую, x > 0) на
## другую — через объём (без шва посередине). Рост 2.4, ступни на полу. Одним цветом.
##   python3 mirror_model.py <вход.glb> <выход.glb> <поворот, градусы> [R|L]
import os
import sys

import bpy
import numpy as np
from skimage import measure

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sdf_tools import mesh_sdf  # noqa: E402

SRC, DST, ROT = sys.argv[1], sys.argv[2], float(sys.argv[3])
SIDE = 1.0 if (len(sys.argv) < 5 or sys.argv[4] == "R") else -1.0
H = 0.007

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
ob = [o for o in bpy.context.scene.objects if o.type == 'MESH'][0]
me = ob.data
v = np.array([(ob.matrix_world @ p.co)[:] for p in me.vertices])
t = np.radians(ROT)
v = v @ np.array([[np.cos(t), -np.sin(t), 0], [np.sin(t), np.cos(t), 0], [0, 0, 1]]).T
k = 2.4 / np.ptp(v[:, 2])
v = (v - [(v[:, 0].max() + v[:, 0].min()) / 2, (v[:, 1].max() + v[:, 1].min()) / 2, v[:, 2].min()]) * k
me.calc_loop_triangles()
tri = np.zeros(len(me.loop_triangles) * 3, dtype=np.int64)
me.loop_triangles.foreach_get("vertices", tri)
P = v[tri.reshape(-1, 3)]
lo = np.array([-0.02, v[:, 1].min() - 0.05, -0.05])
hi = np.array([np.abs(v[:, 0]).max() + 0.05, v[:, 1].max() + 0.05, 2.47])
if SIDE < 0:
    P = P * np.array([-1, 1, 1])
sd = mesh_sdf(P, lo, hi, H)[0].astype(np.float32)
# Половина от x≈0 вправо -> отражение: целиком (x от -max до max).
gx = lo[0] + (np.arange(sd.shape[0]) + 0.5) * H
i0 = int(np.argmin(np.abs(gx)))
right = sd[i0:]
full = np.concatenate([right[:0:-1], right], axis=0)
verts, faces, _, _ = measure.marching_cubes(full, 0.0, spacing=(H, H, H))
verts += np.array([-(len(right) - 1) * H + gx[i0], lo[1] + 0.5 * H, lo[2] + 0.5 * H])
print("сетка: вершин", len(verts), "граней", len(faces))

bpy.ops.wm.read_factory_settings(use_empty=True)
nm = bpy.data.meshes.new("Body")
nm.from_pydata(verts.tolist(), [], faces[:, ::-1].tolist())
nm.update()
new = bpy.data.objects.new("Body", nm)
bpy.context.scene.collection.objects.link(new)
bpy.context.view_layer.objects.active = new
new.select_set(True)
sm = new.modifiers.new("Smooth", 'SMOOTH')
sm.factor = 0.5
sm.iterations = 2
bpy.ops.object.modifier_apply(modifier="Smooth")
bpy.ops.object.shade_smooth()
mat = bpy.data.materials.new("Body")
mat.use_nodes = True
mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.92, 0.92, 0.92, 1)
nm.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=DST, export_format='GLB', use_selection=True)
print("ok", DST)
