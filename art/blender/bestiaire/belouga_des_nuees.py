"""Bélouga des nuées (fiche 131) : baleineau blanc joufflu qui nage dans l'air, tapis-harnais doré à franges, évent qui souffle."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "belouga_des_nuees", "Flottant", 4.5, 3500, "commun"
ARTICULATIONS_EN_PLUS = {"Queue": "Corps"}
MATIERES = {
    "blanc": {"hex": "#EAF4FF", "matiere": "peau"},
    "pale": {"hex": "#A9CDF0", "matiere": "peau"},
    "bleu": {"hex": "#5C86C4", "matiere": "peau"},
    "rose": {"hex": "#F6C6D8", "matiere": "peau"},
    "or": {"hex": "#E8C15A", "matiere": "metal"},
    "jet": {"hex": "#7EF0E6", "matiere": "lueur"},
    "sombre": {"hex": "#1C2A4A", "matiere": "peau"},
    "ivoire": {"hex": "#FFFFFF", "matiere": "os"},
}


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Corps", (0, 0, 2.4)), ("Tete", (0, -.7, 2.5)), ("Queue", (0, 1.5, 2.4))):
        m.pivot(nom, p)
    m.pivot2("Bras", (1.2, -.45, 1.85))
    peau = lambda f: "pale" if f.h > .72 else "blanc"
    with m.art("Corps"):
        L(m, [((0, -.6, 2.3), 1.38, 1.3), ((0, .2, 2.3), 1.38, 1.28), ((0, .95, 2.3), 1.1, 1.05), ((0, 1.6, 2.4), .72, .7)], peau, n=16, debut="rien", fin="rien")
    with m.art("Tete"):
        # melon rond et bombé, petit museau
        L(m, [((0, -.6, 2.3), 1.38, 1.3), ((0, -1.35, 2.42), 1.36, 1.34), ((0, -1.95, 2.45), 1.05, 1.1), ((0, -2.25, 2.4), .62, .72)], peau, n=16, debut="rien", fin="rond")
        L(m, [((0, -1.7, 1.78), .92, .46), ((0, -2.4, 1.75), .68, .36), ((0, -2.72, 1.76), .38, .24)], "blanc", n=14, debut="rien", fin="rond")
        # grand sourire rose qui remonte aux joues
        pts = []
        for x, z in ((-.98, 2.08), (-.72, 1.86), (-.38, 1.72), (0, 1.68), (.38, 1.72), (.72, 1.86), (.98, 2.08)):
            p = sur_peau(m, (x, -6, z), (0, 1, 0))
            pts.append(p[0] + V((0, -.04, 0)) if p else V((x, -2.0, z)))
        tube(m, "sombre", pts, [.025, .045, .055, .06, .055, .045, .025], n=5, cote=(0, 1, 0))
        tube(m, "rose", [p + V((0, .0, -.11)) for p in pts[1:-1]], [.04, .09, .11, .09, .04], n=5, cote=(0, 1, 0))
        with m.miroir():
            p, n = sur_peau(m, (.82, -6, 2.55), (0, 1, 0))
            n = (n + V((0, -1.2, 0))).normalized()
            m.oeil(p + n * .08, n, .3, .34, incl=.08, iris="bleu", contour="sombre", pupille="sombre", reflet="ivoire", fente=False)
            q = sur_peau(m, (1.1, -6, 2.08), (0, 1, 0))
            if q:
                m.bloc("rose", q[0] + q[1] * .0, (.25, .12, .15), n=8)
        # évent et son jet de bouffées turquoise
        revolution(m, ["pale", "bleu", "sombre"], [(.34, 0), (.24, .17), (.15, .18), (0, .12)], n=9, centre=(0, -1.15, 3.68))
        tube(m, "jet", [(0, -1.15, 3.75), (0, -1.15, 4.2), (0, -1.12, 4.5)], [.07, .11, .15], n=8)
        m.bloc("jet", (0, -1.12, 4.66), (.3, .3, .24), n=10, bruit=.08)
        with m.miroir():
            tube(m, "jet", [(.05, -1.14, 4.15), (.34, -1.14, 4.48), (.5, -1.14, 4.45)], [.08, .07, .05], n=5)
            m.bloc("jet", (.55, -1.14, 4.4), (.2, .2, .17), n=6, bruit=.08)
        # plis du ventre et taches douces
        for x in (-.55, -.2, .2, .55):
            pts = []
            for y in (-1.3, -.75, -.1, .55, 1.0):
                q = sur_peau(m, (x * (1 - max(y, 0) * .4), y, -4), (0, 0, 1))
                if q:
                    pts.append(q[0])
            tube(m, "pale", pts, [.03] + [.055] * (len(pts) - 2) + [.02], n=5, cote=(1, 0, 0))
        with m.miroir():
            for x, y, z, r in ((.75, .9, 3.1, .15), (.95, .55, 2.95, .1), (.5, 1.25, 3.0, .1)):
                q = sur_peau(m, (x * 4, y, 2.3 + (z - 2.3) * 4), (-x, 0, 2.3 - z))
                if q:
                    m.bloc("pale", q[0], (r, r, r * .5), n=8, axe=(0, 0, 1))
    # nageoires arrondies
    with m.miroir():
        with m.art("BrasG"):
            L(m, [((1.1, -.45, 1.9), .42, .22), ((1.85, -.3, 1.45), .56, .17), ((2.45, -.05, 1.12), .46, .12), ((2.75, .2, 1.05), .18, .08)],
              lambda f: "bleu" if f.t > .6 else "pale", n=14, debut="rien", fin="rond", cote=(0, 1, 0))
    # queue relevée et nageoire bilobée
    with m.art("Queue"):
        L(m, [((0, 1.45, 2.38), .8, .78), ((0, 2.15, 2.55), .46, .46), ((0, 2.7, 2.92), .3, .26), ((0, 3.05, 3.18), .3, .15)], peau, n=14, debut="rien", fin="rond")
        with m.miroir():
            m.plaque("pale", [(0, 2.75, 3.04), (.55, 2.95, 3.2), (1.15, 3.35, 3.36), (1.45, 3.95, 3.46), (.85, 3.88, 3.42), (.35, 3.7, 3.33), (0, 3.45, 3.25)], .17, normale=(0, -.3, 1))
            m.plaque("bleu", [(.62, 3.2, 3.33), (1.13, 3.46, 3.41), (1.38, 3.87, 3.48), (.9, 3.8, 3.45)], .2, normale=(0, -.3, 1))
    # tapis brodé sanglé
    with m.art("Corps"):
        def arc(y, a0, a1, k=8, gonfle=.07):
            out = []
            for i in range(k + 1):
                a = a0 + (a1 - a0) * i / k
                d = V((math.sin(a), 0, math.cos(a)))
                p = sur_peau(m, V((0, y, 2.3)) + d * 6, -d)
                out.append((p[0] if p else V((0, y, 2.3)) + d * 1.35) + d * gonfle)
            return out
        ys = (-.55, -.15, .3, .75)
        rangs = [arc(y, -1.02, 1.02) for y in ys]
        for j in range(3):
            for i in range(8):
                role = "rose" if j == 1 and 0 < i < 7 else "or" if j != 1 else "rose"
                q = [rangs[j][i], rangs[j][i + 1], rangs[j + 1][i + 1], rangs[j + 1][i]]
                face(m, role, q, sum(q, V()) / 4 - V((0, q[0].y, 2.3)))
        for r in (rangs[0], rangs[-1]):
            tube(m, "or", r, .09, n=5, cote=(0, 1, 0))
        for s in (0, -1):
            tube(m, "or", [r[s] for r in rangs], .09, n=5)
            for k in range(9):
                p = rangs[0][s].lerp(rangs[-1][s], (k + .5) / 9)
                m.corne("rose" if k % 2 else "or", [p, p + V((.08 if s else -.08, 0, -.22)), p + V((.1 if s else -.1, 0, -.46))], .11, n=4)
        # sangles sous le ventre
        for y in (-.35, .5):
            tube(m, "or", arc(y, .98, math.tau - .98, 14, .02), .07, n=5, cote=(0, 1, 0))
        # broderie : signes inventés et pommeau
        for x, i in ((0, 4),):
            c = rangs[1][4].lerp(rangs[2][4], .5) + V((0, 0, .06))
            m.bloc("jet", c, (.2, .22, .1), n=6)
        for i in (2, 6):
            c = rangs[1][i].lerp(rangs[2][i], .5) * 1.0
            d = (c - V((0, c.y, 2.3))).normalized()
            c += d * .05
            tube(m, "or", [c + V((0, -.16, 0)), c + V((0, .02, .03)), c + V((0, .14, 0))], .045, n=4)
            tube(m, "or", [c + V((-.1, -.06, -.02)), c + V((.1, .08, .0))], .04, n=4, cote=(0, 0, 1))
        m.corne("or", [(0, -.55, 3.6), (0, -.66, 3.95), (0, -.55, 4.15)], .15, n=6)


THEME = "lumiere"
COULEURS_EFFET = ((126, 240, 230), (234, 244, 255))
JEU = {"m1": "coup_queue", "allure": "glissant", "cone": {"variante": "souffle", "effet": "repousse"}, "charge": {"variante": "plongeon"}}
