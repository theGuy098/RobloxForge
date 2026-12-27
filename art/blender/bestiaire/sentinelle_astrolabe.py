"""Sentinelle astrolabe (fiche 133, rare) : armure flottante sans jambes, torse fait de trois anneaux gradués autour d'un astre, heaume à fente en étoile, lance d'étoile."""
import math

from mathutils import Matrix
from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "sentinelle_astrolabe", "Flottant", 6.5, 5200, "rare"
ARTICULATIONS_EN_PLUS = {"AnneauA": "Corps", "AnneauB": "Corps", "AnneauC": "Corps"}
MATIERES = {
    "bleu": {"hex": "#20305A", "matiere": "metal"},
    "azur": {"hex": "#3F5C9A", "matiere": "metal"},
    "or": {"hex": "#C9A23A", "matiere": "metal"},
    "ivoire": {"hex": "#EFE4C2", "matiere": "metal"},
    "nuit": {"hex": "#0C1228", "matiere": "tissu"},
    "cyan": {"hex": "#7FDBFF", "matiere": "lueur"},
    "rose": {"hex": "#FF8FB1", "matiere": "pierre"},
}


def etoile(m, role, c, rh, rv, creux, ep):
    """Étoile à quatre branches vue de face."""
    c = V(c)
    pts = [c + V((0, 0, rv)), c + V((creux, 0, creux)), c + V((rh, 0, 0)), c + V((creux, 0, -creux)), c + V((0, 0, -rv)),
           c + V((-creux, 0, -creux)), c + V((-rh, 0, 0)), c + V((-creux, 0, creux))]
    m.plaque(role, pts, ep, normale=(0, -1, 0), releve=ep * .5)


def anneau(m, nom, r, ep, role, grad, rx, ry, nb):
    c = V((0, 0, 3.8))
    R = Matrix.Rotation(rx, 3, "X") @ Matrix.Rotation(ry, 3, "Y")
    n = 20
    m.pivot(nom, tuple(c))
    with m.art(nom):
        P = lambda a, q: c + R @ V((q * math.cos(a), 0, q * math.sin(a)))
        axe = R @ V((0, 1, 0))
        tube(m, role, [P(k / n * math.tau, r) for k in range(n + 1)], ep, n=4, cote=tuple(axe))
        for k in range(nb):
            a = k / nb * math.tau
            l = ep * (2.6 if k % 3 == 0 else 1.9)
            tube(m, grad, [P(a, r - l * .55), P(a, r + l * .55)], ep * .42, n=4, debut="plat", fin="plat", cote=tuple(axe))
        for a in (math.pi / 2, -math.pi / 2):
            m.bloc(grad, P(a, r), (ep * 1.8, ep * 1.8, ep * 1.8), n=5, k=1)


