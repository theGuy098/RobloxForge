"""Sangsue lanterne (fiche 86, sans image) : ver annelé dressé, ventouse ronde à deux couronnes de dents, anneaux luisants, antennes à perles."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "sangsue_lanterne", "Serpentiforme", 5.5, 3600, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "nuit": {"hex": "#3A2440", "matiere": "peau"},
    "violet": {"hex": "#6B3A6E", "matiere": "peau"},
    "mauve": {"hex": "#A55C8C", "matiere": "peau"},
    "rose": {"hex": "#E0A6B8", "matiere": "os"},
    "lueur": {"hex": "#C6FF5E", "matiere": "lueur"},
    "gorge": {"hex": "#2A1A2E", "matiere": "cuir"},
}

# de la queue vers la tête : (centre, rayon)
CORPS = [((.25, 2.55, .3), .22), ((.8, 1.85, .48), .5), ((.45, 1.05, .72), .95), ((0, .75, 1.55), .88), ((0, .5, 2.3), .82),
         ((0, .2, 3.0), .78), ((0, -.1, 3.65), .76), ((0, -.4, 4.2), .7)]


def peau(f):
    return "mauve" if f.c ** 2 < 2 and f.h < -.4 else "violet"


def anneau(m, a, b, t, r, role, ep=.13):
    a, b = V(a), V(b)
    d = (b - a).normalized()
    c = a.lerp(b, t)
    L(m, [(c - d * ep, r * .9, r * .9), (c, r, r), (c + d * ep, r * .9, r * .9)], role, n=12, debut="plat", fin="plat")


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Tete", CORPS[7][0])
    noms = ["S7", "S6", "S5", "S4", "S3", "S2", "S1"]
    for i, nom in enumerate(noms):
        (a, ra), (b, rb) = CORPS[i], CORPS[i + 1]
        m.pivot(nom, b)
        with m.art(nom):
            a, b = V(a), V(b)
            mi = a.lerp(b, .5)
            L(m, [(a, ra * .82, ra * .82), (a.lerp(b, .25), (ra * 3 + rb) / 4 * 1.04, (ra * 3 + rb) / 4 * 1.04),
                  (mi, (ra + rb) / 2 * 1.05, (ra + rb) / 2 * 1.05), (b, rb * .84, rb * .84)], "violet" if i % 2 else "mauve", n=12)
            if 1 <= i <= 5:
                anneau(m, a, b, .9, rb * 1.1, "lueur", .09)
            if i:
                anneau(m, a, b, .3, (ra * 3 + rb) / 4 * 1.09, "nuit", .07)
    # pustules claires des flancs
    for nom, i in (("S6", 1), ("S5", 2), ("S4", 3), ("S3", 4), ("S2", 5), ("S1", 6)):
        (a, ra), (b, rb) = CORPS[i], CORPS[i + 1]
        with m.art(nom):
            for x in (1, -1):
                for t, z, q in ((.55, .1, .12), (.75, -.35, .08)):
                    c, r = V(a).lerp(V(b), t), (ra + (rb - ra) * t)
                    p = sur_peau(m, c + V((2.5 * x, 0, z * r * .6)), (-x, 0, 0))
                    if p:
                        m.bloc("rose", p[0], (q * .8, q, q), n=5)
    # bourrelet de base
    with m.art("S5"):
        L(m, [((.45, 1.05, .12), 1.1, 1.1), ((.4, 1.0, .5), 1.2, 1.2), ((.3, .95, .85), .9, .9)], "nuit", n=12, cote=(1, 0, 0))
    # épines dorsales
    for nom, i, t in (("S6", 1, .7), ("S5", 2, .5), ("S4", 3, .25), ("S4", 3, .75), ("S3", 4, .35), ("S3", 4, .8), ("S2", 5, .4), ("S1", 6, .4)):
        (a, ra), (b, rb) = CORPS[i], CORPS[i + 1]
        c, r = V(a).lerp(V(b), t), ra + (rb - ra) * t
        with m.art(nom):
            p = c + V((0, r * .9, r * .25))
            d = V((0, 1, .55)).normalized()
            m.corne("mauve", [p, p + d * .38, p + d * .62 + V((0, .05, .15))], .17)
            m.bloc("rose", p + d * .62 + V((0, .05, .15)), (.06, .06, .08), n=5)
    # tête-ventouse évasée, tournée vers l'avant et un peu vers le haut
    with m.art("Tete"):
        c = V((0, -.4, 4.2))
        axe = V((0, -1, .12)).normalized()
        L(m, [((0, -.1, 3.75), .68, .68), ((0, -.35, 4.2), .82, .8), (c + axe * .35, .8, .8)], "violet", n=12)
        revolution(m, ["violet", "nuit", "mauve", "rose", "gorge", "gorge"],
                   [(.72, .1), (1.05, .72), (1.16, 1.0), (.98, 1.14), (.8, 1.0), (.42, .72), (0, .55)], n=14, axe=axe, centre=c)
        for k in range(14):
            a = (k + .5) / 14 * math.tau
            rad = V((math.cos(a), 0, math.sin(a)))
            m.bloc("mauve", c + axe * 1.04 + rad * 1.07, (.12, .12, .12), n=5)
        u = V((1, 0, 0))
        v = axe.cross(u).normalized()
        for nb, r, h, long, dec in ((12, .8, 1.02, .34, 0), (9, .45, .76, .26, .5)):
            for k in range(nb):
                a = (k + dec) / nb * math.tau
                rad = u * math.cos(a) + v * math.sin(a)
                m.crocs("rose", [c + axe * h + rad * r], axe * .55 - rad * .75, long, .12 if nb > 8 else .09)
        m.bloc("lueur", c + axe * .62, (.14, .1, .14), n=6)
        with m.miroir():
            pts = [(.45, -.35, 4.85), (.62, -.4, 5.4), (.85, -.7, 5.72)]
            tube(m, "mauve", pts, [.13, .09, .06])
            m.bloc("lueur", (.88, -.75, 5.78), (.2, .2, .2), n=8)
            for p, r in (((.7, -.1, 4.6), .11), ((.8, -.35, 4.0), .09)):
                m.bloc("lueur", p, (r, r, r), n=5)


THEME = "poison"
JEU = {"m1": "morsure", "allure": "rampant", "cone": {"variante": "attrape", "effet": "attire"}, "charge": {"variante": "ruee"}}
