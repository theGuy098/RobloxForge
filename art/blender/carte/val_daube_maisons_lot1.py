"""Lot 1 : la maison de la Doyenne Odile (la plus vieille du village, intérieur meublé) et la maison de l'apiculteur."""
import math

import val_daube_maisons_outils as O
from val_daube_maisons_outils import Matrix, cote, lerp, penche
from val_daube_village_maisons import atre, outils_jardin, ruche, tapis

MODELES, modele = O.catalogue()
TAU = math.tau

# ================================================================================================= 1. la Doyenne
VIEUX = dict(Wall=(226, 200, 160), Wood=(98, 82, 66), WoodB=(146, 118, 86), Accent=(74, 104, 96), AccentB=(150, 60, 56), Roof=(140, 134, 122), RoofB=(118, 116, 108),
             Fleur=(206, 84, 96), Violet=((140, 110, 170), "Divers"), Jaune=((232, 188, 84), "Divers"),
             _matieres=dict(Roof=("Slate", "ardoise")), _mousse=.52, _usure=1.25)
DX0, DX1, DY0, DY1, DH = -13, 13, -9, 9, 11.5
AVANT = [(-11.5, 9.5), (-9.6, 11.6), (-5, 18.6), (0, 26.5)]
ARRIERE = [(16.8, 5.0), (12.5, 9.2), (6.5, 16.4), (0, 26.5)]
DPORTE = (13.7, 18.5, .5, 9.3)


def ytoit(z):
    for (y0, z0), (y1, z1) in zip(AVANT, AVANT[1:]):
        if z <= z1:
            return lerp(y0, y1, (z - z0) / (z1 - z0))
    return 0


def _doyenne_def(m):
    m.deforme = penche(14, 1.5, 17, .34, 11, portes=[(3.1, -9)])


@modele("maison_doyenne", "Maison de la Doyenne Odile, la plus ancienne du village : toit de lauzes moussues qui creuse et descend presque au sol derrière, "
        "grosse cheminée de pignon à épaulements, porche à pignon et rosier. Intérieur dans maison_doyenne_interieur.",
        VIEUX, visitable=True, interieur="maison_doyenne_interieur", metier="doyenne du village", sol=(-13, 13, -9, 15.4))
