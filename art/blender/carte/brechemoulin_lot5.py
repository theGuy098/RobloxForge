"""Lot 5, les services du bourg : auberge de la Meule, forge du rhabilleur, écurie de Nell, poste de garde d'Ulric."""
import math

import brechemoulin_outils as B
from brechemoulin_commun import (P, atre, balcon, cheminee, lerp, lierre, linge, lit, pignons, plafonnier, pot, registre)
from mathutils import Matrix

MODELES, modele = registre()
RX = Matrix.Rotation(math.pi / 2, 4, "X")
TAU = math.tau
NOMS = ("auberge_de_la_meule", "forge_du_rhabilleur", "ecurie_de_nell", "poste_d_ulric")
B.FERMES.update(NOMS)
B.FERMES.update(n + "_interieur" for n in NOMS)
B.Modele.MOTIFS["mule"] = [(-1.6, 0), (-1.5, .9), (-2.1, .5), (-1.6, 1.5), (-.9, 1.7), (.3, 1.6), (.8, 2.3), (.75, 3.1), (1.05, 2.55), (1.25, 3.1), (1.3, 2.35), (2.2, 1.7), (1.9, 1.35), (1.2, 1.7),
                           (.9, 1.0), (1.0, 0), (.7, 0), (.5, .8), (-.7, .8), (-1.2, 0)]

EXT = B.teintes(pieces=dict(StoneB="StoneB", Trim="Trim", Or="Trim", Etain="Trim"), _matieres=dict(B.TEINTES["_matieres"], StoneB=("Limestone", "pierre_lisse")))


def batiment(nom, notes, dedans):
    """Déclare un bâtiment de service (extérieur et intérieur, même origine)."""
    def deco(fn):
        modele(nom, "batiment_unique", notes, EXT, visitable=True, maxi=30000, pieces=8, lod=True, plus=dict(interieur=nom + "_interieur.glb"))(fn)
        modele(nom + "_interieur", "interieur", "Intérieur, même origine que " + nom + ".", B.teintes(pieces=B.INTERIEUR), groupe=nom, maxi=15000, pieces=8, visitable=True, prof=0.0)(dedans)
        return fn
    return deco


def dalle(m, x0, x1, y0, y1, z=.3):
    """Sol plein de pierre, qui s'enfonce de 3 studs."""
    m.bx("Stone", x0, y0, -3, x1 - x0, y1 - y0, 3 + z), m.col(((x0 + x1) / 2, (y0 + y1) / 2, (z - 3) / 2), (x1 - x0, y1 - y0, z + 3))


def meule_debout(m, x, y, r=2.2, rz=0.0):
    """Meule posée sur chant contre un mur."""
    with m.a(x, y, r * .97, rz):
        m.meule(0, 0, 0, r, .8, RX @ Matrix.Translation((0, 0, -.4)))
        m.col((0, 0, 0), (r * 1.8, 1.0, r * 1.9))


def fanion(m, x, y, z, cle="Rouge", lg=3.4, h=2.2):
    m.poutre("Wood", (x, y, z - 1), (x, y, z + h + 1.2), .3)
    pts = [(x + .1 + lg * i / 4, y + .35 * math.sin(i * 1.7), z + q * h + (.5 - q) * h * .35 * i / 4) for q in (0, 1) for i in range(5)]
    m.toile(cle, pts, [(i, i + 1, i + 6, i + 5) for i in range(4)], .12)


# ================================================================================================ auberge
AB, AH = (-19, 12, -9, 11), 25.0


def auberge_dedans(m):
    x0, x1, y0, y1 = -17.8, 10.8, -7.8, 9.8
    trou = (-17.8, -6.0, 5.6, 9.8)
    m.plafond(x0, x1, y0, y1, 13.6, 4.0, .8, "Y", trou=trou), m.plafond(x0, x1, y0, y1, 24.8, 5.0, .8, "Y")
    m.escalier((-5.4, 7.7, .3), (-16.8, 7.7, 13.6), 3.8, rampe=(1,))
    m.garde_corps((-5.9, 5.5), (-5.9, 9.6), 3.6, 13.6), m.garde_corps((-14.6, 5.5), (-5.9, 5.5), 3.6, 13.6)
    with m.a(x0, -1.4, .3, 90):
        atre(m, 6.4, 5.2, 12.6)
    # comptoir et mur des tonneaux
    for y in (-4.6, -1.8, 1.0, 3.8):
        m.bx("WoodB", 6.0, y, .3, .5, 2.7, 3.3, .03), m.bx("Wood", 5.85, y + .2, .7, .2, 2.3, 2.4, .02)
    m.bx("Wood", 5.5, -5.0, 3.6, 1.6, 11.8, .35), m.col((6.3, .9, 2.1), (1.6, 11.8, 3.7))
    for y in (-4.6, -.4, 3.8):
        m.tonneau(9.5, y, .3, 1.15, 2.7)
    for y in (-2.5,):
        m.tonneau(9.6, y, 3.05, .9, 2.0)
    with m.a(x1, .2, .3, -90):
        m.etagere(0, 0, 6.6, 10.0, 1)
    for y in (-3.4, -.4, 2.6):
        m.chope(6.1, y, 3.95)
    m.miche(6.3, 4.8, 3.95, .55), m.cruche(6.2, -4.6, 3.95, .8), m.bougie(6.3, 1.0, 3.95)
    # salle : trois tablées
    for x, y, a in ((-10.4, -3.6, 0), (1.0, -3.4, 0), (-.8, 3.8, 90)):
        m.table(x, y, 6.2, 2.8, a, 3.2, .3)
        for s in (-2.4, 2.4):
            m.banc(x + (s if a else 0), y + (0 if a else s), 5.6, a, z=.3)
        m.bougie(x, y, 3.5), m.chope(x + .7, y + .5, 3.5), m.bol(x - .2, y + .9, 3.5)
    m.biseau("AccentB", (-12.4, -1.4, .36), (6.0, 7.6, .1), .04)
    m.pendus(-2, 1.0, 12.4, 8, "oignons"), m.pendus(7.6, -2.4, 12.4, 5, "jambon")
    plafonnier(m, -9.6, -1.0, 12.4), plafonnier(m, 1.6, .6, 12.4)
    # étage : trois chambres séparées par des cloisons de planches
    for x in (-5.4, 3.0):
        for i in range(8):
            m.bx("WoodB", x, -7.8 + i * 1.3, 13.6, .35, 1.24, 8.0 + .2 * (i % 2), .02)
        m.poutre("Wood", (x + .17, -7.8, 22.0), (x + .17, 2.6, 22.0), .5, .5), m.col((x + .17, -2.6, 17.8), (.5, 10.4, 8.4))
    for x, c in ((-13.6, "AccentB"), (-1.0, "Rouge"), (7.4, "AccentB")):
        lit(m, x, -3.6, 13.6, 180, c), m.coffre(x, 1.4, 13.6, 0, (3.0, 1.6, 1.7))
        m.tabouret(x + 3.0, -6.6, 13.6, 2.0), m.bougie(x + 3.0, -6.6, 15.6), m.biseau("AccentB" if c == "Rouge" else "Rouge", (x, -2.0, 13.68), (5.6, 4.0, .1), .04)
    m.armoire(8.6, 8.8, 13.6, 0, 4.2, 7.4), m.table(1.0, 8.2, 4.6, 2.2, 0, 3.1, 13.6), m.chaise(1.0, 6.0, 0, 13.6), m.cruche(1.0, 8.2, 16.7, .8)
    plafonnier(m, -2.2, 6.0, 23.4, 1.2)
    m.point("aubergiste", 8.0, .6, .3), m.point("client", -10.4, -6.6, .3), m.point("lit", -13.6, -3.6, 13.6)


