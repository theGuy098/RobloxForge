"""Lot 5 de Hautépine : maisons de priorité 2 (archer, miel, cordière, tronc, tanneur), fumoir, remise et maison des soins (visitable).
Production (les six modules, pour garder les entrées des lots 1 à 4) :
sh tools/blender/file4.sh art/blender/carte/hautepine.py -- --modules hautepine_lot1,hautepine_lot2,hautepine_lot3,hautepine_lot4,hautepine_lot5,hautepine_lot6 --lot 5"""
import math

import hautepine_lot3 as L3
import hautepine_outils as H
import hautepine_planches as PL
from hautepine_lot3 import BASE, DEDANS, MAISON, bas_fen, murs, pignon, pignons_x, porte_centre, profil_z, sol_planches, souche_billot, toit_y
from hautepine_outils import D, TAU, Matrix, Vector, cote

MODELES, modele = H.catalogue()


# ------------------------------------------------------------------------------------------------- petit outillage
def arc(m, x, y, z, h=4.4, ry=0.0):
    """Arc de chasse pendu à plat contre un mur (plan XZ) : branche courbe et corde."""
    with m.a(x, y, z, 0, Matrix.Rotation(math.radians(ry), 4, "Y")):
        P = [(.9 * math.sin(math.pi * i / 8) - .45 + (.18 if i in (0, 8) else 0), 0, h * (i / 8 - .5)) for i in range(9)]
        D.tube(m, "Coupe", P, lambda t: .08 + .1 * math.sin(math.pi * t), 5, m.T)
        m.tube("Paille", [P[0], P[-1]], .035, 4)


def linge(m, a, b, couleurs=("Cloth", "Cloth", "AccentB"), l=1.7, h=2.2):
    """Corde à linge entre deux points et quelques pièces de toile."""
    a, b = Vector(a), Vector(b)
    D.tube(m, "Paille", [tuple(a.lerp(b, i / 8) - Vector((0, 0, .45 * math.sin(math.pi * i / 8)))) for i in range(9)], .06, 4, m.T)
    d = (b - a).normalized()
    for i, c in enumerate(couleurs):
        t = (i + .7) / (len(couleurs) + .4)
        p = a.lerp(b, t) - Vector((0, 0, .45 * math.sin(math.pi * t)))
        q, r = p - d * l / 2, p + d * l / 2
        hh = h * m.u(.7, 1.1)
        m.toile(c, [tuple(q), tuple(r), tuple(r + Vector((0, .18, -hh))), tuple(q + Vector((0, -.14, -hh * .92)))], [(0, 1, 2, 3)], .08)


def jardiniere(m, x, y, z, w=3.0, cle="Fleur"):
    m.bx("WoodB", x - w / 2, y - .45, z, w, .9, .7, .04)
    for i in range(int(w * 2)):
        p = (x - w / 2 + .3 + i * .5, y + m.u(-.2, .2), z + .7)
        m.coussin(*p, m.u(.28, .42), "Foliage", .45)
        m.fleur((p[0], p[1] - .15, p[2] + m.u(.4, .8)), m.u(.22, .34), cle)


def ruche(m, x, y, z, e=1.0, col=True):
    """Ruche de paille en cloche, boudins visibles, trou d'envol."""
    with m.a(x, y, z, e=e):
        P = [(1.0, 0), (1.12, .35), (1.0, .5), (1.08, .85), (.94, 1.0), (.96, 1.3), (.76, 1.45), (.7, 1.75), (.42, 1.95), (.02, 2.1)]
        m.tour("Paille", P, 12)
        m.bc("Charbon", 0, -1.06, .2, .5, .16, .26)
        m.tour("Coupe", [(.14, 2.05), (.02, 2.4)], 6)
    if col:
        m.bloc(x, y, z, z + 1.8 * e, 1.8 * e, 1.8 * e)


def rouleau(m, x, y, z, r=1.1, axe="Y", n=4):
    """Rouleau de corde de liber."""
    for i in range(n):
        o = (i - (n - 1) / 2) * .2
        c = (x + (o if axe == "X" else 0), y + (o if axe == "Y" else 0), z + (o if axe == "Z" else 0))
        m.anneau("Paille", c, r * m.u(.9, 1.06), .14, 7 if m.lod else 14, 4, axe)


def cuve(m, x, y, r=2.0, h=2.4, cle="Etain"):
    """Cuve de tanneur : douves cerclées et jus sombre."""
    m.tour("WoodB", [(r * .94, -.2), (r, h), (r * .84, h), (r * .82, .3)], 16, x, y, 0, bouchons=False)
    m.tour("WoodB", [(.02, -.2), (r * .94, -.2)], 16, x, y, 0, bouchons=False)
    m.tour(cle, [(r * .86, h - .45), (.02, h - .42)], 16, x, y, 0, bouchons=False)
    for z in (.45, h - .5):
        m.anneau("Trim", (x, y, z), r * (.96 + .04 * z / h), .1, 16, 4, "Z")
    for w in (0, 45):
        m.bloc(x, y, 0, h, 1.7 * r, 1.7 * r, w)


def auvent_porte(m, y, z, w=4.8, av=3.0):
    """Petit auvent de porte sur deux liens ; y = nu du mur, z = bas de l'égout."""
    for s in (-1, 1):
        m.poutre("Wood", (s * (w - .7), y, z - 1.6), (s * (w - .7), y - av + .4, z + .5), .42, .5)
    m.versant((-w, y - av, z), (w, y - av, z), (w, y - .1, z + av * .75), (-w, y - .1, z + av * .75), 1.5, 1.4, .26, autre=.3, col=False)


def lanterne(m, x, y, z, e=.9, portee=16):
    with m.a(x, y, z):
        m.lanterne_brume(e, portee)


def plaques_mousse(m, F, yf, x0, x1, ya, yb, n):
    """Plaques de mousse : grappes de coussins qui se chevauchent, surtout en bas des pans. F(y) = dessous du versant avant, yf = faîte."""
    for i in range(n):
        bas = i % 3 < 2
        cx = m.u(x0, x1)
        cy = (m.u(ya, ya + 3.4) if i % 2 else m.u(yb - 3.4, yb)) if bas else m.u(yf - 3.0, yf + 3.0)
        for _ in range(5):
            x, y = min(x1, max(x0, cx + m.u(-1.9, 1.9))), min(yb, max(ya, cy + m.u(-1.0, 1.0)))
            m.coussin(x, y, F(y if y < yf else 2 * yf - y) + .5, m.u(.6, 1.4), "Mousse" if m.u(0, 1) < .75 else "Foliage", m.u(.25, .5))


