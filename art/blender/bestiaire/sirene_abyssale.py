"""119 · Sirène abyssale (élite) : chevelure de tentacules, conque-harpe ; les anneaux de chant sont un effet du jeu."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "sirene_abyssale", "Flottant", 7.5, 6600, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "nuit": {"hex": "#16233F", "matiere": "ecaille"}, "bleu": {"hex": "#2D4E7A", "matiere": "ecaille"},
    "eau": {"hex": "#6FD3D9", "matiere": "plume"}, "rose": {"hex": "#D98CC4", "matiere": "os"},
    "peau": {"hex": "#EFE3F2", "matiere": "peau"}, "chant": {"hex": "#7CFFE4", "matiere": "lueur"},
    "sombre": {"hex": "#16233F", "matiere": "peau"}, "oeil": {"hex": "#7CFFE4", "matiere": "lueur"},
    "ivoire": {"hex": "#FFFFFF", "matiere": "os"}, "levre": {"hex": "#8A3F78", "matiere": "peau"},
}
Z = V((0, 0, 1))


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 3.8))
    m.pivot("Tete", (0, -.05, 5.6))
    m.pivot2("Bras", (.62, 0, 5.05))
    with m.art("Corps"):
        # queue courbée en S
        q = courbe([((0, 0, 4.05), .5, .38), ((0, .05, 3.45), .66, .48), ((0, -.15, 2.7), .58, .46), ((0, -.1, 1.95), .46, .38),
                    ((0, .4, 1.3), .34, .28), ((0, 1.05, .95), .22, .2), ((0, 1.6, .9), .13, .12)], k=3)
        L(m, q, lambda f: "bleu" if f.h < -.3 else "nuit", n=12, debut="rien")
        for i in range(2, len(q) - 3, 2):
            p, r = V(q[i][0]), q[i][1]
            t = (V(q[i + 1][0]) - p).normalized()
            u = V((1, 0, 0))
            w = t.cross(u).normalized()
            for a in (-1.6, -.55, .55, 1.6):
                o = w * math.cos(a) + u * math.sin(a)
                meche(m, "bleu" if (i // 2) % 2 else "nuit", p + o * r * .9, t + o * .22, r * .95, r * .42, .06, n=4)
        # nageoire caudale en voile bilobée
        e = V((0, 1.55, .9))
        with m.miroir():
            bouts = [V((1.6, 2.05, 1.75)), V((1.85, 2.2, .95)), V((1.35, 2.15, .25)), V((.35, 2.3, .1))]
            for i, b in enumerate(bouts):
                tube(m, "rose", [e, e.lerp(b, .55) + V((0, -.05, .15)), b], [.11, .065, .02], n=5)
                if i < 3:
                    mi = b.lerp(bouts[i + 1], .5).lerp(e, .22)
                    m.plaque("eau", [e, b, mi], .07, normale=(0, 1, .2))
                    m.plaque("eau", [e, mi, bouts[i + 1]], .07, normale=(0, 1, .2))
            # voiles de hanche
            m.plaque("eau", [(.45, -.05, 3.7), (1.35, .35, 3.1), (1.15, .5, 2.1), (.45, .15, 2.7)], .06)
            m.plaque("rose", [(.45, -.2, 3.65), (.95, -.05, 2.9), (.5, -.3, 2.5)], .06)
        # buste et corset de coquillages
        L(m, [((0, 0, 3.85), .46, .34), ((0, 0, 4.3), .36, .27), ((0, -.03, 4.85), .55, .38), ((0, 0, 5.25), .5, .28), ((0, 0, 5.5), .2, .18)], "peau", n=12, debut="rien")
        tube(m, "rose", [(math.cos(k / 16 * math.tau) * .5, math.sin(k / 16 * math.tau) * .38, 3.95 - .12 * max(0, -math.sin(k / 16 * math.tau))) for k in range(17)], .09, n=6)
        with m.miroir():
            c = V((.25, -.36, 4.78))
            for i in range(5):
                a = -1.2 + i * .6
                tube(m, "rose", [c + V((0, 0, -.2)), c + V((math.sin(a) * .28, -.08, math.cos(a) * .25 - .05))], [.05, .1], n=6)
        for x, z in ((0, 4.5), (-.16, 4.2), (.16, 4.2)):
            meche(m, "rose", (x, -.3, z + .15), (x * .3, -.1, -1), .36, .16, .07, n=6)
        m.bloc("chant", (0, -.45, 4.72), (.09, .08, .11), n=6, k=1)
    with m.art("Tete"):
        L(m, [((0, 0, 5.35), .2, .2), ((0, 0, 5.75), .2, .2)], "peau", n=8, debut="rien")
        L(m, [((0, 0, 5.62), .28, .3), ((0, -.04, 5.95), .57, .55), ((0, -.02, 6.4), .66, .62), ((0, .04, 6.85), .5, .48), ((0, .08, 7.05), .2, .2)], "peau", n=14, cote=(1, 0, 0))
        with m.miroir():
            # regard mi-clos : œil puis lourde paupière
            m.oeil((.3, -.6, 6.3), (.25, -.97, 0), .19, .14, incl=.3)
            tube(m, "bleu", [(.08, -.68, 6.41), (.3, -.75, 6.46), (.55, -.6, 6.52)], [.04, .08, .035], n=6)
            tube(m, "sombre", [(.1, -.64, 6.57), (.34, -.68, 6.68), (.55, -.52, 6.72)], [.025, .045, .015], n=5)
            meche(m, "eau", (.58, -.05, 6.3), (1, .3, .1), .65, .24, .06)
            meche(m, "eau", (.58, 0, 6.12), (1, .45, -.35), .45, .18, .06)
        tube(m, "levre", [(-.17, -.6, 5.95), (0, -.66, 5.9), (.17, -.6, 5.95)], [.03, .08, .03], n=6)
        m.bloc("sombre", (0, -.64, 5.93), (.07, .04, .05))
        # calotte de cheveux et frange
        L(m, [((0, -.3, 6.95), .44, .2), ((0, .1, 6.95), .72, .42), ((0, .42, 6.55), .68, .55), ((0, .42, 6.05), .5, .4)], "bleu", n=12)
        # couronne de coquille
        for i, x in enumerate((-.3, -.15, 0, .15, .3)):
            tube(m, "rose", [(x * .5, -.5, 6.82), (x * 1.3, -.55, 7.22 - abs(x) * .8)], [.08, .03], n=5)
        m.bloc("chant", (0, -.6, 6.85), (.1, .08, .1), n=6, k=1)
        # 9 tentacules en halo
        chev = [((.4, .2, 6.95), (1.1, .4, 7.55), (1.75, .5, 7.2), (2.0, .4, 7.55)),
                ((.6, .25, 6.6), (1.45, .45, 6.5), (1.85, .5, 5.8), (2.35, .3, 5.8)),
                ((.55, .35, 6.2), (1.1, .65, 5.55), (1.2, .7, 4.65), (1.75, .5, 4.35)),
                ((.3, .5, 6.0), (.55, 1.0, 5.1), (.35, 1.2, 4.1), (.8, 1.3, 3.5))]
        chev = [[V(p) for p in t] for t in chev]
        chev += [[V((-p.x, p.y, p.z)) for p in t] for t in chev]
        chev.append([V(p) for p in ((0, .35, 7.0), (0, 1.0, 7.3), (0, 1.7, 6.7), (0, 2.0, 7.0))])
        for i, pts in enumerate(chev):
            s = courbe([(tuple(p), r, r) for p, r in zip(pts, (.24, .19, .13, .07))], k=2)
            tube(m, "rose" if i % 4 in (1, 3) else "bleu", [a[0] for a in s], [a[1] for a in s], n=7)
            for j in (2, 4):
                m.bloc("chant", V(s[j][0]) + V((0, -s[j][1], 0)), (.06, .05, .06), n=5, k=1)
            m.bloc("chant", pts[-1], (.14, .14, .14), n=6, k=2)
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Bras" + c):
            e = V((s * .62, 0, 5.05))
            coude = V((s * 1.1, -.05, 4.35))
            main = V((s * 1.2, -.75, 4.15))
            L(m, [(e, .2, .2), (coude, .14, .14)], "peau", n=8)
            L(m, [(coude, .15, .15), (main, .1, .1)], "peau", n=8)
            m.bloc("rose", e, (.23, .23, .2), n=8, k=2)
            m.plaque("eau", [coude, coude + V((s * .7, .35, -.1)), coude + V((s * .55, .45, -1.15)), coude + V((s * .1, .15, -.45))], .05)
            tube(m, "rose", [coude, coude + V((s * .55, .45, -1.15))], [.07, .015], n=5)
            revolution(m, "rose", [(.15, -.08), (.2, 0), (.14, .08)], n=8, centre=coude.lerp(main, .75), axe=(main - coude).normalized())
            main_ouverte(m, "peau", main, (-s * .25, -1, .1), (s, 0, .2), .17, ongles="rose")
    with m.art("BrasD"):
        # conque-harpe : coque spiralée, montant et cordes de lumière
        base = V((-1.4, -1.05, 3.45))
        spire = [base + V((math.cos(a) * r, 0, math.sin(a) * r)) for a, r in ((k * .5, .55 - k * .035) for k in range(14))]
        tube(m, "peau", spire, [.27 - i * .017 for i in range(14)], n=8)
        for i in range(1, 11, 2):
            m.bloc("rose", spire[i] + V((0, 0, 0)) + (spire[i] - base).normalized() * (.27 - i * .017), (.1, .1, .1), n=5, k=1)
        col = courbe([(tuple(base + V(p)), r, r) for p, r in (((-.55, 0, 0), .18), ((-.75, 0, .75), .15), ((-.55, 0, 1.55), .12), ((0, 0, 1.75), .1), ((.45, 0, 1.45), .07))], k=3)
        tube(m, "rose", [a[0] for a in col], [a[1] for a in col], n=8)
        for i, x in enumerate((-.4, -.2, 0, .2, .4)):
            tube(m, "chant", [base + V((x, -.05, .3)), base + V((x * .9 - .05, -.05, 1.68 - abs(x) * .4))], .03, n=4)


THEME = "eau"
COULEURS_EFFET = ((124, 255, 228), (217, 140, 196))
JEU = {"m1": "tentacule", "allure": "glissant", "cone": {"variante": "onde", "effet": "attire"}, "charge": {"variante": "plongeon"}}
