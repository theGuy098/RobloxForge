"""Chauve-cristal écho (fiche 123) : petite chauve-souris violette, oreilles géantes en quartz, grands yeux cyan, nez en feuille."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "chauve_cristal", "Volant", 5.5, 4100, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "nuit": {"hex": "#3B2E5A", "matiere": "poil"},
    "violet": {"hex": "#6A55A0", "matiere": "poil"},
    "membrane": {"hex": "#6A55A0", "matiere": "peau"},
    "lilas": {"hex": "#A98FE0", "matiere": "cristal"},
    "quartz": {"hex": "#E7DBFF", "matiere": "cristal"},
    "cyan": {"hex": "#5CF2FF", "matiere": "lueur"},
    "eclat": {"hex": "#8FE9F5", "matiere": "cristal"},
    "sombre": {"hex": "#2A1F3D", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF8EC", "matiere": "os"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def prisme(m, roles, base, d, long, r, cote=(1, 0, 0), plat=.55):
    b, d = V(base), V(d).normalized()
    p = [b, b + d * long * .55, b + d * long * .78, b + d * long]
    m.loft([(p[0], r * .6, r * .6 * plat), (p[1], r, r * plat)], roles[0], n=6, debut="rien", fin="rien", cote=cote)
    m.loft([(p[1], r, r * plat), (p[2], r * .9, r * .9 * plat)], roles[1], n=6, debut="rien", fin="rien", cote=cote)
    m.loft([(p[2], r * .9, r * .9 * plat), (p[3], 0, 0)], roles[2], n=6, debut="rien", fin="pointe", cote=cote)


def eventail(m, centre, bord):
    """Membrane festonnée découpée en triangles (une plaque concave sort percée)."""
    for a, b in zip(bord, bord[1:]):
        m.plaque("membrane", [centre, a, b], .09)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 1.45))
    m.pivot("Tete", (0, -.1, 2.15))
    m.pivot2("Aile", (.65, .15, 1.9))
    m.pivot2("BoutAile", (2.25, .2, 2.65))
    m.pivot2("Serre", (.4, -.05, .85))
    with m.art("Corps"):
        L(m, courbe([((0, .1, .65), .35, .35), ((0, 0, 1.15), .8, .72), ((0, -.05, 1.75), .82, .72), ((0, -.1, 2.25), .5, .46)], k=2),
          "nuit", n=10, cote=(1, 0, 0))
        m.bloc("violet", (0, -.42, 1.4), (.6, .42, .7), n=10)
        for x, z, dx in ((0, 2.02, 0), (.3, 1.98, .4), (-.3, 1.98, -.4), (.52, 1.85, .7), (-.52, 1.85, -.7)):
            meche(m, "lilas" if x == 0 else "violet", (x, -.68, z), (dx, -.3, -1), .55, .2, .11)
        # pelage en mèches
        for k in range(12):
            a = k / 12 * math.tau
            x, y = math.sin(a) * .74, -math.cos(a) * .66
            if y > -.45:
                meche(m, "violet", (x, y, 1.95), (x * .5, y * .5, -1), .6, .24, .12)
                meche(m, "nuit", (x * 1.03, y * 1.03, 1.45), (x * .5, y * .5, -1), .55, .22, .12)
        for base, d, h, r in (((0, .6, 1.85), (0, .75, .65), 1.05, .24), ((.38, .55, 1.6), (.4, .85, .4), .75, .18),
                              ((-.38, .55, 1.6), (-.4, .85, .4), .75, .18)):
            prisme(m, ("lilas", "eclat", "quartz"), base, d, h, r, plat=1.0)
    with m.art("Tete"):
        L(m, courbe([((0, .3, 2.75), .55, .5), ((0, -.1, 2.95), 1.05, .88), ((0, -.6, 2.85), .98, .78), ((0, -.95, 2.65), .5, .42)], k=2),
          "nuit", n=12)
        for x, y, z, h in ((0, -.45, 3.65, .65), (.28, -.3, 3.7, .5), (-.28, -.3, 3.7, .5), (0, .15, 3.65, .55)):
            meche(m, "violet", (x, y, z), (x * .6, .35, 1), h, .22, .11)
        for x, y, z in ((.8, .1, 2.75), (.55, .5, 2.6), (.3, .6, 3.0)):
            for c in (-1, 1):
                meche(m, "violet", (x * c, y, z), (x * c * .5, .7, -.4), .65, .25, .12)
        m.bloc("violet", (0, -.92, 2.52), (.52, .3, .34), n=10)
        # nez en feuille
        m.plaque("lilas", [(-.19, -1.22, 2.58), (.19, -1.22, 2.58), (.22, -1.27, 2.82), (0, -1.3, 3.12), (-.22, -1.27, 2.82)], .09)
        m.bloc("sombre", (0, -1.23, 2.55), (.17, .1, .1), n=6)
        tube(m, "sombre", [(-.34, -1.1, 2.37), (0, -1.21, 2.28), (.34, -1.1, 2.37)], .055, n=4)
        with m.miroir():
            # grands yeux cyan cernés
            m.bloc("sombre", (.45, -.88, 2.98), (.37, .2, .39), n=10)
            m.bloc("cyan", (.47, -1.0, 2.98), (.28, .15, .31), n=10)
            m.bloc("sombre", (.43, -1.13, 2.96), (.13, .05, .19), n=8)
            m.bloc("reflet", (.56, -1.17, 3.11), (.085, .04, .09), n=6)
            tube(m, "violet", [(.12, -.95, 3.38), (.5, -.95, 3.48), (.88, -.75, 3.35)], [.07, .1, .05], n=5)
            m.crocs("ivoire", [(.19, -1.17, 2.32)], (0, -.15, -1), .32, .085)
            for base, d in (((.85, -.3, 2.75), (1, -.1, -.35)), ((.8, -.35, 2.55), (.9, -.2, -.65))):
                meche(m, "violet", base, d, .55, .2, .11)
            # oreilles géantes : quartz planté dans un pavillon de fourrure
            prisme(m, ("lilas", "lilas", "quartz"), (.55, -.02, 3.45), (.45, .02, 1), 2.35, .55)
            prisme(m, ("quartz", "quartz", "quartz"), (.62, -.3, 3.7), (.45, -.02, 1), 1.45, .25, plat=.5)
            prisme(m, ("lilas", "eclat", "quartz"), (.92, .02, 3.45), (.9, .05, .65), 1.0, .24)
            prisme(m, ("lilas", "eclat", "quartz"), (.55, -.3, 3.45), (-.05, -.25, 1), .75, .2, plat=.8)
            prisme(m, ("lilas", "lilas", "quartz"), (.8, .2, 3.6), (.75, .3, 1), 1.2, .24)
            collerette(m, "violet", (.62, -.05, 3.6), (.45, 0, 1), .45, .36, 9, .4, .17, .09)
            tube(m, "nuit", [(.45, -.05, 3.45), (.72, -.05, 3.85)], [.42, .33], n=8)
    # ailes : bras, doigts et membrane festonnée
    with m.miroir():
        with m.art("AileG"):
            e, k = V((.65, .15, 1.95)), V((2.25, .2, 2.75))
            eventail(m, (1.4, .2, 2.0), [e, k, (2.3, .2, 1.35), (1.75, .2, 1.75), (1.35, .2, 1.05), (.95, .2, 1.45), (.55, .2, 1.0), e])
            tube(m, "lilas", [e, e.lerp(k, .5) + V((0, -.05, .12)), k], [.2, .17, .14], n=8)
            m.bloc("lilas", e.lerp(k, .5) + V((0, -.05, .12)), (.22, .2, .22), n=8)
            for p in ((1.35, .12, 1.05), (.55, .1, 1.0)):
                m.griffe("quartz", p, (0, -.3, -1), .25, .07)
            tube(m, "violet", [k, k.lerp(V((2.3, .12, 1.35)), .5), (2.3, .14, 1.35)], [.09, .07, .03], n=6)
            tube(m, "violet", [k, (1.35, .12, 1.05)], [.09, .03], n=5)
        with m.art("BoutAileG"):
            k = V((2.25, .2, 2.75))
            eventail(m, k, [(3.35, .2, 3.25), (4.3, .2, 2.45), (3.55, .2, 2.15), (3.65, .2, 1.3), (2.95, .2, 1.7), (2.3, .2, 1.35)])
            tube(m, "lilas", [k, (3.35, .15, 3.25), (4.3, .2, 2.45)], [.15, .11, .03], n=6)
            for p in ((3.65, .2, 1.3), (2.3, .2, 1.35)):
                tube(m, "violet", [k, k.lerp(V(p), .5) + V((.1, -.04, 0)), p], [.1, .07, .025], n=7)
            for p in ((4.3, .2, 2.45), (3.65, .2, 1.3), (2.3, .2, 1.35)):
                m.griffe("quartz", p, (V(p) - k).normalized(), .3, .07)
            m.bloc("lilas", k, (.19, .19, .19), n=7)
            m.griffe("quartz", k + V((0, -.05, .1)), (.1, -.5, .8), .45, .11, chute=.2)
        with m.art("SerreG"):
            tube(m, "sombre", [(.4, -.02, .95), (.45, -.15, .5), (.47, -.25, .2)], [.23, .15, .14], n=7)
            for dx in (-.2, 0, .2):
                tube(m, "sombre", [(.47, -.25, .2), (.47 + dx * 1.3, -.58, .13)], [.12, .09], n=5)
                m.griffe("quartz", (.47 + dx * 1.3, -.56, .15), (dx, -1, -.2), .24, .085)


THEME = "cristal"
JEU = {"m1": "morsure", "allure": "tremblant", "cone": {"variante": "cri", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
