"""Rectangles où la rive d'un lac garde son dessin d'origine : terrains figés, et abords des routes au bord des lacs.

Partagé par retouches.py (anneau de rive) et exporter_grille.py (données lues par CarteRelief) : les deux doivent voir
les mêmes rectangles, sinon l'eau et le sol ne se rejoignent plus.
"""
import json
import os

import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
VAL = (-4900, 1748, 1652, 9152)
MAILLE, MARGE = 400, 150  # studs


def lire(nom, defaut):
    chemin = os.path.join(ICI, nom)
    return json.load(open(chemin, encoding="utf-8")) if os.path.exists(chemin) else defaut


def rectangles(lacs):
    """lacs : (x, z, rayon) en studs du jeu."""
    liste = [VAL, *(tuple(v) for v in lire("villes_figees.json", {}).values())]
    routes = [np.array(r["points"])[:, :2] for r in lire("routes_figees.json", {}).values()]
    mailles = set()
    for x, z, r in lacs:
        for p in routes:
            d = np.hypot(p[:, 0] - x, p[:, 1] - z)
            for a, b in p[(d > 0.5 * r) & (d < 1.45 * r + MARGE)]:
                if not any(x0 <= a <= x1 and z0 <= b <= z1 for x0, x1, z0, z1 in liste):
                    mailles.add((int(a // MAILLE), int(b // MAILLE)))
    return liste + [(i * MAILLE - MARGE, (i + 1) * MAILLE + MARGE, k * MAILLE - MARGE, (k + 1) * MAILLE + MARGE) for i, k in sorted(mailles)]