# ================================================================================================= 1. maison de l'archer
ARCHER = dict(BASE, Fleur=(150, 160, 226), AccentB=(78, 104, 84))


@modele("hautepine_maison_archer", "Deux niveaux sous un grand toit : galerie à l'étage au garde-corps de branches tordues, lucarne pointue, arcs qui sèchent, linge et fleurs d'ombre.",
        ARCHER, emprise=(34.6, 26.6), **MAISON)
def archer(m):
    bas = (-11, 11, -6.4, 9)
    haut = (-13.4, 13.4, -8, 9)
    av = [(-11.8, 20.6), (-9.4, 23.0), (-4.4, 28.8), (.5, 37.6)]
    F = profil_z(av)
    m.fondation(-11, 11, -6.4, 9, .5, .4)
    murs(m, bas, .5, 11.4, {"S": [porte_centre(11, .5)]}, {"S": [bas_fen(3.6, 3.2), bas_fen(18.4, 3.2)], "E": [bas_fen(8, 3)], "O": [bas_fen(8, 3)], "N": [bas_fen(11, 3.4)]}, lanterne=False, style="losange")
    m.tablier(-13.8, 13.8, -12.0, 9.4, 12.4, "Y", 1.5, solives=False, col=False), m.bloc(0, -1.3, 11.4, 12.4, 27.6, 21.4)
    for x in (-12.6, -6.4, 0, 6.4, 12.6):
        m.rond("Rondin", (x, -12.6, 11.55), (x, 9.6, 11.55), .45, .42, 8)
    for x in (-13.0, -5.0, 5.0, 13.0):                                 # poteaux de galerie, du sol à l'égout
        m.pierre("Stone", (x, -11.4, -.5), (1.6, 1.6, 1.6), g=.06)
        m.rond("Rondin", (x, -11.4, -3), (x, -11.4, 21.2), .5, .4, 8), m.bloc(x, -11.4, 0, 21, .9, .9)
        m.poutre("Wood", (x, -11.4, 8.4), (x + (2.2 if x < 0 else -2.2), -11.4, 11.4), .35, .45)
    murs(m, haut, 12.4, 22.4, None, {"S": [bas_fen(4.4, 3.2, 15.4), bas_fen(13.4, 4.0, 15.0, 4.6), bas_fen(22.4, 3.2, 15.4)], "E": [bas_fen(8.5, 3, 15.4)], "O": [bas_fen(8.5, 3, 15.4)], "N": [bas_fen(13.4, 4, 15.4)]},
         socle=False, lanterne=False)
    for a, b in (((-13.0, -11.4), (-5.0, -11.4)), ((-5.0, -11.4), (5.0, -11.4)), ((5.0, -11.4), (13.0, -11.4))):   # garde-corps de branches
        m.rambarde((*a, 12.4), (*b, 12.4), 3.2, 2.7)
    for s in (-1, 1):
        m.rambarde((s * 13.2, -11.4, 12.4), (s * 13.2, -8.4, 12.4), 3.2, 3.0, poteaux=(False, False))
    pignons_x(m, haut, 22.4, F, {"E": [(6.8, 10.2, 27, 31.6)], "O": [(6.8, 10.2, 27, 31.6)]})
    m.grand_toit(-15.2, 15.2, av, rang=2.1, larg=1.8)
    # lucarne sur la galerie
    m.penetration(0, -9.2, 4.6, 25.6, 31.6, H.ytoit(av), deb=.9, debp=1.6, joues=("WoodB", 22.4), col=False, rang=1.6, larg=1.3, ep=.3)
    m.planches(-4.4, 4.4, 22.3, lambda x: 31.4 - abs(x) * 1.3, .5, [(-1.6, 1.6, 24.4, 28.2)], 1.3, y=-9.2, col=False)
    with m.a(0, -9.2, 0):
        m.fenetre_bois(-1.6, 1.6, 24.4, 28.2, .5, volets=None)
    m.bois_cerf(0, -11.0, 31.8, .9, 0, 6, 4)
    m.cheminee(8.6, 4.6, 26, 37, 2.4, 2.4, 1)
    # arcs qui sèchent, linge, fleurs d'ombre
    for x, a in ((-11.2, 8), (-9.6, -6), (-8.0, 5)):
        arc(m, x, -8.45, 18.2, 4.6, a)
    m.rond("Wood", (-12.2, -8.5, 20.6), (-7.2, -8.5, 20.6), .14, .14, 6)
    arc(m, 7.6, -7.0, 6.2, 4.4, 4), arc(m, 9.2, -7.0, 6.0, 4.4, -7)
    linge(m, (5.2, -11.0, 20.0), (12.8, -11.0, 20.0), ("Cloth", "AccentB", "Cloth"), 1.8, 2.6)
    jardiniere(m, -9.0, -11.0, 12.4, 4.0), jardiniere(m, 2.6, -11.0, 12.4, 3.0)
    jardiniere(m, -7.4, -8.0, 0, 4.0)
    with m.a(14.2, -6.0, 0, -28):                                      # cible de paille et flèches
        for s in (-1, 1):
            m.poutre("Wood", (s * 1.4, .9, 0), (0, .2, 4.4), .25)
        m.tour("Paille", [(.02, -.5), (1.6, -.45), (1.7, 0), (1.6, .45), (.02, .5)], 14, 0, -.2, 3.0, m=Matrix.Rotation(math.pi / 2, 4, "X"))
        m.anneau("AccentB", (0, -.72, 3.0), .95, .12, 14, 4, "Y"), m.anneau("AccentB", (0, -.74, 3.0), .3, .12, 8, 4, "Y")
        m.bloc(0, 0, 0, 4.4, 3.0, 1.6)
    m.tonneau(-13.4, 2, 0, .95, 2.6), m.buches(-2, 10.6, 8, 3.2, 1.8, 0)
    for x in (-4.6, 4.6):
        lanterne(m, x, -11.9, 10.6, .8)
    m.point("seuil", 0, -9.0, 0)


