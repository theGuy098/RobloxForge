"""Lot 2 : le charron (grange à toit brisé, roue au fronton, charrette à trois roues), l'herboriste (flèche tordue de bardeaux, serre,
jardin de simples), la jumelle (deux familles, deux pignons, une seule cheminée)."""
from val_daube_maisons_c_lot1 import tapis
from val_daube_maisons_c_socle import TAU, TUILE, Matrix, Vector, cote, lerp, math, modele, plis

# ================================================================================================= 4. le charron
CX0, CX1, CY0, CY1, CH = -11, 11, -8, 11, 14.2
C_PORTE = (6.5, 15.5, .5, 11)
PROFIL = [(-12.6, 13.0), (-10.9, 15.6), (-7.2, 26.4), (0, 32.4)]     # toit brisé, du bas gauche au faîte


def haut_charron(x):
    x = -abs(x)
    for (a, za), (b, zb) in zip(PROFIL, PROFIL[1:]):
        if a <= x <= b:
            return lerp(za, zb, (x - a) / (b - a))
    return PROFIL[0][1]


def _charron_def(m):
    m.deforme = plis(16, .5, 16, .22, 31, [(0, CY0), (0, CY0 + 4)])


@modele("maison_charron", "Maison du charron : grange à toit brisé, grande porte à deux battants, roue géante au fronton, appentis à bois, charrette à qui il manque une roue, "
        "aire à cercler. Atelier et mezzanine dans maison_charron_interieur.",
        dict(Roof=(120, 98, 82), RoofB=(96, 78, 68), WoodB=(168, 128, 84), Accent=(72, 104, 96), AccentB=(190, 120, 66), Fleur=(232, 178, 70), Wall=(226, 208, 172), _mousse=.16),
        "charron", True, 2)
