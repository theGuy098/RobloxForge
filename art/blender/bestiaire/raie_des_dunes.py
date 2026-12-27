"""Raie des dunes (fiche 48) : large tête plate à gueule ouverte et crocs, cornes relevées, ailes en losange à chevrons turquoise,
cinq cristaux dorsaux, queue annelée relevée terminée par un dard."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "raie_des_dunes", "Volant", 4, 5000, "rare"
ARTICULATIONS_EN_PLUS = {"Queue1": "Corps", "Queue2": "Queue1", "Machoire": "Tete"}
MATIERES = {
    "sable": {"hex": "#D9C093", "matiere": "peau"},
    "brun": {"hex": "#B3946A", "matiere": "peau"},
    "creme": {"hex": "#EADCBC", "matiere": "peau"},
    "turquoise": {"hex": "#3D8B8B", "matiere": "ecaille"},
    "bordeaux": {"hex": "#8C6E4E", "matiere": "os"},
    "ambre": {"hex": "#FFD166", "matiere": "lueur"},
    "cristal": {"hex": "#5FC4BC", "matiere": "cristal"},
    "gris": {"hex": "#8A8078", "matiere": "metal"},
    "bouche": {"hex": "#4A1E1E", "matiere": "peau"},
    "sombre": {"hex": "#3A2418", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF4D6", "matiere": "os"},
}


def dos(f):
    if f.h < -.3:
        return "creme"
    return "brun" if int(f.i) % 3 == 2 else "sable"


def lev(x):
    """Ailes en mouette : un peu montantes près du corps, pointes relevées."""
    return max(0, x - 1.1) * .1 + max(0, x - 3.2) * .34


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, .2, 1.6)), ("Tete", (0, -.6, 1.65)), ("Queue1", (0, 1.9, 1.6)), ("Queue2", (0, 3.4, 2.05))):
        m.pivot(n, p)
    m.pivot2("Aile", (1.35, .1, 1.6))
    m.pivot2("BoutAile", (3.2, .4, 1.65))
    m.pivot2("Serre", (.65, 1.6, 1.4))
    with m.art("Corps"):
        L(m, courbe([((0, -.7, 1.65), 1.35, .62), ((0, .2, 1.72), 1.55, .68), ((0, 1.1, 1.65), 1.0, .5), ((0, 1.9, 1.6), .42, .32), ((0, 2.2, 1.62), .24, .22)], k=3), dos, n=16, cote=(1, 0, 0))
        # cinq cristaux dorsaux, pointes dorées
        for y, z, h, r in ((-.55, 2.25, .9, .24), (.0, 2.3, 1.35, .3), (.55, 2.27, 1.1, .26), (1.05, 2.08, .85, .21), (1.5, 1.9, .6, .16)):
            b = V((0, y, z - .1))
            mi, p = b + V((0, h * .24, h * .8)), b + V((0, h * .34, h * 1.08))
            L(m, [(b, r * .75, r * .75), (b.lerp(mi, .5), r, r), (mi, r * .72, r * .72)], "cristal", n=6, debut="plat", fin="plat", cote=(1, 0, 0))
            L(m, [(mi, r * .72, r * .72), (p, 0, 0)], "ambre", n=6, debut="rien", fin="pointe", cote=(1, 0, 0))
            L(m, [((0, y, z - .12), r * 1.35, r * 1.35), ((0, y + .02, z + .05), r * 1.05, r * 1.05)], "brun", n=6, debut="plat", fin="plat", cote=(1, 0, 0))
        with m.miroir():
            for y, x, z in ((-.35, .72, 2.22), (.15, .8, 2.25), (.65, .7, 2.14), (1.15, .5, 1.98), (-.1, 1.2, 2.0), (.55, 1.1, 1.95), (1.55, .28, 1.82)):
                meche(m, "brun", (x, y - .2, z), (x * .25, 1, -.18), .55, .26, .1, n=6)
                meche(m, "creme", (x * .9, y - .25, z + .05), (x * .25, 1, -.18), .3, .1, .08, n=4)
            for i, (y, w, z) in enumerate(((-.15, .55, 2.34), (.45, .5, 2.32), (1.0, .4, 2.12))):
                tube(m, "turquoise", [(.25, y - .1, z), (w + .25, y + .2, z - .12), (w + .7, y + .55, z - .42)], [.09, .1, .03], n=4)
    # tête large et plate, gueule ouverte pleine de crocs
    haut = [((0, -.4, 1.9), 1.35, .55), ((0, -1.0, 1.96), 1.38, .55), ((0, -1.65, 1.86), 1.05, .4), ((0, -2.2, 1.74), .72, .24), ((0, -2.5, 1.68), .42, .14)]
    bas = [((0, -.5, 1.4), 1.1, .3), ((0, -1.1, 1.36), 1.05, .26), ((0, -1.7, 1.34), .78, .18), ((0, -2.15, 1.34), .45, .12)]
    gueule(m, haut, bas, (0, -.6, 1.55), .3, dos, lambda f: "creme",
           dents_haut=[(t, .86, l) for t, l in ((.55, .2), (.68, .3), (.8, .2), (.92, .24))],
           dents_bas=[(t, .84, l) for t, l in ((.55, .18), (.7, .22), (.85, .2))], r_dent=.1, n=16)
    with m.art("Tete"):
        with m.miroir():
            # grands yeux d'ambre sous une arcade brune
            m.bloc("sable", (.82, -1.55, 2.12), (.45, .45, .34), n=9)
            m.oeil((.92, -1.97, 2.16), (.42, -1, .3), .36, .27, incl=.34, iris="ambre")
            tube(m, "brun", [(.45, -2.08, 2.28), (.95, -1.98, 2.56), (1.42, -1.35, 2.58)], [.09, .19, .07], n=5)
            # cornes céphaliques relevées : base bordeaux, pointe dorée
            L(m, [((.72, -1.05, 2.3), .27, .27), ((1.0, -1.25, 2.8), .23, .23)], "bordeaux", n=7, cote=(1, 0, 0), debut="rien", fin="plat")
            L(m, [((1.0, -1.25, 2.8), .23, .23), ((1.08, -1.55, 3.25), .15, .15)], "brun", n=7, cote=(1, 0, 0), debut="rien", fin="rien")
            m.corne("ambre", [(1.08, -1.55, 3.25), (1.02, -1.9, 3.5), (.86, -2.3, 3.55)], .16, n=6)
            # grands crocs recourbés aux coins de la bouche
            L(m, [((1.08, -1.4, 1.68), .24, .2), ((1.16, -2.05, 1.38), .2, .17)], "creme", n=6, debut="rond", fin="rien")
            m.corne("ivoire", [(1.16, -2.05, 1.38), (1.02, -2.45, .98), (.72, -2.55, .62)], .19, n=6)
            # fentes branchiales
            for i in range(3):
                y = -.95 + i * .27
                tube(m, "sombre", [(1.35 - i * .02, y - .12, 2.18), (1.45, y + .02, 1.92), (1.38, y + .1, 1.68)], [.02, .06, .02], n=4)
            m.bloc("sombre", (.2, -2.4, 1.82), (.07, .08, .05), n=5)
        # chevrons du front
        for y, z, w in ((-1.55, 2.33, .42), (-1.05, 2.5, .55)):
            tube(m, "turquoise", [(-w, y + .25, z - .09), (0, y - .1, z - .02), (w, y + .25, z - .09)], [.04, .11, .04], n=4, cote=(0, 0, 1))
        m.bloc("cristal", (0, -1.85, 2.24), (.13, .2, .09), n=6)
    with m.miroir():
        # ailes en losange : bras épais, voile fine, bord d'attaque crème, chevrons turquoise
        def voile(role, pts, ep, z):
            m.plaque(role, [(x, y, z + lev(x)) for x, y in pts], ep, normale=(0, 0, 1))
        with m.art("AileG"):
            L(m, [((1.1, .1, 1.65), .9, .34), ((2.2, .2, 1.66 + lev(2.2)), .8, .2), ((3.25, .42, 1.67 + lev(3.25)), .55, .11)], dos, n=8, cote=(0, 1, 0), debut="plat", fin="plat")
            voile("sable", [(1.1, -1.25), (3.25, -.45), (3.25, 1.2), (2.2, 1.45), (1.0, 1.75)], .12, 1.65)
            voile("creme", [(1.15, -1.45), (3.3, -.6), (3.25, -.3), (1.1, -1.05)], .2, 1.66)
            for z in (1.89, 1.46):
                tube(m, "turquoise", [(1.55, -.6, z + lev(1.55)), (2.6, .2, z - .02 + lev(2.6)), (1.7, .95, z + lev(1.7))], [.05, .15, .04], n=4, cote=(0, 0, 1))
            for x, y in ((1.5, 1.05), (2.15, .95), (2.8, .85), (1.75, 1.4), (2.45, 1.25), (1.5, -.85), (2.15, -.6), (2.8, -.4)):
                meche(m, "brun" if y > 0 else "sable", (x, y, 1.74 + lev(x)), (.45, 1, 0), .5, .24, .07, n=6)
            meche(m, "brun", (1.9, 1.35, 1.65 + lev(1.9)), (.5, 1, 0), .6, .3, .07, n=4)
        with m.art("BoutAileG"):
            voile("sable", [(3.15, -.58), (4.3, -.05), (5.55, .95), (4.2, .9), (3.15, 1.25)], .11, 1.66)
            voile("creme", [(3.15, -.65), (4.3, -.12), (5.6, .93), (4.3, .18), (3.15, -.3)], .18, 1.68)
            for x, y in ((3.55, .95), (4.05, .85), (4.55, .9)):
                meche(m, "brun", (x, y, 1.72 + lev(x)), (.8, .5, .2), .5, .2, .06, n=6)
            voile("brun", [(3.3, .9), (4.2, .72), (5.3, .93), (4.2, 1.02), (3.2, 1.32)], .15, 1.665)
            for z in (1.76, 1.57):
                tube(m, "turquoise", [(3.45, -.2, z + lev(3.45)), (4.45, .45, z + lev(4.45)), (3.55, .8, z + lev(3.55))], [.04, .13, .03], n=4, cote=(0, 0, 1))
            m.corne("ivoire", [(5.3, .85, 1.68 + lev(5.3)), (5.75, 1.05, 1.82 + lev(5.75))], .1, n=4)
        # nageoires pelviennes
        with m.art("SerreG"):
            m.plaque("brun", [(.45, 1.35, 1.45), (1.35, 1.8, 1.3), (1.2, 2.45, 1.25), (.3, 2.05, 1.45)], .12, normale=(0, 0, 1))
            meche(m, "sable", (.75, 1.7, 1.45), (.45, 1, -.15), .75, .22, .07, n=4)
    # queue annelée relevée, dard en tête de flèche
    for art, chemin, ray in (("Queue1", [(0, 1.95, 1.61), (0, 2.45, 1.66), (0, 2.95, 1.82), (0, 3.45, 2.06)], (.34, .3, .26, .23)),
                             ("Queue2", [(0, 3.45, 2.06), (0, 3.9, 2.38), (0, 4.25, 2.76), (0, 4.5, 3.18)], (.22, .19, .16, .14))):
        with m.art(art):
            for i in range(3):
                a, b = V(chemin[i]), V(chemin[i + 1])
                L(m, [(a, ray[i] * .8, ray[i] * .8), (a.lerp(b, .25), ray[i], ray[i]), (b, ray[i + 1] * .9, ray[i + 1] * .9)], "sable" if i % 2 else "brun", n=8, cote=(1, 0, 0),
                  debut="plat", fin="plat")
                meche(m, "creme", a.lerp(b, .5) + V((0, 0, -ray[i] * .8)), (0, 1, .5), .3, ray[i] * .8, .06, n=4)
                for dx in (-1, 1):
                    meche(m, "bordeaux", a.lerp(b, .45) + V((dx * ray[i] * .8, 0, 0)), (dx * .5, 1, .3), .42, .11, .06, n=4)
                L(m, [(a.lerp(b, .14), ray[i] * 1.14, ray[i] * 1.14), (a.lerp(b, .3), ray[i] * 1.12, ray[i] * 1.12)], "bordeaux", n=8, cote=(1, 0, 0), debut="plat", fin="plat")
    with m.art("Queue2"):
        b = V((0, 4.5, 3.18))
        d = V((0, .55, .72)).normalized()
        L(m, [(b - d * .1, .22, .22), (b + d * .22, .2, .2)], "bordeaux", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
        m.corne("gris", [b + d * .15, b + d * 1.05], .26, n=4, plat=.45)
        for s in (1, -1):
            c = d.cross(V((1, 0, 0))).normalized() * s
            m.corne("gris", [b + d * .5, b + d * .2 + c * .45, b - d * .12 + c * .58], .14, n=4, plat=.5)
        m.bloc("ambre", b + d * .35, (.13, .1, .1), n=6)


THEME = "sable"
COULEURS_EFFET = ((217, 165, 91), (255, 209, 102))
JEU = {"m1": "piqure", "allure": "glissant", "cone": {"variante": "balayage", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
