"""Cantelame prête à poser : reprend le plan d'Atelier, assied chaque bâtiment sur le terrain figé (RIEN n'est creusé ni
remblayé), ajoute escaliers, socles, rues pavées, traits du cadran, voiles, rempart, mobilier, lampes, arbres et repères,
contrôle tout, dessine la vue de dessus et écrit la pose.

    python3 tools/carte/cantelame_ville.py      environ 10 à 20 min ; demande lune, numpy, scipy, matplotlib, shapely

Sorties : docs/plans_villes/cantelame/{pose.json, poser.luau}, art/preview/carte/cantelame_plan.png.
Rien n'est vérifié dans Studio : le sol et les collisions sont calculés.
"""
import json
import math
import pathlib
import re
import sys
from collections import deque

import numpy as np
from matplotlib.path import Path as Trace
from scipy import ndimage as ndi
from shapely.geometry import Polygon

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brechemoulin_ville as bm  # Rect, monde, rect_local, portes_de
import couverture as cv
import croquevase_ville as cq  # terrain, fiches, marche en 3D, escaliers de porte
import importer_modeles as imp

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/cantelame"
IMAGE = R / "art/preview/carte/cantelame_plan.png"
X0, X1, Z0, Z1 = -2420, -560, 19600, 21100
cq.X0, cq.X1, cq.Z0, cq.Z1 = X0, X1, Z0, Z1
cq.PLANCHER_MIN = -1e4  # pas d'eau prévue en ville : l'oued est évité par son masque
DOMAINES = {"palmier_droit": "steppe_desert", "palmier_penche": "steppe_desert", "palmier_bouquet": "steppe_desert",
            "palmier_mort": "steppe_desert", "cactus_candelabre": "aride", "cactus_raquettes": "aride",
            "rempart_droit": "mobilier", "rempart_tour": "mobilier", "fontaine_vasques": "mobilier_ville",
            "puits_couvert": "mobilier_ville", "lampadaire_pierre_fer": "mobilier_ville",
            "etal_etoffes": "mobilier_ville", "etal_poteries": "mobilier_ville", "etal_fruits": "mobilier_ville",
            "banc_pierre": "mobilier_ville", "panneau_affichage": "mobilier_ville", "abreuvoir": "mobilier_ville"}
cq.domaine_de = lambda nom: DOMAINES.get(nom, "cantelame")
ij, cases_rect, fiche, bloc = cq.ij, cq.cases_rect, cq.fiche, cq.bloc
CENTRE = (-1500.0, 20300.0)
BATIMENTS_MIN = 250  # plan.json, fourchette_maisons
PLAFOND = 500_000
PORTES_DE_VILLE = ("porte_du_pont", "porte_des_dunes")  # elles enjambent une rue
TRONC = {"cactus_candelabre": 2.0, "cactus_raquettes": 2.5}  # sinon 1,4
# data/MobilierServicesData : encombrements des meubles de service (posés par le jeu, pas par ce script).
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-5.6, 5.6, -1.6, 3.4)}
# Si un lot n'entre nulle part : un modèle plus petit du même jeu, plutôt qu'un trou dans la rue.
REMPLACANTS = ("cantelame_maison_porteur", "cantelame_echoppe")


# ---------------------------------------------------------------------------------------- données du jeu
def lire_services():
    t = (R / "src/shared/data/ServicesVilleData.lua").read_text(encoding="utf-8")
    bloc_ = re.search(r"\bcantelame = \{(.*?)source", t, re.S).group(1)
    return {n: tuple(map(float, v.split(",")))[::2] for n, v in re.findall(r"(\w+) = \{ ([^}]*) \}", bloc_)}


def lire_chapitre():
    """Positions du chapitre 5 autour de Cantelame : {identifiant: (x, z)}."""
    t = (R / "src/server/histoire/Chapitre5.lua").read_text(encoding="utf-8")
    pts = {n: (float(x), float(z)) for n, x, z in re.findall(r"(\w+) = at\(\s*(-?[\d.]+),\s*(-?[\d.]+)", t)}
    for n, x, z in re.findall(r'person\(\s*"(\w+)",\s*"\w+",\s*"[^"]*",\s*"[^"]*",\s*(-?\d+),\s*(-?\d+)', t):
        pts[n] = (float(x), float(z))
    return {n: p for n, p in pts.items() if X0 < p[0] < X1 and Z0 < p[1] < Z1}


# ---------------------------------------------------------------------------------------- modèles
def completer_fiche(nom):
    """Fiche de Croquevase, plus les parties du même bâtiment (galeries, étals, sommet) que la Fabrique assemble."""
    deja = nom in cq.FICHES
    f = fiche(nom)
    if not deja:
        d = cq.domaine_de(nom)
        tous = imp.manifeste(d)["modeles"]
        f["maillages"] = [(d, next(x for x in tous if x["nom"] == nom))]
        for x in tous:
            if x.get("groupe") == nom and x.get("type") != "vantail":
                f["maillages"].append((d, x))
                if x["nom"] != nom + "_interieur":
                    f["boites"] = f["boites"] + imp.boites(d, x)
                    t = sum(p["triangles"] for p in imp.pieces_glb(imp.CARTE / d / x["fichier"])[0].values())
                    f["dedans"] += t
        v = np.concatenate([t.reshape(-1, 3) for d_, x in f["maillages"]
                            for t in cv.triangles(imp.CARTE / d_ / x["fichier"]).values()])
        f["emprise"] = (float(v[:, 0].min()), float(v[:, 0].max()), float(v[:, 2].min()), float(v[:, 2].max()))
        f["haut"] = float(v[:, 1].max())
        m = f["maillages"][0][1]
        if not f["portes"]:  # halle, enclos, portes de ville, citerne : on entre par les ouvertures du manifeste
            f["portes"] = [(q["position"][0], -q["position"][1], math.sin(math.radians(q.get("rot_z", 0))),
                            math.cos(math.radians(q.get("rot_z", 0))), q["position"][2])
                           for q in m.get("ouvertures") or [] if q["nom"] != "salle_du_coffre"]
        if not f["portes"] and "devant" in (m.get("points") or {}):  # citerne : escalier de façade
            f["portes"] = [(m["points"]["devant"][0], -m["points"]["devant"][1], 0.0, 1.0, 0.0)]
        f["pieces"] = sum(len(imp.pieces_glb(imp.CARTE / d_ / x["fichier"])[0]) for d_, x in f["maillages"])
    return f


class Pose(cq.Pose):
    def __init__(self, lot, x, z, nom=None, lacet=None):
        nom = nom or lot["nom"]
        completer_fiche(nom)
        super().__init__(dict(lot, nom=nom, lacet=lot["lacet"] if lacet is None else lacet), x, z)
        self.cle = f"cnt_{lot['n']}"


