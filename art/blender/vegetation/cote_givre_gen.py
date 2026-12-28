"""Arbres de la Côte (pin maritime, tamaris, olivier) et de la Couronne Blanche (arbres de givre).
Reprend le bois, les cartes et les os de conifere_gen.py et plantes_gen.py.

    python3 cote_givre_gen.py atlas          -> art/export/vegetation/rameaux_d.png (gris + alpha)
    python3 cote_givre_gen.py glb [nom ...]  -> art/export/carte/arbres_cote_givre/ : <nom>.glb (proche, os), _LOD1, _LOD2, manifeste

Repère : Z en haut, studs, pied en (0, 0, 0). Budgets : moyen 2 000 triangles, loin 500 ; 10 000 au plus par pièce.
"""
import json
import math
import os
import sys

import numpy as np

import conifere_gen as c
import plantes_gen as g
from plantes_gen import COLONNES, HAUT, lisse, melange, sommet, croix, unit
from arbres_gen import courbe

VEG = c.OUT
ATLAS = os.path.join(VEG, "rameaux_d.png")
DOSSIER = os.path.join(VEG, "..", "carte", "arbres_cote_givre")
S = 3
SUFFIXES = ("", "_LOD1", "_LOD2")

# cases 4 x 4 de rameaux_d.png
C_PIN, C_TAM, C_TAMF, C_OLIVE, C_OLIVE_M, C_GIVRE, C_TAM_M, C_GLACE = (0, 1), (2, 3), (4, 5), (6, 7), 8, (9, 10), 11, 13


# ================================================================================================ atlas
def atlas():
    import planche2 as p2
    pf = p2.pf
    pf.DEMI["aig"] = [(0, 0), (0.050, 0.12), (0.048, 0.65), (0, 1)]
    pf.DEMI["olive"] = [(0, 0), (0.13, 0.28), (0.15, 0.55), (0.07, 0.84), (0, 1)]
    pf.DEMI["ecaille"] = [(0, 0), (0.22, 0.35), (0.12, 0.75), (0, 1)]
    pf.DEMI["grain"] = [(0, 0), (0.45, 0.25), (0.45, 0.70), (0, 1)]

    def brin(img, T, x, y, a, L, pli, larg, ton, n=8):
        pts = [(x, y)]
        for i in range(1, n + 1):
            b = a + pli * i / n
            x, y = min(0.95, max(0.05, x + math.sin(b) * L / n)), min(0.96, max(0.04, y - math.cos(b) * L / n))
            pf.tige(img, (T * pts[-1][0], T * pts[-1][1]), (T * x, T * y), max(1, T * larg * (1 - 0.7 * i / n)), ton)
            pts.append((x, y))
        return pts

    def pin(img, rng, ss):
        """Pinceaux d'aiguilles longues : masse ronde et déchiquetée."""
        T = img.shape[0]
        pts = [(0.5, 0.5)] + [(0.5 + 0.29 * math.cos(i * 0.9), 0.5 + 0.27 * math.sin(i * 0.9)) for i in range(7)] + [(rng.uniform(0.3, 0.7), rng.uniform(0.3, 0.7)) for _ in range(5)]
        rng.shuffle(pts)
        for x, y in pts:
            ton = rng.uniform(0.80, 1.0)
            axe = math.atan2(x - 0.5, 0.5 - y) if (x, y) != (0.5, 0.5) else 0
            for i in range(30):
                pf.poser_feuille(img, "aig", T * x, T * y, axe + rng.uniform(-2.2, 2.2), T * rng.uniform(0.11, 0.21), min(1.0, ton * rng.uniform(0.78, 1.15)), ss, 0.12)

    def plume(img, rng, ss, fleur=False, dense=1.0):
        """Rameau plumeux de tamaris : axe, brindilles souples couvertes d'écailles (ou de grappes de fleurs)."""
        T = img.shape[0]
        axe = brin(img, T, 0.5, 0.96, rng.uniform(-0.15, 0.15), 0.86, rng.uniform(-0.3, 0.3), 0.014, 0.55, 14)
        for i in range(int(17 * dense)):
            k = 1 + i * 13 // int(17 * dense)
            s = 1 if i % 2 else -1
            x, y = axe[k]
            r = brin(img, T, x, y, s * rng.uniform(0.35, 1.05), (0.36 - 0.015 * k) * rng.uniform(0.7, 1.15), -s * rng.uniform(0.0, 0.5), 0.005, 0.62)
            for j in range(1, len(r)):
                for _ in range(5 if fleur else 4):
                    x2, y2 = r[j][0] + rng.uniform(-0.012, 0.012), r[j][1] + rng.uniform(-0.012, 0.012)
                    if fleur:
                        pf.poser_feuille(img, "grain", T * x2, T * y2, rng.uniform(0, 6.3), T * rng.uniform(0.020, 0.034), rng.uniform(0.80, 1.0), ss, 0.2)
                    else:
                        pf.poser_feuille(img, "ecaille", T * x2, T * y2, rng.uniform(-1.4, 1.4) + s * 0.4, T * rng.uniform(0.030, 0.052), rng.uniform(0.70, 1.0), ss, 0.2)

    def olive(img, rng, ss):
        """Rameaux d'olivier : petites feuilles étroites opposées, quelques-unes retournées (claires)."""
        T = img.shape[0]
        for i in range(9):
            a = -1.3 + 2.6 * (i + rng.uniform(0.1, 0.9)) / 9
            r = brin(img, T, 0.5 + 0.12 * a * rng.random(), 0.80 - rng.random() * 0.18, a, rng.uniform(0.30, 0.50), -a * rng.uniform(0.0, 0.5), 0.007, 0.5)
            for j in range(1, len(r)):
                for s in (-1, 1):
                    pf.poser_feuille(img, "olive", T * r[j][0], T * r[j][1], a + s * rng.uniform(0.5, 1.1), T * rng.uniform(0.085, 0.125), rng.choice((0.70, 0.80, 0.90, 1.0)), ss, 0.28)
            pf.poser_feuille(img, "olive", T * r[-1][0], T * r[-1][1], a, T * 0.10, 0.95, ss, 0.28)
        brin(img, T, 0.5, 0.97, 0.0, 0.30, 0.0, 0.020, 0.45)

    def olive_masse(img, rng, ss):
        T = img.shape[0]
        for i in range(560):
            a, q = rng.uniform(0, 6.28), math.sqrt(rng.random())
            x, y = 0.5 + 0.40 * q * math.cos(a), 0.5 + 0.38 * q * math.sin(a)
            pf.poser_feuille(img, "olive", T * x, T * y, rng.uniform(0, 6.28), T * rng.uniform(0.07, 0.11), rng.uniform(0.68, 1.0) * (1.08 - 0.18 * y), ss, 0.28)

    def givre(img, rng, ss, n=7):
        """Brindilles nues hérissées de cristaux."""
        T = img.shape[0]

        def rec(x, y, a, L, larg, prof):
            r = brin(img, T, x, y, a, L, rng.uniform(-0.4, 0.4), larg, 0.86, 6)
            for j in range(1, len(r)):
                for _ in range(2):
                    pf.poser_feuille(img, "aig", T * r[j][0], T * r[j][1], a + rng.choice((-1, 1)) * rng.uniform(0.6, 1.3), T * rng.uniform(0.03, 0.065), rng.uniform(0.85, 1.0), ss, 0.05)
            if prof:
                for j, s in ((2, -1), (3, 1), (4, -1), (5, 1)):
                    rec(r[j][0], r[j][1], a + s * rng.uniform(0.5, 1.0), L * rng.uniform(0.32, 0.5), larg * 0.6, prof - 1)

        for i in range(n):
            rec(0.5, 0.96, -1.0 + 2.0 * i / (n - 1) + rng.uniform(-0.15, 0.15), rng.uniform(0.45, 0.80), 0.016, 1)

    def masse_tam(img, rng, ss):
        T = img.shape[0]
        for i in range(1100):
            a, q = rng.uniform(0, 6.28), math.sqrt(rng.random())
            x, y = 0.5 + 0.36 * q * math.cos(a), 0.5 + 0.42 * q * math.sin(a)
            pf.poser_feuille(img, "ecaille", T * x, T * y, rng.uniform(-1.0, 1.0), T * rng.uniform(0.04, 0.085), rng.uniform(0.68, 1.0), ss, 0.2)

    def glace(img, rng, ss):
        T = img.shape[0]
        x = np.arange(T) / T
        v = 0.86 + 0.07 * np.sin(x * 61) + 0.06 * np.sin(x * 23 + 1.7)
        img[..., 0] = np.clip(v[None, :], 0, 1)
        img[..., 1] = 1.0

    D = {0: pin, 1: pin, 2: plume, 3: plume, 4: lambda i, r, s: plume(i, r, s, True), 5: lambda i, r, s: plume(i, r, s, True, 1.2),
         6: olive, 7: olive, 8: olive_masse, 9: givre, 10: lambda i, r, s: givre(i, r, s, 6), 11: masse_tam, 13: glace}
    p2.planche(ATLAS, graine=131, dessins=D)


