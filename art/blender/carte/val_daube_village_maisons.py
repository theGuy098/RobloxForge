"""Lot 1 : huit maisons rurales du Val d'Aube, toutes différentes par le plan, le toit et les dépendances."""
import math
from contextlib import contextmanager

from val_daube_village_outils import ALIAS_BARDEAU, ALIAS_CHAUME, ALIAS_INTERIEUR, BARDEAU, Matrix, lerp, penche, smin

MODELES = []



def modele(nom, notes, teintes=None, groupe=None, lod=True, lot="maisons"):
    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, notes=notes, teintes=teintes or {}, groupe=groupe or nom, lod=lod, lot=lot))
        return fn
    return deco


@contextmanager
def cote(m, c, x0, x1, y0, y1, z=0.0):
    """Repère d'un côté de maison : x le long du mur (de gauche à droite vu du dehors), -y vers le dehors. Rend la longueur."""
    X = {"S": (x0, y0, 0, x1 - x0), "E": (x1, y0, 90, y1 - y0), "N": (x1, y1, 180, x1 - x0), "O": (x0, y1, 270, y1 - y0)}[c]
    with m.a(X[0], X[1], z, X[2]):
        yield X[3]


def outils_jardin(m, x, y, rz=0):
    """Bêche, râteau et faux posés contre un mur."""
    with m.a(x, y, 0, rz):
        m.poutre("WoodB", (0, -1.0, .9), (.2, -.1, 5.4), .16)
        m.bc("Trim", 0, -1.05, .55, .75, .12, 1.1)
        m.poutre("WoodB", (1.2, -1.2, 0), (1.0, -.1, 5.8), .15)
        m.bc("WoodB", 1.0, -.12, 5.8, 1.4, .14, .2)
        for i in range(5):
            m.bc("WoodB", .5 + i * .25, -.3, 5.65, .07, .4, .07)
        m.poutre("WoodB", (2.4, -1.1, 0), (2.5, -.1, 6.0), .17, arc=.3)
        m.tube("Etain", [(2.5, -.15, 6.0), (2.0, -.3, 6.35), (1.2, -.4, 6.3), (.6, -.45, 5.95)], lambda t: .16 * (1 - .8 * t), 4)


def ruche(m, x, y, z=0.0, e=1.0):
    """Ruche de paille tressée en boudins."""
    with m.a(x, y, z, e=e):
        if m.lod:
            return m.tour("Paille", [(.9, 0), (1, .8), (.6, 1.6), (.05, 1.9)], 8)
        for i, r in enumerate((.95, 1.02, 1.0, .9, .74, .5, .22)):
            m.tour("Paille", [(r - .1, i * .27), (r + .05, i * .27 + .08), (r + .05, i * .27 + .2), (r - .12, i * .27 + .3)], 12)
        m.bc("Charbon", 0, -1.02, .22, .45, .1, .22)
        m.tour("WoodB", [(1.25, -.2), (1.25, 0)], 8)


def linge(m, a, b, z=6.5, n=4):
    """Corde à linge entre deux perches."""
    for p in (a, b):
        m.poutre("Wood", (*p, 0), (*p, z + .4), .28, g=.04)
    P = [(lerp(a[0], b[0], t / 8), lerp(a[1], b[1], t / 8), z - 1.0 * math.sin(math.pi * t / 8)) for t in range(9)]
    m.tube("Paille", P, .045, 3)
    dx, dy = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dy)
    ux, uy = dx / L, dy / L
    for i in range(n):
        t = (i + .5) / n
        w, h = m.u(1.3, 2.0) * min(1, L / n / 2.2), m.u(1.7, 2.9)
        cle = m.rng.choice(("Cloth", "Cloth", "AccentB", "Accent"))
        c = (a[0] + dx * t, a[1] + dy * t)
        zz = z - 1.0 * math.sin(math.pi * t)
        k = 5
        A = [(c[0] + ux * w * (j / k - .5) * 1, c[1] + uy * w * (j / k - .5), zz) for j in range(k + 1)]
        B = [(p[0] - uy * .22 * math.sin(j * 2.2), p[1] + ux * .22 * math.sin(j * 2.2), zz - h) for j, p in enumerate(A)]
        m.toile(cle, A + B, [(k + 1 + j, k + 2 + j, j + 1, j) for j in range(k)])


def dalles(m, pts):
    """Pas de pierre plate devant une porte."""
    for x, y, r in pts:
        with m.a(x, y, 0, m.u(0, 60)):
            m.tour("StoneB", [(r, 0), (r * .96, .16), (r * .85, .2)], 7, module=lambda a, t, z: 1 + .12 * math.sin(a * 3 + r * 7))


# ================================================================================================= 1. longère de chaume
def _longere_def(m):
    m.deforme = penche(9, .7, 26, .22, 1)


def longere_hf(x, y):
    bord = max(0, min(1, (-y - 5) / 5))                          # le chaume se soulève au-dessus de la porte et des fenêtres
    leve = 1.9 * math.exp(-((x + .8) / 3.4) ** 2) + 1.2 * math.exp(-((x + 11.5) / 2.8) ** 2) + 1.2 * math.exp(-((x - 9.5) / 4) ** 2)
    return smin(27 - 1.28 * math.hypot(y, .9), 29 - 1.6 * max(0, abs(x) - 16), 3) + leve * bord


def pignon_chaume(m, L, h, x, hf, t, cle, ancien, dedans=None, n=16):
    """Pignon mené jusque dans l'épaisseur du chaume, sans le percer (x = distance du mur au milieu du toit, hf = dessus du chaume).
    Collisions : celles de l'ancien triangle rogné, ancien = (zf, coupe)."""
    if m.lod:
        return m.pignon(cle, 0, L, h, ancien[0], t, dedans=dedans, coupe=ancien[1])
    m.ajoute = lambda *a, **k: None         # le triangle ne laisse que ses boîtes
    m.pignon(cle, 0, L, h, ancien[0], t, dedans=dedans, coupe=ancien[1])
    del m.ajoute

    def P(y, x):
        return [(0, y, h), (L, y, h)] + [(L * (1 - i / n), y, max(h + .03, hf(x, L * (.5 - i / n)) - .75)) for i in range(n + 1)]
    a, b = P(0, x), P(t, x - t)
    k = len(a)
    F = [tuple(range(k))] + [(i, i + k, (i + 1) % k + k, (i + 1) % k) for i in range(k)]
    if not dedans:
        return m.ajoute(cle, a + b, F + [tuple(range(k, 2 * k))[::-1]])
    m.ajoute(cle, a + b, F)
    m.ajoute(dedans, b, [tuple(range(k))[::-1]])


LONG_PORTE = (15.2, 20.2, .5, 9.0)


@modele("maison_longere", "Longère de chaume : salle ouverte sous charpente, étable accolée plus basse, potager clos. Intérieur dans maison_longere_interieur.",
        dict(Accent=(92, 128, 118), AccentB=(176, 84, 60), _alias=ALIAS_CHAUME))