@batiment("auberge_de_la_meule", "Auberge de la Meule : grand logis de pierre blonde à pignons à redents, tour ronde à toit pointu et girouette, galerie de bois bleu, meule en enseigne, terrasse. Visitable : salle et comptoir, trois chambres à l'étage.", auberge_dedans)
def auberge(m):
    m.corps(AB, AH, dict(S=[("p", -1.0, .35, *P, dict(cle="Accent", style="croix")), ("f", -13.0, 3.6, 4.6, 5.0, dict(carreaux=(3, 3), fleurs=True)), ("f", 6.6, 3.6, 4.6, 5.0, dict(carreaux=(3, 3), fleurs=True)),
                                     ("f", -13.0, 16.6, 3.2, 5.0), ("f", -5.0, 16.6, 3.2, 5.0), ("f", 3.0, 16.6, 3.2, 5.0)],
                           N=[("f", -9, 5, 3, 4.4), ("f", 7, 5, 3, 4.4), ("f", -9, 17, 3, 4.4), ("f", 0, 17, 3, 4.4), ("f", 9, 17, 3, 4.4)], O=[("f", 6.0, 4.6, 2.8, 4.2), ("f", -5, 17, 2.8, 4.6), ("f", 4.6, 17, 2.8, 4.6)], E=[("f", 4.0, 17, 2.8, 4.6)]), creux=True, dens=.26)
    dalle(m, -18, 11, -8, 10)
    pignons(m, AB, AH, 36.0, 5)
    m.toit2(*AB, AH, 35.0, 1.2, -1.0, larg=2.2, rang=2.7)
    for z in (13.0,):
        for c in "SNO":
            with m.cote(AB, c) as d:
                m.bx("StoneB", -d - .3, -.45, z, 2 * d + .6, .65, .6)
    # tour ronde au bout est
    cx, cy, n = 17.0, -5.0, 22 if not m.lod else 10
    m.tour("Stone", [(5.6, -3), (5.6, .8), (5.2, 1.2), (4.9, 29.0)], n, cx, cy), m.col_disque(5.2, -3, 29, cx, cy)
    for z in (13.0, 27.6):
        m.tour("StoneB", [(5.05, z), (5.6, z + .2), (5.6, z + .7), (5.0, z + .9)], n, cx, cy)
    for k in range(0 if m.lod else 70):
        a, z = m.u(-150, 110), m.u(2, 26)
        with m.a(cx, cy, 0, a):
            m.pierre(m.rng.choice(("Stone", "StoneB", "StoneC")), (0, -(5.2 - z * .011) + .08, z), (m.u(1.3, 2.3), .5, m.u(.8, 1.2)), 0, .06)
    for a, z in ((-10, 5.0), (25, 17.0), (-40, 20.0), (80, 9.0)):
        with m.a(cx, cy, 0, a), m.a(0, -(5.25 - z * .011)):
            m.fenetre(-1.1, 1.1, z, z + 3.8, applique=True, volets=None), m.encadrement(-1.1, 1.1, z, z + 3.8, appui=False)
    m.cone_tuiles(6.4, 29.0, 38.0, cx, cy, bombe=-.06, rang=1.9, larg=1.8)
    m.girouette(cx, cy, 38.3, 1.0, "coq", 24, "Or")
    # galerie couverte de l'étage
    with m.cote(AB, "S") as d:
        balcon(m, -15.0, 13.0, 13.4, 3.6, toit=8.4)
        for i in range(10 if not m.lod else 1):
            k = 10 if not m.lod else 1
            a, b = lerp(-15.6, 13.6, i / k), lerp(-15.6, 13.6, (i + 1) / k)
            m.bx("Accent", a + .03, -4.4, 21.7, b - a - .06, .3, .7)
        m.versant((-15.9, -4.6, 21.7), (13.9, -4.6, 21.7), (13.9, .1, 24.2), (-15.9, .1, 24.2), 2.3, 1.8, ep=.28, sous="Wood", epais=.25, forme="tuile"), m.col_rampe((-1.0, -4.6, 22.4), (-1.0, .1, 24.9), 29.8, .8)
        # enseigne : une petite meule dorée pendue à sa potence
        X = 3.6
        m.poutre("Trim", (X, .2, 12.4), (X, -3.2, 12.4), .3), m.poutre("Trim", (X, .1, 10.4), (X, -2.4, 12.2), .2)
        for s in (-1, 1):
            m.poutre("Trim", (X, -1.9 + s * .9, 12.4), (X, -1.9 + s * .9, 11.4), .09)
        m.meule(X, -1.9, 10.2, 1.4, .55, Matrix.Rotation(math.pi / 2, 4, "Y") @ Matrix.Translation((0, 0, -.27)), cle="StoneD")
    with m.a(-19.0, 1.0, 0, -90):
        m.meule(0, -.15, 30.4, 1.9, .6, RX @ Matrix.Translation((0, 0, -.3)))
    cheminee(m, -15.6, 3.4, 27, 40.0, 3.4, 3.0, 2), cheminee(m, 6.4, 5.4, 29, 38.6, 2.6, 2.4, 1)
    # terrasse : tables, tonneaux, parvis
    for x, y, r, h in ((-14, -16.4, 3.0, .14), (9, -15.5, 2.0, .12)):
        m.tas_farine(x, y, .02, r, h)
    for x in (-12.6, 8.4):
        m.table(x, -13.6, 6.0, 2.6, 0, 3.1), m.banc(x, -15.8, 5.4), m.banc(x, -11.6, 5.4), m.chope(x - 1, -13.6, 3.1), m.chope(x + 1.2, -13.2, 3.1), m.cruche(x, -14.0, 3.1, .8)
    m.tonneau(-20.4, -10.4), m.tonneau(-22.4, -9.0), m.tonneau(-21.2, -9.6, 2.7, .85, 2.0), m.pile_sacs(16.0, -12.6, 0, 2, 2, 8)
    pot(m, -8.6, -10.8, 0, 1.0), pot(m, -.6, -10.8, 0, 1.0)
    with m.cote(AB, "O"):
        lierre(m, -8.6, -5.6, .6, 22, 60)
    m.point("enseigne", .1, -10.9, 10.2), m.point("terrasse", -12.6, -18, 0), m.point("fumee", -15.6, 3.4, 41)


# ================================================================================================ forge
FB, FH = (-14, 10, -3, 13), 18.0