# ---------------------------------------------------------------------------------------- grilles
def grille_rues(plan, forme):
    """Cœur des rues réservé à la marche : largeur moins 1 (rues des heures) ou moins 2 (ruelles)."""
    g = np.zeros(forme, bool)
    for r in plan["rues"].values():
        demi = r["largeur"] / 2 - (0.5 if r["genre"] == "secondaire" else 1.0)
        for a, b in zip(r["axe"], r["axe"][1:]):
            a, b = np.array(a, float), np.array(b, float)
            u = b - a
            L = np.linalg.norm(u)
            if L > 0.1:
                g[cases_rect(bm.Rect(*((a + b) / 2), *(u / L), L / 2, demi))] = True
    return g


def dans(poly, pts):
    return Trace(np.array(poly, float)).contains_points(np.array(pts, float))


# ---------------------------------------------------------------------------------------- rempart
def rempart(plan, sol, eau, rues, occupe):
    """Courtines de 25 et trois tours (modèles « mobilier ») le long du tracé du plan. Renvoie (poses, trous en studs)."""
    dalle = next(z for z in plan["zones"] if z["genre"] == "dalle")
    ligne = np.array(Polygon(dalle["forme"]).buffer(5, join_style=2).exterior.coords)
    pts = cq.densifier(ligne, 1.0)
    bandes = [z["forme"] for z in plan["zones"] if z["genre"] == "rempart"]
    present = np.zeros(len(pts), bool)
    for b in bandes:
        present |= dans(b, pts)
    completer_fiche("rempart_droit"), completer_fiche("rempart_tour")

    def essai(nom, x, z, lacet, n, tour=False):
        f = cq.FICHES[nom]
        a, b, c, d = f["emprise"]
        r = bm.rect_local(x, z, lacet, a + 0.3, b - 0.3, c, d)
        j, i = cases_rect(r)
        if occupe[j, i].any() or rues[j, i].any() or eau[j, i].any():
            return None
        y = round(float(sol[j, i].min()) - 0.3, 1)
        if float(sol[j, i].max()) - y > (26 if tour else 9):  # le mur disparaîtrait sous la pente
            return None
        return {"nom": nom, "x": x, "z": z, "lacet": lacet % 360, "y": y, "rect": r, "cle": f"cnt_mur_{n}"}

    poses, pris = [], np.zeros(len(pts), bool)
    # Trois tours : aux coins les plus marqués, loin les unes des autres.
    virage = []
    for k in range(20, len(pts) - 20):
        if present[k - 12:k + 13].all():
            u, v = pts[k] - pts[k - 20], pts[k + 20] - pts[k]
            virage.append((-abs(math.atan2(u[0] * v[1] - u[1] * v[0], u @ v)), k))
    for _, k in sorted(virage):
        if len(poses) == 3:
            break
        if any(math.dist(pts[k], (p["x"], p["z"])) < 300 for p in poses):
            continue
        u = pts[k + 12] - pts[k - 12]
        p = essai("rempart_tour", float(pts[k][0]), float(pts[k][1]), math.degrees(math.atan2(-u[1], u[0])),
                  len(poses), True)
        if p:
            poses.append(p)
            occupe[cases_rect(p["rect"])] = True
            pris[max(k - 9, 0):k + 10] = True
    k, manque = 0, 0
    while k < len(pts) - 1:
        if not present[k] or pris[k]:
            k += 1
            continue
        j = k
        while j + 1 < len(pts) and present[j + 1] and np.linalg.norm(pts[j + 1] - pts[k]) <= 25:
            j += 1
        a, b = pts[k], pts[j]
        L = float(np.linalg.norm(b - a))
        if L < 9:
            manque, k = manque + int(L) + 1, j + 1
            continue
        u = (b - a) / L
        c = a + u * 12.5  # la courtine fait 25 : les bouts courts se recouvrent entre eux
        if L < 24.5:
            c = (a + b) / 2
        p = essai("rempart_droit", float(c[0]), float(c[1]), math.degrees(math.atan2(-u[1], u[0])), len(poses))
        if p:
            poses.append(p)
            k = j
        else:
            manque, k = manque + 6, k + 6
    return poses, manque


def boites_mur(m):
    f = cq.FICHES[m["nom"]]
    a, b, c, d = f["emprise"]
    x, z = bm.monde(m["x"], m["z"], m["lacet"], (a + b) / 2, (c + d) / 2)
    return bloc(x, m["y"] + 9, z, b - a - 0.4, 18, d - c - 0.4, m["lacet"])


# ---------------------------------------------------------------------------------------- bâtiments
def placer(plan, sol, eau, rues, reserve, points):
    occupe = reserve.copy()
    for x, z in points.values():  # personnages et points d'histoire : les maisons s'en écartent
        occupe_points = cases_rect(bm.Rect(x, z, 1, 0, 2, 2))
        occupe[occupe_points] = True
    poses, retirees, deplacees, remplaces = [], [], [], []
    lots = sorted(plan["lots"], key=lambda q: (not q.get("service"), not q.get("unique"), q["n"]))
    offsets = sorted(((dx, dz) for dx in range(-40, 41, 2) for dz in range(-40, 41, 2) if dx * dx + dz * dz <= 1600),
                     key=lambda o: (o[0] ** 2 + o[1] ** 2, o))

    def essayer(lot, nom, rayon):
        motifs = {}
        unique = lot.get("service") or lot.get("unique")
        for dx, dz in offsets:
            if dx * dx + dz * dz > rayon * rayon:
                break
            p = Pose(lot, lot["x"] + dx, lot["z"] + dz, nom)
            j, i = cases_rect(p.emprise)
            masque = reserve if unique else occupe
            motif = None
            if masque[j, i].any() or any(math.dist((o.x, o.z), (p.x, p.z)) < 110 and p.emprise.touche(o.emprise, 0.2)
                                         for o in poses):
                motif = "chevauche"
            else:
                j, i = cases_rect(p.plancher)
                if lot["nom"] not in PORTES_DE_VILLE and rues[j, i].any():
                    motif = "sur une rue"
                elif eau[j, i].any():
                    motif = "dans l'eau"
            if not motif:
                p.y = round(float(np.percentile(sol[j, i], 100)) + 0.2, 1)
                voisines = [o for o in poses if math.dist((o.x, o.z), (p.x, p.z)) < 80]
                for facade in ([(0.0, 1.0)] if p.f["portes"] else cq.FACADES):
                    motif = cq.acces_de(p, sol, facade)
                    if not motif and any(reserve[cases_rect(r)].any() or any(
                            o.emprise.touche(r, -0.5) for o in voisines)
                            for r in p.degagements + [r for _, r in p.escaliers]):
                        motif = "porte ou escalier contre un voisin"
                    if not motif and cq.porte_bouchee(p):
                        motif = "porte bouchée"
                    if not motif and cq.verifier_marche(p, sol, voisines):
                        motif = "porte pas atteinte à pied"
                    if not motif:
                        return p, motifs
            motifs[motif] = motifs.get(motif, 0) + 1
            if motifs.get("porte pas atteinte à pied", 0) > 25:
                break
        return None, motifs

    for k, lot in enumerate(lots):
        unique = lot.get("service") or lot.get("unique")
        trouve, motifs = essayer(lot, lot["nom"], 40 if unique else 22)
        if not trouve and not unique:
            for nom in REMPLACANTS:
                if nom != lot["nom"]:
                    trouve, _ = essayer(lot, nom, 22)
                    if trouve:
                        remplaces.append((lot["n"], lot["nom"], nom))
                        break
        if k % 25 == 0:
            print(f"  ... {k}/{len(lots)}", flush=True)
        if not trouve:
            retirees.append((lot, motifs))
            continue
        occupe[cases_rect(trouve.emprise, 0.5)] = True
        for r in trouve.degagements + [r for _, r in trouve.escaliers]:
            occupe[cases_rect(r)] = True
        if (trouve.x, trouve.z) != (lot["x"], lot["z"]):
            deplacees.append((lot["n"], math.dist((trouve.x, trouve.z), (lot["x"], lot["z"]))))
        poses.append(trouve)
    poses.sort(key=lambda p: p.n)
    return poses, retirees, deplacees, remplaces, occupe


