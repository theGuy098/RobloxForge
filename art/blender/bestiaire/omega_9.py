"""Omega-9 (fiche 37, boss) : méca blanc trapu, visière rouge en V, noyau cyan cerclé, canon dorsal sur l'épaule droite, six drones-lames."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "omega_9", "Bipede", 15, 14000, "boss"
ARTICULATIONS_EN_PLUS = {"Noyau": "Poitrine", "LamesG": "Poitrine", "LamesD": "Poitrine"}
MATIERES = {
    "blanc": {"hex": "#EEF1F6", "matiere": "metal"},
    "sombre": {"hex": "#2A2F3D", "matiere": "metal"},
    "gris": {"hex": "#6B7385", "matiere": "metal"},
    "jaune": {"hex": "#FFB800", "matiere": "metal"},
    "rouge": {"hex": "#FF3B30", "matiere": "lueur"},
    "cyan": {"hex": "#00D5FF", "matiere": "lueur"},
}


def vol(m, role, pts, n=8, e=.55, debut="plat", fin="plat", cote=(1, 0, 0)):
    """Volume d'armure à section carrée aux angles coupés."""
    m.loft(pts, role, n=n, phase=.5, exposant=e, debut=debut, fin=fin, cote=cote)


def rivet(m, c, n, r=.13, role="gris"):
    c, n = V(c), V(n).normalized()
    m.loft([(c - n * .06, r, r), (c + n * .07, r * .75, r * .75)], role, n=5, debut="rien", fin="plat")


def anneau(m, role, c, R, r, axe=(0, -1, 0), nb=20, ry=None, n=4):
    a = V(axe).normalized()
    u = a.orthogonal().normalized()
    w = a.cross(u)
    nb = max(8, int(nb * .75))
    tube(m, role, [V(c) + u * math.cos(k / nb * math.tau) * R + w * math.sin(k / nb * math.tau) * (ry or R) for k in range(nb + 1)], r, n=n, cote=a)


def pan(m, role, pts, ep, vers=(0, -1, 0)):
    m.plaque(role, pts, ep, normale=vers)


def jambes(m):
    with m.miroir():
        with m.art("HancheG"):
            m.bloc("sombre", (1.25, 0, 5.75), (.75, .75, .75), n=10)
            vol(m, "sombre", [((1.3, 0, 5.8), .55, .55), ((1.75, 0, 3.7), .5, .5)])
            vol(m, "blanc", [((1.45, -.05, 5.35), .72, .82), ((1.62, -.1, 4.7), .98, 1.05), ((1.8, -.05, 3.75), .72, .82)], n=10)
            boite(m, "gris", (2.55, -.05, 4.6), (.35, 1.0, 1.1))
            boite(m, "blanc", (1.62, -1.12, 4.55), (.95, .28, 1.0))
            for dz in (-.15, .22):
                boite(m, "sombre", (2.74, -.05, 4.6 + dz), (.1, .7, .13))
        with m.art("GenouG"):
            m.loft([((1.2, .0, 3.45), .5, .5), ((2.4, .0, 3.45), .5, .5)], "gris", n=10, debut="plat", fin="plat", cote=(0, 1, 0))
            rivet(m, (2.42, 0, 3.45), (1, 0, 0), .3, "sombre")
            vol(m, "blanc", [((1.82, -.1, 3.2), .78, .85), ((1.95, -.1, 2.4), 1.12, 1.25), ((2.05, 0, 1.3), .98, 1.1), ((2.05, 0, .95), .8, .9)], n=10)
            pan(m, "blanc", [(1.82, -1.25, 4.05), (2.45, -1.3, 3.55), (2.2, -1.45, 2.8), (1.45, -1.45, 2.8), (1.2, -1.3, 3.55)], .4)
            pan(m, "gris", [(1.82, -1.5, 3.72), (2.12, -1.52, 3.45), (1.82, -1.55, 3.0), (1.52, -1.52, 3.45)], .12)
            boite(m, "gris", (2.0, -1.28, 1.95), (.8, .24, 1.05))
            for dz in (-.2, .2):
                boite(m, "sombre", (2.0, -1.43, 1.95 + dz), (.56, .1, .12))
            # propulseur du mollet
            m.loft([((2.1, .95, 2.9), .42, .42), ((2.15, 1.35, 2.2), .6, .6), ((2.2, 1.55, 1.4), .52, .52)], "gris", n=10, debut="rond", fin="plat")
            anneau(m, "sombre", (2.2, 1.57, 1.33), .46, .14, axe=(0, .25, -1), nb=14)
            m.loft([((2.2, 1.57, 1.35), .34, .34), ((2.22, 1.66, 1.05), .1, .1)], "cyan", n=8, debut="rien", fin="pointe")
            boite(m, "blanc", (3.05, .05, 2.0), (.3, 1.1, 1.3))
            for y, z in ((-.4, 2.5), (.45, 1.5)):
                rivet(m, (3.2, y, z), (1, 0, 0))
        with m.art("PiedG"):
            m.loft([((2.05, 0, 1.2), .5, .5), ((2.05, 0, .65), .62, .62)], "sombre", n=10, debut="plat", fin="plat")
            vol(m, "blanc", [((2.1, .95, .48), .8, .48), ((2.1, .1, .62), 1.02, .62), ((2.15, -1.05, .5), 1.12, .5), ((2.18, -1.95, .34), .88, .34)], n=10)
            boite(m, "sombre", (2.12, -.45, .11), (2.35, 2.9, .22))
            boite(m, "gris", (2.15, -1.9, .42), (1.2, .5, .42))
            boite(m, "blanc", (2.05, -.75, 1.14), (1.15, .75, .28), haut=(0, -.45, 1), avant=(0, -1, -.45))
            boite(m, "gris", (2.1, 1.5, .45), (1.0, .5, .5))
            for x in (1.45, 2.75):
                rivet(m, (x, -1.95, .66), (0, -.3, 1))


