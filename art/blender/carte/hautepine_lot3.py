"""Lot 3 de Hautépine : les six maisons répétées (chacune revient souvent : six silhouettes franches), et l'outillage commun des lots 3 et 4."""
import math

import hautepine_outils as H
import hautepine_planches as PL
import hautepine_socle as S
from hautepine_outils import D, TAU, Matrix, Vector, cote, lerp

S.LIBRES.add("Feuille")
MODELES, modele = H.catalogue()
MAISON = dict(tri=24000, pieces=6, lods=(1, 2))
BASE = dict(_mousse=.36, _pieces=dict(H.PEAUX, Terre="Divers"))
DEDANS = dict(_mousse=0, _pieces=H.INTERIEUR, **{k: v for k, v in H.CLAIR.items() if k != "_mousse"})
LP, HP = 6.2, 9.2                                   # porte : largeur, hauteur


# ------------------------------------------------------------------------------------------------- outillage
def profil_z(av, ar=None):
    """Hauteur du dessous du toit en q (travers du faîte) ; av = [(q, z)] de l'égout au faîte, ar = autre versant (miroir par défaut)."""
    yf = av[-1][0]
    ar = ar or [(2 * yf - a, z) for a, z in av]

    def f(q):
        P = sorted(av + ar[:-1])
        if q <= P[0][0]:
            return P[0][1]
        for (a, za), (b, zb) in zip(P, P[1:]):
            if q <= b:
                return lerp(za, zb, (q - a) / (b - a))
        return P[-1][1]
    return f


def porte_centre(c, hz=0.0, l=LP, h=HP):
    return (c - l / 2, c + l / 2, hz, hz + h)


def murs(m, A, z0, z1, portes=None, fen=None, t=1.2, dedans=False, socle=True, pierre=True, cotes="SENO", style="chevron", lanterne=True, volets="Accent"):
    """Quatre murs de rondins. portes / fen = {côté: [(x0, x1, z0, z1)]} dans le repère du mur."""
    for c in cotes:
        with cote(m, c, *A) as L:
            p, f = (portes or {}).get(c, []), (fen or {}).get(c, [])
            m.rondins(0, L, z0, z1, t, p + f, .64, .9, decal=c in "EO")
            if socle:
                m.soubassement(0, L, z0 + 1.3 if pierre else z0, .5, sauf=[(o[0] - .7, o[1] + .7) for o in p])
            for o in p:
                m.porte(*o, t, "Accent", style=style, dedans=dedans, lanterne=lanterne, seuil=False)
            for q in f:
                m.fenetre_bois(*q, t, carreaux=(2, 2), dedans=dedans, volets=volets)


def pignon(m, c, A, z0, F, sens, trous=(), t=.7, **kw):
    """Pignon de planches du côté c, fermé jusqu'au toit. F(q) = dessous du toit ; sens(x) = q à l'abscisse x du mur."""
    with cote(m, c, *A) as L:
        m.planches(.1, L - .1, z0, lambda x: F(sens(x)) - .05, t, list(trous), 1.5, pas_col=4.6, **kw)
        for q in trous:
            m.fenetre_bois(*q, t, carreaux=(2, 2), volets=None)
        m.rond("Rondin", (-.3, t * .3, z0), (L + .3, t * .3, z0), .46, .42, 8)


def pignons_x(m, A, z0, F, fen=None, cotes="EO", **kw):
    """Pignons est et ouest d'un toit à faîtage le long de X (profil en y)."""
    x0, x1, y0, y1 = A
    for c in cotes:
        pignon(m, c, A, z0, F, (lambda x: y0 + x) if c == "E" else (lambda x: y1 - x), (fen or {}).get(c, ()), **kw)


def pignons_y(m, A, z0, F, fen=None, cotes="SN", **kw):
    """Pignons avant et arrière d'un toit à faîtage le long de Y (profil en q = -x)."""
    x0, x1, y0, y1 = A
    for c in cotes:
        pignon(m, c, A, z0, F, (lambda x: -(x0 + x)) if c == "S" else (lambda x: -(x1 - x)), (fen or {}).get(c, ()), **kw)


def toit_y(m, y0, y1, av, ar=None, **kw):
    """Toit à faîtage le long de Y ; profil [(q, z)] avec q = -x (av = versant est)."""
    with m.a(0, 0, 0, 90):
        m.grand_toit(y0, y1, av, ar, **kw)


def bas_fen(x, w=3.0, z=4.2, h=3.8):
    return (x - w / 2, x + w / 2, z, z + h)


def sol_planches(m, x0, x1, y0, y1, z):
    m.bx("Sol", x0, y0, z - .14, x1 - x0, y1 - y0, .16)
    k = int((y1 - y0) / 1.5)
    for i in range(1, k):
        m.bx("Wood", x0, y0 + i * (y1 - y0) / k, z - .02, x1 - x0, .06, .05)


def souche_billot(m, x, y, z=0.0, hache=True):
    m.table_souche(x, y, z, 1.1, 2.0)
    if hache:
        m.hache(x + .2, y, z + 2.05, 20, 28, 1.0)


# ================================================================================================= 1. maison sur pilotis
@modele("hautepine_maison_pilotis", "Maison perchée à 6 studs sur pilotis croisés : haut pignon sur rue, galerie sur trois côtés au niveau des passerelles, escalier de travers.",
        BASE, emprise=(32.4, 26.4), **MAISON)
