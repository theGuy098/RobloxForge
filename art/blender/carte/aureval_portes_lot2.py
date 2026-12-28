"""Auréval, suite de l'enceinte : porte nord (des montagnes), porte ouest (des marchands), corps de garde, bureau d'inscription.

    sh tools/blender/file4.sh art/blender/carte/aureval_portes_lot2.py -- [--only a,b] [--sans-lod]
    sh tools/blender/file4.sh art/blender/carte/aureval_portes_lot2.py -- --vues porte_nord --cam "nom:x;y;z;tx;ty;tz;focale" [--dedans]
    sh tools/blender/file4.sh art/blender/carte/aureval_portes_lot2.py -- --planche lot2 [--cases 0,3]

Le manifeste est complété : les entrées déjà écrites ne sont pas touchées. Repères et matières : aureval_portes_outils.
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import aureval_portes_mur as MUR  # noqa: E402
import aureval_portes_outils as B  # noqa: E402
import aureval_portes_sud as S  # noqa: E402
from mathutils import Matrix  # noqa: E402

lerp, TAU, ZC = B.lerp, math.tau, B.ZC
V = dict(prof=0.0, humide=False)
SOL = .5                                              # dessus des planchers des bâtiments


def fer(m, c, t):
    m.bx("Metal", c[0] - t[0] / 2, c[1] - t[1] / 2, c[2], *t)


# ================================================================================================ commun aux portes
def passage(m, cx, w, zs, f, X, av=-12.0, ar=10.0, haut=47):
    """Un passage percé dans le châtelet : porche, rainure de herse, tableau, logement des vantaux, arche de ville."""
    with m.a(cx, 0):
        for y0, y1, ww, zz, ff in ((av, -10, w + 1.6, zs, f + 1.4), (-10, -8, w, zs, f), (-5.6, -3.4, w, zs, f), (-3.4, ar - 1.2, w + 1.8, zs + f + 1, 4), (ar - 1.2, ar, w + 1, zs, f + 1)):
            m.portail("Stone", ww, zz, ff, X, haut, y0, y1, 8)
        for s in (-1, 1):                              # joues de la rainure de la herse
            a, b = sorted((s * (w + 1.25), s * X))
            m.bx("Stone", a, -8, -20, b - a, 2.4, haut + 20)
        m.bx("Stone", -w - 1.25, -8, haut - .5, 2 * w + 2.5, 2.4, .5)
        m.claveaux("StoneB", w + 1.6, zs, f + 1.4, 2.0, av - .55, av + .3, 19, clef=1.5)
        m.claveaux("StoneB", w + 1, zs, f + 1, 1.4, ar - .3, ar + .5, 15)
        for s in (-1, 1):
            m.jambage("StoneB", s * (w + 1.6), 0, zs, s * 2.0, av - .35, av + .3, cle2="Stone")
        # chaussée : grandes dalles et filet d'or
        m.bx("Stone", -w - 1.8, -26, -4, 2 * w + 3.6, 42, 4.02)
        if not m.lod:
            y = -26
            while y < 15.9:
                h = min(m.u(4.4, 6.0), 16 - y)
                X_ = [-w - 1.5, -w * .5 + m.u(-.8, .8), m.u(-.8, .8), w * .5 + m.u(-.8, .8), w + 1.5]
                for a, b in zip(X_, X_[1:]):
                    m.bx(m.rng.choice(("Stone", "StoneC", "StoneD", "StoneD")), a + .06, y + .06, -.3, b - a - .12, h - .12, .52 + m.u(-.05, .05))
                y += h
            m.bx("Or", -.25, -26, .12, .5, 42, .22)


def col_passage(m, cx, w, X, av=-12.0, ar=10.0, haut=47):
    for y0, y1, ww in ((av, -10, w + 1.6), (-10, -3.4, w), (-3.4, ar - 1.2, w + 1.8), (ar - 1.2, ar, w + 1)):
        for s in (-1, 1):
            if X - ww > .1:
                m.col((cx + s * (ww + X) / 2, (y0 + y1) / 2, (haut - 20) / 2), (X - ww, y1 - y0, haut + 20))
    m.col((cx, -5, -1.75), (2 * w + 3.6, 42, 4))


def emblemes(m, z, y, e=1.0):
    """Rose fendue en petit : deux demi-anneaux de bronze et la ligne d'or (repère du mur)."""
    for s in (-1, 1):
        P = [(s * (1.3 + 3.4 * e * math.sin(math.pi * i / 8)), y - .25, z - 3.4 * e * math.cos(math.pi * i / 8)) for i in range(9)]
        m.balayer("Bronze", P[::s], [(-.45, -.3), (.45, -.3), (.45, .35), (-.45, .35)], haut=(0, 1, 0))
    m.ligne_or([(0, z - 5 * e), (.25, z - .6 * e), (-.25, z + .4 * e), (0, z + 5 * e)], .7, .6, y - .2)


def toit(m, w, y0, y1, ze, zf, deb=1.6, debp=1.4, pignon="StoneB", col=True, pas=2.6):
    """Toit à deux pans, faîte le long de Y local : comble plein (pignons de pierre), deux dalles, rangs d'ardoises."""
    s_ = (zf - ze) / w
    if pignon:
        m.prisme(pignon, [(-w, ze), (w, ze), (0, zf)], y0, y1)
    X, z0 = w + deb, ze - deb * s_
    a, b = y0 - debp, y1 + debp
    for s in (-1, 1):
        m.prisme("Roof", [(0, zf - .05), (s * X, z0), (s * X, z0 + .55), (0, zf + .55)][::s], a, b)
        L = math.hypot(X, zf - z0)
        n = 1 if m.lod == 2 else max(2, round(L / (pas * (2 if m.lod else 1))))
        for i in range(n):
            t0, t1 = i / n, min(1, (i + 1.12) / n)
            x0, x1 = lerp(s * X, 0, t0), lerp(s * X, 0, t1)
            h0, h1 = lerp(z0, zf, t0) + .5, lerp(z0, zf, t1) + .5
            y = a - (0 if i % 2 else 1.6)
            while y < b - .1:
                q = min(b, y + (m.u(4.0, 7.0) if not m.lod else b - a + 2))
                p = max(a, y)
                if q - p > .2:
                    e = m.u(.22, .36)
                    m.prisme(m.rng.choice(("Roof", "Roof", "RoofB")), [(x0, h0 - .1), (x1, h1 - .1), (x1, h1 + .07), (x0, h0 + e)][::s], p + .03, q - .03)
                y = q
        if col:
            m.col_rampe((s * X, (y0 + y1) / 2, z0 + .7), (0, (y0 + y1) / 2, zf + .7), b - a, .9)
    m.bx("Bronze", -.45, a - .15, zf + .3, .9, b - a + .3, .75)
    if not m.lod:
        for y in (a, b):
            m.tour("Or", [(.05, 0), (.55, .6), (.3, 1.1), (.05, 3.0)], 6, 0, y, zf + .9)


def vantail(m, s, W, zs, f):
    """Vantail de chêne clouté ; origine sur l'axe des gonds, au sol ; s = 1 : s'étend vers +X."""
    def haut_(d):
        x = (W - d) / W
        return zs + f * math.sqrt(max(0, 1 - x * x)) - .15
    n = 6 if not m.lod else 2
    for i in range(n):
        a, b = W * i / n + .05, W * (i + 1) / n - .05
        T = [(lerp(b, a, q / 3), haut_(lerp(b, a, q / 3))) for q in range(4)]
        P = [(s * a, .1), (s * b, .1), *[(s * x, z) for x, z in T]]
        m.prisme("Wood" if i % 2 else "WoodB", P if s > 0 else P[::-1], -.45 - (m.u(0, .08) if not m.lod else 0), .35)
    for z in [q for q in (1.6, 7.6, 13.6, 19.0) if q < zs]:
        m.bx("Fer", min(s * .1, s * (W - .3)), -.75, z, W - .4, 1.5, .9)
        if not m.lod:
            for q in range(6):
                m.clou("BronzeB", s * lerp(.8, W - .9, q / 5), -.74, z + .45, .32)
    for z in (4, zs - 4):
        m.cyl("Bronze", (0, -.1, z - 1.1), (0, -.1, z + 1.1), .4, n=8)
    m.bx("Or", min(s * (W - .4), s * (W - .04)), -.9, .6, .36, 1.6, haut_(W) - 1.2)
    if not m.lod:
        m.tour("Bronze", [(.8, 0), (.92, .12), (1.04, 0), (.92, -.12), (.8, 0)], 10, s * (W - 2.2), -.7, 6.0, m=Matrix.Rotation(math.radians(90), 4, "X"))
        m.poutre("Wood", (s * .6, .5, 2.6), (s * (W - .8), .5, zs - 2), .4, .9, haut=(0, 0, 1))
    m.col((s * W / 2, 0, (zs + f) / 2), (W, 1.0, zs + f))


def herse(m, demi, z1, pointes=True):
    n = max(5, round(demi / 1.15)) if not m.lod else 5
    for i in range(n):
        x = lerp(-demi + .35, demi - .35, i / (n - 1))
        m.bx("Metal", x - .3, -.28, 1.6 if pointes else 0, .6, .56, z1 - (1.6 if pointes else 0))
        if pointes:
            m.hexa("Bronze", [(x - .06, -.06, .15), (x + .06, -.06, .15), (x + .06, .06, .15), (x - .06, .06, .15)], [(x - .48, -.4, 1.9), (x + .48, -.4, 1.9), (x + .48, .4, 1.9), (x - .48, .4, 1.9)])
    k = max(3, round(z1 / 3.4)) if not m.lod else 3
    for j in range(k):
        z = lerp(2.6 if pointes else .4, z1 - .9, j / (k - 1))
        m.bx("Metal", -demi, -.4, z, 2 * demi, .8, .55)
    m.bx("Wood", -demi, -.43, z1 - .3, 2 * demi, .86, .9)
    m.col((0, 0, z1 / 2 + .3), (2 * demi, .8, z1))


def ailes(m, x_in, dehors_x):
    """Courtine jusqu'aux raccords (x = ±64), même profil que la muraille."""
    for s in (-1, 1):
        a, b = sorted((s * x_in, s * 64))
        d = tuple(sorted((s * dehors_x, s * 64)))
        MUR.courtine(m, a, b, max(1, round((64 - x_in) / 15)), None, d, (a, b), jeu=.03)


