"""Vigile-sur-Neige complète : reprend le plan de Studio (villes/nord_plan.py), assied chaque bâtiment sur le terrain
figé (RIEN n'est creusé ni remblayé : les terrasses du plan sont remplacées par des socles de pierre et des marches),
ajoute mobilier, lampes, braseros, arbres sous la neige et repères, contrôle tout, dessine la vue de dessus, écrit la pose.

    python3 tools/carte/vigile_ville.py        demande lune, numpy, scipy, shapely, contourpy, matplotlib

Sorties : docs/plans_villes/vigile/{pose.json, poser.luau}, art/preview/carte/vigile_plan.png.
Rien n'est vérifié dans Studio : le sol et les collisions sont calculés.
"""
import json
import math
import pathlib
import random
import re
import subprocess
import sys
import tempfile

import contourpy
import numpy as np
from scipy import ndimage as ndi
from shapely.geometry import LineString, Point

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brechemoulin_ville as bm
import importer_modeles as imp
import selvent_ville as sv  # fiches, rectangles tournés, marche à pied, triangles vus

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/vigile"
IMAGE = R / "art/preview/carte/vigile_plan.png"
GABARIT = pathlib.Path(__file__).resolve().parent / "vigile_poser.gabarit.luau"
PLAN = R / "art/export/envoi/nord/vigile_plan.json"
RELEVE_PLAN = R / "art/export/envoi/nord/vigile_relief.json"
CENTRE = (5850.0, -21925.0)
ARRIVEE = (5745.0, -21584.0)  # devant le passeur
PLAFOND = 500_000
# Les grilles de travail de selvent_ville sont des variables de module : on les remplace (pas de 1 stud).
sv.X0, sv.X1, sv.Z0, sv.Z1 = 5248, 6464, -22528, -20096
X0, X1, Z0, Z1 = sv.X0, sv.X1, sv.Z0, sv.Z1
ij, cases, Rect = sv.ij, sv.cases_rect, bm.Rect

DOMAINES = {
    "couronne_confins": "vigile_maison_1_foyer vigile_maison_2_tisserande vigile_maison_3_tourelle "
                        "vigile_maison_4_croupe vigile_maison_5_en_l vigile_maison_6_caves vigile_maison_7_doyenne "
                        "vigile_maison_soins_lunne vigile_poste_veilleurs vigile_bains_vapeur vigile_galerie_droite "
                        "vigile_galerie_angle vigile_galerie_escalier montee_mat_cloches_a montee_mat_cloches_b",
    "mobilier_ville": "lanterne_bois banc_bois panneau_affichage abri_voyageur tas_de_bois tonneaux_caisses charrette "
                      "etal_etoffes etal_poteries etal_fruits puits_couvert abreuvoir poteau_indicateur",
    "meubles_villes": "foyer_marmite",
    "mobilier_services": "enclume_forge foyer_forge etabli_artisan bac_trempe",
    "aride": "tente_toile_b",
    "coniferes": "sapin_neige_grand sapin_neige_petit",
    "arbres_cote_givre": "givre_grand givre_tordu givre_buisson",
}
sv.DOMAINES = {n: d for d, noms in DOMAINES.items() for n in noms.split()}
# data/ServicesVilleData.vigile_sur_neige (x, z) ; encombrements de data/MobilierServicesData.
SERVICES = {"coffre": (5966.0, -21790.0), "passeur": (5745.0, -21570.0), "poste": (5852.0, -21948.0)}
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-4.7, 4.7, -3.94, 2.42)}
UNIQUES = ("poste_veilleurs", "maison_soins", "maison_doyenne", "mat_place")
LARGEUR_ROUTE = {"route_du_gel": 6.5, "montee_des_pelerins": 5.0}  # demi-largeur
RUE = 5.0  # demi-largeur peinte des rues


# ---------------------------------------------------------------------------------------- terrain, routes, rues
def routes():
    """Points (x, z) des routes figées qui traversent le relevé."""
    with tempfile.TemporaryDirectory() as t:
        f = pathlib.Path(t) / "r.json"
        subprocess.run(["lune", "run", str(R / "tools/carte/villes/cote_relief.luau"), "--",
                        *map(str, (X0, X1, Z0, Z1, f))], check=True, capture_output=True, cwd=R)
        r = json.loads(f.read_text())
    return {q["id"]: [(p[0], p[1]) for p in q["points"] if X0 - 50 < p[0] < X1 + 50 and Z0 - 50 < p[1] < Z1 + 50]
            for q in r["routes"]}


