"""Croquevase, lot 3 : maisons et dépendances des priorités 2 et 3, et la maison des draps (on y entre).
Mêmes formes et même lanceur que les lots 1 et 2 ; façades fermées sauf la maison des draps.

sh tools/blender/file4.sh art/blender/carte/croquevase_lot3.py -- [--only a,b]
sh tools/blender/file4.sh art/blender/carte/croquevase_lot3.py -- --vues nom --angles face,dos,haut
sh tools/blender/file4.sh art/blender/carte/croquevase_lot3.py -- --planche
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import croquevase_outils as C  # noqa: E402
from croquevase_outils import D, H, S, TAU, Matrix, Vector, lerp  # noqa: E402

MODELES, modele = H.catalogue()


def maison(nom, notes, l, p, pieces=None, matieres=None, couleurs=None, **kw):
    kw.setdefault("tri", 30000)
    kw.setdefault("lods", (1, 2))
    return modele(nom, notes, C.teintes(dict(C.MAISON, **(pieces or {})), matieres, **(couleurs or {})), emprise=(l + .2, p + .2), **kw)


# ------------------------------------------------------------------------------------------------- formes communes
def toit(m, X0, X1, Y0, Y1, HM, zf, deb=2.0, bout=1.4, mur="WoodB", t=.9, rang=1.7, larg=1.7, roseau=False, rives=True):
    """Toit à deux pans, faîtage le long de X, et ses deux pignons."""
    ym = (Y0 + Y1) / 2
    pente = (zf - HM) / (ym - Y0)
    AV = [(Y0 - deb, HM - deb * pente), (ym, zf)]
    AR = [(Y1 + deb, HM - deb * pente), (ym, zf)]
    if roseau:
        m.toit_roseau(X0 - bout, X1 + bout, AV, AR, ep=1.1, rang=2.3, pas=1.3)
    else:
        m.bardeaux(X0 - bout, X1 + bout, AV, rang=rang, larg=larg), m.bardeaux(X1 + bout, X0 - bout, AR, rang=rang, larg=larg)
        m.faitage((X0 - bout - .1, ym, zf + .7), (X1 + bout + .1, ym, zf + .7), 1.1, pente)
    for x, rz in ((X0, -90), (X1, 90)):
        m.pignon_profil(mur, AV, HM, x, rz, t, AR, (Y0, Y1))
    if rives and not roseau:
        for x in (X0 - bout - .05, X1 + bout + .05):
            for P in (AV, AR):
                m.poutre("Wood", (x, P[0][0], P[0][1] + .3), (x, P[1][0], P[1][1] + .3), .4, .9, g=.04)


def porte_close(m, t=.9, w=3.0, style="planches", lampe=True):
    """Porte 6 x 9 murée derrière (repère du mur), avec sa lampe."""
    m.porte(-w, w, 0, 9, t, gond=-1, lanterne=False, dedans=False, style=style)
    if lampe:
        m.potence_lotus(w + 1.3, 0, 8.8, 1.3)


def porche(m, y, h=10.6, w=4.6, t=1.6, cle="Wood", style="planches", lampe=True):
    """Avancée plate pour poser une porte devant un mur rond."""
    with m.a(0, y):
        m.mur_c(cle, -w, w, 0, h, t, [(-3, 3, 0, 9)])
        porte_close(m, t, style=style, lampe=lampe)
        for s in (-1, 1):
            m.poutre("Wood", (s * (w - .2), .2, 0), (s * (w - .2), .2, h), .8, g=.04)
            m.poutre("Roof", (0, -.7, h + 2.0), (s * (w + 1.0), -.7, h + .1), 3.6, .35, haut=(s * .4, 0, 1), g=.03)
            m.poutre("Wood", (0, -2.45, h + 2.2), (s * (w + 1.0), -2.45, h + .3), .4, .5)
        m.hexa("WoodB", [(-w, 0, h), (w, 0, h), (w, t, h), (-w, t, h)], [(-.2, 0, h + 1.9), (.2, 0, h + 1.9), (.2, t, h + 1.9), (-.2, t, h + 1.9)])


def oeil(m, x, y, z, r=1.6, cle="VertVase"):
    """Œil-de-bœuf sur un mur face à -Y."""
    m.anneau("Cuivre", (x, y - .25, z), r, .3, 14, 5, "Y")
    m.tour(cle, [(.02, -.2), (r - .1, -.2), (r - .1, .25), (.02, .25)], 14, x, y, z, m=Matrix.Rotation(math.pi / 2, 4, "X"))
    for a in (0, math.pi / 2):
        c, s = math.cos(a) * r, math.sin(a) * r
        m.poutre("Wood", (x - c, y - .48, z - s), (x + c, y - .48, z + s), .2)


def lucarne_ronde(m, cx, cy, R, ang, z, w=2.8, h=3.0):
    """Fenêtre posée sur un mur rond (angle en degrés, 270 = façade)."""
    a = math.radians(ang)
    with m.a(cx + R * math.cos(a), cy + R * math.sin(a), 0, ang + 90):
        m.bc("Wood", 0, .7, z + h / 2, w + .7, 1.5, h + .7)
        with m.a(0, -.1):
            m.fenetre(-w / 2, w / 2, z, z + h, .9, None, (2, 2), applique=True)


def perron(m, y, larg=5.0, z=-3.0):
    """Deux marches de planches qui descendent devant le ponton."""
    for i in range(2):
        m.bx("WoodB", -larg / 2, y - 1.0 * (i + 1), -.75 * (i + 1) - .3, larg, 1.0, .3)
    m.col_rampe((0, y - 2.0, -1.5), (0, y, 0), larg)


def tonnelets(m, *p):
    for x, y in p:
        m.tonneau(x, y)


VERT = dict(Roof=(86, 96, 70), RoofB=(68, 76, 56))


# ================================================================================================= souche
@maison("croquevase_maison_souche", "Taillée dans une petite souche : racines au pied, toit de bardeaux en spirale.", 28, 28,
        couleurs=dict(Ecorce=(82, 68, 54), Roof=(104, 90, 70), RoofB=(70, 60, 48)))
def souche(m):
    C.debut(m)
    cy, R = 1.0, 9.0
    m.ponton(-13.4, 13.4, -12.0, 12.4, 0, 8.6, .65)
    m.souche_creuse(0, cy, R, 1.3, 0, 17.6, ouv=[(248, 292, 0, .4)], racines=8, evase=2.0, h_evase=3.0, relief=.045, nz=6, pas=12.0, dedans=None)
    porche(m, -10.6, 10.4, 4.4, 2.6)
    for ang, z in ((228, 4.6), (312, 4.6), (250, 12.2), (290, 12.2), (0, 6.0), (180, 6.0), (60, 10.6), (125, 10.6)):
        lucarne_ronde(m, 0, cy, R + .75, ang, z, 2.6, 2.8)
    P = [(11.6, 16.6), (7.6, 22.4), (3.8, 28.0), (.3, 34.2)]
    m.toit_conique(0, cy, P, n=18, rang=1.8, larg=1.6)
    spire = []
    for i in range(61):
        k = i / 60
        z = lerp(17.6, 33.0, k)
        for (a, za), (b, zb) in zip(P, P[1:]):
            if za <= z <= zb:
                r = lerp(a, b, (z - za) / (zb - za)) + .35
        an = TAU * 2.6 * k
        spire.append((r * math.cos(an), cy + r * math.sin(an), z))
    m.tube("RoofB", spire[::2] if m.lod else spire, lambda t: .62 * (1 - .65 * t), 4 if m.lod else 6)
    m.anneau("Wood", (0, cy, 17.0), R + .5, .45, 24 if not m.lod else 12, 4)
    m.poutre("Wood", (0, cy, 33.4), (.9, cy, 36.0), .4, fin=.4)
    m.champignons(-9.6, -3.4, 4.0, -60, 4, 1.7)
    m.champignons(9.4, 5.0, 7.0, 100, 3, 1.3)
    m.fumee_pot(5.4, cy + 3.6, 21.0, 28.0, .55)
    tonnelets(m, (-8.6, -10.8), (10.2, -10.4))
    if not m.lod:
        m.nasse(9.0, -11.0, .9, 3.0, .8, 20)
        m.corde_tour(-11.0, -10.0, 0, .9)
        m.rames(11.0, -3.0, 0, 90, 2, 8.0)
    perron(m, -12.0)
    m.lumiere(0, -12, 7, 18, .8)


# ================================================================================================= champignon
@maison("croquevase_maison_champignon", "Ronde, un grand chapeau de champignon séché pour toit, œil-de-bœuf vert sous le bord.", 26, 26,
        couleurs=dict(Vase=(140, 128, 104), Roof=(146, 108, 78), RoofB=(110, 80, 60), Cire=(214, 196, 164)))
def champignon(m):
    C.debut(m)
    cy, R = 1.0, 8.4
    m.ponton(-12.4, 12.4, -10.35, 10.95, 0, 8.0, .65)
    m.souche_creuse(0, cy, R, 1.0, 0, 20.4, ouv=[(248, 292, 0, .4)], racines=0, evase=.9, h_evase=2.0, relief=.012, nz=4, pas=12.0, cle="Vase", dedans=None)
    porche(m, -9.6, 10.6, 4.3, 2.4, style="losange")
    oeil(m, 0, cy - R - .35, 15.8, 2.0)
    m.bc("Vase", 0, cy - R + .4, 15.8, 4.6, 1.2, 4.6)
    for ang, z in ((222, 4.0), (318, 4.0), (232, 11.4), (308, 11.4), (0, 8.0), (180, 8.0), (70, 4.0), (110, 11.4)):
        lucarne_ronde(m, 0, cy, R + .5, ang, z, 2.4, 3.0)
    for k in range(8):
        a = TAU * (k + .5) / 8
        if k not in (5, 6):
            m.poutre("Wood", (R * math.cos(a) * 1.04, cy + R * math.sin(a) * 1.04, 0), (R * math.cos(a) * 1.03, cy + R * math.sin(a) * 1.03, 19.8), .6, g=.05)
    m.anneau("Wood", (0, cy, 10.2), R + .25, .35, 24 if not m.lod else 12, 4)
    CH = [(8.0, 20.2), (11.6, 19.2), (12.5, 20.6), (11.6, 24.0), (9.0, 28.6), (5.4, 32.2), (2.0, 34.2), (.15, 34.6)]
    n = 16 if m.lod else 32
    ride = [1 + m.u(-.035, .045) for _ in range(n)]
    m.tour("Roof", CH, n, 0, cy, 0, module=lambda a, t, h: ride[int(a / TAU * n + .5) % n])

    def surf(z):
        for (a, za), (b, zb) in zip(CH[2:], CH[3:]):
            if za <= z <= zb:
                return lerp(a, b, (z - za) / (zb - za))
        return .5
    for i in range(14 if not m.lod else 6):                    # plaques claires du chapeau séché
        a, z = i * 2.4, lerp(21.6, 32.0, (i * 5 % 14) / 14)
        r = surf(z)
        m.pierre("Cire" if i % 3 == 0 else "RoofB", (r * math.cos(a), cy + r * math.sin(a), z), (2.0, 2.0, 1.1), math.degrees(a), .12)
    if not m.lod:
        for i in range(36):                                    # lamelles sous le bord
            a = TAU * i / 36
            c, s = math.cos(a), math.sin(a)
            m.poutre("RoofB", (R * .98 * c, cy + R * .98 * s, 19.7), (11.6 * c, cy + 11.6 * s, 18.95), .14, .5)
    for a, b in ((18.6, 24), (24, 29), (29, 34.4)):
        r = surf(min(34, (a + b) / 2)) * 1.6
        m.bloc(0, cy, a, b, r, r)
        m.bloc(0, cy, a, b, r, r, 45)
    m.fumee_pot(-4.6, cy + 4.0, 29.0, 37.0, .55)
    m.champignons(8.4, -2.6, 0.4, 60, 3, 1.5)
    tonnelets(m, (9.8, -9.6))
    m.panier(-8.6, -10.2, 0, "Paille", 1.3), m.panier(-10.2, -8.6, 0, None, 1.0)
    perron(m, -10.35)
    m.lumiere(0, -12, 7, 18, .8)


# ================================================================================================= alambic
def cheminee_cuivre(m, x, y, z0, z1, r=.9, verte=False):
    m.fumee_pot(x, y, z0, z1, r, verte, cle="Cuivre")


@maison("croquevase_maison_alambic", "Trois cheminées de cuivre, serre d'herbes contre le flanc, tuyaux sur la façade.", 30, 28,
        pieces={"Verre": "Glass"}, couleurs=dict(Wall=(122, 116, 92), Roof=(78, 92, 80), RoofB=(62, 72, 64), Verre=(146, 190, 160)))
def alambic(m):
    C.debut(m)
    t = .9
    X0, X1, Y0, Y1, HM = -12.0, 5.6, -8.6, 9.0, 20.0
    cx = (X0 + X1) / 2
    m.ponton(-14.2, 14.2, -12.4, 12.4, 0, 8.6, .65)
    fen = [(X0 + 1.4, X0 + 4.6, 3.6, 7.8), (X1 - 4.6, X1 - 1.4, 3.6, 7.8), (cx - 5.6, cx - 2.2, 13.0, 17.2), (cx + 2.2, cx + 5.6, 13.0, 17.2)]
    with m.a(cx):
        w = (X1 - X0) / 2

        def mur(a, b, o):
            m.mur_c("Wall", a, b, 0, HM, t, o)
            m.pan_bois(a, b, 0, 10.6, o, 4.4, w=.65)
            m.pan_bois(a, b, 10.6, HM, o, 3.6, w=.55)
        rel = [(a - cx, b - cx, c, d) for a, b, c, d in fen]
        m.faces(-w, w, Y0, Y1, mur, f=[(-3, 3, 0, 9), *rel], b=[(-2, 2, 13, 17)], g=[(-2, 2, 4, 8), (-2, 2, 13, 17)], t=t)
        with m.a(0, Y0):
            porte_close(m, t, style="losange", lampe=False)
            m.potence_lotus(-4.3, 0, 9.4, 1.3)
            for o in rel:
                m.vitre(*o, t)
        with m.a(0, Y1, 0, 180):
            m.vitre(-2, 2, 13, 17, t, volets=None)
        with m.a(-w, 0, 0, -90):
            m.vitre(-2, 2, 4, 8, t), m.vitre(-2, 2, 13, 17, t)
        m.angles(-w, w, Y0, Y1, -.2, HM, 1.0)
        m.ceinture(-w, w, Y0, Y1, 10.6, .7), m.ceinture(-w, w, Y0, Y1, HM - .1, .75)
    # toit à pignon sur la rue
    with m.a(0, 0, 0, 90):
        toit(m, Y0, Y1, -X1, -X0, HM, 31.6, 2.0, 1.4, "Wall")
    with m.a(0, Y0):
        oeil(m, cx, -.1, 24.4, 1.5)
    # trois cheminées de cuivre
    cheminee_cuivre(m, X0 + 3.0, 4.4, 22.0, 39.6, 1.05)
    cheminee_cuivre(m, X1 - 3.2, -1.0, 24.0, 36.4, .85, True)
    cheminee_cuivre(m, cx + .4, 6.6, 27.0, 41.0, .7)
    # tuyaux de façade et cornue
    for pts in ([(X1 - .8, Y0 - .9, .5), (X1 - .8, Y0 - .9, 11.4), (cx + 1.0, Y0 - .9, 11.8), (cx + 1.0, Y0 - .9, 19.6), (X0 + 1.0, Y0 - .9, 19.4), (X0 + 1.0, Y0 - .9, 23.0)],
                [(X0 + .6, Y0 - .7, 1.0), (X0 + .6, Y0 - .7, 9.6), (cx - 4.6, Y0 - .7, 11.6)]):
        m.tube("Cuivre", pts, .34, 6)
        for p in pts[1:-1]:
            m.tour("Trim", [(.46, -.25), (.46, .25)], 8, *p)
    m.tour("Cuivre", [(.6, 0), (1.3, .8), (1.3, 2.0), (.4, 3.2), (.34, 4.0)], 10, -13.0, -9.6, 1.4)
    for s in (-1, 1):
        m.poutre("Wood", (-13.0 + s * 1.1, -9.6, 0), (-13.0 + s * .4, -9.6, 1.8), .3)
    m.bloc(-13.0, -9.6, 0, 4.4, 2.6, 2.6)
    # serre d'herbes : bas de planches, vitrage, herbes en pots devant et sous le verre
    a, b, c, d = X1, 13.4, -6.4, 7.4
    m.bx("WoodB", a, c, 0, b - a, d - c, 2.4)
    m.bx("Verre", a + .2, c + .2, 2.4, b - a - .6, d - c - .4, 5.0)
    m.hexa("Verre", [(a, c + .2, 7.4), (b - .4, c + .2, 7.4), (b - .4, d - .2, 7.4), (a, d - .2, 7.4)],
           [(a, c + .2, 12.2), (a + .2, c + .2, 12.2), (a + .2, d - .2, 12.2), (a, d - .2, 12.2)])
    for i in range(6):
        y = lerp(c, d, i / 5)
        m.poutre("Wood", (b - .25, y, 0), (b - .25, y, 7.6), .34), m.poutre("Wood", (b - .2, y, 7.6), (a, y, 12.5), .34)
    for z in (2.5, 5.0, 7.5):
        m.poutre("Wood", (b - .2, c, z), (b - .2, d, z), .3)
        for y in (c, d):
            m.poutre("Wood", (a, y, z), (b - .2, y, z), .3)
    m.col(((a + b) / 2, (c + d) / 2, 3.8), (b - a, d - c, 7.6))
    m.col(((a + b) / 2 - 1, (c + d) / 2, 9.4), (b - a - 2, d - c, 3.6))
    for i in range(5):
        x, y = a + 1.0 + i * 1.5, c - 1.1
        m.tour("Cuivre", [(.4, 0), (.6, 1.0), (.5, 1.0), (.4, .7)], 8, x, y, 0)
        m.touffe("Foliage" if i % 2 else "FoliageB", (x, y, 1.7), .75, 14 if not m.lod else 4, .55)
    if not m.lod:
        for i in range(6):
            m.touffe("Foliage", (b - .1, c + 1.2 + i * 2.2, 2.9), .6, 8, .5)
        for i in range(5):
            x = X0 + 1.5 + i * 1.2
            m.tour("Fiole", [(.3, 0), (.42, .5), (.14, .85), (.14, 1.1)], 6, x, -11.2, 0)
    tonnelets(m, (11.0, -10.2), (13.0, -9.2))
    perron(m, -12.4)
    m.lumiere(cx, -11, 7, 18, .8)


# ================================================================================================= équerre
@maison("croquevase_maison_equerre", "En L autour d'un petit bassin à lotus : grand logis au fond, aile à gauche, passerelle jusqu'à la porte.", 38, 32,
        tri=36000, couleurs=dict(Wall=(132, 120, 98), Roof=(90, 98, 76), Eau=(52, 84, 78), FoliageB=(110, 142, 84)))
def equerre(m):
    C.debut(m)
    t = .9
    m.ponton(-18.4, 18.4, -13.8, 14.8, 0, 9.0, .65, trous=[(4.6, 16.4, -12.4, .6)])
    # le bassin : fond d'eau, margelle, lotus
    a, b, c, d = 4.6, 16.4, -12.4, .6
    m.bx("Eau", a - .2, c - .2, -1.5, b - a + .4, d - c + .4, .7)
    m.col(((a + b) / 2, (c + d) / 2, -1.6), (b - a, d - c, 1))
    for p, q in (((a, c), (b, c)), ((b, c), (b, d)), ((b, d), (a, d)), ((a, d), (a, c))):
        m.poutre("Wood", (*p, .25), (*q, .25), .7, .5, g=.04)
        m.poutre("Wood", (*p, -1.0), (*q, -1.0), .4, .9)
    for i in range(11):
        x, y = a + 1.4 + (i * 3.7) % (b - a - 2.8), c + 1.4 + (i * 5.3) % (d - c - 2.8)
        m.tour("FoliageB", [(.05, 0), (1.0, .05), (.95, .14), (.05, .1)], 9, x, y, -.82)
        if i % 3 == 0:
            m.tour("Lotus", [(.15, .1), (.55, .5), (.42, .9), (.12, .75)], 7, x, y, -.82)
    # logis du fond
    X0, X1, Y0, Y1, HM = -16.6, 14.6, 2.4, 13.4, 11.4
    fen = [(-15.0, -11.6, 3.6, 7.8), (-8.6, -5.2, 3.6, 7.8), (5.2, 8.6, 3.6, 7.8), (10.2, 13.0, 3.6, 7.8)]
    m.faces(X0, X1, Y0, Y1, lambda a, b, o: (m.mur_c("Wall", a, b, 0, HM, t, o), m.pan_bois(a, b, 0, HM, o, 4.6, w=.6)),
            f=[(-3, 3, 0, 9), *fen], b=[(-9, -5.6, 4, 8), (5.6, 9, 4, 8)], d=[(6.2, 9.6, 4, 8)], t=t)
    with m.a(0, Y0):
        porte_close(m, t)
        for o in fen:
            m.vitre(*o, t)
    with m.a(0, Y1, 0, 180):
        for o in ((-9, -5.6, 4, 8), (5.6, 9, 4, 8)):
            m.vitre(o[0], o[1], 4, 8, t, volets=None)
    with m.a(X1, 0, 0, 90):
        m.vitre(6.2, 9.6, 4, 8, t)
    m.angles(X0, X1, Y0, Y1, -.2, HM, 1.0), m.ceinture(X0, X1, Y0, Y1, HM - .1, .75)
    toit(m, X0, X1, Y0, Y1, HM, 22.4, 1.8, 1.4, "Wall")
    # aile de gauche, pignon sur le devant
    A0, A1, B0, B1, HA = -16.8, -5.4, -12.6, 3.0, 12.0
    w = (A1 - A0) / 2
    with m.a((A0 + A1) / 2):
        fa = [(-2.0, 2.0, 3.4, 8.0)]
        m.faces(-w, w, B0, B1, lambda a, b, o: (m.mur_planches(a, b, 0, HA, o, t), m.pan_bois(a, b, 0, HA, o, 5.0, y=-.2, w=.6)),
                f=fa, d=[(-8.6, -5.2, 3.6, 7.8)], g=[(-8.6, -5.2, 3.6, 7.8)], t=t)
        with m.a(0, B0):
            m.vitre(*fa[0], t)
        for x, rz, o in ((w, 90, (-8.6, -5.2)), (-w, -90, (5.2, 8.6))):
            with m.a(x, 0, 0, rz):
                m.vitre(*o, 3.6, 7.8, t)
        m.angles(-w, w, B0, B1, -.2, HA, 1.0), m.ceinture(-w, w, B0, B1, HA - .1, .75)
    with m.a(0, 0, 0, 90):
        toit(m, B0, B1 + 4.0, -A1, -A0, HA, 24.4, 1.6, 1.2, "WoodB")
    with m.a(0, B0):
        oeil(m, (A0 + A1) / 2, -.1, 16.6, 1.5, "Glass")
    # cheminée, abords
    m.bx("Stone", 7.6, 9.8, 14.0, 2.8, 2.8, 13.4), m.bx("StoneB", 7.3, 9.5, 27.4, 3.4, 3.4, .7)
    m.bloc(9.0, 11.2, 14, 28, 2.8, 2.8)
    m.fumee_pot(9.0, 11.2, 28.0, 30.4, .6)
    m.rambarde((17.6, -13.2, 0), (17.6, 1.4, 0), 3.2), m.rambarde((5.0, -13.2, 0), (17.6, -13.2, 0), 3.2)
    with m.a(0, B0):
        m.potence_lotus((A0 + A1) / 2 + 4.0, 0, 9.0, 1.3)
    tonnelets(m, (-3.6, -.4), (16.4, 4.6))
    m.panier(3.0, -12.6, 0, "Fleur", 1.2), m.bottes(-4.2, -8.6, 0, 2, 4.8, 90)
    perron(m, -13.8)
    m.lumiere(0, -4, 8, 20, .8)


# ================================================================================================= penchée
def penchee_f(p):
    """S'enfonce d'un côté : tout ce qui dépasse la porte verse vers +X."""
    k = max(0.0, p.z - 10.2)
    q = max(0.0, min(1.0, (p.z - 9.6) / 5.0))
    return Vector((p.x + .12 * k, p.y, p.z - .075 * (p.x + 2.0) * q))


@maison("croquevase_maison_penchee", "Haute et de travers : elle s'enfonce d'un côté depuis cent ans ; étais, cales, porte refaite droite.", 24, 24,
        couleurs=dict(Wall=(120, 108, 88), Roof=(96, 84, 64), RoofB=(72, 64, 50), AccentB=(150, 100, 70)))
def penchee(m):
    C.debut(m)
    m.deforme = penchee_f
    t = .9
    X0, X1, Y0, Y1 = -8.6, 5.0, -6.8, 7.0
    cx, w = (X0 + X1) / 2, (X1 - X0) / 2
    m.ponton(-11.4, 11.4, -10.4, 10.4, 0, 7.2, .65)
    fen1 = [(-2.6 - cx - 3.0, -2.6 - cx + .2, 13.4, 17.4), (2.4 - cx - 1.6, 2.4 - cx + 1.6, 13.4, 17.4)]
    with m.a(cx):
        def mur(a, b, o):
            m.mur_c("Wall", a, b, 0, 21.0, t, o)
            m.pan_bois(a, b, 0, 11.0, o, 4.0, w=.6)
            m.pan_bois(a, b, 11.0, 21.0, o, 3.6, w=.6)
        porte = (-3 - cx, 3 - cx, 0, 9)
        m.faces(-w, w, Y0, Y1, mur, f=[porte, *fen1], b=[(-2, 2, 13.4, 17.4)], d=[(-1.8, 1.8, 4, 8)], g=[(-1.8, 1.8, 13.4, 17.4)], t=t)
        with m.a(0, Y0):
            for o in fen1:
                m.vitre(*o, t)
        with m.a(0, Y1, 0, 180):
            m.vitre(-2, 2, 13.4, 17.4, t, volets=None)
        with m.a(w, 0, 0, 90):
            m.vitre(-1.8, 1.8, 4, 8, t)
        with m.a(-w, 0, 0, -90):
            m.vitre(-1.8, 1.8, 13.4, 17.4, t)
        m.angles(-w, w, Y0, Y1, -.2, 21.0, 1.1)
        m.ceinture(-w, w, Y0, Y1, 11.0, .9), m.ceinture(-w, w, Y0, Y1, 20.9, .8)
    with m.a(0, Y0):
        porte_close(m, t, style="clous")
    with m.a(0, 0, 0, 90):
        toit(m, Y0, Y1, -X1, -X0, 21.0, 34.0, 1.6, 1.3, "Wall")
    with m.a(0, Y0):
        oeil(m, cx, -.1, 25.2, 1.4, "Glass")
        # pièces clouées
        for x, z, a in ((-6.0, 5.4, 14), (-6.2, 3.6, -8), (1.4, 19.4, 24)):
            with m.a(x, -.45, z, 0, Matrix.Rotation(math.radians(a), 4, "Y")):
                m.bx("WoodB", -1.7, -.1, -.35, 3.4, .3, .7)
    # étais sur le côté qui verse, et leurs cales
    for y, z in ((-5.4, 15.0), (.2, 18.0), (5.6, 14.0)):
        m.rond("Rondin", (11.0, y, 0), (X1 + .5, y, z), .46, .36, 8, "Coupe")
        m.bx("Wood", 10.0, y - .9, 0, 1.5, 1.8, .6)
        for k in range(3):
            q = (k + .5) / 3
            m.bloc(lerp(11.0, X1 + .5, q), y, z * k / 3, z * (k + 1) / 3, 1.0, 1.0)
    for x, y in ((-9.6, -6.6), (-9.8, 3.0)):
        for i in range(3):
            m.bx("Wood" if i % 2 else "WoodB", x - .9 + i * .1, y - .9, i * .5, 1.8, 1.8, .46)
    m.fumee_pot(-4.6, 3.6, 27.0, 36.0, .6)
    tonnelets(m, (8.0, -8.6))
    if not m.lod:
        m.corde_tour(-9.6, -9.0, 0, .9)
        m.nasse(6.0, -8.8, .9, 3.0, .8, -12)
    perron(m, -10.4)
    m.lumiere(0, -9, 7, 18, .8)


# ================================================================================================= tourbier
def cage(m, x, y, z, l=2.8, p=2.0, h=2.0):
    """Cage à grenouilles : claire-voie de bois et ses occupantes."""
    for zz in (z + .1, z + h):
        m.bx("WoodB", x - l / 2, y - p / 2, zz - .12, l, p, .18)
    n = 3 if m.lod else 7
    for i in range(n):
        xx = x - l / 2 + .1 + (l - .2) * i / (n - 1)
        for s in (-1, 1):
            m.poutre("Wood", (xx, y + s * (p / 2 - .08), z), (xx, y + s * (p / 2 - .08), z + h), .14)
    for i in range(2):
        xx, yy = x - .6 + i * 1.2, y + m.u(-.3, .3)
        m.pierre("Foliage", (xx, yy, z + .5), (.8, .7, .55), m.u(0, 90), .08)
        for s in (-1, 1):
            m.bc("Cire", xx + s * .2, yy - .25, z + .85, .16, .16, .16)


def briques(m, a, b, z0, z1, ouv=(), lg=2.6, h=1.15):
    """Rangs de briques de tourbe en saillie (repère du mur)."""
    if m.lod:
        return
    k, z = 0, z0
    while z + h <= z1 + .05:
        x = a - (lg / 2 if k % 2 else 0)
        while x < b - .2:
            p, q = max(a, x + .08), min(b, x + lg - .08)
            if q - p > .5 and not any(p < o[1] + .5 and q > o[0] - .5 and z < o[3] + .4 and z + h > o[2] - .4 for o in ouv):
                m.bx("Tourbe", p, -m.u(.15, .35), z + .06, q - p, .45, h - .14, .03)
            x += lg
        k, z = k + 1, z + h


@maison("croquevase_maison_tourbier", "Basse, murs de tourbe et toit d'herbe ; briques à sécher et cages à grenouilles.", 32, 26,
        pieces={"Tourbe": "Wall", "Mousse": "Roof"}, matieres={"Wall": ("Ground", "terre"), "Roof": ("Grass", "chaume")},
        couleurs=dict(Tourbe=(84, 62, 46), Roof=(96, 116, 68), RoofB=(80, 98, 58), Mousse=(116, 138, 76)))
def tourbier(m):
    C.debut(m)
    t = 1.3
    X0, X1, Y0, Y1, HM = -12.0, 12.0, -7.6, 8.4, 9.8
    ym = (Y0 + Y1) / 2
    ly, lx = (Y1 - Y0) / 2 + 2.2, 13.8
    m.ponton(-15.4, 15.4, -10.8, 11.6, 0, 9.0, .65)
    fen = [(-9.6, -6.0, 3.4, 7.0), (6.0, 9.6, 3.4, 7.0)]
    cote = [(-2, 2, 3.4, 7.0)]

    def mur(a, b, o):
        m.mur_c("Tourbe", a, b, 0, HM, t, o)
        briques(m, a, b, 0, HM, o)
    m.faces(X0, X1, Y0, Y1, mur, f=[(-3, 3, 0, 9), *fen], b=[(-7, -3.6, 3.4, 7.0)], d=cote, g=cote, t=t)
    with m.a(0, Y0):
        porte_close(m, t)
        for o in fen:
            m.vitre(*o, t, auvent=False)
    with m.a(0, Y1, 0, 180):
        m.vitre(-7, -3.6, 3.4, 7.0, t, volets=None, auvent=False)
    for x, rz in ((X1, 90), (X0, -90)):
        with m.a(x, 0, 0, rz):
            m.vitre(-2, 2, 3.4, 7.0, t, auvent=False)
    for x in (X0, -3.6, 3.6, X1):
        m.poutre("Wood", (x, Y0 - .45, 0), (x, Y0 - .45, HM + .4), .75, g=.05)

    def hf(x, y):
        return HM + .9 + 8.6 * max(0.0, 1 - (abs(y) / ly) ** 1.7)
    with m.a(0, ym):
        m.chaume(lx, ly, hf, 30, 22, 1.5, 2.6, .16, meches=True, fond=2.6)
    for x, rz in ((X1 - t, 90), (X0 + t, -90)):
        w = (Y1 - Y0) / 2
        ys = [-w + 2 * w * i / 10 for i in range(11)]
        with m.a(x, ym, 0, rz):
            m.bardage("Tourbe", [(-w, HM), (w, HM), *((y, max(HM + .02, hf(0, y) - 1.0)) for y in reversed(ys))], 0, t)
            briques(m, -w * .5, w * .5, HM, HM + 4.6)
            m.fenetre(-1.3, 1.3, HM + 4.9, HM + 6.9, t, None, (2, 2), applique=True)
    for k in range(3):
        y = ly * (.72 - k * .3)
        m.col((0, ym - y, hf(0, y) - 1.0), (2 * lx - 2, ly * .34, 1.6))
        m.col((0, ym + y, hf(0, y) - 1.0), (2 * lx - 2, ly * .34, 1.6))
    for i in range(26 if not m.lod else 8):
        x, y = -lx + 2 + (i * 7.3) % (2 * lx - 4), -ly + 2 + (i * 4.7) % (2 * ly - 4)
        m.touffe("Mousse" if i % 2 else "Foliage", (x, ym + y, hf(x, y) + .2), .9, 10, .6)
    m.bx("Stone", 6.6, ym + .6, 14.0, 2.6, 2.6, 8.0), m.bx("StoneB", 6.3, ym + .3, 22.0, 3.2, 3.2, .6)
    m.fumee_pot(7.9, ym + 1.9, 22.6, 24.2, .6)
    # tourbe à sécher, cages à grenouilles
    for k in range(4):
        for i in range(4 - k):
            m.bx("Tourbe", -14.8 + i * 2.1 + k * 1.05, -9.8, k * .85, 1.9, 1.6, .8, .04)
    m.bloc(-10.8, -9.1, 0, 3.4, 8.4, 1.6)
    cage(m, 8.0, -9.5, 0), cage(m, 11.6, -9.3, 0), cage(m, 9.8, -9.4, 2.1)
    m.bloc(9.8, -9.4, 0, 4.2, 6.6, 2.0)
    tonnelets(m, (14.0, -6.0))
    if not m.lod:
        cage(m, -13.9, 3.0, 0, 2.2, 2.6)
        m.nasse(14.0, 2.0, .9, 3.2, .85, 90)
    perron(m, -10.8)
    m.lumiere(0, -11, 7, 18, .8)


# ================================================================================================= galerie
def perles(m, x0, x1, y, z, pas=.75, lg=6.6):
    """Rideau de perles pendu à une lisse, ouvert en arc."""
    n = max(2, round((x1 - x0) / pas))
    for i in range(n + 1):
        u = i / n
        x = lerp(x0, x1, u)
        h = lg * (.45 + .55 * abs(2 * u - 1) ** 1.5)
        m.poutre("Paille", (x, y, z), (x, y, z - h), .08)
        k = 2 if m.lod else int(h / .8)
        for j in range(k):
            m.bc(("Cire", "Cuivre", "FoliageB")[(i + j) % 3], x, y, z - .5 - j * (h - .7) / max(1, k - 1), .28, .28, .34)


@maison("croquevase_maison_galerie", "Galerie couverte sur trois côtés, rideaux de perles contre les vapeurs, étage sous un toit à quatre pans.", 34, 28,
        tri=36000, couleurs=dict(Wall=(126, 118, 96), Roof=(84, 92, 82), RoofB=(66, 72, 64), Cire=(206, 210, 188), Cuivre=(176, 112, 74)))
def galerie(m):
    C.debut(m)
    t = .9
    X0, X1, Y0, Y1, HM = -10.0, 10.0, -6.4, 9.6, 23.0
    m.ponton(-16.6, 16.6, -12.4, 12.4, 0, 9.4, .65)
    fen = [(-8.4, -5.0, 3.4, 7.8), (5.0, 8.4, 3.4, 7.8), (-7.8, -4.4, 16.0, 20.2), (-1.7, 1.7, 16.0, 20.2), (4.4, 7.8, 16.0, 20.2)]
    cote = [(-3.2, .2, 3.4, 7.8), (-.6, 3.4, 16.0, 20.2)]

    def mur(a, b, o):
        m.mur_c("Wall", a, b, 0, HM, t, o)
        m.pan_bois(a, b, 13.6, HM, o, 4.0, w=.55)
    m.faces(X0, X1, Y0, Y1, mur, f=[(-3, 3, 0, 9), *fen], b=[(-6, -2.6, 16, 20.2), (2.6, 6, 16, 20.2)], d=cote, g=cote, t=t)
    with m.a(0, Y0):
        porte_close(m, t, lampe=False)
        for o in fen:
            m.vitre(*o, t, auvent=o[2] > 10)
    with m.a(0, Y1, 0, 180):
        for a, b in ((-6, -2.6), (2.6, 6)):
            m.vitre(a, b, 16, 20.2, t, volets=None)
    for x, rz in ((X1, 90), (X0, -90)):
        with m.a(x, 0, 0, rz):
            for o in cote:
                m.vitre(*((o[0], o[1]) if rz > 0 else (-o[1], -o[0])), o[2], o[3], t)
    m.angles(X0, X1, Y0, Y1, -.2, HM, 1.0), m.ceinture(X0, X1, Y0, Y1, 13.8, .7), m.ceinture(X0, X1, Y0, Y1, HM - .1, .8)
    # la galerie : poteaux, lisses, auvent, garde-corps, rideaux
    xg, yg, zg = 15.0, -11.6, 11.0
    XS = [-xg, -9.4, -3.8, 3.8, 9.4, xg]
    for x in XS:
        m.poutre("Wood", (x, yg, 0), (x, yg, zg), .7, g=.04)
        m.col((x, yg, zg / 2), (.7, .7, zg))
    for s in (-1, 1):
        for y in (-4.6, 2.4, Y1):
            m.poutre("Wood", (s * xg, y, 0), (s * xg, y, zg), .7, g=.04)
            m.col((s * xg, y, zg / 2), (.7, .7, zg))
        m.poutre("Wood", (s * xg, yg - .4, zg), (s * xg, Y1 + .4, zg), .6, .8)
        m.rambarde((s * xg, yg, 0), (s * xg, Y1, 0), 3.0)
    m.poutre("Wood", (-xg - .4, yg, zg), (xg + .4, yg, zg), .6, .8)
    for a, b in ((-xg, -3.8), (3.8, xg)):
        m.rambarde((a, yg, 0), (b, yg, 0), 3.0)
    zh = 14.0
    for coins in ([(-xg - 1, yg - 1.2, zg), (xg + 1, yg - 1.2, zg), (X1, Y0, zh), (X0, Y0, zh)],
                  [(xg + 1, yg - 1.2, zg), (xg + 1, Y1 + .8, zg), (X1, Y1, zh), (X1, Y0, zh)],
                  [(-xg - 1, Y1 + .8, zg), (-xg - 1, yg - 1.2, zg), (X0, Y0, zh), (X0, Y1, zh)]):
        a, b, c, d = coins
        m.versant(a, b, c, d, 1.7, 1.7)
        m.poutre("RoofB", (b[0], b[1], b[2] + .55), (c[0], c[1], c[2] + .55), .8, .4)
    for a, b in zip(XS, XS[1:]):
        if a < 0 < b:
            perles(m, a + .4, b - .4, yg, zg - .5, lg=2.0)
        else:
            perles(m, a + .4, b - .4, yg, zg - .5)
    for s in (-1, 1):
        with m.a(s * xg, 0, 0, 90):
            for a, b in ((-4.6, 2.4), (2.4, Y1)):
                perles(m, a + .4, b - .4, 0, zg - .5, 1.0, 5.6)
    m.croupe(X0, X1, Y0, Y1, HM, 33.4, 2.2, rang=1.7, larg=1.7)
    m.fumee_pot(5.0, 4.6, 27.0, 35.6, .6)
    with m.a(0, Y0):
        m.potence_lotus(-4.2, 0, 9.6, 1.4), m.potence_lotus(4.2, 0, 9.6, 1.4)
    m.banc(-7.0, -8.4, 4.6), m.table(7.0, -8.8, 4.0, 2.2)
    m.bol_lampe(7.0, -8.8, 3.2)
    tonnelets(m, (12.6, 7.0), (-12.8, 7.6))
    perron(m, -12.4)
    m.lumiere(0, -9, 8, 20, .8)


# ================================================================================================= noyée
@maison("croquevase_maison_noyee", "L'ancien rez-de-chaussée est sous l'eau : on entre par l'étage, des marches descendent dans le noir.", 30, 26,
        couleurs=dict(Wall=(112, 112, 94), Stone=(92, 96, 84), StoneB=(110, 112, 98), Roof=(72, 82, 72), RoofB=(56, 64, 56), Wood=(66, 60, 48), Mousse=(92, 116, 66)))
def noyee(m):
    C.debut(m)
    t = .9
    # l'ancien rez-de-chaussée : pierre, baies noyées
    a, b, c, d = -12.8, 9.0, -6.0, 11.4
    m.bx("Stone", a, c, -9.0, b - a, d - c, 8.7)
    m.col(((a + b) / 2, (c + d) / 2, -4.6), (b - a, d - c, 8.6))
    for x in (-10.4, -5.6, 2.4):
        m.bx("Charbon", x, c - .15, -6.0, 3.2, .3, 4.2)
        m.bx("StoneB", x - .4, c - .35, -1.9, 4.0, .5, .7)
        m.bx("StoneB", x - .3, c - .35, -5.6, .4, .45, 3.8), m.bx("StoneB", x + 3.1, c - .35, -5.6, .4, .45, 3.8)
    for i in range(26 if not m.lod else 8):
        x = a + (i * 4.3) % (b - a)
        m.pierre("StoneB" if i % 3 else "Mousse", (x, c - .15, -2.6 + (i % 4) * .5), (1.8, .7, .9), m.u(-8, 8), .1)
    m.ponton(-13.6, 9.8, -9.0, 12.4, 0, 8.0, .65, pieux=False)
    for x in (-13.0, -5.6, 2.0, 9.2):
        m.pieu(x, -8.4, -.5, .65)
    # l'étage, devenu le logis
    X0, X1, Y0, Y1, HM = -11.8, 8.0, -4.6, 10.0, 12.0
    cx, w = -1.9, (X1 - X0) / 2
    with m.a(cx):
        fen = [(-8.6, -5.4, 3.4, 7.8), (5.4, 8.6, 3.4, 7.8)]
        m.faces(-w, w, Y0, Y1, lambda p, q, o: (m.mur_c("Wall", p, q, 0, HM, t, o), m.pan_bois(p, q, 0, HM, o, 4.2, w=.6)),
                f=[(-1.1, 4.9, 0, 9), *fen], b=[(-2, 2, 4, 8)], d=[(-.4, 3.2, 3.4, 7.8)], g=[(-3.2, .4, 3.4, 7.8)], t=t)
        with m.a(0, Y0):
            m.vitre(*fen[0], t, auvent=False)
            m.fenetre(*fen[1], t, None, (2, 2))
            for z, an in ((4.6, 17), (6.4, -12)):                                       # volet cloué
                with m.a(7.0, -.45, z, 0, Matrix.Rotation(math.radians(an), 4, "Y")):
                    m.bx("WoodB", -2.3, -.1, -.45, 4.6, .3, .9)
        with m.a(0, Y1, 0, 180):
            m.vitre(-2, 2, 4, 8, t, volets=None)
        with m.a(w, 0, 0, 90):
            m.vitre(-.4, 3.2, 3.4, 7.8, t)
        with m.a(-w, 0, 0, -90):
            m.vitre(-3.2, .4, 3.4, 7.8, t)
        m.angles(-w, w, Y0, Y1, -.2, HM, 1.0), m.ceinture(-w, w, Y0, Y1, HM - .1, .75)
        toit(m, -w, w, Y0, Y1, HM, 27.0, 2.0, 1.4, "Wall")
        with m.a(1.9, Y0):
            porte_close(m, t, lampe=False)
            m.potence_lotus(-4.4, 0, 9.4, 1.3)
        # lucarne
        m.bx("Wall", -6.4, -2.2, 16.6, 4.0, 4.0, 4.2)
        with m.a(-4.4, -2.2):
            m.fenetre(-1.3, 1.3, 17.4, 20.0, .9, None, (2, 2), applique=True)
            for s in (-1, 1):
                m.poutre("Roof", (0, 1.8, 23.0), (s * 2.7, 1.8, 20.6), 4.8, .35, haut=(s * .66, 0, .75), g=.03)
            m.bardage("Wall", [(-2.0, 20.8), (2.0, 20.8), (0, 22.7)], 0, .3)
    # les marches qui descendent dans le noir
    n = 9
    for i in range(n):
        x, z = 9.9 + .02 * i, -.3 - i * .9
        m.bx("StoneB" if i % 4 else "Mousse", x, -8.6 + i * 1.5, z - .7, 4.4, 1.6, .7)
        m.bx("Stone", x, -8.6 + i * 1.5, -9.0, 4.4, 1.6, max(.2, z - .7 + 9.0))
    m.col_rampe((12.1, -8.6 + n * 1.5, -.3 - n * .9), (12.1, -8.6, 0), 4.4)
    m.bx("Stone", 9.6, -9.0, -9.0, 5.0, .5, 9.0)
    for y, z in ((-8.6, 0), (-2.0, -3.6), (4.4, -7.4)):
        m.rond("Rondin", (14.6, y, -9.0), (14.6, y, z + 3.4), .3, .26, 7, "Coupe")
    m.tube("Paille", [(14.6, -8.6, 3.0), (14.6, -5.3, .2), (14.6, -2.0, -.6), (14.6, 1.2, -3.6), (14.6, 4.4, -4.4)], .14, 5)
    m.rambarde((-13.2, -8.6, 0), (-4.0, -8.6, 0), 3.2)
    m.fumee_pot(-9.0, 5.6, 19.0, 29.6, .6)
    tonnelets(m, (-11.6, -6.8))
    if not m.lod:
        m.nasse(-9.0, -7.0, .9, 3.2, .85, 10)
        m.corde_tour(7.6, -7.0, 0, .9)
    m.bol_lampe(8.6, -8.2, 0)
    m.lumiere(0, -7, 7, 18, .8)


# ================================================================================================= hangar à barque
def barque_ouverte(m, x, y, z, lg=13.0, la=5.6, h=2.2):
    """Barque à fond plat, proue en +Y."""
    n = 5 if m.lod else 10
    sec = []
    for i in range(n + 1):
        u = i / n
        w = la / 2 * max(.08, math.sin(math.pi * (.14 + .80 * u)) ** .8)
        r = .9 * (2 * u - 1) ** 4
        sec.append([(x - w, y - lg / 2 + lg * u, z + h + r), (x - w * .62, y - lg / 2 + lg * u, z + r * .4),
                    (x + w * .62, y - lg / 2 + lg * u, z + r * .4), (x + w, y - lg / 2 + lg * u, z + h + r)])
    for A, B in zip(sec, sec[1:]):
        for k, cle in ((0, "Coque"), (1, "CoqueB"), (2, "Coque")):
            q = [Vector(A[k]), Vector(A[k + 1]), Vector(B[k + 1]), Vector(B[k])]
            nor = (q[1] - q[0]).cross(q[3] - q[0]).normalized() * .22
            m.hexa(cle, [tuple(p - nor) for p in q], [tuple(p + nor) for p in q])
        for k in (0, 3):
            m.poutre("Wood", A[k], B[k], .42)
    for i in (0, n):
        A = sec[i]
        m.hexa("CoqueB", [(p[0], p[1] - .15, p[2]) for p in A], [(p[0], p[1] + .15, p[2]) for p in A])
    for u in (.3, .55, .78):
        w = la / 2 * math.sin(math.pi * (.14 + .80 * u)) ** .8
        m.bx("WoodB", x - w * .9, y - lg / 2 + lg * u - .5, z + h * .62, 1.8 * w, 1.0, .25)


@maison("croquevase_hangar_barque", "Dépendance : hangar ouvert à une barque, rames pendues.", 20, 26,
        couleurs=dict(Roof=(100, 92, 70), Coque=(96, 76, 54), CoqueB=(118, 96, 68)))
def hangar(m):
    C.debut(m)
    X, Y0, Y1, HM = 7.6, -10.6, 10.6, 10.0
    m.ponton(-9.4, 9.4, -12.2, 12.2, 0, 8.0, .6, trous=[(-3.6, 3.6, -13.0, 8.0)])
    for x in (-X, X):
        for y in (Y0, 0, Y1):
            m.pieu(x, y, HM + .2, .55)
        m.poutre("Wood", (x, Y0 - 1, HM), (x, Y1 + 1, HM), .6, .8)
    for y in (Y0, 0, Y1):
        m.poutre("Wood", (-X - .6, y, HM + .5), (X + .6, y, HM + .5), .5, .7)
        for s in (-1, 1):
            m.poutre("Wood", (s * X, y, HM - 3.4), (s * (X - 3.0), y, HM + .2), .35)
    with m.a(0, Y1 - .4):
        m.mur_planches(-X, X, 0, HM, (), .7)
    for x, rz in ((X, 90), (-X, -90)):
        with m.a(x, 0, 0, rz):
            m.mur_planches(-X + 1.0, Y1, 0, 4.4, (), .5) if rz > 0 else m.mur_planches(-Y1, X - 1.0, 0, 4.4, (), .5)
    with m.a(0, 0, 0, 90):
        toit(m, Y0, Y1, -X, X, HM + .8, 17.0, 1.6, 1.4, "WoodB", .5)
    barque_ouverte(m, 0, -3.4, -2.9, 14.0, 5.8, 2.9)
    m.poutre("Paille", (-2.6, 1.0, -.7), (-4.0, 6.0, .2), .14)
    m.col((0, -3.4, -1.8), (5.6, 13.0, 2.0))
    # rames pendues, filets et nasses
    for x in (-6.0, 6.0):
        m.poutre("Trim", (x, 2.0, HM + .2), (x, 2.0, 7.6), .1), m.poutre("Trim", (x, 8.0, HM + .2), (x, 8.0, 7.6), .1)
        for i in range(2):
            z = 7.6 - i * 1.0
            m.poutre("WoodB", (x, .2, z), (x, 7.6, z), .24)
            m.poutre("WoodB", (x, 7.4, z), (x, 10.0, z), .9, .16, fin=.6)
    m.rames(-4.6, Y1 - .6, 0, 0, 3, 8.4)
    m.corde_tour(6.0, -8.6, 0, 1.0), m.tonneau(6.0, 8.2), m.caisse(-6.2, -7.8, 0, (2.0, 1.8, 1.4), 8)
    if not m.lod:
        m.nasse(4.4, Y1 - 1.0, 6.4, 3.0, .8, 0)
        m.nasse(-6.0, 5.0, .9, 3.0, .8, 90)
    m.poutre("Trim", (0, Y0, HM + .2), (0, Y0, HM - .8), .1), m.lotus(0, Y0, HM - .8, 16)
    m.point("barque", 0, -2.6, -2.0)


# ================================================================================================= séchoir
@maison("croquevase_sechoir", "Séchoir ouvert : anguilles fumées, lotus en bouquets et briques de tourbe.", 22, 14,
        pieces={"Tourbe": "Stone"}, couleurs=dict(Roseau=(132, 122, 82), Tourbe=(82, 60, 44), Fleur=(226, 148, 170), Paille=(184, 158, 100)))
def sechoir(m):
    C.debut(m)
    HM = 11.0
    m.ponton(-10.6, 10.6, -5.9, 5.9, 0, 7.0, .55)
    XS = [-9.2, -3.2, 3.2, 9.2]
    for x in XS:
        for y in (-4.0, 4.0):
            m.pieu(x, y, HM + .3, .42)
        m.poutre("Wood", (x, -4.8, HM), (x, 4.8, HM), .4, .5)
    for y in (-4.0, 4.0):
        m.poutre("Wood", (-10.0, y, HM + .4), (10.0, y, HM + .4), .45, .6)
        for a, b in ((XS[0], XS[1]), (XS[3], XS[2])):
            m.poutre("Wood", (a, y, HM - 3.0), (lerp(a, b, .45), y, HM), .3)
    toit(m, -9.4, 9.4, -4.4, 4.4, HM + .8, 17.4, 1.25, 1.0, "Roseau", .5, roseau=True)
    for y in (-2.6, 0.0, 2.6):
        for z in (9.6, 6.6):
            m.poutre("WoodB", (-9.2, y, z), (9.2, y, z), .2)
    for i in range(9):                                                      # anguilles à gauche
        x, y = -8.4 + (i % 5) * 1.15, -2.6 + 2.6 * (i // 5) + (i % 2) * .2
        m.anguille(x, y, 9.5, m.u(3.0, 4.2))
        if i < 5:
            m.anguille(x + .5, 2.6, 9.5, m.u(2.4, 3.4))
    for i in range(12):                                                     # lotus en bouquets au milieu
        x, y = -2.4 + (i % 4) * 1.55, -2.6 + 2.6 * (i // 4)
        m.poutre("Paille", (x, y, 9.6), (x, y, 8.6), .1)
        m.tour("Fleur", [(.1, 0), (.62, .5), (.3, 1.3), (.08, 1.6)], 7, x, y, 7.0)
        if not m.lod:
            for k in range(3):
                a = k * 2.1 + i
                m.feuille("FoliageB", (x, y, 8.4), Vector((math.cos(a) * .5, math.sin(a) * .5, -1)), Vector((math.cos(a), math.sin(a), .4)), 1.6, .5)
    for k in range(7):                                                      # tourbe à droite, à claire-voie
        for i in range(3):
            for j in range(3):
                if (i + j + k) % 5:
                    m.bx("Tourbe", 3.8 + i * 1.75 + (k % 2) * .3, -3.2 + j * 2.3, k * .82, 1.5, 2.0, .76, .04)
    m.bloc(6.6, .2, 0, 5.8, 5.6, 6.8)
    m.tour("Trim", [(.9, 0), (1.2, .5), (1.1, 1.0), (.9, .7)], 10, -6.0, 0, 0)
    m.tour("Glow", [(.02, .7), (.8, .75), (.02, 1.1)], 8, -6.0, 0, 0)
    m.lumiere(-6.0, 0, 1.6, 12, 1.0, (255, 140, 60))
    m.panier(0, -4.9, 0, "Fleur", 1.2), m.panier(1.8, -5.0, 0, "Paille", .9), m.tonneau(-9.0, -5.0)
    m.point("sechoir", 0, -5.6, 0)


# ================================================================================================= maison des draps
TD = 1.0
DX0, DX1, DY0, DY1, DH = -19.0, 19.0, -10.6, 13.0, 12.6
FEN_AV = [(-17.0, -12.4, 2.8, 8.8), (-10.4, -5.8, 2.8, 8.8), (5.8, 10.4, 2.8, 8.8), (12.4, 17.0, 2.8, 8.8)]
FEN_AR = [(-13.0, -9.0, 4.0, 8.6), (-2.0, 2.0, 4.0, 8.6), (9.0, 13.0, 4.0, 8.6)]
FEN_C = [(-5.0, -.6, 3.2, 8.4), (3.4, 7.8, 3.2, 8.4)]
PORTE_D = (-4.0, 4.0, 0, 10.0)


def drap(m, x0, x1, y, z, h=4.6, cle="Cloth"):
    """Drap sur sa corde, gonflé par l'air (le long de X)."""
    n, k = (3, 2) if m.lod else (8, 4)
    ph = m.u(0, TAU)
    pts = []
    for j in range(k + 1):
        for i in range(n + 1):
            q = j / k
            pts.append((lerp(x0, x1, i / n), y + .5 * q * math.sin(ph + i * 1.4) + .5 * q * q, z - h * q - .22 * math.sin(math.pi * i / n) * (1 - q) - (.25 * q if i % 2 else 0)))
    faces = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(k) for i in range(n)]
    m.toile(cle, pts, faces, .14)


