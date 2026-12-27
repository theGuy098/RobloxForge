"""Conifères à os : épicéas, sapins (dont enneigés), pins sylvestres, mélèze, cèdres, arbre mort.
Reprend le bois, les os et l'écriture GLB de plantes_gen.py.

    python3 conifere_gen.py atlas          -> art/export/vegetation/rameaux_c.png (rameaux d'aiguilles, gris + alpha)
    python3 conifere_gen.py glb [nom ...]  -> art/export/carte/coniferes/ : <nom>.glb (proche, os), _LOD1, _LOD2, manifeste

Repère : Z en haut, studs, pied en (0, 0, 0). Budgets : moyen 2 000 triangles, loin 500 (contrôlés ici).
"""
import json
import math
import os
import sys

import numpy as np

import plantes_gen as g
from plantes_gen import COLONNES, HAUT, croix, lisse, melange, sommet, unit
from arbres_gen import courbe

OUT = os.path.join(g.ICI, "..", "..", "export", "vegetation")
ATLAS = os.path.join(OUT, "rameaux_c.png")

# cases 4 x 4 de rameaux_c.png
C_PLUME, C_RIDEAU, C_POUSSE, C_PLUME_M, C_RIDEAU_M, C_BRANCHE = (0, 1), (2, 3), (4,), (5,), (6,), (7, 8)
C_TOUFFE, C_NEIGE = 9, 10


# ================================================================================================ atlas
def atlas():
    import planche2 as p2
    pf = p2.pf
    pf.DEMI["epine"] = [(0, 0), (0.085, 0.14), (0.080, 0.60), (0, 1)]

    def brosse(img, rng, ss, pts, larg, lg, ton, pas=0.011, bout=0.0, bois=0.34):
        """Une ramille (polyligne en fractions de case) hérissée d'aiguilles courtes sur tout son tour."""
        T = img.shape[0]
        P = np.array(pts, float)
        D = np.linalg.norm(np.diff(P, axis=0), axis=1)
        S = np.concatenate([[0], np.cumsum(D)])
        L = S[-1]
        au = lambda s: np.array([np.interp(s, S, P[:, 0]), np.interp(s, S, P[:, 1])])
        for j in range(10):
            a, b = au(L * j / 10), au(L * (j + 1) / 10)
            pf.tige(img, (T * a[0], T * a[1]), (T * b[0], T * b[1]), T * larg * (1.2 - 0.8 * j / 10), bois)
        n = max(4, int(L / pas))
        for i in range(n):
            s = L * (i + rng.uniform(0.1, 0.9)) / n
            x, y = au(s)
            u = au(min(L, s + 0.02)) - au(max(0, s - 0.02))
            a0 = math.atan2(u[0], -u[1])
            k = s / L
            clair = 1 + bout * lisse(0.6, 1.0, k)
            for c, ecart, court in ((-1, 0.95, 1.0), (1, 0.95, 1.0), (rng.choice((-1, 1)), 0.30, 0.75)):
                t = ton * rng.uniform(0.62, 1.0) * clair
                pf.poser_feuille(img, "epine", T * x, T * y, a0 + c * ecart * rng.uniform(0.6, 1.3), T * lg * court * rng.uniform(0.75, 1.15) * (1 - 0.2 * k), min(1.0, t), ss, 0.12)
        x, y = au(L)
        u = au(L) - au(L - 0.03)
        a0 = math.atan2(u[0], -u[1])
        for d in (-0.6, 0.0, 0.6):
            pf.poser_feuille(img, "epine", T * x, T * y, a0 + d, T * lg * 0.8, min(1.0, ton * (1 + bout)), ss, 0.12)

    def arc(x0, y0, a, L, pli, n=7):
        """Ramille courbe : part de (x0, y0) sous l'angle a (0 = vers le haut), se plie de `pli` radians."""
        pts = [(x0, y0)]
        for i in range(1, n + 1):
            b = a + pli * i / n
            x0, y0 = x0 + math.sin(b) * L / n, y0 - math.cos(b) * L / n
            pts.append((min(0.965, max(0.035, x0)), min(0.975, max(0.025, y0))))
        return pts

    def plume(img, rng, ss, ramilles=11, lg=0.050, sous=0.6, ouvert=0.95):
        """Branche vue de dessus : axe courbe, ramilles alternes inégales portant elles-mêmes des brindilles."""
        axe = arc(0.5, 0.975, rng.uniform(-0.12, 0.12), 0.90, rng.uniform(-0.25, 0.25), 12)
        au = lambda k: axe[min(12, int(k * 12))]
        for i in range(ramilles):
            k = 0.06 + 0.80 * (i + rng.uniform(0.0, 0.7)) / ramilles
            s = 1 if i % 2 else -1
            a = s * ouvert * rng.uniform(0.75, 1.25)
            L = (0.46 * (1 - k) ** 0.7 + 0.07) * rng.uniform(0.6, 1.1)
            x0, y0 = au(k)
            r = arc(x0, y0, a, L, -s * rng.uniform(0.1, 0.55))
            ton = 0.68 + 0.26 * k
            for j in (2, 4, 6):
                if rng.random() < sous and L > 0.16:
                    s2 = rng.choice((-1, 1))
                    brosse(img, rng, ss, arc(r[j][0], r[j][1], a + s2 * rng.uniform(0.6, 1.0), L * rng.uniform(0.22, 0.42), -s2 * 0.25), 0.004, lg * 0.85, ton * 0.92)
            brosse(img, rng, ss, r, 0.006, lg, ton, bout=0.3)
        brosse(img, rng, ss, axe, 0.011, lg * 1.1, 0.96, bout=0.3, bois=0.30)

    def rideau(img, rng, ss, brins=10, lg=0.046, long_=1.0):
        """Peigne : une branche porteuse en haut de case, des ramilles pendantes de longueurs très inégales."""
        porteuse = [(0.04 + 0.92 * i / 8, 0.055 + 0.020 * math.sin(i * 1.3 + rng.random())) for i in range(9)]
        ordre = list(range(brins))
        rng.shuffle(ordre)
        for i in ordre:
            x0 = 0.08 + 0.84 * (i + rng.uniform(0.15, 0.85)) / brins
            y0 = float(np.interp(x0, [p[0] for p in porteuse], [p[1] for p in porteuse]))
            L = min(0.90, rng.uniform(0.30, 0.90) * (1.0 - 0.25 * abs(x0 - 0.5)) * long_)
            a = math.pi + rng.uniform(-0.30, 0.30)
            r = arc(x0, y0, a, L, rng.uniform(-0.45, 0.45))
            ton = rng.uniform(0.66, 1.0)
            for j in (1, 2, 3, 4, 5):
                if rng.random() < 0.5:
                    s = rng.choice((-1, 1))
                    brosse(img, rng, ss, arc(r[j][0], r[j][1], a + s * rng.uniform(0.35, 0.75), L * rng.uniform(0.15, 0.34), -s * 0.3, 4), 0.003, lg * 0.85, ton * 0.85)
            brosse(img, rng, ss, r, 0.005, lg, ton, bout=0.25)
        brosse(img, rng, ss, porteuse, 0.010, lg * 1.15, 0.90, pas=0.008)

    def pousses(img, rng, ss):
        for i in range(9):
            a = rng.uniform(-1.15, 1.15)
            brosse(img, rng, ss, arc(0.5, 0.97, a * 0.35, 0.28, a * 0.3), 0.008, 0.070, 0.72)
            r = arc(0.5 + math.sin(a * 0.35) * 0.2, 0.97 - 0.25, a, rng.uniform(0.25, 0.55) * (1.2 - 0.35 * abs(a)), -a * 0.35)
            brosse(img, rng, ss, r, 0.006, 0.072, 0.90, bout=0.25)
        brosse(img, rng, ss, arc(0.5, 0.97, 0.03, 0.90, 0.0), 0.012, 0.075, 0.92, bout=0.15)

    def branche(img, rng, ss):
        """Branche entière de loin : plumes en haut, frange pendante au bord, aiguilles grosses, silhouette déchirée."""
        for i in range(8):
            y = 0.90 - 0.095 * i + rng.uniform(-0.03, 0.03)
            for s in (-1, 1):
                L = (0.50 * (1 - i / 9.5)) * rng.uniform(0.65, 1.05)
                r = arc(0.5, y, s * rng.uniform(0.9, 1.35), L, s * rng.uniform(0.2, 0.9))
                brosse(img, rng, ss, r, 0.012, 0.082, rng.uniform(0.7, 1.0), pas=0.016, bout=0.25)
                for j in (2, 4, 6):
                    if rng.random() < 0.7:
                        brosse(img, rng, ss, arc(r[j][0], r[j][1], math.pi - s * 0.3 + rng.uniform(-0.4, 0.4), rng.uniform(0.07, 0.18), 0.0, 4), 0.007, 0.075, rng.uniform(0.6, 0.85), pas=0.018)
        brosse(img, rng, ss, arc(0.5, 0.98, 0.0, 0.93, 0.05), 0.016, 0.090, 0.92, pas=0.014, bout=0.2)

    def touffe(img, rng, ss):
        """Bouquets d'aiguilles longues en éventail (pins) : une masse ronde à bord déchiqueté."""
        T = img.shape[0]
        pts = [(0.5, 0.5)] + [(0.5 + 0.30 * math.cos(a), 0.5 + 0.28 * math.sin(a)) for a in np.arange(7) * 0.9] + [(rng.uniform(0.32, 0.68), rng.uniform(0.32, 0.68)) for _ in range(3)]
        rng.shuffle(pts)
        for x, y in pts:
            ton = rng.uniform(0.74, 1.0) * (1.08 - 0.20 * y)
            for i in range(24):
                a = rng.uniform(0, 6.28)
                pf.poser_feuille(img, "epine", T * x, T * y, a, T * rng.uniform(0.10, 0.19), min(1.0, ton * rng.uniform(0.75, 1.15)), ss, 0.12)

    def neige(img, rng, ss):
        """Paquet de neige sur une branche : boules douces le long d'une palme, bord festonné."""
        T = img.shape[0]
        yy, xx = np.mgrid[0:T, 0:T].astype(np.float32) / T
        boules = []
        for i in range(13):
            y = 0.90 - 0.063 * i
            large = 0.30 * math.sin(math.pi * min(1, 0.12 + 0.075 * i)) + 0.02
            boules.append((0.5 + rng.uniform(-0.03, 0.03), y, 0.075))
            for c in (-1, 1):
                boules.append((0.5 + c * large * rng.uniform(0.5, 1.0), y + 0.05 * rng.random(), rng.uniform(0.045, 0.085)))
        for x, y, r in boules:
            d = np.hypot(xx - x, yy - y) / r
            m = d < 1
            img[..., 0][m] = np.clip(1.0 - 0.22 * np.clip((yy - y) / r, 0, 1) - 0.08 * d ** 3, 0, 1)[m]
            img[..., 1][m] = 1.0

    D = {
        0: lambda i, r, s: plume(i, r, s), 1: lambda i, r, s: plume(i, r, s, 9, 0.054, 0.45, 1.1),
        2: lambda i, r, s: rideau(i, r, s), 3: lambda i, r, s: rideau(i, r, s, 8, 0.050, 0.85),
        4: pousses,
        5: lambda i, r, s: plume(i, r, s, 13, 0.064, 0.7), 6: lambda i, r, s: rideau(i, r, s, 13, 0.062, 1.0),
        7: branche, 8: branche, 9: touffe, 10: neige,
    }
    p2.planche(ATLAS, graine=57, dessins=D)
    from PIL import Image  # variante éclaircie (mélèze doré) : mêmes cases, gris relevé

    R_, G_, B_, A_ = Image.open(ATLAS).split()
    clair = R_.point(lambda v: int(115 + 0.55 * v))
    Image.merge("RGBA", (clair, clair, clair, A_)).save(ATLAS.replace(".png", "_clair.png"), optimize=True)