# ================================================================================================= 2. maison au miel
MIEL = dict(BASE, Paille=(214, 172, 92), Fleur=(232, 190, 90), Accent=(150, 108, 50))


@modele("hautepine_maison_miel", "Petite et basse, toit à deux croupes descendant sur des niches de façade garnies de ruches de paille, bottes d'herbes et paniers de cueillette.",
        MIEL, emprise=(28.6, 26.6), **MAISON)
def miel(m):
    A = (-10, 10, -6.4, 8.4)
    m.fondation(-10, 10, -6.4, 8.4, .5, .4)
    murs(m, A, .5, 13.8, {"S": [porte_centre(10, .5)]}, {"E": [bas_fen(7.4, 3.4)], "O": [bas_fen(7.4, 3.4)], "N": [bas_fen(5, 3), bas_fen(15, 3)]}, lanterne=False, volets="Accent")
    Z, ZF, XF, ym = 9.4, 29.0, 4.2, 1.0
    y0, y1, X = -9.4, 11.4, 13.0
    kw = dict(rang=1.8, larg=1.5, ep=.4, autre=.35)
    m.versant((-X, y0, Z), (X, y0, Z), (XF, ym, ZF), (-XF, ym, ZF), **kw)
    m.versant((X, y1, Z), (-X, y1, Z), (-XF, ym, ZF), (XF, ym, ZF), **kw)
    m.versant((X, y0, Z), (X, y1, Z), (XF, ym + .05, ZF), (XF, ym - .05, ZF), **kw)
    m.versant((-X, y1, Z), (-X, y0, Z), (-XF, ym - .05, ZF), (-XF, ym + .05, ZF), **kw)
    for sx in (-1, 1):                                                 # arêtiers
        for y in (y0, y1):
            m.poutre("Wood", (sx * X, y, Z + .25), (sx * XF, ym, ZF + .35), .55, .5, g=.03)
    m.faitage((-XF - .3, ym, ZF + .8), (XF + .3, ym, ZF + .8), .8, 2.0, pas=1.9)
    for s in (-1, 1):
        m.croix_faitage(s * XF, ym, ZF + .7, 1.0, 90, 2)
    m.cheminee(3.0, 5.0, 17, 31.5, 2.2, 2.2, 1)
    auvent_porte(m, -6.5, 10.6, 4.4, 3.2)
    # niches de façade : montants, deux tablettes, petites ruches
    for c in (-6.9, 6.9):
        for s in (-1, 1):
            m.poutre("Wood", (c + s * 2.5, -7.7, -.5), (c + s * 2.5, -7.7, 8.6), .45, .45)
        for z in (1.6, 5.2):
            m.bx("WoodB", c - 2.8, -8.9, z, 5.6, 2.3, .34, .03)
            for x in (-1.25, 1.25):
                ruche(m, c + x, -7.9, z + .34, .9 if z < 3 else .82, col=False)
        m.versant((c - 3.1, -9.8, 8.4), (c + 3.1, -9.8, 8.4), (c + 3.1, -6.8, 9.8), (c - 3.1, -6.8, 9.8), 1.3, 1.2, .24, col=False)
        m.bloc(c, -7.8, 0, 8.6, 5.6, 2.3)
    for x, y, e in ((-11.8, -5.0, 1.15), (-12.2, -2.2, .95), (-11.6, .6, 1.05)):
        m.bx("WoodB", x - 1.2, y - 1.2, -.3, 2.4, 2.4, 1.1, .05), m.bloc(x, y, -.3, .8, 2.4, 2.4)
        ruche(m, x, y, .8, e)
    m.rond("Wood", (-5.8, -9.3, 9.0), (-4.4, -9.3, 9.0), .1, .1, 6)
    for x0 in (-4.3, 4.3):
        m.pendus(x0, -9.0, 9.7, 1.8, "herbes", 2)
    m.panier(11.6, -5.0, 0, "Fleur", 1.2), m.panier(11.8, -2.2, 0, "Foliage", 1.0), m.panier(11.0, -7.6, 0, "Champi", .9)
    m.tonneau(11.4, 4.4, 0, .95, 2.5), m.buches(0, 9.6, 8, 3, 1.4, 0)
    lanterne(m, -3.9, -10.0, 10.2, .7, 14)
    m.point("seuil", 0, -9.6, 0), m.point("ruches", -11.0, -8.0, 0)


# ================================================================================================= 3. maison de la cordière
@modele("hautepine_maison_cordiere", "Haute façade en pignon d'où sort une longue poutre à poulie ; appentis à corderie sur le côté, rouleaux de liber et paniers d'osier.",
        dict(BASE, Paille=(178, 146, 98), Accent=(112, 76, 56)), emprise=(28.6, 26.6), **MAISON)
