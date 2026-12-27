"""Lot 1 de Hautépine : la scierie du bûcheron et le pavillon de chasse, avec leurs intérieurs."""
import math

import hautepine_outils as H
from hautepine_outils import D, TAU, Matrix, Vector, cote, engrenage, lame, lerp, ztoit, ytoit

MODELES, modele = H.catalogue()
GRAND = dict(tri=35000, pieces=8, emprise=(62, 62))

# ================================================================================================= 1. la scierie
SCIE = dict(_mousse=.36, _pieces=H.PEAUX, Etain=((150, 154, 156), "Metal"), Trim=((66, 66, 66), "Metal"), _matieres=dict(Metal=("Metal", "metal_martele")))
SW, SY0, SY1, SH = 14, -12, 14, 11.2                              # halle : demi-largeur, façade, fond, haut des murs
SPROF = [(-16.3, 7.6), (-14.3, 10.8), (-8.2, 21.6), (0, 38.0)]
LX0, LX1, LY0, LY1, LH = -28, -14, -6, 10, 11.6                   # logis
LPROF = [(-8.4, 9.9), (-6.4, 12.3), (-2.6, 18.9), (2, 28.4)]
LPORTE = (4.6, 9.4, .5, 9.2)
BLE = (2.0, 0.0, 2.7)                                             # centre de la lame


def roue_a_eau(v):
    """Roue à augets de 14 studs, axe X, et son arbre qui porte le grand rouet dans la halle."""
    R, l_ = 6.9, 1.7
    for s in (-1, 1):
        with v.a(s * l_, 0, 0, 0, Matrix.Rotation(math.pi / 2, 4, "Y")):
            n = 24
            P = [(R - 1.5, -.17), (R - .1, -.17), (R - .1, .17), (R - 1.5, .17)]
            v.ajoute("Wood", [(a * math.cos(TAU * i / n), a * math.sin(TAU * i / n), z) for i in range(n) for a, z in P],
                     [(i * 4 + j, (i + 1) % n * 4 + j, (i + 1) % n * 4 + (j + 1) % 4, i * 4 + (j + 1) % 4) for i in range(n) for j in range(4)])
            for i in range(4):
                v.bc("WoodB", 0, 0, 0, 2 * R - 1.6, .62, .4, 45 * i, .03)
    n = 20
    for i in range(n):
        with v.a(m=Matrix.Rotation(TAU * i / n, 4, "X")):
            v.poutre("WoodB", (-l_ + .1, R - 1.3, 0), (l_ - .1, R - 1.3, 0), .2, 1.1, haut=(0, 1, .55), g=.02)
            v.poutre("WoodB", (-l_ + .1, R - .55, .62), (l_ - .1, R - .55, .62), .18, 1.0, haut=(0, 1, -.5), g=.02)
            if i % 2:
                v.poutre("Wood", (-l_ - .2, R - .7, .25), (l_ + .2, R - .7, .25), .24)
    v.rond("Rondin", (-9.4, 0, 0), (3.0, 0, 0), .62, .62, 12)
    for x in (-3.4, -1.95, 1.95):
        v.anneau("Trim", (x, 0, 0), .66, .1, 12, 4, "X")
    engrenage(v, -8.6, 2.95, 22, .6)


def scie_ronde(v):
    lame(v, 3.9, 28, .16)
    v.rond("Rondin", (.1, 0, 0), (9.2, 0, 0), .3, .3, 10)
    engrenage(v, 8.0, 1.02, 8, .6)


def _toit_scierie(m):
    with m.a(0, 0, 0, 90):
        m.grand_toit(SY0 - 3.4, SY1 + 1.8, SPROF)
    m.grand_toit(LX0 - 1.8, -7.5, LPROF, [(12.4, 9.9), (10.4, 12.3), (6.6, 18.9), (2, 28.4)], epi=False)
    m.croix_faitage(LX0 - 1.4, 2, 29.6, 1.0, 90)


@modele("scierie_maelis", "Scierie du bûcheron : halle ouverte sous un très haut pignon, grande scie ronde, roue à augets et son arbre (pièces mobiles), "
        "tronc géant brisé pris dans l'angle, logis de rondins, tas de grumes. Logis et outils dans scierie_maelis_interieur.",
        SCIE, visitable=True, interieur="scierie_maelis_interieur", metier="bûcheron et scieur", sol=(-28, 14, -12, 14), **GRAND)
