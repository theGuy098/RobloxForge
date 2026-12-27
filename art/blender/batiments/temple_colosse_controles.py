"""Temple-Colosse : contrôle des chutes (vides et grandes hauteurs sans garde-corps)."""
import math
from collections import Counter, deque

import numpy as np
from mathutils import Matrix


def colonnes(bat, pas=3.0, marge=60, rayon=1.0):
    W, D = bat.emprise[0] / 2 + marge, bat.emprise[1] / 2 + marge
    nx, ny = int(2 * W / pas) + 1, int(2 * D / pas) + 1
    gx, gy = -W + np.arange(nx) * pas, -D + np.arange(ny) * pas
    sol = np.ones((nx, ny), bool)
    for c, t in bat.creux:
        sol[np.ix_(abs(gx - c[0]) < t[0] / 2, abs(gy - c[1]) < t[1] / 2)] = False
    i, j = np.nonzero(sol)
    L, B, H = [i * ny + j], [np.full(len(i), -500.0)], [np.zeros(len(i))]
    for c, t, rz, p, _ in bat.toutes_collisions():
        R = np.array((Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(p, 3, "X")))
        d = np.array(t) / 2
        if not p and t[2] > 1.5:
            d = d + np.array((rayon, rayon, 0))
        e = np.abs(R) @ d
        i0, i1 = max(0, math.ceil((c[0] - e[0] + W) / pas)), min(nx - 1, math.floor((c[0] + e[0] + W) / pas))
        j0, j1 = max(0, math.ceil((c[1] - e[1] + D) / pas)), min(ny - 1, math.floor((c[1] + e[1] + D) / pas))
        if i1 < i0 or j1 < j0:
            continue
        I, J = [a.ravel() for a in np.meshgrid(np.arange(i0, i1 + 1), np.arange(j0, j1 + 1), indexing="ij")]
        px, py = gx[I] - c[0], gy[J] - c[1]
        lo, hi = np.full(len(I), -1e9), np.full(len(I), 1e9)
        for a in range(3):
            o, v = R[0, a] * px + R[1, a] * py, R[2, a]
            if abs(v) < 1e-6:
                k = np.abs(o) > d[a]
                lo[k], hi[k] = 1, 0
            else:
                u, w = (-d[a] - o) / v, (d[a] - o) / v
                lo, hi = np.maximum(lo, np.minimum(u, w)), np.minimum(hi, np.maximum(u, w))
        ok = hi >= lo
        L.append((I * ny + J)[ok]), B.append(lo[ok] + c[2]), H.append(hi[ok] + c[2])
    L, B, H = np.concatenate(L), np.concatenate(B), np.concatenate(H)
    o = np.lexsort((B, L))
    L, B, H = L[o].tolist(), B[o].tolist(), H[o].tolist()
    pleins = {}
    for c, b, h in zip(L, B, H):
        l = pleins.setdefault(c, [])
        if l and b - l[-1][1] < 5.5:
            l[-1][1] = max(l[-1][1], h)
        else:
            l.append([b, h])
    return pleins, ny, (W, D, pas)


def chutes(bat, haut=28.0, montre=14):
    pleins, ny, (W, D, pas) = colonnes(bat)

    def cel(x, y):
        return round((x + W) / pas) * ny + round((y + D) / pas)
    x, y, z = bat.points[0][1:]
    c0 = cel(x, y)
    dep = (c0, next(m for m, (_, h) in enumerate(pleins[c0]) if abs(h - z) < 3))
    vus, file = {dep}, deque([dep])
    vide, grand, exemples = Counter(), Counter(), {}
    while file:
        c, m = file.popleft()
        h = pleins[c][m][1]
        for v in (c - ny, c + ny, c - 1, c + 1):
            l = pleins.get(v, ())
            if not l and (v // ny in (0, int(2 * W / pas)) or v % ny in (0, ny - 1) or abs(c // ny * pas - W) > W - 66 or abs(c % ny * pas - D) > D - 66):
                continue                                    # bord de la carte, hors du lieu
            monte = [q for q, (_, hv) in enumerate(l) if abs(hv - h) <= 2.6]
            for q in monte:
                if (v, q) not in vus:
                    vus.add((v, q))
                    file.append((v, q))
            if monte or any(b < h + 5.5 and hv > h + 2.6 for b, hv in l):
                continue                                    # on marche, ou un obstacle arrête
            dessous = [hv for _, hv in l if hv < h]
            cle = (int((c // ny * pas - W) // 40 * 40), int((c % ny * pas - D) // 40 * 40), int(h // 10 * 10))
            if not dessous:
                vide[cle] += 1
            elif h - max(dessous) > haut:
                grand[cle] += 1
                exemples.setdefault(cle, (round(c // ny * pas - W), round(c % ny * pas - D), round(h), round(max(dessous)), round(v // ny * pas - W), round(v % ny * pas - D)))
    print(f"CHUTES vide : {sum(vide.values())} bords ; plus de {haut:.0f} studs : {sum(grand.values())} bords")
    for nom, c_ in (("vide", vide), ("haut", grand)):
        if c_:
            print(" ", nom, [(n, exemples.get(q, q)) for q, n in c_.most_common(montre)])
    return vide, grand


def faces(bat):
    """Volumes fermés retournés (faces vers l'intérieur, invisibles dans Roblox). Les nappes ouvertes sont ignorées."""
    import bmesh
    mauvais = Counter()
    for nom, pieces in bat._meshes.items():
        for cle, me, _ in pieces:
            bm = bmesh.new()
            bm.from_mesh(me)
            vus = set()
            for depart in bm.faces:
                if depart in vus:
                    continue
                ile, pile, ferme, v = [depart], [depart], True, 0.0
                vus.add(depart)
                while pile:
                    f = pile.pop()
                    for e in f.edges:
                        if len(e.link_faces) != 2:
                            ferme = False
                        for g in e.link_faces:
                            if g not in vus:
                                vus.add(g)
                                pile.append(g)
                                ile.append(g)
                if ferme:
                    o = ile[0].verts[0].co
                    for f in ile:
                        P_ = [q.co - o for q in f.verts]
                        v += sum(P_[0].dot(P_[i].cross(P_[i + 1])) for i in range(1, len(P_) - 1))
                    if v < -1.0:
                        mauvais[f"{nom}/{cle}"] += 1
            bm.free()
    print(f"FACES volumes retournés : {sum(mauvais.values())} dans {len(mauvais)} maillages", mauvais.most_common(30))
    return mauvais
