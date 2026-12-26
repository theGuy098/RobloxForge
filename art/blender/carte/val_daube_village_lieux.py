"""Lot 2 : lieux uniques du Val d'Aube : forge de Haldren, auberge, tour de la cloche fêlée, halle, moulin de Brèchemoulin."""
import math

import val_daube_village_outils as O
from val_daube_village_maisons import atre, cote, dalles, rideau, tapis
from val_daube_village_outils import BARDEAU, D, Matrix, Vector, lerp, penche, smin

MODELES = []


def modele(nom, notes, teintes=None, groupe=None, lod=True):
    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, notes=notes, teintes=teintes or {}, groupe=groupe or nom, lod=lod, lot="lieux"))
        return fn
    return deco


# ================================================================================================= forge de Haldren
FT = dict(Roof=((112, 98, 88), "Wood", "bois"), RoofB=((128, 104, 80), "Wood", "bois"), Stone=(166, 152, 132), Wall=(214, 194, 158),
          Accent=(62, 86, 92), AccentB=(150, 66, 48))
FX = (-18, 18, -13, 13)
FH1, FZ, FH2, FF = 14.6, 15.5, 27.5, 45


def _forge_def(m):
    m.deforme = penche(26, .5, 22, .22, 51)


@modele("forge_haldren", "Forge de Maître Haldren, lieu central de l'histoire : grande arche ouverte, cheminée géante, lanterneau rougeoyant, auge de source.",
        dict(FT, **O.LISSE, _alias=O.ALIAS_UNIQUE_BARDEAU))
def forge(m):
    _forge_def(m)
    x0, x1, y0, y1 = FX
    m.bx("StoneB", x0 + .5, y0 - .8, 0, 35, 26, .5), m.col((0, -.4, -.25), (36, 26.8, 1.5))
    arche, po = (19, 33, .5, 11.4), (5.6, 10.6, .5, 9.2)
    f1 = (12.6, 16.4, 4.4, 8.8)
    with cote(m, "S", *FX) as L:
        m.mur("Stone", 0, L, 0, FH1, 1.5, [arche, po, f1], "WallB")
        m.soubassement(0, L, 2.2, .55, sauf=[arche[:2], po[:2]])
        m.porte(*po, 1.5, ouverte=80), m.fenetre(*f1, 1.5, fleurs=True)
        cx, r = 26, 7
        for i in range(15):     # arc surbaissé en claveaux
            a = math.pi * (i + .5) / 15
            with m.a(cx + (r + .5) * math.cos(a), .3, 9.4 + (r + .5) * .42 * math.sin(a), 0, Matrix.Rotation(math.pi / 2 - a, 4, "Y")):
                m.bx("StoneB", -.78, -.75, -.7, 1.5, 1.7, 1.75 + (.5 if i == 7 else 0), .05)
        for s in (-1, 1):
            for k in range(6):
                m.bx("StoneB", cx + s * (r + .5) - (.95 if k % 2 else .75), -.45, .5 + k * 1.5, 1.9 if k % 2 else 1.5, 1.6, 1.44, .04)
        for x, a, b in ((cx, 0, .1),):
            m.poutre("Wood", (18.4, .75, 12.7), (33.6, .75, 12.7), 1.3, 1.2, g=.05)
    for c, fs in (("E", [(3, 6.4, 4.4, 8.6)]), ("N", [(3.6, 7.6, 5.4, 9.4), (13, 18.6, 5.4, 9.8)]), ("O", [(4, 8, 4.4, 8.6)])):
        with cote(m, c, *FX) as L:
            m.mur("Stone", 0, L, 0, FH1, 1.5, fs, "WallB"), m.soubassement(0, L, 2.2, .55)
            for f in fs:
                m.fenetre(*f, 1.5)
    for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
        m.chaine(x * .97, y * .96, 0, FH1 - .6, 2.0)
    # étage : colombage en léger encorbellement sur la place
    e = 1.4
    E = (x0, x1, y0 - e, y1)
    m.bx("Wood", x0 - .2, y0 - e - .1, FH1 - .6, 36.4, 1.1, 1.1)
    for i in range(12):
        x = lerp(x0 + .5, x1 - .5, i / 11)
        m.poutre("Wood", (x, y0 + .4, FH1 - 1.0), (x, y0 - e - .7, FH1 - 1.0), .75, .9, g=.03, fin=.8)
    et = {"S": [(4, 8, FZ + 3.4, FZ + 8), (11, 15, FZ + 3.4, FZ + 8), (25, 29, FZ + 3.4, FZ + 8)], "N": [(8, 12, FZ + 3.4, FZ + 7.8), (24, 28, FZ + 3.4, FZ + 7.8)],
          "E": [(18.5, 22, FZ + 3.4, FZ + 7.8)], "O": [(6, 10, FZ + 3.4, FZ + 8), (17, 21, FZ + 3.4, FZ + 8)]}
    for c, mo in zip("SENO", ("courbe", "echarpe", "grille", "croix")):
        with cote(m, c, *E) as L:
            m.mur("Wall", 0, L, FH1, FH2, 1, et[c], "WallB"), m.pans(0, L, FH1 + .2, FH2, et[c], mo)
            for f in et[c]:
                m.fenetre(*f, 1, fleurs=c == "S" and f[0] < 12)
            if c in "EO":
                m.pignon("Wall", 0, L, FH2, FF - .4, 1)
                m.pans(4, L - 4, FH2 + .1, FH2 + 7, [(L / 2 - 2, L / 2 + 2, FH2 + 1.8, FH2 + 6)], "epi", bords=False, bas=False)
                m.fenetre(L / 2 - 1.9, L / 2 + 1.9, FH2 + 1.9, FH2 + 5.9, applique=True, angle=18)
                m.poutre("Wood", (L / 2, -.1, FH2 + 7), (L / 2, -.1, FF - 1.4), .6, .9, haut=(1, 0, 0))
    m.deux_pans(x0, x1, y0 - e, y1, FH2, FF, 2.4, 2.4, rang=2.1, larg=2.4)
    # lanterneau de fumée au-dessus du foyer
    with m.a(7, -.7, FF - 1.6):
        for s in (-1, 1):
            m.bx("Glow", -3.4, s * 1.5 - .1, .6, 6.8, .2, 2)
            for i in range(6):
                m.poutre("Wood", (-3.6 + i * 1.44, s * 1.7, -.8), (-3.6 + i * 1.44, s * 1.7, 2.9), .42, .3)
            m.poutre("Wood", (-3.9, s * 1.7, 2.8), (3.9, s * 1.7, 2.8), .4), m.poutre("Wood", (-3.9, s * 1.7, .5), (3.9, s * 1.7, .5), .4)
        for s in (-1, 1):
            m.bx("WoodB", s * 3.6 - .15, -1.7, -.8, .3, 3.4, 3.8)
        m.deux_pans(-3.8, 3.8, -1.9, 1.9, 2.9, 5.4, .9, .7, rang=1.3, larg=1.4, chevrons=False, rives=False)
        m.lumiere(0, 0, 3, 18, 1, (255, 150, 70))
    # cheminée géante sur le mur est
    for z, w, d, h in ((0, 5, 9.6, 12), (12, 4.6, 8.4, 5), (17, 4.2, 7, 5)):
        m.bc("Stone", x1 + w / 2 - .6, 2, z + h / 2, w, d, h + .02, g=.1)
        m.biseau("StoneB", (x1 + w / 2 - .6, 2, z + h), (w + .5, d + .5, .5), .15)
        for _ in range(12 if not m.lod else 0):
            m.pierre("Stone", (x1 + w - .6, 2 + m.u(-.42, .42) * d, z + m.u(.6, h - .6)), (.6, m.u(1.2, 2.1), m.u(.8, 1.3)))
    m.cheminee(x1 + 1.5, 2, 22, 52, 4.2, 5.4, 3)
    m.col((x1 + 2, 2, 11), (5, 9.6, 22))
    # auvent de travail devant l'arche
    m.versant((.2, -21.4, 9.8), (18.8, -21.4, 9.8), (18.8, -14.5, 13.4), (.2, -14.5, 13.4), 1.9, 2.1)
    for x in (.9, 18):
        m.poutre("Wood", (x, -20.4, .3), (x, -20.4, 9.8), .95, g=.05), m.pierre("Stone", (x, -20.4, .5), (1.9, 1.9, 1.1))
        m.poutre("Wood", (x, -20.4, 7), (x + (2.6 if x < 5 else -2.6), -20.4, 9.6), .5, arc=.25), m.col((x, -20.4, 5), (1, 1, 10))
    m.poutre("Wood", (-.3, -20.4, 9.9), (19.2, -20.4, 9.9), .8, .9, g=.04)
    # enseigne : enclume et lanterne en fer
    with m.a(-2.2, -14.4, 13.4):
        m.poutre("Wood", (0, .2, 1), (0, -5, 1), .55, .7), m.poutre("Wood", (0, 0, -1.4), (0, -3, .8), .4, arc=-.3)
        for y in (-2, -4.2):
            m.poutre("Trim", (0, y, .8), (0, y, -.1), .08)
        with m.a(0, -3.1, -2.6, 90):
            m.biseau("WoodB", (0, 0, .9), (3.6, .3, 3.2), .12)
            for s in (-1, 1):
                enclume_plate(m, s)
    # auge de source sur le flanc ouest : le premier feu se trempe à l'eau de source
    with m.a(x0 - 2.2, -2, 0, 0):
        m.bc("StoneB", 0, 0, 1.3, 3.2, 9, 2.6, g=.08), m.bc("Accent", 0, 0, 2.63, 2.2, 8, .08)
        m.bc("Stone", 1.4, 3, 3.6, 1.6, 2.6, 7.2, g=.1), m.poutre("WoodB", (1.3, 3, 5.4), (-1.0, 3, 5.0), .6, .4)
        m.tube("Etain", [(-1.0, 3, 5.1), (-1.25, 3, 4.6), (-1.35, 3, 3.6), (-1.4, 3, 2.6)], .13, 6)
        m.seau(-2.6, -3), m.col((0, 0, 1.3), (3.2, 9, 2.6)), m.point("eau_de_source", -3.6, 0, 0)
    meule(m, 21.4, -11, 0, 90)
    m.buches(4, 15.6, 10, 5, 2.4)
    m.tonneau(-16.4, -16), m.tonneau(-14, -15.4, 0, .85, 2.1), m.caisse(-19.6, -13, 0, (2.4, 2, 1.8), 12)
    m.banc(-4.2, -15.4, 4.4), dalles(m, [(-9.8, -18.4, 1.4), (-9, -21.4, 1.3)])
    m.touffe("Foliage", (-20, -9, .1), 1.4, 34, 1.1, .8)
    m.point("devant_forge", 9, -23, 0), m.point("banc", -4.2, -17.4, 0), m.point("enseigne", -2.2, -17.5, 11)