def rues_du_plan():
    """Les quatre rues du plan : mêmes courbes de niveau et même relevé que villes/nord_plan.py."""
    d = json.loads(RELEVE_PLAN.read_text())
    H = np.array(d["hauteurs"]).reshape(d["d"], d["w"]) / 10.0
    X, Z = d["x0"] + 4 * (np.arange(d["w"]) + 0.5), d["z0"] + 4 * (np.arange(d["d"]) + 0.5)
    doux = ndi.gaussian_filter(H, 14)
    rues = {}
    for nom, y, rayon in (("Rue des Lisières", 119, 480), ("Rue Haute", 108, 480), ("Rue des Galeries", 86, 520),
                          ("Rue des Vapeurs", 75, 560)):
        zone, meilleure = Point(CENTRE).buffer(rayon), None
        for li in contourpy.contour_generator(X, Z, doux).lines(y):
            c = LineString(li).intersection(zone)
            for g in getattr(c, "geoms", [c]):
                if g.geom_type == "LineString" and (meilleure is None or g.length > meilleure.length):
                    meilleure = g
        li = meilleure.simplify(16)
        pts = [li.coords[0]]
        for p in li.coords[1:-1]:
            if math.dist(p, pts[-1]) >= 70 and math.dist(p, li.coords[-1]) >= 60:
                pts.append(p)
        pts.append(li.coords[-1])
        rues[nom] = [(float(a), float(b)) for a, b in pts]
    return rues, (H, d["x0"], d["z0"])


def segments(ligne):
    for a, b in zip(ligne, ligne[1:]):
        a, b = np.array(a, float), np.array(b, float)
        L = float(np.linalg.norm(b - a))
        if L > 0.1:
            u = (b - a) / L
            yield (a + b) / 2, u, L


def bande(grille, ligne, demi):
    for c, u, L in segments(ligne):
        grille[cases(Rect(*c, u[0], u[1], L / 2 + 0.5, demi))] = True


def le_long(ligne, pas, depart=0.0):
    """(x, z, ux, uz) tous les `pas` studs."""
    s = depart
    li = LineString(ligne)
    while s < li.length:
        p, q = li.interpolate(max(s - 1, 0)), li.interpolate(min(s + 1, li.length))
        n = math.hypot(q.x - p.x, q.y - p.y) or 1
        m = li.interpolate(s)
        yield m.x, m.y, (q.x - p.x) / n, (q.y - p.y) / n
        s += pas


def dans_releve(x, z, marge=30):
    return X0 + marge < x < X1 - marge and Z0 + marge < z < Z1 - marge


# ---------------------------------------------------------------------------------------- histoire
def histoire():
    """Positions des chapitres écrits qui tombent dans la ville : {id: (x, z)} ; et celles de la région, hors ville."""
    ville, dehors = {}, {}
    for f in sorted((R / "src/server/histoire").glob("*.lua")):
        t = f.read_text(encoding="utf-8")
        trouves = re.findall(r'(\w+)\s*=\s*at\(\s*(-?[\d.]+),\s*(-?[\d.]+),', t)
        trouves += re.findall(r'person\(\s*"(\w+)",\s*"[^"]*",\s*"[^"]*",\s*(-?[\d.]+),\s*(-?[\d.]+),', t)
        for nom, x, z in trouves:
            x, z = float(x), float(z)
            if math.dist((x, z), CENTRE) < 700:
                ville[nom] = (x, z)
            elif f.name == "Chapitre6.lua" and x > 5000:
                dehors[nom] = (x, z)
    return ville, dehors


