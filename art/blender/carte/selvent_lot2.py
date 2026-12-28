"""Selvent, lot 2 : les huit lieux uniques de priorité 1 (yourte du Serment, auberge, forge, haras, marché, puits, tour, chariot cousu).

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/selvent_lot2.py -- [--only a,b] [--vite]
    sh tools/blender/file4.sh art/blender/carte/selvent_lot2.py -- --planche [--cases 0,3]

Le socle commun (teintes, feutre, cordes, mobilier, export, planche) est dans selvent_lot1.py. Le mât des Rubans n'est pas ici.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import selvent_lot1 as S  # noqa: E402
from selvent_lot1 import (ARGS, B, P, SOL, TAU, Vector, auvent_seuil, baratte, carpettes, coffre_peint, col_mur_rond, col_toit_rond, corde, cordes_toit,  # noqa: E402
                          coussin, etageres, franges, gland, grille, huisserie, lanterne_pendue, lerp, lit_bas, losange, losange_sol, motif, outre, paroi,
                          perches, piquet, plaque_courbe, poele, roue, selle_sur_treteau, table_basse, tenture, toit_rond, treillis, volet_peint, yourte)

S.MODELES.clear()
S.TEINTES.update(Roue=((148, 104, 68), "Roues"), RoueP=((160, 66, 46), "Roues"), Flamme=((255, 140, 50), "Glow"), Braise=((196, 70, 30), "Glow"))
modele = S.modele


def mat(m, x, y, z, r=.45, pomme=True, cle="WoodB", col=True):
    m.cyl(cle, (x, y, -2), (x, y, z), r, r * .65, 8)
    if pomme:
        m.tour("Or", [(r * .5, z - .1), (r * 1.3, z + .4), (.05, z + 1.2)], 8, x, y)
    for h in (1.0, z * .55):
        m.anneau("Trim", (x, y, h), r * 1.02, .09, 10, 3)
    if col:
        m.col((x, y, z / 2), (r * 1.7, r * 1.7, z))


def fanion(m, x, y, z, lg=4.5, h=2.0, cle="Ruban", s=1):
    grille(m, cle, lambda u, v: (x + s * u * lg, y + .5 * math.sin(u * 7) * u, z - h * (1 - v) * (1 - u * .75) - u * .8), 7, 1, .12)


def amarre(m, a, r=.14, avant=1.0):
    """Hauban jusqu'à un piquet au sol : a = attache, avant = point au sol (x, y, angle)."""
    x, y, ang = avant
    corde(m, a, (x, y, .5), r)
    piquet(m, x, y, ang)


def tapis(m, x, y, lx, ly, a=0.0, c1="Brique", c2="Ocre", z=0.0):
    with m.a(x, y, z, a):
        m.bc(c1, 0, 0, .09, lx, ly, .16)
        m.bc(c2, 0, 0, .12, lx - .9, ly - .9, .14)
        m.bc("Indigo", 0, 0, .15, lx - 1.7, ly - 1.7, .14)
        losange_sol(m, "Ecru", 0, 0, .22, min(lx, ly) * .28, min(lx, ly) * .34, 0)
        for s in (-1, 1):
            for i in range(int(ly / .7) if not m.lod else 0):
                m.bc("Ecru", s * (lx / 2 + .25), -ly / 2 + .45 + i * .7, .04, .5, .16, .08)


def jarre(m, x, y, z=0.0, e=1.0, cle="Cuivre", col=True):
    m.tour(cle, [(.45 * e, 0), (.95 * e, .8 * e), (.85 * e, 1.8 * e), (.4 * e, 2.4 * e), (.55 * e, 2.65 * e), (.05, 2.7 * e)], 10, x, y, z)
    m.anneau("Trim", (x, y, z + 1.2 * e), .95 * e, .05, 10, 3)
    if col:
        m.col((x, y, z + 1.3 * e), (1.7 * e, 1.7 * e, 2.6 * e))


def ballot(m, x, y, z, cle, t=(2.6, 1.8, 1.6), a=0.0, col=True):
    with m.a(x, y, z, a):
        m.biseau(cle, (0, 0, t[2] / 2), t, .5)
        for dx in (-t[0] * .22, t[0] * .22):
            m.bc("Corde", dx, 0, t[2] / 2, .14, t[1] + .08, t[2] + .08)
        if col:
            m.col((0, 0, t[2] / 2), t)


def rouleaux(m, x, y, z, n, lg=4.0, a=0.0, cles=("Brique", "Indigo", "Ecru", "Vert", "Ocre")):
    with m.a(x, y, z, a):
        k = 0
        for rang, nb in enumerate(range(n, max(0, n - 3), -1)):
            for i in range(nb):
                m.cyl(cles[k % len(cles)], (-lg / 2, (i - (nb - 1) / 2) * 1.05, .52 + rang * .9), (lg / 2, (i - (nb - 1) / 2) * 1.05, .52 + rang * .9), .52, n=9)
                k += 1
        m.col((0, 0, 1.2), (lg, n * 1.05, 2.4))


# ================================================================================================ 1. yourte du Serment
SR, SZW = 33.6, 17.0
SW, SH = 12.0, 12.6
SDEMI = math.degrees(math.asin((SW / 2 + .75) / SR))
SY = -SR * math.cos(math.radians(SDEMI)) - .1
SPROFIL = [(35.2, 16.3), (28.0, 25.0), (18.0, 34.0), (7.0, 41.8)]


def serment_dedans(m):
    R, zw = SR, SZW
    carpettes(m, 21.8, cles=("Indigo", "Ocre", "Brique", "Ecru"))
    treillis(m, R - .55, zw, SDEMI, n=56)
    for i in range(100):                                   # cent perches
        a = -90 + 3.6 * (i + .5)
        m.tube("Peint" if i % 2 else "PeintO", [P(R - .3, a, zw - .2)] + [P(q - .1, a, z - .6) for q, z in SPROFIL[1:]], .2, 3)
    m.anneau("PeintB", (0, 0, 40.7), 7.1, .6, 40, 5)
    for i in range(16):
        a = i * 22.5
        m.poutre("PeintO", P(7.1, a, 40.8), P(0, a, 42.6), .45)
    # gradins de tapis : trois degrés de 1,2 ; ouverts devant la porte et derrière le siège
    for k, (r0, r1) in enumerate(((22.0, 25.5), (25.5, 29.0), (29.0, 32.6))):
        z1 = SOL + 1.2 * (k + 1)
        for a0, a1 in ((-62, 62), (118, 242)):
            n = 9
            m.anneau_plat("Wood", r0, r1, SOL, z1 - .15, a0, a1, n=n)
            m.col_anneau(r0, r1, SOL, z1, a0, a1, pas=12)
            for i in range(n):
                b0, b1 = lerp(a0, a1, i / n), lerp(a0, a1, (i + 1) / n)
                m.anneau_plat(("Brique", "Indigo", "Vert", "Prune")[(i + k) % 4], r0 + .25, r1 - .15, z1 - .18, z1, b0 + .5, b1 - .5, n=1)
                if not m.lod:
                    losange(m, "PeintE" if i % 2 else "PeintO", r0 - .1, (b0 + b1) / 2, z1 - .7, 1.2, .8, ep=.14)
    for k, a in enumerate(range(-52, 53, 13)):
        for s in (0, 180):
            x, y, _ = P(23.6 + 3.5 * (k % 3), a + s, 0)
            coussin(m, x, y, SOL + 1.2 * (k % 3 + 1) - .1, ("Ocre", "Vert", "Prune", "Brique")[k % 4], .9)
    # foyer central
    for i in range(16):
        x, y, _ = P(3.6, i * 22.5, 0)
        m.pierre("Stone" if i % 2 else "StoneC", (x, y, SOL + .45), (1.5, 1.2, 1.0), i * 22.5)
    m.feu(0, 0, SOL, 1.9)
    m.col((0, 0, SOL + .8), (8.0, 8.0, 1.6))
    for i in range(3):
        x, y, _ = P(4.0, i * 120 + 90, 0)
        m.poutre("Trim", (x, y, SOL), (0, 0, 7.6), .3)
    corde(m, (0, 0, 7.6), (0, 0, 5.4), .07, cle="Trim")
    m.tour("Cuivre", [(.3, 0), (1.5, .6), (1.7, 1.6), (1.3, 2.2), (1.45, 2.4), (.05, 2.45)], 12, 0, 0, 3.2)
    # huit piliers peints et leur couronne de poutres
    for i in range(8):
        a = 22.5 + 45 * i
        x, y, _ = P(15.5, a, 0)
        S.pilier_peint(m, x, y, SOL, 33.6)
        x2, y2, _ = P(15.5, a + 45, 0)
        m.poutre("Peint", (x, y, 33.3), (x2, y2, 33.3), .7, .8)
        lanterne_pendue(m, *P(12.0, a, 13.0), 38.0, 1.6)
        corde(m, P(12.0, a, 38.0), P(15.5, a, 33.6), .06, cle="Trim")
        for k in range(3):
            gland(m, (x * .93 + (k - 1) * .5, y * .93, 31.8), 5.0 - abs(k - 1), ("Ruban", "Ocre", "Bleu")[(i + k) % 3], .35)
    # estrade du serment : siège, corne sur son socle, coffres, bannières
    m.anneau_plat("Wood", 22.0, 32.4, SOL, SOL + 1.2, 66, 114, n=6, jeu=.2, col=True)
    m.anneau_plat("Wood", 20.6, 22.0, SOL, SOL + .6, 72, 108, n=4, col=True)
    m.anneau_plat("Brique", 23.0, 31.6, SOL + 1.1, SOL + 1.34, 70, 110, n=5)
    z = SOL + 1.34
    with m.a(0, 28.6, z):
        m.biseau("Peint", (0, 0, 1.0), (6.0, 3.0, 2.0), .2), m.biseau("Peint", (0, 1.5, 5.0), (6.0, .6, 6.4), .2)
        for k, c in ((1.0, "PeintO"), (.7, "PeintB"), (.4, "PeintE")):
            y = 1.08 - (1 - k) * .25
            m.toile(c, [(0, y, 5.2 - 2.7 * k), (2.6 * k, y, 5.2), (0, y, 5.2 + 2.7 * k), (-2.6 * k, y, 5.2)], [(0, 1, 2, 3)], .14)
        for s in (-1, 1):
            m.biseau("PeintO", (s * 3.3, 0, 2.6), (.7, 3.2, .5), .12), m.bx("Peint", s * 3.3 - .25, -1.5, 0, .5, .5, 2.6)
            m.tour("Or", [(.4, 0), (.55, .5), (.1, 1.1)], 8, s * 2.7, 1.5, 8.2)
        m.biseau("Ecru", (0, -.1, 2.2), (5.0, 2.6, .5), .25)
        m.col((0, 0, 1.3), (7.2, 3.2, 2.6)), m.col((0, 1.5, 5.0), (6.0, .6, 6.4))
    with m.a(0, 23.6, z):
        m.biseau("Wood", (0, 0, .9), (3.0, 1.6, 1.8), .15), m.biseau("PeintO", (0, 0, 1.9), (3.4, 2.0, .3), .1)
        m.tube("Os", [(-1.6, 0, 2.5), (-.6, 0, 2.4), (.5, 0, 2.55), (1.3, 0, 3.0), (1.7, 0, 3.7)], .34, 7)
        for x, y in ((-1.3, 2.5), (.4, 2.52)):
            m.anneau("Or", (x, 0, y), .38, .09, 10, 4, "X")
        m.col((0, 0, 1.2), (3.4, 2.0, 2.4))
    for s in (-1, 1):
        coffre_peint(m, s * 7.6, 27.6, z, -s * 16, 5.0, 2.8, 2.2, "PeintB" if s > 0 else "Peint", 1 + s)
    for i, a in enumerate((78, 90, 102)):
        tenture(m, R - .9, a, 7.0 if i != 1 else 8.0, 5.6, 7.4, ("Brique", "Indigo", "Brique")[i], ("Ocre", "Ecru"), 0 if i == 1 else 1)
    for i, a in enumerate((-60, -36, -12, 12, 36, 60, 120, 144, 168, 192, 216, 240)):
        tenture(m, R - .9, a, 6.0, 7.0, 8.0, ("Brique", "Vert", "Indigo", "Prune")[i % 4], (("Ecru", "Ocre")[i % 2], "Brique"), i % 3)
    m.point("khane", 0, 25.4, z), m.point("conteur", 6.0, -6.0, SOL), m.point("gradin", -23.6, 0, SOL + 1.2), m.point("feu", 0, 0, 2)