def scierie(m):
    m.deforme = H.penche(16, 1.1, 26, .16, 5, portes=[(-21, -6), (-14, 4), (0, -12), (12, 0)])
    F = ztoit(SPROF)
    m.fondation(-SW, SW, SY0, SY1), m.fondation(LX0, LX1, LY0, LY1)
    A = (-SW, SW, SY0, SY1)
    # murs de la halle : pierre jusqu'à 3 studs, rondins au-dessus
    with cote(m, "S", *A) as L:
        for a, b in ((0, 6.2), (21.8, L)):
            m.mur("Stone", a, b, .4, 3.4, 1.5, col=False), m.soubassement(a, b, 3.3, .5)
            m.rondins(a, b, 3.4, SH, 1.3, bouts=(a == 0, b == L), col=False), m.bloc((a + b) / 2 + (-.42 if a == 0 else .42), .7, .5, SH, b - a + .85, 1.5)
        for x in (6.6, 21.4):
            m.fut("Ecorce", [(x, .5, -2), (x, .5, 1), (x, .5, 5), (x, .6, 10.2)], [1.3, 1.15, .95, .9], 12, 5, .07, 5, .5, 2)
        m.rond("Ecorce", (-.7, .5, SH - .3), (L + .7, .5, SH - .3), .95, .85, 12, seg=3), m.bloc(L / 2, .5, SH - 1.1, SH + .8, L, 1.7)
        for s, x in ((1, 7.2), (-1, 20.8)):
            m.poutre("Wood", (x, .5, 7.2), (x + s * 3.4, .5, 10.4), .6, .75, arc=-.35)
        # pignon de planches, percé d'un jour en losange
        m.planches(.4, L - .4, SH + .5, lambda x: F(x - L / 2) - .15, .7, [(12.4, 15.6, 14.0, 19.4)], 1.5, pas_col=4.6)
        m.fenetre(12.4, 15.6, 14.0, 19.4, .7, volets=None, carreaux=(3, 4))
        for z, w in ((SH + 9.5, 9.0), (SH + 16.4, 5.2)):
            m.rond("Rondin", (14 - w, -.25, z), (14 + w, -.25, z), .45, .4, 9)
        for s in (-1, 1):
            m.poutre("Wood", (14 + s * 7.6, -.2, SH + 1), (14 + s * 1.2, -.2, SH + 16), .5, .8, arc=.6 * s, haut=(1, 0, 0))
        # vieille lame clouée, poutre de levage et grume suspendue
        with m.a(14, -.75, 24.4, 90):
            lame(m, 2.3, 20, .14, False), m.bc("Trim", 0, 0, 0, .5, .6, .6)
        m.bois_cerf(14, -.6, 29.2, 1.7, 0, 12, 4)
        m.poutre("Wood", (14, 1, SH + 9.2), (14, -6.8, SH + 9.6), .8, 1.0, g=.03), m.poutre("Wood", (14, 0, SH + 5.4), (14, -4.2, SH + 9.0), .5, .6)
        m.bloc(14, -3.4, SH + 8.6, SH + 10, .9, 6.8)
        m.anneau("Trim", (14, -6.1, SH + 8.4), .55, .16, 10, 5, "X"), m.tube("Trim", [(14, -6.1, SH + 8), (14, -6.1, SH + 5.4)], .1, 5)
        for s in (-1, 1):
            m.tube("Trim", [(14, -6.1, SH + 5.5), (14 + s * .5, -6.1, SH + 5.1), (14 + s * .35, -6.1, SH + 4.3)], .11, 5)
    for c in "EON":
        with cote(m, c, *A) as L:
            o = [(8.2, 13.2, .5, 9.4)] if c == "O" else [(17.0, 21.0, 5.0, 8.6), (4.4, 7.4, 5.0, 8.6)] if c == "E" else [(5, 9, 5, 9)]
            bas = [q for q in o if q[2] < 1]
            m.mur("Stone", 0, L, .4, 3.4, 1.5, bas, col=False)
            m.soubassement(0, L, 3.2, .5, sauf=[(q[0] - .5, q[1] + .5) for q in bas])
            m.rondins(0, L, 3.4, SH + .7, 1.3, o, decal=c != "N", col=False)
            m._col_ouv(-.85, L + .85, .5, SH, 0, 1.4, o, .5)
            for q in o:
                if q[2] > 1:
                    m.fenetre_bois(*q, 1.3, volets=None if c == "E" else "Accent", chapeau=False, dedans=True)
            if c == "N":
                m.planches(.4, L - .4, SH + .3, lambda x: F(x - L / 2) - .15, .7, [], 1.6, pas_col=4.6)
                m.fenetre_bois(12, 16, SH + 4, SH + 8.6, .7, carreaux=(3, 3), applique=True), m.rond("Rondin", (7.0, -.25, SH + 11.4), (21.0, -.25, SH + 11.4), .45, .4, 9)
    m.plafond(-SW + .4, SW - .4, SY0 + 1, SY1 - .4, SH + .6, 5.2, 1.0, cle="WoodB", col=False), m.bloc(0, 1, SH - .1, SH + .6, 27, 25)
    # logis de rondins
    B = (LX0, LX1, LY0, LY1)
    G = ztoit(LPROF)
    f1, f2 = (11.0, 13.4, 4, 8), (6.4, 10.0, 4, 8)
    with cote(m, "S", *B) as L:
        m.rondins(0, L, .5, LH + .6, 1.2, [LPORTE], bouts=(True, False)), m.soubassement(0, L, 1.9, .6, sauf=[(LPORTE[0] - .8, LPORTE[1] + .8)])
        m.porte(*LPORTE, 1.2, "Accent", style="chevron")
    with cote(m, "O", *B) as L:
        m.rondins(0, L, .5, LH, 1.2, [(1.6, 4.4, 4, 8), (12.2, 14.6, 4, 8)], decal=True), m.soubassement(0, L, 1.9, .6)
        m.fenetre_bois(1.6, 4.4, 4, 8, 1.2, dedans=True), m.fenetre_bois(12.2, 14.6, 4, 8, 1.2, dedans=True)
        m.planches(.2, L - .2, LH - .2, lambda y: G(LY1 - y) - .1, .8, [], 1.4)
    with cote(m, "N", *B) as L:
        m.rondins(0, L, .5, LH + .6, 1.2, [f2], bouts=(False, True)), m.soubassement(0, L, 1.9, .6), m.fenetre_bois(*f2, 1.2, dedans=True)
    m.plafond(LX0 + .6, LX1 + .2, LY0 + .6, LY1 - .6, LH + .3, 4.4, .9, cle="WoodB")
    _toit_scierie(m)
    # auvent de la porte du logis
    for s in (-1, 1):
        m.poutre("Wood", (-21 + s * 3.2, -6.2, 6.8), (-21 + s * 3.2, -9.8, 10.4), .45, .55)
    m.versant((-24.8, -10.8, 10.2), (-17.2, -10.8, 10.2), (-17.2, -6.2, 13.4), (-24.8, -6.2, 13.4), 1.6, 1.35, .28, autre=.3)
    # cheminée du logis, hors du pignon
    for z0, z1, w, d in ((-3, 8, 7.4, 3.4), (8, 11, 5.8, 3.2)):
        m.bc("Stone", LX0 - 1.4, 2, (z0 + z1) / 2, d, w, z1 - z0, g=.09), m.bloc(LX0 - 1.4, 2, z0, z1, d, w)
        for _ in range(int((z1 - max(z0, 0)) * w / 5)):
            m.pierre("Stone", (LX0 - 1.4 - d / 2, 2 + m.u(-w / 2 + .8, w / 2 - .8), m.u(max(z0, 0) + .5, z1 - .4)), (.6, m.u(1.1, 2.1), m.u(.7, 1.2)))
    m.cheminee(LX0 - 1.4, 2, 11, 33, 3.0, 3.6, 0)
    for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        m.bc("Stone", LX0 - 1.4 + a * 1.1, 2 + b * 1.3, 34, .7, .7, 1.3, g=.05)
    m.pierre("StoneB", (LX0 - 1.4, 2, 35), (4.2, 4.6, .7), g=.05)
    # le tronc géant, pris entre la halle et le logis
    m.fut("Ecorce", [(-14.6, -10.6, -2.5), (-14.6, -10.4, 1), (-14.8, -10.1, 6), (-15.2, -9.6, 14), (-15.0, -9.2, 22), (-14.4, -9.4, 29)], [3.0, 2.9, 2.45, 2.2, 1.95, 1.7], 20, 9, .1, 7, .75, 3.4,
          fin="cassee", dents=3.4)
    for a, l_ in ((200, 7), (255, 6.5), (300, 5.5)):
        m.racine((-14.6 + 2.6 * math.cos(math.radians(a)), -10.4 + 2.6 * math.sin(math.radians(a)), 1.0), a, l_, .75)
    m.champignons(-15.6, -12.5, 5.4, -14, 4, 1.35), m.champignons(-13.4, -12.2, 12.0, 24, 3, 1.1)
    D.tube(m, "Ecorce", [(-15.2, -10, 17), (-17, -12.4, 18.2), (-18.4, -14.6, 20.6), (-18.8, -16.2, 21.4)], lambda t: .85 * (1 - .7 * t), 7, m.T)
    D.tube(m, "Ecorce", [(-14.4, -9.4, 23), (-12.6, -11.4, 25), (-12.0, -12.4, 28)], lambda t: .6 * (1 - .75 * t), 6, m.T)
    m.tube("Trim", [(-18.4, -14.8, 20.5), (-18.4, -14.8, 13.4)], .05, 4)
    with m.a(-18.4, -14.8, 13.5):
        m.lanterne_brume(1.7, 18)
    # roue à eau, son mur et son chenal de bois
    m.mobile("scie", scie_ronde, *BLE, axe="X", vitesse=-11.5, note="lame, arbre et pignon ; entraînée par le rouet de la roue")
    m.col((BLE[0], 0, BLE[2] + 1.2), (.5, 6.4, 5.0)), m.col((6.6, 0, 2.7), (8.8, .8, .8)), m.col((10, 0, 4.4), (1.1, 5.4, 9.6)), m.col((12.4, 0, 6.5), (4, 1.3, 1.3))
    with m.a(.8, 0):                                                 # la roue passe au large de l'égout
        m.mobile("roue", roue_a_eau, 17.8, 0, 6.5, axe="X", vitesse=4, note="tourne avec son arbre et le grand rouet")
        for k in range(4):
            m.col((17.8, 0, 6.5), (3.6, 13.6, 5.4), 0, math.radians(45 * k))
        m.bc("Stone", 21.0, 0, 1.6, 1.5, 3.6, 9.2, g=.08), m.bloc(21, 0, -3, 6.2, 1.5, 3.6)
        for z in (.6, 2.0, 3.4, 4.9):
            for s in (-1, 1):
                m.pierre("Stone", (21.7, s * .8, z), (.5, 1.6, 1.3), g=.07)
        m.bc("StoneB", 21, 0, 6.1, 1.8, 3.9, .4)
        for y in (-9.6, 9.6):
            m.bc("Stone", 18.2, y, -1.0, 7.2, 1.4, 3.4, g=.08), m.bloc(18.2, y, -3, .7, 7.2, 1.4)
        m.bc("Stone", 22.0, 0, -1.0, .9, 19, 3.6, g=.06), m.bloc(22.0, 0, -3, .8, .9, 19)
        m.eau = [dict(nom="fosse", centre=[19.0, 0, -.9], taille=[6.6, 18, .3]), dict(nom="chenal", centre=[18.6, 16.4, 14.7], taille=[2.2, 28, .3])]
        CH = 14.1
        for s in (-1, 1):
            m.bx("WoodB", 17.8 + s * 1.4 - .15, 1.2, CH + .2, .3, 28.8, 1.7, .03)
        for i in range(7):
            m.bx("WoodB", 16.3, 1.2 + i * 4.12, CH, 3.0, 4.06, .28, .02)
            m.poutre("Wood", (15.9, 2.4 + i * 4.3, CH + 1.95), (19.7, 2.4 + i * 4.3, CH + 1.95), .26, .3, g=.02)
        m.bloc(17.8, 15.6, CH - .3, CH + 1.9, 3.3, 28.8)
        for y in (10.5, 19.5, 28.5):
            for s in (-1, 1):
                m.rond("Rondin", (17.8 + s * 3.0, y, -2.9), (17.8 + s * 1.3, y, CH), .42, .36, 9), m.pierre("Stone", (17.8 + s * 2.8, y, -.4), (1.9, 1.9, 2.0), g=.07)
            m.rond("Rondin", (15.4, y, CH - .35), (20.2, y, CH - .35), .36, .34, 8)
            m.rond("Wood", (15.4, y, 3.6), (19.4, y, 12), .18, .16, 6, None), m.rond("Wood", (20.2, y, 3.6), (16.2, y, 12), .18, .16, 6, None)
            m.bloc(17.8, y, 0, CH, 4.6, .9)
    # chemin de roulement, chariot et grume entamée
    for s in (-1, 1):
        m.poutre("Wood", (BLE[0] + s * 1.35, -23.4, .75), (BLE[0] + s * 1.35, 9.4, .75), .42, .5, g=.03, n=3)
    for i in range(8):
        m.rond("Rondin", (BLE[0] - 2.4, -22.6 + i * 1.55, .2), (BLE[0] + 2.4, -22.6 + i * 1.55, .2), .3, .28, 7)
    m.bloc(BLE[0], -17.6, 0, .55, 5, 11.6)
    with m.a(BLE[0], -7.2):
        m.bx("WoodB", -1.7, -6.4, 1.35, 3.4, 12.6, .4, .02)
        for y in (-5, 0, 5):
            m.poutre("Wood", (-1.9, y, 1.8), (1.9, y, 1.8), .4, .4)
            for s in (-1, 1):
                m.poutre("Trim", (s * 1.62, y, 1.8), (s * 1.5, y, 3.4), .16), m.tour("Trim", [(.02, -.12), (.42, -.12), (.42, .12), (.02, .12)], 9, s * 1.35, y, 1.05, m=Matrix.Rotation(math.pi / 2, 4, "Y"))
        m.rond("Ecorce", (0, -6.6, 3.3), (.05, 4.2, 3.3), 1.38, 1.3, 14, seg=3)
        for s in (-1, 1):                                            # les deux moitiés déjà sciées
            n = 8
            with m.a(s * .16, 4.2, 3.3):
                P = [(s * 1.28 * math.sin(math.pi * i / n), -1.28 * math.cos(math.pi * i / n)) for i in range(n + 1)]
                m.ajoute("Ecorce", [(a, y, b) for y in (0, 2.3) for a, b in P], [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)] + [tuple(range(n + 1)), tuple(range(n + 1, 2 * n + 2)), (0, n, 2 * n + 1, n + 1)])
                m.bx("Coupe", min(0, -s * .04), .1, -1.18, .05, 2.1, 2.36)
        m.bloc(0, -.1, .5, 4.7, 3.5, 12.8)
    # sciure sous la lame
    for x, y, r in ((.4, 3.4, 1.5), (3.8, 2.6, 1.3), (3.0, 5.6, 1.0)):
        m.tour("Coupe", [(r, 0), (r * .7, r * .3), (r * .25, r * .55), (.03, r * .6)], 9, x, y, .5, module=lambda a, t, z: 1 + .14 * math.sin(a * 3 + r * 9))
    # cour : grumes, piles de planches, billot
    m.grumes(-27.4, -17.6, 90, 13, 1.15, 3, 3), m.grumes(12.0, -20.0, 90, 9, .8, 3, 2)
    for k, (x, y, rz) in enumerate(((17.6, -13.6, 90), (17.4, -21.6, 84))):
        with m.a(x, y, 0, rz):
            for i in range(3):
                m.poutre("Wood", (-2.8 + i * 2.8, -1.4, .2), (-2.8 + i * 2.8, 1.4, .2), .4, .45)
            for j in range(4 if k else 5):
                for i in range(3):
                    m.bc("Coupe" if (i + j) % 3 else "WoodB", m.u(-.25, .25), -.95 + i * .95, .62 + j * .42, 7.4, .86, .3, g=.02)
                if j:
                    m.bc("Wood", 0, 0, .41 + j * .42, .3, 2.7, .12), m.bc("Wood", 2.8, 0, .41 + j * .42, .3, 2.7, .12)
            m.bloc(0, 0, 0, 2.6 if k == 0 else 2.2, 7.5, 2.9)
    m.table_souche(-8.6, -17.4, 0, 1.25, 2.3), m.bloc(-8.6, -17.4, 0, 2.3, 2, 2), m.hache(-8.4, -17.4, 2.35, 20, 28, 1.1)
    for i in range(7):
        a = m.u(0, TAU)
        with m.a(-8.6 + math.cos(a) * m.u(2.0, 3.6), -17.4 + math.sin(a) * m.u(2.0, 3.2), .28, m.u(0, 360)):
            m.hexa("Coupe", [(-.8, -.3, -.3), (.8, -.3, -.3), (.8, .3, -.3), (-.8, .3, -.3)], [(-.8, -.05, .3), (.8, -.05, .3), (.8, .05, .3), (-.8, .05, .3)])
    m.buches(-13.2, 15.4, 9, 4, 2.2, 0)
    for x in (-7.2, 7.2):
        with m.a(x, -12.6, 8.2):
            m.potence(1.6, 1.2)
    m.point("maelis_scie", -4.6, -4, .5), m.point("maelis_cour", -4.6, -18, 0), m.point("logis_seuil", -21, -11, 0), m.point("grumes", -22.4, -18, 0), m.point("fond_halle", -4, 9, .5)


