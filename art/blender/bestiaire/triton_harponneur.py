"""117 · Triton harponneur (rare) : homme-poisson à longue queue, crête en aileron, harpon d'os, filet, branchies lumineuses."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "triton_harponneur", "Bipede", 6.5, 5000, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "dos": {"hex": "#1D6F78", "matiere": "ecaille"}, "peau": {"hex": "#38A89D", "matiere": "ecaille"},
    "ventre": {"hex": "#BFE8D4", "matiere": "peau"}, "nageoire": {"hex": "#6C4A8C", "matiere": "plume"},
    "os": {"hex": "#BFE8D4", "matiere": "os"}, "corde": {"hex": "#C79A4B", "matiere": "tissu"},
    "cuir": {"hex": "#8A6A38", "matiere": "cuir"}, "plomb": {"hex": "#4C4A58", "matiere": "metal"},
    "branchie": {"hex": "#FF5D73", "matiere": "lueur"}, "sombre": {"hex": "#10262C", "matiere": "peau"},
    "oeil": {"hex": "#FFC84A", "matiere": "lueur"}, "ivoire": {"hex": "#F2ECD6", "matiere": "os"},
    "bouche": {"hex": "#5A2338", "matiere": "peau"},
}
Z = V((0, 0, 1))


def peau(f):
    return "ventre" if f.p.y < -.34 else ("dos" if f.p.y > .2 else "peau")


def modele(m):
    m.pivot("Racine", (0, 0, 2.8))
    m.pivot("Bassin", (0, 0, 3.0))
    m.pivot("Poitrine", (0, 0, 3.5))
    m.pivot("Cou", (0, 0, 4.7))
    m.pivot("Tete", (0, -.05, 5.0))
    m.pivot2("Hanche", (.35, 0, 2.7))
    m.pivot2("Genou", (.35, .3, 1.5))
    m.pivot2("Pied", (.35, .6, .5))
    # longue queue courbée au sol
    with m.art("Bassin"):
        q = courbe([((0, 0, 3.4), .62, .48), ((0, -.05, 2.6), .6, .52), ((0, .15, 1.75), .52, .5), ((0, .55, 1.0), .44, .42), ((0, 1.2, .48), .34, .32),
                    ((.45, 1.85, .34), .25, .23), ((1.15, 1.95, .38), .16, .15), ((1.6, 1.7, .55), .1, .1)], k=3)
        L(m, q, lambda f: "ventre" if f.h < -.45 else ("dos" if f.h > .35 else "peau"), n=10, debut="rien")
        # écailles en rangs sur le dessus de la queue
        for i in range(2, len(q) - 3, 2):
            p, r = V(q[i][0]), q[i][1]
            t = (V(q[i + 1][0]) - p).normalized()
            u = V((1, 0, 0)) - t * t.x
            u.normalize()
            w = t.cross(u)
            if w.y + w.z < 0:
                w = -w
            for a in (-.8, 0, .8):
                o = w * math.cos(a) + u * math.sin(a)
                meche(m, "dos" if (i // 2) % 2 else "peau", p + o * r * .9, t + o * .25, r * .8, r * .3, .06, n=4)
        e = V((1.6, 1.7, .55))
        for bout in ((2.6, 1.5, 1.65), (2.75, 1.0, .15)):
            b = V(bout)
            m.plaque("nageoire", [e - Z * .1, e.lerp(b, .55) + V((0, 0, .45)), b, e.lerp(b, .5) + V((.1, -.25, -.2))], .09)
            tube(m, "dos", [e, e.lerp(b, .6) + V((0, -.03, .14)), b], [.1, .06, .02], n=5)
        m.plaque("nageoire", [e, (2.6, 1.5, 1.65), (2.3, 1.3, .8), (2.75, 1.0, .15)], .07)
        with m.miroir():
            m.plaque("nageoire", [(.5, -.1, 2.7), (1.25, .15, 2.55), (1.0, .2, 2.0), (.45, 0, 2.2)], .08)
        tube(m, "cuir", [(math.cos(k / 16 * math.tau) * .66, -.02 + math.sin(k / 16 * math.tau) * .54, 3.0) for k in range(17)], .11, n=6)
        boite(m, "corde", (0, -.6, 3.0), (.32, .14, .3))
        for x in (-.3, 0, .3):
            meche(m, "nageoire", (x, -.56, 2.9), (x * .4, -.15, -1), .7, .2, .06)
    with m.art("Poitrine"):
        L(m, [((0, 0, 3.2), .58, .45), ((0, 0, 3.8), .66, .5), ((0, -.02, 4.35), .95, .6), ((0, 0, 4.8), .55, .42)], peau, n=12, debut="rien", exposant=.9)
        for rang, z in enumerate((3.55, 3.85, 4.15)):
            for x in (-.42, -.14, .14, .42):
                meche(m, "ventre", (x + .07 * (rang % 2), -.5 - .05 * rang, z + .14), (x * .15, -.12, -1), .34, .15, .06, n=4)
        tube(m, "cuir", [(.7, -.3, 4.6), (.15, -.66, 4.1), (-.6, -.45, 3.25)], .11, n=6)
        tube(m, "cuir", [(.7, -.3, 4.6), (.5, .45, 4.3), (-.55, .4, 3.25)], .11, n=6)
        m.bloc("os", (.18, -.75, 4.12), (.14, .08, .14))
        with m.miroir():
            meche(m, "dos", (.7, 0, 4.65), (.8, .1, .35), .65, .24, .1)
    with m.art("Tete"):
        L(m, [((0, .5, 5.45), .4, .4), ((0, .15, 5.55), .72, .66), ((0, -.35, 5.52), .78, .58), ((0, -.75, 5.38), .55, .36)], lambda f: "dos" if f.h > .5 else "peau", n=12)
        L(m, [((0, -.1, 5.12), .6, .28), ((0, -.55, 5.02), .6, .2), ((0, -.85, 5.08), .36, .12)], "ventre", n=10)
        # bouche large à petits crocs
        bouche = [(-.6, -.6, 5.3), (-.35, -.9, 5.17), (0, -.98, 5.15), (.35, -.9, 5.17), (.6, -.6, 5.3)]
        tube(m, "bouche", bouche, .08, n=6)
        for x, y in ((-.42, -.9), (-.16, -1.0), (.16, -1.0), (.42, -.9)):
            m.crocs("ivoire", [V((x, y, 5.22))], (0, -.2, -1), .2, .05)
        # yeux latéraux, sourcils obliques
        with m.miroir():
            c, a = V((.6, -.52, 5.68)), V((.62, -.78, .08)).normalized()
            revolution(m, ["sombre", "sombre"], [(.3, -.2), (.31, .06), (.25, .1)], n=12, centre=c, axe=a)
            revolution(m, "oeil", [(.25, .09), (.16, .16), (0, .18)], n=12, centre=c, axe=a)
            u = Z.cross(a).normalized()
            tube(m, "sombre", [c + a * .17 - Z * .17, c + a * .2, c + a * .17 + Z * .17], [.02, .06, .02], n=6)
            m.bloc("ivoire", c + a * .22 + Z * .08 + u * .06, (.045, .045, .045))
            tube(m, "dos", [(.18, -.82, 5.88), (.6, -.66, 6.06), (.92, -.3, 6.08)], [.08, .13, .05], n=6)
            # ouïes latérales
            for i in range(3):
                b = V((.68, -.05 + .1 * i, 5.45 - .2 * i))
                m.plaque("nageoire", [b, b + V((.55, .25, .28 - .12 * i)), b + V((.35, .3, -.12))], .06)
    # branchies lumineuses, 3 par côté
    with m.art("Poitrine"):
        with m.miroir():
            for i in range(3):
                z = 5.02 - .2 * i
                tube(m, "branchie", [(.42 + .06 * i, -.52, z - .08), (.62 + .06 * i, -.32, z), (.68 + .06 * i, -.02, z + .08)], [.03, .085, .03], n=5)
    # aileron dorsal continu
    for art, rayons in (("Tete", [((0, -.45, 6.0), (0, -.55, 6.45)), ((0, 0, 6.15), (0, .3, 6.9)), ((0, .4, 5.95), (0, 1.1, 6.55)), ((0, .62, 5.4), (0, 1.45, 5.8))]),
                        ("Poitrine", [((0, .42, 4.75), (0, 1.3, 5.15)), ((0, .55, 4.3), (0, 1.45, 4.35)), ((0, .48, 3.8), (0, 1.15, 3.55)), ((0, .42, 3.35), (0, .75, 2.95))])):
        with m.art(art):
            for i, (a, b) in enumerate(rayons):
                tube(m, "branchie" if i % 2 else "nageoire", [a, V(a).lerp(V(b), .55) + V((0, 0, .05)), b], [.1, .06, .015], n=5)
                if i < len(rayons) - 1:
                    c, d = rayons[i + 1]
                    mi = V(b).lerp(V(d), .5).lerp(V(a).lerp(V(c), .5), .28)
                    m.plaque("nageoire", [a, b, mi, c], .06, normale=(1, 0, 0))
                    m.plaque("nageoire", [b, d, mi], .06, normale=(1, 0, 0))
    bras(m, "G", (.85, 0, 4.45), (1.35, -.05, 3.75), (1.45, -.5, 3.25), (.28, .2, .16), ("peau", "dos"))
    bras(m, "D", (-.85, 0, 4.45), (-1.45, -.05, 3.75), (-1.55, -.65, 3.55), (.28, .2, .16), ("peau", "dos"))
    with m.miroir():
        with m.art("CoudeG"):
            m.plaque("nageoire", [(1.45, .05, 3.7), (1.95, .4, 3.55), (1.75, .2, 3.1), (1.48, -.25, 3.3)], .07)
    with m.art("MainG"):
        main_ouverte(m, "peau", (1.45, -.52, 3.22), (.1, -.3, -1), (1, -.2, 0), .28, ongles="os")
        # filet plombé qui pend
        nl, nc = 6, 6
        def noeud(i, j):
            f, g = i / (nl - 1), j / (nc - 1) - .5
            larg = .35 + 1.35 * math.sin(f * 2.2)
            return V((1.55 + g * larg, -.72 - .25 * math.cos(g * 3) * math.sin(f * 2.6), 3.1 - f * 1.9 + .12 * math.cos(g * 6) * f))
        for i in range(1, nl):
            tube(m, "corde", [noeud(i, j) for j in range(nc)], .04, n=4)
        for j in range(nc):
            tube(m, "corde", [noeud(i, j) for i in range(nl)], .04, n=4)
        for j in range(nc):
            m.bloc("plomb", noeud(nl - 1, j) - Z * .08, (.1, .1, .12), n=5, k=1)
    with m.art("MainD"):
        poing(m, "peau", (-1.6, -.85, 3.52), (0, 0, 1), (0, -1, 0), .28)
        # harpon d'os à pointe barbelée
        x, y = -1.6, -.85
        tube(m, "corde", [(x, y, .5), (x, y, 2.5), (x, y, 5.3)], .1, n=8)
        for z in (2.9, 3.05, 4.0, 5.0, 5.15, 5.3):
            revolution(m, "cuir", [(.11, -.06), (.15, 0), (.11, .06)], n=8, centre=(x, y, z))
        revolution(m, "os", [(0, 5.3), (.2, 5.4), (.13, 5.55), (.16, 5.8), (.3, 5.95), (.13, 6.3), (0, 6.5)], n=8, centre=(x, y, 0))
        for s in (-1, 1):
            m.plaque("os", [(x + s * .1, y, 6.0), (x + s * .5, y, 5.55), (x + s * .15, y, 5.7)], .1, normale=(0, 1, 0))
            m.plaque("os", [(x + s * .1, y, 5.6), (x + s * .38, y, 5.3), (x + s * .1, y, 5.42)], .08, normale=(0, 1, 0))
        m.crocs("os", [V((x, y, .55))], (0, 0, -1), .35, .12)


THEME = "eau"
COULEURS_EFFET = ((56, 168, 157), (191, 232, 212))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "attrape", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