# ================================================================================================ porte nord
NW, NZS, NF = 10.0, 22.0, 12.0                       # demi-passage, naissance, flèche
TXN = 24.0                                           # axe des tours


def nord_bas(m):
    passage(m, 0, NW, NZS, NF, 18.0)
    col_passage(m, 0, NW, 18.0)
    m.dalle("StoneD", -18, 18, -12, 10, 47, 48)
    m.col((0, -1, 46), (36, 22, 4))
    ailes(m, 18, 33)
    for s in (-1, 1):
        with m.a(s * TXN, 0):
            tour_nord_bas(m, s)
    with m.a(0, -12):
        # trois cimes en relief au-dessus de l'arche, et la ligne d'or
        for x, h, w in ((-6.5, 40.6, 4.6), (6.5, 39.8, 4.6), (0, 43.6, 5.6)):
            m.prisme("StoneB", [(x - w, 36.4 if x else 37.4), (x + w, 36.4 if x else 37.4), (x + .5, h), (x - .3, h - .4)], -.9 if x else -1.3, .2)
        m.ligne_or([(-9.5, 36.9), (-6.3, 39.6), (-3.5, 38.2), (0, 42.6), (3.6, 38.4), (6.4, 38.9), (9.5, 36.9)], .45, .5, -1.25)
        m.moulure("StoneB", [(-16, 0, 45.2), (16, 0, 45.2)], 1.2)
        m.pierres(-16, 16, 37, 44.8, ((-10, 10, 36, 45),), .5)
    with m.a(0, 10, 0, 180):
        m.moulure("StoneB", [(-18, 0, 45.6), (18, 0, 45.6)], 1.0)
        m.pierres(-17, 17, 3.2, 44.8, ((-13, 13, 0, 39),), .3)
        for s in (-1, 1):
            m.banniere(s * 14.6, 43, 3.6, 17, -1.0, "ClothC", 0)
    for s in (-1, 1):                                        # fanaux de fer au pied
        with m.a(s * 14.8, -13.2):
            m.poutre("Fer", (0, 1.2, 14), (0, -1.0, 14), .35)
            m.poutre("Fer", (0, 1.2, 11.4), (0, -.7, 13.8), .25)
            with m.a(0, -1.0, 9.0):
                m.fanal(1.05)
            m.lumiere(0, -1.4, 11, 34, 1.6)


def tour_nord_bas(m, s):
    m.hexa("StoneF", [(-9.6, -27, -20), (9.6, -27, -20), (9.6, -5, -20), (-9.6, -5, -20)], [(-9.6, -27, 0), (9.6, -27, 0), (9.6, -5, 0), (-9.6, -5, 0)])
    m.hexa("StoneF", [(-9.6, -27, 0), (9.6, -27, 0), (9.6, -5, 0), (-9.6, -5, 0)], [(-8, -24, 16), (8, -24, 16), (8, -5, 16), (-8, -5, 16)])
    m.bx("StoneF", -8, -24, 16, 16, 19, 31.2)
    m.col((0, -16, -10), (19.2, 22, 20)), m.col((0, -14.9, 8), (17.6, 20.2, 16)), m.col((0, -14.5, 31.6), (16, 19, 31.2))
    for z in (16, 47):
        m.moulure("StoneB", [(-8, -24, z - .6), (8, -24, z - .6), (8, -5, z - .6), (-8, -5, z - .6)], .8, ferme=True)
    if m.lod < 2:
        for q in (-1, 1):                                    # contreforts d'angle à ressauts
            x = q * 7.4
            for z0, z1, d in ((-20, 14, 3.4), (14, 32, 2.0), (32, 44, 1.0)):
                y = -24 - d - (1.6 if z0 < 0 else 0)
                m.hexa("StoneF", [(x - 1.5, y, z0), (x + 1.5, y, z0), (x + 1.5, -23, z0), (x - 1.5, -23, z0)], [(x - 1.5, y + .4, z1), (x + 1.5, y + .4, z1), (x + 1.5, -23, z1), (x - 1.5, -23, z1)])
                m.hexa("StoneB", [(x - 1.7, y + .2, z1 - .1), (x + 1.7, y + .2, z1 - .1), (x + 1.7, -23, z1 - .1), (x - 1.7, -23, z1 - .1)], [(x - 1.5, -24.1, z1 + 2.0), (x + 1.5, -24.1, z1 + 2.0), (x + 1.5, -23, z1 + 2.0), (x - 1.5, -23, z1 + 2.0)])
            m.col((x, -25.6, -3), (3.2, 4, 34)), m.col((x, -24.8, 23), (3.2, 2, 18))
    with m.a(0, -24):
        m.archere(-2.6, 24, 6.0, -.05), m.archere(2.6, 24, 6.0, -.05), m.archere(0, 37, 6.0, -.05)
        m.pierres(-6, 6, 16.8, 46, ((-4, 4, 23, 31), (-2, 2, 36, 45)), .3)
    for q in (-1, 1):
        with m.a(q * 8, -14.5, 0, 90 * q):
            if q == s:
                m.archere(0, 28, 6.0, -.05)
                m.pierres(-8, 8, 16.8, 46, ((-2, 2, 27, 36),), .25)


def nord_haut(m):
    for s in (-1, 1):
        with m.a(s * TXN, 0):
            tour_nord_haut(m, s)
    galerie(m)
    with m.a(0, -12):                                        # parapet du châtelet, sous la galerie : mur percé de fentes
        m.mur_plat("Stone", -16.1, 16.1, 48, 63, 0, 2)
        for x in (-11, -5.5, 0, 5.5, 11):
            m.archere(x, 52, 6.0, -.05)
        m.moulure("StoneB", [(-16, 0, 62.2), (16, 0, 62.2)], 1.3)
        if not m.lod:
            for i in range(9):
                x = -14.4 + i * 3.6
                m.hexa("StoneB", [(x - .5, -.9, 59.4), (x + .5, -.9, 59.4), (x + .5, 0, 59.4), (x - .5, 0, 59.4)], [(x - .5, -1.7, 62.2), (x + .5, -1.7, 62.2), (x + .5, 0, 62.2), (x - .5, 0, 62.2)])
        m.col((0, 1, 55.5), (32.2, 2, 15))


def galerie(m):
    """Galerie de guet couverte, à z = 64, au-dessus du chemin de ronde ; escalier côté ville."""
    m.dalle("StoneD", -16.1, 16.1, -12, 7.6, 63, 64, [(-5, 10, 1.2, 5.6)])
    for a, b, c, d in ((-16, -5, -12, 7.6), (10, 16, -12, 7.6), (-5, 10, -12, 1.2), (-5, 10, 5.6, 7.6)):
        m.col(((a + b) / 2, (c + d) / 2, 63.5), (b - a, d - c, 1))
    for x in (-15, -7.5, 11.5, 15):                           # piliers côté ville
        m.bx("Stone", x - .7, 6.2, 48, 1.4, 1.4, 15.1)
        m.col((x, 6.9, 55.5), (1.4, 1.4, 15))
    x0, x1, n = -12.0, 10.0, 16
    for i in range(n):
        x = lerp(x0, x1, i / n)
        m.bx("StoneB" if i % 2 else "StoneD", x, 1.4, 48, (x1 - x0) / n + .1, 4.0, i + 1)
    m.col_rampe((x0 - 1.4, 3.4, 48.0), (x1, 3.4, 64.0), 4.0, 1.0)
    if m.lod < 2:
        for y in (1.0, 5.8):                                   # garde-corps de la trémie
            m.poutre("Wood", (-5, y, 67.4), (9.6, y, 67.4), .35)
            for x in (-5, 0, 5, 9.6):
                m.poutre("Wood", (x, y, 64), (x, y, 67.5), .4)
            m.col((2.3, y, 65.8), (14.6, .4, 3.6))
        m.poutre("Wood", (-5, 1.0, 67.4), (-5, 5.8, 67.4), .35), m.col((-5, 3.4, 65.8), (.4, 4.8, 3.6))
    for y in (-11.2, 6.8):
        front = y < 0
        m.bx("StoneB", -16, y - .7, 64, 32, 1.4, 3.6)
        m.col((0, y, 66), (32, 1.4, 4))
        for x in (-15.4, -7.7, 0, 7.7, 15.4):
            m.poutre("Wood", (x, y, 67.4), (x, y, 75), .8)
            if not m.lod:
                for q in (-1, 1):
                    if abs(x + q * 2.4) < 16:
                        m.poutre("Wood", (x, y, 71.6), (x + q * 2.4, y, 74.4), .4)
        m.poutre("Wood", (-16.1, y, 74.6), (16.1, y, 74.6), .9)
        if front and not m.lod:
            for x in (-11.5, -3.8, 3.8, 11.5):                # volets relevés
                m.hexa("WoodB", [(x - 2.9, y - 1.0, 73.6), (x + 2.9, y - 1.0, 73.6), (x + 2.9, y - .7, 74.0), (x - 2.9, y - .7, 74.0)], [(x - 2.9, y - 3.6, 71.6), (x + 2.9, y - 3.6, 71.6), (x + 2.9, y - 3.3, 72.0), (x - 2.9, y - 3.3, 72.0)])
                for q in (-2.4, 2.4):
                    m.poutre("Fer", (x + q, y - .6, 67.6), (x + q, y - 3.3, 71.9), .18)
    for x in (-11, -3.7, 3.7, 11):
        m.poutre("Wood", (x, -11.2, 74.4), (x, 6.8, 74.4), .6, .8)
    with m.a(0, -2.2, 0, 90):
        toit(m, 11.4, -16.1, 16.1, 75, 98, deb=2.0, debp=0, pignon="Wood", col=False)
    for x in (-8, 8):
        m.cyl("Fer", (x, -2, 74.2), (x, -2, 72.4), .08, n=4)
        with m.a(x, -2, 68.6):
            m.fanal(.85)
        m.lumiere(x, -2, 70.4, 34, 1.5)
    if not m.lod:
        with m.a(13.2, -8.6, 64):
            m.tonneau(0, 0, 0), m.col((0, 0, 1.4), (2.2, 2.2, 2.8))
        m.banc(-10, -8.8, 7, z=64), m.col((-10, -8.8, 65.1), (7, 1.0, 2.2))