def bassin(m):
    with m.art("Bassin"):
        vol(m, "sombre", [((0, .05, 5.35), .95, .7), ((0, .05, 6.0), 1.35, .9), ((0, .05, 6.6), 1.05, .75)], n=10, e=.7)
        pan(m, "blanc", [(-.75, -1.02, 6.35), (.75, -1.02, 6.35), (.55, -1.2, 5.25), (0, -1.25, 4.75), (-.55, -1.2, 5.25)], .42)
        boite(m, "jaune", (0, -1.42, 5.85), (.55, .14, .3))
        boite(m, "gris", (0, -1.42, 5.35), (.3, .14, .4))
        boite(m, "blanc", (0, .95, 5.85), (1.7, .4, 1.0))
        with m.miroir():
            boite(m, "blanc", (1.55, -.55, 6.05), (.95, .55, .95), haut=(.25, 0, 1))
            boite(m, "gris", (1.6, -.86, 6.0), (.55, .14, .55), haut=(.25, 0, 1))
            boite(m, "blanc", (1.95, .3, 5.95), (.5, 1.1, 1.15), haut=(.35, 0, 1))
            rivet(m, (1.55, -.96, 6.02), (0, -1, 0))


def torse(m):
    with m.art("Poitrine"):
        # ventre à soufflets
        for k, z in enumerate((6.62, 6.95, 7.28)):
            vol(m, "gris" if k % 2 == 0 else "sombre", [((0, .05, z), .98 + .08 * k, .78), ((0, .05, z + .34), 1.02 + .08 * k, .82)], n=12, e=.75)
        # caisson pectoral et plaques superposées
        vol(m, "sombre", [((0, .1, 7.5), 1.45, 1.05), ((0, .1, 8.4), 2.15, 1.35), ((0, .1, 9.7), 2.35, 1.4), ((0, .1, 10.35), 1.7, 1.1)], n=12, e=.6)
        vol(m, "blanc", [((0, .65, 8.0), 1.9, 1.05), ((0, .65, 9.9), 2.45, 1.15), ((0, .65, 10.5), 1.8, .9)], n=12, e=.55)
        with m.miroir():
            pan(m, "blanc", [(.28, -1.45, 10.35), (1.95, -1.35, 10.25), (2.45, -1.25, 9.2), (1.55, -1.6, 8.35), (1.0, -1.65, 9.35), (.3, -1.6, 9.8)], .5)
            pan(m, "blanc", [(.4, -1.45, 7.55), (1.0, -1.55, 8.0), (1.95, -1.4, 8.25), (1.5, -1.3, 7.25), (.55, -1.3, 7.0)], .36)
            pan(m, "gris", [(1.45, -1.9, 9.95), (2.0, -1.75, 9.8), (2.15, -1.7, 9.35), (1.6, -1.95, 9.05)], .14)
            for dz in (0, .36):
                boite(m, "sombre", (1.78, -2.02, 9.3 + dz), (.45, .1, .11), haut=(-.15, 0, 1))
            for p in ((.6, -1.88, 10.05), (1.45, -1.88, 8.8)):
                rivet(m, p, (0, -1, 0))
            tube(m, "gris", [(.75, -1.05, 7.55), (1.15, -1.15, 7.0), (1.05, -.7, 6.45)], .16, n=8)
            boite(m, "blanc", (1.3, .1, 10.45), (1.1, 1.8, .4), haut=(.18, 0, 1))
            # réacteurs dorsaux
            m.loft([((1.15, 1.6, 9.9), .5, .5), ((1.2, 2.05, 9.0), .68, .68), ((1.2, 2.2, 8.1), .56, .56)], "gris", n=10, debut="rond", fin="plat")
            anneau(m, "sombre", (1.2, 2.21, 8.02), .5, .15, axe=(0, .15, -1), nb=14)
            m.loft([((1.2, 2.22, 8.05), .4, .4), ((1.25, 2.4, 7.2), .06, .06)], "cyan", n=8, debut="rien", fin="pointe")
        boite(m, "blanc", (0, 1.85, 9.45), (1.3, .5, 1.7))
        boite(m, "cyan", (0, 2.12, 9.55), (.55, .14, .8))
        for z in (8.25, 7.85):
            boite(m, "gris", (0, 1.55, z), (1.2, .4, .25))
        # logement du noyau
        m.loft([((0, -1.25, 8.95), 1.25, 1.25), ((0, -1.85, 8.95), 1.15, 1.15)], "blanc", n=16, debut="rien", fin="plat", cote=(1, 0, 0))
        anneau(m, "gris", (0, -1.88, 8.95), 1.14, .14, nb=24)
    m.pivot("Noyau", (0, -2.0, 8.95))
    with m.art("Noyau"):
        m.loft([((0, -1.85, 8.95), .98, .98), ((0, -2.0, 8.95), .95, .95)], "sombre", n=16, debut="rien", fin="plat", cote=(1, 0, 0))
        anneau(m, "rouge", (0, -2.05, 8.95), .78, .15, nb=24)
        anneau(m, "cyan", (0, -2.1, 8.95), .46, .08, nb=18)
        m.loft([((0, -2.0, 8.95), .36, .36), ((0, -2.18, 8.95), .3, .3), ((0, -2.28, 8.95), .13, .13)], "cyan", n=12, debut="rien", fin="rond", cote=(1, 0, 0))
        for k in range(6):
            a = k / 6 * math.tau + .5
            boite(m, "gris", (math.cos(a) * .78, -2.2, 8.95 + math.sin(a) * .78), (.2, .14, .2), haut=(math.cos(a), 0, math.sin(a)))


