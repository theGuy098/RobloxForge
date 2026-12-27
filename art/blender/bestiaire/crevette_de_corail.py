"""Crevette boxeuse corail (fiche 115) : crevette-mante dressée, gros yeux pédonculés, massues blindées, queue en éventail."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "crevette_de_corail", "Crustace", 5, 3700, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "corail": {"hex": "#FF6F61", "matiere": "peau"},
    "peche": {"hex": "#FF9E7A", "matiere": "peau"},
    "lagon": {"hex": "#2EC4B6", "matiere": "ecaille"},
    "bleu": {"hex": "#1B6B8F", "matiere": "ecaille"},
    "creme": {"hex": "#FFF1DA", "matiere": "os"},
    "or": {"hex": "#FFD447", "matiere": "peau"},
    "sombre": {"hex": "#1A2030", "matiere": "cuir"},
}


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .4, 1.6))
    m.pivot("Tete", (0, -.3, 2.9))
    # cinq segments en tuiles, de la queue au cou
    segs = (((0, 1.35, .95), .55, .4), ((0, .8, 1.15), .68, .52), ((0, .4, 1.6), .8, .62), ((0, .2, 2.15), .85, .65), ((0, .0, 2.7), .76, .6))
    with m.art("Corps"):
        L(m, courbe([(p, l * .8, h * .8) for p, l, h in segs] + [((0, -.25, 3.15), .55, .45)], k=2), lambda f: "peche" if f.h < -.35 else "corail", n=9)
        for i, (p, l, h) in enumerate(segs):
            a = V(segs[max(i - 1, 0)][0])
            b = V(segs[i + 1][0] if i < 4 else (0, -.25, 3.15))
            d = (b - a).normalized()
            p = V(p)
            L(m, [(p - d * .27, l * 1.1, h * 1.1), (p + d * .2, l * .93, h * .93)], lambda f: "peche" if f.h < -.35 else "corail", n=11, debut="rien", fin="rien")
            for x in (-.34, 0, .34):
                q = p + V((x, h * 1.08 - abs(x) * .35, .05))
                m.corne("lagon", [q - d * .05, q + V((x * .2, .16, -.05)) - d * .22], .13, n=5)
            L(m, [(p - d * .34, l * 1.14, h * 1.14), (p - d * .23, l * 1.13, h * 1.13)], "lagon", n=11, debut="rien", fin="rien")
    with m.art("Tete"):
        L(m, courbe([((0, -.1, 3.05), .55, .48), ((0, -.45, 3.5), .78, .66), ((0, -.85, 3.55), .62, .52), ((0, -1.1, 3.45), .28, .24)], k=2),
          lambda f: "peche" if f.h < -.1 else "corail", n=10)
        # rostre denté
        m.corne("corail", [(0, -.5, 4.05), (0, -1.15, 4.3), (0, -1.75, 4.25)], .24, n=5, plat=1.3)
        for y, z in ((-.75, 4.3), (-1.05, 4.42), (-1.35, 4.42)):
            m.corne("creme", [(0, y, z - .1), (0, y - .12, z + .2)], .09, n=4)
        # moue de boxeuse et palpes
        tube(m, "sombre", [(-.34, -1.1, 3.2), (-.14, -1.24, 3.36), (.14, -1.24, 3.36), (.34, -1.1, 3.2)], .06, n=5)
        with m.miroir():
            for x in (.12, .34):
                tube(m, "or", [(x, -1.0, 3.14), (x * 1.3, -1.25, 2.86), (x * 1.2, -1.2, 2.65)], [.08, .06, .03], n=4)
            # yeux pédonculés : gros globes, pupille, paupière froncée
            tube(m, "lagon", [(.36, -.65, 3.85), (.62, -.85, 4.2), (.66, -.9, 4.4)], [.17, .14, .18], n=7)
            m.bloc("or", (.68, -.95, 4.7), (.42, .38, .46), n=12, k=5)
            m.bloc("sombre", (.65, -1.29, 4.68), (.2, .09, .25), n=8)
            m.bloc("creme", (.73, -1.39, 4.79), (.07, .04, .08), n=5)
            tube(m, "corail", [(.22, -1.2, 4.88), (.66, -1.35, 5.04), (1.12, -1.05, 5.22)], [.1, .14, .06], n=5)
            # antennes en éventail
            tube(m, "creme", [(.25, -.5, 4.05), (.5, -.2, 4.9), (.9, .5, 5.15), (1.3, 1.3, 4.8)], [.08, .06, .05, .03], n=5)
    # queue-éventail : cinq lames
    with m.art("Corps"):
        base = V((0, 1.45, .95))
        for k, a in enumerate((-1.0, -.5, 0, .5, 1.0)):
            d = V((math.sin(a), math.cos(a), -.15)).normalized()
            lat = V((math.cos(a), -math.sin(a), 0))
            m.plaque("corail" if k % 2 == 0 else "lagon", [base + lat * .14, base + d * .75 + lat * .36, base + d * 1.15, base + d * .75 - lat * .36, base - lat * .14], .12, normale=(0, 0, 1), releve=.08)
            m.plaque("bleu", [base + d * .8 + lat * .27 + V((0, 0, .1)), base + d * 1.18 + V((0, 0, .08)), base + d * .8 - lat * .27 + V((0, 0, .1))], .08, normale=(0, 0, 1))
    # massues : bras replié et gros poing blindé
    for lettre, s in (("G", 1), ("D", -1)):
        epaule, coude, base = V((s * .7, -.3, 2.55)), V((s * 1.45, -.35, 1.85)), V((s * 1.25, -.9, 2.3))
        m.pivot("PinceBras" + lettre, epaule)
        m.pivot("PinceMain" + lettre, base)
        with m.art("PinceBras" + lettre):
            L(m, [(epaule, .2, .2), (epaule.lerp(coude, .5), .27, .27), (coude, .2, .2)], "corail", n=6)
            m.bloc("lagon", coude, (.27, .27, .27), n=6)
            L(m, [(coude, .2, .2), (coude.lerp(base, .55), .3, .3), (base, .22, .22)], "peche", n=6)
        with m.art("PinceMain" + lettre):
            c = V((s * 1.22, -1.45, 2.4))
            m.bloc("corail", c, (.58, .66, .62), n=12, k=6, exposant=.8)
            tube(m, "or", [c + V((0, .58, -.02)), c + V((0, .38, -.01))], .46, n=9, debut="plat", fin="plat")
            m.bloc("or", c + V((0, -.45, .08)), (.45, .28, .34), n=8)
            for x, z in ((-.24, .28), (.04, .34), (.3, .25)):
                m.corne("creme", [c + V((x, -.52, z)), c + V((x * 1.1, -.86, z * 1.15))], .11, n=4)
            tube(m, "bleu", [c + V((-.45, -.25, .3)), c + V((0, -.2, .66)), c + V((.45, -.25, .3))], .08, n=4)
    # trois paires de pattes fines
    for i, (h, g, p) in enumerate((((.5, -.15, 1.75), (1.1, -.55, 1.15), (1.15, -.8, 0)), ((.55, .35, 1.4), (1.25, .35, 1.0), (1.35, .3, 0)),
                                   ((.45, .8, 1.05), (1.05, 1.15, .8), (1.15, 1.35, 0))), 1):
        h, g, p = V(h), V(g), V(p)
        m.pivot2(f"P{i}Cuisse", h)
        m.pivot2(f"P{i}Tarse", g)
        with m.miroir():
            with m.art(f"P{i}CuisseG"):
                L(m, [(h, .15, .15), (h.lerp(g, .55), .16, .16), (g, .12, .12)], "lagon", n=6)
            with m.art(f"P{i}TarseG"):
                m.bloc("peche", g, (.15, .15, .15), n=6)
                m.corne("bleu", [g, g.lerp(p, .5) + V((.08, 0, 0)), p], .15, n=5)


THEME = "eau"
JEU = {"m1": "coup_poing", "allure": "bondissant", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "bond", "effet": "repousse"}}
