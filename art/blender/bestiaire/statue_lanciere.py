"""Statue Veilleuse (docs/monstres/boss/statue_veilleuse.md) : gardienne de pierre claire arrachée à son socle, dont les éclats collent
encore aux pieds. Visage de marbre fendu, yeux grands ouverts qui ne cillent pas, ailes de pierre dressées ; sa lance porte une veilleuse.

Pas de capture : la fiche du boss fait foi. Niveau des 38 modèles de référence (environ 3 000 triangles). Le bras droit est plié sur la
lance dressée : le geste partagé `lame` la couche vers l'avant, en estocade."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "statue_lanciere", "Massif", 15, 3300, "boss"
MATIERES = {
    "marbre": {"hex": "#E8E2D0", "matiere": "pierre", "force": .45},
    "pierre": {"hex": "#B9B3A6", "matiere": "pierre", "force": .6},
    "ombre": {"hex": "#6F7280", "matiere": "pierre", "force": .6},
    "or": {"hex": "#E9B84A", "matiere": "metal", "force": .7},
    "mousse": {"hex": "#7C9A58", "matiere": "mousse"},
    "lueur": {"hex": "#7FD4FF", "matiere": "lueur"},
}
VUE = (26, 6)
CENTRE = (0, 0)
R2 = math.sqrt(2)


def taille(m, role, c, bas, haut, h, axe=(0, 0, 1), avant=(0, -1, 0), e=.14):
    """Bloc à quatre pans chanfreiné, effilé : `bas` et `haut` = (largeur, profondeur), h = hauteur le long de `axe`. 28 triangles."""
    c, a = V(c), V(axe).normalized()
    x = a.cross(V(avant)).normalized()
    S = []
    for t, r in ((-.5, e), (-.5 + e / h, 0), (.5 - e / h, 0), (.5, e)):
        w, p = (bas[i] + (haut[i] - bas[i]) * (t + .5) for i in (0, 1))
        S.append((c + a * h * t, (w / 2 - r) * R2, (p / 2 - r) * R2))
    L(m, S, role, n=4, phase=.5, debut="plat", fin="plat", cote=x, haut=avant)


def rune(m, pts, r=.085, vers=(0, 1, 0)):
    """Trait de lumière gravé, projeté sur la pierre le long de `vers`."""
    d, suite = V(vers).normalized(), []
    for p in pts:
        t = sur_peau(m, V(p) - d * 8, d)
        if t:
            suite.append(t[0] - d * r * .3)
    if len(suite) > 1:
        tube(m, "lueur", suite, [r] * len(suite), n=4)


def penne(m, role, base, bout, l, ep, n):
    """Plume taillée dans la pierre : lame épaisse à pointe biseautée."""
    b, t = V(base), V(bout)
    d = t - b
    c = d.cross(V(n)).normalized()
    m.plaque(role, [b - c * l * .6, b + c * l * .6, b + d * .72 + c * l, t + c * l * .1, b + d * .86 - c * l * .8, b + d * .55 - c * l], ep, normale=n)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 4.9)), ("Poitrine", (0, 0, 5.7)), ("Tete", (0, -.35, 9.2)),
                 ("EpauleG", (2.35, 0, 8.6)), ("CoudeG", (3.45, .1, 6.8)), ("PoingG", (3.75, -.6, 5.0)),
                 ("EpauleD", (-2.35, 0, 8.6)), ("CoudeD", (-3.5, .2, 6.9)), ("PoingD", (-3.85, -1.85, 6.5))):
        m.pivot(n, p)
    for n, p in (("Hanche", (1.0, 0, 4.7)), ("Genou", (1.2, -.1, 2.8)), ("Pied", (1.25, .1, 1.0))):
        m.pivot2(n, p)

    # ------------------------------------------------------------------ torse, cuirasse, ailes
    with m.art("Poitrine"):
        L(m, [((0, 0, 5.5), 1.15, .9), ((0, 0, 6.3), 1.3, 1.0), ((0, -.05, 7.6), 2.05, 1.35), ((0, 0, 8.7), 2.1, 1.2), ((0, .05, 9.25), .95, .8)],
          "pierre", n=8, phase=.5, debut="plat", fin="plat")
        with m.miroir():
            taille(m, "marbre", (.92, -1.02, 8.0), (1.5, .8), (1.8, .8), 1.5, axe=(-.12, .14, 1), avant=(.25, -1, 0), e=.16)     # cuirasse
            taille(m, "marbre", (.6, -.9, 6.55), (.95, .6), (1.15, .6), 1.15, axe=(-.05, -.08, 1), avant=(.2, -1, 0), e=.12)
            rune(m, [(.55, 0, 8.5), (1.35, 0, 8.3), (1.1, 0, 7.75), (.6, 0, 7.6)])
        # œil gravé au cœur de la cuirasse : amande d'or, prunelle de lumière
        am = lambda k, y: [(1.0 * k, y, 8.05), (.45 * k, y, 8.05 + .5 * k), (-.45 * k, y, 8.05 + .5 * k), (-1.0 * k, y, 8.05), (-.45 * k, y, 8.05 - .5 * k), (.45 * k, y, 8.05 - .5 * k)]
        m.plaque("or", am(.88, -1.5), .4, normale=(0, -1, 0))
        m.plaque("ombre", am(.62, -1.72), .08, normale=(0, -1, 0))
        m.bloc("lueur", (0, -1.74, 8.05), (.3, .14, .3), n=6, k=1, axe=(0, 1, 0))
        L(m, [((0, 0, 9.0), 1.35, 1.05), ((0, 0, 9.3), 1.15, .95)], "or", n=8, phase=.5, debut="plat", fin="plat")               # gorgerin
        with m.miroir():
            # aile repliée : bras de l'aile, puis quatre grandes pennes en éventail
            n = V((.28, 1, 0)).normalized()
            L(m, [((.7, 1.15, 8.1), .5, .5), ((2.0, 1.7, 10.3), .55, .5), ((3.3, 1.75, 11.1), .4, .38)], "marbre", n=6, debut="plat", fin="plat", cote=(0, 1, 0))
            P = (((2.9, 10.7), (5.7, 13.5), .72), ((2.8, 10.4), (6.7, 11.7), .8), ((2.45, 10.1), (6.5, 9.7), .84),
                 ((2.0, 9.6), (5.6, 7.7), .84), ((1.5, 9.0), (4.3, 5.9), .8), ((1.0, 8.4), (2.7, 4.7), .74))
            for k, ((x0, z0), (x1, z1), l) in enumerate(P):
                penne(m, "marbre" if k % 2 == 0 else "pierre", (x0, 1.95 + k * .1, z0), (x1, 1.75 + k * .1, z1), l, .3, n)
            for x, z in ((3.15, 10.85), (2.55, 10.2), (1.75, 9.3)):                       # couvertures, à la naissance des pennes
                penne(m, "marbre", (x - .5, 1.62, z), (x + 1.25, 1.52, z - .55), .55, .34, n)
            m.bloc("or", (2.0, 1.62, 10.35), (.42, .75, .42), n=6, k=1, axe=(0, 1, 0))
            for k in (0, 2, 4):
                (x0, z0), (x1, z1), _ = P[k]
                q = lambda t: (x0 + (x1 - x0) * t, 0, z0 + (z1 - z0) * t)
                for vers in ((0, -1, 0), (0, 1, 0)):
                    rune(m, [q(.62), q(.86)], .085, vers)
        taille(m, "mousse", (1.2, .15, 9.0), (1.0, 1.2), (.6, .8), .34, axe=(.5, 0, 1), e=.08)

    # ------------------------------------------------------------------ tête : visage de marbre, casque à couronne
    with m.art("Tete"):
        taille(m, "pierre", (0, -.1, 9.35), (.95, .95), (1.1, 1.0), .7, e=.08)
        L(m, [((0, -.35, 9.45), .62, .62), ((0, -.42, 9.95), 1.02, .98), ((0, -.35, 10.7), 1.2, 1.12), ((0, -.2, 11.5), 1.08, 1.05)], "marbre", n=8, phase=.5, debut="plat", fin="plat")
        with m.miroir():
            m.plaque("ombre", [(.14, -1.52, 10.42), (.42, -1.52, 10.16), (.92, -1.42, 10.3), (1.02, -1.4, 10.72), (.6, -1.5, 10.86), (.18, -1.54, 10.7)], .26, normale=(.12, -1, 0))
            m.plaque("lueur", [(.24, -1.66, 10.44), (.46, -1.66, 10.28), (.8, -1.6, 10.38), (.86, -1.58, 10.64), (.56, -1.66, 10.74), (.28, -1.67, 10.62)], .1, normale=(.12, -1, 0))
            m.plaque("ombre", [(.42, -1.74, 10.5), (.55, -1.74, 10.36), (.68, -1.74, 10.5), (.55, -1.74, 10.66)], .06, normale=(.12, -1, 0))     # prunelle fixe
            taille(m, "marbre", (.6, -1.5, 10.98), (.32, .4), (.24, .34), 1.1, axe=(1, .16, .3), e=.07)                              # sourcil sévère
            taille(m, "marbre", (.74, -1.16, 9.98), (.42, .4), (.5, .5), .55, axe=(.35, 0, 1), e=.09)                                # pommette
            # casque : joue d'or et mèche de pierre taillée
            m.plaque("or", [(1.02, -.95, 11.1), (1.42, -.5, 11.1), (1.35, -.4, 10.0), (.98, -.85, 9.35), (1.08, -1.1, 10.2)], .24, normale=(.8, -.6, 0))
            L(m, [((1.05, .35, 11.0), .5, .55), ((1.4, .45, 9.9), .42, .5), ((1.3, .3, 8.95), .1, .14)], "pierre", n=5, debut="plat", fin="plat")
        taille(m, "marbre", (0, -1.62, 10.45), (.42, .46), (.26, .24), .85, axe=(0, .2, 1), e=.07)                                   # nez droit
        m.plaque("ombre", [(-.36, -1.36, 9.72), (0, -1.42, 9.8), (.36, -1.36, 9.72), (.2, -1.38, 9.62), (-.2, -1.38, 9.62)], .16, normale=(0, -1, 0))
        taille(m, "marbre", (0, -1.08, 9.42), (.42, .5), (.62, .56), .34, e=.07)                                                     # menton
        # fêlure qui part de l'œil, et larme de lumière
        tube(m, "lueur", [(.62, -1.56, 10.2), (.72, -1.42, 9.95), (.56, -1.36, 9.72), (.62, -1.2, 9.42)], [.07, .08, .07, .02], n=4)
        # diadème et cinq rayons
        L(m, [((0, -.28, 11.15), 1.36, 1.3), ((0, -.24, 11.62), 1.4, 1.34)], "or", n=8, phase=.5, debut="plat", fin="plat")
        L(m, [((0, -.2, 11.5), 1.15, 1.1), ((0, -.1, 12.05), .7, .68)], "pierre", n=8, phase=.5, debut="rien", fin="plat")
        for a, h in ((0, 1.75), (.78, 1.25), (-.78, 1.25), (1.6, .95), (-1.6, .95)):
            o = V((math.sin(a), -math.cos(a), 0))
            p = V((0, -.24, 11.5)) + o * 1.3
            L(m, [(p, .3, .14), (p + o * .12 + V((0, 0, h * .55)), .24, .13), (p + o * .3 + V((0, 0, h)), 0, 0)], "or", n=4, debut="plat", fin="pointe", cote=(math.cos(a), math.sin(a), 0))
        m.bloc("lueur", (0, -1.72, 11.55), (.22, .16, .34), n=4, k=1)

    # ------------------------------------------------------------------ bassin : jupe de pierre plissée
    with m.art("Bassin"):
        L(m, [((0, 0, 4.4), 1.35, 1.05), ((0, 0, 5.5), 1.2, .95)], "ombre", n=8, phase=.5, debut="plat", fin="plat")
        L(m, [((0, 0, 5.2), 1.42, 1.15), ((0, 0, 5.62), 1.34, 1.08)], "or", n=8, phase=.5, debut="plat", fin="plat")
        taille(m, "marbre", (0, -1.2, 3.85), (.85, .3), (1.25, .42), 2.7, axe=(0, .14, 1), e=.1)
        taille(m, "marbre", (0, 1.15, 3.95), (1.5, .3), (1.5, .42), 2.4, axe=(0, -.12, 1), e=.1)
        m.plaque("or", [(-.32, -1.48, 4.3), (0, -1.42, 4.75), (.32, -1.48, 4.3), (0, -1.56, 3.85)], .14, normale=(0, -1, .1))
        with m.miroir():
            taille(m, "pierre", (1.3, -.5, 4.45), (.95, 1.2), (.8, .95), 1.6, axe=(-.2, .1, 1), avant=(.7, -1, 0), e=.12)

    # ------------------------------------------------------------------ bras
    def bras_pierre(s, E, C, P):
        c = "G" if s > 0 else "D"
        E, C, P = V(E), V(C), V(P)
        a = (P - C).normalized()
        with m.art("Epaule" + c):
            L(m, [(E, .72, .72), (C, .58, .58)], "pierre", n=6, debut="plat", fin="plat")
            taille(m, "marbre", E + V((s * .5, 0, .12)), (1.7, 2.1), (1.3, 1.5), 1.35, axe=(s * .5, 0, 1), e=.2)
            taille(m, "or", E + V((s * .28, 0, -.42)), (1.75, 2.25), (1.75, 2.25), .3, axe=(s * .5, 0, 1), e=.08)
        with m.art("Coude" + c):
            L(m, [(C - a * .2, .56, .56), (C + a * .5, .82, .82), (P, .66, .66)], "marbre", n=6, debut="plat", fin="plat")
            L(m, [(P - a * .5, .84, .84), (P - a * .15, .8, .8)], "or", n=6, debut="plat", fin="plat")

    bras_pierre(1, (2.35, 0, 8.6), (3.45, .1, 6.8), (3.75, -.6, 5.0))
    with m.art("PoingG"):                                                                 # main ouverte, paume en avant : « halte »
        taille(m, "marbre", (3.82, -.75, 4.45), (1.15, .75), (1.0, .7), 1.1, axe=(-.05, .15, 1), e=.12)
        for k in range(3):
            taille(m, "marbre", (3.42 + k * .4, -.92, 3.55), (.3, .34), (.36, .44), .95, axe=(-.12 * (k - 1), .15, 1), e=.07)
        taille(m, "marbre", (3.12, -.95, 4.3), (.34, .38), (.4, .46), .95, axe=(.35, .2, 1), e=.07)

    C, P = V((-3.5, .2, 6.9)), V((-3.85, -1.85, 6.5))
    bras_pierre(-1, (-2.35, 0, 8.6), C, P)
    with m.art("PoingD"):
        h = V((-.05, -.08, 1)).normalized()
        H = P + V((0, -.55, 0))
        taille(m, "marbre", P + V((0, -.15, 0)), (1.15, 1.0), (1.15, 1.0), 1.25, axe=h, e=.12)
        for k in range(3):
            taille(m, "marbre", H + V((0, -.3, 0)) + h * (k - 1) * .42, (1.1, .6), (1.1, .6), .38, axe=h, e=.06)
        # lance : hampe d'or, contrepoids, fer ajouré où brûle la veilleuse
        tube(m, "or", [H - h * 5.4, H + h * 4.3], .19, n=6, debut="plat", fin="plat")
        L(m, [(H - h * 6.1, 0, 0), (H - h * 5.5, .36, .36), (H - h * 5.0, .22, .22)], "marbre", n=6, debut="pointe", fin="plat")
        T = H + h * 4.3
        L(m, [(T - h * .15, .3, .3), (T + h * .25, .72, .72), (T + h * .4, .72, .72)], "or", n=6, debut="plat", fin="plat")
        x, y = V((1, 0, .05)).normalized(), V((0, 1, .08)).normalized()
        m.bloc("lueur", T + h * 1.2, (.42, .42, .78), n=6, k=2, axe=h)                      # la flamme
        for s in (-1, 1):
            tube(m, "or", [T + h * .35 + x * s * .62, T + h * 1.2 + x * s * .85, T + h * 2.05 + x * s * .5], .13, n=4)
            tube(m, "or", [T + h * .35 + y * s * .6, T + h * 1.2 + y * s * .72, T + h * 2.05 + y * s * .4], .11, n=4)
            m.plaque("marbre", [T + h * 1.0 + x * s * .75, T + h * 1.9 + x * s * .6, T + h * 1.75 + x * s * 1.6], .26, normale=y)
        L(m, [(T + h * 1.95, .62, .3), (T + h * 2.35, .78, .3), (T + h * 4.1, 0, 0)], "marbre", n=4, debut="plat", fin="pointe", cote=x)

    # ------------------------------------------------------------------ jambes, pieds pris dans les éclats du socle
    with m.miroir():
        with m.art("HancheG"):
            L(m, [((1.0, 0, 4.75), .78, .8), ((1.2, -.1, 2.8), .62, .66)], "pierre", n=6, debut="plat", fin="plat")
            taille(m, "marbre", (1.16, -.62, 3.85), (.95, .4), (1.05, .5), 1.4, axe=(-.1, .08, 1), e=.12)
        with m.art("GenouG"):
            L(m, [((1.2, -.1, 2.9), .64, .68), ((1.25, .08, 2.0), .82, .88), ((1.25, .1, .95), .58, .62)], "marbre", n=6, debut="plat", fin="plat")
            taille(m, "or", (1.2, -.78, 2.8), (.62, .34), (.78, .4), .8, axe=(0, -.1, 1), e=.1)
            rune(m, [(1.0, 0, 2.15), (1.4, 0, 1.9), (1.2, 0, 1.45)], .07)
        with m.art("PiedG"):
            taille(m, "marbre", (1.28, -.4, .82), (1.2, 2.0), (.95, 1.35), .6, e=.12)
            taille(m, "ombre", (1.3, -.15, .3), (2.15, 2.6), (1.85, 2.2), .6, axe=(.03, 0, 1), avant=(.15, -1, 0), e=.1)
            taille(m, "pierre", (2.0, .55, .52), (.8, .9), (.5, .6), .8, axe=(.25, -.1, 1), avant=(.5, -1, 0), e=.1)
    with m.art("PiedG"):
        taille(m, "mousse", (1.95, -.95, .62), (.75, .7), (.4, .4), .3, e=.06)


THEME = "lumiere"
COULEURS_EFFET = ((127, 212, 255), (240, 214, 140))
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "balayage", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