def tete(m):
    with m.art("Cou"):
        m.loft([((0, 0, 10.25), .75, .7), ((0, 0, 10.65), .62, .58)], "sombre", n=12, debut="plat", fin="plat")
        anneau(m, "gris", (0, 0, 10.45), .72, .11, axe=(0, 0, 1), nb=16)
    with m.art("Tete"):
        # casque : calotte blanche, face sombre renfoncée, visière rouge en V, mentonnière
        vol(m, "blanc", [((0, .15, 10.75), .7, .72), ((0, .15, 11.35), 1.28, 1.12), ((0, .12, 12.25), 1.38, 1.22), ((0, .18, 12.95), 1.02, .95), ((0, .25, 13.3), .45, .45)], n=12, e=.7, fin="rond")
        pan(m, "sombre", [(-1.12, -1.12, 12.4), (0, -1.28, 12.12), (1.12, -1.12, 12.4), (1.0, -1.16, 11.55), (0, -1.3, 11.2), (-1.0, -1.16, 11.55)], .2)
        pan(m, "blanc", [(-.62, -1.38, 11.42), (0, -1.55, 11.55), (.62, -1.38, 11.42), (.36, -1.38, 10.72), (0, -1.48, 10.6), (-.36, -1.38, 10.72)], .3)
        for dz in (0, .22):
            boite(m, "sombre", (0, -1.66, 10.88 + dz), (.5, .08, .08))
        with m.miroir():
            # yeux de la visière : lames rouges inclinées, coin externe relevé
            pan(m, "rouge", [(.12, -1.45, 11.92), (1.06, -1.3, 12.34), (1.0, -1.32, 11.92), (.5, -1.44, 11.64), (.14, -1.47, 11.65)], .12)
            tube(m, "blanc", [(1.22, -1.05, 12.5), (.62, -1.38, 12.32), (.04, -1.46, 12.1)], [.15, .19, .15], n=6)
            pan(m, "blanc", [(1.3, -1.0, 11.85), (1.02, -1.35, 11.7), (.62, -1.42, 11.35), (.95, -1.15, 10.95), (1.3, -.7, 11.2)], .24)
            # oreillettes et antennes
            m.loft([((1.2, .1, 11.9), .55, .55), ((1.62, .1, 11.9), .45, .45)], "gris", n=12, debut="rien", fin="plat", cote=(0, 1, 0))
            rivet(m, (1.66, .1, 11.9), (1, 0, 0), .24, "rouge")
            pan(m, "blanc", [(1.4, -.2, 12.05), (2.0, .3, 13.55), (2.25, .65, 14.45), (1.8, .65, 13.3), (1.35, .55, 12.3)], .2, vers=(.6, -.8, 0))
            pan(m, "gris", [(1.6, -.02, 12.35), (1.92, .28, 13.2), (1.72, .36, 12.9), (1.55, .2, 12.45)], .28, vers=(.6, -.8, 0))
        pan(m, "blanc", [(-.24, -1.3, 12.35), (-.3, -1.0, 13.15), (0, -.85, 13.55), (.3, -1.0, 13.15), (.24, -1.3, 12.35), (0, -1.45, 12.1)], .28)
        boite(m, "rouge", (0, -1.36, 12.72), (.16, .12, .5), haut=(0, .3, 1), avant=(0, -1, .3))
        for y in (.3, .75):
            boite(m, "gris", (0, y, 13.3), (.7, .25, .2))


