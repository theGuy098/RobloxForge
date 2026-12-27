"""Crapaud bûcheron de lave (fiche 65) : salamandre-crapaud trapue, ventre Neon, tablier de cuir, pince de forgeron, crête de flammes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "crapaud_forgeron", "BipedeBestial", 5, 4400, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "rouge": {"hex": "#C8361F", "matiere": "peau"},
    "orange": {"hex": "#FF8A2A", "matiere": "peau"},
    "ventre": {"hex": "#FFD45A", "matiere": "lueur"},
    "feu": {"hex": "#FF8A2A", "matiere": "lueur"},
    "cuir": {"hex": "#4A3A33", "matiere": "cuir"},
    "fer": {"hex": "#8D949E", "matiere": "metal"},
    "sombre": {"hex": "#241A18", "matiere": "cuir"},
    "bouche": {"hex": "#6E1C14", "matiere": "peau"},
    "oeil": {"hex": "#FFD45A", "matiere": "lueur"},
    "ivoire": {"hex": "#FFF0D0", "matiere": "os"},
}


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .1, 1.2)), ("Poitrine", (0, .05, 2.0)), ("Cou", (0, -.1, 3.1)),
                   ("Tete", (0, -.2, 3.5)), ("Machoire", (0, -.1, 3.55))):
        m.pivot(nom, p)
    peau = lambda f: "orange" if f.h < -.45 else "rouge"
    with m.art("Bassin"):
        L(m, [((0, .15, .8), .8, .65), ((0, .15, 1.3), 1.3, 1.05), ((0, .1, 1.9), 1.32, 1.1)], "rouge", n=12, debut="rond")
    with m.art("Poitrine"):
        L(m, [((0, .1, 1.8), 1.3, 1.08), ((0, .08, 2.5), 1.2, 1.0), ((0, 0, 3.2), .95, .8)], "rouge", n=12)
        # ventre lumineux et plaques du poitrail
        L(m, [((0, -.6, 1.0), .7, .4), ((0, -.68, 1.7), 1.1, .52), ((0, -.62, 2.5), 1.05, .5), ((0, -.55, 3.15), .7, .35)], "ventre", n=12)
        # tablier de cuir : bavette, bretelles, poche, clous
        boite(m, "cuir", (0, -1.17, 1.6), (1.6, .16, 1.5), haut=(0, -.14, 1), biseau=.04)
        boite(m, "cuir", (0, -1.2, 2.45), (1.05, .15, .42), biseau=.04)
        boite(m, "sombre", (0, -1.24, 1.35), (.85, .08, .48), biseau=.02)
        boite(m, "sombre", (0, -1.33, 2.18), (1.75, .1, .2), biseau=.02)
        boite(m, "fer", (0, -1.4, 2.18), (.3, .08, .28), biseau=.03)
        with m.miroir():
            tube(m, "cuir", [(.45, -1.2, 2.55), (.78, -1.0, 2.95), (.98, -.4, 3.05), (.9, .4, 2.85)], .09, n=5)
            for x, z in ((.68, 2.55 - .12), (.68, .9), (.32, 1.55)):
                m.bloc("fer", (x, -1.27 - (z - 1.6) * .14, z), (.07, .05, .07), n=6)
        # pustules de braise sur le dos
        for x, y, z, r in ((.75, .95, 2.4, .25), (-.7, 1.0, 1.9, .22), (.3, 1.15, 1.45, .2), (-.45, .98, 2.7, .18)):
            m.bloc("orange", (x, y, z), (r, r * .7, r), n=8)
    # grosse tête large, gueule de crapaud, yeux globuleux
    with m.art("Cou"):
        L(m, [((0, -.05, 2.95), .95, .7), ((0, -.15, 3.45), 1.0, .75)], "orange", n=12)
    gueule(m, [((0, .45, 3.9), .9, .6), ((0, -.2, 4.02), 1.36, .7, .42), ((0, -.9, 3.9), 1.25, .48, .32), ((0, -1.4, 3.82), .82, .28, .22)],
           [((0, .25, 3.35), .8, .3), ((0, -.55, 3.25), 1.14, .26), ((0, -1.28, 3.32), .72, .17)],
           (0, .1, 3.45), .09, lambda f: "bouche" if f.h < -.6 else "rouge", lambda f: "bouche" if f.h > .5 else "orange",
           dents_haut=[(.9, .8, .22), (.66, .92, .18)], dents_bas=[(.78, .85, .24)])
    with m.art("Machoire"):
        L(m, [((0, -.45, 3.17), .9, .22), ((0, -1.0, 3.23), .78, .15)], "orange", n=10)
    with m.art("Tete"):
        with m.miroir():
            m.bloc("rouge", (.72, -.55, 4.45), (.5, .48, .46), n=10)
            m.oeil((.76, -1.02, 4.48), (.22, -.96, .12), .31, .28, incl=.18)
            tube(m, "sombre", [(.34, -1.05, 4.76), (.76, -1.1, 4.92), (1.16, -.8, 4.82)], [.08, .13, .07], n=5)
            m.bloc("sombre", (.22, -1.42, 4.02), (.09, .06, .06), n=6)
            for p, r in (((1.18, -.25, 4.05), .17), ((1.05, .2, 4.3), .14), ((.55, .1, 4.55), .16)):
                m.bloc("orange", p, (r, r, r * .8), n=8)
        # crête de cinq flammes
        for y, z, h, r in ((-.35, 4.6, .6, .2), (.0, 4.62, .95, .27), (.38, 4.45, 1.0, .28), (.68, 4.1, .8, .24), (.95, 3.55, .65, .2)):
            d = V((0, .5 + .4 * (y > .5), 1)).normalized()
            base = V((0, y, z - .15))
            m.loft([(base, r * .6, r), (base + d * h * .4, r * .75, r * 1.15), (base + d * h * .7 + V((0, -.08, 0)), r * .4, r * .6)], "feu", n=6, debut="rien", fin="rien")
            m.loft([(base + d * h * .7 + V((0, -.08, 0)), r * .4, r * .6), (base + d * h * 1.15 + V((0, .08, 0)), 0, 0)], "ventre", n=6, debut="rien", fin="pointe")
    # queue à flamme
    with m.art("Bassin"):
        tube(m, "rouge", [(0, .9, 1.25), (0, 1.75, .75), (0, 2.5, .6), (0, 3.0, .85)], [.52, .4, .28, .16], n=10)
        tube(m, "orange", [(0, .95, .9), (0, 1.75, .48), (0, 2.5, .43)], [.28, .24, .15], n=7)
        b = V((0, 3.0, .85))
        m.bloc("feu", b, (.3, .3, .3), n=8)
        for d, h, r in (((0, .4, 1), .95, .25), ((.55, .5, .7), .55, .15), ((-.55, .5, .7), .55, .15)):
            m.griffe("feu", b, d, h, r)
        m.griffe("ventre", b + V((0, .05, .15)), (0, .3, 1), .6, .15)
    # bras courts, pattes larges
    for c, s in (("G", 1), ("D", -1)):
        epaule, coude, main = (s * 1.25, -.05, 2.75), (s * 1.78, -.2, 2.15), (s * 1.95, -.85, 2.0)
        bras(m, c, epaule, coude, main, (.42, .32, .28), ("rouge", "rouge"))
        with m.art("Coude" + c):
            tube(m, "cuir", [V(coude).lerp(V(main), .45), V(coude).lerp(V(main), .85)], .34, n=10, debut="plat", fin="plat")
        with m.art("Main" + c):
            if c == "G":
                main_ouverte(m, "orange", main, (.25, -.85, -.3), (.3, 0, 1), .34, doigts=3)
            else:
                poing(m, "orange", (-2.0, -1.05, 2.0), (0, 0, 1), (-.1, -1, 0), .36)
        jambe(m, c, (s * .75, .1, 1.25), (s * 1.15, -.35, .8), (s * 1.1, .0, .35), (.55, .4, .26), ("rouge", "rouge", "orange"), (.45, .95, .38))
        with m.art("Pied" + c):
            for k in (-1, 0, 1):
                m.bloc("orange", (s * 1.1 + k * .3, -.68, .15), (.17, .22, .15), n=8)
    # pince de forgeron tenue debout
    with m.art("MainD"):
        x, y = -2.05, -1.2
        piv = V((x, y, 3.05))
        for s in (-1, 1):
            tube(m, "sombre", [(x + s * .3, y, .75), (x + s * .24, y, 1.1), (x + s * .11, y, 2.2), piv], [.09, .1, .1, .12], n=8, cote=(0, 1, 0))
            tube(m, "fer", [piv, (x - s * .28, y, 3.3), (x - s * .42, y, 3.7), (x - s * .12, y, 4.05)], [.13, .13, .12, .1], n=8, cote=(0, 1, 0), fin="plat")
            boite(m, "fer", (x - s * .1, y, 4.05), (.14, .28, .36), biseau=.03)
        m.bloc("fer", piv, (.18, .2, .18), n=8)
        m.bloc("feu", (x, y, 4.05), (.14, .14, .16), n=7)


THEME = "feu"
JEU = {"m1": "pince", "allure": "lourd", "cone": {"variante": "jet", "effet": "brulure"}, "charge": {"variante": "bond"}}
