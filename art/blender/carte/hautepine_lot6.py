"""Lot 6 de Hautépine : les trois maisons de priorité 3, la tribune de la Grande Chasse, le kit de passerelles et la palissade longue.
Production : sh tools/blender/file4.sh art/blender/carte/hautepine.py -- --modules hautepine_lot1,hautepine_lot2,hautepine_lot3,hautepine_lot4,hautepine_lot5,hautepine_lot6 --lot 6"""
import math

import hautepine_outils as H
import hautepine_planches as PL
from hautepine_lot3 import BASE, MAISON, bas_fen, murs, pignon, porte_centre, toit_y
from hautepine_lot5 import auvent_porte, jardiniere, lanterne
from hautepine_outils import D, TAU, Matrix, Vector, cote

MODELES, modele = H.catalogue()
P6 = H.PONT


# ================================================================================================= 1. maison de la conteuse
@modele("hautepine_maison_conteuse", "Presque ronde, huit pans de rondins sous un grand toit en cloche, lanterneau du foyer central, banc tout autour pour les veillées.",
        dict(BASE, _mousse=.45, Accent=(110, 66, 58), AccentB=(84, 108, 86)), emprise=(30.6, 30.6), **MAISON)
def conteuse(m):
    AP, HM = 10.4, 14.2
    L = 2 * AP * math.tan(math.pi / 8)
    m.tour("Stone", [(AP + 1.4, -3), (AP + 1.1, .5), (.02, .52)], 8, m=Matrix.Rotation(math.pi / 8, 4, "Z"))
    m.bloc(0, 0, -3, .5, 2 * AP, L + 1.5), m.bloc(0, 0, -3, .5, L + 1.5, 2 * AP), m.bloc(0, 0, -3, .5, 2 * AP, L + 1.5, 45), m.bloc(0, 0, -3, .5, L + 1.5, 2 * AP, 45)
    for i in range(8):
        a = 270 + 45 * i
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        with m.a(AP * c, AP * s, 0, a + 90):
            porte = porte_centre(0, .5) if i == 0 else None
            fen = bas_fen(0, 3.0, 4.6, 3.6) if i in (1, 7, 2, 6, 4) else None
            ouv = [o for o in (porte, fen) if o]
            m.rondins(-L / 2, L / 2, .5, HM, 1.1, ouv, .6, .55, decal=i % 2 == 1)
            if porte:
                m.porte(*porte, 1.1, "Accent", style="losange", dedans=False, seuil=False, lanterne=False)
            else:
                m.soubassement(-L / 2, L / 2, 1.3, .35)
                for x in (-L / 2 + .7, L / 2 - .7):                    # le banc, sur trois souches
                    m.rond("Ecorce", (x, -2.0, -.6), (x, -2.0, 1.35), .5, .46, 8)
                m.bx("WoodB", -L / 2 - .5, -2.75, 1.35, L + 1.0, 1.5, .4, .05), m.bloc(0, -2.0, 0, 1.75, L + .8, 1.5)
            if fen:
                m.fenetre_bois(*fen, 1.1, carreaux=(2, 2), volets="Accent")
    m.toit_conique(0, 0, [(14.6, 11.4), (11.8, 13.6), (7.2, 20.6), (2.4, 28.0)], 0, 16, rang=1.9, larg=1.7)
    for k in range(8):
        a = TAU * (k + .5) / 8
        c, s = math.cos(a), math.sin(a)
        m.poutre("Wood", (10.9 * c, 10.9 * s, 10.2), (13.6 * c, 13.6 * s, 12.2), .45, .5)
        m.rond("Wood", (2.3 * c, 2.3 * s, 27.0), (2.3 * c, 2.3 * s, 31.2), .24, .22, 6)
    m.tour("Charbon", [(2.2, 26.8), (1.9, 28.4), (.02, 28.6)], 8)
    m.toit_conique(0, 0, [(3.9, 30.6), (2.6, 32.0), (.15, 35.6)], 0, 10, col=False, rang=1.3, larg=1.1)
    m.tour("Wood", [(3.7, 30.5), (3.7, 30.75)], 10)
    m.bois_cerf(0, 0, 35.2, .8, 0, 0, 3)
    auvent_porte(m, -AP - .1, 10.4, 4.6, 3.6)
    for s, cle in ((-1, "AccentB"), (1, "Accent")):                    # rubans des veillées à l'auvent
        x = s * 4.2
        for k in range(3):
            m.toile(("AccentB", "Cloth", "AccentB")[k], [(x + s * k * .25, -13.9, 10.2), (x + s * k * .25 + .22, -13.9, 10.2), (x + s * k * .25 + .3, -14.0, 7.4 + k * .5), (x + s * k * .25 + .08, -14.0, 7.4 + k * .5)], [(0, 1, 2, 3)], .06)
        lanterne(m, s * 6.8, -13.0, 10.6, .75, 14)
        m.poutre("Wood", (s * 5.6, -11.2, 10.2), (s * 6.8, -13.0, 10.8), .28)
    m.table_souche(-8.6, -11.6, 0, .9, 1.6), m.bougie(-8.6, -11.6, 1.6, .6)
    m.coussin(8.8, -11.4, 0, .9, "Paille", .6), m.coussin(10.6, -9.6, 0, .9, "AccentB", .6)
    m.point("seuil", 0, -13.0, 0), m.point("veillee", 0, -14.5, 0), m.point("fumee", 0, 0, 29.4)