@modele("yourte_du_serment", "salle_du_clan", "Grande salle du clan : cent perches, anneau de fumée de 14 studs, gradins de tapis, porte à deux battants. Visitable.",
        dedans=serment_dedans, portes=[("porte", 0, SY, SOL, SW, SH, "bois2", "Peint")], maison=False, maxi=30000, pieces=dict(Corde="Corde", Crin="Corde"))
def serment(m):
    R, zw, demi, y = SR, SZW, SDEMI, SY
    paroi(m, R, SOL - .1, zw, "Feutre", demi, zd=SOL + SH + .6, n=80, bombe=.3)
    toit_rond(m, SPROFIL, "Feutre", n=100, nervures=50, ep=.45, creux=.3)
    n = 80 if not m.lod else 24
    grille(m, "Bande", lambda u, v: P(35.4 - .4 * v, -90 + 360 * u, 15.1 + v * 1.4), n, 1, .25, True)
    franges(m, 35.45, 15.05, 2.7, 1.3, ("Bleu", "Ecru", "Ocre"), a0=-90 + demi + 3, a1=270 - demi - 3)
    a0, a1 = -90 + demi + 1, 270 - demi - 1
    for z0, hh, genre, c, fond in ((5.0, 3.0, "losanges", "Indigo", "Bande"), (11.6, 1.8, "peignes", "Ecru", "Bande"), (1.4, 1.1, "chevrons", "Ecru", "Brique")):
        grille(m, fond, lambda u, v: P(R + .5, lerp(a0, a1, u), z0 + v * hh), n, 1, .18)
        motif(m, R + .66, a0 + 1, a1 - 1, z0 + hh / 2, hh * .85, genre, c)
    for z in (3.6, 9.6, 14.4):
        if m.lod < 2:
            m.tube("Corde", [P(R + .55, lerp(a0, a1, i / 80), z) for i in range(81)], .18, 4)
    cordes_toit(m, SPROFIL, 20, r=.16)
    # second bandeau au milieu du toit
    r0, r1 = S.rayon_toit(SPROFIL, 26.0), S.rayon_toit(SPROFIL, 28.4)
    grille(m, "Bande", lambda u, v: P(lerp(r0, r1, v) + .4, -90 + 360 * u, 26.0 + 2.4 * v + .25), n, 1, .16, True)
    for i in range(36 if not m.lod else 0):
        a = i * 10 + 5
        m.toile("Indigo", [P(S.rayon_toit(SPROFIL, z) + .62, a + d, z + .25) for z, d in ((26.2, 0), (27.2, 2.2), (28.2, 0), (27.2, -2.2))], [(0, 1, 2, 3)], .12)
    # anneau de fumée, calotte de feutre close, pommeau et crins
    m.anneau("Wood", (0, 0, 41.85), 7.2, .5, 32, 5)
    m.tour("FeutreB", [(7.8, 41.8), (5.4, 43.1), (2.6, 44.0), (.3, 44.4), (.02, 44.45)], 32 if not m.lod else 12)
    franges(m, 7.75, 41.85, 1.7, .8, ("Crin",))
    for i in range(8):
        a = i * 45 + 22.5
        m.tube("PeintO", [P(7.9, a, 41.95), P(5.5, a, 43.25), P(2.6, a, 44.15), P(0, a, 44.7)], .2, 4)
    m.tour("Or", [(.3, 44.4), (.9, 45.0), (.15, 45.8), (.02, 46.0)], 10)
    k = 56 if not m.lod else 20
    m.tour("Sol", [(R + .25, SOL - .45), (R + .35, SOL - .05), (R + .1, SOL)], k)
    m.tour("Wood", [(R - .6, -3), (R - .6, SOL - .4)], k)
    for i in range(k):
        a = i * 360 / k
        m.poutre("Wood", P(R + .05, a, -3.0), P(R + .1, a, SOL - .35), TAU * R / k * .8, .4, haut=(math.cos(math.radians(a)), math.sin(math.radians(a)), 0))
    m.col_disque(R + .2, -3, SOL)
    col_mur_rond(m, R, SOL, zw, demi, n=40, ep=.9)
    col_toit_rond(m, SPROFIL, n=20)
    for i in range(20):                                     # haubans et piquets
        a = -90 + 18 * i + 9
        x, yy, _ = P(36.6, a, 0)
        corde(m, P(35.3, a, zw - 1.2), (x, yy, .5), .16), piquet(m, x, yy, a)
    huisserie(m, y, SW, SOL, SH, prof=1.4)
    grille(m, "Feutre", lambda u, v: (-SW / 2 - 1.5 + u * (SW + 3), y - .1, SOL + SH + 1.0 + v * 3.4 * math.sin(math.pi * u) ** .5), 10, 2, .3)
    for k_, c in ((1.0, "Bande"), (.66, "Indigo"), (.34, "Ecru")):
        yy = y - .35 - (1 - k_) * .3
        m.toile(c, [(0, yy, 15.0 - 1.6 * k_), (3.0 * k_, yy, 15.0), (0, yy, 15.0 + 1.6 * k_), (-3.0 * k_, yy, 15.0)], [(0, 1, 2, 3)], .15)
    for s in (-1, 1):                                        # deux mâts d'honneur
        x = s * 11.0
        mat(m, x, -35.6, 27.0, .55)
        for i in range(14):
            a = i * 360 / 14
            m.tube("Crin", [(x + .5 * math.cos(math.radians(a)), -35.6 + .5 * math.sin(math.radians(a)), 26.6), (x + 1.4 * math.cos(math.radians(a)), -35.6 + 1.0 * math.sin(math.radians(a)), 25.4), (x + 1.5 * math.cos(math.radians(a)), -35.6 + 1.1 * math.sin(math.radians(a)), 22.8)], .14, 3)
        grille(m, "Bande", lambda u, v, s=s, x=x: (x + s * (.5 + 3.0 * u), -35.6 + .4 * math.sin(u * 5), 9.0 + v * 11.0 + (1 - v) * u * 1.6), 5, 3, .18)
        for k_ in range(3):
            zz = 11.5 + k_ * 3.2
            m.toile("Ecru" if k_ != 1 else "Indigo", [(x + s * 1.9, -35.95, zz - 1.0), (x + s * 2.8, -35.95, zz), (x + s * 1.9, -35.95, zz + 1.0), (x + s * 1.0, -35.95, zz)], [(0, 1, 2, 3)], .2)
    m.bc("Brique", 0, y - 1.3, SOL + .06, 11.0, 2.0, .1)
    m.col_rampe((0, -37.0, 0), (0, y, SOL), SW, .5)
    m.point("enseigne", 0, -36, 20), m.point("fumee", 0, 0, 46.2), m.point("garde", 8.0, -36, 0)


# ================================================================================================ chariots d'auberge et de marché
def petit_chariot(m, cle="Peint", bande="Bande", toit="Feutre", ouvert=True):
    """Chariot garé, long de 13 (X local), ouvert vers -Y local (la cour)."""
    for x in (-4.4, 4.4):
        for y in (-3.3, 3.3):
            roue(m, x, y, 2.3, .55, 8, 12, "Roue", "RoueP")
        m.cyl("Trim", (x, -3.7, 2.3), (x, 3.7, 2.3), .2, n=7)
    m.biseau("Wood", (0, 0, 3.1), (13.2, 6.0, .7), .12)
    n = 10 if not m.lod else 2
    for i in range(n):
        x = -6.4 + (i + .5) * 12.8 / n
        m.bc("WoodB", x, 2.7, 6.3, 12.8 / n - .06, .3 + .04 * (i % 2), 5.7)
    for s in (-1, 1):
        m.bc("WoodB", s * 6.3, 0, 6.3, .3, 5.6, 5.7)
        for y in (-2.9, 2.9):
            m.biseau(cle, (s * 6.35, y, 6.3), (.55, .55, 6.0), .1)
    m.biseau(cle, (0, -2.9, 9.1), (12.9, .5, .55), .1)
    if ouvert:                                              # comptoir et abattant
        m.biseau("WoodB", (0, -3.3, 4.8), (12.2, 1.6, .35), .08)
        for x in (-4.0, 0, 4.0):
            m.bc("PeintB" if x == 0 else cle, x, -2.9, 4.0, 3.6, .2, 1.3), losange(m, "PeintE", 3.05, -90, 4.0, 1.4, .9, cx=x, ep=.1)
    else:
        for i in range(n):
            m.bc("WoodB", -6.4 + (i + .5) * 12.8 / n, -2.7, 6.3, 12.8 / n - .06, .3, 5.7)

    def arc(u, x, e=0.0):
        a = math.pi * (1 - u)
        return (x, (3.5 + e) * math.cos(a), 9.1 + (3.2 + e) * max(0, math.sin(a)) ** .85)
    nu = 12 if not m.lod else 6
    grille(m, toit, lambda u, v: arc(u, -7.0 + 14.0 * v), nu, 1, .35)
    for x in (-7.0, -2.4, 2.4, 7.0):
        m.tube("Wood", [arc(i / 10, x, .2) for i in range(11)], .2, 4)
    for x in (-4.7, 4.7):
        grille(m, bande, lambda u, v: arc(u, x - .6 + 1.2 * v, .12), nu, 1, .14)
    for s in (-1, 1):
        grille(m, "FeutreB", lambda u, v: (s * 6.55, arc(u if s > 0 else 1 - u, 0)[1], lerp(8.9, arc(u, 0)[2], v)), nu, 1, .28)
    for i in range(14 if not m.lod else 0):
        gland(m, (-6.6 + i * 1.015, -3.75, 9.05), .6, ("Ocre", "Bleu", "Ecru")[i % 3], .15)
    m.col((0, 2.7, 6.2), (13.0, .5, 6.0)), m.col((0, -3.2, 3.9), (13.0, 2.0, 2.2)), m.col((0, 0, 10.8), (14.0, 6.6, 2.4))
    for s in (-1, 1):
        m.col((s * 6.3, 0, 6.2), (.5, 5.8, 6.0)), m.col((s * 4.4, 0, 1.9), (4.8, 7.6, 3.8))


# ================================================================================================ 2. auberge des Essieux
@modele("auberge_des_essieux", "auberge", "Cinq chariots en demi-cercle sous une seule toile, feu au milieu, tables, tableau des contrats. Ouverte sur le devant.",
        maison=False, ouvert=True, maxi=30000, pieces=dict(Cuivre="Fer", Or="Fer", WoodB="Roues"))