@modele("scierie_maelis_interieur", "Logis du bûcheron (âtre de galets, table, deux lits dont un petit, fait et vide) et mur d'outils de la halle.",
        dict(SCIE, _pieces=H.INTERIEUR, **H.CLAIR), groupe="scierie_maelis", visitable=True, tri=15000, pieces=8, emprise=(62, 62))
def scierie_int(m):
    m.deforme = H.penche(16, 1.1, 26, .16, 5, portes=[(-21, -6), (-14, 4), (0, -12), (12, 0)])
    z = .56
    m.bx("Sol", LX0 + 1.1, LY0 + 1.1, .44, 12.7, 13.8, .1)
    for i in range(1, 9):
        m.bx("Wood", LX0 + 1.1, LY0 + 1.1 + i * 1.53, .5, 12.7, .05, .05)
    m.atre_bois(LX0 + 1.2, 2, z, 90, LH - .2, 5.2, 2.7)
    m.lit(-17.0, 6.0, z, 0, 6.8, 3.8, "FourB")                        # grand lit
    m.lit(-25.0, 6.7, z, 0, 4.2, 2.6, "FourC"), m.coffre(-21.8, 8.0, z, 0, (2.4, 1.2, 1.2))  # petit lit, fait
    m.bc("Cloth", -25.0, 5.2, z + 2.5, 1.2, .9, .22, 8), m.bc("Cloth", -25.0, 5.2, z + 2.7, .9, .8, .16, -6)
    m.table(-18.9, .4, 4.6, 2.6, 90, 3.0, z, treteau=False), m.tabouret(-20.7, 1.5, z), m.tabouret(-20.6, -.7, z, 1.5, .55)
    m.bougie(-18.9, 1.0, z + 3), m.miche(-18.4, -.2, z + 3, .5), m.bol(-19.6, -.8, z + 3), m.bol(-19.6, 1.6, z + 3), m.cruche(-18.3, 2.0, z + 3, .7)
    with m.a(-19.0, -1.3, z + 3.02):                                 # petit cerf taillé au couteau, copeaux
        m.loft("Coupe", [((0, -.35, .5), .1, .12), ((0, 0, .5), .14, .18), ((0, .35, .52), .12, .15), ((0, .5, .75), .06, .08), ((0, .62, .95), .08, .08), ((0, .8, .92), .04, .05)], 7)
        for a, b in ((-.08, -.3), (.08, -.3), (-.08, .3), (.08, .3)):
            m.poutre("Coupe", (a, b, 0), (a, b, .5), .07)
        m.bois_cerf(0, .58, 1.0, .16, 180, 0, 2)
    m.peau("FourG", -21.9, 4.2, z + .1, 2.0, 5.0, Matrix.Rotation(-math.pi / 2, 4, "X"), 20, 0, "FourN")
    with m.a(0, LY0 + 1.25, 0, 180):
        m.etagere(24.6, 0, 5.6, 3.0, 2, 1.7)
    m.armoire(-16.1, .4, z, -90, 3.4, 7.0, 1.7)
    for i, q in enumerate((-.4, .5)):                                # manteaux et bottes, une petite paire
        m.loft("Cuir" if i else "FourB", [((-15.6 + .1, -3.2 + q * 2, z + 6.4), .28, .3), ((-15.6, -3.2 + q * 2, z + 5.4), .55, .5), ((-15.6, -3.2 + q * 2, z + (2.8 if i else 4.0)), .6, .45)], 8, (1, 0, 0))
        m.poutre("Wood", (-15.2, -3.2 + q * 2, z + 6.6), (-15.9, -3.2 + q * 2, z + 6.8), .14)
        e = 1.0 if i else .62
        for s in (-.3, .3):
            m.loft("Cuir", [((-15.6, -3.2 + q * 2 + s * e, z + 1.5 * e), .24 * e, .24 * e), ((-15.6, -3.2 + q * 2 + s * e, z + .4 * e), .24 * e, .26 * e), ((-16.0, -3.2 + q * 2 + s * e, z + .2 * e), .2 * e, .18 * e), ((-16.3, -3.2 + q * 2 + s * e, z + .16 * e), .1 * e, .12 * e)], 7, (0, 1, 0))
    m.bloc(-15.7, -2.9, z, z + 6.9, 1.2, 3.6)
    m.pendus(-20.4, 6.2, LH - 1.0, 3.0, "jambon", 3), m.pendus(-23.6, -2.6, LH - 1.0, 2.0, "herbes", 2)
    with m.a(-20.4, -.6, LH - 1.0):
        m.tube("Trim", [(0, 0, .4), (0, 0, -.6)], .05, 4)
        with m.a(0, 0, -.6):
            m.lanterne_brume(1.0, 22, True)
    m.lampe_huile(-25.2, -2.4, LH - .9, 1.6, 18, .9), m.lampe_huile(-17.4, 3.4, LH - .9, 1.6, 16, .8)
    # halle : établi, mur d'outils, passe-partout, coins
    with m.a(0, 12.4):
        m.table(-7.6, -1.4, 9.0, 2.6, 0, 3.2, .5), m.bc("Trim", -10.6, -1.8, 3.95, .8, 1.2, .5), m.bc("Trim", -10.6, -2.6, 3.7, .7, .3, 1.0)
        m.bc("Wood", -7.6, -.1, 6.6, 9.6, .2, 3.6, g=.02), m.bloc(-7.6, -.1, 4.8, 8.4, 9.6, .5)
        for i in range(4):
            m.hache(-11.4 + i * 1.5, -.4, 5.2, 0, 78, .8)
        with m.a(-3.6, -.35, 7.2, 90):                               # passe-partout
            n = 12
            P = [(-2.2 + 4.4 * i / n, -.45 - (.18 if i % 2 else 0)) for i in range(n + 1)] + [(2.2, .3), (0, .5), (-2.2, .3)]
            m.ajoute("Etain", [(x, a, b) for x in (-.05, .05) for a, b in P], [tuple(range(len(P))), tuple(range(len(P), 2 * len(P)))[::-1]] + [(i, i + len(P), (i + 1) % len(P) + len(P), (i + 1) % len(P)) for i in range(len(P))])
            for s in (-1, 1):
                m.poutre("Coupe", (0, s * 2.3, -.9), (0, s * 2.3, .7), .22)
        m.tonneau(-1.6, -1.3, .5, 1.0, 2.6), m.seau(.4, -1.5, .5), m.bloc(.4, -1.5, .5, 1.6, 1.2, 1.2)
        for i in range(3):
            with m.a(-8.4 + i * .8, -1.2, 3.55, 20 * i):
                m.hexa("Trim", [(-.5, -.25, -.14), (.5, -.25, -.02), (.5, .25, -.02), (-.5, .25, -.14)], [(-.5, -.25, .14), (.5, -.25, .02), (.5, .25, .02), (-.5, .25, .14)])
    m.lampe_huile(-8.4, 10.6, SH - .5, 1.8, 24, 1.3), m.lampe_huile(5.6, 7.0, SH - .5, 1.8, 22, 1.0)
    m.poteau(-6.5, 5.0, .5, SH - .6, .9, "Rondin", socle=False)
    with m.a(-6.5, 4.5, 8.0):
        m.potence(1.4, 1.1)
    m.sac(-11.6, -8.2, .5, 1.1), m.sac(-10.2, -8.8, .5, .9)
    m.lumiere(-24.6, 2, 3.6, 24, 1.8, H.ORANGE), m.lumiere(-19, 6.5, 8, 18, 1.0, H.ORANGE), m.lumiere(-5, 3, 9, 24, .8, H.ORANGE)
    m.point("maelis_logis", -22.8, .2, z), m.point("petit_lit", -22.4, 5.8, z), m.point("etabli", -7, 8.6, .5), m.point("entree", -21, -3.6, z)


