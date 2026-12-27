"""Golem-menhir runique (fiche 82) : colosse de pierres dressées en lévitation, sans cou, une rune-œil, runes bleues, mousse."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "golem_menhir", "Massif", 8, 6800, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "pierre": {"hex": "#7F8A8F", "matiere": "pierre"},
    "roche": {"hex": "#55616A", "matiere": "pierre"},
    "mousse": {"hex": "#9DAA5B", "matiere": "mousse"},
    "rune": {"hex": "#3FD0E8", "matiere": "lueur"},
    "clair": {"hex": "#C9C2AE", "matiere": "pierre"},
    "sombre": {"hex": "#2E333A", "matiere": "pierre"},
    "ivoire": {"hex": "#E8FCFF", "matiere": "lueur"},
}


def roc(m, role, pts, n=8, br=.035, e=.6, **k):
    """Menhir : loft carré adouci, arêtes cassées."""
    k.setdefault("debut", "plat")
    k.setdefault("fin", "plat")
    m.loft(pts, role, n=n, exposant=e, bruit=br, **k)


def rune(m, c, k, t=.5, n=(0, -1, 0)):
    """Glyphe en relief sur une face tournée vers l'avant."""
    x, y, z = c
    # signes inventés (jamais de rune réelle) : double chevron, triangle barré, spirale carrée, éclat, losange pointé
    formes = [
        [((-.28, .1), (0, .45)), ((0, .45), (.28, .1)), ((-.28, -.35), (0, 0)), ((0, 0), (.28, -.35))],
        [((-.3, -.4), (0, .45)), ((0, .45), (.3, -.4)), ((.3, -.4), (-.3, -.4))],
        [((-.3, -.4), (-.3, .4)), ((-.3, .4), (.3, .4)), ((.3, .4), (.3, -.15)), ((.3, -.15), (-.02, -.15))],
        [((-.3, .2), (.3, .2)), ((-.3, -.2), (.3, -.2)), ((0, -.5), (0, -.32))],
        [((0, .5), (.28, 0)), ((.28, 0), (0, -.5)), ((0, -.5), (-.28, 0)), ((-.28, 0), (0, .5))],
    ]
    for (a, b), (c2, d) in formes[k % 5]:
        tube(m, "rune", [(x + a * t, y, z + b * t), (x + c2 * t, y, z + d * t)], .075 * t + .02, n=4)


