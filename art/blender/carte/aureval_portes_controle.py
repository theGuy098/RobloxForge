"""Contrôle des portes d'Auréval, sans Blender : pièces, triangles, passages libres, solidité, murs invisibles et parcours à pied.

python3 art/blender/carte/aureval_portes_controle.py [ensemble,ensemble]
Le parcours est simulé sur les boîtes du manifeste, vantaux ouverts et herse levée : corps de 2 x 2 x 5,2 studs, pas de 0,5 stud,
marche ou petit saut de 2,2 studs au plus. Code 1 s'il reste une erreur.
"""
import json
import math
import os
import struct
import sys
from collections import deque

import numpy as np

RACINE = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
DOS = os.path.join(RACINE, "art/export/carte/aureval_portes")
T = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
MOUS = {"Cloth", "Glow", "Papier"}                       # tissu, flammes, papier : on peut les traverser
PAS, CORPS, SAUT = .5, 5.2, 2.2


def lire(f):
    d = open(f, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    g, b = json.loads(d[20:20 + n]), d[28 + n:]

    def tab(i):
        a, v = g["accessors"][i], g["bufferViews"][g["accessors"][i]["bufferView"]]
        k = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(b, T[a["componentType"]], a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
    r = {}
    for q in g["nodes"]:
        if "mesh" in q:
            p = g["meshes"][q["mesh"]]["primitives"][0]
            V, I = tab(p["attributes"]["POSITION"]).astype(float), tab(p["indices"]).reshape(-1, 3).astype(int)
            r[q["name"]] = np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1)[I]
    return r


def echantillons(tri, pas=.8, r=np.random.default_rng(1)):
    a = np.linalg.norm(np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]), axis=1) / 2
    i = np.repeat(np.arange(len(tri)), np.floor(a / pas ** 2 + r.random(len(a))).astype(int))
    u, v = r.random(len(i)), r.random(len(i))
    s = u + v > 1
    u[s], v[s] = 1 - u[s], 1 - v[s]
    return tri[i, 0] + u[:, None] * (tri[i, 1] - tri[i, 0]) + v[:, None] * (tri[i, 2] - tri[i, 0])


def rot(a):
    a = math.radians(a)
    return np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])


def repere(b, M=np.eye(3), t=np.zeros(3)):
    p = math.radians(b["pente"])
    X = np.array([[1, 0, 0], [0, math.cos(p), -math.sin(p)], [0, math.sin(p), math.cos(p)]])
    return M @ np.array(b["centre"]) + t, M @ rot(b["rot_z"]) @ X, np.array(b["taille"]) / 2


def distance(P, boites):
    d = np.full(len(P), 1e9)
    for c, M, h in boites:
        q = np.abs((P - c) @ M) - h
        d = np.minimum(d, np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0))
    return d


def colonnes(x, y, boites):
    """Intervalles pleins [(z0, z1)] à la verticale de (x, y), boîtes inclinées comprises."""
    r = []
    for c, M, h in boites:
        o, d = (np.array([x, y, 0.0]) - c) @ M, M[2]
        a, b = -1e9, 1e9
        for k in range(3):
            if abs(d[k]) < 1e-9:
                if abs(o[k]) > h[k]:
                    a, b = 1, 0
                    break
            else:
                u, v = sorted(((-h[k] - o[k]) / d[k], (h[k] - o[k]) / d[k]))
                a, b = max(a, u), min(b, v)
        if b > a:
            r.append((a, b))
    return sorted(r)