# ================================================================================================= 2. le pavillon de chasse
CHASSE = dict(_mousse=.36, _pieces=H.PEAUX, Trim=((66, 66, 66), "Metal"), Or=((176, 146, 84), "Metal"), Cuivre=((168, 98, 62), "Metal"), _matieres=dict(Metal=("Metal", "metal_martele")))
P = H.PONT
CX0, CX1, CY0, CY1, CH = -17, 17, -8, 12, 17.4                    # salle ; CH = haut des murs
CPROF = [(-11.2, 15.0), (-9.2, 17.6), (-4.2, 28.0), (2, 42.6)]
CPORTE = (17.4, 22.6, P, P + 8.9)                                  # repère du mur S (x = 0 à CX0)
CXP = 3.0                                                          # axe du porche


def _chasse_def(m):
    m.deforme = H.penche(20, 1.3, 24, .14, 31, portes=[(CXP, CY0)])


@modele("pavillon_chasse", "Grande salle des chasseurs sur pilotis et pierre moussue : porche à deux troncs croisés et grand massacre, tour-souche à flèche ronde, "
        "énorme cheminée, tableau des contrats, terrasse aux peaux tendues. Salle meublée dans pavillon_chasse_interieur.",
        CHASSE, visitable=True, interieur="pavillon_chasse_interieur", metier="chasseurs, contrats", sol=(-27, 17, -8, 12), **GRAND)
