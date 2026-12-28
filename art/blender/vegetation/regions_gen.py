"""Arbres et plantes des régions (demandes 3D n° 14, 30, 31) : Mer de Sable, Steppes d'Ocre, Verte Démesure,
Basses-Fanges, Terres de Braise, Confins Brisés. Reprend les outils de cote_givre_gen.py, conifere_gen.py et plantes_gen.py.

    python3 regions_gen.py atlas          -> art/export/vegetation/rameaux_e.png (gris + alpha)
    python3 regions_gen.py glb [nom ...]  -> art/export/carte/arbres_regions/ : <nom>.glb (proche, os), _LOD1, _LOD2, manifeste

Repère : Z en haut, studs, sol (ou eau) à z = 0, racines enterrées jusqu'à z = -1. 10 000 triangles au plus par pièce.
"""
import json
import math
import os
import sys

import numpy as np

import conifere_gen as c
import cote_givre_gen as cg
import plantes_gen as g
from plantes_gen import COLONNES, HAUT, lisse, melange, sommet, croix, unit
from arbres_gen import courbe

VEG = c.OUT
ATLAS = os.path.join(VEG, "rameaux_e.png")
DOSSIER = os.path.join(VEG, "..", "carte", "arbres_regions")
S = 3
SUFFIXES = ("", "_LOD1", "_LOD2")
BAS = -1.0

# cases 4 x 4 de rameaux_e.png
C_PALME, C_PALME_S, C_CYPRES, C_ACACIA, C_LARGE, C_BAMBOU, C_MOUSSE, C_LIANE = 0, 1, 2, 3, 4, 5, 6, 7
C_PALET, C_NENUPHAR, C_LAME, C_VIOLET, C_MASSE, C_PLEIN = 8, 9, 10, 11, 12, 13


# ================================================================================================ atlas
def atlas():
    import planche2 as p2
    pf = p2.pf
    pf.DEMI["foliole_p"] = [(0, 0), (0.055, 0.15), (0.05, 0.60), (0, 1)]
    pf.DEMI["ecaille"] = [(0, 0), (0.22, 0.35), (0.12, 0.75), (0, 1)]
    pf.DEMI["pinnule"] = [(0, 0), (0.16, 0.18), (0.17, 0.75), (0, 1)]
    pf.DEMI["large"] = [(0, 0), (0.20, 0.16), (0.30, 0.45), (0.22, 0.76), (0.05, 0.92), (0, 1)]
    pf.DEMI["bambou"] = [(0, 0), (0.072, 0.18), (0.068, 0.50), (0.03, 0.80), (0, 1)]
    pf.DEMI["ronde"] = [(0, 0), (0.22, 0.14), (0.31, 0.50), (0.24, 0.82), (0, 1)]
    pf.DEMI["epine"] = [(0, 0), (0.10, 0.20), (0.34, 0.28), (0.14, 0.42), (0.28, 0.58), (0.09, 0.66), (0, 1)]

    def brin(img, T, x, y, a, L, pli, larg, ton, n=8):
        pts = [(x, y)]
        for i in range(1, n + 1):
            b = a + pli * i / n
            x, y = min(0.95, max(0.05, x + math.sin(b) * L / n)), min(0.96, max(0.04, y - math.cos(b) * L / n))
            pf.tige(img, (T * pts[-1][0], T * pts[-1][1]), (T * x, T * y), max(1, T * larg * (1 - 0.7 * i / n)), ton)
            pts.append((x, y))
        return pts

    def feuille(img, forme, x, y, a, t, ton, ss, ombre=0.25):
        T = img.shape[0]
        pf.poser_feuille(img, forme, T * x, T * y, a, T * t, min(1.0, ton), ss, ombre)

    def palme(img, rng, ss, sec=False):
        T = img.shape[0]
        for i in range(30):
            y = 0.95 - 0.86 * i / 30
            L = 0.46 * math.sin(math.pi * (0.12 + 0.8 * i / 30)) + 0.08
            for s in (-1, 1):
                if sec and rng.random() < 0.18:
                    continue
                a = s * (1.15 - 0.6 * i / 30) + rng.uniform(-0.08, 0.08)
                feuille(img, "foliole_p", 0.5, y + rng.uniform(-0.01, 0.01), a, L * rng.uniform(0.85, 1.05), rng.uniform(0.75, 1.0), ss, 0.2)
        brin(img, T, 0.5, 0.99, 0.0, 0.92, 0.0, 0.028, 0.72)

    def cypres(img, rng, ss):
        T = img.shape[0]
        for i in range(19):
            u = i / 18
            a = (1 if i % 2 else -1) * rng.uniform(0.15, 0.55) * (1 - 0.6 * u)
            r = brin(img, T, 0.5 + rng.uniform(-0.04, 0.04), 0.94 - 0.55 * u, a, rng.uniform(0.22, 0.38), -a * 0.4, 0.012, 0.55)
            for x, y in r[1:]:
                for _ in range(6):
                    feuille(img, "ecaille", x + rng.uniform(-0.035, 0.035), y + rng.uniform(-0.02, 0.02), a + rng.uniform(-0.6, 0.6), rng.uniform(0.04, 0.075), rng.uniform(0.62, 1.0), ss, 0.2)

    def acacia(img, rng, ss):
        T = img.shape[0]
        for i in range(30):
            a, q = rng.uniform(0, 6.28), math.sqrt(rng.random())
            x, y = 0.5 + 0.33 * q * math.cos(a), 0.5 + 0.32 * q * math.sin(a)
            b = rng.uniform(0, 6.28)
            r = brin(img, T, x, y, b, rng.uniform(0.12, 0.19), rng.uniform(-0.6, 0.6), 0.004, 0.55, 7)
            ton = rng.uniform(0.75, 1.0)
            for j, (px, py) in enumerate(r[1:]):
                for s in (-1, 1):
                    feuille(img, "pinnule", px, py, b + s * 1.25, 0.042, ton * rng.uniform(0.9, 1.1), ss, 0.15)

    def large(img, rng, ss, n=34, t=0.24, ray=0.34):
        T = img.shape[0]
        for i in range(n):
            a, q = i * 2.4, math.sqrt((i + 0.5) / n)
            x, y = 0.5 + ray * q * math.cos(a) * 0.95, 0.5 + ray * q * math.sin(a)
            d = a + math.pi / 2 + rng.uniform(-0.7, 0.7)
            feuille(img, "large", x - math.sin(d) * t * 0.3, y + math.cos(d) * t * 0.3, d, t * rng.uniform(0.8, 1.15), rng.uniform(0.66, 1.0), ss, 0.35)
            pf.tige(img, (T * x - math.sin(d) * T * t * 0.25, T * y + math.cos(d) * T * t * 0.25), (T * x + math.sin(d) * T * t * 0.4, T * y - math.cos(d) * T * t * 0.4), max(1, T * 0.004), 0.98)

    def bambou(img, rng, ss):
        T = img.shape[0]
        axe = brin(img, T, 0.5, 0.98, rng.uniform(-0.1, 0.1), 0.62, rng.uniform(-0.3, 0.3), 0.012, 0.6, 9)
        for i in range(2, 10, 2):
            x, y = axe[i]
            for sx in (-1, 1):
                a = sx * rng.uniform(0.45, 1.25)
                r = brin(img, T, x, y, a, rng.uniform(0.04, 0.12), 0.0, 0.006, 0.6, 2)
                feuille(img, "bambou", r[-1][0], r[-1][1], a + rng.uniform(-0.3, 0.3), rng.uniform(0.24, 0.36), rng.uniform(0.70, 1.0), ss, 0.25)
        for a in (-0.4, 0.05, 0.45):
            feuille(img, "bambou", axe[-1][0], axe[-1][1], a, rng.uniform(0.24, 0.32), rng.uniform(0.8, 1.0), ss, 0.25)

    def mousse(img, rng, ss):
        T = img.shape[0]
        for i in range(120):
            x = rng.uniform(0.07, 0.93)
            y, L = rng.uniform(0.0, 0.10), rng.uniform(0.25, 0.92) * (1 - 0.6 * abs(x - 0.5))
            ton = rng.uniform(0.66, 1.0)
            px = x
            for j in range(1, 14):
                nx, ny = px + rng.uniform(-0.014, 0.014), y + L / 13
                pf.tige(img, (T * px, T * y), (T * nx, T * ny), max(1, T * 0.007 * (1 - j / 18)), ton)
                if j % 2:
                    feuille(img, "ecaille", nx, ny, math.pi + rng.uniform(-0.8, 0.8), rng.uniform(0.02, 0.045), ton, ss, 0.1)
                px, y = nx, ny

    def liane(img, rng, ss):
        T = img.shape[0]
        for x0 in (0.30, 0.52, 0.72):
            x, L = x0, rng.uniform(0.6, 0.95)
            y = 0.02
            for j in range(16):
                nx, ny = x + rng.uniform(-0.03, 0.03), y + L / 16
                pf.tige(img, (T * x, T * y), (T * nx, T * ny), max(1, T * 0.012), 0.5)
                for s in (-1, 1):
                    if rng.random() < 0.8:
                        feuille(img, "ronde", nx, ny, math.pi - s * rng.uniform(0.5, 1.4), rng.uniform(0.07, 0.13) * (1 - 0.3 * j / 16), rng.uniform(0.7, 1.0), ss)
                x, y = nx, ny

    def palet(img, rng, ss):
        T = img.shape[0]
        for i in range(120):
            a, q = rng.uniform(0, 6.28), math.sqrt(rng.random())
            x, y = 0.5 + 0.35 * q * math.cos(a), 0.5 + 0.33 * q * math.sin(a)
            feuille(img, "ronde", x, y, a + math.pi / 2 + rng.uniform(-0.9, 0.9), rng.uniform(0.09, 0.14), rng.uniform(0.62, 1.0), ss, 0.3)

    def nenuphar(img, rng, ss):
        T = img.shape[0]
        y, x = np.mgrid[0:T, 0:T].astype(np.float32) / T - 0.5
        r, a = np.hypot(x, y), np.arctan2(y, x)
        v = 0.84 + 0.10 * r + 0.14 * (np.abs(np.sin(a * 8 + 0.3 * np.sin(r * 30))) < 0.10 + 0.012 / (r + 0.05)) - 0.10 * (r > 0.44)
        img[..., 0] = np.clip(v, 0, 1)
        img[..., 1] = 1

    def lame(img, rng, ss):
        T = img.shape[0]
        x = np.arange(T) / T
        img[..., 0] = np.clip(0.88 + 0.07 * np.sin(x * 95) + 0.05 * np.sin(x * 37 + 1), 0, 1)[None, :]
        img[..., 1] = 1

    def violet(img, rng, ss):
        T = img.shape[0]
        for i in range(5):
            a = -1.4 + 2.8 * (i + rng.uniform(0.2, 0.8)) / 5
            r = brin(img, T, 0.5, 0.92, a, rng.uniform(0.35, 0.62), -a * rng.uniform(0.1, 0.7), 0.012, 0.35)
            for j in (3, 5, 8):
                feuille(img, "epine", r[j][0], r[j][1], a + rng.choice((-1, 1)) * rng.uniform(0.5, 1.4), rng.uniform(0.14, 0.23), rng.uniform(0.7, 1.0), ss)

    def masse(img, rng, ss):
        T = img.shape[0]
        for i in range(330):
            a, q = rng.uniform(0, 6.28), math.sqrt(rng.random())
            x, y = 0.5 + 0.37 * q * math.cos(a), 0.5 + 0.36 * q * math.sin(a)
            feuille(img, "ronde", x, y, rng.uniform(0, 6.28), rng.uniform(0.07, 0.12), rng.uniform(0.62, 1.0) * (1.08 - 0.2 * y), ss, 0.25)

    D = {0: palme, 1: lambda i, r, s: palme(i, r, s, True), 2: cypres, 3: acacia, 4: large, 5: bambou, 6: mousse, 7: liane,
         8: palet, 9: nenuphar, 10: lame, 11: violet, 12: masse, 13: cg_glace}
    p2.planche(ATLAS, graine=317, dessins=D)


def cg_glace(img, rng, ss):
    T = img.shape[0]
    x = np.arange(T) / T
    img[..., 0] = np.clip(0.86 + 0.07 * np.sin(x * 61) + 0.06 * np.sin(x * 23 + 1.7), 0, 1)[None, :]
    img[..., 1] = 1.0


# ================================================================================================ outils
def v3(*a):
    return np.array(a, float)


def dirz(a):
    return np.array([math.cos(a), math.sin(a), 0.0])


def os_(s):
    return {f"B{s}": 1.0} if s else {"Base": 1.0}


def le(pts, t):
    """Point à la fraction t d'une polyligne (par indice)."""
    u = min(1.0, max(0.0, t)) * (len(pts) - 1)
    i = min(int(u), len(pts) - 2)
    return pts[i] + (pts[i + 1] - pts[i]) * (u - i)