def auberge(m):
    for i, a in enumerate((2, 47, 90, 133, 178)):
        x, y = 26.0 * math.cos(math.radians(a)), -2 + 21.0 * math.sin(math.radians(a))
        rz = math.degrees(math.atan2(y + 2, x * .75)) - 90
        with m.a(x, y, 0, rz):
            petit_chariot(m, ("Peint", "PeintB", "PeintO", "PeintB", "Peint")[i], toit=("Feutre", "FeutreB", "Feutre", "FeutreB", "Feutre")[i])
            if i % 2 == 0:                                   # étagères et cruches dans le chariot
                for z in (5.8, 7.4):
                    m.bx("Wood", -5.8, 1.7, z, 11.6, .9, .2)
                    for k in range(3):
                        m.cruche(-4.2 + k * 4.2, 2.1, z + .2, .8, "Cuivre" if (k + i) % 2 else "PeintE")
                m.miche(-3, -3.3, 5.0, .5), m.miche(-2, -3.5, 5.0, .42), m.cruche(1.5, -3.3, 5.0), m.chope(3.0, -3.4, 5.0)
            else:
                lit_bas(m, 0, .8, 3.45, 180 if i > 2 else 0, 8.6, 3.0, "Brique" if i < 2 else "Indigo", "Ocre")
    # la toile unique : mât central, bord ondulé porté par les chariots et deux perches devant
    n = {0: 48, 1: 30, 2: 12}[m.lod]

    def bord(a):
        s = math.sin(math.radians(a))
        x, y = 29.0 * math.cos(math.radians(a)), -1 + (22.5 if s > 0 else 19.0) * s
        z = 12.9 + 2.2 * max(0, -s) + 1.6 * abs(math.sin(math.radians(a * 4))) ** 2
        return Vector((x, y, z))

    def toile(u, v, e=0.0):
        a = -90 + 360 * u
        b, c = bord(a), Vector((0, 0, 30.5))
        p = b.lerp(c, v)
        p.z -= (3.2 + 1.2 * math.cos(math.radians(a * 8))) * math.sin(math.pi * v)
        return (p.x, p.y, p.z + e)
    grille(m, "Feutre", toile, n, 6, .34, True)
    grille(m, "Bande", lambda u, v: toile(u, .02 + .08 * v, .3), n, 1, .14, True)
    grille(m, "Indigo", lambda u, v: toile(u, .42 + .06 * v, .28), n, 2, .14, True)
    grille(m, "Bande", lambda u, v: toile(u, .5 + .05 * v, .28), n, 1, .14, True)
    for i in range(32 if not m.lod else 0):
        p = bord(-90 + i * 11.25)
        gland(m, (p.x, p.y, p.z - .15), 1.3, ("Ruban", "Ecru", "Bleu", "Ocre")[i % 4], .2)
    mat(m, 0, 4.0, 30.0, .6, False, col=False), m.col((0, 4.0, 14), (1.1, 1.1, 28))
    m.tour("FeutreB", [(2.4, 29.4), (1.2, 31.0), (.2, 31.9), (.02, 32.0)], 12, 0, 0)
    m.cyl("WoodB", (0, 0, 29.0), (0, 0, 33.8), .25, n=6), fanion(m, 0, 0, 33.8, 5.0, 2.0)
    m.poutre("WoodB", (0, 4, 29.5), (0, 0, 30.0), .4)
    for a in (-90 - 38, -90 + 38):                           # perches de devant
        p = bord(a)
        mat(m, p.x, p.y, p.z, .4)
        amarre(m, p, .14, (p.x * 1.18, p.y - 4.0, -90))
    for a in (20, 70, 110, 160, -20, 200):
        p = bord(a)
        x, y = p.x * 1.12, min(23.6, max(-23, -1 + (p.y + 1) * 1.14))
        amarre(m, p, .12, (max(-32.6, min(32.6, x)), y, a))
    # feu central, marmite, bancs, tables basses
    for i in range(14):
        x, y, _ = P(3.0, i * 360 / 14, 0, 0, -3)
        m.pierre("Stone" if i % 2 else "StoneB", (x, y, .35), (1.3, 1.0, .9), i * 25)
    m.feu(0, -3, 0, 1.6)
    for s in (-1, 1):
        m.poutre("Trim", (s * 3.4, -3, 0), (s * 3.0, -3, 5.4), .25)
    m.poutre("Trim", (-3.2, -3, 5.2), (3.2, -3, 5.2), .2)
    corde(m, (0, -3, 5.2), (0, -3, 4.0), .06, cle="Trim"), m.marmite(0, -3, 2.9, 1.1)
    m.col((0, -3, 1.0), (6.6, 6.6, 2.0))
    for a in (20, 80, 150, 210, 330):
        x, y, _ = P(7.6, a, 0, 0, -3)
        with m.a(x, y, 0, a + 90):
            m.biseau("WoodB", (0, 0, 1.5), (5.4, 1.5, .4), .1)
            for s in (-2.0, 2.0):
                m.bx("Wood", s - .3, -.55, 0, .6, 1.1, 1.35, .04)
            m.biseau(("Brique", "Indigo", "Vert", "Prune", "Ocre")[a % 5], (0, 0, 1.78), (4.8, 1.3, .2), .08), m.col((0, 0, .9), (5.4, 1.5, 1.8))
    for x, y in ((-13.5, 2.0), (13.5, 3.0), (-9.5, 11.0)):
        tapis(m, x, y, 8.0, 7.0, x, "Brique", "Ocre")
        table_basse(m, x, y, .2, 2.0, 1.5)
        for i in range(4):
            px, py, _ = P(3.2, i * 90 + 30, 0, x, y)
            coussin(m, px, py, .2, ("Ocre", "Vert", "Prune", "Indigo")[i], .9)
    # tonneaux, ballots, jarres
    for x, y in ((9.0, 12.0), (11.0, 11.2), (10.0, 13.6)):
        m.tonneau(x, y, 0)
    ballot(m, 21.0, -11.0, 0, "Brun", a=25), ballot(m, 22.6, -9.2, 0, "Ecru", a=-10), ballot(m, 21.4, -10.2, 1.6, "Brique", a=5, col=False)
    for x, y in ((-21.5, -10.5), (-23.0, -8.6)):
        jarre(m, x, y)
    # tableau des contrats : panneau couvert de feuillets vierges, à l'entrée
    with m.a(-10.5, -19.0, 0, -8):
        for x in (-3.6, 3.6):
            m.bx("Wood", x - .3, -.3, -1, .6, .6, 8.6, .04)
        for i in range(6):
            m.bc("WoodB", 0, 0, 2.6 + i * .8, 6.8, .3, .76)
        m.bc("Peint", 0, 0, 7.45, 8.2, .8, .4), m.bc("Peint", 0, 0, 2.0, 7.4, .5, .3)
        for i, (x, z) in enumerate(((-2.3, 5.6), (-.5, 5.9), (1.5, 5.4), (2.6, 3.6), (-1.6, 3.7), (.6, 3.5))):
            m.bc("Papier", x, -.22, z, 1.3 + .2 * (i % 2), .08, 1.6 - .2 * (i % 3), 0)
            m.bc("Ruban" if i % 2 else "Etain", x, -.3, z + .6, .22, .1, .22)
        m.col((0, 0, 3.6), (8.0, .8, 7.6))
    for x in (-19.0, 19.0):
        lanterne_pendue(m, x, -6.0, 8.6, 12.6, 1.6)
    lanterne_pendue(m, -7.0, 8.0, 12.0, 19.0, 1.6), lanterne_pendue(m, 8.0, 7.0, 12.0, 19.0, 1.6)
    m.point("aubergiste", 0, 14.0, 0), m.point("contrats", -10.5, -21.0, 0), m.point("client", -13.5, -4.0, 0), m.point("fumee", 0, -3, 8), m.point("entree", 0, -24, 0)


# ================================================================================================ 3. forge de la Khane
def voile_de_vent(m, x, y, zt, larg, rz, cle, cle2):
    """Grande voile gonflée entre un mât et sa bôme, lacée."""
    with m.a(x, y, 0, rz):
        mat(m, 0, 0, zt, .65)
        m.poutre("WoodB", (0, 0, 16.0), (larg, 0, 14.0), .5)
        m.poutre("WoodB", (0, 0, zt - 3.0), (larg * .45, 0, zt - 6.0), .4)

        def f(u, v):
            z0, z1 = lerp(16.4, 14.4, u), lerp(zt - 3.0, 17.0, u ** 1.3)
            return (.5 + u * (larg - .5), -3.2 * math.sin(math.pi * u) * math.sin(math.pi * (v * .8 + .1)), lerp(z0, z1, v))
        nu = 12 if not m.lod else 6
        grille(m, cle, f, nu, 6 if not m.lod else 2, .3)
        for v0 in (.22, .56):
            grille(m, cle2, lambda u, v: tuple(Vector(f(u, v0 + .1 * v)) + Vector((0, -.22, 0))), nu, 1, .14)
        for i in range(12 if not m.lod else 0):
            p = f(0, i / 11)
            m.anneau("Corde", (0, 0, p[2]), .75, .1, 8, 3)
        corde(m, (0, 0, zt), (larg, 0, 14.0), .1), corde(m, (larg, 0, 14.0), (larg * .9, -2.0, .5), .12)
        piquet(m, larg * .9, -2.0, -90)


@modele("forge_de_la_khane", "forge", "Forge ouverte : mur courbe de pierre et de peaux dos au vent, trois grandes voiles, enclume sur un essieu ; la yourte du maître à côté.",
        maison=False, ouvert=True, maxi=30000, portes=[("porte_maitre", 16.2, -2 - 7.0 * math.cos(math.asin(3.75 / 7.0)) - .1, SOL, 6.0, 9.0, "feutre", "PeauxB")])