def pilotis(m):
    P = H.PONT
    A = (-9, 9, -4, 9.6)
    av = [(-12.2, 15.6), (-9.0, 18.4), (-4.4, 24.0), (0, 33.4)]
    F = profil_z(av)
    pts = [(-11.4, -7.8), (-4, -7.8), (4, -7.8), (11.4, -7.8), (-11.4, 2), (-4, 2), (4, 2), (11.4, 2), (-11.4, 10.6), (-4, 10.6), (4, 10.6), (11.4, 10.6)]
    m.pilotis(pts, P - .9, .56, croix=[(0, 1), (2, 3), (0, 4), (3, 7), (4, 8), (7, 11), (8, 9), (10, 11)])
    m.tablier(-12.4, 12.4, -8.6, 11.2, P, "X", 1.6)
    murs(m, A, P, 17.6, {"S": [porte_centre(9, P)]}, {"S": [bas_fen(2.6, 2.6, P + 3.4), bas_fen(15.4, 2.6, P + 3.4)], "E": [bas_fen(5, 3, P + 3.4)], "O": [bas_fen(8.6, 3, P + 3.4)], "N": [bas_fen(9, 4, P + 3.4)]},
         socle=False)
    pignons_y(m, A, 17.6, F, {"S": [(7.2, 10.8, 19.4, 23.8)], "N": [(7.4, 10.6, 19.6, 23.4)]})
    toit_y(m, -6.6, 11.8, av)
    for s in (-1, 1):                                   # chevalet du pignon : poutre et liens
        m.poutre("Wood", (s * 4.6, -4.6, 24.6), (0, -4.6, 29.0), .5, .6)
        m.poutre("Wood", (s * 8.6, -4.1, 13.4), (s * 10.8, -5.6, 16.4), .45, .55)
    m.rond("Rondin", (-5.2, -4.5, 24.6), (5.2, -4.5, 24.6), .42, .4, 8)
    # escalier de travers, palier devant la porte
    m.tablier(-5.2, 3.4, -12.6, -8.65, P, "Y", 1.4, col=False), m.bloc(-.9, -10.6, P - 1, P, 8.6, 3.95)
    m.pilotis([(-4.4, -12.0), (2.6, -12.0)], P - .9, .5)
    m.montee((-15.0, -10.6, 0), (-5.2, -10.6, P), 3.9, rampe=(-1, 1))
    z = P
    m.rambarde((-5.1, -12.5, z), (3.3, -12.5, z)), m.rambarde((3.3, -12.4, z), (3.3, -8.6, z), poteaux=(False, True))
    m.rambarde((3.4, -8.5, z), (12.3, -8.5, z)), m.rambarde((12.3, -8.4, z), (12.3, 11.0, z), poteaux=(False, True))
    m.rambarde((12.2, 11.1, z), (-12.3, 11.1, z)), m.rambarde((-12.3, 11.0, z), (-12.3, -8.4, z)), m.rambarde((-12.2, -8.5, z), (-5.3, -8.5, z), poteaux=(False, False))
    m.cheminee(5.6, 7.0, 17, 32, 2.4, 2.4, 1)
    m.buches(5.4, 6.0, 7, 3, 2.0, 0)
    m.tonneau(-6, 4, 0, .95, 2.5), m.panier(10.4, -6.6, P, "Paille", 1.1)
    with m.a(-6.6, -12.4, 4.4):
        m.lanterne_brume(.8, 14)
    m.poutre("Wood", (-6.6, -12.4, 4.4), (-4.4, -12, 4.6), .25)
    m.point("seuil", 0, -10.4, P), m.point("passerelle_ouest", -11, 0, P), m.point("passerelle_est", 11, 0, P)


# ================================================================================================= 2. maison double
@modele("hautepine_maison_double", "Deux logis sous un toit cassé aux deux faîtes décalés, deux portes, un seul perron couvert.",
        BASE, emprise=(44.4, 26.4), **MAISON)