def enclume_plate(m, s=1):
    """Silhouette d'enclume et de lanterne pour l'enseigne."""
    y = s * .2
    pts = [(-1.2, 1.5), (-.5, 1.2), (.9, 1.2), (.9, .85), (.35, .65), (.3, .25), (.7, 0), (-.55, 0), (-.2, .25), (-.2, .65), (-.6, .95)]
    n = len(pts)
    P = [(x, y + d, z + .1) for d in (-.07, .07) for x, z in pts]
    m.ajoute("Trim", P, [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)])
    m.tour("Glow", [(.02, 1.55), (.24, 1.7), (.3, 1.95), (.15, 2.25), (.02, 2.3)], 8, 0, y)


def meule(m, x, y, z=0.0, rz=0.0):
    """Meule à aiguiser à pédale."""
    with m.a(x, y, z, rz):
        for s in (-1, 1):
            m.poutre("Wood", (-1.7, s * .55, 0), (-1.4, s * .5, 2.7), .35), m.poutre("Wood", (1.7, s * .55, 0), (1.4, s * .5, 2.7), .35)
            m.poutre("Wood", (-1.8, s * .5, 2.6), (1.8, s * .5, 2.6), .3, .4)
        m.cyl("StoneB", (0, -.28, 2.9), (0, .28, 2.9), 1.35, n=20), m.cyl("Trim", (0, -.95, 2.9), (0, .8, 2.9), .12, n=8)
        m.poutre("Trim", (0, -.95, 2.9), (0, -.95, 2.2), .14), m.poutre("WoodB", (0, -.95, 2.2), (.6, -.9, .4), .14), m.poutre("WoodB", (-.9, -.9, .3), (1.2, -.9, .45), .4, .14)
        m.hexa("WoodB", [(-1.1, -.4, 1.5), (1.1, -.4, 1.5), (1.1, .4, 1.5), (-1.1, .4, 1.5)], [(-1.4, -.45, 2.1), (1.4, -.45, 2.1), (1.4, .45, 2.1), (-1.4, .45, 2.1)])
        m.col((0, 0, 2), (3.8, 1.8, 4))


def enclume(m, x, y, z, rz=0.0, e=1.0, billot=1.9):
    """Enclume de fer sur billot cerclé."""
    with m.a(x, y, z, rz):
        r = 1.15 * e
        m.tour("Wood", [(r * 1.12, 0), (r, .3), (r * .96, billot - .1), (r * .9, billot)], 12, module=lambda a, t, h: 1 + .04 * math.sin(a * 5))
        for q in (.4, billot - .35):
            m.tour("Trim", [(r * 1.03, q - .1), (r * 1.07, q), (r * 1.03, q + .1)], 12, bouchons=False)
        with m.a(0, 0, billot, e=e):
            m.biseau("Etain", (0, 0, .18), (1.7, 1.1, .36), .08), m.biseau("Etain", (0, 0, .55), (.95, .62, .5), .12)
            m.biseau("Etain", (.25, 0, 1.0), (1.9, .85, .46), .07)
            n = 8
            P = [(-.68 - 1.25 * t, .4 * math.sqrt(max(0, 1 - t)) * math.cos(a), 1.0 + .06 * t + .2 * math.sqrt(max(0, 1 - t)) * math.sin(a) * 1.05) for t in (0, .35, .65, .88, 1) for a in (math.tau * i / n for i in range(n))]
            m.ajoute("Etain", P, [(j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n) for j in range(4) for i in range(n)])
            m.bc("Trim", .95, 0, 1.235, .16, .16, .02)
        m.col((0, 0, (billot + e) / 2), (2.2 * e, 2 * e, billot + e))


def marteau(m, x, y, z, rz=0.0, e=1.0, lg=1.5, panne=1):
    with m.a(x, y, z, rz, e=e):
        m.cyl("WoodB", (0, 0, .16), (lg, 0, .16), .075, .1, 7), m.biseau("Trim", (0, 0, .2), (.34, .85, .36), .06)
        m.hexa("Trim", [(-.15, panne * .4, .06), (.15, panne * .4, .06), (.15, panne * .7, .16), (-.15, panne * .7, .16)] if panne > 0 else [(-.15, -.7, .16), (.15, -.7, .16), (.15, -.4, .06), (-.15, -.4, .06)],
               [(-.15, panne * .4, .34), (.15, panne * .4, .34), (.15, panne * .7, .24), (-.15, panne * .7, .24)] if panne > 0 else [(-.15, -.7, .24), (.15, -.7, .24), (.15, -.4, .34), (-.15, -.4, .34)])


def pinces(m, x, y, z, e=1.0):
    """Tenailles pendues, mâchoires en bas."""
    with m.a(x, y, z, e=e):
        for s in (-1, 1):
            m.tube("Trim", [(s * .22, 0, 0), (s * .1, 0, -1.1), (-s * .05, 0, -1.5), (-s * .2, 0, -1.8), (-s * .04, 0, -2.15)], .055, 5)


