"""Contrôle des GLB du domaine cote_port sans Blender : python3 -I art/blender/carte/cote_port_controle.py

Relit chaque fichier : triangles, pièces, matières, taille, base à z = 0, poids, LOD ; vérifie faces dégénérées et manifeste.
Puis marche simulée dans les modèles visitables : on doit aller de la porte à chaque point « marche » sans saut.
"""
import json
import math
import os
import struct
import sys
from collections import deque

ART = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DOS = os.path.join(ART, "export", "carte", "cote_port")
PIECES = {"Wall", "Stone", "Roof", "Wood", "WoodB", "Trim", "Rope", "Accent", "Glow", "Glass", "Moss", "Sail", "Sand", "Foliage_A", "Foliage_B"}


def lire(ch):
    b = open(ch, "rb").read()
    assert b[:4] == b"glTF", ch
    lj = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + lj])
    d = b[28 + lj:]

    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        f, t = {5121: ("B", 1), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}[a["componentType"]]
        o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return struct.unpack(f"<{a['count'] * n}{f}", d[o:o + a["count"] * n * t]), n
    r = {}
    for nd in j["nodes"]:
        if "mesh" not in nd:
            continue
        assert not any(k in nd for k in ("rotation", "scale", "translation")), f"{ch} : noeud transformé"
        for p in j["meshes"][nd["mesh"]]["primitives"]:
            (P, _), (I, _) = acc(p["attributes"]["POSITION"]), acc(p["indices"])
            r[nd["name"]] = ([(P[i], -P[i + 2], P[i + 1]) for i in range(0, len(P), 3)], I)      # Y haut -> Z haut
    return r


def aire(a, b, c):
    u, v = [b[i] - a[i] for i in range(3)], [c[i] - a[i] for i in range(3)]
    return math.sqrt((u[1] * v[2] - u[2] * v[1]) ** 2 + (u[2] * v[0] - u[0] * v[2]) ** 2 + (u[0] * v[1] - u[1] * v[0]) ** 2) / 2


def marche(m, err, tous):
    """Parcours en largeur sur une grille de 0,75 stud avec les seules boîtes de collision : marche 5,2 de haut, montée 1,3 au plus."""
    m = dict(m)
    if m.get("interieur"):
        i = tous[m["interieur"]]
        m["points"] = m.get("points", []) + i.get("points", [])
        m["collisions"] = m["collisions"] + i.get("collisions", [])
    cib = [p for p in m.get("points", []) if p["type"] in ("marche", "pnj")]
    if not cib or not m.get("porte"):
        return None
    bs = []
    for c in m["collisions"]:
        bs.append((c["centre"], [t / 2 for t in c["taille"]], math.radians(c["rz"]), math.radians(c["pente"])))
    pas, ray, ht = 0.75, 0.7, 5.2
    cache = {}

    def colonne(x, y):
        """Intervalles pleins (bas, haut) au-dessus de (x, y)."""
        if (x, y) in cache:
            return cache[(x, y)]
        r = []
        for (cx, cy, cz), (hx, hy, hz), rz, pe in bs:
            dx, dy = x - cx, y - cy
            u, v = dx * math.cos(rz) + dy * math.sin(rz), -dx * math.sin(rz) + dy * math.cos(rz)
            if abs(pe) < 1e-3:
                if abs(u) <= hx + ray * .6 and abs(v) <= hy + ray * .6:
                    r.append((cz - hz, cz + hz))
            else:
                c, s = math.cos(pe), math.sin(pe)
                if abs(u) <= hx and abs(v) <= hy * c + 0.05:
                    r.append((cz + v * s / c - hz / c, cz + v * s / c + hz / c))
        r.append((-5, 0))
        cache[(x, y)] = r
        return r

    def poser(x, y, z):
        """Altitude du sol accessible depuis z, ou None."""
        col = colonne(x, y)
        s = [h for b, h in col if h <= z + 1.3 and h >= z - 3.0]
        for h in sorted(s, reverse=True):
            if all(t <= h + 0.05 or b >= h + ht for b, t in col):
                return h
        return None
    px, py, pz = m["porte"]["pos"]
    e = m["emprise"]
    dep = (round(px / pas), round(py / pas))
    z = poser(dep[0] * pas, dep[1] * pas, pz + 0.5)
    if z is None:
        err.append(f"{m['nom']} : départ bloqué devant la porte")
        return 0
    vu = {(dep, round(z))}
    f = deque([(dep, z)])
    att = set()
    while f:
        (i, j), z = f.popleft()
        for k, p in enumerate(cib):
            if k not in att and math.hypot(p["pos"][0] - i * pas, p["pos"][1] - j * pas) < 2.2 and abs(p["pos"][2] - z) < 2:
                att.add(k)
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (i + di, j + dj)
            x, y = q[0] * pas, q[1] * pas
            if not (e["x"][0] - 4 < x < e["x"][1] + 4 and e["y"][0] - 6 < y < e["y"][1] + 4):
                continue
            h = poser(x, y, z)
            if h is not None and (q, round(h)) not in vu:
                vu.add((q, round(h)))
                f.append((q, h))
    for k, p in enumerate(cib):
        if k not in att:
            err.append(f"{m['nom']} : point inaccessible à pied : {p['nom']} {p['pos']}")
    return f"{len(att)}/{len(cib)}"


