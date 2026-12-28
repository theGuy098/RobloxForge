"""Selvent, lot 4 : six habitations de plus, la tente des contes, la yourte blanche et le séchoir à viande.

    sh tools/blender/file4.sh art/blender/carte/selvent_lot4.py -- [--only a,b] [--vite]
    sh tools/blender/file4.sh art/blender/carte/selvent_lot4.py -- --planche [--cases 0,3]

Socle : selvent_lot1.py (lu). La tente des contes (ouverte) et la yourte blanche se visitent ; le reste est fermé.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import selvent_lot1 as S  # noqa: E402
from selvent_lot1 import (ARGS, P, SOL, TAU, Vector, auvent_seuil, baratte, bouquet, carpettes, coffre_peint, col_mur_rond, corde, coussin,  # noqa: E402
                          etageres, franges, gland, grille, huisserie, lanterne_pendue, lerp, lit_bas, losange, motif, paroi, perches, piquet,
                          plaque_courbe, poele, selle_sur_treteau, table_basse, tenture, toit_rond, treillis, yourte)

S.MODELES.clear()
modele = S.modele


def portee(y, w=6.6, h=9.4, cle="Peint", style="bois", z=SOL):
    return [("porte", 0, y, z, w, h, style, cle)]


def yy(R, w, cy=0.0):
    """y du cadre de porte d'une yourte (même calcul que yourte)."""
    return cy - R * math.cos(math.asin((w / 2 + .75) / R)) - .1


def mat(m, x, y, z, r=.3, cle="WoodB"):
    m.cyl(cle, (x, y, -1.2), (x, y, z), r, r * .7, 7)
    m.tour("Wood", [(r * .6, z - .05), (r * 1.4, z + .25), (.04, z + .7)], 8, x, y)
    m.col((x, y, z / 2), (r * 2, r * 2, z))


def hauban(m, a, x, y):
    corde(m, a, (x, y, .4), .09)
    piquet(m, x, y, math.degrees(math.atan2(y, x)))


