"""Compare les boîtes de collision du manifeste à la forme visible : sh tools/blender/file4.sh art/blender/carte/val_daube_nature_collisions.py -- nom[,nom]

« Traversé » : part de la surface visible à plus d'un stud de toute boîte (feuilles, lueurs et tissus exclus).
« Invisible » : part de la surface des boîtes à plus d'un stud de toute forme visible (hors boîtes et sous-sol).
Même tolérance que Studio (un stud). Donne le centre des plus gros écarts.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: F401  (charge mathutils)
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from val_daube_nature_controle import DOS, lire, rot

LIBRES = ("Foliage", "Glow", "Moss", "Cloth", "Accent", "Fleur", "Trim", "Paper")
rng = np.random.default_rng(1)


def semis(V, T, n):
    a, b, c = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
    s = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    i = rng.choice(len(T), n, p=s / s.sum())
    u, v = rng.random((2, n, 1))
    k = u + v > 1
    u, v = np.where(k, 1 - u, u), np.where(k, 1 - v, v)
    return a[i] + (b[i] - a[i]) * u + (c[i] - a[i]) * v


def amas(P, k=6):
    """Les endroits où les écarts se groupent."""
    r = []
    P = np.asarray(P)
    while len(P) and len(r) < k:
        d = np.linalg.norm(P[:, None] - P[None, :600], axis=2) < 3
        j = d.sum(0).argmax()
        q = np.linalg.norm(P - P[j], axis=1) < 4
        r.append(f"({P[j][0]:.0f},{P[j][1]:.0f},{P[j][2]:.0f})x{q.sum()}")
        P = P[~q]
    return " ".join(r)


for f in json.load(open(os.path.join(DOS, "manifeste.json"), encoding="utf-8"))["modeles"]:
    if not f["nom"].startswith(tuple(sys.argv[sys.argv.index("--") + 1].split(","))) or not f.get("collisions"):
        continue
    _, g = lire(os.path.join(DOS, f["fichier"]))
    toZ = lambda v: np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1)  # noqa: E731
    sol = f.get("niveau_eau", f.get("niveau_sol", 0.0)) + 0.3
    B = [(rot(b["quat_wxyz"]), np.array(b["centre"]), np.array(b["taille"]) / 2) for b in f["collisions"]]

    def ecart(P, sauf=None):
        d = np.full(len(P), 1e9)
        for i, (R, c, h) in enumerate(B):
            if i != sauf:
                q = np.abs((P - c) @ R) - h
                d = np.minimum(d, np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0))
        return d
    durs = [(toZ(v), t) for n, (v, t) in g.items() if not n.startswith(LIBRES)]
    P = np.concatenate([semis(v, t, 5000) for v, t in durs])
    P = P[P[:, 2] > sol]
    trav = P[ecart(P) > 1.0]
    tous = [(toZ(v), t) for v, t in g.values()]
    dec = np.cumsum([0] + [len(v) for v, _ in tous])
    arbre = BVHTree.FromPolygons(np.concatenate([v for v, _ in tous]).tolist(), np.concatenate([t + d for (_, t), d in zip(tous, dec)]).tolist())
    inv, tot = [], 0
    for i, (R, c, h) in enumerate(B):
        n = int(min(400, 12 + (h[0] * h[1] + h[1] * h[2] + h[0] * h[2]) * 0.6))
        q = rng.uniform(-1, 1, (n, 3))
        a = rng.choice(3, n, p=(lambda s: s / s.sum())(np.array([h[1] * h[2], h[0] * h[2], h[0] * h[1]])))
        q[np.arange(n), a] = np.sign(q[np.arange(n), a])
        q = (q * h) @ R.T + c
        q = q[(q[:, 2] > sol)]
        if len(q):
            q = q[ecart(q, i) > 0]
        tot += len(q)
        inv += [p for p in q if (arbre.find_nearest(Vector(p))[3] or 9) > 1.0]
    print(f"COL {f['nom']:28s} {len(B):4d} boîtes | traversé {len(trav) / max(1, len(P)):.1%} {amas(trav)} | invisible {len(inv) / max(1, tot):.1%} {amas(inv)}", flush=True)
    for p in f.get("portes", []):          # couloir de 4 x 8 studs libre à travers chaque embrasure
        x, y, z = p["position"]
        k = np.radians(p.get("rot_z", 0))
        ex, ey = Vector((np.cos(k), np.sin(k), 0)), Vector((-np.sin(k), np.cos(k), 0))
        n, mur, ou = 0, 0, []
        for a in np.linspace(-1.95, 1.95, 9):
            for h in np.linspace(0.9, 7.9, 12):
                o = Vector((x, y, z + h)) + ex * a - ey * 2.5
                q = arbre.ray_cast(o, ey, 6.0)[0]
                n += q is not None
                if q:
                    ou.append(f"({q.x - x:.1f},{q.y - y:.1f},{q.z - z:.1f})")
                mur += bool((ecart(np.array([tuple(o + ey * t) for t in np.linspace(0, 6, 13)])) < 0).any())
        print(f"  PORTE {p['nom']} : {n} rayons sur 108 touchent la forme, {mur} une collision", *ou[:6])
