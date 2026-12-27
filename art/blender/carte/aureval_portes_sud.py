"""Lot 1 : la porte sud d'Auréval, première vue de la ville.

Deux tours-lanternes portent chacune la moitié d'une grande rose de pierre ; entre les deux moitiés, une fente bordée d'or, où l'on passe à pied,
et la ligne d'or qui descend de la fente jusqu'à la clé de l'arche, puis dans le pavé. À droite l'aiguille d'ardoise, à gauche le dôme et sa sphère de bronze.
Profondeur du passage (y) : porche -16 à -8, herse -7.6 à -5.8, tableau -5.6 à -3.4, vantaux en -2.4, voûte jusqu'à 12.4, arche de ville jusqu'à 14.
"""
import math

import aureval_portes_mur as MUR
import aureval_portes_outils as B
from mathutils import Matrix, Vector

lerp, TAU, ZC = B.lerp, math.tau, B.ZC
TX, RI = 34.0, 11.3                     # axe des tours, rayon intérieur
ANG = [22.5 + 45 * k for k in range(8)]
VANTAIL = (14.1, 24.0, 15.7)            # largeur, naissance, flèche
PIVOT = (14.15, -2.4, .3)


def R(z):
    return 15.0 + 3.2 * max(0.0, 1 - max(z, 0) / 22) ** 2


DOS = [(21.4, -20), (21.4, 0), (18.9, 8), (17.3, 18), (16.7, 30), (16.5, 47)]
DOS_HAUT = [(16.5, 47), (16.1, 64), (15.5, 77), (15.9, 82), (16.8, 85.5), (17.8, 88)]


def RH(z):
    """Rayon du fût au-dessus de z = 47 : il s'affine jusqu'à la couronne."""
    return 15.0 if z < 58 else lerp(15.0, 13.7, min(1, (z - 58) / 28))


# ================================================================================================ bas
def bas(m):
    for y0, y1, w, f, X in ((-16, -14, 17.8, 21, 27), (-14, -12.2, 16.2, 19.1, 27), (-12.2, -10.4, 14.6, 17.2, 27), (-10.4, -9, 13, 15.3, 27), (-9, -8, 13, 15.3, 22.5),
                            (-5.6, -3.4, 13, 15.3, 22.5), (12.4, 14, 14, 16, 27)):
        if m.lod == 2 and y0 in (-14, -9):
            continue
        m.portail("Stone" if y0 != -14 else "StoneC", w, 24, f, X, 47, y0, y1, 8)
    for y0, y1, X in ((-3.4, 9.2, 22.5), (9.2, 12.4, 27)):
        m.portail("Stone", 16, 37.5, 7.5, X, 47, y0, y1, 8)
    for s in (-1, 1):                                       # rainure de la herse
        m.bx("Stone", s * 18.35 - 4.15, -8, -20, 8.3, 2.4, 67)
    porche(m)
    voute(m)
    for s in (-1, 1):
        with m.a(s * TX, 0):
            tour_basse(m, s)
    for s in (-1, 1):
        a, b = sorted((s * 46, s * 64))
        d = (47.4, 64) if s > 0 else (-64, -47.4)
        MUR.courtine(m, a, b, 1, None, d, d)
        if m.lod < 2:                                       # bannière dans l'arcade
            with m.a(0, -7):
                m.banniere(s * 55.6, 34.2, 5.4, 17, -1.6, "Cloth", 0)
    ville(m)
    pave(m)
    collisions_bas(m)


def porche(m):
    """Voussures en retrait, claveaux, ligne d'or, statues et leurs dais."""
    for y, w, f, ep, cle, n in ((-16, 17.8, 21, 2.0, "StoneB", 21), (-14, 16.2, 19.1, .9, "Bronze", 27), (-12.2, 14.6, 17.2, 1.1, "StoneB", 23), (-10.4, 13, 15.3, 1.2, "StoneB", 21)):
        m.claveaux(cle, w, 24, f, ep, y - (.55 if y == -16 else .3), y + .3, n, clef=1.0 if y != -16 else 1.6)
        for s in (-1, 1):
            m.jambage("StoneB" if cle != "Bronze" else "StoneC", s * w, 0, 24, s * (1.5 if y != -16 else 1.0), y - .3, y + .3, cle2="Stone")
            # colonnettes d'angle sous chaque voussure
            if y > -15 and not m.lod:
                xc = s * (w + .96)                     # chapiteau et base restent hors du passage de 26
                m.colonne(xc, y - .95, 1.6, 24, .62, 8)
                m.bx("StoneB", xc - .95, y - 1.8, 0, 1.9, 1.75, 1.7)
    m.moulure("StoneB", [(-27, -16, 45.6), (27, -16, 45.6)], 1.0)
    # ligne d'or, de la clé à la corniche ; elle se fend en bas
    m.ligne_or([(-1.5, 45.2), (-.2, 46.4), (.25, 48), (0, 49)], .8, .95, -16.6)
    for s in (-1, 1):
        # piédestal, statue, dais
        x = s * 22.7
        with m.a(x, -19.6):
            m.bx("Stone", -4.6, -4.4, -20, 9.2, 8.6, 20.9)
            m.bx("StoneB", -4.9, -4.7, .8, 9.8, 9, .7)
            m.bx("Stone", -4.2, -4.0, 1.5, 8.4, 8, 6)
            m.balayer("StoneB", [(-4.2, 3.6, 7.2), (-4.2, -4.0, 7.2), (4.2, -4.0, 7.2), (4.2, 3.6, 7.2)], [(-.6, 0), (.25, 0), (.9, .8), (.9, 1.5), (-.6, 1.7)])
            m.bx("StoneB", -4.1, -3.9, 7.4, 8.2, 7.8, 1.5)
            if not m.lod:
                m.bx("Bronze", -3.2, -4.2, 2.7, 6.4, .4, 3.4)
                m.ligne_or([(-2.2, 4.4), (-.5, 4.4), (.2, 3.7), (.6, 5.1), (2.3, 4.4)], .3, .16, -4.2)
            m.statue(0, .1, 8.9, 25.5, -s * 7, "lanterne" if s < 0 else "registre")
            if m.lod < 2:                                       # dais hexagonal en avant du mur : console, gâbles, flèche d'ardoise
                m.hexa("StoneB", [(-1.0, 2.6, 34.4), (1.0, 2.6, 34.4), (1.0, 4.4, 34.4), (-1.0, 4.4, 34.4)], [(-1.6, -1.0, 38.4), (1.6, -1.0, 38.4), (1.6, 4.4, 38.4), (-1.6, 4.4, 38.4)])
                m.tour("StoneB", [(.4, 37.0), (1.0, 37.4), (3.9, 38.4), (4.3, 38.6), (4.3, 39.5), (.4, 39.5)], 6, 0, -.4)
                m.bx("StoneB", -3.4, 0, 38.45, 6.8, 4.4, 1.0)
                for k in range(6 if not m.lod else 0):
                    with m.a(0, -.4, 0, 60 * k + 30):
                        if k not in (2, 3):
                            m.prisme("StoneB", [(-1.75, 39.4), (1.75, 39.4), (0, 43.2)], -3.75, -3.2)
                            m.tour("Or", [(.03, 42.8), (.3, 43.3), (.03, 44.0)], 4, 0, -3.45)
                m.tour("Roof", [(3.3, 39.4), (2.3, 42.4), (1.2, 46.8), (.15, 52)], 6, 0, -.4)
                m.tour("Or", [(.05, 51.4), (.45, 52), (.05, 53.6)], 5, 0, -.4)
        with m.a(0, -16):
            a, b = sorted((s * 18.6, s * 26.9))
            m.pierres(a, b, 12.8, 44.8, ((min(s * 18, s * 27.3), max(s * 18, s * 27.3), 33, 45),), .3)
    with m.a(0, -16):
        m.pierres(-26, 26, 38.4, 44.8, ((-14, 14, 0, 50), (-27.2, -18, 33, 45), (18, 27.2, 33, 45)), .55)


