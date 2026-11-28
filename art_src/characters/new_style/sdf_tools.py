## Объём по сетке треугольников: точное расстояние до поверхности со знаком (+ внутри) на сетке
## вокселей и глубина передней поверхности по столбцам (для smooth_face.py и compose_limbs.py).
import numpy as np
from scipy import ndimage
from scipy.spatial import cKDTree


def tri_dist(p, a, b, c):
    """Расстояние от точек p до треугольников abc (поштучно), по Эриксону."""
    ab, ac = b - a, c - a
    d1, d2 = (ab * (p - a)).sum(1), (ac * (p - a)).sum(1)
    d3, d4 = (ab * (p - b)).sum(1), (ac * (p - b)).sum(1)
    d5, d6 = (ab * (p - c)).sum(1), (ac * (p - c)).sum(1)
    va, vb, vc = d3 * d6 - d5 * d4, d5 * d2 - d1 * d6, d1 * d4 - d3 * d2
    den = va + vb + vc
    den = np.where(den == 0, 1e-12, den)
    q = a + ab * (vb / den)[:, None] + ac * (vc / den)[:, None]

    def safe(num, de):
        return np.where(de == 0, 0, num / np.where(de == 0, 1, de))
    tab, tac = safe(d1, d1 - d3), safe(d2, d2 - d6)
    tbc = safe(d4 - d3, (d4 - d3) + (d5 - d6))
    q = np.where(((va <= 0) & (d4 - d3 >= 0) & (d5 - d6 >= 0))[:, None], b + (c - b) * tbc[:, None], q)
    q = np.where(((vb <= 0) & (d2 >= 0) & (d6 <= 0))[:, None], a + ac * tac[:, None], q)
    q = np.where(((vc <= 0) & (d1 >= 0) & (d3 <= 0))[:, None], a + ab * tab[:, None], q)
    q = np.where(((d6 >= 0) & (d5 <= d6))[:, None], c, q)
    q = np.where(((d3 >= 0) & (d4 <= d3))[:, None], b, q)
    q = np.where(((d1 <= 0) & (d2 <= 0))[:, None], a, q)
    return np.linalg.norm(p - q, axis=1), q