def cordiere(m):
    m.deforme = H.penche(26, .7, 26, .14, 31, portes=[(-2.4, -6)])
    A = (-10.4, 6.0, -6, 10)
    av = [(-6.4, 16.6), (-3.8, 19.4), (-.8, 25.0), (2.2, 34.0)]        # q = -x : faîte à x = -2,2
    F = profil_z(av)
    m.fondation(-10.4, 6.0, -6, 10, .5, .4)
    murs(m, A, .5, 18.6, {"S": [porte_centre(8.2, .5)]}, {"S": [bas_fen(3.2, 2.6, 12.4), bas_fen(13.2, 2.6, 12.4)], "O": [bas_fen(5, 3), bas_fen(11, 3, 11.4)], "E": [bas_fen(9, 3, 13.4)], "N": [bas_fen(8.2, 3.6)]},
         lanterne=False, style="planches")
    for c in "SN":
        sens = (lambda x: -(-10.4 + x)) if c == "S" else (lambda x: -(6.0 - x))
        pignon(m, c, A, 18.6, F, sens, [(6.6, 9.8, 21.4, 25.6)])
    toit_y(m, -8.6, 12.0, av, rang=1.9, larg=1.6)
    # la longue poutre du pignon, sa jambe de force, la poulie et le panier qui monte
    m.rond("Rondin", (-2.2, -5.0, 27.6), (-2.2, -12.4, 28.1), .62, .5, 9)
    m.poutre("Wood", (-2.2, -6.2, 23.6), (-2.2, -9.8, 27.5), .5, .55)
    with m.a(-2.2, -11.7, 26.7):
        m.anneau("Wood", (0, 0, 0), .62, .2, 12, 5, "X"), m.bc("Trim", 0, 0, .55, .34, .2, 1.1)
    m.tube("Paille", [(-2.2, -12.3, 26.7), (-2.2, -12.3, 17.2)], .09, 4)
    for a in (-.62, .62):
        m.tube("Paille", [(-2.2, -12.3, 17.2), (-2.2 + a, -12.3, 15.6)], .06, 4)
    m.panier(-2.2, -12.3, 14.8, "Paille", 1.15)
    m.tube("Paille", [(-2.2, -11.1, 26.7), (-1.4, -9.0, 18), (1.6, -6.9, 7.4)], .09, 4)
    rouleau(m, 1.6, -6.9, 6.6, .9, "Y", 3)
    # appentis de la corderie, à l'est
    for y in (-5.4, 2.0, 9.4):
        m.rond("Rondin", (12.6, y, -3), (12.6, y, 9.2), .4, .36, 8), m.bloc(12.6, y, 0, 9.2, .8, .8)
    m.versant((13.8, -7.0, 8.8), (13.8, 11.0, 8.8), (6.0, 11.0, 15.0), (6.0, -7.0, 15.0), 1.6, 1.5, .3, autre=.35, col=False)
    m.rond("Rondin", (12.6, -6.6, 9.0), (12.6, 10.6, 9.0), .36, .34, 8)
    m.rond("Wood", (7.2, -4.6, 8.0), (12.4, -4.6, 8.0), .2, .2, 7)
    for x in (8.0, 9.8, 11.4):
        m.tube("Paille", [(x, -4.6, 8.1), (x, -4.7, 6.9)], .08, 4)
        rouleau(m, x, -4.7, 6.0, .78 + .1 * (x % 2), "Y", 3)
    with m.a(9.6, 3.4):                                                # touret à corder
        for s in (-1, 1):
            m.poutre("Wood", (s * 1.4, -1.2, 0), (s * 1.4, 0, 3.0), .3), m.poutre("Wood", (s * 1.4, 1.2, 0), (s * 1.4, 0, 3.0), .3)
        m.rond("WoodB", (-1.9, 0, 3.0), (1.9, 0, 3.0), .3, .3, 8)
        for x in (-.7, -.4, -.1, .2, .5):
            m.anneau("Paille", (x, 0, 3.0), .75, .17, 12, 4, "X")
        m.bloc(0, 0, 0, 3.8, 3.2, 2.4)
    for x, y, e in ((7.4, -6.6, 1.2), (9.2, -7.4, .9), (-9.6, -8.4, 1.1), (-7.6, -8.8, .85)):
        m.panier(x, y, 0, "Paille", e)
    rouleau(m, 11.0, -6.6, .4, 1.1, "Z", 4), rouleau(m, -11.6, 2.0, 7.0, 1.0, "X", 3)
    m.cheminee(-6.2, 5.0, 20, 32, 2.2, 2.2, 1)
    m.buches(-3, 11.4, 8, 3, 1.4, 0), m.tonneau(-12.0, -3.2, 0, .9, 2.4)
    auvent_porte(m, -6.1, 10.6, 4.4, 2.8)
    lanterne(m, -6.6, -8.6, 10.4, .8)
    m.point("seuil", -2.2, -9.0, 0)


# ================================================================================================= 4. maison dans le tronc
@modele("hautepine_maison_tronc", "Logis creusé dans un tronc resté debout : contreforts d'écorce, fenêtres rondes, toit rond de bardeaux au bonnet tordu.",
        dict(BASE, _mousse=.5), emprise=(26.6, 26.6), **MAISON)
def tronc(m):
    R = 9.0
    m.souche_creuse(0, 0, R, 1.4, -3, 29.6, [(250, 290, .5, 10.2)], racines=7, evase=2.4, h_evase=4.0, relief=.05, nz=9, pas=10, dedans=None)
    with m.a(0, -R + 1.0, 0):
        m.porte(-3.1, 3.1, .5, 9.7, 1.2, "Accent", style="losange", dedans=False, seuil=False, lanterne=False)
        for s in (-1, 1):
            m.rond("Ecorce", (s * 3.9, -.9, -1), (s * 3.6, .0, 10.6), .75, .55, 8, None)
        m.rond("Rondin", (-4.6, -.7, 10.4), (4.6, -.7, 10.4), .62, .55, 9)
    m.bx("StoneB", -3.4, -12.0, -.6, 6.8, 2.4, 1.1, .05), m.bloc(0, -10.8, -.6, .5, 6.8, 2.4)
    auvent_porte(m, -R + .1, 11.6, 4.6, 3.4)

    def rond_fen(a, z, r=1.5):
        with m.a(0, 0, 0, a + 90):
            with m.a(0, -(R + .5), z):
                m.tour("Glass", [(.02, -.15), (r, -.15), (r, .15), (.02, .15)], 12, m=Matrix.Rotation(math.pi / 2, 4, "X"))
                m.anneau("Wood", (0, -.2, 0), r + .15, .34, 14, 6, "Y"), m.anneau("Ecorce", (0, .1, 0), r + .55, .36, 14, 5, "Y")
                m.bc("Wood", 0, -.26, 0, .18, .16, 2 * r), m.bc("Wood", 0, -.26, 0, 2 * r, .16, .18)
    for a, z, r in ((270, 17.6, 1.7), (222, 6.6, 1.1), (318, 24.4, 1.2), (340, 9.0, 1.3), (200, 20.0, 1.3), (60, 14.0, 1.4), (130, 22.0, 1.2)):
        rond_fen(a, z, r)
    m.toit_conique(0, 0, [(12.6, 27.2), (10.2, 29.2), (6.0, 34.2), (.15, 42.0)], 0, 16, rang=1.8, larg=1.5, courbe=(1.6, .6))
    m.tour("Wood", [(.3, 41.4), (.18, 42.6), (.03, 43.4)], 6, 1.6, .6)
    for k in range(9):                                                 # corbeaux sous l'égout
        a = TAU * (k + .5) / 9
        c, s = math.cos(a), math.sin(a)
        m.poutre("Wood", (R * c, R * s, 24.8), ((R + 2.5) * c, (R + 2.5) * s, 27.8), .45, .5)
    for a, z, e in ((160, 15.0, 1.3), (20, 19.0, 1.1), (300, 4.4, .9)):
        with m.a(0, 0, 0, a + 90):
            m.champignons(0, -(R + .45), z, 0, 3, e)
    with m.a(0, 0, 0, 110):                                            # moignon de branche, toujours en place
        D.tube(m, "Ecorce", [(R - .8, 0, 19), (R + 2.2, .3, 20.4), (R + 3.2, .5, 22.4)], lambda t: 1.3 * (1 - .4 * t), 8, m.T)
        m.coussin(R + 1.8, .2, 21.2, 1.3, "Mousse", .8)
    m.cheminee(-2.0, 7.2, 27, 37, 2.0, 2.0, 1)
    lanterne(m, -5.4, -11.2, 11.0, .8)
    m.poutre("Wood", (-5.4, -8.4, 11.0), (-5.4, -11.4, 11.2), .3)
    m.buches(11.2, 1.0, 6, 3.4, 1.6, 90), m.tonneau(7.6, -9.8, 0, .9, 2.4), souche_billot(m, -9.0, -9.4)
    m.point("seuil", 0, -12.6, 0)