def bras_et_epaules(m):
    with m.miroir():
        e, k, p = V((3.25, .05, 9.5)), V((4.2, .1, 7.5)), V((4.65, -.35, 5.55))
        with m.art("EpauleG"):
            m.bloc("sombre", e, (.8, .8, .8), n=10)
            vol(m, "sombre", [(e, .52, .52), (k, .45, .45)], e=.7, cote=(0, 1, 0))
            vol(m, "gris", [(e.lerp(k, .4), .66, .66), (e.lerp(k, .85), .58, .58)], n=10)
            tube(m, "gris", [e.lerp(k, .1) + V((0, .65, 0)), k + V((0, .6, .1))], .17, n=8)
            # grande épaulière à chevrons jaunes
            vol(m, "blanc", [((2.75, .1, 10.35), 1.15, .9), ((3.8, .1, 10.45), 1.55, 1.3), ((4.85, .1, 10.0), 1.4, 1.15), ((5.35, .1, 9.55), .95, .85)], n=10, cote=(0, 1, 0), e=.5)
            boite(m, "gris", (3.85, .1, 9.15), (1.9, 2.2, .45), haut=(.22, 0, 1))
            pan(m, "jaune", [(3.15, -1.6, 11.3), (3.7, -1.64, 11.35), (4.5, -1.62, 10.35), (4.1, -1.58, 9.35), (3.55, -1.58, 9.4), (3.95, -1.62, 10.3)], .22)
            pan(m, "jaune", [(3.15, 1.8, 11.3), (3.7, 1.84, 11.35), (4.5, 1.82, 10.35), (4.1, 1.78, 9.35), (3.55, 1.78, 9.4), (3.95, 1.82, 10.3)], .22, vers=(0, 1, 0))
            tube(m, "gris", [(2.8, -1.25, 11.3), (4.1, -1.35, 11.85), (5.3, -1.0, 10.7)], .16, n=6)
            boite(m, "sombre", (3.6, .15, 11.85), (1.0, 1.4, .3), haut=(.1, 0, 1))
            for x, z in ((2.95, 9.75), (4.85, 10.6), (4.85, 9.55)):
                rivet(m, (x, -1.47, z), (0, -1, 0), .16)
        with m.art("CoudeG"):
            m.loft([(k + V((-.6, 0, 0)), .48, .48), (k + V((.6, 0, 0)), .48, .48)], "gris", n=10, debut="plat", fin="plat", cote=(0, 1, 0))
            vol(m, "blanc", [(k.lerp(p, .08), .66, .66), (k.lerp(p, .45), 1.0, 1.0), (k.lerp(p, .82), .9, .92), (k.lerp(p, .95), .62, .62)], n=10)
            boite(m, "gris", k.lerp(p, .48) + V((1.02, 0, 0)), (.28, .9, 1.3), haut=k - p)
            boite(m, "jaune", k.lerp(p, .48) + V((1.2, 0, 0)), (.14, .28, .95), haut=k - p)
            boite(m, "blanc", k.lerp(p, .45) + V((.1, -1.05, 0)), (.9, .25, 1.15), haut=k - p)
            anneau(m, "sombre", k.lerp(p, .9), .76, .15, axe=p - k, nb=16)
            for t in (.3, .65):
                rivet(m, k.lerp(p, t) + V((.1, -1.2, 0)), (0, -1, 0))
        with m.art("MainG"):
            m.loft([(p, .45, .45), (p + V((0, -.05, -.5)), .55, .55)], "gris", n=10, debut="plat", fin="plat")
            h = p + V((.05, -.1, -1.05))
            vol(m, "sombre", [(h + V((0, 0, .65)), .66, .72), (h, .82, .88), (h + V((0, 0, -.5)), .72, .8)], n=10, e=.6)
            boite(m, "blanc", h + V((.75, 0, .15)), (.35, 1.2, 1.0))
            for i in range(4):
                x = -.57 + i * .38
                for q, t in (((0, -.95, .12), (.33, .34, .48)), ((0, -.98, -.4), (.33, .34, .42))):
                    boite(m, "sombre", h + V((x, q[1], q[2])), t)
                boite(m, "gris", h + V((x, -.82, -.75)), (.33, .55, .28))
            tube(m, "sombre", [h + V((-.7, -.1, .2)), h + V((-.85, -.75, -.15)), h + V((-.55, -1.0, -.45))], [.3, .26, .2], n=7)


