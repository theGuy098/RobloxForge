"""Croquevase complète : reprend le plan d'Atelier, assied chaque maison sur le terrain figé (RIEN n'est creusé ni
remblayé), ajoute pontons, ponts, escaliers de porte et appuis, contrôle tout, dessine la vue de dessus et écrit la pose.

    python3 tools/carte/croquevase_ville.py        2 à 5 min ; demande lune, numpy, scipy, matplotlib

Sorties : docs/plans_villes/croquevase/{pose.json, poser.luau}, art/preview/carte/croquevase_plan.png.
Rien n'est vérifié dans Studio : le sol et les collisions sont calculés.
"""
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
import brechemoulin_ville as bm  # Rect, monde, rect_local, portes_de
import couverture as cv
import importer_modeles as imp

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/croquevase"
IMAGE = R / "art/preview/carte/croquevase_plan.png"
X0, X1, Z0, Z1 = 16400, 18800, 15800, 17500  # relevé du terrain figé, au pas de 4 ; grilles de travail au pas de 1
PLANCHER_MIN = 17.5  # 1 stud au-dessus de l'eau prévue par le plan (16,5) : reste juste si les canaux sont creusés un jour
PLAFOND = 500_000  # triangles vus d'un point de la ville
MAISONS_MIN = 250  # plan.json, fourchette_maisons
DOMAINES = {"souche_noyee": "reperes_b", "cabane_marais_pilotis": "cotes",
            "Arbre_saule_tetard_01": "arbres_a", "Arbre_saule_tetard_02": "arbres_a",
            "Arbre_saule_tetard_03": "arbres_a", "arbre_tordu_c": "terres_corrompues",
            "champi_cloche_geant": "fantastique", "croquevase_aulne_noye": "arbres_villes"}
# data/ServicesVilleData.croquevase (x, z) ; encombrements de data/MobilierServicesData.
SERVICES = {"coffre": (17614.0, 16726.0), "passeur": (17702.6, 16461.5), "poste": (17277.8, 16516.5)}
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-4.7, 4.7, -3.94, 2.42)}
CENTRE = (17250.0, 16600.0)
GENS = {"Mère Corvane (récit)": (17250.0, 16590.0), "Apothicaire Ysmé (récit)": (17280.0, 16620.0)}
ARBRE_RAYON = {"champi_cloche_geant": 3.0, "croquevase_aulne_noye": 2.0}  # sinon 1,6 : tronc au pied, à l'échelle 1


def domaine_de(nom):
    return DOMAINES.get(nom, "croquevase")


# ---------------------------------------------------------------------------------------- terrain
def relever():
    with tempfile.TemporaryDirectory() as t:
        f = pathlib.Path(t) / "r.json"
        subprocess.run(["lune", "run", str(R / "tools/carte/villes/cote_relief.luau"), "--",
                        *map(str, (X0, X1, Z0, Z1, f))], check=True, capture_output=True, cwd=R)
        r = json.loads(f.read_text())
    h = np.array(r["hauteurs"], float).reshape(r["d"], r["w"]) / 10
    e = np.array(r["eaux"], float).reshape(r["d"], r["w"]) / 10
    x, z = np.meshgrid(np.arange(X0, X1 + 1.0), np.arange(Z0, Z1 + 1.0))
    cases = [(z - Z0) / 4 - 0.5, (x - X0) / 4 - 0.5]
    sol = ndi.map_coordinates(h, cases, order=1, mode="nearest")
    eau = ndi.map_coordinates((e > h).astype(float), cases, order=1, mode="nearest") > 0.5
    return sol.astype(np.float32), eau


def ij(x, z):
    return (np.clip(np.rint(np.asarray(z) - Z0).astype(int), 0, Z1 - Z0),
            np.clip(np.rint(np.asarray(x) - X0).astype(int), 0, X1 - X0))


def cases_rect(r, marge=0.0):
    """Indices (j, i) des cases de 1 stud couvertes par un rectangle tourné."""
    rayon = math.hypot(r.a, r.b) + marge + 1
    xs = np.arange(math.floor(r.c[0] - rayon), math.ceil(r.c[0] + rayon) + 1)
    zs = np.arange(math.floor(r.c[1] - rayon), math.ceil(r.c[1] + rayon) + 1)
    x, z = np.meshgrid(xs, zs)
    dx, dz = x - r.c[0], z - r.c[1]
    d = (np.abs(dx * r.u[0] + dz * r.u[1]) <= r.a + marge) & (np.abs(dx * r.v[0] + dz * r.v[1]) <= r.b + marge)
    return ij(x[d], z[d])


# ---------------------------------------------------------------------------------------- modèles
FICHES = {}


def triangles_de(d, m, nom):
    tris = [0, 0, 0]
    base = m.get("fichier", nom + ".glb")
    for k, suffixe in enumerate(("", "_LOD1", "_LOD2")):
        f = imp.CARTE / d / base.replace(".glb", suffixe + ".glb")
        if f.exists():
            tris[k] = sum(p["triangles"] for p in imp.pieces_glb(f)[0].values())
        else:
            tris[k] = round(tris[0] * (0.3 if k == 1 else 0.05))
    return tris


def fiche(nom):
    if nom in FICHES:
        return FICHES[nom]
    d = domaine_de(nom)
    tous = {x["nom"]: x for x in imp.manifeste(d)["modeles"]}
    m = tous[nom]
    dedans = [tous[nom + "_interieur"]] if nom + "_interieur" in tous else []
    g = np.concatenate([t.reshape(-1, 3) for t in cv.triangles(imp.CARTE / d / m["fichier"]).values()])
    boites = [b for x in [m, *dedans] for b in imp.boites(d, x)]
    portes = []
    for q in bm.portes_de(m):
        p = q.get("position")
        if p:
            a = math.radians(q.get("rot_z", 0))
            portes.append((p[0], -p[1], math.sin(a), math.cos(a), p[2]))
    planchers = []
    for c, t, rot, genre in boites:
        e = np.abs(rot) @ (t / 2)
        if genre == "bloc" and -1.5 < c[1] + e[1] < 0.6 and e[0] * e[2] > 5:
            planchers.append((c - e, c + e))
    mn, mx = g.min(0), g.max(0)
    if planchers:
        a, b = np.min([q[0] for q in planchers], 0), np.max([q[1] for q in planchers], 0)
        plancher = (a[0], b[0], a[2], b[2])
    else:
        plancher = (mn[0] + 2, mx[0] - 2, mn[2] + 2, mx[2] - 2)
    # Pieux livrés : boîtes étroites qui descendent sous z = -4.
    pieux = []
    for c, t, rot, genre in boites:
        e = np.abs(rot) @ (t / 2)
        if c[1] - e[1] < -4 and e[0] * e[2] < 2:
            pieux.append((float(c[0]), float(c[2]), float(c[1] - e[1])))
    interieur = sum(sum(p["triangles"] for p in imp.pieces_glb(imp.CARTE / d / x["fichier"])[0].values()) for x in dedans)
    FICHES[nom] = {"emprise": (float(mn[0]), float(mx[0]), float(mn[2]), float(mx[2])), "bas": float(mn[1]),
                   "plancher": tuple(map(float, plancher)), "boites": boites, "portes": portes, "pieux": pieux,
                   "tris": triangles_de(d, m, nom), "dedans": interieur, "pieces": len(imp.pieces_glb(
                       imp.CARTE / d / m["fichier"])[0]), "points": m.get("points", [])}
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


