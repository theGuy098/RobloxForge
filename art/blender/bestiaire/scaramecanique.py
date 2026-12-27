"""Scaramécanique (fiche 04) : scarabée d'horlogerie large et trapu, élytres vert-de-gris cerclés d'or, grands yeux-lentilles, corne en aiguille d'horloge."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "scaramecanique", "Hexapode", 6, 6600, "elite"
ARTICULATIONS_EN_PLUS = {"Cle": "Corps"}
MATIERES = {
    "cuivre": {"hex": "#B87333", "matiere": "metal"},
    "or": {"hex": "#E3B75F", "matiere": "metal"},
    "sombre": {"hex": "#3B2F2F", "matiere": "metal"},
    "vert": {"hex": "#1F6F6A", "matiere": "metal"},
    "pale": {"hex": "#3F9488", "matiere": "metal"},
    "ivoire": {"hex": "#EDE6D6", "matiere": "os"},
    "braise": {"hex": "#FF7A2F", "matiere": "lueur"},
}

C = V((0, .55, 3.0))                 # centre du dôme des élytres
RX, RY, RZ = 2.35, 2.55, 2.35


def dome(a, b, g=0.0):
    """Point des élytres : a = tour (0 = flanc au sol, pi/2 = crête), b = le long (-1 avant, 1 arrière)."""
    e = math.sqrt(max(0.0, 1 - (b * .93) ** 2)) ** .8
    return V((C.x + math.cos(a) * (RX + g) * e, C.y + b * (RY + g), C.z + math.sin(a) * (RZ + g) * e))


def engrenage(m, c, axe, R, dents, role="or", moyeu="sombre"):
    c, a = V(c), V(axe).normalized()
    revolution(m, role, [(0, 0), (R * .8, 0), (R * .8, .2), (R * .45, .13), (0, .13)], n=10, axe=a, centre=c)
    revolution(m, moyeu, [(R * .27, .13), (0, .3)], n=9, axe=a, centre=c)
    u = a.orthogonal().normalized()
    w = a.cross(u)
    for k in range(dents):
        t = k / dents * math.tau
        d = u * math.cos(t) + w * math.sin(t)
        m.loft([(c + d * R * .72 + a * .1, R * .17, .1), (c + d * R * 1.06 + a * .1, R * .12, .1)], role, n=4, phase=.5, debut="rien", fin="plat", cote=a.cross(d))


def signe(m, p, droite, haut, k, t=.34, role="ivoire"):
    """Signe d'horloger inventé : hampes, chevrons et crochets en relief."""
    p, x, z = V(p), V(droite).normalized() * t, V(haut).normalized() * t
    traits = ([(-.45, .6, -.45, -.6), (.15, .6, .15, -.2), (.15, -.2, .55, -.6)],
              [(-.55, .6, 0, -.55), (0, -.55, .55, .6), (-.3, .05, .3, .05)],
              [(0, .65, 0, -.65), (-.45, .2, 0, .65), (0, -.15, .5, -.15)])[k % 3]
    for a, b, c, d in traits:
        q, r = p + x * a + z * b, p + x * c + z * d
        tube(m, role, [q, r], .07, n=3, cote=x.cross(z), debut="plat", fin="plat")


