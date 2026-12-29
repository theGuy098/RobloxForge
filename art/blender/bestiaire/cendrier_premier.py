"""Cendrier Premier (docs/monstres/boss/cendrier_premier.md) : golem de cendre dont le ventre est un four de forge.

Pas de capture : la fiche du boss fait foi (cornes courbes, couronne de scories, flammes de dos, fissures, marteau). Niveau des 38 monstres
de référence (5 000 triangles), volontairement plus léger que les autres scripts du dossier. Le bras droit est plié sur le marteau."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "cendrier_premier", "Massif", 13, 5000, "boss"
ARTICULATIONS_EN_PLUS = {"Marteau": "PoingD"}
MATIERES = {
    "cendre": {"hex": "#9A8F8A", "matiere": "pierre", "force": .8},
    "sombre": {"hex": "#574B4A", "matiere": "pierre"},
    "pale": {"hex": "#D8CFC6", "matiere": "pierre", "force": .55},
    "fer": {"hex": "#4A4750", "matiere": "metal"},
    "bois": {"hex": "#6E4A33", "matiere": "bois"},
    "lave": {"hex": "#FFB13B", "matiere": "lueur"},
    "braise": {"hex": "#FF7E1F", "matiere": "lueur"},
}
VUE = (28, 8)
CENTRE = (0, 0)


def fissure(m, pts, r=.12, vers=(0, 1, 0), role="lave"):
    """Trait de lave posé sur la peau : points projetés le long de `vers`."""
    d = V(vers).normalized()
    suite = []
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        for k in range(2):
            t = sur_peau(m, V(a).lerp(V(b), k / 2) - d * 8, d)
            if t:
                suite.append(t[0] - d * r * .3)
    t = sur_peau(m, V(pts[-1]) - d * 8, d)
    if t:
        suite.append(t[0] - d * r * .3)
    if len(suite) > 1:
        tube(m, role, suite, [r * .5] + [r] * (len(suite) - 2) + [r * .3], n=4)


def flamme(m, role, base, h, r, penche=0.0):
    """Langue de feu : ventrue en bas, pointe qui ondule."""
    x, y, z = base
    tube(m, role, [(x, y, z), (x + penche * .1, y, z + h * .3), (x + penche * .7, y + .1 * h, z + h * .68), (x + penche * .5, y + .16 * h, z + h)],
         [r * .75, r, r * .5, 0], n=5, debut="plat", fin="pointe")


def dalle(m, role, c, t, haut=(0, 0, 1), avant=(0, -1, 0)):
    """Petit bloc à quatre pans, chanfreiné aux deux bouts : doigts et orteils (28 triangles au lieu de 60)."""
    c, h, (w, p, z) = V(c), V(haut).normalized(), (q / 2 for q in t)
    x = h.cross(V(avant)).normalized()
    k, e = math.sqrt(2), .3 * min(w, p, z)
    L(m, [(c + h * d, (w - r) * k, (p - r) * k) for d, r in ((-z, e), (-z + e, 0), (z - e, 0), (z, e))], role, n=4, phase=.5,
      debut="plat", fin="plat", cote=x, haut=avant)


def bras(m, s, E, C, P):
    """Bras de pierre de l'épaule E au coude C et au poignet P ; s = côté (+1 gauche du monstre)."""
    c = "G" if s > 0 else "D"
    E, C, P = V(E), V(C), V(P)
    with m.art("Epaule" + c):
        L(m, [(E, 1.05, 1.05), (E.lerp(C, .55), .95, .95), (C, .78, .78)], "sombre", n=6, debut="plat", fin="plat", bruit=.04)
        # épaulière en deux dalles empilées
        boite(m, "cendre", E + V((s * .55, 0, .35)), (2.9, 3.0, 1.7), haut=(s * .34, 0, 1), biseau=.2)
        boite(m, "pale", E + V((s * .95, 0, 1.25)), (2.2, 2.3, .75), haut=(s * .34, 0, 1), biseau=.22)
        fissure(m, [E + V((s * -.2, 0, .95)), E + V((s * .5, 0, .3)), E + V((s * 1.2, 0, .45))], .12)
    a = (P - C).normalized()
    with m.art("Coude" + c):
        m.bloc("braise", C + a * .1, (.92, .92, .5) if s > 0 else (.92, .5, .92), n=6, k=1, axe=a)
        L(m, [(C + a * .25, .85, .85), (C.lerp(P, .5), 1.32, 1.3), (P - a * .15, 1.15, 1.12)], "cendre", n=6, debut="plat", fin="plat", bruit=.05)
        # bracelet de pierre pâle au poignet
        L(m, [(P - a * .75, 1.36, 1.34), (P - a * .15, 1.3, 1.28)], "pale", n=6, debut="plat", fin="plat")


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 4.0)), ("Poitrine", (0, 0, 4.9)), ("Tete", (0, -1.0, 9.0)),
                 ("EpauleG", (3.5, 0, 8.7)), ("CoudeG", (4.75, 0, 6.3)), ("PoingG", (5.15, -.5, 3.7)),
                 ("EpauleD", (-3.5, 0, 8.7)), ("CoudeD", (-4.75, .2, 6.4)), ("PoingD", (-5.0, -2.1, 5.6)), ("Marteau", (-5.0, -3.1, 5.5))):
        m.pivot(n, p)
    for n, p in (("Hanche", (1.45, 0, 3.8)), ("Genou", (1.85, -.05, 2.3)), ("Pied", (1.95, .1, .85))):
        m.pivot2(n, p)

    with m.art("Poitrine"):
        # torse en trapèze, plus large que haut
        L(m, [((0, 0, 4.7), 1.75, 1.35), ((0, 0, 6.0), 2.35, 1.75), ((0, 0, 7.8), 3.2, 1.95), ((0, .1, 9.1), 3.1, 1.85), ((0, .2, 9.8), 2.0, 1.3)],
          "sombre", n=8, phase=.5, exposant=.7, debut="plat", fin="plat")
        with m.miroir():
            boite(m, "cendre", (1.5, -1.6, 8.45), (2.6, 1.2, 1.5), haut=(-.12, .2, 1), avant=(.22, -1, 0), biseau=.2)      # pectoraux
            boite(m, "cendre", (2.35, -.75, 6.6), (1.0, 2.2, 1.7), haut=(.35, 0, 1), biseau=.2)                            # flancs
            boite(m, "cendre", (1.35, 1.5, 7.9), (2.3, 1.2, 2.2), haut=(-.1, -.15, 1), biseau=.2)                          # dos
        dalle(m, "cendre", (0, 1.65, 6.0), (2.2, .9, 1.7), haut=(0, .15, 1), avant=(0, 1, 0))
        # le four : bouche en arche, feu au fond, barreaux de fer
        ARC = [(1.2, 5.25), (1.32, 6.2), (.95, 7.05), (0, 7.4), (-.95, 7.05), (-1.32, 6.2), (-1.2, 5.25)]
        m.plaque("braise", [(x, -1.86, z) for x, z in ARC], .3, normale=(0, -1, 0))
        m.plaque("lave", [(x * .62, -2.03, 5.25 + (z - 5.25) * .55) for x, z in ARC], .1, normale=(0, -1, 0))
        for (x0, z0), (x1, z1) in zip(ARC, ARC[1:]):
            c, d = V(((x0 + x1) / 2 * 1.16, -1.95, 6.1 + ((z0 + z1) / 2 - 6.1) * 1.16)), V((x1 - x0, 0, z1 - z0))
            boite(m, "pale", c, (.52, .95, d.length * 1.12), haut=d, biseau=.16)
        boite(m, "fer", (0, -2.1, 5.1), (3.3, 1.3, .5), biseau=.2)
        for x in (-.65, 0, .65):
            tube(m, "fer", [(x, -2.28, 5.2), (x, -2.28, 7.1 - abs(x) * .5)], .11, n=4, debut="rien", fin="rien")
        # fissures qui partent du four
        with m.miroir():
            fissure(m, [(.95, 0, 7.55), (1.5, 0, 8.2), (1.35, 0, 8.7), (2.1, 0, 9.0)], .13)
            fissure(m, [(.4, 0, 8.6), (1.2, 0, 7.9), (1.9, 0, 7.3)], .13, (0, -1, 0))
        # foyer du dos : lit de charbon et flammes
        L(m, [((0, 1.0, 9.0), 1.9, 1.2), ((0, 1.25, 9.9), 1.6, 1.0)], "fer", n=7, debut="plat", fin="plat", bruit=.05)
        m.bloc("braise", (0, 1.25, 9.9), (1.3, .75, .3), n=7, k=1, axe=(0, 0, 1))
        for x, y, h, r, p, c in ((0, 1.5, 3.0, .85, .35, "braise"), (1.05, 1.35, 2.2, .62, .5, "lave"), (-1.05, 1.35, 2.5, .66, -.45, "lave"),
                                 (.45, .75, 1.3, .4, .1, "lave"), (-.5, .8, 1.15, .38, -.15, "braise")):
            flamme(m, c, (x, y, 9.85), h, r, p)

    with m.art("Tete"):
        # crâne trapu, avancé, sans cou
        L(m, [((0, -.7, 9.35), 1.15, .95), ((0, -1.7, 9.45), 1.3, 1.1), ((0, -2.35, 9.4), 1.05, .95)], "cendre", n=8, phase=.5, exposant=.7,
          debut="plat", fin="plat")
        with m.miroir():
            boite(m, "sombre", (.55, -2.42, 9.42), (.98, .2, .52), haut=(-.32, 0, 1), biseau=.1)                           # orbite
            m.plaque("lave", [(.2, -2.55, 9.26), (.62, -2.55, 9.24), (.98, -2.55, 9.58), (.24, -2.55, 9.42)], .1, normale=(0, -1, 0))
            boite(m, "pale", (.62, -2.5, 9.82), (1.4, .75, .42), haut=(-.42, .1, 1), biseau=.22)                            # sourcil en V
            boite(m, "cendre", (1.05, -2.1, 8.85), (.55, .9, .8), haut=(-.15, 0, 1), biseau=.2)                             # joue
            # barbe de dalles de pierre, moustache relevée
            boite(m, "pale", (.52, -2.62, 8.82), (.98, .45, .36), haut=(.3, .1, 1), biseau=.22)
            L(m, [((.42, -2.4, 8.7), .34, .3), ((.44, -2.6, 8.15), .3, .24), ((.34, -2.62, 7.65), .1, .1)], "pale", n=5, debut="plat", fin="plat")
            L(m, [((1.0, -2.15, 8.6), .32, .3), ((1.05, -2.35, 8.05), .25, .22), ((.95, -2.4, 7.65), .08, .08)], "pale", n=5, debut="plat", fin="plat")
            # grande corne courbe, bague de lave à la base
            L(m, [((.95, -1.3, 9.75), .72, .72), ((1.85, -1.3, 9.95), .68, .68), ((2.65, -1.35, 10.6), .56, .56), ((2.95, -1.5, 11.5), .42, .42),
                  ((2.7, -1.75, 12.3), .25, .25), ((2.2, -2.0, 12.9), 0, 0)], "pale", n=6, debut="plat", fin="pointe", cote=(0, 1, 0))
            L(m, [((1.72, -1.3, 9.92), .76, .76), ((1.95, -1.3, 10.0), .74, .74)], "braise", n=6, debut="plat", fin="plat", cote=(0, 1, 0))
        boite(m, "cendre", (0, -2.6, 9.2), (.42, .5, .62), haut=(0, .3, 1), biseau=.2)                                      # nez
        L(m, [((0, -2.45, 8.6), .36, .32), ((0, -2.75, 7.95), .34, .26), ((0, -2.75, 7.4), .1, .1)], "pale", n=5, debut="plat", fin="plat")
        # couronne de scories : bandeau de fer, pointes inégales, gouttes d'or fondu
        L(m, [((0, -1.55, 10.2), 1.12, 1.02), ((0, -1.55, 10.62), 1.2, 1.1)], "fer", n=8, phase=.5, debut="plat", fin="plat", cote=(1, 0, 0), haut=(0, 1, 0))
        for k, h in enumerate((1.25, .75, 1.0, .7, .9, .7, 1.0, .75)):
            a = k / 8 * math.tau
            x, y = 1.02 * math.sin(a), -1.55 - .94 * math.cos(a)
            L(m, [((x, y, 10.5), .32, .2), ((x * 1.12, -1.55 + (y + 1.55) * 1.12, 10.6 + h * .55), .26, .18), ((x * 1.2, -1.55 + (y + 1.55) * 1.2, 10.6 + h), 0, 0)],
              "fer" if k % 2 else "pale", n=4, debut="rien", fin="pointe", cote=(math.cos(a), math.sin(a), 0))
        m.bloc("lave", (0, -2.68, 10.42), (.24, .14, .3), n=4, k=1)

    with m.art("Bassin"):
        L(m, [((0, 0, 3.3), 1.45, 1.1), ((0, 0, 4.1), 1.95, 1.4), ((0, 0, 4.8), 1.7, 1.25)], "sombre", n=8, phase=.5, exposant=.75, debut="plat", fin="plat")
        # enclume en boucle de ceinture
        boite(m, "fer", (0, -1.45, 4.42), (2.3, .7, .42), biseau=.15)
        boite(m, "fer", (0, -1.4, 3.95), (.9, .6, .6), biseau=.12)
        boite(m, "fer", (0, -1.4, 3.5), (1.5, .65, .36), biseau=.15)
        with m.miroir():
            boite(m, "cendre", (1.55, -.75, 3.95), (1.15, 1.1, 1.0), haut=(.2, 0, 1), avant=(.45, -1, 0), biseau=.2)

    # bras gauche qui pend, poing fermé
    bras(m, 1, (3.5, 0, 8.7), (4.75, 0, 6.3), (5.15, -.5, 3.7))
    with m.art("CoudeG"):
        fissure(m, [(4.6, 0, 6.0), (5.1, 0, 5.4), (4.8, 0, 4.75)], .13)
    with m.art("PoingG"):
        boite(m, "sombre", (5.2, -.5, 2.95), (2.15, 1.9, 1.9), biseau=.2)
        L(m, [((5.0, -.3, 4.4), .95, .95), ((5.18, -.5, 3.5), .95, .95)], "sombre", n=6, debut="plat", fin="plat")
        for k in range(3):
            x = 5.2 + (k - 1) * .72
            dalle(m, "cendre", (x, -1.45, 2.75), (.66, .75, .95))
            dalle(m, "cendre", (x, -1.2, 1.98), (.62, 1.05, .7))
        boite(m, "pale", (4.0, -1.0, 2.7), (.62, 1.2, .8), haut=(.25, 0, 1), biseau=.2)
        fissure(m, [(4.4, 0, 3.75), (5.2, 0, 3.4), (6.0, 0, 3.7)], .1)

    # bras droit plié, qui tient le marteau dressé
    C, P = V((-4.75, .2, 6.4)), V((-5.0, -2.1, 5.6))
    bras(m, -1, (-3.5, 0, 8.7), C, P)
    a, h = V((0, -1, -.12)).normalized(), V((-.1, -.12, 1)).normalized()
    H = P + a * 1.0                                                        # le manche traverse le poing ici
    with m.art("PoingD"):
        boite(m, "sombre", P + a * .4, (1.8, 1.3, 2.1), haut=h, avant=a, biseau=.2)
        for k in range(3):
            dalle(m, "cendre", H + a * .42 + h * (k - 1) * .7, (1.75, .75, .64), haut=h, avant=a)
        boite(m, "pale", H + V((.95, .1, .75)), (.6, 1.3, .7), haut=h, avant=a, biseau=.2)
    with m.art("Marteau"):
        tube(m, "bois", [H - h * 2.5, H + h * 4.4], .3, n=6, debut="plat", fin="plat")
        L(m, [(H - h * 2.9, .3, .3), (H - h * 2.6, .5, .5), (H - h * 2.2, .42, .42)], "fer", n=6, debut="plat", fin="plat")
        T = H + h * 5.0                                                     # tête : bloc de fer fendu de lave, deux masses pâles
        boite(m, "fer", T, (2.1, 3.0, 2.1), haut=h, biseau=.14)
        for s in (-1, 1):
            boite(m, "braise", T + V((0, s * 1.5, 0)), (1.85, .34, 1.85), haut=h, biseau=.08)
            boite(m, "cendre", T + V((0, s * 2.1, 0)), (2.5, .95, 2.5), haut=h, biseau=.18)
        boite(m, "pale", T, (2.35, .75, 2.35), haut=h, biseau=.12)
        for s in (-1, 1):                                                   # losange de première chauffe, des deux côtés
            q = T + V((s * 1.2, 0, 0))
            m.plaque("lave", [q + h * .7, q + V((0, .3, 0)), q - h * .7, q - V((0, .3, 0))], .14, normale=(s, 0, 0))

    with m.miroir():
        with m.art("HancheG"):
            L(m, [((1.45, 0, 3.95), .95, 1.0), ((1.75, 0, 3.0), 1.02, 1.08), ((1.85, -.05, 2.2), .8, .85)], "sombre", n=6, debut="plat", fin="plat", bruit=.04)
            boite(m, "cendre", (1.95, -.75, 3.2), (1.5, .75, 1.3), haut=(-.15, .12, 1), biseau=.2)
        with m.art("GenouG"):
            L(m, [((1.85, -.05, 2.35), .85, .9), ((1.95, 0, 1.5), 1.15, 1.2), ((1.95, .1, .7), 1.0, 1.05)], "cendre", n=6, debut="plat", fin="plat", bruit=.05)
            boite(m, "pale", (1.88, -1.0, 2.15), (1.2, .6, 1.0), haut=(0, -.15, 1), biseau=.24)
            fissure(m, [(1.6, 0, 1.6), (2.05, 0, 1.3), (1.85, 0, .95)], .1)
        with m.art("PiedG"):
            boite(m, "sombre", (2.0, -.05, .45), (2.3, 2.4, .9), biseau=.2)
            for k in (-1, 0, 1):
                dalle(m, "cendre", (2.0 + k * .74, -1.4, .33), (.68, .95, .66))


THEME = "feu"
COULEURS_EFFET = ((255, 177, 59), (154, 143, 138))
JEU = {"m1": "lame", "allure": "lourd", "cone": {"variante": "onde", "effet": "repousse"}, "charge": {"variante": "plongeon", "effet": "repousse"}}
