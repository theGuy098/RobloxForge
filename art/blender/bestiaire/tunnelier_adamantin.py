"""Tunnelier adamantin (fiche 128) : pangolin géant cuirassé de tuiles de métal, museau en foret cuivré, griffes-pioches, yeux cyan."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "tunnelier_adamantin", "Quadrupede", 4, 7000, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "cuir": {"hex": "#3E4450", "matiere": "cuir"},
    "acier": {"hex": "#6C7686", "matiere": "metal"},
    "clair": {"hex": "#B7C2D0", "matiere": "metal"},
    "cuivre": {"hex": "#C9772F", "matiere": "metal"},
    "oeil": {"hex": "#5AE3FF", "matiere": "lueur"},
    "sombre": {"hex": "#232830", "matiere": "cuir"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def tuile(m, c, rx, rz, a, y, role, L_, l, ep, leve=.12):
    """Écaille posée sur l'ellipse de section (rx, rz) autour de c, couchée vers l'arrière."""
    b = V((c[0] + math.cos(a) * rx, y, c[2] + math.sin(a) * rz))
    meche(m, role, b, (0, 1, -.08), L_, l, ep, leve=leve, cote=(-math.sin(a) * rx, 0, math.cos(a) * rz), n=6)
    meche(m, "cuivre", b + V((math.cos(a) * ep * .9, L_ * .18, math.sin(a) * ep * .9)), (0, 1, -.06), L_ * .5, l * .2, ep * .45,
          leve=leve * 1.6, cote=(-math.sin(a) * rx, 0, math.cos(a) * rz), n=4)


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.4, 2.1)), ("Colonne", (0, .3, 2.3)), ("Poitrine", (0, -.6, 2.2)),
                   ("Cou", (0, -1.3, 2.15)), ("Tete", (0, -1.75, 2.15)), ("Machoire", (0, -1.9, 1.7)),
                   ("Queue1", (0, 2.2, 1.8)), ("Queue2", (0, 3.5, 1.35))):
        m.pivot(nom, p)
    ventre = lambda f: "sombre" if f.h < -.35 else "cuir"
    with m.art("Poitrine"):
        L(m, [((0, .1, 2.35), 1.42, 1.25), ((0, -.7, 2.25), 1.28, 1.1), ((0, -1.45, 2.15), .85, .8)], ventre, n=12)
    with m.art("Colonne"):
        L(m, [((0, 1.0, 2.35), 1.45, 1.27), ((0, -.1, 2.35), 1.45, 1.27)], ventre, n=12)
    with m.art("Bassin"):
        L(m, [((0, 2.45, 1.9), .6, .6), ((0, 1.7, 2.15), 1.2, 1.05), ((0, .85, 2.3), 1.42, 1.22)], ventre, n=12)
    # carapace : rangs de tuiles qui se recouvrent
    rangs = (("Poitrine", -1.3, .98, .9, 2.17), ("Poitrine", -.65, 1.35, 1.17, 2.27), ("Colonne", 0, 1.5, 1.32, 2.35),
             ("Colonne", .65, 1.52, 1.34, 2.35), ("Bassin", 1.3, 1.38, 1.22, 2.22), ("Bassin", 1.95, 1.0, .92, 2.02))
    for i, (art, y, rx, rz, z) in enumerate(rangs):
        with m.art(art):
            angles = [math.pi / 2 + k * .52 for k in range(-4, 5)] if i % 2 == 0 else [math.pi / 2 + (k + .5) * .52 for k in range(-4, 4)]
            for j, a in enumerate(angles):
                tuile(m, (0, 0, z), rx, rz, a, y, "clair" if abs(a - math.pi / 2) < .6 else "acier", 1.05, .42, .16, leve=.14)
    # cou et tête
    with m.art("Cou"):
        L(m, [((0, -1.15, 2.2), .88, .82), ((0, -1.8, 2.15), .75, .72)], ventre, n=10)
    with m.art("Tete"):
        L(m, [((0, -1.5, 2.25), .72, .7), ((0, -2.1, 2.3), .95, .76), ((0, -2.6, 2.15), .78, .64), ((0, -2.85, 2.05), .6, .55)],
          lambda f: "cuir" if f.h < .15 else "acier", n=12)
        # casque : trois tuiles sur le front
        meche(m, "clair", (0, -2.55, 2.88), (0, 1, .18), 1.2, .46, .18, leve=.1, cote=(1, 0, 0), n=6)
        meche(m, "cuivre", (0, -2.5, 3.07), (0, 1, .2), .8, .12, .09, leve=.12, cote=(1, 0, 0), n=4)
        with m.miroir():
            meche(m, "acier", (.55, -2.4, 2.83), (.18, 1, .12), 1.05, .3, .14, leve=.1, cote=(.85, -.15, -.5), n=6)
            m.oeil((.62, -2.72, 2.45), (.45, -.89, .08), .25, .2, incl=.3, reflet="reflet")
            tube(m, "clair", [(.3, -2.86, 2.68), (.65, -2.76, 2.82), (.96, -2.4, 2.72)], [.11, .17, .09], n=6)
            # oreilles-écailles
            meche(m, "acier", (.82, -1.85, 2.72), (.55, .6, .6), .75, .26, .12, leve=.05, n=5)
        # foret : collerette cuivrée, cône et spirale
        tube(m, "cuivre", [(0, -2.78, 2.0), (0, -3.02, 1.98)], .66, n=14)
        for k in range(10):
            a = k / 10 * math.tau
            m.bloc("clair", (math.cos(a) * .66, -2.9, 1.99 + math.sin(a) * .66), (.09, .09, .09), n=5)
        a0, a1 = V((0, -3.0, 1.98)), V((0, -4.55, 1.82))
        m.loft([(a0, .58, .58), (a0.lerp(a1, .5), .34, .34), (a1, 0, 0)], "clair", n=14, debut="plat", fin="pointe")
        pts, rs = [], []
        for k in range(49):
            t = k / 48 * .92
            a = k / 48 * math.tau * 3.5
            r = .58 * (1 - t) + .03
            c = a0.lerp(a1, t)
            pts.append(c + V((math.cos(a) * r, 0, math.sin(a) * r)))
            rs.append(.12 * (1 - t) + .035)
        tube(m, "cuivre", pts, rs, n=5)
    with m.art("Machoire"):
        L(m, [((0, -1.7, 1.65), .55, .25), ((0, -2.3, 1.55), .5, .22), ((0, -2.8, 1.5), .26, .14)], "sombre", n=8)
    # queue en masse écailleuse
    for art, secs, liste in (("Queue1", [((0, 2.2, 1.85), .68, .65), ((0, 2.9, 1.55), .58, .52), ((0, 3.55, 1.32), .48, .44)],
                              ((2.25, .7, .68, 1.85), (2.8, .62, .57, 1.6), (3.3, .55, .5, 1.42))),
                             ("Queue2", [((0, 3.45, 1.35), .5, .46), ((0, 4.15, 1.12), .38, .34), ((0, 4.75, 1.05), .18, .16)],
                              ((3.75, .47, .43, 1.26), (4.2, .37, .34, 1.12), (4.6, .24, .22, 1.06)))):
        with m.art(art):
            L(m, secs, ventre, n=9)
            for i, (y, rx, rz, z) in enumerate(liste):
                for k in range(-2, 3):
                    tuile(m, (0, 0, z), rx, rz, math.pi / 2 + k * .75 + (.3 if i % 2 else 0), y, "acier" if k % 2 else "clair",
                          .75, rx * .52, .1, leve=.18)
    # pattes avant : énormes griffes-pioches à trois lames
    for n_, q in (("EpauleAv", (1.15, -.8, 2.0)), ("CoudeAv", (1.75, -.85, 1.35)), ("PatteAv", (1.8, -1.4, .7))):
        m.pivot2(n_, q)
    with m.miroir():
        with m.art("EpauleAvG"):
            L(m, [((.9, -.7, 2.1), .5, .6), ((1.45, -.82, 1.8), .6, .65), ((1.75, -.85, 1.35), .42, .45)], "cuir", n=9)
            for k in range(3):
                meche(m, "clair" if k == 1 else "acier", (1.6 + .05 * k, -1.1 + .34 * k, 2.3 - .08 * k), (.5, .45, -.55), .9, .34, .15, leve=.05)
        with m.art("CoudeAvG"):
            L(m, [((1.75, -.85, 1.4), .4, .42), ((1.82, -1.15, 1.05), .5, .52), ((1.8, -1.4, .75), .44, .44)], "cuir", n=9)
            tube(m, "cuivre", [(1.805, -1.29, .9), (1.8, -1.42, .73)], .53, n=10)
        with m.art("PatteAvG"):
            m.bloc("sombre", (1.8, -1.55, .55), (.55, .55, .45), n=9)
            m.bloc("acier", (1.8, -1.55, .85), (.45, .45, .25), n=8)
            for dx in (-.42, 0, .42):
                x = 1.8 + dx
                m.bloc("cuivre", (x, -1.95, .62), (.2, .2, .24), n=7)
                m.loft([((x, -1.9, .65), .17, .25), ((x + dx * .25, -2.55, .82), .17, .28), ((x + dx * .45, -3.1, .55), .12, .2),
                        ((x + dx * .55, -3.35, 0), 0, 0)], "clair", n=6, debut="rien", fin="pointe", cote=(1, 0, 0))
    jambe_arriere(m, (1.0, 1.45, 1.9), (1.35, 1.0, 1.15), (1.38, 1.8, .7), (1.35, 1.5, .4), (.68, .46, .34, .33), ("cuir", "cuir", "sombre"),
                  (.52, .9, .48, .3), griffes="clair")
    with m.miroir(), m.art("HancheArG"):
        for k in range(3):
            meche(m, "clair" if k == 1 else "acier", (1.5, .95 + .38 * k, 2.05 - .1 * k), (.25, .7, -.6), .85, .32, .15, leve=.08)


THEME = "pierre"
JEU = {"m1": "griffes", "allure": "lourd", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "roulade"}}
