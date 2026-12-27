"""Chacal sentinelle (fiche 93) : gardien funéraire debout, oreilles immenses cerclées d'or, collier royal, lance à croissant, pagne de lin."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "chacal_sentinelle", "BipedeBestial", 6.5, 4000, "commun"
ARTICULATIONS_EN_PLUS = {"Queue": "Bassin"}
MATIERES = {
    "nuit": {"hex": "#2B2B3A", "matiere": "poil"},
    "ardoise": {"hex": "#4A4A63", "matiere": "poil"},
    "or": {"hex": "#D4A73C", "matiere": "metal"},
    "turquoise": {"hex": "#2E7F8F", "matiere": "tissu"},
    "lin": {"hex": "#E9DCC0", "matiere": "tissu"},
    "oeil": {"hex": "#FF8A2B", "matiere": "lueur"},
    "bois": {"hex": "#6B4A2E", "matiere": "bois"},
    "bouche": {"hex": "#7A2E3A", "matiere": "peau"},
    "sombre": {"hex": "#14141C", "matiere": "cuir"},
    "ivoire": {"hex": "#F6F0DA", "matiere": "os"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .1, 2.3)), ("Poitrine", (0, .1, 2.9)), ("Cou", (0, .05, 3.9)), ("Tete", (0, 0, 4.45)), ("Queue", (0, .55, 2.25))):
        m.pivot(n, p)
    # jambes digitigrades : genou en avant, jarret en arrière, pattes de chien
    for c, s in (("G", 1), ("D", -1)):
        jambe(m, c, (.45 * s, .1, 2.2), (.55 * s, -.35, 1.35), (.58 * s, .38, .68), (.36, .25, .17), ("nuit", "nuit", "ardoise"), (.2, .7, .28))
        with m.art("Pied" + c):
            L(m, [((.58 * s, .38, .72), .17, .17), ((.6 * s, -.02, .2), .17, .17)], "ardoise", n=7)
            for dx in (-.14, .14):
                m.griffe("ivoire", (.58 * s + dx, -.45, .14), (0, -1, 0), .22, .075)
            L(m, [((.58 * s, .27, .77), .23, .23), ((.59 * s, .16, .62), .23, .23)], "or", n=6, debut="plat", fin="plat")
    # pagne plissé, ceinture, tablier
    with m.art("Bassin"):
        L(m, [((0, .1, 1.35), .98, .66), ((0, .12, 1.9), .82, .56), ((0, .1, 2.45), .56, .42)], "lin", n=9, debut="plat", cote=(1, 0, 0))
        L(m, [((0, .1, 2.3), .66, .5), ((0, .1, 2.62), .62, .46)], "or", n=6, debut="plat", fin="plat", cote=(1, 0, 0))
        with m.miroir():
            for a in (-1.1, -.4, .3, 1.0):
                p = V((.84 * math.cos(a), .12 + .57 * math.sin(a), 1.9))
                meche(m, "lin", p, (math.cos(a) * .25, math.sin(a) * .25, -1), .65, .17, .06, cote=(-math.sin(a), math.cos(a), 0), n=4)
        m.plaque("or", [(-.34, -.46, 2.35), (.34, -.46, 2.35), (.3, -.72, 1.25), (0, -.76, .98), (-.3, -.72, 1.25)], .09)
        m.plaque("turquoise", [(-.23, -.53, 2.3), (.23, -.53, 2.3), (.2, -.78, 1.32), (0, -.81, 1.14), (-.2, -.78, 1.32)], .09)
        for z, y in ((1.75, -.72),):
            boite(m, "or", (0, y, z), (.44, .08, .09))
        m.bloc("turquoise", (0, -.5, 2.45), (.17, .12, .15), n=6)
    with m.art("Queue"):
        ch = [(0, .45, 2.3), (0, 1.0, 1.95), (0, 1.45, 1.45), (0, 1.75, 1.05), (0, 2.1, .85)]
        L(m, [(p, r, r) for p, r in zip(ch, (.17, .28, .38, .3, .03))], lambda f: "nuit" if f.t < .75 else "ardoise", n=8, cote=(1, 0, 0), fin="pointe")
        for i in (2, 3):
            for dx in (-.18, .18):
                meche(m, "ardoise", V(ch[i]) + V((dx, .12, .1)), (dx, .7, -.55), .5, .15, .08, n=4)
    # torse : taille fine, épaules larges, collier à trois rangs de plaques
    with m.art("Poitrine"):
        L(m, courbe([((0, .1, 2.45), .52, .4), ((0, .08, 2.95), .55, .42), ((0, .05, 3.5), .86, .56), ((0, .1, 3.9), .8, .48), ((0, .1, 4.1), .34, .3)], k=2), "nuit", n=9, cote=(1, 0, 0))
        for k, z in enumerate((2.8, 3.02)):
            tube(m, "ardoise", [(-.3, -.33, z + .04), (0, -.42, z - .02), (.3, -.33, z + .04)], [.04, .08, .04], n=5, cote=(0, 1, 0))
        for r, z, role, t in ((.52, 4.0, "or", .16), (.78, 3.86, "turquoise", .17), (1.04, 3.7, "or", .15)):
            pts = []
            for k in range(13):
                a = k / 12 * math.tau + math.pi / 2
                x, y = math.cos(a) * r, math.sin(a)
                pts.append(V((x, .08 + y * r * .66, z + y * r * (.34 if y < 0 else .08))))
            tube(m, role, pts, t * .72, n=4, cote=(0, 0, 1))
        for k in range(9):
            a = math.radians(200 + k * 140 / 8)
            x, q = math.cos(a) * 1.1, -math.sin(a)
            meche(m, "turquoise" if k % 2 else "lin", (x, .08 - q * .74, 3.7 - q * .42), (x * .25, -q * .2, -1), .34, .12, .07, cote=(1, 0, 0), n=4)
        m.bloc("oeil", (0, -.86, 3.3), (.14, .09, .17), n=6)
    with m.art("Cou"):
        L(m, [((0, .1, 3.9), .34, .34), ((0, .02, 4.55), .32, .32)], "nuit", n=7, cote=(1, 0, 0))
        L(m, [((0, .05, 4.2), .39, .39), ((0, .04, 4.34), .39, .39)], "or", n=7, debut="plat", fin="plat", cote=(1, 0, 0))
    # tête : crâne large, long museau fin de chacal, gueule entrouverte
    haut = [((0, .4, 4.82), .42, .4), ((0, -.05, 4.9), .6, .46), ((0, -.55, 4.75), .42, .3), ((0, -1.05, 4.66), .24, .2), ((0, -1.55, 4.66), .17, .15)]
    bas = [((0, .3, 4.52), .36, .18), ((0, -.1, 4.5), .4, .18), ((0, -.6, 4.47), .27, .13), ((0, -1.05, 4.47), .17, .09), ((0, -1.42, 4.48), .11, .07)]
    gueule(m, haut, bas, (0, .1, 4.6), .19, lambda f: "nuit", lambda f: "ardoise",
           dents_haut=[(.62, .8, .1), (.73, .8, .09), (.86, .8, .17)], dents_bas=[(.68, .8, .08), (.82, .8, .13)], r_dent=.05, n=6)
    with m.art("Tete"):
        m.bloc("sombre", (0, -1.62, 4.75), (.14, .11, .1), n=7)
        tube(m, "ardoise", [(0, -.45, 5.06), (0, -1.0, 4.86), (0, -1.5, 4.8)], [.13, .1, .07], n=6)
        with m.miroir():
            # regard : grand oeil orange, khôl étiré vers la tempe, sourcil d'or
            m.oeil((.33, -.55, 4.98), (.5, -1, .25), .24, .15, incl=.32)
            tube(m, "or", [(.13, -.72, 5.08), (.38, -.62, 5.22), (.6, -.3, 5.22)], [.035, .06, .02], n=5)
            tube(m, "sombre", [(.48, -.5, 4.98), (.64, -.28, 5.0), (.7, .0, 5.12)], [.06, .05, .01], n=5)
            tube(m, "or", [(.36, -.66, 4.83), (.4, -.6, 4.62)], [.035, .01], n=5)
            meche(m, "ardoise", (.45, .05, 4.65), (.8, .55, -.45), .55, .18, .09, n=4)
            meche(m, "nuit", (.4, .3, 4.85), (.6, 1, -.3), .5, .2, .1, n=4)
            # oreilles immenses cerclées d'or
            b, p = V((.36, .12, 5.12)), V((.95, .2, 6.95))
            dedans = [(.14, .12, 5.12), (.72, .12, 5.15), (.98, .2, 5.85), (p.x, p.y, p.z), (.52, .18, 6.2), (.2, .14, 5.55)]
            m.plaque("nuit", [(x, .2, z) for x, y, z in dedans], .16)
            tube(m, "or", [dedans[0], dedans[5], dedans[4], dedans[3]], [.08, .085, .085, .06], n=6, cote=(0, 1, 0))
            tube(m, "or", [dedans[1], dedans[2], dedans[3]], [.08, .085, .06], n=6, cote=(0, 1, 0))
            m.plaque("turquoise", [(x, .06, z) for x, z in ((.29, 5.32), (.66, 5.34), (.81, 5.9), (.87, 6.45), (.57, 6.02), (.35, 5.6))], .12)
        # coiffe : bandeau d'or et pans rayés derrière la tête
        tube(m, "or", [(-.56, -.05, 5.05), (-.34, -.4, 5.24), (0, -.48, 5.3), (.34, -.4, 5.24), (.56, -.05, 5.05)], .07, n=4, cote=(0, 0, 1))
        m.bloc("turquoise", (0, -.52, 5.32), (.1, .07, .13), n=6)
        with m.miroir():
            for i, z in enumerate((4.75, 4.45, 4.15)):
                L(m, [((.5 + i * .05, .2 + i * .04, z + .12), .2, .12), ((.53 + i * .05, .22 + i * .04, z - .13), .21, .12)], "or" if i % 2 else "turquoise", n=6,
                  debut="plat", fin="plat", cote=(1, 0, 0))
    # bras à bracelets ; la droite porte la lance
    for c, s in (("G", 1), ("D", -1)):
        e, k = V((.95 * s, .1, 3.72)), V((1.28 * s, .12, 2.95))
        p = V((1.36 * s, -.5, 2.55)) if s < 0 else V((1.4 * s, -.12, 2.25))
        bras(m, c, e, k, p, (.3, .21, .16), ("nuit", "nuit"))
        with m.art("Epaule" + c):
            m.bloc("or", (.92 * s, .1, 3.82), (.34, .36, .22), n=8)
            a = e.lerp(k, .55)
            L(m, [(a, .27, .27), (a + (k - e).normalized() * .16, .26, .26)], "or", n=7, debut="plat", fin="plat")
        with m.art("Coude" + c):
            d = p - k
            L(m, [(k + d * .5, .23, .23), (k + d * .92, .21, .21)], "or", n=7, debut="plat", fin="plat")
            L(m, [(k + d * .66, .255, .255), (k + d * .76, .25, .25)], "turquoise", n=7, debut="plat", fin="plat")
        with m.art("Main" + c):
            if s < 0:
                poing(m, "ardoise", (-1.4, -.66, 2.5), (0, 0, 1), (0, -1, 0), .27)
                x, y = -1.4, -.68
                tube(m, "bois", [(x, y, .35), (x, y, 5.15)], .09, n=5)
                for z in (.4, 2.9, 5.05):
                    L(m, [((x, y, z), .14, .14), ((x, y, z + .15), .14, .14)], "or", n=6, debut="plat", fin="plat", cote=(1, 0, 0))
                croissant = [(x + .48 * math.sin(a), y, 5.72 - .46 * math.cos(a)) for a in (-2.35, -1.7, -1.0, 0, 1.0, 1.7, 2.35)]
                tube(m, "or", croissant, [.02, .09, .13, .17, .13, .09, .02], n=6, cote=(0, 1, 0))
                m.corne("lin", [(x, y, 5.3), (x, y, 5.85), (x, y, 6.35)], .16, n=4, plat=.45)
                for dx in (-.14, .14):
                    meche(m, "turquoise", (x + dx, y, 5.1), (dx, 0, -1), .55, .1, .05, cote=(1, 0, 0), n=4)
            else:
                main_ouverte(m, "ardoise", p, (.12, -.2, -1), (1, 0, 0), .24, ongles="ivoire", doigts=3)


THEME = "sable"
COULEURS_EFFET = ((212, 167, 60), (255, 138, 43))
JEU = {"m1": "lame", "allure": "standard", "cone": {"variante": "cri", "effet": "etourdit"}, "charge": {"variante": "ruee"}}