# ================================================================================================= 2. maison aux trois toits
def _corps(m, x0, x1, y0, y1, z1, faite, cotes, fen, portes=None, bas=None, planches=None):
    """planches = hauteur au-dessus de laquelle les murs sont de planches (l'étage), et les fenêtres avec."""
    A = (x0, x1, y0, y1)
    q0, h = -(x0 + x1) / 2, (x1 - x0) / 2
    av = [(q0 - h - 1.5, z1 - 2.1), (q0 - h * .55, z1 + (faite - z1) * .36), (q0, faite)]
    F = L3_profil(av)
    for c in cotes:
        z0, f = (bas or {}).get(c, .5), (fen or {}).get(c, [])
        zm = planches if planches else z1
        if z0 < zm:
            murs(m, A, z0, zm, portes, {c: [q for q in f if q[3] <= zm]}, cotes=c, lanterne=False, style="planches", pierre=True, socle=c not in (bas or {}))
        if zm < z1:
            haut = [q for q in f if q[3] > zm]
            with cote(m, c, *A) as L:
                m.planches(.1, L - .1, max(zm, z0), z1, .6, haut, 2.3, couvre=False)
                for q in haut:
                    m.fenetre_bois(*q, .6, carreaux=(2, 2))
                m.rond("Rondin", (-.7, -.2, max(zm, z0)), (L + .7, -.2, max(zm, z0)), .5, .46, 8)
                for x in (0, L):
                    m.poutre("Wood", (x, -.1, max(zm, z0)), (x, -.1, z1), .7, .7, g=.04)
    g = [(h - 1.5, h + 1.5, z1 + 2.0, z1 + 5.6)]
    for c in "SN":
        sens = (lambda x: -(x0 + x)) if c == "S" else (lambda x: -(x1 - x))
        pignon(m, c, A, z1, F, sens, g, couvre=c == "S")
    toit_y(m, y0 - 2.0, y1 + 1.6, av, rang=2.6, larg=2.3)


@modele("hautepine_maison_trois_toits", "Trois logis à pignon qui montent en escalier autour d'une grosse cheminée de pierre.",
        dict(BASE, Accent=(84, 96, 104), Fleur=(150, 160, 226)), emprise=(44.6, 34.6), **dict(MAISON, tri=25000))
