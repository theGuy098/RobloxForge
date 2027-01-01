"""Feuillancre complète : reprend le plan d'Atelier, monte troncs, planchers, passerelles (modèles étirés), rampes et
garde-corps sur le terrain figé (RIEN n'est creusé ni remblayé), assied les maisons du sol, place mobilier, lumières,
services et habitants, contrôle tout par calcul, dessine la vue de dessus et écrit la pose.

    python3 tools/carte/feuillancre_ville.py        3 à 8 min ; demande lune, numpy, scipy, shapely, matplotlib

Sorties : docs/plans_villes/feuillancre/{pose.json, poser.luau, ouvrages_N.luau}, art/preview/carte/flc_plan.png,
art/export/envoi/pose/flc_ville.rbxm (poser et ouvrages réunis, non suivi par git, refait ici).
Rien n'est vérifié dans Studio : le sol et les collisions sont calculés.
"""
import json
import math
import pathlib
import sys
from collections import deque

import numpy as np
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import croquevase_ville as cq  # terrain, fiches des modèles, boîtes, escaliers de porte : mêmes règles, sans le changer
import flc_lots

bm, imp = cq.bm, cq.imp
R = imp.RACINE
DOSSIER = R / "docs/plans_villes/feuillancre"
IMAGE = R / "art/preview/carte/flc_plan.png"
X0, X1, Z0, Z1 = 23948, 25348, -8952, -7400
cq.X0, cq.X1, cq.Z0, cq.Z1 = X0, X1, Z0, Z1
cq.domaine_de = lambda nom: "feuillancre"
flc_lots.preparer_manifeste()
ij, cases_rect, bloc = cq.ij, cq.cases_rect, cq.bloc
PLAFOND = 500_000
GARDE = 5.0  # hauteur des garde-corps (plan.md, Ouvrages)
MUR = 1.6  # garde-corps invisibles : plus épais que la diagonale de la grille de calcul (1,41)
EP = 1.5  # épaisseur des dalles de plancher
APPENTIS = ["feuillancre_appentis", "feuillancre_appentis_cordes", "feuillancre_appentis_paniers"]
# data/ServicesVilleData.feuillancre : repères posés au sol tant que la ville n'était pas bâtie.
ANCIENS = {"coffre": (24785.2, -8281.1), "passeur": (24913.4, -7788.1), "poste": (25067.3, -8090.0)}
# server/histoire/Chapitre7 : Ombeline (personnage) et le dessin.
RECIT = {"feuillancre_encriere": (24700.0, -8260.0), "dessin_d_ombeline": (24712.0, -8268.0)}
EMPLACE = {"coffre": (-4, 4, -2.25, 2.1), "passeur": (-5.05, 5.04, -2.25, 2.3), "poste": (-2.74, 3.65, -2.78, 2.68),
           "marche": (-4.7, 4.7, -3.94, 2.42)}  # encombrements de data/MobilierServicesData


DEBUG = {}  # pour fouiller un résultat depuis un autre script


def n3(v):
    return f"{float(v):.2f}".rstrip("0").rstrip(".")


# ---------------------------------------------------------------------------------------- planchers et chemins
def lire_planchers(plan):
    trou = Polygon(plan["vides"][0]["forme"])
    out = []
    for q in plan["planchers"]:
        g = Polygon(q["forme"]).buffer(0)
        if q["nom"] == "La Corolle":
            g = g.difference(trou)
        out.append({"nom": q["nom"], "y": float(q["y"]), "g": g})
    return out


def dalles(planchers):
    """Lames de 3 studs le long de x : la découpe suit le bord du plancher à 1,5 stud près."""
    pieces = []
    for p in planchers:
        a, b, c, d = p["g"].bounds
        z = b + 1.5
        while z - 1.5 < d:
            coupe = p["g"].intersection(box(a - 2, z - 1.5, c + 2, z + 1.5))  # la lame couvre tout le plancher
            for s in getattr(coupe, "geoms", [coupe]):
                if s.is_empty or s.area < 0.5:
                    continue
                x0, _, x1, _ = s.bounds
                pieces.append(("Lame", (x0 + x1) / 2, p["y"] - EP / 2, z, x1 - x0, EP, 3.02, 0.0, 0.0))
            z += 3.0
    return pieces


def niveau_en(planchers, x, z, y=None, marge=0.0):
    pt = Point(x, z)
    for p in planchers:
        if (p["g"].buffer(marge) if marge else p["g"]).contains(pt) and (y is None or abs(p["y"] - y) < 6):
            return p
    return None


def profil(axe, hauteurs, planchers, sol, rampe):
    """Points tous les studs : à plat sur les planchers (à leur hauteur), pente régulière entre deux.
    Renvoie (points (n, 2), hauteurs, dans_un_plancher)."""
    pts = cq.densifier(axe, 1.0)
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    nom = [None] * len(pts)
    h = np.full(len(pts), np.nan)
    bout = [hauteurs[0], hauteurs[-1]]
    for k, (x, z) in enumerate(pts):
        # Un chemin ne se colle qu'au plancher de ses deux bouts : il peut passer au-dessus d'un autre.
        for e, p in ((e, niveau_en(planchers, x, z, bout[e], marge=-0.5)) for e in (0, 1)):
            if p and (e == 1 or not rampe) and abs(p["y"] - bout[e]) < 2.5:
                nom[k], h[k] = p["nom"], p["y"]
    if rampe:
        h[0], nom[0] = float(sol[ij(*pts[0])]), None
    for e in (0, -1):
        if np.isnan(h[e]):
            h[e] = bout[e]
    connu = ~np.isnan(h)
    return pts, np.interp(L, L[connu], h[connu]), [n is not None for n in nom]


