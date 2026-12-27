"""Grenouille alambic (fiche 22) : grenouille ronde à la gueule ouverte, yeux jaunes en croix, fiole de liquide luisant sur le dos."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "grenouille_alambic", "Quadrupede", 6, 4800, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "vert": {"hex": "#7ED321", "matiere": "peau"},
    "fonce": {"hex": "#3F7A2A", "matiere": "peau"},
    "ventre": {"hex": "#F5E663", "matiere": "peau"},
    "violet": {"hex": "#A24BD6", "matiere": "peau"},
    "bouche": {"hex": "#4A1F66", "matiere": "peau"},
    "verre": {"hex": "#9FD8E0", "matiere": "cristal"},
    "liquide": {"hex": "#48E8B4", "matiere": "lueur"},
    "bulle": {"hex": "#D8FFF2", "matiere": "lueur"},
    "fer": {"hex": "#3A3A44", "matiere": "metal"},
    "sangle": {"hex": "#54392A", "matiere": "cuir"},
    "laiton": {"hex": "#C9A24A", "matiere": "metal"},
    "liege": {"hex": "#A8743F", "matiere": "bois"},
    "oeil": {"hex": "#FFE13B", "matiere": "peau"},
    "sombre": {"hex": "#20201C", "matiere": "cuir"},
    "ivoire": {"hex": "#F4F0DC", "matiere": "os"},
}


def tube(m, role, pts, r, n=4, **k):
    r = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    m.loft([(V(p), a, a) for p, a in zip(pts, r)], role, n=n, **k)


def peau(f):
    if f.h < -.25:
        return "ventre"
    return "vert"


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.2, 1.8)), ("Colonne", (0, .6, 2.2)), ("Poitrine", (0, 0, 2.5)),
                 ("Cou", (0, -.6, 2.9)), ("Tete", (0, -.9, 3.2)), ("Machoire", (0, -.7, 2.7)), ("Queue1", (0, 2.0, 1.6)), ("Queue2", (0, 2.3, 1.4))):
        m.pivot(n, p)
    # tronc en poire, penché : croupe basse, poitrail haut
    with m.art("Bassin"):
        L(m, courbe([((0, 2.3, 1.45), .5, .5), ((0, 1.7, 1.65), 1.35, 1.05), ((0, .9, 2.0), 1.7, 1.35), ((0, .5, 2.2), 1.72, 1.38)], k=2), peau, n=8, decale=True)
    with m.art("Colonne"):
        L(m, [((0, .8, 2.1), 1.65, 1.32), ((0, .2, 2.35), 1.72, 1.36), ((0, -.1, 2.45), 1.66, 1.34)], peau, n=8, decale=True)
    with m.art("Poitrine"):
        L(m, courbe([((0, .2, 2.4), 1.64, 1.3), ((0, -.5, 2.45), 1.6, 1.3), ((0, -1.0, 2.35), 1.3, 1.0)], k=2), peau, n=8, decale=True)
        for k, z in enumerate((1.95, 1.62)):          # plis du ventre
            tube(m, "ventre", [(-.9 + k * .15, -1.15, z + .1), (-.4, -1.45 + k * .12, z), (.4, -1.45 + k * .12, z), (.9 - k * .15, -1.15, z + .1)], .09)
    with m.art("Queue1"):
        m.bloc("fonce", (0, 2.25, 1.55), (.35, .25, .3))
    with m.art("Queue2"):
        m.bloc("fonce", (0, 2.4, 1.3), (.18, .14, .15))
    with m.art("Cou"):
        L(m, [((0, -.4, 2.9), 1.45, .9), ((0, -1.0, 3.1), 1.5, .85)], peau, n=8)
    # tête : mâchoire du haut large et plate
    with m.art("Tete"):
        L(m, courbe([((0, -.4, 3.35), 1.2, .75, .5), ((0, -1.1, 3.55), 1.78, .82, .45), ((0, -1.85, 3.45), 1.72, .62, .32), ((0, -2.45, 3.3), 1.15, .4, .18)], k=2), "vert", n=10)
        L(m, [((0, -.9, 3.03), 1.35, .1), ((0, -1.8, 3.08), 1.4, .09), ((0, -2.35, 3.14), .9, .07)], "bouche", n=8)
        L(m, [((0, -.55, 2.7), 1.15, .6), ((0, -.9, 2.65), 1.2, .55)], "bouche", n=8)
        with m.miroir():
            # globe saillant dans une orbite verte, pupille en croix
            m.bloc("vert", (1.05, -1.25, 4.15), (.68, .65, .62), n=6)
            m.bloc("oeil", (1.12, -1.62, 4.3), (.52, .46, .52), n=8)
            boite(m, "sombre", (1.12, -2.08, 4.3), (.56, .12, .17))
            boite(m, "sombre", (1.12, -2.09, 4.3), (.17, .12, .56))
            boite(m, "ivoire", (1.3, -2.14, 4.47), (.09, .05, .09))
            tube(m, "fonce", [(.55, -1.6, 4.68), (1.1, -1.72, 4.93), (1.65, -1.45, 4.72)], [.08, .15, .08])
            m.bloc("sombre", (.3, -2.5, 3.55), (.09, .07, .07))
            for p, r in (((1.55, -.9, 3.85), .17), ((1.7, -1.4, 3.55), .12), ((1.45, -.4, 3.55), .13)):
                m.bloc("fonce", p, (r, r, r), n=5)
    with m.art("Machoire"):
        L(m, courbe([((0, -.4, 2.45), 1.3, .5), ((0, -1.3, 2.2), 1.62, .34, .5), ((0, -2.0, 2.22), 1.35, .26, .42), ((0, -2.42, 2.32), .7, .17, .2)], k=2), "ventre", n=10)
        tube(m, "vert", [(-1.5, -1.2, 2.48), (-1.2, -2.05, 2.46), (-.5, -2.45, 2.46), (.5, -2.45, 2.46), (1.2, -2.05, 2.46), (1.5, -1.2, 2.48)], .14, n=5)
        L(m, [((0, -.8, 2.5), 1.2, .1), ((0, -1.7, 2.46), 1.2, .09), ((0, -2.2, 2.46), .7, .07)], "bouche", n=8)
        L(m, courbe([((0, -1.0, 2.55), .55, .14), ((0, -1.8, 2.66), .75, .2), ((0, -2.35, 2.6), .55, .14), ((0, -2.55, 2.45), .25, .08)], k=2), "violet", n=8)
        tube(m, "bouche", [(0, -1.4, 2.73), (0, -2.0, 2.86), (0, -2.35, 2.74)], .04)
    # pattes avant écartées, trois doigts à ventouses
    for n, p in (("EpauleAv", (1.45, -.6, 2.2)), ("CoudeAv", (2.05, -.75, 1.25)), ("PatteAv", (2.0, -1.35, .35)),
                 ("HancheAr", (1.35, 1.1, 1.8)), ("GenouAr", (2.55, .35, 1.7)), ("PatteAr", (2.45, 1.15, .4))):
        m.pivot2(n, p)

    def doigts(x, y, dirs):
        L(m, [((x, y + .25, .3), .36, .24), ((x, y - .15, .24), .46, .18)], "vert", n=6)
        for dx, dy in dirs:
            bout = (x + dx, y + dy, .17)
            tube(m, "vert", [(x, y - .05, .28), (x + dx * .55, y + dy * .55, .22), bout], [.19, .13, .12], n=5)
            m.bloc("vert", bout, (.21, .21, .16), n=5)

    with m.miroir():
        with m.art("EpauleAvG"):
            L(m, [((1.25, -.55, 2.5), .45, .55), ((1.75, -.65, 1.95), .46, .5), ((2.08, -.75, 1.25), .32, .34)], peau, n=6)
        with m.art("CoudeAvG"):
            L(m, [((2.08, -.75, 1.35), .34, .34), ((2.05, -1.05, .8), .28, .3), ((2.0, -1.35, .35), .27, .27)], "vert", n=6)
        with m.art("PatteAvG"):
            doigts(2.0, -1.45, ((-.5, -.6), (.12, -.82), (.72, -.45)))
        with m.art("HancheArG"):
            L(m, courbe([((1.1, 1.25, 1.75), .55, .7), ((1.8, .9, 1.8), .65, .9), ((2.35, .45, 1.75), .55, .7), ((2.65, .28, 1.65), .3, .4)], k=2), "vert", n=8)
            for p, r in (((2.45, .5, 2.3), .16), ((1.95, 1.15, 2.55), .2), ((2.7, .15, 1.95), .12), ((2.05, 1.6, 2.0), .12)):
                m.bloc("fonce", p, (r, r, r), n=5)
        with m.art("GenouArG"):
            L(m, [((2.6, .3, 1.65), .4, .42), ((2.62, .75, 1.0), .34, .36), ((2.45, 1.2, .4), .25, .25)], "fonce", n=6)
        with m.art("PatteArG"):
            doigts(2.55, .75, ((-.2, -.95), (.4, -.8), (.82, -.3)))
            L(m, [((2.45, 1.3, .35), .3, .22), ((2.55, .7, .22), .4, .16)], "vert", n=5)
    # harnais, cadran, pustules du dos
    with m.art("Colonne"):
        for pts in (((1.55, -.75, 3.25), (1.83, -.2, 2.7), (1.7, .2, 1.7), (1.1, .2, 1.1)),
                    ((1.2, 1.55, 2.9), (1.7, 1.0, 2.6), (1.9, .25, 1.9))):
            with m.miroir():
                tube(m, "sangle", pts, .17, n=4)
        with m.miroir():
            for p in ((1.86, -.2, 2.7), (1.74, .15, 1.8)):
                boite(m, "fer", p, (.2, .36, .36))
        L(m, [((1.82, .05, 2.65), .42, .42), ((2.05, .05, 2.65), .42, .42)], "laiton", n=8, debut="plat", fin="plat", cote=(0, 1, 0))
        L(m, [((2.0, .05, 2.65), .31, .31), ((2.09, .05, 2.65), .31, .31)], "ivoire", n=8, debut="plat", fin="plat", cote=(0, 1, 0))
        tube(m, "sombre", [(2.11, .05, 2.65), (2.11, -.12, 2.82)], .035)
        tube(m, "sombre", [(2.11, .05, 2.65), (2.11, .17, 2.68)], .035)
    # la fiole : socle cerclé, liquide luisant, épaules de verre, col et bouchon
    with m.art("Colonne"):
        c = (0, .75, 3.15)
        axe = (0, .18, 1)
        revolution(m, "fer", [(1.2, 0), (1.45, .1), (1.45, .42), (1.25, .5)], n=10, axe=axe, centre=c)
        for k in range(6):
            a = k / 6 * math.tau
            m.bloc("laiton", (math.cos(a) * 1.45, .8 + math.sin(a) * 1.45, 3.4 + math.sin(a) * -.2), (.09, .09, .09), n=4, k=1)
        revolution(m, "liquide", [(1.2, .45), (1.38, .9), (1.3, 1.4), (1.05, 1.75), (0, 1.8)], n=10, axe=axe, centre=c)
        revolution(m, "verre", [(1.07, 1.74), (.55, 2.15), (.42, 2.3), (.42, 2.6), (.55, 2.66), (.55, 2.76), (0, 2.76)], n=10, axe=axe, centre=c)
        revolution(m, "liege", [(.34, 2.7), (.42, 3.1), (0, 3.12)], n=6, axe=axe, centre=c)
        for p, r in (((.55, -.45, 4.1), .16), ((-.7, -.25, 4.55), .11), ((.15, -.4, 4.65), .08), ((.95, .1, 4.5), .1), ((-.35, -.55, 3.95), .09),
                     ((1.3, .9, 4.1), .12), ((-1.2, 1.2, 4.3), .13), ((.3, 2.3, 4.3), .14)):
            m.bloc("bulle", p, (r, r, r), n=5, k=1)
    # trois tuyaux coudés de la fiole vers le dos
    with m.art("Colonne"):
        for x, y in ((1.0, 1.0), (-1.0, 1.0), (0, 1.0)):
            if x:
                pts = [(x, .9, 4.6), (x * 1.55, 1.05, 4.6), (x * 1.8, 1.2, 4.1), (x * 1.6, 1.2, 3.2), (x * 1.2, 1.1, 2.9)]
            else:
                pts = [(0, 1.9, 4.4), (0, 2.45, 4.35), (0, 2.6, 3.7), (0, 2.3, 2.9), (0, 1.8, 2.6)]
            tube(m, "fer", pts, .2, n=6)
            for i in (1, 3):
                a, b = V(pts[i]), V(pts[i + 1])
                tube(m, "violet", [a.lerp(b, .25), a.lerp(b, .55)], .25, n=6, debut="plat", fin="plat")


THEME = "poison"
JEU = {"m1": "crachat", "allure": "bondissant", "cone": {"variante": "jet", "effet": "poison"}, "charge": {"variante": "bond"}}