def trois_toits(m):
    m.fondation(-19.4, -7, -8, 8, .5, .4), m.fondation(-7, 6, -10.4, 10, .5, .4), m.fondation(6, 18.6, -6.4, 12, .5, .4)
    _corps(m, -19.4, -7, -8, 8, 10.6, 21.0, "SNO", {"S": [bas_fen(6.2, 3.2)], "O": [bas_fen(8, 3)], "N": [bas_fen(6, 3)]})
    _corps(m, -7, 6, -10.4, 10, 15.4, 29.6, "SNEO", {"S": [bas_fen(2.0, 2.0, 5.0, 3.4)], "N": [bas_fen(6.5, 3.4)]}, {"S": [porte_centre(8.6, .5)]}, {"O": 10.0, "E": 10.0})
    _corps(m, 6, 18.6, -6.4, 12, 19.0, 33.4, "SNEO", {"S": [bas_fen(6.3, 3.6), bas_fen(6.3, 3.2, 13.0)], "E": [bas_fen(5, 3), bas_fen(12, 3, 12.4)], "N": [bas_fen(6, 3, 12)]}, bas={"O": 15.0}, planches=12.0)
    # la grosse cheminée, autour de laquelle tout monte
    m.cheminee(6.0, 4.0, 14, 39.4, 3.8, 3.8, 3)
    for i in range(14):
        a = m.u(0, TAU)
        m.pierre("Stone", (6.0 + 1.9 * math.cos(a), 4.0 + 1.9 * math.sin(a), m.u(28, 37)), (1.1, 1.1, .8), m.u(0, 90), .08)
    auvent_porte(m, -10.5, 10.8, 4.2, 3.0)
    m.bx("StoneB", -3.8, -13.0, -.5, 7.0, 2.4, 1.0, .05), m.bloc(-.3, -11.8, -.5, .5, 7.0, 2.4)
    jardiniere(m, -13.2, -9.2, 0, 4.4), jardiniere(m, 12.3, -7.6, 0, 4.4)
    m.banc(-16.6, -10.2, 4.6), m.tonneau(20.2, -3.0, 0, .95, 2.6), m.buches(12.3, 13.4, 9, 3.4, 1.6, 0), m.buches(-20.6, 1.0, 8, 3.0, 1.4, 90)
    lanterne(m, -5.6, -13.0, 11.0, .8), m.poutre("Wood", (-5.6, -10.4, 11.0), (-5.6, -13.2, 11.2), .3)
    m.point("seuil", -1.3, -13.8, 0)


def L3_profil(av):
    from hautepine_lot3 import profil_z
    return profil_z(av)


# ================================================================================================= 3. maison du veilleur
@modele("hautepine_maison_veilleur", "Tour-logis du guetteur : trois étages qui s'amincissent, galerie de guet, toit en pointe et grande lanterne verte au sommet.",
        dict(BASE, Accent=(66, 88, 70)), emprise=(24.6, 24.6), **MAISON)
