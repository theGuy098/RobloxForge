"""Hautépine complète : reprend le plan accepté (tools/carte/villes/sylve_plan.py : 356 poses, 1 887 arbres), ferme les
rambardes ouvertes, contrôle tout, dessine la vue de dessus et écrit le paquet à envoyer.

    python3 tools/carte/hautepine_ville.py          moins de 100 s ; demande lune, numpy, scipy, shapely

Sorties : art/export/envoi/pose/hautepine_ville.rbxm (relief, poses, arbres et poseur ; non suivi par git, refait ici),
art/preview/carte/hautepine_plan.png, docs/plans_villes/hautepine/pose.json (poses et arbres, pour relire sans Studio).
Rien n'est vérifié dans Studio : le sol et les murs sont calculés.
"""
import base64
import json
import math
import pathlib
import subprocess
import sys
import tempfile
from collections import deque

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent / "villes"))
import brechemoulin_ville as bm  # Rect, monde
import couverture as cv
import importer_modeles as imp
import sylve_plan as sylve

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/hautepine"
IMAGE = R / "art/preview/carte/hautepine_plan.png"
LOTS = R / "art/export/envoi/pose"
PAQUET = LOTS / "hautepine_ville.rbxm"
RECTANGLE = (-2816, 896, -12672, -8832)  # docs/refonte/RELIEF_VILLES.md
CADRE = (-1810, -340, -11310, -10130)  # x0, x1, z0, z1 : la ville, pour les contrôles à pied et l'image
PLAFOND = 500_000  # triangles vus d'une rue (docs/refonte/TERRITOIRES.md)
DECOR = {"tas_de_bois": "val_daube_champs", "brouette_outils": "val_daube_champs", "abreuvoir_pre": "val_daube_champs",
         "parcelle_choux": "val_daube_champs", "parcelle_sillons": "val_daube_champs",
         "cloture_bois_16": "val_daube_champs", "cloture_tressee": "val_daube_champs", "banc_fete": "val_daube_village",
         "puits_village": "val_daube_village", "etal_fruits_village": "val_daube_village",
         "etal_soupe": "val_daube_village", "pont_midi": "val_daube_route", "vieux_chene_hautepine": "arbres_villes"}
ESCALIER = "hautepine_passerelle_escalier"
PIN = "pin_sylvestre_droit"  # le « pin noir » du plan n'a pas de modèle à trois distances
# Terrasses à 6 studs dont la rambarde attend une passerelle (`raccords` du manifeste) : un escalier à chacune.
RACCORDS = ["auberge_hautepine", "clocher_brume", "pavillon_chasse"]
FEUILLUS = set(sylve.FORET + sylve.JEUNES) | {"frene_b"}

# data/ServicesVilleData.hautepine et data/histoire/Chapitre1 (postes, gens, points) : recopiés, puis contrôlés.
SERVICES = {"coffre": (-1096.4, -10768.5), "passeur": (-1104.0, -10616.0), "poste": (-1204.0, -10353.3)}
GENS = {"Maëlis (poste)": (-964, -10696), "Rédan (poste)": (-1030, -10780), "Prévôt Morvane": (-1036, -10710)}
OBJETS = {"dortoir (dix_lits)": (-1058, -10716), "vieux_chene (récit)": (-910, -10670),
          "établi de Maëlis": (-960, -10692), "bois tombé 1": (-920, -10648), "bois tombé 2": (-884, -10632),
          "bois tombé 3": (-852, -10660), "trace 1": (-790, -10840), "trace 2": (-670, -10910), "trace 3": (-530, -10960),
          "affût de Rédan": (-560, -10950)}
# Positions à corriger (lignes dans la note de branchement) : contrôlées à la place des anciennes.
CORRIGE = {"Maëlis (poste)": (-966, -10692), "trace 2": (-673, -10904)}
BOIS_FIXES = [(-560, -10700), (-520, -10820), (-600, -10560), (-470, -10640)]  # GatherRegions.marches_sylvestres
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-4.7, 4.7, -3.94, 2.42)}  # data/MobilierServicesData

_cross = np.cross


def cross(a, b):
    """numpy 2.5 refuse le produit en deux dimensions qu'emploie sylve_plan."""
    a, b = np.asarray(a), np.asarray(b)
    return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0] if a.shape[-1] == 2 else _cross(a, b)


def suivi():
    """modeles._suivi lève KeyError sur les entrées de suivi_3d.json sans « modeles »."""
    etats = {}
    for lot in json.loads((R / "docs/chantiers/suivi_3d.json").read_text(encoding="utf-8")):
        for n in lot.get("modeles", []):
            etats.setdefault((lot["domaine"], n), lot["statut"])
    return etats


def domaine_de(nom):
    return DECOR.get(nom, "hautepine")


MODELES = {}


def modele(nom):
    d = domaine_de(nom)
    if d not in MODELES:
        MODELES[d] = {m["nom"]: m for m in imp.manifeste(d)["modeles"]}
    return MODELES[d][nom]


def portes_de(m):
    x = m.get("portes") or m.get("porte") or []
    return [x] if isinstance(x, dict) else [q for q in x if isinstance(q, dict)]