def modele(m):
    for nom, p in (("Racine", (0, 0, 0)), ("Corps", (0, .4, 2.4)), ("Tete", (0, -1.9, 2.6)), ("Mandibules", (0, -3.0, 1.85)), ("Cle", (0, 2.9, 3.4))):
        m.pivot(nom, p)
    with m.art("Corps"):
        # châssis riveté, ventre en plaques
        L(m, [((0, -1.9, 2.35), 1.35, .9), ((0, -.6, 2.2), 1.9, 1.05), ((0, 1.2, 2.2), 1.95, 1.05), ((0, 2.7, 2.45), 1.15, .75)],
          lambda f: "sombre" if f.h < -.2 else "cuivre", n=14, debut="plat", fin="plat", exposant=.8)
        for y in (-1.0, .2, 1.4, 2.3):
            boite(m, "cuivre", (0, y, 1.18 + (.12 if y > 2 else 0)), (2.2, .85, .22), biseau=0)
        L(m, [((0, -1.55, 3.0), 1.5, .8), ((0, .5, 3.25), 1.7, 1.25), ((0, 2.4, 3.1), 1.1, .7)], "sombre", n=8, debut="plat", fin="plat")
        # élytres en deux demi-cadrans, nés d'une fente sur la crête
        A = [.06, .42, .8, 1.15, 1.47]
        B2 = [-.93, -.45, 0, .45, .93]
        B = [-.93, -.66, -.33, 0, .33, .66, .93]
        with m.miroir():
            for i in range(4):
                for j in range(4):
                    q = [dome(A[i], B2[j]), dome(A[i], B2[j + 1]), dome(A[i + 1], B2[j + 1]), dome(A[i + 1], B2[j])]
                    face(m, "pale" if (i + j) % 3 == 0 else "vert", q, sum(q, V()) / 4 - C)
            for i in range(4):
                for b in (B[0], B[-1]):
                    face(m, "sombre", [dome(A[i], b), dome(A[i + 1], b), C + V((.05, b * RY, 0))], (0, b, 0))
            for j in (0, 6):
                tube(m, "or", [dome(a, B[j], .04) for a in A], .16, n=4, cote=(0, 1, 0))
            for a in (A[0], A[-1]):
                tube(m, "or", [dome(a, b, .04) for b in B2], .16, n=4)
            tube(m, "or", [dome(.8, b, .05) for b in B2], .1, n=4)
            for b in (-.66, 0, .66):
                for a in (.07, 1.46):
                    m.bloc("ivoire", dome(a, b, .2), (.1, .1, .1), n=4, k=1)
            # signes : trois sur le flanc, un près de la crête
            for k, b in enumerate((-.48, -.03, .43)):
                p = dome(.43, b, .08)
                signe(m, p, (0, 1, 0), dome(.66, b) - dome(.2, b), k, .46)
            p = dome(1.12, -.45, .09)
            signe(m, p, (0, 1, 0), dome(1.32, -.45) - dome(.95, -.45), 2, .42)
            # engrenages sur l'élytre et sous son bord
            p = dome(1.1, .35, .05)
            engrenage(m, p, (p - C), .52, 9)
            engrenage(m, (1.9, -1.05, 2.45), (1, -.25, 0), .7, 10)
            engrenage(m, (2.02, .15, 2.15), (1, 0, -.05), .5, 8, "cuivre")
            engrenage(m, (1.95, 1.3, 2.4), (1, .2, 0), .62, 10)
            # cheminées évasées
            base = dome(1.02, .55, -.1)
            h = V((.22, .12, 1)).normalized()
            revolution(m, ["or", "cuivre", "cuivre", "or", "or", "sombre"], [(.42, 0), (.36, .22), (.26, .35), (.26, 1.35), (.42, 1.5), (.37, 1.8), (0, 1.65)], n=8, axe=h, centre=base)
    with m.art("Cle"):
        tube(m, "or", [(0, 2.7, 3.35), (0, 3.55, 3.45)], .2, n=8)
        revolution(m, "cuivre", [(.34, 0), (.34, .22), (0, .22)], n=10, axe=(0, 1, 0), centre=(0, 3.0, 3.38))
        for s in (-1, 1):
            c = V((0, 3.75, 3.48 + s * .52))
            tube(m, "or", [c + V((math.sin(k / 8 * math.tau) * .1, math.sin(k / 8 * math.tau) * .42, math.cos(k / 8 * math.tau) * .42)) for k in range(9)], .16, n=4, cote=(1, 0, 0))
    # ---------------------------------------------------------------- tête : casque de cuivre et lentilles
    with m.art("Tete"):
        L(m, [((0, -1.8, 2.65), 1.15, 1.05), ((0, -2.55, 2.75), 1.45, 1.2), ((0, -3.2, 2.6), 1.2, .98), ((0, -3.55, 2.45), .7, .6)], "cuivre", n=12, debut="plat", fin="rond", exposant=.85)
        tube(m, "or", [(x, -2.2 - (1 - (x / 1.45) ** 2) * .05, 2.75 + math.sqrt(max(0, 1 - (x / 1.46) ** 2)) * 1.2) for x in (-1.42, -1.1, -.6, 0, .6, 1.1, 1.42)], .12, n=6, cote=(0, 1, 0))
        boite(m, "sombre", (0, -3.35, 2.0), (1.5, .75, .42))
        boite(m, "or", (0, -3.6, 3.15), (.45, .35, .7), haut=(0, .45, 1))
        with m.miroir():
            n = V((.34, -1, .05)).normalized()
            c = V((.82, -3.3, 2.7))
            revolution(m, ["cuivre", "or", "or", "sombre"], [(.66, -.2), (.68, .2), (.55, .36), (.46, .26), (0, .26)], n=12, axe=n, centre=c)
            revolution(m, ["sombre", "sombre"], [(.46, .24), (.33, .42), (0, .47)], n=10, axe=n, centre=c)
            m.bloc("braise", c + n * .45 + V((.1, 0, -.12)), (.11, .07, .11), n=5, k=2)
            m.bloc("ivoire", c + n * .46 + V((-.19, -.02, .19)), (.16, .07, .16), n=6, k=2)
            for a in (1.1, 3.6, 5.5):
                m.bloc("sombre", c + n * .25 + V((math.cos(a) * .66, 0, math.sin(a) * .66)), (.08, .08, .08), n=4, k=1)
        # corne : aiguille d'horloge courbée vers l'avant, anneau et fer de lance
        pts = [V((0, -3.35, 3.5)), V((0, -3.95, 4.2)), V((0, -4.0, 5.0)), V((0, -3.6, 5.65))]
        tube(m, "or", pts, [.34, .28, .23, .18], n=5, cote=(1, 0, 0))
        anneau_c = V((0, -3.4, 5.92))
        tube(m, "or", [anneau_c + V((math.cos(k / 10 * math.tau) * .34, 0, math.sin(k / 10 * math.tau) * .34)) for k in range(11)], .12, n=4, cote=(0, 1, 0))
        tube(m, "or", [(0, -3.35, 6.2), (0, -3.25, 6.55)], .13, n=6)
        m.plaque("or", [(0, -3.0, 7.35), (.52, -3.32, 6.45), (.13, -3.27, 6.62), (-.13, -3.27, 6.62), (-.52, -3.32, 6.45)], .2, normale=(0, -1, -.3))
        with m.miroir():
            m.corne("or", [(.2, -3.95, 4.3), (.6, -4.15, 4.45), (.62, -4.1, 4.9)], .13, n=5, cote=(0, 1, 0))
    with m.art("Mandibules"):
        with m.miroir():
            tube(m, "or", [(.55, -3.2, 1.9), (1.05, -3.95, 1.7), (.85, -4.5, 1.65), (.3, -4.7, 1.7)], [.28, .26, .2, .03], n=6, cote=(0, 0, 1))
            for p, d in (((.93, -3.85, 1.7), (-.8, .2, 0)), ((.75, -4.35, 1.66), (-.6, .7, 0))):
                m.corne("ivoire", [V(p), V(p) + V(d).normalized() * .38], .12, n=4, cote=(0, 0, 1))
    # ---------------------------------------------------------------- six pattes articulées
    pattes = (("Av", (1.55, -1.3, 2.05), (2.75, -2.05, 2.3), (3.05, -2.75, .25)),
              ("Mi", (1.75, .35, 2.0), (3.25, .35, 2.35), (3.65, .25, .25)),
              ("Ar", (1.65, 1.9, 2.05), (2.85, 2.65, 2.3), (3.15, 3.3, .25)))
    for nom, h, g, p in pattes:
        h, g, p = V(h), V(g), V(p)
        m.pivot2(nom + "Cuisse", h)
        m.pivot2(nom + "Tarse", g)
        with m.miroir():
            with m.art(nom + "CuisseG"):
                m.bloc("sombre", h, (.42, .42, .42), n=6, k=2)
                L(m, [(h, .26, .26), (h.lerp(g, .3), .38, .38), (h.lerp(g, .8), .3, .3), (g, .24, .24)], "cuivre", n=6, exposant=.7, cote=(0, 0, 1))
                tube(m, "or", [h + V((0, 0, .4)), g + V((0, 0, .3))], .09, n=4, cote=(0, 1, 0))
            with m.art(nom + "TarseG"):
                d = (V((p.x - g.x, p.y - g.y, 0))).normalized()
                axe = d.cross(V((0, 0, 1)))
                revolution(m, ["or"], [(0, -.34), (.4, -.3), (.4, .3), (0, .34)], n=8, axe=axe, centre=g)
                m.bloc("sombre", g, (.2, .2, .2), n=8)
                q = g.lerp(p, .72)
                L(m, [(g, .24, .24), (g.lerp(p, .3), .37, .37), (q, .2, .2)], "cuivre", n=6, exposant=.7, debut="rond", fin="plat")
                m.bloc("or", q, (.27, .27, .2), n=6, k=2, axe=(0, 0, 1))
                L(m, [(q, .18, .18), (p, .26, .26)], "sombre", n=5, debut="rien", fin="rien")
                L(m, [(p, .3, .3), (p + d * .2 + V((0, 0, -.18)), .34, .2), (p + d * .65 + V((0, 0, -.22)), .12, .08)], "sombre", n=6, cote=axe, debut="rond", fin="rond")


THEME = "feu"
COULEURS_EFFET = ((255, 122, 47), (227, 183, 95))
JEU = {"m1": "corne", "allure": "trot", "cone": {"variante": "souffle", "effet": "brulure"}, "charge": {"variante": "ruee"}}
