"""Étape 6 de la refonte de la carte : lieux importants de chaque région, quartiers d'Auréval, frontières et lignes de vue.

S'appuie sur villes_routes.py (mêmes entrées, même échelle : continent de 60 km de large, plan dessiné x 0,5).
Ajoute à docs/plan_directeur/donnees/carte_orrevane.json les clés `lieux`, `quartiers_aureval`, `frontieres`, `vues`
et dessine docs/plan_directeur/images/carte_lieux.png.

Chaque lieu est placé dans la bonne région sur le meilleur point qui respecte ses critères (pente, hauteur locale,
eau, distance à la route, aux villes et aux autres lieux). Déterministe : mêmes entrées, mêmes positions.

    python3 simulations/carte/villes_routes.py && python3 simulations/carte/lieux.py
"""
import json
import os

import matplotlib.patheffects as pe
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.colors import LightSource, to_rgb
from scipy import ndimage as ndi

import villes_routes as v

DONNEES = os.path.join(v.DEST, "donnees", "carte_orrevane.json")
X, Z, pas = v.X, v.Z, v.pas
H = np.where(v.mer, 0, v.haut * v.ECHELLE)
terre = ~v.mer & ~v.lac


def distance(masque):
    return ndi.distance_transform_edt(~masque) * pas


# Proéminence locale : hauteur au-dessus de la moyenne des environs (rayon ~1 200 studs). Positif = colline, négatif = creux.
relief_local = H - ndi.gaussian_filter(H, 1200 / pas)
d_riviere, d_lac, d_mer = distance((v.eau == 3) & ~v.mer), distance(v.lac), distance(v.mer)

