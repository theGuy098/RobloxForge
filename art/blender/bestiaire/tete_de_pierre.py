"""Moai grognon (fiche 50) : tête de pierre géante à petits bras, arcade lourde, yeux turquoise, palmier sur le crâne, collier de coquillages."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "tete_de_pierre", "Massif", 7, 5600, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "pierre": {"hex": "#8C8F8A", "matiere": "pierre"},
    "roche": {"hex": "#6B6F6A", "matiere": "pierre"},
    "sombre": {"hex": "#3E423F", "matiere": "pierre"},
    "feuille": {"hex": "#4F8A3C", "matiere": "feuille"},
    "tendre": {"hex": "#7CB342", "matiere": "feuille"},
    "corde": {"hex": "#7A5536", "matiere": "cuir"},
    "coquille": {"hex": "#E3BE92", "matiere": "os"},
    "rose": {"hex": "#C98560", "matiere": "os"},
    "oeil": {"hex": "#5FD3C6", "matiere": "lueur"},
    "ivoire": {"hex": "#E9FFFB", "matiere": "lueur"},
}


def roc(m, role, pts, n=8, e=.6, br=.02, **k):
    k.setdefault("debut", "plat")
    k.setdefault("fin", "plat")
    k.setdefault("haut", (0, 1, 0))
    m.loft(pts, role, n=n, exposant=e, bruit=br, **k)


def barre(m, role, pts, r, n=6, **k):
    """Poutre taillée le long de pts : r = [(demi-largeur, demi-hauteur)]."""
    m.loft([(V(p), a, b) for p, (a, b) in zip(pts, r)], role, n=n, debut="plat", fin="plat", exposant=.6, **k)


def coquillage(m, c, k):
    x, y, z = c
    if k == 0:      # grande coquille en éventail
        for a in (-.9, -.45, 0, .45, .9):
            m.loft([((x, y, z + .18), .06, .05), ((x + math.sin(a) * .32, y - .07, z + .18 - math.cos(a) * .42), .12, .07),
                    ((x + math.sin(a) * .42, y - .02, z + .18 - math.cos(a) * .55), 0, 0)], "coquille", n=5, fin="pointe", cote=(1, 0, 0))
    elif k % 2:     # cône pointu
        m.loft([((x, y, z + .1), .06, .06), ((x, y - .03, z - .05), .14, .12), ((x, y - .02, z - .42), 0, 0)], "coquille" if k == 1 else "rose", n=6, fin="pointe", haut=(0, 1, 0))
    else:           # escargot
        m.bloc("rose", (x, y, z - .1), (.19, .13, .19), n=8, k=2)
        tube(m, "coquille", [(x + math.cos(a) * r, y - .14, z - .1 + math.sin(a) * r) for a, r in ((0, .15), (1.6, .13), (3.2, .11), (4.8, .08), (6.2, .04))], .03, n=3)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 1.0)), ("Poitrine", (0, 0, 1.4)), ("Tete", (0, 0, 5.75))):
        m.pivot(n, p)
    for n, q in (("Epaule", (1.75, 0, 3.55)), ("Coude", (2.45, 0, 2.6)), ("Poing", (2.6, -.25, 1.8)),
                 ("Hanche", (.85, 0, 1.3)), ("Genou", (.95, 0, .85)), ("Pied", (1.0, -.05, .5))):
        m.pivot2(n, q)

    with m.art("Bassin"):
        roc(m, "roche", [((0, 0, .85), 1.15, .85), ((0, 0, 1.45), 1.35, 1.0)], n=10)

    with m.art("Poitrine"):
        # le grand bloc de la tête : menton large, tempes, crâne plat
        roc(m, "pierre", [((0, .05, 1.3), 1.42, 1.02), ((0, -.02, 2.0), 1.7, 1.28), ((0, 0, 3.0), 1.55, 1.18), ((0, 0, 4.4), 1.62, 1.22),
                          ((0, .08, 5.35), 1.46, 1.12), ((0, .1, 5.85), 1.1, .85)], n=12, e=.55)
        # arcade saillante en accent froncé
        barre(m, "roche", [(-1.68, -.95, 4.95), (-1.05, -1.48, 4.85), (-.28, -1.55, 4.52), (0, -1.55, 4.55), (.28, -1.55, 4.52), (1.05, -1.48, 4.85), (1.68, -.95, 4.95)],
              [(.2, .22), (.33, .32), (.34, .27), (.3, .26), (.34, .27), (.33, .32), (.2, .22)], cote=(0, 1, 0))
        barre(m, "pierre", [(-1.3, -1.05, 5.3), (0, -1.2, 5.22), (1.3, -1.05, 5.3)], [(.14, .1), (.2, .14), (.14, .1)], cote=(0, 1, 0))
        # long nez
        m.loft([((0, -1.3, 4.55), .22, .2), ((0, -1.55, 3.8), .27, .34), ((0, -1.68, 3.05), .5, .46), ((0, -1.55, 2.82), .42, .3)], "pierre", n=6, exposant=.65,
               debut="plat", fin="plat", haut=(0, -1, 0))
        with m.miroir():
            m.bloc("roche", (.45, -1.45, 2.98), (.25, .24, .22), n=7, k=2)
            m.bloc("sombre", (.3, -1.84, 2.79), (.13, .1, .05), n=6, k=1)
            # orbite creuse, œil turquoise étroit, paupière
            m.bloc("sombre", (.78, -1.17, 4.25), (.55, .14, .34), n=8, k=2)
            barre(m, "oeil", [(.34, -1.3, 4.17), (.7, -1.37, 4.22), (1.2, -1.24, 4.38)], [(.07, .1), (.09, .19), (.05, .08)], haut=(0, 0, 1), cote=(0, 1, 0))
            m.bloc("ivoire", (.66, -1.44, 4.22), (.11, .05, .11), n=6, k=1)
            barre(m, "roche", [(.3, -1.25, 3.92), (.8, -1.32, 3.9), (1.32, -1.1, 4.12)], [(.09, .07), (.11, .09), (.07, .06)], cote=(0, 1, 0))
            # pommette et sillon
            barre(m, "roche", [(.6, -1.28, 3.55), (1.05, -1.22, 3.0), (1.22, -1.13, 2.35)], [(.05, .06), (.07, .08), (.03, .04)], cote=(1, 0, 0))
            # longues oreilles
            roc(m, "roche", [((1.72, .05, 2.9), .14, .26), ((1.78, .05, 3.6), .18, .34), ((1.82, .05, 4.55), .2, .4)], n=8)
            barre(m, "sombre", [(1.95, -.02, 3.25), (2.01, -.02, 4.3)], [(.04, .1), (.04, .14)])
        # bouche amère : lèvres en arc tombant
        barre(m, "roche", [(-.98, -1.3, 2.05), (-.55, -1.48, 2.37), (0, -1.52, 2.43), (.55, -1.48, 2.37), (.98, -1.3, 2.05)],
              [(.08, .07), (.13, .12), (.14, .12), (.13, .12), (.08, .07)], cote=(0, 1, 0))
        barre(m, "sombre", [(-.88, -1.32, 1.98), (-.5, -1.45, 2.2), (0, -1.48, 2.24), (.5, -1.45, 2.2), (.88, -1.32, 1.98)], [(.06, .05)] * 5, cote=(0, 1, 0))
        barre(m, "pierre", [(-.7, -1.28, 1.93), (0, -1.45, 2.02), (.7, -1.28, 1.93)], [(.1, .09), (.16, .12), (.1, .09)], cote=(0, 1, 0))
        # menton
        roc(m, "pierre", [((0, -1.02, 1.3), .62, .3), ((0, -1.12, 1.75), .78, .34)], n=8)
        # glyphes inventés dans le dos, fêlures
        for pts in ([(-.55, 1.32, 4.4), (0, 1.33, 4.85), (.55, 1.32, 4.4), (.2, 1.33, 4.4)], [(-.4, 1.3, 3.75), (.4, 1.3, 3.75), (0, 1.3, 3.35), (0, 1.3, 3.65)],
                    [(.5, 1.32, 2.9), (-.45, 1.32, 2.9), (-.45, 1.36, 2.5), (.1, 1.36, 2.5)]):
            tube(m, "sombre", pts, .06, n=4)
        tube(m, "sombre", [(.95, -1.2, 5.6), (.8, -1.24, 5.3), (.92, -1.27, 5.12)], [.02, .035, .015], n=3)
        # éclats et arêtes taillées
        for x, y, z, r in ((-1.45, -.75, 5.5, .24), (1.3, -.85, 5.62, .2), (-1.55, .5, 3.4, .26), (1.55, .6, 4.0, .24), (-1.1, 1.05, 5.3, .28),
                           (1.05, 1.1, 2.3, .3), (-1.3, .9, 1.9, .25), (-.35, -.92, 5.95, .2), (.6, .8, 5.95, .24)):
            m.bloc("roche" if z > 3 else "pierre", (x, y, z), (r, r * .8, r * .8), n=7, bruit=.16)
        # collier de coquillages
        anneau = [(math.cos(a) * 1.72, math.sin(a) * 1.42, 1.68 + max(0, math.sin(a)) * .45) for a in [i / 20 * math.tau for i in range(21)]]
        tube(m, "corde", anneau, .075, n=5, debut="rien", fin="rien")
        coquillage(m, (0, -1.62, 1.55), 0)
        for x, y, k in ((-.62, -1.5, 1), (.62, -1.5, 2), (-1.15, -1.25, 4), (1.15, -1.25, 3), (-1.58, -.72, 3), (1.58, -.72, 1)):
            coquillage(m, (x, y, 1.62), k)

    with m.art("Tete"):
        # palmier : court tronc et feuilles découpées qui retombent
        m.bloc("feuille", (0, .1, 5.95), (.55, .5, .3), n=9, bruit=.08)
        couronne = [(-1.57, 1.55, .9), (-.75, 2.0, 1.05), (0, 2.15, .9), (.8, 1.9, 1.05), (1.6, 1.7, 1.1), (2.35, 1.9, 1.05), (3.15, 2.15, .9),
                    (3.9, 2.0, 1.05), (-1.1, 1.2, 1.45), (.4, 1.25, 1.5), (1.9, 1.15, 1.45), (2.9, 1.3, 1.55), (4.4, 1.2, 1.5)]
        for i, (a, l, h) in enumerate(couronne):
            d, t = V((math.cos(a), math.sin(a), 0)), V((-math.sin(a), math.cos(a), 0))
            p = lambda u: V((0, .1, 5.95)) + d * l * u + V((0, 0, 1)) * h * (math.sin(u * 2.3) - .12 * u)
            role = "tendre" if i % 3 == 0 else "feuille"
            # large limbe découpé en folioles
            demi = lambda u: .48 * math.sin(math.pi * min(1, u * .9 + .08))
            for s in (-1, 1):
                for u, v in ((.1, .3), (.3, .5), (.5, .7), (.7, .88)):
                    m.plaque(role, [p(u), p(v), p(v + .12) + t * s * demi(v) - V((0, 0, .12)), p(u + .12) + t * s * demi(u) * .45], .06, normale=(0, 0, 1))
            tube(m, "tendre", [p(u) for u in (0, .35, .65, 1.02)], [.09, .07, .05, 0], n=4)

    with m.miroir():
        with m.art("EpauleG"):
            roc(m, "pierre", [((1.55, 0, 3.75), .32, .35), ((1.95, 0, 3.55), .5, .52), ((2.3, 0, 3.0), .34, .36)], n=8, haut=(0, 1, 0), br=.05)
        with m.art("CoudeG"):
            m.bloc("roche", (2.4, 0, 2.7), (.36, .36, .34), n=8, bruit=.06)
            roc(m, "pierre", [((2.45, -.02, 2.55), .34, .36), ((2.58, -.15, 2.2), .43, .45), ((2.62, -.25, 1.9), .32, .34)], n=8, br=.05)
        with m.art("PoingG"):
            roc(m, "pierre", [((2.62, -.28, 1.15), .32, .36), ((2.65, -.32, 1.4), .48, .52), ((2.62, -.27, 1.9), .38, .4)], n=8)
            for i in range(3):
                x = 2.36 + i * .27
                roc(m, "roche", [((x, -.8, 1.18), .12, .11), ((x, -.88, 1.45), .13, .13), ((x, -.75, 1.68), .11, .1)], n=6)
            roc(m, "roche", [((2.2, -.55, 1.7), .14, .14), ((2.25, -.78, 1.35), .12, .12)], n=6)
        with m.art("HancheG"):
            roc(m, "pierre", [((.9, 0, .8), .42, .45), ((.85, 0, 1.4), .5, .55)], n=8)
        with m.art("GenouG"):
            roc(m, "roche", [((.98, -.02, .4), .42, .45), ((.95, 0, .95), .47, .5)], n=8)
        with m.art("PiedG"):
            roc(m, "pierre", [((1.02, -.2, 0), .68, .88), ((1.02, -.2, .35), .72, .92), ((1.0, -.05, .66), .5, .6)], n=10)
            for x in (.62, 1.02, 1.42):
                roc(m, "roche", [((x, -1.02, 0), .18, .2), ((x, -.98, .34), .15, .16)], n=6)
    m.fermer()


THEME = "pierre"
COULEURS_EFFET = ((95, 211, 198), (140, 143, 138))
JEU = {"m1": "coup_poing", "allure": "lourd", "cone": {"variante": "rayon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
