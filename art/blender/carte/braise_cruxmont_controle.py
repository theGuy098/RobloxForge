"""Relit chaque GLB du chantier (sans Blender) et le compare au manifeste.

    python3 art/blender/carte/braise_cruxmont_controle.py
Contrôle : pièces et noms, triangles, taille, base à z = 0, poids, présence des LOD, porte et collisions des visitables.
"""
import json
import math
import os
import struct
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(ICI))), "art/export/carte/braise_cruxmont")
PIECES = {"Stone", "Wall", "Roof", "Wood", "Trim", "Glass", "Glow", "Accent"}


def lire(chemin):
    with open(chemin, "rb") as f:
        assert f.read(4) == b"glTF"
        f.read(8)
        n, _ = struct.unpack("<II", f.read(8))
        g = json.loads(f.read(n))
    tr, mn, mx, erreurs = {}, [1e9] * 3, [-1e9] * 3, []
    racines = [g["nodes"][i] for i in g["scenes"][0]["nodes"]]
    if len(racines) != 1:
        erreurs.append(f"{len(racines)} racines")
    for o in g["nodes"]:
        if any(k in o for k in ("translation", "rotation", "scale", "matrix")):
            erreurs.append(f"transformation sur {o['name']}")
        if "mesh" not in o:
            continue
        if o["name"] not in PIECES:
            erreurs.append(f"pièce inconnue {o['name']}")
        n = 0
        for p in g["meshes"][o["mesh"]]["primitives"]:
            n += g["accessors"][p["indices"]]["count"] // 3
            a = g["accessors"][p["attributes"]["POSITION"]]
            if not all(math.isfinite(v) for v in a["min"] + a["max"]):
                erreurs.append("coordonnée infinie")
            mn, mx = [min(x, y) for x, y in zip(mn, a["min"])], [max(x, y) for x, y in zip(mx, a["max"])]
        tr[o["name"]] = n
    return racines[0]["name"], tr, mn, mx, erreurs


def main():
    with open(os.path.join(OUT, "manifeste.json"), encoding="utf-8") as f:
        mods = json.load(f)["modeles"]
    fautes, vus, poids = [], {"manifeste.json"}, 0
    for e in mods:
        nom, lim = e["nom"], 60000 if e["unique"] else 20000
        lots = [(e["fichier"], e["triangles"], nom, lim)]
        if "interieur" in e:
            lots.append((e["interieur"]["fichier"], e["interieur"]["triangles"], nom + "_interieur", lim))
        for i in (1, 2):
            c = "lod_fichier" if i == 1 else "lod2_fichier"
            if c in e:
                lots.append((e[c], e[f"triangles_lod{i}"], nom, 0.36 * e["triangles"]["total"]))
        for fichier, attendu, racine, maxi in lots:
            ch = os.path.join(OUT, fichier)
            vus.add(fichier)
            if not os.path.exists(ch):
                fautes.append(f"{fichier} : absent")
                continue
            ko = os.path.getsize(ch) / 1024
            poids += ko
            r, tr, mn, mx, err = lire(ch)
            err = [f"{fichier} : {x}" for x in err]
            tot = sum(tr.values())
            if r != racine:
                err.append(f"{fichier} : racine {r}")
            if {**tr, "total": tot} != attendu:
                err.append(f"{fichier} : triangles {tr} différents du manifeste")
            if len(tr) > 6 or max(tr.values()) > 10000 or tot > maxi:
                err.append(f"{fichier} : hors budget, {len(tr)} pièces, {tot} triangles")
            if ko > (3600 if e["unique"] else 1536):
                err.append(f"{fichier} : {ko:.0f} Ko")
            if fichier == e["fichier"]:
                t = [mx[0] - mn[0], mx[2] - mn[2], mx[1] - mn[1]]
                if any(abs(a - b) > 0.2 for a, b in zip(t, e["taille"])):
                    err.append(f"{fichier} : taille {t} au lieu de {e['taille']}")
                if abs(mn[1]) > 0.35 and not e.get("sous_sol"):
                    err.append(f"{fichier} : base à {mn[1]:.2f}")
                if max(t) > 2000:
                    err.append(f"{fichier} : plus de 2 000 studs")
            fautes += err
        if "interieur" in e:
            if not e.get("porte") or not (8 <= min(p["hauteur"] for p in e["porte"])):
                fautes.append(f"{nom} : porte d'au moins 8 studs attendue")
            if len(e.get("collisions", [])) < 5:
                fautes.append(f"{nom} : trop peu de collisions")
    for f in sorted(os.listdir(OUT)):
        if f not in vus:
            fautes.append(f"{f} : fichier hors manifeste")
    print(f"{len(mods)} modèles, {len(vus) - 1} GLB, {poids / 1024:.1f} Mo, {sum(e['triangles']['total'] for e in mods)} triangles au total")
    if poids > 40 * 1024:
        fautes.append("plus de 40 Mo")
    print("\n".join(fautes) if fautes else "aucune faute")
    sys.exit(bool(fautes))


main()