def veilleur(m):
    B = (-8.4, 8.4, -8.4, 8.4)
    C = (-6.8, 6.8, -6.8, 6.8)
    m.fondation(*B, .5, .45)
    murs(m, B, .5, 14.0, {"S": [porte_centre(8.4, .5)]}, {"E": [bas_fen(8.4, 3)], "O": [bas_fen(8.4, 3)], "N": [bas_fen(8.4, 3)]}, lanterne=False, style="planches")
    for x, y, rz in ((0, -8.6, 0), (8.6, 0, 90), (0, 8.6, 180), (-8.6, 0, 270)):    # larmier de bardeaux entre pied et fût
        with m.a(0, 0, 0, rz):
            m.versant((-10.2, -10.4, 13.2), (10.2, -10.4, 13.2), (6.9, -6.8, 16.6), (-6.9, -6.8, 16.6), 1.5, 1.4, .28, autre=.35, col=False)
    m.bloc(0, 0, 13.6, 15.6, 17.4, 17.4)
    murs(m, C, 14.0, 30.0, None, {"S": [bas_fen(6.8, 3, 18.4, 4.2)], "E": [bas_fen(6.8, 3, 22)], "O": [bas_fen(6.8, 3, 18.4)], "N": [bas_fen(6.8, 3, 22)]}, socle=False, lanterne=False)
    for c in "SENO":                                                    # dernier étage en planches, sous la galerie
        with cote(m, c, -6.2, 6.2, -6.2, 6.2) as Lc:
            m.planches(0, Lc, 30.0, 39.6, .6, [(4.9, 7.5, 33.0, 36.4)], 1.35)
            m.fenetre_bois(4.9, 7.5, 33.0, 36.4, .6, volets=None)
            for x in (0, Lc):
                m.poutre("Wood", (x, -.1, 29.6), (x, -.1, 39.6), .7, .7, g=.04)
            m.rond("Rondin", (-.8, -.2, 30.2), (Lc + .8, -.2, 30.2), .48, .44, 8)
    for x in (-5.6, 0, 5.6):                                            # corbeaux et plancher de guet
        for s in (-1, 1):
            m.poutre("Wood", (x, s * 6.0, 35.4), (x, s * 9.4, 39.0), .45, .55)
            m.poutre("Wood", (s * 6.0, x, 35.4), (s * 9.4, x, 39.0), .45, .55)
    m.tablier(-9.8, 9.8, -9.8, 9.8, 40.2, "X", 1.5, pas_s=4.8)
    for a, b in (((-9.5, -9.5), (9.5, -9.5)), ((9.5, -9.5), (9.5, 9.5)), ((9.5, 9.5), (-9.5, 9.5)), ((-9.5, 9.5), (-9.5, -9.5))):
        m.rambarde((*a, 40.2), (*b, 40.2), 3.2, 3.8)
    for x in (-6.0, 6.0):
        for y in (-6.0, 6.0):
            m.rond("Rondin", (x, y, 40.2), (x, y, 47.4), .42, .38, 8, None), m.bloc(x, y, 40.2, 47.4, .8, .8)
    for c in "NEO":
        with cote(m, c, -6.0, 6.0, -6.0, 6.0) as Lc:
            m.planches(.3, Lc - .3, 40.2, 43.4, .35, [], 1.3)
    ze, zf, e, f = 45.4, 50.2, 8.6, .9                                  # toit à quatre pans
    for rz in (0, 90, 180, 270):
        with m.a(0, 0, 0, rz):
            m.versant((-e, -e, ze), (e, -e, ze), (f, -f, zf), (-f, -f, zf), 1.6, 1.5, .3, autre=.3)
            m.poutre("Wood", (-e, -e, ze + .2), (-f, -f, zf + .2), .45, .45, g=.03)
    for x in (-.85, .85):
        for y in (-.85, .85):
            m.bc("Wood", x * 1.3, y * 1.3, 51.6, .3, .3, 3.8)
    m.bc("Wood", 0, 0, 49.9, 2.8, 2.8, .5), m.bc("Wood", 0, 0, 53.4, 3.0, 3.0, .35)
    m.tour("Roof", [(2.6, 53.5), (1.2, 54.5), (.02, 55.4)], 4, m=Matrix.Rotation(math.pi / 4, 4, "Z"))
    with m.a(0, 0, 53.4):
        m.lanterne_brume(1.7, 30)
    with m.a(0, -7.4, 40.0):
        m.bois_cerf(0, -2.7, -.6, 1.1, 0, 8, 4)
    auvent_porte(m, -8.5, 10.4, 4.4, 3.0)
    lanterne(m, 6.4, -10.8, 11.0, .75), m.poutre("Wood", (6.4, -8.4, 11.0), (6.4, -11.0, 11.2), .3)
    m.cheminee(8.6, 3.0, -2, 24, 2.0, 2.4, 1)
    m.buches(-10.0, 1.0, 7, 4.0, 1.6, 90), m.tonneau(-6.6, -10.0, 0, .9, 2.4)
    m.point("seuil", 0, -11.4, 0), m.point("lumiere_sommet", 0, 0, 51.4)