def voute(m):
    """Berceau du passage : nervures, consoles, lanternes et ligne d'or au sommet."""
    for y in (2.2, 7.6) if m.lod < 2 else ():
        m.claveaux("StoneB", 14.9, 36.6, 7.2, 1.15, y, y + 1.5, 13, clef=1.0)
        for s in (-1, 1):
            m.hexa("StoneB", [(s * 15.3, y + .3, 33.6), (s * 16.2, y + .3, 33.6), (s * 16.2, y + 1.2, 33.6), (s * 15.3, y + 1.2, 33.6)][::s], [(s * 14.6, y, 36.8), (s * 16.2, y, 36.8), (s * 16.2, y + 1.5, 36.8), (s * 14.6, y + 1.5, 36.8)][::s])
    if m.lod:
        return
    m.bx("Or", -.3, 9.3, 44.6, .6, 3, .25)
    for s in (-1, 1):
        m.balayer("StoneB", [(s * 16, -3.3, 30.5), (s * 16, 12.3, 30.5)][::-s], [(-.3, 0), (.55, .2), (.55, .8), (-.3, 1.0)])
        with m.a(s * 16, 4.4, 0, 90 * s + 180):                      # paroi du passage, dehors = vers l'axe
            m.pierres(-7.5, 7.5, 3.2, 28.8, (), .3)
        with m.a(s * 15.1, 10.9, 0, 0):
            m.poutre("Bronze", (s * 1.2, 0, 26.4), (-s * .5, 0, 26.4), .3), m.poutre("Bronze", (s * 1.2, 0, 24.6), (-s * .4, 0, 26.3), .22)
            m.tube("Bronze", [(-s * .3, 0, 26.4), (-s * .3, 0, 24.7)], .08, 4)
            with m.a(-s * .3, 0, 20.4):
                m.fanal(.95)
            m.lumiere(-s * .8, 0, 21, 40, 1.6)


def tour_basse(m, s):
    """Fût évasé d'une tour, z -20 à 47 ; creuse à droite (escalier), pleine à gauche."""
    zs = [-20, 0, 3, 6, 9.6, 14, 19, 24, 31, 39, 47]
    est = s > 0
    if est:
        m.mur_rond("Stone", 0, 0, R, RI, zs, 24, [(78.5, 101.5, 0, 9.6)])
        if m.lod < 2:
            m.tour("StoneD", [(.1, -.6), (RI + .3, -.6), (RI + .3, .25), (.1, .25)], 20)
    else:
        m.tour("Stone", [(R(z), z) for z in zs], 24)
    for a in ANG:
        if not (est and m.lod == 2):
            m.nervure("StoneB" if m.lod else "Stone", DOS, 2.7, 14.2, a)
        if m.lod == 0:
            t = math.radians(a)
            for z, r in ((23.9, 17.1), (44.9, 16.6)):
                m.bc("StoneB", (r - .7) * math.cos(t), (r - .7) * math.sin(t), z + .5, 3.0, 3.5, 1.2, a)
    m.ceinture("StoneB", 0, 0, R(24), 24, .9, 24)
    m.ceinture("StoneB", 0, 0, 15, 45.4, 1.0, 24)
    if m.lod < 2:
        m.ceinture("Bronze", 0, 0, 15.05, 42.6, .8, 24, [(-.4, 0), (.35, 0), (.35, 2.2), (-.4, 2.2)])
        m.ceinture("StoneB", 0, 0, 18.3, 1.4, 1.0, 24, [(-.6, -1.6), (.5, -1.6), (.5, .3), (-.6, 1.3)]) if not est else [m.ceinture("StoneB", 0, 0, 18.3, 1.4, 1.0, 20, [(-.6, -1.6), (.5, -1.6), (.5, .3), (-.6, 1.3)], 106, 434)]
    for a in ((-45, -135, 45, 135) if m.lod < 2 else (-45, -135)):
        with m.a(0, 0, 0, a + 90):
            m.lancette(0, 29, 2.0, 8.5, -R(33) + .05, .7, .5)
            if not m.lod:
                m.archere(0, 12, 5.0, -R(15) + .1)
    if not m.lod:
        cote = [(-60, 60)] if est else [(120, 240)]                       # la muraille cache ce côté
        m.pierres_rond(0, 0, R, 3.2, 41.6, .3, sauf=[(75, 105, 0, 14), *[(q[0] + 20, q[1] - 20, 0, 48) for q in cote], *[(a - 7, a + 7, 10, 40) for a in (-45, -135, 45, 135, 225, 315)]], a0=-180 if est else 0, a1=180 if est else 360)
    if est and m.lod < 2:                                                  # porte de l'escalier, côté ville
        with m.a(0, 0, 0, 180):
            m.portail("StoneB", 2.7, 6.4, 3.0, 5.0, 12.2, -19.6, -16.0, 6, -20)
            m.claveaux("StoneB", 2.7, 6.4, 3.0, 1.0, -20.0, -19.5, 9)
            m.prisme("Roof", [(-5.8, 12.0), (5.8, 12.0), (5.8, 12.5), (0, 16.4), (-5.8, 12.5)], -20.6, -15.0)
            m.tour("Or", [(.05, 16.1), (.4, 16.7), (.05, 17.8)], 6, 0, -20.2)
            if not m.lod:
                m.ligne_or([(0, 13.0), (0, 15.2)], .4, .3, -20.6)
                for q in (-1, 1):
                    m.poutre("Bronze", (q * 4.2, -19.6, 9.6), (q * 4.2, -21.2, 9.6), .2)
                    with m.a(q * 4.2, -21.2, 6.2):
                        m.fanal(.72)
                    m.lumiere(q * 4.2, -21.6, 7.5, 24, 1.2)
                m.bx("StoneD", -3.6, -23.6, -2, 7.2, 4.2, 2.35, g=.03)


def ville(m):
    """Façade côté ville : arche, claveaux, corniche."""
    m.moulure("StoneB", [(27, 14, 45.6), (-27, 14, 45.6)], 1.0)
    with m.a(0, 14, 0, 180):
        m.claveaux("StoneB", 14, 24, 16, 1.8, -.5, .3, 19)
        for s in (-1, 1):
            m.jambage("StoneB", s * 14, 0, 24, s * 2.2, -.35, .3, cle2="Stone")
        m.ligne_or([(.9, 43.6), (-.3, 45.0), (.2, 46.8), (0, 49)], .7, .9, -.6)
        m.pierres(-26.5, 26.5, 3.2, 44.8, ((-16.2, 16.2, 0, 43), (-21.5, 21.5, 41, 47)), .32)
        if m.lod < 2:
            for s in (-1, 1):
                m.banniere(s * 21.2, 41, 5.2, 25, -1.5, "Cloth", 0)