def tour_nord_haut(m, s):
    """Fût carré nu, hourd sur consoles, fenêtres étroites, flèche d'ardoise très raide."""
    y0, y1 = -23.4, -5.6
    m.bx("StoneF", -7.6, y0, 47, 15.2, y1 - y0, 52.2)
    m.col((0, -14.5, 73), (15.2, 17.8, 52))
    m.moulure("StoneB", [(-7.6, y0, 76), (7.6, y0, 76), (7.6, y1, 76), (-7.6, y1, 76)], .8, ferme=True)
    cy = (y0 + y1) / 2
    for a, d in ((0, cy - y0), (90, 7.6), (-90, 7.6), (180, y1 - cy)):
        dehors = a == 0 or a == 90 * s
        with m.a(0, cy, 0, a):
            demi = 7.6 if a in (0, 180) else (y1 - y0) / 2
            with m.a(0, -d):
                if dehors and m.lod < 2:
                    for x in (-2.6, 2.6):
                        m.lancette(x, 62, 1.6, 9, 0, .55, .45, croisillon=False, vitre="Charbon")
                    m.archere(0, 82, 6.0, -.05)
                    m.pierres(-demi + 1, demi - 1, 48, 75, ((-4.4, 4.4, 60, 73),), .22)
                    if not m.lod:
                        for x in (-demi + 1.6, -demi / 3, demi / 3, demi - 1.6):
                            m.hexa("StoneB", [(x - .6, -.6, 92), (x + .6, -.6, 92), (x + .6, .1, 92), (x - .6, .1, 92)], [(x - .6, -2.2, 97.2), (x + .6, -2.2, 97.2), (x + .6, .1, 97.2), (x - .6, .1, 97.2)])
                for x in (-demi / 2, demi / 2) if m.lod < 2 else (0,):
                    m.lancette(x, 103, 2.4, 6.5, -1.55, .5, .4, croisillon=False, appui=False)
    X, A, Z = 9.2, y0 - 1.8, y1 + 1.4
    m.bx("StoneB", -X - .4, A - .4, 97, 2 * X + .8, Z - A + .8, 2.0)
    m.bx("Stone", -X, A, 99, 2 * X, Z - A, 12)
    m.bx("StoneB", -X - .5, A - .5, 111, 2 * X + 1, Z - A + 1, 1.4)
    m.col((0, (A + Z) / 2, 104.7), (2 * X + .8, Z - A + .8, 15.4))
    a, b, cx, cy = X + 1.4, (Z - A) / 2 + 1.4, 0, (A + Z) / 2
    zz, hz = 112.3, 146 if s > 0 else 140
    m.hexa("Roof", [(-a, cy - b, zz), (a, cy - b, zz), (a, cy + b, zz), (-a, cy + b, zz)], [(-a * .62, cy - b * .62, zz + 9), (a * .62, cy - b * .62, zz + 9), (a * .62, cy + b * .62, zz + 9), (-a * .62, cy + b * .62, zz + 9)])
    m.hexa("RoofB", [(-a * .66, cy - b * .66, zz + 8.4), (a * .66, cy - b * .66, zz + 8.4), (a * .66, cy + b * .66, zz + 8.4), (-a * .66, cy + b * .66, zz + 8.4)], [(-.25, cy - .25, hz), (.25, cy - .25, hz), (.25, cy + .25, hz), (-.25, cy + .25, hz)])
    if m.lod < 2:
        for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1)):    # arêtiers de bronze
            m.poutre("Bronze", (p * a, cy + q * b, zz + .2), (p * a * .62, cy + q * b * .62, zz + 9.1), .5)
            m.poutre("Bronze", (p * a * .64, cy + q * b * .64, zz + 8.8), (0, cy, hz - .6), .45, fin=.5)
        m.tour("Or", [(.05, -1), (.9, 0), (.4, 1.0), (.7, 1.8), (.05, 5.5)], 6, 0, cy, hz)
        with m.a(0, y0):
            m.banniere(0, 93, 5.4, 26, -2.3, "ClothC", 0)


def nord_tout(m):
    nord_bas(m), nord_haut(m)
    for q in (-1, 1):
        with m.a(q * (NW + 1.1), -2.4, .3, -q * 90):
            vantail(m, -q, NW + 1.05, NZS, NF)


# ================================================================================================ porte ouest
OW, OZS, OF, OX = 9.0, 20.0, 6.0, 13.0               # demi-passage, naissance, flèche, axe des passages


def balance(m, x, y, z, e=1.0, cle="Bronze"):
    """Balance à fléau : mât, fléau, deux plateaux pendus à leurs chaînettes (repère du mur, plateaux devant)."""
    with m.a(x, y, z, e=e):
        m.tour(cle, [(.9, -5.2), (.5, -4.4), (.3, -3.6), (.3, 2.6), (.55, 3.0), (.05, 3.8)], 8)
        m.poutre(cle, (-5.2, 0, 2.2), (5.2, 0, 2.2), .45, .5)
        m.tour("Or", [(.05, -.9), (.8, 0), (.05, .9)], 8, 0, -.1, 2.2)
        for s in (-1, 1):
            cx = s * 4.8
            for dx, dy in ((-1.5, 0), (1.5, 0), (0, -1.3)):
                m.tube("Or", [(cx, 0, 2.1), (cx + dx, dy, -2.1 - (s > 0) * .5)], .09, 3)
            m.tour("Or", [(.1, -.75), (1.3, -.5), (1.85, .05), (1.55, .05), (.1, -.25)], 10, cx, 0, -2.2 - (s > 0) * .5)


def etal(m, x, rayures, denrees):
    """Étal de marchand adossé à la muraille, auvent rayé."""
    with m.a(x, -9.2):
        for q in (-6, 6):
            m.poutre("Wood", (q, -7.2, 0), (q, -7.2, 9.2), .55)
            m.poutre("Wood", (q, -7.4, 9.0), (q, 1.6, 12.4), .4)
            m.col((q, -7.2, 4.6), (.6, .6, 9.2))
        m.poutre("Wood", (-6.4, -7.2, 9.0), (6.4, -7.2, 9.0), .45)
        for i in range(8):
            a, b = -6.6 + i * 1.65, -6.6 + (i + 1) * 1.65
            m.hexa(rayures if i % 2 else "ClothB", [(a, -8.0, 9.0), (b, -8.0, 9.0), (b, 1.8, 12.7), (a, 1.8, 12.7)], [(a, -8.0, 9.25), (b, -8.0, 9.25), (b, 1.8, 12.95), (a, 1.8, 12.95)])
            m.hexa(rayures if i % 2 else "ClothB", [(a + .4, -8.05, 8.0), (b - .4, -8.05, 8.0), (b - .4, -7.85, 8.0), (a + .4, -7.85, 8.0)], [(a, -8.05, 9.2), (b, -8.05, 9.2), (b, -7.85, 9.2), (a, -7.85, 9.2)])
        m.table(0, -5.6, 9, 2.4, 0, 3.0)
        if not m.lod:
            if denrees:
                m.panier(-3, -5.6, 3.0, "Cuivre"), m.panier(-.4, -5.5, 3.0, "Foliage"), m.sac(2.6, -5.6, 3.0, .8, "Paille")
            else:
                for i in range(4):
                    m.cyl("ClothC" if i % 2 else "Cloth", (-3.6 + i * 2.2, -6.6, 3.4), (-3.6 + i * 2.2, -4.6, 3.4), .42, n=8)
            m.caisse(-4.6, -1.8, 0, (2.4, 2.2, 2.0), 8), m.tonneau(4.4, -1.8, 0)
            m.col((-4.6, -1.8, 1), (2.4, 2.2, 2)), m.col((4.4, -1.8, 1.4), (2.2, 2.2, 2.8))


def ouest_bas(m):
    for s in (-1, 1):
        passage(m, s * OX, OW, OZS, OF, OX)
        col_passage(m, s * OX, OW, OX)
        a, b = sorted((s * 26, s * 31))
        m.bx("Stone", a, -12, -20, 5, 22, 67)
        m.col(((a + b) / 2, -1, 13.5), (5, 22, 67))
    m.dalle("StoneD", -31, 31, -12, 10, 47, 48)
    m.col((0, -1, 46), (62, 22, 4))
    ailes(m, 31, 35)
    with m.a(0, -12):
        m.moulure("StoneB", [(-31, 0, 45.4), (31, 0, 45.4)], 1.2)
        m.moulure("StoneB", [(-31, 0, 30.6), (31, 0, 30.6)], .7)
        m.pierres(-30, 30, 30.6 + 1, 45, ((-9, 9, 30, 46),), .4)
        # la grande balance, sur un tondo entre les deux passages
        n = 20 if not m.lod else 10
        m.prisme("StoneB", [(8.6 * math.cos(TAU * i / n), 38.2 + 7.0 * math.sin(TAU * i / n)) for i in range(n)], -.6, .2)
        m.anneau("Bronze", (0, -.7, 38.2), 7.0, .45, n, 5, "Y")
        balance(m, 0, -1.9, 39.0, 1.15)
        m.bx("StoneB", -2.2, -2.0, 31.2, 4.4, 2.2, 1.8)
        for s in (-1, 1):
            balance(m, s * 20.5, -1.5, 38.6, .55)
            m.banniere(s * 28.6, 43, 3.4, 15, -.9, "ClothB", 0, cle2="Cloth")
        # pilier central : colonne, bornes chasse-roues, fanal
        m.colonne(0, -1.2, 0, 26, 1.7, 10)
        m.col((0, -1.2, 13), (3.8, 3.8, 26))
        with m.a(0, -2.8, 26.2):
            m.fanal(1.4)
        m.lumiere(0, -3.4, 28.5, 44, 1.8)
    for s in (-1, 1):                                          # auvents de toile devant chaque passage
        with m.a(s * OX, -12):
            for i in range(10):
                a, b = -9.5 + i * 1.9, -9.5 + (i + 1) * 1.9
                c = ("ClothC" if s < 0 else "Cloth") if i % 2 else "ClothB"
                m.hexa(c, [(a, -5.4, 26.9), (b, -5.4, 26.9), (b, -.2, 29.8), (a, -.2, 29.8)], [(a, -5.4, 27.15), (b, -5.4, 27.15), (b, -.2, 30.05), (a, -.2, 30.05)])
                m.hexa(c, [(a + .5, -5.45, 25.6), (b - .5, -5.45, 25.6), (b - .5, -5.25, 25.6), (a + .5, -5.25, 25.6)], [(a, -5.45, 27.1), (b, -5.45, 27.1), (b, -5.25, 27.1), (a, -5.25, 27.1)])
            m.poutre("Wood", (-9.7, -5.3, 27), (9.7, -5.3, 27), .4)
            for q in (-9.4, 0, 9.4):
                m.poutre("Wood", (q, 0, 26.9 if q else 28.2), (q, -5.3, 26.9), .35)
    for s in (-1, 1):
        etal(m, s * 40, "ClothC" if s < 0 else "Cloth", s < 0)
    with m.a(0, 10, 0, 180):
        m.moulure("StoneB", [(-31, 0, 45.6), (31, 0, 45.6)], 1.0)
        m.pierres(-30, 30, 3.2, 44.8, ((-25, -1, 0, 31), (1, 25, 0, 31)), .25)
        emblemes(m, 37, 0, 1.1)
        for s in (-1, 1):
            m.banniere(s * 27.8, 42, 3.6, 17, -1.0, "ClothC", 0)