def astre(m):
    with m.art("Corps"):
        c = V((0, 0, 3.8))
        m.bloc("cyan", c, (.68, .68, .68), n=9, k=3)
        for d in ((0, -1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1)):
            d = V(d)
            m.corne("ivoire", [c + d * .6, c + d * .8, c + d * .98], .14, n=4, cote=(0, 1, 0) if d.y == 0 else (1, 0, 0))
        # essieu et cadran gravé au dos
        tube(m, "or", [(0, .55, 3.8), (0, 1.2, 3.8)], .16, n=6)
        revolution(m, ["bleu", "ivoire", "azur", "or"], [(0, 1.12), (.6, 1.12), (.96, 1.16), (1.0, 1.38), (0, 1.42)], n=16, axe=(0, 1, 0), centre=(0, 0, 3.8))
        for k in range(8):
            a = k / 8 * math.tau
            tube(m, "or", [(.66 * math.cos(a), 1.45, 3.8 + .66 * math.sin(a)), (.9 * math.cos(a), 1.43, 3.8 + .9 * math.sin(a))], .045, n=4)
        tube(m, "cyan", [(0, 1.47, 3.8), (.35, 1.47, 4.3)], [.07, .02], n=4)
        tube(m, "cyan", [(0, 1.47, 3.8), (-.45, 1.47, 3.75)], [.07, .02], n=4)
        # échine, gorgerin et plastron haut
        tube(m, "bleu", [(0, 1.15, 2.4), (0, 1.3, 3.8), (0, 1.0, 5.1), (0, .15, 5.35)], [.22, .3, .34, .3], n=8)
        L(m, [((0, 0, 5.05), .55, .42), ((0, -.05, 5.3), 1.15, .72), ((0, 0, 5.55), .6, .48)], "azur", n=10, cote=(1, 0, 0), debut="plat", fin="plat")
        tube(m, "or", [(1.17 * math.cos(a), -.05 + .76 * math.sin(a), 5.3) for a in [k / 16 * math.tau for k in range(17)]], .08, n=4, cote=(0, 0, 1))
        m.plaque("bleu", [(-.85, -.66, 5.28), (.85, -.66, 5.28), (.35, -.86, 4.95), (0, -.9, 4.68), (-.35, -.86, 4.95)], .14)
        tube(m, "or", [(-.85, -.75, 5.28), (-.35, -.95, 4.95), (0, -.99, 4.66), (.35, -.95, 4.95), (.85, -.75, 5.28)], .06, n=4)
        m.bloc("cyan", (0, -.97, 5.08), (.15, .08, .17), n=6)
        with m.miroir():
            tube(m, "or", [(.7, 0, 5.3), (1.55, 0, 5.2)], [.15, .12], n=6)
        # ceinture sous les anneaux, tassettes et pendule de laiton
        L(m, [((0, 0, 1.95), .35, .3), ((0, 0, 2.15), .85, .55), ((0, 0, 2.42), .55, .4)], "bleu", n=10, cote=(1, 0, 0), debut="plat", fin="plat")
        tube(m, "or", [(.86 * math.cos(a), .57 * math.sin(a), 2.16) for a in [k / 14 * math.tau for k in range(15)]], .085, n=4, cote=(0, 0, 1))
        for k in range(8):
            a = k / 8 * math.tau - math.pi / 2
            d, t = V((math.cos(a), .68 * math.sin(a), 0)), V((-math.sin(a), .68 * math.cos(a), 0))
            b = d * .78 + V((0, 0, 2.1))
            pts = [b + t * .27, b + d * .27 + t * .22 - V((0, 0, .5)), b + d * .34 - V((0, 0, .85)), b + d * .27 - t * .22 - V((0, 0, .5)), b - t * .27]
            m.plaque("azur" if k % 2 == 0 else "bleu", pts, .1)
            tube(m, "or", pts[1:4], .05, n=4)
        tube(m, "or", [(0, 0, 2.0), (0, 0, 1.15)], .09, n=6)
        L(m, [((0, 0, 1.25), .1, .1), ((0, 0, .85), .42, .3), ((0, 0, .55), .3, .22), ((0, 0, 0), 0, 0)], "or", n=8, cote=(1, 0, 0), fin="pointe")
        m.bloc("cyan", (0, -.31, .82), (.13, .07, .16), n=6)
        # quatre planètes en orbite
        for p, role, r in (((2.25, .9, 4.35), "rose", .3), ((-1.55, -1.3, 2.35), "ivoire", .25), ((1.75, -1.0, 2.5), "cyan", .2), ((-2.0, 1.4, 4.4), "rose", .22)):
            m.bloc(role, p, (r, r, r), n=6, k=2)
            tube(m, "or", [V(p) + V((r * 1.5 * math.cos(a), r * 1.5 * math.sin(a), r * .45 * math.cos(a))) for a in [k / 7 * math.tau for k in range(8)]], .03, n=3, cote=(0, 0, 1))


def tete(m):
    m.pivot("Tete", (0, 0, 5.6))
    with m.art("Tete"):
        L(m, [((0, 0, 5.5), .3, .3), ((0, 0, 5.85), .32, .32)], "nuit", n=8, cote=(1, 0, 0))
        L(m, (([((0, 0, 5.78), .55, .5), ((0, 0, 6.15), .76, .68), ((0, 0, 6.75), .72, .66), ((0, .03, 7.15), .45, .44), ((0, .05, 7.32), .08, .08)])),
          "bleu", n=12, cote=(1, 0, 0))
        # visage sombre enchâssé, bord d'or
        face_ = [(-.55, 6.75), (-.3, 6.95), (0, 6.99), (.3, 6.95), (.55, 6.75), (.54, 6.22), (.25, 5.9), (0, 5.8), (-.25, 5.9), (-.54, 6.22)]
        m.plaque("nuit", [(x, -.74, z) for x, z in face_], .14, normale=(0, -1, 0))
        tube(m, "or", [(x * 1.04, -.77 + abs(x) * .12, z) for x, z in face_ + face_[:1]], .075, n=4, cote=(0, 1, 0))
        # fente en étoile : le regard
        etoile(m, "cyan", (0, -.86, 6.38), .5, .5, .1, .08)
        with m.miroir():
            m.plaque("cyan", [(.14, -.85, 6.48), (.3, -.85, 6.6), (.46, -.83, 6.68), (.4, -.84, 6.5), (.24, -.85, 6.44)], .08, normale=(0, -1, 0))
            # ailettes de tempe et crête
            m.plaque("or", [(.7, -.15, 6.4), (.78, -.1, 6.85), (1.15, .25, 7.35), (.98, .2, 6.75), (.8, .1, 6.3)], .1)
            m.bloc("or", (.74, -.1, 6.45), (.14, .2, .2), n=8)
        tube(m, "or", [(0, -.68, 6.98), (0, -.55, 7.25), (0, 0, 7.42), (0, .55, 7.15), (0, .7, 6.6)], [.09, .11, .12, .1, .06], n=4, cote=(1, 0, 0))
        etoile(m, "ivoire", (0, -.74, 7.25), .2, .34, .055, .09)