def charron(m):
    _charron_def(m)
    x0, x1, y0, y1, H = CX0, CX1, CY0, CY1, CH
    m.socle(x0, x1, y0, y1)
    # façade : piliers de pierre, planches, grande porte
    with cote(m, "S", x0, x1, y0, y1) as L:
        fs = [(1.7, 4.4, 5, 8.6), (17.6, 20.3, 5, 8.6)]
        m.mur("Stone", 0, L, 0, H, 1.1, [C_PORTE] + fs, "WallB")
        m.soubassement(0, L, 3.4, sauf=[(C_PORTE[0] - .7, C_PORTE[1] + .7)])
        m.bardage_c(.2, L - .2, 4.2, H - .2, [(C_PORTE[0] - .6, C_PORTE[1] + .6, 0, C_PORTE[3] + .8)] + fs)
        m.porte_c(*C_PORTE, 1.1, double=True, style="croix", plein=False, lanterne=0)
        for f in fs:
            m.fenetre(*f, 1.1)
        for x in (C_PORTE[0] - 1.2, C_PORTE[1] + 1.2):
            with m.a(x, -.1, 10.6):
                m.potence(1.4, 1.15)
        m.poutre("Wood", (-.4, -.2, H), (L + .4, -.2, H), .8, 1.0, g=.03)
        # fronton
        c, h = L / 2, lambda x: haut_charron(x - L / 2) - .25
        P = [(0, H), (L, H), (L, 15.2), (c + 7.2, 26.1), (c, 32.1), (c - 7.2, 26.1), (0, 15.2)]
        m.prisme("Wood", P, 0, .8, "WallB")
        ff = [(3.0, 6.0, 17, 21.4), (16.0, 19.0, 17, 21.4)]
        m.bardage_c(.1, L - .1, H + .4, h, [])
        for f in ff:
            m.fenetre(*f, applique=True, fleurs=True)
        for x in (c - 6.6, c + 6.6):
            m.poutre("Wood", (x, -.25, H + .4), (x, -.25, 26.2), .5, .7, haut=(1, 0, 0))
        m.poutre("Wood", (c - 7, -.25, 26.2), (c + 7, -.25, 26.2), .5, .8)
        with m.a(c, -.62, 20.2):                                                 # la roue de l'enseigne
            m.roue((0, 0, 0), 4.3, "Y", 12, .5, cle="AccentB", n=22)
        m.poutre("Wood", (c, .5, 29.6), (c, -4.2, 29.6), .7, .8), m.poutre("Wood", (c, -.1, 26.8), (c, -2.6, 29.4), .45), m.boite(c - .4, c + .4, -4.2, 0, 29.2, 30)
        m.roue((c, -3.7, 28.7), .55, "X", 4, .25, False, n=10), m.tube("Paille", [(c, -4.2, 28.7), (c, -4.25, 27), (c, -4.2, 25.7)], .06, 4)
        m.anneau("Trim", (c, -4.2, 25.45), .28, .07, 8, 4, "Y", -2.2, 2.6)
        for k, (a, b) in enumerate(zip(P[2:], P[3:])):
            pass
        for z0, z1, w in ((H, 18, 10.4), (18, 22, 9), (22, 26, 7.6), (26, 29, 5), (29, 31.6, 1.8)):
            m.boite(c - w, c + w, -.2, .8, z0, z1)
        m.boite(c - 4.2, c + 4.2, -.95, -.2, 16.6, 23.8)
    with cote(m, "N", x0, x1, y0, y1) as L:
        f, c = (9, 13, 5, 9), L / 2
        m.mur("Stone", 0, L, 0, H, 1.1, [f], "WallB"), m.soubassement(0, L, 3)
        m.bardage_c(.2, L - .2, 5.6, H - .2, [f], w=1.75), m.fenetre(*f, 1.1)
        m.prisme("Wood", [(0, H), (L, H), (L, 15.2), (c + 7.2, 26.1), (c, 32.1), (c - 7.2, 26.1), (0, 15.2)], 0, .8, "WallB")
        m.bardage_c(.1, L - .1, H + .2, lambda x: haut_charron(x - c) - .25, [], w=1.75)
        m.poutre("Wood", (-.4, -.2, H), (L + .4, -.2, H), .8, 1.0, g=.03), m.poutre("Wood", (c - 7, -.25, 26.2), (c + 7, -.25, 26.2), .5, .8)
        m.fenetre(c - 1.8, c + 1.8, 18, 22, applique=True)
        for z0, z1, w in ((H, 18, 10.4), (18, 22, 9), (22, 26, 7.6), (26, 29, 5), (29, 31.6, 1.8)):
            m.boite(c - w, c + w, -.2, .8, z0, z1)
    for c in "EO":
        with cote(m, c, x0, x1, y0, y1) as L:
            f = (12, 15.4, 5, 8.6) if c == "O" else (3, 6, 5, 8.6)
            m.mur("Stone", 0, L, 0, H, 1.1, [f], "WallB"), m.soubassement(0, L, 2.6), m.fenetre(*f, 1.1)
            m.bardage_c(.2, L - .2, 5.4, H, [f], w=1.75)
    # toit brisé
    yb, yh = y0 - 1.9, y1 + 1.6
    for s in (-1, 1):
        for i, (a, b) in enumerate(zip(PROFIL, PROFIL[1:])):
            f = lambda u, v, a=a, b=b: (s * -lerp(a[0], b[0], v) * -1, lerp(yb, yh, u if s > 0 else 1 - u), lerp(a[1], b[1], v))
            if i:
                g = lambda u, v, i=i: _pan(u, v, s, yb, yh, i)
                m.couverture(g, 4, 3 if i == 1 else 1, 2.35, 2.5, sous="WoodB", autre=.2)
            m.col_pan(f)
        for y in (yb + .1, yh - .1):
            for a, b in zip(PROFIL, PROFIL[1:]):
                m.poutre("Wood", (s * a[0], y, a[1] + .3), (s * b[0], y, b[1] + .35), .42, 1.0)
        m.poutre("Wood", (s * 10.4, y0 + .3, 15.2), (s * 10.4, y1 - .3, 15.2), .9, 1.6)
    with m.a(0, 0, 0, 90):
        m.faitage((yb - .1, 0, 33.2), (yh + .1, 0, 33.2), 1.4, .8)
    m.cheminee(-7.6, 7.4, 20, 36.4, 3, 2.8, 1)
    # appentis à bois
    ap = lambda s, v: (lerp(19.0, 11.0, v), lerp(-6.6, 10.4, s), lerp(8.6, 13.2, v))
    m.couverture(ap, 3, 1, 2.35, 2.5, autre=.2), m.col_pan(ap)
    for y in (-5.8, 2, 9.6):
        m.poutre("Wood", (18, y, -3), (18, y, 9), .7, g=.05), m.boite(17.65, 18.35, y - .35, y + .35, 0, 9), m.poutre("Wood", (18, y, 6.2), (15.4, y, 10.2), .4)
    m.poutre("Wood", (18, -6.4, 8.9), (18, 10.2, 8.9), .6, .7)
    for z in (.7, 3.2, 5.7):                                                     # planches qui sèchent
        for y in (-3.4, 1.8, 7):
            m.bc("Wood", 14.2, y, z - .55, 4.4, .5, .4)
        for k in range(3 if z < 5 else 2):
            for i in range(4 - k):
                m.bc("WoodB", 12.7 + i * 1.05 + k * .3, 1.8 + m.u(-.5, .5), z + k * .42, .98, 13.4 + m.u(-1, .8), .3, g=.02)
    for x in (12, 16.6):
        for y in (-3.4, 1.8, 7):
            m.poutre("Wood", (x, y, 0), (x, y, 7), .35)
    m.boite(11.9, 16.9, -5, 8.6, 0, 6.7)
    # cour : charrette en attente de sa quatrième roue
    m.dallage(-6.4, 6.4, -15.6, -8, .28)
    with m.a(12.4, -14.6, 0, 14):
        for i in range(5):
            m.bc("WoodB", 0, -1.76 + i * .88, 3.5, 9, .84, .24, g=.02)
        for y in (-2.3, 2.3):
            m.poutre("Wood", (-4.8, y, 3.2), (4.6, y, 3.2), .4, .6)
            m.poutre("Wood", (4.6, y * .5, 3.1), (6.0, y * .55, 2.3), .3, .4)
            for x in (-4.2, -1.4, 1.4, 4.2):
                m.poutre("Wood", (x, y, 3.4), (x, y * 1.18, 5.6), .26)
            m.poutre("WoodB", (-4.6, y * 1.14, 5.1), (4.5, y * 1.14, 5.1), .2, .5), m.poutre("WoodB", (-4.6, y * 1.07, 4.3), (4.5, y * 1.07, 4.3), .2, .5)
        for x in (-2.8, 2.8):
            m.poutre("Wood", (x, -3.3, 2.35), (x, 3.3, 2.35), .5)
        for x, y in ((-2.8, -3.0), (-2.8, 3.0), (2.8, 3.0)):
            m.roue((x, y, 2.35), 2.35, "Y", 10, .4)
        m.bc("Wood", 2.8, -2.8, .55, 1.8, 1.6, 1.1, 8, .05), m.bc("Wood", 2.8, -2.8, 1.55, 1.5, 1.3, .9, -6, .05)
        m.boite(-4.8, 4.7, -3.2, 3.2, 0, 5.4)
    m.roue((4.9, -8.75, 2.75), 2.25, Matrix.Rotation(-.2, 4, "X"), 10, .4), m.boite(2.8, 7.0, -9.4, -8.1, .3, 4.8)
    m.roue((-9.4, -8.9, 2.3), 2.2, Matrix.Rotation(-.2, 4, "X"), 8, .4, False), m.boite(-11.4, -7.4, -9.5, -8.1, 0, 4.4)
    # aire à cercler
    with m.a(-13.2, -15.4):
        m.tour("StoneB", [(4.4, -3), (4.4, .3), (4.25, .42), (1.0, .42), (.95, .1)], 20, module=lambda a, t, z: 1 + .012 * math.sin(a * 9)), m.boite(-3.1, 3.1, -4.2, 4.2, -1, .42), m.boite(-4.2, 4.2, -3.1, 3.1, -1, .42)
        with m.a(0, 0, .75, 0, Matrix.Rotation(math.pi / 2, 4, "X")):
            m.roue((0, 0, 0), 2.5, "Y", 10, .4)
        m.anneau("Trim", (0, 0, .62), 3.3, .13, 24, 4)
        m.boite(-2.4, 2.4, -2.4, 2.4, .4, 1.1)
        m.tonneau(-4.6, 4.8, 0, 1.0, 2.3), m.seau(-3.0, 5.4)
    # moyeux, rais, billots
    for i in range(2):
        m.cyl("WoodB", (-15.6 + i * 1.7, -6.6, 0), (-15.6 + i * 1.7, -6.6, 1.5), .62, .56, 9), m.col((-15.6 + i * 1.7, -6.6, .75), (1.1, 1.1, 1.5))
    m.palissade([(-18.9, -20), (-18.9, 20.6), (18.9, 20.6), (18.9, 11.4)], 3.2)
    m.bac(-18, -12.6, -2, 9, .8, "bois", "poireaux", dens=.75), m.bac(-18, -12.6, 11, 19.4, .8, "bois", "fleurs", ("Fleur", "AccentB"), .7)
    m.buches(-9.6, 11.3, 8, 4.4, 2.2)
    for i in range(5):                                                           # grumes
        m.cyl("Wood", (4 + (i % 3) * 1.9 + (i > 2) * .95, 13, .9 + (i > 2) * 1.6), (4.2 + (i % 3) * 1.9 + (i > 2) * .95, 19.6, .9 + (i > 2) * 1.6), .95, .88, 9)
        for y in (12.98, 19.62):
            m.cyl("WoodB", (4 + (i % 3) * 1.9 + (i > 2) * .95 + (.2 if y > 15 else 0), y, .9 + (i > 2) * 1.6), (4 + (i % 3) * 1.9 + (i > 2) * .95 + (.2 if y > 15 else 0), y + (.05 if y > 15 else -.05), .9 + (i > 2) * 1.6), .8, .8, 9)
    m.boite(3.1, 8.9, 13, 19.6, 0, 1.9), m.boite(4.1, 7.9, 13, 19.6, 1.9, 3.4)
    m.pas_japonais([(-1, -17.4, 1.5), (1.4, -19.8, 1.4)])
    m.point("cour", 0, -14, .3), m.point("charrette", 6.2, -17, 0), m.point("aire", -8, -17, 0), m.point("enseigne", 0, -10, 20)