def enclume(m, x, y, z=0.0):
    with m.a(x, y, z):
        m.tour("Wood", [(1.25, 0), (1.05, .4), (1.0, 1.7), (1.1, 1.9)], 10)
        m.hexa("Trim", [(-.9, -.55, 1.9), (.9, -.55, 1.9), (.9, .55, 1.9), (-.9, .55, 1.9)], [(-.45, -.35, 2.5), (.45, -.35, 2.5), (.45, .35, 2.5), (-.45, .35, 2.5)])
        m.bx("Trim", -1.1, -.55, 2.5, 2.4, 1.1, .7, .06)
        m.hexa("Trim", [(1.3, -.45, 2.75), (2.7, -.05, 3.0), (2.7, .05, 3.0), (1.3, .45, 2.75)], [(1.3, -.45, 3.18), (2.7, -.05, 3.12), (2.7, .05, 3.12), (1.3, .45, 3.18)])
        m.bc("Glow", -.3, 0, 3.28, 1.5, .28, .14, 14)
        m.col((0, 0, 1.6), (2.6, 2.0, 3.2))


def marteau(m, x, y, z, rz=0.0, L=2.2):
    """Marteau ou pince pendu à un râtelier (repère du mur)."""
    with m.a(x, y, z):
        m.poutre("WoodB", (0, 0, 0), (0, 0, -L), .2)
        m.bc("Trim", 0, 0, -L - .1, .9 if rz == 0 else .4, .4, .45 if rz == 0 else .9)


def foyer(m, x, y):
    """Foyer de forge surélevé, sous sa hotte."""
    with m.a(x, y):
        m.bx("Stone", -2.8, -2.2, -1, 5.6, 4.4, 3.9, .08), m.bx("StoneB", -3.1, -2.5, 2.9, 6.2, 5.0, .5, .06), m.col((0, 0, 1.2), (6.0, 4.8, 4.4))
        for i in range(14):
            m.pierre("Glow" if i % 2 else "Charbon", (m.u(-1.5, 1.5), m.u(-1.2, 1.2), 3.45), (.6, .55, .4), m.u(0, 90))
        for i in range(3):
            m.flamme(m.u(-.6, .6), m.u(-.4, .4), 3.5, m.u(.9, 1.5), .3)
        m.lumiere(0, 0, 5, 26, 2.2, (255, 140, 60))


def forge_dedans(m):
    x0, x1, y0, y1 = -12.8, 8.8, -1.8, 11.8
    m.plafond(x0, x1, y0, y1, 14.4, 3.6, .8, "Y")
    # établi et râtelier au mur du fond
    m.table(0.0, 10.4, 9.0, 2.4, 0, 3.4, .3, False)
    with m.a(0.0, y1 - .05, 0):
        m.bx("WoodB", -5.4, -.25, 5.4, 10.8, .25, 4.2, .02), m.col((0, -.2, 7.5), (10.8, .4, 4.2))
        for i in range(9):
            marteau(m, -4.6 + i * 1.15, -.5, 9.1 - .3 * (i % 3), i % 2, 1.5 + .3 * (i % 4))
        m.poutre("Trim", (-5.2, -.4, 9.2), (5.2, -.4, 9.2), .18)
    m.bol(-4.6, 10.2, 3.7, .5, "Trim"), m.bougie(2.6, 10.6, 3.7), m.bc("Trim", -1.0, 10.3, 3.9, 2.2, .3, .25, 12), m.bc("Cuir", .6, 10.0, 3.8, 1.4, 1.0, .2, -10)
    # meule à aiguiser
    with m.a(5.4, 8.6, .3):
        m.roue(0, 0, 2.4, 1.5, 6, "X")
        m.cyl("StoneB", (-.45, 0, 2.4), (.45, 0, 2.4), 1.35, n=18), m.cyl("Trim", (-1.1, 0, 2.4), (1.1, 0, 2.4), .16, n=8)
        for s in (-1, 1):
            m.poutre("Wood", (s * .9, -1.2, 0), (s * .9, 0, 2.5), .35), m.poutre("Wood", (s * .9, 1.2, 0), (s * .9, 0, 2.5), .35)
        m.bx("WoodB", -1.2, -1.4, 0, 2.4, 2.8, .7, .05), m.col((0, 0, 1.9), (2.4, 3.0, 3.8))
    # arbre du soufflet à vent et grand soufflet
    with m.a(-9.6, 10.0, .3):
        m.cyl("Wood", (0, 0, 0), (0, 0, 14.0), .5, n=10), m.col((0, 0, 7), (1.0, 1.0, 14))
        m.tour("WoodB", [(1.6, 8.0), (1.9, 8.2), (1.9, 8.7), (1.6, 8.9)], 12)
        for i in range(12):
            a = TAU * i / 12
            m.bc("Wood", 2.0 * math.cos(a), 2.0 * math.sin(a), 8.45, .4, .35, .35, math.degrees(a))
        for z, c in ((1.6, "Wood"), (2.0, "Cuir"), (2.4, "Cuir"), (2.8, "Cuir"), (3.2, "Wood")):
            k = 1 - (z - 1.6) * .06
            m.hexa(c, [(.4, -1.7 * k, z), (4.4 * k, -.4, z), (4.4 * k, .4, z), (.4, 1.7 * k, z)], [(.4, -1.7 * k, z + .4), (4.4 * k, -.4, z + .4), (4.4 * k, .4, z + .4), (.4, 1.7 * k, z + .4)])
        m.poutre("Wood", (2.4, 0, 0), (2.4, 0, 1.6), .5), m.poutre("Trim", (0, 0, 8.0), (3.2, 0, 3.6), .18), m.col((2.4, 0, 1.8), (4.2, 3.2, 3.6))
    # fers en barres, charbon, cercles de meules
    for i in range(9):
        m.poutre("Trim", (7.4 + .28 * (i % 3), 2.6 + i * .42, .3), (8.5, 2.6 + i * .42, 6.6 + .3 * (i % 2)), .22)
    m.col((8.0, 4.5, 3.4), (1.6, 4.2, 6.2))
    for i, p in enumerate(((7.4, -.4), (7.6, 1.2), (6.0, -.6))):
        m.sac(*p, .3, 1.0, "Charbon", cle="ClothB")
    for i in range(3):
        m.tour("Trim", [(2.0, 0), (2.3, 0), (2.3, .25), (2.0, .25), (2.0, 0)], 20, x1 - .5 - i * .28, -.2, 9.2 - i * .1, m=Matrix.Rotation(math.pi / 2, 4, "Y"), bouchons=False)
    # coin de vie
    m.lit(-10.6, 4.3, .3, 0, lg=6.6, la=3.8, couleur="Rouge"), m.coffre(-4.2, -.8, .3, 0, (2.8, 1.6, 1.7))
    m.table(2.2, .8, 4.2, 2.6, 0, 3.0, .3), m.tabouret(2.2, 3.2, .3), m.tabouret(5.0, .8, .3), m.miche(1.6, .8, 3.3, .55), m.cruche(3.0, .9, 3.3, .8), m.bougie(2.2, 1.6, 3.3)
    plafonnier(m, -1.2, 5.0, 13.2, 1.6)
    m.point("forgeron_dedans", -1.6, 7.6, .3), m.point("lit", -10.6, 4.3, .3)


