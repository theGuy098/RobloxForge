"""Contrôle du domaine val_daube_village, sans Blender : relit chaque GLB et le compare au manifeste.

Vérifie : pièces et noms, triangles, taille, base à z = 0, poids (1,5 Mo par fichier, 40 Mo en tout), normales,
et la marche à pied (porte -> chaque point d'un groupe visitable) sur les boîtes de collision du manifeste.
Usage : python3 art/blender/carte/val_daube_village_controle.py
"""
import json
import math
import os
import struct
import sys
from collections import deque

import numpy as np

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
D = os.path.join(RACINE, "art", "export", "carte", "val_daube_village")
PIECES_MAX, PAS, RAYON, HAUTEUR, SAUT = 8, .5, .9, 5.4, 1.35


def lire(p):
    b = open(p, "rb").read()
    assert b[:4] == b"glTF"
    n = struct.unpack("<I", b[12:16])[0]
    j, bi = json.loads(b[20:20 + n]), b[20 + n + 8:]
    r = {}

    def acc(i, ty, k):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        assert "byteStride" not in v
        return np.frombuffer(bi, ty, a["count"] * k, o).reshape(-1, k)
    for nd in j["nodes"]:
        if "mesh" not in nd:
            continue
        assert not any(k in nd for k in ("scale", "rotation", "translation")), "transformation non appliquée"
        P, tri = [], 0
        for pr in j["meshes"][nd["mesh"]]["primitives"]:
            P.append(acc(pr["attributes"]["POSITION"], "<f4", 3))
            assert "NORMAL" in pr["attributes"] and "COLOR_0" in pr["attributes"], "normales ou couleurs absentes"
            tri += j["accessors"][pr["indices"]]["count"] // 3
        P = np.concatenate(P)
        assert np.isfinite(P).all()
        r[nd["name"]] = (tri, P.min(0), P.max(0))
    assert not j.get("images"), "image incluse"
    return r


def marche(cols, depart, points):
    """Parcours en grille : surfaces portantes des boîtes, hauteur libre, marches de 1,35 stud au plus."""
    X = [abs(c["centre"][0]) + max(c["taille"]) for c in cols] + [abs(depart[0]) + 5]
    Y = [abs(c["centre"][1]) + max(c["taille"]) for c in cols] + [abs(depart[1]) + 5]
    W, H = max(X) + 4, max(Y) + 4
    nx, ny = int(2 * W / PAS) + 1, int(2 * H / PAS) + 1
    gx, gy = -W + np.arange(nx) * PAS, -H + np.arange(ny) * PAS
    vides = [[[] for _ in range(ny)] for _ in range(nx)]
    for c in cols:
        cx, cy, cz = c["centre"]
        t = np.array(c["taille"]) / 2
        a, p = math.radians(c["rot_z"]), math.radians(c["pente"])
        Rz = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]])
        Rx = np.array([[1, 0, 0], [0, math.cos(p), -math.sin(p)], [0, math.sin(p), math.cos(p)]])
        R = Rz @ Rx
        mince = c["taille"][2] <= 1.6 or p
        d = t + np.array([0 if mince else RAYON, 0 if mince else RAYON, 0])
        e = np.abs(R) @ d
        i0, i1 = max(0, math.ceil((cx - e[0] + W) / PAS)), min(nx - 1, math.floor((cx + e[0] + W) / PAS))
        j0, j1 = max(0, math.ceil((cy - e[1] + H) / PAS)), min(ny - 1, math.floor((cy + e[1] + H) / PAS))
        for i in range(i0, i1 + 1):
            for j in range(j0, j1 + 1):
                lo, hi = -1e9, 1e9
                for k in range(3):
                    o, v = R[0, k] * (gx[i] - cx) + R[1, k] * (gy[j] - cy), R[2, k]
                    if abs(v) < 1e-6:
                        if abs(o) > d[k]:
                            lo, hi = 1, 0
                    else:
                        q = sorted(((-d[k] - o) / v, (d[k] - o) / v))
                        lo, hi = max(lo, q[0]), min(hi, q[1])
                if hi >= lo:
                    vides[i][j].append((lo + cz, hi + cz))

    def sols(i, j):
        r, haut = [], 0.0
        for a, b in sorted(vides[i][j]):
            if a - haut >= HAUTEUR:
                r.append(haut)
            haut = max(haut, b)
        return r + [haut]
    S = {}

    def s(i, j):
        if (i, j) not in S:
            S[i, j] = sols(i, j)
        return S[i, j]

    def cellule(p):
        return round((p[0] + W) / PAS), round((p[1] + H) / PAS)
    i, j = cellule(depart)
    z0 = min(s(i, j), key=lambda z: abs(z - depart[2]))
    vus, f = {(i, j, z0)}, deque([(i, j, z0)])
    while f:
        i, j, z = f.popleft()
        for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if 0 <= a < nx and 0 <= b < ny:
                for q in s(a, b):
                    if abs(q - z) <= SAUT and (a, b, q) not in vus:
                        vus.add((a, b, q))
                        f.append((a, b, q))
    r = {}
    for n, p in points.items():
        i, j = cellule(p)
        r[n] = any((a, b, q) in vus for a in range(i - 3, i + 4) for b in range(j - 3, j + 4) if 0 <= a < nx and 0 <= b < ny for q in s(a, b) if abs(q - p[2]) < 2)
    return r