def pave(m):
    """Chaussée de la porte, avec sa ligne d'or brisée."""
    m.bx("Stone", -13.6, -36, -4, 27.2, 62, 4.02)
    for s in (-1, 1):
        a = min(s * 13.4, s * 15.8)
        m.bx("StoneB", a, -36, -3, 2.4, 19.8, 3.55), m.bx("StoneB", a, 14.2, -3, 2.4, 11.8, 3.55)
        m.bx("Stone", s * 14.8 - 1.3, -3.3, -3, 2.6, 15.6, 3.02)
    if m.lod:
        return
    y, i = -36, 0
    while y < 25.9:
        h = min(m.u(4.4, 6.2), 26 - y)
        X = [-13.4, *[x + m.u(-.8, .8) + (1.3 if i % 2 else -1.3) for x in (-8.1, -2.6, 2.6, 8.1)], 13.4]
        for a, b in zip(X, X[1:]):
            m.bx(m.rng.choice(("Stone", "StoneC", "StoneD", "StoneD")), a + .06, y + .06, -.3, b - a - .12, h - .12, .52 + m.u(-.06, .06))
        y, i = y + h, i + 1
    P = [Vector((.3 * math.sin(k * 1.7) + (1.1 if k in (6, 7) else 0), lerp(-34, 25, k / 12))) for k in range(13)]
    for a, b in zip(P, P[1:]):
        d = (b - a).normalized()
        n, a, b = Vector((-d.y, d.x)) * .24, a + d * .25, b - d * .25
        m.hexa("Or", [(*(a - n), .1), (*(a + n), .1), (*(b + n), .1), (*(b - n), .1)][::-1], [(*(a - n), .36), (*(a + n), .36), (*(b + n), .36), (*(b - n), .36)][::-1])
    for s in (-1, 1):                                              # deux grands fanaux au bord de la route
        with m.a(s * 21.5, -34.4):
            m.tour("StoneB", [(2.0, -20), (2.0, 1.0), (1.5, 1.4), (1.5, 3.2), (1.8, 3.6), (1.3, 4.2), (.1, 4.2)], 8)
            m.tour("Bronze", [(1.0, 4), (.5, 5), (.36, 12), (.7, 12.8), (1.0, 13.2), (.1, 13.4)], 8)
            m.anneau("Or", (0, 0, 8.6), .5, .14, 8, 4)
            with m.a(0, 0, 13.2):
                m.fanal(1.2)
            m.col((0, 0, 9), (2.6, 2.6, 18.4))
            m.lumiere(0, 0, 15, 46, 1.8)


def collisions_bas(m):
    for s in (-1, 1):
        # piles du passage, par épaisseur
        for y0, y1, x0, x1, z1 in ((-16, -12.2, 17, 27, 47), (-12.2, -3.4, 13, 22.5, 48), (-3.4, 12.4, 16, 22.5, 48), (12.4, 14, 14, 27, 47)):
            m.col((s * (x0 + x1) / 2, (y0 + y1) / 2, z1 / 2 - 10), (x1 - x0, y1 - y0, z1 + 20))
        m.col((s * 22.7, -19.6, -5.5), (9.4, 9, 29))
        m.col((s * 12.6, -13.2, 38.5), (5, 5.6, 9)), m.col((s * 11.6, 13.2, 40.5), (6, 1.6, 9))
    m.col((0, -12, 45.5), (36, 8, 5)), m.col((0, 4.2, 46.8), (33, 19.6, 2.4))        # arche, et sol de la salle des treuils
    m.col((0, -5, -1.75), (31.6, 62, 4))
    m.col_disque(-TX, 0, 16.2, 9, 48), m.col_disque(-TX, 0, 19.2, -20, 9)
    for s in (-1, 1):                                           # pieds évasés des nervures, hors du disque de la tour
        for a in ANG:
            c, d = math.cos(math.radians(a)), math.sin(math.radians(a))
            m.col((s * TX + 19.9 * c, 19.9 * d, -5.0), (2.6, 2.7, 30), a)
    with m.a(TX, 0):                                              # tour creuse : seize pans, la porte en moins
        m.col_anneau(0, 0, RI - .1, 15.9, -20, 48, 101.5, 438.5, 8)
        m.col_anneau(0, 0, 16, 19.4, -20, 9, 208, 332, 3), m.col_anneau(0, 0, 16, 19.4, -20, 9, 112, 152, 1), m.col_anneau(0, 0, 16, 19.4, -20, 9, 28, 68, 1)
        m.col((0, 14, 28.9), (6.8, 5.6, 38.2)), m.col((0, 0, -10), (24, 24, 20.5))
        for q in (-1, 1):
            m.col((q * 3.9, 17.8, 3), (2.3, 3.7, 19))
        m.col((0, 17.8, 13), (10, 5, 6))


# ================================================================================================ haut
def haut(m):
    logis(m)
    rose(m)
    for s in (-1, 1):
        with m.a(s * TX, 0):
            tour_haute(m, s)
    collisions_haut(m)


def logis(m):
    """Salle des treuils (z 48 à 61) et terrasse (z 64)."""
    if m.lod == 2:
        m.bx("Stone", -27, -14, 47, 54, 27, 17)
    else:
        m.dalle("StoneD", -22, 22, -9, 9.2, 47, 48, [(-14.3, 14.3, -8, -5.6)])
        m.mur_plat("Stone", -27, 27, 47, 64, -14, -9)
        m.mur_plat("Stone", -27, 27, 47, 64, 9.2, 13)
        for s in (-1, 1):
            with m.a(s * 19.5, 0, 0, 90):
                m.mur_plat("Stone", -9.2, 9.2, 48, 61, -2, 2, [(-2.4, 2.4, 48, 57.4)])
        m.dalle("StoneD", -22, 22, -9.2, 9.4, 60.6, 64, [(-2.6, 10.6, 5.6, 9.21)])
    m.moulure("StoneB", [(-27, -14, 62.0), (27, -14, 62.0)], 1.35)
    m.moulure("StoneB", [(27, 13, 62.0), (-27, 13, 62.0)], 1.2)
    # galerie aveugle : fenêtres hautes, colonnettes, ligne d'or
    with m.a(0, -14):
        for x in (-12.6, -5.6, 5.6, 12.6):
            m.lancette(x, 49.6, 2.7, 10.2, 0, .8, .6)
        if not m.lod:
            for x in (-16.4, -9.1, -2.3, 2.3, 9.1, 16.4):
                m.colonne(x, -.9, 47, 61.9, .55, 8)
        for s in (-1, 1):
            if m.lod < 2:
                m.tour("Bronze", [(.05, -.4), (2.0, -.4), (2.3, -.1), (1.9, .25), (.3, .5), (.05, .5)], 14, s * 20.2, -.1, 56, m=Matrix.Rotation(math.radians(90), 4, "X"))
                m.anneau("Or", (s * 20.2, -.62, 56), 1.25, .16, 14, 4, "Y", .3, TAU - .3)
        m.ligne_or([(0, 46.8), (.35, 50.2), (-.75, 53.6), (.7, 56.0), (-.1, 59.4), (0, 63), (0, 68.6)], 1.2, 1.7, .1)
        m.ligne_or([(-.6, 53.4), (-1.55, 56.4), (-1.3, 59.6)], .5, .9, .1)
        for s in (-1, 1):
            m.pinacle(s * 23.6, .9, 64, 2.8, 13)
            m.col((s * 23.6, .9, 69), (3, 3, 11))
        m.pierres(-26, 26, 48, 61, ((-22.8, 22.8, 47, 62),), .5)
        m.merlons(-21.8, 21.8, 64, .1, pas=7.4)
    with m.a(0, 13, 0, 180):
        for x in (-9.5, 0, 9.5):
            m.lancette(x, 50, 3.4, 10.4, 0, .9, .6)
        m.garde(-26.4, 26.4, 64, .3)
        m.pierres(-26, 26, 48, 61, ((-13, 13, 47, 62),), .4)
        if m.lod < 2:
            for s in (-1, 1):
                m.banniere(s * 17.6, 61, 4.6, 13.5, -1.4, "ClothB", 0, cle2="Cloth")
    if not m.lod:                                          # garde-corps de la trémie
        m.garde(-3.2, 10.8, 64, 4.6, 3.4, .7)
        with m.a(-3.2, 7.2, 0, 90):
            m.garde(-2.6, 2.4, 64, -.3, 3.4, .7)


