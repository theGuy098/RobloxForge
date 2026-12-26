"""Lot 3 : la maison du potier (deux toits décalés et grand four-bouteille, intérieur meublé) et la maison du sabotier (chalet de rondins)."""
import math

import val_daube_maisons_outils as O
from val_daube_maisons_outils import Matrix, Vector, cote, lerp, penche
from val_daube_village_maisons import tapis

MODELES, modele = O.catalogue()
TAU = math.tau

# ================================================================================================= 1. le potier
POTIER = dict(Wall=(214, 158, 116), WallB=(236, 214, 180), Accent=(72, 122, 96), AccentB=(196, 104, 60), Wood=(100, 70, 50), WoodB=(170, 128, 86), Roof=(150, 108, 88), RoofB=(82, 128, 104),
              Brique=((190, 104, 74), "Wall"), BriqueB=((150, 78, 58), "Wall"), Vernis=((70, 134, 112), "Divers"), Creme=((226, 206, 170), "Divers"), Bleu=((78, 112, 150), "Divers"),
              Argile=((150, 132, 118), "Divers"), Cru=((198, 178, 156), "Divers"), _mousse=.12)
PA = (-17, 6, -8, 9)
PH = 10.4
P_AV = [(-11.0, 9.4), (-8.6, 11.0), (1.0, 17.0)]
P_AR = [(12.2, 9.6), (9.6, 11.2), (.2, 21.6)]
FORMES = ([(.3, 0), (.62, .45), (.55, .95), (.3, 1.25), (.42, 1.45)], [(.24, 0), (.4, .5), (.62, .9), (.6, 1.0)], [(.4, 0), (.5, .5), (.44, 1.1), (.2, 1.4), (.22, 1.9), (.3, 1.95)],
          [(.35, 0), (.7, .3), (.72, .7), (.5, .95), (.52, 1.05)])


def pot(m, x, y, z, e=1.0, cle=None, forme=None, n=7):
    cle = cle or m.rng.choice(("Cuivre", "Cuivre", "Vernis", "Creme", "Bleu"))
    P = [(r * e, h * e) for r, h in (forme or m.rng.choice(FORMES))]
    m.tour(cle, P + [(P[-1][0] * .75, P[-1][1] - .06 * e)], n, x, y, z)


def jarre(m, x, y, z=0.0, h=3.6, cle="Cuivre"):
    """Grande jarre : panse ronde, bandes vernies, bourrelet."""
    r = h * .36
    m.tour(cle, [(r * .5, 0), (r * .86, h * .2), (r, h * .5), (r * .85, h * .75), (r * .5, h * .9), (r * .62, h), (r * .46, h), (r * .4, h * .9)], 14, x, y, z)
    m.anneau("Vernis", (x, y, z + h * .62), r * .95, h * .03, 14, 4)
    m.bloc(x, y, z, z + h, r * 1.7, r * 1.7)


def _potier_def(m):
    m.deforme = penche(14, .5, 24, .26, 83, portes=[(-8.6, -8)])


@modele("maison_potier", "Maison du potier : torchis orangé, deux toits décalés avec un rang de fenêtres entre eux, faîtage verni vert, grand four-bouteille de brique qui fume, étal de pots, allée en tessons.",
        POTIER, visitable=True, interieur="maison_potier_interieur", metier="potier", sol=(-17, 19, -8, 9))
