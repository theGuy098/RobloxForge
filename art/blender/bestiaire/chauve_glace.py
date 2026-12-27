"""Chauve-glace (fiche 58) : petite chauve-souris bleue au masque et jabot blancs, grandes oreilles roses, ailes de givre translucides."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "chauve_glace", "Volant", 4, 3600, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "bleu": {"hex": "#6E97C2", "matiere": "poil"},
    "fonce": {"hex": "#3B5F8A", "matiere": "poil"},
    "ciel": {"hex": "#8FC7EB", "matiere": "poil"},
    "blanc": {"hex": "#E8F8FF", "matiere": "poil"},
    "rose": {"hex": "#FF7FA0", "matiere": "peau"},
    "membrane": {"hex": "#9FDDF2", "matiere": "cristal"},
    "givre": {"hex": "#B7FFF5", "matiere": "cristal"},
    "sombre": {"hex": "#1D2B45", "matiere": "cuir"},
    "iris": {"hex": "#3E6FA8", "matiere": "cuir"},
    "bouche": {"hex": "#6A2A44", "matiere": "peau"},
    "ivoire": {"hex": "#FFFFFF", "matiere": "os"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def cristal(m, base, d, long, r, role="givre"):
    b, d = V(base), V(d).normalized()
    m.loft([(b - d * .1, r * .55, r * .55), (b + d * long * .45, r, r), (b + d * long, 0, 0)], role, n=6, debut="rien", fin="pointe")


def voile(m, centre, bord):
    for i, (a, b) in enumerate(zip(bord, bord[1:])):
        m.plaque("membrane" if i % 2 == 0 else "givre", [centre, a, b], .07)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 1.3))
    m.pivot("Tete", (0, -.05, 1.95))
    m.pivot2("Aile", (.55, .15, 1.65))
    m.pivot2("BoutAile", (1.9, .2, 2.25))
    m.pivot2("Serre", (.38, -.05, .75))
    with m.art("Corps"):
        L(m, courbe([((0, .1, .55), .3, .3), ((0, 0, .95), .66, .6), ((0, -.02, 1.5), .68, .6), ((0, -.05, 2.05), .42, .4)], k=2),
          "bleu", n=10, cote=(1, 0, 0))
        # jabot blanc ébouriffé
        m.bloc("blanc", (0, -.36, 1.35), (.5, .36, .6), n=10)
        for z, xs, y, lg in ((1.82, (-.4, -.2, 0, .2, .4), -.56, .34), (1.5, (-.3, 0, .3), -.66, .36), (1.18, (-.14, .14), -.64, .3)):
            for x in xs:
                meche(m, "blanc", (x, y, z), (x * .7, -.25, -1), lg, .2, .1, n=4)
        # petite queue
        m.loft([((0, .35, .85), .22, .2), ((0, .85, .62), .13, .12), ((0, 1.25, .68), 0, 0)], "fonce", n=7, fin="pointe")
        for z, lg, r, y in ((2.05, .9, .2, .46), (1.6, .75, .18, .55), (1.18, .52, .13, .52)):
            cristal(m, (0, y, z), (0, .75, .65), lg, r)
    with m.art("Tete"):
        L(m, courbe([((0, .38, 2.55), .45, .45), ((0, .05, 2.65), .9, .76), ((0, -.4, 2.6), .93, .72), ((0, -.72, 2.45), .55, .45)], k=2),
          "bleu", n=14)
        with m.miroir():
            # masque blanc autour des yeux et joues
            m.bloc("blanc", (.4, -.72, 2.63), (.47, .2, .5), n=12, bruit=.02)
            m.bloc("blanc", (.5, -.55, 2.22), (.4, .28, .25), n=8)
            for base, d, lg in (((.75, -.35, 2.32), (1, -.05, -.25), .48), ((.68, -.35, 2.14), (.9, -.1, -.55), .36)):
                meche(m, "blanc", base, d, lg, .18, .1, n=4)
            meche(m, "bleu", (.78, -.05, 2.75), (1, .3, .05), .5, .22, .12, n=4)
            # grands yeux brillants
            m.bloc("sombre", (.42, -0.925, 2.67), (.34, .13, .39), n=12)
            m.bloc("iris", (.41, -1.030, 2.62), (.25, .05, .29), n=12)
            m.bloc("sombre", (.39, -1.075, 2.66), (.16, .035, .21), n=10)
            m.bloc("reflet", (.5, -1.110, 2.82), (.095, .03, .11), n=8)
            m.bloc("reflet", (.31, -1.110, 2.52), (.048, .02, .054), n=6)
            tube(m, "fonce", [(.16, -0.975, 3.17), (.45, -1.015, 3.24), (.76, -0.875, 3.09)], [.035, .065, .035], n=5)
            # oreilles : grande feuille pointue, pavillon rose
            m.loft([((.52, -.02, 3.1), .34, .16), ((.82, -.02, 3.55), .5, .14), ((1.0, 0, 4.0), .34, .1), ((1.12, .02, 4.5), 0, 0)], "bleu", n=8, fin="pointe", cote=(1, 0, -.4))
            m.loft([((.62, -.18, 3.2), .2, .06), ((.85, -.17, 3.6), .33, .06), ((.99, -.12, 3.98), .2, .05), ((1.09, -.05, 4.32), 0, 0)], "rose", n=8, fin="pointe", cote=(1, 0, -.4))
            meche(m, "blanc", (.55, -.2, 3.2), (.35, -.25, 1), .5, .13, .07, n=4)
        # houppe blanche
        for x, y, z, lg, dx in ((0, -.4, 3.18, .7, 0), (.2, -.35, 3.15, .5, .5), (-.2, -.35, 3.15, .5, -.5), (0, -.05, 3.28, .55, 0)):
            meche(m, "blanc", (x, y, z), (dx, .15, 1), lg, .2, .1, n=4)
        # museau, nez, bouche ouverte et crocs
        m.bloc("blanc", (0, -.82, 2.27), (.42, .3, .26), n=10)
        m.bloc("fonce", (0, -1.09, 2.36), (.14, .08, .1), n=8)
        m.bloc("bouche", (0, -1.02, 2.04), (.29, .11, .17), n=10)
        m.bloc("rose", (0, -1.11, 1.95), (.17, .05, .07), n=8)
        tube(m, "sombre", [(-.27, -1.01, 2.19), (-.1, -1.11, 2.18), (0, -1.11, 2.23), (.1, -1.11, 2.18), (.27, -1.01, 2.19)], .032, n=4)
        with m.miroir():
            m.crocs("ivoire", [(.16, -1.12, 2.19)], (0, -.12, -1), .34, .07)
    with m.miroir():
        with m.art("AileG"):
            e, k = V((.55, .15, 1.7)), V((1.9, .2, 2.35))
            voile(m, (1.2, .2, 1.75), [e, k, (2.0, .2, 1.05), (1.5, .2, 1.4), (1.1, .2, .8), (.8, .2, 1.2), (.45, .2, .95), e])
            tube(m, "fonce", [e, e.lerp(k, .5) + V((0, -.04, .1)), k], [.17, .13, .12], n=8)
            tube(m, "ciel", [k, (1.1, .14, .8)], [.07, .025], n=5)
            m.griffe("givre", (1.1, .15, .82), (0, -.2, -1), .2, .055)
        with m.art("BoutAileG"):
            k = V((1.9, .2, 2.35))
            voile(m, k, [(2.75, .2, 2.95), (3.65, .2, 2.65), (2.95, .2, 2.2), (3.35, .2, 1.55), (2.55, .2, 1.65), (2.45, .2, .95), (2.0, .2, 1.05)])
            tube(m, "fonce", [k, (2.75, .15, 2.95), (3.65, .2, 2.65)], [.12, .09, .025], n=6)
            for p in ((3.35, .2, 1.55), (2.45, .2, .95)):
                tube(m, "ciel", [k, k.lerp(V(p), .5) + V((.1, -.03, .06)), p], [.09, .06, .02], n=6)
                m.griffe("givre", p, (V(p) - k).normalized(), .24, .055)
            m.bloc("fonce", k, (.16, .16, .16), n=7)
            m.griffe("ivoire", k + V((0, -.05, .08)), (-.1, -.4, .9), .4, .09, chute=.2)
        with m.art("SerreG"):
            L(m, [((.36, 0, .95), .27, .27), ((.44, -.1, .55), .2, .2), ((.46, -.2, .25), .14, .14)], "fonce", n=8)
            for dx in (-.17, 0, .17):
                tube(m, "ciel", [(.46, -.2, .25), (.46 + dx * 1.3, -.48, .13)], [.11, .08], n=5)
                m.griffe("sombre", (.46 + dx * 1.3, -.46, .15), (dx, -1, -.45), .24, .07)


THEME = "glace"
JEU = {"m1": "morsure", "allure": "tremblant", "cone": {"variante": "cri", "effet": "gel"}, "charge": {"variante": "plongeon"}}
