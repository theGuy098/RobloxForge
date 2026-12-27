"""Lot 3 : quatre maisons (charretier visitable, toiles de sac, girouettes, grainetière) et le petit décor meunier."""
import math

import brechemoulin_outils as B
from brechemoulin_commun import (P, atre, auvent, balcon, cheminee, lerp, lierre, linge, lit, maison, pigeon, pignons, plafonnier, pot, registre)
from mathutils import Matrix

MODELES, modele = registre()

# ================================================================================================ maison du charretier : porche à charrettes
CB, CH = (-19, 11, -8, 9), 26.0


def charretier_dedans(m):
    x0, x1, y0, y1 = -5.4, 9.8, -6.8, 7.8                                                       # logis, à droite du porche
    trou = (-5.4, 7.0, 4.0, 7.8)
    m.bx("Stone", -6.6, y0, .3, 1.2, y1 - y0, 13.6), m.col((-6, .5, 7.1), (1.2, y1 - y0, 13.6))
    m.plafond(-17.8, x1, y0, y1, 14.3, 3.4, .8, "Y", trou=trou), m.plafond(-17.8, x1, y0, y1, 25.8, 3.8, .8, "Y")
    m.escalier((6.4, 5.9, .3), (-4.6, 5.9, 14.3), 3.4, rampe=(1,))
    m.garde_corps((-5.4, 3.9), (3.4, 3.9), 3.6, 14.3), m.garde_corps((7.1, 3.9), (7.1, 7.6), 3.6, 14.3)
    with m.a(x1, -1.4, .3, -90):
        atre(m, 5.4, 4.8, 13.4)
    m.table(-.6, -1.0, 6.2, 2.8, 0, 3.3, .3), m.banc(-.6, 1.4, 5.2, z=.3), m.tabouret(-2.2, -3.4, .3), m.tabouret(1.0, -3.4, .3)
    m.miche(-2.0, -1.0, 3.62, .5), m.cruche(.2, -.6, 3.62, .7, "Accent"), m.chope(1.4, -1.4, 3.62), m.chope(-.6, -1.7, 3.62), m.bougie(1.6, -.2, 3.62)
    m.biseau("AccentB", (-.6, -1.0, .38), (8.4, 6.2, .1), .04)
    with m.a(-5.4, -.6, 0, 90):                                                                   # mur des harnais : colliers et fouets
        m.poutre("Wood", (-4.4, -.25, 9.4), (4.4, -.25, 9.4), .4, .5)
        for x in (-3.4, -1.1, 1.2, 3.4):
            m.cyl("Trim", (x, 0, 9.4), (x, -.9, 9.6), .09, n=5), m.anneau("Wood", (x, -.6, 8.0), 1.0, .22, 12, 5, "Y"), m.poutre("Paille", (x - .5, -.6, 7.4), (x - .1, -.6, 5.2), .16)
    m.roue(-3.9, -5.6, 2.7, 2.2, 10, "Y"), m.col((-3.9, -5.6, 2.6), (4.4, .6, 4.6))
    m.tonneau(8.4, -5.8, .3, .9, 2.4), m.panier(8.2, 3.0, .3, "Pain"), m.pendus(1, 2.6, 13.0, 6, "herbes")
    plafonnier(m, -.6, -1.4, 12.8, 1.2)
    # étage, au-dessus du porche et du logis
    lit(m, -14.4, 4.0, 14.3), m.coffre(-14.4, -1.6, 14.3, 0, (3.4, 1.8, 1.8)), m.armoire(-16.5, -4.8, 14.3, 90, 4.4, 7.4)
    m.lit(-8.6, 4.2, 14.3, 0, 6.2, 3.4, "AccentB")
    m.table(3.2, -4.6, 5.4, 2.4, 0, 3.2, 14.3), m.livre_compte(2.4, -4.6, 17.5), m.bougie(5.0, -4.4, 17.5), m.chaise(3.2, -2.4, 180, 14.3)
    m.sac(8.6, 2.4, 14.3, .95), m.sac(8.4, .4, 14.3, .9), m.tabouret(-11.4, 5.6, 14.3, 1.9), m.bougie(-11.4, 5.6, 16.2), m.biseau("Accent", (-9.6, -2.6, 14.38), (6.4, 5.0, .1), .04)
    m.caisse(8.2, -5.6, 14.3, (2.4, 1.8, 1.6), 8)
    with m.a(-8.4, y1 - .02, 0, 0):
        m.etagere(0, 0, 21.4, 5, 1)
    plafonnier(m, -9.4, -1, 24.6, 1.5), plafonnier(m, 3.4, -1, 24.6, 1.5)
    m.point("habitant", 3.0, 1.6, .3), m.point("lit", -14.4, 4.0, 14.3)