def tri_uv(pl, role, P, case, UV, tons, s, nm=None, w=None):
    """Petit polygone convexe à sommets propres (éventail), orienté vers nm."""
    p = pl.piece(role)
    if nm is None:
        nm = unit(croix(P[1] - P[0], P[-1] - P[0]))
        if nm[2] < 0:
            nm = -nm
    I = [sommet(p, q, nm, [min(1.0, t)] * 3, c.uv(case, u, v), w[i] if w else os_(s)) for i, (q, (u, v), t) in enumerate(zip(P, UV, tons))]
    for i in range(1, len(I) - 1):
        p.tri(I[0], I[i], I[i + 1], nm)


def fuseau(pl, role, pts, rays, n, s, ton=1.0, case=C_PLEIN, w=None):
    """Tube fermé à section ronde (braises, tiges, massettes, fruits) : normales dehors."""
    p = pl.piece(role)
    T = [unit(pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]) for i in range(len(pts))]
    u = unit(croix(T[0], [0.31, 0.95, 0.05]))
    A = []
    for i, q in enumerate(pts):
        u = unit(u - T[i] * float(u @ T[i]))
        v = croix(T[i], u)
        an = []
        for k in range(n):
            d = u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n)
            an.append(sommet(p, q + d * rays[i], d, [ton] * 3, c.uv(case, k / n, 0.1 + 0.8 * i / len(pts)), w(i) if w else os_(s)))
        A.append(an)
    for i in range(len(pts) - 1):
        for k in range(n):
            a, b, cc, d = A[i][k], A[i][(k + 1) % n], A[i + 1][(k + 1) % n], A[i + 1][k]
            m = (p.P[a] + p.P[b] + p.P[cc] + p.P[d]) / 4 - (pts[i] + pts[i + 1]) / 2
            p.tri(a, b, cc, m)
            p.tri(a, cc, d, m)
    for i, sens in ((0, -1), (len(pts) - 1, 1)):
        m = sommet(p, pts[i] + T[i] * sens * rays[i] * 0.6, T[i] * sens, [ton] * 3, c.uv(case, 0.5, 0.5), w(i) if w else os_(s))
        for k in range(n):
            p.tri(m, A[i][k], A[i][(k + 1) % n], T[i] * sens)


def bois(pl, pts, r0, r1, col, s, rng, niv, cotes=(8, 5, 3), anneaux=(7, 3, 2), gris=0.92, poids=None):
    """Branche (tube à écorce fermé en pointe) ; rend sa polyligne."""
    ax = courbe(pts, anneaux[niv])
    c.tube(pl, ax, list(np.linspace(r0, r1, len(ax))), cotes[niv], col, poids or (lambda k: os_(s)), rng, gris=gris)
    return ax


def racines(pl, niv, r0, col, rng, n=5, long_=1.0, ep=0.42, gris=0.9):
    if niv == 2:
        return
    dec = rng.random() * 6.28
    for i in range(n):
        a = dec + 2 * math.pi * i / n + rng.uniform(-0.25, 0.25)
        d, tr = dirz(a), dirz(a + 1.57) * rng.uniform(-0.6, 0.6)
        L = r0 * rng.uniform(1.2, 2.2) * long_
        r = courbe([d * r0 * 0.5 + HAUT * r0 * 0.9, d * r0 * 1.2 + tr * 0.2 + HAUT * r0 * 0.34, d * (r0 * 1.2 + L * 0.55) + tr * L * 0.3 + HAUT * 0.05,
                    d * (r0 * 1.2 + L) + tr * L * 0.55 + HAUT * BAS * 0.85], 5 - 2 * niv)
        c.tube(pl, r, list(np.linspace(r0 * ep, 0.05, len(r))), 7 - 3 * niv, col, lambda k: {"Base": 1.0}, rng, gris=gris)


def fut(pl, axe, ray, cotes, col, poids, forme=None, reps=2):
    cg.loft(pl, axe, ray, max(3, cotes - cotes % reps), col, poids, forme, reps)  # tour complet : côtés multiples de reps


def teinter(pl, debut, f):
    """Recolore les sommets du bois ajoutés depuis `debut` : f(position, normale) -> (r, v, b) multiplicateurs."""
    p = pl.piece("Tronc")
    for i in range(debut, len(p.P)):
        p.RGB[i] = [min(1.0, a * b) for a, b in zip(p.RGB[i], f(p.P[i], p.N[i]))]


ROLES = ("Feuilles_ombre", "Feuilles_milieu", "Feuilles_lumiere")


def houppe(pl, niv, centre, rx, rz, s, r, n, t, cas, centre_nm=None, plat=0.5, clair=0.0, roles=None, jitter=0.7):
    """Bouquet de cartes sur un ellipsoïde ; plat : part de la face tournée vers le ciel (houppiers en parasol)."""
    for i in range(n):
        u = 1 - 2 * (i + 0.5) / n
        a = i * g.GOLD + r.uniform(-0.4, 0.4)
        q = math.sqrt(max(0.0, 1 - u * u))
        v = v3(q * math.cos(a), q * math.sin(a), u)
        prof = r.uniform(0.6, 1.0) if i % 4 else r.uniform(0.15, 0.5)
        pos = centre + v * v3(rx, rx, rz) * prof
        nf = unit(v * [1, 1, 0.8] + HAUT * plat + r.normal(0, jitter * 0.5, 3))
        y = unit(croix(nf, unit(r.normal(0, 1, 3))))
        val = 0.45 + 0.42 * u + clair + r.uniform(-0.14, 0.14)
        role, gr = c.role_de(niv, val)
        if roles:
            role = roles[ROLES.index(role)]
        tt = t * r.uniform(0.8, 1.2)
        case = cas[int(r.integers(len(cas)))]
        c.plumet(pl, role, pos - y * tt / 2, y, nf, tt, tt, case, gr, g.nuance(r, 0.25), unit(v + HAUT * 0.4), s, 0.0, r.random() < 0.5)


def bande(pl, role, pts, larg, lats, case, ton, teinte, s, pli=0.0, souple=0.9):
    """Ruban le long d'une courbe (palme, lame) : deux moitiés en V si pli, image à pointe en haut."""
    p = pl.piece(role)
    n = len(pts)
    R = []
    for i, q in enumerate(pts):
        u = i / (n - 1)
        lat = lats[i] if isinstance(lats, list) else lats
        T = unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
        haut = unit(croix(lat, T))
        if haut[2] < 0:
            haut = -haut
        w = larg(u) if callable(larg) else larg
        rang = []
        for sx in ((-1, 0, 1) if pli else (-1, 1)):
            pos = q + lat * sx * w / 2 + haut * (pli * w / 2 if sx == 0 else 0)
            nm = unit(haut + lat * sx * 0.35 + HAUT * 0.4)
            f = ton * (0.78 + 0.22 * u)
            rang.append(sommet(p, pos, nm, [min(1.0, f * t) for t in teinte], c.uv(case, 0.5 + sx / 2, 1 - u), g.feuilles_os(s, souple * u) if s else {"Base": 1.0}))
        R.append((rang, haut))
    for (a, h), (b, _) in zip(R, R[1:]):
        for k in range(len(a) - 1):
            p.tri(a[k], a[k + 1], b[k + 1], h)
            p.tri(a[k], b[k + 1], b[k], h)