def potier(m):
    _potier_def(m)
    x0, x1, y0, y1 = PA
    m.fondation(*PA)
    po, fs = (6.1, 10.7, .5, 9.2), [(1.6, 4.6, 4, 8.2), (14.4, 19.8, 4, 8.6)]
    with cote(m, "S", *PA) as L:
        m.mur("Wall", 0, L, .5, PH + 1.1, 1.3, [po] + fs, "WallB"), m.soubassement(0, L, 2.4, .55, sauf=[(po[0] - .8, po[1] + .8)])
        m.porte(*po, 1.3, "Accent", style="losange"), m.fenetre(*fs[0], 1.3, dedans=True), m.fenetre(*fs[1], 1.3, carreaux=(4, 3), fleurs=True, dedans=True)
        for x in (-.2, 12.4, L + .2):         # contreforts de terre arrondis
            m.hexa("Wall", [(x - 1.1, -1.9, 0), (x + 1.1, -1.9, 0), (x + 1.1, .2, 0), (x - 1.1, .2, 0)], [(x - .7, -.5, 9.2), (x + .7, -.5, 9.2), (x + .7, .2, 9.4), (x - .7, .2, 9.4)]), m.bloc(x, -.7, 0, 6, 2, 1.6)
        for i, x in enumerate((.9, 5.0, 11.4, 13.4, 21)):       # assiettes vernies scellées dans l'enduit
            m.tour(("Vernis", "Bleu", "Creme")[i % 3], [(.02, -.02), (.3, .0), (.62, .16), (.6, .24), (.02, .1)], 12, x, -.08, 9.3 if i in (1, 2) else 2.9 if i == 9 else 9.1, m=Matrix.Rotation(math.pi / 2, 4, "X"))
    with cote(m, "N", *PA) as L:
        f = (5, 9, 4.2, 8.2)
        m.mur("Wall", 0, L, .5, PH + 1.1, 1.3, [f], "WallB"), m.soubassement(0, L, 2.4, .5), m.fenetre(*f, 1.3, dedans=True), m.buches(12.4, -2.6, 8, 5)
    for c in "EO":
        with cote(m, c, *PA) as L:
            f = [(5.4, 9.0, 4.2, 8.4)] if c == "O" else []
            m.mur("Wall", 0, L, .5, PH, 1.3, f, "WallB"), m.soubassement(0, L, 2.4, .5)
            for f_ in f:
                m.fenetre(*f_, 1.3, dedans=True)
            g = (lambda y: y - y0) if c == "E" else (lambda y: y1 - y)
            for P in ([(-8, PH - .05), (1, PH - .05), (1, 16.7), (-8, 11.1)], [(.4, PH - .05), (9, PH - .05), (9, 11.6), (.4, 21.0)]):
                P = [(g(y), z) for y, z in P]
                P = P if c == "E" else P[::-1]
                m.ajoute("Wall", [(x, y, z) for y in (.02, 1.25) for x, z in P], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)])
            m.bloc(g(-3.4), .6, PH, 13.6, 8.4, 1.2), m.bloc(g(4.4), .6, PH, 14.6, 8, 1.2), m.bloc(g(2.2), .6, 14.6, 18.2, 4, 1.2)
            m.poutre("Wood", (.1, -.08, PH), (L - .1, -.08, PH), .5, .8, g=.03)
    # rang de fenêtres entre les deux toits
    with m.a(x0, .4):
        L = x1 - x0
        fh = [(1.4 + i * 4.3, 4.6 + i * 4.3, 17.6, 19.6) for i in range(5)]
        m.mur("Wall", 0, L, 15.2, 20.8, .9, fh, "WallB")
        for f in fh:
            m.fenetre(*f, .9, volets=None, carreaux=(2, 1))
        m.poutre("Wood", (0, -.1, 20.3), (L, -.1, 20.3), .5, .7, g=.03)
    kw = dict(rang=2.05, larg=1.75, forme="tuile", ep=.32, autre=.03)
    m.pan_courbe(x0 - 1.5, x1 + 1.3, P_AV, **kw), m.pan_courbe(x1 + 1.3, x0 - 1.5, P_AR, **kw)
    m.poutre("RoofB", (x0 - 1.6, .1, 22.2), (x1 + 1.4, .1, 22.2), 1.1, .7, g=.03)
    for i in range(9):          # faîtières vernies
        m.tour("Vernis", [(.34, 0), (.26, .35), (.42, .7), (.3, 1.0), (.03, 1.35)], 7, lerp(x0 - .8, x1 + .6, i / 8), .1, 22.4)
    for x in (x0 - 1.4, x1 + 1.2):
        for P in (P_AV, P_AR):
            for a, b in zip(P, P[1:]):
                m.poutre("Wood", (x, a[0], a[1] + .1), (x, b[0], b[1] + .1), .38, .95, g=.03)
    for i in range(8):
        x = lerp(x0 + .6, x1 - .6, i / 7)
        m.poutre("Wood", (x, -10.6, 9.5), (x, -7.6, 11.5), .4, .5)
    m.cheminee(-13.6, 5.6, 15, 27, 2.8, 2.8, 1, "Brique")
    # passage couvert et four-bouteille
    m.bc("Wall", 8.0, 3.2, 4.6, 5, 6, 9.6), m.bloc(8, 3.2, 0, 9.4, 5, 6), m.versant((5.8, -.8, 9.0), (10.6, -.8, 9.0), (10.6, 3.4, 11.8), (5.8, 3.4, 11.8), 1.6, 1.6, .3, forme="tuile")
    m.versant((10.6, 7.2, 9.0), (5.8, 7.2, 9.0), (5.8, 3.2, 11.8), (10.6, 3.2, 11.8), 1.6, 1.6, .3, forme="tuile")
    with m.a(13.2, 2.6):
        R = [(6.3, 0), (6.2, 2.4), (6.45, 2.6), (6.1, 3.0), (5.9, 6.5), (5.2, 10.5), (4.0, 15), (2.8, 19), (2.15, 23), (2.0, 27.4), (2.5, 27.8), (2.5, 28.6), (1.7, 28.7), (1.6, 26.5)]
        m.tour("Stone", [(6.6, O.FOND), (6.4, .2)], 20), m.tour("Brique", R, 22, module=lambda a, t, z: 1 + .012 * math.sin(a * 7 + z))
        def ray(z):
            for (a, za), (b, zb) in zip(R, R[1:]):
                if za <= z <= zb:
                    return lerp(a, b, (z - za) / (zb - za))
            return 2
        for z0, z1 in ((0, 4), (4, 7.5), (7.5, 11), (11, 14.5), (14.5, 18), (18, 23), (23, 28.6)):
            r = ray((z0 + z1) / 2)
            for q in (0, 45, 90, 135):
                m.bloc(0, 0, z0, z1, 2 * r * .98, 2 * r * .41, q)
        for z in (6.2, 11.4, 16.6, 21.8):
            m.anneau("Trim", (0, 0, z), ray(z) + .05, .13, 22, 4)
        for i in range(44):       # briques saillantes
            z, a = m.u(.6, 25), m.u(0, TAU)
            r = ray(z)
            with m.a(r * math.cos(a), r * math.sin(a), z, math.degrees(a)):
                m.bc(m.rng.choice(("Brique", "BriqueB")), 0, 0, 0, .3, 1.15, .5)
        for a0 in (-90, -30, 210):        # alandiers : bouches de feu
            a = math.radians(a0)
            with m.a(6.1 * math.cos(a), 6.1 * math.sin(a), 0, a0 + 90):
                m.bc("Brique", 0, -.5, 1.5, 3.4, 1.9, 3.0, g=.04), m.bloc(0, -.5, 0, 3, 3.4, 1.9)
                for i in range(7):
                    t = math.pi * i / 6
                    m.bc("BriqueB", 1.05 * math.cos(t), -1.5, 1.35 + 1.05 * math.sin(t), .5, .3, .5)
                m.bc("Charbon", 0, -1.44, 1.1, 1.7, .12, 1.9), m.bc("Glow", 0, -1.5, .75, 1.3, .12, .8)
                m.lumiere(0, -2.6, 1.4, 14, 1.1, (255, 150, 70))
        with m.a(4.35, -4.35, 0, 45):     # porte murée du four
            m.bc("BriqueB", 0, .3, 5.6, 2.8, 1.0, 4.4, g=.03), m.bc("Trim", 0, -.25, 6.4, 3.4, .14, .3), m.bc("Trim", 0, -.25, 4.6, 3.4, .14, .3)
    m.point("fumee_four", 13.2, 2.6, 29.5), m.buches(8.2, -7.6, 3.0, 3.2, 2.2)
    # étal sous l'auvent
    m.versant((-3.6, -12.6, 8.3), (5.6, -12.6, 8.3), (5.6, -9.0, 9.7), (-3.6, -9.0, 9.7), 1.6, 1.7, .3, forme="tuile")
    for x in (-3.0, 5.0):
        m.poteau(x, -12.0, 0, 8.3, .6)
    m.poutre("Wood", (-3.6, -12, 8.3), (5.6, -12, 8.3), .5, .6)
    for z, y, d in ((1.5, -11.2, 1.7), (3.0, -10.4, 1.5), (4.5, -9.8, 1.3)):
        m.bc("WoodB", 1.0, y, z, 7.2, d, .2), m.bloc(1.0, y, 0, z + .8, 7.2, d)
        for s in (-1, 1):
            m.bc("Wood", 1.0 + s * 3.3, y, z / 2, .3, d * .8, z)
        q = -2.1
        while q < 4.2:
            e = m.u(.6, .95)
            pot(m, q, y, z + .1, e)
            q += e * 1.75
    # arbre à pots, jarres, allée de tessons
    m.poteau(12.6, -13.6, -1, 8.6, .4, socle=False)
    for i in range(8):
        z, a = 2.2 + i * .8, i * 2.4
        x, y = 12.6 + 1.7 * math.cos(a), -13.6 + 1.7 * math.sin(a)
        m.poutre("Wood", (12.6, -13.6, z), (x, y, z + .5), .16)
        with m.a(x, y, z + .55, 0, Matrix.Rotation(math.pi, 4, "X")):
            pot(m, 0, 0, -.35, .8)
    for x, y, h, c in ((-15.4, -12.2, 4.2, "Cuivre"), (-12.7, -13.4, 3.2, "Vernis"), (-16.6, -15.6, 2.8, "Creme"), (16.8, -8.4, 3.8, "Cuivre"), (18.0, -11.6, 2.8, "Bleu")):
        jarre(m, x, y, 0, h, c)
    m.touffe("Foliage", (-12.7, -13.4, 3.1), .9, 26, .5, .9), m.touffe("Foliage", (-16.6, -15.6, 2.7), .8, 22, .5, .9)
    for i in range(6):
        m.fleur((-12.7 + m.u(-.7, .7), -13.8 + m.u(-.5, .3), 3.5 + m.u(0, .6)), .26)
    for i in range(12):        # allée : tessons vernis, jamais l'un sur l'autre
        for k in range(4):
            y, x = -20.8 + i * .9 + m.u(-.08, .08), -8.6 + (k - 1.5) * .92 + (.4 if i % 2 else 0) + .5 * math.sin(i * .5)
            a = m.u(.34, .42)
            with m.a(x, y, 0, m.u(-20, 20)):
                m.hexa(m.rng.choice(("Cuivre", "Vernis", "Creme", "Bleu", "Creme")), [(-a, -a * .9, -.4), (a, -a * .8, -.4), (a * .8, a, -.4), (-a * .9, a * .8, -.4)], [(-a, -a * .9, .14), (a, -a * .8, .14), (a * .8, a, .14), (-a * .9, a * .8, .14)])
    # fosse à argile et sa claie, clôture coiffée de pots
    with m.a(3.6, -17.6):
        for a, b in (((-4, -2.2), (4, -2.2)), ((-4, 2.2), (4, 2.2)), ((-4, -2.2), (-4, 2.2)), ((4, -2.2), (4, 2.2))):
            m.poutre("Wood", (*a, .3), (*b, .3), .5, 1.6)
        m.bx("Argile", -3.8, -2, -.6, 7.6, 4, 1.0), m.bloc(0, 0, -.6, .9, 8.4, 4.8)
        for i in range(5):
            m.pierre("Argile", (m.u(-3, 3), m.u(-1.3, 1.3), .6), (1.5, 1.2, .8), m.u(0, 90), .1)
        m.poutre("WoodB", (2.0, .5, .5), (3.4, 1.8, 4.6), .16), m.bc("Trim", 1.95, .45, .8, .8, .12, 1.0)
    P = [(-18.4, -21), (-11.6, -21)], [(-5.6, -21), (19, -21)], [(19, -21), (19, -13.6)]
    for a, b in P:
        m.palissade([a, b], 3)
        k = round(math.dist(a, b) / 4)
        for i in range(0, k + 1, 2):
            pot(m, lerp(a[0], b[0], i / k), lerp(a[1], b[1], i / k), 2.9, .75, forme=FORMES[1])
    m.point("etal", 1, -14.4, 0), m.point("four", 13.2, -7.4, 0), m.point("porte", -8.6, -10.6, .5)


