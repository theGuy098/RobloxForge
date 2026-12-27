"""La tisseuse de rêves (fiche 41) : grande dame marionnettiste à six bras de poupée, masque fendu, couronne, croix de fils, trois masques et lit à baldaquin flottant."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "tisseuse_de_reves", "Flottant", 13, 10000, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "nuit": {"hex": "#2B1842", "matiere": "tissu"},
    "violet": {"hex": "#6D3FA0", "matiere": "tissu"},
    "rose": {"hex": "#F2C9E8", "matiere": "peau"},
    "masque": {"hex": "#FBEAF4", "matiere": "peau"},
    "cramoisi": {"hex": "#B01E4F", "matiere": "tissu"},
    "or": {"hex": "#E0B545", "matiere": "metal"},
    "bois": {"hex": "#8A5A35", "matiere": "bois"},
    "cheveux": {"hex": "#3A1F52", "matiere": "poil"},
    "jaune": {"hex": "#FFE27A", "matiere": "peau"},
    "bleu_pale": {"hex": "#BFD9EC", "matiere": "peau"},
    "noir": {"hex": "#140B1F", "matiere": "peau"},
    "linge": {"hex": "#C9B8D8", "matiere": "tissu"},
    "fil_or": {"hex": "#FFE27A", "matiere": "lueur"},
    "fil_eau": {"hex": "#5FE1E6", "matiere": "lueur"},
}


def decal(m, role, pts, d=.05, y0=-4.0):
    """Polygone plaqué sur la face avant déjà sculptée : pts = [(x, z)]."""
    q = []
    for x, z in pts:
        t = sur_peau(m, (x, y0, z), (0, 1, 0))
        q.append(t[0] + V((0, -d, 0)) if t else V((x, -.9, z)))
    face(m, role, q, (0, -1, 0))
    return q


def trait(m, role, pts, r, d=.07, y0=-4.0):
    q = []
    for x, z in pts:
        t = sur_peau(m, (x, y0, z), (0, 1, 0))
        q.append(t[0] + V((0, -d, 0)) if t else V((x, -.9, z)))
    tube(m, role, q, r, n=4, cote=(0, 1, 0))


def petit_masque(m, c, role, humeur, w=.72, h=.95, n=(0, -1, 0)):
    """Masque de théâtre : coque bombée, yeux et bouche en creux. humeur = joie, colere, pleurs."""
    c, n = V(c), V(n).normalized()
    x = n.cross(V((0, 0, 1))).normalized()
    if x.x < 0:
        x = -x
    z = V((0, 0, 1))
    P = lambda u, v, d=0.0: c + x * u * w + z * v * h + n * (.34 * (1 - .6 * u * u - .4 * v * v) + d)
    bord = [(0, -1), (.6, -.78), (.95, -.2), (1, .45), (.65, .92), (0, 1), (-.65, .92), (-1, .45), (-.95, -.2), (-.6, -.78)]
    mil = [(u * .55, v * .55) for u, v in bord]
    for i in range(10):
        j = (i + 1) % 10
        face(m, role, [P(*bord[i]), P(*bord[j]), P(*mil[j]), P(*mil[i])], n)
        face(m, role, [P(0, 0), P(*mil[i]), P(*mil[j])], n)
        face(m, role, [P(*bord[i]), P(*bord[j]), c - n * .1], -n)
    for s in (-1, 1):
        if humeur == "joie":
            oe = [(.14, .26), (.36, .48), (.62, .26), (.38, .36)]
        elif humeur == "colere":
            oe = [(.12, .2), (.66, .48), (.56, .22), (.3, .12)]
        else:
            oe = [(.12, .46), (.3, .42), (.66, .2), (.34, .18)]
        face(m, "noir", [P(s * u, v, .05) for u, v in oe], n)
        if humeur == "pleurs":
            tube(m, "fil_eau", [P(s * .42, .12, .08), P(s * .46, -.22, .08), P(s * .5, -.5, .08)], [.05, .08, .03], n=4)
        if humeur == "colere":
            tube(m, "cramoisi", [P(s * .08, .36, .1), P(s * .68, .66, .08)], [.08, .04], n=4)
    bouche = [(-.55, -.25), (0, -.35), (.55, -.25), (.3, -.62), (0, -.7), (-.3, -.62)] if humeur == "joie" else [(-.48, -.62), (-.22, -.36), (.22, -.36), (.48, -.62), (0, -.5)]
    face(m, "noir", [P(u, v, .07) for u, v in bouche], n)


def croix(m, p, incl):
    """Croix de marionnettiste tenue dans la main : deux barres de bois vues de face."""
    a = V((math.cos(incl), -.18, math.sin(incl))).normalized()
    b = V((-math.sin(incl), -.12, math.cos(incl))).normalized()
    for d, l in ((a, 1.0), (b, .75)):
        boite(m, "bois", p, (.24, .24, l * 2), haut=d, avant=(0, -1, 0), biseau=.15)
        for s in (-1, 1):
            boite(m, "or", p + d * s * l * .88, (.3, .3, .15), haut=d, avant=(0, -1, 0), biseau=.1)
    return [p + a * .85, p - a * .85, p - b * .65]


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 6.6))
    m.pivot("Tete", (0, 0, 9.2))
    m.pivot2("Bras", (.95, .1, 8.5))
    with m.art("Corps"):
        # robe : cloche à plis, devant cramoisi, deux étages de volants effilochés
        L(m, [((0, 0, .9), 2.3, 1.9), ((0, 0, 2.6), 2.0, 1.65), ((0, 0, 4.6), 1.45, 1.2), ((0, 0, 6.2), .82, .66), ((0, 0, 6.9), .68, .54)],
          lambda f: "violet" if int((f.c + 4) * 5) % 2 else "nuit", n=20, debut="plat", fin="plat")

        def volant(z, rx, ry, L_, nb, role, ph=0.0, sortie=.45):
            for k in range(nb):
                a = (k + ph) / nb * math.tau
                d = V((math.cos(a), math.sin(a), 0))
                t = V((-d.y * rx, d.x * ry, 0)) * (math.pi / nb) * 1.18
                o = V((d.x * rx, d.y * ry, z))
                bout = V((d.x * (rx + sortie), d.y * (ry + sortie), z - L_ * (1.0 if k % 2 else .72)))
                mi = o.lerp(bout, .55) + d * .12
                m.plaque(role, [o - t, o + t, mi + t * .7, bout, mi - t * .7], .09)
        volant(2.1, 2.1, 1.75, 2.1, 14, "nuit", 0, .65)
        volant(2.5, 2.05, 1.7, 1.6, 14, "violet", .5, .5)
        volant(4.5, 1.5, 1.24, 2.0, 12, "violet", 0, .55)
        volant(6.3, .85, .7, 1.7, 10, "nuit", .5, .7)
        # pan cramoisi en pointes
        pan = [(-.45, 6.5, -.72), (.45, 6.5, -.72), (1.0, 4.2, -1.72), (.7, 2.9, -2.1), (.35, 3.45, -2.05), (0, 2.3, -2.3), (-.35, 3.45, -2.05), (-.7, 2.9, -2.1), (-1.0, 4.2, -1.72)]
        m.plaque("cramoisi", [V((x, y, z)) for x, z, y in pan], .1, normale=(0, -1, .25))
        tube(m, "or", [(0, -.76, 6.5), (0, -1.5, 4.4), (0, -2.38, 2.35)], [.05, .06, .03], n=4)
        # ceinture et corsage lacé
        L(m, [((0, 0, 6.55), .9, .72), ((0, 0, 6.85), .82, .66)], "or", n=16, debut="plat", fin="plat")
        L(m, [((0, 0, 6.75), .74, .58), ((0, -.02, 7.4), .66, .52), ((0, -.05, 8.3), 1.05, .72), ((0, 0, 8.75), .92, .58)], "violet", n=16, debut="plat", fin="plat")
        L(m, [((0, 0, 8.7), .9, .56), ((0, 0, 9.05), .55, .4), ((0, 0, 9.3), .28, .26)], "rose", n=12, debut="rien", fin="rien")
        trait(m, "or", [(-1.0, 8.6), (-.5, 8.72), (0, 8.25), (.5, 8.72), (1.0, 8.6)], .07)
        for i in range(4):
            z = 6.95 + i * .34
            trait(m, "or", [(-.27, z), (0, z + .17), (.27, z + .34)], .045)
            trait(m, "or", [(.27, z), (0, z + .17), (-.27, z + .34)], .045)
        for s in (-1, 1):
            trait(m, "or", [(s * .36, 6.85), (s * .34, 7.6), (s * .5, 8.55)], .05)
            m.bloc("violet", (s * 1.0, .02, 8.55), (.5, .45, .45), n=10, k=2)
            tube(m, "or", [(s * .9, -.38, 8.2), (s * 1.3, -.32, 8.4), (s * 1.42, .02, 8.7)], .06, n=4)
        tube(m, "nuit", [(math.cos(t / 12 * math.tau) * .34, math.sin(t / 12 * math.tau) * .31, 9.22) for t in range(13)], .11, n=4, debut="rien", fin="rien")
        revolution(m, "cramoisi", [(.16, 0), (.11, .1), (0, .13)], n=8, axe=(0, -1, 0), centre=(0, -.38, 9.18))
        # -------------------------------------------------- trois masques flottants
        petit_masque(m, (-2.55, .3, 12.0), "jaune", "joie")
        petit_masque(m, (2.55, .3, 12.05), "rose", "colere")
        petit_masque(m, (2.75, .7, 9.95), "bleu_pale", "pleurs", .62, .82)
        # et leurs doubles cousus au dos
        petit_masque(m, (0, .75, 7.8), "rose", "colere", .5, .65, (0, 1, 0))
        petit_masque(m, (-.9, 1.55, 5.6), "jaune", "joie", .55, .7, (-.35, 1, 0))
        petit_masque(m, (.9, 1.55, 5.6), "bleu_pale", "pleurs", .55, .7, (.35, 1, 0))
        # -------------------------------------------------- trône-lit à baldaquin brisé, flottant derrière
        cx, cy = 2.3, 3.2
        boite(m, "bois", (cx, cy, 2.9), (4.0, 2.3, .55), biseau=.15)
        boite(m, "linge", (cx, cy, 3.4), (3.7, 2.05, .5), biseau=.3)
        boite(m, "violet", (cx - .55, cy - .02, 3.62), (2.4, 2.2, .3), biseau=.25)
        boite(m, "masque", (cx + 1.3, cy, 3.85), (.8, 1.5, .4), biseau=.35)
        boite(m, "bois", (cx + 2.0, cy, 4.1), (.3, 2.3, 2.0), biseau=.15)
        boite(m, "cramoisi", (cx + 1.82, cy, 4.3), (.15, 1.7, 1.2), biseau=.15)
        for dx, dy, h in ((-1.9, -1.05, 6.0), (1.95, -1.05, 8.1), (-1.9, 1.05, 8.1), (1.95, 1.05, 8.1)):
            tube(m, "bois", [(cx + dx, cy + dy, 2.0), (cx + dx, cy + dy, h)], .15, n=6)
            m.bloc("or", (cx + dx, cy + dy, h + .12), (.24, .24, .24), n=6, k=1)
        for dy in (-1.05, 1.05):
            tube(m, "bois", [(cx + (.2 if dy < 0 else -1.9), cy + dy, 7.95), (cx + 1.95, cy + dy, 7.95)], .13, n=5)
        for dx in (-1.9, 1.95):
            tube(m, "bois", [(cx + dx, cy - 1.05, 7.95 if dx > 0 else 5.9), (cx + dx, cy + 1.05, 7.95)], .13, n=5)
        boite(m, "violet", (cx + .2, cy + .2, 8.15), (3.6, 1.8, .22), biseau=.3)
        for i in range(7):
            x = cx - 1.5 + i * .55
            face(m, "cramoisi", [(x - .3, cy + 1.08, 8.0), (x + .3, cy + 1.08, 8.0), (x, cy + 1.08, 7.4 - .2 * (i % 2))], (0, -1, 0))
        for x in (cx - 1.65, cx + 1.65):
            for k in range(3):
                m.plaque("violet", [(x + .18 * k - .3, cy + 1.0, 7.9), (x + .18 * k, cy + 1.0, 7.9), (x + .2 * k - .05, cy + 1.0, 4.2 + .4 * k)], .08, normale=(0, -1, 0))
    # ---------------------------------------------------------------- tête : visage de porcelaine fendu
    with m.art("Tete"):
        L(m, [((0, 0, 9.1), .25, .25), ((0, 0, 9.75), .27, .27)], "rose", n=8, debut="rien", fin="rien")
        L(m, [((0, -.05, 9.55), .34, .34), ((0, -.1, 9.9), .72, .66), ((0, -.08, 10.45), .98, .82), ((0, -.05, 11.0), .96, .82), ((0, 0, 11.45), .62, .56)],
          "masque", n=18, debut="rond", fin="rond")
        # moitié peinte (à sa gauche)
        decal(m, "cramoisi", [(.1, 10.95), (.45, 11.1), (.82, 10.9), (.55, 10.82), (.3, 10.86)], .04)
        decal(m, "cramoisi", [(.66, 10.82), (.86, 10.75), (.82, 10.2), (.62, 9.98), (.72, 10.35)], .04)
        decal(m, "jaune", [(.12, 11.15), (.42, 11.4), (.66, 11.2), (.4, 11.24)], .04)
        trait(m, "or", [(.03, 11.5), (.14, 11.05), (.04, 10.7), (.16, 10.35)], .03)
        trait(m, "or", [(.55, 10.05), (.44, 9.95), (.5, 10.15)], .035)
        for s in (-1, 1):
            decal(m, "noir", [(s * .12, 10.46), (s * .26, 10.72), (s * .52, 10.82), (s * .74, 10.68), (s * .6, 10.38), (s * .32, 10.3)], .07)
            trait(m, "cheveux", [(s * .11, 10.53), (s * .28, 10.79), (s * .55, 10.89), (s * .8, 10.73)], .045, .1)
            trait(m, "cheveux", [(s * .15, 10.94), (s * .4, 11.04), (s * .68, 10.96)], .028, .08)
        trait(m, "cramoisi", [(.42, 10.35), (.44, 10.08), (.4, 9.85)], .045, .08)
        trait(m, "rose", [(0, 10.6), (0, 10.2)], .06, .05)
        decal(m, "cramoisi", [(-.24, 9.92), (-.1, 10.01), (0, 9.96), (.1, 10.01), (.24, 9.92), (0, 9.77)], .07)
        trait(m, "noir", [(-.22, 9.91), (0, 9.9), (.22, 9.91)], .02, .1)
        # cheveux : bandeaux, chignons et boucles d'oreilles
        L(m, [((0, .38, 10.3), .92, .7), ((0, .34, 11.05), 1.14, .82), ((0, .18, 11.6), .86, .72), ((0, .1, 11.85), .45, .4)], "cheveux", n=14)
        m.bloc("cheveux", (0, .75, 11.9), (.78, .7, .65), n=12, k=2)
        for s in (-1, 1):
            tube(m, "cheveux", [(s * .02, -.78, 11.52), (s * .55, -.7, 11.36), (s * .92, -.42, 10.9), (s * 1.02, -.15, 10.3), (s * .88, .05, 9.8)], [.12, .2, .2, .18, .07], n=6)
            m.bloc("cheveux", (s * 1.02, .3, 10.3), (.4, .42, .45), n=8)
            m.bloc("or", (s * 1.07, -.2, 10.05), (.13, .13, .13), n=6)
            m.bloc("cramoisi", (s * 1.07, -.2, 9.75), (.13, .1, .22), n=6)
        # couronne
        rx, ry, cy = .95, .82, -.02
        anneau_ = lambda a, z, k=1.0: V((math.cos(a) * rx * k, cy + math.sin(a) * ry * k, z))
        for z, r in ((11.5, .1), (11.78, .07)):
            tube(m, "or", [anneau_(i / 20 * math.tau, z) for i in range(21)], r, n=4, debut="rien", fin="rien")
        for i in range(12):
            a = -math.pi / 2 + i * math.tau / 12
            h = (12.85, 12.3, 12.65, 12.2)[0 if i == 0 else (2 if i in (2, 10) else 1)]
            d = math.tau / 24
            m.plaque("cramoisi" if i % 2 == 0 else "or", [anneau_(a - d, 11.5), anneau_(a + d, 11.5), anneau_(a + d * .7, 11.95, 1.05), anneau_(a, h, 1.14), anneau_(a - d * .7, 11.95, 1.05)], .08)
            tube(m, "or", [anneau_(a - d, 11.55, 1.04), anneau_(a - d * .6, 11.98, 1.1), anneau_(a, h + .05, 1.16), anneau_(a + d * .6, 11.98, 1.1), anneau_(a + d, 11.55, 1.04)], .045, n=3)
            m.bloc("or", anneau_(a, h + .08, 1.16), (.1, .1, .1), n=5, k=1)
        m.bloc("cramoisi", anneau_(-math.pi / 2, 12.1, 1.18), (.22, .12, .34), n=8, k=1)
    # ---------------------------------------------------------------- six bras de poupée, croix et fils courts
    for s, c in ((1, "G"), (-1, "D")):
        S = lambda x, y, z: V((s * x, y, z))
        with m.art("Bras" + c):
            for i, (e, k, p, incl) in enumerate((
                    ((1.05, .15, 8.75), (2.3, .1, 9.5), (3.5, -.55, 10.2), .45),
                    ((1.15, 0, 8.4), (2.65, -.1, 8.0), (4.15, -.75, 8.25), .12),
                    ((.95, -.1, 8.05), (2.05, -.35, 6.75), (3.0, -1.5, 6.2), -.3))):
                e, k, p = S(*e), S(*k), S(*p)
                for a, b in ((e, k), (k, p)):
                    d = b - a
                    m.loft([(a + d * .1, .16, .16), (a + d * .35, .25, .25), (a + d * .9, .15, .15)], "rose", n=8, debut="plat", fin="plat")
                for q, r in ((e, .25), (k, .24), (p, .19)):
                    m.bloc("nuit", q, (r, r, r), n=8, k=2)
                pts = croix(m, p + V((0, -.12, 0)), incl if s > 0 else -incl)
                m.bloc("rose", p + V((0, -.22, 0)), (.27, .18, .27), n=8, k=2)
                for j in range(4):
                    tube(m, "rose", [p + V((-.2 + j * .13, -.18, .14)), p + V((-.21 + j * .14, -.4, .05)), p + V((-.21 + j * .14, -.34, -.18))], .065, n=4)
                for j, q in enumerate(pts[:2]):
                    fin = q + V((s * .1, .05, -(2.3, 2.6, 2.2)[i]))
                    role = "fil_or" if (i + j) % 2 == 0 else "fil_eau"
                    tube(m, role, [q, fin], .035, n=3)
                    m.bloc(role, fin, (.1, .1, .14), n=4, k=1)


THEME = "ombre"
COULEURS_EFFET = ((95, 225, 230), (255, 226, 122))
JEU = {"m1": "griffes", "allure": "glissant", "cone": {"variante": "attrape", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