def forge(m):
    cx, cy, R = -5.0, -2.0, 17.0
    # mur : trois assises de pierre sèche, puis peaux lacées sur perches
    k = 26 if not m.lod else 10
    for rang, z in enumerate((-.6, 1.4, 3.3, 5.1)):
        for i in range(k):
            a = 18 + 144 * (i + .5 + .5 * (rang % 2)) / (k + .5)
            h = 2.3 if rang == 0 else 1.9
            with m.a(*P(R, a, z + h / 2 - .1, cx, cy), a + 90):
                m.pierre(("Stone", "StoneB", "StoneC")[(i + rang) % 3], (0, 0, 0), (TAU * R * 144 / 360 / k * 1.02, 1.9 - rang * .12, h), 0, .05)
    for i in range(9):
        a0, a1 = 18 + i * 16, 18 + (i + 1) * 16
        h = 13.0 + 1.6 * math.sin(math.pi * (i + .5) / 9) - .5 * (i % 2)
        plaque_courbe(m, ("Peaux", "PeauxB", "FeutreV")[i % 3], R - .1 + .15 * (i % 2), a0 + .4, a1 - .4, 5.8, h, .34, cx, cy, 3)
        for kk in range(7 if not m.lod else 0):
            z = 6.4 + kk * 1.0
            corde(m, P(R - .5, a0 - .8, z, cx, cy), P(R - .5, a0 + .8, z + .4, cx, cy), .08, cle="Crin", k=3)
    for i in range(10):
        a = 18 + i * 16
        m.cyl("Wood", P(R + .35, a, -2, cx, cy), P(R + .35, a, 15.2, cx, cy), .38, .24, 7)
    m.tube("Wood", [P(R + .35, 18 + 144 * i / 18, 12.4, cx, cy) for i in range(19)], .3, 5)
    for i in range(12):
        a = 18 + 144 * (i + .5) / 12
        m.col(P(R, a, 6.5, cx, cy), (TAU * R * .4 / 12 + .2, 1.9, 13.0), a + 90)
    voile_de_vent(m, -22.5, 12.0, 41.0, 14.5, 12, "Feutre", "Bande")
    voile_de_vent(m, -7.5, 17.6, 42.8, 13.0, 2, "FeutreB", "Brique")
    voile_de_vent(m, 7.5, 15.4, 36.0, 12.0, -18, "Feutre", "Indigo")
    for x, y, zt in ((-22.5, 12.0, 41.0), (-7.5, 17.6, 42.8), (7.5, 15.4, 36.0)):
        fanion(m, x, y, zt + 1.0, 4.0, 1.4)
    # le foyer : massif de pierre, braises, hotte de fer et cheminée
    with m.a(-6.0, 7.6):
        m.biseau("StoneC", (0, 0, 1.4), (7.4, 5.0, 2.8), .3), m.biseau("StoneB", (0, 0, 3.0), (8.0, 5.6, .5), .14)
        for i in range(22):
            m.pierre("Glow" if i % 2 else "Charbon", (m.u(-2.4, 2.4), m.u(-1.5, 1.5), 3.4), (.8, .7, .55), m.u(0, 90))
        for i in range(5):
            m.flamme(m.u(-1.4, 1.4), m.u(-.8, .8), 3.5, m.u(1.2, 2.2), .35)
        m.hexa("Trim", [(-3.6, -2.4, 7.2), (3.6, -2.4, 7.2), (3.6, 2.6, 7.2), (-3.6, 2.6, 7.2)], [(-1.0, -.2, 10.6), (1.0, -.2, 10.6), (1.0, 1.8, 10.6), (-1.0, 1.8, 10.6)])
        m.cyl("Trim", (0, .8, 10.4), (0, .8, 18.0), .9, .75, 10)
        for z in (12.5, 15.0, 17.6):
            m.anneau("Etain", (0, .8, z), .92, .14, 10, 3)
        for s in (-1, 1):
            m.cyl("Trim", (s * 3.4, 2.4, 3.2), (s * 3.4, 2.4, 7.3), .2, n=6)
        m.col((0, 0, 1.7), (8.0, 5.6, 3.4)), m.col((0, .8, 10), (7.2, 5.0, 2.0))
        m.lumiere(0, -1.5, 5.6, 34, 2.4, (255, 130, 50))
        m.point("foyer", 0, -5.0, 0)
    with m.a(-13.6, 6.0, 0, 18):                             # soufflet double
        for s in (-.9, .9):
            m.hexa("Wood", [(-2.2, s - .15, 1.6), (2.2, s - .8, 1.6), (2.2, s + .8, 1.6), (-2.2, s + .15, 1.6)], [(-2.2, s - .15, 1.9), (2.2, s - .8, 1.9), (2.2, s + .8, 1.9), (-2.2, s + .15, 1.9)])
            m.hexa("Cuir", [(-2.0, s - .1, 1.9), (2.0, s - .65, 1.9), (2.0, s + .65, 1.9), (-2.0, s + .1, 1.9)], [(-2.0, s - .1, 2.0), (2.0, s - .65, 3.2), (2.0, s + .65, 3.2), (-2.0, s + .1, 2.0)])
            m.poutre("WoodB", (-2.2, s, 2.1), (3.2, s, 3.5), .22), m.cyl("Trim", (-2.2, s, 1.75), (-4.0, 0, 2.6), .18, n=6)
        for x in (-1.8, 1.8):
            m.bx("Wood", x - .2, -1.6, 0, .4, 3.2, 1.6)
        m.col((0, 0, 1.6), (4.6, 3.6, 3.2))
    # l'enclume sur son essieu : deux roues, billot, chaînes
    with m.a(-3.0, -2.6, 0, -8):
        for s in (-1, 1):
            with m.a(s * 2.6, 0, 0, 90):
                roue(m, 0, 0, 1.9, .55, 8)
        m.cyl("Trim", (-3.3, 0, 1.9), (3.3, 0, 1.9), .28, n=10)
        m.biseau("Wood", (0, 0, 1.9), (2.6, 2.0, 1.5), .2)
        for x in (-1.0, 1.0):
            m.bc("Trim", x, 0, 1.9, .2, 2.1, 1.6)
        m.hexa("Etain", [(-.9, -.6, 2.65), (.9, -.6, 2.65), (.9, .6, 2.65), (-.9, .6, 2.65)], [(-.5, -.4, 3.2), (.5, -.4, 3.2), (.5, .4, 3.2), (-.5, .4, 3.2)])
        m.biseau("Etain", (-.1, 0, 3.6), (2.6, 1.2, .8), .12)
        m.hexa("Etain", [(1.2, -.5, 3.3), (3.0, -.06, 3.7), (3.0, .06, 3.7), (1.2, .5, 3.3)], [(1.2, -.5, 4.0), (3.0, -.06, 3.88), (3.0, .06, 3.88), (1.2, .5, 4.0)])
        m.bc("Glow", -.4, 0, 4.1, 1.7, .26, .16, 16)
        m.poutre("WoodB", (-1.4, -.4, 4.1), (.2, -.9, 4.2), .16), m.bc("Trim", .35, -.95, 4.25, .7, .35, .4, 18)
        m.col((0, 0, 2.0), (6.0, 3.8, 4.0))
        m.point("forgeron", 0, -4.0, 0)
    # bac de trempe, râtelier d'armes, établi, lingots
    with m.a(3.6, 3.0, 0, -20):
        for s in (-1, 1):
            m.biseau("Wood", (0, s * 1.1, 1.0), (4.0, .35, 2.0), .08), m.biseau("Wood", (s * 1.9, 0, 1.0), (.35, 2.0, 2.0), .08)
        m.bc("Indigo", 0, 0, 1.5, 3.6, 1.9, .2)
        for x in (-1.4, 1.4):
            m.bc("Trim", x, 0, 1.0, .22, 2.65, 2.1)
        m.col((0, 0, 1.0), (4.2, 2.6, 2.0))
    with m.a(-18.0, -2.0, 0, 90):
        for x in (-4, 4):
            m.bx("Wood", x - .25, -.25, -1, .5, .5, 8.4, .04)
        for z in (3.0, 6.8):
            m.poutre("WoodB", (-4.3, 0, z), (4.3, 0, z), .3)
        for i in range(8):
            x = -3.4 + i * .97
            m.poutre("WoodB", (x, -.4, .1), (x, -.1, 7.8 - (i % 3) * .5), .18)
            zt = 7.8 - (i % 3) * .5
            if i % 2:
                m.hexa("Etain", [(x - .35, -.16, zt), (x + .35, -.16, zt), (x + .35, -.04, zt), (x - .35, -.04, zt)], [(x - .02, -.12, zt + 1.3), (x + .02, -.12, zt + 1.3), (x + .02, -.08, zt + 1.3), (x - .02, -.08, zt + 1.3)])
            else:
                m.anneau("Trim", (x, -.1, zt + .4), .45, .14, 10, 4, "Y")
        m.col((0, 0, 4), (8.6, 1.0, 8.0))
    m.table(-12.0, -11.0, 6.0, 2.6, 25, 3.0)
    with m.a(-12.0, -11.0, 3.0, 25):
        for i, x in enumerate((-2.2, -1.1, 0)):
            m.bc("Cuivre" if i % 2 else "Etain", x, .2, .2 + .0 * i, .9, 1.6, .35, 8 * i)
        m.bc("Trim", 1.8, 0, .15, 1.8, .25, .2, 30), m.bc("Cuir", 2.2, -.6, .12, 1.2, .9, .16, -12)
    for i in range(7):
        m.pierre("Charbon", (2.6 + m.u(-1.3, 1.3), 9.6 + m.u(-1, 1), .5 + (i > 4) * .7), (1.4, 1.3, 1.0), m.u(0, 90))
    m.col((2.6, 9.6, .8), (3.6, 2.8, 1.6))
    jarre(m, 1.0, -9.0, 0, .8), rouleaux(m, -17.0, -10.0, 0, 3, 3.6, 70, ("Peaux", "PeauxB", "Cuir"))
    tapis(m, -3.0, -12.0, 9.0, 5.0, -4, "Brun", "Brique")
    # la yourte du maître
    yourte(m, 7.0, 10.4, 14.6, 1.3, cx=16.2, cy=-2.0, porte=(6.0, 9.0), feutre="FeutreV", toit="FeutreVB", frise="chevrons", frise_cle="Ocre",
           frange=("Brique",), pieces=5, haubans=False, cordes=8)
    for a in (-20, 30, 80, 140):
        x, y, _ = P(7.9, a, 0, 16.2, -2.0)
        amarre(m, P(7.9, a, 9.6, 16.2, -2.0), .1, (min(23.6, x * 1.02), y, a))
    m.col_rampe((16.2, -11.6, 0), (16.2, -7.9, SOL), 6.0, .5)
    m.point("fumee", -6.0, 8.4, 18.4), m.point("maitre", 16.2, -13.0, 0), m.point("entree", 0, -20, 0), m.point("client", -3.0, -13.0, 0)


