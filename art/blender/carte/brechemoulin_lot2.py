"""Lot 2 : la halle au grain (visitable) et quatre maisons : meunière (visitable), four à pain, ancien moulin, pigeonnier."""
import math

import brechemoulin_outils as B
from brechemoulin_commun import (P, atre, auvent, balcon, cheminee, lerp, lierre, linge, lit, maison, pigeon, pigeonnier, pignons, plafonnier, pot, registre)
from mathutils import Matrix, Vector

MODELES, modele = registre()
RX = Matrix.Rotation(math.pi / 2, 4, "X")

# ================================================================================================ halle au grain
HB, HH, HZ, HF = (-28, 28, -17, 17), 28.0, 15.0, 39.0
HALLE = B.teintes(pieces=dict(StoneB="StoneB", Wall="StoneB", WallB="StoneB", Trim="Trim", Etain="Trim", Or="Trim", WoodB="WoodB", Sol="WoodB", Accent="WoodB", AccentC="WoodB"),
                  _matieres=dict(B.TEINTES["_matieres"], StoneB=("Limestone", "pierre_lisse")))


@modele("halle_au_grain", "batiment_unique", "Halle au grain : arcades de pierre ouvertes sur la place, grenier à l'étage, pignons à redents, lanterneau à girouette. Visitable, étage à 15 studs par l'escalier du fond ; planchers et meubles dans `halle_au_grain_interieur`. "
        "On entre par n'importe quelle arcade.", HALLE, visitable=True, maxi=60000, pieces=8, plus=dict(interieur="halle_au_grain_interieur.glb", arcades=[[x, y, 7.6, 12.4] for y in (-17, 17) for x in (-10.8, 0, 10.8)] + [[x, 0, 8.4, 12.4] for x in (-28, 28)]))
def halle(m):
    A = [("a", x, .3, 7.6, 12.4, dict(fleche=3.6)) for x in (-21.4, -10.8, 0, 10.8, 21.4)]
    hautes = [("f", x, 18.6, 3.2, 5.2) for x in (-21.4, -10.8, 10.8, 21.4)]
    cote = [("a", x, .3, 8.4, 12.4, dict(fleche=3.8)) for x in (-10.2, 0, 10.2)]
    m.corps(HB, HH, dict(S=A + hautes + [("v", 0, HZ + .6, 4.6, 8.2)], N=[A[1], A[2], A[3], ("f", -21.4, 4.5, 3.4, 5.4), ("f", 21.4, 4.5, 3.4, 5.4)] + [("f", x, 18.6, 3.2, 5.2) for x in (-21.4, -10.8, 0, 10.8, 21.4)],
                        E=[(*c[:5], c[5]) for c in cote] + [("f", x, 18.6, 3.0, 5.0) for x in (-8.5, 8.5)], O=cote + [("f", x, 18.6, 3.0, 5.0) for x in (-8.5, 8.5)]), t=1.6, creux=True, dens=.3)
    m.bx("StoneB", HB[0] - .3, HB[2] - .3, -3, 56.6, 34.6, 3.3), m.col((0, 0, -1.35), (56.6, 34.6, 3.3))
    if not m.lod:                                                                           # bandeau entre les étages, contreforts d'angle, marches
        for c in "SENO":
            with m.cote(HB, c) as d:
                x = -d
                while x < d - .2:
                    w = min(m.u(2.4, 3.6), d - x)
                    m.bx("StoneB", x + .03, -.45, HZ - .6, w - .06, .6, .8, .03)
                    x += w
                for s in (-1, 1):
                    m.hexa("Stone", [(s * d - 1.5 * (s > 0), -1.6, -3), (s * d + 1.5 * (s < 0), -1.6, -3), (s * d + 1.5 * (s < 0), .2, -3), (s * d - 1.5 * (s > 0), .2, -3)],
                           [(s * d - 1.4 * (s > 0), -1.0, 11), (s * d + 1.4 * (s < 0), -1.0, 11), (s * d + 1.4 * (s < 0), .2, 12.4), (s * d - 1.4 * (s > 0), .2, 12.4)])
                    m.col((s * (d - .75), -.6, 5), (1.5, 1.6, 13))
    pignons(m, HB, HH, HF, 6, plus=1.2)
    m.toit2(-28, 28, -17, 17, HH, HF, 1.1, -1.4, larg=2.3, rang=2.9)
    for c in "EO":
        with m.cote(HB, c):
            m.meule(0, -.1, HF - 5.2, 2.0, .7, RX @ Matrix.Translation((0, 0, -.3))), m.girouette(0, .8, HF + 1.4, 1.1, "epi" if c == "E" else "coq", 20 if c == "E" else -70)
    # baie de levage : volets ouverts, potence, sac
    with m.a(0, -17):
        m.encadrement(-2.3, 2.3, HZ + .6, HZ + 8.8, s=.3)
        for s in (-1, 1):
            with m.a(s * 2.5, -.35, HZ + .6, 12 if s > 0 else 168):
                m.volet("Accent", 2.3, 8.2, s)
        m.poulie(0, .4, HZ + 10.9, 9.0, 4.6)
    # lanterneau
    zc = HF - 2.2
    m.bc("Wood", 0, 0, zc + 1.6, 7, 7, 5.6), m.col((0, 0, zc + 4), (7, 7, 10))
    for s in (-1, 1):
        for q in (-1, 1):
            m.poutre("Wood", (s * 3.1, q * 3.1, zc + 4.2), (s * 3.1, q * 3.1, zc + 9.2), .6)
        for k in range(5 if not m.lod else 1):
            for c in (0, 90):
                with m.a(0, 0, 0, c):
                    m.poutre("Accent", (-3, s * 3.1, zc + 5 + k * .85), (3, s * 3.1, zc + 5 + k * .85), .5, .16)
    m.croupe_tuiles(-3.2, 3.2, -3.2, 3.2, zc + 9.2, zc + 14, .9, 4.1)
    m.girouette(0, 0, zc + 14.6, 1.6, "epi", 30, "Or")
    for x, y, r in ((-17, -20, 2.4), (3, -21.5, 3.0), (16, -19.6, 1.8)):
        m.tas_farine(x, y, .02, r, .18)
    m.pile_sacs(-16.1, -20.0, 0, 2, 3, 0), m.charrette(17, -26, 0, 74, "gerbes")
    for p in ((5.6, -19.2), (7.2, -20.4)):
        m.sac(*p)
    m.tonneau(-26, -20.4), m.caisse(26.4, -20.2, 0, (2.4, 2, 1.8), 12, "Ble")
    m.point("marchande_grain", -6, -21, 0), m.point("charrette", 17, -26, 0), m.point("entree", 0, -19, .3)


