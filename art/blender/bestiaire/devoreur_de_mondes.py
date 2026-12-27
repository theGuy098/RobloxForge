"""Voraxis, dévoreur de mondes (fiche 43, boss) : colosse de cristal violet sans jambes, heaume au visage de néant cornu en croissant, gueule-portail au torse, disque d'accrétion, mains géantes, traîne en spirale."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "devoreur_de_mondes", "Flottant", 15, 12500, "boss"
ARTICULATIONS_EN_PLUS = {"Disque": "Corps"}
MATIERES = {
    "noir": {"hex": "#07060F", "matiere": "tissu"},
    "sombre": {"hex": "#221247", "matiere": "pierre"},
    "armure": {"hex": "#342660", "matiere": "pierre"},
    "lilas": {"hex": "#6E58A8", "matiere": "pierre"},
    "dent": {"hex": "#FFE4F2", "matiere": "os"},
    "violet": {"hex": "#7B2FF7", "matiere": "lueur"},
    "rose": {"hex": "#FF5DA2", "matiere": "lueur"},
    "or": {"hex": "#FFC857", "matiere": "lueur"},
    "cyan": {"hex": "#54F0FF", "matiere": "lueur"},
    "planor": {"hex": "#FFC857", "matiere": "pierre"},
    "planrose": {"hex": "#FF5DA2", "matiere": "pierre"},
    "plancyan": {"hex": "#54F0FF", "matiere": "pierre"},
}
C = V((0, -1.95, 9.55))  # centre de la gueule


def cercle(m, role, c, r, ep, n=20, k=5, axe="y"):
    c = V(c)
    pts = [c + V((r * math.cos(a), 0, r * math.sin(a))) for a in [i / n * math.tau for i in range(n + 1)]]
    tube(m, role, pts, ep, n=k, cote=(0, 1, 0))


def plaque_bord(m, role, pts, ep=.2, bord="lilas", r=.09, normale=(0, -1, 0)):
    m.plaque(role, pts, ep, normale=normale, releve=.18)
    tube(m, bord, list(pts) + [pts[0]], r, n=4)


def etincelles(m, pts, r=.07):
    for i, p in enumerate(pts):
        m.bloc(("cyan", "rose", "dent")[i % 3], p, (r, r, r * 1.5), n=4, k=1)


def torse(m):
    with m.art("Corps"):
        L(m, courbe([((0, .2, 6.3), 1.35, 1.0), ((0, .1, 7.5), 1.7, 1.25), ((0, 0, 9.3), 2.6, 1.7), ((0, .1, 10.8), 2.85, 1.55), ((0, .2, 11.7), 1.6, 1.0), ((0, .2, 12.0), .7, .6)], 2),
          lambda f: "sombre" if f.i % 3 == 0 else "armure", n=18, cote=(1, 0, 0), exposant=.85)
        with m.miroir():
            # pectoraux et flancs en facettes
            plaque_bord(m, "armure", [(.25, -1.6, 11.65), (1.6, -1.5, 11.75), (2.6, -1.1, 11.0), (2.05, -1.85, 10.3), (1.3, -2.0, 11.05), (.3, -2.0, 11.4)])
            plaque_bord(m, "lilas", [(2.0, -1.65, 10.05), (2.55, -1.1, 10.5), (2.4, -1.05, 9.0), (1.95, -1.6, 8.6)], r=.08, bord="armure")
            plaque_bord(m, "armure", [(1.85, -1.6, 8.3), (2.0, -1.2, 8.7), (1.6, -1.15, 7.2), (.8, -1.45, 7.0), (.9, -1.75, 7.75)])
            plaque_bord(m, "sombre", [(.05, -1.75, 7.6), (.75, -1.55, 7.5), (.65, -1.3, 6.4), (.05, -1.4, 6.0)])
            # dos : omoplates taillées
            plaque_bord(m, "armure", [(.2, 1.75, 11.3), (2.2, 1.35, 11.1), (1.8, 1.7, 9.5), (.2, 1.95, 9.0)], normale=(0, 1, 0))
            plaque_bord(m, "sombre", [(.2, 1.75, 8.7), (1.5, 1.45, 9.1), (1.0, 1.35, 7.3), (.15, 1.5, 6.9)], normale=(0, 1, 0))
        for i in range(4):
            m.corne("lilas", [(0, 1.6, 11.2 - i * 1.05), (0, 2.25, 11.35 - i * 1.05), (0, 2.6, 11.85 - i * 1.05)], .28, n=4)
        etincelles(m, [(1.5, -2.05, 11.4), (-2.1, -1.95, 9.6), (1.0, -1.95, 7.6), (-1.4, -2.0, 11.0), (-.9, -1.95, 7.3), (2.35, -1.6, 9.5), (.9, 2.05, 10.4), (-1.2, 2.0, 8.3), (1.7, 1.8, 9.8)])


def gueule_portail(m):
    with m.art("Corps"):
        c = C
        # puits sans fond
        revolution(m, ["sombre", "noir"], [(2.05, -.5), (1.9, .0), (0, .02)], n=30, axe=(0, -1, 0), centre=tuple(c))
        cercle(m, "armure", c, 2.02, .34, n=30, k=8)
        cercle(m, "violet", c + V((0, -.3, 0)), 1.8, .14, n=22)
        cercle(m, "rose", c + V((0, -.2, 0)), 1.3, .08, n=28, k=5)
        cercle(m, "cyan", c + V((0, -.1, 0)), .98, .05, n=24, k=4)
        for rr, nb, l, ep, av, dec in ((1.8, 13, .95, .27, .42, 0), (1.25, 9, .34, .11, .28, .5)):
            for k in range(nb):
                a = (k + dec) / nb * math.tau
                d = V((math.cos(a), 0, math.sin(a)))
                lg = l * (1.0, .62, .85)[k % 3]
                m.corne("dent", [c + d * rr + V((0, -av, 0)), c + d * (rr - lg * .55) + V((0, -av - .14, 0)), c + d * (rr - lg) + V((0, -av - .06, 0))], ep, n=7, cote=(0, 1, 0))
        for k in range(3):
            a0 = k / 3 * math.tau
            tube(m, ("violet", "sombre", "violet")[k], [c + V((r * math.cos(a0 + t), -.08, r * math.sin(a0 + t))) for r, t in ((.68, 0), (.5, .9), (.3, 1.8), (.1, 2.7))], [.09, .08, .05, .01], n=4, cote=(0, 1, 0))


def tete(m):
    m.pivot("Tete", (0, 0, 11.9))
    with m.art("Tete"):
        L(m, [((0, .15, 11.7), .8, .65), ((0, 0, 12.3), .65, .55)], "sombre", n=10, cote=(1, 0, 0))
        L(m, courbe([((0, 0, 12.0), .5, .5), ((0, 0, 12.55), 1.02, .85), ((0, .05, 13.35), 1.18, .98), ((0, .1, 14.0), .92, .8), ((0, .15, 14.4), .3, .3)], 2),
          "armure", n=14, cote=(1, 0, 0))
        # le visage : un vide noir en ogive renversée, bordé de lilas
        vide = [(0, 13.72), (.5, 13.6), (.82, 13.2), (.75, 12.65), (.4, 12.2), (0, 11.95), (-.4, 12.2), (-.75, 12.65), (-.82, 13.2), (-.5, 13.6)]
        m.plaque("noir", [(x, -1.12, z) for x, z in vide], .2, normale=(0, -1, 0))
        tube(m, "lilas", [(x * 1.06, -1.14 + abs(x) * .2, z) for x, z in vide + vide[:1]], .12, n=5, cote=(0, 1, 0))
        # croissant frontal et gemme
        plaque_bord(m, "lilas", [(0, -1.3, 13.68), (.5, -1.18, 14.05), (0, -1.05, 14.3), (-.5, -1.18, 14.05)], ep=.14, bord="armure", r=.07)
        m.bloc("violet", (0, -1.42, 14.0), (.14, .09, .2), n=6)
        with m.miroir():
            pts = [(.7, -.1, 13.75), (1.55, -.2, 14.1), (2.05, -.25, 14.8), (1.95, -.25, 15.55), (1.45, -.25, 16.1)]
            m.corne("lilas", pts, .46, n=8, cote=(0, 1, 0))
            tube(m, "violet", [(x * .98, y - .34 + i * .04, z + .03) for i, (x, y, z) in enumerate(pts[:4])], [.07, .07, .05, .02], n=4, cote=(0, 1, 0))
            m.bloc("sombre", (1.08, .05, 13.0), (.28, .5, .5), n=10)


def bras_(m):
    for c, s in (("G", 1), ("D", -1)):
        X = lambda x, y, z: V((s * x, y, z))
        ep, co, po = X(3.25, .1, 11.0), X(4.55, .2, 9.2), X(5.35, -1.15, 8.55)
        m.pivot("Bras" + c, tuple(ep))
        with m.art("Bras" + c):
            # épaulière à trois écailles et pointe
            for k, (x, z, rx, rz) in enumerate(((3.25, 11.55, 1.3, .9), (3.8, 10.95, 1.05, .65), (4.05, 10.4, .8, .48))):
                m.bloc("lilas" if k == 1 else "armure", X(x, .05, z), (rx, rx * .95, rz), n=14, k=4)
                tube(m, "lilas", [X(x + .15, .05 - rx, z - rz * .4), X(x + rx * .98, .05, z - rz * .45), X(x + .15, .05 + rx, z - rz * .4)], .1, n=4)
            m.corne("lilas", [X(3.7, .1, 12.2), X(4.45, .1, 12.7), X(4.8, .1, 13.45)], .36, n=6)
            etincelles(m, [X(3.3, -1.22, 11.65), X(3.95, -.95, 11.0)])
            L(m, [(ep, .7, .7), (ep.lerp(co, .5), .72, .72), (co, .5, .5)], "sombre", n=12)
            m.bloc("armure", co, (.66, .66, .66), n=8)
            m.corne("lilas", [co + V((s * .3, .2, 0)), co + V((s * .95, .55, -.1)), co + V((s * 1.25, .75, .4))], .24, n=5)
            # avant-bras évasé et main géante ouverte
            L(m, [(co, .5, .5), (co.lerp(po, .45), .95, .95), (co.lerp(po, .92), .72, .72)], "armure", n=8, debut="plat", fin="plat")
            d = (po - co).normalized()
            for t, r in ((.25, .82), (.9, .8)):
                q = co.lerp(po, t)
                m.loft([(q - d * .11, r, r), (q + d * .11, r, r)], "lilas", n=8, debut="plat", fin="plat")
            p = X(5.55, -1.55, 8.3)
            m.bloc("sombre", p, (.95, .55, .9), n=12)
            m.bloc("armure", p + V((0, .4, 0)), (.75, .35, .7), n=8)
            m.bloc("violet", p + V((0, -.56, 0)), (.3, .07, .34), n=8)
            doigts = [(-.62, 14), (-.22, -2), (.22, -18), (.62, -36)]
            for k, (dx, a) in enumerate(doigts):
                lg = (.95, 1.1, 1.08, .88)[k]
                a0 = p + X(dx * .3 + .35, 0, -.35 + .5 - k * .36)
                v = V((s * math.cos(math.radians(a + 10)), -.15, math.sin(math.radians(a + 10))))
                b = a0 + v * lg + V((0, -.2, 0))
                e = b + v * lg * .65 + V((0, -.55, .15))
                tube(m, "armure", [a0, b], [.34, .28], n=9)
                m.bloc("lilas", b, (.3, .3, .3), n=6)
                tube(m, "sombre", [b, e], [.27, .2], n=9)
                m.corne("lilas", [e, e + v * .35 + V((0, -.35, .05)), e + v * .4 + V((0, -.8, .25))], .2, n=5)
            a0 = p + X(-.55, -.15, .4)
            b = a0 + X(-.45, -.35, .75)
            tube(m, "armure", [a0, b], [.36, .27], n=7)
            m.bloc("lilas", b, (.29, .29, .29), n=6)
            m.corne("lilas", [b, b + X(.05, -.3, .55), b + X(.35, -.65, .8)], .24, n=5)


def disque(m):
    c = V((0, .1, 6.75))
    axe = V((0, -.24, 1)).normalized()
    m.pivot("Disque", tuple(c))
    with m.art("Disque"):
        prof = [(2.0, 0), (2.9, -.16), (3.75, -.13), (4.6, -.09), (5.5, 0), (4.6, .09), (3.75, .13), (2.9, .16), (2.0, 0)]
        revolution(m, ["or", "planrose", "rose", "violet", "violet", "rose", "planor", "or"], prof, n=44, axe=axe, centre=tuple(c))
        a = V((1, 0, 0))
        b = axe.cross(a)
        P = lambda t, r, h=.2: c + (a * math.cos(t) + b * math.sin(t)) * r + axe * h
        # bras spiraux qui débordent du disque
        for k in range(5):
            t0 = k / 5 * math.tau
            tube(m, ("or", "dent", "rose", "or", "violet")[k], [P(t0 + i * .2, 2.1 + i * .32) for i in range(13)], [.04, .08, .1, .12, .12, .12, .1, .1, .09, .07, .05, .03, .01], n=5, cote=tuple(axe))
    # orbite et six planètes
    with m.art("Disque"):
        a2 = V((1, 0, .12)).normalized()
        b2 = V((0, 1, .3)).normalized()
        O = lambda t: c + V((0, 0, .5)) + (a2 * math.cos(t) + b2 * math.sin(t)) * 6.9
        tube(m, "cyan", [O(i / 40 * math.tau) for i in range(41)], .05, n=3, cote=(0, 0, 1))
        a3, b3 = V((1, 0, .2)).normalized(), V((0, 1, .25)).normalized()
        H = lambda t: V((0, .4, 12.6)) + (a3 * math.cos(t) + b3 * math.sin(t)) * 4.9
        tube(m, "cyan", [H(i / 40 * math.tau) for i in range(41)], .04, n=3, cote=(0, 0, 1))
        for k, (t, role, r) in enumerate(((3.45, "plancyan", .55), (5.55, "planor", .85), (.15, "planrose", .42), (1.0, "planor", .65), (2.45, "plancyan", .5), (4.15, "planrose", .38))):
            p = O(t) if k < 4 else H((2.55, .45)[k - 4])
            m.bloc(role, p, (r, r, r), n=12, k=6)
            tube(m, ("dent", "planrose", "or", "planrose", "dent", "or")[k], [p + V((r * 1.04 * math.cos(u), r * 1.04 * math.sin(u), r * .28 * math.cos(u))) for u in [i / 12 * math.tau for i in range(13)]], r * .09, n=4, cote=(0, 0, 1))


def traine(m):
    with m.art("Corps"):
        pts = [(0, .2, 6.7), (.1, .2, 5.4), (.75, .5, 4.2), (.2, .9, 3.1), (-.85, .55, 2.2), (-.45, -.05, 1.25), (.55, .1, .65), (1.25, .4, 1.0)]
        rs = [1.65, 1.35, 1.05, .85, .65, .48, .28, .03]
        L(m, [(p, r, r * .9) for p, r in zip(pts, rs)], lambda f: "noir" if f.i % 2 else "sombre", n=16, debut="plat", fin="pointe", cote=(1, 0, 0))
        for k, role in enumerate(("armure", "sombre", "violet", "sombre")):
            a0 = k / 4 * math.tau + .5
            v = []
            for i, (p, r) in enumerate(zip(pts, rs)):
                a = a0 + i * .75
                v.append(V(p) + V((math.cos(a) * r * 1.02, math.sin(a) * r * .95, 0)))
            tube(m, role, v, [.12, .18, .16, .13, .1, .08, .05, .01], n=6)
        for k in range(5):
            a = k / 5 * math.tau
            m.corne("sombre", [(1.2 * math.cos(a), .2 + math.sin(a), 6.0), (1.9 * math.cos(a + .5), .2 + 1.5 * math.sin(a + .5), 4.8), (1.6 * math.cos(a + 1.2), .3 + 1.3 * math.sin(a + 1.2), 3.6)], .36, n=5)
        etincelles(m, [(1.5, -.4, 4.6), (-1.6, .1, 3.6), (1.2, -.2, 2.4), (-1.4, -.5, 1.4), (.4, -1.2, 5.3), (-.9, -1.0, 4.4), (1.9, .6, 1.8)], .09)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 7.5))
    torse(m)
    gueule_portail(m)
    tete(m)
    bras_(m)
    disque(m)
    traine(m)


THEME = "astral"
COULEURS_EFFET = ((123, 47, 247), (255, 93, 162))
JEU = {"m1": "coup_poing", "allure": "glissant", "cone": {"variante": "tourbillon", "effet": "attire"}, "charge": {"variante": "ruee"}}
