"""Valkyre des glaciers (fiche 104) : armure polaire, casque à ailerons, tresses blanches, hache de glace, bouclier rond, ailes de plaques."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "guerriere_des_glaciers", "Bipede", 6, 5100, "rare"
ARTICULATIONS_EN_PLUS = {"AileG": "Poitrine", "AileD": "Poitrine"}
MATIERES = {
    "marine": {"hex": "#2F4A6B", "matiere": "metal"},
    "acier": {"hex": "#5E86B0", "matiere": "metal"},
    "givre": {"hex": "#CFE6F5", "matiere": "poil"},
    "glace": {"hex": "#CFE6F5", "matiere": "cristal"},
    "lame": {"hex": "#8FCBE8", "matiere": "cristal"},
    "peau": {"hex": "#E8C9A8", "matiere": "peau"},
    "or": {"hex": "#D8B25A", "matiere": "metal"},
    "neon": {"hex": "#7FF0FF", "matiere": "lueur"},
    "sombre": {"hex": "#22304A", "matiere": "cuir"},
    "levre": {"hex": "#B8606A", "matiere": "peau"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def tresse(m, pts, r):
    """Tresse : un seul volume étranglé à intervalles réguliers."""
    pts = [V(p) for p in pts]
    sec = []
    for a, b in zip(pts, pts[1:]):
        n = max(1, round((b - a).length / (r * 2.8)))
        for i in range(n):
            sec += [(a.lerp(b, i / n), r * .6, r * .6), (a.lerp(b, (i + .5) / n), r * 1.1, r * 1.1)]
    sec.append((pts[-1], r * .5, r * .5))
    m.loft(sec, "givre", n=5)
    tube(m, "or", [pts[-1] + V((0, 0, r * .3)), pts[-1] - V((0, 0, r * .4))], r * .75, n=4)
    meche(m, "givre", pts[-1] - V((0, 0, r * .3)), (0, 0, -1), r * 2.6, r * .8, r * .5, n=4)


def lame(m, role, base, bout, l, ep=.09):
    """Plaque de glace taillée en losange long, de `base` à `bout`, dans le plan de face."""
    b, t = V(base), V(bout)
    d = t - b
    c = V((-d.z, 0, d.x)).normalized()
    m.loft([(b, l * .3, ep * .6), (b + d * .55, l, ep), (t, 0, 0)], role, n=4, debut="plat", fin="pointe", cote=c)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 2.35)), ("Poitrine", (0, 0, 3.15)), ("Cou", (0, -.02, 4.2)), ("Tete", (0, -.05, 4.5))):
        m.pivot(n, p)
    with m.art("Bassin"):
        m.loft([((0, 0, 2.15), .5, .36), ((0, 0, 2.55), .55, .4), ((0, 0, 2.95), .4, .3)], "marine", n=10, cote=(1, 0, 0))
        tube(m, "or", [(math.sin(t / 10 * math.tau) * .57, -math.cos(t / 10 * math.tau) * .43, 2.66) for t in range(11)], .09, n=4, cote=(0, 0, 1), debut="rien", fin="rien")
        m.bloc("neon", (0, -.5, 2.66), (.13, .08, .15), n=4)
        # jupe de lamelles en deux rangs
        for rang, (z, L_, rx, ry, role, nb) in enumerate(((2.6, .75, .6, .46, "acier", 10), (2.55, .48, .68, .54, "marine", 10))):
            for k in range(nb):
                t = (k + .5 * rang) / nb * math.tau
                o = V((math.sin(t) * rx, -math.cos(t) * ry, z))
                d = V((math.sin(t) * .35, -math.cos(t) * .35, -1))
                meche(m, role, o, d, L_ + .3, .17, .06, cote=(math.cos(t), math.sin(t), 0), n=4)
    with m.art("Poitrine"):
        L(m, courbe([((0, 0, 2.85), .4, .3), ((0, -.02, 3.45), .65, .45), ((0, -.02, 3.95), .72, .46), ((0, 0, 4.3), .35, .3)], k=2), "acier", n=9, cote=(1, 0, 0))
        with m.miroir():
            m.bloc("acier", (.27, -.38, 3.72), (.3, .2, .27), n=6)
            tube(m, "or", [(.05, -.53, 3.45), (.32, -.56, 3.5), (.58, -.38, 3.72)], .045, n=3)
        tube(m, "or", [(0, -.56, 3.95), (0, -.55, 3.45), (0, -.36, 2.95)], .05, n=3)
        m.plaque("or", [(0, -.64, 4.04), (.19, -.62, 3.84), (0, -.64, 3.62), (-.19, -.62, 3.84)], .07)
        m.bloc("neon", (0, -.66, 3.84), (.09, .06, .12), n=4)
        # col de fourrure
        for k in range(10):
            t = k / 10 * math.tau
            o = V((math.sin(t) * .46, -math.cos(t) * .36, 4.22))
            meche(m, "givre", o, (math.sin(t), -math.cos(t), -.55), .48, .26, .11, n=4)
        # attaches d'ailes dans le dos
        with m.miroir():
            boite(m, "marine", (.35, .5, 3.75), (.45, .22, .7))
            m.bloc("or", (.42, .62, 3.85), (.16, .1, .16), n=5)
    with m.art("Cou"):
        m.loft([((0, 0, 4.1), .17, .17), ((0, -.04, 4.55), .16, .16)], "peau", n=8)

    with m.art("Tete"):
        L(m, courbe([((0, -.05, 4.42), .2, .2), ((0, -.1, 4.68), .42, .4), ((0, -.08, 5.0), .52, .5), ((0, -.04, 5.35), .42, .42), ((0, 0, 5.55), .15, .15)], k=2),
          "peau", n=10, cote=(1, 0, 0))
        with m.miroir():
            m.oeil((.2, -.56, 4.96), (.2, -.97, 0), .13, .105, incl=.12, iris="neon", contour="sombre", pupille="marine", reflet="reflet")
            tube(m, "sombre", [(.07, -.6, 5.1), (.22, -.62, 5.16), (.4, -.52, 5.14)], [.025, .035, .02], n=4)
        m.plaque("peau", [(-.06, -.55, 4.82), (0, -.68, 4.8), (.06, -.55, 4.82), (0, -.55, 4.96)], .05)
        tube(m, "levre", [(-.13, -.51, 4.66), (0, -.545, 4.65), (.13, -.51, 4.66)], [.025, .042, .025], n=5)
        # casque : calotte, bandeau, nasal court, cimier, ailerons
        revolution(m, "marine", [(.62, 0), (.6, .22), (.47, .46), (.22, .62), (0, .68)], n=10, centre=(0, .01, 5.14))
        tube(m, "or", [(math.sin(t / 10 * math.tau) * .63, .01 - math.cos(t / 10 * math.tau) * .63, 5.19) for t in range(11)], .07, n=3, cote=(0, 0, 1), debut="rien", fin="rien")
        m.plaque("or", [(-.14, -.66, 5.22), (0, -.69, 5.05), (.14, -.66, 5.22), (0, -.65, 5.48)], .07)
        m.bloc("neon", (0, -.7, 5.25), (.065, .05, .09), n=4)
        tube(m, "or", [(0, -.55, 5.45), (0, -.2, 5.8), (0, .25, 5.76), (0, .58, 5.4)], [.05, .07, .07, .04], n=4, cote=(1, 0, 0))
        with m.miroir():
            tube(m, "marine", [(.55, -.12, 5.15), (.54, -.3, 4.82), (.42, -.42, 4.62)], [.14, .12, .05], n=6)
            m.bloc("or", (.64, -.05, 5.2), (.1, .17, .17), n=5)
            for bout, role, l in (((1.3, .25, 6.0), "givre", .17), ((1.35, .4, 5.66), "glace", .15), ((1.22, .5, 5.36), "givre", .12)):
                lame(m, role, (.6, .02, 5.22), bout, l, .07)
            tresse(m, [(.46, -.3, 4.85), (.55, -.45, 4.35), (.46, -.62, 3.85), (.42, -.66, 3.45)], .14)
        tresse(m, [(0, .42, 4.9), (0, .68, 4.3), (0, .72, 3.6), (0, .74, 3.0)], .2)

    # ailes : cinq plaques de glace par côté, en éventail
    with m.miroir():
        m.pivot2("Aile", (.5, .65, 3.85))
        with m.art("AileG"):
            for i, (bx, bz, tx, tz, l) in enumerate(((.65, 4.25, 2.35, 6.0, .27), (.95, 4.05, 3.15, 5.25, .29), (1.0, 3.8, 3.3, 4.25, .29),
                                                     (.95, 3.55, 2.9, 3.25, .25), (.75, 3.35, 2.15, 2.4, .21))):
                y = .68 + i * .03
                lame(m, "glace" if i % 2 == 0 else "lame", (bx, y, bz), (tx, y + .12, tz), l)
                b, t = V((bx, y - .1, bz)), V((tx, y + .02, tz))
                tube(m, "neon", [b.lerp(t, .15), b.lerp(t, .72)], [.045, .02], n=3)
                tube(m, "or", [(.45, .62, 3.85), (bx, y, bz)], .06, n=3)

    for c, s in (("G", 1), ("D", -1)):
        epaule, coude = (.82 * s, 0, 3.95), (1.12 * s, -.02, 3.25)
        poignet = (1.3 * s, -.55, 2.9)
        bras(m, c, epaule, coude, poignet, (.24, .2, .18), ("peau", "acier"))
        with m.art("Epaule" + c):
            boite(m, "marine", (.9 * s, 0, 4.12), (.62, .72, .24), haut=(.5 * s, 0, 1))
            boite(m, "acier", (.96 * s, 0, 4.28), (.5, .6, .22), haut=(.5 * s, 0, 1), biseau=.25)
            tube(m, "or", [(1.2 * s, -.36, 3.98), (1.22 * s, 0, 3.96), (1.2 * s, .36, 3.98)], .06, n=3)
            for y in (-.22, .08, .34):
                meche(m, "givre", (.95 * s, y, 4.05), (.7 * s, y * .5, -1), .45, .17, .09, n=4)
        with m.art("Coude" + c):
            k, p = V(coude), V(poignet)
            for q, r in ((.28, .25), (.9, .23)):
                d = (p - k).normalized()
                m.loft([(k.lerp(p, q) - d * .07, r, r), (k.lerp(p, q) + d * .07, r, r)], "or", n=6, debut="plat", fin="plat")
        with m.art("Main" + c):
            poing(m, "marine", (1.32 * s, -.7, 2.85), (0, -.1, 1), (0, -1, -.2), .23)

    # hache : manche long, grande lame de glacier (main droite)
    with m.art("MainD"):
        x, y = -1.32, -.72
        tube(m, "marine", [(x, y + .12, 1.35), (x, y, 2.85), (x, y - .15, 4.75)], .09, n=5)
        for z, yy in ((1.4, y + .11), (2.45, y + .03), (3.3, y - .03)):
            tube(m, "or", [(x, yy, z - .08), (x, yy - .006, z + .08)], .125, n=5)
        boite(m, "or", (x, y - .13, 4.4), (.3, .36, .75))
        P = lambda dy, z: (x, y - .13 + dy, z)
        m.plaque("lame", [P(-.1, 4.72), P(-.75, 5.2), P(-.62, 4.4), P(-.1, 4.1)], .14)
        m.plaque("lame", [P(-.62, 4.4), P(-.75, 5.2), P(-1.1, 4.7), P(-1.05, 4.0), P(-.72, 3.55)], .12)
        tube(m, "neon", [P(-.75, 5.2), P(-1.1, 4.7), P(-1.05, 4.0), P(-.72, 3.55)], .06, n=4, cote=(1, 0, 0))
        m.plaque("glace", [P(.1, 4.65), P(.7, 4.45), P(.1, 4.15)], .12)
        lame(m, "glace", P(0, 4.7), P(0, 5.45), .2, .12)

    # bouclier rond à rosace de givre (main gauche)
    with m.art("MainG"):
        axe, c = V((.15, -1, 0)).normalized(), V((1.45, -1.02, 2.9))
        revolution(m, ["marine", "or", "or", "acier", "marine"], [(0, -.08), (.88, -.02), (.98, .06), (.82, .15), (.3, .24), (0, .26)], n=12, axe=axe, centre=c)
        u = axe.orthogonal().normalized()
        u = V((0, 0, 1))
        v = axe.cross(u).normalized()
        o = c + axe * .26
        for k in range(6):
            a = k / 6 * math.tau
            d, t = u * math.cos(a) + v * math.sin(a), v * math.cos(a) - u * math.sin(a)
            tube(m, "glace", [o, o + d * .68 - axe * .05], [.075, .035], n=3)
            for q in (.42,):
                for sg in (-1, 1):
                    tube(m, "glace", [o + d * q - axe * .02, o + d * (q + .14) + t * sg * .13 - axe * .03], [.04, .02], n=3)
        m.bloc("neon", o + axe * .03, (.16, .1, .16), n=5)

    for c, s in (("G", 1), ("D", -1)):
        jambe(m, c, (.34 * s, 0, 2.3), (.42 * s, -.06, 1.35), (.46 * s, .02, .38), (.27, .2, .17), ("sombre", "marine", "marine"), (.24, .72, .42))
        with m.art("Genou" + c):
            m.plaque("or", [(.42 * s - .14, -.3, 1.4), (.42 * s, -.32, 1.17), (.42 * s + .14, -.3, 1.4), (.42 * s, -.29, 1.6)], .09)
            L(m, [((.45 * s, -.01, .45), .25, .25), ((.44 * s, -.02, .9), .28, .28)], "acier", n=10, debut="rien", fin="plat")
            for k in range(7):
                t = k / 7 * math.tau
                meche(m, "givre", (.44 * s + math.sin(t) * .24, -math.cos(t) * .24, 1.02), (math.sin(t) * .5, -math.cos(t) * .5, -1), .36, .18, .09, n=4)
    m.fermer()


THEME = "glace"
JEU = {"m1": "lame", "allure": "standard", "cone": {"variante": "balayage", "effet": "gel"}, "charge": {"variante": "plongeon"}}
