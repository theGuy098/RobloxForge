"""Contrôle des livraisons de Brèchemoulin : pièces, triangles, taille, portes libres (4 x 8 studs), solidité et murs invisibles.

python3 art/blender/carte/brechemoulin_controle.py [prefixe,prefixe]
Complète tools/blender/controle_studio.py (trous) ; relit les GLB et le manifeste, sans Blender. Code 1 s'il reste une erreur.
"""
import json
import math
import os
import struct
import sys

import numpy as np

RACINE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
DOS = os.path.join(RACINE, "art/export/carte/brechemoulin")
T = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
MOUS = {"Cloth", "Brume", "Glow", "Glass"}           # tissus, papier, flammes : on peut les traverser
LIBRE = {"maison": 6}


def lire(f):
    d = open(f, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    g, b = json.loads(d[20:20 + n]), d[28 + n:]

    def tab(i):
        a, v = g["accessors"][i], g["bufferViews"][g["accessors"][i]["bufferView"]]
        k = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(b, T[a["componentType"]], a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
    r = {}
    for n_ in g["nodes"]:
        if "mesh" in n_:
            p = g["meshes"][n_["mesh"]]["primitives"][0]
            V, I = tab(p["attributes"]["POSITION"]).astype(float), tab(p["indices"]).reshape(-1, 3).astype(int)
            r[n_["name"]] = np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1)[I]
    return r


def echantillons(tri, pas=.8, r=np.random.default_rng(1)):
    a = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1) / 2
    n = np.floor(a / pas ** 2 + r.random(len(a))).astype(int)               # tirage proportionnel à l'aire
    i = np.repeat(np.arange(len(tri)), n)
    u, v = r.random(len(i)), r.random(len(i))
    s = u + v > 1
    u[s], v[s] = 1 - u[s], 1 - v[s]
    return tri[i, 0] + u[:, None] * (tri[i, 1] - tri[i, 0]) + v[:, None] * (tri[i, 2] - tri[i, 0])


def repere(b):
    a, p = math.radians(b["rot_z"]), math.radians(b["pente"])
    Z = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
    X = np.array([[1, 0, 0], [0, math.cos(p), -math.sin(p)], [0, math.sin(p), math.cos(p)]])
    return np.array(b["centre"]), Z @ X, np.array(b["taille"]) / 2


def distance(P, boites):
    d = np.full(len(P), 1e9)
    for c, M, h in boites:
        q = np.abs((P - c) @ M) - h
        d = np.minimum(d, np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0))
    return d


