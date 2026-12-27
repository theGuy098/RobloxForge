"""Retouches dirigées du continent (REFONTE_CARTE §2, §6, §7.8), appelées par relief.py. Tout est en studs du jeu.

Ordre : 1. grande forme (chaînes, volcan, massif de la cathédrale) ; 2. sol des villes ; 3. érosion, qui donne crêtes
et vallées et se plie aux villes, aux rivières et aux routes ; 4. pièces taillées à la main : cratère, terrasse de la cathédrale, mésas,
dunes. Le Val d'Aube, déjà sculpté dans la place, est repris à l'identique de val_daube_fige.npz.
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
PENTE_VILLE, PALIER = 0.10, 0.45  # pente du sol d'une ville (une rue suit la pente sans peine), part rangée en paliers
AMPLEUR = 75.0                 # écart d'altitude au plus entre le centre d'une ville et ses quartiers (studs)
PERCHEES = ("cruxmont", "brasillon")  # villes de falaise : l'eau et le lac sont en contrebas, pas au bout d'une pente
QUAI = 5.0                     # altitude d'un quai au bord de la mer
VILLES_FIGEES = os.path.join(ICI, "villes_figees.npz")  # écrit par tools/carte/figer_villes.py ; repris à l'identique
PASSES = 70                    # passes d'érosion
FORCE = 0.10                   # creusement d'une case qui ne draine qu'elle-même
VOLCAN = {"x": 11000.0, "z": 5250.0, "haut": 2350.0, "large": 1750.0, "levre": 330.0, "fond": 1500.0}
PELERINS = {"bas": (11000.0, -19390.0, 220.0), "haut": (11060.0, -17110.0, 2000.0), "demi": 470.0}  # x, z, y du versant
CATHEDRALE_Y = 2000.0          # au-dessus de la mer de nuages (1 400 à 1 600)
BIBLIOTHEQUE_Y = 103.0         # altitude officielle du quartier des Savoirs
COLS_BAS = {"pas_des_roseaux": 560.0, "col_gele": 300.0}  # altitude du chemin au col (studs)
PHARE = (-27000.0, 3500.0)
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


def borner_pente(a, pas):
    """Relief le plus proche de `a` dont deux cases voisines ne diffèrent jamais de plus de `pas` (1,41 en diagonale)."""
    def enveloppe(b):
        while True:
            suivant = b
            for di, dj, k in ((1, 0, 1), (0, 1, 1), (1, 1, 1.414), (1, -1, 1.414)):
                for signe in (1, -1):
                    voisin = np.roll(suivant, (di * signe, dj * signe), axis=(0, 1)) + k * pas
                    if di:
                        voisin[0 if di * signe > 0 else -1] = np.inf
                    if dj:
                        voisin[:, 0 if dj * signe > 0 else -1] = np.inf
                    suivant = np.minimum(suivant, voisin)
            if np.array_equal(suivant, b):
                return b
            b = suivant
    return 0.5 * (enveloppe(a) - enveloppe(-a))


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

    def bruit(sigma, graine):
        """Bosses rondes d'une taille donnée (en cases), écart-type 1."""
        b = ndi.gaussian_filter(np.random.default_rng(graine).standard_normal((N, N)), sigma, mode="wrap")
        return b / b.std()

    def plus_proche(p):
        d, k = cKDTree(p).query(grille)
        return d.reshape(N, N), k.reshape(N, N)

    def rectangle(cx, cz, large, long_, rond=0.0):
        """Distance signée au bord d'un rectangle d'axes x et z, coins arrondis."""
        qx, qz = np.abs(xw - cx) - large / 2 + rond, np.abs(zw - cz) - long_ / 2 + rond
        return np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - rond

    fige = np.load(os.path.join(ICI, "val_daube_fige.npz"))
    zx0, zx1, zz0, zz1 = fige["zone"]
    libre = lisse01(135.0, 1100.0, np.maximum(np.abs(xw - (zx0 + zx1) / 2) - (zx1 - zx0) / 2, np.abs(zw - (zz0 + zz1) / 2) - (zz1 - zz0) / 2))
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

    # Lits trop hauts : une rivière descend au creux du pays qu'elle traverse, sinon elle coulerait sur une digue.
    # Le Fleuve d'Aube et le ruisseau passent au Val d'Aube : ils ne bougent pas.
    creux = ndi.minimum_filter(ndi.gaussian_filter(g, 2.0), size=17)
    for nom, p in c["river_paths"].items():
        if nom in ("fleuve_d_aube", "ruisseau_du_val"):
            continue
        y = c["river_bed"][nom] * JEU
        vers = np.minimum(y, np.where(lire(d_lac, *(p * JEU).T) < 60, y, lire(creux, *(p * JEU).T) - 3.0))
        vers = np.maximum(np.minimum.accumulate(ndi.gaussian_filter1d(vers, 2, mode="nearest")), y[-1])
        pas = np.hypot(*np.diff(p * JEU, axis=0).T)
        pres_lac = lire(d_lac, *(p * JEU).T) < 150
        tete = np.logical_and.accumulate(pres_lac)  # la source, tant qu'elle n'a pas quitté son lac
        vers = np.where(tete, y, vers)
        for i in range(1, len(vers)):  # une cascade, pas un gouffre : la sortie d'un lac garde sa rive
            vers[i] = max(vers[i], vers[i - 1] - 0.16 * pas[i - 1])
        c["river_bed"][nom] = np.minimum(vers, y) / JEU
    # En ville haut perchée, la rivière reste au niveau des rues, puis tombe en cascades au-delà du bord.
    for ville, nom in (("cruxmont", "riviere_verte"), ("brasillon", "riviere_de_braise")):
        v = next(q for q in OFFICIEL["villes"] if q["id"] == ville)
        p, ancien = c["river_paths"][nom] * JEU, c["river_bed"][nom] * JEU
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        r = np.hypot(p[:, 0] - v["x"], p[:, 1] - v["z"])
        dedans = r < v["rayon"] * 0.95
        milieu = s[r.argmin()]
        y = ancien.copy()
        y[dedans] = v["altitude"] - 12.0 - 0.05 * (s[dedans] - milieu)
        for i in range(np.flatnonzero(dedans)[-1] + 1, len(y)):
            y[i] = max(ancien[i], y[i - 1] - 0.55 * (s[i] - s[i - 1]))
        c["river_bed"][nom] = np.maximum(np.minimum.accumulate(y), ancien[-1]) / JEU
    lit = np.concatenate([c["river_bed"][k] * JEU for k in c["river_paths"]])[k_eau]

    # Côte : des baies et des caps, taillés dans la terre seulement ; ports, lieux, routes et embouchures sont épargnés.
    d_officiel = plus_proche(np.vstack([courbe(r["points"], 40.0) for r in OFFICIEL["routes"] if r["id"] != "montee_des_pelerins"]))[0]
    entaille = 900.0 * np.clip(0.8 * bruit(15, 1) + 0.4 * bruit(5, 2) + 0.12 * bruit(2, 3) - 0.1, 0, 2.2) * villes * lisse01(100, 700, d_eau) * lisse01(250, 1100, d_officiel) * lieux
    baie = land & (cote_mer < entaille) & (libre >= 1)
    nappe, _ = ndi.label(baie | ~land)  # une baie touche la mer : pas de mare isolée
    baie &= nappe == nappe[0, 0]
    g = np.where(baie, -6.0 - np.minimum((entaille - cote_mer) * 0.05, 24.0), g)
    land = land & ~baie
    c["water"][baie] = 1
    cote_mer = np.minimum(cote_mer, ndi.distance_transform_edt(~baie) * case)

    # 1. Grande forme : les chaînes montent, le volcan et le massif de la cathédrale s'ajoutent.
    masse = ndi.gaussian_filter(g, 3.0)
    calme = libre * lieux * villes * lisse01(150.0, 1300.0, d_officiel) * lisse01(60.0, 700.0, d_eau)
    hausse = par_region(0) * GAIN * np.maximum(masse - PIED * 0.75, 0) * lisse01(PIED * 0.75, 800.0, masse)
    g = g + ndi.gaussian_filter(hausse * calme, 1.4) * (calme > 0)
    rv = np.hypot(xw - VOLCAN["x"], zw - VOLCAN["z"])
    g = np.maximum(g, np.where(rv < 5500, VOLCAN["haut"] * np.exp(-(rv / VOLCAN["large"]) ** 1.15), -1e9))
    cath = next(b for b in OFFICIEL["batiments_geants"] if b["id"] == "cathedrale")
    d_cath = rectangle(cath["x"], cath["z"], cath["emprise"][0] + 200, cath["emprise"][1] + 200, 500.0)
    massif = CATHEDRALE_Y * np.exp(-(np.maximum(d_cath, 0) / 1500.0) ** 1.25)
    g = np.where(d_cath < 4200, np.maximum(np.minimum(g, CATHEDRALE_Y + 200 + 0.6 * np.maximum(d_cath, 0)), massif), g)
    # Versant de la Montée des Pèlerins : 2 000 studs de montée sur 2 300 de distance, face ravinée de couloirs.
    (ax_, az_, ay_), (bx_, bz_, by_) = PELERINS["bas"], PELERINS["haut"]
    longue = math.hypot(bx_ - ax_, bz_ - az_)
    ux_, uz_ = (bx_ - ax_) / longue, (bz_ - az_) / longue
    avance = ((xw - ax_) * ux_ + (zw - az_) * uz_) / longue
    travers = (xw - ax_) * uz_ - (zw - az_) * ux_
    couloirs = 20.0 * np.sin(travers / 71.0 + 1.6 * fbm(2.0, 6, 40, 94)) * np.sin(np.pi * np.clip(avance, 0, 1)) ** 0.5
    plan_ = ay_ + (by_ - ay_) * np.clip(avance, 0, 1) + couloirs
    hors = np.maximum(np.abs(travers) - PELERINS["demi"] - 40.0, 0) + longue * np.maximum(np.maximum(-avance, avance - 1.0), 0)
    g = np.where(hors < 2500, np.maximum(g, plan_ - 60.0 - hors * 0.85), g)
    # Bosses moyennes : elles brouillent les grandes pentes, l'eau y trouve des chemins tortueux.
    g = g + land * libre * 0.10 * np.clip(g, 0, 900) * bruit(3.5, 4) * villes
    cible = np.where(land, flou(g, 3.6, land), g)

    # Rives des lacs : pleines tout autour, doux glacis. La rive exacte, irrégulière, est dessinée par CarteRelief.
    # Loin des terrains figés, cette rive s'écarte davantage du cercle (WIDE_BAY) : l'anneau de rive y est plus large.
    bas, plafond = np.full((N, N), -1e9), np.full((N, N), 1e9)
    liste = os.path.join(ICI, "villes_figees.json")
    figees = json.load(open(liste, encoding="utf-8")) if os.path.exists(liste) else {}
    d_fige = np.min([np.maximum(np.maximum(a - xw, xw - b), np.maximum(e - zw, zw - f_)) for a, b, e, f_ in [(zx0, zx1, zz0, zz1), *figees.values()]], axis=0)
    rive_libre = lisse01(0.0, 900.0, d_fige)
    for lk in c["LACS"]:
        r_, niveau = lk["r"] * JEU, lk["niveau"] * JEU
        d = np.hypot(xw - lk["c"][0] * JEU, zw - lk["c"][1] * JEU) - r_
        w_ = r_ * (0.12 + 0.20 * rive_libre)
        anneau = (d > -w_) & land
        bas = np.where(anneau, np.maximum(bas, niveau + 2.0 - np.maximum(0, d - w_ - 100) * 0.25), bas)
        plafond = np.where(anneau, np.minimum(plafond, niveau + 4.0 + np.maximum(0, d - 0.85 * w_) * 0.20 + np.maximum(0, d - 0.85 * w_ - 200.0) * 1.2), plafond)
        d_lac = np.where(np.abs(d) < w_ + 1, np.where(anneau, np.maximum(d_lac, 1.0), d_lac), d_lac)

    # 2. Villes : un sol où l'on bâtit. Pente bornée partout, paliers doux, port au ras de l'eau, altitude officielle
    # au centre. Les villes du Val d'Aube (déjà sculptées) n'en sont pas. L'érosion viendra se raccorder autour.
    bib = next(b for b in OFFICIEL["batiments_geants"] if b["id"] == "bibliotheque")
    d_bib = np.maximum(rectangle(bib["x"], bib["z"], bib["emprise"][0] + 80, bib["emprise"][1] + 80, 150.0), 0)
    for v in OFFICIEL["villes"]:
        if v["id"] not in TERRASSES:
            continue
        marche, garde = TERRASSES[v["id"]]
        r = np.hypot(xw - v["x"], zw - v["z"])
        k = int(v["rayon"] * 1.7 / case) + 6
        ci, cj = int((v["z"] + E) / case), int((v["x"] + E) / case)
        f = np.s_[max(ci - k, 0):ci + k + 1, max(cj - k, 0):cj + k + 1]
        y0 = float(v["altitude"])
        a = (cible[f] - lire(cible, [v["x"]], [v["z"]])[0]) * garde
        a = y0 + AMPLEUR * np.tanh(ndi.gaussian_filter(a, 2.0) / AMPLEUR)  # de vraies ondulations, pas un cône
        # Terre seule : la côte est une borne basse, pas une pente à respecter.
        a = np.where(land[f], np.minimum(a, QUAI + cote_mer[f] * 0.10), QUAI)
        perchee = v["id"] in PERCHEES
        berge = np.where(d_eau[f] < 900, lit[f] + 4.0 + np.maximum(0, d_eau[f] - 45.0) * (0.9 if perchee else 0.14), 1e9)
        for _ in range(2):  # l'eau commande : la pente se règle, l'eau reprend sa place, la pente se règle encore
            if not perchee:
                a = np.minimum(np.clip(a, bas[f], plafond[f]), berge)
            a = borner_pente(a, PENTE_VILLE * case)
        a = np.minimum(np.clip(a, bas[f], plafond[f]), berge)
        a = np.maximum(a, np.where(d_eau[f] < 500, lit[f] + 3.0 - np.maximum(0, d_eau[f] - 120.0) * 0.3, -1e9))
        if v["id"] == "aureval":
            a = np.where(d_bib[f] < 1500, np.clip(a, BIBLIOTHEQUE_Y - d_bib[f] * PENTE_VILLE, BIBLIOTHEQUE_Y + d_bib[f] * PENTE_VILLE), a)
        if not perchee:
            a = borner_pente(a, PENTE_VILLE * case)
            a = ndi.gaussian_filter(a, 0.8)
        a += (y0 - float(a[ci - f[0].start, cj - f[1].start])) * np.exp(-(r[f] / 350.0) ** 2)
        q = (a - y0) / marche  # paliers : la moitié de la montée se fait sur la moitié du chemin
        e = q - np.round(q)
        a = y0 + marche * (np.round(q) + e * (1 - PALIER) + PALIER * 0.5 * np.sign(e) * lisse01(0.12, 0.5, np.abs(e)))
        a = np.maximum(a, 3.0)
        # Le terrain bâti s'arrête à un bord irrégulier ; au-delà, la montagne reprend vite ses droits.
        dedans = v["rayon"] * 0.95 * (1 + np.clip(0.11 * bruit(9, 10)[f] + 0.05 * bruit(3, 11)[f], -0.08, 0.35))
        ouvert = np.maximum(0, r[f] - dedans)
        jeu = ouvert * 0.35 + np.maximum(0, ouvert - 250) * 1.2 + (1 - libre[f]) ** 2 * 400
        cible[f] = np.where(land[f], cible[f] + (a - cible[f]) * (1 - lisse01(dedans, dedans * 1.6, r[f])) * (libre[f] > 0), cible[f])
        sel = land[f] & (r[f] < dedans + 1500)
        bas[f] = np.where(sel, np.maximum(bas[f], a - jeu), bas[f])
        plafond[f] = np.where(sel, np.maximum(np.minimum(plafond[f], a + jeu), bas[f]), plafond[f])

    # Auréval touche au Val d'Aube, dont les bosses serrées s'arrêtent net à z = 1 652. Au nord de cette ligne, seul
    # l'écart d'altitude est rattrapé, en pente douce : des rues descendent de la porte sud, au lieu de murs.
    ib = int(np.flatnonzero(zw[:, 0] <= zz0 - 135)[-1])
    colonnes = lisse01(zx0 - 100, zx0 + 400, xw[0]) * (1 - lisse01(zx1 - 400, zx1 + 100, xw[0]))
    saut = avant[ib + 1] - cible[ib + 1]
    accord = avant.copy()
    for i in range(ib, ib - int(1500 / case), -1):
        loin_ = (ib + 1 - i) * case
        reste = ndi.gaussian_filter1d(saut, 0.45 * (ib + 1 - i)) * (1 - lisse01(0.0, 1300.0, loin_))
        pente_douce = cible[i] + reste
        accord[i] = avant[i] + (pente_douce - avant[i]) * colonnes
        large = 3.0 + (1 - colonnes) * 1e4
        bas[i] = np.where(d_eau[i] > 160, np.maximum(bas[i], accord[i] - large), bas[i])
        plafond[i] = np.where(colonnes > 0.5, np.maximum(np.where(d_eau[i] > 160, accord[i] + large, plafond[i]), bas[i]), plafond[i])

    # 3. Érosion. Rugosité inégale : de vraies plaines à côté de pays très découpés, jamais un grain uniforme.
    rugueux = np.exp(0.8 * np.clip(fbm(2.6, 2, 11, 80), -1.8, 1.5))
    haut = lisse01(300.0, 1000.0, cible)
    force = FORCE * par_region(1, 8) * (rugueux * (1 - haut) + haut * 1.5)
    versant = par_region(2, 8) * (0.85 + 0.25 * rugueux.clip(0, 1.6))
    pente = (versant * (1 - haut) + 1.12 * haut) * (1 + 0.13 * fbm(1.6, 24, 110, 82)) * (1 + 0.10 * bruit(1.2, 5)).clip(0.7, 1.4)
    eau_fixe = land & (d_eau < 0.75 * case) & (libre > 0)
    base = ~land | eau_fixe | (d_lac < 0)
    # Enveloppe : berges au-dessus de l'eau, puis un couloir à pente douce le long de chaque route.
    bas = np.maximum(bas, np.where((d_eau < 700) & (d_lac > 0), lit + 2.0 - 900.0 * (d_eau / 700.0) ** 4, -1e9))
    trajets = []
    for r in OFFICIEL["routes"]:
        montee = r["id"] == "montee_des_pelerins"
        p = courbe(r["points"][:5] if montee else r["points"], 40.0)
        s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        y = profil_doux(lire(cible, p[:, 0], p[:, 1]), s, PENTE_ROUTE)
        for col in OFFICIEL["cols"]:  # cols taillés par relief.py : la route n'en remonte pas le fond
            k = int(np.hypot(p[:, 0] - col["x"], p[:, 1] - col["z"]).argmin())
            if col["id"] in COLS_BAS and np.hypot(p[k, 0] - col["x"], p[k, 1] - col["z"]) < 700:
                y = np.minimum(y, COLS_BAS[col["id"]] + PENTE_ROUTE * 1.3 * np.abs(s - s[k]))
        if montee:  # la Montée arrive au pied de son versant
            y = np.clip(y, PELERINS["bas"][2] - 0.13 * (s[-1] - s), PELERINS["bas"][2] + 0.13 * (s[-1] - s))
        for q in trajets:  # une route qui en rejoint une autre la rejoint à son altitude
            d, k = cKDTree(q[:, :2]).query(p)
            for i in np.flatnonzero(d < 60)[::3]:
                y = np.clip(y, q[k[i], 2] - PENTE_ROUTE * np.abs(s - s[i]), q[k[i], 2] + PENTE_ROUTE * np.abs(s - s[i]))
        trajets.append(np.column_stack([p, y]))
    tout = np.vstack(trajets)
    d_route, k_route = plus_proche(tout[:, :2])
    y_route = tout[k_route, 2]
    ecart = 4.0 + np.maximum(0, d_route - 70.0) * 0.42 + np.maximum(0, d_route - 400.0) * 1.5 + (1 - libre) ** 2 * 400 + (1 - villes) * 400
    bas = np.maximum(bas, np.minimum(y_route - ecart, plafond))
    plafond = np.maximum(np.minimum(plafond, y_route + ecart), bas)
    jeu = np.where(hors < 1500, 10.0 + hors * np.clip(1.3 + 0.4 * fbm(1.8, 14, 60, 96), 0.7, 2.2) + np.maximum(0, hors - 300) * 1.5, 1e9)
    bas = np.maximum(bas, plan_ - jeu)
    plafond = np.maximum(np.minimum(plafond, plan_ + jeu), bas)
    json.dump(PELERINS, open(os.path.join(ICI, "..", "..", "docs", "carte", "versant_pelerins.json"), "w", encoding="utf-8"))
    fixe = libre <= 0
    bas, plafond = np.where(fixe, -1e9, bas), np.where(fixe, 1e9, plafond)
    depart = accord * (1 - libre) + cible * libre
    depart = np.where(eau_fixe, np.minimum(depart, lit + 1.0), depart)
    depart = np.where(~land | (d_lac < 0), np.where(baie, g, avant), np.where(base, depart, np.clip(depart, bas, plafond)))
    g, c["aire"] = eroder(depart, cible, base, force, pente * case, 1 - (1 - libre * (0.35 + 0.65 * lieux)) ** 3, bas, plafond, PASSES,
                          diffusion=0.10 * (1 - haut) * libre)

    # Les lignes d'eau et de crête serpentent : le relief libre est lu à côté de sa place, d'une à deux cases.
    souple = libre * lieux * villes * lisse01(150.0, 700.0, d_route) * lisse01(100.0, 400.0, d_eau) * lisse01(50, 400, d_lac) * lisse01(80.0, 500.0, cote_mer) * lisse01(300.0, 700.0, hors)
    ii, jj = np.mgrid[0:N, 0:N].astype(float)
    ii += souple * (1.4 * bruit(5, 6) + 0.6 * bruit(1.8, 7))
    jj += souple * (1.4 * bruit(5, 8) + 0.6 * bruit(1.8, 9))
    g = np.where(souple > 0, ndi.map_coordinates(g, [ii, jj], order=1, mode="nearest"), g)

    # 4. Pièces taillées. Les sommets s'étirent jusqu'à SOMMET : les crêtes s'affinent sans que les versants grossissent.
    loin = libre * villes * lieux * lisse01(200.0, 900.0, d_route)
    etire = lisse01(0.0, 1500.0, d_cath) * loin * lisse01(300.0, 900.0, hors)
    k = (SOMMET - 1100.0) / max(float((g * (etire > 0.9)).max()) - 1100.0, 1.0)
    g = np.where(g > 1100, g + (g - 1100) * (k - 1) * etire, g)
    # Colline du Phare des Brisants : relevée pour que le feu se voie des quais de Mareval.
    g = g + 60.0 * np.exp(-(np.hypot(xw - PHARE[0], zw - PHARE[1]) / 270.0) ** 2) * land
    # Cratère : une lèvre ébréchée, un fond plat.
    levre = VOLCAN["levre"] * (1 + 0.18 * fbm(1.8, 20, 80, 98))
    g = np.where(rv < VOLCAN["levre"] * 2.2, np.minimum(g, VOLCAN["fond"] + 380.0 * np.clip(rv / levre, 0, 2.4) ** 2.4), g)
    # Terrasse de la cathédrale : plate sous le bâtiment, au bord rongé, bordée de parois et d'éperons.
    # Au-delà de l'emprise, des épaules inégales descendent en gradins : le massif n'a plus ni angle ni bord droit.
    brut = np.maximum(rectangle(cath["x"], cath["z"], cath["emprise"][0] + 60, cath["emprise"][1] + 60, 90.0), 0)
    epaule = np.clip(330.0 + 330.0 * bruit(6, 12) + 130.0 * bruit(2.5, 13), 25.0, 1050.0) * lisse01(120.0, 520.0, hors)
    bord = np.maximum(brut - epaule, 0)
    gradin = np.minimum(brut, epaule) * 0.16
    gradin = gradin + 14.0 * np.sin(gradin / 14.0 * 2 * np.pi) / (2 * np.pi) * 0.9
    raideur = np.clip(1.1 + 0.45 * fbm(1.8, 20, 70, 92), 0.6, 1.9)
    g = np.where(bord < 1500, np.clip(g, CATHEDRALE_Y - gradin - bord * raideur - np.maximum(0, bord - 500) * 3, CATHEDRALE_Y - gradin * (brut > 0) + brut * 0.10 + bord * 0.9), g)
    # Mésas des Steppes d'Ocre : tables et gradins de grès.
    steppe = ndi.gaussian_filter((reg == REG_IDS.index("steppes_d_ocre")).astype(float), 5) * land
    champ = fbm(2.3, 5, 30, 100)
    table = steppe * lisse01(0.0, 0.5, champ - np.quantile(champ[steppe > 0.5], 1 - MESAS["part"])) * loin * lisse01(40, 130, g) * lisse01(200, 700, d_eau) * (d_lac > 300)
    q = (g + 25.0 * fbm(2.0, 20, 60, 102)) / MESAS["palier"]
    e = q - np.floor(q)
    g = g + (MESAS["palier"] * (np.floor(q) + lisse01(0.62, 0.98, e)) - g) * 0.85 * ndi.gaussian_filter(table, 1.0)
    # Dunes : une nappe de sable adoucie, puis de grandes dunes couchées par le vent (versant long, face raide).
    ds = (reg == REG_IDS.index("mer_de_sable")) & land
    coeur = np.minimum(np.hypot(xw + 1500, zw - 20300), np.hypot(xw - 2500, zw - 24500))
    note = -coeur / 9000.0 + 0.45 * fbm(2.2, 4, 26, 84) - 1.2 * np.maximum(0, g - 260) / 260
    note = np.where(ds & (cote_mer > 700) & (libre > 0.99) & (d_eau > 260) & (d_lac > 350), note, -99.0)
    seuil = np.sort(note[ds])[int((1 - DUNES["part"]) * ds.sum())]
    erg = ndi.gaussian_filter((note > seuil).astype(float), 1.6)
    corridor = lisse01(70.0, 420.0, d_route) * villes * lieux
    nappe = ndi.gaussian_filter(g, 420.0 / case)
    g = np.where(ds, g + (nappe * 0.55 + g * 0.45 - g) * erg * corridor, g)
    phase = (xw * math.cos(DUNES["vent"]) + zw * math.sin(DUNES["vent"]) + 260.0 * fbm(2.4, 6, 40, 86)) / DUNES["longueur"]
    f = phase - np.floor(phase)
    vague = np.where(f < 0.7, lisse01(0, 0.7, f), 1 - lisse01(0.7, 1.0, f))
    g = g + DUNES["hauteur"] * np.clip(0.75 + 0.4 * fbm(2.0, 14, 60, 88), 0.15, 1.4) * (vague - 0.35) * erg * corridor
    np.save(os.path.join(ICI, "sortie", "erg.npy"), (erg * corridor > 0.4))
    np.save(os.path.join(ICI, "sortie", "aire.npy"), c["aire"].astype(np.float32))

    # 5. Val d'Aube, puis villes figées : reprises à l'identique.
    out = np.where(land, np.maximum(g / JEU, 1.0), np.where(baie, g / JEU, h)).astype(np.float32)
    out[(d_lac < 0) & land] = h[(d_lac < 0) & land]
    s = np.s_[int(fige["i0"]):int(fige["i0"]) + fige["hauteur"].shape[0], int(fige["j0"]):int(fige["j0"]) + fige["hauteur"].shape[1]]
    # Au-delà de deux cases du Val, plus aucune case ne pèse sur lui : la bordure de l'extrait peut se raccorder.
    ecart = float(np.abs(out[s] - fige["hauteur"])[libre[s] <= 0].max())
    assert ecart < 0.01, f"la retouche déborde sur le Val d'Aube ({ecart:.2f})"
    out[s] = np.where(libre[s] <= 0, fige["hauteur"], out[s])
    if os.path.exists(VILLES_FIGEES):
        v = np.load(VILLES_FIGEES)
        w = lisse01(0.0, 1.0, v["poids"])
        out = np.where(w > 0, out + (v["hauteur"] - out) * w, out).astype(np.float32)
        out = np.where(v["poids"] >= 1, v["hauteur"], out)
    for v in OFFICIEL["villes"]:
        dans = (np.hypot(xw - v["x"], zw - v["z"]) < v["rayon"] * 0.9) & land & (d_lac > 0) & (libre > 0.99)
        if dans.any():
            q = np.hypot(*np.gradient(out * JEU, case))[dans]
            print(f"{v['id']} : pente médiane {np.median(q):.2f}, 90 % {np.percentile(q, 90):.2f}, 99 % {np.percentile(q, 99):.2f}")
    pic = np.unravel_index(np.argmax(out), out.shape)
    print(f"sommet {out.max() * JEU:.0f} en ({xw[pic]:.0f}, {zw[pic]:.0f}) ; dunes {(erg * corridor > 0.4)[ds].mean() * 100:.0f} % de la Mer de Sable ; "
          f"terre au-dessus de 1 400 : {(out * JEU > 1400).sum() * case * case / 1e6:.1f} km2")
    return out