def tourner(lacet):
    c, s = math.cos(math.radians(lacet)), math.sin(math.radians(lacet))
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


class Pose:
    def __init__(self, lot, x, z):
        self.lot, self.n, self.nom, self.x, self.z = lot, lot["n"], lot["nom"], x, z
        self.lacet = (lot["lacet"] + (180 if lot.get("avant_modele") == "-z" else 0)) % 360
        self.f = fiche(self.nom)
        self.emprise = bm.rect_local(x, z, self.lacet, *self.f["emprise"])
        self.plancher = bm.rect_local(x, z, self.lacet, *self.f["plancher"])
        self.y, self.escaliers, self.appuis, self.degagements, self.acces = 0.0, [], [], [], []

    def boites_monde(self):
        t = tourner(self.lacet)
        o = np.array([self.x, self.y, self.z])
        return [(t @ c + o, s, t @ rot, g) for c, s, rot, g in self.f["boites"]]


# ---------------------------------------------------------------------------------------- marche en 3D (fenêtre)
def bloc(cx, cy, cz, sx, sy, sz, lacet=0.0, pente=0.0):
    """Boîte du monde (centre, taille, rotation, genre) ; pente : montée le long de son axe +z, en radians."""
    c, s = math.cos(pente), math.sin(pente)
    return (np.array([cx, cy, cz]), np.array([sx, sy, sz]), tourner(lacet) @ np.array(
        [[1, 0, 0], [0, c, s], [0, -s, c]]), "bloc")


def marcher3d(boites, sol, x0, x1, z0, z1, departs, pas=0.6, parents=None):
    """Cases atteintes à pied (marche de 1,25 au plus, 4 studs sous plafond). Renvoie (gx, gz, {(j, i): [hauteurs]})."""
    gx, gz = np.arange(x0, x1, pas), np.arange(z0, z1, pas)
    X, Z = np.meshgrid(gx, gz)
    H = sol[ij(X, Z)] if sol is not None else np.zeros(X.shape)
    plein = [[[(-1e4, float(H[j, i]))] for i in range(len(gx))] for j in range(len(gz))]
    for c, t, rot, genre in boites:
        e = np.abs(rot) @ (t / 2)
        i0, i1 = np.searchsorted(gx, [c[0] - e[0], c[0] + e[0]])
        j0, j1 = np.searchsorted(gz, [c[2] - e[2], c[2] + e[2]])
        if i1 <= i0 or j1 <= j0:
            continue
        x, z = X[j0:j1, i0:i1], Z[j0:j1, i0:i1]
        bas, haut = np.full(x.shape, -1e9), np.full(x.shape, 1e9)
        dedans = np.ones(x.shape, bool)
        o = np.stack([x - c[0], np.full(x.shape, -c[1]), z - c[2]], -1) @ rot
        d = rot[1]
        for k in range(3):
            if abs(d[k]) < 1e-6:
                dedans &= np.abs(o[..., k]) <= t[k] / 2
            else:
                u, w = (-t[k] / 2 - o[..., k]) / d[k], (t[k] / 2 - o[..., k]) / d[k]
                bas, haut = np.maximum(bas, np.minimum(u, w)), np.minimum(haut, np.maximum(u, w))
        if genre == "rampe" and abs(d[1]) > 0.5:
            lz = o[..., 2] + d[2] * haut
            haut = np.minimum(haut, haut - t[1] / 2 + t[1] * np.clip(lz / t[2], -0.5, 0.5))
        for j, i in zip(*np.nonzero(dedans & (haut > bas))):
            plein[j0 + j][i0 + i].append((float(bas[j, i]), float(haut[j, i])))
    colonnes = {}

    def colonne(j, i):
        if (j, i) not in colonnes:
            fusion = []
            for u, w in sorted(plein[j][i]):
                if fusion and u <= fusion[-1][1] + 0.05:
                    fusion[-1][1] = max(fusion[-1][1], w)
                else:
                    fusion.append([u, w])
            colonnes[(j, i)] = fusion
        return colonnes[(j, i)]

    vu, file = {}, deque()
    for x, z in departs:
        i, j = int(np.clip(round((x - x0) / pas), 0, len(gx) - 1)), int(np.clip(round((z - z0) / pas), 0, len(gz) - 1))
        h = float(H[j, i])
        vu.setdefault((j, i), []).append(h)
        file.append((j, i, h))
    while file:
        j, i, h = file.popleft()
        for b, a in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if not (0 <= b < len(gz) and 0 <= a < len(gx)):
                continue
            f = colonne(b, a)
            hauts = [w for k, (_, w) in enumerate(f) if k + 1 == len(f) or f[k + 1][0] - w >= 4.0]
            monte = [w for w in hauts if h - 0.1 <= w <= h + 1.25]
            if monte:
                n = max(monte)
            elif any(u < h + 4.0 and w > h + 1.25 for u, w in f):
                continue
            else:
                bas = [w for w in hauts if w <= h + 1.25]
                if not bas:
                    continue
                n = max(bas)
            deja = vu.setdefault((b, a), [])
            if all(abs(n - q) > 0.3 for q in deja):
                deja.append(n)
                file.append((b, a, n))
                if parents is not None:
                    parents[(b, a, n)] = (j, i, h)
    return gx, gz, vu


def touche_point(res, x, y, z, rayon=1.8, dy=1.6):
    gx, gz, vu = res
    pas = gx[1] - gx[0]
    i, j = int(round((x - gx[0]) / pas)), int(round((z - gz[0]) / pas))
    k = int(rayon / pas)
    return any(abs(h - y) <= dy for b in range(j - k, j + k + 1) for a in range(i - k, i + k + 1)
               for h in vu.get((b, a), ()))


