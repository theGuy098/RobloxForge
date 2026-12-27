"""Basilic tourbeux (fiche 89, sans image) : grand lézard à six pattes, yeux à disques luisants, couronne de cinq cornes, crête en voile, débris de statues."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "basilic_tourbeux", "Hexapode", 5, 6400, "elite"
ARTICULATIONS_EN_PLUS = {"Queue1": "Corps", "Queue2": "Queue1"}
MATIERES = {
    "fonce": {"hex": "#46552E", "matiere": "ecaille"},
    "vert": {"hex": "#7C8F3F", "matiere": "ecaille"},
    "ventre": {"hex": "#C2B45A", "matiere": "peau"},
    "pierre": {"hex": "#8A8578", "matiere": "pierre"},
    "sang": {"hex": "#5B2A2A", "matiere": "peau"},
    "lueur": {"hex": "#E8FF3A", "matiere": "lueur"},
    "sombre": {"hex": "#20201C", "matiere": "cuir"},
    "ivoire": {"hex": "#E8E2CC", "matiere": "os"},
}


def peau(f):
    if f.h < -.3:
        return "ventre"
    return "fonce" if f.h > .4 else "vert"


def disque(m, role, c, axe, r, ep):
    revolution(m, role, [(r, 0), (r * .92, ep), (0, ep * 1.2)], n=12, axe=axe, centre=c)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Corps", (0, 0, 2.0)), ("Tete", (0, -2.0, 2.6)), ("Mandibules", (0, -2.5, 2.55)),
                 ("Queue1", (0, 2.1, 1.85)), ("Queue2", (0, 3.9, 1.0))):
        m.pivot(n, p)
    pattes = (("Av", -1.35), ("Mi", .2), ("Ar", 1.7))
    for n, y in pattes:
        m.pivot2(n + "Cuisse", (1.05, y, 1.85))
        m.pivot2(n + "Tarse", (2.05, y - .15, 1.35))
    with m.art("Corps"):
        L(m, courbe([((0, 2.3, 1.85), .65, .6), ((0, 1.3, 2.05), 1.25, .95), ((0, .1, 2.1), 1.38, 1.02), ((0, -1.1, 2.15), 1.22, .95), ((0, -1.8, 2.35), .9, .75)], k=3), peau, n=12)
        L(m, [((0, -1.5, 2.3), .95, .78), ((0, -2.3, 2.85), .78, .65)], peau, n=10)
        # plaques d'écailles sur les flancs et le dos
        with m.miroir():
            for k in range(9):
                y = -1.5 + k * .43
                for z, lg in ((2.65, .72), (2.15, .62)):
                    s = sur_peau(m, (3, y + (.2 if z < 2.4 else 0), z), (-1, 0, 0))
                    if s:
                        p, nr = s
                        m.bloc("fonce" if z > 2.4 else "vert", p, (.09, lg * .36, .2), n=6, k=2)
            for k in range(6):
                y = -1.3 + k * .6
                m.bloc("ventre", (.55, y, 1.2 + abs(y) * .08), (.5, .26, .16), n=6)
    # crête en voile : six rayons et membrane
    with m.art("Corps"):
        base = [(-1.55, 2.95), (-.85, 2.95), (-.15, 2.95), (.55, 2.9), (1.25, 2.8), (1.95, 2.45)]
        bouts = [(-1.6, 4.0), (-.75, 4.7), (.1, 5.0), (.95, 4.85), (1.75, 4.3), (2.5, 3.4)]
        for i in range(5):
            (a, b), (c, d), (e, f), (g, h) = base[i], bouts[i], bouts[i + 1], base[i + 1]
            creux = ((c + e) / 2 + 0, (d + f) / 2 - .35)
            m.plaque("sang" if i % 2 else "ventre", [(0, a, b - .2), (0, c, d), (0, creux[0], creux[1]), (0, e, f), (0, g, h - .2)], .1)
        for (a, b), (c, d) in zip(base, bouts):
            tube(m, "fonce", [(0, a, b - .35), (0, (a + c) / 2 - .05, (b + d) / 2), (0, c, d + .08)], [.15, .11, .04])
    # débris pétrifiés coincés dans la crête : main, casque, écu
    with m.art("Corps"):
        c = V((.3, .15, 3.75))
        boite(m, "pierre", c, (.36, .4, .46), haut=(.3, .2, 1))
        for k in range(4):
            tube(m, "pierre", [c + V((.05, -.18 + k * .12, .15)), c + V((.22, -.24 + k * .17, .55)), c + V((.45, -.26 + k * .18, .7))], [.09, .08, .06], n=5)
        tube(m, "pierre", [c + V((0, 0, -.5)), c], [.17, .16])
        c = V((-.38, -.8, 3.55))
        revolution(m, "pierre", [(.42, 0), (.46, .14), (.4, .42), (.22, .6), (0, .66)], n=10, axe=(-.45, -.15, 1), centre=c)
        boite(m, "sombre", c + V((-.25, -.36, .22)), (.34, .08, .1), avant=(-.45, -1, 0))
        tube(m, "pierre", [c + V((-.15, -.1, .6)), c + V((-.4, .25, .8))], [.08, .03])
        c = V((-.3, 1.15, 3.6))
        ax = V((-1, 0, .25)).normalized()
        revolution(m, "pierre", [(.55, 0), (.55, .14), (.42, .18), (0, .28)], n=7, axe=ax, centre=c)
        m.bloc("pierre", c + ax * .3, (.12, .16, .16), n=6)
    # tête large et plate, gueule entrouverte, cinq cornes
    with m.art("Tete"):
        L(m, courbe([((0, -1.95, 3.05), .72, .58, .45), ((0, -2.55, 3.2), 1.12, .72, .45), ((0, -3.15, 3.1), 1.0, .6, .36), ((0, -3.75, 2.92), .68, .38, .24), ((0, -4.1, 2.84), .35, .22, .14)], k=2), peau, n=10)
        L(m, [((0, -2.5, 2.7), .7, .12), ((0, -3.3, 2.68), .65, .1), ((0, -3.95, 2.72), .3, .06)], "sang", n=8)
        for ang, lg in ((0, 1.35), (.62, 1.1), (1.25, .9)):
            for s in ((1,) if ang == 0 else (1, -1)):
                x, z = math.sin(ang) * s, math.cos(ang)
                p = V((x * .9, -2.3, 3.2 + z * .5))
                m.corne("pierre", [p, p + V((x * .4, .2, z * .6)) * lg, p + V((x * .65, .65, z * .85)) * lg], .27, n=6)
        with m.miroir():
            # yeux : disques concentriques, regard fixe
            c = V((.82, -3.1, 3.42))
            ax = V((.5, -1, .12)).normalized()
            m.bloc("fonce", c - ax * .14, (.46, .38, .46), n=10)
            disque(m, "sombre", c + ax * .12, ax, .43, .1)
            disque(m, "lueur", c + ax * .2, ax, .34, .08)
            disque(m, "sombre", c + ax * .27, ax, .21, .05)
            disque(m, "lueur", c + ax * .31, ax, .14, .04)
            disque(m, "sombre", c + ax * .345, ax, .055, .03)
            tube(m, "vert", [c + V((-.45, -.05, .25)), c + V((-.02, -.18, .52)), c + V((.45, .2, .48))], [.1, .18, .12])
            m.bloc("sombre", (.24, -4.08, 3.02), (.08, .08, .06))
            for y, x in ((-3.95, .32), (-3.65, .6), (-3.3, .8), (-2.95, .9)):
                m.crocs("ivoire", [(x, y, 2.72)], (0, 0, -1), .26, .08)
            for p, r in (((.85, -2.3, 2.9), .18), ((.35, -3.6, 3.3), .11)):
                m.bloc("pierre", p, (r, r, r * .8), n=5)
    with m.art("Mandibules"):
        L(m, courbe([((0, -2.3, 2.45), .72, .3), ((0, -3.0, 2.36), .82, .24), ((0, -3.6, 2.37), .6, .18), ((0, -4.0, 2.44), .3, .1)], k=2), "ventre", n=10)
        L(m, [((0, -2.7, 2.57), .55, .08), ((0, -3.7, 2.55), .35, .06)], "sang", n=8)
        with m.miroir():
            for y, x in ((-3.82, .38), (-3.45, .62), (-3.0, .74)):
                m.crocs("ivoire", [(x, y, 2.52)], (0, 0, 1), .22, .07)
    # queue épaisse, enroulée au bout
    with m.art("Queue1"):
        L(m, courbe([((0, 2.0, 1.9), .68, .65), ((0, 3.0, 1.45), .52, .5), ((0, 3.95, 1.05), .4, .4)], k=3), peau, n=10)
        for y, z in ((2.35, 2.35), (2.85, 1.95), (3.35, 1.65)):
            meche(m, "sang", (0, y, z), (0, .8, .6), .55, .12, .2, n=4)
    with m.art("Queue2"):
        pts = [(0, 3.85, 1.08), (0, 4.65, .72), (0, 5.35, .85), (0, 5.55, 1.55), (0, 5.15, 2.0), (0, 4.65, 1.75), (0, 4.75, 1.4)]
        L(m, [(p, r, r) for p, r in zip(pts, (.42, .34, .29, .24, .19, .14, .06))], peau, n=10, fin="pointe")
    # six pattes écartées, griffues
    with m.miroir():
        for n, y in pattes:
            dy = {"Av": -.45, "Mi": 0, "Ar": .35}[n]
            with m.art(n + "CuisseG"):
                L(m, courbe([((.85, y, 1.95), .48, .55), ((1.5, y - .05, 1.75), .44, .46), ((2.1, y - .15, 1.35), .3, .3)], k=2), "vert", n=9)
                meche(m, "fonce", (1.3, y - .05, 2.2), (1, 0, -.3), .75, .3, .12, n=4)
            with m.art(n + "TarseG"):
                L(m, [((2.08, y - .15, 1.45), .31, .31), ((2.25, y - .2 + dy * .5, .7), .23, .23), ((2.3, y - .25 + dy, .3), .26, .24)], "fonce", n=8)
                m.patte("vert", (2.35, y - .4 + dy, 0), .42, .8, .42, griffes="ivoire", doigts=3, gl=.38)


THEME = "pierre"
JEU = {"m1": "coup_queue", "allure": "lourd", "cone": {"variante": "rayon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
