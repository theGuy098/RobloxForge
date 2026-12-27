"""Cendrelin (fiche 109) : diablotin farceur de charbon craquelé, grandes oreilles, grand rictus, petite fourche."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "cendrelin", "Bipede", 4, 4200, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "charbon": {"hex": "#3A3034", "matiere": "pierre"},
    "cendre": {"hex": "#66545A", "matiere": "pierre"},
    "rouge": {"hex": "#C7422B", "matiere": "peau"},
    "braise": {"hex": "#FF9433", "matiere": "lueur"},
    "os": {"hex": "#E9D9C4", "matiere": "os"},
    "oeil": {"hex": "#FFDD55", "matiere": "lueur"},
    "sombre": {"hex": "#170F12", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF6E4", "matiere": "os"},
}


def surface_y(m, x, z, avance=.02):
    t = sur_peau(m, (x, -6, z), (0, 1, 0))
    return V((x, (t[0].y if t else -.6) - avance, z))


def fissure(m, pts, r=.04):
    suite = []
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        for k in range(3):
            suite.append(surface_y(m, x0 + (x1 - x0) * k / 3, z0 + (z1 - z0) * k / 3, .012))
    suite.append(surface_y(m, *pts[-1], .012))
    tube(m, "braise", suite, [r * .4] + [r] * (len(suite) - 2) + [r * .2], n=4)


def bande(m, role, xs, haut, bas, avance):
    """Bande collée à la face entre les courbes haut(x) et bas(x)."""
    A = [(surface_y(m, x, haut(x), avance), surface_y(m, x, bas(x), avance)) for x in xs]
    for (a, b), (c, d) in zip(A, A[1:]):
        face(m, role, [a, c, d, b], (0, -1, 0))


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 1.05)), ("Poitrine", (0, 0, 1.5)), ("Cou", (0, -.02, 2.15)), ("Tete", (0, -.05, 2.35))):
        m.pivot(nom, p)
    with m.art("Bassin"):
        L(m, [((0, 0, .85), .3, .26), ((0, 0, 1.15), .48, .4), ((0, 0, 1.45), .45, .38)], "charbon", n=8, bruit=.04)
    with m.art("Poitrine"):
        L(m, [((0, 0, 1.3), .46, .39), ((0, -.04, 1.75), .62, .5), ((0, 0, 2.15), .45, .38), ((0, 0, 2.3), .2, .2)], "charbon", n=9, bruit=.04)
        with m.miroir():
            m.bloc("cendre", (.27, -.36, 1.9), (.28, .16, .22), n=6, bruit=.06)
        fissure(m, [(0, 2.18), (.04, 1.9), (-.08, 1.65), (.03, 1.4)], .055)
        fissure(m, [(.04, 1.9), (.26, 1.75), (.4, 1.85)])
        fissure(m, [(-.08, 1.65), (-.32, 1.6), (-.4, 1.42)])
        # petites ailes de suie trouées
        with m.miroir():
            tube(m, "rouge", [(.3, .35, 1.95), (.9, .6, 2.55), (1.45, .7, 2.5)], [.08, .06, .02], n=5)
            for pts in ([(.3, .38, 1.95), (.9, .62, 2.55), (.85, .65, 1.8), (.45, .5, 1.55)],
                        [(.9, .62, 2.55), (1.45, .72, 2.5), (1.3, .72, 1.95), (1.05, .68, 2.1)],
                        [(.9, .62, 2.55), (1.05, .68, 2.1), (1.1, .7, 1.55), (.85, .65, 1.8)]):
                face(m, "cendre", pts, (0, -1, 0))
                face(m, "cendre", [V(p) + V((0, .03, 0)) for p in pts], (0, 1, 0))
    # tête : grosse, menton pointu, rictus jusqu'aux oreilles
    with m.art("Tete"):
        L(m, [((0, -.05, 2.2), .24, .26), ((0, -.1, 2.45), .66, .55), ((0, -.08, 2.85), .83, .7), ((0, -.02, 3.25), .72, .6), ((0, .02, 3.55), .35, .3)],
          "charbon", n=10, cote=(1, 0, 0))
        xs = [-.58 + 1.16 * k / 10 for k in range(11)]
        haut = lambda x: 2.54 + .5 * (x / .6) ** 2
        bas = lambda x: 2.24 + .76 * (x / .6) ** 2
        bande(m, "braise", xs, lambda x: haut(x) + .045, lambda x: bas(x) - .045, .025)
        bande(m, "sombre", xs, haut, bas, .045)
        for k in (1, 3, 4, 6, 7, 9):
            x = (xs[k] + xs[k + 1]) / 2 if k < 5 else (xs[k] + xs[k - 1]) / 2
            m.griffe("ivoire", surface_y(m, x, haut(x), .07), (0, -.1, -1), .2 if k in (3, 7) else .14, .065)
        for x in (-.2, .2):
            m.griffe("ivoire", surface_y(m, x, bas(x), .07), (0, -.1, 1), .12, .06)
        fissure(m, [(.03, 3.6), (-.07, 3.42), (.05, 3.25)], .035)
        fissure(m, [(.62, 3.3), (.72, 3.12), (.62, 2.98)], .028)
        with m.miroir():
            m.oeil((.34, -.82, 3.03), (.3, -.94, .08), .25, .2, incl=.34)
            tube(m, "cendre", [(.08, -.84, 3.16), (.36, -.86, 3.34), (.66, -.66, 3.4)], [.05, .09, .04], n=5)
            # grandes oreilles pointues
            L(m, [((.68, 0, 2.95), .08, .24), ((1.15, .02, 3.08), .1, .3), ((1.55, .06, 3.28), .07, .18), ((1.92, .1, 3.52), .02, .03)],
              "charbon", n=6, cote=(0, 1, 0), debut="plat", fin="pointe")
            face(m, "rouge", [(.82, -.11, 2.92), (1.18, -.12, 2.86), (1.55, -.03, 3.2), (1.75, -.02, 3.4), (1.2, -.12, 3.22)], (0, -1, 0))
            m.corne("rouge", [(.34, -.1, 3.42), (.46, -.12, 3.72), (.42, -.1, 3.95)], .15)
            m.corne("os", [(.445, -.12, 3.8), (.41, -.1, 4.02)], .07)
        m.bloc("cendre", (0, -.9, 2.78), (.1, .09, .09), n=5)
    with m.art("Cou"):
        L(m, [((0, -.01, 2.1), .27, .25), ((0, -.03, 2.3), .25, .24)], "cendre", n=9)
        for k in range(10):
            a = k / 10 * math.tau
            m.bloc("charbon" if k % 2 else "cendre", (.33 * math.sin(a), -.3 * math.cos(a), 2.17), (.12, .12, .1), n=6, bruit=.08)
    # éclats de charbon
    for art, pts, r in (("Tete", ((.55, .45, 3.3), (-.55, .45, 3.3), (0, .62, 3.15), (.7, .3, 2.6), (-.7, .3, 2.6), (.35, .55, 2.6), (-.35, .55, 2.6), (0, .2, 3.6)), .2),
                        ("Poitrine", ((.5, .15, 2.05), (-.5, .15, 2.05), (.4, .38, 1.65), (-.4, .38, 1.65), (0, .48, 1.9)), .18),
                        ("Bassin", ((.4, .2, 1.1), (-.4, .2, 1.1), (.3, -.3, 1.0), (-.3, -.3, 1.0), (0, -.38, 1.1)), .17)):
        with m.art(art):
            for k, p in enumerate(pts):
                m.bloc("cendre" if k % 3 == 0 else "charbon", p, (r * .88, r * .88, r * .7), n=7, bruit=.22)
    with m.miroir():
        for art, p, r in (("EpauleG", (.6, 0, 2.02), .2), ("CoudeG", (.95, .02, 1.6), .14), ("GenouG", (.36, -.2, .67), .14)):
            with m.art(art):
                m.bloc("cendre", p, (r * .85, r * .85, r * .85), n=7, bruit=.2)
    # bras maigres et mains
    for c, s in (("G", 1), ("D", -1)):
        epaule, coude, main = (s * .55, 0, 1.98), (s * .9, -.02, 1.6), (s * 1.02, -.34, 1.5)
        bras(m, c, epaule, coude, main, (.17, .13, .12), ("charbon", "cendre"))
        with m.art("Main" + c):
            if c == "G":
                main_ouverte(m, "charbon", main, (.3, -.8, -.35), (.4, 0, 1), .19, doigts=3)
            else:
                poing(m, "charbon", (-1.04, -.42, 1.5), (0, 0, 1), (-.2, -1, 0), .2)
        jambe(m, c, (s * .27, 0, 1.05), (s * .36, -.14, .65), (s * .38, .04, .27), (.2, .15, .11), ("charbon", "cendre", "sombre"), (.19, .46, .27))
    # fourche dans la main droite
    with m.art("MainD"):
        x, y = -1.06, -.55
        tube(m, "os", [(x, y, .25), (x, y, 2.75)], .065, n=6, debut="plat", fin="plat")
        m.bloc("rouge", (x, y, 2.75), (.13, .13, .1), n=6)
        tube(m, "cendre", [(x - .34, y, 2.92), (x, y, 2.8), (x + .34, y, 2.92)], .08, n=5, cote=(0, 1, 0))
        for dx, h in ((-.34, .46), (0, .62), (.34, .46)):
            tube(m, "cendre", [(x + dx, y, 2.82 if dx == 0 else 2.9), (x + dx, y, 2.9 + h * .5)], .07, n=5)
            m.griffe("rouge", (x + dx, y, 2.88 + h * .5), (0, 0, 1), h * .75, .11)
    # queue à flammèche
    with m.art("Bassin"):
        tube(m, "charbon", [(0, .3, 1.05), (0, .8, .8), (0, 1.2, .9), (0, 1.35, 1.3)], [.13, .11, .09, .07], n=6)
        m.bloc("braise", (0, 1.37, 1.45), (.16, .16, .2), n=6)
        m.griffe("braise", (0, 1.37, 1.52), (0, .15, 1), .42, .13)
        for s in (-1, 1):
            m.griffe("braise", (s * .08, 1.36, 1.46), (s * .5, .1, 1), .28, .08)


THEME = "feu"
JEU = {"m1": "lame", "allure": "bondissant", "cone": {"variante": "jet", "effet": "brulure"}, "charge": {"variante": "bond"}}