def main():
    pre = tuple(sys.argv[1].split(",")) if len(sys.argv) > 1 else ("",)
    m = {e["nom"]: e for e in json.load(open(os.path.join(DOS, "manifeste.json"), encoding="utf-8"))["modeles"]}
    fautes = 0
    for nom, e in m.items():
        if not nom.startswith(pre) or e["type"] in ("vantail", "piece_mobile"):
            continue
        G, err = lire(os.path.join(DOS, e["fichier"])), []
        maison = e["type"].startswith("maison")
        n, tot = len(G), sum(len(t) for t in G.values())
        if n > (6 if maison else 8):
            err.append(f"{n} pièces")
        if maison and tot > 20000 or max(len(t) for t in G.values()) > 10000:
            err.append(f"{tot} triangles, pire pièce {max(len(t) for t in G.values())}")
        if maison and (e["taille"][0] > 40 or e["taille"][1] > 44):
            err.append(f"emprise {e['taille'][:2]}")
        autre = m.get(nom[:-10] if nom.endswith("_interieur") else nom + "_interieur")
        boites = [repere(b) for q in (e, autre) if q for b in q["collisions"]]
        G2 = lire(os.path.join(DOS, autre["fichier"])) if autre else {}
        for p in e.get("portes", []):
            if not p["vantail"] or not os.path.exists(os.path.join(DOS, p["vantail"])):
                err.append("vantail absent")
            if not e["visitable"]:
                continue
            a = math.radians(p["rot_z"])
            g = np.stack(np.meshgrid(np.linspace(-2, 2, 9), np.linspace(-2.5, 3.5, 13), np.linspace(.6, 8, 12), indexing="ij"), -1).reshape(-1, 3)
            Q = np.array(p["position"]) + g @ np.array([[math.cos(a), math.sin(a), 0], [-math.sin(a), math.cos(a), 0], [0, 0, 1]])
            k = distance(Q, boites) < -.02
            if k.any():
                err.append(f"{p['nom']} bouchée vers {Q[k][0].round(1).tolist()}")
            S = np.concatenate([echantillons(t, .3) for h in (G, G2) for t in h.values()])
            L = (S - np.array(p["position"])) @ np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
            k = (np.abs(L[:, 0]) < 2) & (L[:, 1] > -2) & (L[:, 1] < 3) & (L[:, 2] > .6) & (L[:, 2] < 8)
            if k.any():
                err.append(f"{p['nom']} encombrée ({k.sum()} points) vers {S[k][0].round(1).tolist()}")
        # solidité : la matière dure est à moins d'un stud d'une boîte
        P = np.concatenate([echantillons(t) for k, t in G.items() if k not in MOUS])
        P = P[P[:, 2] > .3]
        d = distance(P, boites) if boites else np.full(len(P), 9.0)
        mou = d > 1.0
        if e["nom"].startswith("girouette_"):                  # la girouette tourne au bout de son mât : seul le mât est solide
            mou &= P[:, 2] < 8
        # murs invisibles : la surface des boîtes est à moins d'un stud et demi de la matière
        pas = 1.0
        S = np.concatenate([echantillons(t, .5) for h in (G, G2) for t in h.values()])
        plein = {tuple(v) for v in np.unique(np.floor(S / pas).astype(int), axis=0)}
        vois = [(i, j, k) for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1)]
        dil = {(a + i, b + j, c + k) for a, b, c in plein for i, j, k in vois}
        F = []
        for c, M, h in [repere(b) for b in e["collisions"]]:
            for ax in range(3):
                for s in (-1, 1):
                    u, v = (ax + 1) % 3, (ax + 2) % 3
                    g = np.stack(np.meshgrid(np.linspace(-1, 1, max(2, int(h[u]))), np.linspace(-1, 1, max(2, int(h[v])))), -1).reshape(-1, 2)
                    q = np.zeros((len(g), 3))
                    q[:, ax], q[:, u], q[:, v] = s * h[ax], g[:, 0] * h[u], g[:, 1] * h[v]
                    nr = np.zeros(3)
                    nr[ax] = s * .2
                    q = c + q @ M.T
                    F.append(q[distance(q + M @ nr, boites) > 0])            # face cachée dans une boîte voisine : on ne la rencontre pas
        inv, lieu = 0.0, ""
        if F:
            F = np.concatenate(F)
            F = F[F[:, 2] > .5]
            loin = np.array([tuple(v) not in dil for v in np.floor(F / pas).astype(int)]) if len(F) else np.array([False])
            inv = loin.mean()
            lieu = F[loin][len(F[loin]) // 2].round(0).tolist() if loin.any() else ""
        if mou.mean() > .06:
            c, nb = np.unique((P[mou] // 6 * 6 + 3).astype(int), axis=0, return_counts=True)
            err.append(f"non solide {mou.mean():.0%} vers {[c[i].tolist() for i in np.argsort(-nb)[:4]]}")
        if inv > (.12 if e["type"] == "entree_donjon" else .06):          # rocher : des vides entre boîtes, au cœur de la pierre, comptent à tort
            err.append(f"mur invisible {inv:.0%} vers {lieu}")
        fautes += bool(err)
        print(f"{'ERREUR' if err else 'ok    '} {nom:32s} {n}p {tot}t {len(e['collisions'])} boîtes, non solide {mou.mean():.1%}, invisible {inv:.1%} {' ; '.join(err)}")
    o = sum(os.path.getsize(os.path.join(DOS, f)) for f in os.listdir(DOS)) / 1e6
    print(f"modèles en erreur : {fautes} ; domaine {o:.1f} Mo")
    sys.exit(1 if fautes else 0)


main()
