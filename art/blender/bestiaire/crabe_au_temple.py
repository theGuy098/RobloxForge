"""Léviacrabe atlante (fiche 121) : crabe colosse portant un temple à quatre colonnes et dôme, gemme flottante, pince droite démesurée."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "crabe_au_temple", "Crustace", 7.5, 7600, "legendaire"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "abysse": {"hex": "#1F4E5F", "matiere": "ecaille"},
    "mer": {"hex": "#3C8C8A", "matiere": "ecaille"},
    "marbre": {"hex": "#D7E4C0", "matiere": "pierre"},
    "marbre_o": {"hex": "#A9BFA0", "matiere": "pierre"},
    "corail": {"hex": "#C77B4A", "matiere": "peau"},
    "or": {"hex": "#E5C158", "matiere": "metal"},
    "gemme": {"hex": "#5FFFF0", "matiere": "lueur"},
    "sombre": {"hex": "#0E2430", "matiere": "cuir"},
    "ivoire": {"hex": "#F4F0DC", "matiere": "os"},
}


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .3, 2.6))
    m.pivot("Tete", (0, -1.4, 2.8))
    with m.art("Corps"):
        L(m, [((0, 0, 1.75), 1.3, 1.1), ((0, 0, 2.2), 2.2, 1.55), ((0, 0, 2.75), 2.65, 1.95), ((0, 0, 3.3), 2.45, 1.85), ((0, 0, 3.85), 1.9, 1.45), ((0, .1, 4.15), 1.0, .8)],
          lambda f: "abysse", n=14, cote=(1, 0, 0), haut=(0, 1, 0), debut="plat", fin="plat")
        # liseré et créneaux du bord de carapace
        for k in range(22):
            a = k / 22 * math.tau
            x, y = math.cos(a) * 2.6, math.sin(a) * 1.95
            m.corne("mer", [(x * .96, y * .96, 2.9), (x * 1.16, y * 1.16, 3.05), (x * 1.22, y * 1.22, 3.5)], .28, n=5)
        tube(m, "mer", [(math.cos(k / 24 * math.tau) * 2.66, math.sin(k / 24 * math.tau) * 1.97, 2.75) for k in range(25)], .17, n=5)
        for x, y, z in ((1.3, -1.1, 3.75), (-1.4, -.9, 3.75), (1.6, .8, 3.65), (-1.7, .7, 3.6), (0, 1.6, 3.6)):
            m.bloc("mer", (x, y, z), (.42, .4, .26), n=7)
        # temple : parvis, marches, quatre colonnes, architrave, dôme
        for h, w in ((4.18, 3.3), (4.42, 2.95)):
            boite(m, "marbre_o" if h < 4.3 else "marbre", (0, .3, h), (w, w * .9, .26))
        for x in (-1.1, 1.1):
            for y in (-.65, 1.25):
                revolution(m, ["or", "marbre", "or"], [(.34, 0), (.34, .16), (.24, .18), (.21, 1.35), (.34, 1.37), (.34, 1.55)], n=8, centre=(x, y, 4.5))
        boite(m, "marbre", (0, .3, 6.14), (2.9, 2.55, .3))
        boite(m, "or", (0, .3, 6.34), (2.62, 2.3, .12))
        revolution(m, ["or", "marbre", "marbre", "marbre_o", "or"], [(1.25, 0), (1.22, .14), (1.02, .45), (.68, .7), (.25, .84), (0, .86)], n=12, centre=(0, .3, 6.38))
        for k in range(6):
            a = k / 6 * math.tau
            tube(m, "or", [(math.cos(a) * r, .3 + math.sin(a) * r, 6.38 + h) for r, h in ((1.24, .14), (1.04, .46), (.69, .72), (.2, .88))], .06, n=4)
        # fronton
        m.plaque("marbre", [(-1.2, -1.02, 6.3), (1.2, -1.02, 6.3), (0, -1.02, 6.95)], .16)
        m.bloc("gemme", (0, -1.14, 6.55), (.17, .08, .17), n=6)
        # autel et socle de la gemme
        revolution(m, ["marbre_o", "or"], [(.5, 0), (.34, .6), (.42, .75), (0, .76)], n=8, centre=(0, .3, 4.55))
        # la gemme au sommet et sa lueur dans le temple
        revolution(m, "gemme", [(0, 0), (.45, .45), (0, 1.15)], n=6, centre=(0, .3, 7.3))
        revolution(m, "gemme", [(0, 0), (.32, .35), (0, .8)], n=6, centre=(0, .3, 5.35))
        # bouquets de coraux (arrière et flancs)
        for i, (x, y, z) in enumerate(((1.75, .9, 3.7), (-1.75, .9, 3.7), (.8, 1.75, 3.7), (-.8, 1.75, 3.7), (0, 1.9, 3.3),
                                       (2.1, -.2, 3.6), (-2.1, -.2, 3.6), (1.35, 1.7, 4.3), (-1.3, 1.65, 4.3))):
            role = "gemme" if i == 4 else "corail"
            b = V((x, y, z))
            ext = V((x * .12, y * .12, 0))
            tube(m, role, [b - V((0, 0, .3)), b + V((0, 0, .35)) + ext, b + V((0, 0, .9)) + ext * 1.4], [.17, .13, .08], n=5)
            for dx, dz in ((.35, .7), (-.32, .55)):
                tube(m, role, [b + V((0, 0, .25)) + ext, b + V((dx, 0, dz)) + ext * 1.6], [.11, .07], n=5)
    with m.art("Tete"):
        # plastron du visage : sourcils de pierre, grande bouche grave, crocs
        L(m, courbe([((0, -1.45, 2.8), 1.35, .9), ((0, -1.95, 2.75), 1.25, .82), ((0, -2.3, 2.65), .9, .58)], k=2), lambda f: "mer" if f.h > -.2 else "marbre_o", n=12, fin="plat")
        L(m, [((-.88, -2.3, 2.45), .1, .1), ((-.45, -2.38, 2.7), .1, .22), ((0, -2.4, 2.76), .1, .26), ((.45, -2.38, 2.7), .1, .22), ((.88, -2.3, 2.45), .1, .1)],
          "sombre", n=6, cote=(0, 1, 0), haut=(0, 0, 1), debut="plat", fin="plat")
        tube(m, "corail", [(-.95, -2.36, 2.42), (-.5, -2.48, 2.93), (0, -2.52, 3.04), (.5, -2.48, 2.93), (.95, -2.36, 2.42)], .11)
        tube(m, "corail", [(-.95, -2.36, 2.42), (-.45, -2.5, 2.42), (0, -2.54, 2.44), (.45, -2.5, 2.42), (.95, -2.36, 2.42)], .11)
        for x, l in ((-.55, .34), (-.2, .2), (.2, .2), (.55, .34)):
            m.corne("ivoire", [(x, -2.46, 2.46), (x, -2.55, 2.46 + l)], .11, n=4)
        for x in (-.35, 0, .35):
            m.corne("ivoire", [(x, -2.48, 2.98), (x, -2.55, 2.76)], .09, n=4)
        with m.miroir():
            # barbillons et yeux sur pédoncules, avec lourde paupière
            for x in (.3, .75):
                tube(m, "corail", [(x, -2.15, 2.15), (x * 1.15, -2.45, 1.8), (x * 1.1, -2.4, 1.45)], [.14, .1, .04], n=5)
            tube(m, "mer", [(.72, -1.75, 3.25), (.82, -2.05, 3.9), (.86, -2.15, 4.3)], [.28, .2, .24], n=7)
            m.bloc("marbre", (.88, -2.22, 4.5), (.45, .4, .48), n=10, k=5)
            m.bloc("gemme", (.86, -2.56, 4.46), (.25, .1, .27), n=8)
            m.bloc("sombre", (.84, -2.66, 4.45), (.12, .06, .17), n=6)
            m.bloc("ivoire", (.93, -2.72, 4.56), (.06, .03, .06), n=5)
            tube(m, "abysse", [(.38, -2.45, 4.68), (.85, -2.66, 4.86), (1.34, -2.35, 5.08)], [.14, .2, .08], n=6)

    def pince(lettre, epaule, coude, base, axe, haut, k):
        s = 1 if lettre == "G" else -1
        epaule, coude, base = V(epaule), V(coude), V(base)
        m.pivot("PinceBras" + lettre, epaule)
        m.pivot("PinceMain" + lettre, base)
        with m.art("PinceBras" + lettre):
            L(m, [(epaule, .4, .4), (epaule.lerp(coude, .5), .5, .5), (coude, .36, .36)], "abysse", n=8)
            m.bloc("corail", coude, (.45 * k ** .5, .45 * k ** .5, .45 * k ** .5), n=8)
            L(m, [(coude, .34, .34), (coude.lerp(base, .55), .5, .5), (base, .36, .36)], "abysse", n=8)
            tube(m, "or", [coude.lerp(base, .45), coude.lerp(base, .65)], .56, n=8, debut="plat", fin="plat")
        a, h = V(axe).normalized(), V(haut).normalized()
        h = (h - a * h.dot(a)).normalized()
        lat = a.cross(h).normalized()
        with m.art("PinceMain" + lettre):
            def P(u, v):
                return base + a * u * k + h * v * k
            L(m, [(P(-.1, 0), .28 * k, .3 * k), (P(.35, 0), .5 * k, .7 * k), (P(.95, .05), .48 * k, .68 * k)], "corail", n=9, cote=lat, haut=h)
            for u, rl, rh in ((.1, .47, .62), (.9, .52, .72)):
                L(m, [(P(u, .02), rl * k, rh * k), (P(u + .17, .02), rl * k, rh * k)], "or", n=9, cote=lat, haut=h, debut="plat", fin="plat")
            L(m, [(P(.9, .36), .36 * k, .34 * k), (P(1.55, .58), .3 * k, .32 * k), (P(2.15, .34), .14 * k, .15 * k), (P(2.4, .02), 0, 0)], "corail", n=8, cote=lat, haut=h, fin="pointe")
            L(m, [(P(.9, -.36), .3 * k, .28 * k), (P(1.55, -.56), .23 * k, .22 * k), (P(2.15, -.24), 0, 0)], "abysse", n=8, cote=lat, haut=h, fin="pointe")
            for u, v, dv in ((1.2, .3, -1), (1.55, .3, -1), (1.88, .22, -1), (1.2, -.37, 1), (1.55, -.38, 1), (1.85, -.3, 1)):
                m.corne("ivoire", [P(u, v), P(u + .06, v + dv * .26)], .12 * k, n=4)
            for u, v in ((.45, .68), (.75, .74), (1.4, .85)):
                m.corne("or", [P(u, v - .08), P(u - .1, v + .28)], .13 * k, n=5)

    pince("D", (-2.0, -1.0, 2.5), (-3.3, -1.2, 2.2), (-3.55, -2.0, 2.75), (.18, -1, .14), (0, 0, 1), 1.6)
    pince("G", (2.0, -1.0, 2.4), (2.9, -1.4, 1.9), (2.9, -2.1, 2.0), (-.15, -1, .05), (0, 0, 1), .75)
    # quatre paires de pattes (la quatrième suit la troisième)
    pattes = (((1.9, -.55, 2.1), (3.1, -.95, 2.6), (3.55, -1.25, 0)), ((2.1, .15, 2.1), (3.45, .2, 2.7), (4.0, .25, 0)),
              ((1.9, .9, 2.1), (3.0, 1.35, 2.55), (3.45, 1.85, 0)), ((1.3, 1.4, 2.0), (2.0, 2.3, 2.3), (2.2, 2.95, 0)))
    for i, (h, g, p) in enumerate(pattes):
        n = min(i + 1, 3)
        h, g, p = V(h), V(g), V(p)
        if i < 3:
            m.pivot2(f"P{n}Cuisse", h)
            m.pivot2(f"P{n}Tarse", g)
        with m.miroir():
            with m.art(f"P{n}CuisseG"):
                L(m, [(h, .36, .36), (h.lerp(g, .55), .4, .4), (g, .29, .29)], "mer", n=7)
                m.bloc("corail", g, (.34, .34, .34), n=7)
            with m.art(f"P{n}TarseG"):
                c = g.lerp(p, .55)
                L(m, [(g, .27, .27), (g.lerp(c, .5), .33, .33), (c, .2, .2)], "mer", n=7)
                m.corne("abysse", [c.lerp(p, -.12), c.lerp(p, .45) + V((.1, 0, 0)), p], .26, n=6)
                tube(m, "or", [g.lerp(c, .82), c.lerp(g, -.05)], .27, n=7, debut="plat", fin="plat")


THEME = "eau"
JEU = {"m1": "pince", "allure": "lourd", "cone": {"variante": "jet", "effet": "repousse"}, "charge": {"variante": "ruee", "effet": "etourdit"}}