@modele("maison_potier_interieur", "Atelier-logis du potier : tour à pied, étagères de pots crus, table à pétrir, bacs d'engobe, poêle de faïence, lit d'angle. À montrer de près.",
        dict(POTIER, _pieces=O.INTERIEUR, _mousse=0), groupe="maison_potier", visitable=True)
def potier_int(m):
    _potier_def(m)
    m.bx("Sol", -15.7, -6.7, .5, 20.4, 14.4, .12), m.bloc(-5.5, .5, .1, .62, 20.4, 14.4)
    for x in (-12.0, -5.2, 1.6):
        m.poutre("Wood", (x, -6.8, 11.4), (x, 7.8, 11.4), .8, .95, g=.03), m.bloc(x, .5, 10.9, 11.9, .8, 14.6), m.poutre("Wood", (x, .8, 11.6), (x, .8, 20.4), .7), m.bloc(x, .8, 11.6, 20.4, .7, .7)
        m.poutre("Wood", (x, -6.8, 11.9), (x, .5, 16.2), .55, .7), m.poutre("Wood", (x, 7.8, 12.4), (x, 1.0, 20.4), .55, .7)
    with m.a(0, 0, .62):
        # tour à pied
        with m.a(-12.5, -3.3, 0, 90):
            for sx in (-1, 1):
                for sy in (-1, 1):
                    m.poutre("Wood", (sx * 1.7, sy * 1.3, 0), (sx * 1.6, sy * 1.2, 3.0), .32)
            m.bc("WoodB", 0, 0, 3.05, 4.0, 3.0, .22, g=.02), m.tour("Wood", [(1.35, .35), (1.35, .6), (.2, .62)], 14), m.cyl("Trim", (0, 0, .2), (0, 0, 3.5), .12, n=6)
            m.tour("Creme", [(.85, 3.4), (.85, 3.55), (.02, 3.56)], 14), m.tour("Argile", [(.3, 3.55), (.6, 3.9), (.55, 4.5), (.38, 4.75), (.5, 4.95), (.4, 4.95), (.3, 4.6)], 12)
            m.bol(-1.4, .7, 3.16, .4), m.bc("Cloth", 1.3, -.6, 3.2, .9, .6, .1, 15), m.bloc(0, 0, 0, 3.3, 4, 3), m.tabouret(0, 2.6)
        # pots crus au mur du fond
        for k in range(3):
            z = 2.9 + k * 1.9
            with m.a(-6.2, 7.7, z):
                m.bc("WoodB", 0, -.7, 0, 9.6, 1.4, .2, g=.02), m.bloc(0, -.7, -.2, 1.4, 9.6, 1.4)
                for s in (-4.5, 0, 4.5):
                    m.bc("Wood", s, -.1, .5 if k < 2 else .2, .3, .2, 2.2 if k < 2 else 1.2), m.poutre("Wood", (s, 0, -.9), (s, -1.1, -.1), .18)
                q = -4.3
                while q < 4.4:
                    e = m.u(.7, .95)
                    pot(m, q, -.7, .1, e, ("Cru", "Cru", "Argile", "Creme")[m.rng.randrange(4)] if k else None, n=8)
                    q += e * 1.4
        # table à pétrir, bacs d'engobe
        m.table(-1.6, 5.4, 6.4, 2.8, 0, treteau=False)
        for x, y, s in ((-3.6, 5.2, 1.3), (-2.0, 5.9, 1.0), (-1.2, 4.9, .8)):
            m.pierre("Argile", (x, y, 3.2 + s * .3), (s, s * .8, s * .7), m.u(0, 60), .08)
        m.poutre("Trim", (.2, 4.6, 3.3), (1.2, 6.2, 3.3), .06), m.cyl("WoodB", (-.2, 5.9, 3.45), (1.3, 5.6, 3.45), .2, n=8)
        for i, c in enumerate(("Vernis", "Bleu", "Creme")):
            with m.a(3.4, -5.4 + i * 1.95):
                m.tour("WoodB", [(.75, 0), (.85, 1.5), (.72, 1.5), (.7, 1.2)], 12), m.tour(c, [(.74, 1.2), (.02, 1.26)], 12, bouchons=False), m.poutre("WoodB", (.3, .2, 1.1), (.7, .5, 2.5), .1), m.bloc(0, 0, 0, 1.6, 1.6, 1.6)
        # bouche du four dans le mur est
        with m.a(4.7, 3.4, 0, -90):
            m.bc("Brique", 0, -.6, 3.2, 5.4, 1.2, 6.4, g=.03), m.bloc(0, -.6, 0, 6.4, 5.4, 1.2)
            for i in range(9):
                t = math.pi * i / 8
                m.bc("BriqueB", 1.6 * math.cos(t), -1.3, 2.7 + 1.6 * math.sin(t), .62, .4, .62)
            m.bc("Charbon", 0, -1.22, 2.2, 2.7, .1, 3.4), m.bc("Glow", 0, -1.3, .95, 2.3, .16, .3), m.lumiere(0, -3, 2.6, 22, 1.6, (255, 150, 70))
            for i in range(7):
                m.flamme(-.9 + i * .3, -1.34, 1.0, m.u(1.0, 1.5) if i % 2 else m.u(1.7, 2.3), .24)
            for i in range(26):       # briques en relief
                x, z = m.u(-2.3, 2.3), .4 + .56 * m.rng.randrange(11)
                if math.hypot(x, max(0, z - 2.7)) > 2.35:
                    m.bc(m.rng.choice(("Brique", "BriqueB")), x, -1.2, z, 1.1, .22, .48)
            m.bc("StoneB", 0, -.75, 6.5, 6, 1.6, .3, g=.02), m.bc("Trim", 0, -1.5, .7, 3.4, .7, .2)
        # coin à vivre
        m.lit(-13.3, 3.9, 0, 0, 7.0, 4.0), m.coffre(-10.2, 6.6, 0, 0, (2.4, 1.5, 1.6)), tapis(m, -8.6, 2.0, 4.6, 4.0, "AccentB")
        m.table(-1.2, -4.6, 4.2, 2.6, 0), m.chaise(-1.2, -2.4, 0), m.chaise(1.8, -4.6, -90), m.cruche(-1.8, -4.4, 3.2, .8, "Vernis"), m.bol(-.4, -4.9, 3.2, .4, "Bleu"), m.miche(-.7, -3.9, 3.2, .5), m.bougie(-2.6, -5.1, 3.2)
        m.sac(-15.0, -5.6), m.seau(-7.6, -5.8), m.panier(4.0, .8, 0, None)
    m.pendus(-5.2, -3.4, 10.9, 1.6, "oignons", 2), m.pendus(1.6, 5, 10.9, 1.6, "herbes", 2)
    with m.a(-5.2, 0, 10.9):
        m.falot(1.5)
    m.lumiere(-6, 3, 9, 22, 1.2)
    m.point("tour", -10.2, -3.3, .6), m.point("four", 1.2, 3.4, .6), m.point("table", 2.6, -2.4, .6), m.point("lit", -10.4, 3, .6)