@maison(modele, "maison_charretier", "Maison du charretier : grand porche cintré où dort une charrette, chambres au-dessus, balcon bleu, roue en enseigne.", charretier_dedans)
def charretier(m):
    m.corps(CB, CH, dict(S=[("a", -8.2, .3, 9.6, 11.4, dict(fleche=4.4)), ("p", 6.6, .35, *P, dict(cle="Accent", style="croix")), ("f", -10.2, 17.8, 3.2, 4.8), ("v", .4, 14.6, 4.4, 8.2), ("f", 9.4, 17.8, 3.0, 4.8)],
                        N=[("f", -4, 18.2, 2.8, 4.4), ("f", 9, 18.2, 2.8, 4.4), ("a", 8.2, .3, 9.6, 11.4, dict(fleche=4.4))], E=[("f", 5.6, 18.2, 2.8, 4.4)], O=[("f", 0, 5.2, 2.6, 4), ("f", 0, 18.2, 2.8, 4.6)]), creux=True, dens=.22)
    pignons(m, CB, CH, 33.6, 0)
    m.toit2(-19, 11, -8, 9, CH, 32.8, 1.1, -1.0, larg=2.2, rang=2.9)
    m.bx("Stone", -18, -7, -3, 28, 15, 3.3), m.col((-4, .5, -1.35), (28, 15, 3.3))
    with m.cote(CB, "S"):
        m.encadrement(-1.8, 2.6, 14.6, 22.8, appui=False), balcon(m, -3.6, 4.4, 14.4, 3.4)
    m.roue(8.0, -8.5, 12.4, 1.5, 8, "Y", "Accent")
    m.charrette(-12.2, 0, .3, 90, "sacs", .92)
    cheminee(m, 8.8, -1.4, 27, 38.4, 2.9, 2.7, 2)
    m.girouette(-17.6, .5, 35.2, 1.0, "fleche", 24), m.moulinet(3.0, .5, 34.4, 2.0, 5, -14)
    # dehors : roue appuyée, timon, abreuvoir
    with m.a(14.2, -5.0, 0):
        m.bx("Stone", -2.2, -4, -2, 4.4, 8, 2.6), m.bx("StoneB", -2.4, -4.2, .6, .7, 8.4, 1.9), m.bx("StoneB", 1.7, -4.2, .6, .7, 8.4, 1.9), m.bx("StoneB", -1.8, -4.2, .6, 3.6, .7, 1.9), m.bx("StoneB", -1.8, 3.5, .6, 3.6, .7, 1.9)
        m.bx("Glass", -1.72, -3.5, .7, 3.44, 7.0, 1.3), m.col((0, 0, 1.2), (4.8, 8.4, 2.6))
    m.roue(-18.0, -9.2, 2.2, 2.2, 10, "Y"), m.col((-18, -9.2, 2.1), (4.2, .8, 4.2))
    m.gerbe(-20.6, -5.4, 0, 3.4, .8), m.gerbe(-20.9, -3.6, 0, 3.2, .8), m.sac(-4.2, -10.0, 0), m.tas_farine(-9, -11.4, .02, 2.2, .14), pot(m, 7.4, -10.4, 0, .9)
    with m.cote(CB, "O"):
        lierre(m, 3.4, 7.4, .6, 18, 44)
    m.point("habitant", 3.4, -13, 0), m.point("charrette", -12.2, 0, .3)


