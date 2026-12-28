"""Plan de Brasillon : terrasses, canaux de lave, place, montée vers la forge de Kolven, rues, maisons, muraille.

    lune run tools/carte/villes/cote_relief.luau -- 12160 15232 6784 9984 art/export/envoi/braise/brasillon_nat.json
    python tools/carte/villes/braise_plan.py        -> art/export/envoi/braise/brasillon.npz, brasillon_plan.json, planches

Repère : x = est, z = sud, y = haut, en studs. Axe de la ville (u, v) : origine au bout de la route, v descend la pente,
u regarde la rivière. La lave naît derrière la forge, descend trois terrasses de 10 studs par trois chutes, se partage au
bassin de la place : une branche nourrit les bains, l'autre finit dans la rivière. Les modules de canal font 24 studs :
toutes les cotes de l'axe en sont des multiples. Au bord du rectangle, le relief figé est rendu tel quel.
"""
import json
import math
import pathlib
import sys

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from scipy import ndimage as ndi
from scipy.interpolate import RegularGridInterpolator
from shapely import contains_xy
from shapely.affinity import rotate, translate
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import braise_lots as bl  # noqa: E402

imp = bl.imp
RACINE = imp.RACINE
ENVOI, VUES = RACINE / "art/export/envoi/braise", RACINE / "docs/captures/ville_braise"
PAS = 4.0
O = np.array([13700.0, 8350.0])                     # bout de la route
F = np.array([0.94, 0.342]) / math.hypot(0.94, 0.342)  # vers le bas de la pente
R = np.array([F[1], -F[0]])                          # vers la rivière
LACET = math.degrees(math.atan2(F[0], F[1]))         # façade tournée vers le bas de la pente
BAS, MARCHE = 612.0, 10.0                            # niveau de la place, hauteur d'une terrasse (chute du canal)
CHUTES = (66.0, 210.0, 378.0)                        # centre des chutes, studs en amont de la place
SOURCE, FORGE = 402.0, 486.0
PARTAGE = 42.0                                       # bassin de la place
QUAI, L_QUAI = 24.0, 14.0                            # rues de chaque côté du canal
RIVE = 30.0                                          # studs gardés naturels au bord de l'eau
alea = np.random.default_rng(7)


def monde(u, v):
    return O + np.multiply.outer(u, R) + np.multiply.outer(v, F) if np.ndim(u) else O + u * R + v * F


