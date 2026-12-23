"""Intérieurs du port. Un fichier GLB à part, à la même origine que la maison : à charger seulement quand le joueur approche."""
import math

from mathutils import Vector

import cote_port_formes as F
import cote_port_meubles as B
from cote_port_outils import TAU, lerp, rot

XM, YM = 9.1, 13.1              # demi-dimensions intérieures d'une maison de 20
TREM = (4.9, -10.9, 10.5)       # trémie de l'escalier : x mini, y du pied, y de l'arrivée


def niveaux(a, sol="Stone"):
    """Sols, plafonds, poutres et escalier le long du mur est, communs aux maisons de 20 de large."""
    xe, yb, yh = TREM
    if sol == "Stone":
        B.dallage(a, -XM, XM, -YM, YM, 0.5)
    else:
        F.planches(a, "Wood", -XM, XM, -YM, YM, 0.5, 1.3, 0.2, sens="y")
    for z in (15.5,):
        F.planches(a, "Wood", -XM, xe, -YM, YM, z, 1.25, 0.25, sens="y")
        F.planches(a, "Wood", xe, XM, yh, YM, z, 1.25, 0.25, sens="x")
        F.planches(a, "Wood", xe, XM, -YM, yb, z, 1.1, 0.25, sens="x")
        B.plafond(a, -XM, xe, -YM, YM, z - 0.5)
        B.plafond(a, xe, XM, yh, YM, z - 0.5)
        B.plafond(a, xe, XM, -YM, yb, z - 0.5)
        B.solives(a, -XM, xe, -YM + 1, YM - 1, z - 0.5, 6)
        a.poutre("Wood", (xe, -YM, z - 0.7), (xe, YM, z - 0.7), 0.8, 1.6, ch=0.14)
        a.boite("Wood", ((xe + XM) / 2, yh, z - 0.4), (XM - xe, 0.4, 0.9))
        a.boite("Wood", ((xe + XM) / 2, yb, z - 0.4), (XM - xe, 0.4, 0.9))
    B.plafond(a, -XM, XM, -YM, YM, 29.6)
    B.solives(a, -XM, XM, -YM + 1, YM - 1, 29.6, 7)
    F.escalier(a, xe + 0.1, XM, yb, 0.5, yh, 15.5, garde="g")
    F.garde_corps(a, (xe - 0.1, yb, 15.5), (xe - 0.1, yh - 0.2, 15.5))
    F.garde_corps(a, (xe, yb - 0.1, 15.5), (XM, yb - 0.1, 15.5))
    a.point("etage", "marche", -2, 0, 15.5)
    a.point("fond", "marche", -2, 10, 0.5)


def mur(a, cote):
    """Repère d'un mur vu du dedans : x le long du mur, face à -Y. cote : n (fond), o (ouest), s (rue)."""
    return {"n": a.at(0, YM, 0), "o": a.at(-XM, 0, 0, rz=90), "s": a.at(0, -YM, 0, rz=180), "e": a.at(XM, 0, 0, rz=-90)}[cote]


