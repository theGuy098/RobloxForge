"""Phénix cendré (fiche 112) : long cou gracieux, aigrette royale, grandes ailes à trois rangs, trois traînes à œil de feu, cendre renaissant en or."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "phenix_cendre", "Volant", 9, 8200, "legendaire"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "pourpre": {"hex": "#7A1320", "matiere": "plume"},
    "rouge": {"hex": "#E2401C", "matiere": "plume"},
    "orange": {"hex": "#FF8C1A", "matiere": "plume"},
    "cendre": {"hex": "#3B2A2E", "matiere": "plume"},
    "or": {"hex": "#FFD23F", "matiere": "lueur"},
    "creme": {"hex": "#FFF6D5", "matiere": "lueur"},
    "dore": {"hex": "#FFD23F", "matiere": "plume"},
    "bec": {"hex": "#FFD23F", "matiere": "os"},
    "serre": {"hex": "#3B2A2E", "matiere": "os"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, 0, 4.5)), ("Tete", (0, -1.45, 6.1))):
        m.pivot(n, p)
    for n, p in (("Aile", (.8, -.1, 5.3)), ("BoutAile", (3.6, .2, 6.6)), ("Serre", (.55, -.1, 3.6))):
        m.pivot2(n, p)
    # corps en goutte, poitrail doré
    with m.art("Corps"):
        L(m, [((0, 1.5, 3.7), .3, .3), ((0, .8, 4.0), .75, .8), ((0, -.1, 4.55), 1.05, 1.15), ((0, -.75, 4.95), .85, .95), ((0, -1.1, 5.4), .48, .55), ((0, -1.45, 6.1), .36, .38)],
          lambda f: "rouge", n=12)
        # plastron de plumes d'or et de crème, en écailles
        for z, y, nb, larg, role in ((5.6, -1.55, 3, .3, "creme"), (5.15, -1.75, 4, .55, "or"), (4.65, -1.45, 5, .75, "dore"), (4.15, -1.05, 4, .6, "orange"), (3.8, -.6, 3, .45, "orange")):
            for k in range(nb):
                x = (k / (nb - 1) * 2 - 1) * larg
                t = sur_peau(m, (x, -6, z - .2), (0, 1, 0))
                y2 = t[0].y if t else y
                plume(m, role, (x, y2 - .04, z + .12), (x * .15, -.08, -1), .7, .2, .07, (1, 0, 0))
        # manteau du dos : plumes superposées
        for y, z, nb, larg, role in ((-.55, 5.9, 3, .4, "pourpre"), (.05, 5.6, 4, .7, "rouge"), (.6, 5.15, 4, .65, "pourpre"), (1.05, 4.65, 3, .4, "cendre")):
            for k in range(nb):
                x = (k / (nb - 1) * 2 - 1) * larg
                plume(m, role, (x, y, z - abs(x) * .35), (x * .3, 1, -.45), 1.15, .28, .09, (1, 0, 0))
        with m.miroir():
            for k in range(5):
                plume(m, "pourpre" if k % 2 else "cendre", (.75 - k * .08, -.25 + k * .3, 4.2 - k * .1), (.2, .55, -1), .95, .22, .08, (1, 0, .2), n=6)
                plume(m, "rouge" if k % 2 else "orange", (.95 - k * .06, -.5 + k * .35, 4.85 - k * .1), (.25, 1, -.55), 1.0, .24, .08, (1, 0, .2), n=6)
            for k in range(4):
                plume(m, "cendre", (.35 + k * .12, .9 + k * .1, 3.9), (.2 + k * .15, .8, -.8), 1.1, .2, .07, (1, 0, 0), n=6)
        # trois traînes en ruban, au bout un œil de feu
        for x, pts in ((0, [(0, 1.2, 3.85), (0, 2.1, 3.25), (0, 2.7, 2.2), (0, 3.2, 1.3), (0, 3.9, .95)]),
                       (1, [(.3, 1.15, 3.95), (.8, 2.0, 3.5), (1.25, 2.65, 2.65), (1.55, 3.1, 1.9), (1.9, 3.7, 1.7)]),
                       (-1, [(-.3, 1.15, 3.95), (-.8, 2.0, 3.5), (-1.25, 2.65, 2.65), (-1.55, 3.1, 1.9), (-1.9, 3.7, 1.7)])):
            L(m, [(p, l, e) for p, l, e in zip(pts, (.22, .2, .16, .14, .12), (.1, .09, .08, .07, .06))], lambda f: "rouge" if f.t < .45 else "orange", n=6, fin="plat")
            for q, lon in ((.5, .65), (1, .8), (1.5, .7), (2, .75), (2.5, .65), (3, .6)):
                for s in (-1, 1):
                    plume(m, "cendre" if q < 1.5 else "rouge" if q < 2.5 else "orange", V(pts[int(q)]).lerp(V(pts[int(q) + 1]), q - int(q)), (s * .55, .5, -.75), lon, .15, .05, (1, 0, -s * .3))
            d = (V(pts[4]) - V(pts[3])).normalized()
            c = V(pts[4]) + d * .35
            for l, e, L2, role in ((.52, .08, 1.45, "orange"), (.32, .14, .95, "or"), (.16, .19, .5, "creme")):
                m.loft([(c - d * L2 * .5, 0, 0), (c - d * L2 * .1, l, e), (c + d * L2 * .28, l * .8, e), (c + d * L2 * .6, 0, 0)], role, n=8, debut="pointe", fin="pointe", cote=(1, 0, 0))
    # tête : grands yeux, bec effilé crochu, aigrette de cinq flammes
    with m.art("Tete"):
        L(m, [((0, -1.38, 5.95), .37, .38), ((0, -1.7, 6.6), .32, .34), ((0, -1.7, 7.1), .38, .38)], "rouge", n=10, debut="rien", fin="rond")
        for k in range(3):
            for s in (-1, 0, 1):
                plume(m, "orange" if k else "or", (s * .25, -1.95 + abs(s) * .12, 6.75 - k * .35), (s * .15, -.12, -1), .55, .15, .05, (1, 0, 0))
        L(m, [((0, -1.45, 7.35), .4, .4), ((0, -1.85, 7.45), .62, .58), ((0, -2.3, 7.4), .52, .48), ((0, -2.6, 7.3), .26, .26)], "rouge", n=10, exposant=.9)
        L(m, [((0, -2.5, 7.34), .24, .23), ((0, -3.05, 7.25), .15, .16), ((0, -3.45, 7.08), .08, .09), ((0, -3.6, 6.75), 0, 0)], "bec", n=8, debut="rien", fin="pointe", exposant=.8)
        L(m, [((0, -2.45, 7.08), .17, .08), ((0, -2.95, 7.0), .09, .06), ((0, -3.25, 6.98), 0, 0)], "serre", n=6, debut="rien", fin="pointe")
        with m.miroir():
            # masque sombre, œil d'or, sourcil fier
            face(m, "cendre", [(.5, -2.52, 7.3), (.66, -2.05, 7.38), (.68, -1.55, 7.82), (.56, -2.15, 7.75), (.45, -2.5, 7.55)], (1, -.4, 0))
            m.oeil((.57, -2.22, 7.5), (.8, -.6, .05), .25, .19, incl=.3, iris="creme", contour="serre", pupille="serre", reflet="creme")
            tube(m, "or", [(.4, -2.62, 7.62), (.66, -2.25, 7.78), (.72, -1.7, 8.02), (.66, -1.2, 8.15)], [.05, .09, .07, 0], n=5, fin="pointe", cote=(1, 0, 0))
            meche(m, "orange", (.55, -1.6, 7.25), (.3, 1, -.1), 1.0, .2, .08)
        for x, dz, dy, lon, role in ((0, 1.0, .35, 1.65, "or"), (.2, .95, .7, 1.45, "orange"), (-.2, .95, .7, 1.45, "orange"), (.36, .6, 1.0, 1.15, "rouge"), (-.36, .6, 1.0, 1.15, "rouge")):
            b = V((x, -1.75 + abs(x) * .5, 7.9))
            d = V((x, dy, dz)).normalized()
            m.loft([(b - d * .15, .07, .07), (b + d * lon * .45, .09, .07), (b + d * lon * .75, .2, .08), (b + d * lon + V((0, .15, 0)), 0, 0)], role, n=6, debut="rien", fin="pointe")
    # ailes relevées en cœur : bras, couvertures dorées, secondaires orange, rémiges rouges à pointe pourpre puis cendre
    with m.miroir():
        cote = (0, 1, 0)
        with m.art("AileG"):
            tube(m, "pourpre", [(.75, -.1, 5.3), (2.0, -.1, 6.25), (3.6, .1, 6.8)], [.36, .27, .2], n=8, cote=cote)
            for k in range(9):
                b = V((1.0, .28, 5.45)).lerp(V((3.5, .38, 6.75)), k / 8)
                plume(m, "pourpre", b, (.15 + .35 * k / 8, .1, -1), 1.3, .26, .05, (1, 0, .2), n=5)
            for k in range(6):
                t = k / 5
                b = V((1.0, .15, 5.35)).lerp(V((3.5, .25, 6.65)), t)
                d = V((.12 + .4 * t, .12, -1))
                plume(m, "rouge", b, d, 2.2 + .25 * k / 5, .33, .06, (1, 0, d.x), n=6)
                plume(m, "cendre", b + d.normalized() * (1.75 + .2 * t) + V((0, .04, 0)), d, .85, .2, .04, (1, 0, d.x))
                plume(m, "orange", b + V((0, -.1, .05)), d, 1.45, .32, .06, (1, 0, d.x), n=6)
                plume(m, "dore", b + V((-.05, -.2, .1)), d, .75, .28, .06, (1, 0, d.x), n=6)
        with m.art("BoutAileG"):
            tube(m, "pourpre", [(3.6, .1, 6.8), (4.6, .2, 7.5), (5.2, .3, 8.2)], [.2, .14, .06], n=7, cote=cote)
            for k in range(10):
                t = k / 9
                b = V((3.6, .4, 6.75)).lerp(V((5.15, .48, 8.15)), t)
                plume(m, "pourpre", b, (.55, .1, -1 + 1.35 * t), 1.25, .22, .05, (1, 0, .5), n=5)
            for k in range(8):
                t = k / 7
                b = V((3.6, .25, 6.65)).lerp(V((5.15, .35, 8.05)), t)
                d = V((.55 + .1 * t, .1, -1 + 1.35 * t)).normalized()
                lon = 2.3 - .35 * abs(t - .4)
                c = (d.z, 0, -d.x)
                plume(m, "rouge", b, d, lon, .28, .05, c, n=6)
                plume(m, "cendre" if k % 2 else "pourpre", b + d * lon * .72 + V((0, .04, 0)), d, lon * .48, .19, .04, c)
                plume(m, "orange", b + V((0, -.1, 0)), d, lon * .62, .27, .05, c, n=6)
                if k < 6:
                    plume(m, "dore", b + V((0, -.18, 0)), d, .7, .22, .05, c)
        # serres repliées sous le ventre
        with m.art("SerreG"):
            tube(m, "orange", [(.55, -.1, 3.95), (.62, .05, 3.45)], [.26, .14], n=7)
            tube(m, "serre", [(.62, .05, 3.5), (.62, -.2, 2.95)], [.13, .11], n=6)
            for dx in (-.3, 0, .3):
                tube(m, "serre", [(.62, -.2, 2.98), (.62 + dx, -.62, 2.85), (.62 + dx * 1.2, -.75, 2.5)], [.11, .08, 0], n=5, fin="pointe")
            tube(m, "serre", [(.62, -.15, 2.98), (.62, .25, 2.8), (.62, .28, 2.55)], [.09, .06, 0], n=5, fin="pointe")
    # braises
    with m.art("Corps"):
        for x, y, z, r in ((1.6, 1.0, 5.0, .16), (-1.9, .8, 3.9, .13), (.9, 2.0, 4.6, .12), (-1.0, 2.2, 5.0, .15), (1.9, 1.8, 3.3, .11), (-.5, 1.5, 6.0, .11),
                           (.7, 1.0, 6.6, .12), (-1.4, 1.4, 2.6, .12), (.6, 2.6, 3.5, .1), (-2.3, .9, 5.3, .1)):
            m.bloc("or", (x, y, z), (r, r, r * 1.4), n=4)


THEME = "feu"
JEU = {"m1": "bec", "allure": "standard", "cone": {"variante": "onde", "effet": "brulure"}, "charge": {"variante": "plongeon"}}