# id, nom, région, catégorie, critères, rôle dans le jeu. Critères : pente (max), haut (+1 colline, -1 creux), route (min, max),
# riviere / lac / mer (distance max), autour ((x, z), rayon max), eloigne (distance min aux villes, en plus de leur rayon).
LIEUX = [
    # Val d'Aube
    ("champ_des_lueurs", "Champ des Lueurs", "val_d_aube", "regional", dict(pente=0.3, route=(100, 900), autour=((-250, 5600), 1500)),
     "les lanternes tombées la nuit du ciel brisé, chacune porte un nom ; petites histoires en étapes"),
    ("haute_garde", "Tour de Haute-Garde", "val_d_aube", "majeur", dict(pente=0.6, haut=1, route=(150, 1400), autour=((-3000, 3000), 2600)),
     "première vue sur Auréval, la Tour et la fissure"),
    ("ferme_des_sorel", "Ferme brûlée des Sorel", "val_d_aube", "regional", dict(pente=0.35, haut=-1, route=(900, 3000), autour=((-3500, 8800), 2500)),
     "la première marque arrachée, il y a douze ans ; enquête"),
    ("pont_des_noces", "Pont-Cassé de l'Aube", "val_d_aube", "regional", dict(pente=0.5, riviere=300, route=(0, 700), autour=((-4300, 8300), 1800)),
     "premier petit chantier à réparer ensemble"),
    # Marches Sylvestres
    ("scierie_noire", "Scierie noire", "marches_sylvestres", "a_tenir", dict(pente=0.35, riviere=700, route=(200, 2200), autour=((-1500, -13500), 3000)),
     "lieu de guerre de guildes : bois rares"),
    ("cloches_a_brume", "Relais des Cloches à brume", "marches_sylvestres", "regional", dict(pente=0.35, route=(0, 250), autour=((-500, -6500), 1800)),
     "halte de la Route de la Sylve : la cloche guide dans le brouillard"),
    ("pierres_qui_boivent", "Cercle des Pierres-qui-boivent", "marches_sylvestres", "majeur", dict(pente=0.3, route=(1500, 5000), autour=((4200, -9000), 2800)),
     "clairière féerique ; l'Étoile violette y passe la nuit"),
    ("souche_de_l_apprentie", "Souche de l'Apprentie", "marches_sylvestres", "secret", dict(pente=0.4, haut=-1, route=(1200, 4000), autour=((-3300, -9800), 2200)),
     "la première lame d'Ysaline (indice d'histoire)"),
    # Côte des Brisants
    ("cimetiere_des_nefs", "Cimetière des Nefs", "cote_des_brisants", "a_tenir", dict(pente=0.7, mer=350, route=(0, 3000), autour=((-26500, 7000), 3000)),
     "lieu de guerre de guildes : épaves ouvertes à marée basse"),
    ("arches_du_geant", "Arches du Géant", "cote_des_brisants", "majeur", dict(mer=350, haut=1, autour=((-28500, -4500), 4000)),
     "arches marines géantes, passage à marée basse"),
    ("hameau_sous_la_maree", "Hameau sous la marée", "cote_des_brisants", "secret", dict(pente=0.3, mer=500, autour=((-22500, 16500), 4500)),
     "village englouti que l'on visite une heure par cycle"),
    ("semaphore_haut_vent", "Sémaphore de Haut-Vent", "cote_des_brisants", "majeur", dict(pente=0.9, haut=1, route=(200, 2500), autour=((-23500, -3500), 3500)),
     "première vue sur la mer en arrivant de l'est"),
    # Steppes d'Ocre
    ("arbre_aux_rubans", "Arbre aux Rubans", "steppes_d_ocre", "majeur", dict(pente=0.3, haut=1, route=(100, 1500), autour=((-10500, 7500), 2500)),
     "arbre seul, visible à des kilomètres ; on y noue une promesse"),
    ("salines_hautes", "Salines hautes", "steppes_d_ocre", "a_tenir", dict(pente=0.3, lac=700, autour=((-16500, 14500), 2500)),
     "lieu de guerre de guildes : sel et cristaux"),
    ("moulins_de_la_digue", "Moulins de la Digue", "steppes_d_ocre", "donjon_facultatif", dict(pente=0.35, lac=900, autour=((-13200, 16500), 2500)),
     "donjon existant (Meunier Fendu)"),
    ("dix_mille_lances", "Champ des Dix Mille Lances", "steppes_d_ocre", "majeur", dict(pente=0.3, route=(300, 3000), autour=((-14500, -2500), 3000)),
     "ancienne bataille : lances géantes plantées dans l'herbe"),
    ("pont_du_couchant", "Pont du Couchant", "steppes_d_ocre", "chantier", dict(route=(0, 700), haut=-1, autour=((-18000, 8500), 2600)),
     "grand chantier : pont sur le canyon, raccourcit la Route du Sel"),
    # Mer de Sable
    ("toits_de_verre", "Toits de Verre", "mer_de_sable", "secret", dict(pente=0.3, route=(1500, 6000), autour=((-7000, 24000), 3500)),
     "ville ensevelie que seules les grandes tempêtes découvrent"),
    ("trois_palmes", "Oasis des Trois-Palmes", "mer_de_sable", "a_tenir", dict(pente=0.25, haut=-1, route=(300, 2600), autour=((3600, 18600), 2600)),
     "lieu de guerre de guildes : eau et plantes du désert"),
    ("vallee_des_obelisques", "Vallée des Obélisques", "mer_de_sable", "majeur", dict(pente=0.3, haut=-1, route=(300, 3500), autour=((-2500, 14500), 3000)),
     "l'ombre des obélisques montre un chemin à une heure précise"),
    ("caravane_figee", "Caravane figée", "mer_de_sable", "regional", dict(pente=0.3, route=(300, 3000), autour=((-9000, 18500), 3200)),
     "une caravane entière prise dans le verre de foudre"),
    # Basses-Fanges
    ("tourbiere_aux_lanternes", "Tourbière aux Lanternes", "basses_fanges", "a_tenir", dict(pente=0.25, haut=-1, route=(200, 2500), autour=((12800, 15500), 2800)),
     "lieu de guerre de guildes : tourbe et plantes d'alchimie"),
    ("champignons_rois", "Clairière des Champignons-rois", "basses_fanges", "majeur", dict(pente=0.3, route=(800, 5000), autour=((21500, 12500), 3500)),
     "forêt de champignons géants ; le Vieux Mycélien"),
    ("sanctuaire_des_murmurants", "Sanctuaire des Murmurants", "basses_fanges", "secret", dict(pente=0.35, haut=-1, route=(1800, 6000), autour=((14500, 21500), 3000)),
     "lieu caché de la faction, attaqué ou sauvé selon le choix du chapitre 3"),
    ("sept_cloches", "Jetée des Sept Cloches", "basses_fanges", "regional", dict(mer=500, pente=0.4, autour=((23500, 20500), 4000)),
     "sept cloches, une pour chaque devise"),
    # Terres de Braise
    ("forge_ancienne", "Forge ancienne d'Ardent", "terres_de_braise", "a_tenir", dict(pente=0.7, route=(200, 4500), autour=((16200, 5200), 2800)),
     "lieu de guerre de guildes : trempe au feu vivant"),
    ("plaine_des_cheminees", "Plaine des Cheminées", "terres_de_braise", "majeur", dict(pente=0.6, haut=-1, autour=((7800, 8300), 2600)),
     "fumerolles et geysers qui parlent avant l'éruption"),
    ("bassins_de_soufre", "Bassins de Soufre", "terres_de_braise", "regional", dict(pente=0.7, haut=-1, autour=((12500, 1500), 3000)),
     "bassins de couleur en escalier, soin et poison"),
    ("nid_du_phenix", "Nid du Phénix", "terres_de_braise", "secret", dict(haut=1, autour=((8500, 3300), 2500)),
     "ce qui passe se reforge : quête rare"),
    # Couronne Blanche
    ("refuge_des_trois_feux", "Refuge des Trois-Feux", "couronne_blanche", "regional", dict(pente=0.8, route=(0, 350), autour=((9800, -20000), 2200)),
     "halte de la Montée des Pèlerins"),
    ("fonderie_de_givre", "Fonderie de givre", "couronne_blanche", "a_tenir", dict(pente=0.7, route=(300, 3500), autour=((2600, -19300), 2600)),
     "lieu de guerre de guildes : métaux froids"),
    ("escalier_des_nuages", "Escalier des Nuages", "couronne_blanche", "majeur", dict(haut=1, autour=((-4500, -20500), 3500)),
     "marches de l'Âge des Sceaux qui montent dans le vide"),
    ("fjord_des_ames", "Fjord des Âmes claires", "couronne_blanche", "regional", dict(pente=0.6, mer=600, autour=((-3000, -26500), 4500)),
     "bras de mer gelé : le chant sous la glace"),
    # Verte Démesure et massif de Cruxmont
    ("mine_du_fer_chantant", "Mine du Fer-Chantant", "verte_demesure", "a_tenir", dict(pente=0.9, haut=1, route=(200, 3500), autour=((14300, -6800), 2600)),
     "lieu de guerre de guildes : fer chantant"),
    ("galerie_muree", "Galerie murée", "verte_demesure", "donjon_facultatif", dict(pente=0.9, route=(100, 2500), autour=((17500, -2700), 1700)),
     "donjon existant à rouvrir (Contremaître de Fer, Matriarche des galeries)"),
    ("ceiba_mere", "Ceiba-Mère", "verte_demesure", "majeur", dict(pente=0.35, route=(300, 4000), autour=((21500, -11000), 3000)),
     "arbre géant à trois étages de vie"),
    ("cent_marches", "Cascade aux Cent Marches", "verte_demesure", "majeur", dict(riviere=500, route=(100, 3000), autour=((23800, -3200), 3500)),
     "cascade en terrasses, escalier de temple dessous"),
    ("jardin_des_idoles", "Jardin des Idoles", "verte_demesure", "regional", dict(pente=0.4, route=(500, 5000), autour=((26000, 2500), 3500)),
     "les mêmes colosses que celui du Val d'Aube, debout, bras ouverts"),
    # Confins Brisés
    ("village_arrete", "Village arrêté", "confins_brises", "majeur", dict(pente=0.4, autour=((-14000, -12500), 3000)),
     "un village figé à l'instant où on l'a réparé (chapitre 8)"),
    ("foret_renversee", "Forêt renversée", "confins_brises", "majeur", dict(pente=0.5, autour=((-11500, -19500), 3500)),
     "arbres et pierres suspendus, gravité faible"),
    ("champ_des_geants", "Champ des Géants", "confins_brises", "majeur", dict(pente=0.45, autour=((-22000, -13500), 3500)),
     "armes et os de titans, bataille de l'Âge des Sceaux"),
    ("fosse_d_etoiles", "Fosse d'Étoiles", "confins_brises", "regional", dict(haut=-1, autour=((-16500, -23000), 4000)),
     "le ciel est au fond du trou ; le Requin des orbites"),
]

