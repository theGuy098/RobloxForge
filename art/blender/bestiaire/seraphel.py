"""Séraphel (fiche 33, boss) : ange déchu à l'œil unique serti dans un globe d'or, six ailes (deux ivoire et or, quatre violettes),
armure ivoire à gemme rose, deux grands anneaux gravés qui se croisent, quatre bras, traîne violette en spirale."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "seraphel", "Flottant", 12, 12000, "boss"
ARTICULATIONS_EN_PLUS = {"AileG": "Corps", "AileD": "Corps", "AileMoyG": "Corps", "AileMoyD": "Corps", "AileBasG": "Corps", "AileBasD": "Corps",
                         "BrasBasG": "Corps", "BrasBasD": "Corps", "Anneau1": "Corps", "Anneau2": "Corps"}
MATIERES = {
    "ivoire": {"hex": "#F7F3E8", "matiere": "metal"},
    "plume": {"hex": "#F7F3E8", "matiere": "plume"},
    "or": {"hex": "#D9A93A", "matiere": "metal"},
    "plumor": {"hex": "#D9A93A", "matiere": "plume"},
    "nuit": {"hex": "#3B1E5E", "matiere": "tissu"},
    "violet": {"hex": "#8E5BD9", "matiere": "plume"},
    "violine": {"hex": "#6A3FAE", "matiere": "plume"},
    "voile": {"hex": "#8E5BD9", "matiere": "tissu"},
    "rose": {"hex": "#FF3D7F", "matiere": "lueur"},
    "cyan": {"hex": "#7FF0FF", "matiere": "lueur"},
    "blanc": {"hex": "#BDF4FF", "matiere": "cristal"},
    "iris": {"hex": "#C558D8", "matiere": "cristal"},
    "pupille": {"hex": "#3B1E5E", "matiere": "cuir"},
}
OEIL = V((0, -.05, 9.85))
R = 1.12


def sur_globe(x, z, av=0.0):
    """Point de la face du globe (x, z relatifs à son centre)."""
    return OEIL + V((x, -math.sqrt(max(R * R - x * x - z * z, .02)) - av, z))


def disque(m, role, rx, rz, av, n=14, x0=0.0, z0=0.0):
    """Lentille bombée posée sur la face avant du globe."""
    c = sur_globe(x0, z0, av + .08)
    bord = [sur_globe(x0 + rx * math.cos(a), z0 + rz * math.sin(a), av) for a in [k / n * math.tau for k in range(n)]]
    for k in range(n):
        face(m, role, [c, bord[k], bord[(k + 1) % n]], (0, -1, 0))


def tete(m):
    m.pivot("Tete", (0, 0, 8.75))
    with m.art("Tete"):
        revolution(m, "or", [(0, -R), (R * .5, -R * .87), (R * .87, -R * .5), (R, 0), (R * .87, R * .5), (R * .5, R * .87), (0, R)], n=16, centre=OEIL)
        # l'œil en amande : blanc bleuté, grand iris rose-violet, pupille, reflets
        haut = [(x, .66 * (1 - (x / .95) ** 2) ** .8) for x in [-.95 + 1.9 * k / 10 for k in range(11)]]
        bas = [(x, -.56 * (1 - (x / .95) ** 2) ** .8) for x, _ in haut]
        for k in range(10):
            face(m, "blanc", [sur_globe(*haut[k], .06), sur_globe(*haut[k + 1], .06), sur_globe(haut[k + 1][0], 0, .08), sur_globe(haut[k][0], 0, .08)], (0, -1, 0))
            face(m, "blanc", [sur_globe(haut[k][0], 0, .08), sur_globe(haut[k + 1][0], 0, .08), sur_globe(*bas[k + 1], .06), sur_globe(*bas[k], .06)], (0, -1, 0))
        disque(m, "iris", .5, .52, .11)
        disque(m, "rose", .34, .36, .2)
        disque(m, "pupille", .17, .2, .29, n=10)
        disque(m, "blanc", .11, .11, .4, n=8, x0=-.17, z0=.19)
        disque(m, "blanc", .05, .05, .4, n=6, x0=.16, z0=-.15)
        for bord, ep in ((haut, .14), (bas, .1)):
            tube(m, "or", [sur_globe(x, z, .12) for x, z in bord], ep, n=5, cote=(0, 1, 0))
        tube(m, "pupille", [sur_globe(x, z * .9, .17) for x, z in haut], .055, n=4, cote=(0, 1, 0))
        # coutures gravées du serti
        for a in (math.pi / 2, math.pi / 2 + .9, math.pi / 2 - .9, -math.pi / 2, -math.pi / 2 + .9, -math.pi / 2 - .9):
            pts = [sur_globe(r * math.cos(a), r * math.sin(a), .03) for r in (.72, .9, 1.06)]
            tube(m, "nuit", pts, .03, n=3)
        # halo de pointes à pierres roses
        c = OEIL + V((0, .35, 0))
        tube(m, "or", [c + V((1.45 * math.cos(a), 0, 1.45 * math.sin(a))) for a in [k / 24 * math.tau for k in range(25)]], .08, n=5, cote=(0, 1, 0))
        for k in range(10):
            a = math.pi / 2 + k / 10 * math.tau
            d = V((math.cos(a), 0, math.sin(a)))
            m.corne("or", [c + d * 1.4, c + d * 1.62, c + d * 1.8], .14, n=5, cote=(0, 1, 0))
            m.loft([(c + d * 1.73, .03, .03), (c + d * 1.9, .12, .1), (c + d * (2.25 if k == 0 else 2.12), 0, 0)], "rose", n=4, debut="plat", fin="pointe", cote=(0, 1, 0))


def buste(m):
    with m.art("Corps"):
        L(m, [((0, 0, 8.4), .5, .42), ((0, 0, 8.8), .34, .3)], "nuit", n=10, cote=(1, 0, 0))
        L(m, courbe([((0, 0, 5.9), .62, .5), ((0, 0, 6.6), .66, .52), ((0, -.05, 7.55), 1.2, .78), ((0, 0, 8.2), 1.12, .66), ((0, 0, 8.55), .5, .4)], 2),
          "ivoire", n=14, cote=(1, 0, 0))
        for z, w, y in ((8.2, 1.05, -.72), (7.62, .95, -.85), (7.02, .7, -.7), (6.55, .6, -.6)):
            pts = [(-w, y + .2, z + .2), (0, y - .1, z - .02), (w, y + .2, z + .2)]
            m.plaque("ivoire", pts + [(w * .65, y + .08, z - .2), (0, y - .14, z - .46), (-w * .65, y + .08, z - .2)], .16)
            tube(m, "or", [(x, yy - .1, zz) for x, yy, zz in pts], .065, n=4)
        c = V((0, -1.12, 7.72))
        for role, k, av in (("or", 1.0, 0), ("rose", .65, -.14)):
            m.loft([(c + V((0, av, -.5 * k)), 0, 0), (c + V((0, av, 0)), .34 * k, .16), (c + V((0, av, .42 * k)), 0, 0)], role, n=4, debut="pointe", fin="pointe", cote=(1, 0, 0), haut=(0, -1, 0))
        # ceinture et boucle bleue
        tube(m, "or", [(.7 * math.cos(a), .57 * math.sin(a), 6.1) for a in [k / 16 * math.tau for k in range(17)]], .15, n=6, cote=(0, 0, 1))
        m.bloc("or", (0, -.66, 6.08), (.34, .14, .36), n=6)
        m.bloc("cyan", (0, -.8, 6.08), (.17, .08, .24), n=4)
        with m.miroir():
            for k, (x, z, r) in enumerate(((1.3, 8.3, .55), (1.55, 7.98, .46))):
                m.bloc("ivoire", (x, 0, z), (r, r * .9, r * .65), n=10)
                tube(m, "or", [(x + r * .95 * math.cos(a), r * .85 * math.sin(a), z - .08) for a in [i / 12 * math.tau for i in range(13)]], .07, n=4, cote=(0, 0, 1))
            m.corne("or", [(1.35, 0, 8.65), (1.8, 0, 8.95), (2.05, 0, 9.45)], .18, n=5)
            m.bloc("rose", (1.3, -.55, 8.3), (.14, .08, .14), n=6)
        # roue dentée du dos
        c = V((0, .95, 7.4))
        tube(m, "or", [c + V((.85 * math.cos(a), 0, .85 * math.sin(a))) for a in [k / 20 * math.tau for k in range(21)]], .15, n=5, cote=(0, 1, 0))
        for k in range(10):
            a = k / 10 * math.tau
            d = V((math.cos(a), 0, math.sin(a)))
            boite(m, "or", c + d * 1.06, (.24, .22, .28), haut=d, avant=(0, -1, 0))
            if k % 2 == 0:
                tube(m, "or", [c, c + d * .85], .09, n=4)
        m.bloc("rose", c + V((0, .12, 0)), (.24, .16, .24), n=8)


def traine(m):
    with m.art("Corps"):
        L(m, courbe([((.75, .25, .35), .03, .03), ((.1, .2, 1.3), .22, .18), ((-.25, .1, 2.6), .55, .42), ((0, 0, 4.2), 1.05, .75), ((0, 0, 5.4), .72, .56), ((0, 0, 6.0), .58, .46)], 3),
          lambda f: "nuit" if f.i % 4 < 3 else "voile", n=12, debut="pointe", cote=(1, 0, 0))
        for k in range(8):
            a = k / 8 * math.tau - math.pi / 2 + .39
            d = V((math.cos(a), math.sin(a) * .75, 0))
            lat = V((-math.sin(a), math.cos(a) * .75, 0))
            p0, p2 = d * .62 + V((0, 0, 5.95)), d * 1.45 + V((0, 0, 3.0 + (k % 2) * .5))
            p1 = p0.lerp(p2, .55)
            L(m, [(p0, .32, .06), (p1, .48, .06), (p2, .03, .03)], "voile" if k % 2 else "nuit", n=5, cote=lat, fin="pointe", exposant=.7)
            tube(m, "or", [p0 + lat * .32 + d * .05, p1 + lat * .48 + d * .05, p2 + d * .05, p1 - lat * .48 + d * .05, p0 - lat * .32 + d * .05], .045, n=4)
        for s in (-1, 1):
            m.plaque("ivoire", [(s * .1, -.68, 5.95), (s * .6, -.62, 5.95), (s * .72, -1.0, 4.6), (s * .34, -1.08, 4.0)], .1)
            tube(m, "or", [(s * .6, -.68, 5.95), (s * .72, -1.07, 4.6), (s * .34, -1.14, 3.98), (s * .1, -.75, 5.95)], .055, n=4)


def anneaux(m):
    """Deux bandes d'or gravées, inclinées en sens contraires."""
    for nom, z, incl, pente, r in (("Anneau1", 5.05, .27, .12, 2.25), ("Anneau2", 4.85, -.27, .08, 2.45)):
        c = V((0, 0, z))
        m.pivot(nom, c)
        with m.art(nom):
            def P(a, rr, dz):
                x, y = rr * math.cos(a), rr * .85 * math.sin(a)
                return c + V((x, y, dz + x * incl + y * pente))
            n = 30
            for k in range(n):
                a, b = k / n * math.tau, (k + 1) / n * math.tau
                d = V((math.cos((a + b) / 2), math.sin((a + b) / 2), 0))
                for role, q, vers in (("or", [(r, -.19), (r, .19)], d), ("or", [(r - .17, -.19), (r - .17, .19)], -d),
                                      ("or", [(r, .19), (r - .17, .19)], V((0, 0, 1))), ("or", [(r, -.19), (r - .17, -.19)], V((0, 0, -1)))):
                    face(m, role, [P(a, *q[0]), P(b, *q[0]), P(b, *q[1]), P(a, *q[1])], vers)
            for dz in (-.19, .19):
                tube(m, "ivoire", [P(k / n * math.tau, r + .01, dz) for k in range(n + 1)], .045, n=3, cote=(0, 0, 1))
            # signes inventés : points et barres obliques
            for k in range(15):
                a = k / 15 * math.tau
                if k % 2:
                    m.bloc("cyan", P(a, r + .02, 0), (.09, .09, .09), n=4)
                else:
                    tube(m, "nuit", [P(a - .06, r + .02, -.1), P(a, r + .04, .1), P(a + .06, r + .02, -.02)], .04, n=3)


