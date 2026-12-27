"""02 · Lanterne des abysses (rare) : poisson-lanterne, grosse tête-gueule, crocs, leurre en cage lumineuse."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "lanterne_des_abysses", "Flottant", 7, 5800, "rare"
ARTICULATIONS_EN_PLUS = {"Machoire": "Tete"}
MATIERES = {
    "nuit": {"hex": "#153A50", "matiere": "ecaille"}, "bleu": {"hex": "#1C5470", "matiere": "ecaille"},
    "turquoise": {"hex": "#38E1D0", "matiere": "lueur"}, "pale": {"hex": "#E9F7C9", "matiere": "cristal"}, "iris": {"hex": "#D8F27A", "matiere": "cristal"},
    "violet": {"hex": "#7A3E8E", "matiere": "plume"}, "ivoire": {"hex": "#F2EBDD", "matiere": "os"},
    "sombre": {"hex": "#0A1822", "matiere": "peau"}, "bouche": {"hex": "#4A2450", "matiere": "peau"},
    "membrane": {"hex": "#2F6E86", "matiere": "plume"}, "langue": {"hex": "#8E4A96", "matiere": "peau"},
}
Z = V((0, 0, 1))


def peau(f):
    return "violet" if f.h > .8 and f.p.y > -.6 else ("nuit" if f.h > .3 else "bleu")


def voile(m, racine, bouts, ep=.08):
    """Membrane à rayons : éventail depuis une racine."""
    r = V(racine)
    for i, b in enumerate(bouts):
        b = V(b)
        tube(m, "violet", [r, r.lerp(b, .55), b], [.14, .08, .025], n=5)
        if i < len(bouts) - 1:
            c = V(bouts[i + 1])
            mi = b.lerp(c, .5).lerp(r, .2)
            m.plaque("membrane", [r, b, mi], ep)
            m.plaque("membrane", [r, mi, c], ep)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .6, 3.8))
    m.pivot("Tete", (0, .2, 3.8))
    m.pivot("Machoire", (0, .1, 2.8))
    m.pivot2("Bras", (2.25, .2, 3.4))
    with m.art("Tete"):
        # voûte du crâne et dos, gueule ouverte dessous
        L(m, [((0, 1.9, 3.8), 1.25, 1.3), ((0, .9, 4.15), 2.3, 1.85), ((0, -.3, 4.5), 2.5, 1.65), ((0, -1.3, 4.65), 2.2, 1.35), ((0, -2.0, 4.6), 1.55, .9)], peau, n=14, fin="rond")
        # fond de gueule violet
        L(m, [((0, .9, 3.2), 1.7, 1.0), ((0, -.4, 3.35), 1.85, .7), ((0, -1.2, 3.4), 1.4, .4)], "bouche", n=12, debut="rond", fin="rond")
        # lèvre supérieure épaisse
        levre = [(-2.0, -.4, 3.25), (-1.85, -1.55, 3.65), (-1.1, -2.2, 3.95), (0, -2.4, 4.05), (1.1, -2.2, 3.95), (1.85, -1.55, 3.65), (2.0, -.4, 3.25)]
        tube(m, "bleu", levre, [.18, .24, .28, .3, .28, .24, .18], n=8)
        for x, y, z, L_ in ((.3, -2.33, 3.9, 1.0), (.8, -2.2, 3.85, .6), (1.3, -1.98, 3.72, .95), (1.7, -1.6, 3.55, .5), (1.92, -1.05, 3.35, .6)):
            for s in (-1, 1):
                m.corne("ivoire", [(s * x, y, z), (s * x * .98, y - .14, z - L_ * .55), (s * x * .94, y - .02, z - L_)], .14)
        with m.miroir():
            # yeux globuleux
            c, a = V((1.3, -1.85, 5.25)), V((.3, -.95, .05)).normalized()
            revolution(m, ["nuit", "nuit"], [(.72, -.45), (.74, .02), (.6, .1)], n=14, centre=c, axe=a)
            revolution(m, ["pale", "pale", "pale"], [(.6, .08), (.52, .28), (.3, .42), (0, .47)], n=14, centre=c, axe=a)
            revolution(m, "iris", [(.38, .34), (.28, .5), (0, .52)], n=14, centre=c, axe=a)
            revolution(m, "sombre", [(.22, .46), (.14, .55), (0, .57)], n=10, centre=c, axe=a)
            m.bloc("ivoire", c + a * .6 + V((.12, 0, .13)), (.07, .07, .07))
            tube(m, "nuit", [(.45, -2.05, 5.75), (1.25, -2.0, 6.05), (2.05, -1.55, 5.7)], [.12, .24, .1], n=7)
            # taches lumineuses
            for o, k in (((1, .1, .25), .17), ((1, .7, .5), .13), ((1, -.3, -.1), .1), ((.8, .9, .9), .11), ((1, .45, 0), .08), ((.7, .3, .9), .09)):
                p, nv = sur_peau(m, (0, .1, 4.3), o)
                m.bloc("turquoise", p, (k, k, k), n=6, k=1)
            # écailles de joue en rangs
            for k, oz in enumerate((.35, .1, -.15)):
                for j in range(4):
                    p, nv = sur_peau(m, (0, .1, 4.3), (1, .25 + j * .42 + .2 * (k % 2), oz))
                    meche(m, "bleu" if (j + k) % 2 else "nuit", p, (0, 1, -.1), .55, .24, .09, n=6)
            # ouïe
            tube(m, "violet", [(2.0, .2, 5.0), (2.42, .55, 4.1), (2.05, .65, 3.1)], [.05, .13, .05], n=6)
        # plaques du front
        for y, z, l in ((-1.55, 5.85, .5), (-.75, 6.1, .65), (.15, 6.02, .6)):
            meche(m, "bleu", (0, y, z), (0, .9, .1), l * 1.5, l, .14, n=6)
        # arête dorsale : 7 épines et membrane
        ep = [((0, -.1, 6.0), (0, .15, 6.9)), ((0, .4, 5.95), (0, .85, 6.95)), ((0, .9, 5.75), (0, 1.5, 6.75)), ((0, 1.35, 5.4), (0, 2.1, 6.3)),
              ((0, 1.75, 5.0), (0, 2.6, 5.7)), ((0, 2.1, 4.6), (0, 2.95, 5.1)), ((0, 2.45, 4.35), (0, 3.15, 4.65))]
        for i, (a, b) in enumerate(ep):
            tube(m, "violet", [a, V(a).lerp(V(b), .55) + V((0, -.02, .1)), b], [.17, .1, .02], n=6)
            if i < 6:
                c, d = ep[i + 1]
                m.plaque("membrane", [a, b, V(b).lerp(V(d), .5).lerp(V(a).lerp(V(c), .5), .35), d, c], .08, normale=(1, 0, 0))
        # leurre : tige courbe puis cage de corail autour de l'ampoule
        tige = courbe([((0, -.6, 5.95), .22, .22), ((-.2, -.9, 7.3), .17, .17), ((-.9, -1.5, 7.85), .14, .14), ((-1.9, -2.0, 7.7), .11, .11), ((-2.3, -2.2, 7.1), .09, .09)], k=2)
        tube(m, "membrane", [s[0] for s in tige], [s[1] for s in tige], n=8)
        c = V((-2.3, -2.2, 6.5))
        m.bloc("pale", c, (.33, .33, .36), n=8, k=2)
        haut, bas = c + Z * .58, c - Z * .55
        anneaux = [[c + V((math.cos(k / 5 * math.tau + dec) * .52, math.sin(k / 5 * math.tau + dec) * .52, z)) for k in range(5)] for dec, z in ((0, .24), (math.tau / 10, -.24))]
        for k in range(5):
            for a, b in ((haut, anneaux[0][k]), (anneaux[0][k], anneaux[0][(k + 1) % 5]), (anneaux[0][k], anneaux[1][k]), (anneaux[1][k], anneaux[0][(k + 1) % 5]),
                         (anneaux[1][k], anneaux[1][(k + 1) % 5]), (anneaux[1][k], bas)):
                tube(m, "turquoise", [a, b], .055, n=4)
        revolution(m, "violet", [(.24, 0), (.14, .16), (0, .2)], n=8, centre=haut - Z * .06)
    with m.art("Machoire"):
        L(m, [((0, .7, 1.95), 1.6, .65), ((0, -.3, 1.65), 2.05, .7), ((0, -1.3, 1.40), 1.85, .62), ((0, -2.2, 1.50), 1.2, .48)], lambda f: "violet" if f.h < -.75 else "bleu", n=14)
        lm = [(-1.95, -.3, 2.30), (-1.8, -1.45, 1.95), (-1.1, -2.35, 1.85), (0, -2.65, 1.85), (1.1, -2.35, 1.85), (1.8, -1.45, 1.95), (1.95, -.3, 2.30)]
        tube(m, "nuit", lm, [.18, .25, .28, .3, .28, .25, .18], n=8)
        L(m, [((0, .5, 2.35), .8, .2), ((0, -.7, 2.15), .95, .22), ((0, -1.7, 2.10), .55, .14)], "langue", n=10)
        for x, y, z, L_ in ((.25, -2.6, 2.45, .65), (.65, -2.48, 2.45, 1.1), (1.15, -2.3, 2.45, .65), (1.55, -1.9, 2.5, .95), (1.82, -1.35, 2.58, .55), (1.9, -.8, 2.7, .45)):
            for s in (-1, 1):
                m.corne("ivoire", [(s * x, y, z - .45), (s * x * .98, y - .12, z - .45 + L_ * .55), (s * x * .93, y + .03, z - .45 + L_)], .14)
    with m.art("Corps"):
        q = [((0, 1.5, 3.8), 1.5, 1.45), ((0, 2.5, 3.7), .85, .95), ((0, 3.3, 3.6), .42, .55), ((0, 3.9, 3.55), .25, .36)]
        L(m, q, peau, n=12, debut="rien")
        voile(m, (0, 3.75, 3.55), [(0, 5.0, 5.3), (0, 5.3, 4.4), (0, 4.6, 3.55), (0, 5.3, 2.7), (0, 4.9, 1.85)])
        with m.miroir():
            for p, k in (((.82, 2.55, 4.0), .11), ((.45, 3.2, 3.75), .08)):
                m.bloc("turquoise", p, (k, k, k), n=6, k=1)
            voile(m, (.9, .6, 2.3), [(1.9, 1.5, 1.6), (1.5, 1.9, 1.3), (1.0, 1.9, 1.5)], ep=.06)
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Bras" + c):
            voile(m, (s * 2.15, .2, 3.45), [(s * 3.5, .45, 4.75), (s * 4.0, .75, 4.0), (s * 3.95, .95, 3.0), (s * 3.3, 1.0, 2.2)])
            m.bloc("bleu", (s * 2.2, .2, 3.45), (.3, .4, .45), n=8, k=2)


THEME = "eau"
COULEURS_EFFET = ((56, 225, 208), (233, 247, 201))
JEU = {"m1": "morsure", "allure": "glissant", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
