"""Héraut du vide Xal'thuun (fiche 140, boss) : entité flottante à trois masques (colère, deuil, rire), côtes ouvertes sur une étoile morte, mains détachées géantes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "heraut_du_vide", "Flottant", 15.5, 13300, "boss"
ARTICULATIONS_EN_PLUS = {"MasqueG": "Corps", "MasqueD": "Corps"}
MATIERES = {
    "nuit": {"hex": "#0A0712", "matiere": "tissu"},
    "ombre": {"hex": "#241340", "matiere": "pierre"},
    "violet": {"hex": "#5B1E86", "matiere": "pierre"},
    "magenta": {"hex": "#B23BD1", "matiere": "os"},
    "rose": {"hex": "#FF2F6E", "matiere": "os"},
    "braise": {"hex": "#FF2F6E", "matiere": "lueur"},
    "eclat": {"hex": "#B23BD1", "matiere": "lueur"},
    "cyan": {"hex": "#7DF9FF", "matiere": "lueur"},
}
U = V((0, 0, 1))


def cercle(c, r, ep, m, role, n=18, ry=None):
    c = V(c)
    tube(m, role, [c + V((r * math.cos(a), 0, r * math.sin(a))) for a in [k / n * math.tau for k in range(n + 1)]], ep, n=5, cote=(0, 1, 0))


def masque(m, c, w, h, role, bord, humeur):
    """Masque de porcelaine fendue : écu bombé, orbites noires, yeux de lueur et bouche selon l'humeur."""
    c = V(c)
    d = w * .42
    prof = [(-1.0, .14), (-.82, .48), (-.45, .78), (0.0, .92), (.42, 1.0), (.74, .93), (.95, .62), (1.04, .2)]
    # liseré derrière, puis la porcelaine
    L(m, [(c + V((0, .16, z * h * 1.07)), a * w * 1.13, d * .62 * (.45 + .55 * a)) for z, a in prof], bord, n=10, cote=(1, 0, 0), haut=(0, -1, 0), exposant=.9)
    L(m, [(c + V((0, 0, z * h)), a * w, d * (.45 + .55 * a)) for z, a in prof], role, n=12, cote=(1, 0, 0), haut=(0, -1, 0), exposant=.9)

    def P(x, z, av=.05):
        t = sur_peau(m, (c.x + x * w, c.y - 8, c.z + z * h), (0, 1, 0))
        return V((c.x + x * w, (t[0].y if t else c.y - d) - av, c.z + z * h))

    def forme(r, pts, av=.07, ep=.14):
        m.plaque(r, [P(x, z, av) for x, z in pts], ep)

    def trait(r, pts, e, av=.07):
        tube(m, r, [P(x, z, av) for x, z in pts], e, n=5, cote=(0, 1, 0))

    for s in (-1, 1):
        S = lambda pts: [(s * x, z) for x, z in pts]
        if humeur == "colere":
            orb = S([(.1, .1), (.42, .2), (.82, .46), (.76, .2), (.5, .02), (.22, -.02)])
            oeil = S([(.22, .09), (.45, .17), (.7, .34), (.62, .17), (.42, .08)])
            sourcil = S([(.05, .14), (.45, .42), (.9, .66)])
        elif humeur == "deuil":
            orb = S([(.12, .34), (.4, .3), (.76, .1), (.7, -.08), (.4, -.02), (.16, .12)])
            oeil = S([(.24, .23), (.43, .18), (.63, .06), (.45, .06), (.27, .14)])
            sourcil = S([(.06, .6), (.45, .48), (.86, .24)])
        else:
            orb = S([(.14, .08), (.3, .36), (.54, .42), (.78, .3), (.86, .06), (.68, .2), (.48, .24), (.28, .16)])
            oeil = None
            sourcil = S([(.2, .5), (.52, .66), (.84, .52)])
        forme("nuit", orb)
        if oeil:
            forme("cyan", oeil, av=.17, ep=.07)
        else:
            trait("cyan", S([(.22, .17), (.36, .28), (.52, .31), (.68, .26), (.78, .15)]), .06 * w, av=.13)
        trait("nuit", sourcil, [.05 * w, .09 * w, .04 * w], av=.09)
        if humeur == "deuil":
            trait("cyan", S([(.42, -.06), (.47, -.3), (.46, -.5), (.5, -.66)]), [.035 * w, .05 * w, .06 * w, .02 * w], av=.1)
            m.bloc("cyan", P(s * .5, -.73, .12), (.075 * w, .06 * w, .11 * w), n=6)
    # arête du nez
    tube(m, role, [P(0, .2, .0), P(0, -.06, .12 * w), P(0, -.16, .04)], [.05 * w, .09 * w, .05 * w], n=5)
    if humeur == "colere":
        forme("nuit", [(-.6, -.56), (-.34, -.3), (0, -.24), (.34, -.3), (.6, -.56), (.3, -.5), (0, -.62), (-.3, -.5)])
        for x, z, dz in ((-.4, -.34, -.18), (-.14, -.27, -.14), (.14, -.27, -.14), (.4, -.34, -.18), (-.24, -.52, .14), (.24, -.52, .14)):
            forme("cyan", [(x - .07, z), (x + .07, z), (x, z + dz)], av=.19, ep=.06)
    elif humeur == "deuil":
        forme("nuit", [(-.36, -.55), (-.2, -.36), (0, -.3), (.2, -.36), (.36, -.55), (.16, -.46), (0, -.43), (-.16, -.46)])
    else:
        forme("nuit", [(-.72, -.14), (-.38, -.32), (0, -.36), (.38, -.32), (.72, -.14), (.52, -.55), (.24, -.72), (0, -.76), (-.24, -.72), (-.52, -.55)])
        forme("braise", [(-.3, -.66), (0, -.54), (.3, -.66), (0, -.74)], av=.19, ep=.06)
        for x, z in ((-.46, -.3), (-.23, -.35), (0, -.37), (.23, -.35), (.46, -.3)):
            forme("cyan", [(x - .09, z), (x + .09, z), (x, z - .15)], av=.19, ep=.06)
    # fêlures de la porcelaine
    trait("nuit", [(.12, 1.0), (.2, .76), (.08, .62), (.18, .42)], [.03 * w, .028 * w, .02 * w, .006], av=.04)
    trait("nuit", [(-.86, .2), (-.66, -.02), (-.7, -.2), (-.52, -.36)], [.028 * w, .022 * w, .016 * w, .005], av=.04)
    # gemme au front
    forme("cyan" if humeur != "colere" else "braise", [(0, .9), (.1, .74), (0, .56), (-.1, .74)], av=.14, ep=.1)


