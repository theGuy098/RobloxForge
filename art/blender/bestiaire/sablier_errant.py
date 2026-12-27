"""Sablier errant (fiche 57) : sablier flottant entre deux plateaux hexagonaux, œil violet serti au col, mains de sable, engrenage au dos."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "sablier_errant", "Flottant", 6, 5200, "elite"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "laiton": {"hex": "#B5873C", "matiere": "metal"},
    "brun": {"hex": "#5B3A1E", "matiere": "bois"},
    "sable": {"hex": "#F2D58A", "matiere": "peau"},
    "sable_ombre": {"hex": "#D9B462", "matiere": "peau"},
    "verre": {"hex": "#A8E4EE", "matiere": "peau"},
    "reflet": {"hex": "#F4FEFF", "matiere": "peau"},
    "violet": {"hex": "#6A4C93", "matiere": "peau"},
    "iris": {"hex": "#B585E8", "matiere": "lueur"},
    "nuit": {"hex": "#24143A", "matiere": "peau"},
    "blanc": {"hex": "#FFF4D6", "matiere": "lueur"},
}
ZC = 3.0


def hexa(R, z, a0=0.0):
    return [V((R * math.cos(a0 + k * math.pi / 3), R * math.sin(a0 + k * math.pi / 3), z)) for k in range(6)]


def prisme(m, role, R0, z0, R1, z1):
    a, b = hexa(R0, z0), hexa(R1, z1)
    for i in range(6):
        j = (i + 1) % 6
        q = [a[i], a[j], b[j], b[i]]
        c = sum(q, V()) / 4
        face(m, role, q, (c.x, c.y, (R0 - R1) * (1 if z1 > z0 else -1)))
    face(m, role, a, (0, 0, -1))
    face(m, role, b, (0, 0, 1))


def plateau(m, z, s):
    """Plateau hexagonal sculpté : s = +1 le haut (vers le ciel), -1 le bas."""
    prisme(m, "laiton", 1.82, z - .12, 1.95, z)
    prisme(m, "brun", 1.78, z, 1.78, z + .2)
    prisme(m, "laiton", 1.95, z + .2, 1.82, z + .34)
    ze = z + .34 if s > 0 else z - .12
    dz = V((0, 0, .05 * s))
    for R in (1.45, .75):
        p = hexa(R, ze)
        tube(m, "brun", [v + dz for v in p] + [p[0] + dz], .07, n=3, debut="rien", fin="rien")
    for v in hexa(1.4, ze):
        tube(m, "brun", [V((0, 0, ze)) + dz, v + dz], .05, n=3)
    revolution(m, "laiton", [(.32, -.03), (.24, .1), (0, .13)], n=6, axe=(0, 0, s), centre=(0, 0, ze))
    # losanges gravés sur la tranche, inventés
    for k in range(6):
        a = math.pi / 6 + k * math.pi / 3
        n = V((math.cos(a), math.sin(a), 0))
        t = V((-n.y, n.x, 0))
        c = n * (1.78 * math.cos(math.pi / 6) + .02) + V((0, 0, z + .1))
        for o in (-.45, 0, .45):
            w = .14 if o else .22
            q = c + t * o
            face(m, "sable", [q - t * w, q + V((0, 0, .08)), q + t * w, q - V((0, 0, .08))], n)


def bulbe(m, prof, niveau):
    """Fiole de verre à facettes ; sous niveau(x, y) les facettes montrent le sable."""
    n = 10
    A = [[V((r * math.cos((k + .5 * (i % 2)) / n * math.tau), r * math.sin((k + .5 * (i % 2)) / n * math.tau), z)) for k in range(n)] for i, (r, z) in enumerate(prof)]
    for i in range(len(prof) - 1):
        for k in range(n):
            j = (k + 1) % n
            d = 0 if i % 2 == 0 else 1
            tris = ([A[i][k], A[i][j], A[i + 1][k]], [A[i][j], A[i + 1][j], A[i + 1][k]]) if not d else ([A[i][k], A[i][j], A[i + 1][j]], [A[i][k], A[i + 1][j], A[i + 1][k]])
            for t in tris:
                c = sum(t, V()) / 3
                role = "verre"
                if c.z < niveau(c.x, c.y):
                    role = "sable" if (k + i) % 3 else "sable_ombre"
                face(m, role, t, (c.x, c.y, 0))


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, ZC))
    m.pivot("Tete", (0, -.5, ZC))
    m.pivot2("Bras", (1.35, .1, 3.7))
    with m.art("Corps"):
        plateau(m, .14, -1)
        plateau(m, 5.5, 1)
        haut = [(.3, ZC), (.55, 3.3), (1.0, 3.75), (1.18, 4.25), (1.14, 4.75), (.82, 5.2), (.6, 5.5)]
        bas = [(.6, .48), (.82, .8), (1.14, 1.25), (1.18, 1.75), (1.0, 2.25), (.55, 2.7), (.3, ZC)]
        bulbe(m, haut, lambda x, y: 4.4 + .1 * math.sin(x * 3))
        bulbe(m, bas, lambda x, y: 2.3 - math.hypot(x, y * .35) * .82)
        for z, r in ((.52, .7), (5.46, .7), (ZC, .44)):
            revolution(m, "laiton", [(r - .12, -.1), (r, -.05), (r, .08), (r - .12, .12)], n=10, centre=(0, 0, z))
        # reflets sur le verre
        for z0, z1, r0, r1 in ((4.3, 4.9, 1.2, 1.08), (1.3, 1.95, 1.18, 1.19)):
            a = math.radians(232)
            d = V((math.cos(a), math.sin(a), 0))
            tube(m, "reflet", [d * r0 + V((0, 0, z0)), d * r1 + V((0, 0, z1))], [.03, .07], n=4)
        # filet de sable
        tube(m, "sable", [(0, -.34, ZC - .4), (0, -.62, 2.45), (0, -.8, 2.05)], [.04, .05, .07], n=4)
        # quatre colonnes torsadées
        for x in (-1.5, 1.5):
            for y in (-.55, .55):
                for ph in (0, math.pi):
                    pts = [V((x + .085 * math.cos(ph + i * .95), y + .085 * math.sin(ph + i * .95), .45 + i * 5.1 / 18)) for i in range(19)]
                    tube(m, "laiton" if ph == 0 else "brun", pts, .11, n=4)
                for z in (.55, 5.4):
                    revolution(m, "laiton", [(0, -.14), (.24, -.1), (.24, .1), (0, .14)], n=8, centre=(x, y, z))
        # grand engrenage au dos
        c = V((.85, 1.3, 3.2))
        revolution(m, "laiton", [(.86, -.15), (1.15, -.15), (1.15, .15), (.86, .15), (.86, -.15)], n=18, axe=(0, 1, 0), centre=c)
        for k in range(10):
            a = k / 10 * math.tau
            d = V((math.cos(a), 0, math.sin(a)))
            boite(m, "laiton", c + d * 1.3, (.34, .3, .36), haut=d, avant=(0, -1, 0), biseau=.12)
        for k in range(6):
            a = k / 6 * math.tau
            tube(m, "brun", [c, c + V((math.cos(a), 0, math.sin(a))) * .95], .11, n=5)
        revolution(m, ["brun", "laiton", "brun"], [(0, -.24), (.34, -.2), (.34, .2), (0, .24)], n=10, axe=(0, 1, 0), centre=c)
        tube(m, "brun", [(0, .2, ZC), c], .16, n=6)
    # ---------------------------------------------------------------- l'œil serti
    with m.art("Tete"):
        c = V((0, -.62, ZC))

        def amande(w, h, y, n=7):
            top = [V((w * (-1 + 2 * i / n), y, ZC + h * math.sin(math.pi * i / n))) for i in range(n + 1)]
            bot = [V((v.x, v.y, 2 * ZC - v.z)) for v in top]
            return top, bot
        revolution(m, "brun", [(0, -.55), (.46, -.3), (.52, .12), (0, .14)], n=10, axe=(0, -1, 0), centre=(0, -.4, ZC))
        top, bot = amande(.92, .58, -.82)
        face(m, "violet", top + bot[::-1][1:-1], (0, -1, 0))
        tube(m, "laiton", top, [.08, .14, .17, .19, .19, .17, .14, .08], n=6, cote=(0, 1, 0))
        tube(m, "laiton", bot, [.08, .12, .14, .15, .15, .14, .12, .08], n=6, cote=(0, 1, 0))
        tube(m, "brun", [v + V((0, .04, .2)) for v in top[1:-1]], [.05, .09, .1, .1, .09, .05], n=5, cote=(0, 1, 0))
        m.bloc("iris", (0, -.84, ZC), (.46, .14, .46), n=12, k=2)
        m.bloc("nuit", (0, -.97, ZC), (.11, .06, .36), n=8, k=2)
        m.bloc("blanc", (.18, -.99, ZC + .17), (.09, .04, .09), n=6)
    # ---------------------------------------------------------------- mains de sable
    for s, c in ((1, "G"), (-1, "D")):
        S = lambda x, y, z: V((s * x, y, z))
        with m.art("Bras" + c):
            pts = [S(1.05, .25, 3.85), S(1.75, .05, 3.95), S(2.25, -.3, 3.5), S(2.5, -.6, 2.85)]
            tube(m, "sable", pts, [.16, .27, .24, .3], n=8)
            p = pts[-1]
            d = V((s * .12, -.35, -1)).normalized()
            main_ouverte(m, "sable", p, d, (s * .5, -1, .1), .5, ongles="sable_ombre", ecart=1.0, plie=.45, doigts=4, longueur=1.15)
            for i, (q, dv, l) in enumerate(((pts[1], (s * .6, .2, 1), .75), (pts[2], (s * 1, .3, .6), .7), (pts[2], (s * .8, .2, -.1), .55), (pts[1], (s * .9, .1, .25), .5), (p, (s * 1, .2, .3), .5))):
                meche(m, "sable_ombre" if i % 2 else "sable", q, dv, l * .65, .19, .1, n=4)


THEME = "sable"
COULEURS_EFFET = ((242, 213, 138), (143, 227, 240))
JEU = {"m1": "griffes", "allure": "glissant", "cone": {"variante": "jet", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
