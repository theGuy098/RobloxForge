"""Plan de Port-de-Mareval : port en amphithéâtre au fond d'une ria. Écrit le relief du rectangle, les poses et la planche.

    lune run tools/carte/villes/cote_relief.luau -- -29300 -27060 240 1920 art/export/envoi/cote/mareval_nat.json
    python tools/carte/villes/cote_plan.py          -> art/export/envoi/cote/mareval.npz et mareval_plan.json, planches .jpg

Repère : x = est, z = sud, y = haut, en studs. Le quai est une courbe : `s` se compte le long de l'eau (d'ouest en est par
le nord, puis retour par le sud), `d` vers la terre. Tout bâtiment est donné par (s, d) et regarde le bassin.
Terrasses à 5, 23, 41 et 59 studs ; 18 studs de montée = deux volées d'escalier. Au bord du rectangle, le relief naturel
(CarteRelief) est rendu tel quel : le raccord avec le voisin est exact quel que soit le relief figé.
"""
import collections
import json
import math
import pathlib
import sys

import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from shapely import contains_xy, distance, points
from shapely.geometry import LineString, Point, Polygon

RACINE = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RACINE / "tools/carte"))
import importer_modeles as imp  # noqa: E402

ENVOI = RACINE / "art/export/envoi/cote"
PAS = 4.0
MER, FOND = 0.0, -14.0
NIVEAUX = (5.0, 23.0, 41.0, 59.0)        # terrasses
FINS = (84.0, 157.0, 230.0)              # fin de chaque terrasse (d) ; le talus suit
TALUS = 16.0
RUES = ((8.0, 44.0), (100.0, 119.0), (173.0, 192.0), (246.0, 268.0), (322.0, 339.0))   # chaussées (d)
FRONTS = (47.0, 120.0, 193.0, 270.0)     # nu des façades (d)
CAP = [(-4, 4), (2, 4), (14, 1), (26, 1), (36, 1), (45, 1), (54, 1), (64, 1), (76, 1), (88, 6), (100, 1), (112, 1), (122, 1),
       (131, 1), (140, 1), (151, 1), (164, 1), (177, 6)]  # cap du quai (0 = est, 90 = sud), modules de 24 studs
DEPART = (-28040.0, 888.0)
AXE = 480.0                               # le Grand Degré, face à la mer
PASSE_X, PASSE_Z = -28190.0, 1068.0      # milieu de la passe fermée par la chaîne
PASSE = 22.0 + 48 * 4 + 21.4             # d'une tour à l'autre, quatre travées de chaîne
FLEUVE_S, FLEUVE_DEMI = 240.0, 21.0      # le fleuve entre dans le bassin par une trouée du quai, sous le pont
QUAI_Y = NIVEAUX[0] - 12.0               # base des modules : dessus à 12 (manifeste)
CP, DER, MV, NAV, OUV, MOB = "cote_port/", "cote_derives/", "mareval_ville/", "navires/", "ouvrages/", "mobilier_ville/"


