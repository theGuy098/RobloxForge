"""Solidité des modèles de val_daube_village : les boîtes de collision du manifeste suivent-elles le maillage ?

sh tools/blender/file4.sh art/blender/carte/val_daube_village_solide.py -- [groupe,groupe] [--detail]

Pour chaque groupe (bâtiment et intérieur, même origine) :
- `traversé` : part de la surface solide à plus d'un stud de toute boîte (feuillage, tissu, papier, lumière et petits objets ignorés) ;
- `invisible` : part de la surface des boîtes à plus de 1,2 stud de tout maillage, là où un joueur peut aller (les combles fermés ne comptent pas) ;
- `porte` : une embrasure de 4 x 8 studs balayée de 2,5 studs dehors à 2,5 dedans ne touche ni maillage ni boîte.
"""
import json
import math
import os
import sys

import bpy  # noqa: F401
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "tools"))
from verifier_faces import objets  # noqa: E402

D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "export", "carte", "val_daube_village")
MOU = ("Foliage", "Cloth", "Papier", "Glow", "AccentB", "Paille", "Or")
A = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
rng = np.random.default_rng(1)


def triangles(f):
    """(pièce, triangles) en repère Blender (Z haut)."""
    r = []
    for _, ps in objets(os.path.join(D, f)).items():
        for nom, t in ps:
            r.append((nom, np.stack([t[..., 0], -t[..., 2], t[..., 1]], -1)))
    return r


def boites(cs):
    R, C, T = [], [], []
    for c in cs:
        a, p = math.radians(c["rot_z"]), math.radians(c["pente"])
        R.append(np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]) @ np.array([[1, 0, 0], [0, math.cos(p), -math.sin(p)], [0, math.sin(p), math.cos(p)]]))
        C.append(c["centre"]), T.append(np.array(c["taille"]) / 2)
    return np.array(R), np.array(C), np.array(T)


def distance(P, B):
    """Distance de chaque point à la boîte la plus proche (0 dedans)."""
    R, C, T = B
    d = np.full(len(P), 1e9)
    for r, c, t in zip(R, C, T):
        q = np.maximum(np.abs((P - c) @ r) - t, 0)
        d = np.minimum(d, np.linalg.norm(q, axis=1))
    return d


def amas(P, k=5):
    """Les zones les plus touchées, par cases de 5 studs."""
    if not len(P):
        return ""
    c, n = np.unique(np.round(P / k).astype(int) * k, axis=0, return_counts=True)
    return "  ".join(f"{tuple(int(v) for v in c[i])}x{n[i]}" for i in np.argsort(-n)[:9])