def longere(m):
    _longere_def(m)
    x0, x1, y0, y1, h = -22, 15, -9.5, 9.5, 12
    m.bx("StoneB", x0 + .5, y0 + .5, 0, x1 - x0 - 1, y1 - y0 - 1, .5)
    m.col(((x0 + x1) / 2, 0, -.25), (x1 - x0, y1 - y0, 1.5))
    fs = [(5, 9, 4, 8), (24.5, 28.5, 4, 8), (31, 34, 4.2, 7.8)]
    with cote(m, "S", x0, x1, y0, y1) as L:
        m.mur("Wall", 0, L, 0, h + 2.2, 1.2, [LONG_PORTE] + fs, "WallB")
        m.soubassement(0, L, 2.6, sauf=[LONG_PORTE[:2]])
        m.porte(*LONG_PORTE, 1.2, "Accent", ouverte=72)
        for f in fs:
            m.fenetre(*f, 1.2, fleurs=f is not fs[2])
        m.banc(12, -1.4, 4.6)
        m.panier(10.4, -1.5, 2.15, "FoliageB", .8)
    with cote(m, "N", x0, x1, y0, y1) as L:
        f = (12, 15, 4.5, 8)
        m.mur("Wall", 0, L, 0, h + 1.5, 1.2, [f], "WallB")
        m.soubassement(0, L, 2.2)
        m.fenetre(*f, 1.2)
        m.buches(20, -2.4, 9, 5.2)
    with cote(m, "O", x0, x1, y0, y1) as L:
        f = (11.5, 14.5, 4.4, 8)
        m.mur("Wall", 0, L, 0, h, 1.2, [f], "WallB")
        pignon_chaume(m, L, h, 18.5, longere_hf, 1.2, "Wall", (23, 19), "WallB")
        m.soubassement(0, L, 3.4)
        m.fenetre(*f, 1.2)
        m.fenetre(8, 11, 12.6, 15.8, volets=None, applique=True, carreaux=(2, 2))
        outils_jardin(m, 4, -.6)
    with cote(m, "E", x0, x1, y0, y1) as L:
        m.mur("Wall", 0, L, 0, h, 1.2, [], "WallB")
        pignon_chaume(m, L, h, 18.5, longere_hf, 1.2, "Wall", (23, 19), "WallB")
    m.chaine(x0 + .5, y0 + .5, 0, 7.5)
    with m.a((x0 + x1) / 2, 0):
        m.chaume(21.6, 12.2, longere_hf, 38, 18, dessous=True)
        m.crete(longere_hf, -14.5, 14.5)
    # fermes de charpente visibles de l'intérieur
    for x in (-13, -3.5, 6):
        m.poutre("Wood", (x, y0 + .8, h - .3), (x, y1 - .8, h - .3), .9, 1.0, g=.05, col=True)
        for s in (-1, 1):
            m.poutre("Wood", (x, s * 9, h), (x, 0, 23.8), .7, .9, haut=(1, 0, 0), col=True)
            m.poutre("Wood", (x, s * .4, h + 3), (x, s * 5.4, 15.2), .5)
        m.poutre("Wood", (x, 0, h), (x, 0, 22), .8, col=True)
    m.cheminee(-19.6, 0, 13, 31, 4.2, 3.6)
    # étable accolée
    a0, a1, b0, b1 = 15, 28, -8, 8.5

    def hb(x, y):
        return smin(19.5 - 1.2 * math.hypot(y, .8), 20.5 - 1.5 * max(0, x - 2.5), 2.5)
    po = (4, 9.5, .3, 7.6)
    with cote(m, "S", a0, a1, b0, b1) as L:
        m.mur("Stone", 0, L, 0, 9.4, 1, [po])
        for x in (po[0] - .3, po[1] + .3):
            m.poutre("Wood", (x, .1, 0), (x, .1, 8), .7)
        m.poutre("Wood", (3.2, .1, 7.9), (10.3, .1, 7.9), .8, .9, g=.04)
        m.bx("Charbon", po[0], .95, .3, 5.5, .1, 7.3)

        def demi(v):        # battant du bas, le haut reste ouvert sur l'ombre et la paille
            for i in range(4):
                v.bx("WoodB", .05 + i * 1.33, 0, .1, 1.27, .28, 3.9 + v.u(0, .2))
            v.bx("WoodB", .05, .2, .5, 5.2, .1, .6), v.bx("WoodB", .05, .2, 2.9, 5.2, .1, .6)
            for z in (.9, 3.1):
                v.bx("Trim", .05, -.08, z, 4.4, .09, .26)
        m.vantail("etable", po[0] + .05, .1, po[2], 5.4, 4.1, 1, demi, ouvrable=False)
        for k in range(26 if not m.lod else 0):
            m.feuille("Paille", (m.u(4, 9.4), .5, .4), (m.u(-1, 1), m.u(-1.4, -.2), m.u(.05, .5)), (0, 0, 1), m.u(.8, 1.5), .13)
    with cote(m, "E", a0, a1, b0, b1) as L:
        m.mur("Stone", 0, L, 0, 9.4, 1)
        pignon_chaume(m, L, 9.4, 7, hb, .8, "WoodB", (18, 14.5))
        m.poutre("Wood", (0, -.1, 9.5), (L, -.1, 9.5), .7)
        m.buches(6.5, -2.5, 6, 3.4)
    with cote(m, "N", a0, a1, b0, b1) as L:
        m.mur("Stone", 0, L, 0, 9.4, 1)
    with m.a(21, .25):
        m.chaume(10, 11.2, hb, 18, 14, 1.5, 3)
        m.crete(hb, -6.5, 2.5, 2.2)
    m.touffe("Paille", (19.6, -11.2, .2), 1.6, 60, 1.1, .45)
    m.tonneau(13.4, -11.2, plein=None)
    m.potager(-13, -20.5, 17, 11)
    dalles(m, [(-4.2, -13.2, 1.3), (-3.6, -16, 1.15), (-4.4, -18.8, 1.3)])
    m.touffe("Foliage", (-21, -11, .2), 1.5, 34, 1.0, .8)
    for i in range(9):
        m.fleur((-21 + m.u(-1.2, 1.2), -11.3 + m.u(-1, .3), m.u(.9, 1.6)), .22)
    m.point("banc", -10, -11.2, 0)
    m.point("potager", -13, -20.5, 0)


@modele("maison_longere_interieur", "Salle de la longère : âtre et marmite, table, lit clos, buffet, rouet. À charger seulement de près.",
        dict(AccentB=(176, 84, 60), _alias=ALIAS_INTERIEUR), "maison_longere", False)
def longere_int(m):
    _longere_def(m)
    m.bx("Sol", -20.8, -8.3, .5, 34.6, 16.6, .12)
    atre(m, -20.8, 0, .6, 90, 13)
    with m.a(0, 0, .62):
        m.table(-9.5, 1.5, 7, 3.2, 0)
        for x, y in ((-12, -1.2), (-8.6, -1.1), (-11, 4.4), (-7.6, 4.3)):
            m.tabouret(x, y)
        for x, y in ((-11.5, .8), (-9, 2.2), (-7.4, .9)):
            m.bol(x, y, 3.2)
        m.miche(-10.2, 1.8, 3.2, .7)
        m.cruche(-8.3, 1.7, 3.2, .8)
        m.bougie(-9.4, 1.0, 3.2)
        m.armoire(-1, 7.2)
        m.etagere(-7, 8.3, 5.2, 6.5, 2)
        m.lit(8.8, 4.2)
        m.coffre(8.8, -1.4, 0)
        rideau(m, 5.2, 0, 8.3, 10)
        m.etagere(10.5, 8.3, 6.4, 4, 1)
        rouet(m, 10.6, -5.2, 140)
        m.sac(2.6, 7.2, 0, 1)
        m.sac(4.0, 6.6, 0, .9, "Pain")
        m.panier(1.2, 5.6, 0, "Fleur")
        m.tonneau(-17.4, 6.8)
        m.seau(-15.2, 7, 0)
        m.chaise(-16, -4.6, -120)
        tapis(m, -15, 0, 5, 7)
    m.pendus(-3.5, -3, 10, 5, "oignons")
    m.pendus(-13, 5, 10, 5, "herbes")
    m.pendus(-13, -5, 10, 4, "jambon")
    m.point("habitant_atre", -14.5, 0, .6)
    m.point("habitant_rouet", 9, -4, .6)
    m.point("lit", 6, 3, .6)


def atre(m, x, y, z, rz, haut, w=7.0):
    """Cheminée de cuisine adossée au mur (repère : foyer vers -Y, mur derrière en +Y à y = 0)."""
    with m.a(x, y, z, rz):
        for s in (-1, 1):
            m.bc("Stone", s * (w / 2 - .6), -1.6, 2.9, 1.3, 3.2, 5.8, g=.05)
            for i in range(4):
                m.bc("StoneB", s * (w / 2 - .6), -3.25, .75 + i * 1.45, 1.4 + (i % 2) * .15, .3, 1.35, g=.03)
        m.bx("Charbon", -w / 2 + 1, -.35, 0, w - 2, .3, 6)
        m.bc("StoneB", 0, -2.1, .15, w + .6, 4.4, .35, g=.02)
        m.poutre("Wood", (-w / 2 - .5, -3.1, 6.3), (w / 2 + .5, -3.1, 6.3), 1.0, 1.2, g=.05)
        m.bc("WoodB", 0, -3.1, 7.02, w + 1.4, 1.5, .22, g=.02)
        k = haut - z
        m.hexa("WallB", [(-w / 2, -3.4, 7.1), (w / 2, -3.4, 7.1), (w / 2, 0, 7.1), (-w / 2, 0, 7.1)],
               [(-1.9, -2.4, k), (1.9, -2.4, k), (1.9, 0, k), (-1.9, 0, k)])
        m.feu(0, -1.8, .3, 1.0)
        m.poutre("Trim", (-w / 2 + 1.1, -1.8, 5.2), (w / 2 - 1.1, -1.8, 5.2), .12)
        for i in range(5):
            m.anneau("Trim", (0, -1.8, 5.05 - i * .28), .14, .035, 6, 4, "X" if i % 2 else "Y")
        m.marmite(0, -1.8, 2.45, .85)
        for x_, g in ((-2.8, "c"), (-1.6, "b"), (1.7, "e"), (2.8, "c")):
            if g == "c":
                m.cruche(x_, -3.1, 7.13, .7)
            elif g == "b":
                m.bougie(x_, -3.1, 7.13)
            else:
                m.bol(x_, -3.1, 7.13, .45)
        m.col((0, -1.7, 5), (w, 3.4, 10))


