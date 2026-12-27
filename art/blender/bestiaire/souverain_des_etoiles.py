"""Astralis, souverain des étoiles (fiche X47, boss) : chevalier en armure indigo liserée d'or, heaume à pointes et fente noire,
trois anneaux d'or autour du buste, sceptre à planète, cape de nébuleuse étoilée."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "souverain_des_etoiles", "Bipede", 13, 12500, "boss"
ARTICULATIONS_EN_PLUS = {"Anneau1": "Poitrine", "Anneau2": "Poitrine", "Anneau3": "Poitrine"}
MATIERES = {
    "acier": {"hex": "#3F51B5", "matiere": "metal"},
    "nuit": {"hex": "#111836", "matiere": "metal"},
    "or": {"hex": "#FFD54F", "matiere": "metal"},
    "drap": {"hex": "#4A3A9C", "matiere": "tissu"},
    "indigo": {"hex": "#232A66", "matiere": "tissu"},
    "violet": {"hex": "#6B3FB0", "matiere": "tissu"},
    "magenta": {"hex": "#B044D8", "matiere": "tissu"},
    "rose": {"hex": "#E040FB", "matiere": "lueur"},
    "cyan": {"hex": "#80DEEA", "matiere": "lueur"},
    "blanc": {"hex": "#F5F7FF", "matiere": "lueur"},
    "orange": {"hex": "#FFCFC0", "matiere": "lueur"},
}


def etoile(m, role, c, r, n=(0, -1, 0), ep=.1):
    """Étoile à quatre branches, bombée vers n."""
    c, n = V(c), V(n).normalized()
    u = V((0, 0, 1))
    x = u.cross(n).normalized()
    u = n.cross(x)
    pts = [c + (x * math.cos(a) + u * math.sin(a)) * (r if k % 2 == 0 else r * .26) * (1.35 if k in (2, 6) else 1) for k, a in ((k, k * math.pi / 4) for k in range(8))]
    for k in range(8):
        face(m, role, [c + n * ep, pts[k], pts[(k + 1) % 8]], n)


def anneau(m, role, c, rx, ry, ep, n=14, k=4):
    c = V(c)
    tube(m, role, [c + V((rx * math.cos(a), ry * math.sin(a), 0)) for a in [i / n * math.tau for i in range(n + 1)]], ep, n=k, cote=(0, 0, 1))


def jambes(m):
    for c, s in (("G", 1), ("D", -1)):
        h, g, p = V((s * .85, 0, 5.2)), V((s * 1.15, -.15, 2.9)), V((s * 1.35, .05, .8))
        jambe(m, c, h, g, p, (.68, .52, .42), ("nuit", "acier", "acier"), (.62, 1.75, .9))
        with m.art("Genou" + c):
            m.bloc("acier", g + V((0, -.45, 0)), (.55, .32, .5), n=14)
            etoile(m, "or", g + V((0, -.8, 0)), .32)
            m.corne("or", [g + V((0, -.6, .35)), g + V((s * .05, -.75, .8)), g + V((s * .1, -.6, 1.2))], .17, n=5)
            L(m, [(g.lerp(p, .3), .58, .58), (g.lerp(p, .75), .66, .66), (p + V((0, 0, .05)), .52, .52)], "acier", n=14, debut="plat", fin="plat")
            for t, r in ((.3, .62), (.78, .7)):
                q = g.lerp(p, t)
                anneau(m, "or", q, r, r, .07)
            tube(m, "or", [g.lerp(p, .3) + V((0, -.62, 0)), g.lerp(p, .6) + V((0, -.74, 0)), p + V((0, -.56, .1))], .06, n=4)
        with m.art("Hanche" + c):
            for k in range(3):
                q = h.lerp(g, .25 + k * .24)
                anneau(m, "acier", q + V((0, 0, -.05)), .72 - k * .05, .7 - k * .05, .1)
                anneau(m, "or", q + V((0, 0, -.17)), .74 - k * .05, .72 - k * .05, .045)
        with m.art("Pied" + c):
            x = p.x
            tube(m, "or", [(x - .6, -.45, .25), (x, -1.25, .3), (x + .6, -.45, .25)], .08, n=4, cote=(0, 0, 1))
            m.corne("or", [(x, -1.05, .35), (x, -1.4, .45), (x, -1.55, .7)], .14, n=4)
        with m.art("Hanche" + c):
            m.bloc("acier", h.lerp(g, .5) + V((s * .15, -.25, 0)), (.55, .5, .75), n=14)


def torse(m):
    m.pivot("Bassin", (0, 0, 5.4))
    m.pivot("Poitrine", (0, 0, 6.4))
    with m.art("Bassin"):
        L(m, [((0, 0, 4.9), .75, .55), ((0, 0, 5.6), 1.05, .72), ((0, 0, 6.35), .85, .62)], "nuit", n=16, cote=(1, 0, 0))
        anneau(m, "or", (0, 0, 6.15), 1.02, .76, .17, n=16, k=6)
        m.bloc("or", (0, -.8, 6.12), (.34, .14, .34), n=8)
        m.bloc("cyan", (0, -.96, 6.12), (.17, .08, .22), n=4)
        # tabard violet liseré d'or
        m.plaque("drap", [(-.55, -.82, 6.0), (.55, -.82, 6.0), (.72, -1.08, 3.7), (0, -1.15, 2.7), (-.72, -1.08, 3.7)], .14)
        tube(m, "or", [(-.57, -.9, 6.0), (-.75, -1.17, 3.7), (0, -1.24, 2.65), (.75, -1.17, 3.7), (.57, -.9, 6.0)], .08, n=4, cote=(0, 1, 0))
        etoile(m, "or", (0, -1.17, 4.4), .34)
        etoile(m, "cyan", (0, -1.24, 4.4), .15)
        with m.miroir():
            for i, (z, x) in enumerate(((5.65, 1.05), (4.95, 1.25))):
                m.plaque("acier", [(x - .45, -.72, z + .3), (x + .35, -.68, z + .3), (x + .55, -.68, z - .55), (x, -.75, z - .9), (x - .35, -.76, z - .45)], .2)
                tube(m, "or", [(x + .37, -.78, z + .3), (x + .58, -.78, z - .55), (x, -.86, z - .93), (x - .38, -.86, z - .45)], .06, n=4)
    with m.art("Poitrine"):
        L(m, courbe([((0, 0, 6.3), .85, .62), ((0, 0, 7.0), 1.0, .72), ((0, -.1, 8.15), 1.75, 1.08), ((0, 0, 8.95), 1.65, .9), ((0, 0, 9.4), .7, .5)], 2),
          "acier", n=20, cote=(1, 0, 0))
        m.plaque("acier", [(-1.4, -1.08, 8.8), (0, -1.12, 8.95), (1.4, -1.08, 8.8), (.9, -1.2, 7.75), (0, -1.28, 7.25), (-.9, -1.2, 7.75)], .3)
        tube(m, "or", [(-1.45, -1.2, 8.8), (-.93, -1.34, 7.73), (0, -1.42, 7.2), (.93, -1.34, 7.73), (1.45, -1.2, 8.8)], .085, n=5, cote=(0, 1, 0))
        etoile(m, "or", (0, -1.34, 8.2), .58, ep=.14)
        etoile(m, "blanc", (0, -1.5, 8.2), .23)
        for z, w in ((7.1, .75), (6.65, .65)):
            tube(m, "or", [(-w, -.62, z + .15), (0, -.88, z - .1), (w, -.62, z + .15)], .08, n=4, cote=(0, 1, 0))
        anneau(m, "or", (0, -.05, 9.35), .85, .68, .18, n=14, k=5)
        with m.miroir():
            m.bloc("cyan", (.82, -1.18, 8.55), (.17, .1, .22), n=4)
            # grandes épaulières étagées à étoile d'or
            for k, (x, z, r) in enumerate(((2.05, 9.15, 1.0), (2.45, 8.6, .78))):
                m.bloc("acier", (x, 0, z), (r, r * .9, r * .68), n=18)
                tube(m, "or", [(x + r * .98 * math.cos(a), r * .88 * math.sin(a), z - .18) for a in [i / 14 * math.tau for i in range(15)]], .09, n=4, cote=(0, 0, 1))
            etoile(m, "or", (2.05, -.95, 9.3), .5)
            etoile(m, "cyan", (2.05, -1.08, 9.3), .2)
            m.corne("or", [(2.3, 0, 9.65), (2.95, 0, 10.0), (3.2, 0, 10.65)], .25, n=6)
            m.corne("or", [(1.55, .1, 9.7), (1.75, .1, 10.15), (1.75, .1, 10.55)], .17, n=5)


def cape(m):
    with m.art("Poitrine"):
        sec = courbe([((0, .72, 9.1), 1.35, .14), ((.05, 1.15, 7.6), 1.75, .16), ((.2, 1.35, 5.6), 2.15, .16), ((.4, 1.45, 3.4), 2.55, .15), ((.65, 1.55, 1.4), 2.7, .12)], 6)
        n = len(sec) - 1
        L(m, sec, lambda f: ("indigo", "indigo", "drap", "violet", "magenta")[min(int(f.i * 5 / n), 4)], n=22, debut="plat", fin="plat", cote=(1, 0, 0))
        droite = [V(p) + V((w, 0, 0)) for p, w, _ in sec]
        gauche = [V(p) - V((w, 0, 0)) for p, w, _ in sec]
        for bord in (gauche, droite, [gauche[-1], droite[-1]]):
            for q0, q1 in zip(bord, bord[1:]):
                tube(m, "or", [q0, q1], .08, n=3)
        for i, (x, z, r) in enumerate(((-.8, 7.6, .24), (.7, 6.7, .34), (-.3, 5.4, .18), (1.4, 4.8, .2), (-1.5, 4.0, .3), (.4, 3.6, .22), (1.7, 2.7, .34), (-.6, 2.3, .2), (.9, 1.9, .16), (2.2, 3.7, .2), (-1.9, 2.4, .18))):
            y = 1.15 + (7.6 - z) * .065 + .2
            etoile(m, ("blanc", "cyan", "blanc", "rose")[i % 4], (x, y, z), r, n=(0, 1, 0), ep=.05)


def constellations(m):
    """Signes inventés : points d'étoiles reliés sur la cape."""
    with m.art("Poitrine"):
        for pts in (((-1.6, 6.3), (-.9, 5.9), (-1.2, 5.0), (-.2, 4.5)), ((1.0, 6.0), (1.8, 5.6), (1.3, 3.9), (2.1, 3.0))):
            Q = [V((x, 1.15 + (7.6 - z) * .065 + .2, z)) for x, z in pts]
            tube(m, "cyan", Q, .025, n=3, cote=(0, 1, 0))
            for q in Q:
                m.bloc("blanc", q, (.09, .06, .09), n=6)


