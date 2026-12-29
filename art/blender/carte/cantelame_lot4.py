"""Cantelame, lot 4 : sept maisons de plus et trois lieux (comptoir de l'eau, maison des ombres, porte des dunes).

    sh tools/blender/file4.sh art/blender/carte/cantelame_lot4.py -- [--only a,b]
    sh tools/blender/file4.sh art/blender/carte/cantelame_lot4.py -- --planche [--cases 0,3]

Socle : cantelame_lot1.py et cantelame_lot2.py (lus). Façades fermées, sauf le comptoir, où l'on entre.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cantelame_lot1 as C  # noqa: E402
import cantelame_lot2 as D  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402

B, lerp, TAU, ARGS = C.B, C.lerp, math.tau, C.ARGS
MODELES = []


def maison(nom, notes, **plus):
    return C.modele(nom, "maison", notes, C.MAISON, (1, 2), MODELES, visitable=False, **plus)


def lieu(nom, notes, teint=C.UNIQUE, **plus):
    return C.modele(nom, "batiment_unique", notes, teint, (1,), MODELES, **plus)


def fen(xs, z, w=2.4, h=4.0, **o):
    return [("f", x, z, w, h, o) for x in xs]


def porte_(cle="Accent", x=0, **o):
    return ("p", x, 0, 6.6, 11.3, dict(cle=cle, **o))


def outre(m, x, y, z, zh, e=1.0, sceau=False):
    """Outre de cuir pendue (corde jusqu'à zh), scellée de cire au besoin."""
    m.cyl("Cuir", (x, y, z + 1.7 * e), (x, y, zh), .07, n=4)
    m.tour("Cuir", [(.05, 0), (.6 * e, .25 * e), (.72 * e, .8 * e), (.4 * e, 1.35 * e), (.16 * e, 1.6 * e), (.2 * e, 1.75 * e), (.05, 1.8 * e)], 8, x, y, z)
    if sceau:
        m.tour("Rouge", [(.3 * e, 1.55 * e), (.32 * e, 1.9 * e), (.05, 2.0 * e)], 8, x, y, z)


def toit_terrasse(m, b, z, cle="Wall", merlons=False, faience=False, h=1.4):
    C.corniche(m, b, z, faience)
    C.parapet(m, b, z + .4, h, merlons=merlons, cle=cle)


# ================================================================================================ maisons
@maison("cantelame_maison_porteur", "Maison du porteur d'eau : cube bas, portique de perches sur la terrasse où pendent les outres, dalle mouillée.")
def porteur(m):
    b = (-9.5, 7.0, -8.5, 10.5)
    C.bloc(m, b, 0, 13.0, dict(S=[porte_("Accent", -1.5), ("f", 5.0, 4.5, 2.2, 3.6, {})], E=fen((0,), 5.0), O=fen((-3, 4), 5.0, 1.8, 3.0), N=fen((0,), 6.0)), briques=.08)
    toit_terrasse(m, b, 13.0)
    for x in (-8, -1, 5.5):
        for y in (-6.5, 2.0):
            m.poutre("Wood", (x, y, 13.0), (x, y, 19.4), .34)
    for y in (-6.5, 2.0):
        m.poutre("WoodB", (-9.2, y, 19.2), (6.8, y, 19.2), .36)
        for i in range(6):
            outre(m, -7.0 + i * 2.4, y, 15.6 + .5 * (i % 2), 19.2)
    m.poutre("Wood", (-9.2, -9.6, 11.6), (10.6, -9.6, 10.8), .34)                 # la palanche accrochée en façade
    for x in (8.4, 10.0):
        outre(m, x, -9.6, 6.4, 10.9, 1.3)
    m.poutre("Wood", (10.3, -9.6, 0), (10.3, -9.6, 11.0), .4), m.col((10.3, -9.6, 5.5), (.6, .6, 11))
    m.bx("StoneC", 6.8, -11.0, -.4, 4.4, 9.0, .55), m.bx("Turq", 7.6, -9.0, .15, 2.4, 3.2, .05), m.bx("Turq", 8.4, -5.0, .15, 1.6, 1.8, .05)
    for x, y, e in ((9.0, -3.0, 1.1), (9.2, .4, .9), (8.8, 3.2, 1.2)):
        C.jarre(m, x, y, 0, e, "Terre", True)
    with m.cote(b, "S"):
        C.lanterne(m, 1.4, 0, 9.0), C.sable(m, -7.5, -.4, 2.4, .8)


@maison("cantelame_maison_colombier", "Haute tour à pigeons : trois cents trous en rangs, perchoirs, chapeau pointu ; logis en bas.")
def colombier(m):
    b = (-9.5, 9.5, -9.5, 9.5)
    C.bloc(m, b, 0, 13.0, dict(S=[porte_()], E=fen((0,), 5.0), O=fen((0,), 5.0), N=fen((0,), 6.0)), briques=.06)
    toit_terrasse(m, b, 13.0)
    R = [(8.0, 13.0), (7.5, 16.0), (5.8, 36.0)]
    m.tour("WallB", R, 8, 0, 0, 0, module=None)
    m.col((0, 0, 24.5), (12.5, 12.5, 23))
    rang = 10 if not m.lod else 5
    for k in range(rang):
        z = 17.0 + k * 18.0 / rang
        r = lerp(7.5, 5.8, (z - 16) / 20) * math.cos(math.pi / 8)
        for f in range(8):
            with m.a(0, 0, 0, f * 45 + 22.5 * 0):
                larg = 2 * r * math.tan(math.pi / 8)
                n = 4 if m.lod < 2 else 2
                for i in range(n if m.lod < 2 or k % 2 else 0):
                    x = -larg * .36 + i * larg * .72 / max(1, n - 1) + (.18 if k % 2 else -.18)
                    m.plaque("Noir", [(x - .3, z), (x + .3, z), (x + .3, z + .55), (x, z + .8), (x - .3, z + .55)], .16, Matrix.Translation((0, -r - .06, 0)))
        if k % 3 == 1:
            m.anneau("StoneB", (0, 0, z - .45), r + .2, .22, 8, 4)
    for i in range(0 if m.lod else 36):
        a, z = m.u(0, TAU), m.u(17, 35)
        r = lerp(7.5, 5.8, (z - 16) / 20) * .93
        m.poutre("Wood", (r * math.cos(a), r * math.sin(a), z), ((r + 1.5) * math.cos(a), (r + 1.5) * math.sin(a), z), .16)
    m.tour("StoneB", [(6.6, 35.8), (6.6, 36.5), (5.6, 36.7)], 8)
    m.tour("Turq", [(5.8, 36.6), (3.4, 38.4), (1.2, 40.4), (.1, 41.0)], 8), m.tour("Cuivre", [(.3, 40.8), (.55, 41.4), (.05, 42.2)], 8)
    for i in range(0 if m.lod else 7):
        a = m.u(0, TAU)
        x, y = 5.4 * math.cos(a), 5.4 * math.sin(a)
        m.tour("Blanc", [(.05, 0), (.45, .3), (.25, .7), (.28, .85), (.05, 1.0)], 6, x * 1.12, y * 1.12, 36.5)
    with m.cote(b, "S"):
        C.lanterne(m, 4.8, 0, 9.0), C.jarre(m, -7.4, -1.2, 0, .9, "Terre", True), C.sable(m, 7.6, -.3, 2.4, .9)


@maison("cantelame_maison_arcade", "Trois arcs sur rue et galerie couverte, boutique fermée de volets au fond, chambre au-dessus, pavillon de toit.")
def arcade(m):
    b = (-17, 17, -5.5, 11.5)
    C.bloc(m, b, 0, 12.6, dict(S=[porte_("Accent", 0), ("f", -10.5, 3.6, 5.6, 5.6, dict(volets="Accent")), ("f", 10.5, 3.6, 5.6, 5.6, dict(volets="Accent"))], N=fen((-8, 8), 5.0)), briques=.02, toit=False)
    with m.a(0, -11.5):
        C.mur_perce(m, 17, 0, 14.0, 1.5, [("a", x, 0, 9.0, 12.4, dict(fl=3.4)) for x in (-11.2, 0, 11.2)], col=True, briques=.04, assise=False)
    for x in (-17, 15.5):
        m.bx("Wall", x, -10.0, -3, 1.5, 4.5, 17.0, g=.02), m.col((x + .75, -7.75, 5.5), (1.5, 4.5, 17))
    m.bx("StoneD", -17, -11.4, 13.2, 34, 22.6, .9), m.col((0, -.1, 13.65), (34, 22.8, .9))
    m.bx("StoneB", -16.5, -11.4, -.6, 33, 6.0, .75)
    haut = (-17, 17, -11.5, 11.5)
    C.bloc(m, haut, 14.0, 24.0, dict(S=fen((-11.2, -3.6, 3.6, 11.2), 16.6, 2.6, 4.6, volets="Accent"), E=fen((0,), 16.6), O=fen((0,), 16.6), N=fen((-8, 8), 16.6)), cle="Rose", briques=.03, assise=False)
    toit_terrasse(m, haut, 24.0, "Rose", faience=True)
    pav = (4, 15, -1, 10)
    C.bloc(m, pav, 24.0, 29.0, dict(S=fen((0,), 25.0, 3.0, 3.0)), briques=.02, assise=False)
    C.coupole(m, 9.5, 4.5, 29.0, 3.4, 1.6, tambour=.3, pointe=False, n=12)
    C.voile(m, [(-15, -9, 27.6), (-2, -9, 27.6), (-2, 6, 28.4), (-15, 6, 28.4)], "AccentB", "Cloth", 6)
    for x, y in ((-15, -9), (-2, -9), (-2, 6), (-15, 6)):
        m.poutre("Wood", (x, y, 24.4), (x, y, 28.6), .28)
    for x, c in ((-13.4, "Lentille"), (-9.0, "Safran"), (9.0, "Datte"), (13.4, "Indigo")):
        C.jarre(m, x, -7.0, .15, .8, "Terre", True), m.tour(c, [(.45, 0), (.04, .6)], 8, x, -7.0, 2.3)
    for x in (-5.6, 5.6):
        m.cyl("Cuivre", (x, -10.7, 9.4), (x, -10.7, 11.0), .07, n=4), m.tour("Glow", [(.15, 0), (.6, .5), (.4, 1.0), (.1, 1.1)], 8, x, -10.7, 8.3)


@maison("cantelame_maison_badgir", "Tour à vent à quatre bouches à lames, chambre fraîche basse dessous, poutres saillantes.")
def badgir(m):
    b = (-12.5, 12.5, -12.5, 12.5)
    C.bloc(m, b, 0, 11.8, dict(S=[porte_()], E=fen((-5, 5), 5.0, 1.4, 3.0), O=fen((-5, 5), 5.0, 1.4, 3.0), N=fen((0,), 5.0)), briques=.06)
    toit_terrasse(m, b, 11.8)
    c = (-5, 5, -1, 9)
    C.bloc(m, c, 12.2, 34.0, {}, cle="Ocre", briques=.04, assise=False, angles=False)
    for z in (19.0, 27.0, 34.0):
        C.corniche(m, c, z, z == 34.0, .45)
    for x in (-5, 5):
        for y in (-1, 9):
            m.bx("Ocre", x - .7, y - .7, 34.4, 1.4, 1.4, 10.0, g=.03)
    m.bx("Noir", -3.2, .8, 34.4, 6.4, 6.4, 10.0)
    for cote in "SENO":
        with m.cote(c, cote) as d:
            m.bx("StoneB", -d, -.3, 34.4, 2 * d, .9, .6)
            for i in range(5):
                x = -3.3 + i * 1.65
                m.bx("WoodB", x - .18, .1, 35.0, .36, 1.4, 8.6)
            m.arc(-4.4, 4.4, 42.2, 1.0, cle="StoneB", mur="Ocre", fleche=1.6, ep=.6, s=.2, n=7)
            for z in (17.0, 24.0, 30.5):
                for x in (-2.6, 2.6):
                    m.cyl("Wood", (x, .4, z), (x, -1.6, z - .1), .26, .2, 5)
    m.bx("Ocre", -5.6, -1.6, 44.4, 11.2, 11.2, 1.0), m.tour("StoneB", [(6.0, 45.3), (3.0, 46.8), (.2, 47.6)], 4, 0, 4, 0)
    with m.cote(b, "S"):
        C.lanterne(m, 4.8, 0, 9.0), C.jarre(m, -8.5, -.8, 0, .7, "Turq", True), C.sable(m, 9.0, -.2, 2.4, 1.0)
    C.claie(m, -7.0, -7.0, 11.8), C.tapis(m, 6.0, -6.0, 11.85, 5, 4)


def polygone(m, pts, z0, z1, ouv, cle="Wall", t=1.2, briques=.05):
    """Murs d'un volume fermé à contour quelconque (sens direct), dalle de toit ; ouv = {indice de côté: ouvertures}."""
    n = len(pts)
    for i in range(n):
        p, q = Vector((*pts[i], 0)), Vector((*pts[(i + 1) % n], 0))
        v = q - p
        with m.a((p.x + q.x) / 2, (p.y + q.y) / 2, 0, math.degrees(math.atan2(v.y, v.x))):
            C.mur_perce(m, v.length / 2 + .1, z0, z1, t, ouv.get(i, ()), cle, "WallB", False, briques, False)
            m.bx("StoneB", -v.length / 2 - .2, -.3, z1, v.length + .4, t + .2, .45)
            m.bx(cle, -v.length / 2 - .1, 0, z1 + .4, v.length + .2, .8, 1.4, g=.02)
            m.biseau("StoneB", (0, .4, z1 + 1.9), (v.length + .2, 1.1, .3), .08)
    m.toile("StoneD", [(x * .97, y * .97, z1 - .25) for x, y in pts], [tuple(range(n))], .4)
    if z0 == 0:
        m.toile("StoneD", [(x, y, -1.5) for x, y in pts], [tuple(range(n))], 3.0)


@maison("cantelame_maison_angle", "Maison de carrefour au coin arrondi, usé au passage des chameaux, chasse-roues, tourelle de coin.")
def angle(m):
    R, k = 12.0, 7
    arc_ = [(-1 + R * math.cos(math.radians(180 + 90 * i / k)), -1 + R * math.sin(math.radians(180 + 90 * i / k))) for i in range(k + 1)]
    pts = arc_ + [(13, -13), (13, 13), (-13, 13)]
    ouv = {7: [porte_("Accent", -7.0)] + fen((3.0,), 4.5), 8: fen((-6, 4), 5.0), 10: fen((0,), 5.0)}
    ouv[2], ouv[4] = [("f", 0, 6.5, 1.5, 2.6, {})], [("f", 0, 6.5, 1.5, 2.6, {})]
    polygone(m, pts, 0, 14.0, ouv)
    haut = [(x * .86 + .4, y * .86 + .4) for x, y in pts]
    polygone(m, haut, 14.0, 23.0, {i: [("f", 0, 16.4, 1.5 if i < 7 else 2.6, 4.0, {})] for i in (1, 3, 5, 7, 8)}, "Rose", briques=.02)
    m.col((5, 0, 11.5), (16, 26, 29)), m.col((-8, 4, 11.5), (10, 17, 29)), m.col((-6.4, -6.4, 11.5), (9, 9, 29))
    for i in range(k + 1):                                   # pierre usée et chasse-roues le long de l'arrondi
        x, y = arc_[i]
        a = math.radians(180 + 90 * i / k)
        m.tour("StoneC", [(.75, -.5), (.6, 1.3), (.35, 1.8), (.05, 1.95)], 8, x + .5 * math.cos(a), y + .5 * math.sin(a))
        if i < k:
            u, v = arc_[i], arc_[i + 1]
            m.poutre("Charbon", (u[0] * 1.012, u[1] * 1.012, 5.2), (v[0] * 1.012, v[1] * 1.012, 5.2 + .2 * (i % 2)), .25, .9)
    C.coupole(m, -5.6, -5.6, 23.4, 3.2, 2.4, tambour=1.2, n=12)
    C.rondins(m, (-13, 13, -13, 13), 12.6, "EN", 5.0)
    C.lanterne(m, 9.6, -13.0, 9.0), C.jarre(m, 11.6, -14.0, 0, .9, "Terre", True), C.sable(m, -1.0, -13.4, 2.6, .9)


@maison("cantelame_maison_ecrasee", "Maison à moitié sous le sable : on entre par l'ancienne fenêtre du haut, rampe de sable, toit affaissé.")
def ecrasee(m):
    b = (-12.5, 12.5, -7.0, 11.0)
    C.bloc(m, b, 0, 15.6, dict(S=[("p", 2.0, 3.6, 6.6, 9.4, dict(cle="Accent"))] + fen((-7.0,), 8.0, 2.8, 3.6, volets="Accent"), E=fen((0,), 9.0), O=fen((2,), 10.0)), briques=.1)
    C.corniche(m, b, 15.6, False)
    C.parapet(m, b, 16.0, 1.6, trous=[("S", -12.5, -5.0), ("O", -3, 9)], merlons=False)
    m.bx("StoneD", -12.45, -6.95, 15.4, 8.0, 1.0, .65), m.bx("StoneD", -12.45, -1.6, 15.4, 1.0, 12.4, .65)     # arase là où le muret manque
    with m.cote(b, "S"):
        for s in (-1, 1):                                    # les volets de l'ancienne fenêtre
            for i in range(3):
                m.bx("Accent", 2.0 + s * (3.6 + i * .8) - .38, -.5, 4.4, .74, .22, 8.0 - .3 * i)
        m.arc(-9.5, -2.5, .6, 1.0, cle="StoneB", mur="Wall", fleche=2.4, ep=.7, s=.25, n=9)     # ancienne porte engloutie
        C.lanterne(m, 8.0, 0, 11.5)
    # rampe de sable jusqu'au seuil
    y0, y1 = -14.0, -7.0
    m.hexa("Sable", [(-2.4, y0, -2), (6.4, y0, -2), (5.8, y1, -2), (-1.8, y1, -2)], [(-2.4, y0, 0), (6.4, y0, 0), (5.8, y1, 3.5), (-1.8, y1, 3.5)])
    m.col_rampe((2.0, y0, 0), (2.0, y1, 3.55), 8.0, .7)
    for x, y, rx, ry, h in ((-12.0, -5.0, 4.0, 7.0, 7.5), (-10.0, 9.0, 6.0, 4.5, 8.5), (3.0, 11.0, 9.0, 2.8, 6.0), (12.5, 6.0, 3.5, 6.0, 4.0), (-7.0, -7.4, 5.0, 2.8, 2.8), (11.0, -7.4, 4.2, 2.4, 2.0)):
        with m.a(x, y, 0, 0, Matrix.Diagonal((1, ry / rx, 1, 1))):
            m.tour("Sable", [(rx, -1), (rx * .8, h * .4), (rx * .45, h * .8), (.05, h)], 14, module=lambda a, t, q: 1 + .12 * math.sin(a * 3 + 1))
        m.col((x, y, h * .3), (rx, ry, h * .6))
    m.bx("Wall", -8, 2, 15.6, 6.0, 5.0, 2.2, g=.05), m.poutre("Wood", (-11, -5, 16.4), (-3, 3, 17.4), .5)
    C.jarre(m, 8.0, 4.0, 15.6, 1.0), C.jarre(m, -1.0, -10.6, 1.0, .8)


@maison("cantelame_maison_marchand", "Maison de marchand : grand portail de cèdre sous un cadre haut, cour pavée de verre, deux étages de galeries, tourelle.")
def marchand(m):
    S_, N_, E_, O_ = (-16, 16, -14.5, -7), (-16, 16, 8, 15), (9, 16, -7, 8), (-16, -9, -7, 8)
    C.bloc(m, S_, 0, 22.0, dict(S=[("p", 0, 0, 8.0, 12.6, dict(cle="Wood"))] + fen((-11.5, 11.5), 4.5, 2.2, 3.6) + fen((-11.5, 11.5), 17.0, 2.4, 3.6), E=fen((0,), 12.0), O=fen((0,), 12.0)), briques=.02)
    C.bloc(m, N_, 0, 25.0, dict(S=fen((-5, 5), 14.0) + fen((-5, 5), 20.0), N=fen((0,), 14.0)), cle="Rose", briques=.02)
    C.bloc(m, E_, 0, 19.0, dict(E=fen((0,), 12.0), O=fen((-3, 3), 12.0)), briques=.02, sauf="SN", angles=False)
    C.bloc(m, O_, 0, 19.0, dict(O=fen((0,), 12.0), E=fen((-3, 3), 12.0)), briques=.02, sauf="SN", angles=False)
    for b, z, c in ((S_, 22.0, "SENO"), (N_, 25.0, "SENO"), (E_, 19.0, "EO"), (O_, 19.0, "EO")):
        C.corniche(m, b, z, True, cotes=c)
        C.parapet(m, b, z + .4, 1.3, merlons=False, trous=[(k, -99, 99) for k in "SENO" if k not in c])
    with m.a(0, -14.5):                                      # le grand cadre du portail
        for s in (-1, 1):
            m.bx("WallB", s * 6.6 - 1.4, -.9, -3, 2.8, 1.1, 30.0, g=.03)
        m.bx("WallB", -8.0, -.9, 22.4, 16, 1.1, 4.6), m.bx("StoneB", -8.3, -1.2, 27.0, 16.6, 1.6, .6)
        m.arc(-5.2, 5.2, 16.4, .9, cle="Turq", mur="WallB", fleche=4.6, ep=.8, s=.2, n=11)
        for i in range(9):
            x = -4.4 + i * 1.1
            m.plaque("Bleu" if i % 2 else "Turq", [(x - .5, 24.6), (x, 23.6), (x + .5, 24.6), (x, 25.6)], .2, Matrix.Translation((0, -1.0, 0)))
        C.lanterne(m, -6.6, -.9, 9.6, .7), C.lanterne(m, 6.6, -.9, 9.6, .7)
    for z in (9.0, 16.0):                                    # galeries sur la cour
        for a, b_ in (((-9, -7), (9, -7)), ((9, 8), (-9, 8))):
            y = a[1] + (1.6 if a[1] < 0 else -1.6)
            m.bx("WoodB", -9, min(a[1], y), z, 18, 1.6, .35)
            m.poutre("WoodB", (-9, y, z + 2.8), (9, y, z + 2.8), .3)
            for i in range(7):
                m.poutre("Wood", (-9 + i * 3.0, y, z), (-9 + i * 3.0, y, z + 2.8), .2)
    m.bx("StoneD", -9, -7, -3, 18, 15, 3.1)
    for i in range(0 if m.lod else 30):
        m.bx("Turq" if (i + i // 6) % 2 else "Bleu", -8.8 + (i % 6) * 2.95, -6.8 + (i // 6) * 2.95, .1, 2.8, 2.8, .08)
    T_ = (9, 15, 9, 14)
    C.bloc(m, T_, 25.0, 31.0, dict(S=fen((0,), 26.5, 2.2, 3.0), E=fen((0,), 26.5, 2.2, 3.0)), briques=.02, assise=False)
    C.coupole(m, 12, 11.5, 31.0, 2.8, 2.4, "Turq", "Bleu", tambour=.4, n=12)
    for x in (-11, 11):
        C.jarre(m, x, -15.4, 0, .5, "Turq", True)


# ================================================================================================ lieux
@lieu("comptoir_de_l_eau", "Comptoir d'un négociant d'eau : façade étroite et riche, balance à eau, outres scellées de cire. On y entre.", visitable=True,
      interieur="comptoir_de_l_eau_interieur.glb")
def comptoir(m):
    b = (-11.5, 11.5, -13.5, 14.0)
    C.bloc(m, b, 0, 15.0, dict(S=[("p", 0, 0, 6.6, 11.3, dict(cle="Accent"))] + fen((-7.6, 7.6), 4.0, 2.4, 5.6), E=fen((-5, 6), 6.0), O=fen((6,), 6.0)), creux=True, briques=.06)
    C.corniche(m, b, 15.0, True)
    haut = (-11.5, 11.5, -13.5, 14.0)
    C.bloc(m, haut, 15.4, 27.0, dict(S=fen((-6.6, 0, 6.6), 18.6, 3.0, 5.6, volets="Accent"), E=fen((-6, 6), 19.0), O=fen((-6, 6), 19.0)), cle="Rose", briques=.04, assise=False, toit=True)
    C.corniche(m, haut, 27.0, True)
    C.parapet(m, haut, 27.4, 1.6, merlons=True, cle="Rose")
    C.coupole(m, 0, 1.0, 27.2, 5.4, 3.8, "Turq", "Bleu", tambour=1.4, n=18, pointe=False)
    m.tour("Or", [(.5, 0), (.9, .8), (.2, 1.6), (.02, 2.4)], 10, 0, 1.0, 33.0)
    with m.cote(b, "S"):
        C.auvent_raye(m, -4.6, 4.6, 14.2, 2.6, 1.0, "Indigo", "Cloth", 7)
        for x in (-4.6, 4.6):
            C.lanterne(m, x, 0, 9.6, .8)
        for i in range(17):
            x = -10.4 + i * 1.3
            m.plaque("Or" if i % 2 else "Turq", [(x - .45, 16.6), (x, 16.0), (x + .45, 16.6), (x, 17.2)], .2, Matrix.Translation((0, -.18, 0)))
    # balance à eau, à gauche ; râtelier d'outres scellées, à droite
    x = -16.5
    m.poutre("Wood", (x, -9.0, -1), (x, -9.0, 11.0), .7), m.col((x, -9.0, 5), (.9, .9, 10))
    m.poutre("WoodB", (x, -13.0, 10.6), (x, -5.0, 11.4), .45)
    for y, z in ((-12.8, 4.6), (-5.2, 6.4)):
        for dx, dy in ((-1.3, 0), (1.3, 0), (0, 1.3)):
            m.cyl("Cuivre", (x + dx, y + dy, z + .7), (x, y, 10.6 + (y + 13) * .1), .05, n=4)
        m.tour("Cuivre", [(.3, 0), (1.6, .5), (1.75, 1.0), (1.5, 1.0), (.05, .5)], 12, x, y, z)
        m.tour("Turq", [(1.45, .8), (.05, .85)], 12, x, y, z)
    m.bx("StoneB", -18.6, -11.4, -.4, 4.2, 4.6, .6)
    for y in (-10, -3):
        m.poutre("Wood", (16.4, y, -1), (16.4, y, 8.6), .45)
    m.poutre("WoodB", (16.4, -10.4, 8.4), (16.4, -2.6, 8.4), .4), m.col((16.4, -6.5, 4), (1.6, 7.6, 8))
    for i in range(4):
        outre(m, 16.4, -9.0 + i * 1.8, 4.0, 8.4, 1.3, True)
        outre(m, 17.4, -8.4 + i * 1.8, .1, 2.4, 1.2, True)
    C.sable(m, 12.0, 14.0, 3.0, 1.2), C.jarre(m, -13.4, 8.0, 0, 1.2, "Terre", True)
    m.point("devant", 0, -17, 0)


@C.modele("comptoir_de_l_eau_interieur", "maison_interieur", "Intérieur, même origine que comptoir_de_l_eau.", C.INTERIEUR, (), MODELES, visitable=True, groupe="comptoir_de_l_eau")
def comptoir_int(m):
    x0, x1, y0, y1 = -10.3, 10.3, -12.3, 12.8
    m.plafond(x0, x1, y0, y1, 14.3, 3.6, .5, "X")
    m.bx("Stone", x0, y0, -.3, x1 - x0, y1 - y0, .6), m.col((0, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, .6))
    for i in range(6):
        for j in range(8):
            m.bx("StoneB" if (i + j) % 2 else "StoneD", x0 + i * 3.43 + .08, y0 + j * 3.13 + .08, .26, 3.27, 2.97, .08)
    m.bx("Wood", -5.5, 2.0, .3, 11, 2.0, 3.0), m.bx("WoodB", -5.8, 1.7, 3.3, 11.6, 2.6, .35), m.col((0, 3, 1.9), (11.4, 2.4, 3.2))
    for x in (-3.6, 0, 3.6):
        m.plaque("Turq", [(x - .8, 1.8), (x, .8), (x + .8, 1.8), (x, 2.8)], .14, Matrix.Translation((0, 1.9, 0)))
    m.poutre("Cuivre", (-3.0, 3.0, 3.6), (-3.0, 3.0, 6.4), .18), m.poutre("Cuivre", (-4.8, 3.0, 6.2), (-1.2, 3.0, 6.4), .14)
    for x, z in ((-4.8, 4.4), (-1.2, 4.8)):
        m.cyl("Cuivre", (x, 3.0, z + .3), (x, 3.0, 6.3), .05, n=4), m.tour("Cuivre", [(.2, 0), (.8, .3), (.75, .4), (.05, .3)], 10, x, 3.0, z)
    for i in range(3):
        m.bx("Papier", 1.2 + i * 1.2, 2.4, 3.65, .9, 1.3, .12 + .06 * i)
    for z in (1.0, 4.4, 7.8):
        m.bx("WoodB", -9.8, 11.0, z, 19.6, 1.7, .3)
        for i in range(10):
            outre(m, -8.8 + i * 1.95, 11.8, z + .3, z + 2.9, 1.1, True)
    for x in (-9.9, -3.3, 3.3, 9.9):
        m.bx("Wood", x - .2, 11.0, .3, .4, 1.7, 10.4)
    m.col((0, 11.85, 5.5), (20.2, 1.8, 11))
    for x, y, e in ((-8.4, -9.6, 1.3), (8.4, -9.6, 1.3), (-8.6, -5.0, 1.0), (8.6, 7.0, 1.4), (-8.6, 7.0, 1.4)):
        C.jarre(m, x, y, .3, e, "Terre", True), m.tour("Rouge", [(.4 * e, 0), (.42 * e, .25), (.05, .3)], 8, x, y, .3 + 2.65 * e)
    C.tapis(m, 0, -5.0, .34, 8, 7), C.coussin(m, 7.6, -.5, .34), C.coussin(m, -7.6, -.5, .34, "AccentB")
    for x, y in ((-5.0, -4.0), (5.0, -4.0), (0, 6.5)):
        D.lampe(m, x, y, 10.6, 3.6, 1.0, 24, 1.3)
    m.point("negociant", 0, 6.5, .3), m.point("client", 0, -4.0, .3)


@lieu("maison_des_ombres", "Maison de soins où il fait toujours nuit : pierre sombre, fentes seules, porche profond à rideaux, coupoles aveugles, toiles d'ombre.")
def ombres(m):
    b = (-18, 18, -12.0, 17.0)
    fente = lambda xs, z: [("f", x, z, .9, 3.2, {}) for x in xs]
    C.bloc(m, b, 0, 17.0, dict(S=[("p", 0, 0, 6.6, 11.3, dict(cle="AccentC"))] + fente((-12, 12), 9.0), E=fente((-7, 7), 9.0), O=fente((-7, 7), 9.0), N=fente((0,), 9.0)), cle="Ocre", briques=.12)
    toit_terrasse(m, b, 17.0, "Ocre", h=2.2)
    for x, y, r, h in ((0, 5.0, 8.0, 7.0), (-11.5, 2.0, 4.6, 4.2), (11.5, 2.0, 4.6, 4.2)):
        C.coupole(m, x, y, 17.2, r, h, "Indigo", "Violet", tambour=1.8, n=16)
    with m.a(0, -12.0):                                      # porche profond
        for s in (-1, 1):
            m.bx("Ocre", s * 6.4 - 1.6, -5.6, -3, 3.2, 5.8, 17.0, g=.04), m.col((s * 6.4, -2.7, 5.5), (3.2, 5.8, 17))
        m.bx("Ocre", -8.2, -5.8, 14.0, 16.4, 6.0, 2.4), m.col((0, -2.8, 15.2), (16.4, 6.0, 2.4))
        m.bx("StoneC", -8.5, -6.2, 16.3, 17, 6.6, .6)
        with m.a(0, -5.6):
            m.arc(-4.8, 4.8, 10.4, 1.0, cle="StoneC", mur="Ocre", fleche=3.6, ep=.9, s=.3, n=11)
        for s in (-1, 1):
            C.rideau(m, s * 4.4 - .9, s * 4.4 + .9, .2, 11.0, -4.6, "Indigo")
        m.cyl("Cuivre", (0, -2.5, 12.6), (0, -2.5, 14.0), .07, n=4), m.tour("Glow", [(.12, 0), (.45, .4), (.3, .8), (.1, .9)], 8, 0, -2.5, 11.8)
        m.lumiere(0, -2.5, 11.6, 14, .6)
    for s in (-1, 1):
        C.voile(m, [(s * 8.2, -18.0, 11.0), (s * 21.0, -18.0, 10.4), (s * 18.2, -12.0, 14.6), (s * 8.2, -12.0, 14.6)] if s > 0 else
                [(-21.0, -18.0, 10.4), (-8.2, -18.0, 11.0), (-8.2, -12.0, 14.6), (-18.2, -12.0, 14.6)], "Indigo", "Violet", 6)
        m.poutre("Wood", (s * 20.6, -17.7, -1), (s * 20.6, -17.7, 10.6), .4)
        m.biseau("StoneB", (s * 13.5, -14.2, 1.4), (6.0, 1.8, .5), .1), m.col((s * 13.5, -14.2, .8), (6, 1.8, 1.6))
        for dx in (-2.4, 2.4):
            m.bx("StoneC", s * 13.5 + dx - .4, -14.8, -.5, .8, 1.2, 1.8)
        C.jarre(m, s * 18.6, -13.4, 0, 1.2, "Terre", True)
    m.bx("Turq", -10.6, -16.0, 0, 2.4, 2.4, 1.0), m.bx("StoneB", -11.0, -16.4, -.5, 3.2, 3.2, 1.2), m.col((-9.4, -14.8, .5), (3.2, 3.2, 1.4))
    m.point("devant", 0, -20, 0)


@lieu("porte_des_dunes", "Porte de la ville à moitié ensablée : deux tours, arc, un battant de cèdre coincé ouvert, l'autre couché sous la dune.", marchable=True)
def dunes(m):
    for s in (-1, 1):
        b = (8.0, 18.5, -9.0, 9.0) if s > 0 else (-18.5, -8.0, -9.0, 9.0)
        C.bloc(m, b, 0, 26.0 if s < 0 else 31.0, dict(S=[("f", 0, 14.0, 1.2, 3.6, {}), ("f", 0, 21.0, 2.4, 3.6, {})], N=[("f", 0, 16.0, 1.8, 3.6, {})]), briques=.1)
        z = 26.0 if s < 0 else 31.0
        C.corniche(m, b, z, True)
        C.parapet(m, b, z + .4, 2.0, merlons=True, trous=[("E", -2, 6)] if s < 0 else [])
        C.rondins(m, b, 23.5, "SN", 4.0)
    C.coupole(m, 13.25, 0, 31.2, 4.2, 3.0, tambour=1.0, n=14)
    for y, rz in ((-7.0, 0), (7.0, 180)):
        with m.a(0, y, 0, rz):
            m.arc(-8.0, 8.0, 14.0, 2.0, cle="StoneB", mur="Wall", fleche=5.6, ep=1.4, s=.4, n=13)
            m.bx("Wall", -8.0, 0, 19.6, 16, 2.0, 3.0)
    m.bx("Wall", -8.0, -5.2, 19.0, 16, 10.4, 3.6), m.col((0, 0, 21.3), (16, 14, 3.2))
    m.bx("StoneB", -8.2, -7.6, 22.6, 16.4, 15.2, .6)
    for i in range(6):
        m.bx("Wall", -7.8 + i * 2.9, -7.5, 23.2, 1.5, 1.1, 1.8), m.bx("Wall", -7.8 + i * 2.9, 6.4, 23.2, 1.5, 1.1, 1.8)
    with m.a(7.6, -6.4, 0, -100):                            # le battant coincé ouvert
        for i in range(8):
            m.bx("Wood" if i % 2 else "WoodB", i * .9, -.35, 1.0, .86, .7, 16.0 - .25 * i)
        for z in (3.0, 9.0, 14.0):
            m.bx("Cuivre", -.1, -.5, z, 7.3, 1.0, .5)
    m.col((7.0, -10.0, 8.5), (.9, 7.2, 17))
    with m.a(-10.0, -12.0, 1.0, 12, Matrix.Rotation(math.radians(9), 4, "X")):
        for i in range(7):
            m.bx("WoodB", -4 + i * .95, -1.6, 0, .9, 4.0, .6)
    for x, y, rx, ry, h in ((-15.0, -10.0, 6.5, 4.0, 9.0), (-15.0, 9.0, 7.0, 4.5, 11.0), (-9.5, 5.0, 4.0, 5.0, 2.4), (16.0, 10.0, 4.5, 3.0, 4.0)):
        with m.a(x, y, 0, 0, Matrix.Diagonal((1, ry / rx, 1, 1))):
            m.tour("Sable", [(rx, -1), (rx * .8, h * .4), (rx * .45, h * .8), (.05, h)], 14, module=lambda a, t, q: 1 + .12 * math.sin(a * 3 + 2))
        if h > 5:
            m.col((x, y, h * .3), (rx, ry, h * .6))
    for x in (-8.0, 8.0):
        C.lanterne(m, x * 1.25, -9.0, 10.0, 1.2)
    D.passage(m, "porte", 1.0, 0, .1, 0, 11.0, 14.0)
    m.point("garde", 3.0, -9.5, 0), m.point("dehors", 0, -16, 0), m.point("dedans", 0, 14, 0)


B.FERMES.update(r["nom"] for r in MODELES)
V = C.vue


def face(n, d, az, el, cz, foc=45, gens=()):
    a, e = math.radians(az), math.radians(el)
    return V([n], (d * math.sin(a) * math.cos(e), -d * math.cos(a) * math.cos(e), cz + d * math.sin(e)), (0, 0, cz), foc, gens)


CASES = [face("cantelame_maison_porteur", 66, 28, 18, 8, gens=((0, -13, 0),)),
         face("cantelame_maison_colombier", 98, -30, 14, 19, gens=((4, -13, 0),)),
         face("cantelame_maison_arcade", 92, 30, 17, 12, gens=((-5, -15, 0),)),
         face("cantelame_maison_badgir", 116, -30, 14, 21, gens=((5, -16, 0),)),
         face("cantelame_maison_angle", 92, -40, 24, 11, gens=((-12, -14, 0),)),
         face("cantelame_maison_ecrasee", 76, -24, 22, 6, gens=((8, -13, 0),)),
         face("cantelame_maison_marchand", 118, 28, 30, 13, gens=((4, -18, 0),)),
         face("comptoir_de_l_eau", 112, 24, 16, 14, gens=((5, -18, 0),)),
         V(["comptoir_de_l_eau", "comptoir_de_l_eau_interieur"], (-8, -11, 9.5), (3, 6, 4), 18, ((5, -2, .3),), .9),
         face("maison_des_ombres", 112, 30, 22, 10, gens=((3, -20, 0),)),
         face("porte_des_dunes", 110, -26, 14, 14, gens=((0, -12, 0),)),
         face("porte_des_dunes", 96, 30, 26, 13, gens=((-1, 10, 0),))]

if __name__ == "__main__":
    if "--planche" in ARGS:
        C.planche(CASES, os.path.join(C.RACINE, "art", "preview", "carte", "cantelame_lot4.png"), colonnes=4, lw=480, lh=420)
    else:
        C.produire(MODELES, ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
