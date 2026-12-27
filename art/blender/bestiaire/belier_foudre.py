"""Bélier foudre (fiche 10) : toison en boules facettées, chanfrein bleu nuit à rune, cornes d'or en spirale démesurées, tapis runique,
arcs en zigzag entre les cornes, queue en éclair."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "belier_foudre", "Quadrupede", 8, 6900, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "toison": {"hex": "#FAFBFF", "matiere": "peau"},
    "toison_ombre": {"hex": "#DCE3F3", "matiere": "peau"},
    "gris": {"hex": "#7D8BB5", "matiere": "poil"},
    "nuit": {"hex": "#26335C", "matiere": "metal"},
    "tapis": {"hex": "#2E4274", "matiere": "tissu"},
    "or": {"hex": "#B68A45", "matiere": "metal"},
    "or_vif": {"hex": "#FFD93B", "matiere": "metal"},
    "sombre": {"hex": "#161D38", "matiere": "cuir"},
    "ivoire": {"hex": "#FFFFFF", "matiere": "os"},
    "eclair": {"hex": "#6FD8FF", "matiere": "lueur"},
}


def boule(m, role, c, r, n=6, k=0, aplat=1.0):
    """Boule facettée, légèrement irrégulière."""
    x, y, z = c
    a = r * aplat
    axe = (hasard(k, 1) * .35, hasard(k, 2) * .35, 1)
    revolution(m, role, [(0, -a), (r, -a * .3), (r * .74, a * .65), (0, a)], n=n, centre=(x, y, z), axe=axe)


def toison(m, centre, rayons, nb, r, k0, garde=lambda p: True):
    """Boules semées régulièrement sur un ellipsoïde."""
    c, (rx, ry, rz) = V(centre), rayons
    for i in range(nb):
        h = 1 - 2 * (i + .5) / nb
        t = i * 2.39996
        s = math.sqrt(1 - h * h)
        p = c + V((math.cos(t) * s * rx, math.sin(t) * s * ry, h * rz))
        if garde(p):
            boule(m, "toison_ombre" if h < -.45 else "toison", p, r * (1 + .15 * hasard(i, k0)), k=i + k0)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.3, 3.75)), ("Colonne", (0, .4, 3.8)), ("Poitrine", (0, -.6, 3.85)),
                 ("Cou", (0, -1.3, 4.55)), ("Tete", (0, -1.75, 5.35)), ("Machoire", (0, -2.2, 4.85)), ("Queue1", (0, 2.3, 4.2)), ("Queue2", (0, 2.65, 4.05))):
        m.pivot(n, p)
    for n, q in (("EpauleAv", (.95, -1.0, 3.2)), ("CoudeAv", (1.0, -1.15, 2.2)), ("PatteAv", (1.0, -1.25, 1.35)),
                 ("HancheAr", (.95, 1.35, 3.2)), ("GenouAr", (1.05, 1.2, 2.25)), ("PatteAr", (1.05, 1.55, 1.4))):
        m.pivot2(n, q)

    # tronc : un noyau plein, couvert de boules
    for art, c, ry, nb, y0, y1 in (("Poitrine", (0, -.65, 3.9), 1.05, 21, -9, -.1), ("Colonne", (0, .4, 3.85), .85, 16, -.1, .8), ("Bassin", (0, 1.3, 3.85), 1.0, 21, .8, 9)):
        with m.art(art):
            L(m, [((0, c[1] - ry, c[2]), .6, .65), ((0, c[1], c[2]), 1.3, 1.2), ((0, c[1] + ry, c[2]), .65, .65)], "toison", n=10, debut="rond", fin="rond")
            toison(m, c, (1.35, ry, 1.25), nb, .48, int(c[1] * 10) + 40)
    with m.art("Cou"):
        L(m, [((0, -1.1, 4.1), .9, .85), ((0, -1.6, 4.85), .7, .7), ((0, -1.85, 5.5), .5, .5)], "toison", n=10, debut="rond", fin="rond")
        toison(m, (0, -1.45, 4.4), (.95, .8, .85), 16, .4, 90)

    # tête : chanfrein bleu nuit, museau clair
    with m.art("Tete"):
        L(m, courbe([((0, -1.55, 5.65), .5, .52), ((0, -2.15, 5.65), .7, .7), ((0, -2.75, 5.25), .48, .48), ((0, -3.2, 4.92), .34, .34), ((0, -3.4, 4.84), .24, .24)], k=2),
          lambda f: "toison" if f.t > .78 or f.h < -.5 else "nuit", n=10, fin="rond")
        L(m, [((0, -2.0, 6.34), .42, .06), ((0, -2.5, 6.02), .26, .08), ((0, -3.0, 5.4), .16, .07), ((0, -3.15, 5.2), 0, 0)], "nuit", n=6, fin="pointe")
        for x in (-1, 1):
            tube(m, "or", [(x * .42, -2.0, 6.4), (x * .27, -2.52, 6.1), (x * .17, -3.0, 5.48), (0, -3.18, 5.25)], .055, n=4)
        rune = V((0, -2.55, 6.13))
        for pts in (((-.0, .12, .28), (-.17, -.08, .06), (0, -.24, -.17), (.17, -.08, .06), (0, .12, .28)), ((-.14, -.32, -.34), (0, -.24, -.17), (.14, -.32, -.34))):
            tube(m, "eclair", [rune + V((x, y, z)) for x, y, z in pts], .04, n=4)
        boule(m, "sombre", (0, -3.56, 4.93), .13, k=3, aplat=.7)
        boule(m, "toison", (0, -1.9, 6.45), .3, k=5)
        with m.miroir():
            m.oeil((.55, -2.55, 5.62), (.75, -.65, .1), .22, .17, incl=.45, iris="eclair", contour="sombre", pupille="eclair", reflet="ivoire")
            tube(m, "or", [(.22, -2.82, 5.72), (.58, -2.5, 5.9), (.7, -2.05, 5.98)], [.07, .11, .05])
            tube(m, "sombre", [(.12, -3.48, 4.95), (.22, -3.38, 4.88)], .045, n=5)
            L(m, [((.55, -1.7, 5.75), .14, .16), ((1.05, -1.75, 5.45), .2, .1), ((1.45, -1.85, 5.2), 0, 0)], "gris", n=6, debut="rond", fin="pointe")
    with m.art("Machoire"):
        L(m, [((0, -2.2, 4.85), .42, .22), ((0, -2.8, 4.7), .3, .16), ((0, -3.25, 4.6), .18, .1)], "toison", n=8)
        for x, lg in ((0, .9), (.16, .65), (-.16, .65)):
            meche(m, "toison", (x, -2.85, 4.62), (x * .3, -.1, -1), lg, .17, .1, n=4)

    # cornes en spirale : un tour et trois quarts, cannelées d'or vif
    with m.art("Tete"), m.miroir():
        pts = []
        for i in range(34):
            u = i / 33
            th = u * math.tau * 1.68 - .25
            r = (1.3 * (1 - u) + .5 * u) * min(1, .5 + u * 3)
            x = .35 + 1.85 * min(1, u * 1.7) + .15 * u
            ep = .4 * (1 - u) ** .7 + .05
            if i % 6 == 2:
                ep *= 1.14
            pts.append(((x, -1.75 + math.sin(th) * r, 5.65 + math.cos(th) * r), ep, ep))
        m.loft(pts, lambda f: "or_vif" if f.i % 6 == 2 else "or", n=8, debut="rond", fin="rond")

    # arcs électriques en zigzag
    with m.art("Tete"):
        with m.miroir():
            for pts in (((.5, -1.75, 7.1), (1.0, -1.9, 7.75), (1.35, -1.7, 7.35), (1.95, -1.85, 7.9), (2.45, -1.7, 7.15)),
                        ((2.5, -1.9, 6.7), (3.0, -2.0, 6.35), (2.7, -1.9, 5.9), (3.15, -2.0, 5.3), (2.55, -1.95, 4.75))):
                tube(m, "eclair", list(pts), [.03, .09, .08, .07, .01], n=4, debut="pointe", fin="pointe", cote=(0, 1, 0))
        tube(m, "eclair", [(-.5, -1.7, 7.1), (-.18, -1.75, 7.5), (.1, -1.7, 7.1), (.5, -1.75, 7.1)], [.04, .08, .07, .04], n=4, cote=(0, 1, 0))

    # tapis de selle : drap bleu bordé d'or, franges et runes
    for art, y0, y1 in (("Colonne", -.25, .5), ("Bassin", .5, 1.25)):
        with m.art(art):
            def arc(y, g=1.0):
                return [V((math.sin(a) * 1.78 * g, y, 3.9 + math.cos(a) * 1.6 * g)) for a in [(-1.9 + 3.8 * i / 12) for i in range(13)]]
            a, b = arc(y0), arc(y1)
            ai, bi = arc(y0, .95), arc(y1, .95)
            for i in range(12):
                role = "or" if i in (0, 11) else "tapis"
                q = [a[i], a[i + 1], b[i + 1], b[i]]
                face(m, role, q, sum(q, V()) / 4 - V((0, (y0 + y1) / 2, 3.9)))
                q = [ai[i], ai[i + 1], bi[i + 1], bi[i]]
                face(m, "nuit", q, V((0, (y0 + y1) / 2, 3.9)) - sum(q, V()) / 4)
                if art == "Colonne":
                    face(m, "or", [a[i], a[i + 1], ai[i + 1], ai[i]], (0, -1, 0))
                else:
                    face(m, "or", [b[i], b[i + 1], bi[i + 1], bi[i]], (0, 1, 0))
            for i in (0, 12):
                face(m, "or", [a[i], b[i], bi[i], ai[i]], (0, 0, -1))
            tube(m, "or_vif", arc(y0 if art == "Colonne" else y1, 1.015), .07, n=4, cote=(0, 1, 0))
            for i in (0, 12):
                for k in range(4):
                    p = a[i].lerp(b[i], (k + .5) / 4)
                    tube(m, "or_vif", [p, p + V((0, 0, -.38))], [.07, .015], n=4)
            ym = (y0 + y1) / 2
            with m.miroir():
                for dz, th in ((0, 1.5), (0, .85)):
                    c = V((math.sin(th) * 1.8, ym, 3.9 + math.cos(th) * 1.62))
                    haut = V((-math.cos(th), 0, math.sin(th))) * .34
                    avant = V((0, .26, 0))
                    tube(m, "or_vif", [c + haut, c + avant, c - haut, c - avant, c + haut], .045, n=4)

    # pattes : gris bleuté, poignets de laine, sabots fendus dorés
    def sabot(x, y, z):
        L(m, [((x, y, z + .52), .27, .27), ((x, y - .02, z + .36), .3, .3)], "or_vif", n=8, debut="rond", fin="plat")
        for s in (-1, 1):
            L(m, [((x + s * .15, y - .04, z + .4), .16, .24), ((x + s * .19, y - .14, z), .19, .34)], "or", n=7, debut="rond", fin="plat")

    for c, s, leve in (("G", 1, 0), ("D", -1, 0)):
        with m.art("EpauleAv" + c):
            L(m, [((s * .75, -1.0, 3.7), .3, .45), ((s * 1.0, -1.05, 3.0), .45, .5), ((s * 1.0, -1.15 - leve * .5, 2.15 + leve * .35), .27, .3)], "gris", n=8)
            for i in range(5):
                t = i / 5 * math.tau
                boule(m, "toison", (s * 1.0 + math.cos(t) * .28, -1.05 + math.sin(t) * .28, 3.15), .34, k=i + 7)
        coude = V((s * 1.0, -1.15 - leve * .5, 2.2 + leve * .35))
        pied = V((s * 1.0, -1.3 - leve * .35, .1 + leve * 1.0))
        with m.art("CoudeAv" + c):
            L(m, [(coude, .27, .3), (coude.lerp(pied, .5), .2, .2), (pied + V((0, 0, .4)), .22, .23)], "gris", n=8)
        with m.art("PatteAv" + c):
            sabot(pied.x, pied.y, pied.z - .1)
    with m.miroir():
        with m.art("HancheArG"):
            L(m, [((.7, 1.4, 3.7), .3, .5), ((1.0, 1.35, 3.0), .5, .65), ((1.05, 1.2, 2.2), .28, .34)], "gris", n=8)
            for i in range(5):
                t = i / 5 * math.tau
                boule(m, "toison", (1.02 + math.cos(t) * .3, 1.33 + math.sin(t) * .36, 3.15), .38, k=i + 17)
        with m.art("GenouArG"):
            L(m, [((1.05, 1.2, 2.35), .29, .34), ((1.05, 1.62, 1.35), .21, .24), ((1.05, 1.5, .5), .22, .24)], "gris", n=8)
        with m.art("PatteArG"):
            sabot(1.05, 1.45, 0)

    # queue en éclair
    with m.art("Queue1"):
        boule(m, "toison", (0, 2.45, 4.3), .45, k=31)
        tube(m, "eclair", [(0, 2.6, 4.35), (.15, 3.0, 4.2), (-.08, 2.95, 3.85)], [.14, .13, .1], n=4)
    with m.art("Queue2"):
        tube(m, "eclair", [(-.08, 2.95, 3.85), (.12, 3.25, 3.6), (-.03, 3.2, 3.2), (.05, 3.45, 2.75)], [.1, .12, .08, .005], n=4, fin="pointe")

    m.fermer()


THEME = "foudre"
JEU = {"m1": "corne", "allure": "bondissant", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "ruee", "effet": "etourdit"}}