def segments(pts, h, dedans, maxi=32.0, ecart=0.35):
    """Tronçons droits et de pente régulière hors des planchers (un stud mordu de chaque côté)."""
    libres = [k for k in range(len(pts)) if not dedans[k]]
    runs = []
    for k in libres:
        if runs and k == runs[-1][1] + 1:
            runs[-1][1] = k
        else:
            runs.append([k, k])
    out = []
    for a, b in runs:
        a, b = max(a - 1, 0), min(b + 1, len(pts) - 1)
        k = a
        while k < b:
            j = k + 1
            while j < b and np.linalg.norm(pts[j + 1] - pts[k]) <= maxi:
                u = pts[j + 1] - pts[k]
                m = pts[k:j + 2] - pts[k]
                t = (m @ u) / (u @ u)
                if (np.abs(m[:, 0] * u[1] - m[:, 1] * u[0]).max() / np.linalg.norm(u) > ecart
                        or np.abs(h[k] + t * (h[j + 1] - h[k]) - h[k:j + 2]).max() > 0.3):
                    break
                j += 1
            out.append((pts[k], pts[j], float(h[k]), float(h[j])))
            k = j
    return out


def ajuster_planchers(planchers, poses, notes):
    """Deux retouches au plan : un plancher prolongé sous toute maison qui en sort, et le plancher du bas rogné là où
    celui du haut passe à moins de 8 studs (on s'y cognerait)."""
    for p in poses:
        if not p.haut or p.lot.get("tronc"):
            continue
        sur = Polygon(p.plancher.coins())
        cand = [q for q in planchers if abs(q["y"] - p.y) < 0.6]
        q = min(cand, key=lambda q: q["g"].distance(sur)) if cand else None
        if q is None:
            continue
        if sur.difference(q["g"].buffer(0.8)).area / sur.area > 0.08:
            c = q["g"].representative_point()
            lien = LineString([(p.x, p.z), (c.x, c.y)]).buffer(7)
            q["g"] = unary_union([q["g"], Polygon(p.emprise.coins()).buffer(4.5), lien]).buffer(3).buffer(-3)
            notes.append(f"plancher prolongé : {q['nom']} porte maintenant {p.nom} (lot {p.n})")
        p.plancher_de = q
    for a in planchers:
        for b in planchers:
            if 0.1 < a["y"] - b["y"] < 8 and a["g"].intersection(b["g"]).area > 0.5:
                notes.append(f"plancher rogné : {b['nom']} ({b['y']:g}) sous {a['nom']} ({a['y']:g})")
                g = b["g"].difference(a["g"].buffer(0.8))
                b["g"] = max(getattr(g, "geoms", [g]), key=lambda q: q.area)


# ---------------------------------------------------------------------------------------- boîtes
def incline(cx, cy, cz, sx, sy, sz, lacet, montee):
    """Boîte inclinée ; montee > 0 : le bout +z local est plus haut."""
    return bloc(cx, cy, cz, sx, sy, sz, lacet, montee)


def ligne_piece(genre, b, lacet, montee):
    c, t = b[0], b[1]
    return (genre, c[0], c[1], c[2], t[0], t[1], t[2], lacet, -math.degrees(montee))


def passerelle(nom_rue, larg, a, b, ha, hb, boites, modules):
    """Un module de passerelle étiré entre a et b ; ses boîtes de collision suivent."""
    d = b - a
    plat = float(np.linalg.norm(d))
    montee = math.atan2(hb - ha, plat)
    L = math.hypot(plat, hb - ha)
    lacet = math.degrees(math.atan2(d[0], d[1]))
    nom = "feuillancre_passerelle_6" if larg <= 6 else "feuillancre_passerelle_18"
    kx, kz = larg / (6 if larg <= 6 else 18), (L + 0.4) / 32.0
    rot = cq.tourner(lacet) @ np.array([[1, 0, 0], [0, math.cos(montee), math.sin(montee)],
                                        [0, -math.sin(montee), math.cos(montee)]])
    c = np.array([(a[0] + b[0]) / 2, (ha + hb) / 2, (a[1] + b[1]) / 2])
    origine = c - rot @ np.array([0, 4.0, 0])  # le dessus du tablier est à 4 au-dessus de l'origine du module
    modules.append((nom, *origine, lacet, -math.degrees(montee), kx, kz))
    for bc, bt, brot, genre in cq.fiche(nom)["boites"]:
        etire = np.array([kx, 1.0, kz])
        taille = bt * (np.abs(brot).T @ etire)
        # Pour le calcul seulement : un garde-corps de 0,5 passerait entre deux points de la grille de 1.
        boites.append((origine + rot @ (bc * etire), np.maximum(taille, MUR), rot @ brot, genre))
    return montee


def joints(chemins):
    """Aux coudes, deux tronçons droits laissent un coin vide du côté extérieur : une plaque le bouche, juste sous le
    dessus des tabliers (rien ne scintille)."""
    pieces = []
    for c in (c for c in chemins if c["genre"] != "sentier"):
        # Arrivée de biais sur un plancher : une plaque bouche le coin entre le bout du tronçon et le bord.
        for k in range(1, len(c["pts"]) - 1):
            if c["dedans"][k] != c["dedans"][k - 1] or c["dedans"][k] != c["dedans"][k + 1]:
                if c["dedans"][k]:
                    u = c["pts"][k + 1] - c["pts"][k - 1]
                    x, z = c["pts"][k]
                    pieces.append(("Lame", x, float(c["h"][k]) - 0.37, z, c["larg"] - 0.3, 0.7, c["larg"] + 1.0,
                                   math.degrees(math.atan2(u[0], u[1])), 0.0))
        maxi = (10.0, 0.25) if c["genre"] == "rampe" else (32.0, 0.35)
        segs = segments(c["pts"], c["h"], c["dedans"], *maxi)
        for (a, b, ha, hb), (a2, b2, _, _) in zip(segs, segs[1:]):
            if np.linalg.norm(a2 - b) > 0.5:
                continue
            u, v = (b - a) / np.linalg.norm(b - a), (b2 - a2) / np.linalg.norm(b2 - a2)
            coude = math.acos(float(np.clip(u @ v, -1, 1)))
            if coude < 0.02:
                continue
            m = u + v
            lacet = math.degrees(math.atan2(m[0], m[1]))
            long = min(c["larg"] * math.tan(coude / 2) + 1.2, 6.0)
            pieces.append(("Lame", b[0], hb - 0.37, b[1], c["larg"] - 0.3, 0.7, long, lacet, 0.0))
    return pieces