# ================================================================================================ formes
PIN = dict(Tronc=(206, 132, 92), Feuilles_ombre=(120, 172, 100), Feuilles_milieu=(160, 208, 108), Feuilles_lumiere=(208, 234, 124))
TAM = dict(Tronc=(150, 112, 96), Feuilles_ombre=(116, 156, 118), Feuilles_milieu=(154, 190, 140), Feuilles_lumiere=(196, 218, 166))
TAMF = dict(TAM, Feuilles_fleur=(255, 196, 212))
OLIVE = dict(Tronc=(166, 148, 126), Feuilles_ombre=(114, 142, 108), Feuilles_milieu=(152, 178, 132), Feuilles_lumiere=(200, 214, 172))
GIVRE = dict(Tronc=(206, 222, 248), Feuilles_givre=(226, 242, 255), Glace=(200, 236, 255), Cristaux=(124, 196, 255))

FORMES = {
    "pin_maritime_parasol": dict(genre="pin", hauteur=34.0, tronc=0.95, graine=201, couleurs=PIN, poids=3, rayon=12.5, cime=(0.3, 0.8), vent=0.0, n=11),
    "pin_maritime_penche": dict(genre="pin", hauteur=25.0, tronc=0.82, graine=207, couleurs=PIN, poids=2, rayon=10.0, cime=(7.5, 0.0), vent=1.0, n=9),
    "tamaris_fleur": dict(genre="tamaris", hauteur=13.0, tronc=0.55, graine=211, couleurs=TAMF, poids=2, rayon=7.5, cannes=5, fleurs=0.85),
    "tamaris_vert": dict(genre="tamaris", hauteur=10.5, tronc=0.42, graine=223, couleurs=TAM, poids=2, rayon=6.5, cannes=6, fleurs=0.0),
    "olivier_vieux": dict(genre="olivier", hauteur=16.0, tronc=2.1, graine=227, couleurs=OLIVE, poids=2, rayon=10.0, creux=True, fourche=5.2, maitresses=4),
    "olivier_jeune": dict(genre="olivier", hauteur=10.5, tronc=0.55, graine=233, couleurs=OLIVE, poids=2, rayon=5.0, creux=False, fourche=3.8, maitresses=3),
    "givre_grand": dict(genre="givre", hauteur=29.0, tronc=1.15, graine=241, couleurs=GIVRE, poids=2),
    "givre_tordu": dict(genre="givre", hauteur=18.0, tronc=0.95, graine=251, couleurs=GIVRE, poids=2),
    "givre_buisson": dict(genre="givre", hauteur=7.0, tronc=0.30, graine=257, couleurs=GIVRE, poids=3),
}
BUDGET = {1: 2000, 2: 500}