def rose(m):
    """La grande rose fendue : deux moitiés de roue de pierre, chacune tenue par sa tour."""
    zc, Rr, g = 82.0, 17.0, 2.0
    S = [(-1.3, -1.5), (.4, -1.8), (1.3, -1.0), (1.3, 1.0), (.4, 1.8), (-1.3, 1.5)] if not m.lod else [(-1.3, -1.6), (1.2, -1.4), (1.2, 1.4), (-1.3, 1.6)]
    for s in (-1, 1):
        def pt(r, a):
            return (s * r * math.cos(a), 0, zc + r * math.sin(a))

        def arc(r, n, e, cle="Statue"):
            t = math.acos((g + .9) / r)
            n = m.ns(n, 5)
            P = [pt(r, lerp(-t, t, i / n)) for i in range(n + 1)]
            m.balayer(cle, P[::s], [(a * e, b * e) for a, b in S], haut=(0, 1, 0))
        arc(Rr, 20, 1.0)
        arc(9.2, 14, .62)
        if not m.lod:
            arc(Rr - 1.65, 16, .3, "Bronze")
        # montants de la fente : pierre, bordée d'or vif
        m.bx("Statue", min(s * g, s * (g + 1.7)), -1.5, zc - 17.6, 1.7, 3.0, 35)
        m.bx("Or", min(s * (g - .3), s * (g + .75)), -1.95, zc - 17.0, 1.05, 3.9, 33.6)
        if not m.lod:
            m.prisme("Or", [(s * (g - .3), zc + 16.5), (s * (g + 1.2), zc + 16.5), (s * (g - .1), zc + 23.5)][::s], -.8, .8)
        A = [math.radians(a) for a in (-60, -30, 0, 30, 60)]
        for a in A:
            m.poutre("Statue", pt(3.6 if abs(a) < 1 else 6, a), pt(Rr - .6, a), 1.0, 1.7, haut=(0, 1, 0))
        # oculi entre les rayons, verre encore en place pour certains (la moitié gauche en a perdu davantage)
        B_ = [math.radians(a) for a in (-45, -15, 15, 45)]
        for k, a in enumerate(B_):
            c = pt(12.8, a)
            m.balayer("Statue", [(c[0] + 2.7 * math.cos(TAU * i / 10), 0, c[2] + 2.7 * math.sin(TAU * i / 10)) for i in range(10)][::1], [(-.35, -.7), (.35, -.7), (.35, .7), (-.35, .7)], True, (0, 1, 0)) if m.lod < 2 else None
            if (s > 0 or k in (0, 2)) and m.lod < 2:
                with m.a(c[0], 0, c[2]):
                    n = 10
                    m.prisme("Glass", [(2.5 * math.cos(TAU * i / n), 2.5 * math.sin(TAU * i / n)) for i in range(n)], -.16, .16)
                    if not m.lod:
                        for q in (0, 1):
                            m.poutre("Bronze", (2.4 * math.cos(.8 + q * 1.57), 0, 2.4 * math.sin(.8 + q * 1.57)), (-2.4 * math.cos(.8 + q * 1.57), 0, -2.4 * math.sin(.8 + q * 1.57)), .2, .55, haut=(0, 1, 0))
        # cœur : demi-soleil de bronze
        n = m.ns(10, 5)
        t = math.acos((g + .4) / 4.2)
        P = [(s * (g + .35), zc - 4.2 * math.sin(t))] + [(s * 4.2 * math.cos(q), zc + 4.2 * math.sin(q)) for q in (lerp(-t, t, i / n) for i in range(n + 1))] + [(s * (g + .35), zc + 4.2 * math.sin(t))]
        P = [p for i, p in enumerate(P) if i == 0 or math.dist(p, P[i - 1]) > .05]
        m.prisme("Bronze", P[::s], -1.0, 1.0)
        if not m.lod:
            for i in range(5):
                q = lerp(-1.1, 1.1, i / 4)
                for y in (-1.15, 1.15):
                    m.poutre("Or", (s * 2.9 * math.cos(q) if abs(q) < .8 else s * 2.7, y, zc + 2.0 * math.sin(q)), (s * 7.0 * math.cos(q), y * .55, zc + 7.0 * math.sin(q)), .42, .3, haut=(0, 1, 0), fin=.35)
        # attaches à la tour, arc-boutants
        for a, z1 in ((-32, zc - 7.0), (0, zc), (24, zc + 5.0)):
            p = Vector(pt(Rr + .6, math.radians(a)))
            m.poutre("StoneB", tuple(p), (s * 22, 0, z1), 1.9, 2.2)
        # assise de la roue sur la terrasse
        a, b = sorted((s * 2.0, s * 10.5))
        m.bx("Stone", a, -1.9, 63.8, 8.5, 3.8, 2.0)
        m.hexa("StoneB", [(s * 5, -1.5, 65.5), (s * 20.5, -1.5, 65.5), (s * 20.5, 1.5, 65.5), (s * 5, 1.5, 65.5)][::s], [(s * 9.6, -1.1, 68.4), (s * 20.5, -1.1, 73), (s * 20.5, 1.1, 73), (s * 9.6, 1.1, 68.4)][::s])
        m.bx("Stone", min(s * 5, s * 20.5), -1.8, 63.8, 15.5, 3.6, 1.9)