@batiment("forge_du_rhabilleur", "Forge du rhabilleur de meules : haut toit dissymétrique qui descend en auvent sur l'enclume et le foyer, grosse cheminée ronde, roue à vent qui anime le soufflet, meules cerclées. Visitable : atelier et lit.", forge_dedans)
def forge(m):
    m.corps(FB, FH, dict(S=[("p", -6.6, .35, *P, dict(cle="AccentC")), ("f", 2.0, 4.2, 4.2, 4.4, dict(volets=None, carreaux=(3, 2)))], N=[("f", -6, 5, 3, 4.2), ("f", 5, 5, 3, 4.2)], O=[("f", -1.0, 5.0, 3.0, 4.4), ("f", 0, 14.6, 2.4, 3.4)], E=[("f", -4.0, 5.0, 2.6, 4.0)]), creux=True, dens=.34)
    dalle(m, -13, 9, -2, 12)
    pignons(m, FB, FH, 26.4, 0, plus=1.1)
    m.pan((-14.6, -12.4, 10.6), (10.6, -12.4, 10.6), (10.6, 5.0, 26.0), (-14.6, 5.0, 26.0), 2.2, 2.7)
    m.pan((10.6, 14.2, 17.4), (-14.6, 14.2, 17.4), (-14.6, 5.0, 26.0), (10.6, 5.0, 26.0), 2.2, 2.7)
    m.faite((-14.7, 5.0, 26.6), (10.7, 5.0, 26.6))
    m.cales((-13, -10.8, 12.9), (9, -10.8, 12.9), 5)
    # auvent : poteaux, sablière, pavé
    m.poutre("Wood", (-14.2, -11.2, 10.5), (10.2, -11.2, 10.5), .7, .8)
    for x in (-13.8, -2.6, 9.8):
        m.poutre("Wood", (x, -11.2, -1), (x, -11.2, 10.4), .8, g=.05), m.col((x, -11.2, 5.0), (.85, .85, 10.8)), m.biseau("Stone", (x, -11.2, .3), (1.5, 1.5, .7), .12)
        m.poutre("Wood", (x, -11.2, 8.0), (x, -9.0, 11.6), .45)
        for s in (-1, 1):
            if -14 < x + s * 2.2 < 10:
                m.poutre("Wood", (x, -11.2, 8.0), (x + s * 2.2, -11.2, 10.4), .4)
        m.poutre("Wood", (x, -11.3, 10.9), (x, -2.9, 18.0), .45, .5)
    for i in range(34 if not m.lod else 0):
        m.pierre(m.rng.choice(("Stone", "StoneC", "StoneD")), (m.u(-13, 9), m.u(-11, -4), .02), (m.u(2, 3), m.u(1.8, 2.6), .2), m.u(0, 90), .06)
    # foyer, hotte et conduit jusqu'à la grosse cheminée
    foyer(m, 5.6, -6.0)
    m.hexa("Stone", [(2.6, -8.4, 8.0), (8.6, -8.4, 8.0), (8.6, -3.0, 8.0), (2.6, -3.0, 8.0)], [(4.4, -6.4, 12.0), (6.8, -6.4, 12.0), (6.8, -3.0, 13.2), (4.4, -3.0, 13.2)])
    m.col((5.6, -5.6, 10.2), (5.6, 5.2, 4.2))
    cx, cy = 14.0, 1.0
    n = 18 if not m.lod else 9
    m.tour("Stone", [(4.2, -3), (4.2, 1.4), (3.7, 2.0), (2.5, 30.0), (2.3, 36.5)], n, cx, cy), m.tour("StoneB", [(2.3, 36.3), (3.1, 36.7), (3.1, 38.0), (2.5, 38.4)], n, cx, cy)
    m.tour("Charbon", [(1.9, 38.3), (1.7, 39.0), (.05, 39.0)], 12, cx, cy)
    for z, r in ((10.0, 3.4), (20.0, 2.95), (30.0, 2.5)):
        m.tour("Trim", [(r, z), (r + .18, z + .1), (r + .18, z + .7), (r, z + .8)], n, cx, cy)
    for k in range(0 if m.lod else 60):
        a, z = m.u(-100, 120), m.u(2, 34)
        with m.a(cx, cy, 0, a):
            m.pierre(m.rng.choice(("StoneB", "StoneC", "StoneD")), (0, -(3.7 - (z - 2) * .043) + .08, z), (m.u(1.1, 1.8), .5, m.u(.7, 1.1)), 0, .06)
    m.col_disque(3.9, -3, 10, cx, cy), m.col_disque(3.2, 10, 24, cx, cy), m.col_disque(2.8, 24, 39, cx, cy)
    m.bx("Stone", 8.0, -4.4, 11.0, 5.0, 4.6, 2.2, .1), m.col((10.5, -2.1, 12.1), (5.0, 4.6, 2.2))
    with m.a(cx, cy - 4.1):
        m.arc(-1.2, 1.2, 3.4, .5, n=7, ep=.55), m.bx("Charbon", -1.2, .2, 1.0, 2.4, .5, 3.4), m.bx("Glow", -.9, .12, 1.3, 1.8, .2, .8)
    # roue à vent du soufflet, sur son chevalet
    X, Y = -9.4, 9.8
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.poutre("Wood", (X + sx * 2.2, Y + sy * 1.6, 20), (X + sx * .7, Y + sy * .5, 33.4), .55)
    for z, w in ((26.0, 1.6), (30.0, 1.1)):
        for sy in (-1, 1):
            m.poutre("Wood", (X - w, Y + sy * w * .7, z), (X + w, Y + sy * w * .7, z), .35)
    m.bx("WoodB", X - 1.2, Y - 1.0, 33.2, 2.4, 2.0, .5), m.col((X, Y, 28), (3.4, 2.8, 12))
    m.moulinet(X, Y, 33.6, 5.0, 10, -14, "Accent", 4.4)
    # devant : enclume, bac de trempe, outils, meules
    enclume(m, .8, -7.6)
    with m.a(-1.6, -4.6):
        m.caisse(0, 0, 0, (3.0, 1.8, 1.8)), m.bx("Glass", -1.35, -.75, 1.45, 2.7, 1.5, .12)
    with m.a(3.4, -3.15):
        m.poutre("Trim", (-2.2, -.15, 7.4), (1.0, -.15, 7.4), .16)
        for i in range(5):
            marteau(m, -1.8 + i * .65, -.35, 7.2, i % 2, 1.4 + .25 * (i % 3))
    for x, z in ((-11.4, 9.0), (-10.0, 9.6)):
        with m.a(x, -3.3, z):
            m.anneau("Trim", (0, 0, 0), .55, .13, 10, 5, "Y", .5, TAU - .9)
    meule_debout(m, -16.2, -6.0, 2.4, 72), meule_debout(m, -16.0, -1.0, 1.9, 96), meule_debout(m, -13.0, -3.9, 1.4, 4)
    m.meule(-17.4, -12.0, 0, 2.2, .9), m.meule(-17.0, -11.8, .92, 1.9, .8), m.col((-17.3, -11.9, .85), (4.2, 4.2, 1.7))
    m.tonneau(12.8, -8.6), m.buches(9.4, 8.2, 4.4, 3.4, 2.0, 90), m.col((8.4 + 3.0, 10.4, 1.7), (2.2, 4.6, 3.4))
    m.girouette(4.0, 5.0, 26.6, 1.0, "fleche", 24)
    m.point("forgeron", .8, -10.0, 0), m.point("enclume", .8, -7.6, 3.2), m.point("feu", 5.6, -6.0, 4), m.point("fumee", cx, cy, 40)


# ================================================================================================ écurie de Nell
EB, EH = (-12, 12, -12, 14), 17.0