def doyenne(m):
    _doyenne_def(m)
    A = (DX0, DX1, DY0, DY1)
    m.fondation(DX0, DX1, DY0, 15.2)
    f1, f2 = (4, 9.4, 4.2, 8.8), (21.4, 24.4, 4.6, 8.6)
    with cote(m, "S", *A) as L:
        m.mur("Wall", 0, L, .5, DH + 1.2, 1.2, [DPORTE, f1, f2], "WallB")
        m.pans(0, L, 3.4, DH, [(DPORTE[0], DPORTE[1], 0, DPORTE[3]), f1, f2], "courbe", w=.95, bas=False)
        m.soubassement(0, L, 3.4, .6, sauf=[(DPORTE[0] - 1, DPORTE[1] + 1)])
        m.porte(*DPORTE, 1.2, "Accent", style="losange")
        m.fenetre(*f1, 1.2, carreaux=(4, 3), fleurs=True, lumiere=True, dedans=True), m.fenetre(*f2, 1.2, fleurs=True, dedans=True)
    with cote(m, "N", *A) as L:
        m.mur("Wall", 0, L, .5, DH + 2.4, 1.2, [], "WallB")
    for c in "EO":
        f = [(6.8, 10.6, 4.6, 8.8)] if c == "E" else []
        with cote(m, c, *A) as L:
            m.mur("Stone", 0, L, .5, DH, 1.2, f, "WallB")
            m.pignon("Wall", 0, L, DH, 26.4, 1.2, dedans="WallB")
            m.soubassement(0, L, 2.2, .5)
            m.poutre("Wood", (.1, -.1, DH), (L - .1, -.1, DH), 1.1, 1.0, g=.05)
            for f_ in f:
                m.fenetre(*f_, 1.2, dedans=True)
            for s in (-1, 1):         # grands bois courbes du pignon : l'ossature la plus ancienne du val
                m.poutre("Wood", (L / 2 + s * 7.6, -.12, DH + .6), (L / 2 + s * .5, -.12, 24.6), .5, 1.1, haut=(s, 0, .4), arc=1.0)
            m.poutre("Wood", (L / 2 - 4.6, -.14, 17.2), (L / 2 + 4.6, -.14, 17.2), .55, .9, g=.04)
            if c == "E":
                m.fenetre(L / 2 - 1.5, L / 2 + 1.5, 12.7, 16.2, volets=None, applique=True, carreaux=(2, 3))
    m.chaine(DX1 - .5, DY0 + .4, .4, DH - .6), m.chaine(DX0 + .5, DY0 + .4, .4, DH - .6)
    # réserve basse sous la longue pente
    B = (DX0 + .4, DX1 - .4, DY1, 15.2)
    with cote(m, "N", *B) as L:
        m.mur("Stone", 0, L, .5, 7, 1.1, [(4, 6.4, 3, 5.4)]), m.soubassement(0, L, 2, .4), m.fenetre(4, 6.4, 3, 5.4, 1.1, volets=None, carreaux=(2, 2))
        m.buches(12, -2.4, 9, 4.2)
    for c in "EO":
        with cote(m, c, *B) as L:
            m.mur("Stone", 0, L, .5, 7, 1.1)
            a, b = (0, L) if c == "E" else (L, 0)
            m.ajoute("Stone", [(x, y, z) for y in (0, 1.0) for x, z in ((a, 6.9), (b, 6.9), (a, 13.6))], [(0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)])
            m.bloc(lerp(a, b, .3), .5, 7, 10, 3.6, 1)
    # toit de lauzes
    kw = dict(rang=2.1, larg=2.7, forme="lauze", ep=.42, autre=.22)
    m.pan_courbe(DX0 - 1.7, DX1 + 1.7, AVANT, **kw), m.pan_courbe(DX1 + 1.7, DX0 - 1.7, ARRIERE, **kw)
    m.faitage((DX0 - 1.8, 0, 27.3), (DX1 + 1.8, 0, 27.3), 1.5, 1.5, pas=2.1)
    for x in (DX0 - 1.6, DX1 + 1.6):
        for P in (AVANT, ARRIERE):
            for a, b in zip(P, P[1:]):
                m.poutre("Wood", (x, a[0], a[1] + .1), (x, b[0], b[1] + .1), .4, 1.0, g=.03)
    for i in range(10):
        x = lerp(DX0 + .8, DX1 - .8, i / 9)
        if not 9.8 < x + 13 < 22.4:
            m.poutre("Wood", (x, -11.2, 9.6), (x, -8.6, 12.6), .42, .5)
    # porche à pignon et ses bancs
    kp = dict(rang=1.7, larg=2.2, forme="lauze", ep=.36)
    m.penetration(3.1, -13.6, 4.3, 11.3, 16.8, ytoit, .9, 1.0, **kp)
    for s in (-1, 1):
        x = 3.1 + s * 3.9
        m.poteau(x, -13.4, .4, 11.2, .85)
        m.poutre("Wood", (x, -13.7, 11.4), (x, -8.8, 11.4), .7, .8, g=.04)
        m.poutre("Wood", (x, -13.4, 8.4), (3.1 + s * 1.6, -13.4, 11.2), .5, arc=-.3)
        with m.a(3.1 + s * 4.0, -11.3, 0, 90 * s):
            m.banc(0, -.2, 3.2, z=.4)
    m.poutre("Wood", (-1.6, -13.4, 11.5), (7.8, -13.4, 11.5), .8, .9, g=.04), m.poutre("Wood", (3.1, -13.4, 11.9), (3.1, -13.4, 16.4), .55)
    m.poutre("Wood", (.6, -13.4, 11.8), (3.1, -13.4, 14.4), .4), m.poutre("Wood", (5.6, -13.4, 11.8), (3.1, -13.4, 14.4), .4)
    m.fondation(-1.2, 7.4, -13.6, -9, .4, .3, "StoneB")
    with m.a(3.1, -13.4, 11.0):
        m.falot(1.25)
    # lucarne de la soupente
    with m.a(-7.0, 0, 0):
        f = (-1.4, 1.4, 14.7, 17.6)
        with m.a(0, -8.4):
            m.mur("Wall", -2.2, 2.2, 13.0, 18.2, .7, [f]), m.fenetre(*f, .7, volets=None, carreaux=(2, 2)), m.pignon("Wall", -2.2, 2.2, 18.2, 20.7, .7)
            for x in (-2.0, 2.0):
                m.poutre("Wood", (x, -.05, 13), (x, -.05, 18.2), .45)
        m.penetration(0, -8.4, 2.2, 18.2, 21.0, ytoit, .7, .8, ("Wall", 13.0), rang=1.5, larg=1.9, forme="lauze", ep=.32)
    # cheminée de pignon à épaulements
    for z0, z1, w, d, xc in ((-3, 8.6, 8.4, 3.6, -14.7), (8.6, 10.6, 7.0, 3.4, -14.6), (10.6, 17, 5.6, 3.2, -14.5), (17, 18.4, 4.6, 3.1, -14.4)):
        m.bc("Stone", xc, 0, (z0 + z1) / 2, d, w, z1 - z0, g=.09), m.bloc(xc, 0, z0, z1, d, w)
        for _ in range(int((z1 - max(0, z0)) * w / 6)):
            m.pierre("Stone", (xc - d / 2, m.u(-w / 2 + .8, w / 2 - .8), m.u(max(z0, 0) + .5, z1 - .5)), (.5, m.u(1.1, 2.0), m.u(.7, 1.1)))
        m.bc("StoneB", xc, 0, z1, d + .3, w + .3, .3, g=.04)
    m.cheminee(-14.3, 0, 18.4, 33.5, 3.0, 3.8, 0)
    for y in (-.95, .95):
        m.tour("Cuivre", [(.5, .4), (.45, 1.7), (.58, 1.8), (.55, 2.1), (.36, 2.1)], 9, -14.3, y, 33.5)
    m.buches(-19.2, 9.2, 4.4, 3.2, 2.2, 0)
    # rosier et jardin de simples
    m.grimpante([(7.9, -9.6, .2), (8.2, -10.3, 4), (7.9, -10.2, 8), (7.6, -11.4, 10.6), (7.8, -13.6, 11.9)], 90, .75, .7, "Fleur", .17)
    m.grimpante([(-13.2, -9.9, .1), (-12.6, -10.2, 5), (-10.6, -10.2, 9.4), (-7, -10.4, 10.2)], 60, .6, .7, "Fleur", .15)
    m.banc(-5.6, -11.4, 5.4, 0, True), m.panier(-8.9, -11.4, 0, "Pain")
    m.muret((-19.15, -21), (-.4, -21), 2.0), m.muret((6.6, -21), (19.15, -21), 2.0)
    m.muret((-19.15, -20.4), (-19.15, -7), 2.0, dalle=True), m.muret((19.15, -20.4), (19.15, -5), 2.0)
    for x in (-.2, 6.4):             # arceau de rosier au portillon
        m.poteau(x, -21, 0, 8.6, .5)
    m.poutre("Wood", (-.8, -21, 8.8), (7.0, -21, 8.8), .5, .6, arc=.9), m.poutre("Wood", (-.8, -20.2, 8.6), (7.0, -20.2, 8.6), .3, .4, arc=.9)
    m.grimpante([(-.4, -21.3, .2), (-.3, -21.4, 5), (.6, -21.3, 9.2), (3.1, -21.3, 10), (5.6, -21.3, 9.2), (6.5, -21.4, 5.4)], 110, .55, .7, "Fleur", .13)
    m.dalles([(3.0, -15.6, 1.4), (3.6, -17.8, 1.2), (2.8, -19.8, 1.3)])
    m.massif(-8.2, -17.2, 9, 3.4, 26, ["Violet", "Violet", "Cloth"], 1.6), m.massif(12.6, -17.4, 8, 3.6, 24, ["Jaune", "Fleur", "Cloth"], 1.4)
    m.massif(-16.6, -15, 3, 8, 18, ["Fleur", "Jaune"], 1.5), m.massif(16, -11.4, 3.4, 5, 14, None, 1.2, "FoliageB")
    m.tonneau(11.2, -11.2, 0, 1.1, 2.9), m.seau(9.4, -11.6)
    # lanternes de la fête en train de sécher
    a, b = (-13.6, -12.6), (-19.2, -4.6)
    for p in (a, b):
        m.poteau(*p, 0, 7.4, .3, socle=False)
    P = [(lerp(a[0], b[0], t / 8), lerp(a[1], b[1], t / 8), 7.2 - .8 * math.sin(math.pi * t / 8)) for t in range(9)]
    m.tube("Paille", P, .05, 4)
    for t in (1.4, 2.9, 4.4, 5.9):
        x, y, z = (lerp(P[int(t)][k], P[int(t) + 1][k], t % 1) for k in range(3))
        m.poutre("Trim", (x, y, z), (x, y, z - .5), .05)
        m.tour("Papier", [(.3, -1.9), (.62, -1.5), (.66, -.95), (.34, -.5)], 8, x, y, z)
    m.point("banc", -5.6, -13, 0), m.point("jardin", 3, -17, 0), m.point("doyenne_porte", 3.1, -11, .5), m.point("lanternes", -14.6, -8.6, 0)