# ================================================================================================= 4. la tribune
TRIB = dict(BASE, _mousse=.4, AccentB=(66, 108, 74), Accent=(66, 88, 70), Cloth=(204, 190, 150), _pieces=dict(Terre="Divers"), FourB=(132, 96, 66), FourR=(150, 96, 62), FourN=(84, 66, 52))


def banniere(m, x, y, z, w=2.8, h=6.0, cle="AccentB"):
    """Bannière pendue à une traverse ; signe de bois de cerf en toile claire (aucun texte)."""
    m.rond("Wood", (x - w / 2 - .35, y, z), (x + w / 2 + .35, y, z), .17, .17, 6)
    P = [(x - w / 2, y, z), (x + w / 2, y, z), (x + w / 2 * .96, y - .15, z - h), (x, y - .2, z - h + 1.1), (x - w / 2 * .96, y - .15, z - h)]
    m.toile(cle, P, [(0, 1, 2, 3, 4)], .1)
    for s in (-1, 1):
        for a, b in (((0, -.62), (.5, -.3)), ((.5, -.3), (.62, -.12)), ((.28, -.44), (.3, -.2))):
            m.poutre("Cloth", (x + s * a[0] * w * .55, y - .26, z + a[1] * h), (x + s * b[0] * w * .55, y - .26, z + b[1] * h), .16, .26, haut=(0, -1, 0))


@modele("tribune_grande_chasse", "Tribune de rondins : trois gradins à bancs, allée au milieu, fauteuil du maître de chasse, trophées de bois de cerf et bannières vertes.",
        TRIB, emprise=(40.6, 20.6), tri=30000, pieces=8, lods=(1,))