def dessus(boite, x, z):
    """Hauteur du dessus d'une boîte à la verticale de (x, z), ou None."""
    c, t, rot, genre = boite
    o = rot.T @ np.array([x - c[0], -c[1], z - c[2]])
    d = rot[1]
    bas, haut = -1e9, 1e9
    for k in range(3):
        if abs(d[k]) < 1e-6:
            if abs(o[k]) > t[k] / 2:
                return None
        else:
            u, w = sorted(((-t[k] / 2 - o[k]) / d[k], (t[k] / 2 - o[k]) / d[k]))
            bas, haut = max(bas, u), min(haut, w)
    if genre == "rampe" and abs(d[1]) > 0.5:
        lz = o[2] + d[2] * haut
        haut = min(haut, haut - t[1] / 2 + t[1] * max(-0.5, min(0.5, lz / t[2])))
    return haut if haut > bas else None


# ---------------------------------------------------------------------------------------- accès d'une maison
PIEDS = {}


def pied_livre(nom, porte):
    """Porte haute (maison sur pieux) : le modèle livre son escalier. Cherche, sol plat à z = 0, où il commence et de
    quel côté on y arrive. Renvoie (x, z, nx, nz) en repère du modèle, ou None."""
    if (nom, porte) not in PIEDS:
        f = fiche(nom)
        px, pz, nx, nz, ph = porte
        a, b, c, d = f["emprise"]
        x0, x1, z0, z1 = a - 6, b + 6, c - 6, d + 6
        parents = {}
        departs = [(x0 + 1, z0 + 1), (x1 - 1, z0 + 1), (x0 + 1, z1 - 1), (x1 - 1, z1 - 1)]
        gx, gz, vu = marcher3d(f["boites"], None, x0, x1, z0, z1, departs, parents=parents)
        i, j = int(round((px + 0.8 * nx - x0) / 0.6)), int(round((pz + 0.8 * nz - z0) / 0.6))
        buts = [(q, r, h) for q in range(j - 3, j + 4) for r in range(i - 3, i + 4)
                for h in vu.get((q, r), ()) if abs(h - ph) <= 1.6]
        PIEDS[(nom, porte)] = None
        # D'abord tout droit : un escalier dans l'axe de la porte descend jusqu'au sol.
        h, s, dernier, vide = ph, 0.0, 0.0, 0
        while s < 30 and vide < 3:
            s += 0.4
            tops = [w for w in (dessus(q, px + s * nx, pz + s * nz) for q in f["boites"])
                    if w is not None and h - 2.0 <= w <= h + 0.5]
            if tops:
                h, dernier, vide = max(tops), s, 0
            else:
                vide += 1
        if h <= 1.2 and buts:
            PIEDS[(nom, porte)] = (px + dernier * nx, pz + dernier * nz, float(nx), float(nz))
        elif buts:
            chaine = [buts[0]]
            while chaine[-1] in parents:
                chaine.append(parents[chaine[-1]])
            chaine.reverse()
            sol_ = [k for k, q in enumerate(chaine) if q[2] <= 0.3]
            if sol_ and sol_[-1] + 1 < len(chaine):
                k = sol_[-1]
                haut, bas = chaine[k + 1], chaine[max(k - 5, 0)]
                dx, dz = gx[bas[1]] - gx[haut[1]], gz[bas[0]] - gz[haut[0]]
                n = (math.copysign(1.0, dx), 0.0) if abs(dx) > abs(dz) else (0.0, math.copysign(1.0, dz))
                PIEDS[(nom, porte)] = (float(gx[chaine[k][1]]), float(gz[chaine[k][0]]), *n)
    return PIEDS[(nom, porte)]


def descendre(p, sol, x, z, ux, uz, h):
    """Marches de 1 stud depuis (x, z) à la hauteur h, jusqu'à 1,2 du sol. Renvoie leur nombre."""
    lacet = math.degrees(math.atan2(ux, uz))
    haut, k = h, 0
    while haut - float(sol[ij(x + (1.2 * k + 0.6) * ux, z + (1.2 * k + 0.6) * uz)]) > 1.2 and k < 24:
        k += 1
        haut -= 1.0
        cx, cz = x + (1.2 * k - 0.6) * ux, z + (1.2 * k - 0.6) * uz
        larg = bm.Rect(cx, cz, uz, -ux, 3.0, 0.65)
        bas = float(sol[cases_rect(larg)].min()) - 0.5
        p.escaliers.append((bloc(cx, (haut + bas) / 2, cz, 6.0, haut - bas, 1.3, lacet), larg))
    return k
def acces_de(p, sol, facade=(0.0, 1.0)):
    """Escaliers de porte et appuis d'une pose dont y est fixé. Renvoie un motif de refus, ou None."""
    f, boites = p.f, p.boites_monde()
    portes = f["portes"] or [(0.0, 0.0, *facade, 0.0)]  # abri ouvert : on entre par un côté
    p.facade = facade
    p.escaliers, p.appuis, p.degagements, p.acces = [], [], [], []
    for px, pz, nx, nz, pz_h in portes:
        h0, s, dernier = p.y + pz_h, 0.0, 0.0
        ox, oz = bm.monde(p.x, p.z, p.lacet, px, pz)
        ux, uz = bm.monde(0, 0, p.lacet, nx, nz)
        if pz_h > 1.0 and f["portes"]:
            q = pied_livre(p.nom, (px, pz, nx, nz, pz_h))
            if q is None:
                return "escalier livré introuvable"
            x, z = bm.monde(p.x, p.z, p.lacet, q[0], q[1])
            vx, vz = bm.monde(0, 0, p.lacet, q[2], q[3])
            k = descendre(p, sol, x, z, vx, vz, p.y)
            if k >= 24:
                return "escalier sans fin"
            p.degagements.append(bm.Rect(ox + 1.5 * ux, oz + 1.5 * uz, uz, -ux, 2.0, 1.0))
            p.acces.append({"porte": (ox, h0, oz), "normale": (ux, uz), "marches": k, "haute": True,
                            "pied": (x + (1.2 * k + 3) * vx, z + (1.2 * k + 3) * vz)})
            continue
        portee = max(f["emprise"][1] - f["emprise"][0], f["emprise"][3] - f["emprise"][2]) + 6
        vide = 0
        # Suit le plancher (ou l'escalier livré) devant la porte jusqu'à son bord.
        h = h0
        while s < portee and vide < 3:
            s += 0.4
            x, z = ox + s * ux, oz + s * uz
            tops = [w for w in (dessus(q, x, z) for q in boites) if w is not None]
            tops = [w for w in tops if h - 2.0 <= w <= h + 1.25]
            if tops:
                h, dernier, vide = max(tops), s, 0
            else:
                vide += 1
        x, z = ox + dernier * ux, oz + dernier * uz
        # Marches vers le bas, jusqu'au sol ou au ponton.
        k = descendre(p, sol, x, z, ux, uz, h)
        if k >= 24:
            return "escalier sans fin"
        pied = (x + (1.2 * k + 3) * ux, z + (1.2 * k + 3) * uz)
        # Terrain qui remonte devant la porte.
        for d in (0.6, 2.0, 3.5, 5.0, 6.5, 8.0):
            for l in (-1.6, 0, 1.6):
                if float(sol[ij(ox + d * ux + l * uz, oz + d * uz - l * ux)]) > h0 + 1.25:
                    return "le terrain ou un ponton bouche la porte"
        p.degagements.append(bm.Rect(ox + 4.5 * ux, oz + 4.5 * uz, uz, -ux, 2.0, 4.0))
        p.acces.append({"porte": (ox, h0, oz), "normale": (ux, uz), "pied": pied, "marches": k, "haute": False})
    # Appuis : sous les pieux trop courts, et socle sous les maisons sans pieux.
    for lx, lz, bas in f["pieux"]:
        x, z = bm.monde(p.x, p.z, p.lacet, lx, lz)
        g = float(sol[ij(x, z)])
        if p.y + bas > g + 0.1:
            p.appuis.append((bloc(x, (g - 1 + p.y + bas + 0.2) / 2, z, 1.2, p.y + bas + 0.2 - g + 1, 1.2, p.lacet),
                             "Pieu"))
    if not f["pieux"]:
        g = float(sol[cases_rect(p.plancher)].min())
        dessous = p.y + max(f["bas"], -1.0)
        if dessous > g + 0.1:
            a, b, c, d = f["plancher"]
            x, z = bm.monde(p.x, p.z, p.lacet, (a + b) / 2, (c + d) / 2)
            p.appuis.append((bloc(x, (g - 0.5 + dessous + 0.1) / 2, z, b - a - 1, dessous + 0.1 - g + 0.5, d - c - 1,
                                  p.lacet), "Socle"))
    return None