def epee(m, x, y, z, m0=None, e=1.0, cle="Etain"):
    """Épée courte, pointe en bas."""
    with m.a(x, y, z, m=m0, e=e):
        P = [(-.2, 0, 0), (0, -.06, 0), (.2, 0, 0), (0, .06, 0), (-.15, 0, -2.6), (0, -.05, -2.6), (.15, 0, -2.6), (0, .05, -2.6), (0, 0, -3.2)]
        m.ajoute(cle, P, [(0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (4, 5, 8), (5, 6, 8), (6, 7, 8), (7, 4, 8)])
        m.biseau("Trim", (0, 0, .08), (1.2, .22, .2), .05), m.cyl("Cuivre", (0, 0, .15), (0, 0, 1.0), .1, n=7), D.bille(m, "Trim", (0, 0, 1.12), .17, 8, m.T)


def soufflet(m, x, y, z, rz=0.0):
    """Grand soufflet à deux âmes sur bâti, levier et chaîne ; la buse regarde vers +X."""
    with m.a(x, y, z, rz):
        for sx in (-2.6, 1.6):
            for s in (-1, 1):
                m.poutre("Wood", (sx, s * 1.9, 0), (sx, s * 1.9, 6.6 if sx < 0 else 3.2), .45, g=.02)
            m.poutre("Wood", (sx, -1.9, 1.6), (sx, 1.9, 1.6), .4)
        m.poutre("Wood", (-2.6, -2.2, 6.5), (-2.6, 2.2, 6.5), .5)

        def poire(t):
            return 1.75 * math.sin(math.pi * min(1, .12 + t * .62)) ** .8 * (1 if t < .75 else 1 - .55 * (t - .75) / .25)
        n = 9
        for z0, k in ((1.9, 0), (2.9, .06), (4.2, .16)):
            P = []
            for i in range(n + 1):
                t = i / n
                X = -3.4 + 6 * t
                P += [(X, -poire(t), z0 + k * (n - i) * .6), (X, poire(t), z0 + k * (n - i) * .6)]
            Q = P + [(a, b, c + .2) for a, b, c in P]
            N = len(P)
            F = []
            for i in range(n):
                a = 2 * i
                F += [(a, a + 1, a + 3, a + 2), (N + a + 1, N + a, N + a + 2, N + a + 3), (a, a + 2, N + a + 2, N + a), (a + 1, N + a + 1, N + a + 3, a + 3)]
            F += [(0, N, N + 1, 1), (2 * n, 2 * n + 1, N + 2 * n + 1, N + 2 * n)]
            m.ajoute("WoodB", Q, F)
        for za, ka, zb, kb in ((2.1, 0, 2.9, .06), (3.1, .06, 4.2, .16)):       # cuir plissé
            for s in (-1, 1):
                plis = 4
                P, F = [], []
                for j in range(plis * 2 + 1):
                    for i in range(n + 1):
                        t = i / n
                        q = j / (plis * 2)
                        P.append((-3.4 + 6 * t, s * poire(t) * (.98 - .13 * (j % 2)), lerp(za + ka * (n - i) * .6, zb + kb * (n - i) * .6, q)))
                for j in range(plis * 2):
                    for i in range(n):
                        a = j * (n + 1) + i
                        f = (a, a + 1, a + n + 2, a + n + 1)
                        F.append(f if s < 0 else f[::-1])
                m.ajoute("Cuir", P, F)
            m.hexa("Cuir", [(-3.36, -.7, za + ka * 5.4), (-3.3, -.7, za + ka * 5.4), (-3.3, .7, za + ka * 5.4), (-3.36, .7, za + ka * 5.4)],
                   [(-3.36, -.7, zb + kb * 5.4), (-3.3, -.7, zb + kb * 5.4), (-3.3, .7, zb + kb * 5.4), (-3.36, .7, zb + kb * 5.4)])
        m.cyl("Trim", (2.4, 0, 2.9), (4.6, 0, 2.7), .5, .24, 10)
        m.poutre("Wood", (-5.0, 0, 6.2), (1.6, 0, 7.4), .4, .5)
        m.tube("Trim", [(-4.7, 0, 6.1), (-4.7, .02, 4.6), (-4.7, 0, 3.4)], .06, 4), m.cyl("WoodB", (-4.7, -.5, 3.3), (-4.7, .5, 3.3), .12, n=7)
        m.tube("Trim", [(-2.9, 0, 6.5), (-2.95, 0, 5.4)], .05, 4)
        m.col((-.6, 0, 3), (6.4, 4, 6))


@modele("forge_haldren_atelier", "Atelier : foyer et hotte, soufflet, grande enclume et petite enclume de gauchère, établi et lanternes à couture d'étain, table du maître, "
        "tablier au clou, étagère haute avec LA tasse d'enfant réparée à l'or (pièce `Or`, unique au jeu).",
        dict(FT, WoodB=(140, 104, 70), _alias=dict({k: v for k, v in O.ALIAS_INTERIEUR.items() if k != "Or"}, Accent="Cloth")), "forge_haldren", False)
def atelier(m):
    _forge_def(m)
    Z = .62
    m.bx("Charbon", 1.2, -11.4, .5, 15.2, 22.8, .1), m.bx("Sol", -16.4, -11.4, .5, 17.6, 22.8, .12)
    for i in range(6):      # dalles usées de l'atelier
        for j in range(8):
            m.bx("StoneB", 1.4 + i * 2.5, -11.2 + j * 2.85, .5, 2.4, 2.75, .13 + m.u(0, .04))
    with m.a(0, 0, Z):
        # ---- foyer contre le mur est
        with m.a(16.4, 2, 0, -90):
            m.bc("Stone", 0, -2.4, 1.4, 7.4, 4.8, 2.8, g=.06)
            for i in range(7):
                m.bc("StoneB", -3.2 + i * 1.07, -4.75, 2.95, 1.02, .8, .5, g=.03)
            for s in (-1, 1):
                for i in range(4):
                    m.bc("StoneB", s * 3.35, -.7 - i * 1.05, 2.95, .8, 1.0, .5, g=.03)
            m.bx("Charbon", -2.9, -4.3, 2.75, 5.8, 4.2, .25), m.bx("Charbon", -3.4, -.25, 2.8, 6.8, .3, 5)
            for i in range(60):
                a, q = m.u(0, math.tau), m.u(0, 1) ** .6
                x, y = 2.3 * q * math.cos(a), -2.3 + 1.6 * q * math.sin(a)
                m.pierre("Glow" if q < .62 and i % 4 else "Charbon", (x, y, 3.05 + .75 * (1 - q)), (m.u(.35, .7), m.u(.35, .6), m.u(.3, .55)), m.u(0, 90))
            for i in range(6):
                m.flamme(m.u(-.9, .9), -2.3 + m.u(-.5, .5), 3.6, m.u(.9, 1.8), m.u(.18, .3))
            m.poutre("Trim", (-1.4, -4.9, 3.4), (.3, -2.4, 3.9), .16), m.bc("Glow", .25, -2.5, 3.9, .3, .9, .18, 34)
            # hotte
            m.poutre("Wood", (-4.2, -4.6, 7.8), (4.2, -4.6, 7.8), .8, .9, g=.04)
            for s in (-1, 1):
                m.poutre("Wood", (s * 4, -4.6, 7.8), (s * 4, 0, 7.8), .7, .8), m.poutre("Wood", (s * 4, 0, 5), (s * 4, -3, 7.6), .5)
            m.hexa("WallB", [(-4.3, -5, 8.2), (4.3, -5, 8.2), (4.3, 0, 8.2), (-4.3, 0, 8.2)], [(-2.2, -2.8, 13.8), (2.2, -2.8, 13.8), (2.2, 0, 13.8), (-2.2, 0, 13.8)])
            for i in range(5):
                (pinces if i % 2 else lambda m, x, y, z, e: m.tube("Trim", [(x, y, z), (x, y, z - 1.7), (x + .25, y, z - 2.0)], .06, 5))(m, -3.2 + i * 1.6, -5.15, 7.8, .85)
            m.col((0, -2.4, 4), (7.6, 4.9, 8))
        m.lumiere(12.5, 2, 5, 36, 2.6, (255, 140, 60))
        soufflet(m, 13.4, -6.3, 0, 90)
        enclume(m, 7.6, -.6, 0, 200, 1.35), marteau(m, 7.9, -.8, 1.9 + 1.7, 60)
        enclume(m, 1.0, -6.6, 0, -20, .8, 1.55), marteau(m, .9, -6.5, 1.55 + 1.02, 150, .62, panne=-1)      # la petite, pour une gauchère
        m.tonneau(8.8, -4.9, 0, 1.4, 2.6), m.tour("Accent", [(1.2, 2.3), (.02, 2.32)], 12, 8.8, -4.9, bouchons=False)
        epee(m, 8.4, -4.9, 4.4, Matrix.Rotation(.12, 4, "Y"))
        # bac à charbon et lingots
        with m.a(13.2, 9.4):
            m.caisse(0, 0, 0, (3.4, 3, 1.9))
            for _ in range(34):
                m.pierre("Charbon", (m.u(-1.4, 1.4), m.u(-1.2, 1.2), m.u(1.4, 2.1)), (m.u(.4, .8), m.u(.4, .7), m.u(.35, .6)), m.u(0, 90))
            m.poutre("WoodB", (-1.9, -1.4, 3.6), (-.4, .1, 1.8), .14), m.bc("Trim", -.2, .3, 1.7, .9, 1.0, .1, 40)
            m.col((0, 0, 1), (3.4, 3, 2))
        with m.a(-25.4, 13.2):
            for k in range(3):
                for i in range(4 - k):
                    m.hexa("Etain", [(9.2 + i * .75 + k * .37, -10.6, k * .36), (9.85 + i * .75 + k * .37, -10.6, k * .36), (9.85 + i * .75 + k * .37, -9.0, k * .36), (9.2 + i * .75 + k * .37, -9.0, k * .36)],
                           [(9.3 + i * .75 + k * .37, -10.5, k * .36 + .34), (9.75 + i * .75 + k * .37, -10.5, k * .36 + .34), (9.75 + i * .75 + k * .37, -9.1, k * .36 + .34), (9.3 + i * .75 + k * .37, -9.1, k * .36 + .34)])
        # ---- établi contre le mur du fond
        with m.a(6.2, 9.6):
            m.table(0, 0, 9.2, 3.2, 0, 3.4, treteau=False)
            m.bc("WoodB", 0, .2, .9, 8.4, 2.4, .2)
            m.tonneau(-3.6, .2, 1, .6, 1.4), m.caisse(1, .2, 1, (2, 1.6, 1.1), plein="Etain"), m.caisse(3.6, .1, 1, (1.6, 1.6, 1.0))
            with m.a(3.7, -1.2, 3.4):    # étau
                m.biseau("Trim", (0, 0, .35), (.9, .8, .7), .1)
                for y in (-.55, .3):
                    m.biseau("Trim", (0, y, .85), (1.1, .3, .5), .06)
                m.cyl("Trim", (0, -.9, .5), (0, -.5, .5), .12, n=8), m.poutre("Trim", (-.6, -.9, .5), (.6, -.9, .5), .09)
            with m.a(-1.4, -.3, 3.42):   # la lanterne en réparation
                m.lanterne_ciel(False)
            for x, e in ((-3.9, .8), (-2.7, .9)):
                with m.a(x, .5, 3.42):
                    m.lanterne_ciel(x < -3, e=e, ruban="Accent")
            marteau(m, .6, -.4, 3.42, 20, .7), m.bol(2.2, .2, 3.42, .4, "Etain"), m.bougie(3.0, .8, 3.42)
            m.poutre("Etain", (1.2, -.9, 3.47), (2.4, -.6, 3.47), .06)
        # râtelier d'outils au-dessus de l'établi
        for z, ob in ((10.6, "p"), (12.4, "m")):
            m.bc("Wood", 6.2, 11.2, z + .2, 9.4, .25, .5)
            for i in range(8):
                x = 2.1 + i * 1.17
                m.poutre("Trim", (x, 11.1, z + .2), (x, 10.7, z + .3), .08)
                if ob == "p":
                    pinces(m, x, 10.75, z + .2, m.u(.75, 1.0)) if i % 3 else m.anneau("Trim", (x, 10.75, z - .35), .42, .1, 9, 5, "Y", -.9, math.pi + .9)
                else:
                    with m.a(x, 10.75, z + .3, 0, Matrix.Rotation(math.pi / 2, 4, "Y")):
                        marteau(m, 0, 0, 0, 0, m.u(.7, 1), 1.3)
        # râtelier d'épées, mur est côté sud
        with m.a(16.3, 8.4, 0, -90):
            for z in (2.0, 5.2):
                m.bc("WoodB", 0, -.35, z, 6, .7, .3)
            for s in (-1, 1):
                m.bc("Wood", s * 3, -.35, 3, .35, .8, 6)
            for i in range(5):
                epee(m, -2.2 + i * 1.1, -.55, 5.4, None, m.u(.92, 1.1))
        # ---- la table du maître, deux tabourets, un troisième poussé contre le mur
        with m.a(-10.4, -5.6):
            m.table(0, 0, 5.4, 3, 0, 3.3)
            m.tabouret(-1.4, -2.5), m.tabouret(1.2, 2.6)
            m.cruche(-1.8, .5, 3.32, .75), m.miche(-.6, .7, 3.32, .55), m.bol(1.3, -.7, 3.32, .42), m.bol(-1.2, -.8, 3.32, .42), m.bougie(.4, .1, 3.32)
            for i, k in enumerate(("Cuir", "AccentB", "Accent")):
                m.bc(k, 1.7, .6, 3.42 + i * .24, 1.3 - i * .1, .95, .22, 12 * i - 8), m.bc("Cire", 1.72, .58, 3.42 + i * .24, 1.22 - i * .1, .97, .14, 12 * i - 8)
            tapis(m, 0, 0, 8.4, 6.6)
        m.tabouret(-15.4, -9.8, 0, 1.55, .6)                      # celui qu'on n'enlève pas
        m.armoire(-15.2, -1.2, 0, 90, 4.2, 7)
        # tablier de cuir, trop petit pour lui, au clou près de la petite enclume
        with m.a(1.2, -11.42, 6.6, 180):
            m.poutre("Trim", (0, 0, .5), (0, -.3, .6), .1), m.tube("Cuir", [(-.45, -.12, -.1), (0, -.28, .55), (.45, -.12, -.1)], .05, 4)
            P = [(-.5, -.12, 0), (.5, -.12, 0), (.55, -.2, -1.0), (1.05, -.24, -1.4), (1.1, -.36, -3.6), (-1.1, -.3, -3.6), (-1.05, -.2, -1.4), (-.55, -.16, -1.0)]
            Q = [(x, y + .07, z) for x, y, z in P]
            m.ajoute("Cuir", P + Q, [tuple(range(8))[::-1], tuple(range(8, 16))] + [(i, (i + 1) % 8, (i + 1) % 8 + 8, i + 8) for i in range(8)])
            m.bc("Wood", 0, -.42, -2.4, 1.2, .12, .8)
        # étagère haute : la tasse d'enfant, seule chose réparée à l'or
        with m.a(-16.4, -5.6, 9.4, 90):
            m.bc("WoodB", 0, -.55, 0, 2.6, 1.1, .2)
            for s in (-1, 1):
                m.poutre("Wood", (s, 0, -.9), (s, -.85, -.1), .16)
            tasse(m, 0, -.55, .1), m.point("decor_tasse_or", 0, -.55, .4)
        for i in range(3):      # lanternes réparées pendues aux solives
            with m.a(-13 + i * 4.2, 3.6 - i * 1.4, 9.2 - (i % 2) * .8):
                m.poutre("Paille", (0, 0, 2.3), (0, 0, 4.6), .04), m.lanterne_ciel(i != 1, ruban=("AccentB", "Accent", "Paille")[i])
    # solives du plafond et trémie de l'escalier
    tr = (-14, .4, 6.6, 11.4)
    m.plafond(-16.5, 16.5, -11.5, 11.5, FZ, 4.1, 1.1, trou=tr)
    m.bx("Sol", -17, -14.2, FZ - .35, 34, 2.7, .35), m.col((0, -12.9, FZ - .5), (34, 2.8, 1))
    m.escalier((-.6, 9.0, Z), (-14.2, 9.0, FZ), 3.8, 14, (-1,))
    m.point("haldren_enclume", 5.2, -2.6, Z), m.point("haldren_etabli", 6, 6.2, Z), m.point("table_du_maitre", -10.4, -9.6, Z)
    m.point("foyer", 9.4, 2.4, Z), m.point("petite_enclume", -.8, -8.2, Z)


def tasse(m, x, y, z):
    """Petite tasse d'enfant recollée à l'or."""
    with m.a(x, y, z):
        m.tour("Cire", [(.2, 0), (.24, .05), (.34, .3), (.36, .6), (.31, .6), (.28, .3), (.1, .1)], 14)
        m.anneau("Cire", (.42, 0, .32), .17, .045, 10, 6, "Y")
        for a0, pts in ((-1.9, ((0, .58), (.18, .42), (.05, .28), (.3, .1))), (-1.1, ((0, .58), (-.2, .4), (-.62, .3)))):
            P = [((.355 - (.6 - h) * .17) * math.cos(a0 + d), (.355 - (.6 - h) * .17) * math.sin(a0 + d), h) for d, h in pts]
            m.tube("Or", P, .02, 5)
        D.bille(m, "Accent", (.30, -.2, .36), .05, 6, m.T)


@modele("forge_haldren_chambre", "Chambre de Haldren au-dessus de la forge, et porte close de l'ancienne chambre d'apprentie (ne s'ouvre pas).",
        dict(FT, AccentB=(96, 104, 112), WoodB=(140, 104, 70), _alias=dict(O.ALIAS_INTERIEUR, Accent="Cloth")), "forge_haldren", False)
def chambre(m):
    _forge_def(m)
    # cloison et porte close
    with m.a(6, -14.2, FZ, 0):
        with m.a(0, 26.2, 0, -90):
            L = 26.2
            po = (10.6, 15.2, 0, 8.7)
            m.mur("WallB", 0, L, 0, FH2 - FZ, .6, [po], portes=False), m.pans(0, L, 0, FH2 - FZ - .1, [po], "echarpe", ep=.2)
            m.porte(*po, .6, "Accent", lanterne=False, seuil=False, nom="chambre_close", ouvrable=False)
            m.anneau("Paille", (12.9, -.35, 6.4), .62, .1, 14, 5, "Y")
            for i in range(14):      # couronne de fleurs séchées
                a = math.tau * i / 14
                m.fleur((12.9 + .62 * math.cos(a), -.5, 6.4 + .62 * math.sin(a)), .17, "AccentB" if i % 2 else "Cloth")
    with m.a(0, 0, FZ):
        m.garde_corps((-13.6, 6.5), (1, 6.5)), m.garde_corps((1, 6.5), (1, 11.6))
        m.lit(-14, -8.6), m.coffre(-9.4, -12.6, 0, 180)
        m.table(-3, -11.6, 4.8, 2.6, 0, 3.2), m.chaise(-3, -9.2, 0), m.bougie(-4.4, -11.8, 3.2)
        m.bc("Cire", -2.4, -11.4, 3.24, 1.5, 1.1, .04, 12), m.bc("Cire", -2.0, -11.8, 3.27, 1.4, 1.0, .04, -18), m.cruche(-1.2, -11.9, 3.2, .6)
        m.armoire(4.6, 2, 0, -90, 5, 7.6)
        tapis(m, -8, -4.6, 7, 5, "AccentB")
        with m.a(4.6, -5.2, 0, -90):     # petit poêle de fonte et son tuyau
            m.tour("Trim", [(1.1, .5), (1.3, .7), (1.25, 2.6), (1.35, 2.8), (.5, 3.2), (.34, 3.3), (.34, 11.8)], 14, 0, 0)
            m.bc("Glow", 0, -1.28, 1.5, .8, .1, .5)
            for i in range(3):
                a = math.tau * i / 3
                m.poutre("Trim", (1.0 * math.cos(a), math.sin(a), 0), (.9 * math.cos(a), .9 * math.sin(a), .7), .2)
            m.lumiere(0, -2, 2, 18, 1, (255, 150, 80)), m.col((0, 0, 2), (2.6, 2.6, 4))
        m.tabouret(1.6, -5.6), m.seau(3.4, -8.4)
        with m.a(-17, -1.6, 5.2, 90):    # étagère de livres et de souvenirs
            m.bc("WoodB", 0, -.6, 0, 5.6, 1.2, .2)
            q = -2.6
            while q < 1.2:
                ep, hh = m.u(.28, .5), m.u(1.2, 1.7)
                D.livre(m, m.rng.choice(("Accent", "AccentB", "Cuivre")), "Cire", "Paille", q, -1.0, .1, ep, hh, .8, m.T)
                q += ep + .03
            with m.a(2.1, -.6, .1):
                m.lanterne_ciel(False, e=.7)
    m.plafond(-17, 17, -13.4, 12, FH2 + .5, 4.3, 1.0)
    m.point("lit", -10.6, -7, FZ), m.point("fenetre_place", -8, -9.4, FZ), m.point("porte_close", 3, -2.4, FZ), m.point("table", -3, -7, FZ)


# ================================================================================================= auberge
AT = dict(Accent=(158, 70, 46), Wall=(236, 214, 170), Roof=((176, 144, 94), "Grass", "chaume"), RoofB=((142, 114, 74), "Grass", "chaume"))
AX = (-25, 25, -14, 14)
AZ = 15.5


def _aub_def(m):
    m.deforme = penche(26, .6, 28, .25, 61)


def tableau_contrats(m, w=9, h=5.2):
    """Tableau de contrats : panneau sous petit auvent, feuillets épinglés, sceaux de cire (repère du mur)."""
    m.biseau("WoodB", (0, -.25, h / 2), (w, .4, h), .08)
    for z in (0, h):
        m.poutre("Wood", (-w / 2 - .4, -.35, z), (w / 2 + .4, -.35, z), .55, .5, g=.03)
    for x in (-w / 2, w / 2):
        m.poutre("Wood", (x, -.35, -.2), (x, -.35, h + .3), .5, .5, haut=(1, 0, 0), g=.03)
    if m.lod:
        return m.bx("Cire", -w * .4, -.5, .6, w * .8, .05, h - 1.4)
    occupe = []
    for i in range(60):
        a, b = m.u(.7, 1.25), m.u(.9, 1.5)
        x, z = m.u(-w / 2 + .9, w / 2 - .9), m.u(.9, h - .9)
        if any(abs(x - p) < (a + q) / 2 * .86 and abs(z - r) < (b + s) / 2 * .86 for p, r, q, s in occupe):
            continue
        occupe.append((x, z, a, b))
        k = "Cire" if m.rng.random() < .8 else "Papier"
        t = m.u(-.12, .12)
        P = [(x + math.cos(t) * u * a / 2 - math.sin(t) * v * b / 2, -.47 - (.1 if v < 0 and u > 0 else 0), z + math.sin(t) * u * a / 2 + math.cos(t) * v * b / 2) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        m.ajoute(k, P, ((0, 1, 2, 3), (3, 2, 1, 0)))
        for j in range(3):
            m.bc("Wood", x - .05, -.5, z + b * (.22 - .17 * j), a * .6, .02, .045)
        m.bc("Trim", x, -.52, z + b * .42, .1, .12, .1)
        if m.rng.random() < .5:
            m.tour("Accent", [(.13, 0), (.13, .05), (.02, .06)], 7, x + a * .25, -.47, z - b * .33, m=Matrix.Rotation(math.pi / 2, 4, "X"))


@modele("auberge_lueur", "Auberge de la Lueur : grand chaume à trois yeux, galerie couverte, tableau de contrats dehors, lanterne d'enseigne, cellier.",
        dict(AT, **O.LISSE, _alias=dict({k: v for k, v in O.ALIAS_UNIQUE_CHAUME.items() if k != "WoodB"}, Accent="WoodB", Sol="WoodB", Cloth="Foliage")))
def auberge(m):
    _aub_def(m)
    m.bx("StoneB", -24.5, -13.5, 0, 49, 27, .5), m.col((0, -3.2, -.25), (50, 34.4, 1.5)), m.bx("StoneB", -24.6, -20.4, 0, 49.2, 7, .5)
    h1, h2 = 14.8, 26
    po = (22, 28, .5, 9.4)
    F1 = {"S": [(3, 7, 4.4, 9), (15, 19, 4.4, 9), (31, 35, 4.4, 9), (42, 46.4, 4.4, 9)], "E": [(4, 8, 4.4, 9), (18, 22, 4.4, 9)],
          "N": [(6, 10, 5, 9), (20, 24, 5, 9), (38, 42, 5, 9)], "O": [(4, 8, 4.4, 9)]}
    for c in "SENO":
        with cote(m, c, *AX) as L:
            o = F1[c] + ([po] if c == "S" else [])
            m.mur("Stone", 0, L, 0, 5.2 if c != "S" else h1, 1.3, [f if f[3] < 5.2 else (f[0], f[1], f[2], 5.2 if c != "S" else f[3]) for f in o], "WallB")
            if c != "S":
                m.mur("Wall", 0, L, 5.2, h1, 1.1, [(f[0], f[1], 5.2, f[3]) for f in o], "WallB"), m.pans(0, L, 4.9, h1, [(f[0], f[1], 4.9, f[3]) for f in o], "echarpe")
            m.soubassement(0, L, 2.2, .5, sauf=[po[:2]] if c == "S" else [])
            for f in F1[c]:
                m.fenetre(*f, 1.2, fleurs=c == "S")
            if c == "S":
                m.porte(*po, 1.3, ouverte=78)
    for x in (-24.4, 24.4):
        m.chaine(x, -13.4, 0, h1 - .5, 1.9)
    F2 = {"S": [(4.5, 9, AZ + 3, AZ + 8), (13.5, 17, AZ + 3, AZ + 8), (22.5, 27.5, AZ + 3, AZ + 8), (33, 36.5, AZ + 3, AZ + 8), (41, 45.5, AZ + 3, AZ + 8)],
          "E": [(5, 9, AZ + 3, AZ + 8), (18, 22, AZ + 3, AZ + 8)], "N": [(9, 13, AZ + 3, AZ + 7.6), (23, 27, AZ + 3, AZ + 7.6), (37, 41, AZ + 3, AZ + 7.6)], "O": [(8, 12, AZ + 3, AZ + 8), (20, 24, AZ + 3, AZ + 8)]}
    for c, mo in zip("SENO", ("courbe", "croix", "grille", "epi")):
        with cote(m, c, *AX) as L:
            m.mur("Wall", 0, L, h1, h2 + 2, 1.1, F2[c], "WallB"), m.pans(0, L, h1, h2, F2[c], mo)
            for f in F2[c]:
                m.fenetre(*f, 1.1, fleurs=c == "S")
            if c in "EO":
                m.pignon("Wall", 0, L, h2, 45, 1.1, coupe=35)
                m.pans(4, L - 4, h2 + .1, h2 + 7.4, [(L / 2 - 2.2, L / 2 + 2.2, h2 + 2, h2 + 6.4)], "epi", bords=False, bas=False)
                m.fenetre(L / 2 - 2.1, L / 2 + 2.1, h2 + 2.1, h2 + 6.3, applique=True)

    def hf(x, y):
        b = max(0, min(1, (-y - 6) / 7)) if y < 0 else 0
        o = sum(2.6 * math.exp(-((x - c) / 3.4) ** 2) for c in (-18, 0, 18)) * b
        return smin(47 - 1.28 * math.hypot(y, 1), 50 - 1.7 * max(0, abs(x) - 17), 3.5) + o
    m.chaume(29, 17.4, hf, 46, 22, 1.9, 4), m.crete(hf, -17.6, 17.6, 3)
    m.cheminee(-17, 3, 36, 53, 4.4, 4), m.cheminee(14, 4, 37, 51, 3.6, 3.4, 2)
    # galerie couverte de façade
    m.versant((-25, -21.4, 10.2), (25, -21.4, 10.2), (25, -13.9, 14.4), (-25, -13.9, 14.4), 2, 2.3, cle="WoodB", cle2="Wood")
    for i in range(8):
        x = lerp(-24.2, 24.2, i / 7)
        m.poutre("Wood", (x, -20.2, .5), (x, -20.2, 10.2), .85, g=.05), m.pierre("Stone", (x, -20.2, .6), (1.7, 1.7, 1.2))
        for s in (-1, 1):
            if abs(x + s * 2) < 25:
                m.poutre("Wood", (x, -20.2, 7.6), (x + s * 2.2, -20.2, 10), .42, arc=.2)
        m.col((x, -20.2, 5), (.9, .9, 10))
    m.poutre("Wood", (-25, -20.2, 10.3), (25, -20.2, 10.3), .8, .8, g=.04)
    for a, b in ((-24.2, -10.6), (10.6, 24.2)):
        m.garde_corps((a, -20.2), (b, -20.2), 2.8, .5, croix=True)
    for x in (-10.4, 3.4 + .1, 17.3):
        with m.a(x, -20.2, 9.8):
            m.falot(1.2)
    with m.a(-8, -14, 3.4):
        tableau_contrats(m)
        m.point("tableau_contrats", 0, -2.8, -2.9)
    m.banc(-17.5, -15.4, 5, 0, False, .5), m.banc(12.6, -15.4, 5, 0, False, .5), m.tonneau(22.6, -15.6, .5), m.tonneau(20.2, -15.8, .5, .85, 2.1)
    m.chope(-17, -15.3, 2.65), m.chope(12, -15.3, 2.65)
    # enseigne : grande lanterne du ciel en fer et papier, sur potence
    with m.a(6.6, -21.2, 12.4):
        m.poutre("Wood", (0, 1.5, 1), (0, -5.4, 1), .6, .8), m.poutre("Wood", (0, 1, -1.8), (0, -3, .7), .45, arc=-.3)
        m.poutre("Trim", (0, -4.3, .7), (0, -4.3, -.1), .1)
        with m.a(0, -4.3, -5.0):
            m.lanterne_ciel(True, "Accent", 2.1)
        m.point("enseigne", 0, -4.3, -3)
    # cellier accolé à l'est
    with m.a(25, 0, 0, 90):
        m.versant((-2, -9.4, 8), (13, -9.4, 8), (13, 0, 12.4), (-2, 0, 12.4), 1.9, 2.1, cle="WoodB", cle2="Wood")
        for x in (-1.4, 5.5, 12.4):
            m.poutre("Wood", (x, -8.6, 0), (x, -8.6, 8), .7, g=.04)
        m.poutre("Wood", (-2, -8.6, 7.9), (13, -8.6, 7.9), .6, .7)
        for i in range(4):
            m.tonneau(.4 + i * 3.1, -1.4, 0, 1.3, 3.1)
        for i in range(3):
            m.tonneau(1.9 + i * 3.1, -1.4, 3.1, 1.3, 3.1)
        m.caisse(11.4, -5, 0, plein="Fleur"), m.sac(9, -5.4), m.sac(7.6, -5.8, 0, .9), m.col((5.5, -1.4, 3), (13, 3, 6))
    m.buches(-22, 16.6, 12, 5.4, 2.4)
    m.touffe("Foliage", (-27, -16, .1), 1.8, 50, 1.2, .9), m.touffe("Foliage", (27, -12, .1), 1.5, 36, 1.1, .8)
    for i in range(12):
        m.fleur((-27 + m.u(-1.3, 1.3), -17 + m.u(-.8, 1), m.u(1, 2.1)), .26)
    m.point("banc", -17.5, -17.6, .5)


@modele("auberge_lueur_salle", "Grande salle : comptoir et tonneaux, âtre à marmite, cinq tables, lustre en roue de charrette, escalier.",
        dict(AT, AccentB=(150, 58, 44), _alias=O.ALIAS_INTERIEUR), "auberge_lueur", False)
def salle(m):
    _aub_def(m)
    m.bx("Sol", -23.6, -12.6, .5, 47.2, 25.2, .12)
    atre(m, -23.6, 2, .62, 90, 14, 9)
    with m.a(0, 0, .62):
        # comptoir
        with m.a(9, 6.6):
            m.biseau("WoodB", (0, 0, 1.7), (13, 1.8, 3.4), .08), m.biseau("Wood", (0, -.15, 3.6), (13.8, 2.5, .4), .1)
            for i in range(7):
                m.biseau("Wood", (-5.5 + i * 1.83, -.95, 1.8), (1.35, .2, 2.5), .07)
            m.poutre("Trim", (-6.4, -1.5, .8), (6.4, -1.5, .8), .16)
            for x in (-5.2, -4.4, -3.7, 1.8, 2.5):
                m.chope(x, m.u(-.5, .3), 3.8, 1.1)
            m.cruche(.2, .2, 3.8), m.miche(4.4, 0, 3.8, .6), m.miche(5.2, .4, 3.8, .5), m.bougie(-1.4, .1, 3.8)
            m.col((0, 0, 2), (13.8, 2.4, 4))
            for i in range(4):
                m.tabouret(-4.6 + i * 3, -2.9, 0, 2.5, .7)
        for i in range(3):
            with m.a(5.4 + i * 3.3, 12, 2.2):
                m.tonneau(0, 0, 0, 1.4, 3.1, couche=1), m.poutre("Trim", (0, -3.2, -.7), (0, -3.6, -.7), .2)
        m.poutre("Wood", (3, 11.2, .6), (14.4, 11.2, .6), .5, .6), m.poutre("Wood", (3, 9.6, .6), (14.4, 9.6, .6), .5, .6), m.col((8.7, 10.8, 2), (12, 3.6, 4))
        m.etagere(8.7, 12.5, 6.4, 11, 3, 2.0, 1.2)
        # tables garnies
        for x, y, r, lg in ((-15.4, -7.4, 0, 8), (-6.2, -4.6, 0, 5), (-13.5, 8, 0, 8), (12, -7.6, 0, 7), (-4.4, 2.4, 90, 6)):
            with m.a(x, y, 0, r):
                m.table(0, 0, lg, 3)
                m.banc(0, -2.7, lg - 1), m.banc(0, 2.7, lg - 1)
                for s in (-1, 1):
                    for q in (-.3, .28):
                        m.bol(q * lg + m.u(-.3, .3), s * .85, 3.2, .4), m.chope(q * lg + .9, s * .75, 3.2)
                m.bougie(0, 0, 3.2), m.miche(1.2, .1, 3.2, .55), m.cruche(-1.3, 0, 3.2, .7)
        m.chaise(-18.6, -1.4, -110), m.chaise(-18.4, 5.6, -70), tapis(m, -17.6, 2, 5, 9)
        m.coffre(-22, -10.6, 0, 90), m.armoire(-20.4, 11.4, 0, 0, 5)
    # lustres en roue de charrette
    for x in (-10, 6):
        with m.a(x, -2, 10):
            m.anneau("Wood", (0, 0, 0), 2.6, .2, 20, 5), m.tour("Wood", [(.5, -.3), (.55, 0), (.5, .3)], 10)
            for i in range(8):
                a = math.tau * i / 8
                m.poutre("Wood", (0, 0, 0), (2.6 * math.cos(a), 2.6 * math.sin(a), 0), .2)
                m.tour("Cire", [(.15, .15), (.15, .8), (.05, .85)], 6, 2.6 * math.cos(a), 2.6 * math.sin(a)), m.flamme(2.6 * math.cos(a), 2.6 * math.sin(a), .85, .4)
            for i in range(4):
                a = math.tau * (i + .5) / 4
                m.poutre("Trim", (2.2 * math.cos(a), 2.2 * math.sin(a), .1), (0, 0, 3), .06)
            m.lumiere(0, 0, 1, 32, 2)
    with m.a(-8, -12.55, 4.4, 180):
        tableau_contrats(m, 6, 4), m.point("tableau_interieur", 0, -2.6, -3.8)
    m.pendus(4.8, 5, 13.6, 6, "jambon"), m.pendus(12, 5, 13.6, 5, "oignons"), m.pendus(-18, 9, 13.6, 5, "herbes")
    tr = (18.8, 23.2, -5.4, 10.4)
    m.plafond(-23.8, 23.8, -12.8, 12.8, AZ, 4.6, 1.1, trou=tr)
    m.escalier((21, 10.2, .62), (21, -5.2, AZ), 4.2, 15, (1,))
    for y in (-12.4, 12.4):
        for x in (-12, 5):         # rien dans l'axe de la porte (x = -3 à 3)
            m.poutre("Wood", (x, y, .6), (x, y, 14), .8, g=.03), m.col((x, y, 7.3), (.8, .8, 13.4))
    m.point("client_comptoir", 7, 1.8, .62)
    m.point("atre", -17, 1, .62), m.point("table", -8, -9.2, .62), m.point("escalier", 21, 11.6, .62)


@modele("auberge_lueur_etage", "Étage de l'auberge : couloir sur la place et trois chambres meublées aux couleurs différentes.",
        dict(AT, AccentB=(150, 58, 44), Foliage=((96, 122, 86), "Fabric", "tapis"), Accent=((64, 92, 120), "Fabric", "tapis"),
             _alias=dict(O.ALIAS_INTERIEUR, Foliage="Cloth", Accent="Cloth")), "auberge_lueur", False)
def etage(m):
    _aub_def(m)
    h = 26 - AZ
    with m.a(0, 0, AZ):
        P = [(3.6, 8.2, 0, 8.7), (17.6, 22.2, 0, 8.7), (31.6, 36.2, 0, 8.7)]
        with m.a(-23.8, -5.6):
            m.mur("WallB", 0, 42, 0, h, .7, P), m.pans(0, 42, 0, h, P, "courbe", ep=.2)
            for i, p in enumerate(P):
                m.porte(*p, .7, "Accent", ouverte=82, seuil=False, lanterne=False, nom=f"chambre_{i + 1}")
        for x in (-9.8, 4.2, 18.2):
            with m.a(x, 12.8, 0, -90):
                m.mur("WallB", 0, 17.8, 0, h, .6), m.pans(0, 17.8, 0, h, [], "grille", ep=.2)
        m.garde_corps((18.9, 10.5), (23.6, 10.5))
        for i, (x, k) in enumerate(((-17, "AccentB"), (-3, "Foliage"), (11, "Accent"))):
            m.lit(x - 4, 8, 0, 0, 7.6, 4.6, k)
            m.coffre(x + 3.2, 11.4), m.table(x + 4.6, 3, 3, 2.2, 90, 3), m.tabouret(x + 2.4, 3)
            m.bougie(x + 4.6, 3, 3), m.cruche(x + 4.7, 2.0, 3, .6), tapis(m, x + .6, 1.6, 5, 4, k)
            if i == 1:
                m.seau(x - 1.2, 11.4)
            m.etagere(x + .4, 12.6, 5.4, 3.4, 1)
        for x in (-21, 0, 14):
            m.banc(x, -11.4, 4, 0) if x else m.table(x, -11.2, 4, 2, 0, 3)
        m.tour("Cuivre", [(.35, 3), (.6, 3.5), (.45, 4.1), (.55, 4.3)], 10, 0, -11.2), m.touffe("Paille", (0, -11.2, 4.4), .7, 22, .7, 1)
        for x in (-10, 5, 17):
            with m.a(x, -6.3, 7.4):
                m.potence(.7, .8)
        m.bc("AccentB", -3, -9.4, .05, 38, 3, .08), m.bc("Paille", -3, -9.4, .03, 38.6, 3.5, .07)
    m.plafond(-23.8, 23.8, -12.8, 12.8, 26.6, 4.6, 1.0)
    m.point("couloir", 0, -9.4, AZ), m.point("chambre_1", -17, .5, AZ), m.point("chambre_2", -3, .5, AZ), m.point("chambre_3", 11, .5, AZ)


# ================================================================================================= cloche fêlée et sa tour
def cloche(m, felee=True):
    """Cloche de bronze, origine au point de pivot (en haut) ; fêlure ouverte du bord vers le cerveau."""
    prof = [(.35, -.9), (.9, -.98), (1.35, -1.3), (1.55, -1.9), (1.68, -2.9), (1.85, -3.9), (2.15, -4.7), (2.6, -5.35), (2.72, -5.62), (2.62, -5.75)]
    inte = [(.3, -1.1), (.8, -1.2), (1.18, -1.5), (1.36, -2.0), (1.48, -2.9), (1.64, -3.9), (1.92, -4.7), (2.3, -5.3), (2.48, -5.6), (2.62, -5.75)]
    n = 20 if m.lod else 44
    c0 = int(n * .72)
    ligne = {9: 0, 8: 0, 7: 1, 6: 0, 5: 1, 4: 2, 3: 2}      # segment fendu à chaque rang (rang 3 = haut de la fêlure)
    V = [[[(r * math.cos(math.tau * i / n), r * math.sin(math.tau * i / n), z) for i in range(n)] for r, z in p] for p in (prof, inte)]

    def bord(j, i):     # la fente s'amincit vers le haut
        return .5 * (j / 9)
    if m.lod:       # de loin : une seule paroi close, sans fêlure
        k = 2 if m.lod == 1 else 4
        m.tour("Bronze", prof[:-1][::k] + prof[-1:] + inte[:-1][::k][::-1] + prof[:1], 32 if m.lod == 1 else 16, bouchons=False)
    for q in (0, 1) if not m.lod else ():
        for j in range(9):
            for i in range(n):
                fendu = felee and not m.lod and (j + 1) in ligne and i == c0 + ligne[j + 1]
                f = [V[q][j][i], V[q][j][(i + 1) % n], V[q][j + 1][(i + 1) % n], V[q][j + 1][i]]
                if fendu:
                    k = lerp(.18, .5, j / 9)
                    g = [Vector(p) for p in f]
                    for a, b in (((0, 0), (0, 0)),):
                        pass
                    G = [g[0], g[0].lerp(g[1], .5 - k), g[3].lerp(g[2], .5 - k - .05), g[3]]
                    H = [g[0].lerp(g[1], .5 + k), g[1], g[2], g[3].lerp(g[2], .5 + k + .05)]
                    for w in (G, H):
                        if (w[1] - w[0]).length > .01:
                            m.ajoute("Bronze", [tuple(p) for p in w], ((3, 2, 1, 0),) if q == 0 else ((0, 1, 2, 3),))
                    if q == 0:
                        gi = [Vector(p) for p in (V[1][j][i], V[1][j][(i + 1) % n], V[1][j + 1][(i + 1) % n], V[1][j + 1][i])]
                        for s in (-1, 1):
                            a, b = g[0].lerp(g[1], .5 + s * k), g[3].lerp(g[2], .5 + s * (k + .05))
                            c, d = gi[3].lerp(gi[2], .5 + s * (k + .05)), gi[0].lerp(gi[1], .5 + s * k)
                            m.ajoute("Trim", [tuple(p) for p in (a, b, c, d)], ((0, 1, 2, 3), (3, 2, 1, 0)))
                    continue
                m.ajoute("Bronze", f, ((3, 2, 1, 0),) if q == 0 else ((0, 1, 2, 3),))
    for r, z, e in ((1.62, -2.2, .07), (1.66, -2.45, .05), (2.02, -4.45, .07), (2.3, -4.95, .06)):
        m.anneau("Bronze", (0, 0, z), r + .02, e, n, 5, "Z", math.tau * (c0 + (3 if felee else 0)) / n, math.tau * (c0 + (0 if felee else 0)) / n + math.tau) if z < -3 else m.anneau("Bronze", (0, 0, z), r - .02, e, n, 5)
    if not m.lod:     # frise de lueurs : petites lanternes en relief
        for i in range(16):
            a = math.tau * i / 16
            with m.a(1.76 * math.cos(a), 1.76 * math.sin(a), -3.4, math.degrees(a) + 90):
                m.tour("Bronze", [(.02, -.22), (.12, -.1), (.13, .06), (.02, .2)], 6, bouchons=False)
    for a in (0, math.pi / 2):   # anses
        m.anneau("Bronze", (0, 0, -.72), .42, .11, 10, 6, "Y" if a else "X", 0, math.pi)
    for a in (0, 45):
        m.col((0, 0, -4.95), (4.7, 4.7, 1.6), a)
    m.col((0, 0, -2.5), (3.0, 3.0, 3.3))
    m.poutre("Wood", (-2.9, 0, 0), (2.9, 0, 0), .8, .9, g=.03, col=True), m.bc("Trim", 0, 0, -.1, .5, 1.0, 1.1)
    for s in (-1, 1):
        m.cyl("Trim", (s * 2.9, 0, 0), (s * 3.5, 0, 0), .16, n=8), m.bc("Trim", s * 1.4, 0, 0, .2, .9, 1.0)
    m.poutre("Trim", (0, 0, -1.1), (.25, 0, -4.9), .16), D.bille(m, "Trim", (.28, 0, -5.2), .42, 10, m.T)


@modele("cloche_felee", "Cloche fêlée, suspendue : origine au pivot (balancement autour de X). La poser au point `pivot_cloche` de la tour.",
        dict(Bronze=(142, 112, 66)), "tour_cloche")
def cloche_felee(m):
    cloche(m, True)


@modele("cloche_refondue", "La même cloche refondue, entière et dorée de neuf (épilogue, c8_12) ; suspendue, même origine que cloche_felee.",
        dict(Bronze=(196, 150, 82)), "cloche_refondue")
def cloche_ref(m):
    cloche(m, False)


@modele("tour_cloche", "Petite tour de la cloche au centre de la place : perron rond, quatre piles de pierre, chambre ouverte, flèche de bardeaux, crochets de guirlandes.",
        dict(BARDEAU, **O.LISSE, Roof=((104, 96, 92), "Wood", "bois"), Stone=(184, 172, 150), _alias=O.ALIAS_UNIQUE_BARDEAU))
def tour(m):
    m.deforme = penche(30, .1, 10, .18, 71)
    for i, (r, h) in enumerate(((13, .9), (11.2, 1.8), (9.6, 2.7))):
        n = 20
        m.tour("StoneB", [(r, i * .9), (r, h - .14), (r + .12, h - .1), (r + .1, h)], n, module=lambda a, t, z, q=i: 1 + .008 * math.sin(a * 9 + q))
        for k in range(4):
            m.col((0, 0, h - .5), (r * 1.96, r * .8, 1), k * 45)
    m.anneau("Accent", (0, 0, 2.72), 6.6, .1, 28, 4)
    q = 4.8
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k in range(9):
                z, w = 2.7 + k * 1.75, 3.0 - .07 * k + (.18 if k % 2 else 0)
                m.bc("Stone" if k % 2 else "StoneB", sx * q, sy * q, z + .87, w, w, 1.72, g=.05)
            m.col((sx * q, sy * q, 10), (3, 3, 15))
            m.biseau("StoneB", (sx * q, sy * q, 18.7), (3.3, 3.3, .6), .15)
    for c in range(4):      # arcs et parement au-dessus
        with m.a(0, 0, 0, 90 * c):
            for i in range(11):
                a = math.pi * (i + .5) / 11
                with m.a(3.9 * math.cos(a), -q, 14.4 + 3.9 * math.sin(a), 0, Matrix.Rotation(math.pi / 2 - a, 4, "Y")):
                    m.bx("StoneB", -.56, -1.2, -.55, 1.12, 2.4, 1.3 + (.5 if i == 5 else 0), .05)
                if i % 2 and not m.lod:
                    m.col((4.0 * math.cos(a), -q, 14.5 + 4.0 * math.sin(a)), (1.9, 2.4, 1.6))
            m.bx("Stone", -6.4, -6.0, 18.9, 12.8, 2.2, 3.2), m.col((0, -4.9, 20.4), (12.8, 2.3, 3.6))
            for i in range(5 if not m.lod else 0):
                m.pierre("Stone", (m.u(-5, 5), -6.0, m.u(19.4, 21.6)), (m.u(1.2, 2.2), .6, m.u(.8, 1.3)))
            D.moulure(m, "StoneB", D.corniche(.9, .7, 3), [(-6.5, -6.1, 22.1), (6.5, -6.1, 22.1)], False, m.T)
            # chambre des cloches : charpente ouverte et garde-corps
            m.poutre("Wood", (-5.4, -5.4, 23), (-5.4, -5.4, 34.5), 1.05, g=.04, col=True)
            m.poutre("Wood", (-5.9, -5.4, 34.3), (5.9, -5.4, 34.3), .9, 1.0, col=True), m.poutre("Wood", (-5.9, -5.4, 23.4), (5.9, -5.4, 23.4), .9, .8, col=True)
            for s in (-1, 1):
                m.poutre("Wood", (s * 5.2, -5.4, 30.6), (s * 1.9, -5.4, 33.9), .55, arc=.4)
            m.garde_corps((-5, -5.4), (5, -5.4), 2.8, 23.5, croix=True)
            m.poutre("Wood", (0, -5.6, 21), (0, -8.2, 21), .5, .6), m.anneau("Trim", (0, -8.1, 20.4), .4, .08, 10, 5, "Y")
            m.point("guirlande_" + "SENO"[c], 0, -8.1, 20)
            with m.a(4.8, -6.6, 13.6):
                m.poutre("Trim", (0, 1.4, .3), (0, 0, .3), .1), m.falot(1.1)
    m.bx("WoodB", -5.6, -5.6, 22.6, 4.2, 11.2, .4), m.bx("WoodB", 1.4, -5.6, 22.6, 4.2, 11.2, .4), m.bx("WoodB", -1.4, -5.6, 22.6, 2.8, 3.2, .4), m.bx("WoodB", -1.4, 2.4, 22.6, 2.8, 3.2, .4)
    for s in (-1, 1):
        m.col((s * 3.5, 0, 22.6), (4.2, 11.2, .8)), m.col((0, s * 4, 22.6), (2.8, 3.2, .8))
    for s in (-1, 1):       # beffroi intérieur
        m.poutre("Wood", (s * 3.5, -4.6, 23), (s * 3.2, 0, 31.2), .6, col=True), m.poutre("Wood", (s * 3.5, 4.6, 23), (s * 3.2, 0, 31.2), .6, col=True), m.poutre("Wood", (s * 3.2, -5.2, 31.2), (s * 3.2, 5.2, 31.2), .7, .8, col=True)
    m.point("pivot_cloche", 0, 0, 32)
    m.tube("WoodB", [(0, 0, 31.6), (.5, .2, 24), (.35, .1, 14), (.2, 0, 7.4)], .09, 5), m.tour("Accent", [(.1, 0), (.24, .3), (.2, 1.4), (.08, 1.8)], 8, .2, 0, 6.2)
    zb = m.croupe(-6, 6, -6, 6, 34.6, 40.6, 2.2, 5.2, 1.6, 1.8)
    m.croupe(-2.6, 2.6, -2.6, 2.6, 40.4, 53.5, .6, 3.2, 1.6, 1.4)
    m.poutre("Trim", (0, 0, 53), (0, 0, 58.6), .24), D.bille(m, "Trim", (0, 0, 54.6), .5, 10, m.T)
    with m.a(0, 0, 56.8):       # girouette : une lanterne qui monte
        m.poutre("Trim", (-1.6, 0, 0), (1.6, 0, 0), .14), m.tour("Glow", [(.02, .3), (.35, .6), (.42, 1.1), (.2, 1.5), (.02, 1.55)], 8, 1.3), m.bc("Trim", -1.4, 0, .2, .9, .08, .8)
    # plaque et fleurs déposées au pied d'une pile (douze ans, personne ne dit pourquoi)
    with m.a(-q, -q - 1.6, 2.7):
        m.biseau("Trim", (0, -.02, 3.6), (1.9, .14, 1.1), .05)
        for i in range(9 if not m.lod else 2):
            m.feuille("Foliage", (m.u(-.9, .9), -.4, .05), (m.u(-.6, .6), -.7, .35), (0, 0, 1), .8, .2), m.fleur((m.u(-.9, .9), -m.u(.5, 1.3), m.u(.2, .5)), .2)
        m.bougie(1.1, -.6, 0, .5)
    m.point("sous_la_cloche", 0, 0, 2.7), m.point("fleurs", -q, -q - 3.4, 2.7)


# ================================================================================================= halle du marché
@modele("halle_marche", "Halle ouverte du marché : trois nefs de poteaux, grande croupe de bardeaux, lanternon, balance et mesures à grain.",
        dict(BARDEAU, Roof=((146, 100, 72), "Wood", "bois"), RoofB=((116, 88, 66), "Wood", "bois"), **O.LISSE, _alias=O.ALIAS_UNIQUE_BARDEAU))
def halle(m):
    m.deforme = penche(18, .8, 28, .25, 81)
    A = (-26, 26, -14, 14)
    m.bx("StoneB", -27.6, -15.6, 0, 55.2, 31.2, .5), m.bx("StoneB", -26.4, -14.4, .5, 52.8, 28.8, .5), m.col((0, 0, .25), (55.2, 31.2, .5)), m.col((0, 0, .75), (52.8, 28.8, .5))
    h, X = 14.5, [-25, -12.5, 0, 12.5, 25]
    for x in X:
        for y in (-13, -5, 5, 13):
            g = abs(y) > 6 or abs(x) > 20      # sous les croupes, les poteaux du milieu s'arrêtent plus bas
            m.pierre("Stone", (x, y, 1.7), (2.5, 2.5, 1.6), 0, .04), m.poutre("Wood", (x, y, 2.3), (x, y, h if g else 23), 1.15 if g else 1.3, g=.05, col=True), m.col((x, y, 1.7), (2.2, 2.2, 1.6))
            if abs(x) < 20 or not g:
                pass
            for s in (-1, 1):
                if abs(x + s * 4) < 26:
                    m.poutre("Wood", (x + s * .4, y, (h if g else 23) - 4.4), (x + s * 4, y, (h if g else 23) - .3), .6, arc=.55)
        m.poutre("Wood", (x, -13.6, h - .6), (x, 13.6, h - .6), .95, 1.15, g=.05, col=True)
        if abs(x) < 14:
            m.poutre("Wood", (x, -5.6, 22.8), (x, 5.6, 22.8), .85, 1.0, col=True)
        for s in (-1, 1):
            m.poutre("Wood", (x, s * 13, h - 4), (x, s * 9.4, h - .9), .6, arc=.4)
            if abs(x) < 14:
                m.poutre("Wood", (x, s * 5, 18.4), (x, s * 1.6, 22.5), .55, arc=.4), m.poutre("Wood", (x, s * 14.2, h), (x, 0, 32.4), .7, .9, haut=(1, 0, 0), col=True)
    for y in (-13, 13):
        m.poutre("Wood", (-26.4, y, h), (26.4, y, h), 1.0, 1.1, g=.05, col=True)
    for y in (-5, 5):
        m.poutre("Wood", (-20.5, y, 23.4), (20.5, y, 23.4), .9, 1.0, g=.04, col=True)
    m.croupe(*A, h + .5, 34, 3.0, 13, 2.1, 2.5)
    with m.a(0, 0, 33):       # lanternon
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.poutre("Wood", (sx * 2, sy * 2, 0), (sx * 2, sy * 2, 5), .5)
        for z in (1.2, 4.8):
            for s in (-1, 1):
                m.poutre("Wood", (-2.3, s * 2, z), (2.3, s * 2, z), .4), m.poutre("Wood", (s * 2, -2.3, z), (s * 2, 2.3, z), .4)
        m.croupe(-2.2, 2.2, -2.2, 2.2, 5, 9.4, .9, 3.1, 1.3, 1.4), m.poutre("Trim", (0, 0, 9), (0, 0, 12), .18)
        with m.a(0, 0, 4.4):
            m.falot(1.8)
    with m.a(0, 0, 1):
        # balance romaine
        with m.a(-6, -9.4):
            for s in (-1, 1):
                m.poutre("Wood", (s * 2, -1, 0), (0, 0, 7), .35), m.poutre("Wood", (s * 2, 1, 0), (0, 0, 7), .35)
            m.poutre("Trim", (-2.6, 0, 6), (2.4, 0, 6.2), .16, .26)
            for x, z in ((-2.5, 3.0), (2.3, 3.3)):
                for i in range(3):
                    a = math.tau * i / 3
                    m.poutre("Trim", (x, 0, 6), (x + .9 * math.cos(a), .9 * math.sin(a), z), .05)
                m.tour("Cuivre", [(.4, z - .25), (1.0, z), (.95, z + .05), (.35, z - .18)], 12, x, 0)
            m.sac(-2.5, 0, 3.0, .5), m.col((0, 0, 3), (5, 2, 6))
        for i, (x, e) in enumerate(((-17, 1), (-14.4, .8), (-12.4, .6))):   # mesures à grain
            m.tour("WoodB", [(1.3 * e, 0), (1.35 * e, 1.7 * e), (1.2 * e, 1.7 * e), (1.2 * e, 1.3 * e)], 14, x, 9.4), m.tour("Paille", [(1.2 * e, 1.35 * e), (.05, 1.75 * e)], 12, x, 9.4, bouchons=False)
            for q in (.3, 1.4):
                m.tour("Trim", [(1.33 * e, q * e), (1.39 * e, (q + .1) * e), (1.34 * e, (q + .2) * e)], 14, x, 9.4, bouchons=False)
        m.table(9, -9.4, 9, 3), m.table(-19, 0, 7, 3, 90), m.table(18, 6, 8, 3)
        for i in range(3):
            m.panier(6.4 + i * 2.5, -9.4, 3.2, ("Fleur", "Accent", "Paille")[i])
        m.caisse(18.6, 6, 3.2, (2.4, 1.8, 1), plein="Fleur"), m.miche(15.8, 6, 3.2, .6), m.miche(16.7, 6.3, 3.2, .5), m.miche(-19, 1.4, 3.2, .7), m.cruche(-19, -1.2, 3.2, .9)
        for p in ((5, 9.6), (6.7, 9.9), (5.8, 8.2)):
            m.sac(*p)
        m.sac(20.6, -8.6, 0, 1.1, "Paille"), m.tonneau(-21.6, -10.6), m.tonneau(-19.2, -10.8, 0, .9, 2.2), m.caisse(12.4, 10, 0, (2.6, 2, 1.8), 8)
        for x in (-12.5, 12.5):
            with m.a(x, -5, 11.6):
                m.falot(1.5)
            with m.a(x, 5, 11.6):
                m.falot(1.5)
    m.point("marchand_1", 9, -6.2, 1), m.point("marchand_2", 18, 9, 1), m.point("peseur", -6, -6.6, 1), m.point("centre", 0, 0, 1)


# ================================================================================================= moulin de Brèchemoulin
MZ = 46


@modele("moulin_brechemoulin", "Moulin de Brèchemoulin : tour fendue par une grande brèche, recousue de planches et d'agrafes de fer, galerie, calotte de bardeaux, trappe de la cave qui respire.",
        dict(BARDEAU, Stone=(196, 184, 160), Wall=(230, 216, 186), Accent=(150, 92, 52), _alias=O.ALIAS_UNIQUE_BARDEAU))
def moulin(m):
    m.deforme = penche(30, 0, 12, .3, 91)

    def R(z):
        return 13 - 4.6 * (z / 42) ** .8
    n = 40 if not m.lod else 18
    rangs = 16 if not m.lod else 7
    H = 42
    # brèche : zone sans pierre, plus large en haut, face à -Y un peu à droite
    c0 = -math.pi / 2 + .52

    def dans(a, z):
        if z < 9 or z > 38:
            return False
        d = (a - c0 - .16 * math.sin(z * .55) - .012 * (z - 20) + math.pi) % math.tau - math.pi
        return abs(d) < .10 + .20 * (z - 9) / 29
    P = {}
    for q in (0, 1):
        for j in range(rangs + 1):
            for i in range(n):
                z, a = H * j / rangs, math.tau * i / n
                r = R(z) - q * 1.6 + m.u(-.09, .09)
                P[q, j, i] = (r * math.cos(a), r * math.sin(a), z)
    ouvert = {(j, i) for j in range(rangs) for i in range(n) if dans(math.tau * (i + .5) / n, H * (j + .5) / rangs)}
    f_out, f_in = [], []
    V = list(P)
    ix = {k: t for t, k in enumerate(V)}
    for j in range(rangs):
        for i in range(n):
            k = (i + 1) % n
            if (j, i) in ouvert:
                for (dj, di, a, b) in ((0, -1, (j, i), (j + 1, i)), (0, 1, (j + 1, k), (j, k)), (-1, 0, (j, k), (j, i)), (1, 0, (j + 1, i), (j + 1, k))):
                    if ((j + dj), (i + di) % n) not in ouvert:
                        f_in.append((ix[(0, *a)], ix[(0, *b)], ix[(1, *b)], ix[(1, *a)]))
                continue
            f_out.append((ix[0, j, i], ix[0, j, k], ix[0, j + 1, k], ix[0, j + 1, i]))
    m.ajoute("Stone", [P[k] for k in V], f_out + f_in)
    m.ajoute("Trim", [P[1, j, i] for j in range(rangs + 1) for i in range(n)], [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(3, rangs - 1) for i in range(n) if (j, i) in ouvert or (j, (i + 1) % n) in ouvert or (j, i - 1) in ouvert])
    for k in range(4):
        m.col((0, 0, 21), (23, 9.5, 42), k * 45)
    # planches et agrafes sur la brèche
    if not m.lod:
        z = 9.5
        while z < 37.5:
            a = c0 + .16 * math.sin(z * .55) + .012 * (z - 20)
            w = 2 * R(z) * (.16 + .22 * (z - 9) / 29) + 1.6
            if m.rng.random() < .8:
                r = R(z) + .22
                t = Vector((-math.sin(a), math.cos(a), 0))
                o = Vector((r * math.cos(a), r * math.sin(a), z))
                inc = m.u(-.12, .12)
                w *= m.u(.82, 1.08)
                m.poutre("WoodB", tuple(o - t * w / 2 + Vector((0, 0, -w * inc))), tuple(o + t * w / 2 + Vector((0, 0, w * inc))), .28, m.u(.8, 1.25), g=.05)
                for s in (-1, 1):
                    e = o + t * s * (w / 2 - .4) + Vector((0, 0, s * w * inc))
                    m.bc("Trim", e.x + .22 * math.cos(a), e.y + .22 * math.sin(a), e.z, .22, .22, .22)
            z += m.u(1.1, 1.7)
        for z in (12, 19, 26, 33):        # grandes agrafes de fer
            a = c0 + .16 * math.sin(z * .55) + .012 * (z - 20)
            w = 2 * R(z) * (.16 + .22 * (z - 9) / 29) + 4.6
            Q = []
            for i in range(9):
                b = a + w / R(z) * (i / 8 - .5)
                Q.append(((R(z) + .52) * math.cos(b), (R(z) + .52) * math.sin(b), z + .4))
            D.tube(m, "Trim", Q, .2, 6, m.T)
            for q in (Q[0], Q[-1]):
                m.poutre("Trim", (q[0], q[1], q[2] - 1.1), (q[0], q[1], q[2] + 1.1), .4)
        for _ in range(60):
            a, z = m.u(0, math.tau), m.u(.4, 40)
            if not dans(a, z):
                with m.a(0, 0, 0, math.degrees(a) + 90):
                    m.pierre("Stone", (0, -R(z) - .02, z), (m.u(1.2, 2.4), .55, m.u(.8, 1.4)))
        for i in range(18):
            with m.a(0, 0, 0, i * 20):
                if i not in (0, 17, 1):
                    m.pierre("Stone", (0, -13.2, .9), (4.4, 1.6, m.u(1.6, 2.6)))
    # porte et fenêtres
    with m.a(0, -12.7, 0):
        m.bc("StoneB", 0, .9, 5.2, 7.6, 2.4, 10.4, g=.05), m.porte(-2.6, 2.6, .4, 9.2, -.6, "Accent")
        m.versant((-4.6, -3.6, 10), (4.6, -3.6, 10), (4.6, .8, 12.6), (-4.6, .8, 12.6), 1.5, 1.7)
        for s in (-1, 1):
            m.poutre("Wood", (s * 3.9, -.2, 7), (s * 3.9, -3.2, 10), .45, arc=-.3)
    for a, z in ((200, 14), (90, 24), (150, 31), (300, 30)):
        with m.a(0, 0, 0, a):
            with m.a(0, -R(z) - .15, z):
                m.fenetre(-1.6, 1.6, 0, 4, applique=True, volets="Accent"), m.bc("StoneB", 0, .1, 4.5, 4.6, .8, .8, g=.04)
    # galerie de bois
    zg, rg, k = 18.5, 14.8, 16
    for i in range(k):
        a, b = math.tau * i / k, math.tau * (i + 1) / k
        c, d, e, f = math.cos(a), math.sin(a), math.cos(b), math.sin(b)
        m.hexa("WoodB", [(10.2 * c, 10.2 * d, zg), (rg * c, rg * d, zg), (rg * e, rg * f, zg), (10.2 * e, 10.2 * f, zg)], [(10.2 * c, 10.2 * d, zg + .4), (rg * c, rg * d, zg + .4), (rg * e, rg * f, zg + .4), (10.2 * e, 10.2 * f, zg + .4)])
        m.poutre("Wood", (10.8 * c, 10.8 * d, zg - 4.4), (14.2 * c, 14.2 * d, zg - .2), .55, .6), m.poutre("Wood", (10 * c, 10 * d, zg - .3), (rg * c, rg * d, zg - .3), .55, .6)
        m.poutre("Wood", (rg * .98 * c, rg * .98 * d, zg + .3), (rg * .98 * c, rg * .98 * d, zg + 4), .42)
        for z in (2.1, 3.7):
            m.poutre("Wood", (rg * .98 * c, rg * .98 * d, zg + z), (rg * .98 * e, rg * .98 * f, zg + z), .28, .36)
    # calotte
    m.tour("Wood", [(9.4, H - .6), (10, H), (10, H + .9), (9.4, H + 1)], 20)
    m.tour("Trim", [(9, H), (9, H + .5)], 20)
    k = 14 if not m.lod else 8
    zs = [(10.6, H + .6), (9.9, H + 3.4), (8.2, H + 6.6), (5.4, H + 9.6), (1.0, H + 12)]
    for (r0, z0), (r1, z1) in zip(zs, zs[1:]):
        for i in range(k):
            a, b = math.tau * i / k, math.tau * (i + 1) / k
            m.versant((r0 * math.cos(a), r0 * math.sin(a), z0), (r0 * math.cos(b), r0 * math.sin(b), z0), (r1 * math.cos(b), r1 * math.sin(b), z1), (r1 * math.cos(a), r1 * math.sin(a), z1), 1.7, 1.9, epais=.1)
    m.tour("Trim", [(1.4, H + 11.8), (.5, H + 12.8), (.7, H + 13.3), (.05, H + 14.4)], 10)
    m.bc("Wood", 0, -9.6, MZ + 1, 3.6, 4.4, 3.8, g=.06), m.cyl("Trim", (0, -11.4, MZ + 1), (0, -13.4, MZ + .8), .75, n=12)
    m.point("moyeu_ailes", 0, -14.2, MZ + .75)
    m.poutre("Wood", (0, 9, MZ), (0, 24, 6), .7, .9), m.poutre("Wood", (-5, 8.6, MZ), (0, 22, 10), .45), m.poutre("Wood", (5, 8.6, MZ), (0, 22, 10), .45)
    m.poutre("Wood", (-1.6, 24, 0), (.3, 23.4, 7), .5), m.poutre("Wood", (1.6, 24, 0), (-.3, 23.4, 7), .5)
    # trappe de la cave qui respire, sous un muret, contre le flanc est
    with m.a(17.6, -6.4, 0, 24):
        m.hexa("Stone", [(-3.4, -4.6, 0), (3.4, -4.6, 0), (3.4, 4.6, 0), (-3.4, 4.6, 0)], [(-3.4, -4.6, 1.2), (3.4, -4.6, 1.2), (3.4, 4.6, 4.8), (-3.4, 4.6, 4.8)])
        inc = Matrix.Rotation(math.atan2(3.6, 9.2), 4, "X")
        with m.a(0, 0, 3.15, 0, inc):
            for s in (-1, 1):
                for i in range(3):
                    m.bx("Accent", s * (.1 + i * .84) - (.8 if s < 0 else 0), -4.2, -.05, .78, 8.2, .3, .02)
                for y in (-3, 2.6):
                    m.bx("Trim", .15 if s > 0 else -2.55, y, .27, 2.4, .5, .1)
                m.anneau("Trim", (s * .55, -.6, .5), .42, .08, 10, 5, "X")
            for y in (-4.4, 4.2):
                m.poutre("Wood", (-3.1, y, .1), (3.1, y, .1), .5)
            m.poutre("WoodB", (-2.8, -.2, .75), (2.8, .3, .75), .5, .4)
        m.col((0, 0, 1.5), (6.8, 9.2, 3)), m.point("cave_qui_respire", 0, -8, 0)
    # abords : meule de pierre couchée, sacs de farine, charrette basse
    with m.a(-15.6, -9.6, 1.2, 0, Matrix.Rotation(.16, 4, "X")):
        m.tour("StoneB", [(3.2, 0), (3.2, 1.0), (.7, 1.05), (.7, .6)], 24)
        for i in range(12 if not m.lod else 0):
            a = math.tau * i / 12
            m.poutre("Trim", (.9 * math.cos(a), .9 * math.sin(a), 1.05), (3.0 * math.cos(a + .35), 3.0 * math.sin(a + .35), 1.05), .1, .06)
    m.pierre("Stone", (-15.6, -8, .6), (3, 2, 1.4))
    for p in ((7.6, -15.6), (9.4, -14.8), (8.4, -17.2)):
        m.sac(*p)
    m.sac(5.4, -15.8, 0, 1.1, "Cloth"), m.tonneau(-6.2, -15.2), dalles(m, [(0, -17.6, 1.6), (.6, -21, 1.5), (-.3, -24.4, 1.4)])


@modele("moulin_brechemoulin_ailes", "Ailes du moulin, suspendues : origine au moyeu, tourner autour de Y (axe de façade). À poser au point `moyeu_ailes`.",
        dict(Cloth=(228, 214, 184)), "moulin_brechemoulin")
def ailes(m):
    m.cyl("Wood", (0, 1.0, 0), (0, -1.1, 0), 1.1, .95, 12), m.cyl("Trim", (0, -.9, 0), (0, -1.5, 0), .5, .3, 10)
    for i in range(4):
        with m.a(0, 0, 0, 0, Matrix.Rotation(math.pi / 2 * i + .35, 4, "Y")):
            m.poutre("Wood", (0, 0, -.6), (0, -.25, 30), .85, .75, haut=(0, 1, 0), fin=.5, g=.03)
            for x in (3.0, 5.6):
                m.poutre("WoodB", (x, -.1 - .04 * x, 5.4), (x * .92, -.35 - .04 * x, 29.4), .24, .24)
            m.poutre("WoodB", (-1.3, .1, 5.4), (-1.2, -.1, 29.4), .24, .24)
            for k in range(13):
                z = 5.6 + k * 1.95
                m.poutre("WoodB", (-1.5, .1 - z * .008, z), (5.9 * (1 - .003 * z), -.3 - z * .01, z), .22, .26, g=.03)
            # toile creusée par le vent, rapiécée ; une aile est à moitié ferlée
            zf = 29 if i != 2 else 19
            nu, nv = 5, 8
            P = [(5.7 * u / nu, .16 - .5 * math.sin(math.pi * u / nu) * .6 - .28 - .02 * z, z) for v in range(nv + 1) for z in [lerp(5.8, zf, v / nv)] for u in range(nu + 1)]
            F = [(v * (nu + 1) + u, v * (nu + 1) + u + 1, (v + 1) * (nu + 1) + u + 1, (v + 1) * (nu + 1) + u) for v in range(nv) for u in range(nu)]
            m.toile("Cloth", P, F)
            if i == 2:
                m.tube("Cloth", [(q, -.7 - .1 * math.sin(q * 3), zf + .3) for q in (0, 1.2, 2.4, 3.6, 4.8, 5.6)], .5, 7)
            for u, z in ((2.2, 12 + i * 3), (4.0, 20 - i * 2)):
                m.bc("AccentB" if i % 2 else "WoodB", u, -.68 - .02 * z, z, 1.5, .05, 1.9)