# ================================================================================================ palmiers
def palmier(pl, e, niv, part):
    H, r0, pen = e["hauteur"], e["tronc"], e["penche"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["ecailles"]
    zt = H * 0.82
    pts = [[0, 0, BAS], [0, 0, 0.4], [pen * 0.22, 0.1, zt * 0.28], [pen * 0.60, -0.1, zt * 0.60], [pen, 0, zt]] if pen > 1 else \
          [[0, 0, BAS], [0, 0, 0.4], [0.4, 0.1, zt * 0.33], [0.55, -0.2, zt * 0.66], [0.2, 0, zt]]
    n = (30, 9, 5)[niv]
    axe = courbe(pts, n)
    zs = [q[2] for q in axe]
    ray = [r0 * (1 + 0.55 * math.exp(-max(0, z) * 0.9) - 0.22 * lisse(0, 0.5, z / zt) + 0.22 * lisse(0.86, 1.0, z / zt)) for z in zs]

    def forme(i, a):  # cicatrices des anciennes palmes : anneaux en dents de scie, en quinconce
        if niv:
            return 1.0, 0.95
        dent = (i + (0.5 if int(a / (2 * math.pi) * 8) % 2 else 0)) % 2
        return 1.0 + 0.16 * dent + 0.04 * math.sin(3 * a), 0.72 + 0.28 * dent

    fut(pl, axe, ray, (14, 7, 4)[niv], col, lambda i: melange("Base", "Haut", lisse(0.2, 0.95, zs[i] / zt)), forme, 2 if niv == 0 else 1)
    racines(pl, niv, r0, col, rng, 9, 0.7, 0.24)
    tete = axe[-1].copy()
    pl.haut = le(axe, 0.6)
    for s in range(1, S + 1):
        pl.pivots[s] = tete
    # manchon de palmes coupées sous la couronne
    for i in range((21, 8, 0)[niv]):
        a = i * g.GOLD
        d = dirz(a)
        z = rng.uniform(-2.6, 0.2)
        p0 = tete + HAUT * z + d * r0 * 0.7
        c.tube(pl, [p0, p0 + d * 0.55 + HAUT * 0.55, p0 + d * 0.75 + HAUT * 1.15], [0.30, 0.17, 0.03], (5, 3, 3)[niv], col, lambda k: {"Haut": 1.0}, rng, gris=0.8)
    # palmes
    nf_ = (23, 18, 18)[niv]
    seches = (7, 4, 2)[niv]
    if niv:
        nf_, seches = max(8, int(nf_ * min(1, part * 1.2))), max(1, int(seches * part))
    total = nf_ + seches
    for i in range(total):
        r = np.random.default_rng(e["graine"] * 100 + i)
        sec = i >= nf_
        a = i * g.GOLD + r.uniform(-0.2, 0.2)
        d, s = dirz(a), i % S + 1
        lat = dirz(a + 1.5708)
        k = (i % nf_) / nf_  # 0 : palmes jeunes dressées ; 1 : vieilles palmes tombantes
        L = H * r.uniform(0.31, 0.37) * (0.82 if sec else 1.0)
        el = (-0.5 - r.random() * 0.5) if sec else 1.30 - 1.35 * k + r.uniform(-0.12, 0.12)
        p0 = tete + d * 0.5 + HAUT * (0.9 - 1.5 * k if not sec else -1.2)
        v1 = d * math.cos(el) + HAUT * math.sin(el)
        p1 = p0 + v1 * L * 0.52
        p2_ = p1 + unit(v1 * 0.6 + d * 0.5 - HAUT * (0.45 + 0.5 * k)) * L * 0.33
        p3 = p2_ + unit(d * 0.45 - HAUT * (0.8 + 0.4 * k)) * L * 0.22
        if sec:
            p3 = p2_ - HAUT * L * 0.25
        ax = courbe([p0, p1, p2_, p3], (10, 4, 2)[niv])
        role = "Feuilles_seche" if sec else ROLES[min(2, int((1 - k) * 2.2 + r.random()))]
        gr = r.uniform(0.86, 1.0)
        tn = g.nuance(r, 0.3)
        if niv == 0:
            rach = ax[: len(ax) - 1]
            c.tube(pl, rach, list(np.linspace(0.17, 0.05, len(rach))), 3, COLONNES["lisse"], lambda j: g.feuilles_os(s, 0.8 * j / len(rach)), r, gris=1.0)
            nb = 13 if sec else 22
            for j in range(nb):
                u = 0.12 + 0.86 * (j + 0.5) / nb
                q = le(ax, u)
                T = unit(le(ax, u + 0.04) - le(ax, u - 0.04))
                ll = L * 0.25 * math.sin(math.pi * (0.15 + 0.78 * u)) + 0.5
                for sx in (-1, 1):
                    dl = unit(lat * sx * 1.0 + T * 0.75 + HAUT * (0.22 - 0.55 * r.random()) - (HAUT * 0.9 if sec else 0))
                    bout = q + dl * ll - HAUT * ll * 0.22
                    lw = unit(croix(dl, HAUT)) * 0.40
                    T0 = T * 0.22
                    w0, w1 = g.feuilles_os(s, 0.8 * u), g.feuilles_os(s, min(1.0, 0.8 * u + 0.2))
                    mil = q + (bout - q) * 0.45 + HAUT * 0.10 * ll
                    f = gr * r.uniform(0.85, 1.0)
                    tri_uv(pl, role, [q - T0, mil + lw * sx, bout, mil - lw * sx, q + T0], C_LAME,
                           [(0.4, 0.95), (0.05, 0.55), (0.5, 0.02), (0.95, 0.55), (0.6, 0.95)], [f * 0.8, f, f, f, f * 0.8], s, w=[w0, w0, w1, w0, w0])
        else:
            bande(pl, role, ax, lambda u: L * 0.36 * math.sin(math.pi * (0.10 + 0.86 * u)) * (1.0, 1.0, 1.35)[niv], lat, C_PALME_S if sec else C_PALME, gr, tn, s, 0.35 if niv == 1 else 0.3)
    # régimes de dattes
    if niv < 2:
        for i in range((5, 3)[niv]):
            r = np.random.default_rng(e["graine"] * 31 + i)
            a = i * 2.1 + 0.4
            d, s = dirz(a), i % S + 1
            p0 = tete + d * 0.6 - HAUT * 0.2
            bout = p0 + d * 2.0 - HAUT * 2.0
            c.tube(pl, [p0, p0 + d * 1.4 + HAUT * 0.1, bout], [0.14, 0.09, 0.03], 3, COLONNES["lisse"], lambda k: os_(s), r, gris=1.0)
            for j in range((20, 8)[niv]):
                q = bout + r.normal(0, 1, 3) * v3(0.32, 0.32, 0.55) + HAUT * 0.1
                h = (0.26, 0.40)[niv]
                fuseau(pl, "Dattes", [q - HAUT * h, q, q + HAUT * h * 0.7], [0.06, h * 0.55, 0.05], 3, s, r.uniform(0.75, 1.0))


# ================================================================================================ cyprès
def cypres(pl, e, niv, part):
    H, R, r0 = e["hauteur"], e["rayon"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["crevassee"]
    axe = courbe([[0, 0, BAS], [0, 0, 0.5], [0.15, 0, H * 0.3], [-0.1, 0.1, H * 0.6], [0, 0, H * 0.93]], (16, 7, 3)[niv])
    fut(pl, axe, [r0 * max(0.15, 1.35 * math.exp(-max(0, q[2]) / 2.2) * 0.35 + 1 - 0.85 * max(0, q[2]) / H) for q in axe], (14, 7, 4)[niv], col,
        lambda i: melange("Base", "Haut", lisse(0.1, 0.9, axe[i][2] / H)), lambda i, a: (1 + 0.14 * math.sin(5 * a + i * 0.4), 0.9 + 0.1 * math.sin(5 * a)), 1)
    racines(pl, niv, r0, col, rng, 6, 0.9)
    pl.haut = v3(0, 0, H * 0.4)
    for s in range(1, S + 1):
        pl.pivots[s] = v3(0, 0, H * (0.15 + 0.25 * (s - 1)))

    def profil(z):
        u = min(1.0, max(0.0, (z - 2.6) / (H - 2.6)))
        return R * (math.sin(math.pi * min(1.0, 0.16 + u * 0.56)) ** 0.8 if u < 0.6 else max(0.05, (1 - u) / 0.4) ** 0.75)

    n = max(30, int((2300, 560, 150)[niv] * part))
    t = (1.9, 3.3, 5.4)[niv] * (1.0 if niv == 0 else 1.0 / max(0.5, part) ** 0.25)
    for i in range(n):
        r = np.random.default_rng(e["graine"] * 100 + i)
        u = (i + 0.5) / n
        z = 2.6 + (H - 3.4) * u + r.uniform(-0.7, 0.7)
        a = i * g.GOLD + r.uniform(-0.3, 0.3)
        d = dirz(a)
        dedans = i % 6 == 0
        rr = profil(z) * (r.uniform(0.25, 0.55) if dedans else r.uniform(0.72, 1.02)) * (1 + 0.14 * math.sin(3 * a + z * 0.55))
        y = unit(HAUT + d * r.uniform(0.02, 0.30) + r.normal(0, 0.10, 3))
        nf = unit(d + r.normal(0, 0.45, 3))
        val = 0.42 + 0.28 * math.cos(a + 0.9) + 0.25 * (u - 0.5) + r.uniform(-0.18, 0.2) - (0.35 if dedans else 0)
        role, gr = c.role_de(niv, val)
        h = min(t * r.uniform(0.85, 1.2), (H - z) * 0.7 + 1.2)
        base = d * rr + v3(0, 0, z - h * 0.45)
        larg = min(h * 0.72, profil(z) * 1.5 + 0.5)
        cartepl(pl, role, base, y, nf, larg, h, C_CYPRES, gr, g.nuance(r, 0.15), d, i % S + 1 if False else 1 + min(S - 1, int(u * S)), r.random() < 0.5)


def cartepl(pl, role, base, y, nf, L, H, cas, ton, teinte, dehors, s, miroir):
    """Carte dressée dont la face reste tournée vers le dehors (contrairement à plumet, qui la tourne vers le ciel)."""
    x = unit(croix(y, nf))
    nf = unit(croix(x, y))
    if float(nf @ dehors) < 0:
        nf, x = -nf, -x
    P = [base - x * L * 0.45, base + x * L * 0.45, base + y * H + x * L / 2, base + y * H - x * L / 2]
    p = pl.piece(role)
    U = ((0, 1), (1, 1), (1, 0), (0, 0))
    if miroir:
        U = ((1, 1), (0, 1), (0, 0), (1, 0))
    I = []
    for i, q in enumerate(P):
        nm = unit(dehors * 0.85 + HAUT * 0.45 + x * (0.35 if i in (1, 2) else -0.35))
        f = ton * (0.82 if i < 2 else 1.0)
        I.append(sommet(p, q, nm, [min(1.0, f * t) for t in teinte], c.uv(cas, *U[i]), g.feuilles_os(s, 0.6 if i > 1 else 0.0)))
    p.tri(I[0], I[1], I[2], nf)
    p.tri(I[0], I[2], I[3], nf)


# ================================================================================================ acacias
def acacia(pl, e, niv, part):
    H, R, r0, zf = e["hauteur"], e["rayon"], e["tronc"], e["fourche"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["fissuree"]
    pl.haut = v3(0, 0, zf)
    axe = courbe([[0, 0, BAS], [0, 0, 0.4], [r0 * 0.7, -0.2, zf * 0.45], [-r0 * 0.3, 0.2, zf * 0.78], [r0 * 0.2, 0, zf]], (16, 6, 3)[niv])
    zs = [q[2] for q in axe]
    fut(pl, axe, [r0 * (1 + 0.7 * math.exp(-max(0, z) / 1.1) - 0.2 * z / zf) for z in zs], (18, 8, 5)[niv], col, lambda i: melange("Base", "Haut", lisse(0.3, 1, zs[i] / zf)),
        lambda i, a: (1 + 0.13 * math.sin(3 * a + zs[i] * 0.55) + 0.07 * math.sin(7 * a - zs[i]), 0.82 + 0.18 * max(0, math.sin(3 * a + zs[i] * 0.55))), 2 if niv == 0 else 1)
    racines(pl, niv, r0, col, rng, 6, 1.2)
    top = axe[-1]
    M = e["maitresses"]
    pads = []
    for i in range(M):
        r = np.random.default_rng(e["graine"] * 100 + i)
        a = 2 * math.pi * i / M + r.uniform(-0.3, 0.3)
        d, s = dirz(a), i % S + 1
        lat = croix(HAUT, d)
        pl.pivots[s] = top
        ec = R * r.uniform(0.52, 0.74)
        h = H * r.uniform(0.82, 0.90)
        p0 = top + d * r0 * 0.3 - HAUT * r0 * 0.8
        bout = d * ec + HAUT * h
        ax = bois(pl, [p0, p0 + d * ec * 0.22 + HAUT * (h - p0[2]) * 0.38 + lat * r.uniform(-1.2, 1.2), p0 + d * ec * 0.55 + HAUT * (h - p0[2]) * 0.68 + lat * r.uniform(-1.6, 1.6), bout],
                  r0 * 0.55, 0.12, col, s, r, niv, (10, 5, 3), (12, 5, 2))
        pads.append((bout, s, R * r.uniform(0.27, 0.34)))
        for j, t in enumerate((0.42, 0.62, 0.80)):
            q = le(ax, t)
            fin = q + unit(d * 0.5 + lat * (1 if j % 2 else -1) * r.uniform(0.6, 1.2)) * R * r.uniform(0.24, 0.40)
            fin[2] = h * r.uniform(0.95, 1.07)
            if niv < 2 or j == 1:
                bois(pl, [q, q + (fin - q) * 0.45 + HAUT * (fin[2] - q[2]) * 0.18, fin], r0 * 0.20, 0.06, col, s, r, niv, (6, 3, 3), (6, 2, 1))
            pads.append((fin, s, R * r.uniform(0.20, 0.28)))
    pads.append((v3(top[0], top[1], H * 0.93), 1, R * 0.33))
    bois(pl, [top - HAUT * 0.6, top + v3(0.6, -0.4, (H - zf) * 0.45), pads[-1][0]], r0 * 0.34, 0.08, col, 1, rng, niv, (7, 4, 3), (6, 3, 2))
    for i, (bout, s, rx) in enumerate(pads):
        r = np.random.default_rng(e["graine"] * 1000 + i)
        if niv < 2 and i < len(pads) - 1:
            for k in range((5, 2)[niv]):
                q = bout + dirz(r.uniform(0, 6.28)) * rx * r.uniform(0.4, 0.9) + HAUT * r.uniform(0.1, 0.5)
                bois(pl, [bout - HAUT * 0.2, (bout + q) / 2 + HAUT * 0.1, q], 0.13, 0.03, col, s, r, niv, (3, 3, 3), (3, 1, 1), 0.75)
        nb = max(3, int(rx * rx * (4.4, 1.15, 0.30)[niv] * part)) + (6 if niv == 0 else 0)
        t = (1.8 + rx * 0.10, 3.2 + rx * 0.12, rx * 1.25)[niv]
        houppe(pl, niv, bout + HAUT * 0.5, rx, rx * 0.17, s, r, nb, t, (C_ACACIA,), plat=(1.0, 0.85, 0.55)[niv], jitter=0.6)


# ================================================================================================ géants de la Verte Démesure
def contreforts(n, force, haut_c, zs, phase=0.0):
    def forme(i, a):
        e = math.exp(-max(0.0, zs[i]) / haut_c)
        ailette = max(0.0, math.cos(n * a + phase + 0.5 * math.sin(a * 2))) ** 10
        k = 1 + force * e * ailette + 0.07 * math.sin(3 * a + zs[i] * 0.25) + 0.04 * math.sin(9 * a)
        return k, 0.74 + 0.26 * min(1.0, ailette * 1.5 + (1 - e))
    return forme


def limbe_grand(pl, e, niv, part, branches, densite, cases, rz=0.42):
    """Houppes au bout des charpentières : [(centre, rayon, secteur)]."""
    for i, (q, rx, s) in enumerate(branches):
        r = np.random.default_rng(e["graine"] * 1000 + i)
        nb = max(3, int(rx * rx * densite[niv] * (part if niv else min(1.0, part)))) + (4 if niv == 0 else 0)
        t = (e["carte"], e["carte"] * 1.75, rx * 1.05)[niv]
        houppe(pl, niv, q, rx * 1.08, rx * rz, s, r, nb, t, (C_MASSE,) if niv == 2 else cases, plat=0.45, jitter=1.0)


def geant(pl, e, niv, part):
    """Arbre tropical à contreforts et fromager à lianes : même charpente, proportions et détails différents."""
    H, R, r0 = e["hauteur"], e["rayon"], e["tronc"]
    fromager = e["genre"] == "fromager"
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["fissuree"]
    zf = H * (0.56 if fromager else 0.62)
    pts = [[0, 0, BAS], [0, 0, 0.6], [0, 0, 3.0], [0.5, -0.3, zf * 0.4], [-0.4, 0.4, zf * 0.72], [0.1, 0, zf]]
    axe = courbe(pts, (24, 11, 6)[niv])
    zs = [q[2] for q in axe]
    ray = [r0 * (1.0 + 0.18 * math.exp(-max(0, z) / 2) - 0.34 * max(0, z) / zf + (0.22 * math.exp(-((z / zf - 0.28) / 0.2) ** 2) if fromager else 0)) for z in zs]
    n_c, force, hc = (7, 2.0, 3.6) if fromager else (6, 3.2, 9.0)
    d0 = len(pl.piece("Tronc").P)
    fut(pl, axe, ray, (40, 18, 9)[niv] if not fromager else (30, 14, 7)[niv], col, lambda i: melange("Base", "Haut", lisse(0.35, 1, zs[i] / zf)),
        contreforts(n_c, force if niv < 2 else force * 0.6, hc, zs), 4 if niv == 0 else 2)
    # mousse au pied
    teinter(pl, d0, lambda q, n: (lambda k: (1 - 0.35 * k, 1.0, 1 - 0.45 * k))(lisse(0.25, 0.8, math.sin(q[0] * 1.3) * math.sin(q[1] * 1.7 + q[2] * 0.4) + 0.6 - max(0, q[2]) / 14)))
    racines(pl, niv, r0 * 1.5, col, rng, 9, 1.5, 0.2)
    top = axe[-1]
    pl.haut = v3(0, 0, zf * 0.7)
    if fromager:  # épines coniques sur le bas du fût
        for i in range((46, 14, 0)[niv]):
            z, a = rng.uniform(3, zf * 0.8), rng.uniform(0, 6.28)
            rr = float(np.interp(z, zs, ray))
            p0 = v3(np.interp(z, zs, [q[0] for q in axe]), np.interp(z, zs, [q[1] for q in axe]), z) + dirz(a) * rr * 0.93
            c.tube(pl, [p0, p0 + dirz(a) * rng.uniform(0.5, 0.9) + HAUT * 0.15], [0.22, 0.02], 4 - niv, col, lambda k: {"Base": 1.0}, rng, gris=0.7)
    touffes = []
    M = 8 if fromager else 7
    lianes = []
    for i in range(M):
        r = np.random.default_rng(e["graine"] * 100 + i)
        a = i * 2 * math.pi / M + r.uniform(-0.25, 0.25)
        d, s = dirz(a), i % S + 1
        lat = croix(HAUT, d)
        pl.pivots[s] = top
        etage = (i % 3) / 2 if fromager else r.random() * 0.35
        p0 = top - HAUT * (etage * zf * 0.22 + 1.0) + d * r0 * 0.2
        ec = R * r.uniform(0.55, 0.78)
        h = H * (r.uniform(0.72, 0.78) if etage > 0.6 else r.uniform(0.80, 0.90))
        bout = d * ec + HAUT * h
        ax = bois(pl, [p0, p0 + d * ec * 0.30 + HAUT * (h - p0[2]) * (0.45 if not fromager else 0.3), p0 + d * ec * 0.68 + HAUT * (h - p0[2]) * 0.72 + lat * r.uniform(-2.5, 2.5), bout],
                  r0 * 0.40, 0.18, col, s, r, niv, (9, 6, 3), (9, 5, 3))
        touffes.append((bout + HAUT * 1.0, R * r.uniform(0.24, 0.30), s))
        lianes += [(le(ax, t), s) for t in (0.45, 0.66, 0.88)]
        for j, t in enumerate((0.5, 0.74)):
            q = le(ax, t)
            fin = q + unit(d * 0.5 + lat * (1 if j else -1) * r.uniform(0.6, 1.1) + HAUT * r.uniform(0.3, 0.8)) * R * r.uniform(0.26, 0.38)
            if niv < 2:
                bois(pl, [q, (q + fin) / 2 + HAUT * 0.8, fin], r0 * 0.14, 0.08, col, s, r, niv, (6, 4, 3), (5, 2, 1))
            touffes.append((fin + HAUT * 0.6, R * r.uniform(0.17, 0.23), s))
    cime = v3(top[0], top[1], H * 0.90)
    bois(pl, [top - HAUT * 1.5, (top + cime) / 2 + v3(1.2, -0.8, 0), cime], r0 * 0.40, 0.15, col, 1, rng, niv, (9, 5, 3), (8, 3, 2))
    touffes.append((cime + HAUT * 0.8, R * 0.34, 1))
    for i in range(3):
        fin = cime + dirz(i * 2.1) * R * 0.3 - HAUT * 1.5
        bois(pl, [le([top, cime], 0.5), (cime + fin) / 2, fin], 0.4, 0.06, col, i + 1, rng, niv, (5, 3, 3), (4, 2, 1))
        touffes.append((fin + HAUT * 0.8, R * 0.22, i + 1))
    limbe_grand(pl, e, niv, part, touffes, e["densite"], (C_LARGE, C_PALET))
    # lianes pendantes
    nl = (20, 6, 3)[niv]
    if not fromager:
        nl = (5, 3, 0)[niv]
    for i in range(nl):
        r = np.random.default_rng(e["graine"] * 77 + i)
        q, s = lianes[(i * 5) % len(lianes)]
        L = q[2] * r.uniform(0.45, 0.90) if fromager else q[2] * r.uniform(0.2, 0.42)
        d = dirz(r.uniform(0, 6.28))
        pts_ = courbe([q, q - HAUT * L * 0.35 + d * 0.6, q - HAUT * L * 0.7 - d * 0.3, q - HAUT * L + d * 0.4], (6, 4, 2)[niv])
        if niv < 2:
            c.tube(pl, pts_, list(np.linspace(0.14, 0.05, len(pts_))), (4, 3, 3)[niv], COLONNES["crevassee"], lambda k: g.feuilles_os(s, 0.9 * k / len(pts_)), r, gris=0.75)
        for k in range((3, 1, 1)[niv] if fromager else (2, 1, 1)[niv]):
            u = r.uniform(0.0, 0.55)
            p0 = le(pts_, u)
            ll = r.uniform(3.0, 6.0) * (1, 1.2, 1.5)[niv]
            lt = dirz(r.uniform(0, 6.28))
            c.rideau(pl, "Feuilles_liane", p0 - lt * ll * 0.2, p0 + lt * ll * 0.2, ll, ll, v3(0, 0, 0), C_LIANE, r.uniform(0.85, 1.0), g.nuance(r, 0.2), croix(HAUT, lt), s, r.random() < 0.5)


# ================================================================================================ bambous
def bambous(pl, e, niv, part):
    H, R, r0, nc = e["hauteur"], e["rayon"], e["tronc"], e["cannes"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["lisse"]
    pl.haut = v3(0, 0, H * 0.3)
    for s in range(1, S + 1):
        pl.pivots[s] = dirz(s * 2.1) * R * 0.3 + HAUT * H * 0.2
    nb_c = nc if niv == 0 else max(5, int(nc * (0.8 if niv == 1 else 0.6)))
    for i in range(nb_c):
        r = np.random.default_rng(e["graine"] * 100 + i)
        a = i * g.GOLD
        q = R * math.sqrt((i + 0.5) / nc) * 0.62
        base = dirz(a) * q
        h = H * r.uniform(0.62, 1.0) * (1.0 if i > 1 else 1.05)
        d = unit(dirz(a + r.uniform(-0.5, 0.5)))
        dev = R * r.uniform(0.15, 0.62)
        s = 1 + int(((a % 6.283) / 6.283) * S) % S
        ep = r0 * r.uniform(0.7, 1.0) * (0.7 + 0.3 * h / H)
        pts = courbe([base + HAUT * BAS, base + HAUT * 0.3, base + d * dev * 0.18 + HAUT * h * 0.36, base + d * dev * 0.55 + HAUT * h * 0.70, base + d * dev * 1.25 + HAUT * h * 0.95], 40)
        ton = r.uniform(0.78, 1.0)
        jaune = r.random()
        d0 = len(pl.piece("Tronc").P)
        if niv == 0:  # entre-nœuds et bourrelets
            nn = max(6, int(h / (2.7 if r0 > 0.4 else 1.9)))
            axe, ray, gris = [], [], []
            for k in range(nn + 1):
                u = k / nn
                rr = ep * (1 - 0.6 * u ** 1.6)
                for du, f, t_ in ((-0.012, 1.02, 0.95), (0.0, 1.28, 0.55), (0.012, 1.0, 1.0)):
                    if (k == 0 and du < 0) or (k == nn and du > 0):
                        continue
                    axe.append(le(pts, u + du))
                    ray.append(rr * f)
                    gris.append(t_ * ton)
            fut(pl, axe, ray, 6 if r0 > 0.4 else 4, col, lambda k: g.feuilles_os(s, 0.7 * lisse(0.3, 1, axe[k][2] / H)) if axe[k][2] > 0 else {"Base": 1.0}, lambda k, a_: (1.0, gris[k]), 1)
        else:
            axe = [le(pts, u) for u in np.linspace(0, 1, (6, 4)[niv - 1])]
            fut(pl, axe, [ep * (1 - 0.6 * (k / len(axe)) ** 1.5) * (1, 1.25)[niv - 1] for k in range(len(axe))], (4, 3)[niv - 1], col,
                lambda k: {f"B{s}": 1.0}, lambda k, a_: (1.0, ton * 0.95), 1)
        teinter(pl, d0, lambda q_, n_: (1.0 if jaune > 0.75 else 0.82, 1.0, 0.75 if jaune > 0.75 else 0.95))
        # feuillage des nœuds hauts
        nf_ = max(2, int((13, 22, 6)[niv] * (part if niv else min(1, part)) * (h / H)))
        for k in range(nf_):
            u = 0.42 + 0.58 * (k + r.uniform(0.2, 0.9)) / nf_
            q0 = le(pts, u)
            a2 = k * g.GOLD + i
            d2 = dirz(a2)
            L = e["carte"] * r.uniform(0.75, 1.2) * (1, 1.5, 2.1)[niv]
            bout = q0 + d2 * L * 0.45 + HAUT * L * 0.1
            if niv == 0:
                c.tube(pl, [q0, q0 + d2 * L * 0.25 + HAUT * L * 0.12, bout], [0.07, 0.05, 0.02], 3, col, lambda k_: {f"B{s}": 1.0}, r, gris=0.9)
            for m in ((-1, 1) if niv == 0 else (1,)):
                y = unit(d2 * 0.5 - HAUT * r.uniform(0.3, 0.9) + r.normal(0, 0.25, 3) + croix(HAUT, d2) * m * 0.4)
                nf = unit(HAUT * 0.7 + d2 * 0.5 + r.normal(0, 0.4, 3))
                role, gr = c.role_de(niv, 0.2 + 0.75 * u + r.uniform(-0.2, 0.2))
                c.plumet(pl, role, bout - y * L * 0.25, y, nf, L * 0.9, L, C_BAMBOU, gr, g.nuance(r, 0.3), unit(d2 + HAUT), s, 0.0, r.random() < 0.5)
    for i in range((nc // 2, 3, 0)[niv]):  # jeunes pousses et chaumes coupés
        r = np.random.default_rng(e["graine"] * 9 + i)
        base = dirz(i * 2.7) * R * r.uniform(0.35, 0.8)
        h = r.uniform(0.8, 2.6) * (r0 / 0.6 + 0.3)
        d0 = len(pl.piece("Tronc").P)
        c.tube(pl, [base + HAUT * BAS, base + HAUT * h * 0.5, base + HAUT * h], [r0 * 0.9, r0 * 0.6, 0.03], 6 - 2 * niv, COLONNES["ecailles"], lambda k: {"Base": 1.0}, r, gris=0.9)
        teinter(pl, d0, lambda q_, n_: (1.0, 0.85, 0.6))


# ================================================================================================ Basses-Fanges
def paletuvier(pl, e, niv, part):
    H, R, r0 = e["hauteur"], e["rayon"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["crevassee"]
    z0 = H * 0.27
    pl.haut = v3(0, 0, z0 + 2)
    axe = courbe([[0, 0, z0 - 1.2], [0.1, 0, z0 + 0.5], [0.6, -0.2, H * 0.42], [-0.2, 0.3, H * 0.55]], (10, 5, 3)[niv])
    fut(pl, axe, [r0 * (1.15 - 0.45 * i / (len(axe) - 1)) for i in range(len(axe))], (14, 7, 4)[niv], col, lambda i: melange("Base", "Haut", i / len(axe)),
        lambda i, a: (1 + 0.16 * math.sin(4 * a + i * 0.5), 0.85 + 0.15 * math.sin(4 * a)), 1)
    # échasses : des arceaux qui quittent le fût et plongent dans la vase
    n = (16, 11, 7)[niv]
    for i in range(n):
        r = np.random.default_rng(e["graine"] * 100 + i)
        a = i * 2 * math.pi / n + r.uniform(-0.2, 0.2)
        d = dirz(a)
        zd = z0 + r.uniform(-0.6, 2.4)
        ec = R * r.uniform(0.34, 0.72)
        p0 = d * r0 * 0.3 + HAUT * zd
        pts = [p0, d * ec * 0.48 + HAUT * (zd * 0.92 + 0.4) + croix(HAUT, d) * r.uniform(-0.7, 0.7), d * ec * 0.86 + HAUT * zd * 0.45, d * ec + HAUT * BAS]
        ep = r0 * r.uniform(0.22, 0.36)
        ax = bois(pl, pts, ep, ep * 0.6, col, 0, r, niv, (7, 4, 3), (9, 4, 2), 0.82, lambda k: {"Base": 1.0})
        if niv < 2 and i % 2 == 0:
            q = le(ax, 0.42)
            fin = q + dirz(a + r.uniform(-0.8, 0.8)) * ec * 0.35
            fin[2] = BAS
            bois(pl, [q, (q + fin) / 2 + HAUT * 1.3 + d * 0.5, fin], ep * 0.55, 0.08, col, 0, r, niv, (5, 3, 3), (6, 3, 2), 0.75, lambda k: {"Base": 1.0})
    for i in range((18, 6, 0)[niv]):  # pneumatophores
        r = np.random.default_rng(e["graine"] * 13 + i)
        p = dirz(i * g.GOLD) * R * r.uniform(0.2, 0.8)
        c.tube(pl, [p + HAUT * BAS, p + HAUT * r.uniform(0.4, 1.3)], [0.17, 0.02], 4 - niv, col, lambda k: {"Base": 1.0}, r, gris=0.75)
    top = axe[-1]
    touffes = []
    for i in range(6):
        r = np.random.default_rng(e["graine"] * 200 + i)
        a = i * 1.047 + r.uniform(-0.3, 0.3)
        d, s = dirz(a), i % S + 1
        pl.pivots[s] = top
        ec = R * r.uniform(0.55, 0.82)
        bout = d * ec + HAUT * H * r.uniform(0.66, 0.82)
        ax = bois(pl, [top - HAUT * r.uniform(0.5, 2.5), top + d * ec * 0.35 + HAUT * r.uniform(0.3, 1.5), bout], r0 * 0.45, 0.08, col, s, r, niv, (8, 4, 3), (8, 3, 2))
        touffes.append((bout, R * r.uniform(0.27, 0.34), s))
        fin = le(ax, 0.6) + unit(d + croix(HAUT, d) * r.uniform(-1, 1) + HAUT) * R * 0.3
        if niv < 2:
            bois(pl, [le(ax, 0.6), (le(ax, 0.6) + fin) / 2 + HAUT * 0.4, fin], 0.18, 0.04, col, s, r, niv, (5, 3, 3), (4, 2, 1))
        touffes.append((fin, R * 0.24, s))
        if niv == 0:  # racines aériennes qui retombent des branches
            for k in range(2):
                q = le(ax, r.uniform(0.4, 0.9))
                bas = q - HAUT * q[2] * r.uniform(0.35, 0.75)
                c.tube(pl, [q, (q + bas) / 2 + d * 0.3, bas], [0.07, 0.05, 0.02], 3, col, lambda j: g.feuilles_os(s, 0.3 * j), r, gris=0.7)
    pl.haut = v3(0, 0, z0 + 2)
    touffes.append((v3(0, 0, H * 0.86), R * 0.36, 1))
    bois(pl, [top, (top + touffes[-1][0]) / 2 + v3(0.5, 0.3, 0), touffes[-1][0]], r0 * 0.4, 0.06, col, 1, rng, niv, (6, 4, 3), (5, 2, 1))
    limbe_grand(pl, e, niv, part, touffes, (6.0, 1.7, 0.42), (C_PALET,), 0.55)


def noye(pl, e, niv, part):
    """Arbre des marais noyé : fût cannelé très évasé, genoux, charpente presque nue et rideaux de mousse."""
    H, R, r0 = e["hauteur"], e["rayon"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["crevassee"]
    axe = courbe([[0, 0, BAS], [0, 0, 0.6], [0, 0, 2.5], [0.3, 0.2, H * 0.32], [-0.7, 0.4, H * 0.56], [0.2, -0.2, H * 0.78], [0.6, 0.2, H * 0.93]], (28, 11, 5)[niv])
    zs = [q[2] for q in axe]

    def forme(i, a):
        e_ = math.exp(-max(0, zs[i]) / 2.8)
        cote = max(0.0, math.cos(8 * a + math.sin(3 * a))) ** 2
        return 1 + e_ * (0.5 + 0.9 * cote) + 0.08 * math.sin(3 * a + zs[i] * 0.5), 0.72 + 0.28 * min(1, cote + 1 - e_)

    d0 = len(pl.piece("Tronc").P)
    fut(pl, axe, [r0 * max(0.22, 1 - 0.75 * max(0, z) / H) for z in zs], (32, 12, 6)[niv], col, lambda i: melange("Base", "Haut", lisse(0.2, 0.9, zs[i] / H)), forme, 2 if niv < 2 else 1)
    teinter(pl, d0, lambda q, n: (lambda k: (1 - 0.3 * k, 1 - 0.05 * k, 1 - 0.45 * k))(1 - lisse(1.0, 4.5, q[2] + 0.6 * math.sin(q[0] * 3 + q[1] * 2))))
    racines(pl, niv, r0 * 1.3, col, rng, 7, 1.6, 0.26)
    for i in range((9, 6, 3)[niv]):  # genoux qui sortent de l'eau
        r = np.random.default_rng(e["graine"] * 13 + i)
        p = dirz(i * g.GOLD) * r.uniform(3.2, 6.5)
        h = r.uniform(1.0, 3.0)
        c.tube(pl, [p + HAUT * BAS, p + HAUT * h * 0.45, p + HAUT * h * 0.85, p + HAUT * h], [0.75, 0.35, 0.22, 0.02], (8, 5, 3)[niv], col, lambda k: {"Base": 1.0}, r, gris=0.8)
    pl.haut = v3(0, 0, H * 0.4)
    bouts = []
    zmax = max(zs)
    for i in range(9):
        r = np.random.default_rng(e["graine"] * 100 + i)
        t = 0.38 + 0.62 * i / 9
        k = int(t * (len(axe) - 1))
        q = axe[k]
        a = i * g.GOLD
        d, s = dirz(a), i % S + 1
        lat = croix(HAUT, d)
        pl.pivots[s] = v3(0, 0, H * 0.5)
        L = R * (1.15 - 0.6 * t) * r.uniform(0.85, 1.15)
        pts = [q - d * 0.3, q + d * L * 0.4 + HAUT * r.uniform(0.6, 2.4) + lat * r.uniform(-1.5, 1.5), q + d * L * 0.72 + HAUT * r.uniform(-0.2, 1.4) + lat * r.uniform(-1.5, 1.5), q + d * L + HAUT * r.uniform(-1.0, 1.5)]
        ax = bois(pl, pts, r0 * (0.42 - 0.2 * t) + 0.1, 0.05, col, s, r, niv, (8, 5, 3), (10, 4, 2))
        bouts.append((ax, s))
        for j, u in enumerate((0.35, 0.62, 0.82)):
            p0 = le(ax, u)
            fin = p0 + unit(d * 0.4 + lat * (1 if j % 2 else -1) + HAUT * r.uniform(-0.1, 0.9)) * L * r.uniform(0.25, 0.45)
            if niv == 0 or (niv == 1 and j == 1):
                sous = bois(pl, [p0, (p0 + fin) / 2 + HAUT * r.uniform(0.2, 0.9), fin], 0.16, 0.03, col, s, r, niv, (5, 3, 3), (5, 2, 1))
                bouts.append((sous, s))
                if niv == 0:
                    for m in range(2):
                        b0 = le(sous, 0.4 + 0.3 * m)
                        bois(pl, [b0, b0 + r.normal(0, 0.9, 3) + HAUT * 0.9], 0.07, 0.02, col, s, r, niv, (3, 3, 3), (1, 1, 1), 0.8)
    cime = axe[-1]
    for i in range(4):
        fin = cime + dirz(i * 1.6) * 3.0 + HAUT * rng.uniform(0.2, 2.2)
        bouts.append((bois(pl, [cime - HAUT * 0.8, (cime + fin) / 2 + HAUT * 0.5, fin], 0.22, 0.03, col, 1 + i % 3, rng, niv, (5, 3, 3), (4, 2, 1)), 1 + i % 3))
    pl.haut = v3(0, 0, H * 0.4)
    # houppes clairsemées
    for i, (ax, s) in enumerate(bouts):
        r = np.random.default_rng(e["graine"] * 1000 + i)
        if i % 2 == 0 or i > len(bouts) - 5:
            nb = (26, 5, 2)[niv]
            if niv:
                nb = max(1, int(nb * min(1, part * 1.3)))
            houppe(pl, niv, ax[-1] + HAUT * 0.2, 2.1, 0.9, s, r, nb, (1.35, 2.5, 3.6)[niv], (C_ACACIA,), plat=0.8)
    # mousses pendantes
    nm = (150, 44, 16)[niv]
    nm = max(8, int(nm * (part if niv else min(1, part))))
    for i in range(nm):
        r = np.random.default_rng(e["graine"] * 500 + i)
        ax, s = bouts[(i * 7) % len(bouts)]
        u = r.uniform(0.25, 1.0)
        p0 = le(ax, u) + HAUT * 0.12
        lt = unit(le(ax, u + 0.15) - le(ax, u - 0.15) + r.normal(0, 0.3, 3))
        lt = unit(lt * [1, 1, 0.3])
        larg = r.uniform(1.0, 2.0) * (1, 1.45, 1.9)[niv]
        ll = r.uniform(1.8, 5.2) * (1, 1.1, 1.2)[niv]
        ll = min(ll, max(1.2, p0[2] - 2.0))
        c.rideau(pl, "Feuilles_mousse", p0 - lt * larg / 2, p0 + lt * larg / 2, ll, ll * r.uniform(0.8, 1.1), v3(0, 0, 0), C_MOUSSE, r.uniform(0.78, 1.0), g.nuance(r, 0.2), croix(HAUT, lt), s, r.random() < 0.5)


def disque(pl, role, centre, ray, a0, n, z_bord, ton, teinte):
    """Feuille de nénuphar : dessus, dessous et tranche (volume fermé), avec son échancrure."""
    p = pl.piece(role)
    bord = []
    for i in range(n + 1):
        a = a0 + 0.22 + (2 * math.pi - 0.44) * i / n
        k = 1 + 0.04 * math.sin(a * 5 + a0)
        bord.append((v3(math.cos(a) * ray * k, math.sin(a) * ray * k, z_bord * math.sin(a * 3 + a0)), (0.5 + 0.47 * math.cos(a), 0.5 + 0.47 * math.sin(a))))
    ep = 0.06
    w = {"Base": 1.0}
    for dessus in (1, -1):
        m = centre + HAUT * (0.04 if dessus > 0 else -ep)
        nm = HAUT * dessus
        col = [min(1.0, ton * t * (1.0 if dessus > 0 else 0.6)) for t in teinte]
        i0 = sommet(p, m, nm, [v * 0.82 for v in col], c.uv(C_NENUPHAR, 0.5, 0.5), w)
        I = [sommet(p, centre + q + HAUT * (0 if dessus > 0 else -ep), nm, col, c.uv(C_NENUPHAR, *uv), w) for q, uv in bord]
        for a, b in zip(I, I[1:]):
            p.tri(i0, a, b, nm)
        p.tri(i0, I[-1], I[0], nm)
    P = [centre + q for q, _ in bord] + [centre]
    for i in range(len(P)):
        a, b = P[i], P[(i + 1) % len(P)]
        haut_a, haut_b = a + HAUT * (0.04 if i == len(P) - 1 else 0), b + HAUT * (0.04 if i + 1 == len(P) - 1 else 0)
        e_ = b - a
        nm = unit(v3(e_[1], -e_[0], 0))  # contour parcouru dans le sens direct : la tranche regarde dehors
        tri_uv(pl, role, [a - HAUT * ep, b - HAUT * ep, haut_b, haut_a], C_NENUPHAR, [(0.1, 0.1)] * 4, [ton * 0.7] * 4, 0, nm)


def petale(pl, role, base, d, el, L, larg, ton, s=0):
    """Pétale en cuiller (deux triangles de chaque côté d'un pli), double face par la matière."""
    lat = unit(croix(HAUT, d))
    v = d * math.cos(el) + HAUT * math.sin(el)
    mil = base + v * L * 0.55 - HAUT * L * 0.04
    bout = base + v * L + HAUT * L * 0.16
    tri_uv(pl, role, [base, mil + lat * larg / 2 + HAUT * 0.08, bout, mil - lat * larg / 2 + HAUT * 0.08], C_LAME, [(0.5, 0.95), (0.05, 0.5), (0.5, 0.05), (0.95, 0.5)],
           [ton * 0.75, ton, ton, ton], s, w=[{"Base": 1.0}] * 4)
    haut = unit(croix(v, lat))
    if haut[2] < 0:
        haut = -haut
    p = pl.piece(role)  # envers : Roblox ne dessine qu'un côté
    n0 = len(p.P) - 4
    B = [sommet(p, p.P[n0 + i], -haut, p.RGB[n0 + i], p.UV[n0 + i], {"Base": 1.0}) for i in range(4)]
    p.tri(B[0], B[1], B[2], -haut)
    p.tri(B[0], B[2], B[3], -haut)


def nenuphars(pl, e, niv, part):
    rng = np.random.default_rng(e["graine"])
    pl.haut = v3(0, 0, 0.3)
    for s in range(1, S + 1):
        pl.pivots[s] = v3(0, 0, 0)
    poses = []
    for essai in range(900):
        if len(poses) >= 30:
            break
        ray = rng.uniform(0.95, 1.35) if len(poses) < 7 else rng.uniform(0.38, 0.85)
        p = v3(rng.uniform(-3.9 + ray, 3.9 - ray), rng.uniform(-3.9 + ray, 3.9 - ray), 0)
        if all(np.linalg.norm(p - q) > (ray + r2) * 0.90 for q, r2 in poses):
            poses.append((p, ray))
    for i, (p, ray) in enumerate(poses):
        r = np.random.default_rng(e["graine"] * 100 + i)
        if niv == 2 and i >= 10:
            continue
        role = ROLES[int(r.integers(3))]
        a0 = r.uniform(0, 6.28)
        centre = p + HAUT * (0.06 + 0.012 * (i % 7))
        if niv == 2:  # au loin : un hexagone à une face
            P = [centre + dirz(a0 + k * math.pi / 3) * ray for k in range(6)]
            tri_uv(pl, role, P, C_NENUPHAR, [(0.5 + 0.4 * math.cos(k), 0.5 + 0.4 * math.sin(k)) for k in range(6)], [0.95] * 6, 0, HAUT, [{"Base": 1.0}] * 6)
            continue
        disque(pl, role, centre, ray, a0, (20, 6)[niv], 0.045, r.uniform(0.85, 1.0), g.nuance(r, 0.4))
        if niv == 0:  # pétiole sous l'eau
            fuseau(pl, "Tronc", [p + v3(0.3, 0.2, BAS), p + v3(0.1, -0.1, -0.5), centre - HAUT * 0.09], [0.05, 0.045, 0.04], 3, 0, 0.9)
    fleurs = [(poses[i][0] + v3(poses[i][1] * 0.45, -poses[i][1] * 0.3, 0.14), i) for i in (0, 2, 3, 5, 9)]
    for k, (p, i) in enumerate(fleurs):
        if niv == 2 and k > 2:
            break
        r = np.random.default_rng(e["graine"] * 31 + k)
        role = "Fleur_blanche" if k % 2 == 0 else "Fleur_rose"
        ech = 1.0 if k < 3 else 0.7
        rangs = ((9, 0.20, 0.95, 0.42), (8, 0.62, 0.80, 0.36), (6, 1.05, 0.55, 0.26)) if niv == 0 else ((6, 0.5, 0.9, 0.5),) if niv == 1 else ((4, 0.6, 1.1, 0.8),)
        for n, el, L, larg in rangs:
            for j in range(n):
                petale(pl, role, p, dirz(j * 6.283 / n + el * 2.3 + k), el, L * ech, larg * ech, 0.92 + 0.08 * el)
        if niv == 0:
            for j in range(7):
                q = p + dirz(j * 0.9) * (0.11 if j else 0)
                fuseau(pl, "Fleur_coeur", [q, q + HAUT * 0.22, q + HAUT * 0.30], [0.05, 0.06, 0.02], 4, 0)
    if niv == 0:
        for k in range(4):  # boutons
            p = v3(rng.uniform(-3, 3), rng.uniform(-3, 3), 0)
            fuseau(pl, "Tronc", [p + HAUT * BAS, p + HAUT * 0.35], [0.06, 0.05], 4, 0, 1.0)
            fuseau(pl, "Fleur_rose", [p + HAUT * 0.3, p + HAUT * 0.52, p + HAUT * 0.80], [0.07, 0.17, 0.02], 6, 0)


def joncs(pl, e, niv, part):
    rng = np.random.default_rng(e["graine"])
    pl.haut = v3(0, 0, 0.5)
    for s in range(1, S + 1):
        pl.pivots[s] = dirz(s * 2.1) * 2.0
    touffes = [(-2.4, -2.0, "jonc"), (1.9, -2.3, "iris"), (-0.3, 0.3, "massette"), (2.4, 1.3, "jonc"), (-2.3, 2.2, "iris"), (0.8, 2.6, "jonc"), (0.3, -1.2, "iris"), (-2.9, 0.2, "jonc"), (2.9, -0.5, "massette")]
    for t, (x, y, genre) in enumerate(touffes):
        r = np.random.default_rng(e["graine"] * 100 + t)
        base = v3(x, y, 0)
        s = 1 + int(((math.atan2(y, x) % 6.283) / 6.283) * S) % S
        nb = {"jonc": 40, "iris": 22, "massette": 24}[genre]
        nb = max(3, int(nb * (1, 0.32, 0.12)[niv] * (part if niv else min(1, part))))
        for i in range(nb):
            a = i * g.GOLD + r.uniform(-0.3, 0.3)
            q = math.sqrt(r.random()) * 0.75
            p0 = base + dirz(a) * q
            h = {"jonc": r.uniform(2.0, 4.2), "iris": r.uniform(1.8, 3.1), "massette": r.uniform(2.8, 4.8)}[genre]
            ec = dirz(a) * h * r.uniform(0.06, 0.34)
            ploie = r.random() < (0.3 if genre != "jonc" else 0.2)
            pts = courbe([p0 + HAUT * BAS, p0 + ec * 0.18 + HAUT * h * 0.40, p0 + ec * 0.60 + HAUT * h * 0.82, p0 + ec * (1.6 if ploie else 1.0) + HAUT * h * (0.72 if ploie else 1.0)], (4, 3, 2)[niv])
            w = {"jonc": 0.16, "iris": 0.36, "massette": 0.24}[genre] * (1, 2.0, 3.6)[niv]
            role = "Feuilles_iris" if genre == "iris" else ROLES[int(r.integers(3))]
            lat = dirz(a + 1.57 + r.uniform(-0.5, 0.5))
            bande(pl, role, pts, lambda u, w=w: w * (1 - 0.93 * u ** 2.2), lat, C_LAME, r.uniform(0.82, 1.0), g.nuance(r, 0.35), s, 0.45 if niv == 0 and genre != "jonc" else 0.0)
        if genre == "massette":
            for i in range((6, 4, 2)[niv]):
                a = i * 2.3 + t
                p0 = base + dirz(a) * r.uniform(0.1, 0.6)
                h = r.uniform(3.2, 4.8)
                tip = p0 + dirz(a) * h * 0.08 + HAUT * h
                c.tube(pl, [p0 + HAUT * BAS, (p0 + tip) / 2, tip], [0.07, 0.055, 0.04], 3, COLONNES["lisse"], lambda k: g.feuilles_os(s, 0.4 * k), r, gris=1.0)
                d = unit(tip - p0)
                k = (1, 1.3, 1.9)[niv]
                fuseau(pl, "Massettes", [tip - d * 0.1, tip + d * 0.1, tip + d * 0.85, tip + d * 1.02], [0.06 * k, 0.17 * k, 0.17 * k, 0.05 * k], (7, 4, 3)[niv], s, r.uniform(0.85, 1.0))
                if niv == 0:
                    fuseau(pl, "Massettes", [tip + d, tip + d * 1.45], [0.03, 0.008], 3, s, 1.0)
        if genre == "iris":
            role = "Fleur_jaune" if t % 3 == 0 else "Fleur_violette"
            for i in range((5, 4, 2)[niv]):
                a = i * 2.1 + t
                p0 = base + dirz(a) * r.uniform(0.15, 0.6)
                h = r.uniform(2.3, 3.5)
                tip = p0 + dirz(a) * 0.3 + HAUT * h
                if niv < 2:
                    c.tube(pl, [p0 + HAUT * BAS, (p0 + tip) / 2, tip], [0.065, 0.05, 0.035], 3, COLONNES["lisse"], lambda k: g.feuilles_os(s, 0.4 * k), r, gris=1.0)
                k = (1, 1.3, 2.0)[niv]
                for j in range(3):
                    aa = a + j * 2.094
                    petale(pl, role, tip, dirz(aa), -0.55, 0.62 * k, 0.40 * k, 0.95, s)
                    if niv < 2:
                        petale(pl, role, tip, dirz(aa + 1.047), 1.15, 0.55 * k, 0.28 * k, 1.0, s)


# ================================================================================================ Terres de Braise
def braise(pl, pts, larg, s, ton=1.0, n=3):
    """Filet incandescent : fuseau qui affleure, effilé aux deux bouts."""
    m = len(pts)
    fuseau(pl, "Braises", pts, [larg * math.sin(math.pi * (0.12 + 0.76 * i / (m - 1))) for i in range(m)], n, s, ton)


def fentes_fut(pl, rng, axe, ray, forme_r, angles, z0, z1, niv, larg):
    """Braises au fond des fentes du fût : un filet en zigzag par fente."""
    zs = [q[2] for q in axe]
    for k, a in enumerate(angles):
        za = z0 + (z1 - z0) * rng.uniform(0.0, 0.45)
        zb = min(z1, za + (z1 - z0) * rng.uniform(0.3, 0.55))
        P = []
        for j, z in enumerate(np.linspace(za, zb, (14, 5, 3)[niv])):
            aa = a + rng.uniform(-0.05, 0.05)
            cz = v3(np.interp(z, zs, [q[0] for q in axe]), np.interp(z, zs, [q[1] for q in axe]), z)
            T = v3(0, 0, 1)
            u = unit(croix(unit(axe[1] - axe[0]), [0.31, 0.95, 0.05]))
            v = croix(unit(axe[1] - axe[0]), u)
            d = u * math.cos(aa) + v * math.sin(aa)
            P.append(cz + d * float(np.interp(z, zs, ray)) * forme_r(z, aa) * 1.07)
        braise(pl, P, larg * (1, 1.3, 1.8)[niv], 0, 1.0, (4, 3, 3)[niv])


def brule(pl, e, niv, part):
    H, R, r0 = e["hauteur"], e["rayon"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["fissuree"]
    axe = courbe([[0, 0, BAS], [0, 0, 0.6], [0.8, 0.2, H * 0.24], [-0.3, 0.6, H * 0.46], [0.6, -0.2, H * 0.62], [0.3, 0.3, H * 0.74]], (24, 10, 5)[niv])
    zs = [q[2] for q in axe]
    ray = [r0 * max(0.42, 1 + 0.5 * math.exp(-max(0, z) / 1.6) - 0.62 * max(0, z) / H) for z in zs]
    fentes = [0.5, 1.5, 2.4, 3.9, 4.6, 5.3]

    def creux(z, a):
        k = 1 + 0.12 * math.sin(5 * a + z * 0.3) + 0.06 * math.sin(11 * a)
        for f in fentes:
            d = abs((a - f + math.pi) % (2 * math.pi) - math.pi)
            k -= 0.30 * math.exp(-(d / 0.20) ** 2)
        return k

    def forme(i, a):
        k = creux(zs[i], a)
        return k, 0.45 + 0.55 * lisse(0.72, 1.1, k)

    fut(pl, axe, ray, (32, 12, 6)[niv], col, lambda i: melange("Base", "Haut", lisse(0.2, 0.9, zs[i] / H)), forme, 2 if niv < 2 else 1)
    if niv < 2:
        fentes_fut(pl, rng, axe, ray, creux, fentes, 0.6, H * 0.62, niv, 0.30)
    else:
        fentes_fut(pl, rng, axe, ray, lambda z, a: 1.0, [0.5, 3.9], 0.6, H * 0.6, niv, 0.20)
    racines(pl, niv, r0 * 1.15, col, rng, 7, 1.5, 0.34)
    if niv == 0:
        for k in range(10):
            a = k * g.GOLD
            d = dirz(a)
            braise(pl, [d * r0 * 1.2 + HAUT * 0.55, d * r0 * 1.9 + HAUT * 0.28 + dirz(a + 1.5) * 0.2, d * r0 * 2.7 + HAUT * 0.08], 0.09, 0)
    pl.haut = v3(0, 0, H * 0.35)
    for s in range(1, S + 1):
        pl.pivots[s] = v3(0, 0, H * 0.45)
    # charpente éclatée : fourches anguleuses, bouts cassés
    departs = [(0.45, 0.62), (0.56, 0.55), (0.68, 0.60), (0.80, 0.50), (0.90, 0.45), (1.0, 0.55), (1.0, 0.45), (1.0, 0.40)]
    for i, (t, rr) in enumerate(departs):
        r = np.random.default_rng(e["graine"] * 100 + i)
        q = axe[int(t * (len(axe) - 1))]
        a = i * g.GOLD + 0.5
        d = unit(dirz(a) + HAUT * (r.uniform(0.3, 0.9) + (1.2 if i > 4 else 0)))
        s = i % S + 1
        L = R * r.uniform(0.62, 0.92) * (1.2 - 0.4 * t)
        lat = unit(croix(HAUT, d))
        mil = q + d * L * 0.5 + lat * r.uniform(-1.6, 1.6) + HAUT * r.uniform(-0.8, 1.0)
        fin = q + d * L + HAUT * r.uniform(0.5, 2.8)
        ep = r0 * rr * (1 - 0.45 * t)
        ax = bois(pl, [q - d * 0.4, mil, fin], ep, ep * 0.34, col, s, r, niv, (8, 5, 3), (7, 3, 2), 0.85)
        if niv == 0 and i % 2 == 0:
            braise(pl, [le(ax, u) + HAUT * (ep * (1 - 0.66 * u) * 0.92) for u in (0.08, 0.2, 0.32, 0.42)], 0.11, s)
        for j, u in enumerate((0.42, 0.72, 0.96)):
            p0 = le(ax, u)
            d2 = unit(d * 0.5 + lat * (1 if j % 2 else -1) * r.uniform(0.6, 1.2) + HAUT * r.uniform(0.0, 0.9))
            f2 = p0 + d2 * L * r.uniform(0.30, 0.55)
            if niv < 2 or j == 1:
                a2 = bois(pl, [p0, (p0 + f2) / 2 + r.normal(0, 0.45, 3), f2], ep * 0.36, 0.06, col, s, r, niv, (6, 4, 3), (5, 2, 1), 0.8)
                for m in range((3, 1, 0)[niv]):
                    b0 = le(a2, 0.35 + 0.28 * m)
                    f3 = b0 + r.normal(0, 1.0, 3) + HAUT * 0.7 + d2 * 0.5
                    bois(pl, [b0, (b0 + f3) / 2 + r.normal(0, 0.2, 3), f3], 0.11, 0.02, col, s, r, niv, (4, 3, 3), (3, 1, 1), 0.75)
                if niv == 0 and r.random() < 0.6:
                    fuseau(pl, "Braises", [a2[-2], a2[-1] + unit(a2[-1] - a2[-2]) * 0.2], [0.11, 0.02], 4, s)
    for k in range((56, 18, 7)[niv]):  # braises et cendres au pied
        r = np.random.default_rng(e["graine"] * 7 + k)
        p = dirz(k * g.GOLD) * (r0 * 1.3 + r.uniform(0.2, 3.5))
        L = r.uniform(0.12, 0.40)
        fuseau(pl, "Braises" if k % 3 == 0 else "Tronc", [p - HAUT * 0.1, p + HAUT * L * 0.5 + r.normal(0, 0.1, 3), p + dirz(r.uniform(0, 6)) * L + HAUT * 0.05], [L * 0.4, L * 0.5, 0.04], (4, 3, 3)[niv], 0, 0.7 if k % 3 == 0 else 0.6)


def souche(pl, e, niv, part):
    H, r0 = e["hauteur"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["fissuree"]
    axe = courbe([[0, 0, BAS], [0, 0, 0.3], [0.1, 0, H * 0.35], [0.25, 0.1, H * 0.6]], (14, 6, 3)[niv])
    zs = [q[2] for q in axe]
    ray = [r0 * (1 + 0.45 * math.exp(-max(0, z) / 1.0) - 0.06 * z / H) for z in zs]
    fentes = [0.9, 1.5, 2.1, 2.9, 4.6]

    def creux(z, a):
        k = 1 + 0.14 * math.sin(6 * a + z * 0.5) + 0.07 * math.sin(13 * a)
        for f in fentes:
            d = abs((a - f + math.pi) % (2 * math.pi) - math.pi)
            k -= 0.28 * math.exp(-(d / 0.18) ** 2)
        return k

    fut(pl, axe, ray, (36, 14, 7)[niv], col, lambda i: {"Base": 1.0}, lambda i, a: (creux(zs[i], a), 0.45 + 0.55 * lisse(0.72, 1.1, creux(zs[i], a))), 2 if niv < 2 else 1)
    fentes_fut(pl, rng, axe, ray, creux if niv < 2 else (lambda z, a: 1.0), fentes, 0.2, H * 0.6, niv, 0.30)
    racines(pl, niv, r0 * 1.1, col, rng, 8, 1.7, 0.36)
    if niv == 0:  # braises entre les racines
        for k in range(9):
            a = k * g.GOLD
            d = dirz(a)
            braise(pl, [d * r0 * 1.15 + HAUT * 0.75, d * r0 * 1.75 + HAUT * 0.40 + dirz(a + 1.5) * 0.25, d * r0 * 2.6 + HAUT * 0.10], 0.14, 0)
    top = axe[-1]
    pl.haut = v3(0, 0, H * 0.3)
    for s in range(1, S + 1):
        pl.pivots[s] = v3(0, 0, H * 0.4)
    n = (22, 11, 6)[niv]
    for i in range(n):  # éclats calcinés du tronc rompu
        r = np.random.default_rng(e["graine"] * 100 + i)
        a = i * 2 * math.pi / n + r.uniform(-0.15, 0.15)
        d = dirz(a)
        h = H * (0.04 + 0.50 * max(0, math.cos(a - 1.8)) ** 2 + r.uniform(0.0, 0.22))
        p0 = top + d * r0 * r.uniform(0.68, 0.80) - HAUT * 0.9
        c.tube(pl, [p0, p0 + HAUT * h * 0.6 + d * 0.12, p0 + HAUT * (h + 0.9) + d * r.uniform(-0.25, 0.35)], [r0 * 0.30 * (1, 1.3, 1.9)[niv], r0 * 0.17 * (1, 1.2, 1.7)[niv], 0.02],
               (7, 4, 3)[niv], col, lambda k: {"Base": 1.0}, r, gris=0.7)
    for i in range((34, 10, 4)[niv]):  # braises dans le cœur creux
        r = np.random.default_rng(e["graine"] * 31 + i)
        p = top + dirz(i * g.GOLD) * r0 * 0.55 * math.sqrt(r.random()) + HAUT * r0 * 0.20
        L = r.uniform(0.25, 0.65) * (1, 1.5, 2.3)[niv]
        fuseau(pl, "Braises" if i % 2 else "Tronc", [p - HAUT * L, p + HAUT * L * 0.3, p + HAUT * L], [L * 0.5, L * 0.6, 0.03], (5, 3, 3)[niv], 0, 0.85 if i % 2 else 0.5)
    for i in range((3, 2, 1)[niv]):  # tronçons tombés
        r = np.random.default_rng(e["graine"] * 7 + i)
        a = i * 2.3 + 0.7
        p0 = dirz(a) * r0 * 2.0 + HAUT * 0.35
        p1 = p0 + dirz(a + r.uniform(0.9, 1.6)) * r.uniform(2.0, 3.5)
        bois(pl, [p0, (p0 + p1) / 2 + HAUT * 0.15, p1], 0.55, 0.22, col, 0, r, niv, (9, 5, 3), (5, 2, 1), 0.7, lambda k: {"Base": 1.0})
        if niv == 0:
            braise(pl, [p0 + (p1 - p0) * u + HAUT * (0.55 - 0.3 * u) for u in (0.1, 0.25, 0.4, 0.55)], 0.09, 0)


# ================================================================================================ Confins Brisés
def corrompu(pl, e, niv, part):
    H, R, r0 = e["hauteur"], e["rayon"], e["tronc"]
    rng = np.random.default_rng(e["graine"])
    col = COLONNES["crevassee"]
    axe = courbe([[0, 0, BAS], [0, 0, 0.5], [2.0, 0.4, H * 0.18], [0.6, -1.8, H * 0.33], [-2.2, 0.2, H * 0.46], [-0.4, 1.8, H * 0.58], [2.2, 0.2, H * 0.68], [1.0, -0.8, H * 0.76]], (36, 14, 7)[niv])
    zs = [q[2] for q in axe]
    ray = [r0 * max(0.32, 1 + 0.6 * math.exp(-max(0, z) / 1.5) - 0.7 * max(0, z) / H) for z in zs]

    def forme(i, a):
        tw = 3 * a + zs[i] * 0.75
        return 1 + 0.30 * math.sin(tw) + 0.10 * math.sin(7 * a - zs[i]), 0.55 + 0.45 * lisse(-1, 0.6, math.sin(tw))

    fut(pl, axe, ray, (24, 10, 5)[niv], col, lambda i: melange("Base", "Haut", lisse(0.2, 0.9, zs[i] / H)), forme, 2 if niv < 2 else 1)
    racines(pl, niv, r0 * 1.2, col, rng, 7, 2.0, 0.34)
    pl.haut = v3(0, 0, H * 0.35)
    for s in range(1, S + 1):
        pl.pivots[s] = v3(0, 0, H * 0.45)
    # nervures violettes qui montent avec la torsion
    if niv < 2:
        u0 = unit(croix(unit(axe[1] - axe[0]), [0.31, 0.95, 0.05]))
        v0 = croix(unit(axe[1] - axe[0]), u0)
        for k in range(3):
            P = []
            for j, z in enumerate(np.linspace(0.8 + k * 1.5, H * (0.45 + 0.1 * k), (24, 8)[niv])):
                a = (math.pi / 2 - z * 0.75 + 2 * math.pi * k) / 3
                cz = v3(np.interp(z, zs, [q[0] for q in axe]), np.interp(z, zs, [q[1] for q in axe]), z)
                P.append(cz + (u0 * math.cos(a) + v0 * math.sin(a)) * float(np.interp(z, zs, ray)) * 1.27)
            fuseau(pl, "Lueur", P, [0.09 * (1, 1.4)[niv] * math.sin(math.pi * (0.08 + 0.84 * j / (len(P) - 1))) for j in range(len(P))], 3, 0)
    bouts = []
    departs = [(0.30, 0.55), (0.45, 0.62), (0.58, 0.60), (0.70, 0.55), (0.84, 0.50), (1.0, 0.55), (1.0, 0.45)]
    for i, (t, rr) in enumerate(departs):
        r = np.random.default_rng(e["graine"] * 100 + i)
        q = axe[int(t * (len(axe) - 1))]
        a = i * g.GOLD + 1.0
        d, s = dirz(a), i % S + 1
        lat = croix(HAUT, d)
        L = R * r.uniform(0.7, 1.05) * (1.15 - 0.4 * t)
        pts = [q - d * 0.4, q + d * L * 0.35 + HAUT * r.uniform(1.0, 3.0) + lat * r.uniform(-1.5, 1.5), q + d * L * 0.68 + HAUT * r.uniform(-0.6, 1.0) + lat * r.uniform(-2, 2),
               q + d * L * 0.92 + HAUT * r.uniform(1.0, 3.2), q + d * L * 0.74 + lat * r.uniform(-2, 2) + HAUT * r.uniform(3.0, 4.2)]
        ep = r0 * rr * (1 - 0.4 * t)
        ax = bois(pl, pts, ep, 0.06, col, s, r, niv, (8, 5, 3), (14, 6, 3), 0.85)
        bouts.append((ax[-1], s))
        for j, u in enumerate((0.34, 0.56, 0.76)):
            p0 = le(ax, u)
            d2 = unit(d * 0.3 + lat * (1 if j % 2 else -1) + HAUT * r.uniform(-0.2, 1.1))
            f2 = p0 + d2 * L * r.uniform(0.28, 0.48)
            if niv < 2 or j == 1:
                a2 = bois(pl, [p0, p0 + d2 * L * 0.2 + HAUT * r.uniform(-0.5, 1.2), f2 - HAUT * r.uniform(-0.6, 1.2), f2 + r.normal(0, 0.7, 3)], ep * 0.36, 0.03, col, s, r, niv, (6, 3, 3), (7, 3, 1), 0.8)
                bouts.append((a2[-1], s))
                if niv == 0:
                    for m in range(2):
                        b0 = le(a2, 0.35 + 0.35 * m)
                        bois(pl, [b0, b0 + r.normal(0, 0.5, 3), b0 + r.normal(0, 1.1, 3) + HAUT * 0.5], 0.09, 0.02, col, s, r, niv, (3, 3, 3), (3, 1, 1), 0.7)
    for i, (q, s) in enumerate(bouts):  # feuilles rares, en petites grappes
        r = np.random.default_rng(e["graine"] * 1000 + i)
        if i % 3 == 2:
            continue
        nb = max(1, int((14, 3, 2)[niv] * (part if niv else min(1, part))))
        if niv == 2 and i % 2:
            continue
        houppe(pl, niv, q, 1.3, 0.9, s, r, nb, (1.15, 2.0, 2.6)[niv], (C_VIOLET,), plat=0.4, roles=("Feuilles_violettes_ombre", "Feuilles_violettes", "Feuilles_violettes"))
    for k in range((22, 9, 5)[niv]):  # cristaux au pied, dans les fourches et sous les branches
        r = np.random.default_rng(e["graine"] * 7 + k)
        if k < 14:
            a = k * g.GOLD
            p0 = dirz(a) * r0 * r.uniform(1.5, 3.4) - HAUT * 0.35
            d = unit(dirz(a) * r.uniform(0.2, 0.9) + HAUT)
            L = r.uniform(0.9, 3.4) * (1 if k % 3 else 1.3)
        else:
            z = r.uniform(H * 0.2, H * 0.6)
            a = r.uniform(0, 6.28)
            p0 = v3(np.interp(z, zs, [q[0] for q in axe]), np.interp(z, zs, [q[1] for q in axe]), z) + dirz(a) * float(np.interp(z, zs, ray)) * 0.7
            d = unit(dirz(a) + HAUT * r.uniform(0.0, 0.8))
            L = r.uniform(0.9, 1.8)
        cg.cristal(pl, p0, d, L * (1, 1.1, 1.5)[niv], L * 0.18, (6, 4, 3)[niv], 0, r.uniform(0.6, 1.0))


# ================================================================================================ fiches
PALM = dict(Tronc=(178, 140, 100), Feuilles_ombre=(92, 138, 74), Feuilles_milieu=(130, 170, 76), Feuilles_lumiere=(178, 202, 88), Feuilles_seche=(188, 150, 86), Dattes=(214, 138, 46))
CYP = dict(Tronc=(140, 112, 92), Feuilles_ombre=(50, 96, 70), Feuilles_milieu=(70, 124, 76), Feuilles_lumiere=(112, 156, 82))
ACA = dict(Tronc=(150, 116, 92), Feuilles_ombre=(112, 134, 62), Feuilles_milieu=(152, 168, 70), Feuilles_lumiere=(200, 198, 88))
TROP = dict(Tronc=(176, 160, 134), Feuilles_ombre=(34, 110, 80), Feuilles_milieu=(54, 148, 78), Feuilles_lumiere=(120, 190, 74), Feuilles_liane=(84, 140, 66))
FROM = dict(Tronc=(172, 168, 148), Feuilles_ombre=(56, 116, 68), Feuilles_milieu=(104, 156, 70), Feuilles_lumiere=(172, 198, 82), Feuilles_liane=(108, 148, 62))
BAMB = dict(Tronc=(178, 202, 96), Feuilles_ombre=(78, 134, 62), Feuilles_milieu=(130, 178, 70), Feuilles_lumiere=(190, 214, 96))
PALE = dict(Tronc=(142, 112, 92), Feuilles_ombre=(42, 98, 70), Feuilles_milieu=(68, 130, 72), Feuilles_lumiere=(124, 168, 74))
NOYE = dict(Tronc=(150, 142, 126), Feuilles_ombre=(84, 112, 70), Feuilles_milieu=(120, 144, 80), Feuilles_lumiere=(164, 176, 96), Feuilles_mousse=(160, 176, 134))
NENU = dict(Tronc=(96, 120, 68), Feuilles_ombre=(48, 108, 66), Feuilles_milieu=(78, 136, 68), Feuilles_lumiere=(128, 166, 70), Fleur_blanche=(250, 244, 230), Fleur_rose=(240, 142, 178), Fleur_coeur=(250, 196, 40))
JONC = dict(Tronc=(130, 150, 82), Feuilles_ombre=(78, 118, 62), Feuilles_milieu=(120, 154, 70), Feuilles_lumiere=(176, 182, 86), Feuilles_iris=(76, 140, 96), Fleur_violette=(132, 90, 206), Fleur_jaune=(246, 204, 44), Massettes=(116, 70, 40))
BRU = dict(Tronc=(94, 78, 72), Braises=(255, 104, 24))
COR = dict(Tronc=(100, 82, 108), Feuilles_violettes_ombre=(112, 52, 150), Feuilles_violettes=(176, 92, 214), Cristaux=(84, 44, 128), Lueur=(150, 70, 200))

# proche, moyen (18 %), loin (4 %) en triangles au plus
FORMES = {
    "palmier_dattier": dict(genre="palmier", region="Mer de Sable", hauteur=30.0, tronc=0.92, penche=0.0, graine=401, couleurs=PALM, poids=3, budget=(9000, 1620, 360)),
    "palmier_penche": dict(genre="palmier", region="Mer de Sable", hauteur=25.0, tronc=0.80, penche=9.0, graine=409, couleurs=PALM, poids=2, budget=(9000, 1620, 360)),
    "cypres_fin": dict(genre="cypres", region="Mer de Sable", hauteur=31.0, tronc=0.75, rayon=3.1, graine=419, couleurs=CYP, poids=2, budget=(5600, 1000, 240)),
    "acacia_parasol": dict(genre="acacia", region="Steppes d'Ocre", hauteur=25.0, tronc=1.25, rayon=17.0, fourche=8.0, maitresses=5, graine=421, couleurs=ACA, poids=2, budget=(9000, 1620, 360)),
    "acacia_bas": dict(genre="acacia", region="Steppes d'Ocre", hauteur=13.0, tronc=0.75, rayon=10.0, fourche=3.6, maitresses=4, graine=431, couleurs=ACA, poids=3, budget=(5600, 1000, 260)),
    "arbre_contreforts": dict(genre="tropical", region="Verte Démesure", hauteur=56.0, tronc=3.0, rayon=24.0, graine=433, couleurs=TROP, poids=1, carte=3.4, densite=(4.6, 0.95, 0.16), budget=(9000, 1620, 420)),
    "fromager_lianes": dict(genre="fromager", region="Verte Démesure", hauteur=46.0, tronc=2.8, rayon=21.0, graine=439, couleurs=FROM, poids=1, carte=2.9, densite=(4.4, 0.7, 0.16), budget=(9000, 1620, 420)),
    "bambous_geants": dict(genre="bambous", region="Verte Démesure", hauteur=42.0, tronc=0.62, rayon=9.0, cannes=13, carte=3.0, graine=443, couleurs=BAMB, poids=2, budget=(9000, 1620, 420)),
    "bambous_petits": dict(genre="bambous", region="Verte Démesure", hauteur=13.0, tronc=0.23, rayon=4.5, cannes=18, carte=1.7, graine=449, couleurs=BAMB, poids=3, budget=(5600, 1000, 290)),
    "paletuvier": dict(genre="paletuvier", region="Basses-Fanges", hauteur=21.0, tronc=1.0, rayon=11.0, graine=457, couleurs=PALE, poids=3, carte=2.0, budget=(8000, 1440, 340)),
    "arbre_marais_mousses": dict(genre="noye", region="Basses-Fanges", hauteur=30.0, tronc=1.45, rayon=11.0, graine=461, couleurs=NOYE, poids=2, budget=(8800, 1580, 380)),
    "nenuphars": dict(genre="nenuphars", region="Basses-Fanges", hauteur=1.0, tronc=0.0, graine=463, couleurs=NENU, poids=3, budget=(3600, 700, 130)),
    "joncs_iris": dict(genre="joncs", region="Basses-Fanges", hauteur=5.0, tronc=0.0, graine=467, couleurs=JONC, poids=3, budget=(4200, 900, 300)),
    "arbre_brule": dict(genre="brule", region="Terres de Braise", hauteur=30.0, tronc=1.5, rayon=12.0, graine=479, couleurs=BRU, poids=2, budget=(8800, 1580, 380)),
    "souche_brulee": dict(genre="souche", region="Terres de Braise", hauteur=6.0, tronc=2.1, graine=487, couleurs=BRU, poids=3, budget=(5000, 900, 290)),
    "arbre_corrompu": dict(genre="corrompu", region="Confins Brisés", hauteur=26.0, tronc=1.5, rayon=11.0, graine=491, couleurs=COR, poids=2, budget=(9000, 1620, 380)),
}
GENRES = {"palmier": palmier, "cypres": cypres, "acacia": acacia, "tropical": geant, "fromager": geant, "bambous": bambous, "paletuvier": paletuvier,
          "noye": noye, "nenuphars": nenuphars, "joncs": joncs, "brule": brule, "souche": souche, "corrompu": corrompu}
MATIERES = {"Tronc": "Wood", "Cristaux": "Glass", "Braises": "Neon", "Lueur": "Neon", "Dattes": "SmoothPlastic", "Massettes": "Fabric"}
PLEINES = {"Tronc", "Cristaux", "Braises", "Lueur", "Dattes", "Massettes", "Fleur_coeur"}


def batir(nom, niv):
    e = dict(FORMES[nom], nom=nom)
    best = None
    for part in (1.0, 0.9, 0.8, 0.7, 0.6, 0.5, 0.42, 0.34, 0.26, 0.19, 0.13, 0.08, 0.04):
        pl = g.Plante(nom + SUFFIXES[niv], niv, S)
        GENRES[e["genre"]](pl, e, niv, part)
        t = pl.tris()
        best = pl
        if sum(t.values()) <= e["budget"][niv]:
            break
    else:
        print(f"ATTENTION {nom} niveau {niv} : {sum(t.values())} > {e['budget'][niv]}", flush=True)
    assert max(best.tris().values()) <= 10000, (nom, best.tris())
    return best


def collisions(e):
    """Boîtes simples le long du fût (repère Blender : Z en haut)."""
    genre, H, r = e["genre"], e["hauteur"], e["tronc"]
    if genre in ("nenuphars", "joncs"):
        return []

    def boite(x, y, z0, z1, l):
        return dict(centre=[round(x, 2), round(y, 2), round((z0 + z1) / 2, 2)], taille=[round(l, 2), round(l, 2), round(z1 - z0, 2)])

    if genre == "bambous":
        return [boite(0, 0, 0, min(H * 0.35, 10), e["rayon"] * 0.95)]
    if genre == "palmier":
        p = e["penche"]
        return [boite(p * f, 0, H * 0.82 * i / 4, H * 0.82 * (i + 1) / 4, 2 * r) for i, f in enumerate((0.08, 0.28, 0.55, 0.85))]
    if genre in ("tropical", "fromager"):
        return [boite(0, 0, 0, 5, 4.2 * r), boite(0, 0, 5, H * 0.55, 1.9 * r)]
    if genre == "paletuvier":
        return [boite(0, 0, 0, H * 0.27, e["rayon"] * 0.8), boite(0, 0, H * 0.27, H * 0.55, 2 * r)]
    if genre == "noye":
        return [boite(0, 0, 0, 3, 3.4 * r), boite(0, 0, 3, H * 0.6, 1.8 * r)]
    if genre == "souche":
        return [boite(0, 0, 0, H * 0.75, 2.1 * r)]
    if genre == "corrompu":
        return [boite(1.2, 0, 0, H * 0.22, 2.6 * r), boite(-0.3, -0.9, H * 0.22, H * 0.4, 2 * r), boite(-1.3, 0.6, H * 0.4, H * 0.55, 1.8 * r)]
    haut = e.get("fourche", H * 0.6)
    return [boite(0, 0, 0, haut, 2.1 * r)]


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
        assert max(len([r for r, q in a.pieces.items() if q.I]) for a in A) <= 8, (nom, roles)
        M[nom] = dict(nom=nom, region=e["region"], fichier=nom + ".glb", lods=[nom + "_LOD1.glb", nom + "_LOD2.glb"], poids=e["poids"],
                      taille=[round(float(v), 2) for v in P.max(0) - P.min(0)], hauteur=round(float(P[:, 2].max()), 2), enfoncement=round(-float(P[:, 2].min()), 2),
                      emprise=[[round(float(v), 2) for v in P.min(0)[:2]], [round(float(v), 2) for v in P.max(0)[:2]]],
                      triangles={k: dict(total=sum(a.tris().values()), **a.tris()) for k, a in zip(("proche", "moyen", "loin"), A)},
                      couleurs_defaut={r: list(e["couleurs"][r]) for r in roles},
                      matieres={r: MATIERES.get(r, "Grass") for r in roles},
                      textures={r: "ecorces_couleur.png" if r == "Tronc" else "rameaux_e.png" for r in roles},
                      double_face=True, collisions=collisions(e))
        if e["genre"] in ("nenuphars", "joncs"):
            M[nom]["carreau"] = [8, 8]
            M[nom]["pose"] = "surface de l'eau à z = 0" if e["genre"] == "nenuphars" else "rive : sol ou eau peu profonde à z = 0"
        for n, pl in enumerate(A):
            g.ecrire_glb(os.path.join(DOSSIER, nom + SUFFIXES[n] + ".glb"), [pl], avec_os=n == 0)
        print(nom, [sum(a.tris().values()) for a in A], "max pièce", max(A[0].tris().values()), "haut", M[nom]["hauteur"], "large", M[nom]["taille"][:2], flush=True)
    man = dict(version=1, domaine="arbres_regions", unite="1 unité = 1 stud, Z haut, sol à z = 0 (GLB : Y haut)", angles="degres",
               couleurs="Couleur vue = couleurs_defaut x texture (gris + alpha, coupure à 0,5) x couleur de sommet (COLOR_0, sRGB direct).",
               textures_source="art/export/vegetation (rameaux_e.png, ecorces_couleur.png, ecorces_relief.png)",
               distances="proche (avec os) jusqu'à 60 studs ; _LOD1 jusqu'à 180 ; _LOD2 au-delà",
               modeles=[M[n] for n in FORMES if n in M])
    json.dump(man, open(chemin, "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if a[0] == "atlas":
        atlas()
    else:
        lot(a[1:] or list(FORMES))
