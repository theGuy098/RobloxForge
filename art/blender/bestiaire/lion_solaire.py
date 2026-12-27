"""Lion solaire Aurion (fiche 136, élite) : grand lion d'or, crinière en rayons de soleil (détail signature), poitrail blanc et or à gemme, queue au soleil."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "lion_solaire", "Quadrupede", 5.5, 6000, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "or": {"hex": "#F5B82E", "matiere": "poil"},
    "roux": {"hex": "#D9771E", "matiere": "poil"},
    "brun": {"hex": "#8C3F12", "matiere": "poil"},
    "creme": {"hex": "#FFF1C2", "matiere": "poil"},
    "blanc": {"hex": "#FFFFFF", "matiere": "metal"},
    "metal": {"hex": "#F5B82E", "matiere": "metal"},
    "rayon": {"hex": "#D9771E", "matiere": "poil"},
    "feu": {"hex": "#FFD45A", "matiere": "lueur"},
    "cyan": {"hex": "#5FD8FF", "matiere": "lueur"},
    "sombre": {"hex": "#3B1A08", "matiere": "cuir"},
    "ivoire": {"hex": "#FFFFFF", "matiere": "os"},
}

TETE = V((0, -1.95, 3.75))


def corps(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.5, 2.6)), ("Colonne", (0, .5, 2.6)), ("Poitrine", (0, -.5, 2.7)), ("Cou", (0, -1.1, 3.2))):
        m.pivot(n, p)
    L(m, courbe([((0, 2.15, 2.6), .5, .55), ((0, 1.55, 2.62), .95, .9), ((0, .5, 2.5), .85, .82), ((0, -.55, 2.72), 1.12, 1.08), ((0, -1.2, 2.85), .8, .85)], 2),
      lambda f: "creme" if f.h < -.55 else "or", n=12, arts=["Bassin", "Bassin", "Bassin", "Colonne", "Colonne", "Poitrine", "Poitrine", "Poitrine"], cote=(1, 0, 0))
    with m.art("Cou"):
        L(m, [((0, -.95, 2.95), .8, .8), ((0, -1.7, 3.55), .65, .65)], "roux", n=10, cote=(1, 0, 0))
    # plaques gravées de l'échine
    for art, y, z, w in (("Poitrine", -.45, 3.82, .52), ("Colonne", .3, 3.4, .42), ("Colonne", .95, 3.42, .45), ("Bassin", 1.6, 3.55, .48)):
        with m.art(art):
            m.plaque("metal", [(-w, y - .15, z - .2), (0, y - .38, z + .02), (w, y - .15, z - .2), (w * .7, y + .28, z - .1), (0, y + .42, z + .08), (-w * .7, y + .28, z - .1)], .14)
            tube(m, "brun", [(-w * .5, y + .08, z), (0, y - .14, z + .13), (w * .5, y + .08, z)], .045, n=4)
            m.bloc("cyan" if art == "Poitrine" else "feu", (0, y + .14, z + .12), (.1, .12, .09), n=6)


def poitrail(m):
    with m.art("Poitrine"):
        m.plaque("blanc", [(-.82, -1.72, 2.95), (-.45, -1.98, 3.08), (.45, -1.98, 3.08), (.82, -1.72, 2.95), (.55, -1.86, 2.15), (0, -1.98, 1.72), (-.55, -1.86, 2.15)], .24)
        tube(m, "metal", [(-.86, -1.76, 2.98), (-.57, -1.92, 2.14), (0, -2.05, 1.68), (.57, -1.92, 2.14), (.86, -1.76, 2.98)], .1, n=5, cote=(0, 1, 0))
        c = V((0, -2.13, 2.45))
        m.bloc("metal", c, (.38, .14, .38), n=8)
        m.bloc("cyan", c + V((0, -.13, 0)), (.22, .1, .25), n=6)
        with m.miroir():
            tube(m, "metal", [(.8, -1.74, 2.95), (1.14, -.9, 3.2), (.95, -.1, 3.45)], .1, n=5)
            m.bloc("blanc", (1.02, -1.2, 3.05), (.24, .48, .45), n=8)
            m.bloc("metal", (1.2, -1.2, 3.05), (.12, .25, .25), n=6)


def tete(m):
    m.pivot("Tete", (0, -1.55, 3.6))
    m.pivot("Machoire", (0, -2.2, 3.35))
    with m.art("Tete"):
        L(m, courbe([((0, -1.3, 3.75), .65, .65), ((0, -1.85, 3.85), .88, .82), ((0, -2.35, 3.9), .8, .68), ((0, -2.62, 3.82), .5, .45)], 2), "or", n=12, cote=(1, 0, 0))
        # museau large et noble, truffe brune
        L(m, [((0, -2.35, 3.55), .55, .36), ((0, -2.9, 3.52), .5, .33), ((0, -3.12, 3.5), .36, .24)], "creme", n=10, cote=(1, 0, 0))
        L(m, [((0, -2.45, 3.98), .25, .2), ((0, -3.0, 3.78), .24, .16)], "or", n=8, cote=(1, 0, 0))
        m.plaque("sombre", [(-.27, -3.17, 3.78), (.27, -3.17, 3.78), (.1, -3.2, 3.57), (-.1, -3.2, 3.57)], .12)
        tube(m, "sombre", [(0, -3.2, 3.6), (0, -3.19, 3.38)], .035, n=4)
        with m.miroir():
            tube(m, "sombre", [(0, -3.19, 3.39), (.2, -3.13, 3.28), (.42, -2.93, 3.36)], .04, n=4)
            m.oeil((.4, -2.66, 4.05), (.28, -1, .05), .25, .17, incl=.3, iris="cyan", contour="sombre", pupille="sombre", reflet="ivoire")
            tube(m, "brun", [(.12, -2.76, 4.2), (.4, -2.76, 4.36), (.72, -2.5, 4.4)], [.09, .12, .05], n=5)
            # oreilles rondes
            m.bloc("or", (.7, -1.85, 4.62), (.3, .17, .32), n=8)
            m.bloc("brun", (.7, -2.0, 4.62), (.17, .08, .19), n=7)
            m.crocs("ivoire", [(.24, -2.98, 3.3)], (0, -.1, -1), .24, .07)
            m.bloc("sombre", (.3, -3.11, 3.55), (.03, .03, .03), n=4)
    with m.art("Machoire"):
        L(m, [((0, -2.1, 3.25), .48, .22), ((0, -2.65, 3.16), .42, .18), ((0, -2.95, 3.18), .26, .14)], "creme", n=8, cote=(1, 0, 0))
        m.bloc("brun", (0, -2.55, 2.96), (.26, .28, .17), n=7)


def criniere(m):
    """Deux cercles de rayons de soleil autour du visage, plats dans le plan de face."""
    with m.art("Tete"):
        c = V((0, -1.62, 3.72))
        L(m, [(c + V((0, -.12, 0)), 1.12, 1.1), (c + V((0, .25, 0)), 1.15, 1.12), (c + V((0, .7, -.1)), .75, .75)], "roux", n=16, cote=(1, 0, 0))
        for rang, (nb, r0, L1, larg, y, role, dec) in enumerate(((14, .8, 1.3, .29, .12, "rayon", 0.0), (14, .8, .85, .24, -.2, "or", .5))):
            for k in range(nb):
                a = math.pi / 2 + (k + dec) / nb * math.tau
                d = V((math.cos(a), 0, math.sin(a)))
                t = V((-math.sin(a), 0, math.cos(a)))
                lg = L1 * (1.0 if d.z > -.5 else .72)
                b = c + d * r0 + V((0, y, 0))
                m.loft([(b - d * .15, larg * .8, .13), (b + d * lg * .4, larg, .13), (b + d * lg + V((0, .1, 0)), 0, 0)], role, n=4, debut="plat", fin="pointe", cote=t)
                if rang == 0:
                    m.loft([(b + d * lg * .45 + V((0, -.12, 0)), larg * .35, .05), (b + d * lg * .93 + V((0, -.01, 0)), 0, 0)], "feu", n=4, debut="plat", fin="pointe", cote=t)
        # collier doré entre visage et crinière
        tube(m, "metal", [c + V((1.02 * math.cos(a), -.32, 1.0 * math.sin(a))) for a in [math.pi * (.5 + k / 9) for k in range(-4, 5)]], .07, n=4, cote=(0, 1, 0))
        m.bloc("metal", (0, -2.45, 4.62), (.2, .1, .22), n=6)
        m.bloc("feu", (0, -2.55, 4.62), (.1, .06, .13), n=6)


def pattes(m):
    jambe_avant(m, (.8, -.85, 2.7), (.95, -.75, 1.55), (.95, -1.0, .6), (.52, .4, .33), ("or", "or", "creme"), (.5, .65, .48, .22), griffes="ivoire")
    jambe_arriere(m, (.75, 1.45, 2.6), (.92, 1.0, 1.65), (.9, 1.9, 1.05), (.9, 1.6, .55), (.66, .4, .3, .27), ("or", "or", "creme"), (.45, .6, .45, .2), griffes="ivoire")
    with m.miroir():
        for art, z, y, r in (("CoudeAv", 1.05, -.9, .45), ("PatteAr", .75, 1.68, .34)):
            with m.art(art + "G"):
                x = .95 if art == "CoudeAv" else .9
                m.loft([(V((x, y, z - .14)), r, r), (V((x, y, z + .14)), r, r)], "metal", n=8, debut="plat", fin="plat")
                m.bloc("cyan" if art == "CoudeAv" else "blanc", (x, y - r, z), (.12, .08, .13), n=6)
        with m.art("EpauleAvG"):
            for k in range(3):
                meche(m, "roux", (1.15, -.6 + k * .15, 2.6 - k * .28), (.25, .8, -.55), .75, .22, .1)


def queue(m):
    m.pivot("Queue1", (0, 2.1, 2.9))
    m.pivot("Queue2", (0, 3.0, 3.1))
    with m.art("Queue1"):
        tube(m, "roux", [(0, 2.0, 2.85), (0, 2.6, 2.85), (0, 3.05, 3.15)], [.27, .2, .18], n=8, cote=(1, 0, 0))
    with m.art("Queue2"):
        tube(m, "roux", [(0, 3.0, 3.1), (0, 3.4, 3.6), (0, 3.5, 4.1)], [.18, .16, .15], n=8, cote=(1, 0, 0))
        c = V((0, 3.52, 4.45))
        m.bloc("feu", c, (.36, .36, .36), n=10)
        for k in range(8):
            a = k / 8 * math.tau
            d = V((math.cos(a), 0, math.sin(a)))
            m.corne("brun" if k % 2 else "roux", [c + d * .25, c + d * .5, c + d * (.82 if k % 2 else .68)], .15, n=4, cote=(0, 1, 0))


def modele(m):
    corps(m)
    poitrail(m)
    tete(m)
    criniere(m)
    pattes(m)
    queue(m)


THEME = "lumiere"
COULEURS_EFFET = ((245, 184, 46), (255, 241, 194))
JEU = {"m1": "griffes", "allure": "standard", "cone": {"variante": "cri", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