# ---------------------------------------------------------------------------------------- un bâtiment
class Bati(sv.Pose):
    def __init__(self, nom, x, z, lacet, cle):
        super().__init__(nom, x, z, lacet, cle)
        # Sol occupé par les collisions (murs, porche, poteaux) : c'est lui que porte le socle.
        coins = [(c + rot @ (t / 2 * np.array([i, j, k]))) for c, t, rot, _ in self.f["boites"]
                 for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
        a = np.min(coins, 0) if coins else np.array([self.f["emprise"][0], 0, self.f["emprise"][2]])
        b = np.max(coins, 0) if coins else np.array([self.f["emprise"][1], 0, self.f["emprise"][3]])
        self.local = (float(a[0]), float(b[0]), float(a[2]), float(b[2]))
        self.pied = bm.rect_local(self.x, self.z, self.lacet, *self.local)
        # Un poteau de lanterne couvre moins d'une case : on lui en garde au moins une.
        self.pied.a, self.pied.b = max(self.pied.a, 0.75), max(self.pied.b, 0.75)
        self.socle = None

    def asseoir(self, sol):
        j, i = cases(self.pied)
        self.y = round(float(sol[j, i].max()) + 0.1, 2)
        self.chute = self.y - float(sol[j, i].min())

    def faire_socle(self):
        if self.chute > 0.5:
            a, b, c, d = self.local
            x, z = self.monde((a + b) / 2, (c + d) / 2)
            h = self.chute + 0.5
            self.socle = ("Socle", x, self.y - h / 2 - 0.02, z, b - a - 0.4, h, d - c - 0.4, self.lacet)

    def porte_et_marches(self, sol):
        """Couloir libre devant la porte et marches de pierre depuis le bord du socle. Renvoie un motif de refus."""
        self.portes, self.devant, self.marches = [], [], []
        a, b, c, d = self.local
        portes = self.f["portes"] or [((a + b) / 2, d - 1.0, 0.0, 1.0, 0.6)]  # escalier du modèle : par la façade
        for px, pz, nx, nz, h in portes:
            ox, oz = self.monde(px, pz)
            ux, uz = self.direction(nx, nz)
            bord = max(d - pz, 1.5)  # le porche dépasse de la porte
            seuil = self.y + h
            lacet = math.degrees(math.atan2(ux, uz))
            x, z = ox + bord * ux, oz + bord * uz
            haut, k = seuil, 0
            while haut - float(sol[ij(x + (1.4 * k + 0.7) * ux, z + (1.4 * k + 0.7) * uz)]) > 1.2 and k < 9:
                k += 1
                haut -= 1.0
                cx, cz = x + (1.4 * k - 0.7) * ux, z + (1.4 * k - 0.7) * uz
                larg = Rect(cx, cz, uz, -ux, 3.2, 0.75)
                bas = float(sol[cases(larg)].min()) - 0.5
                self.marches.append((("Marche", cx, (haut + bas) / 2, cz, 6.4, haut - bas, 1.5, lacet), larg))
            if k >= 9:
                return "porte trop haute"
            for dist in (2.0, 4.0, 6.0, 8.0):
                if float(sol[ij(ox + (bord + dist) * ux, oz + (bord + dist) * uz)]) > seuil + 1.25:
                    return "le terrain bouche la porte"
            long = bord + 1.4 * k + 3
            self.portes.append(Rect(ox + long / 2 * ux, oz + long / 2 * uz, uz, -ux, 2.0, long / 2))
            self.devant.append((ox + (long + 2) * ux, oz + (long + 2) * uz))
        return None


# ---------------------------------------------------------------------------------------- pose
class Scene:
    def __init__(self, sol, eau):
        self.sol, self.eau = sol, eau
        self.occupe = np.zeros(sol.shape, bool)  # bâtiments, meubles, portes, marches
        self.gardes = np.zeros(sol.shape, bool)  # histoire et services : jamais sous un mur
        self.route = np.zeros(sol.shape, bool)
        self.rue = np.zeros(sol.shape, bool)
        self.batis, self.objets, self.arbres, self.galeries = [], [], [], []

    def marquer(self, p):
        self.occupe[cases(p.pied, 0.5)] = True
        for r in p.portes + [r for _, r in p.marches]:
            self.occupe[cases(r)] = True

    def essayer(self, nom, x, z, lacet, cle, avec_porte, sur_rue=False):
        p = Bati(nom, x, z, lacet, cle)
        if not dans_releve(x, z, 60):
            return None, "hors relevé"
        j, i = cases(p.pied)
        if self.occupe[j, i].any():
            return None, "chevauche"
        if self.eau[cases(p.emprise, 4)].any():
            return None, "eau"
        if self.route[j, i].any():
            return None, "sur la route"
        if not sur_rue and any(self.rue[cases(m)].any() for m in p.murs):
            return None, "sur une rue"
        if self.gardes[cases(p.pied, 1)].any():
            return None, "sur un point de l'histoire ou un service"
        p.asseoir(self.sol)
        if p.chute > 7:
            return None, "pente trop forte"
        if avec_porte:
            motif = p.porte_et_marches(self.sol)
            if motif:
                return None, motif
            couloirs = p.portes + [r for _, r in p.marches]
            if any(self.occupe[cases(r)].any() for r in couloirs):
                return None, "porte contre un voisin"
            if any(self.route[cases(r)].any() for _, r in p.marches):
                return None, "marches sur la route"
        return p, None

    def chercher(self, nom, x, z, lacet, cle, portee, avec_porte, liste, **k):
        pas = sorted(((dx, dz) for dx in range(-portee, portee + 1, 2) for dz in range(-portee, portee + 1, 2)
                      if dx * dx + dz * dz <= portee * portee), key=lambda o: (o[0] ** 2 + o[1] ** 2, o))
        motifs = {}
        for dx, dz in pas:
            p, motif = self.essayer(nom, x + dx, z + dz, lacet, cle, avec_porte, **k)
            if p:
                p.ecart = math.hypot(dx, dz)
                p.faire_socle()
                self.marquer(p)
                liste.append(p)
                return p, motifs
            motifs[motif] = motifs.get(motif, 0) + 1
        return None, motifs


def galeries(scene, plan):
    """Rangées de galeries du plan : gardées entières, à une seule hauteur, ou pas du tout."""
    suite, courante = [], []
    for q in (q for q in plan["poses"] if "galerie" in q["nom"]):
        if courante and math.dist((q["x"], q["z"]), (courante[-1]["x"], courante[-1]["z"])) > 16.5:
            suite.append(courante)
            courante = []
        courante.append(q)
    suite += [courante] if courante else []
    omis = []
    for rang, run in enumerate(suite):
        mods = [Bati(q["nom"], q["x"], q["z"], q["lacet"], f"galerie_{rang}_{k}") for k, q in enumerate(run)]
        motif = None
        for p in mods:
            j, i = cases(p.pied, -0.3)
            if scene.occupe[j, i].any():
                motif = "chevauche un bâtiment ou une porte"
            elif scene.route[j, i].any() or scene.gardes[j, i].any() or scene.eau[j, i].any():
                motif = "route, histoire ou eau"
        if not motif:
            tout = np.concatenate([scene.sol[cases(p.pied)] for p in mods])
            if tout.max() - tout.min() > 2.6:
                motif = f"pente ({tout.max() - tout.min():.1f})"
        if motif:
            omis.append(f"galerie de {len(run)} modules en ({run[0]['x']:.0f}, {run[0]['z']:.0f}) : {motif}")
            continue
        for p in mods:
            p.y = round(float(tout.max()) + 0.1, 2)
            p.chute = p.y - float(scene.sol[cases(p.pied)].min())
            p.faire_socle()
            scene.occupe[cases(p.pied)] = True
            scene.galeries.append(p)
    return omis


def objet(scene, nom, x, z, lacet, cle, portee=14, sur_rue=False):
    p, motifs = scene.chercher(nom, x, z, lacet, cle, portee, False, scene.objets, sur_rue=sur_rue)
    return p


def vers(x, z, cible):
    return math.degrees(math.atan2(cible[0] - x, cible[1] - z)) % 360


def mobilier(scene, rues, voies, points):
    omis = []

    def poser(nom, x, z, lacet, cle, portee=14, **k):
        p = objet(scene, nom, x, z, lacet, cle, portee, **k)
        if not p:
            omis.append(f"{cle} ({nom}) : pas de place près de ({x:.0f}, {z:.0f})")
        return p

    # Les points du chapitre 6 : le décor se met à côté, la façade tournée vers le point.
    for nom_point, modele, dx, dz in (("tente_des_murmurants", "tente_toile_b", 0, -9),
                                      ("lettre_d_odile", "panneau_affichage", 0, -5),
                                      ("halte_blanche", "abri_voyageur", 9, 0),
                                      ("vigile_sur_neige_habitant", "foyer_marmite", 5, -1),
                                      ("rue_des_apaises", "banc_bois", 0, -5)):
        if nom_point in points:
            x, z = points[nom_point]
            poser(modele, x + dx, z + dz, vers(x + dx, z + dz, (x, z)), f"{modele}_{nom_point}")
    cx, cz = CENTRE
    # La place : puits, braseros, bancs, étals à l'emplacement réservé à la halle.
    for k, (nom, x, z) in enumerate((("puits_couvert", cx - 14, cz + 24), ("foyer_marmite", cx + 10, cz + 14),
                                     ("foyer_marmite", cx - 30, cz + 40), ("banc_bois", cx + 18, cz + 22),
                                     ("banc_bois", cx + 2, cz + 28), ("tonneaux_caisses", cx - 40, cz - 24))):
        poser(nom, x, z, vers(x, z, (cx, cz)), f"place_{k}", 18)
    for k, (nom, x, z) in enumerate((("etal_etoffes", 5950, -21776), ("etal_poteries", 5966, -21766),
                                     ("etal_fruits", 5982, -21778), ("tonneaux_caisses", 5984, -21796))):
        poser(nom, x, z, vers(x, z, (5966, -21784)), f"marche_{k}", 24)
    # Forge en plein air à la parcelle gardée.
    for k, (nom, dx, dz) in enumerate((("foyer_forge", 0, -8), ("enclume_forge", 0, 0), ("etabli_artisan", -10, -4),
                                       ("bac_trempe", 9, -2), ("tas_de_bois", -10, 8))):
        poser(nom, 6006 + dx, -22076 + dz, vers(6006 + dx, -22076 + dz, (6006, -22070)), f"forge_{k}", 24)
    # Écurie (pas de modèle) : abreuvoir et charrette près du passeur.
    poser("abreuvoir", 5764, -21570, 270, "relais_abreuvoir", 24)
    poser("charrette", 5728, -21556, 40, "relais_charrette", 24)
    poser("poteau_indicateur", 5760, -21596, 0, "relais_poteau", 24)
    # Mâts à cloches aux deux entrées.
    for ident, ligne in voies.items():
        pres = sorted((p for p in ligne if 300 < math.dist(p, CENTRE) < 420), key=lambda p: math.dist(p, CENTRE))
        if pres:
            x, z = pres[0]
            poser("montee_mat_cloches_b", x + 12, z, 0, f"mat_{ident}", 20)
    # Bois de chauffage contre une maison sur trois.
    for k, p in enumerate([b for b in scene.batis if "maison" in b.nom][::5]):
        x, z = p.monde(p.local[1] + 6, 0)
        poser("tas_de_bois", x, z, (p.lacet + 90) % 360, f"bois_{k}", 6)
    # Lanternes au bord des rues et des deux routes près de la place, un côté puis l'autre.
    lampes = 0
    lignes = [(a, RUE + 1.5) for a in rues.values()]
    for ident, ligne in voies.items():
        proche = [p for p in ligne if math.dist(p, CENTRE) < 330]
        if len(proche) > 1:
            lignes.append((proche, LARGEUR_ROUTE.get(ident, 5) + 2))
    for ligne, demi in lignes:
        for k, (x, z, ux, uz) in enumerate(le_long(ligne, 52, 12)):
            cote = 1 if k % 2 else -1
            lx, lz = x - uz * demi * cote, z + ux * demi * cote
            if not dans_releve(lx, lz) or any(math.dist((lx, lz), (o.x, o.z)) < 20 for o in scene.objets
                                              if o.nom == "lanterne_bois"):
                continue
            if objet(scene, "lanterne_bois", round(lx, 1), round(lz, 1), vers(lx, lz, (x, z)), f"lampe_{lampes}", 4,
                     sur_rue=True):
                lampes += 1
    return omis


def planter(scene, voies):
    """Sapins sous la neige et arbres givrés : entre les maisons et autour de la ville, jamais sur un passage."""
    alea = random.Random(6)
    essences = (["sapin_neige_grand"] * 4 + ["sapin_neige_petit"] * 4 + ["givre_grand", "givre_tordu"]
                + ["givre_buisson"] * 3)
    libre_route = scene.route | scene.rue
    large = ndi.binary_dilation(libre_route, iterations=5)
    sortie = Rect(*SORTIE, 1, 0, 30, 30)
    libres = ndi.binary_dilation(scene.occupe, iterations=4)
    libres[cases(sortie)] = True
    voulu = 240
    for _ in range(12000):
        if len(scene.arbres) >= voulu:
            break
        a, d = alea.uniform(0, 2 * math.pi), math.sqrt(alea.uniform(0.01, 1)) * 520
        x, z = round(CENTRE[0] + d * math.cos(a), 1), round(CENTRE[1] + d * math.sin(a), 1)
        if not dans_releve(x, z) or math.dist((x, z), CENTRE) < 85:
            continue
        nom = alea.choice(essences)
        j, i = ij(x, z)
        r = Rect(x, z, 1, 0, 4, 4)
        if libres[cases(r)].any() or large[j, i] or scene.eau[cases(r, 3)].any() or scene.gardes[cases(r, 6)].any():
            continue
        if any(math.dist((x, z), (q[1], q[2])) < 13 for q in scene.arbres):
            continue
        ech = round(alea.uniform(0.85, 1.2), 2)
        y = round(float(scene.sol[cases(Rect(x, z, 1, 0, 1.5, 1.5))].min()) - 0.3, 1)
        scene.arbres.append((nom, x, z, alea.randrange(0, 360), ech, y))


def gardes_sortie():
    t = (R / "src/shared/data/GardesData.lua").read_text(encoding="utf-8")
    m = re.search(r"sortieEvasion = \{ x = (-?[\d.]+), z = (-?[\d.]+)", t)
    return float(m[1]), float(m[2])


# La valeur du jeu tombe sur un flanc de montagne (dénivelé 19 studs) : on propose, au bord de la Montée, plate et sèche.
SORTIE_JEU = gardes_sortie()
SORTIE = (6138.0, -21248.0)


# ---------------------------------------------------------------------------------------- contrôles
def controler(scene, voies, rues, points, meubles, plan):
    fautes, avis = [], []
    sol, eau = scene.sol, scene.eau
    tout = scene.batis + scene.galeries + scene.objets
    for k, p in enumerate(tout):
        for o in tout[k + 1:]:
            if math.dist((p.x, p.z), (o.x, o.z)) > 110 or (p in scene.galeries and o in scene.galeries):
                continue
            if any(m.touche(n, -0.2) for m in p.murs for n in o.murs):
                fautes.append(f"se traversent : {p.cle} {p.nom} / {o.cle} {o.nom}")
            elif p.pied.touche(o.pied, -0.6):
                fautes.append(f"empiètent : {p.cle} {p.nom} / {o.cle} {o.nom}")
    for p in tout:
        j, i = cases(p.pied)
        if eau[cases(p.emprise)].any():
            fautes.append(f"dans l'eau : {p.cle}")
        if (sol[j, i] > p.y + 0.05).any():
            fautes.append(f"enfoncé : {p.cle} {p.nom}")
        if p.y - sol[j, i].min() > 1.0 and not p.socle:
            fautes.append(f"flotte sans socle : {p.cle}")
        if scene.route[j, i].any():
            fautes.append(f"sur la route : {p.cle} {p.nom}")
        for nom, (x, z) in points.items():
            if any(m.touche(Rect(x, z, 1, 0, 0.8, 0.8)) for m in p.murs):
                fautes.append(f"{nom} dans un mur de {p.cle}")
        for nom, (r, _) in meubles.items():
            if any(r.touche(m) for m in p.murs):
                fautes.append(f"meuble de service {nom} dans un mur de {p.cle}")
    for p in scene.batis:
        for porte in p.portes:
            for o in tout:
                if o is not p and math.dist((p.x, p.z), (o.x, o.z)) < 90 and any(porte.touche(m) for m in o.murs):
                    fautes.append(f"porte bouchée : {p.cle} par {o.cle} {o.nom}")
            for nom, (r, _) in meubles.items():
                if porte.touche(r):
                    fautes.append(f"porte bouchée : {p.cle} par le service {nom}")
            for a in scene.arbres:
                if porte.touche(Rect(a[1], a[2], 1, 0, 1.2 * a[4], 1.2 * a[4])):
                    fautes.append(f"porte bouchée : {p.cle} par un arbre")
    # Rues et routes : pas de marche de plus de 1,2 d'un stud au suivant, jamais dans l'eau.
    pentes = {}
    for n, axe in (rues | voies).items():
        pts = np.array([(x, z) for x, z, *_ in le_long(axe, 1.0) if dans_releve(x, z) and math.dist((x, z), CENTRE) < 650])
        if len(pts) < 2:
            continue
        j, i = ij(pts[:, 0], pts[:, 1])
        pentes[n] = float(np.abs(np.diff(sol[j, i])).max())
        if pentes[n] > 1.2:
            fautes.append(f"voie trop raide : {n} ({pentes[n]:.1f} par stud)")
        if eau[j, i].any():
            fautes.append(f"voie dans l'eau : {n}")
    vu = sv.marcher(sol, eau, [p for p in tout if p.nom not in ("lanterne_bois", "foyer_marmite")
                               and p not in scene.galeries], scene.arbres, meubles, ARRIVEE)
    for p in scene.batis:
        if p.devant and not any(sv.proche(vu, *d) for d in p.devant):
            fautes.append(f"pas accessible à pied : {p.cle} {p.nom}")
    for nom, (x, z) in points.items():
        if not sv.proche(vu, x, z, 4):
            fautes.append(f"pas accessible à pied : {nom} ({x:.0f}, {z:.0f})")
    for nom, (r, _) in meubles.items():
        if not sv.proche(vu, *r.c, 9):
            fautes.append(f"service pas atteint à pied : {nom}")
    # Sortie d'évasion : sèche, plate, dégagée, reliée à la ville, hors de la ville.
    r = Rect(*SORTIE, 1, 0, 12, 12)
    j, i = cases(r)
    sortie = {"x": SORTIE[0], "z": SORTIE[1], "y": float(sol[ij(*SORTIE)]), "dénivelé": float(np.ptp(sol[j, i])),
              "eau": bool(eau[cases(r, 20)].any()), "dégagée": not scene.occupe[j, i].any(),
              "à pied": sv.proche(vu, *SORTIE), "distance": math.dist(SORTIE, CENTRE)}
    i0 = Rect(*SORTIE_JEU, 1, 0, 12, 12)
    sortie["valeur du jeu"] = {"x": SORTIE_JEU[0], "z": SORTIE_JEU[1], "y": round(float(sol[ij(*SORTIE_JEU)]), 1),
                              "dénivelé": round(float(np.ptp(sol[cases(i0)])), 1)}
    if sortie["eau"] or not sortie["dégagée"] or not sortie["à pied"] or sortie["dénivelé"] > 4:
        fautes.append(f"sortie d'évasion : {sortie}")
    vues = {"arrivée (passeur)": ARRIVEE, "place": (5850, -21905), "Rue des Galeries": rues["Rue des Galeries"][1],
            "Rue des Vapeurs": rues["Rue des Vapeurs"][1], "halle": (5966, -21784)}
    poses = scene.batis + scene.galeries + scene.objets
    pires = {n: max(sv.vus(poses, scene.arbres, o, c) for c in range(0, 360, 45)) for n, o in vues.items()}
    avis += [f"triangles vus ({n}) : {t}" for n, t in pires.items() if t > PLAFOND]
    return fautes, avis, pentes, pires, sortie


# ---------------------------------------------------------------------------------------- sorties
def dessiner(scene, voies, rues, points, meubles):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    sol = scene.sol
    gz, gx = np.gradient(sol)
    fond = np.clip(0.86 - (gx + gz) * 1.2, 0.55, 1.0)
    f, ax = plt.subplots(figsize=(16, 16))
    ax.imshow(fond, extent=(X0, X1, Z1, Z0), cmap="gray", vmin=0, vmax=1)
    ax.contour(np.arange(X0, X1 + 1), np.arange(Z0, Z1 + 1), sol, levels=range(40, 170, 4), colors="#8ba", linewidths=0.4)
    ax.imshow(np.where(scene.eau, 1.0, np.nan), extent=(X0, X1, Z1, Z0), cmap="Blues", vmin=0, vmax=1.5)
    for axe, coul, larg in [(a, "#9fb4c8", 5) for a in rues.values()] + [(a, "#a8906a", 7) for a in voies.values()]:
        a = np.array(axe)
        ax.plot(a[:, 0], a[:, 1], color=coul, lw=larg, solid_capstyle="round", zorder=1)
    for p in scene.batis + scene.galeries + scene.objets:
        if p.nom == "lanterne_bois":
            ax.plot(p.x, p.z, ".", color="#e0a000", ms=6, zorder=6)
            continue
        couleur = ("#5b2d86" if p.cle in UNIQUES else "#8a5a34" if "galerie" in p.nom else
                   "#b04a30" if "maison" in p.nom or "bains" in p.nom else "#ff7020" if "foyer" in p.nom else "#33607a")
        ax.add_patch(plt.Polygon(p.pied.coins(), color=couleur, alpha=0.8, zorder=3, lw=0))
        for _, r in p.marches:
            ax.add_patch(plt.Polygon(r.coins(), color="#222222", zorder=4, lw=0))
        for r in p.portes:
            ax.add_patch(plt.Polygon(r.coins(), color="#00c0ff", alpha=0.5, zorder=5, lw=0))
        if p.cle in UNIQUES:
            ax.text(p.x, p.z, p.cle, fontsize=8, ha="center", zorder=9, color="w",
                    bbox=dict(boxstyle="round,pad=0.15", fc="#000000bb", lw=0))
    ax.scatter([a[1] for a in scene.arbres], [a[2] for a in scene.arbres], s=14, c="#2f6b4f", zorder=6, marker="^")
    for nom, (x, z) in points.items():
        ax.plot(x, z, "o", color="red", ms=4, zorder=8)
        ax.text(x + 4, z, nom.replace("vigile_sur_neige_", ""), fontsize=7, color="#800000", zorder=9)
    for nom, (r, _) in meubles.items():
        ax.add_patch(plt.Polygon(r.coins(), color="#ffd400", zorder=8))
        ax.text(r.c[0], r.c[1] - 6, nom, fontsize=8, ha="center", zorder=9)
    ax.plot(*SORTIE, "*", color="lime", ms=18, mec="black", zorder=9)
    ax.text(SORTIE[0] + 8, SORTIE[1], "sortie d'évasion", fontsize=9)
    ax.set_xlim(5300, 6420)
    ax.set_ylim(-21180, -22480)
    ax.set_aspect("equal")
    ax.set_title("Vigile-sur-Neige, vue de dessus calculée (nord en haut). Violet : lieux ; rouge brique : maisons ; bleu clair : "
                 "devant les portes ; noir : marches ; points rouges : histoire. Étoile : sortie d'évasion proposée.",
                 fontsize=10)
    IMAGE.parent.mkdir(parents=True, exist_ok=True)
    f.savefig(IMAGE, dpi=110, bbox_inches="tight")


def ecrire(scene, rues, points, meubles):
    n2 = sv.n2
    poses = scene.batis + scene.galeries + scene.objets
    l_poses = [f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.2f} sol=garder cle={p.cle}" for p in poses]
    l_pieces = [" ".join([p.socle[0], *map(n2, p.socle[1:])]) for p in poses if p.socle]
    l_pieces += [" ".join([m[0], *map(n2, m[1:])]) for p in poses for m, _ in p.marches]
    l_arbres = [f"{n} {x:.1f} {y:.1f} {z:.1f} {lac:g} {e:g}" for n, x, z, lac, e, y in scene.arbres]
    reperes = [(f"service_{n}", float(r.c[0]), float(r.c[1]), lac) for n, (r, lac) in meubles.items()]
    for p in scene.batis:
        if p.cle in UNIQUES and p.devant:
            reperes.append((f"porte_{p.cle}", *p.devant[0], p.lacet))
        # Habitants, lits, cloches : points livrés avec les modèles (le Poseur les pose aussi en PointCarte).
    reperes += [(f"c6_{n}", x, z, 0) for n, (x, z) in points.items()]
    reperes.append(("sortie_evasion", *SORTIE, 0))
    l_reperes = [f"{n} {n2(x)} {n2(scene.sol[ij(x, z)])} {n2(z)} {n2(a)}" for n, x, z, a in reperes]
    axes = [[2 * RUE, *(round(float(v)) for q in a for v in q)] for a in rues.values()]
    l_axes = [" ".join(map(str, a)) for a in axes]
    texte = GABARIT.read_text(encoding="utf-8")
    for cle, v in (("@POSES@", l_poses), ("@PIECES@", l_pieces), ("@ARBRES@", l_arbres), ("@REPERES@", l_reperes),
                   ("@AXES@", l_axes)):
        texte = texte.replace(cle, "\n".join(v))
    imp.ecrire(DOSSIER / "poser.luau", texte)
    imp.ecrire(DOSSIER / "pose.json", json.dumps(
        {"poses": l_poses, "pieces": l_pieces, "arbres": l_arbres, "reperes": l_reperes, "rues": l_axes},
        ensure_ascii=False, indent=0))
    return l_poses, l_pieces


def main():
    plan = json.loads(PLAN.read_text(encoding="utf-8"))
    sol, eau = sv.relever()
    voies = routes()
    rues, (H, hx, hz) = rues_du_plan()
    i, j = np.meshgrid(np.arange(H.shape[1]), np.arange(H.shape[0]))
    X, Z = hx + 4 * (i + 0.5), hz + 4 * (j + 0.5)
    d = np.hypot(X - CENTRE[0], Z - CENTRE[1]) < 600
    ecart_releve = float(np.abs(sol[ij(X[d], Z[d])] - H[d]).max())
    points, dehors = histoire()
    scene = Scene(sol, eau)
    for ident, ligne in voies.items():
        bande(scene.route, ligne, LARGEUR_ROUTE.get(ident, 5.0))
    for a in rues.values():
        bande(scene.rue, a, RUE)
    meubles = {}
    for nom, (x, z) in SERVICES.items():
        lac = vers(x, z, CENTRE)
        meubles[nom] = (bm.rect_local(x, z, lac, *EMPLACE[nom]), lac)
        if nom == "coffre":
            mx, mz = bm.monde(x, z, lac, 10, 0)
            meubles["marche"] = (bm.rect_local(mx, mz, lac, *EMPLACE["marche"]), lac)
    for r, _ in meubles.values():
        scene.occupe[cases(r, 2)] = True
        scene.gardes[cases(r)] = True
    for x, z in points.values():
        scene.gardes[cases(Rect(x, z, 1, 0, 2, 2))] = True

    # Bâtiments du plan : les lieux d'abord, puis les maisons rue par rue.
    retires, numero = [], 0
    lots = [q for q in plan["poses"] if "galerie" not in q["nom"] and "escalier" not in q["nom"]]
    for q in sorted(lots, key=lambda q: q.get("cle") not in UNIQUES and q["nom"] != "vigile_bains_vapeur"):
        cle = q.get("cle") or ("bains" if "bains" in q["nom"] else None)
        if not cle:
            numero += 1
            cle = f"maison_{numero}"
        unique = cle in UNIQUES or cle == "bains"
        p, motifs = scene.chercher(q["nom"], q["x"], q["z"], q["lacet"], cle, 40 if unique else 20,
                                   "mat" not in q["nom"], scene.batis)
        if p:
            p.rue_plan = q.get("rue")
        else:
            retires.append((cle, q["nom"], round(q["x"]), round(q["z"]), motifs))
    omis = galeries(scene, plan)
    omis += mobilier(scene, rues, voies, points)
    planter(scene, voies)

    fautes, avis, pentes, pires, sortie = controler(scene, voies, rues, points, meubles, plan)
    fautes += [f"lieu sans place : {r}" for r in retires if r[0] in UNIQUES or r[0] == "bains"]
    l_poses, l_pieces = ecrire(scene, rues, points, meubles)
    dessiner(scene, voies, rues, points, meubles)

    deplaces = [p.ecart for p in scene.batis if p.ecart]
    print(f"relevé : écart entre le plan et le terrain figé d'aujourd'hui, au plus {ecart_releve:.1f} studs")
    print(f"{len(scene.batis)} bâtiments posés sur {len(lots)} ; {len(deplaces)} déplacés (au plus "
          f"{max(deplaces, default=0):.0f} studs) ; {len(scene.galeries)} modules de galerie sur "
          f"{sum('galerie' in q['nom'] for q in plan['poses'])}")
    for r in retires:
        print("  retiré :", r)
    for x in omis:
        print("  omis :", x)
    for p in scene.batis:
        if p.cle in UNIQUES or p.cle == "bains":
            print(f"  {p.cle} : ({p.x:.0f}, {p.y:.1f}, {p.z:.0f}), chute {p.chute:.1f}, {len(p.marches)} marches")
    compte = {}
    for p in scene.objets:
        compte[p.nom] = compte.get(p.nom, 0) + 1
    print("mobilier :", compte)
    tout = [sv.fiche(q.split()[0]) for q in l_poses]
    print(f"{len(l_poses)} poses ; environ {sum(f['pieces'] for f in tout)} maillages, "
          f"{sum(len(f['boites']) for f in tout)} boîtes, {len(l_pieces)} pièces ajoutées, {len(scene.arbres)} arbres")
    print("pentes des voies (studs par stud) :", {k: round(v, 2) for k, v in pentes.items()})
    print("chute sous les bâtiments : au plus", round(max(p.chute for p in scene.batis), 1),
          "; marches", sum(len(p.marches) for p in scene.batis))
    print("triangles vus (pire cap) : " + " ; ".join(f"{n} {t}" for n, t in pires.items()))
    print("points de l'histoire dans la ville :", {k: (v, round(float(sol[ij(*v)]), 1)) for k, v in points.items()})
    print("hors de la ville, non contrôlés :", sorted(dehors))
    print("services, hauteur du sol :", {n: round(float(sol[ij(*r.c)]), 1) for n, (r, _) in meubles.items()})
    print("sortie d'évasion :", sortie)
    print(f"{len(avis)} avis" + "".join("\n  " + x for x in avis))
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes[:60]))
    return 1 if fautes else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