def couloirs_de(chemins, y, rab=0.5):
    """Bandes des chemins qui touchent un plancher à la hauteur y : les garde-corps s'y ouvrent."""
    out = []
    for c in chemins:
        m = np.abs(c["h"] - y) < 1.6
        k = 0
        while k < len(m):
            if not m[k]:
                k += 1
                continue
            j = k
            while j + 1 < len(m) and m[j + 1]:
                j += 1
            if j > k:
                out.append(LineString(c["pts"][k:j + 1]).buffer(c["larg"] / 2 - rab, cap_style=2))
            k = j + 1
    return unary_union(out) if out else None


def garde_corps(planchers, chemins):
    boites, pieces = [], []
    for p in planchers:
        g = p["g"].simplify(0.6)
        ouvert = couloirs_de(chemins, p["y"])
        for poly in getattr(g, "geoms", [g]):
            for anneau in (poly.exterior, *poly.interiors):
                bord = LineString(anneau.coords)
                if ouvert is not None:
                    bord = bord.difference(ouvert)
                for s in getattr(bord, "geoms", [bord]):
                    pts = list(s.coords)
                    for a, b in zip(pts, pts[1:]):
                        a, b = np.array(a), np.array(b)
                        L = float(np.linalg.norm(b - a))
                        if L < 0.4:
                            continue
                        lacet = math.degrees(math.atan2(*(b - a)))
                        m = (a + b) / 2
                        mur = bloc(m[0], p["y"] + GARDE / 2 - 0.2, m[1], MUR, GARDE + 0.4, L + 0.4, lacet)
                        boites.append(mur)
                        pieces.append(ligne_piece("Garde", mur, lacet, 0))
                        pieces.append(("Main", m[0], p["y"] + 3.6, m[1], 0.5, 0.5, L + 0.4, lacet, 0.0))
                        pieces.append(("Potelet", a[0], p["y"] + 1.8, a[1], 0.7, 3.8, 0.7, lacet, 0.0))
    return boites, pieces


def gardes_chemins(chemins, planchers, sol):
    """Garde-corps continus des deux côtés de chaque passerelle et rampe, sans trou aux coudes : un mur invisible (les
    modules montrent déjà leurs cordes), plus une lisse sur les rampes. Ouvert sur les planchers et aux croisements."""
    boites, pieces = [], []
    for c in chemins:
        pts, h, w = c["pts"], c["h"], c["larg"]
        autres = [o for o in chemins if o is not c]
        t = np.gradient(pts, axis=0)
        t /= np.maximum(np.linalg.norm(t, axis=1), 1e-9)[:, None]
        for s in (-1, 1):
            q = pts + s * np.stack([t[:, 1], -t[:, 0]], 1) * (w / 2 + 0.3)
            garde = []
            for k, (x, z) in enumerate(q):
                ouvert = niveau_en(planchers, x, z, h[k], -0.3) or h[k] - float(sol[ij(x, z)]) <= 2.0 or any(
                    np.any((np.linalg.norm(o["pts"] - (x, z), axis=1) < o["larg"] / 2 - 0.3) & (np.abs(o["h"] - h[k]) < 3))
                    for o in autres)
                garde.append(not ouvert)
            k = 0
            while k < len(q) - 1:
                if not (garde[k] or garde[k + 1]):
                    k += 1
                    continue
                j = k + 1
                while j + 1 < len(q) and garde[j] and j - k < 12:
                    u = q[j + 1] - q[k]
                    m = q[k:j + 2] - q[k]
                    f = (m @ u) / max(u @ u, 1e-9)
                    if (np.abs(m[:, 0] * u[1] - m[:, 1] * u[0]).max() / max(np.linalg.norm(u), 1e-9) > 0.2
                            or np.abs(h[k] + f * (h[j + 1] - h[k]) - h[k:j + 2]).max() > 0.25):
                        break
                    j += 1
                d = q[j] - q[k]
                plat = float(np.linalg.norm(d))
                if plat > 0.05:
                    montee, L = math.atan2(h[j] - h[k], plat), math.hypot(plat, h[j] - h[k])
                    lacet = math.degrees(math.atan2(d[0], d[1]))
                    m, y = (q[k] + q[j]) / 2, float(h[k] + h[j]) / 2
                    mur = incline(m[0], y + GARDE / 2 - 0.3, m[1], MUR, GARDE, L + 0.9, lacet, montee)
                    boites.append(mur)
                    pieces.append(ligne_piece("Garde", mur, lacet, montee))
                    if c["genre"] == "rampe":
                        pieces.append(ligne_piece("Main", incline(m[0], y + 3.6, m[1], 0.6, 0.6, L + 0.5, lacet, montee),
                                                  lacet, montee))
                k = j
    return boites, pieces


def rampes(chemins, planchers, sol):
    boites, pieces = [], []
    for c in (c for c in chemins if c["genre"] == "rampe"):
        pts, h, w = c["pts"], c["h"], c["larg"]
        for a, b, ha, hb in segments(pts, h, c["dedans"], maxi=10.0, ecart=0.25):
            d = b - a
            plat = float(np.linalg.norm(d))
            montee, L = math.atan2(hb - ha, plat), math.hypot(plat, hb - ha)
            lacet = math.degrees(math.atan2(d[0], d[1]))
            m = (a + b) / 2
            y = (ha + hb) / 2
            # Épaisseur sous le dessus : la boîte tourne autour de son centre, placé sous la ligne de marche.
            n = np.array([-d[0] / plat * math.sin(montee), math.cos(montee), -d[1] / plat * math.sin(montee)])
            cc = np.array([m[0], y, m[1]]) - 0.5 * n
            dalle = incline(*cc, w, 1.0, L + 0.5, lacet, montee)
            boites.append(dalle)
            pieces.append(ligne_piece("Rampe", dalle, lacet, montee))
        # Le tronc abattu ou la racine sous la rampe (décor, sous les dalles).
        if c["nom"] != "La Vrille":
            for a, b, ha, hb in segments(pts, h, c["dedans"], maxi=24.0, ecart=1.5):
                d = b - a
                plat = float(np.linalg.norm(d))
                montee, L = math.atan2(hb - ha, plat), math.hypot(plat, hb - ha)
                lacet = math.degrees(math.atan2(d[0], d[1]))
                m, dia = (a + b) / 2, w * 0.55
                pieces.append(("Tronc", m[0], (ha + hb) / 2 - 1.2 - dia / 2, m[1], dia, dia, L + 2, lacet,
                               -math.degrees(montee)))
    return boites, pieces