# ---------------------------------------------------------------------------------------- arbres
SOMMETS = {}


def sommets(nom):
    if nom not in SOMMETS:
        d = cq.domaine_de(nom)
        m = next(x for x in imp.manifeste(d)["modeles"] if x["nom"] == nom)
        v = np.concatenate([t.reshape(-1, 3) for t in cv.triangles(imp.CARTE / d / m.get("fichier", nom + ".glb")).values()])
        SOMMETS[nom] = v[::3]
    return SOMMETS[nom]


def toitures(poses, murs, forme):
    """Hauteur occupée par les bâtiments, case par case (emprise entière jusqu'au faîte : prudent)."""
    h = np.full(forme, -1e4, np.float32)
    for p in poses:
        j, i = cases_rect(p.emprise)
        h[j, i] = np.maximum(h[j, i], p.y + p.f["haut"])
    for m in murs:
        j, i = cases_rect(m["rect"])
        h[j, i] = np.maximum(h[j, i], m["y"] + cq.FICHES[m["nom"]]["haut"])
    return h


def traverse_toit(nom, x, y, z, lacet, ech, h):
    v = sommets(nom) * ech @ cq.tourner(lacet).T + np.array([x, y, z])
    v = v[(v[:, 0] > X0) & (v[:, 0] < X1) & (v[:, 2] > Z0) & (v[:, 2] < Z1)]
    return bool((v[:, 1] < h[ij(v[:, 0], v[:, 2])]).any())


def planter(plan, sol, eau, occupe, rues, h):
    arbres, total, bouges = [], 0, 0
    pas = sorted(((dx, dz) for dx in range(-16, 17, 4) for dz in range(-16, 17, 4)), key=lambda o: o[0] ** 2 + o[1] ** 2)
    for nom, liste in plan["arbres"].items():
        for x, z, lacet, ech in liste:
            total += 1
            trouve = None
            for dx, dz in pas:
                for tour in (0, 90, 180, 270):
                    t = TRONC.get(nom, 1.4) * ech
                    j, i = cases_rect(bm.Rect(x + dx, z + dz, 1, 0, t + 1, t + 1))
                    if occupe[j, i].any() or rues[j, i].any() or eau[j, i].any():
                        break
                    if any(math.dist((x + dx, z + dz), (a[1], a[2])) < 6 for a in arbres):
                        break
                    y = round(float(sol[j, i].min()) - 0.3, 1)
                    la = (lacet + tour) % 360
                    if not traverse_toit(nom, x + dx, y, z + dz, la, ech, h):
                        trouve = (nom, float(x + dx), float(z + dz), la, ech, y)
                        break
                if trouve:
                    break
            if trouve:
                arbres.append(trouve)
                bouges += trouve[1:3] != (x, z)
    return arbres, total, bouges


# ---------------------------------------------------------------------------------------- mobilier et lampes
def poser_meuble(nom, x, z, lacet, sol, eau, interdit, n, rayon=8, marge=0.5):
    """Pose un meuble du dépôt au plus près de (x, z), hors de tout ce qui est pris. Le marque dans `interdit`."""
    completer_fiche(nom)
    f = cq.FICHES[nom]
    o = sorted(((dx, dz) for dx in range(-rayon, rayon + 1) for dz in range(-rayon, rayon + 1)),
               key=lambda q: q[0] ** 2 + q[1] ** 2)
    for dx, dz in o:
        r = bm.rect_local(x + dx, z + dz, lacet, *f["emprise"])
        j, i = cases_rect(r, marge)
        if interdit[j, i].any() or eau[j, i].any():
            continue
        y = round(float(np.median(sol[j, i])), 1)
        if float(sol[j, i].max() - sol[j, i].min()) > 3.5:
            continue
        interdit[cases_rect(r, marge)] = True
        return {"nom": nom, "x": x + dx, "z": z + dz, "lacet": lacet % 360, "y": y, "rect": r, "cle": f"cnt_{n}"}
    return None


def mobilier(plan, sol, eau, interdit, poses):
    meubles, sans = [], []

    def mettre(nom, x, z, lacet, cle, **k):
        m = poser_meuble(nom, x, z, lacet, sol, eau, interdit, cle, **k)
        (meubles if m else sans).append(m or (nom, x, z))
        return m

    for k, q in enumerate(q for q in plan["points"] if q["genre"] == "lumiere"):
        mettre("lampadaire_pierre_fer", q["x"], q["z"], 0, f"lampe_{k}", marge=0.2)
    for k, q in enumerate(q for q in plan["points"] if q["genre"] == "bassin"):
        if not mettre("fontaine_vasques", q["x"], q["z"], 0, f"bassin_{k}", rayon=10):
            sans.pop()
            mettre("puits_couvert", q["x"], q["z"], 0, f"bassin_{k}", rayon=10)
    # Marché du cadran : étals et bancs sur le pourtour de la place, tournés vers elle.
    bord = cq.densifier(plan["place"] + plan["place"][:1], 1.0)
    milieu = np.array(plan["place"]).mean(0)
    noms = ["etal_etoffes", "banc_pierre", "etal_poteries", "banc_pierre", "etal_fruits", "banc_pierre"] * 2
    for k, nom in enumerate(noms):
        q = bord[int((k + 0.5) * len(bord) / len(noms))]
        u = milieu - q
        u /= np.linalg.norm(u)
        x, z = q + 6 * u
        mettre(nom, float(x), float(z), math.degrees(math.atan2(u[0], u[1])), f"place_{k}", rayon=10, marge=1.5)
    for p in poses:
        if p.lot.get("service") in ("auberge", "ecurie"):
            a = p.acces[0]
            ox, _, oz = a["porte"]
            ux, uz = a["normale"]
            nom = "panneau_affichage" if p.lot["service"] == "auberge" else "abreuvoir"
            mettre(nom, ox + 8 * ux - 9 * uz, oz + 8 * uz + 9 * ux, math.degrees(math.atan2(ux, uz)),
                   p.lot["service"], rayon=24)
    return meubles, sans


