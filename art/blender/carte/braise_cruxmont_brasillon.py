"""Lot 2 : Brasillon, ville de forgerons au pied du volcan.

Basalte taillé en orgues, cadres de cuivre brûlé, casques d'obsidienne en écailles dont le faîte finit en corne d'enclume,
canaux de lave contenus dans la pierre, rideaux de cuir et linge rouge.
"""
from braise_cruxmont_elements import *  # noqa: F401,F403

B = "brasillon"
H1 = 15.0   # hauteur d'un étage


def beton(m, x0, y0, x1, y1, z0=0.0, h=1.0, k="Stone"):
    """Assise de gros blocs."""
    for a, b in (((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))):
        d = V((b[0] - a[0], b[1] - a[1], 0))
        L = d.length
        n = max(1, round(L / 5)) if not m.lod else 1
        with m.at(a[0], a[1], z0, math.degrees(math.atan2(d.y, d.x))):
            for i in range(n):
                m.bloc(k, (L * (i + .5) / n, 0.9, h / 2), (L / n - 0.08, 3.4 + m.j(.3), h + m.j(.15)), ch=0.22)


def collision_murs(m, x0, y0, x1, y1, z0, h, porte=None, ep=2.2):
    """Quatre boîtes, la façade S percée d'une baie (centre x, largeur, hauteur)."""
    m.col((x0, (y0 + y1) / 2, z0 + h / 2), (ep, y1 - y0, h))
    m.col((x1, (y0 + y1) / 2, z0 + h / 2), (ep, y1 - y0, h))
    m.col(((x0 + x1) / 2, y1, z0 + h / 2), (x1 - x0, ep, h))
    if not porte:
        m.col(((x0 + x1) / 2, y0, z0 + h / 2), (x1 - x0, ep, h))
        return
    bornes = [x0]
    for x, w, hh in sorted(porte):
        bornes += [x - w / 2, x + w / 2]
        m.col((x, y0, z0 + (h + hh) / 2), (w, ep, h - hh))
    bornes.append(x1)
    for a, b in zip(bornes[::2], bornes[1::2]):
        if b - a > 0.1:
            m.col(((a + b) / 2, y0, z0 + h / 2), (b - a, ep, h))


def suspendre_enseigne(m, x, y, z, rz=0.0, motif="marteau"):
    """Potence de cuivre et enseigne ; avance vers -Y local."""
    with m.at(x, y, z, rz):
        m.tube("Trim", [(0, 0, 0), (0, -2, 0.7), (0, -4.2, 0.5), (0, -4.9, 0.0), (0, -4.5, -0.4)], 0.2, 6)
        m.poutre("Trim", (0, 0, -2), (0, -2.8, 0.5), 0.25)
        for q in (-1.6, -3.9):
            m.chaine("Trim", (0, q, 0.6), (0, q, -0.9), pas=0.42, r=0.05)
        with m.at(0, -2.75, -2.6, 90):
            m.bloc("Wood", (0, 0, 0), (3.6, 0.3, 3.2), ch=0.1)
            for s in (-1, 1):
                if motif == "marteau":
                    m.bloc("Trim", (0, s * 0.25, 0.65), (1.9, 0.3, 0.9), ch=0.08)
                    m.bloc("Trim", (0, s * 0.22, -0.45), (0.35, 0.22, 1.5))
                elif motif == "chope":
                    m.bloc("Trim", (-0.2, s * 0.25, 0), (1.5, 0.3, 1.9), ch=0.1)
                    m.tube("Trim", [(0.55, s * .25, .6), (1.15, s * .25, .45), (1.15, s * .25, -.35), (.55, s * .25, -.5)], 0.12, 5)
                    m.bloc("Glow", (-0.2, s * 0.25, 1.1), (1.7, 0.34, 0.35), ch=0.08)
                else:
                    m.tube("Glow", [(0, s * .25, 1.2), (.7, s * .25, .1), (.4, s * .25, -.9), (-.4, s * .25, -.9), (-.7, s * .25, .1), (0, s * .25, 1.2)], 0.14, 5)


# ----------------------------------------------------------------------------------------------
# 1. Maison du forgeron (visitable)
# ----------------------------------------------------------------------------------------------

def forgeron(m):
    x0, y0, x1, y1 = -17, -13, 17, 13
    beton(m, x0 - 1, y0 - 1, x1 + 1, y1 + 1)
    enceinte(m, x0, y0, x1, y1, 0.8, H1 - 0.8, {"S": [(8.5, 5.6, -0.8, 9.2), (24, 11, -0.8, 9.6)], "E": [(13, 3.2, 5, 5)], "N": [(24, 3, 5, 5)], "O": [(9, 3, 5, 5)]}, fruit=0.045)
    baie(m, -8.5, -13.2, 0.45, 5.6, 8.6, porte="ouverte")
    m.ouverture(-8.5, -13, 0.5, 5.6, 8.6)
    baie(m, 7, -13.2, 0.3, 11, 9.0, seuil=False)
    for i, (a, b, h) in enumerate(((1.6, 4.4, 5.2), (4.6, 7.2, 3.2), (9.6, 12.4, 6.0))):  # rideaux de cuir, à moitié tirés
        m.drap("Accent", (a, -13.3 - (i % 2) * .2, 9.2), (b, -13.4, 9.2), h, 0.3, 1.5, 6, 4, 0.14, creux=0)
    m.cyl("Trim", (0.6, -13.4, 9.3), (13.4, -13.4, 9.3), 0.16, 6)
    fenetre(m, 17.6, 0, 5.8, 3.0, 4.6, 90)
    fenetre(m, -7, 13.6, 5.8, 2.8, 4.6, 180)
    fenetre(m, -17.6, 4, 5.8, 2.8, 4.6, -90)
    # étage de bois, en surplomb sur des corbeaux
    a0, b0, a1, b1, z = x0 - 1.2, y0 - 2.2, x1 + 1.2, y1 + 0.6, H1 + 0.5
    for x in (-15, -8, 0, 8, 15):
        m.poutre("Wood", (x, -12.4, z - 4), (x, b0 + .4, z - .4), 0.9, 1.1, ch=.1)
    for i, (p, q) in enumerate((((a0, b0), (a1, b0)), ((a1, b0), (a1, b1)), ((a1, b1), (a0, b1)), ((a0, b1), (a0, b0)))):
        t = [[(9, 4, 4, 5), (18.2, 4, 0.8, 8.6), (27.4, 4, 4, 5)], [(14.4, 4, 4, 5)], [(18, 4, 4, 5)], [(14.4, 4, 4, 5)]][i]
        mur_bois(m, p, q, z, 12, t)
    for x in (-9.2, 9.2):
        fenetre(m, x, b0 - .1, z + 4, 3.8, 5, volets=True)
    fenetre(m, a1 + .1, 0, z + 4, 3.8, 5, 90)
    fenetre(m, a0 - .1, 0, z + 4, 3.8, 5, -90)
    fenetre(m, 0.2, b1 + .1, z + 4, 3.8, 5, 180)
    baie(m, 0, b0, z + .5, 4, 8.2, porte="fermee", seuil=False, ep=1.6)
    # balcon de cuivre et linge rouge
    m.bloc("Trim", (0, b0 - 2.4, z + .2), (13, 4.6, 0.5), ch=.1)
    for s in (-1, 1):
        m.poutre("Trim", (s * 5.6, b0 - .2, z - 4), (s * 5.6, b0 - 4.2, z), .5)
    for i in range(11 if not m.lod else 3):
        x = -6.3 + 12.6 * i / (10 if not m.lod else 2)
        m.poutre("Trim", (x, b0 - 4.5, z + .4), (x, b0 - 4.5, z + 3.8), .24)
    m.poutre("Trim", (-6.5, b0 - 4.5, z + 3.9), (6.5, b0 - 4.5, z + 3.9), .4, .4)
    m.drap("Accent", (-5.6, b0 - 4.75, z + 4.2), (-1.5, b0 - 4.75, z + 4.2), 3.8, .2, 1.5, 8, 3, .12, creux=.05)
    m.drap("Accent", (1.2, b0 - 4.75, z + 4.2), (3.8, b0 - 4.75, z + 4.2), 2.6, .2, 1, 6, 3, .12, creux=.05)
    c = Casque(a1 - a0, b1 - b0, 17, 3.4, 3, 2.4, 1.3)
    with m.at(0, (b0 + b1) / 2, z + 12):
        c.couvrir(m, 15, 9)
        for s in (-1, 1):
            c.pignon(m, s * (a1 - .3), "Wood", s, 11, .8, (0, 5, 3, 3.6))
            fenetre(m, s * (a1 + .2), 0, 5, 2.8, 3.6, s * 90)
            c.rive(m, s * (a1 + 2.6))
    cheminee(m, 11, 9, 0.5, 52, 2.7)
    tuyau(m, [(17.4, 8, 9), (20.4, 8, 9), (20.9, 8, 10.5), (20.9, 8, 20), (20.4, 8, 22), (17.8, 8, 23.5)], .75)
    suspendre_enseigne(m, -13.6, -13.8, 12)
    enclume(m, 9.5, -18.5, 0, 25)
    tonneau(m, 15.5, -16.6)
    tonneau(m, 17.8, -15)
    caisse(m, -15.4, -16.6, 0, 2.6, 12)
    m.lanterne(-4.2, -15.2, 11.4, 1.1)
    m.point("lampe", -4.2, -15.2, 9.5)
    m.point("enseigne", -13.6, -17, 9, 180)
    m.point("pnj", 9.5, -21, 0, 180, role="forgeron")
    collision_murs(m, x0, y0, x1, y1, 0, H1, [(-8.5, 5.6, 9), (7, 11, 9.3)])
    collision_murs(m, a0, b0, a1, b1, z, 12)
    m.col((9.5, -18.5, 1.7), (3.4, 3, 3.4))