def canon(m):
    """Canon Omega replié sur le dos, à droite, la bouche cyan pointée vers l'avant et le haut."""
    with m.art("Poitrine"):
        a, b = V((-2.2, 2.7, 10.7)), V((-4.3, -2.2, 14.3))
        d = (b - a).normalized()
        P = lambda t: a.lerp(b, t)
        tube(m, "gris", [(-1.0, 1.4, 9.6), (-1.9, 2.1, 10.5), P(.2)], .42, n=8)
        vol(m, "sombre", [(P(-.05), .6, .66), (P(.05), .85, .95), (P(.42), .85, .95), (P(.48), .62, .7)], n=10)
        vol(m, "gris", [(P(.45), .55, .6), (P(.82), .52, .56)], n=10)
        vol(m, "sombre", [(P(.8), .76, .8), (P(1.0), .76, .8)], n=12, e=.7)
        u = d.orthogonal().normalized()
        if u.z < 0:
            u = -u
        s = d.cross(u)
        up = V((0, 0, 1)) - d * d.z
        up.normalize()
        s = d.cross(up)
        for k, role in ((1, "blanc"), (-1, "blanc")):
            boite(m, role, P(.24) + s * k * .9, (.2, 1.8, 1.1), haut=up, avant=d)
            boite(m, "cyan", P(.64) + s * k * .56, (.1, 1.7, .2), haut=up, avant=d)
        boite(m, "blanc", P(.3) + up * 1.0, (1.1, 2.6, .35), haut=up, avant=d)
        boite(m, "gris", P(.66) + up * .72, (.45, 2.0, .35), haut=up, avant=d)
        boite(m, "jaune", P(.1) + up * 1.2, (.7, .6, .16), haut=up, avant=d)
        for t in (.5, .62, .74):
            anneau(m, "sombre", P(t), .64, .13, axe=d, nb=14)
        anneau(m, "gris", P(1.0), .62, .16, axe=d, nb=18)
        anneau(m, "cyan", P(1.015), .38, .11, axe=d, nb=16)
        m.loft([(P(.99), .28, .28), (P(1.02), .22, .22)], "cyan", n=10, debut="rien", fin="plat")
        # nacelle cyan derrière l'épaule gauche
        tube(m, "gris", [(1.2, 1.4, 9.8), (2.0, 1.7, 11.2)], .25, n=8)
        boite(m, "sombre", (2.15, 1.75, 11.9), (1.0, .8, 1.6), haut=(.2, 0, 1))
        for z in (11.55, 11.95, 12.35):
            boite(m, "cyan", (2.16 + (z - 11.9) * .2, 1.31, z), (.62, .12, .22), haut=(.2, 0, 1))


