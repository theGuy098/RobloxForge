"""Lot 3 : la Fête des Lueurs. Lanterne du ciel (portée, posée, éteinte, allumée), mât, guirlandes, étals, estrade, tables, puits, four."""
import math

from val_daube_village_maisons import dalles
from val_daube_village_outils import ALIAS_FETE, BARDEAU, LISSE, D, Matrix, lerp, penche

MODELES = []
# les lanternes gardent leur ruban (AccentB, recoloré selon le joueur) et leur papier (Papier, allumable) à part
LANTERNE = {k: v for k, v in ALIAS_FETE.items() if k not in ("AccentB", "Papier")}


def modele(nom, notes, teintes=None, alias=None, lod=True):
    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, notes=notes, teintes=dict(dict(LISSE, **(teintes or {})), _alias=alias or ALIAS_FETE), groupe=nom, lod=lod, lot="fete"))
        return fn
    return deco


# ------------------------------------------------------------------------------------------------- lanterne du ciel
def _lanterne(nom, allumee, posee, notes):
    @modele(nom, notes, dict(AccentB=(196, 70, 56)), dict(LANTERNE, Cire="Glow" if allumee else "Papier"))
    def f(m):
        if posee:
            # petit chevalet d'osier et de bois où attend la lanterne
            for i in range(3):
                a = math.tau * i / 3 + .5
                m.poutre("Wood", (1.15 * math.cos(a), 1.15 * math.sin(a), 0), (.42 * math.cos(a), .42 * math.sin(a), 1.75), .15, g=.01)
                b = a + math.tau / 3
                m.poutre("Wood", (.95 * math.cos(a), .95 * math.sin(a), .55), (.95 * math.cos(b), .95 * math.sin(b), .55), .09)
            m.anneau("Paille", (0, 0, 1.78), .56, .1, 16, 5), m.anneau("Paille", (0, 0, 1.66), .5, .07, 16, 4)
            with m.a(0, 0, 1.42):
                m.lanterne_ciel(allumee, pose=True)
            m.point("lanterne", 0, 0, 1.42)
        else:
            m.lanterne_ciel(allumee)
            m.point("prise", 0, -.45, .42)
    return f


_lanterne("lanterne_portee_eteinte", False, False, "Lanterne du ciel tenue à deux mains, éteinte ; couture d'étain, ruban au nom (`AccentB` : couleur selon le choix du joueur). Suspendu : origine sous la coupelle.")
_lanterne("lanterne_portee_allumee", True, False, "La même, allumée ; c'est aussi celle qui monte au ciel (LOD1 pour les centaines d'autres). Suspendu : origine sous la coupelle.")
_lanterne("lanterne_posee_eteinte", False, True, "Lanterne du ciel posée sur son chevalet, éteinte.")
_lanterne("lanterne_posee_allumee", True, True, "Lanterne du ciel posée sur son chevalet, allumée.")


