"""Gargouille vitrail (fiche 27) : gargouille de pierre accroupie, rictus à crocs, cornes de bélier, grandes ailes à arcs gothiques garnies de verres colorés."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "gargouille_vitrail", "Volant", 8, 7500, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "pierre": {"hex": "#8E8B96", "matiere": "pierre"},
    "claire": {"hex": "#A9A6B1", "matiere": "pierre"},
    "sombre": {"hex": "#55525F", "matiere": "pierre"},
    "creux": {"hex": "#2C2A33", "matiere": "pierre"},
    "ivoire": {"hex": "#EDEAE0", "matiere": "os"},
    "rouge": {"hex": "#E23B4E", "matiere": "cristal"},
    "bleu": {"hex": "#2F7BE8", "matiere": "cristal"},
    "jaune": {"hex": "#F7C948", "matiere": "cristal"},
    "vert": {"hex": "#35C58A", "matiere": "cristal"},
    "oeil": {"hex": "#F4F2FF", "matiere": "lueur"},
}
SOL = 0.0


def rosace(m, c, n, r, petales=8, fond="creux"):
    """Rosace taillée : couronne, rayons et moyeu, face à `n`."""
    c, n = V(c), V(n).normalized()
    u = n.orthogonal().normalized()
    w = n.cross(u)
    revolution(m, fond, [(r, -.08), (r * .96, .04), (0, .05)], n=12, axe=n, centre=c)
    tube(m, "claire", [c + n * .08 + (u * math.cos(t / 12 * math.tau) + w * math.sin(t / 12 * math.tau)) * r for t in range(13)], r * .15, n=4, cote=n, debut="rien", fin="rien")
    for k in range(petales):
        d = u * math.cos(k / petales * math.tau) + w * math.sin(k / petales * math.tau)
        tube(m, "claire", [c + n * .09, c + n * .09 + d * r], r * .08, n=4)
        m.bloc("claire", c + n * .1 + d * r * .62, (r * .14,) * 3, n=5, k=1)
    m.bloc("claire", c + n * .1, (r * .24,) * 3, n=8, k=2)


def tete(m):
    with m.art("Tete"):
        L(m, courbe([((0, -.55, 4.55), .4, .4), ((0, -.9, 4.85), .55, .55)], k=1), "pierre", n=10)
        # crâne large et plat
        L(m, courbe([((0, -.45, 5.35), .6, .55), ((0, -.95, 5.45), .92, .72), ((0, -1.4, 5.45), .82, .6), ((0, -1.68, 5.38), .5, .36)], k=2), "pierre", n=12, cote=(1, 0, 0))
        # gueule ouverte : fond, mâchoire basse, crocs
        L(m, [((0, -1.2, 4.95), .62, .38), ((0, -1.72, 4.88), .54, .34)], "creux", n=10, debut="rond", fin="plat")
        L(m, [((0, -.95, 4.65), .55, .25), ((0, -1.5, 4.45), .6, .2), ((0, -1.95, 4.45), .42, .17)], "pierre", n=10, exposant=.8)
        tube(m, "claire", [(-.58, -1.55, 4.62), (-.4, -1.98, 4.6), (0, -2.12, 4.57), (.4, -1.98, 4.6), (.58, -1.55, 4.62)], .09, n=5, cote=(0, 0, 1))
        tube(m, "claire", [(-.66, -1.4, 5.02), (-.45, -1.85, 5.16), (0, -1.92, 5.2), (.45, -1.85, 5.16), (.66, -1.4, 5.02)], .1, n=5, cote=(0, 0, 1))
        with m.miroir():
            m.crocs("ivoire", [(.38, -1.9, 5.13)], (0, -.08, -1), .5, .11)
            m.crocs("ivoire", [(.14, -1.93, 5.14), (.54, -1.7, 5.08)], (0, -.05, -1), .22, .07)
            m.crocs("ivoire", [(.33, -2.0, 4.6)], (0, -.1, 1), .34, .09)
            m.crocs("ivoire", [(.11, -2.06, 4.58), (.5, -1.82, 4.6)], (0, -.05, 1), .17, .06)
            # pommettes, arcades froncées, yeux blancs
            m.bloc("pierre", (.6, -1.42, 5.33), (.3, .3, .22), n=7, k=2)
            m.plaque("creux", [(.12, -1.75, 5.55), (.3, -1.77, 5.45), (.72, -1.55, 5.55), (.7, -1.55, 5.86), (.2, -1.75, 5.72)], .1)
            m.plaque("oeil", [(.17, -1.84, 5.57), (.34, -1.86, 5.51), (.64, -1.67, 5.62), (.62, -1.68, 5.77), (.4, -1.8, 5.71)], .08)
            m.bloc("creux", (.37, -1.91, 5.63), (.05, .03, .08), n=6, k=1)
            tube(m, "sombre", [(.02, -1.82, 5.62), (.35, -1.86, 5.84), (.88, -1.45, 6.04)], [.13, .17, .09], n=6)
            tube(m, "pierre", [(.05, -1.62, 5.86), (.45, -1.6, 6.02), (.8, -1.25, 6.05)], [.1, .14, .08], n=5)
            # grandes oreilles pointues
            m.loft([((.72, -.8, 5.4), .3, .16), ((1.25, -.7, 5.62), .34, .1), ((1.75, -.55, 5.95), .2, .07), ((2.15, -.4, 6.3), 0, 0)], "pierre", n=6, fin="pointe", cote=(0, 0, 1))
            m.loft([((.95, -.95, 5.47), .16, .06), ((1.35, -.86, 5.66), .2, .05), ((1.85, -.68, 6.05), 0, 0)], "sombre", n=6, fin="pointe", cote=(0, 0, 1))
            # cornes de bélier annelées
            pts = [V((.4, -1.0, 5.95)), V((.62, -.82, 6.55)), V((1.05, -.6, 6.95)), V((1.6, -.45, 6.95)), V((2.0, -.5, 6.55)), V((1.98, -.7, 6.05)), V((1.68, -.95, 5.95))]
            ray = [.33, .31, .27, .23, .18, .11, 0]
            m.loft([(p, r, r) for p, r in zip(pts, ray)], "sombre", n=8, fin="pointe", cote=(0, 1, 0))
            for i in range(1, 5):
                d = (pts[i + 1] - pts[i - 1]).normalized()
                m.loft([(pts[i] - d * .07, ray[i] * 1.2, ray[i] * 1.2), (pts[i] + d * .07, ray[i] * 1.17, ray[i] * 1.17)], "pierre", n=8, debut="plat", fin="plat", cote=(0, 1, 0))
        # nez retroussé et menton
        m.loft([((0, -1.65, 5.6), .12, .12), ((0, -1.95, 5.36), .24, .17)], "claire", n=8)
        with m.miroir():
            m.bloc("creux", (.11, -2.08, 5.29), (.07, .06, .06), n=6, k=1)
        m.corne("sombre", [(0, -1.85, 4.33), (0, -2.0, 4.1), (0, -1.95, 3.85)], .15, n=6)


def corps(m):
    with m.art("Corps"):
        L(m, courbe([((0, .75, 2.0), .72, .65), ((0, .35, 2.75), .78, .68), ((0, -.1, 3.55), 1.35, .95), ((0, -.25, 4.15), 1.45, .9), ((0, -.35, 4.7), .75, .55)], k=2), "pierre", n=14, cote=(1, 0, 0))
        with m.miroir():
            # pectoraux et abdominaux taillés
            m.plaque("claire", [(.04, -1.22, 4.45), (.85, -1.08, 4.5), (1.2, -.82, 4.0), (.62, -1.15, 3.55), (.04, -1.25, 3.68)], .2)
            for z, y in ((3.25, -.85), (2.85, -.65), (2.48, -.42)):
                m.bloc("claire", (.27, y, z), (.26, .16, .17), n=7, k=2)
            # deltoïde et bras appuyés au sol
            e, k, p = V((1.4, -.25, 4.15)), V((2.05, -.55, 2.5)), V((1.55, -1.75, .55))
            m.bloc("pierre", e, (.62, .58, .65), n=9, k=3)
            L(m, [(e, .45, .45), (e.lerp(k, .45), .5, .52), (k, .26, .26)], "pierre", n=9)
            m.corne("sombre", [k, k + V((.35, .35, -.05)), k + V((.55, .7, .15))], .17, n=5)
            L(m, [(k, .28, .28), (k.lerp(p, .35), .42, .44), (p, .24, .24)], "pierre", n=9)
            L(m, [(p, .28, .22), (p + V((0, -.25, -.28)), .46, .2)], "claire", n=8, cote=(1, 0, 0))
            for i, dx in enumerate((-.4, -.1, .2, .48)):
                a = p + V((dx * .7, -.3, -.27))
                b = V((p.x + dx * 1.25, -2.45 + abs(dx - .05) * .35, .26))
                tube(m, "pierre", [a, a.lerp(b, .55) + V((0, 0, .16)), b], [.17, .15, .11], n=6)
                m.griffe("sombre", b, (dx * .4, -.6, -.45), .42, .11)
            tube(m, "pierre", [p + V((-.2, 0, -.2)), p + V((-.55, -.25, -.35))], [.16, .11], n=6)
            m.griffe("sombre", p + V((-.55, -.25, -.35)), (-.5, -.5, -.5), .3, .1)
        rosace(m, (0, -1.38, 3.75), (0, -1, .05), .55)
        bas = [(0, 1.2, 1.9), (0, 2.05, 1.0), (.55, 2.55, .45), (1.55, 2.6, .4), (2.45, 2.1, .75), (2.95, 1.45, 1.45), (3.0, 1.05, 2.15)]
        tube(m, "pierre", bas, [.42, .32, .27, .23, .19, .15, .11], n=8)
        # pointe en fleur de lys
        t = V((3.0, 1.05, 2.15))
        m.plaque("sombre", [t + V((0, 0, -.05)), t + V((.32, 0, .45)), t + V((0, -.05, 1.15)), t + V((-.32, 0, .45))], .2)
        for s in (-1, 1):
            m.corne("sombre", [t + V((.05 * s, 0, .05)), t + V((.45 * s, 0, .35)), t + V((.72 * s, 0, .22)), t + V((.66 * s, 0, -.08))], .17, n=5, cote=(0, 1, 0))
        m.bloc("claire", t, (.2, .2, .13), n=8, k=2)


def pattes(m):
    with m.miroir():
        with m.art("SerreG"):
            h, g, j, p = V((.75, .7, 2.2)), V((2.1, -.45, 2.15)), V((1.95, .65, .75)), V((2.25, -.2, .3))
            L(m, [(h, .55, .6), (h.lerp(g, .5), .62, .62), (g, .36, .36)], "pierre", n=10)
            m.bloc("claire", g + V((.02, -.08, .02)), (.34, .3, .32), n=8, k=2)
            L(m, [(g, .33, .33), (g.lerp(j, .4), .36, .36), (j, .21, .21)], "pierre", n=9)
            L(m, [(j, .22, .22), (p, .28, .22)], "sombre", n=8)
            for dx in (-.35, 0, .38):
                b = p + V((dx, -.68, -.08))
                tube(m, "pierre", [p, p.lerp(b, .55) + V((0, 0, .14)), b], [.2, .17, .12], n=6)
                m.griffe("sombre", b, (dx * .4, -.7, -.35), .38, .11)


RACINE_AILE = V((.75, .75, 4.3))
POIGNET = V((2.8, 1.0, 7.6))


def eventail(m, a, b, couleurs, y=1.02):
    """Secteur de vitrail entre deux meneaux partant du poignet : éclats colorés sertis de plomb, bord du bas festonné."""
    o, a, b = POIGNET, V(a), V(b)
    mil = a.lerp(b, .5) + (o - a.lerp(b, .5)) * .13
    bords = [a, a.lerp(mil, .55), mil, mil.lerp(b, .45), b]
    lignes = []
    for i in (0, 2, 4):
        lignes.append([o.lerp(bords[i], q) for q in (.2, .5, .76, 1.0)])
    k = 0
    for c in range(2):
        g, d = lignes[c], lignes[c + 1]
        for i in range(3):
            pts = [g[i], d[i], d[i + 1]] + ([bords[2 * c + 1]] if i == 2 else []) + [g[i + 1]]
            m.plaque(couleurs[k % len(couleurs)], pts, .08, normale=(0, -1, 0))
            k += 1
        m.plaque("jaune" if c else "rouge", [o, g[0], d[0]], .08, normale=(0, -1, 0))
    for i in range(1, 3):
        tube(m, "creux", [l[i] for l in lignes], .05, n=4, cote=(0, 1, 0))
    tube(m, "creux", [lignes[1][0], lignes[1][-1]], .055, n=4)


def ailes(m):
    w = POIGNET
    bouts = [V((6.1, 1.05, 6.9)), V((5.95, 1.05, 4.0)), V((4.45, 1.05, 2.4)), V((2.65, 1.0, 2.2)), V((1.0, .9, 3.1))]
    with m.miroir():
        with m.art("AileG"):
            eventail(m, bouts[2], bouts[3], ("vert", "bleu", "rouge", "jaune", "bleu", "vert"))
            eventail(m, bouts[3], bouts[4], ("bleu", "vert", "jaune", "rouge", "vert", "bleu"))
            tube(m, "sombre", [RACINE_AILE, (1.35, 1.0, 6.3), w], [.32, .24, .2], n=8)
            tube(m, "sombre", [w, bouts[3].lerp(w, .03)], [.14, .07], n=6)
            tube(m, "sombre", [RACINE_AILE, bouts[4], bouts[3]], [.14, .1, .07], n=6)
            m.bloc("pierre", RACINE_AILE, (.35, .35, .35), n=7, k=2)
        with m.art("BoutAileG"):
            eventail(m, bouts[0], bouts[1], ("jaune", "rouge", "bleu", "jaune", "rouge", "vert"))
            eventail(m, bouts[1], bouts[2], ("rouge", "jaune", "vert", "bleu", "jaune", "rouge"))
            # arc brisé du haut et meneaux
            tube(m, "pierre", [w, (4.2, 1.0, 8.15), (5.35, 1.02, 7.8), bouts[0]], [.22, .18, .14, .07], n=8, cote=(0, 1, 0))
            for b, r in zip(bouts[:3], (.15, .15, .15)):
                tube(m, "sombre", [w, w.lerp(b, .5) + V((.18, 0, .14)), b], [r, r * .8, .05], n=6, cote=(0, 1, 0))
                m.griffe("sombre", b, (b - w).normalized(), .34, .07)
            m.bloc("pierre", w, (.3, .3, .3), n=8, k=2)
            m.corne("sombre", [w, w + V((-.05, -.05, .55)), w + V((.3, -.1, .95))], .2, n=6, cote=(0, 1, 0))
            # oculus à quatre feuilles sous l'arc
            o = V((4.0, .92, 7.2))
            tube(m, "pierre", [o + V((math.cos(t / 10 * math.tau) * .72, 0, math.sin(t / 10 * math.tau) * .72)) for t in range(11)], .12, n=5, cote=(0, 1, 0), debut="rien", fin="rien")
            revolution(m, "creux", [(.7, -.04), (.7, .02), (0, .03)], n=10, axe=(0, -1, 0), centre=o)
            for dx, dz in ((0, .34), (.34, 0), (0, -.34), (-.34, 0)):
                revolution(m, "rouge", [(.26, -.03), (.24, .08), (0, .1)], n=8, axe=(0, -1, 0), centre=o + V((dx, -.04, dz)))
            m.bloc("jaune", o + V((0, -.14, 0)), (.16, .08, .16), n=8, k=2)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .2, 2.8))
    m.pivot("Tete", (0, -.5, 4.6))
    m.pivot2("Aile", tuple(RACINE_AILE))
    m.pivot2("BoutAile", tuple(POIGNET))
    m.pivot2("Serre", (.75, .7, 2.2))
    corps(m)
    tete(m)
    pattes(m)
    ailes(m)


THEME = "pierre"
COULEURS_EFFET = ((247, 201, 72), (47, 123, 232))
JEU = {"m1": "griffes", "allure": "lourd", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