# ---------------------------------------------------------------------------------------- marche dans toute la ville
def marcher_ville(boites, sol, depart, pas=1.0):
    """Toute la ville à pied (marche de 1,25 au plus, 4 studs sous plafond, grille de 1). Renvoie (états atteints,
    bords d'où l'on tombe de plus de 6 studs depuis une hauteur de 8 studs au-dessus du sol)."""
    gx, gz = np.arange(X0, X1 + 0.1, pas), np.arange(Z0, Z1 + 0.1, pas)
    nz, nx = len(gz), len(gx)
    plein = {}
    for c, t, rot, genre in boites:
        e = np.abs(rot) @ (t / 2)
        i0, i1 = np.searchsorted(gx, [c[0] - e[0], c[0] + e[0]])
        j0, j1 = np.searchsorted(gz, [c[2] - e[2], c[2] + e[2]])
        if i1 <= i0 or j1 <= j0:
            continue
        x, z = np.meshgrid(gx[i0:i1], gz[j0:j1])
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
            plein.setdefault((j0 + int(j)) * nx + i0 + int(i), []).append((float(bas[j, i]), float(haut[j, i])))
    H = sol[ij(*np.meshgrid(gx, gz))].astype(float).ravel()
    cache = {}

    def colonne(k):
        f = cache.get(k)
        if f is None:
            g = float(H[k])
            f = [[-1e4, g]]
            for u, w in sorted(plein.get(k, ())):
                if u <= f[-1][1] + 0.05:
                    f[-1][1] = max(f[-1][1], w)
                else:
                    f.append([u, w])
            hauts = [w for q, (_, w) in enumerate(f) if q + 1 == len(f) or f[q + 1][0] - w >= 4.0]
            f = cache[k] = (f, hauts)
        return f

    k0 = int(round((depart[1] - Z0) / pas)) * nx + int(round((depart[0] - X0) / pas))
    vu = {k0: [float(H[k0])]}
    file = deque([(k0, float(H[k0]))])
    chutes = []
    while file:
        k, h = file.popleft()
        j, i = divmod(k, nx)
        for b, a in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if not (0 <= b < nz and 0 <= a < nx):
                continue
            m = b * nx + a
            f, hauts = colonne(m)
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
                if any(w > n + 0.05 for _, w in f if w <= h + 1.25):
                    continue  # un sol sans hauteur sous plafond : on s'y cogne, on ne passe pas au travers
            if h - n > 6 and h - float(H[k]) > 8:
                chutes.append((float(gx[i]), h, float(gz[j]), float(gx[a]), float(n), float(gz[b])))
            deja = vu.setdefault(m, [])
            if all(abs(n - q) > 0.3 for q in deja):
                deja.append(n)
                file.append((m, n))
    return (gx, gz, vu, nx, pas), chutes


def hauteurs_en(res, x, z, rayon):
    """(distance, hauteur, x, z) atteints à moins de `rayon` de (x, z)."""
    gx, gz, vu, nx, pas = res
    i, j = int(round((x - X0) / pas)), int(round((z - Z0) / pas))
    r = int(rayon / pas) + 1
    for b in range(max(j - r, 0), min(j + r + 1, len(gz))):
        for a in range(max(i - r, 0), min(i + r + 1, len(gx))):
            d = math.hypot(gx[a] - x, gz[b] - z)
            if d <= rayon:
                for h in vu.get(b * nx + a, ()):
                    yield d, h, float(gx[a]), float(gz[b])


def atteint(res, x, y, z, rayon=2.0, dy=1.6):
    return any(abs(h - y) <= dy for _, h, _, _ in hauteurs_en(res, x, z, rayon))


def libre_autour(boites, x, y, z, rayon):
    """Aucune boîte à moins de `rayon` en plan entre y + 0,6 et y + 5."""
    disque = [(x, z)] + [(x + r * math.sin(a), z + r * math.cos(a)) for r in (rayon / 2, rayon)
                         for a in np.linspace(0, 2 * math.pi, 12, endpoint=False)]
    proches = [b for b in boites if abs(b[0][0] - x) < np.linalg.norm(b[1]) / 2 + rayon + 1
               and abs(b[0][2] - z) < np.linalg.norm(b[1]) / 2 + rayon + 1]
    for c, t, rot, _ in proches:
        for px, pz in disque:
            for py in (y + 0.8, y + 2.5, y + 4.5):
                if np.all(np.abs((np.array([px, py, pz]) - c) @ rot) <= t / 2):
                    return False
    return True


def place_libre(res, boites, x, z, y, rayon, loin=60.0, dy=1.0, interdits=()):
    """Le point à pied, libre sur `rayon` studs, le plus proche de (x, z) à la hauteur y (None : n'importe laquelle)."""
    cand = sorted(hauteurs_en(res, x, z, loin), key=lambda q: (abs(q[1] - y) > dy if y is not None else False, q[0]))
    for d, h, px, pz in cand:
        if (y is None or abs(h - y) <= dy) and libre_autour(boites, px, h, pz, rayon) and not any(
                abs(hd - h) < 4 and zone.distance(Point(px, pz)) < rayon for zone, hd in interdits):
            return px, h, pz, d
    return None