def accastilleur(a):
    """Boutique de l'accastilleur ; atelier de cordier à l'étage."""
    niveaux(a)
    # comptoir en bordages de coque
    with a.at(-3.6, 4.2, 0.5):
        for i in range(4):
            a.boite("WoodB", (0, -0.95 - 0.06 * i, 0.4 + i * 0.78), (8.4, 0.22, 0.72), j=0.02)
        a.boite("Wood", (0, 0, 3.45), (9.2, 2.8, 0.35), j=0.03)
        for x in (-4.1, 4.1):
            a.boite("Wood", (x, 0, 1.7), (0.35, 2.0, 3.3), sans="z-")
        a.boite("Wood", (0, 0.4, 1.2), (8, 1.2, 0.2))
        # balance de cuivre
        a.revol("Accent", (2.6, -0.2, 3.62), [(0.5, 0), (0.45, 0.12), (0.12, 0.25), (0.1, 1.9), (0.2, 2.0), (0, 2.1)], 9)
        a.poutre("Accent", (1.5, -0.2, 5.5), (3.7, -0.2, 5.4), 0.12)
        for x, z in ((1.5, 4.5), (3.7, 4.4)):
            a.revol("Accent", (x, -0.2, z), [(0.1, 0), (0.42, 0.08), (0.52, 0.22), (0.44, 0.22), (0, 0.08)], 9)
            for k in range(3):
                a.poutre("Rope", (x + .46 * math.cos(k * 2.1), -.2 + .46 * math.sin(k * 2.1), z + .2), (x, -.2, z + 1.0), 0.04)
        F.glene(a, -2.6, 0, 3.6, 0.8, 4, 0.12)
        B.livres(a, -0.6, 0.6, 0.3, 3.62)
        B.bougie(a, 0.9, -0.5, 3.62, 0.8)
        a.boite("Sail", (-0.6, -0.6, 3.65), (1.6, 1.1, 0.05), rot(0, 0, 8), sans="z-")
        a.col((0, 0, 1.8), (9.2, 2.8, 3.6))
    with mur(a, "n"):
        B.rayon(a, -5.6, -0.9, 0.5, 6.0, 10, 1.6, 5)
        B.rayon(a, 0.6, -0.9, 0.5, 5.6, 10, 1.6, 5)
    with mur(a, "o"):
        B.rayon(a, 9.2, -0.9, 0.5, 6.0, 9, 1.5, 4, contenu="pots")
        for x in (-10.5, -8.4, -6.3, -4.2):                         # rouleaux de cordage sur chevilles
            for z in (5.2, 9.2):
                a.poutre("Wood", (x, 0, z), (x, -1.5, z + 0.25), 0.26)
                r = a.u(0.8, 1.05)
                a.tube("Rope", [(x + r * math.cos(k * .7), -0.35 - 0.045 * k, z - r * .8 + r * 1.25 * math.sin(k * .7)) for k in range(24)], 0.13, 4)
        for x in (-1.6, 0.4):                                       # ancres neuves
            a.poutre("Trim", (x, -0.8, 1.2), (x, -0.3, 6.2), 0.3)
            a.poutre("Wood", (x - 1.0, -0.4, 5.6), (x + 1.0, -0.4, 5.6), 0.3)
            a.tube("Trim", [(x + 1.3 * math.cos(t), -0.9, 1.9 + 1.2 * math.sin(t)) for t in [math.pi * (1 + i / 8) for i in range(9)]], lambda t: 0.2 - 0.1 * abs(2 * t - 1), 6)
    F.tonneau(a, 2.6, -11.6, 0.5, 1.2, 3.2)
    for i in range(6):                                              # avirons et gaffes dans un tonneau
        t = TAU * i / 6
        a.tube("Wood", [(2.6 + .3 * math.cos(t), -11.6 + .3 * math.sin(t), 2.4), (2.6 + 1.1 * math.cos(t), -11.6 + .8 * math.sin(t), 9.5 + a.u(-1, 1))], 0.12, 5)
    F.tonneau(a, -8.0, -6.2, 0.5, 1.1, 2.9)
    F.casier(a, 1.2, -6.4, 0.5, rz=20)
    F.casier(a, 1.0, -6.2, 2.2, l=3.0, rz=-15)
    a.col((1.2, -6.3, 1.9), (3.4, 2.4, 2.8))
    B.tapis(a, -5.4, -7.6, 0.5, 4.4, 7)
    for i, (x, y) in enumerate(((-6, -4), (-2, -9), (1.5, 0), (-6, 9))):
        B.suspension(a, x, y, 13.7, 2.4 + 0.5 * (i % 2), 1.1)
    # voile et filets au plafond
    F.filet(a, [(-9, -2, 13.4), (4, -2, 13.4), (4, 3, 13.4), (-9, 3, 13.4)], 9, 4, 1.4, l=0.09)
    for i in range(5):
        F.bouee(a, 3.6, -3 + i * 1.6, 11.2 - 0.3 * (i % 2), 0.42)
    # étage : atelier du cordier
    with a.at(-3.0, 2.0, 15.5):
        for s in (-1, 1):                                           # toronneuse
            a.boite("Wood", (s * 4.2, 0, 1.6), (0.8, 2.6, 3.2), j=0.04, sans="z-")
            a.revol("Wood", (s * 3.9 - 0.2, 0, 3.6), [(1.7, 0), (1.7, 0.4)], 12, rot(0, 90))
        for k in range(3):
            c, s = math.cos(TAU * k / 3), math.sin(TAU * k / 3)
            a.tube("Rope", [(-3.6, 1.2 * c, 3.6 + 1.2 * s), (0, 0.2 * c, 3.6 + .2 * s), (3.6, -1.2 * c, 3.6 - 1.2 * s)], 0.14, 5)
        a.col((0, 0, 1.8), (9, 3, 3.6))
    with mur(a, "o"):
        B.carte_murale(a, 2.0, -0.02, 22.5, 6.0, 4.0)
    B.lit(a, -6.9, -9.2, 15.5, rz=180)
    B.coffre(a, -2.4, -11.6, 15.5, rz=180)
    with mur(a, "n"):
        B.rayon(a, -4.2, -0.8, 15.5, 7, 8, 1.4, 4, contenu="livres")
    B.table(a, 1.6, -8.6, 15.5, 4.4, 2.8, rz=90)
    B.chaise(a, 3.6, -8.6, 15.5, rz=-90)
    B.bougie(a, 1.6, -9.4, 19.0)
    a.boite("Sail", (1.5, -7.9, 19.03), (1.5, 1.1, 0.05), rot(0, 0, 80), sans="z-")
    B.tapis(a, -6.6, -3.0, 15.5, 4.6, 4.0, p="Accent")
    B.suspension(a, -3, 2, 28.4, 3.6, 1.2)
    B.suspension(a, 1, -9, 28.4, 3.6, 1.0)
    F.glene(a, 2.6, 7.8, 15.5, 1.4, 5, 0.16)
    F.glene(a, -8, 7.0, 15.5, 1.2, 4, 0.15)
    a.point("marchand", "pnj", -3.6, 8.2, 0.5, regard="-Y")
    a.point("cordier", "pnj", -3.0, 5.4, 15.5, regard="-Y")


