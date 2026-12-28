"""Grimoire vorace (fiche 11) : livre volant ouvert en gueule pleine de crocs, œil serti au fermoir, marque-page fourchu, mains spectrales violettes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "grimoire_vorace", "Flottant", 7, 5000, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "cuir": {"hex": "#5A1E2C", "matiere": "cuir"},
    "rouge": {"hex": "#8E3140", "matiere": "cuir"},
    "page": {"hex": "#F1E2BF", "matiere": "tissu"},
    "page_ombre": {"hex": "#CDB68C", "matiere": "tissu"},
    "or": {"hex": "#D4A23A", "matiere": "metal"},
    "gorge": {"hex": "#4A1622", "matiere": "peau"},
    "nuit": {"hex": "#221A2B", "matiere": "cuir"},
    "fer": {"hex": "#5C5766", "matiere": "metal"},
    "spectre": {"hex": "#6B45C8", "matiere": "cristal"},
    "violet": {"hex": "#8A5CFF", "matiere": "lueur"},
    "iris": {"hex": "#B48CFF", "matiere": "lueur"},
    "blanc": {"hex": "#FFF6E0", "matiere": "lueur"},
}
A = math.radians(34)
LARGE = 1.2
S = V((0, 1.5, 3.7))


def rep(s):
    """Repère d'une moitié (s = 1 haut, -1 bas) : avant, dehors."""
    return V((0, -math.cos(A), s * math.sin(A))), V((0, math.sin(A), s * math.cos(A)))


def P(s, x, d, h):
    f, n = rep(s)
    return S + V((x * LARGE, 0, 0)) + f * d + n * h


def dalle(m, s, x0, x1, d0, d1, h0, h1, role, dessous=None):
    n = rep(s)[1]
    f = rep(s)[0]
    c = [[P(s, x, d, h) for x, d in ((x0, d0), (x1, d0), (x1, d1), (x0, d1))] for h in (h0, h1)]
    face(m, dessous or role, c[0], -n)
    face(m, role, c[1], n)
    for i, vers in enumerate((-f, V((1, 0, 0)), f, V((-1, 0, 0)))):
        j = (i + 1) % 4
        face(m, role, [c[0][i], c[0][j], c[1][j], c[1][i]], vers)


def dent(m, base, d, long, r):
    b, d = V(base), V(d).normalized()
    m.loft([(b, r, r * .7), (b + d * long * .5, r * .72, r * .5), (b + d * long, 0, 0)], "page", n=4, debut="plat", fin="pointe")


def moitie(m, s):
    f, n = rep(s)
    # couverture : plat de cuir, cadre en relief, coins d'or
    dalle(m, s, -2.45, 2.45, -.05, 3.5, .55, .85, "cuir")
    for x in (-2.32, 2.32):
        tube(m, "rouge", [P(s, x, 0, .88), P(s, x, 3.4, .88)], .16, n=5, cote=(1, 0, 0))
    for d in (.2, 3.38):
        tube(m, "rouge", [P(s, -2.35, d, .88), P(s, 2.35, d, .88)], .15, n=5)
    for x in (-2.4, 2.4):
        dalle(m, s, x - .3, x + .3, 2.95, 3.6, .46, .97, "or")
        m.bloc("or", P(s, x * .96, 3.1, 1.0), (.14, .14, .14), n=6)
    # emblème inventé : étoile à huit pointes et anneau
    c = P(s, 0, 1.75, .9)
    revolution(m, "or", [(.45, -.05), (.62, .02), (.52, .1), (.42, .0)], n=8, axe=n, centre=c)
    for k in range(6):
        a = k / 6 * math.tau
        v = V((math.cos(a), 0, 0)) + f * math.sin(a)
        m.loft([(c + v * .6, .11, .05), (c + v * (1.15 if k % 2 == 0 else .9), 0, 0)], "or", n=4, debut="plat", fin="pointe", cote=v.cross(n))
    m.bloc("violet", c + n * .05, (.17, .17, .17), n=6)
    # pages en couches
    for i, (h0, h1, x, d, r) in enumerate(((.42, .56, 2.2, 3.28, "page"), (.3, .42, 2.12, 3.15, "page_ombre"), (.17, .3, 2.22, 3.24, "page"), (.07, .17, 2.1, 3.1, "page_ombre"), (-.03, .07, 2.17, 3.18, "page"))):
        dalle(m, s, -x, x, .2, d, h0, h1, r)
    # intérieur de la gueule : palais sombre cerné d'une gencive
    dalle(m, s, -1.75, 1.75, .25, 2.7, -.1, .0, "gorge")
    tube(m, "rouge", [P(s, -1.85, .5, -.08), P(s, -1.85, 2.75, -.08), P(s, -.9, 2.98, -.1), P(s, 0, 2.9, -.1), P(s, .9, 2.98, -.1), P(s, 1.85, 2.75, -.08), P(s, 1.85, .5, -.08)], .22, n=6, cote=n)
    for x, l in ((-1.6, .95), (-1.12, .6), (-.66, .75), (-.22, .5), (.22, .5), (.66, .75), (1.12, .6), (1.6, .95)):
        dent(m, P(s, x, 2.95, -.12), -n + f * .08, l, .23)
    for x in (-1.85, 1.85):
        for d, l in ((2.35, .6), (1.75, .45), (1.15, .32)):
            dent(m, P(s, x, d, -.12), -n + V((-.05 * x, 0, 0)), l, .17)