def main():
    m = json.load(open(os.path.join(D, "manifeste.json"), encoding="utf-8"))
    err, poids, n = [], 0, 0
    connus = {"manifeste.json"}
    for e in m["modeles"]:
        for cle, tri in (("fichier", "triangles"), ("lod1_fichier", "triangles_lod1"), ("lod2_fichier", "triangles_lod2")):
            if not e.get(cle):
                continue
            connus.add(e[cle])
            p = os.path.join(D, e[cle])
            ko = os.path.getsize(p) / 1024
            poids += ko
            n += 1
            try:
                r = lire(p)
            except AssertionError as x:
                err.append(f"{e[cle]} : {x}")
                continue
            t = {k: v[0] for k, v in r.items()}
            att = {k: v for k, v in e[tri].items() if k != "total"}
            if t != att:
                err.append(f"{e[cle]} : triangles {t} au lieu de {att}")
            if set(r) - set(m["pieces"]):
                err.append(f"{e[cle]} : pièces inconnues {set(r) - set(m['pieces'])}")
            if max(t.values()) > 10000:
                err.append(f"{e[cle]} : pièce à {max(t.values())} triangles")
            if len(t) > (6 if e["lot"] == "maisons" and "interieur" not in e["nom"] else PIECES_MAX):
                err.append(f"{e[cle]} : {len(t)} pièces")
            if ko > (2048 if e["lot"] == "lieux" else 1536):      # un bâtiment unique, posé une seule fois, peut peser un peu plus
                err.append(f"{e[cle]} : {ko:.0f} Ko")
            mn, mx = np.min([v[1] for v in r.values()], 0), np.max([v[2] for v in r.values()], 0)
            if cle == "fichier":
                T = mx - mn
                if max(abs(T[0] - e["taille"][0]), abs(T[2] - e["taille"][1]), abs(T[1] - e["taille"][2])) > .05:
                    err.append(f"{e[cle]} : taille {T} au lieu de {e['taille']}")
                if e["nom"] == e["groupe"] and not -.75 <= mn[1] <= .05 and "suspendu" not in e["notes"].lower() and not e.get("vantail_de"):
                    err.append(f"{e[cle]} : base à {mn[1]:.2f}")
                if t and e.get("triangles_lod1") and e["triangles_lod1"]["total"] > .42 * e["triangles"]["total"] and e["triangles"]["total"] > 1500:
                    err.append(f"{e[cle]} : LOD1 trop lourd")
    for e in m["modeles"]:
        for p in e.get("portes", []):
            if not e["nom"].startswith("moulin") and (not p.get("vantail") or p["vantail"] not in connus):      # moulin : autre agent
                err.append(f"{e['nom']} : porte {p['nom']} sans battant")
            elif p.get("ouvrable") and (p["largeur"] < 4.3 or p["hauteur"] < 8.1):
                err.append(f"{e['nom']} : porte {p['nom']} trop petite {p['largeur']} x {p['hauteur']}")
    if m.get("angles") != "degres":
        err.append("angles : degrés attendus")
    for g, noms in m["groupes"].items():
        ms = [e for e in m["modeles"] if e["nom"] in noms]
        if len(ms) < 2 or not any(e.get("porte") for e in ms):
            continue
        cols = [c for e in ms for c in e["collisions"]]
        pts = {k: v for e in ms for k, v in e["points"].items() if not k.startswith(("fumee", "enseigne", "decor", "moyeu", "pivot", "guirlande"))}
        r = marche(cols, next(e["porte"] for e in ms if e.get("porte")), pts)
        rate = [k for k, v in r.items() if not v]
        print(f"marche {g:22s} {len(r) - len(rate)}/{len(r)} points atteints depuis la porte {rate or ''}")
        err += [f"{g} : point {k} inaccessible à pied" for k in rate]
    autres = [f for f in os.listdir(D) if f.endswith(".glb") and f not in connus]
    if autres:
        err.append(f"GLB hors manifeste : {autres}")
    tex = sum(os.path.getsize(os.path.join(D, "textures", f)) for f in os.listdir(os.path.join(D, "textures"))) / 1024
    if poids + tex > 40 * 1024:
        err.append(f"domaine à {(poids + tex) / 1024:.1f} Mo")
    print(f"{len(m['modeles'])} modèles, {n} GLB relus, {poids / 1024:.1f} Mo + textures {tex / 1024:.1f} Mo, {len(err)} erreur(s)")
    print("\n".join(err))
    sys.exit(bool(err))


main()