def mousse(m, c, rx, ry, k):
    x, y, z = c
    m.bloc("mousse", (x, y, z), (rx, ry, .14), bruit=.12, n=8)
    for i in range(5):
        a = i / 5 * math.tau + k
        meche(m, "mousse", (x + math.cos(a) * rx * .75, y + math.sin(a) * ry * .75, z), (math.cos(a) * .35, math.sin(a) * .35, -1), .3 + .25 * abs(hasard(k, i)), .13, .06, n=4)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 2.6)), ("Poitrine", (0, 0, 3.6)), ("Tete", (0, -.5, 6.5))):
        m.pivot(n, p)
    for n, q in (("Epaule", (2.35, 0, 5.8)), ("Coude", (3.15, 0, 4.1)), ("Poing", (3.4, -.2, 2.5)),
                 ("Hanche", (1.1, 0, 2.7)), ("Genou", (1.3, 0, 1.6)), ("Pied", (1.35, 0, .6))):
        m.pivot2(n, q)

    with m.art("Bassin"):
        roc(m, "roche", [((0, 0, 2.45), 1.15, .75), ((0, 0, 2.85), 1.35, .9), ((0, 0, 3.3), 1.05, .7)], cote=(1, 0, 0), haut=(0, 1, 0))
        roc(m, "clair", [((0, -.92, 2.4), .3, .16), ((0, -.98, 3.1), .48, .16)], n=6, haut=(0, 1, 0))
        rune(m, (0, -1.16, 2.8), 4, .55)

    with m.art("Poitrine"):
        # deux dalles dressées, fente centrale
        with m.miroir():
            roc(m, "pierre", [((.72, 0, 3.4), .55, .8), ((.95, 0, 4.4), .78, 1.05), ((1.18, 0, 5.4), .98, 1.15), ((1.12, 0, 5.85), .82, .95)], n=10, haut=(0, 1, 0))
            roc(m, "roche", [((1.0, -1.02, 3.75), .34, .14), ((1.3, -1.14, 4.7), .5, .16), ((1.4, -1.1, 5.55), .42, .14)], n=6, haut=(0, 1, 0))
            rune(m, (1.3, -1.34, 4.85), 0, .75)
            rune(m, (1.1, -1.22, 4.0), 3, .45)
            for i, (x, z) in enumerate(((.55, 5.65), (1.85, 5.2), (1.75, 4.2), (.6, 3.55))):
                m.bloc("clair", (x, -.95, z), (.16, .16, .13), bruit=.1, n=6)
            # linteau
        roc(m, "roche", [((-2.3, 0, 5.95), .75, .42), ((-1.1, 0, 6.08), 1.12, .5), ((1.1, 0, 6.08), 1.12, .5), ((2.3, 0, 5.95), .75, .42)], n=10, cote=(0, 1, 0))
        roc(m, "sombre", [((0, .35, 3.4), .42, .5), ((0, .35, 5.7), .6, .55)], n=6, haut=(0, 1, 0))
        # noyau flottant dans la fente et éclats d'énergie
        m.loft([((0, -.75, 3.9), 0, 0), ((0, -.75, 4.65), .52, .48), ((0, -.75, 5.4), 0, 0)], "rune", n=4, debut="pointe", fin="pointe", haut=(0, 1, 0))
        for x, z, r in ((.42, 5.5, .12), (-.45, 3.9, .14), (.4, 3.65, .1), (-.35, 5.35, .09)):
            m.bloc("rune", (x, -.72, z), (r, r, r * 1.5), n=4, k=1)
        mousse(m, (1.75, -.15, 6.45), .85, .75, 1)
        mousse(m, (-1.9, .2, 6.38), .6, .6, 2)
        mousse(m, (-1.35, -.9, 5.85), .5, .28, 3)
        # couronne de cinq pierres levées, sur les épaules et l'arrière
        for k, (x, y, z, h) in enumerate(((-1.9, .1, 6.4, 1.05), (-1.15, .7, 6.4, 1.35), (0, .9, 6.3, 1.65), (1.15, .7, 6.4, 1.35), (1.9, .1, 6.4, 1.05))):
            roc(m, "clair" if k % 2 == 0 else "pierre", [((x, y, z), .28, .26), ((x * 1.04, y * 1.05, z + h * .6), .32, .28), ((x * 1.08, y * 1.1, z + h), .12, .12)], n=7, haut=(0, 1, 0))
            rune(m, (x * 1.04, y * 1.05 - .31, z + h * .55), k, .35)
        # dos
        roc(m, "clair", [((0, 1.05, 3.9), .4, .18), ((0, 1.15, 5.6), .55, .2)], n=6, haut=(0, 1, 0))

    # galets incrustés et touffes de mousse qui pendent
    with m.art("Poitrine"):
        for k, (x, y, z) in enumerate(((-.8, 1.15, 4.3), (.85, 1.1, 5.1), (-1.5, 1.05, 5.4), (1.45, 1.1, 4.2), (0, 1.3, 5.9), (-.5, 1.15, 3.6))):
            m.bloc(("clair", "roche")[k % 2], (x, y, z), (.3, .22, .26), bruit=.14, n=7)
        for x in (-1.7, -.9, .9, 1.7):
            meche(m, "mousse", (x, -.55, 6.45), (0, -.45, -1), .55, .18, .08, n=4)
    with m.miroir():
        for art, x, y, z in (("EpauleG", 2.6, -.75, 6.05), ("CoudeG", 3.25, -.7, 3.85), ("PoingG", 3.9, -1.05, 2.15), ("GenouG", 1.85, -.7, .7)):
            with m.art(art):
                m.bloc("clair", (x, y, z), (.17, .17, .15), bruit=.14, n=7)
                m.bloc("mousse", (x - .25, y + .1, z + .12), (.25, .2, .11), bruit=.14, n=7)
                for d in (-.18, .08):
                    meche(m, "mousse", (x - .25 + d, y - .03, z + .12), (d * .3, -.35, -1), .34, .11, .05, n=4)
    with m.art("Tete"):
        # pierre plate basse, arcade lourde, une grande rune-œil
        roc(m, "pierre", [((0, -.7, 6.3), .78, .62), ((0, -.75, 6.8), 1.0, .78), ((0, -.72, 7.45), .9, .7), ((0, -.65, 7.75), .55, .45)], n=10, haut=(0, 1, 0))
        roc(m, "roche", [((-1.05, -1.4, 7.2), .16, .15), ((-.45, -1.55, 7.38), .28, .24), ((0, -1.58, 7.27), .3, .2), ((.45, -1.55, 7.38), .28, .24), ((1.05, -1.4, 7.2), .16, .15)], n=8, cote=(0, 1, 0))
        m.bloc("sombre", (0, -1.42, 6.86), (.62, .14, .4), n=12)
        m.bloc("rune", (0, -1.52, 6.86), (.43, .12, .29), n=12)
        m.bloc("ivoire", (0, -1.64, 6.86), (.1, .05, .24), n=8)
        roc(m, "roche", [((0, -1.3, 6.28), .5, .2), ((0, -1.38, 6.5), .72, .22)], n=8, haut=(0, 1, 0))
        for x in (-.3, 0, .3):
            tube(m, "sombre", [(x, -1.6, 6.28), (x, -1.62, 6.5)], .04, n=4)
        mousse(m, (.35, -.6, 7.8), .55, .5, 4)

    with m.miroir():
        with m.art("EpauleG"):
            roc(m, "pierre", [((2.75, 0, 4.25), .45, .5), ((2.8, 0, 4.9), .68, .72), ((2.7, 0, 5.75), .76, .8), ((2.55, 0, 6.25), .45, .5)], n=9, haut=(0, 1, 0))
            roc(m, "roche", [((2.78, -.76, 4.6), .3, .12), ((2.74, -.82, 5.7), .42, .14)], n=6, haut=(0, 1, 0))
            rune(m, (2.76, -.98, 5.15), 2, .6)
            mousse(m, (2.6, 0, 6.3), .55, .55, 5)
            m.bloc("rune", (2.25, 0, 5.75), (.3, .2, .2), n=6, bruit=.1)
        with m.art("CoudeG"):
            roc(m, "roche", [((3.2, -.05, 2.75), .55, .6), ((3.18, -.05, 3.3), .66, .7), ((2.95, 0, 4.05), .5, .55)], n=9, haut=(0, 1, 0))
            rune(m, (3.18, -.78, 3.35), 1, .55)
            m.bloc("rune", (2.88, 0, 4.18), (.2, .2, .18), n=6)
        with m.art("PoingG"):
            roc(m, "pierre", [((3.45, -.25, .65), .75, .8), ((3.45, -.3, 1.3), 1.02, 1.05), ((3.4, -.25, 2.25), .95, .95), ((3.3, -.2, 2.55), .6, .6)], n=10, haut=(0, 1, 0))
            for i, x in enumerate((2.85, 3.45, 4.05)):       # doigts de pierre
                roc(m, "clair", [((x, -1.3, .68), .24, .24), ((x, -1.42, 1.2), .27, .28), ((x, -1.2, 1.75), .24, .2)], n=7, haut=(0, 1, 0))
            roc(m, "roche", [((2.55, -.8, 1.9), .26, .26), ((2.75, -1.35, 1.55), .24, .24)], n=7)
            mousse(m, (3.45, -.3, 2.55), .8, .75, 6)
            for x in (3.15, 3.75):
                tube(m, "mousse", [(x, -1.52, .75), (x - .02, -1.6, 1.3), (x, -1.4, 1.85)], .07, n=4)
            m.bloc("rune", (3.22, -.1, 2.68), (.18, .18, .2), n=6)

        with m.art("HancheG"):
            roc(m, "roche", [((1.35, 0, 1.55), .55, .6), ((1.28, 0, 2.1), .68, .75), ((1.1, 0, 2.75), .5, .55)], n=9, haut=(0, 1, 0))
            m.bloc("rune", (1.3, 0, 1.55), (.24, .24, .16), n=6)
        with m.art("GenouG"):
            roc(m, "pierre", [((1.38, 0, .55), .65, .7), ((1.36, -.05, 1.0), .78, .85), ((1.33, 0, 1.5), .55, .6)], n=9, haut=(0, 1, 0))
            roc(m, "clair", [((1.36, -.88, .85), .3, .16), ((1.34, -.82, 1.55), .38, .18)], n=7, haut=(0, 1, 0))
            rune(m, (1.35, -1.06, 1.2), 4, .42)
        with m.art("PiedG"):
            roc(m, "roche", [((1.4, -.2, 0), .82, 1.0), ((1.4, -.2, .4), .86, 1.05), ((1.38, -.05, .75), .6, .7)], n=10, haut=(0, 1, 0))
            for x in (1.0, 1.4, 1.8):
                roc(m, "clair", [((x, -1.15, 0), .18, .22), ((x, -1.1, .34), .15, .18)], n=6, haut=(0, 1, 0))
            mousse(m, (1.65, .2, .78), .4, .4, 7)
    m.fermer()


THEME = "pierre"
COULEURS_EFFET = ((63, 208, 232), (127, 138, 143))
JEU = {"m1": "coup_poing", "allure": "lourd", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
