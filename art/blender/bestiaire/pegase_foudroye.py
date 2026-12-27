"""Pégase foudroyé (fiche 132) : cheval ailé gris d'orage, cabré, crinière et queue d'éclairs, sabots dorés."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "pegase_foudroye", "Quadrupede", 6.5, 5700, "rare"
ARTICULATIONS_EN_PLUS = {"AileG": "Poitrine", "AileD": "Poitrine"}
MATIERES = {
    "nuit": {"hex": "#3B3F5C", "matiere": "poil"},
    "gris": {"hex": "#6E739B", "matiere": "poil"},
    "clair": {"hex": "#D9DCF2", "matiere": "plume"},
    "plume": {"hex": "#3B3F5C", "matiere": "plume"},
    "plume_g": {"hex": "#6E739B", "matiere": "plume"},
    "or": {"hex": "#FFD23F", "matiere": "metal"},
    "eclair": {"hex": "#FFD23F", "matiere": "lueur"},
    "azur": {"hex": "#5CE1FF", "matiere": "lueur"},
    "sombre": {"hex": "#1F2133", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF6E0", "matiere": "os"},
}


def eclair(m, role, base, direction, lg, l, cote=(1, 0, 0), ep=.07):
    """Mèche en zigzag plate : de `base` vers `direction`, dents dans le sens de `cote`."""
    b, d = V(base), V(direction).normalized()
    c = V(cote) - d * V(cote).dot(d)
    c.normalize()
    n = d.cross(c)
    P = lambda t, x: b + d * lg * t + c * l * x
    for pts in ([P(0, -.6), P(.46, -.95), P(.38, -.05), P(0, .6)], [P(.46, -.95), P(.44, .25), P(.38, -.05)],
                [P(.38, -.05), P(.44, .25), P(.62, .85), P(.56, .15)], [P(.56, .15), P(.62, .85), P(1.05, -.25)]):
        mi = sum(pts, V()) / len(pts)
        for s in (1, -1):
            face(m, role, [p + n * ep * s for p in pts], n * s)
        for i, p in enumerate(pts):
            q = pts[(i + 1) % len(pts)]
            face(m, role, [p + n * ep, q + n * ep, q - n * ep, p - n * ep], (p + q) / 2 - mi)


def sabot(m, p, penche=0.0):
    p = V(p)
    d = V((0, math.sin(penche), -math.cos(penche)))
    m.loft([(p, .22, .24), (p + d * .2, .28, .3), (p + d * .42, .36, .39)], "or", n=9, debut="plat", fin="plat")
    tube(m, "clair", [p - d * .02, p + d * .09], .27, n=9)
    for a in range(5):
        t = a / 5 * math.tau + .3
        meche(m, "clair", p + V((math.cos(t) * .2, math.sin(t) * .2, .1)), (math.cos(t) * .5, math.sin(t) * .5, -1), .34, .12, .06)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.0, 2.75)), ("Colonne", (0, .3, 3.05)), ("Poitrine", (0, -.4, 3.45)),
                 ("Cou", (0, -.85, 4.0)), ("Tete", (0, -1.4, 5.25)), ("Machoire", (0, -1.75, 5.1)), ("Queue1", (0, 1.6, 3.0)), ("Queue2", (0, 2.3, 3.2))):
        m.pivot(n, p)
    m.pivot2("Aile", (.65, -.15, 4.0))
    poil = lambda f: "gris" if f.h < -.35 else "nuit"

    with m.art("Bassin"):
        L(m, courbe([((0, .25, 2.95), .7, .72), ((0, 1.05, 2.8), .88, .88), ((0, 1.65, 2.8), .52, .56)], k=2), poil, n=12)
    with m.art("Colonne"):
        L(m, [((0, -.35, 3.4), .84, .9), ((0, .5, 2.95), .72, .76)], poil, n=12, debut="rien", fin="rien")
    with m.art("Poitrine"):
        L(m, courbe([((0, -1.15, 3.7), .55, .62), ((0, -.75, 3.65), .96, 1.0), ((0, -.1, 3.3), .84, .9)], k=2), poil, n=12)
        with m.miroir():
            m.bloc("gris", (.4, -1.18, 3.6), (.5, .38, .65), n=10, k=2)
    with m.art("Cou"):
        for k, (y, z) in enumerate(((-1.55, 4.05), (-1.62, 4.5), (-1.66, 4.95))):
            with m.miroir():
                meche(m, "gris", (.22, y + .05, z), (.25, -.1, -1), .55, .17, .07, leve=.15, cote=(1, 0, 0))
        L(m, courbe([((0, -.75, 3.9), .6, .75), ((0, -1.25, 4.6), .44, .55), ((0, -1.45, 5.2), .34, .44), ((0, -1.45, 5.65), .3, .34)], k=2),
          lambda f: "gris" if f.h < -.5 else "nuit", n=12)
        for y, z, lg, a in ((-1.05, 5.55, 1.05, .2), (-.85, 5.15, 1.25, .1), (-.62, 4.7, 1.3, 0), (-.35, 4.3, 1.15, -.1)):
            eclair(m, "eclair", (0, y - .25, z - .2), (0, 1, .6 + a), lg * 1.05, .34, cote=(0, -.5, 1))
            with m.miroir():
                eclair(m, "eclair", (.2, y - .2, z - .05), (.85, .7, .55 + a), lg * .9, .27, cote=(-.4, .1, 1), ep=.06)
                eclair(m, "azur", (.24, y - .2, z - .35), (.4, 1, .25 + a), lg * .75, .22, cote=(0, -.3, 1), ep=.05)
    with m.art("Tete"):
        L(m, courbe([((0, -1.2, 5.75), .38, .38), ((0, -1.65, 5.72), .58, .54), ((0, -2.1, 5.45), .43, .42), ((0, -2.55, 5.08), .3, .29), ((0, -2.85, 4.88), .32, .28)], k=2),
          lambda f: "gris" if f.t > .68 else "nuit", n=12)
        # liste claire en éclair sur le chanfrein
        tube(m, "clair", [(0, -2.0, 6.02), (.08, -2.28, 5.72), (-.05, -2.5, 5.5), (0, -2.75, 5.22)], [.07, .11, .08, .02], n=4)
        with m.miroir():
            m.bloc("sombre", (.2, -3.08, 4.98), (.08, .06, .11), n=6, k=1)
            tube(m, "sombre", [(.04, -3.07, 4.74), (.27, -2.92, 4.72), (.31, -2.7, 4.8)], .04, n=4)
            m.oeil((.5, -2.02, 5.68), (.75, -.65, .1), .31, .23, incl=.32, iris="azur", contour="sombre", pupille="sombre", reflet="ivoire", fente=False)
            tube(m, "sombre", [(.16, -2.34, 5.86), (.48, -2.1, 6.03), (.66, -1.6, 6.1)], [.07, .13, .02], n=5)
            # oreilles
            L(m, [((.32, -1.3, 6.02), .19, .15), ((.46, -1.2, 6.4), .15, .1), ((.56, -1.08, 6.8), 0, 0)], "nuit", n=6, fin="pointe")
            L(m, [((.34, -1.42, 6.1), .1, .05), ((.47, -1.28, 6.4), .08, .04), ((.55, -1.14, 6.66), 0, 0)], "azur", n=5, fin="pointe")
        # toupet
        eclair(m, "eclair", (0, -1.55, 6.15), (0, -.7, .75), 1.0, .3, cote=(0, .7, .7))
        eclair(m, "eclair", (0, -1.3, 6.15), (0, .35, 1), 1.0, .3, cote=(0, -1, .35))
    with m.art("Machoire"):
        L(m, [((0, -1.6, 5.3), .36, .22), ((0, -2.2, 4.98), .27, .16), ((0, -2.7, 4.68), .22, .13)], "gris", n=10)

    with m.miroir():
        with m.art("AileG"):
            epaule, coude, poignet, bout = V((.65, -.15, 4.0)), V((1.55, .2, 4.95)), V((2.4, .4, 5.65)), V((3.45, .6, 6.2))
            tube(m, "nuit", [epaule, coude, poignet, bout], [.3, .22, .16, .05], n=7)
            ligne = [epaule, coude, poignet, bout]

            def sur(t):
                i = min(2, int(t * 3))
                return ligne[i].lerp(ligne[i + 1], t * 3 - i)
            for i in range(10):
                t = .12 + .88 * i / 9
                d = V((.05 + .95 * t ** 2, .12, -1 + 1.15 * t ** 2)).normalized()
                lg = 1.5 + .85 * math.sin(math.pi * min(1, t * .9))
                plume(m, lambda f: "clair" if f.i >= 2 else "plume", sur(t) + V((0, .08, -.05)), d, lg, .27, .06, d.cross(V((0, 1, 0))))
            for i in range(8):
                t = .08 + .84 * i / 7
                d = V((.1 + .8 * t ** 2, .05, -1 + .9 * t ** 2)).normalized()
                plume(m, "plume_g", sur(t) + V((0, -.06, .02)), d, 1.15, .26, .07, d.cross(V((0, 1, 0))))
            for i in range(7):
                t = .05 + .8 * i / 6
                d = V((.2 + .7 * t, 0, -1 + .7 * t)).normalized()
                plume(m, "plume", sur(t) + V((0, -.17, .08)), d, .65, .22, .07, d.cross(V((0, 1, 0))))
        with m.art("AileG"):
            for i in range(9):
                t = .05 + .85 * i / 8
                d = V((.15 + .7 * t, -.05, -1 + .75 * t)).normalized()
                plume(m, "clair" if i % 3 == 2 else "plume_g", sur(t) + V((0, -.24, .12)), d, .42, .16, .06, d.cross(V((0, 1, 0))))
        # antérieurs levés (cabré)
        e, c, p = V((.58, -.9, 3.3)), V((.66, -1.75, 2.75)), V((.66, -1.62, 1.82))
        for n, q in (("EpauleAv", e), ("CoudeAv", c), ("PatteAv", p)):
            m.pivot2(n, q)
        with m.art("EpauleAvG"):
            L(m, [((.5, -.75, 3.55), .28, .34), (e, .36, .46), (c, .22, .24)], "nuit", n=9)
        with m.art("CoudeAvG"):
            L(m, [(c, .22, .23), (c.lerp(p, .45), .17, .18), (p, .16, .16)], "gris", n=8)
        with m.art("PatteAvG"):
            for k, (dx, dz) in enumerate(((.2, .12), (-.02, .2), (.12, -.05))):
                meche(m, "clair", (p.x + dx * .5, p.y + .02, p.z + .2 + dz * .3), (dx, .15, -1), .48, .15, .08, leve=.15, cote=(1, 0, 0))
            sabot(m, p, penche=-.35)
        # postérieurs au sol
        h, g, j, pa = V((.66, 1.15, 2.65)), V((.76, .75, 1.7)), V((.76, 1.55, 1.05)), V((.76, 1.25, .42))
        for n, q in (("HancheAr", h), ("GenouAr", g), ("PatteAr", pa)):
            m.pivot2(n, q)
        with m.art("HancheArG"):
            L(m, [((.55, 1.2, 3.1), .25, .38), ((.68, 1.1, 2.55), .46, .66), (g, .26, .3)], "nuit", n=10)
        with m.art("GenouArG"):
            L(m, [(g, .25, .27), (j, .2, .22), (pa, .16, .16)], "gris", n=8)
        with m.art("PatteArG"):
            for dx in (-.13, .13):
                meche(m, "clair", (pa.x + dx, pa.y - .06, pa.z + .24), (dx, -.1, -1), .46, .15, .08, leve=.15, cote=(1, 0, 0))
            meche(m, "clair", (pa.x, pa.y + .1, pa.z + .24), (0, .3, -1), .46, .18, .08, leve=.2, cote=(1, 0, 0))
            sabot(m, pa)

    with m.art("Queue1"):
        L(m, [((0, 1.6, 3.05), .22, .22), ((0, 2.3, 3.2), .15, .15)], "nuit", n=8)
        eclair(m, "eclair", (0, 1.85, 3.15), (0, 1, .15), 1.5, .5, cote=(0, 0, 1), ep=.11)
    with m.art("Queue2"):
        eclair(m, "eclair", (0, 2.75, 3.25), (0, 1, -.3), 1.8, .55, cote=(0, .3, 1), ep=.09)
        eclair(m, "azur", (0, 2.55, 3.35), (0, .7, .75), 1.25, .3, cote=(0, -.7, .7))
        eclair(m, "azur", (0, 2.95, 3.1), (0, .45, -1), 1.15, .28, cote=(0, 1, .45))
    m.fermer()


THEME = "foudre"
COULEURS_EFFET = ((255, 210, 63), (92, 225, 255))
JEU = {"m1": "ecrasement", "allure": "trot", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "ruee", "effet": "etourdit"}}
