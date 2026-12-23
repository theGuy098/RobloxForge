"""Étape 5 de la refonte de la carte : villes, routes, donjons, fissure d'or, à l'échelle finale (60 km de large).

Entrées : simulations/carte/sortie/{plan_champs.npz,hauteur.npy,eau.npy} (étapes 2 et 3) et docs/carte/plan_regions.json.
Sorties : docs/plan_directeur/donnees/carte_orrevane.json et docs/plan_directeur/images/carte_orrevane.png.

Échelle : le plan dessiné fait 120 000 studs de large, le continent final 60 000. Toutes les positions et les
altitudes de ce fichier sont donc celles du plan x 0,5 (mêmes pentes). Repère : x = est, z = sud, nord = -z, centre (0, 0).
Déterministe. Les emplacements ont été choisis en cherchant la pente la plus douce dans la bonne région ; les routes
sont les chemins les moins coûteux sur le relief (pente au carré, ponts trois fois plus chers, régions interdites évitées).

    python3 simulations/carte/villes_routes.py
"""
import json
import os

import matplotlib
matplotlib.use("Agg")
import matplotlib.patheffects as pe
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.colors import LightSource, to_rgb
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..")
SORTIE = os.path.join(ICI, "sortie")
DEST = os.path.join(RACINE, "docs", "plan_directeur")
ECHELLE = 0.5
MARCHE, COURSE, MONTURE = 16, 26, 35  # studs/s (ProgressionData, MountData : 1,5 à 2,4 fois la marche)
LAC_MIROIR = (-4500, -6500, 2400)  # agrandi : la Tour de la Guilde s'y dresse sur son île

champs = np.load(os.path.join(SORTIE, "plan_champs.npz"))
haut = np.load(os.path.join(SORTIE, "hauteur.npy"))
eau = np.load(os.path.join(SORTIE, "eau.npy"))
reg = champs["region_idx"]
EXT = float(champs["ext"][0])
N = haut.shape[0]
cellule = 2 * EXT / (N - 1)
plan = json.load(open(os.path.join(RACINE, "docs", "carte", "plan_regions.json"), encoding="utf-8"))
rivieres = json.load(open(os.path.join(RACINE, "docs", "carte", "rivieres.json"), encoding="utf-8"))
IDS = [r["id"] for r in plan["regions"]]
gz, gx = np.gradient(haut, cellule)
pente = np.hypot(gx, gz)
axe = np.linspace(-EXT, EXT, N) * ECHELLE
pas = axe[1] - axe[0]
X, Z = np.meshgrid(axe, axe)
# Correction du plan : la crête de la Dorsale Boréale devient la vraie frontière. Tout ce que le plan dessiné classait
# en Marches Sylvestres au nord de la crête passe en Couronne Blanche (on change de région en franchissant le col).
crete = np.interp(X, [-18000, -9000, 0, 9000, 16500], [-15000, -16500, -16000, -17000, -14500])
reg = np.where((reg == IDS.index("marches_sylvestres")) & (Z < crete), IDS.index("couronne_blanche"), reg)
mer = eau == 1
lac = (eau == 2) | (np.hypot(X - LAC_MIROIR[0], Z - LAC_MIROIR[1]) < LAC_MIROIR[2])


def ind(x, z):
    return int(round((z + EXT * ECHELLE) / pas)), int(round((x + EXT * ECHELLE) / pas))


def region_de(x, z):
    k = reg[ind(x, z)]
    return IDS[k] if k >= 0 else "mer"


def altitude(x, z):
    return int(round(float(haut[ind(x, z)]) * ECHELLE))