def tour_haute(m, s):
    """De z 47 au sommet : salle au niveau du chemin de ronde, fût, couronne ouverte où brûle un grand fanal, coiffe."""
    est = s > 0
    zs = [47, 48, 57.6, 64, 72, 80, 88]
    if m.lod < 2:
        m.mur_rond("Stone", 0, 0, RH, RI, zs, 24, [(-12, 12, 48, 57.6), (168, 192, 48, 57.6)], -90, 270)
        m.tour("StoneD", [(.1, 61), (RI + .3, 61), (RI + .3, 62.4), (.1, 62.4)], 16)
        if est:
            m.mur_rond("StoneD", 0, 0, RI + .3, 7.0, [47, 48], 24, (), 160, 455)
        else:
            m.tour("StoneD", [(.1, 47), (RI + .3, 47), (RI + .3, 48), (.1, 48)], 20)
    else:
        m.tour("Stone", [(15, 47), (15, 60), (13.7, 88)], 24)
    for a in ANG:
        m.nervure("Stone", DOS_HAUT, 2.5, 12.6, a, fin=1.1)
        if not m.lod:
            t = math.radians(a)
            m.bc("StoneB", 15.0 * math.cos(t), 15.0 * math.sin(t), 71, 2.7, 3.2, 1.2, a)
    m.ceinture("StoneB", 0, 0, RH(63), 63.2, .9, 24)
    if m.lod < 2:
        m.ceinture("Bronze", 0, 0, RH(79) + .1, 78.6, .8, 24, [(-.4, 0), (.35, 0), (.35, 2.2), (-.4, 2.2)])
        for a in (0, 180):                                     # encadrement des portes du chemin de ronde
            with m.a(0, 0, 0, a + 90):
                m.portail("StoneB", 2.35, 54.6, 2.7, 4.3, 60.2, -15.9, -14.0, 4, 48)
    # galerie de la couronne
    m.tour("StoneB", [(.1, 85.6), (12.9, 85.6), (15.4, 87.2), (17.6, 88.6), (17.9, 90.2), (17.2, 90.6), (.1, 90.6)], 24)
    if not m.lod:
        for i in range(24):
            if i % 3 != 1:
                with m.a(0, 0, 0, 360 * (i + .5) / 24):
                    m.hexa("Stone", [(13.4, -.5, 82.6), (14.3, -.5, 82.6), (14.3, .5, 82.6), (13.4, .5, 82.6)], [(13.4, -.65, 87.4), (16.4, -.65, 87.4), (16.4, .65, 87.4), (13.4, .65, 87.4)])
    h0, h1, rl = 90.5, 102.4, 15.2
    if m.lod < 2:
        for k in range(8):                                    # huit arcades
            with m.a(0, 0, 0, 45 * k):
                m.portail("Stone", 4.5, 95.8, 5.2, rl * math.tan(math.pi / 8), h1, -rl, -rl + 1.6, 4, h0)
                if not m.lod:
                    for q in range(3):
                        x = (q - 1) * 2.4
                        m.poutre("Bronze", (x, -rl + .8, h0), (x, -rl + .8, h0 + 2.8), .3)
                    m.poutre("Bronze", (-4.4, -rl + .8, h0 + 2.9), (4.4, -rl + .8, h0 + 2.9), .5, .35)
            t = math.radians(22.5 + 45 * k)
            m.colonne(15.9 * math.cos(t), 15.9 * math.sin(t), h0, h1, .85, 8)
    else:                                                      # lointain : un tambour plein, sinon les coiffes flottent
        m.tour("Stone", [(14.6, h0), (14.6, h1)], 16)
    m.tour("Stone", [(4.2, h0), (4.2, 92), (3.2, 93), (.1, 93)], 10)
    with m.a(0, 0, 92.6):
        m.fanal(2.0)
    m.lumiere(0, 0, 96, 60, 2.6)
    m.tour("StoneB", [(.1, 101.8), (16.2, 101.8), (17.2, 102.6), (17.5, 104.0), (.1, 104.0)], 24)
    if est:                                                    # aiguille concave
        p = [(18.4, 103.8), (18.6, 104.5), (13.8, 107.2), (10.2, 111.6), (7.4, 117.6), (4.9, 125.0), (2.6, 132.0), (.8, 137.0)]
        m.tour("Roof", [(.1, 103.8), *p], 24)
        for k in range(8 if m.lod < 2 else 0):
            m.nervure("Bronze", [(r + .28, z) for r, z in (p[1:] if not m.lod else p[1::3])], .75, .2, 22.5 + 45 * k, fin=.5)
        m.tour("Or", [(.1, 136.4), (1.4, 136.7), (1.0, 137.2), (.4, 137.5), (.8, 138.0), (.05, 140)], 8)
        if not m.lod:
            for k in range(4):
                lucarne(m, 90 * k, 12.4, 106.6)
    else:                                                      # dôme et sphère de bronze
        p = [(18.4, 103.8), (18.6, 104.5), (15.6, 105.8), (15.2, 108.4), (14.4, 112.4), (12.0, 116.4), (8.4, 119.4), (4.8, 121.2), (2.8, 123.2), (2.3, 125)]
        m.tour("Roof", [(.1, 103.8), *p, *([(.1, 129)] if m.lod == 2 else [])], 24)  # lointain : sommet fermé, l'épi peut sauter
        for k in range(8 if m.lod < 2 else 0):
            m.nervure("Bronze", [(r + .3, z) for r, z in (p[1:] if not m.lod else p[1::3])], .8, .2, 22.5 + 45 * k, fin=.5)
        m.tour("Bronze", [(.1, 124.4), (2.9, 124.7), (2.3, 125.6), (.7, 126.2), (.5, 128), (.1, 128)], 10)
        c = (0, 0, 131.6)
        for ax, r, cle, q in (("Y", 5.0, "Or", (2.0, TAU + 1.15)), ("X", 4.4, "Bronze", (0, TAU)), ("Z", 4.7, "Bronze", (0, TAU))):
            m.anneau(cle, c, r, .34 if cle == "Bronze" else .5, 18 if not m.lod else 10, 5, ax, *q)
        m.cyl("Bronze", (0, 0, 127), (0, 0, 137.5), .2, n=5)
        m.tour("Or", [(.05, -1.4), (1.1, -.7), (1.3, 0), (1.1, .7), (.05, 1.4)], 8, *c)
        if not m.lod:
            for k in range(4):
                lucarne(m, 90 * k, 14.6, 106.4)
    # bannière et fenêtres
    if m.lod < 2:
        m.banniere(0, 82, 7.0, 33, -15.9, "Cloth", s * .25)
        for a in (-45, -135, 45, 135, 90):
            with m.a(0, 0, 0, a + 90):
                if a < 0 or a == 90:
                    m.lancette(0, 50, 2.2, 9, -14.95, .75, .5, croisillon=a < 0)
                m.lancette(0, 66.4, 2.2, 10, -RH(71) + .1, .75, .5, croisillon=a < 0)
    else:
        m.bx("Cloth", -3.4, -16.6, 50, 6.8, .5, 32)
        for a in (-45, -135):
            with m.a(0, 0, 0, a + 90):
                m.lancette(0, 66.4, 2.4, 10, -RH(71))
    if not m.lod:
        m.pierres_rond(0, 0, RH, 48, 60.8, .28, sauf=[(-22, 22, 47, 62), (158, 202, 47, 62), *[(a - 9, a + 9, 47, 62) for a in (45, 135, 225, 315, 90)], (255, 285, 40, 90)])
        m.pierres_rond(0, 0, RH, 67.2, 77, .28, sauf=[*[(a - 9, a + 9, 60, 84) for a in (45, 135, 225, 315, 90)], (255, 285, 40, 90)])


def lucarne(m, a, r, z):
    with m.a(0, 0, 0, a):
        with m.a(0, -r, z):
            m.bx("StoneB", -1.3, -1.2, -.4, 2.6, 4, 3.0)
            m.prisme("Roof", [(-1.8, 2.5), (1.8, 2.5), (0, 5.4)], -1.6, 3.4)
            m.prisme("Glass", [(-.7, .3), (.7, .3), (.7, 1.7), (0, 2.4), (-.7, 1.7)], -1.32, -1.0)
            m.tour("Or", [(.03, 5.0), (.25, 5.5), (.03, 6.4)], 5, 0, -1.3)


def collisions_haut(m):
    m.col((0, -11.5, 56), (54, 5, 16.4)), m.col((0, 11.1, 56), (54, 3.8, 16.4))
    for s in (-1, 1):
        m.col((s * 19.5, -5.7, 54.3), (4, 6.6, 12.8)), m.col((s * 19.5, 5.8, 54.3), (4, 6.8, 12.8))
        m.col((s * 20.15, 0, 60.8), (5.3, 6.4, 6.4))                 # linteau commun : salle des treuils et tour
        a = s * 16
        m.col((a if s > 0 else -12.3, 0, 62.3), ((11, 18.4, 3.4) if s > 0 else (19.4, 18.4, 3.4)))
    m.col((4, -1.8, 62.3), (13.2, 14.8, 3.4))
    for s in (-1, 1):                                        # rose : boîtes alignées sur la roue
        m.col((s * 2.9, 0, 82), (2, 3.6, 35)), m.col((s * 11.5, 0, 75), (17, 3.3, 22))
        with m.a(s * TX, 0):
            m.col_anneau(0, 0, RI - .2, 15.7, 47, 64, 12, 168, 3), m.col_anneau(0, 0, RI - .2, 15.7, 47, 64, 192, 348, 3)
            m.col((s * 13.4, 0, 60.8), (4.4, 6.4, 6.4))
            m.col_disque(0, 0, 14.6, 61, 88)
            m.col((-11.3 * s, 10.3, 67.0), (3.0, 2.6, 5.0), 45 * s + 90)
            m.col((-11.3 * s, -10.3, 67.0), (3.0, 2.6, 5.0), 90 - 45 * s)
            for a in ANG:                                    # nervures du fût, à portée de la terrasse
                m.col((15.2 * math.cos(math.radians(a)), 15.2 * math.sin(math.radians(a)), 74.5), (1.8, 2.6, 21), a)
            m.col((0, 0, 102.5), (25, 25, 29))
            if s > 0:
                m.col_anneau(0, 0, 7.0, RI + .2, 47, 48, 165, 455, 5)