def main():
    d = json.load(open(os.path.join(DOS, "manifeste.json"), encoding="utf-8"))
    err, poids, tot, sens = [], 0, 0, []
    for m in d["modeles"]:
        for cle, lod in (("fichier", False), ("lod_fichier", True)):
            if cle not in m:
                continue
            ch = os.path.join(DOS, m[cle])
            if not os.path.exists(ch):
                err.append(f"{m[cle]} : absent")
                continue
            ko = os.path.getsize(ch) / 1024
            poids += ko
            r = lire(ch)
            tr = {k: len(i) // 3 for k, (_, i) in r.items()}
            t = m["triangles_lod1" if lod else "triangles"]
            if {k: v for k, v in t.items() if k != "total"} != tr:
                err.append(f"{m[cle]} : triangles différents du manifeste {tr}")
            for k in r:
                if k not in PIECES:
                    err.append(f"{m[cle]} : pièce inconnue {k}")
            z = [p[2] for v, _ in r.values() for p in v]
            x = [p[0] for v, _ in r.values() for p in v]
            y = [p[1] for v, _ in r.values() for p in v]
            if not m.get("base_libre") and abs(min(z)) > 0.05:
                err.append(f"{m[cle]} : base à {min(z):.2f}")
            if lod and sum(tr.values()) > 0.36 * m["triangles"]["total"]:
                err.append(f"{m[cle]} : LOD trop lourd")
            if ko > 1536:
                err.append(f"{m[cle]} : {ko:.0f} Ko")
            if max(tr.values()) > 10000:
                err.append(f"{m[cle]} : pièce de plus de 10 000 triangles")
            if not lod:
                tot += sum(tr.values())
                nul = sum(1 for v, i in r.values() for q in range(0, len(i), 3) if aire(v[i[q]], v[i[q + 1]], v[i[q + 2]]) < 1e-7)
                if nul:
                    err.append(f"{m[cle]} : {nul} triangles nuls")
                for a_, q in zip("xyz", (x, y, z)):
                    if abs(min(q) - m["emprise"][a_][0]) > 0.02 or abs(max(q) - m["emprise"][a_][1]) > 0.02:
                        err.append(f"{m[cle]} : emprise {a_} fausse")
                for c in m.get("collisions", []):
                    for a_, k in (("x", 0), ("y", 1), ("z", 2)):
                        if not m["emprise"][a_][0] - 3 <= c["centre"][k] <= m["emprise"][a_][1] + 3:
                            err.append(f"{m[cle]} : collision hors du modèle {c}")
        w = marche(m, err, {k["nom"]: k for k in d["modeles"]})
        if w:
            sens.append(f"{m['nom']} {w}")
    print(f"{len(d['modeles'])} modèles, {tot} triangles, {poids / 1024:.1f} Mo")
    print("marche :", ", ".join(sens) or "aucun modèle visitable")
    if poids > 40 * 1024:
        err.append("domaine de plus de 40 Mo")
    print("\n".join(err) or "aucune erreur")
    sys.exit(bool(err))


if __name__ == "__main__":
    main()
