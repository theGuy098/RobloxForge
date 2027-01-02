"""Cerf des sylves : robe fauve mouchetée, bavette crème, ramure moussue à feuilles, harnachement de lierre et de cuir vert."""
from outils_montures import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "cerf_des_sylves", "Quadrupede", 8.75, 3600, "elite"
MATIERES = {
    "robe": {"hex": "#96623C", "matiere": "poil", "lisse": True, "force": .45, "variation": .25},
    "dos": {"hex": "#6A4430", "matiere": "poil", "lisse": True, "force": .45, "variation": .25},
    "creme": {"hex": "#E3D3B2", "matiere": "poil", "lisse": True, "force": .45, "variation": .2},
    "tache": {"hex": "#E6CFA2", "matiere": "poil", "force": .3},
    "poils": {"hex": "#EADCBC", "hex2": "#C9AE82", "matiere": "poil", "force": .8},
    "rose": {"hex": "#C08D78", "matiere": "peau"},
    "nez": {"hex": "#2E2422", "matiere": "peau"},
    "sabot": {"hex": "#3A302B", "matiere": "os"},
    "bois": {"hex": "#7E5F42", "hex2": "#E2CFA6", "matiere": "ecorce", "force": .5},
    "mousse": {"hex": "#5F8A3C", "matiere": "mousse"},
    "feuille": {"hex": "#86B24A", "hex2": "#B9CF62", "matiere": "feuille"},
    "cuir": {"hex": "#4C6B3C", "matiere": "cuir", "force": .3, "echelle": .55},
    "cuir_fonce": {"hex": "#3E2B1E", "matiere": "cuir", "force": .3, "echelle": .55},
    "etoffe": {"hex": "#2F5A46", "matiere": "tissu"},
    "lisere": {"hex": "#D8B85E", "matiere": "tissu"},
    "or": {"hex": "#C9A24A", "matiere": "metal"},
    "oeil": {"hex": "#A8692C", "matiere": "peau", "force": .2},
    "sombre": {"hex": "#1C1412", "matiere": "peau", "force": .2},
    "ivoire": {"hex": "#F4ECDC", "matiere": "os", "force": .2},
}
TR = Tronc([(-1.95, 3.72, .32, .40, .42, .1, .1), (-1.74, 3.66, .52, .74, .76, .2, .15), (-1.22, 3.72, .64, 1.06, .98, .46, .2), (-.70, 3.74, .72, .96, .94, .36, .16),
            (0, 3.76, .77, .84, .82, .20, .1), (.62, 3.82, .74, .84, .66, .18, .1), (1.18, 3.92, .73, .86, .56, .18, .1), (1.66, 3.92, .70, .78, .66, .18, .1),
            (2.02, 3.80, .52, .60, .64, .16, .1), (2.24, 3.74, .28, .36, .42, .1, .1)])


