"""Contrôle à pied des modèles de Hautépine, sur les boîtes de collision du manifeste (bâtiment + intérieur), sans Blender.

python3 art/blender/carte/hautepine_parcours.py [nom ...]
1. Embrasure : 4 x 8 studs libres sur 5 de profondeur à chaque porte d'un modèle visitable.
2. Parcours : un personnage (rayon 0,9, haut de 5, marche de 1,3 au plus) part du dehors et doit atteindre chaque point de jeu.
   Un point est ignoré s'il est dans `points_hauts` (fumée, enseigne, eau...).
"""
import json
import math
import os
import sys
from collections import deque

import numpy as np

RACINE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
MAN = os.path.join(RACINE, "art", "export", "carte", "hautepine", "manifeste.json")
PAS, RAYON, HAUT, MARCHE = .5, .9, 5.0, 1.3
HORS = ("fumee", "enseigne", "eau", "feu", "cloche", "lumiere", "pendu")


def boites(e):
    r = []
    for b in e.get("collisions", []):
        a, p = math.radians(b["rot_z"]), math.radians(b["pente"])
        if p > math.pi:
            p -= 2 * math.pi
        Rz = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
        Rx = np.array([[1, 0, 0], [0, math.cos(p), -math.sin(p)], [0, math.sin(p), math.cos(p)]])
        r.append((np.array(b["centre"], float), np.array(b["taille"], float) / 2, Rz @ Rx))
    return r


def colonnes(B, X, Y):
    """Pour chaque boîte, intervalle [bas, haut] rencontré par la verticale en (X, Y) ; nan si aucun."""
    bas, haut = np.full((len(B),) + X.shape, np.nan), np.full((len(B),) + X.shape, np.nan)
    for i, (c, h, R) in enumerate(B):
        o = np.stack([X - c[0], Y - c[1], np.full(X.shape, -c[2])], -1) @ R
        d = R.T @ np.array([0, 0, 1.0])
        t0, t1 = np.full(X.shape, -1e9), np.full(X.shape, 1e9)
        for k in range(3):
            if abs(d[k]) < 1e-9:
                t1 = np.where(np.abs(o[..., k]) > h[k], -1e9, t1)
                t0 = np.where(np.abs(o[..., k]) > h[k], 1e9, t0)
            else:
                u, v = (-h[k] - o[..., k]) / d[k], (h[k] - o[..., k]) / d[k]
                t0, t1 = np.maximum(t0, np.minimum(u, v)), np.minimum(t1, np.maximum(u, v))
        ok = t0 < t1
        bas[i], haut[i] = np.where(ok, t0, np.nan), np.where(ok, t1, np.nan)
    return bas, haut


def embrasure(p, B):
    """Part des points de l'embrasure 4 x 8 x 5 pris dans une boîte."""
    a = math.radians(p["rot_z"])
    ux, uy = np.array([math.cos(a), math.sin(a), 0]), np.array([-math.sin(a), math.cos(a), 0])
    o = np.array(p["position"], float)
    s, h, d = np.meshgrid(np.linspace(-1.98, 1.98, 9), np.linspace(.25, 7.95, 16), np.linspace(-.5, 5.0, 12))
    Q = o + s.reshape(-1, 1) * ux + d.reshape(-1, 1) * uy + h.reshape(-1, 1) * np.array([0, 0, 1])
    gene = [i for i, (c, t, R) in enumerate(B) if (np.abs((Q - c) @ R) < t - .01).all(1).any()]
    return gene