def main(m, s):
    c = V((3.95 * s, -.7, 3.1))
    # gantelet : manchette, paume, quatre doigts crochus et pouce
    m.loft([(c + V((.45 * s, .15, -1.15)), .46, .46), (c + V((.3 * s, .08, -.75)), .34, .34), (c + V((.2 * s, .05, -.45)), .3, .3)], "spectre", n=8, debut="plat", fin="plat")
    for z, r in ((-1.1, .52), (-.55, .4)):
        q = c + V((.25 * s - (z + .8) * s * .2, .07, z))
        tube(m, "nuit", [q + V((math.cos(t / 6 * math.tau) * r, math.sin(t / 6 * math.tau) * r, 0)) for t in range(7)], .09, n=3, cote=(0, 0, 1), debut="rien", fin="rien")
    m.loft([(c + V((.18 * s, .03, -.5)), .34, .26), (c + V((.05 * s, 0, -.05)), .55, .3), (c + V((0, -.05, .35)), .52, .24)], "spectre", n=8, debut="plat", fin="rond", exposant=.8)
    for i, (dx, z, l) in enumerate(((-.42, .3, .72), (-.14, .4, .9), (.16, .4, .86), (.44, .28, .66))):
        b = c + V((dx * s, -.02, z))
        k = b + V((dx * s * .35, -.12, l * .62))
        q = k + V((dx * s * .05 - .1 * s, -.45, l * .25))
        tube(m, "spectre", [b, k, q], [.17, .15, .12], n=5)
        m.bloc("nuit", k, (.17, .17, .13), n=5, k=1)
        m.griffe("violet", q, (-.2 * s, -.7, -.3), .34, .1)
    tube(m, "spectre", [c + V((-.4 * s, 0, -.2)), c + V((-.85 * s, -.25, .05)), c + V((-.85 * s, -.65, .35))], [.2, .16, .11], n=6)
    m.griffe("violet", c + V((-.85 * s, -.65, .35)), (-.1 * s, -.6, .4), .3, .1)
    m.bloc("violet", c + V((0, -.3, -.05)), (.2, .1, .2), n=6)
    for dx, z, l in ((.45, -.9, .9), (-.3, -1.05, .7), (.3, .1, .75), (.05, -1.2, .8)):
        meche(m, "violet", c + V((dx * s, .25, z)), (dx * s, .5, 1), l, .2, .1, n=4)


def feuille(m, c, u, v, l=.8, h=1.0):
    c, u, v = V(c), V(u).normalized(), V(v).normalized()
    n = u.cross(v).normalized()
    pts = [c - u * l / 2 - v * h / 2, c + u * l / 2 - v * h / 2 + n * .1, c + u * l / 2 + v * h / 2, c - u * l / 2 + v * h / 2 + n * .12]
    m.plaque("page", pts, .06)
    for k in (-.15, .2):
        tube(m, "page_ombre", [c - u * l * .33 + v * h * k + n * .08, c + u * l * .3 + v * h * k + n * .1], .03, n=3)