def double(m):
    m.deforme = H.penche(18, .9, 30, .14, 11, portes=[(-7, -7), (7, -7)])
    Z = 1.6
    A = (-19, 19, -6.6, 9.4)
    m.fondation(-19, 19, -6.6, 9.4, Z, .3)
    g = [(-9.2, 11.8), (-6.6, 13.4), (-3.4, 21.8), (1.4, 31.4)]        # logis de gauche, haut
    d = [(-9.2, 11.8), (-6.6, 13.4), (-3.0, 19.2), (1.4, 25.0)]        # logis de droite, plus bas
    murs(m, A, Z, 13.4, {"S": [porte_centre(12, Z), porte_centre(26, Z)]},
         {"S": [bas_fen(4, 3.4, Z + 3.4), bas_fen(19, 2.6, Z + 3.4), bas_fen(34, 3.4, Z + 3.4)], "N": [bas_fen(9, 3.6, Z + 3.4), bas_fen(29, 3.6, Z + 3.4)],
          "E": [bas_fen(8, 3.4, Z + 3.4)], "O": [bas_fen(8, 3.4, Z + 3.4)]}, pierre=False, lanterne=False)
    pignons_x(m, A, 13.4, profil_z(g), {"O": [(6.4, 9.6, 17.4, 21.4)]}, "O")
    pignons_x(m, A, 13.4, profil_z(d), {"E": [(6.4, 9.6, 15.8, 19.0)]}, "E")
    pignon(m, "E", (-19, 1.6, -6.6, 9.4), 13.4, profil_z(g), lambda x: -6.6 + x)        # redan entre les deux faîtes
    m.grand_toit(-20.8, 2.0, g, rang=1.9, larg=1.6)
    m.grand_toit(1.6, 20.8, d, rang=1.9, larg=1.6)
    # perron commun et son auvent
    m.tablier(-14, 14, -10.9, -6.65, Z, "X", 1.35, solives=False, col=False), m.bloc(0, -8.8, -1, Z, 28, 4.3)
    for k, (y, z) in enumerate(((-11.7, 1.07), (-12.5, .54))):
        m.bx("WoodB", -5.5, y - .4, z - .5, 11, .95, .5, .02), m.bloc(0, y + .07, -1, z, 11, .85)
    for x in (-13.6, -5.0, 5.0, 13.6):
        m.rond("Rondin", (x, -10.6, -2), (x, -10.6, 12.2), .42, .38, 8), m.bloc(x, -10.6, 0, 12, .8, .8)
    m.versant((-14.8, -12.2, 11.6), (14.8, -12.2, 11.6), (14.8, -6.9, 14.4), (-14.8, -6.9, 14.4), 1.7, 1.5, .3, autre=.3)
    m.rambarde((-13.6, -10.6, Z), (-5.2, -10.6, Z), poteaux=(False, False)), m.rambarde((5.2, -10.6, Z), (13.6, -10.6, Z), poteaux=(False, False))
    m.poutre("Wood", (0, -10.6, Z), (0, -6.9, Z), .1)
    m.cheminee(-11, 4.6, 22, 32.5, 2.6, 2.6, 1), m.cheminee(12, 4.6, 19, 29, 2.4, 2.4, 1)
    for x in (-9.6, 9.6):
        with m.a(x, -10.6, 11.0):
            m.lanterne_brume(.9, 16)
    m.banc(-10.4, -7.8, 4.6, z=Z), m.tonneau(11.6, -8.2, Z, .9, 2.4), m.panier(9.4, -8.0, Z, "Fleur")
    m.buches(20.2, 1.0, 9, 4, 1.8, 90), m.grumes(-20.6, 1.0, 90, 8, .6, 2, 2)
    m.point("seuil_ouest", -7, -8.8, Z), m.point("seuil_est", 7, -8.8, Z)


# ================================================================================================= 3. maison de bardeaux
BARD = dict(BASE, _pieces=dict(BASE["_pieces"], Rondin="Wood", Coupe="Wood", Ecorce="Wood"), Bard=((118, 134, 112), "Wall"), Bard2=((100, 116, 100), "Wall"), _matieres=dict(Wall=("Wood", "bois")))


def _peau_bardeaux(m, x0, x1, z0, z1, ressaut=None):
    """Habille un pan de mur (repère du mur) d'écailles de bois ; ressaut = hauteur d'un petit larmier."""
    pr = [(-.75, z0), (-.1, z0 + 1.6)]
    if ressaut and z0 < ressaut - 2 < z1 - 4:
        pr += [(-.1, ressaut - .6), (-.95, ressaut), (-.12, ressaut + .8)]
    pr.append((-.1, z1))
    m.pan_courbe(x0, x1, pr, col=False, rang=2.0, larg=1.7, ep=.24, epais=.16, cle="Bard", cle2="Bard2", autre=.3, forme="ecaille", nu=max(1, round((x1 - x0) / 7)))


@modele("hautepine_maison_bardeaux", "Étroite et très haute, tout en écailles de bois gris-vert, flèche aiguë et fenêtre ronde sous le faîte.",
        BARD, emprise=(24.4, 28.4), **MAISON)