@modele("halle_au_grain_interieur", "interieur", "Intérieur de la halle : piles de pierre, cases à grain, grande balance, table des mesures ; grenier à l'étage (15 studs).", B.teintes(pieces=B.INTERIEUR), groupe="halle_au_grain", maxi=40000, pieces=8, visitable=True, prof=0.0)
def halle_dedans(m):
    x0, x1, y0, y1 = -26.4, 26.4, -15.4, 15.4
    trou = (12.6, 26.4, 11.0, 15.4)
    m.plafond(x0, x1, y0, y1, HZ, 3.6, .9, "Y", trou=trou)
    for x in (-16.1, -5.4, 5.4, 16.1):
        for y in (-5.6, 5.6):
            m.tour("StoneB", [(1.35, .3), (1.35, .9), (1.0, 1.2), (.92, 9.8), (1.1, 10.2), (1.45, 10.8), (1.45, 11.4)], 12, x, y), m.col((x, y, 5.8), (2, 2, 11.4))
            for s in (-1, 1):
                m.poutre("Wood", (x, y, 11.0), (x + s * 3.6, y, 13.2), .7, .8)
            for c in range(2):
                m.poutre("Wood", (x + (c * 2 - 1) * .06, y, 11), (x, y + (c * 2 - 1) * 2.4, 13.2), .6)
    for y in (-5.6, 5.6):
        m.poutre("Wood", (x0, y, 13.5), (x1, y, 13.5), 1.1, .9), m.col((0, y, 13.5), (x1 - x0, 1.1, 1))
    # cases à grain le long du fond, entre les arcades
    with m.a(-21.2, 11.6, .3):
        m.coffre_grain(8.6, 6.0, 3.6)
    with m.a(-21.6, 3.0, .3):
        m.coffre_grain(6.6, 5.4, 3.0)
    # table des mesures : dalle de pierre creusée de godets
    with m.a(-10.8, 0, .3):
        m.biseau("StoneB", (0, 0, 2.9), (7.4, 3.2, .8), .12)
        for s in (-1, 1):
            m.bc("Stone", s * 2.6, 0, 1.25, 1.1, 2.6, 2.5, g=.04)
        for i, r in enumerate((1.05, .85, .65, .45)):
            m.tour("StoneB", [(r, 3.25), (r + .16, 3.25), (r + .16, 3.62), (r, 3.62), (r, 3.25)], 16, -2.5 + i * 1.95 - i * i * .12, 0, 0, bouchons=False), m.tour("Ble", [(r, 3.3), (r * .5, 3.5 + .12 * (i % 2)), (.05, 3.6)], 12, -2.5 + i * 1.95 - i * i * .12, 0)
        m.col((0, 0, 1.65), (7.4, 3.2, 3.3))
    grande_balance(m, 8.6, .2, .3)
    m.table(21.4, -9.6, 7, 3, 90, 3.3, .3), m.livre_compte(21.3, -8.4, 3.6), m.bougie(21.0, -11.6, 3.6), m.tabouret(18.8, -9.4, .3), m.balance(21.6, -10.2, 3.6, .9)
    m.pile_sacs(-23.6, -8.6, .3, 3, 4, 90, 1), m.pile_sacs(-20.8, -12.6, .3, 2, 3, 0), m.pile_sacs(23.4, 2.0, .3, 3, 3, 90, 1)
    for p in ((-15.4, -12.8), (-14.0, -11.6), (13.6, -3.4), (14.8, -1.8), (4.0, 3.2)):
        m.sac(*p, .3)
    m.sac(-8.6, 6.4, .3, 1.05, "Ble"), m.sac(12.9, .2, .3, 1.05, "Farine")
    for x, y, r in ((8, -3, 2.6), (-10, 3.4, 2.2), (0, -9, 1.8), (20, 6, 1.8)):
        m.tas_farine(x, y, .31, r, .14)
    m.escalier((8.0, 13.2, .3), (22.6, 13.2, HZ), 3.8, rampe=(1,))
    for x, y in ((-10.8, -8), (10.8, -8), (0, 8), (-21, 0), (21, 6)):
        plafonnier(m, x, y, 12.6)
    # grenier
    m.garde_corps((12.4, 10.8), (26.2, 10.8), 3.6, HZ), m.garde_corps((12.4, 10.8), (12.4, 15.2), 3.6, HZ)
    for x, y, w, d, h in ((-20.5, 9.6, 9, 9, 4.6), (-8.0, 10.4, 8, 7, 4.0), (3.6, 10.6, 8, 7, 5.0), (-20.6, -9.4, 9, 8, 3.8)):
        with m.a(x, y, HZ):
            m.coffre_grain(w, d, h)
    m.pile_sacs(-7.6, -12.4, HZ, 3, 4, 0), m.pile_sacs(8.8, -12.6, HZ, 3, 3, 0), m.pile_sacs(22.4, -10.4, HZ, 3, 4, 90)
    for p in ((-3.2, -11.6), (3.4, -10.4), (14.6, -11), (16.0, -9.4), (22, 4)):
        m.sac(*p, HZ)
    for i in range(3):
        m.gerbe(17.5 + i * 1.7, 4.6 + .4 * (i % 2), HZ, 3.4, .8)
    for y in (-8.0, 8.0):                                                                   # charpente
        for x in (-18, -6, 6, 18):
            m.poutre("Wood", (x, y, HZ), (x, y, 33.0), .9), m.col((x, y, HZ + 6), (.9, .9, 12))
            m.poutre("Wood", (x, y, 27), (x + 3.4, y, 32.2), .6), m.poutre("Wood", (x, y, 27), (x - 3.4, y, 32.2), .6)
        m.poutre("Wood", (x0, y, 33.0), (x1, y, 33.0), .9, 1.0), m.col((0, y, 33), (x1 - x0, .9, 1))
    for x in (-18, -6, 6, 18):
        m.poutre("Wood", (x, -15.4, 27.6), (x, 15.4, 27.6), .9, 1.1), m.poutre("Wood", (x, 0, 27.6), (x, 0, 37.4), .8)
        m.col((x, 0, 27.6), (.9, 30.8, 1.1)), m.col((x, 0, 32.5), (.8, .8, 10))
        for s in (-1, 1):
            m.poutre("Wood", (x, s * 16, 28.0), (x, 0, 38.0), .6, .8), m.col_rampe((x, s * 16, 28.4), (x, 0, 38.4), .7, .9)
    m.echelle((20.0, -3, HZ), (20.0, -.2, 27.6))
    for x, y in ((-12, -6), (0, 0), (12, 6), (12, -8), (-12, 8)):
        plafonnier(m, x, y, 27.0 if y == 0 else 32.4, 1.8 if y == 0 else 7.0)
    m.point("peseur", 8.6, 4.6, .3), m.point("grenier", 0, 0, HZ)