def ouest_haut(m):
    for s in (-1, 1):                                          # tourelles trapues
        with m.a(s * 31, -10):
            m.tour("Stone", [(5.2, 40), (6.2, 46), (6.2, 60)], 12)
            m.ceinture("StoneB", 0, 0, 6.2, 47, 1.0, 12), m.ceinture("StoneB", 0, 0, 6.2, 59, 1.0, 12)
            for a in (0, -90 if s < 0 else 90):
                with m.a(0, 0, 0, a):
                    m.lancette(0, 50.5, 2.0, 6.6, -6.05, .6, .45)
            m.tour("Roof", [(8.0, 60.4), (7.6, 61.2), (4.2, 66), (.15, 74)], 12)
            m.tour("Or", [(.05, 73), (.7, 74), (.3, 74.8), (.05, 77)], 6)
            m.col_disque(0, 0, 6.3, 48, 62)
    # maison du poids : loge couverte sur le devant du châtelet, le chemin de ronde passe derrière
    m.mur_plat("Stone", -20, 20, 48, 60, -11.8, -10.4)
    for x in (-15, -8, 0, 8, 15):
        with m.a(0, -11.8):
            m.lancette(x, 50, 3.0, 8.0, 0, .7, .5)
    for x in (-19.4, -9.7, 0, 9.7, 19.4):
        m.poutre("Wood", (x, -4.6, 48), (x, -4.6, 60), .9)
        m.col((x, -4.6, 54), (.9, .9, 12))
        if not m.lod and x:
            m.poutre("Wood", (x, -4.6, 56.6), (x - math.copysign(2.6, x), -4.6, 59.6), .4)
    for s in (-1, 1):
        m.bx("Stone", s * 20 - .7, -11.8, 48, 1.4, 7.6, 12)
        m.col((s * 20, -8, 54), (1.4, 7.6, 12))
    m.bx("Wood", -20.7, -11.8, 60, 41.4, 8.0, .6)
    m.col((0, -11.1, 54), (40, 1.4, 12))
    with m.a(0, -7.8, 0, 90):
        toit(m, 4.4, -21, 21, 60.6, 68, deb=1.6, debp=1.0, col=True)
    with m.a(0, -10.6, 0, 0):                                  # fronton à la petite balance
        m.prisme("StoneB", [(-6, 60.6), (6, 60.6), (6, 68.5), (0, 73), (-6, 68.5)], -3.2, -1.8)
        balance(m, 0, -3.6, 66.6, .62)
        for s in (-1, 1):
            m.poutre("Bronze", (s * 6.3, -2.5, 68.4), (0, -2.5, 73.2), .7)
        m.tour("Or", [(.05, 72.8), (.7, 73.6), (.05, 76)], 6, 0, -2.5)
    for x in (-10, 10):
        m.cyl("Fer", (x, -6.4, 60), (x, -6.4, 58), .08, n=4)
        with m.a(x, -6.4, 54.4):
            m.fanal(.8)
        m.lumiere(x, -6.4, 56, 30, 1.4)
    if not m.lod:
        m.caisse(-16, -8, 48, (2.6, 2.4, 2.2), 8), m.sac(-13, -8.2, 48), m.sac(12.6, -8, 48), m.tonneau(16, -8, 48)
        m.col((-14.6, -8, 49.2), (5.4, 2.6, 2.4)), m.col((14.4, -8, 49.3), (5.4, 2.4, 2.6))


def ouest_tout(m):
    ouest_bas(m), ouest_haut(m)
    for c in (-OX, OX):
        for q in (-1, 1):
            with m.a(c + q * (OW + 1.1), -2.4, .3, -q * 90):
                vantail(m, -q, OW + 1.05, OZS, OF)


# ================================================================================================ bâtiments : commun
def vitre(m, x, z, w, h, interieur_ep=None):
    """Fenêtre posée sur le parement extérieur (repère du mur) et, en miroir, sur le parement intérieur."""
    m.lancette(x, z, w, h, -.02, .55, .4)
    if interieur_ep:
        with m.a(x, interieur_ep, 0, 180):
            m.lancette(0, z, w, h, -.02, .4, .25, appui=False)


def socle_bat(m, X, Y, porte, H):
    """Murs d'un bâtiment de 1,6 d'épaisseur, porte en façade, socle de 3 studs, plinthe, corniche."""
    w, zs, f = porte
    t = 1.6
    m.portail("Stone", w, zs, f, X, H, -Y, -Y + t, 8, -3)
    m.mur_plat("Stone", -X, X, -3, H, Y - t, Y, pas=12)
    for s in (-1, 1):
        a, b = sorted((s * X, s * (X - t)))
        m.bx("Stone", a, -Y + t, -3, t, 2 * (Y - t), H + 3)
        m.col((s * (X - t / 2), 0, (H - 3) / 2), (t, 2 * Y, H + 3))
        m.col((s * (w + X) / 2, -Y + t / 2, (H - 3) / 2), (X - w, t, H + 3))
    m.col((0, Y - t / 2, (H - 3) / 2), (2 * X, t, H + 3))
    m.col((0, -Y + t / 2, (H + zs + f) / 2), (2 * w, t, H - zs - f))
    m.bx("StoneB", -w, -Y - .1, -3, 2 * w, t + .2, 3 + SOL)                  # seuil
    m.claveaux("StoneB", w, zs, f, 1.3, -Y - .45, -Y + .3, 13)
    for s in (-1, 1):
        m.jambage("StoneB", s * w, SOL, zs, s * 1.5, -Y - .3, -Y + .3, h=2.2, cle2="Stone")
    # plinthe et chaînes d'angle
    for x0, x1, y0, y1 in ((-X - .4, -w, -Y - .4, -Y + .2), (w, X + .4, -Y - .4, -Y + .2), (-X - .4, X + .4, Y - .2, Y + .4), (-X - .4, -X + .2, -Y, Y), (X - .2, X + .4, -Y, Y)):
        m.bx("StoneB", x0, y0, -3, x1 - x0, y1 - y0, 4.6)
    if not m.lod:
        for sx in (-1, 1):
            for sy in (-1, 1):
                for i in range(int((H - 1.6) / 2)):
                    a, b = (2.4, 1.5) if i % 2 else (1.5, 2.4)
                    m.bx("StoneB", sx * X - (a - .25 if sx > 0 else .25), sy * Y - (b - .25 if sy > 0 else .25), 1.65 + i * 2, a, b, 1.9)
    m.moulure("StoneB", [(-X, -Y, H - 1), (X, -Y, H - 1), (X, Y, H - 1), (-X, Y, H - 1)], .8, ferme=True)


def pieces_murs(m, X, Y, x_ouv=()):
    with m.a(0, -Y):
        m.pierres(-X + 2.6, X - 2.6, 1.8, 13.4, x_ouv, .25)
    for a, d, demi in ((90, X, Y), (-90, X, Y), (180, Y, X)):
        with m.a(0, 0, 0, a):
            with m.a(0, -d):
                m.pierres(-demi + 2.6, demi - 2.6, 1.8, 13.4, ((-demi + 4, demi - 4, 4, 13),) if a != 180 else (), .25)


def plancher(m, X, Y, cle="StoneD"):
    """Sol en dalles ou en lames (intérieur)."""
    a, b = X - 1.6, Y - 1.6
    m.bx("StoneD", -a, -b, -3, 2 * a, 2 * b, 3 + SOL - .14)
    n, p = (round(2 * a / 4.2), round(2 * b / 4.2)) if cle == "StoneD" else (round(2 * a / 1.9), 2)
    for i in range(n):
        for j in range(p):
            m.bx(m.rng.choice(("StoneD", "Stone", "StoneC")) if cle == "StoneD" else m.rng.choice(("Sol", "WoodB", "Sol")), -a + i * 2 * a / n + .04, -b + j * 2 * b / p + .04, SOL - .25,
                 2 * a / n - .08, 2 * b / p - .08, .25 + m.u(-.02, 0))
    m.col((0, 0, SOL - 1), (2 * a, 2 * Y - .4, 2))


def charpente(m, X, Y, z, n=4):
    a, b = X - 1.6, Y - 1.6
    m.bx("Sol", -a, -b, z, 2 * a, 2 * b, .5)
    m.col((0, 0, z + .5), (2 * a, 2 * b, 1))
    for i in range(1, n + 1):
        x = lerp(-a, a, i / (n + 1))
        m.poutre("Wood", (x, -b, z - .45), (x, b, z - .45), .8, .9, g=.03)
    for s in (-1, 1):
        m.poutre("Wood", (-a, s * (b - .3), z - .4), (a, s * (b - .3), z - .4), .6, .7)


def lustre(m, x, y, z, haut, r=2.4):
    m.cyl("Bronze", (x, y, haut), (x, y, z + 1), .1, n=4)
    m.anneau("Bronze", (x, y, z), r, .2, 12, 4)
    for k in range(6):
        a = TAU * k / 6
        c, s = x + r * math.cos(a), y + r * math.sin(a)
        m.poutre("Bronze", (x, y, z + 1.6), (c, s, z + .1), .12)
        m.tour("Papier", [(.17, 0), (.15, .8)], 6, c, s, z + .15)
        m.tour("Glow", [(.02, 0), (.15, .25), (.02, .65)], 4, c, s, z + .95)
    m.lumiere(x, y, z + .4, 34, 1.6)


def applique(m, x, y, z, rz):
    with m.a(x, y, z, rz):                                      # mur en +Y
        m.poutre("Bronze", (0, 0, 3.4), (0, -.9, 3.4), .18)
        with m.a(0, -.9, 0):
            m.fanal(.6)
        m.lumiere(0, -1.6, 1.8, 24, 1.3)


# ================================================================================================ corps de garde (34 x 26)
CX, CY, CH, CP = 17.0, 13.0, 15.0, (4.5, 9.0, 3.0)