def raccords_monde(nom, x, z, lacet):
    """(point du raccord, lacet de l'escalier qui s'y branche)."""
    for q in modele(nom).get("raccords", []):
        px, py, _ = q["position"]
        a = math.radians(q["rot_z"])
        rx, rz = bm.monde(x, z, lacet, px, -py)
        nx, nz = bm.monde(0, 0, lacet, math.cos(a), -math.sin(a))
        yield (rx, rz), math.degrees(math.atan2(nz, -nx)), (nx, nz)


# ---------------------------------------------------------------------------------------- reprise du plan accepté
def construire(tampon):
    """Lance sylve_plan.hautepine() et complète la ville juste avant qu'elle soit écrite."""
    nat = tampon / "hautepine_nat.json"
    subprocess.run(["lune", "run", str(R / "tools/carte/villes/cote_relief.luau"), "--", *map(str, RECTANGLE), str(nat)],
                   check=True, capture_output=True, cwd=R)
    sylve.ENVOI = sylve.CAPTURES = tampon
    sylve.catalogue._suivi = suivi
    np.cross = cross
    garde = {}
    ecrire = sylve.Ville.ecrire

    def completer(v):
        finir(v)
        garde["v"] = v
        ecrire(v)

    sylve.Ville.ecrire = completer
    sylve.hautepine()
    return garde["v"]


def finir(v):
    escaliers = []
    for p in [q for q in v.poses if q["nom"] in RACCORDS]:
        for (rx, rz), lacet, (nx, nz) in raccords_monde(p["nom"], p["x"], p["z"], p["lacet"]):
            x, z = rx + 8 * nx, rz + 8 * nz
            escaliers.append({"nom": ESCALIER, "cle": f"escalier_{round(x)}_{round(z)}", "rang": "Lieux",
                              "x": round(x, 2), "z": round(z, 2), "y": p["y"], "lacet": round(lacet, 1) % 360})
    v.poses += escaliers
    # Le sol est mis au niveau du pied de chaque escalier.
    for e in escaliers:
        r = bm.rect_local(e["x"], e["z"], e["lacet"], -13, 8, -4, 4)
        f, d = v.distance_poly(r.coins(), 14)
        u = 1 - sylve.lisse(1, 9, d)
        v.H[f] += (e["y"] - v.H[f]) * u
    # Rien devant une porte, dans un mur, sur un escalier ou sur un personnage.
    batis = [Pose(q) for q in v.poses if q["nom"] not in DECOR or q["nom"] == "vieux_chene_hautepine"]
    points = [np.array(p, float) for p in (GENS | OBJETS | CORRIGE).values()]
    meubles = list(mobilier().values())
    gardes, retires = [], []
    for q in v.poses:
        if q["nom"] in DECOR and q["nom"] not in ("pont_midi", "vieux_chene_hautepine"):
            p = Pose(q)
            gene = any(p.emprise.touche(e, 0.5) for b in batis for e in b.portes + meubles)
            gene |= any(m.touche(p.emprise) for b in batis for m in b.murs)
            gene |= any(m.touche(bm.Rect(*s, 1, 0, 1.5, 1.5)) for m in p.murs for s in points)
            gene |= any(p.emprise.touche(b.emprise) for b in batis if b.nom == ESCALIER)
            (retires if gene else gardes).append(q)
        else:
            gardes.append(q)
    v.poses, v.retires = gardes, retires
    bloqueurs = [b.emprise for b in batis if b.nom == ESCALIER] + [e for b in batis for e in b.portes] + meubles
    fixes = [bm.Rect(x, z, 1, 0, 3, 3) for x, z in BOIS_FIXES]
    fixes += [bm.Rect(x, z, 1, 0, 2.5, 2.5) for x, z in (GENS | OBJETS | CORRIGE).values()]
    avant = len(v.arbres)
    v.arbres = [a for a in v.arbres if not any(r.touche(bm.Rect(a[1], a[2], 1, 0, 3, 3)) for r in bloqueurs + fixes)]
    v.arbres_retires = avant - len(v.arbres)
    v.escaliers = len(escaliers)
    # Grands arbres et pins, en attente dans le plan : le modèle livré, proche des rues ou lointain.
    for a in v.arbres:
        if a[5] == "moyen" and v.acces[v.case(a[1], a[2])] >= 30:  # budget : le feuillu moyen pèse sept lointains
            a[5] = "loin"
        if a[5] == "attend":
            a[0] = PIN if a[0] == "Arbre_pin_noir_v2_02" else a[0]
            a[5] = "moyen" if v.acces[v.case(a[1], a[2])] < 45 else "loin"


FICHES = {}


