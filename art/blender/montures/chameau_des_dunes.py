"""Chameau des dunes : deux bosses, cou en col de cygne, longues pattes à coussinets ; tapis safran et grenat à pompons, calé entre les bosses."""
from outils_montures import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "chameau_des_dunes", "Quadrupede", 6.68, 3600, "commun"
MATIERES = {
    "robe": {"hex": "#C99C62", "matiere": "poil", "lisse": True, "force": .45, "variation": .25},
    "laine": {"hex": "#8F6234", "matiere": "poil", "hex2": "#A97A45"},
    "clair": {"hex": "#E0C292", "matiere": "poil", "lisse": True, "force": .4, "variation": .2},
    "rose": {"hex": "#A8745C", "matiere": "peau"},
    "pied": {"hex": "#9A744A", "matiere": "cuir", "force": .4},
    "ongle": {"hex": "#4A3728", "matiere": "os"},
    "cuir": {"hex": "#8C2F2B", "matiere": "tissu"},
    "cuir_fonce": {"hex": "#5B2420", "matiere": "cuir", "force": .3, "echelle": .55},
    "tapis": {"hex": "#B23A30", "matiere": "tissu"},
    "safran": {"hex": "#EBA93A", "matiere": "tissu"},
    "turquoise": {"hex": "#2F9C97", "matiere": "tissu"},
    "cuivre": {"hex": "#C47A3D", "matiere": "metal"},
    "oeil": {"hex": "#7A4A22", "matiere": "peau", "force": .2},
    "sombre": {"hex": "#2A1B12", "matiere": "peau", "force": .2},
    "ivoire": {"hex": "#F4ECDC", "matiere": "os", "force": .2},
}
TR = Tronc([(-1.96, 3.80, .34, .42, .46, .1, .1), (-1.76, 3.80, .55, .74, .78, .2, .12), (-1.20, 3.86, .68, .92, 1.02, .30, .15), (-.70, 3.86, .78, .88, .96, .22, .12),
            (-.05, 3.90, .84, .80, .84, .18, .08), (.55, 3.98, .80, .80, .66, .18, .08), (1.15, 4.02, .72, .82, .50, .22, .08), (1.62, 3.98, .66, .74, .62, .26, .1),
            (1.98, 3.84, .48, .58, .66, .2, .1), (2.18, 3.74, .28, .36, .44, .1, .1)])


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.4, 4.1)), ("Colonne", (0, .3, 4.1)), ("Poitrine", (0, -.95, 4.05)), ("Cou", (0, -1.6, 4.0)), ("Tete", (0, -3.02, 6.00)),
                 ("Machoire", (0, -3.30, 5.78)), ("Queue1", (0, 2.08, 4.2)), ("Queue2", (0, 2.40, 3.45)), ("Garrot", (0, -1.2, 4.78))):
        m.pivot(n, p)
    # échancrure entre les bosses : le dos reste libre pour le cavalier
    TR.poser(m, lambda f: "laine" if f.h < -.9 and f.i < 4 else "robe", -.95, .95)
    jambes(m, ((.34, -1.06, 4.42), (.48, -1.36, 3.66), (.56, -1.08, 3.02), (.56, -1.14, 1.74), (.56, -1.09, .48), (.56, -1.20, 0)),
           ((.42, 1.38, 4.52), (.55, 1.42, 3.78), (.57, .98, 2.96), (.56, 1.74, 1.86), (.56, 1.62, .48), (.56, 1.50, 0)), .92, ("robe", "clair", "pied"), patte="coussin", larg_sabot=1.12)
    with m.miroir():                                               # callosités des genoux
        with m.art("CoudeAvG"):
            m.bloc("pied", (.56, -1.30, 1.74), (.12, .07, .16), n=4, k=1)

    def bosse(y, h, avance, l=.46, p=.52):
        b = lambda z, k, a: ((0, y + a, z), l * k, p * k)
        L(m, [b(4.28, 1.50, 0), b(4.66, 1.26, 0), b(5.06, .98, avance * .3), b(h - .28, .64, avance * .7), b(h, .32, avance)], lambda f: "laine" if f.i >= 3 else "robe", n=7, fin="rond", debut="rien")
        for k in range(4):
            a = k / 4 * math.tau + .3
            meche(m, "laine", (math.cos(a) * l * .40, y + avance * .8 + math.sin(a) * p * .42, h - .18), (math.cos(a) * .55, math.sin(a) * .55, -.8), .46, .17, .08, cote=(-math.sin(a), math.cos(a), 0), n=4)
    with m.art("Poitrine"):
        bosse(-1.20, 5.66, -.08, .42, .44)
    with m.art("Bassin"):
        bosse(1.12, 5.80, .10, .46, .50)

    enc = courbe([((0, -1.45, 3.98), .44, .66), ((0, -2.08, 3.78), .35, .52), ((0, -2.66, 4.06), .28, .42), ((0, -2.94, 4.84), .24, .36), ((0, -2.96, 5.48), .215, .30), ((0, -2.98, 5.92), .21, .27)], k=2)
    with m.art("Cou"):
        L(m, enc, "robe", n=8)
        for k, (y, z, lg) in enumerate(((-1.72, 3.40, .62), (-2.10, 3.34, .70), (-2.50, 3.46, .74), (-2.86, 3.80, .74), (-3.14, 4.30, .66), (-3.22, 4.84, .54))):   # fanon de laine sous le cou
            meche(m, "laine", (0, y, z + .12), (0, .12 - .05 * k, -1), lg, .26 - .02 * k, .13, cote=(1, 0, 0), n=4)

    H = Repere((0, -2.90, 6.16), (0, -4.25, 5.62))
    with m.art("Tete"):
        L(m, [(H(-.16), .20, .18), (H(.06), .30, .29, .28), (H(.34), .32, .30, .30), (H(.66), .225, .22, .25), (H(.95), .19, .20, .20), (H(1.20), .215, .235, .20), (H(1.38), .17, .18, .15), (H(1.46), .09, .10, .09)],
          lambda f: "clair" if f.i >= 5 else "robe", n=9)
        with m.miroir():
            m.oeil(tuple(H(.36, .10, .30)), tuple(H.vers(.20, .16, 1)), .13, .12, incl=-.10, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False, cerne=1.18)
            L(m, [(H(.20, .255, .30), .06, .04), (H(.37, .27, .335), .09, .065), (H(.54, .19, .28), .05, .035)], "laine", n=4)     # lourde paupière laineuse
            L(m, [(H(1.18, .17, .15), .03, .03), (H(1.28, .14, .15), .065, .04), (H(1.37, .07, .12), .03, .02)], "sombre", n=4, cote=tuple(H.vers(.6, .8, 0)))
            oreille(m, (.19, -2.86, 6.34), (.42, -2.66, 6.68), .105, "robe", "rose", avant=(.5, -1, 0))
            tube(m, "cuir_fonce", [H(-.06, .14, .24), H(.14, -.04, .32), H(.55, -.08, .265), H(.90, -.02, .205)], .036, n=3)
            meche(m, "safran", H(.14, -.08, .33), (.12, 0, -1), .46, .09, .07, cote=(0, 1, 0), n=4)
            m.bloc("turquoise", H(.14, -.03, .35), (.07, .07, .07), n=5, k=1)
        tube(m, "cuir_fonce", [H(.90, .225, 0), H(.90, .15, .15), H(.90, -.04, .205), H(.90, -.24, .12), H(.90, -.24, -.12), H(.90, -.04, -.205), H(.90, .15, -.15), H(.90, .225, 0)], .038, n=3, cote=tuple(H.d))
        for x in (.08, -.08):
            meche(m, "laine", H(-.06, .24, x), H.vers(.35, 1, x * 3), .34, .12, .09, cote=(1, 0, 0), n=4)
    m.pivot("Mors", tuple(H(.90, -.04, .22)))
    with m.art("Machoire"):
        L(m, [(H(.34, -.20), .18, .14), (H(.80, -.20), .125, .10), (H(1.16, -.17), .14, .10), (H(1.34, -.15), .10, .07)], lambda f: "clair" if f.t > .5 else "robe", n=6)

    with m.art("Queue1"):
        L(m, [((0, 2.02, 4.18), .11, .11), ((0, 2.28, 3.96), .09, .09), ((0, 2.38, 3.36), .065, .065)], "robe", n=4)
    with m.art("Queue2"):
        L(m, [((0, 2.38, 3.52), .07, .07), ((0, 2.42, 3.15), .15, .13), ((0, 2.38, 2.55), 0, 0)], "laine", n=6, fin="pointe")

    with m.art("Colonne"):
        # grand tapis à deux bandes, pompons, siège bas
        for s in (0, 1):
            a = (lambda u: lambda y: u) if not s else (lambda u: lambda y: 180 - u)
            drap(m, "safran", TR, [-.72, -.1, .55, .86], a(-26), a(-10), .075, nb=1)
        drap(m, "tapis", TR, [-.72, -.1, .55, .86], -4, 184, .065, nb=6)
        with m.miroir():
            for k in range(4):
                y = -.58 + k * .44
                meche(m, "turquoise" if k % 2 else "safran", TR.pt(y, -25, .10), (.10, 0, -1), .34, .09, .08, cote=(0, 1, 0), n=4)
            for y, t in ((.66, "safran"),):                        # coussins de voyage au pied de la bosse arrière
                L(m, [(TR.pt(y - .24, 30, .10), .12, .16), (TR.pt(y - .15, 30, .20), .22, .26), (TR.pt(y + .15, 30, .20), .22, .26), (TR.pt(y + .24, 30, .10), .12, .16)], t, n=6)
                L(m, [(TR.pt(y - .05, 30, .20), .24, .28), (TR.pt(y + .05, 30, .20), .24, .28)], "cuir_fonce", n=6)
        S = dict(cuir="cuir", fonce="cuir_fonce", tapis="tapis", lisere="safran", metal="cuivre")
        selle(m, TR, -.70, .48, 42, S, hauteurs=(.24, .17, .26), etriers=True, quartier=(22, 46), tapis=False)
    with m.art("Poitrine"):
        poitrail(m, TR, "robe", "cuir", -.94, 3.78, -1.98, r=.055, medaille="cuivre", k=.9)
        for x in (.22, -.22, .46, -.46):
            meche(m, "safran" if abs(x) < .3 else "turquoise", (x, -2.06 + max(0, abs(x) - .3) * .9, 3.84), (0, -.1, -1), .34, .08, .07, cote=(1, 0, 0), n=4)
