"""Hydre des roseaux (fiche 87, sans image) : jeune hydre trapue, trois cous (rageur, rusé, endormi), collerettes de roseaux, nénuphars, queue en massue de joncs."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "hydre_des_roseaux", "Quadrupede", 6, 5300, "rare"
ARTICULATIONS_EN_PLUS = {"CouG": "Poitrine", "TeteG": "CouG", "CouD": "Poitrine", "TeteD": "CouD"}
MATIERES = {
    "canard": {"hex": "#2F5D50", "matiere": "ecaille"},
    "vert": {"hex": "#4E8C6A", "matiere": "ecaille"},
    "roseau": {"hex": "#B8C77A", "matiere": "feuille"},
    "ventre": {"hex": "#B8C77A", "matiere": "peau"},
    "violet": {"hex": "#7A4E8C", "matiere": "feuille"},
    "creme": {"hex": "#EDE3B8", "matiere": "peau"},
    "ivoire": {"hex": "#EDE3B8", "matiere": "os"},
    "oeil": {"hex": "#FFB000", "matiere": "lueur"},
    "bouche": {"hex": "#7A4E8C", "matiere": "peau"},
    "sombre": {"hex": "#15261F", "matiere": "cuir"},
}


def peau(f):
    return "creme" if f.h < -.45 else "vert"


def cou(m, nom, pts):
    with m.art(nom):
        L(m, [(p, r, r) for p, r in zip(pts, (.56, .42, .36, .36))], lambda f: "creme" if f.h > .55 else ("canard" if int(f.i) % 2 else "vert"), n=8, cote=(1, 0, 0))
        for i in (1, 2):
            p = V(pts[i])
            meche(m, "canard", p + V((0, .3, .08)), (0, .5, 1), .5, .14, .09, cote=(1, 0, 0), n=4)


def roseaux(m, c, ry, k=1.0):
    """Collerette de roseaux derrière la tête, vue de face : lames longues et courtes."""
    c = V(c) + V((0, ry, 0))
    for i in range(9):
        a = i / 9 * math.tau
        o = V((math.cos(a), 0, math.sin(a)))
        lon = (.72 if i % 2 else .52) * k
        meche(m, "roseau" if i % 2 else "vert", c + o * .5, o + V((0, .22, 0)), lon, .17 * k, .07, cote=(-o.z, 0, o.x), n=4)
    for a in (math.pi * .32, math.pi * .68):
        o = V((math.cos(a), 0, math.sin(a)))
        tube(m, "roseau", [c + o * .5, c + o * 1.15 * k], [.04, .03], n=4)
        tube(m, "sombre", [c + o * 1.05 * k, c + o * 1.4 * k], .09, n=4)


def crane(m, c, role="vert"):
    """Tête fermée (cous latéraux) : crâne large, museau rond, narines."""
    c = V(c)
    L(m, courbe([(c + V((0, .5, 0)), .4, .36), (c + V((0, .05, .06)), .68, .5), (c + V((0, -.5, -.06)), .5, .36), (c + V((0, -.98, -.1)), .42, .28), (c + V((0, -1.16, -.12)), .2, .14)], k=1),
      lambda f: "creme" if f.h < -.3 else role, n=8, cote=(1, 0, 0))
    for s in (-1, 1):
        m.bloc("sombre", c + V((s * .17, -1.08, .1)), (.06, .07, .05), n=5)
        m.corne("roseau", [c + V((s * .42, .15, .42)), c + V((s * .55, .45, .68)), c + V((s * .55, .75, .72))], .13, n=5)


def paupiere(m, p, s, incl, ep=.09):
    p = V(p)
    tube(m, "canard", [p + V((-s * .22, -.02, -incl)), p + V((0, -.07, 0)), p + V((s * .26, .06, incl))], [ep * .7, ep, ep * .5], n=5)


def modele(m):
    for n, p in (("Racine", (0, .5, 0)), ("Bassin", (0, 1.3, 1.7)), ("Colonne", (0, .5, 1.8)), ("Poitrine", (0, -.2, 1.9)),
                 ("Cou", (0, -.7, 2.5)), ("Tete", (0, -1.1, 4.75)), ("Machoire", (0, -1.15, 4.5)), ("Queue1", (0, 1.9, 1.6)), ("Queue2", (0, 3.0, 1.1)),
                 ("CouG", (.8, -.4, 2.4)), ("TeteG", (1.8, -.85, 4.15)), ("CouD", (-.8, -.4, 2.4)), ("TeteD", (-1.8, -.85, 3.6))):
        m.pivot(n, p)
    for n, p in (("EpauleAv", (1.05, -.45, 1.6)), ("CoudeAv", (1.4, -.55, .9)), ("PatteAv", (1.42, -.75, .35)),
                 ("HancheAr", (1.05, 1.45, 1.6)), ("GenouAr", (1.45, 1.35, .9)), ("PatteAr", (1.45, 1.4, .35))):
        m.pivot2(n, p)

    # corps trapu en trois tronçons, ventre à plaques
    for art, sec in (("Bassin", [((0, 2.2, 1.55), .55, .5), ((0, 1.65, 1.75), 1.25, .98), ((0, .8, 1.8), 1.38, 1.05)]),
                     ("Colonne", [((0, 1.0, 1.8), 1.36, 1.04), ((0, .3, 1.8), 1.42, 1.08), ((0, -.2, 1.82), 1.36, 1.06)]),
                     ("Poitrine", [((0, -.05, 1.82), 1.36, 1.05), ((0, -.75, 1.9), 1.16, 1.0), ((0, -1.0, 1.85), .85, .8), ((0, -1.22, 1.85), .25, .25)])):
        with m.art(art):
            L(m, sec, peau, n=9, cote=(1, 0, 0), fin="pointe" if art == "Poitrine" else "rond")
    for art, liste in (("Poitrine", ((-1.2, 2.2, .55), (-1.28, 1.82, .66), (-1.17, 1.45, .66), (-.98, 1.12, .66))),
                       ("Colonne", ((-.3, .8, .7), (.25, .74, .72))), ("Bassin", ((.85, .76, .7), (1.45, .85, .6)))):
        with m.art(art):
            for y, z, w in liste:
                tube(m, "ventre", [(-w, y + .18, z + .08), (0, y, z), (w, y + .18, z + .08)], [.1, .17, .1], n=5, cote=(0, 0, 1) if art == "Poitrine" else (0, 1, 0))
    # écailles du dos et nénuphars fleuris
    for art, y, z in (("Poitrine", -.55, 2.82), ("Colonne", .35, 2.9), ("Bassin", 1.3, 2.75)):
        with m.art(art):
            for x in (-.8, .8):
                meche(m, "canard", (x, y, z - abs(x) * .32), (x * .3, 1, -.1), .65, .24, .1, n=4)
    for art, x, y, z in (("Poitrine", -.45, -.25, 2.9), ("Colonne", .55, .6, 2.88), ("Bassin", -.35, 1.45, 2.76)):
        with m.art(art):
            c = V((x, y, z))
            revolution(m, "vert", [(0, -.06), (.56, .0), (.6, .08), (.44, .06), (0, .08)], n=8, centre=c, axe=(x * .15, 0, 1))
            tube(m, "roseau", [c + V((0, 0, .09)), c + V((.45, .2, .1))], [.03, .015], n=4)
            tube(m, "roseau", [c + V((0, 0, .09)), c + V((-.4, .3, .1))], [.03, .015], n=4)
            for k in range(5):
                a = k / 5 * math.tau
                meche(m, "violet", c + V((0, -.05, .14)), (math.cos(a), math.sin(a), .85), .36, .13, .05, n=4)
            m.bloc("oeil", c + V((0, -.05, .25)), (.1, .1, .09), n=4)

    # pattes courtes et palmées
    with m.miroir():
        for h, g, p, noms in (((1.05, -.45, 1.65), (1.4, -.55, .9), (1.42, -.75, .35), ("EpauleAvG", "CoudeAvG", "PatteAvG")),
                              ((1.05, 1.45, 1.65), (1.45, 1.35, .9), (1.45, 1.4, .35), ("HancheArG", "GenouArG", "PatteArG"))):
            with m.art(noms[0]):
                L(m, [(h, .46, .52), (V(h).lerp(V(g), .5), .48, .5), (g, .34, .34)], "vert", n=7)
            with m.art(noms[1]):
                L(m, [(g, .33, .33), (p, .28, .28)], "vert", n=6)
                meche(m, "canard", V(g) + V((.22, 0, .05)), (.5, .4, -.5), .55, .17, .08, n=4)
            with m.art(noms[2]):
                x, y = p[0], p[1]
                L(m, [((x, y + .2, .3), .36, .28), ((x + .03, y - .3, .2), .45, .18)], "canard", n=8)
                for dx in (-.42, .02, .46):
                    bout = V((x + dx * 1.15, y - .85, .1))
                    tube(m, "canard", [(x + dx * .5, y - .25, .2), bout], [.17, .12], n=4)
                    m.griffe("ivoire", bout, (dx * .2, -1, -.1), .3, .1)
                m.plaque("roseau", [(x - .42, y - .7, .09), (x, y - .4, .12), (x + .46, y - .7, .09), (x + .26, y - .55, .09), (x, y - .78, .09), (x - .22, y - .55, .09)], .05)

    # queue en massue de joncs
    with m.art("Queue1"):
        L(m, [((0, 1.9, 1.6), .62, .55), ((0, 2.55, 1.35), .42, .4), ((0, 3.05, 1.15), .32, .32)], peau, n=7)
        meche(m, "canard", (0, 2.45, 1.7), (0, 1, .3), .55, .14, .1, cote=(1, 0, 0), n=4)
    with m.art("Queue2"):
        L(m, [((0, 2.95, 1.18), .32, .32), ((0, 3.5, 1.15), .24, .24)], peau, n=7)
        for x, z, dx, dz in ((0, 1.2, 0, .1), (.24, 1.15, .3, 0), (-.24, 1.15, -.3, 0), (.1, 1.35, .1, .42), (-.14, 1.0, -.15, -.2)):
            a, b = V((x, 3.35, z)), V((x + dx, 4.15, z + dz))
            tube(m, "roseau", [a, b], [.07, .06], n=4)
            tube(m, "sombre" if x else "violet", [b - (b - a) * .12, b + (b - a) * .45], [.17, .16], n=5)
            m.corne("roseau", [b + (b - a) * .45, b + (b - a) * .75], .06, n=4)

    cou(m, "Cou", [(0, -.6, 2.3), (0, -.3, 3.3), (0, -.55, 4.25), (0, -1.1, 4.85)])
    cou(m, "CouG", [(.75, -.45, 2.25), (1.55, -.2, 3.05), (1.95, -.35, 3.85), (1.85, -.9, 4.2)])
    cou(m, "CouD", [(-.75, -.45, 2.25), (-1.6, -.25, 2.9), (-2.0, -.45, 3.3), (-1.85, -.95, 3.6)])

    # tête centrale : rageuse, gueule ouverte, sourcils en V
    haut = [((0, -.8, 4.92), .44, .36), ((0, -1.3, 5.0), .74, .5), ((0, -1.85, 4.88), .56, .34), ((0, -2.3, 4.82), .46, .27), ((0, -2.52, 4.8), .2, .15)]
    bas = [((0, -.95, 4.42), .42, .2), ((0, -1.4, 4.38), .55, .2), ((0, -1.95, 4.38), .42, .17), ((0, -2.38, 4.4), .22, .11)]
    gueule(m, haut, bas, (0, -1.15, 4.55), .5, lambda f: "creme" if f.h < -.4 else "vert", lambda f: "creme",
           dents_haut=[(.62, .85, .24), (.85, .7, .34)], dents_bas=[(.6, .8, .18), (.85, .7, .28)], r_dent=.09, n=8)
    with m.art("Tete"):
        roseaux(m, (0, -1.05, 5.0), .12, 1.05)
        with m.miroir():
            m.oeil((.43, -1.82, 5.2), (.45, -1, .3), .28, .24, incl=.42, iris="oeil", contour="sombre")
            tube(m, "canard", [(.08, -2.0, 5.3), (.45, -1.83, 5.55), (.78, -1.45, 5.62)], [.1, .15, .06], n=6)
            m.bloc("sombre", (.17, -2.45, 4.93), (.07, .07, .05), n=5)
            m.corne("roseau", [(.42, -1.1, 5.4), (.6, -.75, 5.72), (.62, -.45, 5.75)], .15, n=5)
    # tête gauche : rusée, paupières obliques, sourire en coin
    with m.art("TeteG"):
        c = V((1.85, -1.1, 4.25))
        roseaux(m, c, .28, .9)
        crane(m, c)
        for s in (-1, 1):
            p = c + V((s * .36, -.56, .25))
            m.oeil(p, (s * .5, -1, .35), .25, .15, incl=.2, iris="oeil", contour="sombre", vers=s)
            paupiere(m, p + V((0, -.04, .15 + (.09 if s > 0 else 0))), s, .02 if s > 0 else .1)
        tube(m, "sombre", [c + V((-.42, -.82, -.2)), c + V((-.12, -1.14, -.26)), c + V((.24, -1.08, -.2)), c + V((.48, -.7, .0))], [.03, .045, .045, .03], n=5)
        m.crocs("ivoire", [c + V((.22, -1.1, -.2))], (.1, -.15, -1), .24, .07)
    # tête droite : endormie, paupières closes, fente de lueur, bâillement discret
    with m.art("TeteD"):
        c = V((-1.85, -1.15, 3.65))
        roseaux(m, c, .28, .9)
        crane(m, c)
        for s in (-1, 1):
            p = c + V((s * .36, -.54, .24))
            m.bloc("canard", p + V((0, .0, .02)), (.27, .2, .23), n=8)
            tube(m, "sombre", [p + V((-.24, -.17, .02)), p + V((0, -.23, -.09)), p + V((.24, -.17, .02))], [.03, .06, .03], n=4)
            tube(m, "oeil", [p + V((-.1, -.2, -.14)), p + V((.1, -.2, -.14))], .022, n=4)
        m.bloc("bouche", c + V((0, -1.1, -.25)), (.14, .1, .11), n=8)
        tube(m, "sombre", [c + V((-.34, -.92, -.18)), c + V((0, -1.18, -.14)), c + V((.34, -.92, -.18))], [.02, .035, .02], n=4)


THEME = "poison"
JEU = {"m1": "morsure", "allure": "lourd", "cone": {"variante": "jet", "effet": "poison"}, "charge": {"variante": "ruee"}}