def grande_balance(m, x, y, z):
    """Bascule à grain : potence, fléau de fer, deux plateaux tenus par des chaînes, poids de fonte."""
    with m.a(x, y, z):
        m.biseau("Wood", (0, 0, .2), (6.4, 2.6, .4), .08)
        for s in (-1, 1):
            m.poutre("Wood", (0, s * 1.0, .3), (0, s * .3, 9.4), .5), m.poutre("Wood", (s * 2.4, 0, .4), (0, 0, 4.4), .4)
        m.bc("Wood", 0, 0, 9.4, .9, 1.4, .8)
        m.poutre("Trim", (-3.7, 0, 9.0), (0, 0, 8.7), .22, .5, fin=1.3), m.poutre("Trim", (3.7, 0, 8.2), (0, 0, 8.7), .22, .5, fin=1.3)
        m.poutre("Trim", (0, 0, 8.6), (0, 0, 7.2), .14, .3, fin=.3)
        for s, h in ((-1, 9.0), (1, 8.2)):
            for q in (-1, 1):
                for r in (-1, 1):
                    m.poutre("Trim", (s * 3.6, 0, h), (s * 3.6 + q * 1.35, r * 1.1, h - 5.2), .08)
            m.bc("WoodB", s * 3.6, 0, h - 5.3, 3.0, 2.6, .22), m.col((s * 3.6, 0, h - 5.0), (3, 2.6, .8))
        m.sac(-3.9, 0, 3.85, .9, col=False, couche=90), m.sac(-3.0, .1, 3.85, .85, col=False, couche=95)
        for i, r in enumerate((.42, .36, .3)):
            m.tour("Trim", [(r, 0), (r, r * 1.5), (r * .4, r * 1.7), (r * .5, r * 2.3), (.05, r * 2.4)], 8, 3.0 + i * .85, 0, 3.0)
        m.col((0, 0, 4.8), (1.4, 1.6, 9.8)), m.col((0, 0, .2), (6.4, 2.6, .4))


