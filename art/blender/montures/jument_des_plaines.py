"""Jument des plaines : alezane dorée aux longs crins crème, liste en tête, balzanes ; selle de voyage et tapis bleu brodé."""
from outils_montures import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "jument_des_plaines", "Quadrupede", 6.55, 3500, "commun"
MATIERES = {
    "robe": {"hex": "#B5713A", "matiere": "poil", "lisse": True, "force": .45, "variation": .25},
    "ombre": {"hex": "#7C4524", "matiere": "poil", "lisse": True, "force": .45, "variation": .25},
    "blanc": {"hex": "#E9DCC4", "matiere": "poil", "lisse": True, "force": .35, "variation": .2},
    "crin": {"hex": "#EBD9AE", "hex2": "#CFAE74", "matiere": "poil", "force": .8},
    "crin2": {"hex": "#D8BD86", "hex2": "#B98F57", "matiere": "poil", "force": .8},
    "rose": {"hex": "#B98472", "matiere": "peau"},
    "naseau": {"hex": "#5A3B33", "matiere": "peau"},
    "sabot": {"hex": "#6B5747", "matiere": "os"},
    "cuir": {"hex": "#7A3F26", "matiere": "cuir", "force": .3, "echelle": .55},
    "cuir_fonce": {"hex": "#472519", "matiere": "cuir", "force": .3, "echelle": .55},
    "laine": {"hex": "#2F4F86", "matiere": "tissu"},
    "lisere": {"hex": "#E4C069", "matiere": "tissu"},
    "laiton": {"hex": "#C99B45", "matiere": "metal"},
    "oeil": {"hex": "#8A5227", "matiere": "peau", "force": .2},
    "sombre": {"hex": "#1E1512", "matiere": "peau", "force": .2},
    "ivoire": {"hex": "#F4ECDC", "matiere": "os", "force": .2},
}
TR = Tronc([(-2.12, 3.42, .34, .40, .42, .1, .1), (-1.92, 3.40, .56, .72, .70, .2, .1), (-1.38, 3.50, .70, 1.06, 1.00, .48, .15), (-.82, 3.48, .78, 1.00, 1.02, .42, .12),
            (-.12, 3.46, .85, .92, .96, .22, .08), (.60, 3.50, .84, .94, .82, .18, .08), (1.20, 3.62, .82, .94, .68, .18, .08), (1.75, 3.66, .80, .84, .78, .16, .1),
            (2.18, 3.52, .60, .66, .76, .16, .1), (2.42, 3.40, .32, .40, .48, .1, .1)])


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.5, 3.75)), ("Colonne", (0, .3, 3.75)), ("Poitrine", (0, -1.05, 3.7)), ("Cou", (0, -1.55, 4.05)), ("Tete", (0, -2.78, 5.92)),
                 ("Machoire", (0, -3.02, 5.42)), ("Queue1", (0, 2.28, 4.1)), ("Queue2", (0, 2.82, 3.2)), ("Garrot", (0, -1.38, 4.56))):
        m.pivot(n, p)
    TR.poser(m, lambda f: "ombre" if f.h < -.9 else "robe", -1.05, .98)
    jambes(m, ((.36, -1.12, 4.20), (.50, -1.56, 3.42), (.60, -1.24, 2.72), (.62, -1.30, 1.52), (.62, -1.25, .55), (.62, -1.44, 0)),
           ((.46, 1.55, 4.30), (.62, 1.62, 3.50), (.68, 1.16, 2.62), (.65, 2.10, 1.58), (.65, 1.97, .55), (.65, 1.79, 0)), 1.05, ("robe", "blanc", "sabot"))

    # encolure rouée, crinière qui tombe à gauche, quelques mèches à droite
    enc = courbe([((0, -1.28, 3.80), .50, .92), ((0, -1.86, 4.48), .38, .70), ((0, -2.36, 5.20), .29, .52), ((0, -2.68, 5.82), .25, .38)], k=2)
    with m.art("Cou"):
        L(m, enc, "robe", n=10)
        crete = lambda t: V((0, -1.10 - 1.28 * t - .10 * t * t, 4.62 + 1.42 * t + .20 * math.sin(t * math.pi)))
        L(m, [(crete(t) + V((0, .02, -.06)), .11, .13) for t in (0, .33, .66, 1)], "crin", n=5)
        for k in range(8):
            t = k / 7
            p = crete(t) + V((.06, -.02, .05))
            lg = 1.12 - .28 * abs(t - .45)
            q = p + V((.44 - .16 * t, .06, -lg * .55))
            L(m, [(p, .15, .07), (p.lerp(q, .55) + V((.12, 0, .10)), .21, .085), (q, .17, .07), (q + V((-.03, .16, -lg * .55)), 0, 0)], "crin" if k % 2 else "crin2", n=4, cote=(0, 1, 0), fin="pointe")
        for k in range(4):
            t = (k + .5) / 4
            p = crete(t) + V((-.05, 0, .04))
            meche(m, "crin2" if k % 2 else "crin", p, (-.62, .16, -.85), .66, .17, .06, cote=(0, 1, 0), n=4)

    H = Repere((0, -2.72, 6.02), (0, -3.92, 4.84))
    with m.art("Tete"):
        L(m, [(H(-.10), .20, .22), (H(.10), .29, .31, .30), (H(.38), .335, .33, .46), (H(.70), .28, .27, .42), (H(1.05), .20, .215, .24), (H(1.38), .195, .20, .20), (H(1.60), .20, .19, .19), (H(1.74), .12, .11, .12)],
          lambda f: "blanc" if (f.i >= 1 and f.h > .93) or f.i >= 6 else "robe", n=10)
        with m.miroir():
            m.oeil(tuple(H(.43, .10, .31)), tuple(H.vers(.22, .16, 1)), .135, .15, incl=-.02, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False, cerne=1.16)
            L(m, [(H(1.47, .08, .15), .05, .03), (H(1.57, .05, .155), .075, .045), (H(1.67, -.01, .135), .035, .03)], "naseau", n=5, cote=tuple(H.vers(.5, .8, 0)))
            oreille(m, (.17, -2.68, 6.20), (.25, -2.72, 6.76), .118, "robe", "rose", avant=(.25, -1, .1))
        # toupet entre les oreilles
        for x, lg, r in ((0, .72, "crin"), (.12, .56, "crin2"), (-.12, .56, "crin2")):
            meche(m, r, H(-.10, .27, x * .7), H.vers(1, .10, x * 1.2), lg, .11, .06, cote=(1, 0, 0), n=4)
        with m.miroir():
            tube(m, "cuir_fonce", [H(-.02, .16, .26), H(.18, -.02, .34), H(.62, -.12, .315), H(1.10, -.08, .215)], .034, n=3)
            tube(m, "cuir_fonce", [H(.02, .22, .23), H(.13, .34, .0)], .034, n=3)
            revolution(m, "laiton", [(0, -.03), (.075, -.02), (.075, .02), (0, .04)], n=6, axe=(1, 0, 0), centre=tuple(H(1.10, -.06, .235)))
        tube(m, "cuir_fonce", [H(1.10, .245, 0), H(1.10, .17, .165), H(1.10, -.02, .225), H(1.08, -.20, .17), H(1.08, -.36, 0), H(1.08, -.20, -.17), H(1.10, -.02, -.225), H(1.10, .17, -.165), H(1.10, .245, 0)], .036, n=3, cote=tuple(H.d))
    m.pivot("Mors", tuple(H(1.10, -.06, .235)))
    with m.art("Machoire"):
        L(m, [(H(.52, -.26), .19, .19), (H(.90, -.24), .135, .11), (H(1.30, -.18), .13, .09), (H(1.60, -.15), .11, .07)], lambda f: "blanc" if f.t > .6 else "robe", n=8)

    # queue fournie, portée haute
    with m.art("Queue1"):
        L(m, [((0, 2.18, 4.10), .14, .13), ((0, 2.58, 4.08), .20, .17), ((0, 2.84, 3.70), .28, .22), ((0, 2.90, 3.10), .28, .22)], "crin", n=7)
    with m.art("Queue2"):
        L(m, [((0, 2.88, 3.40), .27, .22), ((0, 2.96, 2.75), .33, .26), ((0, 2.90, 2.0), .24, .20), ((0, 2.76, 1.25), 0, 0)], "crin", n=7, fin="pointe")
        for x, y, z, lg in ((.14, 3.02, 3.35, 1.55), (-.14, 3.02, 3.35, 1.55), (0, 3.10, 3.25, 1.25), (.22, 2.86, 3.2, 1.35), (-.22, 2.86, 3.2, 1.35)):
            meche(m, "crin2", (x, y, z), (x * .5, .04, -1), lg, .15, .10, cote=(1, 0, 0), n=4)

    with m.art("Colonne"):
        S = dict(cuir="cuir", fonce="cuir_fonce", tapis="laine", lisere="lisere", metal="laiton")
        selle(m, TR, -.98, .42, 40, S, hauteurs=(.40, .19, .46), etriers=True, quartier=(16, 50))
        with m.miroir():                                          # sacoches de selle, à l'arrière du siège
            a, b = TR.pt(.66, 52, .10), TR.pt(.66, 8, .14)
            c, d = a.lerp(b, .22) + V((.05, 0, 0)), a.lerp(b, .95) + V((.10, 0, 0))
            L(m, [(c, .22, .10), (c.lerp(d, .3), .27, .15), (d, .25, .16)], "cuir", n=6, cote=(0, 1, 0))
            L(m, [(c + V((.06, 0, .05)), .235, .11), (c.lerp(d, .42) + V((.09, 0, 0)), .24, .11)], "cuir_fonce", n=6, cote=(0, 1, 0))
        L(m, [((-.52, .70, 4.66), .16, .16), ((.52, .70, 4.66), .16, .16)], "laine", n=7, cote=(0, 1, 0))
        for x in (-.28, .28):
            L(m, [((x - .04, .70, 4.66), .185, .185), ((x + .04, .70, 4.66), .185, .185)], "lisere", n=7, cote=(0, 1, 0))
    with m.art("Poitrine"):
        poitrail(m, TR, "robe", "cuir_fonce", -1.04, 3.42, -2.16, medaille="laiton")
