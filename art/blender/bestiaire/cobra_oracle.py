"""Djeba la cobra-oracle (fiche 97) : cobra royal dressé sur deux tours, grand capuchon bordé d'or à oeil peint, diadème, orbe de divination."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "cobra_oracle", "Serpentiforme", 6, 4700, "rare"
ARTICULATIONS_EN_PLUS = {"Orbe": "Racine", "Machoire": "Tete"}
MATIERES = {
    "canard": {"hex": "#1F5F6B", "matiere": "ecaille"},
    "vert": {"hex": "#2F9C95", "matiere": "ecaille"},
    "or": {"hex": "#D9B13B", "matiere": "metal"},
    "creme": {"hex": "#F1E4BF", "matiere": "ecaille"},
    "prune": {"hex": "#7A2E4A", "matiere": "peau"},
    "rose": {"hex": "#FF4FA3", "matiere": "lueur"},
    "bouche": {"hex": "#7A2E4A", "matiere": "peau"},
    "sombre": {"hex": "#14242A", "matiere": "cuir"},
    "ivoire": {"hex": "#F6F0DA", "matiere": "os"},
}


def peau(f):
    return "canard" if int(f.i) % 3 == 0 else "vert"


def ventre(f):
    if f.h < -.45:
        return "creme"
    return "canard" if int(f.i) % 3 == 0 else "vert"


def modele(m):
    # anneaux au sol : deux tours, la queue en dernier
    def spirale(a, r, z):
        return V((math.cos(a) * r, .35 + math.sin(a) * r, z))
    pts, ray = [], []
    for i in range(29):
        t = i / 28                                   # de la queue vers le buste
        a = math.pi / 2 - (1 - t) * math.tau * 2.0
        r = 1.45 - .25 * t if t < .55 else 1.32 - (t - .55) * 2.1
        pts.append(spirale(a, r, .24 + .2 * min(t * 4, 1) + max(0, t - .45) * 1.55))
        ray.append(min(.46, .06 + t * 1.3))
    pts += [V((0, .72, 1.75)), V((0, .3, 2.2)), V((0, .08, 2.85)), V((0, .12, 3.6)), V((0, .2, 4.35)), V((0, .12, 4.95)), V((0, -.15, 5.3))]
    ray += [.48, .5, .5, .47, .42, .37, .34]
    # articulations : S7 = bout de la queue, S1 = sous la tête
    coupes = [("S7", 0, 7), ("S6", 7, 13), ("S5", 13, 19), ("S4", 19, 26), ("S3", 26, 31), ("S2", 31, 33), ("S1", 33, 35)]
    m.pivot("Racine", (0, .3, 0))
    m.pivot("Orbe", (0, -1.8, 2.9))
    for nom, a, b in coupes:
        m.pivot(nom, pts[b])
    m.pivot("Tete", pts[-1])
    for nom, a, b in coupes:
        with m.art(nom):
            L(m, [(pts[i], ray[i], ray[i]) for i in range(a, b + 1)], ventre if nom in ("S7", "S6", "S5", "S4") else peau, n=9, cote=(1, 0, 0),
              debut="pointe" if nom == "S7" else "rond", fin="rond")
    # plastron à bandes sur le buste, chevrons dorés le long de l'échine
    for nom, liste in (("S3", ((1.95, .5), (2.3, .3), (2.65, .14))), ("S2", ((3.0, .08), (3.35, .1))), ("S1", ((3.7, .12), (4.05, .16)))):
        with m.art(nom):
            for z, y in liste:
                L(m, [((-.38, y - .3, z + .05), .06, .12), ((0, y - .52, z), .1, .15), ((.38, y - .3, z + .05), .06, .12)], "creme", n=6, cote=(0, 1, 0))
                tube(m, "or", [(-.34, y - .42, z - .15), (0, y - .6, z - .2), (.34, y - .42, z - .15)], [.02, .045, .02], n=4, cote=(0, 1, 0))
    for nom, z, y in (("S3", 2.2, .78), ("S3", 2.8, .6), ("S2", 3.3, .6), ("S1", 3.9, .66)):
        with m.art(nom):
            tube(m, "or", [(-.3, y - .1, z - .2), (0, y + .02, z + .08), (.3, y - .1, z - .2)], [.04, .09, .04], n=4, cote=(0, 1, 0))
    # capuchon : grande collerette en losange, bord doré, oeil peint en relief
    with m.art("S1"):
        bord = [(0, 2.65), (.75, 3.0), (1.45, 3.75), (1.68, 4.55), (1.5, 5.2), (1.0, 5.55), (.4, 5.5), (0, 5.4)]
        contour = [(x, .34, z) for x, z in bord] + [(-x, .34, z) for x, z in reversed(bord[1:-1])]
        m.plaque("canard", contour, .24, normale=(0, -1, 0))
        boucle = [V((x * 1.0, .32, z)) for x, _, z in contour]
        for i, p in enumerate(boucle):
            q = boucle[(i + 1) % len(boucle)]
            tube(m, "or", [p, q], .12, n=5, cote=(0, 1, 0))
        # membrane intérieure prune et nervures
        m.plaque("prune", [(x * .78, .19, 4.3 + (z - 4.3) * .76) for x, _, z in contour], .08, normale=(0, -1, 0))
        with m.miroir():
            for x, z in ((1.25, 3.95), (1.4, 4.65), (1.05, 5.15)):
                tube(m, "or", [(.3, .1, 3.9 + (z - 4.3) * .4), (x * .95, .12, z)], [.06, .02], n=4, cote=(0, 1, 0))
        # le grand oeil du capuchon, qui s'ouvre : amande crème cerclée d'or, iris rose
        for x in (-.92, .92):
            haut = [(-.55, 0), (-.28, .28), (0, .36), (.28, .28), (.55, 0)]
            am = haut + [(.28, -.26), (0, -.34), (-.28, -.26)]
            s = 1 if x > 0 else -1
            def p(dx, dz, y, k=1.0):
                return (x + dx * k, y, 4.3 + dz * k + dx * s * k * .28)
            m.plaque("or", [p(a, b, .07, 1.25) for a, b in am], .1, normale=(0, -1, 0))
            m.plaque("creme", [p(a, b, .0, .92) for a, b in am], .08, normale=(0, -1, 0))
            m.bloc("rose", p(0, 0, -.06), (.19, .07, .2), n=8)
            m.bloc("sombre", p(0, 0, -.13), (.055, .03, .15), n=6)
            tube(m, "or", [p(a, b + .06, -.04, 1.2) for a, b in haut], [.02, .06, .08, .06, .02], n=5, cote=(0, 1, 0))
        # chevrons au dos du capuchon
        for z, w in ((3.6, .7), (4.2, 1.05), (4.8, 1.2)):
            tube(m, "or", [(-w, .48, z - .3), (0, .5, z + .2), (w, .48, z - .3)], [.05, .11, .05], n=4, cote=(0, 1, 0))
    # tête : large crâne plat, museau court, crochets, fentes roses
    haut = [((0, .1, 5.45), .42, .34), ((0, -.35, 5.5), .62, .38), ((0, -.8, 5.4), .52, .29), ((0, -1.2, 5.32), .34, .2), ((0, -1.42, 5.3), .18, .12)]
    bas = [((0, 0, 5.14), .36, .17), ((0, -.4, 5.11), .46, .17), ((0, -.85, 5.1), .34, .12), ((0, -1.25, 5.11), .18, .08)]
    gueule(m, haut, bas, (0, -.05, 5.22), .25, lambda f: "creme" if f.h < -.4 else "vert", lambda f: "creme",
           dents_haut=[(.8, .72, .3)], dents_bas=[(.85, .7, .09)], r_dent=.065, n=10)
    with m.art("Tete"):
        # langue fourchue
        tube(m, "prune", [(0, -.9, 5.14), (0, -1.45, 5.02), (0, -1.75, 5.02)], [.08, .06, .045], n=5)
        with m.miroir():
            m.corne("prune", [(0, -1.72, 5.02), (.11, -1.93, 5.03), (.2, -2.08, 5.1)], .045, n=4)
            m.oeil((.4, -.95, 5.52), (.6, -1, .35), .24, .17, incl=.36, iris="rose", contour="sombre")
            tube(m, "or", [(.1, -1.14, 5.6), (.44, -.92, 5.78), (.72, -.45, 5.82)], [.04, .1, .03], n=5)
            tube(m, "sombre", [(.58, -.8, 5.48), (.68, -.45, 5.45), (.6, -.05, 5.5)], [.06, .045, .01], n=4)
            m.bloc("sombre", (.11, -1.45, 5.37), (.045, .05, .04), n=5)
        # diadème : bandeau d'or, pointes et gemme
        tube(m, "or", [(-.6, -.28, 5.72), (-.34, -.7, 5.77), (0, -.82, 5.8), (.34, -.7, 5.77), (.6, -.28, 5.72)], .07, n=5, cote=(0, 0, 1))
        for x, y, h in ((0, -.72, .55), (.3, -.62, .34), (-.3, -.62, .34), (.52, -.35, .22), (-.52, -.35, .22)):
            m.corne("or", [(x, y, 5.77), (x * 1.15, y + .04, 5.8 + h)], .12, n=4, plat=.6)
        m.bloc("rose", (0, -.87, 5.93), (.11, .09, .15), n=6)
    # orbe flottant devant le buste, à deux anneaux
    with m.art("Orbe"):
        c = (0, -1.75, 2.9)
        m.bloc("rose", c, (.45, .45, .45), n=10)
        for axe in ((.25, -.2, 1), (1, -.25, .15)):
            a = V(axe).normalized()
            u = a.orthogonal().normalized()
            v = a.cross(u)
            ring = [V(c) + (u * math.cos(k / 14 * math.tau) + v * math.sin(k / 14 * math.tau)) * .66 for k in range(15)]
            tube(m, "or", ring, .055, n=4, cote=a)


THEME = "astral"
COULEURS_EFFET = ((255, 79, 163), (217, 177, 59))
JEU = {"m1": "morsure", "allure": "rampant", "cone": {"variante": "rayon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