# ================================================================================================ intérieur
def interieur(m):
    """Escalier de la tour droite (0 à 48), salle des treuils (48), escalier de la terrasse (64), salle des gardes de la tour gauche."""
    with m.a(TX, 0):
        escalier_tour(m)
    salle_treuils(m)
    with m.a(-TX, 0):
        chambre(m)


A0, AT, NM = 130.0, 390.0, 48                      # départ, balayage et marches de l'escalier


def escalier_tour(m):
    r0, r1 = 7.4, RI + .2
    for i in range(NM):
        a, b = math.radians(A0 + AT * i / NM), math.radians(A0 + AT * (i + 1) / NM + 1.2)
        z = (i + 1) * ZC / NM - .02
        q = [(r * math.cos(t), r * math.sin(t)) for r, t in ((r0, a), (r1, a), (r1, b), (r0, b))]
        zb = [max(.2, z - 1.5), max(.2, z - 1.5), max(.2, z - .7), max(.2, z - .7)]
        m.hexa(m.rng.choice(("StoneD", "StoneB", "StoneB")), [(*p, k) for p, k in zip(q, zb)], [(*p, z) for p in q])
    P = [(7.55 * math.cos(math.radians(A0 + AT * t)), 7.55 * math.sin(math.radians(A0 + AT * t)), .8 + ZC * t + 3.2) for t in (i / 30 for i in range(31))]
    m.tube("Bronze", P, .17, 4)
    for i in range(0, 31, 2):
        x, y, z = P[i]
        m.cyl("Bronze", (x, y, z - 3.3), (x, y, z), .12, n=3)
    def helice(r, t, h):
        c = math.radians(A0 + AT * t)
        return r * math.cos(c), r * math.sin(c), ZC * t + h
    for i in range(9):                                        # neuf rampes, puis huit panneaux inclinés pour le garde-corps
        m.col_rampe(helice(9.35, i / 9, .45), helice(9.35, (i + 1) / 9, .45), 4.2, .8)
    for i in range(8):
        m.col_rampe(helice(7.2, i / 8, 4.0), helice(7.2, (i + 1) / 8, 4.0), .3, 3.6)
    # palier : garde-corps du puits
    for i in range(12):
        a, b = math.radians(lerp(163, 455, i / 12)), math.radians(lerp(163, 455, (i + 1) / 12))
        p, q = (7.15 * math.cos(a), 7.15 * math.sin(a)), (7.15 * math.cos(b), 7.15 * math.sin(b))
        m.poutre("Bronze", (*p, ZC + 3.5), (*q, ZC + 3.5), .34, .28), m.poutre("Bronze", (*p, ZC + .4), (*q, ZC + .4), .2)
        m.cyl("Bronze", (*p, ZC - .1), (*p, ZC + 3.5), .17, n=5)
        for k in (.5,):
            x, y = lerp(p[0], q[0], k), lerp(p[1], q[1], k)
            m.cyl("Bronze", (x, y, ZC + .3), (x, y, ZC + 3.4), .09, n=3)
        if i % 3 == 0:
            c = math.radians(lerp(163, 455, (i + 1.5) / 12))
            m.col((6.5 * math.cos(c), 6.5 * math.sin(c), ZC + 1.8), (8.6, .3, 3.6), math.degrees(c) + 90)
    # grand lustre dans le vide, bannières sur le mur, lumières
    m.cyl("Bronze", (0, 0, 61), (0, 0, 36), .14, n=5)
    for z in (32, 14):
        m.cyl("Bronze", (0, 0, z + 5), (0, 0, z + 22 if z == 14 else z + 9), .12, n=5)
        with m.a(0, 0, z):
            m.fanal(1.5)
            m.anneau("Bronze", (0, 0, 1), 3.0, .22, 12, 3)
            for k in range(6):
                a = TAU * k / 6
                m.poutre("Bronze", (1.2 * math.cos(a), 1.2 * math.sin(a), 1), (3 * math.cos(a), 3 * math.sin(a), 1), .16)
                m.tour("Papier", [(.2, 0), (.18, .9)], 6, 3 * math.cos(a), 3 * math.sin(a), 1.1)
                m.tour("Glow", [(.02, -.1), (.15, .2), (.02, .6)], 4, 3 * math.cos(a), 3 * math.sin(a), 2.1)
        m.lumiere(0, 0, z + 3, 46, 1.9)
    # pied de l'escalier : coffres, tonneau, banc de pierre sous les marches
    m.tonneau(5.5, -7.2, .25), m.tonneau(3.0, -8.6, .25), m.caisse(-1.0, -8.2, .25, (2.6, 2.2, 2.0), 12)
    m.col((3.5, -7.8, 1.6), (6.5, 3, 2.8)), m.col((-1.0, -8.2, 1.3), (2.6, 2.2, 2.2), 12)
    m.tour("StoneB", [(2.6, .2), (2.6, .7), (1.2, 1.0), (.9, 3.0), (1.9, 3.8), (2.0, 4.2), (1.5, 4.25), (1.1, 3.7), (.1, 3.6)], 10, 0, 0)          # vasque
    m.tour("Glass", [(.1, 3.75), (1.35, 3.8), (.1, 3.95)], 10)
    m.col((0, 0, 2.2), (4, 4, 4))
    # ligne d'or gravée au sol
    m.hexa("Or", [(-.2, 3, .2), (.2, 3, .2), (.35, 10.9, .2), (-.05, 10.9, .2)], [(-.2, 3, .34), (.2, 3, .34), (.35, 10.9, .34), (-.05, 10.9, .34)])