def lambeau(m, role, pts, larg, ep=.16):
    pts = [(p, w, ep) for p, w in zip(pts, larg)]
    L(m, pts, role, n=5, debut="rien", fin="pointe", exposant=.8)


def corps(m):
    with m.art("Corps"):
        # échine et fond de la cage
        L(m, courbe([((0, .5, 5.6), .9, .7), ((0, .9, 7.0), .65, .55), ((0, 1.1, 8.6), .8, .65), ((0, .7, 9.9), 1.7, .9), ((0, .3, 10.6), .8, .6)], 2),
          lambda f: "ombre" if f.i % 2 else "nuit", n=10, cote=(1, 0, 0))
        for z in (6.4, 7.3, 8.2, 9.1, 9.9):
            m.corne("violet", [(0, 1.4, z), (0, 2.1, z + .2), (0, 2.45, z + .75)], .3, n=6)
        # ceinture d'épaules et clavicules
        with m.miroir():
            tube(m, "ombre", [(.2, .2, 10.3), (1.5, -.1, 10.45), (2.7, .15, 10.0)], [.55, .7, .5], n=8)
            m.bloc("violet", (2.75, .15, 10.05), (.85, .8, .7), n=9)
            for k, (dx, dz, l) in enumerate(((.5, 1.0, 2.2), (.9, .55, 1.8), (1.0, .05, 1.4))):
                m.corne("violet" if k % 2 else "ombre", [(2.8 + k * .25, .2, 10.35 - k * .3), (2.8 + dx * l * .7, .3, 10.35 + dz * l * .5), (2.8 + dx * l * .8, .35, 10.35 + dz * l)], .34, n=6)
            tube(m, "magenta", [(.15, -.55, 10.15), (1.3, -.8, 10.35), (2.4, -.5, 10.1)], [.13, .17, .1], n=5)
            # côtes recourbées, ouvertes sur le devant
            for k, (z, r) in enumerate(((9.55, 2.35), (8.75, 2.6), (7.9, 2.5), (7.1, 2.15), (6.4, 1.7))):
                pts = [(.3, .9, z + .25), (r * .75, .55, z + .3), (r, -.3, z), (r * .83, -1.05, z - .25), (r * .42, -1.45, z - .3)]
                tube(m, "violet" if k % 2 else "ombre", pts, [.34, .33, .28, .2, .07], n=6)
                m.griffe("magenta", pts[-1], (-1, -.2, .12), .5, .09)
        # étoile morte
        c = V((0, -.45, 8.05))
        m.bloc("eclat", c, (.95, .75, .95), n=10)
        for k in range(8):
            a = k / 8 * math.tau + math.pi / 2
            d = V((math.cos(a), 0, math.sin(a)))
            l = 1.9 if k % 2 == 0 else 1.25
            m.corne("eclat" if k % 2 == 0 else "cyan", [c + d * .55, c + d * (l * .75), c + d * l], .33, n=4, cote=(0, 1, 0))
        m.bloc("cyan", c + V((0, -.72, 0)), (.42, .24, .42), n=8)
        m.bloc("nuit", c + V((0, -.95, 0)), (.1, .05, .26), n=6)
        for k in range(8):
            a = k / 8 * math.tau
            tube(m, "violet", [c + V((.5 * math.cos(a), .5, .5 * math.sin(a))), c + V((1.7 * math.cos(a + .25), .9, 1.6 * math.sin(a + .25)))], [.13, .07], n=4)
        # bassin brisé et huit lambeaux de néant
        L(m, [((0, .3, 6.2), 1.5, 1.0), ((0, .4, 5.4), 1.25, .9), ((0, .6, 4.6), .7, .6)], "ombre", n=10, cote=(1, 0, 0))
        for k in range(12):
            a = k / 12 * math.tau + .25
            tube(m, "magenta" if k % 2 else "violet", [(1.35 * math.cos(a), .35 + .95 * math.sin(a), 5.95), (1.65 * math.cos(a), .35 + 1.15 * math.sin(a), 5.0)], [.22, .03], n=5)
        for k in range(8):
            a = k / 8 * math.tau + .4
            x, y = math.cos(a), math.sin(a)
            bas = .1 + (k % 3) * .75
            lambeau(m, ("nuit", "ombre", "violet")[k % 3],
                    [(x * .9, .4 + y * .6, 5.8), (x * 1.6, .7 + y * 1.0, 4.1), (x * 1.3, 1.1 + y * .9, 2.4), (x * 1.9, 1.3 + y * 1.2, bas + .5), (x * 2.4, 1.2 + y * 1.4, bas + .8)],
                    [.62, .65, .42, .2, .04])
            m.bloc("eclat", (x * 2.55, 1.2 + y * 1.5, bas + 1.35), (.11, .11, .2), n=5)
        lambeau(m, "nuit", [(0, .5, 5.2), (0, .8, 3.4), (.5, 1.1, 1.8), (-.2, 1.2, .5), (.3, 1.0, 0)], [.9, .7, .45, .22, .03], .4)