def tete(m):
    m.pivot("Cou", (0, 0, 9.4))
    m.pivot("Tete", (0, 0, 9.75))
    with m.art("Cou"):
        L(m, [((0, 0, 9.2), .5, .45), ((0, 0, 9.9), .46, .42)], "nuit", n=8, cote=(1, 0, 0))
    with m.art("Tete"):
        L(m, courbe([((0, -.05, 9.65), .55, .55), ((0, -.1, 10.15), .9, .82), ((0, -.08, 10.85), .93, .85), ((0, 0, 11.35), .7, .68), ((0, 0, 11.65), .22, .22)], 2),
          "acier", n=20, cote=(1, 0, 0), haut=(0, -1, 0))
        # ouverture noire en T et regard d'étoile
        m.plaque("nuit", [(-.72, -.9, 10.95), (0, -1.08, 10.8), (.72, -.9, 10.95), (.55, -.94, 10.45), (.18, -1.06, 10.35), (.2, -1.0, 9.75), (-.2, -1.0, 9.75), (-.18, -1.06, 10.35), (-.55, -.94, 10.45)], .16)
        with m.miroir():
            m.plaque("cyan", [(.14, -1.16, 10.56), (.46, -1.1, 10.78), (.58, -1.06, 10.68), (.36, -1.13, 10.53)], .06)
            tube(m, "or", [(0, -1.18, 10.88), (.35, -1.12, 11.0), (.8, -.88, 11.05)], [.1, .09, .06], n=5, cote=(0, 1, 0))
            tube(m, "or", [(.62, -.98, 10.45), (.22, -1.12, 10.3), (.27, -1.05, 9.72)], .07, n=4, cote=(0, 1, 0))
            # ailettes de joue
            m.plaque("or", [(.88, -.4, 10.8), (1.3, -.1, 11.35), (1.15, -.05, 10.75), (.9, -.35, 10.35)], .12)
            # couronne
            for x, y, z0, z1, r in ((.35, -.78, 11.2, 12.35, .17), (.7, -.45, 11.1, 12.45, .19), (.82, .15, 11.05, 11.9, .16), (.4, .55, 11.2, 12.0, .14)):
                m.corne("or", [(x, y, z0), (x * 1.3, y * 1.05, (z0 + z1) / 2), (x * 1.3, y * .9, z1)], r, n=5)
        m.corne("or", [(0, -.88, 11.15), (0, -.95, 12.1), (0, -.82, 13.0)], .24, n=6)
        anneau(m, "or", (0, -.03, 11.12), .9, .86, .11, n=16, k=5)
        etoile(m, "or", (0, -1.05, 11.3), .36)
        m.loft([(V((0, -1.18, 11.08)), 0, 0), (V((0, -1.18, 11.3)), .15, .1), (V((0, -1.18, 11.56)), 0, 0)], "cyan", n=4, debut="pointe", fin="pointe", cote=(1, 0, 0))


