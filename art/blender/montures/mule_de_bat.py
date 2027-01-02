"""Mule de bât : longues oreilles, crinière en brosse, nez farine, raie de mulet ; siège simple devant, bât de bois et paniers derrière."""
from outils_montures import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "mule_de_bat", "Quadrupede", 6.55, 3500, "commun"
MATIERES = {
    "robe": {"hex": "#8B6F57", "matiere": "poil", "lisse": True, "force": .5, "variation": .3},
    "fonce": {"hex": "#4A382E", "matiere": "poil", "lisse": True, "variation": .3},
    "farine": {"hex": "#CDB899", "matiere": "poil", "lisse": True, "force": .5, "variation": .2},
    "crin": {"hex": "#3A2C26", "matiere": "poil"},
    "rose": {"hex": "#A9796A", "matiere": "peau"},
    "naseau": {"hex": "#4B3A36", "matiere": "peau"},
    "sabot": {"hex": "#4E453F", "matiere": "os"},
    "cuir": {"hex": "#8A5230", "matiere": "cuir", "force": .3, "echelle": .55},
    "cuir_fonce": {"hex": "#553220", "matiere": "cuir", "force": .3, "echelle": .55},
    "laine": {"hex": "#3F6B6A", "matiere": "tissu"},
    "lisere": {"hex": "#D9A84E", "matiere": "tissu"},
    "bois": {"hex": "#A87B4C", "matiere": "bois"},
    "osier": {"hex": "#C79A5B", "matiere": "bois"},
    "toile": {"hex": "#D8C6A0", "matiere": "tissu"},
    "fer": {"hex": "#7D8288", "matiere": "metal"},
    "oeil": {"hex": "#8A5A2E", "matiere": "peau", "force": .2},
    "sombre": {"hex": "#1E1613", "matiere": "peau", "force": .2},
    "ivoire": {"hex": "#F2EADA", "matiere": "os", "force": .2},
}
TR = Tronc([(-1.95, 3.05, .34, .42, .42, .1, .1), (-1.72, 3.05, .55, .72, .66, .2, .1), (-1.25, 3.10, .66, .98, .86, .5, .15), (-.75, 3.08, .74, .95, .88, .42, .12),
            (-.1, 3.05, .82, .90, .90, .22, .08), (.55, 3.08, .82, .90, .84, .22, .08), (1.1, 3.18, .76, .90, .70, .28, .08), (1.6, 3.22, .72, .82, .74, .25, .1),
            (2.0, 3.12, .54, .62, .70, .2, .1), (2.2, 3.02, .30, .38, .46, .1, .1)])


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.35, 3.3)), ("Colonne", (0, .3, 3.3)), ("Poitrine", (0, -.95, 3.25)), ("Cou", (0, -1.4, 3.6)), ("Tete", (0, -2.35, 5.15)),
                 ("Machoire", (0, -2.62, 4.72)), ("Queue1", (0, 2.1, 3.55)), ("Queue2", (0, 2.45, 2.7)), ("Garrot", (0, -1.25, 4.08))):
        m.pivot(n, p)
    TR.poser(m, lambda f: "farine" if f.h < -.86 and f.i > 2 else "fonce" if f.h > .975 else "robe", -.95, .95)
    jambes(m, ((.34, -1.02, 3.78), (.47, -1.40, 3.05), (.56, -1.12, 2.42), (.60, -1.18, 1.36), (.60, -1.14, .50), (.60, -1.30, 0)),
           ((.42, 1.35, 3.80), (.56, 1.42, 3.05), (.62, 1.02, 2.35), (.60, 1.86, 1.42), (.60, 1.74, .50), (.60, 1.58, 0)), .95, ("robe", "fonce", "sabot"), larg_sabot=.92)

    # encolure droite, crinière en brosse
    enc = courbe([((0, -1.15, 3.42), .46, .84), ((0, -1.62, 3.98), .36, .66), ((0, -2.05, 4.58), .28, .50), ((0, -2.32, 5.08), .25, .38)], k=2)
    with m.art("Cou"):
        L(m, enc, lambda f: "farine" if f.h < -.9 else "robe", n=10)
        for k in range(8):
            t = k / 7
            p = V((0, -1.02, 4.18)).lerp(V((0, -2.10, 5.38)), t) + V((0, .10, .02)) * math.sin(t * math.pi)
            meche(m, "crin", p, (0, .62 - .25 * t, .75), .40 - .06 * t, .10, .17, cote=(1, 0, 0), n=4)

    H = Repere((0, -2.30, 5.22), (0, -3.42, 4.10))
    with m.art("Tete"):
        L(m, [(H(-.10), .20, .22), (H(.10), .30, .33, .30), (H(.38), .345, .35, .42), (H(.70), .29, .30, .40), (H(1.05), .215, .24, .24), (H(1.35), .22, .24, .22), (H(1.55), .215, .20, .20), (H(1.68), .13, .12, .12)],
          lambda f: "farine" if f.i >= 5 else "robe", n=10)
        with m.miroir():
            m.oeil(tuple(H(.43, .12, .32)), tuple(H.vers(.25, .18, 1)), .125, .13, incl=-.05, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False, cerne=1.16)
            L(m, [(H(1.44, .09, .165), .05, .03), (H(1.52, .06, .165), .07, .045), (H(1.62, .0, .15), .035, .03)], "naseau", n=5, cote=tuple(H.vers(.5, .8, 0)))
            oreille(m, (.17, -2.22, 5.42), (.50, -2.10, 6.52), .19, "robe", "rose", avant=(.35, -1, .1))
            L(m, [((.462, -2.115, 6.36), .085, .06), ((.505, -2.095, 6.56), 0, 0)], "crin", n=5, fin="pointe", debut="rien")
        for x, lg in ((0, .42), (.09, .32), (-.09, .32)):
            meche(m, "crin", H(-.08, .24, x), H.vers(.9, .28, x), lg, .08, .06, cote=(1, 0, 0), n=4)
        # licol : montants, muserolle, frontal
        with m.miroir():
            tube(m, "cuir_fonce", [H(-.02, .16, .27), H(.20, -.02, .35), H(.62, -.12, .325), H(1.02, -.10, .235)], .035, n=3)
            tube(m, "cuir_fonce", [H(.02, .22, .24), H(.10, .35, .0)], .034, n=4)
        tube(m, "cuir_fonce", [H(1.03, .27, 0), H(1.03, .19, .18), H(1.03, -.02, .245), H(1.0, -.20, .18), H(1.0, -.36, 0), H(1.0, -.20, -.18), H(1.03, -.02, -.245), H(1.03, .19, -.18), H(1.03, .27, 0)], .036, n=3, cote=tuple(H.d))
        with m.miroir():
            revolution(m, "fer", [(0, -.03), (.07, -.02), (.07, .02), (0, .04)], n=6, axe=(1, 0, 0), centre=tuple(H(1.03, -.05, .265)))
    m.pivot("Mors", tuple(H(1.03, -.05, .265)))
    with m.art("Machoire"):
        L(m, [(H(.55, -.24), .18, .16), (H(.95, -.24), .14, .11), (H(1.30, -.20), .15, .10), (H(1.52, -.17), .12, .08)], lambda f: "farine" if f.t > .4 else "robe", n=8)

    # queue fine, touffe au bout
    with m.art("Queue1"):
        L(m, [((0, 2.02, 3.58), .11, .11), ((0, 2.30, 3.42), .10, .10), ((0, 2.44, 3.0), .08, .08), ((0, 2.46, 2.62), .07, .07)], "robe", n=6)
    with m.art("Queue2"):
        L(m, [((0, 2.45, 2.74), .07, .07), ((0, 2.47, 2.35), .16, .14), ((0, 2.42, 1.8), .14, .12), ((0, 2.34, 1.35), 0, 0)], "crin", n=6, fin="pointe")
        for x in (-1, 1):
            meche(m, "crin", (x * .06, 2.47, 2.6), (x * .22, .05, -1), .85, .09, .08, cote=(1, 0, 0), n=4)

    with m.art("Colonne"):
        S = dict(cuir="cuir", fonce="cuir_fonce", tapis="laine", lisere="lisere", metal="fer")
        selle(m, TR, -.88, .22, 40, S, hauteurs=(.30, .17, .30), etriers=True, quartier=(22, 50))
        bat(m)
    with m.art("Poitrine"):
        poitrail(m, TR, "robe", "cuir_fonce", -.94, 3.05, -1.98, k=.92)


