"""Zéphyrion (fiche 35) : djinn bleu à quatre bras, barbe de nuage et chignon, arc de tambours, éclairs, tornade."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "djinn_des_tempetes", "Flottant", 12, 10500, "boss"
ARTICULATIONS_EN_PLUS = {"Bras2G": "Corps", "Bras2D": "Corps"}
MATIERES = {
    "peau": {"hex": "#4C8FE8", "matiere": "peau"},
    "peau_o": {"hex": "#2E5BD6", "matiere": "peau"},
    "vent": {"hex": "#6FB7FF", "matiere": "tissu"},
    "blanc": {"hex": "#F4F7FF", "matiere": "poil"},
    "ecume": {"hex": "#C4D8F4", "matiere": "tissu"},
    "eclair": {"hex": "#FFD83D", "matiere": "lueur"},
    "violet": {"hex": "#7A4BC2", "matiere": "tissu"},
    "or": {"hex": "#C98A3A", "matiere": "metal"},
    "toile": {"hex": "#F0DDB4", "matiere": "cuir"},
    "oeil": {"hex": "#EAF6FF", "matiere": "lueur"},
    "sombre": {"hex": "#182452", "matiere": "cuir"},
}


def zigzag(m, base, direction, lg, l, cote=(1, 0, 0)):
    """Éclair plat en trois dents, de `base` vers `direction`."""
    b, d = V(base), V(direction).normalized()
    c = V(cote) - d * V(cote).dot(d)
    c.normalize()
    P = lambda t, x: b + d * lg * t + c * l * x
    n = d.cross(c)
    for pts in ([P(0, .1), P(.42, -1.0), P(.46, -.15), P(.1, .65)], [P(.34, -.85), P(.46, -.15), P(.72, .25), P(.64, -.5)],
                [P(.46, -.15), P(.42, .7), P(.72, .25)], [P(.64, -.5), P(.72, .25), P(1.08, -.55)]):
        for s in (1, -1):
            face(m, "eclair", [p + n * .08 * s for p in pts], n * s)
        for i, p in enumerate(pts):
            q = pts[(i + 1) % len(pts)]
            face(m, "eclair", [p + n * .08, q + n * .08, q - n * .08, p - n * .08], (p + q) / 2 - sum(pts, V()) / len(pts))


def bras_djinn(m, e, k, p):
    e, k, p = V(e), V(k), V(p)
    m.bloc("peau", e, (.72, .66, .66), n=9, k=2)
    L(m, [(e, .48, .48), (e.lerp(k, .45), .62, .62), (k, .38, .38)], "peau", n=8)
    L(m, [(k, .4, .4), (k.lerp(p, .35), .53, .53), (p, .34, .34)], "peau", n=8)
    a, b = k.lerp(p, .48), k.lerp(p, .92)
    d = (p - k).normalized()
    tube(m, "or", [a, b], [.55, .45], n=10)
    for q, r in ((a, .61), (b, .5)):
        tube(m, "or", [q - d * .09, q + d * .09], r, n=10)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 6.0))
    m.pivot("Tete", (0, -.1, 9.3))
    m.pivot2("Bras", (1.8, .1, 8.75))
    m.pivot2("Bras2", (1.6, .05, 7.8))

    with m.art("Corps"):
        # tornade : disques effilés décalés, liserés d'écume, filets en spirale
        for k, (z, r) in enumerate(((.7, .42), (1.45, .68), (2.2, .98), (2.95, 1.3), (3.7, 1.65), (4.45, 1.95))):
            a = k * 1.9
            c = (math.cos(a) * .2, math.sin(a) * .2, z)
            revolution(m, ["vent", "blanc", "vent"], [(r * .5, -.48), (r * .93, -.08), (r, .08), (r * .7, .24), (r * .35, .5)], n=16, centre=c)
            pts = [(c[0] + math.cos(a + t * .55) * r * 1.08, c[1] + math.sin(a + t * .55) * r * 1.08, z - .2 + t * .1) for t in range(9)]
            tube(m, "ecume", pts, [.02, .07, .1, .12, .12, .11, .09, .06, .01], n=5, cote=(0, 0, 1))
        L(m, [((0, 0, 0), 0, 0), ((.1, 0, .5), .25, .25), ((0, 0, 3), .5, .5), ((0, 0, 5.4), 1.0, .85)], "ecume", n=10, debut="pointe")
        # ceinture violette, bande, nœud et pans
        L(m, [((0, 0, 5.0), 1.5, 1.15), ((0, 0, 5.55), 1.38, 1.05), ((0, 0, 6.15), 1.12, .85)], "violet", n=12, debut="plat", fin="plat")
        L(m, [((0, 0, 5.85), 1.36, 1.03), ((0, 0, 6.3), 1.2, .92)], "or", n=12, debut="plat", fin="plat")
        m.bloc("or", (.25, -1.08, 5.95), (.42, .28, .34), n=9, k=2)
        for x, dx, lg in ((.1, -.25, 1.6), (.45, .3, 1.25)):
            L(m, [((x, -1.12, 5.85), .2, .09), ((x + dx * .6, -1.45, 5.3), .3, .08), ((x + dx, -1.55, 5.85 - lg), .36, .06)], "or", n=6, fin="plat")
        with m.miroir():
            L(m, [((.9, -.85, 5.5), .4, .1), ((1.12, -1.0, 4.8), .45, .09), ((1.3, -.95, 4.2), .2, .06)], "violet", n=6, fin="plat")
        # torse en V, pectoraux, abdominaux
        L(m, courbe([((0, 0, 6.0), 1.0, .72), ((0, 0, 6.9), 1.05, .72), ((0, .05, 8.1), 1.82, .98), ((0, .1, 8.85), 1.75, .86), ((0, .05, 9.35), .75, .6)], k=2),
          "peau", n=14, cote=(1, 0, 0))
        with m.miroir():
            m.bloc("peau", (.74, -.72, 8.3), (.82, .42, .55), n=12, k=2)
            tube(m, "peau_o", [(.08, -1.12, 7.9), (.75, -1.2, 7.72), (1.45, -.82, 8.0)], [.06, .09, .03], n=5)
            for z, x, y in ((7.45, .31, -.66), (6.93, .3, -.61), (6.45, .27, -.64)):
                m.bloc("peau", (x, y, z), (.3, .17, .23), n=8, k=1)
            m.bloc("peau", (1.0, .7, 8.3), (.75, .4, .6), n=9, k=1)
        # collier d'or et médaillon
        tube(m, "or", [(-.95, -.45, 9.2), (-.65, -.95, 8.85), (0, -1.16, 8.05), (.65, -.95, 8.85), (.95, -.45, 9.2)], .17, n=8, cote=(0, 1, 0))
        revolution(m, ["or", "or", "vent"], [(0, -.05), (.42, -.02), (.36, .14), (0, .26)], n=12, axe=(0, -1, 0), centre=(0, -1.2, 7.88))
        # arc des six tambours, derrière la tête
        C = V((0, .95, 9.0))
        pos = [C + V((math.cos(a) * 3.75, 0, math.sin(a) * 3.55)) for a in (math.radians(d) for d in (2, 36, 71, 109, 144, 178))]
        tube(m, "violet", [C + V((math.cos(a) * 3.75, .05, math.sin(a) * 3.55)) for a in (math.radians(4 + 172 * i / 16) for i in range(17))], .16, n=8, cote=(0, 1, 0))
        tube(m, "violet", [(0, .5, 8.8), (0, .98, 10.4), (0, 1.0, 12.5)], .14, n=6)
        for p in pos:
            revolution(m, ["or", "violet", "violet", "violet", "or"], [(.66, -.45), (.82, -.34), (.72, -.2), (.72, .2), (.82, .34), (.66, .45)], n=14, axe=(0, 1, 0), centre=p)
            for s in (-1, 1):
                q = p + V((0, .46 * s, 0))
                revolution(m, "toile", [(.66, 0), (.6, .05), (0, .07)], n=14, axe=(0, s, 0), centre=q)
            for i in range(8):
                a = i / 8 * math.tau
                m.bloc("or", p + V((math.cos(a) * .72, -.44, math.sin(a) * .72)), (.09, .08, .09), n=5, k=1)

    with m.art("Tete"):
        L(m, [((0, 0, 9.0), .55, .55), ((0, -.1, 9.75), .48, .48)], "peau", n=10)
        L(m, courbe([((0, -.15, 9.45), .55, .55), ((0, -.22, 10.1), .86, .82), ((0, -.2, 10.75), .84, .8), ((0, -.1, 11.15), .45, .45)], k=2), "peau", n=14, cote=(1, 0, 0))
        # nez
        L(m, [((0, -1.0, 10.45), .11, .1), ((0, -1.2, 10.08), .17, .15), ((0, -1.05, 9.92), .14, .1)], "peau", n=8)
        with m.miroir():
            m.oeil((.37, -1.05, 10.36), (.25, -1, 0), .27, .19, incl=.3, iris="oeil", contour="sombre", pupille="sombre", reflet="blanc", fente=False)
            # sourcils blancs épais, froncés
            tube(m, "blanc", [(.07, -1.12, 10.5), (.42, -1.14, 10.73), (.84, -.82, 10.98), (1.18, -.55, 11.2)], [.1, .17, .13, .01], n=6)
            # oreilles pointues et anneaux d'or
            L(m, [((.78, -.12, 10.25), .2, .26), ((1.2, -.05, 10.45), .11, .18), ((1.6, .05, 10.85), 0, 0)], "peau", n=6, fin="pointe", cote=(0, 1, 0))
            tube(m, "or", [(1.0 + math.cos(a) * .2, -.2, 9.86 + math.sin(a) * .24) for a in (i / 10 * math.tau for i in range(11))], .06, n=6, cote=(0, 1, 0))
            # moustache en volutes
            tube(m, "blanc", [(.08, -1.14, 9.9), (.5, -1.2, 9.72), (.94, -1.02, 9.5), (1.18, -.85, 9.68), (1.04, -.85, 9.82)], [.17, .22, .15, .09, .02], n=7)
            # barbe : longues mèches bouclées en volutes
            tube(m, "blanc", [(.55, -.75, 9.55), (.82, -1.0, 9.0), (.72, -1.2, 8.55), (1.0, -1.18, 8.4), (1.08, -1.12, 8.68), (.92, -1.14, 8.76)], [.3, .33, .26, .17, .1, .03], n=7, cote=(0, 1, 0))
            tube(m, "ecume", [(.2, -1.28, 9.3), (.42, -1.45, 8.7), (.22, -1.4, 8.15), (.45, -1.36, 7.95), (.55, -1.32, 8.2)], [.14, .15, .12, .08, .02], n=5, cote=(0, 1, 0))
            meche(m, "blanc", (.75, -.45, 9.9), (.1, -.2, -1), .9, .25, .18, cote=(1, 0, 0))
            for z, x in ((10.75, .72), (10.35, .82)):
                meche(m, "blanc", (x, .15, z), (.25, 1, -.35), .95, .26, .15, leve=.2)
        L(m, [((0, -.9, 9.5), .75, .32), ((0, -1.08, 9.05), .76, .34), ((0, -1.12, 8.65), .46, .24), ((0, -1.12, 8.4), .24, .15), ((.2, -1.15, 8.1), 0, 0)], "blanc", n=10, fin="pointe")
        tube(m, "sombre", [(-.22, -1.2, 9.63), (0, -1.24, 9.72), (.22, -1.2, 9.63)], .05, n=5, cote=(0, 1, 0))
        # calotte, anneau d'or et chignon en houppe
        L(m, [((0, .02, 10.82), .88, .84), ((0, .08, 11.2), .7, .68), ((0, .1, 11.45), .3, .3)], "blanc", n=14)
        tube(m, "or", [(0, .1, 11.38), (0, .12, 11.66)], .32, n=10)
        L(m, courbe([((0, .12, 11.6), .28, .28), ((0, .12, 11.95), .46, .46), ((.2, .1, 12.35), .38, .38), ((.65, -.1, 12.35), .24, .24), ((1.05, -.2, 11.9), 0, 0)], k=2), "blanc", n=9, fin="pointe")

    # quatre bras ; en haut : éclair à droite du monstre, maillet à gauche ; en bas : deux éclairs
    with m.art("BrasD"):
        bras_djinn(m, (-1.85, .1, 8.75), (-3.25, -.1, 8.3), (-3.3, -.75, 9.65))
        p = V((-3.33, -.85, 9.95))
        poing(m, "peau", p, (-.15, 0, 1), (0, -.3, 1), .46)
        zigzag(m, p + V((.1, 0, -.9)), (-.22, 0, 1), 3.0, .5)
    with m.art("BrasG"):
        bras_djinn(m, (1.85, .1, 8.75), (3.25, -.1, 8.3), (3.3, -.75, 9.65))
        p = V((3.33, -.85, 9.95))
        axe = V((.25, -.1, 1)).normalized()
        poing(m, "peau", p, axe, (0, -.3, 1), .46)
        tube(m, "or", [p - axe * .75, p + axe * 1.15], .14, n=8)
        revolution(m, ["or", "toile", "or"], [(0, -.34), (.34, -.26), (.4, .1), (0, .4)], n=10, axe=axe, centre=p + axe * 1.35)
    for c, s in (("D", -1), ("G", 1)):
        with m.art("Bras2" + c):
            bras_djinn(m, (1.55 * s, -.05, 7.75), (2.8 * s, -.25, 6.7), (3.25 * s, -1.2, 6.4))
            p = V((3.33 * s, -1.45, 6.35))
            poing(m, "peau", p, (.3 * s, -.2, 1), (.2 * s, -1, 0), .46)
            d = V((.3 * s, -.2, 1)).normalized()
            zigzag(m, p + d * .2, d, 1.7, .4)
            zigzag(m, p - d * .2, -d, 2.2, .45)
    m.fermer()


THEME = "foudre"
COULEURS_EFFET = ((255, 216, 61), (111, 183, 255))
JEU = {"m1": "coup_poing", "allure": "glissant", "cone": {"variante": "tourbillon", "effet": "repousse"}, "charge": {"variante": "ruee", "effet": "etourdit"}}