def selle(m, x, y, z, rz=0.0):
    with m.a(x, y, z, rz):
        m.poutre("Wood", (-.8, 0, 0), (-.8, 0, 2.4), .3), m.poutre("Wood", (.8, 0, 0), (.8, 0, 2.4), .3), m.poutre("Wood", (-1.3, 0, 2.4), (1.3, 0, 2.4), .7, .7)
        m.biseau("Rouge", (0, 0, 2.8), (2.0, 1.9, .2), .08), m.biseau("Cuir", (0, 0, 3.1), (1.7, 1.2, .45), .18), m.biseau("Cuir", (-.8, 0, 3.45), (.35, 1.0, .5), .12), m.biseau("Cuir", (.8, 0, 3.55), (.35, .9, .7), .12)
        for s in (-1, 1):
            m.poutre("Cuir", (0, s * .95, 2.9), (0, s * 1.15, 1.3), .09, .5), m.anneau("Trim", (0, s * 1.15, 1.05), .28, .06, 8, 4, "Y")
        m.col((0, 0, 1.8), (2.6, 1.9, 3.6))


def botte(m, x, y, z, rz=0.0):
    with m.a(x, y, z, rz):
        m.biseau("Paille", (0, 0, .85), (2.8, 1.7, 1.7), .25)
        for s in (-.7, .7):
            m.bc("Cuir", s, 0, .85, .16, 1.76, 1.76)
        m.col((0, 0, .85), (2.8, 1.7, 1.7))


def ecurie_dedans(m):
    x0, x1, y0, y1 = -10.8, 10.8, -10.8, 12.8
    trou = (7.0, 10.8, -8.0, 4.4)
    m.plafond(x0, x1, y0, y1, 15.6, 4.0, .8, "Y", trou=trou)
    m.escalier((8.8, -10.0, .3), (8.8, 3.8, 15.6), 3.4, rampe=(1,))
    m.garde_corps((6.8, -8.0), (6.8, 2.0), 3.6, 15.6)
    for y in (-9.6, -2.0, 5.6):                                                                 # trois stalles à l'ouest
        for z in (1.2, 2.3, 3.4):
            m.bx("WoodB", -10.8, y - .15, z, 6.4, .3, .9, .02)
        m.poutre("Wood", (-4.3, y, .3), (-4.3, y, 6.2), .55), m.tour("WoodB", [(.3, 6.2), (.45, 6.5), (.05, 6.9)], 8, -4.3, y)
        m.col((-7.6, y, 2.4), (6.9, .5, 4.3))
    for y in (-5.8, 1.8):
        m.bx("WoodB", -10.7, y - 2.2, 2.2, 1.6, 4.4, .25), m.bx("WoodB", -9.3, y - 2.2, 2.2, .2, 4.4, 1.2), m.col((-9.9, y, 1.9), (1.8, 4.4, 3.2))
        m.bx("Ble", -10.6, y - 2.0, 2.45, 1.3, 4.0, .5)
        for i in range(7):                                                                       # râtelier à foin
            m.poutre("Wood", (-10.7, y - 1.8 + i * .6, 5.0), (-9.6, y - 1.8 + i * .6, 7.2), .16)
        m.poutre("Wood", (-9.6, y - 2.2, 7.2), (-9.6, y + 2.2, 7.2), .24), m.biseau("Paille", (-10.3, y, 6.4), (.9, 3.8, 1.5), .3)
        m.biseau("Paille", (-7.0, y, .38), (4.6, 5.8, .18), .08), m.seau(-5.2, y + 2.4, .3)
    # coin de Nell au fond à l'est
    lit(m, 8.4, 8.8, .3, 0, "Rouge"), m.coffre(4.2, 11.6, .3, 0, (2.8, 1.6, 1.7))
    m.table(0.6, 9.8, 4.4, 2.4, 0, 3.0, .3), m.tabouret(.6, 7.6, .3), m.bougie(-.6, 10.0, 3.3), m.livre_compte(1.2, 9.8, 3.3), m.cruche(2.0, 10.2, 3.3, .8), m.miche(-1.0, 9.2, 3.3, .45)
    m.biseau("AccentB", (5.4, 8.6, .36), (4.0, 6.0, .1), .04)
    with m.a(-7.4, 9.8, .3):
        m.coffre_grain(5.6, 4.0, 2.8)
    selle(m, 9.6, -1.0, .3, 90), selle(m, 9.6, 2.4, .3, 90)
    with m.a(x1, -5.4, 0, -90):                                                                   # harnais au mur
        m.poutre("Wood", (-2.6, -.3, 8.4), (2.6, -.3, 8.4), .35)
        for i in range(4):
            m.anneau("Cuir", (-1.8 + i * 1.2, -.45, 7.3), .75, .16, 10, 4, "Y"), m.anneau("Trim", (-1.8 + i * 1.2, -.45, 6.2), .3, .07, 8, 4, "Y")
    m.sac(5.0, -9.6, .3), m.sac(3.6, -10.0, .3, .95, "Farine")
    botte(m, -2.6, 12.0, .3), botte(m, -2.4, 12.0, 2.0, 6)
    for p, a in (((-7.6, -8.4), 0), ((-4.6, -8.2), 8), ((-7.4, -5.8), 90), ((-7.4, 8.0), 0), ((-6.0, 10.4), 90), ((-7.0, 8.4), 12), ((.0, 10.8), 0)):
        botte(m, *p, 15.6 if p != (-7.0, 8.4) else 17.3, a)
    m.biseau("Paille", (-3.0, 2.0, 15.75), (8.0, 10.0, .3), .12)
    plafonnier(m, 0, -3.0, 14.4), plafonnier(m, 2.4, 8.2, 14.4), plafonnier(m, 0, 2, 24.4, 3.0)
    m.point("nell_dedans", .6, 6.0, .3), m.point("mule", -7.0, -5.8, .3), m.point("mule2", -7.0, 1.8, .3), m.point("fenil", -2, 0, 15.6)