def forgeron_in(m):
    x0, y0, x1, y1 = -16, -12, 16, 12
    dallage(m, "Stone", x0, y0, x1, y1, 0.55, 4, k2="Wall")
    m.col((0, 0, 0), (32, 24, 1.1))
    # foyer de forge
    with m.at(11, 8.2, 0.5):
        m.bloc("Stone", (0, 0, 1.6), (8, 6, 3.2), ch=.3)
        m.tour("Trim", [(3.0, 3.1), (3.1, 3.5), (2.6, 3.6), (2.3, 3.2)], 14)
        m.tour("Glow", [(2.5, 3.3), (1.2, 3.75), (.01, 3.9)], 12, bouchons=False)
        m.flamme("Glow", (0, 0, 3.4), 2.6, 1.3, 5)
        m.hexa("Trim", [(-4, -3.2, 8.4), (4, -3.2, 8.4), (4, 3, 8.4), (-4, 3, 8.4)], [(-1.8, -.6, 13.6), (1.8, -.6, 13.6), (1.8, 2.6, 13.6), (-1.8, 2.6, 13.6)])
        m.point("feu", 0, 0, 5)
        # soufflet
        m.hexa("Wood", [(-9, -1.6, 2), (-4.2, -.4, 2.4), (-4.2, .4, 2.4), (-9, 1.6, 2)], [(-9, -1.6, 2.3), (-4.2, -.4, 2.7), (-4.2, .4, 2.7), (-9, 1.6, 2.3)])
        m.hexa("Accent", [(-8.8, -1.4, 2.3), (-4.4, -.35, 2.6), (-4.4, .35, 2.6), (-8.8, 1.4, 2.3)], [(-8.8, -1.4, 4), (-4.4, -.35, 3), (-4.4, .35, 3), (-8.8, 1.4, 4)])
        m.hexa("Wood", [(-9, -1.6, 4), (-4.2, -.4, 3), (-4.2, .4, 3), (-9, 1.6, 4)], [(-9, -1.6, 4.3), (-4.2, -.4, 3.3), (-4.2, .4, 3.3), (-9, 1.6, 4.3)])
        m.cyl("Trim", (-4.4, 0, 2.8), (-2.6, 0, 3.2), .28, 8)
        m.col((0, 0, 1.6), (8, 6, 3.2))
    enclume(m, 6, 2, .55, 200)
    m.point("pnj", 6, 4.6, .55, 0, role="forgeron")
    outils(m, 15.6, -2, 8.2, 8, 90, 8)
    etagere(m, 15.1, -8.4, .55, 5, 7, 90)
    ratelier(m, 1.0, 10.6, .55, 0, 5, 6)
    tonneau(m, 3.5, 6.0, .55, 1.5, 2.8)
    # coin repas
    table(m, -10, 3, .55, 7, 3.8, 90, 4)
    banc(m, -13.2, 3, .55, 6, 90)
    banc(m, -6.8, 3, .55, 6, 90)
    m.point("assise", -13.2, 3, 2.3, -90)
    tapis(m, -9.5, -6, .55, 7, 4.6)
    coffre(m, -13.8, -8.6, .55, 90)
    etagere(m, -15.2, 9.4, .55, 4, 6.4, -90)
    m.lanterne(-9.6, 3, 13.6, 1.1)
    m.lanterne(6, -3, 13.6, 1.1)
    for p in ((-9.6, 3, 11), (6, -3, 11)):
        m.point("lampe", *p)
    # escalier et étage
    escalier(m, -11.5, 9.6, .55, 4.2, 17, H1 - .05, -90)
    for y in (-9, -3, 3, 7.0):
        m.bloc("Wood", (0, y, 14.0), (32, .8, 1.1), ch=.1)
    plancher(m, "Wood", x0, y0 - 1.6, x1, y1, H1 + .5, 14, .5, (-11, 7.3, 4, 12))
    with m.at(0, 0, H1 + .5):
        for x in range(-10, 5, 3):
            m.poutre("Trim", (x, 7.1, 0), (x, 7.1, 3.4), .26)
        m.poutre("Trim", (-11, 7.1, 3.4), (4, 7.1, 3.4), .4)
        m.col((-3.5, 7.1, 1.8), (15, .4, 3.6))
        lit(m, -12.8, -5, 0, 180)
        tapis(m, -7.5, -5, 0, 5, 7)
        coffre(m, -14.6, 1.5, 0, -90)
        etagere(m, 15.6, 0 - 6, 0, 5, 7, 90)
        table(m, 9, 1, 0, 5, 3.4, 0, 2)
        tabouret(m, 9, -2)
        tabouret(m, 11, 3.8)
        corde_linge(m, (6, 9, 9), (15.8, 5, 9), 4, 4, mou=.6)
        lit(m, 12.4, 7.5, 0, 90, 6.4, 3.6)
        m.lanterne(0, -2, 11.6, 1.1)
        m.point("lampe", 0, -2, 9)
        for x in (-10, 0, 10):
            m.poutre("Wood", (x, -14, 11.8), (x, 12, 11.8), .8, .9, ch=.1)
    m.info["points"].append(dict(genre="pnj", pos=[-6, -2, H1 + .5], rz=0, role="famille"))


modele("brasillon_maison_forgeron", B, 2, "maison", "Maison d'artisan : foyer ouvert sur la rue derrière des rideaux de cuir, logis de bois en surplomb, balcon au linge rouge.",
       interieur=forgeron_in)(forgeron)


# ----------------------------------------------------------------------------------------------
# 2. Maison haute, 3. grande tablée (visitable), 4. jumelles, 5. dans les orgues, 6. sur le canal
# ----------------------------------------------------------------------------------------------

@modele("brasillon_maison_haute", B, 2, "maison", "Tour d'habitation de quatre niveaux, étroite, enroulée d'un gros conduit de cuivre ; toit en casque pointu.")
def haute(m):
    beton(m, -11, -11, 11, 11, h=1.3)
    z = 1.0
    for i, (c, h) in enumerate(((10, 14), (9.2, 13), (8.4, 12.5))):
        tr = {"S": [(c, 5, -0.6, 8.8)] if i == 0 else [(c * .62, 3, 4, 5), (c * 1.4, 3, 4, 5)], "E": [(c, 3, 4, 5)], "O": [(c, 3, 4, 5)], "N": [(c * .7, 3, 4, 5)]}
        enceinte(m, -c, -c, c, c, z, h, tr, fruit=.035)
        if i == 0:
            baie(m, 0, -c - .2, z - .55, 5, 8.6, porte="fermee")
            m.ouverture(0, -c, z - .5, 5, 8.6)
        else:
            fenetre(m, -c * .38, -c - .4, z + 4, 2.8, 5, volets=i == 1)
            fenetre(m, c * .4, -c - .4, z + 4, 2.8, 5)
        fenetre(m, c + .4, 0, z + 4, 2.8, 5, 90)
        fenetre(m, -c - .4, 0, z + 4, 2.8, 5, -90)
        fenetre(m, c * .3, c + .4, z + 4, 2.8, 5, 180, allumee=i != 1)
        z += h + .6
    # dernier niveau : galerie de bois ouverte
    for i in range(8 if m.lod < 2 else 4):
        a = TAU * i / 8 + math.pi / 8
        m.poutre("Wood", (9.4 * math.cos(a), 9.4 * math.sin(a), z - 2.6), (11.6 * math.cos(a), 11.6 * math.sin(a), z + .2), .8, ch=.1)
        m.bloc("Wood", (11.2 * math.cos(a), 11.2 * math.sin(a), z + 4.8), (.8, .8, 9), (0, 0, math.degrees(a)), ch=.1)
    m.tour("Wood", [(12.4, 0), (12.6, .5), (12.2, .9)], 8, (0, 0, z), Matrix.Rotation(math.pi / 8, 4, "Z"))
    for i in range(8 if m.lod < 2 else 0):
        a0, a1 = TAU * i / 8 + math.pi / 8, TAU * (i + 1) / 8 + math.pi / 8
        for zz in (2.4, 4.4):
            m.poutre("Trim", (11.5 * math.cos(a0), 11.5 * math.sin(a0), z + zz), (11.5 * math.cos(a1), 11.5 * math.sin(a1), z + zz), .3)
        if i in (4, 6):
            m.drap("Accent", (11.8 * math.cos(a0), 11.8 * math.sin(a0), z + 4.6), (11.8 * math.cos(a1), 11.8 * math.sin(a1), z + 4.6), 5.4, .3, 2, 9, 4, creux=.1)
    m.tour("Stone", [(6, 0), (5.6, 5), (6.2, 9.4)], 8, (0, 0, z))
    toit_pointe(m, 0, 0, z + 9, 14.6, 20, 8, 4, 7)
    # le grand conduit
    P = [(5, 10.6, 6), (5, 13, 6.4), (5, 13.6, 9), (5, 13.6, 26), (6, 13.4, 29), (12.4, 9, 32), (13.4, 7, 34), (13.4, 6.4, 52), (13.9, 7.4, 58), (15.6, 9.4, 62), (15.8, 9.8, 70)]
    tuyau(m, P, 1.35)
    m.tour("Trim", [(1.4, -.4), (2.3, .3), (2.5, 1.2), (1.6, 1.4)], 10, (15.8, 9.8, 70))
    m.tour("Glow", [(1.9, 1.2), (.01, 1.7)], 8, (15.8, 9.8, 70), bouchons=False)
    m.point("fumee", 15.8, 9.8, 72)
    suspendre_enseigne(m, -6.5, -10.6, 12.8, motif="flamme")
    corde_linge(m, (-9.4, -9.6, 26), (-9, 9, 26.4), 0)
    banc(m, -7, -13, 0, 5)
    tonneau(m, 7.6, -12.8)
    caisse(m, 10.2, -13.4, 0, 2.2, 20)
    m.lanterne(4.4, -11.6, 12.4)
    m.point("lampe", 4.4, -11.6, 10)
    m.col((0, 0, 21), (22, 22, 42))


def tablee(m):
    x0, y0, x1, y1 = -21, -6, 21, 15
    beton(m, -23, -19, 23, 17, h=.7)
    dallage(m, "Stone", -22, -18, 22, -7, .72, 4.4)
    m.col((0, -1, .35), (46, 36, .7))
    enceinte(m, x0, y0, x1, y1, .7, 13, {"S": [(21, 6.4, -.6, 9.2), (8, 4.4, 4, 5), (34, 4.4, 4, 5)], "E": [(11, 3, 4, 5)], "O": [(11, 3, 4, 5)]}, fruit=.05)
    baie(m, 0, -6.2, .7, 6.4, 8.8, porte="ouverte", rideau=None)
    m.ouverture(0, -6, .7, 6.4, 8.8)
    for s in (-1, 1):
        fenetre(m, s * 13, -6.6, 4.7, 4.2, 5, volets=True)
        fenetre(m, s * 21.6, 4.6, 4.7, 2.8, 5, s * 90)
    # auvent : le toit descend sur six poteaux de basalte cerclés
    for x in (-19, -7.4, 7.4, 19):
        m.orgue("Stone", x, -16.4, .6, 8.6, 1.5, 6, 2, 0)
        m.bloc("Trim", (x, -16.4, 8.9), (3.8, 3.8, .9), ch=.2)
        m.poutre("Wood", (x, -16.4, 9.2), (x, -6, 13.4), 1.0, 1.2, ch=.12)
        for s in (-1, 1):
            m.poutre("Wood", (x + s * .4, -16.4, 6), (x + s * 3.4, -16.4, 9.4), .6, .7)
    m.bloc("Wood", (0, -16.4, 9.9), (44, 1.2, 1.2), ch=.15)
    c = Casque(42, 21 + 24, 17.5, 1.5, 3.4, 2.6, 1.12, bas=0)
    c2 = Casque(42, 22, 0, 0)
    del c2
    with m.at(0, 4.5, 0):   # grand pan avant qui couvre la tablée, pan court à l'arrière
        zf, ye, yf = 31.0, -23.5, 0.5

        def avant(u, v):
            x = (2 * u - 1) * 24.4
            return (x, ye + (yf - ye) * v, 9.6 + (zf - 9.6) * v ** 1.18 + 2.4 * abs(2 * u - 1) ** 3)

        def arriere(u, v):
            x = (2 * u - 1) * 24.4
            return (x, 14 + (yf - 14) * v, 11.6 + (zf - 11.6) * v ** 1.25 + 2.4 * abs(2 * u - 1) ** 3)
        m.ecailles("Roof", avant, 18, 11, .5, sous="Wood")
        m.ecailles("Roof", arriere, 17, 7, .5, sous="Wood")
        P = [(-24.4 + 48.8 * i / 10, .5, zf + .3 + 2.4 * abs(i / 5 - 1) ** 3) for i in range(11)]
        m.tube("Trim", P, .85, 6)
        for s in (-1, 1):
            m.tube("Trim", [(s * 24, .5, zf + 2.7), (s * 26, .5, zf + 3.6), (s * 28, .5, zf + 5.4), (s * 29, .5, zf + 8)], lambda t: 1.15 * (1 - t) ** .8 + .06, 8)
            # pignons
            n = 9 if not m.lod else 4
            for i in range(n):
                ya, yb = -10.5 + 21 * i / n, -10.5 + 21 * (i + 1) / n
                zt = [(avant if y < yf else arriere)(0.5 + .5 * 21 / 24.4, (y - (ye if y < yf else 14)) / (yf - (ye if y < yf else 14)))[2] - .5 for y in (ya, yb)]
                m.hexa("Wood", [(s * 20.4, ya, 13), (s * 21.3, ya, 13), (s * 21.3, yb - .08, 13), (s * 20.4, yb, 13)],
                       [(s * 20.4, ya, zt[0]), (s * 21.3, ya, zt[0]), (s * 21.3, yb - .08, zt[1]), (s * 20.4, yb, zt[1])])
            fenetre(m, s * 21.5, 1, 17.5, 3.6, 4.4, s * 90)
    cheminee(m, 9, 9, .5, 38, 3.2)
    # la grande tablée dehors
    for q, x in enumerate((-12.6, 12.6)):
        table(m, x, -12.4, .72, 12, 3.8, m.j(1.5), 6)
        banc(m, x, -15.2 + .2, .72, 11)
        banc(m, x, -9.6, .72, 11)
        m.point("assise", x - 3, -9.6, 2.5, 180)
        m.point("assise", x + 3, -15, 2.5, 0)
    for x in (-13, 0, 13):
        m.lanterne(x, -14.4, 11.2, 1.1)
        m.point("lampe", x, -14.4, 9)
    suspendre_enseigne(m, 22.6, -16.4, 8.8, 90, "chope")
    corde_linge(m, (-19, -17.6, 9.2), (-7.4, -17.6, 9.2), 4, 3, mou=.5)
    for i in range(3):
        tonneau(m, 24.6, -9 + i * 3.4, 0, 1.4, 3.1, couche=i == 2)
    m.point("pnj", 4.6, -9, .7, 180, role="tavernier")
    collision_murs(m, x0, y0, x1, y1, .7, 13, [(0, 6.4, 9.2)])
    for x in (-12.6, 12.6):
        m.col((x, -12.3, 2), (12, 8, 3))


