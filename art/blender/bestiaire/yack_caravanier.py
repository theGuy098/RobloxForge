"""Yack caravanier (fiche 67) : yack laineux en franges, cornes en lyre, ballots sanglés, cloches d'or, lanterne."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "yack_caravanier", "Quadrupede", 7, 5800, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "brun": {"hex": "#5B4033", "matiere": "poil"},
    "fauve": {"hex": "#9A7158", "matiere": "poil"},
    "creme": {"hex": "#E9DCC3", "matiere": "poil"},
    "corne": {"hex": "#E9DCC3", "matiere": "os"},
    "rouge": {"hex": "#C0392B", "matiere": "tissu"},
    "bleu": {"hex": "#2E86AB", "matiere": "tissu"},
    "or": {"hex": "#E0A93B", "matiere": "metal"},
    "sombre": {"hex": "#2A1C17", "matiere": "cuir"},
    "oeil": {"hex": "#E0A93B", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF8EA", "matiere": "os"},
    "flamme": {"hex": "#FFD36B", "matiere": "lueur"},
}


def ballot(m, c, t, role, lien):
    x, y, z = c
    lx, ly, lz = t
    boite(m, role, c, t, biseau=.28)
    for d in (-.28, .28):       # sangles
        boite(m, "sombre", (x + d * lx, y, z), (.14, ly + .08, lz + .08), biseau=.2)
    boite(m, lien, (x, y, z), (lx + .09, ly + .09, .2), biseau=.2)
    for s in (-1, 1):
        m.bloc("or", (x + .28 * lx, y + s * (ly / 2 + .07), z), (.11, .06, .11), n=6)


def cloche(m, x, y, z, r):
    tube(m, "sombre", [(x, y, z + r * 1.9), (x, y, z + r)], .05, n=4)
    revolution(m, "or", [(0, -r * .7), (r, -r * .75), (r * 1.08, -r * .55), (r * .75, -r * .2), (r * .65, r * .65), (r * .35, r), (0, r * 1.05)], n=8, centre=(x, y, z))
    m.bloc("sombre", (x, y, z - r * .85), (r * .28, r * .28, r * .3), n=6, k=1)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.3, 3.1)), ("Colonne", (0, .4, 3.2)), ("Poitrine", (0, -.7, 3.25)),
                 ("Cou", (0, -1.6, 3.7)), ("Tete", (0, -2.4, 4.0)), ("Machoire", (0, -2.9, 3.0)), ("Queue1", (0, 2.3, 3.7)), ("Queue2", (0, 2.75, 3.0))):
        m.pivot(n, p)
    for n, q in (("EpauleAv", (1.05, -1.1, 2.6)), ("CoudeAv", (1.1, -1.1, 1.55)), ("PatteAv", (1.1, -1.15, .6)),
                 ("HancheAr", (1.05, 1.45, 2.6)), ("GenouAr", (1.1, 1.4, 1.55)), ("PatteAr", (1.1, 1.55, .6))):
        m.pivot2(n, q)

    laine = lambda f: "fauve" if f.h > .45 else "brun"
    with m.art("Poitrine"):
        m.loft(courbe([((0, -2.0, 3.1), .7, .85), ((0, -1.5, 3.3), 1.45, 1.45), ((0, -.7, 3.45), 1.75, 1.65), ((0, .05, 3.2), 1.55, 1.35)], k=2), laine, n=10)
    with m.art("Colonne"):
        m.loft([((0, -.15, 3.2), 1.55, 1.34), ((0, .5, 3.1), 1.5, 1.25), ((0, 1.0, 3.1), 1.52, 1.28)], laine, n=10)
    with m.art("Bassin"):
        m.loft(courbe([((0, .8, 3.1), 1.52, 1.28), ((0, 1.5, 3.2), 1.6, 1.35), ((0, 2.1, 3.15), 1.2, 1.1), ((0, 2.4, 3.15), .5, .55)], k=2), laine, n=10)

    # franges de laine en deux rangs tout autour
    with m.miroir():
        for i, y in enumerate((-1.55, -1.0, -.45, .1, .65, 1.2, 1.75, 2.15)):
            art = "Poitrine" if y < .1 else ("Colonne" if y < .9 else "Bassin")
            x = 1.38 if y < -1.3 or y > 2.0 else 1.55
            with m.art(art):
                meche(m, "brun", (x - .02, y, 2.75), (.22, .08, -1), 1.35 + .25 * hasard(i, 1), .38, .15, cote=(0, 1, 0), n=4)
                meche(m, "fauve", (x + .02, y + .27, 3.4), (.3, .12, -1), 1.05 + .25 * hasard(i, 2), .36, .14, cote=(0, 1, 0), n=4)
                pass
    with m.art("Poitrine"):
        for x, z, lg in ((0, 2.7, 1.2), (.5, 2.75, 1.05), (-.5, 2.75, 1.05), (1.0, 2.9, 1.0), (-1.0, 2.9, 1.0)):
            meche(m, "brun", (x, -1.85, z), (x * .1, -.2, -1), lg, .32, .14, n=4)
        for x in (-.8, 0, .8):
            meche(m, "fauve", (x, -1.95, 3.35), (x * .2, -.35, -1), .8, .3, .12, n=4)

    with m.art("Cou"):
        m.loft([((0, -1.5, 3.4), 1.0, 1.1), ((0, -2.0, 3.7), .85, .95), ((0, -2.45, 3.9), .7, .8)], "brun", n=10)
    with m.art("Tete"):
        # grosse tête, front bombé, large museau crème
        m.loft(courbe([((0, -1.95, 4.0), .6, .65), ((0, -2.45, 4.05), 1.02, .95), ((0, -3.05, 3.9), .94, .86), ((0, -3.45, 3.6), .65, .56)], k=2), "brun", n=10)
        m.loft(courbe([((0, -3.2, 3.45), .6, .48), ((0, -3.65, 3.35), .74, .5), ((0, -4.02, 3.32), .58, .4)], k=2), "creme", n=10, exposant=.8)
        with m.miroir():
            m.bloc("sombre", (.3, -4.04, 3.5), (.13, .08, .1), n=8)
            m.oeil((.57, -3.38, 4.05), (.45, -.88, .12), .29, .23, incl=.12, iris="oeil", contour="creme", pupille="sombre", reflet="ivoire", fente=False)
            tube(m, "fauve", [(.22, -3.55, 4.3), (.6, -3.42, 4.42), (.92, -3.05, 4.35)], [.09, .12, .05])
            # oreilles tombantes
            m.loft([((.85, -2.45, 4.15), .22, .14), ((1.35, -2.5, 4.0), .3, .12), ((1.8, -2.55, 3.65), 0, 0)], "brun", n=8, debut="rond", fin="pointe")
            m.loft([((.95, -2.6, 4.1), .15, .05), ((1.34, -2.64, 3.98), .2, .05), ((1.65, -2.66, 3.72), 0, 0)], "creme", n=6, debut="rond", fin="pointe")
            # cornes en lyre
            m.corne("corne", courbe([((.62, -2.4, 4.75), 0), ((1.35, -2.35, 4.9), 0), ((1.95, -2.4, 5.4), 0), ((1.95, -2.5, 6.05), 0), ((1.55, -2.6, 6.55), 0)], k=2) and
                    [(.62, -2.4, 4.75), (1.25, -2.35, 4.82), (1.78, -2.38, 5.15), (2.02, -2.42, 5.65), (1.9, -2.5, 6.15), (1.55, -2.62, 6.55)], .3, n=8)
            tube(m, "or", [(1.7, -2.38, 5.08), (1.84, -2.39, 5.26)], .27, n=8)
        # frange sur le front
        for x, z, lg, role in ((0, 4.85, .85, "creme"), (.33, 4.82, .72, "creme"), (-.33, 4.82, .72, "creme"), (.62, 4.7, .55, "fauve"), (-.62, 4.7, .55, "fauve")):
            meche(m, role, (x * .8, -2.85, z), (x * .5, -.9, -.45), lg, .23, .11, n=4)
        for x in (-.3, 0, .3):
            meche(m, "fauve", (x, -2.45, 4.95), (x, -.1, 1), .45, .2, .1, n=4)
    with m.art("Machoire"):
        m.loft([((0, -2.8, 3.15), .55, .26), ((0, -3.45, 2.95), .52, .2), ((0, -3.92, 2.97), .36, .14)], "creme", n=10)
        tube(m, "sombre", [(-.45, -3.88, 3.02), (0, -4.04, 2.98), (.45, -3.88, 3.02)], .045, n=4)
        for x, lg in ((0, .75), (.28, .55), (-.28, .55)):
            meche(m, "fauve", (x, -3.35, 2.85), (x * .3, -.1, -1), lg, .2, .1, n=4)

    # collier et cloches
    with m.art("Cou"):
        tube(m, "rouge", [(1.0, -2.0, 3.6), (.75, -2.4, 2.8), (0, -2.7, 2.5), (-.75, -2.4, 2.8), (-1.0, -2.0, 3.6)], .17, n=6)
        cloche(m, 0, -2.92, 2.05, .36)
        cloche(m, .72, -2.62, 2.3, .28)
        cloche(m, -.72, -2.62, 2.3, .28)

    # tapis et ballots
    for art, y0, y1 in (("Poitrine", -1.1, .0), ("Colonne", .0, .9), ("Bassin", .9, 1.8)):
        with m.art(art):
            ym = (y0 + y1) / 2
            for role, dy, l, e in (("rouge", 0, 1.0, 0), ("or", y1 - ym - .08, .12, .03), ("bleu", 0, .34, .02)):
                w = (y1 - y0) * l if l == 1.0 else l
                prof = [(-1.85 - e, 3.2), (-1.6 - e, 4.2 + e), (-.9, 4.82 + e), (0, 4.98 + e), (.9, 4.82 + e), (1.6 + e, 4.2 + e), (1.85 + e, 3.2)]
                for (x1, z1), (x2, z2) in zip(prof, prof[1:]):
                    face(m, role, [(x1, ym + dy - w / 2, z1), (x2, ym + dy - w / 2, z2), (x2, ym + dy + w / 2, z2), (x1, ym + dy + w / 2, z1)], ((x1 + x2) / 2, 0, (z1 + z2) / 2 - 3))
                    face(m, role, [(x1 * .98, ym + dy - w / 2, z1 - .03), (x2 * .98, ym + dy - w / 2, z2 - .03), (x2 * .98, ym + dy + w / 2, z2 - .03), (x1 * .98, ym + dy + w / 2, z1 - .03)], (-(x1 + x2) / 2, 0, 3 - (z1 + z2) / 2))
    with m.art("Colonne"):
        ballot(m, (-.75, .0, 5.45), (1.45, 1.6, 1.05), "bleu", "or")
        ballot(m, (.78, .1, 5.4), (1.45, 1.55, .95), "rouge", "creme")
        ballot(m, (.1, 1.45, 5.35), (1.8, 1.15, .95), "rouge", "or")
        ballot(m, (-.05, .25, 6.35), (1.5, 1.3, .9), "bleu", "creme")
        # tapis roulé au sommet
        tube(m, "rouge", [(-1.05, 1.15, 6.15), (1.05, 1.15, 6.15)], .34, n=8)
        for x in (-.7, 0, .7):
            tube(m, "or", [(x - .09, 1.15, 6.15), (x + .09, 1.15, 6.15)], .37, n=8)
    with m.art("Bassin"):
        tube(m, "sombre", [(1.2, 1.7, 4.65), (2.05, 1.8, 4.85), (2.15, 1.8, 4.5)], .07, n=4)
        revolution(m, "or", [(0, .34), (.34, .34), (.2, .46), (0, .5)], n=6, centre=(2.15, 1.8, 3.92))
        revolution(m, "flamme", [(.22, -.2), (.26, .34)], n=6, centre=(2.15, 1.8, 3.92))
        revolution(m, "or", [(0, -.4), (.28, -.3), (.24, -.18), (0, -.16)], n=6, centre=(2.15, 1.8, 3.92))
        for k in range(6):
            t = k / 6 * math.tau
            tube(m, "rouge", [(2.15 + math.cos(t) * .24, 1.8 + math.sin(t) * .24, 3.7), (2.15 + math.cos(t) * .28, 1.8 + math.sin(t) * .28, 4.3)], .035, n=4)

    with m.miroir():
        for haut, mid, pied, y in (("EpauleAvG", "CoudeAvG", "PatteAvG", -1.12), ("HancheArG", "GenouArG", "PatteArG", 1.45)):
            with m.art(haut):
                m.loft([((.85, y, 2.9), .5, .6), ((1.08, y, 2.25), .56, .62), ((1.1, y, 1.5), .42, .45)], "brun", n=10)
                for dx, dy in ((.45, -.15), (.42, .3), (0, -.55)):
                    meche(m, "brun", (1.08 + dx, y + dy, 2.1), (dx * .2, dy * .2, -1), .8, .26, .11, n=4)
            with m.art(mid):
                m.loft([((1.1, y, 1.65), .42, .44), ((1.1, y - .02, 1.1), .38, .4), ((1.1, y - .04, .55), .42, .44)], "brun", n=10)
                for dx, dy in ((.36, 0), (0, -.38), (.26, -.28)):
                    meche(m, "fauve", (1.1 + dx, y + dy, 1.25), (dx * .25, dy * .25, -1), .65, .22, .09, n=4)
            with m.art(pied):
                m.loft([((1.1, y - .05, .6), .4, .42), ((1.1, y - .12, .02), .52, .58)], "sombre", n=10, debut="rond", fin="plat")
                m.loft([((1.1, y - .07, .5), .45, .47), ((1.1, y - .08, .38), .48, .5)], "creme", n=10)

    with m.art("Queue1"):
        m.loft([((0, 2.3, 3.7), .26, .26), ((0, 2.75, 3.4), .34, .34), ((0, 2.85, 2.95), .34, .34)], "brun", n=8)
    with m.art("Queue2"):
        m.loft([((0, 2.82, 3.1), .34, .34), ((0, 2.95, 2.4), .48, .45), ((0, 3.0, 1.5), 0, 0)], "fauve", n=8, fin="pointe")
        for x, y in ((.3, 0), (-.3, 0), (0, .3)):
            meche(m, "creme", (x, 2.9 + y, 2.5), (x * .4, y, -1), .9, .22, .1, n=4)
    m.fermer()


THEME = "sable"
JEU = {"m1": "corne", "allure": "lourd", "cone": {"variante": "balayage", "effet": "repousse"}, "charge": {"variante": "ruee"}}