# ---------------------------------------------------------------------------------------- pose
class Bati(cq.Pose):
    def __init__(self, lot, nom):
        lot = dict(lot, nom=nom)
        super().__init__(lot, lot["x"], lot["z"])


def poser_batiments(plan, planchers, sol):
    poses, troncs, consoles = [], [], []
    n_app = 0
    for lot in plan["lots"]:
        nom = lot["nom"]
        if nom == "feuillancre_appentis":
            nom, n_app = APPENTIS[n_app % 3], n_app + 1
        p = Bati(lot, nom)
        etage = lot.get("etage", 0)
        p.haut = etage == 1
        if lot.get("tronc"):
            disque = sol[cases_rect(bm.Rect(p.x, p.z, 1, 0, 14, 14))]
            p.y = round(float(disque.min()) + 0.2, 1)
            troncs.append(p)
            dessus = niveau_en(planchers, p.x, p.z, marge=1)
            if dessus is None:  # pilier du bord de la Corolle
                dessus = min(planchers, key=lambda q: q["g"].distance(Point(p.x, p.z)))
            consoles.append((nom + "_consoles", p.x, p.z, p.lacet, dessus["y"], p.n, dessus["nom"]))
            poses.append(p)
        elif nom == "fleur_mere":
            p.y = round(float(sol[ij(p.x, p.z)]) + 0.1, 1)
            poses.append(p)
        elif p.haut:
            p.y = float(lot["sol"])
            p.plancher_de = niveau_en(planchers, p.x, p.z, p.y, marge=1)
            poses.append(p)
        else:
            j, i = cases_rect(p.plancher)
            p.y = round(float(sol[j, i].max()) + 0.2, 1)
            poses.append(p)
    return poses, troncs, consoles


def acces_haut(p):
    """Portes d'une maison de plancher : le plancher porte, pas d'escalier à ajouter."""
    p.acces, p.degagements, p.escaliers, p.appuis = [], [], [], []
    for px, pz, nx, nz, ph in p.f["portes"]:
        ox, oz = bm.monde(p.x, p.z, p.lacet, px, pz)
        ux, uz = bm.monde(0, 0, p.lacet, nx, nz)
        p.acces.append({"porte": (ox, p.y + ph, oz), "normale": (ux, uz), "haute": ph > 1.0,
                        "pied": (ox + 6 * ux, oz + 6 * uz), "marches": 0})
        p.degagements.append(bm.Rect(ox + 4.5 * ux, oz + 4.5 * uz, uz, -ux, 2.0, 4.0))


def boites_de(p):
    return p.boites_monde() + [b for b, _ in p.escaliers] + [b for b, _ in p.appuis]


