"""Taureau d'obsidienne (fiche 110) : poitrail énorme, plaques de verre volcanique, cornes en croissant à pointe de lave, anneau de fer."""
from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "taureau_dobsidienne", "Quadrupede", 5, 4600, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "noir": {"hex": "#17141C", "matiere": "pierre"},
    "roc": {"hex": "#3A3344", "matiere": "pierre"},
    "verre": {"hex": "#6E5F7A", "matiere": "cristal"},
    "lave": {"hex": "#FF4E17", "matiere": "lueur"},
    "or": {"hex": "#FFC23C", "matiere": "lueur"},
    "fer": {"hex": "#B9A88F", "matiere": "metal"},
}


def eclat(m, role, base, direction, L, l, ep):
    """Lame de verre volcanique : pyramide plate et tranchante."""
    b, d = V(base), V(direction).normalized()
    m.loft([(b - d * .2, ep, l), (b + d * L * .4, ep * .9, l * .72), (b + d * L, 0, 0)], role, n=4, debut="rien", fin="pointe", cote=(1, 0, 0))


def coulee(m, pts, r, role="lave"):
    """Veine collée au flanc gauche (projetée le long de -X)."""
    s = []
    for a, b in zip(pts, pts[1:]):
        for k in range(3):
            q = V((3, *a)).lerp(V((3, *b)), k / 3)
            t = sur_peau(m, q, (-1, 0, 0))
            if t:
                s.append(t[0] + V((r * .35, 0, 0)))
    if len(s) > 1:
        tube(m, role, s, [r * .5] + [r] * (len(s) - 2) + [r * .25], n=4)