def bardeaux_maison(m):
    m.deforme = H.penche(30, .8, 30, .16, 23, portes=[(0, -9)])
    A = (-8, 8, -9.6, 10)
    HM = 27.0
    av = [(-11.0, 23.6), (-8.0, 27.4), (-3.6, 36.0), (0, 47.6)]
    F = profil_z(av)
    m.fondation(-8, 8, -9.6, 10, .5, .4)
    porte = porte_centre(8, .5)
    for c in "SENO":
        with cote(m, c, *A) as L:
            o = [porte] if c == "S" else []
            m.planches(.1, L - .1, .5, HM, .6, o, 2.2, couvre=False)
            m.soubassement(0, L, 2.0, .9, sauf=[(q[0] - .7, q[1] + .7) for q in o])
            if c == "S":
                m.porte(*porte, .6, "Accent", style="losange", dedans=False, seuil=False)
                _peau_bardeaux(m, 0, porte[0] - .5, 2.0, HM, 13.6), _peau_bardeaux(m, porte[1] + .5, L, 2.0, HM, 13.6)
                _peau_bardeaux(m, porte[0] - .5, porte[1] + .5, porte[3] + .9, HM, 13.6)
            else:
                _peau_bardeaux(m, 0, L, 2.0, HM, 13.6)
            F_ = dict(S=[(3.2, 6.2, 16.6, 21.4), (9.8, 12.8, 16.6, 21.4)], E=[(4, 7, 5, 9), (11, 14.4, 16.4, 21)], O=[(12, 15, 5, 9), (5, 8.4, 16.4, 21)], N=[(6.4, 9.6, 6, 10), (6.4, 9.6, 17, 21.6)])[c]
            for q in F_:
                with m.a(0, -.75, 0):
                    m.fenetre_bois(*q, .5, carreaux=(2, 3), applique=True, volets="Accent" if c in "SE" else None)
            for x in (0, L):
                m.poutre("Wood", (x, -.25, 0), (x, -.25, HM), .75, .75, g=.04)
    # pignons de planches puis d'écailles, avant et arrière
    for c in "SN":
        sens = (lambda x: -(-8 + x)) if c == "S" else (lambda x: -(8 - x))
        with cote(m, c, *A) as L:
            m.planches(.1, L - .1, HM, lambda x: F(sens(x)) - .05, .6, [], 1.5, pas_col=4.0, couvre=False)
            m.rond("Rondin", (-.9, -.5, HM + .2), (L + .9, -.5, HM + .2), .55, .5, 9)
            for x in [1.0 + 1.15 * i for i in range(13)]:
                h = F(sens(x)) - .9
                if h > HM + 1.6:
                    m.bx("Bard" if int(x * 7) % 3 else "Bard2", x - .54, -.3, HM + .7, 1.08, .32, h - HM - .7, .04)
            # fenêtre ronde
            with m.a(8, -.55, 36.0):
                m.tour("Glass", [(.02, -.1), (2.0, -.1), (2.0, .1), (.02, .1)], 16, m=Matrix.Rotation(math.pi / 2, 4, "X"))
                m.anneau("Wood", (0, -.12, 0), 2.2, .34, 18, 6, "Y")
                m.bc("Wood", 0, -.2, 0, .2, .16, 4.2), m.bc("Wood", 0, -.2, 0, 4.2, .16, .2)
    toit_y(m, -12.6, 13.0, av, rang=2.0, larg=1.6)
    for y in (-11.9,):                                                # potence du pignon
        m.poutre("Wood", (0, -9.6, 43.4), (0, y, 43.4), .55, .65)
        with m.a(0, y + .1, 43.0):
            m.tube("Trim", [(0, 0, 0), (0, 0, -1.6)], .06, 4)
            with m.a(0, 0, -1.6):
                m.lanterne_brume(1.0, 16)
    # petit auvent de porte
    for s in (-1, 1):
        m.poutre("Wood", (s * 3.9, -9.8, 9.2), (s * 3.9, -12.4, 11.6), .42, .5)
    m.versant((-4.8, -13.2, 10.6), (4.8, -13.2, 10.6), (4.8, -10.2, 13.2), (-4.8, -10.2, 13.2), 1.5, 1.4, .26, autre=.3)
    m.cheminee(8.9, 3.0, -2, 37, 2.0, 2.6, 1)
    m.tonneau(-9.8, 1, 0, .95, 2.6), m.caisse(-9.9, 4.4, 0), m.buches(-4, 12.0, 7, 3, 1.8, 0)
    m.point("seuil", 0, -11.6, 0)


# ================================================================================================= 4. maison du charbonnier
CHAR = dict(BASE, _mousse=.8, Cloth=(104, 88, 62), Roof=(104, 126, 66), RoofB=(128, 108, 66), Mousse=(104, 130, 72), Suie=((52, 46, 42), "Wood"))
CA = (-9.0, 10.4, -9.0, 9.0)
C_AV = [(-13.4, 9.0), (-10.4, 11.6), (-6.0, 17.8), (-1.0, 23.4)]                       # versant est (q = -x)
C_AR = [(15.4, .5), (12.4, 4.8), (8.6, 12.0), (3.8, 18.6), (-1.0, 23.4)]               # versant ouest, jusqu'au sol


@modele("hautepine_maison_charbonnier", "Basse, toit de mottes et de mousse qui touche le sol à l'ouest, pignon noirci, sacs et meule de charbon. Intérieur dans hautepine_maison_charbonnier_interieur.",
        CHAR, emprise=(32.4, 28.4), visitable=True, interieur="hautepine_maison_charbonnier_interieur", **MAISON)