def tribune(m):
    for i, (ya, yb) in enumerate(((-6.6, -3.2), (-3.2, .2), (.2, 3.6), (3.6, 7.6))):
        z = 1.2 * (i + 1)
        m.tablier(-18.4, 18.4, ya, yb, z, "X", 1.15, solives=False, col=False, ep=.34)
        m.bloc(0, (ya + yb) / 2, z - 1.2, z, 36.8, yb - ya)
        m.rond("Rondin", (-18.8, ya + .35, z - .78), (18.8, ya + .35, z - .78), .5, .47, 8, seg=2)
        if i:
            for x in (-18.0, -9, 0, 9, 18.0):
                m.rond("Rondin", (x, ya + .5, -2), (x, ya + .5, z - .3), .45, .42, 7, None)
    for i, (y, z) in enumerate(((-4.1, 1.2), (-.7, 2.4), (2.7, 3.6))):   # bancs, coupés par l'allée
        for a, b in ((-17.4, -2.8), (2.8, 17.4)):
            m.bx("WoodB", a, y - .65, z + 1.15, b - a, 1.3, .35, .05), m.bloc((a + b) / 2, y, z, z + 1.5, b - a, 1.3)
            for x in (a + .8, (a + b) / 2, b - .8):
                m.bx("Wood", x - .3, y - .4, z, .6, .8, 1.15, .04)
    m.bx("WoodB", -2.4, -7.9, -.4, 4.8, 1.3, 1.0, .04), m.bloc(0, -7.25, -.4, .6, 4.8, 1.3)
    for x in (-18.4, 18.4):                                             # garde-corps des côtés, en gradins
        for i, (ya, yb) in enumerate(((-6.6, -3.2), (-3.2, .2), (.2, 3.6), (3.6, 7.6))):
            m.rambarde((x, ya + .2, 1.2 * (i + 1)), (x, yb - .2, 1.2 * (i + 1)), 2.8, 3.4)
    for x in (-19.0, -6.6, 6.6, 19.0):
        for y, h in ((-7.0, 15.4), (8.0, 15.4)):
            m.pierre("Stone", (x, y, -.5), (1.7, 1.7, 1.7), g=.06)
            m.rond("Rondin", (x, y, -3), (x, y, h), .55, .45, 8), m.bloc(x, y, 0, h, 1.0, 1.0)
        m.poutre("Wood", (x, -7.4, 15.2), (x, 8.4, 15.2), .55, .65)
    for y in (-7.0, 8.0):
        m.rond("Rondin", (-20.0, y, 15.6), (20.0, y, 15.6), .5, .46, 8, seg=3)
        for x in (-19.0, -6.6, 6.6, 19.0):
            for s in (-1, 1):
                if abs(x + s * 2.6) < 19.5:
                    m.poutre("Wood", (x, y, 12.8), (x + s * 2.6, y, 15.4), .35, .45)
    m.planches(-19.0, 19.0, -.3, 12.4, .5, [], 2.0, y=7.9, couvre=False)
    av = [(-8.9, 14.4), (-4.6, 17.4), (.5, 22.0)]
    m.grand_toit(-19.8, 19.8, av, rang=2.1, larg=2.0)
    F = L3_profil(av)
    for c in "EO":
        with cote(m, c, -19.0, 19.0, -7.0, 8.0) as L:
            sens = (lambda x: -7.0 + x) if c == "E" else (lambda x: 8.0 - x)
            m.planches(.3, L - .3, 15.8, lambda x: F(sens(x)) - .05, .4, [], 1.5, col=False)
    # fanion de rive, bannières et trophées
    for x in (-12.8, 12.8):
        banniere(m, x, -7.7, 14.6, 3.2, 5.6)
    for x in (-15.0, -3.2, 3.2, 15.0):
        banniere(m, x, 7.6, 12.2, 2.4, 5.6)
    for x, e in ((-9.0, 1.2), (9.0, 1.2)):
        with m.a(x, 7.6, 9.6):
            m.tete_cerf(0, 0, 0, e, 0, "FourB", 4)
    m.bois_cerf(0, 7.5, 12.6, 1.5, 0, 6, 5), m.bois_cerf(0, -7.8, 16.4, 1.6, 0, 6, 5)
    for x in (-17.8, -8.8, 8.8, 17.8):
        m.bois_cerf(x, 7.6, 8.0, .75, 0, 8, 3)
    # fauteuil du maître de chasse, en haut de l'allée
    m.bx("Wood", -1.8, 6.2, 4.8, 3.6, .5, 4.6, .08), m.bx("WoodB", -1.8, 4.4, 6.2, 3.6, 2.0, .4, .05)
    for x in (-1.6, 1.6):
        m.bc("Wood", x, 4.6, 5.5, .4, .4, 1.4), m.bc("Wood", x, 5.4, 7.6, .4, 1.9, .35)
    m.peau("FourR", 0, 6.1, 7.4, 2.4, 3.6, None, 0, .1)
    m.bloc(0, 5.5, 4.8, 6.6, 3.6, 2.4)
    for x in (-19.0, 19.0):
        lanterne(m, x, -8.6, 12.4, .9), m.poutre("Wood", (x, -7.0, 12.4), (x, -8.8, 12.6), .3)
    m.point("devant", 0, -8.6, 0), m.point("maitre", 0, 4.4, 4.8), m.point("gradin_ouest", -16, -2.2, 2.4), m.point("gradin_est", 16, 1.4, 3.6)


# ================================================================================================= 5. kit de passerelles
PAS_B = dict(BASE, _mousse=.55)
KIT = dict(tri=9000, pieces=6, lods=(1,), groupe="hautepine_passerelles")


def _travee(m, lg, appuis):
    x = lg / 2
    m.tablier(-x, x, -3.0, 3.0, P6, "Y", 1.25, solives=False, jeu=.07, col=False), m.bloc(0, 0, P6 - 1, P6, lg, 6.0)
    for y in (-2.4, 2.4):
        m.rond("Rondin", (-x, y, P6 - .75), (x, y, P6 - .75), .42, .42, 8, seg=2)
    for a in appuis:
        m.pilotis([(a, -2.5), (a, 2.5)], P6 - 1.2, .46, pierre=False)
        m.rond("Rondin", (a, -3.5, P6 - 1.45), (a, 3.5, P6 - 1.45), .4, .38, 8)
        m.poutre("Wood", (a, -2.4, .8), (a, 2.4, P6 - 1.8), .25, .3), m.poutre("Wood", (a, 2.4, .8), (a, -2.4, P6 - 1.8), .25, .3)
        for y in (-2.6, 2.6):
            m.coussin(a, y, -.1, .9, "Mousse", .5)
    for y in (-2.8, 2.8):
        m.rambarde((-x + .25, y, P6), (x - .25, y, P6), 3.2, 3.9)
    m.raccord(-x, 0, P6, 180), m.raccord(x, 0, P6, 0)