def tilda(a):
    """Chez Tilda la Pêcheuse : la table reste mise pour deux ; le second bol est retourné."""
    niveaux(a, "Wood")
    with mur(a, "o"):
        B.cheminee_int(a, -3.0, 0, 0.5, 14.8, l=6.4)
        for s in (-1, 1):
            B.lambris(a, *((-YM, -6.6) if s < 0 else (0.6, YM)), 0, 0.5, 4.2)
        # objets sur le manteau
        B.bougie(a, -5.0, -1.6, 6.3, 0.8)
        B.bouteille(a, -3.6, -1.8, 6.3, 1.1)
        B.bouteille(a, -3.1, -1.6, 6.3, 0.9, "Trim")
        F.poisson(a, -2.2, -1.9, 6.7, 1.7, p="Accent", incl=0)
    with mur(a, "n"):
        B.lambris(a, -XM, 4.8, 0, 0.5, 4.2)
        B.rayon(a, -5.6, -0.9, 0.5, 5.4, 8.6, 1.4, 4, contenu="pots")
        # évier de pierre et cruche
        a.boite("Stone", (0.8, -1.4, 2.0), (4.4, 2.6, 3.0), j=0.04, sans="z-")
        a.boite("Stone", (0.8, -1.4, 3.65), (4.8, 3.0, 0.4), j=0.04)
        a.revol("Accent", (1.8, -1.2, 3.85), [(0.4, 0), (0.6, 0.5), (0.5, 1.0), (0.28, 1.3), (0.38, 1.6), (0, 1.5)], 10)
        B.bol(a, 0.2, -1.6, 3.85)
        a.col((0.8, -1.4, 2), (4.8, 3, 3.8))
    # la table mise
    B.tapis(a, -2.4, -4.4, 0.5, 6.6, 6.6)
    B.table(a, -2.4, -4.4, 0.5, 5.0, 3.6)
    B.chaise(a, -2.4, -1.7, 0.5)
    B.chaise(a, -2.4, -7.1, 0.5, rz=180)
    B.bol(a, -2.4, -3.5, 4.0)
    B.bol(a, -2.4, -5.3, 4.0, retourne=True)
    for y, s in ((-3.5, 1), (-5.3, -1)):
        a.boite("Trim", (-1.7, y, 4.03), (0.1, 0.9, 0.05), sans="z-")
        a.boite("Trim", (-3.1, y, 4.03), (0.1, 0.9, 0.05), sans="z-")
        a.boite("Sail", (-2.4, y, 4.01), (2.0, 1.2, 0.03), sans="z-")
    B.bougie(a, -1.0, -4.4, 4.0, 1.1)
    a.revol("Wood", (-3.9, -4.4, 4.0), [(0.6, 0), (0.7, 0.25), (0.5, 0.55), (0, 0.65)], 9, mod=lambda t, z: 1 + .06 * math.sin(3 * t))   # le pain
    # près de la fenêtre : filet en cours de ravaudage, caban du mari pendu
    with mur(a, "s"):
        for k, x in enumerate((8.2, 7.0)):
            a.poutre("Wood", (x, 0, 7.4), (x, -0.8, 7.6), 0.22)
        a.boite("WoodB", (7.6, -0.12, 7.4), (2.6, 0.22, 0.6), sans="y+")
        g = []                                                      # le caban
        for i, z in enumerate((7.4, 6.8, 5.0, 3.2, 2.0)):
            l = (0.35, 1.0, 1.15, 1.3, 1.4)[i]
            g.append([(8.2 + l * math.cos(TAU * j / 9), -0.75 + (0.4 + .1 * (j % 2)) * math.sin(TAU * j / 9), z) for j in range(9)])
        a.nappe("WoodB", g[::-1], deux=False, ferme_v=True)
    F.tonneau(a, -8.0, -9.4, 0.5, 1.0, 2.6)
    B.coffre(a, 1.8, -11.8, 0.5, rz=180)
    B.suspension(a, -2.4, -4.4, 13.8, 4.2, 1.15)
    B.suspension(a, -2, 7, 13.8, 3.4, 1.0)
    B.banc(a, -7.8, 4.5, 0.5, 5, rz=90)
    F.corde(a, (-9, 9.6, 12.4), (4.8, 9.6, 12.4), 0.7)
    for i in range(7):
        F.poisson(a, -7.6 + i * 1.7, 9.6, 12.2 - 0.6 * math.sin(math.pi * (i + 1) / 8), 1.7)
    # étage : la chambre, un côté du lit jamais défait
    with mur(a, "o"):
        B.lambris(a, -YM, YM, 0, 15.5, 3.6)
        B.carte_murale(a, -2, -0.05, 22.6, 5.2, 3.4)
    with mur(a, "n"):
        B.lambris(a, -XM, 4.8, 0, 15.5, 3.6)
    B.lit(a, -4.4, 8.6, 15.5, l=5.6, L=7.6)
    a.boite("Sail", (-3.2, 11.2, 18.3), (2.0, 1.4, 0.55), haut=(1.5, 1.0), sans="z-", j=0.05)
    B.tapis(a, -4.0, 0.4, 15.5, 7, 6)
    B.coffre(a, -7.6, 2.0, 15.5, rz=90, l=4)
    B.table(a, 1.9, -10.6, 15.5, 4.6, 2.6)
    B.chaise(a, 1.9, -8.4, 15.5)
    B.bougie(a, 3.4, -10.8, 19.0)
    B.livres(a, 0.2, 1.8, -11.0, 19.0)
    # le berceau de la barque miniature : un modèle de brick inachevé
    with a.at(2.6, -10.2, 19.0):
        a.extrude("Wood", [(-0.7, 0.12, .1), (.6, 0.12, .1), (.9, 0.12, .5), (-.9, .12, .45)], (0, -0.28, 0))
        a.poutre("Wood", (0, 0, .4), (0, 0, 1.7), 0.07)
    B.rayon(a, -8.2, -9.6, 15.5, 5, 8, 1.4, 4, rz=90, contenu="livres")
    B.suspension(a, -3, 0, 28.4, 3.6, 1.2)
    a.point("tilda", "pnj", -2.4, 0.6, 0.5, regard="-Y")
    a.point("chaise_vide", "interaction", -2.4, -7.1, 0.5)