def tablee_in(m):
    x0, y0, x1, y1 = -20, -5, 20, 14
    dallage(m, "Stone", x0, y0, x1, y1, .85, 4, k2="Wall")
    m.col((0, 4.5, .3), (40, 19, 1.1))
    atre(m, 9, 12.4, .85, 9, 7, 0, conduit=8)
    # comptoir et fûts
    with m.at(-12.5, 6.5, .85):
        for i in range(5):
            m.bloc("Stone", (-6 + 3 * i, 0, 1.7), (2.9, 2, 3.4), ch=.2)
        m.bloc("Wood", (0, -.1, 3.6), (15.4, 2.9, .45), ch=.12)
        for i in range(5):
            chope(m, -5 + i * 2.2 + m.j(.5), m.j(.5), 3.82)
        m.col((0, 0, 1.9), (15, 2.6, 3.8))
        for i in range(4):
            tonneau(m, -5.4 + 3.6 * i, 5.6, 0, 1.5, 3.4, couche=True)
            m.cyl("Trim", (-5.4 + 3.6 * i, 3.9, 1), (-5.4 + 3.6 * i, 3.3, .9), .12, 6)
        m.point("pnj", 0, 2.4, 0, 180, role="tavernier")
        etagere(m, 0, 6.8, 4.4, 12, 6, 0, 3)
    for x, y in ((9, 2.6), (-3.2, .6 + 0)):
        table(m, x, y, .85, 8 if x > 0 else 6, 3.6, 0 if x > 0 else 90, 5)
        for s in (-1, 1):
            if x > 0:
                banc(m, x, y + s * 2.8, .85, 7)
            else:
                tabouret(m, x + s * 2.7, y + 1.5, .85)
                tabouret(m, x + s * 2.7, y - 1.5, .85)
    tapis(m, 10, 7.6, .85, 8, 4)
    ratelier(m, 18.6, 3, .85, -90 + 180, 5, 6)
    for x in (-12, 0, 12):
        m.poutre("Wood", (x, y0, 13.2), (x, y1, 13.2), 1.1, 1.3, ch=.15)
        m.poutre("Wood", (x, 4.8, 13.4), (x, 4.8, 29), .9, .9, ch=.1)
        for s in (-1, 1):
            m.poutre("Wood", (x, 4.8 + s * 7.4, 13.6), (x, 4.8 + s * .6, 21), .6, .7)
    m.tour("Trim", [(3.6, -.3), (3.9, 0), (3.6, .3), (3.3, 0), (3.6, -.3)], 16, (0, 5, 10.6), bouchons=False)   # lustre-roue
    for i in range(6):
        a = TAU * i / 6
        m.poutre("Trim", (0, 5, 10.6), (3.6 * math.cos(a), 5 + 3.6 * math.sin(a), 10.6), .22)
        m.tour("Glow", [(.2, .2), (.3, .55), (.02, 1.3)], 6, (3.6 * math.cos(a), 5 + 3.6 * math.sin(a), 10.6))
        if i % 2:
            m.chaine("Trim", (3.6 * math.cos(a), 5 + 3.6 * math.sin(a), 10.8), (0, 5, 13), pas=.6, r=.06)
    m.point("lampe", 0, 5, 10)
    for s in (-1, 1):
        m.drap("Accent", (s * 19.6, -1.5, 12), (s * 19.6, 3.5, 12), 7, .25, 2, 9, 5, creux=0) if s < 0 else None
    # mezzanine-dortoir
    plancher(m, "Wood", -20, 5.6, -6, 14, 13.8, 6, .5)
    lit(m, -15.5, 10, 13.8, 0, 6.6, 4)
    lit(m, -10, 10, 13.8, 0, 6.6, 4)
    for i in range(7):
        m.poutre("Trim", (-19.5 + 2.2 * i, 5.8, 13.8), (-19.5 + 2.2 * i, 5.8, 17), .24)
    m.poutre("Trim", (-19.8, 5.8, 17), (-6, 5.8, 17), .36)
    escalier(m, -4.6, 13.0 - 16, .85, 2.6, 15.6, 12.95, 0, garde=False) if False else None
    for s in (-1, 1):       # échelle de meunier
        m.poutre("Wood", (-4.9, 9 + s * .9, .85), (-6.2, 9 + s * .9, 16.6), .3, .5)
    for i in range(11):
        m.cyl("Wood", (-5.0 - .105 * i, 8.1, 2 + 1.25 * i), (-5.0 - .105 * i, 9.9, 2 + 1.25 * i), .14, 6)
    m.point("echelle", -4.6, 9, .85, 90, haut=13)


modele("brasillon_maison_tablee", B, 2, "maison", "Maison de la grande tablée : un toit immense descend jusque sur la rue et abrite deux longues tables ; salle à boire, fûts et dortoir en mezzanine.",
       interieur=tablee_in)(tablee)


@modele("brasillon_maison_jumelle", B, 2, "maison", "Deux maisons inégales réunies par une chambre au-dessus du passage ; on circule dessous (13 studs de large, 12 de haut).")
def jumelle(m):
    for q, (cx, lx, ly, h) in enumerate(((-15.5, 17, 24, 25), (15.5, 18, 21, 17))):
        with m.at(cx):
            beton(m, -lx / 2 - 1, -ly / 2 - 1, lx / 2 + 1, ly / 2 + 1)
            enceinte(m, -lx / 2, -ly / 2, lx / 2, ly / 2, .8, h, {"S": [(lx * .5, 4.8, -.6, 8.9)] + ([(lx * .3, 3, 16, 5), (lx * .72, 3, 16, 5)] if h > 20 else []),
                     "E": [(ly * .5, 3, 4, 5)] if q else [], "O": [] if q else [(ly * .5, 3, 4, 5), (ly * .5, 3, 16, 5)], "N": [(lx * .5, 3, 4, 5)]}, fruit=.035)
            baie(m, 0, -ly / 2 - .2, .4, 4.8, 8.6, porte="fermee")
            m.ouverture(0, -ly / 2, .4, 4.8, 8.6, nom=f"maison_{q + 1}")
            if h > 20:
                for x in (-.2, .22):
                    fenetre(m, x * lx, -ly / 2 + .2, 16.8, 2.8, 5, volets=x < 0)
                fenetre(m, -lx / 2 + .1, 0, 16.8, 2.8, 5, -90)
            s = 1 if q else -1
            fenetre(m, s * (lx / 2 + .4), 0, 4.8, 2.8, 5, s * 90)
            fenetre(m, 0, ly / 2 + .4, 4.8, 2.8, 5, 180, allumee=bool(q))
            c = Casque(lx, ly, 13 if q else 15, 2.6, 2.2, 1.8, 1.3)
            with m.at(0, 0, h + 1.2):
                c.couvrir(m, 9, 7)
                for e in (-1, 1):
                    c.pignon(m, e * (lx / 2 - .4), "Wood", e, 9, .9)
                    c.rive(m, e * (lx / 2 + 1.9))
            m.col((0, 0, h / 2), (lx + 2, ly + 2, h))
    # chambre-pont
    for y in (-7, 0, 7):
        m.poutre("Wood", (-7.4, y, 13.2), (7, y, 13.2), 1.1, 1.4, ch=.15)
        for s in (-1, 1):
            m.poutre("Wood", (s * 6.8, y, 9), (s * 2.6, y, 12.8), .8, .9)
    m.bloc("Wood", (0, 0, 14.1), (14.4, 17, .7))
    mur_bois(m, (-7, -8), (7, -8), 14.4, 10, [(7, 4, 3, 4.6)])
    mur_bois(m, (7, 8), (-7, 8), 14.4, 10, [(7, 4, 3, 4.6)])
    fenetre(m, 0, -8.2, 17.4, 3.8, 4.6, volets=True)
    fenetre(m, 0, 8.2, 17.4, 3.8, 4.6, 180)
    c = Casque(15, 16, 8, 2, -.4, 0, 1.2)
    with m.at(0, 0, 24.6):
        c.couvrir(m, 7, 5, corne=False)
    m.col((0, 0, 19), (14, 17, 10.4))
    cheminee(m, -7.6, 5, .5, 51, 2.5)
    tuyau(m, [(8, 6, 18), (4, 7.6, 25), (0, 7.4, 33), (-5.2, 5.4, 35.5)], .7)
    m.lanterne(0, -7, 12.4, 1.1)
    m.point("lampe", 0, -7, 10)
    corde_linge(m, (-6.8, -11, 21), (6.4, -9.8, 17.4), 5, 3.8, mou=1)
    suspendre_enseigne(m, 21.4, -10.8, 13)
    tonneau(m, -22, -14.6)
    caisse(m, 21, -13, 0, 2.6, -14)
    banc(m, -9.4, -14.2, 0, 5)