# ================================================================================================ formes
S = 3  # secteurs d'os, empilés
VERT = dict(Tronc=(148, 118, 98), Feuilles_ombre=(56, 116, 90), Feuilles_milieu=(88, 158, 96), Feuilles_lumiere=(150, 204, 104))
BLEU = dict(Tronc=(142, 120, 106), Feuilles_ombre=(52, 108, 104), Feuilles_milieu=(80, 146, 122), Feuilles_lumiere=(134, 192, 144))
SAPIN = dict(Tronc=(152, 130, 114), Feuilles_ombre=(44, 108, 86), Feuilles_milieu=(68, 144, 98), Feuilles_lumiere=(118, 188, 112))
NEIGE = dict(Tronc=(138, 116, 104), Feuilles_ombre=(66, 112, 108), Feuilles_milieu=(94, 144, 126), Feuilles_lumiere=(148, 190, 166), Feuilles_neige=(242, 248, 255))
PIN = dict(Tronc=(204, 136, 90), Feuilles_ombre=(92, 150, 108), Feuilles_milieu=(128, 188, 114), Feuilles_lumiere=(184, 224, 126))
MELEZE = dict(Tronc=(148, 116, 94), Feuilles_ombre=(248, 172, 44), Feuilles_milieu=(255, 208, 58), Feuilles_lumiere=(255, 240, 112))
JEUNE = dict(Tronc=(138, 112, 94), Feuilles_ombre=(52, 112, 72), Feuilles_milieu=(88, 154, 78), Feuilles_lumiere=(152, 200, 90))
CEDRE = dict(Tronc=(156, 120, 102), Feuilles_ombre=(66, 124, 120), Feuilles_milieu=(108, 168, 148), Feuilles_lumiere=(172, 214, 180))
MORT = dict(Tronc=(196, 188, 174), Feuilles_lichen=(156, 176, 128))

# ech : taille des cartes et des étages ; expo : profil (1 = cône droit, < 1 = bombé) ; monte : port des branches bas/haut ;
# peigne : longueur des ramilles pendantes ; poids : part dans le bosquet de la planche
BASE = dict(genre="epicea", expo=0.92, monte=(-0.10, 0.75), releve=0.72, peigne=1.0, pas=(2.35, 1.40), ech=1.0, mort=30, trous=3, neige=False, poids=2)


def F(**k):
    return dict(BASE, **k)


FORMES = {
    "epicea_grand": F(hauteur=44.0, couronne=7.4, rayon=9.4, tronc=1.0, chute=0.40, graine=7, couleurs=VERT, poids=3),
    "epicea_moyen": F(hauteur=31.0, couronne=4.2, rayon=8.4, tronc=0.72, chute=0.46, graine=19, couleurs=BLEU, ech=0.92, expo=1.05, mort=18, poids=3),
    "epicea_elance": F(hauteur=36.0, couronne=6.0, rayon=5.4, tronc=0.66, chute=0.66, graine=31, couleurs=VERT, ech=0.80, expo=0.62, peigne=1.35, releve=0.55, mort=22),
    "sapin_grand": F(hauteur=38.0, couronne=6.0, rayon=9.0, tronc=0.95, chute=0.17, graine=43, couleurs=SAPIN, monte=(0.04, 0.60), expo=0.74, peigne=0.45, releve=0.9, pas=(3.0, 1.5), trous=1, mort=16),
    "sapin_neige_grand": F(hauteur=34.0, couronne=4.6, rayon=9.2, tronc=0.85, chute=0.36, graine=53, couleurs=NEIGE, monte=(-0.20, 0.30), releve=0.55, peigne=0.60, pas=(3.1, 1.6), neige=True, mort=14, poids=0),
    "sapin_neige_petit": F(hauteur=20.0, couronne=2.2, rayon=6.0, tronc=0.46, chute=0.42, graine=61, couleurs=NEIGE, monte=(-0.20, 0.30), releve=0.55, ech=0.76, peigne=0.55, pas=(2.7, 1.4), neige=True, mort=6, poids=0),
    "melese_dore": F(hauteur=33.0, couronne=6.5, rayon=7.6, tronc=0.70, chute=0.34, graine=71, couleurs=MELEZE, atlas="rameaux_c_clair.png", ech=0.86, expo=0.80, monte=(0.10, 0.95), releve=0.95, peigne=0.55, pas=(2.7, 1.5), mort=20, trous=4, poids=1),
    "sapin_jeune": F(hauteur=11.5, couronne=0.9, rayon=4.1, tronc=0.26, chute=0.24, graine=83, couleurs=JEUNE, ech=0.55, expo=0.95, monte=(0.12, 0.90), peigne=0.5, pas=(1.9, 0.7), mort=0, trous=0),
    "pin_sylvestre_droit": dict(genre="pin", hauteur=36.0, couronne=20.0, rayon=8.0, tronc=0.95, graine=91, couleurs=PIN, poids=2, penche=0.6, houppes=13),
    "pin_sylvestre_tordu": dict(genre="pin", hauteur=27.0, couronne=13.0, rayon=8.6, tronc=0.80, graine=97, couleurs=PIN, poids=1, penche=3.6, houppes=9),
    "cedre_grand": dict(genre="cedre", hauteur=34.0, couronne=8.0, rayon=13.0, tronc=1.35, graine=103, couleurs=CEDRE, poids=1, etages=7),
    "cedre_jeune": dict(genre="cedre", hauteur=21.0, couronne=4.5, rayon=8.0, tronc=0.66, graine=109, couleurs=CEDRE, poids=1, etages=6),
    "conifere_mort": dict(genre="mort", hauteur=29.0, couronne=6.0, rayon=6.0, tronc=0.92, graine=113, couleurs=MORT, poids=1),
}
BUDGET = {1: 2000, 2: 500}


