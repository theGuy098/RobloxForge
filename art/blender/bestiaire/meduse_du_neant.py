"""Méduse du néant (fiche 24, légendaire) : cloche à facettes, grand iris central, petits yeux cyan, couronne d'éclats, six rubans et filaments perlés."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "meduse_du_neant", "Flottant", 10, 7400, "légendaire"
ARTICULATIONS_EN_PLUS = {"Couronne": "Corps", "Fragments": "Corps"}
MATIERES = {
    "neant": {"hex": "#0B0716", "matiere": "cuir"},
    "pupille": {"hex": "#05030C", "matiere": "peau"},
    "abysse": {"hex": "#35195F", "matiere": "peau"},
    "cloche": {"hex": "#4E3284", "matiere": "peau"},
    "violet": {"hex": "#8B3DFF", "matiere": "cristal"},
    "rose": {"hex": "#FF4FD8", "matiere": "cristal"},
    "pale": {"hex": "#D8C9FF", "matiere": "cristal"},
    "iris": {"hex": "#FF4FD8", "matiere": "peau"},
    "cyan": {"hex": "#38FFE0", "matiere": "lueur"},
    "blanc": {"hex": "#FFFFFF", "matiere": "lueur"},
}

N = 32


def cercle(r, a, z, ry=None):
    return V((r * math.sin(a), -(ry or r) * math.cos(a), z))


def cloche(m):
    """Dôme à pans, bord festonné à huit lobes, dessous creux."""
    anneaux = [(.0, 9.05), (1.0, 8.95), (2.05, 8.55), (2.85, 7.85), (3.25, 7.05), (3.4, 6.35)]
    feston = lambda k: (0, .2, .34, .42)[min(k % 4, 4 - k % 4) % 4] if False else .46 * abs(math.sin(k / 4 * math.pi))
    n = 16
    A = []
    for i, (r, z) in enumerate(anneaux):
        A.append([cercle(r, (k + .0) / n * math.tau, z - (feston(k * 1) if i == len(anneaux) - 1 else 0)) for k in range(n)])
    # bord : 32 points pour les lobes arrondis
    bas = [cercle(3.42 - .12 * (1 - math.sin((k % 4) / 4 * math.pi)), k / N * math.tau, 6.35 - .55 * math.sin((k % 4) / 4 * math.pi)) for k in range(N)]
    haut = [A[-2][k // 2] if k % 2 == 0 else (A[-2][k // 2] + A[-2][(k // 2 + 1) % n]) / 2 for k in range(N)]
    for i in range(len(anneaux) - 2):
        for k in range(n):
            j = (k + 1) % n
            role = ("abysse", "cloche")[(i + k) % 2]
            vers = cercle(1, (k + .5) / n * math.tau, .7)
            if i:
                face(m, role, [A[i][k], A[i][j], A[i + 1][j]], vers)
            face(m, "cloche" if (i + k) % 3 == 0 else "abysse", [A[i][k], A[i + 1][j], A[i + 1][k]], vers)
    for k in range(N):
        j = (k + 1) % N
        vers = cercle(1, (k + .5) / N * math.tau, .2)
        role = ("abysse", "cloche")[(k // 2) % 2]
        face(m, role, [haut[k], haut[j], bas[j], bas[k]], vers)
        dedans = [cercle(2.6, k / N * math.tau, 6.5), cercle(2.6, j / N * math.tau, 6.5)]
        face(m, "neant", [bas[k], bas[j], dedans[1], dedans[0]], (0, 0, -1))
        face(m, "neant", [dedans[0], dedans[1], (0, 0, 7.6)], (0, 0, -1))
    tube(m, "violet", bas + [bas[0]], .14, n=5, cote=(0, 0, 1))
    tube(m, "neant", [cercle(3.3, k / N * math.tau, 6.55) for k in range(N + 1)], .2, n=5, cote=(0, 0, 1))
    for k in range(8):
        a = (k + .5) / 8 * math.tau
        m.corne("pale", [cercle(2.55, a, 6.35), cercle(2.45, a, 5.6), cercle(2.3, a, 4.9)], .3, n=4)


def iris(m):
    c = V((0, -2.72, 7.45))
    with m.art("Tete"):
        revolution(m, "neant", [(1.1, -.9), (1.45, -.35), (1.5, .1), (1.34, .42)], n=20, axe=(0, -1, 0), centre=c)
        revolution(m, "abysse", [(1.55, .02), (1.58, .42), (1.36, .55), (1.22, .42)], n=20, axe=(0, -1, 0), centre=c)
        E = lambda pr: [(a * .92, b * .92) for a, b in pr]
        for roles, prof in (("pale", [(1.22, .42), (1.1, .56)]), ("cyan", [(1.1, .56), (.9, .66)]), ("neant", [(.9, .66), (.8, .7)]), ("iris", [(.8, .7), (.66, .83)]),
                            ("pupille", [(.66, .83), (.42, .98), (.0, 1.04)])):
            revolution(m, roles, E(prof), n=20, axe=(0, -1, 0), centre=c)
        m.bloc("blanc", c + V((-.3, -1.02, .34)), (.22, .1, .24), n=8)
        m.bloc("blanc", c + V((.24, -.96, -.22)), (.08, .05, .08), n=6)
        # paupière basse et haute : deux bourrelets en amande
        for s in (1, -1):
            pts = [c + V((math.sin(a) * 1.68, -.32 + .12 * abs(math.sin(a)), math.cos(a) * 1.58 * s)) for a in [(-1.5 + 3.0 * i / 10) for i in range(11)]]
            tube(m, "neant", pts, [.08, .14, .19, .22, .24, .25, .24, .22, .19, .14, .08], n=6, cote=(0, 1, 0))


def petits_yeux(m):
    with m.art("Corps"):
        for ang, z, r in [(s * a, z, r) for s in (1, -1) for a, z, r in ((42, 6.9, .34), (72, 6.85, .4), (108, 6.85, .34), (148, 6.9, .28))] + [(180, 7.0, .3)]:
            a = math.radians(ang)
            d = cercle(1, a, 0).normalized()
            p = cercle(3.14, a, z)
            revolution(m, "neant", [(r * 1.55, -.3), (r * 1.45, .14), (r * 1.05, .2)], n=10, axe=d, centre=p)
            revolution(m, ["cyan", "cyan"], [(r * 1.05, .2), (r * .75, .36), (0, .44)], n=10, axe=d, centre=p)
            m.bloc("blanc", p + d * .44 + V((0, 0, r * .3)), (r * .25, r * .25, r * .25), n=5)


def eclat(m, role, c, h, r, d=(0, 0, 1), n=5):
    c, d = V(c), V(d).normalized()
    m.loft([(c - d * h * .4, .02, .02), (c, r, r), (c + d * h * .6, .01, .01)], role, n=n, debut="pointe", fin="pointe", cote=(1, 0, 0))


def couronne(m):
    m.pivot("Couronne", (0, 0, 9.3))
    with m.art("Couronne"):
        eclat(m, "pale", (0, -.2, 10.05), 2.0, .42)
        for k in range(7):
            a = (k + .5) / 7 * math.tau
            x, s = cercle(1.75, a, 0), math.sin(a)
            h = 1.55 if k % 2 == 0 else 1.15
            eclat(m, "violet" if k % 2 else "pale", cercle(1.75, a, 9.45 - .15 * (k % 2)), h, .3, (x.x * .18, x.y * .18, 1))
        for k in range(5):
            a = k / 5 * math.tau + .3
            eclat(m, "violet", cercle(2.5, a, 9.0), .7, .17, cercle(.3, a, 1))


def rubans(m):
    m.pivot2("Bras", (1.3, 0, 6.3))
    for c, s in (("G", 1), ("D", -1)):
        with m.art("Bras" + c):
            for a, lg, ph in ((28, 5.2, 0), (82, 5.6, 1.2), (148, 5.0, 2.2)):
                a = math.radians(a) * s
                d = cercle(1, a, 0).normalized()
                lat = V((-d.y, d.x, 0))
                pts = []
                for i in range(13):
                    t = i / 12
                    r = 1.75 + .55 * t + .42 * math.sin(t * 7.2 + ph) * t + (.55 * max(0, t - .75) * 4)
                    z = 6.35 - lg * t + .9 * max(0, t - .8) * 4 * t * .5
                    w = (.66 - .42 * t) if i < 12 else .02
                    pts.append((d * r + lat * s * .3 * math.sin(t * 5 + ph) + V((0, 0, z)), w, .13 * (1 - t * .6)))
                L(m, pts, lambda f: "violet" if f.t < .55 else ("cloche" if False else "rose") if f.t > .72 else "violet" if f.i % 2 else "rose", n=6, debut="rond", fin="pointe", cote=tuple(lat))
                tube(m, "pale", [p[0] + d * p[2] for p in pts[:8]], .04, n=4, cote=tuple(lat))


def filaments(m):
    with m.art("Corps"):
        L(m, [((0, 0, 7.0), 1.0, 1.0), ((0, 0, 5.8), .75, .75), ((0, 0, 4.6), .3, .3)], "neant", n=10, debut="rien", fin="pointe", cote=(1, 0, 0))
        for k in range(10):
            a = (k + .5) / 10 * math.tau
            r = 1.25 if k % 2 == 0 else .75
            bas = .2 + (k * 7 % 5) * .4
            pts = [cercle(r + .16 * math.sin(i * 1.5 + k), a + .08 * math.sin(i * 1.1 + k), 6.5 - (6.5 - bas) * i / 8) for i in range(9)]
            tube(m, "pale", pts, .06, n=4)
            for i in (4, 6, 8):
                m.bloc("cyan", pts[i], (.17, .17, .19) if i == 8 else (.11, .11, .12), n=6, axe=(0, 0, 1))


def fragments(m):
    m.pivot("Fragments", (0, 0, 6.0))
    with m.art("Fragments"):
        for x, y, z, r in ((4.6, -.4, 6.4, .55), (5.0, .8, 5.2, .34), (3.6, 2.8, 6.0, .42), (-4.7, -.2, 5.5, .52), (-5.0, .6, 6.8, .3), (-3.4, 2.8, 5.6, .45), (.6, 4.4, 6.3, .36),
                           (-3.3, -2.2, 4.9, .26), (3.4, -2.3, 4.7, .3)):
            m.bloc("abysse", (x, y, z), (r, r * .85, r * .95), n=6, bruit=.3, axe=(0, 0, 1), k=2)
            m.bloc("neant", (x + r * .7, y, z - r * .8), (r * .35, r * .35, r * .35), n=5, bruit=.3)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 6.6))
    m.pivot("Tete", (0, -2.0, 7.45))
    with m.art("Corps"):
        cloche(m)
    iris(m)
    petits_yeux(m)
    couronne(m)
    rubans(m)
    filaments(m)
    fragments(m)


THEME = "astral"
COULEURS_EFFET = ((139, 61, 255), (56, 255, 224))
JEU = {"m1": "tentacule", "allure": "glissant", "cone": {"variante": "rayon", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
