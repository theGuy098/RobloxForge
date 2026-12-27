"""Têtard vaseux (fiche 85, sans image) : boule à deux pattes, grande gueule, yeux orange saillants à paupières, nageoire déchirée, sac de gorge luisant."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "tetard_vaseux", "BipedeBestial", 3.5, 4100, "commun"
ARTICULATIONS_EN_PLUS = {"Queue1": "Bassin", "Queue2": "Queue1"}
MATIERES = {
    "fonce": {"hex": "#4C6B3C", "matiere": "peau"},
    "vert": {"hex": "#7FA650", "matiere": "peau"},
    "sac": {"hex": "#C9D66B", "matiere": "lueur"},
    "levre": {"hex": "#C9D66B", "matiere": "peau"},
    "brun": {"hex": "#5B4632", "matiere": "os"},
    "ivoire": {"hex": "#E9F0C4", "matiere": "os"},
    "oeil": {"hex": "#FF7A45", "matiere": "peau"},
    "bouche": {"hex": "#4A2A2A", "matiere": "peau"},
    "sombre": {"hex": "#20201C", "matiere": "cuir"},
}


def haut(f):
    return "fonce" if f.h > .35 else "vert"


def bas(f):
    return "levre" if f.h < .2 else "vert"


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .3, 1.1)), ("Poitrine", (0, .1, 1.5)), ("Cou", (0, -.1, 1.8)),
                 ("Tete", (0, -.2, 1.95)), ("Machoire", (0, .1, 1.55)), ("Queue1", (0, 1.15, 1.4)), ("Queue2", (0, 2.1, 1.4))):
        m.pivot(n, p)
    for n, p in (("Epaule", (1.15, -.1, 1.45)), ("Coude", (1.45, -.25, 1.15)), ("Main", (1.6, -.4, .9)),
                 ("Hanche", (.8, .2, 1.0)), ("Genou", (1.15, -.1, .65)), ("Pied", (1.1, -.1, .25))):
        m.pivot2(n, p)
    with m.art("Bassin"):
        L(m, courbe([((0, 1.35, 1.45), .45, .45), ((0, .95, 1.5), 1.05, .95), ((0, .4, 1.55), 1.3, 1.15), ((0, -.1, 1.6), 1.3, 1.15)], k=2), haut, n=10)
        L(m, [((0, .8, .75), .7, .3), ((0, 0, .7), .9, .35), ((0, -.6, .8), .6, .25)], "levre", n=8)
    with m.art("Cou"):
        L(m, [((0, -.1, 1.9), 1.2, .8), ((0, -.4, 2.0), 1.2, .75)], haut, n=10)
    # tête : dôme large, gueule fendue d'une joue à l'autre
    with m.art("Tete"):
        L(m, courbe([((0, .15, 2.1), 1.15, .75, .5), ((0, -.5, 2.15), 1.38, .72, .42), ((0, -1.05, 1.98), 1.22, .52, .28), ((0, -1.42, 1.85), .7, .26, .13)], k=2), haut, n=10)
        L(m, [((0, -.2, 1.68), 1.0, .1), ((0, -.9, 1.66), 1.05, .09), ((0, -1.32, 1.72), .55, .06)], "bouche", n=8)
        tube(m, "levre", [(-1.3, -.35, 1.75), (-1.05, -1.05, 1.73), (-.45, -1.45, 1.75), (.45, -1.45, 1.75), (1.05, -1.05, 1.73), (1.3, -.35, 1.75)], .14)
        for x, y in ((.25, -1.42), (.62, -1.32), (.95, -1.07), (1.15, -.72)):
            with m.miroir():
                m.crocs("ivoire", [(x, y, 1.66)], (0, 0, -1), .3, .09)
        with m.miroir():
            c = V((.78, -.68, 2.82))
            m.bloc("fonce", c + V((0, .12, -.08)), (.5, .45, .42), n=8)
            m.bloc("ivoire", c, (.42, .4, .42), n=10)
            m.bloc("oeil", c + V((0, -.3, 0)), (.29, .14, .3), n=10)
            m.bloc("sombre", c + V((-.02, -.43, 0)), (.12, .06, .2), n=8)
            m.bloc("ivoire", c + V((.1, -.48, .12)), (.06, .03, .06), n=4)
            tube(m, "vert", [c + V((-.45, -.12, .18)), c + V((0, -.3, .38)), c + V((.45, -.08, .2))], [.09, .16, .09])
            m.bloc("sombre", (.2, -1.42, 2.12), (.07, .07, .05))
            for p, r in (((1.0, -.1, 2.55), .14), ((1.28, -.45, 2.2), .1)):
                m.bloc("levre", p, (r, r, r), n=5)
        for p, r in (((.3, .2, 2.85), .17), ((-.55, .45, 2.65), .13)):
            m.bloc("levre", p, (r, r, r), n=5)
    with m.art("Machoire"):
        L(m, courbe([((0, .1, 1.3), 1.05, .4), ((0, -.6, 1.15), 1.18, .3, .4), ((0, -1.15, 1.18), .95, .22, .3), ((0, -1.45, 1.28), .45, .12, .14)], k=2), bas, n=10)
        tube(m, "levre", [(-1.22, -.35, 1.55), (-.98, -1.02, 1.36), (-.42, -1.4, 1.34), (.42, -1.4, 1.34), (.98, -1.02, 1.36), (1.22, -.35, 1.55)], .12)
        L(m, [((0, -.1, 1.55), 1.05, .22), ((0, -.75, 1.48), 1.05, .2), ((0, -1.22, 1.46), .7, .13)], "bouche", n=8)
        L(m, [((0, -.6, 1.46), .35, .07), ((0, -1.1, 1.44), .42, .1), ((0, -1.42, 1.4), .2, .06)], "oeil", n=8)
        with m.miroir():
            for x, y in ((.45, -1.37), (.85, -1.13)):
                m.crocs("ivoire", [(x, y - .04, 1.4)], (0, 0, 1), .25, .08)
        # sac de gaz sous la gorge
        L(m, courbe([((0, -.4, 1.0), .45, .22), ((0, -.9, .85), .78, .45), ((0, -1.35, .92), .6, .36), ((0, -1.55, 1.05), .22, .15)], k=2), "sac", n=10)
        for x in (-.4, .4):
            tube(m, "vert", [(x, -.5, 1.22), (x * 1.35, -1.2, 1.2), (x * 1.2, -1.55, .9), (x * .8, -1.2, .48)], .05, n=5)
    # nageoire dorsale déchirée, trois rayons
    with m.art("Poitrine"):
        m.plaque("fonce", [(0, -.05, 2.75), (0, .05, 3.6), (0, .35, 3.1), (0, .65, 3.5), (0, .75, 2.95), (0, 1.3, 3.05), (0, 1.15, 2.45), (0, 1.55, 2.2), (0, 1.0, 1.95)], .1)
        for a, b in (((0, 0, 2.7), (0, .05, 3.68)), ((0, .35, 2.6), (0, .68, 3.56)), ((0, .7, 2.3), (0, 1.36, 3.1))):
            tube(m, "brun", [a, b], [.11, .03])
    # queue en rame
    with m.art("Queue1"):
        L(m, [((0, 1.0, 1.45), .55, .55), ((0, 1.6, 1.4), .3, .42), ((0, 2.15, 1.4), .2, .34)], "vert", n=8)
    with m.art("Queue2"):
        L(m, [((0, 2.05, 1.4), .2, .34), ((0, 2.6, 1.55), .14, .55), ((0, 3.0, 1.7), .08, .42), ((0, 3.2, 1.8), .02, .1)], "vert", n=8)
        m.plaque("levre", [(0, 2.1, 1.7), (0, 2.6, 2.3), (0, 3.15, 2.2), (0, 3.0, 1.8)], .08)
        m.plaque("levre", [(0, 2.15, 1.1), (0, 2.6, .9), (0, 3.0, 1.15), (0, 2.7, 1.3)], .08)
    with m.miroir():
        # petites nageoires de côté, qui font office de bras
        with m.art("EpauleG"):
            L(m, [((1.05, -.1, 1.5), .22, .28), ((1.45, -.25, 1.18), .14, .18)], "fonce", n=6)
        with m.art("CoudeG"):
            L(m, [((1.43, -.24, 1.2), .14, .18), ((1.6, -.4, .92), .09, .14)], "vert", n=6)
        with m.art("MainG"):
            m.plaque("levre", [(1.55, -.35, 1.05), (1.95, -.5, .95), (1.8, -.6, .75), (1.9, -.75, .55), (1.55, -.6, .68)], .07)
        with m.art("HancheG"):
            L(m, [((.7, .2, 1.1), .42, .45), ((1.15, -.1, .65), .3, .3)], "vert", n=7)
        with m.art("GenouG"):
            L(m, [((1.15, -.1, .7), .29, .29), ((1.1, -.1, .25), .22, .22)], "fonce", n=7)
        with m.art("PiedG"):
            L(m, [((1.1, .1, .2), .3, .2), ((1.12, -.3, .18), .36, .16)], "vert", n=6)
            bouts = [(.6, -.95, .1), (1.2, -1.15, .1), (1.8, -.85, .1)]
            for b in bouts:
                tube(m, "vert", [(1.11, -.3, .18), b], [.15, .1], n=5)
                m.bloc("levre", b, (.14, .14, .1), n=5)
            m.plaque("fonce", [(1.11, -.3, .09), bouts[0], (.95, -.8, .09), bouts[1], (1.45, -.75, .09), bouts[2]], .06, normale=(0, 0, 1))


THEME = "poison"
JEU = {"m1": "crachat", "allure": "bondissant", "cone": {"variante": "jet", "effet": "poison"}, "charge": {"variante": "bond"}}