def rideau(m, x, y0, y1, h, cle="AccentB"):
    m.poutre("Wood", (x, y0, h), (x, y1, h), .22)
    n = 22
    P, F = [], []
    for i in range(n + 1):
        y = lerp(y0 + (y1 - y0) * .45, y1, i / n)
        dx = .22 * math.sin(i * 1.7)
        P += [(x + dx, y, h - .1), (x + dx * 1.3, y, .3)]
    for i in range(n):
        F.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    m.toile(cle, P, F)


def tapis(m, x, y, a, b, cle="AccentB", bord="Cloth", rz=0):
    with m.a(x, y, .03, rz):
        m.bc(bord, 0, 0, .03, a, b, .06)
        m.bc(cle, 0, 0, .05, a - .7, b - .7, .07)
        for s in (-1, 1):
            for i in range(int(a * 2.5)):
                m.bc(bord, -a / 2 + .2 + i * .4, s * (b / 2 + .15), .02, .07, .35, .04)


def rouet(m, x, y, rz=0):
    with m.a(x, y, 0, rz):
        m.poutre("WoodB", (-1.7, 0, 1.6), (1.6, 0, 2.1), .5, .3)
        for a, b in (((-1.4, -.5, 0), (-1.2, 0, 1.6)), ((-1.4, .5, 0), (-1.2, 0, 1.6)), ((1.3, 0, 0), (1.2, 0, 2))):
            m.poutre("Wood", a, b, .18)
        for s in (-.22, .22):
            m.poutre("Wood", (.7, s, 1.9), (.7, s, 3.6), .14)
        m.anneau("WoodB", (.7, 0, 3.5), 1.35, .1, 20, 5, "Y")
        for i in range(8):
            a = math.tau * i / 8
            m.poutre("WoodB", (.7, 0, 3.5), (.7 + 1.3 * math.cos(a), 0, 3.5 + 1.3 * math.sin(a)), .08)
        m.poutre("Wood", (-1.1, 0, 1.7), (-1.3, 0, 4.4), .12)
        m.tour("Cloth", [(.1, 0), (.42, .4), (.35, 1.1), (.05, 1.6)], 9, -1.3, 0, 3.6)


# ================================================================================================= 2. haute maison à colombage
HM = dict(x0=-11, x1=11, y0=-11, y1=11)


def _haute_def(m):
    m.deforme = penche(18, .5, 13, .3, 4)


@modele("maison_colombage", "Haute maison à colombage : rez-de-chaussée de pierre, étage en encorbellement, pignon sur rue, bardeaux. Deux niveaux visitables.",
        dict(BARDEAU, Accent=(150, 66, 48), Wall=(232, 214, 176), _alias=ALIAS_BARDEAU))
def colombage(m):
    _haute_def(m)
    x0, x1, y0, y1 = HM.values()
    e, H1, H2 = 1.5, 15, 28
    m.bx("StoneB", x0 + .5, y0 + .5, 0, 21, 21, .5)
    m.col((0, 0, -.25), (22, 22, 1.5))
    po, f1 = (8.6, 13.6, .5, 9.0), (2.6, 6.2, 4.4, 8.6)
    f2 = (15.6, 19.4, 4.4, 8.6)
    with cote(m, "S", x0, x1, y0, y1) as L:
        m.mur("Stone", 0, L, 0, H1 - 1, 1.3, [po, f1, f2], "WallB")
        m.soubassement(0, L, 1.8, sauf=[po[:2]])
        m.porte(*po, 1.3, ouverte=78)
        m.fenetre(*f1, 1.3, fleurs=True)
        m.fenetre(*f2, 1.3, fleurs=True)
        # auvent de bardeaux sur la porte
        with m.a(11.1, 0, 0):
            m.versant((-4.2, -4.2, 10.4), (4.2, -4.2, 10.4), (4.2, 0, 12.6), (-4.2, 0, 12.6), 1.5, 1.7)
            for s in (-1, 1):
                m.poutre("Wood", (s * 3.6, -.1, 7.4), (s * 3.6, -3.7, 10.3), .5, arc=-.35)
                m.poutre("Wood", (s * 3.6, 0, 10.4), (s * 3.6, -4, 10.35), .45)
    for c in "ENO":
        with cote(m, c, x0, x1, y0, y1) as L:
            fs = {"E": [(5, 8.6, 4.4, 8.6), (14, 17.6, 4.4, 8.6)], "N": [(9, 12.6, 4.6, 8.4)], "O": [(14.5, 17.5, 4.6, 8.4)]}[c]
            m.mur("Stone", 0, L, 0, H1 - 1, 1.3, fs, "WallB")
            m.soubassement(0, L, 1.8)
            for f in fs:
                m.fenetre(*f, 1.3)
    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
        m.chaine(x * .955, y * .955, 0, H1 - 1.2)
    # étage en encorbellement
    X0, X1, Y0, Y1 = x0 - e, x1 + e, y0 - e, y1 + e
    m.bx("Wood", X0, Y0, H1 - 1.1, X1 - X0, .9, .9)
    m.bx("Wood", X0, Y1 - .9, H1 - 1.1, X1 - X0, .9, .9)
    for x in (X0, X1 - .9):
        m.bx("Wood", x, Y0 + .9, H1 - 1.1, .9, Y1 - Y0 - 1.8, .9)
    n = 9
    for i in range(n):
        x = lerp(X0 + .5, X1 - .5, i / (n - 1))
        for s in (-1, 1):
            m.poutre("Wood", (x, s * 10.2, H1 - 1.55), (x, s * 12.9, H1 - 1.55), .7, .85, g=.03, fin=.85)
        for s in (-1, 1):
            if i % 2 == 0 and not m.lod:
                m.poutre("Wood", (s * 10.2, x, H1 - 1.55), (s * 12.9, x, H1 - 1.55), .7, .85, g=.03, fin=.85)
    et = {"S": [(4, 8.5, H1 + 4, H1 + 9), (16.5, 21, H1 + 4, H1 + 9)], "N": [(5, 9, H1 + 4, H1 + 8.5)],
          "E": [(10.5, 14.5, H1 + 4, H1 + 8.5)], "O": [(5, 9, H1 + 4, H1 + 8.5), (16, 20, H1 + 4, H1 + 8.5)]}
    for c, mo in zip("SENO", ("courbe", "croix", "echarpe", "grille")):
        with cote(m, c, X0, X1, Y0, Y1) as L:
            m.mur("Wall", 0, L, H1 - .2, H2, .9, et[c], "WallB")
            m.pans(0, L, H1 - .2, H2, et[c], mo)
            for f in et[c]:
                m.fenetre(*f, .9, fleurs=c == "S")
    ze, zf = H2, 47
    with m.a(0, 0, 0, 90):   # faîtage vers la rue
        m.deux_pans(Y0, Y1, -X1, -X0, ze, zf, 2.2, 2.4)
    for c in "SN":
        with cote(m, c, X0, X1, Y0, Y1) as L:
            m.pignon("Wall", 0, L, H2, zf - .2, .9)
            m.pans(3.2, L - 3.2, H2 + .1, H2 + 5.2, [(L / 2 - 2, L / 2 + 2, H2 + 1.4, H2 + 5)] if c == "S" else [], "epi", bords=False, bas=False)
            m.poutre("Wood", (6.2, -.1, H2 + 10.2), (L - 6.2, -.1, H2 + 10.2), .5, .75)
            m.poutre("Wood", (L / 2, -.1, H2 + 10.4), (L / 2, -.1, zf - 1), .5, .8, haut=(1, 0, 0))
            for s in (-1, 1):
                m.poutre("Wood", (L / 2 + s * 6.4, -.1, H2 + 5.2), (L / 2 + s * .4, -.1, H2 + 9.9), .5, .6, haut=(0, -1, 0))
            if c == "S":
                m.fenetre(L / 2 - 1.9, L / 2 + 1.9, H2 + 1.5, H2 + 4.9, applique=True, angle=20)
                m.poutre("Wood", (L / 2, .2, zf - 3.2), (L / 2, -4.6, zf - 3.2), .5, .6)
                with m.a(L / 2, -4.2, zf - 3.6):
                    m.tube("Paille", [(0, 0, 0), (.05, 0, -3), (0, 0, -6)], .05, 4)
                    m.anneau("Trim", (0, 0, .1), .35, .09, 10, 5, "X")
    m.cheminee(-7.4, 7, 30, 50, 3.4, 3.4)
    m.tonneau(9.6, -13.6)
    m.tonneau(7.4, -13.2, 0, .85, 2.1)
    with m.a(11.4, -8, 0, 90):
        m.buches(0, -2.6, 8, 5)
    dalles(m, [(0, -14.4, 1.4), (.8, -17.4, 1.2)])