# ================================================================================================= 2. le sabotier
SABOT = dict(Wall=(204, 170, 122), Accent=(158, 66, 44), AccentB=(196, 92, 60), Wood=(118, 82, 54), WoodB=(188, 142, 92), Roof=(138, 120, 100), RoofB=(112, 98, 84),
             Rondin=((168, 120, 76), "Wood"), Bout=((214, 176, 126), "Divers"), Aulne=((218, 164, 104), "Divers"), Creux=((70, 48, 34), "Divers"), Peint=((158, 66, 44), "Divers"), Vert=((88, 124, 80), "Divers"),
             _pieces=dict(Paille="Divers"), _mousse=.34)


def sabot(m, x, y, z, rz=0.0, e=1.0, cle="Aulne", n=8):
    """Un sabot (bout vers +Y local), long d'environ 2.1 x e."""
    S = [(-1.0, .2, .1, .72), (-.86, .36, .0, .92), (-.5, .44, .0, .84), (0, .46, .02, .8), (.35, .47, .05, .74), (.7, .4, .12, .6), (.95, .22, .3, .6), (1.12, .05, .56, .68)]
    if n < 8:                # petit sabot d'étagère
        S = [S[i] for i in (0, 2, 4, 6, 7)]
    k_ = 8 if n > 8 else 6
    with m.a(x, y, z, rz, e=e):
        P = []
        for t, w, b, h in S:
            for i in range(n):
                a = TAU * i / n
                P.append((w * math.cos(a), t, lerp(b, h, .5 + .5 * math.sin(a))))
        F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(S) - 1) for i in range(n)]
        m.ajoute(cle, P, F + [tuple(range(n))[::-1], tuple((len(S) - 1) * n + i for i in range(n))])
        Q = [(.3 * math.cos(TAU * i / k_), -.42 + .46 * math.sin(TAU * i / k_), .87 - .05 * math.sin(TAU * i / k_)) for i in range(k_)]
        m.ajoute("Creux", Q + [(0, -.42, .7)], [tuple(range(k_))] + [((i + 1) % k_, i, k_) for i in range(k_)])


