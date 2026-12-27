"""Wyvernon des falaises (fiche 78) : bébé wyverne à grosse tête ronde, cornillons, yeux fendus, grandes ailes orangées en M."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "jeune_wyverne", "Volant", 5, 3700, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "ardoise": {"hex": "#7A8899", "matiere": "ecaille"},
    "fonce": {"hex": "#4E5A6B", "matiere": "ecaille"},
    "orange": {"hex": "#C46A3A", "matiere": "cuir"},
    "clair": {"hex": "#E8D9B5", "matiere": "os"},
    "oeil": {"hex": "#F0B429", "matiere": "lueur"},
    "sombre": {"hex": "#2A2F38", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF6E0", "matiere": "os"},
}


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .1, 1.8))
    m.pivot("Tete", (0, -.55, 2.75))
    for n, p in (("Aile", (.65, .15, 2.55)), ("BoutAile", (2.0, .3, 3.55)), ("Serre", (.6, .1, 1.3))):
        m.pivot2(n, p)

    peau = lambda f: "clair" if f.h < -.55 else ("fonce" if f.h > .6 else "ardoise")
    with m.art("Corps"):
        L(m, courbe([((0, -.35, 2.65), .48, .46), ((0, -.3, 2.15), .8, .75), ((0, .15, 1.65), .82, .76), ((0, .65, 1.35), .5, .48)], k=2), "ardoise", n=10)
        # plastron en plaques claires
        for k, (y, z, w, h) in enumerate(((-.84, 2.55, .36, .16), (-1.04, 2.22, .5, .18), (-1.06, 1.87, .54, .18), (-.92, 1.53, .46, .17), (-.66, 1.23, .34, .15))):
            m.loft([((-w, y + .24, z), .05, .1), ((-w * .5, y + .04, z), .09, h), ((0, y, z - .04), .11, h * 1.1), ((w * .5, y + .04, z), .09, h), ((w, y + .24, z), .05, .1)],
                   "clair", n=6, cote=(0, 1, 0))
        # épines rocheuses
        for y, z, lg in ((.05, 2.62, .5), (.5, 2.25, .46), (.85, 1.8, .4)):
            m.corne("fonce", [(0, y - .12, z - .2), (0, y + .12, z + lg * .5), (0, y + .42, z + lg * .8)], .17, n=5, plat=.6)
        # queue à pointe de flèche
        queue = courbe([((0, .6, 1.4), .36, .36), ((0, 1.35, 1.05), .26, .26), ((0, 2.1, 1.05), .18, .18), ((0, 2.7, 1.45), .11, .11)], k=3)
        m.loft(queue, peau, n=8)
        m.loft([((0, 2.6, 1.38), .08, .08), ((0, 2.92, 1.64), .48, .09), ((0, 3.4, 2.02), 0, 0)], "orange", n=6, fin="pointe")
        for y, z in ((1.35, 1.3), (1.85, 1.22), (2.3, 1.36)):
            m.corne("fonce", [(0, y - .1, z - .08), (0, y + .08, z + .2), (0, y + .28, z + .28)], .09, n=4)

    with m.art("Tete"):
        # grosse tête ronde, museau court, crocs
        m.loft(courbe([((0, .12, 3.35), .4, .42), ((0, -.35, 3.45), .93, .85), ((0, -.95, 3.42), .92, .8), ((0, -1.42, 3.22), .62, .52)], k=2), lambda f: "fonce" if f.h > .6 else "ardoise", n=12)
        L(m, courbe([((0, -1.25, 3.04), .6, .34), ((0, -1.72, 3.04), .48, .31), ((0, -2.0, 3.02), .3, .23)], k=2), "ardoise", n=10)
        L(m, [((0, -.8, 2.78), .6, .16), ((0, -1.4, 2.54), .48, .17), ((0, -1.84, 2.55), .24, .11)], "clair", n=10)
        L(m, [((0, -.9, 2.86), .46, .1), ((0, -1.5, 2.76), .38, .09), ((0, -1.86, 2.76), .18, .05)], "sombre", n=8)
        with m.miroir():
            m.bloc("sombre", (.17, -2.14, 3.13), (.09, .07, .065), n=6, k=1)
            m.crocs("ivoire", [(.3, -1.86, 2.88)], (.05, -.1, -1), .34, .085)
            m.crocs("ivoire", [(.44, -1.6, 2.86), (.13, -1.98, 2.86)], (0, 0, -1), .18, .055)
            m.crocs("ivoire", [(.38, -1.62, 2.63)], (0, -.1, 1), .2, .06)
            m.oeil((.5, -1.46, 3.55), (.42, -.9, .12), .31, .31, incl=.22, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=True)
            # arcade froncée
            tube(m, "fonce", [(.1, -1.56, 3.73), (.48, -1.5, 3.96), (.87, -1.14, 3.98)], [.1, .14, .06])
            # cornillons courbés en arrière
            m.corne("clair", [(.5, -.6, 4.05), (.66, -.34, 4.55), (.74, .08, 4.85), (.76, .52, 4.9)], .22, n=7)
            tube(m, "sombre", [(.54, -.53, 4.2), (.6, -.43, 4.36)], .235, n=7)
            # crêtes de joue en guise d'oreilles
            base = V((.82, -.55, 3.3))
            bouts = [(1.55, -.2, 3.72), (1.6, -.15, 3.28), (1.35, -.2, 2.92)]
            pts = [(.8, -.62, 3.62), bouts[0], (1.25, -.3, 3.42), bouts[1], (1.14, -.34, 3.14), bouts[2], (.76, -.6, 2.98)]
            for a, b in zip(pts, pts[1:]):
                face(m, "orange", [base, a, b], (0, -1, 0))
                face(m, "orange", [base + V((0, .04, 0)), V(a) + V((0, .04, 0)), V(b) + V((0, .04, 0))], (0, 1, 0))
            for p in bouts:
                tube(m, "fonce", [(.82, -.55, 3.3), p], [.1, .02], n=4)
        for y, z in ((-.85, 4.2), (-.45, 4.27), (-.05, 4.02)):
            m.corne("fonce", [(0, y - .1, z - .12), (0, y + .05, z + .18), (0, y + .28, z + .26)], .12, n=4, plat=.6)

    # grandes ailes en M
    def membrane(pts, base):
        base = V(base)
        for a, b in zip(pts, pts[1:]):
            a, b = V(a), V(b)
            c = (a + b + base) / 3
            for d, s in ((-.02, -1), (.02, 1)):
                o = V((0, d, 0))
                face(m, "orange", [base + o, a + o, c + o], (0, s, 0))
                face(m, "orange", [a + o, b + o, c + o], (0, s, 0))
                face(m, "orange", [b + o, base + o, c + o], (0, s, 0))

    with m.miroir():
        coude, poignet = V((1.4, .2, 3.3)), V((2.1, .3, 3.95))
        with m.art("AileG"):
            tube(m, "fonce", [(.55, .1, 2.4), coude, (2.05, .3, 3.62)], [.24, .19, .15], n=8)
            membrane([(.75, .2, 2.55), coude, (2.05, .3, 3.65), (2.1, .35, 1.9), (1.5, .32, 2.05), (1.25, .3, 1.45), (.85, .28, 1.75), (.55, .3, 1.5)], (.75, .22, 2.35))
        with m.art("BoutAileG"):
            tube(m, "fonce", [(2.0, .3, 3.55), poignet], [.16, .14], n=8)
            bouts = [(3.9, .4, 3.8), (3.55, .42, 2.3), (2.7, .4, 1.55)]
            for b in bouts:
                mi = (poignet + V(b)) / 2 + V((.1, -.02, .22))
                tube(m, "fonce", [poignet, mi, b], [.13, .08, .02], n=6)
            membrane([poignet, (3.1, .32, 4.02), bouts[0], (3.35, .42, 3.15), bouts[1], (2.9, .4, 2.25), bouts[2], (2.3, .36, 2.05), (2.05, .34, 1.88), (2.0, .3, 3.55)], (2.35, .34, 3.35))
            m.corne("clair", [poignet, (2.15, .1, 4.35), (2.35, -.05, 4.52)], .12, n=5)

        with m.art("SerreG"):
            L(m, [((.55, .15, 1.6), .34, .42), ((.72, -.02, 1.05), .3, .34), ((.7, .14, .6), .18, .2), ((.7, -.05, .25), .2, .2)], "ardoise", n=8)
            m.patte("clair", (.7, -.18, 0), .66, .66, .32, griffes="ivoire", doigts=3)
            m.griffe("ivoire", (.7, .2, .2), (0, 1, -.3), .3, .07)
    m.fermer()


THEME = "feu"
COULEURS_EFFET = ((240, 180, 41), (196, 106, 58))
JEU = {"m1": "morsure", "allure": "bondissant", "cone": {"variante": "cri", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