# Quartiers d'Auréval : ouverture progressive. x, z, rayon.
QUARTIERS = [
    ("portes", "Quartier des Portes", -700, 2200, 850, "arrivée du sud, auberges, écuries, passeur", "prologue"),
    ("grand_marche", "Grand Marché et Halle des Échos", -700, -500, 800, "marché de la capitale, halle entre serveurs, banque", "prologue"),
    ("enclumes", "Quartier des Enclumes", -3000, -900, 900, "siège de la Guilde des Enclumes, grandes forges, fonderies", "prologue"),
    ("savoirs", "Quartier des Savoirs", 700, -2600, 1700, "Grande Bibliothèque, écoles, copistes, papetiers", "prologue (étages publics)"),
    ("quais", "Quais du Miroir", -2700, -3650, 750, "port du lac, bac et pont vers la Tour de la Guilde", "chapitre 1"),
    ("tisserands", "Quartier des Tisserands", -3000, 900, 800, "tailleurs, teinturiers, tanneurs, boutiques à louer", "chapitre 2"),
    ("ville_basse", "Ville Basse", -2300, 2200, 700, "marché noir des informations, Sans-Sceau, ruelles", "chapitre 3"),
    ("lices", "Quartier des Lices", 800, 1300, 750, "champ de courses, arène publique, casernes, fêtes", "chapitre 4"),
    ("colline_des_veilleurs", "Colline des Veilleurs", 2150, 350, 750, "hospice, temple de l'aube, Apaisés", "chapitre 6"),
    ("vieille_ville", "Vieille Ville murée", 2100, -900, 600, "ruines de l'Âge des Sceaux sous la fissure", "chapitre 8"),
]