def garde_ext(m):
    X, Y, H = CX, CY, CH
    socle_bat(m, X, Y, CP, H)
    pieces_murs(m, X, Y, ((-6.5, 6.5, 0, 14), (-13.6, -8.4, 4, 13), (8.4, 13.6, 4, 13)))
    with m.a(0, -Y):
        for x in (-11, 11):
            vitre(m, x, 5.2, 2.6, 6.4)
        m.moulure("StoneB", [(-6.6, 0, 12.9), (6.6, 0, 12.9)], .55)
        for s in (-1, 1):
            m.banniere(s * 7.2, 13, 2.6, 8.4, -.9, "Cloth")
            applique(m, s * 5.4, -.2, 5.6, 0)
    for s in (-1, 1):
        with m.a(0, 0, 0, 90 * s):
            with m.a(0, -X):
                for y in (-5, 5):
                    vitre(m, y, 6.0, 2.2, 5.4)
    with m.a(0, 0, 0, 90):                                     # toit à faîte est-ouest, pignons sur les côtés
        toit(m, Y, -X, X, H, H + 12.5, deb=1.5, debp=1.2)
    for s in (-1, 1):                                          # œil-de-bœuf des pignons
        with m.a(s * X, 0, 0, 90 * s):
            m.lancette(0, H + 2.4, 2.4, 5.4, -.05, .5, .4)
    # lucarne à l'emblème, au-dessus de la porte
    m.bx("Stone", -4, -Y - .2, H, 8, 4.4, 6.2)
    with m.a(0, -Y - .2):
        grand_embleme(m, H + 3.1, -.1, 2.3)
    with m.a(0, -Y + 3.2):
        toit(m, 4.0, -3.4, 3.6, H + 6.2, H + 10.2, deb=.9, debp=.8, col=False)
    # cheminée (côté droit, au fond)
    m.bx("Stone", X - 5.4, 4.0, H, 3.4, 3.4, 16)
    m.bx("StoneB", X - 5.8, 3.6, H + 15.6, 4.2, 4.2, .9)
    for x in (X - 4.7, X - 2.7):
        m.tour("Bronze", [(.6, 0), (.5, 2.0), (.65, 2.2)], 8, x, 5.7, H + 16.4)
    m.col((X - 3.7, 5.7, H + 8), (3.4, 3.4, 16))


def garde_int(m):
    X, Y = CX, CY
    a, b = X - 1.6, Y - 1.6
    plancher(m, X, Y)
    charpente(m, X, Y, 14.0, 4)
    for s in (-1, 1):
        with m.a(0, 0, 0, 90 * s):
            with m.a(0, -a, 0, 180):
                for y in (-5, 5):
                    m.lancette(-y * 1.0, 6.0, 2.2, 5.4, -.02, .4, .25, appui=False)
    with m.a(0, -b, 0, 180):
        for x in (-11, 11):
            m.lancette(x, 5.2, 2.6, 6.4, -.02, .4, .25, appui=False)
    # cellule au fond : joues de pierre, grille à porte
    yc = 3.4
    for s in (-1, 1):
        m.bx("Stone", s * 7.2 - .6, yc - .4, SOL, 1.2, b - yc + .4, 13.5)
        m.col((s * 7.2, (yc - .4 + b) / 2, 7.2), (1.2, b - yc + .4, 13.5))
    for i in range(17):
        x = -6.6 + i * .825
        bas = 10.0 if abs(x) < 3.2 else SOL
        m.cyl("Fer", (x, yc, bas), (x, yc, 14.0), .14, n=6)
    for z in (10.2, 13.0):
        m.bx("Fer", -6.7, yc - .2, z, 13.4, .4, .4)
    for s in (-1, 1):
        m.bx("Fer", min(s * 3.2, s * 6.7), yc - .2, 5.0, 3.5, .4, .4)
        m.bx("Fer", s * 3.25 - .22, yc - .22, SOL, .44, .44, 9.9)
        m.col((s * 4.95, yc, 7.2), (3.5, .5, 13.5))
    m.col((0, yc, 12), (6.4, .5, 4))
    # intérieur de la cellule : banc de pierre, paille, anneau et chaîne, seau
    m.bx("StoneB", -6.6, b - 2.6, SOL, 8.0, 2.6, 1.6), m.col((-2.6, b - 1.3, SOL + .8), (8, 2.6, 1.6))
    for i in range(14):
        x, y = m.u(-6, .6), m.u(b - 2.3, b - .4)
        m.poutre("Paille", (x, y, SOL + 1.68), (x + m.u(-.8, .8), y + m.u(-.5, .5), SOL + 1.72), .14, .1)
    m.anneau("Fer", (4.2, b - .2, 6.0), .55, .12, 8, 4, "Y")
    for i in range(5):
        m.anneau("Fer", (4.2, b - .3, 5.2 - i * .42), .26, .07, 6, 3, "Y" if i % 2 else "X")
    m.seau(5.4, b - 1.6, SOL), m.col((5.4, b - 1.6, SOL + .55), (1.3, 1.3, 1.1))
    # gauche du fond : couchettes
    with m.a(-11.6, b - 2.4, SOL, 90):
        for h in (1.4, 6.0):
            m.bx("Wood", -2.2, -3.4, h - .3, 4.4, 6.8, .35), m.bx("ClothB", -2.0, -3.2, h, 4.0, 6.4, .5)
        for x in (-2.2, 2.2):
            for y in (-3.4, 3.4):
                m.poutre("Wood", (x, y, 0), (x, y, 8.4), .4)
    with m.a(-11.6, b - 2.4, SOL):
        for h in (1.4, 6.0):
            m.bx("Cloth", -1.4, -2.1, h + .45, 4.7, 4.2, .25)
            m.bx("ClothB", -3.1, -1.5, h + .45, 1.3, 3.0, .45)
        m.col((0, 0, 3.4), (7, 4.6, 6.8))
    # droite du fond : coffres et tonneaux
    m.coffre(10.6, b - 1.2, SOL), m.coffre(14.0, b - 1.2, SOL), m.tonneau(9.4, yc + 1.2, SOL), m.col((9.4, yc + 1.2, SOL + 1.4), (2.2, 2.2, 2.8))
    m.caisse(14.0, yc + 1.4, SOL, (2.4, 2.2, 2.0), 14), m.col((14, yc + 1.4, SOL + 1), (2.6, 2.4, 2.0))
    # salle de garde : râteliers (mur gauche), table, bancs, cheminée (mur droit)
    for y0 in (-8.6, -1.6):
        with m.a(-a, y0 + 2.6, SOL, 90):                        # mur en +Y
            m.bx("Wood", -3, -.9, 0, 6, .9, .6), m.bx("Wood", -3, -.6, 6.0, 6, .6, .5)
            for i in range(5):
                x = -2.4 + i * 1.2
                m.cyl("WoodB", (x, -.75, .5), (x + .1, -.45, 8.6), .11, n=5)
                m.prisme("Metal", [(x - .3, 8.2), (x + .1, 8.4), (x + .5, 8.7), (x + .1, 10.2), (x - .2, 9.0)], -.52, -.38)
            m.col((0, -.6, 3.4), (6, 1.2, 6.8))
    for y in (-6.0, 1.0):                                        # boucliers
        with m.a(-a, y, 0, 90):
            m.prisme("Cloth", [(-1.2, 12.4), (1.2, 12.4), (1.2, 11), (0, 9.4), (-1.2, 11)], -.35, .05)
            m.ligne_or([(0, 9.9), (.25, 10.9), (-.25, 11.5), (0, 12.1)], .3, .1, -.4)
    m.table(-8.4, -4.4, 8, 3.2, 0, 3.0, SOL), m.banc(-8.4, -7.0, 7, z=SOL), m.banc(-8.4, -1.8, 7, z=SOL)
    for y in (-7.0, -1.8):
        m.col((-8.4, y, SOL + 1.0), (7, 1.1, 2.0))
    for x in (-11.0, -8.6, -6.2):
        m.chope(x, -4.4 + m.u(-.7, .7), SOL + 3.0)
    m.bougie(-7.4, -4.0, SOL + 3.0), m.livre_ouvert(-9.8, -4.4, SOL + 3.05, 12, .7), m.bol(-5.2, -4.8, SOL + 3.0, .5)
    for s in (-1, 1):                                            # cheminée
        m.bx("StoneB", a - 2.2, -5 + s * 3.0 - .7, SOL, 2.2, 1.4, 5.2)
    m.bx("StoneB", a - 2.6, -9, SOL + 5.2, 2.6, 8, 1.1)
    m.hexa("Stone", [(a - 2.4, -8.6, 6.8), (a, -8.6, 6.8), (a, -1.4, 6.8), (a - 2.4, -1.4, 6.8)], [(a - 1.4, -7, 14), (a, -7, 14), (a, -3, 14), (a - 1.4, -3, 14)])
    m.bx("Charbon", a - .2, -7.3, SOL, .2, 4.6, 5.2)
    m.feu(a - 1.3, -5.0, SOL, 1.0)
    m.col((a - 1.3, -5, SOL + 3.4), (2.6, 8, 6.8))
    m.marmite(a - 1.3, -5.0, SOL + 1.9, .7, "Fer")
    lustre(m, -5.0, -4.6, 10.4, 13.6)
    applique(m, -11.6, b - .1, 9.4, 0), applique(m, 11.6, b - .1, 7.0, 0)
    with m.a(0, b):
        m.lumiere(0, -4, 10, 18, .9)


# ================================================================================================ bureau d'inscription (44 x 32)
BX, BY, BH, BP = 22.0, 16.0, 17.0, (5.0, 10.0, 4.0)


