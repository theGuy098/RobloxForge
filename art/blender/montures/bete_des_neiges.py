"""Bête des neiges : colosse laineux des crêtes, garrot bossu, face bleu nuit, cornes de bélier en glace ; feutre rouge, cordes, grelots et fanal."""
from outils_montures import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "bete_des_neiges", "Quadrupede", 5.60, 3650, "elite"
MATIERES = {
    "robe": {"hex": "#DDE6EC", "matiere": "poil", "lisse": True, "force": .6, "variation": .25},
    "laine": {"hex": "#C3D2DE", "hex2": "#F0F4F5", "matiere": "poil"},
    "laine2": {"hex": "#9DB4C8", "hex2": "#DCE7EE", "matiere": "poil"},
    "nuit": {"hex": "#3E5470", "matiere": "peau", "lisse": True, "force": .6},
    "nuit2": {"hex": "#2A3A52", "matiere": "peau"},
    "glace": {"hex": "#6FA9C9", "hex2": "#D5F0F7", "matiere": "cristal", "force": .7},
    "griffe": {"hex": "#26303E", "matiere": "os"},
    "cuir": {"hex": "#7A4A2C", "matiere": "cuir", "force": .3, "echelle": .55},
    "cuir_fonce": {"hex": "#4A2C1C", "matiere": "cuir", "force": .3, "echelle": .55},
    "feutre": {"hex": "#A8302F", "matiere": "tissu"},
    "lisere": {"hex": "#F0E3C4", "matiere": "tissu"},
    "corde": {"hex": "#C9A76C", "matiere": "tissu"},
    "laiton": {"hex": "#CF9F45", "matiere": "metal"},
    "lueur": {"hex": "#FFC766", "matiere": "lueur"},
    "oeil": {"hex": "#7FD6F2", "matiere": "peau", "force": .2},
    "sombre": {"hex": "#141B26", "matiere": "peau", "force": .2},
    "ivoire": {"hex": "#F4F1E8", "matiere": "os", "force": .2},
}
TR = Tronc([(-1.98, 3.42, .42, .50, .55, .1, .1), (-1.74, 3.45, .72, 1.18, .90, .2, .1), (-1.16, 3.56, .86, 1.44, 1.06, .32, .12), (-.66, 3.50, .91, 1.08, 1.06, .26, .1),
            (0, 3.42, .93, .86, 1.00, .18, .06), (.62, 3.44, .91, .86, .92, .16, .06), (1.18, 3.50, .88, .90, .84, .16, .08), (1.64, 3.46, .82, .82, .80, .14, .1),
            (1.98, 3.30, .60, .60, .66, .14, .1), (2.16, 3.20, .32, .36, .42, .1, .1)])


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.35, 3.6)), ("Colonne", (0, .3, 3.6)), ("Poitrine", (0, -.95, 3.6)), ("Cou", (0, -1.50, 3.9)), ("Tete", (0, -2.24, 4.35)),
                 ("Machoire", (0, -2.62, 3.85)), ("Queue1", (0, 2.05, 3.5)), ("Queue2", (0, 2.38, 3.2)), ("Garrot", (0, -1.16, 4.78))):
        m.pivot(n, p)
    TR.poser(m, "robe", -.95, .95)
    jambes(m, ((.42, -1.02, 4.10), (.62, -1.36, 3.36), (.68, -1.06, 2.52), (.69, -1.12, 1.30), (.69, -1.06, .46), (.69, -1.14, 0)),
           ((.48, 1.32, 3.96), (.64, 1.38, 3.22), (.69, .98, 2.28), (.67, 1.76, 1.30), (.67, 1.62, .46), (.67, 1.54, 0)), 1.28, ("robe", "nuit", "nuit"), patte="griffe", larg_sabot=.98, limite=1)
    with m.miroir():                                               # jambières de laine
        for art, c, r in (("CoudeAvG", (.69, -1.10, 1.28), .27), ("PatteArG", (.67, 1.74, 1.22), .25)):
            with m.art(art):
                for k in range(3):
                    a = k / 3 * math.tau + .6
                    meche(m, "laine2" if k % 2 else "laine", V(c) + V((math.cos(a) * r * .6, math.sin(a) * r * .6, .12)), (math.cos(a) * .35, math.sin(a) * .35, -1), .62, .22, .10, cote=(-math.sin(a), math.cos(a), 0), n=3)

    # toison pendante : deux rangs de mèches sous les flancs, bosse ébouriffée
    with m.miroir():
        for k in range(6):
            y = -1.50 + k * .60
            art = "Poitrine" if y < -.95 else "Colonne" if y < .95 else "Bassin"
            with m.art(art):
                meche(m, "laine" if k % 2 else "laine2", TR.pt(y, -14, -.04), (.16, .10, -1), 1.42 - .07 * abs(k - 2), .40, .14, cote=(0, 1, 0), n=4)
    with m.art("Poitrine"):
        for x, y, z, lg in ((.22, -1.12, 4.90, .62), (-.22, -1.12, 4.90, .62)):
            meche(m, "laine", (x, y, z), (x * 1.2, 1, .05), lg, .28, .12, cote=(1, 0, 0), n=4)

    enc = courbe([((0, -1.30, 3.82), .70, .90), ((0, -1.86, 4.10), .60, .72), ((0, -2.28, 4.24), .50, .56)], k=2)
    with m.art("Cou"):
        L(m, enc, "robe", n=8)
        for k in range(8):                                         # crinière et fanon en couronne
            a = k / 8 * math.tau + math.pi / 2
            o = V((math.cos(a) * .60, .10 * math.sin(a), math.sin(a) * .62))
            meche(m, "laine" if k % 2 else "laine2", V((0, -1.86, 4.10)) + o, (o.x * .55, .75 if o.z > 0 else .25, o.z * .5 - (.0 if o.z > 0 else .7)), .86 if o.z > 0 else 1.12, .31, .13, cote=(-math.sin(a), 0, math.cos(a)), n=4)

    H = Repere((0, -2.20, 4.46), (0, -3.40, 3.72))
    with m.art("Tete"):
        L(m, [(H(-.16), .42, .36), (H(.10), .52, .43), (H(.42), .47, .38, .42), (H(.72), .36, .30, .32), (H(1.02), .33, .28, .28), (H(1.30), .31, .24, .24), (H(1.44), .19, .14, .15)],
          lambda f: "nuit" if f.i >= 2 else "robe", n=8)
        L(m, [(H(1.24, .16), .17, .08), (H(1.42, .10), .18, .12), (H(1.49, .02), .10, .07)], "nuit2", n=4)
        with m.miroir():
            m.oeil(tuple(H(.58, .12, .36)), tuple(H.vers(.55, .25, 1)), .125, .115, incl=.22, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False, cerne=1.3)
            L(m, [(H(.44, .36, .12), .10, .07), (H(.56, .32, .34), .13, .08), (H(.54, .18, .50), .06, .05)], "laine", n=4, cote=tuple(H.d))      # arcade laineuse
            # corne de bélier : spirale en glace
            S = []
            for k in range(7):
                t = k / 6
                a = -.5 + t * 5.0
                r = .46 - .12 * t
                S.append((H(.02, .22, .50) + V((.06 + .46 * t, .30 - math.cos(a) * r * 1.05 + .10, math.sin(a) * r + .16)), .20 * (1 - t) ** .7, .22 * (1 - t) ** .7))
            L(m, S, "glace", n=5, fin="pointe", cote=(1, 0, 0))
            tube(m, "corde", [H(.86, -.02, .345), H(.50, -.16, .455), H(.10, -.10, .53)], .045, n=3)
            for x, a, lg in ((.24, .50, .66),):
                meche(m, "laine", H(a, -.30, x), (x * .4, .10, -1), lg, .17, .09, cote=(1, 0, 0), n=4)
        tube(m, "corde", [H(.86, .30, 0), H(.86, .22, .24), H(.86, -.02, .345), H(.86, -.42, .18), H(.86, -.42, -.18), H(.86, -.02, -.345), H(.86, .22, -.24), H(.86, .30, 0)], .045, n=3, cote=tuple(H.d))
        for x in (.12, -.12):
            meche(m, "laine", H(-.05, .40, x), H.vers(1, .05, x * 1.2), .52, .18, .09, cote=(1, 0, 0), n=4)
    m.pivot("Mors", tuple(H(.86, -.04, .37)))
    with m.art("Machoire"):
        L(m, [(H(.44, -.28), .30, .17), (H(.90, -.27), .24, .13), (H(1.26, -.22), .20, .09)], "nuit", n=6)
        with m.miroir():
            L(m, [(H(1.16, -.18, .15), .045, .045), (H(1.20, .05, .19), 0, 0)], "ivoire", n=4, fin="pointe", debut="rien")
        meche(m, "laine", H(.98, -.34, 0), (0, .05, -1), .60, .20, .11, cote=(1, 0, 0), n=4)

    with m.art("Queue1"):
        L(m, [((0, 1.98, 3.52), .22, .20), ((0, 2.28, 3.40), .30, .24), ((0, 2.44, 3.10), .28, .22)], "laine", n=5)
    with m.art("Queue2"):
        L(m, [((0, 2.38, 3.26), .28, .22), ((0, 2.54, 2.86), .32, .24), ((0, 2.56, 2.20), 0, 0)], "laine", n=5, fin="pointe")

    with m.art("Colonne"):
        S = dict(cuir="cuir", fonce="cuir_fonce", tapis="feutre", lisere="lisere", metal="laiton")
        p = selle(m, TR, -.84, .40, 38, S, hauteurs=(.34, .18, .40), etriers=True, quartier=(22, 48))
        L(m, [((-.56, .68, 4.52), .19, .19), ((.56, .68, 4.52), .19, .19)], "corde", n=5, cote=(0, 1, 0))
        with m.miroir():
            L(m, [((.27, .68, 4.52), .215, .215), ((.36, .68, 4.52), .215, .215)], "feutre", n=6, cote=(0, 1, 0))
            for y in (-.72, .62):
                revolution(m, "laiton", [(0, -.07), (.075, 0), (0, .08)], n=5, centre=tuple(TR.pt(y, 11, .13)))
        # fanal suspendu à l'arrière gauche
        c = TR.pt(.74, 26, .26)
        tube(m, "cuir_fonce", [(.50, .70, 4.52), c + V((.02, 0, .22))], .035, n=3, cote=(0, 1, 0))
        revolution(m, "laiton", [(0, .24), (.17, .12), (.15, .09), (0, .09)][::-1], n=6, centre=tuple(c))
        revolution(m, "lueur", [(0, -.17), (.11, -.16), (.11, .09), (0, .10)], n=6, centre=tuple(c))
        revolution(m, "laiton", [(0, -.24), (.14, -.23), (.14, -.16), (0, -.155)], n=6, centre=tuple(c))
    with m.art("Poitrine"):
        poitrail(m, TR, "robe", "corde", -.94, 3.36, -2.02, r=.065, medaille="laiton", k=1.05)
