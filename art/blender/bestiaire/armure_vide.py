"""Armure vide (fiche 52) : armure de chevalier sans corps, âme de flamme cyan aux jointures, heaume à visière levée et plumet rouge, épée, écu, cape déchirée."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "armure_vide", "Bipede", 8, 6000, "elite"
ARTICULATIONS_EN_PLUS = {"Cape": "Poitrine"}
MATIERES = {
    "acier": {"hex": "#7D8594", "matiere": "metal"},
    "acier_clair": {"hex": "#AEB7C6", "matiere": "metal"},
    "sombre": {"hex": "#454C5C", "matiere": "metal"},
    "or": {"hex": "#B28D42", "matiere": "metal"},
    "rouge": {"hex": "#7A2436", "matiere": "tissu"},
    "plume": {"hex": "#9C2C40", "matiere": "plume"},
    "vide": {"hex": "#20232B", "matiere": "cuir"},
    "flamme": {"hex": "#48E0FF", "matiere": "lueur"},
    "coeur": {"hex": "#D9FBFF", "matiere": "lueur"},
}
Z = V((0, 0, 1))


def langue(m, base, d, long, r):
    """Langue de flamme ondulée."""
    b, d = V(base), V(d).normalized()
    c = d.orthogonal().normalized()
    m.loft([(b, r, r), (b + d * long * .4 + c * r * .7, r * .8, r * .8), (b + d * long * .72 - c * r * .5, r * .42, r * .42), (b + d * long, 0, 0)], "flamme", n=5, debut="rond", fin="pointe", cote=c)


def ame(m, centre, r, d=(0, .2, 1), nb=4, long=.8):
    c, d = V(centre), V(d).normalized()
    m.bloc("flamme", c, (r, r, r * .9), n=7, k=2)
    for i in range(nb):
        a = i / nb * math.tau + .5
        o = V((math.cos(a), math.sin(a), 0))
        langue(m, c + o * r * .6, d + o * .6, long * (1 - .2 * (i % 2)), r * .55)


def bande(m, role, z, rx, ry, r, y=0.0, n=12):
    tube(m, role, [(math.sin(t / n * math.tau) * rx, y - math.cos(t / n * math.tau) * ry, z) for t in range(n + 1)], r, n=4, cote=(0, 0, 1), debut="rien", fin="rien")


def heaume(m):
    with m.art("Cou"):
        ame(m, (0, 0, 5.75), .38, (0, .3, 1), 5, .7)
    with m.art("Tete"):
        # calotte ronde et couvre-nuque
        L(m, courbe([((0, .38, 6.15), .72, .5), ((0, .22, 6.6), .93, .78), ((0, .08, 7.05), .9, .82), ((0, .08, 7.45), .6, .55), ((0, .08, 7.62), .15, .15)], k=2), "acier", n=12, cote=(1, 0, 0))
        # intérieur : visage de flamme
        m.bloc("vide", (0, -.45, 6.48), (.72, .42, .6), n=10)
        L(m, [((0, -.78, 5.95), .26, .1), ((0, -.83, 6.3), .52, .14), ((0, -.8, 6.55), .5, .12)], "flamme", n=8)
        for s in (-1, 1):
            m.plaque("coeur", [(.1 * s, -.98, 6.52), (.3 * s, -1.0, 6.42), (.55 * s, -.93, 6.6), (.48 * s, -.95, 6.74)], .08)
            langue(m, (.42 * s, -.82, 6.25), (.6 * s, -.2, .5), .5, .12)
            # joues et mentonnière
            m.plaque("acier", [(.55 * s, -.9, 6.62), (.92 * s, -.35, 6.75), (.88 * s, -.2, 5.95), (.5 * s, -.78, 5.85), (.56 * s, -.92, 6.2)], .14)
            tube(m, "acier_clair", [(.55 * s, -.99, 6.62), (.56 * s, -1.0, 6.2), (.48 * s, -.86, 5.85), (0, -.95, 5.8)], .075, n=4)
            revolution(m, "or", [(.2, -.05), (.17, .08), (0, .11)], n=8, axe=(s, -.15, 0), centre=(.9 * s, -.18, 6.82))
        # visière levée : bandeau et grille à fentes verticales
        L(m, [((0, -.18, 6.78), .99, .1), ((0, -.22, 6.98), 1.01, .1)], "acier_clair", n=12, debut="plat", fin="plat")
        for x, z in ((-.56, 7.25), (-.28, 7.33), (0, 7.36), (.28, 7.33), (.56, 7.25)):
            y = -1.05 + abs(x) * .35
            tube(m, "sombre", [(x, y - .02, 6.98), (x, y + .12, z), (x, y + .42, z + .2)], .07, n=4, cote=(1, 0, 0))
        m.plaque("vide", [(-.68, -.78, 6.98), (.68, -.78, 6.98), (.6, -.66, 7.36), (0, -.72, 7.48), (-.6, -.66, 7.36)], .1)
        tube(m, "acier_clair", [(-.72, -.82, 7.02), (-.6, -.8, 7.4), (0, -.86, 7.56), (.6, -.8, 7.4), (.72, -.82, 7.02)], .085, n=4, cote=(0, 1, 0))
        # cimier d'or et plumet rouge retombant
        tube(m, "or", [(0, -.6, 7.52), (0, -.1, 7.82), (0, .55, 7.62), (0, .95, 7.0)], [.09, .11, .1, .06], n=4)
        revolution(m, "or", [(.2, 0), (.16, .28), (0, .3)], n=8, centre=(0, .1, 7.68))
        for x, pts, r in ((0, [(.1, 7.9), (.0, 8.55), (.55, 8.7), (1.15, 8.3), (1.55, 7.6)], .34), (.16, [(.15, 7.9), (.4, 8.35), (1.0, 8.15), (1.25, 7.45), (1.2, 6.9)], .24),
                          (-.16, [(.1, 7.9), (-.35, 8.35), (.1, 8.68), (.7, 8.55), (.95, 8.1)], .22)):
            m.loft([(V((x * i * .6, y, z)), r * f * .65, r * f) for i, ((y, z), f) in enumerate(zip(pts, (.4, 1, .95, .7, 0)))], "plume" if x else "rouge", n=6, fin="pointe", cote=(1, 0, 0))


def torse(m):
    with m.art("Poitrine"):
        L(m, courbe([((0, 0, 3.95), .78, .58), ((0, -.04, 4.5), 1.12, .85), ((0, -.06, 5.0), 1.32, .95), ((0, 0, 5.4), 1.05, .72), ((0, 0, 5.52), .62, .52)], k=2), "acier", n=14, cote=(1, 0, 0))
        m.bloc("vide", (0, 0, 5.5), (.55, .48, .1), n=10, k=1)
        bande(m, "or", 5.5, .66, .56, .1)
        # plastron cannelé
        tube(m, "acier_clair", [(0, -.6, 3.95), (0, -.95, 4.5), (0, -1.06, 5.0), (0, -.75, 5.4)], [.06, .09, .09, .05], n=4)
        for s in (-1, 1):
            tube(m, "acier_clair", [(.3 * s, -.6, 4.0), (.55 * s, -.86, 4.55), (.82 * s, -.8, 5.05)], [.04, .06, .04], n=4)
            tube(m, "or", [(.1 * s, -.74, 5.42), (.7 * s, -.86, 5.22), (1.2 * s, -.45, 5.15)], .08, n=4)
            revolution(m, "or", [(.13, -.03), (.1, .07), (0, .09)], n=8, axe=(.2 * s, -1, .1), centre=(.62 * s, -.97, 5.02))
        bande(m, "or", 4.0, .82, .62, .09)
        # âme visible à la taille
        ame(m, (0, 0, 3.75), .5, (0, 0, -1), 4, .45)
    with m.art("Bassin"):
        L(m, [((0, 0, 2.75), .92, .68), ((0, 0, 3.15), .9, .66), ((0, 0, 3.55), .76, .56)], "sombre", n=12, debut="plat", fin="plat")
        bande(m, "acier", 3.18, .93, .69, .07)
        bande(m, "or", 3.52, .82, .62, .11)
        boite(m, "or", (0, -.66, 3.5), (.46, .2, .4), biseau=.3)
        for y, s, bas in ((-.76, -1, 1.55), (.7, 1, 1.8)):
            m.plaque("rouge", [(-.4, y, 3.4), (.4, y, 3.4), (.5, y + s * .22, 2.2), (.18, y + s * .28, bas + .3), (.06, y + s * .3, 2.0), (-.2, y + s * .3, bas), (-.48, y + s * .24, 2.1)], .1)
        for s in (-1, 1):
            m.plaque("acier", [(.5 * s, -.72, 3.45), (.98 * s, -.35, 3.45), (1.16 * s, -.45, 2.75), (.82 * s, -.85, 2.4), (.46 * s, -.82, 2.8)], .14)
            tube(m, "or", [(1.17 * s, -.52, 2.74), (.82 * s, -.93, 2.38), (.45 * s, -.9, 2.78)], .065, n=4)


def bras_jambes(m):
    for c, s in (("G", 1), ("D", -1)):
        epaule, coude, main = V((1.55 * s, 0, 5.1)), V((2.15 * s, 0, 4.15)), V((2.4 * s, -.55, 3.35))
        m.pivot("Epaule" + c, tuple(epaule))
        m.pivot("Coude" + c, tuple(coude))
        m.pivot("Main" + c, tuple(main))
        with m.art("Epaule" + c):
            # grande épaulière en deux lames ourlées d'or
            for dx, z, rx, rz, r in ((0, 5.3, .78, .62, "acier"), (.3, 4.9, .62, .4, "acier_clair")):
                x = (1.6 + dx) * s
                L(m, [((x - rx * s, 0, z), rx * .4, rz * .6), ((x, 0, z + .05), rz * 1.15, rz), ((x + rx * s, 0, z - .2), rz * .5, rz * .4)], r, n=8, cote=(0, 1, 0), exposant=.85)
                tube(m, "or", [(x + .6 * rx * s, -rz * .95, z - .28), (x + .85 * rx * s, 0, z - .4), (x + .6 * rx * s, rz * .95, z - .28)], .085, n=4, cote=(1, 0, 0))
            L(m, [(epaule + V((.15 * s, 0, -.25)), .3, .3), (coude.lerp(epaule, .3), .25, .25)], "sombre", n=8)
            ame(m, (1.75 * s, .05, 4.55), .3, (s, .3, .9), 3, 1.0)
            langue(m, (1.3 * s, .2, 5.65), (.3 * s, .4, 1), .9, .2)
        with m.art("Coude" + c):
            ame(m, coude, .3, (s, .4, .6), 3, .6)
            d = (main - coude).normalized()
            m.loft([(coude + d * .2, .34, .34), (coude.lerp(main, .7), .46, .46), (main - d * .15, .34, .34)], "acier", n=8, debut="plat", fin="plat")
            for q, r in ((.25, .42), (.85, .44)):
                m.loft([(coude.lerp(main, q) - d * .06, r, r), (coude.lerp(main, q) + d * .06, r, r)], "or", n=8, debut="plat", fin="plat")
        with m.art("Main" + c):
            poing(m, "sombre", tuple(main), (0, -1, 0), (s, 0, 0), .42)
        hanche, genou, cheville = V((.6 * s, 0, 2.9)), V((.8 * s, -.05, 1.75)), V((.95 * s, 0, .55))
        m.pivot("Hanche" + c, tuple(hanche))
        m.pivot("Genou" + c, tuple(genou))
        m.pivot("Pied" + c, tuple(cheville))
        with m.art("Hanche" + c):
            L(m, [(hanche + V((0, 0, -.05)), .36, .36), (hanche.lerp(genou, .55), .41, .41), (genou + V((0, 0, .2)), .31, .31)], "sombre", n=8)
        with m.art("Genou" + c):
            ame(m, genou, .28, (s, .5, .7), 2, .5)
            L(m, [(V((.94 * s, .02, .62)), .34, .34), (V((.89 * s, .02, 1.1)), .52, .52), (V((.82 * s, -.03, 1.62)), .38, .38)], "acier", n=10, debut="plat", fin="plat")
            m.plaque("acier_clair", [(.82 * s - .32, -.5, 1.75), (.84 * s, -.62, 1.38), (.82 * s + .32, -.5, 1.75), (.8 * s, -.52, 2.1)], .18)
            tube(m, "or", [(.82 * s - .34, -.58, 1.75), (.84 * s, -.72, 1.36), (.82 * s + .34, -.58, 1.75)], .06, n=4)
        with m.art("Pied" + c):
            L(m, [((.95 * s, .05, .68), .36, .32), ((.97 * s, -.05, .36), .5, .36), ((1.0 * s, -.6, .25), .42, .25), ((1.04 * s, -1.05, .16), .12, .1)], "sombre", n=10, exposant=.85)
            tube(m, "acier", [(.97 * s - .48, -.18, .42), (.97 * s, -.25, .75), (.97 * s + .48, -.18, .42)], .08, n=4, cote=(0, 1, 0))


def epee(m):
    with m.art("MainD"):
        p = V((-2.4, -.62, 3.35))
        d = V((-.3, -.62, -.73)).normalized()
        x = d.cross(V((0, 1, 0))).normalized()
        y = d.cross(x).normalized()
        tube(m, "rouge", [p - d * .45, p + d * .42], .14, n=8)
        m.bloc("or", p - d * .62, (.22, .22, .22), n=8)
        g = p + d * .55
        tube(m, "or", [g - x * .85 + d * .2, g - x * .4, g, g + x * .4, g + x * .85 + d * .2], [.09, .14, .2, .14, .09], n=6, cote=y)
        # lame large ébréchée, arête centrale
        largeur = ((0, .3), (.9, .34), (1.05, .22), (1.2, .33), (2.2, .31), (2.32, .21), (2.5, .29), (3.0, .26), (3.55, 0))
        m.loft([(g + d * (.1 + t), w, .09 if w else 0) for t, w in largeur], "acier_clair", n=4, debut="plat", fin="pointe", cote=x)
        tube(m, "acier", [g + d * .15 - y * .09, g + d * 2.9 - y * .09], [.07, .02], n=4)
        tube(m, "acier", [g + d * .15 + y * .09, g + d * 2.9 + y * .09], [.07, .02], n=4)


def ecu(m):
    with m.art("MainG"):
        c = V((2.6, -1.1, 3.85))
        n = V((.3, -1, .05)).normalized()
        u = Z.cross(n).normalized()
        if u.x < 0:
            u = -u
        forme = ((-1.05, 1.2), (-.4, 1.38), (0, 1.3), (.4, 1.38), (1.05, 1.2), (1.02, .2), (.65, -.85), (0, -1.55), (-.65, -.85), (-1.02, .2))
        P = lambda a, b, e=0.0: c + u * a + Z * b + n * (e - .22 * a * a)
        ctr, dos = P(0, 0, .2), P(0, 0, -.06)
        for i in range(len(forme)):
            a, b = forme[i], forme[(i + 1) % len(forme)]
            face(m, "rouge", [ctr, P(*a, .08), P(*b, .08)], n)
            face(m, "sombre", [dos, P(*a, -.08), P(*b, -.08)], -n)
            face(m, "or", [P(*a, .08), P(*b, .08), P(*b, -.08), P(*a, -.08)], P((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) - c)
        tube(m, "or", [P(a, b, .1) for a, b in forme + forme[:1]], .11, n=5, cote=n, debut="rien", fin="rien")
        # blason inventé : oiseau de flamme aux ailes dressées
        def motif(pts):
            m.plaque("or", [P(x, z, .27) for x, z in pts], .08, normale=n)
        motif([(0, .5), (.2, .05), (0, -.65), (-.2, .05)])
        motif([(0, .95), (.18, .68), (0, .45), (-.18, .68)])
        for s in (-1, 1):
            motif([(.1 * s, .12), (.6 * s, .45), (.55 * s, .2)])
            motif([(.45 * s, .25), (.82 * s, .95), (.66 * s, .28), (.5 * s, .12)])
            motif([(.12 * s, -.12), (.62 * s, -.15), (.48 * s, -.38)])
            motif([(.04 * s, -.45), (.45 * s, -.92), (.18 * s, -.85)])


def cape(m):
    with m.art("Cape"):
        rangs = [(5.45, 1.05, .68), (4.2, 1.45, 1.15), (2.8, 1.75, 1.45), (1.5, 2.0, 1.7)]
        xs = [-1, -.66, -.33, 0, .33, .66, 1]
        bas = [1.15, 1.85, 1.0, 1.65, 1.1, 1.9, 1.3]

        def P(i, j):
            z, x, y = rangs[i]
            return V((xs[j] * x, y + (.14 if j % 2 else -.06) * (i > 0) - xs[j] ** 2 * .35, bas[j] if i == 3 else z))
        for i in range(3):
            for j in range(6):
                for dy, vers in ((0, 1), (-.09, -1)):
                    o = V((0, dy, 0))
                    face(m, "rouge", [P(i, j) + o, P(i, j + 1) + o, P(i + 1, j + 1) + o], (0, vers, 0))
                    face(m, "rouge", [P(i, j) + o, P(i + 1, j + 1) + o, P(i + 1, j) + o], (0, vers, 0))
        tube(m, "rouge", [(-1.2, -.25, 5.45), (-.8, .55, 5.6), (0, .72, 5.62), (.8, .55, 5.6), (1.2, -.25, 5.45)], [.14, .2, .2, .2, .14], n=6)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, 0, 3.15))
    m.pivot("Poitrine", (0, 0, 3.8))
    m.pivot("Cou", (0, 0, 5.55))
    m.pivot("Tete", (0, 0, 6.0))
    m.pivot("Cape", (0, .65, 5.45))
    heaume(m)
    torse(m)
    bras_jambes(m)
    epee(m)
    ecu(m)
    cape(m)


THEME = "astral"
COULEURS_EFFET = ((72, 224, 255), (217, 251, 255))
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "cri", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