def grand_embleme(m, z, y, r):
    """Emblème inventé de la guilde : anneau de bronze ouvert, trois cimes d'or, un bâton et une épée croisés (repère du mur)."""
    n = 20 if not m.lod else 10
    m.prisme("Cloth", [(r * .92 * math.cos(TAU * i / n), z + r * .92 * math.sin(TAU * i / n)) for i in range(n)], y - .25, y + .1)
    P = [(r * math.cos(a), y - .45, z + r * math.sin(a)) for a in (lerp(math.radians(112), math.radians(428), i / n) for i in range(n + 1))]
    m.balayer("Bronze", P, [(-r * .08, -.3), (r * .08, -.3), (r * .08, .35), (-r * .08, .35)], haut=(0, 1, 0))
    for s in (-1, 1):
        m.poutre("Bronze", (s * -r * 1.02, y - .7, z - r * 1.02), (s * r * .9, y - .7, z + r * .9), r * .085, r * .085)
    m.tour("Or", [(.05, -r * .16), (r * .13, 0), (.05, r * .16)], 8, r * .93, y - .7, z + r * .93)                        # pommeau du bâton
    m.poutre("Or", (-r * .93, y - .75, z + r * .93), (-r * .72, y - .75, z + r * .72), r * .1, r * .1, fin=.3)          # pointe de l'épée
    m.poutre("Bronze", (r * .5, y - .7, z - r * .86), (r * .86, y - .7, z - r * .5), r * .1)                              # garde
    # trois cimes pleines, la plus haute au milieu, leurs neiges, et le disque d'un soleil
    for k, (cx, demi, haut) in enumerate(((-.36, .34, .2), (.36, .34, .12), (0, .46, .5))):
        d = .5 + .12 * k
        m.prisme("Or", [((cx - demi) * r, z - .4 * r), ((cx + demi) * r, z - .4 * r), (cx * r, z + haut * r)], y - d, y - .2)
        m.prisme("StoneB", [((cx - demi * .34) * r, z + (haut - .34 * (haut + .4)) * r), (cx * r, z + (haut - .27 * (haut + .4)) * r), ((cx + demi * .34) * r, z + (haut - .34 * (haut + .4)) * r), (cx * r, z + (haut + .03) * r)], y - d - .1, y - d + .05)
    m.tour("Or", [(.05, -.2), (r * .11, -.12), (r * .11, .12), (.05, .2)], 10, -.34 * r, y - .5, z + .5 * r, m=Matrix.Rotation(math.radians(90), 4, "X"))


def bureau_ext(m):
    X, Y, H = BX, BY, BH
    socle_bat(m, X, Y, BP, H)
    pieces_murs(m, X, Y, ((-9.5, 9.5, 0, 16), (-18.6, -10.4, 3, 15), (10.4, 18.6, 3, 15)))
    with m.a(0, -Y):
        for x in (-16.6, -12.2, 12.2, 16.6):
            vitre(m, x, 4.8, 2.6, 8.4)
        for s in (-1, 1):                                        # porche : deux colonnes et un auvent de pierre
            m.colonne(s * 7.6, -3.2, 0, 13.4, .85, 10)
            m.bx("StoneB", s * 7.6 - 1.5, -4.7, -3, 3.0, 3.0, 3.3)
            m.col((s * 7.6, -3.2, 6.7), (2.2, 2.2, 13.4))
            m.banniere(s * 20.0, 15, 2.4, 10, -.9, "ClothC")
            applique(m, s * 9.4, -.2, 6.4, 0)
        m.bx("StoneB", -9.2, -4.4, 13.4, 18.4, 4.4, 1.6)
        m.col((0, -2.2, 14.2), (18.4, 4.4, 1.6))
    with m.a(0, -Y - 2.2):
        toit(m, 9.0, -2.6, 2.4, 15.0, 19.4, deb=.6, debp=.4, col=True, pas=2.2)
    for s in (-1, 1):
        with m.a(0, 0, 0, 90 * s):
            with m.a(0, -X):
                for y in (-10, -3.4, 3.4, 10):
                    vitre(m, y, 5.6, 2.4, 7.0)
    toit(m, X, -Y, Y, H, H + 19, deb=1.6, debp=1.4)              # faîte nord-sud, grand pignon en façade
    with m.a(0, -Y):
        grand_embleme(m, H + 8.0, -.1, 5.0)
        for s in (-1, 1):
            m.poutre("StoneB", (s * X, -.4, H + .3), (0, -.4, H + 19.2), 1.2, 1.0)
            vitre(m, s * 11.6, H + 1.6, 2.4, 6.0)
    with m.a(0, Y, 0, 180):
        vitre(m, 0, H + 4, 3.0, 8.0)
    # lanternon sur le faîte
    m.bx("StoneB", -3, -4, H + 16.5, 6, 6, 4.2)
    for x in (-2.5, 2.5):
        for y in (-3.5, 1.5):
            m.poutre("Wood", (x, y, H + 20.6), (x, y, H + 25.6), .6)
    m.bx("StoneB", -3.3, -4.3, H + 25.4, 6.6, 6.6, .8)
    with m.a(0, -1, H + 20.6):
        m.fanal(.9)
    m.tour("Roof", [(4.6, H + 26.1), (2.0, H + 29), (.15, H + 34)], 8, 0, -1)
    m.tour("Or", [(.05, H + 33.4), (.6, H + 34.2), (.05, H + 36.4)], 6, 0, -1)


def bureau_int(m):
    X, Y = BX, BY
    a, b = X - 1.6, Y - 1.6
    plancher(m, X, Y, "Sol")
    charpente(m, X, Y, 16.0, 5)
    for s in (-1, 1):
        with m.a(0, 0, 0, 90 * s):
            with m.a(0, -a, 0, 180):
                for y in (-10, -3.4):
                    m.lancette(-y * 1.0, 5.6, 2.4, 7.0, -.02, .4, .25, appui=False)
    with m.a(0, -b, 0, 180):
        for x in (-16.6, -12.2, 12.2, 16.6):
            m.lancette(x, 4.8, 2.6, 8.4, -.02, .4, .25, appui=False)
    # comptoir : façade à panneaux, plateau, passages aux deux bouts
    yc = 6.0
    m.bx("Wood", -12, yc - .9, SOL, 24, 1.8, 3.2), m.bx("WoodB", -12.5, yc - 1.35, SOL + 3.2, 25, 2.7, .4)
    for i in range(8):
        x = -10.5 + i * 3.0
        m.biseau("WoodB", (x, yc - 1.0, SOL + 1.65), (2.2, .2, 2.2), .08)
        if i % 2 == 0:
            m.ligne_or([(x - .6, SOL + 1.3), (x, SOL + 2.1), (x + .6, SOL + 1.5)], .25, .1, yc - 1.15)
    m.col((0, yc, SOL + 1.8), (25, 2.7, 3.6))
    top = SOL + 3.6
    m.livre_ouvert(-2.0, yc - .1, top, 0, 1.0), m.livre_ouvert(6.0, yc, top, -10, .7)
    for x in (-10.6, 2.6, 10.4):
        m.bougie(x, yc + .3, top)
    m.tour("Charbon", [(.3, 0), (.36, .4), (.14, .55)], 8, .4, yc - .2, top), m.tube("ClothB", [(.4, yc - .2, top + .5), (.9, yc - .1, top + 1.3), (1.2, yc, top + 1.8)], .08, 4)
    balance(m, -7, yc, top + 2.45, .45)
    for i in range(4):
        m.tour("Papier", [(.22, -.9), (.22, .9)], 8, 8.6 + i * .5, yc - .3 + (i % 2) * .5, top + .25, m=Matrix.Rotation(math.pi / 2, 4, "X"))
    m.tabouret(-2, yc + 3.2, SOL), m.tabouret(6, yc + 3.2, SOL)
    # casiers du fond : cases avec rouleaux et paquets
    nx, nz, cw, ch = 14, 3, 2.3, 2.1
    x0 = -nx * cw / 2
    for i in range(nx + 1):
        m.bx("Wood", x0 + i * cw - .14, b - 1.4, SOL, .28, 1.4, nz * ch + .6)
    for j in range(nz + 1):
        m.bx("WoodB", x0 - .3, b - 1.5, SOL + j * ch + .3, nx * cw + .6, 1.5, .26)
    m.bx("Wood", x0 - .5, b - 1.7, SOL + nz * ch + .55, nx * cw + 1, 1.7, .4)
    for i in range(nx):
        for j in range(nz):
            x, z, g = x0 + (i + .5) * cw, SOL + j * ch + .56, m.rng.randrange(5)
            if g < 2:
                for k in range(3 - g):
                    m.tour("Papier", [(.3, -.6), (.3, .6)], 7, x - .55 + k * .55, b - .75, z + .3, m=Matrix.Rotation(math.pi / 2, 4, "X"))
            elif g == 2:
                m.bx("ClothC" if (i + j) % 2 else "Cloth", x - .75, b - 1.2, z, 1.5, 1.0, .9)
            elif g == 3:
                for k in range(3):
                    m.bx("ClothC" if k == 1 else "Cloth", x - .75 + k * .52, b - 1.15, z, .42, 1.0, 1.4 - .15 * k)
    m.col((0, b - .8, SOL + 3.7), (nx * cw + 1, 1.7, 7.4))
    with m.a(0, b):
        grand_embleme(m, 11.6, -.15, 3.2)
        for s in (-1, 1):
            m.banniere(s * 8.6, 15.0, 3.0, 7.0, -.8, "ClothC")
    applique(m, -14, b - .1, 9.0, 0), applique(m, 14, b - .1, 9.0, 0)
    # tableau des quêtes (mur gauche) : feuillets épinglés, cachets de cire, sans un mot
    with m.a(-a, -4.0, 0, 90):                                    # mur en +Y
        m.bx("Wood", -8, -.45, 3.2, 16, .45, 8.6), m.bx("Sol", -7.5, -.6, 3.7, 15, .2, 7.6)
        for x, z, w_, h_ in ((-8.3, 3.0, .7, 9), (7.6, 3.0, .7, 9)):
            m.bx("WoodB", x, -.8, z, w_, .8, h_)
        m.bx("WoodB", -8.6, -.9, 11.8, 17.2, .9, .7), m.bx("WoodB", -8.3, -.9, 2.7, 16.6, .9, .6)
        for i in range(5):
            for j in range(3):
                x, z = -6.1 + i * 3.0 + m.u(-.3, .3), 4.0 + j * 2.45 + m.u(-.15, .15)
                w_, h_, d = m.u(1.7, 2.3), m.u(1.7, 2.1), m.u(-.18, .18)
                m.hexa("Papier", [(x - w_ / 2, -.72 - .02 * (i % 2), z - d), (x + w_ / 2, -.72, z + d), (x + w_ / 2, -.58, z + d), (x - w_ / 2, -.58, z - d)],
                       [(x - w_ / 2, -.72, z + h_ - d), (x + w_ / 2, -.72, z + h_ + d), (x + w_ / 2, -.58, z + h_ + d), (x - w_ / 2, -.58, z + h_ - d)])
                m.clou("Bronze", x, -.73, z + h_ - .25, .16)
                m.tour("ClothC" if (i + j) % 3 else "Or", [(.3, 0), (.24, .12), (.02, .14)], 7, x + m.u(-.4, .4), -.72, z + .42, m=Matrix.Rotation(math.pi / 2, 4, "X"))
        m.lumiere(0, -3, 11, 20, 1.0)
        applique(m, -10, -.1, 7.0, 0)
    m.col((-a + .45, -4.0, 7.4), (.9, 17.2, 10))
    # bancs, tapis, lustres
    for x, y, rz in ((a - 1.0, -9.0, 90), (a - 1.0, -.6, 90), (-8.0, -b + 1.1, 0), (9.6, -3.4, 0), (9.6, -7.4, 0)):
        m.banc(x, y, 6.6, rz, z=SOL)
        with m.a(x, y, SOL, rz):
            m.col((0, 0, 1.05), (6.6, 1.1, 2.1))
    m.bx("Cloth", -3.4, -12.6, SOL, 6.8, 16.6, .12)
    for s in (-1, 1):
        m.bx("Or", s * 3.0 - .14, -12.4, SOL + .09, .28, 16.2, .06)
    m.table(-10, -7.4, 6, 3.4, 0, 3.0, SOL), m.tabouret(-12.6, -9.8, SOL), m.tabouret(-7.6, -5.0, SOL), m.chope(-11, -7.2, SOL + 3.0), m.bougie(-9, -7.6, SOL + 3.0)
    lustre(m, -9, -4, 11.8, 15.6), lustre(m, 9, -4, 11.8, 15.6)
    # coin du fond : coffres et armoire derrière le comptoir
    m.armoire(-a + 1.4, 10.4, SOL, 90, 5.0, 8.0, 2.0)
    m.coffre(a - 1.4, 9.6, SOL, -90), m.coffre(a - 1.4, 12.8, SOL, -90)


