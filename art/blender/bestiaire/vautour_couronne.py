"""Vautour rapace-roi (fiche 94) : long cou déplumé en S, collerette blanche, couronne volée de travers, bec crochu démesuré, regard moqueur."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "vautour_couronne", "Volant", 6, 3500, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "brun": {"hex": "#5A4636", "matiere": "plume"},
    "clair": {"hex": "#8C7256", "matiere": "plume"},
    "creme": {"hex": "#E6D3AE", "matiere": "plume"},
    "peau": {"hex": "#E6B9A0", "matiere": "peau"},
    "rouge": {"hex": "#B8402F", "matiere": "peau"},
    "or": {"hex": "#D9A62E", "matiere": "metal"},
    "bec": {"hex": "#E8B03A", "matiere": "os"},
    "sombre": {"hex": "#2A211C", "matiere": "cuir"},
    "oeil": {"hex": "#FFD84A", "matiere": "peau"},
    "gemme": {"hex": "#53D0E0", "matiere": "lueur"},
    "ivoire": {"hex": "#FFF8E4", "matiere": "os"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, .3, 2.3)), ("Tete", (0, -.55, 3.15))):
        m.pivot(n, p)
    m.pivot2("Aile", (.85, .1, 3.0))
    m.pivot2("BoutAile", (1.85, .45, 2.7))
    m.pivot2("Serre", (.55, .15, 1.25))
    with m.art("Corps"):
        L(m, [((0, -.6, 2.75), .55, .55), ((0, -.2, 2.55), 1.0, .95), ((0, .45, 2.25), 1.02, .92), ((0, 1.15, 1.85), .65, .55), ((0, 1.55, 1.55), .25, .2)],
          lambda f: "clair" if f.h < -.25 else "brun", n=10, cote=(1, 0, 0))
        # plumes en écailles sur le poitrail
        for z, y, nb, w in ((2.75, -1.0, 3, .5), (2.35, -1.02, 4, .66), (1.95, -.72, 3, .5)):
            for k in range(nb):
                x = -w + 2 * w * k / (nb - 1)
                meche(m, "clair", (x, y + abs(x) * .3, z), (x * .25, -.2, -1), .48, .24, .08, cote=(1, 0, 0), n=4)
        # queue en éventail
        for k in range(-2, 3):
            meche(m, "sombre" if k % 2 else "brun", (k * .18, 1.35, 1.7), (k * .28, 1, -.55), 1.1, .23, .07, cote=(1, 0, -.1 * k), n=4)
    with m.art("Tete"):
        # collerette blanche à deux rangs de touffes
        for rx, z, y, nb, l, ep in ((.66, 3.12, -.5, 11, .25, .1), (.45, 3.38, -.6, 8, .2, .09)):
            for k in range(nb):
                a = k / nb * math.tau + .2
                d = V((math.cos(a), math.sin(a) * .85, 0))
                meche(m, "creme", V((0, y, z)) + d * rx * .55, d + V((0, 0, -.28)), rx * .95, l, ep, cote=(-math.sin(a), math.cos(a), 0), n=4)
        m.bloc("creme", (0, -.55, 3.1), (.62, .56, .3), n=9)
        # long cou nu en S
        L(m, courbe([((0, -.6, 3.15), .3, .3), ((0, -.35, 3.75), .24, .24), ((0, -.5, 4.3), .23, .23), ((0, -.95, 4.65), .27, .27)], k=3), "peau", n=8, cote=(1, 0, 0))
        for y, z in ((-.42, 3.62), (-.44, 4.08)):
            L(m, [((0, y, z), .27, .27), ((0, y - .02, z + .09), .26, .26)], "rouge", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
        # crâne lisse, face rouge
        L(m, [((0, -.6, 4.85), .3, .28), ((0, -.95, 4.95), .55, .5), ((0, -1.4, 4.92), .5, .44), ((0, -1.75, 4.78), .32, .32)],
          lambda f: "peau" if f.h > -.1 and f.t < .6 else "rouge", n=10, cote=(1, 0, 0))
        # bec démesuré : mandibule haute crochue, base jaune, pointe sombre
        L(m, courbe([((0, -1.6, 4.86), .33, .34), ((0, -2.2, 4.86), .25, .35), ((0, -2.75, 4.7), .2, .3), ((0, -3.08, 4.35), .15, .2)], k=3), "bec", n=8, cote=(1, 0, 0), fin="rien")
        m.corne("sombre", [(0, -3.05, 4.42), (0, -3.14, 4.02), (0, -2.92, 3.68)], .19, n=6)
        # mandibule basse, en rictus
        L(m, [((0, -1.5, 4.55), .28, .15), ((0, -2.1, 4.38), .19, .12), ((0, -2.65, 4.25), .09, .07)], "or", n=6, cote=(1, 0, 0), fin="pointe")
        with m.miroir():
            tube(m, "sombre", [(.34, -1.45, 4.72), (.28, -1.95, 4.56), (.18, -2.5, 4.45), (.14, -2.85, 4.42)], [.045, .055, .045, .02], n=4)
            tube(m, "sombre", [(.34, -1.45, 4.72), (.45, -1.3, 4.82)], [.045, .01], n=4)
            m.bloc("sombre", (.21, -2.2, 5.05), (.06, .14, .07), n=5)
            # yeux jaunes mi-clos, paupière lourde
            m.oeil((.44, -1.42, 5.02), (1, -.75, .12), .26, .21, incl=-.08)
        # sourcils moqueurs : l'un levé très haut, l'autre en paupière basse
        tube(m, "sombre", [(.22, -1.78, 5.2), (.52, -1.55, 5.46), (.66, -1.12, 5.36)], [.06, .11, .04], n=5)
        tube(m, "sombre", [(-.22, -1.8, 5.1), (-.55, -1.55, 5.18), (-.66, -1.1, 5.2)], [.09, .11, .04], n=5)
        # petite couronne volée, posée de travers
        axe, c = V((-.35, .12, 1)).normalized(), V((-.12, -.95, 5.4))
        revolution(m, "or", [(.36, 0), (.42, .08), (.4, .28), (.33, .28), (.33, .05)], n=10, axe=axe, centre=c)
        a1 = axe.orthogonal().normalized()
        a2 = axe.cross(a1)
        for k in range(5):
            a = k / 5 * math.tau
            d = a1 * math.cos(a) + a2 * math.sin(a)
            b = c + axe * .24 + d * .37
            m.corne("or", [b, b + axe * .36 + d * .08], .13, n=4)
            m.bloc("gemme" if k % 2 == 0 else "rouge", c + axe * .14 + d * .43, (.07, .07, .08), n=5)
    with m.miroir():
        # aile entrouverte en manteau : bras de l'aile puis rémiges en doigts
        with m.art("AileG"):
            L(m, [((.75, .0, 3.05), .3, .34), ((1.45, .25, 3.05), .27, .28), ((1.95, .45, 2.75), .2, .22)], "brun", n=7)
            for i in range(5):
                t = i / 4
                meche(m, "clair", (.95 + 1.0 * t, .2 + .25 * t, 2.95 - .15 * t), (.2 + .2 * t, .3, -1), 1.05 + .2 * t, .27, .08, cote=(1, .25, 0), n=4)
                meche(m, "brun", (.9 + 1.0 * t, .34 + .25 * t, 2.75 - .2 * t), (.2 + .25 * t, .4, -1), 1.45 + .2 * t, .26, .07, cote=(1, .25, 0), n=4)
            for i in range(3):
                meche(m, "creme", (1.0 + .35 * i, .05 + .1 * i, 3.2 - .05 * i), (.6, .2, -.8), .55, .2, .1, n=4)
        with m.art("BoutAileG"):
            for i, (dx, dz, long) in enumerate(((1.0, .25, 1.45), (.9, -.15, 1.75), (.72, -.55, 1.9), (.5, -.85, 1.85), (.28, -1.1, 1.65))):
                meche(m, "sombre", (1.9, .45 + .06 * i, 2.82 - .13 * i), (dx, .25, dz), long, .19, .07, cote=(-dz, 0, dx), n=5)
                meche(m, "brun", (1.85, .38 + .06 * i, 2.82 - .13 * i), (dx, .25, dz), long * .5, .2, .09, cote=(-dz, 0, dx), n=4)
        # serres : culotte de plumes, tarse jaune, longs doigts à ongles noirs
        with m.art("SerreG"):
            L(m, [((.55, .2, 1.85), .38, .38), ((.6, .12, 1.2), .2, .2)], "brun", n=8, cote=(1, 0, 0))
            tube(m, "bec", [(.6, .12, 1.25), (.62, .24, .72), (.63, -.02, .2)], [.14, .11, .13], n=6)
            for dx, dy in ((-.34, -.55), (0, -.66), (.34, -.55), (0, .46)):
                bout = V((.63 + dx, -.02 + dy, .13))
                tube(m, "bec", [(.63, -.02, .2), ((.63 + bout.x) / 2, (-.02 + bout.y) / 2, .25), bout], [.12, .1, .08], n=5)
                m.griffe("sombre", bout, (dx * .5, dy, 0), .28, .08)


THEME = "sable"
COULEURS_EFFET = ((217, 166, 46), (230, 211, 174))
JEU = {"m1": "bec", "allure": "bondissant", "cone": {"variante": "cri", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