def fiche(nom):
    if nom not in FICHES:
        d, m = domaine_de(nom), modele(nom)
        e = m.get("emprise")
        if not e:  # anciens manifestes (pont) : la taille, centrée
            t = m["taille"]
            e = {"min": [-t[0] / 2, -t[1] / 2], "max": [t[0] / 2, t[1] / 2]}
        dedans = [x for x in imp.manifeste(d)["modeles"] if x["nom"].startswith(nom + "_") and x["nom"].endswith("_interieur")]
        tris = [0, 0, 0]
        base = m.get("fichier", nom + ".glb")
        for k, suffixe in enumerate(("", "_LOD1", "_LOD2")):
            f = imp.CARTE / d / base.replace(".glb", suffixe + ".glb")
            if f.exists():
                tris[k] = sum(p["triangles"] for p in imp.pieces_glb(f)[0].values())
            else:  # pas de version lointaine livrée : 30 % puis 5 %, comme celles qui le sont
                tris[k] = round(tris[0] * (0.3 if k == 1 else 0.05))
        boites = []
        for x in [m, *dedans]:
            boites += imp.boites(d, x)
        portes = []
        for q in portes_de(m):
            p = q.get("position")
            if p and p[2] < 3:
                a = math.radians(q.get("rot_z", 0))
                portes.append((p[0], -p[1], math.sin(a), math.cos(a), p[2]))
        interieur = sum(sum(p["triangles"] for p in imp.pieces_glb(imp.CARTE / d / x["fichier"])[0].values()) for x in dedans)
        FICHES[nom] = {"emprise": (e["min"][0], e["max"][0], -e["max"][1], -e["min"][1]), "boites": boites,
                       "portes": portes, "tris": tris, "dedans": interieur, "sol": m.get("niveau_sol") or 0}
    return FICHES[nom]


def rect_boite(x, z, lacet, boite):
    c, t, rot, _ = boite
    ux, uz = rot[0, 0], rot[2, 0]
    n = math.hypot(ux, uz)
    ux, uz = (ux / n, uz / n) if n > 0.2 else (1.0, 0.0)
    a = sum(abs(rot[0, k] * ux + rot[2, k] * uz) * t[k] / 2 for k in range(3))
    b = sum(abs(-rot[0, k] * uz + rot[2, k] * ux) * t[k] / 2 for k in range(3))
    wx, wz = bm.monde(x, z, lacet, c[0], c[2])
    vx, vz = bm.monde(0, 0, lacet, ux, uz)
    return bm.Rect(wx, wz, vx, vz, a, b)


class Pose:
    def __init__(self, q):
        self.q, self.nom, self.x, self.z, self.y, self.lacet = q, q["nom"], q["x"], q["z"], q["y"], q["lacet"]
        f = self.f = fiche(self.nom)
        self.emprise = bm.rect_local(self.x, self.z, self.lacet, *f["emprise"])
        self.murs = []
        for b in f["boites"]:
            h = float(np.abs(b[2][1]) @ (b[1] / 2))
            if b[3] == "bloc" and b[0][1] + h > 1.5 and b[0][1] - h < 5:
                self.murs.append(rect_boite(self.x, self.z, self.lacet, b))
        self.portes, self.devant = [], []
        for px, pz, nx, nz, _ in f["portes"]:
            wx, wz = bm.monde(self.x, self.z, self.lacet, px + 4.5 * nx, pz + 4.5 * nz)
            ux, uz = bm.monde(0, 0, self.lacet, nz, -nx)
            self.portes.append(bm.Rect(wx, wz, ux, uz, 2.0, 4.0))
            self.devant.append(bm.monde(self.x, self.z, self.lacet, px + 8 * nx, pz + 8 * nz))


def mobilier():
    r = {}
    centre = (-1000.0, -10750.0)
    for nom, (x, z) in SERVICES.items():
        lacet = math.degrees(math.atan2(centre[0] - x, centre[1] - z))
        r[nom] = bm.rect_local(x, z, lacet, *EMPLACE[nom])
        if nom == "coffre":
            r["marche"] = bm.rect_local(*bm.monde(x, z, lacet, 10, 0), lacet, *EMPLACE["marche"])
    return r


# ---------------------------------------------------------------------------------------- contrôles
def troncs(v):
    """(x, z, rayon) : ce qui arrête un joueur au pied de chaque arbre."""
    gros = {"hautepine_grand_arbre_a": 5.6, "hautepine_grand_arbre_b": 4.8, "hautepine_grand_arbre_c": 4.8}
    return [(a[1], a[2], gros.get(a[0], 1.3) * a[4]) for a in v.arbres]


def marcher(v, poses, depart):
    """Cases atteintes à pied (1 stud, rayon du personnage 1) : murs, meubles, troncs, eau, marches de 1,2 au plus."""
    x0, x1, z0, z1 = CADRE
    gx, gz = np.arange(x0, x1 + 1.0), np.arange(z0, z1 + 1.0)
    X, Z = np.meshgrid(gx, gz)
    cases = [(Z - v.z0) / sylve.PAS - 0.5, (X - v.x0) / sylve.PAS - 0.5]
    h = ndi.map_coordinates(v.H, cases, order=1, mode="nearest")
    eau = ndi.map_coordinates(np.nan_to_num(v.eau, nan=-999.0), cases, order=0, mode="nearest")
    libre = ~(eau > h + 1.5)

    def fermer(r, marge=0.9):
        rayon = math.hypot(r.a, r.b) + 2
        i0, i1 = np.searchsorted(gx, [r.c[0] - rayon, r.c[0] + rayon])
        j0, j1 = np.searchsorted(gz, [r.c[1] - rayon, r.c[1] + rayon])
        dx, dz = X[j0:j1, i0:i1] - r.c[0], Z[j0:j1, i0:i1] - r.c[1]
        libre[j0:j1, i0:i1] &= ~((np.abs(dx * r.u[0] + dz * r.u[1]) <= r.a + marge)
                                 & (np.abs(dx * r.v[0] + dz * r.v[1]) <= r.b + marge))

    for p in poses:
        if p.nom != "pont_midi":
            for m in p.murs:
                fermer(m)
    for r in mobilier().values():
        fermer(r)
    for x, z, rayon in troncs(v):
        fermer(bm.Rect(x, z, 1, 0, rayon * 0.7, rayon * 0.7))
    vu = np.zeros_like(libre)
    d = (int(round(depart[1] - z0)), int(round(depart[0] - x0)))
    vu[d] = True
    file = deque([d])
    while file:
        j, i = file.popleft()
        for b, a in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if 0 <= b < len(gz) and 0 <= a < len(gx) and libre[b, a] and not vu[b, a] and abs(h[b, a] - h[j, i]) <= 1.2:
                vu[b, a] = True
                file.append((b, a))
    return vu