@modele("maison_doyenne_interieur", "Salle d'Odile : âtre, grande table de chêne, fauteuil à oreilles, mur de bocaux, lit clos, horloge de parquet. À montrer de près.",
        dict(VIEUX, _pieces=O.INTERIEUR, _mousse=0, Bocal1=((196, 120, 52), "Divers"), Bocal2=((112, 140, 92), "Divers"), Bocal3=((150, 64, 70), "Divers")),
        groupe="maison_doyenne", visitable=True)
def doyenne_int(m):
    _doyenne_def(m)
    m.bx("Sol", -11.8, -7.8, .5, 23.6, 15.6, .12), m.bloc(0, 0, .1, .62, 23.6, 15.6)
    for i in range(1, 8):
        m.bx("Wood", -11.8, -7.8 + i * 1.95, .6, 23.6, .05, .04)
    atre(m, -11.8, 0, .6, 90, 17, 7.4)
    for x in (-4.2, 5.4):              # fermes de charpente courbes
        m.poutre("Wood", (x, -7.9, 11.6), (x, 7.9, 11.6), .9, 1.1, arc=.35, g=.03), m.bloc(x, 0, 11.1, 12.2, .9, 15.8)
        for s in (-1, 1):
            m.poutre("Wood", (x, s * 7.9, 9.6), (x, s * 4.6, 11.4), .5, .6, arc=-.3)
            m.poutre("Wood", (x, s * 7.7, 12.2), (x, s * .3, 23.6), .7, .9, haut=(0, 0, 1)), m.col_rampe((x, s * 7.7, 12.6), (x, s * .3, 24), .8, .9)
            m.poutre("Wood", (x, s * .4, 13.6), (x, s * 3.9, 17.2), .45)
        m.poutre("Wood", (x, 0, 12), (x, 0, 23), .7), m.bloc(x, 0, 12, 23, .7, .7)
    m.poutre("Wood", (-11.8, 0, 23.6), (11.8, 0, 23.6), .8, .9)
    with m.a(0, 0, .62):
        m.table(-1.4, .9, 9.4, 3.8, 0, treteau=False)
        for x in (-4.2, -1.4, 1.4):
            m.chaise(x, 3.9, 0), m.chaise(x + .3, -2.2, 180) if x < 1 else None
        m.cruche(-3.6, 1.2, 3.2, .85), m.miche(-1.9, .4, 3.2, .75), m.bol(-4.6, .1, 3.2, .42), m.bol(-.4, 1.8, 3.2, .42), m.bougie(.4, .7, 3.2), m.bougie(-2.9, 1.7, 3.2, .5)
        for i, x in enumerate((1.5, 2.3)):       # lanternes de papier commencées
            m.tour("Papier", [(.3, 0), (.6, .4), (.62, .9), (.32, 1.3)], 8, x, .5 + i * .9, 3.2)
        m.bc("Cloth", 2.6, 1.9, 3.24, 1.1, .8, .05, 12)
        m.fauteuil(-7.6, -4.9, 0, -38), m.tabouret(-9.9, -5.9)
        tapis(m, -7.6, -.6, 4.6, 6.6)
        m.lit_clos(7.6, 5.6, 0, 0, 7.2, 8.2, 4.1)
        m.horloge(11.0, -3.2, 0, -90)
        m.bocaux(-1.6, 7.8, 3.9, 8.6, 4), m.armoire(-8.8, 6.7, 0, 0, 3.8, 7.6, 1.9)
        with m.a(-1.6, 7.0):
            m.bc("WoodB", 0, 0, 1.55, 8.4, 1.6, 3.1), m.bc("Wood", 0, -.05, 3.2, 8.8, 1.9, .24), m.bloc(0, 0, 0, 3.3, 8.6, 1.7)
            for i in range(4):
                m.biseau("Wood", (-3.1 + i * 2.07, -.82, 1.6), (1.7, .14, 2.3), .06), m.bc("Trim", -2.5 + i * 2.07, -.93, 1.7, .14, .12, .4)
            m.miche(2.4, 0, 3.32, .5), m.cruche(-2.8, .1, 3.32, .7), m.tas("Fleur", 1.4, 1.0, 3.55)
        m.coffre(9.6, -6.6, 0, 180, (3.2, 1.8, 1.9)), m.panier(6.4, -6.2, 0, "Cloth", 1.1), m.sac(-3.6, -6.4, 0, .95)
    with m.a(0, -7.8, 0, 180):
        m.etagere(-8.6, 0, 6.0, 3.0, 1)
    m.pendus(-4.2, -4.5, 11, 0.6, "herbes", 1)
    for x, y, g in ((-4.2, 5.8, "herbes"), (-4.2, -6.2, "oignons"), (5.4, 4.4, "herbes"), (5.4, -2.4, "oignons"), (-4.2, 3.1, "herbes")):
        m.pendus(x, y, 11.2, 1.6, g, 2)
    m.anneau("Trim", (.6, .8, 9.7), 1.5, .1, 16, 4), m.tube("Trim", [(.6, .8, 9.8), (.6, .8, 23.4)], .06, 4)
    for i in range(6):
        a = TAU * i / 6
        m.bougie(.6 + 1.5 * math.cos(a), .8 + 1.5 * math.sin(a), 9.7, .5)
        m.poutre("Trim", (.6 + 1.5 * math.cos(a), .8 + 1.5 * math.sin(a), 9.8), (.6, .8, 12), .05)
    m.lumieres = m.lumieres[:4]
    m.lumiere(.6, .8, 10.4, 26, 1.5)
    m.point("doyenne_fauteuil", -7.6, -4.9, 2.4), m.point("doyenne_table", -1.4, 5.2, .6), m.point("visiteur", 2.6, -5.2, .6), m.point("lit", 7.6, 1.6, .6)