# ================================================================================================ maison de la meunière
MB, MH = (-18, 8, -8, 10), 27.0


def meuniere_dedans(m):
    x0, x1, y0, y1 = -16.8, 6.8, -6.8, 8.8
    trou = (-16.8, -5.2, 4.6, 8.8)
    m.plafond(x0, x1, y0, y1, .3, 40, .1, "Y", col=False)
    m.plafond(x0, x1, y0, y1, 14.3, 3.2, .8, "Y", trou=trou), m.plafond(x0, x1, y0, y1, 26.8, 3.8, .8, "Y")
    m.escalier((-4.6, 6.7, .3), (-16.0, 6.7, 14.3), 3.8, rampe=(1,))
    m.garde_corps((-5.1, 4.5), (-5.1, 8.6), 3.6, 14.3), m.garde_corps((-13.0, 4.5), (-5.1, 4.5), 3.6, 14.3)
    with m.a(x1, 2.0, .3, -90):
        atre(m, 6.2, 5.0, 13.4)
    m.table(-3.4, -.6, 7.4, 3.2, 0, 3.3, .3), m.banc(-3.4, -3.1, 6.4, z=.3), m.banc(-3.4, 1.9, 6.4, z=.3)
    m.miche(-5.2, -.6, 3.62, .55), m.miche(-4.4, -.2, 3.62, .48), m.cruche(-2.2, -.4, 3.62, .7, "Accent"), m.bol(-1.2, -1.2, 3.62), m.bol(-3.6, -1.4, 3.62, .34, "WoodB"), m.bougie(-3.0, .4, 3.62)
    m.tas_farine(-3.4, -1.0, 3.6, .8, .06)
    with m.a(-10.4, y0 + .02, 0, 180):
        m.etagere(0, 0, 9.4, 4.6, 1), m.etagere(-.2, 0, 7.4, 4.6, 1)
    m.armoire(-15.4, -2.4, .3, 90, 4.6, 7.8), m.sac(-15.4, -5.6, .3), m.sac(-13.8, -5.8, .3, 1.0, "Farine"), m.sac(-15.2, 1.4, .3, .95)
    m.tonneau(5.4, -5.4, .3, .95, 2.5), m.panier(3.6, -5.6, .3, "Pain"), m.pendus(-3, 3.4, 13.0, 7, "herbes"), m.pendus(2.4, -3.4, 13.0, 4.5, "oignons")
    m.chaise(3.2, -1.8, 60, .3), m.biseau("AccentB", (-3.4, -.6, .38), (10.4, 7.4, .1), .04)
    plafonnier(m, -9.5, -1.6, 12.6)
    # étage : chambre et bureau
    lit(m, 3.8, 4.6, 14.3), m.coffre(3.8, -.8, 14.3, 0, (3.4, 1.8, 1.8)), m.armoire(5.6, -4.6, 14.3, -90, 4.4, 7.4)
    m.table(-10.6, -4.6, 5.4, 2.4, 0, 3.2, 14.3), m.livre_compte(-10.6, -4.6, 17.5), m.bougie(-8.8, -4.4, 17.5), m.chaise(-10.6, -2.4, 180, 14.3)
    m.tabouret(1.0, 5.6, 14.3, 2.0), m.bougie(1.0, 5.6, 16.3), m.biseau("AccentB", (-2.6, -1.2, 14.38), (7.4, 5.4, .1), .04)
    m.tour("WoodB", [(1.3, 0), (1.5, .5), (1.6, 1.3), (1.48, 1.3), (1.4, .5)], 12, -15.0, 1.2, 14.3), m.sac(-15.4, -5.2, 14.3, .9)
    with m.a(-3.4, y0 + .02, 0, 180):
        m.etagere(0, 0, 21.0, 5, 1)
    with m.a(x0, 4.6, 0, 90):
        m.tour("WoodB", [(1.05, 0), (1.2, 0), (1.2, .5), (1.05, .5), (1.05, 0)], 16, 0, -.05, 21.5, m=RX, bouchons=False), m.tour("Cloth", [(1.08, .1), (1.08, .2)], 14, 0, -.05, 21.5, m=RX)
    plafonnier(m, -2, 0, 25.4, 1.6)
    m.point("habitante", -3.4, 4.0, .3), m.point("lit", 3.8, 4.6, 14.3)