def verifier_marche(p, sol, voisines):
    """Chaque porte se rejoint à pied depuis l'extérieur (collisions livrées, escaliers ajoutés, sol)."""
    boites = p.boites_monde() + [b for b, _ in p.escaliers] + [b for b, _ in p.appuis]
    for o in voisines:
        boites += [b for b in o.boites_monde() if math.dist((b[0][0], b[0][2]), (p.x, p.z)) < 50]
    r = math.hypot(p.emprise.a, p.emprise.b) + max([a["marches"] for a in p.acces] + [0]) * 1.2 + 8
    cx, cz = p.emprise.c
    x0, x1, z0, z1 = cx - r, cx + r, cz - r, cz + r
    departs = [a["pied"] for a in p.acces]
    departs += [(x0 + 1, z0 + 1), (x1 - 1, z0 + 1), (x0 + 1, z1 - 1), (x1 - 1, z1 - 1)]
    res = marcher3d(boites, sol, x0, x1, z0, z1, departs)
    rates = []
    for a in p.acces:
        ox, h, oz = a["porte"]
        ux, uz = a["normale"]
        # Sur le seuil (0,8 stud devant le vantail). Abri ouvert : son milieu.
        but = (ox + 0.8 * ux, oz + 0.8 * uz) if p.f["portes"] else (ox, oz)
        if not touche_point(res, but[0], h, but[1], 1.8 if p.f["portes"] else 5.0):
            rates.append(a)
    return rates


def porte_bouchee(p):
    """4 x 8 studs libres devant chaque porte, dans les collisions du modèle lui-même."""
    out = []
    for a, r in zip(p.acces, p.degagements):
        if not p.f["portes"]:
            continue
        h = a["porte"][1]
        for c, t, rot, genre in p.boites_monde():
            e = np.abs(rot) @ (t / 2)
            if c[1] + e[1] > h + 1.6 and c[1] - e[1] < h + 5.0 and genre == "bloc" and abs(rot[1, 1]) > 0.99:
                q = rect_boite(0, 0, 0, (c, t, rot, genre))
                # Porte haute : le porche livré a son garde-corps à 3 studs, on passe sur le côté.
                loin, demi = (1.5, 0.9) if a["haute"] else (4.6, 3.4)
                devant = bm.Rect(a["porte"][0] + loin * a["normale"][0], a["porte"][2] + loin * a["normale"][1],
                                 a["normale"][1], -a["normale"][0], 2.0, demi)
                if devant.touche(q):
                    out.append((round(float(c[1] - e[1] - h), 1), round(float(c[1] + e[1] - h), 1)))
                    break
    return out


# ---------------------------------------------------------------------------------------- pontons
def densifier(pts, pas=2.0):
    out = [np.array(pts[0], float)]
    for a, b in zip(pts, pts[1:]):
        a, b = np.array(a, float), np.array(b, float)
        n = max(1, int(math.ceil(np.linalg.norm(b - a) / pas)))
        out += [a + (b - a) * k / n for k in range(1, n + 1)]
    return np.array(out)


