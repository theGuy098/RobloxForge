"""Morvrane, mère des bourbiers (fiche 91, sans image) : géante de tourbe à demi immergée, couronne de becs de héron, ventre-chaudron de vase, saule sur le dos."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "mere_des_bourbiers", "Massif", 11, 11600, "boss"
ARTICULATIONS_EN_PLUS = {"Feux": "Bassin"}
MATIERES = {
    "tourbe": {"hex": "#223328", "matiere": "pierre"},
    "mousse": {"hex": "#47613C", "matiere": "mousse"},
    "feuille": {"hex": "#8AA04E", "matiere": "feuille"},
    "saule": {"hex": "#47613C", "matiere": "feuille"},
    "bois": {"hex": "#4A3B2A", "matiere": "ecorce"},
    "violet": {"hex": "#5A3A5E", "matiere": "plume"},
    "os": {"hex": "#C8BF8A", "matiere": "os"},
    "peau": {"hex": "#5F7A48", "matiere": "peau"},
    "lueur": {"hex": "#B4FF3C", "matiere": "lueur"},
    "vase": {"hex": "#6FA82A", "matiere": "peau"},
    "sombre": {"hex": "#101A12", "matiere": "cuir"},
}


def rideau(m, base, d, n, long, larg, role, graine):
    """Brin de saule : une liane et des feuilles lancéolées en paires."""
    b, d = V(base), V(d).normalized()
    pts = [b, b + d * .7 + V((0, 0, -long * .22)), b + d * .95 + V((0, 0, -long * .6)), b + d * 1.0 + V((0, 0, -long))]
    tube(m, "bois", pts, [.09, .06, .04, .02], n=3)
    lat = V((-d.y, d.x, 0)).normalized()
    for i in range(n):
        t = (i + .6) / n * 3
        k = min(2, int(t))
        p = pts[k].lerp(pts[k + 1], t - k)
        for s in (-1, 1):
            meche(m, role if (i + graine) % 3 else "feuille", p, lat * s * .55 + d * .15 + V((0, 0, -1)), larg * 2.6, larg * .62, .05, cote=lat.cross(V((0, 0, 1))) * .2 + lat, n=4)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .3, 2.0)), ("Poitrine", (0, .4, 3.8)), ("Tete", (0, -.6, 7.2)), ("Feux", (0, .2, 7.4))):
        m.pivot(n, p)
    for n, p in (("Hanche", (1.2, .4, 1.8)), ("Genou", (1.4, .2, 1.1)), ("Pied", (1.5, -.2, .5)), ("Epaule", (2.1, .2, 6.3)), ("Coude", (3.55, -.1, 4.0)), ("Poing", (3.85, -1.5, 1.45))):
        m.pivot2(n, p)

    # jambes noyées dans la mare
    with m.miroir():
        for art, a, b in (("HancheG", (1.2, .4, 1.8), (1.4, .2, 1.1)), ("GenouG", (1.4, .2, 1.1), (1.5, -.2, .6)), ("PiedG", (1.5, -.1, .6), (1.6, -.8, .4))):
            with m.art(art):
                L(m, [(a, .55, .55), (b, .5, .4)], "tourbe", n=8)

    # mare de tourbe et racines
    with m.art("Bassin"):
        revolution(m, ["tourbe", "tourbe", "mousse", "vase"], [(3.55, .0), (3.45, .45), (2.95, .75), (2.3, .62), (0, .7)], n=16, centre=(0, 0, 0))
        for k in range(15):
            a = k / 15 * math.tau + .1
            o = V((math.cos(a), math.sin(a), 0))
            m.bloc("tourbe" if k % 3 else "mousse", o * (2.9 + .25 * (k % 2)) + V((0, 0, .6)), (.55, .55, .42 + .15 * (k % 3)), n=6, bruit=.12)
        for k in range(10):
            a = k / 10 * math.tau + .25
            o = V((math.cos(a), math.sin(a), 0))
            t = V((-o.y, o.x, 0))
            tube(m, "bois", [o * 1.6 + V((0, 0, .9)), o * 2.5 + t * .35 + V((0, 0, 1.35 - .3 * (k % 2))), o * 3.35 + V((0, 0, .5)), o * 3.8 - t * .25 + V((0, 0, .12))], [.3, .23, .15, .03], n=4)
        for x, y, r in ((-1.9, -2.0, .2), (1.5, -2.35, .26), (.4, -2.7, .14), (2.4, -.8, .16), (-2.5, -.3, .22), (-.9, -2.6, .12)):
            m.bloc("lueur", (x, y, .72), (r, r, r * .7), n=7)
        # hanches de tourbe qui sortent de l'eau
        L(m, [((0, .3, .5), 2.3, 1.9), ((0, .35, 1.6), 1.8, 1.45), ((0, .4, 2.6), 1.45, 1.15)], "tourbe", n=10, cote=(1, 0, 0), debut="plat")
        for k in range(14):
            a = k / 14 * math.tau
            o = V((math.cos(a), math.sin(a), 0))
            meche(m, "mousse" if k % 2 else "feuille", (o.x * 1.6, .35 + o.y * 1.3, 2.1), (o.x * .35, o.y * .35, -1), 1.0 + .3 * (k % 2), .3, .1, cote=(-o.y, o.x, 0), n=4)

    # torse : tourbe en strates, côtes de bois, ventre-chaudron
    with m.art("Poitrine"):
        L(m, courbe([((0, .4, 2.3), 1.45, 1.15), ((0, .35, 3.6), 1.75, 1.35), ((0, .4, 5.0), 1.85, 1.35), ((0, .35, 6.1), 2.25, 1.45), ((0, .2, 6.85), 1.5, 1.05), ((0, -.2, 7.2), .6, .55)], k=2),
          lambda f: "mousse" if int(f.i) % 3 == 0 else "tourbe", n=12, cote=(1, 0, 0), bruit=.05)
        c = V((0, -1.15, 3.85))
        ov = [(math.cos(k / 16 * math.tau), math.sin(k / 16 * math.tau)) for k in range(16)]
        bord = [c + V((x * 1.3, -.5 + abs(x) * .28, z * 1.1)) for x, z in ov]
        m.plaque("sombre", [c + V((x * 1.25, -.35, z * 1.05)) for x, z in ov], .1, normale=(0, -1, 0))
        m.plaque("lueur", [c + V((x * 1.08, -.45, min(z, .25 + .14 * math.sin(x * 7)) * .92)) for x, z in ov], .12, normale=(0, -1, 0))
        for i in range(16):
            a, b = bord[i], bord[(i + 1) % 16]
            tube(m, "bois", [a, b], .24, n=5)
            d = (c - a)
            d.y = 0
            m.corne("os", [a + V((0, -.18, 0)), a + d.normalized() * (.55 if i % 2 else .36) + V((0, -.22, 0))], .14, n=4)
        for x, z, r in ((-.55, -.15, .3), (.35, -.35, .36), (.6, .25, .17), (-.1, .2, .14), (-.7, -.55, .18), (.05, -.75, .2)):
            m.bloc("vase", c + V((x, -.55, z)), (r, r * .7, r), n=6)
        for x, z, ln in ((-.6, -1.05, .8), (.15, -1.12, 1.25), (.75, -.98, .65)):
            tube(m, "lueur", [c + V((x, -.55, z)), c + V((x * 1.05, -.8, z - ln * .5)), c + V((x * 1.05, -.82, z - ln))], [.12, .08, .13], n=6)
        with m.miroir():
            for k, z in enumerate((3.2, 4.25, 5.3)):
                tube(m, "bois", [(1.45, .9, z + .75), (1.95, -.1, z + .4), (1.55, -1.05, z), (1.2, -1.28, z - .12)], [.2, .22, .17, .06], n=6)
            for x, z in ((.55, 5.55), (1.15, 5.85)):
                tube(m, "bois", [(x * .2, -1.1, 5.2), (x, -1.22, z), (x + .75, -.85, z + .45)], [.17, .14, .05], n=5)
            # seins de mousse et lianes en collier
            for i, (x, y, z) in enumerate(((.45, -1.12, 5.95), (.95, -1.08, 6.2), (1.5, -.85, 6.45), (1.95, -.35, 6.75))):
                meche(m, "feuille" if i % 2 else "violet", (x, y, z), (x * .12, -.2, -1), 1.25 - i * .08, .34, .1, n=5)
            for k in range(7):
                meche(m, "mousse" if k % 2 else "feuille", (1.7 + .35 * math.sin(k), -.6 + k * .28, 6.95), (.55, -.1, -.8), 1.0, .32, .1, n=4)
        meche(m, "feuille", (0, -1.15, 5.75), (0, -.15, -1), .95, .3, .1, n=5)

    # tête : long visage de vieille reine, orbites creuses, yeux de feu vert, longue mâchoire
    with m.art("Tete"):
        L(m, [((0, -.1, 6.7), .7, .65), ((0, -.7, 7.45), .6, .6)], "tourbe", n=10)
        visage = [((0, -.95, 9.15), .65, .55), ((0, -1.0, 8.75), 1.12, .85), ((0, -1.05, 8.1), 1.02, .85), ((0, -1.15, 7.5), .72, .7), ((0, -1.3, 6.85), .55, .5), ((0, -1.4, 6.3), .34, .3)]
        L(m, courbe(visage, k=2), "peau", n=12, cote=(1, 0, 0))
        with m.miroir():
            # orbite, oeil, arcade lourde en os
            m.bloc("sombre", (.52, -1.82, 8.42), (.44, .22, .36), n=10)
            m.oeil((.52, -2.06, 8.38), (.18, -1, .05), .33, .22, incl=.34, iris="lueur", contour="sombre", pupille="sombre", reflet="os")
            tube(m, "os", [(.06, -2.05, 8.6), (.5, -2.12, 8.85), (1.0, -1.75, 8.95)], [.14, .19, .08], n=7)
            tube(m, "mousse", [(.95, -1.6, 8.1), (.7, -1.82, 7.85), (.42, -1.86, 7.6)], [.08, .09, .03], n=4)
            # longues mèches de saule de part et d'autre
            for i, (x, y) in enumerate(((1.0, -1.15), (1.08, -.75), (.95, -.35))):
                tube(m, "saule", [(x * .8, y, 9.2), (x * 1.18, y - .05, 8.4), (x * 1.22, y - .1, 7.4), (x * 1.3, y - .1, 6.6 + i * .25)], [.16, .2, .14, .02], n=5)
                meche(m, "feuille", (x * 1.2, y - .1, 7.8), (.3, -.1, -1), 1.0, .18, .07, n=4)
        tube(m, "peau", [(0, -1.95, 8.55), (0, -2.22, 8.0), (0, -2.3, 7.6), (0, -2.05, 7.45)], [.14, .2, .24, .08], n=8)
        # bouche entrouverte, dents inégales, menton long
        tube(m, "sombre", [(-.55, -1.75, 7.22), (-.28, -1.98, 7.08), (0, -2.02, 7.05), (.28, -1.98, 7.08), (.55, -1.75, 7.22)], [.06, .15, .17, .15, .06], n=7)
        for x, ln in ((-.36, .24), (-.12, .15), (.15, .26), (.38, .17)):
            m.crocs("os", [(x, -2.1, 7.18)], (0, -.1, -1), ln, .065)
        for x, ln in ((-.25, .2), (.02, .26), (.28, .16)):
            m.crocs("os", [(x, -2.08, 6.95)], (0, -.1, 1), ln, .06)
        tube(m, "violet", [(-.45, -1.85, 7.02), (0, -2.05, 6.85), (.45, -1.85, 7.02)], [.05, .1, .05], n=6)
        for x in (-.3, 0, .3):
            meche(m, "mousse", (x, -1.6 - .1 * (x == 0), 6.55), (x * .3, -.2, -1), .75 - abs(x) * .6, .16, .08, n=4)
        # couronne : sept becs de héron et plumes violettes
        L(m, [((0, -.95, 9.3), .95, .8), ((0, -.92, 9.65), .9, .76)], "bois", n=14, debut="plat", fin="plat", cote=(1, 0, 0))
        for k, deg in enumerate((-90, -45, -135, 5, -185, 55, -235)):
            a = math.radians(deg)
            o = V((math.cos(a), math.sin(a), 0))
            b = V((o.x * .85, -.93 + o.y * .72, 9.5))
            h = 1.65 if k == 0 else (1.35 if k < 3 else 1.05)
            tube(m, "os", [b, b + o * .35 + V((0, 0, h * .5)), b + o * .55 + V((0, 0, h))], [.24, .16, .07], n=6)
            m.corne("os", [b + o * .55 + V((0, 0, h)), b + o * .9 + V((0, 0, h + .35)), b + o * 1.25 + V((0, 0, h + .3))], .1, n=5)
            m.bloc("sombre", b + o * .52 + V((0, 0, h * .9)), (.09, .09, .09), n=5)
            for s in (-1, 1):
                t = V((-o.y, o.x, 0)) * s
                plume(m, "violet", b + t * .2, t * .45 + o * .3 + V((0, 0, 1)), h * .72, .17, .05, cote=t)
        m.bloc("lueur", (0, -1.75, 9.45), (.19, .12, .24), n=8)

    # saule dorsal : souche, branches et rideaux de feuilles
    with m.art("Poitrine"):
        tube(m, "bois", [(0, 1.2, 4.6), (0, 1.9, 6.3), (0, 1.85, 8.0), (0, 1.6, 8.9)], [.75, .6, .42, .28], n=10)
        for k, deg in enumerate((10, 40, 70, 105, 140, 170, 25, 55, 90, 125, 155, 80)):
            a = math.radians(deg)
            o = V((math.cos(a), math.sin(a) * .8, 0))
            haut = k >= 6
            bout = V((0, 1.5, 8.0 if not haut else 9.0)) + o * (1.9 if not haut else 1.15)
            tube(m, "bois", [(0, 1.75, 7.2 if not haut else 8.2), V((0, 1.75, 8.1 if not haut else 9.2)) + o * .9, bout], [.3, .2, .1], n=4)
            rideau(m, bout, o, 4, 3.4 if not haut else 2.3, .24, "saule", k)
            m.bloc("saule" if k % 2 else "mousse", bout, (.6, .6, .38), n=6, bruit=.18)

    # bras démesurés, mains-racines
    for s, cote in ((1, "G"), (-1, "D")):
        e, k, p = V((2.05 * s, .2, 6.35)), V((3.55 * s, -.1, 4.0)), V((3.85 * s, -1.6, 1.4))
        with m.art("Epaule" + cote):
            L(m, [(e + V((-.45 * s, .05, .15)), .75, .75), (e, .92, .92), (e.lerp(k, .5), .6, .6), (k, .55, .55)], "mousse", n=11)
            m.bloc("tourbe", e + V((.1 * s, .1, .45)), (.95, .9, .65), n=10, bruit=.12)
            tube(m, "bois", [e + V((0, -.75, .1)), e.lerp(k, .45) + V((.35 * s, -.55, 0)), k + V((.2 * s, -.45, .1))], [.17, .14, .09], n=4)
            for i in range(5):
                meche(m, "saule" if i % 2 else "feuille", e + V((s * (.1 + .2 * i), -.35 + .15 * i, .6 - .25 * i)), (s * .6, .1, -.8), 1.15, .28, .09, n=4)
        with m.art("Coude" + cote):
            m.bloc("bois", k, (.72, .72, .72), n=10, bruit=.15)
            m.corne("bois", [k + V((.45 * s, .25, .1)), k + V((1.0 * s, .55, .5))], .22, n=5)
            L(m, [(k, .52, .52), (k.lerp(p, .45), .5, .5), (p, .78, .7)], "tourbe", n=11)
            for i, dx in enumerate((-.4, .15, .5)):
                tube(m, "bois", [k + V((dx * s, -.35, 0)), k.lerp(p, .5) + V((dx * s * 1.3, -.4, .1 * i)), p + V((dx * s * 1.4, -.2, .35))], [.16, .14, .09], n=4)
            meche(m, "feuille", k.lerp(p, .2) + V((.45 * s, 0, 0)), (s * .25, .2, -1), 1.1, .24, .08, n=4)
        with m.art("Poing" + cote):
            L(m, [(p + V((0, .1, .2)), .72, .6), (p + V((0, -.45, -.2)), .95, .55), (p + V((0, -.8, -.45)), .8, .38)], "mousse", n=11, cote=(1, 0, 0))
            for i, dx in enumerate((-.7, -.23, .25, .72)):
                a = p + V((dx * s, -.85, -.35))
                pts = [a, a + V((dx * s * .4, -.6, .05)), a + V((dx * s * .65, -1.05, -.4)), a + V((dx * s * .75, -1.2, -.85))]
                tube(m, "bois", pts, [.25, .2, .14, .03], n=6)
                m.bloc("bois", pts[1], (.23, .23, .23), n=6)
            tube(m, "bois", [p + V((-.7 * s, -.2, -.2)), p + V((-1.2 * s, -.75, -.45)), p + V((-1.15 * s, -1.25, -.95))], [.28, .18, .03], n=6)

    # six feux follets
    with m.art("Feux"):
        for k in range(6):
            a = k / 6 * math.tau + .35
            p = V((math.cos(a) * 3.7, -.2 + math.sin(a) * 2.6, 7.7 + .7 * (k % 2)))
            m.bloc("lueur", p, (.2, .2, .23), n=8)
            tube(m, "lueur", [p + V((0, 0, .15)), p + V((.08, .05, .42)), p + V((-.03, .1, .66))], [.14, .07, .01], n=6)


THEME = "poison"
COULEURS_EFFET = ((180, 255, 60), (71, 97, 60))
JEU = {"m1": "coup_poing", "allure": "lourd", "cone": {"variante": "jet", "effet": "poison"}, "charge": {"variante": "ruee"}}