# ================================================================================================ 4. haras
@modele("haras_bairek", "ecurie", "Longue tente ouverte à dix stalles, rond de dressage, selles sur les perches et les chevalets.", maison=False, ouvert=True, maxi=30000)
def haras(m):
    X, ya, yf, yb = 35.0, 3.0, 13.0, 22.0
    xs = [-X + i * 14.0 for i in range(6)]
    n = {0: 60, 1: 30, 2: 10}[m.lod]

    def pic(x):
        return .5 + .5 * math.cos(TAU * (x + X) / 14.0)

    def toit(x, t):                                          # t : 0 devant, 1 derrière
        zf_, zm, zk = 12.6 + 1.0 * pic(x), 19.0 + 3.6 * pic(x), 9.6 + .8 * pic(x)
        if t < .5:
            k = t * 2
            return (x, lerp(ya - 1.6, yf, k), lerp(zf_, zm, k) - 1.0 * math.sin(math.pi * k))
        k = (t - .5) * 2
        return (x, lerp(yf, yb + 1.4, k), lerp(zm, zk, k) - 1.0 * math.sin(math.pi * k))
    grille(m, "Feutre", lambda u, v: toit(-X - .8 + (2 * X + 1.6) * u, v), n, 8, .36)
    for t, c, lg in ((.03, "Bande", .07), (.42, "Brique", .05), (.53, "Bande", .05), (.93, "Bande", .05)):
        grille(m, c, lambda u, v: tuple(Vector(toit(-X - .85 + (2 * X + 1.7) * u, t + lg * v)) + Vector((0, 0, .28))), n, 1, .12)
    for i in range(70 if not m.lod else 0):
        p = toit(-X + i * 2 * X / 69, 0)
        gland(m, (p[0], p[1], p[2] - .15), 1.0, ("Ecru", "Bleu", "Ocre")[i % 3], .2)
    for i, x in enumerate(xs):
        mat(m, x, yf, toit(x, .5)[2] + .9, .55)
        mat(m, x, ya - 1.2, toit(x, 0)[2], .4 if i in (0, 5) else .34, False)
        mat(m, x, yb + 1.0, toit(x, 1)[2], .34, False, col=False)
        m.poutre("Wood", (x, ya - 1.2, 11.6), (x, yf, 15.0), .35), m.poutre("Wood", (x, yb + 1.0, 8.8), (x, yf, 15.0), .35)
        if toit(x, .5)[2] + 2.0 < 24.0:
            fanion(m, x, yf, toit(x, .5)[2] + 2.0, 3.6, 1.2, ("Ruban", "Ocre")[i % 2])
    for x in (xs[0], xs[2], xs[3], xs[5]):
        amarre(m, toit(x, .02), .14, (x, -.6, -90))
    # fond de feutre et pignons à mi-hauteur
    grille(m, "FeutreB", lambda u, v: (lerp(X, -X, u), yb + .7 + .3 * math.sin(u * 40) * math.sin(math.pi * v), lerp(-.3, toit(lerp(X, -X, u), 1)[2] - .1, v)), n, 2, .4)
    for k in range(int(2 * X / 2.6) if not m.lod else 0):
        x = -X + 1.3 + k * 2.6
        m.toile("Indigo" if k % 2 else "Brique", [(x, yb + .2, 6.0), (x + .8, yb + .2, 7.0), (x, yb + .2, 8.0), (x - .8, yb + .2, 7.0)], [(0, 1, 2, 3)], .16)
    for s in (-1, 1):
        grille(m, "Feutre", lambda u, v: (s * X + s * .5, lerp(yb + .8, yf - 1.0, u) if s > 0 else lerp(yf - 1.0, yb + .8, u), lerp(-.3, lerp(10.0, 13.0, u if s > 0 else 1 - u), v)), 4, 1, .4)
        m.col((s * X + s * .5, (yb + yf) / 2, 6), (.7, yb - yf + 1.8, 12.6))
    m.col((0, yb + .7, 4.8), (2 * X, .7, 10.2))
    m.col((0, (ya + yf) / 2, 17.0), (2 * X, yf - ya, .8)), m.col((0, (yf + yb) / 2, 15.0), (2 * X, yb - yf, .8))
    # dix stalles
    lg = 2 * X / 10
    for i in range(11):
        x = -X + i * lg
        x = max(-X + .2, min(X - .2, x))
        for y in (11.0, 16.0, 21.4):
            m.bx("Wood", x - .28, y - .28, -1, .56, .56, 6.4 if y == 11.0 else 5.6, .05)
        m.tour("Wood", [(.36, 5.2), (.48, 5.55), (.05, 6.0)], 8, x, 11.0)
        for z in (1.6, 3.0, 4.4):
            m.poutre("WoodB", (x, 11.0, z), (x, 21.6, z + m.u(-.1, .1)), .22, .6)
        m.col((x, 16.2, 2.4), (.6, 10.8, 4.8))
        if i < 10:
            xc = -X + (i + .5) * lg
            with m.a(xc, 20.2, 0):                           # mangeoire et foin
                m.hexa("Wood", [(-2.2, -.5, .9), (2.2, -.5, .9), (2.2, .6, .9), (-2.2, .6, .9)], [(-2.5, -1.0, 2.2), (2.5, -1.0, 2.2), (2.5, .9, 2.2), (-2.5, .9, 2.2)])
                for k in range(7):
                    m.pierre("Paille", (-1.8 + k * .6, m.u(-.4, .2), 2.35), (1.0, .9, .6), m.u(0, 90))
                for s in (-1.8, 1.8):
                    m.bx("Wood", s - .2, -.4, -.3, .4, .8, 1.3)
                m.col((0, 0, 1.2), (5.0, 1.9, 2.4))
            for k in range(14 if not m.lod else 3):          # litière
                m.pierre("Paille", (xc + m.u(-2.4, 2.4), m.u(12.4, 18.6), .03), (m.u(1.2, 2.4), m.u(.8, 1.8), .25), m.u(0, 180))
            if i % 3 == 1:
                m.seau(xc + 2.2, 12.6, 0)
            if i % 2 == 0:                                   # licol pendu à la barre
                corde(m, (xc - 1.4, 21.4, 4.4), (xc, 21.0, 2.8), .08, cle="Cuir", n=5), m.anneau("Cuir", (xc + .2, 21.0, 2.5), .5, .08, 9, 3, "Y")
    for x in xs[1:-1]:                                       # selles accrochées aux mâts de devant
        with m.a(x, ya - 1.2, 6.0):
            m.poutre("Wood", (0, 0, 0), (0, -1.5, .2), .3)
            grille(m, "Cuir", lambda u, v: (-.9 * math.cos(math.pi * v) * -1, -1.7 + 1.5 * u, .1 + 1.0 * math.sin(math.pi * v) - .9 * abs(2 * v - 1)), 2, 6, .24)
            grille(m, "Brique", lambda u, v: (1.15 * math.cos(math.pi * (1 - v)), -1.6 + 1.3 * u, -.25 + 1.05 * math.sin(math.pi * v) - .8 * abs(2 * v - 1)), 1, 6, .14)
            for s in (-1, 1):
                corde(m, (s * .9, -.9, -.5), (s * 1.0, -.9, -2.4), .07, cle="Cuir"), m.anneau("Etain", (s * 1.0, -.9, -2.7), .3, .07, 8, 3, "X")
    for x in (-21, 7):
        lanterne_pendue(m, x, 9.0, 10.6, 15.6, 1.3)
    # rond de dressage à droite, sellerie à gauche
    cx, cy, R = 19.0, -11.5, 12.0
    k = 22
    for i in range(k):
        a = i * 360 / k
        if 160 < a < 215:
            continue
        x, y, _ = P(R, a, 0, cx, cy)
        m.cyl("Wood", (x, y, -1.5), (x, y, 4.6 + .3 * (i % 2)), .32, .25, 7)
        a2 = (i + 1) * 360 / k
        if not 160 < a2 < 215:
            for z in (1.7, 3.1, 4.2):
                m.poutre("WoodB", P(R, a, z + m.u(-.15, .15), cx, cy), P(R, a2, z + m.u(-.15, .15), cx, cy), .22, .4)
            m.col(P(R, (a + a2) / 2, 2.3, cx, cy), (TAU * R / k + .2, .5, 4.6), (a + a2) / 2 + 90)
        if i % 4 == 0:
            corde(m, (x, y, 4.5), (x + .4, y, 2.2), .06, cle="Ruban"), gland(m, (x + .4, y, 2.3), 1.0, "Ruban", .2)
    mat(m, cx, cy, 9.0, .4)
    fanion(m, cx, cy, 10.4, 3.4, 1.4, "Bleu")
    corde(m, (cx, cy, 5.0), (cx - 6, cy + 4, .2), .08, 1.0, "Cuir")
    m.anneau_plat("Terre", 4.6, 9.4, -.1, .06, n=24)
    for x in (-27.0, -22.0, -17.0):
        selle_sur_treteau(m, x, -8.0, 0, 90 + x)
    for i in range(3):                                       # bottes de foin
        for j in range(3 - i):
            ballot(m, -31.0 + j * 2.8 + i * 1.4, -17.0, i * 1.5, "Paille", (2.7, 1.9, 1.5), col=False)
    m.col((-28.2, -17.0, 2.0), (8.4, 2.0, 4.4))
    with m.a(-11.0, -15.0, 0, 10):                           # abreuvoir
        m.biseau("Wood", (0, 0, .5), (7.0, 2.4, .5), .1)
        for s in (-1, 1):
            m.biseau("Wood", (0, s * 1.05, 1.3), (7.0, .35, 1.3), .08), m.biseau("Wood", (s * 3.35, 0, 1.3), (.35, 1.9, 1.3), .08)
        m.bc("Indigo", 0, 0, 1.6, 6.5, 1.8, .2), m.col((0, 0, 1.0), (7.0, 2.4, 2.0))
    with m.a(-31.0, -3.0, 0, 0):                             # portant à harnais
        for x in (-3, 3):
            m.bx("Wood", x - .25, -.25, -1, .5, .5, 7.6, .04)
        m.poutre("WoodB", (-3.3, 0, 6.3), (3.3, 0, 6.3), .35)
        for i in range(6):
            x = -2.4 + i * .95
            corde(m, (x, 0, 6.3), (x + .1, 0, 3.0 - (i % 3) * .5), .09, cle="Cuir"), m.anneau("Cuir" if i % 2 else "Etain", (x + .1, 0, 2.6 - (i % 3) * .5), .42, .08, 9, 3, "Y")
        m.col((0, 0, 3.2), (6.6, .7, 6.4))
    m.point("palefrenier", 0, 4.0, 0), m.point("dresseur", cx - 4, cy, 0), m.point("monture", -X + lg * 4.5, 14.0, 0), m.point("entree", 0, -25, 0), m.point("enseigne", 0, ya - 2, 12)


# ================================================================================================ 5. marché sous la voile
def etal(m, genre, cle):
    """Étal bas sur tapis, 7 x 4, devant vers -Y local."""
    tapis(m, 0, 0, 9.0, 6.6, 0, cle, "Ocre" if cle != "Ocre" else "Brique")
    for x in (-3.2, 3.2):
        for y in (-1.0, 1.2):
            m.bx("Wood", x - .2, y - .2, .1, .4, .4, 2.3 + (y > 0) * .8)
    m.hexa("WoodB", [(-3.7, -1.5, 2.1), (3.7, -1.5, 2.1), (3.7, 1.7, 2.9), (-3.7, 1.7, 2.9)], [(-3.7, -1.5, 2.4), (3.7, -1.5, 2.4), (3.7, 1.7, 3.2), (-3.7, 1.7, 3.2)])
    grille(m, cle, lambda u, v: (-3.6 + 7.2 * u, -1.62, 2.35 - 1.3 * (1 - v) - .3 * abs(math.sin(u * 6 * math.pi)) * (1 - v)), 12, 1, .12)
    m.col((0, .1, 1.6), (7.4, 3.2, 3.2))
    z = lambda y: 2.4 + (y + 1.5) * .25
    for i in range(5):
        for j in range(2):
            x, y = -2.8 + i * 1.4, -.7 + j * 1.5
            if genre == "poterie":
                m.tour(("Cuivre", "PeintE", "PeintB")[(i + j) % 3], [(.25, 0), (.55, .45), (.45, .9), (.22, 1.1), (.3, 1.25), (.05, 1.27)], 8, x, y, z(y) - .05)
            elif genre == "etoffes":
                for k in range(3 - (i + j) % 2):
                    m.biseau(("Brique", "Indigo", "Vert", "Ocre", "Prune")[(i + k + j) % 5], (x, y, z(y) + .15 + k * .26), (1.2, 1.2, .26), .08)
            elif genre == "vivres":
                m.tour("Paille", [(.4, 0), (.62, .4), (.55, .4), (.3, .12)], 9, x, y, z(y) - .02)
                for k in range(4):
                    m.pierre(("Pain", "Fleur", "Foliage", "Ocre", "Brique")[(i + j) % 5], (x + .24 * math.cos(k * 1.7), y + .24 * math.sin(k * 1.7), z(y) + .45), (.42, .42, .38), k * 40)
            else:  # harnais et fers
                m.anneau("Cuir" if (i + j) % 2 else "Etain", (x, y, z(y) + .12), .45, .1, 10, 4)
                m.bc("Trim", x, y, z(y) + .1, .2, .8, .16, i * 25)