def place(lieux, routes):
    villes = [(b[1], b[2], b[3]) for b in v.VILLES.values()] + [(g["x"], g["z"], max(g["emprise"]) / 2) for g in v.GEANTS]
    libre = terre.copy()
    for x, z, r in villes:
        libre &= np.hypot(X - x, Z - z) > r + 450
    m = np.zeros_like(libre)
    for r in routes:
        for (x0, z0), (x1, z1) in zip(r["points"][:-1], r["points"][1:]):
            for t in np.linspace(0, 1, max(2, int(np.hypot(x1 - x0, z1 - z0) / 30))):
                m[v.ind(x0 + (x1 - x0) * t, z0 + (z1 - z0) * t)] = True
    d_route = distance(m)
    pris = [(x, z) for _, _, x, z, _ in v.REPERES] + [(x, z) for _, _, x, z, _, _ in v.DONJONS]
    res = []
    for ident, nom, reg, cat, c, role in lieux:
        ok = libre & (v.reg == v.IDS.index(reg))
        ok &= ndi.minimum_filter(v.pente, 1) < c.get("pente", 1.6)
        for champ, d in (("riviere", d_riviere), ("lac", d_lac), ("mer", d_mer)):
            if champ in c:
                ok &= d < c[champ]
        if "mer" not in c:
            ok &= d_mer > 500
        if "route" in c:
            ok &= (d_route >= c["route"][0]) & (d_route <= c["route"][1])
        (ax, az), rayon = c["autour"]
        da = np.hypot(X - ax, Z - az)
        ok &= da < rayon
        for x, z in pris:
            ok &= np.hypot(X - x, Z - z) > 1100
        assert ok.any(), f"aucun point possible pour {nom}"
        note = da / rayon + 0.8 * ndi.uniform_filter(v.pente, 3) / c.get("pente", 1.6)
        if c.get("haut"):
            note = note - 1.6 * np.clip(c["haut"] * relief_local / 160, -1, 1)
        i, j = np.unravel_index(np.argmin(np.where(ok, note, 1e9)), note.shape)
        x, z = float(v.axe[j]), float(v.axe[i])
        pris.append((x, z))
        res.append({"id": ident, "nom": nom, "region": reg, "categorie": cat, "x": int(round(x, -1)), "z": int(round(z, -1)),
                    "altitude": int(H[i, j]), "distance_route": int(round(float(d_route[i, j]), -1)), "role": role})
    return res, d_route


