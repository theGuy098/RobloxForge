"""Morse brise-banquise (fiche 102) : morse dressé sur ses nageoires, défenses immenses cerclées de bleu, harnais de glace."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "morse_brise_banquise", "Quadrupede", 4.5, 3800, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "brun": {"hex": "#6E5B5A", "matiere": "peau"},
    "clair": {"hex": "#A38884", "matiere": "peau"},
    "creme": {"hex": "#EFE6D2", "matiere": "os"},
    "bleu": {"hex": "#3D7EA6", "matiere": "cuir"},
    "givre": {"hex": "#C9E8F5", "matiere": "cristal"},
    "sombre": {"hex": "#2E2626", "matiere": "cuir"},
    "anneau": {"hex": "#49B6E8", "matiere": "lueur"},
    "oeil": {"hex": "#E8A53B", "matiere": "cuir"},
    "ivoire": {"hex": "#FFF8EA", "matiere": "os"},
}


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.2, .9)), ("Colonne", (0, .6, 1.4)), ("Poitrine", (0, -.1, 2.0)),
                 ("Cou", (0, -.5, 2.8)), ("Tete", (0, -.8, 3.3)), ("Machoire", (0, -1.3, 2.9)), ("Queue1", (0, 2.1, .6)), ("Queue2", (0, 2.6, .4))):
        m.pivot(n, p)
    for n, q in (("EpauleAv", (1.1, -.4, 1.8)), ("CoudeAv", (1.55, -.6, .95)), ("PatteAv", (1.75, -.85, .35)),
                 ("HancheAr", (.85, 1.6, .7)), ("GenouAr", (1.15, 1.75, .45)), ("PatteAr", (1.35, 1.9, .2))):
        m.pivot2(n, q)

    peau = lambda f: "clair" if f.h < -.3 else "brun"
    with m.art("Poitrine"):
        m.loft(courbe([((0, -.35, 1.15), 1.0, .85), ((0, -.3, 1.8), 1.45, 1.25), ((0, -.35, 2.5), 1.15, 1.05), ((0, -.6, 3.0), .85, .8)], k=2),
               lambda f: "brun" if f.h > .15 else "clair", n=10, cote=(1, 0, 0))
    with m.art("Colonne"):
        m.loft([((0, -.15, 1.65), 1.38, 1.2), ((0, .5, 1.35), 1.45, 1.1), ((0, 1.0, 1.05), 1.25, .95)], peau, n=10)
    with m.art("Bassin"):
        m.loft(courbe([((0, .85, 1.1), 1.27, .98), ((0, 1.6, .8), .95, .72), ((0, 2.25, .55), .45, .36)], k=2), peau, n=10)
    # plis de peau : bourrelets
    for art, y, z, rx, rz in (("Colonne", .35, 1.45, 1.5, 1.16), ("Bassin", 1.15, 1.0, 1.2, .9), ("Bassin", 1.7, .75, .9, .68)):
        with m.art(art):
            tube(m, "brun", [(math.cos(t) * rx, y, z + math.sin(t) * rz) for t in [math.pi * (-.1 + 1.2 * k / 6) for k in range(7)]],
                 [.04, .11, .12, .12, .12, .11, .04], n=4, cote=(0, 1, 0))
    with m.art("Cou"):
        m.loft([((0, -.45, 2.55), 1.0, .9), ((0, -.75, 3.15), .85, .8)], "brun", n=10)

    with m.art("Tete"):
        m.loft(courbe([((0, -.35, 3.5), .6, .55), ((0, -.85, 3.62), 1.0, .83), ((0, -1.4, 3.55), .95, .72), ((0, -1.72, 3.35), .7, .45)], k=2), "brun", n=10)
        with m.miroir():
            # coussinets à moustaches raides
            m.bloc("clair", (.43, -1.85, 3.14), (.55, .4, .4), n=8, k=3)
            for i, (dx, dz) in enumerate(((.1, .1), (.38, .02), (.18, -.08), (.3, -.18))):
                b = V((.43 + dx, -2.22 + dx * .25, 3.14 + dz))
                tube(m, "creme", [b, b + V((.16 + dx * .5, -.26, -.06 + dz * .4)), b + V((.3 + dx * .8, -.34, -.24 + dz * .5))], [.035, .026, .008], n=4)
            m.oeil((.55, -1.62, 3.83), (.38, -.9, .2), .24, .19, incl=.28, iris="oeil", contour="clair", pupille="sombre", reflet="ivoire", fente=False, cerne=1.35)
            tube(m, "sombre", [(.2, -1.72, 4.02), (.6, -1.62, 4.18), (.95, -1.3, 4.1)], [.07, .12, .05], n=5)
            m.bloc("brun", (.93, -.75, 3.85), (.16, .14, .18), n=6)
            # défenses immenses serties d'anneaux
            d = [(.5, -1.92, 3.0), (.62, -2.22, 2.35), (.72, -2.38, 1.6), (.74, -2.28, .95), (.68, -2.0, .48)]
            m.corne("creme", d, .27, n=6)
            for (a, b, t, r) in ((d[0], d[1], .85, .26), (d[2], d[3], .25, .21)):
                a, b = V(a), V(b)
                c, u = a.lerp(b, t), (b - a).normalized()
                tube(m, "anneau", [c - u * .07, c + u * .07], r, n=6)
        m.bloc("sombre", (0, -2.05, 3.48), (.27, .17, .16), n=8)
        for x, z, lg in ((0, 4.3, .5), (.25, 4.27, .38), (-.25, 4.27, .38)):
            m.corne("givre", [(x, -.95, z), (x * 1.5, -.75, z + lg)], .11, n=4)
    with m.art("Machoire"):
        m.loft([((0, -1.15, 2.9), .55, .28), ((0, -1.65, 2.75), .45, .24), ((0, -1.95, 2.75), .25, .14)], "clair", n=10)

    # harnais de glace
    with m.art("Poitrine"):
        for s in (-1, 1):
            tube(m, "bleu", [(s * 1.05, -.2, 2.85), (s * .75, -1.25, 2.4), (0, -1.68, 1.85), (-s * .8, -1.35, 1.45), (-s * 1.38, -.5, 1.35)], [.11] * 5, n=4)
        revolution(m, "givre", [(0, -.02), (.42, 0), (.3, .18), (0, .28)], n=6, axe=(0, -1, .05), centre=(0, -1.68, 1.86))
        m.bloc("anneau", (0, -1.98, 1.88), (.15, .08, .15), n=6)
        tube(m, "bleu", [(math.cos(t) * 1.48, -.25, 1.8 + math.sin(t) * 1.3) for t in [math.pi * (-.15 + 1.3 * k / 8) for k in range(9)]], .11, n=4, cote=(0, 1, 0))
        with m.miroir():
            m.corne("givre", [(.95, -.3, 2.8), (1.45, -.2, 3.25), (1.65, -.1, 3.75)], .26, n=5)
    # givre dorsal : cinq cristaux
    for art, x, y, z, L, r in (("Poitrine", 0, .35, 2.95, 1.15, .32), ("Colonne", .45, .55, 2.25, .85, .26), ("Colonne", -.45, .55, 2.25, .85, .26),
                               ("Colonne", 0, .95, 2.0, .9, .27), ("Bassin", 0, 1.45, 1.45, .65, .2)):
        with m.art(art):
            m.loft([((x, y - .12, z - .35), r, r), ((x * 1.2, y + .1, z + L * .35), r * .9, r * .9), ((x * 1.5, y + .35, z + L), 0, 0)], "givre", n=6, debut="rien", fin="pointe")
            tube(m, "bleu", [(x, y - .08, z - .22), (x * 1.05, y - .02, z - .02)], r * 1.15, n=5, debut="rien", fin="rien")

    with m.miroir():
        # nageoires avant : le morse se dresse dessus
        with m.art("EpauleAvG"):
            m.loft([((.95, -.35, 2.05), .42, .5), ((1.35, -.5, 1.45), .48, .52), ((1.6, -.62, .95), .34, .38)], "brun", n=10)
        with m.art("CoudeAvG"):
            m.loft([((1.57, -.6, 1.05), .36, .4), ((1.78, -.85, .35), .34, .3)], "brun", n=10)
        with m.art("PatteAvG"):
            m.loft([((1.7, -.55, .3), .34, .26), ((1.95, -1.05, .2), .66, .2), ((2.15, -1.65, .11), .72, .11)], "sombre", n=10, debut="rond", fin="rond")
            m.loft([((1.72, -.7, .48), .26, .14), ((1.95, -1.15, .35), .42, .12), ((2.05, -1.45, .24), .3, .07)], "brun", n=8)
            for k in (-1, 0, 1):
                m.griffe("creme", (2.15 + k * .42, -1.85 + abs(k) * .14, .16), (k * .3, -1, -.1), .4, .11)
        with m.art("HancheArG"):
            m.loft([((.7, 1.5, .85), .36, .4), ((1.15, 1.75, .45), .3, .28)], "brun", n=8)
        with m.art("GenouArG"):
            m.loft([((1.1, 1.73, .48), .3, .27), ((1.38, 1.92, .25), .28, .16)], "brun", n=8)
        with m.art("PatteArG"):
            m.loft([((1.3, 1.85, .25), .26, .15), ((1.65, 2.2, .14), .48, .11), ((1.9, 2.55, .08), .5, .06)], "sombre", n=8)

    # queue bilobée
    with m.art("Queue1"):
        m.loft([((0, 2.05, .6), .48, .36), ((0, 2.65, .35), .26, .18)], "brun", n=8)
    with m.art("Queue2"):
        with m.miroir():
            m.loft([((.05, 2.55, .32), .2, .14), ((.55, 2.95, .18), .42, .1), ((1.05, 3.2, .1), 0, 0)], "sombre", n=8, debut="rond", fin="pointe")
    m.fermer()


THEME = "glace"
JEU = {"m1": "corne", "allure": "lourd", "cone": {"variante": "onde", "effet": "gel"}, "charge": {"variante": "ruee"}}
