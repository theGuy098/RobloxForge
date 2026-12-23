"""Produit toute la série : python serie.py [glb] [planches]. Graines fixes : relancer redonne les mêmes arbres.

Lots proches et moyens par familles d'essences, lots lointains à part, catalogue JSON. Les GLB ne portent pas de texture :
la planche unique (planche_feuilles.png) est envoyée une fois, et la pose la met sur toutes les feuilles.
"""
import json
import os
import sys

import arbres_gen as g
import planches as pl
from PIL import Image, ImageDraw

# essence : biomes conseillés, palette conseillée (nil = celle du biome)
ESSENCES = {
    "erable_fourchu": ["rives", "champs_de_sel", "antique_couronne"], "erable_elance": ["rives", "champs_de_sel", "antique_couronne"],
    "chene": ["rives", "champs_de_sel", "sylve_grise"], "orme": ["rives", "sylve_grise"], "frene": ["rives", "champs_de_sel"],
    "chataignier": ["rives", "champs_de_sel"], "noyer": ["champs_de_sel", "rives"], "saule": ["rives", "brume_noire"],
    "cerisier": ["rives", "antique_couronne"], "bouleau": ["sylve_grise", "couronne_blanche", "champs_de_sel"],
    "peuplier": ["champs_de_sel", "rives"], "pommier": ["champs_de_sel", "rives"], "hetre": ["sylve_grise", "champs_de_sel"],
    "acacia": ["sablerune"], "arbre_mort": ["brume_noire", "cendres_vives", "col_noir", "couronne_blanche"],
    "cypres": ["sablerune", "antique_couronne"], "pin_sylvestre": ["col_noir", "rives", "sylve_grise"], "cedre": ["sablerune", "antique_couronne", "col_noir"],
    "sapin": ["col_noir", "sylve_grise", "couronne_blanche"], "epicea": ["col_noir", "couronne_blanche", "sylve_grise"],
}
AGES = (("jeune", 11), ("adulte", 1), ("adulte", 2), ("ancien", 3))
LOTS = 5  # essences par lot : 5 x 4 = 20 arbres


def modeles():
    for e in ESSENCES:
        for i, (age, s) in enumerate(AGES):
            yield f"{e}_{i + 1:02d}", e, age, s * 100 + list(ESSENCES).index(e)


def emprise(a):
    P = [p for q in a.pieces.values() for p in q.P]
    lo, hi = [min(p[k] for p in P) for k in range(3)], [max(p[k] for p in P) for k in range(3)]
    return [round(hi[0] - lo[0], 1), round(hi[2], 1), round(hi[1] - lo[1], 1)]


def fichiers():
    cat, noms = [], list(ESSENCES)
    M = list(modeles())
    for niveau, suffixe in ((0, "proche"), (1, "moyen"), (2, "loin")):
        lots = [noms[i : i + LOTS] for i in range(0, len(noms), LOTS)] if niveau == 0 else [noms]
        for k, essences in enumerate(lots):
            items = []
            for n, (nom, e, age, s) in enumerate(m for m in M if m[1] in essences):
                a = g.arbre(nom + ("" if niveau == 0 else "_" + suffixe), e, age, s, niveau)
                items.append((a, (0, 0)))
                if niveau == 0:
                    cat.append(dict(id=nom, essence=e, age=age, graine=s, taille=emprise(a), biomes=ESSENCES[e], triangles=[sum(a.tris().values())], lot=k + 1))
                else:
                    next(c for c in cat if c["id"] == nom)["triangles"].append(sum(a.tris().values()))
            f = f"arbres_{suffixe}" + (f"_{k + 1}" if niveau == 0 else "") + ".glb"
            g.ecrire_glb(os.path.join(pl.OUT, f), items)
            print(f, len(items), "arbres", os.path.getsize(os.path.join(pl.OUT, f)) // 1024, "Ko", flush=True)
    json.dump({"planche": "planche_feuilles.png", "arbres": cat}, open(os.path.join(pl.OUT, "arbres.json"), "w", encoding="utf-8"), indent=1)
    for i in range(3):
        t = [c["triangles"][i] for c in cat]
        print("niveau", i, "triangles min/moy/max", min(t), sum(t) // len(t), max(t))


PLANCHE_PALETTES = ["vert", "vert", "orange", "vert"]


def planches():
    P, noms = pl.palettes(), list(ESSENCES)
    for k in range(0, len(noms), LOTS):
        lignes = []
        for e in noms[k : k + LOTS]:
            A = [g.arbre(nom, x, age, s) for nom, x, age, s in modeles() if x == e]
            im = pl.rangee(A, P["orange" if e in ("erable_elance", "hetre", "frene") else "vert"], pas=30, h=430)
            ImageDraw.Draw(im).text((10, 6), e, fill="white", font_size=22)
            lignes.append(im)
        out = Image.new("RGB", (lignes[0].width, sum(i.height for i in lignes)))
        for i, im in enumerate(lignes):
            out.paste(im, (0, i * im.height))
        out.save(os.path.join(pl.PREV, f"lot_{k // LOTS + 1}.png"))
        print("planche", k // LOTS + 1, flush=True)


if __name__ == "__main__":
    if "glb" in sys.argv:
        fichiers()
    if "planches" in sys.argv:
        planches()