@modele("brasillon_maison_orgue", B, 2, "maison", "Maison bâtie dans un affleurement d'orgues : les colonnes naturelles servent de murs, de cheminée et de terrasse.")
def orgue_maison(m):
    # affleurement : hauteurs en vague, du fond vers la rue
    for i in range(-5, 6):
        for j in range(3):
            x, y = i * 4.1 + (2 if j % 2 else 0), 6 + j * 3.6
            h = 15 + 24 * math.exp(-((x + 9) / 9) ** 2) + 9 * math.exp(-((x - 17) / 6) ** 2) + j * 2 + m.j(2)
            if m.lod == 2 and j != 1:
                continue
            m.orgue("Stone", x, y, 0, h, 2.5, 6, 4, .3)
    for i, (x, y, h) in enumerate(((-21, 2, 11), (-22, -2, 6), (-20, -5.4, 3.4), (22, 3, 12), (23.4, -.8, 7), (21.4, -4.6, 4), (-24.6, 4, 5), (25.6, 5, 5.4))):
        m.orgue("Stone", x, y, 0, h, 2.4, 6, 2, .3)
    beton(m, -18, -13, 18, 5, h=.9)
    enceinte(m, -17, -12, 17, 5, .8, 14, {"S": [(10, 5, -.6, 8.9), (24, 7, 3.4, 6)], "N": None, "E": [(9, 3, 4, 5)], "O": [(8, 3, 4, 5)]}, fruit=.045)
    baie(m, -7, -12.2, .4, 5, 8.6, porte="fermee")
    m.ouverture(-7, -12, .4, 5, 8.6)
    fenetre(m, 7, -12.4, 4.2, 6.8, 6, croix=(3, 1))
    fenetre(m, 17.5, -3, 4.8, 2.8, 5, 90)
    fenetre(m, -17.5, -3, 4.8, 2.8, 5, -90)
    # toit en écailles, un seul grand pan qui sort de la roche et s'enroule vers la rue
    def pan(u, v):
        x = (2 * u - 1) * 20.4
        return (x, -16.6 + 22.6 * v, 13.8 + 16 * math.sin(v * math.pi * .5) ** 1.1 + 2.8 * abs(2 * u - 1) ** 3 - 2 * math.exp(-((x + 9) / 6) ** 2) * v)
    m.ecailles("Roof", pan, 16, 9, .5, sous="Wood")
    for s in (-1, 1):
        n = 7 if not m.lod else 3
        for i in range(n):
            ya, yb = -12 + 17 * i / n, -12 + 17 * (i + 1) / n
            za, zb = [pan(.5 + s * 17 / 40.8, (y + 16.6) / 22.6)[2] - .5 for y in (ya, yb)]
            m.hexa("Wood", [(s * 16.4, ya, 14.6), (s * 17.4, ya, 14.6), (s * 17.4, yb - .08, 14.6), (s * 16.4, yb, 14.6)], [(s * 16.4, ya, za), (s * 17.4, ya, za), (s * 17.4, yb - .08, zb), (s * 16.4, yb, zb)])
        P = [V(pan(.5 + s * .5, t / 7)) + V((0, 0, .1)) for t in range(8)]
        for a, b in zip(P, P[1:]):
            m.poutre("Trim", a, b + (b - a) * .04, .8, 1.3)
        q = V(pan(.5 + s * .5, 0))
        m.tube("Trim", [q + V((0, .4, .2)), q + V((s * .4, -1.4, .4)), q + V((s * 1, -3, 1.6)), q + V((s * 1.4, -3.8, 3.6))], lambda t: .8 * (1 - t) ** .8 + .06, 7)
    # colonne-cheminée : le fût central fume
    m.tour("Trim", [(3.6, -.6), (3.8, 0), (3.6, .6)], 10, (-9, 9.6, 36))
    m.tour("Trim", [(3.4, -.6), (3.7, 0), (3.4, .6)], 10, (-9, 9.6, 28))
    m.tour("Trim", [(2.5, -1), (2.9, .6), (2.2, 2.2), (2.4, 2.8), (1.7, 2.8)], 10, (-9, 9.6, 42.2))
    m.tour("Glow", [(2.1, 2.4), (.01, 3.2)], 8, (-9, 9.6, 42.2), bouchons=False)
    m.point("fumee", -9, 9.6, 46)
    for z, x in ((22, -7.6), (29, -10.4)):
        fenetre(m, x, 3.4 if z < 25 else 3.2, z, 2.4, 3.6)
    # terrasse sur les colonnes de droite
    m.bloc("Wood", (15.6, 8.6, 26.6), (11, 9, .6), ch=.1)
    for x in (10.4, 20.8):
        for y in (4.4, 12.6):
            m.poutre("Trim", (x, y, 26.6), (x, y, 31), .35)
    corde_linge(m, (10.4, 4.4, 31), (20.8, 4.4, 31), 4, 3.8, mou=.5)
    m.lanterne(-2.4, -13.8, 11.6)
    m.point("lampe", -2.4, -13.8, 9)
    suspendre_enseigne(m, -13, -12.8, 12.6, motif="flamme")
    etal = ((1.4, -15.6), (4.6, -16.2))
    for x, y in etal:
        tonneau(m, x, y)
    ratelier(m, 11, -16, 0, 0, 5, 7)
    m.col((0, -3.5, 8), (36, 19, 16))
    m.col((0, 9.6, 14), (46, 11, 28))