def charbonnier(m):
    F = profil_z(C_AV, C_AR)
    x0, x1, y0, y1 = CA
    m.fondation(x0, x1, y0, y1, .5, .35)
    murs(m, CA, .5, 11.2, {"S": [porte_centre(9, .5)]}, {"S": [bas_fen(16, 3)], "E": [bas_fen(6, 3), bas_fen(13, 3)], "N": [bas_fen(5, 3)]}, cotes="SEN", dedans=True, style="planches")
    with cote(m, "O", *CA) as L:
        m.rondins(0, L, .5, 9.6, 1.2, [], decal=True)
    for c in "SN":
        sens = (lambda x: -(x0 + x)) if c == "S" else (lambda x: -(x1 - x))
        with cote(m, c, *CA) as L:
            m.planches(.1, L - .1, 11.2, lambda x: F(sens(x)) - .05, .7, [(7.6, 10.6, 14.4, 18.2)] if c == "S" else [], 1.5, pas_col=4.0, cle="Suie", cle2="Wood")
            if c == "S":
                m.fenetre_bois(7.6, 10.6, 14.4, 18.2, .7, volets=None)
            m.rond("Rondin", (-.3, .1, 11.2), (L + .3, .1, 11.2), .46, .42, 8)
        # appentis sous le long versant, fermé jusqu'au sol
        y = y0 + .5 if c == "S" else y1 - 1.1
        m.planches(-15.0, x0 - .8, 0, lambda x: max(.4, F(-x) - .1), .6, [], 1.35, cle="Suie", cle2="Wood", y=y)
    toit_y(m, -11.6, 11.8, C_AV, C_AR, epi=False, rang=2.5, larg=2.3, ep=.55, autre=.45, forme="lauze")
    for _ in range(85):                                               # mottes et coussins sur le toit
        x, y = m.u(-14.4, 11.4), m.u(-10.6, 10.8)
        if abs(x - 6) < 2 and abs(y - 4) < 2:
            continue
        m.coussin(x, y, F(-x) + .6, m.u(.8, 2.1), "Mousse" if m.u(0, 1) < .7 else "Foliage", m.u(.3, .65))
    for y in (-11.2, -5.5, 0, 5.5, 11.2):
        m.coussin(1.0, y, 23.7, 1.4, "Mousse", .7)
    m.cheminee(6.0, 4.0, 13, 26.5, 2.6, 2.6, 1)
    with cote(m, "S", *CA) as L:                                      # suie au-dessus de la porte et des fenêtres
        for x, w in ((9, 6.6), (16, 3.4)):
            for i in range(int(w / .9)):
                m.bx("Charbon", x - w / 2 + i * .9, -.72, 9.9 if x == 9 else 8.3, .7, .1, m.u(.5, 1.4), .12)
    for x, y, e in ((-10.6, -11.2, 1.2), (-12.4, -11.8, 1.0), (-9.4, -12.4, .9), (12.2, -8.6, 1.1), (12.6, -6.4, .9), (13.0, -9.8, .85)):
        m.sac(x, y, 0, e), m.pierre("Charbon", (x, y, 2.0 * e), (.7 * e, .7 * e, .5 * e), m.u(0, 90), .1), m.bloc(x, y, 0, 1.8 * e, 1.4 * e, 1.4 * e)
    with m.a(12.4, 6.6):                                              # petite meule
        m.tour("Charbon", [(3.0, -1), (2.9, .9), (2.0, 2.4), (.8, 3.1), (.03, 3.3)], 12, module=lambda a, t, z: 1 + .08 * math.sin(a * 4))
        for i in range(9):
            a = TAU * i / 9
            m.rond("Ecorce", (3.0 * math.cos(a), 3.0 * math.sin(a), 0), (.6 * math.cos(a), .6 * math.sin(a), 3.4), .26, .22, 6)
        m.bloc(0, 0, 0, 3.2, 5.0, 5.0)
    souche_billot(m, 7.6, -12.4)
    m.point("seuil", .0, -11.4, 0), m.point("meule", 8.0, 12.0, 0)


@modele("hautepine_maison_charbonnier_interieur", "Une pièce : âtre, paillasse, table, sacs.", dict(DEDANS), groupe="hautepine_maison_charbonnier", visitable=True, tri=12000, pieces=8, emprise=(32, 28))
def charbonnier_int(m):
    x0, x1, y0, y1 = CA
    z = .56
    sol_planches(m, x0 + 1.15, x1 - 1.15, y0 + 1.15, y1 - 1.15, z)
    m.plafond(x0 + .6, x1 - .6, y0 + .6, y1 - .6, 11.6, 4.4, .8, cle="WoodB")
    m.atre_bois(3.6, y1 - 1.2, z, 0, 10.6, 5.4, 2.4)
    m.lit(7.0, 1.6, z, 0, 6.4, 3.6, "FourB")
    m.table(-5.2, .6, 4.6, 2.6, 90, 3.0, z), m.tabouret(-3.2, 1.4, z), m.tabouret(-3.2, -.8, z)
    m.bougie(-5.2, 1.4, z + 3), m.miche(-5.2, -.2, z + 3), m.bol(-5.5, .6, z + 3), m.cruche(-4.9, -1.2, z + 3, .7)
    for x, y, e in ((-6.6, 6.4, 1.2), (-4.8, 6.8, 1.0), (-6.8, 4.4, .9)):
        m.sac(x, y, z, e), m.bloc(x, y, z, z + 1.8 * e, 1.4 * e, 1.4 * e)
    m.coffre(8.0, -5.6, z, -90, (2.8, 1.5, 1.5))
    with m.a(-2.4, y1 - 1.25, 0):
        m.etagere(0, 0, 5.0, 4.0, 2, 1.7)
    m.peau("FourG", -.2, 1.0, z + .1, 2.2, 5.2, Matrix.Rotation(-math.pi / 2, 4, "X"), 15, 0, "FourN")
    m.lampe_huile(-4.0, .4, 10.6, 1.8, 18, 1.1), m.lampe_huile(4.0, -3.0, 10.6, 1.6, 16, .9)
    m.point("habitant", -1.0, 2.6, z), m.point("paillasse", 3.8, 1.6, z), m.point("entree", 0, -5.6, z)


# ================================================================================================= 5. maison du bûcheron
BUCH = dict(BASE, Etain=(150, 154, 156))
BA = (-13.6, 13.6, -3.4, 11.4)
B_AV = [(-5.6, 10.8), (-3.4, 12.6), (.4, 21.0), (4.0, 30.6)]