def encens(m, x, y, z, e=1.0):
    m.tour("Cuivre", [(.35 * e, 0), (.2 * e, .9 * e), (.75 * e, 1.3 * e), (.85 * e, 1.9 * e), (.66 * e, 1.9 * e), (.55 * e, 1.5 * e)], 10, x, y, z)
    for i in range(3):
        m.poutre("Wood", (x + (i - 1) * .22 * e, y, z + 1.5 * e), (x + (i - 1) * .5 * e, y, z + 3.0 * e), .09)
        m.bc("Glow", x + (i - 1) * .52 * e, y, z + 3.05 * e, .14, .14, .14)


def baie(m, o):
    """Grande baie sans vitre : on voit les lits."""
    x0, x1, z0, z1 = o
    for x in (x0 - .2, x1 + .2):
        m.poutre("Wood", (x, -.1, z0 - .2), (x, -.1, z1 + .3), .5, .6, haut=(1, 0, 0))
    for z in (z0 - .2, z1 + .2):
        m.poutre("Wood", (x0 - .6, -.15, z), (x1 + .6, -.15, z), .7, .5)
    m.poutre("Wood", ((x0 + x1) / 2, .3, z0), ((x0 + x1) / 2, .3, z1), .22)
    m.poutre("Wood", (x0, .3, z1 - 1.5), (x1, .3, z1 - 1.5), .2)
    m.poutre("Roof", (x0 - .8, -1.0, z1 + 1.1), (x1 + .8, -1.0, z1 + 1.0), 2.2, .2, haut=(0, -.55, 1))
    if not m.lod:
        for s, x in ((-1, x0 - .35), (1, x1 + .35)):
            with m.a(x, -.35, z0, -14 if s > 0 else 194):
                m.volet("Accent", (x1 - x0) * .3, z1 - z0, 1 if s > 0 else -1)


