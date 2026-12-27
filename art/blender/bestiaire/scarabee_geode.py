"""Scarabée géode (fiche 124) : scarabée trapu de roche, dos en géode ouverte pleine de cristaux violets, corne fourchue, yeux d'ambre."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "scarabee_geode", "Hexapode", 3.5, 3600, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "roche": {"hex": "#54483F", "matiere": "pierre"},
    "clair": {"hex": "#7A6A5C", "matiere": "pierre"},
    "violet": {"hex": "#8E5BD6", "matiere": "cristal"},
    "lilas": {"hex": "#C49BFF", "matiere": "cristal"},
    "pale": {"hex": "#F0E6FF", "matiere": "cristal"},
    "fond": {"hex": "#4A2B72", "matiere": "cristal"},
    "sombre": {"hex": "#241D1A", "matiere": "cuir"},
    "ambre": {"hex": "#FFB347", "matiere": "lueur"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def cristal(m, base, d, long, r):
    b, d = V(base), V(d).normalized()
    p = [b, b + d * long * .5, b + d * long * .74, b + d * long]
    m.loft([(p[0], r * .8, r * .8), (p[1], r, r)], "violet", n=6, debut="rien", fin="rien")
    m.loft([(p[1], r, r), (p[2], r * .97, r * .97)], "lilas", n=6, debut="rien", fin="rien")
    m.loft([(p[2], r * .97, r * .97), (p[3], 0, 0)], "pale", n=6, debut="rien", fin="pointe")


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .2, 1.1))
    m.pivot("Tete", (0, -1.1, 1.1))
    m.pivot("Mandibules", (0, -2.0, .8))
    with m.art("Corps"):
        L(m, [((0, -1.15, 1.05), .75, .5), ((0, -.4, 1.0), 1.15, .6), ((0, .7, 1.0), 1.15, .6), ((0, 1.55, 1.05), .6, .38)],
          lambda f: "sombre" if f.h < -.3 else "roche", n=10)
        # croûte rocheuse ouverte sur le dos
        axe = V((0, .06, 1)).normalized()
        c = V((0, .3, 1.55))
        a0 = [(0, -.55), (1.3, -.45), (1.62, .05), (1.45, .55), (1.1, .68), (.95, .38), (.6, .2), (0, .12)]
        revolution(m, ["roche", "roche", "clair", "roche", "clair", "fond", "fond"], a0, n=12, axe=axe, centre=c)
        for k in range(11):
            a = k / 11 * math.tau + .2
            d = V((math.cos(a), math.sin(a), 0))
            m.corne("clair" if k % 2 else "roche", [c + d * 1.2 + axe * .5, c + d * 1.3 + axe * (.9 + .15 * (k % 3))], .3, n=4, plat=.6)
            m.bloc("clair" if k % 2 == 0 else "roche", c + d * 1.45 + axe * (-.1 + .3 * (k % 2)), (.38, .38, .3), n=6)
        for x, y, dx, dy, h, r in ((0, .05, 0, .08, 1.75, .34), (.45, -.1, .42, -.05, 1.35, .27), (-.45, .15, -.45, .08, 1.4, .28),
                                   (.1, -.55, .1, -.48, 1.05, .24), (-.2, .6, -.12, .5, 1.2, .26), (.4, .5, .35, .42, 1.0, .22),
                                   (.75, .2, .85, .1, .85, .19), (-.75, -.25, -.8, -.2, .9, .2), (-.45, -.5, -.45, -.5, .75, .18)):
            cristal(m, c + V((x, y, .05)), (dx, dy, 1), h * 1.35, r * 1.15)
        with m.miroir():
            meche(m, "clair", (.7, -.8, 1.55), (.5, -.7, -.1), .7, .35, .16)
    with m.art("Tete"):
        L(m, [((0, -1.05, 1.15), .72, .52), ((0, -1.55, 1.15), .85, .55), ((0, -2.0, 1.05), .68, .4), ((0, -2.2, .95), .35, .22)],
          lambda f: "roche" if f.h < .15 else "clair", n=10, exposant=.8)
        with m.miroir():
            m.bloc("sombre", (.45, -1.98, 1.28), (.29, .2, .29), n=8)
            m.bloc("ambre", (.47, -2.1, 1.28), (.21, .14, .22), n=8)
            m.bloc("sombre", (.43, -2.23, 1.27), (.08, .04, .13), n=6)
            m.bloc("reflet", (.56, -2.24, 1.38), (.055, .03, .055), n=5)
            tube(m, "roche", [(.12, -1.95, 1.55), (.5, -2.0, 1.6), (.85, -1.75, 1.45)], [.08, .12, .08], n=5)
            tube(m, "sombre", [(.35, -1.6, 1.6), (.8, -1.75, 2.05), (1.0, -2.05, 2.1)], [.07, .06, .05], n=4)
            m.bloc("lilas", (1.02, -2.08, 2.11), (.12, .12, .12), n=6)
        # corne fourchue
        tube(m, "violet", [(0, -1.75, 1.5), (0, -2.15, 1.85), (0, -2.3, 2.3)], [.24, .2, .15], n=7)
        for x in (-1, 1):
            m.corne("lilas", [(0, -2.3, 2.22), (x * .25, -2.42, 2.6), (x * .48, -2.3, 2.95)], .17, n=6)
    with m.art("Mandibules"):
        with m.miroir():
            m.corne("clair", [(.3, -2.0, .8), (.55, -2.35, .72), (.38, -2.62, .7), (.12, -2.65, .72)], .16, n=5, plat=.65)
    # six pattes segmentées
    for nom, h, g, p in (("Av", (.85, -.75, .9), (1.65, -1.2, 1.15), (1.95, -1.6, 0)),
                         ("Mi", (1.0, .2, .9), (2.0, .25, 1.2), (2.35, .3, 0)),
                         ("Ar", (.85, 1.0, .9), (1.7, 1.55, 1.15), (2.0, 2.1, 0))):
        h, g, p = V(h), V(g), V(p)
        m.pivot2(nom + "Cuisse", h)
        m.pivot2(nom + "Tarse", g)
        with m.miroir():
            with m.art(nom + "CuisseG"):
                m.loft([(h, .2, .2), (h.lerp(g, .55), .29, .29), (g, .2, .2)], "roche", n=7)
            with m.art(nom + "TarseG"):
                m.bloc("clair", g, (.25, .25, .25), n=7)
                c = g.lerp(p, .7)
                m.loft([(g, .19, .19), (g.lerp(c, .5), .24, .24), (c, .13, .13)], "clair", n=7)
                m.bloc("sombre", c, (.17, .17, .17), n=6)
                m.loft([(c, .14, .14), (p + V((0, 0, .08)), .09, .09), (p + (p - g).normalized() * .18 + V((0, -.12, 0)), 0, 0)], "sombre", n=5, fin="pointe")


THEME = "cristal"
JEU = {"m1": "corne", "allure": "lourd", "cone": {"variante": "jet", "effet": "saignement"}, "charge": {"variante": "ruee"}}