@modele("hautepine_maison_bucheron", "Large maison de rondins au grand auvent sur poteaux : bois fendu et scie d'un côté, cercles et douves de tonnelier de l'autre. Intérieur dans hautepine_maison_bucheron_interieur.",
        BUCH, emprise=(36.4, 28.4), visitable=True, interieur="hautepine_maison_bucheron_interieur", **MAISON)
def bucheron(m):
    m.deforme = H.penche(18, .8, 22, .14, 41, portes=[(0, -3.4)])
    x0, x1, y0, y1 = BA
    F = profil_z(B_AV)
    m.fondation(x0, x1, y0, y1, .5, .35)
    murs(m, BA, .5, 12.6, {"S": [porte_centre(13.6, .5)]}, {"S": [bas_fen(5, 3.8), bas_fen(22.2, 3.8)], "E": [bas_fen(5, 3.2)], "O": [bas_fen(10, 3.2)], "N": [bas_fen(7, 3.4), bas_fen(20, 3.4)]}, dedans=True, lanterne=False)
    pignons_x(m, BA, 12.6, F, {"E": [(5.8, 9.0, 16.4, 20.6)], "O": [(5.8, 9.0, 16.4, 20.6)]})
    m.grand_toit(x0 - 2.2, x1 + 2.2, B_AV, rang=1.9, larg=1.6)
    # grand auvent
    m.versant((-17.2, -13.4, 10.0), (17.2, -13.4, 10.0), (17.2, -4.4, 13.0), (-17.2, -4.4, 13.0), 1.8, 1.6, .3, autre=.35)
    for x in (-16.2, -6.4, 6.4, 16.2):
        m.pierre("Stone", (x, -12.2, -.5), (1.6, 1.6, 1.8), g=.06)
        m.rond("Rondin", (x, -12.2, .3), (x, -12.2, 10.0), .48, .42, 8), m.bloc(x, -12.2, 0, 10, .9, .9)
        m.poutre("Wood", (x, -12.2, 7.8), (x + (1.8 if x < 0 else -1.8), -12.2, 10.0), .35, .45)
    m.rond("Rondin", (-17.0, -12.2, 10.1), (17.0, -12.2, 10.1), .46, .42, 8, seg=3)
    for x in (-4.2, 4.2):
        with m.a(x, -11.8, 9.8):
            m.lanterne_brume(.8, 14)
    m.bois_cerf(0, -4.2, 10.2, .75, 0, 10, 4)
    m.cheminee(x0 - 1.0, 4.0, -2.4, 33.0, 2.8, 3.4, 1)
    # côté bois : bûches, billot, chevalet et scie passe-partout
    m.buches(-10.6, -4.6, 6.0, 4.4, 1.4, 0)
    souche_billot(m, -10.2, -9.0)
    with m.a(-15.6, -6.0, 0, 90):
        for s in (-1, 1):
            for q in (-1, 1):
                m.poutre("Wood", (s * 1.7, q * .9, 0), (s * 1.7, -q * .9, 2.6), .28, .34)
        m.rond("Ecorce", (-2.7, 0, 2.4), (2.7, 0, 2.4), .62, .56, 10)
        m.bloc(0, 0, 0, 3.0, 5.4, 1.9)
    with m.a(-15.6, -6.0, 3.55, 90):
        P = [(-2.6 + 5.2 * i / 14, -.35 - (.2 if i % 2 else 0)) for i in range(15)] + [(2.6, .25), (0, .5), (-2.6, .25)]
        n = len(P)
        m.ajoute("Etain", [(x, a, b) for a in (-.06, .06) for x, b in P], [tuple(range(n))[::-1], tuple(range(n, 2 * n))] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)])
        for s in (-1, 1):
            m.poutre("Coupe", (s * 2.75, 0, -.8), (s * 2.75, 0, .8), .26)
    # côté tonnelier : tonneaux, cercles au mur, douves en faisceau
    m.tonneau(15.4, -6.4, 0, 1.15, 3.0), m.tonneau(13.0, -5.2, 0, .9, 2.3), m.tonneau(15.2, -9.2, 0, .9, 2.4)
    for i, (x, z, r) in enumerate(((10.2, 8.4, 1.3), (12.0, 7.6, 1.0))):
        m.anneau("Trim", (x, -4.2 - i * .15, z), r, .09, 16, 4, "Y")
    for i in range(10):
        a = TAU * i / 10
        m.poutre("WoodB", (10.2 + .8 * math.cos(a), -9.2 + .8 * math.sin(a), 0), (10.2 + .35 * math.cos(a), -9.2 + .35 * math.sin(a), 3.3), .18, .5, g=.03)
    m.anneau("Trim", (10.2, -9.2, 1.0), .72, .08, 12, 4, "Z"), m.bloc(10.2, -9.2, 0, 3.0, 1.8, 1.8)
    m.point("seuil", 0, -6.0, .5), m.point("billot", -7.6, -9.6, 0), m.point("atelier", 8.0, -8.0, 0)