def uv(case, u, v):
    b = 0.0012
    return (case % 4) * 0.25 + b + u * (0.25 - 2 * b), (case // 4) * 0.25 + b + v * (0.25 - 2 * b)


class Os(str):
    """plantes_gen.ecrire_glb empile les secteurs des noms qui commencent par « sapin » : même règle pour les conifères."""

    def startswith(self, prefixe, *a):
        return prefixe == "sapin" or str.startswith(self, prefixe, *a)


def quad(pl, role, q, cas, nms, tons, teinte, os_):
    """Carte à 4 coins donnés (bas gauche, bas droit, haut droit, haut gauche dans l'image retournée : v=1 au pied)."""
    p = pl.piece(role)
    UVs = ((0, 1), (1, 1), (1, 0), (0, 0))
    idx = [sommet(p, q[i], nms[i], [min(1.0, tons[i] * t) for t in teinte], uv(cas, *UVs[i]), os_[i]) for i in range(4)]
    face = unit(nms[0] + nms[1] + nms[2] + nms[3])
    p.tri(idx[0], idx[1], idx[2], face)
    p.tri(idx[0], idx[2], idx[3], face)


def plumet(pl, role, base, y, nf, L, H, cas, ton, teinte, haut_nm, s, pli=0.0, miroir=False):
    """Plume : pied à `base`, axe y, face nf ; pli > 0 : rang médian relevé et pointe qui retombe."""
    p = pl.piece(role)
    x = unit(croix(y, nf))
    nf = unit(croix(x, y))
    if nf[2] < 0:
        nf, x = -nf, -x
    rangs = ((0.0, 0.0), (0.52, pli), (1.0, -pli * 0.6)) if pli else ((0.0, 0.0), (1.0, 0.0))
    R = []
    for sy, h in rangs:
        r = []
        for sx in (-1, 1):
            pos = base + x * sx * L / 2 * (1 if sy else 0.9) + y * sy * H + nf * h * H
            nm = unit(haut_nm * 0.55 + HAUT * 0.55 + x * sx * 0.45 + y * (sy - 0.4) * 0.5)
            f = ton * (0.80 + 0.20 * sy)
            r.append(sommet(p, pos, nm, [min(1.0, f * t) for t in teinte], uv(cas, 0.5 + (-sx if miroir else sx) / 2, 1 - sy), g.feuilles_os(s, 0.75 * sy)))
        R.append(r)
    for a, b in zip(R, R[1:]):
        p.tri(a[0], a[1], b[1], nf)
        p.tri(a[0], b[1], b[0], nf)


def rideau(pl, role, p0, p1, h0, h1, ecart, cas, ton, teinte, dehors, s, miroir=False, cran=0.0):
    """Peigne pendant : bord haut de p0 à p1 (sur la branche), bas décalé de `ecart`."""
    p = pl.piece(role)
    lat = unit(croix(HAUT, p1 - p0))
    if float(lat @ dehors) < 0:
        lat = -lat
    pts = [p0 + HAUT * cran, p1 + HAUT * cran, p1 - HAUT * h1 + ecart, p0 - HAUT * h0 + ecart]
    idx = []
    for i, (u, v) in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
        nm = unit(lat * 0.55 + dehors * 0.55 + HAUT * (0.55 - 0.45 * v))
        f = ton * (1.0 - 0.16 * v) if v == 0 else ton * 0.94
        idx.append(sommet(p, pts[i], nm, [min(1.0, f * t) for t in teinte], uv(cas, 1 - u if miroir else u, v), g.feuilles_os(s, 0.25 + 0.65 * v)))
    p.tri(idx[0], idx[1], idx[2], lat)
    p.tri(idx[0], idx[2], idx[3], lat)


def fut(pl, pts, ray, cotes, col, poids, evase, cannel, reps=2):
    """Fût : la colonne d'écorce fait `reps` fois le tour (écailles fines), jumeaux de sommets à chaque raccord."""
    p = pl.piece("Tronc")
    n = len(pts)
    par = max(2, cotes // reps)
    u0, lon, A = None, 0.0, []
    u = unit(croix(unit(pts[1] - pts[0]), [0.31, 0.95, 0.05]))
    for i in range(n):
        T = unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
        if i:
            lon += float(np.linalg.norm(pts[i] - pts[i - 1]))
        u = unit(u - T * float(u @ T))
        v, an = croix(T, u), []
        for q in range(reps):
            for k in range(par + 1):
                kk = q * par + k
                a = 2 * math.pi * kk / (par * reps)
                d = u * math.cos(a) + v * math.sin(a)
                rr = ray[i] * (1 + cannel * math.sin((kk % (par * reps)) * 2.4 + 1)) + evase(pts[i], d)
                q_ = pts[i] + d * rr
                q_[2] = max(q_[2], pts[0][2])  # pied à plat : rien de retourné sous le sol
                an.append(sommet(p, q_, d, [1.0] * 3, ((col + 0.012 + 0.976 * k / par) * 0.25, -lon / 8.0), poids(i)))
        A.append(an)
    for i in range(n - 1):
        for q in range(reps):
            for k in range(par):
                b = q * (par + 1) + k
                p.tri(A[i][b], A[i][b + 1], A[i + 1][b + 1])
                p.tri(A[i][b], A[i + 1][b + 1], A[i + 1][b])
    bas = sommet(p, pts[0], -HAUT, [0.6] * 3, ((col + 0.5) * 0.25, 0.0), poids(0))  # fût fermé aussi par-dessous
    for k in range(len(A[0]) - 1):
        if (k + 1) % (par + 1):
            p.tri(bas, A[0][k], A[0][k + 1], -HAUT)
    c = sommet(p, pts[-1] + HAUT * ray[-1], HAUT, [0.8] * 3, ((col + 0.5) * 0.25, 0.0), poids(n - 1))
    for k in range(len(A[-1]) - 1):
        if (k + 1) % (par + 1):
            p.tri(c, A[-1][k], A[-1][k + 1])


def role_de(niv, c):
    if niv == 2:
        return ("Feuilles_ombre", 0.96) if c < 0.55 else ("Feuilles_lumiere", 0.80)
    if c < 0.40:
        return "Feuilles_ombre", 0.88 + 0.12 * max(0, c) / 0.40
    if c < 0.76:
        return "Feuilles_milieu", 0.88 + 0.12 * (c - 0.40) / 0.36
    return "Feuilles_lumiere", 0.84 + 0.16 * min(1, (c - 0.76) / 0.24)


def tube(pl, pts, ray, cotes, *a, **k):
    """g.tube, extrémité libre fermée en pointe : un tube ouvert montre son envers dans Roblox."""
    ray = list(ray)
    if not k.get("bout"):
        ray[-1] = 0.0
    p = pl.piece(pl.bois)
    d0 = len(p.P)
    g.tube(pl, pts, ray, cotes, *a, **k)
    T = unit(pts[1] - pts[0])
    for i in range(1, cotes - 1):  # pied fermé : sur un fût mince, la base d'une branche dépasse
        p.tri(d0, d0 + i, d0 + i + 1, -T)


def chaine(e, pl, ph, niv, teinte_haut=None, coupe=0.975, racines=True):
    """Fût sinueux évasé et racines ; rend (centre(z), rayon(z), poids(z))."""
    H, r0 = e["hauteur"], e["tronc"]
    col = COLONNES["ecailles" if e["genre"] == "pin" else "fissuree"]
    pen = e.get("penche", 0.3)
    axe = courbe([[0, 0, -0.6], [0, 0, 0.5], [pen * math.sin(ph[0]), pen * math.cos(ph[0]), H * 0.30],
                  [pen * 1.2 * math.sin(ph[1]), pen * 1.2 * math.cos(ph[1]), H * 0.66 * coupe / 0.975], [pen * 0.5 * math.sin(ph[2]), pen * 0.5 * math.cos(ph[2]), H * coupe]], (22, 9, 4)[niv])
    if niv == 0:  # anneaux serrés au pied, pour l'évasement
        axe = courbe([axe[0], axe[1], axe[2]], 7)[:-1] + axe[2:]
    zs = [q[2] for q in axe]
    centre = lambda z: np.array([np.interp(z, zs, [q[0] for q in axe]), np.interp(z, zs, [q[1] for q in axe]), z])
    fin = 0.95 if coupe > 0.9 else 0.55
    rayon = lambda z: r0 * max(0.05, 1 - fin * max(0, z) / H) ** 0.92

    def poids(z):
        f = max(0.0, (z / H - 0.06) / 0.94) * S
        i = min(S - 1, int(f))
        return melange("Base" if i == 0 else f"B{i}", f"B{i + 1}", lisse(0, 1, f - i))

    def evase(pt, d):
        a = math.atan2(d[1], d[0])
        return r0 * math.exp(-max(0, pt[2]) / (r0 * 0.95)) * (0.28 + 0.62 * max(0, math.sin(5 * a + ph[3])) ** 2 + 0.10 * math.sin(3 * a + ph[4]))

    p = pl.piece("Tronc")
    d0 = len(p.P)
    fut(pl, axe, [rayon(q[2]) * (1 + (0.035 * math.sin(q[2] * 1.7 + ph[5]) if niv == 0 else 0)) for q in axe], (16, 8, 4)[niv], col, lambda i: poids(axe[i][2]), evase, 0.05 if niv == 0 else 0, (2, 2, 1)[niv])
    if teinte_haut:  # pin : pied brun-gris, haut saumon
        for i in range(d0, len(p.P)):
            k = lisse(H * 0.22, H * 0.55, p.P[i][2])
            p.RGB[i] = [a + (b - a) * k for a, b in zip((0.56, 0.70, 0.80), teinte_haut)]
    if niv < 2 and racines:
        rng = np.random.default_rng(e["graine"] + 7)
        for i in range(5):
            a = (math.pi / 2 - ph[3] + 2 * math.pi * i) / 5 + rng.uniform(-0.12, 0.12)
            d = np.array([math.cos(a), math.sin(a), 0])
            tr = np.array([-d[1], d[0], 0]) * rng.uniform(-0.7, 0.7)
            L = r0 * rng.uniform(1.4, 2.6)
            r = courbe([d * r0 * 0.8 + HAUT * r0 * 0.85, d * r0 * 1.55 + tr * 0.3 + HAUT * r0 * 0.30, d * (r0 * 1.5 + L * 0.6) + tr * L * 0.35 + HAUT * r0 * 0.08, d * (r0 * 1.5 + L) + tr * L * 0.5 - HAUT * 0.5], 5 - 2 * niv)
            avant = len(p.P)
            tube(pl, r, list(np.linspace(r0 * 0.46, 0.05, len(r))), 7 - 4 * niv, col, lambda i: {"Base": 1.0}, rng, gris=0.92)
            if teinte_haut:
                for j in range(avant, len(p.P)):
                    p.RGB[j] = [0.56, 0.70, 0.80]
    return centre, rayon, poids


def bois_mort(pl, e, niv, centre, rayon, poids, n, z_lo, z_hi, longueur, epais=1.0):
    """Branches sèches, fourchues ; chicots cassés."""
    col = COLONNES["fissuree"]
    rm = np.random.default_rng(e["graine"] + 100)
    for i in range(n):
        a = rm.uniform(0, 6.28)
        z = rm.uniform(z_lo, z_hi)
        chicot = i % 3 == 0
        L = rm.uniform(0.2, 0.4) * longueur if chicot else rm.uniform(0.55, 1.2) * longueur
        d = np.array([math.cos(a), math.sin(a), 0])
        lat = croix(HAUT, d)
        t = lat * rm.uniform(-0.3, 0.3) * L
        c = centre(z)
        q = [c + d * rayon(z) * 0.8, c + d * (rayon(z) + L * 0.45) + t * 0.5 - HAUT * L * rm.uniform(0.02, 0.22), c + d * (rayon(z) + L) + t - HAUT * L * rm.uniform(0.0, 0.36)]
        q.insert(2, (q[1] + q[2]) / 2 + lat * rm.uniform(-0.3, 0.3) + HAUT * rm.uniform(-0.2, 0.25))
        if niv == 0:
            tube(pl, q, [0.17 * epais, 0.11 * epais, 0.08 * epais, 0.05 if chicot else 0.022], 4, col, lambda k, z=z: poids(z), rm, gris=0.80, bout=chicot)
            if not chicot:
                for j in range(5):
                    m = q[1] + (q[3] - q[1]) * ((j - 1) * 0.26) if j else (q[0] + q[1]) / 2
                    d2 = unit(d * 0.5 + lat * (1 if j % 2 else -1) - HAUT * rm.uniform(-0.2, 0.6))
                    tube(pl, [m, m + d2 * rm.uniform(0.3, 0.7) * epais, m + (d2 * rm.uniform(0.8, 1.4) - HAUT * rm.uniform(0, 0.4)) * epais], [0.05 * epais, 0.028 * epais, 0.012], 3, col, lambda k, z=z: poids(z), rm, gris=0.76)
        elif niv == 1 and not chicot:
            tube(pl, [q[0], q[1], q[3]] if epais > 1 else [q[0], q[3]], [0.14 * epais, 0.09 * epais, 0.02] if epais > 1 else [0.13, 0.02], 3, col, lambda k, z=z: poids(z), rm, gris=0.80)
        elif niv == 2 and epais > 1 and not chicot:
            tube(pl, [q[0], q[3]], [0.24 * epais, 0.05], 3, col, lambda k, z=z: poids(z), rm, gris=0.80)


def secteur(H, z):
    return min(S, int(max(0, (z / H - 0.06) / 0.94) * S) + 1)


def pointe(pl, e, niv, centre, ph, ech):
    """Flèche : pousse terminale en cartes croisées et couronne de jeunes rameaux relevés."""
    H = e["hauteur"]
    nf_ = (4, 3, 2)[niv]
    for i in range(nf_):
        a = i * math.pi / nf_ + ph[0]
        d = np.array([math.cos(a), math.sin(a), 0])
        role, gr = role_de(niv, 0.9)
        t = (3.4, 3.8, 4.4)[niv] * ech
        x = unit(croix(HAUT, d))
        b = centre(H * 0.975) + HAUT * (0.9 * ech - t)
        q = [b - x * t * 0.20, b + x * t * 0.20, b + x * t * 0.20 + HAUT * t, b - x * t * 0.20 + HAUT * t]
        quad(pl, role, q, C_POUSSE[0], [unit(d + HAUT * 0.5)] * 4, [gr * 0.85, gr * 0.85, gr, gr], g.nuance(np.random.default_rng(i), 0.7), [g.feuilles_os(S, w) for w in (0, 0, 0.8, 0.8)])
    nj = (22, 8, 4)[niv]
    rj = np.random.default_rng(e["graine"] + 5)
    for i in range(nj):
        k = (i + 0.5) / nj
        z = H - (5.6 - 4.4 * k) * ech
        a = i * g.GOLD + ph[1]
        d = np.array([math.cos(a), math.sin(a), 0])
        t = (2.5 - 1.75 * k) * (1, 1.25, 1.5)[niv] * ech
        role, gr = role_de(niv, 0.55 + 0.4 * k + rj.uniform(-0.15, 0.15))
        cas = C_POUSSE[0]
        if e["neige"] and i % 2:
            role, gr, cas = "Feuilles_neige", 0.97, C_NEIGE
        plumet(pl, role, centre(z), unit(d + HAUT * (0.25 + 0.7 * k)), unit(HAUT - d * 0.4 + rj.normal(0, 0.25, 3)), t * 0.7, t, cas, gr, g.nuance(rj, 0.5), unit(d + HAUT), S, 0.08 if niv == 0 else 0.0, i % 2 == 0)


# ================================================================================================ épicéas, sapins, mélèze
def branches_de(e, rng):
    """Le même plan de branches pour les trois distances : (z, azimut, longueur, graine)."""
    H, R, z0, ech = e["hauteur"], e["rayon"], e["couronne"], e["ech"]
    out, z, dec = [], z0, rng.random() * 6.28
    trous = [(rng.uniform(0, 6.28), rng.uniform(0.12, 0.6)) for _ in range(e["trous"])]

    def longueur(f, a):
        L = R * ((1 - f) ** e["expo"] * 0.93 + 0.07) * (0.70 + 0.30 * lisse(-0.02, 0.16, f))
        for ta, tf in trous:
            d = abs((a - ta + math.pi) % (2 * math.pi) - math.pi)
            L *= 1 - 0.35 * math.exp(-((d / 0.55) ** 2 + ((f - tf) / 0.07) ** 2))
        return L

    for i in range(5):  # quelques branches vivantes descendent sous la couronne
        out.append((max(1.0, z0 - rng.uniform(0.4, 2.4) * ech), dec + 1.25 * i + rng.uniform(-0.4, 0.4), R * rng.uniform(0.40, 0.72), int(rng.integers(1e9))))
    while z < H - 2.2 * ech:
        f = (z - z0) / (H - z0)
        nb = int(rng.integers(5, 8)) if f < 0.8 else int(rng.integers(4, 6))
        dec += rng.uniform(0.6, 1.5)
        for i in range(nb):
            a = dec + 2 * math.pi * (i + rng.uniform(-0.25, 0.25)) / nb
            out.append((z + rng.uniform(-0.4, 0.4) * ech, a, longueur(f, a) * rng.uniform(0.76, 1.14), int(rng.integers(1e9))))
        pas = (e["pas"][0] - e["pas"][1] * f) * rng.uniform(0.85, 1.18) * ech
        for _ in range(3 if f < 0.75 else 2):  # branches isolées entre les étages : ferment les vides
            a, zz = rng.uniform(0, 6.28), z + pas * rng.uniform(0.2, 0.8)
            out.append((zz, a, longueur(min(1, (zz - z0) / (H - z0)), a) * rng.uniform(0.40, 0.70), int(rng.integers(1e9))))
        z += pas
    return out


def epicea(pl, e, niv, part):
    H, R, z0, ech, hiver = e["hauteur"], e["rayon"], e["couronne"], e["ech"], e["neige"]
    rng = np.random.default_rng(e["graine"])
    col, ph = COLONNES["fissuree"], rng.uniform(0, 6.28, 6)
    centre, rayon, poids = chaine(e, pl, ph, niv)
    if e["mort"]:
        bois_mort(pl, e, niv, centre, rayon, poids, e["mort"], min(2.0, z0 * 0.4), z0 + 3.0 * ech, 3.4 * min(1, H / 36))
    plan = branches_de(e, np.random.default_rng(e["graine"] + 1))
    ordre = sorted(range(len(plan)), key=lambda i: -plan[i][2])
    garde = set(ordre[: int(len(plan) * part)])
    for n, (z, a, L, graine) in enumerate(plan):
        r = np.random.default_rng(graine)
        if n not in garde and not (z > H * 0.72 and r.random() < part * 0.6):  # les petites branches hautes restent pour la pointe
            continue
        f = min(1.0, max(0.0, (z - z0) / (H - z0)))
        d = np.array([math.cos(a), math.sin(a), 0])
        lat = croix(HAUT, d)
        c = centre(z)
        monte = e["monte"][0] + (e["monte"][1] - e["monte"][0]) * f ** 1.6 + r.uniform(-0.08, 0.08)
        chute = e["chute"] * (1.25 - 1.0 * f) * r.uniform(0.75, 1.25)
        releve = chute * e["releve"]
        tors = lat * r.uniform(-0.12, 0.12)

        def arc(k, c=c, d=d, L=L, monte=monte, chute=chute, releve=releve, tors=tors):
            q = c + d * L * k + tors * L * math.sin(k * 3.14) + HAUT * L * (monte * k - chute * k * k + releve * k ** 4)
            return np.array([q[0], q[1], max(0.6, q[2])])

        s = secteur(H, z)
        os_b = {f"B{s}": 1.0}
        if niv == 0:
            pts = [arc(k) for k in (0, 0.28, 0.55, 0.80, 0.97)] if L > 3 else [arc(k) for k in (0, 0.5, 0.95)]
            tube(pl, pts, list(np.linspace(0.05 + 0.022 * L, 0.018, len(pts))), 4 if L > 4 else 3, col, lambda i, o=os_b: o, r, gris=0.70)
        elif niv == 1 and L > 6.0:
            tube(pl, [arc(0), arc(0.45), arc(0.85)], [0.07 + 0.015 * L, 0.06, 0.02], 3, col, lambda i, o=os_b: o, r, gris=0.70)
        ombre = 0.36 * f + r.uniform(-0.12, 0.12)
        froid = lambda j: g.nuance(r, j)
        dehors = unit(d + HAUT * 0.35)
        pg = e["peigne"]
        if niv == 0:
            m = max(1, int(round(L / (1.30 * ech))))
            for q in range(m):
                k = (q + 0.35) / m * 0.86
                av = unit(arc(k + 0.08) - arc(max(0, k - 0.02)))
                t = min(3.3 * ech, (0.95 + 0.55 * L * (1 - k)) * ech) * r.uniform(0.88, 1.18)
                for cote in (-1, 1):
                    y = unit(av * 0.70 + lat * cote * r.uniform(0.55, 0.95) - HAUT * r.uniform(0.0, 0.28))
                    nf = unit(HAUT + lat * cote * r.uniform(0.0, 0.55) + d * 0.2 + r.normal(0, 0.14, 3))
                    role, gr = role_de(niv, 0.22 + 0.55 * k + ombre)
                    plumet(pl, role, arc(k) + HAUT * r.uniform(-0.08, 0.14), y, nf, t * 0.82, t, C_PLUME[int(r.integers(2))], gr, froid(0), dehors, s, r.uniform(0.05, 0.14), r.random() < 0.5)
                role, gr = role_de(niv, 0.40 + 0.55 * k + ombre)  # plume de dessus, dans l'axe
                plumet(pl, role, arc(k) + HAUT * 0.16, unit(av + HAUT * 0.06), unit(HAUT + lat * r.uniform(-0.6, 0.6)), t * 0.66, t * 0.95, C_PLUME[int(r.integers(2))], gr, froid(0.1), dehors, s, 0.08, r.random() < 0.5)
                if hiver and r.random() < 0.85:
                    w = min(3.2 * ech, t * 1.05)
                    plumet(pl, "Feuilles_neige", arc(k) + HAUT * 0.38 * ech - av * 0.2, unit(av + lat * r.uniform(-0.35, 0.35) - HAUT * 0.04), unit(HAUT + lat * r.uniform(-0.25, 0.25) + d * 0.3), w * 0.82, w * 1.02, C_NEIGE, r.uniform(0.92, 1.0), (1, 1, 1), HAUT, s, 0.12, r.random() < 0.5)
            mr = max(1, int(round(L / (1.9 * ech))))  # rideaux pendants, deux rangs décalés
            for q in range(mr):
                k0, k1 = 0.08 + 0.86 * q / mr, 0.08 + 0.86 * (q + 1) / mr
                h = (0.65 + 1.55 * math.sin(math.pi * min(1, 0.18 + 0.72 * (k0 + k1) / 2)) * min(1, L / 5.0)) * (1.15 - 0.45 * f) * pg * ech
                for cote in (-1, 1):
                    dec = lat * cote * r.uniform(0.18, 0.55) * ech
                    role, gr = role_de(niv, 0.06 + 0.45 * (k0 + k1) / 2 + ombre + (0.12 if cote > 0 else 0))
                    rideau(pl, role, arc(k0) + dec * 0.6, arc(min(1, k1 + 0.06)) + dec, h * r.uniform(0.7, 1.25), h * r.uniform(0.6, 1.15), lat * cote * h * r.uniform(0.05, 0.40) + d * r.uniform(-0.2, 0.2), C_RIDEAU[int(r.integers(2))], gr, froid(0), lat * cote + d * 0.4, s, r.random() < 0.5, 0.06)
            # coeur : rideau sombre dans l'axe et deux plumes contre le fût, pour que rien ne passe au travers
            role, gr = role_de(niv, 0.12 + ombre)
            h = (1.2 + 1.2 * min(1, L / 6.0)) * ech * (0.6 + 0.4 * pg)
            rideau(pl, role, c + d * rayon(z) * 0.5 + HAUT * 0.5 * ech, arc(0.55) + HAUT * 0.1, h * 1.2, h, lat * r.uniform(-0.25, 0.25) * h, C_RIDEAU_M[0], gr, froid(0), lat, s, r.random() < 0.5, 0.05)
            for cote in (-1, 1):
                role, gr = role_de(niv, 0.10 + ombre)
                plumet(pl, role, c + HAUT * r.uniform(0.0, 0.8) * ech, unit(d + lat * cote * r.uniform(0.4, 1.0) - HAUT * r.uniform(0.0, 0.4)), unit(HAUT + lat * r.uniform(-0.7, 0.7)), 1.9 * ech, min(3.0 * ech, (1.0 + L * 0.35) * ech), C_PLUME_M[0], gr, froid(0), dehors, s, 0.07)
            if hiver:  # bourrelet qui retombe au bout : la neige se voit aussi d'en bas
                for k, w in ((0.98, 1.0), (0.62, 0.8)):
                    w *= min(2.8, 1.1 + 0.3 * L) * ech
                    y = unit(d + lat * r.uniform(-0.4, 0.4) - HAUT * r.uniform(0.55, 0.85))
                    plumet(pl, "Feuilles_neige", arc(k) - y * w * 0.6 + HAUT * 0.25 * ech, y, unit(d + HAUT * 1.2), w * 0.9, w, C_NEIGE, r.uniform(0.94, 1.0), (1, 1, 1), HAUT, s, 0.10, r.random() < 0.5)
            av = unit(arc(1.0) - arc(0.84))  # pointe claire, relevée
            t = min(2.0, 0.8 + 0.18 * L) * r.uniform(0.9, 1.15) * ech
            for roul in (-0.45, 0.45):
                role, gr = role_de(niv, 0.82 + 0.2 * f + r.uniform(-0.08, 0.1))
                plumet(pl, role, arc(0.84) - av * 0.2, unit(av + lat * roul * 0.35), unit(HAUT + lat * roul), t * 0.66, t, C_POUSSE[0], gr, froid(0.8), dehors, s, 0.06, roul > 0)
        elif niv == 1:
            tot = L * 1.08 + 0.5 * ech
            for cote in (-1, 1):
                role, gr = role_de(niv, 0.58 + ombre + 0.14 * cote)
                cas, w = C_PLUME_M[0], min(5.2, tot * 0.56)
                if hiver and cote > 0:
                    role, gr, cas, w = "Feuilles_neige", 0.97, C_NEIGE, w * 0.9
                plumet(pl, role, arc(0.04) + HAUT * (0.45 * ech if hiver and cote > 0 else 0), unit(arc(0.92) - arc(0.04) + lat * cote * L * (0.06 if hiver else 0.20)), unit(HAUT + lat * cote * (0.25 if hiver else 0.75) + d * 0.2), w, tot * 0.98, cas, gr, froid(0.1), dehors, s, 0.09 if cote > 0 else 0.0, cote > 0)
            if hiver and L > 3 * ech:
                w = min(3.6, 1.2 + 0.3 * L) * ech
                y = unit(d - HAUT * 0.7)
                plumet(pl, "Feuilles_neige", arc(0.97) - y * w * 0.6 + HAUT * 0.3 * ech, y, unit(d + HAUT * 1.2), w * 0.9, w, C_NEIGE, 0.97, (1, 1, 1), HAUT, s, 0.0, r.random() < 0.5)
            h = (0.9 + 1.7 * min(1, L / 5.0)) * (1.15 - 0.45 * f) * (0.55 + 0.45 * pg) * ech
            for k0, k1 in ((0.05, 0.62), (0.55, 1.0)) if L > 4.5 * ech else ((0.06, 1.0),):
                role, gr = role_de(niv, 0.18 + 0.35 * k0 + ombre)
                rideau(pl, role, arc(k0), arc(k1), h * r.uniform(0.85, 1.2), h * r.uniform(0.6, 1.0), lat * r.uniform(-0.45, 0.45) * h, C_RIDEAU_M[0], gr, froid(0), lat + d * 0.3, s, r.random() < 0.5, 0.15)
        else:
            tot = L * 1.15 + 0.8 * ech
            y = unit(arc(0.95) - arc(0.0))
            role, gr = role_de(niv, 0.60 + ombre * 1.6)
            cas = C_BRANCHE[int(r.integers(2))]
            if hiver:
                role, gr, cas = "Feuilles_neige", 0.96, C_NEIGE
            plumet(pl, role, arc(0.0) + HAUT * (0.3 * ech if hiver else 0), y, unit(HAUT + lat * r.uniform(-0.9, 0.9) * (0.4 if hiver else 1)), tot * 0.82, tot, cas, gr, froid(0.1), dehors, s)
            h = (1.6 + 2.0 * min(1, L / 5.0)) * (1.15 - 0.45 * f) * (0.6 + 0.4 * pg) * ech
            role, gr = role_de(niv, 0.32 + ombre)
            rideau(pl, role, arc(0.05), arc(1.0), h, h * 0.8, lat * r.uniform(-0.5, 0.5) * h, C_RIDEAU_M[0], gr, froid(0), lat + d * 0.3, s, False, 0.4)

    # loin et moyen : un coeur de branches croisées le long du fût
    if niv:
        nc = 4 if niv == 2 else 5
        for i in range(nc):
            za = z0 - 0.5 + (H - 4.0 * ech - z0) * i / nc
            zb = z0 - 0.5 + (H - 4.0 * ech - z0) * (i + 1.35) / nc
            larg = R * (0.85 - 0.55 * i / nc)
            for j in range(2 if niv == 2 else 1):
                a = ph[2] + i * 1.1 + j * math.pi / 2
                x = np.array([math.cos(a), math.sin(a), 0])
                q = [centre(za) - x * larg / 2, centre(za) + x * larg / 2, centre(zb) + x * larg * 0.36, centre(zb) - x * larg * 0.36]
                role, gr = role_de(niv, 0.15)
                quad(pl, role, q, C_BRANCHE[(i + j) % 2], [unit(croix(x, HAUT) + HAUT * 0.6)] * 4, [gr * 0.9] * 4, (0.95, 0.98, 0.92), [{f"B{secteur(H, za)}": 1.0}] * 4)
    pointe(pl, e, niv, centre, ph, ech)


# ================================================================================================ pins, cèdres, arbre mort
def nuage(pl, e, niv, c, rx, rz, s, r, n, t, cas, clair=0.0):
    """Houppe : cartes réparties sur et dans un ellipsoïde aplati ; normales rondes, dessus clair, dessous sombre."""
    for i in range(n):
        u = 1 - 2 * (i + 0.5) / n
        a = i * g.GOLD + r.uniform(-0.3, 0.3)
        q = math.sqrt(max(0.0, 1 - u * u))
        v = np.array([q * math.cos(a), q * math.sin(a), u])
        prof = r.uniform(0.55, 0.95) if i % 4 else r.uniform(0.1, 0.45)
        pos = c + v * np.array([rx, rx, rz]) * prof
        nf = unit(v * [1, 1, 1.3] + HAUT * 0.25 + r.normal(0, 0.25, 3))
        y = unit(croix(nf, unit(r.normal(0, 1, 3))))
        role, gr = role_de(niv, 0.45 + 0.45 * u + clair + r.uniform(-0.12, 0.12))
        tt = t * r.uniform(0.82, 1.18)
        plumet(pl, role, pos - y * tt / 2, y, nf, tt, tt, cas, gr, g.nuance(r, 0.2), unit(v + HAUT * 0.4), s, 0.0, r.random() < 0.5)


def pin(pl, e, niv, part):
    H, R, z0 = e["hauteur"], e["rayon"], e["couronne"]
    rng = np.random.default_rng(e["graine"])
    ph = rng.uniform(0, 6.28, 6)
    centre, rayon, poids = chaine(e, pl, ph, niv, teinte_haut=(1.0, 0.93, 0.82), coupe=0.90)
    col = COLONNES["ecailles"]
    bois_mort(pl, e, niv, centre, rayon, poids, 9, H * 0.22, z0 + 2, 2.2)
    n = e["houppes"]
    dec = rng.random() * 6.28
    H_ = []
    for i in range(n):
        f = i / (n - 1)
        z = z0 + (H * 0.86 - z0) * f + rng.uniform(-0.8, 0.8)
        a = dec + i * g.GOLD + rng.uniform(-0.3, 0.3)
        L = R * (1.0 - 0.55 * f ** 1.5) * rng.uniform(0.6, 1.05)
        H_.append((z, a, L, R * 0.42 * (1.0 - 0.3 * f) * rng.uniform(0.85, 1.2)))
    H_.append((H * 0.89, ph[4], 0.6, R * 0.40))
    H_.append((H * 0.84, ph[4] + 2.6, R * 0.30, R * 0.36))
    for i, (z, a, L, rx) in enumerate(H_):
        r = np.random.default_rng(e["graine"] * 100 + i)
        d = np.array([math.cos(a), math.sin(a), 0])
        lat = croix(HAUT, d)
        c = centre(min(z, H * 0.9))
        bout = c + d * L + HAUT * L * 0.22 + lat * r.uniform(-0.2, 0.2) * L
        coude = c + d * L * 0.55 - HAUT * L * r.uniform(0.0, 0.18) + lat * r.uniform(-0.2, 0.2) * L
        s = secteur(H, z)
        if L > 1:
            ep = 0.10 + 0.045 * L
            tube(pl, courbe([c, coude, bout], (7, 4, 2)[niv]), list(np.linspace(ep, ep * 0.35, len(courbe([c, coude, bout], (7, 4, 2)[niv])))), (6, 3, 3)[niv], col, lambda k, s=s: {f"B{s}": 1.0}, r, gris=0.95)
        milieu = bout + HAUT * rx * 0.25
        nb = (int(rx * 24), max(5, int(rx * 3.4 * part)), max(3, int(rx * 1.3 * part)))[niv]
        t = (0.8 + rx * 0.27, rx * 1.15, rx * 1.65)[niv]
        nuage(pl, e, niv, milieu, rx * (1.0, 0.95, 0.85)[niv], rx * 0.52, s, r, nb, t, C_TOUFFE)
        if niv == 0 and L > 2.5:  # petite touffe à mi-branche
            nuage(pl, e, niv, coude + HAUT * rx * 0.3, rx * 0.5, rx * 0.3, s, r, 9, 1.0 + rx * 0.2, C_TOUFFE, -0.1)


def cedre(pl, e, niv, part):
    """Grandes charpentières presque horizontales portant des plateaux d'aiguilles ; cime large."""
    H, R, z0, n = e["hauteur"], e["rayon"], e["couronne"], e["etages"]
    rng = np.random.default_rng(e["graine"])
    ph = rng.uniform(0, 6.28, 6)
    centre, rayon, poids = chaine(e, pl, ph, niv, coupe=0.93)
    col = COLONNES["fissuree"]
    bois_mort(pl, e, niv, centre, rayon, poids, 10, H * 0.12, z0 + 1, 2.0)
    B, dec = [], rng.random() * 6.28
    for j in range(n):
        f = j / (n - 1)
        z = z0 + (H * 0.88 - z0) * f
        nb = 4 if f < 0.7 else 3
        dec += 0.95
        for i in range(nb):
            a = dec + 2 * math.pi * (i + rng.uniform(-0.2, 0.2)) / nb
            B.append((z + rng.uniform(-1.1, 1.1), a, R * (1.0 - 0.60 * f ** 1.3) * rng.uniform(0.62, 1.05), f))
    B += [(H * 0.90, ph[0] + k * 2.1, R * 0.24, 1.0) for k in range(3)]
    for i, (z, a, L, f) in enumerate(B):
        r = np.random.default_rng(e["graine"] * 100 + i)
        d = np.array([math.cos(a), math.sin(a), 0])
        lat = croix(HAUT, d)
        c = centre(min(z, H * 0.92))
        arc = lambda k, c=c, d=d, L=L: c + d * L * k + HAUT * L * (0.16 * k - 0.12 * k * k + 0.05 * k ** 4)
        s = secteur(H, z)
        if niv < 2:
            pts = [arc(k) for k in ((0, 0.25, 0.5, 0.75, 0.95) if niv == 0 else (0, 0.5, 0.9))]
            tube(pl, pts, list(np.linspace(0.12 + 0.032 * L, 0.03, len(pts))), 6 - 3 * niv, col, lambda k, s=s: {f"B{s}": 1.0}, r, gris=0.82)
        demi = lambda k, L=L: L * 0.40 * math.sin(math.pi * min(1, 0.10 + 0.80 * k)) + 0.5
        if niv == 0:
            m = max(2, int(round(L / 1.25)))
            for q in range(m + 1):
                k = 0.18 + 0.80 * q / m
                nl = max(1, int(round(demi(k) / 1.0)))
                for x in range(-nl, nl + 1):
                    u = x / max(1, nl)
                    base = arc(k - 0.14) + lat * u * demi(k) * 0.80 + HAUT * (r.uniform(-0.25, 0.25) - 0.35 * u * u)
                    y = unit(d + lat * u * 0.85 + r.normal(0, 0.18, 3) * [1, 1, 0.3])
                    t = r.uniform(2.0, 2.8)
                    role, gr = role_de(niv, 0.50 + 0.3 * k + 0.2 * f + r.uniform(-0.2, 0.2))
                    plumet(pl, role, base, y, unit(HAUT + lat * u * 0.3 + r.normal(0, 0.16, 3)), t * 0.85, t, C_PLUME[int(r.integers(2))], gr, g.nuance(r, 0.1), unit(d + HAUT), s, 0.07, r.random() < 0.5)
                for x in (-1, 0, 1):  # frange et épaisseur sous le plateau
                    p0 = arc(k - 0.12) + lat * x * demi(k) * 0.65 - HAUT * 0.05
                    p1 = arc(min(1.0, k + 0.08)) + lat * x * demi(k) * 0.85 - HAUT * 0.05
                    role, gr = role_de(niv, 0.15 + 0.1 * f + r.uniform(-0.1, 0.1))
                    h = r.uniform(0.8, 1.5)
                    rideau(pl, role, p0, p1, h, h, lat * r.uniform(-0.4, 0.4), C_RIDEAU[int(r.integers(2))], gr, g.nuance(r), lat * (1 if x >= 0 else -1) + d * 0.3, s, r.random() < 0.5, 0.05)
        else:
            lames = (-0.55, 0.0, 0.55) if niv == 1 and L > 4 else (0.0,)
            for x in lames:
                role, gr = role_de(niv, 0.66 + 0.2 * f - 0.14 * abs(x) + r.uniform(-0.1, 0.1))
                larg = min(L * (0.85 if len(lames) == 1 else 0.52), 9.0) + 0.6
                plumet(pl, role, arc(0.05) + lat * x * L * 0.18 + HAUT * r.uniform(-0.2, 0.3), unit(d + lat * x * 0.55 + HAUT * 0.04), unit(HAUT + lat * (x * 0.4 + r.uniform(-0.3, 0.3))), larg, L * 1.08 + 0.5, C_PLUME_M[0] if niv == 1 else C_BRANCHE[i % 2], gr, g.nuance(r), unit(d + HAUT), s, 0.05 if niv == 1 else 0.0, x > 0)
            role, gr = role_de(niv, 0.22 + 0.1 * f)
            h = 1.2 + 0.14 * L
            rideau(pl, role, arc(0.10), arc(0.98), h, h, lat * r.uniform(-0.8, 0.8), C_RIDEAU_M[0], gr, g.nuance(r), lat + d * 0.3, s, False, 0.2)
    top = centre(H * 0.90)
    r = np.random.default_rng(3)
    for couche, (nb, lon) in enumerate((((11, 0.36), (8, 0.26), (5, 0.16)) if niv == 0 else ((5, 0.40), (3, 0.24)) if niv == 1 else ((3, 0.44),))):
        for i in range(nb):  # cime tabulaire : palmes à plat, en étoile, sur des étages de plus en plus courts
            a = couche * 0.9 + 2 * math.pi * (i + r.uniform(-0.25, 0.25)) / nb
            d = np.array([math.cos(a), math.sin(a), 0])
            L = R * lon * r.uniform(0.8, 1.15)
            role, gr = role_de(niv, 0.55 + 0.18 * couche + r.uniform(-0.12, 0.12))
            plumet(pl, role, top + HAUT * (couche * 0.85 - 0.3) - d * 0.3, unit(d + HAUT * (0.04 + 0.12 * couche)), unit(HAUT + croix(HAUT, d) * r.uniform(-0.3, 0.3)), L * 0.85 + 0.5, L + 0.5, C_PLUME_M[0], gr, g.nuance(r), unit(d + HAUT), S, 0.06 if niv == 0 else 0.0, i % 2 == 0)


def mort(pl, e, niv, part):
    """Chandelle grise à cime brisée : grosses branches mortes, esquilles, barbes de lichen."""
    H, z0 = e["hauteur"], e["couronne"]
    rng = np.random.default_rng(e["graine"])
    ph = rng.uniform(0, 6.28, 6)
    centre, rayon, poids = chaine(dict(e, penche=1.0), pl, ph, niv, coupe=0.82)
    col = COLONNES["fissuree"]
    haut = centre(H * 0.82)
    r = rayon(H * 0.82)
    for i in range((5, 4, 2)[niv]):  # esquilles de la cassure
        a = i * 1.35 + ph[0]
        d = np.array([math.cos(a), math.sin(a), 0]) * r * 0.55
        h = rng.uniform(1.2, 4.6) if i else 5.4
        tube(pl, [haut + d - HAUT * 0.4, haut + d * 0.9 + HAUT * h * 0.5, haut + d * 1.15 + HAUT * h], [r * 0.55, r * 0.30, 0.02], (6, 4, 3)[niv], col, lambda k: {f"B{S}": 1.0}, rng, gris=1.0)
    bois_mort(pl, e, niv, centre, rayon, poids, 26, z0 - 2, H * 0.60, 4.2, 1.6)
    bois_mort(pl, dict(e, graine=e["graine"] + 3), niv, centre, rayon, poids, 12, H * 0.55, H * 0.80, 3.4, 1.5)
    bois_mort(pl, dict(e, graine=e["graine"] + 9), niv, centre, rayon, poids, 6, 1.8, z0, 1.2)
    rl = np.random.default_rng(e["graine"] + 4)
    for i in range((46, 16, 6)[niv]):
        a, z = rl.uniform(0, 6.28), rl.uniform(z0, H * 0.78)
        d = np.array([math.cos(a), math.sin(a), 0])
        p0 = centre(z) + d * rayon(z) * 0.95
        p1 = p0 + d * rl.uniform(0.7, 2.4) - HAUT * rl.uniform(0.0, 0.5)
        h = rl.uniform(0.7, 1.9) * (1, 1.3, 1.6)[niv]
        rideau(pl, "Feuilles_lichen", p0, p1, h, h * 0.7, croix(HAUT, d) * rl.uniform(-0.3, 0.3), C_RIDEAU[i % 2], 0.95, (1, 1, 1), croix(HAUT, d), secteur(H, z), rl.random() < 0.5)


GENRES = {"epicea": epicea, "pin": pin, "cedre": cedre, "mort": mort}
SUFFIXES = ("", "_LOD1", "_LOD2")


def batir(nom, niv):
    """Un niveau ; au moyen et au loin, on retire les plus petites branches jusqu'à tenir le budget."""
    e = FORMES[nom]
    for part in (1.0, 0.94, 0.88, 0.82, 0.76, 0.70, 0.64, 0.58, 0.52, 0.46, 0.40):
        pl = g.Plante(Os(nom + SUFFIXES[niv]), niv, S)
        H = e["hauteur"]
        pl.haut = np.array([0, 0, H * 0.10])
        for s in range(1, S + 1):
            pl.pivots[s] = np.array([0, 0, H * (0.06 + 0.94 * (s - 1) / S)])
        GENRES[e["genre"]](pl, e, niv, part if niv or e["genre"] == "epicea" else 1.0)
        t = sum(pl.tris().values())
        if t <= BUDGET.get(niv, 10 ** 9):
            return pl
    raise SystemExit(f"{nom} niveau {niv} : {t} triangles, hors budget")


def collisions(e):
    """Fût en trois boîtes (studs, repère Blender : Z en haut), pied au sol en (0, 0, 0)."""
    H, r0 = e["hauteur"], e["tronc"]
    out = []
    for z0, z1 in ((0, H * 0.25), (H * 0.25, H * 0.50), (H * 0.50, H * 0.75)):
        r = r0 * (1 - 0.8 * z0 / H) ** 0.92
        out.append(dict(centre=[0, 0, round((z0 + z1) / 2, 2)], taille=[round(1.8 * r, 2), round(1.8 * r, 2), round(z1 - z0, 2)]))
    return out


def lot(dossier, noms):
    os.makedirs(dossier, exist_ok=True)
    chemin = os.path.join(dossier, "manifeste.json")
    man = json.load(open(chemin)) if os.path.exists(chemin) else {}
    M = {m["nom"]: m for m in man.get("modeles", [])}
    for nom in noms:
        e = FORMES[nom]
        A = [batir(nom, n) for n in range(3)]
        P = np.array([p for q in A[0].pieces.values() for p in q.P])
        roles = sorted({r for a in A for r, q in a.pieces.items() if q.I})
        M[nom] = dict(nom=nom, fichier=nom + ".glb", lods=[nom + "_LOD1.glb", nom + "_LOD2.glb"], poids=e["poids"],
                      taille=[round(float(v), 2) for v in P.max(0) - P.min(0)], hauteur=round(float(P[:, 2].max()), 2),
                      triangles={c: dict(total=sum(a.tris().values()), **a.tris()) for c, a in zip(("proche", "moyen", "loin"), A)},
                      couleurs_defaut={r: list(e["couleurs"][r]) for r in roles},
                      matieres={r: "Wood" if r == "Tronc" else "Grass" for r in roles},
                      textures={r: "ecorces_couleur.png" if r == "Tronc" else e.get("atlas", "rameaux_c.png") for r in roles},
                      double_face=True, collisions=collisions(e))
        for n, pl in enumerate(A):
            g.ecrire_glb(os.path.join(dossier, nom + SUFFIXES[n] + ".glb"), [pl], avec_os=n == 0)
        print(nom, [sum(a.tris().values()) for a in A], "max pièce", max(A[0].tris().values()), "haut", M[nom]["hauteur"], "large", M[nom]["taille"][:2], flush=True)
    man = dict(version=1, domaine="coniferes", unite="1 unité = 1 stud, Z haut, pied à z = 0 (GLB : Y haut)",
               couleurs="Couleur vue = couleurs_defaut x texture (gris + alpha, coupure à 0,5) x couleur de sommet (COLOR_0, sRGB direct).",
               textures_source="art/export/vegetation (rameaux_c.png, ecorces_couleur.png, ecorces_relief.png)",
               distances="proche (avec os) jusqu'à 60 studs ; _LOD1 jusqu'à 180 ; _LOD2 au-delà",
               modeles=[M[n] for n in FORMES if n in M])
    json.dump(man, open(chemin, "w"), indent=1, ensure_ascii=False)


if __name__ == "__main__":
    if sys.argv[1] == "atlas":
        atlas()
    else:
        lot(os.path.join(OUT, "..", "carte", "coniferes"), sys.argv[2:] or list(FORMES))
