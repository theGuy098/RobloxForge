"""Gardienne des balances (fiche 135, élite) : juge céleste aux yeux bandés, grande balance (un plateau soigne, l'autre frappe) et épée de lumière,
ailes hautes blanches, ailes basses dorées, robe en pointes."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "gardienne_des_balances", "Flottant", 8, 6500, "elite"
ARTICULATIONS_EN_PLUS = {"AileG": "Corps", "AileD": "Corps", "AileBasG": "Corps", "AileBasD": "Corps"}
MATIERES = {
    "ivoire": {"hex": "#F7F1E1", "matiere": "tissu"},
    "plume": {"hex": "#F7F1E1", "matiere": "plume"},
    "plumbleu": {"hex": "#A8C6E8", "matiere": "plume"},
    "plumor": {"hex": "#D9B75A", "matiere": "plume"},
    "or": {"hex": "#D9B75A", "matiere": "metal"},
    "cheveux": {"hex": "#E9CF82", "matiere": "poil"},
    "peau": {"hex": "#F4CBA6", "matiere": "peau"},
    "nuit": {"hex": "#3E4C7A", "matiere": "tissu"},
    "rouge": {"hex": "#C24F5E", "matiere": "tissu"},
    "cyan": {"hex": "#9FF7FF", "matiere": "lueur"},
    "braise": {"hex": "#FF6478", "matiere": "lueur"},
}


def robe(m):
    with m.art("Corps"):
        L(m, courbe([((0, .1, .9), .3, .25), ((0, .05, 2.0), .75, .55), ((0, 0, 3.2), .88, .65), ((0, 0, 4.0), .6, .45), ((0, 0, 4.5), .52, .4)], 2),
          "nuit", n=10, debut="pointe", cote=(1, 0, 0))
        for rang, (z0, z1, rx0, rx1, nb, larg, role) in enumerate(((3.6, .1, .7, 1.3, 8, .45, "nuit"), (4.45, 1.5, .55, 1.15, 8, .4, "ivoire"))):
            for k in range(nb):
                a = k / nb * math.tau - math.pi / 2 + rang * .34
                d = V((math.cos(a), math.sin(a) * .75, 0))
                lat = V((-math.sin(a), math.cos(a) * .75, 0))
                p0, p2 = d * rx0 + V((0, 0, z0)), d * rx1 + V((0, 0, z1 + (k % 2) * .4))
                p1 = p0.lerp(p2, .55)
                L(m, [(p0, larg * .65, .07), (p1, larg, .07), (p2.lerp(p1, .25), larg * .65, .06), (p2, .02, .02)], role, n=5, cote=lat, fin="pointe", exposant=.7)
                tube(m, "or", [p1 + lat * larg + d * .04, p2.lerp(p1, .25) + lat * larg * .65 + d * .04, p2 + d * .04, p2.lerp(p1, .25) - lat * larg * .65 + d * .04, p1 - lat * larg + d * .04], .045, n=3)
        # tabard de juge et balance brodée (signe inventé)
        m.plaque("ivoire", [(-.34, -.62, 4.45), (.34, -.62, 4.45), (.4, -1.05, 2.7), (0, -1.15, 1.9), (-.4, -1.05, 2.7)], .12)
        tube(m, "or", [(-.34, -.66, 4.45), (-.4, -1.1, 2.7), (0, -1.21, 1.86), (.4, -1.1, 2.7), (.34, -.66, 4.45)], .05, n=4, cote=(0, 1, 0))
        for z in (3.7, 3.15, 2.6):
            y = -.7 - (4.45 - z) * .25
            m.bloc("rouge" if z != 3.15 else "cyan", (0, y - .08, z), (.12, .06, .17), n=4)


def torse(m):
    with m.art("Corps"):
        L(m, courbe([((0, 0, 4.4), .52, .4), ((0, 0, 4.95), .55, .42), ((0, -.05, 5.55), .82, .55), ((0, 0, 6.0), .78, .46), ((0, 0, 6.25), .3, .25)], 2),
          "ivoire", n=10, cote=(1, 0, 0))
        tube(m, "or", [(.62 * math.cos(a), .48 * math.sin(a), 4.52) for a in [k / 14 * math.tau for k in range(15)]], .13, n=5, cote=(0, 0, 1))
        for z, w, y in ((5.95, .72, -.5), (5.45, .62, -.62), (4.98, .44, -.52)):
            m.plaque("or", [(-w, y + .15, z + .14), (0, y - .08, z + .02), (w, y + .15, z + .14), (w * .6, y + .06, z - .2), (0, y - .1, z - .38), (-w * .6, y + .06, z - .2)], .12)
        m.bloc("cyan", (0, -.73, 5.62), (.18, .08, .22), n=6)
        m.corne("peau", [(0, 0, 6.05), (0, 0, 6.3), (0, -.02, 6.55)], .2, n=6)
        tube(m, "rouge", [(.3 * math.cos(a), .27 * math.sin(a), 6.2) for a in [k / 10 * math.tau for k in range(11)]], .08, n=4, cote=(0, 0, 1))
        with m.miroir():
            m.bloc("or", (.95, 0, 5.95), (.42, .4, .32), n=8)
            m.bloc("ivoire", (1.08, 0, 5.72), (.34, .34, .25), n=8)
            m.corne("or", [(1.05, 0, 6.12), (1.4, .05, 6.35), (1.55, .05, 6.75)], .15, n=5)


def tete(m):
    m.pivot("Tete", (0, 0, 6.45))
    with m.art("Tete"):
        L(m, courbe([((0, -.12, 6.4), .2, .2), ((0, -.1, 6.65), .48, .46), ((0, -.05, 7.05), .64, .6), ((0, 0, 7.45), .56, .54), ((0, 0, 7.68), .22, .22)], 2),
          "peau", n=12, cote=(1, 0, 0), haut=(0, -1, 0))

        def P(x, z, av=.03):
            t = sur_peau(m, (x, -6, z), (0, 1, 0))
            return V((x, (t[0].y if t else -.5) - av, z))

        # bandeau rouge sur les yeux, liserés d'or
        pts = [(.66 * math.cos(a), .66 * math.sin(a) - .04, 7.1) for a in [k / 16 * math.tau for k in range(17)]]
        tube(m, "rouge", pts, .17, n=6, cote=(0, 0, 1))
        for dz in (.17, -.17):
            tube(m, "or", [(x * 1.03, y * 1.04, z + dz) for x, y, z in pts], .035, n=3, cote=(0, 0, 1))
        # sous le bandeau : sourcils calmes dessinés sur le tissu, nez, bouche grave
        for s in (-1, 1):
            tube(m, "nuit", [(s * .14, -.86, 7.07), (s * .29, -.85, 7.02), (s * .44, -.76, 7.09)], [.03, .045, .02], n=4, cote=(0, 1, 0))
        m.corne("peau", [P(0, 6.98, 0), P(0, 6.83, .1), P(0, 6.75, .04)], .07, n=4)
        tube(m, "rouge", [P(-.15, 6.62), P(0, 6.64, .06), P(.15, 6.62)], [.02, .055, .02], n=4, cote=(0, 1, 0))
        m.bloc("cyan", (0, -.86, 7.1), (.09, .05, .12), n=4)
        # chevelure : calotte, frange, longues mèches
        L(m, courbe([((0, .25, 6.7), .55, .45), ((0, .16, 7.35), .74, .66), ((0, .1, 7.72), .52, .5), ((0, .08, 7.92), .18, .18)], 2), "cheveux", n=12, cote=(1, 0, 0))
        for x, dx, lg in ((-.4, -.3, .5), (-.14, -.14, .42), (.14, .14, .42), (.4, .3, .5)):
            meche(m, "cheveux", (x, -.45, 7.62), (dx, -.45, -.5), lg, .2, .09)
        with m.miroir():
            meche(m, "cheveux", (.62, -.15, 7.4), (.12, -.05, -1), 1.3, .2, .12, cote=(1, 0, 0))
            meche(m, "cheveux", (.45, .4, 7.1), (.14, .12, -1), 1.6, .26, .14, cote=(1, 0, 0))
            # pans courts du bandeau
            L(m, [((.15, .66, 7.1), .09, .04), ((.35, .9, 6.6), .14, .04), ((.45, .92, 6.05), .03, .02)], "rouge", n=4, cote=(1, 0, 0))
        m.bloc("rouge", (0, .72, 7.1), (.2, .14, .18), n=6)
        # diadème de juge
        tube(m, "or", [(-.6, -.2, 7.45), (-.34, -.56, 7.55), (0, -.66, 7.6), (.34, -.56, 7.55), (.6, -.2, 7.45)], .065, n=4, cote=(0, 0, 1))
        m.corne("or", [(0, -.62, 7.6), (0, -.66, 7.95), (0, -.6, 8.2)], .12, n=4)
        with m.miroir():
            m.corne("or", [(.3, -.55, 7.6), (.42, -.55, 7.85), (.52, -.48, 8.0)], .08, n=4)


def aile(m, nom, os_, roles, angles, longueurs, larg):
    m.pivot2(nom, os_[0])
    O = [V(p) for p in os_]
    with m.art(nom + "G"):
        tube(m, "or", O, [.2, .17, .13, .07], n=6, cote=(0, 1, 0))
        m.bloc("or", O[0], (.26, .24, .26), n=6)
        for rang, (nb, kl, dy) in enumerate(((7, 1.0, .12), (6, .6, -.02), (5, .34, -.13))):
            for k in range(nb):
                t = k / (nb - 1)
                i = min(int(t * 3), 2)
                b = O[i].lerp(O[i + 1], t * 3 - i) + V((0, dy, -.04))
                a = math.radians(angles[0] + (angles[1] - angles[0]) * t)
                d = V((math.cos(a), .03, math.sin(a)))
                plume(m, roles[rang], b, d, (longueurs[0] + (longueurs[1] - longueurs[0]) * t) * kl, larg, .05, V((-math.sin(a), 0, math.cos(a))), n=4)


def balance(m):
    """Grande balance tenue à bout de bras : un plateau soigne (cyan), l'autre frappe (rouge)."""
    with m.art("BrasD"):
        x, y, z = -2.45, -.95, 5.55
        tube(m, "or", [(x + .07, y, 4.35), (x, y, 6.3)], .1, n=6)
        m.bloc("or", (x, y, 6.45), (.2, .2, .24), n=6)
        m.corne("or", [(x, y, 6.55), (x, y, 6.85), (x, y, 7.1)], .1, n=4)
        tube(m, "or", [(x - 1.25, y, z + .2), (x - .65, y, z - .02), (x, y, z + .2), (x + .65, y, z - .02), (x + 1.25, y, z + .2)], [.08, .11, .15, .11, .08], n=6, cote=(0, 1, 0))
        m.bloc("nuit", (x, y - .15, z + .2), (.18, .09, .18), n=8)
        for s, lueur in ((-1, "cyan"), (1, "braise")):
            a = V((x + s * 1.25, y, z + .18))
            c = V((x + s * 1.05, y, 3.75 + (.2 if s < 0 else 0)))
            m.bloc("or", a, (.13, .13, .13), n=6)
            for k in range(3):
                q = math.tau * k / 3 + math.pi / 2
                tube(m, "or", [a, c + V((.55 * math.cos(q), .55 * math.sin(q), .12))], .03, n=3)
            revolution(m, "or", [(0, -.24), (.45, -.14), (.66, .1), (.56, .13), (.4, -.03), (0, -.08)], n=9, centre=c)
            m.bloc(lueur, c + V((0, 0, .2)), (.27, .27, .27), n=8)
            m.corne(lueur, [c + V((0, 0, .35)), c + V((0, 0, .6)), c + V((0, 0, .85))], .13, n=4)