@maison(modele, "maison_meuniere", "Maison de la meunière : deux étages de pierre blonde, pignons à redents, galerie de bois bleu, cellier en appentis, petite éolienne de toit.", meuniere_dedans)
def meuniere(m):
    m.corps(MB, MH, dict(S=[("p", 1.6, .35, *P, dict(cle="AccentC", style="croix")), ("f", -7.0, 4.2, 3.6, 4.8, dict(carreaux=(3, 3), fleurs=True)), ("v", 1.6, 14.6, 4.6, 8.4), ("f", -7.6, 18.0, 3.2, 4.8)],
                        N=[("f", -5, 18.4, 2.8, 4.4), ("f", 6, 5, 2.6, 4.0)], E=[("f", -4.4, 18.2, 2.8, 4.6)], O=[("f", 3.6, 5.0, 2.8, 4.2), ("f", 2.0, 18.2, 2.8, 4.6)]), creux=True)
    pignons(m, MB, MH, 36.4, 5)
    m.toit2(-18, 8, -8, 10, MH, 35.4, 1.1, -1.0)
    m.bx("Stone", -17, -7, -3, 24, 16, 3.05), m.col((-5, 1, -1.4), (24, 16, 3.2))
    with m.cote(MB, "S"):
        m.encadrement(-.7, 3.9, 14.6, 23, appui=False)
        balcon(m, -4.2, 10.6, 14.4, 3.8, toit=8.6)
        n = 7
        for i in range(n if not m.lod else 1):
            a, b = lerp(-4.8, 11.2, i / n), lerp(-4.8, 11.2, (i + 1) / n)
            m.bx("Accent", a + .03, -4.6, 22.9, b - a - .06, .3, .8)
        m.versant((-5.0, -4.7, 22.9), (11.4, -4.7, 22.9), (11.4, .1, 25.2), (-5.0, .1, 25.2), 2.3, 1.75, ep=.28, sous="Wood", epais=.25, forme="tuile"), m.col_rampe((3.2, -4.7, 23.6), (3.2, .1, 25.9), 16.4, .8)
    # cellier en appentis à l'est
    c = (8, 16.4, -4, 9)
    m.corps(c, 8.6, dict(S=[("f", .4, 3.4, 2.4, 3.2)], E=[("f", 0, 3.4, 2.6, 3.4)]), mur="Wall", sauf="O")
    m.pan((17.3, -4.6, 8.1), (17.3, 9.6, 8.1), (8, 9.6, 12.4), (8, -4.6, 12.4))
    for y, s in ((-4, 0), (9, 180)):
        with m.a(12.2, y, 0, s):
            t = -1 if s else 1
            m.ajoute("Wall", [(x, yy, z) for yy in (0, 1.2) for x, z in ((-4.2 * t, 8.6), (4.2 * t, 8.6), (-4.2 * t, 12.0))], ((0, 1, 2), (5, 4, 3), (3, 4, 1, 0), (4, 5, 2, 1), (5, 3, 0, 2)))
    cheminee(m, 6.2, 3.0, 28, 41, 3.2, 3.0, 2)
    m.moulinet(-15.6, 1, 37.4, 2.4, 6, 18), m.girouette(6.6, 1, 38.6, .9, "epi", 25, "Accent")
    # devant : banc, sacs, meule en guise de seuil, coulées de farine
    m.banc(-11.6, -10.2, 5.4, 4), m.pile_sacs(4.0, -10.0, 0, 2, 2, -4), m.sac(-14.9, -10.2, 0, 1.05, "Farine")
    pot(m, .2, -10.4, 0, 1.0), pot(m, 12.4, -6.2, 0, .9), m.tas_farine(-3.4, -13.2, .02, 2.6, .16), m.tas_farine(5, -13, .02, 1.6, .14)
    with m.cote(MB, "S"):
        lierre(m, -12.4, -9.6, .6, 21, 50)
    m.point("habitante", -3.4, -14.5, 0)


