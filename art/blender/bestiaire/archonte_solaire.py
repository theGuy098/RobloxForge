"""Archonte Solmira (fiche 138, boss) : archange géant au masque d'or fendu, six ailes (blanches, or, pourpres), couronne de huit miroirs solaires, lance d'aube, robe flottante."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "archonte_solaire", "Flottant", 14, 10800, "boss"
ARTICULATIONS_EN_PLUS = {"AileG": "Corps", "AileD": "Corps", "AileMoyG": "Corps", "AileMoyD": "Corps", "AileBasG": "Corps", "AileBasD": "Corps"}
MATIERES = {
    "aube": {"hex": "#FFF8E4", "matiere": "tissu"},
    "plume": {"hex": "#FFF8E4", "matiere": "plume"},
    "or": {"hex": "#EBC04F", "matiere": "metal"},
    "plumor": {"hex": "#EBC04F", "matiere": "plume"},
    "ambre": {"hex": "#E2702C", "matiere": "plume"},
    "pourpre": {"hex": "#7A2E5C", "matiere": "tissu"},
    "nuit": {"hex": "#2F3B73", "matiere": "tissu"},
    "cyan": {"hex": "#8FF6FF", "matiere": "lueur"},
    "feu": {"hex": "#E2702C", "matiere": "lueur"},
}


def anneau(m, role, c, rx, ry, ep, n=14, k=4):
    c = V(c)
    tube(m, role, [c + V((rx * math.cos(a), ry * math.sin(a), 0)) for a in [i / n * math.tau for i in range(n + 1)]], ep, n=k, cote=(0, 0, 1))


def robe(m):
    with m.art("Corps"):
        L(m, courbe([((0, .2, 1.4), .45, .35), ((0, .1, 3.0), 1.0, .75), ((0, 0, 4.8), 1.35, .95), ((0, 0, 6.4), 1.05, .75), ((0, 0, 7.4), .85, .65)], 2),
          lambda f: "nuit" if f.i % 2 else "pourpre", n=12, debut="pointe", cote=(1, 0, 0))
        # deux rangs de pans flottants, sans pieds
        for rang, (z0, z1, rx0, rx1, nb, larg) in enumerate(((7.2, 2.4, .95, 2.1, 10, .66), (5.0, .1, 1.2, 2.35, 8, .62))):
            for k in range(nb):
                a = k / nb * math.tau - math.pi / 2 + rang * .38
                d = V((math.cos(a), math.sin(a) * .72, 0))
                lat = V((-math.sin(a), math.cos(a) * .72, 0))
                p0, p2 = d * rx0 + V((0, 0, z0)), d * rx1 + V((0, 0, z1 + (k % 2) * .6))
                p1 = p0.lerp(p2, .55) - d * .12
                role = ("aube", "nuit")[k % 2] if rang == 0 else ("aube", "pourpre")[k % 2]
                L(m, [(p0, larg * .6, .09), (p1, larg, .09), (p2.lerp(p1, .18), larg * .7, .08), (p2, .03, .03)], role, n=6, cote=lat, fin="pointe", exposant=.7)
                tube(m, "or", [p0 + lat * larg * .6 + d * .05, p1 + lat * larg + d * .05, p2 + d * .05, p1 - lat * larg + d * .05, p0 - lat * larg * .6 + d * .05], .055, n=4)
                q = p0.lerp(p2, .68) + d * .08
                m.bloc("cyan" if rang == 0 else "or", q, (.13, .13, .2), n=5)
        # tabard frontal et signes inventés (chevrons et points)
        m.plaque("or", [(-.55, -.9, 7.2), (.55, -.9, 7.2), (.48, -1.75, 4.6), (0, -1.95, 3.3), (-.48, -1.75, 4.6)], .16)
        m.plaque("aube", [(-.36, -1.04, 7.0), (.36, -1.04, 7.0), (.32, -1.82, 4.7), (0, -1.99, 3.8), (-.32, -1.82, 4.7)], .14)
        for i, z in enumerate((6.5, 5.7, 4.9)):
            y = -1.1 - (7.0 - z) * .34
            tube(m, "nuit", [(-.22, y - .08, z + .16), (0, y - .12, z - .08), (.22, y - .08, z + .16)], .05, n=4, cote=(0, 1, 0))
            m.bloc("feu", (0, y - .13, z + .22), (.08, .05, .08), n=5)


def torse(m):
    with m.art("Corps"):
        L(m, courbe([((0, 0, 7.2), .9, .7), ((0, 0, 8.2), 1.0, .72), ((0, -.05, 9.5), 1.55, .95), ((0, 0, 10.4), 1.45, .8), ((0, 0, 10.9), .6, .45)], 2),
          "aube", n=12, cote=(1, 0, 0))
        anneau(m, "or", (0, 0, 7.35), 1.1, .86, .22, k=6)
        anneau(m, "nuit", (0, 0, 7.75), 1.02, .8, .14)
        # armure d'aube étagée
        for i, (z, w, y) in enumerate(((10.45, 1.35, -.82), (9.75, 1.2, -1.02), (9.05, .95, -.98), (8.4, .75, -.86))):
            m.plaque("or" if i % 2 == 0 else "aube", [(-w, y + .25, z + .25), (0, y - .1, z + .02), (w, y + .25, z + .25), (w * .6, y + .1, z - .35), (0, y - .15, z - .65), (-w * .6, y + .1, z - .35)], .2)
        # soleil de poitrine
        c = V((0, -1.3, 9.7))
        m.bloc("or", c, (.46, .18, .46), n=10)
        m.bloc("feu", c + V((0, -.16, 0)), (.28, .1, .28), n=8)
        for k in range(8):
            a = k / 8 * math.tau + math.pi / 8
            d = V((math.cos(a), 0, math.sin(a)))
            m.corne("or", [c + d * .4, c + d * .65, c + d * .9], .13, n=4, cote=(0, 1, 0))
        # gorgerin et col haut
        anneau(m, "or", (0, -.05, 10.85), .8, .66, .22, k=6)
        with m.miroir():
            m.corne("aube", [(.6, .2, 10.8), (1.0, .35, 11.5), (1.2, .4, 12.3)], .28, n=6)
            tube(m, "or", [(.75, .1, 10.95), (1.1, .25, 11.6), (1.25, .33, 12.35)], [.09, .08, .02], n=4)
            # grandes épaulières étagées
            for k, (x, z, r) in enumerate(((1.75, 10.55, .85), (2.2, 10.1, .68), (2.45, 9.7, .52))):
                m.bloc("aube" if k == 1 else "or", (x, 0, z), (r, r * .85, r * .6), n=10)
            m.corne("or", [(1.9, 0, 10.9), (2.5, 0, 11.4), (2.75, 0, 12.0)], .28, n=6)
            m.bloc("cyan", (1.85, -.72, 10.55), (.2, .1, .2), n=6)


def tete(m):
    m.pivot("Tete", (0, 0, 11.2))
    with m.art("Tete"):
        L(m, [((0, -.1, 10.9), .42, .4), ((0, -.1, 11.6), .4, .38)], "nuit", n=8, cote=(1, 0, 0))
        # capuche-heaume claire derrière le masque
        L(m, courbe([((0, .22, 11.4), .65, .5), ((0, .25, 12.3), 1.02, .7), ((0, .2, 13.1), .88, .65), ((0, .15, 13.65), .3, .3)], 2), "aube", n=12, cote=(1, 0, 0))
        # masque d'or lisse, en écu allongé
        L(m, courbe([((0, -.5, 11.15), .14, .12), ((0, -.55, 11.55), .46, .34), ((0, -.55, 12.2), .73, .48), ((0, -.52, 12.85), .77, .5), ((0, -.42, 13.3), .55, .4), ((0, -.3, 13.55), .15, .14)], 2),
          "or", n=16, cote=(1, 0, 0), haut=(0, -1, 0))

        def P(x, z, av=.04):
            t = sur_peau(m, (x, -6, z), (0, 1, 0))
            return V((x, (t[0].y if t else -1.0) - av, z))

        # la fente : une faille de lumière du front au menton
        m.plaque("nuit", [P(0, 13.45), P(.11, 12.85), P(.07, 12.45), P(.16, 11.95), P(.05, 11.3), P(-.09, 11.9), P(-.04, 12.4), P(-.12, 12.9)], .1)
        m.plaque("cyan", [P(0, 13.35, .1), P(.055, 12.85, .1), P(.015, 12.45, .1), P(.085, 11.95, .1), P(.025, 11.42, .1), P(-.04, 11.92, .1), P(0, 12.42, .1), P(-.065, 12.9, .1)], .06)
        with m.miroir():
            # yeux clos en amandes sévères
            m.plaque("nuit", [P(.18, 12.34), P(.4, 12.52), P(.66, 12.62), P(.6, 12.4), P(.4, 12.27)], .11)
            m.plaque("cyan", [P(.25, 12.35, .1), P(.42, 12.43, .1), P(.58, 12.52, .1), P(.42, 12.34, .1)], .06)
            tube(m, "nuit", [P(.14, 12.62), P(.42, 12.82), P(.72, 12.86)], [.04, .075, .025], n=4, cote=(0, 1, 0))
            tube(m, "nuit", [P(.42, 12.16), P(.46, 11.88), P(.36, 11.62)], [.035, .03, .008], n=4, cote=(0, 1, 0))
        m.bloc("feu", P(0, 13.12, .14), (.15, .1, .2), n=6)
        tube(m, "or", [(-.78, -.5, 12.85), (-.45, -.95, 13.2), (0, -1.06, 13.32), (.45, -.95, 13.2), (.78, -.5, 12.85)], .09, n=5, cote=(0, 0, 1))


def couronne(m):
    with m.art("Corps"):
        c, R = V((0, 1.25, 12.4)), 2.9
        tube(m, "or", [c + V((R * .72 * math.cos(a), 0, R * .72 * math.sin(a))) for a in [k / 28 * math.tau for k in range(29)]], .11, n=5, cote=(0, 1, 0))
        tube(m, "or", [(0, .6, 10.4), (0, 1.25, 10.35)], [.2, .14], n=6)
        for k in range(8):
            a = k / 8 * math.tau + math.pi / 2
            d, t = V((math.cos(a), 0, math.sin(a))), V((-math.sin(a), 0, math.cos(a)))
            q = c + d * R
            forme = lambda e, y: [q + d * u * e + t * v * e + V((0, y, 0)) for u, v in ((-.8, 0), (-.35, .5), (.45, .55), (1.15, 0), (.45, -.55), (-.35, -.5))]
            m.plaque("or", forme(1.0, 0), .2)
            m.plaque("cyan", forme(.66, -.13), .08)
            m.plaque("aube", [q + d * u + t * v + V((0, -.2, 0)) for u, v in ((-.25, .06), (.45, .3), (.5, .18), (-.2, -.06))], .03)
            a2 = a + math.pi / 8
            d2 = V((math.cos(a2), 0, math.sin(a2)))
            m.corne("or", [c + d2 * R * .72, c + d2 * R * .95, c + d2 * R * 1.18], .15, n=4, cote=(0, 1, 0))


def aile(m, nom, epaule, os_, roles, angles, longueurs, larg):
    """Une aile à trois rangs de plumes le long d'un bord d'attaque doré."""
    m.pivot2(nom, epaule)
    O = [V(p) for p in os_]
    with m.art(nom + "G"):
        tube(m, "or", O, [.34, .27, .2, .1], n=7, cote=(0, 1, 0))
        m.bloc("or", O[0], (.45, .4, .45), n=8)
        m.bloc("cyan", O[1] + V((0, -.27, 0)), (.18, .1, .18), n=6)
        for rang, (nb, kl, dy) in enumerate(((10, 1.0, .2), (8, .62, .02), (7, .34, -.16))):
            for k in range(nb):
                t = k / (nb - 1)
                i = min(int(t * 3), 2)
                b = O[i].lerp(O[i + 1], t * 3 - i) + V((0, dy, -.08))
                a = math.radians(angles[0] + (angles[1] - angles[0]) * t)
                d = V((math.cos(a), .04, math.sin(a)))
                cote = V((-math.sin(a), 0, math.cos(a)))
                lg = (longueurs[0] + (longueurs[1] - longueurs[0]) * t) * kl
                plume(m, roles[rang], b, d, lg, larg, .07, cote, n=4)


def bras(m):
    for c, s in (("G", 1), ("D", -1)):
        m.pivot("Bras" + c, (s * 2.15, 0, 10.1))
        with m.art("Bras" + c):
            e, k = V((s * 2.2, 0, 10.0)), V((s * 2.85, -.1, 8.5))
            p = V((s * 3.15, -1.25, 8.0))
            tube(m, "aube", [e, k], [.45, .34], n=8)
            m.bloc("or", k, (.42, .42, .42), n=8)
            L(m, [(k, .33, .33), (k.lerp(p, .45), .5, .5), (p.lerp(k, .1), .36, .36)], "or", n=8, debut="plat", fin="plat")
            d = (p - k).normalized()
            for t, r in ((.2, .47), (.75, .45)):
                q = k.lerp(p, t)
                m.loft([(q - d * .09, r, r), (q + d * .09, r, r)], "nuit", n=8, debut="plat", fin="plat")
            m.corne("aube", [k + V((s * .2, .1, .1)), k + V((s * .75, .3, .35)), k + V((s * 1.0, .4, .9))], .2, n=5)
            if s > 0:
                poing(m, "or", p + V((.05, -.15, 0)), (0, 0, 1), (0, -1, 0), .5)
            else:
                main_ouverte(m, "or", p, (-.15, -1, -.1), (0, 0, -1), 1.3)
                m.bloc("cyan", p + V((0, -.45, .8)), (.34, .34, .34), n=8)
                anneau(m, "or", p + V((0, -.45, .8)), .55, .55, .05, n=12)


def lance(m):
    with m.art("BrasG"):
        x, y = 3.2, -1.42
        tube(m, "or", [(x, y, .9), (x, y, 12.6)], [.16, .16], n=8)
        for z in (2.2, 4.0, 6.0, 9.6, 11.2):
            m.loft([(V((x, y, z - .14)), .25, .25), (V((x, y, z + .14)), .25, .25)], "nuit" if z < 7 else "aube", n=8, debut="plat", fin="plat")
        m.corne("or", [(x, y, 1.1), (x, y, .6), (x, y, .1)], .24, n=6)
        # pointe soleil : disque ardent, douze rayons, lame longue
        c = V((x, y, 13.3))
        tube(m, "or", [c + V((.72 * math.cos(a), 0, .72 * math.sin(a))) for a in [k / 18 * math.tau for k in range(19)]], .14, n=5, cote=(0, 1, 0))
        m.bloc("feu", c, (.48, .22, .48), n=10)
        for k in range(10):
            a = k / 10 * math.tau + math.pi / 2
            d = V((math.cos(a), 0, math.sin(a)))
            if k:
                m.corne("feu" if k % 2 else "or", [c + d * .78, c + d * 1.05, c + d * (1.3 if k % 2 else 1.55)], .17, n=4, cote=(0, 1, 0))
        m.loft([(c + V((0, 0, .65)), .2, .14), (c + V((0, 0, 1.4)), .52, .14), (c + V((0, 0, 2.9)), 0, 0)], "cyan", n=4, debut="plat", fin="pointe", cote=(1, 0, 0))
        m.plaque("aube", [(x - .12, y - .16, 14.2), (x, y - .16, 15.7), (x + .12, y - .16, 14.2)], .04)
        for s in (-1, 1):
            tube(m, "pourpre", [(x, y, 12.35), (x + s * .55, y + .1, 11.6), (x + s * .5, y + .2, 10.6)], [.13, .16, .02], n=4)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 7.6))
    robe(m)
    torse(m)
    tete(m)
    couronne(m)
    bras(m)
    lance(m)
    with m.miroir():
        aile(m, "Aile", (1.1, .85, 10.3), [(1.1, .85, 10.3), (3.0, 1.0, 12.3), (5.0, 1.0, 13.3), (7.0, 1.0, 14.2)],
             ("plume", "plume", "plumor"), (-82, 45), (2.6, 3.4), .42)
        aile(m, "AileMoy", (1.1, 1.0, 9.5), [(1.1, 1.0, 9.5), (3.2, 1.2, 9.8), (5.2, 1.2, 9.6), (7.3, 1.2, 9.5)],
             ("plumor", "plumor", "ambre"), (-85, -2), (2.3, 3.2), .42)
        aile(m, "AileBas", (.9, .9, 8.3), [(.9, .9, 8.3), (2.3, 1.1, 7.4), (3.6, 1.1, 6.8), (4.8, 1.1, 6.4)],
             ("pourpre", "nuit", "pourpre"), (-92, -28), (2.2, 2.9), .4)


THEME = "lumiere"
COULEURS_EFFET = ((235, 192, 79), (143, 246, 255))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "rayon", "effet": "brulure"}, "charge": {"variante": "plongeon"}}