# id : nom, x, z, rayon, type, région, niveaux conseillés
VILLES = {
    "aureval": ("Auréval", -1000, -1000, 4000, "capitale", "val_d_aube", (1, 200)),
    "val_daube": ("Val d'Aube", -250, 7150, 900, "grand_village", "val_d_aube", (1, 10)),
    "brechemoulin": ("Brèchemoulin", -2950, 5050, 600, "village", "val_d_aube", (8, 20)),
    "hautepine": ("Hautépine", -1000, -10750, 1700, "ville", "marches_sylvestres", (15, 40)),
    "port_de_mareval": ("Port-de-Mareval", -27450, 1000, 1700, "ville", "cote_des_brisants", (20, 50)),
    "anse_aux_mouettes": ("Anse-aux-Mouettes", -25300, 11950, 600, "village", "cote_des_brisants", (25, 45)),
    "croquevase": ("Croquevase", 17250, 16600, 1700, "ville", "basses_fanges", (35, 65)),
    "selvent": ("Selvent", -15000, 11750, 1500, "ville", "steppes_d_ocre", (45, 80)),
    "cantelame": ("Cantelame", -1500, 20300, 1700, "ville", "mer_de_sable", (70, 105)),
    "vigile_sur_neige": ("Vigile-sur-Neige", 5850, -21900, 1600, "ville", "couronne_blanche", (90, 135)),
    "feuillancre": ("Feuillancre", 24700, -8250, 1600, "ville", "verte_demesure", (100, 140)),
    "cruxmont": ("Cruxmont", 16700, -4850, 1400, "ville", "verte_demesure", (110, 150)),
    "brasillon": ("Brasillon", 13700, 8350, 1300, "ville", "terres_de_braise", (120, 165)),
    "dernier_feu": ("Dernier-Feu", -9650, -9150, 500, "camp", "confins_brises", (160, 200)),
}
GEANTS = [
    {"id": "tour_guilde", "nom": "Tour de la Guilde des Lames d'Azur", "x": -3800, "z": -5400, "emprise": [1120, 1500],
     "note": "ile du Lac Miroir, a 1 100 studs du quai ; facade tournee vers Aureval (rotation d'environ 30 degres)"},
    {"id": "bibliotheque", "nom": "Grande Bibliotheque d'Aureval", "x": 700, "z": -2600, "emprise": [2520, 2680],
     "note": "quartier des Savoirs, au nord-est d'Aureval ; facade au sud"},
    {"id": "cathedrale", "nom": "Cathedrale de la Braise Premiere", "x": 9500, "z": -16500, "emprise": [2240, 2370],
     "note": "terrasse taillee dans le massif, au-dessus de la mer de nuages ; facade au sud"},
]
REPERES = [
    ("colosse_tombe", "Le Colosse tombé", -100, 7450, "val_d_aube"),
    ("cime_des_herons", "Cime des Hérons", -3000, -12000, "marches_sylvestres"),
    ("phare_des_brisants", "Phare des Brisants", -27000, 3500, "cote_des_brisants"),
    ("souche_noyee", "Souche Noyée", 17250, 16600, "basses_fanges"),
    ("kourgane", "Kourgane du Premier Khan", -14500, 2000, "steppes_d_ocre"),
    ("sphinge", "Sphinge Ensablée", 3000, 22500, "mer_de_sable"),
    ("pic_sans_nom", "Pic Sans-Nom", 1000, -22750, "couronne_blanche"),
    ("temple_colosse", "Temple-Colosse", 22500, -6000, "verte_demesure"),
    ("mont_ardent", "Mont Ardent", 11000, 5250, "terres_de_braise"),
    ("enclume_fendue", "Enclume Fendue", -20500, -20000, "confins_brises"),
]
DONJONS = [
    ("cave_qui_respire", "La Cave qui respire", -3150, 5300, "val_d_aube", 0),
    ("souterrains_de_la_sylve", "Souterrains de la Sylve", -3900, -12900, "marches_sylvestres", 1),
    ("galeries_du_phare", "Galeries du Phare", -27000, 3500, "cote_des_brisants", 2),
    ("marais_des_noyes", "Marais des Noyés", 20400, 19400, "basses_fanges", 3),
    ("kourgane_khan", "Kourgane du Premier Khan", -14500, 2000, "steppes_d_ocre", 4),
    ("archives_ensablees", "Archives Ensablées", 3000, 22500, "mer_de_sable", 5),
    ("col_gele", "Col Gelé", 600, -17200, "couronne_blanche", 6),
    ("temple_colosse", "Temple-Colosse", 22500, -6000, "verte_demesure", 7),
    ("faille_ardente", "Faille d'Ardent", 11000, 5250, "terres_de_braise", 7),
    ("enclume_fendue", "Enclume Fendue", -20500, -20000, "confins_brises", 8),
    ("cathedrale", "Cathédrale de la Braise Première", 9500, -16500, "couronne_blanche", 8),
]
COLS = [
    ("col_du_midi", "Col du Midi", -4500, 11500, "existant"), ("pas_des_roseaux", "Pas des Roseaux", 900, 11300, "a_creer"),
    ("col_de_l_est", "Col de l'Est", 7000, 11500, "existant"), ("col_gele", "Col Gelé", 600, -17200, "a_abaisser"),
    ("col_du_couchant", "Col du Couchant", -20650, -7000, "existant"), ("col_du_sel", "Col du Sel", -20500, 7000, "existant"),
    ("col_du_primat", "Col du Primat", 6000, -16750, "existant"), ("col_du_fer", "Col du Fer", 17250, -4000, "existant"),
]