def lames(m):
    """Six drones-lames en couronne derrière le dos : fil rouge, âme sombre, talon blanc."""
    m.pivot("LamesG", (4.5, 1.8, 9.5))
    m.pivot("LamesD", (-4.5, 1.8, 9.5))
    with m.miroir():
        with m.art("LamesG"):
            for cx, cz, ang, lg in ((4.9, 13.0, 52, 1.0), (6.9, 9.9, 8, 1.08), (6.2, 6.4, -36, 1.0)):
                a = math.radians(ang)
                d, n = V((math.cos(a), 0, math.sin(a))), V((-math.sin(a), 0, math.cos(a)))
                c = V((cx, 1.9, cz))
                Q = lambda u, w, y=0: c + d * u * lg + n * w * lg + V((0, y, 0))
                pan(m, "rouge", [Q(-1.15, .28), Q(.2, .55), Q(2.1, 0), Q(.2, -.55), Q(-1.15, -.28)], .14)
                pan(m, "sombre", [Q(-1.0, .2), Q(.15, .3), Q(1.35, 0), Q(.15, -.3), Q(-1.0, -.2)], .3)
                tube(m, "rouge", [Q(-.6, 0, -.19), Q(.7, 0, -.19)], .07, n=6)
                vol(m, "gris", [(Q(-1.75, 0), .24, .24), (Q(-1.0, 0), .36, .3)], cote=(0, 1, 0))
                boite(m, "blanc", Q(-1.2, 0, -.22), (.55, .2, .42), haut=n)
                anneau(m, "rouge", Q(-1.78, 0), .17, .07, axe=d, nb=10)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Bassin", (0, 0, 5.9))
    m.pivot("Poitrine", (0, 0, 7.0))
    m.pivot("Cou", (0, 0, 10.4))
    m.pivot("Tete", (0, 0, 10.9))
    m.pivot2("Epaule", (3.25, .05, 9.5))
    m.pivot2("Coude", (4.2, .1, 7.5))
    m.pivot2("Main", (4.65, -.35, 5.55))
    m.pivot2("Hanche", (1.25, 0, 5.75))
    m.pivot2("Genou", (1.8, 0, 3.45))
    m.pivot2("Pied", (2.05, 0, 1.0))
    jambes(m)
    bassin(m)
    torse(m)
    tete(m)
    bras_et_epaules(m)
    canon(m)
    lames(m)


THEME = "astral"
COULEURS_EFFET = ((0, 213, 255), (255, 59, 48))
JEU = {"m1": "coup_poing", "allure": "lourd", "cone": {"variante": "rayon", "effet": "brulure"}, "charge": {"variante": "ruee"}}