# ================================================================================================ maison des toiles de sac
@maison(modele, "maison_des_toiles", "Atelier des toiles de sac : étage de bois à grande galerie où sèchent les toiles, métier sous l'auvent, toit à croupes.")
def toiles(m):
    b = (-11, 11, -7, 10)
    m.corps(b, 12.5, dict(S=[("p", -6.4, .35, *P, dict(cle="AccentC")), ("f", 3.6, 3.4, 8.4, 5.6, dict(volets=None, carreaux=(5, 2)))], N=[("f", -5, 4.6, 3, 4.2), ("f", 5, 4.6, 3, 4.2)], E=[("f", 1, 4.6, 3, 4.4)], O=[("f", 1, 4.6, 3, 4.4)]), dens=.26)
    h = (-12, 12, -8, 11)
    m.corps(h, 23.5, dict(S=[("f", -7.4, 16.0, 3.0, 4.8), ("p", 0, 13.1, 4.6, 8.0, dict(cle="Accent", nom="porte_haute", lanterne=False, seuil=False)), ("f", 7.4, 16.0, 3.0, 4.8)], N=[("f", 0, 16, 3, 4.4)], E=[("f", 0, 16, 3, 4.8)], O=[("f", 0, 16, 3, 4.8)]), mur="Wall", z0=12.5, soubassement=False, dens=.12)
    for c in "SENO":
        with m.cote(h, c) as d:
            m.poutre("Wood", (-d - .3, -.1, 12.7), (d + .3, -.1, 12.7), .9, 1.0)
            for i in range(round(2 * d / 2.4) if not m.lod else 0):
                x = lerp(-d, d, (i + .5) / round(2 * d / 2.4))
                m.bx("Wood", x - .28, -.05, 11.4, .56, 1.6, .9)
    m.croupe_tuiles(*h, 23.5, 33.0, 1.4, 5.0, col=True)
    with m.cote(h, "S"):
        balcon(m, -12.4, 12.4, 13.0, 4.6)
        for x in (-12, 0, 12):
            m.poutre("Wood", (x, -4.3, 16.6), (x, -4.3, 21.8), .4), m.col((x, -4.3, 19.2), (.45, .45, 5.2))
        for s in (-1, 1):
            linge(m, (s * 12, -4.3, 21.5), (0, -4.3, 21.5), 4, 1.25)
    with m.cote(b, "S"):
        # ouvrage en cours devant la vitrine : métier à tisser
        with m.a(3.8, -3.4):
            for s in (-1, 1):
                m.poutre("Wood", (s * 2.6, -1.2, -.4), (s * 2.6, -1.2, 5.4), .45), m.poutre("Wood", (s * 2.6, 1.2, -.4), (s * 2.6, 1.2, 4.2), .45), m.poutre("Wood", (s * 2.6, -1.4, 2.7), (s * 2.6, 1.4, 2.7), .4)
            for y, z in ((-1.2, 5.2), (1.2, 4.0), (-1.2, 2.7), (1.2, 2.7)):
                m.cyl("Wood", (-2.9, y, z), (2.9, y, z), .24, n=7)
            m.toile("Cloth", [(-2.2, -1.2, 5.3), (2.2, -1.2, 5.3), (2.2, 1.2, 4.2), (-2.2, 1.2, 4.2)], [(0, 1, 2, 3)], .1), m.toile("AccentB", [(-2.2, 1.35, 4.1), (2.2, 1.35, 4.1), (2.2, 1.45, 1.4), (-2.2, 1.45, 1.4)], [(0, 1, 2, 3)], .1)
            m.col((0, 0, 2.6), (5.8, 3.0, 5.2))
        m.tabouret(3.8, -6.6)
    for i, x in enumerate((12.6, 13.2, 14.0)):                                                      # rouleaux de toile debout
        m.cyl(("Cloth", "AccentB", "ClothB")[i], (x, -5.8 + i * 1.5, 0), (x - .6, -5.6 + i * 1.5, 5.2 - .5 * i), .65, n=9)
    m.col((13.1, -4.3, 2.4), (2.4, 4.4, 4.8))
    m.pile_sacs(-12.0, -11.8, 0, 2, 2, 90), m.panier(8.6, -10.6, 0, "Cloth"), pot(m, -9.8, -9.0, 0, 1.0)
    cheminee(m, 6.4, 5.4, 25, 36, 2.8, 2.6, 1), m.girouette(-7, 1.5, 33.4, 1.2, "lune", 24)
    m.point("tisserande", 4, -14.6, 0)