def atteint(vu, x, z, rayon=3):
    i, j = int(round(x - CADRE[0])), int(round(z - CADRE[2]))
    return bool(vu[max(j - rayon, 0):j + rayon + 1, max(i - rayon, 0):i + rayon + 1].any())


def chutes(boites, pas=0.5, maille=None):
    """Bords de plancher sans garde-corps, à pied depuis le sol : (longueur en studs, hauteur, centre x, z) par bord.
    Boîtes (centre, taille, rotation, genre) en repère du jeu, sol à y = 0. `maille` : points semés sur les pièces en
    collision de maillage (nx3) ; une rambarde visible sans boîte arrête ainsi le joueur, comme dans Studio."""
    coins = []
    for c, t, rot, _ in boites:
        e = np.abs(rot) @ (t / 2)
        coins += [c - e, c + e]
    a, b = np.min(coins, 0) - 4, np.max(coins, 0) + 4
    gx, gz = np.arange(a[0], b[0], pas), np.arange(a[2], b[2], pas)
    X, Z = np.meshgrid(gx, gz)
    plein = [[[] for _ in gx] for _ in gz]
    for c, t, rot, genre in boites:
        e = np.abs(rot) @ (t / 2)
        i0, i1 = np.searchsorted(gx, [c[0] - e[0], c[0] + e[0]])
        j0, j1 = np.searchsorted(gz, [c[2] - e[2], c[2] + e[2]])
        if i1 <= i0 or j1 <= j0:
            continue
        x, z = X[j0:j1, i0:i1], Z[j0:j1, i0:i1]
        bas, haut = np.full(x.shape, -1e9), np.full(x.shape, 1e9)
        dedans = np.ones(x.shape, bool)
        o = np.stack([x - c[0], np.full(x.shape, -c[1]), z - c[2]], -1) @ rot  # repère de la boîte
        d = rot[1]  # la verticale dans ce repère
        for k in range(3):
            if abs(d[k]) < 1e-6:
                dedans &= np.abs(o[..., k]) <= t[k] / 2
            else:
                u, w = (-t[k] / 2 - o[..., k]) / d[k], (t[k] / 2 - o[..., k]) / d[k]
                bas, haut = np.maximum(bas, np.minimum(u, w)), np.minimum(haut, np.maximum(u, w))
        if genre == "rampe" and abs(d[1]) > 0.5:  # coin de Roblox : la face monte vers +z de la boîte
            lz = o[..., 2] + d[2] * haut
            haut = np.minimum(haut, haut - t[1] / 2 + t[1] * np.clip(lz / t[2], -0.5, 0.5))
        for j, i in zip(*np.nonzero(dedans & (haut > bas))):
            plein[j0 + j][i0 + i].append((float(bas[j, i]), float(haut[j, i])))
    sols = []
    for ligne in plein:
        r = []
        for q in ligne:
            fusion = [[-100.0, 0.0]]
            for u, w in sorted(q):
                if u <= fusion[-1][1] + 0.05:
                    fusion[-1][1] = max(fusion[-1][1], w)
                else:
                    fusion.append([u, w])
            r.append((fusion, [w for k, (_, w) in enumerate(fusion) if k + 1 == len(fusion) or fusion[k + 1][0] - w >= 4.5]))
        sols.append(r)
    nz, nx = len(gz), len(gx)
    garde = {}
    if maille is not None:
        i = np.floor((maille[:, 0] - a[0]) / pas + 0.5).astype(int)
        j = np.floor((maille[:, 2] - a[2]) / pas + 0.5).astype(int)
        for q in np.nonzero((i >= 0) & (i < nx) & (j >= 0) & (j < nz))[0]:
            garde.setdefault((int(j[q]), int(i[q])), []).append(float(maille[q, 1]))
    vu, file, bords = set(), deque(), {}
    for j in range(nz):
        for i in (0, nx - 1):
            file.append((j, i, 0.0))
            vu.add((j, i, 0.0))
    while file:
        j, i, h = file.popleft()
        for bj, bi in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if not (0 <= bj < nz and 0 <= bi < nx):
                continue
            fusion, hauts = sols[bj][bi]
            monte = [w for w in hauts if h - 0.1 <= w <= h + 1.25]
            bloque = any(u < h + 4.0 and w > h + 1.25 for u, w in fusion)
            if monte:
                n = max(monte)
            elif not bloque:
                # Un plancher continue sous un plafond bas (cloche) : on n'y passe pas, mais on n'y tombe pas.
                if h >= 3 and any(abs(w - h) <= 1.25 for _, w in fusion):
                    continue
                n = max((w for w in hauts if w <= h + 1.25), default=0.0)
                if h >= 3 and h - n >= 3:
                    # Une rambarde à une case près (le personnage a 1 stud de rayon) empêche la chute.
                    if any(h + 1.6 < y < h + 4.0 for u in (-1, 0, 1) for w in (-1, 0, 1)
                           for y in garde.get((bj + u, bi + w), ())):
                        continue
                    bords[(bj, bi)] = h
            else:
                continue
            cle = (bj, bi, round(n, 2))
            if cle not in vu:
                vu.add(cle)
                file.append((bj, bi, round(n, 2)))
    grille = np.zeros((nz, nx), bool)
    for j, i in bords:
        grille[j, i] = True
    ids, n = ndi.label(grille, np.ones((3, 3)))
    out = []
    for k in range(1, n + 1):
        j, i = np.nonzero(ids == k)
        if len(j) * pas >= 1.5:
            out.append((len(j) * pas, max(bords[(q, r)] for q, r in zip(j, i)), float(gx[i].mean()), float(gz[j].mean()),
                        [(float(gx[r]), float(bords[(q, r)]), float(gz[q])) for q, r in zip(j, i)]))
    return out