class Monde:
    """Hauteurs où un corps tient debout, sur une grille ; le sol est à z = 0."""

    def __init__(self, boites):
        self.b, self.memo = boites, {}
        self.c = np.array([q[0] for q in boites])
        self.r = np.array([np.linalg.norm(q[2]) for q in boites])
        self.plein = {}

    def pleins(self, i, j):
        if (i, j) not in self.plein:
            x, y = i * PAS, j * PAS
            k = np.where(np.hypot(self.c[:, 0] - x, self.c[:, 1] - y) < self.r + .1)[0]
            r = colonnes(x, y, [self.b[q] for q in k])
            g = [(-50, 0.0)]
            for a, b in r:
                if a <= g[-1][1] + .02:
                    g[-1] = (g[-1][0], max(g[-1][1], b))
                else:
                    g.append((a, b))
            self.plein[i, j] = g
        return self.plein[i, j]

    def debout(self, i, j):
        """Hauteurs libres sous un corps de 2 x 2 : le plus haut appui sous les neuf points, sans rien dans le corps au-dessus de 2,2."""
        if (i, j) not in self.memo:
            C = [self.pleins(i + a, j + b) for a in (-2, 0, 2) for b in (-2, 0, 2)]
            H = []
            for a, b in self.pleins(i, j):
                bon = True
                for c in C:
                    if any(p < b + CORPS and q > b + 1.2 for p, q in c):
                        bon = False
                        break
                if bon:
                    H.append(b)
            self.memo[i, j] = H
        return self.memo[i, j]

    def parcours(self, depart, borne):
        """Toutes les places atteintes à pied depuis `depart`."""
        i, j = round(depart[0] / PAS), round(depart[1] / PAS)
        H = self.debout(i, j)
        if not H:
            return {}
        z = min(H, key=lambda h: abs(h - depart[2]))
        vu, file = {(i, j, round(z, 2)): 0}, deque([(i, j, z)])
        while file:
            i, j, z = file.popleft()
            for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p, q = i + a, j + b
                if abs(p * PAS) > borne[0] or abs(q * PAS) > borne[1]:
                    continue
                for h in self.debout(p, q):
                    if -4 <= h - z <= SAUT and (p, q, round(h, 2)) not in vu:
                        vu[p, q, round(h, 2)] = 1
                        file.append((p, q, h))
        return vu


