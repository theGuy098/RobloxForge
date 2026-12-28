"""Shogun raijin-oni (fiche 45, boss) : oni géant cuirassé de laque rouge, masque à crocs et grandes cornes, bras nus aux tatouages de foudre, kanabo clouté, quatre bannières."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "demon_general", "BipedeBestial", 12, 11000, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "rouge": {"hex": "#8E1B2D", "matiere": "metal"},
    "peau": {"hex": "#8E1B2D", "matiere": "peau"},
    "noir": {"hex": "#1A1A24", "matiere": "tissu"},
    "or": {"hex": "#E8B43C", "matiere": "metal"},
    "ivoire": {"hex": "#F4E9D8", "matiere": "os"},
    "crin": {"hex": "#F4E9D8", "matiere": "poil"},
    "fer": {"hex": "#5B5F6B", "matiere": "metal"},
    "drap": {"hex": "#5B5F6B", "matiere": "tissu"},
    "toile": {"hex": "#8E1B2D", "matiere": "tissu"},
    "foudre": {"hex": "#3A7BFF", "matiere": "lueur"},
}


def cercle(m, role, c, rx, ry, ep, n=14, k=4):
    c = V(c)
    tube(m, role, [c + V((rx * math.cos(a), ry * math.sin(a), 0)) for a in [i / n * math.tau for i in range(n + 1)]], ep, n=k, cote=(0, 0, 1))


def eclair(m, pts, e=.09):
    tube(m, "foudre", pts, [e * .4] + [e] * (len(pts) - 2) + [e * .2], n=4)


def bassin_torse(m):
    m.pivot("Bassin", (0, .1, 4.9))
    m.pivot("Poitrine", (0, .1, 6.2))
    with m.art("Bassin"):
        L(m, [((0, .1, 4.3), 1.3, .95), ((0, .1, 5.2), 1.55, 1.05), ((0, .1, 5.9), 1.35, .95)], "noir", n=12, cote=(1, 0, 0))
        cercle(m, "or", (0, .1, 5.45), 1.62, 1.14, .25, k=6)
        # nœud de ceinture et masque-boucle
        m.bloc("or", (0, -1.12, 5.4), (.55, .25, .5), n=10)
        m.bloc("foudre", (0, -1.38, 5.4), (.24, .1, .24), n=8)
        # tassettes lacées
        for k in range(9):
            a = k / 9 * math.tau - math.pi / 2
            d, t = V((math.cos(a), .75 * math.sin(a), 0)), V((-math.sin(a), .75 * math.cos(a), 0))
            for i, (z, r) in enumerate(((5.0, 1.6), (4.3, 1.8), (3.65, 2.0))):
                q = d * r + V((0, .1, z))
                w = .48 + i * .05
                m.plaque("rouge", [q + t * w + V((0, 0, .36)), q + t * w - V((0, 0, .34)), q - V((0, 0, .46)) + d * .1, q - t * w - V((0, 0, .34)), q - t * w + V((0, 0, .36))], .16, normale=tuple(d))
                tube(m, "or", [q + t * w - V((0, 0, .34)) + d * .1, q - V((0, 0, .46)) + d * .2, q - t * w - V((0, 0, .34)) + d * .1], .065, n=4)
    with m.art("Poitrine"):
        L(m, courbe([((0, .1, 5.7), 1.35, .95), ((0, .05, 6.7), 1.65, 1.15), ((0, 0, 7.8), 2.3, 1.45), ((0, .1, 8.8), 2.25, 1.25), ((0, .15, 9.45), 1.1, .8)], 2),
          "rouge", n=16, cote=(1, 0, 0))
        # lacets et lames de cuirasse
        for z, rx, ry in ((6.35, 1.6, 1.13), (7.0, 1.86, 1.27), (7.65, 2.24, 1.45)):
            cercle(m, "or", (0, .02, z), rx + .03, ry + .03, .09, n=20)
            for x in (-1.0, -.5, .5, 1.0):
                y = -ry * math.sqrt(1 - (x / (rx + .1)) ** 2) - .06
                tube(m, "noir", [(x, y - .02, z + .1), (x, y - .06, z + .55)], .11, n=4)
        # plastron haut : tête de tonnerre et tomoe inventé
        m.plaque("noir", [(-1.5, -1.38, 8.95), (0, -1.5, 9.1), (1.5, -1.38, 8.95), (1.05, -1.62, 8.15), (0, -1.75, 7.8), (-1.05, -1.62, 8.15)], .2, normale=(0, -1, 0))
        tube(m, "or", [(-1.5, -1.5, 8.95), (-1.05, -1.76, 8.15), (0, -1.9, 7.8), (1.05, -1.76, 8.15), (1.5, -1.5, 8.95)], .12, n=5)
        revolution(m, ["or", "or", "noir"], [(.62, 0), (.55, .18), (.42, .14), (0, .14)], n=14, axe=(0, -1, 0), centre=(0, -1.68, 8.45))
        eclair(m, [(.12, -1.92, 8.92), (-.2, -1.94, 8.48), (.14, -1.94, 8.42), (-.12, -1.92, 7.98)], .11)
        # col d'armure
        cercle(m, "or", (0, .1, 9.45), 1.18, .86, .2, k=6)


def tete(m):
    m.pivot("Cou", (0, 0, 9.4))
    m.pivot("Tete", (0, -.15, 9.9))
    m.pivot("Machoire", (0, -.45, 10.15))
    with m.art("Cou"):
        L(m, [((0, .1, 9.1), .85, .75), ((0, -.1, 10.1), .72, .65)], "peau", n=10, cote=(1, 0, 0))
    with m.art("Tete"):
        L(m, courbe([((0, -.2, 10.05), .72, .6), ((0, -.3, 10.5), 1.12, .92), ((0, -.25, 11.2), 1.22, 1.0), ((0, -.15, 11.75), .95, .82), ((0, -.1, 12.0), .4, .4)], 2),
          "peau", n=14, cote=(1, 0, 0))

        def P(x, z, av=.05):
            t = sur_peau(m, (x, -8, z), (0, 1, 0))
            return V((x, (t[0].y if t else -1.0) - av, z))

        with m.miroir():
            # orbites noires, yeux de foudre, sourcils d'or froncés
            m.plaque("noir", [P(.14, 11.0), P(.45, 11.28), P(.95, 11.5), P(.9, 11.1), P(.55, 10.88), P(.22, 10.86)], .14, normale=(0, -1, 0))
            m.plaque("foudre", [P(.26, 11.02, .16), P(.5, 11.18, .16), P(.82, 11.34, .16), P(.72, 11.08, .16), P(.45, 10.95, .16)], .07, normale=(0, -1, 0))
            m.bloc("ivoire", P(.48, 11.08, .22), (.07, .04, .09), n=5)
            tube(m, "or", [P(.06, 11.14, .2), P(.4, 11.46, .26), P(.82, 11.66, .22), P(1.1, 11.68, .08)], [.12, .2, .14, .03], n=6)
            # pommettes saillantes et oreilles pointues
            m.bloc("peau", P(.72, 10.64, -.08), (.32, .2, .22), n=8)
            m.plaque("peau", [(1.1, -.2, 11.1), (1.75, .05, 11.55), (1.45, 0, 10.75), (1.1, -.2, 10.55)], .16)
            cercle(m, "or", (1.45, -.02, 10.55), .2, .2, .05, n=8)
        # nez large
        m.bloc("peau", P(0, 10.82, .06), (.26, .24, .24), n=10)
        with m.miroir():
            m.bloc("peau", P(.24, 10.72, .02), (.17, .15, .14), n=7)
            m.bloc("noir", P(.2, 10.65, .2), (.07, .05, .05), n=5)
        # gueule : intérieur sombre et crocs du haut
        m.plaque("noir", [P(-.72, 10.46, .08), P(-.3, 10.56, .1), P(.3, 10.56, .1), P(.72, 10.46, .08), P(.55, 10.05, .08), P(0, 9.98, .1), P(-.55, 10.05, .08)], .12, normale=(0, -1, 0))
        tube(m, "or", [P(-.78, 10.44, .14), P(-.34, 10.58, .18), P(0, 10.54, .2), P(.34, 10.58, .18), P(.78, 10.44, .14)], .075, n=5)
        for x, l in ((-.55, .48), (-.28, .22), (-.09, .2), (.09, .2), (.28, .22), (.55, .48)):
            b = P(x, 10.53, .18)
            m.corne("ivoire", [b, b + V((0, -.04, -l * .55)), b + V((0, -.02, -l))], .11 if l > .3 else .085, n=5)
        # gemme frontale et diadème de shogun
        tube(m, "or", [P(-1.05, 11.68, .08), P(-.55, 11.78, .14), P(0, 11.7, .18), P(.55, 11.78, .14), P(1.05, 11.68, .08)], .13, n=5)
        g = P(0, 11.82, .2)
        m.plaque("or", [g + V((0, 0, -.2)), g + V((.3, .02, .15)), g + V((.62, .05, .85)), g + V((0, 0, .42)), g + V((-.62, .05, .85)), g + V((-.3, .02, .15))], .12, normale=(0, -1, 0))
        m.bloc("foudre", g + V((0, -.12, .15)), (.17, .09, .2), n=6)
        # grandes cornes courbes, bagues d'or
        with m.miroir():
            pts = [(.7, -.35, 11.65), (1.3, -.55, 12.25), (1.75, -.6, 12.95), (1.72, -.55, 13.65), (1.4, -.5, 14.15)]
            m.corne("ivoire", pts, .4, n=8)
            for a, b, r in ((0, 1, .42), (1, 2, .33)):
                p, q = V(pts[a]), V(pts[b])
                c = p.lerp(q, .6)
                d = (q - p).normalized()
                m.loft([(c - d * .09, r, r), (c + d * .09, r, r)], "or", n=8, debut="plat", fin="plat")
        # crinière blanche
        for k in range(11):
            a = math.radians(-20 + 22 * k)
            d = V((math.cos(a), .0, math.sin(a)))
            b = V((d.x * .9, .35, 10.9 + d.z * .8))
            meche(m, "crin", b, V((d.x, .55, d.z * .6 - .55)), 1.7 + (k % 2) * .35, .46, .26)
        for x in (-.55, 0, .55):
            meche(m, "crin", V((x, .7, 11.1)), V((x * .4, .5, -1)), 2.0, .5, .25)
    with m.art("Machoire"):
        L(m, [((0, -.45, 10.15), .9, .25), ((0, -.9, 9.88), .82, .25), ((0, -1.24, 9.8), .5, .2)], "peau", n=10, cote=(1, 0, 0))
        for x, l in ((-.62, .72), (-.24, .2), (0, .17), (.24, .2), (.62, .72)):
            b = V((x, -1.42 + abs(x) * .25, 9.92))
            m.corne("ivoire", [b, b + V((x * .1, -.12, l * .6)), b + V((x * .12, -.06, l))], .15 if l > .3 else .085, n=6)


def bras_(m):
    for c, s in (("G", 1), ("D", -1)):
        X = lambda x, y, z: V((s * x, y, z))
        ep, co = X(2.55, .1, 8.7), X(3.55, .15, 7.0)
        poi = X(3.95, -.75, 5.35) if s > 0 else X(4.05, -1.0, 5.6)
        m.pivot("Epaule" + c, tuple(ep))
        m.pivot("Coude" + c, tuple(co))
        m.pivot("Main" + c, tuple(poi))
        with m.art("Epaule" + c):
            L(m, [(ep, .85, .85), (ep.lerp(co, .45), .92, .92), (co, .58, .58)], "peau", n=10)
            m.bloc("peau", ep, (.9, .85, .85), n=10)
            eclair(m, [ep.lerp(co, .2) + V((s * .25, -.9, .2)), ep.lerp(co, .42) + V((-s * .12, -.98, .1)), ep.lerp(co, .5) + V((s * .2, -.96, -.05)), ep.lerp(co, .78) + V((-s * .05, -.76, -.05))], .12)
            eclair(m, [ep.lerp(co, .15) + V((s * .8, -.15, .3)), ep.lerp(co, .4) + V((s * .93, .1, .1)), ep.lerp(co, .55) + V((s * .88, -.2, 0)), ep.lerp(co, .85) + V((s * .62, 0, 0))], .1)
            # sode : quatre lames sombres bordées d'or
            for i, (x, z, w) in enumerate(((3.05, 9.75, 1.15), (3.55, 9.1, 1.25), (3.95, 8.4, 1.3), (4.25, 7.7, 1.3))):
                q = X(x, .1, z)
                haut, bas = X(-.55, 0, .42), X(.42, 0, -.52)
                for yy, n_ in ((-1, (0, -1, 0)),):
                    pass
                sec = [(q + haut + V((0, 0, 0)), w * .95, .14), (q, w, .2), (q + bas, w * 1.03, .12)]
                L(m, sec, "noir", n=8, cote=(0, 1, 0), debut="plat", fin="plat", exposant=.6)
                tube(m, "or", [q + bas + V((0, -w * 1.02, 0)), q + bas + V((s * .08, 0, -.02)), q + bas + V((0, w * 1.02, 0))], .12, n=5)
                for y in (-.55, .55):
                    m.bloc("or", q + V((s * .2, y * w, .03)), (.13, .13, .13), n=5)
            m.corne("or", [X(2.8, .1, 10.0), X(3.3, .1, 10.55), X(3.4, .1, 11.15)], .3, n=6)
        with m.art("Coude" + c):
            m.bloc("peau", co, (.6, .6, .6), n=8)
            L(m, [(co, .55, .55), (co.lerp(poi, .4), .82, .82), (poi, .5, .5)], "peau", n=10)
            a, b = co.lerp(poi, .5), co.lerp(poi, .95)
            L(m, [(a, .86, .86), (b, .66, .66)], "rouge", n=10, debut="plat", fin="plat")
            for t, r in ((.5, .9), (.95, .7)):
                q = co.lerp(poi, t)
                d = (poi - co).normalized()
                m.loft([(q - d * .09, r, r), (q + d * .09, r, r)], "or", n=10, debut="plat", fin="plat")
            eclair(m, [co.lerp(poi, .05) + V((s * .1, -.68, .1)), co.lerp(poi, .2) + V((-s * .2, -.84, .05)), co.lerp(poi, .3) + V((s * .15, -.86, 0)), co.lerp(poi, .45) + V((0, -.84, 0))], .11)
        with m.art("Main" + c):
            if s > 0:
                main_ouverte(m, "peau", poi, (.15, -.45, -1), (.6, -.8, 0), 1.4)
                m.bloc("foudre", poi + V((.45, -.6, -.55)), (.18, .12, .24), n=6)
            else:
                poing(m, "peau", poi + V((0, -.05, -.45)), (0, 0, 1), (0, -1, 0), .8)


def kanabo(m):
    with m.art("MainD"):
        x, y, z0 = -4.05, -1.15, 5.15
        P = lambda t, dz: V((x - t * .12, y - t * .03, z0 + dz))
        tube(m, "noir", [P(0, -1.3), P(0, .9)], .27, n=8)
        for dz in (-1.1, -.75, .6):
            m.loft([(P(0, dz - .09), .33, .33), (P(0, dz + .09), .33, .33)], "toile", n=8, debut="plat", fin="plat")
        m.bloc("or", P(0, -1.45), (.45, .45, .34), n=10)
        sec = [(.8, .34), (1.6, .46), (3.3, .66), (5.2, .84), (6.1, .8), (6.45, .4)]
        L(m, [(P(dz / 5, dz), r, r) for dz, r in sec], "fer", n=8, debut="plat", fin="rond", cote=(1, 0, 0))
        for dz, r in ((.85, .4), (3.0, .66), (5.45, .88)):
            m.loft([(P(dz / 5, dz - .12), r, r), (P(dz / 5, dz + .12), r, r)], "or", n=8, debut="plat", fin="plat", cote=(1, 0, 0))
        for i, (dz, r) in enumerate(((1.9, .48), (2.55, .57), (3.6, .68), (4.25, .74), (4.9, .8), (5.95, .8))):
            for k in range(6):
                a = k / 6 * math.tau + (i % 2) * math.pi / 6
                d = V((math.cos(a), math.sin(a), 0))
                c = P(dz / 5, dz) + d * r * .85
                m.corne("or", [c, c + d * .22, c + d * .42 + V((0, 0, .06))], .17, n=5, cote=(0, 0, 1))
        m.corne("or", [P(1.3, 6.45), P(1.35, 6.9), P(1.4, 7.25)], .26, n=6)


def jambes(m):
    for c, s in (("G", 1), ("D", -1)):
        X = lambda x, y, z: V((s * x, y, z))
        h, g, ch = X(1.05, .1, 4.8), X(1.55, -.15, 2.7), X(1.7, .05, .8)
        m.pivot("Hanche" + c, tuple(h))
        m.pivot("Genou" + c, tuple(g))
        m.pivot("Pied" + c, tuple(ch))
        with m.art("Hanche" + c):
            L(m, [(h, .85, .9), (h.lerp(g, .55), 1.1, 1.15), (g, .92, .98)], "drap", n=10, cote=(1, 0, 0))
        with m.art("Genou" + c):
            L(m, [(g, .93, .99), (g.lerp(ch, .45), 1.05, 1.1), (ch + V((0, 0, .35)), .62, .65)], "drap", n=10, cote=(1, 0, 0))
            # jambière et genouillère
            L(m, [(g + V((0, -.95, -.25)), .55, .2), (ch + V((0, -.75, .35)), .42, .2)], "rouge", n=8, cote=(1, 0, 0), debut="plat", fin="plat", exposant=.7)
            tube(m, "or", [g + V((0, -1.18, -.3)), ch + V((0, -.98, .4))], .1, n=5)
            m.bloc("noir", g + V((0, -.92, .05)), (.55, .3, .48), n=10)
            m.bloc("or", g + V((0, -1.22, .05)), (.22, .14, .22), n=8)
            tube(m, "noir", [(s * 1.7 + .66 * math.cos(a), .05 + .68 * math.sin(a), 1.2) for a in [k / 10 * math.tau for k in range(11)]], .15, n=4, cote=(0, 0, 1))
        with m.art("Pied" + c):
            L(m, [(X(1.7, .35, .55), .6, .48), (X(1.75, -.45, .48), .76, .46), (X(1.8, -1.2, .36), .66, .34)], "peau", n=10, cote=(1, 0, 0))
            boite(m, "noir", (s * 1.75, -.35, .1), (1.6, 2.3, .26))
            for k in (-1, 0, 1):
                m.griffe("ivoire", X(1.8 + k * .42, -1.45, .34), (s * k * .15, -1, 0), .5, .17)


def bannieres(m):
    with m.art("Poitrine"):
        for k, (x0, x1, z1) in enumerate(((-1.3, -3.9, 12.6), (-.55, -1.7, 13.9), (.55, 1.7, 13.9), (1.3, 3.9, 12.6))):
            a, b = V((x0, 1.35, 7.8)), V((x1, 2.0, z1))
            d = (b - a).normalized()
            tube(m, "noir", [a, b], .13, n=6)
            m.bloc("or", b + d * .15, (.22, .22, .3), n=8)
            t = V((d.z, 0, -d.x))
            role, sig = (("toile", "ivoire"), ("ivoire", "toile"))[k in (0, 3)]
            c = b - d * 1.7 + V((0, .02, 0))
            q = lambda u, v, y=0: c + d * u + t * v + V((0, y, 0))
            m.plaque(role, [q(1.55, -.75), q(1.55, .75), q(-1.6, .75), q(-1.25, 0), q(-1.6, -.75)], .1, normale=(0, -1, 0))
            tube(m, "or", [q(1.6, -.85), q(1.6, .85)], .1, n=5)
            # signe inventé : losange et deux chevrons
            for y in (-.09, .09):
                m.plaque(sig, [q(.95, 0, y), q(.55, .34, y), q(.15, 0, y), q(.55, -.34, y)], .05, normale=(0, -1, 0))
                for u in (-.2, -.65):
                    tube(m, sig, [q(u - .2, -.45, y), q(u + .1, 0, y), q(u - .2, .45, y)], .07, n=4)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    bassin_torse(m)
    tete(m)
    bras_(m)
    kanabo(m)
    jambes(m)
    bannieres(m)


THEME = "foudre"
COULEURS_EFFET = ((58, 123, 255), (232, 180, 60))
JEU = {"m1": "coup_poing", "allure": "lourd", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