@modele("maison_colombage_interieur", "Haute maison : cuisine et table en bas, escalier, chambre et métier à l'étage.", dict(AccentB=(196, 150, 70), _alias=dict(ALIAS_INTERIEUR, Accent="Cloth")), "maison_colombage", False)
def colombage_int(m):
    _haute_def(m)
    tr = (5.6, 9.6, -8.5, 6.8)
    m.bx("Sol", -9.7, -9.7, .5, 19.4, 19.4, .12)
    m.plafond(-9.7, 9.7, -9.7, 9.7, 15, trou=tr)
    # bandes de plancher de l'encorbellement
    for a in ((-11.6, 11.6, -11.6, -9.7), (-11.6, 11.6, 9.7, 11.6), (-11.6, -9.7, -9.7, 9.7), (9.7, 11.6, -9.7, 9.7)):
        m.bx("Sol", a[0], a[2], 14.65, a[1] - a[0], a[3] - a[2], .35)
        m.col(((a[0] + a[1]) / 2, (a[2] + a[3]) / 2, 14.5), (a[1] - a[0], a[3] - a[2], 1))
    m.escalier((7.6, -8.2, .6), (7.6, 6.8, 15), 3.8)
    m.garde_corps((5.5, -8.5), (5.5, 6.8), 3.6, 15)
    m.garde_corps((5.5, -8.5), (9.6, -8.5), 3.6, 15)
    atre(m, -9.7, 1.5, .6, 90, 14.2, 6.4)
    with m.a(0, 0, .62):
        m.table(-1.5, 2, 6.6, 3, 90)
        for x, y in ((-3.8, .4), (-3.8, 3.2), (.9, .2), (.9, 3)):
            m.chaise(x, y, 90 if x < -2 else -90)
        m.bol(-2, .6, 3.2), m.bol(-1, 3.4, 3.2), m.miche(-1.4, 2, 3.2, .6), m.bougie(-1.8, 2.9, 3.2), m.chope(-1, 1, 3.2)
        m.armoire(-4.5, 8.5, 0, 0, 5)
        m.etagere(1.2, 9.5, 5, 5, 3)
        m.sac(-8.2, 8.3), m.sac(-8.6, -7.6, 0, 1.1, "Pain")
        m.coffre(-5.6, -8.4, 0, 180)
        m.panier(3.6, 8.2)
        m.seau(4.4, 6.4)
        tapis(m, -1.5, -5.4, 6, 4)
    m.pendus(-1, 7.4, 13.8, 6, "herbes")
    m.pendus(-5, -4, 13.8, 5, "oignons")
    with m.a(0, 0, 15):
        m.lit(-7.4, 5.8)
        m.lit(-1.5, 6.6, la=3.6, lg=6.4, couleur="Accent")
        m.armoire(-10.2, -3, 0, 90)
        m.coffre(-7.4, .2, 0)
        m.table(-3.4, -9.4, 5, 2.4)
        m.tabouret(-3.4, -7.2)
        m.bougie(-4.6, -9.4, 3.2)
        tapis(m, -4, -1.6, 7, 5, "Accent")
        metier(m, 1.8, -7.6, 0)
        m.etagere(4.6, 11.5, 5, 4, 1)
    # charpente et sous-pente fermée
    m.plafond(-11.6, 11.6, -11.6, 11.6, 28.6, 4.6, 1.0)
    m.point("habitant_table", -4.2, -2.6, .6)
    m.point("etage", 0, -4, 15)
    m.point("metier", 1.8, -4.4, 15)


def metier(m, x, y, rz=0):
    """Métier à tisser et sa pièce en cours."""
    with m.a(x, y, 0, rz):
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.poutre("Wood", (sx * 2, sy * 1.7, 0), (sx * 2, sy * 1.7, 5.6 if sy > 0 else 3), .34)
            m.poutre("Wood", (sx * 2, -1.7, 2.4), (sx * 2, 1.7, 2.4), .28, .36)
            m.poutre("Wood", (sx * 2, -.2, 2.4), (sx * 2, -.2, 5.4), .26)
            m.poutre("Wood", (sx * 2, -.4, 5.4), (sx * 2, 1.9, 5.5), .28)
        for yy, z in ((-1.7, 2.7), (1.7, 2.7), (-.2, 5.2), (1.7, 5.3)):
            m.cyl("WoodB", (-2.1, yy, z), (2.1, yy, z), .2, n=8)
        m.bx("AccentB", -1.7, -1.7, 2.85, 3.4, 1.5, .06)
        for i in range(18):
            q = -1.65 + i * .195
            m.poutre("Cloth", (q, -.2, 2.9), (q, 1.7, 2.9), .035)
        for q in (0, .35):
            m.bc("WoodB", 0, q, 3.4, 3.6, .1, 1.6)
        m.banc(0, -3.1, 3.4)


# ================================================================================================= 3. maison en équerre
@modele("maison_equerre", "Maison en équerre : aile de pierre et colombage, pignon croisé sur cour, galerie d'angle à poteaux, lucarne.",
        dict(BARDEAU, Roof=((140, 100, 72), "Wood", "bois"), Accent=(78, 104, 132), Wall=(222, 190, 146), _alias=ALIAS_BARDEAU))
def equerre(m):
    m.deforme = penche(13, .55, 17, .3, 7)
    h = 13
    # corps principal, long de X
    A = (-16, 16, -2, 14)
    m.col((0, 6, 6.6), (32, 16, 13.2)), m.col((-8, -10, 6.4), (16, 16, 12.8))
    m.masse = True
    po, f1 = (20.5, 25.2, .5, 9), (27, 30.6, 4, 8)
    with cote(m, "S", *A) as L:
        m.mur("Wall", 0, L, 0, h, 1, [po, f1])
        m.soubassement(16, L, 3, sauf=[po[:2]])
        m.porte(*po), m.fenetre(*f1)
        m.pans(16, L, 3, h, [(po[0], po[1], 0, po[3]), f1], "echarpe", bas=False)
    for c, fs, mo in (("E", [(6, 10, 4.4, 8.6)], "croix"), ("N", [(6, 10, 4.4, 8.6), (20, 24, 4.4, 8.6)], "grille"), ("O", [(6, 10, 4.4, 8.6)], "echarpe")):
        with cote(m, c, *A) as L:
            m.mur("Stone", 0, L, 0, 4.2, 1.15)
            m.mur("Wall", 0, L, 4.2, h, 1, fs)
            m.pans(0, L, 4.0, h, fs, mo)
            m.soubassement(0, L, 1.8)
            for f in fs:
                m.fenetre(*f)
            if c != "N":
                m.pignon("Wall", 0, L, h, 28.6)
                m.pans(3, L - 3, h + .1, h + 5.4, [], "croix", bords=False, bas=False)
                m.poutre("Wood", (L / 2, -.1, h + 5.4), (L / 2, -.1, 27.6), .5, .8, haut=(1, 0, 0))
    m.deux_pans(*A, h, 29, 2.2, 1.8)
    # aile avancée, pignon vers la cour
    B = (-16, 0, -18, -2)
    et = (5.4, 10.6, h + 1.2, h + 6)
    f2, f3 = (3, 6.6, 4.2, 8.6), (9.4, 13, 4.2, 8.6)
    for c, fs in (("S", [f2, f3]), ("E", [(5, 9, 4.2, 8.6)]), ("O", [(6, 10, 4.2, 8.6)])):
        with cote(m, c, *B) as L:
            m.mur("Stone", 0, L, 0, h - 1, 1.1, fs)
            m.soubassement(0, L, 2)
            for f in fs:
                m.fenetre(*f, 1.1, fleurs=c == "S")
            m.poutre("Wood", (-.3, 0, h - .6), (L + .3, 0, h - .6), .95, .95, g=.04)
            if c == "S":
                m.pignon("Wall", 0, L, h - .2, 27)
                m.pans(2.6, L - 2.6, h - .1, h + 6.4, [et], "courbe", bords=False, bas=False)
                m.fenetre(*et, applique=True, carreaux=(3, 3), fleurs=True)
                m.poutre("Wood", (L / 2, -.1, h + 6.4), (L / 2, -.1, 26), .5, .8, haut=(1, 0, 0))
    m.chaine(-15.4, -17.4, 0, h - 1.2), m.chaine(-.6, -17.4, 0, h - 1.2)
    with m.a(-8, 0, 0, 90):
        m.deux_pans(-18, 5, -8, 8, h - .2, 27, 2, 1.9)
    # galerie d'angle
    m.versant((0, -9.6, 9.6), (17.4, -9.6, 9.6), (17.4, -1.6, 13.2), (0, -1.6, 13.2), 1.8, 2)
    m.bx("StoneB", 0, -8.6, 0, 16.4, 6.8, .5), m.col((8.2, -5.2, .2), (16.4, 6.8, .6))
    for x in (5.2, 10.6, 16):
        m.poutre("Wood", (x, -8.4, .4), (x, -8.4, 9.6), .75, g=.04, col=True)
        m.poutre("Wood", (x, -8.4, 7), (x - 2, -8.4, 9.5), .4)
        m.poutre("Wood", (x, -8.4, 7), (x + (2 if x < 16 else 0), -8.4, 9.5), .4)
        m.pierre("Stone", (x, -8.4, .5), (1.5, 1.5, 1))
    m.poutre("Wood", (0, -8.4, 9.7), (17, -8.4, 9.7), .7, .8, col=True)
    m.banc(13.4, -3.4, 4.6, 0, True, .5)
    m.tonneau(1.6, -4, .5), m.panier(13, -3.4, 2.6, "Fleur", .7)
    with m.a(8, -8.6, 9.2):
        m.falot(1.2)
    # lucarne à fronton
    with m.a(9.5, -2.2, 0):
        f = (-1.7, 1.7, 15.6, 19)
        m.mur("Wall", -2.6, 2.6, 13.6, 20, 5, [f]), m.col((0, 2.5, 16.8), (5.2, 5, 6.4))
        m.fenetre(*f), m.pignon("Wall", -2.6, 2.6, 20, 23, 4)
        with m.a(0, 0, 0, 90):
            m.deux_pans(0, 7, -2.6, 2.6, 20, 23.2, 1, 1, rang=1.4, larg=1.5, chevrons=False)
    m.cheminee(-13, 9.6, 20, 34, 3.4, 3)
    m.buches(4, 16.6, 9, 5, 2.2)
    m.touffe("Foliage", (-17.4, -14, .1), 1.7, 46, 1.1, 1.0)
    for i in range(12):
        m.fleur((-17.8 + m.u(-1, 1), -14.6 + m.u(-1.2, 1), m.u(1, 2.1)), .24)
    m.tonneau(-17.8, -8)
    dalles(m, [(7, -11, 1.4), (6.4, -14, 1.2), (7.4, -17, 1.3)])
    m.point("banc", 13, -5.4, .5)