def feuille(m, p, d, lg, n=(0, 0, 1)):
    """Feuille de chêne simplifiée : deux pans pliés, lisible des deux côtés."""
    p, d, n = V(p), V(d).normalized(), V(n)
    c = d.cross(n).normalized()
    n = c.cross(d).normalized()
    meche(m, "feuille", p, d, lg, lg * .32, lg * .08, cote=tuple(c), n=3)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.4, 4.0)), ("Colonne", (0, .3, 4.0)), ("Poitrine", (0, -.95, 3.95)), ("Cou", (0, -1.40, 4.35)), ("Tete", (0, -2.05, 6.28)),
                 ("Machoire", (0, -2.35, 6.02)), ("Queue1", (0, 2.12, 4.2)), ("Queue2", (0, 2.42, 4.2)), ("Garrot", (0, -1.22, 4.78))):
        m.pivot(n, p)
    TR.poser(m, lambda f: "creme" if f.h < -.80 and f.i > 2 else "dos" if f.h > .80 else "robe", -.95, .95)
    jambes(m, ((.32, -1.00, 4.36), (.46, -1.40, 3.66), (.54, -1.10, 2.92), (.55, -1.16, 1.66), (.55, -1.12, .60), (.55, -1.28, 0)),
           ((.42, 1.45, 4.50), (.56, 1.50, 3.76), (.60, 1.06, 2.84), (.57, 1.96, 1.82), (.57, 1.82, .60), (.57, 1.66, 0)), .90, ("robe", "dos", "sabot"), larg_sabot=.92, fendu=True)

    enc = courbe([((0, -1.12, 4.00), .46, .84), ((0, -1.52, 4.78), .35, .62), ((0, -1.80, 5.52), .27, .46), ((0, -1.98, 6.14), .24, .34)], k=2)
    with m.art("Cou"):
        L(m, enc, lambda f: "dos" if f.h > .8 else "robe", n=10)
        # bavette : mèches étagées, longues au poitrail
        for z, y, larg, lg in ((5.75, -2.20, .15, .62), (5.25, -2.12, .24, .74), (4.72, -2.02, .33, .92)):
            for x in (0, 1, -1):
                meche(m, "poils", (x * larg, y + abs(x) * .16, z + abs(x) * .10), (x * .16, -.10 + abs(x) * .05, -1), lg * (1 if not x else .85), .20 + larg * .2, .11, cote=(1, -.35 * x, 0), n=4)
        for x in (.44, -.44):
            meche(m, "poils", (x, -1.66, 4.62), (x * .3, -.1, -1), .72, .20, .10, cote=(.6, x, 0), n=4)

    H = Repere((0, -2.00, 6.42), (0, -3.28, 5.72))
    with m.art("Tete"):
        L(m, [(H(-.14), .20, .20), (H(.08), .31, .30, .30), (H(.36), .33, .31, .36), (H(.66), .245, .235, .29), (H(.95), .165, .17, .19), (H(1.20), .155, .15, .15), (H(1.34), .10, .09, .10)],
          lambda f: "creme" if f.h < -.72 or f.i == 5 else "dos" if f.h > .8 and f.i < 4 else "robe", n=10)
        L(m, [(H(1.20, .05), .13, .11), (H(1.36, .03), .11, .10), (H(1.41, .02), .06, .05)], "nez", n=7)
        with m.miroir():
            m.oeil(tuple(H(.40, .07, .31)), tuple(H.vers(.28, .16, 1)), .145, .15, incl=.12, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False, cerne=1.16)
            oreille(m, (.27, -1.92, 6.52), (1.02, -1.72, 6.92), .20, "robe", "rose", avant=(.1, -1, .15))
            tube(m, "cuir_fonce", [H(-.02, .10, .26), H(.20, -.06, .33), H(.58, -.10, .285), H(.94, -.04, .185)], .032, n=3)
            feuille(m, H(-.02, .20, .22), H.vers(-.2, .3, 1), .34)
        tube(m, "cuir_fonce", [H(.95, .195, 0), H(.95, .12, .15), H(.95, -.05, .185), H(.94, -.22, 0), H(.95, -.05, -.185), H(.95, .12, -.15), H(.95, .195, 0)], .034, n=3, cote=tuple(H.d))
        # ramure : merrain recourbé vers l'arrière puis l'avant, andouillers, mousse à la meule
        with m.miroir():
            mer = courbe([((.16, -1.98, 6.62), .14, .14), ((.52, -1.70, 7.08), .115, .115), ((.98, -1.50, 7.62), .10, .10), ((1.22, -1.62, 8.20), .08, .08), ((1.08, -1.92, 8.78), 0, 0)], k=2)
            L(m, mer, "bois", n=5, fin="pointe", cote=(0, 1, 0))
            for a, b, c, r in (((.24, -1.92, 6.74), (.44, -2.42, 6.92), (.42, -2.78, 7.36), .085), ((.62, -1.66, 7.20), (.94, -2.02, 7.34), (1.02, -2.32, 7.74), .075),
                               ((1.00, -1.50, 7.66), (1.42, -1.44, 7.92), (1.60, -1.60, 8.36), .07), ((1.20, -1.60, 8.12), (1.00, -1.24, 8.36), (.98, -1.14, 8.70), .06)):
                L(m, [(a, r, r), (b, r * .8, r * .8), (c, 0, 0)], "bois", n=4, fin="pointe", cote=(0, 1, 0))
            L(m, [((.12, -2.00, 6.56), .16, .16), ((.20, -1.95, 6.68), .22, .22), ((.32, -1.86, 6.82), .15, .15)], "mousse", n=5)
            L(m, [((.74, -1.60, 7.34), .11, .11), ((.86, -1.545, 7.48), .155, .15), ((.98, -1.50, 7.62), .10, .10)], "mousse", n=5)
            for p, d, lg in (((.92, -1.52, 7.56), (.7, .6, .2), .42), ((.88, -1.58, 7.50), (.5, -.3, -.8), .40), ((1.22, -1.60, 8.18), (1, -.2, .1), .36), ((.36, -1.86, 6.86), (.2, .8, .3), .36)):
                feuille(m, p, d, lg)
    m.pivot("Mors", tuple(H(.95, -.05, .20)))
    with m.art("Machoire"):
        L(m, [(H(.42, -.20), .19, .14), (H(.80, -.18), .125, .09), (H(1.20, -.13), .09, .06)], "creme", n=7)

    with m.art("Queue1"):
        L(m, [((0, 2.06, 4.28), .15, .13), ((0, 2.40, 4.30), .19, .14), ((0, 2.56, 4.12), .17, .11)], lambda f: "creme" if f.h < 0 else "dos", n=6)
    with m.art("Queue2"):
        L(m, [((0, 2.42, 4.26), .17, .12), ((0, 2.66, 3.96), .19, .12), ((0, 2.70, 3.52), 0, 0)], lambda f: "dos" if f.h > .3 else "creme", n=6, fin="pointe")

    # mouchetures sur la croupe et les flancs
    for k in range(14):
        y = .72 + hasard(k, 7) * 1.05
        a = 28 + hasard(k, 3) * 46
        p = V((0, y, 3.9)) + V((math.cos(math.radians(a)), 0, math.sin(math.radians(a)))) * 3
        if k % 2:
            p.x = -p.x
        t = sur_peau(m, p, V((0, y, 3.9)) - p)
        if t:
            n = t[1]
            u = V((0, 1, -.35)) - n * V((0, 1, -.35)).dot(n)
            u.normalize()
            w = n.cross(u)
            r = (.075, .10, .06, .085)[k % 4]
            angle = max(0.0, math.degrees(math.atan2((t[0].z - 3.9) / .86, abs(t[0].x) / .73)))
            dehors = abs(t[0].x) - TR.pt(t[0].y, angle).x > .03           # la tache est sur la cuisse : elle la suit
            art = ("HancheArG" if t[0].x > 0 else "HancheArD") if dehors else "Colonne" if t[0].y < .95 else "Bassin"
            B = [t[0] - n * .012 + u * (math.cos(q) * r * 1.5) + w * (math.sin(q) * r * 1.15) for q in (0, 1.26, 2.51, 3.77, 5.03)]
            with m.art(art):
                for q in range(5):
                    face(m, "tache", [B[q], B[(q + 1) % 5], t[0] + n * .03], n)

    with m.art("Colonne"):
        S = dict(cuir="cuir", fonce="cuir_fonce", tapis="etoffe", lisere="lisere", metal="or")
        selle(m, TR, -.88, .34, 40, S, hauteurs=(.40, .18, .46), etriers=True, quartier=(16, 50))
        with m.miroir():
            for y, a in ((-.95, 30), (.51, 26)):
                feuille(m, TR.pt(y, a, .10), (.25, -.3 if y < 0 else .3, -.9), .42, n=(1, 0, .3))
    with m.art("Poitrine"):                                       # guirlande de lierre au poitrail
        poitrail(m, TR, "robe", "cuir_fonce", -.94, 3.68, -1.98, k=.9)
        for x, y, d in ((.12, -2.10, (.5, -.3, -.8)), (-.12, -2.10, (-.5, -.3, -.8)), (0, -2.12, (0, -.2, -1)), (.44, -1.80, (.5, -.2, -.9)), (-.44, -1.80, (-.5, -.2, -.9))):
            feuille(m, (x, y, 3.80), d, .36, n=(x, -1, 0))