def salle_treuils(m):
    z = ZC
    # deux treuils de bronze qui lèvent la herse
    for s in (-1, 1):
        with m.a(s * 9.5, -3.2, z):
            for q in (-2.6, 2.6):
                m.hexa("Wood", [(q - .4, -1.6, 0), (q + .4, -1.6, 0), (q + .4, 1.6, 0), (q - .4, 1.6, 0)], [(q - .35, -.6, 3.6), (q + .35, -.6, 3.6), (q + .35, .6, 3.6), (q - .35, .6, 3.6)])
            m.cyl("WoodB", (-2.4, 0, 2.7), (2.4, 0, 2.7), 1.05, n=12)
            for q in (-1.9, -.5, .9):
                m.anneau("Bronze", (q, 0, 2.7), 1.14, .18, 9, 3, "X")
            m.roue_dentee((3.3, 0, 2.7), 2.1, .45, 14)
            for k in range(4):
                a = TAU * k / 4 + .4
                m.cyl("Wood", (-3.5, 0, 2.7), (-3.5, 2.1 * math.cos(a), 2.7 + 2.1 * math.sin(a)), .13, n=5)
            m.cyl("Bronze", (-3.8, 0, 2.7), (3.7, 0, 2.7), .2, n=6)
            for q in (-1, 1):                                   # chaînes jusqu'aux poulies, puis à la herse
                m.tube("Bronze", [(q * 1.2, -.9, 3.2), (q * 1.2, -2.6, 11.6), (q * 1.2, -3.1, 12.1), (q * 1.2, -3.5, 11.6), (q * 1.2, -3.6, 4.4)], .14, 3)
                m.tour("Bronze", [(.05, -.2), (.8, -.2), (.6, 0), (.8, .2), (.05, .2)], 10, q * 1.2, -3.1, 11.7, m=Matrix.Rotation(math.pi / 2, 4, "Y"))
            m.col((0, 0, 1.9), (7.6, 3.2, 3.8))
        m.bx("Wood", s * 9.5 - 3.4, -6.9, z + 12.3, 6.8, 1.0, .8)
    for y in (-8.5, -5.2):                                    # lisses de sécurité autour de la trémie
        for x in (-14, -4.6, 4.6, 14):
            m.poutre("Wood", (x, y, z), (x, y, z + 3.4), .4)
        m.poutre("Wood", (-14.4, y, z + 3.3), (14.4, y, z + 3.3), .35, .3)
    m.col((0, -5.2, z + 1.7), (28.8, .4, 3.5))
    # escalier de la terrasse, le long du mur de ville
    x0, x1, n = -11.0, 10.4, 16
    for i in range(n):
        x, h = lerp(x0, x1, i / n), i + 1
        m.bx(m.rng.choice(("StoneB", "StoneD")), x, 5.9, z + h - .85, (x1 - x0) / n + .25, 3.3, .85)
        if i % 3 == 0:
            m.poutre("Wood", (x + .3, 6.0, z + h), (x + .3, 6.0, z + h + 3.3), .3)
    m.poutre("Wood", (x0 + 1.5, 5.95, z + .6), (x1 - .5, 5.95, z + 14.9), .4, 1.1)    # limon
    m.poutre("Wood", (x0 + .3, 6.0, z + 4.2), (x1 - 1.2, 6.0, z + 18.6), .3, .34)
    m.col_rampe((x0 - .6, 7.5, z + .1), (x1, 7.5, z + 16), 3.4, .8)
    m.col_rampe((x0 + 1, 5.9, z + 2.8), (x1 - .4, 5.9, z + 18.2), .3, 3.4)
    # vie de la salle
    m.table(1.5, 1.8, 6, 2.8, 0, 3.2, z)
    m.tabouret(-.6, 3.9, z), m.tabouret(3.2, 4.0, z), m.livre_ouvert(.6, 1.7, z + 3.3), m.bougie(3.4, 1.4, z + 3.3)
    m.tonneau(14.6, 7.4, z), m.tonneau(12.6, 7.9, z), m.caisse(15.6, 4.6, z, (2.4, 2.4, 2.2), 8)
    m.col((14.4, 6.4, z + 1.5), (5.2, 5, 3))
    for i in range(5):                                          # râtelier de hallebardes
        x = -16.2 + i * .9
        m.cyl("Wood", (x, 8.7, z), (x + .15, 9.0, z + 8.4), .1, n=5)
        m.prisme("Etain", [(x - .3, z + 8.0), (x + .55, z + 8.4), (x + .2, z + 10.2), (x - .05, z + 9)], 8.95, 9.1)
    m.bx("Wood", -16.9, 8.7, z + 4.6, 4.6, .4, .4), m.bx("Wood", -16.9, 8.1, z, 4.6, 1.0, .5)
    for x in (-8, 8):
        m.cyl("Bronze", (x, 1.5, z + 12.7), (x, 1.5, z + 10.4), .08, n=4)
        with m.a(x, 1.5, z + 6.6):
            m.fanal(.85)
        m.lumiere(x, 1.5, z + 8.4, 34, 1.7)
    for x in (-14.4, -5, 5, 14.4):                               # poutres du plafond
        m.poutre("Wood", (x, -9, z + 12.2), (x, 5.6 if -3 < x < 11 else 9.2, z + 12.2), .9, .9)
    with m.a(0, -8.98, 0, 180):
        for s in (-1, 1):
            m.banniere(s * 16.0, z + 11.6, 2.6, 8.6, -.4, "Cloth", barre=True)


def chambre(m):
    """Salle des gardes, tour gauche : couchettes, poêle, table de jeu ; le passage 0-180 degrés reste libre."""
    z = ZC
    for a in (62, 118):
        with m.a(8.2 * math.cos(math.radians(a)), 8.2 * math.sin(math.radians(a)), z, a - 90):
            for h in (1.4, 6.0):
                m.bx("Wood", -3.4, -1.7, h - .3, 6.8, 3.4, .35), m.bx("ClothB", -3.2, -1.5, h, 6.4, 3.0, .5)
                m.bx("Cloth", -3.25, -1.55, h + .1, 4.4, 3.1, .5), m.bx("ClothB", 1.8, -1.2, h + .4, 1.3, 2.3, .5)
            for x in (-3.4, 3.4):
                for y in (-1.6, 1.6):
                    m.poutre("Wood", (x, y, 0), (x, y, 9.4), .35)
            m.col((0, 0, 3.6), (7, 3.6, 7.2))
    m.table(-1.2, -6.8, 5, 2.8, 8, 3.2, z), m.tabouret(-4.4, -6.0, z), m.tabouret(2.0, -7.6, z), m.chope(-2.0, -6.8, z + 3.3), m.chope(0.2, -6.4, z + 3.3), m.bougie(-.9, -7.3, z + 3.3)
    with m.a(6.8, -6.8, z):
        m.tour("Fer", [(1.5, .4), (1.7, .7), (1.7, 3.6), (1.2, 4.2), (.1, 4.3)], 10), m.cyl("Fer", (0, 0, 4), (0, 0, 13), .42, n=8)
        m.bx("Glow", -1.76, -.5, 1.4, .3, 1.1, .9), m.col((0, 0, 2), (3, 3, 4.4))
        m.lumiere(-3, 1, 2.5, 22, 1.3)
    m.cyl("Bronze", (0, 0, 61), (0, 0, 57.8), .08, n=4)
    with m.a(0, 0, 54):
        m.fanal(.85)
    m.lumiere(0, 0, 55.5, 30, 1.5)


# ================================================================================================ pièces mobiles
def vantail(m, s=1):
    """Un grand vantail ; origine sur l'axe des gonds, au sol ; s = 1 : s'étend vers +X (gauche vu de dehors)."""
    W, zs, f = VANTAIL
    RR = (W * W + f * f) / (2 * W)

    def haut_(d):                                              # hauteur du haut à la distance d des gonds
        x = W - d                                              # distance au milieu
        return zs + math.sqrt(max(0, RR * RR - (x - (W - RR)) ** 2)) - .15
    n = 9 if not m.lod else 3
    for i in range(n):
        a, b = W * i / n + .05, W * (i + 1) / n - .05
        k = 3 if not m.lod else 1
        T = [(lerp(b, a, q / k), haut_(lerp(b, a, q / k))) for q in range(k + 1)]
        P = [(s * a, .1), (s * b, .1), *[(s * x, z) for x, z in T]]
        e = m.u(0, .08) if not m.lod else 0
        m.prisme("Wood" if i % 3 else "WoodB", P if s > 0 else P[::-1], -.5 - e, .35)
    # cadre et pentures de bronze
    for z in (2.0, 12.0, 23.0, 31.5):
        a = .0
        L = W - .3
        if haut_(1) < z + 2:
            a = next(q / 10 for q in range(1, 140) if haut_(q / 10) > z + 1.4)
        m.bx("Bronze", min(s * a, s * L), -.78, z, L - a, 1.5 if z < 30 else 1.35, .95)
        if not m.lod:
            for q in range(7):
                x = lerp(a + .6, L - .6, q / 6)
                m.clou("BronzeB", s * x, -.77, z + .72, .3)
    for z in (4, 16, 24):
        m.cyl("Bronze", (0, -.1, z - 1.2), (0, -.1, z + 1.2), .42, n=8)
    # moitié d'anneau : fermés, les deux vantaux forment la rose fendue
    n = 12 if not m.lod else 6
    for r, w, y in ((6.2, .7, .95), (3.4, .45, .9)):
        P = [(s * (W - .5 - r * math.sin(math.pi * i / n)), 0, 17.5 - r * math.cos(math.pi * i / n)) for i in range(n + 1)]
        for q in (-1, 1):
            m.balayer("Bronze" if r > 5 else "BronzeB", [(x, q * .62, z) for x, _, z in P], [(-w / 2, -.35), (w / 2, -.35), (w / 2, .35), (-w / 2, .35)], haut=(0, 1, 0))
    if not m.lod:
        for a in (30, 60, 90, 120, 150):
            a = math.radians(a)
            for q in (-1, 1):
                m.poutre("BronzeB", (s * (W - .5 - 3.4 * math.sin(a)), q * .62, 17.5 - 3.4 * math.cos(a)), (s * (W - .5 - 6.1 * math.sin(a)), q * .62, 17.5 - 6.1 * math.cos(a)), .35, .5, haut=(0, 1, 0))
    m.bx("Or", min(s * (W - .4), s * (W - .02)), -.95, .6, .38, 1.9, haut_(W) - 1.2)                    # la ligne d'or : le bord du vantail
    if not m.lod:
        m.tour("Bronze", [(1.0, 0), (1.12, .14), (1.24, 0), (1.12, -.14), (1.0, 0)], 12, s * (W - 3.6), -.74, 6.6, m=Matrix.Rotation(math.radians(90), 4, "X"))          # heurtoir
        m.tour("BronzeB", [(.6, -.3), (.45, .1), (.05, .2)], 8, s * (W - 3.6), -.75, 7.8, m=Matrix.Rotation(math.radians(90), 4, "X"))
        for x0, z0, x1, z1 in ((.6, 3.2, W - .8, 11.8), (.6, 13.2, W - .8, 22.8)):                              # écharpes au revers
            m.poutre("Wood", (s * x0, .55, z0), (s * x1, .55, z1), .5, 1.1, haut=(0, 0, 1))
    m.col((s * W / 2, 0, 17.5), (W, 1.1, 35))