def nappe(m, cle, x0, x1, y0, y1, z0, z1, fleche=.8, nx=10, ny=4, ep=.24):
    """Toile tendue de (y0, z0) à (y1, z1), qui ploie au milieu."""
    nx = max(2, nx // (1 + m.lod))
    grille(m, cle, lambda u, v: (lerp(x0, x1, u), lerp(y0, y1, v), lerp(z0, z1, v) - fleche * math.sin(math.pi * v) * (.5 + .5 * math.sin(math.pi * u))), nx, ny, ep)


def tonneau(m, x, y, r, h, liquide, cle="WoodB"):
    m.tour(cle, [(r * .85, -.2), (r, h * .5), (r * .92, h), (r * .78, h), (r * .7, h - .4)], 12, x, y)
    m.tour(liquide, [(r * .76, h - .3), (.05, h - .28)], 12, x, y)
    for z in (h * .2, h * .8):
        m.anneau("Trim", (x, y, z), r * .98, .07, 12, 3)
    m.col((x, y, h / 2), (r * 1.7, r * 1.7, h))


def marmite(m, x, y):
    for i in range(8):
        a = i * 45
        m.pierre("Stone", (*P(1.7, a, 0, x, y)[:2], .25), (1.1, .9, .7), a)
    m.feu(x, y, 0, 1.0)
    for i in range(3):
        a = i * 120 + 90
        m.poutre("Trim", P(2.0, a, 0, x, y), (x, y, 4.6), .2)
    corde(m, (x, y, 4.6), (x, y, 3.2), .05, cle="Trim")
    m.tour("Trim", [(.4, 0), (1.15, .4), (1.2, 1.1), (.95, 1.5), (1.05, 1.65), (.05, 1.7)], 10, x, y, 1.5)
    m.col((x, y, 1.5), (3.4, 3.4, 3.0))


# ================================================================================================ 1. yourte à auvent
AY = yy(10.5, 6.6, 6.0)


@modele("selvent_yourte_auvent", "maison", "Yourte en retrait sous un grand auvent relevé sur deux perches ; cuisine dehors, marmite, jarres.", portes=portee(AY, cle="PeintB"))
def auvent_(m):
    demi, y, profil = yourte(m, 10.5, 10.4, 15.4, 1.8, cy=6.0, frise="chevrons", frise_cle="Brique", frange=("Ocre", "Brique"), pieces=6)
    nappe(m, "Bande", -12.5, 12.5, -13.5, y - .4, 17.4, 11.6, .7, 14, 5)
    for i in range(0 if m.lod else 24):
        gland(m, (-12.0 + i * 1.04, -13.6, 17.3), .9, "Ecru" if i % 2 else "Ocre")
    for x in (-12.0, 12.0):
        mat(m, x, -13.2, 17.6, .36)
        hauban(m, (x, -13.2, 17.4), x * 1.35, -16.4)
        corde(m, (x, y - .4, 11.6), (x * .5, y + 2.0, 12.6), .09)
    marmite(m, -9.0, -9.5)
    for x, y_ in ((9.0, -8.0), (11.0, -9.6), (8.6, -11.0)):
        m.tour("Cuivre", [(.35, 0), (.9, .7), (.8, 1.5), (.35, 2.0), (.5, 2.2), (.05, 2.22)], 10, x, y_)
        m.col((x, y_, 1.1), (1.7, 1.7, 2.2))
    table_basse(m, 4.6, -11.0, 0, 1.7, 1.3)
    nappe(m, "Brique", 2.0, 7.4, -14.0, -8.4, .1, .1, 0, 3, 1, .1)
    for x in (-5.0, -3.6, -2.2):
        m.miche(x, -12.0, .2, .5)
    m.point("cuisine", -9.0, -13.0, 0), m.point("habitant", 4.0, -14.0, 0)


# ================================================================================================ 2. sellier
@modele("selvent_sellier", "maison", "Atelier de sellier ouvert en façade : toit à deux perches, selles sur chevalets, peaux tendues sur cadres.", ouvert=True)
def sellier(m):
    def faite(x):
        return 19.6 + 2.0 * math.cos(math.pi * x / 7.0) ** 2 - max(0, abs(x) - 7) * .5
    n = {0: 24, 1: 12, 2: 6}[m.lod]
    grille(m, "Feutre", lambda u, v: (lerp(-12.5, 12.5, u), lerp(-10.5, 2.0, v), lerp(11.6, faite(lerp(-12.5, 12.5, u)), v) - .8 * math.sin(math.pi * v)), n, 4, .3)
    grille(m, "FeutreB", lambda u, v: (lerp(-12.5, 12.5, u), lerp(2.0, 11.6, v), lerp(faite(lerp(-12.5, 12.5, u)), 8.6, v) - .8 * math.sin(math.pi * v)), n, 4, .3)
    grille(m, "FeutreV", lambda u, v: (lerp(12.3, -12.3, u), 11.3, lerp(-.3, 8.7, v)), n, 1, .4)
    for s in (-1, 1):
        def pignon(u, v, s=s):
            t = u if s > 0 else 1 - u
            y = lerp(2.0, 11.4, t)
            return (s * 12.2, y, lerp(-.3, lerp(faite(12.5), 8.6, (y - 2) / 9.6) - .7, v))
        grille(m, "FeutreV", pignon, 4, 1, .35)
        m.col((s * 12.2, 6.7, 6), (.6, 9.4, 12))
        for y in (-10.2, 2.0):
            mat(m, s * 12.2, y, 11.8 if y < 0 else faite(12.2) + .2)
        hauban(m, (s * 12.4, -10.2, 11.6), s * 16.6, -12.0), hauban(m, (s * 12.4, 2.0, faite(12.4)), s * 17.4, 4.0)
    for x in (-7.0, 7.0):
        mat(m, x, 2.0, 22.0, .42)
    m.poutre("Bande", (-12.6, -10.55, 11.5), (12.6, -10.55, 11.5), .2, 1.1)
    for i in range(0 if m.lod else 26):
        gland(m, (-12.2 + i * .97, -10.6, 10.9), .8, ("Cuir", "Ecru")[i % 2])
    m.col((0, 11.3, 4.5), (25, .6, 9)), m.col_rampe((0, -10.5, 12.0), (0, 2.0, 20.0), 25, .6), m.col_rampe((0, 11.6, 9.0), (0, 2.0, 20.0), 25, .6)
    for x, y, a in ((-8.0, -5.0, 20), (-2.0, -6.5, -10), (5.0, -4.0, 40), (-6.0, 4.0, 90)):
        selle_sur_treteau(m, x, y, 0, a)
    m.table(3.0, 5.0, 8.0, 2.8, 0, 3.0, 0, True)
    for i in range(5):
        m.anneau("Cuir", (.2 + i * 1.3, 5.0, 3.2 + .05 * i), .5, .09, 10, 3)
    for x in (-8, -3.5, 1.0):                                # longes pendues au fond
        for k in range(3):
            m.anneau("Cuir", (x + k * .2, 10.8, 6.6 - k * .15), .9 - k * .15, .09, 10, 3, "Y")
    for i, x in enumerate((13.6, 15.8)):                     # peaux tendues sur le côté
        with m.a(x + i * .2, -5.0 + i * 6.0, 0, -72):
            for s in (-1, 1):
                m.poutre("Wood", (s * 2.6, 0, -.6), (s * 2.6, 0, 8.6), .3)
            for z in (1.2, 8.2):
                m.poutre("Wood", (-2.8, 0, z), (2.8, 0, z), .26)
            m.toile("Peaux" if i else "PeauxB", [(-1.9, 0, 2.0), (0, 0, 2.6), (1.9, 0, 2.0), (1.5, 0, 4.8), (2.0, 0, 7.4), (0, 0, 6.8), (-2.0, 0, 7.4), (-1.5, 0, 4.8)], [tuple(range(8))], .16)
            for qx, qz in ((-1.9, 2.0), (1.9, 2.0), (2.0, 7.4), (-2.0, 7.4)):
                corde(m, (qx, 0, qz), (math.copysign(2.6, qx), 0, qz + (.8 if qz > 4 else -.8)), .05)
            m.col((0, 0, 4.2), (5.6, .6, 8.4))
    m.seau(9.0, -8.0, 0), m.point("sellier", 0, -2.0, 0), m.point("client", 0, -12.0, 0)


# ================================================================================================ 3. feutrier
@modele("selvent_feutrier", "maison", "Atelier de feutre : auvent bas à fouler la laine, rouleaux empilés, cuves de teinture, tente de réserve.", ouvert=True)
def feutrier(m):
    nappe(m, "Bande", -13.5, 2.0, -10.0, 1.0, 10.4, 12.6, .6, 12, 4)
    for x in (-13.2, 1.7):
        mat(m, x, -9.8, 10.6), mat(m, x, .8, 12.8)
        hauban(m, (x, -9.8, 10.4), x - 1.6 if x < 0 else x + 1.0, -12.2)
    # natte à fouler : laine à moitié roulée
    m.bc("Paille", -5.8, -4.4, .1, 12.0, 8.0, .22)
    m.bc("Blanc", -7.4, -4.4, .28, 7.0, 7.0, .25)
    m.cyl("Feutre", (-2.0, -8.0, 1.0), (-2.0, -.8, 1.0), 1.1, n=12), m.col((-2, -4.4, 1.0), (2.2, 7.2, 2.0))
    for i, (x, z, c) in enumerate(((-11.0, .9, "Feutre"), (-9.0, .9, "FeutreB"), (-7.0, .9, "Blanc"), (-10.0, 2.55, "FeutreG"), (-8.0, 2.55, "Brique"), (-9.0, 4.2, "FeutreV"))):
        m.cyl(c, (x, 3.2, z), (x, 10.2, z), .95, n=12)
        m.anneau("Crin", (x, 3.15, z), .5, .08, 10, 3, "Y")
    m.col((-9, 6.7, 2.4), (6.0, 7.0, 4.8))
    for x, y, c in ((5.6, -8.0, "Indigo"), (10.4, -7.2, "Brique"), (8.2, -2.4, "Ocre")):
        tonneau(m, x, y, 2.0, 2.6, c)
        m.poutre("Wood", (x - .6, y + .4, 2.0), (x + 1.8, y - .4, 4.6), .18)
    for x in (13.6,):
        mat(m, x, -9.0, 9.4), mat(m, x, .5, 9.4)
        m.poutre("WoodB", (x, -9.0, 8.8), (x, .5, 8.8), .3)
        for i, c in enumerate(("Indigo", "Brique", "Ocre")):
            nappe(m, c, x - .15, x + .15, -8.2 + i * 2.8, -6.0 + i * 2.8, 8.8, 3.4 + i * .6, 0, 2, 3, .14)
    # petite yourte de réserve
    yourte(m, 6.2, 9.4, 13.6, 1.1, cx=7.0, cy=6.4, porte=None, feutre="FeutreV", toit="FeutreVB", frise="creneaux", frise_cle="Ecru", frange=("Brun",), pieces=4, coiffe=True, haubans=False, cordes=8)
    for i in range(0 if m.lod else 9):
        m.touffe("Blanc", (-3.6 + m.u(-2, 2), 7.0 + m.u(-2, 2), .5), 1.0, 8, .7)
    m.point("fouleur", -5.0, -11.0, 0), m.point("cuves", 8.0, -11.0, 0)


# ================================================================================================ 4. tente à perches
PY = -8.5


@modele("selvent_tente_perches", "maison", "Haute tente en cône, faisceau de perches au sommet, rubans ; ronde.", portes=portee(PY, 6.0, 9.0, "FeutreV", "feutre"), ronde=True)
def perches_(m):
    n = {0: 32, 1: 16, 2: 10}[m.lod]
    R, zt = 9.8, 27.0

    def r(z):
        return lerp(R, .9, max(0, z) / zt)

    def paroi_(u, v):
        a = -90 + 360 * u
        dans = abs(((a + 90 + 180) % 360) - 180) < 24
        z0 = 10.0 if dans else -.3
        z = lerp(z0, zt, v)
        return P(r(z) + (.0 if m.lod else .18 * math.sin(math.pi * u * 16) ** 2 * (1 - v)), a, z)
    grille(m, "Feutre", paroi_, n, 6 if not m.lod else 2, .32, True)
    # sas de porte en saillie
    for s in (-1, 1):
        m.bc("FeutreB", s * 3.55, PY + 1.6, 4.9, .7, 3.2, 10.2)
        m.col((s * 3.55, PY + 1.6, 4.9), (.7, 3.2, 10.2))
    grille(m, "Bande", lambda u, v: (-4.3 + 8.6 * u, lerp(PY - .5, -r(12.6) + .4, v), lerp(9.9, 12.8, v) + .9 * math.sin(math.pi * u)), 8, 2, .3)
    huisserie(m, PY, 6.0, SOL, 9.0, "WoodB", "Peaux", .7)
    for z, c, h in ((12.6, "Bande", 1.8), (18.0, "Indigo", 1.0), (22.0, "Bande", 1.0)):
        grille(m, c, lambda u, v: P(r(z + h * v) + .34, -90 + 360 * u, z + h * v), n, 1, .16, True)
        motif(m, r(z + h / 2) + .5, 0, 360, z + h / 2, h * .7, "losanges", "Ecru")
    for i in range(12):
        a = -90 + 30 * i + 15
        bas, haut = P(r(1) + .4, a, -.5), P(2.6 + (i % 3) * .4, a + 180, 31.0 + (i % 4) * .7)
        dessus = P(1.15, a, zt - .4)
        m.tube("WoodB", [dessus, haut], .2, 5)
        if i % 2 == 0:
            m.ruban(haut, (math.cos(i), math.sin(i), 0), 3.4, .6, ("Ruban", "Ocre", "Bleu")[i // 2 % 3])
    m.anneau("Corde", (0, 0, zt - .2), 1.25, .3, 12, 4)
    for i in range(6):
        a = 60 * i
        hauban(m, P(r(14) + .2, a, 14), *P(12.0, a, 0)[:2])
    m.tour("Sol", [(R + .1, SOL - .5), (R + .15, SOL), (.05, SOL + .01)], 24)
    for i in range(16):
        a0, a1 = -90 + 30 + i * 300 / 16, -90 + 30 + (i + 1) * 300 / 16
        m.col(P(8.6, (a0 + a1) / 2, 5), (2 * 8.6 * math.sin(math.radians(a1 - a0) / 2) + .3, .8, 10), (a0 + a1) / 2 + 90)
    m.col((0, 0, 15), (11, 11, 10)), m.col((0, 0, 23.5), (5, 5, 7))
    m.col_rampe((0, -11.0, 0), (0, PY, SOL), 6.0, .5)


# ================================================================================================ 5. tente longue
@modele("selvent_tente_longue", "maison", "Dortoir des bergers : longue voûte sur cerceaux, porte au milieu, houlettes et cloches.", portes=portee(-9.3, cle="PeintO"))
def longue(m):
    X, W, hm = 21.0, 9.0, 9.0
    n = {0: 42, 1: 21, 2: 7}[m.lod]
    nv = {0: 10, 1: 6, 2: 4}[m.lod]

    def voute(x, t, k=0.0):
        c = math.cos(math.pi * t)
        return (x, -(W + k) * math.copysign(abs(c) ** .7, c), hm + (6.6 + k) * math.sin(math.pi * t) ** .8)
    grille(m, "Feutre", lambda u, v: voute(-X + 2 * X * u, v, 0 if m.lod else -.22 * (math.sin(math.pi * u * 7) ** 2 < .5)), n, nv, .34)
    for i in range(8):
        x = -X + 2 * X * i / 7
        m.tube("WoodB", [voute(x, j / 10, .28) for j in range(11)], .24, 4)
    for t, c in ((.28, "Bande"), (.72, "Bande"), (.5, "FeutreB")):
        grille(m, c, lambda u, v: voute(-X - .1 + (2 * X + .2) * u, t - .035 + .07 * v, .24), 12, 2, .14)
    grille(m, "FeutreG", lambda u, v: (lerp(X, -X, u), W, lerp(-.3, hm + .1, v)), 8, 1, .4)
    for a, b in ((-X, -4.2), (4.2, X)):
        grille(m, "FeutreG", lambda u, v: (lerp(a, b, u), -W, lerp(-.3, hm + .1, v)), 6, 1, .4)
        m.bc("Bande", (a + b) / 2, -W - .3, 4.6, b - a - .4, .16, 1.4)
        for i in range(0 if m.lod else 9):
            x = a + 1.2 + i * (b - a - 2.4) / 8
            m.toile("Indigo", [(x - .7, -W - .45, 4.6), (x, -W - .45, 5.2), (x + .7, -W - .45, 4.6), (x, -W - .45, 4.0)], [(0, 1, 2, 3)], .1)
        m.col(((a + b) / 2, -W, 4.5), (b - a, .6, 9.6))
    grille(m, "FeutreG", lambda u, v: (lerp(-4.3, 4.3, u), -W, lerp(SOL + 9.5, hm + 1.4, v)), 4, 1, .4)
    for s in (-1, 1):
        pts = [(s * X, *voute(0, i / 10)[1:]) for i in range(11)] + [(s * X, W, -.3), (s * X, -W, -.3)]
        m.toile("FeutreV", pts, [tuple(range(13))], .4)
        losange_ = [(s * (X + .3), -1.6, 8), (s * (X + .3), 0, 10.6), (s * (X + .3), 1.6, 8), (s * (X + .3), 0, 5.4)]
        m.toile("Ecru", losange_, [(0, 1, 2, 3)], .14)
        m.col((s * X, 0, 6), (.6, 2 * W, 12.6))
        for x in (s * 6.0, s * 14.0, s * 21.0):
            hauban(m, (x, -W * .93, hm + 2.6), x, -10.8)
            hauban(m, (x, W * .93, hm + 2.6), x, 10.8)
    huisserie(m, -W - .3, 6.6, SOL, 9.4, "Peint", "PeintO", .8)
    m.bc("Sol", 0, 0, SOL - .15, 2 * X, 2 * W, .3), m.bc("Wood", 0, 0, -1.6, 2 * X - .4, 2 * W - .4, 2.8)
    m.col((0, 0, -1.35), (2 * X, 2 * W, 3.3)), m.col((0, W, 4.5), (2 * X, .6, 9.6))
    m.col_rampe((0, -W, 10), (0, 0, 16), 2 * X, .6), m.col_rampe((0, W, 10), (0, 0, 16), 2 * X, .6)
    m.col_rampe((0, -11.0, 0), (0, -W - .3, SOL), 6.6, .5)
    for x, h in ((-17.5, 7.4), (-16.6, 6.8), (17.0, 7.2)):     # houlettes
        m.tube("WoodB", [(x, -10.4, 0), (x, -9.6, h), (x + .3, -9.6, h + .6), (x + .8, -9.6, h + .3)], .16, 5)
    for i in range(5):
        x = 7.0 + i * 1.2
        corde(m, (x, -9.5, 8.4), (x, -9.6, 7.2), .05)
        m.tour("Cuivre", [(.45, -.6), (.3, .1), (.05, .25)], 8, x, -9.6, 7.1)
    tonneau(m, -12.0, -10.2, 1.0, 2.4, "Bleu")
    m.point("berger", -7.0, -12.0, 0)


# ================================================================================================ 6. tente des contes
@modele("tente_des_contes", "salle_de_conte", "Tente ouverte sur une aire de tapis : grand auvent, coussins, théâtre d'ombres en peau éclairé par derrière.",
        maison=False, ouvert=True, maxi=30000)
def contes(m):
    def haut(x):
        return 20.0 + 2.6 * math.cos(math.pi * x / 14.0) ** 2 - max(0, abs(x) - 14) * .45
    n = {0: 36, 1: 18, 2: 8}[m.lod]
    X = 21.0
    grille(m, "Feutre", lambda u, v: (lerp(-X, X, u), lerp(-13.5, 4.0, v), lerp(13.0, haut(lerp(-X, X, u)), v) - 1.0 * math.sin(math.pi * v)), n, 5, .34)
    grille(m, "FeutreB", lambda u, v: (lerp(-X, X, u), lerp(4.0, 15.5, v), lerp(haut(lerp(-X, X, u)), 10.0, v) - 1.0 * math.sin(math.pi * v)), n, 4, .34)
    grille(m, "FeutreV", lambda u, v: (lerp(X - .2, -X + .2, u), 15.2 + .25 * math.sin(u * 40) * math.sin(math.pi * v), lerp(-.3, 10.1, v)), n, 2, .4)
    for s in (-1, 1):
        def pignon(u, v, s=s):
            t = u if s > 0 else 1 - u
            y = lerp(1.0, 15.3, t)
            z = lerp(haut(X), 10.0, (y - 4) / 11.5) if y > 4 else lerp(13.0, haut(X), (y + 13.5) / 17.5) - .9
            return (s * (X - .2), y, lerp(-.3, z - .5, v))
        grille(m, "FeutreV", pignon, 8, 1, .35)
        m.col((s * X, 8.2, 6), (.7, 14.4, 12))
        for y, z in ((-13.2, 13.0), (4.0, haut(X))):
            mat(m, s * X, y, z + .2, .4)
            hauban(m, (s * X, y, z), s * (X + 2.4), y - 2.6 if y < 0 else y)
    for x in (-14.0, 0, 14.0):
        mat(m, x, 4.0, haut(x) + .2, .48)
    for x in (-7.0, 7.0):
        mat(m, x, -13.2, 13.2, .32)
    grille(m, "Bande", lambda u, v: (lerp(-X, X, u), -13.65, 11.8 + 1.3 * v - .4 * abs(math.sin(math.pi * u * 6)) * (1 - v)), n, 1, .2)
    for i in range(0 if m.lod else 36):
        gland(m, (-X + .6 + i * 1.18, -13.7, 11.6), 1.0, ("Ocre", "Ecru", "Brique")[i % 3])
    m.col((0, 15.2, 5), (2 * X, .6, 10.4)), m.col_rampe((0, -13.5, 13.2), (0, 4.0, 21.0), 2 * X, .6), m.col_rampe((0, 15.5, 10.4), (0, 4.0, 21.0), 2 * X, .6)
    # aire de tapis
    for x, y, lx, ly, c, c2 in ((0, -5.0, 22, 14, "Brique", "Ocre"), (-14.5, -4.0, 9, 13, "Indigo", "Ecru"), (14.5, -4.0, 9, 13, "Prune", "Ocre"), (0, 6.0, 16, 7, "Indigo", "Brique")):
        m.bc(c, x, y, .1, lx, ly, .18), m.bc(c2, x, y, .14, lx - 1.2, ly - 1.2, .16), m.bc(c, x, y, .18, lx - 2.6, ly - 2.6, .16)
        S.losange_sol(m, c2, x, y, .28, lx * .18, ly * .2, 0)
    for i, (x, y) in enumerate(((-9, -8), (-5, -10), (0, -9), (5, -10.5), (9, -7.5), (-13, -3), (13, -2), (-7, -4), (7, -4), (-15, -8), (15, -8))):
        coussin(m, x, y, .25, ("Ocre", "Vert", "Prune", "Brique", "Indigo")[i % 5], 1.15)
    # théâtre d'ombres : cadre, peau tendue éclairée, silhouettes inventées
    y = 10.0
    for s in (-1, 1):
        m.poutre("Peint", (s * 6.4, y, -.5), (s * 6.4, y, 12.4), .6), m.col((s * 6.4, y, 6), (.8, .8, 12.4))
        grille(m, "Indigo", lambda u, v, s=s: (s * (6.6 + 3.4 * u), y + .3 * math.sin(u * 18), lerp(.1, 11.0, v)), 8, 1, .2)
    m.poutre("PeintO", (-10.2, y, 11.4), (10.2, y, 11.4), .5), m.poutre("Peint", (-6.4, y, 3.4), (6.4, y, 3.4), .5)
    m.bc("Glow", 0, y + .05, 7.3, 12.2, .12, 7.4)
    m.bc("Brique", 0, y, 1.6, 12.4, .5, 3.4), m.col((0, y, 6), (13, .7, 12))
    f = y - .12
    for pts in ([(-4.6, 3.7), (-2.6, 3.7), (-3.0, 6.0), (-2.2, 6.8), (-3.2, 8.2), (-4.0, 6.8), (-4.2, 5.8)],      # conteur
                [(.6, 5.0), (1.4, 3.7), (1.8, 5.0), (3.0, 5.0), (3.4, 3.7), (4.0, 5.2), (4.6, 7.6), (3.8, 7.0), (3.4, 6.2), (2.2, 7.4), (1.6, 6.2)]):   # bête à bosse
        m.toile("Crin", [(x, f, z) for x, z in pts], [tuple(range(len(pts)))], .08)
    m.toile("Crin", [(-.9 + .9 * math.cos(i * TAU / 10), f, 9.2 + (.9 if i % 2 == 0 else .4) * math.sin(i * TAU / 10)) for i in range(10)], [tuple(range(10))], .08)
    m.lumiere(0, 8.4, 7.2, 24, 1.2, (255, 170, 80))
    for x in (-13.0, 13.0):
        lanterne_pendue(m, x, -4.0, 10.6, 15.2, 1.4)
    coffre_peint(m, -15.5, 11.5, 0, 20, 4.4, 2.4, 2.0), etageres(m, 15.0, 13.2, 0, 0, 5.0)
    table_basse(m, 11.0, 4.0, 0, 1.8, 1.3)
    m.point("conteuse", 0, 5.0, .3), m.point("public", 0, -10.0, .3), m.point("entree", 0, -17.0, 0)


# ================================================================================================ 7. yourte blanche
BR, BZW = 17.8, 11.8
BY = yy(BR, 6.6)
BPROFIL = [(BR + 1.0, BZW - .45), (BR * .80, BZW + 8.6 * .34), (BR * .52, BZW + 8.6 * .68), (3.0, BZW + 8.6)]
BDEMI = math.degrees(math.asin(4.05 / BR))


def blanche_dedans(m):
    treillis(m, BR - .45, BZW, BDEMI, n=44)
    perches(m, BPROFIL, BR - .3, BZW, 3.0, 44)
    carpettes(m, BR - 1.4, SOL, ("Ecru", "Bleu", "Brique", "Vert"))
    for x, y, rz in ((-11.0, 4.0, 90 + 20), (0, 12.6, 0), (11.0, 4.0, 90 - 20)):
        lit_bas(m, x, y, SOL, rz, 8.4, 4.0, "Blanc", "Bleu")
    poele(m, 0, 1.0, SOL, BPROFIL[-1][1] - .2)
    for i in range(10):                                      # bouquets pendus à l'anneau de fumée
        a = i * 36 + 10
        bouquet(m, *P(3.3, a, 12.0 + (i % 3) * .7), BPROFIL[-1][1] - .4, ("Foliage", "FoliageB", "Fleur")[i % 3])
    etageres(m, -9.0, -9.6, SOL, -43), etageres(m, 9.0, -9.6, SOL, 43)
    table_basse(m, -5.0, -3.5, SOL, 2.0), coffre_peint(m, -7.0, 13.2, SOL, 28), coffre_peint(m, 7.0, 13.2, SOL, -28, cle="PeintB", genre=2)
    for x, y in ((4.5, -4.0), (6.2, -2.8), (-4.0, 5.0)):
        coussin(m, x, y, SOL + .1, "Bleu", 1.0)
    baratte(m, 12.4, -4.0, SOL)
    for i, a in enumerate((48, 90, 132)):
        tenture(m, BR - .6, a, 4.6, 4.6, 5.0, "Ecru", ("Bleu", "Vert"), i)
    for a in (150, 30):
        lanterne_pendue(m, *P(9.0, a, 10.0), 14.8, 1.3)
    m.point("guerisseuse", -3.0, -2.0, SOL), m.point("malade", 0, 9.0, SOL)


@modele("yourte_blanche", "yourte", "Yourte de soins, feutre blanc : trois lits, herbes pendues à l'anneau de fumée. Visitable.",
        dedans=blanche_dedans, portes=portee(BY, cle="PeintB"), maison=False, maxi=30000, ronde=True)
def blanche(m):
    yourte(m, BR, BZW, BZW + 8.6, 3.0, feutre="Blanc", toit="Blanc", frise="losanges", frise_cle="Bleu", frange=("Bleu", "Ecru"), pieces=0, cordes=16)
    for s in (-1, 1):
        mat(m, s * 7.0, -18.4, 9.4)
        m.poutre("WoodB", (s * 7.0, -18.4, 8.8), (s * 4.6, -18.0, 8.8), .24)
        bouquet(m, s * 5.6, -18.2, 6.4, 8.8)
    m.col_rampe((0, -20.0, 0), (0, BY, SOL), 6.6, .5)
    m.point("enseigne", 0, -20, 0)


# ================================================================================================ 8. yourte du guerrier
GY = yy(11.6, 6.6)


@modele("selvent_yourte_guerrier", "maison", "Yourte à toit pointu, couronne de lances au sommet, boucliers contre la paroi ; ronde.", portes=portee(GY), ronde=True)
def guerrier(m):
    demi, y, profil = yourte(m, 11.6, 9.8, 18.4, 1.4, feutre="FeutreB", toit="FeutreG", frise="creneaux", frise_cle="Brique", frange=("Brique", "Crin"), pieces=5, coiffe=True)
    for i in range(10):
        a = i * 36 + 18
        m.tube("WoodB", [P(2.6, a, 16.6), P(.5, a + 180, 21.4)], .14, 5)
        p = Vector(P(.5, a + 180, 21.4))
        d = (p - Vector(P(2.6, a, 16.6))).normalized()
        m.cyl("Etain", tuple(p), tuple(p + d * 1.3), .3, .02, 6)
        gland(m, tuple(p - d * .2), 1.0, "Ruban", .22)
    for i, a in enumerate((-132, -112, -68, -48, 0, 180, 215)):
        x, yb, z = P(12.3, a, 2.6)
        with m.a(x, yb, 0, a + 90):
            m.anneau("Trim", (0, 0, z), 1.7, .18, 16, 4, "Y")
            m.cyl(("Peint", "PeintB")[i % 2], (0, .12, z), (0, -.12, z), 1.65, n=16)
            m.cyl("PeintE", (0, -.1, z), (0, -.28, z), .75, n=12), m.cyl("Cuivre", (0, -.25, z), (0, -.55, z), .35, .1, 8)
            m.col((0, 0, z), (3.4, .6, 3.6))
    for s in (-1, 1):
        x = s * 5.6
        for k in range(3):
            m.tube("WoodB", [(x + (k - 1) * .9, -12.6, 0), (x - (k - 1) * .5, -11.6, 8.0)], .13, 5)
            m.cyl("Etain", (x - (k - 1) * .5, -11.6, 8.0), (x - (k - 1) * .58, -11.45, 9.1), .24, .02, 6)
        m.col((x, -12.1, 2.5), (2.4, 1.0, 5.0))
    m.col_rampe((0, -13.6, 0), (0, y, SOL), 6.6, .5)


# ================================================================================================ 9. séchoir à viande
@modele("selvent_sechoir_viande", "dependance", "Claies à trois étages couvertes de lanières, cendres et braises dessous.", ouvert=True)
def sechoir(m):
    for x in (-8.6, 0, 8.6):
        for y in (-4.0, 4.0):
            mat(m, x, y, 13.4 - abs(y) * .1, .3, "Wood")
        m.poutre("Wood", (x, -4.0, 12.8), (x, 4.0, 12.8), .26)
    for z in (5.0, 8.4, 11.8):
        for y in (-4.0, -1.4, 1.4, 4.0):
            m.poutre("WoodB", (-9.4, y, z), (9.4, y, z), .24)
            n = 20 if not m.lod else 6
            for i in range(n):
                x = -8.4 + i * 16.8 / (n - 1) + m.u(-.15, .15)
                if abs(x) < .4:
                    continue
                h, w = m.u(1.2, 2.3), .5 if not m.lod else 1.6
                m.toile(("Brique", "Cuir", "PeauxB")[(i + int(z)) % 3], [(x - w / 2, y, z), (x + w / 2, y, z), (x + w * .3, y + .1, z - h), (x - w * .4, y - .1, z - h * .9)], [(0, 1, 2, 3)], .14)
    for x in (-5.0, 4.4):
        m.tour("Craie", [(3.0, -.2), (2.2, .35), (.8, .6), (.05, .62)], 14, x, 0)
        for i in range(8):
            a = i * 45
            m.pierre("Charbon", (*P(3.0, a, 0, x, 0)[:2], .25), (1.0, .8, .6), a)
        for i in range(0 if m.lod else 7):
            m.pierre("Glow", (x + m.u(-1.2, 1.2), m.u(-1.2, 1.2), .6), (.5, .4, .25), m.u(0, 180))
        m.lumiere(x, 0, 1.6, 10, .6, (255, 130, 60))
    for s in (-1, 1):
        hauban(m, (s * 8.6, -4.0, 12.8), s * 9.6, -6.4), hauban(m, (s * 8.6, 4.0, 12.8), s * 9.6, 6.4)
    m.point("devant", 0, -7.5, 0)


# ================================================================================================ planche
seul, vue = S.seul, S.vue


def face(n, d, az, el, cz, foc=45, gens=()):
    return seul(n, d, az, el, cz, foc, gens)


CASES = [face("selvent_yourte_auvent", 84, 30, 17, 8, gens=((0, -16, 0),)),
         face("selvent_sellier", 80, -28, 17, 8, gens=((2, -11, 0),)),
         face("selvent_feutrier", 76, 26, 24, 5, gens=((3, -11, 0),)),
         face("selvent_tente_perches", 80, -30, 12, 15, gens=((5, -11, 0),)),
         face("selvent_tente_longue", 94, 30, 20, 6, gens=((5, -13, 0),)),
         face("tente_des_contes", 96, -22, 14, 9, gens=((10, -17, 0),)),
         vue([("tente_des_contes", 0, 0, 0)], (-3, -19, 9), (1, 6, 5), 19, ((-8, -2, .3), (6, 5, .3)), False),
         face("yourte_blanche", 100, 28, 20, 9, gens=((5, -21, 0),)),
         vue([("yourte_blanche", 0, 0, 0)], (2.5, -15.5, 11.0), (-1, 6, 4.0), 18, ((6, -3, SOL),), True),
         face("selvent_yourte_guerrier", 76, -26, 18, 9, gens=((4, -15, 0),)),
         face("selvent_sechoir_viande", 50, 32, 18, 6, gens=((3, -7, 0),)),
         vue([("selvent_tente_longue", -30, 8, 8), ("selvent_tente_perches", 4, 10, 0), ("selvent_yourte_guerrier", 30, 4, -20), ("selvent_sechoir_viande", -6, -18, 0)],
             (8, -96, 34), (0, 0, 8), 40, ((-4, -26, 0), (16, -16, 0)))]

if __name__ == "__main__":
    if "--planche" in ARGS:
        S.planche(CASES, "selvent_lot4.png", 4, (480, 400))
    else:
        S.produire(ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None, 4, "--vite" in ARGS)
