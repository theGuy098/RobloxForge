"""Mammouth glacier (fiche 05) : bête de guerre haute en avant, défenses en croissant à pointes de glace, autel de bois et cristaux."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "mammouth_glacier", "Quadrupede", 10, 8800, "boss"
ARTICULATIONS_EN_PLUS = {"Trompe1": "Tete", "Trompe2": "Trompe1"}
MATIERES = {
    "brun": {"hex": "#6B4A3A", "matiere": "poil"},
    "roux": {"hex": "#A9745B", "matiere": "poil"},
    "peau": {"hex": "#A9745B", "matiere": "peau"},
    "givre": {"hex": "#EAF7FF", "matiere": "poil"},
    "glace": {"hex": "#9FE3FF", "matiere": "cristal"},
    "azur": {"hex": "#4FB3E8", "matiere": "cristal"},
    "ivoire": {"hex": "#F4F0E6", "matiere": "os"},
    "or": {"hex": "#C9A24B", "matiere": "metal"},
    "bois": {"hex": "#7A5232", "matiere": "bois"},
    "corde": {"hex": "#B08D57", "matiere": "tissu"},
    "sombre": {"hex": "#2B1A14", "matiere": "cuir"},
    "oeil": {"hex": "#C9862B", "matiere": "cuir"},
}


def prisme(m, base, direction, L, r, role="glace"):
    b, d = V(base), V(direction).normalized()
    m.loft([(b - d * .2, r * .8, r * .8), (b + d * L * .68, r, r), (b + d * L, 0, 0)], role, n=6, debut="rien", fin="pointe")


def anneau(m, c, axe, r, e, role, n=10):
    c, a = V(c), V(axe).normalized()
    revolution(m, role, [(r * .93, -e), (r, -e * .6), (r, e * .6), (r * .93, e)], n=n, axe=a, centre=c)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 2.5, 4.4)), ("Colonne", (0, 1.0, 5.0)), ("Poitrine", (0, -.5, 5.4)),
                 ("Cou", (0, -1.8, 6.1)), ("Tete", (0, -2.5, 6.5)), ("Machoire", (0, -3.5, 5.0)), ("Trompe1", (0, -4.5, 4.7)), ("Trompe2", (0, -5.0, 2.9)),
                 ("Queue1", (0, 3.8, 4.8)), ("Queue2", (0, 4.3, 3.8))):
        m.pivot(n, p)

    laine = lambda f: "roux" if f.h > .45 else "brun"
    with m.art("Poitrine"):
        m.loft(courbe([((0, -2.0, 5.2), 1.6, 1.8), ((0, -1.1, 5.6), 2.55, 2.45), ((0, .1, 5.8), 2.7, 2.45), ((0, 1.0, 5.3), 2.3, 2.0)], k=2), laine, n=12)
    with m.art("Colonne"):
        m.loft([((0, .6, 5.2), 2.3, 1.98), ((0, 1.6, 4.85), 2.2, 1.82), ((0, 2.3, 4.6), 2.15, 1.75)], laine, n=12)
    with m.art("Bassin"):
        m.loft(courbe([((0, 2.0, 4.65), 2.1, 1.72), ((0, 3.0, 4.6), 2.0, 1.7), ((0, 3.9, 4.45), 1.0, 1.0)], k=2), laine, n=12)
    # trois rangées de mèches triangulaires sur les flancs
    with m.miroir():
        for i, (y, x, zc) in enumerate(((-1.4, 2.35, 5.6), (-.5, 2.62, 5.75), (.4, 2.68, 5.7), (1.3, 2.3, 5.1), (2.2, 2.15, 4.75), (3.05, 1.95, 4.65))):
            art = "Poitrine" if y < .7 else ("Colonne" if y < 1.9 else "Bassin")
            with m.art(art):
                meche(m, "brun", (x - .05, y, zc - .7), (.12, .25, -1), 1.75 + .3 * hasard(i, 1), .52, .2, cote=(0, 1, 0), n=4)
                meche(m, "roux", (x, y + .4, zc + .35), (.2, .35, -1), 1.45 + .25 * hasard(i, 2), .48, .18, cote=(0, 1, 0), n=4)
                meche(m, "brun", (x * .82, y + .15, zc + 1.4), (.55, .5, -.75), 1.25, .45, .18, cote=(0, 1, 0), n=4)
    with m.art("Bassin"):
        for x in (-1.3, -.45, .45, 1.3):
            meche(m, "brun", (x, 3.7, 4.2), (x * .1, .25, -1), 1.6, .48, .18, n=4)
        with m.miroir():
            for x, z in ((.6, 3.3), (1.4, 3.45)):
                m.corne("glace", [(x, 3.55, z), (x, 3.62, z - .75)], .13, n=4)
    with m.art("Poitrine"):
        for x in (-1.6, -.8, 0, .8, 1.6):
            meche(m, "brun", (x, -2.0, 4.0), (x * .08, -.2, -1), 1.5, .48, .18, n=4)

    with m.art("Cou"):
        m.loft([((0, -1.3, 5.9), 1.7, 1.75), ((0, -2.3, 6.35), 1.55, 1.65), ((0, -2.9, 6.45), 1.4, 1.5)], "brun", n=10)
    with m.art("Tete"):
        # front bombé, face plus claire
        m.loft(courbe([((0, -2.2, 6.6), 1.2, 1.25), ((0, -3.0, 6.85), 1.82, 1.72), ((0, -3.9, 6.6), 1.62, 1.55), ((0, -4.55, 5.85), 1.05, 1.0)], k=2),
               lambda f: "peau" if f.t > .55 and f.h < .55 else "roux", n=12)
        with m.miroir():
            m.oeil((.92, -4.6, 6.55), (.36, -.92, .1), .47, .33, incl=.3, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False, cerne=1.3)
            # sourcils givrés, froncés
            tube(m, "givre", [(.22, -4.8, 6.82), (.75, -4.9, 7.15), (1.35, -4.55, 7.42), (1.95, -3.9, 7.45)], [.16, .34, .3, .04], n=6)
            for x, z, lg in ((1.05, 7.35, .8), (1.55, 7.45, .9)):
                meche(m, "givre", (x, -4.45, z), (.6, -.1, .6), lg, .22, .11, cote=(0, -1, 0), n=4)
            # oreilles en éventail bordées de givre
            m.plaque("givre", [(1.55, -2.75, 7.75), (2.55, -2.7, 8.1), (3.35, -2.6, 7.35), (3.3, -2.6, 6.1), (2.65, -2.7, 5.25), (1.65, -2.8, 5.55)], .28)
            m.plaque("peau", [(1.6, -2.93, 7.45), (2.5, -2.9, 7.75), (2.98, -2.82, 7.15), (2.93, -2.82, 6.3), (2.5, -2.9, 5.7), (1.7, -2.97, 5.9)], .14)
            # poches des défenses
            m.loft([((.75, -3.9, 5.35), .6, .6), ((1.0, -4.55, 4.9), .5, .5)], "peau", n=10)
        # toupet
        for x, z, lg, role in ((0, 8.35, 1.3, "roux"), (.55, 8.3, 1.15, "brun"), (-.55, 8.3, 1.15, "brun"), (1.05, 8.0, .9, "roux"), (-1.05, 8.0, .9, "roux")):
            meche(m, role, (x, -3.35, z), (x * .5, -.75, .35), lg, .38, .16, n=4)
        for x, lg in ((-.35, 1.0), (.35, 1.0), (0, 1.2)):
            meche(m, "brun", (x, -2.7, 8.45), (x, .2, 1), lg, .35, .15, n=4)
        # trompe : départ, large bandeau doré
        anneau(m, (0, -4.7, 5.2), (0, .72, 1), .76, .24, "or")
        m.loft([((0, -4.15, 5.9), .8, .75), ((0, -4.75, 5.1), .68, .66), ((0, -4.85, 4.45), .6, .6)], "peau", n=10, cote=(1, 0, 0))
    with m.art("Machoire"):
        m.loft([((0, -3.2, 5.0), .9, .4), ((0, -4.0, 4.65), .7, .3), ((0, -4.35, 4.55), .35, .18)], "brun", n=10)
        for x, lg in ((0, 1.1), (.45, .85), (-.45, .85)):
            meche(m, "brun", (x, -3.75, 4.4), (x * .2, -.15, -1), lg, .32, .14, n=4)

    with m.art("Trompe1"):
        m.loft([((0, -4.8, 4.75), .63, .63), ((0, -5.1, 3.8), .52, .52), ((0, -5.15, 2.9), .42, .42)], "peau", n=10, cote=(1, 0, 0))
        anneau(m, (0, -5.02, 4.05), (0, .33, 1), .59, .07, "brun")
        for y, z, r in ((-5.13, 3.4, .5), (-5.16, 3.1, .46)):
            anneau(m, (0, y, z), (0, .12, 1), r, .05, "brun")
    with m.art("Trompe2"):
        m.loft([((0, -5.15, 3.0), .43, .43), ((0, -5.25, 2.2), .36, .36), ((0, -5.6, 1.75), .31, .31), ((0, -6.1, 1.9), .3, .3), ((0, -6.35, 2.3), .36, .36)],
               "peau", n=10, cote=(1, 0, 0), fin="plat")
        for y, z, a, r in ((-5.2, 2.55, (0, .15, 1), .42), (-5.3, 2.05, (0, .6, .8), .38), (-5.85, 1.8, (0, 1, -.1), .34)):
            anneau(m, (0, y, z), a, r, .05, "brun")
        m.bloc("sombre", (0, -6.37, 2.34), (.2, .18, .1), n=8)

    # défenses : grands croissants à pointe de glace
    with m.art("Tete"):
        with m.miroir():
            d = courbe([((1.0, -4.4, 4.95), .42), ((1.65, -4.9, 3.8), .45), ((2.35, -5.6, 3.15), .43), ((2.8, -6.45, 3.3), .38), ((2.75, -7.05, 4.05), .31)], k=2)
            m.loft([(p, r, r) for p, r in d], "ivoire", n=8, debut="rond", fin="rond")
            m.loft([((2.77, -6.98, 3.92), .36, .36), ((2.45, -7.3, 4.85), .3, .3), ((1.9, -7.25, 5.6), .17, .17), ((1.4, -7.0, 6.0), 0, 0)], "glace", n=6, debut="rond", fin="pointe")
            anneau(m, (1.45, -4.75, 4.15), V((.6, -.45, -1.1)), .56, .24, "or")
            anneau(m, (2.76, -6.98, 3.93), V((-.1, -.5, .8)), .43, .14, "or")

    # pattes en colonnes, bracelets de glace, trois ongles
    for n, q in (("EpauleAv", (1.75, -.9, 4.5)), ("CoudeAv", (1.95, -1.0, 2.5)), ("PatteAv", (2.0, -1.05, .7)),
                 ("HancheAr", (1.6, 2.6, 3.9)), ("GenouAr", (1.8, 2.65, 2.2)), ("PatteAr", (1.85, 2.65, .7))):
        m.pivot2(n, q)
    with m.miroir():
        for haut, mid, pied, x, y, z in (("EpauleAvG", "CoudeAvG", "PatteAvG", 1.95, -1.0, 4.6), ("HancheArG", "GenouArG", "PatteArG", 1.8, 2.65, 4.0)):
            with m.art(haut):
                m.loft([((x - .35, y, z + .4), .85, .95), ((x - .05, y, z - .6), 1.02, 1.08), ((x, y, z - 2.2), .84, .86)], "brun", n=10)
                for dx, dy in ((.9, -.3), (.9, .45), (.25, -.95), (.25, .95)):
                    meche(m, "roux" if dx > .5 else "brun", (x + dx * .95, y + dy * .95, z - .85), (dx * .2, dy * .2, -1), 1.25, .4, .15, n=4)
            with m.art(mid):
                m.loft([((x, y, z - 1.95), .84, .86), ((x + .02, y - .03, 1.5), .75, .77), ((x + .05, y - .05, .65), .82, .84)], "brun", n=10)
                anneau(m, (x + .05, y - .05, 1.15), (0, 0, 1), .92, .28, "glace", n=10)
                anneau(m, (x + .05, y - .05, 1.15), (0, 0, 1), .96, .07, "azur", n=10)
            with m.art(pied):
                m.loft([((x + .05, y - .05, .8), .83, .85), ((x + .05, y - .1, .03), .96, 1.0)], "roux", n=10, debut="rond", fin="plat")
                for a in (-.6, 0, .6):
                    m.bloc("ivoire", (x + .05 + math.sin(a) * .9, y - .1 - math.cos(a) * .94, .26), (.25, .2, .27), n=7)

    # autel dorsal : plateforme de bois sanglée, frises, coins dorés
    with m.art("Poitrine"):
        def poutre(c, t, role="bois"):
            boite(m, role, c, t, biseau=.2)
        y0, y1, w = -1.3, 2.0, 1.75
        ym, ly = (y0 + y1) / 2, y1 - y0
        poutre((0, ym, 7.95), (2 * w, ly, .55))
        for y in (y0, y1):
            poutre((0, y, 8.25), (2 * w + .25, .34, .4))
            poutre((0, y, 9.15), (2 * w + .1, .22, .26))
        for x in (-w, w):
            poutre((x, ym, 8.25), (.34, ly, .4))
            poutre((x, ym, 9.15), (.22, ly, .26))
            for y in (y0, ym, y1):
                poutre((x, y, 8.7), (.3, .3, 1.35))
                poutre((x, y, 9.45), (.36, .36, .18), "or")
        for y in (y0 - .15, y1 + .15):
            poutre((0, y, 8.02), (2 * w - .2, .08, .1), "or")
            poutre((0, y, 8.5), (2 * w - .2, .08, .1), "or")
        # frises dorées (signes inventés : chevrons à point)
        for y, s in ((y0 - .2, -1), (y1 + .2, 1)):
            for x in (-1.2, -.4, .4, 1.2):
                tube(m, "or", [(x - .24, y, 8.14), (x, y, 8.36), (x + .24, y, 8.14)], .055, n=4, cote=(0, 1, 0))
                m.bloc("or", (x, y, 8.15), (.06, .05, .06), n=5)
        with m.miroir():
            for y in (-.7, .15, 1.0, 1.65):
                tube(m, "or", [(w + .2, y - .22, 8.14), (w + .2, y, 8.36), (w + .2, y + .22, 8.14)], .055, n=4, cote=(1, 0, 0))
            # sangles de corde jusque sous le ventre
            for y, xs in ((-.9, 2.72), (1.1, 2.5)):
                tube(m, "corde", [(w, y, 7.95), (xs * .9, y, 7.2), (xs + .12, y, 5.9), (xs * .95, y, 4.5), (1.2, y, 3.4)], .14, n=5, cote=(0, 1, 0))
                anneau(m, (xs + .24, y, 6.1), (1, 0, 0), .3, .09, "or", n=8)
        # sept cristaux inégaux
        prisme(m, (0, .35, 8.1), (0, .02, 1), 4.0, .68)
        with m.miroir():
            prisme(m, (.82, -.15, 8.1), (.2, -.08, 1), 3.1, .48)
            prisme(m, (.78, 1.1, 8.1), (.18, .18, 1), 2.6, .45, "azur")
        prisme(m, (0, -.75, 8.1), (0, -.22, 1), 2.3, .42, "azur")
        prisme(m, (0, 1.45, 8.1), (0, .25, 1), 2.9, .45)

    with m.art("Queue1"):
        m.loft([((0, 3.7, 4.9), .34, .34), ((0, 4.2, 4.4), .28, .28), ((0, 4.3, 3.75), .25, .25)], "brun", n=8)
    with m.art("Queue2"):
        m.loft([((0, 4.3, 3.85), .26, .26), ((0, 4.35, 3.0), .2, .2)], "brun", n=8)
        anneau(m, (0, 4.34, 3.15), (0, 0, 1), .27, .1, "corde", n=8)
        for x, y in ((.15, 0), (-.15, 0), (0, .15)):
            meche(m, "roux", (x, 4.35 + y, 3.1), (x, y, -1), 1.0, .22, .12, n=4)
    m.fermer()


THEME = "glace"
JEU = {"m1": "corne", "allure": "lourd", "cone": {"variante": "souffle", "effet": "gel"}, "charge": {"variante": "ruee"}}
