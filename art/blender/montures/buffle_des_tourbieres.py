"""Buffle des tourbières : masse sombre et basse, immenses cornes en croissant, mousse sur l'échine ; natte de roseaux, toile prune, lanternes de marais."""
from outils_montures import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "buffle_des_tourbieres", "Quadrupede", 5.30, 3650, "commun"
MATIERES = {
    "robe": {"hex": "#575049", "matiere": "poil", "lisse": True, "force": .45, "variation": .25},
    "fonce": {"hex": "#35302E", "matiere": "poil", "lisse": True, "force": .45, "variation": .25},
    "pale": {"hex": "#A89E8C", "matiere": "poil", "lisse": True, "force": .45, "variation": .2},
    "poils": {"hex": "#3B3430", "hex2": "#6E5A46", "matiere": "poil"},
    "corne": {"hex": "#8C7F6B", "hex2": "#2B2724", "matiere": "os", "force2": 1.0},
    "rose": {"hex": "#8E6C60", "matiere": "peau"},
    "mufle": {"hex": "#221E1E", "matiere": "peau"},
    "sabot": {"hex": "#25211F", "matiere": "os"},
    "mousse": {"hex": "#6C8A3A", "matiere": "mousse"},
    "cuir": {"hex": "#6B4A2E", "matiere": "cuir", "force": .3, "echelle": .55},
    "cuir_fonce": {"hex": "#3E2A1C", "matiere": "cuir", "force": .3, "echelle": .55},
    "roseau": {"hex": "#B99F5C", "matiere": "bois"},
    "toile": {"hex": "#6E4270", "matiere": "tissu"},
    "laiton": {"hex": "#B08A3E", "matiere": "metal"},
    "lueur": {"hex": "#B8F27A", "matiere": "lueur"},
    "oeil": {"hex": "#8A4A26", "matiere": "peau", "force": .2},
    "sombre": {"hex": "#151212", "matiere": "peau", "force": .2},
    "ivoire": {"hex": "#EFE6D2", "matiere": "os", "force": .2},
}
TR = Tronc([(-2.06, 3.22, .44, .50, .56, .1, .1), (-1.82, 3.26, .72, .92, .92, .2, .1), (-1.24, 3.40, .88, 1.16, 1.10, .36, .12), (-.70, 3.36, .94, 1.04, 1.12, .30, .08),
            (0, 3.32, .97, .94, 1.14, .24, .04), (.66, 3.34, .95, .96, 1.06, .24, .04), (1.24, 3.42, .90, .98, .94, .26, .06), (1.74, 3.40, .86, .84, .88, .22, .1),
            (2.12, 3.22, .62, .62, .72, .18, .1), (2.32, 3.12, .34, .38, .46, .1, .1)])


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.45, 3.55)), ("Colonne", (0, .3, 3.55)), ("Poitrine", (0, -1.0, 3.5)), ("Cou", (0, -1.60, 3.6)), ("Tete", (0, -2.50, 3.95)),
                 ("Machoire", (0, -2.74, 3.38)), ("Queue1", (0, 2.24, 3.5)), ("Queue2", (0, 2.52, 2.5)), ("Garrot", (0, -1.24, 4.56))):
        m.pivot(n, p)
    TR.poser(m, lambda f: "fonce" if f.h < -.5 else "robe", -1.0, .98)
    jambes(m, ((.44, -1.08, 3.94), (.64, -1.44, 3.20), (.70, -1.14, 2.36), (.70, -1.18, 1.26), (.70, -1.14, .46), (.70, -1.28, 0)),
           ((.50, 1.46, 3.86), (.66, 1.52, 3.14), (.72, 1.08, 2.24), (.69, 1.88, 1.32), (.69, 1.76, .46), (.69, 1.62, 0)), 1.18, ("fonce", "pale", "sabot"), larg_sabot=1.0, fendu=True)

    enc = courbe([((0, -1.38, 3.50), .66, .96), ((0, -1.98, 3.62), .54, .76), ((0, -2.50, 3.76), .44, .56)], k=2)
    with m.art("Cou"):
        L(m, enc, "robe", n=9)
        drap_ = ((0, -2.02, 2.96), (0, -2.34, 3.12), (0, -1.66, 2.74))
        for c in drap_:                                            # fanon de gorge
            L(m, [(V(c) + V((0, -.24, .22)), .07, .18), (V(c), .10, .24), (V(c) + V((0, .30, .06)), .07, .18)], "pale", n=5)
        for k in range(5):
            t = k / 4
            meche(m, "poils", (0, -1.40 - .95 * t, 4.32 - .12 * t), (0, .75, .45), .46, .22, .12, cote=(1, 0, 0), n=4)

    H = Repere((0, -2.46, 4.06), (0, -3.66, 2.98))
    with m.art("Tete"):
        L(m, [(H(-.14), .38, .30), (H(.10), .50, .38), (H(.42), .44, .35, .46), (H(.80), .32, .28, .38), (H(1.14), .28, .25, .27), (H(1.42), .33, .25, .25), (H(1.60), .30, .20, .20), (H(1.68), .18, .12, .13)],
          lambda f: "mufle" if f.i >= 5 else "robe", n=10)
        L(m, [(H(-.02, .30, -.46), .16, .20), (H(.02, .40, 0), .22, .17), (H(-.02, .30, .46), .16, .20)], "corne", n=6, cote=tuple(H.d))       # bouclier frontal
        with m.miroir():
            S = [(.34, .0, .30), (.84, .02, .18), (1.30, .08, .22), (1.64, .16, .52), (1.74, .22, .98), (1.56, .26, 1.44)]
            L(m, [(V((x, -2.56 + y, 4.06 + z)), r, r * 1.35) for (x, y, z), r in zip(S, (.19, .185, .165, .135, .09, 0))], "corne", n=6, fin="pointe", cote=(0, 1, 0))
            oreille(m, (.40, -2.56, 3.98), (1.02, -2.50, 3.62), .17, "fonce", "rose", avant=(0, -1, .2))
            m.oeil(tuple(H(.48, .10, .40)), tuple(H.vers(.36, .20, 1)), .125, .12, incl=.02, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False, cerne=1.25)
            L(m, [(H(1.44, .12, .24), .05, .04), (H(1.55, .06, .25), .08, .05), (H(1.64, -.02, .18), .04, .03)], "rose", n=5, cote=tuple(H.vers(.5, .8, 0)))
            tube(m, "cuir_fonce", [H(-.02, .02, .46), H(.50, -.16, .43), H(1.10, -.06, .29)], .04, n=3)
        tube(m, "cuir_fonce", [H(1.10, .27, 0), H(1.10, .18, .20), H(1.10, -.05, .29), H(1.08, -.42, .14), H(1.08, -.42, -.14), H(1.10, -.05, -.29), H(1.10, .18, -.20), H(1.10, .27, 0)], .045, n=3, cote=tuple(H.d))
        c = H(1.72, -.10, 0)
        tube(m, "laiton", [c + V((math.sin(a) * .16, 0, -math.cos(a) * .18 - .06)) for a in [k / 7 * math.tau + math.pi for k in range(8)]], .035, n=3, cote=(0, 1, 0))
        for x, lg in ((0, .55), (.15, .42), (-.15, .42)):
            meche(m, "poils", H(.02, .46, x), H.vers(1, -.05, x), lg, .15, .08, cote=(1, 0, 0), n=4)
    m.pivot("Mors", tuple(H(1.10, -.06, .31)))
    with m.art("Machoire"):
        L(m, [(H(.48, -.32), .27, .17), (H(.95, -.28), .20, .12), (H(1.38, -.22), .20, .10), (H(1.56, -.19), .14, .07)], lambda f: "pale" if f.t > .6 else "fonce", n=7)

    with m.art("Queue1"):
        L(m, [((0, 2.18, 3.56), .12, .12), ((0, 2.44, 3.34), .09, .09), ((0, 2.50, 2.42), .065, .065)], "robe", n=5)
    with m.art("Queue2"):
        L(m, [((0, 2.50, 2.58), .07, .07), ((0, 2.53, 2.15), .16, .14), ((0, 2.46, 1.50), 0, 0)], "poils", n=6, fin="pointe")

    for art, y, a, r in (("Bassin", 1.16, 74, .26), ("Bassin", 1.52, 108, .22), ("Poitrine", -1.30, 112, .20)):       # coussins de mousse et joncs
        with m.art(art):
            p = TR.pt(y, a, -.03)
            m.bloc("mousse", p, (r, r * 1.15, .10), n=7, k=1)
            for k in range(3):
                meche(m, "roseau" if k == 1 else "mousse", p + V(((k - 1) * .09, (k - 1) * .07, .05)), ((k - 1) * .3, .35, 1), .34, .045, .035, cote=(1, 0, 0), n=3)

    with m.art("Colonne"):
        S = dict(cuir="cuir", fonce="cuir_fonce", tapis="toile", lisere="roseau", metal="laiton")
        selle(m, TR, -.90, .40, 38, S, hauteurs=(.30, .18, .34), etriers=True, quartier=(22, 48))
        # natte de roseaux roulée, en travers
        for x, y, z in ((0, .66, 4.44), (0, .92, 4.40)):
            L(m, [((-.66, y, z), .15, .15), ((.66, y, z), .15, .15)], "roseau", n=6, cote=(0, 1, 0))
        for x in (-.36, .36):
            L(m, [((x - .04, .79, 4.42), .32, .19), ((x + .04, .79, 4.42), .32, .19)], "cuir_fonce", n=7, cote=(0, 1, 0))
        with m.miroir():                                          # lanterne de marais de chaque côté
            c = TR.pt(.78, 22, .22)
            tube(m, "cuir_fonce", [(.58, .78, 4.40), c + V((.02, 0, .24))], .035, n=3, cote=(0, 1, 0))
            revolution(m, "laiton", [(0, .10), (.16, .11), (0, .26)], n=6, centre=tuple(c))
            revolution(m, "lueur", [(0, -.17), (.115, -.16), (.13, .11), (0, .12)], n=6, centre=tuple(c))
            revolution(m, "laiton", [(0, -.22), (.14, -.21), (.14, -.15), (0, -.145)], n=6, centre=tuple(c))
    with m.art("Poitrine"):
        poitrail(m, TR, "robe", "cuir_fonce", -.99, 3.18, -2.10, r=.065, medaille="laiton", k=1.05)
