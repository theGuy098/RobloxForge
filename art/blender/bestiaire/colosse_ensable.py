"""Colosse ensablé (fiche 98) : statue royale animée, coiffe rayée, visage serein, bras de sable en tourbillon, grande épée-faucille."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "colosse_ensable", "Bipede", 8.5, 6700, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "gres": {"hex": "#CBA86A", "matiere": "pierre"},
    "ocre": {"hex": "#9C7A45", "matiere": "pierre"},
    "brun": {"hex": "#5E4A2E", "matiere": "pierre"},
    "email": {"hex": "#2A7C8C", "matiere": "metal"},
    "or": {"hex": "#E0B84A", "matiere": "metal"},
    "braise": {"hex": "#FFAA33", "matiere": "lueur"},
    "sable": {"hex": "#E6C682", "matiere": "pierre"},
}


def marque(m, role, c, w, h, n, haut=(0, 0, 1)):
    """Signe ou rayure plate posée sur une face."""
    c, n = V(c), V(n).normalized()
    z = V(haut) - n * V(haut).dot(n)
    z.normalize()
    x = z.cross(n)
    face(m, role, [c + x * a * w / 2 + z * b * h / 2 for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))], n)


def cube6(m, role, c, t, haut=(0, 0, 1), avant=(0, -1, 0), biseau=0.0):
    """Petit bloc à six faces (détail vu de loin)."""
    c, h, y = V(c), V(haut).normalized(), V(avant).normalized()
    x = h.cross(y).normalized()
    y = x.cross(h)
    w, p, z = (q / 2 for q in t)
    for a, b, d, ea, eb, ed in ((x, y, h, w, p, z), (y, h, x, p, z, w), (h, x, y, z, w, p)):
        for s in (-1, 1):
            face(m, role, [c + d * ed * s + a * ea * i + b * eb * j for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], d * s)


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 3.15)), ("Poitrine", (0, 0, 3.9)), ("Cou", (0, 0, 6.3)), ("Tete", (0, -.1, 6.65))):
        m.pivot(nom, p)
    # ---------------------------------------------------------------- torse fissuré et pectoral émaillé
    with m.art("Poitrine"):
        L(m, [((0, 0, 3.6), .82, .62), ((0, 0, 4.4), 1.05, .75), ((0, -.05, 5.4), 1.75, 1.0), ((0, 0, 6.1), 1.68, .9), ((0, 0, 6.45), .95, .65)],
          "gres", n=10, debut="plat", fin="plat", exposant=.75, bruit=.025)
        with m.miroir():
            boite(m, "gres", (.82, -.82, 5.3), (1.45, .5, 1.05), haut=(0, -.12, 1), biseau=.2)
            boite(m, "ocre", (.42, -.72, 4.45), (.72, .35, .45), biseau=.16)
            boite(m, "ocre", (.4, -.68, 3.95), (.68, .35, .42), biseau=.16)
        # large collier : trois rangs émail, or, émail
        for i, (role, rx, ry, z) in enumerate((("or", 1.02, .8, 6.42), ("email", 1.32, 1.0, 6.2), ("or", 1.55, 1.12, 5.98), ("email", 1.68, 1.18, 5.8))):
            L(m, [((0, -.04, z - .1), rx + .08, ry + .08), ((0, -.04, z + .13), rx - .12, ry - .12)], role, n=11, debut="plat", fin="plat")
        for k in range(-4, 5, 2):
            a = k * .2
            m.bloc("or" if k % 2 else "email", (1.7 * math.sin(a), -.04 - 1.22 * math.cos(a), 5.68), (.12, .1, .2), n=5, k=1)
        boite(m, "or", (0, -1.2, 5.3), (.62, .2, .62), haut=(1, 0, 1), biseau=.1)
        m.bloc("braise", (0, -1.33, 5.3), (.2, .1, .2), n=6, k=1)
        # fissures incandescentes d'où le sable coule
        for pts in ([(-1.45, -1.05, 5.55), (-1.0, -1.12, 5.15), (-1.15, -1.12, 4.85), (-.75, -.98, 4.55)],
                    [(.5, -1.1, 4.95), (.85, -1.12, 5.25), (1.3, -1.1, 5.1)], [(.1, -.95, 4.75), (-.1, -.93, 4.35), (.12, -.9, 3.85)]):
            tube(m, "brun", pts, .09, n=4)
            tube(m, "braise", [V(p) + V((0, -.06, 0)) for p in pts], .045, n=4)
        for x, y, z0, z1, r in ((-.75, -1.02, 4.55, 3.3, .16), (.85, -1.14, 5.15, 3.9, .11), (-1.3, -1.02, 5.0, 4.3, .09)):
            tube(m, "sable", [(x, y, z0), (x - .04, y - .12, (z0 + z1) / 2), (x, y - .14, z1)], [r * .7, r, r * .25], n=5)
            for k in range(2):
                m.bloc("sable", (x + .1 * (k - 1), y - .15, z1 - .2 - .22 * k), (.07, .07, .09), n=4, k=1)
        # dos : cartouche gravé de signes inventés
        boite(m, "ocre", (0, .95, 5.1), (1.15, .25, 2.0), biseau=.3)
        boite(m, "or", (0, 1.08, 5.1), (.82, .1, 1.62), biseau=.35)
        for z, x, w in ((5.65, 0, .5), (5.35, -.18, .16), (5.35, .18, .16), (5.05, 0, .42), (4.75, .14, .14), (4.75, -.14, .3), (4.5, 0, .5)):
            marque(m, "email", (x, 1.15, z), w, .12, (0, 1, 0))
        with m.miroir():
            boite(m, "ocre", (1.15, .72, 5.6), (.95, .5, 1.1), biseau=.2)
    # ---------------------------------------------------------------- bassin, ceinture, pagne de cinq dalles
    with m.art("Bassin"):
        L(m, [((0, 0, 2.75), .85, .62), ((0, 0, 3.3), 1.12, .78), ((0, 0, 3.75), .95, .66)], "ocre", n=10, debut="rond", fin="plat", exposant=.75)
        L(m, [((0, 0, 3.4), 1.22, .9), ((0, 0, 3.72), 1.12, .82)], "or", n=14, debut="plat", fin="plat", exposant=.75)
        boite(m, "email", (0, -.93, 3.56), (.6, .18, .52), biseau=.3)
        m.bloc("braise", (0, -1.05, 3.56), (.13, .08, .13), n=5, k=1)
        for x, y, av, w, h in ((0, -.9, (0, -1, 0), .82, 1.75), (-.82, -.78, (-.3, -1, 0), .72, 1.35), (.82, -.78, (.3, -1, 0), .72, 1.35),
                               (-.6, .8, (-.2, 1, 0), .9, 1.25), (.6, .8, (.2, 1, 0), .9, 1.25)):
            n = V(av).normalized()
            c = V((x, y, 3.4 - h / 2)) + n * .08
            boite(m, "email" if x == 0 else "gres", c, (w, .28, h), avant=n, biseau=.14)
            cube6(m, "or", c + V((0, 0, -h / 2 + .14)) + n * .1, (w + .06, .2, .24), avant=n, biseau=.06)
            for k in range(3):
                marque(m, "or" if x == 0 else "email", c + V((0, 0, h * .22 - k * h * .22)) + n * .16, w * (.62 - .1 * k), .11, n)
    # ---------------------------------------------------------------- cou, visage serein, coiffe rayée
    with m.art("Cou"):
        L(m, [((0, 0, 6.3), .48, .48), ((0, -.1, 6.75), .46, .46)], "ocre", n=8, debut="rien", fin="rien")
    with m.art("Tete"):
        L(m, [((0, -.15, 6.62), .42, .45), ((0, -.22, 6.92), .68, .66), ((0, -.2, 7.5), .82, .74), ((0, -.15, 8.05), .76, .72), ((0, -.1, 8.3), .5, .5)],
          "gres", n=10, debut="plat", fin="rond", exposant=.72)
        yf = -.93
        # nez droit, lèvres calmes, barbe royale annelée
        m.loft([((0, yf - .02, 7.78), .1, .08), ((0, yf - .17, 7.32), .17, .14), ((0, yf - .08, 7.22), .12, .08)], "gres", n=6, debut="plat", fin="plat")
        cube6(m, "ocre", (0, yf - .03, 7.02), (.5, .12, .1), biseau=.03)
        cube6(m, "brun", (0, yf - .04, 6.94), (.44, .08, .05), biseau=.01)
        cube6(m, "ocre", (0, yf - .01, 6.87), (.34, .1, .08), biseau=.03)
        boite(m, "or", (0, -1.02, 6.25), (.42, .3, .95), haut=(0, .22, 1), biseau=.12)
        for i in range(3):
            marque(m, "email", (0, -1.26 + i * .06, 5.99 + i * .27), .46, .12, (0, -1, .22))
        with m.miroir():
            # yeux en amande incandescents, cernés d'émail, sourcil long et droit
            face(m, "email", [(.12, yf - .02, 7.46), (.38, yf - .03, 7.38), (.74, -.83, 7.52), (.9, -.7, 7.58), (.66, -.85, 7.7), (.38, yf - .02, 7.72)], (.15, -1, 0))
            face(m, "braise", [(.19, yf - .06, 7.52), (.4, yf - .07, 7.45), (.64, -.93, 7.55), (.42, yf - .06, 7.66)], (.1, -1, 0))
            tube(m, "email", [(.1, yf - .05, 7.83), (.42, yf - .07, 7.9), (.82, -.78, 7.82)], [.06, .07, .04], n=4)
        # nemès : bandeau d'or, calotte, ailes évasées rayées, pans sur la poitrine
        L(m, [((0, -.18, 7.98), .9, .85), ((0, -.18, 8.18), .93, .88)], "or", n=12, debut="plat", fin="plat", exposant=.72)
        L(m, [((0, -.05, 8.14), .93, .86), ((0, .05, 8.45), .86, .8), ((0, .1, 8.72), .55, .55)], "email", n=12, debut="rien", fin="rond", exposant=.8)
        for x in (-.42, 0, .42):
            tube(m, "or", [(x, -.88, 8.2), (x, -.72, 8.55), (x, -.25, 8.86), (x, .45, 8.75), (x * 1.2, .9, 8.2)], .09, n=4)
        z = [8.3, 8.0, 7.7, 7.4, 7.1, 6.8, 6.5]
        w = [.95, 1.14, 1.32, 1.48, 1.62, 1.74, 1.66]
        for i in range(6):
            role = "email" if i % 2 == 0 else "or"
            L(m, [((0, .3, z[i]), w[i], .48), ((0, .3, z[i + 1]), w[i + 1], .48)], role, n=10, debut="plat", fin="plat", exposant=.45)
        with m.miroir():
            boite(m, "or", (.98, -.95, 6.2), (.5, .24, 1.35), haut=(0, .42, 1), biseau=.1)
            for i in range(3):
                marque(m, "email", (.98, -1.22 + i * .15, 5.85 + i * .36), .5, .17, (0, -1, .42))
        L(m, [((0, .75, 6.6), .7, .3), ((0, .95, 6.0), .32, .25), ((0, 1.05, 5.55), .26, .22)], "or", n=8)
        # uræus
        tube(m, "or", [(0, -1.05, 8.05), (0, -1.2, 8.35), (0, -1.12, 8.65), (0, -1.22, 8.82)], [.1, .13, .15, .08], n=6)
        m.bloc("braise", (0, -1.3, 8.8), (.08, .08, .08), n=5, k=1)
    # ---------------------------------------------------------------- épaules (dalles larges)
    with m.miroir():
        with m.art("EpauleG"):
            boite(m, "ocre", (2.15, 0, 6.15), (1.45, 1.75, .75), haut=(.3, 0, 1), biseau=.3)
            boite(m, "or", (2.3, 0, 5.82), (1.3, 1.85, .2), haut=(.3, 0, 1), biseau=.08)
            boite(m, "gres", (2.2, 0, 6.6), (.95, 1.25, .32), haut=(.3, 0, 1), biseau=.14)
            m.bloc("email", (2.35, -.93, 6.15), (.26, .12, .26), n=6)
    # ---------------------------------------------------------------- bras droit de pierre et épée-faucille
    e, k, p = V((-2.15, 0, 5.9)), V((-2.65, -.05, 4.75)), V((-2.85, -.75, 3.75))
    bras(m, "D", e, k, p, (.55, .46, .48), ("gres", "gres"))
    with m.art("CoudeD"):
        a = (p - k).normalized()
        revolution(m, ["or", "email", "or"], [(.55, 0), (.68, .15), (.66, .72), (.56, .9)], n=10, axe=a, centre=k + a * .35)
        m.bloc("ocre", k, (.5, .5, .5), n=7, bruit=.08)
    with m.art("EpauleD"):
        a = (k - e).normalized()
        revolution(m, "or", [(.56, 0), (.66, .1), (.54, .25)], n=10, axe=a, centre=e + a * .65)
    with m.art("MainD"):
        axe = V((0, -.28, 1)).normalized()
        poing(m, "gres", p, axe, p - k, .55)
        tube(m, "brun", [p - axe * .8, p + axe * .75], .17, n=8)
        for t in (-.55, -.25, .55):
            tube(m, "or", [p + axe * (t - .05), p + axe * (t + .07)], .2, n=8)
        m.bloc("or", p - axe * .92, (.25, .25, .25), n=7)
        cube6(m, "or", p + axe * .82, (.4, .8, .24), haut=axe, biseau=.1)
        # lame en faucille : talon droit puis grand croissant, plat vu de côté, un peu tourné vers l'extérieur
        P = lambda av, h: p + V((-.12 * max(0, h - 1.5) * .3, -av, h))
        dos = [(.25, .9), (.45, 1.9), (.2, 2.6), (.05, 3.4), (.35, 4.3), (1.15, 4.85), (2.15, 4.75), (2.8, 4.1)]
        fil = [(.62, .9), (.85, 1.85), (.75, 2.5), (.7, 3.2), (.95, 3.8), (1.45, 4.15), (2.05, 4.15), (2.8, 4.05)]
        for i in range(len(dos) - 1):
            q = [P(*dos[i]), P(*dos[i + 1]), P(*fil[i + 1]), P(*fil[i])]
            m.plaque("or", q if i < len(dos) - 2 else q[:3], .2, normale=(1, 0, 0))
        tube(m, "brun", [P(*q) for q in dos], [.15] * 7 + [.02], n=5)
        for av, h in ((.42, 1.35), (.5, 2.0), (.4, 2.65), (.38, 3.3), (.66, 3.95), (1.3, 4.5), (2.05, 4.45)):
            for s in (-.13, .13):
                marque(m, "brun", P(av, h) + V((s, 0, 0)), .16, .24, (s, 0, 0), haut=(0, -.4, 1))
    # ---------------------------------------------------------------- bras gauche brisé : tourbillon de sable
    e, k, p = V((2.15, 0, 5.85)), V((2.8, -.05, 4.7)), V((3.05, -.45, 3.5))
    for n, q in (("Epaule", e), ("Coude", k), ("Main", p)):
        m.pivot(n + "G", q)
    with m.art("EpauleG"):
        L(m, [((2.05, 0, 6.0), .58, .58), ((2.35, 0, 5.5), .5, .5)], "gres", n=7, debut="rien", fin="plat", bruit=.16)

    def cube(c, t, i):
        a = i * .9
        boite(m, ("gres", "sable", "ocre")[i % 3], c, (t, t, t), haut=(math.sin(a) * .5, math.cos(a) * .4, 1), avant=(math.sin(a), -math.cos(a), 0), biseau=.24)

    def spire(a, b, t0, t1, r0, r1, tours, ep):
        pts = []
        for i in range(9):
            s = i / 8
            th = (t0 + (t1 - t0) * s) * math.tau * tours
            r = r0 + (r1 - r0) * s
            pts.append(a.lerp(b, s) + V((math.cos(th) * r, math.sin(th) * r, 0)))
        tube(m, "sable", pts, [ep * .3] + [ep] * 7 + [ep * .3], n=5)
        return pts
    with m.art("EpauleG"):
        L(m, [((2.35, 0, 5.5), .32, .32), ((2.8, -.05, 4.7), .3, .3)], "sable", n=7, bruit=.2)
        spire(V((2.35, 0, 5.5)), k, 0, 1, .5, .55, 1.3, .13)
        for i, c in enumerate(((2.95, -.45, 5.3), (2.35, .45, 4.95))):
            cube(V(c), .55 - .07 * i, i)
    with m.art("CoudeG"):
        L(m, [((2.8, -.05, 4.75), .34, .34), ((2.95, -.25, 4.1), .48, .48), ((3.05, -.45, 3.45), .36, .36)], "sable", n=8, bruit=.22)
        spire(k, p, .2, 1.2, .55, .72, 1.6, .15)
        for i, c in enumerate(((3.45, -.35, 4.5), (2.5, -.7, 4.05), (3.5, .2, 3.85))):
            cube(V(c), .6, i + 2)
    with m.art("MainG"):
        L(m, [((3.05, -.45, 3.55), .4, .4), ((3.1, -.55, 2.85), .66, .66), ((3.05, -.55, 2.2), .36, .36), ((2.95, -.5, 1.65), .04, .04)], "sable", n=9, bruit=.2)
        spire(p, V((2.95, -.5, 1.9)), 0, 1, .85, .25, 2.0, .15)
        for i, c in enumerate(((3.75, -.7, 3.1), (2.55, -1.05, 2.75), (3.45, -.15, 2.2))):
            cube(V(c), .58 - .08 * i, i + 5)
        for i in range(4):
            a = i * 2.4
            m.bloc("sable", (3.0 + .7 * math.cos(a), -.5 + .7 * math.sin(a), 1.4 + .34 * i), (.11, .11, .11), n=4, k=1)
        m.bloc("braise", (3.1, -1.2, 2.9), (.16, .14, .16), n=6)
    # ---------------------------------------------------------------- jambes : blocs ébréchés
    for s, c in ((1, "G"), (-1, "D")):
        S = lambda x, y, z: V((s * x, y, z))
        h, g, pc = S(.85, 0, 2.95), S(1.05, -.1, 1.7), S(1.15, 0, .55)
        for n, q in (("Hanche", h), ("Genou", g), ("Pied", pc)):
            m.pivot(n + c, q)
        with m.art("Hanche" + c):
            L(m, [(h + V((0, 0, .15)), .55, .55), (g, .5, .52)], "gres", n=8, debut="rond", fin="rond", bruit=.05, exposant=.7)
            boite(m, "ocre", h.lerp(g, .5) + S(.12, -.35, 0), (.8, .55, .75), haut=(s * -.15, 0, 1), biseau=.18)
        with m.art("Genou" + c):
            boite(m, "or", g + V((0, -.4, 0)), (.75, .45, .55), biseau=.3)
            L(m, [(g, .56, .6), (g.lerp(pc, .45), .72, .75), (pc, .55, .6)], "ocre", n=7, debut="rond", fin="plat", bruit=.07, exposant=.7)
            boite(m, "gres", g.lerp(pc, .55) + V((0, -.62, 0)), (.75, .35, .85), biseau=.16)
            tube(m, "brun", [g.lerp(pc, .15) + S(.3, -.6, 0), g.lerp(pc, .4) + S(.05, -.75, 0), g.lerp(pc, .7) + S(.22, -.8, 0)], .06, n=4)
            m.bloc("brun", g.lerp(pc, .5) + S(.6, -.35, 0), (.25, .25, .3), n=5, bruit=.15)
        with m.art("Pied" + c):
            boite(m, "gres", S(1.18, -.25, .35), (1.4, 1.7, .7), biseau=.2)
            for i in range(3):
                boite(m, "ocre", S(1.18 + (i - 1) * .44, -1.18, .22), (.38, .34, .42), biseau=.1)
            cube6(m, "or", S(1.18, -.15, .74), (1.25, 1.0, .18), biseau=.06)


THEME = "sable"
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "tourbillon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
