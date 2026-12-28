"""120 · Requin-cuirassé brise-coque (élite) : requin massif à plaques d'épave rivetées, éperon de bronze, gueule à trois rangées, ancre dans l'aileron."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "requin_cuirasse", "Flottant", 6.5, 6100, "elite"
ARTICULATIONS_EN_PLUS = {"Machoire": "Tete", "Queue": "Corps"}
MATIERES = {
    "dos": {"hex": "#44607A", "matiere": "ecaille"}, "flanc": {"hex": "#7E97AC", "matiere": "ecaille"},
    "ventre": {"hex": "#E9EEF2", "matiere": "peau"}, "bois": {"hex": "#5A4632", "matiere": "bois"},
    "bronze": {"hex": "#B8863B", "matiere": "metal"}, "fer": {"hex": "#3D4248", "matiere": "metal"},
    "oeil": {"hex": "#FF3E3E", "matiere": "lueur"}, "sombre": {"hex": "#172431", "matiere": "peau"},
    "bouche": {"hex": "#A83240", "matiere": "peau"}, "ivoire": {"hex": "#F6F4E8", "matiere": "os"},
}


def peau(f):
    return "ventre" if f.p.z < 3.15 else ("dos" if f.p.z > 4.05 else "flanc")


def modele(m):
    m.pivot("Racine", (0, .3, 3.4))
    m.pivot("Corps", (0, .5, 3.6))
    m.pivot("Tete", (0, -.2, 3.6))
    m.pivot("Queue", (0, 2.4, 3.7))
    m.pivot2("Bras", (1.25, -.1, 2.9))
    with m.art("Corps"):
        L(m, courbe([((0, -.6, 3.6), 1.3, 1.32), ((0, .2, 3.65), 1.5, 1.55), ((0, 1.3, 3.65), 1.3, 1.36), ((0, 2.3, 3.7), .85, .9), ((0, 2.8, 3.72), .6, .65)], k=3),
          peau, n=16, debut="rond", fin="rien", exposant=.9)
    with m.art("Queue"):
        L(m, courbe([((0, 2.35, 3.7), .8, .86), ((0, 3.2, 3.77), .45, .52), ((0, 3.9, 3.85), .22, .3), ((0, 4.3, 3.9), .14, .24)], k=2), peau, n=12, debut="rien")
        # queue en croissant
        haut = [(0, 3.9, 4.0), (0, 4.6, 5.0), (0, 5.6, 6.2), (0, 5.3, 4.9), (0, 4.75, 3.9)]
        bas = [(0, 3.9, 3.75), (0, 4.5, 2.8), (0, 5.3, 1.8), (0, 5.05, 3.0), (0, 4.75, 3.9)]
        for pts in (haut, bas):
            m.plaque("dos", pts, .22, normale=(1, 0, 0))
            tube(m, "flanc", [pts[0], pts[1], pts[2]], [.24, .18, .03], n=6, cote=(1, 0, 0))
    # tête massive, gueule ouverte
    crane = [((0, .1, 3.85), 1.42, 1.25), ((0, -1.0, 4.0), 1.38, 1.02), ((0, -2.0, 3.92), 1.1, .76), ((0, -2.85, 3.78), .7, .48), ((0, -3.4, 3.66), .28, .22)]
    menton = [((0, 0, 2.85), 1.25, .68), ((0, -1.0, 2.8), 1.18, .5), ((0, -1.9, 2.9), .9, .36), ((0, -2.65, 2.98), .48, .22)]
    gueule(m, crane, menton, (0, -.15, 3.15), .46, lambda f: "bouche" if f.h < -.5 and f.p.y > -3.0 else peau(f), lambda f: "bouche" if f.h > .35 else "ventre",
           dents_haut=[(.36, .95, .34), (.48, .93, .4), (.6, .93, .46), (.72, .93, .44), (.84, .9, .5), (.45, .7, .26), (.6, .7, .3), (.76, .68, .28), (.55, .48, .18), (.72, .45, .18), (.95, .45, .42)],
           dents_bas=[(.34, .95, .3), (.48, .93, .38), (.62, .93, .42), (.76, .92, .4), (.9, .86, .46), (.45, .7, .24), (.62, .68, .28), (.78, .66, .26), (.55, .46, .17), (.72, .44, .17)], r_dent=.11, n=14)
    with m.art("Tete"):
        with m.miroir():
            p, n = sur_peau(m, (3.5, -2.3, 4.28), (-1, .12, 0))
            nn = (n + V((0, -.75, 0))).normalized()
            m.oeil(p + n * .06, nn, .54, .32, incl=.45, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire")
            tube(m, "sombre", [(p.x - .25, p.y - .55, p.z + .18), (p.x + .1, p.y, p.z + .5), (p.x - .05, p.y + .7, p.z + .72)], [.1, .22, .08], n=6)
            m.bloc("sombre", (.28, -3.25, 3.85), (.09, .07, .06), n=5)
            # ouïes
            for i in range(3):
                y = -.45 + .3 * i
                tube(m, "sombre", [(1.34, y, 4.0), (1.47, y + .12, 3.55), (1.33, y + .05, 3.05)], [.02, .07, .02], n=4)
        # éperon de proue en bronze
        L(m, [((0, -2.0, 4.66), .42, .34), ((0, -3.0, 4.5), .34, .3), ((0, -3.9, 4.42), .2, .2), ((0, -4.9, 4.45), 0, 0)], "bronze", n=6, debut="plat")
        for y, r in ((-2.25, .46), (-2.85, .4)):
            revolution(m, "fer", [(r * .85, -.11), (r, 0), (r * .85, .11)], n=8, centre=(0, y, 4.58), axe=(0, 1, -.1))
        boite(m, "bronze", (0, -1.45, 4.92), (.9, 1.0, .2), haut=(0, -.2, 1))
        for x in (-.32, .32):
            for y in (-1.15, -1.75):
                m.bloc("fer", (x, y, 5.04), (.09, .09, .08), n=5)
    # plaques d'épave rivetées : trois par flanc (planches + cerclages de bronze)
    for art, y, z, h in (("Corps", -.15, 4.05, 1.3), ("Corps", 1.0, 3.85, 1.2), ("Corps", 2.0, 3.9, .85)):
        with m.art(art):
            with m.miroir():
                p, n = sur_peau(m, (4, y, z), (-1, 0, 0))
                c = p + n * .04
                u = V((0, 0, 1)) - n * n.z
                u.normalize()
                w = u.cross(n).normalized()
                for k in (-1, 0, 1):
                    q = c + u * (k * h * .33) - n * (abs(k) * .12)
                    boite(m, "bois", q + w * .06 * k, (1.1 - .08 * abs(k), .24, h * .3), haut=u, avant=n)
                for s in (-1, 1):
                    tube(m, "bronze", [c + w * s * .37 + u * (k * h * .48) + n * (.12 - abs(k) * .12) for k in (-1, -.5, 0, .5, 1)], .045, n=5, cote=w)
                    for k in (-.7, 0, .7):
                        m.bloc("fer", c + w * s * .33 + u * k * h * .48 + n * (.23 - abs(k) * .1), (.08, .08, .08), n=5)
    with m.art("Corps"):
        # aileron dorsal, ancre fichée dedans
        m.plaque("dos", [(0, -.35, 4.9), (0, .65, 6.35), (0, 1.55, 7.0), (0, 1.35, 5.95), (0, 1.75, 4.75)], .3, normale=(1, 0, 0))
        tube(m, "flanc", [(0, -.35, 4.95), (0, .65, 6.35), (0, 1.55, 7.0)], [.22, .16, .03], n=6, cote=(1, 0, 0))
        A, B = V((-.95, .75, 6.6)), V((.75, .9, 5.3))
        d = (B - A).normalized()
        u = V((d.z, 0, -d.x)).normalized()
        tube(m, "fer", [A, B], .13, n=7)
        tube(m, "fer", [B + u * .75 - d * .35, B + u * .45 + d * .1, B + d * .2, B - u * .45 + d * .1, B - u * .75 - d * .35], [.03, .13, .16, .13, .03], n=6, cote=(0, 1, 0))
        tube(m, "bois", [A + d * .35 - u * .5, A + d * .35 + u * .5], .11, n=6)
        tube(m, "bronze", [A + (-d * .25) + (u * math.cos(k / 10 * math.tau) + d * math.sin(k / 10 * math.tau)) * .24 for k in range(11)], .07, n=5, cote=(0, 1, 0))
        # cicatrices et petite nageoire arrière
        m.plaque("dos", [(0, 2.2, 4.4), (0, 2.85, 5.0), (0, 2.9, 4.2)], .16, normale=(1, 0, 0))
    with m.miroir():
        with m.art("BrasG"):
            aile = [(1.1, -.75, 3.05), (2.45, -.1, 2.55), (3.5, 1.05, 1.55), (2.35, .75, 2.15), (1.15, .75, 2.75)]
            m.plaque("dos", aile, .22)
            tube(m, "flanc", [aile[0], aile[1], aile[2]], [.3, .19, .03], n=7)
            for a, b in (((2.0, -.1, 2.82), (2.5, .5, 2.4)), ((2.3, -.05, 2.7), (2.75, .5, 2.3))):
                tube(m, "ventre", [a, b], [.02, .055], n=4)


THEME = "eau"
COULEURS_EFFET = ((126, 151, 172), (233, 238, 242))
JEU = {"m1": "morsure", "allure": "glissant", "cone": {"variante": "onde", "effet": "saignement"}, "charge": {"variante": "ruee"}}