# ================================================================================================= 5. maison du tanneur
TAN = dict(BASE, Etain=(96, 74, 52), Accent=(96, 62, 48), _pieces=dict(Terre="Divers"), FourB=(150, 108, 72), FourR=(160, 112, 74), FourG=(150, 138, 120), FourN=(84, 66, 52))


@modele("hautepine_maison_tanneur", "Longue maison basse, peaux tendues dans leurs cadres contre le mur, cuves de tannage sous un grand auvent d'un seul pan.",
        TAN, emprise=(38.6, 30.6), **MAISON)
def tanneur(m):
    m.deforme = H.penche(18, .8, 28, .12, 53, portes=[(-6, -6)])
    A = (-17, 5, -6, 11)
    av = [(-9.4, 11.0), (-6, 14.0), (-1.6, 20.2), (2.5, 27.6)]
    F = profil_z(av)
    m.fondation(-17, 5, -6, 11, .5, .4)
    murs(m, A, .5, 14.0, {"S": [porte_centre(11, .5)]}, {"S": [bas_fen(3.4, 3.2), bas_fen(18.6, 3.2)], "O": [bas_fen(8.5, 3.4)], "N": [bas_fen(6, 3.4), bas_fen(16, 3.4)]}, lanterne=False)
    pignons_x(m, A, 14.0, F, {"O": [(6.9, 10.1, 18.0, 22.6)]})
    m.grand_toit(-18.6, 6.4, av, rang=2.0, larg=1.7)
    # grand appentis des cuves
    for x, y in ((17.4, -10.6), (17.4, 1.0), (17.4, 12.0), (8.0, -10.6)):
        m.pierre("Stone", (x, y, -.4), (1.5, 1.5, 1.6), g=.06)
        m.rond("Rondin", (x, y, -3), (x, y, 9.0), .46, .4, 8), m.bloc(x, y, 0, 9, .9, .9)
    m.versant((18.8, -12.6, 8.6), (18.8, 13.6, 8.6), (4.6, 13.6, 16.8), (4.6, -12.6, 16.8), 1.8, 1.6, .32, autre=.4, col=False)
    for y in (-10.6, 12.0):
        m.poutre("Wood", (17.4, y, 9.0), (5.0, y, 16.4), .45, .55)
    m.rond("Rondin", (17.4, -11.6, 8.9), (17.4, 13.0, 8.9), .4, .38, 8)
    cuve(m, 10.0, -6.0, 2.3, 2.6), cuve(m, 13.6, .2, 2.0, 2.3, "Cuivre"), cuve(m, 9.6, 6.0, 2.4, 2.7)
    m.rond("Wood", (8.2, -7.0, 2.4), (13.0, -5.0, 4.4), .14, .12, 6)
    m.toile("FourB", [(7.6, -8.3, 2.7), (10.4, -8.45, 2.7), (10.6, -8.6, .7), (8.0, -8.7, 1.0)], [(0, 1, 2, 3)], .12)
    # cadres à peaux contre la façade et le pignon
    for x, cle, w, h, r in ((-14.0, "FourR", 4.2, 5.8, 0), (-.6, "FourG", 3.8, 5.2, 0), (2.8, "FourB", 2.8, 4.4, 0)):
        m.peau_tendue(cle, x, -8.0, 1.0, w, h, r, -9, "FourN" if cle != "FourB" else None, 1.0)
        m.bloc(x, -7.6, 0, h + 1.4, w + .4, 1.2)
    m.peau_tendue("FourB", -18.2, 2.0, 1.2, 4.6, 6.4, -90, -8, "FourN", 1.2), m.bloc(-18.0, 2.0, 0, 8, 1.2, 5.0)
    m.peau("FourR", 17.9, 6.0, 5.4, 2.6, 4.4, None, 90, .15)
    m.rond("Wood", (17.9, 3.6, 7.8), (17.9, 8.6, 7.8), .16, .16, 6)
    m.cheminee(-12.4, 6.0, 18, 29, 2.6, 2.6, 1)
    auvent_porte(m, -6.1, 10.8, 4.4, 2.8)
    m.tonneau(-16.8, -8.4, 0, 1.0, 2.7), m.buches(-8, 12.4, 10, 3, 1.6, 0)
    m.table_souche(4.4, -10.4, 0, 1.2, 2.2), m.poutre("Trim", (3.6, -10.4, 2.35), (5.4, -10.2, 2.4), .14, .4)
    lanterne(m, -10.2, -8.6, 10.6, .8)
    m.point("seuil", -6.0, -9.0, 0), m.point("cuves", 6.4, -10.2, 0)


# ================================================================================================= 6. fumoir
@modele("hautepine_fumoir", "Fumoir à gibier, toit raide presque jusqu'au sol, trois lanterneaux d'où sort la fumée.",
        dict(BASE, _mousse=.4, Suie=((60, 50, 42), "Wood"), Cuir=(120, 74, 54)), emprise=(18.6, 16.6), tri=14000, pieces=6, lods=(1, 2))