@modele("marche_sous_la_voile", "halle", "Grande voile de feutre sur sept mâts, huit étals sur tapis, chariot-coffre ferré à l'entrée.", maison=False, ouvert=True, maxi=30000,
        pieces=dict(Corde="Corde", Crin="Corde", Cuir="Corde"))
def marche(m):
    mats = [(-38, 18, 24.0), (-13, 21, 33.0), (13, 21, 27.0), (38, 18, 34.0), (-30, -17, 19.0), (0, -3, 37.5), (30, -17, 21.0)]
    for i, (x, y, z) in enumerate(mats):
        mat(m, x, y, z, .7)
        fanion(m, x, y, z + 1.6, 4.5, 1.6, ("Ruban", "Ocre", "Bleu")[i % 3], -1 if x > 20 else 1)
    A, B_, C, D = Vector((-38, 18, 24.0)), Vector((-13, 21, 33.0)), Vector((13, 21, 27.0)), Vector((38, 18, 34.0))
    E, F, G = Vector((-30, -17, 19.0)), Vector((0, -3, 37.5)), Vector((30, -17, 21.0))
    nu, nv = {0: (12, 10), 1: (6, 5), 2: (3, 2)}[m.lod]
    K = Vector((0, -16, 22.0))
    bord_rubans = []

    def pan(p0, p1, p2, p3, cle, e=0.0, bande=None):
        """p0-p1 bord avant, p3-p2 bord arrière."""
        def f(u, v, dz=0.0):
            p = p0.lerp(p1, u).lerp(p3.lerp(p2, u), v)
            p.z -= 3.4 * math.sin(math.pi * u) * (1 - .4 * math.sin(math.pi * v)) + 2.2 * math.sin(math.pi * v) * (1 - .5 * math.sin(math.pi * u))
            return (p.x, p.y, p.z + dz)
        grille(m, cle, f, nu, nv, .4)
        for v0 in (.04, .48):
            grille(m, bande or "Bande", lambda u, v, v0=v0: f(u, v0 + .07 * v, .3), nu, 1, .14)
        bord_rubans.append(f)
    pan(E, K, F, A, "Feutre"), pan(K, G, D, F, "Feutre", bande="Brique")
    pan(A, F, B_, B_.lerp(A, .999), "FeutreB")
    pan(F, F.lerp(D, .001), C, B_, "Feutre", bande="Indigo")
    pan(F, D, C.lerp(D, .999), C, "FeutreB")
    for f in bord_rubans[:2]:
        for i in range(24 if not m.lod else 0):
            p = f(i / 23, 0)
            gland(m, (p[0], p[1], p[2] - .2), 1.5, ("Ruban", "Ecru", "Bleu", "Ocre")[i % 4], .25)
    corde(m, K, (0, -3, 37.5), .16), corde(m, K, (-16, -24.0, .5), .14), corde(m, K, (16, -24.0, .5), .14)
    piquet(m, -16, -24, -90), piquet(m, 16, -24, -90)
    for p, q in ((A, (-41.6, 21, 160)), (D, (41.6, 21, 20)), (E, (-38, -23, 200)), (G, (38, -23, -20)), (B_, (-16, 24.6, 90)), (C, (16, 24.6, 90))):
        amarre(m, p, .18, q)
    # étals
    for x, y, a, g, c in ((-27, 11, 0, "etoffes", "Brique"), (-12, 14, 0, "poterie", "Indigo"), (7, 14, 0, "vivres", "Vert"), (23, 11, 0, "harnais", "Prune"),
                          (-29, -6, 62, "vivres", "Ocre"), (28, -5, -62, "etoffes", "Indigo"), (-11, -1, 180, "harnais", "Brique"), (13, 1, 180, "poterie", "Vert")):
        with m.a(x, y, 0, a):
            etal(m, g, c)
    rouleaux(m, -19.0, 17.5, 0, 4, 4.2), rouleaux(m, 16.0, 17.6, 0, 3, 4.0)
    for x, y in ((31.0, 7.0), (33.0, 5.2), (32.6, 8.8), (-2.0, 17.0)):
        jarre(m, x, y)
    for k, (x, y, c) in enumerate(((-34, 3, "Brun"), (-33, 5.4, "Ecru"), (1.0, 9.0, "Paille"), (3.6, 8.2, "Brun"), (19.0, -10.0, "Brique"), (21.2, -11.4, "Paille"))):
        ballot(m, x, y, 0, c, a=k * 23)
    for x, y in ((-20, 4), (20, 5), (0, 12)):
        lanterne_pendue(m, x, y, 12.0, 24.0, 1.8)
    # chariot-coffre ferré à l'entrée, sur le côté
    with m.a(-14.0, -18.5, 0, 12):
        for x in (-3.4, 3.4):
            for y in (-2.9, 2.9):
                roue(m, x, y, 2.1, .7, 10)
            m.cyl("Trim", (x, -3.3, 2.1), (x, 3.3, 2.1), .26, n=8)
        m.biseau("Wood", (0, 0, 3.0), (10.4, 5.0, .8), .14)
        m.biseau("WoodB", (0, 0, 5.6), (9.6, 4.8, 4.4), .2)
        pts = [(s * 4.8, 2.4 * math.cos(math.pi * i / 8), 7.7 + 1.5 * math.sin(math.pi * i / 8)) for s in (-1, 1) for i in range(9)]
        m.ajoute("WoodB", pts, [(i + 1, i, 9 + i, 10 + i) for i in range(8)] + [tuple(range(9)), tuple(range(9, 18))[::-1], (0, 8, 17, 9)])
        for x in (-4.5, -2.2, 0, 2.2, 4.5):
            m.bc("Trim", x, 0, 5.6, .5, 5.0, 4.5)
            m.tube("Trim", [(x, 2.5 * math.cos(math.pi * i / 10), 7.75 + 1.6 * math.sin(math.pi * i / 10)) for i in range(11)], .18, 4)
            for z in (4.0, 5.6, 7.2):
                for y in (-2.55, 2.55):
                    m.bc("Etain", x, y, z, .24, .14, .24)
        for x in (-2.9, 2.9):
            m.bc("Cuivre", x, -2.6, 6.6, 1.0, .3, 1.3), m.anneau("Etain", (x, -2.75, 5.6), .45, .1, 10, 4, "Y")
        for s in (-1, 1):
            m.poutre("Wood", (5.2, s * 1.6, 2.8), (9.0, s * .2, 1.0), .45)
        m.poutre("Wood", (9.0, 0, 1.2), (9.0, 0, -.5), .3)
        m.col((0, 0, 5.0), (10.4, 6.2, 8.6))
        m.point("coffre", 0, -5.0, 0)
    m.table(13.0, -19.0, 6.0, 2.4, -10, 3.2), m.balance(13.0, -19.0, 3.2, 1.2), m.tabouret(13.4, -16.8)
    m.point("marchand", 13.0, -15.0, 0), m.point("client", -11.0, -8.0, 0), m.point("entree", 0, -24, 0), m.point("milieu", 0, 4, 0)


# ================================================================================================ 6. puits à sec
@modele("puits_a_sec", "puits", "Margelle usée par les cordes, treuil, trente seaux alignés, pierre blanche gravée de trois saisons.", maison=False, ouvert=True, maxi=18000)
def puits(m):
    cy = 1.0
    k = 16
    for rang in range(3):
        for i in range(k):
            a = (i + .5 * (rang % 2)) * 360 / k
            top = rang == 2
            z = rang * 1.05
            if top and i % 4 == 1:                           # entaille des cordes
                for d, h in ((-7.5, 1.0), (0, .5), (7.5, 1.0)):
                    x, y, _ = P(4.4, a + d, 0, 0, cy)
                    m.bc("StoneB", x, y, z + h / 2 - .1, 1.6, .7, h, a + d + 90)
                continue
            x, y, _ = P(4.4, a, 0, 0, cy)
            m.pierre(("Stone", "StoneB", "StoneC")[(i + rang) % 3] if not top else "StoneB", (x, y, z + .48), (1.72, 1.5 + .2 * top, 1.12), a + 90, .04)
    m.tour("Charbon", [(.02, .1), (3.9, .15), (3.9, .3), (.02, .32)], 20, 0, cy)
    col_mur_rond(m, 4.4, -.2, 3.1, 0.0, 0, cy, n=12, ep=1.4)
    m.col((0, cy, 0), (6.4, 6.4, .6))
    # chevalet, treuil, poulie, toit de planches
    for s in (-1, 1):
        x = s * 6.0
        for y in (-2.2, 2.2):
            m.poutre("Wood", (x, cy + y * 1.5, -1.5), (x, cy + y * .25, 15.4), .6)
        for z in (5.0, 11.0):
            m.poutre("WoodB", (x, cy - 3.3 * (1 - z / 19), z), (x, cy + 3.3 * (1 - z / 19), z), .35)
        m.col((x, cy, 7.7), (.9, 3.6, 15.4))
    m.poutre("Wood", (-6.8, cy, 15.2), (6.8, cy, 15.2), .75)
    m.cyl("WoodB", (-5.9, cy, 7.4), (5.9, cy, 7.4), .75, n=12)
    for i in range(26 if not m.lod else 4):
        m.anneau("Corde", (-2.6 + i * .2, cy, 7.4), .82, .1, 12, 3, "X")
    for i in range(6):
        a = math.radians(i * 60 + 15)
        m.poutre("Wood", (6.7, cy, 7.4), (6.7, cy + 2.1 * math.cos(a), 7.4 + 2.1 * math.sin(a)), .28)
    m.anneau("Trim", (6.7, cy, 7.4), 1.9, .14, 18, 4, "X")
    m.anneau("Trim", (0, cy, 13.9), .85, .2, 14, 5, "X"), m.cyl("Trim", (-.3, cy, 13.9), (.3, cy, 13.9), .22, n=8), corde(m, (0, cy, 13.9), (0, cy, 14.9), .15, cle="Trim")
    corde(m, (0, cy - .7, 7.9), (0, cy - .85, 13.9), .1), corde(m, (0, cy + .85, 13.9), (.3, cy + 1.0, 5.6), .1)
    m.seau(.3, cy + 1.0, 4.1, 1.3)
    for s in (-1, 1):
        for i in range(9 if not m.lod else 3):
            n = 9 if not m.lod else 3
            x0 = -7.4 + i * 14.8 / n
            m.hexa("WoodB" if i % 3 else "Wood", [(x0 + .04, cy + s * 3.0, 15.5), (x0 + 14.8 / n - .04, cy + s * 3.0, 15.5), (x0 + 14.8 / n - .04, cy + s * .05, 17.6), (x0 + .04, cy + s * .05, 17.6)][::1 if s < 0 else -1],
                   [(x0 + .04, cy + s * 3.0, 15.8), (x0 + 14.8 / n - .04, cy + s * 3.0, 15.8), (x0 + 14.8 / n - .04, cy + s * .05, 17.9), (x0 + .04, cy + s * .05, 17.9)][::1 if s < 0 else -1])
    m.poutre("Wood", (-7.6, cy, 17.75), (7.6, cy, 17.75), .4)
    for x in (-6.0, 6.0):
        m.poutre("Wood", (x, cy, 15.4), (x, cy, 17.6), .4)
        for i in range(3):
            gland(m, (x, cy - 2.6 + i * .2, 15.5), 2.6 - i * .5, ("Ruban", "Ecru", "Bleu")[i], .18)
    # trente seaux alignés : deux rangs de onze et huit sur le côté
    places = [(-9.0 + i * 1.8, -8.0) for i in range(11)] + [(-9.0 + i * 1.8, -10.2) for i in range(11)] + [(10.6, -7.0 + i * 1.9) for i in range(8)]
    for i, (x, y) in enumerate(places):
        m.seau(x, y, 0, .95 + .1 * (i % 3 == 0))
        m.col((x, y, .7), (1.2, 1.2, 1.4))
    # pierre blanche : trois saisons de traits comptés
    with m.a(-10.2, 3.6, 0, 64):
        m.hexa("Craie", [(-2.2, -.6, -1), (2.2, -.6, -1), (2.2, .6, -1), (-2.2, .6, -1)], [(-1.8, -.45, 5.6), (1.8, -.45, 5.6), (1.8, .45, 5.6), (-1.8, .45, 5.6)])
        m.hexa("Craie", [(-1.8, -.45, 5.6), (1.8, -.45, 5.6), (1.8, .45, 5.6), (-1.8, .45, 5.6)], [(-.8, -.3, 6.5), (.9, -.3, 6.4), (.9, .3, 6.4), (-.8, .3, 6.5)])
        for r, nb in enumerate((3, 3, 2)):
            z = 4.4 - r * 1.35
            y = -.6 + (z + 1) / 6.6 * .15
            for g in range(nb):
                x = -1.4 + g * 1.05
                for q in range(4):
                    m.bc("StoneC", x + q * .17, y - .02, z, .08, .12, .8)
                m.poutre("StoneC", (x - .12, y - .08, z - .25), (x + .63, y - .08, z + .25), .09)
            m.bc("StoneC", 0, y, z - .65, 3.2, .1, .08)
        m.col((0, 0, 3.0), (4.4, 1.2, 6.4))
    for i in range(18):                                      # dalles usées autour
        x, y, _ = P(6.6 + (i % 3) * .5, i * 20, 0, 0, cy)
        if abs(x) < 9 and y < 9:
            m.pierre("Stone" if i % 2 else "StoneC", (x, y, -.05), (1.9, 1.6, .3), i * 37)
    m.point("puits", 0, -5.0, 0), m.point("pierre", -7.6, 2.4, 0), m.point("enseigne", 0, -11, 0)


