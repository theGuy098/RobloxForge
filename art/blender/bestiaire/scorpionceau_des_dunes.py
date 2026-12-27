"""Scorpionceau des dunes (fiche 92, texte seul) : petit scorpion cuirassé, grosses pinces dentelées, carapace gravée, queue en arc, dard à rubis."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "scorpionceau_des_dunes", "Octopode", 4.5, 4400, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "sable": {"hex": "#D9A55B", "matiere": "ecaille"},
    "ocre": {"hex": "#A86F35", "matiere": "ecaille"},
    "brun": {"hex": "#6E4220", "matiere": "os"},
    "creme": {"hex": "#F2DCA6", "matiere": "os"},
    "sombre": {"hex": "#3A2A20", "matiere": "cuir"},
    "gemme": {"hex": "#FF5C39", "matiere": "lueur"},
    "oeil": {"hex": "#FF9A2E", "matiere": "peau"},
    "ivoire": {"hex": "#FFF6DE", "matiere": "os"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, .2, 1.1)), ("Tete", (0, -.7, 1.2)), ("Queue1", (0, 1.3, 1.25)), ("Queue2", (0, 1.95, 2.7)), ("Dard", (0, .8, 3.75))):
        m.pivot(n, p)
    with m.art("Corps"):
        L(m, courbe([((0, 1.6, 1.15), .5, .35), ((0, 1.0, 1.15), .98, .52), ((0, .1, 1.12), 1.15, .58), ((0, -.7, 1.1), 1.0, .5)], k=2),
          lambda f: "creme" if f.h < -.4 else "ocre", n=10, cote=(1, 0, 0))
        # plaques du dos en tuiles, liseré clair et motifs anciens
        for y, rx, z in ((1.12, .82, 1.5), (.55, 1.0, 1.58), (-.05, 1.05, 1.62)):
            L(m, [((0, y - .3, z), rx * .8, .24), ((0, y, z + .04), rx, .3), ((0, y + .27, z - .04), rx * .85, .22)], "sable", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
            tube(m, "creme", [(math.cos(a) * rx * .88, y - .3, z + math.sin(a) * .26) for a in (math.radians(d) for d in (8, 60, 120, 172))], .055, n=3)
            boite(m, "brun", (0, y, z + .34), (.2, .2, .06))
            boite(m, "gemme", (0, y, z + .39), (.08, .08, .05))
            with m.miroir():
                tube(m, "brun", [(.24, y - .15, z + .31), (.42, y + .08, z + .28), (.6, y - .12, z + .2)], .04, n=4)
                meche(m, "brun", (rx * .9, y, z - .05), (1, .35, .2), .4, .14, .09, n=4)
    # tête : bouclier frontal, deux grands yeux et deux petits, chélicères
    with m.art("Tete"):
        L(m, courbe([((0, -.6, 1.18), .9, .52), ((0, -1.1, 1.28), .78, .52), ((0, -1.5, 1.15), .46, .34)], k=2), "sable", n=10, cote=(1, 0, 0))
        tube(m, "creme", [(-.72, -1.08, 1.68), (-.35, -1.36, 1.84), (0, -1.42, 1.87), (.35, -1.36, 1.84), (.72, -1.08, 1.68)], [.05, .09, .1, .09, .05], n=5)
        with m.miroir():
            m.oeil((.34, -1.45, 1.46), (.25, -1, .2), .29, .28, incl=.2)
            m.oeil((.72, -1.2, 1.4), (.75, -1, .2), .14, .13, incl=.2)
            tube(m, "brun", [(.2, -1.42, 1.0), (.25, -1.75, .9), (.1, -1.92, .72)], [.17, .13, .02], n=6)
        tube(m, "sombre", [(-.25, -1.52, 1.07), (0, -1.58, 1.02), (.25, -1.52, 1.07)], .04, n=4)
    # grosses pinces dentelées
    with m.art("Corps"):
        with m.miroir():
            L(m, [((.65, -.75, .95), .24, .24), ((1.35, -.8, 1.05), .3, .3)], "brun", n=8)
            L(m, [((1.32, -.8, 1.05), .26, .26), ((1.7, -1.35, 1.0), .33, .3)], "ocre", n=8)
            m.bloc("sombre", (1.34, -.8, 1.05), (.3, .3, .3), n=5, k=1)
            L(m, courbe([((1.68, -1.25, 1.0), .34, .3), ((1.82, -1.75, 1.05), .62, .52), ((1.82, -2.25, 1.05), .55, .44)], k=2), "sable", n=10, cote=(1, 0, 0))
            tube(m, "creme", [(1.35, -1.55, 1.42), (1.8, -1.85, 1.58), (2.1, -2.3, 1.42)], [.06, .09, .05], n=5)
            boite(m, "brun", (1.82, -1.8, 1.56), (.26, .26, .08))
            boite(m, "gemme", (1.82, -1.8, 1.62), (.11, .11, .06))
            # deux mors ouverts
            L(m, courbe([((2.12, -2.2, 1.1), .28, .34), ((2.28, -2.75, 1.14), .2, .24), ((1.98, -3.2, 1.12), .02, .02)], k=2), "ocre", n=7, cote=(1, 0, 0))
            L(m, courbe([((1.52, -2.2, 1.0), .24, .3), ((1.2, -2.65, .95), .17, .2), ((1.42, -3.08, .98), .02, .02)], k=2), "brun", n=7, cote=(1, 0, 0))
            for x, y in ((1.96, -2.6), (1.93, -2.85)):
                m.crocs("ivoire", [(x + .1, y, 1.12)], (-1, -.15, 0), .2, .08)
            for x, y in ((1.42, -2.55), (1.4, -2.8)):
                m.crocs("ivoire", [(x - .06, y, .98)], (1, -.15, 0), .2, .08)
    # huit pattes
    for i, (y, bout_y) in enumerate(((-.35, -.85), (.15, -.05), (.65, .8), (1.1, 1.6)), 1):
        for c, s in (("G", 1), ("D", -1)):
            h, g, p = V((.85 * s, y, 1.0)), V((1.65 * s, (y + bout_y) / 2, 1.35)), V((2.1 * s, bout_y, 0))
            m.pivot(f"P{i}Cuisse{c}", h)
            m.pivot(f"P{i}Tarse{c}", g)
            with m.art(f"P{i}Cuisse{c}"):
                L(m, [(h, .19, .19), (h.lerp(g, .55), .17, .17), (g, .15, .15)], "brun", n=5)
            with m.art(f"P{i}Tarse{c}"):
                m.bloc("sombre", g, (.18, .18, .18), n=5, k=1)
                L(m, [(g, .14, .14), (g.lerp(p, .45) + V((.12 * s, 0, 0)), .17, .17), (p, .03, .03)], "ocre", n=5, fin="pointe")
    # queue : cinq segments bagués en arc montant puis revenant vers l'avant
    seg = [("Queue1", (0, 1.35, 1.2), (0, 1.95, 1.6), .42), ("Queue1", (0, 1.95, 1.6), (0, 2.18, 2.3), .39), ("Queue2", (0, 2.18, 2.3), (0, 2.05, 3.05), .37),
           ("Queue2", (0, 2.05, 3.05), (0, 1.5, 3.6), .34), ("Queue2", (0, 1.5, 3.6), (0, .8, 3.78), .31)]
    for art, a, b, r in seg:
        a, b = V(a), V(b)
        d = b - a
        with m.art(art):
            L(m, [(a, r * .6, r * .6), (a + d * .2, r, r), (a + d * .75, r * 1.08, r * 1.08), (b, r * .65, r * .65)], "sable", n=8, cote=(1, 0, 0))
            L(m, [(a + d * .68, r * 1.18, r * 1.18), (a + d * .86, r * 1.12, r * 1.12)], "brun", n=7, debut="plat", fin="plat", cote=(1, 0, 0))
            o = V((0, d.z, -d.y)).normalized()
            if o.y < 0 and o.z < 0:
                o = -o
            meche(m, "ocre", a + d * .45 + o * r * 1.0, o + d.normalized() * .6, r * 1.2, r * .45, .1, cote=(1, 0, 0), n=4)
    # dard serti d'un gros rubis
    with m.art("Dard"):
        L(m, courbe([((0, .85, 3.78), .2, .2), ((0, .3, 3.72), .46, .46), ((0, -.15, 3.55), .28, .28)], k=2), "brun", n=9, cote=(1, 0, 0))
        tube(m, "creme", [(0, -.1, 3.58), (0, -.55, 3.3), (0, -.72, 2.82), (0, -.66, 2.55)], [.24, .16, .08, .005], n=7)
        for s in (-1, 1):
            revolution(m, "gemme", [(0, -.06), (.27, .03), (.16, .17), (0, .23)], n=6, axe=(s, 0, 0), centre=(s * .38, .3, 3.73))
        revolution(m, "gemme", [(0, -.06), (.2, .05), (0, .3)], n=6, centre=(0, .3, 4.14))


THEME = "sable"
JEU = {"m1": "piqure", "allure": "trot", "cone": {"variante": "balayage", "effet": "poison"}, "charge": {"variante": "ruee"}}