def porte_bat(m, s, w, h):
    """Vantail de bâtiment ; origine sur les gonds, au sol ; s = 1 vers +X."""
    n = 5 if not m.lod else 2
    for i in range(n):
        x = min(s * (w * i / n + .03), s * (w * (i + 1) / n - .03))
        m.bx("Wood" if i % 2 else "WoodB", x, -.3, SOL + .05, w / n - .06, .6, h - SOL)
    for z in (2.0, h * .52, h - 1.6):
        m.bx("Fer", min(s * .1, s * (w - .5)), -.48, z, w - .6, .96, .5)
        for q in range(4):
            m.clou("Bronze", s * lerp(.7, w - 1.1, q / 3), -.47, z + .25, .18)
    m.anneau("Bronze", (s * (w - 1.0), -.55, 5.0), .55, .12, 8, 4, "Y")
    m.col((s * w / 2, 0, h / 2), (w, .6, h))


def porte_cellule(m):
    for i in range(8):
        m.cyl("Fer", (.25 + i * .83, 0, SOL + .1), (.25 + i * .8, 0, 10.0), .13, n=6)
    for z in (SOL + .3, 5.0, 9.6):
        m.bx("Fer", .1, -.2, z, 6.1, .4, .4)
    m.bx("Fer", 5.2, -.35, 4.4, .9, .7, 1.4)
    m.col((3.15, 0, 5.2), (6.3, .4, 9.8))


# ================================================================================================ registre
def vant(nom, ens, pivot, sens, l, h, **k):
    return dict(nom=nom, position=[pivot[0], pivot[1], pivot[2]], largeur=l, hauteur=h, vantail=f"{ens}_{nom}.glb", pivot=pivot, rot_z=0.0, sens=sens, angle_ouvert=90, ouvrable=True, etat_livre="ouvert", **k)


def mob(ens, nom, pivot, course):
    return dict(nom=nom, fichier=f"{ens}_{nom}.glb", pivot=pivot, axe="Z", course=course, etat_livre="levée")


T_PORTE = B.teintes(StoneF=((208, 196, 176), "Stone"), pieces=dict(Metal="Bronze", WoodB="Wood"))
T_OUEST = B.teintes(pieces=dict(Metal="Bronze", WoodB="Wood", Paille="Cloth", Foliage="Cloth", Cuivre="Bronze"))
T_BAT = B.teintes(pieces=dict(Metal="Bronze", WoodB="Wood", Sol="Wood"))
T_MOBILE = B.teintes(pieces=dict(Fer="Bronze", WoodB="Wood"))
MOD = []


def _p(nom, fn, typ, notes, maxi=20000, pieces=8, **k):
    MOD.append(dict(dict(nom=nom, fn=fn, type=typ, notes=notes, maxi=maxi, pieces=pieces, visitable=typ not in ("vantail", "piece_mobile")), **k))


_p("porte_nord_bas", nord_bas, "porte", "Porte nord, z -20 à 48 : châtelet, passage de 20, pieds des deux tours carrées, courtine jusqu'aux raccords.", 30000, teintes=T_PORTE)
_p("porte_nord_haut", nord_haut, "porte", "Porte nord, au-dessus de 47 : tours à flèches, galerie de guet couverte à z = 64 et son escalier.", 18000, teintes=T_PORTE)
_p("porte_ouest_bas", ouest_bas, "porte", "Porte ouest, z -20 à 48 : deux passages de 18, auvents, balances sculptées, étals, courtine jusqu'aux raccords.", 30000, teintes=T_OUEST)
_p("porte_ouest_haut", ouest_haut, "porte", "Porte ouest, au-dessus de 47 : maison du poids, deux tourelles basses.", 14000, teintes=T_OUEST)
for c, s in (("gauche", 1), ("droit", -1)):
    _p(f"porte_nord_vantail_{c}", lambda m, s=s: vantail(m, s, NW + 1.05, NZS, NF), "vantail", "Vantail de la porte nord ; origine sur les gonds, au sol.", 4000, 4, teintes=T_MOBILE, **V)
    for p in ("gauche", "droit"):
        _p(f"porte_ouest_vantail_{p}_{c}", lambda m, s=s: vantail(m, s, OW + 1.05, OZS, OF), "vantail", f"Passage {p}, vantail {c} ; origine sur les gonds, au sol.", 4000, 4, teintes=T_MOBILE, **V)
_p("porte_nord_herse_basse", lambda m: herse(m, NW + .95, 18.0, True), "piece_mobile", "Volet bas de la herse nord, course 28.", 3000, 4, teintes=T_MOBILE, **V)
_p("porte_nord_herse_haute", lambda m: herse(m, NW + .95, 17.0, False), "piece_mobile", "Volet haut de la herse nord, course 11.", 3000, 4, teintes=T_MOBILE, **V)
for p in ("gauche", "droit"):
    _p(f"porte_ouest_herse_{p}", lambda m: herse(m, OW + .95, 26.0, True), "piece_mobile", f"Herse du passage {p}, course 20,3.", 3000, 4, teintes=T_MOBILE, **V)
_p("corps_de_garde_aureval", garde_ext, "batiment", "Corps de garde, 34 x 26, socle de 3 studs.", 20000, teintes=T_BAT, prof=3.0, humide=False, lod=True, lod1=.4, lod2=.1)
_p("corps_de_garde_aureval_interieur", garde_int, "interieur", "Salle de garde, râteliers, table, cellule vide au fond.", 16000, teintes=T_BAT, prof=3.0, humide=False)
for c, s in (("gauche", 1), ("droit", -1)):
    _p(f"corps_de_garde_aureval_porte_{c}", lambda m, s=s: porte_bat(m, s, 4.65, 11.8), "vantail", "Battant d'entrée ; origine sur les gonds.", 2000, 4, teintes=T_MOBILE, **V)
_p("corps_de_garde_aureval_porte_cellule", porte_cellule, "vantail", "Grille de la cellule ; origine sur les gonds.", 2000, 4, teintes=T_MOBILE, **V)
_p("bureau_inscription", bureau_ext, "batiment", "Bureau d'inscription des aventuriers, 44 x 32, socle de 3 studs, grand emblème en pignon.", 20000, teintes=T_BAT, prof=3.0, humide=False, lod=True, lod1=.4, lod2=.1)
_p("bureau_inscription_interieur", bureau_int, "interieur", "Comptoir, casiers, tableau de quêtes sans texte, bancs, emblème.", 20000, teintes=T_BAT, prof=3.0, humide=False)
for c, s in (("gauche", 1), ("droit", -1)):
    _p(f"bureau_inscription_porte_{c}", lambda m, s=s: porte_bat(m, s, 5.15, 13.4), "vantail", "Battant d'entrée ; origine sur les gonds.", 2000, 4, teintes=T_MOBILE, **V)
MODELES = MOD


def _r():
    return [dict(nom="est", position=[64.0, 0.0, 0.0], rot_z=0.0), dict(nom="ouest", position=[-64.0, 0.0, 0.0], rot_z=180.0)]


def gabarit(w, zs, f, haut):
    """Demi-largeur libre à la hauteur z sous l'arche (brisée si f >= w, en anse sinon)."""
    def x(z):
        if z <= zs:
            return w
        if f > w:
            R = (w * w + f * f) / (2 * w)
            return w - R + math.sqrt(max(0, R * R - (z - zs) ** 2))
        return w * math.sqrt(max(0, 1 - ((z - zs) / f) ** 2))
    return [[z, round(x(z) - (.15 if z > zs else 0), 2)] for z in range(0, haut + 1)]


