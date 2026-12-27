"""Harfang spectral (fiche 103) : chouette des neiges ailes déployées, face en cœur, yeux d'or, bouts d'ailes en flocons, halo de flocons hexagonaux."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "harfang_spectral", "Volant", 5.5, 5600, "rare"
ARTICULATIONS_EN_PLUS = {"Halo": "Racine"}
MATIERES = {
    "blanc": {"hex": "#FFFFFF", "matiere": "plume"},
    "brume": {"hex": "#D6E4F0", "matiere": "plume"},
    "acier": {"hex": "#8CA6C8", "matiere": "plume"},
    "ardoise": {"hex": "#47577A", "matiere": "plume"},
    "noir": {"hex": "#1E2740", "matiere": "os"},
    "or": {"hex": "#FFD447", "matiere": "lueur"},
    "givre": {"hex": "#BDF6FF", "matiere": "lueur"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def flocon(m, c, r, ep=.05, axe=(0, -1, 0)):
    """Flocon hexagonal : six branches à barbules et un cœur hexagonal."""
    c, a = V(c), V(axe).normalized()
    u = V((0, 0, 1))
    v = a.cross(u).normalized()
    for k in range(6):
        t = k / 6 * math.tau
        d, w = u * math.cos(t) + v * math.sin(t), v * math.cos(t) - u * math.sin(t)
        tube(m, "givre", [c, c + d * r], [ep, ep * .45], n=3)
        q = c + d * r * .82
        tube(m, "givre", [q + w * r * .26, c + d * r * .55, q - w * r * .26], ep * .55, n=3, cote=tuple(a))
    revolution(m, "blanc", [(0, -ep * 1.6), (r * .26, 0), (0, ep * 1.6)], n=5, axe=a, centre=c)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 2.3))
    m.pivot("Tete", (0, -.1, 3.5))
    m.pivot2("Aile", (.7, .15, 3.1))
    m.pivot2("BoutAile", (2.4, .2, 3.6))
    m.pivot2("Serre", (.45, -.1, 1.5))
    with m.art("Corps"):
        L(m, courbe([((0, .3, 1.35), .35, .35), ((0, .05, 1.95), .82, .72), ((0, -.02, 2.75), .98, .82), ((0, -.02, 3.55), .65, .6)], k=2),
          "blanc", n=12, cote=(1, 0, 0))
        # duvet en écailles : poitrail, mouchetures grises
        for i, (z, y, lg, xs) in enumerate(((3.25, -.66, .55, (-.45, -.15, .15, .45)), (2.8, -.82, .55, (-.62, -.31, 0, .31, .62)),
                                            (2.35, -.78, .55, (-.48, -.16, .16, .48)), (1.9, -.66, .55, (-.32, 0, .32)))):
            for j, x in enumerate(xs):
                meche(m, "brume" if (i + j) % 2 else "blanc", (x, y + abs(x) * .22, z), (x * .25, -.18, -1), lg, .19, .08, n=4)
        for x, y, z in ((-.3, -.95, 2.62), (.3, -.95, 2.62), (0, -.93, 2.15), (-.55, -.75, 2.15), (.55, -.75, 2.15)):
            tube(m, "acier", [(x - .11, y + .04, z + .06), (x, y - .03, z - .04), (x + .11, y + .04, z + .06)], .04, n=3)
        # chevrons gris dans le dos
        for z, y in ((3.2, .84), (2.65, .9), (2.1, .8)):
            tube(m, "acier", [(-.55, y - .12, z + .2), (0, y + .06, z - .1), (.55, y - .12, z + .2)], .09, n=4)
        # queue : cinq rectrices en éventail
        for k in range(-2, 3):
            d = V((k * .28, .55, -1)).normalized()
            plume(m, lambda f: "ardoise" if f.i == 2 else ("acier" if f.i == 1 else "brume"), (k * .2, .62 - abs(k) * .02, 1.75), d, 1.75 - abs(k) * .14, .22, .07, (1, -k * .25, 0))
    with m.art("Tete"):
        L(m, courbe([((0, .5, 4.3), .45, .45), ((0, .1, 4.45), 1.0, .85), ((0, -.35, 4.42), 1.02, .84), ((0, -.62, 4.35), .7, .6)], k=2), "blanc", n=14)
        with m.miroir():
            # face en cœur : deux disques clairs cernés de gris
            revolution(m, ["brume", "blanc"], [(.55, 0), (.45, .13), (0, .17)], n=10, axe=(.2, -1, 0), centre=(.4, -.68, 4.42))
            tube(m, "acier", [(0, -.98, 4.74), (.36, -.86, 5.03), (.76, -.72, 4.84), (.98, -.55, 4.42), (.82, -.66, 3.98), (.42, -.8, 3.72), (0, -.9, 3.56)],
                 [.035, .05, .05, .05, .05, .04, .03], n=5)
            # grands yeux d'or
            m.bloc("noir", (.4, -.86, 4.48), (.3, .09, .29), n=12)
            m.bloc("or", (.4, -.93, 4.47), (.235, .05, .225), n=12)
            m.bloc("noir", (.37, -.975, 4.47), (.115, .03, .13), n=8)
            m.bloc("reflet", (.46, -1.0, 4.57), (.062, .025, .066), n=6)
            # paupière froncée
            tube(m, "ardoise", [(.08, -.98, 4.62), (.4, -1.0, 4.76), (.74, -.87, 4.8)], [.05, .075, .04], n=5)
            # aigrettes
            for d, lg in (((.6, .1, .8), .72), ((.9, .2, .5), .55)):
                plume(m, "blanc", (.6, -.25, 5.0), d, lg, .17, .08, (0, -1, 0))
                m.bloc("acier", V((.6, -.33, 5.0)) + V(d).normalized() * lg * .6, (.07, .05, .07), n=5)
            for z, lg in ((4.15, .55), (3.85, .5)):
                meche(m, "brume", (.85, -.3, z), (.85, .25, -.5), lg, .2, .09, n=4)
        for x, z in ((0, 5.22), (.3, 5.15), (-.3, 5.15), (0, 5.0)):
            m.bloc("acier", (x, -.45 if z > 5.1 else -.72, z - .03), (.075, .09, .055), n=5)
        m.corne("noir", [(0, -.92, 4.33), (0, -1.14, 4.18), (0, -1.08, 3.9)], .14)
    with m.miroir():
        with m.art("AileG"):
            e, k = V((.7, .1, 3.3)), V((2.4, .2, 3.95))
            L(m, [(e, .3, .25), (e.lerp(k, .5) + V((0, 0, .14)), .24, .2), (k, .18, .15)], "blanc", n=8, cote=(0, 1, 0))
            # rémiges secondaires et couvertures
            for i in range(7):
                q = i / 6
                b = e.lerp(k, q) + V((0, .1, .08))
                d = (-.05 + q * .42, .03, -1)
                plume(m, lambda f: "acier" if f.i == 2 else ("brume" if f.i == 1 else "blanc"), b, d, 1.5 + q * .35, .22, .06, (1, 0, 0))
                plume(m, "blanc", b + V((0, -.14, .08)), d, .8 + q * .15, .21, .07, (1, 0, 0))
                if i % 2 == 0:
                    m.bloc("acier", b + V((d[0] * .5, -.24, -.45)), (.09, .04, .07), n=5)
        with m.art("BoutAileG"):
            k = V((2.4, .2, 3.95))
            tube(m, "blanc", [k, (3.1, .2, 4.4), (3.6, .2, 4.55)], [.18, .12, .05], n=6)
            doigts = (((3.6, .2, 4.55), (.8, 0, .55), 1.2), ((3.35, .22, 4.45), (1, 0, .12), 1.45), ((3.05, .24, 4.25), (.95, 0, -.3), 1.55),
                      ((2.75, .26, 4.05), (.75, 0, -.66), 1.6), ((2.5, .28, 3.85), (.5, 0, -.9), 1.6))
            for i, (b, d, lg) in enumerate(doigts):
                b, d = V(b), V(d).normalized()
                c = d.cross(V((0, 1, 0))).normalized()
                plume(m, lambda f: "acier" if f.i == 2 else ("brume" if f.i == 1 else "blanc"), b - d * .2, d, lg, .2, .06, tuple(c))
                # le bout se détache en éclats de givre
                for q, r, o in ((1.14, .14, .06), (1.36, .09, -.09)):
                    p = b + d * lg * q + c * o - d * .2
                    revolution(m, "givre", [(0, -.03), (r, 0), (0, .03)], n=4, axe=(0, -1, 0), centre=p)
            for i, (x, z) in enumerate(((2.55, 3.95), (2.95, 4.2), (3.3, 4.35))):
                plume(m, "blanc", (x, .05, z), (.6, 0, -.7), .85, .18, .06, (.75, 0, .65))
        with m.art("SerreG"):
            L(m, [((.45, .02, 1.75), .34, .34), ((.48, -.1, 1.35), .25, .25), ((.5, -.16, 1.0), .15, .15)], "blanc", n=9)
            for dx in (-.24, 0, .24):
                tube(m, "ardoise", [(.5, -.16, 1.02), (.5 + dx, -.45, .82), (.5 + dx * 1.3, -.62, .62)], [.13, .11, .09], n=5)
                m.griffe("noir", (.5 + dx * 1.3, -.62, .64), (dx * .4, -.45, -1), .5, .09)
            tube(m, "ardoise", [(.5, -.1, 1.02), (.52, .28, .75)], [.11, .08], n=5)
            m.griffe("noir", (.52, .28, .77), (0, .35, -1), .4, .08)
    # halo : six grands flocons en orbite (rayon 3.2 ; ovale pour rester hors des ailes)
    m.pivot("Halo", (0, 0, 3.1))
    with m.art("Halo"):
        for x, y, z in ((0, .5, 6.3), (2.3, .35, 5.6), (-2.3, .35, 5.6), (2.1, -.45, 1.55), (-2.1, -.45, 1.55), (0, 1.5, .75)):
            flocon(m, (x, y, z), .46)
    m.fermer()


THEME = "glace"
JEU = {"m1": "griffes", "allure": "glissant", "cone": {"variante": "tourbillon", "effet": "gel"}, "charge": {"variante": "plongeon"}}