def lisse(a, b, v):
    t = np.clip((np.asarray(v, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------------------------------------- relief naturel
N = json.loads((ENVOI / "brasillon_nat.json").read_text(encoding="utf-8"))
W, D, X0, Z0 = N["w"], N["d"], N["x0"], N["z0"]
NAT = np.array(N["hauteurs"], float).reshape(D, W) / 10
EAU = np.array(N["eaux"], float).reshape(D, W) / 10
EAU = np.where(EAU > -9000, EAU, np.nan)
SOL = np.array(N["noms"])[np.array(N["sols"]).reshape(D, W)]
GX, GZ = np.meshgrid(X0 + (np.arange(W) + 0.5) * PAS, Z0 + (np.arange(D) + 0.5) * PAS)
U, V = (GX - O[0]) * R[0] + (GZ - O[1]) * R[1], (GX - O[0]) * F[0] + (GZ - O[1]) * F[1]
MOUILLE = EAU > NAT
D_EAU = ndi.distance_transform_edt(~MOUILLE) * PAS
GARDE = NAT.copy()
GARDE[MOUILLE] = np.nan


def lire(champ, x, z):
    return ndi.map_coordinates(champ, [[(z - Z0) / PAS - 0.5], [(x - X0) / PAS - 0.5]], order=1, mode="nearest")[0]


# Sol lissé qui commande les terrasses, corrigé sur l'axe pour que les ressauts tombent sous les chutes.
plein = ndi.gaussian_filter(np.where(MOUILLE, 0, NAT), 5) / np.maximum(ndi.gaussian_filter((~MOUILLE).astype(float), 5), 1e-3)
AXE_D = np.array([-150.0, -70.0, *CHUTES, 560.0, 900.0])
axe_lu = np.array([lire(plein, *monde(0.0, -d)) for d in AXE_D])
axe_voulu = np.array([axe_lu[0], 607.0, 617.0, 627.0, 637.0, max(axe_lu[-2], 644.0), axe_lu[-1]])
GUIDE = plein + np.interp(-V, AXE_D, axe_voulu - axe_lu) * np.exp(-(U / 95.0) ** 2) * lisse(-150, -110, -V) * (1 - lisse(600, 800, -V))

ROUTE = max((r for r in N["routes"] if "braise" in r["id"]), key=lambda r: len(r["points"]))
ligne_route = LineString([(p[0], p[1]) for p in ROUTE["points"] if X0 < p[0] < X0 + W * PAS and Z0 < p[1] < Z0 + D * PAS])
RIVIERE = unary_union([box(x - 3, z - 3, x + 3, z + 3) for x, z in zip(GX[MOUILLE], GZ[MOUILLE], strict=True)
                       if abs(x - 13700) < 900 and abs(z - 8350) < 900]).buffer(1)


# ------------------------------------------------------------------------------------------------- rues
def bande(points, largeur):
    return LineString(points).buffer(largeur / 2, cap_style="round")


def axe_uv(pts):
    return [tuple(monde(float(u), float(v))) for u, v in pts]


VILLE = Polygon(axe_uv([(-60, 190), (-200, 170), (-330, 90), (-430, -60), (-470, -230), (-450, -420), (-330, -580), (-120, -640), (90, -620),
                        (240, -540), (330, -400), (330, -250), (260, -140), (190, -60), (150, 40), (120, 130), (40, 185)]))


def niveaux():
    """Rues de terrasse : milieu de chaque palier, une ligne de niveau par marche, coupée à la ville."""
    fig = plt.figure()
    cs = plt.contour(GX[0], GZ[:, 0], ndi.gaussian_filter(GUIDE, 6), levels=[BAS + MARCHE * k for k in range(-3, 6)])
    lignes = []
    for k, segs in zip(range(-3, 6), cs.allsegs, strict=True):
        for s in segs:
            if len(s) < 20:
                continue
            g = LineString(s).simplify(3).intersection(VILLE.difference(RIVIERE.buffer(RIVE + 6)))
            for q in getattr(g, "geoms", [g]):
                if q.length > 90:
                    lignes.append((k, q))
    plt.close(fig)
    return lignes


def montee(u0, d0, d1):
    """Rue qui coupe les terrasses : suit la pente à partir de (u0, d0)."""
    gz, gx = np.gradient(ndi.gaussian_filter(GUIDE, 12), PAS)
    p, pts = monde(u0, -d0), []
    for _ in range(int((d1 - d0) / 8)):
        pts.append(tuple(p))
        g = np.array([lire(gx, *p), lire(gz, *p)])
        g /= max(np.linalg.norm(g), 1e-6)
        p = p + (0.75 * g - 0.25 * F) / np.linalg.norm(0.75 * g - 0.25 * F) * 8
    return pts


RUES = [("quai", axe_uv([(s * QUAI, -26), (s * QUAI, -430)]), L_QUAI) for s in (-1, 1)]
RUES += [("montee", montee(-205, -150, 520), 12.0), ("montee", montee(-370, -60, 420), 11.0), ("montee", montee(150, 60, 520), 11.0)]
TERRASSES = niveaux()
RUES += [("terrasse", list(q.coords), 13.0) for _, q in TERRASSES]
PLACE = Polygon(axe_uv([(-36, -26), (-34, 48), (-14, 60), (30, 62), (62, 40), (70, 6), (58, -26)])).buffer(6)
MONTANTES = unary_union([bande(p, larg) for g, p, larg in RUES if g != "terrasse"] + [ligne_route.buffer(8)])
VOIRIE = unary_union([bande(p, larg) for _, p, larg in RUES] + [PLACE, ligne_route.buffer(9)])


# ------------------------------------------------------------------------------------------------- terrasses
gz, gx = np.gradient(GUIDE, PAS)
pente = np.maximum(np.hypot(gx, gz), 0.02)
q = (GUIDE - BAS) / MARCHE
k = np.floor(q)                                      # ressaut entre les paliers k et k + 1, au milieu
ecart_marche = (q - k - 0.5) * MARCHE / pente        # studs jusqu'au milieu du ressaut
D_MONTE = ndi.distance_transform_edt(~contains_xy(MONTANTES, GX, GZ)) * PAS
DEMI = 6.0 + 15.0 * (1 - lisse(0, 14, D_MONTE))       # ressaut raide, adouci là où une rue le monte
TERRASSE = BAS + MARCHE * (k + lisse(-1, 1, ecart_marche / DEMI))
D_VILLE = np.where(contains_xy(VILLE, GX, GZ), 0, ndi.distance_transform_edt(~contains_xy(VILLE, GX, GZ)) * PAS)
FORCE = (1 - lisse(0, 110, D_VILLE)) * lisse(14, RIVE + 14, D_EAU)
D_ROUTE = ndi.distance_transform_edt(~contains_xy(ligne_route.buffer(6), GX, GZ)) * PAS
pres_place = 1 - lisse(20, 70, ndi.distance_transform_edt(~contains_xy(PLACE, GX, GZ)) * PAS)
FORCE *= 1 - (1 - lisse(4, 26, D_ROUTE)) * (1 - pres_place)   # la route garde son sol figé jusqu'à la place
H = NAT + (TERRASSE - NAT) * FORCE


# ------------------------------------------------------------------------------------------------- poses
POSES, PRIS, FICHES = [], [], {}


def fiche(nom):
    if nom not in FICHES:
        m = next(x for x in bl.manifeste(bl.DOMAINE)["modeles"] if x["nom"] == nom)
        e = m["emprise"]
        FICHES[nom] = {"x0": e["min"][0], "x1": e["max"][0], "z0": -e["max"][1], "z1": -e["min"][1], "haut": e["max"][2],
                       "tri": m["triangles"]["total"], "interieur": m.get("interieur")}
    return FICHES[nom]


def emprise(nom, x, z, lacet, marge=0.0, echelle=1.0):
    f = fiche(nom)
    b = box(f["x0"] * echelle - marge, f["z0"] * echelle - marge, f["x1"] * echelle + marge, f["z1"] * echelle + marge)
    return translate(rotate(b, -lacet, origin=(0, 0)), x, z)


def poser(nom, x, z, y, lacet, rang, bloque=True, **plus):
    e = emprise(nom, x, z, lacet, echelle=plus.get("echelle", 1.0))
    POSES.append({"nom": nom, "x": round(float(x), 2), "z": round(float(z), 2), "y": round(float(y), 2), "lacet": round(float(lacet) % 360, 2),
                  "rang": rang, **plus})
    if fiche(nom)["interieur"]:
        POSES[-1]["interieurs"] = [fiche(nom)["interieur"]]
    if bloque:
        PRIS.append(e)
    return e


def uv(nom, u, v, y, tourne, rang, **plus):
    """`tourne` : 0 = façade vers le bas de la pente, 90 = vers la rivière."""
    p = monde(float(u), float(v))
    return poser(nom, p[0], p[1], y, LACET + tourne, rang, **plus)


DALLES = []                                          # (emprise, niveau, raccord) : sols mis à plat
NIVEAU = [BAS + MARCHE * i for i in range(4)]


def canaux():
    fin = 0.02                                       # deux modules qui se recouvrent ne scintillent pas
    uv("canal_croix", 0, -PARTAGE, BAS, 0, "Canaux")
    for i, d in enumerate(CHUTES):
        uv("canal_chute", 0, -d, NIVEAU[i], 0, "Canaux")
    uv("canal_tete", 0, -SOURCE, NIVEAU[3], 0, "Canaux")
    for i, (a, b, maison) in enumerate(((78.0, 198.0, 138.0), (222.0, 366.0, 294.0)), 1):
        uv("brasillon_maison_canal", 0, -maison, NIVEAU[i], 0, "Maisons")
        for bas, haut in ((a, maison - 20), (maison + 20, b)):
            nb = math.ceil((haut - bas) / 24)
            for j in range(nb):
                d = bas + 12 + (haut - bas - 24) * j / max(nb - 1, 1)
                uv("canal_droit", 0, -d, NIVEAU[i] + fin * (j % 2), 0, "Canaux")
    # Branche de la rivière : le dernier module plonge dans l'eau.
    for j in range(6):
        uv("canal_droit", 24 + 24 * j, -PARTAGE, BAS, 90, "Canaux")
    uv("canal_droit", 24 + 24 * 6 - 0.6, -PARTAGE, BAS - 2.6, 90, "Canaux", tangage=13.0)
    # Branche des bains : deux virages, puis l'arrière du bâtiment.
    for j in range(4):
        uv("canal_droit", -24 - 24 * j, -PARTAGE, BAS, 90, "Canaux")
    # canal_virage relie son bord +Z à son bord +X (repère Roblox du modèle).
    uv("canal_virage", -120, -PARTAGE, BAS, 0, "Canaux")
    uv("canal_virage", -120, -PARTAGE + 24, BAS, 90, "Canaux")
    uv("brasillon_bains", -71, 6, BAS, 90, "Lieux")
    # La lave de la forge vient d'une mare au pied de la muraille.
    for j in range(2):
        uv("canal_droit", 0, -(FORGE + 52 + 12 + 24 * j), NIVEAU[3], 0, "Canaux")


def lieux():
    uv("brasillon_forge_kolven", 0, -FORGE, NIVEAU[3], 0, "Lieux")
    uv("brasillon_halle_enclumes", -62, 98, BAS, 172, "Lieux")
    for u, v, t, nom, niv in ((24, -PARTAGE, 90, "pont_basalte", 0), (-24, -PARTAGE, 90, "pont_basalte", 0), (96, -PARTAGE, 90, "pont_grille", 0),
                              (0, -178, 0, "pont_basalte", 1), (0, -92, 0, "pont_grille", 1), (0, -240, 0, "pont_basalte", 2), (0, -342, 0, "pont_grille", 2)):
        uv(nom, u, v, NIVEAU[niv], t, "Ponts")
    # Chariots de minerai devant la forge et sous la halle.
    for u, v, t, nom in ((38, -432, 24, "wagonnet_plein"), (47, -427, 200, "wagonnet_vide"), (-40, -430, -30, "wagonnet_plein"), (4, 66, 60, "wagonnet_vide")):
        uv(nom, u, v, NIVEAU[3] if v < 0 else BAS, t, "Decor")


# Muraille de Cendre : un arc de sept modules derrière la forge, coudes couverts par les congères de cendre.
def muraille():
    centre, rayon, pas = (0.0, 560.0), 1255.0, math.degrees(158 / 1255.0)
    for j in range(-4, 5):
        a = math.radians(j * pas)
        u, v = centre[0] + rayon * math.sin(a), centre[1] - rayon * math.cos(a)
        p = monde(u, v)
        e = emprise("muraille_cendre_a", *p, LACET - math.degrees(a))
        dedans = contains_xy(e, GX, GZ)
        y = np.percentile(NAT[dedans], 8) - 2
        poser("muraille_cendre_" + "acbabcabc"[j + 4], p[0], p[1], y, LACET - math.degrees(a), "Muraille", echelle=1.0)


LAVES = []                                           # (polygone, niveau de la lave) : mares de terrain


def mares():
    c = Point(monde(4.0, -(FORGE + 52 + 48 + 30.0)))
    pts = [c.x + (34 + 7 * math.sin(3 * a + 1) + 4 * math.sin(5 * a)) * math.cos(a) * 1.0 for a in np.linspace(0, 2 * math.pi, 48)]
    pzs = [c.y + (34 + 7 * math.sin(3 * a + 1) + 4 * math.sin(5 * a)) * math.sin(a) * 1.0 for a in np.linspace(0, 2 * math.pi, 48)]
    LAVES.append((Polygon(list(zip(pts, pzs, strict=True))), NIVEAU[3] + 1.4))


# ------------------------------------------------------------------------------------------------- maisons
MODELES = {"brasillon_maison_haute": 99, "brasillon_maison_jumelle": 99, "brasillon_maison_orgue": 99,
           "brasillon_maison_forgeron": 12, "brasillon_maison_tablee": 12}   # les deux dernières se visitent : intérieur compris
MEME = 66.0                                          # studs au moins entre deux maisons du même modèle
PIERRES = [(66, 59, 62), (82, 72, 72), (74, 70, 80), (92, 78, 70), (60, 58, 66)]
TOITS = [(70, 62, 76), (84, 66, 66), (60, 64, 78), (92, 76, 68), (72, 74, 72)]
CUIVRES = [(176, 92, 50), (150, 80, 48), (104, 138, 118), (190, 112, 62), (128, 74, 52)]   # neuf, bruni, vert-de-gris
BOIS = [(92, 58, 40), (112, 74, 48), (74, 52, 44), (124, 92, 64)]
CUIRS = [(158, 40, 32), (190, 118, 44), (72, 82, 104), (134, 62, 40), (96, 104, 74)]
RESERVES = [("ecurie du passeur", 96, 34, 44, 36), ("poste de garde", 112, 74, 28, 28), ("hospice", -190, 40, 46, 36)]
VUE = LineString(axe_uv([(44, 58), (0, -60)])).buffer(16)     # rien entre l'arrivée et la montée


def maisons():
    libre = unary_union([VOIRIE.buffer(1.5), RIVIERE.buffer(RIVE - 8), VUE, *[p[0].buffer(12) for p in LAVES], Point(monde(0.0, -430.0)).buffer(34)])
    for nom, u, v, a, b in RESERVES:
        p = monde(u, v)
        PRIS.append(translate(rotate(box(-a / 2, -b / 2, a / 2, b / 2), -LACET, origin=(0, 0)), *p))
    pris, places, compte, teintes = [g.buffer(2.5) for g in PRIS], [], {}, []
    rangees = []
    for genre, pts, larg in RUES:
        ligne = LineString(pts)
        for cote in (1, -1):
            rangees.append((0 if genre == "quai" else 1 if genre == "terrasse" else 2, ligne, larg, cote))
    rangees.sort(key=lambda r: (r[0], r[1].centroid.distance(Point(O))))
    for _, ligne, larg, cote in rangees:
        s = float(alea.uniform(6, 20))
        while s < ligne.length - 6:
            meilleur = None
            a, b = ligne.interpolate(max(s - 9, 0)), ligne.interpolate(min(s + 9, ligne.length))
            t = np.array([b.x - a.x, b.y - a.y]) / max(math.hypot(b.x - a.x, b.y - a.y), 1e-6)
            n = np.array([-t[1], t[0]]) * cote          # de la rue vers la maison
            c = ligne.interpolate(s)
            for nom, maxi in MODELES.items():
                if compte.get(nom, 0) >= maxi:
                    continue
                f, e = fiche(nom), float(alea.uniform(0.95, 1.06)) if not fiche(nom)["interieur"] else 1.0
                lac = math.degrees(math.atan2(-n[0], -n[1])) + float(alea.uniform(-7, 7))
                recul = larg / 2 + 2.5 + f["z1"] * e + float(alea.choice([0, 0, 1.5, 3, 5]))
                x, z = c.x + n[0] * recul, c.y + n[1] * recul
                corps = emprise(nom, x, z, lac, echelle=e)
                if not VILLE.buffer(30).contains(corps) or corps.intersects(libre) or any(corps.intersects(g) for g in pris):
                    continue
                dans = contains_xy(corps, GX, GZ)
                if dans.sum() < 20:
                    continue
                y = float(np.median(H[dans]))
                if np.percentile(np.abs(H[dans] - y), 96) > 6.0:
                    continue
                pres = min((math.hypot(x - q[1], z - q[2]) for q in places if q[0] == nom), default=300.0)
                if pres < MEME:
                    continue
                note = min(pres, 220) * (0.55 + 0.9 * alea.random()) * (1.25 if f["interieur"] and compte.get(nom, 0) < 5 else 1)
                if meilleur is None or note > meilleur[0]:
                    meilleur = (note, nom, x, z, y, lac, e, corps)
            if meilleur is None:
                s += 4
                continue
            _, nom, x, z, y, lac, e, corps = meilleur
            couleurs = {}
            for role, table in (("Stone", PIERRES), ("Roof", TOITS), ("Trim", CUIVRES), ("Wood", BOIS), ("Accent", CUIRS)):
                bons = [q for q in table if (role, q) not in teintes[-10:]] or table
                couleurs[role] = list(bons[alea.integers(len(bons))])
                teintes.append((role, tuple(couleurs[role])))
            poser(nom, x, z, y, lac, "Maisons", couleurs=couleurs, **({"echelle": round(e, 3)} if e != 1 else {}))
            pris.append(corps.buffer(2.5))
            places.append((nom, x, z))
            compte[nom] = compte.get(nom, 0) + 1
            s += (fiche(nom)["x1"] - fiche(nom)["x0"]) * e / 2 + float(alea.uniform(12, 20))
    print("maisons :", sum(compte.values()), dict(sorted(compte.items())))


# ------------------------------------------------------------------------------------------------- sol fini
def sol_fini():
    """Pose les bâtiments à plat, creuse les mares de lave, choisit la matière de chaque case."""
    global H
    haut = H.copy()
    poids, somme, fort = np.zeros_like(H), np.zeros_like(H), np.zeros_like(H)
    for p in POSES:
        if p["rang"] in ("Muraille", "Ponts", "Decor") or p.get("tangage"):
            continue
        marge, raccord = (3.0, 12.0) if p["rang"] != "Canaux" else (1.0, 6.0)
        if p["nom"] == "canal_chute":
            continue
        e = emprise(p["nom"], p["x"], p["z"], p["lacet"], echelle=p.get("echelle", 1.0))
        x0, z0, x1, z1 = e.buffer(marge + raccord + 4).bounds
        j0, j1, i0, i1 = int((x0 - X0) / PAS), int((x1 - X0) / PAS) + 1, int((z0 - Z0) / PAS), int((z1 - Z0) / PAS) + 1
        s = np.s_[i0:i1, j0:j1]
        a = math.radians(p["lacet"])
        c, w = math.cos(a), math.sin(a)
        dx, dz = GX[s] - p["x"], GZ[s] - p["z"]
        lx, lz = dx * c - dz * w, dx * w + dz * c
        f, ech = fiche(p["nom"]), p.get("echelle", 1.0)
        d = np.hypot(np.maximum(np.maximum(f["x0"] * ech - lx, lx - f["x1"] * ech), 0), np.maximum(np.maximum(f["z0"] * ech - lz, lz - f["z1"] * ech), 0))
        t = 1 - lisse(marge, marge + raccord, d)
        pp = np.where(t >= 1, 1000.0, t)
        somme[s] += pp * p["y"]
        poids[s] += pp
        fort[s] = np.maximum(fort[s], t)
    place = contains_xy(PLACE, GX, GZ)
    t = 1 - lisse(0, 14, ndi.distance_transform_edt(~place) * PAS)
    somme += t * 20 * BAS
    poids += t * 20
    fort = np.maximum(fort, t)
    haut = np.where(poids > 0, haut + (somme / np.maximum(poids, 1e-9) - haut) * fort, haut)
    haut = np.where(D_EAU < 10, NAT, haut)
    sol = SOL.copy()
    flou = ndi.gaussian_filter(np.random.default_rng(3).standard_normal(H.shape), 3.2)
    flou /= flou.std()
    ville = D_VILLE < 60 + 25 * flou
    gz2, gx2 = np.gradient(haut, PAS)
    raide = np.hypot(gx2, gz2)
    sol = np.where(ville & ~MOUILLE, np.where(flou > 0.55, "Slate", "Ground"), sol)
    sol = np.where(ville & (raide > 0.42) & ~MOUILLE, "Basalt", sol)
    voirie = contains_xy(VOIRIE, GX, GZ)
    sol = np.where(voirie & ~MOUILLE & (raide < 0.75) & (FORCE > 0.2), np.where(flou > 1.35, "Ground", "Cobblestone"), sol)
    for poly, niveau in LAVES:
        d = ndi.distance_transform_edt(~contains_xy(poly, GX, GZ)) * PAS
        bord = contains_xy(poly.buffer(-3), GX, GZ)
        haut = np.where(d < 14, haut + (niveau + 2.2 - haut) * (1 - lisse(5, 14, d)), haut)
        haut = np.where(bord, niveau, haut)
        sol = np.where(d < 9, "Basalt", sol)
        sol = np.where(bord, "CrackedLava", sol)
    H = haut
    return sol, raide


def planches(sol):
    VUES.mkdir(parents=True, exist_ok=True)
    teinte = {"Ground": (112, 98, 90), "Slate": (92, 88, 92), "Basalt": (52, 48, 52), "Cobblestone": (136, 122, 112), "CrackedLava": (255, 110, 30),
              "Limestone": (168, 158, 146), "Sandstone": (170, 140, 112)}
    img = np.array([teinte.get(n, (120, 116, 100)) for n in sol.ravel()], float).reshape(D, W, 3) / 255
    ombre = matplotlib.colors.LightSource(315, 42).hillshade(H, dx=PAS, dy=PAS, vert_exag=2.2)
    img = np.clip(img * (0.45 + 0.8 * ombre[..., None]), 0, 1)
    img[MOUILLE] = (0.25, 0.42, 0.5)
    fig, ax = plt.subplots(figsize=(15, 14))
    ax.imshow(img, extent=(X0, X0 + W * PAS, Z0 + D * PAS, Z0))
    c = {"Maisons": "#8a3b2a", "Lieux": "#d9822b", "Canaux": "#ff6a2b", "Ponts": "#e8d9b0", "Muraille": "#26232a", "Decor": "#ffffff"}
    for p in POSES:
        e = emprise(p["nom"], p["x"], p["z"], p["lacet"], echelle=p.get("echelle", 1.0))
        ax.fill(*e.exterior.xy, fc=c[p["rang"]], ec="k", lw=0.5, alpha=0.9)
        if p["rang"] == "Maisons":
            a = math.radians(p["lacet"])
            ax.plot([p["x"], p["x"] + 22 * math.sin(a)], [p["z"], p["z"] + 22 * math.cos(a)], color="#ffe0a0", lw=1)
            ax.text(p["x"], p["z"], p["nom"].split("_")[-1][:2], fontsize=6, color="w", ha="center", va="center")
    for nom, u, v, a, b in RESERVES:
        g = translate(rotate(box(-a / 2, -b / 2, a / 2, b / 2), -LACET, origin=(0, 0)), *monde(u, v))
        ax.plot(*g.exterior.xy, "w--", lw=1)
        ax.text(g.centroid.x, g.centroid.y, nom, color="w", fontsize=7, ha="center")
    ax.plot(*ARRIVEE, "w*", ms=14)
    ax.set_xlim(12880, 13960)
    ax.set_ylim(8980, 7760)
    fig.tight_layout()
    fig.savefig(VUES / "plan_brasillon.jpg", dpi=95)
    plt.close(fig)
    # Profil le long de l'axe.
    fig, ax = plt.subplots(figsize=(17, 5))
    d = np.arange(-130, 760, 2.0)
    pts = monde(np.full(len(d), 14.0), -d)
    lit = RegularGridInterpolator((GZ[:, 0], GX[0]), H)
    natu = RegularGridInterpolator((GZ[:, 0], GX[0]), NAT)
    ax.fill_between(d, 560, lit(pts[:, ::-1]), color="#4a4246")
    ax.plot(d, natu(pts[:, ::-1]), color="#e0b060", lw=1, ls="--")
    for p in POSES:
        w = np.array([p["x"], p["z"]]) - O
        u, v = float(w @ R), float(w @ F)
        if abs(u) < 110:
            f = fiche(p["nom"])
            demi = 12 if p["rang"] in ("Canaux", "Ponts") else 24 if p["rang"] == "Maisons" else 48
            ax.fill_between([-v - demi, -v + demi], p["y"], p["y"] + f["haut"], color=c[p["rang"]], alpha=0.45, ec="k", lw=0.5)
    ax.set_aspect("equal")
    ax.set_ylim(590, 800)
    ax.invert_xaxis()
    ax.set_xlabel("studs en amont de la place (axe du canal)")
    fig.tight_layout()
    fig.savefig(VUES / "profil_brasillon.jpg", dpi=95)
    plt.close(fig)


ARRIVEE = monde(46.0, 50.0)


def controles():
    boites = [(p, emprise(p["nom"], p["x"], p["z"], p["lacet"], echelle=p.get("echelle", 1.0))) for p in POSES]
    fautes = []
    gros = [b for b in boites if b[0]["rang"] in ("Maisons", "Lieux", "Muraille")]
    for i, (p, e) in enumerate(gros):
        for q2, g in gros[i + 1:]:
            if {p["rang"], q2["rang"]} != {"Muraille"} and e.intersection(g).area > 2:
                fautes.append((p["nom"], q2["nom"], round(e.intersection(g).area)))
        if p["rang"] != "Muraille":
            dedans = contains_xy(e, GX, GZ)
            ec = np.abs(H[dedans] - p["y"]).max()
            if ec > 1.5:
                fautes.append((p["nom"], round(p["x"]), round(p["z"]), "sol à", round(float(ec), 1)))
    tri = sum(fiche(p["nom"])["tri"] for p in POSES)
    print(len(POSES), "poses,", tri // 1000, "k triangles ;", len(fautes), "fautes", fautes[:12])
    print("arrivée", ARRIVEE.round(1), "sol", round(float(lire(H, *ARRIVEE)), 1))


def main():
    canaux()
    lieux()
    muraille()
    mares()
    maisons()
    sol, _ = sol_fini()
    controles()
    np.savez_compressed(ENVOI / "brasillon.npz", H=H, sol=sol, niveau=EAU, x0=X0, z0=Z0)
    imp.ecrire(ENVOI / "brasillon_plan.json", json.dumps({"poses": POSES, "arrivee": ARRIVEE.tolist()}, ensure_ascii=False))
    planches(sol)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