def main():
    m = json.load(open(os.path.join(D, "manifeste.json"), encoding="utf-8"))
    par = {e["nom"]: e for e in m["modeles"]}
    voulus = [a for a in A if not a.startswith("--")]
    voulus = voulus[0].split(",") if voulus else [g for g in m["groupes"] if g != "portes"]
    mauvais = 0
    for g in voulus:
        es = [par[n] for n in m["groupes"][g]]
        cs = [c for e in es for c in e["collisions"]]
        if not cs:
            print(f"{g:24s} aucune boîte")
            mauvais += 1
            continue
        B = boites(cs)
        ps = [(n, t) for e in es for n, t in triangles(e["fichier"])]
        for e in es:        # battants fermés, à leur place
            for p in e.get("portes", []):
                a = math.radians(p["rot_z"])
                r = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
                if not p["ouvrable"]:
                    ps += [("battant", t @ r.T + np.array(p["pivot"])) for _, t in triangles(p["vantail"])]
        tout = np.concatenate([t for _, t in ps])
        sol = [(n, t) for n, t in ps if not any(k in n for k in MOU) and n != "battant"]
        S = np.concatenate([t for _, t in sol])
        noms = np.concatenate([[n] * len(t) for n, t in sol])
        aire = np.linalg.norm(np.cross(S[:, 1] - S[:, 0], S[:, 2] - S[:, 0]), axis=1) / 2
        i = rng.choice(len(S), 30000, p=aire / aire.sum())
        u, v = rng.random((2, len(i)))
        k = u + v > 1
        u[k], v[k] = 1 - u[k], 1 - v[k]
        P = S[i, 0] + u[:, None] * (S[i, 1] - S[i, 0]) + v[:, None] * (S[i, 2] - S[i, 0])
        d = distance(P, B)
        w = (d > 1.0) & (P[:, 2] > .6)      # dalles plates et plates-bandes : on marche dessus
        R, C, T = B
        af = np.stack([T[:, 1] * T[:, 2], T[:, 0] * T[:, 2], T[:, 0] * T[:, 1]], 1)
        j = rng.choice(len(R) * 3, 20000, p=af.ravel() / af.sum())
        bi, ax = j // 3, j % 3
        q = rng.uniform(-1, 1, (len(j), 3))
        q[np.arange(len(j)), ax] = np.sign(q[np.arange(len(j)), ax])
        Q = np.einsum("nij,nj->ni", R[bi], q * T[bi]) + C[bi]
        libre = Q[:, 2] > .3
        Q, bi = Q[libre], bi[libre]
        # dehors : pas à l'intérieur d'une autre boîte
        dans = np.zeros(len(Q), bool)
        for n, (r, c, t) in enumerate(zip(R, C, T)):
            dans |= (np.abs((Q - c) @ r) < t - .05).all(1) & (bi != n)
        Q, bi = Q[~dans], bi[~dans]
        arbre = BVHTree.FromPolygons(tout.reshape(-1, 3).tolist(), np.arange(len(tout) * 3).reshape(-1, 3).tolist())
        e2 = np.array([arbre.find_nearest(Vector(x))[3] for x in Q])
        inv = e2 > 1.2
        dirs = [Vector((math.cos(a), math.sin(a), h)).normalized() for a in np.arange(8) * math.pi / 4 + .1 for h in (0, .6)] + [Vector((0, 0, 1))]
        inv[inv] = [any(arbre.ray_cast(Vector(x), v)[0] is None for v in dirs) for x in Q[inv]]
        dur = BVHTree.FromPolygons(S.reshape(-1, 3).tolist(), np.arange(len(S) * 3).reshape(-1, 3).tolist())
        print(f"{g:24s} {len(cs):4d} boîtes  traversé {w.mean():.1%}  invisible {inv.mean():.1%}")
        if "--detail" in A:
            print("   traversé :", amas(P[w]), dict(zip(*np.unique(noms[i][w], return_counts=True))))
            print("   invisible :", amas(Q[inv]), [cs[b]["centre"] + cs[b]["taille"] for b in np.unique(bi[inv], return_counts=True)[0][np.argsort(-np.unique(bi[inv], return_counts=True)[1])[:6]]])
        for e in es:
            for p in e.get("portes", []):
                if not p["ouvrable"]:
                    continue
                a = math.radians(p["rot_z"])
                x, y = np.array([math.cos(a), math.sin(a), 0]), np.array([-math.sin(a), math.cos(a), 0])
                o = np.array(p["pivot"]) + x * p.get("cote", p["sens"]) * (p["largeur"] / 2 - .05)
                gene = {}
                for s in np.linspace(-2, 2, 17):
                    for h in np.concatenate([[.35], np.linspace(.8, 8, 13)]):
                        A0 = o + x * s + np.array([0, 0, h]) - y * 2.5
                        t = dur.ray_cast(Vector(A0), Vector(y), 5.0)
                        if t[0] is not None:
                            gene["maillage", round(float(t[3]) - 2.5, 1)] = gene.get(("maillage", round(float(t[3]) - 2.5, 1)), 0) + 1
                        L = A0 + np.linspace(0, 5, 41)[:, None] * y
                        z = distance(L, B) == 0
                        if z.any():
                            b = "boîte", round(float(np.argmax(z)) / 8 - 2.5, 1)
                            gene[b] = gene.get(b, 0) + 1
                mauvais += bool(gene)
                print(f"   porte {e['nom']}/{p['nom']} : {'libre' if not gene else 'GÊNÉE ' + str(dict(sorted(gene.items(), key=lambda q: -q[1])[:4]))}")
        mauvais += w.mean() > .03 or inv.mean() > .03
    print("groupes à revoir :", mauvais)


main()
