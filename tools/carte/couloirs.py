"""Morceaux de terrain à écrire dans la place le long des routes de l'histoire, dans l'ordre des chapitres.

Sortie : art/export/envoi/monde/couloirs.json (une liste « i,k0,k1;... » par route, morceaux de 128 studs) et, avec
`--publier route ...`, src/shared/data/carte/Couloirs.lua : les morceaux réellement écrits, que TerrainContinent saute.
Un couloir s'arrête au bord des rectangles de ville (figer_villes.py) et du Val d'Aube, qui ont leur propre terrain.
"""
import json
import os
import sys

import numpy as np
from scipy.spatial import cKDTree

from figer_villes import DOCS, RACINE, RECTANGLES

COTE = 128
DEMI = 260.0   # demi-largeur écrite (studs) : couloir de 520, plus l'arrondi au morceau
VAL = (-4900, 1748, 1652, 9152)
ORDRE = ["route_de_la_farine", "porte_sud", "route_de_la_sylve", "route_de_l_ouest", "corniche_des_brisants", "route_du_gel", "montee_des_pelerins"]


def morceaux(points, pris):
    p = np.array(points)[:, :2]
    i0, k0 = (p.min(axis=0) - DEMI) // COTE
    i1, k1 = (p.max(axis=0) + DEMI) // COTE
    I, K = np.meshgrid(np.arange(i0, i1 + 1), np.arange(k0, k1 + 1), indexing="ij")
    x, z = I * COTE, K * COTE
    d = cKDTree(p).query(np.column_stack([(x + COTE / 2).ravel(), (z + COTE / 2).ravel()]))[0].reshape(I.shape)
    libre = d < DEMI
    for a, b, c, e in [VAL, *RECTANGLES.values()]:
        libre &= ~((x + COTE > a) & (x < b) & (z + COTE > c) & (z < e))
    return [(int(i), int(k)) for i, k in zip(I[libre], K[libre]) if (int(i), int(k)) not in pris]


def coder(cases):
    par_i, texte = {}, []
    for i, k in sorted(cases):
        par_i.setdefault(i, []).append(k)
    for i, ks in par_i.items():
        debut = avant = ks[0]
        for k in [*ks[1:], None]:
            if k is None or k != avant + 1:
                texte.append(f"{i},{debut},{avant}")
                debut = k
            avant = k
    return ";".join(texte)


def main():
    routes = json.load(open(os.path.join(DOCS, "routes.json"), encoding="utf-8"))
    pris, sortie = set(), {}
    for nom in ORDRE:
        liste = morceaux(routes[nom]["points"], pris)
        pris.update(liste)
        sortie[nom] = {"nombre": len(liste), "morceaux": coder(liste)}
        print(f"{nom:24} {len(liste):4} morceaux, {len(liste) * COTE * COTE / 1e6:.1f} km2, {len(sortie[nom]['morceaux'])} caractères")
    dossier = os.path.join(RACINE, "art", "export", "envoi", "monde")
    os.makedirs(dossier, exist_ok=True)
    json.dump(sortie, open(os.path.join(dossier, "couloirs.json"), "w", encoding="utf-8"), indent=1)
    if "--publier" in sys.argv:
        ecrits = ";".join(sortie[n]["morceaux"] for n in sys.argv[sys.argv.index("--publier") + 1:] if sortie[n]["nombre"])
        with open(os.path.join(RACINE, "src", "shared", "data", "carte", "Couloirs.lua"), "w", encoding="utf-8", newline="") as f:
            f.write("--!strict\n-- GÉNÉRÉ par tools/carte/couloirs.py : ne pas éditer à la main (relancer le script).\n"
                    "-- Morceaux de 128 studs du terrain des routes, déjà écrits dans la place : « i,k0,k1;... » (indices de morceau).\n"
                    f'return "{ecrits}"\n')


if __name__ == "__main__":
    main()
