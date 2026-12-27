"""Relit les GLB et le manifeste de val_daube_nature, sans Blender : python3 art/blender/carte/val_daube_nature_controle.py

Vérifie : pièces, triangles, bornes, base à z = 0, poids, faces vides, et la marche (points « acces_* » atteignables depuis « depart »
en marchant, puis en sautant, sur les boîtes de collision du manifeste).
"""
import json
import os
import struct
from collections import deque

import numpy as np

DOS = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "export", "carte", "val_daube_nature")
TYPES = {5121: ("B", 1), 5123: ("<u2", 2), 5125: ("<u4", 4), 5126: ("<f4", 4)}
NOMS = {"Rock", "RockB", "Trim", "Accent", "Moss", "Earth", "Wood", "Stone", "Wall", "Roof", "Glow", "Glass", "Foliage_A", "Foliage_B", "Trunk", "Water", "Cloth", "Paper", "Fleur_A", "Fleur_B"}


def lire(chemin):
    b = open(chemin, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    g, bin_ = json.loads(b[20:20 + n]), b[20 + n + 8:]

    def acc(i):
        a = g["accessors"][i]
        v = g["bufferViews"][a["bufferView"]]
        d, _ = TYPES[a["componentType"]]
        k = {"SCALAR": 1, "VEC3": 3, "VEC2": 2, "VEC4": 4}[a["type"]]
        return np.frombuffer(bin_, d, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
    r = {}
    for nd in g["nodes"]:
        if "mesh" in nd:
            assert "matrix" not in nd and "rotation" not in nd, "transformation non appliquée"
            for p in g["meshes"][nd["mesh"]]["primitives"]:
                r[nd["name"]] = (acc(p["attributes"]["POSITION"]).astype(float) + nd.get("translation", (0, 0, 0)), acc(p["indices"]).reshape(-1, 3).astype(int))
    racines = [g["nodes"][i]["name"] for i in g["scenes"][0]["nodes"]]
    return racines, r


def rot(q):
    w, x, y, z = np.array(q) / np.linalg.norm(q)
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def marche(boites, points, sol=0.0, pas=1.5, haut=5.0, vide=()):
    """Rend {point: 'marche' | 'saut' | None}. vide = rectangles (x0, y0, x1, y1) sans sol (rivière)."""
    P = np.array(list(points.values()))
    C = np.array([b["centre"] for b in boites])
    r = max(max(b["taille"]) for b in boites) / 2
    x0, y0 = np.minimum(C.min(0)[:2] - r, P.min(0)[:2]) - 10
    x1, y1 = np.maximum(C.max(0)[:2] + r, P.max(0)[:2]) + 10
    X, Y = np.meshgrid(np.arange(x0, x1, pas), np.arange(y0, y1, pas), indexing="ij")
    cel = [[] for _ in range(X.size)]
    X, Y = X.ravel(), Y.ravel()
    ny = len(np.arange(y0, y1, pas))
    for i in range(X.size):
        if not any(a <= X[i] <= c and b <= Y[i] <= d for a, b, c, d in vide):
            cel[i].append((-99.0, sol))
    for b in boites:
        R, d, c = rot(b["quat_wxyz"]), np.array(b["taille"]) / 2, b["centre"]
        lo, hi = np.full(X.size, -1e9), np.full(X.size, 1e9)
        for a in range(3):
            o, v = R[0, a] * (X - c[0]) + R[1, a] * (Y - c[1]), R[2, a]
            if abs(v) < 1e-6:
                lo[np.abs(o) > d[a]] = 1e9
            else:
                u, w = (-d[a] - o) / v, (d[a] - o) / v
                lo, hi = np.maximum(lo, np.minimum(u, w)), np.minimum(hi, np.maximum(u, w))
        for i in np.nonzero(hi >= lo)[0]:
            cel[i].append((lo[i] + c[2], hi[i] + c[2]))
    sols = []
    for l in cel:
        l.sort()
        s, h = [], None
        for a, b in l:
            if h is not None and a - h >= haut:
                s.append(h)
            h = b if h is None else max(h, b)
        sols.append(s + ([h] if h is not None else []))

    def trouve(p):
        i, j = round((p[0] - x0) / pas), round((p[1] - y0) / pas)
        return {((i + a) * ny + j + b, k) for a in range(-2, 3) for b in range(-2, 3) if 0 <= (i + a) * ny + j + b < len(sols)
                for k, h in enumerate(sols[(i + a) * ny + j + b]) if abs(h - p[2]) < 3.5}
    res = {}
    for mode, monte in (("saut", 6.5), ("marche", 2.4)):
        vus = trouve(points["depart"])
        f = deque(vus)
        while f:
            c, k = f.popleft()
            h = sols[c][k]
            for v in (c - ny, c + ny, c - 1 if c % ny else -1, c + 1 if c % ny < ny - 1 else -1):
                if 0 <= v < len(sols):
                    for q, hv in enumerate(sols[v]):
                        if -12 < hv - h <= monte and (v, q) not in vus:
                            vus.add((v, q))
                            f.append((v, q))
        for n, p in points.items():
            if n.startswith("acces"):
                res[n] = mode if trouve(p) & vus else res.get(n)
    return res


def main():
    m = json.load(open(os.path.join(DOS, "manifeste.json"), encoding="utf-8"))["modeles"]
    err, poids, groupes = [], 0, {}
    for f in m:
        for cle, tri in (("fichier", "triangles"), ("lod_fichier", "triangles_lod1"), ("lod2_fichier", "triangles_lod2")):
            if not f.get(cle):
                continue
            ch = os.path.join(DOS, f[cle])
            ko = os.path.getsize(ch) / 1024
            poids += ko
            racines, g = lire(ch)
            e = []
            if racines != [f["nom"]]:
                e.append(f"racine {racines}")
            if set(g) - NOMS or len(g) > 8:
                e.append(f"pièces {list(g)}")
            V = np.concatenate([v for v, _ in g.values()])
            for n, (v, i) in g.items():
                if len(i) != f[tri][n] or len(i) > 10000:
                    e.append(f"{n} : {len(i)} triangles, manifeste {f[tri][n]}")
                a = np.linalg.norm(np.cross(v[i[:, 1]] - v[i[:, 0]], v[i[:, 2]] - v[i[:, 0]]), axis=1)
                if (a < 1e-7).sum() > 0.01 * len(a):
                    e.append(f"{n} : {(a < 1e-7).sum()} faces vides")
                if not np.isfinite(v).all():
                    e.append(f"{n} : points invalides")
            base = V[:, 1].min()
            if not f.get("repere_de") and not (0.6 if cle != "fichier" else 0.05) >= base >= -(0.05 if cle == "fichier" else 0.6 + f.get("niveau_sol", 0)):
                e.append(f"base à {base:.2f}")
            if cle == "fichier" and np.abs((V.max(0) - V.min(0))[[0, 2, 1]] - f["taille"]).max() > 0.2:
                e.append("taille différente du manifeste")
            if ko > 1536:
                e.append(f"{ko:.0f} Ko")
            err += [f"{f[cle]} : {x}" for x in e]
        if f.get("repere_de"):
            groupes.setdefault(f["repere_de"], []).append(f)
        elif "depart" in f.get("points", {}):
            groupes[f["nom"]] = [f]
    presents = {os.path.basename(x) for x in os.listdir(DOS)} - {f.get(k) for f in m for k in ("fichier", "lod_fichier", "lod2_fichier")} - {"manifeste.json", "controle_studio.json"}
    if presents:
        err.append(f"fichiers hors manifeste : {presents}")
    for n, l in groupes.items():
        pts = {k: v for f in l for k, v in f.get("points", {}).items()}
        if "depart" in pts:
            bo = [b for f in l if not f["nom"].endswith("ouverte") for b in f.get("collisions", [])]
            r = marche(bo, pts, l[0].get("niveau_sol", 0.0), vide=[v for f in l for v in f.get("vide", [])])
            print(f"MARCHE {n} : {r}")
            err += [f"{n} : {k} inaccessible" for k, v in r.items() if not v]
    t = [f["triangles"]["total"] for f in m]
    print(f"{len(m)} modèles, {poids / 1024:.1f} Mo, {sum(t)} triangles au total, plus lourd {max(t)}")
    print("ERREURS :" if err else "AUCUNE ERREUR", *err, sep="\n  " if err else "")


if __name__ == "__main__":
    main()
