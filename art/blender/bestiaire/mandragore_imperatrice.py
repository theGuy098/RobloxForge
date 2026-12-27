"""Mandragore impératrice (fiche 44) : fleur-reine à gueule dentée, corolle de huit pétales, pistil-lumière, lianes-bras, bulbe à racines."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "mandragore_imperatrice", "Massif", 12, 10000, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "tige": {"hex": "#2F8F3E", "matiere": "feuille"},
    "pousse": {"hex": "#9BD13C", "matiere": "feuille"},
    "carmin": {"hex": "#E8285A", "matiere": "peau"},
    "rose": {"hex": "#FFB3C7", "matiere": "peau"},
    "or": {"hex": "#FFD84A", "matiere": "lueur"},
    "prune": {"hex": "#5B2A55", "matiere": "peau"},
    "bouche": {"hex": "#5B2A55", "matiere": "peau"},
    "ivoire": {"hex": "#FFF3DC", "matiere": "os"},
    "sombre": {"hex": "#2A1228", "matiere": "cuir"},
}


def epine(m, base, d, l=.45, r=.13, role="ivoire"):
    b, d = V(base), V(d).normalized()
    m.loft([(b - d * .08, r, r), (b + d * l * .5, r * .55, r * .55), (b + d * l + V((0, 0, .08)), 0, 0)], role, n=5, debut="rien", fin="pointe",
           cote=d.orthogonal().normalized(), haut=d.orthogonal().normalized().cross(d))


def feuille(m, base, d, l, w, monte, tombe, role="pousse"):
    """Feuille dentelée : limbe plié sur sa nervure, dents sur les bords."""
    b, d = V(base), V(d).normalized()
    t = V((-d.y, d.x, 0)).normalized()
    p = lambda u: b + d * l * u + V((0, 0, monte * math.sin(u * math.pi) - tombe * u * u))
    larg = [0, .75, 1.0, .72, 0]
    for s in (-1, 1):
        bord = [p(i / 4) + t * s * w * larg[i] + V((0, 0, .18 * larg[i])) for i in range(5)]
        for i in range(4):
            dent = bord[i].lerp(bord[i + 1], .7) + t * s * .28 * (1 if i < 3 else 0) + d * .2
            m.plaque(role, [p(i / 4), p((i + 1) / 4), bord[i + 1] if i < 3 else dent], .09, normale=(0, 0, 1))
            if i < 3:
                m.plaque(role, [p(i / 4), bord[i + 1], dent, bord[i]], .09, normale=(0, 0, 1))
    tube(m, "tige", [p(u) + V((0, 0, .08)) for u in (0, .25, .5, .75, .98)], [.17, .14, .11, .07, 0], n=5)


def petale(m, c, a, l, w):
    c = V(c)
    d, t = V((math.cos(a), 0, math.sin(a))), V((-math.sin(a), 0, math.cos(a)))
    Y = V((0, 1, 0))
    def p(u, k=0.0):
        return c + d * l * u + Y * (k - .9 * u * u + .25)
    L(m, [(p(.1), w * .35, .13), (p(.38), w * .82, .15), (p(.62), w, .13), (p(.84), w * .68, .11), (p(1.0), 0, 0)], "carmin", n=8, cote=t, haut=(0, -1, 0), fin="pointe")
    L(m, [(p(.18, -.17), w * .2, .05), (p(.42, -.19), w * .52, .06), (p(.64, -.17), w * .56, .06), (p(.82, -.13), 0, 0)], "rose", n=8, cote=t, haut=(0, -1, 0), fin="pointe")
    for s in (-.45, 0, .45):
        tube(m, "carmin", [p(.22, -.24) + t * s * w * .25, p(.5, -.27) + t * s * w * .55, p(.7, -.2) + t * s * w * .6], [.06, .045, 0], n=4)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 2.0)), ("Poitrine", (0, .3, 4.0)), ("Tete", (0, .3, 7.9))):
        m.pivot(n, p)
    for n, q in (("Epaule", (.9, .1, 6.7)), ("Coude", (2.7, -.2, 6.6)), ("Poing", (3.35, -.7, 4.7)),
                 ("Hanche", (1.5, 0, 1.6)), ("Genou", (2.2, -.2, .9)), ("Pied", (2.7, -.4, .35))):
        m.pivot2(n, q)

    with m.art("Bassin"):
        # bulbe ventru, nervures prune
        L(m, courbe([((0, 0, .45), 1.1, 1.1), ((0, 0, 1.2), 2.2, 2.2), ((0, 0, 2.1), 2.35, 2.35), ((0, 0, 3.0), 1.7, 1.7), ((0, .2, 3.7), .9, .9)]), "tige", n=12, haut=(0, 1, 0))
        for i in range(10):
            a = i / 10 * math.tau + .3
            u = V((math.cos(a), math.sin(a), 0))
            tube(m, "prune", [u * r + V((0, 0, z)) for r, z in ((1.05, .5), (2.17, 1.2), (2.33, 2.1), (1.72, 3.0), (.95, 3.65))], [.13, .2, .22, .17, .08], n=6)
        for i in range(10):
            a = i / 10 * math.tau + .62
            z = 1.5 + (i % 2) * .9
            m.bloc("pousse", (math.cos(a) * 2.22, math.sin(a) * 2.22, z), (.24, .24, .24), n=7, bruit=.1)
        # six feuilles : collerette au sol et manteau derrière
        for a, l, mo, to in ((-.55, 3.3, .8, .7), (math.pi + .55, 3.3, .8, .7), (.35, 3.4, 1.3, .9), (math.pi - .35, 3.4, 1.3, .9), (1.15, 3.2, 1.9, .7), (math.pi - 1.15, 3.2, 1.9, .7)):
            d = (math.cos(a), math.sin(a), 0)
            feuille(m, (d[0] * 1.2, d[1] * 1.2, 3.25), d, l, 1.15, mo, to, "pousse")

    # racines : courtes jambes noueuses
    with m.miroir():
        with m.art("HancheG"):
            tube(m, "tige", [(1.1, 0, 1.6), (1.75, -.1, 1.45), (2.25, -.2, .95)], [.6, .5, .4], n=9)
        with m.art("GenouG"):
            tube(m, "prune", [(2.15, -.2, 1.0), (2.6, -.3, .75), (2.75, -.45, .35)], [.42, .36, .28], n=8)
        with m.art("PiedG"):
            for dx, dy in ((.9, -.5), (.35, -1.2), (.7, .6), (-.25, -1.25)):
                tube(m, "prune", [(2.7, -.4, .42), (2.7 + dx * .55, -.4 + dy * .55, .3), (2.7 + dx, -.4 + dy, .05)], [.3, .19, .03], n=6)
        with m.art("Bassin"):
            tube(m, "prune", [(.9, 1.3, 1.0), (1.7, 2.1, .65), (2.0, 2.9, .08)], [.42, .26, .03], n=6)
            tube(m, "prune", [(.8, -1.6, .8), (1.1, -2.4, .45), (1.0, -2.95, .08)], [.34, .22, .03], n=6)

    # tige à segments épineux, en S
    with m.art("Poitrine"):
        axe = [(0, .2, 3.4), (0, .6, 4.5), (0, .7, 5.6), (0, .45, 6.7), (0, .35, 7.7), (0, .45, 8.5)]
        ray = [.95, .85, .78, .72, .68, .7]
        for i in range(len(axe) - 1):
            a, b = V(axe[i]), V(axe[i + 1])
            L(m, [(a, ray[i] * .8, ray[i] * .8), (a.lerp(b, .45), ray[i] * 1.08, ray[i] * 1.08), (b, ray[i + 1] * .82, ray[i + 1] * .82)], "tige", n=10, haut=(0, 1, 0))
            tube(m, "pousse", [b + V((math.cos(t), math.sin(t), 0)) * ray[i + 1] * .84 for t in [k / 10 * math.tau for k in range(11)]], .13, n=4, debut="rien", fin="rien")
            c = a.lerp(b, .5)
            for k in range(4):
                t = k / 4 * math.tau + i * 1.1
                u = V((math.cos(t), math.sin(t), 0))
                epine(m, c + u * ray[i] * .98, u + V((0, 0, .35)), .55, .17)
        # bandes claires au plastron
        for z, y, w in ((4.6, -.4, .55), (5.3, -.25, .5), (6.0, -.3, .48), (6.7, -.4, .45), (7.4, -.45, .4)):
            tube(m, "pousse", [(-w, y + .25, z + .15), (0, y, z - .1), (w, y + .25, z + .15)], [.08, .2, .08], n=6, cote=(0, 1, 0))

    # lianes-bras : arquées puis enroulées, près du corps
    with m.miroir():
        for art, pts, r in (("EpauleG", [(.45, .3, 6.7), (1.4, .1, 7.25), (2.3, -.1, 7.15), (2.85, -.2, 6.5)], [.48, .42, .37, .34]),
                            ("CoudeG", [(2.82, -.2, 6.6), (3.25, -.35, 5.9), (3.45, -.55, 5.2), (3.35, -.75, 4.6)], [.35, .33, .3, .27]),
                            ("PoingG", [(3.36, -.73, 4.7), (3.0, -1.0, 4.1), (2.45, -1.25, 4.15), (2.3, -1.35, 4.7), (2.7, -1.4, 5.0), (2.98, -1.4, 4.68)], [.28, .25, .21, .16, .11, .02])):
            with m.art(art):
                tube(m, "tige", pts, r, n=7, cote=(0, 1, 0))
                for i in range(len(pts) - 1):
                    a, b = V(pts[i]), V(pts[i + 1])
                    c, t = a.lerp(b, .5), (b - a).normalized()
                    n1 = t.cross(V((0, 1, 0))).normalized()
                    for s, dy in ((1, -.2), (-1, .25)):
                        u = (n1 * s + V((0, dy, 0))).normalized()
                        epine(m, c + u * r[i] * .85, u, .42, .13)
        with m.art("EpauleG"):
            feuille(m, (2.3, -.1, 7.25), (.8, .25, 0), 1.3, .5, .55, .1)
        with m.art("PoingG"):
            for a in (-.6, 1.0):
                feuille(m, (3.36, -.75, 4.65), (math.cos(a), -.4, 0), .9, .32, .25, .5)

    with m.art("Tete"):
        c = (0, 1.0, 9.35)
        for i in range(8):
            petale(m, c, i / 8 * math.tau + math.pi / 8, 3.45, 1.25)
        for i in range(8):      # sépales
            a = i / 8 * math.tau
            d = V((math.cos(a), 0, math.sin(a)))
            L(m, [(V(c) + d * .8 + V((0, .15, 0)), .5, .15), (V(c) + d * 1.9 + V((0, .2, 0)), .34, .1), (V(c) + d * 3.0 + V((0, -.2, 0)), 0, 0)], "pousse", n=6,
              cote=(-d.z, 0, d.x), haut=(0, -1, 0), fin="pointe")
        m.bloc("tige", (0, .85, 9.2), (1.4, .85, 1.4), n=12)
    # la gueule : deux lèvres charnues et dentées
    haut = [((0, .7, 9.85), 1.15, .75), ((0, -.25, 10.15), 1.9, .85), ((0, -1.2, 10.12), 1.75, .62), ((0, -1.9, 9.98), 1.1, .3)]
    bas = [((0, .5, 8.8), 1.1, .5), ((0, -.5, 8.72), 1.7, .58), ((0, -1.35, 8.82), 1.55, .45), ((0, -1.95, 9.0), .95, .25)]
    gueule(m, haut, bas, (0, .45, 9.25), .34, lambda f: "rose" if f.h < -.5 else "carmin", lambda f: "rose" if f.h > .5 else "carmin",
           dents_haut=[(.97, .28, .55), (.93, .72, .95), (.8, .9, .45), (.66, .93, .62), (.52, .93, .36), (.4, .9, .45)],
           dents_bas=[(.97, .25, .45), (.92, .72, .8), (.78, .9, .4), (.63, .93, .55), (.48, .9, .34)], r_dent=.17, n=12, art_bas="Tete")
    with m.art("Tete"):
        # gorge et langue
        m.bloc("sombre", (0, .2, 9.3), (1.15, .6, .65), n=10)
        tube(m, "rose", [(0, .1, 8.85), (0, -.9, 8.65), (0, -1.6, 8.6), (0, -2.0, 8.3)], [.4, .36, .28, .08], n=8)
        # lèvres ourlées
        tube(m, "rose", [(-1.55, -.6, 9.75), (-1.45, -1.3, 9.7), (-.95, -1.9, 9.75), (0, -2.12, 9.8), (.95, -1.9, 9.75), (1.45, -1.3, 9.7), (1.55, -.6, 9.75)], .17, n=7)
        # pistil-lumière au-dessus de la langue : tige courbe et globe
        tube(m, "pousse", [(0, -.1, 9.0), (0, -1.1, 9.3), (0, -2.0, 9.35), (0, -2.6, 9.25)], [.24, .2, .16, .14], n=7)
        m.bloc("or", (0, -2.85, 9.25), (.45, .45, .45), n=12, k=4)
        for i in range(5):
            a = i / 5 * math.tau + .3
            tube(m, "carmin", [(0, -2.55, 9.25), (math.cos(a) * .4, -2.75, 9.25 + math.sin(a) * .4), (math.cos(a) * .42, -3.05, 9.25 + math.sin(a) * .42)], [.14, .1, 0], n=5)
        with m.miroir():
            # yeux de reine : fentes dorées sous une paupière prune relevée
            m.bloc("sombre", (.8, -1.4, 10.62), (.55, .3, .34), n=10)
            m.bloc("or", (.82, -1.63, 10.6), (.4, .16, .2), n=10)
            m.bloc("sombre", (.76, -1.79, 10.58), (.07, .04, .18), n=6)
            tube(m, "prune", [(.22, -1.85, 10.62), (.7, -1.86, 10.92), (1.25, -1.55, 11.02), (1.6, -1.2, 11.3)], [.12, .2, .16, .02], n=7)
            # diadème d'épines dorées et grains sur les lèvres
            for x, h in ((.45, .75), (1.05, .55)):
                m.loft([((x, -.55, 10.85), .18, .16), ((x * 1.15, -.55, 10.95 + h * .6), .12, .1), ((x * 1.25, -.7, 10.95 + h), 0, 0)], "or", n=5, fin="pointe", haut=(0, 1, 0))
            for x, y, z in ((1.45, -.2, 10.75), (1.75, -.85, 10.35), (1.0, -.2, 8.35), (1.55, -.9, 8.55), (.6, -1.55, 8.55)):
                m.bloc("rose", (x, y, z), (.17, .17, .17), n=7, k=2)
        m.loft([((0, -.65, 10.9), .2, .18), ((0, -.65, 11.6), .14, .12), ((0, -.85, 12.0), 0, 0)], "or", n=5, fin="pointe", haut=(0, 1, 0))
    m.fermer()


THEME = "nature"
COULEURS_EFFET = ((255, 216, 74), (232, 40, 90))
JEU = {"m1": "morsure", "allure": "lourd", "cone": {"variante": "cri", "effet": "poison"}, "charge": {"variante": "ruee"}}