def epaules_mains(m):
    for c, s in (("G", 1), ("D", -1)):
        m.pivot("Bras" + c, (s * 1.95, 0, 5.0))
        with m.art("Bras" + c):
            # épaulière en croissant, cornes vers le haut
            arc = [(1.45, 5.85), (1.55, 5.25), (2.0, 4.92), (2.55, 5.05), (2.85, 5.6)]
            L(m, [((s * x, 0, z), r, r * 1.15) for (x, z), r in zip(arc, (.04, .36, .55, .36, .04))], "azur", n=6, cote=(0, 1, 0), debut="pointe", fin="pointe")
            for y in (-.56, .56):
                tube(m, "or", [(s * x, y * f, z - .08) for (x, z), f in zip(arc, (.05, .7, 1.0, .7, .05))], .065, n=4, cote=(0, 1, 0))
            m.bloc("or", (s * 2.02, -.58, 4.97), (.21, .12, .21), n=8)
            m.bloc("cyan", (s * 2.02, -.7, 4.97), (.1, .05, .1), n=6)
            # gantelet détaché
            x = s * 2.45
            L(m, [((x, -.15, 4.15), .4, .4), ((x, -.25, 3.75), .34, .34), ((x, -.35, 3.3), .27, .27)], "bleu", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
            for z, r in ((4.14, .45), (3.32, .33)):
                tube(m, "or", [(x + r * math.cos(a), -.15 - (4.15 - z) * .24 + r * math.sin(a), z) for a in [k / 10 * math.tau for k in range(11)]], .07, n=4, cote=(0, 0, 1))
            m.bloc("cyan", (x, -.66, 3.8), (.11, .07, .2), n=6)
            poing(m, "ivoire", V((x, -.4, 2.95)), (0, 0, 1), (0, -1, 0), .42)
    # la lance, dans la main droite
    with m.art("BrasD"):
        x, y = -2.45, -.72
        tube(m, "or", [(x, y, .75), (x, y, 5.75)], .11, n=8)
        for z in (1.4, 2.5, 3.4, 4.6, 5.55):
            m.loft([(V((x, y, z - .09)), .17, .17), (V((x, y, z + .09)), .17, .17)], "bleu", n=8, debut="plat", fin="plat")
        m.corne("ivoire", [(x, y, .85), (x, y, .5), (x, y, .15)], .16, n=6)
        etoile(m, "ivoire", (x, y, 6.35), .55, .95, .15, .2)
        etoile(m, "cyan", (x, y - .15, 6.35), .24, .46, .08, .08)
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.corne("or", [(x + sx * .1, y, 6.35 + sz * .1), (x + sx * .26, y, 6.35 + sz * .26), (x + sx * .45, y, 6.35 + sz * .45)], .09, n=4, cote=(0, 1, 0))


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 3.8))
    astre(m)
    anneau(m, "AnneauA", 1.55, .11, "or", "ivoire", math.radians(8), 0, 15)
    anneau(m, "AnneauB", 1.27, .095, "ivoire", "or", math.radians(-28), math.radians(32), 12)
    anneau(m, "AnneauC", 1.0, .085, "or", "ivoire", math.radians(38), math.radians(-48), 9)
    tete(m)
    epaules_mains(m)


THEME = "astral"
COULEURS_EFFET = ((127, 219, 255), (201, 162, 58))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "rayon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