def rondins(m, L, z0, z1, r=.62, ouv=(), prol=1.2):
    """Mur de rondins empilés (repère du mur, axe à y = r), bouts croisés qui dépassent, bois de bout clair."""
    n = round((z1 - z0) / (r * 1.86))
    p = (z1 - z0) / n
    for i in range(n):
        z = z0 + (i + .5) * p
        S, a = [], -prol * m.u(.8, 1.1)
        for o in sorted(o for o in ouv if o[2] - .2 < z < o[3] + .2):
            S.append((a, o[0]))
            a = o[1]
        S.append((a, L + prol * m.u(.8, 1.1)))
        for a, b in S:
            m.cyl("Rondin", (a, r, z), (b, r, z), r * m.u(.96, 1.04), n=7)
            for x, s in ((a, -1), (b, 1)):
                if x < 0 or x > L:
                    bout(m, (x + s * .03, r, z), r * .8, s)


def bout(m, c, r, s, axe="X", n=7):
    """Bois de bout clair : pastille fermée, à peine bombée."""
    P = [(0, r * math.cos(TAU * i / n), r * math.sin(TAU * i / n)) for i in range(n)] + [(-.12 * s, 0, 0)]
    P = [(c[0] + a, c[1] + b, c[2] + d) if axe == "X" else (c[0] + b, c[1] + a, c[2] + d) for a, b, d in P]
    m.ajoute("Bout", P, [tuple(range(n))] + [((i + 1) % n, i, n) for i in range(n)])