# ================================================================================================ 7. tour de guet pliante
@modele("tour_de_guet_pliante", "poste_de_garde", "Tour de perches repliable sur son chariot, plateforme de guet, corne d'alerte, râtelier de lances. L'échelle demande un TrussPart pour être grimpée.",
        maison=False, ouvert=True, maxi=18000, echelle=dict(bas=[0, -5.6, 6.0], haut=[0, -5.0, 45.0], largeur=2.5, note="poser un TrussPart"))
def tour(m):
    zc, zp = 6.0, 45.0
    for x in (-6.4, 6.4):
        for y in (-6.6, 6.6):
            roue(m, x, y, 3.4, .8)
            m.col((x, y, 3.4), (6.0, .9, 6.6))
        m.cyl("Trim", (x, -7.2, 3.4), (x, 7.2, 3.4), .32, n=8)
        m.biseau("Wood", (x, 0, 4.4), (1.2, 12.0, 1.0), .14)
    n = 16 if not m.lod else 4
    for i in range(n):
        m.bc("Sol", -9.0 + (i + .5) * 18 / n, 0, zc - .35, 18 / n - .07, 11.4 + .2 * (i % 2), .6)
    for y in (-5.6, 5.6):
        m.biseau("Peint", (0, y, zc - .75), (18.4, .5, .9), .1)
    m.col((0, 0, zc - .5), (18, 11.4, 1.0))
    bas, haut = (7.6, 5.0), (4.0, 4.0)

    def pied(sx, sy, z):
        t = (z - zc) / (zp - zc)
        return Vector((sx * lerp(bas[0], haut[0], t), sy * lerp(bas[1], haut[1], t), z))
    coins = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    for sx, sy in coins:
        m.poutre("WoodB", pied(sx, sy, zc), pied(sx, sy, zp + 3.8), .75, fin=.75)
        for z0, z1 in ((zc, 19), (19, 32), (32, zp)):
            m.col(tuple(pied(sx, sy, (z0 + z1) / 2)), (1.4, 1.4, z1 - z0))
    niveaux = (zc + .6, 19.0, 32.0, zp - .8)
    for z0, z1 in zip(niveaux, niveaux[1:]):
        for i in range(4):
            (a, b), (c, d) = coins[i], coins[(i + 1) % 4]
            m.poutre("Wood", pied(a, b, z1), pied(c, d, z1), .4)
            if i:                                            # la face avant reste libre pour l'échelle
                corde(m, pied(a, b, z0), pied(c, d, z1), .12), corde(m, pied(c, d, z0), pied(a, b, z1), .12)
        if not m.lod:
            for sx, sy in coins:                             # charnières de fer : la tour se replie ici
                p = pied(sx, sy, z1)
                m.cyl("Trim", (p.x - .7, p.y, p.z), (p.x + .7, p.y, p.z), .42, n=8), m.anneau("Cuir", (p.x, p.y, p.z - .9), .5, .16, 9, 3)
    # échelle de façade, du plateau à la plateforme
    a, b = Vector((0, -5.6, zc)), Vector((0, -5.0, zp))
    for s in (-1.1, 1.1):
        m.poutre("Wood", a + Vector((s, 0, 0)), b + Vector((s, 0, 3.0)), .32)
    for i in range(36 if not m.lod else 8):
        p = a.lerp(b, (i + .7) / (36 if not m.lod else 8))
        m.cyl("WoodB", p + Vector((-1.25, 0, 0)), p + Vector((1.25, 0, 0)), .16, n=6)
    for z in (19.0, 32.0):
        m.poutre("Wood", pied(-1, -1, z), pied(1, -1, z), .3)
    m.point("echelle_bas", 0, -5.6, zc), m.point("echelle_haut", 0, -5.0, zp)
    # escabeau vers le plateau
    for i in range(8):
        y = -12.6 + i * .95
        m.biseau("WoodB", (0, y, (i + 1) * .75 - .15), (5.0, 1.15, .3), .07)
    for s in (-1, 1):
        m.poutre("Wood", (s * 2.7, -12.9, -.1), (s * 2.7, -5.7, zc - .2), .35, .8)
    m.col_rampe((0, -13.0, 0), (0, -5.7, zc), 5.0, .5)
    # plateforme de guet : plancher à trappe, garde-corps, toit de feutre
    for i in range(11):
        x = -5.5 + i * 1.1
        y0 = -2.2 if abs(x) < 1.6 else -5.6
        m.bx("Sol", x - .5, y0, zp - .5, 1.02, 5.6 - y0, .5)
    m.col((0, 1.7, zp - .25), (11, 7.8, .5))
    for s in (-1, 1):
        m.col((s * 3.6, -3.9, zp - .25), (3.8, 3.4, .5))
        m.biseau("Wood", (s * 4.1, 0, zp - .9), (.7, 11.4, .8), .1)
    for sx, sy in coins:
        m.bx("Wood", sx * 5.4 - .25, sy * 5.4 - .25, zp - .2, .5, .5, 4.0)
    for (a_, b_), (c_, d_) in (((-1, -1), (-1, 1)), ((-1, 1), (1, 1)), ((1, 1), (1, -1))):
        for z in (zp + 2.0, zp + 3.6):
            m.poutre("WoodB", (a_ * 5.4, b_ * 5.4, z), (c_ * 5.4, d_ * 5.4, z), .3)
        grille(m, "Bande", lambda u, v: (lerp(a_, c_, u) * 5.6, lerp(b_, d_, u) * 5.6, zp + .2 + 1.6 * v), 8, 1, .16)
        for k in range(5 if not m.lod else 0):
            u = (k + .5) / 5
            p = Vector((lerp(a_, c_, u) * 5.75, lerp(b_, d_, u) * 5.75, zp + 1.0))
            d = Vector((c_ - a_, d_ - b_, 0)).normalized() * .7
            m.toile("Ecru", [tuple(p + Vector((0, 0, -.6))), tuple(p + d), tuple(p + Vector((0, 0, .6))), tuple(p - d)], [(0, 1, 2, 3)], .12)
        m.col(((a_ + c_) * 2.7, (b_ + d_) * 2.7, zp + 1.9), (abs(c_ - a_) * 5.4 + .4, abs(d_ - b_) * 5.4 + .4, 3.8))
    for s in (-1, 1):
        m.poutre("WoodB", (s * 5.4, -5.4, zp + 3.6), (s * 1.8, -5.4, zp + 3.6), .3)
    for sx, sy in coins:
        m.poutre("Wood", pied(sx, sy, zp + 3.6), (sx * 4.6, sy * 4.6, 52.4), .4)
    nk = 24 if not m.lod else 8
    toit_rond(m, [(7.4, 51.8), (4.6, 54.4), (2.0, 57.0), (.3, 58.4)], "Feutre", n=nk, nervures=8, ep=.34, creux=.3)
    m.tour("Feutre", [(.6, 58.1), (.3, 58.6), (.02, 58.7)], 8)
    franges(m, 7.45, 51.75, 1.1, 1.0, ("Ruban", "Ecru"))
    cordes_toit(m, [(7.4, 51.8), (4.6, 54.4), (2.0, 57.0), (.3, 58.4)], 8)
    m.cyl("WoodB", (0, 0, 57.8), (0, 0, 61.6), .22, .15, 6), m.tour("Or", [(.14, 61.4), (.4, 61.7), (.02, 62.0)], 8)
    fanion(m, 0, 0, 61.2, 6.0, 2.4)
    # la corne d'alerte sur sa fourche
    for x in (-.6, 2.6):
        m.poutre("Wood", (x, -5.4, zp + 3.4), (x, -5.4, zp + 4.8), .34)
    pts = [(-3.0, -5.4, zp + 5.0), (-1.4, -5.4, zp + 4.8), (.6, -5.4, zp + 4.9), (2.6, -5.4, zp + 5.3), (4.0, -5.5, zp + 6.2)]
    for i, r in enumerate((.18, .28, .42, .62)):
        m.cyl("Os", pts[i], pts[i + 1], r, r * 1.5, 10)
        m.anneau("Cuivre", pts[i + 1], r * 1.5, .12, 10, 4, "X")
    m.lumiere(3.0, 3.0, zp + 4.0, 30, 1.4)
    with m.a(3.0, 3.0, zp + 3.4):
        m.tour("Glow", [(.3, 0), (.45, .5), (.3, 1.0)], 8), m.tour("Trim", [(.45, 1.0), (.05, 1.4)], 8), m.tour("Trim", [(.1, -.3), (.35, 0)], 8)
        corde(m, (0, 0, 1.3), (0, 0, 3.6), .05, cle="Trim")
    m.poutre("Wood", pied(-1, 1, zp + 7.0), pied(1, -1, zp + 7.0), .25)
    # râtelier de lances et brasero au pied
    with m.a(10.6, -8.0, 0, -28):
        for x in (-2.2, 2.2):
            m.bx("Wood", x - .25, -.25, -1, .5, .5, 6.2, .04)
        m.poutre("WoodB", (-2.5, 0, 4.6), (2.5, 0, 4.6), .35), m.bx("Wood", -2.5, -.6, 0, 5.0, 1.2, .4)
        for i in range(6):
            x = -1.9 + i * .75
            m.poutre("WoodB", (x, -.45, .3), (x, .15, 11.0), .2)
            m.hexa("Etain", [(x - .3, .1, 11.0), (x + .3, .1, 11.0), (x + .3, .2, 11.0), (x - .3, .2, 11.0)], [(x - .02, .15, 12.4), (x + .02, .15, 12.4), (x + .02, .19, 12.4), (x - .02, .19, 12.4)])
            gland(m, (x, .1, 10.9), 1.0, "Ruban", .2)
        m.col((0, 0, 3.0), (5.0, 1.2, 6.0))
    for i in range(3):
        m.poutre("Trim", P(1.2, i * 120, 0, -9.6, -9.0), P(.6, i * 120 + 180, 2.6, -9.6, -9.0), .2)
    m.tour("Trim", [(.6, 2.3), (1.4, 3.1), (1.2, 3.1), (.4, 2.6)], 10, -9.6, -9.0), m.feu(-9.6, -9.0, 2.7, .6), m.col((-9.6, -9.0, 1.8), (2.6, 2.6, 3.6))
    for x, y in ((-6.6, 3.0), (-6.4, -2.6)):
        ballot(m, x, y, zc, "Brun", (2.4, 1.8, 1.5), 12)
    m.point("garde", -4.0, -12.0, 0), m.point("guetteur", 0, 2.0, zp), m.point("corne", 0, -5.4, zp + 5)