def mesh_sdf(P, lo, hi, H):
    """P — треугольники (T, 3, 3), м; lo/hi — углы сетки; H — воксель.
    -> sd (x, y, z), hf (x, z) — y передней поверхности (nan — луч мимо), gx, gy, gz."""
    v = P.reshape(-1, 3)
    # --- Объём: внутри/снаружи по чётности пересечений лучей вдоль y (через центры столбцов) -------
    lo = np.asarray(lo, dtype=float)
    n = np.ceil((np.asarray(hi, dtype=float) - lo) / H).astype(int)
    gx = lo[0] + (np.arange(n[0]) + 0.5) * H
    gy = lo[1] + (np.arange(n[1]) + 0.5) * H
    gz = lo[2] + (np.arange(n[2]) + 0.5) * H
    px, pz = P[:, :, 0], P[:, :, 2]
    i0 = np.ceil((px.min(1) - lo[0]) / H - 0.5).astype(int)
    i1 = np.floor((px.max(1) - lo[0]) / H - 0.5).astype(int)
    k0 = np.ceil((pz.min(1) - lo[2]) / H - 0.5).astype(int)
    k1 = np.floor((pz.max(1) - lo[2]) / H - 0.5).astype(int)
    cols, ys = [], []
    span = np.maximum(i1 - i0 + 1, 0) * np.maximum(k1 - k0 + 1, 0)
    for s in range(1, span.max() + 1):
        sel = np.nonzero(span == s)[0]
        if len(sel) == 0:
            continue
        wi = i1[sel] - i0[sel] + 1
        a, b, cc = P[sel, 0], P[sel, 1], P[sel, 2]
        d = (b[:, 0] - a[:, 0]) * (cc[:, 2] - a[:, 2]) - (cc[:, 0] - a[:, 0]) * (b[:, 2] - a[:, 2])
        dd = np.where(d == 0, 1, d)
        for j in range(s):
            ii = i0[sel] + j % wi
            kk = k0[sel] + j // wi
            qx, qz = gx[np.clip(ii, 0, n[0] - 1)], gz[np.clip(kk, 0, n[2] - 1)]
            w1 = ((qx - a[:, 0]) * (cc[:, 2] - a[:, 2]) - (cc[:, 0] - a[:, 0]) * (qz - a[:, 2])) / dd
            w2 = ((b[:, 0] - a[:, 0]) * (qz - a[:, 2]) - (qx - a[:, 0]) * (b[:, 2] - a[:, 2])) / dd
            w0 = 1 - w1 - w2
            ins = (d != 0) & (w0 >= 0) & (w1 > 0) & (w2 >= 0) & (ii >= 0) & (ii < n[0]) & (kk >= 0) & (kk < n[2])
            if ins.any():
                cols.append((ii * n[2] + kk)[ins])
                ys.append((w0 * a[:, 1] + w1 * b[:, 1] + w2 * cc[:, 1])[ins])
    cols = np.concatenate(cols)
    ys = np.concatenate(ys)
    o = np.lexsort((ys, cols))
    cols, ys = cols[o], ys[o]
    occ = np.zeros((n[0], n[2], n[1]), dtype=bool)
    hf = np.full((n[0], n[2]), np.nan)          # глубина передней поверхности по столбцам
    bad = np.zeros((n[0], n[2]), dtype=bool)
    starts = np.r_[0, np.nonzero(np.diff(cols))[0] + 1, len(cols)]
    for s0, s1 in zip(starts[:-1], starts[1:]):
        ci, ck = divmod(int(cols[s0]), int(n[2]))
        yy = ys[s0:s1]
        if len(yy) % 2:
            bad[ci, ck] = True
            continue
        hf[ci, ck] = yy[0]
        row = occ[ci, ck]
        for ya, yb in zip(yy[0::2], yy[1::2]):
            row[int(np.ceil((ya - lo[1]) / H - 0.5)):int(np.floor((yb - lo[1]) / H - 0.5)) + 1] = True
    # Столбцы с нечётным числом пересечений (луч прошёл по ребру) — как у соседей.
    NB = ((-1, 0), (1, 0), (0, -1), (0, 1))
    for ci, ck in zip(*np.nonzero(bad)):
        around = [(ci + di, ck + dk) for di, dk in NB if 0 <= ci + di < n[0] and 0 <= ck + dk < n[2] and not bad[ci + di, ck + dk]]
        if around:
            occ[ci, ck] = np.mean([occ[i, j] for i, j in around], 0) > 0.5
            hs = [hf[i, j] for i, j in around if not np.isnan(hf[i, j])]
            hf[ci, ck] = np.mean(hs) if hs else np.nan
    print("воксели %s, столбцов по соседям: %d" % (tuple(int(t) for t in n), int(bad.sum())))
    occ = occ.transpose(0, 2, 1)                 # (x, y, z)

    # --- Точное расстояние до поверхности (м, + внутри) -----------------------------------------
    sd = (ndimage.distance_transform_edt(occ) - ndimage.distance_transform_edt(~occ)) * H
    sd = np.where(occ, sd - 0.5 * H, sd + 0.5 * H)





    band = np.nonzero(np.abs(sd) < 3.5 * H)
    q = np.stack([gx[band[0]], gy[band[1]], gz[band[2]]], 1)
    # Знак у поверхности — по нормали ближайшего треугольника (надёжнее чётности: та ошибается на
    # мелких дырах сетки и даёт ямки).
    tn = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    if (np.einsum('ij,ij->i', P.mean(1) - v.mean(0), tn)).sum() < 0:
        tn = -tn                                 # нормали — наружу
    tn /= np.maximum(np.linalg.norm(tn, axis=1, keepdims=True), 1e-12)
    # Кандидаты — по густым точкам на треугольниках (через ~4 мм: в сетке есть треугольники до 11 см,
    # по одним центрам ближайший находится не всегда — отсюда были ямки).
    edge = np.max([np.linalg.norm(P[:, i] - P[:, (i + 1) % 3], axis=1) for i in range(3)], 0)
    nsub = np.clip(np.ceil(edge / 0.004).astype(int), 1, 40)
    spts, sid = [P.mean(1)], [np.arange(len(P))]
    for m in range(2, nsub.max() + 1):
        t = np.nonzero(nsub == m)[0]
        if len(t) == 0:
            continue
        bb = np.array([(i / m, j / m) for i in range(m + 1) for j in range(m + 1 - i)])
        pts_ = P[t, 0][:, None] * (1 - bb[:, 0] - bb[:, 1])[None, :, None] + P[t, 1][:, None] * bb[None, :, 0, None] \
            + P[t, 2][:, None] * bb[None, :, 1, None]
        spts.append(pts_.reshape(-1, 3))
        sid.append(np.repeat(t, len(bb)))
    spts, sid = np.concatenate(spts), np.concatenate(sid)
    tree = cKDTree(spts)
    dist = np.empty(len(q))
    inside = np.empty(len(q), dtype=bool)
    for s0 in range(0, len(q), 200000):
        qq = q[s0:s0 + 200000]
        _, nb = tree.query(qq, k=12, workers=-1)
        nb = sid[nb]
        best = np.full(len(qq), np.inf)
        side = np.zeros(len(qq))
        for j in range(nb.shape[1]):
            t = nb[:, j]
            dj, cj = tri_dist(qq, P[t, 0], P[t, 1], P[t, 2])
            sj = np.einsum('ij,ij->i', qq - cj, tn[t])
            better = dj < best - 1e-9
            best = np.where(better, dj, best)
            side = np.where(better, sj, side)
        dist[s0:s0 + 200000] = best
        inside[s0:s0 + 200000] = np.where(np.abs(side) > 1e-4, side < 0, occ[tuple(b[s0:s0 + 200000] for b in band)])
    print("знак у поверхности: не совпал с чётностью в %d вокселях" % int((inside != occ[band]).sum()))
    sd[band] = np.where(inside, dist, -dist)

    return sd, hf, gx, gy, gz
