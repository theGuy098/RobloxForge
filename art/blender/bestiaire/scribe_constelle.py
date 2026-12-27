"""Scribe constellé (fiche 134) : lettré des étoiles drapé de nuit, masque de lune, chapeau en croissant, plume-lance, pages en orbite."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "scribe_constelle", "Flottant", 7, 4700, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "nuit": {"hex": "#14183A", "matiere": "tissu"},
    "bleu": {"hex": "#2E3575", "matiere": "tissu"},
    "violet": {"hex": "#7C6BD6", "matiere": "tissu"},
    "parchemin": {"hex": "#E6D3A3", "matiere": "tissu"},
    "lune": {"hex": "#FFF7DA", "matiere": "peau"},
    "argent": {"hex": "#C9D2E8", "matiere": "plume"},
    "or": {"hex": "#D9B45A", "matiere": "metal"},
    "etoile": {"hex": "#FFF7DA", "matiere": "lueur"},
    "cyan": {"hex": "#6BF5FF", "matiere": "lueur"},
    "sombre": {"hex": "#14183A", "matiere": "peau"},
}


def robe_r(z):
    """Demi-largeurs (x, y) de la robe à la hauteur z."""
    P = [(.25, 1.45, 1.2), (1.0, 1.18, .98), (2.0, .92, .76), (2.9, .74, .6), (3.55, .86, .62), (3.95, .55, .48)]
    for (z0, a0, b0), (z1, a1, b1) in zip(P, P[1:]):
        if z <= z1:
            t = max(0, (z - z0) / (z1 - z0))
            return a0 + (a1 - a0) * t, b0 + (b1 - b0) * t
    return P[-1][1:]


def devant(x, z, d=.06):
    rx, ry = robe_r(z)
    return V((x, -ry * math.sqrt(max(0, 1 - (x / rx) ** 2)) - d, z))


def etoile(m, c, r, role="etoile", n=(0, -1, 0)):
    c, n = V(c), V(n).normalized()
    z = (V((0, 0, 1)) - n * n.z).normalized()
    x = z.cross(n)
    for k in range(4):
        a = k * math.pi / 2
        d, e = x * math.cos(a) + z * math.sin(a), x * math.cos(a + math.pi / 2) + z * math.sin(a + math.pi / 2)
        face(m, role, [c + n * .06, c + (d + e) * r * .28, c + d * r], n)
        face(m, role, [c + n * .06, c + d * r, c + (d - e) * r * .28], n)


def page(m, c, a, i):
    u = V((-math.sin(a), math.cos(a), .12 * (-1) ** i)).normalized()
    v = V((0, 0, 1)) - u * u.z
    n = u.cross(v.normalized()).normalized()
    v = v.normalized()
    pts = [c - u * .3 - v * .42, c + u * .3 - v * .4 + n * .07, c + u * .3 + v * .42, c - u * .3 + v * .4 + n * .09]
    m.plaque("parchemin", pts, .05)
    for k in (-.2, 0, .2):
        for s in (-1, 1):
            tube(m, "bleu", [c - u * .2 + v * k + n * .09 * s, c + u * (.18 - .08 * (k < 0)) + v * k + n * .09 * s], .022, n=3)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 2.6))
    m.pivot("Tete", (0, 0, 4.2))
    m.pivot2("Bras", (.8, 0, 3.55))
    with m.art("Corps"):
        zs = (.25, 1.0, 2.0, 2.9, 3.55, 3.95)
        L(m, [((0, 0, z), *robe_r(z)) for z in zs], lambda f: "bleu" if abs(f.c) < .35 else "nuit", n=16, debut="plat", fin="rond")
        # pans pointus du bas et liserés d'or
        for k in range(12):
            a = k / 12 * math.tau
            d = V((math.cos(a) * 1.45, math.sin(a) * 1.2, 0))
            t = V((-math.sin(a) * 1.45, math.cos(a) * 1.2, 0)) * .27
            pts = [d * .93 + t + V((0, 0, .5)), d * 1.04 + V((0, 0, .0)), d * .93 - t + V((0, 0, .5))]
            m.plaque("nuit" if k % 2 else "bleu", pts + [d * .86 + V((0, 0, .75))], .09)
            tube(m, "or", [p * 1.0 + d * .04 for p in pts], .045, n=3)
        for z, r in ((2.85, .075), (.85, .06)):
            rx, ry = robe_r(z)
            tube(m, "or", [(math.cos(t / 18 * math.tau) * (rx + .03), math.sin(t / 18 * math.tau) * (ry + .03), z) for t in range(19)], r, n=4, debut="rien", fin="rien")
        for s in (-1, 1):
            tube(m, "or", [devant(.14 * s, 2.85), devant(.3 * s, 1.9), devant(.46 * s, .9), devant(.62 * s, .35)], .045, n=3)
        # constellations en relief : douze étoiles reliées
        cons = [((0, 2.45), (-.12, 1.95), (.14, 1.5), (-.16, 1.1), (.05, .6)),
                ((-.45, 2.5), (-.66, 1.85), (-.55, 1.3), (-.88, .75)),
                ((.48, 2.2), (.72, 1.55), (.66, .65))]
        for trait in cons:
            pts = [devant(x, z, .08) for x, z in trait]
            tube(m, "cyan", pts, .022, n=3)
            for i, p in enumerate(pts):
                etoile(m, p + V((0, -.03, 0)), .17 if i % 2 == 0 else .12)
        for x, z in ((.35, 2.6), (-.25, 1.45), (.38, .95), (-.4, .55), (1.0, 1.2), (-.75, 2.2)):
            etoile(m, devant(x, z, .05), .08)
        # broche
        revolution(m, "or", [(.24, 0), (.18, .12), (0, .14)], n=8, axe=(0, -1, 0), centre=(0, -.62, 3.45))
        etoile(m, (0, -.77, 3.45), .17, "cyan")
        # étui à parchemins en demi-lune, au dos
        arc = [V((math.cos(math.radians(a)) * .95, .82, 2.95 + math.sin(math.radians(a)) * .65)) for a in (200, 235, 270, 305, 340)]
        m.loft([(p, r, r) for p, r in zip(arc, (.1, .26, .32, .26, .1))], "violet", n=8, cote=(0, 1, 0))
        for p, x in ((arc[1], -.25), (arc[2], 0), (arc[3], .25)):
            tube(m, "parchemin", [p, p + V((x, .1, .85))], .11, n=6)
            revolution(m, "or", [(.13, 0), (.13, .1), (0, .12)], n=6, axe=(x, .1, .85), centre=p + V((x, .1, .85)))
        tube(m, "or", arc, .05, n=4, cote=(0, 1, 0))
        # huit pages en orbite (rayon 2.4)
        for i, deg in enumerate((15, 55, 105, 145, 205, 250, 290, 335)):
            a = math.radians(deg)
            c = V((math.cos(a) * 2.4, math.sin(a) * 2.2, 2.9 + 1.0 * (i % 3) * .7 - .4 * (i % 2)))
            page(m, c, a, i)
    # ---------------------------------------------------------------- col, tête, chapeau
    with m.art("Tete"):
        # col haut et pointu, ouvert devant
        angs = [-58, -20, 20, 60, 90, 120, 160, 200, 238]
        bas = [V((math.cos(math.radians(a)) * .68, math.sin(math.radians(a)) * .56, 3.8)) for a in angs]
        top = [V((math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r * .8, z)) for a, r, z in
               zip(angs, (1.15, 1.45, 1.1, 1.05, .95, 1.05, 1.1, 1.45, 1.15), (4.0, 5.0, 4.5, 4.9, 4.6, 4.9, 4.5, 5.0, 4.0))]
        for i in range(len(angs) - 1):
            m.plaque("violet", [bas[i], bas[i + 1], top[i + 1], top[i]], .08)
        tube(m, "or", top, .065, n=4)
        L(m, [((0, 0, 3.75), .75, .62), ((0, 0, 4.05), .5, .45)], "or", n=12, debut="plat", fin="plat")
        # tête encapuchonnée et masque de lune
        L(m, [((0, .08, 4.15), .45, .42), ((0, .08, 4.55), .78, .7), ((0, .08, 5.05), .82, .72), ((0, .08, 5.5), .55, .5)], "nuit", n=12)
        c = V((0, -.42, 4.82))
        m.bloc("lune", c, (.66, .42, .72), n=16, k=2)

        def pose(x, z, d=.035):
            u, w = x / .66, (z - c.z) / .72
            return V((x, c.y - .42 * math.sqrt(max(0, 1 - u * u - w * w)) - d, z))
        # croissant doré qui borde la joue
        tube(m, "or", [pose(.6 * math.cos(math.radians(a)), c.z + .66 * math.sin(math.radians(a)), .02) for a in (80, 45, 10, -25, -60, -95)], [.02, .08, .11, .11, .08, .02], n=5, cote=(0, 1, 0))
        for s in (-1, 1):
            oeil_ = [(.1, 4.9), (.22, 5.02), (.4, 5.03), (.5, 4.93), (.36, 4.84), (.2, 4.83)]
            face(m, "sombre", [pose(s * x, z, .05) for x, z in oeil_], (0, -1, 0))
            face(m, "cyan", [pose(s * x, z, .08) for x, z in ((.19, 4.91), (.27, 4.98), (.39, 4.96), (.36, 4.88), (.26, 4.86))], (0, -1, 0))
            tube(m, "violet", [pose(s * .08, 5.11, .06), pose(s * .28, 5.19, .06), pose(s * .5, 5.11, .06)], [.035, .05, .02], n=4)
            etoile(m, pose(s * .36, 4.62, .05), .07, "cyan")
        tube(m, "parchemin", [pose(0, 4.95), pose(0, 4.66, .1)], [.03, .07], n=4)
        tube(m, "violet", [pose(-.16, 4.48), pose(0, 4.43), pose(.16, 4.48)], [.02, .045, .02], n=4)
        # chapeau : calotte, bord et grand croissant
        revolution(m, ["or", "bleu", "bleu", "or", "bleu", "bleu"], [(.0, 5.25), (.98, 5.26), (1.02, 5.36), (.68, 5.42), (.6, 5.6), (.34, 5.98), (0, 6.12)], n=12, centre=(0, .08, 0))
        angs = [math.radians(a) for a in (148, 180, 215, 250, 270, 290, 325, 360, 392)]
        arc = [V((math.cos(a) * .92, -.02, 6.55 + math.sin(a) * .72)) for a in angs]
        ep = (.02, .15, .24, .3, .32, .3, .24, .15, .02)
        m.loft([(p, r, r * .7) for p, r in zip(arc, ep)], "parchemin", n=8, cote=(0, 1, 0), debut="pointe", fin="pointe")
        tube(m, "or", [p + V((0, -r * .72, 0)) for p, r in zip(arc, ep)], .04, n=4, cote=(0, 1, 0))
        tube(m, "or", [(0, 0, 6.0), (0, 0, 6.35)], .13, n=6)
        etoile(m, (0, -.2, 6.68), .3)
        tube(m, "or", [(0, -.1, 5.9), (0, -.2, 6.45)], .035, n=4)
        etoile(m, (0, -.9, 5.5), .16)
    # ---------------------------------------------------------------- bras à manches évasées, mains gantées
    for s, c in ((1, "G"), (-1, "D")):
        S = lambda x, y, z: V((s * x, y, z))
        e, k, p = S(.78, 0, 3.55), S(1.32, -.05, 2.95), S(1.4, -.62, 3.0)
        with m.art("Bras" + c):
            L(m, [(e - S(.2, 0, 0), .3, .3), (k, .28, .28), (p, .42, .4)], "bleu", n=8, debut="rond", fin="plat")
            a = (p - k).normalized()
            revolution(m, "or", [(.36, -.1), (.47, 0), (.36, .06)], n=10, axe=a, centre=p)
    with m.art("BrasG"):
        main_ouverte(m, "violet", (1.42, -.72, 3.02), (.15, -.7, .5), (.2, -.2, -1), .26, ecart=.9, plie=.3)
        m.bloc("cyan", (1.5, -1.0, 3.6), (.15, .15, .15), n=8, k=1)
        etoile(m, (1.5, -1.17, 3.6), .3, "etoile")
    with m.art("BrasD"):
        # plume-lance aux barbes argentées
        a, b = V((-1.5, -.75, .8)), V((-1.7, -.75, 5.6))
        d = (b - a).normalized()
        tube(m, "or", [a, a.lerp(b, .5), b], [.08, .09, .05], n=6)
        m.loft([(a - d * .5, 0, 0), (a, .12, .12), (a + d * .15, .09, .09)], "cyan", n=4, debut="pointe")
        P = lambda t, x: a + d * t + V((x, 0, 0))
        g = [(2.6, 0), (3.0, -.36), (3.6, -.5), (4.3, -.42), (4.9, -.2), (5.3, 0)]
        dr = [(2.6, 0), (3.2, .3), (3.9, .4), (4.5, .34), (5.0, .18), (5.3, 0)]
        for bord in (g, dr):
            for i in range(5):
                q = [P(bord[i][0], 0), P(bord[i][0] + .12, bord[i][1]), P(bord[i + 1][0] + .12, bord[i + 1][1]), P(bord[i + 1][0], 0)]
                if i == 4:
                    q = q[:2] + q[3:]
                m.plaque("lune" if i % 2 else "argent", q, .09, normale=(0, -1, 0))
        tube(m, "cyan", [P(2.6, 0) + V((0, -.08, 0)), P(5.3, 0) + V((0, -.08, 0))], [.05, .02], n=4)
        poing(m, "violet", V((-1.53, -.75, 3.0)), d, (0, -1, 0), .27)


THEME = "astral"
COULEURS_EFFET = ((107, 245, 255), (255, 247, 218))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