def tete(m):
    m.pivot("Tete", (0, -.2, 10.4))
    with m.art("Tete"):
        L(m, [((0, .3, 10.4), .7, .6), ((0, .1, 11.6), .9, .7), ((0, .2, 13.0), 1.0, .6)], "nuit", n=10, cote=(1, 0, 0))
        # couronne de sept cornes en arc
        for k in range(7):
            a = math.radians(-78 + 26 * k) + math.pi / 2
            d = V((math.cos(a), 0, math.sin(a)))
            c = V((0, .55, 12.35))
            lg = 3.55 - .22 * abs(k - 3)
            b = c + d * 1.45
            m.corne("violet" if k % 2 == 0 else "ombre", [b, b + d * lg * .5 + V((0, .2, 0)), b + d * lg * .8 + V((0, .05, .15)), b + d * lg + V((0, -.45, .2))], .42, n=7)
            tube(m, "magenta", [b + d * lg * .2, b + d * lg * .32], .46, n=7, debut="plat", fin="plat")
            m.bloc("cyan", b + d * .25 + V((0, -.45, 0)), (.16, .1, .2), n=5)
        cercle((0, .65, 12.35), 1.6, .24, m, "ombre")
        masque(m, (0, -1.0, 12.0), 1.5, 1.85, "rose", "magenta", "colere")


def masques_lateraux(m):
    for c, s, humeur, role, bord in (("G", 1, "rire", "magenta", "rose"), ("D", -1, "deuil", "magenta", "rose")):
        m.pivot("Masque" + c, (s * 3.6, -.3, 11.6))
        with m.art("Masque" + c):
            masque(m, (s * 3.65, -.7, 11.75), 1.08, 1.38, role, bord, humeur)
            tube(m, "violet", [(s * 2.7, .2, 10.1), (s * 3.55, .1, 10.5), (s * 3.65, -.2, 11.2)], [.3, .18, .26], n=7)
            for k in (-1, 1):
                m.corne("ombre", [(s * 3.65 + k * .75, -.4, 12.85), (s * 3.65 + k * 1.15, -.3, 13.45), (s * 3.65 + k * 1.05, -.5, 14.0)], .22, n=6)


