"""Parasite orbital (fiche 30) : combinaison blanche flottante, un grand œil vert fendu dans le casque brisé, bras droit mutant violet, quatre pattes parasites."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "parasite_orbital", "Bipede", 9, 7900, "legendaire"
ARTICULATIONS_EN_PLUS = {"PattesHautG": "Poitrine", "PattesHautD": "Poitrine", "PattesBasG": "Poitrine", "PattesBasD": "Poitrine", "Cable": "Bassin"}
MATIERES = {
    "blanc": {"hex": "#E9ECF2", "matiere": "tissu"},
    "gris": {"hex": "#9AA3B5", "matiere": "metal"},
    "orange": {"hex": "#FF7A1A", "matiere": "metal"},
    "violet": {"hex": "#6B1FA8", "matiere": "peau"},
    "lilas": {"hex": "#9A49C9", "matiere": "peau"},
    "vert": {"hex": "#B6FF3B", "matiere": "lueur"},
    "sombre": {"hex": "#20222C", "matiere": "metal"},
    "ivoire": {"hex": "#E8E0C8", "matiere": "os"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def anneau(m, role, c, R, r, axe=(0, 0, 1), nb=12, ry=None, n=4):
    a = V(axe).normalized()
    u = V((1, 0, 0)) - a * a.x
    u = u.normalized() if u.length > .1 else V((0, 1, 0))
    w = a.cross(u)
    tube(m, role, [V(c) + u * math.cos(k / nb * math.tau) * R + w * math.sin(k / nb * math.tau) * (ry or R) for k in range(nb + 1)], r, n=n, cote=a)


def patte(m, pts, r):
    """Patte parasite en trois segments : rotules renflées, épines, griffe au bout."""
    p = [V(q) for q in pts]
    for i in range(3):
        a, b = p[i], p[i + 1]
        k = r * (1 - i * .2)
        L(m, [(a, k * .8, k * .8), (a.lerp(b, .3), k * 1.15, k * 1.15), (a.lerp(b, .75), k * .7, k * .7), (b, k * .62, k * .62)], "violet", n=7, cote=(0, 1, 0), debut="rond", fin="rond")
        if i < 2:
            m.bloc("lilas", b, (k * .92, k * .92, k * .92), n=6)
            m.corne("sombre", [b, b + V((0, .1, .45))], k * .45, n=4, cote=(0, 1, 0))
    d = (p[3] - p[2]).normalized()
    for s in (-1, 1):
        m.corne("sombre", [p[3] - d * .1, p[3] + d * .4 + V((0, s * .22, 0)), p[3] + d * .7 + V((0, s * .1, -.2))], r * .45, n=4, cote=(0, 1, 0))


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 3.4)), ("Poitrine", (0, 0, 4.1)), ("Cou", (0, 0, 5.7)), ("Tete", (0, 0, 6.0))):
        m.pivot(nom, p)
    m.pivot2("Epaule", (1.45, 0, 5.15))
    m.pivot2("Coude", (2.0, 0, 4.0))
    m.pivot2("Main", (2.3, -.3, 2.95))
    m.pivot2("Hanche", (.7, 0, 3.15))
    m.pivot2("Genou", (.95, -.1, 1.9))
    m.pivot2("Pied", (1.05, 0, .75))
    # ---------------------------------------------------------------- jambes et bottes
    with m.miroir():
        with m.art("HancheG"):
            L(m, [((.62, 0, 3.4), .6, .65), ((.82, -.05, 2.6), .65, .68), ((.95, -.1, 1.95), .52, .55)], "blanc", n=8, cote=(1, 0, 0), debut="rond", fin="rond")
            boite(m, "gris", (.95, -.78, 2.55), (.55, .16, .6))
        with m.art("GenouG"):
            anneau(m, "gris", (.95, -.1, 1.92), .54, .1)
            L(m, [((.95, -.1, 1.95), .52, .55), ((1.02, -.02, 1.3), .6, .64), ((1.05, 0, .8), .55, .58)], "blanc", n=8, debut="rond", fin="rond")
            boite(m, "blanc", (.98, -.68, 1.75), (.66, .25, .62), biseau=.3)
        with m.art("PiedG"):
            anneau(m, "gris", (1.05, 0, .85), .6, .12)
            L(m, [((1.06, .45, .45), .55, .42), ((1.08, -.2, .48), .66, .5), ((1.1, -.85, .36), .55, .36)], "blanc", n=8, debut="rond", fin="rond", exposant=.75)
            boite(m, "sombre", (1.08, -.25, .08), (1.3, 1.85, .2))
    # ---------------------------------------------------------------- bassin
    with m.art("Bassin"):
        L(m, [((0, 0, 2.95), .65, .5), ((0, 0, 3.45), 1.22, .85), ((0, 0, 4.0), 1.14, .82)], "blanc", n=10, debut="rond", fin="rond", cote=(1, 0, 0))
        anneau(m, "gris", (0, 0, 3.88), 1.2, .16, ry=.9, nb=14)
        boite(m, "sombre", (0, -.95, 3.86), (.55, .2, .34))
    # ---------------------------------------------------------------- torse, console, tuyaux
    with m.art("Poitrine"):
        L(m, [((0, 0, 3.95), 1.12, .82), ((0, 0, 4.6), 1.38, 1.0), ((0, 0, 5.3), 1.45, 1.0), ((0, 0, 5.75), 1.05, .8)], "blanc", n=10, debut="rond", fin="rond")
        boite(m, "gris", (0, -1.04, 4.75), (1.45, .34, 1.2))
        boite(m, "blanc", (-.25, -1.25, 4.95), (.55, .1, .42))
        for z in (4.86, 5.04):
            boite(m, "sombre", (-.25, -1.32, z), (.36, .06, .07))
        for z in (5.05, 4.65):
            m.bloc("orange", (.42, -1.27, z), (.17, .14, .17), n=8, axe=(0, 1, 0))
        for x in (-.38, -.08):
            boite(m, "sombre", (x, -1.24, 4.45), (.2, .12, .16))
        with m.miroir():
            tube(m, "gris", [(.55, -1.05, 4.2), (1.0, -1.15, 3.95), (1.45, -.75, 4.15), (1.45, .2, 4.4)], .15, n=8)
            tube(m, "orange", [(.62, -1.08, 4.17), (.82, -1.16, 4.02)], .2, n=8)
            boite(m, "gris", (.85, -.9, 5.45), (.5, .2, .2))
        anneau(m, "gris", (0, 0, 5.78), 1.05, .2, ry=.95, nb=14)
    with m.art("Cou"):
        L(m, [((0, 0, 5.6), .8, .72), ((0, -.05, 6.0), .75, .68)], "sombre", n=8, debut="plat", fin="plat")
    # ---------------------------------------------------------------- casque et œil unique
    with m.art("Tete"):
        c = V((0, -.1, 7.25))
        av = V((0, -1, 0))

        def sph(a, b, R=1.6):
            return c + V((math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b))) * R
        # coque : anneaux autour de l'axe avant-arrière, ouverte devant
        revolution(m, "blanc", [(1.22, 1.02), (1.5, .55), (1.62, 0), (1.52, -.6), (1.15, -1.13), (.6, -1.45), (0, -1.55)][::-1], n=14, axe=av, centre=c)
        anneau(m, "gris", c + av * 1.05, 1.22, .17, axe=av, nb=16)
        revolution(m, "sombre", [(0, .3), (1.0, .45), (1.22, 1.02)], n=14, axe=av, centre=c)
        # l'œil : globe violet, iris vert, pupille fendue
        e = V((0, -.62, 7.2))
        m.bloc("violet", e, (.9, .75, .88), n=14, axe=(0, 0, 1), k=5)
        revolution(m, ["sombre", "vert", "vert", "vert"], [(.7, .6), (.65, .76), (.48, .9), (.26, .98), (0, 1.0)], n=14, axe=av, centre=e)
        m.plaque("sombre", [(0, -1.69, 7.72), (.14, -1.70, 7.42), (.18, -1.70, 7.2), (.14, -1.70, 6.98), (0, -1.69, 6.68), (-.14, -1.70, 6.98), (-.18, -1.70, 7.2), (-.14, -1.70, 7.42)], .09, normale=(0, -1, 0))
        m.bloc("reflet", (-.36, -1.60, 7.56), (.14, .06, .14), n=6)
        m.bloc("reflet", (.27, -1.67, 6.95), (.07, .04, .07), n=5)
        # paupières de chair et veines
        for a, z in ((1, 7.95), (-1, 6.5)):
            tube(m, "violet", [(-.92, -0.92, 7.2 + a * .25), (-.5, -1.27, z), (0, -1.39, z + a * .1), (.5, -1.27, z), (.92, -0.92, 7.2 + a * .25)], [.08, .17, .2, .17, .08], n=6, cote=(0, 1, 0))
        # visière fêlée : éclats restés sur le bord et fêlures
        for a in (.5, 2.3, 3.55, 5.5):
            u, w = V((math.cos(a), 0, math.sin(a))), V((-math.sin(a), 0, math.cos(a)))
            b = c + av * 1.14
            m.plaque("gris", [b + u * 1.18 + w * .25, b + u * .72 + w * .04 + av * .25, b + u * 1.18 - w * .22], .05, normale=(0, -1, 0))
            tube(m, "blanc", [b + u * 1.18 + av * .03, b + u * .92 + w * .12 + av * .2, b + u * .8 - w * .02 + av * .42], [.035, .028, .012], n=3, cote=(0, 1, 0))
        with m.miroir():
            m.loft([((1.45, .05, 7.25), .46, .46), ((1.82, .05, 7.25), .38, .38)], "gris", n=8, debut="rien", fin="plat", cote=(0, 1, 0))
            m.bloc("sombre", (1.84, .05, 7.25), (.1, .2, .2), n=8, axe=(1, 0, 0))
        boite(m, "gris", (0, -.55, 8.82), (.6, .7, .25))
    # ---------------------------------------------------------------- bras humain (gauche)
    with m.art("EpauleG"):
        L(m, [((1.2, 0, 5.35), .6, .6), ((1.7, 0, 4.75), .55, .55), ((2.0, 0, 4.05), .46, .46)], "blanc", n=8, cote=(0, 1, 0), debut="rond", fin="rond")
        boite(m, "orange", (2.15, -.1, 5.0), (.22, .72, .55), haut=(.45, 0, 1))
        anneau(m, "gris", (1.55, 0, 4.95), .6, .08, axe=(.45, 0, -.8))
    with m.art("CoudeG"):
        anneau(m, "gris", (2.0, 0, 4.02), .48, .11, axe=(.3, -.2, -1))
        L(m, [((2.0, 0, 4.05), .46, .46), ((2.18, -.18, 3.55), .53, .53), ((2.3, -.3, 3.0), .45, .45)], "blanc", n=8, cote=(0, 1, 0))
    with m.art("MainG"):
        anneau(m, "gris", (2.3, -.3, 3.02), .48, .12)
        L(m, [((2.32, -.32, 2.95), .34, .36), ((2.4, -.42, 2.55), .42, .48), ((2.42, -.48, 2.2), .3, .34)], "blanc", n=10, cote=(1, 0, 0))
        for k in range(3):
            y = -.72 + k * .27
            tube(m, "blanc", [(2.38, y, 2.35), (2.36, y - .04, 1.98), (2.2, y - .06, 1.82)], [.17, .15, .11], n=6, cote=(0, 1, 0))
        tube(m, "blanc", [(2.1, -.55, 2.65), (1.85, -.75, 2.3)], [.18, .13], n=6)
    # ---------------------------------------------------------------- bras mutant (droit, x < 0)
    with m.art("EpauleD"):
        L(m, [((-1.2, 0, 5.3), .55, .55), ((-1.75, 0, 5.0), .8, .8), ((-2.05, -.05, 4.05), .58, .58)], "violet", n=8, cote=(0, 1, 0), bruit=.07)
        anneau(m, "gris", (-1.38, 0, 5.22), .66, .15, axe=(-.8, 0, -.5))
        for p, r in (((-2.45, -.35, 5.15), .28), ((-2.05, -.65, 4.55), .22), ((-2.5, .25, 4.55), .2)):
            m.bloc("lilas", p, (r, r, r), n=8)
        for p, d in (((-2.4, .1, 5.45), (-.6, .2, .8)), ((-2.65, .1, 4.7), (-1, .2, .3))):
            m.corne("sombre", [V(p), V(p) + V(d).normalized() * .65], .2, n=5)
    with m.art("CoudeD"):
        L(m, [((-2.05, -.05, 4.1), .6, .6), ((-2.5, -.45, 3.5), .85, .85), ((-2.75, -.8, 2.85), .55, .55)], "violet", n=8, cote=(0, 1, 0), bruit=.09)
        for p, r in (((-2.95, -1.05, 3.6), .24), ((-2.35, -1.25, 3.45), .18), ((-3.2, -.35, 3.35), .22), ((-2.85, -1.35, 3.05), .15)):
            m.bloc("lilas", p, (r, r, r), n=8)
            m.bloc("vert", V(p) + V((-.05, -r * .8, .02)), (r * .42, r * .42, r * .42), n=6)
        m.corne("sombre", [(-3.15, -.2, 3.7), (-3.75, 0, 4.05)], .22, n=5)
    with m.art("MainD"):
        m.bloc("violet", (-2.82, -.95, 2.55), (.66, .66, .55), n=10, bruit=.08)
        for dx, dy in ((-.68, -.25), (.02, -.68), (.55, .1)):
            a = V((-2.82 + dx * .6, -.95 + dy * .6, 2.45))
            b = a + V((dx * .75, dy * .75, -.55))
            d = b + V((-dx * .1, -dy * .1 - .1, -.65))
            tube(m, "violet", [a, b], [.27, .21], n=7, cote=(0, 1, 0))
            m.bloc("lilas", b, (.24, .24, .24), n=7)
            tube(m, "violet", [b, d], [.2, .16], n=6, cote=(0, 1, 0))
            m.corne("ivoire", [d, d + V((-dx * .2, -dy * .2, -.45)), d + V((-dx * .55, -dy * .55, -.68))], .2, n=5, cote=(0, 1, 0))
    # ---------------------------------------------------------------- module dorsal éventré
    with m.art("Poitrine"):
        boite(m, "gris", (0, 1.55, 5.05), (2.4, 1.15, 2.6), biseau=.18)
        with m.miroir():
            boite(m, "blanc", (1.28, 1.55, 5.05), (.22, .9, 2.1))
            for z in (4.0, 6.1):
                m.bloc("sombre", (.95, 2.12, z), (.11, .07, .11), n=6)
        face(m, "sombre", [(0, 2.14, 6.0), (.35, 2.14, 5.45), (.85, 2.14, 5.5), (.55, 2.14, 4.95), (.75, 2.14, 4.35), (.15, 2.14, 4.6), (-.4, 2.14, 4.1), (-.45, 2.14, 4.85), (-.85, 2.14, 5.25), (-.35, 2.14, 5.4)], (0, 1, 0))
        m.bloc("violet", (0, 2.1, 5.05), (.45, .3, .5), n=9, bruit=.1)
        m.bloc("vert", (0, 2.38, 5.15), (.17, .09, .17), n=6)
        for p, d in (((.6, 2.15, 5.45), (.1, .5, .4)), ((-.6, 2.15, 4.4), (-.1, .5, -.3)), ((-.5, 2.15, 5.6), (-.3, .5, .3))):
            m.plaque("blanc", [V(p) + V((.2, 0, .1)), V(p) + V(d), V(p) - V((.2, 0, .1))], .07, normale=(0, 1, 0))
        # tentacules et tuyaux coupés qui sortent du haut
        with m.miroir():
            tube(m, "violet", [(.7, 1.6, 6.3), (1.05, 1.4, 7.1), (1.55, 1.2, 7.2), (1.75, 1.0, 6.85)], [.2, .15, .1, .04], n=6, cote=(0, 1, 0))
            tube(m, "gris", [(.45, 1.7, 6.3), (.55, 1.9, 7.0), (.85, 1.9, 7.3)], .17, n=8)
            anneau(m, "sombre", (.85, 1.9, 7.3), .17, .06, axe=(.7, 0, .7), nb=10)
    # ---------------------------------------------------------------- quatre pattes parasites en X
    for nom, x in (("PattesHautG", 1), ("PattesHautD", -1)):
        m.pivot(nom, (x * .9, 1.7, 5.8))
        with m.art(nom):
            patte(m, [(x * .9, 1.7, 5.8), (x * 2.7, 1.5, 7.9), (x * 4.15, 1.0, 7.65), (x * 4.55, .5, 5.95)], .34)
    for nom, x in (("PattesBasG", 1), ("PattesBasD", -1)):
        m.pivot(nom, (x * .9, 1.7, 4.6))
        with m.art(nom):
            patte(m, [(x * .9, 1.7, 4.6), (x * 2.75, 2.1, 4.95), (x * 3.95, 1.8, 3.55), (x * 3.85, 1.2, 1.9)], .32)
    # ---------------------------------------------------------------- ombilical sectionné
    m.pivot("Cable", (.3, 1.6, 3.85))
    with m.art("Cable"):
        pts = [V(p) for p in ((.3, 1.7, 4.0), (.55, 2.25, 3.2), (1.2, 2.4, 2.4), (1.75, 2.2, 1.9), (1.95, 1.9, 1.35))]
        tube(m, "sombre", pts, .2, n=8, cote=(0, 1, 0))
        for i in (1, 2, 3):
            tube(m, "orange", [pts[i] - (pts[i + 1] - pts[i - 1]).normalized() * .12, pts[i] + (pts[i + 1] - pts[i - 1]).normalized() * .12], .25, n=8, cote=(0, 1, 0))
        for d in ((.25, -.1, -.3), (-.05, .1, -.45), (.35, .15, -.1)):
            tube(m, "orange", [pts[-1], pts[-1] + V(d)], [.08, .04], n=5)


THEME = "poison"
COULEURS_EFFET = ((182, 255, 59), (107, 31, 168))
JEU = {"m1": "griffes", "allure": "glissant", "cone": {"variante": "jet", "effet": "poison"}, "charge": {"variante": "bond"}}