# ================================================================================================= 2. l'apiculteur
MIEL = dict(Wall=(244, 222, 170), Accent=(222, 156, 54), AccentB=(196, 92, 48), Wood=(108, 74, 46), WoodB=(172, 126, 76), Roof=(150, 104, 66), RoofB=(120, 84, 58),
            Violet=((142, 116, 186), "Divers"), Jaune=((240, 190, 74), "Divers"), Bleu=((106, 146, 160), "Wood"), Vert=((132, 156, 104), "Wood"), _mousse=.14)
APROFIL = [(-14.6, 2.0), (-12.2, 4.2), (-7.4, 14.5), (-3.2, 25.0), (0, 34)]


def ruche_bois(m, x, y, rz=0, cle="Accent", n=3):
    """Ruche à cadres : caisses empilées sur pieds, planche d'envol, toit de tôle à pente."""
    with m.a(x, y, 0, rz):
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.poutre("Wood", (sx * .85, sy * .75, -.8), (sx * .8, sy * .7, 1.2), .28)
        m.bc("WoodB", 0, -.2, 1.25, 2.3, 2.5, .2)
        for i in range(n):
            m.bc(cle, 0, 0, 1.95 + i * 1.22, 2.1, 1.9, 1.16, g=.02)
            for s in (-1, 1):
                m.bc("Wood", 0, s * .98, 2.2 + i * 1.22, .8, .1, .18)
        m.bc("Charbon", 0, -.96, 1.5, 1.2, .1, .22)
        z = 1.4 + n * 1.22
        m.hexa("WoodB", [(-1.25, -1.2, z), (1.25, -1.2, z), (1.25, 1.2, z), (-1.25, 1.2, z)], [(-1.25, -1.2, z + .2), (1.25, -1.2, z + .2), (1.25, 1.2, z + .6), (-1.25, 1.2, z + .6)])
        m.pierre("Stone", (.2, .2, z + .6), (.8, .7, .5))
        m.bloc(0, 0, 0, z + .4, 2.3, 2.2)