def fumoir(m):
    A = (-6, 6, -5.4, 6.4)
    av = [(-8.6, 5.6), (-6.0, 9.8), (0, 19.2)]
    F = profil_z(av)
    m.fondation(-6, 6, -5.4, 6.4, .5, .3)
    murs(m, A, .5, 10.0, {"S": [porte_centre(6, .5, 5.0, 7.2)]}, None, lanterne=False, style="planches")
    for c in "SN":
        sens = (lambda x: -(-6 + x)) if c == "S" else (lambda x: -(6 - x))
        pignon(m, c, A, 10.0, F, sens, cle="Suie", cle2="Wood")
    toit_y(m, -7.0, 7.8, av, rang=1.7, larg=1.45, epi=False)
    for i, y in enumerate((-3.6, .4, 4.4)):                            # trois sorties de fumée
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.bc("Wood", sx * .8, y + sy * .8, 20.2, .26, .26, 3.0)
        m.bc("Charbon", 0, y, 19.5, 1.5, 1.5, 1.2)
        m.tour("Roof", [(1.9, 21.5), (.9, 22.6), (.02, 23.4)], 4, 0, y)
        m.tour("Wood", [(.02, 21.45), (1.85, 21.48)], 4, 0, y, bouchons=False)
        m.point(f"fumee{i + 1}", 0, y, 21.0)
    m.croix_faitage(0, -6.8, 19.6, .7, 0, 2)
    m.rond("Wood", (-6.8, -6.4, 8.8), (-3.2, -6.4, 8.8), .14, .14, 6), m.pendus(-5.0, -6.4, 8.8, 3.2, "jambon", 3)
    m.rond("Wood", (3.2, -6.4, 8.8), (6.8, -6.4, 8.8), .14, .14, 6), m.pendus(5.0, -6.4, 8.8, 3.2, "herbes", 3)
    m.buches(7.4, 1.0, 7, 3.2, 1.6, 90), m.buches(-7.4, 2.0, 6, 2.4, 1.6, 90)
    souche_billot(m, -6.6, -6.6)
    m.point("seuil", 0, -7.6, 0)


# ================================================================================================= 7. remise
@modele("hautepine_remise", "Remise ouverte sur la rue, long toit bas couvert de mousse : bois rangé d'un côté, foin et mangeoire de la mule de l'autre.",
        dict(BASE, _mousse=.85, Roof=(100, 122, 70), RoofB=(118, 106, 68), Paille=(200, 168, 96)), emprise=(24.6, 18.6), tri=16000, pieces=6, lods=(1, 2))
def remise(m):
    av = [(-7.8, 9.6), (-4.4, 12.0), (.4, 15.6)]
    for x in (-10.2, 0, 10.2):
        for y in (-6.0, 6.8):
            m.pierre("Stone", (x, y, -.5), (1.6, 1.6, 1.6), g=.06)
            m.rond("Rondin", (x, y, -3), (x, y, 11.4), .52, .46, 8), m.bloc(x, y, 0, 11.4, 1.0, 1.0)
        m.poutre("Wood", (x, -6.6, 11.2), (x, 7.4, 11.2), .5, .65)
    for y in (-6.0, 6.8):
        m.rond("Rondin", (-11.4, y, 11.5), (11.4, y, 11.5), .46, .42, 8, seg=3)
        for x in (-10.2, 10.2):
            m.poutre("Wood", (x, y, 8.6), (x + (2.4 if x < 0 else -2.4), y, 11.3), .35, .45)
    m.planches(-10.4, 10.4, 0, 11.4, .5, [], 1.5, y=6.9)
    for x in (-10.5, 10.1):
        m.bx("WoodB", x, -.4, 1.0, .4, 7.2, 4.4, .05), m.bloc(x + .2, 3.2, 0, 5.4, .5, 7.2)
    F = profil_z(av)
    for c in "EO":                                                     # pignons ajourés au-dessus de la sablière
        A = (-10.4, 10.4, -6.0, 6.8)
        sens = (lambda x: -6.0 + x) if c == "E" else (lambda x: 6.8 - x)
        with cote(m, c, *A) as L:
            m.planches(.1, L - .1, 11.6, lambda x: F(sens(x)) - .05, .4, [], 1.5, col=False)
    m.grand_toit(-11.4, 11.4, av, rang=1.9, larg=1.8, ep=.45, autre=.45)
    plaques_mousse(m, F, .4, -10.4, 10.4, -6.8, 7.6, 12)
    m.buches(-6.4, 4.6, 7.4, 6.4, 2.6, 0)
    m.grumes(-6.6, 1.2, 0, 6.4, .55, 3, 2)
    souche_billot(m, -4.0, -4.0)
    for x, y, z, e in ((5.0, 4.4, 0, 1.0), (8.0, 4.6, 0, .9), (6.4, 4.5, 2.2, .9), (8.6, 1.6, 0, .8)):   # bottes de foin
        with m.a(x, y, z, m.u(-12, 12)):
            m.biseau("Paille", (0, 0, 1.1 * e), (3.2 * e, 2.4 * e, 2.2 * e), .55)
            for s in (-.7, .7):
                m.bc("Wood", s * e, 0, 1.1 * e, .16, 2.46 * e, 2.26 * e)
            m.bloc(0, 0, 0, 2.2 * e, 3.2 * e, 2.4 * e)
    for y in (-1.8, 1.2):                                              # mangeoire
        m.poutre("Wood", (2.4, y - .8, 0), (2.4, y + .2, 2.6), .3), m.poutre("Wood", (2.4, y + .8, 0), (2.4, y - .2, 2.6), .3)
    m.bx("WoodB", 1.6, -2.4, 2.2, 1.6, 4.2, .9, .08), m.coussin(2.4, -.3, 3.1, .9, "Paille", .7), m.bloc(2.4, -.3, 0, 3.1, 1.6, 4.2)
    with m.a(11.3, -2.0, 2.1):                                         # roue de charrette appuyée
        m.anneau("Wood", (0, 0, 0), 2.0, .24, 18, 5, "X"), m.tour("Trim", [(.02, -.35), (.4, -.3), (.4, .3), (.02, .35)], 9, m=Matrix.Rotation(math.pi / 2, 4, "Y"))
        for i in range(8):
            a = TAU * i / 8
            m.poutre("WoodB", (0, 0, 0), (0, 1.9 * math.cos(a), 1.9 * math.sin(a)), .2)
        m.bloc(0, 0, -2.1, 2.1, .6, 4.2)
    lanterne(m, 0, -6.7, 10.6, .85)
    m.point("bois", -3.0, -6.8, 0), m.point("mule", .2, -2.6, 0)


