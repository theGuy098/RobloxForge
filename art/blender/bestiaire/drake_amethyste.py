"""Drake améthyste (fiche 126) : dragonnet quadrupède sans ailes, écailles taillées en gemmes, cornes en prisme, collier d'or, yeux roses."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "drake_amethyste", "Quadrupede", 4.5, 5300, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "nuit": {"hex": "#2E1E4F", "matiere": "ecaille"},
    "violet": {"hex": "#5B3A99", "matiere": "ecaille"},
    "gemme": {"hex": "#9A6BFF", "matiere": "cristal"},
    "pale": {"hex": "#D9C6FF", "matiere": "cristal"},
    "or": {"hex": "#FFCC66", "matiere": "metal"},
    "rose": {"hex": "#FF6FD8", "matiere": "cristal"},
    "oeil": {"hex": "#FF6FD8", "matiere": "lueur"},
    "sombre": {"hex": "#170F28", "matiere": "cuir"},
    "bouche": {"hex": "#7A2462", "matiere": "peau"},
    "ivoire": {"hex": "#F4EEFF", "matiere": "os"},
}


def prisme(m, base, d, long, r, bas="gemme", haut="pale", n=5):
    b, d = V(base), V(d).normalized()
    m.loft([(b, r * .8, r * .8), (b + d * long * .65, r, r)], bas, n=n, debut="rien", fin="rien")
    m.loft([(b + d * long * .65, r, r), (b + d * long, 0, 0)], haut, n=n, debut="rien", fin="pointe")


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.2, 2.2)), ("Colonne", (0, .3, 2.25)), ("Poitrine", (0, -.6, 2.3)),
                   ("Cou", (0, -1.25, 2.75)), ("Tete", (0, -1.7, 3.35)), ("Queue1", (0, 1.8, 2.2)), ("Queue2", (0, 3.0, 2.0))):
        m.pivot(nom, p)
    peau = lambda f: "nuit" if f.h < -.25 else "violet"
    with m.art("Poitrine"):
        L(m, [((0, .25, 2.2), .92, .85), ((0, -.55, 2.3), 1.12, 1.02), ((0, -1.3, 2.35), .75, .8)], peau, n=10)
    with m.art("Colonne"):
        L(m, [((0, .9, 2.2), .88, .8), ((0, .1, 2.22), .93, .86)], peau, n=10)
    with m.art("Bassin"):
        L(m, [((0, 2.0, 2.15), .5, .5), ((0, 1.35, 2.2), .95, .85), ((0, .6, 2.2), .86, .78)], peau, n=10)
    with m.art("Cou"):
        L(m, [((0, -1.0, 2.55), .68, .65), ((0, -1.45, 3.0), .55, .52), ((0, -1.75, 3.35), .52, .5)], peau, n=9)
        # collier d'or serti
        axe = V((0, -.55, .8)).normalized()
        c = V((0, -1.22, 2.72))
        u = V((1, 0, 0)); w = axe.cross(u)
        pts = [c + (u * math.cos(k / 14 * math.tau) + w * math.sin(k / 14 * math.tau)) * .76 for k in range(15)]
        for a, b in zip(pts, pts[1:]):
            tube(m, "or", [a, b], .15, n=6)
        for k in (0, 3, 4, 7, 10, 11):
            d = (pts[k] - c).normalized()
            m.bloc("rose", pts[k] + d * .14, (.14, .14, .14), n=6)
        g = c + V((0, -.72, -.45))
        m.bloc("or", g + V((0, .08, 0)), (.3, .14, .3), n=8)
        prisme(m, g, (0, -.25, -1), .55, .2, "rose", "pale", n=6)
    # tête : grosse, museau court, mâchoire entrouverte
    gueule(m, [((0, -1.45, 3.55), .55, .52), ((0, -2.05, 3.62), .82, .66, .42), ((0, -2.55, 3.45), .68, .44, .32),
               ((0, -3.0, 3.36), .46, .3, .24), ((0, -3.32, 3.34), .3, .22, .18)],
           [((0, -1.6, 3.05), .5, .25), ((0, -2.3, 2.98), .55, .2), ((0, -3.1, 3.02), .3, .13)],
           (0, -1.65, 3.12), .26, lambda f: "bouche" if f.h < -.6 else ("nuit" if f.h < -.3 else "violet"),
           lambda f: "bouche" if f.h > .5 else "nuit",
           dents_haut=[(.9, .75, .3), (.72, .85, .18), (.58, .85, .16)], dents_bas=[(.92, .7, .24), (.7, .8, .15)])
    with m.art("Tete"):
        L(m, [((0, -2.2, 4.12), .34, .13), ((0, -2.65, 3.86), .25, .1), ((0, -3.15, 3.6), .15, .07)], "gemme", n=6)
        prisme(m, (0, -2.15, 4.1), (0, -.15, 1), .6, .17, "gemme", "pale", n=6)
        with m.miroir():
            m.oeil((.6, -2.5, 3.77), (.55, -.82, .12), .27, .23, incl=.32)
            # arcade en prisme, narine
            tube(m, "nuit", [(.2, -2.78, 3.91), (.56, -2.55, 4.1), (.9, -2.2, 4.12)], [.1, .16, .08], n=5)
            m.bloc("sombre", (.17, -3.33, 3.44), (.07, .07, .05), n=5)
            # grandes cornes en prisme et frange de joue
            prisme(m, (.48, -1.75, 3.98), (.42, .62, .7), 1.35, .24, "gemme", "pale", n=6)
            prisme(m, (.72, -1.75, 3.62), (.8, .6, .3), .85, .18, "violet", "gemme")
            prisme(m, (.68, -1.95, 3.22), (.85, .45, -.2), .6, .15, "gemme", "pale")
    # crête : huit prismes croissants puis décroissants
    for art, y, z, h, r in (("Cou", -1.3, 3.45, .55, .17), ("Poitrine", -.8, 3.25, .8, .24), ("Poitrine", -.25, 3.2, 1.15, .3),
                            ("Colonne", .3, 3.02, 1.3, .32), ("Colonne", .8, 2.95, 1.15, .3), ("Bassin", 1.3, 2.95, .95, .27),
                            ("Bassin", 1.75, 2.7, .75, .22), ("Queue1", 2.35, 2.5, .65, .2)):
        with m.art(art):
            prisme(m, (0, y, z - .12), (0, .45, 1), h, r, "gemme", "pale", n=6)
            with m.miroir():
                prisme(m, (.26, y + .12, z - .2), (.55, .55, .75), h * .55, r * .62, "violet", "gemme")
    # écailles en gemmes sur les flancs
    for art, y, rx, rz, z in (("Poitrine", -.95, .97, .9, 2.32), ("Poitrine", -.4, 1.1, 1.0, 2.3), ("Colonne", .2, .95, .86, 2.22),
                              ("Colonne", .72, .92, .82, 2.2), ("Bassin", 1.3, .95, .85, 2.2)):
        with m.art(art), m.miroir():
            for k, a in enumerate((1.02, .55, .08, -.35)):
                n = V((math.cos(a) * rx, 0, math.sin(a) * rz))
                meche(m, ("gemme", "violet", "pale", "violet")[(k + int(y * 3)) % 4], V((0, y + .1 * (k % 2), z)) + n * .93,
                      (.12 * math.cos(a), 1, -.1), .68, .25, .13, leve=.08, cote=(-math.sin(a), 0, math.cos(a)), n=4)
    # queue et amas cristallin
    with m.art("Queue1"):
        L(m, [((0, 1.75, 2.2), .55, .52), ((0, 2.45, 2.08), .42, .4), ((0, 3.1, 2.0), .32, .3)], peau, n=8)
    with m.art("Queue2"):
        L(m, [((0, 2.95, 2.0), .34, .32), ((0, 3.6, 2.02), .27, .26), ((0, 4.0, 2.1), .3, .3)], peau, n=8)
        prisme(m, (0, 3.9, 2.1), (0, 1, .25), 1.15, .33, "gemme", "rose", n=6)
        for dx, dz, h, r in ((.8, .3, .8, .22), (-.8, .3, .8, .22), (0, 1, .9, .24), (.55, -.45, .6, .18), (-.55, -.45, .6, .18), (.35, .9, .65, .18)):
            prisme(m, (dx * .12, 3.85, 2.08 + dz * .1), (dx, .75, dz), h, r, "violet" if dz < 0 else "gemme", "pale", n=6)
    # pattes trapues, griffes dorées
    jambe_avant(m, (.85, -.75, 2.0), (1.12, -.55, 1.15), (1.12, -.85, .42), (.5, .34, .29), ("violet", "violet", "nuit"), (.45, .8, .44, .3), griffes="or")
    jambe_arriere(m, (.82, 1.3, 2.1), (1.12, .8, 1.3), (1.14, 1.6, .75), (1.12, 1.3, .38), (.58, .36, .26, .25), ("violet", "violet", "nuit"),
                  (.45, .8, .42, .3), griffes="or")
    with m.miroir():
        for art, p, d in (("EpauleAvG", (1.3, -.75, 1.95), (.6, .5, .55)), ("HancheArG", (1.32, 1.2, 1.95), (.6, .5, .55))):
            with m.art(art):
                for k in range(3):
                    prisme(m, V(p) + V((-.08 * k, .24 * k - .2, .1 - .06 * k)), d, .6 - .1 * k, .19 - .03 * k)
        with m.art("CoudeAvG"):
            prisme(m, (1.25, -.45, 1.12), (.4, .9, .3), .5, .14)


THEME = "cristal"
JEU = {"m1": "morsure", "allure": "standard", "cone": {"variante": "souffle", "effet": "etourdit"}, "charge": {"variante": "roulade"}}