def cout(interdit=(), seuil=0.18, abaisse=(), lourd=()):
    p = ndi.uniform_filter(pente, 3)
    c = 1 + (p / seuil) ** 2
    c[eau == 3] *= 3
    for x, z, r, f in abaisse:
        c = np.where(np.hypot(X - x, Z - z) < r, 1 + (c - 1) * f, c)
    for i in lourd:
        c = np.where(reg == IDS.index(i), c * 4, c)
    bloque = mer | lac
    for i in interdit:
        bloque |= reg == IDS.index(i)
    c = np.minimum(c, 60)
    c[bloque] = 1e6
    return c


def chemin(c, a, b):
    (i0, j0), (i1, j1) = ind(*a), ind(*b)
    m = 90
    a0, a1 = max(0, min(i0, i1) - m), min(N, max(i0, i1) + m)
    b0, b1 = max(0, min(j0, j1) - m), min(N, max(j0, j1) + m)
    s = c[a0:a1, b0:b1]
    n, k = s.shape
    idx = np.arange(n * k).reshape(n, k)
    lignes, colonnes, poids = [], [], []
    for u, v, l in ((idx[:, :-1], idx[:, 1:], 1), (idx[:-1], idx[1:], 1),
                    (idx[:-1, :-1], idx[1:, 1:], 2 ** 0.5), (idx[:-1, 1:], idx[1:, :-1], 2 ** 0.5)):
        w = (s.flat[u.ravel()] + s.flat[v.ravel()]) / 2 * l
        lignes += [u.ravel(), v.ravel()]
        colonnes += [v.ravel(), u.ravel()]
        poids += [w, w]
    g = coo_matrix((np.concatenate(poids), (np.concatenate(lignes), np.concatenate(colonnes))), shape=(n * k, n * k)).tocsr()
    dep, arr = idx[i0 - a0, j0 - b0], idx[i1 - a0, j1 - b0]
    _, prec = dijkstra(g, indices=dep, return_predecessors=True)
    p = [arr]
    while p[-1] != dep:
        p.append(prec[p[-1]])
    return [(float(axe[b0 + q % k]), float(axe[a0 + q // k])) for q in p[::-1]]


def longueur(p):
    return sum(np.hypot(x1 - x0, z1 - z0) for (x0, z0), (x1, z1) in zip(p[:-1], p[1:]))


def simplifie(p, tol=140.0):
    if len(p) < 3:
        return p
    (x0, z0), (x1, z1) = p[0], p[-1]
    l = np.hypot(x1 - x0, z1 - z0) or 1
    d = [abs((x1 - x0) * (z0 - z) - (x0 - x) * (z1 - z0)) / l for x, z in p]
    k = int(np.argmax(d))
    return [p[0], p[-1]] if d[k] < tol else simplifie(p[:k + 1], tol)[:-1] + simplifie(p[k:], tol)


ROUTES = [
    # id, nom, de, vers, coût, chapitre où le joueur la découvre
    ("route_du_festival", "Route du Festival", "val_daube", "brechemoulin", "base", 0),
    ("route_de_la_farine", "Route de la Farine", "brechemoulin", "aureval", "base", 0),
    ("route_de_la_sylve", "Route de la Sylve", "aureval", "hautepine", "base", 1),
    ("route_de_l_ouest", "Route de l'Ouest", "aureval", "port_de_mareval", "base", 2),
    ("corniche_des_brisants", "Corniche des Brisants", "port_de_mareval", "anse_aux_mouettes", "base", 2),
    ("route_des_roseaux", "Route des Roseaux", "val_daube", "croquevase", "roseaux", 3),
    ("route_des_caravanes", "Route des Caravanes", "aureval", "selvent", "base", 4),
    ("route_du_sel", "Route du Sel", "selvent", "anse_aux_mouettes", "base", 4),
    ("route_du_midi", "Route du Midi", "brechemoulin", "cantelame", "base", 5),
    ("piste_du_sel_brule", "Piste du Sel brûlé", "selvent", "cantelame", "base", 5),
    ("piste_du_mirage", "Piste du Mirage", "cantelame", "croquevase", "base", 5),
    ("route_du_gel", "Route du Gel", "hautepine", "vigile_sur_neige", "raide", 6),
    ("montee_des_pelerins", "Montée des Pèlerins", "vigile_sur_neige", "cathedrale", "pelerins", 6),
    ("route_de_l_est", "Route de l'Est", "aureval", "cruxmont", "raide", 7),
    ("route_des_racines", "Route des Racines", "cruxmont", "feuillancre", "raide", 7),
    ("route_du_fer", "Route du Fer", "brasillon", "cruxmont", "braise", 7),
    ("route_de_braise", "Route de Braise", "croquevase", "brasillon", "braise", 7),
    ("sentier_du_dernier_feu", "Sentier du Dernier Feu", "aureval", "dernier_feu", "confins", 8),
]
COUTS = {
    "base": cout(("terres_de_braise", "confins_brises"), 0.16, (), ("mer_de_sable", "verte_demesure")),
    "raide": cout(("terres_de_braise", "confins_brises"), 0.25),
    "roseaux": cout(("terres_de_braise", "mer_de_sable", "confins_brises"), 0.25, ((700, 11300, 1700, 0.12),)),
    "pelerins": cout(("confins_brises",), 0.3, ((9500, -16500, 2500, 0.3),)),
    "braise": cout(("confins_brises", "val_d_aube"), 0.3),
    "confins": cout(("terres_de_braise",), 0.16),
}


def position(ident):
    if ident in VILLES:
        return VILLES[ident][1:3]
    g = next(g for g in GEANTS if g["id"] == ident)
    return g["x"], g["z"]


def calcule_routes():
    res, traces = [], {}
    for ident, nom, a, b, c, chap in ROUTES:
        p = chemin(COUTS[c], position(a), position(b))
        l = longueur(p)
        assert not any(mer[ind(*q)] for q in p), nom
        postes, avant = [], region_de(*p[0])
        for x, z in p:
            r = region_de(x, z)
            if r != avant:
                postes.append({"x": round(x), "z": round(z), "de": avant, "vers": r})
                avant = r
        milieu = p[len(p) // 2]
        res.append({"id": ident, "nom": nom, "de": a, "vers": b, "chapitre": chap, "longueur": int(round(l, -1)),
                    "minutes": {"marche": round(l / MARCHE / 60, 1), "course": round(l / COURSE / 60, 1), "monture": round(l / MONTURE / 60, 1)},
                    "milieu": [int(round(milieu[0], -1)), int(round(milieu[1], -1))], "passages_de_region": postes,
                    "points": [[int(round(x, -1)), int(round(z, -1))] for x, z in simplifie(p)]})
        traces[ident] = p
    return res, traces


def brise(a, b, graine, amplitude=0.11, etapes=5):
    """Ligne brisée façon éclair entre deux points (graine fixe)."""
    rng = np.random.default_rng(graine)
    p = [np.array(a, float), np.array(b, float)]
    for _ in range(etapes):
        q = [p[0]]
        for u, v in zip(p[:-1], p[1:]):
            d = v - u
            q += [(u + v) / 2 + np.array([-d[1], d[0]]) * rng.uniform(-amplitude, amplitude), v]
        p = q
    return [[int(round(x, -1)), int(round(z, -1))] for x, z in p]


def fissure():
    tronc_pts = [(-250, 7150), (-1400, 1200), (900, -5200), (1200, -10400), (9500, -16500)]
    tronc = []
    for i, (a, b) in enumerate(zip(tronc_pts[:-1], tronc_pts[1:])):
        tronc += brise(a, b, 40 + i, 0.10, 4)[(1 if i else 0):]
    depart = {"cote_des_brisants": (-1400, 1200), "steppes_d_ocre": (-1400, 1200), "mer_de_sable": (-250, 7150), "basses_fanges": (-250, 7150),
              "marches_sylvestres": (1200, -10400), "terres_de_braise": (-1400, 1200), "verte_demesure": (900, -5200),
              "confins_brises": (900, -5200)}
    cible = {r: (x, z) for _, _, x, z, r in REPERES}
    chap = {"marches_sylvestres": 1, "cote_des_brisants": 2, "basses_fanges": 3, "steppes_d_ocre": 4, "mer_de_sable": 5,
            "verte_demesure": 7, "terres_de_braise": 7, "confins_brises": 8}
    br = [{"region": r, "chapitre": chap[r], "points": brise(depart[r], cible[r], 70 + i, 0.12, 4)} for i, r in enumerate(depart)]
    return {"altitude": 9000, "tronc": tronc, "branches": br,
            "note": "dessinee cote client, orientee depuis la position reelle ; une branche se referme quand le joueur finit son chapitre"}


REGIONS = {
    "val_d_aube": ("Prologue", "aucune : la seule région sans danger de climat", "#cfe0a4"),
    "marches_sylvestres": ("Chapitre 1", "brume : on perd ses repères hors des sentiers balisés", "#7fae7c"),
    "cote_des_brisants": ("Chapitre 2", "marées : des passages s'ouvrent et se ferment", "#8fc3cc"),
    "basses_fanges": ("Chapitre 3", "vase et vapeurs : le sol ralentit, l'air empoisonne la nuit", "#90a585"),
    "steppes_d_ocre": ("Chapitre 4", "vent : il porte, il freine, il donne la direction des bêtes", "#e2c98a"),
    "mer_de_sable": ("Chapitre 5", "chaleur le jour, tempêtes de sable, froid la nuit", "#f0dca6"),
    "couronne_blanche": ("Chapitre 6", "froid : il faut se réchauffer, manger, s'équiper", "#eef2f5"),
    "verte_demesure": ("Chapitre 7", "hauteur : lianes, ponts et pluies qui changent les chemins", "#5fa06c"),
    "terres_de_braise": ("Chapitre 7", "air brûlant et coulées : le chemin change après chaque éruption", "#d98a62"),
    "confins_brises": ("Chapitre 8", "fractures : la gravité et le temps se dérèglent par endroits", "#a489ae"),
}


def donnees(routes):
    regions = []
    for r in plan["regions"]:
        chap, regle, _ = REGIONS[r["id"]]
        regions.append({"id": r["id"], "nom": r["nom"], "centre": [int(r["x"] * ECHELLE), int(r["z"] * ECHELLE)],
                        "niveaux": r["niveaux"], "etape": chap, "regle": regle})
    villes = []
    for i, (nom, x, z, r, t, rg, niv) in VILLES.items():
        d = np.hypot(X - x, Z - z) < r
        assert region_de(x, z) == rg, (nom, region_de(x, z))
        villes.append({"id": i, "nom": nom, "type": t, "x": x, "z": z, "rayon": r, "region": rg, "niveaux": list(niv),
                       "altitude": altitude(x, z), "pente_mediane": round(float(np.median(pente[d])), 2),
                       "part_eau": round(float((mer | lac | (eau == 3))[d].mean()), 2)})
    for i, nom, x, z, rg in REPERES:
        assert region_de(x, z) == rg, (nom, region_de(x, z))
    for i, nom, x, z, rg, _ in DONJONS:
        assert region_de(x, z) == rg, (nom, region_de(x, z))
    lacs = [{"id": "lac_miroir", "nom": "Lac Miroir", "x": LAC_MIROIR[0], "z": LAC_MIROIR[1], "rayon": LAC_MIROIR[2],
             "note": "agrandi (1 300 dans le plan reduit)"}]
    lacs += [{"id": l["id"], "nom": l["nom"], "x": int(l["c"][0] * ECHELLE), "z": int(l["c"][1] * ECHELLE), "rayon": int(l["r"] * ECHELLE)}
             for l in plan["lacs"] if l["id"] != "lac_miroir"]
    return {
        "version": 1, "genere_par": "simulations/carte/villes_routes.py", "unite": "studs", "repere": "x = est, z = sud, nord = -z, centre (0, 0)",
        "largeur": 60000, "rayon_moyen": 30000, "echelle_du_plan_dessine": ECHELLE,
        "vitesses": {"marche": MARCHE, "course": COURSE, "monture_moyenne": MONTURE},
        "regions": regions, "villes": villes, "batiments_geants": GEANTS,
        "reperes": [{"id": i, "nom": n, "x": x, "z": z, "region": r} for i, n, x, z, r in REPERES],
        "donjons": [{"id": i, "nom": n, "x": x, "z": z, "region": r, "chapitre": c} for i, n, x, z, r, c in DONJONS],
        "cols": [{"id": i, "nom": n, "x": x, "z": z, "etat": e} for i, n, x, z, e in COLS],
        "lacs": lacs, "routes": routes, "fissure": fissure(),
    }


def dessine(d, traces):
    plt.rcParams["font.family"] = "DejaVu Serif"
    fig, ax = plt.subplots(figsize=(19, 18), dpi=110)
    ivoire, encre, orc = "#f3ead6", "#3a2a1c", "#d9a520"
    fig.patch.set_facecolor(ivoire)
    img = np.zeros(haut.shape + (3,))
    img[:] = to_rgb("#a9cbd6")
    prof = ndi.distance_transform_edt(mer) * pas
    img[mer] = np.array(to_rgb("#a9cbd6")) * (1 - 0.16 * np.clip(prof / 6000, 0, 1))[mer][:, None]
    for k, i in enumerate(IDS):
        img[reg == k] = to_rgb(REGIONS[i][2])
    for c in range(3):  # frontières fondues
        flou = ndi.gaussian_filter(np.where(mer, np.nan_to_num(img[..., c]), img[..., c]), 3)
        img[..., c] = np.clip(np.where(mer, img[..., c], flou), 0, 1)
    ombre = LightSource(315, 42).hillshade(np.where(mer, 0, haut), vert_exag=1.6, dx=cellule, dy=cellule)
    img = np.where(mer[..., None], img, np.clip(img * (0.52 + 0.62 * ombre[..., None]), 0, 1))
    neige = np.clip((haut - 2300) / 900, 0, 1)[..., None]
    img = np.clip(np.where(mer[..., None], img, img * (1 - 0.75 * neige) + 0.75 * neige), 0, 1)
    img[lac] = to_rgb("#6fb0c6")
    e = EXT * ECHELLE
    ax.imshow(img, extent=(-e, e, e, -e), interpolation="bilinear")
    ax.contour(X, Z, np.where(mer, 0, 1), levels=[0.5], colors=[encre], linewidths=1.6)
    for k in range(len(IDS)):
        ax.contour(X, Z, (reg == k).astype(float), levels=[0.5], colors=[encre], linewidths=0.5, linestyles="dotted", alpha=0.6)
    for r in rivieres.values():
        p = np.array(r["points"])[:, :2] * ECHELLE
        ax.plot(p[:, 0], p[:, 1], color="#5a9fba", lw=2.2, solid_capstyle="round")
    for i, p in traces.items():
        q = np.array(p)
        q = np.column_stack([ndi.gaussian_filter1d(q[:, 0], 2, mode="nearest"), ndi.gaussian_filter1d(q[:, 1], 2, mode="nearest")])
        ax.plot(q[:, 0], q[:, 1], color=ivoire, lw=3.6, alpha=0.85, solid_capstyle="round")
        ax.plot(q[:, 0], q[:, 1], color="#7a4a22", lw=1.7, ls=(0, (4, 1.6)))
    for b in d["fissure"]["branches"]:
        p = np.array(b["points"])
        ax.plot(p[:, 0], p[:, 1], color="#fff3c4", lw=3.2, alpha=0.55)
        ax.plot(p[:, 0], p[:, 1], color=orc, lw=1.3, alpha=0.95)
    p = np.array(d["fissure"]["tronc"])
    for l, c, a in ((13, "#fff0b0", 0.35), (7, "#ffd95a", 0.75), (2.6, "#fffbe6", 1)):
        ax.plot(p[:, 0], p[:, 1], color=c, lw=l, alpha=a, solid_joinstyle="miter")
    halo = [pe.withStroke(linewidth=3.4, foreground=ivoire)]
    for r in d["regions"]:
        x, z = r["centre"]
        dx, dz = {"val_d_aube": (-3300, 10300), "marches_sylvestres": (4700, 1500), "cote_des_brisants": (1500, -8200), "steppes_d_ocre": (-700, 2600),
                  "mer_de_sable": (1500, 4600), "basses_fanges": (1700, 6600), "terres_de_braise": (-1700, -3600), "couronne_blanche": (-3400, -2300),
                  "verte_demesure": (1700, -6200), "confins_brises": (900, 2400)}[r["id"]]
        ax.text(x + dx, z + dz, r["nom"].upper(), ha="center", va="center", fontsize=14.5, color=encre, alpha=0.88, style="italic",
                fontweight="bold", path_effects=[pe.withStroke(linewidth=3, foreground=ivoire, alpha=0.75)])
        ax.text(x + dx, z + dz + 900, f"niveaux {r['niveaux'][0]} à {r['niveaux'][1]} · {r['etape'].lower()}", ha="center", va="center",
                fontsize=9.5, color=encre, path_effects=[pe.withStroke(linewidth=2.4, foreground=ivoire, alpha=0.8)])
    for r in d["reperes"]:
        if r["id"] in ("souche_noyee", "colosse_tombe"):
            continue
        ax.plot(r["x"], r["z"], marker="^", ms=11, color="#8a5a2b", mec=ivoire, mew=1.4)
        ha, ox, oz = {"kourgane": ("center", 0, 1100), "phare_des_brisants": ("left", 500, 300), "pic_sans_nom": ("right", -500, 0),
                      "cime_des_herons": ("right", -500, -300), "mont_ardent": ("right", -500, 300)}.get(r["id"], ("center", 0, 1100))
        ax.text(r["x"] + ox, r["z"] + oz, r["nom"], ha=ha, va="center", fontsize=9.5, color="#5b3a1a", path_effects=halo)
    for v in d["villes"]:
        x, z = v["x"], v["z"]
        grand = {"capitale": 1, "ville": 1, "grand_village": 0, "village": 0, "camp": 0}[v["type"]]
        ax.add_patch(plt.Circle((x, z), v["rayon"], fc=ivoire, ec=encre, lw=1.5, alpha=0.55))
        ax.plot(x, z, marker="s" if grand else "o", ms=11 if v["type"] == "capitale" else (8 if grand else 6.5), color="#b3261e", mec=ivoire, mew=1.4)
        ha, ox, oz = {"aureval": ("center", -900, 1300), "val_daube": ("left", 1050, 0), "brechemoulin": ("right", -750, 0), "dernier_feu": ("center", 0, -1000),
                      "port_de_mareval": ("left", 1900, -300), "anse_aux_mouettes": ("left", 800, 0), "vigile_sur_neige": ("left", 1800, -200),
                      "cruxmont": ("right", -1500, 700)}.get(v["id"], ("center", 0, -v["rayon"] - 550))
        ax.text(x + ox, z + oz, v["nom"], ha=ha, va="center", fontsize=17 if v["type"] == "capitale" else (13 if grand else 11), fontweight="bold",
                color=encre, path_effects=halo)
    for g, (ha, ox, oz) in zip(d["batiments_geants"], (("right", -800, -300), ("left", 750, -200), ("left", 900, 0))):
        ax.plot(g["x"], g["z"], marker="*", ms=21, color=orc, mec=encre, mew=1.1)
        court = {"tour_guilde": "Tour de la Guilde", "bibliotheque": "Bibliothèque", "cathedrale": "Cathédrale"}[g["id"]]
        ax.text(g["x"] + ox, g["z"] + oz, court, ha=ha, va="center", fontsize=11.5, fontweight="bold", color="#7a5200", path_effects=halo)
    ax.text(LAC_MIROIR[0] - 700, LAC_MIROIR[1] - 1350, "Lac Miroir", fontsize=9, color="#1f4e5f", ha="center", style="italic")
    ax.plot([-29000, -19000], [29200, 29200], color=encre, lw=3)
    ax.text(-24000, 28500, "10 km  (10 000 studs)", ha="center", fontsize=11, color=encre)
    ax.text(-24000, 30300, "10 min à pied · 5 min à monture", ha="center", fontsize=9.5, color=encre)
    ax.annotate("N", xy=(29000, -30800), xytext=(29000, -27300), ha="center", va="center", fontsize=17, fontweight="bold", color=encre,
                arrowprops=dict(arrowstyle="-|>", color=encre, lw=2.4))
    ax.set_title("ORREVANE · premier continent", fontsize=30, color=encre, fontweight="bold", pad=16)
    ax.set_xlim(-32000, 32000)
    ax.set_ylim(31500, -31500)
    ax.set_xticks([])
    ax.set_yticks([])
    for s in ax.spines.values():
        s.set(color=orc, linewidth=4)
    from matplotlib.lines import Line2D
    leg = [Line2D([], [], marker="s", ls="", ms=9, color="#b3261e", label="ville"), Line2D([], [], marker="o", ls="", ms=7, color="#b3261e", label="village, camp"),
           Line2D([], [], marker="*", ls="", ms=16, color=orc, mec=encre, label="bâtiment géant"),
           Line2D([], [], marker="^", ls="", ms=10, color="#8a5a2b", label="repère de région"),
           Line2D([], [], color="#7a4a22", lw=2, ls=(0, (4, 1.6)), label="route"), Line2D([], [], color="#e8b52c", lw=4, label="fissure d'or (dans le ciel)")]
    ax.legend(handles=leg, loc="lower right", fontsize=11, facecolor=ivoire, edgecolor=orc, framealpha=0.95)
    fig.tight_layout()
    fig.savefig(os.path.join(DEST, "images", "carte_orrevane.png"), facecolor=ivoire)


if __name__ == "__main__":
    for s in ("donnees", "images"):
        os.makedirs(os.path.join(DEST, s), exist_ok=True)
    liste, traces = calcule_routes()
    tout = donnees(liste)
    with open(os.path.join(DEST, "donnees", "carte_orrevane.json"), "w", encoding="utf-8") as f:
        json.dump(tout, f, ensure_ascii=False, indent=1)
    dessine(tout, traces)
    for r in liste:
        m = r["minutes"]
        print(f"{r['nom']:24s} {r['longueur'] / 1000:5.1f} km  marche {m['marche']:4.1f}  course {m['course']:4.1f}  monture {m['monture']:4.1f}  "
              f"{[(q['de'][:8], q['vers'][:8], q['x'], q['z']) for q in r['passages_de_region']]}")