def _pan(u, v, s, yb, yh, i):
    """Pan i du toit brisé (1 : raide avec son égout relevé, 2 : doux), u de gauche à droite vu du dehors."""
    y = lerp(yb, yh, u) if s > 0 else lerp(yh, yb, u)
    if i == 2:
        a, b = PROFIL[2], PROFIL[3]
        return (-s * lerp(a[0], b[0], v), y, lerp(a[1], b[1], v))
    k = .22
    a, b, t = (PROFIL[0], PROFIL[1], v / k) if v < k else (PROFIL[1], PROFIL[2], (v - k) / (1 - k))
    return (-s * lerp(a[0], b[0], t), y, lerp(a[1], b[1], t))


@modele("maison_charron_interieur", "Atelier du charron : établi, roue au chevalet, tour à grand volant, mur d'outils, forge ; mezzanine avec lit et table. À charger de près.",
        dict(Accent=(72, 104, 96), AccentB=(190, 120, 66), WoodB=(168, 128, 84)), "charron", True, 2)
def charron_int(m):
    _charron_def(m)
    x0, x1, y0, y1, H = -9.9, 9.9, -6.9, 9.9, 14.6
    m.bx("Sol", x0, y0, .5, x1 - x0, y1 - y0, .1)
    m.plafond(x0, x1, 1.6, y1, H, 3.6, trou=(-9.8, -6.2, 1.6, 7.4))
    m.poutre("Wood", (x0, 1.5, H - .75), (x1, 1.5, H - .75), .9, 1.3, g=.03), m.boite(x0, x1, 1, 2, H - 1.4, H), m.col_rampe((-6.42, -5.8, 4.6), (-6.42, 7.4, H + 4), .4, 2.6)
    m.escalier((-8, -5.8, .6), (-8, 7.4, H), 3.4, rampe=(1,))
    m.garde_corps((-6.1, 1.6), (9.8, 1.6), 3.4, H, croix=True), m.garde_corps((-6.1, 1.6), (-6.1, 7.4), 3.4, H)
    with m.a(0, 0, .6):
        with m.a(8.2, -2.2, 0, -90):                                             # établi contre le mur est
            m.bc("WoodB", 0, 0, 3.2, 7.4, 2.4, .5, g=.03), m.boite(-3.7, 3.7, -1.2, 1.2, 0, 3.45)
            for x in (-3, 3):
                for y in (-.8, .8):
                    m.poutre("Wood", (x, y, 0), (x, y, 3), .6, g=.03)
            m.bc("WoodB", 0, 0, 1, 6.4, 1.8, .2), m.bc("Wood", -2.6, -1.4, 2.8, 1.4, .4, 1.5), m.cyl("Trim", (-2.6, -2.3, 2.7), (-2.6, -1.4, 2.7), .13, n=6), m.poutre("WoodB", (-3.1, -2.2, 2.7), (-2.1, -2.2, 2.7), .12)
            m.poutre("WoodB", (-.6, -.3, 3.55), (1.4, .1, 3.6), .3), m.poutre("WoodB", (.2, .5, 3.55), (2.6, .3, 3.6), .3), m.bc("Wood", 2.4, -.5, 3.7, 1.2, .5, .5, 20), m.cruche(-1.6, .4, 3.45, .6)
        with m.a(9.8, -2.2, 0, -90):                                             # mur d'outils
            m.bc("WoodB", 0, -.12, 7.6, 7.6, .2, 3.6)
            for i in range(9):
                x, k = -3.3 + i * .82, i % 4
                m.poutre("Wood", (x, -.35, 6.4), (x + .05, -.35, 8.4), .13)
                if k == 0:
                    m.bc("Trim", x, -.35, 8.5, .8, .22, .35)
                elif k == 1:
                    m.bc("Etain", x, -.35, 6.3, .5, .08, .9)
                elif k == 2:
                    m.hexa("Etain", [(x - .5, -.42, 5.9), (x + .1, -.42, 6.2), (x + .1, -.3, 6.2), (x - .5, -.3, 5.9)], [(x - .5, -.42, 6.9), (x + .1, -.42, 6.7), (x + .1, -.3, 6.7), (x - .5, -.3, 6.9)])
                else:
                    m.anneau("Trim", (x, -.35, 6.1), .35, .06, 8, 4, "Y")
        with m.a(-1, -1.6, 0, 20):                                               # roue au chevalet
            for s in (-1, 1):
                m.poutre("Wood", (-1.6, s * 1.1, 0), (0, s * .75, 3.9), .4), m.poutre("Wood", (1.6, s * 1.1, 0), (0, s * .75, 3.9), .4), m.poutre("Wood", (-1.2, s, .9), (1.2, s, .9), .3)
            m.roue((0, 0, 4.0), 2.5, "Y", 12, .42, False, n=24), m.poutre("Trim", (0, -1.2, 4), (0, 1.2, 4), .2), m.boite(-2.4, 2.4, -1.1, 1.1, 0, 6.3)
        with m.a(4.6, 6.6, 0, 0):                                                # tour à grand volant
            m.roue((-2.6, 0, 3.4), 3.0, "X", 6, .45, n=24), m.poutre("Wood", (-3.4, 0, 0), (-3.4, 0, 3.6), .5), m.poutre("Wood", (-1.8, 0, 0), (-1.8, 0, 3.6), .5), m.poutre("Trim", (-3.6, 0, 3.4), (-1.4, 0, 3.4), .2)
            m.bc("WoodB", 1.6, 0, 2.9, 5, 1.1, .4), m.poutre("Wood", (-.4, 0, 0), (-.4, 0, 4), .6), m.poutre("Wood", (3.6, 0, 0), (3.6, 0, 4), .6)
            m.tour("WoodB", [(.3, 0), (.5, .4), (.4, 1), (.75, 1.6), (.75, 2.1), (.35, 2.6), (.3, 3.4)], 10, m=Matrix.Translation((-.1, 0, 3.6)) @ Matrix.Rotation(math.pi / 2, 4, "Y")), m.boite(-3.7, 4, -.6, .6, 0, 4), m.boite(-3, -2.2, -2.8, 2.8, .4, 6.4)
        for i in range(12):                                                      # rais en faisceau
            m.poutre("WoodB", (-3.4 + (i % 4) * .3, 8.6 + (i // 4) * .28, 0), (-3.2 + (i % 4) * .24, 9.2 + (i // 4) * .2, 4.6 + m.u(-.2, .2)), .2)
        m.boite(-3.6, -2.2, 8.4, 9.9, 0, 4.4), m.sac(-1.2, 8.8, 0, .9), m.tonneau(8.8, 8.8), m.tabouret(3.6, -1.4)
        for i in range(24):                                                      # copeaux
            m.bc("Pain", m.u(-3, 8), m.u(-5, 5), .06, .5, .16, .08, m.u(0, 180))
    m.lampe(2.4, -1.8, 21, 1.3, 6.8, 30, 1.9), m.lampe(4, 5.6, 13.2, 1, 1.2), m.lampe(1, 6, 28.6, 1.1, 5.4, 28, 1.6)
    m.poutre("Wood", (x0, -1.8, 21), (x1, -1.8, 21), .8, 1.0, g=.03), m.boite(x0, x1, -2.2, -1.4, 20.5, 21.5)
    with m.a(0, 0, H):                                                           # mezzanine
        m.lit(7, 6, 0, 0), m.coffre(3.2, 8.8, 0), m.table(-1.4, 6, 4.6, 2.4), m.chaise(-1.4, 4.1, 180), m.tabouret(1.6, 6), m.bougie(-2.4, 6, 3.2), m.miche(-.8, 6.2, 3.2, .5), m.cruche(.2, 5.6, 3.2, .7)
        m.armoire(-4.4, 8.9, 0, 0, 3.6, 6), tapis(m, 3.2, 5, 4, 3.4)
    m.point("charron_etabli", 5.4, -2.2, .6), m.point("charron_roue", -1.8, -4.6, .6), m.point("mezzanine", 2, 3.4, H), m.point("lit", 4, 6, H)


# ================================================================================================= 5. l'herboriste
HX0, HX1, HY0, HY1 = -9, 6, -2, 12


def fleche(c, s, v):
    """Pan c (0 devant, 1 droite, 2 derrière, 3 gauche) d'une flèche carrée, évasée du pied, tordue du bout."""
    cx, cy = -1.5, 5
    r = 9.4 * (1 - v) ** 1.55 + .35 * (1 - v) + .12
    z = 18.2 + 27.5 * v ** 1.0 - 1.0 * (1 - v) * v * 4
    t = 2 * s - 1
    x, y = [(t, -1), (1, t), (-t, 1), (-1, -t)][c]
    ry = r * (7.9 / 8.4)
    b = max(0, v - .45) / .55
    return (cx + x * r + 5.6 * b * b, cy + y * ry - .9 * b * b, z - 2.6 * b * b * b)


@modele("maison_herboriste", "Maison de l'herboriste : haute flèche de bardeaux au bout tordu, séchoir ouvert dans le toit, serre vitrée, quatre carrés de simples autour d'un mortier de pierre.",
        dict(Roof=(118, 116, 84), RoofB=(94, 98, 74), Accent=(92, 116, 74), AccentB=(150, 112, 160), Fleur=(236, 200, 96), Wall=(232, 220, 186),
             Vitre=((206, 226, 196), "Glass"), Mauve=((166, 124, 186), "Divers"), Bleu=((110, 138, 196), "Divers"), _mousse=.34), "herboriste", lot=2)
def herboriste(m):
    x0, x1, y0, y1, H1, H2 = HX0, HX1, HY0, HY1, 11, 19.6
    m.deforme = plis(26, .0, 14, .3, 41, [(-1.5, -2)])
    m.socle(x0, x1, y0, y1)
    po, fb = (5, 10, .5, 9), (11.2, 14, 4.4, 7.8)
    with cote(m, "S", x0, x1, y0, y1) as L:
        m.mur("Stone", 0, L, 0, H1, 1.2, [po, fb]), m.soubassement(0, L, 2.2, sauf=[po[:2]])
        m.porte_c(*po, 1.2, style="jour", lanterne=-1), m.fenetre(*fb, 1.2, carreaux=(2, 2), fleurs=True)
        for s in (-1, 1):                                                        # porche étroit de bois noueux et sa glycine
            x = 7.5 + s * 3.5
            m.poutre("Wood", (x, -3.6, -3), (x - s * .5, -3.4, 10.4), .5, arc=.3 * s, haut=(1, 0, 0), g=.05), m.boite(x - .5, x + .3, -3.9, -3.2, 0, 10), m.poutre("Wood", (x - s * .4, -4, 10.2), (x - s * .4, 0, 10.8), .4)
        for i in range(5):
            m.poutre("Wood", (3.4, -3.9 + i * .9, 10.7 + i * .1), (11.6, -3.9 + i * .9, 10.7 + i * .1), .24)
        m.boite(3.6, 11.4, -4, 0, 10.2, 11)
        m.lierre([(11.2, -3.7, 0), (11.3, -3.8, 4), (10.8, -3.8, 8), (10.2, -3.4, 11.1), (7.5, -2.6, 11.4), (4.4, -2.8, 11.3)], 46, 1.0)
        for i in range(11):                                                      # grappes de glycine
            x, y, l = 3.8 + i * .72, -3.6 + m.u(-.5, 1.8), m.u(1.0, 1.8)
            m.tour("Mauve" if i % 3 else "AccentB", [(.02, -l), (.2, -l * .55), (.32, -l * .12), (.05, .05)], 6, x, y, 10.6, bouchons=False)
    for c, fs in (("O", [(5, 8.4, 4.4, 8.4)]), ("N", [(5.6, 9, 4.4, 8.4)]), ("E", [])):
        with cote(m, c, x0, x1, y0, y1) as L:
            m.mur("Stone", 0, L, 0, H1, 1.2, fs), m.soubassement(0, L, 2)
            for f in fs:
                m.fenetre(*f, 1.2)
    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
        m.chaine(x + (.45 if x < 0 else -.45), y + (.45 if y < 0 else -.45), 0, H1 - .8)
    e = .9
    X0, X1, Y0, Y1 = x0 - e, x1 + e, y0 - e, y1 + e
    for c, fs, mo in (("S", [(3, 6.2, H1 + 2.2, H1 + 6), (10.6, 13.8, H1 + 2.2, H1 + 6)], "courbe"), ("E", [(6.2, 9.6, H1 + 2.2, H1 + 6)], "courbe"), ("N", [(6.4, 9.8, H1 + 2.2, H1 + 6)], "echarpe"), ("O", [(6, 9.4, H1 + 2.2, H1 + 6)], "courbe")):
        with cote(m, c, X0, X1, Y0, Y1) as L:
            m.poutre("Wood", (-.1, .3, H1 - .4), (L + .1, .3, H1 - .4), .9, .9, g=.03)
            m.mur("Wall", 0, L, H1, H2 + .3, .9, fs), m.pans(0, L, H1 - .05, H2, fs, mo)
            for f in fs:
                m.fenetre(*f, .9, fleurs=c == "S")
            for i in range(5):
                m.poutre("Wood", (lerp(.6, L - .6, i / 4), 1.2, H1 - 1.2), (lerp(.6, L - .6, i / 4), -.3, H1 - 1.2), .55, .7, fin=.8)
    m.bx("Wood", X0 + .5, Y0 + .5, H1 - .8, X1 - X0 - 1, Y1 - Y0 - 1, .8)
    # la flèche
    tr = lambda s, v: .33 < s < .67 and .17 < v < .33
    for c in range(4):
        m.couverture(lambda s, v, c=c: fleche(c, s, v), 3, 9, 1.95, 2.1, autre=.3, trou=tr if c == 0 else None)
        for k in range(6):
            m.col_pan(lambda s, v, c=c, k=k: fleche(c, s, (k + v) / 6))
        P = [Vector(fleche(c, 1, i / 12)) for i in range(13)]                    # arêtiers
        for a, b in zip(P, P[1:]):
            m.poutre("RoofB", tuple(a + Vector((0, 0, .55))), tuple(b + Vector((0, 0, .7))), .7 * max(.35, 1 - (a.z - 18) / 40), .4, n=1)
    b = Vector(fleche(0, .5, 1))
    m.tube("Trim", [tuple(b + Vector((-.4, 0, -.8))), tuple(b + Vector((0, 0, .8))), tuple(b + Vector((.15, 0, 3.4)))], .1, 5)
    m.anneau("Trim", tuple(b + Vector((.15, 0, 1.6))), .5, .06, 10, 4, "Y")
    for s in (-1, 1):                                                            # girouette en feuille
        m.hexa("Cuivre", [tuple(b + Vector((.15 + q, y, 3.0 + z))) for q, y, z in ((0, -.06, -.1), (s * 1.0, -.06, -.55), (s * 1.0, .06, -.55), (0, .06, -.1))], [tuple(b + Vector((.15 + q, y, 3.0 + z))) for q, y, z in ((0, -.06, .1), (s * 1.5, -.06, .45), (s * 1.5, .06, .45), (0, .06, .1))])
    # lucarne-séchoir ouverte
    with m.a(-1.5, -.6, 23.0):
        m.bx("Charbon", -2, .2, -.4, 4, 4, 4.4)
        for s in (-1, 1):
            m.poutre("Wood", (s * 2.1, -1.4, -.4), (s * 2.1, -1.4, 4), .45, .5), m.bx("WoodB", s * 2.1 - .15, -1.3, -.4, .3, 4, 4.3)
        m.bc("WoodB", 0, -1.3, -.4, 5, 1.6, .3), m.poutre("Wood", (-2.6, -1.4, 4.1), (2.6, -1.4, 4.1), .45), m.poutre("Wood", (-2, -.7, 3.3), (2, -.7, 3.3), .2)
        for s in (-1, 1):
            f = lambda u, v, s=s: (s * lerp(3.1, 0, v), lerp(-2.3, 4.2, u) if s > 0 else lerp(4.2, -2.3, u), lerp(3.7, 6.6, v))
            m.couverture(f, 1, 1, 1.9, 2.1, autre=.3), m.col_pan(f)
        m.prisme("WoodB", [(-2.3, 4.1), (2.3, 4.1), (0, 6.3)], -1.5, -1.3)
        for i in range(5):
            m.botte(-1.6 + i * .8, -.7, 3.2, 1.5, ("Mauve", "Fleur", "Foliage", "Bleu", "Paille")[i])
        m.boite(-2.4, 2.4, -1.6, 3.5, -.5, 4.6)
    m.cheminee(-7.4, 9.6, 20, 34, 2.7, 2.6, 1)
    # la serre
    sx0, sx1, sy0, sy1 = 6.2, 16.6, 1, 11
    m.bx("Stone", sx0, sy0 + .2, -3, sx1 - sx0 - .2, sy1 - sy0 - .4, 3.1)
    with cote(m, "S", sx0, sx1, sy0, sy1) as L:
        m.mur("Stone", 0, L, 0, 2.8, .9, col=False), m.soubassement(0, L, 1.8)
        m.prisme("Vitre", [(0, 2.8), (L - .2, 2.8), (L - .2, 7.4), (0, 11.4)], .3, .42)
        for i in range(5):
            x = lerp(.2, L - .2, i / 4)
            m.poutre("Wood", (x, .3, 2.8), (x, .3, lerp(11.4, 7.4, x / L)), .4, .36, haut=(1, 0, 0))
        for z in (2.95, 5.2):
            m.poutre("Wood", (0, .28, z), (L, .28, z), .4, .34)
        m.poutre("Wood", (0, .28, 11.5), (L + .3, .28, 7.4), .45, .5)
    with cote(m, "N", sx0, sx1, sy0, sy1) as L:
        m.mur("Stone", 0, L, 0, 2.8, .9, col=False), m.prisme("Vitre", [(.2, 2.8), (L, 2.8), (L, 11.4), (.2, 7.4)], .3, .42)
        for i in range(4):
            x = lerp(.2, L - .2, i / 3)
            m.poutre("Wood", (x, .3, 2.8), (x, .3, lerp(7.4, 11.4, x / L)), .4, .36, haut=(1, 0, 0))
        m.poutre("Wood", (-.3, .28, 7.4), (L, .28, 11.5), .45, .5), m.poutre("Wood", (0, .28, 2.95), (L, .28, 2.95), .4, .34)
    with cote(m, "E", sx0, sx1, sy0, sy1) as L:
        m.mur("Stone", 0, L, 0, 2.8, .9, col=False), m.soubassement(0, L, 1.8), m.bx("Vitre", .2, .3, 2.8, L - .4, .12, 4.6)
        for i in range(5):
            x = lerp(.2, L - .2, i / 4)
            m.poutre("Wood", (x, .3, 2.8), (x, .3, 7.4), .4, .36, haut=(1, 0, 0))
        for z in (2.95, 5.2, 7.4):
            m.poutre("Wood", (-.2, .28, z), (L + .2, .28, z), .42, .36)
    m.hexa("Vitre", [(sx0, sy0 + .3, 11.4), (sx1 - .2, sy0 + .3, 7.4), (sx1 - .2, sy1 - .3, 7.4), (sx0, sy1 - .3, 11.4)], [(sx0, sy0 + .3, 11.55), (sx1 - .2, sy0 + .3, 7.55), (sx1 - .2, sy1 - .3, 7.55), (sx0, sy1 - .3, 11.55)])
    for i in range(5):
        y = lerp(sy0 + .3, sy1 - .3, i / 4)
        m.poutre("Wood", (sx0, y, 11.7), (sx1 + .2, y, 7.6), .34, .36)
    m.poutre("Wood", (11.3, sy0 + .3, 9.75), (11.3, sy1 - .3, 9.75), .3, .3)
    m.boite(sx0, sx1, sy0, sy1, 0, 7.6), m.col_rampe((sx1, 6, 7.7), (sx0, 6, 11.8), 10, 1.6)
    for i in range(4):
        m.pot(8 + i * 2.2, -.3, 0, 1.0 + .15 * (i % 2), ("Mauve", "Fleur", "Bleu", "AccentB")[i])
    # jardin en croix autour du mortier
    for i, (a, b, c, d) in enumerate(((-17.6, -6.4, -20.6, -14.8), (3.4, 14.8, -20.6, -14.8), (-17.6, -6.4, -12.4, -6.6), (3.4, 14.8, -12.4, -6.6))):
        m.bac(a, b, c, d, .75, "bois" if i % 3 else "pierre", ("simples", "lavande", "poireaux", "simples")[i], (("Fleur", "Cloth", "Mauve"), ("Mauve", "Bleu"), ("Fleur",), ("Bleu", "AccentB", "Fleur"))[i], (.68, .68, .74, .68)[i])
    m.tour("StoneB", [(1.9, -3), (1.9, .3), (1.1, .5), (1.0, 1.4), (1.7, 2.0), (1.95, 3.1), (1.6, 3.1), (1.2, 2.2)], 14, -1.5, -13.6), m.col((-1.5, -13.6, 1.55), (3.0, 3.0, 3.1))
    m.poutre("WoodB", (-1.6, -13.5, 2.3), (-.4, -14.2, 5.2), .45, fin=.7), m.touffe("Foliage", (-1.5, -13.6, 2.7), 1.0, 14, .6, .4)
    m.pas_japonais([(-1.4, -17.6, 1.4), (-1.6, -20.6, 1.3), (-3.8, -13.6, 1.0), (.9, -13.6, 1.0), (-1.3, -9.8, 1.4), (-1.6, -7, 1.35)])
    m.dallage(-5.6, 2.6, -5.6, -2, .25)
    m.claie([(-3.6, -21.4), (-18.9, -21.4), (-18.9, 14)], 2.9, 3.0), m.claie([(.6, -21.4), (18.9, -21.4), (18.9, 14)], 2.9, 3.0)
    # séchoir à claies contre le mur ouest
    with m.a(-9.2, 5, 0, 270):
        for x in (-4, 4):
            for y in (-1, -3.6):
                m.poutre("Wood", (x, y, -3), (x, y, 7), .4), m.boite(x - .2, x + .2, y - .2, y + .2, 0, 7)
        for z, t in ((2.2, "Mauve"), (4.2, "Foliage"), (6.2, "Fleur")):
            for y in (-1, -3.6):
                m.poutre("Wood", (-4.2, y, z), (4.2, y, z), .22)
            m.bx("Paille", -4, -3.6, z + .05, 8, 2.6, .12)
            for i in range(5):
                m.touffe(t if i % 2 else "FoliageB", (-3.2 + i * 1.6, -2.3, z + .15), .75, 8, .55, .4)
        m.boite(-4.2, 4.2, -3.8, -.8, 0, 6.5)
    m.tonneau(7.6, 12.8), m.banc(3, 13.4, 5), m.pot(-7.6, -3.4, 0, 1.2, "Bleu")
    m.point("mortier", -1.5, -16.4, 0), m.point("serre", 11.4, -2.4, 0), m.point("sechoir", -14.6, 5, 0)


# ================================================================================================= 6. la jumelle
@modele("maison_jumelle", "Maison jumelle, deux familles : deux pignons sur rue, l'un à colombage et volets bleus, l'autre chaulé à volets rouges, une seule cheminée, une corde à panier entre les deux "
        "fenêtres, potager au cordeau d'un côté, fleurs folles et cheval de bois de l'autre.",
        dict(Roof=(196, 120, 76), RoofB=(136, 104, 92), Wall=(236, 208, 156), Accent=(78, 112, 150), Rouge=((176, 72, 54), "Wood"), AccentB=(186, 82, 58), Fleur=(238, 190, 88),
             Rose=((226, 132, 140), "Divers"), Chaux=((242, 236, 222), "Wall"), _mousse=.12), "deux familles", lot=2, matieres=TUILE)
def jumelle(m):
    A, B = (-17, 0, -5, 11), (0, 16.4, -7.6, 10)
    m.deforme = plis(16, .5, 18, .25, 51, [(-4.2, -5), (4.2, -7.6)])
    HA, HB, ZA, ZB = 13, 14.6, 29.4, 33
    m.socle(*A, sauf="E"), m.socle(*B, sauf="O")
    # famille de gauche : colombage
    po, f = (10.4, 15.4, .5, 9), (3, 7, 4.2, 8.4)
    with cote(m, "S", *A) as L:
        m.mur("Stone", 0, L, 0, 3.6, 1.15, [(po[0], po[1], .5, 3.6)]), m.mur("Wall", 0, L, 3.6, HA, 1, [(po[0], po[1], 3.6, 9), f], portes=False)
        m.pans(0, L, 3.4, HA, [(po[0], po[1], 0, 9), f], "croix", bas=False), m.soubassement(0, L, 1.8, sauf=[po[:2]])
        m.porte_c(*po, 1, style="jour", nom="gauche", lanterne=-1), m.fenetre(*f, fleurs=True)
        m.poutre("Wood", (0, -.1, 3.5), (po[0] - .5, -.1, 3.5), .5, .6)
        c, fh = L / 2, (6.7, 10.3, HA + 2.6, HA + 6.6)
        m.pignon("Wall", 0, L, HA, ZA - .2), m.col_pignon(0, L, HA, ZA - .5, 1, 5)
        m.pans(3.4, L - 3.4, HA + .3, HA + 7.6, [fh], "epi", bords=False, bas=False), m.fenetre(*fh, applique=True, fleurs=True)
        m.poutre("Wood", (c, -.1, HA + 7.6), (c, -.1, ZA - 1), .5, .7, haut=(1, 0, 0))
        for s in (-1, 1):
            m.poutre("Wood", (c + s * 3.4, -.1, HA + 7.6), (c + s * .3, -.1, HA + 12.2), .5, .6, haut=(0, -1, 0))
    for c, fs, mo in (("O", [(3.6, 7.2, 4.2, 8.4), (10, 13.2, 4.2, 8.4)], "echarpe"), ("N", [(5, 8.6, 4.2, 8.4)], "grille")):
        with cote(m, c, *A) as L:
            m.mur("Stone", 0, L, 0, 3.6, 1.15), m.mur("Wall", 0, L, 3.6, HA, 1, fs, portes=False), m.pans(0, L, 3.4, HA, fs, mo)
            for q in fs:
                m.fenetre(*q)
            if c == "N":
                m.pignon("Wall", 0, L, HA, ZA - .2), m.col_pignon(0, L, HA, ZA - .5, 1, 5), m.pans(3.4, L - 3.4, HA + .1, HA + 6, [], "croix", bords=False, bas=False), m.poutre("Wood", (L / 2, -.1, HA + 6), (L / 2, -.1, ZA - 1), .5, .7, haut=(1, 0, 0))
    m.toit_rue(*A, HA, ZA, 1.4, 1.5, forme="ecaille", rang=2.35, larg=2.6, cle="Roof", cle2="Roof")
    # famille de droite : chaux, étage haut, bardeaux
    po, f = (1.6, 6.6, .5, 9), (9.6, 13.4, 4.2, 8.6)
    with cote(m, "S", *B) as L:
        m.mur("Chaux", 0, L, 0, HB, 1.2, [po, f]), m.soubassement(0, L, 3, sauf=[po[:2]])
        m.porte_c(*po, 1.2, cle="Rouge", style="planches", nom="droite", linteau="bois", gond=1), m.fenetre(*f, 1.2, volets="Rouge", fleurs=True)
        c, fh = L / 2, (6.4, 10, HB + 2.4, HB + 6.6)
        m.pignon("Chaux", 0, L, HB, ZB - .2), m.col_pignon(0, L, HB, ZB - .5, 1, 5), m.fenetre(*fh, applique=True, volets="Rouge", fleurs=True)
        m.poutre("Wood", (-.1, -.1, HB), (L + .1, -.1, HB), .5, .7)
        m.anneau("StoneB", (c, -.05, HB + 12), 1.15, .28, 14, 4, "Y"), m.cyl("Glass", (c, -.12, HB + 12), (c, .1, HB + 12), 1.0, n=14), m.bc("Wood", c, -.16, HB + 12, .16, .12, 2), m.bc("Wood", c, -.16, HB + 12, 2, .12, .16)
        m.cadran(12.2, -.08, 12.0)
    for c, fs in (("E", [(4, 7.6, 4.2, 8.6), (11, 14, 4.2, 8.6)]), ("N", [(6, 9.6, 4.4, 8.6)])):
        with cote(m, c, *B) as L:
            m.mur("Chaux", 0, L, 0, HB, 1.2, fs), m.soubassement(0, L, 2.6)
            for q in fs:
                m.fenetre(*q, 1.2, volets="Rouge")
            if c == "N":
                m.pignon("Chaux", 0, L, HB, ZB - .2), m.col_pignon(0, L, HB, ZB - .5, 1, 5), m.fenetre(6.6, 9.6, HB + 3, HB + 6.4, applique=True, volets="Rouge")
    with cote(m, "O", *B) as L:                                                  # mur mitoyen, qui dépasse d'un côté et de l'autre
        m.mur("Chaux", 0, L, 0, HB, 1.2), m.soubassement(L - 2.6, L, 2.6)
    with cote(m, "E", *A) as L:
        m.mur("Wall", 0, L, 0, HA, 1)
    m.toit_rue(*B, HB, ZB, 1.3, 1.6, forme="bardeau", rang=2.3, larg=2.4, cle="RoofB", cle2="RoofB")
    m.poutre("Trim", (-.1, -7, 13.2), (-.1, 12, 13.5), 1.0, .5), m.poutre("Trim", (-.1, -7, 13), (-.1, -7.3, 3), .34), m.tonneau(-.6, -8.4, 0, 1.0, 2.8)
    m.cheminee(.2, 4.6, 12, 38, 5.2, 3.2, 3)
    # porche partagé au-dessus de la porte de gauche, banc commun
    with m.a(-4.1, -5, 0):
        p = lambda s, v: (lerp(-3.9, 3.9, s), lerp(-4, 0, v), lerp(9.9, 12.4, v))
        m.couverture(p, 1, 1, 2.0, 2.3, "ecaille", cle="Roof", cle2="Roof"), m.col_pan(p)
        for s in (-1, 1):
            m.poutre("Wood", (s * 3.3, -3.4, -3), (s * 3.3, -3.4, 10), .5, g=.03), m.boite(s * 3.3 - .25, s * 3.3 + .25, -3.65, -3.15, 0, 10)
        m.poutre("Wood", (-3.9, -3.4, 10), (3.9, -3.4, 10), .5, .6)
    with m.a(4.1, -7.6, 0):
        p = lambda s, v: (lerp(-3.5, 3.5, s), lerp(-2.6, 0, v), lerp(10.4, 12.2, v))
        m.couverture(p, 1, 1, 2.0, 2.2, cle="RoofB", cle2="RoofB"), m.col_pan(p)
        for s in (-1, 1):
            m.poutre("Wood", (s * 3, -.1, 7.6), (s * 3, -2.3, 10.4), .42)
    m.dallage(-8, -.3, -9.6, -5, .28), m.dallage(.3, 8.4, -11, -7.6, .24)
    # corde à panier d'une fenêtre à l'autre
    a, b = (-6.2, -6.1, HA + 5.4), (6.0, -8.4, HB + 5.6)
    P = [tuple(Vector(a).lerp(Vector(b), i / 8) - Vector((0, 0, 1.5 * math.sin(math.pi * i / 8)))) for i in range(9)]
    m.tube("Paille", P, .06, 4)
    q = Vector(P[3])
    for s in (-1, 1):
        m.poutre("Paille", tuple(q), tuple(q + Vector((s * .6, 0, -1.6))), .06)
    m.tour("Paille", [(.5, -2.5), (.72, -1.7), (.6, -1.7), (.45, -2.3)], 9, *q), m.miche(q.x, q.y, q.z - 2.25, .5)
    # jardins : au cordeau à gauche, en folie à droite
    m.palissade([(0, -12.6), (0, -21)], 2.8, "Accent", "piquets")
    m.palissade([(-2.2, -21), (-18.9, -21), (-18.9, 20)], 2.8, "Accent", "piquets")
    for i in range(3):
        m.bac(-17.6, -9.6, -19.8 + i * 4.2, -17 + i * 4.2, .8, "bois", ("choux", "poireaux", "choux")[i], dens=.72)
    m.pas_japonais([(-4.4, -11.4, 1.3), (-4.1, -14.4, 1.3), (-4.4, -17.4, 1.3), (-4, -20, 1.2), (4.6, -13, 1.2), (5.6, -15.8, 1.35), (4.4, -18.6, 1.1), (5.2, -20.5, 1.2)])
    m.claie([(8.4, -21), (18.9, -21), (18.9, 6)], 2.5, 2.2)
    m.bac(9.4, 17.8, -19.8, -16.4, .7, "pierre", "fleurs", ("Rose", "Fleur", "AccentB", "Cloth"), .7), m.bac(9.6, 15.6, -10.6, -8.0, .7, "pierre", "rosiers", ("Rose", "Fleur"))
    m.cheval(12.4, -13.4, 0, -28), m.roue((16.9, -9.6, 1.6), 1.6, Matrix.Rotation(.9, 4, "Z") @ Matrix.Rotation(-.25, 4, "X"), 6, .25, False, n=14)
    m.boite(16.2, 17.6, -10.6, -8.6, 0, 3)
    m.muret([(-18.9, 20.6), (18.9, 20.6), (18.9, 7)], 2.4)
    m.buches(-15, 11.4, 6, 4.4), m.tonneau(-7, 12.6), m.banc(3, 11.4, 5.4), m.tonneau(12, 11.8, 0, .9, 2.3)
    for x in (-7.8, 9.2):                                                        # linge des deux familles sur la même corde
        m.poutre("Wood", (x, 16.4, -3), (x, 16.4, 7.2), .4, g=.03), m.boite(x - .25, x + .25, 16.15, 16.65, 0, 7)
    m.tube("Paille", [(-7.8, 16.4, 6.9), (.7, 16.4, 6.1), (9.2, 16.4, 6.9)], .05, 3)
    for a, b, h, c in ((-6.4, -3.6, 3.2, "Accent"), (-3, -.8, 2.6, "Cloth"), (1.4, 4.2, 3.4, "AccentB"), (4.8, 7.4, 2.8, "Cloth")):
        m.drap((a, 16.4), (b, 16.4), 6.3, h, "Bleu" if c == "Accent" else c)
    m.point("porte_gauche", -4.2, -9, .3), m.point("porte_droite", 4.2, -11, .3), m.point("banc", 3, 13.4, 0), m.point("cheval", 9.6, -14.6, 0)