def lisse(a, b, v):
    t = np.clip((np.asarray(v, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------------------------------------- courbe du quai
class Quai:
    def __init__(self):
        cap = np.concatenate([np.full(24 * n, a, float) for a, n in CAP])
        cap = np.radians(ndi.gaussian_filter1d(cap, 14, mode="nearest"))
        self.long = len(cap)
        self.cap = cap
        pas = np.cumsum(np.column_stack([np.cos(cap), np.sin(cap)]), 0)
        self.pts = np.array(DEPART) + np.vstack([[0, 0], pas])[:-1]
        self.n = np.column_stack([np.sin(cap), -np.cos(cap)])  # vers la terre
        self.arbre = cKDTree(self.pts)

    def point(self, s, d):
        i = int(np.clip(round(s), 0, self.long - 1))
        avance = np.array([math.cos(self.cap[i]), math.sin(self.cap[i])]) * (s - i)
        return self.pts[i] + self.n[i] * d + avance, self.n[i]

    def arc(self, s, d, long):
        """Position s atteinte après `long` studs le long de la courbe située à d."""
        i = int(np.clip(s, 0, self.long - 2))
        courbure = (self.cap[min(i + 12, self.long - 1)] - self.cap[max(i - 12, 0)]) / 24
        return s + long / max(1 + courbure * d, 0.2)

    def reperer(self, x, z):
        """(s, d) de chaque point ; d négatif dans l'eau du bassin."""
        p = np.column_stack([np.ravel(x), np.ravel(z)])
        _, k = self.arbre.query(p)
        v = p - self.pts[k]
        d = (v * self.n[k]).sum(1)
        loin = np.hypot(v[:, 0], v[:, 1])
        return k.reshape(np.shape(x)).astype(float), np.where(d < 0, -loin, loin).reshape(np.shape(x))


def ecart(s, d):
    """Les terrasses ondulent : aucune n'est un arc parfait. Studs ajoutés à d, nuls sur le quai."""
    s = np.asarray(s, float)
    return (13 * np.sin(s / 88 + 0.9) + 6 * np.sin(s / 37)) * lisse(84, 150, d)


class QuaiOndule(Quai):
    def point(self, s, d):
        return super().point(s, d + float(ecart(s, d)))

    def reperer(self, x, z):
        s, d = super().reperer(x, z)
        u = d
        for _ in range(4):
            u = d - ecart(s, u)
        return s, u


Q = QuaiOndule()


def lacet_vers(nx, nz):
    """Lacet Roblox (degrés) d'un modèle dont la façade (+Z) regarde (nx, nz)."""
    return round(math.degrees(math.atan2(nx, nz)), 2)


# ------------------------------------------------------------------------------------------------- poses
POSES, EMPRISES, FLOTTE, PORTES, FICHES = [], [], [], [], {}


def fiche(cle):
    if cle not in FICHES:
        d, m = next(iter(imp.modeles([cle])))
        p, _ = imp.pieces_glb(imp.CARTE / d / m["fichier"])
        bas = np.min([q["centre"] - q["taille"] / 2 for q in p.values()], 0)
        haut = np.max([q["centre"] + q["taille"] / 2 for q in p.values()], 0)
        FICHES[cle] = {"bas": bas, "haut": haut, "tri": sum(q["triangles"] for q in p.values()), "pieces": len(p)}
    return FICHES[cle]


def poser(cle, x, z, y, lacet, solide=True, emprise=None, **plus):
    """emprise : (x0, x1, z0, z1) dans le repère du modèle, sinon la boîte du fichier."""
    f = fiche(cle)
    e = emprise or (f["bas"][0], f["haut"][0], f["bas"][2], f["haut"][2])
    enfoui = 0.0
    if cle.startswith(("val_daube_champs", "brechemoulin")):  # ces modèles ont leur assise sous z = niveau_sol
        enfoui = next(iter(imp.modeles([cle])))[1].get("niveau_sol", 0)
    POSES.append({"cle": cle, "x": round(float(x), 2), "z": round(float(z), 2), "y": round(float(y) - enfoui, 2),
                  "lacet": round(float(lacet), 2), **plus})
    if solide:
        c, s = math.cos(math.radians(lacet)), math.sin(math.radians(lacet))
        coins = ((e[0], e[2]), (e[1], e[2]), (e[1], e[3]), (e[0], e[3]))
        EMPRISES.append((cle.split("/")[1], Polygon([(x + a * c + b * s, z - a * s + b * c) for a, b in coins]), y))
        for a, b, seuil in portes_de(cle):  # couloir de 5 studs de large devant la porte, 6 studs au-delà de l'auvent et des balcons
            PORTES.append((cle.split("/")[1], y + seuil, len(EMPRISES) - 1, LineString(
                [(x + a * c + q * s, z - a * s + q * c) for q in (b + 1, max(b, e[3]) + 6)]).buffer(2.5, cap_style=2)))


def portes_de(cle):
    """Portes de la façade (+Z) : [(x, z, hauteur du seuil)] dans le repère du modèle."""
    d, m = next(iter(imp.modeles([cle])))
    if d not in ("cote_port", "mareval_ville"):
        return []
    return [(p[1][0], p[1][2], p[1][1]) for p in imp.points(d, m) if p[0] == "porte" and p[1][2] > 5 and p[1][1] < 5]


def a_flot(cle, s, d, tourne=0.0, **plus):
    """Navire ou barque : origine à la ligne d'eau, flanc de la passerelle (+Z) vers le quai, proue vers les s décroissants."""
    p, n = Q.point(s, d)
    lacet = lacet_vers(n[0], n[1]) + tourne
    m = next(iter(imp.modeles([NAV + cle])))[1]
    f, demi = fiche(NAV + cle), m["largeur"] / 2
    poser(NAV + cle, p[0], p[1], MER, lacet, solide=False, flotte=True, **plus)
    c, k = math.cos(math.radians(lacet)), math.sin(math.radians(lacet))
    long = {"trois_mats_passeurs": 62.0, "cogue_marchande": 35.0, "sloop_peche": 23.0}.get(cle)  # demi-coque
    x0, x1 = (-long, long) if long else (f["bas"][0], f["haut"][0])
    coins = ((x0, -demi), (x1, -demi), (x1, demi), (x0, demi))
    FLOTTE.append((cle, Polygon([(p[0] + a * c + b * k, p[1] - a * k + b * c) for a, b in coins]), -f["bas"][1]))


def au_quai(cle, s, d, y, tourne=0.0, **plus):
    if "/quai_" in cle:
        plus.setdefault("couleurs", {"Stone": [214, 200, 174]})
    p, n = Q.point(s, d)
    poser(cle, p[0], p[1], y, lacet_vers(-n[0], -n[1]) + tourne, **plus)


def quais():
    genres = {2: "quai_cale", 14: "quai_escalier", 21: "quai_escalier", 26: "quai_escalier"}
    nus = {5, 15, 16, 17, 30}  # sous la criée et au pied des passerelles : rien sur la dalle
    nb = Q.long // 24
    for k in range(nb):
        s, y = 12 + 24 * k, QUAI_Y + 0.04 * (k % 2)  # deux dessus voisins ne scintillent pas
        if abs(s - FLEUVE_S) < 24:
            continue
        if k in (0, nb - 1):
            bout = 16 if k == 0 else Q.long - 16
            p, _ = Q.point(bout, 8)
            lacet = -90 - math.degrees(Q.cap[8]) if k == 0 else 360 - math.degrees(Q.cap[-8])
            poser(CP + "quai_coin", p[0], p[1], y, lacet, solide=False, couleurs={"Stone": [214, 200, 174]})
        else:
            nom = genres.get(k) or ("quai_droit" if k % 3 == 1 and k not in nus else None)
            au_quai(CP + nom if nom else DER + "quai_nu", s, 8, y, solide=False)
    for s, tourne in ((FLEUVE_S - 31.9, 0.0), (FLEUVE_S + 31.9, -90.0)):  # musoirs, une lanterne de chaque côté du fleuve
        p, _ = Q.point(s, 7.9)
        poser(CP + "quai_coin", p[0], p[1], QUAI_Y + 0.08, tourne - math.degrees(Q.cap[int(s)]), solide=False,
              couleurs={"Stone": [214, 200, 174]})


ESCALIERS = [(AXE, 2), (164.0, 1), (612.0, 1)]  # s, volées côte à côte
LARGEUR_VOLEE = 13.0                      # murets compris ; on marche sur 10
MONTEE = 44.0                             # volée 18, palier 8, volée 18
FLANC = 3.6                               # épaisseur du mur de soutènement de chaque côté
# Rampe des charrettes : du belvédère au quai sud, elle descend vers l'ouest dans l'épaisseur des talus. (s haut, s bas, terrasse du haut)
RAMPES = [(512.0, 588.0, 3), (632.0, 708.0, 2), (730.0, 838.0, 1)]


def escaliers():
    for s, nb in ESCALIERS:
        p0, n = Q.point(s, 0)
        tang = np.array([-n[1], n[0]])
        for t in range(3):
            haut = FINS[t] + TALUS + float(ecart(s, FINS[t] + TALUS))
            for j in range(nb):
                for piece, recul, y in (("volee", 44.0, 0.0), ("palier", 26.0, 9.0), ("volee", 18.0, 9.0)):
                    p = p0 + n * (haut - recul) + tang * (j - (nb - 1) / 2) * LARGEUR_VOLEE
                    poser(OUV + "escalier_" + piece, p[0], p[1], NIVEAUX[t] + y - 0.03 * (j + 1), lacet_vers(-n[0], -n[1]), solide=False)
            for cote in (-1, 1):  # murs sous la seconde volée, du palier jusque dans le talus
                p = p0 + n * (haut - 2.2) + tang * cote * (nb * LARGEUR_VOLEE / 2 + 2.75)
                poser(OUV + "mur_soutenement", p[0], p[1], NIVEAUX[t] - 0.6, lacet_vers(cote * tang[0], cote * tang[1]), solide=False)
            # Balustrades de part et d'autre, le long de la terrasse du haut
            for cote in (-1, 1):
                for k in range((4 if t == 2 else 2) if s == AXE else 0):
                    q, m = Q.point(Q.arc(s, FINS[t] + TALUS + 3, cote * (nb * LARGEUR_VOLEE / 2 + 7.0 + 12 * k)), FINS[t] + TALUS + 3)
                    poser(OUV + "parapet", q[0], q[1], NIVEAUX[t + 1], lacet_vers(-m[0], -m[1]), solide=False)


UNIQUES = [
    ("chantier_naval_halle", 92, 56, 0), ("chantier_naval_coque", 92, 56, 0), ("auberge_ancre", 312, 64, 0),
    ("capitainerie", 542, 63, 0), ("mareval_entrepot", 710, 61, 0), ("mareval_entrepot", 800, 61, 2),
    ("mareval_grande_grue", 592, 21, 0)]
# Services livrés par Atelier : (modèle, s, d, largeur). La criée met son quai de déchargement vers l'eau.
SERVICES = [("mareval_criee", 404, 28, 52), ("mareval_forge", 662, 65, 28), ("mareval_maison_oreline", 584, 64.5, 22),
            ("mareval_ecurie", 536, 288, 30), ("mareval_hospice", 330, 288, 30), ("mareval_poste_de_garde", 436, 288, 20)]
# Navires : bord du quai à demi-coque + 3 de l'axe. Les trois seuls quais droits les portent.
NAVIRES = [("trois_mats_passeurs", 732, -18.0), ("cogue_marchande", 138, -15.5), ("sloop_peche", 404, -11.0)]
INTERIEURS = {"auberge_ancre": "auberge_ancre_interieur", "capitainerie": "capitainerie_interieur",
              "mareval_maison_3_accastilleur": "mareval_maison_3_interieur", "mareval_maison_5_tilda": "mareval_maison_5_interieur"}
LARGEUR = {"mareval_maison_1_redents": 20, "mareval_maison_2_ardoise": 16, "mareval_maison_3_accastilleur": 20,
           "mareval_maison_4_poupe": 24, "mareval_maison_5_tilda": 20, "mareval_maison_6_vigie": 16,
           "mareval_maison_7_passage": 24, "mareval_maison_8_flotte": 16}
LARGEUR = {CP + k: v for k, v in LARGEUR.items()} | {
    MV + m["nom"]: m["largeur"] for _, m in imp.modeles([MV + "*"])
    if m["nom"].startswith("mareval_maison_") and m["nom"].split("_")[2].isdigit() and m.get("largeur") and not m.get("vantail_de")
    and not m["nom"].endswith("_interieur")}
M = {k.split("_")[3]: k for k in LARGEUR}
INTERIEURS = {CP + k: CP + v for k, v in INTERIEURS.items()} | {
    MV + m["nom"]: MV + m["interieur"] for _, m in imp.modeles([MV + "*"]) if m.get("interieur")}
# Enduits de bord de mer, ardoises et volets : même maille, autre maison.
MURS = [(236, 230, 216), (226, 206, 172), (222, 194, 180), (200, 208, 208), (202, 212, 192), (232, 218, 178), (214, 200, 190)]
PIERRES = [(240, 231, 210), (222, 214, 198), (232, 218, 190), (212, 208, 200)]
TOITS = [(74, 92, 104), (62, 78, 89), (92, 88, 92), (84, 104, 108), (104, 92, 84)]
VOLETS = [(138, 158, 146), (92, 124, 148), (150, 92, 78), (110, 134, 104), (176, 150, 104), (108, 104, 128)]
# Rangées mitoyennes : (terrasse, premier s, dernier s, nu de façade, décalage du sol). La haute ville a deux rues.
RANGEES = [(0, 128, 846, FRONTS[0]), (0, 362, 442, 58.0), (1, 4, 852, FRONTS[1]), (2, 4, 852, FRONTS[2]), (3, 20, 850, FRONTS[3]), (4, 268, 800, 340.0)]
NIVEAU_HAUT = 62.0                        # seconde rue de la haute ville
VUE = 36.0                                # demi-largeur gardée libre devant le Grand Degré
MEME = 95.0                               # studs au moins entre deux maisons du même modèle
VISITABLES = {"3": 3, "5": 3, "14": 3, "18": 3, "19": 3}             # leur porte est ouverte : chaque copie porte son intérieur, donc peu de copies

RAISONS = collections.Counter()


def boite(x, z, nx, nz, larg, avant, arriere):
    """Rectangle d'une maison : (nx, nz) va de la façade vers le fond."""
    tx, tz = -nz, nx
    return Polygon([(x + tx * a + nx * b, z + tz * a + nz * b)
                    for a, b in ((-larg / 2, -avant), (larg / 2, -avant), (larg / 2, arriere), (-larg / 2, arriere))])


def maisons(lire):
    """Remplit chaque rangée de groupes serrés de 2 à 5 maisons. `lire(x, z)` : sol avant les maisons (fleuve, rampes)."""
    alea = np.random.default_rng(27)
    pris = [e[1].buffer(7.5 if e[0] == "mareval_criee" else 1.0) for e in EMPRISES if e[2] > 1]  # une rue derrière la criée
    for s, nb in ESCALIERS:
        p0, n = Q.point(s, 0)
        demi = VUE if s == AXE else nb * LARGEUR_VOLEE / 2 + FLANC + 1
        pris.append(LineString([tuple(p0 + n * 46), tuple(p0 + n * 420)]).buffer(demi, cap_style=2))
    for haut, bas, t in RAMPES:
        d, sens = FINS[t - 1] + TALUS / 2, math.copysign(1, bas - haut)
        pris.append(LineString([tuple(Q.point(s, d)[0]) for s in np.linspace(haut, bas + 6 * sens, 30)]).buffer(6.0, cap_style=2))
        pris.append(LineString([tuple(Q.point(bas + 6 * sens, d)[0]), tuple(Q.point(bas + 6 * sens, FRONTS[t - 1] - 6)[0])]).buffer(8.5, cap_style=2))
    places, compte, murs = [], {}, []

    def choisir(x, z, reste, refus=()):
        """Le modèle le plus loin de ses semblables, parmi ceux qui tiennent."""
        notes = []
        for c, nom in M.items():
            if c in refus or LARGEUR[nom] > reste or compte.get(c, 0) >= VISITABLES.get(c, 99):
                continue
            pres = min((math.hypot(x - a, z - b) for q, a, b in places if q == c), default=400.0)
            if pres >= MEME * (1.5 if c == "4" else 1.0):
                notes.append((min(pres, 260) * (0.6 + 0.8 * alea.random()) / (1 + 0.04 * compte.get(c, 0)), c))
        return max(notes)[1] if notes else None

    for rang, (t, s, fin, nu) in enumerate(RANGEES):
        y = NIVEAU_HAUT if t == 4 else NIVEAUX[t]
        while s < fin:
            courbe = abs(Q.cap[min(int(s) + 20, Q.long - 1)] - Q.cap[int(np.clip(s - 4, 0, Q.long - 1))]) > 0.12
            vise = int(alea.integers(2, 4 if courbe else 6))
            angle, avance = math.radians(alea.uniform(-3.5, 3.5)), float(alea.integers(0, 3))
            p0, n0 = Q.point(s, nu - avance)
            centre = Q.arc(s, nu + 16, vise * 9.5)
            n = Q.point(centre, nu)[1]
            n = np.array([n[0] * math.cos(angle) - n[1] * math.sin(angle), n[0] * math.sin(angle) + n[1] * math.cos(angle)])
            tang, cours, poses, bandes = np.array([-n[1], n[0]]), 0.0, 0, []
            refus = set()
            while poses < vise:
                p = p0 + tang * (cours + 10)
                c = choisir(p[0], p[1], 24, refus)
                if c is None:
                    RAISONS["modele"] += 1
                    break
                nom, larg = M[c], LARGEUR[M[c]]
                recul = 16.5 + int(alea.integers(0, 4))
                p = p0 + tang * (cours + larg / 2) + n * recul
                f = fiche(nom)
                corps = boite(p[0], p[1], n[0], n[1], larg - 0.3, max(14.2, f["haut"][2]), 14.2)
                sols = [lire(a, b) - y for a, b in list(corps.exterior.coords)[:4] + [tuple(p)]]
                devant = p - n * (f["haut"][2] + 5)
                if abs(lire(*devant) - y) > 1.4 or abs(lire(*(devant + tang * larg / 3)) - y) > 1.4 or abs(lire(*(devant - tang * larg / 3)) - y) > 1.4:
                    RAISONS["devant"] += 1
                    break
                if min(sols) < -4.5 or max(sols) > 13 or any(corps.intersects(q) for q in pris):
                    RAISONS["creux" if min(sols) < -4.5 else "bosse" if max(sols) > 13 else "pris"] += 1
                    if len(refus) < 6:  # un autre modèle, moins large ou sans balcon, tient peut-être
                        refus.add(c)
                        continue
                    break
                teinte = {}
                for k, table in (("Wall", MURS), ("Stone", PIERRES), ("Roof", TOITS), ("Accent", VOLETS)):
                    libres = [v for v in table if v not in murs[-2:]] or table
                    teinte[k] = [int(v) for v in libres[alea.integers(len(libres))]]
                    if k == "Wall":
                        murs.append(tuple(teinte[k]))
                dedans = {"interieur": INTERIEURS[nom]} if nom in INTERIEURS else {}
                poser(nom, p[0], p[1], y, lacet_vers(-n[0], -n[1]), emprise=(-larg / 2, larg / 2, -14.0, f["haut"][2]),
                      groupe=f"maisons_{rang}", couleurs=teinte, **dedans)
                places.append((c, p[0], p[1]))
                compte[c] = compte.get(c, 0) + 1
                bandes.append(boite(p[0], p[1], n[0], n[1], larg, 14.2, 14.2))
                cours += larg
                poses += 1
            pris += bandes
            if poses:  # une ruelle, parfois une cour
                s = Q.arc(s, nu + 16, cours + (20 if alea.random() < 0.1 else float(alea.uniform(4, 7))))
            else:
                s += 0.8
    print("refus :", dict(RAISONS))
    print("maisons par modèle :", dict(sorted(compte.items())))


SEMAPHORE = (-28262.0, 742.0)


def uniques():
    for nom, s, d, a in UNIQUES:
        dedans = {"interieur": INTERIEURS[CP + nom]} if CP + nom in INTERIEURS else {}
        if "grue" in nom:  # sa volée passe au-dessus de l'eau : seul le socle touche le sol
            dedans["emprise"] = (-10, 10, -10, 9)
        au_quai(CP + nom, s, d, NIVEAUX[0], a, solide=nom != "chantier_naval_coque", **dedans)
    for nom, s, d, larg in SERVICES:
        f = fiche(MV + nom)
        dedans = {"interieur": INTERIEURS[MV + nom]} if MV + nom in INTERIEURS else {}
        au_quai(MV + nom, s, d, NIVEAUX[3 if d > 200 else 0], emprise=(-larg / 2, larg / 2, f["bas"][2], f["haut"][2]), **dedans)
    for nom, s, d in NAVIRES:
        a_flot(nom, s, d)
    # Le pont du quai, à la bouche du fleuve ; l'eau passe à 7 dans le modèle, la rue arrive à 12.
    au_quai("val_daube_route/pont_festival", FLEUVE_S, 32, NIVEAUX[0] - 12, solide=False,
            couleurs={"Stone": [226, 216, 196], "RockB": [196, 188, 172]})
    # Chaîne : le treuil au sud, la cloche au nord ; +X du modèle vers le nord (lacet 90).
    z = PASSE_Z + PASSE / 2
    poser(CP + "chaine_tour_treuil", PASSE_X, z, MER - 2, 90.0, emprise=(-13.8, 13.8, -13.8, 14.8))
    for k in range(4):
        poser(CP + "chaine_travee", PASSE_X, z - 22 - 24 - 48 * k, MER - 2, 90.0, solide=False)
    poser(CP + "chaine_tour_cloche", PASSE_X, z - PASSE, MER - 2, 90.0, emprise=(-13.4, 13.4, -12.8, 13.9))


def semaphore(sol):
    x, z = SEMAPHORE
    y = sol(x, z)
    lac = lacet_vers(0.6, 0.8)  # l'escalier monte face au port
    poser(CP + "semaphore_tour", x, z, y, lac)
    c, s = math.cos(math.radians(lac)), math.sin(math.radians(lac))

    def local(px, py, pz):  # repère du modèle -> monde
        return x + px * c + pz * s, y + py, z - px * s + pz * c

    r = 25.0
    a, b = math.cos(math.radians(r)), math.sin(math.radians(r))
    px, py, pz = -4.2, 70.0, 3.7
    q = local(px, py, pz)
    poser(CP + "semaphore_regulateur", q[0], q[2], q[1], lac, solide=False, roulis=r)
    for signe, angle in ((-1, r - 60), (1, r - 80)):
        q = local(px + signe * 9 * a, py + signe * 9 * b, pz + 0.6)
        poser(CP + "semaphore_indicateur", q[0], q[2], q[1], lac, solide=False, roulis=angle)


def decor(lire):
    y = NIVEAUX[0]
    for cle, s, d, a in (
            ("tonneaux", 290, 18, 20), ("caisses", 280, 26, -12), ("caisses", 356, 16, 8), ("tonneaux", 436, 20, 80),
            ("caisses", 672, 20, 30), ("tonneaux", 686, 26, -40), ("caisses", 724, 28, 15), ("caisses", 772, 34, 70),
            ("tonneaux", 786, 22, 10), ("tonneaux", 146, 24, 60), ("caisses", 566, 22, -25)):
        au_quai(MOB + "tonneaux_caisses", s, d, y, a + (90 if cle == "caisses" else 0))
    for cle, s, d, a in (("etal_poteries", 448, 26, 0), ("etal_fruits", 462, 26, 0), ("etal_etoffes", 500, 26, 0), ("abreuvoir", 546, 260, 0),
                         ("borne_pierre", 300, 40, 0), ("charrette", 574, 30, 70), ("poteau_indicateur", 505, 262, 0)):
        au_quai(MOB + cle, s, d, NIVEAUX[3 if d > 200 else 0], a)
    # Bancs du belvédère, face au port
    for v in (-46, -30, 30, 46):
        au_quai(MOB + "banc_pierre", Q.arc(AXE, FINS[2] + TALUS + 8, v), FINS[2] + TALUS + 8, NIVEAUX[3], 0)
    # Lampadaires : le long des quais et au bord des trois rues hautes, hors escaliers, rampes et fleuve
    for t, d in ((0, 19.0), (1, 103.5), (2, 176.5), (3, 249.5)):
        s = 30.0 if t else 24.0
        while s < Q.long - 24:
            p, n = Q.point(s, d)
            pied = Point(p).buffer(1.6)
            libre = abs(s - FLEUVE_S) > 40 and all(abs(s - e) > (62 if e == AXE and t else 18) for e, _ in ESCALIERS) and not any(
                e[1].buffer(1).intersects(pied) for e in EMPRISES) and not any(c[3].intersects(pied) for c in PORTES) and not any(
                k in (t, t + 1) and min(h, b) - 24 < s < max(h, b) + 24 for h, b, k in RAMPES if t)
            if libre and abs(lire(p[0], p[1]) - NIVEAUX[t]) < 0.8:
                poser(MOB + "lampadaire_pierre_fer", p[0], p[1], NIVEAUX[t], lacet_vers(n[0], n[1]))
            s = Q.arc(s, d, 46.0)
    formes = ("barque_rames", "barque_mat", "barque_tableau")
    for k, (s, d, a) in enumerate(((196, -9, 4), (290, -20, 40), (338, -9, -4), (352, -22, 60), (500, -9, 2), (522, -10, -6), (548, -24, 70),
                                   (612, -9, 5), (636, -10, -3), (630, -30, 30), (470, -70, 30), (330, -84, 75), (590, -90, -30))):
        a_flot(formes[k % 3], s, d, a)
    for s, d, a in ((143, 36, 8), (44, 30, -6)):
        au_quai("val_daube_champs/tas_de_bois", s, d, y, a)
    au_quai("brechemoulin/pile_de_sacs", 730, 14, y, 20)
    au_quai(CP + "anse_sechoir_filets", 186, 18, y, 0)
    au_quai(CP + "anse_sechoir_poisson", 618, 20, y, 6)


# ------------------------------------------------------------------------------------------------- relief
def chemin(H, X, Z, sol, pts, demi, nom="Cobblestone", bord=10.0):
    """Chaussée continue le long de points (x, z, y) : sol à la hauteur de l'axe, raccord doux de chaque côté."""
    ligne = LineString([(p[0], p[1]) for p in pts])
    ech = np.arange(0, ligne.length, 2.0)
    axe = np.array([ligne.interpolate(e).coords[0] for e in ech])
    cumul = [ligne.project(Point(p[0], p[1])) for p in pts]
    y = ndi.gaussian_filter1d(np.interp(ech, cumul, [p[2] for p in pts]), 6, mode="nearest")
    d, k = cKDTree(axe).query(np.column_stack([X.ravel(), Z.ravel()]))
    d, cible = d.reshape(X.shape), y[k].reshape(X.shape)
    H[:] = H + (cible - H) * (1 - lisse(demi, demi + bord, d))
    sol[d < demi - 1] = nom


def aplanir(H, X, Z, marge, raccord):
    """Sol à plat sous chaque bâtiment, jusqu'à `marge` studs de ses murs."""
    for _, poly, y in EMPRISES:
        if y > 1:
            x0, z0, x1, z1 = poly.buffer(marge + raccord).bounds
            i0, i1 = int((x0 - X[0, 0]) / PAS), int((x1 - X[0, 0]) / PAS) + 2
            j0, j1 = int((z0 - Z[0, 0]) / PAS), int((z1 - Z[0, 0]) / PAS) + 2
            bout = (slice(j0, j1), slice(i0, i1))
            t = 1 - lisse(marge, marge + raccord, distance(poly, points(X[bout], Z[bout])))
            H[bout] += (y - H[bout]) * t


def relief(nat):
    w, prof_z = nat["w"], nat["d"]
    X, Z = np.meshgrid(nat["x0"] + (np.arange(w) + 0.5) * PAS, nat["z0"] + (np.arange(prof_z) + 0.5) * PAS)
    est = nat["x0"] + w * PAS
    N = np.array(nat["hauteurs"], float).reshape(prof_z, w) / 10
    naturel = np.array(nat["noms"], dtype=object)[np.array(nat["sols"]).reshape(prof_z, w)]
    mouille = np.array(nat["eaux"]).reshape(prof_z, w) > -99999
    sol = naturel.copy()
    S, D = Q.reperer(X, Z)
    onde = ndi.gaussian_filter(np.random.default_rng(5).normal(size=X.shape), 9)
    onde /= onde.std()

    # Ria : bassin, passe et chenal qui s'ouvre vers le large.
    a, b, px, pz = Q.pts[0], Q.pts[-1], PASSE_X, PASSE_Z
    large_mer = (N < -1.5) & (X < px - 60)
    bassin = Polygon(np.vstack([Q.pts[::8], [b], [px, pz + 112], [px, pz - 112], [a]]))
    chenal = Polygon([(px + 4, pz - 112), (px + 4, pz + 112), (-28330, 1240), (-28560, 1330), (-28800, 1420), (-29300, 1560),
                      (-29300, 700), (-28900, 800), (-28640, 880), (-28420, 900), (-28300, 930)])
    dedans = contains_xy(bassin.union(chenal), X, Z) | large_mer
    prof = ndi.distance_transform_edt(dedans) * PAS
    bord = ndi.distance_transform_edt(~dedans) * PAS

    # Côte naturelle : falaise de craie bornée par la distance à l'eau, plage au pied des basses terres.
    H = np.where(dedans, np.maximum(FOND, -1.0 - 0.55 * prof), np.minimum(N, 1.5 + bord * np.maximum(1.5 + 0.45 * onde, 0.8)))
    H = np.where(large_mer, np.minimum(N, H), H)
    H = np.where(~dedans & (N < 3) & (N >= -1) & (bord < 200), np.maximum(H, np.minimum(3.0, 0.8 + 0.09 * bord)), H)

    # Amphithéâtre. Plein jusqu'à la dernière terrasse, fondu ensuite et au bout des deux bras.
    T = np.full(X.shape, NIVEAUX[0])
    for k, fin in enumerate(FINS):
        T += (NIVEAUX[k + 1] - NIVEAUX[k]) * np.clip((D - fin - 1 + 1.2 * onde) / (TALUS - 2), 0, 1)
    T += (NIVEAU_HAUT - NIVEAUX[3]) * lisse(300, 322, D)
    bout = lisse(-20, 150, X - Q.pts[0][0] + 26 * onde - 0.25 * np.clip(D - 60, 0, 300)) + (D < 50) * lisse(-24, 0, X - Q.pts[0][0])
    poids = np.where(D > 2, (1 - lisse(385, 540, D)) * np.clip(bout, 0, 1), 0)
    H = H + (T - H) * poids
    # Sous les modules de quai (16 studs de large) : vide côté eau, plein côté terre.
    dalle = (D > -4) & (D < 18) & (X > Q.pts[0][0] - 4)
    H = np.where(dalle, np.where(D < 13.5, FOND, H - 0.5), H)
    H = np.where((D < 0) & contains_xy(bassin.buffer(6), X, Z) & (X > px + 60), np.minimum(H, np.maximum(FOND, -8 + 0.6 * D)), H)

    # Le fleuve : son tracé naturel, puis tout droit vers la trouée du quai, entre deux rives rocheuses.
    bouche, amont = Q.point(FLEUVE_S, 0)[0], Q.point(FLEUVE_S, 200)[0]
    fl = min(nat["rivieres"], key=lambda f: min(math.dist(q[:2], bouche) for q in f))
    haut_fl = []
    for q in fl:
        if math.dist(q[:2], bouche) < 330:
            break
        haut_fl.append(q)
    niv = max(haut_fl[-1][2], 1.0)
    dd = FLEUVE_DEMI * 2
    fl = haut_fl + [[*amont, niv * 0.75, 58], [*Q.point(FLEUVE_S, 120)[0], niv * 0.3, dd + 6], [*Q.point(FLEUVE_S, 70)[0], 0.0, dd],
                    [*bouche, 0.0, dd], [*Q.point(FLEUVE_S, -40)[0], 0.0, dd]]
    fl = [q for q in fl if nat["x0"] - 300 < q[0] < est + 300 and nat["z0"] - 300 < q[1]]
    ligne = LineString([q[:2] for q in fl])
    ech = np.arange(0, ligne.length, 3.0)
    axe = ndi.gaussian_filter1d(np.array([ligne.interpolate(e).coords[0] for e in ech]), 9, axis=0, mode="nearest")
    cumul = [ligne.project(Point(q[0], q[1])) for q in fl]
    lv, demi = np.interp(ech, cumul, [q[2] for q in fl]), np.interp(ech, cumul, [q[3] / 2 for q in fl])
    dr, k = cKDTree(axe).query(np.column_stack([X.ravel(), Z.ravel()]))
    dr, lv, demi = dr.reshape(X.shape), lv[k].reshape(X.shape), demi[k].reshape(X.shape)
    en_ville = (D < 545) & (D > -30)
    lit = lv - 7.5 * (1 - 0.8 * np.clip(dr / demi, 0, 1) ** 2)
    berge = lv + 2.2 + np.clip(dr - demi - 3, 0, None) * (1.45 + 0.25 * onde)
    H = np.where(en_ville, np.minimum(H, np.where(dr < demi, lit, berge)), H)
    fleuve = en_ville & (dr < demi + 10) & (H < lv)

    # Matières de la ville
    ville = poids > 0.5
    pente = np.hypot(*np.gradient(H, PAS))
    vieux = (D < 400) & (D > 0) & ((sol == "Cobblestone") | (sol == "Ground"))
    # Lisière de l'herbe : grandes langues, petites touffes et grains, sinon le bord de la zone se lit comme un trait droit.
    hasard = np.random.default_rng(1911)
    lisiere = np.zeros(X.shape)
    for echelle, force in ((14, 0.20), (5, 0.12), (1.2, 0.08)):
        bruit = ndi.gaussian_filter(hasard.standard_normal(X.shape), echelle)
        lisiere += force * bruit / bruit.std()
    herbe = poids > np.clip(0.5 + lisiere, 0.06, 0.94)
    sol[herbe | (vieux & (poids > 0.75))] = "Grass"
    sol[ville & (onde > 0.75) & (sol == "Grass")] = "LeafyGrass"  # herbe rase, tachée d'herbe plus verte
    for a_, b_ in RUES:
        sol[(poids > 0.8) & (D > a_ - 1) & (D < b_ + 1.5 * onde)] = "Cobblestone"
    sol[(bord < 26) & ~dedans & ~ville & (H < 3.5)] = "Sand"
    sol[dedans | (H < 0) | fleuve] = "Sand"
    sol[(pente > 0.8) & ~dedans & ~fleuve & (H > 0.5) & ((sol != "Cobblestone") | (dr < demi + 45))] = "Limestone"
    talus = ville & (pente > 0.8) & (sol == "Limestone") & (dr > demi + 45)  # entre deux terrasses : l'herbe tient, la craie perce
    sol[talus & (onde > -0.9)] = "LeafyGrass"

    # Môles d'enrochement jusqu'aux tours de la chaîne
    zs = pz + PASSE / 2
    for p0, tour in ((Q.point(4, 14)[0], (px, zs - PASSE)), (Q.point(Q.long - 4, 14)[0], (px, zs))):
        ligne = LineString([tuple(p0), ((p0[0] + tour[0]) / 2, p0[1] * 0.75 + tour[1] * 0.25), tour])
        for dist, large in ((distance(ligne, points(X, Z)), 10), (np.hypot(X - tour[0], Z - tour[1]), 18)):
            # La tour en ruine a son seuil à 0,4 : le môle descend jusqu'à elle.
            bas_mole = 3.9 * (1 - lisse(32, 66, np.hypot(X - tour[0], Z - tour[1]))) if tour[1] < pz else 0.0
            mole = 4.4 - bas_mole - np.clip((dist - large - 3 + 1.5 * onde) / 1.5, 0, 40)
            touche = mole > H
            H = np.maximum(H, mole)
            if tour[1] < pz:
                H = np.where(np.hypot(X - tour[0], Z - tour[1]) < 32, np.minimum(H, 0.5), H)
            sol[touche] = "Rock"
            sol[dist < large] = "Cobblestone"

    # Rampe des charrettes, dans les talus
    aplanir(H, X, Z, 2.0, 5.0)
    # La mise à plat ne doit pas remonter le sol dans les quais ; souille creusée sous les navires.
    dalle &= (S > 18) & (S < Q.long - 18) & (np.abs(S - FLEUVE_S) > 34)
    H = np.where(dalle, np.where(D < 13.5, FOND, NIVEAUX[0] - 0.5), H)
    for _, poly, tirant in FLOTTE:
        H = np.where(distance(poly, points(X, Z)) < 3, np.minimum(H, -tirant - 1.0), H)
    for haut, bas, t in RAMPES:
        d = FINS[t - 1] + TALUS / 2
        pts = []
        sens = math.copysign(1, bas - haut)
        for s in np.linspace(haut - 14 * sens, bas + 14 * sens, 40):
            f = np.clip((haut - s) / (haut - bas), 0, 1)
            pts.append((*Q.point(float(s), d)[0], NIVEAUX[t] + (NIVEAUX[t - 1] - NIVEAUX[t]) * f))
        chemin(H, X, Z, sol, pts, 7.0, bord=3.0)
        p1, p2 = Q.point(bas + 6 * sens, d)[0], Q.point(bas + 6 * sens, sum(RUES[t - 1]) / 2)[0]
        chemin(H, X, Z, sol, [(*p1, NIVEAUX[t - 1]), (*p2, NIVEAUX[t - 1])], 8.0, bord=3.0)

    # Escaliers : le sol passe juste sous les marches.
    for s, nb in ESCALIERS:
        p0, n = Q.point(s, 0)
        u, v = (X - p0[0]) * n[0] + (Z - p0[1]) * n[1], -(X - p0[0]) * n[1] + (Z - p0[1]) * n[0]
        demi = nb * LARGEUR_VOLEE / 2
        for k in range(3):
            haut = FINS[k] + TALUS + float(ecart(s, FINS[k] + TALUS))
            pied, large = NIVEAUX[k], np.abs(v) < demi + 1.5
            marche = pied + np.interp(u - haut + MONTEE, [0, 18, 26, 44], [0, 9, 9, 18])
            H = np.where(large & (u > haut - MONTEE - 2) & (u < haut - 4), np.maximum(marche - 1.8, pied - 0.3), H)
            H = np.where(large & (u >= haut - 4) & (u < haut + 2), NIVEAUX[k + 1] - 0.05 - np.clip(haut - 0.4 - u, 0, 4), H)
            for a, b, niv in ((haut - MONTEE - 14, haut - MONTEE, NIVEAUX[k]), (haut, haut + 14, NIVEAUX[k + 1])):  # paliers pleins
                H = np.where((np.abs(v) < demi + 6) & (u >= a) & (u <= b) & (H > niv - 6), np.maximum(H, niv), H)
            # Au pied des murs : la terrasse basse reste plate jusqu'au talus.
            H = np.where((np.abs(v) >= demi + 1.5) & (np.abs(v) < demi + 8) & (u > haut - MONTEE - 2) & (u < haut - TALUS), pied, H)
        sol[(np.abs(v) < demi + 2) & (u > 40) & (u < 285) & ((sol == "Grass") | (sol == "Limestone"))] = "Cobblestone"

    # Les deux routes, de leur tracé naturel jusqu'à la haute ville. Celle d'Auréval franchit la crête du belvédère,
    # face au Grand Degré : c'est là que le port se découvre.
    p0, n = Q.point(AXE, 0)
    arrivees = {"route_de_l_ouest": [(*(p0 + n * 392), 62.0), (*(p0 + n * 330), 62.0), (*(p0 + n * 300), 60.0), (*(p0 + n * 258), 59.0)],
                "corniche_des_brisants": [(*Q.point(716, 258)[0], 59.0), (*Q.point(690, 257)[0], 59.0)]}
    for route in nat["routes"]:
        if route["id"] not in arrivees:
            print("route sans arrivée :", route["id"])
            continue
        fin = arrivees[route["id"]]
        trace = [q for q in route["points"] if nat["x0"] - 200 < q[0] < est + 200 and nat["z0"] - 200 < q[1] < nat["z0"] + prof_z * PAS + 200]
        if math.dist(trace[0][:2], Q.pts[int(AXE)]) < math.dist(trace[-1][:2], Q.pts[int(AXE)]):
            trace.reverse()  # du dehors vers la ville
        dehors = []
        for q in trace:
            if math.dist(q[:2], fin[0][:2]) < 130 or Q.reperer([q[0]], [q[1]])[1][0] < 400:
                break
            dehors.append(tuple(q[:3]))
        ligne = LineString([q[:2] for q in dehors + fin])  # coudes adoucis
        ech = np.arange(0, ligne.length, 6.0)
        axe_r = ndi.gaussian_filter1d(np.array([ligne.interpolate(e).coords[0] for e in ech]), 7, axis=0, mode="nearest")
        cumul = [ligne.project(Point(q[0], q[1])) for q in dehors + fin]
        haut = np.interp(ech, cumul, [q[2] for q in dehors + fin])
        print(f"{route['id']} : {len(dehors)} points gardés, pente max en ville {np.abs(np.diff(haut)).max() / 6:.2f}")
        chemin(H, X, Z, sol, [(*a_, float(h_)) for a_, h_ in zip(axe_r, haut)], 9.0, bord=24.0)

    # Sentier du sémaphore
    x, z = SEMAPHORE
    i, j = int((x - nat["x0"]) / PAS), int((z - nat["z0"]) / PAS)
    ys = round(float(N[j - 4:j + 5, i - 4:i + 5].mean()), 1)
    r = np.hypot(X - x, Z - z)
    H = H + (ys - H) * (1 - lisse(22, 60, r))
    p1 = Q.point(16, 170)[0]
    sentier = []
    for f in np.linspace(0, 1, 14):
        sx, sz = p1[0] + (x + 10 - p1[0]) * f + 10 * math.sin(f * 9), p1[1] + (z + 14 - p1[1]) * f
        sentier.append((sx, sz, float(H[int((sz - nat["z0"]) / PAS), int((sx - nat["x0"]) / PAS)])))
    chemin(H, X, Z, sol, sentier, 4.0, "Ground", 9.0)
    sol[r < 15] = "Cobblestone"

    # Bord du rectangle : le relief naturel, exactement.
    marge = np.minimum.reduce([X - nat["x0"], est - X, Z - nat["z0"], nat["z0"] + prof_z * PAS - Z])
    f = lisse(10, 110, marge)
    H = N + (H - N) * f
    sol = np.where(f < 0.35, naturel, sol)
    voisin = f < 0.3 + 0.12 * onde  # raccord : les matières d'origine du continent, sans notre teinte
    niveau = np.where((H < MER) & (dedans | (N < 0) | (bord < 60)), MER, np.nan)
    naturelle = np.array(nat["eaux"]).reshape(prof_z, w) / 10
    niveau = np.where(np.isnan(niveau) & mouille & (H < naturelle) & (poids < 0.02), naturelle, niveau)
    niveau = np.where(fleuve & (H < lv) & (f > 0.99), np.maximum(lv, MER), niveau)
    for _, poly, y in EMPRISES:  # sous un bâtiment et à son pied : terre battue, aucune herbe qui perce
        if y > 1:
            x0, z0, x1, z1 = poly.buffer(8).bounds
            bout = (slice(int((z0 - Z[0, 0]) / PAS), int((z1 - Z[0, 0]) / PAS) + 2), slice(int((x0 - X[0, 0]) / PAS), int((x1 - X[0, 0]) / PAS) + 2))
            loin, ici = distance(poly, points(X[bout], Z[bout])), sol[bout]
            ici[(loin < 1) | ((loin < 4.5 + 1.5 * onde[bout]) & np.isin(ici, ("Grass", "LeafyGrass")))] = "Ground"
    sol = np.where(voisin, np.char.add(sol.astype(str), "@"), sol.astype(str))
    return X, Z, H, sol, niveau


# ------------------------------------------------------------------------------------------------- planche
TEINTES = {"Cobblestone": (126, 116, 100), "Grass": (112, 124, 68), "LeafyGrass": (84, 106, 58), "Limestone": (206, 194, 168),
           "Rock": (138, 134, 126), "Sand": (204, 182, 138), "Ground": (128, 106, 78), "Mud": (110, 98, 80), "Pavement": (170, 166, 158)}
VIGNETTES = {}


def vignette(cle, couleurs, ech):
    """Le modèle vu de dessus, d'après ses triangles : (image RVBA, x0, z0)."""
    k = (cle, json.dumps(couleurs, sort_keys=True), ech)
    if k in VIGNETTES:
        return VIGNETTES[k]
    import couverture as cv
    d, m = next(iter(imp.modeles([cle])))
    base = {p: c[0] for p, c in imp.matieres(d, m).items()} | (couleurs or {})
    f = fiche(cle)
    x0, z0 = f["bas"][0] - 1, f["bas"][2] - 1
    lw, lh = int((f["haut"][0] - x0 + 1) * ech) + 2, int((f["haut"][2] - z0 + 1) * ech) + 2
    img, prof = np.zeros((lh, lw, 4), np.float32), np.full((lh, lw), -1e9)
    soleil = np.array([-0.45, 0.8, -0.4])
    for piece, t in cv.triangles(imp.CARTE / d / m["fichier"]).items():
        n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
        aire = np.linalg.norm(n, axis=1)
        n = n / np.maximum(aire, 1e-9)[:, None]
        i = np.repeat(np.arange(len(t)), np.clip((aire * ech * ech * 1.6).astype(int) + 1, 1, 4000))
        r = np.random.default_rng(1).random((len(i), 2))
        r = np.where(r.sum(1, keepdims=True) > 1, 1 - r, r)
        p = t[i, 0] + (t[i, 1] - t[i, 0]) * r[:, :1] + (t[i, 2] - t[i, 0]) * r[:, 1:]
        lum = 0.62 + 0.5 * np.clip(n[i] @ soleil, 0, 1)
        o = np.argsort(p[:, 1])
        u, v, y, lum = ((p[o, 0] - x0) * ech).astype(int), ((p[o, 2] - z0) * ech).astype(int), p[o, 1], lum[o]
        g = y >= prof[v, u]
        u, v, y, lum = u[g], v[g], y[g], lum[g]
        img[v, u, :3] = np.array(base.get(piece, (150, 150, 150)))[None] * lum[:, None]
        img[v, u, 3] = 255
        prof[v, u] = y
    VIGNETTES[k] = (img.clip(0, 255).astype(np.uint8), x0, z0)
    return VIGNETTES[k]


def planche(X, Z, H, sol, niveau, sortie, cadre, ech, titre):
    from PIL import Image, ImageDraw
    x0, x1, z0, z1 = cadre
    i0, i1 = int((x0 - X[0, 0]) / PAS), int((x1 - X[0, 0]) / PAS)
    j0, j1 = int((z0 - Z[0, 0]) / PAS), int((z1 - Z[0, 0]) / PAS)
    h, s, e = H[j0:j1, i0:i1], sol[j0:j1, i0:i1], niveau[j0:j1, i0:i1]
    rgb = np.zeros((*h.shape, 3))
    for nom in np.unique(s.astype(str)):
        rgb[s == nom] = TEINTES.get(nom.rstrip("@"), (200, 60, 200))
    gz, gx = np.gradient(h, PAS)
    ombre = np.clip(0.8 + 0.59 * (gx * 0.6 + gz * 0.55) / np.sqrt(1 + gx * gx + gz * gz), 0.4, 1.35)
    rgb *= ombre[..., None]
    f = np.clip((MER - h) / 14, 0, 1)[..., None]
    rgb = np.where(~np.isnan(e)[..., None], np.array([132, 178, 178]) * (1 - f) + np.array([44, 92, 118]) * f, rgb)
    im = Image.fromarray(rgb.clip(0, 255).astype(np.uint8)).resize((int((x1 - x0) * ech), int((z1 - z0) * ech)), Image.BICUBIC)
    for p in sorted(POSES, key=lambda q: q["y"]):
        if not (x0 < p["x"] < x1 and z0 < p["z"] < z1) or "roulis" in p:
            continue
        v, vx, vz = vignette(p["cle"], p.get("couleurs"), ech)
        cote = int(2 * ech * max(abs(vx), abs(vz), v.shape[1] / ech + vx, v.shape[0] / ech + vz)) + 4
        toile = Image.new("RGBA", (cote, cote))
        toile.paste(Image.fromarray(v), (int(cote / 2 + vx * ech), int(cote / 2 + vz * ech)))
        toile = toile.rotate(p["lacet"], Image.BICUBIC)
        coin = (int((p["x"] - x0) * ech - cote / 2), int((p["z"] - z0) * ech - cote / 2))
        noir = Image.new("RGBA", toile.size, (20, 26, 34, 255))
        noir.putalpha(toile.getchannel("A").point(lambda a: a * 0.4))
        if not p["cle"].endswith(("quai_droit", "quai_nu", "escalier", "pont_festival", "volee", "palier", "soutenement", "parapet")):
            im.paste(noir, (coin[0] + int(5 * ech), coin[1] + int(4 * ech)), noir)
        im.paste(toile, coin, toile)
    g = ImageDraw.Draw(im)
    g.rectangle([12, 12, 12 + 100 * ech, 16], fill=(255, 255, 255))
    g.text((14, 22), f"{titre} ; trait = 100 studs, nord en haut", fill=(255, 255, 255))
    sortie.parent.mkdir(parents=True, exist_ok=True)
    im.convert("RGB").save(sortie, quality=88)


# ------------------------------------------------------------------------------------------------- contrôles
def controler(H, X, Z, seules=None):
    fautes = []
    hautes = [e for e in seules or EMPRISES if e[2] > 1]

    def ici(e):
        return f"{e[0]} ({e[1].centroid.x:.0f}, {e[1].centroid.y:.0f})"

    for a in range(len(hautes)):
        for b in range(a + 1, len(hautes)):
            aire = hautes[a][1].buffer(-0.8).intersection(hautes[b][1].buffer(-0.8)).area
            if aire > 3:
                fautes.append(f"{ici(hautes[a])} mord {ici(hautes[b])} de {aire:.0f}")
    for s, nb in [] if seules else ESCALIERS:
        p0, n = Q.point(s, 0)
        couloir = LineString([tuple(p0 + n * 48), tuple(p0 + n * 268)]).buffer(nb * LARGEUR_VOLEE / 2 + FLANC, cap_style=2)
        fautes += [f"{ici(e)} bouche l'escalier {s:.0f}" for e in hautes if e[1].intersects(couloir)]
    for haut, bas, t in [] if seules else RAMPES:
        d = FINS[t - 1] + TALUS / 2
        ligne = LineString([tuple(Q.point(s, d)[0]) for s in np.linspace(haut, bas, 30)])
        print(f"rampe {t} : {ligne.length:.0f} studs, pente {18 / ligne.length:.2f}")
        sens = math.copysign(1, bas - haut)
        sortie = LineString([tuple(Q.point(bas + 6 * sens, d)[0]), tuple(Q.point(bas + 6 * sens, FRONTS[t - 1] - 6)[0])])
        corps = ligne.buffer(6.5, cap_style=2).union(sortie.buffer(7))
        fautes += [f"{ici(e)} mord la rampe {t}" for e in hautes if e[1].intersection(corps).area > 4]
    for e in hautes:
        c = np.array(list(e[1].exterior.coords[:4]) + [e[1].centroid.coords[0]])
        h = ndi.map_coordinates(H, [(c[:, 1] - Z[0, 0]) / PAS, (c[:, 0] - X[0, 0]) / PAS], order=1) - e[2]
        d = Q.reperer(c[:, 0], c[:, 1])[1]
        h = np.where((d > 0) & (d < 20), 0, h)  # posé sur la dalle du quai
        if h.max() > 2.5 or h.min() < -3:
            fautes.append(f"{ici(e)} : sol de {h.min():+.1f} à {h.max():+.1f} autour du seuil")
    return fautes


def lire_sol(H, X, Z, x, z):
    return ndi.map_coordinates(H, [(np.asarray(z) - Z[0, 0]) / PAS, (np.asarray(x) - X[0, 0]) / PAS], order=1)


def controler_v2(H, X, Z, niveau):
    """Portes, eau, quais, escaliers, navires et voisins identiques. Rend les fautes, imprime les mesures."""
    fautes, eau = [], np.where(np.isnan(niveau), 0.0, 1.0)

    def grille(poly, pas=2.0):
        x0, z0, x1, z1 = poly.bounds
        a, b = np.meshgrid(np.arange(x0, x1, pas), np.arange(z0, z1, pas))
        g = contains_xy(poly, a, b)
        return a[g], b[g]

    # Rien dans l'eau
    noyes = 0
    for nom, poly, y in EMPRISES:
        if y > 1 and "grue" not in nom and "chaine" not in nom:
            a, b = grille(poly)
            d = Q.reperer(a, b)[1]
            a, b = a[(d < 0) | (d > 20)], b[(d < 0) | (d > 20)]
            if len(a) and (lire_sol(eau, X, Z, a, b).max() > 0.5 and lire_sol(H, X, Z, a, b).min() < 0):
                fautes.append(f"{nom} ({poly.centroid.x:.0f}, {poly.centroid.y:.0f}) touche l'eau")
                noyes += 1
    # Portes : 5 studs de large, libres sur 6 studs, sol à moins de 1,6 du seuil
    for nom, y, moi, couloir in PORTES:
        ici = f"{nom} ({couloir.centroid.x:.0f}, {couloir.centroid.y:.0f})"
        for k, e in enumerate(EMPRISES):
            if k != moi and e[1].intersection(couloir).area > 1.5:
                fautes.append(f"porte de {ici} bouchée par {e[0]}")
        a, b = grille(couloir)
        h = lire_sol(H, X, Z, a, b) - y
        if h.min() < -1.6 or h.max() > 1.0:
            fautes.append(f"porte de {ici} : sol de {h.min():+.1f} à {h.max():+.1f}")
    # Quais : le terrain reste sous la dalle
    pire = -99.0
    for s in range(20, Q.long - 20, 2):
        if abs(s - FLEUVE_S) < 34:
            continue
        for d in np.arange(0.5, 15.6, 1.5):
            p = Q.point(s, d)[0]
            pire = max(pire, float(lire_sol(H, X, Z, [p[0]], [p[1]])[0]) - NIVEAUX[0])
    print(f"quais : terrain au plus haut {pire:+.2f} par rapport à la dalle")
    if pire > -0.2:
        fautes.append(f"le sol déborde sur un quai de {pire:+.2f}")
    # Escaliers : terrain sous les marches, raccord en haut et en bas
    for s, nb in ESCALIERS:
        p0, n = Q.point(s, 0)
        tang = np.array([-n[1], n[0]])
        for k in range(3):
            haut = FINS[k] + TALUS + float(ecart(s, FINS[k] + TALUS))
            u, v = np.meshgrid(np.arange(0.5, MONTEE, 1.0), np.linspace(-1, 1, 7) * (nb * LARGEUR_VOLEE / 2 - 1.5))
            q = p0 + n * (haut - MONTEE + u.ravel())[:, None] + tang * v.ravel()[:, None]
            m = NIVEAUX[k] + np.interp(u.ravel(), [0, 18, 26, 44], [0, 9, 9, 18])
            perce = float((lire_sol(H, X, Z, q[:, 0], q[:, 1]) - m).max())
            bas, sommet = (p0 + n * (haut + w) for w in (-MONTEE - 3, 3))
            hb, hs = (float(lire_sol(H, X, Z, [w[0]], [w[1]])[0]) for w in (bas, sommet))
            print(f"escalier {s:.0f}.{k} : terrain {perce:+.2f} sous les marches, pied {hb - NIVEAUX[k]:+.2f}, sommet {hs - NIVEAUX[k + 1]:+.2f}")
            if perce > 0.15 or abs(hb - NIVEAUX[k]) > 0.7 or abs(hs - NIVEAUX[k + 1]) > 0.7:
                fautes.append(f"escalier {s:.0f}.{k} mal raccordé")
    # Navires : assez d'eau sous la quille, hors du quai, pas l'un dans l'autre
    for k, (nom, poly, tirant) in enumerate(FLOTTE):
        a, b = grille(poly)
        fond = float(lire_sol(H, X, Z, a, b).max())
        d = Q.reperer(a, b)[1].max()
        if fond > -tirant - 0.3 or d > -1:
            fautes.append(f"{nom} ({poly.centroid.x:.0f}, {poly.centroid.y:.0f}) : fond {fond:.1f} pour {tirant:.1f} de tirant, d {d:.1f}")
        fautes += [f"{nom} touche {o[0]} ({poly.centroid.x:.0f}, {poly.centroid.y:.0f})" for o in FLOTTE[k + 1:] if poly.buffer(1).intersects(o[1])]
    # Deux maisons identiques trop proches
    m = [p for p in POSES if "maison_" in p["cle"]]
    proches = [math.hypot(a["x"] - b["x"], a["z"] - b["z"]) for i, a in enumerate(m) for b in m[i + 1:] if a["cle"] == b["cle"]]
    cotes = [min(((math.hypot(a["x"] - b["x"], a["z"] - b["z"]), b["cle"]) for b in m if b is not a))[1] == a["cle"] for a in m]
    print(f"{len(PORTES)} portes contrôlées, {len(FLOTTE)} bateaux, deux maisons identiques à {min(proches):.0f} studs au moins, "
          f"{sum(cotes)} côte à côte")
    return fautes


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    nat = json.loads((ENVOI / "mareval_nat.json").read_text())
    for f in (quais, escaliers, uniques):
        f()
    X, Z, H, sol, niveau = relief(nat)
    avant = H
    maisons(lambda x, z: float(lire_sol(avant, X, Z, [x], [z])[0]))
    decor(lambda x, z: float(lire_sol(avant, X, Z, [x], [z])[0]))
    X, Z, H, sol, niveau = relief(nat)
    # Une maison que la route laisse en l'air est retirée, puis le sol est refait.
    bancales = [k for k, e in enumerate(EMPRISES) if "maison_" in e[0] and ("sol de" in "".join(controler(H, X, Z, [e])) or any(
        k == q[2] and np.abs(lire_sol(H, X, Z, *np.array(q[3].exterior.coords).T) - q[1]).max() > 1.6 for q in PORTES))]
    for k in reversed(bancales):
        c = EMPRISES.pop(k)[1].centroid
        POSES.remove(min((p for p in POSES if "mareval_maison" in p["cle"]), key=lambda p: math.hypot(p["x"] - c.x, p["z"] - c.y)))
    if bancales:  # les portes suivent leurs maisons
        PORTES[:] = [(n_, y_, k_ - sum(b_ < k_ for b_ in bancales), c_) for n_, y_, k_, c_ in PORTES if k_ not in bancales]
        X, Z, H, sol, niveau = relief(nat)
    semaphore(lambda x, z: round(float(H[int((z - nat["z0"]) / PAS), int((x - nat["x0"]) / PAS)]), 1))
    print("\n".join(controler(H, X, Z) + controler_v2(H, X, Z, niveau)) or "aucune faute")
    for p in POSES:
        if isinstance(p.get("emprise"), tuple):
            del p["emprise"]
    nb = sum("/mareval_maison" in p["cle"] for p in POSES)
    print(f"{len(POSES)} poses, {nb} maisons, {sum(fiche(p['cle'])['tri'] for p in POSES)} triangles au plus près, "
          f"{sum(fiche(p['cle'])['pieces'] for p in POSES)} pièces")
    np.savez_compressed(ENVOI / "mareval.npz", H=H.astype(np.float32), sol=sol.astype(str), niveau=niveau.astype(np.float32),
                        x0=nat["x0"], z0=nat["z0"])
    imp.ecrire(ENVOI / "mareval_plan.json", json.dumps({"poses": POSES}, ensure_ascii=False))
    if "--sans-planche" not in sys.argv:
        dest = RACINE / "docs/captures/ville_cote"
        planche(X, Z, H, sol, niveau, dest / "plan_mareval.jpg", (-28420, -27340, 640, 1480), 1.6, "Port-de-Mareval")
        planche(X, Z, H, sol, niveau, dest / "plan_mareval_large.jpg", (-29290, -27070, 250, 1910), 0.7, "Port-de-Mareval, rectangle entier")


if __name__ == "__main__":
    main()
