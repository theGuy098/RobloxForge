"""Bouquetin gravelame (fiche 79) : bouquetin trapu à toison claire, grandes cornes de pierre en lames enroulées, veines bleues."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "bouquetin_gravelame", "Quadrupede", 5.5, 4500, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "gris": {"hex": "#9AA3AD", "matiere": "pierre"},
    "roche": {"hex": "#5F6873", "matiere": "pierre"},
    "toison": {"hex": "#E9E2D0", "matiere": "poil"},
    "brun": {"hex": "#8C5A3C", "matiere": "poil"},
    "minerai": {"hex": "#4FA3C7", "matiere": "lueur"},
    "oeil": {"hex": "#F2B441", "matiere": "cuir"},
    "sombre": {"hex": "#33281F", "matiere": "cuir"},
    "ivoire": {"hex": "#FFFDF5", "matiere": "os"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, .9, 2.4)), ("Colonne", (0, .35, 2.5)), ("Poitrine", (0, -.3, 2.5)),
                 ("Cou", (0, -.8, 3.0)), ("Tete", (0, -1.2, 3.65)), ("Machoire", (0, -1.55, 3.3)), ("Queue1", (0, 1.55, 2.95)), ("Queue2", (0, 1.85, 3.15))):
        m.pivot(n, p)
    for n, q in (("EpauleAv", (.6, -.6, 2.15)), ("CoudeAv", (.68, -.65, 1.3)), ("PatteAv", (.7, -.7, .55)),
                 ("HancheAr", (.6, 1.0, 2.2)), ("GenouAr", (.72, .9, 1.4)), ("PatteAr", (.72, 1.3, .7))):
        m.pivot2(n, q)

    with m.art("Poitrine"):
        m.loft(courbe([((0, -1.1, 2.4), .45, .55), ((0, -.75, 2.55), .95, 1.0), ((0, -.2, 2.65), 1.05, 1.02), ((0, .2, 2.55), .9, .88)], k=2), "toison", n=10)
    with m.art("Colonne"):
        m.loft([((0, .05, 2.55), .9, .88), ((0, .4, 2.5), .86, .82), ((0, .7, 2.5), .88, .84)], "toison", n=10)
    with m.art("Bassin"):
        m.loft(courbe([((0, .5, 2.5), .88, .84), ((0, 1.0, 2.55), .98, .92), ((0, 1.45, 2.55), .72, .72), ((0, 1.7, 2.6), .28, .3)], k=2), "toison", n=10)

    # toison en touffes facettées
    with m.miroir():
        for art, y, r in (("Poitrine", -.65, 1.0), ("Poitrine", -.15, 1.03), ("Colonne", .4, .88), ("Bassin", .95, .98), ("Bassin", 1.4, .76)):
            with m.art(art):
                for k, a in enumerate((.55, 1.25, 1.95)):
                    d = V((math.sin(a), 0, math.cos(a)))
                    p = V((0, y + .18 * (k % 2), 2.55)) + d * r * .92
                    meche(m, "gris" if (k == 2 and y > 0) else "toison", p, (d.x * .25, .75, -.55 if k else -.1), .72, .28, .14, cote=(0, -d.z, d.x) if False else (d.z, 0, -d.x), n=4)
    with m.art("Poitrine"):
        for x, z, lg in ((0, 2.55, .95), (.42, 2.65, .8), (-.42, 2.65, .8), (.25, 3.0, .6), (-.25, 3.0, .6)):
            meche(m, "toison", (x, -1.05, z), (x * .25, -.3, -1), lg, .25, .13, n=4)

    # selle de rochers et herbe rase
    with m.art("Poitrine"):
        m.bloc("roche", (0, -.2, 3.75), (.6, .48, .55), n=7, bruit=.2, k=1)
    with m.art("Colonne"):
        m.bloc("gris", (.1, .45, 3.55), (.66, .5, .52), n=7, bruit=.2, k=1)
    with m.art("Bassin"):
        m.bloc("roche", (-.08, 1.1, 3.5), (.52, .45, .45), n=7, bruit=.2, k=1)
        for x, y in ((.45, 1.2), (-.55, .9), (.3, .8)):
            for dx in (-.12, .08):
                meche(m, "brun", (x + dx, y, 3.35), (dx, .1, 1), .34, .07, .04, n=4)

    with m.art("Cou"):
        m.loft([((0, -.7, 2.75), .68, .72), ((0, -1.0, 3.25), .52, .55), ((0, -1.25, 3.7), .45, .47)], "toison", n=10)
    with m.art("Tete"):
        # front bombé, chanfrein court, museau brun clair
        m.loft(courbe([((0, -.9, 3.95), .42, .44), ((0, -1.35, 4.05), .72, .68), ((0, -1.82, 3.88), .6, .57), ((0, -2.15, 3.55), .42, .4)], k=2), "toison", n=12)
        m.loft(courbe([((0, -1.98, 3.55), .42, .37), ((0, -2.3, 3.38), .43, .34), ((0, -2.52, 3.35), .3, .24)], k=2), "brun", n=10)
        m.loft([((0, -2.5, 3.5), .2, .09), ((0, -2.62, 3.46), .15, .08)], "sombre", n=8)
        with m.miroir():
            m.bloc("sombre", (.2, -2.57, 3.4), (.07, .05, .06), n=6, k=1)
            m.oeil((.46, -1.99, 3.98), (.55, -.82, .12), .23, .2, incl=.18, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=False)
            tube(m, "brun", [(.14, -2.1, 4.2), (.46, -1.99, 4.3), (.72, -1.7, 4.2)], [.08, .1, .05])
            # oreilles
            m.loft([((.6, -1.25, 3.85), .17, .1), ((1.0, -1.28, 3.7), .24, .09), ((1.42, -1.3, 3.55), 0, 0)], "toison", n=6, debut="rond", fin="pointe")
            m.loft([((.72, -1.36, 3.82), .1, .04), ((1.02, -1.37, 3.7), .15, .04), ((1.3, -1.36, 3.6), 0, 0)], "brun", n=5, debut="rond", fin="pointe")
            # cornes en lames enroulées : montent, filent en arrière, redescendent et reviennent en pointe
            pts = [(.38, -1.55, 4.52), (.62, -1.3, 5.2), (.92, -.75, 5.5), (1.22, -.1, 5.3), (1.42, .25, 4.65), (1.55, .02, 4.05), (1.72, -.55, 3.85), (1.92, -1.05, 4.15)]
            lg = [.3, .31, .3, .27, .23, .18, .12, 0]
            m.loft([(p, lg[i] * .55, lg[i] * 1.12) for i, p in enumerate(pts)], "gris", n=4, debut="plat", fin="pointe", phase=math.pi / 4 * 0)
            # arête vive extérieure en lames
            for i in range(1, 6):
                p, q = V(pts[i]), V(pts[i + 1])
                radial = (p - V((p.x, -.5, 4.6))).normalized()
                base = p + radial * lg[i] * .85
                m.corne("roche", [base, (base + q + radial * lg[i + 1]) / 2 + radial * .2, q + radial * (lg[i + 1] + .24)], .15, n=4, plat=.4)
            # stries en anneaux et veines de minerai
            for i in (1, 2, 3, 4):
                p, a = V(pts[i]), (V(pts[i + 1]) - V(pts[i - 1])).normalized()
                tube(m, "roche", [p - a * .07, p + a * .07], lg[i] * .9, n=6)
            for i in (0, 1, 2, 3, 4, 5):
                p, q = V(pts[i]), V(pts[i + 1])
                a = p.lerp(q, .5)
                e = (lg[i] + lg[i + 1]) / 2
                m.bloc("minerai", a + V((e * .48, 0, 0)), (.08, .1, .13), n=4, k=1, axe=(q - p))
    with m.art("Machoire"):
        m.loft([((0, -1.55, 3.3), .36, .16), ((0, -2.1, 3.12), .3, .13), ((0, -2.4, 3.1), .2, .09)], "toison", n=8)
        # barbiche tressée
        for k, (y, z, r) in enumerate(((-2.18, 2.88, .2), (-2.2, 2.6, .17), (-2.21, 2.35, .14))):
            m.bloc("brun", (0, y, z), (r, r * .85, r * .9), n=7, k=1, axe=(.4 if k % 2 else -.4, 0, 1))
        tube(m, "oeil", [(0, -2.21, 2.25), (0, -2.21, 2.14)], .11, n=6)
        meche(m, "brun", (0, -2.21, 2.18), (0, -.05, -1), .45, .14, .09, n=4)

    with m.miroir():
        for haut, mid, pied, pts in (("EpauleAvG", "CoudeAvG", "PatteAvG", ((.55, -.6, 2.4), (.68, -.65, 1.3), (.7, -.7, .55))),
                                     ("HancheArG", "GenouArG", "PatteArG", ((.55, 1.05, 2.45), (.74, .9, 1.4), (.72, 1.3, .65)))):
            a, b, c = map(V, pts)
            with m.art(haut):
                m.loft([(a, .36, .45), ((a + b) / 2 + V((.04, 0, 0)), .37, .42), (b, .24, .26)], "toison", n=8)
                for d in ((.24, 0, 0), (0, -.26, 0), (.1, .26, 0)):
                    meche(m, "toison", (a + b) / 2 + V(d) + V((0, 0, .15)), (d[0] * .3, d[1] * .3, -1), .6, .18, .08, n=4)
            with m.art(mid):
                m.loft([(b + V((0, 0, .08)), .25, .27), (b.lerp(c, .5), .2, .21), (c, .2, .21)], "brun", n=8)
            x = c.x
            y = c.y - (.02 if pied == "PatteAvG" else .18)
            with m.art(pied):
                m.loft([(c + V((0, 0, .08)), .21, .22), ((x, y, .34), .24, .25)], "brun", n=8)
                m.loft([((x, y - .04, .38), .29, .32), ((x, y - .12, .02), .36, .43)], "roche", n=8, debut="rond", fin="plat")

    with m.art("Queue1"):
        m.loft([((0, 1.55, 2.85), .24, .24), ((0, 1.95, 3.15), .27, .27)], "toison", n=8)
    with m.art("Queue2"):
        m.loft([((0, 1.85, 3.08), .27, .27), ((0, 2.1, 3.4), .2, .2), ((0, 2.3, 3.75), 0, 0)], "toison", n=8, fin="pointe")
        for x in (-.17, .17):
            meche(m, "toison", (x, 1.95, 3.2), (x, .7, .5), .5, .15, .08, n=4)
    m.fermer()


THEME = "pierre"
JEU = {"m1": "corne", "allure": "bondissant", "cone": {"variante": "onde", "effet": "repousse"}, "charge": {"variante": "bond"}}