# ================================================================================================= 4. maison au perron
@modele("maison_perron", "Maison de pierre des champs : cave voûtée à porte barrée (une porte fermée qui intrigue), perron de pierre, chaume à croupes.",
        dict(Accent=(118, 96, 58), Stone=(186, 172, 146), _alias=ALIAS_CHAUME))
def perron(m):
    m.deforme = penche(20, .6, 15, .25, 11)
    A, h, e = (-14, 14, -10, 10), 22, 9
    m.masse = True
    m.col((0, 0, h / 2), (28, 20, h))
    po, ca = (17, 21.6, e, e + 8.6), (4, 9.4, 0, 6.2)
    fs = [(4.6, 8.6, e + 3.4, e + 8), (11, 14.4, e + 3.4, e + 8)]
    with cote(m, "S", *A) as L:
        m.mur("Stone", 0, L, 0, h, 1.4, [po, ca] + fs)
        m.soubassement(0, L, 2.4, .6, sauf=[ca[:2]])
        m.porte(*po, 1.4, lanterne=True)
        for f in fs:
            m.fenetre(*f, 1.4, fleurs=True)
        # porte de cave : arc de claveaux, planches noircies, barre et chaîne
        cx, r = 6.7, 2.7
        for i in range(9):
            a = math.pi * i / 8
            with m.a(cx + (r + .55) * math.cos(a), -.05, 3.5 + (r + .55) * math.sin(a), 0, Matrix.Rotation(math.pi / 2 - a, 4, "Y")):
                m.bx("StoneB", -.56, -.35, -.55, 1.12, .8, 1.15 + (.25 if i == 4 else 0), .04)
        for s in (-1, 1):
            for k in range(3):
                m.bx("StoneB", cx + s * (r + .55) - .6, -.35, k * 1.2, 1.2, .8, 1.14, .04)

        def cave(v):        # gonds en (ca[0], .55)
            for i in range(5):
                v.bx("Wood", i * 1.08, 0, 0, 1.02, .3, 6.1)
            v.bx("Wood", .02, .28, .02, 5.36, .1, 6.06)
            v.poutre("WoodB", (-.1, -.2, 2.3), (5.5, -.2, 2.5), .35, .65, g=.04)
            for i in range(12):
                v.anneau("Trim", (.6 + i * .37, -.43 - .06 * (i % 2), 3.3 - .7 * math.sin(math.pi * i / 11)), .2, .055, 7, 4, "Y" if i % 2 else "Z")
            v.bc("Trim", 2.7, -.45, 2.35, .7, .3, .85)
        m.vantail("cave_barree", ca[0], .55, 0, 5.4, 6.1, 1, cave, ouvrable=False)
        # perron : palier et volée vers la droite
        m.bx("Stone", 15.4, -5, 0, 7.6, 5, e - .1), m.bx("StoneB", 15.2, -5.2, e - .3, 8, 5.2, .3)
        n = 9
        for i in range(n):
            z = e - (i + 1) * e / (n + 1)
            m.col((23.75 + i * 1.5, -2.5, (z - .3) / 2), (1.5, 4.6, z - .3))
            m.bx("Stone", 23 + i * 1.5, -4.8, 0, 1.51, 4.6, z - .28), m.bx("StoneB", 22.95 + i * 1.5, -5.05, z - .3, 1.75, 4.9, .3, .03)
        m.col((19.2, -2.5, e / 2), (7.6, 5, e)), m.col_rampe((23 + n * 1.5 + .6, -2.6, 0), (23, -2.6, e), 4.6)
        for a, b in (((15.6, -4.8, e), (22.8, -4.8, e)), ((22.8, -4.8, e), (23 + n * 1.5, -4.8, .9))):
            a, b = (m.T.inverted() @ (m.T @ type(m.T.translation)(q)) for q in (a, b))
            k = 5 if b.x > 30 else 3
            for i in range(k + 1):
                p = a.lerp(b, i / k)
                m.poutre("Wood", tuple(p), (p.x, p.y, p.z + 3.4), .34)
            m.poutre("Wood", (a.x, a.y, a.z + 3.4), (b.x, b.y, b.z + 3.4), .3, .4, col=True)
            m.poutre("Wood", (a.x, a.y, a.z + 1.8), (b.x, b.y, b.z + 1.8), .2, .3, col=True)
        m.tonneau(24.6, -6.6), m.panier(16.6, -4, e, "Fleur", .8)
    for c, fs in (("E", [(8, 12, e + 3.4, e + 8)]), ("N", [(5, 9, e + 3.4, e + 8), (19, 23, e + 3.4, e + 8)]), ("O", [(4, 8, e + 3.4, e + 8), (12, 14.4, 3, 5.6)])):
        with cote(m, c, *A) as L:
            m.mur("Stone", 0, L, 0, h, 1.4, fs)
            m.soubassement(0, L, 2.4, .6)
            for f in fs:
                m.fenetre(*f, 1.4, volets="Accent" if f[3] > 8 else None)
            if c in "EO":
                m.pignon("Stone", 0, L, h, 36, 1.2, coupe=29)
                m.fenetre(L / 2 - 1.6, L / 2 + 1.6, h + .8, h + 4.2, volets=None, applique=True, carreaux=(2, 2))
    for x in (-13.4, 13.4):
        m.chaine(x, -9.4, 0, h - 3)

    def hf(x, y):
        o = 1.7 * math.exp(-((x - 5.3) / 3.4) ** 2) * max(0, min(1, (-y - 5) / 5))
        return smin(37 - 1.22 * math.hypot(y, .9), 39.5 - 1.7 * max(0, abs(x) - 8.5), 3) + o
    m.chaume(17.4, 13, hf, 32, 18)
    m.crete(hf, -9, 9)
    m.cheminee(8.5, 3.5, 29, 40, 3.4, 3.2)
    # vigne grimpante
    for k in range(3 if not m.lod else 1):
        P = [(-13.9 + .3 * k, -10.4, 0)]
        for i in range(8):
            P.append((P[-1][0] + m.u(-.2, 1.1), -10.45, P[-1][2] + 2.1))
        m.tube("Wood", P, lambda t: .22 * (1 - .7 * t), 5)
        for p in P[2:]:
            for _ in range(9 if not m.lod else 3):
                m.feuille("Foliage", (p[0] + m.u(-1.3, 1.3), -10.55 - m.u(0, .3), p[2] + m.u(-1.2, 1.2)), (m.u(-1, 1), -.4, m.u(-1, .2)), (0, -1, .3), m.u(.7, 1.2), .85)
    m.point("perron", 6, -13, e), m.point("cave_fermee", -7.3, -13, 0)


# ================================================================================================= 5. chaumière ronde
@modele("maison_ronde", "Chaumière ronde de l'apicultrice : cône de chaume, porche en œil, rang de ruches, jardin de fleurs.",
        dict(Wall=(238, 222, 188), Accent=(196, 146, 62), _alias=ALIAS_CHAUME))