def pavillon(m):
    _chasse_def(m)
    F = ztoit(CPROF)
    A = (CX0, CX1, CY0, CY1)
    # socle de pierre sous la salle, pilotis et terrasse devant et à l'est
    m.fondation(CX0 + .6, CX1 - .6, CY0 + .6, CY1 - .6, P - 1.1, .3)
    for c in "SENO":
        with cote(m, c, CX0 + .3, CX1 - .3, CY0 + .3, CY1 - .3) as L:
            m.soubassement(0, L, 2.6, .8)
            for _ in range(int(L / 3)):
                m.pierre("Stone", (m.u(1, L - 1), -.1, m.u(2.6, 4.4)), (m.u(1.4, 2.6), .7, m.u(.8, 1.3)), g=.07)
    m.tablier(CX0 - .4, CX1 + .4, CY0 - .4, CY1 + .4, P, "Y", 1.5, solives=True, col=False), m.bloc(0, 2, P - 1.2, P, CX1 - CX0 + .8, CY1 - CY0 + .8)
    m.tablier(-12, 25, -17.4, CY0 - .45, P, "Y", 1.35), m.tablier(CX1 + .45, 25, CY0 - .4, 9, P, "X", 1.35)
    m.pilotis([(-11, -16.4), (-3.6, -16.4), (9.6, -16.4), (17, -16.4), (24, -16.4), (24, -8), (24, 0), (24, 8)], P - .7, .62, croix=[(3, 4), (5, 6), (6, 7)])
    # grand escalier
    m.montee((CXP, -26.4, 0), (CXP, -17.4, P), 8.4)
    m.rambarde((-11.8, -17.0, P), (CXP - 4.4, -17.0, P)), m.rambarde((CXP + 4.4, -17.0, P), (24.6, -17.0, P)), m.rambarde((-11.7, -16.8, P), (-11.7, -8.6, P), poteaux=(False, True))
    m.rambarde((24.7, -17, P), (24.7, -1.4, P), poteaux=(False, True)), m.rambarde((24.7, 5.4, P), (24.7, 8.6, P)), m.rambarde((24.6, 8.7, P), (17.6, 8.7, P), poteaux=(False, True))
    m.raccord(25, 2, P, 0)
    # murs de rondins
    f = [(3.4, 7.4, P + 3.2, P + 7.6), (10.8, 14.4, P + 3.2, P + 7.6), (26, 30, P + 3.2, P + 7.6)]
    with cote(m, "S", *A) as L:
        m.rondins(0, L, P, CH + 2.1, 1.3, [CPORTE] + f, .7, 1.2)
        m.porte(*CPORTE, 1.3, "Accent", style="losange", lanterne=False, seuil=False)
        for q in f:
            m.fenetre_bois(*q, 1.3, carreaux=(3, 3), dedans=True)
    with cote(m, "N", *A) as L:
        g = [(4, 8, P + 3.2, P + 7.6), (25, 29, P + 3.2, P + 7.6)]
        m.rondins(0, L, P, CH + 2.1, 1.3, g, .7, 1.2)
        for q in g:
            m.fenetre_bois(*q, 1.3, carreaux=(3, 3), dedans=True)
    for c in "EO":
        with cote(m, c, *A) as L:
            g = [(8.0, 12.0, P + 3.2, P + 7.6)] if c == "E" else []
            m.rondins(0, L, P, CH, 1.3, g, .7, 1.2, decal=True)
            m.planches(.3, L - .3, CH + .2, lambda x: F(CY0 + x if c == "E" else CY1 - x) - .15, .8, [], 1.5, pas_col=5)
            for q in g:
                m.fenetre_bois(*q, 1.3, carreaux=(3, 3), dedans=True)
            if c == "E":
                m.fenetre(L / 2 - 1.6, L / 2 + 1.6, CH + 5, CH + 9.6, volets=None, applique=True, carreaux=(3, 4))
                for z, w in ((CH + 3.4, 7.6), (CH + 11.6, 4.8)):
                    m.rond("Rondin", (L / 2 - w, -.25, z), (L / 2 + w, -.25, z), .42, .38, 8)
                m.tete_cerf(L / 2, -.1, CH + 14.2, 1.5, 0, "FourB", 5)
    # grand toit
    m.grand_toit(CX0 - 1.6, CX1 + 3.0, CPROF, rang=1.9, larg=1.5)
    # porche : deux troncs croisés, pignon de planches, massacre géant
    yp, zp = -15.6, 31.4
    m.penetration(CXP, yp, 7.4, 15.4, zp, ytoit(CPROF), .9, 1.6, rang=1.9, larg=1.5, ep=.3, autre=.3)
    for s in (-1, 1):
        m.fut("Ecorce", [(CXP + s * 8.0, yp + s * .3, P - .2), (CXP + s * 6.9, yp + s * .3, 11), (CXP + s * 3.4, yp + s * .3, 21), (CXP - s * 1.6, yp + s * .3, 34.6)], [1.15, .98, .8, .42], 12, 5, .08, 5, .5, 2.2, fin="cassee", dents=1.4)
        m.rond("Rondin", (CXP + s * 6.6, yp + .2, 14.2), (CXP + s * 6.6, CY0 + .4, 14.2), .55, .5, 9)
        m.rond("Wood", (CXP + s * 6.7, yp + 4.4, P), (CXP + s * 6.6, yp + 4.4, 14.4), .42, .38, 8), m.bloc(CXP + s * 6.7, yp + 4.4, P, 14, .8, .8)
    m.rond("Rondin", (CXP - 7.4, yp + .2, 15.3), (CXP + 7.4, yp + .2, 15.3), .62, .58, 10), m.bloc(CXP, yp + .2, 14.8, 15.9, 12, 1.1)
    pg = lambda x: 15.4 + (zp - 15.4) * (1 - abs(x - CXP) / 7.4) - .2
    m.planches(CXP - 5.0, CXP + 5.0, 18.6, pg, .5, [], 1.3, y=yp + .5, col=False), m.bloc(CXP, yp + .7, 18.6, 24.6, 7, .6)
    m.rond("Rondin", (CXP - 5.3, yp + .4, 18.6), (CXP + 5.3, yp + .4, 18.6), .5, .45, 9)
    m.tete_cerf(CXP, yp + .35, 21.8, 2.3, 0, "FourB", 5)
    with m.a(CXP, yp + 1.4, 14.7):
        m.tube("Trim", [(0, 0, .6), (0, 0, 0)], .06, 4), m.lanterne_brume(1.5, 26, True)
    # tour-souche
    tx, ty = -21.4, 5.0
    m.fut("Ecorce", [(tx, ty, -2.6), (tx, ty, 1.5), (tx, ty, 7), (tx + .1, ty, 14), (tx, ty, 21.4)], [6.4, 6.1, 5.4, 5.1, 5.3], 26, 11, .07, 8, .55, 4.4)
    m.toit_conique(tx, ty, [(7.2, 18.8), (5.6, 21.6), (3.0, 29.6), (.05, 40.6)], n=12, rang=1.9, larg=1.6)
    m.croix_faitage(tx, ty, 40.8, 1.0, 20, 3)
    for a, z0, k in ((200, 14.4, 1.0), (268, 9.6, 1.15), (300, 15.2, .9), (150, 10.6, 1.0)):
        r = 5.55
        with m.a(tx + r * math.cos(math.radians(a)), ty + r * math.sin(math.radians(a)), 0, a + 90, None):
            m.fenetre_bois(-1.1 * k, 1.1 * k, z0, z0 + 3.4 * k, 1.0, volets=None, carreaux=(2, 3), applique=True)
    for i, a in enumerate((170, 215, 250, 285)):
        m.racine((tx + 5.6 * math.cos(math.radians(a)), ty + 5.6 * math.sin(math.radians(a)), 1.4), a, m.u(4, 6.5), 1.0)
    m.champignons(tx - 1.6, ty - 5.8, 4.4, -16, 4, 1.7), m.champignons(tx + 2.4, ty - 5.4, 6.0, 24, 3, 1.3)
    # cheminée géante au nord
    for z0, z1, w, d in ((-3, 14, 9.6, 4.4), (14, 18, 7.6, 4.2)):
        m.bc("Stone", -3, CY1 + 1.8, (z0 + z1) / 2, w, d, z1 - z0, g=.1), m.bloc(-3, CY1 + 1.8, z0, z1, w, d)
        for _ in range(int((z1 - max(z0, 0)) * w / 5)):
            m.pierre("Stone", (-3 + m.u(-w / 2 + .8, w / 2 - .8), CY1 + 1.8 + d / 2, m.u(max(z0, 0) + .5, z1 - .4)), (m.u(1.2, 2.3), .7, m.u(.8, 1.3)))
    m.cheminee(-3, CY1 + 1.6, 18, 44.5, 5.0, 3.8, 0)
    for a in (-1.7, 0, 1.7):
        for b in (-1.2, 1.2):
            m.bc("Stone", -3 + a, CY1 + 1.6 + b, 45.6, .7, .7, 1.4, g=.05)
    m.pierre("StoneB", (-3, CY1 + 1.6, 46.6), (6.2, 4.8, .8), g=.04)
    # tableau des contrats
    with m.a(-7.6, CY0 - 1.5, P):
        for s in (-1, 1):
            m.rond("Rondin", (s * 3.0, 0, 0), (s * 2.9, 0, 7.6), .3, .26, 8)
        m.bc("Wood", 0, .1, 4.3, 5.6, .3, 4.2, g=.02), m.bloc(0, .1, 0, 7, 6.4, .7)
        for s in (-1, 1):
            m.versant(*(((-3.7, -1.3, 6.9), (3.7, -1.3, 6.9), (3.7, .1, 8.7), (-3.7, .1, 8.7)) if s < 0 else ((3.7, 1.5, 6.9), (-3.7, 1.5, 6.9), (-3.7, .1, 8.7), (3.7, .1, 8.7))), 1.1, 1.2, .2, col=False)
        for i in range(9):
            x, z = -2.1 + (i % 4) * 1.35 + m.u(-.15, .15), 5.4 - (i // 4) * 1.35 + m.u(-.15, .15)
            with m.a(x, -.1, z, 0, Matrix.Rotation(m.u(-.14, .14), 4, "Y")):
                w, h = m.u(.45, .55), m.u(.5, .62)
                m.toile("Papier", [(-w, -.02, h), (-w, -.02, -h * .5), (-w * .96, -.14, -h), (w, -.02, h), (w, -.03, -h * .5), (w * .96, -.18, -h)], [(0, 1, 4, 3), (1, 2, 5, 4)], .05)
                m.bc("AccentB" if i % 3 == 0 else "Trim", 0, -.1, h * .8, .16, .12, .16)
        m.bois_cerf(0, -.2, 8.6, .8, 0, 0, 3)
    # terrasse : peaux tendues, table à dépecer, banc
    m.peau_tendue("FourB", 21.0, 4.8, P, 3.4, 5.4, 180, 0, "FourN"), m.peau_tendue("Peau", 18.5, -4.6, P, 3.0, 5.0, 90, 0), m.peau_tendue("FourG", 22.4, -13.6, P, 2.8, 4.6, 60, 0, "FourN")
    for q in ((21, 4.8, 180, 4), (18.5, -4.6, 90, 3.6), (22.4, -13.6, 60, 3.4)):
        m.bloc(q[0], q[1], P, P + 5.6, q[3], .6, q[2])
    m.banc(13.6, -9.5, 5.0, 0, True, P), m.table_souche(17.6, -9.9, P, 1.2, 2.4), m.chope(17.2, -10.1, P + 2.45), m.chope(18.0, -9.6, P + 2.45)
    m.tonneau(23.2, 7.3, P, 1.1, 2.9), m.tonneau(20.8, 7.5, P, 1.0, 2.6)
    for x in (-13.6, 15.4):
        with m.a(x, CY0 - .1, P + 7.6):
            m.potence(1.5, 1.15)
    for s in (-1, 1):
        with m.a(CXP + s * 4.6, -26.2, 0):
            m.rond("Rondin", (0, 0, -2.5), (0, 0, 7.4), .4, .34, 9), m.bloc(0, 0, 0, 7.4, .8, .8), m.bois_cerf(0, 0, 7.3, .8, 0, 0, 3)
            with m.a(0, -.3, 6.6):
                m.potence(1.1, 1.1)
    for x, y in ((-9, -14), (20, -4)):       # sous la terrasse : bûches et cages
        m.grumes(x, y + 1.5, 0, 5, .5, 3, 2)
    m.point("redan_contrats", -7.6, -11.4, P), m.point("porche", CXP, -13, P), m.point("terrasse_peaux", 21.6, -4.6, P), m.point("banc", 13.6, -11, P), m.point("escalier_bas", CXP, -28.4, 0)


def lustre_bois(m, x, y, z, r=2.4, h=3.0):
    """Lustre de bois de cerf : couronne, bougies, une lanterne à brume au centre."""
    with m.a(x, y, z):
        m.anneau("Wood", (0, 0, 0), r * .55, .14, 12, 5)
        for i in range(6):
            a = 60 * i
            with m.a(0, 0, 0, a):
                D.tube(m, "Os", [(r * .4, 0, -.1), (r * .8, .1, -.3), (r * 1.1, 0, .2), (r * 1.15, -.1, .9)], lambda t: .13 * (1 - .65 * t), 5, m.T)
                D.tube(m, "Os", [(r * .8, .1, -.3), (r * .95, .5, .1), (r * .9, .75, .6)], lambda t: .09 * (1 - .7 * t), 4, m.T)
                if i % 2:
                    m.tour("Cire", [(.12, 0), (.12, .5), (.04, .54)], 6, r * .62, 0, .1), m.flamme(r * .62, 0, .62, .3)
                m.poutre("Trim", (r * .52, 0, .1), (0, 0, h), .05)
        with m.a(0, 0, .4):
            m.lanterne_brume(1.3, 30)
        m.bloc(0, 0, -2.2, .9, 2.6, 2.6)                 # à portée de saut depuis une table


@modele("pavillon_chasse_interieur", "Salle des chasseurs : âtre géant, deux longues tables, trophées, lustres de bois de cerf, râtelier d'arcs, comptoir des contrats, peaux au sol.",
        dict(CHASSE, _pieces=H.INTERIEUR, **H.CLAIR), groupe="pavillon_chasse", visitable=True, tri=15000, pieces=8, emprise=(62, 62))
def pavillon_int(m):
    _chasse_def(m)
    z = P + .08
    m.bx("Sol", CX0 + 1.3, CY0 + 1.3, P - .06, 31.4, 17.4, .12)
    for i in range(1, 12):
        m.bx("Wood", CX0 + 1.3, CY0 + 1.3 + i * 1.45, P, 31.4, .05, .11)
    m.atre_bois(-3, CY1 - 1.3, z, 0, 31, 9.4, 3.8, marmite=False, rang=1.6, n=6)
    yb = CY1 - 1.3 - 3.8 * .5                                     # potence de fer, crémaillère et chaudron noirci
    m.poutre("Trim", (-7.0, yb, z + 5.0), (1.0, yb, z + 5.0), .16)
    m.chaudron(-3, yb, z + 2.75, 1.0, z + 5.1)
    # fermes de troncs
    G = ztoit(CPROF)
    for x in (-9.6, 7.4):
        m.rond("Rondin", (x, CY0 + 1, CH - .4), (x, CY1 - 1, CH - .4), .62, .56, 10), m.bloc(x, 2, CH - 1, CH + .3, 1.2, 18)
        m.rond("Rondin", (x, 2, CH), (x, 2, G(2) - .8), .45, .4, 8)
        for s in (-1, 1):
            for a, b in ((8.6, 5.6), (5.6, 0.2)):
                m.rond("Rondin", (x, 2 + s * a, G(2 + s * a) - .75), (x, 2 + s * b, G(2 + s * b) - .8), .42, .4, 8, None)
            m.rond("Wood", (x, 2 + s * .3, CH + 5), (x, 2 + s * 4.4, G(2 + s * 4.4) - 1.1), .28, .25, 7, None)
            m.poutre("Wood", (x, 2 + s * 8.8, CH - 4.2), (x, 2 + s * 5.6, CH - .8), .5, .6, arc=-.4)
    m.rond("Rondin", (CX0 + 1, 2, G(2) - .9), (CX1 - 1, 2, G(2) - .9), .5, .5, 9)
    # tables et bancs
    for y, lg, xc in ((-2.6, 10.5, -8.0), (2.2, 8.0, 9.4)):
        m.table(xc, y, lg, 3.0, 0, 3.2, z, treteau=False), m.banc(xc, y + 2.3, lg - 1.5, 0, z=z), m.banc(xc, y - 2.3, lg - 1.5, 180, z=z)
        for i in range(int(lg / 2)):
            x = xc - lg / 2 + 1.2 + i * 2
            m.chope(x, y - .8, z + 3.2, 1.15) if i % 2 else m.bol(x, y + .8, z + 3.2, .42)
        m.bougie(xc + 1.0, y + .1, z + 3.2, .7), m.miche(xc - 1.4, y, z + 3.2, .65), m.cruche(xc + 2.6, y + .4, z + 3.2, .85)
    # comptoir des contrats, à l'est
    with m.a(14.0, -4.6, z, 90):
        m.bc("WoodB", 0, 0, 1.6, 6.0, 1.5, 3.2, g=.02), m.bc("Wood", 0, 0, 3.35, 6.6, 2.0, .3, g=.02), m.bloc(0, 0, 0, 3.5, 6.5, 1.9)
        for i in range(4):
            m.poutre("Wood", (-2.4 + i * 1.6, -.82, .2), (-2.4 + i * 1.6, -.82, 3.1), .3, .16)
        m.bc("Papier", -.6, -.2, 3.54, 1.3, 1.0, .06, 12), m.bc("Papier", .9, .1, 3.54, 1.0, .8, .06, -20), m.bougie(-2.4, .2, 3.5, .5), m.tour("Trim", [(.2, 0), (.24, .3), (.1, .4)], 7, 1.9, -.2, 3.5)
        m.poutre("FourC", (1.95, -.2, 3.8), (2.4, .0, 4.7), .05, .14)
    # râtelier d'arcs et d'épieux au mur ouest
    with m.a(CX0 + 1.35, -1.0, z, 90 + 180):
        m.bc("Wood", 0, .1, 3.0, 8.4, .25, .5), m.bc("Wood", 0, .1, 6.0, 8.4, .25, .5), m.bloc(0, -.3, 0, 7.4, 8.4, 1.0)
        for i in range(4):
            x = -3.4 + i * 1.5
            D.tube(m, "Coupe", [(x, -.35, 1.0), (x + .1, -.75, 2.4), (x, -.55, 4.2), (x + .1, -.75, 6.0), (x, -.35, 7.4)], lambda t: .11 * (1 - 1.1 * abs(t - .5)), 5, m.T)
            m.tube("Cloth", [(x, -.35, 1.05), (x, -.33, 7.35)], .025, 3)
        for i in range(3):
            x = 2.5 + i * .65
            m.rond("Wood", (x, -.6, 0), (x, -.25, 7.2), .1, .09, 6, None), m.tour("Etain", [(.12, 0), (.24, .35), (.02, 1.3)], 4, x, -.24, 7.1)
    m.tonneau(CX0 + 2.6, -5.2, z, 1.0, 2.7)
    for i in range(5):                                             # carquois et flèches dans le tonneau
        a = m.u(0, TAU)
        m.poutre("Coupe", (CX0 + 2.6 + .3 * math.cos(a), -5.2 + .3 * math.sin(a), z + 2), (CX0 + 2.6 + .7 * math.cos(a), -5.2 + .7 * math.sin(a), z + 5.0), .08), m.poutre("FourC", (CX0 + 2.6 + .6 * math.cos(a), -5.2 + .6 * math.sin(a), z + 4.4), (CX0 + 2.6 + .7 * math.cos(a), -5.2 + .7 * math.sin(a), z + 5.0), .03, .3)
    # trophées
    for x, y, rz, e, p in ((-13.6, CY1 - 1.35, 0, 1.25, "FourB"), (6.6, CY1 - 1.35, 0, 1.4, "FourG"), (13.0, CY1 - 1.35, 0, 1.1, "FourR"), (CX1 - 1.35, 4.6, 90 + 180, 1.2, "FourB")):
        m.tete_cerf(x, y, z + 9.2, e, -90 if rz else 0, p, 5)
    m.bois_cerf(-3, CY1 - 5.5, z + 8.4, 1.8, 0, 14, 5)
    # peaux au sol, fauteuils d'âtre
    R = Matrix.Rotation(-math.pi / 2, 4, "X")
    m.peau("FourB", -3, 4.2, z + .12, 3.0, 7.0, R, 8, 0, "FourN"), m.peau("FourC", CXP, -4.6, z + .12, 2.2, 5.0, R, 90, 0, "FourG"), m.peau("FourG", 8.8, 7.6, z + .12, 2.2, 5.2, R, 70, 0)
    m.fauteuil(-8.4, 5.4, z, -140 + 180, "FourB")
    lustre_bois(m, -9.6, 2, CH - 3.2, 2.3, 2.6), lustre_bois(m, 7.4, 2, CH - 3.2, 2.3, 2.6)
    m.coffre(12.2, 8.8, z, 0, (3.4, 2.0, 2.0)), m.sac(8.8, 9.2, z, 1.0), m.panier(6.6, 9.0, z, "Pain", 1.2), m.bloc(6.6, 9.0, z, z + 1.0, 1.7, 1.7)
    m.lumiere(-3, 5.6, z + 3, 32, 2.0, H.ORANGE), m.lumiere(9, -3, z + 7, 24, 1.0, H.ORANGE), m.lumiere(-11, -3, z + 7, 24, 1.0, H.ORANGE)
    m.point("contrats_comptoir", 11.4, -4.6, z), m.point("atre", -3, 4.4, z), m.point("table_ouest", -8, -6.0 + 7.4, z), m.point("table_est", 3.6, 2.2, z), m.point("ratelier", -12.8, 6.6, z)