# ---------------------------------------------------------------------------------------- ouvrages en pièces
def ruban(pieces, genre, axe, largeur, sol, masque, epais, dessus_, pas_max=12.0):
    """Suit le terrain le long d'un axe par tronçons droits ; saute les cases de `masque`."""
    pts = cq.densifier(axe, 1.0)
    hauts = sol[ij(pts[:, 0], pts[:, 1])].astype(float)
    libres = ~masque[ij(pts[:, 0], pts[:, 1])]
    k = 0
    while k < len(pts) - 1:
        if not (libres[k] and libres[k + 1]):
            k += 1
            continue
        j = k + 1
        while j + 1 < len(pts) and libres[j + 1] and np.linalg.norm(pts[j + 1] - pts[k]) <= pas_max:
            u = pts[j + 1] - pts[k]
            m = pts[k:j + 2] - pts[k]
            ecart = np.abs(m[:, 0] * u[1] - m[:, 1] * u[0]).max() / np.linalg.norm(u)
            t = (m @ u) / (u @ u)
            if ecart > 0.5 or np.abs(hauts[k] + t * (hauts[j + 1] - hauts[k]) - hauts[k:j + 2]).max() > 0.2:
                break
            j += 1
        d = pts[j] - pts[k]
        L = float(np.linalg.norm(d))
        dh = float(hauts[j] - hauts[k])
        c = (pts[k] + pts[j]) / 2
        pieces.append((genre, c[0], (hauts[k] + hauts[j]) / 2 + dessus_ - epais / 2, c[1], largeur, epais,
                       math.hypot(L, dh) + (0.6 if largeur > 2 else 0.1), math.degrees(math.atan2(d[0], d[1])),
                       -math.degrees(math.atan2(dh, L))))
        k = j


def sols(plan, sol, eau, occupe):
    pieces = []
    dalle = next(z for z in plan["zones"] if z["genre"] == "dalle")
    ville = Polygon(dalle["forme"]).buffer(30)
    x, z = np.meshgrid(np.arange(X0, X1 + 1.0), np.arange(Z0, Z1 + 1.0))
    dehors = ~dans(ville.exterior.coords, np.column_stack([x.ravel(), z.ravel()])).reshape(x.shape)
    masque = eau | dehors
    for k, (nom, r) in enumerate(plan["rues"].items()):
        # Épaisseurs un peu différentes : aux croisements, deux pavages ne clignotent pas.
        genre = "Rue" if r["genre"] == "secondaire" else "Ruelle"
        haut = 0.16 + (0.08 if genre == "Rue" else 0) + 0.004 * (k % 12)
        ruban(pieces, genre, r["axe"], r["largeur"], sol, masque, 0.5, haut)
    # Place du Cadran : dalles de 8, couchées sur la pente.
    xs, zs = np.array(plan["place"]).T
    for cx in np.arange(xs.min() + 4, xs.max(), 8.0):
        for cz in np.arange(zs.min() + 4, zs.max(), 8.0):
            if dans(plan["place"], [(cx, cz)])[0] and not occupe[cases_rect(bm.Rect(cx, cz, 1, 0, 4, 4))].any():
                gx = (float(sol[ij(cx + 4, cz)]) - float(sol[ij(cx - 4, cz)])) / 8
                gz = (float(sol[ij(cx, cz + 4)]) - float(sol[ij(cx, cz - 4)])) / 8
                pieces.append(("Place", cx, float(sol[ij(cx, cz)]) + 0.05, cz, 8.1, 0.5, 8.1, 0.0,
                               -math.degrees(math.atan(gz)), math.degrees(math.atan(gx))))
    traits = next(o for o in plan["ouvrages"] if o["nom"].startswith("Traits"))
    for axe in traits["traits"]:
        ruban(pieces, "Trait", axe, float(traits["largeur"]), sol, eau | occupe, 0.2, 0.44, pas_max=8.0)
    return pieces


def voiles(plan, sol, h):
    """Toiles à 16 studs en travers des ruelles, là où les deux côtés sont bâtis assez haut (2 ruelles sur 3)."""
    pieces = []
    ruelles = [(n, r) for n, r in plan["rues"].items() if r["genre"] == "ruelle"]
    for k, (_, r) in enumerate(ruelles):
        if k % 3 == 2:
            continue
        pts = cq.densifier(r["axe"], 1.0)
        dernier = -99
        for s in range(2, len(pts) - 2):
            if s - dernier < 16:
                continue
            u = pts[s + 2] - pts[s - 2]
            u /= np.linalg.norm(u)
            n = np.array([-u[1], u[0]])
            y = float(sol[ij(*pts[s])]) + 16
            murs = []
            for sens in (1, -1):
                for d in np.arange(2.0, 13.0):
                    q = [pts[s] + sens * d * n + e * u for e in (-2.5, 0, 2.5)]
                    if all(h[ij(*c)] >= y + 0.5 for c in q):
                        murs.append(sens * d)
                        break
            if len(murs) == 2:
                c = pts[s] + n * (murs[0] + murs[1]) / 2
                pieces.append((f"Voile{1 + len(pieces) % 3}", c[0], y, c[1], murs[0] - murs[1] + 0.8, 0.2, 6.0,
                               math.degrees(math.atan2(u[0], u[1])), 0.0))
                dernier = s
    return pieces