@batiment("ecurie_de_nell", "Écurie de Nell la charretière : grange à pignon à redents sur la route, grande porte charretière à deux vantaux sous un arc, fenil à poulie, remise à charrette sous son appentis, abreuvoir et enclos. Visitable : trois stalles, coin de Nell, fenil.", ecurie_dedans)
def ecurie(m):
    m.corps(EB, EH, dict(S=[("v", 0, .35, 9.6, 14.2), ("f", -8.4, 4.6, 2.6, 3.8), ("f", 8.4, 4.6, 2.6, 3.8, dict(fleurs=True))], N=[("f", -5, 6, 2.8, 4.0), ("f", 5, 6, 2.8, 4.0)],
                           E=[("f", -5, 5.4, 2.6, 3.6), ("f", 6, 5.4, 2.6, 3.6)], O=[("f", 8, 5.4, 2.6, 3.6)]), creux=True, dens=.26)
    dalle(m, -11, 11, -11, 13)
    with m.a(0, 1, 0, 90):
        bb = (-13, 13, -12, 12)
        pignons(m, bb, EH, 31.0, 6)
        m.toit2(*bb, EH, 30.0, 1.3, -1.0, larg=2.3, rang=2.8)
    with m.cote(EB, "S"):
        m.porte(-4.8, 4.8, .35, 11.24, 1.2, cle="Accent", double=True, lanterne=False)
        m.encadrement(-4.8, 4.8, .35, 11.2, appui=False, cintre=0)
        m.poutre("Wood", (-4.9, .55, 11.35), (4.9, .55, 11.35), .9, .55)
        m.arc(-4.8, 4.8, 11.4, 1.2, fleche=3.15, mur="WoodB", n=11, ep=1.0)
        for x in (-6.8, 6.8):
            with m.a(x, 0, 9.6):
                m.potence(1.3)
        # fenil : deux volets fermés et poulie
        m.encadrement(-2.4, 2.4, 17.6, 23.0, appui=True), m.bx("Charbon", -2.4, -.05, 17.6, 4.8, .1, 5.4)
        for s in (-1, 1):
            for i in range(3):
                m.bx("Accent", s * (.05 + i * .78) - (.74 if s < 0 else 0), -.3, 17.7, .74, .25, 5.2, .02)
            for z in (18.4, 21.8):
                m.bx("Trim", s * .1 - (2.1 if s < 0 else 0), -.42, z, 2.1, .14, .3)
        m.poulie(0, .2, 25.2, 9.0, 3.8, sac=False)
        botte(m, 0, -3.95, 14.6)
        m.meule(-8.6, -.1, 13.0, 1.5, .55, RX @ Matrix.Translation((0, 0, -.27)))
    with m.cote(EB, "N"):
        m.fenetre(-1.6, 1.6, 19.0, 23.0, applique=True), m.encadrement(-1.6, 1.6, 19.0, 23.0, appui=False)
    # lanterneau d'aération et girouette à la mule
    m.bc("Wood", 0, 3, 31.0, 4.0, 4.0, 3.4), m.col((0, 3, 31), (4, 4, 3.4))
    for k in range(3 if not m.lod else 1):
        for c in (0, 90):
            with m.a(0, 3, 0, c):
                for s in (-1, 1):
                    m.poutre("Accent", (-1.7, s * 2.05, 30.6 + k * .8), (1.7, s * 2.05, 30.6 + k * .8), .45, .2)
    m.croupe_tuiles(-2.2, 2.2, .8, 5.2, 32.8, 36.0, .7, 2.9, col=False), m.col((0, 3, 34), (4.8, 4.8, 2.8))
    m.girouette(0, 3, 36.2, 1.0, "mule", 18, "Or", 2.6)
    # remise à charrette (ouest)
    for y in (-10.0, -1.0, 8.0):
        m.poutre("Wood", (-23.6, y, -1), (-23.6, y, 9.2), .7, g=.04), m.col((-23.6, y, 4.2), (.75, .75, 10)), m.biseau("Stone", (-23.6, y, .3), (1.3, 1.3, .6), .1)
        m.poutre("Wood", (-23.6, y, 9.0), (-11.9, y, 13.6), .5, .6), m.poutre("Wood", (-23.6, y, 7.0), (-21.6, y, 9.6), .4)
    m.poutre("Wood", (-23.6, -10.6, 9.2), (-23.6, 8.6, 9.2), .6, .7)
    m.pan((-24.6, 9.2, 8.9), (-24.6, -11.2, 8.9), (-11.8, -11.2, 14.0), (-11.8, 9.2, 14.0), 2.2, 2.7)
    m.charrette(-17.8, 1.0, 0, 0, "sacs")
    m.roue(-12.9, 7.6, 2.0, 1.9, 8), m.col((-12.7, 7.6, 2), (.7, 3.9, 4.0))
    # enclos à l'est, abreuvoir, fourrage
    m.palissade([(13.0, -10.6), (23.0, -10.6), (23.0, 11.0), (13.0, 11.0)], 3.4)
    for a, b in (((13.0, -10.6), (23.0, -10.6)), ((23.0, -10.6), (23.0, 11.0)), ((23.0, 11.0), (13.0, 11.0))):
        m.col(((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 1.7), (max(.5, abs(b[0] - a[0])), max(.5, abs(b[1] - a[1])), 3.4))
    with m.a(15.0, 0):
        m.bx("StoneB", -1.4, -3.4, -1, 2.8, 6.8, 2.2, .1), m.col((0, 0, .9), (3.0, 7.2, 1.9))
        for s in (-1, 1):
            m.bx("StoneB", -1.5 + (s + 1) * 1.25, -3.5, 1.1, .5, 7.0, .7, .08), m.bx("StoneB", -1.0, s * 3.25 - .25, 1.1, 2.0, .5, .7, .08)
        m.bx("Glass", -1.0, -3.0, 1.2, 2.0, 6.0, .35)
    botte(m, 20.6, 8.6, 0), botte(m, 17.6, 8.8, 0, 6), botte(m, 19.2, 8.7, 1.7, -4), m.biseau("Paille", (19.0, -5.0, .25), (4.5, 4.0, .5), .2)
    m.pile_sacs(8.8, -14.4, 0, 2, 2, -6), m.tonneau(12.6, -12.4), m.tas_farine(-6, -17, .02, 2.4, .14), m.tas_farine(4, -15.6, .02, 1.4, .1)
    m.biseau("StoneD", (-8.0, -13.6, .6), (3.2, 1.8, 1.2), .14), m.col((-8, -13.6, .6), (3.2, 1.8, 1.2))
    m.point("nell", 0, -22, 0), m.point("charrette", -17.8, -12, 0), m.point("enclos", 19, 0, 0)


# ================================================================================================ poste de garde
KB, KH = (-13, 5, -7, 9), 27.0


def herse_cachot(m, x0, x1, y, z, h):
    n = round((x1 - x0) / .8)
    for i in range(n + 1):
        x = lerp(x0, x1, i / n)
        m.cyl("Trim", (x, y, z), (x, y, z + h), .13, n=6)
    for q in (.08, .55, 1.0):
        m.poutre("Trim", (x0, y, z + h * q), (x1, y, z + h * q), .3, .22)
    m.col(((x0 + x1) / 2, y, z + h / 2), (x1 - x0 + .3, .4, h))


def ratelier(m, lg=6.0):
    """Râtelier de hallebardes (repère du mur : mur en +Y)."""
    for z in (2.2, 5.4):
        m.poutre("Wood", (-lg / 2, -.4, z), (lg / 2, -.4, z), .35, .6)
    for i in range(5):
        x = -lg / 2 + .6 + i * (lg - 1.2) / 4
        m.poutre("WoodB", (x, -.85, 0), (x, -.75, 7.8), .2)
        if i % 2:
            m.plaque("Etain", [(x - .15, 7.8), (x - .7, 8.5), (x - .15, 8.9), (x, 9.9), (x + .15, 8.9), (x + .55, 8.3), (x + .15, 7.8)], .12, Matrix.Translation((0, -.75, 0)))
        else:
            m.tour("Etain", [(.22, 7.8), (.3, 8.2), (.02, 9.4)], 6, x, -.75)
    m.col((0, -.6, 3.4), (lg, .9, 6.8))


def ecu(m, x, y, z, cle="AccentB", e=1.0):
    with m.a(x, y, z, e=e):
        m.plaque(cle, [(-1.0, 1.2), (1.0, 1.2), (1.0, 0), (.6, -.8), (0, -1.3), (-.6, -.8), (-1.0, 0)], .25)
        m.plaque("Or", [(-.55, .3), (0, .85), (.55, .3), (0, -.25)], .4, Matrix.Translation((0, -.05, 0)))


def poste_dedans(m):
    x0, x1, y0, y1 = -11.8, 3.8, -5.8, 7.8
    trou = (-11.8, -1.6, 4.0, 7.8)
    m.plafond(x0, x1, y0, y1, 13.6, 3.6, .8, "Y", trou=trou), m.plafond(x0, x1, y0, y1, 26.4, 4.0, .8, "Y")
    m.escalier((-.6, 5.9, .3), (-11.0, 5.9, 13.6), 3.4, rampe=(1,))
    m.garde_corps((-1.4, 3.9), (-1.4, 7.6), 3.6, 13.6), m.garde_corps((-9.4, 3.9), (-1.4, 3.9), 3.6, 13.6)
    # table de la carte
    m.table(-7.0, -1.4, 6.0, 3.0, 0, 3.2, .3), m.banc(-7.0, .9, 5.4, z=.3), m.tabouret(-10.6, -1.4, .3)
    m.bc("Cloth", -7.2, -1.4, 3.55, 3.4, 2.0, .06, 4), m.bougie(-5.0, -.8, 3.5), m.chope(-9.0, -2.0, 3.5), m.livre_compte(-5.6, -2.2, 3.5), m.cruche(-9.2, -.6, 3.5, .8)
    with m.a(-7.4, y0 + .02, .3, 180):
        ratelier(m, 4.8)
    # cachot à l'angle
    herse_cachot(m, .2, 3.8, -.6, .3, 9.0)
    for i in range(int(5.2 / .8) + 1):
        m.cyl("Trim", (.2, -.6 - i * .8, .3), (.2, -.6 - i * .8, 9.3), .13, n=6)
    for z in (1.0, 5.2, 9.3):
        m.poutre("Trim", (.2, -.6, z), (.2, -5.8, z), .3, .22)
    m.col((.2, -3.2, 4.8), (.4, 5.4, 9.0))
    m.bx("WoodB", 1.4, -5.6, 1.6, 2.2, 4.4, .35), m.bx("Paille", 1.5, -5.4, 1.95, 2.0, 4.0, .4), m.col((2.5, -3.4, 1.3), (2.2, 4.4, 2.0)), m.seau(1.0, -1.4, .3)
    m.coffre(2.4, 2.0, .3, -90, (3.2, 1.8, 1.8)), m.tonneau(2.6, 6.6, .3, .95, 2.5)
    plafonnier(m, -5.0, -.6, 12.4)
    # dortoir
    for x, c in ((-9.2, "AccentB"), (-3.6, "Rouge"), (2.0, "AccentB")):
        lit(m, x, -1.9, 13.6, 180, c)
        with m.a(x, -1.9, 13.6):
            for s in (-2.2, 2.2):
                for q in (-3.8, 3.8):
                    m.poutre("Wood", (s, q, 0), (s, q, 7.6), .35)
            m.bx("WoodB", -2.2, -3.8, 5.4, 4.4, 7.6, .3), m.biseau("Cloth", (0, 0, 5.95), (4.0, 7.2, .6), .2), m.biseau(c, (0, .9, 6.15), (4.2, 4.8, .5), .2)
            m.col((0, 0, 5.8), (4.4, 7.6, 1.2))
        m.coffre(x, 3.0, 13.6, 0, (2.6, 1.4, 1.5)) if x > -1.0 else None
    m.armoire(2.2, 6.8, 13.6, 0, 3.0, 7.4)
    with m.a(x0 + .02, -1.0, 13.6, 90):
        ratelier(m, 4.6)
    plafonnier(m, -3.6, 4.4, 24.8, 1.6)
    m.point("garde_dedans", -3.0, -1.4, .3), m.point("cachot", 2.0, -3.2, .3), m.point("lit", -9.2, -1.9, 13.6)


@batiment("poste_d_ulric", "Poste de garde du sergent Ulric : tour carrée de pierre à créneaux, échauguette à toit pointu, galerie à arcades pour la guérite, barrière, râtelier, cloche d'alarme. Visitable : salle de garde, cachot, dortoir à l'étage.", poste_dedans)
def poste(m):
    m.corps(KB, KH, dict(S=[("p", 1.0, .35, *P, dict(cle="Accent", nom="porte")), ("f", -7.0, 4.6, 3.0, 4.4), ("f", -4.0, 17.0, 2.6, 4.6), ("f", 1.6, 17.0, 2.6, 4.6)], N=[("f", -4, 17, 2.6, 4.4), ("f", 4, 17, 2.6, 4.4), ("f", -4, 4.6, 2.2, 3.4)],
                           O=[("f", 2.0, 17, 2.4, 4.4)], E=[("f", 3.0, 19, 2.4, 4.0)]), creux=True, dens=.34)
    dalle(m, -12, 4, -6, 8)
    for c in "SENO":                                                                              # couronnement : corbeaux, parapet, merlons
        with m.cote(KB, c) as d:
            e = .9 if c in "SN" else -.25
            for i in range(0 if m.lod else 7):
                x = lerp(-d + .6, d - .6, i / 6)
                m.hexa("StoneB", [(x - .35, -.3, 24.6), (x + .35, -.3, 24.6), (x + .35, .1, 24.6), (x - .35, .1, 24.6)], [(x - .35, -1.1, 26.2), (x + .35, -1.1, 26.2), (x + .35, .1, 26.2), (x - .35, .1, 26.2)])
            m.bx("StoneB", -d - e - .3, -1.25, 26.2, 2 * d + 2 * e + .6, 1.3, .8, .04)
            m.bx("Stone", -d - e, -.95, 27.0, 2 * d + 2 * e, .9, 2.4), m.col((0, -.5, 28.2), (2 * d + 2 * e, 1.0, 2.4))
            n = 4 if c in "SN" else 3
            w = (2 * d + 2 * e) / (2 * n - 1)
            for i in range(n):
                x = -d - e + 2 * i * w
                m.bx("Stone", x, -.95, 29.4, w, .9, 1.9, .05), m.bx("StoneB", x - .15, -1.1, 31.3, w + .3, 1.2, .4, .04), m.col((x + w / 2, -.5, 30.5), (w, 1.0, 2.2))
    m.bx("StoneB", -13.0, -7.0, 26.4, 18.0, 16.0, .7), m.col((-4, 1, 26.75), (18, 16, .7))
    for z in (13.0,):
        for c in "SEN":
            with m.cote(KB, c) as d:
                m.bx("StoneB", -d - .3, -.45, z, 2 * d + .6, .65, .6)
    # échauguette
    cx, cy, n = -13.0, -7.0, 18 if not m.lod else 9
    m.tour("StoneB", [(.4, 14.6), (1.4, 16.2), (1.7, 16.4), (2.7, 18.2), (3.1, 18.4), (3.8, 20.2), (3.8, 20.6)], n, cx, cy)
    m.tour("Stone", [(3.5, 20.4), (3.5, 32.6)], n, cx, cy), m.tour("StoneB", [(3.5, 31.8), (4.0, 32.2), (4.0, 33.0), (3.5, 33.2)], n, cx, cy)
    for a, z in ((0, 23.4), (-70, 26.0), (-135, 22.6)):
        with m.a(cx, cy, 0, a), m.a(0, -3.5):
            m.fenetre(-.8, .8, z, z + 3.0, applique=True, volets=None), m.encadrement(-.8, .8, z, z + 3.0, appui=False)
    m.col_disque(3.5, 18.0, 33.0, cx, cy), m.col_disque(2.0, 15.5, 18.0, cx, cy)
    m.cone_tuiles(4.6, 32.8, 40.4, cx, cy, bombe=-.05, rang=1.7, larg=1.6)
    m.girouette(cx, cy, 40.6, .7, "fleche", 24)
    fanion(m, 3.0, 6.0, 30.4, "Rouge", 4.6, 2.8)
    with m.a(-1.0, 3.0, 27.1):                                                                    # brasero d'alarme
        m.tour("Trim", [(.5, 0), (.4, 1.6), (1.4, 2.6), (1.2, 2.6), (.3, 2.0)], 10), m.col((0, 0, 1.3), (2.6, 2.6, 2.6))
        for i in range(4):
            m.flamme(m.u(-.4, .4), m.u(-.4, .4), 2.4, m.u(1.0, 1.8), .35)
        m.lumiere(0, 0, 4, 30, 1.8, (255, 140, 60))
    # écu et potences au-dessus de la porte
    with m.cote(KB, "S"):
        ecu(m, 1.0, -.3, 11.6, "AccentB", 1.15)
        for s in (-1, 1):
            m.poutre("Trim", (1.0 + s * 6.6, .1, 23.2), (1.0 + s * 6.6, -1.4, 23.2), .2)
            x = 1.0 + s * 6.6
            m.toile("Rouge", [(x + q * 1.1, -1.25 - .15 * math.sin(k * 2), 23.0 - k * 2.4 + (.9 if q == 0 and k == 3 else 0)) for k in range(4) for q in (-1, 0, 1)], [(3 * k + i, 3 * k + i + 1, 3 * k + i + 4, 3 * k + i + 3) for k in range(3) for i in range(2)], .1)
    # galerie à arcades (est) sous son toit de tuiles
    for x in (5.6, 11.6, 17.6):
        m.bc("StoneB", x, -6.4, .4, 1.9, 1.9, 1.0), m.tour("Stone", [(.75, .5), (.68, 7.2)], 10, x, -6.4), m.bc("StoneB", x, -6.4, 7.5, 1.7, 1.7, .6, 0, .08), m.col((x, -6.4, 3.9), (1.5, 1.5, 7.8))
    for a, b in ((5.6, 11.6), (11.6, 17.6)):
        with m.a(0, -7.0):
            m.arc(a + .65, b - .65, 7.8, 1.2, n=9, fleche=2.4, ep=.6)
    for x, w in ((5.6, 1.3), (11.6, 1.3), (17.6, 1.3)):
        m.bx("Stone", x - w / 2, -6.98, 7.8, w, 1.16, 2.4)
    m.bx("StoneB", 4.9, -7.25, 10.2, 13.6, 1.7, .6), m.col((11.6, -6.4, 9.4), (13.4, 1.3, 2.6))
    m.bx("Stone", 17.0, -6.4, -3, 1.2, 14.0, 13.2), m.col((17.6, .6, 3.6), (1.2, 14.0, 13.2))
    m.bx("Stone", 5.0, 7.0, -3, 12.2, 1.2, 13.8), m.col((11.1, 7.6, 3.9), (12.2, 1.2, 13.8))
    m.pan((4.9, -8.4, 10.4), (19.0, -8.4, 10.4), (19.0, 1.0, 17.0), (4.9, 1.0, 17.0), 2.2, 2.6)
    m.pan((19.0, 9.6, 10.4), (4.9, 9.6, 10.4), (4.9, 1.0, 17.0), (19.0, 1.0, 17.0), 2.2, 2.6)
    m.faite((4.9, 1.0, 17.6), (19.2, 1.0, 17.6))
    with m.a(17.0, 1.0, 0, 90):
        m.pignon_leve(-8.0, 8.0, 10.2, 17.0, 1.2, 4, "Stone", plus=1.0)
    for i in range(20 if not m.lod else 0):
        m.pierre(m.rng.choice(("Stone", "StoneC", "StoneD")), (m.u(5.5, 16.5), m.u(-5.6, 6.6), .02), (m.u(2, 3), m.u(1.8, 2.6), .2), m.u(0, 90), .06)
    with m.a(11.0, 7.0):
        ratelier(m, 7.0)
    m.table(13.0, .4, 4.6, 2.6, 90, 3.1), m.banc(15.6, .4, 4.2, 90), m.chope(13.0, -.6, 3.1), m.bougie(13.0, 1.4, 3.1), m.tonneau(7.0, 5.0)
    # cloche d'alarme sous la galerie
    m.tour("Or", [(.05, 9.6), (.45, 9.5), (.7, 8.9), (.85, 8.1), (1.15, 7.7), (1.0, 7.7), (.5, 8.8), (.05, 9.1)], 12, 7.8, -4.6), m.poutre("Trim", (7.8, -4.6, 9.5), (7.8, -4.6, 13.4), .14)
    m.col((7.8, -4.6, 8.7), (2.0, 2.0, 2.0))
    # barrière de péage, mannequin, caisses
    with m.a(10.0, -15.0):
        m.poutre("Wood", (0, 0, -1), (0, 0, 4.2), .9), m.col((0, 0, 1.6), (1.0, 1.0, 5.2))
        m.bc("StoneD", -1.6, 0, 3.6, 1.4, 1.2, 1.2, 0, .1)
        for i in range(8):
            m.bx("Rouge" if i % 2 else "Cloth", .4 + i * 1.3, -.25, 3.4, 1.3, .5, .55)
        m.poutre("Wood", (-1.2, 0, 3.65), (.4, 0, 3.65), .4), m.col((4.6, 0, 3.6), (12.0, .6, .8))
        m.poutre("Wood", (10.6, 0, -1), (10.6, 0, 3.4), .5), m.col((10.6, 0, 1.2), (.6, .6, 4.4))
    with m.a(-17.0, -10.0):
        m.poutre("Wood", (0, 0, -1), (0, 0, 5.4), .5), m.poutre("Wood", (-1.6, 0, 3.9), (1.6, 0, 3.9), .35), m.tour("Paille", [(.6, 2.2), (1.0, 3.0), (.8, 4.4), (.3, 4.7)], 9), m.tour("ClothB", [(.3, 4.6), (.65, 5.1), (.6, 5.7), (.05, 6.1)], 9)
        ecu(m, 0, -1.1, 3.4, "Rouge", .8), m.col((0, -.3, 2.8), (3.3, 1.8, 6.2))
    m.caisse(-9.4, -9.4, 0, (2.2, 1.9, 1.7), 8), m.tonneau(-6.6, -9.2), m.banc(-7.6, -11.4, 4.6, -6), m.pile_sacs(19.6, -10.0, 0, 1, 2, 90), m.tas_farine(-2, -15, .02, 2.0, .12)
    m.point("sergent_ulric", -3.0, -20.0, 0), m.point("garde_porte", .8, -10.0, 0), m.point("garde_barriere", 14.0, -18.0, 0), m.point("vigie", -4, 0, 27.1), m.point("avis", -7, -7.6, 3)