def bat(m):
    """Bât : deux croisillons de bois, lisses, paniers d'osier garnis, couverture roulée en travers."""
    for y in (.50, 1.16):
        for s in (-1, 1):
            barre(m, "bois", TR.pt(y + s * .045, 90 - s * 48, .08), (-s * .28, y + s * .045, 4.66), .085, .05)
    with m.miroir():
        a = TR.pt(.83, 45, .16)
        barre(m, "bois", a + V((.03, -.54, .02)), a + V((.03, .54, .02)), .07, .12)
        # panier : corps évasé, bandes tressées, étoffe et sac
        P = lambda z, l, p: [V((.80 + l * u, .84 + p * v, z)) for u, v in ((0, 1), (.62, .9), (1, .45), (1, -.45), (.62, -.9), (0, -1))]
        A = [P(2.80, .40, .38), P(3.10, .48, .44), P(3.18, .52, .47), P(3.48, .57, .51), P(3.71, .67, .60), P(3.85, .67, .60), P(3.74, .54, .48)]
        for i, r in enumerate(("osier", "cuir_fonce", "osier", "bois", "bois", "bois")):
            for k in range(6):
                q = [A[i][k], A[i][(k + 1) % 6], A[i + 1][(k + 1) % 6], A[i + 1][k]]
                h = (A[i + 1][0].z - A[i][0].z, A[i + 1][3].x - A[i][3].x)
                e = sum(q, V()) / 4 - V((1.05, .84, sum(p.z for p in q) / 4))
                face(m, r, q, e.normalized() * h[0] - V((0, 0, 1)) * h[1])
        face(m, "osier", A[0], (0, 0, -1))
        face(m, "cuir_fonce", A[-1], (0, 0, 1))
        m.bloc("toile", (1.08, .64, 3.78), (.26, .30, .26), n=6, k=2)
        m.bloc("laine", (1.06, 1.08, 3.78), (.24, .24, .22), n=6, k=2)
    L(m, [((-.64, .83, 4.52), .13, .13), ((-.60, .83, 4.52), .25, .25), ((.60, .83, 4.52), .25, .25), ((.64, .83, 4.52), .13, .13)], "lisere", n=8, cote=(0, 1, 0))
    for x in (-.32, .32):
        L(m, [((x - .05, .83, 4.52), .275, .275), ((x + .05, .83, 4.52), .275, .275)], "cuir_fonce", n=8, cote=(0, 1, 0))