# ================================================================================================= 8. la maison des soins
SOINS = dict(BASE, _mousse=.9, Roof=(96, 118, 72), RoofB=(112, 108, 70), Accent=(104, 128, 100), Fleur=(150, 160, 226), Foliage=(96, 134, 90), Etain=(158, 196, 182),
             _pieces=dict(BASE["_pieces"], Mousse="Divers", Etain="Glass"))
HA = (-19, 19, -7, 14)


@modele("hospice_mousses", "Maison de soins sous un toit mangé de mousse, serre d'herbes d'ombre contre la façade. Intérieur dans hospice_mousses_interieur.",
        SOINS, emprise=(46.6, 34.6), visitable=True, interieur="hospice_mousses_interieur", metier="guerisseuse", tri=35000, pieces=8, lods=(1,))
def hospice(m):
    x0, x1, y0, y1 = HA
    av = [(-10.0, 11.8), (-7.0, 15.0), (-2.0, 22.4), (3.5, 33.0)]
    F = profil_z(av)
    m.fondation(x0, x1, y0, y1, .5, .4)
    murs(m, HA, .5, 14.8, {"S": [porte_centre(19, .5)]},
         {"S": [bas_fen(27, 3.4), bas_fen(33.6, 3.4)], "E": [bas_fen(5.4, 3.2), bas_fen(15.6, 3.2)], "O": [bas_fen(5.4, 3.2), bas_fen(15.6, 3.2)], "N": [bas_fen(7, 3.6), bas_fen(19, 3.6), bas_fen(31, 3.6)]},
         dedans=True, lanterne=False, volets="Accent")
    pignons_x(m, HA, 14.8, F, {"E": [(9.0, 12.0, 19.4, 24.4)], "O": [(9.0, 12.0, 19.4, 24.4)]})
    m.grand_toit(x0 - 1.4, x1 + 1.4, av, rang=2.2, larg=1.9, ep=.45, autre=.45)
    plaques_mousse(m, F, 3.5, x0 - .6, x1 + .6, -9.2, 16.2, 14)
    for x in (-17.0, -11, 0, 11, 17.0):                                # mousse pendante à l'égout
        for k in range(5):
            m.feuille("Mousse", (x + m.u(-3, 3), -10.3, 11.7), (m.u(-.2, .2), -.1, -1), (0, -1, 0), m.u(.6, 1.3), .5)
    m.cheminee(-13, 7.0, 21, 34, 2.8, 2.8, 2), m.cheminee(12, 7.0, 21, 31, 2.4, 2.4, 1)
    # auvent de la porte et banc des malades
    for x in (-4.6, 4.6):
        m.rond("Rondin", (x, -10.6, -2), (x, -10.6, 10.8), .42, .36, 8), m.bloc(x, -10.6, 0, 10.8, .8, .8)
    m.versant((-5.8, -11.8, 10.4), (5.8, -11.8, 10.4), (5.8, -7.0, 14.0), (-5.8, -7.0, 14.0), 1.6, 1.4, .3, autre=.35, col=False)
    m.bx("StoneB", -4.0, -9.8, -.5, 8.0, 2.8, 1.0, .05), m.bloc(0, -8.4, -.5, .5, 8.0, 2.8)
    m.banc(12.4, -8.8, 8.0, dossier=True)
    # la serre d'ombre contre le mur sud : bâti de bois, carreaux, herbes
    sx0, sx1, sy = -20.0, -6.2, -14.6
    m.bx("Stone", sx0, sy, -.6, sx1 - sx0, .8, 2.4, .1), m.bloc((sx0 + sx1) / 2, sy + .4, -.6, 1.8, sx1 - sx0, .8)
    for x in (sx0, sx1 - .8):
        m.bx("Stone", x, sy + .8, -.6, .8, -7.6 - sy - .8, 2.4, .1), m.bloc(x + .4, (sy - 6.8) / 2, -.6, 1.8, .8, -6.8 - sy)
    X = [sx0 + .4 + (sx1 - sx0 - .8) * i / 6 for i in range(7)]
    for x in X:
        m.poutre("Wood", (x, sy + .4, 1.7), (x, sy + .4, 6.6), .3)
        m.poutre("Wood", (x, sy + .4, 6.6), (x, -7.3, 10.8), .3)
    for z in (4.2, 6.6):
        m.poutre("Wood", (X[0] - .3, sy + .4, z), (X[-1] + .3, sy + .4, z), .3, .34)
    for i, (a, b) in enumerate(zip(X, X[1:])):
        if i % 2:                                                       # un châssis sur deux est ouvert : on voit les simples
            m.bx("Etain", a + .15, sy + .36, 4.4, b - a - .3, .08, 2.1)
        P = [(a + .15, sy + .4, 6.7), (b - .15, sy + .4, 6.7), (b - .15, -7.3, 10.85), (a + .15, -7.3, 10.85)]
        m.hexa("Etain", P, [(p[0], p[1], p[2] + .08) for p in P])
    for x in (X[0], X[-1]):
        m.bx("Etain", x - .04, sy + .6, 1.8, .08, -7.4 - sy - .6, 4.6)
        T = [(sy + .6, 6.4), (-7.4, 6.4), (-7.4, 10.5)]
        m.ajoute("Etain", [(x + d, y, z) for d in (-.04, .04) for y, z in T], [(2, 1, 0), (3, 4, 5), (0, 1, 4, 3), (1, 2, 5, 4), (2, 0, 3, 5)])
        m.bloc(x, (sy - 7) / 2, 0, 9, .4, -7 - sy)
    m.bloc((sx0 + sx1) / 2, sy + .4, 1.8, 8, sx1 - sx0, .4)
    for y, z in ((-13.0, 1.6), (-9.2, 3.2)):
        m.bx("WoodB", sx0 + 1.0, y - .9, z - .3, sx1 - sx0 - 2.0, 1.8, .3, .03)
        x = sx0 + 1.8
        while x < sx1 - 1.4:
            m.tour("Terre", [(.42, 0), (.56, .75)], 8, x, y, z)
            m.coussin(x, y, z + .7, m.u(.5, .72), "Foliage", m.u(.5, 1.2))
            if m.u(0, 1) < .6:
                for _ in range(3):
                    m.fleur((x + m.u(-.4, .4), y + m.u(-.3, .3), z + m.u(1.3, 2.0)), .24)
            x += m.u(1.3, 1.7)
    m.lumiere((sx0 + sx1) / 2, -11, 5.0, 14, .7, H.VERT_BRUME)
    for x in (-5.0, 5.0):
        lanterne(m, x, -12.2, 9.8, .8)
    m.pendus(8.8, -8.6, 10.8, 3.6, "herbes", 4), m.rond("Wood", (6.8, -8.6, 10.8), (10.8, -8.6, 10.8), .14, .14, 6)
    m.tonneau(20.4, -8.2, 0, 1.0, 2.7), m.panier(18.2, -9.0, 0, "Foliage", 1.1), m.buches(21.0, 4.0, 9, 3.6, 1.6, 90)
    m.point("seuil", 0, -12.4, 0), m.point("banc", 12.4, -11.4, 0), m.point("serre", -13, -17.0, 0)