def mains(m):
    for c, s in (("G", 1), ("D", -1)):
        m.pivot("Bras" + c, (s * 2.75, .1, 10.0))
        with m.art("Bras" + c):
            p = V((s * 5.6, -2.2, 5.6))
            poignet = p + V((-s * .5, .5, 1.25))
            # poignet tranché : manchette et fumée qui remonte vers l'épaule
            L(m, [(poignet + V((-s * .35, .3, .75)), .55, .5), (poignet, .78, .68), (p + V((0, 0, .45)), .85, .6)], "ombre", n=10, debut="plat")
            for q, r in ((poignet + V((-s * .15, .12, .32)), .92), (poignet + V((s * .1, -.08, -.22)), .98)):
                tube(m, "magenta", [q + V((r * math.cos(a), r * .9 * math.sin(a), s * .2 * math.cos(a))) for a in [k / 10 * math.tau for k in range(11)]], .14, n=4, cote=(0, 0, 1))
            for k in range(6):
                a = k / 6 * math.tau
                b = poignet + V((-s * .35 + .42 * math.cos(a), .3 + .4 * math.sin(a), .75))
                m.corne("violet", [b, b + V((-s * .35, .2, .65)), b + V((-s * .9, .35, 1.0))], .22, n=5)
            # paume et dos de main
            m.bloc("nuit", p, (1.2, .65, 1.0), n=10)
            m.bloc("violet", p + V((s * .05, -.45, .1)), (.75, .35, .65), n=8)
            m.bloc("cyan", p + V((s * .05, -.83, .12)), (.3, .08, .42), n=6)
            m.bloc("nuit", p + V((s * .05, -.91, .12)), (.07, .05, .28), n=5)
            # quatre doigts à phalanges détachées, pouce vers l'intérieur
            for k, lg in enumerate((.9, 1.08, 1.0, .82)):
                x = (k - 1.5) * .68 * s
                a = p + V((x, -.05, -.8))
                b = a + V((x * .4, -.55 * lg, -.9 * lg))
                e = b + V((x * .15, -.25, -1.0 * lg))
                f = e + V((0, .2, -.8 * lg))
                for u, v, r in ((a, b, .36), (b, e, .3), (e, f, .24)):
                    d = v - u
                    L(m, [(u + d * .08, r * .8, r * .8), (u + d * .3, r, r), (u + d * .9, r * .72, r * .72)], "ombre" if r != .3 else "nuit", n=6, debut="plat", fin="plat")
                    m.bloc("eclat", v, (.13, .13, .13), n=4)
                m.griffe("magenta", f, (x * .1, .25, -1), .85 * lg, .2)
            a = p + V((-s * 1.0, -.1, .0))
            b = a + V((-s * .8, -.6, -.45))
            e = b + V((-s * .1, -.55, -.9))
            tube(m, "ombre", [a, b], [.4, .3], n=8)
            tube(m, "nuit", [b, e], [.32, .22], n=8)
            m.bloc("eclat", b, (.15, .15, .15), n=5)
            m.griffe("magenta", e, (s * .2, -.3, -1), .8, .2)


def chaine(m, a, b, nb, role):
    a, b = V(a), V(b)
    d = (b - a) / nb
    u = d.normalized()
    s1 = u.orthogonal().normalized()
    s2 = u.cross(s1)
    for i in range(nb):
        c = a + d * (i + .5)
        c += V((0, 0, -math.sin((i + .5) / nb * math.pi) * .7))
        lat = s1 if i % 2 else s2
        L_, l = d.length * .72, .24
        pts = [c + u * L_ * math.cos(t) + lat * l * math.sin(t) for t in [k / 6 * math.tau for k in range(7)]]
        tube(m, role, pts, .09, n=4, cote=u.cross(lat))


def decor(m):
    with m.art("Corps"):
        # neuf fragments de roche en arc derrière lui, reliés par un anneau de vide
        c = V((0, 2.2, 8.6))
        pts = []
        for k in range(9):
            a = math.radians(-35 + 250 * k / 8)
            p = c + V((4.6 * math.cos(a), 0, 4.0 * math.sin(a)))
            pts.append(p)
            m.bloc("ombre" if k % 2 else "nuit", p, (.62, .5, .55), bruit=.22, n=7)
            m.bloc("ombre", p + V((.45 * math.cos(a), 0, .45 * math.sin(a))), (.3, .28, .34), bruit=.2, n=6)
            m.bloc("eclat", p + V((0, -.52, 0)), (.13, .08, .22), n=5)
        tube(m, "violet", [V((1.0, 1.3, 7.2))] + pts + [V((-1.0, 1.3, 7.2))], .11, n=5, cote=(0, 1, 0))
        with m.miroir():
            chaine(m, (2.9, .4, 9.8), (4.4, 1.0, 3.6), 11, "magenta")
            chaine(m, (1.4, .9, 6.1), (3.6, 1.6, 1.8), 9, "violet")


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .5, 6.0))
    corps(m)
    tete(m)
    masques_lateraux(m)
    mains(m)
    decor(m)


THEME = "ombre"
COULEURS_EFFET = ((178, 59, 209), (125, 249, 255))
JEU = {"m1": "coup_poing", "allure": "glissant", "cone": {"variante": "onde", "effet": "attire"}, "charge": {"variante": "ruee"}}