def fanion(m, p, q, cles, creux, n, lg=1.3):
    """Corde tendue de p à q, fanions triangulaires alternés. Rend la fonction de la corde."""
    def c(t):
        return (lerp(p[0], q[0], t), lerp(p[1], q[1], t), lerp(p[2], q[2], t) - creux * 4 * t * (1 - t))
    m.tube("Paille", [c(i / 14) for i in range(15)], .07, 4)
    d = math.dist(p[:2], q[:2]) or 1
    ux, uy = (q[0] - p[0]) / d, (q[1] - p[1]) / d
    for i in range(n if not m.lod else n // 2):
        k = (i + .5) / (n if not m.lod else n // 2)
        x, y, z = c(k)
        w, s = .52, m.u(-.25, .25)
        A = [(x - ux * w, y - uy * w, z), (x, y, z - .03), (x + ux * w, y + uy * w, z), (x - uy * s, y + ux * s, z - lg)]
        m.ajoute(cles[i % len(cles)], A, ((0, 3, 1), (1, 3, 2), (1, 3, 0), (2, 3, 1)))
    return c


def guirlande(m, L, n, creux):
    for s in (-1, 1):
        m.tour("Trim", [(.05, -.1), (.22, 0), (.05, .1)], 8, s * L / 2)
        m.tube("Trim", [(s * L / 2, 0, .1), (s * (L / 2 + .25), 0, .3), (s * (L / 2 + .5), 0, .1)], .06, 5)
        m.point("attache_" + ("ouest" if s < 0 else "est"), s * L / 2, 0, 0)
    c = fanion(m, (-L / 2, 0, 0), (L / 2, 0, 0), ("AccentB", "Cloth", "Accent"), creux, int(L / 1.6))
    for i in range(n):
        t = (i + .5) / n
        x, y, z = c(t)
        lg = m.u(.5, 1.4)
        m.poutre("Paille", (x, y, z), (x, y, z - lg), .05)
        e = m.u(.72, 1.0)
        with m.a(x, y, z - lg - 2.34 * e, m.u(0, 360)):
            m.lanterne_ciel(True, ("AccentB", "Accent", "Cloth")[i % 3], e, simple=n > 5 and i % 2 == 1)


for _nom, _L, _n, _c in (("guirlande_24", 24, 4, 2.2), ("guirlande_40", 40, 6, 3.8)):
    @modele(_nom, f"Guirlande de {_L} studs entre deux façades, suspendue : origine au milieu, à hauteur des attaches (crochets à x = ±{_L // 2}).", dict(Accent=((84, 122, 116), "Fabric", "tapis")))
    def _g(m, L=_L, n=_n, c=_c):
        guirlande(m, L, n, c)


@modele("mat_lanternes", "Grand mât de la fête : fût peint en spirale, roue de lanternes, rubans, couronne de feuilles, banc rond de pierre.",
        dict(Accent=((84, 122, 116), "Fabric", "tapis"), Foliage=((96, 126, 62), "SmoothPlastic", None)), dict(ALIAS_FETE, Paille="Wood"))
def mat(m):
    m.tour("Stone", [(4.4, 0), (4.3, 1.5), (4.45, 1.55)], 16, module=lambda a, t, z: 1 + .02 * math.sin(a * 7)), m.tour("StoneB", [(4.7, 1.5), (4.8, 1.7), (4.7, 2.0), (2.6, 2.05)], 20)
    m.tour("Stone", [(2.6, 2), (2.3, 3.4), (1.2, 3.9)], 12), m.col((0, 0, 1), (8.8, 8.8, 2)), m.col((0, 0, 15), (2, 2, 30))
    H = 34
    m.tour("Wood", [(.85, 3), (.7, 16), (.55, H), (.3, H + .8)], 12)
    m.tube("AccentB", [((.88 - .009 * z) * math.cos(z * .55), (.88 - .009 * z) * math.sin(z * .55), z) for z in [4 + i * .6 for i in range(48)]], .16, 4)
    for z, r in ((13.4, .85), (24.5, .75)):
        m.tour("Trim", [(r, z), (r + .12, z + .3), (r, z + .6)], 12)
    for z, R, n in ((27.5, 7.2, 10), (18.5, 4.8, 6)):
        m.anneau("Wood", (0, 0, z), R, .28, 24, 6), m.anneau("Paille", (0, 0, z + .1), R + .22, .09, 24, 4)
        for i in range(n):
            a = math.tau * i / n
            c, s = math.cos(a), math.sin(a)
            m.poutre("Wood", (0, 0, z), (R * c, R * s, z), .3, .36), m.poutre("Paille", (R * c, R * s, z), (.6 * c, .6 * s, z + 4.6), .07)
            L = m.u(.8, 1.9)
            m.poutre("Paille", (R * c, R * s, z), (R * c, R * s, z - L), .06)
            with m.a(R * c, R * s, z - L - 2.75, m.u(0, 360)):
                m.lanterne_ciel(True, ("AccentB", "Accent", "Cloth")[i % 3], 1.15, simple=i % 2 == 1)
        for _ in range(90 if not m.lod else 16):
            a = m.u(0, math.tau)
            m.feuille("Foliage", (R * math.cos(a), R * math.sin(a), z), (m.u(-1, 1), m.u(-1, 1), m.u(-.7, .7)), (0, 0, 1), m.u(.7, 1.1), .42)
    m.touffe("Foliage", (0, 0, H - .2), 1.7, 60, 1.1, .7)
    for i in range(10):
        a = math.tau * i / 10
        m.fleur((1.5 * math.cos(a), 1.5 * math.sin(a), H + .7), .32)
    with m.a(0, 0, H + .6):
        m.lanterne_ciel(True, "AccentB", 2.0)
    for i in range(8):        # longs rubans qui flottent
        a = math.tau * (i + .5) / 8
        P = []
        for k in range(9):
            t = k / 8
            r = 1 + 8.6 * t ** 1.3
            b = a + .5 * math.sin(t * 5 + i) * t
            P.append((r * math.cos(b), r * math.sin(b), H - 1 - (H - 7) * t + 1.2 * math.sin(t * 8 + i) * t))
        A = [q for p in P for q in ((p[0], p[1], p[2] + .24), (p[0], p[1], p[2] - .24))]
        F = [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(8)]
        k_ = ("AccentB", "Cloth", "Accent")[i % 3]
        m.toile(k_, A, F)
    for i in range(5):      # lanternes déposées au pied
        a = math.tau * i / 5 + .3
        with m.a(3.5 * math.cos(a), 3.5 * math.sin(a), 2.03, i * 70):
            m.lanterne_ciel(i % 2 == 0, "AccentB", .85, pose=True)
    m.point("banc_rond", 0, -6, 0)


# ------------------------------------------------------------------------------------------------- étals
def etal_base(m, w=9, d=4.6, h=10, toile=("AccentB", "Cloth"), bois="WoodB"):
    """Charpente d'étal : comptoir de planches, quatre poteaux, toile rayée qui pend en festons."""
    for sx in (-1, 1):
        m.poutre("Wood", (sx * w / 2, -d / 2, 0), (sx * w / 2, -d / 2, h - 1.8), .4, g=.03, col=True), m.poutre("Wood", (sx * w / 2, d / 2, 0), (sx * w / 2, d / 2, h), .4, g=.03, col=True)
        m.poutre("Wood", (sx * w / 2, -d / 2 - .9, h - 2.3), (sx * w / 2, d / 2 + .4, h + .2), .3, .34, col=True)
        m.poutre("Wood", (sx * w / 2, -d / 2, h - 3.6), (sx * (w / 2 - 1.6), -d / 2, h - 2), .26)
    for y, z in ((-d / 2, h - 1.8), (d / 2, h)):
        m.poutre("Wood", (-w / 2 - .4, y, z), (w / 2 + .4, y, z), .34, .4, col=True)
    for i in range(4):
        m.bc(bois, m.u(-.06, .06), -d / 2 + .2 + i * .72, 3.35, w + .5, .69, .24, g=.02)
    for i in range(int(w / .82)):
        m.bc(bois, -w / 2 + .5 + i * .82, -d / 2 - .06, 1.75, .76, .18, 2.9 + m.u(-.12, .05), g=.02)
    n, k = int(w / .85), 6
    lx = (w + 1.6) / n
    for i in range(n):
        x0 = -(w + 1.6) / 2 + i * lx
        P = []
        for j in range(k + 1):
            t = j / k
            y, z = lerp(d / 2 + .5, -d / 2 - 1.7, t), lerp(h + .45, h - 2.5, t) - .35 * math.sin(math.pi * t)
            P += [(x0, y, z), (x0 + lx, y, z)]
        P += [(x0, -d / 2 - 1.75, h - 3.3), (x0 + lx, -d / 2 - 1.75, h - 3.3), (x0 + lx / 2, -d / 2 - 1.75, h - 3.75)]
        F = [(2 * j, 2 * j + 2, 2 * j + 3, 2 * j + 1) for j in range(k)] + [(2 * k, 2 * k + 2, 2 * k + 4, 2 * k + 3, 2 * k + 1)]
        c = toile[i % len(toile)]
        m.toile(c, P, F)
    m.col((0, -d / 2 + 1.2, 1.8), (w + .4, 3.2, 3.6)), m.point("marchand", 0, d / 2 - .4, 0), m.point("client", 0, -d / 2 - 2.6, 0)


@modele("etal_lanternes", "Étal de lanternes et de cire de lueur : lanternes pendues et posées, rubans, pains de cire.", dict(Accent=((84, 122, 116), "Fabric", "tapis")))
def etal_lanternes(m):
    etal_base(m, 10, toile=("Accent", "Cloth"))
    for i in range(5):
        with m.a(-3.9 + i * 1.95, -2.3, 5.55 + .3 * (i % 2), i * 50):
            m.poutre("Paille", (0, 0, 2.2), (0, 0, 3.0), .04), m.lanterne_ciel(i % 2 == 0, ("AccentB", "Cloth", "Accent")[i % 3], .82)
    for i in range(3):
        with m.a(-3.9 + i * 1.7, -.7, 3.48, i * 40):
            m.lanterne_ciel(False, ("AccentB", "Accent", "Cloth")[i], .8, pose=True)
    for i in range(7):
        m.tour("Pain", [(.32, 0), (.36, .25), (.3, .5), (.08, .55)], 8, 1.6 + (i % 4) * .8, -1.6 + (i // 4) * .85, 3.48)
    for i in range(4):
        with m.a(4.6, -1.8 + i * .5, 3.48):
            m.tour(("AccentB", "Cloth", "Accent", "AccentB")[i], [(.12, 0), (.3, .06), (.3, .3), (.12, .36)], 10)


@modele("etal_soupe", "Étal de la soupe : grande marmite de cuivre sur braises, miches, bols empilés, louche.", dict(AccentB=(188, 120, 52)))
def etal_soupe(m):
    etal_base(m, 9)
    m.tour("StoneB", [(1.3, 3.4), (1.35, 3.8)], 12, -2.4, -1), m.marmite(-2.4, -1, 3.95, 1.15, "Cuivre"), m.poutre("WoodB", (-2.2, -1.2, 5), (-1.5, -1.7, 6.9), .13)
    for i in range(6):
        m.bc("Glow", -2.4 + 1.1 * math.cos(i), -1 + 1.1 * math.sin(i), 3.85, .3, .25, .14, i * 40)
    m.lumiere(-2.4, -1.6, 4.8, 12, .9, (255, 150, 70))
    for i in range(5):
        for k in range(3 if i < 3 else 1):
            m.bol(.2 + (i % 3) * .85, -1.9 + (i // 3) * .9, 3.48 + k * .16, .38, "WoodB")
    for x, y, r in ((3, -1.7, .6), (3.9, -1.2, .5), (3.2, -.7, .55), (2.6, -.9, .45)):
        m.miche(x, y, 3.48, r)
    with m.a(3.9, -2.4, 7.2):
        m.falot(1.0)
    m.pendus(0, 1.9, 9, 6, "oignons"), m.sac(3.8, 1.3), m.tonneau(-5.9, 1), m.miche(-.6, -.6, 3.48, .5)


@modele("etal_fruits_village", "Étal des potagers : cageots inclinés de pommes, choux, courges, paniers.", dict(AccentB=(104, 132, 74), Fleur=(204, 72, 52)))
def etal_fruits(m):
    etal_base(m, 10)
    for i, k in enumerate(("Fleur", "Cuivre", "Pain", "Fleur")):
        with m.a(-3.7 + i * 2.45, -1.1, 3.75, 0, Matrix.Rotation(.3, 4, "X")):
            m.caisse(0, 0, 0, (2.2, 2, .8), plein=k)
    for x, y in ((-4.6, -4.4), (-3.4, -4.7), (-4, -3.7)):
        m.chou(x, y, 0, .85)
    for x, y, r in ((4.2, -4.4, 1.0), (5.6, -3.7, .75), (3.0, -4.9, .6)):
        m.tour("Cuivre", [(.2 * r, 0), (.85 * r, .2 * r), (r, .7 * r), (.7 * r, 1.2 * r), (.12 * r, 1.25 * r)], 16, x, y, module=lambda a, t, z: 1 - .09 * abs(math.cos(a * 4))), m.poutre("Wood", (x, y, 1.2 * r), (x + .15, y, 1.6 * r), .16)
    m.panier(0, -4.3, 0, "Pain"), m.pendus(0, 2, 9.4, 8, "herbes"), m.caisse(-6.3, .8, 0, plein="Fleur")


@modele("etal_jouets", "Étal des jouets de bois et des rubans : moulins à vent, petits chevaux, toupies, masques.", dict(Accent=((86, 116, 158), "Fabric", "tapis"), AccentB=(202, 96, 70)))
def etal_jouets(m):
    etal_base(m, 9, toile=("Accent", "AccentB", "Cloth"))
    for i in range(5):      # moulins à vent sur tige
        x, z = -3.6 + i * .95, 5.6 + .5 * (i % 2)
        m.poutre("WoodB", (x, -1.9, 3.4), (x, -2.0, z), .08)
        for k in range(4):
            a = math.pi / 2 * k + i * .4
            A = [(x, -2.1, z), (x + .62 * math.cos(a), -2.1, z + .62 * math.sin(a)), (x + .5 * math.cos(a + .75), -2.28, z + .5 * math.sin(a + .75))]
            m.ajoute(("AccentB", "Accent", "Cloth")[i % 3], A, ((0, 1, 2), (2, 1, 0)))
    for i in range(3):      # petits chevaux à roulettes
        with m.a(1.2 + i * 1.35, -1.3, 3.48, 20 * i - 15, e=.8):
            m.biseau("WoodB", (0, 0, .85), (1.1, .42, .5), .1), m.poutre("WoodB", (.42, 0, .95), (.75, 0, 1.6), .3, .36), m.biseau("WoodB", (.9, 0, 1.62), (.55, .28, .3), .08)
            for sx in (-.4, .4):
                m.bc("WoodB", sx, 0, .45, .18, .36, .5)
                for s in (-1, 1):
                    m.cyl("AccentB", (sx, s * .22, .2), (sx, s * .32, .2), .2, n=8)
            m.bc("AccentB", 0, 0, 1.12, .5, .46, .1), m.poutre("Paille", (-.55, 0, 1), (-.85, 0, .5), .14)
    for i in range(5):
        m.tour(("AccentB", "Accent", "WoodB")[i % 3], [(.02, 0), (.3, .35), (.26, .5), (.06, .55), (.05, .85)], 10, 1 + i * .75, -2.2, 3.48)
    for i in range(6):      # rubans pendus
        x = -3.8 + i * 1.5
        A = [(x + s * .13 + .1 * math.sin(k * 1.3 + i), 2.1, 9.2 - k * .55) for k in range(8) for s in (-1, 1)]
        F = [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(7)]
        k_ = ("AccentB", "Accent", "Cloth")[i % 3]
        m.toile(k_, A, F)
    with m.a(-4, -2.5, 7.3):
        m.falot(1.0)
    m.caisse(5.6, .4, 0, plein="Fleur")


@modele("etal_renverse", "Étal effondré de l'ouverture : c'est lui qui coince Nils (action « soulever ») ; un vide de 2 studs reste dessous. `poignee` = où le joueur se place.",
        dict(AccentB=(196, 70, 56)))
def etal_renverse(m):
    with m.a(0, .6, 2.9, 4, Matrix.Rotation(-.42, 4, "X") @ Matrix.Rotation(.12, 4, "Y")):
        for i in range(5):
            m.bc("WoodB", m.u(-.3, .3), -1.7 + i * .82, 0, 9.4, .76, .26, g=.03)
        for x in (-3.8, 3.6):
            m.poutre("Wood", (x, -2.1, -.3), (x, 2.1, -.3), .4), m.poutre("Wood", (x, 1.7, -.4), (x + .4, 2.4, 2.4), .36)
    m.poutre("Wood", (-4.7, -2.4, .25), (3.2, -3.4, .9), .42, g=.05, col=True), m.poutre("Wood", (4.6, 3, .2), (5.6, -2.4, .3), .42, g=.05, col=True), m.poutre("Wood", (-4.6, 2.2, 0), (-4.1, 1.6, 3.6), .42, g=.05, fin=.6, col=True)
    n = 9
    P = [(-4.6 + 9.6 * i / n, -2.9 + 5.8 * j / 7 + .5 * math.sin(i * 1.3), .22 + (3.7 - .1 * i) * max(0, math.sin(math.pi * min(1, (j + .4) / 6.4))) * (.55 + .4 * math.sin(i * .9 + j * .5) ** 2) * (.55 if i > 6 else 1)) for i in range(n + 1) for j in range(8)]
    for i in range(3, n):
        F = [(i * 8 + j, i * 8 + 8 + j, i * 8 + 9 + j, i * 8 + 1 + j) for j in range(7)]
        k = ("AccentB", "Cloth")[i % 2]
        Q = [(x, y + 2.3, z + .5) for x, y, z in P]
        m.toile(k, Q, F)
    for _ in range(16):
        m.tour("Fleur", [(.02, 0), (.24, .1), (.28, .28), (.18, .48), (.02, .5)], 7, m.u(-5.5, 5), m.u(-5, -2.4), 0, bouchons=False)
    with m.a(-3.6, -3.9, 1.0, 20, Matrix.Rotation(1.35, 4, "X")):
        m.lanterne_ciel(False, "AccentB")
    with m.a(4.6, -4, 0, 30):
        m.caisse(0, 0, 0, (2.2, 1.8, 1.2))
    m.seau(-5.6, .8), m.col((0, .8, 2.9), (9.6, 4.4, 1.2)), m.point("nils", 0, .4, 0), m.point("poignee", 0, -3.6, 0)


# ------------------------------------------------------------------------------------------------- musique, tables
def vielle(m, x, y, z, rz=0, m0=None):
    with m.a(x, y, z, rz, m0):
        m.tour("WoodB", [(.02, 0), (.55, .02), (.62, .3), (.55, .55), (.02, .6)], 14, module=lambda a, t, h: 1 + .28 * math.cos(2 * a))
        m.poutre("Wood", (.6, 0, .35), (1.9, 0, .4), .28, .3), m.biseau("Wood", (2.05, 0, .42), (.45, .4, .34), .06)
        m.tube("Trim", [(-.78, 0, .3), (-1.1, 0, .3), (-1.1, .02, .75)], .05, 5), m.cyl("Wood", (-1.1, 0, .72), (-1.1, 0, 1.05), .09, n=7)
        for s in (-.08, 0, .08):
            m.poutre("Trim", (-.5, s, .63), (2.0, s, .6), .02)
        m.bc("Wood", .55, 0, .62, .8, .34, .12)


@modele("estrade_musiciens", "Estrade des musiciens : plancher sur tréteaux, dais de fanions, vielle à roue, tambours, flûte, tabourets.", dict(Accent=((84, 122, 116), "Fabric", "tapis")))
def estrade(m):
    W, Dp, h = 18, 11, 2.6
    for i in range(12):
        m.bc("WoodB", -W / 2 + .75 + i * 1.5, 0, h - .15, 1.45, Dp + m.u(-.2, .3), .3, g=.02)
    for y in (-Dp / 2 + .5, 0, Dp / 2 - .5):
        m.poutre("Wood", (-W / 2, y, h - .6), (W / 2, y, h - .6), .5, .6)
        for x in (-8, -2.7, 2.7, 8):
            m.poutre("Wood", (x, y, 0), (x, y, h - .8), .55, g=.03)
    m.col((0, 0, h / 2), (W, Dp, h))
    n = 14                      # jupe de toile froncée
    P = [(-W / 2 + W * i / (n * 2), -Dp / 2 - .1 - .22 * (i % 2), z) for i in range(n * 2 + 1) for z in (h - .3, .25)]
    F = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n * 2)]
    m.toile("AccentB", P, F)
    for i in range(3):
        m.bc("WoodB", 11.6 - i * 1.05, 2, h - .5 - (2 - i) * .85 - (0 if i else 0), 1.2, 3.6, .3, g=.02)
    m.col_rampe((12.6, 2, 0), (9, 2, h), 3.6)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.poutre("Wood", (sx * 8.6, sy * 5, 0), (sx * 8.4, sy * 4.9, 13.5 if sy > 0 else 12), .5, g=.04, col=True)
            m.touffe("Foliage", (sx * 8.4, sy * 4.9, 13.4 if sy > 0 else 11.9), .9, 26, .9)
            for i in range(4):
                m.fleur((sx * 8.4 + m.u(-.8, .8), sy * 4.9 - .5, (13.6 if sy > 0 else 12.1) + m.u(-.2, .7)), .24)
    A, B, C, E = (-8.4, -4.9, 12), (8.4, -4.9, 12), (8.4, 4.9, 13.5), (-8.4, 4.9, 13.5)
    c = fanion(m, A, B, ("AccentB", "Cloth", "Accent"), 1.4, 11)
    fanion(m, B, C, ("AccentB", "Cloth", "Accent"), .7, 6), fanion(m, E, A, ("AccentB", "Cloth", "Accent"), .7, 6)
    P = [(lerp(-8.4, 8.4, i / 8), lerp(4.9, -1.5, j / 4), 13.4 - 1.3 * math.sin(math.pi * i / 8) - .5 * math.sin(math.pi * j / 4) - .1 * j) for i in range(9) for j in range(5)]
    for i in range(8):
        F = [(i * 5 + j, i * 5 + 5 + j, i * 5 + 6 + j, i * 5 + 1 + j) for j in range(4)]
        k = ("Cloth", "Accent")[i % 2]
        m.toile(k, P, F)
    for t in (.2, .5, .8):
        x, y, z = c(t)
        with m.a(x, y, z - 2.5):
            m.lanterne_ciel(True, "AccentB")
    with m.a(0, 0, h):
        m.tabouret(-5, .4), m.tabouret(-1.4, 1.2), m.tabouret(2.4, .6), vielle(m, -5, .4, 1.95, 30)
        for x, y, r, hh in ((5.4, .8, 1.35, 2.1), (7.0, -.6, .85, 1.3)):
            m.tour("WoodB", [(r, 0), (r * .96, hh * .5), (r, hh)], 16, x, y), m.tour("Cloth", [(r * 1.03, hh - .08), (r * 1.03, hh + .06), (.02, hh + .1)], 16, x, y)
            for z in (.1, hh - .12):
                m.tour("AccentB", [(r * 1.01, z - .1), (r * 1.08, z), (r * 1.01, z + .1)], 16, x, y, bouchons=False)
            for i in range(10):
                a, b = math.tau * i / 10, math.tau * (i + .5) / 10
                m.poutre("Paille", (r * 1.03 * math.cos(a), r * 1.03 * math.sin(a), .2) if not x else (x + r * 1.03 * math.cos(a), y + r * 1.03 * math.sin(a), .2), (x + r * 1.03 * math.cos(b), y + r * 1.03 * math.sin(b), hh - .2), .05)
        m.poutre("WoodB", (5, .4, 2.35), (6.6, 1.2, 2.3), .1), m.cyl("WoodB", (-1.9, 1.0, 2.0), (-.6, 1.5, 2.0), .1, n=8), m.chope(-2.8, 2.6, 0), m.cruche(-3.4, 3, 0, .9)
    m.point("vielle", -5, .4, h), m.point("flute", -1.4, 1.2, h), m.point("tambour", 5.4, 2.4, h)


@modele("banc_fete", "Banc de demi-tronc, assise polie par l'usage.")
def banc_fete(m):
    n = 7
    P = [(x + m.u(-.05, .05), 1.0 * math.cos(math.pi * i / n + math.pi), 2.0 + 1.0 * -math.sin(math.pi * i / n)) for x in (-3.6, -1.2, 1.2, 3.6) for i in range(n + 1)]
    F = [(j * 8 + i, j * 8 + i + 1, j * 8 + 9 + i, j * 8 + 8 + i) for j in range(3) for i in range(n)]
    F += [(j * 8 + 7, j * 8, j * 8 + 8, j * 8 + 15) for j in range(3)] + [tuple(range(8))[::-1], tuple(range(24, 32))]
    m.ajoute("Wood", P, F), m.bx("WoodB", -3.55, -.96, 1.97, 7.1, 1.92, .11, .02)
    for s in (0, 3):
        m.ajoute("WoodB", [(x + (.02 if s else -.02), y, z) for x, y, z in P[s * 8:s * 8 + 8]], (tuple(range(8)) if s else tuple(range(8))[::-1],))
    for sx in (-2.5, 2.5):
        for sy in (-1, 1):
            m.poutre("Wood", (sx * 1.12, sy * .95, 0), (sx, sy * .45, 1.5), .34, g=.02)
    m.col((0, 0, 1), (7.2, 1.9, 2.1)), m.point("assis_1", -1.8, 0, 2.1), m.point("assis_2", 1.8, 0, 2.1)


@modele("table_fete", "Longue table de la fête : nappe, tourtes, miches, cruches, bougies, bancs des deux côtés.", dict(Fleur=(204, 78, 58)))
def table_fete(m):
    m.table(0, 0, 14, 3.6)
    P = [(-6.4 + 12.8 * i / 16, y + (.1 * math.sin(i * 1.9) if abs(y) > 1.8 else 0), z) for i in range(17) for y, z in ((-1.95, 2.3), (-1.86, 3.27), (1.86, 3.27), (1.95, 2.3))]
    F = [(i * 4 + j, i * 4 + 4 + j, i * 4 + 5 + j, i * 4 + 1 + j) for i in range(16) for j in range(3)]
    m.toile("Cloth", P, F), m.bc("AccentB", 0, 0, 3.29, 12.8, .9, .04)
    for s in (-1, 1):
        m.banc(0, s * 3.1, 12.6)
        for i in range(5):
            x = -5 + i * 2.5
            m.bol(x, s * 1.2, 3.28, .42), m.chope(x + .8, s * 1.05, 3.28)
    for x, y in ((-4.2, 0), (4.6, .1)):       # tourtes entamées
        m.tour("Pain", [(.75, 0), (.95, .3), (.85, .42), (.3, .55), (.02, .56)], 16, x, y, 3.31, module=lambda a, t, z: 1 + .03 * math.sin(a * 12))
    m.miche(-1.6, .1, 3.3, .7), m.miche(2.2, -.1, 3.3, .62), m.cruche(.5, .2, 3.3, .9), m.cruche(-6, .1, 3.3, .8), m.panier(6, 0, 3.3, "Fleur", .8), m.bougie(-2.8, -.1, 3.3), m.bougie(3.3, .2, 3.3)
    with m.a(-.6, -.2, 3.3):
        m.lanterne_ciel(True, "AccentB", .95, pose=True)
    m.point("assis_1", -4, -3.1, 2.1), m.point("assis_2", 0, -3.1, 2.1), m.point("assis_3", 4, 3.1, 2.1)


# ------------------------------------------------------------------------------------------------- puits et four
@modele("puits_village", "Puits du village : margelle usée, treuil à manivelle, toit de bardeaux, seau, petite auge, une lanterne oubliée.",
        dict(BARDEAU, AccentB=(176, 84, 60)))
def puits(m):
    n = 14
    for j in range(3):
        for i in range(n):
            a = math.tau * (i + .5 * (j % 2)) / n
            with m.a(0, 0, 0, math.degrees(a)):
                m.pierre("Stone", (3.0, 0, .6 + j * .98), (1.35, 1.42, 1.02), 0, .06)
    m.tour("Trim", [(2.45, .1), (2.6, .1), (2.6, 3), (2.45, 3), (2.45, .1)], 14, bouchons=False), m.tour("Accent", [(2.5, 1.2), (.02, 1.22)], 14, bouchons=False)
    for i in range(10):
        a = math.tau * i / 10
        with m.a(0, 0, 0, math.degrees(a)):
            m.bc("StoneB", 3.05, 0, 3.25, 1.75, 1.92 + m.u(-.05, .05), .5, g=.05)
    for s in (-1, 1):
        m.poutre("Wood", (s * 3.4, 0, 0), (s * 3.3, 0, 10.4), .75, g=.05, col=True), m.poutre("Wood", (s * 3.3, -2.8, 10), (s * 3.3, 2.8, 10), .5, .6), m.poutre("Wood", (s * 3.35, 0, 7.6), (s * 3.3, -2.2, 9.8), .38), m.poutre("Wood", (s * 3.35, 0, 7.6), (s * 3.3, 2.2, 9.8), .38)
    m.deux_pans(-3.9, 3.9, -2.8, 2.8, 10.2, 13.6, 1.1, .9, rang=1.5, larg=1.6)
    m.cyl("WoodB", (-2.9, 0, 6.6), (2.9, 0, 6.6), .5, n=12), m.col((0, 0, 6.6), (8.2, 1, 1)), m.cyl("Trim", (-3.9, 0, 6.6), (4.3, 0, 6.6), .14, n=8), m.poutre("Trim", (4.3, 0, 6.6), (4.3, -1.1, 5.9), .18), m.cyl("WoodB", (4.2, -1.1, 5.9), (5.1, -1.1, 5.9), .13, n=8)
    m.tube("Paille", [(-.9 + 1.8 * i / 40, .56 * math.cos(i * 1.4), 6.6 + .56 * math.sin(i * 1.4)) for i in range(41)], .08, 4), m.poutre("Paille", (.9, -.5, 6.5), (.9, -.5, 4.7), .1), m.seau(.9, -.5, 3.7)
    m.bc("StoneB", -5.4, -1.6, .8, 2.2, 4.6, 1.6, g=.08), m.bc("Accent", -5.4, -1.6, 1.58, 1.5, 3.9, .1), m.seau(3.9, -3.3)
    with m.a(1.6, -2.8, 3.5):
        m.lanterne_ciel(False, "AccentB", .85, pose=True)
    m.touffe("Foliage", (-3.6, 3, 0), 1, 24, .9), dalles(m, [(0, -5.2, 1.5), (3, -5.6, 1.1), (-2.7, -5.4, 1.2)])
    m.col((0, 0, 1.75), (7, 7, 3.5)), m.col((-5.4, -1.6, .8), (2.2, 4.6, 1.6)), m.point("puiser", 3.4, -5.4, 0)


@modele("four_a_pain", "Four à pain commun : dôme de torchis sur socle de pierre, toit de bardeaux, pelle, pétrin, miches qui refroidissent.",
        dict(BARDEAU, Wall=(214, 184, 142)))
def four(m):
    m.bc("Stone", 0, .8, 1.6, 10, 9.4, 3.2, g=.1)
    with m.a(-5, -3.9):
        m.soubassement(0, 10, 2)
    for s in (-1, 1):
        with m.a(s * 5, -3.9 if s > 0 else 5.5, 0, 90 * s):
            m.soubassement(0, 9.4, 2)
    m.bx("StoneB", -5.3, -4.4, 3.2, 10.6, 10.2, .4)
    m.tour("Wall", [(4.2, 3.5), (4.3, 4.6), (3.9, 6.2), (2.8, 7.6), (1.4, 8.3), (.02, 8.5)], 20, 0, 1.2, module=lambda a, t, z: 1 + .02 * math.sin(a * 5 + z * 2))
    m.bc("Wall", 0, -2.8, 5.1, 4.6, 2.2, 3.2, g=.08)
    for i in range(9):
        a = math.pi * (i + .5) / 9
        with m.a(1.75 * math.cos(a), -3.9, 4.4 + 1.75 * math.sin(a), 0, Matrix.Rotation(math.pi / 2 - a, 4, "Y")):
            m.bx("StoneB", -.36, -.3, -.4, .7, .8, .9, .03)
    for s in (-1, 1):
        m.bc("StoneB", s * 1.75, -3.8, 3.95, .9, .8, 1.0, g=.03)
    n = 8
    m.ajoute("Trim", [(1.45 * math.cos(math.pi * i / n), -3.93, 4.3 + 1.45 * math.sin(math.pi * i / n)) for i in range(n + 1)] + [(-1.45, -3.93, 3.6), (1.45, -3.93, 3.6)], (tuple(range(n + 3))[::-1],))
    m.ajoute("Glow", [(.95 * math.cos(math.pi * i / n), -3.97, 3.75 + .75 * math.sin(math.pi * i / n)) for i in range(n + 1)], (tuple(range(n + 1))[::-1],)), m.lumiere(0, -5.4, 4.4, 20, 1.6, (255, 150, 70))
    m.cheminee(0, 3.4, 6.4, 15.2, 2.2, 2.0, 1)
    for sx in (-1, 1):
        for y in (-7, 5.4):
            m.poutre("Wood", (sx * 6.2, y, 0), (sx * 6.2, y, 10), .7, g=.05), m.pierre("Stone", (sx * 6.2, y, .4), (1.4, 1.4, .9)), m.col((sx * 6.2, y, 5), (.8, .8, 10))
            m.poutre("Wood", (sx * 6.2, y, 7.6), (sx * 4.2, y, 9.8), .4, arc=.2)
        m.poutre("Wood", (sx * 6.2, -7.6, 10), (sx * 6.2, 6, 10), .6, .7, col=True)
    for y in (-7, 5.4):
        m.poutre("Wood", (-6.6, y, 10), (6.6, y, 10), .6, .7, col=True)
    m.deux_pans(-6.2, 6.2, -7, 5.4, 10.4, 15.4, 1.3, 1.2, rang=1.8, larg=1.9)
    m.poutre("WoodB", (3.6, -4.8, .1), (4.7, -4.0, 8.4), .18), m.bc("WoodB", 4.72, -3.95, 8.9, 1.2, .12, 1.5)
    with m.a(-4.6, -8.2):       # pétrin et planche de miches
        m.table(0, 0, 5.4, 2.4, 0, 3, col=True)
        for p in ((-1.9, .3), (-.9, -.3), (.1, .35), (1.1, -.25), (2, .3)):
            m.miche(*p, 3, .56)
    m.sac(4.4, -7.2, 0, 1, "Pain"), m.panier(2.6, -7.6, 0, "Pain"), m.col((0, .7, 1.8), (10.6, 10.2, 3.6)), m.col((0, 1.2, 5), (8.2, 6.4, 3)), m.col((0, 1.2, 5), (6.4, 8.2, 3)), m.col((0, 1.2, 7.2), (5.2, 5.2, 2)), m.col((0, -2.8, 5.1), (4.6, 2.2, 3.2)), m.point("boulanger", 0, -6.8, 0)
    with m.a(-7.2, -1, 0, -90):
        m.buches(0, -2, 5, 4)
