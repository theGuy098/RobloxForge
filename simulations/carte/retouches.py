"""Retouches dirigées du continent (REFONTE_CARTE §2, §6, §7.8), appelées par relief.py. Tout est en studs du jeu.

Ordre : 1. grande forme (chaînes, volcan, massif de la cathédrale) ; 2. érosion, qui donne crêtes et vallées et se
plie aux rivières et aux routes ; 3. pièces taillées à la main : cratère, terrasse de la cathédrale, mésas, dunes,
paliers sous les villes. Le Val d'Aube, déjà sculpté dans la place, est repris à l'identique de val_daube_fige.npz.
"""
import json
import math
import os

import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree

from erosion import eroder, flou

ICI = os.path.dirname(os.path.abspath(__file__))
JEU = 0.5
E = 33000.0
# région : (part d'accentuation des chaînes, force d'érosion, pente des versants de colline)
REGIONS = {"couronne_blanche": (1.0, 1.0, 0.62), "verte_demesure": (1.0, 0.85, 0.60), "confins_brises": (1.0, 0.95, 0.70),
           "terres_de_braise": (0.9, 0.75, 0.62), "marches_sylvestres": (0.9, 0.60, 0.46), "val_d_aube": (0.6, 0.38, 0.32),
           "mer_de_sable": (0.6, 0.24, 0.34), "basses_fanges": (0.6, 0.22, 0.26), "steppes_d_ocre": (0.6, 0.34, 0.40),
           "cote_des_brisants": (0.6, 0.50, 0.44)}
PIED, GAIN = 450.0, 1.0        # altitude où l'accentuation commence (studs), gain au-dessus
SOMMET = 2800.0                # plus haut point du continent
PASSES = 70                    # passes d'érosion
FORCE = 0.10                   # creusement d'une case qui ne draine qu'elle-même
VOLCAN = {"x": 11000.0, "z": 5250.0, "haut": 2350.0, "large": 1750.0, "levre": 330.0, "fond": 1500.0}
PELERINS = {"bas": (11000.0, -19390.0, 30.0), "haut": (11060.0, -17110.0, 2000.0), "demi": 470.0}  # x, z, y du versant
CATHEDRALE_Y = 2000.0          # au-dessus de la mer de nuages (1 400 à 1 600)
BIBLIOTHEQUE_Y = 103.0         # altitude officielle du quartier des Savoirs
PENTE_ROUTE = 0.11             # pente du couloir ménagé pour une route ; la route elle-même peut monter à 0,16
DUNES = {"part": 0.29, "longueur": 430.0, "hauteur": 40.0, "vent": math.radians(28)}  # part de la Mer de Sable
MESAS = {"palier": 95.0, "part": 0.55}  # hauteur d'une table de grès (studs), part des Steppes d'Ocre qui en porte
# ville : (hauteur d'une terrasse, part du relief gardée sous la ville)
TERRASSES = {"aureval": (16.0, 0.5), "hautepine": (10.0, 0.7), "port_de_mareval": (12.0, 0.5), "anse_aux_mouettes": (6.0, 0.8),
             "croquevase": (9.0, 0.7), "selvent": (9.0, 0.7), "cantelame": (10.0, 0.7), "vigile_sur_neige": (12.0, 0.45),
             "feuillancre": (8.0, 0.9), "cruxmont": (18.0, 0.32), "brasillon": (18.0, 0.32), "dernier_feu": (8.0, 1.0)}