@modele("hautepine_maison_bucheron_interieur", "Salle du bûcheron : âtre, longue table, lit, réserve.", dict(DEDANS), groupe="hautepine_maison_bucheron", visitable=True, tri=13000, pieces=8, emprise=(36, 28))
def bucheron_int(m):
    x0, x1, y0, y1 = BA
    z = .56
    sol_planches(m, x0 + 1.15, x1 - 1.15, y0 + 1.15, y1 - 1.15, z)
    m.plafond(x0 + .6, x1 - .6, y0 + .6, y1 - .6, 13.0, 4.5, .9, cle="WoodB")
    m.atre_bois(x0 + 1.2, 4.0, z, 90, 12.0, 5.6, 2.6)
    m.table(6.0, 3.6, 6.0, 2.8, 0, 3.0, z), m.banc(6.0, 6.0, 5.6, z=z), m.banc(6.0, 1.2, 5.6, z=z)
    m.bougie(5.0, 3.6, z + 3), m.miche(6.4, 3.4, z + 3), m.cruche(7.6, 4.0, z + 3, .8), m.bol(4.0, 3.0, z + 3), m.bol(7.0, 4.4, z + 3)
    m.lit(-5.4, 6.6, z, 0, 6.6, 3.8, "FourB"), m.coffre(-2.2, 8.8, z, 0, (2.2, 1.3, 1.3))
    with m.a(4.0, y1 - 1.25, 0):
        m.etagere(0, 0, 5.2, 6.0, 2, 1.7)
    m.tonneau(11.0, 8.6, z, 1.0, 2.6), m.tonneau(11.4, 6.4, z, .8, 2.1), m.sac(9.0, 9.0, z, 1.0), m.sac(11.2, -.8, z, 1.1)
    m.tete_cerf(.8, y1 - 1.3, 9.0, 1.1, 0, "FourB", 4)
    m.peau("FourG", -4.4, 1.4, z + .1, 2.4, 5.6, Matrix.Rotation(-math.pi / 2, 4, "X"), 80, 0, "FourN")
    for i in range(3):
        m.hache(x1 - 1.6, 2.0 + i * 1.5, 5.6, 90, 70, .8)
    m.lampe_huile(-4.0, 3.0, 12.0, 2.2, 22, 1.2), m.lampe_huile(6.0, 3.6, 12.0, 3.2, 20, 1.1)
    m.point("habitant", .4, 3.6, z), m.point("table", 1.6, 3.6, z), m.point("lit", -2.4, 5.0, z), m.point("entree", 0, -.4, z)


# ================================================================================================= 6. maison dans les racines
RAC = dict(BASE, _mousse=.55, Terre=(96, 74, 54), _pieces=dict(H.PEAUX, Terre="Divers", Mousse="Divers"))


@modele("hautepine_maison_racines", "Maison prise sous un arbre abattu : le tronc couché fait le faîte, la motte arrachée et ses racines ferment un pignon, la porte s'ouvre entre deux racines.",
        RAC, emprise=(36.6, 32.6), **MAISON)