def main():
    d = json.load(open(os.path.join(DOS, "manifeste.json"), encoding="utf-8"))
    m = {e["nom"]: e for e in d["modeles"]}
    voulus = sys.argv[1].split(",") if len(sys.argv) > 1 else None
    fautes = 0
    for E in d["ensembles"]:
        if voulus and E["nom"] not in voulus:
            continue
        err, boites, G, par = [], [], {}, {}
        fixes = [n for n in [*E["parties"], E.get("interieur")] if n]
        nb = 0
        for n in fixes:
            e = m[n]
            nb += len(e["collisions"])
            boites += [repere(b) for b in e["collisions"]]
            G[n] = lire(os.path.join(DOS, e["fichier"]))
            if len(G[n]) > 8 or max(len(t) for t in G[n].values()) > 10000:
                err.append(f"{n} : {len(G[n])} pièces, pire {max(len(t) for t in G[n].values())}")
        poses = []
        for p in E.get("portes", []):
            poses.append((p["vantail"][:-4], rot(p["rot_z"] + p["sens"] * p["angle_ouvert"]), np.array(p["pivot"])))
        for p in E.get("mobiles", []):
            poses.append((p["fichier"][:-4], np.eye(3), np.array(p["pivot"]) + np.array([0, 0, p["course"]])))
        for n, M, t in poses:
            boites += [repere(b, M, t) for b in m[n]["collisions"]]
            G[n] = {k: v @ M.T + t for k, v in lire(os.path.join(DOS, m[n]["fichier"])).items()}
        tout = np.concatenate([echantillons(t, .35) for g in G.values() for t in g.values()])
        # 1. passages : couloir libre, dans les formes et dans les boîtes
        for P in E.get("passages") or [q for q in [E.get("passage")] if q]:
            w, h, (y0, y1), cx = P["largeur"] / 2, P["hauteur"], P["y"], P.get("x", 0.0)
            zmax = P.get("naissance", h)
            k = (np.abs(tout[:, 0] - cx) < w - .02) & (tout[:, 1] > y0) & (tout[:, 1] < y1) & (tout[:, 2] > .75) & (tout[:, 2] < h)
            sous = tout[k] - [cx, 0, 0]
            gab = P.get("gabarit")                            # gabarit d'arche : demi-largeur admise à la hauteur z
            if gab and len(sous):
                sous = sous[np.abs(sous[:, 0]) < np.interp(sous[:, 2], [q[0] for q in gab], [q[1] for q in gab]) - .05]
            if len(sous):
                err.append(f"passage encombré ({len(sous)} points) vers {sous[len(sous) // 2].round(1).tolist()}")
            g = np.stack(np.meshgrid(np.linspace(-w, w, 27), np.arange(y0, y1, 1.0), np.arange(1.0, h, 1.5), indexing="ij"), -1).reshape(-1, 3)
            if gab:
                g = g[np.abs(g[:, 0]) < np.interp(g[:, 2], [q[0] for q in gab], [q[1] for q in gab]) - .05]
            g = g + [cx, 0, 0]
            q = distance(g, boites) < -.05
            if q.any():
                err.append(f"passage bouché par une boîte vers {g[q][0].round(1).tolist()}")
            par["passage"] = f"{2 * w:.0f} x {h:.0f}"
        # 2. parcours à pied
        if E.get("points"):
            pts = E["points"]
            monde = Monde(boites)
            vu = monde.parcours(pts["arrivee"], E.get("borne", (90, 80)))
            V = np.array([(i * PAS, j * PAS, h) for i, j, h in vu]) if vu else np.zeros((0, 3))
            for n, p in pts.items():
                s = np.linalg.norm(V - np.array(p), axis=1).min() if len(V) else 99
                if s > 1.6:
                    err.append(f"point {n} {p} non atteint (écart {s:.1f})")
            par["parcours"] = f"{len(vu)} places, {len(pts)} points"
        if E.get("points_hauts"):                                  # niveaux sans escalier depuis le sol : départ au premier point
            pts = list(E["points_hauts"].items())
            vu2 = Monde(boites).parcours(pts[0][1], E.get("borne", (90, 80)))
            W = np.array([(i * PAS, j * PAS, h) for i, j, h in vu2]) if vu2 else np.zeros((0, 3))
            for n, p in pts:
                s = np.linalg.norm(W - np.array(p), axis=1).min() if len(W) else 99
                if s > 1.6:
                    err.append(f"point haut {n} {p} non atteint (écart {s:.1f})")
            par["parcours_haut"] = f"{len(vu2)} places, {len(pts)} points"
        # 3. solidité : la matière dure est à moins d'un stud d'une boîte ; et à portée du joueur
        P_ = np.concatenate([echantillons(t) for n in fixes for k, t in G[n].items() if k not in MOUS])
        P_ = P_[P_[:, 2] > .4]
        dist = distance(P_, boites)
        mou = dist > 1.0
        proche = np.zeros(len(P_), bool)
        if E.get("points"):
            cases = {}
            for x, y, z in V:
                cases.setdefault((int(x // 3), int(y // 3)), []).append(z)
            for i, (x, y, z) in enumerate(P_):
                if mou[i]:
                    proche[i] = any(-1 < z - h < 8 for a in (-1, 0, 1) for b in (-1, 0, 1) for h in cases.get((int(x // 3) + a, int(y // 3) + b), ()))
        # 4. murs invisibles : la surface des boîtes est à moins d'un stud et demi de la matière
        plein = {tuple(v) for v in np.unique(np.floor(tout).astype(int), axis=0)}
        vois = [(i, j, k) for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1)]
        dil = {(a + i, b + j, c + k) for a, b, c in plein for i, j, k in vois}
        F = []
        for c, M, h in boites[:nb]:
            for ax in range(3):
                for s in (-1, 1):
                    u, v = (ax + 1) % 3, (ax + 2) % 3
                    g = np.stack(np.meshgrid(np.linspace(-1, 1, max(2, int(h[u] * 1.4))), np.linspace(-1, 1, max(2, int(h[v] * 1.4)))), -1).reshape(-1, 2)
                    q, nr = np.zeros((len(g), 3)), np.zeros(3)
                    q[:, ax], q[:, u], q[:, v], nr[ax] = s * h[ax], g[:, 0] * h[u], g[:, 1] * h[v], s * .2
                    q = c + q @ M.T
                    F.append(q[distance(q + M @ nr, boites) > 0])
        F = np.concatenate(F)
        F = F[F[:, 2] > .5]
        loin = np.array([tuple(v) not in dil for v in np.floor(F).astype(int)])
        bas = loin & np.array([any(-1 < z - h < 8 for a in (-1, 0, 1) for b in (-1, 0, 1) for h in cases.get((int(x // 3) + a, int(y // 3) + b), ())) for x, y, z in F]) if E.get("points") else loin

        def lieux(Q):
            c, n_ = np.unique((Q // 5 * 5 + 2).astype(int), axis=0, return_counts=True)
            return [f"{c[i].tolist()}x{n_[i]}" for i in np.argsort(-n_)[:6]]
        if proche.sum() / max(1, len(P_)) > .003:
            err.append(f"non solide à portée : {proche.sum()} points, {lieux(P_[proche])}")
        if bas.mean() > .01:
            err.append(f"mur invisible à portée : {bas.mean():.1%}, {lieux(F[bas])}")
        fautes += bool(err)
        print(f"{'ERREUR' if err else 'ok    '} {E['nom']} : {sum(len(t) for g in G.values() for t in g.values())} triangles, {nb} boîtes, {par}, non solide {mou.mean():.1%} (à portée {proche.mean():.2%}), invisible {loin.mean():.1%} (à portée {bas.mean():.2%})")
        for x in err:
            print("   -", x)
    print(f"ensembles en erreur : {fautes} ; domaine {sum(os.path.getsize(os.path.join(DOS, f)) for f in os.listdir(DOS)) / 1e6:.1f} Mo")
    sys.exit(1 if fautes else 0)


if __name__ == "__main__":
    main()