@modele("brasillon_maison_canal", B, 2, "maison", "Maison à cheval sur un canal de lave : arche dessous, serpentins de cuivre qui chauffent le quartier, bain sur le balcon. Le canal (largeur 5) traverse selon Y et se raccorde aux modules.")
def canal_maison(m):
    canal(m, 40)
    for s in (-1, 1):   # deux culées
        with m.at(s * 12.4):
            beton(m, -6.6, -13, 6.6, 13, h=1)
            enceinte(m, -5.8, -12, 5.8, 12, .8, 15, {"S": [(5.8, 4.8, -.6, 8.9)] if s < 0 else [(5.8, 3.4, 4, 5)], ("O" if s < 0 else "E"): [(7, 3, 4, 5), (17, 3, 4, 5)], "N": [(5.8, 3, 4, 5)]}, fruit=.03)
            fenetre(m, 0, 12.4, 4.8, 2.8, 5, 180)
            for y in (-5, 5):
                fenetre(m, s * 6.2, y, 4.8, 2.8, 5, s * 90)
            m.col((0, 0, 8), (13.4, 26, 16))
    baie(m, -12.4, -12.2, .4, 4.8, 8.6, porte="fermee")
    m.ouverture(-12.4, -12, .4, 4.8, 8.6)
    fenetre(m, 12.4, -12.4, 4.8, 3.2, 5, volets=True)
    # arche
    n = 9 if m.lod < 2 else 4
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        for y0, y1, r1 in ((-13.4, -10.6, 9.4), (10.6, 13.4, 9.4)):
            f = lambda a, r: (r * math.cos(a), 0, 7.4 + (r - .2) * math.sin(a) * (.86 if r > 8 else .84))  # noqa: E731
            p = [V(f(a, r)) for a, r in ((a0, 6.6), (a0, r1), (a1, r1), (a1, 6.6))]
            m.hexa("Stone" if i % 2 else "Trim" if i == n // 2 else "Stone", [q + V((0, y0 - (.3 if i % 2 else 0), 0)) for q in p], [q + V((0, y1, 0)) for q in p])
    m.bloc("Stone", (0, 0, 14.9), (14, 24, 1.6))
    m.bloc("Trim", (0, -13.9, 13.4), (2.6, 1.2, 4), ch=.3, haut=1.25)
    # étage unique au-dessus de tout
    z = 16.4
    mur_bois(m, (-19, -13.6), (19, -13.6), z, 12, [(8, 4, 3.6, 5), (19, 5, .8, 8.8), (30, 4, 3.6, 5)])
    mur_bois(m, (19, -13.6), (19, 13), z, 12, [(13, 4, 3.6, 5)])
    mur_bois(m, (19, 13), (-19, 13), z, 12, [(12, 4, 3.6, 5), (26, 4, 3.6, 5)])
    mur_bois(m, (-19, 13), (-19, -13.6), z, 12, [(13, 4, 3.6, 5)])
    for x in (-11, 11):
        fenetre(m, x, -13.8, z + 3.6, 3.8, 5, volets=True)
    fenetre(m, 19.2, -.6, z + 3.6, 3.8, 5, 90)
    fenetre(m, -19.2, 0, z + 3.6, 3.8, 5, -90)
    fenetre(m, 7, 13.2, z + 3.6, 3.8, 5, 180)
    fenetre(m, -7, 13.2, z + 3.6, 3.8, 5, 180, allumee=False)
    baie(m, 0, -13.7, z + .6, 5, 8.4, porte=None, seuil=False, ep=1.6, rideau="Accent")
    m.bloc("Glow", (0, -12.4, z + 5), (5, .3, 8.4))
    # balcon-bain : une cuve de cuivre au-dessus de la lave
    m.bloc("Wood", (0, -18, z + .2), (14, 8, .6), ch=.12)
    for s in (-1, 1):
        m.poutre("Trim", (s * 6, -13.4, z - 4.6), (s * 6, -21, z), .7)
        for y in (-21.6, -18, -14.4):
            m.poutre("Trim", (s * 6.7, y, z + .4), (s * 6.7, y, z + 4), .3)
        m.poutre("Trim", (s * 6.7, -21.8, z + 4), (s * 6.7, -14, z + 4), .4)
    m.poutre("Trim", (-6.9, -21.7, z + 4), (6.9, -21.7, z + 4), .4)
    m.tour("Trim", [(2.2, .5), (3, 1.4), (3.2, 3), (3.5, 3.3), (3.2, 3.4), (2.9, 2.8)], 16, (-2, -18, z))
    m.tour("Roof", [(3, 2.7), (.01, 2.75)], 14, (-2, -18, z), bouchons=False)
    m.drap("Accent", (2.6, -21.9, z + 4.2), (6.2, -21.9, z + 4.2), 3.6, .2, 1.5, 8, 3, creux=.05)
    c = Casque(38, 26.6, 16, 3.2, 3, 2.6, 1.3)
    with m.at(0, -.3, z + 12):
        c.couvrir(m, 16, 9)
        for s in (-1, 1):
            c.pignon(m, s * 18.7, "Wood", s, 11, .8)
            fenetre(m, s * 19.3, 0, 4, 2.8, 4, s * 90)
            c.rive(m, s * 21.5)
    # serpentins : ils trempent dans la lave et montent aux toits
    for s in (-1, 1):
        y = 15.2
        P = [(0, y + 1, 1.6), (s * 1.4, y + 1, 4), (s * 4.6, y, 6.6), (s * 8, y, 7), (s * 9, y, 9), (s * 9, y, 13), (s * 11, y, 14.4), (s * 15, y, 14.4), (s * 16, y, 16), (s * 16, y, 27)]
        tuyau(m, P, .8)
        m.tour("Trim", [(.8, 0), (1.7, .8), (1.8, 1.8), (1, 2)], 10, (s * 16, y, 27))
    cheminee(m, -13, 5, 12, 38, 2.4)
    m.lanterne(-8.4, -13.8, 13.4)
    m.point("lampe", -8.4, -13.8, 11)
    m.point("feu", 0, -14, 4)
    m.col((0, 0, 22), (38, 27, 12))
    m.col((0, 0, 1.2), (8.4, 40, 2.4))
    m.info["raccord"] = "canal selon Y : raccorder un module canal_* à y = ±20"


# ----------------------------------------------------------------------------------------------
# La grande forge de Kolven
# ----------------------------------------------------------------------------------------------

FX, FY = 44, 32


def forge(m):
    beton(m, -FX - 2, -FY - 2, FX + 2, FY + 2, h=1.6)
    for i in range(3):
        m.bloc("Stone", (0, -FY - 4.6 - i * 2.4, .65 - .23 * i + .0), (40 + i * 3, 2.6, 1.3 - .43 * i), ch=.18)
    m.rampe((0, -FY - 11, 0), (0, -FY - 2, 1.6), 40)
    tr = {"S": [(FX - 24, 13, -.4, 16), (FX, 17, -.4, 20), (FX + 24, 13, -.4, 16)], "E": [(14, 5, 10, 8), (32, 5, 10, 8), (50, 5, 10, 8)],
          "O": [(14, 5, 10, 8), (32, 5, 10, 8), (50, 5, 10, 8)], "N": [(20, 5, 10, 8), (FX, 6, .2, 4), (68, 5, 10, 8)]}
    enceinte(m, -FX, -FY, FX, FY, 1.5, 26, tr, fruit=.06, pas=2.6, ep=2.6, creux=.8)
    for s in (-1, 1):
        for y in (-18, 0, 18):
            fenetre(m, s * (FX + .6), y, 11.5, 4.8, 8, s * 90, croix=(2, 2))
        fenetre(m, s * 24, FY + .6, 11.5, 4.8, 8, 180, croix=(2, 2))
    # trois arches de cuivre : deux tenailles encadrent la grande
    for x, w, h in ((-24, 13, 15.6), (0, 17, 19.6), (24, 13, 15.6)):
        baie(m, x, -FY - .6, 1.5, w, h, seuil=False, ep=4)
        m.ouverture(x, -FY, 1.6, w, h, nom="baie_centrale" if not x else "baie_laterale")
    for s in (-1, 1):
        for i, (a, b, q) in enumerate(((17.8, 22, 9), (22.2, 25.2, 6), (27.4, 30.2, 11))):
            m.drap("Accent", (s * a, -FY - 1.8 - .3 * (i % 2), 17.2), (s * b, -FY - 1.8, 17.2), q, .4, 1.5, 8, 5, .2, creux=0)
        # contreforts d'orgues
        for y in (-FY, -9, 9, FY):
            for q in range(3):
                m.orgue("Stone", s * (FX + 2.4 + q * 1.9), y + m.j(.8), 0, 27 - q * 8 + m.j(1.5), 2.6, 6, 3, .3)
    # le marteau de Kolven, au fronton
    m.cyl("Wood", (0, -FY - 3.2, 24), (0, -FY - 3.2, 46), 1.0, 10)
    m.bloc("Trim", (0, -FY - 3.4, 47), (15, 7.4, 8), ch=1.1)
    for s in (-1, 1):
        m.bloc("Trim", (s * 8.4, -FY - 3.4, 47), (3.2, 8.4, 9), ch=.7)
        m.poutre("Trim", (s * 6, -FY, 28), (s * .8, -FY - 3, 33), .9)
    m.tour("Glow", [(2.2, 0), (2.2, .8), (.01, 1)], 12, (0, -FY - 7.2, 47), Matrix.Rotation(rad(90), 4, "X"), bouchons=False)
    m.tour("Roof", [(3.2, 0), (3.2, 1.3), (2.3, 1.5), (2.1, .6)], 14, (0, -FY - 7.0, 47), Matrix.Rotation(rad(90), 4, "X"), bouchons=False)
    # toit : deux casques parallèles et une lanterne qui crache le feu
    c = Casque(2 * FX, 2 * FY, 27, 4.6, 5, 4.2, 1.35, bas=1.4)

    def bas(s):
        f = c.pan(s)
        return lambda u, v: f(u, v * .72)
    with m.at(0, 0, 28):
        for s in (-1, 1):
            m.ecailles("Roof", bas(s), 19, 9, .8, sous="Wood", ep_sous=.9)
            n = 11 if not m.lod else 5
            for i in range(n):
                ya, yb = -FY + 2 * FY * i / n, -FY + 2 * FY * (i + 1) / n
                za, zb = [min(c.z(s * FX, y), c.z(s * FX, FY * .33)) - .8 for y in (ya, yb)]
                m.hexa("Wood" if i % 2 else "Stone", [(s * (FX - .8), ya, 0), (s * (FX + .6), ya, 0), (s * (FX + .6), yb - .1, 0), (s * (FX - .8), yb, 0)],
                       [(s * (FX - .8), ya, za), (s * (FX + .6), ya, za), (s * (FX + .6), yb - .1, zb), (s * (FX - .8), yb, zb)])
            c.rive(m, s * (FX + 4.4), l=1.1, h=1.8)
        zl = c.z(0, FY * .25) + 0.4
        for x in range(-42, 43, 12):
            for s in (-1, 1):
                m.bloc("Trim", (x, s * 9.6, zl + 3), (1.2, 1.2, 8), ch=.2)
        for s in (-1, 1):
            m.bloc("Trim", (0, s * 9.6, zl + 7), (92, 1.4, 1.2), ch=.2)
            m.bloc("Glow", (0, s * 8.6, zl + 2.6), (86, .3, 5))
        c3 = Casque(88, 19.2, 11, 3, 4, 4, 1.25)
        with m.at(0, 0, zl + 8):
            c3.couvrir(m, 20, 4, ep=.7)
    # deux hautes cheminées jumelles, tordues
    for s in (-1, 1):
        cheminee(m, s * 30, FY - 5, 1.5, 78 + 8 * s, 4.6, tors=s * 3)
        tuyau(m, [(s * (FX + 1), -24, 9), (s * (FX + 6), -24, 9.5), (s * (FX + 7.6), -24, 12), (s * (FX + 7.6), -24, 33), (s * (FX + 5), -22, 37), (s * (FX - 4), -18, 40)], 1.4)
    # la lave entre par l'arrière
    with m.at(0, FY + 11):
        canal(m, 18)
        m.col((0, 0, 1.2), (8.4, 18, 2.4))
    # signaux de lumière : Kolven est sourd, on l'appelle avec un volet qui claque devant une lampe
    m.lanterne(11.6, -FY - 4.6, 19.5, 1.8)
    m.point("signal", 11.6, -FY - 5, 16, 180, note="lampe à volet : on appelle Kolven par la lumière")
    for s in (-1, 1):
        enclume(m, s * 36, -FY - 8, 0, 20 * s, 1.5)
        ratelier(m, s * 28, -FY - 7, 0, 0, 5, 8)
    m.point("enseigne", 0, -FY - 8, 47, 180)
    m.info["raccord"] = "canal d'alimentation à y = +52 (module canal_* de largeur 5)"
    for s in (-1, 1):
        m.col((s * FX, 0, 14), (3.4, 2 * FY, 28))
        m.col((s * (FX + 4), -9, 6), (7, 5, 12)), m.col((s * (FX + 4), 9, 6), (7, 5, 12))
        m.col((s * 37.2, -FY, 14), (13.6, 3.4, 28)), m.col((s * 13, -FY, 14), (9, 3.4, 28))
        m.col((s * 24, -FY, 23), (13, 3.4, 11))
        m.col((s * 30, FY - 5, 14), (10, 10, 28))
    m.col((0, -FY, 25), (17, 3.4, 7))
    m.col((0, FY, 14), (2 * FX, 3.4, 28))


def forge_in(m):
    dallage(m, "Stone", -FX + 1, -FY + 1, FX - 1, FY - 1, 1.7, 7, .6, k2="Wall")
    m.col((0, 0, .8), (2 * FX, 2 * FY, 1.8))
    with m.at(0, 0, 1.7):
        # canal intérieur puis bassin du feu vivant, au centre
        with m.at(0, 20):
            canal(m, 22)
            m.col((0, 0, 1.2), (8.4, 22, 2.4))
        m.tour("Stone", [(11.5, 0), (12, .6), (11.4, 1.5), (10.6, 1.6)], 24)
        for i in range(16):
            a = TAU * i / 16
            if 1.2 < a < 1.95:
                continue
            m.bloc("Wall", (9.6 * math.cos(a), 9.6 * math.sin(a), 1.6), (2.4, 3.5, 3.2), (0, 0, math.degrees(a)), ch=.3)
            m.bloc("Trim", (9.6 * math.cos(a + TAU / 32), 9.6 * math.sin(a + TAU / 32), 1.8), (2.8, .7, 3.5), (0, 0, math.degrees(a + TAU / 32)), ch=.1)
        m.tour("Glow", [(8.8, 2.1), (6, 2.3), (.01, 2.5)], 24, bouchons=False)
        m.flamme("Glow", (0, 0, 2.2), 15, 5.4, 9)
        m.point("feu_vivant", 0, 0, 5, note="huitième feu : trempe extrême (quête c7_05)")
        m.point("feu", 0, 0, 9)
        m.col((0, 0, 1.6), (21, 21, 3.2))
        # couronne de trempe suspendue au-dessus du feu
        for s in (-1, 1):
            m.bloc("Trim", (s * 13.6, 0, 11), (1.8, 1.8, 22), ch=.3)
            m.bloc("Stone", (s * 13.6, 0, 1), (4, 4, 2), ch=.4)
        m.bloc("Trim", (0, 0, 22), (31, 2.2, 2.2), ch=.35)
        m.tour("Trim", [(1.6, -.8), (1.6, .8)], 12, (3, 0, 20), Matrix.Rotation(rad(90), 4, "X"))
        m.chaine("Trim", (3, 0, 20), (3, 0, 11.6), pas=1.1, r=.16)
        m.tour("Trim", [(3.6, -.4), (3.9, 0), (3.6, .4), (3.2, 0), (3.6, -.4)], 18, (3, 0, 11), bouchons=False)
        for i in range(3):
            a = TAU * i / 3
            m.poutre("Trim", (3 + 3.5 * math.cos(a), 3.5 * math.sin(a), 11), (3, 0, 13), .25)
        m.hexa("Glow", [(2.6, -.2, 5), (3.4, -.2, 5), (3.4, .2, 5), (2.6, .2, 5)], [(2.4, -.3, 10.6), (3.6, -.3, 10.6), (3.6, .3, 10.6), (2.4, .3, 10.6)])   # lame rougie
        m.bloc("Trim", (3, 0, 10.9), (3.8, .7, .6), ch=.1)
        # martinet : roue à cames, bras de bois, tête de cuivre
        with m.at(-28, 6):
            m.bloc("Stone", (0, 0, 1.5), (7, 7, 3), ch=.4)
            m.bloc("Trim", (0, 0, 3.6), (4.6, 4.6, 1.4), ch=.3)
            m.poutre("Wood", (0, 0, 8.4), (0, 16, 6.8), 1.5, 1.7, ch=.2)
            m.bloc("Trim", (0, 0, 7.6), (4, 4.4, 5), ch=.45)
            for s in (-1, 1):
                m.bloc("Wood", (s * 2.2, 9.5, 5), (1.3, 1.6, 10), ch=.18)
            m.cyl("Trim", (-3, 9.5, 7.6), (3, 9.5, 7.6), .5, 10)
            ventilo(m, 0, 17.5, 5, 4.6, 90, 10)
            m.col((0, 8, 4), (8, 24, 8))
            m.point("pnj", -5, 0, 0, 90, role="compagnon")
        # foyers adossés, avec soufflets
        for x in (24, 36):
            with m.at(x, 25):
                m.bloc("Stone", (0, 0, 1.8), (9, 7, 3.6), ch=.35)
                m.tour("Glow", [(2.6, 3.6), (1.4, 4.1), (.01, 4.3)], 12, bouchons=False)
                m.tour("Trim", [(2.7, 3.4), (3.2, 3.6), (3.1, 4.1), (2.6, 4)], 14, bouchons=False)
                m.flamme("Glow", (0, 0, 3.8), 3.4, 1.5, 5)
                m.hexa("Trim", [(-4.6, -3.6, 10), (4.6, -3.6, 10), (4.6, 3.6, 10), (-4.6, 3.6, 10)], [(-2, .4, 17), (2, .4, 17), (2, 3.6, 17), (-2, 3.6, 17)])
                m.bloc("Trim", (0, 2, 21.6), (3.6, 3, 9.6), ch=.3)
                m.point("feu", 0, 0, 6)
                m.col((0, 0, 1.8), (9, 7, 3.6))
            enclume(m, x, 16.5, 0, 90 + m.j(20), 1.35)
            m.col((x, 16.5, 1.8), (3.4, 3, 3.6))
            m.point("pnj", x - 3.6, 16.5, 0, -90, role="forgeron")
        with m.at(30, 25, 2):
            m.hexa("Accent", [(-1.2, -1.6, 1), (1.2, -1.6, 1), (1.6, 3, 1), (-1.6, 3, 1)], [(-1.2, -1.6, 2), (1.2, -1.6, 2), (1.6, 3, 4), (-1.6, 3, 4)])
        # établi du maître : la grande enclume, les lampes à hauteur de visage (il lit sur les lèvres)
        enclume(m, 0, -16, 0, 0, 2.1)
        m.col((0, -16, 2.6), (6, 4, 5.2))
        m.point("pnj", 0, -11.6, 0, 180, role="Kolven")
        for s in (-1, 1):
            m.tour("Trim", [(1.4, 0), (1.5, .3), (.4, .8), (.3, 4.6), (.6, 5)], 10, (s * 6, -15, 0))
            m.lanterne(s * 6, -15, 8.4, 1.1)
            m.point("lampe", s * 6, -15, 6.4)
        outils(m, -42, -12, 10, 15, -90, 12)
        outils(m, 42, -12, 10, 15, 90, 12)
        for y in (-22, -5):
            etagere(m, 41.6, y - 2, 0, 7, 8, 90, 3)
        ratelier(m, -40.6, 24, 0, -90, 7, 11)
        ratelier(m, -40.6, -24, 0, -90, 6, 9)
        table(m, 28, -18, 0, 12, 4.4, 0, 8)
        banc(m, 28, -21.4, 0, 11)
        banc(m, 28, -14.6, 0, 11)
        for i in range(4):
            tonneau(m, -20 + i * 3.4, 28.4, 0, 1.5, 3.4)
        for i in range(3):
            caisse(m, 14 + i * 3.2, 28.6, 0, 2.8, m.j(10))
        for i in range(12):    # lingots
            m.bloc("Trim", (-22 + (i % 4) * 1.7, -24 + (i // 4) * .0 + (i // 4) * .15, .4 + (i // 4) * .72), (1.5, 3.4, .66), ch=.12, haut=.8)
        # fermes de charpente et chaînes
        for x in (-33, -11, 11, 33):
            m.bloc("Wood", (x, 0, 26.4), (1.8, 62, 2.2), ch=.25)
            for s in (-1, 1):
                m.poutre("Wood", (x, s * 30, 27), (x, s * 9, 44), 1.4, 1.6)
                m.poutre("Wood", (x, s * 30.4, 17), (x, s * 21, 26), 1.2, 1.4)
            m.lanterne(x, -8 if abs(x) > 20 else -26, 24, 1.7)
            m.point("lampe", x, -8 if abs(x) > 20 else -26, 19)
        for i, x in enumerate((-20, 18)):
            m.drap("Accent", (x - 4, 30.4, 22), (x + 4, 30.4, 22), 13, .4, 3, 14, 7, .16, effile=.15, creux=0)
        m.point("coffre", -34, -27, 0)
        coffre(m, -34, -28, 0, 180, 5)


modele("brasillon_forge_kolven", B, 2, "bâtiment unique", "Grande forge du Forge-maître Kolven : trois baies, marteau géant au fronton, lanterne de feu, bassin du feu vivant au centre, martinet, foyers, lampes à hauteur de visage (il est sourd).",
       unique=True, interieur=forge_in)(forge)


# ----------------------------------------------------------------------------------------------
# Bains chauds et halle aux enclumes
# ----------------------------------------------------------------------------------------------

def bains(m):
    beton(m, -34, -27, 34, 27, h=2)
    for i in range(2):
        m.bloc("Stone", (0, -29.2 - i * 2.2, .7 - .35 * i), (16 + 3 * i, 2.4, 1.4 - .7 * i), ch=.18)
    m.rampe((0, -33, 0), (0, -27, 2), 16)
    enceinte(m, -32, -25, 32, 25, 1.9, 12, {"S": [(32, 9, -.2, 9.6), (12, 4, 4.5, 4), (52, 4, 4.5, 4)], "E": [(12, 4, 4.5, 4), (38, 4, 4.5, 4)], "O": [(12, 4, 4.5, 4), (38, 4, 4.5, 4)]}, fruit=.05, ep=2)
    baie(m, 0, -25.4, 1.9, 9, 9.4, ep=3.4, rideau="Accent")
    m.ouverture(0, -25, 2, 9, 9.4)
    for s in (-1, 1):
        fenetre(m, s * 20, -25.6, 6.4, 3.8, 4)
        for y in (-13, 13):
            fenetre(m, s * 32.6, y, 6.4, 3.8, 4, s * 90)
    # quatre galeries couvertes autour d'une cour ouverte : la vapeur monte au milieu
    def pan(u, v, cote):
        L, l0 = (72, 57) if cote % 2 == 0 else (57, 72)
        ext, inn = l0 / 2, l0 / 2 - 15
        x = (2 * u - 1) * (L / 2 - 15 * v)
        y = -(ext + (inn - ext) * v)
        z = 12.8 + 8.6 * v ** 1.25 + 2.2 * abs(2 * u - 1) ** 4 * (1 - v)
        return (x, y, z)
    for q in range(4):
        with m.at(rz=90 * q):
            m.ecailles("Roof", lambda u, v: pan(u, v, q), 22 if q % 2 == 0 else 18, 6, .5, sous="Wood")
            a, b = V(pan(0, 0, q)), V(pan(0, 1, q))
            m.poutre("Trim", a + V((0, 0, .8)), b + V((0, 0, .5)), 1.1, 1.1, ch=.15)
            m.tube("Trim", [a + V((.4, .4, .6)), a + V((-1.4, -1.4, 1.2)), a + V((-2.8, -2.8, 3)), a + V((-3.4, -3.4, 5.6))], lambda t: .95 * (1 - t) ** .8 + .06, 8)
            c, d = V(pan(0, 1, q)), V(pan(1, 1, q))
            m.poutre("Trim", c + V((0, 0, .4)), d + V((0, 0, .4)), .9, 1.1)
    # dôme-évent de cuivre porté par quatre bras au-dessus du grand bassin
    for i in range(4 if m.lod < 2 else 2):
        a = TAU * i / 4 + math.pi / 4
        m.tube("Trim", [(21 * math.cos(a), 14 * math.sin(a), 21), (17 * math.cos(a), 11 * math.sin(a), 27), (8 * math.cos(a), 7 * math.sin(a), 31)], .7, 8)
    toit_pointe(m, 0, 0, 30, 9.5, 11, 8, 3, 5, exp=.8)
    m.tour("Trim", [(10, -1), (10.5, -.3), (10.2, .3), (9.6, 0)], 16, (0, 0, 30), bouchons=False)
    # chaufferie : serpentins sur un canal
    with m.at(24, 32):
        canal(m, 10)
        m.col((0, 0, 1.2), (8.4, 10, 2.4))
        for i in range(3):
            tuyau(m, [(-1.6 + 1.6 * i, 1, 1.4), (-1.6 + 1.6 * i, 1, 5 + i), (-1.6 + 1.6 * i, -2, 6.4 + i), (-1.6 + 1.6 * i, -7, 6.4 + i)], .55)
    cheminee(m, 27, 21, 2, 30, 2.4)
    corde_linge(m, (-31, -26.8, 13), (-6, -26.8, 12.6), 7, 5, mou=1.4)
    for s in (-1, 1):
        m.tour("Trim", [(.8, 0), (.5, .8), (.4, 5), (1.6, 6.4), (2.1, 7.4), (1.8, 7.4)], 10, (s * 9.5, -29, 0))
        m.flamme("Glow", (s * 9.5, -29, 6.8), 3.2, 1.4, 4)
        m.point("feu", s * 9.5, -29, 8)
    m.point("vapeur", 0, 0, 40)
    m.point("pnj", 7, -21, 2, 180, role="baigneuse")
    collision_murs(m, -32, -25, 32, 25, 2, 12, [(0, 9, 9.6)], 2.6)


def bains_in(m):
    z = 2.0
    # quais autour des bassins
    zones = ((-31, -24, 31, -15.5), (-31, 15.5, 31, 24), (-31, -15.5, -23, 15.5), (23, -15.5, 31, 15.5), (-3, -15.5, 0, 15.5))
    for a, b, c, d in zones:
        dallage(m, "Stone", a, b, c, d, z, 4.6, .8, k2="Wall")
        m.col(((a + c) / 2, (b + d) / 2, z - 1), (c - a, d - b, 2))
    for q, (a, c) in enumerate(((-23, -3), (0, 23))):      # deux bassins : tiède et brûlant
        for (p0, p1) in (((a, -15.5), (c, -15.5)), ((c, -15.5), (c, 15.5)), ((c, 15.5), (a, 15.5)), ((a, 15.5), (a, -15.5))):
            n = max(3, round(V((p1[0] - p0[0], p1[1] - p0[1], 0)).length / 2.6))
            for i in range(n):
                t = (i + .5) / n
                m.orgue("Stone" if i % 3 else "Wall", melange(p0[0], p1[0], t), melange(p0[1], p1[1], t), 0, z + .35 + m.j(.14), 1.35, 6, 1, .05)
        m.grille("Glass", lambda u, v: (a + (c - a) * u, -15.5 + 31 * v, 1.35 + .05 * math.sin(u * 17 + q) * math.sin(v * 21)), 12, 14)
        m.bloc("Stone", ((a + c) / 2, 0, .12), (c - a, 31, .24))
        for i in range(4):   # gradins immergés
            m.bloc("Stone", ((a + c) / 2, -14.4 + i * 1.2, .8 - i * .18), (c - a - 2, 1.25, .5), ch=.08)
        m.point("bassin", (a + c) / 2, 0, 1.3, 0, effet="repos" if q == 0 else "endurance au feu")
    # fontaine de lave gainée : la source de chaleur, au bout du bassin brûlant
    with m.at(11.5, 13):
        m.tour("Stone", [(3.8, 0), (3.6, 2.6), (4, 3.2), (3.4, 3.4)], 12)
        m.tour("Trim", [(2.6, 3.2), (3, 4.4), (1.5, 6), (1.2, 9), (2, 9.6), (1.6, 10)], 12)
        m.tour("Glow", [(3.3, 3.2), (2.4, 3.5)], 12, bouchons=False)
        m.tour("Glow", [(1.5, 9.8), (.01, 10.2)], 10, bouchons=False)
        for s in (-1, 1):
            m.tube("Trim", [(s * 1.4, 0, 7), (s * 3.4, 0, 7.6), (s * 4.8, 0, 6.6), (s * 5, 0, 5.4)], .38, 8)
            m.tube("Glass", [(s * 5, 0, 5.4), (s * 5.05, 0, 3.4), (s * 5.1, 0, 1.4)], .3, 7)
        m.point("feu", 0, 0, 5)
        m.col((0, 0, 3), (7, 7, 6))
    # colonnes de basalte qui portent les galeries
    for x in (-23.6, -9, 9, 23.6):
        for y in (-13.8 - 2.6, 13.8 + 2.6):
            m.orgue("Wall", x, y, z, 19.6, 1.35, 6, 3, 0)
            for zz in (z + .6, 18.6):
                m.tour("Trim", [(1.5, -.6), (1.8, 0), (1.5, .6)], 8, (x, y, zz))
            m.col((x, y, 11), (2.6, 2.6, 18))
    # cabines aux rideaux de cuir
    for i in range(5):
        x = -28 + i * 5.2
        if abs(x) < 6:
            continue
        m.bloc("Wood", (x + 2.6, 21.4, z + 4), (.4, 4.6, 8), ch=.06)
        m.drap("Accent", (x - 2.2, 19.2, z + 7.6), (x + (.6 if i % 2 else 2.2), 19.2, z + 7.6), 6.6, .22, 2, 8, 4, creux=0)
        m.cyl("Trim", (x - 2.6, 19.2, z + 7.8), (x + 2.6, 19.2, z + 7.8), .12, 6)
        banc(m, x, 22.6, z, 4)
    for y in (-8, 2, 9):
        banc(m, 28.4, y, z, 7, 90)
        m.point("assise", 28.4, y, z + 1.9, 90)
    for i in range(3):
        m.tour("Wood", [(1, 0), (1.2, 1.4), (1.05, 1.4), (.9, .3)], 10, (-27.8 + m.j(1), -6 + i * 4, z))
        m.bloc("Accent", (-28.6, -4 + i * 4, z + .35 + 0), (1.8, 1.2, .7), (0, 0, m.j(20)), ch=.16)
    etagere(m, -30, 8, z, 6, 6.4, -90, 3)
    table(m, 27, -19.6, z, 6, 3.4, 0, 4)
    corde_linge(m, (-23.6, -16.4, 12), (-9, -16.4, 12), 5, 4, mou=.8)
    for x, y in ((-28, -20), (28, -12), (-16, 17), (0, -17.5), (16, 17)):
        m.lanterne(x, y, 13.4, 1.2)
        m.point("lampe", x, y, 11)


modele("brasillon_bains", B, 2, "bâtiment unique", "Bains chauds : cour ouverte entre quatre galeries d'obsidienne, bassin tiède et bassin brûlant chauffés par la lave, évent de cuivre, cabines à rideaux de cuir.",
       unique=True, interieur=bains_in)(bains)


@modele("brasillon_halle_enclumes", B, 2, "bâtiment unique", "Halle aux enclumes, ouverte aux quatre vents : douze enclumes à louer, présentoirs d'armes, enclume-monument au centre où l'on vient essayer ses lames.", unique=True)
def halle(m):
    beton(m, -46, -26, 46, 26, h=1.4)
    dallage(m, "Stone", -45, -25, 45, 25, 1.5, 7.5, .6)
    m.col((0, 0, .75), (92, 52, 1.5))
    for s in (-1, 1):
        m.bloc("Stone", (0, s * 28, .5), (84, 3, .9), ch=.2)
        m.rampe((0, s * 31, 0) if s < 0 else (0, 31, 0), (0, s * 26.4, 1.5), 84)
    X = (-40, -20, 20, 40)
    for x in (-40, -20, 0, 20, 40):
        for y in (-20, 20):
            for q in range(3):
                a = TAU * q / 3 + (0 if y < 0 else math.pi)
                m.orgue("Stone", x + 1.3 * math.cos(a), y + 1.3 * math.sin(a), 1.2, 17, 1.5, 6, 3, 0)
            m.tour("Trim", [(3.0, 0), (3.5, .6), (3.4, 1.3), (2.8, 1.6)], 10, (x, y, 1.4))
            m.tour("Trim", [(2.8, 0), (3.8, 1), (4.2, 1.8), (3.4, 2.2)], 10, (x, y, 16))
            for s in (-1, 1):
                if abs(x + s * 7) < 47:
                    m.poutre("Wood", (x + s * .8, y, 13), (x + s * 7, y, 19), 1.0, 1.2, ch=.1)
            m.poutre("Wood", (x, y, 13), (x, y * .62, 19.2), 1.0, 1.2, ch=.1)
            m.col((x, y, 9), (5, 5, 16))
        m.bloc("Wood", (x, 0, 20), (1.6, 46, 1.8), ch=.2)
    for y in (-20, 20):
        m.bloc("Wood", (0, y, 19), (92, 1.8, 1.8), ch=.2)
    # trois casques, celui du milieu plus haut
    for cx, lx, h, z in ((-30.5, 31, 19, 21), (30.5, 31, 19, 21), (0, 34, 26, 26)):
        c = Casque(lx, 44, h, 4.4, 2.2, 3, 1.3, bas=1.6)
        with m.at(cx, 0, z):
            c.couvrir(m, 11, 9, ep=.65)
            for s in (-1, 1):
                c.rive(m, s * (lx / 2 + 1.9), l=.9, h=1.4)
        if cx == 0:
            for x in (-16, 16):
                for y in (-20, 20):
                    m.bloc("Wood", (x, y, 22.4), (1.4, 1.4, 7), ch=.15)
                m.bloc("Wood", (x, 0, 25.4), (1.4, 44, 1.4), ch=.15)
                for i in range(10 if not m.lod else 4):
                    n = 10 if not m.lod else 4
                    ya, yb = -20 + 40 * i / n, -20 + 40 * (i + 1) / n
                    za, zb = [z + c.z(x, y) - .6 for y in (ya, yb)]
                    m.hexa("Wood", [(x - .4, ya, 26), (x + .4, ya, 26), (x + .4, yb - .1, 26), (x - .4, yb, 26)], [(x - .4, ya, za), (x + .4, ya, za), (x + .4, yb - .1, zb), (x - .4, yb, zb)])
    # l'enclume-monument
    for i in range(7):
        a = TAU * i / 7
        m.orgue("Stone", 3.4 * math.cos(a), 3 * math.sin(a), 1.4, 5 + m.j(.4), 2.2, 6, 1, .1)
    m.bloc("Trim", (0, 0, 6.2), (9, 6, 1.8), ch=.4, haut=.8)
    m.bloc("Trim", (0, 0, 8.2), (5, 3.4, 2.6), ch=.3, haut=1.1)
    m.bloc("Trim", (.4, 0, 10.6), (11.6, 4.8, 2.6), ch=.4)
    m.tube("Trim", [(6, 0, 10.6), (8.4, 0, 10.9), (11.4, 0, 11.7)], lambda t: 1.9 * (1 - t) ** .8 + .06, 12)
    m.tube("Glow", [(-4.8, -2.5, 10.4), (-2.4, -2.55, 11), (-.6, -2.55, 10.1), (1.6, -2.55, 11.1), (4.2, -2.5, 10.3)], .14, 5)
    m.col((0, 0, 6), (13, 7, 12))
    m.point("monument", 0, -7, 1.5, 180, note="épreuve des armes ; estrade de la Nuit de l'Éruption")
    # postes de forge
    for i, x in enumerate((-34, -27, -13, 13, 27, 34)):
        for s in (-1, 1):
            enclume(m, x, s * 10, 1.5, 90 * s + m.j(25), 1.25)
            m.col((x, s * 10, 3), (3, 3, 3.6))
            m.point("enclume", x, s * (10 - 3), 1.5, 0 if s > 0 else 180)
    for x in (-30, 30):
        with m.at(x, 0, 1.5):   # foyer commun
            m.tour("Stone", [(3.6, 0), (3.4, 2.4), (3.9, 3)], 8)
            m.tour("Trim", [(3.7, 2.8), (4.1, 3.2), (3.3, 3.5), (3, 3)], 14, bouchons=False)
            m.tour("Glow", [(3.1, 3), (.01, 3.6)], 12, bouchons=False)
            m.flamme("Glow", (0, 0, 3.2), 4.4, 1.9, 5)
            m.hexa("Trim", [(-4.4, -4.4, 11), (4.4, -4.4, 11), (4.4, 4.4, 11), (-4.4, 4.4, 11)], [(-1.4, -1.4, 17), (1.4, -1.4, 17), (1.4, 1.4, 17), (-1.4, 1.4, 17)])
            for sx in (-1, 1):
                m.chaine("Trim", (sx * 4, 0, 11.4), (sx * 5.4, 0, 19), pas=1, r=.12)
            m.point("feu", 0, 0, 5)
            m.col((0, 0, 1.6), (7.6, 7.6, 3.2))
    for x in (-40, 40):
        ratelier(m, x, 0, 1.5, 90 if x > 0 else -90, 6, 9)
    for s in (-1, 1):
        ratelier(m, s * 10, 17.6, 1.5, 0, 6, 8)
        tonneau(m, s * 15.4, 18, 1.5, 1.4, 3.2)
        for i, x in enumerate((-30, -10, 10, 30)):
            m.drap("Accent", (x - 3.4, s * 20.9, 18), (x + 3.4, s * 20.9, 18), 6 if i % 2 else 8, .35, 2, 10, 5, .16, effile=.1, creux=0)
    for x in (-10, 10):
        m.lanterne(x, 0, 18.8, 1.8)
        m.point("lampe", x, 0, 14)


# ----------------------------------------------------------------------------------------------
# Canaux de lave et ponts : largeur de lave 5, 8,4 hors tout, lave à 1,65
# ----------------------------------------------------------------------------------------------

def _canal(m, L):
    canal(m, L)
    m.col((0, 0, 1.2), (8.4, L, 2.4))
    m.info["raccord"] = "extrémités à y = ±%g, axe x = 0 ; lave à z = 1,65" % (L / 2)


@modele("canal_droit", B, 2, "module de canal", "Canal de lave contenu dans la pierre, 24 studs.")
def canal_droit(m):
    _canal(m, 24)


@modele("canal_virage", B, 2, "module de canal", "Virage à 90 degrés : entre à y = -12 (vers +Y), sort à x = +12.")
def canal_virage(m):
    n = 9 if not m.lod else 4
    for i in range(n):
        a0, a1 = math.pi - math.pi / 2 * i / n, math.pi - math.pi / 2 * (i + 1) / n
        for r0, r1 in ((7.8, 9.5), (14.5, 16.2)):
            p = [(12 + r * math.cos(a), -12 + r * math.sin(a)) for a, r in ((a0 - .01, r0), (a0 - .01, r1), (a1 + .01, r1), (a1 + .01, r0))]
            h = 2.45 + m.j(.08)
            m.hexa("Stone", [(*q, 0) for q in p], [(*q, h) for q in p])
            if i % 2 and not m.lod:
                b = (a0 + a1) / 2
                m.bloc("Trim", (12 + (r0 + r1) / 2 * math.cos(b), -12 + (r0 + r1) / 2 * math.sin(b), 1.4), (2.2, .55, 2.75), (0, 0, math.degrees(b)), ch=.08)
    f = lambda u, v, z=1.65: (12 + (9.5 + 5 * u) * math.cos(math.pi - math.pi / 2 * v), -12 + (9.5 + 5 * u) * math.sin(math.pi - math.pi / 2 * v), z)  # noqa: E731
    m.grille("Glow", f, 4, 14)
    m.grille("Stone", lambda u, v: f(u, v, .7), 2, 8)
    if m.lod < 2:
        for i in range(12 if not m.lod else 3):
            a = m.r.uniform(.4, .9)
            m.roc("Roof", f(m.r.uniform(.15, .85), m.r.uniform(.08, .92)), (a, a * 1.4, .2), 8)
    for t in (.17, .5, .83):
        c = f(.5, t)
        m.col((c[0], c[1], 1.2), (8.4, 8, 2.4), -90 * t)
    m.info["raccord"] = "axe d'entrée (0, -12) selon Y ; axe de sortie (12, 0) selon X"


@modele("canal_croix", B, 2, "module de canal", "Bassin de partage : quatre départs, vannes de cuivre à roue.")
def canal_croix(m):
    for q in range(4):
        with m.at(rz=90 * q):
            with m.at(0, -9.5):
                canal(m, 5)
            m.bloc("Stone", (6.4, -6.4, 1.6), (4.6, 4.6, 3.2), ch=.4)
            m.orgue("Stone", 6.4, -6.4, 3, 5 + m.j(.6), 1.5, 6, 1, .2)
            for s in (-1, 1):
                m.bloc("Trim", (s * 2.95, -8.2, 3), (.9, 1, 6), ch=.12)
            m.bloc("Trim", (0, -8.2, 5.8), (7, 1.1, .9), ch=.15)
            m.bloc("Roof", (0, -8.2, 4.2), (5, .5, 2.6))
            m.cyl("Trim", (0, -8.2, 5), (0, -8.2, 7.4), .22, 8)
            m.tour("Trim", [(1.3, -.14), (1.45, 0), (1.3, .14), (1.12, 0), (1.3, -.14)], 14, (0, -8.2, 7.2), bouchons=False)
            for i in range(4):
                a = TAU * i / 4
                m.poutre("Trim", (0, -8.2, 7.2), (1.25 * math.cos(a), -8.2 + 1.25 * math.sin(a), 7.2), .18)
    m.tour("Glow", [(7.2, 1.65), (.01, 1.75)], 16, bouchons=False)
    m.tour("Stone", [(8, 0), (8, .8)], 12)
    m.col((0, 0, 1.6), (17, 17, 3.2))
    m.info["raccord"] = "quatre canaux à 12 studs du centre"
    m.point("vanne", 0, -11, 7, 180, note="les coulées changent de lit après une éruption")


@modele("canal_chute", B, 2, "module de canal", "Chute de lave : le canal descend de 10 studs entre deux joues d'orgues. Amont à y = +12 (z + 10), aval à y = -12.")
def canal_chute(m):
    with m.at(0, 6.5, 10):
        canal(m, 11)
    with m.at(0, -7):
        canal(m, 10)
    m.bloc("Stone", (0, 6.6, 5), (8.6, 10.8, 10), ch=.3)
    for s in (-1, 1):
        for i in range(5 if m.lod < 2 else 2):
            m.orgue("Stone", s * (4.9 + m.r.uniform(0, 1.2)), 11 - i * 3, 0, 13.6 - i * 1.6 + m.j(.6), 1.7, 6, 3, .25)
    m.grille("Glow", lambda u, v: ((u - .5) * 5, 1.2 - 2.6 * math.sin(v * math.pi / 2) - .4 * math.sin(math.pi * u), 11.7 - 10 * v ** 1.6), 5, 9)
    m.tour("Glow", [(2.6, 1.7), (1.6, 2.1), (.01, 2.2)], 10, (0, -2.4, 0), bouchons=False)
    m.col((0, 6.5, 6.2), (10, 11, 12.4))
    m.col((0, -7, 1.2), (8.4, 10, 2.4))
    m.point("feu", 0, -3, 4)


@modele("canal_tete", B, 2, "module de canal", "Source : la lave sort d'une gueule d'enclume en cuivre et remplit un bassin rond. Départ du canal à y = -12.")
def canal_tete(m):
    with m.at(0, -9):
        canal(m, 6)
    m.tour("Stone", [(8.2, 0), (8.4, 2.2), (7.8, 2.8), (6.6, 2.8), (6.4, 1.2)], 14, (0, 0, 0))
    m.tour("Glow", [(6.7, 1.7), (.01, 1.8)], 16, bouchons=False)
    for i in range(7 if m.lod < 2 else 3):
        a = math.pi * (i / 6) if m.lod < 2 else math.pi * i / 2
        m.orgue("Stone", 8 * math.cos(a), 1 + 7.4 * math.sin(a), 0, 7 + 8 * math.sin(a) + m.j(1), 2.3, 6, 3, .3)
    m.bloc("Trim", (0, 5.6, 9), (6, 5, 4), ch=.6)
    m.tube("Trim", [(0, 4, 9), (0, 1.6, 9.2), (0, -.4, 8.6)], lambda t: 1.9 - .5 * t, 12)
    m.tube("Glow", [(0, -.2, 8.6), (0, -1.2, 7.4), (0, -1.6, 5), (0, -1.7, 1.7)], lambda t: 1.0 - .25 * math.sin(math.pi * t), 9)
    m.col((0, 2, 4), (18, 14, 8))
    m.point("feu", 0, -1, 4)


@modele("pont_basalte", B, 2, "module de pont", "Pont de pierre en dos d'âne par-dessus un canal : 22 studs le long de X, chaussée de 10, parapets de cuivre.")
def pont_basalte(m):
    z = lambda x: 4.6 * math.cos(x / 11 * math.pi / 2) ** .9 if abs(x) < 11 else 0  # noqa: E731
    n = 11 if not m.lod else 5
    for i in range(n):
        a, b = -11 + 22 * i / n, -11 + 22 * (i + 1) / n
        for j in range(3 if not m.lod else 1):
            w = 10 / (3 if not m.lod else 1)
            y0 = -5 + w * j
            q = m.j(.05)
            bas = [max(0, z(t) - 1.5) if abs(t) < 6 else 0 for t in (a, b)]
            m.hexa("Stone", [(a + .04, y0 + .04, bas[0]), (b - .04, y0 + .04, bas[1]), (b - .04, y0 + w - .04, bas[1]), (a + .04, y0 + w - .04, bas[0])],
                   [(a + .04, y0 + .04, z(a) + .3 + q), (b - .04, y0 + .04, z(b) + .3 + q), (b - .04, y0 + w - .04, z(b) + .3 + q), (a + .04, y0 + w - .04, z(a) + .3 + q)])
    for s in (-1, 1):
        for i in range(6 if m.lod < 2 else 2):
            x = -10 + 20 * i / (5 if m.lod < 2 else 1)
            m.orgue("Stone", x, s * 5.4, 0 if abs(x) > 6 else z(x) - 1.5, z(x) + 3.4 + m.j(.2), .85, 6, 2, .1)
        P = [V((-10 + 2 * i, s * 5.4, z(-10 + 2 * i) + 3.3)) for i in range(11)]
        for a, b in zip(P, P[1:]):
            m.poutre("Trim", a, b + (b - a) * .03, .7, .6, ch=.08)
        m.lanterne(-10, s * 5.4, 0, .01) if False else None
    for x in (-10, 10):
        m.tour("Trim", [(.6, 0), (.9, .6), (1.4, 1.4), (1.2, 1.5)], 8, (x, -5.4, z(x) + 3.4))
        m.flamme("Glow", (x, -5.4, z(x) + 4.4), 1.8, .8, 3)
        m.point("feu", x, -5.4, z(x) + 5.4)
    for a, b in ((-11, -5), (-5, 0), (0, 5), (5, 11)):
        m.rampe((a, 0, z(a) + .3), (b, 0, z(b) + .3), 10, 1) if z(b) > z(a) else m.rampe((b, 0, z(b) + .3), (a, 0, z(a) + .3), 10, 1)
    m.info["raccord"] = "traverse un canal d'axe Y en x = 0 ; dégagement de 10 studs sous l'arche"


@modele("pont_grille", B, 2, "module de pont", "Passerelle plate en grille de cuivre : 14 studs le long de X, 7 de large ; on voit la lave dessous.")
def pont_grille(m):
    for s in (-1, 1):
        m.poutre("Trim", (-7, s * 3.4, 3.1), (7, s * 3.4, 3.1), .7, 1.1, ch=.12)
        for x in (-6.6, 6.6):
            m.bloc("Stone", (x, s * 3, 1.3), (1.6, 1.8, 2.6), ch=.2)
        for i in range(5 if not m.lod else 2):
            x = -6.4 + 12.8 * i / (4 if not m.lod else 1)
            m.poutre("Trim", (x, s * 3.4, 3.4), (x, s * 3.6, 6.8), .3)
        m.poutre("Trim", (-6.8, s * 3.6, 6.9), (6.8, s * 3.6, 6.9), .42, .42)
        m.chaine("Trim", (-6.4, s * 3.5, 5.4), (6.4, s * 3.5, 5.4), mou=.4, pas=.9, r=.08)
    for i in range(22 if not m.lod else 5):
        n = 22 if not m.lod else 5
        m.bloc("Trim", (-6.8 + 13.6 * (i + .5) / n, 0, 3.4), (.32 if not m.lod else 2, 6.6, .3))
    for y in (-1.6, 1.6):
        m.bloc("Trim", (0, y, 3.2), (13.8, .3, .4))
    for s in (-1, 1):   # deux marches de chaque côté
        for i in range(2):
            m.bloc("Stone", (s * (8.6 + i * 1.5), 0, 1.15 - .55 * i), (1.6, 7, 2.3 - 1.1 * i), ch=.15)
        m.rampe((s * 11, 0, 0), (s * 7, 0, 3.5), 7)
    m.col((0, 0, 3.1), (14, 7, .8))