SOLP = dict(entree=dict(y=-26, z=.3), sortie=dict(y=16, z=.3), pente=0.0)
ENSEMBLES = {
    "porte_nord": dict(lot=4, parties=["porte_nord_bas", "porte_nord_haut"], lointain=nord_tout, budget_lod=(9000, 2200), sol=SOLP, raccords=_r(), borne=(66, 60),
                       portes=[vant(f"vantail_{c}", "porte_nord", [-s * (NW + 1.1), -2.4, .3], s, NW, NZS + NF) for c, s in (("gauche", 1), ("droit", -1))],
                       mobiles=[mob("porte_nord", "herse_basse", [0.0, -7.25, .3], 28.0), mob("porte_nord", "herse_haute", [0.0, -6.3, 17.6], 11.0)],
                       passage=dict(largeur=2 * NW, hauteur=28.0, y=[-25, 15], gabarit=gabarit(NW, NZS, NF, 28)),
                       points=dict(arrivee=[0.0, -40.0, 0.0], ville=[0.0, 24.0, 0.0], garde_gauche=[-8.5, -15.0, .3], garde_droit=[8.5, -15.0, .3]),
                       points_hauts=dict(ronde_est=[60.0, 0.0, 48.0], ronde_ouest=[-60.0, 0.0, 48.0], galerie=[0.0, -5.0, 64.0], guet=[12.0, -8.0, 64.0]),
                       notes="Porte des montagnes. Façade vers la campagne (-Y). Chemin de ronde continu à 48, galerie de guet à 64."),
    "porte_ouest": dict(lot=4, parties=["porte_ouest_bas", "porte_ouest_haut"], lointain=ouest_tout, budget_lod=(9000, 2200), sol=SOLP, raccords=_r(), borne=(66, 60),
                        portes=[vant(f"vantail_{p}_{c}", "porte_ouest", [round(x - s * (OW + 1.1), 2), -2.4, .3], s, OW, OZS + OF, passage=p) for p, x in (("gauche", -OX), ("droit", OX)) for c, s in (("gauche", 1), ("droit", -1))],
                        mobiles=[mob("porte_ouest", f"herse_{p}", [x, -6.8, .3], 20.3) for p, x in (("gauche", -OX), ("droit", OX))],
                        passages=[dict(x=x, largeur=2 * OW, hauteur=20.0, y=[-25, 15]) for x in (-OX, OX)],
                        points=dict(arrivee=[-13.0, -40.0, 0.0], ville=[-13.0, 24.0, 0.0], droite_dehors=[13.0, -40.0, 0.0], droite_ville=[13.0, 24.0, 0.0], garde=[0.0, -18.0, .3], etal_gauche=[-40.0, -19.0, 0.0], etal_droit=[40.0, -19.0, 0.0]),
                        points_hauts=dict(ronde_est=[60.0, 0.0, 48.0], ronde_ouest=[-60.0, 0.0, 48.0], maison_du_poids=[4.0, -7.0, 48.0]),
                        notes="Porte des marchands : deux passages (x = -13 et +13), chemin de ronde continu à 48."),
    "corps_de_garde_aureval": dict(lot=4, parties=["corps_de_garde_aureval"], interieur="corps_de_garde_aureval_interieur", emprise_au_sol=[34.0, 26.0], borne=(30, 30),
                                   portes=[*[vant(f"porte_{c}", "corps_de_garde_aureval", [-s * 4.75, -11.1, 0.0], s, 4.5, 12.0) for c, s in (("gauche", 1), ("droit", -1))],
                                           dict(vant("porte_cellule", "corps_de_garde_aureval", [-3.2, 3.4, 0.0], -1, 6.0, 9.5))],
                                   passage=dict(largeur=8.0, hauteur=9.0, y=[-15, -4]),
                                   points=dict(arrivee=[0.0, -24.0, 0.0], salle=[3.0, -6.0, SOL], cellule=[0.0, 7.0, SOL], garde_entree=[7.0, -16.0, 0.0], sergent=[2.0, -1.0, SOL]),
                                   assises=dict(banc_1=[-10.2, -7.0, 2.5], banc_2=[-6.6, -7.0, 2.5], banc_3=[-10.2, -1.8, 2.5], banc_4=[-6.6, -1.8, 2.5]),
                                   notes="Façade -Y. Porte de 9 x 12, cellule vide de 13 x 8 au fond. Plancher à z = 0,5."),
    "bureau_inscription": dict(lot=4, parties=["bureau_inscription"], interieur="bureau_inscription_interieur", emprise_au_sol=[44.0, 36.7], borne=(34, 34),
                               portes=[vant(f"porte_{c}", "bureau_inscription", [-s * 5.15, -14.1, 0.0], s, 5.0, 13.4) for c, s in (("gauche", 1), ("droit", -1))],
                               passage=dict(largeur=8.6, hauteur=10.0, y=[-22, -10]),
                               points=dict(arrivee=[0.0, -30.0, 0.0], accueil=[0.0, 2.6, SOL], greffier=[2.0, 9.6, SOL], tableau=[-15.0, -4.0, SOL], garde_entree=[9.8, -20.0, 0.0]),
                               assises=dict(banc_est_1=[19.4, -9.0, 2.6], banc_est_2=[19.4, -.6, 2.6], banc_entree=[-8.0, -13.3, 2.6], banc_salle_1=[9.6, -3.4, 2.6], banc_salle_2=[9.6, -7.4, 2.6]),
                               notes="Façade -Y. Porte double de 10 x 14, comptoir à y = 6, plancher à z = 0,5."),
}


def principal():
    """Exporte les modèles demandés et complète le manifeste sans toucher aux autres entrées."""
    src = open(os.path.join(B.ICI, "aureval_portes.py"), encoding="utf-8").read().rstrip()
    assert src.endswith("main()")
    A = {"__name__": "base", "__file__": os.path.join(B.ICI, "aureval_portes.py")}
    exec(compile(src[:-6], "aureval_portes.py", "exec"), A)
    opt, ARGS = A["opt"], A["ARGS"]
    if opt("--planche"):
        import aureval_portes_planches as P
        P.PLANCHES["lot2"], P.PLANCHES["lot2lod"] = planche(P), lointains(P)
        if opt("--planche") == "lot2lod":
            B.APERCU = B.BROUILLON
        return P.composer(opt("--planche"), A["Vue"], opt)
    if opt("--vues") and "--export" not in ARGS:
        return A["vues"]()
    seuls = opt("--only").split(",") if opt("--only") else None
    reg = [r for r in A["REGISTRE"] if r["lot"] == 4]
    assert reg, "aureval_portes_autres.py manquant"
    ent, ens = {}, {}

    def ecrire():
        d = A["O"].lire_manifeste()
        anciens = {x["nom"]: x for x in d["modeles"]}
        for n, e in ent.items():
            if "lod" not in e and anciens.get(n, {}).get("lod"):
                e["lod"] = anciens[n]["lod"]
            anciens[n] = e
        d["modeles"] = [x for x in d["modeles"] if x["nom"] not in ent] + [anciens[r["nom"]] for r in reg if r["nom"] in ent]
        vieux = {x["nom"]: x for x in d["ensembles"]}
        for nom, q in ENSEMBLES.items():
            noms = [*q["parties"], *([q["interieur"]] if q.get("interieur") else []), *[z["vantail"][:-4] for z in q.get("portes", [])], *[z["fichier"][:-4] for z in q.get("mobiles", [])]]
            if not all(p in anciens for p in noms):
                continue
            x = {k: v for k, v in q.items() if k not in ("lointain", "budget_lod")}
            x.update(nom=nom, triangles_total=sum(anciens[p]["triangles"]["total"] for p in noms), lod=ens.get(nom) or vieux.get(nom, {}).get("lod", []))
            vieux[nom] = x
        d["ensembles"] = list(vieux.values())
        with open(os.path.join(B.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
            json.dump(d, f, indent=1, ensure_ascii=False)
    for r in reg:
        if (not seuls or r["nom"] in seuls) and "--lod-seul" not in ARGS:
            ent[r["nom"]] = A["produire"](r)
            ecrire()
    if "--sans-lod" not in ARGS:
        anciens = {x["nom"]: x for x in A["O"].lire_manifeste()["modeles"]}
        for nom, q in ENSEMBLES.items():
            if q.get("lointain") and (not seuls or nom in seuls):
                r = next(r for r in reg if r["nom"] == q["parties"][0])
                t = dict(r["teintes"])
                t.update({k: ((t[k][0] if isinstance(t[k][0], tuple) else t[k]), "Bronze") for k in ("Metal", "Wood", "WoodB", "Fer")})
                coul = dict(anciens[q["parties"][1]]["couleurs_defaut"], **anciens[q["parties"][0]]["couleurs_defaut"])
                ens[nom] = A["lod"](nom, q["lointain"], dict(r, nom=nom, teintes=t), coul, q["budget_lod"])
    ecrire()
    print(f"== {len(ent)} modèles", flush=True)
    if opt("--vues"):
        A["vues"]()


def planche(P):
    def scene(cam, cible, foc, objs, temoins=(), **kw):
        def f(Vue):
            v = Vue()
            v.soir = kw.get("soir", False)
            for o in objs:
                nom, x = o
                if nom.startswith("muraille"):
                    v.ensemble(nom, x, 0)
                else:
                    v.ensemble(nom, x, 0, ouvert=kw.get("ouvert", 1.0), dedans=kw.get("dedans", False))
            for t in temoins:
                v.temoin(*t)
            return v, cam, cible, foc, dict(expo=kw.get("expo", 0.0), lampes=kw.get("lampes", 0))
        return f

    def murs(p):
        return [(p, 0), ("muraille_travee", -88), ("muraille_travee", 88)]
    N, O_, G, BI = "porte_nord", "porte_ouest", "corps_de_garde_aureval", "bureau_inscription"
    return [scene((-80, -230, 20), (0, 0, 64), 28, [(N, 0)], [(0, -40)]),
            scene((0, -360, 80), (0, 0, 52), 35, murs(N), [(4, -44)]),
            scene((30, 100, 100), (-4, 0, 52), 30, [(N, 0)], [(0, -8, 64)]),
            scene((-62, -125, 16), (0, 0, 30), 27, [(O_, 0)], [(-13, -30), (13, -24)]),
            scene((0, -340, 75), (0, 0, 35), 35, murs(O_), [(13, -40)]),
            scene((14, -46, 6), (-6, -10, 24), 17, [(O_, 0)], [(3, -20, .3)], ouvert=0.0),
            scene((-34, -52, 14), (0, 0, 12), 30, [(G, 0)], [(2, -19)]),
            scene((3.5, -1.5, 10), (-15, -5.5, 2.5), 15, [(G, 0)], [(3, -2, .5)], dedans=True, lampes=16, expo=1.0),
            scene((2.5, -9.5, 9), (-2, 8, 3.5), 17, [(G, 0)], [(2, .5, .5)], dedans=True, lampes=16, expo=1.0),
            scene((-44, -76, 20), (0, 0, 20), 32, [(BI, 0)], [(3, -23)]),
            scene((12, -13, 9), (-4, 9, 6), 15, [(BI, 0)], [(2, 0, .5)], dedans=True, lampes=16, expo=1.0),
            scene((9, 2, 9), (-18, -6, 6), 16, [(BI, 0)], [(-12, -2, .5)], dedans=True, lampes=16, expo=1.0)]


def lointains(P):
    def f(nom):
        def g(Vue):
            v = Vue()
            for k in range(3):
                v.ensemble(nom, (k - 1) * 140, 0, lod=k)
            return v, (0, -330, 60), (0, 0, 45), 32, {}
        return g
    return [f("porte_nord"), f("porte_ouest")]


if __name__ == "__main__":
    principal()