def lisse01(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def profil_doux(sol, s, pente):
    """Profil le plus proche du sol qui ne dépasse pas la pente donnée : autant de creux que de bosses."""
    d = pente * np.abs(s[:, None] - s[None, :])
    return ndi.gaussian_filter1d(0.5 * ((sol[None, :] + d).min(axis=1) + (sol[None, :] - d).max(axis=1)), 3, mode="nearest")


def retoucher(h, c):
    """h : hauteurs du dessin (échelle double). c : contexte de relief.py (grilles, bruit, eau, données officielles)."""
    N, land, reg, REG_IDS, OFFICIEL, fbm, courbe = (c[k] for k in ("N", "land", "region_idx", "REG_IDS", "OFFICIEL", "fbm", "courbe"))
    xw, zw, cote_mer = c["X"] * JEU, c["Z"] * JEU, c["dist_coast"] * JEU
    case = 2 * E / (N - 1)
    g = h * JEU
    avant = g.copy()
    grille = np.column_stack([xw.ravel(), zw.ravel()])

    def lire(a, x, z):
        return ndi.map_coordinates(a, [(np.asarray(z, float) + E) / case, (np.asarray(x, float) + E) / case], order=1, mode="nearest")

    def plus_proche(p):
        d, k = cKDTree(p).query(grille)
        return d.reshape(N, N), k.reshape(N, N)

    def rectangle(cx, cz, large, long_, rond=0.0):
        """Distance signée au bord d'un rectangle d'axes x et z, coins arrondis."""
        qx, qz = np.abs(xw - cx) - large / 2 + rond, np.abs(zw - cz) - long_ / 2 + rond
        return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - rond

    fige = np.load(os.path.join(ICI, "val_daube_fige.npz"))
    zx0, zx1, zz0, zz1 = fige["zone"]
    libre = lisse01(650.0, 2200.0, rectangle((zx0 + zx1) / 2, (zz0 + zz1) / 2, zx1 - zx0, zz1 - zz0))
    fleuves = np.vstack([np.column_stack([c["river_paths"][k] * JEU, c["river_bed"][k] * JEU]) for k in c["river_paths"]])
    d_eau, k_eau = plus_proche(fleuves[:, :2])  # un point de fleuve tous les 50 studs
    lit = fleuves[k_eau, 2]
    d_lac = np.min([np.hypot(c["X"] - lk["c"][0], c["Z"] - lk["c"][1]) - lk["r"] for lk in c["LACS"]], axis=0) * JEU
    lieux = np.ones((N, N))
    for v in OFFICIEL["lieux"]:
        lieux = np.minimum(lieux, lisse01(120.0, 600.0, np.hypot(xw - v["x"], zw - v["z"])))
    villes = np.ones((N, N))
    for v in OFFICIEL["villes"]:
        villes = np.minimum(villes, lisse01(v["rayon"] * 1.05, v["rayon"] * 1.7, np.hypot(xw - v["x"], zw - v["z"])))

    def par_region(rang, sigma=14):
        a = np.zeros((N, N))
        for i, rid in enumerate(REG_IDS):
            a[reg == i] = REGIONS[rid][rang]
        return ndi.gaussian_filter(a, sigma)

    # 1. Grande forme : les chaînes montent, le volcan et le massif de la cathédrale s'ajoutent.
    masse = ndi.gaussian_filter(g, 3.0)
    d_officiel = plus_proche(np.vstack([courbe(r["points"], 40.0) for r in OFFICIEL["routes"] if r["id"] != "montee_des_pelerins"]))[0]
    calme = libre * lieux * villes * lisse01(150.0, 1300.0, d_officiel) * lisse01(60.0, 700.0, d_eau)
    hausse = par_region(0) * GAIN * np.maximum(masse - PIED * 0.75, 0) * lisse01(PIED * 0.75, 800.0, masse)
    g = g + ndi.gaussian_filter(hausse * calme, 1.4) * (calme > 0)
    rv = np.hypot(xw - VOLCAN["x"], zw - VOLCAN["z"])
    g = np.maximum(g, np.where(rv < 5500, VOLCAN["haut"] * np.exp(-(rv / VOLCAN["large"]) ** 1.15), -1e9))
    cath = next(b for b in OFFICIEL["batiments_geants"] if b["id"] == "cathedrale")
    d_cath = rectangle(cath["x"], cath["z"], cath["emprise"][0] + 200, cath["emprise"][1] + 200, 500.0)
    massif = CATHEDRALE_Y * np.exp(-(np.maximum(d_cath, 0) / 1500.0) ** 1.25)
    g = np.where(d_cath < 4200, np.maximum(np.minimum(g, CATHEDRALE_Y + 200 + 0.6 * np.maximum(d_cath, 0)), massif), g)
    cible = np.where(land, flou(g, 4.5, land), g)

    # 2. Érosion. Rugosité inégale : de vraies plaines à côté de pays très découpés, jamais un grain uniforme.
    rugueux = np.exp(0.8 * np.clip(fbm(2.6, 2, 11, 80), -1.8, 1.5))
    haut = lisse01(300.0, 1000.0, cible)
    force = FORCE * par_region(1, 8) * (rugueux * (1 - haut) + haut * 1.5)
    versant = par_region(2, 8) * (0.85 + 0.25 * rugueux.clip(0, 1.6))
    pente = (versant * (1 - haut) + 1.12 * haut) * (1 + 0.13 * fbm(1.6, 24, 110, 82))
    base = ~land | (d_eau < 0.75 * case) | (d_lac < 0)
    g = np.where(land & (d_eau < 0.75 * case) & (libre > 0), np.minimum(g, lit + 1.0), g)
    # Enveloppe : berges au-dessus de l'eau, puis un couloir à pente douce le long de chaque route.
    bas = np.where(d_eau < 700, lit + 2.0 - 900.0 * (d_eau / 700.0) ** 4, -1e9)
    plafond = np.full((N, N), 1e9)
    trajets = []
    for r in OFFICIEL["routes"]:
        if r["id"] == "montee_des_pelerins":
            continue
        p = courbe(r["points"], 40.0)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        y = profil_doux(lire(cible, p[:, 0], p[:, 1]), s, PENTE_ROUTE)
        for q in trajets:  # une route qui en rejoint une autre la rejoint à son altitude
            d, k = cKDTree(q[:, :2]).query(p)
            for i in np.flatnonzero(d < 60)[::3]:
                y = np.clip(y, q[k[i], 2] - PENTE_ROUTE * np.abs(s - s[i]), q[k[i], 2] + PENTE_ROUTE * np.abs(s - s[i]))
        trajets.append(np.column_stack([p, y]))
    tout = np.vstack(trajets)
    d_route, k_route = plus_proche(tout[:, :2])
    y_route = tout[k_route, 2]
    ecart = 4.0 + np.maximum(0, d_route - 70.0) * 0.42 + np.maximum(0, d_route - 500.0) * 1.5 + (1 - libre) * 1e4
    bas, plafond = np.maximum(bas, y_route - ecart), np.minimum(plafond, y_route + ecart)
    # Versant de la Montée des Pèlerins : 2 000 studs de montée sur 2 300 de distance, face ravinée de couloirs.
    (ax_, az_, ay_), (bx_, bz_, by_) = PELERINS["bas"], PELERINS["haut"]
    longue = math.hypot(bx_ - ax_, bz_ - az_)
    ux_, uz_ = (bx_ - ax_) / longue, (bz_ - az_) / longue
    avance = ((xw - ax_) * ux_ + (zw - az_) * uz_) / longue
    travers = (xw - ax_) * uz_ - (zw - az_) * ux_
    couloirs = 26.0 * np.sin(travers / 71.0 + 1.6 * fbm(2.0, 6, 40, 94)) * np.sin(np.pi * np.clip(avance, 0, 1)) ** 0.5
    plan_ = ay_ + (by_ - ay_) * np.clip(avance, 0, 1) + couloirs
    hors = np.maximum(np.abs(travers) - PELERINS["demi"] - 40.0, 0) + longue * np.maximum(np.maximum(-avance, avance - 1.0), 0)
    jeu = 12.0 + hors * (0.8 + 0.25 * fbm(1.8, 14, 60, 96))
    jeu = np.where(hors < 900, np.maximum(jeu, 12.0), 1e9)
    bas, plafond = np.maximum(bas, plan_ - jeu), np.minimum(plafond, np.maximum(plan_ + jeu, bas))
    poids = libre * (0.3 + 0.7 * lieux)
    fixe = libre <= 0
    bas, plafond = np.where(fixe, -1e9, bas), np.where(fixe, 1e9, np.maximum(plafond, bas))
    g, aire = eroder(np.where(land, np.maximum(cible, bas), g) * (~fixe) + avant * fixe, cible, base, force, pente * case, np.where(fixe, 0.0, poids),
                     bas, plafond, PASSES, diffusion=0.10 * (1 - haut))
    c["aire"] = aire
    return g, dict(locals())


if __name__ == "__main__":
    print("module appelé par relief.py")