# Garde-corps à ajouter là où le modèle n'a ni boîte ni rambarde : (pied, pied) d'un côté à l'autre, repère du modèle.
# Le poseur les bâtit en bois (lisse, potelets) avec une paroi invisible de HAUT studs ; ils comptent dans le contrôle.
HAUT, EPAIS = 6.0, 0.6  # la lisse visible est à 3,5 ; la paroi monte plus haut pour qu'on ne grimpe pas dessus
GARDES = {
    "auberge_hautepine": [((5.1, 3.45, -3.55), (8.3, 5.37, -3.55)), ((6.6, 5.7, -3.0), (8.2, 7.7, -3.0))],
    "clocher_brume": [((-1.4, 47.6, -9.2), (5.9, 47.6, -9.2)), ((6.25, 6.0, -3.0), (9.75, 6.0, -3.0))],
}


def paroi(a, b):
    """Boîte (centre, taille, rotation, genre) d'un garde-corps droit ou en pente."""
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    u = d / np.linalg.norm(d)
    haut = np.array([0.0, 1.0, 0.0]) - u * u[1]
    haut /= np.linalg.norm(haut)
    return ((a + b) / 2 + haut * HAUT / 2, np.array([np.linalg.norm(d), HAUT, EPAIS]),
            np.column_stack([u, haut, np.cross(u, haut)]), "bloc")


def gardes_monde(poses):
    """{x, y, z des deux pieds} de chaque garde-corps, à sa place dans la ville."""
    out = []
    for p in poses:
        for a, b in GARDES.get(p.nom, []):
            q = []
            for x, y, z in (a, b):
                wx, wz = bm.monde(p.x, p.z, p.lacet, x, z)
                q += [round(wx, 2), round(p.y - p.f["sol"] + y, 2), round(wz, 2)]
            out.append(q)
    return out


def solides_maillage():
    """{modèle: pièces en collision de maillage}, d'après les lots réellement fabriqués."""
    out = {}
    for f in sorted((R / "art/export/envoi/pose").glob("hautepine_[0-9].json")):
        for x in json.loads(f.read_text(encoding="utf-8")):
            out[x["nom"]] = {p["nom"] for p in x["pieces"] if p["solidite"] == "maillage"}
    return out


def maille(nom, solides):
    """Points semés sur les pièces en maillage d'un modèle et de son intérieur."""
    d, points = domaine_de(nom), []
    for x in imp.manifeste(d)["modeles"]:
        if x["nom"] in (nom, nom + "_interieur"):
            for piece, t in cv.triangles(imp.CARTE / d / x.get("fichier", x["nom"] + ".glb")).items():
                if piece in solides.get(x["nom"], ()):
                    points.append(cv.semer(t, 150_000, np.random.default_rng(1))[1])
    return np.concatenate(points) if points else np.empty((0, 3))


def chutes_des_modeles():
    """Chaque modèle habité, puis chaque terrasse à raccord avec ses escaliers."""
    out, solides = {}, solides_maillage()
    # L'escalier seul finit dans le vide par dessein : il n'est posé que contre un raccord, contrôlé avec son bâtiment.
    for nom in sorted(n for n in FICHES if domaine_de(n) == "hautepine" and n != ESCALIER):
        boites = list(FICHES[nom]["boites"])
        points = [maille(nom, solides)]
        if nom in RACCORDS:
            for (rx, rz), lacet, (nx, nz) in raccords_monde(nom, 0, 0, 0):
                co, si = math.cos(math.radians(lacet)), math.sin(math.radians(lacet))
                tour = np.array([[co, 0, si], [0, 1, 0], [-si, 0, co]])
                o = np.array([rx + 8 * nx, 0, rz + 8 * nz])
                boites += [(tour @ c + o, t, tour @ rot, g) for c, t, rot, g in fiche(ESCALIER)["boites"]]
                points.append(maille(ESCALIER, solides) @ tour.T + o)
        boites += [paroi(a, b) for a, b in GARDES.get(nom, [])]
        out[nom] = chutes(boites, maille=np.concatenate(points))
    return {n: c for n, c in out.items() if c}


def grands():
    """{modèle: triangles posés par niveau}, lus dans le lot des arbres."""
    t = {x["nom"]: x["triangles"] for x in json.loads((LOTS / "hautepine_arbres.json").read_text(encoding="utf-8"))}
    return {n: {"moyen": t[n + "_LOD1"], "loin": t[n + "_LOD2"]} for n in t if n + "_LOD1" in t}


