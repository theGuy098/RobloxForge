"""Griffon bourrasque (fiche 80) : jeune griffon à tête d'aigle blanche, arrière-train de lion, ailes dressées à pointes azur."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "griffon_bourrasque", "Quadrupede", 6, 5000, "rare"
ARTICULATIONS_EN_PLUS = {"AileG": "Poitrine", "AileD": "Poitrine"}
MATIERES = {
    "blanc": {"hex": "#F2EEE3", "matiere": "plume"},
    "fauve": {"hex": "#B8863B", "matiere": "poil"},
    "brun": {"hex": "#6B4A2B", "matiere": "plume"},
    "azur": {"hex": "#3E7CB1", "matiere": "plume"},
    "or": {"hex": "#F4C542", "matiere": "os"},
    "sombre": {"hex": "#2B2620", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF6E0", "matiere": "os"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.2, 2.5)), ("Colonne", (0, .4, 2.6)), ("Poitrine", (0, -.4, 2.8)),
                 ("Cou", (0, -1.0, 3.4)), ("Tete", (0, -1.3, 4.1)), ("Machoire", (0, -1.75, 4.2)), ("Queue1", (0, 1.9, 2.7)), ("Queue2", (0, 2.7, 2.7))):
        m.pivot(n, p)
    m.pivot2("Aile", (.7, -.1, 3.4))

    with m.art("Bassin"):
        L(m, courbe([((0, .4, 2.55), .72, .72), ((0, 1.2, 2.6), .86, .86), ((0, 1.85, 2.6), .55, .6)], k=2), "fauve", n=10)
    with m.art("Colonne"):
        L(m, [((0, -.3, 2.75), .86, .9), ((0, .65, 2.57), .74, .75)], "fauve", n=10, debut="rien", fin="rien")
    with m.art("Poitrine"):
        L(m, courbe([((0, -1.3, 2.95), .6, .7), ((0, -.85, 2.9), 1.0, 1.08), ((0, -.1, 2.75), .9, .95)], k=2), "blanc", n=12)
        # rangs de plumes du poitrail, puis passage au pelage
        for k, (z, y, nb, rx) in enumerate(((3.3, -1.42, 5, .72), (2.85, -1.62, 5, .78), (2.4, -1.5, 4, .62))):
            for i in range(nb):
                t = i / (nb - 1) * 2 - 1
                meche(m, "blanc", (t * rx, y + .42 * t * t, z), (t * .18, -.18, -1), .66, .2, .08, leve=.12, cote=(1, 0, 0))
        for i in range(7):
            a = math.pi * (i / 6)
            meche(m, "blanc", (math.cos(a) * .86, -.35, 2.85 + math.sin(a) * .82), (math.cos(a) * .3, 1, math.sin(a) * .2), .9, .24, .09, leve=.1,
                  cote=(-math.sin(a), 0, math.cos(a)))
    with m.art("Cou"):
        L(m, [((0, -.9, 3.2), .72, .72), ((0, -1.25, 3.75), .6, .6), ((0, -1.4, 4.2), .55, .55)], "blanc", n=10)
        collerette(m, "blanc", (0, -1.12, 3.6), (0, .45, -1), .66, .66, 12, .72, .2, .08, ouverture=.5, leve=.15)
    with m.art("Tete"):
        L(m, courbe([((0, -.75, 4.4), .42, .42), ((0, -1.2, 4.55), .86, .82), ((0, -1.75, 4.55), .83, .76), ((0, -2.15, 4.42), .48, .46)], k=2), "blanc", n=12)
        # bec crochu : cire, crochet
        L(m, courbe([((0, -2.02, 4.45), .42, .36), ((0, -2.5, 4.42), .34, .32), ((0, -2.88, 4.24), .22, .23), ((0, -3.0, 3.9), .09, .1), ((0, -2.94, 3.68), 0, 0)], k=2), "or", n=8, fin="pointe")
        tube(m, "sombre", [(0, -2.93, 3.99), (0, -2.99, 3.86), (0, -2.94, 3.68)], [.1, .09, .01], n=5)
        with m.miroir():
            tube(m, "sombre", [(.18, -2.55, 4.6), (.22, -2.66, 4.56)], .05, n=5)
            m.oeil((.55, -2.12, 4.66), (.55, -.82, .08), .29, .25, incl=.28, iris="or", contour="sombre", pupille="sombre", reflet="ivoire", fente=False)
            tube(m, "brun", [(.1, -2.45, 4.8), (.5, -2.28, 5.06), (.92, -1.72, 5.1), (1.15, -1.15, 5.15)], [.1, .17, .11, .02], n=5)
            # plumes de joue
            for z, lg in ((4.55, .75), (4.25, .65), (3.98, .5)):
                meche(m, "blanc", (.68, -1.35, z), (.4, 1, -.1), lg, .19, .08, leve=.2)
        # huppe : trois plumes dressées à bout azur
        for x, lg, a in ((0, 1.3, 0), (.34, 1.0, .35), (-.34, 1.0, -.35)):
            plume(m, lambda f: "azur" if f.i >= 1 else "blanc", (x, -1.35, 5.2), (a * .6, .55, 1), lg, .23, .08, (1, 0, 0))
    with m.art("Machoire"):
        L(m, [((0, -1.85, 4.18), .34, .14), ((0, -2.35, 4.04), .22, .11), ((0, -2.68, 4.0), .08, .06)], "or", n=8)
        L(m, [((0, -1.8, 4.26), .3, .07), ((0, -2.4, 4.16), .14, .05)], "sombre", n=6)

    with m.miroir():
        with m.art("AileG"):
            epaule, coude, poignet, bout = V((.7, -.1, 3.4)), V((1.55, .25, 4.45)), V((2.45, .4, 5.2)), V((3.5, .55, 5.85))
            tube(m, "brun", [epaule, coude, poignet, bout], [.3, .22, .16, .05], n=7)
            # rémiges (brunes à bout azur), moyennes, couvertures blanches
            ligne = [epaule, coude, poignet, bout]

            def sur(t):
                i = min(2, int(t * 3))
                return ligne[i].lerp(ligne[i + 1], t * 3 - i)
            for i in range(10):
                t = .12 + .88 * i / 9
                d = V((.05 + .95 * t ** 2, .12, -1 + 1.15 * t ** 2)).normalized()
                lg = 1.5 + .85 * math.sin(math.pi * min(1, t * .9))
                plume(m, lambda f: "azur" if f.i >= 1 else "brun", sur(t) + V((0, .08, -.05)), d, lg, .27, .06, d.cross(V((0, 1, 0))))
            for i in range(8):
                t = .08 + .84 * i / 7
                d = V((.1 + .8 * t ** 2, .05, -1 + .9 * t ** 2)).normalized()
                plume(m, "brun", sur(t) + V((0, -.06, .02)), d, 1.15, .26, .07, d.cross(V((0, 1, 0))))
            for i in range(7):
                t = .05 + .8 * i / 6
                d = V((.2 + .7 * t, 0, -1 + .7 * t)).normalized()
                plume(m, "blanc", sur(t) + V((0, -.17, .08)), d, .68, .22, .07, d.cross(V((0, 1, 0))))
        # pattes d'aigle devant
        e, c, p = V((.62, -.95, 2.5)), V((.8, -.8, 1.45)), V((.82, -1.1, .45))
        for n, q in (("EpauleAvG", e), ("CoudeAvG", c), ("PatteAvG", p)):
            m.pivot2(n[:-1], q)
        with m.art("EpauleAvG"):
            L(m, [((.55, -.9, 2.85), .34, .42), ((.72, -.95, 2.2), .42, .46), (c, .27, .27)], "blanc", n=8)
            for x, y in ((.72, -1.34), (1.04, -1.0), (.5, -1.3)):
                meche(m, "blanc", (x, y, 2.0), (0, -.1, -1), .62, .17, .07, leve=.1, cote=(1, 0, 0))
        with m.art("CoudeAvG"):
            L(m, [(c, .25, .25), (p, .2, .2)], "or", n=8)
            for k in (.3, .55, .8):
                q = c.lerp(p, k)
                tube(m, "brun", [q + V((0, .02, .04)), q - V((0, -.02, .04))], .27 - .07 * k, n=8)
        with m.art("PatteAvG"):
            tube(m, "or", [p, (.82, -1.15, .22)], [.22, .24], n=8)
            for dx, dy in ((-.38, -.52), (0, -.68), (.38, -.52), (.05, .45)):
                a = V((.82, -1.15, .24))
                b = a + V((dx, dy, -.08))
                tube(m, "or", [a, a.lerp(b, .55) + V((0, 0, .1)), b], [.17, .14, .12], n=6)
                m.griffe("sombre", b + V((0, 0, .02)), (dx, dy, -.1), .34, .11, chute=.45)
        # pattes de lion derrière
        h, g, j, pa = V((.66, 1.35, 2.35)), V((.82, .95, 1.45)), V((.82, 1.75, .85)), V((.82, 1.45, .25))
        for n, q in (("HancheArG", h), ("GenouArG", g), ("PatteArG", pa)):
            m.pivot2(n[:-1], q)
        with m.art("HancheArG"):
            L(m, [((.6, 1.4, 2.8), .28, .4), ((.75, 1.3, 2.25), .46, .62), (g, .3, .34)], "fauve", n=9)
        with m.art("GenouArG"):
            L(m, [(g, .29, .3), (j, .23, .26), (pa, .2, .2)], "fauve", n=8)
        with m.art("PatteArG"):
            m.patte("fauve", (.82, 1.25, 0), .82, .94, .46, griffes="sombre", doigts=3, gl=.22)

    with m.art("Queue1"):
        L(m, courbe([((0, 1.8, 2.7), .24, .24), ((0, 2.3, 2.6), .18, .18), ((0, 2.75, 2.75), .16, .16)], k=2), "fauve", n=8)
    with m.art("Queue2"):
        L(m, courbe([((0, 2.75, 2.75), .16, .16), ((0, 3.1, 3.15), .14, .14), ((0, 3.25, 3.6), .15, .15)], k=2), "fauve", n=8)
        for dx, dz, lg, r in ((0, 1, 1.2, "azur"), (.45, .75, .95, "blanc"), (-.45, .75, .95, "blanc"), (.25, .45, .8, "brun"), (-.25, .45, .8, "brun")):
            plume(m, lambda f, r=r: "azur" if f.i >= 2 else r, (0, 3.22, 3.52), (dx, .55, dz), lg, .2, .08, (1, 0, 0))
    m.fermer()


THEME = "astral"
COULEURS_EFFET = ((62, 124, 177), (242, 238, 227))
JEU = {"m1": "griffes", "allure": "trot", "cone": {"variante": "onde", "effet": "repousse"}, "charge": {"variante": "plongeon"}}