@modele("hospice_mousses_interieur", "Salle des soins : quatre lits à rideaux, âtre et chaudron, table aux simples, étagères de bocaux, lampes à huile.",
        dict(DEDANS, AccentB=(96, 124, 104), Cloth=(208, 200, 178), Cuir=(120, 74, 54)), groupe="hospice_mousses", visitable=True, tri=30000, pieces=8, emprise=(46.6, 34.6))
def hospice_int(m):
    x0, x1, y0, y1 = HA
    z = .56
    sol_planches(m, x0 + 1.15, x1 - 1.15, y0 + 1.15, y1 - 1.15, z)
    m.plafond(x0 + .6, x1 - .6, y0 + .6, y1 - .6, 14.6, 5.0, .9, cle="WoodB")
    m.atre_bois(x0 + 1.2, 1.0, z, 90, 13.4, 6.4, 2.8)
    for i, x in enumerate((-10.6, -3.6, 3.4, 10.4)):                    # lits sous les fenêtres, rideaux entre eux
        m.lit(x, 8.6, z, 0, 7.0, 3.8, "AccentB" if i % 2 else "Cloth")
    for x in (-7.1, -.1, 6.9, 13.9):
        m.rond("Wood", (x, 12.8, 9.0), (x, 6.0, 9.0), .14, .14, 6)
        m.poutre("Wood", (x, 6.0, 9.0), (x, 6.0, 13.7), .14)
        P = [(x + .25 * math.sin(k * 2.1), 12.6 - k * .62, zz) for zz in (9.0, 2.0) for k in range(8)]
        m.toile("Cloth", P, [(k, k + 1, k + 9, k + 8) for k in range(7)], .08)
    for x in (-7.1, 6.9):
        m.coffre(x, 11.4, z, 0, (1.9, 1.3, 1.3))
    m.table(9.4, -.6, 7.0, 2.8, 0, 3.0, z), m.tabouret(6.6, -3.0, z), m.tabouret(10.4, -3.0, z), m.tabouret(8.6, 1.8, z)
    for x, cle in ((6.6, "Cuivre"), (8.2, "StoneB"), (11.6, "Cuivre")):
        m.bocal(x, -.4, z + 3, 1.0, cle)
    m.bol(9.4, -1.2, z + 3), m.cruche(12.4, -.2, z + 3, .8), m.bougie(7.4, -1.2, z + 3)
    m.coussin(10.4, -.6, z + 3.0, .7, "Foliage", .4)
    with m.a(17.75, 3.0, 0, -90):                                      # étagères aux bocaux, mur est
        m.etagere(0, 0, 3.0, 9.0, 3, 1.7)
    with m.a(17.75, 8.0, 0, -90):
        m.etagere(0, 0, 3.0, 4.0, 3, 1.7)
    m.tonneau(16.4, 11.4, z, .9, 2.3), m.sac(14.6, 11.6, z, 1.0), m.seau(-13.6, 11.4, z)
    for y, x in ((3.0, -8), (3.0, 4), (-3.0, 12)):
        m.rond("Wood", (x - 3, y, 12.6), (x + 3, y, 12.6), .14, .14, 6), m.pendus(x, y, 12.5, 5.4, "herbes", 5)
    m.banc(-9.4, -4.6, 6.0, z=z)
    m.peau("FourG", -9.0, 1.0, z + .1, 2.6, 5.4, Matrix.Rotation(-math.pi / 2, 4, "X"), 80, 0, "FourN")
    m.lampe_huile(-8.0, 1.0, 13.4, 2.6, 24, 1.2), m.lampe_huile(3.0, 2.4, 13.4, 2.6, 24, 1.1), m.lampe_huile(12.0, 3.0, 13.4, 2.4, 20, .9)
    m.point("guerisseuse", 4.4, -1.2, z), m.point("patient", -3.6, 3.4, z), m.point("atre", -13.4, 1.0, z), m.point("entree", 0, -3.6, z)


# ================================================================================================= planche
PL.VUES["5"] = (3, [("hautepine_maison_archer", "pied", False), ("hautepine_maison_miel", "pied", False), ("hautepine_maison_cordiere", "pied", False),
                    ("hautepine_maison_tronc", "pied", False), ("hautepine_maison_tanneur", "pied", False), ("hautepine_fumoir", "pied", False),
                    ("hautepine_remise", "pied", False), ("hospice_mousses", "pied", False), ("hospice_mousses", "biais", False),
                    ("hautepine_maison_tanneur", "biais", False), ("hospice_mousses_interieur", "cam:-12;-5;9;4;8;3.5;16", False), ("hospice_mousses_interieur", "cam:13;-4.5;9.5;-14;4;4;16", False)])