def modele(m):
    pivots_quadrupede(m, (0, 1.3, 2.7), (0, .4, 2.9), (0, -.5, 3.0), (0, -1.3, 3.2), (0, -1.9, 3.3), (0, -2.2, 2.8), (0, 2.1, 3.1), (0, 2.7, 3.0))
    # corps : croupe basse, garrot en bosse énorme
    with m.art("Bassin"):
        L(m, [((0, 2.2, 2.9), .55, .65), ((0, 1.6, 2.8), 1.05, 1.05), ((0, .7, 2.65), 1.0, .95)], lambda f: "noir" if f.h < 0 else "roc", n=8, exposant=.85, bruit=.04)
    with m.art("Colonne"):
        L(m, [((0, 1.0, 2.7), .98, .95), ((0, .2, 2.75), 1.25, 1.15), ((0, -.3, 2.9), 1.35, 1.3)], lambda f: "noir" if f.h < 0 else "roc", n=8, debut="rien", bruit=.04)
    with m.art("Poitrine"):
        L(m, [((0, .15, 2.85), 1.25, 1.2), ((0, -.55, 3.05), 1.65, 1.55), ((0, -1.3, 2.9), 1.3, 1.25), ((0, -1.6, 2.8), .8, .8)],
          lambda f: "noir" if f.h < .1 else "roc", n=9, exposant=.85, bruit=.04)
        with m.miroir():
            m.bloc("verre", (1.3, -.85, 3.55), (.42, .72, .6), n=6, bruit=.1)
            m.bloc("noir", (.62, -1.55, 2.45), (.5, .35, .55), n=6, bruit=.08)
        # arête d'éclats
        for y, z, h, r in ((-1.0, 4.3, .8, "verre"), (-.4, 4.45, 1.1, "roc"), (.25, 3.95, 1.0, "verre")):
            eclat(m, r, (0, y, z), (0, .45, 1), h, .42, .17)
        with m.miroir():
            eclat(m, "noir", (.7, -.6, 4.2), (.55, .4, 1), .8, .3, .13)
            eclat(m, "verre", (1.25, -.4, 3.9), (.9, .5, .55), .65, .28, .12)
            coulee(m, [(-1.1, 3.6), (-.55, 3.1), (-.75, 2.55), (-.2, 2.0)], .13)
            coulee(m, [(-.55, 3.1), (.05, 3.25)], .09)
    with m.art("Colonne"):
        eclat(m, "roc", (0, .75, 3.6), (0, .6, 1), .85, .35, .15)
        with m.miroir():
            coulee(m, [(.05, 3.25), (.5, 2.7), (1.0, 2.85), (1.5, 3.25), (1.85, 2.7)], .11)
    with m.miroir():
        with m.art("EpauleAvG"):
            eclat(m, "noir", (1.65, -1.05, 2.6), (.6, -.1, .8), .6, .28, .11)
            m.bloc("roc", (1.5, -1.05, 2.3), (.3, .42, .5), n=7, bruit=.1)
        with m.art("HancheArG"):
            eclat(m, "noir", (1.45, 1.8, 2.75), (.6, .7, .7), .55, .26, .1)
            m.bloc("roc", (1.35, 1.55, 2.35), (.32, .5, .55), n=7, bruit=.1)
        for art, y, z in (("CoudeAvG", -1.15, 1.45), ("GenouArG", 1.05, 1.55)):
            with m.art(art):
                eclat(m, "verre", (1.3, y, z), (.35, -.3, 1), .55, .2, .09)
                eclat(m, "noir", (1.4, y + .25, z - .1), (.7, .3, .7), .45, .18, .08)
    with m.art("Poitrine"):
        for x, z in ((-.62, 2.35), (0, 2.0), (.62, 2.35)):
            m.bloc("noir", (x, -1.6, z + .1), (.34, .25, .42), n=7, bruit=.1)
    with m.art("Bassin"):
        eclat(m, "verre", (0, 1.35, 3.75), (0, .65, 1), .75, .32, .14)
        eclat(m, "noir", (0, 1.9, 3.5), (0, .9, 1), .55, .26, .12)
        with m.miroir():
            eclat(m, "noir", (.62, 1.45, 3.65), (.6, .6, 1), .5, .25, .11)
            m.bloc("verre", (.82, 1.6, 3.35), (.3, .55, .42), n=6, bruit=.1)
    # cou massif et fanon
    with m.art("Cou"):
        L(m, [((0, -.95, 3.15), 1.1, 1.15), ((0, -1.6, 3.35), .9, 1.0), ((0, -2.05, 3.4), .75, .8)], lambda f: "noir" if f.h < -.2 else "roc", n=8, bruit=.04)
        for y, z in ((-1.25, 4.3), (-1.75, 4.2)):
            eclat(m, "verre", (0, y, z), (0, .5, 1), .55, .25, .11)
    # tête : front massif, mufle large
    with m.art("Tete"):
        L(m, [((0, -1.75, 3.45), .72, .68), ((0, -2.35, 3.45), .92, .78), ((0, -2.85, 3.22), .72, .62)], "roc", n=8, exposant=.75, debut="plat", fin="plat")
        L(m, [((0, -2.7, 3.02), .66, .48), ((0, -3.3, 2.85), .7, .45), ((0, -3.55, 2.83), .56, .34)], "verre", n=8, exposant=.7, debut="plat", fin="plat")
        boite(m, "noir", (0, -2.75, 3.98), (.7, .5, .4), biseau=.2)
        eclat(m, "verre", (0, -2.65, 4.05), (0, -.2, 1), .45, .3, .12)
        with m.miroir():
            # sourcils lourds froncés, yeux de braise
            m.bloc("noir", (.48, -2.87, 3.76), (.46, .26, .17), n=6, bruit=.05, axe=(-.42, 0, 1))
            face(m, "noir", [(.13, -2.93, 3.2), (.82, -2.93, 3.36), (.82, -2.93, 3.68), (.13, -2.93, 3.46)], (0, -1, 0))
            face(m, "or", [(.22, -2.99, 3.3), (.56, -2.99, 3.3), (.74, -2.99, 3.55), (.24, -2.99, 3.45)], (0, -1, 0))
            face(m, "lave", [(.36, -3.01, 3.32), (.46, -3.01, 3.32), (.46, -3.01, 3.45), (.36, -3.01, 3.45)], (0, -1, 0))
            # naseaux fumants
            boite(m, "noir", (.33, -3.58, 2.92), (.3, .1, .22), biseau=.3)
            boite(m, "lave", (.33, -3.63, 2.9), (.18, .06, .12), biseau=.3)
            # oreilles
            eclat(m, "roc", (.82, -2.05, 3.55), (1, .1, -.15), .6, .22, .1)
        # anneau de fer au mufle
        tube(m, "fer", [(-.3, -3.55, 2.72), (-.42, -3.62, 2.35), (-.22, -3.66, 2.05), (.22, -3.66, 2.05), (.42, -3.62, 2.35), (.3, -3.55, 2.72)], .1, n=5, cote=(0, 1, 0))
        # cornes en croissant très large, pointe en fusion qui coule
        with m.miroir():
            revolution(m, "fer", [(.34, -.12), (.4, 0), (.34, .12)], n=8, axe=(1, 0, .15), centre=(.85, -2.3, 3.95))
            tube(m, "noir", [(.65, -2.3, 3.9), (1.35, -2.3, 3.98), (1.95, -2.38, 4.25)], [.34, .31, .26], n=6, cote=(0, 1, 0), fin="rien")
            tube(m, "verre", [(1.95, -2.38, 4.25), (2.25, -2.48, 4.6)], [.27, .22], n=6, cote=(0, 1, 0), debut="rien", fin="rien")
            tube(m, "lave", [(2.25, -2.48, 4.6), (2.33, -2.6, 4.98), (2.2, -2.72, 5.28)], [.23, .15, 0], n=6, cote=(0, 1, 0), debut="rien", fin="pointe")
            m.loft([((2.27, -2.5, 4.55), .09, .09), ((2.3, -2.5, 4.22), .06, .06), ((2.3, -2.5, 4.06), .12, .12), ((2.3, -2.5, 3.93), 0, 0)], "or", n=5, debut="rien", fin="pointe")
        m.bloc("noir", (0, -2.65, 2.6), (.5, .45, .22), n=6)
    with m.art("Machoire"):
        L(m, [((0, -2.2, 2.75), .55, .28), ((0, -2.9, 2.5), .55, .22), ((0, -3.35, 2.48), .42, .18)], "noir", n=8, exposant=.7)
    # queue et flamme en pinceau
    with m.art("Queue1"):
        tube(m, "roc", [(0, 2.1, 3.15), (0, 2.55, 3.15), (0, 2.8, 2.85)], [.22, .17, .14])
    with m.art("Queue2"):
        tube(m, "roc", [(0, 2.8, 2.85), (0, 3.0, 2.4)], [.14, .13])
        m.loft([((0, 2.95, 2.55), .12, .12), ((0, 3.12, 2.1), .34, .34), ((0, 3.22, 1.75), .2, .2), ((0, 3.2, 1.35), 0, 0)], "lave", n=6, fin="pointe")
        with m.miroir():
            meche(m, "or", (.14, 3.05, 2.3), (.25, .25, -1), .7, .14, .08)
    jambe_avant(m, (1.15, -.8, 2.55), (1.25, -.8, 1.45), (1.25, -.9, .55), (.5, .42, .3), ("roc", "noir", "noir"), (.4, .7, .5, .01, 2), griffes="noir")
    jambe_arriere(m, (.95, 1.55, 2.5), (1.12, 1.15, 1.6), (1.12, 1.95, 1.05), (1.12, 1.6, .5), (.55, .38, .28, .25), ("roc", "noir", "noir"), (.38, .66, .5, .01, 2), griffes="noir")
    with m.miroir():
        for art, x, y in (("PatteAvG", 1.25, -1.03), ("PatteArG", 1.12, 1.48)):
            with m.art(art):
                revolution(m, ["lave", "noir", "noir"], [(.54, 0), (.52, .2), (.38, .56), (.28, .7)], n=8, centre=(x, y, 0))
        with m.art("EpauleAvG"):
            eclat(m, "verre", (1.6, -.75, 2.9), (.5, .35, .8), .7, .3, .12)


THEME = "feu"
JEU = {"m1": "corne", "allure": "lourd", "cone": {"variante": "onde", "effet": "brulure"}, "charge": {"variante": "ruee"}}