def pontons(plan, terrain):
    """Tabliers des pontons et des ponts : hauteur commune sur une grille (pente 0,25 au plus). Renvoie
    (sol avec tabliers, pièces, masque des tabliers)."""
    lignes = {n: (r["axe"], r["largeur"], r["genre"]) for n, r in plan["rues"].items()
              if n.startswith(("Ponton", "Pont ", "Passage"))}
    masque = np.zeros(terrain.shape, bool)
    for axe, w, _ in lignes.values():
        for a, b in zip(axe, axe[1:]):
            a, b = np.array(a, float), np.array(b, float)
            u = b - a
            L = np.linalg.norm(u)
            if L < 0.1:
                continue
            u /= L
            masque[cases_rect(bm.Rect(*((a + b) / 2), u[0], u[1], L / 2 + w / 2 - 0.5, w / 2))] = True
    h = np.where(masque, np.maximum(terrain + 0.4, PLANCHER_MIN), -1e4)
    for _ in range(400):
        v = ndi.grey_dilation(h, footprint=ndi.generate_binary_structure(2, 1)) - 0.25
        n = np.where(masque, np.maximum(h, v), -1e4)
        if np.abs(n - h).max() < 0.01:
            break
        h = n
    sol = np.where(masque, h, terrain).astype(np.float32)
    pieces = []
    for nom, (axe, w, genre) in lignes.items():
        pts = densifier(axe)
        hauts = sol[ij(pts[:, 0], pts[:, 1])].astype(float)
        # Tronçons droits et de pente régulière, 12 studs au plus.
        k = 0
        while k < len(pts) - 1:
            j = k + 1
            while j + 1 < len(pts) and np.linalg.norm(pts[j + 1] - pts[k]) <= 12:
                u = pts[j + 1] - pts[k]
                m = pts[k:j + 2] - pts[k]
                ecart = np.abs(m[:, 0] * u[1] - m[:, 1] * u[0]).max() / np.linalg.norm(u)
                t = (m @ u) / (u @ u)
                if ecart > 0.4 or np.abs(hauts[k] + t * (hauts[j + 1] - hauts[k]) - hauts[k:j + 2]).max() > 0.25:
                    break
                j += 1
            a, b = pts[k], pts[j]
            d = b - a
            L = float(np.linalg.norm(d))
            dh = float(hauts[j] - hauts[k])
            lacet = math.degrees(math.atan2(d[0], d[1]))
            c = (a + b) / 2
            y = (hauts[k] + hauts[j]) / 2
            pieces.append(("Tablier", c[0], y - 0.4, c[1], w - 0.4, 0.8, math.hypot(L, dh) + 1.2, lacet,
                           -math.degrees(math.atan2(dh, L))))
            # Pieux sous le tablier quand il est haut.
            g = float(terrain[ij(c[0], c[1])])
            if y - g > 1.4:
                nx, nz = d[1] / L, -d[0] / L
                for s in (-1, 1):
                    px, pz = c[0] + s * (w / 2 - 0.8) * nx, c[1] + s * (w / 2 - 0.8) * nz
                    gp = float(terrain[ij(px, pz)])
                    pieces.append(("Pieu", px, (gp - 1 + y - 0.6) / 2, pz, 0.9, y - 0.6 - gp + 1, 0.9, lacet, 0.0))
            k = j
    return sol, pieces, masque, lignes


# ---------------------------------------------------------------------------------------- pose
def mobilier():
    r = {}
    for nom, (x, z) in SERVICES.items():
        lacet = math.degrees(math.atan2(CENTRE[0] - x, CENTRE[1] - z))
        r[nom] = (bm.rect_local(x, z, lacet, *EMPLACE[nom]), lacet)
        if nom == "coffre":
            mx, mz = bm.monde(x, z, lacet, 10, 0)
            r["marche"] = (bm.rect_local(mx, mz, lacet, *EMPLACE["marche"]), lacet)
    return r


def grille_rues(plan, forme):
    """Cases réservées à la marche : cœur des rues (largeur moins 2 pour les ruelles et les pontons)."""
    g = np.zeros(forme, bool)
    for n, r in plan["rues"].items():
        demi = r["largeur"] / 2 - (0.5 if r["genre"] in ("principale", "secondaire") else 1.0)
        for a, b in zip(r["axe"], r["axe"][1:]):
            a, b = np.array(a, float), np.array(b, float)
            u = b - a
            L = np.linalg.norm(u)
            if L > 0.1:
                u /= L
                g[cases_rect(bm.Rect(*((a + b) / 2), u[0], u[1], L / 2, demi))] = True
    return g


def emprise_souche(p, sol):
    """Cases prises par les racines et le tronc de la Souche, là où ils dépassent du sol."""
    masque = np.zeros(sol.shape, bool)
    t = tourner(p.lacet)
    for tri in cv.triangles(imp.CARTE / "reperes_b" / "souche_noyee.glb").values():
        v = (tri.reshape(-1, 3) @ t.T + np.array([p.x, p.y, p.z])).reshape(-1, 3, 3)
        lo, hi = v.min(1), v.max(1)
        for a, b in zip(lo, hi):
            j0, i0 = ij(a[0], a[2])
            j1, i1 = ij(b[0], b[2])
            g = sol[j0:j1 + 1, i0:i1 + 1]
            if a[1] < g.max() + 8 and b[1] > g.min() + 1.2:
                masque[j0:j1 + 1, i0:i1 + 1] = True
    return masque


FACADES = [(0.0, 1.0), (0.0, -1.0), (1.0, 0.0), (-1.0, 0.0)]


def placer(plan, sol, eau, rues, meubles):
    occupe = np.zeros(sol.shape, bool)
    poses, retirees, deplacees = [], [], []
    for r, _ in meubles.values():
        occupe[cases_rect(r, 2)] = True
    for x, z in GENS.values():
        occupe[cases_rect(bm.Rect(x, z, 1, 0, 2, 2))] = True
    lots = sorted(plan["lots"], key=lambda q: (q["nom"] != "souche_noyee", not q.get("service"), not q.get("unique"), q["n"]))
    offsets = sorted(((dx, dz) for dx in range(-40, 41, 2) for dz in range(-40, 41, 2) if dx * dx + dz * dz <= 1600),
                     key=lambda o: (o[0] ** 2 + o[1] ** 2, o))
    for lot in lots:
        if lot["nom"] == "souche_noyee":
            p = Pose(lot, lot["x"], lot["z"])
            disque = sol[cases_rect(bm.Rect(p.x, p.z, 1, 0, 40, 40))]
            p.y = round(float(np.median(disque)) - 1.0, 1)
            p.racines = emprise_souche(p, sol)
            occupe |= p.racines
            poses.append(p)
            continue
        rayon = 40 if lot.get("service") or lot.get("unique") else 20
        motifs, trouve = {}, None
        for dx, dz in offsets:
            if dx * dx + dz * dz > rayon * rayon:
                break
            p = Pose(lot, lot["x"] + dx, lot["z"] + dz)
            j, i = cases_rect(p.emprise)
            if occupe[j, i].any():
                motifs["chevauche"] = motifs.get("chevauche", 0) + 1
                continue
            j, i = cases_rect(p.plancher)
            if rues[j, i].any():
                motifs["sur une rue"] = motifs.get("sur une rue", 0) + 1
                continue
            if eau[j, i].any():
                motifs["dans le fleuve"] = 1
                continue
            if any(math.dist((o.x, o.z), (p.x, p.z)) < 90 and p.emprise.touche(o.emprise) for o in poses
                   if o.nom != "souche_noyee"):
                motifs["chevauche"] = motifs.get("chevauche", 0) + 1
                continue
            p.y = round(max(float(sol[j, i].max()) + 0.2, PLANCHER_MIN), 1)
            voisines = [o for o in poses if o.nom != "souche_noyee" and math.dist((o.x, o.z), (p.x, p.z)) < 70]
            for facade in ([(0.0, 1.0)] if p.f["portes"] else FACADES):
                motif = acces_de(p, sol, facade)
                if not motif and any(occupe[cases_rect(r)].any()
                                     for r in p.degagements + [r for _, r in p.escaliers]):
                    motif = "porte ou escalier contre un voisin"
                if not motif and lot["nom"] != "tour_aux_roseaux":
                    if porte_bouchee(p):
                        motif = "porte bouchée"
                    elif verifier_marche(p, sol, voisines):
                        motif = "porte pas atteinte à pied"
                if not motif:
                    break
            if motif:
                motifs[motif] = motifs.get(motif, 0) + 1
                if motif == "porte pas atteinte à pied" and motifs[motif] > 25:
                    break
                continue
            trouve = p
            break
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
    return poses, retirees, deplacees, occupe


