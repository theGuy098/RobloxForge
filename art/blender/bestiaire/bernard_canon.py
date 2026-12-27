"""Bernard canon (fiche 54) : bernard-l'ermite logé sous un canon à roues, pinces asymétriques, mèche allumée."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "bernard_canon", "Crustace", 5, 5400, "rare"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "corail": {"hex": "#D9603B", "matiere": "peau"},
    "clair": {"hex": "#F2A26B", "matiere": "peau"},
    "fonte": {"hex": "#4A505A", "matiere": "metal"},
    "noir": {"hex": "#17181C", "matiere": "cuir"},
    "bois": {"hex": "#8A5A34", "matiere": "bois"},
    "bois_fonce": {"hex": "#5E3C22", "matiere": "bois"},
    "or": {"hex": "#E8C558", "matiere": "metal"},
    "creme": {"hex": "#EFE6D2", "matiere": "os"},
    "corde": {"hex": "#C9AE7C", "matiere": "tissu"},
    "feu": {"hex": "#FFB52E", "matiere": "lueur"},
    "flamme": {"hex": "#FFF2A0", "matiere": "lueur"},
}


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, .6, 1.8))
    m.pivot("Tete", (0, -.9, 1.7))
    # canon : culasse arrière, bouche évasée vers l'avant, un peu relevée
    with m.art("Corps"):
        c = V((0, 2.5, 3.55))
        axe = V((0, -1, .2)).normalized()
        revolution(m, "fonte", [(0, -.3), (.6, -.2), (1.05, .1), (1.2, .5), (1.12, 2.6), (1.02, 3.9), (1.25, 4.1), (1.25, 4.55), (.72, 4.6)], n=12, axe=axe, centre=c)
        revolution(m, "noir", [(.74, 4.6), (.68, 4.1), (0, 4.05)], n=12, axe=axe, centre=c)
        for h, r in ((.5, 1.27), (1.7, 1.22), (2.9, 1.14), (3.85, 1.1)):
            revolution(m, "or", [(r - .12, h - .14), (r, h - .1), (r, h + .1), (r - .12, h + .14)], n=12, axe=axe, centre=c)
        L(m, [(c - axe * .2, .32, .32), (c - axe * .5, .2, .2), (c - axe * .75, .36, .36), (c - axe * 1.0, 0, 0)], "fonte", n=7)
        # mèche allumée et étincelle
        tube(m, "fonte", [(0, 2.0, 4.6), (0, 2.0, 4.95)], .2, n=6, debut="plat", fin="plat")
        tube(m, "corde", [(0, 2.0, 4.9), (.02, 2.15, 5.25), (.1, 2.45, 5.4), (.12, 2.65, 5.37)], .07)
        e = V((.12, 2.75, 5.4))
        m.bloc("flamme", e, (.18, .18, .18), n=6)
        for d in ((1, 0, .2), (-1, 0, .3), (0, 0, 1), (0, 1, .1), (.7, 0, -.7), (-.6, .2, -.6), (.6, -.3, .7), (-.6, .3, .7)):
            m.corne("feu", [e, e + V(d).normalized() * .48], .09, n=4)
    # affût de bois : deux flasques en escalier, essieu, traverses, roues
    with m.art("Corps"):
        with m.miroir():
            for p, t in (((1.18, .35, 2.4), (.3, 1.1, 1.5)), ((1.18, 1.35, 2.05), (.3, 1.2, 1.35)), ((1.18, 2.35, 1.4), (.3, 1.1, .6)), ((1.18, 1.3, 1.25), (.36, 3.0, .4))):
                boite(m, "bois", p, t)
            for y, z in ((.0, 3.0), (.7, 3.0), (1.6, 2.55), (2.6, 1.55)):
                m.bloc("fonte", (1.36, y, z), (.1, .1, .1), n=5)
            # roue : bandage de fer, jante, huit rayons, moyeu doré
            ctr = V((1.75, .9, 1.25))
            for role, r, ep, ray in (("fonte", 1.2, .17, .11), ("bois", 1.03, .15, .14)):
                pts = [ctr + V((0, math.cos(k / 18 * math.tau), math.sin(k / 18 * math.tau))) * r for k in range(19)]
                tube(m, role, pts, ray, n=5)
            for k in range(8):
                a = k / 8 * math.tau
                tube(m, "bois_fonce", [ctr, ctr + V((0, math.cos(a), math.sin(a))) * 1.02], .11)
            tube(m, "bois", [ctr - V((.2, 0, 0)), ctr + V((.22, 0, 0))], .34, n=7, debut="plat", fin="plat")
            tube(m, "or", [ctr + V((.2, 0, 0)), ctr + V((.36, 0, 0))], .17, n=6, debut="plat", fin="rond")
        tube(m, "bois_fonce", [(-1.8, .9, 1.25), (1.8, .9, 1.25)], .2, n=6)
        boite(m, "bois_fonce", (0, 1.9, 1.3), (2.3, 1.8, .3))
        boite(m, "bois", (0, 2.95, 1.05), (2.4, .9, .24))
        for p in ((-.62, 2.98, 1.55), (.1, 3.05, 1.55), (-.25, 2.98, 2.15)):   # boulets arrimés
            m.bloc("fonte", p, (.43, .43, .43), n=7)
        tube(m, "corde", [(-1.15, 2.7, 1.2), (-.75, 3.35, 1.8), (-.25, 3.4, 2.4), (.3, 3.4, 1.75), (1.15, 2.7, 1.2)], .07)
    # corps du crustacé sous le canon
    with m.art("Corps"):
        L(m, courbe([((0, 1.6, 1.4), .4, .4), ((0, .7, 1.6), .95, .7), ((0, -.3, 1.7), 1.05, .72), ((0, -.9, 1.7), .7, .5)], k=2), "corail", n=9)
    with m.art("Tete"):
        L(m, courbe([((0, -.75, 1.75), .75, .6), ((0, -1.35, 1.85), 1.0, .68, .55), ((0, -1.85, 1.7), .82, .52, .42), ((0, -2.2, 1.55), .35, .25)], k=2),
          lambda f: "clair" if f.h < -.15 else "corail", n=10)
        for x in (-.5, -.17, .17, .5):
            m.corne("corail", [(x, -1.35, 2.45 - abs(x) * .25), (x * 1.15, -1.25, 2.75 - abs(x) * .3)], .13)
        tube(m, "noir", [(-.42, -2.17, 1.42), (-.14, -2.27, 1.52), (.14, -2.27, 1.52), (.42, -2.17, 1.42)], .045)
        with m.miroir():
            tube(m, "clair", [(.35, -1.7, 2.2), (.48, -2.3, 2.6), (.52, -2.55, 2.85)], [.16, .12, .14], n=6)
            m.bloc("creme", (.55, -2.65, 2.98), (.36, .32, .36), n=9)
            m.bloc("noir", (.55, -2.95, 2.96), (.15, .09, .18), n=6)
            m.bloc("flamme", (.61, -3.04, 3.04), (.05, .03, .05), n=5)
            tube(m, "corail", [(.22, -2.85, 3.38), (.6, -2.85, 3.38), (.92, -2.6, 3.12)], [.08, .12, .06])
            for b, d in (((.2, -2.15, 1.45), (0, -.35, -1)), ((.5, -2.0, 1.4), (.1, -.3, -1))):
                m.corne("clair", [b, V(b) + V(d).normalized() * .35], .1)
    # pinces : la gauche dressée et grosse, la droite basse
    def pince(c, coude, base, axe, haut, k):
        lettre, x = c
        s = 1 if x > 0 else -1
        epaule = V((s * .8, -1.0, 1.55))
        coude, base = V(coude), V(base)
        m.pivot("PinceBras" + lettre, epaule)
        m.pivot("PinceMain" + lettre, base)
        with m.art("PinceBras" + lettre):
            L(m, [(epaule, .28, .28), (epaule.lerp(coude, .5), .34, .34), (coude, .24, .24)], "corail", n=6)
            m.bloc("clair", coude, (.3, .3, .3), n=6)
            L(m, [(coude, .22, .22), (coude.lerp(base, .55), .36, .36), (base, .24, .24)], "corail", n=6)
        a, h = V(axe).normalized(), V(haut).normalized()
        h = (h - a * h.dot(a)).normalized()
        lat = a.cross(h).normalized()
        with m.art("PinceMain" + lettre):
            def P(u, v):
                return base + a * u * k + h * v * k
            L(m, [(P(0, 0), .22 * k, .24 * k), (P(.4, 0), .4 * k, .55 * k), (P(.85, .05), .36 * k, .5 * k)], "corail", n=7, cote=lat, haut=h)
            L(m, [(P(.8, .28), .28 * k, .28 * k), (P(1.35, .42), .22 * k, .25 * k), (P(1.8, .2), .07 * k, .08 * k), (P(1.95, .0), 0, 0)], "corail", n=6, cote=lat, haut=h, fin="pointe")
            L(m, [(P(.8, -.25), .22 * k, .2 * k), (P(1.3, -.42), .16 * k, .16 * k), (P(1.72, -.18), 0, 0)], "clair", n=6, cote=lat, haut=h, fin="pointe")
            for u, v, dv in ((1.1, .2, -1), (1.45, .2, -1), (1.05, -.28, 1), (1.38, -.3, 1)):
                m.corne("creme", [P(u, v), P(u + .05, v + dv * .18)], .08 * k, n=4)

    pince(("G", 1), (1.85, -1.6, 1.6), (2.2, -2.0, 2.4), (.15, -.25, 1), (-1, 0, .1), 1.05)
    pince(("D", -1), (-1.6, -1.8, 1.0), (-1.55, -2.35, .8), (.25, -1, -.05), (0, 0, 1), .82)
    # trois paires de pattes pointues
    for i, (h, g, p) in enumerate((((.8, -.7, 1.45), (1.65, -1.05, 1.5), (2.15, -1.3, .0)),
                                   ((.85, -.15, 1.45), (1.9, -.25, 1.55), (2.55, -.35, .0)),
                                   ((.8, .35, 1.4), (1.3, .2, 1.15), (1.35, -.05, .0))), 1):
        m.pivot2(f"P{i}Cuisse", h)
        h, g, p = V(h), V(g), V(p)
        m.pivot2(f"P{i}Tarse", g)
        with m.miroir():
            with m.art(f"P{i}CuisseG"):
                L(m, [(h, .24, .24), (h.lerp(g, .55), .27, .27), (g, .19, .19)], "corail", n=6)
                m.bloc("clair", g, (.21, .21, .21), n=6)
            with m.art(f"P{i}TarseG"):
                c = g.lerp(p, .5)
                L(m, [(g, .18, .18), (c, .2, .2), (c.lerp(p, .2), .12, .12)], "corail", n=6)
                m.corne("clair", [c.lerp(p, .15), c.lerp(p, .6) + V((.04, 0, 0)), p], .15, n=5)


THEME = "feu"
JEU = {"m1": "pince", "allure": "lourd", "cone": {"variante": "souffle", "effet": "brulure"}, "charge": {"variante": "ruee", "effet": "repousse"}}
