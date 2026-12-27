"""Licorne des sucres noirs (fiche 70), version légende sombre : destrier noir, chanfrein et corne d'os, crinière, fanons et queue
de flammes roses qui couvent en braises, selle brisée aux ferrures d'or terni."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "licorne_noire", "Quadrupede", 8, 6400, "legendaire"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "robe": {"hex": "#241C33", "matiere": "poil"},
    "nuit": {"hex": "#15101F", "matiere": "poil"},
    "violet": {"hex": "#43305C", "matiere": "poil"},
    "os": {"hex": "#D8CDB8", "matiere": "os"},
    "os_vieux": {"hex": "#9C8E7A", "matiere": "os"},
    "corne_noire": {"hex": "#2B2432", "matiere": "os"},
    "cuir": {"hex": "#33222E", "matiere": "cuir"},
    "or": {"hex": "#A8843C", "matiere": "metal"},
    "braise": {"hex": "#FF4FA3", "matiere": "lueur"},
    "braise_sombre": {"hex": "#B02A70", "matiere": "plume"},
    "sombre": {"hex": "#0C0912", "matiere": "cuir"},
}


def flamme(m, base, direction, lg, l, role="braise", ame="violet", cote=(1, 0, 0), ondule=.22):
    """Langue de flamme : une mèche sombre à la racine, une langue rose ondulante qui en sort."""
    b, d = V(base), V(direction).normalized()
    c = V(cote).normalized()
    t = d.cross(c).normalized()
    meche(m, ame, b, d, lg * .6, l * 1.25, l * .55, cote=c, n=4)
    pts = [b + d * lg * u + t * math.sin(u * 5.2) * lg * ondule * u for u in (.15, .4, .68, 1.0)]
    m.loft([(pts[0], l * .8, l * .45), (pts[1], l, l * .5), (pts[2], l * .55, l * .3), (pts[3], 0, 0)], role, n=5, debut="rien", fin="pointe", cote=c)


def modele(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 1.35, 3.75)), ("Colonne", (0, .4, 3.75)), ("Poitrine", (0, -.6, 3.8)),
                 ("Cou", (0, -1.2, 4.3)), ("Tete", (0, -1.85, 6.0)), ("Machoire", (0, -2.15, 5.7)), ("Queue1", (0, 2.1, 4.2)), ("Queue2", (0, 2.7, 3.6))):
        m.pivot(n, p)
    for n, q in (("EpauleAv", (.68, -.95, 3.6)), ("CoudeAv", (.74, -.95, 2.2)), ("PatteAv", (.76, -1.02, .8)),
                 ("HancheAr", (.68, 1.4, 3.75)), ("GenouAr", (.8, 1.2, 2.45)), ("PatteAr", (.78, 1.9, 1.3))):
        m.pivot2(n, q)

    robe = lambda f: "violet" if f.h < -.55 else ("nuit" if f.h > .5 else "robe")
    with m.art("Poitrine"):
        L(m, courbe([((0, -1.65, 3.8), .45, .55), ((0, -1.25, 3.8), 1.0, 1.1), ((0, -.55, 3.85), 1.08, 1.12), ((0, .1, 3.75), .9, .95)], k=2), robe, n=12)
    with m.art("Colonne"):
        L(m, [((0, -.1, 3.75), .91, .96), ((0, .45, 3.75), .81, .82), ((0, 1.0, 3.8), .87, .88)], robe, n=12)
    with m.art("Bassin"):
        L(m, courbe([((0, .8, 3.8), .86, .88), ((0, 1.45, 3.9), 1.05, 1.02), ((0, 2.05, 3.95), .8, .8), ((0, 2.32, 4.05), .3, .32)], k=2), robe, n=12)

    # encolure arquée
    cou = courbe([((0, -1.0, 4.05), .72, .85), ((0, -1.55, 4.85), .54, .68), ((0, -1.7, 5.6), .42, .54), ((0, -1.95, 6.15), .36, .4)], k=3)
    with m.art("Cou"):
        L(m, cou, lambda f: "violet" if abs(f.c) > .8 else "robe", n=10)
        for z, y in ((4.25, -1.95), (4.75, -2.08), (5.25, -2.1), (5.7, -2.15)):      # arêtes d'os au poitrail
            L(m, [((-.3, y + .2, z + .12), .02, .02), ((0, y - .02, z - .05), .12, .09), ((.3, y + .2, z + .12), .02, .02)], "os_vieux", n=5, debut="pointe", fin="pointe", cote=(0, 0, 1))
    # crinière de flammes
    for k, (y, z, lg, l) in enumerate(((-1.85, 6.75, 1.5, .24), (-1.55, 6.45, 1.9, .3), (-1.3, 6.05, 2.1, .34), (-1.12, 5.6, 2.2, .34),
                                       (-1.0, 5.15, 2.0, .32), (-.8, 4.75, 1.8, .3), (-.45, 4.6, 1.4, .26))):
        with m.art("Tete" if k == 0 else ("Cou" if k < 6 else "Poitrine")):
            flamme(m, (0, y - .12, z - .15), (0, .8, .45 - k * .06), lg, l, ondule=.2 if k % 2 else -.2)
            for s in (-1, 1):
                flamme(m, (s * .2, y - .1, z - .35), (s * .5, .75, .05 - k * .05), lg * .65, l * .6, role="braise_sombre" if k % 2 else "braise", ondule=.18 * s)

    # tête longue, chanfrein d'os
    with m.art("Tete"):
        L(m, courbe([((0, -1.55, 6.3), .3, .32), ((0, -2.0, 6.35), .55, .58), ((0, -2.55, 6.05), .42, .45), ((0, -3.05, 5.65), .29, .3), ((0, -3.45, 5.45), .3, .29)], k=2),
          robe, n=10, fin="rond")
        L(m, [((0, -1.95, 6.93), .14, .06), ((0, -2.4, 6.66), .33, .08), ((0, -2.9, 6.14), .17, .07), ((0, -3.35, 5.78), .13, .05), ((0, -3.55, 5.6), 0, 0)], "os", n=6, fin="pointe")
        with m.miroir():
            L(m, [((.16, -2.05, 6.9), .03, .03), ((.45, -2.3, 6.63), .12, .08), ((.55, -2.0, 6.55), .03, .03)], "os_vieux", n=5)
            m.oeil((.49, -2.42, 6.26), (.85, -.5, .15), .2, .15, incl=.45, iris="braise", contour="sombre", pupille="sombre", reflet="os")
            tube(m, "sombre", [(.2, -2.7, 6.45), (.52, -2.4, 6.48), (.62, -1.98, 6.62)], [.05, .11, .03])
            L(m, [((.2, -3.57, 5.5), .08, .11), ((.24, -3.66, 5.55), .03, .05)], "braise", n=6)
            L(m, [((.34, -1.75, 6.75), .2, .12), ((.55, -1.6, 7.22), .2, .08), ((.66, -1.45, 7.65), 0, 0)], "robe", n=6, debut="rond", fin="pointe")
            L(m, [((.38, -1.86, 6.85), .09, .04), ((.54, -1.69, 7.2), .12, .04), ((.64, -1.52, 7.55), 0, 0)], "violet", n=5, debut="rond", fin="pointe")
    with m.art("Machoire"):
        L(m, [((0, -2.05, 5.72), .34, .2), ((0, -2.75, 5.42), .23, .13), ((0, -3.32, 5.2), .2, .1)], "violet", n=8)
        with m.miroir():
            m.crocs("os", [(.17, -3.3, 5.28), (.2, -3.05, 5.33)], (0, 0, 1), .16, .05)

    # corne d'os spiralée, anneaux de braise
    with m.art("Tete"):
        base, bout = V((0, -2.3, 6.75)), V((0, -3.15, 9.15))
        axe = (bout - base).normalized()
        a = V((1, 0, 0))
        b = axe.cross(a).normalized()
        L(m, [(base - axe * .1, .33, .33), (base + axe * .2, .25, .25)], "or", n=8, debut="plat", fin="plat")
        for phase, role in ((0, "os"), (math.pi, "os_vieux")):
            pts = []
            for i in range(17):
                u = i / 16
                r = .2 * (1 - u) + .005
                ang = phase + u * math.tau * 2.2
                pts.append((base.lerp(bout, u) + (a * math.cos(ang) + b * math.sin(ang)) * r * .6, r * .85, r * .85))
            m.loft(pts, role, n=5, debut="rond", fin="pointe")
        for u in (.2, .42, .62):
            p = base.lerp(bout, u)
            r = .26 * (1 - u) + .05
            tube(m, "braise", [p + (a * math.cos(k / 10 * math.tau) + b * math.sin(k / 10 * math.tau)) * r + axe * .05 * math.sin(k / 10 * math.tau) for k in range(11)], .03, n=4)

    # selle brisée : deux moitiés fendues laissant voir la braise
    with m.art("Colonne"):
        for y0, y1, z in ((-.35, .28, 4.72), (.48, 1.05, 4.62)):
            L(m, [((0, y0, z), .62, .14), ((0, (y0 + y1) / 2, z - .02), .74, .16), ((0, y1, z + .02), .62, .14)], "cuir", n=10, debut="plat", fin="plat")
            tube(m, "or", [(-.64, y0, z - .1), (-.3, y0, z + .13), (0, y0, z + .16), (.3, y0, z + .13), (.64, y0, z - .1)], .045, n=4)
            with m.miroir():
                L(m, [((.66, (y0 + y1) / 2, z - .02), .05, .26), ((.98, (y0 + y1) / 2, z - .65), .07, .28), ((.99, (y0 + y1) / 2, z - 1.15), 0, 0)], "cuir", n=6, fin="pointe", cote=(1, 0, .5))
                tube(m, "or", [(1.03, y0 + .1, z - .72), (1.07, (y0 + y1) / 2, z - 1.13), (1.03, y1 - .1, z - .72)], .04, n=4)
        tube(m, "braise", [(-.45, .36, 4.62), (-.2, .44, 4.72), (0, .34, 4.76), (.22, .45, 4.72), (.45, .36, 4.62)], .06, n=5)

    # fissures de braise sur les flancs
    for k, (y, z, art) in enumerate(((-1.0, 3.75, "Poitrine"), (-1.35, 4.35, "Poitrine"), (-.55, 3.25, "Poitrine"))):
        with m.art(art):
            for s in (-1, 1):
                pts = []
                for dy, dz in ((-.35, .3), (-.08, .12), (-.02, -.12), (.3, -.22)):
                    t = sur_peau(m, (s * 4, y + dy, z + dz), (-s, 0, 0))
                    if t:
                        pts.append(t[0] + t[1] * .015)
                if len(pts) > 2:
                    tube(m, "braise", pts, [.02] + [.05] * (len(pts) - 2) + [.012], n=4)

    # pattes solides, sabots noirs, fanons de flammes
    def sabot(x, y):
        L(m, [((x, y + .02, .52), .24, .25), ((x, y - .1, .02), .32, .38)], "corne_noire", n=9, debut="rond", fin="plat")
        tube(m, "braise", [(x + math.cos(k / 9 * math.tau) * .25, y + .01 + math.sin(k / 9 * math.tau) * .27, .5) for k in range(10)], .035, n=4)
        for k in range(7):
            t = k / 7 * math.tau + .25
            c, s = math.cos(t), math.sin(t)
            flamme(m, (x + c * .17, y + s * .17 + .05, .85), (c * .55, s * .55 + .35, -.55 if s < .3 else .15), .75 if s > 0 else .55, .13,
                   role="braise" if k % 2 else "braise_sombre", cote=(-s, c, 0), ondule=.16)

    with m.miroir():
        with m.art("EpauleAvG"):
            L(m, [((.5, -.95, 4.15), .28, .45), ((.74, -.95, 3.6), .44, .64), ((.74, -.95, 2.85), .29, .36), ((.74, -.95, 2.15), .2, .23)], "robe", n=8)
        with m.art("CoudeAvG"):
            L(m, [((.74, -.95, 2.35), .22, .26), ((.74, -.97, 1.85), .19, .2), ((.76, -1.0, .75), .17, .18)], lambda f: "robe" if f.i == 0 else "nuit", n=8)
            L(m, [((.74, -1.16, 2.25), .09, .06), ((.75, -1.18, 1.9), .13, .07), ((.75, -1.17, 1.55), 0, 0)], "os_vieux", n=5, fin="pointe")
        with m.art("PatteAvG"):
            L(m, [((.76, -1.0, .9), .2, .21), ((.76, -1.06, .45), .2, .21)], "nuit", n=8)
            sabot(.76, -1.08)
        with m.art("HancheArG"):
            L(m, [((.45, 1.45, 4.3), .25, .55), ((.74, 1.42, 3.85), .44, .84), ((.8, 1.28, 3.1), .33, .56), ((.8, 1.15, 2.4), .23, .29)], "robe", n=8)
        with m.art("GenouArG"):
            L(m, [((.8, 1.15, 2.6), .23, .3), ((.8, 1.52, 1.95), .2, .23), ((.78, 1.93, 1.27), .17, .19)], "robe", n=8)
        with m.art("PatteArG"):
            L(m, [((.78, 1.9, 1.4), .18, .2), ((.78, 1.8, .9), .16, .17), ((.78, 1.73, .45), .2, .21)], "nuit", n=8)
            sabot(.78, 1.7)

    # queue de flamme
    with m.art("Queue1"):
        L(m, [((0, 2.2, 4.2), .24, .26), ((0, 2.75, 4.15), .2, .22), ((0, 3.05, 3.7), .14, .16)], "violet", n=8)
        for x, dz in ((0, .7), (.2, .25), (-.2, .25)):
            flamme(m, (x, 2.45, 4.25), (x, .9, dz), 1.7, .3, ondule=.2)
    with m.art("Queue2"):
        L(m, [((0, 2.95, 3.85), .2, .22), ((0, 3.2, 3.0), .3, .34), ((0, 3.15, 2.2), .12, .14)], "violet", n=8)
        for k, (x, y, z, dy, dz, lg, l) in enumerate(((0, 3.15, 3.6, .7, -.6, 2.6, .42), (.22, 3.1, 3.2, .5, -.85, 2.2, .32), (-.22, 3.1, 3.2, .5, -.85, 2.2, .32),
                                                     (0, 3.0, 2.8, .1, -1, 2.0, .36), (.15, 3.2, 3.8, .9, -.15, 1.9, .28), (-.15, 3.2, 3.8, .9, -.15, 1.9, .28))):
            flamme(m, (x, y, z), (x, dy, dz), lg, l, role="braise_sombre" if k in (1, 2) else "braise", ondule=.2 if k % 2 else -.2)
    m.fermer()


THEME = "ombre"
COULEURS_EFFET = ((255, 79, 163), (67, 48, 92))
JEU = {"m1": "corne", "allure": "trot", "cone": {"variante": "rayon", "effet": "brulure"}, "charge": {"variante": "ruee", "effet": "brulure"}}
