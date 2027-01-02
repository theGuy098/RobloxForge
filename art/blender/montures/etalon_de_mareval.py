"""Étalon de Mareval : gris d'orage pommelé, encolure rouée, crins d'écume soulevés par le vent, fanons ; harnais de bord de mer (voile, cordage, corail, coquille)."""
from outils_montures import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "etalon_de_mareval", "Quadrupede", 7.35, 3600, "elite"
MATIERES = {
    "robe": {"hex": "#66788A", "matiere": "poil", "lisse": True, "force": .4, "variation": .25},
    "ardoise": {"hex": "#333F4D", "matiere": "poil", "lisse": True, "force": .4, "variation": .25},
    "pomme": {"hex": "#93A5B3", "matiere": "poil", "force": .25, "variation": .3},
    "crin": {"hex": "#EEF3F1", "hex2": "#A9CFD2", "matiere": "poil", "force": .8},
    "crin2": {"hex": "#CBDCDD", "hex2": "#7FB2BC", "matiere": "poil", "force": .8},
    "rose": {"hex": "#8F7F84", "matiere": "peau"},
    "sabot": {"hex": "#272B31", "matiere": "os"},
    "cuir": {"hex": "#2C4A63", "matiere": "cuir", "force": .3, "echelle": .55},
    "cuir_fonce": {"hex": "#1E2C3C", "matiere": "cuir", "force": .3, "echelle": .55},
    "corde": {"hex": "#D2B98A", "matiere": "tissu"},
    "voile": {"hex": "#E8E0CC", "matiere": "tissu"},
    "corail": {"hex": "#C9503F", "matiere": "tissu"},
    "laiton": {"hex": "#C99B45", "matiere": "metal"},
    "nacre": {"hex": "#F0DCCB", "matiere": "os", "force": .4},
    "oeil": {"hex": "#4F8FA3", "matiere": "peau", "force": .2},
    "sombre": {"hex": "#161A20", "matiere": "peau", "force": .2},
    "ivoire": {"hex": "#F4F1E8", "matiere": "os", "force": .2},
}
TR = Tronc([(-2.16, 3.62, .38, .46, .46, .1, .1), (-1.94, 3.60, .62, .80, .78, .2, .1), (-1.38, 3.72, .76, 1.12, 1.10, .46, .15), (-.82, 3.70, .82, 1.04, 1.06, .40, .12),
            (-.12, 3.70, .87, .92, .96, .22, .08), (.60, 3.76, .85, .94, .80, .18, .08), (1.20, 3.88, .86, .98, .70, .16, .08), (1.75, 3.90, .85, .90, .82, .14, .1),
            (2.18, 3.74, .64, .70, .80, .16, .1), (2.42, 3.60, .34, .42, .50, .1, .1)])


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.5, 4.0)), ("Colonne", (0, .3, 4.0)), ("Poitrine", (0, -1.05, 3.95)), ("Cou", (0, -1.55, 4.35)), ("Tete", (0, -2.66, 6.35)),
                 ("Machoire", (0, -2.86, 5.84)), ("Queue1", (0, 2.28, 4.38)), ("Queue2", (0, 2.98, 3.75)), ("Garrot", (0, -1.38, 4.84))):
        m.pivot(n, p)
    TR.poser(m, lambda f: "ardoise" if f.h < -.9 else "robe", -1.05, .98)
    jambes(m, ((.38, -1.12, 4.46), (.53, -1.58, 3.66), (.64, -1.24, 2.90), (.66, -1.30, 1.60), (.66, -1.25, .56), (.66, -1.44, 0)),
           ((.48, 1.55, 4.56), (.65, 1.62, 3.74), (.71, 1.16, 2.80), (.68, 2.10, 1.66), (.68, 1.97, .56), (.68, 1.79, 0)), 1.12, ("robe", "ardoise", "sabot"), fanon="crin", limite=1)

    enc = courbe([((0, -1.30, 4.02), .56, 1.00), ((0, -1.92, 4.84), .43, .80), ((0, -2.36, 5.62), .33, .59), ((0, -2.56, 6.26), .27, .42)], k=2)
    crete = lambda t: V((0, -1.02 - 1.16 * t, 4.92 + 1.56 * t + .24 * math.sin(t * math.pi)))
    with m.art("Cou"):
        L(m, enc, "robe", n=10)
        L(m, [(crete(t) + V((0, .0, -.06)), .12, .14) for t in (0, .33, .66, 1)], "crin", n=5)
        for k in range(9):                                        # crins soulevés vers l'arrière, comme une crête de vague
            t = k / 8
            s = -1 if k % 2 else 1
            p = crete(t) + V((s * .05, .0, .02))
            a = .98 + .34 * math.sin(t * math.pi)
            L(m, [(p, .09, .19), (p + V((s * .10, .40 * a, .16)), .10, .25), (p + V((s * .20, .84 * a, .0)), .08, .17), (p + V((s * .22, 1.18 * a, .16)), 0, 0)], "crin2" if k % 3 == 1 else "crin", n=4, fin="pointe")

    H = Repere((0, -2.58, 6.46), (0, -3.72, 5.12))
    with m.art("Tete"):
        L(m, [(H(-.10), .22, .24), (H(.10), .31, .33, .32), (H(.40), .355, .34, .50), (H(.74), .29, .27, .45), (H(1.10), .21, .215, .25), (H(1.44), .205, .205, .21), (H(1.66), .21, .19, .20), (H(1.80), .13, .11, .13)],
          lambda f: "ardoise" if f.i >= 4 else "robe", n=10)
        with m.miroir():
            m.oeil(tuple(H(.45, .10, .33)), tuple(H.vers(.24, .16, 1)), .14, .145, incl=.16, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False, cerne=1.18)
            L(m, [(H(1.52, .08, .16), .055, .03), (H(1.62, .05, .165), .085, .05), (H(1.72, -.01, .145), .035, .03)], "sombre", n=5, cote=tuple(H.vers(.5, .8, 0)))
            oreille(m, (.18, -2.52, 6.66), (.28, -2.62, 7.24), .125, "robe", "rose", avant=(.25, -1, .1))
            tube(m, "corde", [H(-.02, .16, .28), H(.18, -.02, .36), H(.66, -.14, .33), H(1.14, -.08, .225)], .04, n=3)
            tube(m, "corde", [H(.02, .22, .25), H(.13, .36, .0)], .04, n=3)
            m.bloc("corail", H(.10, .10, .36), (.07, .07, .07), n=5, k=1)
        for x, lg, r in ((0, .62, "crin"), (.12, .46, "crin2"), (-.12, .46, "crin2")):
            meche(m, r, H(-.10, .29, x * .7), H.vers(1, .22, x * 1.6), lg, .12, .07, cote=(1, 0, 0), n=4)
        tube(m, "corde", [H(1.14, .245, 0), H(1.14, .17, .175), H(1.14, -.02, .235), H(1.12, -.21, .175), H(1.12, -.38, 0), H(1.12, -.21, -.175), H(1.14, -.02, -.235), H(1.14, .17, -.175), H(1.14, .245, 0)], .042, n=3, cote=tuple(H.d))
    m.pivot("Mors", tuple(H(1.14, -.04, .245)))
    with m.art("Machoire"):
        L(m, [(H(.54, -.28), .20, .20), (H(.94, -.25), .14, .12), (H(1.34, -.19), .135, .09), (H(1.66, -.16), .115, .07)], lambda f: "ardoise" if f.t > .35 else "robe", n=8)

    # queue en panache, portée haute
    with m.art("Queue1"):
        L(m, [((0, 2.18, 4.36), .15, .14), ((0, 2.56, 4.52), .22, .18), ((0, 2.92, 4.24), .28, .23), ((0, 3.08, 3.62), .29, .23)], "crin", n=7)
        meche(m, "crin2", (0, 2.5, 4.62), (0, 1, -.25), .8, .16, .08, cote=(1, 0, 0), n=4)
    with m.art("Queue2"):
        L(m, [((0, 3.04, 3.92), .28, .23), ((0, 3.22, 3.1), .36, .28), ((0, 3.20, 2.2), .26, .20), ((0, 3.42, 1.35), 0, 0)], "crin", n=7, fin="pointe")
        for x, y, z, d, lg in ((.16, 3.24, 3.8, .10, 1.7), (-.16, 3.24, 3.8, .10, 1.7), (0, 3.36, 3.7, .34, 1.35), (.24, 3.05, 3.6, .02, 1.5), (-.24, 3.05, 3.6, .02, 1.5)):
            meche(m, "crin2", (x, y, z), (x * .6, d, -1), lg, .16, .11, cote=(1, 0, 0), n=4)

    # pommelures, sur la croupe et l'épaule
    for k in range(16):
        arr = k < 12
        y = 1.05 + hasard(k, 7) * 1.0 if arr else -1.5 + hasard(k, 5) * .45
        a = (16 if arr else 10) + hasard(k, 3) * 48
        c = V((0, y, 3.95 if arr else 3.75))
        d = V((math.cos(math.radians(a)) * (-1 if k % 2 else 1), 0, math.sin(math.radians(a))))
        t = sur_peau(m, c + d * 3, -d)
        if not t or (not arr and t[0].z > 4.5):
            continue
        n, r = t[1], (.085, .12, .07, .10)[k % 4]
        u = (V((0, 1, -.3)) - n * V((0, 1, -.3)).dot(n)).normalized()
        w = n.cross(u)
        cuisse = abs(t[0].x) - TR.pt(y, max(0.0, math.degrees(math.atan2((t[0].z - 3.9) / .95, abs(t[0].x) / .86)))).x > .03
        cote = "G" if t[0].x > 0 else "D"
        B = [t[0] - n * .012 + u * (math.cos(q) * r * 1.35) + w * (math.sin(q) * r * 1.2) for q in (0, 1.26, 2.51, 3.77, 5.03)]
        with m.art(("HancheAr" if arr else "EpauleAv") + cote if cuisse else "Bassin" if arr else "Poitrine"):
            for q in range(5):
                face(m, "pomme", [B[q], B[(q + 1) % 5], t[0] + n * .028], n)

    with m.art("Colonne"):
        S = dict(cuir="cuir", fonce="cuir_fonce", tapis="voile", lisere="corail", metal="laiton")
        selle(m, TR, -.98, .42, 40, S, hauteurs=(.42, .19, .50), etriers=True, quartier=(16, 50))
        # cordage lové à droite, flotteur de verre et corail à gauche
        c = TR.pt(.66, 148, .16)
        for r in (.27,):
            tube(m, "corde", [c + V((-.05 - (.30 - r) * .5, math.cos(q) * r, math.sin(q) * r * 1.05 - .22)) for q in [k / 7 * math.tau for k in range(8)]], .075, n=4, cote=(1, 0, 0))
        m.bloc("oeil", TR.pt(.68, 24, .24), (.20, .20, .22), n=7, k=2)
        m.bloc("corail", TR.pt(.68, 41, .15), (.10, .10, .09), n=5, k=1)
    with m.art("Poitrine"):
        poitrail(m, TR, "robe", "corde", -1.04, 3.62, -2.20, r=.06, k=1.05)
        for k in range(5):                                         # coquille Saint-Jacques
            a = (k - 2) * .42
            q = V((0, -2.33, 3.62))
            L(m, [(q, .03, .045), (q + V((math.sin(a) * .2, 0, math.cos(a) * .2)), .055, .05), (q + V((math.sin(a) * .27, .02, math.cos(a) * .27)), .03, .03)], "nacre", n=4, cote=(0, 1, 0))