def mains(m):
    for c, s, e, k, p in (("G", 1, (2.0, 0, 8.75), (2.8, .05, 7.3), (3.15, -.45, 5.95)), ("D", -1, (-2.0, 0, 8.75), (-2.95, -.05, 7.35), (-3.25, -.95, 6.55))):
        bras(m, c, e, k, p, (.52, .38, .34), ("nuit", "acier"))
        e, k, p = V(e), V(k), V(p)
        with m.art("Coude" + c):
            d = (p - k).normalized()
            m.bloc("or", k, (.42, .42, .42), n=8)
            L(m, [(k.lerp(p, .3), .4, .4), (k.lerp(p, .7), .56, .56), (k.lerp(p, .95), .42, .42)], "acier", n=14, debut="plat", fin="plat")
            for t, r in ((.32, .46), (.9, .5)):
                q = k.lerp(p, t)
                m.loft([(q - d * .08, r, r), (q + d * .08, r, r)], "or", n=10, debut="plat", fin="plat")
            m.corne("or", [k + V((s * .3, .1, .1)), k + V((s * .75, .25, .5)), k + V((s * .8, .3, 1.0))], .17, n=5)
            etoile(m, "or", k.lerp(p, .62) + V((0, -.58, 0)), .24)
        with m.art("Main" + c):
            if s < 0:
                poing(m, "acier", p + V((-.05, -.1, -.1)), (0, 0, 1), (-1, -.3, 0), .55)
            else:
                poing(m, "acier", p + V((0, -.1, -.35)), (1, 0, 0), (0, 0, -1), .52)


