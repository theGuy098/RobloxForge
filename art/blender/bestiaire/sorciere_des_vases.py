"""Sorcière des vases (fiche 88, sans image) : vieille voûtée au grand chapeau de roseaux, long nez, un œil plus gros, bâton à crâne de poisson, chaudron à la hanche."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "sorciere_des_vases", "Bipede", 6, 4800, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "robe": {"hex": "#3B4A3A", "matiere": "tissu"},
    "brun": {"hex": "#5A3D2B", "matiere": "tissu"},
    "bois": {"hex": "#5A3D2B", "matiere": "bois"},
    "peau": {"hex": "#6E8B5B", "matiere": "peau"},
    "paille": {"hex": "#B7A27D", "matiere": "feuille"},
    "os": {"hex": "#B7A27D", "matiere": "os"},
    "violet": {"hex": "#8E44AD", "matiere": "tissu"},
    "lueur": {"hex": "#9DFF57", "matiere": "lueur"},
    "fer": {"hex": "#3B4A3A", "matiere": "metal"},
    "sombre": {"hex": "#20201C", "matiere": "cuir"},
    "ivoire": {"hex": "#F1ECD8", "matiere": "os"},
}


def lambeaux(m, role, z, rx, ry, cy, nb, long, larg, dec=0.0):
    for k in range(nb):
        a = (k + dec) / nb * math.tau
        o = V((math.cos(a), math.sin(a), 0))
        t = V((-math.sin(a), math.cos(a), 0))
        p = V((o.x * rx, cy + o.y * ry, z))
        bout = p + o * .3 - V((0, 0, long * (1.0 if k % 2 else .7)))
        m.plaque(role, [p - t * larg + V((0, 0, .15)), p + t * larg + V((0, 0, .15)), bout + t * larg * .35, bout + V((0, 0, -.18)), bout - t * larg * .4], .07, normale=o)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .25, 1.8)), ("Poitrine", (0, .25, 2.5)), ("Cou", (0, -.2, 3.4)), ("Tete", (0, -.45, 3.6))):
        m.pivot(n, p)
    for n, p in (("Hanche", (.45, .2, 1.6)), ("Genou", (.5, 0, .9)), ("Pied", (.5, .1, .25)),
                 ("Epaule", (.8, .05, 3.15)), ("Coude", (1.35, -.2, 2.65)), ("Main", (1.45, -.8, 2.8))):
        m.pivot2(n, p)
    with m.miroir():
        with m.art("HancheG"):
            L(m, [((.45, .2, 1.65), .25, .25), ((.5, 0, .9), .17, .17)], "brun", n=6)
        with m.art("GenouG"):
            L(m, [((.5, 0, .95), .17, .17), ((.5, .1, .25), .13, .13)], "peau", n=6)
        with m.art("PiedG"):
            L(m, [((.5, .25, .2), .22, .2), ((.53, -.35, .18), .28, .16)], "sombre", n=7)
            tube(m, "sombre", [(.53, -.4, .17), (.6, -.85, .16), (.68, -1.0, .42)], [.19, .1, .03])
    # robe en trois étages de lambeaux
    with m.art("Bassin"):
        L(m, [((0, .3, .9), 1.15, 1.0), ((0, .28, 1.5), .95, .82), ((0, .25, 2.3), .66, .58)], "robe", n=10, debut="plat", cote=(1, 0, 0))
        lambeaux(m, "robe", 1.15, 1.1, .96, .3, 10, .8, .3)
        lambeaux(m, "brun", 1.65, .93, .82, .28, 9, .62, .27, .5)
        lambeaux(m, "robe", 2.15, .73, .64, .26, 8, .5, .23)
        L(m, [((0, .25, 2.2), .74, .66), ((0, .25, 2.4), .72, .64)], "paille", n=10, debut="plat", fin="plat")
    # buste bossu, cape violette et colliers d'os
    with m.art("Poitrine"):
        L(m, courbe([((0, .25, 2.3), .66, .58), ((0, .35, 2.85), .86, .75), ((0, .2, 3.35), .82, .68), ((0, -.1, 3.65), .45, .4)], k=2), "robe", n=10, cote=(1, 0, 0))
        m.bloc("violet", (0, .65, 3.15), (.86, .6, .68), n=10)
        lambeaux(m, "violet", 3.35, .82, .72, .15, 9, .6, .3)
        for r, z, nb in ((.5, 3.25, 7), (.72, 2.95, 9)):
            for k in range(nb):
                a = -math.pi / 2 + (k / (nb - 1) - .5) * 2.2
                p = V((math.cos(a) * r * 1.15, .25 + math.sin(a) * (r * .5 + .55), z - .35 * math.cos((k / (nb - 1) - .5) * math.pi)))
                m.corne("os", [p + V((0, 0, .1)), p + V((0, -.04, -.22))], .09)
        # dos : fioles et herbes séchées
        for x, r in ((-.5, "lueur"), (0, "violet"), (.5, "lueur")):
            p = V((x, 1.22, 2.65 + abs(x) * .2))
            revolution(m, r, [(0, -.25), (.17, -.18), (.17, .1), (.07, .16), (.07, .28), (0, .29)], n=8, centre=p)
            tube(m, "bois", [p + V((0, -.2, .45)), p + V((0, 0, .26))], .04, n=4)
        for x in (-.75, -.28, .28, .75):
            meche(m, "paille", (x, 1.05, 3.05), (x * .2, .25, -1), .75, .16, .08, n=4)
    with m.art("Cou"):
        L(m, [((0, -.05, 3.45), .32, .3), ((0, -.45, 3.75), .28, .28)], "peau", n=8)
    # tête : grand nez crochu, un œil bien plus gros, menton en galoche
    with m.art("Tete"):
        L(m, courbe([((0, -.1, 3.95), .5, .5), ((0, -.55, 4.05), .75, .68), ((0, -1.05, 3.92), .58, .52), ((0, -1.22, 3.72), .3, .28)], k=2), "peau", n=10)
        L(m, courbe([((0, -1.05, 4.08), .2, .22), ((0, -1.55, 3.98), .2, .2), ((0, -1.88, 3.74), .2, .19), ((0, -1.98, 3.42), .06, .07)], k=2), "peau", n=8)
        m.bloc("peau", (.12, -1.75, 3.98), (.08, .08, .08), n=5)
        # gros œil (à sa droite) et petit œil plissé
        for x, z, r, y in ((-.36, 4.18, .34, -1.07), (.35, 4.14, .2, -1.14)):
            m.bloc("sombre", (x, y + .06, z), (r * 1.18, r * .6, r * 1.18), n=10)
            m.bloc("lueur", (x, y - r * .25, z), (r, r * .55, r), n=10)
            m.bloc("sombre", (x, y - r * .8, z), (r * .34, r * .2, r * .4), n=6)
            m.bloc("ivoire", (x + r * .3, y - r * .98, z + r * .32), (r * .14, r * .06, r * .14), n=4)
        tube(m, "paille", [(-.8, -1.0, 4.4), (-.4, -1.35, 4.6), (-.05, -1.2, 4.42)], [.05, .12, .06])
        tube(m, "paille", [(.06, -1.22, 4.3), (.35, -1.36, 4.33), (.72, -1.08, 4.5)], [.05, .11, .05])
        tube(m, "sombre", [(-.42, -1.02, 3.62), (-.15, -1.24, 3.5), (.2, -1.24, 3.52), (.45, -1.0, 3.68)], .06)
        m.crocs("ivoire", [(-.14, -1.27, 3.5)], (0, -.1, 1), .2, .07)
        L(m, courbe([((0, -.7, 3.55), .42, .24), ((0, -1.2, 3.34), .25, .17), ((0, -1.55, 3.36), .06, .07)], k=2), "peau", n=8)
        with m.miroir():
            tube(m, "peau", [(.68, -.55, 4.05), (1.05, -.45, 4.2), (1.35, -.3, 4.45)], [.2, .14, .02])
            for i, (x, y) in enumerate(((.66, -.3), (.55, .05), (.7, -.6))):
                meche(m, "paille", (x, y, 4.35), (.2, .1 + i * .1, -1), 1.15 - i * .12, .12, .07, n=4)
    # chapeau : large bord de roseaux tressés, cône tordu
    with m.art("Tete"):
        c = V((0, -.35, 4.8))
        axe = V((0, .06, 1)).normalized()
        revolution(m, ["paille", "bois", "paille", "paille"], [(.55, -.05), (1.55, -.14), (1.62, -.04), (1.05, .1), (.66, .16)], n=10, axe=axe, centre=c)
        L(m, [((0, -.33, 4.88), .74, .74), ((0, -.3, 5.12), .66, .66)], "bois", n=10, debut="plat", fin="plat", cote=(1, 0, 0))
        L(m, courbe([((0, -.3, 5.07), .63, .63), ((0, -.22, 5.55), .42, .42), ((.12, -.05, 5.98), .25, .25), ((.45, .2, 6.18), .14, .14), ((.8, .42, 5.95), .03, .03)], k=2), "paille", n=10, cote=(1, 0, 0))
        for k in range(16):
            a = k / 16 * math.tau
            o = V((math.cos(a), math.sin(a), 0))
            meche(m, "paille" if k % 3 else "bois", c + o * 1.35 - V((0, 0, .06)), o + V((0, 0, -.22 if k % 2 else -.05)), .55 if k % 2 else .4, .16, .06, n=4)
        for x, y in ((-.5, -.75), (.55, .05)):
            tube(m, "paille", [(x, y, 5.05), (x * 1.35, y, 5.82)], [.05, .03], n=4)
            tube(m, "bois", [(x * 1.35, y, 5.78), (x * 1.42, y, 6.1)], .09, n=6)
    # bras maigres, manches en lambeaux, longs doigts crochus
    for c, s in (("G", 1), ("D", -1)):
        e, k, p = (.75 * s, .05, 3.18), (1.35 * s, -.2, 2.65), (1.45 * s, -.8, 2.8)
        with m.art("Epaule" + c):
            L(m, [(e, .3, .3), (k, .24, .24)], "robe", n=8)
        with m.art("Coude" + c):
            L(m, [(k, .22, .22), (V(k).lerp(V(p), .55), .3, .32)], "robe", n=8, fin="plat")
            meche(m, "violet", V(k).lerp(V(p), .35), (0, 0, -1), .65, .2, .07, cote=(0, 1, 0), n=4)
            L(m, [(V(k).lerp(V(p), .45), .13, .13), (p, .12, .12)], "peau", n=6)
    with m.art("MainD"):
        poing(m, "peau", (-1.5, -1.0, 2.8), (0, 0, 1), (0, -1, 0), .28)
    with m.art("MainG"):
        main_ouverte(m, "peau", (1.45, -.8, 2.8), (.15, -1, -.05), (0, 0, 1), .28, ongles="sombre", plie=.5, doigts=3, longueur=1.35)
    # bâton tordu, crâne de poisson et flamme verte
    with m.art("MainD"):
        tube(m, "bois", [(-1.4, -.95, .1), (-1.55, -1.02, 1.3), (-1.45, -.98, 2.4), (-1.52, -1.0, 3.3), (-1.68, -1.0, 4.1), (-1.5, -1.0, 4.65)], [.09, .12, .14, .13, .15, .17], n=7)
        c = V((-1.5, -1.05, 5.0))
        # crâne vu de profil et de trois quarts : long museau osseux, orbite luisante, mâchoire à dents
        L(m, [(c + V((0, .4, 0)), .18, .3), (c + V((0, 0, .06)), .28, .36), (c + V((0, -.45, .02)), .2, .22), (c + V((0, -.85, -.02)), .07, .08)], "os", n=8)
        L(m, [(c + V((0, .15, -.3)), .17, .09), (c + V((0, -.45, -.4)), .12, .07), (c + V((0, -.75, -.36)), .04, .04)], "os", n=6)
        for y in (-.25, -.42, -.59, -.74):
            m.crocs("ivoire", [c + V((0, y, -.12))], (0, 0, -1), .16, .05)
        for x in (-1, 1):
            m.bloc("sombre", c + V((x * .25, -.05, .1)), (.08, .17, .17), n=8)
            m.bloc("lueur", c + V((x * .31, -.07, .1)), (.06, .09, .09), n=6)
        for k in range(4):
            meche(m, "os", c + V((0, .35 - k * .2, .3)), (0, .7, 1), .55 - k * .06, .07, .05, cote=(1, 0, 0), n=4)
        for s in (-1, 1):
            meche(m, "os", c + V((0, .4, s * .1)), (0, 1, s * .7), .55, .12, .05, cote=(1, 0, 0), n=4)
        tube(m, "violet", [c + V((0, .15, -.45)), c + V((.0, .35, -1.05))], [.05, .03])
        m.bloc("lueur", c + V((0, .36, -1.15)), (.12, .12, .15), n=6)
    # chaudron-besace à la hanche gauche, bouillon à bulles
    with m.art("Bassin"):
        c = V((1.35, -.35, 1.3))
        revolution(m, ["fer"] * 6 + ["lueur"], [(0, 0), (.4, .05), (.62, .3), (.65, .6), (.52, .88), (.62, .95), (.62, 1.03), (.46, 1.03), (0, 1.0)], n=10, centre=c)
        L(m, [(c + V((0, 0, .46)), .68, .68), (c + V((0, 0, .6)), .68, .68)], "bois", n=10, debut="plat", fin="plat", cote=(1, 0, 0))
        for x, y, z, r in ((-.2, -.15, 1.12, .2), (.18, .1, 1.1, .14), (.05, -.28, 1.3, .1), (-.1, .2, 1.45, .08), (.3, -.2, 1.55, .06)):
            m.bloc("lueur", c + V((x, y, z)), (r, r, r), n=6, k=2)
        m.bloc("lueur", c + V((.35, -.55, .82)), (.1, .08, .2), n=5)
        for dy in (-.45, .45):
            tube(m, "bois", [c + V((-.1, dy, 1.0)), (.95, -.15 + dy * .7, 2.15), (.65, .1 + dy * .5, 2.35)], .07, n=5)


THEME = "poison"
JEU = {"m1": "crachat", "allure": "boiteux", "cone": {"variante": "tourbillon", "effet": "poison"}, "charge": {"variante": "ruee"}}
