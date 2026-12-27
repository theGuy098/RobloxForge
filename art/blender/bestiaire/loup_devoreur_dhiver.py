"""Fenrhyn, le dévoreur d'hiver (fiche 107) : loup colossal, gueule béante, crinière de stalagmites, chaînes runiques brisées."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "loup_devoreur_dhiver", "Quadrupede", 11, 12600, "boss"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "nuit": {"hex": "#20283A", "matiere": "poil"},
    "acier": {"hex": "#3E4D6E", "matiere": "poil"},
    "givre": {"hex": "#A9BCD6", "matiere": "poil"},
    "glace": {"hex": "#A9BCD6", "matiere": "cristal"},
    "ivoire": {"hex": "#EEF4FA", "matiere": "os"},
    "sombre": {"hex": "#10141F", "matiere": "cuir"},
    "bouche": {"hex": "#4A1826", "matiere": "peau"},
    "fer": {"hex": "#2C3448", "matiere": "metal"},
    "oeil": {"hex": "#FF3B3B", "matiere": "lueur"},
    "rune": {"hex": "#7FE9FF", "matiere": "lueur"},
    "pupille": {"hex": "#3A0508", "matiere": "cuir"},
}


def pic(m, base, direction, L, r, role="glace"):
    b, d = V(base), V(direction).normalized()
    m.loft([(b - d * L * .1, r, r), (b + d * L * .35, r * .82, r * .82), (b + d * L, 0, 0)], role, n=6, debut="rien", fin="pointe")


def chaine(m, pts, R=.34, r=.095, rune=2):
    """Maillons ovales alternés le long de la ligne brisée ; un signe inventé sur un maillon sur `rune`."""
    pts = [V(p) for p in pts]
    pas, k = R * 1.75, 0
    for a, b in zip(pts, pts[1:]):
        d = (b - a)
        n = max(1, round(d.length / pas))
        d.normalize()
        u = d.orthogonal().normalized()
        v = d.cross(u)
        for i in range(n):
            c = a.lerp(b, (i + .5) / n)
            w, z = (u, v) if k % 2 == 0 else (v, u)
            boucle = [c + d * math.cos(j / 8 * math.tau) * R * 1.2 + w * math.sin(j / 8 * math.tau) * R * .72 for j in range(9)]
            tube(m, "fer", boucle, r, n=4, cote=tuple(z), debut="rien", fin="rien")
            if k % rune == 0:     # signe inventé : crochet à trois branches
                for s in (-1, 1):
                    o = c + w * R * .72 * s + z * (r * 1.05)
                    tube(m, "rune", [o - d * .15, o + w * .05 * s, o + d * .13 - w * .05 * s], .035, n=4, cote=tuple(z))
                    o = c + w * R * .72 * s - z * (r * 1.05)
                    tube(m, "rune", [o - d * .12, o + d * .12], .035, n=4, cote=tuple(z))
            k += 1


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 2.2, 5.3)), ("Colonne", (0, .8, 5.6)), ("Poitrine", (0, -.8, 5.8)),
                 ("Cou", (0, -2.2, 6.8)), ("Tete", (0, -3.3, 7.8)), ("Queue1", (0, 3.6, 6.0)), ("Queue2", (0, 5.4, 6.3))):
        m.pivot(n, p)

    robe = lambda f: "givre" if f.h < -.55 else ("nuit" if f.h > .3 else "acier")
    with m.art("Poitrine"):
        m.loft(courbe([((0, -2.6, 5.8), 1.2, 1.5), ((0, -1.7, 5.8), 2.15, 2.45), ((0, -.6, 6.0), 2.25, 2.35), ((0, .4, 5.8), 1.7, 1.8)], k=2), robe, n=10)
    with m.art("Colonne"):
        m.loft([((0, .1, 5.8), 1.7, 1.75), ((0, .9, 5.6), 1.35, 1.45), ((0, 1.7, 5.5), 1.45, 1.5)], robe, n=10)
    with m.art("Bassin"):
        m.loft(courbe([((0, 1.4, 5.5), 1.45, 1.5), ((0, 2.4, 5.6), 1.75, 1.7), ((0, 3.3, 5.6), 1.3, 1.35), ((0, 3.8, 5.7), .6, .65)], k=2), robe, n=10)

    # fourrure en lames sur le corps
    with m.miroir():
        for i, y in enumerate((-1.6, -.7, .2, 1.1, 2.0, 2.9)):
            art = "Poitrine" if y < .3 else ("Colonne" if y < 1.5 else "Bassin")
            x = (2.05, 2.15, 1.55, 1.3, 1.65, 1.45)[i]
            with m.art(art):
                meche(m, "acier", (x, y, 5.6), (.3, 1, -.45), 1.8, .5, .2, cote=(0, .4, 1), n=4)
                meche(m, "nuit", (x * .92, y + .3, 6.7), (.3, 1, -.1), 1.7, .48, .2, cote=(0, .1, 1), n=4)
                meche(m, "givre", (x * .72, y + .2, 4.3), (.15, .7, -.9), 1.4, .36, .15, cote=(0, 1, .7), n=4)
    with m.art("Poitrine"):
        for x, z, lg in ((0, 4.6, 2.0), (.7, 4.8, 1.7), (-.7, 4.8, 1.7), (1.35, 5.1, 1.4), (-1.35, 5.1, 1.4)):
            meche(m, "givre", (x, -2.35, z), (x * .12, -.35, -1), lg, .48, .2, n=4)
        for x in (-1.1, -.4, .4, 1.1):
            meche(m, "givre", (x, -2.55, 5.8), (x * .2, -.45, -1), 1.3, .4, .18, n=4)

    # crinière de stalagmites : deux rangs + épines latérales
    for art, y, z, L in (("Poitrine", -1.7, 7.9, 3.0), ("Poitrine", -.8, 8.1, 3.3), ("Poitrine", .2, 7.6, 2.7), ("Colonne", 1.0, 6.9, 2.2),
                         ("Bassin", 2.0, 7.0, 1.8), ("Bassin", 2.9, 6.8, 1.3)):
        with m.art(art):
            pic(m, (0, y + .35, z), (0, .55, 1), L * .8, .34, "rune")
            with m.miroir():
                pic(m, (.75, y, z - .35), (.45, .5, 1), L, .45)
                pic(m, (.4, y - .3, z - .15), (.2, .35, 1), L * .55, .24)
    with m.art("Poitrine"):
        with m.miroir():
            for y, z, L in ((-1.9, 7.0, 2.4), (-1.0, 7.0, 2.2), (-.1, 6.8, 1.8)):
                pic(m, (1.6, y, z), (1, .55, .75), L, .36)
                pic(m, (1.75, y + .45, z - .5), (1, .8, .3), L * .6, .25, "rune")

    with m.art("Cou"):
        m.loft([((0, -1.8, 6.4), 1.45, 1.55), ((0, -2.7, 7.2), 1.25, 1.35), ((0, -3.4, 7.9), 1.15, 1.2)], robe, n=10)
        collerette(m, "acier", (0, -2.5, 6.9), (0, 1, -.35), 1.4, 1.5, 14, 1.9, .5, .2, ouverture=.5, n=4)
        collerette(m, "givre", (0, -2.1, 6.5), (0, 1, -.4), 1.55, 1.65, 9, 1.7, .45, .18, debut=math.pi * .95, fin=math.pi * 2.05, ouverture=.45, n=4)
        # collier de fer brisé
        tube(m, "fer", [(math.cos(t) * 1.6, -2.95 - math.sin(t) * .35, 6.85 + math.sin(t) * 1.6) for t in [math.pi * (.95 + 1.1 * k / 10) for k in range(11)]], .28, n=6, cote=(0, 1, 0))
        for k in range(1, 10, 2):
            t = math.pi * (.95 + 1.1 * k / 10)
            c = V((math.cos(t) * 1.86, -2.95 - math.sin(t) * .35, 6.85 + math.sin(t) * 1.86))
            tube(m, "rune", [c + V((-.12, -.14, -.12)), c + V((.06, -.16, .02)), c + V((-.02, -.14, .17))], .055, n=4)

    # tête : gueule béante
    peint = lambda f: "givre" if f.h < -.25 else ("nuit" if f.h > .45 else "acier")
    haut = [((0, -2.9, 8.2), 1.0, .95), ((0, -3.7, 8.4), 1.5, 1.2), ((0, -4.5, 8.35), 1.35, 1.0), ((0, -5.1, 8.0), .85, .62),
            ((0, -6.0, 7.9), .72, .48), ((0, -6.6, 7.9), .52, .36)]
    bas = [((0, -3.3, 7.35), .95, .4), ((0, -4.3, 7.15), .92, .34), ((0, -5.3, 7.2), .65, .28), ((0, -6.2, 7.3), .42, .2)]
    tourne = gueule(m, haut, bas, (0, -3.5, 7.45), .62, peint, lambda f: "bouche" if f.h > .55 else "givre",
                    dents_haut=[(.97, .42, .95), (.86, .82, .5), (.76, .85, .45), (.66, .8, .55), (.56, .75, .4)],
                    dents_bas=[(.93, .55, .9), (.8, .8, .45), (.66, .82, .4), (.52, .82, .38), (.4, .8, .32)], r_dent=.17)
    with m.art("Tete"):
        m.loft([((0, -3.6, 7.6), .7, .3), ((0, -5.0, 7.55), .5, .18), ((0, -6.2, 7.6), .3, .1)], "bouche", n=8)
        m.bloc("sombre", (0, -6.68, 8.12), (.38, .24, .26), n=8)
        with m.miroir():
            # babines retroussées
            tube(m, "sombre", [(.3, -6.62, 7.66), (.68, -6.0, 7.6), (.82, -5.2, 7.62), (1.15, -4.3, 7.65), (.95, -3.6, 7.5)], [.09, .12, .13, .12, .08], n=5)
            for y in (-5.5, -5.85, -6.2):
                tube(m, "nuit", [(.0, y, 8.46), (.45, y + .06, 8.38), (.74, y + .14, 8.05)], .075, n=4)
            m.oeil((.83, -4.98, 8.62), (.42, -.88, .22), .46, .27, incl=.4, iris="oeil", contour="sombre", pupille="pupille", reflet="ivoire", fente=True, cerne=1.4)
            # sourcil lourd, froncé
            tube(m, "nuit", [(.18, -5.3, 8.66), (.7, -5.18, 9.0), (1.4, -4.55, 9.3)], [.19, .3, .1], n=6)
            meche(m, "givre", (1.15, -4.55, 9.2), (.8, .5, .55), 1.2, .28, .13, n=4)
            # joues
            for z, lg, role in ((8.3, 1.7, "acier"), (7.9, 2.0, "givre"), (7.5, 1.6, "givre")):
                meche(m, role, (1.2, -3.8, z), (.75, .65, (z - 8.0) * .7), lg, .42, .18, cote=(0, -.3, 1), n=4)
            # oreilles déchirées
            m.loft([((.95, -3.5, 9.1), .55, .3), ((1.2, -3.35, 9.9), .48, .2), ((1.33, -3.2, 10.45), .24, .12), ((1.55, -3.05, 11.0), 0, 0)], "nuit", n=8, debut="rond", fin="pointe")
            m.loft([((.95, -3.76, 9.3), .28, .07), ((1.17, -3.55, 9.95), .24, .07), ((1.38, -3.3, 10.55), 0, 0)], "bouche", n=6, debut="rond", fin="pointe")
            meche(m, "acier", (1.45, -3.3, 9.7), (.55, .2, .85), .85, .2, .1, cote=(0, -1, 0), n=4)
        for x, lg in ((0, 1.2), (.4, .9), (-.4, .9)):
            meche(m, "nuit", (x, -4.0, 9.4), (x * .4, .75, .6), lg, .28, .13, n=4)
    with m.art("Machoire"):
        for x, lg in ((0, 1.0), (.5, .8), (-.5, .8)):
            meche(m, "givre", tourne((x, -4.4, 6.85)), (x * .4, .35, -1), lg, .26, .12, n=4)

    # pattes épaisses, griffes de glace
    for noms, pts in ((("EpauleAv", "CoudeAv", "PatteAv"), ((1.7, -1.2, 5.2), (2.05, -.9, 3.0), (2.15, -1.35, .9))),
                      (("HancheAr", "GenouAr", "PatteAr"), ((1.45, 2.4, 5.2), (2.05, 1.8, 3.1), (2.1, 2.95, 1.55)))):
        for n, q in zip(noms, pts):
            m.pivot2(n, q)
    with m.miroir():
        with m.art("EpauleAvG"):
            m.loft([((1.4, -1.3, 6.0), .75, 1.0), ((1.85, -1.15, 4.7), .95, 1.15), ((2.05, -.9, 3.0), .62, .66)], "acier", n=10)
            for z, lg in ((5.4, 1.7), (4.4, 1.5), (3.7, 1.2)):
                meche(m, "nuit", (2.5, -.7, z), (.35, .7, -.7), lg, .36, .16, cote=(0, .7, .7), n=4)
        with m.art("CoudeAvG"):
            m.loft([((2.05, -.9, 3.15), .65, .68), ((2.1, -1.1, 2.0), .58, .6), ((2.15, -1.35, .9), .6, .6)], "acier", n=10)
            meche(m, "givre", (2.1, -.5, 2.9), (.1, .9, -.55), 1.2, .32, .14, n=4)
            tube(m, "fer", [(2.15 + math.cos(t / 10 * math.tau) * .66, -1.27 + math.sin(t / 10 * math.tau) * .66, 1.45) for t in range(11)], .19, n=6, cote=(0, 0, 1), debut="rien", fin="rien")
            tube(m, "rune", [(2.15 + math.cos(t / 10 * math.tau) * .85, -1.27 + math.sin(t / 10 * math.tau) * .85, 1.45 + .07 * (-1) ** t) for t in range(11)], .045, n=4, cote=(0, 0, 1), debut="rien", fin="rien")
        with m.art("HancheArG"):
            m.loft([((1.2, 2.3, 5.9), .7, 1.0), ((1.7, 2.3, 4.7), .9, 1.25), ((2.05, 1.8, 3.1), .6, .7)], "acier", n=10)
            for z, lg in ((5.2, 1.6), (4.1, 1.4)):
                meche(m, "nuit", (2.3, 2.9, z), (.3, .8, -.55), lg, .36, .16, n=4)
        with m.art("GenouArG"):
            m.loft([((2.05, 1.8, 3.2), .62, .7), ((2.1, 3.0, 1.9), .42, .48), ((2.1, 2.75, .8), .42, .45)], "acier", n=10)
            meche(m, "givre", (2.1, 3.3, 2.1), (0, .8, -.6), .9, .25, .12, n=4)
        for art, x, y in (("PatteAvG", 2.15, -1.6), ("PatteArG", 2.1, 2.65)):
            with m.art(art):
                m.loft([((x, y + .25, 1.0), .6, .6), ((x, y, .45), .82, .9), ((x, y - .1, .05), .8, .9)], "nuit", n=10, debut="rond", fin="plat")
                for dx in (-.5, 0, .5):
                    m.bloc("acier", (x + dx, y - .75, .4), (.3, .46, .36), n=7)
                    m.griffe("glace", (x + dx, y - 1.05, .45), (dx * .25, -1, -.12), .85, .2)

    with m.art("Queue1"):
        m.loft(courbe([((0, 3.4, 5.9), .55, .6), ((0, 4.3, 6.1), .95, 1.0), ((0, 5.4, 6.3), 1.05, 1.1)], k=2), robe, n=10)
        collerette(m, "acier", (0, 4.5, 6.1), (0, 1, .1), .9, .95, 10, 1.6, .45, .18, ouverture=.6, n=4)
    with m.art("Queue2"):
        m.loft([((0, 5.3, 6.3), 1.05, 1.1), ((0, 6.5, 6.8), .85, .9), ((0, 7.9, 7.6), 0, 0)], "acier", n=10, fin="pointe")
        collerette(m, "nuit", (0, 5.7, 6.45), (0, 1, .35), .95, 1.0, 10, 1.8, .45, .18, ouverture=.55, n=4)
        collerette(m, "givre", (0, 6.6, 6.9), (0, 1, .5), .65, .7, 8, 1.4, .35, .15, ouverture=.45, n=4)
        for x, z in ((.4, 7.3), (-.4, 7.3), (0, 7.6)):
            pic(m, (x, 6.3, z), (x, .7, .8), 1.4, .22)

    # chaînes brisées qui fouettent
    with m.miroir():
        with m.art("Cou"):
            chaine(m, [(1.55, -2.95, 6.5), (2.7, -3.0, 5.2), (3.7, -2.4, 4.6), (4.5, -1.3, 4.9), (4.9, -.2, 5.9), (4.8, .5, 6.9)], R=.36)
        with m.art("CoudeAvG"):
            chaine(m, [(2.95, -1.27, 1.45), (3.7, -1.1, .75), (4.2, -.2, .5), (4.45, .9, .8), (4.5, 1.6, 1.7)], R=.33)
    m.fermer()


THEME = "glace"
JEU = {"m1": "morsure", "allure": "lourd", "cone": {"variante": "cri", "effet": "gel"}, "charge": {"variante": "bond"}}