def main():
    plan = json.loads((DOSSIER / "plan.json").read_text(encoding="utf-8"))
    sol, eau = cq.relever()
    planchers = lire_planchers(plan)
    fautes, notes = [], []

    chemins, sentiers = [], []
    for nom, r in plan["rues"].items():
        if r.get("exterieure"):
            continue
        if r["genre"] == "sentier":
            sentiers.append((nom, r))
            continue
        pts, h, dedans = profil(r["axe"], r["profil"], planchers, sol, r["genre"] == "rampe")
        chemins.append({"nom": nom, "genre": r["genre"], "larg": r["largeur"], "pts": pts, "h": h, "dedans": dedans})

    poses, troncs, consoles = poser_batiments(plan, planchers, sol)
    ajuster_planchers(planchers, poses, notes)
    for p in poses:
        if p.haut:
            acces_haut(p)
        elif p.lot.get("tronc") or p.nom == "fleur_mere":
            p.acces, p.degagements, p.escaliers, p.appuis = [], [], [], []
        else:
            motif = cq.acces_de(p, sol)
            if motif:
                fautes.append(f"accès au sol : {p.n} {p.nom} : {motif}")
    batis = [p for p in poses if not p.lot.get("tronc") and p.nom != "fleur_mere"]

    boites_rues, modules = [], []
    for c in chemins:
        if c["genre"] == "rampe":
            continue
        for a, b, ha, hb in segments(c["pts"], c["h"], c["dedans"]):
            passerelle(c["nom"], c["larg"], a, b, ha, hb, boites_rues, modules)
    b_rampes, pieces = rampes(chemins, planchers, sol)
    b_lisses, p_lisses = gardes_chemins(chemins, planchers, sol)
    b_rampes += b_lisses
    pieces += p_lisses
    b_gardes, p_gardes = garde_corps(planchers, chemins)
    lames = dalles(planchers)
    lames += joints(chemins)
    b_lames = [bloc(q[1], q[2], q[3], q[4], q[5], q[6], q[7]) for q in lames]
    pieces += lames + p_gardes

    # Lampes de résine aux deux bouts des passerelles et au pied des rampes ; feux et bassins des hameaux.
    lumieres = []
    for c in chemins:
        libres = [k for k, d in enumerate(c["dedans"]) if not d]
        if not libres:
            continue
        for k, s in ((libres[0], 1), (libres[-1], -1)):
            u = c["pts"][min(k + 1, len(c["pts"]) - 1)] - c["pts"][max(k - 1, 0)]
            u = u / (np.linalg.norm(u) or 1)
            m = c["pts"][k] + s * np.array([u[1], -u[0]]) * (c["larg"] / 2 - 0.1)
            y = float(c["h"][k])
            if all(math.dist((m[0], m[1]), (q[0], q[2])) > 6 for q in lumieres):
                lumieres.append((float(m[0]), y, float(m[1])))
    for x, y, z in lumieres:
        pieces.append(("Potelet", x, y + 3.5, z, 0.7, 5.0, 0.7, 0.0, 0.0))
        pieces.append(("Lampe", x, y + 6.4, z, 1.4, 1.4, 1.4, 0.0, 0.0))
    for q in plan["points"]:
        x, z = q["x"], q["z"]
        g = float(sol[ij(x, z)])
        if q["genre"] == "lumiere":
            pieces += [("Potelet", x, g + 0.4, z, 2.4, 0.8, 2.4, 45.0, 0.0), ("Lampe", x, g + 1.4, z, 1.2, 1.2, 1.2, 0.0, 0.0)]
        elif q["genre"] == "bassin":
            for dx, dz, sx, sz in ((0, 2.4, 5.6, 0.8), (0, -2.4, 5.6, 0.8), (2.4, 0, 0.8, 4.0), (-2.4, 0, 0.8, 4.0)):
                pieces.append(("Margelle", x + dx, g + 0.5, z + dz, sx, 1.4, sz, 0.0, 0.0))
            pieces.append(("Eau", x, g + 0.5, z, 4.0, 0.8, 4.0, 0.0, 0.0))
    # Sentiers de terre : des plaques de 0,2 posées sur le sol, sans collision.
    for _, r in sentiers:
        pts = cq.densifier(r["axe"], 3.0)
        for a, b in zip(pts, pts[1:]):
            d, m = b - a, (a + b) / 2
            g = float(sol[ij(*m)])
            pieces.append(("Sentier", m[0], g + 0.02, m[1], r["largeur"] - 1, 0.2, float(np.linalg.norm(d)) + 0.6,
                           math.degrees(math.atan2(d[0], d[1])), 0.0))
    for p in batis:
        for b, _ in p.escaliers:
            pieces.append(ligne_piece("Marche", b, math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])), 0))
        for b, genre in p.appuis:
            pieces.append(ligne_piece(genre, b, math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])), 0))

    # ---- marche ----
    b_petits = [bloc(q[1], q[2], q[3], q[4], q[5], q[6], q[7]) for q in pieces if q[0] in ("Potelet", "Margelle")]
    boites = [b for p in poses for b in boites_de(p)] + boites_rues + b_rampes + b_gardes + b_lames + b_petits
    arrivee = (float(plan["arrivee"]["x"]), float(plan["arrivee"]["z"]))
    res, brut = marcher_ville(boites, sol, arrivee)
    # Seules comptent les chutes hors d'un plancher ou d'un chemin (pas un saut d'un gradin ou d'un étage sur sa dalle).
    niveaux = [(p["g"].buffer(3), np.full(1, p["y"])) for p in planchers]
    chutes = []
    for c in brut:
        x, h, z = c[:3]
        sous = [float(y[0]) for g, y in niveaux if abs(y[0] - h) < 2 and g.contains(Point(x, z))]
        for o in chemins:
            d = np.linalg.norm(o["pts"] - (x, z), axis=1)
            sous += [float(v) for v in o["h"][(d < o["larg"] / 2 + 2) & (np.abs(o["h"] - h) < 2)][:1]]
        if sous and c[4] < min(sous) - 6:
            chutes.append(c)
    DEBUG.update(boites=boites, chutes=chutes, chemins=chemins, planchers=planchers, poses=poses, sol=sol)

    # ---- services, habitants, histoire ----
    portes = [(Polygon(r.coins()), a["porte"][1]) for p in batis for a, r in zip(p.acces, p.degagements)]

    def repere(nom, x, y, z, rayon, loin=60.0):
        q = place_libre(res, boites + [m[1] for m in meubles], x, z, y, rayon, loin, interdits=portes)
        if q is None:
            fautes.append(f"pas de place libre à pied : {nom} près de ({x:.0f}, {y}, {z:.0f})")
            return None
        return q

    meubles, reperes, nouveaux = [], [], {}
    halle = next(p for p in batis if p.nom == "halle_aux_encres")
    guet = next(p for p in batis if p.nom == "guet_de_la_tige")

    def point_de(p, lx, lz):
        return bm.monde(p.x, p.z, p.lacet, lx, lz)

    # Points du modèle (repère Blender : le z Roblox est l'opposé) : coffre (4 ; 4,2) et marché (-14 ; -2) de la halle.
    cibles = {"coffre": (*point_de(halle, 4, -4.2), halle.y + 1, 4.6), "marche": (*point_de(halle, -14, 2), halle.y + 1, 5.0),
              "passeur": (*ANCIENS["passeur"], None, 5.8), "poste": (*point_de(guet, 9, 14), guet.y, 4.2)}
    for nom, (x, z, y, rayon) in cibles.items():
        if y is None:
            y = float(sol[ij(x, z)])
        q = repere(nom, x, y, z, rayon)
        if q is None and nom in ("coffre", "marche"):
            q = repere(nom, x, halle.y, z, rayon)
        if q is None:
            continue
        px, h, pz, _ = q
        vers = (halle.x, halle.z) if nom in ("coffre", "marche") else ((guet.x, guet.z) if nom == "poste" else arrivee)
        lacet = math.degrees(math.atan2(px - vers[0], pz - vers[1])) if nom in ("coffre", "marche", "poste") else math.degrees(
            math.atan2(vers[0] - px, vers[1] - pz))
        r = bm.rect_local(px, pz, lacet, *EMPLACE[nom])
        meubles.append((nom, bloc(*(r.c[0], h + 2, r.c[1]), 2 * r.a, 4, 2 * r.b, math.degrees(math.atan2(-r.u[1], r.u[0]))), r))
        reperes.append((nom, px, h, pz, lacet))
        nouveaux[nom] = (round(px, 1), round(h, 1), round(pz, 1))
    anciens = []
    for nom, (x, z) in ANCIENS.items():
        g = float(sol[ij(x, z)])
        anciens.append((nom, x, z, g, libre_autour(boites, x, g, z, 2.5), atteint(res, x, g, z, 3)))

    gens = []
    for q in plan["points"]:
        if q["genre"] not in ("pnj", "histoire"):
            continue
        x, z = q["x"], q["z"]
        nom = (q["nom"] if q["genre"] == "pnj" else "recit_c7_02").replace("'", "").replace(" ", "_")
        solg = float(sol[ij(x, z)])
        etage = niveau_en(planchers, x, z, marge=2)
        au_sol = nom in ("palefrenier", "forgeron_du_sol")
        y = solg if au_sol or etage is None else etage["y"]
        if q["genre"] == "histoire":  # le dessin est chez Ombeline, à sa hauteur (le plan le met juste hors du plancher)
            y = next(g[4] for g in gens if g[0].startswith("Encrière"))
        q2 = place_libre(res, boites + [m[1] for m in meubles], x, z, y, 1.5, 40, dy=2.0, interdits=portes)
        if q2 is None:
            fautes.append(f"personnage sans place : {nom}")
            continue
        px, h, pz, d = q2
        reperes.append((nom, px, h, pz, 0.0))
        gens.append((nom, x, z, px, h, pz, d))
    recit = []
    atelier = next(p for p in batis if p.nom == "atelier_ombeline")
    omb = next((g for g in gens if g[0].startswith("Encrière")), None)
    for nom, (x, z) in RECIT.items():
        g = float(sol[ij(x, z)])
        pl = niveau_en(planchers, x, z)
        recit.append((nom, x, z, g, libre_autour(boites, x, g, z, 1.5), atteint(res, x, g, z, 3), pl["y"] if pl else None))
    propose = {}
    if omb:
        _, _, _, px, h, pz, _ = omb
        propose["feuillancre_encriere"] = (round(px), round(h, 1), round(pz))
        q = place_libre(res, boites, px + 4, pz + 2, h, 1.5, 20, interdits=portes)
        if q:
            propose["dessin_d_ombeline"] = (round(q[0]), round(q[1], 1), round(q[2]))

    # ---------------------------------------------------------------- contrôles
    for p in batis:
        j, i = cases_rect(p.plancher)
        if eau[j, i].any():
            fautes.append(f"dans l'eau : {p.n} {p.nom}")
        if p.haut:
            if p.plancher_de is None:
                fautes.append(f"maison hors plancher : {p.n} {p.nom}")
            else:
                sur = Polygon(p.plancher.coins())
                hors = sur.difference(p.plancher_de["g"].buffer(0.8)).area / sur.area
                if hors > 0.08:
                    fautes.append(f"dépasse du plancher : {p.n} {p.nom} ({100 * hors:.0f} %)")
        else:
            if (sol[j, i] > p.y + 0.05).any():
                fautes.append(f"enfoncée : {p.n} {p.nom}")
            if not p.appuis and p.y + max(p.f["bas"], -1.0) > float(sol[j, i].min()) + 0.1:
                fautes.append(f"flotte : {p.n} {p.nom}")
    # Chevauchements : emprise des collisions à hauteur d'homme, au même niveau.
    def solide(p):
        polys = []
        for b in p.boites_monde():
            c, t, rot, _ = b
            e = np.abs(rot) @ (t / 2)
            if c[1] + e[1] > p.y + 1.6 and c[1] - e[1] < p.y + 12:
                polys.append(Polygon(cq.rect_boite(0, 0, 0, b).coins()))
        return unary_union(polys)

    formes = [(p, solide(p)) for p in poses]
    for k, (p, a) in enumerate(formes):
        for o, b in formes[k + 1:]:
            if math.dist((p.x, p.z), (o.x, o.z)) > 90 or abs(p.y - o.y) > 6:
                continue
            s = a.intersection(b).area
            if s > 1.5:
                fautes.append(f"se traversent : {p.n} {p.nom} / {o.n} {o.nom} ({s:.0f} studs²)")
    for p, a in formes:  # maisons perchées contre les troncs qui les traversent
        if not p.haut:
            continue
        for t in troncs:
            if math.dist((p.x, p.z), (t.x, t.z)) < 60:
                corps = unary_union([Polygon(cq.rect_boite(0, 0, 0, b).coins()) for b in t.boites_monde()
                                     if b[0][1] + (np.abs(b[2]) @ (b[1] / 2))[1] > p.y + 1.6
                                     and b[0][1] - (np.abs(b[2]) @ (b[1] / 2))[1] < p.y + 12])
                if not corps.is_empty and a.intersection(corps).area > 1.5:
                    fautes.append(f"tronc dans une maison : {t.n} / {p.n} {p.nom}")
    # Portes dégagées : 4 x 8 studs sans rien d'autre que la maison, plus son propre porche.
    autres_decor = boites_rues + b_rampes + b_gardes
    for p in batis:
        if p.nom != "maison_etreinte" and cq.porte_bouchee(p):  # elle, la liane serre sa porte : close exprès
            fautes.append(f"porte bouchée par le modèle : {p.n} {p.nom}")
        for a, r in zip(p.acces, p.degagements):
            h = a["porte"][1]
            devant = Polygon(r.coins())
            genes = [o for o, f in formes if o is not p and abs(o.y - p.y) < 6 and f.intersects(devant)
                     and f.intersection(devant).area > 1]
            for c, t, rot, genre in autres_decor + [m[1] for m in meubles]:
                e = np.abs(rot) @ (t / 2)
                if c[1] + e[1] > h + 1.6 and c[1] - e[1] < h + 5 and Polygon(
                        cq.rect_boite(0, 0, 0, (c, t, rot, genre)).coins()).intersection(devant).area > 1:
                    genes.append("ouvrage")
                    break
            if genes:
                fautes.append(f"porte encombrée : {p.n} {p.nom} ({getattr(genes[0], 'nom', genes[0])})")
            but = (a["porte"][0] + 0.8 * a["normale"][0], a["porte"][2] + 0.8 * a["normale"][1])
            if not atteint(res, but[0], h, but[1], 2.0):
                fautes.append(f"porte pas atteinte à pied : {p.n} {p.nom} ({but[0]:.0f}, {h:.1f}, {but[1]:.0f})")
    # Chemins : pente, passage libre au-dessus, atteints sur toute leur longueur.
    structure = [b for p in poses for b in boites_de(p)]
    pentes = {}
    for c in chemins:
        pts, h = c["pts"], c["h"]
        d = np.linalg.norm(np.diff(pts, axis=0), axis=1)
        pente = float((np.abs(np.diff(h))[d > 0.5] / d[d > 0.5]).max())
        pentes[c["nom"]] = pente
        if pente > 0.6:
            fautes.append(f"pente trop forte : {c['nom']} ({100 * pente:.0f} %)")
        manque = [k for k in range(0, len(pts), 8)
                  if not atteint(res, pts[k][0], float(h[k]), pts[k][1], c["larg"] / 2 + 4, 2.0)]
        if manque:
            fautes.append(f"chemin coupé : {c['nom']} en {len(manque)} points, ex. ({pts[manque[0]][0]:.0f}, "
                          f"{h[manque[0]]:.1f}, {pts[manque[0]][1]:.0f})")
    for nom, r in sentiers:
        pts = cq.densifier(r["axe"], 4.0)
        manque = [q for q in pts if not atteint(res, q[0], float(sol[ij(*q)]), q[1], 5, 2.5)]
        if manque:
            fautes.append(f"sentier coupé : {nom} ({len(manque)} points, ex. {manque[0].round().tolist()})")
    for p in planchers:
        c = p["g"].representative_point()
        if not any(abs(h - p["y"]) < 1 for _, h, _, _ in hauteurs_en(res, c.x, c.y, 30)):
            fautes.append(f"plancher pas atteint à pied : {p['nom']}")
        if not any(p["g"].buffer(2).contains(Point(t.x, t.z)) for t in troncs) and p["nom"] != "La Corolle":
            fautes.append(f"plancher sans tronc : {p['nom']}")
    for k, p in enumerate(planchers):
        for o in planchers[k + 1:]:
            if 0.1 < abs(p["y"] - o["y"]) < 8 and p["g"].intersection(o["g"]).area > 2:
                fautes.append(f"planchers qui se traversent : {p['nom']} / {o['nom']} ({p['g'].intersection(o['g']).area:.0f})")
    for p in planchers:  # rien d'un autre niveau ne perce la dalle
        for o in poses:
            if o.lot.get("tronc") or o.nom == "fleur_mere" or abs(o.y - p["y"]) < 1:
                continue
            percent = [b for b in o.boites_monde()
                       if b[0][1] - (np.abs(b[2]) @ (b[1] / 2))[1] < p["y"] - 0.1
                       and b[0][1] + (np.abs(b[2]) @ (b[1] / 2))[1] > p["y"] - EP + 0.1]
            if percent and unary_union([Polygon(cq.rect_boite(0, 0, 0, b).coins()) for b in percent]
                                       ).intersection(p["g"]).area > 2:
                fautes.append(f"perce un plancher : {o.n} {o.nom} à travers {p['nom']}")
    for nom, x, y, z, _ in reperes:
        if not atteint(res, x, y, z, 2.0):
            fautes.append(f"repère pas atteint à pied : {nom}")
    if chutes:
        amas = []
        for x, y, z, *_ in chutes:
            if all(math.dist((x, z), (a[0], a[2])) > 12 for a in amas):
                amas.append((x, y, z))
        fautes.append(f"bords ouverts (chute possible) : {len(amas)} endroits, ex. "
                      + ", ".join(f"({x:.0f}, {y:.1f}, {z:.0f})" for x, y, z in amas[:25]))

    objets = [(p.x, p.z, p.y) for p in poses]
    vues = {"arrivée du passeur": arrivee, "la Corolle": (24690, -8160), "au pied de la Fleur": (24690, -8200),
            "Plancher de la Tige": (25046, -8066), "La Pointe": (24232, -8460)}
    pires = {n: max(cq.vus(poses, [], o, c) for c in range(0, 360, 45)) for n, o in vues.items()}
    for n, t in pires.items():
        if t > PLAFOND:
            notes.append(f"budget : {t} triangles vus ({n}), plafond {PLAFOND}")

    from flc_sorties import dessiner, ecrire_sorties  # gabarit Luau et image, à part
    ecrire_sorties(plan, poses, consoles, modules, pieces, reperes)
    dessiner(plan, planchers, chemins, sentiers, poses, reperes, lumieres, sol, meubles)

    maillages = sum(p.f["pieces"] for p in poses)
    print(f"{len(batis)} maisons et bâtiments, {len(troncs)} arbres porteurs, 1 fleur ; {len(consoles)} couronnes de consoles ; "
          f"{len(planchers)} planchers ; {len(modules)} modules de passerelle ; {len(pieces)} pièces ajoutées ; "
          f"{len(lumieres)} lampes de passerelle")
    print(f"bâtiments : environ {maillages} maillages et {sum(len(p.f['boites']) for p in poses)} boîtes de collision")
    print(f"escaliers : {sum(len(p.escaliers) for p in batis)} marches ; appuis : {sum(len(p.appuis) for p in batis)}")
    print("pentes : " + " ; ".join(f"{n} {100 * v:.0f} %" for n, v in sorted(pentes.items(), key=lambda q: -q[1])[:8]))
    print("triangles vus (pire cap) : " + " ; ".join(f"{n} {t}" for n, t in pires.items()))
    print("anciens repères :", anciens)
    print("nouveaux repères :", nouveaux)
    print("habitants (plan -> pose) :")
    for g in gens:
        print(f"  {g[0]} ({g[1]:.1f}, {g[2]:.1f}) -> ({g[3]:.1f}, {g[4]:.1f}, {g[5]:.1f}) à {g[6]:.1f}")
    print("récit actuel :", recit)
    print("récit proposé :", propose)
    for n in notes:
        print(n)
    (DOSSIER / "pose.json").write_text(json.dumps(dict(json.loads((DOSSIER / "pose.json").read_text(encoding="utf-8")),
                                                       retouches=notes, fautes=fautes), ensure_ascii=False, indent=0),
                                       encoding="utf-8")
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes[:150]))
    return 1 if fautes else 0


if __name__ == "__main__":
    sys.modules["feuillancre_ville"] = sys.modules[__name__]  # flc_sorties relit ce module, sans le recharger
    raise SystemExit(main())