def controler_lots(v):
    """Chaque modèle posé (bâtiment, intérieur, vantail, arbre) est dans un lot, et chaque GLB pas encore en ligne
    est dans un fichier à envoyer, à jour."""
    fautes, fiches, envois = [], {}, {}
    for f in sorted(LOTS.glob("hautepine_*.json")):
        if f.stem.endswith("_maillages"):
            for cle, sha in json.loads(f.read_text(encoding="utf-8")).items():
                envois[cle] = sha
                if imp.empreinte(imp.CARTE / cle) != sha:
                    fautes.append(f"{cle} a changé depuis {f.stem} : relancer hautepine_lots.py")
        else:
            fiches |= {x["nom"]: x for x in json.loads(f.read_text(encoding="utf-8"))}
    voulus = {q["nom"] for q in v.poses}
    for m, _, _, _, _, niveau in v.arbres:
        if m in FEUILLUS:
            continue  # ServerStorage.ArbresPetitesFeuilles, déjà dans la place
        voulus.add(m + ("_LOD1" if niveau == "moyen" else "_LOD2"))
    for nom in list(voulus):
        x = fiches.get(nom, {})
        voulus |= set(x.get("interieurs", [])) | {p["vantail"] for p in x.get("portes", [])}
    for nom in list(voulus):
        voulus |= {p["vantail"] for p in fiches.get(nom, {}).get("portes", [])}
    fautes += [f"posé mais dans aucun lot : {n}" for n in sorted(voulus - set(fiches))]
    empreintes = {s[:12] for s in envois.values()}
    fautes += [f"ni en ligne ni dans un fichier à envoyer : {n}" for n in sorted(voulus & set(fiches))
               if not fiches[n]["id"] and fiches[n]["empreinte"] not in empreintes]
    cles = [q["cle"] for q in v.poses]
    fautes += [f"clé en double : {c}" for c in sorted({c for c in cles if cles.count(c) > 1})]
    return fautes, len(voulus)


def triangles(v, poses, oeil, cap):
    """Vus d'un point : cône de 108°, entier sous 150 studs, lointain 1 jusqu'à 350, lointain 2 jusqu'à 768
    (supposé : Roblox choisit seul les niveaux d'un bâtiment) ; arbres selon leur niveau posé."""
    ux, uz = math.sin(math.radians(cap)), -math.cos(math.radians(cap))

    def vu(x, z, rayon):
        dx, dz = x - oeil[0], z - oeil[1]
        d = math.hypot(dx, dz)
        if d < rayon:
            return d
        if d > 768 or (dx * ux + dz * uz) < d * math.cos(math.radians(54)) - rayon:
            return None
        return d

    total = 0
    for p in poses:
        d = vu(p.x, p.z, 25)
        if d is not None:
            total += p.f["tris"][0 if d < 150 else 1 if d < 350 else 2] + (p.f["dedans"] if d < 90 else 0)
    ARBRE = {"moyen": 3200, "loin": 470}  # VegetationContinentData.triangles, feuillus
    GRAND = grands()
    for m, x, z, _, _, niveau in v.arbres:
        if vu(x, z, 10) is not None:
            total += GRAND.get(m, ARBRE)[niveau]
    return total