# ================================================================================================ maison des girouettes
@maison(modele, "maison_des_girouettes", "Atelier du fabricant de girouettes : tourelle d'angle à toit bleu, forge ouverte sur le côté, une demi-douzaine de girouettes et de moulinets au vent.")
def girouettes(m):
    b = (-8, 14, -8, 9)
    m.corps(b, 16.0, dict(S=[("p", 1.0, .35, *P, dict(cle="Accent", style="croix")), ("f", 7.0, 4.0, 3.6, 5.0, dict(fleurs=True)), ("f", 7.0, 11.6, 2.4, 3.0, dict(volets=None, carreaux=(2, 2)))], N=[("f", 0, 5, 3, 4.4)], E=[("f", 0, 5, 3, 4.6)]), dens=.22)
    pignons(m, b, 16.0, 25.8, 6, "E")
    m.toit2(-8, 14, -8, 9, 16.0, 24.8, 1.1, -1.0, larg=2.2, rang=2.8)
    # tourelle d'angle
    n, r = 22 if not m.lod else 10, 5.4
    X, Y = -8.6, -5.6
    m.tour("Wall", [(r + .5, -3), (r + .5, 1.4), (r, 1.9), (r - .25, 24.0)], n, X, Y), m.tour("StoneB", [(r - .3, 12.2), (r + .35, 12.4), (r + .35, 13.1), (r - .3, 13.3), (r - .3, 12.2)], n, X, Y, bouchons=False)
    m.tour("StoneB", [(r - .4, 23.0), (r + .3, 23.5), (r + .5, 24.3), (r - .4, 24.3), (r - .4, 23.0)], n, X, Y, bouchons=False), m.col_disque(r + .1, -3, 24.3, X, Y)
    for a, z in ((-6, 4.4), (-62, 15.6), (18, 15.6), (-100, 4.4)):
        with m.a(X, Y, 0, a), m.a(0, -r + .1):
            m.fenetre(-1.3, 1.3, z, z + 4.2, applique=True), m.encadrement(-1.3, 1.3, z, z + 4.2, appui=False)
    m.cone_tuiles(r + 1.3, 24.1, 37.6, X, Y, "Accent", "AccentC", bombe=-.09, rang=2.1, larg=1.9), m.girouette(X, Y, 37.2, 1.6, "coq", 26, "Or")
    # forge sous appentis, à l'est
    m.pan((21.4, -7.2, 9.6), (21.4, 7.8, 9.6), (13.8, 7.8, 13.8), (13.8, -7.2, 13.8), larg=2.2, rang=2.8)
    for y in (-6.2, 6.8):
        m.poutre("Wood", (20.6, y, -2), (20.6, y, 9.4), .6, g=.05), m.col((20.6, y, 4.7), (.7, .7, 9.4)), m.poutre("Wood", (20.6, y * .98, 6.4), (20.6, y * .6, 9.2), .4)
    m.poutre("Wood", (20.6, -6.8, 9.5), (20.6, 7.4, 9.5), .6, .7)
    with m.a(16.6, 4.4):
        m.bx("Stone", -2.4, -2, -2, 4.8, 4.6, 5.2), m.bx("StoneB", -2.6, -2.2, 3.1, 5.2, 5.0, .5), m.col((0, .3, 1.8), (5.2, 5, 3.6)), m.feu(0, 0, 3.6, .8)
        m.hexa("Stone", [(-2.2, -1.6, 7.0), (2.2, -1.6, 7.0), (2.2, 2.4, 7.0), (-2.2, 2.4, 7.0)], [(-.9, -.4, 11), (.9, -.4, 11), (.9, 1.4, 11), (-.9, 1.4, 11)]), m.col((0, .5, 8.6), (3, 3, 3.4))
        m.bc("Stone", 0, .5, 13.4, 1.8, 1.8, 6.4), m.bc("StoneB", 0, .5, 16.6, 2.3, 2.3, .5), m.col((0, .5, 13.6), (1.9, 1.9, 6.6)), m.point("fumee", 0, .5, 17.4)
        for s in (-1, 1):
            m.poutre("Trim", (s * 2.0, -1.4, 3.6), (s * 2.0, -1.4, 7.0), .2)
    with m.a(17.0, -2.4):                                                                          # enclume sur billot
        m.cyl("Wood", (0, 0, -.3), (0, 0, 2.0), 1.0, n=10), m.hexa("Trim", [(-.5, -.4, 2.0), (.5, -.4, 2.0), (.5, .4, 2.0), (-.5, .4, 2.0)], [(-.9, -.45, 3.0), (.8, -.45, 3.0), (.8, .45, 3.0), (-.9, .45, 3.0)])
        m.poutre("Trim", (.7, 0, 2.8), (2.0, 0, 2.95), .6, .4, fin=.3), m.col((0, 0, 1.5), (2, 2, 3))
    # présentoir de girouettes devant la façade
    m.poutre("Wood", (3.4, -14.0, 3.0), (14.0, -14.0, 3.0), .5, .6)
    for x in (3.8, 13.6):
        m.poutre("Wood", (x, -14, -1.5), (x, -14, 3.4), .55)
    m.col((8.7, -14, 1.7), (10.8, .8, 3.4))
    for i, (x, q) in enumerate(((4.8, "chat"), (7.4, "epi"), (10.2, "poisson"), (12.8, "lune"))):
        m.girouette(x, -14, 3.2, .8, q, (18, -30, 40, 8)[i], ("Trim", "Or", "Accent", "Trim")[i])
    m.moulinet(5.0, .5, 26.0, 2.2, 6, 16)
    cheminee(m, 10.4, 5.0, 17, 28.6, 2.8, 2.6, 2)
    m.pile_sacs(-15.4, -10.6, 0, 1, 2), m.sac(-3.2, -10.2, 0), m.tas_farine(-1, -13, .02, 2.0, .14), m.tonneau(20.2, -8.4), pot(m, 11.6, -9.8, 0, .9)
    m.point("fabricant", 17, -5.2, 0)