def planter(plan, sol, eau, occupe, rues):
    arbres, total = [], 0
    for nom, liste in plan["arbres"].items():
        for x, z, lacet, ech in liste:
            total += 1
            r = bm.Rect(x, z, 1, 0, 2.5 * ech, 2.5 * ech)
            j, i = cases_rect(r, 1)
            if occupe[j, i].any() or rues[j, i].any() or eau[j, i].any():
                continue
            arbres.append((nom, float(x), float(z), lacet, ech, round(float(sol[j, i].min()) - 0.3, 1)))
    return arbres, total


def lumieres(plan, sol, occupe):
    pieces, gardees = [], 0
    for q in plan["points"]:
        if q["genre"] not in ("lumiere", "bol"):
            continue
        x, z = q["x"], q["z"]
        r = bm.Rect(x, z, 1, 0, 0.8, 0.8)
        if occupe[cases_rect(r)].any():
            continue
        gardees += 1
        g = float(sol[ij(x, z)])
        if q["genre"] == "bol":
            pieces.append(("Bol", x, g + 0.3, z, 1.6, 0.6, 1.6, 0.0, 0.0))
        else:
            pieces.append(("Pieu", x, g + 1.8, z, 0.6, 4.6, 0.6, 0.0, 0.0))
            pieces.append(("Lampe", x, g + 4.6, z, 1.2, 1.2, 1.2, 0.0, 0.0))
    return pieces, gardees


