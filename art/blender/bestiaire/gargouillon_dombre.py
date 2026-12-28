"""Gargouillon d'ombre (fiche 139, commun) : boule d'ombre à un grand œil rose, cornes crochues, bras trop longs à griffes, sourire à crocs, volutes et queue de fumée."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "gargouillon_dombre", "Flottant", 3, 4300, "commun"
MATIERES = {
    "nuit": {"hex": "#1A1424", "matiere": "peau"},
    "ombre": {"hex": "#38264F", "matiere": "peau"},
    "violet": {"hex": "#6B3FA0", "matiere": "peau"},
    "lilas": {"hex": "#C08CFF", "matiere": "lueur"},
    "rose": {"hex": "#FF3D7F", "matiere": "lueur"},
    "ivoire": {"hex": "#E8E0F0", "matiere": "os"},
}


def volute(m, role, base, direction, L_, r, sens=1):
    """Langue de fumée qui monte en crosse."""
    b, d = V(base), V(direction).normalized()
    u = V((0, 0, 1))
    pts = [b, b + d * L_ * .5 + u * L_ * .1, b + d * L_ * .85 + u * L_ * .45, b + d * L_ * .7 + u * L_ * .8, b + d * L_ * .5 + u * L_ * .7]
    tube(m, role, pts, [r, r * .8, r * .55, r * .3, r * .06], n=6, cote=(-d.y, d.x, 0))


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, .9))
    m.pivot("Tete", (0, 0, 1.0))
    m.pivot2("Bras", (.72, 0, 1.55))
    with m.art("Corps"):
        L(m, courbe([((0, .15, .28), .12, .12), ((0, .08, .55), .45, .4), ((0, 0, .95), .66, .56), ((0, 0, 1.15), .7, .58)], 2),
          lambda f: "ombre" if f.i % 2 else "nuit", n=10, debut="pointe", fin="rien", cote=(1, 0, 0))
        for k in range(8):
            a = k / 8 * math.tau + .35
            d = (math.cos(a), math.sin(a), 0)
            if d[1] < -.6:
                d = (d[0] * 1.6, -.2, 0)
            volute(m, "violet" if k % 2 else "ombre", (d[0] * .35, .05 + d[1] * .3, .55 + .08 * (k % 3)), d, .62 + .12 * (k % 2), .17)
            if k % 2:
                volute(m, "lilas", (d[0] * .72, .05 + d[1] * .62, .5), d, .25, .05)
        # contour qui se délite : mèches de fumée sur les flancs et l'arrière
        for k in range(20):
            a = -.25 + k / 19 * (math.pi + .5)
            z = .75 + .32 * (k % 4)
            d = V((math.cos(a), math.sin(a), 0))
            meche(m, ("violet", "ombre", "nuit")[k % 3], (d.x * .66, d.y * .56, z), (d.x, d.y, .9), .46, .13, .07, n=5)
            if k % 4 == 1:
                m.bloc("lilas", (d.x * 1.0, d.y * .9, z + .45), (.045, .045, .07), n=5)
        # queue de fumée
        q = courbe([((0, .45, .9), .3, .3), ((0, 1.1, .8), .22, .22), ((.25, 1.65, 1.05), .16, .16), ((.15, 1.95, 1.55), .1, .1), ((-.15, 1.8, 1.9), .02, .02)], 3)
        L(m, q, lambda f: "violet" if f.i % 3 == 0 else "nuit", n=8, debut="rien", fin="pointe")
        for i in (3, 6, 9):
            p, w = q[i][0], q[i][1]
            for s in (-1, 1):
                meche(m, "violet" if s > 0 else "ombre", p + V((s * w * .7, 0, w * .4)), (s * .4, .7, .7), .5, .13, .06, n=4)
    with m.art("Tete"):
        L(m, courbe([((0, 0, .85), .62, .52), ((0, -.02, 1.25), .86, .72), ((0, 0, 1.75), .88, .74), ((0, .04, 2.15), .66, .56), ((0, .06, 2.4), .28, .26)], 2),
          lambda f: "nuit" if f.h < .2 else "ombre", n=12, cote=(1, 0, 0), haut=(0, -1, 0))
        # grand œil unique
        c = V((0, -.72, 1.75))
        def disque(role, rx, rz, y, ep, cz=0.0):
            m.plaque(role, [c + V((rx * math.cos(a), y, rz * math.sin(a) + cz)) for a in [k / 16 * math.tau for k in range(16)]], ep)
        disque("nuit", .57, .5, -.02, .2)
        disque("ivoire", .48, .41, -.11, .12)
        disque("rose", .32, .34, -.19, .08)
        disque("nuit", .09, .25, -.25, .06)
        m.bloc("ivoire", c + V((-.13, -.29, .14)), (.09, .04, .09), n=6)
        # paupière plongeante : air mauvais
        tube(m, "violet", [c + V((-.66, .06, .34)), c + V((-.34, -.24, .42)), c + V((0, -.3, .36)), c + V((.34, -.24, .42)), c + V((.66, .06, .34))], [.07, .14, .15, .14, .07], n=6, cote=(0, 1, 0))
        # sourire à crocs
        bouche = []
        for i in range(9):
            x = -.55 + i * .1375
            z = .96 + .5 * x * x
            h = sur_peau(m, (x, -3, z), (0, 1, 0))
            bouche.append(V((x, (h[0].y if h else -.6) - .02, z)))
        tube(m, "rose", bouche, [.03, .07, .1, .12, .13, .12, .1, .07, .03], n=6, cote=(0, 1, 0))
        for i, lg in zip((1, 2, 4, 6, 7), (.17, .24, .2, .24, .17)):
            p = bouche[i]
            m.corne("ivoire", [p + V((0, -.08, .09)), p + V((0, -.13, .09 - lg * .6)), p + V((0, -.11, .09 - lg))], .075, n=5)
        with m.miroir():
            m.corne("ombre", [(.48, .02, 2.15), (.82, .05, 2.45), (1.0, 0, 2.78), (.9, -.14, 3.02), (.68, -.28, 3.0)], .23, n=7)
            tube(m, "violet", [(.77, .045, 2.39), (.9, .03, 2.58)], .22, n=7, debut="plat", fin="plat")
            volute(m, "violet", (.7, .1, 1.65), (1, .4, 0), .5, .13)
        # épines courtes dans le dos
        for z, y in ((2.35, .35), (2.0, .66), (1.55, .76), (1.15, .66)):
            m.corne("violet", [(0, y - .1, z), (0, y + .2, z + .14), (0, y + .34, z + .34)], .13, n=5)
    # bras trop longs, grandes griffes qui traînent
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Bras" + c):
            e, k, p = V((s * .74, 0, 1.5)), V((s * 1.38, .12, 1.2)), V((s * 1.4, -.5, .5))
            tube(m, "ombre", [e, k], [.2, .14], n=8)
            m.bloc("ombre", k, (.17, .17, .17), n=7)
            tube(m, "nuit", [k, k.lerp(p, .6), p], [.13, .19, .15], n=8)
            m.bloc("violet", p, (.25, .24, .2), n=8)
            meche(m, "violet", k, (s * .6, .7, .5), .45, .13, .07, n=4)
            for dx in (-.19, 0, .19):
                a = p + V((dx, -.18, -.06))
                b = a + V((dx * .5, -.22, -.1))
                tube(m, "violet", [p, a, b], [.1, .085, .07], n=5)
                m.griffe("ivoire", b, (dx * .4, -.6, -.75), .48, .085)
            m.griffe("ivoire", p + V((-s * .22, -.05, 0)), (-s * .5, -.7, -.4), .3, .065)


THEME = "ombre"
JEU = {"m1": "griffes", "allure": "tremblant", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "bond"}}
