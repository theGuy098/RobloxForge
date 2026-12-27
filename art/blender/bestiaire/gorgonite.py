"""Gorgonite (fiche 127, texte seul) : femme-serpent aux cheveux de vipères, regard jaune qui pétrifie, arc de pierre, débris de statue dans ses anneaux."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "gorgonite", "Flottant", 7, 4800, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "ecaille": {"hex": "#4A5D52", "matiere": "ecaille"},
    "peau": {"hex": "#7E9A84", "matiere": "peau"},
    "ventre": {"hex": "#C9D3BF", "matiere": "ecaille"},
    "pierre": {"hex": "#8E7F6A", "matiere": "pierre"},
    "bronze": {"hex": "#A8803F", "matiere": "metal"},
    "rose": {"hex": "#B03A6E", "matiere": "tissu"},
    "oeil": {"hex": "#D6FF4D", "matiere": "lueur"},
    "bouche": {"hex": "#6A2448", "matiere": "peau"},
    "sombre": {"hex": "#20241E", "matiere": "cuir"},
    "ivoire": {"hex": "#F1ECD8", "matiere": "os"},
}


def vipere(m, pts, r, role):
    """Corps ondulant puis tête en losange, yeux et langue ; la tête regarde dans le sens du dernier tronçon (vers l'avant)."""
    tube(m, role, pts, [r * 1.15] + [r] * (len(pts) - 2) + [r * .9], n=5)
    p = V(pts[-1])
    d = (V((p.x * .35, -1, -.12))).normalized()
    lat = d.cross(V((0, 0, 1))).normalized()
    L(m, [(p - d * r, r * .9, r * .9), (p + d * r * 1.3, r * 1.9, r * 1.25), (p + d * r * 3.8, r * .6, r * .5)], role, n=5, cote=lat)
    for s in (-1, 1):
        m.bloc("oeil", p + d * r * 1.9 + lat * s * r * 1.45 + V((0, 0, r * .55)), (r * .55, r * .55, r * .55), n=4, k=1)
    b = p + d * r * 3.6 - V((0, 0, r * .3))
    tube(m, "rose", [b, b + d * r * 1.8 - V((0, 0, r * .6))], [r * .3, r * .15], n=4)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, .2, 2.7)), ("Tete", (0, 0, 4.95))):
        m.pivot(n, p)
    m.pivot2("Bras", (.78, .05, 4.35))
    with m.art("Corps"):
        # queue : deux anneaux puis la pointe relevée
        chemin = [(0, .1, 3.0), (0, .2, 2.3), (.25, .45, 1.6)]
        rayons = [.55, .62, .66]
        for k in range(1, 19):
            a = math.pi / 2 - k / 18 * math.tau * 1.85
            R = 1.05 + .5 * k / 18
            z = max(.34, 1.55 - 1.3 * k / 10)
            chemin.append((math.cos(a) * R, .35 + math.sin(a) * R * .9, z))
            rayons.append(.66 - .36 * max(0, k - 6) / 12)
        x, y, z = chemin[-1]
        chemin += [(x - .55, y + .35, .35), (x - .95, y + .2, .75), (x - .9, y - .05, 1.15)]
        rayons += [.22, .13, .03]
        L(m, [(V(p), r, r) for p, r in zip(chemin, rayons)], lambda f: "ventre" if f.h > .5 else ("peau" if int(f.i) % 4 == 3 else "ecaille"), n=8, cote=(0, .7, .7))
        # arêtes du dos
        for i in range(4, len(chemin) - 4, 2):
            p, r = V(chemin[i]), rayons[i]
            d = (V(chemin[i + 1]) - V(chemin[i - 1])).normalized()
            meche(m, "rose", p + V((0, 0, r * .85)), -d + V((0, 0, .9)), r * .85, r * .22, .09, cote=d.cross(V((0, 0, 1))), n=4)
        # plaques claires du ventre, sur le devant
        for i, (y, z, w) in enumerate(((-.32, 2.95, .42), (-.34, 2.65, .46), (-.32, 2.35, .48), (-.26, 2.05, .46), (-.14, 1.76, .42))):
            boite(m, "ventre", (.03 * i, y - .08, z), (w * 1.6, .2, .27))
        # buste
        L(m, courbe([((0, .1, 2.85), .55, .42), ((0, .08, 3.4), .45, .34), ((0, .05, 4.0), .68, .45), ((0, .05, 4.45), .72, .4), ((0, .05, 4.7), .3, .25)], k=2), "peau", n=10, cote=(1, 0, 0))
        L(m, [((0, .1, 2.95), .62, .5), ((0, .1, 3.2), .56, .45)], "bronze", n=10, debut="plat", fin="plat", cote=(1, 0, 0))
        m.plaque("rose", [(-.3, -.42, 3.0), (.3, -.42, 3.0), (.22, -.62, 2.25), (0, -.62, 1.95), (-.22, -.62, 2.25)], .07)
        revolution(m, "oeil", [(0, -.06), (.11, 0), (0, .09)], n=6, axe=(0, -1, 0), centre=(0, -.52, 3.08))
        with m.miroir():
            m.bloc("bronze", (.82, .05, 4.45), (.3, .34, .24), n=8)
        # plastron de bronze d'une seule pièce, gemme au centre
        L(m, [((0, .02, 3.7), .63, .47), ((0, -.02, 4.1), .75, .53), ((0, .03, 4.48), .74, .44)], "bronze", n=10, debut="plat", fin="plat", cote=(1, 0, 0))
        revolution(m, "rose", [(0, -.08), (.15, 0), (0, .11)], n=6, axe=(0, -1, 0), centre=(0, -.54, 4.14))
        L(m, [((0, -.02, 4.55), .4, .32), ((0, -.02, 4.68), .34, .28)], "bronze", n=10, debut="plat", fin="plat", cote=(1, 0, 0))
        # carquois de pierre dans le dos
        tube(m, "sombre", [(.35, .55, 3.2), (-.35, .72, 4.55)], [.2, .25], n=7, debut="plat", fin="plat")
        for dx in (-.14, 0, .14):
            tube(m, "pierre", [(-.3 + dx, .7, 4.4), (-.55 + dx * 1.6, .8, 5.0)], [.045, .04], n=4)
            meche(m, "rose", (-.52 + dx * 1.5, .79, 4.93), (-.45, .15, 1), .35, .1, .04, n=4)
        # trophées pétrifiés pris dans les anneaux : une tête casquée et une main
        c = V((1.05, -1.15, 1.02))
        m.bloc("pierre", c, (.34, .33, .4), n=8)
        revolution(m, "pierre", [(.4, .08), (.34, .34), (0, .5)], n=8, centre=c)
        for x in (-.13, .13):
            m.bloc("sombre", c + V((x, -.3, 0)), (.07, .05, .05), n=5)
        tube(m, "sombre", [c + V((-.1, -.31, -.2)), c + V((0, -.33, -.13)), c + V((.1, -.31, -.2))], .025, n=4)
        h = V((-1.2, -.95, .72))
        boite(m, "pierre", h + V((0, 0, .2)), (.36, .24, .36))
        for i, x in enumerate((-.13, -.04, .05, .14)):
            tube(m, "pierre", [h + V((x, 0, .35)), h + V((x * 1.4, -.1, .68 - abs(i - 1.5) * .06))], [.055, .04], n=5)
    # tête : visage de femme-serpent, très grands yeux jaunes, diadème
    with m.art("Tete"):
        L(m, [((0, .02, 4.62), .22, .22), ((0, -.02, 5.05), .24, .24)], "peau", n=8)
        L(m, courbe([((0, .05, 4.95), .28, .25), ((0, .04, 5.18), .55, .5), ((0, .05, 5.5), .68, .6), ((0, .08, 5.85), .6, .55), ((0, .1, 6.05), .25, .25)], k=2), "peau", n=12, cote=(1, 0, 0))
        with m.miroir():
            m.oeil((.29, -.52, 5.45), (.3, -1, 0), .24, .19, incl=.3, iris="oeil")
            tube(m, "sombre", [(.07, -.6, 5.6), (.3, -.6, 5.74), (.56, -.4, 5.78)], [.045, .065, .03], n=5)
            m.plaque("peau", [(.62, 0, 5.6), (1.05, .15, 5.75), (.64, .05, 5.25)], .08, normale=(0, -1, 0))
            revolution(m, "bronze", [(0, -.16), (.09, -.08), (0, .05)], n=6, centre=(.68, -.05, 5.18))
        meche(m, "peau", (0, -.6, 5.42), (0, -.35, -1), .24, .07, .05, n=4)
        tube(m, "bouche", [(-.2, -.56, 5.12), (-.08, -.62, 5.07), (0, -.62, 5.11), (.08, -.62, 5.07), (.22, -.55, 5.15)], .045, n=5)
        m.crocs("ivoire", [(-.1, -.62, 5.07), (.1, -.62, 5.07)], (0, -.05, -1), .13, .035)
        L(m, [((0, .05, 5.73), .72, .66), ((0, .05, 5.9), .66, .6)], "bronze", n=12, debut="plat", fin="plat", cote=(1, 0, 0))
        revolution(m, "oeil", [(0, -.05), (.13, .02), (0, .12)], n=6, axe=(0, -1, 0), centre=(0, -.58, 5.85))
        # huit vipères
        v = [([(.2, -.25, 5.95), (.3, -.45, 6.45), (.15, -.5, 6.8)], "rose"), ([(-.25, -.2, 5.95), (-.55, -.35, 6.35), (-.55, -.45, 6.7)], "ecaille"),
             ([(.55, -.05, 5.85), (1.0, -.1, 6.15), (1.05, -.3, 6.55)], "ecaille"), ([(-.55, 0, 5.8), (-1.1, -.05, 5.9), (-1.3, -.25, 6.3)], "rose"),
             ([(.6, .15, 5.5), (1.15, .2, 5.35), (1.35, -.05, 5.55), (1.45, -.25, 5.9)], "peau"), ([(-.6, .2, 5.45), (-1.1, .25, 5.1), (-1.35, .05, 4.95), (-1.45, -.25, 5.15)], "ecaille"),
             ([(.15, .4, 5.95), (.45, .75, 6.45), (.75, .45, 6.75)], "ecaille"), ([(-.15, .45, 5.85), (-.5, .9, 6.2), (-.85, .65, 6.55)], "peau")]
        for pts, role in v:
            vipere(m, pts, .12, role)
        for x in (-.45, -.15, .15, .45):
            tube(m, "ecaille", [(x, .45, 5.8), (x * 1.4, .72, 5.2), (x * 1.6, .7, 4.75), (x * 2.0, .8, 4.55)], [.16, .13, .09, .02], n=6)
    # bras fins et bracelets serpents
    for c, s, coude, poignet in (("G", 1, (1.25, -.1, 3.65), (1.25, -.75, 3.35)), ("D", -1, (-1.3, -.25, 3.8), (-1.45, -1.0, 3.75))):
        e, k, p = V((.82 * s, .05, 4.38)), V(coude), V(poignet)
        with m.art("Bras" + c):
            L(m, [(e, .22, .22), (e.lerp(k, .5), .2, .2), (k, .15, .15), (k.lerp(p, .4), .18, .18), (p, .11, .11)], "peau", n=8)
            for a, b in ((e, k), (k, p)):
                d = (b - a).normalized()
                u = d.orthogonal().normalized()
                w = d.cross(u)
                pts = [a.lerp(b, .3 + .5 * i / 8) + (u * math.cos(i * 1.25) + w * math.sin(i * 1.25)) * .22 for i in range(9)]
                tube(m, "bronze", pts, .055, n=4)
                m.bloc("bronze", pts[-1], (.09, .09, .09), n=5)
                m.bloc("oeil", pts[-1] + V((0, -.08, .03)), (.035, .035, .035), n=4)
    with m.art("BrasG"):
        main_ouverte(m, "peau", (1.25, -.75, 3.35), (0, -1, -.25), (0, .2, 1), .2, ongles="rose", plie=.4)
    # grand arc de pierre gravé
    with m.art("BrasD"):
        poing(m, "peau", (-1.47, -1.2, 3.75), (0, 0, 1), (0, -1, 0), .2)
        arc = [(-1.47, -.35, 1.75), (-1.47, -.85, 2.05), (-1.47, -1.3, 2.7), (-1.47, -1.2, 3.75), (-1.47, -1.3, 4.8), (-1.47, -.85, 5.45), (-1.47, -.35, 5.75)]
        tube(m, "pierre", arc, [.05, .11, .15, .12, .15, .11, .05], n=6)
        tube(m, "ventre", [arc[0], arc[-1]], .022, n=4)
        for z, y in ((2.7, -1.3), (4.8, -1.3)):
            boite(m, "bronze", (-1.47, y, z), (.36, .36, .16))
            revolution(m, "oeil", [(0, -.04), (.08, .03), (0, .09)], n=5, axe=(-1, 0, 0), centre=(-1.62, y, z + .3 if z < 3.7 else z - .3))


THEME = "pierre"
JEU = {"m1": "crachat", "allure": "glissant", "cone": {"variante": "rayon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