def aile(m, nom, os_, roles, angles, longueurs, larg, rangs=((10, 1.0, .18), (8, .62, .0), (7, .36, -.16))):
    m.pivot2(nom, os_[0])
    O = [V(p) for p in os_]
    with m.art(nom + "G"):
        tube(m, "or", O, [.27, .24, .18, .08], n=7, cote=(0, 1, 0))
        m.bloc("or", O[0], (.34, .3, .34), n=8)
        for rang, (nb, kl, dy) in enumerate(rangs):
            for k in range(nb):
                t = k / (nb - 1)
                i = min(int(t * 3), 2)
                b = O[i].lerp(O[i + 1], t * 3 - i) + V((0, dy, -.06))
                a = math.radians(angles[0] + (angles[1] - angles[0]) * t)
                d = V((math.cos(a), .03, math.sin(a)))
                plume(m, roles[rang], b, d, (longueurs[0] + (longueurs[1] - longueurs[0]) * t) * kl, larg, .06, V((-math.sin(a), 0, math.cos(a))), n=4)


def bras(m):
    for nom, s, e, k, p, orbe in (("BrasG", 1, (1.45, 0, 7.95), (2.3, -.1, 7.1), (2.85, -1.05, 7.45), "cyan"), ("BrasD", -1, (1.45, 0, 7.95), (2.3, -.1, 7.1), (2.85, -1.05, 7.45), None),
                                  ("BrasBasG", 1, (.95, -.1, 7.05), (1.9, -.35, 6.0), (2.65, -1.35, 5.95), "rose"), ("BrasBasD", -1, (.95, -.1, 7.05), (1.9, -.35, 6.0), (2.65, -1.35, 5.95), None)):
        M = lambda q: V((s * q[0], q[1], q[2]))
        e, k, p = M(e), M(k), M(p)
        m.pivot(nom, e)
        with m.art(nom):
            tube(m, "nuit", [e, k], [.22, .18], n=8)
            m.bloc("or", e, (.27, .27, .27), n=8)
            m.bloc("or", k, (.24, .24, .24), n=8)
            L(m, [(k, .18, .18), (k.lerp(p, .35), .31, .31), (p, .17, .17)], "ivoire", n=8, debut="plat", fin="plat")
            d = (p - k).normalized()
            for t, r in ((.25, .33), (.88, .23)):
                q = k.lerp(p, t)
                m.loft([(q - d * .07, r, r), (q + d * .07, r, r)], "or", n=8, debut="plat", fin="plat")
            main_ouverte(m, "ivoire", p, (s * .3, -1, .15), (0, 0, -1), .62)
            if orbe:
                c = p + V((s * .1, -.35, .72))
                m.bloc(orbe, c, (.26, .26, .26), n=8)
                tube(m, "ivoire", [c + V((.4 * math.cos(a), 0, .4 * math.sin(a))) for a in [i / 12 * math.tau for i in range(13)]], .035, n=3, cote=(0, 1, 0))


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 7.0))
    traine(m)
    buste(m)
    tete(m)
    anneaux(m)
    bras(m)
    with m.miroir():
        aile(m, "Aile", [(.7, .85, 8.1), (2.2, 1.0, 9.3), (3.6, 1.0, 10.2), (4.7, 1.0, 11.3)], ("plume", "plume", "plumor"), (-30, 55), (2.3, 1.8), .34)
        aile(m, "AileMoy", [(.8, .95, 7.6), (2.3, 1.2, 8.1), (3.7, 1.2, 8.1), (5.0, 1.2, 7.9)], ("violet", "violine", "violet"), (-78, -2), (1.9, 2.4), .34)
        aile(m, "AileBas", [(.7, .85, 6.9), (1.8, 1.05, 6.4), (2.8, 1.05, 5.7), (3.7, 1.05, 5.1)], ("violine", "nuit", "violet"), (-95, -34), (1.8, 2.3), .33)


THEME = "astral"
COULEURS_EFFET = ((255, 61, 127), (217, 169, 58))
JEU = {"m1": "griffes", "allure": "glissant", "cone": {"variante": "rayon", "effet": "brulure"}, "charge": {"variante": "plongeon"}}
