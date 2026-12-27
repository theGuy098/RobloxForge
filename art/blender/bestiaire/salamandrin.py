"""Salamandrin (fiche 108) : petite salamandre joueuse, gros yeux ronds, large sourire, dos en flammèches, queue relevée à flamme."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "salamandrin", "Quadrupede", 2.5, 3400, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "rouge": {"hex": "#B5301F", "matiere": "peau"},
    "orange": {"hex": "#E8571E", "matiere": "peau"},
    "ambre": {"hex": "#FFA726", "matiere": "lueur"},
    "jaune": {"hex": "#FFE28A", "matiere": "lueur"},
    "brun": {"hex": "#3A2320", "matiere": "cuir"},
    "oeil": {"hex": "#FFE28A", "matiere": "peau"},
    "ivoire": {"hex": "#FFFDF0", "matiere": "os"},
}


def surface_y(m, x, z, avance):
    t = sur_peau(m, (x, -6, z), (0, 1, 0))
    return V((x, (t[0].y if t else -2.0) - avance, z))


def bande(m, role, xs, haut, bas, avance):
    A = [(surface_y(m, x, haut(x), avance), surface_y(m, x, bas(x), avance)) for x in xs]
    for (a, b), (c, d) in zip(A, A[1:]):
        face(m, role, [a, c, d, b], (0, -1, 0))


def flamme(m, base, d, h, r, n=4):
    b, d = V(base), V(d).normalized()
    m.loft([(b, r * .45, r * .8), (b + d * h * .4, r * .55, r), (b + d * h * .68 + V((0, -.03, 0)), r * .3, r * .55)], "ambre", n=n, debut="rien", fin="rien")
    m.loft([(b + d * h * .68 + V((0, -.03, 0)), r * .3, r * .55), (b + d * h + V((0, .07, 0)), 0, 0)], "jaune", n=n, debut="rien", fin="pointe")


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .7, .85)), ("Colonne", (0, .2, .9)), ("Poitrine", (0, -.35, .95)),
                   ("Cou", (0, -.85, 1.1)), ("Tete", (0, -1.15, 1.3)), ("Machoire", (0, -1.2, 1.1)), ("Queue1", (0, 1.15, .9)), ("Queue2", (0, 1.9, 1.05))):
        m.pivot(nom, p)
    peau = lambda f: "orange" if f.h < .05 else "rouge"
    with m.art("Bassin"):
        L(m, [((0, 1.3, .9), .35, .32), ((0, .8, .9), .65, .5), ((0, .2, .9), .66, .5)], peau, n=7)
    with m.art("Colonne"):
        L(m, [((0, .5, .92), .66, .52), ((0, -.15, .93), .72, .54)], peau, n=7)
    with m.art("Poitrine"):
        L(m, [((0, .05, .93), .7, .53), ((0, -.55, .98), .7, .54), ((0, -1.05, 1.1), .52, .45)], peau, n=7)
    with m.art("Cou"):
        L(m, [((0, -.8, 1.05), .55, .45), ((0, -1.3, 1.32), .55, .45)], peau, n=7)
    # tête large et plate, sourire jusqu'aux joues
    with m.art("Tete"):
        L(m, [((0, -1.0, 1.45), .45, .36), ((0, -1.4, 1.52), .85, .53), ((0, -1.9, 1.48), .83, .48), ((0, -2.3, 1.38), .58, .3), ((0, -2.45, 1.35), .3, .17)],
          peau, n=8, cote=(1, 0, 0))
        xs = [-.54 + 1.08 * k / 10 for k in range(11)]
        haut = lambda x: 1.36 + .26 * (x / .54) ** 2
        bas = lambda x: 1.14 + .46 * (x / .54) ** 2
        bande(m, "brun", xs, haut, bas, .04)
        bande(m, "orange", xs[3:8], lambda x: bas(x) + .075, lambda x: bas(x) + .005, .06)
        for x in (-.26, .26):
            m.griffe("ivoire", surface_y(m, x, haut(x), .06), (0, -.1, -1), .08, .05)
        with m.miroir():
            # gros yeux ronds en boules au-dessus du crâne
            m.bloc("rouge", (.52, -1.55, 1.9), (.36, .34, .34), n=8)
            m.bloc("oeil", (.52, -1.77, 1.95), (.26, .19, .29), n=9)
            m.bloc("brun", (.5, -1.94, 1.93), (.14, .07, .18), n=7)
            m.bloc("ivoire", (.56, -2.01, 2.02), (.055, .03, .06), n=6)
            tube(m, "brun", [(.32, -1.74, 2.18), (.53, -1.76, 2.25), (.76, -1.68, 2.17)], [.025, .045, .025], n=5)
            m.bloc("brun", (.14, -2.44, 1.47), (.045, .04, .04), n=5)
            m.bloc("orange", (.7, -1.9, 1.34), (.12, .1, .09), n=7)
    with m.art("Machoire"):
        L(m, [((0, -1.15, 1.08), .45, .18), ((0, -1.7, 1.02), .62, .17), ((0, -2.12, 1.04), .4, .11)], "orange", n=7)
    # flammèches en file et taches claires
    for art, y, z, h, r in (("Poitrine", -.95, 1.62, .48, .18), ("Poitrine", -.45, 1.45, .68, .25), ("Colonne", .1, 1.4, .76, .28),
                            ("Bassin", .65, 1.33, .66, .25), ("Bassin", 1.1, 1.2, .48, .19)):
        with m.art(art):
            flamme(m, (0, y, z - .1), (0, .5, 1), h, r)
            with m.miroir():
                t = sur_peau(m, (.34, y + .2, 4), (0, 0, -1))
                if t:
                    m.bloc("oeil", t[0], (.1, .13, .05), n=5, k=2)
    # queue relevée et flamme à trois langues
    with m.art("Queue1"):
        L(m, [((0, 1.15, .9), .38, .34), ((0, 1.65, .9), .3, .28), ((0, 2.05, 1.1), .24, .22)], peau, n=7)
    with m.art("Queue2"):
        L(m, [((0, 1.95, 1.04), .25, .23), ((0, 2.38, 1.35), .19, .18), ((0, 2.55, 1.75), .13, .13)], peau, n=7)
        b = V((0, 2.57, 1.8))
        m.bloc("ambre", b + V((0, 0, .12)), (.34, .3, .32), n=7)
        flamme(m, b + V((0, 0, .2)), (0, .1, 1), 1.0, .26, n=6)
        flamme(m, b + V((.18, 0, .1)), (.55, .25, .8), .66, .17)
        flamme(m, b + V((-.18, 0, .1)), (-.55, .25, .8), .66, .17)
        m.bloc("jaune", b + V((0, -.24, .18)), (.17, .12, .24), n=6)
    # pattes courtes aux doigts ronds
    jambe_avant(m, (.55, -.55, .85), (.95, -.4, .5), (1.0, -.75, .2), (.25, .18, .15), ("rouge", "rouge", "orange"), (.26, .42, .18, .06))
    jambe_arriere(m, (.55, .75, .85), (.98, .45, .55), (1.0, 1.0, .35), (1.02, .75, .2), (.3, .2, .15, .14), ("rouge", "rouge", "orange"), (.26, .42, .18, .06))
    with m.miroir():
        for art, x, y in (("PatteAvG", 1.0, -.92), ("PatteArG", 1.02, .58)):
            with m.art(art):
                for k in (-1, 0, 1):
                    tube(m, "orange", [(x + k * .1, y, .14), (x + k * .26, y - .3 + .07 * abs(k), .11)], [.09, .08], n=4, debut="rien", fin="rien")
                    m.bloc("brun", (x + k * .28, y - .34 + .07 * abs(k), .11), (.11, .11, .1), n=5, k=2)


THEME = "feu"
JEU = {"m1": "crachat", "allure": "trot", "cone": {"variante": "souffle", "effet": "brulure"}, "charge": {"variante": "ruee"}}