def frontieres(routes):
    """Passages gardés entre régions de niveaux très différents."""
    p = {(q["de"], q["vers"], r["id"]): (q["x"], q["z"]) for r in routes for q in r["passages_de_region"]}
    # La Porte de Braise : point de la frontière Val d'Aube / Terres de Braise le plus bas sur l'axe direct Auréval - Brasillon.
    a, b = v.reg == v.IDS.index("val_d_aube"), v.reg == v.IDS.index("terres_de_braise")
    bord = ndi.binary_dilation(a) & b & (np.hypot(X - 4300, Z - 2600) < 2200)
    i, j = np.unravel_index(np.argmin(np.where(bord, H + 300 * v.pente, 1e9)), H.shape)
    porte = (float(v.axe[j]), float(v.axe[i]))
    liste = [
        ("porte_de_braise", "Porte de Braise", *porte, "val_d_aube", "terres_de_braise", "falaise de basalte (Muraille de Cendre), porte close ; s'ouvre au chapitre 7"),
        ("porte_du_midi", "Porte du Midi", *p[("val_d_aube", "mer_de_sable", "route_du_midi")], "val_d_aube", "mer_de_sable", "poste au col, dernière fontaine, stèle des disparus"),
        ("grande_haie", "Grande Haie", *p[("val_d_aube", "verte_demesure", "route_de_l_est")], "val_d_aube", "verte_demesure", "mur d'épines géantes, tunnel végétal, poste des Lames"),
        ("grande_fracture", "Grande Fracture", *p[("steppes_d_ocre", "confins_brises", "sentier_du_dernier_feu")], "steppes_d_ocre", "confins_brises", "le sol s'arrête : dalles flottantes, corde des Passeurs"),
        ("borne_du_couchant", "Borne du Couchant", *p[("val_d_aube", "steppes_d_ocre", "route_de_l_ouest")], "val_d_aube", "steppes_d_ocre", "départ des convois vers la côte, tableau des escortes"),
        ("borne_du_sel", "Borne du Sel", *p[("val_d_aube", "steppes_d_ocre", "route_des_caravanes")], "val_d_aube", "steppes_d_ocre", "départ des caravanes"),
        ("pas_des_roseaux", "Pas des Roseaux", *p[("val_d_aube", "basses_fanges", "route_des_roseaux")], "val_d_aube", "basses_fanges", "gorge à ouvrir : premier grand chantier des joueurs"),
    ]
    return [{"id": i, "nom": n, "x": int(round(x, -1)), "z": int(round(z, -1)), "de": a, "vers": b, "note": t} for i, n, x, z, a, b, t in liste]


def visible(depart, cible, hauteur_cible, oeil=9):
    """Ligne de vue directe sur le relief (hauteurs à l'échelle finale)."""
    (x0, z0), (x1, z1) = depart, cible
    n = max(8, int(np.hypot(x1 - x0, z1 - z0) / (pas * 0.7)))
    t = np.linspace(0, 1, n)
    ii = np.clip(((z0 + (z1 - z0) * t) + v.EXT * v.ECHELLE) / pas, 0, v.N - 1)
    jj = np.clip(((x0 + (x1 - x0) * t) + v.EXT * v.ECHELLE) / pas, 0, v.N - 1)
    sol = ndi.map_coordinates(H, [ii, jj], order=1)
    h0, h1 = sol[0] + oeil, sol[-1] + hauteur_cible
    ligne = h0 + (h1 - h0) * t
    marge = (ligne - sol)[2:-2]
    return bool((marge > 0).all())