# ================================================================================================ bois commun
def loft(pl, axe, rayons, cotes, col, poids, forme=None, reps=1):
    """Fût à section libre : forme(k, angle) -> (facteur de rayon > 0, gris). Fermé aux deux bouts, jamais retourné."""
    p = pl.piece("Tronc")
    n = len(axe)
    P, G = [], []
    u = unit(croix(unit(axe[1] - axe[0]), [0.31, 0.95, 0.05]))
    for i in range(n):
        T = unit(axe[min(i + 1, n - 1)] - axe[max(i - 1, 0)])
        u = unit(u - T * float(u @ T))
        v = croix(T, u)
        an, gr = [], []
        for k in range(cotes):
            a = 2 * math.pi * k / cotes
            f, ton = forme(i, a) if forme else (1.0, 1.0)
            q = axe[i] + (u * math.cos(a) + v * math.sin(a)) * rayons[i] * f
            q[2] = max(q[2], axe[0][2])
            an.append(q)
            gr.append(ton)
        P.append(an)
        G.append(gr)
    lon = np.concatenate([[0], np.cumsum([np.linalg.norm(axe[i] - axe[i - 1]) for i in range(1, n)])])
    par = max(1, cotes // reps)
    A = []
    for i in range(n):
        an = []
        for q in range(reps):
            for k in range(par + 1):
                kk = (q * par + k) % cotes
                dt = P[i][(kk + 1) % cotes] - P[i][kk - 1]
                dz = P[min(i + 1, n - 1)][kk] - P[max(i - 1, 0)][kk]
                nm = unit(croix(dt, dz))
                an.append(sommet(p, P[i][kk], nm, [G[i][kk]] * 3, ((col + 0.012 + 0.976 * k / par) * 0.25, -lon[i] / 8.0), poids(i)))
        A.append(an)
    milieux = [sum(P[i]) / cotes for i in range(n)]
    for i in range(n - 1):
        for q in range(reps):
            for k in range(par):
                b = q * (par + 1) + k
                # ordre direct de la grille : la face regarde dehors même sur les évasements presque plats
                p.I += [(A[i][b], A[i][b + 1], A[i + 1][b + 1]), (A[i][b], A[i + 1][b + 1], A[i + 1][b])]
    for i, sens, dz in ((0, -1, 0.0), (n - 1, 1, rayons[-1] * 1.3)):
        m = sommet(p, milieux[i] + HAUT * dz, HAUT * sens, [G[i][0] * 0.8] * 3, ((col + 0.5) * 0.25, 0.0), poids(i))
        for q in range(reps):
            for k in range(par):
                b = q * (par + 1) + k
                p.I.append((m, A[i][b], A[i][b + 1]) if sens > 0 else (m, A[i][b + 1], A[i][b]))


def racines(pl, niv, r0, col, rng, n=5, long_=1.0):
    if niv == 2:
        return
    dec = rng.random() * 6.28
    for i in range(n):
        a = dec + 2 * math.pi * i / n + rng.uniform(-0.2, 0.2)
        d = np.array([math.cos(a), math.sin(a), 0])
        tr = np.array([-d[1], d[0], 0]) * rng.uniform(-0.6, 0.6)
        L = r0 * rng.uniform(1.2, 2.2) * long_
        r = courbe([d * r0 * 0.55 + HAUT * r0 * 0.9, d * r0 * 1.25 + tr * 0.2 + HAUT * r0 * 0.32, d * (r0 * 1.2 + L * 0.6) + tr * L * 0.3 + HAUT * r0 * 0.08, d * (r0 * 1.2 + L) + tr * L * 0.5 - HAUT * 0.5], 5 - 2 * niv)
        c.tube(pl, r, list(np.linspace(r0 * 0.44, 0.04, len(r))), 7 - 4 * niv, col, lambda k: {"Base": 1.0}, rng, gris=0.9)


def branche(pl, pts, r0, r1, niv, col, os_, rng, gris=0.92, cotes=(8, 5, 3), anneaux=(7, 3, 2)):
    ax = courbe(pts, anneaux[niv])
    c.tube(pl, ax, list(np.linspace(r0, r1, len(ax))), cotes[niv], col, lambda k: os_, rng, gris=gris)
    return ax


def evase(r0, ph):
    return lambda pt, d: r0 * math.exp(-max(0, pt[2]) / (r0 * 0.95)) * (0.15 + 0.5 * max(0, math.sin(5 * math.atan2(d[1], d[0]) + ph)) ** 2)


def secteur(d):
    return int((math.atan2(d[1], d[0]) % (2 * math.pi)) / (2 * math.pi) * S) % S + 1


def dirz(a):
    return np.array([math.cos(a), math.sin(a), 0.0])


# ================================================================================================ pin maritime
def pin(pl, e, niv, part):
    H, R, r0, vent = e["hauteur"], e["rayon"], e["tronc"], e["vent"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["ecailles"]
    ox, oy = e["cime"]
    if vent:  # couché par le vent : part de biais puis se redresse à peine
        pts = [[0, 0, -0.6], [0, 0, 0.5], [ox * 0.22, 0.2, H * 0.24], [ox * 0.55, -0.3, H * 0.48], [ox * 0.80, 0.2, H * 0.66], [ox, 0, H * 0.80]]
    else:
        pts = [[0, 0, -0.6], [0, 0, 0.5], [0.9, 0.3, H * 0.27], [0.5, 0.9, H * 0.52], [-0.2, 0.7, H * 0.68], [ox, oy, H * 0.80]]
    axe = courbe(pts, (24, 10, 5)[niv])
    zs = [q[2] for q in axe]
    centre = lambda z: np.array([np.interp(z, zs, [q[0] for q in axe]), np.interp(z, zs, [q[1] for q in axe]), z])
    ray = [r0 * max(0.3, 1 - 0.68 * max(0, q[2]) / (H * 0.8)) for q in axe]
    poids = lambda i: melange("Base", "Haut", lisse(0.25, 0.95, axe[i][2] / (H * 0.8)))
    pl.haut = centre(H * 0.45)
    d0 = len(pl.piece("Tronc").P)
    c.fut(pl, axe, ray, (16, 8, 5)[niv], col, poids, evase(r0, 1.3), 0.06 if niv == 0 else 0, (2, 2, 1)[niv])
    p = pl.piece("Tronc")
    for i in range(d0, len(p.P)):  # pied brun-gris, haut saumon
        k = lisse(H * 0.15, H * 0.55, p.P[i][2])
        p.RGB[i] = [a + (b - a) * k for a, b in zip((0.58, 0.72, 0.82), (1.0, 0.92, 0.82))]
    racines(pl, niv, r0, col, rng)
    for i in range(1, S + 1):
        pl.pivots[i] = centre(H * 0.70)
    if niv < 2:  # chicots secs sous la couronne
        for i in range(7):
            z, a = rng.uniform(H * 0.38, H * 0.66), rng.uniform(0, 6.28)
            d = dirz(a)
            L = rng.uniform(0.8, 2.4)
            branche(pl, [centre(z) + d * 0.2, centre(z) + d * L * 0.6 - HAUT * 0.1, centre(z) + d * L - HAUT * rng.uniform(0.2, 0.8)], 0.16, 0.02, niv, col, {"Haut": 1.0}, rng, 0.7, (4, 3, 3), (3, 2, 1))
    n = e["n"]
    dec = rng.random() * 6.28
    houppes = []
    for i in range(n):  # couronne : un anneau large, un anneau moyen, un sommet
        if i < n * 0.6:
            a, q, z = dec + 2 * math.pi * i / (n * 0.6) + rng.uniform(-0.2, 0.2), rng.uniform(0.70, 0.92), H * rng.uniform(0.84, 0.89)
        else:
            a, q, z = dec + 1.1 + i * 2.4, rng.uniform(0.15, 0.50), H * rng.uniform(0.89, 0.93)
        d = dirz(a)
        L = R * q
        if vent and d[0] < 0:
            L *= 0.45
        rx = R * rng.uniform(0.29, 0.37)
        houppes.append((d, L, z, rx))
    for i, (d, L, z, rx) in enumerate(houppes):
        r = np.random.default_rng(e["graine"] * 100 + i)
        s = secteur(d)
        z0 = H * r.uniform(0.66, 0.78)
        p0 = centre(z0)
        bout = centre(H * 0.80) + d * L + np.array([vent * 2.2, 0, z - H * 0.80])
        coude = p0 + (bout - p0) * 0.45 - HAUT * r.uniform(0.2, 1.4) + croix(HAUT, d) * r.uniform(-1.4, 1.4)
        if niv < 2 or i % 2 == 0:
            ep = 0.14 + 0.028 * np.linalg.norm(bout - p0)
            branche(pl, [p0 - d * 0.2, coude, bout], ep, ep * 0.3, niv, col, {f"B{s}": 1.0}, r, 0.95, (8, 4, 3), (8, 3, 1))
        mil = bout + HAUT * rx * 0.22
        nb = (int(rx * 22), max(5, int(rx * 3.6 * part)), max(3, int(rx * 2.0 * part)))[niv]
        t = (0.9 + rx * 0.26, rx * 1.12, rx * 1.45)[niv]
        c.nuage(pl, e, niv, mil, rx * (1.0, 0.95, 0.9)[niv], rx * 0.40, s, r, nb, t, C_PIN[i % 2], 0.08)
        if niv == 0:
            c.nuage(pl, e, niv, mil - HAUT * rx * 0.05 - d * rx * 0.3, rx * 0.55, rx * 0.22, s, r, 10, 1.4 + rx * 0.2, C_PIN[i % 2], 0.18)


# ================================================================================================ tamaris
def tamaris(pl, e, niv, part):
    H, R, r0 = e["hauteur"], e["rayon"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["crevassee"]
    pl.haut = np.array([0, 0, H * 0.25])
    pied = courbe([[0, 0, -0.5], [0, 0, 0.4], [0.15, 0.1, H * 0.11]], (5, 3, 2)[niv])
    c.fut(pl, pied, [r0 * 1.35] * (len(pied) - 1) + [r0], (12, 7, 5)[niv], col, lambda i: {"Base": 1.0}, evase(r0, 0.4), 0.10, 1)
    racines(pl, niv, r0 * 1.1, col, rng, 5, 1.2)
    for i in range(1, S + 1):
        pl.pivots[i] = np.array([0, 0, H * 0.3])
    n = e["cannes"]
    dec = rng.random() * 6.28
    jets = []
    for i in range(n):
        r = np.random.default_rng(e["graine"] * 100 + i)
        d = dirz(dec + 2 * math.pi * i / n + r.uniform(-0.3, 0.3))
        s = secteur(d)
        lat = croix(HAUT, d)
        h = H * r.uniform(0.58, 0.90) * (1.0 if i else 1.1)
        ec = R * r.uniform(0.30, 0.65)
        base = np.array([0.1, 0.05, H * 0.07]) + d * r0 * 0.4
        ax = branche(pl, [base, base + d * ec * 0.45 + lat * r.uniform(-1.2, 1.2) + HAUT * h * 0.33, d * ec * 0.60 + lat * r.uniform(-1.2, 1.2) + HAUT * h * 0.66, d * ec + HAUT * h],
                     r0 * r.uniform(0.55, 0.80), 0.06, niv, col, {f"B{s}": 1.0}, r, 0.9, (7, 4, 3), (10, 4, 2))
        for j, t in enumerate((0.45, 0.62, 0.78, 0.92, 1.0)):
            q = ax[min(len(ax) - 1, int(round(t * (len(ax) - 1))))]
            d2 = unit(d * r.uniform(0.3, 1.0) + lat * (1 if j % 2 else -1) * r.uniform(0.4, 1.1) + HAUT * r.uniform(0.15, 0.8))
            L = R * r.uniform(0.28, 0.48) * (1.15 - 0.4 * t)
            fin = q + d2 * L - HAUT * L * r.uniform(0.0, 0.25)
            mi = q + d2 * L * 0.55 + HAUT * L * 0.18
            if niv == 0 or (niv == 1 and j in (1, 3)):
                branche(pl, [q, mi, fin], 0.11, 0.02, niv, col, {f"B{s}": 1.0}, r, 0.85, (4, 3, 3), (4, 2, 1))
            jets.append((q, mi, fin, s, t, d, j))
    centre = np.array([0, 0, H * 0.52])
    for i, (q, mi, fin, s, t, d, j) in enumerate(jets):
        r = np.random.default_rng(e["graine"] * 1000 + i)
        fleuri = e["fleurs"] and r.random() < e["fleurs"] and t > 0.5
        nb = (25, 2, 1)[niv]
        if niv == 2 and (i % 5) not in (1, 3, 4):
            continue
        if niv == 1 and r.random() > part + 0.2:
            nb = 1
        for k in range(nb):
            u = (k + r.uniform(0.2, 0.9)) / nb
            pt = q + (mi - q) * min(1, 2 * u) + (fin - mi) * max(0, 2 * u - 1)
            dehors = unit(pt - centre)
            y = unit(unit(fin - q) * 0.6 + r.normal(0, 0.6, 3) + HAUT * 0.15 - HAUT * 0.9 * (r.random() < 0.45))
            nf = unit(dehors + r.normal(0, 0.55, 3) + HAUT * 0.3)
            taille = (R * 0.25, R * 0.52, R * 0.80)[niv] * r.uniform(0.8, 1.2)
            clair = 0.40 + 0.30 * u + 0.22 * dehors[2] + r.uniform(-0.15, 0.25)
            role, gr = c.role_de(niv, clair)
            cas = C_TAM[int(r.integers(2))] if niv == 0 else C_TAM[0] if niv == 1 else C_TAM_M
            if fleuri and (u > 0.25 or niv):
                role, gr = "Feuilles_fleur", r.uniform(0.90, 1.0)
                cas = C_TAMF[int(r.integers(2))]
            c.plumet(pl, role, pt - y * taille * 0.3, y, nf, taille * 0.80, taille, cas, gr, g.nuance(r, 0.2), dehors, s, 0.08 if niv == 0 else 0.0, r.random() < 0.5)


# ================================================================================================ olivier
def olivier(pl, e, niv, part):
    H, R, r0, zf, vieux = e["hauteur"], e["rayon"], e["tronc"], e["fourche"], e["creux"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["crevassee"]
    pl.haut = np.array([0, 0, zf * 0.6])
    n = (18, 8, 5)[niv] if vieux else (12, 6, 4)[niv]
    cotes = (36, 16, 7)[niv] if vieux else (14, 8, 5)[niv]
    pen = 0.5 if vieux else 0.8
    axe = courbe([[0, 0, -0.5], [0, 0, 0.4], [pen * 0.6, -0.2, zf * 0.42], [-pen * 0.3, 0.3, zf * 0.75], [pen * 0.2, 0.1, zf]], n)
    zs = [q[2] for q in axe]
    ray = []
    for z in zs:
        f = min(1, max(0, z / zf))
        ray.append(r0 * (1.0 + 0.55 * math.exp(-f * 6) - 0.28 * math.sin(f * 2.6) + 0.22 * lisse(0.7, 1.0, f) * vieux - 0.25 * f * (not vieux)) * (1 - 0.55 * lisse(0.72, 1.0, f) * vieux))
    bosses = [(rng.uniform(0, 6.28), rng.uniform(0.1, 0.9), rng.uniform(0.18, 0.34)) for _ in range(7 if vieux else 2)]

    def forme(i, a):
        f = min(1, max(0, zs[i] / zf))
        tw = a + f * (2.2 if vieux else 1.1)  # tronc vrillé
        k = 1 + (0.20 if vieux else 0.07) * math.sin(4 * tw) + (0.10 if vieux else 0.03) * math.sin(7 * tw + 1.3) + (0.45 if vieux else 0.15) * math.exp(-f * 8) * max(0, math.sin(3 * a + 0.7))
        ton = 1.0 - (0.30 if vieux else 0.10) * max(0, -math.sin(4 * tw))
        for ba, bf, bh in bosses:
            d = abs((a - ba + math.pi) % (2 * math.pi) - math.pi)
            k += bh * math.exp(-((d / 0.4) ** 2 + ((f - bf) / 0.11) ** 2))
        if vieux:  # le creux : une fente profonde face à -Y, assombrie au fond
            d = abs((a - CREUX_A + math.pi) % (2 * math.pi) - math.pi)
            w = math.exp(-(d / (0.24 + 0.34 * math.exp(-((f - 0.42) / 0.22) ** 2))) ** 4) * math.exp(-((f - 0.42) / 0.26) ** 4)
            k *= 1 - 0.85 * w
            ton *= 1 - 0.82 * min(1, w * 1.3)
        return max(0.12, k), ton

    # angle du repère de loft tourné vers -Y
    T = unit(axe[1] - axe[0])
    u = unit(croix(T, [0.31, 0.95, 0.05]))
    v = croix(T, u)
    CREUX_A = math.atan2(float(-v[1]), float(-u[1]))
    loft(pl, axe, ray, cotes, col, lambda i: melange("Base", "Haut", lisse(0.3, 1.0, zs[i] / zf)), forme, 2 if cotes >= 14 else 1)
    racines(pl, niv, r0 * 0.95, col, rng, 6 if vieux else 4, 1.0 if vieux else 1.2)
    top = axe[-1]
    M = e["maitresses"]
    dec = rng.random() * 6.28
    houppes = []
    for i in range(M):
        r = np.random.default_rng(e["graine"] * 100 + i)
        d = dirz(dec + 2 * math.pi * i / M + r.uniform(-0.3, 0.3))
        lat = croix(HAUT, d)
        s = i % S + 1
        pl.pivots[s] = top
        ec, h = R * r.uniform(0.45, 0.72), H * r.uniform(0.68, 0.80)
        bout = d * ec + HAUT * h
        p0 = top + d * r0 * 0.35 - HAUT * r0 * 0.7
        mil = (p0 + bout) / 2 + lat * r.uniform(-1.6, 1.6) * (R / 9) + HAUT * r.uniform(-0.2, 1.2) + d * r.uniform(-0.8, 0.8)
        ax = branche(pl, [p0, p0 + d * ec * 0.30 + HAUT * (h - p0[2]) * 0.22, mil, bout], r0 * (0.46 if vieux else 0.55), 0.10, niv, col, {f"B{s}": 1.0}, r, 0.95, (10, 5, 3), (10, 4, 2))
        houppes.append((bout, s, R * 0.34, i))
        for j, t in enumerate((0.45, 0.70)):
            q = ax[int(t * (len(ax) - 1))]
            fin = q + unit(d * 0.6 + lat * (1 if j else -1) + HAUT * 0.55) * R * r.uniform(0.30, 0.46)
            if niv < 2:
                branche(pl, [q, (q + fin) / 2 + HAUT * 0.3, fin], 0.07 + r0 * 0.09, 0.04, niv, col, {f"B{s}": 1.0}, r, 0.9, (5, 3, 3), (4, 2, 1))
            houppes.append((fin, s, R * 0.27, M + 2 * i + j))
    houppes.append((top * [1, 1, 0] + HAUT * H * 0.84, 1, R * 0.36, 99))
    branche(pl, [top - HAUT * 0.6, (top + houppes[-1][0]) / 2 + np.array([0.7, -0.4, 0]), houppes[-1][0]], r0 * 0.30, 0.06, niv, col, {"B1": 1.0}, rng, 0.9, (7, 4, 3), (6, 3, 2))
    for bout, s, rx, i in houppes:
        r = np.random.default_rng(e["graine"] * 1000 + i)
        if niv == 2 and i % 3 == 1 and i != 99:
            continue
        nb = (int(rx * 24) + 6, max(5, int(rx * 4.5 * part)), max(3, int(rx * 2.2 * part)))[niv]
        t = (0.7 + rx * 0.30, rx * 1.05, rx * 1.5)[niv]
        cas = C_OLIVE if niv == 0 else (C_OLIVE_M,)
        for k, ca in enumerate(cas):
            c.nuage(pl, e, niv, bout + HAUT * rx * 0.15, rx * (1.0, 0.95, 0.95)[niv], rx * 0.62, s, r, nb // len(cas), t, ca, 0.07)


# ================================================================================================ arbres de givre
def squelette(e):
    """Le même squelette pour les trois distances : liste de (points, r0, r1, profondeur, secteur, tronc)."""
    H, r0 = e["hauteur"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    nom = e["nom"]
    B = []

    def rec(p0, d, L, r, prof, s, maxi):
        lat = unit(croix(HAUT, d))
        autre = unit(croix(d, lat))
        coude = p0 + d * L * 0.5 + lat * rng.uniform(-0.18, 0.18) * L + autre * rng.uniform(-0.16, 0.16) * L
        fin = p0 + d * L + HAUT * L * rng.uniform(-0.05, 0.18) + lat * rng.uniform(-0.12, 0.12) * L
        B.append(([p0, coude, fin], r, r * 0.45 if prof < maxi else 0.02, prof, s))
        if prof >= maxi:
            return
        nb = 4 if prof < 2 else 3
        for i in range(nb):
            t = 0.35 + 0.65 * (i + rng.uniform(0.2, 0.8)) / nb if i < nb - 1 else 1.0
            q = p0 + (coude - p0) * min(1, 2 * t) + (fin - coude) * max(0, 2 * t - 1)
            a = i * g.GOLD + rng.uniform(0, 1)
            cote = lat * math.cos(a) + autre * math.sin(a)
            d2 = unit(unit(fin - coude) * (0.75 if t < 1 else 1.2) + cote * rng.uniform(0.6, 1.1) + HAUT * rng.uniform(0.0, 0.45))
            rec(q, d2, L * rng.uniform(0.48, 0.68), r * (0.62 - 0.20 * t), prof + 1, s, maxi)

    if nom == "givre_buisson":
        for i in range(7):
            d = dirz(i * g.GOLD + rng.uniform(-0.2, 0.2))
            rec(d * 0.3 + HAUT * 0.1, unit(d * rng.uniform(0.35, 0.95) + HAUT), H * rng.uniform(0.40, 0.58), r0 * rng.uniform(0.6, 1.0), 1, i % S + 1, 3)
        return None, B
    if nom == "givre_tordu":
        pts = [[0, 0, -0.5], [0, 0, 0.4], [2.2, 0.3, H * 0.20], [1.4, -0.9, H * 0.38], [-1.4, 0.2, H * 0.52], [-0.4, 0.9, H * 0.66], [2.4, 0.3, H * 0.74]]
        departs = [(0.34, 0.45), (0.52, 0.55), (0.66, 0.60), (0.80, 0.55), (0.92, 0.50), (1.0, 0.45)]
        Lb, rb = H * 0.34, 0.52
    else:
        pts = [[0, 0, -0.6], [0, 0, 0.5], [0.6, 0.2, H * 0.22], [-0.3, 0.6, H * 0.44], [0.4, -0.2, H * 0.66], [0.1, 0.2, H * 0.84]]
        departs = [(0.32, 0.50), (0.42, 0.55), (0.52, 0.55), (0.62, 0.52), (0.72, 0.50), (0.82, 0.45), (0.91, 0.40), (1.0, 0.42), (1.0, 0.35)]
        Lb, rb = H * 0.23, 0.58
    axe = courbe(pts, 24)
    dec = rng.random() * 6.28
    for i, (t, rr) in enumerate(departs):
        k = int(t * (len(axe) - 1))
        q = axe[k]
        a = dec + i * g.GOLD
        d = unit(dirz(a) + HAUT * (rng.uniform(0.3, 0.8) + (1.4 if t >= 1 else 0)))
        L = Lb * rng.uniform(0.75, 1.05) * (1.15 - 0.45 * t)
        rec(q - d * 0.3, d, L, r0 * rr * (1 - 0.45 * t) + 0.08, 1, i % S + 1, 3)
    return pts, B


def cone(pl, role, p0, p1, r, n, s, ton=1.0):
    """Glaçon ou pointe : cône fermé de la base p0 (rayon r) à la pointe p1."""
    p = pl.piece(role)
    d = unit(p1 - p0)
    u = unit(croix(d, [0.31, 0.95, 0.05]))
    v = croix(d, u)
    os_ = {f"B{s}": 1.0}
    A = []
    for k in range(n):
        a = 2 * math.pi * k / n
        o = u * math.cos(a) + v * math.sin(a)
        A.append(sommet(p, p0 + o * r, unit(o - d * 0.2), [ton] * 3, c.uv(C_GLACE, k / n, 0.2), os_))
    pointe_ = sommet(p, p1, d, [1.0] * 3, c.uv(C_GLACE, 0.5, 0.8), os_)
    fond = sommet(p, p0, -d, [ton * 0.9] * 3, c.uv(C_GLACE, 0.5, 0.5), os_)
    for k in range(n):
        a, b = A[k], A[(k + 1) % n]
        mil = (p.P[a] + p.P[b]) / 2 - p0
        p.tri(a, b, pointe_, mil)
        p.tri(fond, a, b, -d)


def cristal(pl, p0, d, L, r, n, s, ton):
    """Prisme à pointe : facettes franches (sommets propres à chaque face)."""
    p = pl.piece("Cristaux")
    d = unit(d)
    u = unit(croix(d, [0.31, 0.95, 0.05]))
    v = croix(d, u)
    os_ = {f"B{s}": 1.0} if s else {"Base": 1.0}
    B = [p0 + (u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n)) * r * 0.7 for k in range(n)]
    M = [p0 + d * L * 0.72 + (q - p0) * 1.35 for q in B]
    tip = p0 + d * L

    def face(P, dehors, f):
        nm = unit(croix(P[1] - P[0], P[2] - P[0]))
        if float(nm @ dehors) < 0:
            nm = -nm
        I = [sommet(p, q, nm, [min(1.0, ton * f)] * 3, c.uv(C_GLACE, 0.2 + 0.2 * i, 0.3 + 0.15 * i), os_) for i, q in enumerate(P)]
        for i in range(1, len(I) - 1):
            p.tri(I[0], I[i], I[i + 1], nm)

    for k in range(n):
        j = (k + 1) % n
        dehors = (B[k] + B[j]) / 2 - p0
        f = 0.72 + 0.28 * (k % 2)
        face([B[k], B[j], M[j], M[k]], dehors, f)
        face([M[k], M[j], tip], dehors + d * r, f * 1.15)
    face(B[::-1], -d, 0.7)


def givre(pl, e, niv, part):
    H, r0 = e["hauteur"], e["tronc"]
    pts, B = squelette(e)
    rng = np.random.default_rng(e["graine"] + 1)
    col = COLONNES["fissuree"]
    pl.haut = np.array([0, 0, H * 0.35])
    for s in range(1, S + 1):
        pl.pivots[s] = np.array([0, 0, H * 0.45])
    if pts:
        axe = courbe(pts, (26, 12, 5)[niv])
        zm = axe[-1][2]
        ray = [r0 * max(0.28, 1 - 0.75 * max(0, q[2]) / zm) for q in axe]
        c.fut(pl, axe, ray, (16, 8, 5)[niv], col, lambda i: melange("Base", "Haut", lisse(0.2, 0.9, axe[i][2] / zm)), evase(r0, 2.0), 0.14 if niv == 0 else 0, (2, 1, 1)[niv])
        racines(pl, niv, r0, col, rng, 6, 1.3)
    else:
        c.fut(pl, courbe([[0, 0, -0.4], [0, 0, 0.3], [0, 0, 0.8]], 3 - niv), [0.75] * (3 - niv) + [0.45], (10, 6, 4)[niv], col, lambda i: {"Base": 1.0}, evase(0.5, 1.0), 0.12, 1)
        racines(pl, niv, 0.6, col, rng, 5, 1.4)
    buisson = not pts
    ordre = sorted(range(len(B)), key=lambda i: -B[i][1])
    n_bois = (len(B), int(len(B) * 0.30 * part), int(len(B) * 0.085 * part))[niv]
    garde = set(ordre[:n_bois])
    for i, (p3, ra, rb, prof, s) in enumerate(B):
        r = np.random.default_rng(e["graine"] * 100 + i)
        os_ = {f"B{s}": 1.0}
        if i in garde:
            branche(pl, p3, ra, rb, niv, col, os_, r, 0.97, ((8, 5, 3)[min(2, prof - 1)], 3, 3), ((6, 4, 3)[min(2, prof - 1)], 2, 1))
        p0, mil, fin = p3
        le = lambda u: p0 + (mil - p0) * min(1, 2 * u) + (fin - mil) * max(0, 2 * u - 1)
        # stalactites courtes sous les branches
        chance = (0.75, 0.16 * part, 0.035 * part)[niv]
        for k in range((2 if buisson else 4 if prof < 3 else 2) if niv == 0 else 1):
            if r.random() > chance or prof > 2 and niv == 2:
                continue
            u = r.uniform(0.15, 0.95)
            rl = ra + (rb - ra) * u
            L = r.uniform(0.45, 1.25) * (0.65 if buisson else 1.0) * (1.0, 1.3, 2.0)[niv]
            q = le(u) - HAUT * rl * 0.5
            cone(pl, "Glace", q, q - HAUT * L + np.array([r.uniform(-0.05, 0.05), 0, 0]), min(0.17, 0.06 + L * 0.08) * (1.0, 1.2, 1.7)[niv], (5, 3, 3)[niv], s)
        # brindilles de givre au bout
        if prof == 3:
            garder = (1.0, 0.55 * part, 0.20 * part)[niv]
            if r.random() < garder:
                d = unit(fin - mil)
                t = (1.5 if buisson else 2.5) * r.uniform(0.8, 1.2) * (1.0, 1.35, 2.1)[niv]
                for roul in ((-0.9, 0.9) if niv == 0 else (0.0,)):
                    y = unit(d + r.normal(0, 0.3, 3))
                    nf = unit(HAUT + croix(HAUT, d) * (roul + r.uniform(-0.4, 0.4)) + r.normal(0, 0.2, 3))
                    c.plumet(pl, "Feuilles_givre", fin - d * t * 0.45, y, nf, t * 0.9, t, C_GIVRE[int(r.integers(2))], r.uniform(0.86, 1.0), (0.96, 0.98, 1.0), unit(d + HAUT), s, 0.0, r.random() < 0.5)
        # cristaux aux fourches
        if prof <= 2 and r.random() < (0.55, 0.22 * part, 0.10 * part)[niv]:
            for k in range((4, 2, 1)[niv]):
                d = unit(HAUT * r.uniform(0.3, 1.0) + r.normal(0, 0.6, 3))
                L = r.uniform(0.55, 1.2) * (0.6 if buisson else 1.0) * (1.0, 1.2, 1.8)[niv]
                cristal(pl, le(0.05 if prof > 1 else r.uniform(0.3, 0.9)), d, L, L * 0.16, (6, 4, 3)[niv], s, r.uniform(0.85, 1.0))
    # gerbes de cristaux au pied
    for k in range((16, 7, 3)[niv]):
        r = np.random.default_rng(e["graine"] * 7 + k)
        a = k * g.GOLD
        dist = (0.6 if buisson else r0 * 1.7) * r.uniform(0.8, 1.6)
        d = unit(dirz(a) * r.uniform(0.2, 0.8) + HAUT)
        L = r.uniform(0.7, 2.2) * (0.6 if buisson else 1.0) * (1.0, 1.1, 1.6)[niv]
        cristal(pl, dirz(a) * dist - HAUT * 0.25, d, L, L * 0.17, (6, 4, 3)[niv], 0, r.uniform(0.82, 1.0))
    # givre posé : dessus blanc, dessous plus gris
    p = pl.piece("Tronc")
    for i in range(len(p.P)):
        nz = float(unit(p.N[i])[2])
        k = lisse(-0.35, 0.65, nz + 0.25 * math.sin(p.P[i][0] * 3.1 + p.P[i][2] * 2.3))
        p.RGB[i] = [min(1.0, a + (b - a) * k) for a, b in zip((0.56, 0.56, 0.60), (1.0, 1.0, 1.0))]


# ================================================================================================ export
GENRES = {"pin": pin, "tamaris": tamaris, "olivier": olivier, "givre": givre}


def batir(nom, niv):
    e = dict(FORMES[nom], nom=nom)
    for part in (1.0, 0.92, 0.84, 0.76, 0.68, 0.60, 0.52, 0.44, 0.36, 0.28, 0.20):
        pl = g.Plante(nom + SUFFIXES[niv], niv, S)
        GENRES[e["genre"]](pl, e, niv, part)
        t = pl.tris()
        if sum(t.values()) <= BUDGET.get(niv, 10 ** 9):
            assert max(t.values()) <= 10000, (nom, t)
            return pl
    raise SystemExit(f"{nom} niveau {niv} : {t}, hors budget")


def collisions(pl, e):
    """Fût en trois boîtes le long du bois (repère Blender : Z en haut)."""
    if e["genre"] == "tamaris" or e.get("nom") == "givre_buisson":
        r = e["tronc"]
        return [dict(centre=[0, 0, round(e["hauteur"] * 0.12, 2)], taille=[round(2.4 * r, 2), round(2.4 * r, 2), round(e["hauteur"] * 0.24, 2)])]
    haut = e.get("fourche", e["hauteur"] * 0.66)
    P = np.array(pl.piece("Tronc").P)
    out = []
    pen = e.get("cime", (0, 0))[0] * e.get("vent", 0)
    pts = courbe([[0, 0, 0], [pen * 0.22, 0, e["hauteur"] * 0.24], [pen * 0.55, 0, e["hauteur"] * 0.48], [pen * 0.8, 0, e["hauteur"] * 0.66]], 40)
    for i in range(3):
        z0, z1 = haut * i / 3, haut * (i + 1) / 3
        x = float(np.interp((z0 + z1) / 2, [q[2] for q in pts], [q[0] for q in pts])) if pen else 0.0
        r = e["tronc"] * (1 - 0.45 * (z0 + z1) / 2 / max(haut, e["hauteur"] * 0.8))
        out.append(dict(centre=[round(x, 2), 0, round((z0 + z1) / 2, 2)], taille=[round(1.8 * r, 2), round(1.8 * r, 2), round(z1 - z0, 2)]))
    return out


def lot(noms):
    os.makedirs(DOSSIER, exist_ok=True)
    chemin = os.path.join(DOSSIER, "manifeste.json")
    man = json.load(open(chemin)) if os.path.exists(chemin) else {}
    M = {m["nom"]: m for m in man.get("modeles", [])}
    for nom in noms:
        e = dict(FORMES[nom], nom=nom)
        A = [batir(nom, n) for n in range(3)]
        P = np.array([p for q in A[0].pieces.values() for p in q.P])
        roles = sorted({r for a in A for r, q in a.pieces.items() if q.I})
        M[nom] = dict(nom=nom, fichier=nom + ".glb", lods=[nom + "_LOD1.glb", nom + "_LOD2.glb"], poids=e["poids"],
                      taille=[round(float(v), 2) for v in P.max(0) - P.min(0)], hauteur=round(float(P[:, 2].max()), 2),
                      triangles={k: dict(total=sum(a.tris().values()), **a.tris()) for k, a in zip(("proche", "moyen", "loin"), A)},
                      couleurs_defaut={r: list(e["couleurs"][r]) for r in roles},
                      matieres={r: {"Tronc": "Wood", "Glace": "Ice", "Cristaux": "Glass"}.get(r, "Grass") for r in roles},
                      textures={r: "ecorces_couleur.png" if r == "Tronc" else "rameaux_d.png" for r in roles},
                      double_face=True, collisions=collisions(A[0], e))
        for n, pl in enumerate(A):
            g.ecrire_glb(os.path.join(DOSSIER, nom + SUFFIXES[n] + ".glb"), [pl], avec_os=n == 0)
        print(nom, [sum(a.tris().values()) for a in A], "max pièce", max(A[0].tris().values()), "haut", M[nom]["hauteur"], "large", M[nom]["taille"][:2], flush=True)
    man = dict(version=1, domaine="arbres_cote_givre", unite="1 unité = 1 stud, Z haut, pied à z = 0 (GLB : Y haut)",
               couleurs="Couleur vue = couleurs_defaut x texture (gris + alpha, coupure à 0,5) x couleur de sommet (COLOR_0, sRGB direct).",
               textures_source="art/export/vegetation (rameaux_d.png, ecorces_couleur.png, ecorces_relief.png)",
               distances="proche (avec os) jusqu'à 60 studs ; _LOD1 jusqu'à 180 ; _LOD2 au-delà",
               modeles=[M[n] for n in FORMES if n in M])
    json.dump(man, open(chemin, "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    if sys.argv[1] == "atlas":
        atlas()
    else:
        lot(sys.argv[2:] or list(FORMES))