# ================================================================================================ 8. chariot cousu
@modele("chariot_cousu", "lieu", "Chariot fermé, toile entièrement cousue, coutures refaites chaque année ; roues graissées, essieu neuf. Aucune ouverture.", maison=False, maxi=18000)
def cousu(m):
    X = 14.0
    for x in (-10.0, 0.0, 10.0):
        for y in (-7.6, 7.6):
            roue(m, x, y, 4.3, 1.0, 14)
            m.cyl("Etain", (x, y - 1.15, 4.3), (x, y - .7, 4.3) if y > 0 else (x, y + 1.15, 4.3), .6, n=10)
            m.col((x, y, 4.3), (7.4, 1.2, 8.4))
        m.cyl("WoodB" if x == 0 else "Trim", (x, -8.8, 4.3), (x, 8.8, 4.3), .45, n=10)
        for y in (-8.7, 8.7):
            m.anneau("Etain", (x, y, 4.3), .5, .14, 10, 4, "Y")
    for y in (-5.0, 5.0):
        m.biseau("Wood", (0, y, 6.0), (2 * X + 2.0, 1.2, 1.4), .2)
    m.biseau("Wood", (0, 0, 7.2), (2 * X + .6, 12.4, 1.1), .2)
    for s in (-1, 1):
        m.biseau("Peint", (0, s * 6.25, 7.2), (2 * X + .9, .4, .8), .1)
        for i in range(20 if not m.lod else 0):
            m.bc("Etain", -X + .8 + i * (2 * X - 1.6) / 19, s * 6.5, 7.2, .34, .18, .34)

    def peau(u, x, e=0.0):
        """Section fermée de la bâche : u = 0 en bas à l'avant, 1 en bas à l'arrière, par le sommet."""
        a = math.radians(lerp(218, -38, u))
        k = 1 - .1 * (abs(x) / X) ** 6
        pli = .0 if m.lod else .22 * math.sin(x * 1.7 + u * 9) * math.sin(math.pi * u)
        return (x, (6.9 * k + e + pli) * math.cos(a), 15.6 + ((10.6 if math.sin(a) > 0 else 12.4) * k + e + pli) * math.sin(a))
    nu, nx = {0: (24, 30), 1: (12, 14), 2: (8, 4)}[m.lod]
    grille(m, "Feutre", lambda u, v: peau(u, lerp(-X, X, v)), nu, nx, .4)
    grille(m, "FeutreB", lambda u, v: (lerp(-X, X, u), 0 + lerp(peau(0, 0)[1], peau(1, 0)[1], v) * (1 - .1 * (abs(lerp(-X, X, u)) / X) ** 6), 7.9), 8, 2, .3)
    for s in (-1, 1):                                        # bouts froncés, cousus en étoile
        x = s * X
        pts = [peau(i / nu, x, -.15) for i in range(nu + 1)]
        c = (x + s * 1.9, 0, 15.6)
        for i in range(nu + 1):
            a, b = pts[i], pts[(i + 1) % (nu + 1)]
            m.toile("FeutreG" if i % 2 else "FeutreB", [c, a, b] if s > 0 else [c, b, a], [(0, 1, 2)], .34)
        for i in range(0, nu + 1, 2):
            a = Vector(pts[i])
            corde(m, c, a + Vector((s * .25, 0, 0)), .14, cle="Crin", n=2)
            for t in (.3, .55, .8):
                p = Vector(c).lerp(a, t) + Vector((s * .3, 0, 0))
                q = (a - Vector(c)).cross(Vector((s, 0, 0))).normalized() * .55
                corde(m, p - q, p + q, .1, cle="Crin")
        m.anneau("Cuir", (c[0] + s * .15, 0, 15.6), .9, .3, 10, 4, "X")

    def couture(f, n, cle="Crin", lg=.55):
        """Points de suture en croix le long d'une ligne f(t)."""
        if m.lod > 1:
            return
        m.tube(cle, [f(i / n) for i in range(n + 1)], .12, 3)
        for i in range(n if not m.lod else 0):
            p, q = Vector(f((i + .5) / n)), Vector(f((i + .6) / n))
            t = (q - p).normalized()
            nor = Vector((0, p.y, p.z - 15.6)).normalized()
            s = t.cross(nor).normalized() * lg
            corde(m, p - s - t * .25 + nor * .1, p + s + t * .25 + nor * .1, .09, cle=cle, k=3)
    for u in (.2, .5, .8):
        couture(lambda t, u=u: peau(u, lerp(-X + .2, X - .2, t), .28), 34, "Crin" if u != .5 else "Cuir")
    for x in (-9.3, -3.1, 3.1, 9.3):
        couture(lambda t, x=x: peau(lerp(.03, .97, t), x, .3), 18, "Crin", .5)
    for i, (u, x, c) in enumerate(((.33, -6.2, "FeutreG"), (.66, 6.0, "Peaux"), (.62, -11.0, "FeutreV"), (.3, 1.0, "FeutreB"), (.12, 7.0, "FeutreG"), (.88, -1.0, "Peaux"))):
        grille(m, c, lambda a, b: peau(u - .07 + .14 * a, x - 1.6 + 3.2 * b, .34), 3, 3, .12)
        for du in (-.07, .07):
            couture(lambda t: peau(u + du, x - 1.6 + 3.2 * t, .5), 5, "Crin", .25)
    for x in (-12.0, -6.2, 0.0, 6.2, 12.0):                  # sangles neuves par-dessus
        m.tube("Cuir", [peau(i / 20, x, .42) for i in range(21)], .3, 4)
        for s in (0, 1):
            p = peau(s, x, .42)
            m.bc("Etain", x, p[1], p[2], .8, .5, .6)
            corde(m, p, (x, (-1 if s == 0 else 1) * 6.3, 7.4), .12, cle="Cuir")
    m.col((0, 0, 15.6), (2 * X + 3.0, 12.4, 17.0)), m.col((0, 0, 25.0), (2 * X, 7.0, 2.2)), m.col((0, 0, 6.6), (2 * X + 2, 12.4, 2.4))
    # timon et palonniers : quatre places
    for s in (-1, 1):
        m.poutre("WoodB", (X + .5, s * 3.6, 5.8), (17.0, s * .4, 3.6), .6)
    m.poutre("WoodB", (16.6, 0, 3.7), (18.8, 0, 2.6), .6), m.poutre("Wood", (17.2, -4.4, 3.4), (17.2, 4.4, 3.4), .5)
    for s in (-3.8, -1.6, 1.6, 3.8):
        corde(m, (17.2, s, 3.4), (18.6, s * .9, .3), .11, .2, "Cuir"), m.anneau("Etain", (18.6, s * .9, .35), .4, .1, 9, 3)
    m.poutre("Wood", (17.6, 0, 3.2), (17.6, 0, -.5), .4), m.col((16.8, 0, 2.2), (3.6, 9.0, 4.4))
    m.seau(-6.0, -9.6, 0), m.cyl("Wood", (-6.0, -9.6, .9), (-6.6, -9.4, 2.6), .1, n=5)   # pot de graisse et son bâton
    for i in range(3):
        m.pierre("Stone", (X - 3 - i * 10.5 + (i == 2) * 2, -8.6, .3), (1.4, 1.1, .8), i * 30)
    m.point("enseigne", 0, -10, 0), m.point("gardien", 6.0, -11.0, 0)


# ================================================================================================ planche
seul, vue = S.seul, S.vue


def face(nom, cam, cible, foc, gens=(), dedans=False, expo=None):
    return vue([(nom, 0, 0, 0)], cam, cible, foc, gens, dedans, expo)


CASES = [face("yourte_du_serment", (70, -125, 56), (0, 0, 19), 45, ((5, -38, 0), (-9, -39, 0))),
         face("yourte_du_serment", (0, -30.5, 11.0), (0, 8, 9.5), 17, ((-7, -8, SOL), (5, 10, SOL)), True, 2.6),
         face("yourte_du_serment", (-23, 10, 13.0), (8, -2, 5.0), 17, ((-4, 6, SOL),), True, 2.6),
         face("auberge_des_essieux", (34, -68, 30), (0, -1, 9), 40, ((-10, -23, 0), (4, -12, 0))),
         face("auberge_des_essieux", (7, -23, 9), (-3, 5, 5), 22, ((-6, -4, 0),)),
         face("forge_de_la_khane", (28, -66, 30), (-1, 2, 14), 40, ((0, -12, 0),)),
         face("forge_de_la_khane", (8, -21, 11), (-9, 4, 4), 26, ((-7, -5, 0),)),
         face("haras_bairek", (-34, -72, 36), (2, 2, 7), 40, ((-2, -6, 0), (15, -10, 0))),
         face("haras_bairek", (-30, -2, 8), (6, 14, 4), 24, ((-16, 6, 0),)),
         face("marche_sous_la_voile", (46, -92, 44), (0, -2, 13), 40, ((-4, -24, 0), (10, -10, 0))),
         face("marche_sous_la_voile", (-2, -30, 9), (-6, 4, 5), 22, ((-6, -10, 0), (8, 6, 0))),
         face("puits_a_sec", (18, -30, 17), (0, -1, 6), 40, ((-4, -13, 0),)),
         face("tour_de_guet_pliante", (48, -84, 40), (0, 0, 29), 40, ((-4, -15, 0), (0, 0, 45))),
         face("chariot_cousu", (30, -48, 22), (1, 0, 12), 40, ((-6, -13, 0),)),
         vue([("chariot_cousu", -52, -4, 18), ("puits_a_sec", -20, -16, 0), ("tour_de_guet_pliante", 6, 12, 0), ("auberge_des_essieux", 54, 8, -14)],
             (10, -150, 54), (0, 0, 14), 40, ((-8, -30, 0), (24, -20, 0)))]

if __name__ == "__main__":
    if "--planche" in ARGS:
        S.planche(CASES, "selvent_lot2.png")
    else:
        seuls = ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None
        S.produire(seuls, 2, "--vite" in ARGS)