def alveole(m, cle, x, y, z, r, ep=.2):
    """Cadre hexagonal plein, dans le plan XZ."""
    P = [(r * math.cos(TAU * i / 6), r * math.sin(TAU * i / 6)) for i in range(6)]
    m.ajoute(cle, [(x + a, y + s * ep / 2, z + b) for s in (-1, 1) for a, b in P], [tuple(range(6)), tuple(range(6, 12))[::-1]] + [(i + 6, (i + 1) % 6 + 6, (i + 1) % 6, i) for i in range(6)])


@modele("maison_apiculteur", "Maison de l'apiculteur : grand toit en écailles qui descend presque jusqu'au sol, pignon doré à balcon, mur à ruches de paille, ruches de bois peintes, lavande.",
        MIEL, metier="apiculteur", sol=(-11, 11, -9, 11))
def apiculteur(m):
    m.deforme = penche(18, .7, 60, .22, 23, portes=[(-3, -9)])
    y0, y1, w = -9, 11, 11
    m.fondation(-w, w, y0, y1)
    # pignons : demi-largeur du triangle à la hauteur z
    def demi(z):
        for (a, za), (b, zb) in zip(APROFIL, APROFIL[1:]):
            if z <= zb:
                return -lerp(a, b, (z - za) / (zb - za)) - .25
        return 0
    niveaux = [.5, 5.2, 11.4, 14.2, 19, 25, 33.4]
    po, f1 = (-5.6, -.8, .5, 9.3), (2.2, 6.6, 3.8, 8.4)
    for av in (1, 0):
        with cote(m, "S" if av else "N", -w, w, y0, y1):
            with m.a(w, 0):
                m.mur("Wall", -9.0, 9.0, .5, 11.4, 1.1, [po, f1] if av else [(-2, 2, 4, 8)], "WallB")
                for s in (-1, 1):       # rampants du rez-de-chaussée
                    P = [(9.0, .5), (demi(4.4) - .3, .5), (demi(4.4), 4.4), (demi(8), 8.0), (9.0, 9.0)]
                    P = [(s * a, z) for a, z in P]
                    k = len(P)
                    m.ajoute("Wall", [(a, y, z) for y in (.02, 1.08) for a, z in P], [tuple(range(k)), tuple(range(k, 2 * k))[::-1]] + [(i, i + k, (i + 1) % k + k, (i + 1) % k) for i in range(k)])
                    m.bloc(s * 10, .55, .5, 7.4, 2.4, 1.1)
                Z = [11.4, 14.2, 19, 25, 33.2]
                for a, b in zip(Z, Z[1:]):        # planches dorées
                    n = max(1, round(demi(a) * 2 / 1.5))
                    for i in range(n):
                        xa, xb = lerp(-demi(a), demi(a), i / n), lerp(-demi(a), demi(a), (i + 1) / n)
                        hb = demi(b)
                        ya, yb = max(-hb, min(hb, xa)), max(-hb, min(hb, xb))
                        e = m.u(-.06, .06)
                        ha = lerp(a, b, (demi(a) - abs(xa)) / max(.01, demi(a) - hb)) if abs(xa) > hb else b
                        hb_ = lerp(a, b, (demi(a) - abs(xb)) / max(.01, demi(a) - hb)) if abs(xb) > hb else b
                        ha, hb_ = max(ha, a + .05), max(hb_, a + .05)
                        m.hexa("Accent" if av else "WoodB", [(xa + .03, .1 + e, a), (xb - .03, .1 + e, a), (xb - .03, 1.0, a), (xa + .03, 1.0, a)],
                               [(xa + .03, .1 + e, ha), (xb - .03, .1 + e, hb_), (xb - .03, 1.0, hb_), (xa + .03, 1.0, ha)])
                    m.bloc(0, .55, a, b, demi(a) + demi(b), 1)
                for z, e in ((11.4, 1.0), (19, .7), (25, .55)):
                    m.poutre("Wood", (-demi(z) - .1, -.12, z), (demi(z) + .1, -.12, z), .7, e, g=.03)
                m.soubassement(-10.8, 10.8, 2.6, .5, sauf=[(po[0] - .6, po[1] + .6)] if av else [])
                if not av:
                    m.fenetre(-2, 2, 4, 8, 1.1), m.fenetre(-1.5, 1.5, 14.6, 18.2, volets=None, applique=True, carreaux=(2, 2)), m.buches(4, -2.4, 6, 4)
                    continue
                m.pans(-9.6, 9.6, 2.6, 11.2, [(po[0], po[1], 0, po[3]), f1], "echarpe", bas=False, haut=False, bords=False)
                m.porte(*po, 1.1, "Accent", dedans=False), m.fenetre(*f1, 1.1, volets="Bleu", carreaux=(3, 3), fleurs=True)
                # balcon et porte-fenêtre
                m.fenetre(-2.0, 2.0, 12.2, 18.2, volets="Bleu", applique=True, carreaux=(2, 4), angle=12)
                m.bx("WoodB", -6.2, -3.6, 11.2, 12.4, 3.7, .35), m.bloc(0, -1.8, 10.9, 11.55, 12.4, 3.6)
                for x in (-5.6, 0, 5.6):
                    m.poutre("Wood", (x, -3.5, 11.0), (x, .3, 11.0), .55, .6), m.poutre("Wood", (x, -2.9, 10.9), (x, .1, 8.0), .42, arc=-.35)
                m.garde_corps((-6, -3.4), (6, -3.4), 3.0, 11.5, croix=True), m.garde_corps((-6, -3.4), (-6, 0), 3.0, 11.5), m.garde_corps((6, -3.4), (6, 0), 3.0, 11.5)
                m.jardiniere(0, -3.95, 13.2, 9)
                # poulie du grenier
                m.fenetre(-1.1, 1.1, 20.2, 23.4, volets=None, applique=True, carreaux=(2, 2))
                m.poutre("Wood", (0, .5, 27), (0, -4.6, 27.2), .55, .7), m.anneau("Trim", (0, -4.0, 26.4), .42, .12, 10, 4, "X"), m.tube("Paille", [(0, -4.4, 26.4), (0, -4.42, 21.4)], .07, 4)
                m.tour("Cuivre", [(.35, 0), (.6, .4), (.55, 1.0), (.3, 1.25), (.36, 1.4)], 10, 0, -4.42, 20)
                # enseigne en rayon de miel
                with m.a(-7.6, 0, 8.6):
                    m.poutre("Trim", (0, 0, 1.6), (0, -3.4, 1.6), .16), m.poutre("Trim", (0, 0, .2), (0, -1.6, 1.5), .12)
                    with m.a(0, -2.2, 0, 90):
                        for i, (a, b) in enumerate(((0, 0), (.95, .55), (-.95, .55), (0, 1.1), (0, -1.1), (.95, -.55), (-.95, -.55))):
                            alveole(m, "Wood", a, 0, b - .2, .62, .26), alveole(m, "Or" if i % 3 else "Jaune", a, 0, b - .2, .46, .36)
    # toit
    with m.a(0, 0, 0, 90):
        P = APROFIL
        kw = dict(rang=2.3, larg=2.6, forme="ecaille", ep=.38, autre=.2)
        m.pan_courbe(y0 - 3.4, y1 + 1.6, P, **kw), m.pan_courbe(y1 + 1.6, y0 - 3.4, [(-a, b) for a, b in P], **kw)
        m.faitage((y0 - 3.5, 0, 34.8), (y1 + 1.7, 0, 34.8), 1.2, 2.2)
        for x in (y0 - 3.2, y1 + 1.4):
            for s in (-1, 1):
                for a, b in zip(P, P[1:]):
                    m.poutre("Wood", (x, s * a[0], a[1] + .1), (x, s * b[0], b[1] + .1), .42, 1.0, g=.03)
                m.poutre("Wood", (x, -s * .2, 33.6), (x, s * 2.0, 37.6), .45, .9, fin=.55)      # croisillon
        # lucarne sur le flanc est
        def yt(z):
            for (a, za), (b, zb) in zip(P, P[1:]):
                if z <= zb:
                    return lerp(a, b, (z - za) / (zb - za))
            return 0
        with m.a(1.5, -9.2):
            f = (-1.5, 1.5, 13.2, 16.6)
            m.mur("Wall", -2.4, 2.4, 10.6, 17.4, .7, [f]), m.fenetre(*f, .7, volets=None, carreaux=(2, 2), fleurs=True), m.pignon("Wall", -2.4, 2.4, 17.4, 20.6, .7)
            m.penetration(0, 0, 2.4, 17.4, 21, lambda z: yt(z) + 9.2, .8, 1, ("Wall", 10.6), rang=1.5, larg=1.6, forme="ecaille", ep=.3)
    for s in (-1, 1):                # murs bas sous l'égout
        with cote(m, "E" if s > 0 else "O", -w - 1, w + 1, y0, y1) as L:
            m.mur("Stone", 0, L, -1, 4.4, 1.0), m.soubassement(0, L, 2.4, .4)
    m.cheminee(5.2, 7.4, 17, 33, 3.0, 3.0, 2)
    # mur à ruches, face au chemin
    with m.a(-19.4, -16.6):
        m.bc("Stone", 6.2, .6, 1.4, 12.4, .9, 9.6, g=.05), m.bloc(6.2, 0, 0, 6.4, 12.4, 2.4)
        m.muret((0, -.6), (12.4, -.6), 1.8, 1.7)
        for x in (.45, 4.3, 8.1, 11.95):
            m.bc("Stone", x, -.4, 3.9, .8, 2.0, 4.6, g=.05)
        for i in range(3):
            with m.a(2.4 + i * 3.82, -.65, 2.0):
                ruche(m, 0, 0, 0, 1.12)
        m.versant((-.6, -2.4, 5.7), (13.0, -2.4, 5.7), (13.0, 1.4, 7.9), (-.6, 1.4, 7.9), 1.7, 2.1, forme="ecaille", ep=.3)
    m.massif(-13.4, -19.5, 11, 1.7, 20, ["Violet"], 1.6)
    # ruches peintes et lavande
    for i, (c, n) in enumerate((("Accent", 3), ("Bleu", 2), ("Vert", 3), ("Cloth", 2))):
        ruche_bois(m, 16.9, -18.6 + i * 4.3, -90, c, n)
    for y in (-16.4, -12.1, -7.8):
        m.massif(16.6, y, 3.6, 1.6, 8, ["Violet"], 1.7, bordure=False)
    m.massif(8.6, -18, 5, 3, 18, ["Jaune", "Fleur", "Jaune"], 1.5)
    m.palissade([(1.4, -21), (19.4, -21)], 3.2), m.palissade([(19.4, -21), (19.4, -3)], 3.2)
    m.dalles([(-3.2, -12.6, 1.4), (-2.6, -15, 1.2), (-3.2, -17.4, 1.3), (-2.6, -19.8, 1.2)])
    # table à miel
    m.table(5.4, -13.6, 5, 2.2)
    for i in range(9):
        m.tour("Or" if i % 2 else "Jaune", [(.3, 0), (.36, .1), (.36, .7), (.26, .85)], 8, 3.5 + (i % 5) * .9, -14 + (i // 5) * .8, 3.2)
        m.tour("Cloth", [(.32, .78), (.3, .95), (.02, 1.02)], 8, 3.5 + (i % 5) * .9, -14 + (i // 5) * .8, 3.2)
    m.tonneau(9.8, -12.4, 0, 1.2, 3.1), m.seau(7.8, -12.0)
    with m.a(8.6, -10.6):
        outils_jardin(m, 0, .8)
    m.point("miel", 5.4, -16, 0), m.point("ruches_paille", -13, -21.5, 0), m.point("ruches_bois", 13, -12, 0), m.point("porte", -3.2, -11.6, .5)