# ================================================================================================ maison du four
@maison(modele, "maison_du_four", "Maison du four à pain : pignon à redents sur la rue, étal sous un auvent rayé, gros four rond qui sort du mur, haute souche ronde.")
def four(m):
    b = (-9, 9, -9, 13)
    m.corps(b, 17.5, dict(S=[("p", -4.6, .35, *P, dict(cle="Accent")), ("f", 4.0, 3.6, 6.4, 4.8, dict(volets=None, carreaux=(4, 2)))], N=[("f", 0, 5, 3, 4.4)], E=[("f", 7.0, 10.5, 2.6, 4)], O=[("f", -4, 5, 3, 4.4), ("f", 5, 5, 3, 4.4)]), mur="Wall")
    with m.a(0, 2, 0, 90):
        bb = (-11, 11, -9, 9)
        pignons(m, bb, 17.5, 26.6, 5)
        m.toit2(*bb, 17.5, 25.6, 1.1, -1.0)
    with m.cote(b, "S"):
        m.fenetre(-1.6, 1.6, 17.0, 21.2, applique=True, volets="Accent"), m.encadrement(-1.6, 1.6, 17.0, 21.2, appui=False)
        auvent(m, -.6, 8.8, 11.2, 5.4, 2.4, 6)
        m.bx("WoodB", .2, -2.4, 3.0, 7.6, 2.3, .3), m.col((4, -1.2, 1.7), (7.6, 2.4, 3.2))                      # étal : planche, pains, panier
        for x in (.5, 7.5):
            m.poutre("Wood", (x, -2.2, -.5), (x, -2.2, 3.0), .4)
        m.bx("Accent", .4, -2.3, .4, 7.2, .2, 2.5)
        for i in range(9):
            m.miche(.9 + (i % 5) * 1.5, -1.7 + .85 * (i // 5), 3.3, m.u(.42, .6))
        for i in range(5):
            m.poutre("Pain", (5.6 + i * .32, -.4, 3.45), (5.7 + i * .32, -1.0, 5.4), .22, .26, fin=.7)
        with m.a(-9.4 + 1.8, 0, 11.4):
            m.potence(1.6, 1.1)
        with m.a(.0, -.3, 14.2, 0):                                                                               # enseigne : une miche dorée
            m.plaque("Accent", [(-1.9, -.9), (1.9, -.9), (2.2, 0), (1.9, .9), (-1.9, .9), (-2.2, 0)], .2), m.plaque("Pain", [(-1.3, -.4), (1.3, -.4), (1.45, .1), (.9, .6), (-.9, .6), (-1.45, .1)], .5, Matrix.Translation((0, -.1, 0)))
    # le four
    n = 20 if not m.lod else 10
    m.tour("Stone", [(6.0, -3), (6.0, 3.0), (6.3, 3.0), (6.3, 3.6), (5.9, 3.6), (5.6, 5.8), (4.4, 8.0), (2.4, 9.4), (.05, 9.9)], n, 12.0, 4.0), m.col_disque(5.9, 0, 5.4, 12, 4), m.col_disque(4.4, 5.4, 8.4, 12, 4), m.col_disque(2.2, 8.4, 9.8, 12, 4)
    for k in range(0 if m.lod else 46):                                                                           # briques et pierres du dôme
        a, t = m.u(-100, 100), m.rng.random()
        r, z = lerp(6.0, 5.0, t), lerp(.8, 7.2, t)
        with m.a(12, 4, 0, a + 90):
            m.pierre(m.rng.choice(("Stone", "StoneB", "StoneC", "RoofB")), (0, -r - .05, z), (m.u(1, 2), .5, m.u(.6, 1.0)), 0, .08)
    m.tour("Stone", [(1.9, 8.6), (1.7, 14), (1.45, 23), (1.8, 23.2), (1.8, 24), (1.2, 24.1)], 12, 12.6, 6.6), m.tour("Cuivre", [(1.0, 24), (.8, 25.2), (1.05, 25.4), (.05, 26.4)], 10, 12.6, 6.6), m.col((12.6, 6.6, 16), (3, 3, 17)), m.point("fumee", 12.6, 6.6, 27)
    with m.a(12.0, -1.7, 0):
        m.arc(-1.3, 1.3, 3.6, .6, n=7, ep=.6), m.bx("Charbon", -1.3, .3, 1.6, 2.6, .5, 3.4), m.bx("StoneB", -2.0, -1.5, 1.3, 4, 2.4, .4)
        for i in range(5):
            m.pierre("Glow", (m.u(-.9, .9), .1, 1.9), (.5, .4, .4), m.u(0, 90))
        m.lumiere(0, -1, 2.6, 16, 1.2, (255, 150, 70))
    m.buches(13.8, -6.6, 4.4, 3.2, 2.2), m.col((16, -5.5, 1.6), (4.6, 2.4, 3.4))
    m.pile_sacs(-7.6, -11.0, 0, 1, 2), m.sac(-9.8, -11.6, 0, 1.0, "Farine"), m.tas_farine(-4.6, -13.2, .02, 2.4, .16), m.tonneau(10.4, -10.4)
    m.girouette(0, -8.4, 28.8, 1.0, "chat", 20)
    m.point("boulangere", 4, -7.4, 0), m.point("clients", 4, -15.5, 0)


# ================================================================================================ ancien moulin devenu maison
@maison(modele, "maison_ancien_moulin", "Vieille tour de moulin raccourcie et habitée : toit pointu de tuiles écailles, deux bras d'ailes nus, appentis de cuisine, balcon rond.")
def ancien(m):
    r0, r1, h, n = 10.4, 8.6, 26.0, 28 if not m.lod else 12

    def rr(z):
        return lerp(r0, r1, max(0, z) / h)
    m.tour("Wall", [(r0, -3), (r0, 0), (lerp(r0, r1, .5), h / 2), (r1, h)], n), m.col_disque(rr(3) + .15, -3, 9), m.col_disque(rr(13) + .15, 9, 18), m.col_disque(rr(22) + .15, 18, 27)
    for i in range(0 if m.lod else 26):
        with m.a(0, 0, 0, i * 360 / 26):
            m.bx(m.rng.choice(("Stone", "StoneC", "StoneD")), -1.28, -r0 - .35, -3, 2.56, 1.2, 3 + m.u(1.3, 2.6), .05)
    if not m.lod:
        for _ in range(150):                                                                                     # crépi tombé par plaques
            a, z = m.u(0, 360), m.u(2, 25)
            if B.O.noise.noise(Vector((math.cos(math.radians(a)) * 1.4, math.sin(math.radians(a)) * 1.4, z * .12))) < .02 or (z < 12 and a % 360 > 340 or a < 20 and z < 12):
                continue
            with m.a(0, 0, 0, a):
                m.pierre(m.rng.choice(("Stone", "StoneB", "StoneC", "StoneD")), (0, -rr(z) + .06, z), (m.u(1.4, 2.6), .5, m.u(.8, 1.2)), 0, .05)
    with m.a(0, -r0 - 1.0):
        for q in (-1, 1):
            m.bc("Stone", q * 3.3, .9, 3.7, 1.4, 2.4, 13.4, g=.04)
        m.bc("Stone", 0, .9, 9.9, 8.0, 2.4, 1.2, g=.04), m.col((0, .75, 5), (8, 2.1, 10.4))
        with m.a(0, -.35):
            m.encadrement(-2.6, 2.6, .35, 9.25, appui=False)
            m.porte(-2.6, 2.6, .35, 9.25, .9, cle="AccentC", seuil=True)
            m.bx("Charbon", -2.7, .7, 0, 5.4, .2, 9.4)
        m.meule(0, -.75, 0, 1.6, .5, Matrix.Translation((0, 0, 12.6)) @ RX)
    for a, z, w, hh in ((0, 16.2, 3.0, 4.6), (48, 8.5, 2.6, 4.0), (-52, 18.0, 2.6, 4.2), (120, 7, 2.6, 4), (150, 17.5, 2.6, 4), (-120, 12, 2.6, 4), (65, 19.4, 2.4, 3.6)):
        with m.a(0, 0, 0, a), m.a(0, -rr(z + hh / 2) - .12):
            m.fenetre(-w / 2, w / 2, z, z + hh, applique=True, fleurs=a == 0), m.encadrement(-w / 2, w / 2, z, z + hh, appui=False)
    m.tour("Wood", [(r1 - .2, h - .6), (r1 + .8, h - .2), (r1 + .9, h + .5), (r1 - .2, h + .5), (r1 - .2, h - .6)], n, bouchons=False)
    m.cone_tuiles(r1 + 1.5, h + .2, h + 14.5, bombe=-.07, rang=2.0, larg=1.8)
    m.tour("Cuivre", [(.9, 0), (.7, .8), (.3, 1.2), (.45, 1.8), (.05, 2.6)], 9, 0, 0, h + 14.2), m.girouette(0, 0, h + 16.2, 1.2, "coq", 24)
    # moyeu et bras d'ailes, sans toile
    with m.a(0, -r1 - .4, h + 2.6):
        m.cyl("Wood", (0, 4, 0), (0, -2.6, 0), .8, .7, 10), m.bc("Wood", 0, .2, 0, 3.4, 2.6, 3.4, g=.05)
        m.col((0, .8, 0), (3.2, 5, 3.2))
        bras = []
        for q in (22, 112, 202):
            with m.a(0, -2.0, 0, 0, Matrix.Rotation(math.radians(q), 4, "Y")):
                L = {22: 14, 112: 13, 202: 7.5}[q]
                m.poutre("Wood", (0, 0, 0), (0, 0, L), .6, .55, fin=.6, g=.03)
                bras.append((q, L))
                for k in range(int((L - 3) / 1.7) if not m.lod else 0):
                    if m.rng.random() < .8:
                        m.poutre("WoodB", (-1.0, 0, 3 + k * 1.7), (m.u(1.6, 2.4), -.05, 3 + k * 1.7 + m.u(-.15, .15)), .2)
                if L > 10:
                    m.poutre("WoodB", (1.9, 0, 3), (1.8, 0, L - 1), .2)
    for q, L in bras:                                                                          # une boîte tous les 2,5 studs le long du bras
        u, w, k = math.sin(math.radians(q)), math.cos(math.radians(q)), math.ceil(L / 2.5)
        for i in range(k):
            t = (i + .5) * L / k
            m.col((u * t, -r1 - 2.4, h + 2.6 + w * t), (2.6 * abs(u) + 1.9 * abs(w), .7, 2.6 * abs(w) + 1.9 * abs(u)))
    m.col((0, -r0 - .6, 12.6), (2.6, 1.6, 2.6))
    # appentis de cuisine
    c = (8.4, 17.4, -5, 7)
    m.corps(c, 8.4, dict(S=[("f", .6, 3.4, 3.0, 3.6, dict(fleurs=True))], E=[("f", 0, 3.6, 2.6, 3.4)]), sauf="O")
    m.pan((18.3, -5.7, 7.9), (18.3, 7.7, 7.9), (7.4, 7.7, 13.2), (7.4, -5.7, 13.2))
    for y, s in ((-5, 1), (5.8, 1)):
        m.ajoute("Stone", [(x, y + q, z) for q in (0, 1.2) for x, z in ((8.0, 8.4), (17.4, 8.4), (8.0, 12.7))], ((0, 1, 2), (5, 4, 3), (3, 4, 1, 0), (4, 5, 2, 1), (5, 3, 0, 2)))
    cheminee(m, 14.6, 5.0, 9, 17.5, 2.6, 2.4, 1)
    linge(m, (-9.0, -5.6, 8.6), (-17.6, -3.0, 7.4), 4), m.poutre("Wood", (-17.6, -3, -1.5), (-17.7, -3, 7.8), .4), m.col((-17.6, -3, 3.8), (.5, .5, 7.8))
    m.banc(-6.6, -11.4, 4.6, -28), m.sac(5.4, -12.4, 0, 1.0), m.sac(6.9, -11.6, 0, .95), pot(m, 12.0, -6.4, 0, 1.1), pot(m, 14.4, -6.2, 0, .8)
    m.tas_farine(1.0, -14.2, .02, 2.2, .15), m.meule(-13.2, -8.0, 0, 2.3, .9), m.col((-13.2, -8, .5), (4.2, 4.2, 1))
    m.point("habitant", 0, -15.5, 0)


# ================================================================================================ maison au pigeonnier
@maison(modele, "maison_au_pigeonnier", "Maison basse crépie et sa tour-pigeonnier carrée, boulins et planches d'envol, cour à muret sous la vigne.")
def pigeonnier_maison(m):
    b, t = (-6, 19, -6, 11), (-17, -6, -8, 4)
    m.corps(b, 13.5, dict(S=[("p", -3.2, .35, *P, dict(cle="Accent", style="croix")), ("f", -9.0, 4.0, 3.0, 4.6), ("f", 5.2, 4.0, 3.4, 4.6, dict(fleurs=True))], N=[("f", -6, 4.4, 3, 4.2), ("f", 5, 4.4, 3, 4.2)], E=[("f", 0, 4.4, 3, 4.4)]), mur="Wall", dens=.15)
    pignons(m, (-6, 19, -6, 11), 13.5, 21.4, 0, "E", cle="Wall")
    m.toit2(-6, 19, -6, 11, 13.5, 20.4, 1.1, -1.0, larg=2.4, rang=2.9)
    with m.cote(b, "E"):
        m.fenetre(-1.2, 1.2, 14.2, 17.0, applique=True, volets="Accent"), m.encadrement(-1.2, 1.2, 14.2, 17.0, appui=False)
    # tour
    m.corps(t, 29.0, dict(S=[("f", 0, 5.0, 3.0, 4.6), ("f", 0, 14.0, 2.6, 4.2)], O=[("f", 0, 9.0, 2.6, 4.2)], N=[("f", 0, 16.0, 2.6, 4)]), dens=.16)
    for z in (20.2, 28.0):
        for c in "SENO":
            with m.cote(t, c) as d:
                m.bx("StoneB", -d - .4, -.5, z, 2 * d + .8, .7, .6)
    for c in "SEO":
        with m.cote(t, c) as d:
            m.bx("Wall", -d + .8, -.12, 21.0, 2 * d - 1.6, .3, 6.8)
            pigeonnier(m, -d + 1.0, d - 1.0, 22.0, 3, 4)
    for i, (x, y, z, rz) in enumerate(((-13.6, -8.5, 23.95, 10), (-10, -8.5, 21.95, -30), (-8.4, -8.6, 25.95, 160), (-17.5, -1, 23.95, 80), (2.4, -5.6, 14.9, 40), (9, 2.5, 21.6, 90))):
        pigeon(m, x, y, z, rz, "Cloth" if i % 3 else "ClothB")
    m.croupe_tuiles(-17, -6, -8, 4, 29, 37, 1.1, 6.6), m.girouette(-11.5, -2, 37.6, 1.3, "poisson", 22)
    cheminee(m, 13.6, 7.4, 15, 24.6, 3.0, 2.6, 2)
    # treille devant la façade
    with m.cote(b, "S"):
        for x in (1.0, 7.0, 12.2):
            m.poutre("Wood", (x, -5.6, -1.5), (x, -5.6, 9.6), .45, g=.05), m.col((x, -5.6, 4.8), (.5, .5, 9.6)), m.poutre("Wood", (x, .2, 10.4), (x, -6.4, 9.6), .4, .5)
        for i in range(5):
            m.poutre("WoodB", (.2, -.8 - i * 1.25, 10.55 - i * .15), (13.0, -.8 - i * 1.25, 10.55 - i * .15), .22)
        for _ in range(24 if not m.lod else 0):
            x, y = m.u(.4, 12.8), m.u(-6.2, -.6)
            m.feuille(m.rng.choice(("Foliage", "Foliage", "FoliageB")), (x, y, 10.75 + .12 * y + m.u(-.5, .25)), (m.u(-1, 1), m.u(-1, 1), m.u(-.7, .1)), (.1, .1, 1), m.u(.45, .75), .5)
        for i in range(2 if not m.lod else 0):
            x, y = m.u(1, 12), m.u(-5.6, -1.2)
            for k in range(5):
                m.tour("Fleur", [(.02, 0), (.16, .12), (.14, .28), (.02, .36)], 5, x + .13 * math.cos(k * 2.4), y + .13 * math.sin(k * 2.4), 10.0 + .12 * y - k * .2)
        m.table(7.0, -3.2, 5.4, 2.4), m.banc(7.0, -5.0, 4.8), m.cruche(6.2, -3.2, 3.2, .7), m.miche(7.6, -3.1, 3.2, .45)
    for a, c in ((-4.6, 1.2), (6.4, 12.9)):                                                                      # muret de la cour
        m.bx("Stone", 6.5 + a, -13.9, -3, c - a, 1.1, 5.4) if a > 0 else None
    m.col((16.2, -13.4, 1.2), (6.5, 1.1, 2.4)), m.bx("StoneB", 12.8, -14.05, 2.4, 6.7, 1.4, .3)
    pot(m, 13.6, -13.4, 2.7, .8), pot(m, 18.4, -13.4, 2.7, .7)
    m.sac(-4.4, -9.2, 0), m.sac(-5.8, -10.2, 0, .95), m.tas_farine(-11, -11, .02, 2.0, .14), m.tonneau(-15.4, -10.2), m.panier(-12.6, -9.8, 0, "Ble")
    m.point("habitant", 3.2, -10.5, 0)