def ronde(m):
    m.deforme = penche(11, .3, 12, .25, 15)
    n, R, h = 12, 10, 13
    w = 2 * R * math.tan(math.pi / n)
    m.masse = True
    [m.col((0, 0, 7.25), (w, 2 * R, 14.5), 30 * i) for i in range(n // 2)]
    for i in range(n):
        with m.a(0, 0, 0, 360 * i / n):
            with m.a(-w / 2, -R):
                fen = i in (1, 4, 8, 11)
                o = [(.45, w - .45, .4, 8.9)] if i == 0 else [(1.0, w - 1.0, 4, 8)] if fen else []
                m.mur("Wall", 0, w, 0, h + 1.5, .9, o)
                if i:
                    m.soubassement(0, w, 2.4)
                    if fen:
                        m.fenetre(*o[0], .9, fleurs=i in (1, 11), carreaux=(2, 2))
                else:
                    m.porte(*o[0], .9, lanterne=False)
                m.poutre("Wood", (0, .05, 0), (0, .05, h), .65, .6, g=.04)

    def hf(x, y):
        o = 2.6 * math.exp(-(x / 3.4) ** 2) * max(0, min(1, (-y - 6) / 5))
        return 31 - 1.42 * math.hypot(x, y, 1.6) + .35 * math.sin(math.atan2(y, x) * 3) + o
    m.chaume(13.2, 13.2, hf, 24, 24, 1.8, 13.1, fond=3.6)
    # bouquet de faîte lié
    m.col((0, 0, 29.4), (3, 3, 4.6))
    m.tour("Paille", [(2.5, 27.2), (1.7, 28.9), (.8, 29.9), (.55, 30.6), (.95, 31.9), (.2, 32.2)], 12)
    m.anneau("Wood", (0, 0, 30.5), .62, .13, 10, 5), m.anneau("Wood", (0, 0, 28.7), 1.75, .1, 12, 4)
    for s in (-1, 1):   # porche
        m.poutre("Wood", (s * 3.1, -13.4, 0), (s * 2.9, -13, 10.4), .6, g=.05, col=True)
        m.poutre("Wood", (s * 3, -13.2, 10), (s * 3, -9.6, 10.2), .5, col=True)
    m.poutre("Wood", (-3.6, -13.1, 10.3), (3.6, -13.1, 10.3), .6, .7, arc=.5, col=True)
    with m.a(0, -13.1, 10.2):
        m.falot(1.15)
    m.cheminee(5.2, 5.2, 18, 31, 3, 2.8, 1)
    # rucher sous auvent
    with m.a(-15.5, -6, 0, 62):
        for x in (-5.2, 0, 5.2):
            m.poutre("Wood", (x, .9, 0), (x, .9, 6.6), .4), m.poutre("Wood", (x, -1, 0), (x, -1, 5.4), .4)
        m.bc("WoodB", 0, 0, 2.3, 11.4, 2.3, .3)
        m.versant((-6.2, -2.2, 4.9), (6.2, -2.2, 4.9), (6.2, 1.8, 7.1), (-6.2, 1.8, 7.1), 1.4, 1.6, cle="WoodB", cle2="WoodB")
        for x in (-3.9, -1.3, 1.3, 3.9):
            ruche(m, x, 0, 2.5, .95)
        m.col((0, 0, 2.2), (11.4, 2.4, 4.4))
    for x, y, r in ((7.6, -13.4, 1.6), (11.4, -9.4, 1.4), (-6.6, -14, 1.3)):
        m.touffe("Foliage", (x, y, .1), r, 34, 1.1, .8)
        for i in range(14 if not m.lod else 4):
            m.fleur((x + m.u(-r, r) * .9, y + m.u(-r, r) * .8 - .3, m.u(.9, 1.9)), .26, "Accent" if i % 3 == 0 else "Fleur")
    dalles(m, [(0, -15.6, 1.4), (.7, -18.4, 1.3), (-.2, -21.2, 1.2)])
    m.banc(6.2, -11.4, 4.2, 28)
    m.point("ruches", -12, -9, 0), m.point("banc", 7, -13, 0)


# ================================================================================================= 6. maison des tisserands
@modele("maison_tisserands", "Maison des tisserands : longue galerie de séchage sous l'avant-toit, étoffes teintes, cuves de teinture, escalier dehors.",
        dict(BARDEAU, Roof=((118, 100, 84), "Wood", "bois"), Wall=(214, 182, 150), Accent=(74, 96, 134), AccentB=(182, 74, 58), Cloth=(222, 186, 92), _alias=ALIAS_BARDEAU))
def tisserands(m):
    m.deforme = penche(15, .7, 20, .28, 21)
    A, h1, h = (-18, 18, -6, 9), 13, 25.5
    m.masse = True
    m.col((0, 1.5, h / 2 + .5), (36, 15, h + 1))
    po = (8, 12.8, .4, 8.8)
    fs = [(2, 6, 4, 8.4), (16, 20, 4, 8.4), (22, 26, 4, 8.4), (29, 33, 4, 8.4)]
    with cote(m, "S", *A) as L:
        m.mur("Stone", 0, L, 0, h1, 1.1, [po] + fs)
        m.soubassement(0, L, 2.2, sauf=[po[:2]])
        m.porte(*po, 1.1)
        for f in fs:
            m.fenetre(*f, 1.1)
        fh = [(5, 9, h1 + 3.6, h1 + 8), (16, 20.8, h1 + .4, h1 + 8.6), (27, 31, h1 + 3.6, h1 + 8)]
        m.mur("Wall", 0, L, h1, h + 2, .9, fh)
        m.pans(0, L, h1, h, fh, "croix")
        for f in (fh[0], fh[2]):
            m.fenetre(*f, .9)
        m.porte(*fh[1], .9, lanterne=False, seuil=False, nom=None)
    for c, f0, mo in (("E", [(5, 9)], "grille"), ("N", [(5, 9), (15, 19), (27, 31)], "echarpe"), ("O", [(6, 10)], "grille")):
        with cote(m, c, *A) as L:
            f1 = [(a, b, 4, 8.4) for a, b in f0]
            f2 = [(a, b, h1 + 3.6, h1 + 8) for a, b in f0]
            m.mur("Stone", 0, L, 0, h1, 1.1, f1), m.soubassement(0, L, 2.2)
            m.mur("Wall", 0, L, h1, h, .9, f2)
            m.pans(0, L, h1, h, f2, mo)
            for f in f1 + f2:
                m.fenetre(*f, .9)
            if c in "EO":
                m.pignon("WoodB", 0, L, h, 38, .8, xf=L / 2)
                for i in range(1, 9):
                    x = L * i / 9
                    m.poutre("Wood", (x, -.05, h), (x, -.05, lerp(h, 37.4, 1 - abs(x / L - .5) * 2)), .16, .28, haut=(1, 0, 0))
    for x in (-17.4, 17.4):
        m.chaine(x, -5.4, 0, h1 - .4)
    # galerie
    m.bx("WoodB", -18, -12, h1 - .5, 36, 6, .4), m.col((0, -9, h1 - .5), (36, 6, .8))
    m.poutre("Wood", (-18.4, -11.6, h1 - 1), (18.4, -11.6, h1 - 1), .8, .9, g=.04)
    for i in range(6):
        x = lerp(-17.5, 17.5, i / 5)
        m.poutre("Wood", (x, -11.6, 0), (x, -11.6, h - 3.3), .8, g=.04, col=True)
        m.pierre("Stone", (x, -11.6, .5), (1.7, 1.7, 1.1))
        m.poutre("Wood", (x, -11.6, h - 6), (x + (2 if i < 5 else -2), -11.6, h - 3.4), .4, arc=.2)
        m.poutre("Wood", (x, -12.4, h1 - .9), (x, -5.8, h1 - .9), .5, .7)
    m.poutre("Wood", (-18.6, -11.6, h - 3.2), (18.6, -11.6, h - 3.2), .7, .8)
    m.garde_corps((-10.5, -11.8), (17.6, -11.8), 3.4, h1 - .1, croix=True)
    # étoffes qui sèchent
    for i, cle in enumerate(("AccentB", "Cloth", "Accent", "AccentB", "Cloth", "AccentB")):
        x, wd, lg = -8.6 + i * 4.3, m.u(2.6, 3.4), m.u(6.4, 9.6)
        k = 6 if not m.lod else 2
        g = [[(x + wd * (a / k - .5) + .1 * math.sin(b), -12.15 - .25 * math.sin(a * 1.9 + i) * b / 4 - .25, h1 + 3.6 - lg * b / 4) for a in range(k + 1)] for b in range(5)]
        P = [p for r in g for p in r]
        F = [(b * (k + 1) + a, (b + 1) * (k + 1) + a, (b + 1) * (k + 1) + a + 1, b * (k + 1) + a + 1) for b in range(4) for a in range(k)]
        m.toile(cle, P, F)
    m.escalier((-23.8, -9, 0), (-14.4, -9, h1), 3.6, 13)
    m.deux_pans(-18, 18, -10.8, 10.2, h - 2.4, 39, 2, 2, yf=1.5)
    m.cheminee(12, 4, 32, 44, 3.4, 3)
    # cuves de teinture
    for x, y, cle in ((-3, -17, "AccentB"), (1.6, -18.4, "Accent"), (5.8, -16.8, "Cloth")):
        m.tour("WoodB", [(1.5, 0), (1.85, 2.5), (1.65, 2.5), (1.6, 2.0)], 12, x, y)
        m.tour(cle, [(1.62, 2.12), (.02, 2.16)], 12, x, y, bouchons=False)
        m.col((x, y, 1.25), (3.1, 3.1, 2.5))
        for q in (.5, 2.0):
            m.tour("Trim", [(1.53 + .13 * q, q - .1), (1.57 + .13 * q, q), (1.53 + .13 * q, q + .1)], 12, x, y, bouchons=False)
    m.poutre("WoodB", (1.2, -18.8, .8), (3, -17.4, 5.6), .16)
    m.point("cuves", 0, -14.6, 0), m.point("galerie", 0, -9, h1)


# ================================================================================================= 7. grande ferme
@modele("maison_grande_ferme", "Grande ferme : logis à colombage sous bardeaux, longue grange de chaume à porte charretière, palan à foin, cour close, meule.",
        dict(BARDEAU, Accent=(104, 124, 72), Wall=(230, 198, 142), Paille=(200, 164, 98), _alias=dict({k: "Paille" if v == "Foliage" else v for k, v in ALIAS_BARDEAU.items() if k != "Paille"}, Foliage="Paille")))
def ferme(m):
    m.deforme = penche(15, .8, 40, .3, 31)
    A, h1, h = (-36, -12, -9, 11), 13, 24
    m.masse = True
    m.col((-24, 1, h / 2), (24, 20, h))
    # grange pleine, sauf un renfoncement de 4,5 studs derrière la porte charretière
    m.col((8, 4.25, 7.75), (40, 17.5, 15.5)), m.col((-5.5, -6.75, 7.75), (13, 4.5, 15.5)), m.col((20.5, -6.75, 7.75), (15, 4.5, 15.5)), m.col((7, -6.75, 14.9), (12, 4.5, 1.6))
    po, fs = (9.6, 14.4, .5, 9), [(3, 7, 4.2, 8.6), (17, 21, 4.2, 8.6)]
    for c, f1, mo in (("S", [po] + fs, "croix"), ("O", [(4, 8, 4.2, 8.6), (12, 16, 4.2, 8.6)], "courbe"), ("N", [(4, 8, 4.2, 8.6), (15, 19, 4.2, 8.6)], "grille"), ("E", [], "echarpe")):
        with cote(m, c, *A) as L:
            m.mur("Stone", 0, L, 0, h1, 1.2, f1), m.soubassement(0, L, 2.2, sauf=[po[:2]] if c == "S" else [])
            f2 = {"S": [(3, 7, h1 + 3.4, h1 + 8), (10, 14, h1 + 3.4, h1 + 8), (17, 21, h1 + 3.4, h1 + 8)], "O": [(8, 12, h1 + 3.4, h1 + 8)]}.get(c, [])
            m.mur("Wall", 0, L, h1, h, .9, f2)
            m.pans(0, L, h1 - .3, h, f2, mo)
            for f in f1 + f2:
                if f == po:
                    m.porte(*f, 1.2)
                else:
                    m.fenetre(*f, fleurs=c == "S" and f[2] > 12)
            if c in "EO":
                m.pignon("Wall", 0, L, h, 38.6)
                m.pans(3, L - 3, h, h + 6, [(8, 12, h + 1, h + 5)], "epi", bords=False, bas=False)
                m.fenetre(8, 12, h + 1, h + 4.8, applique=True)
                m.poutre("Wood", (L / 2, -.1, h + 6), (L / 2, -.1, 37.6), .5, .8, haut=(1, 0, 0))
    for x in (-35.4, -12.6):
        m.chaine(x, -8.4, 0, h1 - .6)
    m.deux_pans(-36, -12, -9, 11, h, 39, 2.2, 2)
    m.cheminee(-31, 5, 31, 45, 3.8, 3.4), m.cheminee(-16, 5.4, 33, 43.6, 3, 3, 1)
    # grange : soubassement de pierre, planches, porte charretière, trappe à foin
    B = (-12, 28, -9, 13)
    pc = (13, 25, 0, 14)
    for c in "SEN":
        with cote(m, c, *B) as L:
            o = [pc] if c == "S" else []
            m.mur("Stone", 0, L, 0, 5, 1.2, [(pc[0], pc[1], 0, 5)] if o else []), m.soubassement(0, L, 1.6, sauf=[pc[:2]] if o else [])
            m.mur("WoodB", 0, L, 5, 15.5 if c != "E" else 14, .8, [(pc[0], pc[1], 5, 14)] if o else [])
            n = int(L / 2)
            for i in range(n + 1):
                x = L * i / n
                if not (o and pc[0] - .3 < x < pc[1] + .3) and not m.lod:
                    m.poutre("Wood", (x, -.04, 5), (x, -.04, 14), .16, .26, haut=(1, 0, 0))
            for x in (0.4, L / 3, L * 2 / 3, L - .4):
                if not (o and pc[0] < x < pc[1]):
                    m.poutre("Wood", (x, -.15, 0 if x in (.4, L - .4) else 5), (x, -.15, 14.4), .7, .7, haut=(1, 0, 0), g=.04)
            m.poutre("Wood", (0, -.1, 5), (pc[0] if o else L, -.1, 5), .7, .8, g=.04)
            if o:
                m.poutre("Wood", (pc[1], -.1, 5), (L, -.1, 5), .7, .8, g=.04)
                for x in (pc[0] - .4, pc[1] + .4):
                    m.poutre("Wood", (x, -.1, 0), (x, -.1, 14.6), 1.0, g=.05)
                m.poutre("Wood", (pc[0] - 1.4, -.1, 14.6), (pc[1] + 1.4, -.1, 14.6), 1.1, 1.2, g=.05)
                m.bx("Wood", pc[0], 4.5, 0, 12, .2, 14), m.bx("Wood", pc[0], .9, 14, 12, 3.8, .2)
                m.bx("Wood", pc[0] - .2, .9, 0, .2, 3.8, 14), m.bx("Wood", pc[1], .9, 0, .2, 3.8, 14)
                for s in (-1, 1):   # vantaux ouverts vers l'extérieur
                    def grand(v, s=s):
                        for i in range(5):
                            v.bx("Accent", (.05 + i * 1.18) if s < 0 else -(.05 + i * 1.18) - 1.12, -.25, .3 + v.u(0, .1), 1.12, .25, 13.3)
                        v.bx("Accent", .05 if s < 0 else -5.9, 0, .4, 5.85, .08, 13.1)
                        for z in (2.3, 7.3, 12.3):
                            v.bx("WoodB", .1 if s < 0 else -5.8, -.45, z, 5.7, .22, .7)
                        v.poutre("WoodB", (-.4 * s, -.4, 2.7), (-5.5 * s, -.4, 12.1), .22, .6)
                    m.vantail("grange_gauche" if s < 0 else "grange_droite", pc[0] if s < 0 else pc[1], -.3, 0, 5.95, 13.6, s, grand, 128, True, 6, 13.6, vers=-s)
                m.touffe("Paille", (17, 2.4, 0), 2.6, 90, 1.5, 1.0), m.touffe("Paille", (21.6, 3, 0), 2.2, 60, 1.5, .9)
            if c == "E":
                m.pignon("WoodB", 0, L, 14, 31, .8, coupe=23)
                m.bx("Trim", 8.6, -.1, 15.4, 4.8, .3, 5)
                for x in (8.4, 13.6):
                    m.poutre("Wood", (x, -.2, 15.2), (x, -.2, 20.8), .5)
                m.poutre("Wood", (8, -.2, 20.8), (14, -.2, 20.8), .5), m.poutre("Wood", (8, -.2, 15.2), (14, -.2, 15.2), .5)
                m.poutre("Wood", (11, 1, 22), (11, -5.4, 22), .6, .8)
                m.tube("Paille", [(11, -5, 21.6), (11.1, -5, 15), (11, -5, 9)], .08, 4)
                m.anneau("Trim", (11, -5, 21.2), .45, .14, 10, 5, "X")
                m.touffe("Paille", (11, -5, 6.6), 1.5, 60, 1.2, .9), m.touffe("Paille", (11, -.4, 15.4), 1.5, 40, 1.2, .5)

    def hg(x, y):
        o = 2.4 * math.exp(-((x + 1) / 6) ** 4) * max(0, min(1, (-y - 5) / 6))
        return smin(33 - 1.2 * math.hypot(y, .9), 35 - 1.6 * max(0, x - 13), 3) + o
    m.mat["Chaume"] = ((182, 150, 100), "Grass", "chaume")
    with m.a(8, 2):
        m.chaume(23, 14, hg, 38, 18, cle="Paille", dessous=True)
        m.crete(hg, -19.5, 13.5, cle="Paille")
    # cour : clôture, meule de foin, abreuvoir, charrette
    m.palissade([(-36, -11), (-36, -30), (-20, -30)], 3.4), m.palissade([(-8, -30), (28, -30), (28, -10)], 3.4)
    with m.a(19, -22):
        m.tour("Paille", [(4.0, 0), (4.6, 2), (4.2, 5), (2.6, 8), (.6, 9.8), (.1, 10.2)], 14, module=lambda a, t, z: 1 + .06 * math.sin(a * 5 + z))
        m.poutre("Wood", (0, 0, 9), (.2, 0, 12), .35)
        m.touffe("Paille", (0, 0, .2), 5, 50, 1.4, .25)
        m.col((0, 0, 3), (7.2, 7.2, 6)), m.col((0, 0, 3), (7.2, 7.2, 6), 45), m.col((0, 0, 7.5), (4, 4, 3))
        m.echelle((-5.4, -1.4, 0), (-2.6, -.4, 7.4), 1.5, 6)
    m.col((-28, -20, .9), (7, 2.6, 1.8)), m.bc("StoneB", -28, -20, .9, 7, 2.6, 1.8, g=.08), m.bc("Trim", -28, -20, 1.75, 6.2, 1.8, .14)
    m.tonneau(-34, -11), m.sac(-21, -11), m.sac(-19.6, -11.6, 0, .9), m.caisse(-10.4, -11.4, 0, plein="Fleur")
    m.point("cour", 0, -20, 0), m.point("grange", 7, -11, 0)


# ================================================================================================= 8. maison au pigeonnier
@modele("maison_pigeonnier", "Maison du potier : corps bas à croupes, tour-pigeonnier penchée, appentis ouvert garni de pots, four de cuisson bombé.",
        dict(BARDEAU, Roof=((150, 92, 66), "Wood", "bois"), RoofB=((122, 74, 56), "Wood", "bois"), Wall=(236, 218, 186), Accent=(68, 112, 92), 
             _alias=dict(ALIAS_BARDEAU, Cuivre="Wood")))
def pigeonnier(m):
    A, h = (-5, 21, -8, 9), 12.5
    base = penche(12, .4, 18, .25, 41)

    def d(p):
        q = base(p)
        if p.x < -4.9:
            q.x -= .03 * max(0, p.z - 8)     # la tour penche un peu vers l'ouest
        return q
    m.deforme = d
    m.masse = True
    m.col((8, .5, 6.25), (26, 17, 12.5)), m.col((-10.5, -1, 10.6), (11, 11, 21.2)), m.col((-10.5, -1, 27.1), (11, 11, 11.8))
    po, fs = (4, 8.8, .5, 9), [(11.4, 15.4, 4, 8.4), (18.6, 22.6, 4, 8.4)]
    for c, ff in (("S", [po] + fs), ("E", [(6.5, 10.5, 4, 8.4)]), ("N", [(5, 9, 4, 8.4), (14, 18, 4, 8.4)])):
        with cote(m, c, *A) as L:
            m.mur("Wall", 0, L, 0, h, 1, ff), m.soubassement(0, L, 2.6, sauf=[po[:2]] if c == "S" else [])
            m.pans(0, L, 2.6, h, [(o[0], o[1], 0 if o == po else o[2], o[3]) for o in ff], "echarpe", bas=False)
            for f in ff:
                m.porte(*f) if f == po else m.fenetre(*f, fleurs=c == "S")
    m.croupe(-8, 21, -8, 9, h, 25.5, 2.2, 9)
    m.cheminee(15.5, 3, 19, 30, 3.4, 3)
    # tour-pigeonnier
    T, ht = (-16, -5, -6.5, 4.5), 33
    for c in "SENO":
        with cote(m, c, *T) as L:
            f = {"S": [(3.6, 7.4, 4, 8.2), (4, 7, 15, 18.6)], "O": [(4, 7, 9.5, 13)]}.get(c, [])
            m.mur("Stone", 0, L, 0, 21, 1.2, [o for o in f]), m.soubassement(0, L, 2.4, .6)
            for o in f:
                m.fenetre(*o, volets="Accent" if o[3] < 10 else None)
            m.poutre("Wood", (-.5, -.1, 21.2), (L + .5, -.1, 21.2), 1.1, 1.0, g=.04)
            m.mur("Wall", 0, L, 21.5, ht, .9), m.pans(0, L, 21.6, ht, [], "grille", pas=9, mi=24.6)
            m.bx("WoodB", 1.2, -1.1, 24.9, L - 2.4, 1.2, .25)
            for r in range(3):       # boulins
                for i in range(5):
                    x, z = 1.9 + i * 1.8, 25.6 + r * 1.9
                    if not m.lod:
                        m.tour("Trim", [(.42, -.02), (.42, .06)], 8, x, 0, z + .5, m=Matrix.Rotation(math.pi / 2, 4, "X"))
                        m.bc("WoodB", x, -.35, z - .05, 1.1, .7, .12)
            if c in "SO" and not m.lod:   # pigeons posés
                for x in (2.6, 4.1, 8.2):
                    m.tour("StoneB", [(.05, 0), (.27, .2), (.24, .5), (.1, .72), (.15, .85), (.02, 1.0)], 7, x, -.7, 25.1)
                    m.bc("Trim", x - .32, -.7, 25.3, .5, .2, .1), m.bc("Fleur", x + .17, -.7, 25.95, .16, .07, .07)
    m.croupe(*T, ht, 45, 2.0, 7.5, 1.7, 1.8)
    m.poutre("Trim", (-10.5, -1, 45), (-10.5, -1, 49.4), .2)
    m.bc("Trim", -10.1, -1, 48.6, 2.2, .1, .8), m.poutre("Trim", (-11.9, -1, 48), (-9.1, -1, 48), .12)
    # appentis du potier et four
    with m.a(21, 0, 0, 90):
        m.versant((-8.6, -8.2, 8.6), (9.6, -8.2, 8.6), (9.6, 0, 12), (-8.6, 0, 12), 1.8, 2)
        for x in (-7.6, .5, 8.6):
            m.poutre("Wood", (x, -7.4, 0), (x, -7.4, 8.6), .7, g=.05, col=True)
        m.poutre("Wood", (-8, -7.4, 8.5), (9.2, -7.4, 8.5), .6, .7)
        m.col((0, -1, 4), (14, 1.7, 8))
        for z in (2, 4.4, 6.8):
            m.bc("WoodB", 0, -1, z, 14, 1.7, .22)
            for i in range(11 if not m.lod else 4):
                x = -6.3 + i * 1.25 if not m.lod else -5 + i * 3.2
                k, e = m.rng.choice(("Cuivre", "Cuivre", "StoneB", "Accent")), m.u(.8, 1.15)
                g = m.rng.randrange(3)
                if g == 0:
                    m.cruche(x, -1, z + .1, e, k)
                elif g == 1:
                    m.bol(x, -1, z + .1, .5 * e, k)
                else:
                    m.tour(k, [(.28, 0), (.55, .35), (.5, .8), (.3, 1.0), (.4, 1.2)], 9, x, -1, z + .1)
        m.tour("StoneB", [(1.0, 0), (1.0, .3), (.2, .35), (.2, 2.0), (.8, 2.05), (.8, 2.25)], 10, -2, -5)
        m.tour("Cuivre", [(.3, 0), (.6, .4), (.5, .9), (.62, 1.0)], 10, -2, -5, 2.25), m.tabouret(-2, -7)
    with m.a(25, -15):
        m.tour("Stone", [(4.2, 0), (4.1, 1.4), (4.3, 1.5)], 12, module=lambda a, t, z: 1 + .03 * math.sin(a * 5))
        m.tour("Cuivre", [(3.8, 1.5), (3.7, 3), (3.0, 4.6), (1.7, 5.7), (1.0, 6), (.95, 7.4), (1.15, 7.5), (.8, 7.6)], 14, module=lambda a, t, z: 1 + .02 * math.sin(a * 7 + z))
        for i in range(7):
            a = math.pi * i / 6
            m.bc("StoneB", 1.35 * math.cos(a), -3.75, 2.0 + 1.35 * math.sin(a), .75, 1.0, .75, g=.06)
        m.bc("Trim", 0, -3.72, 2.1, 1.9, .5, 1.6), m.bc("Glow", 0, -3.95, 1.95, 1.3, .15, .8)
        m.lumiere(0, -5, 2.4, 16, 1.2, (255, 150, 70)), m.col((0, 0, 3), (6, 6, 6)), m.col((0, 0, 2), (6.6, 6.6, 4), 45), m.point("fumee_four", 0, 0, 8)
        m.buches(5, -1, 5, 3)
    m.tonneau(-3, -9.6), m.sac(19.4, -9.8), m.caisse(16.4, -10, plein="Cuivre")
    m.point("tour_de_potier", 25, -4, 0)