# ================================================================================================ maison de la grainetière
@maison(modele, "maison_grainetiere", "Boutique de graines : façade étroite et haute à pignon mansardé bleu, casiers de graines sous auvent, monte-sac au grenier.")
def grainetiere(m):
    b = (-8.5, 8.5, -8, 11)
    m.corps(b, 25.0, dict(S=[("p", 4.0, .35, *P, dict(cle="AccentC")), ("f", -3.6, 3.4, 6.4, 5.4, dict(volets=None, carreaux=(4, 2))), ("f", -4.0, 15.6, 3.2, 5.2, dict(fleurs=True)), ("f", 4.0, 15.6, 3.2, 5.2, dict(fleurs=True))], N=[("f", 0, 5, 3, 4.4), ("f", 0, 16, 3, 4.6)], E=[("f", 3, 16, 3, 4.8)], O=[("f", 3, 16, 3, 4.8), ("f", -3, 6, 2.6, 4)]), mur="Wall", dens=.3)
    with m.a(0, 1.5, 0, 90):
        bb = (-9.5, 9.5, -8.5, 8.5)
        with m.cote(bb, "O") as d:
            m.pignon_leve(-d, d, 25.0, 36.6, 1.2, 0, "Wall", plus=1.4)
        with m.cote(bb, "E") as d:
            m.pignon_leve(-d, d, 25.0, 36.6, 1.2, 0, "Wall", plus=1.4)
        m.toit2(*bb, 25.0, 35.8, 1.1, -1.0, larg=2.2, rang=2.8)
    with m.cote(b, "S"):
        with m.a(0, -.06, 25.6):                                                                 # porte du grenier et monte-sac
            m.bx("Charbon", -1.9, -.05, 0, 3.8, .3, 5.4), m.encadrement(-1.9, 1.9, 0, 5.4, s=.3)
            for s in (-1, 1):
                with m.a(s * 2.1, -.3, 0, 14 if s > 0 else 166):
                    m.volet("AccentC", 1.9, 5.4, s)
        m.poulie(0, .4, 33.2, 21.6, 3.6)
        auvent(m, -8.0, .8, 12.4, 5.2, 2.4, 6)
        for j in range(2):                                                                       # gradins de casiers
            y, z = -1.1 - 1.9 * (1 - j), 1.6 + 1.5 * j
            m.bx("WoodB", -7.4, y - .95, -.4, 7.8, 1.9, z + .2)
            for i in range(4):
                x = -6.4 + i * 1.95
                m.bx("Wood", x - .92, y - .9, z - .2, 1.84, .16, .75), m.bx("Wood", x - .92, y + .7, z - .2, 1.84, .16, .9), m.bx("Wood", x + .86, y - .9, z - .2, .16, 1.7, .8)
                m.tas_farine(x, y - .08, z + .05, .8, .5, ("Ble", "Paille", "Foliage", "Fleur", "Terre", "Cloth", "Ble", "RoofB")[i + 4 * j])
        m.col((-3.5, -2.9, 1), (7.8, 2.0, 2.2)), m.col((-3.5, -1.1, 1.7), (7.8, 2.0, 3.6))
        with m.a(7.4, -.4, 12.8):                                                                 # enseigne : un grand épi doré
            m.poutre("Trim", (0, .4, 1.6), (0, -3.0, 1.6), .2), m.plaque("Accent", [(-1.3, -2.6), (1.3, -2.6), (1.3, .8), (0, 1.3), (-1.3, .8)], .22, Matrix.Translation((0, -1.9, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
            for k in range(5):
                for s in (-1, 1):
                    m.poutre("Or", (0, -1.9 + s * .1, -1.7 + k * .45), (0, -1.9 + s * .55, -1.2 + k * .45), .5, .28, fin=.3)
    m.balance(6.6, -11.2, 3.2, 1.1), m.table(6.6, -11.2, 4.2, 2.2, 0, 3.2)
    for i in range(3):
        m.sac(-9.6 - .4 * (i % 2), -11.6 + i * 2.0, 0, 1.0, ("Ble", None, "Paille")[i])
    m.panier(-7.6, -13.4, 0, "Ble"), m.panier(-5.4, -13.8, 0, "Pain"), m.caisse(9.8, -7.6, 0, (2.2, 2, 1.7), 8, "Ble")
    cheminee(m, -4.6, 7.4, 27, 40.4, 2.8, 2.6, 2), m.girouette(0, -6.6, 38.8, 1.1, "epi", 22, "Or"), pigeon(m, 5.4, -8.2, 25.6, 30)
    m.tas_farine(3, -14.4, .02, 1.8, .14), m.point("grainetiere", -3.6, -14.6, 0)


# ================================================================================================ petit décor
@modele("pile_de_sacs", "decor", "Grosse pile de sacs de farine sur palette, bâche rayée relevée, coulée de farine.", pieces=8, prof=.4)
def pile(m):
    for i in range(6):
        m.bx("WoodB", -4.6 + i * 1.6, -2.6, .3, 1.2, 5.2, .22)
    for y in (-2.0, 0, 2.0):
        m.bx("Wood", -4.8, y - .3, -.3, 9.6, .6, .6)
    m.pile_sacs(0, .9, .5, 4, 5, 0), m.pile_sacs(0, -1.2, .5, 4, 3, 0)
    m.sac(-5.8, -2.6, 0, 1.05), m.sac(-4.6, -4.2, 0, 1.05, "Farine"), m.sac(4.4, -4.0, 0, 1.0, couche=20)
    n = 6
    for i in range(n):
        a, c = lerp(-2.6, 5.4, i / n), lerp(-2.6, 5.4, (i + 1) / n)
        Q = [(x, y, z + .12 * math.sin(x * 2.1)) for y, z in ((2.9, 1.5), (2.2, 4.4), (.7, 5.35), (-.4, 4.9), (-1.0, 3.9)) for x in (a, c)]
        m.toile("AccentB" if i % 2 else "Cloth", Q, [(2 * j, 2 * j + 2, 2 * j + 3, 2 * j + 1) for j in range(4)], .1)
    m.tas_farine(-4.6, -4.4, .02, 2.2, .2), m.tas_farine(3, -4.6, .02, 1.4, .14)


@modele("bascule_a_grain", "decor", "Bascule à grain : plateau au ras du sol, colonne, fléau de laiton gradué et poids ; on peut y monter.", pieces=8, prof=1.0)
def bascule(m):
    m.biseau("Wood", (0, 0, .25), (8.0, 6.4, .5), .1), m.col((0, 0, .1), (8, 6.4, .8))
    for i in range(6):
        m.bx("WoodB", -3.6 + i * 1.2, -2.8, .5, 1.12, 5.6, .16)
    for x, y in ((-3.9, -3.1), (3.9, -3.1), (-3.9, 3.1), (3.9, 3.1)):
        m.bc("Trim", x, y, .45, .8, .8, .5, g=.03)
    for s in (-1, 1):
        m.poutre("Wood", (s * 1.4, 3.4, -.8), (s * .9, 3.4, 9.0), .6, g=.04)
        m.poutre("Wood", (s * 2.6, 3.4, 0), (s * 1.2, 3.4, 3.6), .4)
    m.bc("Wood", 0, 3.4, 9.2, 3.2, 1.2, .8, g=.05), m.bc("Accent", 0, 3.4, 9.75, 3.7, 1.7, .3), m.col((0, 3.4, 4.8), (3.2, 1.2, 9.8))
    m.poutre("Or", (-2.0, 2.7, 7.0), (5.6, 2.7, 7.0), .2, .5), m.poutre("Trim", (0, 3.4, 7.2), (0, 2.3, 7.2), .35), m.col((2, 2.7, 7), (7.4, .5, .7))
    for i in range(12 if not m.lod else 0):
        m.bc("Trim", .8 + i * .38, 2.58, 7.12, .06, .06, .3)
    m.tour("Trim", [(.38, -.7), (.42, 0), (.2, .15), (.1, .5)], 9, 3.4, 2.7, 6.5), m.tour("Trim", [(.6, 0), (.6, .8), (.25, 1.0), (.1, 1.9)], 10, 5.5, 2.7, 4.9)
    for q in (-1, 1):
        m.poutre("Trim", (-1.9, 2.7, 6.9), (-1.9 + q * 1.4, 1.6, .66), .1)
    m.sac(-1.4, -.4, .66, 1.05), m.sac(.6, .4, .66, 1.05), m.sac(-.2, -1.6, .66, 1.0, couche=8)
    for i, r in enumerate((.6, .5, .4, .3)):
        m.tour("Trim", [(r, 0), (r, r * 1.5), (r * .4, r * 1.8), (r * .5, r * 2.4), (.05, r * 2.5)], 9, 2.2 + i * 1.2 if i < 2 else 3.0 + (i - 2) * 1.0, -4.0 if i < 2 else -4.9, 0)
    m.tas_farine(-1, -4.6, .02, 1.6, .14), m.point("peseur", 2.6, 5.4, 0)


@modele("grenier_sur_pilotis", "decor", "Grenier à grain sur pilotis de pierre à chapeaux (contre les rongeurs) : caisse de planches, galerie, échelle, toit de tuiles.", pieces=8, prof=2.0)
def grenier(m):
    z0 = 6.0
    for x in (-6, 0, 6):
        for y in (-4.4, 4.4):
            m.tour("Stone", [(1.15, -2), (1.1, .3), (.75, 4.1), (.75, 4.2)], 10, x, y), m.tour("StoneB", [(1.0, 4.1), (1.75, 4.35), (1.7, 4.8), (.9, 5.05)], 12, x, y), m.col((x, y, 1.5), (1.8, 1.8, 7))
    for y in (-4.4, 4.4):
        m.poutre("Wood", (-8, y, 5.4), (8, y, 5.4), .8, .9)
    for i in range(7):
        m.poutre("Wood", (-7.4 + i * 2.47, -7.0, 6.0), (-7.4 + i * 2.47, 5.8, 6.0), .5, .5)
    m.bx("WoodB", -8, -7.2, 6.2, 16, 13.2, .35), m.col((0, -.6, 6.05), (16, 13.2, 1.0))
    z0 = 6.55
    k = 20
    for s, y in ((-1, -4.6), (1, 5.4)):                                                           # murs de planches debout
        for i in range(k):
            x = -7 + 14 * (i + .5) / k
            if s < 0 and abs(x) < 2.2:
                continue
            m.bc(m.rng.choice(("WoodB", "WoodB", "Wood")), x, y, z0 + 4.2, 14 / k - .05, .35 + m.u(0, .12), 8.4 + m.u(-.1, .1))
    for x in (-7, 7):
        P_ = [(-4.6, z0), (5.4, z0), (5.4, z0 + 8.4), (.4, z0 + 13.6), (-4.6, z0 + 8.4)]
        m.ajoute("WoodB", [(x + s, y, z) for s in (-.2, .2) for y, z in P_], ((4, 3, 2, 1, 0), (5, 6, 7, 8, 9), *[(i, (i + 1) % 5, 5 + (i + 1) % 5, 5 + i) for i in range(5)]))
        s = 1 if x > 0 else -1
        for y in (-4.6, .4, 5.4):
            m.poutre("Wood", (x + s * .25, y, z0), (x + s * .25, y, z0 + (8.6 if y != .4 else 13.4)), .55)
        for z in (z0 + 4.2, z0 + 8.4):
            m.poutre("Wood", (x + s * .25, -4.8, z), (x + s * .25, 5.6, z), .45)
        m.col((x, .4, z0 + 4.2), (.7, 10.4, 8.6)), m.col((x, .4, z0 + 10.2), (.6, 5, 4))
    m.bx("Charbon", -7, 5.1, z0, 14, .1, 8.4), m.bx("Charbon", -2.3, -4.1, z0, 4.6, .15, 8.0), m.col((0, 5.4, z0 + 4.2), (14, .6, 8.6)), m.col((-4.6, -4.6, z0 + 4.2), (4.8, .6, 8.6)), m.col((4.6, -4.6, z0 + 4.2), (4.8, .6, 8.6)), m.col((0, -4.3, z0 + 4.2), (4.6, .4, 8.4))
    for i in range(6):
        m.bc("Accent", -1.9 + i * .76, -4.65, z0 + 3.85, .72, .3, 7.6)
    for z in (1.4, 6.4):
        m.bc("Trim", -.2, -4.9, z0 + z, 3.6, .14, .35)
    m.bc("Wood", 0, -4.7, z0 + 8.1, 5.6, .6, .7)
    for s in (-1, 1):
        m.bc("Wood", s * 2.5, -4.7, z0 + 4, .5, .6, 8)
    m.toit2(-7.2, 7.2, -4.8, 5.6, z0 + 8.4, z0 + 13.8, 2.6, 1.2, bord="chevrons", larg=2.2, rang=2.8)
    # galerie et échelle
    for a, c in ((-7.8, -1.6), (1.6, 7.8)):
        m.garde_corps((a, -7.0), (c, -7.0), 3.4, z0)
    m.echelle((0, -10.6, 0), (0, -7.2, z0 + 1.4), 2.4, 9)
    m.col_rampe((0, -10.6, 0), (0, -7.2, z0), 2.6, .5)
    m.sac(-5.4, -5.9, z0), m.sac(5.6, -5.9, z0, .95, "Ble"), m.sac(3.8, -5.9, z0, .95)
    m.gerbe(-3.4, 0, 0, 3.4, .8), m.gerbe(-1.8, .8, 0, 3.2, .8), m.tonneau(3.0, .6), m.caisse(3.4, -1.8, 0, (2.4, 1.8, 1.6), 14, "Ble")
    m.girouette(0, .4, z0 + 14.0, 1.1, "epi", 26, "Or")
    m.point("echelle", 0, -11.6, 0)


def _mat_girouette(nom, motif, notes, haut=11.0, cle="Trim"):
    @modele(nom, "decor", notes, pieces=8, prof=1.0, maxi=4000)
    def fn(m):
        m.tour("Stone", [(1.5, -1), (1.5, .5), (1.1, .9), (1.1, 1.5), (.7, 1.7)], 10), m.col((0, 0, .4), (2.2, 2.2, 2.6))
        m.poutre("Wood", (0, 0, 1.2), (0, 0, haut), .62, g=.03, fin=.75), m.col((0, 0, haut / 2), (.7, .7, haut))
        for s in (-1, 1):
            m.poutre("Wood", (s * 1.0, 0, 1.6), (0, 0, 4.4), .34), m.poutre("Wood", (0, s * 1.0, 1.6), (0, 0, 4.4), .34)
        m.tour("Accent", [(.55, 0), (.75, .15), (.75, .4), (.4, .7), (.2, .8)], 9, 0, 0, haut - .2)
        if motif == "moulinet":
            m.moulinet(0, 0, haut, 2.6, 8, 0)
        else:
            m.girouette(0, 0, haut + .2, 1.9, motif, 0, cle)
        for i in range(3):
            a = i * 2.1
            m.ruban((.3 * math.cos(a), .3 * math.sin(a), haut - 1.0 - .5 * i), (math.cos(.5 + .2 * i), math.sin(.5 + .2 * i), 0), 3.4 - .5 * i, .6, ("AccentB", "Cloth", "Accent")[i])
        m.tas_farine(.6, -1.9, .02, 1.1, .12)
    return fn


_mat_girouette("girouette_coq", "coq", "Girouette sur mât, coq doré.", 11.5, "Or")
_mat_girouette("girouette_epi", "epi", "Girouette sur mât, épi de blé.", 10.0, "Or")
_mat_girouette("girouette_chat", "chat", "Girouette sur mât, chat de fer.", 9.0)
_mat_girouette("girouette_moulinet", "moulinet", "Moulinet à huit pales sur mât.", 10.5)
