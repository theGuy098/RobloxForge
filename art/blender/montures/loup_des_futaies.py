"""Loup des futaies : grand loup gris de sous-bois, collerette épaisse, queue en brosse ; harnais de chasseur en cuir vert, peau de mouton et bois de cerf."""
from outils_montures import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "loup_des_futaies", "Quadrupede", 5.85, 3700, "elite"
MATIERES = {
    "robe": {"hex": "#7C7A78", "matiere": "poil", "lisse": True, "force": .6, "variation": .25},
    "dos": {"hex": "#45464C", "matiere": "poil", "lisse": True, "force": .6, "variation": .25},
    "clair": {"hex": "#DAD0BD", "matiere": "poil", "lisse": True, "force": .5, "variation": .2},
    "meche": {"hex": "#5B5B60", "hex2": "#8E8A85", "matiere": "poil"},
    "meche2": {"hex": "#A39C92", "hex2": "#D8CFBE", "matiere": "poil"},
    "rose": {"hex": "#8A6A66", "matiere": "peau"},
    "griffe": {"hex": "#2A2624", "matiere": "os"},
    "cuir": {"hex": "#3F5B38", "matiere": "cuir", "force": .3, "echelle": .55},
    "cuir_fonce": {"hex": "#4A2F1E", "matiere": "cuir", "force": .3, "echelle": .55},
    "peau": {"hex": "#E4D6B8", "matiere": "mousse", "force": .5},
    "lisere": {"hex": "#B5622F", "matiere": "tissu"},
    "fer": {"hex": "#8A8D90", "matiere": "metal"},
    "bois": {"hex": "#CDB98F", "matiere": "os"},
    "bouche": {"hex": "#7A3A3A", "matiere": "peau"},
    "oeil": {"hex": "#E8B23C", "matiere": "peau", "force": .2},
    "sombre": {"hex": "#1B1919", "matiere": "peau", "force": .2},
    "ivoire": {"hex": "#F2EBDA", "matiere": "os", "force": .2},
}
TR = Tronc([(-1.80, 3.02, .36, .44, .46, .1, .1), (-1.58, 3.02, .58, .78, .80, .2, .12), (-1.08, 3.10, .74, .98, 1.02, .34, .15), (-.55, 3.12, .78, .90, .94, .26, .12),
            (.05, 3.14, .76, .82, .74, .20, .08), (.60, 3.18, .68, .76, .54, .20, .08), (1.08, 3.22, .66, .76, .50, .20, .08), (1.48, 3.18, .62, .68, .58, .18, .1),
            (1.80, 3.08, .46, .52, .54, .16, .1), (1.98, 3.02, .26, .32, .36, .1, .1)])


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.25, 3.3)), ("Colonne", (0, .2, 3.3)), ("Poitrine", (0, -.85, 3.25)), ("Cou", (0, -1.28, 3.5)), ("Tete", (0, -2.10, 4.62)),
                 ("Machoire", (0, -2.50, 4.42)), ("Queue1", (0, 1.88, 3.3)), ("Queue2", (0, 2.62, 2.80)), ("Garrot", (0, -1.08, 4.08))):
        m.pivot(n, p)
    TR.poser(m, lambda f: "clair" if f.h < -.85 else "dos" if f.h > .8 else "robe", -.85, .84)
    jambes(m, ((.38, -.90, 3.62), (.52, -1.22, 3.00), (.56, -.94, 2.36), (.57, -1.00, 1.22), (.57, -1.00, .40), (.57, -1.10, 0)),
           ((.42, 1.20, 3.62), (.56, 1.24, 2.98), (.58, .82, 2.20), (.56, 1.62, 1.26), (.56, 1.48, .40), (.56, 1.40, 0)), 1.0, ("robe", "clair", "clair"), patte="griffe", larg_sabot=1.10, limite=3)

    enc = courbe([((0, -1.05, 3.34), .58, .82), ((0, -1.55, 3.82), .50, .66), ((0, -1.98, 4.34), .42, .50), ((0, -2.14, 4.62), .36, .40)], k=2)
    with m.art("Cou"):
        L(m, enc, lambda f: "clair" if f.h < -.5 else "dos" if f.h > .75 else "robe", n=9)
        ax = V((0, -.62, .78)).normalized()
        u = V((0, .78, .62)).normalized()                          # vers la nuque
        for (c, rx, rz, nb, lg, dec) in ((V((0, -2.02, 4.34)), .42, .48, 8, .68, 0), (V((0, -1.62, 3.90)), .52, .64, 9, .82, .5)):
            for k in range(nb):
                a = math.tau * (k + dec) / nb + math.pi / 2
                o = V((1, 0, 0)) * math.cos(a) * rx + u * math.sin(a) * rz
                h = math.sin(a)
                meche(m, "meche" if h > .25 else "meche2", c + o * .94, -ax * .95 + o.normalized() * .48, lg * (1.12 if h < -.5 else 1), .25, .11, cote=tuple(ax.cross(o).normalized()), n=4)

    H = Repere((0, -2.02, 4.84), (0, -3.58, 4.30))
    with m.art("Tete"):
        L(m, [(H(-.16), .30, .28), (H(.08), .44, .36, .36), (H(.38), .43, .34, .34), (H(.62), .285, .245, .24), (H(.80), .215, .20, .19), (H(1.18), .175, .165, .13), (H(1.44), .145, .13, .09)],
          lambda f: "clair" if f.h < -.35 or (f.i >= 3 and abs(f.c) > .75) else "dos" if f.h > .8 and f.i < 4 else "robe", n=10)
        L(m, [(H(1.38, .09), .09, .07), (H(1.50, .08), .105, .085), (H(1.57, .04), .06, .05)], "sombre", n=6)
        tube(m, "cuir_fonce", [H(.84, .225, 0), H(.84, .15, .16), H(.84, -.05, .225), H(.84, -.34, .12), H(.84, -.34, -.12), H(.84, -.05, -.225), H(.84, .15, -.16), H(.84, .225, 0)], .04, n=3, cote=tuple(H.d))
        with m.miroir():
            tube(m, "cuir_fonce", [H(.84, -.05, .225), H(.50, -.10, .36), H(.14, -.10, .44)], .036, n=3)
            m.oeil(tuple(H(.52, .13, .30)), tuple(H.vers(.62, .34, 1)), .135, .10, incl=.34, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False, cerne=1.3)
            L(m, [(H(.34, .30, .30), .05, .03), (H(.54, .255, .255), .085, .05), (H(.74, .17, .12), .04, .02)], "clair", n=4)      # sourcil clair
            oreille(m, (.27, -1.98, 5.04), (.42, -1.98, 5.80), .205, "dos", "rose", avant=(.25, -1, .1))
            for a, b, lg in ((.10, -.10, .56), (.14, -.24, .48)):    # favoris
                meche(m, "meche2", H(a, b, .36), H.vers(-.75, -.45, .75), lg, .19, .08, cote=tuple(H.vers(.3, 1, 0)), n=4)
            L(m, [(H(1.26, -.10, .125), .035, .03), (H(1.29, -.26, .12), 0, 0)], "ivoire", n=4, fin="pointe", debut="rien")
    m.pivot("Mors", tuple(H(.84, -.05, .23)))
    with m.art("Machoire"):
        L(m, [(H(.44, -.25), .24, .12), (H(.84, -.23), .155, .09), (H(1.34, -.17), .105, .055)], lambda f: "bouche" if f.h > .6 else "clair", n=7)

    with m.art("Queue1"):
        L(m, [((0, 1.80, 3.28), .17, .17), ((0, 2.16, 3.20), .24, .23), ((0, 2.48, 2.96), .32, .29), ((0, 2.72, 2.66), .34, .30)], lambda f: "dos" if f.h > .6 else "robe", n=7)
        for s in (1, -1):
            meche(m, "meche", (s * .22, 2.32, 3.12), (s * .35, .8, -.5), .70, .18, .09, cote=(.3, s * .5, .6), n=4)
    with m.art("Queue2"):
        L(m, [((0, 2.56, 2.86), .32, .29), ((0, 2.88, 2.42), .37, .31), ((0, 3.06, 1.90), .26, .22), ((0, 3.12, 1.40), 0, 0)], lambda f: "dos" if f.i >= 2 else "robe", n=7, fin="pointe")
        for x, y, z in ((.24, 2.82, 2.6), (-.24, 2.82, 2.6), (0, 3.06, 2.7)):
            meche(m, "meche", (x, y, z), (x * .8, .30, -1), .85, .19, .10, cote=(1, 0, 0), n=4)

    with m.art("Bassin"):                                         # échine hérissée
        for y in (1.0, 1.36, 1.70):
            meche(m, "meche", TR.pt(y, 90, -.03), (0, 1, .18), .50, .20, .09, cote=(1, 0, 0), n=4)
    with m.art("Colonne"):
        S = dict(cuir="cuir", fonce="cuir_fonce", tapis="peau", lisere="lisere", metal="fer")
        selle(m, TR, -.80, .36, 42, S, hauteurs=(.34, .17, .36), etriers=True, quartier=(20, 48))
        with m.miroir():                                          # poignées en andouiller, de part et d'autre du pommeau
            p = TR.pt(-.74, 70, .26)
            L(m, [(p, .07, .07), (p + V((.16, -.10, .20)), .06, .06), (p + V((.14, -.30, .38)), 0, 0)], "bois", n=5, fin="pointe", cote=(0, 1, 0))
        L(m, [((-.42, .62, 4.14), .16, .16), ((.42, .62, 4.14), .16, .16)], "lisere", n=7, cote=(0, 1, 0))
        for x in (-.22, .22):
            L(m, [((x - .04, .62, 4.14), .18, .18), ((x + .04, .62, 4.14), .18, .18)], "cuir_fonce", n=7, cote=(0, 1, 0))
    with m.art("Poitrine"):
        poitrail(m, TR, "robe", "cuir_fonce", -.84, 2.98, -1.84, r=.06, medaille="fer", k=.95)