@modele("maison_des_draps", "Maison de soins sur pieux : grandes baies sur les lits, draps qui sèchent sur le toit plat, encens contre les vapeurs.",
        C.teintes(dict(C.MAISON, WoodB="Planches"), {"Planches": ("Wood", "bois")}, Wall=(146, 138, 118), WallB=(162, 152, 130), Roof=(88, 100, 86), RoofB=(70, 80, 68), Cloth=(212, 208, 194), AccentB=(196, 186, 168)),
        emprise=(44.2, 32.2), visitable=True, interieur="maison_des_draps_interieur", tri=48000, pieces=8, lods=(1,))
def draps(m):
    C.debut(m)
    t = TD
    m.ponton(-21.6, 21.6, -13.6, 14.8, 0, 9.0, .65)

    def mur(a, b, o):
        m.mur_c("Wall", a, b, 0, DH, t, o, "WallB")
        m.pan_bois(a, b, 9.6, DH, [p for p in o if p[3] > 9.6], 4.2, w=.5)
    cote = FEN_C
    m.faces(DX0, DX1, DY0, DY1, mur, f=[PORTE_D, *FEN_AV], b=FEN_AR, d=cote, g=cote, t=t)
    with m.a(0, DY0):
        for o in FEN_AV:
            baie(m, o)
        m.porte(*PORTE_D, t, gond=-1, lanterne=False, style="losange")
        m.potence_lotus(-4.9, 0, 10.6, 1.6), m.potence_lotus(4.9, 0, 10.6, 1.6)
    with m.a(0, DY1, 0, 180):
        for o in FEN_AR:
            m.vitre(*o, t, volets=None, dedans=True)
    for x, rz in ((DX1, 90), (DX0, -90)):
        with m.a(x, 0, 0, rz):
            for o in cote:
                m.vitre(*((o[0], o[1]) if rz > 0 else (-o[1], -o[0])), o[2], o[3], t, dedans=True)
    m.angles(DX0, DX1, DY0, DY1, -.2, DH, 1.2)
    m.ceinture(DX0, DX1, DY0, DY1, DH - .1, .9)
    # toit plat : dalle, muret, gouttières
    Z = DH + .8
    m.tablier(DX0 - .4, DX1 + .4, DY0 - .4, DY1 + .4, Z, "Y", 1.6, False, col=True, ep=.8, jeu=0)
    for p, q in (((DX0, DY0), (DX1, DY0)), ((DX1, DY0), (DX1, DY1)), ((DX1, DY1), (DX0, DY1)), ((DX0, DY1), (DX0, DY0))):
        m.rambarde((*p, Z), (*q, Z), 2.6, 4.8)
    # la lingerie, à l'arrière : un étage sous pignon
    a, b, c, d, hl = -9.0, 9.0, 3.6, 12.4, Z + 9.0
    fl = [(-6.6, -3.4, Z + 3.0, Z + 6.8), (3.4, 6.6, Z + 3.0, Z + 6.8)]
    m.faces(a, b, c, d, lambda p, q, o: (m.mur_planches(p, q, Z, hl, o, .8), m.pan_bois(p, q, Z, hl, o, 4.6, y=-.2, w=.5)), f=fl, b=[(-2, 2, Z + 3, Z + 6.8)], t=.8)
    with m.a(0, c):
        for o in fl:
            m.vitre(*o, .8, auvent=False)
        oeil(m, 0, -.1, Z + 5.2, 1.7, "Glass")
    with m.a(0, d, 0, 180):
        m.vitre(-2, 2, Z + 3, Z + 6.8, .8, volets=None)
    m.angles(a, b, c, d, Z, hl, .9)
    toit(m, a, b, c, d, hl, hl + 10.0, 1.8, 1.4, "WoodB", .8)
    m.fumee_pot(5.6, 10.4, hl + 3.0, 36.0, .7)
    # les draps sur leurs perches
    for y in (-7.6, -2.8, 1.2):
        xs = [-17.0, -8.6, 0.0, 8.6, 17.0] if y < 0 else [-17.0, -11.0]
        for x in xs:
            m.poutre("Wood", (x, y, Z), (x, y, Z + 7.2), .4)
        for p, q in zip(xs, xs[1:]):
            m.tube("Paille", [(p, y, Z + 6.8), ((p + q) / 2, y, Z + 6.4), (q, y, Z + 6.8)], .1, 4)
            drap(m, p + .8, q - .8 - m.u(0, 1.6), y, Z + 6.5, m.u(3.8, 5.2), "Cloth" if (p + y) % 3 > .6 else "AccentB")
    for i in range(2):
        drap(m, 10.4 + i * .3, 17.2, 1.4 + i * 2.6, Z + 6.0, 4.0)
        for x in (10.0, 17.6):
            m.poutre("Wood", (x, 1.4 + i * 2.6, Z), (x, 1.4 + i * 2.6, Z + 6.4), .34)
        m.poutre("Paille", (10.0, 1.4 + i * 2.6, Z + 6.1), (17.6, 1.4 + i * 2.6, Z + 6.1), .12)
    m.echelle((20.6, 6.0, 0), (19.4, 6.0, Z + 2.0), 2.0, 14 if not m.lod else 6)
    # parvis : encens, lessive, bancs
    for x in (-8.6, 8.6):
        encens(m, x, -12.2, 0, 1.4)
        m.col((x, -12.2, 1.3), (2.4, 2.4, 2.6))
    m.tour("WoodB", [(1.5, 0), (1.9, 2.0), (1.7, 2.0), (1.4, .5)], 12, 17.4, -12.0, 0), m.bloc(17.4, -12.0, 0, 2.0, 3.4, 3.4)
    m.tour("Cloth", [(1.6, 1.4), (.9, 2.1), (.05, 2.3)], 10, 17.4, -12.0, 0)
    m.banc(-15.0, -12.0, 5.6)
    m.panier(13.6, -12.2, 0, "Cloth", 1.3), m.tonneau(-20.0, -11.8)
    perron(m, -13.6, 8.0)
    m.lumiere(0, -13, 8, 22, .8)
    m.point("entree", 0, -12.4, 0)