# ---------------------------------------------------------------------------------------- contrôles
def atteindre(sol, poses, arbres, meubles):
    """Toute la ville à pied, grille de 2 studs, depuis l'arrivée de la route de Braise."""
    s = sol[::2, ::2]
    libre = np.ones(s.shape, bool)

    def fermer(r):
        j, i = cases_rect(r, 0.2)
        d = (j % 2 == 0) & (i % 2 == 0)
        libre[j[d] // 2, i[d] // 2] = False

    for p in poses:
        if p.nom == "souche_noyee":
            libre &= ~p.racines[::2, ::2]
            continue
        for b in p.boites_monde():
            c, t, rot, genre = b
            h = float((np.abs(rot) @ (t / 2))[1])
            if genre == "bloc" and c[1] + h > p.y + 1.6 and c[1] - h < p.y + 4 and min(t[0], t[2]) < 8:
                fermer(rect_boite(0, 0, 0, b))
    for r, _ in meubles.values():
        fermer(r)
    for a in arbres:
        fermer(bm.Rect(a[1], a[2], 1, 0, 1.0 * a[4], 1.0 * a[4]))
    vu = np.zeros_like(libre)
    d = ((16400 - Z0) // 2, (17244 - X0) // 2)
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
    k = rayon // 2 + 1
    return bool(vu[max(j - k, 0):j + k + 1, max(i - k, 0):i + k + 1].any())


def vus(poses, arbres, oeil, cap):
    """Triangles vus d'un point : cône de 108°, entier sous 150 studs, LOD1 sous 350, LOD2 sous 768."""
    ux, uz = math.sin(math.radians(cap)), -math.cos(math.radians(cap))
    total = 0
    objets = [(p.x, p.z, math.hypot(p.emprise.a, p.emprise.b), p.f["tris"], p.f["dedans"]) for p in poses]
    objets += [(a[1], a[2], 8 * a[4], fiche(a[0])["tris"], 0) for a in arbres]
    for x, z, r, tris, dedans in objets:
        dx, dz = x - oeil[0], z - oeil[1]
        d = math.hypot(dx, dz)
        if d > r and (d > 768 or (dx * ux + dz * uz) < d * math.cos(math.radians(54)) - r):
            continue
        total += tris[0 if d < 150 else 1 if d < 350 else 2] + (dedans if d < 80 else 0)
    return total


VUES = {"arrivée par la Chaussée": (17300, 16494), "Levée aux Bols": (17590, 16660), "Rive Haute": (17240, 16300),
        "Faubourg d'en Face": (17000, 16780), "Îlots du nord": (17750, 16320), "Îlots du sud": (17850, 16860),
        "Miroir, au centre": (17880, 16650)}


def controler(plan, poses, retirees, arbres, sol, terrain, meubles, rues, lignes, eau):
    fautes = []
    maisons = len(poses)
    if maisons < MAISONS_MIN:
        fautes.append(f"{maisons} bâtiments, {MAISONS_MIN} au moins")
    for lot, motifs in retirees:
        if lot.get("service") or lot.get("unique"):
            fautes.append(f"service ou lieu sans place : {lot['nom']} {motifs}")
    batis = [p for p in poses if p.nom != "souche_noyee"]
    for k, p in enumerate(batis):
        for o in batis[k + 1:]:
            if math.dist((p.x, p.z), (o.x, o.z)) < 90 and p.emprise.touche(o.emprise):
                fautes.append(f"chevauchement : {p.n} {p.nom} / {o.n} {o.nom}")
        j, i = cases_rect(p.plancher)
        if (terrain[j, i] > p.y + 0.05).any():
            fautes.append(f"enfoncé : {p.n} {p.nom}")
        # Rien ne flotte : pieux, socle ou pied du modèle atteignent le sol.
        for lx, lz, bas in p.f["pieux"]:
            x, z = bm.monde(p.x, p.z, p.lacet, lx, lz)
            couvert = any(abs(a[0][0] - x) < 0.1 and abs(a[0][2] - z) < 0.1 for a, _ in p.appuis)
            if p.y + bas > float(terrain[ij(x, z)]) + 0.1 and not couvert:
                fautes.append(f"pieu dans le vide : {p.n} {p.nom}")
                break
        if not p.f["pieux"] and not p.appuis and p.y + max(p.f["bas"], -1.0) > float(terrain[j, i].min()) + 0.1:
            fautes.append(f"flotte : {p.n} {p.nom}")
        if rues[j, i].any():
            fautes.append(f"rue mordue par {p.n} {p.nom}")
        if p.nom != "tour_aux_roseaux":
            voisines = [o for o in batis if o is not p and math.dist((o.x, o.z), (p.x, p.z)) < 70]
            if verifier_marche(p, sol, voisines):
                fautes.append(f"porte pas atteinte à pied : {p.n} {p.nom}")
            if porte_bouchee(p):
                fautes.append(f"porte bouchée : {p.n} {p.nom}")
        for nom, (r, _) in meubles.items():
            if p.emprise.touche(r):
                fautes.append(f"repère {nom} dans {p.n} {p.nom}")
    fleuve = ndi.binary_dilation(eau, iterations=30)
    # Rues : pas de marche de plus de 1,2 le long de l'axe.
    for n, r in plan["rues"].items():
        pts = densifier(r["axe"], 1.0)
        h = sol[ij(pts[:, 0], pts[:, 1])]
        # Au-dessus du fleuve et de ses berges, c'est un pont figé de Studio qui porte la route : non relevé.
        sec = ~fleuve[ij(pts[:, 0], pts[:, 1])]
        pas = np.abs(np.diff(h))[sec[1:] & sec[:-1]]
        if len(pas) and pas.max() > 1.2:
            fautes.append(f"rue trop raide : {n} ({pas.max():.1f})")
    # Pontons au-dessus du sol et de l'eau prévue.
    for n, (axe, w, _) in lignes.items():
        pts = densifier(axe, 1.0)
        h = sol[ij(pts[:, 0], pts[:, 1])]
        if (h < PLANCHER_MIN - 0.05).any() or (h < terrain[ij(pts[:, 0], pts[:, 1])] - 0.05).any():
            fautes.append(f"ponton sous l'eau prévue ou sous le sol : {n}")
    vu = atteindre(sol, batis + [p for p in poses if p.nom == "souche_noyee"], arbres, meubles)
    for p in batis:
        if p.nom != "tour_aux_roseaux" and not any(proche(vu, *a["pied"]) for a in p.acces):
            fautes.append(f"coupé de la ville : {p.n} {p.nom}")
    for nom, (r, lacet) in meubles.items():
        x, z = r.c + 5 * np.array([math.sin(math.radians(lacet)), math.cos(math.radians(lacet))])
        if not proche(vu, x, z):
            fautes.append(f"repère pas atteint à pied : {nom}")
    for nom, (x, z) in GENS.items():
        if not proche(vu, x, z):
            fautes.append(f"personnage pas atteint à pied : {nom}")
    pires = {n: max(vus(poses, arbres, o, c) for c in range(0, 360, 45)) for n, o in VUES.items()}
    for n, t in pires.items():
        if t > PLAFOND:
            fautes.append(f"budget : {t} triangles vus ({n}), plafond {PLAFOND}")
    return fautes, pires


# ---------------------------------------------------------------------------------------- sorties
def dessiner(plan, poses, retirees, arbres, pieces, sol, terrain, masque, meubles):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(20, 14))
    ax.imshow(terrain, extent=(X0, X1, Z1, Z0), cmap="YlGn_r", vmin=8, vmax=60)
    x, z = np.arange(X0, X1 + 1, 4.0), np.arange(Z0, Z1 + 1, 4.0)
    ax.contour(x, z, terrain[::4, ::4], levels=[16.5], colors=["#2060c0"], linewidths=0.8, linestyles="dashed")
    for n, r in plan["rues"].items():
        if not n.startswith(("Ponton", "Pont ", "Passage")):
            a = np.array(r["axe"])
            ax.plot(a[:, 0], a[:, 1], color="#d8c7a0", lw=r["largeur"] * 0.32, solid_capstyle="round", zorder=1)
    ax.imshow(np.where(masque, 1.0, np.nan), extent=(X0, X1, Z1, Z0), cmap="copper", vmin=0, vmax=1.6, zorder=2)
    for p in poses:
        if p.nom == "souche_noyee":
            ax.imshow(np.where(p.racines, 1.0, np.nan), extent=(X0, X1, Z1, Z0), cmap="bone", vmin=0, vmax=3,
                      zorder=2)
            ax.text(p.x, p.z, "La Souche", color="w", ha="center", fontsize=11, zorder=8)
            continue
        service = p.lot.get("service") or p.lot.get("unique")
        ax.add_patch(plt.Polygon(p.emprise.coins(), color="#7a4fa3" if service else "#8a3c2c", zorder=4, lw=0))
        for _, r in p.escaliers:
            ax.add_patch(plt.Polygon(r.coins(), color="#f0e0a0", zorder=5, lw=0))
        for r in p.degagements:
            if p.f["portes"]:
                ax.add_patch(plt.Polygon(r.coins(), color="#00d0ff", zorder=5, lw=0, alpha=0.7))
        if service:
            ax.text(p.x, p.z, p.nom.replace("croquevase_", "").replace("_", " "), color="w", fontsize=8, ha="center",
                    zorder=8, bbox=dict(boxstyle="round,pad=0.15", fc="#000000bb", lw=0))
    for lot, _ in retirees:
        ax.plot(lot["x"], lot["z"], "x", color="red", ms=10, zorder=7)
    if arbres:
        ax.scatter([a[1] for a in arbres], [a[2] for a in arbres], s=14, c="#1f5b2a", zorder=3)
    lampes = [(q[1], q[3]) for q in pieces if q[0] == "Lampe"]
    ax.scatter(*zip(*lampes), s=8, c="#ff70b0", zorder=6)
    for nom, (r, _) in meubles.items():
        ax.add_patch(plt.Polygon(r.coins(), color="#ffd400", zorder=7))
        ax.text(r.c[0], r.c[1] - 8, nom, fontsize=9, ha="center", zorder=8, color="black",
                bbox=dict(boxstyle="round,pad=0.1", fc="#ffd400", lw=0))
    ax.set_xlim(16780, 18300)
    ax.set_ylim(17080, 16060)
    ax.set_aspect("equal")
    ax.set_title("Croquevase, vue de dessus calculée (nord en haut). Violet : services ; brun : maisons ; cuivre : "
                 "pontons ; bleu : devant les portes ; pointillé : eau prévue à 16,5 (non creusée) ; x : lot retiré")
    f.savefig(IMAGE, dpi=90, bbox_inches="tight")


LUAU = """-- Écrit par tools/carte/croquevase_ville.py : ne pas retoucher à la main. Aucun terrain modifié (sol=garder).
-- En Edit, après la Fabrique (bib = "ModelesCroquevase"). Relançable : remplace Workspace.Carte.Croquevase.
local function lire(t, f)
	for ligne in string.gmatch(t, "[^\\n]+") do
		f(string.split(ligne, " "))
	end
end
local Carte = workspace:FindFirstChild("Carte")
local vieux = Carte and Carte:FindFirstChild("Croquevase")
if vieux then
	vieux:Destroy()
end
local rapport = require(game.ServerStorage._Outils_carte.Poseur:Clone())({
	dossier = "Croquevase",
	bib = "ModelesCroquevase",
	poses = [[
@POSES@
	]],
})
local ville = workspace.Carte.Croquevase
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
-- Pontons, ponts, escaliers de porte, appuis, lampes et bols.
local STYLES = {
	Tablier = { Color3.fromRGB(92, 76, 56), Enum.Material.WoodPlanks },
	Marche = { Color3.fromRGB(104, 86, 62), Enum.Material.WoodPlanks },
	Pieu = { Color3.fromRGB(62, 52, 40), Enum.Material.Wood },
	Socle = { Color3.fromRGB(89, 90, 75), Enum.Material.Cobblestone },
	Lampe = { Color3.fromRGB(255, 160, 190), Enum.Material.Neon },
	Bol = { Color3.fromRGB(150, 112, 80), Enum.Material.Wood },
}
local ouvrages = dossier("Ouvrages")
lire([[
@PIECES@
]], function(v)
	local s = STYLES[v[1]]
	local n = {}
	for i = 2, 9 do
		n[i] = tonumber(v[i])
	end
	local cadre = CFrame.new(n[2], n[3], n[4]) * CFrame.Angles(0, math.rad(n[8]), 0)
		* CFrame.Angles(math.rad(n[9]), 0, 0)
	local p = piece(ouvrages, v[1], Vector3.new(n[5], n[6], n[7]), cadre, s[1], s[2])
	if v[1] == "Lampe" then
		p.CanCollide, p.CastShadow = false, false
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = s[1], 16, 1, p
	end
end)
-- Arbres : feuillage traversable, un seul tronc solide.
local bib, arbres = game.ServerStorage.ModelesCroquevase, dossier("Arbres")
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
-- Repères des services et des personnages : points invisibles, à lire par les services.
local reperes = dossier("Reperes")
lire([[
@REPERES@
]], function(v)
	local p = piece(reperes, v[1], Vector3.one,
		CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4])) * CFrame.Angles(0, math.rad(tonumber(v[5])), 0),
		Color3.new(1, 1, 0), Enum.Material.SmoothPlastic)
	p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
end)
for nom in absents do
	rapport ..= " ; arbre absent de la bibliothèque : " .. nom
end
return rapport
"""


def main():
    plan = json.loads((DOSSIER / "plan.json").read_text(encoding="utf-8"))
    terrain, eau = relever()
    sol, pieces, masque, lignes = pontons(plan, terrain)
    meubles = mobilier()
    rues = grille_rues(plan, sol.shape)
    poses, retirees, deplacees, occupe = placer(plan, sol, eau, rues, meubles)
    arbres, total_arbres = planter(plan, sol, eau, occupe | masque, rues)
    lampes, n_lampes = lumieres(plan, sol, occupe)
    pieces += lampes
    for p in poses:
        for b, _ in p.escaliers:
            pieces.append(("Marche", *b[0], *b[1], math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])), 0.0))
        for b, genre in p.appuis:
            pieces.append((genre, *b[0], *b[1], math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])), 0.0))
    fautes, pires = controler(plan, poses, retirees, arbres, sol, terrain, meubles, rues, lignes, eau)

    reperes = []
    for nom, (r, lacet) in meubles.items():
        x, z = (float(v) for v in r.c)
        reperes.append((nom, x, float(sol[ij(x, z)]), z, lacet))
    par_service = {p.lot.get("service"): p for p in poses if p.lot.get("service")}
    for s, p in par_service.items():
        a = p.acces[0]
        ox, h, oz = a["porte"]
        ux, uz = a["normale"]
        reperes.append((f"porte_{s}", ox + 3 * ux, h, oz + 3 * uz, math.degrees(math.atan2(ux, uz))))
    for nom, (x, z) in GENS.items():
        reperes.append((nom.split(" (")[0].replace(" ", "_"), x, float(sol[ij(x, z)]), z, 0.0))

    n3 = lambda v: f"{float(v):.2f}".rstrip("0").rstrip(".")
    l_poses = [f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.1f} sol=garder cle=lot_{p.n}" for p in poses]
    l_pieces = [" ".join([q[0], *map(n3, q[1:])]) for q in pieces]
    l_arbres = [f"{n} {x:.1f} {y:.1f} {z:.1f} {lac:g} {e:g} {ARBRE_RAYON.get(n, 1.6) * e:.2f}"
                for n, x, z, lac, e, y in arbres]
    l_reperes = [" ".join([r[0], *map(n3, r[1:])]) for r in reperes]
    texte = LUAU
    for cle, v in (("@POSES@", l_poses), ("@PIECES@", l_pieces), ("@ARBRES@", l_arbres), ("@REPERES@", l_reperes)):
        texte = texte.replace(cle, "\n".join(v))
    imp.ecrire(DOSSIER / "poser.luau", texte)
    imp.ecrire(DOSSIER / "pose.json", json.dumps(
        {"poses": l_poses, "pieces": l_pieces, "arbres": l_arbres, "reperes": l_reperes,
         "retires": [{"n": q["n"], "nom": q["nom"]} for q, _ in retirees]}, ensure_ascii=False, indent=0))
    dessiner(plan, poses, retirees, arbres, pieces, sol, terrain, masque, meubles)

    boites = sum(len(p.f["boites"]) for p in poses)
    maillages = sum(p.f["pieces"] for p in poses)
    print(f"{len(poses)} bâtiments posés sur {len(plan['lots'])} ; {len(deplacees)} déplacés "
          f"(au plus {max((d for _, d in deplacees), default=0):.0f} studs)")
    for lot, motifs in retirees:
        print(f"  retiré : {lot['n']} {lot['nom']} {motifs}")
    print(f"{len(arbres)} arbres sur {total_arbres} ; {n_lampes} lampes et bols")
    print(f"pièces : environ {maillages} maillages et {boites} boîtes de collision (bâtiments), "
          f"{len(pieces)} pièces ajoutées")
    print(f"escaliers : {sum(len(p.escaliers) for p in poses)} marches ; appuis : "
          f"{sum(len(p.appuis) for p in poses)}")
    print("triangles vus (pire cap) : " + " ; ".join(f"{n} {t}" for n, t in pires.items()))
    for nom, x, y, z, _ in reperes:
        print(f"repère {nom} : {{ {x:.1f}, {y:.1f}, {z:.1f} }}")
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes))
    return 1 if fautes else 0


if __name__ == "__main__":
    raise SystemExit(main())