def vues(lieux):
    cibles = [("Tour de la Guilde", -3800, -5400, 1764), ("Bibliothèque (dôme)", 700, -2600, 530), ("Cathédrale (flèche)", 9500, -16500, 1230),
              ("Mont Ardent", 11000, 5250, 900), ("Pic Sans-Nom", 1000, -22750, 450), ("Phare des Brisants", -27000, 3500, 240),
              ("Cime des Hérons", -3000, -12000, 420), ("Kourgane", -14500, 2000, 160), ("Sphinge", 3000, 22500, 260),
              ("Temple-Colosse", 22500, -6000, 420), ("Enclume Fendue", -20500, -20000, 700), ("Colosse tombé", -100, 7450, 220),
              ("Souche Noyée", 17250, 16600, 380)]
    points = [(b[0], b[1], b[2]) for b in v.VILLES.values()] + [(l["nom"], l["x"], l["z"]) for l in lieux if l["categorie"] == "majeur"]
    res = {}
    for nom, x, z in points:
        vu = []
        for c, cx, cz, h in cibles:
            d = float(np.hypot(cx - x, cz - z))
            if d > 500 and visible((x, z), (cx, cz), h):
                vu.append({"repere": c, "distance": int(round(d, -2))})
        res[nom] = sorted(vu, key=lambda q: q["distance"])
    return res


def dessine(d, lieux, front):
    plt.rcParams["font.family"] = "DejaVu Serif"
    ivoire, encre, orc = "#f3ead6", "#3a2a1c", "#d9a520"
    fig, ax = plt.subplots(figsize=(19, 18), dpi=110)
    fig.patch.set_facecolor(ivoire)
    img = np.zeros(H.shape + (3,))
    img[:] = to_rgb("#b4d0da")
    for k, i in enumerate(v.IDS):
        img[(v.reg == k) & ~v.mer] = 0.55 * np.array(to_rgb(v.REGIONS[i][2])) + 0.45 * np.array(to_rgb("#f7f0e0"))
    ombre = LightSource(315, 45).hillshade(H, vert_exag=1.5, dx=pas, dy=pas)
    img = np.where(v.mer[..., None], img, np.clip(img * (0.68 + 0.4 * ombre[..., None]), 0, 1))
    img[v.lac] = to_rgb("#7fbacd")
    e = v.EXT * v.ECHELLE
    ax.imshow(img, extent=(-e, e, e, -e), interpolation="bilinear")
    ax.contour(X, Z, np.where(v.mer, 0, 1), levels=[0.5], colors=[encre], linewidths=1.4)
    for k in range(len(v.IDS)):
        ax.contour(X, Z, (v.reg == k).astype(float), levels=[0.5], colors=[encre], linewidths=0.7, linestyles="dotted", alpha=0.7)
    for r in d["routes"]:
        p = np.array(r["points"])
        ax.plot(p[:, 0], p[:, 1], color="#8a6a48", lw=1.6, alpha=0.8)
    halo = [pe.withStroke(linewidth=3, foreground="#fbf6ea")]
    for b in d["villes"]:
        ax.add_patch(plt.Circle((b["x"], b["z"]), b["rayon"], fc="#ffffff", ec=encre, lw=1, alpha=0.45))
        ax.text(b["x"], b["z"], b["nom"], ha="center", va="center", fontsize=9.5, color="#7b1d16", fontweight="bold", path_effects=halo)
    genre = {"majeur": ("^", "#8a5a2b", 11, "lieu majeur (visible de loin)"), "regional": ("o", "#5c7a3a", 8, "lieu régional"),
             "a_tenir": ("P", "#2a6096", 11, "lieu à tenir (guerre de guildes)"), "secret": ("*", orc, 15, "lieu secret (jamais sur la carte du joueur)"),
             "donjon_facultatif": ("X", "#7a3cac", 10, "donjon facultatif"), "chantier": ("H", "#c2621a", 11, "grand chantier")}
    for l in lieux:
        s, c, t, _ = genre[l["categorie"]]
        ax.plot(l["x"], l["z"], marker=s, ms=t, color=c, mec="#fbf6ea", mew=1.1, ls="")
        ax.text(l["x"], l["z"] + 720, l["nom"], ha="center", va="center", fontsize=8.6, color=encre, path_effects=halo)
    for g in v.DONJONS:
        ax.plot(g[2], g[3], marker="D", ms=9, color="#7a3cac", mec="#fbf6ea", mew=1.1)
        if g[0] not in ("cathedrale",):
            ax.text(g[2], g[3] - 720, g[1], ha="center", va="center", fontsize=8.6, color="#4c2272", fontweight="bold", path_effects=halo)
    for f in front:
        ax.plot(f["x"], f["z"], marker="s", ms=8, color="#b3261e", mec="#fbf6ea", mew=1.2)
        ax.text(f["x"] + 420, f["z"] - 330, f["nom"], ha="left", va="center", fontsize=8.2, color="#8c1c15", style="italic", path_effects=halo)
    for g in v.GEANTS:
        ax.plot(g["x"], g["z"], marker="*", ms=19, color="#ffffff", mec=encre, mew=1.3)
    ax.text(9500, -17500, "Cathédrale", ha="center", fontsize=9.5, fontweight="bold", color=encre, path_effects=halo)
    ax.text(-4000, -6150, "Tour", ha="center", fontsize=9.5, fontweight="bold", color=encre, path_effects=halo)
    from matplotlib.lines import Line2D
    leg = [Line2D([], [], marker=s, ls="", ms=t, color=c, label=n) for s, c, t, n in genre.values()]
    leg += [Line2D([], [], marker="D", ls="", ms=9, color="#7a3cac", label="donjon de chapitre"),
            Line2D([], [], marker="s", ls="", ms=8, color="#b3261e", label="passage gardé entre régions")]
    ax.legend(handles=leg, loc="lower right", fontsize=11, facecolor=ivoire, edgecolor=orc, framealpha=0.95)
    ax.set_title("ORREVANE · lieux importants (document de travail)", fontsize=26, color=encre, fontweight="bold", pad=14)
    ax.set_xlim(-32000, 32000)
    ax.set_ylim(31500, -31500)
    ax.set_xticks(range(-30000, 30001, 10000))
    ax.set_yticks(range(-30000, 30001, 10000))
    ax.tick_params(labelsize=9, colors=encre)
    ax.grid(color=encre, alpha=0.12, lw=0.6)
    fig.tight_layout()
    fig.savefig(os.path.join(v.DEST, "images", "carte_lieux.png"), facecolor=ivoire)