def epee(m):
    with m.art("BrasG"):
        x, y = 2.0, -1.0
        tube(m, "nuit", [(x, y, 4.3), (x, y, 5.15)], .11, n=6)
        m.bloc("or", (x, y, 4.2), (.18, .18, .18), n=6)
        tube(m, "or", [(x - .62, y, 5.45), (x - .3, y, 5.18), (x, y, 5.2), (x + .3, y, 5.18), (x + .62, y, 5.45)], [.05, .11, .15, .11, .05], n=6, cote=(0, 1, 0))
        m.bloc("rouge", (x, y - .14, 5.22), (.12, .07, .14), n=6)
        m.loft([(V((x, y, 5.25)), .22, .08), (V((x, y, 6.2)), .28, .09), (V((x, y, 7.8)), .23, .07), (V((x, y, 8.45)), 0, 0)], "cyan", n=4, debut="plat", fin="pointe", cote=(1, 0, 0))
        m.plaque("or", [(x - .06, y - .1, 5.35), (x + .06, y - .1, 5.35), (x, y - .1, 7.4)], .04)


def bras(m):
    for c, s, poignet in (("G", 1, (1.95, -.9, 4.75)), ("D", -1, (-2.3, -.85, 4.8))):
        m.pivot("Bras" + c, (s * .95, 0, 5.85))
        with m.art("Bras" + c):
            e, k, p = V((s * 1.05, 0, 5.75)), V((s * 1.6, -.05, 4.8)), V(poignet)
            tube(m, "ivoire", [e, k], [.27, .22], n=8)
            m.bloc("or", k, (.24, .24, .24), n=6)
            L(m, [(k, .2, .2), (k.lerp(p, .4), .28, .28), (p, .18, .18)], "ivoire", n=8, debut="plat", fin="plat")
            d = (p - k).normalized()
            for t, r in ((.25, .3), (.85, .24)):
                q = k.lerp(p, t)
                m.loft([(q - d * .08, r, r), (q + d * .08, r, r)], "or", n=8, debut="plat", fin="plat")
            poing(m, "peau", p + V((s * .06, -.08, 0)), (0, 0, 1), (s, -.3, 0), .3)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 4.6))
    robe(m)
    torse(m)
    tete(m)
    bras(m)
    balance(m)
    epee(m)
    with m.miroir():
        aile(m, "Aile", [(.5, .55, 5.8), (1.6, .8, 7.0), (3.0, .85, 7.6), (4.3, .85, 8.1)], ("plume", "plumbleu", "plume"), (-80, 25), (1.7, 2.1), .27)
        aile(m, "AileBas", [(.45, .6, 5.0), (1.4, .85, 4.6), (2.3, .9, 4.4), (3.1, .9, 4.4)], ("plumor", "plumor", "plumbleu"), (-92, -20), (1.4, 1.9), .27)


THEME = "lumiere"
COULEURS_EFFET = ((217, 183, 90), (159, 247, 255))
JEU = {"m1": "lame", "allure": "glissant", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