def herse(m, z1=20.5, pointes=True):
    """Un des deux volets de la herse ; origine au sol, au milieu du passage, dans le plan du volet."""
    n = 11 if m.lod < 1 else 6
    for i in range(n):
        x = lerp(-13.6, 13.6, i / (n - 1))
        m.bx("Metal", x - .32, -.3, 1.6 if pointes else 0, .64, .6, z1 - (1.6 if pointes else 0))
        if pointes:
            m.hexa("Bronze", [(x - .06, -.06, .15), (x + .06, -.06, .15), (x + .06, .06, .15), (x - .06, .06, .15)], [(x - .5, -.42, 1.9), (x + .5, -.42, 1.9), (x + .5, .42, 1.9), (x - .5, .42, 1.9)])
    k = 7 if not m.lod else 4
    for j in range(k):
        z = lerp(2.6 if pointes else .4, z1 - .9, j / (k - 1))
        m.bx("Metal", -13.95, -.42, z, 27.9, .84, .6)
        if not m.lod and j % 2 == 0:
            for i in range(0, n, 2):
                x = lerp(-13.6, 13.6, i / (n - 1))
                m.hexa("Bronze", [(x - .3, -.45, z + .05), (x + .3, -.45, z + .05), (x + .3, -.45, z + .55), (x - .3, -.45, z + .55)], [(x - .12, -.62, z + .2), (x + .12, -.62, z + .2), (x + .12, -.62, z + .42), (x - .12, -.62, z + .42)])
    m.bx("Wood", -13.95, -.45, z1 - .3, 27.9, .9, .9)
    m.col((0, 0, z1 / 2 + .3), (27.9, .8, z1))


# ================================================================================================ registre
V = dict(prof=0.0, humide=False)
PORTES = [dict(nom=n, position=[0.0, -2.4, .3], largeur=26.0, hauteur=39.0, vantail=f"porte_sud_vantail_{c}.glb", pivot=[-s * PIVOT[0], PIVOT[1], PIVOT[2]], rot_z=0.0, sens=s, cote=s, angle_ouvert=90, ouvrable=True, etat_livre="ouvert")
          for n, c, s in (("vantail_gauche", "gauche", 1), ("vantail_droit", "droit", -1))]
MOBILES = [dict(nom="herse_basse", fichier="porte_sud_herse_basse.glb", pivot=[0.0, -7.25, .3], axe="Z", course=31.0, etat_livre="levée"),
           dict(nom="herse_haute", fichier="porte_sud_herse_haute.glb", pivot=[0.0, -6.2, 19.6], axe="Z", course=12.0, etat_livre="levée")]
POINTS = dict(garde_gauche=[-11.5, -21.0, .3], garde_droit=[11.5, -21.0, .3], arrivee=[0.0, -60.0, 0.0], greffier=[9.5, 20.0, .5], pied_escalier=[34.0, 24.5, .3], haut_escalier=[24.7, 1.5, 48.0],
              salle_treuils=[0.0, 0.0, 48.0], terrasse=[13.0, 4.0, 64.0], fente_de_la_rose=[0.0, 0.0, 64.0], ronde_est=[60.0, 0.0, 48.0], ronde_ouest=[-60.0, 0.0, 48.0])


def tout(m):
    """Version lointaine en un seul fichier, vantaux ouverts et herse levée."""
    bas(m), haut(m)
    for q in (-1, 1):
        with m.a(q * PIVOT[0], PIVOT[1], PIVOT[2], -q * 90):
            vantail(m, -q)
    with m.a(0, -7.25, 31.3):
        herse(m)


MODELES = [
    dict(nom="porte_sud_bas", fn=bas, type="porte", visitable=True, maxi=32000, pieces=8, notes="Porte sud, partie basse (z -20 à 47) : porche à quatre voussures, passage voûté, deux statues, pied des tours, amorces de muraille, chaussée."),
    dict(nom="porte_sud_haut", fn=haut, type="porte", visitable=True, maxi=30000, pieces=8, notes="Porte sud, partie haute (z 47 à 140) : salle des treuils, terrasse, grande rose fendue, deux tours-lanternes, l'une à aiguille, l'autre à dôme."),
    dict(nom="porte_sud_interieur", fn=interieur, type="interieur", visitable=True, maxi=16000, pieces=8, prof=0.0, humide=False,
         teintes=B.teintes(pieces=dict(Fer="Bronze")), notes="Escaliers, treuils, salle des gardes ; même origine que la porte. À montrer de près seulement."),
    dict(nom="porte_sud_vantail_gauche", fn=lambda m: vantail(m, 1), type="vantail", maxi=4000, pieces=4, notes="Vantail gauche vu de dehors ; origine sur l'axe des gonds, au sol.", **V),
    dict(nom="porte_sud_vantail_droit", fn=lambda m: vantail(m, -1), type="vantail", maxi=4000, pieces=4, notes="Vantail droit vu de dehors ; origine sur l'axe des gonds, au sol.", **V),
    dict(nom="porte_sud_herse_basse", fn=lambda m: herse(m, 20.5, True), type="piece_mobile", maxi=3000, pieces=4, notes="Volet bas de la herse, coulisse de 31 studs vers le haut.", **V),
    dict(nom="porte_sud_herse_haute", fn=lambda m: herse(m, 19.8, False), type="piece_mobile", maxi=3000, pieces=4, notes="Volet haut de la herse, coulisse de 12 studs vers le haut.", **V),
]
ENSEMBLES = {"porte_sud": dict(lot=1, parties=["porte_sud_bas", "porte_sud_haut"], interieur="porte_sud_interieur", portes=PORTES, mobiles=MOBILES, points=POINTS, lointain=tout, budget_lod=(18000, 3000),
                               passage=dict(largeur=26.0, hauteur=31.0, y=[-33, 26], gabarit=[[round(z, 1), round(13 if z <= 24 else math.sqrt(15.5 ** 2 - (z - 24) ** 2) - 2.7, 2)] for z in range(0, 32)]), sol=dict(entree=dict(y=-36, z=0.3), sortie=dict(y=26, z=0.3), pente=0.0, note="Chaussée horizontale : la porte suppose un palier plat ; seules les fondations (z -20) rattrapent une pente."), notes="Repère géant. Façade vers la campagne (-Y Blender, +Z Roblox).",
                               raccords=[dict(nom="est", position=[64.0, 0.0, 0.0], rot_z=0.0), dict(nom="ouest", position=[-64.0, 0.0, 0.0], rot_z=180.0)])}
