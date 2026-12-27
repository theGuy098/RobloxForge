"""Phalène astrale (fiche 18, légendaire) : grands yeux cyan, col de fourrure crème, quatre ailes à lunes et étoiles, orbe tenu, anneaux inclinés."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "phalene_astrale", "Volant", 9, 8000, "légendaire"
ARTICULATIONS_EN_PLUS = {"Anneaux": "Corps"}
MATIERES = {
    "nuit": {"hex": "#1B1E55", "matiere": "tissu"},
    "violet": {"hex": "#4B3FA6", "matiere": "tissu"},
    "corps": {"hex": "#4B3FA6", "matiere": "peau"}, "plumet": {"hex": "#A98BC8", "matiere": "plume"},
    "creme": {"hex": "#F6E7B0", "matiere": "poil"},
    "or": {"hex": "#EBCB7A", "matiere": "metal"},
    "rose": {"hex": "#E58FD0", "matiere": "tissu"},
    "cyan": {"hex": "#6FF3FF", "matiere": "lueur"},
    "etoile": {"hex": "#FFE9A6", "matiere": "lueur"},
    "blanc": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def etoile(m, c, r, role="etoile", n=4, ep=.07, creux=.28, normale=(0, -1, 0)):
    c, a = V(c), V(normale).normalized()
    z = V((0, 0, 1)) - a * a.z
    z.normalize()
    x = z.cross(a)
    pts = [c + (x * math.sin(k / (2 * n) * math.tau) + z * math.cos(k / (2 * n) * math.tau)) * r * (1 if k % 2 == 0 else creux + (.14 if n == 5 else 0)) for k in range(2 * n)]
    m.plaque(role, pts, ep, normale=a, releve=r * .2)


def lune(m, c, r, y_dir, role="or", s=1):
    """Croissant en relief, ouvert vers le corps."""
    c = V(c)
    pts = []
    for k in range(9):
        a = math.radians(70 + k * 27.5)
        t = k / 8
        e = r * .48 * math.sin(math.pi * t) + .01
        o = c + V((s * -math.cos(a) * r, 0, math.sin(a) * r))
        pts.append((o, e))
    m.loft([(p, e * .62, .09) for p, e in pts], role, n=6, debut="pointe", fin="pointe", cote=(0, 0, 1) if False else (1, 0, 0), haut=(0, y_dir, 0))


def aile(m, contour, centre, motifs, lunes, constellation):
    C = V(centre)
    Y = C.y
    for ech, ep, role in ((1.0, .12, "rose"), (.935, .16, "or"), (.885, .2, "violet"), (.56, .23, "nuit")):
        m.plaque(role, [C.lerp(V((x, Y, z)), ech) for x, z in contour], ep, normale=(0, -1, 0))
    # nervures
    for i in range(1, len(contour) - 1, 2):
        x, z = contour[i]
        for f in (-1, 1):
            tube(m, "violet", [V((contour[0][0], Y + f * .13, contour[0][1])), V((contour[0][0], Y + f * .13, contour[0][1])).lerp(V((x, Y + f * .11, z)), .82)], [.06, .015], n=4)
    for x, z, r in motifs:
        etoile(m, (x, Y - .17, z), r)
    for x, z, r in lunes:
        lune(m, (x, Y - .17, z), r, -1)
    for a, b in zip(constellation, constellation[1:]):
        tube(m, "cyan", [(a[0], Y + .15, a[1]), (b[0], Y + .15, b[1])], .025, n=4)
    for x, z in constellation:
        etoile(m, (x, Y + .17, z), .2, normale=(0, 1, 0))


def ailes(m):
    haute = [(.5, 5.2), (1.0, 6.7), (2.0, 7.95), (3.5, 8.75), (4.9, 8.85), (5.5, 8.3), (5.2, 7.5), (5.35, 6.7), (4.75, 5.85), (4.2, 5.1), (3.1, 4.55), (1.8, 4.5)]
    basse = [(.45, 4.55), (1.8, 4.6), (3.2, 4.25), (3.9, 3.5), (3.55, 2.55), (3.05, 2.05), (3.25, 1.25), (2.85, .75), (2.25, 1.05), (2.05, 1.9), (1.15, 2.5), (.55, 3.4)]
    with m.miroir():
        m.pivot2("Aile", (.55, .6, 5.2))
        m.pivot2("BoutAile", (.6, .75, 4.3))
        with m.art("AileG"):
            aile(m, haute, (2.95, .65, 6.55), [(4.0, 6.4, .48), (2.2, 5.45, .36), (4.55, 7.35, .26), (2.3, 6.75, .2), (3.35, 5.35, .17), (4.45, 5.75, .14)], [(3.5, 7.6, .55)],
                 [(1.6, 5.6), (2.5, 6.8), (3.6, 6.4), (3.9, 7.8), (4.8, 8.1)])
            tube(m, "or", [(.5, .55, 5.2), (1.0, .55, 6.7), (2.0, .6, 7.95), (3.5, .65, 8.75), (4.9, .65, 8.85), (5.5, .65, 8.3)], [.2, .17, .15, .13, .11, .07], n=6)
        with m.art("BoutAileG"):
            aile(m, basse, (2.1, .82, 3.2), [(2.55, 3.1, .5), (1.4, 3.85, .22), (3.15, 3.8, .18), (2.75, 1.5, .24), (1.6, 3.0, .14)], [],
                 [(1.1, 3.9), (2.2, 3.6), (2.6, 2.6), (2.7, 1.5)])


def tete(m):
    with m.art("Tete"):
        m.loft([((0, -.15, 5.55), .45, .4), ((0, -.3, 5.95), .62, .55)], "corps", n=10, debut="rond", fin="rond", cote=(1, 0, 0))
        L(m, [((0, -.36, 5.72), .26, .22), ((0, -.4, 6.02), .72, .62), ((0, -.4, 6.55), 1.05, .86), ((0, -.34, 7.05), .9, .76), ((0, -.3, 7.4), .44, .4)],
          "corps", n=10, cote=(1, 0, 0), haut=(0, -1, 0))
        m.corne("nuit", [(0, -1.05, 6.12), (0, -1.28, 5.95), (0, -1.3, 5.7)], .17, n=6)
        with m.miroir():
            y = sur_peau(m, (.55, -6, 6.6), (0, 1, 0))[0].y
            m.oeil((.54, y - .03, 6.6), (.38, -1, .06), .52, .54, incl=.42, iris="cyan", contour="nuit", pupille=None, reflet="blanc", fente=False, cerne=1.24)
            y2 = sur_peau(m, (.5, -6, 6.5), (0, 1, 0))[0].y
            m.bloc("nuit", (.44, y2 - .2, 6.52), (.11, .07, .16), n=7)
            m.bloc("blanc", (.62, y2 - .2, 6.8), (.1, .06, .12), n=6)
            tube(m, "nuit", [(.08, y - .02, 7.0), (.55, y - .2, 7.2), (1.0, y + .2, 7.12)], [.04, .09, .02], n=5)
            # antennes plumeuses et étoile au bout
            axe = courbe([((.32, -.45, 7.3), .09, .09), ((.62, -.42, 7.95), .07, .07), ((.9, -.34, 8.6), .05, .05), ((1.02, -.3, 9.05), .04, .04)], k=3)
            L(m, axe, "plumet", n=5, debut="rien", fin="rond")
            for i in range(2, len(axe) - 2):
                p, d = V(axe[i][0]), (V(axe[i + 1][0]) - V(axe[i - 1][0])).normalized()
                n_ = V((d.z, 0, -d.x)).normalized()
                lg = .62 * math.sin(math.pi * i / len(axe)) + .1
                for s in (1, -1):
                    meche(m, "plumet", p, d * .8 + n_ * s * .75, lg, .11, .05, cote=d, n=4)
            etoile(m, (1.05, -.32, 9.25), .42, n=5, ep=.16)


def corps(m):
    with m.art("Corps"):
        L(m, courbe([((0, -.05, 3.7), .5, .46), ((0, -.1, 4.35), .8, .7), ((0, -.1, 5.05), .85, .72), ((0, -.15, 5.65), .5, .45)], k=2), "corps", n=10, cote=(1, 0, 0))
        m.bloc("corps", (0, -.28, 5.85), (.55, .5, .42), n=10)
        # col de fourrure crème en pointes, trois étages
        L(m, courbe([((0, -.2, 4.35), .55, .5), ((0, -.22, 4.9), 1.05, .92), ((0, -.2, 5.45), .98, .86), ((0, -.2, 5.75), .5, .45)], k=2), "creme", n=12, cote=(1, 0, 0))
        for z, rx, ry, nb, lg, pente, dep in ((5.55, .8, .7, 12, .7, -.15, 0), (5.1, .95, .82, 13, .9, -.55, .24), (4.65, .75, .66, 11, .85, -1.3, 0)):
            for i in range(nb):
                a = i / nb * math.tau + dep
                d = V((math.cos(a), math.sin(a), 0))
                p = V((d.x * rx, -.2 + d.y * ry, z))
                meche(m, "creme", p, d + V((0, 0, pente)), lg * (1.15 if abs(d.x) > .7 else .9), .27, .14, cote=V((-d.y, d.x, 0)), n=4)
        # abdomen annelé
        ab = [((0, .05, 3.85), .46, .42), ((0, .08, 3.3), .66, .6)]
        ab = [(3.85, .45, .05), (3.45, .66, .1), (3.15, .6, .14), (3.05, .72, .16), (2.6, .72, .22), (2.5, .62, .24), (2.4, .7, .26), (1.95, .65, .32), (1.85, .54, .34), (1.75, .6, .36),
              (1.3, .5, .4), (1.2, .4, .42), (1.1, .45, .43), (.65, .27, .45), (.1, .03, .45)]
        L(m, [((0, y, z), r, r * .95) for z, r, y in ab], lambda f: "nuit", n=12, debut="rond", fin="pointe", cote=(1, 0, 0))
        for z, r, y in ((2.82, .74, .19), (2.18, .71, .29), (1.53, .59, .39), (.9, .4, .44)):
            L(m, [((0, y - .02, z + .13), r, r * .95), ((0, y + .02, z - .1), r * .95, r * .9)], "creme", n=12, debut="rien", fin="rien", cote=(1, 0, 0))


def bras_et_orbe(m):
    o = V((0, -1.75, 4.05))
    with m.miroir():
        m.pivot2("Serre", (.62, -.5, 4.8))
        with m.art("SerreG"):
            for e, k, p in (((.62, -.55, 4.85), (1.4, -1.0, 4.25), (.62, -1.75, 4.2)), ((.55, -.4, 4.05), (1.25, -.8, 3.15), (.45, -1.6, 3.5))):
                tube(m, "corps", [e, k], [.2, .15], n=7)
                m.bloc("violet", k, (.19, .19, .19), n=7)
                tube(m, "corps", [k, p], [.16, .12], n=7)
                p = V(p)
                for dx, dy, dz in ((-.12, -.32, .16), (-.2, -.36, -.06), (-.14, -.3, -.28)):
                    tube(m, "violet", [p, p + V((dx * .4, dy * .7, dz)), p + V((dx, dy, dz * 1.1))], [.11, .09, .02], n=5)
        with m.art("SerreG"):
            tube(m, "nuit", [(.4, -.4, 2.6), (.95, -.75, 1.9), (.85, -.95, 1.35)], [.16, .11, .04], n=6)
    with m.art("Corps"):
        m.bloc("cyan", o, (.56, .56, .56), n=12, axe=(0, 0, 1), k=5)
        m.bloc("blanc", o + V((-.2, -.45, .22)), (.18, .1, .18), n=8)
        etoile(m, o + V((.18, -.58, -.12)), .2, role="blanc", ep=.05)


def anneaux(m):
    m.pivot("Anneaux", (0, 0, 3.7))
    incl = math.radians(17)

    def p(a, rx, ry):
        x, y, z = math.cos(a) * rx, math.sin(a) * ry, -math.sin(a) * .0
        return V((x * math.cos(incl), y - .1, 3.45 + x * math.sin(incl) + math.sin(a) * .75))
    with m.art("Anneaux"):
        for rx, ry, r, role, nb in ((4.5, 2.5, .11, "cyan", 40), (4.05, 2.2, .075, "etoile", 36)):
            tube(m, role, [p(k / nb * math.tau, rx, ry) for k in range(nb + 1)], r, n=5, cote=(0, 0, 1))
        for a, rr in ((3.35, .42), (4.0, .28), (5.7, .5), (.35, .3), (2.2, .25), (1.0, .25)):
            etoile(m, p(a, 4.5, 2.5) + V((0, -.2, 0)), rr)
    with m.art("Corps"):
        for c, r in (((-5.0, .2, 5.0), .32), ((5.2, 0, 4.4), .24), ((-2.0, -.6, 1.3), .2)):
            etoile(m, c, r)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 4.4))
    m.pivot("Tete", (0, -.2, 5.7))
    corps(m)
    tete(m)
    ailes(m)
    bras_et_orbe(m)
    anneaux(m)


THEME = "astral"
COULEURS_EFFET = ((111, 243, 255), (255, 155, 224))
JEU = {"m1": "griffes", "allure": "glissant", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