@modele("maison_sabotier", "Maison du sabotier : chalet de rondins au large pignon, balcon à planches découpées, toit de tavaillons lestés de pierres, atelier ouvert, sabot géant fleuri et sabots partout.",
        SABOT, metier="sabotier", sol=(-12, 12, -6, 11))
def sabotier(m):
    m.deforme = penche(30, 0, 30, .14, 97, portes=[(4.6, -6)])
    A = (-12, 12, -6, 11)
    h1, h2, zf = 10.2, 18.0, 27.0
    m.fondation(*A, .5, 1.0)
    po, f1, at = (14.3, 18.9, .5, 9.1), (20.4, 23, 4, 7.8), (1.6, 11.6, .5, 8.6)
    # rez-de-chaussée : rondins ; l'atelier est une niche ouverte, fermée au fond
    with cote(m, "S", *A) as L:
        rondins(m, L, .5, h1, ouv=[at, po, f1])
        for a, b, z0, z1 in ((0, 1.6, .5, h1), (11.6, 14.3, .5, h1), (18.9, L, .5, h1), (1.6, 11.6, 8.6, h1), (14.3, 18.9, 9.1, h1)):
            m.bloc((a + b) / 2, .6, z0, z1, b - a, 1.2)
        m.porte(*po, 1.3, "Accent", dedans=False, lanterne=False, style="clous"), m.fenetre(*f1, 1.3, volets=None, carreaux=(2, 2), fleurs=True)
        for x in (at[0], at[1]):
            m.poutre("Wood", (x, .6, .5), (x, .6, 8.8), .7, 1.4, haut=(1, 0, 0))
        m.poutre("Wood", (at[0] - .6, .4, 8.9), (at[1] + .6, .4, 8.9), .9, 1.0, g=.03), m.poutre("Wood", (at[1], .3, 6.4), (at[1] - 2, .3, 8.6), .4), m.poutre("Wood", (at[0], .3, 6.4), (at[0] + 2, .3, 8.6), .4)
        # niche
        d = 7.6
        m.bx("WoodB", at[0], d, .5, 10, .3, 9.4), m.bloc(6.6, d, .5, 9.6, 10, .4)
        for x in (at[0] - .1, at[1] - .1):
            m.bx("WoodB", x, 1.1, .5, .25, d - 1, 9.4), m.bloc(x + .1, d / 2 + .5, .5, 9.6, .4, d - 1)
        m.bx("WoodB", at[0], .8, .5, 10, d - .6, .12), m.bx("Wood", at[0], .8, 9.6, 10, d - .6, .3)
        with m.a(4.2, 3.2, .62, 24):          # banc à planer
            m.bc("WoodB", 0, 0, 1.9, 1.3, 5.6, .35, g=.02), m.bloc(0, 0, 0, 2.2, 1.3, 5.6)
            for sx in (-1, 1):
                for y in (-2.2, 2.2):
                    m.poutre("Wood", (sx * .75, y, 0), (sx * .4, y * .9, 1.8), .3)
            m.poutre("Wood", (0, 1.2, .6), (0, .7, 3.6), .3), m.bc("Wood", 0, .7, 3.6, 1.3, .6, .6), sabot(m, 0, .2, 2.1, 180, .8), m.bc("Trim", 0, -1.4, 2.2, 1.6, .2, .1)
        for k in range(3):                     # étagères de sabots au fond
            z = 3.4 + k * 1.75
            m.bc("WoodB", 6.6, d - .8, z, 9.4, 1.5, .2), m.bloc(6.6, d - .8, z - .1, z + .8, 9.4, 1.5)
            for i in range(9):
                sabot(m, 2.5 + i * 1.02, d - .9, z + .1, 180 + m.u(-5, 5), .72 * (1 - .12 * k), ("Aulne", "Aulne", "Peint", "Vert")[m.rng.randrange(4)], 6)
        m.tour("Wood", [(1.0, .5), (.95, 2.6), (.02, 2.7)], 9, 9.4, 3.0), m.bloc(9.4, 3, .5, 2.6, 1.8, 1.8), m.bc("Trim", 9.6, 3.0, 3.0, .7, .25, .5, 20), m.poutre("WoodB", (9.4, 3.0, 3.1), (8.0, 2.4, 3.9), .16)
        for i in range(26):                    # copeaux
            x, y = m.u(2.4, 10.4), m.u(-1.4, 5)
            m.anneau("Aulne", (x, y, .74), m.u(.16, .28), .035, 6, 3, "X" if i % 2 else "Y", 0, 4.6) if i < 14 else m.bc("Aulne", x, y, .66 if y > .8 else .1, .5, .25, .06, m.u(0, 180))
        m.lumiere(6.6, 2.4, 7.6, 18, 1.2)
        with m.a(6.6, 2.4, 9.5):
            m.falot(1.1)
    for c in "ENO":
        with cote(m, c, *A) as L:
            f = [(L / 2 - 2, L / 2 + 2, 4, 8)]
            rondins(m, L, .5, h1, ouv=f), m.bloc(L / 2, .6, .5, h1, L, 1.2), m.fenetre(*f[0], 1.3, volets="Accent", carreaux=(3, 2))
            m.soubassement(0, L, 1.4, .3) if c != "N" else m.buches(1, -2.8, 7, 4.6)
    # étage de planches
    for c in "SENO":
        with cote(m, c, *A) as L:
            o = {"S": [(4.4, 7.8, 12.6, 16.6), (10.0, 14.0, 11.0, 18.4), (16.2, 19.6, 12.6, 16.6)], "N": [(10, 14, 12.6, 16.6)]}.get(c, [(L / 2 - 1.8, L / 2 + 1.8, 12.6, 16.4)])
            m.poutre("Wood", (-.6, .3, h1 + .3), (L + .6, .3, h1 + .3), 1.2, .9, g=.03)
            m.mur("Wood", 0, L, h1, h2 + (.8 if c in "EO" else 0), .9, o)
            n = round(L / 1.45)
            for i in range(n):
                a, b = L * i / n, L * (i + 1) / n
                S, z = [], h1 + .7
                for q in o:
                    if a < q[1] - .1 and b > q[0] + .1:
                        S.append((z, q[2]))
                        z = q[3]
                S.append((z, h2))
                for p, q in S:
                    m.bx("WoodB", a + .03, -.16 - m.u(0, .06), p, b - a - .06, .2, q - p)
            for q in o:
                m.fenetre(*q, .9, volets="Accent" if c == "S" else None, carreaux=(2, 4) if q[3] > 18 else (2, 2), fleurs=False, angle=6)
    # pignons : planches et cœur découpé
    for c in "SN":
        with cote(m, c, *A) as L:
            n = 16
            hz = lambda x: zf - .4 - abs(x - L / 2) / (L / 2) * (zf - h2)
            for i in range(n):
                a, b = L * i / n, L * (i + 1) / n
                m.hexa("WoodB", [(a + .03, -.14, h2 - .05), (b - .03, -.14, h2 - .05), (b - .03, .7, h2 - .05), (a + .03, .7, h2 - .05)],
                       [(a + .03, -.14, hz(a) + .3), (b - .03, -.14, hz(b) + .3), (b - .03, .7, hz(b) + .3), (a + .03, .7, hz(a) + .3)])
            for i in range(3):
                z0, z1 = h2 + i * 2.7, h2 + (i + 1) * 2.7
                m.bloc(L / 2, .3, z0, z1, L * (1 - (i + .5) / 3.2), .9)
            m.poutre("Wood", (0, -.25, h2), (L, -.25, h2), .5, .8, g=.03)
            m.poutre("Wood", (L / 2, -.25, h2 + .4), (L / 2, -.25, zf - 1), .5, .7, haut=(1, 0, 0))
            for s in (-1, 1):
                m.poutre("Wood", (L / 2 + s * 5.6, -.25, h2 + .4), (L / 2 + s * .4, -.25, h2 + 5.4), .45, .6)
                if c == "S":
                    m.fenetre(L / 2 + s * 2.6 - .9, L / 2 + s * 2.6 + .9, h2 + 1.2, h2 + 3.2, volets=None, applique=True, carreaux=(2, 2))
    # balcon
    b0, b1, yb = -12.6, 12.6, -10.2
    m.bx("WoodB", b0, yb, h1 + .55, b1 - b0, 4.5, .35), m.bloc(0, -8, h1, h1 + .9, b1 - b0, 4.4)
    for i in range(7):
        x = lerp(b0 + .5, b1 - .5, i / 6)
        m.poutre("Wood", (x, yb - .3, h1 + .3), (x, -5.4, h1 + .3), .5, .6)
        if i in (0, 3, 6):
            m.poutre("Wood", (x, yb + .5, h1), (x, -6.2, h1 - 3.6), .5, .6, arc=-.4)
            m.poutre("Wood", (x, yb + .2, h1 + .8), (x, yb + .2, h2 + 1.2 + (4.4 if i == 3 else 0)), .5), m.bloc(x, yb + .2, h1, h2, .7, .7)
    for z in (h1 + 1.2, h1 + 4.2):
        m.poutre("Wood", (b0, yb + .1, z), (b1, yb + .1, z), .3, .34)
    n = 20
    for i in range(n):        # planches découpées en balustre
        x, w = lerp(b0 + .3, b1 - .3, (i + .5) / n), 1.12
        P = [(-w / 2, 0), (w / 2, 0), (w / 2, .5), (w * .22, .95), (w / 2, 1.4), (w / 2, 2.0), (w * .3, 2.4), (w / 2, 2.75), (w / 2, 3), (-w / 2, 3), (-w / 2, 2.75), (-w * .3, 2.4), (-w / 2, 2.0), (-w / 2, 1.4), (-w * .22, .95), (-w / 2, .5)]
        k = len(P)
        F = [(0, 1, 2, 15), (15, 2, 3, 14), (14, 3, 4, 13), (13, 4, 5, 12), (12, 5, 6, 11), (11, 6, 7, 10), (10, 7, 8, 9)]
        m.ajoute("Accent", [(x + a, y, h1 + 1.2 + b) for y in (yb - .1, yb + .06) for a, b in P], F + [tuple(q + k for q in f)[::-1] for f in F] + [(i_, i_ + k, (i_ + 1) % k + k, (i_ + 1) % k) for i_ in range(k)])
    m.bloc(0, yb, h1, h1 + 4.4, b1 - b0, .5)
    for s in (-1, 1):
        m.garde_corps((s * (b1 - .1), yb + .2), (s * (b1 - .1), -6), 3.4, h1 + .9)
    for x in (-8.2, -2.8, 2.8, 8.2):
        m.jardiniere(x, yb - .5, h1 + 3.5, 3.6)
    # grand toit bas, planches de rive, pierres
    with m.a(0, 0, 0, 90):
        P = [(-16.2, h2 - 2.6), (-12, h2 + .3), (0, zf + .1)]
        kw = dict(rang=2.1, larg=2.0, ep=.3, autre=.3)
        m.pan_courbe(-11.8, 13.0, P, **kw), m.pan_courbe(13.0, -11.8, [(-a, b) for a, b in P], **kw), m.faitage((-11.9, 0, zf + .85), (13.1, 0, zf + .85), 1.3, .75)
        for x in (-11.9, 13.1):
            for s in (-1, 1):
                for a, b in zip(P, P[1:]):
                    m.poutre("Accent" if x < 0 else "Wood", (x, s * a[0], a[1] + .1), (x, s * b[0], b[1] + .1), .36, 1.15, g=.02)
        for s in (-1, 1):       # perches et pierres qui tiennent les tavaillons
            for t in (.3, .68):
                y, z = lerp(-12, 0, t), lerp(h2 + .3, zf + .1, t) + .95
                m.poutre("Wood", (-11, s * y, z), (12.4, s * y, z), .34, .34, g=.05)
                for i in range(6):
                    m.pierre("Stone", (-9.4 + i * 4.1 + m.u(-.9, .9), s * (y - .55), z + .12), (m.u(1.2, 1.8), 1.2, .9), m.u(0, 60), .1)
        for i in range(5):      # pannes qui sortent du pignon
            y = lerp(-11.4, 11.4, i / 4)
            z = zf - .5 - abs(y) / 12 * (zf - h2 - .2)
            m.poutre("Wood", (-11.4, y, z), (-5.6, y, z), .6, .8)
    m.cheminee(-5.4, 6.6, 19, 32.5, 3.2, 3.2, 1)
    # sabot géant fleuri
    with m.a(14.4, -16.0, .0, 200):
        sabot(m, 0, 0, 0, 0, 3.6, "Aulne", 12), m.bloc(0, 0, 0, 2.8, 3.2, 7.4), m.touffe("Foliage", (0, -1.5, 2.9), 1.5, 60, .5, .8)
        for i in range(16):
            m.fleur((m.u(-1.2, 1.2), -1.5 + m.u(-1.4, 1.4), 3.6 + m.u(0, .7)), .3)
    # enseigne : paire de sabots pendue
    m.poutre("Trim", (12.2, -6.2, 9.4), (15.6, -8.2, 9.4), .16), m.bloc(14, -7.2, 9.2, 9.6, 3.6, .3, -30)
    for s, z in ((-.5, 6.9), (.5, 6.5)):
        m.poutre("Paille", (14.9 + s, -7.8 + s * -.55, 9.4), (14.9 + s, -7.8 + s * -.55, z + .8), .07), sabot(m, 14.9 + s, -7.8 - s * .55, z, 60, 1.0, "Peint")
    # billes d'aulne, chevalet, séchoir à sabots, clôture
    for i, (x, z) in enumerate(((-18.2, .7), (-16.8, .7), (-15.4, .7), (-17.5, 1.9), (-16.1, 1.9), (-16.8, 3.1))):
        a, b = -5 + m.u(-.5, .5), 5 + m.u(-.5, .5)
        m.cyl("Rondin", (x, a, z), (x, b, z), .7, .66, 9), bout(m, (x, a - .03, z), .56, -1, "Y"), bout(m, (x, b + .03, z), .53, 1, "Y")
    m.bloc(-16.8, 0, 0, 2.6, 4.4, 10), m.bloc(-16.8, 0, 2.6, 3.7, 1.6, 10)
    with m.a(-8.4, -14.6, 0, 12):
        for x in (-1.6, 1.6):
            for s in (-1, 1):
                m.poutre("Wood", (x, s * 1.3, 0), (x, -s * .7, 3.6), .34)
        m.cyl("Rondin", (-3, 0, 2.8), (3, 0, 2.8), .62, n=9), bout(m, (-3.03, 0, 2.8), .52, -1), bout(m, (3.03, 0, 2.8), .52, 1)
        m.bc("Trim", .8, 0, 3.7, .06, 3.6, .5), m.poutre("WoodB", (.8, -1.8, 3.5), (.8, -1.8, 4.6), .16), m.poutre("WoodB", (.8, 1.8, 3.5), (.8, 1.8, 4.6), .16), m.bloc(0, 0, 0, 3.4, 6, 1.8)
    m.touffe("Aulne", (-8.0, -13.0, .1), 1.3, 26, .5, .3)
    for x in (-1.6, 5.4):
        m.poteau(x, -17.4, 0, 5.2, .35, socle=False)
    for k, z in enumerate((1.6, 3.2, 4.8)):
        m.poutre("WoodB", (-2, -17.4, z), (5.8, -17.4, z), .3, .3)
        for i in range(8 - k):
            sabot(m, -1.0 + i * .84 + k * .3, -17.3, z + .12, 180, .66, ("Aulne", "Aulne", "Peint", "Vert")[m.rng.randrange(4)], 6)
    m.bloc(1.9, -17.4, 0, 5.4, 8, .8)
    m.dalles([(5.0, -11.4, 1.3), (7.6, -13.6, 1.2), (8.0, -16.2, 1.3), (7.6, -18.8, 1.2)])
    m.palissade([(-19, -21), (5.4, -21)], 2.8, "Rondin"), m.palissade([(10.4, -21), (18.8, -21)], 2.8, "Rondin")
    m.banc(8.8, -7.6, 3.6, z=0), m.point("sabotier", -5.6, -2.6, .6), m.point("sabot_geant", 12.4, -19, 0), m.point("porte", 4.6, -9, .5)