def controler(v, poses):
    fautes, avis = [], []
    batis = [p for p in poses if p.nom not in DECOR or p.nom == "vieux_chene_hautepine"]
    for k, p in enumerate(batis):
        for o in batis[k + 1:]:
            if math.dist((p.x, p.z), (o.x, o.z)) > 100 or ESCALIER in (p.nom, o.nom) and {p.nom, o.nom} & set(RACCORDS):
                continue
            if any(m.touche(n, -0.3) for m in p.murs for n in o.murs):
                fautes.append(f"murs mêlés : {p.q['cle']} / {o.q['cle']}")
            elif p.emprise.touche(o.emprise, -1.0):
                avis.append(f"débords qui se chevauchent : {p.q['cle']} / {o.q['cle']}")
    mob = mobilier()
    for p in poses:
        for e in p.portes:
            for o in poses:
                if o is not p and math.dist((p.x, p.z), (o.x, o.z)) < 90 and any(e.touche(m) for m in o.murs):
                    fautes.append(f"porte bouchée : {p.q['cle']} par {o.q['cle']}")
            for x, z, rayon in troncs(v):
                if e.touche(bm.Rect(x, z, 1, 0, rayon * 0.7, rayon * 0.7)):
                    fautes.append(f"porte bouchée : {p.q['cle']} par un arbre en ({x:.0f}, {z:.0f})")
        for nom, r in mob.items():
            if any(r.touche(m) for m in p.murs):
                fautes.append(f"meuble {nom} dans un mur de {p.q['cle']}")
        for nom, (x, z) in (GENS | OBJETS | CORRIGE).items():
            if any(m.touche(bm.Rect(x, z, 1, 0, 1, 1)) for m in p.murs):
                fautes.append(f"{nom} dans un mur de {p.q['cle']}")
        for x, z in BOIS_FIXES:
            if any(m.touche(bm.Rect(x, z, 1, 0, 2, 2)) for m in p.murs):
                fautes.append(f"bois fixe ({x}, {z}) dans {p.q['cle']}")
    for nom, (x, z) in (GENS | OBJETS | CORRIGE).items():
        if any(math.hypot(x - a, z - b) < r * 0.7 + 0.5 for a, b, r in troncs(v)):
            fautes.append(f"{nom} dans un tronc")
    for p in poses:
        a, b, c, d = p.f["emprise"]
        pts = [bm.monde(p.x, p.z, p.lacet, a + 2 + (b - a - 4) * i / 4, c + 2 + (d - c - 4) * j / 4)
               for i in range(5) for j in range(5)] if min(b - a, d - c) > 5 else [(p.x, p.z)]
        ecart = [v.hauteur(x, z) - p.y for x, z in pts]
        if p.nom not in DECOR and (max(ecart) > 1.5 or min(ecart) < -3.0):
            fautes.append(f"sol sous {p.q['cle']} : de {min(ecart):+.1f} à {max(ecart):+.1f}")
    # Chemins à pied.
    arrivee = (-1245.0, -10288.0)
    vu = marcher(v, poses, arrivee)
    halle = next(p for p in poses if p.nom == "halle_aux_bois")
    buts = {"halle aux bois (coffre)": SERVICES["coffre"], "Maëlis": GENS["Maëlis (poste)"],
            "passeuse": SERVICES["passeur"], "poste de garde": SERVICES["poste"]} | GENS | OBJETS | CORRIGE
    buts |= {f"porte {p.q['cle']}": d for p in batis for d in p.devant}
    for nom, (x, z) in buts.items():
        if not atteint(vu, x, z, 5 if nom in ("halle aux bois (coffre)", "passeuse", "poste de garde") else 3):
            fautes.append(f"pas accessible à pied : {nom} ({x:.0f}, {z:.0f})")
    # Repaires et bois.
    loin = max(math.dist((p.x, p.z), (-1000, -10750)) for p in poses)
    if loin >= 1700:
        fautes.append(f"la ville dépasse la zone sans repaires (1 700) : {loin:.0f}")
    return fautes, avis, vu, halle, loin


def dessiner(v, poses, vu):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    x0, x1, z0, z1 = CADRE
    i0, j0 = v.case(x0, z0)
    i1, j1 = v.case(x1, z1)
    couleurs = sylve.HP_COULEURS
    sol = v.sol[i0:i1, j0:j1]
    im = np.zeros((*sol.shape, 3))
    for n in set(sol.ravel()):
        im[sol == n] = couleurs.get(n, (150, 140, 120))
    gz, gx = np.gradient(v.H, sylve.PAS)
    ombre = np.clip(1 - 1.6 * gx - 1.6 * gz, 0.6, 1.3)[i0:i1, j0:j1, None]
    im = np.where(np.isnan(v.eau[i0:i1, j0:j1])[..., None], np.minimum(im * ombre * 1.25, 255), (62, 110, 128))
    f, ax = plt.subplots(figsize=(17, 14))
    ax.imshow(im.astype(np.uint8), extent=(x0, x1, z1, z0))
    for a in v.arbres:
        r = {"hautepine_grand_arbre_a": 14, "hautepine_grand_arbre_b": 12, "hautepine_grand_arbre_c": 11}.get(a[0], 6 * a[4])
        ax.add_patch(plt.Circle((a[1], a[2]), r, color="#1d3b1f" if a[0].startswith("hautepine") else "#35602c",
                                alpha=0.45, lw=0, zorder=2))
    for p in poses:
        couleur = ("#ff8c1a" if p.nom == ESCALIER else "#8a7a55" if p.nom in DECOR and p.nom != "vieux_chene_hautepine"
                   else "#2f5d2a" if p.nom == "vieux_chene_hautepine"
                   else "#7a4fa3" if not p.nom.startswith(("hautepine_maison", "hautepine_fumoir", "hautepine_remise"))
                   else "#8a3c2c")
        ax.add_patch(plt.Polygon(p.emprise.coins(), color=couleur, alpha=0.55, zorder=3, lw=0))
        for m in p.murs:
            ax.add_patch(plt.Polygon(m.coins(), color="#1d120c", zorder=4, lw=0))
        for e in p.portes:
            ax.add_patch(plt.Polygon(e.coins(), color="#00d0ff", zorder=5, lw=0))
        if not p.nom.startswith(("hautepine_maison", "hautepine_fumoir", "hautepine_remise")) and p.nom not in DECOR \
                and p.nom != ESCALIER or p.nom == "vieux_chene_hautepine":
            ax.text(p.x, p.z, p.nom.replace("_hautepine", "").replace("_", " "), ha="center", va="center", fontsize=8,
                    color="w", zorder=8, bbox=dict(boxstyle="round,pad=0.15", fc="#000000aa", lw=0))
    for nom, r in mobilier().items():
        ax.add_patch(plt.Polygon(r.coins(), color="#ffd400", zorder=6))
        ax.text(r.c[0], r.c[1] + 12, nom, ha="center", fontsize=7, zorder=8)
    for nom, (x, z) in (GENS | OBJETS | CORRIGE).items():
        ax.plot(x, z, "o", color="red", ms=4, zorder=7)
        ax.text(x + 4, z + 2, nom.split(" (")[0], fontsize=6.5, color="#700000", zorder=8)
    ax.plot(-1245, -10288, "*", color="yellow", ms=16, mec="black", zorder=9)
    ax.set_xlim(x0, x1)
    ax.set_ylim(z1, z0)
    ax.set_aspect("equal")
    ax.set_title("Hautépine, vue de dessus (nord en haut). Violet : lieux ; rouge sombre : maisons ; orange : escaliers des "
                 "terrasses ; bleu : devant les portes ; étoile : arrivée", fontsize=10)
    IMAGE.parent.mkdir(parents=True, exist_ok=True)
    f.savefig(IMAGE, dpi=110, bbox_inches="tight")