def racines_maison(m):
    A = (-12.4, 10.0, -8.6, 9.4)
    x0, x1, y0, y1 = A
    av = [(-11.4, 9.6), (-8.6, 12.4), (-3.4, 22.0), (.4, 26.0)]
    F = profil_z(av)
    m.fondation(x0, x1, y0, y1, .5, .5)
    murs(m, A, .5, 12.4, {"S": [porte_centre(12.4, .5)]}, {"S": [bas_fen(4, 3, 4), bas_fen(19.8, 2.4, 4.4, 3.2)], "N": [bas_fen(11, 3.4)], "O": [bas_fen(9, 3.2)]}, style="planches", volets=None, lanterne=False)
    pignons_x(m, A, 12.4, F, {"O": [(7.2, 10.8, 15.4, 19.6)]})
    m.grand_toit(x0 - 2.0, x1 + 2.0, av, epi=False, rang=2.1, larg=1.8, ep=.4, autre=.4)
    for _ in range(30):
        x, y = m.u(x0 - 1.6, x1 + 1.6), m.u(-10.6, 11.4)
        m.coussin(x, y, F(y) + .55, m.u(.6, 1.5), "Mousse", m.u(.35, .6))
    # le tronc couché (repère tourné : y local = -x)
    with m.a(0, .4, 0, 90):
        m.fut("Ecorce", [(0, 17.4, 26.0), (0, 14.0, 26.4), (0, 6, 27.2), (0, -3, 27.0), (0, -12.6, 27.6), (0, -16.6, 28.4)],
              [2.8, 3.1, 3.6, 3.9, 4.3, 4.8], 18, 9, .08, col=False, fin="coupe")
    m.col((-.6, .4, 26.6), (33.4, 5.8, 5.8))
    for p, q, r in (((-9, -1, 29.6), (-11.4, -5.4, 35.0), 1.0), ((2, 2, 30.0), (3.6, 4.8, 35.4), .8), ((-15.6, .4, 27.0), (-17.6, -2.4, 31.6), .9)):
        D.tube(m, "Ecorce", [p, tuple(Vector(p).lerp(Vector(q), .55) + Vector((0, 0, .8))), q], lambda t: r * (1 - .7 * t), 7, m.T)
    for x, y, z, e in ((-8, -2.6, 28.8, 2.2), (5, 1.0, 30.4, 1.8), (-13, 1.4, 28.2, 1.6)):
        m.coussin(x, y, z, e, "Mousse", .9)
    m.champignons(-6.0, -3.6, 24.6, 0, 3, 1.4), m.champignons(7.0, -3.8, 25.4, 0, 2, 1.2)
    # motte arrachée, à l'est
    with m.a(14.6, .4, 25.6):
        m.tour("Terre", [(.05, -2.4), (4.8, -2.2), (7.6, -.6), (8.2, .9), (5.4, 2.2), (2.4, 3.2), (.05, 3.4)], 22, m=Matrix.Rotation(math.pi / 2, 4, "Y"), module=lambda a, t, z: 1 + .17 * math.sin(a * 3 + 1) + .13 * math.sin(a * 7 + z) + .08 * math.sin(a * 11 + 2))
        for i in range(13):
            a = TAU * i / 13 + m.u(-.15, .15)
            c, s = math.cos(a), math.sin(a)
            r = m.u(7.6, 11.4)
            D.tube(m, "Ecorce", [(0, c * 3, s * 3), (m.u(.6, 1.8), c * r * .7 + m.u(-1, 1), s * r * .7), (m.u(1.4, 3.0), c * r - s * 1.8, s * r + c * 1.8), (m.u(1.8, 3.4), c * r - s * 3.4, s * r + c * 2.4 - 1.4)], lambda t: 1.3 * (1 - .85 * t), 6, m.T)
        for _ in range(22):
            a, q = m.u(0, TAU), m.u(1, 7.0)
            m.pierre("Stone" if m.u(0, 1) < .5 else "Terre", (m.u(1.8, 2.9), q * math.cos(a), q * math.sin(a)), (.8, m.u(.9, 1.7), m.u(.8, 1.4)), m.u(0, 30), .1)
        m.col((.2, 0, 0), (2.8, 13, 13))
    for p in (((13.6, -4, 20), (14.0, -7.5, 11), (12.6, -9.4, 4), (13.4, -10.6, -1.5)), ((13.8, 5, 20), (13.4, 8.6, 11), (12.4, 10.8, 3), (13.2, 12.0, -1.5)), ((14.4, 0, 19), (13.6, -.6, 9), (14.6, 1.2, -1.5))):
        D.tube(m, "Ecorce", list(p), lambda t: 1.6 * (1 - .45 * t), 8, m.T)
        m.bloc(p[-2][0], p[-2][1], -1, 7, 2.0, 2.0)
    # les deux racines de la porte, et deux plus petites
    for s in (-1, 1):
        D.tube(m, "Ecorce", [(s * 2.4, -.8, 29.4), (s * 3.6, -5.4, 24.6), (s * 4.4, -9.6, 17.6), (s * 5.0, -12.2, 10.4), (s * 4.8, -13.0, 5.0), (s * 5.8, -13.8, -1.4)],
               lambda t: 1.55 - .5 * t + .5 * max(0, t - .8) * 4, 9, m.T)
        m.bloc(s * 5.0, -12.7, -1, 11, 2.1, 2.1)
        m.racine((s * 5.6, -13.4, 1.6), -90 + s * 70, 4.2, .7)
        D.tube(m, "Ecorce", [(s * 9.0, .0, 29.0), (s * 10.2, -5.0, 24.0), (s * 10.8, -9.6, 16.0), (s * 11.6, -11.6, 7.0), (s * 12.4, -12.0, -1.4)], lambda t: .8 - .35 * t, 7, m.T)
        m.bloc(s * 11.8, -11.8, -1, 8, 1.1, 1.1)
    D.tube(m, "Ecorce", [(-2.2, -12.2, 12.6), (0, -12.4, 11.6), (2.6, -12.2, 12.8), (4.6, -12.0, 11.6)], lambda t: .38, 6, m.T)
    D.tube(m, "Ecorce", [(-4.8, -12.0, 11.4), (-2.2, -12.2, 12.6)], lambda t: .42, 6, m.T)
    with m.a(0, -12.4, 11.3):
        m.lanterne_brume(.75, 16)
    m.cheminee(-7.0, 6.4, 14, 31.5, 2.2, 2.2, 1)
    m.buches(-14.0, 0, 8, 3.4, 1.8, 90), m.tonneau(8.0, -10.6, 0, .9, 2.4)
    m.champignons(-12.0, -9.4, 1.4, 0, 3, 1.2)
    m.point("seuil", 0, -11.2, 0)


# ================================================================================================= planche
def _angles(composer):
    """Deux cadrages reculés, avec le personnage témoin, pour les planches des lots 3 et 4."""
    def f(lot, vue):
        vue.__globals__["ANGLES"].update(pied=(-28, 9, 1.4), biais=(38, 12, 1.4), dos=(150, 18, 1.4))
        composer(lot, vue)
    return f


PL.composer = _angles(PL.composer)
PL.VUES["3"] = (3, [("hautepine_maison_pilotis", "pied", False), ("hautepine_maison_double", "pied", False), ("hautepine_maison_bardeaux", "pied", False),
                    ("hautepine_maison_charbonnier", "pied", False), ("hautepine_maison_bucheron", "pied", False), ("hautepine_maison_racines", "pied", False),
                    ("hautepine_maison_racines", "biais", False), ("hautepine_maison_charbonnier", "dos", False), ("hautepine_maison_bucheron", "cam:-7;-27;5.5;-2;0;7;26", True),
                    ("hautepine_maison_bucheron_interieur", "cam:-8;-1.5;8;8;6;3.5;17", False), ("hautepine_maison_charbonnier_interieur", "cam:-6;-7;8;3;5;3.5;17", False),
                    ("hautepine_maison_charbonnier_interieur", "cam:7.5;-6.5;8;-5;4;3.5;17", False)])
