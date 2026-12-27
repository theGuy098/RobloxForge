"""Cerf lunaire (fiche 55) : cerf élancé bleu nuit constellé, plastron clair, ramure Neon en croissants, lanternes d'argent suspendues."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "cerf_lunaire", "Quadrupede", 8, 6500, "legendaire"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "robe": {"hex": "#3A4A82", "matiere": "poil"},
    "nuit": {"hex": "#24325F", "matiere": "poil"},
    "azur": {"hex": "#6D83C9", "matiere": "poil"},
    "clair": {"hex": "#DCE8FF", "matiere": "poil"},
    "lilas": {"hex": "#C7B8FF", "matiere": "poil"},
    "sabot": {"hex": "#C9D3E8", "matiere": "metal"},
    "sombre": {"hex": "#151C38", "matiere": "cuir"},
    "bois_neon": {"hex": "#9FF5FF", "matiere": "lueur"},
    "oeil": {"hex": "#9FF5FF", "matiere": "lueur"},
    "ivoire": {"hex": "#FFFFFF", "matiere": "os"},
    "etoile": {"hex": "#DCE8FF", "matiere": "lueur"},
    "or": {"hex": "#B99A55", "matiere": "metal"},
    "flamme": {"hex": "#F5D77A", "matiere": "lueur"},
}


def etoile(m, p, n, r):
    """Éclat à quatre branches posé sur la peau."""
    p, n = V(p), V(n).normalized()
    a = V((0, 0, 1)) - n * n.z
    a.normalize()
    b = n.cross(a)
    c = p + n * .03
    bouts = (a * r, b * r * .7, -a * r, -b * r * .7)
    for k in range(4):
        d, e = bouts[k], bouts[(k + 1) % 4]
        face(m, "etoile", [c + d, c + (d + e) * .18, c + n * .03], n)
        face(m, "etoile", [c + (d + e) * .18, c + e, c + n * .03], n)


def lanterne(m, x, y, haut, bas):
    tube(m, "or", [(x, y, haut), (x, y, bas + .5)], .03, n=4)
    for k in range(3):
        z = bas + .5 + (haut - bas - .5) * (k + .5) / 3
        tube(m, "or", [(x - .06, y, z), (x, y, z + .07), (x + .06, y, z), (x, y, z - .07), (x - .06, y, z)], .022, n=4)
    revolution(m, "or", [(0, .31), (.2, .32), (.27, .36), (0, .53)], n=6, centre=(x, y, bas))
    revolution(m, "flamme", [(.17, -.04), (.21, .33)], n=6, centre=(x, y, bas))
    revolution(m, "or", [(0, -.14), (.2, -.04), (.17, 0), (0, .01)], n=6, centre=(x, y, bas))
    for k in range(6):
        t = k / 6 * math.tau
        tube(m, "or", [(x + math.cos(t) * .18, y + math.sin(t) * .18, bas - .03), (x + math.cos(t) * .22, y + math.sin(t) * .22, bas + .34)], .025, n=4)


def modele(m):
    def L(m, pts, role, **k):
        e = 1.2 if m._art.startswith(("EpauleAv", "CoudeAv", "PatteAv", "HancheAr", "GenouAr", "PatteAr")) else (1.12 if m._art in ("Poitrine", "Colonne", "Bassin") else 1.0)
        k.setdefault("n", 8)
        m.loft([(p, a * e, *[b * e for b in r]) for p, a, *r in pts], role, **k)
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.3, 3.9)), ("Colonne", (0, .4, 3.9)), ("Poitrine", (0, -.6, 3.95)),
                 ("Cou", (0, -1.15, 4.4)), ("Tete", (0, -1.7, 6.1)), ("Machoire", (0, -2.0, 5.85)), ("Queue1", (0, 1.95, 4.35)), ("Queue2", (0, 2.45, 4.6))):
        m.pivot(n, p)
    for n, q in (("EpauleAv", (.6, -.9, 3.8)), ("CoudeAv", (.66, -.9, 2.3)), ("PatteAv", (.68, -.98, .7)),
                 ("HancheAr", (.6, 1.35, 3.9)), ("GenouAr", (.72, 1.15, 2.6)), ("PatteAr", (.7, 1.85, 1.35))):
        m.pivot2(n, q)

    robe = lambda f: "clair" if f.h < -.6 else ("nuit" if f.h > .55 else "robe")
    with m.art("Poitrine"):
        L(m, courbe([((0, -1.5, 3.95), .4, .5), ((0, -1.15, 3.9), .82, .95), ((0, -.5, 3.95), .9, .98), ((0, .1, 3.9), .76, .82)], k=2), robe, n=10)
    with m.art("Colonne"):
        L(m, [((0, -.1, 3.9), .77, .83), ((0, .45, 3.95), .68, .7), ((0, .95, 3.98), .72, .75)], robe, n=10)
    with m.art("Bassin"):
        L(m, courbe([((0, .75, 3.95), .72, .76), ((0, 1.4, 4.0), .86, .85), ((0, 1.9, 4.05), .66, .65), ((0, 2.15, 4.15), .25, .28)], k=2), robe, n=10)
    with m.art("Cou"):
        L(m, courbe([((0, -.95, 4.1), .68, .8), ((0, -1.4, 4.8), .48, .56), ((0, -1.55, 5.45), .36, .42), ((0, -1.75, 6.05), .34, .38)], k=2),
          lambda f: "azur" if abs(f.c) > .75 else "robe", n=10)
        # plastron clair : bavette lisse, pointes en bas
        L(m, courbe([((0, -1.92, 5.9), .17, .1), ((0, -1.93, 5.1), .34, .18), ((0, -1.9, 4.45), .55, .28), ((0, -1.8, 3.9), .4, .24)], k=2), "clair", n=8)
        for x, y, z, lg in ((0, -2.02, 4.1, .85), (.28, -1.92, 4.15, .65), (-.28, -1.92, 4.15, .65), (.46, -1.75, 4.5, .55), (-.46, -1.75, 4.5, .55), (.34, -1.8, 5.0, .45), (-.34, -1.8, 5.0, .45)):
            meche(m, "clair", (x, y, z), (x * .4, -.1, -1), lg, .17, .09, n=4)
        for z, y in ((5.9, -1.42), (5.45, -1.15), (4.95, -.95), (4.5, -.65)):       # crinière étoilée
            meche(m, "lilas", (0, y - .1, z), (0, .8, -.45), .65, .16, .08, cote=(1, 0, 0), n=4)

    with m.art("Tete"):
        L(m, courbe([((0, -1.35, 6.3), .3, .3), ((0, -1.8, 6.35), .58, .55), ((0, -2.35, 6.2), .47, .42), ((0, -2.85, 5.98), .25, .25), ((0, -3.15, 5.92), .2, .2)], k=2),
          lambda f: "clair" if f.h < -.5 and f.t > .4 else "robe", n=10, fin="rond")
        L(m, [((0, -3.12, 6.02), .17, .12), ((0, -3.3, 5.98), .12, .1)], "sombre", n=8, fin="rond")
        with m.miroir():
            m.oeil((.45, -2.22, 6.34), (.8, -.6, .12), .2, .16, incl=.3, iris="oeil", contour="sombre", pupille="oeil", reflet="ivoire")
            tube(m, "nuit", [(.18, -2.45, 6.55), (.45, -2.15, 6.62), (.6, -1.8, 6.6)], [.07, .09, .03])
            L(m, [((.45, -1.55, 6.55), .2, .12), ((.95, -1.45, 6.82), .3, .1), ((1.55, -1.3, 6.98), 0, 0)], "robe", n=6, debut="rond", fin="pointe")
            L(m, [((.6, -1.66, 6.62), .12, .05), ((.98, -1.57, 6.82), .18, .05), ((1.42, -1.42, 6.95), 0, 0)], "lilas", n=5, debut="rond", fin="pointe")
    with m.art("Machoire"):
        L(m, [((0, -1.9, 5.9), .34, .16), ((0, -2.5, 5.8), .22, .11), ((0, -3.02, 5.76), .14, .08)], "clair", n=8)

    # ramure en croissants
    with m.art("Tete"), m.miroir():
        poutre = courbe([((.24, -1.7, 6.75), .17, .17), ((.65, -1.62, 7.35), .16, .16), ((1.35, -1.55, 7.65), .15, .15),
                         ((2.0, -1.55, 8.15), .13, .13), ((2.1, -1.6, 8.85), .09, .09), ((1.8, -1.68, 9.45), 0, 0)], k=3)
        m.loft(poutre, "bois_neon", n=6, fin="pointe")
        for pts in (((.55, -1.64, 7.25), (.4, -1.78, 7.95), (.62, -2.3, 8.5)), ((1.1, -1.57, 7.55), (.95, -1.55, 8.4), (1.2, -1.05, 9.15)),
                    ((1.75, -1.55, 7.95), (1.55, -1.45, 8.55), (1.55, -1.95, 9.05)), ((1.75, -1.55, 7.95), (2.45, -1.55, 8.2), (2.75, -1.15, 8.75))):
            tube(m, "bois_neon", list(pts), [.12, .085, .012], n=6)
        lanterne(m, 1.45, -1.56, 7.65, 6.15)
        lanterne(m, 2.25, -1.55, 8.1, 6.85)
        tube(m, "or", [(1.85, -1.55, 8.02), (2.25, -1.55, 8.1)], .05, n=4)

    # pattes fines, sabots d'argent
    with m.miroir():
        with m.art("EpauleAvG"):
            L(m, [((.45, -.9, 4.25), .2, .35), ((.65, -.92, 3.7), .32, .48), ((.66, -.9, 3.0), .22, .28), ((.66, -.9, 2.25), .15, .18)], "robe", n=8)
        with m.art("CoudeAvG"):
            L(m, [((.66, -.9, 2.42), .17, .2), ((.66, -.92, 1.95), .14, .15), ((.68, -.96, .68), .12, .13)], lambda f: "robe" if f.i == 0 else "nuit", n=8)
        with m.art("PatteAvG"):
            L(m, [((.68, -.95, .78), .15, .16), ((.68, -1.02, .42), .15, .16)], "azur", n=8)
            L(m, [((.68, -1.03, .44), .18, .19), ((.69, -1.12, .02), .23, .28)], "sabot", n=8, debut="rond", fin="plat")
        with m.art("HancheArG"):
            L(m, [((.4, 1.4, 4.35), .2, .45), ((.66, 1.38, 3.95), .34, .68), ((.72, 1.22, 3.2), .26, .45), ((.72, 1.1, 2.55), .18, .23)], "robe", n=8)
        with m.art("GenouArG"):
            L(m, [((.72, 1.1, 2.72), .18, .24), ((.72, 1.45, 2.05), .15, .18), ((.7, 1.88, 1.32), .13, .15)], "robe", n=8)
        with m.art("PatteArG"):
            L(m, [((.7, 1.85, 1.45), .13, .15), ((.7, 1.75, .9), .11, .12), ((.7, 1.68, .45), .15, .16)], lambda f: "nuit" if f.i == 0 else "azur", n=8)
            L(m, [((.7, 1.68, .46), .18, .19), ((.7, 1.58, .02), .23, .28)], "sabot", n=8, debut="rond", fin="plat")

    # queue en panache
    with m.art("Queue1"):
        L(m, [((0, 1.95, 4.25), .24, .26), ((0, 2.5, 4.55), .34, .4)], "clair", n=8)
        for k, (x, dz, role) in enumerate(((0, .9, "clair"), (.22, .5, "lilas"), (-.22, .5, "lilas"), (0, -.1, "lilas"))):
            meche(m, role, (x * .5, 2.15, 4.4), (x, 1, dz), 1.15, .3, .14, cote=(1, 0, 0), n=5)
    with m.art("Queue2"):
        L(m, [((0, 2.4, 4.5), .34, .4), ((0, 2.95, 4.95), .3, .36), ((0, 3.45, 5.55), 0, 0)], "clair", n=8, fin="pointe")
        for x, dz, role in ((0, 1.0, "lilas"), (.26, .55, "clair"), (-.26, .55, "clair"), (.15, .1, "lilas"), (-.15, .1, "lilas")):
            meche(m, role, (x * .5, 2.75, 4.75), (x, .8, dz), 1.0, .24, .12, cote=(1, 0, 0), n=5)

    # pelage constellé
    for k in range(46):
        y = .4 + hasard(k, 7) * 1.45
        a = 1.15 + hasard(k, 3) * .8
        s = 1 if k % 2 else -1
        axe = V((0, y, 3.95))
        d = V((math.sin(a) * s, 0, math.cos(a)))
        t = sur_peau(m, axe + d * 4, -d)
        if t:
            art = "Poitrine" if y < .1 else ("Colonne" if y < .85 else "Bassin")
            with m.art(art):
                etoile(m, t[0], t[1], (.07, .11, .06, .15)[k % 4])
    m.fermer()


THEME = "astral"
JEU = {"m1": "corne", "allure": "bondissant", "cone": {"variante": "rayon", "effet": "gel"}, "charge": {"variante": "bond"}}
