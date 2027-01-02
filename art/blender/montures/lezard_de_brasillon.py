"""Lézard de Brasillon : long corps bas de basalte fendu de braise, crête de flammes, queue puissante ; harnais de bronze et cuir brûlé."""
from outils_montures import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "lezard_de_brasillon", "Quadrupede", 4.95, 3650, "elite"
MATIERES = {
    "robe": {"hex": "#4B4145", "matiere": "ecaille", "force": .9, "variation": .3},
    "fonce": {"hex": "#2C262B", "matiere": "ecaille", "force": .9, "variation": .3},
    "ventre": {"hex": "#C08A57", "matiere": "ecaille", "force": .5, "variation": .2},
    "crete": {"hex": "#B5341E", "hex2": "#F6A531", "matiere": "feuille", "force": .6},
    "corne": {"hex": "#5A4A42", "hex2": "#D9B98C", "matiere": "os"},
    "griffe": {"hex": "#1A1719", "matiere": "os"},
    "bouche": {"hex": "#A2402E", "matiere": "peau"},
    "cuir": {"hex": "#6A2F22", "matiere": "cuir", "force": .3, "echelle": .55},
    "cuir_fonce": {"hex": "#351A16", "matiere": "cuir", "force": .3, "echelle": .55},
    "toile": {"hex": "#D07A2A", "matiere": "tissu"},
    "bronze": {"hex": "#B07A3A", "matiere": "metal"},
    "lueur": {"hex": "#FF7A1F", "matiere": "lueur"},
    "oeil": {"hex": "#FFC32E", "matiere": "peau", "force": .2},
    "sombre": {"hex": "#171214", "matiere": "peau", "force": .2},
    "ivoire": {"hex": "#F1E4CB", "matiere": "os", "force": .2},
}
TR = Tronc([(-1.98, 2.78, .44, .40, .40, .1, .1), (-1.72, 2.78, .70, .62, .60, .14, .1), (-1.16, 2.84, .84, .78, .74, .20, .1), (-.60, 2.84, .88, .76, .74, .18, .08),
            (0, 2.82, .90, .70, .70, .16, .06), (.60, 2.82, .88, .70, .66, .16, .06), (1.16, 2.84, .84, .72, .62, .18, .08), (1.66, 2.82, .76, .66, .58, .18, .1),
            (2.06, 2.76, .62, .54, .48, .16, .1), (2.30, 2.72, .46, .42, .38, .1, .1)])


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.40, 2.95)), ("Colonne", (0, .3, 2.95)), ("Poitrine", (0, -.95, 2.95)), ("Cou", (0, -1.55, 3.0)), ("Tete", (0, -2.72, 3.72)),
                 ("Machoire", (0, -2.95, 3.48)), ("Queue1", (0, 2.10, 2.85)), ("Queue2", (0, 3.35, 2.50)), ("Garrot", (0, -1.16, 3.62))):
        m.pivot(n, p)
    TR.poser(m, lambda f: "ventre" if f.h < -.72 else "fonce" if f.h > .72 else "robe", -.95, .95)
    jambes(m, ((.50, -1.26, 3.20), (.84, -1.50, 2.88), (1.14, -1.30, 2.20), (1.18, -1.46, 1.16), (1.18, -1.38, .40), (1.18, -1.54, 0)),
           ((.50, 1.34, 3.20), (.86, 1.38, 2.84), (1.12, .98, 2.08), (1.10, 1.78, 1.18), (1.10, 1.62, .40), (1.10, 1.52, 0)), 1.08, ("robe", "fonce", "fonce"), patte="griffe", larg_sabot=1.30, limite=3)

    enc = courbe([((0, -1.42, 2.94), .64, .58), ((0, -2.02, 3.12), .50, .46), ((0, -2.48, 3.46), .43, .41), ((0, -2.74, 3.74), .40, .36)], k=2)
    with m.art("Cou"):
        L(m, enc, lambda f: "ventre" if f.h < -.6 else "fonce" if f.h > .7 else "robe", n=9)
        for k in range(5):
            t = k / 4
            p = V((0, -1.55 - 1.02 * t, 3.46 + .54 * t - .10 * math.sin(t * math.pi)))
            meche(m, "crete", p, (0, .75, .85), .60 + .22 * math.sin(t * math.pi), .08, .20, cote=(1, 0, 0), n=4)

    H = Repere((0, -2.66, 3.90), (0, -4.30, 3.42))
    with m.art("Tete"):
        L(m, [(H(-.14), .38, .28), (H(.20), .52, .36, .24), (H(.56), .46, .32, .22), (H(.92), .33, .22, .19), (H(1.28), .29, .19, .17), (H(1.58), .25, .17, .14), (H(1.72), .15, .10, .09)],
          lambda f: "fonce" if f.h > .5 else "robe", n=10)
        with m.miroir():
            m.oeil(tuple(H(.50, .16, .40)), tuple(H.vers(.35, .35, 1)), .15, .12, incl=.28, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=True, cerne=1.28)
            L(m, [(H(.72, .20, .30), .05, .05), (H(.46, .36, .38), .11, .08), (H(.16, .44, .42), .10, .09), (H(-.42, .62, .56), 0, 0)], "corne", n=5, fin="pointe", cote=(1, 0, 0))     # arcade prolongée en corne
            for a, b, lg in ((.02, -.02, .62), (-.02, -.18, .46)):      # collerette d'épines
                L(m, [(H(a, b, .40), .05, .13), (H(a - lg * .55, b + .04, .62), .035, .09), (H(a - lg, b + .10, .78), 0, 0)], "crete", n=4, fin="pointe", cote=(1, 0, 0))
            L(m, [(H(1.50, .12, .14), .06, .04), (H(1.63, .07, .14), .05, .035)], "sombre", n=4)
            for a, q in ((1.60, .13), (1.34, .22), (1.06, .25), (.80, .31)):
                L(m, [(H(a, -.10, q), .035, .035), (H(a + .02, -.27, q + .01), 0, 0)], "ivoire", n=3, fin="pointe", debut="rien")
        tube(m, "cuir_fonce", [H(1.0, .225, 0), H(1.0, .15, .22), H(1.0, -.03, .33), H(1.0, -.36, .18), H(1.0, -.36, -.18), H(1.0, -.03, -.33), H(1.0, .15, -.22), H(1.0, .225, 0)], .04, n=3, cote=tuple(H.d))
    m.pivot("Mors", tuple(H(1.0, -.04, .34)))
    with m.art("Machoire"):
        L(m, [(H(.28, -.24), .42, .13), (H(.80, -.25), .31, .11), (H(1.30, -.22), .24, .08), (H(1.60, -.19), .17, .05)], lambda f: "bouche" if f.h > .6 else "ventre", n=8)

    with m.art("Queue1"):
        L(m, [((0, 1.98, 2.80), .56, .50), ((0, 2.50, 2.74), .48, .42), ((0, 3.06, 2.60), .38, .34), ((0, 3.42, 2.48), .33, .29)], lambda f: "ventre" if f.h < -.6 else "fonce" if f.h > .7 else "robe", n=9)
        for y, z, lg in ((2.20, 3.20, .58), (2.68, 3.04, .52), (3.14, 2.84, .46)):
            meche(m, "crete", (0, y, z), (0, .8, .75), lg, .07, .17, cote=(1, 0, 0), n=4)
    with m.art("Queue2"):
        L(m, [((0, 3.26, 2.54), .345, .30), ((0, 3.90, 2.26), .26, .22), ((0, 4.50, 2.02), .17, .15), ((0, 5.30, 1.90), 0, 0)], lambda f: "ventre" if f.h < -.6 else "fonce" if f.h > .7 else "robe", n=8, fin="pointe")
        for y, z, lg in ((3.56, 2.64, .42), (3.98, 2.44, .38), (4.38, 2.22, .34)):
            meche(m, "crete", (0, y, z), (0, .85, .7), lg, .06, .14, cote=(1, 0, 0), n=4)
        for s in (-1, 1):                                          # bout de queue en flamme
            meche(m, "crete", (0, 4.90, 1.95), (s * .35, 1, .25), .80, .12, .07, cote=(1, -s * .35, 0), n=4)
    with m.art("Bassin"):
        for y, lg in ((1.12, .52), (1.52, .62), (1.90, .62)):
            meche(m, "crete", TR.pt(y, 90, -.05), (0, .75, .85), lg, .08, .19, cote=(1, 0, 0), n=4)

    # fissures de braise, en losanges étirés sur les flancs, la croupe et le cou
    def fissure(art, p, d, lg, l):
        t = sur_peau(m, p, d)
        if not t:
            return
        n = t[1]
        u = V((0, 1, .25)) - n * V((0, 1, .25)).dot(n)
        u.normalize()
        w = n.cross(u)
        with m.art(art):
            B = [t[0] - n * .02 + u * a * lg + w * b * l for a, b in ((-1, .2), (-.2, 1), (1, -.3), (.25, -1))]
            for q in range(4):
                face(m, "lueur", [B[q], B[(q + 1) % 4], t[0] + n * .035], n)
    for s in (1, -1):
        for y, a, lg in ((1.04, 30, .20), (1.40, 52, .24), (1.86, 34, .22)):
            d = V((math.cos(math.radians(a)) * s, 0, math.sin(math.radians(a))))
            fissure("Bassin", V((0, y, 2.84)) + d * 2, -d, lg, .05)
        for y, z, lg in ((-1.86, 3.10, .18), (-2.28, 3.34, .16)):
            fissure("Cou", V((2 * s, y, z)), V((-s, 0, 0)), lg, .045)
        for y, z in ((2.48, 2.84), (2.96, 2.70)):
            fissure("Queue1", V((2 * s, y, z)), V((-s, 0, 0)), .19, .045)

    with m.art("Colonne"):
        S = dict(cuir="cuir", fonce="cuir_fonce", tapis="toile", lisere="bronze", metal="bronze")
        selle(m, TR, -.68, .56, 42, S, hauteurs=(.36, .18, .42), etriers=True, quartier=(20, 48))
        with m.miroir():                                          # plaques de bronze rivetées derrière la selle
            for a in (28, 52):
                p = TR.pt(.82, a, .10)
                n = (p - V((0, .82, 2.82))).normalized()
                L(m, [(p - V((0, .15, 0)), .10, .05), (p + n * .03, .17, .07), (p + V((0, .17, 0)), .08, .04)], "bronze", n=6, cote=tuple(V((0, 1, 0)).cross(n)), haut=tuple(n))
    with m.art("Poitrine"):
        poitrail(m, TR, "robe", "cuir_fonce", -.94, 2.72, -2.02, r=.06, medaille="bronze", k=.8)