@modele("hautepine_passerelle_droite", "Travée droite de 16 studs sur deux paires de pieux, tablier à 6, largeur 6, garde-corps de branches. Se raccorde bout à bout.",
        PAS_B, emprise=(17.0, 7.6), **KIT)
def passerelle_droite(m):
    _travee(m, 16.0, (-5.2, 5.2))
    m.rond("Rondin", (0, 2.8, P6), (0, 2.8, P6 + 6.6), .26, .2, 7)
    D.tube(m, "Ecorce", [(0, 2.8, P6 + 6.4), (0, 1.8, P6 + 7.0), (0, 1.0, P6 + 6.6)], lambda t: .16 * (1 - .4 * t), 5, m.T)
    lanterne(m, 0, 1.1, P6 + 6.6, .55, 14)
    m.point("milieu", 0, 0, P6)


@modele("hautepine_passerelle_courte", "Travée d'ajustage de 8 studs, mêmes raccords.", PAS_B, emprise=(9.0, 7.6), **KIT)
def passerelle_courte(m):
    _travee(m, 8.0, (0.0,))
    m.point("milieu", 0, 0, P6)


@modele("hautepine_passerelle_plateforme", "Palier carré de 8 studs pour tourner ou se croiser : quatre raccords, poteaux aux angles, bords sans garde-corps.",
        PAS_B, emprise=(10.0, 10.0), **KIT)
def passerelle_plateforme(m):
    m.tablier(-4, 4, -4, 4, P6, "X", 1.3, solives=False, col=False), m.bloc(0, 0, P6 - 1, P6, 8, 8)
    m.pilotis([(-3.3, -3.3), (3.3, -3.3), (3.3, 3.3), (-3.3, 3.3)], P6 - .8, .5, croix=[(0, 1), (2, 3), (1, 2), (3, 0)], pierre=False)
    for y in (-3.3, 3.3):
        m.rond("Rondin", (-4.4, y, P6 - .75), (4.4, y, P6 - .75), .4, .4, 8)
    for x in (-3.8, 3.8):
        for y in (-3.8, 3.8):
            m.rond("Rondin", (x, y, P6 - .8), (x, y, P6 + 3.8), .34, .3, 8), m.bloc(x, y, P6, P6 + 3.6, .7, .7)
            m.coussin(x, y, -.1, .9, "Mousse", .5)
    for k, a in enumerate((0, 90, 180, 270)):
        m.raccord(4 * math.cos(math.radians(a)), 4 * math.sin(math.radians(a)), P6, a)
    m.point("milieu", 0, 0, P6)


@modele("hautepine_passerelle_escalier", "Escalier de demi-rondins du sol au niveau 6, palier court et raccord au bout.", PAS_B, emprise=(18.0, 7.6), **KIT)
def passerelle_escalier(m):
    m.montee((-8.0, 0, 0), (3.0, 0, P6), 6.0, rampe=(-1, 1))
    m.tablier(3.0, 8.0, -3.0, 3.0, P6, "Y", 1.25, solives=False, col=False), m.bloc(5.5, 0, P6 - 1, P6, 5.0, 6.0)
    m.pilotis([(3.8, -2.5), (3.8, 2.5), (7.2, -2.5), (7.2, 2.5)], P6 - .7, .44, croix=[(0, 1), (2, 3)], pierre=False)
    for y in (-2.8, 2.8):
        m.rambarde((3.0, y, P6), (7.8, y, P6), 3.2, 4.8, poteaux=(False, True))
    m.bx("StoneB", -9.6, -3.2, -.5, 1.8, 6.4, .7, .06), m.bloc(-8.7, 0, -.5, .2, 1.8, 6.4)
    m.raccord(8.0, 0, P6, 0)
    m.point("pied", -11.0, 0, 0), m.point("haut", 6.0, 0, P6)