def chaine(m, p, d, nb):
    p, d = V(p), V(d).normalized()
    for i in range(nb):
        c = p + d * (.3 * i + .15)
        u = V((1, 0, 0)) if i % 2 else V((0, 1, 0))
        u = (u - d * u.dot(d)).normalized()
        tube(m, "fer", [c + d * math.cos(t / 5 * math.tau) * .21 + u * math.sin(t / 5 * math.tau) * .13 for t in range(6)], .075, n=3, cote=d.cross(u), debut="rien", fin="rien")


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", tuple(S))
    m.pivot("Tete", tuple(S))
    m.pivot2("Bras", (4.0, -.7, 2.7))
    with m.art("Corps"):
        moitie(m, -1)
        # reliure ronde à nerfs
        L(m, [((-2.9, 1.75, 3.7), .55, .72), ((2.9, 1.75, 3.7), .55, .72)], "cuir", n=10, cote=(0, 1, 0), debut="plat", fin="plat")
        for x in (-2.8, -1.45, 0, 1.45, 2.8):
            L(m, [((x - .14, 1.77, 3.7), .65, .83), ((x + .14, 1.77, 3.7), .65, .83)], "or" if abs(x) > 2.5 else "rouge", n=10, cote=(0, 1, 0), debut="plat", fin="plat")
        for x in (-.6, .6):
            tube(m, "or", [(x - .25, 2.34, 3.9), (x, 2.36, 3.5), (x + .25, 2.34, 3.9)], .06, n=4, cote=(0, 1, 0))
        # fond de gorge
        L(m, [((0, 1.55, 3.7), 2.2, .65), ((0, .75, 3.7), 2.15, .8), ((0, .2, 3.7), 1.45, .6)], "nuit", n=10, exposant=.7)
        # marque-page : langue fourchue
        L(m, courbe([((0, .4, 3.35), .42, .1), ((0, -.6, 3.15), .52, .1), ((0, -1.3, 2.55), .5, .09), ((0, -1.85, 2.1), .46, .08), ((0, -1.9, 1.35), .42, .08), ((0, -1.75, .8), .4, .07)], k=2),
          "rouge", n=6, cote=(1, 0, 0))
        for s in (-1, 1):
            m.loft([((.2 * s, -1.75, .85), .2, .07), ((.34 * s, -1.85, .35), .13, .05), ((.5 * s, -2.05, 0), 0, 0)], "rouge", n=5, debut="rien", fin="pointe")
        tube(m, "gorge", [(0, -.6, 3.27), (0, -1.33, 2.67), (0, -1.95, 2.12), (0, -2.0, 1.35), (0, -1.84, .85)], .055, n=4)
        with m.miroir():
            chaine(m, P(-1, 2.3, 3.2, .7), (.12, .1, -1), 5)
            chaine(m, (1.9, 2.2, 3.4), (.15, .1, -1), 4)
        # pages en tornade
        for i, (x, y, z) in enumerate(((-3.3, .3, 6.2), (3.2, .9, 6.5), (-2.1, 1.6, 7.0), (2.0, -.2, 7.1), (-3.6, 1.2, 1.3), (3.4, .2, 1.0), (-2.3, -.6, .5), (2.5, 1.5, .6))):
            a = i * 1.9
            feuille(m, (x, y, z), (math.cos(a), .2, math.sin(a)), (-math.sin(a), .5, math.cos(a)), .6, .8)
    with m.art("Tete"):
        moitie(m, 1)
        # éventail de pages dressées au sommet
        for i, x in enumerate((-1.75, -1.2, -.7, .7, 1.2, 1.75)):
            b = P(1, x, 2.2 - .12 * (i % 2), .8)
            h = .9 + .25 * (i % 2)
            m.plaque("page" if i % 2 else "page_ombre", [b + V((-.3, 0, 0)), b + V((.3, 0, 0)), b + V((.3 + x * .3, .25, h)), b + V((-.3 + x * .3, .4, h + .2))], .08)
        # grand œil serti dans son fermoir d'or
        c = P(1, 0, 3.3, .55)
        d = V((0, -1, .06)).normalized()
        revolution(m, "or", [(0, -.35), (.92, -.15), (.98, .1), (.72, .28), (.6, .12)], n=14, axe=d, centre=c)
        for k in range(8):
            a = k / 8 * math.tau
            v = V((math.cos(a), 0, math.sin(a)))
            m.loft([(c + v * .85, .2, .1), (c + v * (1.42 if k % 2 == 0 else 1.18), 0, 0)], "or", n=4, debut="plat", fin="pointe", cote=v.cross(d))
        m.bloc("iris", c + d * .16, (.65, .24, .6), n=12, k=2)
        m.bloc("violet", c + d * .34, (.42, .1, .46), n=10, k=2)
        m.bloc("or", c + d * .4, (.26, .08, .36), n=8, k=2)
        m.bloc("nuit", c + d * .47, (.09, .05, .34), n=6, k=2)
        m.bloc("blanc", c + d * .5 + V((.2, 0, .2)), (.09, .04, .09), n=6)
        # paupières froncées
        for s in (-1, 1):
            tube(m, "cuir", [c + V((.95 * s, -.3, .55)), c + V((.4 * s, -.48, .5)), c + V((0, -.5, .3))], [.1, .15, .1], n=6)
    with m.miroir():
        with m.art("BrasG"):
            main(m, 1)


THEME = "encre"
COULEURS_EFFET = ((138, 92, 255), (241, 226, 191))
JEU = {"m1": "morsure", "allure": "glissant", "cone": {"variante": "tourbillon", "effet": "saignement"}, "charge": {"variante": "ruee"}}