def paqueter(v, tampon):
    H, sol, niveau = v.H, v.sol.astype(str), v.eau
    noms = sorted(set(sol.ravel().tolist()))
    octets = np.zeros((*H.shape, 4), np.uint8)
    h = np.clip(np.round((H + 200) * 50), 0, 65535).astype(np.uint16)
    octets[..., 0], octets[..., 1] = h & 255, h >> 8
    octets[..., 2] = np.searchsorted(noms, sol)
    octets[..., 3] = np.where(np.isnan(niveau), 0, np.clip(np.round(np.nan_to_num(niveau) * 10), 0, 254) + 1)

    def couper(t):
        return [t[i:i + 150_000] for i in range(0, len(t), 150_000)]

    teintes = {f"{q['nom']}_{q['lot']}": q["couleurs"] for q in v.poses if q.get("couleurs")}
    lignes = []
    for q in sorted(v.poses, key=lambda q: ["Ponts", "Lieux", "Maisons", "Champs", "Decor", "Clotures"].index(q["rang"])):
        # Le Poseur donne l'origine à y - niveau_sol ; les hauteurs du plan sont des sols, sauf le pont (son origine).
        y = q["y"] + (fiche(q["nom"])["sol"] if q["nom"] == "pont_midi" else 0)
        lignes.append(f"{q['nom']} {q['x']:.2f} {q['z']:.2f} {q['lacet']:g} y={y:.2f} sol=garder cle={q['cle']}")
    donnees = {"poses": lignes, "teintes": teintes, "arbres": v.arbres,
               "gardes": gardes_monde([Pose(q) for q in v.poses])}
    DOSSIER.mkdir(parents=True, exist_ok=True)
    imp.ecrire(DOSSIER / "pose.json", json.dumps(donnees, ensure_ascii=False, separators=(",\n", ":")))
    relief = couper(base64.b64encode(octets.tobytes()).decode())
    texte = couper(json.dumps(donnees, ensure_ascii=False, separators=(",", ":")))
    paquet = {
        "source": (DOSSIER / "poser.luau").read_text(encoding="utf-8"),
        "terrain": {"info": json.dumps({"w": H.shape[1], "d": H.shape[0], "x0": float(v.x0), "z0": float(v.z0),
                                        "noms": noms, "morceaux": len(relief)}), "textes": relief},
        "poses": {"info": json.dumps({"morceaux": len(texte)}), "textes": texte}}
    j = tampon / "paquet.json"
    j.write_text(json.dumps(paquet), encoding="utf-8")
    PAQUET.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["lune", "run", str(R / "tools/carte/villes/cote_envoi.luau"), str(j), str(PAQUET)], check=True, cwd=R)
    return noms


def main():
    with tempfile.TemporaryDirectory() as t:
        tampon = pathlib.Path(t)
        v = construire(tampon)
        poses = [Pose(q) for q in v.poses]
        fautes, avis, vu, _, loin = controler(v, poses)
        manquants, modeles_poses = controler_lots(v)
        fautes += manquants
        for nom, c in chutes_des_modeles().items():
            fautes.append(f"plancher sans garde-corps, {nom} : "
                          + ", ".join(f"{l:.1f} studs à {h:.1f} de haut vers ({x:.0f}, {z:.0f})" for l, h, x, z, _ in c))
        vues = {"arrivée, vers le nord": ((-1245, -10300), 20), "Porte de la Sylve": ((-1180, -10420), 25),
                "place, vers le nord": ((-1020, -10730), 0), "place, vers l'est": ((-1040, -10780), 90),
                "place, vers l'ouest": ((-960, -10780), 270), "Allée, vers la tribune": ((-1100, -10820), 300)}
        tris = {n: triangles(v, poses, *q) for n, q in vues.items()}
        for n, k in tris.items():
            if k > PLAFOND:
                fautes.append(f"{k} triangles vus ({n}), plafond {PLAFOND}")
        dessiner(v, poses, vu)
        noms = paqueter(v, tampon)
        gardes = len(gardes_monde(poses))
    print(f"{modeles_poses} modèles différents à poser, tous cherchés dans les lots ; {gardes} garde-corps ajoutés")
    print(f"{len(v.poses)} poses dont {v.escaliers} escaliers ajoutés ({len(v.retires)} petits décors retirés) ; "
          f"{len(v.arbres)} arbres ({v.arbres_retires} retirés) ; plus loin du centre {loin:.0f} (repaires à 1 750 et plus)")
    print("triangles vus : " + " ; ".join(f"{n} {k}" for n, k in tris.items()))
    print(f"paquet {PAQUET.stat().st_size // 1024} Ko, matières {noms}")
    print(f"{len(avis)} avis" + "".join("\n  " + x for x in avis[:15]))
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes))
    return 1 if fautes else 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    raise SystemExit(main())
