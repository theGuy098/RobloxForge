"""Magmaroc (fiche 01) : golem de basalte voûté en V, fissures de lave, poings énormes, trois cheminées dans le dos."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "magmaroc", "Massif", 9, 7200, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "roc": {"hex": "#5C4644", "matiere": "pierre"},
    "clair": {"hex": "#735A52", "matiere": "pierre"},
    "noir": {"hex": "#2E2427", "matiere": "pierre"},
    "rouille": {"hex": "#8C2F1B", "matiere": "pierre"},
    "lave": {"hex": "#FF5A1F", "matiere": "lueur"},
    "or": {"hex": "#FFB627", "matiere": "lueur"},
    "os": {"hex": "#D9C7B0", "matiere": "os"},
}


def fissure(m, pts, r=.11, dirn=(0, 1, 0), role="lave"):
    """Trace de lave collée à la peau : points (x, y, z) projetés le long de dirn."""
    d = V(dirn).normalized()
    suite = []
    r *= .82
    for a, b in zip(pts, pts[1:]):
        for k in range(4):
            q = V(a).lerp(V(b), k / 4)
            t = sur_peau(m, q - d * 6, d)
            if t:
                suite.append(t[0] - d * r * .35)
    t = sur_peau(m, V(pts[-1]) - d * 6, d)
    if t:
        suite.append(t[0] - d * r * .35)
    if len(suite) > 1:
        tube(m, role, suite, [r * .5] + [r] * (len(suite) - 2) + [r * .3], n=4)


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .1, 2.8)), ("Poitrine", (0, .1, 3.6)), ("Tete", (0, -1.1, 6.3))):
        m.pivot(nom, p)
    for nom, p in (("Epaule", (2.5, 0, 6.3)), ("Coude", (3.45, -.1, 4.5)), ("Poing", (3.75, -.45, 2.4)),
                   ("Hanche", (1.05, .1, 2.7)), ("Genou", (1.35, -.05, 1.6)), ("Pied", (1.5, .1, .6))):
        m.pivot2(nom, p)
    # torse : gros rocher en trapèze, dos bossu
    with m.art("Poitrine"):
        L(m, [((0, .1, 3.2), .95, .8), ((0, 0, 4.0), 1.45, 1.05), ((0, -.1, 5.2), 2.4, 1.55), ((0, .15, 6.3), 2.5, 1.6), ((0, .35, 7.1), 1.7, 1.15)],
          lambda f: "roc", n=10, debut="plat", fin="plat", bruit=.05, cote=(1, 0, 0))
        with m.miroir():
            m.bloc("clair", (1.15, -1.25, 5.8), (1.15, .7, .85), n=7, bruit=.09)
            m.bloc("roc", (.62, -1.05, 4.35), (.62, .55, .5), n=6, bruit=.09)
            m.bloc("noir", (.55, -.85, 3.55), (.6, .55, .42), n=6, bruit=.09)
            m.bloc("noir", (1.7, .7, 5.2), (.9, 1.0, 1.0), n=7, bruit=.1)
            m.bloc("noir", (1.0, 1.35, 6.2), (.95, .7, .95), n=7, bruit=.1)
        m.bloc("noir", (0, 1.2, 4.6), (1.1, .75, .9), n=7, bruit=.1)
        # fissure en Y sur le poitrail, plus les craquelures
        fissure(m, [(-1.6, 0, 6.75), (-.7, 0, 6.05), (0, 0, 5.35), (-.08, 0, 4.7), (.05, 0, 4.0), (0, 0, 3.35)], .2)
        fissure(m, [(1.6, 0, 6.75), (.7, 0, 6.05), (0, 0, 5.35)], .2)
        fissure(m, [(-.08, 0, 4.7), (-.75, 0, 4.85), (-1.45, 0, 5.15), (-2.0, 0, 5.0)], .1)
        fissure(m, [(.05, 0, 4.1), (.8, 0, 4.0), (1.3, 0, 4.45)], .1)
        fissure(m, [(1.0, 0, 5.75), (1.55, 0, 5.4), (2.1, 0, 5.6)], .09)
        for s in (-1, 1):
            fissure(m, [(s * .3, 0, 6.3), (s * 1.0, 0, 5.3), (s * 1.6, 0, 4.7), (s * 2.0, 0, 4.2)], .11, (0, -1, 0))
        fissure(m, [(0, 0, 6.0), (.2, 0, 5.2), (-.15, 0, 4.4), (0, 0, 3.6)], .14, (0, -1, 0))
        # cratère incandescent au sommet du dos
        revolution(m, ["noir", "clair", "noir", "lave"], [(1.15, 0), (1.0, .55), (.62, .55), (.5, .15), (0, .15)], n=9, centre=(0, .1, 6.95))
        # trois cheminées en éventail
        for x, a, h, r in ((0, 0, 2.3, .6), (1.15, .34, 1.9, .5), (-1.15, -.34, 1.9, .5)):
            axe = V((math.sin(a), .22, math.cos(a))).normalized()
            base = V((x, 1.15, 6.55))
            revolution(m, ["noir", "roc", "clair", "noir", "lave"], [(r * 1.25, 0), (r, h * .55), (r * .82, h - .2), (r * .86, h), (r * .55, h), (0, h - .25)],
                       n=8, axe=axe, centre=base)
            m.bloc("or", base + axe * (h - .12), (r * .32, r * .32, r * .2), n=5)
    # tête enfoncée, sourcil lourd, mâchoire carrée à crocs
    with m.art("Tete"):
        L(m, [((0, -.8, 6.55), .75, .65), ((0, -1.55, 6.65), .92, .78), ((0, -2.0, 6.65), .72, .6)], "clair", n=8, debut="plat", fin="plat", exposant=.75)
        boite(m, "noir", (0, -2.2, 6.28), (1.2, .16, .56), biseau=.04)
        boite(m, "lave", (0, -2.29, 6.28), (1.0, .08, .3), biseau=.02)
        boite(m, "roc", (0, -1.95, 5.82), (1.6, .8, .46), biseau=.14)
        with m.miroir():
            m.bloc("roc", (.5, -2.02, 7.02), (.56, .34, .24), n=6, bruit=.06, axe=(1, 0, .42))
            face(m, "noir", [(.1, -2.09, 6.55), (.82, -2.09, 6.72), (.82, -2.09, 6.98), (.1, -2.09, 6.72)], (0, -1, 0))
            face(m, "or", [(.17, -2.13, 6.62), (.5, -2.13, 6.6), (.76, -2.13, 6.84), (.2, -2.13, 6.74)], (0, -1, 0))
            m.griffe("os", (.38, -2.34, 6.0), (.05, -.08, 1), .48, .14)
            m.griffe("os", (.13, -2.32, 6.48), (0, -.05, -1), .2, .08)
            m.bloc("roc", (.82, -1.6, 6.3), (.3, .45, .5), n=6, bruit=.08)
        m.bloc("noir", (0, -2.08, 6.72), (.14, .14, .2), n=5)
        m.bloc("clair", (0, -1.4, 7.3), (.6, .6, .3), n=7, bruit=.08)
    # ceinture de pierres taillées et gemme
    with m.art("Bassin"):
        L(m, [((0, .1, 2.35), 1.15, .8), ((0, .05, 2.9), 1.45, .95), ((0, .05, 3.35), 1.15, .8)], "noir", n=10, debut="plat", fin="plat")
        for k in range(10):
            a = k / 10 * math.tau
            boite(m, "rouille", (1.42 * math.sin(a), .05 - .95 * math.cos(a), 2.95), (.66, .3, .55), avant=(math.sin(a), -math.cos(a), 0), biseau=.08)
        m.bloc("or", (0, -1.1, 2.9), (.34, .2, .4), n=6)
        boite(m, "roc", (0, -.9, 2.3), (.8, .4, .7), biseau=.14)
    with m.miroir():
        # épaulières hérissées de prismes
        with m.art("EpauleG"):
            m.bloc("roc", (3.0, .05, 6.65), (1.35, 1.3, 1.15), n=8, bruit=.11, axe=(.6, 0, .8))
            boite(m, "clair", (3.25, -.75, 6.75), (1.3, .8, 1.1), haut=(.45, 0, 1), biseau=.2)
            boite(m, "noir", (2.9, .9, 6.5), (1.3, .8, 1.2), haut=(.3, 0, 1), biseau=.2)
            for p, d, h in (((3.2, -.05, 7.55), (.25, 0, 1), .7), ((3.85, -.1, 7.1), (.8, -.1, .65), .6), ((3.0, .75, 7.3), (.1, .5, 1), .6)):
                tube(m, "rouille", [p, V(p) + V(d).normalized() * h * .55], [.4, .28], n=5, debut="rien", fin="rien")
                tube(m, "noir", [V(p) + V(d).normalized() * h * .55, V(p) + V(d).normalized() * h], [.28, 0], n=5, debut="rien", fin="pointe")
            fissure(m, [(2.6, 0, 7.2), (3.15, 0, 6.75), (3.0, 0, 6.2)], .11)
            fissure(m, [(3.15, 0, 6.75), (3.85, 0, 6.55)], .09)
            L(m, [((2.55, 0, 6.3), .8, .8), ((3.1, -.05, 5.5), .7, .7), ((3.45, -.1, 4.55), .6, .6)], "noir", n=7, bruit=.07)
        with m.art("CoudeG"):
            revolution(m, "lave", [(0, -.28), (.74, -.18), (.8, 0), (.74, .18), (0, .28)], n=9, axe=(.2, -.15, 1), centre=(3.45, -.1, 4.5))
            L(m, [((3.45, -.1, 4.5), .68, .68), ((3.58, -.22, 3.9), 1.02, 1.05), ((3.72, -.4, 2.85), 1.08, 1.12), ((3.75, -.45, 2.4), .72, .75)],
              "roc", n=6, debut="plat", fin="plat", bruit=.04, cote=(1, 0, 0))
            boite(m, "clair", (4.35, -.3, 3.5), (.6, 1.1, 1.3), haut=(-.15, .1, 1), biseau=.16)
            fissure(m, [(3.35, 0, 4.2), (3.75, 0, 3.6), (3.45, 0, 3.0), (3.7, 0, 2.55)], .12)
            fissure(m, [(3.75, 0, 3.6), (4.25, 0, 3.35)], .09)
        with m.art("PoingG"):
            m.bloc("noir", (3.82, -.35, 1.65), (1.12, 1.05, .9), n=8, bruit=.07, axe=(0, 0, 1))
            boite(m, "roc", (3.85, -.55, 2.05), (2.0, 1.55, .65), biseau=.2)
            for k in range(4):
                x = 3.82 + (k - 1.5) * .54
                boite(m, "clair", (x, -1.35, 1.6), (.48, .6, .66), biseau=.13)
                boite(m, "roc", (x, -1.28, .92), (.46, .62, .66), biseau=.13)
                boite(m, "roc", (x, -.7, .62), (.45, .7, .45), biseau=.11)
                m.bloc("or", (x, -1.66, 1.27), (.19, .07, .07), n=4)
            boite(m, "clair", (2.75, -1.0, 1.35), (.55, .9, .65), haut=(.35, -.2, 1), biseau=.15)
            fissure(m, [(3.3, 0, 2.3), (3.8, 0, 2.05), (4.4, 0, 2.25)], .08)
        # jambes courtes, pieds à trois orteils
        with m.art("HancheG"):
            L(m, [((.95, .1, 2.75), .6, .6), ((1.2, .05, 2.2), .68, .72), ((1.35, -.05, 1.6), .52, .55)], "noir", n=7, bruit=.07)
        with m.art("GenouG"):
            m.bloc("clair", (1.38, -.55, 1.65), (.48, .35, .4), n=6, bruit=.07)
            L(m, [((1.35, -.05, 1.7), .55, .6), ((1.45, 0, 1.15), .78, .85), ((1.5, .1, .5), .62, .68)], "roc", n=6, debut="plat", fin="plat", bruit=.05)
            fissure(m, [(1.3, 0, 1.45), (1.6, 0, 1.1), (1.45, 0, .8)], .09)
        with m.art("PiedG"):
            boite(m, "roc", (1.55, -.1, .38), (1.6, 1.6, .76), biseau=.2)
            for k in (-1, 0, 1):
                boite(m, "noir", (1.55 + k * .52, -1.05, .25), (.46, .65, .5), biseau=.13)


THEME = "feu"
JEU = {"m1": "coup_poing", "allure": "lourd", "cone": {"variante": "onde", "effet": "brulure"}, "charge": {"variante": "ruee"}}