def sceptre(m):
    with m.art("MainD"):
        x, y = -3.45, -1.05
        tube(m, "nuit", [(x, y, 1.2), (x, y, 10.7)], .16, n=8)
        for z in (1.6, 3.6, 5.6, 7.6, 9.4, 10.5):
            m.loft([(V((x, y, z - .13)), .26, .26), (V((x, y, z + .13)), .26, .26)], "or", n=8, debut="plat", fin="plat")
        m.corne("or", [(x, y, 1.4), (x, y, .9), (x, y, .35)], .28, n=6)
        m.bloc("cyan", (x, y - .22, 9.85), (.14, .1, .28), n=4)
        c = V((x, y, 11.85))
        m.bloc("orange", c, (.6, .6, .6), n=18)
        tube(m, "rose", [c + V((.88 * math.cos(a), .45 * math.sin(a), .42 * math.cos(a))) for a in [i / 18 * math.tau for i in range(19)]], .09, n=5, cote=(-.43, 0, .9))
        m.bloc("blanc", c + V((-.18, -.5, .2)), (.16, .12, .16), n=6)
        tube(m, "or", [c + V((1.05 * math.cos(a), 0, 1.05 * math.sin(a))) for a in [math.pi * (.72 + 1.56 * i / 14) for i in range(15)]], .17, n=6, cote=(0, 1, 0))
        for a in (math.pi * .72, math.pi * 2.28, math.pi, math.pi * 2, math.pi * .5):
            d = V((math.cos(a), 0, math.sin(a)))
            m.corne("or", [c + d * .98, c + d * 1.3, c + d * (1.85 if a == math.pi * .5 else 1.6)], .16, n=4, cote=(0, 1, 0))


def anneaux(m):
    """Trois orbites d'or : deux croisées en X devant le buste, une presque à plat."""
    for nom, z, incl, pente, rx, ry in (("Anneau1", 8.0, .6, .25, 2.7, 1.9), ("Anneau2", 8.0, -.6, .2, 2.7, 1.95), ("Anneau3", 7.2, .08, .3, 3.0, 2.0)):
        c = V((0, 0, z))
        m.pivot(nom, c)
        with m.art(nom):
            def P(a):
                x, y = rx * math.cos(a), ry * math.sin(a)
                return c + V((x, y, x * incl + y * pente))
            tube(m, "or", [P(k / 48 * math.tau) for k in range(49)], .11, n=7, cote=(0, 0, 1))
            for k, a in enumerate((-.45, -2.5, 1.4)):
                etoile(m, "blanc" if k == 1 else "or", P(a) + V((0, -.12, 0)), .3 if k < 2 else .22)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    torse(m)
    jambes(m)
    cape(m)
    constellations(m)
    tete(m)
    mains(m)
    sceptre(m)
    anneaux(m)


THEME = "astral"
COULEURS_EFFET = ((255, 213, 79), (224, 64, 251))
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "rayon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