def parcours(B, points, depart=None, marge=8, lim=None):
    lo = np.min([c[:2] - np.linalg.norm(t[:2]) for c, t, _ in B], 0) - marge
    hi = np.max([c[:2] + np.linalg.norm(t[:2]) for c, t, _ in B], 0) + marge
    nx, ny = (np.ceil((hi - lo) / PAS)).astype(int)
    X, Y = np.meshgrid(lo[0] + np.arange(nx) * PAS, lo[1] + np.arange(ny) * PAS, indexing="ij")
    bas, haut = colonnes(B, X, Y)
    D = [(0, 0)] + [(round(RAYON * math.cos(k * math.pi / 4) / PAS), round(RAYON * math.sin(k * math.pi / 4) / PAS)) for k in range(8)]
    D = sorted(set(D))

    def sols(i, j):
        return [0.0] + [float(z) for z in haut[:, i, j] if z == z]

    def libre(i, j, z):
        for a, b in D:
            p, q = i + a, j + b
            if not (0 <= p < nx and 0 <= q < ny):
                continue
            u, v = bas[:, p, q], haut[:, p, q]
            with np.errstate(invalid="ignore"):
                if ((v > z + MARCHE) & (u < z + HAUT)).any():
                    return False
        return True
    memo, vus = {}, {}
    s = depart or (1, 1, 0.0)
    f = deque([s])
    vus[s[0], s[1]] = [s[2]]
    while f:
        i, j, z = f.popleft()
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            p, q = i + a, j + b
            if not (0 <= p < nx and 0 <= q < ny):
                continue
            for z2 in sols(p, q):
                if -20 < z2 - z <= MARCHE and z2 >= -.5 and not any(abs(z2 - w) < .3 for w in vus.get((p, q), ())):
                    # on ne tombe qu'à travers le vide : rien entre z et z2
                    k = (p, q, round(z2, 1))
                    if k not in memo:
                        memo[k] = libre(p, q, z2)
                    if memo[k] and (z2 > z - 1.6 or libre(p, q, z)):
                        vus.setdefault((p, q), []).append(z2)
                        f.append((p, q, z2))
    r = {}
    for nom, pt in points.items():
        i, j = int(round((pt[0] - lo[0]) / PAS)), int(round((pt[1] - lo[1]) / PAS))
        ok = any(abs(z - pt[2]) < 1.2 for a in range(-3, 4) for b in range(-3, 4) for z in vus.get((i + a, j + b), ()))
        r[nom] = ok
    return r


def main():
    d = json.load(open(MAN, encoding="utf-8"))
    M = {e["nom"]: e for e in d["modeles"]}
    noms = [n for n in sys.argv[1:] if not n.startswith("-")]
    mal = 0
    for n, e in M.items():
        if noms and n not in noms or n.endswith("_interieur") or not e.get("collisions"):
            continue
        B, pts = boites(e), dict(e.get("points", {}))
        for i in ([e["interieur"]] if e.get("interieur") else []):
            if i in M:
                B += boites(M[i])
                pts.update({f"int.{k}": v for k, v in M[i].get("points", {}).items()})
        lib = {k: v for k, v in pts.items() if not k.split(".")[-1].startswith(HORS)}
        for k, q in enumerate(e.get("raccords", [])):
            lib[f"raccord{k}"] = [q["position"][0] - 1.5 * math.cos(math.radians(q["rot_z"])), q["position"][1] - 1.5 * math.sin(math.radians(q["rot_z"])), q["position"][2]]
        g = {p["nom"]: embrasure(p, B) for p in e.get("portes", []) if e.get("visitable")} if e.get("visitable") else {}
        r = parcours(B, lib) if lib else {}
        rate = [k for k, v in r.items() if not v]
        gene = {k: [(np.round(B[i][0], 1).tolist(), np.round(B[i][1] * 2, 1).tolist()) for i in v] for k, v in g.items() if v}
        mal += bool(rate) + bool(gene)
        print(f"{'ÉCHEC' if rate or gene else 'ok   '} {n:26s} {len(B)} boîtes ; embrasures libres {len(g) - len(gene)}/{len(g)} ; points atteints {len(r) - len(rate)}/{len(r)}",
              "RATÉS " + str(rate) if rate else "", "GÊNE " + str(gene) if gene else "", flush=True)
    return 1 if mal else 0


if __name__ == "__main__":
    sys.exit(main())