# ================================================================================================= 6. palissade longue
PALI = dict(tri=9000, pieces=6, lods=(1,), groupe="hautepine_palissade")


def _pieu(m, x, y, h, r):
    m.rond("Rondin", (x, y + m.u(-.1, .1), -3), (x + m.u(-.08, .08), y, h), r * 1.06, r, 7 if not m.lod else 5, None)
    m.cyl("Coupe", (x, y, h - .02), (x, y, h + 1.15), r * .97, .04, 7 if not m.lod else 5)


@modele("hautepine_palissade", "Module de palissade de 24 studs : pieux épointés d'inégale hauteur, deux moises et jambes de force derrière. Se pose bout à bout.",
        dict(BASE, _mousse=.6), emprise=(24.8, 4.6), **PALI)
def palissade(m):
    n = 31
    for i in range(n):
        _pieu(m, -12 + 24 * (i + .5) / n, 0, m.u(7.4, 9.4), m.u(.38, .43))
    for z in (2.6, 6.4):
        m.poutre("Wood", (-12, .55, z), (12, .55, z), .3, .55)
    for x in (-8.0, 8.0):
        m.rond("Wood", (x, 2.9, -.8), (x, .5, 5.6), .3, .26, 7)
        m.col_rampe((x, 2.9, -.6), (x, .7, 5.4), .5, .5)
    for x in (-10.5, -3.0, 4.5, 9.8):
        m.coussin(x, -.3, -.1, m.u(.8, 1.3), "Mousse", .7)
    m.bloc(0, 0, -1, 9.6, 24, 1.0)
    m.point("lumiere_bout", -12, 0, 8)


@modele("hautepine_palissade_poteau", "Gros pieu de bout ou d'angle à lanterne à brume : coiffe les jonctions de la palissade.",
        dict(BASE, _mousse=.6), emprise=(4.0, 5.6), **PALI)
def palissade_poteau(m):
    m.pierre("Stone", (0, 0, -.5), (2.8, 2.8, 2.2), m.u(0, 40), .06)
    m.rond("Rondin", (0, 0, -3), (0, 0, 11.2), .95, .82, 10, None)
    m.cyl("Coupe", (0, 0, 11.18), (0, 0, 13.4), .8, .05, 10)
    m.anneau("Trim", (0, 0, 10.4), .9, .12, 12, 4, "Z")
    D.tube(m, "Ecorce", [(0, -.6, 9.0), (0, -1.8, 9.8), (0, -2.4, 9.5)], lambda t: .24 * (1 - .4 * t), 5, m.T)
    lanterne(m, 0, -2.3, 9.4, .8, 18)
    m.bloc(0, 0, -1, 13, 1.8, 1.8)


# ================================================================================================= planche
PL.VUES["6"] = (3, [("hautepine_maison_conteuse", "pied", False), ("hautepine_maison_trois_toits", "pied", False), ("hautepine_maison_veilleur", "cam:-44;-92;20;0;0;30;34", False),
                    ("tribune_grande_chasse", "pied", False), ("tribune_grande_chasse", "cam:30;-22;10;0;2;7;30", False), ("hautepine_maison_trois_toits", "dos", False),
                    ("hautepine_passerelle_droite", "pied", False), ("hautepine_passerelle_courte", "biais", False), ("hautepine_passerelle_plateforme", "biais", False),
                    ("hautepine_passerelle_escalier", "biais", False), ("hautepine_palissade", "pied", False), ("hautepine_palissade_poteau", "pied", False)])
