"""Chérubin mécanique (fiche 130, commun) : petit automate d'ivoire et d'or, visière et joues rondes, halo en engrenage, ailes à cinq lames, mini-trompette."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "cherubin_mecanique", "Volant", 4.5, 4000, "commun"
ARTICULATIONS_EN_PLUS = {"Halo": "Tete", "BrasG": "Corps", "BrasD": "Corps"}
MATIERES = {
    "ivoire": {"hex": "#F3EAD2", "matiere": "os"},
    "or": {"hex": "#D4AF37", "matiere": "metal"},
    "ciel": {"hex": "#8FBCE6", "matiere": "metal"},
    "nuit": {"hex": "#4A5A8A", "matiere": "metal"},
    "blanc": {"hex": "#FFFFFF", "matiere": "metal"},
    "cyan": {"hex": "#66F2FF", "matiere": "lueur"},
}


def cercle(m, role, c, rx, ry, ep, n=10, k=4):
    c = V(c)
    tube(m, role, [c + V((rx * math.cos(a), ry * math.sin(a), 0)) for a in [i / n * math.tau for i in range(n + 1)]], ep, n=k, cote=(0, 0, 1))


def corps(m):
    m.pivot("Corps", (0, 0, 2.4))
    with m.art("Corps"):
        L(m, courbe([((0, 0, 1.72), .28, .24), ((0, 0, 2.05), .58, .48), ((0, -.02, 2.55), .66, .55), ((0, 0, 2.95), .48, .4), ((0, 0, 3.1), .22, .2)], 2),
          lambda f: "or" if f.i in (0, 3) else "ivoire", n=10, cote=(1, 0, 0))
        cercle(m, "or", (0, 0, 2.2), .65, .55, .065, n=12)
        cercle(m, "or", (0, -.02, 3.02), .36, .31, .1)
        # cœur d'horloge et filets
        c = V((0, -.57, 2.58))
        revolution(m, "or", [(.29, 0), (.25, .1), (.18, .06)], n=12, axe=(0, -1, 0), centre=tuple(c))
        m.bloc("cyan", c + V((0, -.05, 0)), (.17, .09, .17), n=8)
        with m.miroir():
            tube(m, "or", [(.22, -.55, 2.82), (.45, -.42, 2.72), (.6, -.25, 2.4)], .04, n=4)
            tube(m, "or", [(.16, -.57, 2.35), (.3, -.47, 2.0), (.2, -.35, 1.82)], .04, n=4)
            m.bloc("nuit", (.32, -.2, 1.78), (.2, .2, .17), n=6, k=2)
        # clé à remontoir et attaches d'ailes
        tube(m, "or", [(0, .5, 2.55), (0, 1.0, 2.55)], .09, n=6)
        for s in (-1, 1):
            tube(m, "or", [(0, 1.0, 2.55), (s * .25, 1.02, 2.82), (s * .42, 1.02, 2.55), (s * .25, 1.02, 2.3), (0, 1.0, 2.55)], .07, n=4, cote=(0, 1, 0))
        with m.miroir():
            m.bloc("nuit", (.4, .48, 2.85), (.22, .16, .24), n=6, k=2)


def tete(m):
    m.pivot("Tete", (0, -.05, 3.1))
    with m.art("Tete"):
        L(m, courbe([((0, -.05, 3.05), .35, .32), ((0, -.1, 3.3), .7, .62), ((0, -.1, 3.75), .76, .68), ((0, -.08, 4.15), .6, .55), ((0, -.05, 4.36), .2, .2)], 2),
          "ivoire", n=12, cote=(1, 0, 0))

        def P(x, z, av=.04):
            t = sur_peau(m, (x, -6, z), (0, 1, 0))
            return V((x, (t[0].y if t else -.7) - av, z))

        # visière : bandeau bleu nuit où brillent les deux grands yeux
        haut = [(-.66, 3.93), (-.35, 4.02), (0, 3.98), (.35, 4.02), (.66, 3.93)]
        bas = [(.66, 3.62), (.36, 3.46), (.1, 3.52), (-.1, 3.52), (-.36, 3.46), (-.66, 3.62)]
        for s in (-1, 1):
            m.plaque("nuit", [P(s * x, z, .05) for x, z in ((0, 3.98), (.35, 4.04), (.66, 3.94), (.66, 3.62), (.36, 3.45), (0, 3.55))], .12, normale=(0, -1, 0))
        tube(m, "or", [P(x, z, .1) for x, z in haut], [.06, .09, .075, .09, .06], n=5, cote=(0, 1, 0))
        tube(m, "or", [P(x, z, .08) for x, z in bas], .04, n=4, cote=(0, 1, 0))
        with m.miroir():
            y = P(.31, 3.72).y - .09
            m.bloc("cyan", (.31, y, 3.72), (.19, .07, .19), n=10, k=2)
            m.bloc("blanc", (.37, y - .07, 3.79), (.055, .03, .055), n=5, k=1)
            # joues rondes et oreilles-boulons
            m.bloc("ciel", P(.46, 3.32, -.03), (.16, .08, .12), n=7, k=2)
            revolution(m, ["or", "or", "nuit"], [(.27, 0), (.24, .14), (.11, .18), (0, .18)], n=8, axe=(1, 0, 0), centre=(.68, -.08, 3.68))
        # petit sourire
        tube(m, "nuit", [P(-.17, 3.31), P(-.08, 3.24), P(.08, 3.24), P(.17, 3.31)], .032, n=4, cote=(0, 1, 0))
        # mèche d'or et gemme du front
        m.bloc("cyan", P(0, 4.15, .05), (.1, .07, .12), n=6)
        tube(m, "or", [(0, -.6, 4.2), (0, -.4, 4.42), (0, .1, 4.45), (0, .5, 4.15)], [.06, .08, .08, .04], n=4, cote=(1, 0, 0))
    # halo : un engrenage, relié par une tige
    m.pivot("Halo", (0, .05, 4.85))
    with m.art("Halo"):
        c = V((0, .05, 4.85))
        axe = V((0, -.42, 1)).normalized()
        revolution(m, "or", [(.56, -.07), (.76, -.07), (.76, .07), (.56, .07), (.56, -.07)], n=14, axe=axe, centre=tuple(c))
        a = axe.orthogonal().normalized()
        b = axe.cross(a)
        for k in range(10):
            t = k / 10 * math.tau
            d, l = a * math.cos(t) + b * math.sin(t), b * math.cos(t) - a * math.sin(t)
            m.loft([(c + d * .73, .13, .07), (c + d * .96, .085, .07)], "or", n=4, debut="plat", fin="plat", cote=tuple(l))
        for k in range(4):
            t = k / 4 * math.tau
            m.bloc("cyan", c + (a * math.cos(t) + b * math.sin(t)) * .66 + axe * .09, (.06, .06, .06), n=4, k=1)
        tube(m, "or", [(0, .35, 4.2), (0, .55, 4.6), c + V((0, .6, .26))], .045, n=4)


def ailes(m):
    m.pivot2("Aile", (.45, .5, 2.9))
    m.pivot2("BoutAile", (1.35, .6, 3.3))
    with m.miroir():
        for art, lames in (("AileG", ((-58, 1.15), (-28, 1.35))), ("BoutAileG", ((2, 1.3), (30, 1.4), (58, 1.3)))):
            with m.art(art):
                base = V((.75, .55, 2.95)) if art == "AileG" else V((1.35, .62, 3.3))
                for i, (ang, l) in enumerate(lames):
                    a = math.radians(ang)
                    d, t = V((math.cos(a), 0, math.sin(a))), V((-math.sin(a), 0, math.cos(a)))
                    y = V((0, i * .05, 0))
                    q = lambda u, v, dy=0: base + y + d * u + t * v + V((0, dy, 0))
                    m.plaque("or", [q(0, .16), q(l * .75, .27), q(l * 1.12, .02), q(l * .7, -.22), q(0, -.14)], .09, normale=(0, -1, 0))
                    m.plaque("blanc", [q(.12, .09, -.07), q(l * .72, .18, -.07), q(l * .97, .02, -.07), q(l * .68, -.12, -.07), q(.12, -.07, -.07)], .05, normale=(0, -1, 0))
                    m.bloc("or", q(.2, .01, -.11), (.08, .05, .08), n=4, k=1)
                if art == "AileG":
                    tube(m, "or", [(.42, .5, 2.9), (.85, .52, 3.05), (1.38, .55, 3.34)], [.16, .15, .13], n=6)
                else:
                    m.bloc("or", base + V((0, -.08, 0)), (.24, .18, .24), n=7, k=2)
                    m.bloc("cyan", base + V((0, -.26, 0)), (.11, .06, .11), n=6)


def membres(m):
    for c, s in (("G", 1), ("D", -1)):
        m.pivot("Bras" + c, (s * .68, -.05, 2.75))
        with m.art("Bras" + c):
            e = V((s * .98, -.15, 2.3))
            p = V((s * .72, -.8, 2.42)) if s < 0 else V((s * 1.02, -.5, 1.98))
            m.bloc("or", (s * .7, -.05, 2.78), (.27, .26, .26), n=7, k=2)
            tube(m, "ivoire", [(s * .75, -.05, 2.72), e], [.16, .13], n=8)
            m.bloc("nuit", e, (.15, .15, .15), n=6, k=1)
            L(m, [(e, .12, .12), (e.lerp(p, .55), .2, .2), (p, .14, .14)], "ivoire", n=8, debut="plat", fin="plat")
            m.bloc("or", p, (.2, .2, .2), n=6, k=2)
            for k in (-1, 0, 1):
                m.bloc("or", p + V((k * .1, -.17, -.07)), (.06, .1, .07), n=4, k=1)
        m.pivot("Serre" + c, (s * .32, 0, 1.75))
        with m.art("Serre" + c):
            tube(m, "ivoire", [(s * .32, 0, 1.78), (s * .36, -.02, 1.35)], [.14, .11], n=8)
            m.bloc("nuit", (s * .36, -.02, 1.36), (.13, .13, .12), n=6, k=1)
            L(m, [((s * .37, .05, 1.35), .17, .17), ((s * .39, -.08, 1.02), .27, .25), ((s * .4, -.26, .85), .19, .15)], "or", n=10, cote=(1, 0, 0))
            cercle(m, "ciel", (s * .375, 0, 1.2), .2, .2, .045, n=8, k=3)
    # la trompette, dans la main droite
    with m.art("BrasD"):
        a, b = V((-.55, -.72, 2.52)), V((-1.25, -1.9, 2.85))
        d = (b - a).normalized()
        tube(m, "or", [a, b - d * .4], .09, n=8)
        revolution(m, ["or", "or", "ivoire", "nuit"], [(.09, -.45), (.16, -.2), (.42, .08), (.34, .08), (0, -.18)], n=10, axe=tuple(d), centre=tuple(b))
        m.bloc("nuit", a, (.12, .12, .12), n=8)
        for t in (.3, .46, .62):
            q = a.lerp(b, t)
            tube(m, "ivoire", [q, q + V((0, 0, .24))], .05, n=5)
            m.bloc("cyan", q + V((0, 0, .26)), (.07, .07, .05), n=4, k=1)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    corps(m)
    tete(m)
    ailes(m)
    membres(m)


THEME = "lumiere"
COULEURS_EFFET = ((212, 175, 55), (102, 242, 255))
JEU = {"m1": "coup_poing", "allure": "bondissant", "cone": {"variante": "cri", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