@modele("maison_des_draps_interieur", "Salle des lits : huit couches et leurs rideaux, table des remèdes, encens, linge plié.",
        C.teintes(dict(C.MAISON, **C.INTERIEUR), _mousse=0, Wood=(104, 82, 60), WoodB=(152, 126, 92), Sol=(132, 110, 84), Cloth=(214, 208, 192),
                  AccentB=(168, 180, 170)),
        groupe="maison_des_draps", tri=32000, pieces=8, emprise=(60, 40))
def draps_int(m):
    m.point("guerisseuse", 0, 4.0, 0), m.point("lit", -13.0, -1.4, 0), m.point("lit_fond", 13.0, 4.0, 0), m.point("remedes", 0, 6.6, 0)
    # lits : tête aux murs
    for x in (-15.6, -8.6, 8.6, 15.6):
        m.lit(x, 7.6, 0, 0, 7.6, 4.2, "AccentB")
        m.lit(x, -5.0, 0, 180, 7.6, 4.2, "AccentB" if x > -12 else "Cloth")
    for x in (-12.1, 12.1):
        for y0, y1 in ((4.6, 11.8), (-9.4, -2.2)):
            m.poutre("Wood", (x, y0, 8.0), (x, y1, 8.0), .24)
            m.poutre("Wood", (x, y0, 0), (x, y0, 8.0), .3) if y0 > 0 else m.poutre("Wood", (x, y1, 0), (x, y1, 8.0), .3)
            with m.a(x, (y0 + y1) / 2, 0, 90):
                drap(m, -3.4, -.4, 0, 7.9, 6.4, "Cloth")
    for x in (-19.0 + 2.0, 19.0 - 2.0):
        m.table(x, 1.4, 3.0, 2.0, 90, 2.8)
        m.bougie(x, 1.0, 2.8), m.bol(x, 2.0, 2.8)
    # table des remèdes et étagères au fond
    m.table(0, 9.0, 7.0, 2.8, 0, 3.2)
    for i in range(7):
        m.tour("Fiole" if i % 2 else "Cuivre", [(.3, 0), (.44, .6), (.16, 1.0), (.16, 1.25)], 7, -2.8 + i * .93, 9.0 + (i % 3 - 1) * .5, 3.2)
    for x0, x1 in ((-6.0, -2.6), (2.6, 6.0)):
        m.bocaux((x0 + x1) / 2, 12.0, 3.4, x1 - x0, 3)
    m.tabouret(3.2, 6.4)
    for x, y in ((-3.6, -1.0), (3.6, 2.4)):
        encens(m, x, y, 0, 1.1)
        m.bloc(x, y, 0, 2.2, 1.8, 1.8)
    # linge plié, bassine
    for k in range(5):
        m.biseau("Cloth" if k % 2 else "AccentB", (17.0, 11.0, .35 + k * .62), (2.8, 1.8, .6), .18)
    m.bloc(17.0, 11.0, 0, 3.2, 2.8, 1.8)
    m.tour("WoodB", [(.9, 0), (1.3, 1.3), (1.15, 1.3), (.8, .3)], 12, -16.8, 10.8, 0), m.bloc(-16.8, 10.8, 0, 1.4, 2.4, 2.4)
    if not m.lod:
        m.toile("AccentB", [(-2.6, -9.0, .1), (2.6, -9.0, .1), (2.6, 5.0, .1), (-2.6, 5.0, .1)], [(0, 1, 2, 3)], .08)
        for x in (-6.0, 6.0):
            m.poutre("Wood", (x, -9.4, 10.6), (x, 11.8, 10.6), .5)
            for y in (-6.0, -2.0, 6.0, 9.6):
                m.pendus(x, y, 10.3, 1.6, "herbes", 1)
    m.plafond(DX0 + 1.0, DX1 - 1.0, DY0 + 1.0, DY1 - 1.0, DH + .1, 5.0, .6, col=False)
    for x in (-9.0, 9.0):
        m.poutre("Trim", (x, 1.0, 11.4), (x, 1.0, 9.6), .1), m.lotus(x, 1.0, 9.6, 26)