if __name__ == "__main__":
    d = json.load(open(DONNEES, encoding="utf-8"))
    lieux, d_route = place(LIEUX, d["routes"])
    front = frontieres(d["routes"])
    d["lieux"] = lieux
    d["quartiers_aureval"] = []
    for i, n, x, z, r, f, o in QUARTIERS:
        m = np.hypot(X - x, Z - z) < r
        d["quartiers_aureval"].append({"id": i, "nom": n, "x": x, "z": z, "rayon": r, "fonction": f, "ouverture": o,
                                       "altitude": int(np.median(H[m])), "pente_mediane": round(float(np.median(v.pente[m])), 2),
                                       "part_eau": round(float(((v.eau == 3) | v.lac)[m].mean()), 2)})
        assert np.hypot(x + 1000, z + 1000) + r * 0.8 < 4300, n
    d["frontieres"] = front
    d["vues"] = vues(lieux)
    json.dump(d, open(DONNEES, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    dessine(d, lieux, front)
    for l in lieux:
        print(f"{l['region']:20s} {l['nom']:34s} ({l['x']:7d},{l['z']:7d}) alt {l['altitude']:5d} route {l['distance_route']:5d}  {l['categorie']}")
    for q in d["quartiers_aureval"]:
        print(q["nom"], q["x"], q["z"], "alt", q["altitude"], "pente", q["pente_mediane"], "eau", q["part_eau"])
    for f in front:
        print(f["nom"], f["x"], f["z"])
    for n, l in d["vues"].items():
        print(f"{n:28s}", ", ".join(f"{q['repere']} {q['distance'] / 1000:.1f} km" for q in l) or "AUCUN REPÈRE VISIBLE")