# ---------------------------------------------------------------------------------------- marche dans la ville
def atteindre(sol, poses, arbres, meubles, murs, reserves, eau, ponts):
    """Toute la ville à pied, grille de 2 studs, depuis l'arrivée du plan (porte du pont)."""
    s = sol[::2, ::2]
    libre = ~(eau & ~ponts)[::2, ::2]

    def fermer(r):
        j, i = cases_rect(r, 0.2)
        d = (j % 2 == 0) & (i % 2 == 0)
        libre[j[d] // 2, i[d] // 2] = False

    for p in poses:
        for c, t, rot, genre in p.boites_monde():
            h = float((np.abs(rot) @ (t / 2))[1])
            if genre == "bloc" and c[1] + h > p.y + 1.6 and c[1] - h < p.y + 4 and min(t[0], t[2]) < 8:
                fermer(cq.rect_boite(0, 0, 0, (c, t, rot, genre)))
    for r in reserves:
        fermer(r)
    for m in meubles:
        if m["nom"] != "lampadaire_pierre_fer":
            fermer(m["rect"])
    for m in murs:
        fermer(m["rect"])
    for a in arbres:
        t = TRONC.get(a[0], 1.4) * a[4]
        fermer(bm.Rect(a[1], a[2], 1, 0, t / 2, t / 2))
    vu = np.zeros_like(libre)
    d = (int(20230 - Z0) // 2, int(-1625 - X0) // 2)  # Route du Midi, juste passé le pont
    vu[d] = True
    file = deque([d])
    while file:
        j, i = file.popleft()
        for b, a in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if 0 <= b < s.shape[0] and 0 <= a < s.shape[1] and libre[b, a] and not vu[b, a] and abs(s[b, a] - s[j, i]) <= 2.4:
                vu[b, a] = True
                file.append((b, a))
    return vu


def proche(vu, x, z, rayon=4):
    j, i = int(round((z - Z0) / 2)), int(round((x - X0) / 2))
    k = rayon // 2
    return bool(vu[max(j - k, 0):j + k + 1, max(i - k, 0):i + k + 1].any())


# ---------------------------------------------------------------------------------------- points du récit
def libre_au_sol(x, z, sol, solides, y=None):
    """Un personnage tient-il ici ? Aucune collision dans un carré de 2 studs, entre 1 et 5 studs au-dessus du sol."""
    g = float(sol[ij(x, z)]) if y is None else y
    for c, t, rot, genre in solides:
        e = np.abs(rot) @ (t / 2)
        if abs(x - c[0]) > e[0] + 1 or abs(z - c[2]) > e[2] + 1:
            continue
        for dx, dz in ((0, 0), (1, 1), (-1, 1), (1, -1), (-1, -1)):
            o = rot.T @ np.array([x + dx - c[0], g + 3 - c[1], z + dz - c[2]])
            if abs(o[0]) <= t[0] / 2 and abs(o[1]) <= t[1] / 2 + 2 and abs(o[2]) <= t[2] / 2:
                return False
    return True


def juger_points(points, sol, eau, vu, solides, poses, ville):
    """{nom: (x, y, z, défaut ou None, position proposée)}."""
    out = {}
    o = sorted(((dx, dz) for dx in range(-30, 31, 1) for dz in range(-30, 31, 1)), key=lambda q: q[0] ** 2 + q[1] ** 2)
    for nom, (x, z) in points.items():
        def defaut(x, z):
            sous = [p for p in poses if bm.Rect(x, z, 1, 0, 0.1, 0.1).touche(p.emprise)]
            y = None
            if sous:
                y = next((sous[0].y for c in [0] if bm.Rect(x, z, 1, 0, 0.1, 0.1).touche(sous[0].plancher)), None)
            if eau[ij(x, z)]:
                return "dans l'eau", y
            if not libre_au_sol(x, z, sol, solides, y):
                return "dans un mur ou un meuble", y
            if not proche(vu, x, z, 4):
                return "pas atteint à pied", y
            return None, y

        d, y = defaut(x, z)
        prop = None
        if d:
            for dx, dz in o:
                if defaut(x + dx, z + dz)[0] is None:
                    prop = (x + dx, z + dz)
                    break
        h = y if y is not None else float(sol[ij(x, z)])
        out[nom] = (x, h, z, d, prop, bool(dans(ville, [(x, z)])[0]))
    return out


# ---------------------------------------------------------------------------------------- contrôles
def vus(poses, arbres, oeil, cap, rayon=768):
    ux, uz = math.sin(math.radians(cap)), -math.cos(math.radians(cap))
    total = 0
    objets = [(p.x, p.z, math.hypot(p.emprise.a, p.emprise.b), p.f["tris"], p.f["dedans"]) for p in poses]
    objets += [(a[1], a[2], 8 * a[4], fiche(a[0])["tris"], 0) for a in arbres]
    objets += [(m["x"], m["z"], 13, fiche(m["nom"])["tris"], 0) for m in PLUS]
    for x, z, r, tris, dedans in objets:
        dx, dz = x - oeil[0], z - oeil[1]
        d = math.hypot(dx, dz)
        if d > r and (d > rayon or (dx * ux + dz * uz) < d * math.cos(math.radians(54)) - r):
            continue
        total += tris[0 if d < 150 else 1 if d < 350 else 2] + (dedans if d < 80 else 0)
    return total


PLUS = []  # rempart et mobilier, pour le budget de triangles
VUES = {"porte du pont": (-1662, 20200), "Place du Cadran": (-1470, 20440), "Rue de Midi": (-1500, 20300),
        "quartier de l'Aube": (-1660, 20570), "Verriers": (-1250, 20450), "Ville Haute": (-1500, 20700),
        "écurie": (-1300, 20120)}


def controler(poses, retirees, arbres, murs, meubles, sol, terrain, eau, rues, vu, h, reserves):
    fautes = []
    if len(poses) < BATIMENTS_MIN:
        fautes.append(f"{len(poses)} bâtiments, {BATIMENTS_MIN} au moins")
    for lot, motifs in retirees:
        if lot.get("service") or lot.get("unique"):
            fautes.append(f"service ou lieu sans place : {lot['nom']} {motifs}")
    for k, p in enumerate(poses):
        for o in poses[k + 1:]:
            if math.dist((p.x, p.z), (o.x, o.z)) < 110 and p.emprise.touche(o.emprise):
                fautes.append(f"chevauchement : {p.n} {p.nom} / {o.n} {o.nom}")
        j, i = cases_rect(p.plancher)
        if (terrain[j, i] > p.y + 0.05).any():
            fautes.append(f"enfoncé : {p.n} {p.nom}")
        if eau[j, i].any():
            fautes.append(f"dans l'eau : {p.n} {p.nom}")
        dessous = p.y + max(p.f["bas"], -3.0)
        if not p.appuis and dessous > float(terrain[j, i].min()) + 0.1:
            fautes.append(f"flotte : {p.n} {p.nom}")
        if p.nom not in PORTES_DE_VILLE and rues[j, i].any():
            fautes.append(f"rue mordue par {p.n} {p.nom}")
        voisines = [o for o in poses if o is not p and math.dist((o.x, o.z), (p.x, p.z)) < 80]
        if cq.verifier_marche(p, sol, voisines):
            fautes.append(f"porte pas atteinte à pied : {p.n} {p.nom}")
        if cq.porte_bouchee(p):
            fautes.append(f"porte bouchée : {p.n} {p.nom}")
        if not any(proche(vu, *a["pied"]) for a in p.acces):
            fautes.append(f"coupé de la ville : {p.n} {p.nom}")
        for r in reserves:
            if p.emprise.touche(r) and not (p.lot.get("service") or p.lot.get("unique")):
                fautes.append(f"meuble de service dans {p.n} {p.nom}")
    for m in murs + meubles:
        j, i = cases_rect(m["rect"])
        if eau[j, i].any():
            fautes.append(f"dans l'eau : {m['cle']}")
        for p in poses:
            if math.dist((p.x, p.z), (m["x"], m["z"])) < 70 and p.emprise.touche(m["rect"], -0.05):
                fautes.append(f"{m['cle']} ({m['nom']}) traverse {p.n} {p.nom}")
    for k, m in enumerate(meubles):
        for o in meubles[k + 1:] + [q for q in murs]:
            if math.dist((o["x"], o["z"]), (m["x"], m["z"])) < 40 and m["rect"].touche(o["rect"], -0.05):
                fautes.append(f"meubles qui se traversent : {m['cle']} / {o['cle']}")
    for a in arbres:
        if traverse_toit(a[0], a[1], a[5], a[2], a[3], a[4], h):
            fautes.append(f"arbre dans un toit : {a[0]} ({a[1]:.0f}, {a[2]:.0f})")
    pires = {n: max(vus(poses, arbres, o, c) for c in range(0, 360, 45)) for n, o in VUES.items()}
    return fautes, pires


def pentes(plan, sol, eau):
    """Plus grande marche par stud le long de chaque rue (hors oued, porté par le pont de Studio)."""
    fleuve = ndi.binary_dilation(eau, iterations=30)
    pire, fautes = 0.0, []
    for n, r in plan["rues"].items():
        pts = cq.densifier(r["axe"], 1.0)
        h = sol[ij(pts[:, 0], pts[:, 1])]
        sec = ~fleuve[ij(pts[:, 0], pts[:, 1])]
        pas = np.abs(np.diff(h))[sec[1:] & sec[:-1]]
        if len(pas):
            pire = max(pire, float(pas.max()))
            if pas.max() > 1.2:
                fautes.append(f"rue trop raide : {n} ({pas.max():.1f})")
    return pire, fautes


# ---------------------------------------------------------------------------------------- sorties
def dessiner(plan, poses, retirees, arbres, pieces, terrain, eau, murs, meubles, reserves, juges):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(22, 18))
    ax.imshow(terrain, extent=(X0, X1, Z1, Z0), cmap="YlOrBr", vmin=0, vmax=110)
    ax.imshow(np.where(eau, 1.0, np.nan), extent=(X0, X1, Z1, Z0), cmap="Blues", vmin=0, vmax=1.5)

    def poly(r, couleur, ordre, **k):
        ax.add_patch(plt.Polygon(r.coins(), color=couleur, zorder=ordre, lw=0, **k))

    for q in pieces:
        genre, x, _, z, sx, _, sz, lacet = q[:8]
        u = (math.cos(math.radians(lacet)), -math.sin(math.radians(lacet)))
        couleur = {"Rue": "#fff4d6", "Ruelle": "#f3e3bd", "Place": "#f8ecc9", "Trait": "#b8651b"}.get(genre)
        if couleur:
            poly(bm.Rect(x, z, *u, sx / 2, sz / 2), couleur, 3 if genre == "Trait" else 1)
        elif genre.startswith("Voile"):
            poly(bm.Rect(x, z, *u, sx / 2, sz / 2), "#7a5a9a", 6, alpha=0.6)
    for p in poses:
        service = p.lot.get("service") or p.lot.get("unique")
        poly(p.emprise, "#2f7d86" if service else "#9a5a34", 4)
        for _, r in p.escaliers:
            poly(r, "#ffffff", 5)
        if p.f["portes"]:
            for r in p.degagements:
                poly(r, "#00c8ff", 5, alpha=0.7)
        if service:
            ax.text(p.x, p.z, p.nom.replace("cantelame_", "").replace("_", " "), color="w", fontsize=9, ha="center",
                    zorder=9, bbox=dict(boxstyle="round,pad=0.15", fc="#000000bb", lw=0))
    for m in murs:
        poly(m["rect"], "#555555", 5)
    for m in meubles:
        poly(m["rect"], "#d62ca0" if m["nom"] == "lampadaire_pierre_fer" else "#1060d0", 7)
    for r in reserves:
        poly(r, "#ffd400", 7)
    for lot, _ in retirees:
        ax.plot(lot["x"], lot["z"], "x", color="red", ms=12, zorder=8)
    ax.scatter([a[1] for a in arbres], [a[2] for a in arbres], s=30, c="#2e6b2a", zorder=6)
    for nom, (x, _, z, d, *_r) in juges.items():
        ax.plot(x, z, "*", color="red" if d else "#00a000", ms=11, mec="black", zorder=10)
    ax.set_xlim(-2080, -900)
    ax.set_ylim(20860, 19940)
    ax.set_aspect("equal")
    ax.set_title("Cantelame, vue de dessus calculée (z croît vers le bas). Bleu-vert : services et lieux ; brun : "
                 "maisons ; gris : rempart ; violet : voiles ; rose : lampes ; jaune : meubles de service ; étoiles : "
                 "personnages et histoire")
    f.savefig(IMAGE, dpi=85, bbox_inches="tight")


LUAU = """-- Écrit par tools/carte/cantelame_ville.py : ne pas retoucher à la main. Aucun terrain modifié (sol=garder).
-- En Edit, après la Fabrique (bib = "ModelesCantelame"). Relançable : remplace seulement ce qu'il a posé lui-même.
-- Pour tout retirer : détruire Workspace.Carte.Cantelame (attribut cnt = true). Rien d'autre n'est touché.
local function lire(t, f)
	for ligne in string.gmatch(t, "[^\\n]+") do
		f(string.split(ligne, " "))
	end
end
local Carte = workspace:FindFirstChild("Carte")
local vieux = Carte and Carte:FindFirstChild("Cantelame")
if vieux then
	if vieux:GetAttribute("cnt") then
		vieux:Destroy()
	else -- un dossier du même nom posé par quelqu'un d'autre : mis de côté, jamais effacé
		local cote = game.ServerStorage:FindFirstChild("cnt_anciens") or Instance.new("Folder")
		cote.Name, cote.Parent = "cnt_anciens", game.ServerStorage
		vieux.Parent = cote
	end
end
-- Le dossier est marqué avant la pose : un essai interrompu se relance sans rien mettre de côté.
Carte = Carte or Instance.new("Folder")
Carte.Name, Carte.Parent = "Carte", workspace
local neuf = Instance.new("Folder")
neuf.Name = "Cantelame"
neuf:SetAttribute("cnt", true)
neuf.Parent = Carte
local Poseur = game.ServerStorage._Outils_carte.Poseur
local rapport = ""
for _, poses in { [[
@POSES@
]], [[
@MEUBLES@
]] } do
	rapport ..= require(Poseur:Clone())({ dossier = "Cantelame", bib = "ModelesCantelame", poses = poses }) .. " ; "
end
local ville = workspace.Carte.Cantelame
local function dossier(nom)
	local d = Instance.new("Folder")
	d.Name, d.Parent = nom, ville
	return d
end
local function piece(parent, nom, taille, cadre, couleur, matiere)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.CFrame = nom, true, taille, cadre
	p.Color, p.Material = couleur, matiere
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
-- Lampes et rempart : lumière sur chaque lampadaire, pierre du rempart recolorée en grès.
for _, m in ville:GetChildren() do
	if string.match(m.Name, "^cnt_lampe_") then
		local p = piece(m, "cnt_lueur", Vector3.one, m:GetPivot() * CFrame.new(0, 9, 1.6),
			Color3.fromRGB(255, 196, 120), Enum.Material.Neon)
		p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = p.Color, 22, 1, p
	elseif string.match(m.Name, "^cnt_mur_") then
		for _, q in m.Visuel:GetDescendants() do
			if q:IsA("BasePart") and (q.Name == "Stone" or q.Name == "Wall") then
				q.Color = Color3.fromRGB(201, 165, 114)
			end
		end
	end
end
-- Pavage, traits de cuivre, voiles d'ombre, marches et socles.
local STYLES = { -- couleur, matière, on marche dessus (collision)
	Rue = { Color3.fromRGB(196, 166, 122), Enum.Material.Sandstone, false },
	Ruelle = { Color3.fromRGB(170, 134, 96), Enum.Material.Ground, false },
	Place = { Color3.fromRGB(212, 184, 138), Enum.Material.Sandstone, false },
	Trait = { Color3.fromRGB(184, 110, 60), Enum.Material.Metal, false },
	Voile1 = { Color3.fromRGB(122, 90, 62), Enum.Material.Fabric, false },
	Voile2 = { Color3.fromRGB(176, 154, 192), Enum.Material.Fabric, false },
	Voile3 = { Color3.fromRGB(80, 160, 160), Enum.Material.Fabric, false },
	Marche = { Color3.fromRGB(190, 158, 112), Enum.Material.Sandstone, true },
	Socle = { Color3.fromRGB(168, 134, 92), Enum.Material.Sandstone, true },
}
local ouvrages = dossier("cnt_ouvrages")
lire([[
@PIECES@
]], function(v)
	local s = STYLES[v[1]]
	local n = {}
	for i = 2, 10 do
		n[i] = tonumber(v[i]) or 0
	end
	local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		* CFrame.Angles(math.rad(n[9]), 0, math.rad(n[10]))
	local p = piece(ouvrages, "cnt_" .. v[1], Vector3.new(n[5], n[6], n[7]), cadre, s[1], s[2])
	p.CanCollide = s[3]
	if not s[3] then
		p.CanQuery, p.CastShadow = false, string.sub(v[1], 1, 5) == "Voile"
	end
end)
-- Arbres : feuillage traversable, un seul tronc solide.
local bib, arbres = game.ServerStorage.ModelesCantelame, dossier("cnt_arbres")
local absents = {}
lire([[
@ARBRES@
]], function(v)
	local source = bib:FindFirstChild(v[1])
	if not source then
		absents[v[1]] = true
		return
	end
	local x, y, z, lacet, ech, rayon =
		tonumber(v[2]), tonumber(v[3]), tonumber(v[4]), tonumber(v[5]), tonumber(v[6]), tonumber(v[7])
	local m = source:Clone()
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") then
			q.CanCollide, q.Anchored = false, true
		end
	end
	m.WorldPivot = CFrame.identity
	m:ScaleTo(ech)
	m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(lacet), 0))
	m.Parent = arbres
	local t = piece(m, "Tronc_solide", Vector3.new(8 * ech, 2 * rayon, 2 * rayon),
		CFrame.new(x, y + 4 * ech, z) * CFrame.Angles(0, 0, math.rad(90)), Color3.new(), Enum.Material.Wood)
	t.Shape, t.Transparency, t.CastShadow = Enum.PartType.Cylinder, 1, false
end)
-- Repères des services, des habitants et de l'histoire : points invisibles.
local reperes = dossier("cnt_reperes")
lire([[
@REPERES@
]], function(v)
	local p = piece(reperes, v[1], Vector3.one,
		CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4])) * CFrame.Angles(0, math.rad(tonumber(v[5])), 0),
		Color3.new(1, 1, 0), Enum.Material.SmoothPlastic)
	p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
end)
for nom in absents do
	rapport ..= "arbre absent de la bibliothèque : " .. nom
end
return rapport
"""


def main():
    plan = json.loads((DOSSIER / "plan.json").read_text(encoding="utf-8"))
    print("relief...", flush=True)
    sol, eau = cq.relever()
    services, chapitre = lire_services(), lire_chapitre()
    # Meubles des services : posés par le jeu, leur place est gardée.
    emplacements = {}
    for nom, (x, z) in services.items():
        lacet = math.degrees(math.atan2(CENTRE[0] - x, CENTRE[1] - z))
        emplacements[nom] = (bm.rect_local(x, z, lacet, *EMPLACE[nom]), lacet)
        if nom == "coffre":
            mx, mz = bm.monde(x, z, lacet, 10, 0)
            emplacements["marche"] = (bm.rect_local(mx, mz, lacet, *EMPLACE["marche"]), lacet)
    reserves = [r for r, _ in emplacements.values()]
    reserve = np.zeros(sol.shape, bool)
    for r in reserves:
        reserve[cases_rect(r, 2)] = True
    rues = grille_rues(plan, sol.shape)
    gens = {q["nom"]: (q["x"], q["z"]) for q in plan["points"] if q["genre"] == "pnj"}
    points = {**{f"habitant {k}": v for k, v in gens.items()}, **chapitre}
    print("bâtiments...", flush=True)
    poses, retirees, deplacees, remplaces, occupe = placer(plan, sol, eau, rues, reserve, points)
    print("rempart, mobilier, arbres...", flush=True)
    murs, manque_mur = rempart(plan, sol, eau, rues, occupe)
    for m in murs:
        occupe[cases_rect(m["rect"])] = True
    # Le mobilier évite aussi les portes, les escaliers, le cœur des rues et les points du récit.
    interdit = occupe | rues | reserve
    for x, z in points.values():
        interdit[cases_rect(bm.Rect(x, z, 1, 0, 2.5, 2.5))] = True
    meubles, sans = mobilier(plan, sol, eau, interdit, poses)
    for m in meubles:
        occupe[cases_rect(m["rect"])] = True
    PLUS.extend(murs + meubles)
    h = toitures(poses, murs, sol.shape)
    for m in meubles:
        j, i = cases_rect(m["rect"])
        h[j, i] = np.maximum(h[j, i], m["y"] + cq.FICHES[m["nom"]]["haut"])
    arbres, total_arbres, bouges = planter(plan, sol, eau, occupe | reserve | (interdit & ~rues), rues, h)
    pieces = sols(plan, sol, eau, occupe)
    toiles = voiles(plan, sol, toitures(poses, [], sol.shape))
    pieces += toiles
    for p in poses:
        for genre, b in [("Marche", b) for b, _ in p.escaliers] + [(g, b) for b, g in p.appuis]:
            pieces.append((genre, *b[0], *b[1], math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])), 0.0))

    print("contrôles...", flush=True)
    ponts = np.zeros(sol.shape, bool)
    for r in plan["rues"].values():
        if r.get("exterieure"):
            for a, b in zip(r["axe"], r["axe"][1:]):
                u = np.array(b, float) - a
                L = np.linalg.norm(u)
                if L > 0.1:
                    ponts[cases_rect(bm.Rect(*((np.array(a) + b) / 2), *(u / L), L / 2, r["largeur"] / 2))] = True
    vu = atteindre(sol, poses, arbres, meubles, murs, reserves, eau, ponts)
    fautes, pires = controler(poses, retirees, arbres, murs, meubles, sol, sol, eau, rues, vu, h, reserves)
    pente, f_pentes = pentes(plan, sol, eau)
    fautes += f_pentes
    solides = [b for p in poses for b in p.boites_monde() + [q for q, _ in p.escaliers]]
    solides += [boites_mur(m) for m in murs]
    for m in meubles:
        solides += [b for b in _boites_meuble(m)]
    dalle = next(z for z in plan["zones"] if z["genre"] == "dalle")
    ville = list(Polygon(dalle["forme"]).buffer(9).exterior.coords)
    juges = juger_points(points, sol, eau, vu, solides, poses, ville)
    for nom, (x, _, z, d, prop, _d) in juges.items():
        if d and (prop is None or nom.startswith("habitant")):
            if prop is None:
                fautes.append(f"point sans place : {nom} ({x:.0f}, {z:.0f}) {d}")
    for nom, (r, lacet) in emplacements.items():
        x, z = r.c + 5 * np.array([math.sin(math.radians(lacet)), math.cos(math.radians(lacet))])
        if not proche(vu, x, z):
            fautes.append(f"service pas atteint à pied : {nom}")

    # Une porte de ville est un « service » : le contrôle des meubles dans les bâtiments la sautait. Ni sa place posée,
    # ni celle du plan (que lisent les tests) ne doivent recevoir un meuble.
    portes_ville = [(p.nom, p.emprise) for p in poses if p.nom in PORTES_DE_VILLE]
    for q in plan["lots"]:
        if q["nom"] in PORTES_DE_VILLE:
            m = plan["modeles_a_faire"][q["nom"]]
            portes_ville.append((q["nom"] + " (plan)", bm.rect_local(
                q["x"], q["z"], q["lacet"], -m["largeur"] / 2, m["largeur"] / 2, -m["profondeur"] / 2, m["profondeur"] / 2)))
    for nom, (r, _) in emplacements.items():
        fautes += [f"meuble de service {nom} dans {porte}" for porte, e in portes_ville if e.touche(r)]

    reperes = []
    for nom, (r, lacet) in emplacements.items():
        x, z = (float(v) for v in r.c)
        reperes.append((f"service_{nom}", x, float(sol[ij(x, z)]), z, lacet))
    for p in poses:
        if p.lot.get("service"):
            a = p.acces[0]
            ox, y, oz = a["porte"]
            ux, uz = a["normale"]
            reperes.append((f"porte_{p.lot['service']}", ox + 3 * ux, y, oz + 3 * uz, math.degrees(math.atan2(ux, uz))))
    for nom, (x, y, z, d, prop, _d) in juges.items():
        if d and prop:
            x, z = prop
            y = float(sol[ij(x, z)])
        reperes.append((re.sub(r"[ '’]+", "_", nom), x, y, z, 0.0))
    a = plan["arrivee"]
    reperes.append(("arrivee", a["x"], float(sol[ij(a["x"], a["z"])]), a["z"], 0.0))

    n3 = lambda v: f"{float(v):.2f}".rstrip("0").rstrip(".")
    l_poses = [f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.1f} sol=garder cle={p.cle}" for p in poses]
    l_meubles = [f"{m['nom']} {m['x']:.1f} {m['z']:.1f} {m['lacet']:.0f} y={m['y']:.1f} sol=garder cle={m['cle']}"
                 for m in murs + meubles]
    l_pieces = [" ".join([q[0], *map(n3, q[1:])]) for q in pieces]
    l_arbres = [f"{n} {x:.1f} {y:.1f} {z:.1f} {lac:g} {e:g} {TRONC.get(n, 1.4) * e:.2f}" for n, x, z, lac, e, y in arbres]
    l_reperes = [" ".join([r[0], *map(n3, r[1:])]) for r in reperes]
    texte = LUAU
    for cle, v in (("@POSES@", l_poses), ("@MEUBLES@", l_meubles), ("@PIECES@", l_pieces), ("@ARBRES@", l_arbres),
                   ("@REPERES@", l_reperes)):
        texte = texte.replace(cle, "\n".join(v))
    imp.ecrire(DOSSIER / "poser.luau", texte)
    imp.ecrire(DOSSIER / "pose.json", json.dumps(
        {"poses": l_poses, "meubles": l_meubles, "pieces": l_pieces, "arbres": l_arbres, "reperes": l_reperes,
         "retires": [{"n": q["n"], "nom": q["nom"]} for q, _ in retirees],
         "remplaces": [{"n": n, "plan": a, "pose": b} for n, a, b in remplaces]}, ensure_ascii=False, indent=0))
    dessiner(plan, poses, retirees, arbres, pieces, sol, eau, murs, meubles, reserves, juges)

    boites = sum(len(p.f["boites"]) for p in poses)
    maillages = sum(p.f["pieces"] for p in poses) + sum(cq.FICHES[m["nom"]]["pieces"] for m in murs + meubles)
    print(f"{len(poses)} bâtiments posés sur {len(plan['lots'])} ; {len(deplacees)} déplacés "
          f"(au plus {max((d for _, d in deplacees), default=0):.0f} studs) ; {len(remplaces)} remplacés {remplaces}")
    for lot, motifs in retirees:
        print(f"  retiré : {lot['n']} {lot['nom']} {motifs}")
    print(f"{len(murs)} pièces de rempart ({manque_mur} studs sans mur) ; {len(meubles)} meubles ; sans place : {len(sans)}")
    for s in sans:
        print("  sans place :", s[0], round(s[1]), round(s[2]))
    print(f"{len(arbres)} arbres sur {total_arbres} ({bouges} décalés) ; {len(toiles)} voiles")
    print(f"pièces : environ {maillages} maillages et {boites} boîtes (bâtiments), {len(pieces)} pièces ajoutées ; "
          f"pente max d'une rue {pente:.2f} par stud")
    print(f"escaliers : {sum(len(p.escaliers) for p in poses)} marches ; socles : {sum(len(p.appuis) for p in poses)}")
    print("triangles vus (pire cap, versions lointaines d'Atelier, rayon 768) : "
          + " ; ".join(f"{n} {t}" for n, t in pires.items()))
    courts = {n: max(vus(poses, arbres, o, c, 512) for c in range(0, 360, 45)) for n, o in VUES.items()}
    print("triangles vus, rayon de streaming 512 : " + " ; ".join(f"{n} {t}" for n, t in courts.items()))
    # Pas une faute de pose : les modèles sont tels quels et Studio fabrique sa propre version lointaine (SLIM).
    trop = [n for n, t in pires.items() if t > PLAFOND]
    if trop:
        print(f"ALERTE budget : plus de {PLAFOND} triangles calculés à {len(trop)} points sur {len(VUES)} ; à mesurer")
    for nom, (x, y, z, d, prop, dedans_) in juges.items():
        print(f"point {nom} : ({x:.0f}, {y:.1f}, {z:.0f}) {d or 'bon'}"
              + (f" -> ({prop[0]:.0f}, {prop[1]:.0f})" if prop else "") + ("" if dedans_ else " [hors rempart]"))
    for nom, x, y, z, _ in reperes:
        if nom.startswith(("service_", "porte_")):
            print(f"repère {nom} : {{ {x:.1f}, {y:.1f}, {z:.1f} }}")
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes))
    return 1 if fautes else 0


def _boites_meuble(m):
    t = cq.tourner(m["lacet"])
    o = np.array([m["x"], m["y"], m["z"]])
    return [(t @ c + o, s, t @ rot, g) for c, s, rot, g in cq.FICHES[m["nom"]]["boites"]]


if __name__ == "__main__":
    raise SystemExit(main())