VUES = [(n, a, False) for n, a in (
    ("croquevase_maison_souche", "face"), ("croquevase_maison_souche", "dos"), ("croquevase_maison_champignon", "face"), ("croquevase_maison_champignon", "haut"),
    ("croquevase_maison_alambic", "face"), ("croquevase_maison_alambic", "autre"), ("croquevase_maison_equerre", "face"), ("croquevase_maison_equerre", "haut"),
    ("croquevase_maison_penchee", "droit"), ("croquevase_maison_penchee", "autre"), ("croquevase_maison_tourbier", "face"), ("croquevase_maison_tourbier", "autre"),
    ("croquevase_maison_galerie", "face"), ("croquevase_maison_galerie", "autre"), ("croquevase_maison_noyee", "autre"), ("croquevase_maison_noyee", "dos"),
    ("croquevase_hangar_barque", "cam:-13;-37;19;0;-1;4;38"), ("croquevase_sechoir", "face"), ("maison_des_draps", "face"), ("maison_des_draps", "haut"),
    ("maison_des_draps_interieur", "cam:17;-9;10.5;-7;5;2;16"), ("maison_des_draps_interieur", "cam:-17;-8.6;10.5;6;6;2;16"),
    ("maison_des_draps", "cam:-16;-30;7;-10;-6;5;30"), ("maison_des_draps", "dos"))]


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--vues" in a or "--planche" in a:
        return C.lancer(3, VUES)
    sys.argv += ["--modules", "croquevase_lot1,croquevase_lot2,croquevase_lot3"] + ([] if "--only" in a else ["--lot", "3"])
    import hautepine  # noqa: F401  (produit à l'import)
    import json
    m = S.lire_manifeste()
    m.pop("hauteur_passerelles", None)
    m["niveau"] = "z = 0 : `sol` du lot (sur l'eau, 19,5 = marais + 3) ; les pieux descendent à z = -9"
    m["textures_source"] = "art/export/carte/val_daube_village/textures et art/export/batiments/textures"
    for e in m["modeles"]:
        if "VerreSol" in e["matieres"]:
            e["transparence"] = {"VerreSol": .6}
    with open(os.path.join(S.SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(m, f, indent=1, ensure_ascii=False)


if __name__ == "__main__":
    main()
