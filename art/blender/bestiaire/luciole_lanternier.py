"""Luciole lanternier (fiche 49) : insecte vert sombre liseré de laiton, abdomen-lanterne luisant en cage, quatre ailes nervurées."""
import math

from outils_express import *

ID, MORPHOTYPE, HAUTEUR, TRIANGLES, RANG = "luciole_lanternier", "Volant", 5, 4000, "commun"
ARTICULATIONS_EN_PLUS = {}
MATIERES = {
    "carapace": {"hex": "#3E5240", "matiere": "peau"},
    "sombre": {"hex": "#2D3A2E", "matiere": "peau"},
    "vert": {"hex": "#5C7A3A", "matiere": "peau"},
    "noir": {"hex": "#1B1B1F", "matiere": "cuir"},
    "lanterne": {"hex": "#E8FF6A", "matiere": "lueur"},
    "oeil": {"hex": "#C8FF70", "matiere": "lueur"},
    "laiton": {"hex": "#B07A3A", "matiere": "metal"},
    "aile": {"hex": "#9ADBE8", "matiere": "cristal"},
    "nervure": {"hex": "#4E8796", "matiere": "metal"},
    "reflet": {"hex": "#FFFFFF", "matiere": "lueur"},
}


def tube(m, role, pts, r, n=3, **k):
    r = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    m.loft([(V(p), a, a) for p, a in zip(pts, r)], role, n=n, **k)


def modele(m):
    m.pivot("Racine", (0, 0, 0))
    m.pivot("Corps", (0, 0, 2.7))
    m.pivot("Tete", (0, -.8, 3.1))
    m.pivot2("Aile", (.6, -.1, 3.55))
    m.pivot2("BoutAile", (2.0, -.13, 4.27))
    m.pivot2("Serre", (.65, -.1, 2.3))
    with m.art("Corps"):
        L(m, courbe([((0, -.8, 3.0), .5, .5), ((0, -.35, 3.1), .92, .88), ((0, .3, 3.02), .9, .84), ((0, .75, 2.8), .55, .52)], k=2),
          lambda f: "sombre" if f.h < -.2 else "carapace", n=7)
        for y, z, r in ((-.62, 3.04, .82), (.55, 2.9, .78)):          # liserés de laiton
            tube(m, "laiton", [(math.cos(a / 10 * math.tau) * r, y, z + math.sin(a / 10 * math.tau) * r) for a in range(11)], .08, n=3)
        L(m, [((0, -.5, 3.85), .28, .12), ((0, .1, 3.98), .45, .14), ((0, .55, 3.6), .2, .1)], "vert", n=6)
    # abdomen-lanterne en cage
    with m.art("Corps"):
        a0, a1 = V((0, .8, 2.75)), V((0, 2.85, 2.05))
        axe = (a1 - a0).normalized()
        L_ = (a1 - a0).length
        prof = [(.55, .0), (.95, .22), (1.15, .5), (1.1, .72), (.8, .93), (.4, 1.04)]
        revolution(m, "lanterne", [(r, h * L_) for r, h in prof] + [(0, 1.06 * L_)], n=10, axe=axe, centre=a0)
        u = axe.orthogonal().normalized()
        w = axe.cross(u)
        for k in range(8):
            a = k / 8 * math.tau + .2
            d = u * math.cos(a) + w * math.sin(a)
            tube(m, "laiton", [a0 + axe * (h * L_) + d * (r + .02) for r, h in prof], .075, n=3)
        for r, h in ((prof[0][0], .02), (prof[2][0], .5), (prof[4][0], .93)):
            tube(m, "laiton", [a0 + axe * (h * L_) + (u * math.cos(k / 10 * math.tau) + w * math.sin(k / 10 * math.tau)) * (r + .02) for k in range(11)],
                 .1 if h != .5 else .075, n=4)
        L(m, [(a0 + axe * L_ * 1.0, .42, .42), (a0 + axe * L_ * 1.14, .25, .25), (a0 + axe * L_ * 1.25, 0, 0)], "laiton", n=6, fin="pointe")
    with m.art("Tete"):
        L(m, courbe([((0, -.7, 3.1), .4, .4), ((0, -1.1, 3.25), .82, .7), ((0, -1.6, 3.15), .76, .62), ((0, -2.0, 2.95), .3, .28)], k=2), "carapace", n=8)
        L(m, [((0, -1.0, 3.93), .2, .08), ((0, -1.6, 3.78), .2, .09), ((0, -2.02, 3.15), .09, .08)], "vert", n=5)
        with m.miroir():
            m.bloc("sombre", (.55, -1.55, 3.22), (.46, .38, .52), n=7)
            m.bloc("oeil", (.6, -1.72, 3.24), (.38, .34, .45), n=7)
            m.bloc("reflet", (.72, -2.05, 3.4), (.08, .05, .09), n=4)
            tube(m, "carapace", [(.2, -1.6, 3.8), (.6, -1.75, 3.82), (1.0, -1.45, 3.55)], [.07, .11, .06])
            tube(m, "laiton", [(.3, -1.85, 2.8), (.52, -2.15, 2.55), (.35, -2.35, 2.35)], [.15, .11, .04], n=5)
            tube(m, "laiton", [(.35, -2.35, 2.35), (.15, -2.3, 2.3)], [.04, .01], n=3)
            pts = [V(p) for p in ((.3, -1.35, 3.8), (.5, -1.5, 4.4), (.78, -1.75, 4.82), (1.05, -2.1, 4.95))]
            tube(m, "sombre", pts, [.08, .07, .065, .06], n=4)
            for i in range(3):
                for t in (.5,):
                    p = pts[i].lerp(pts[i + 1], t)
                    m.bloc("sombre", p, (.11, .11, .11), n=4)
            m.bloc("vert", pts[-1], (.15, .15, .15), n=5)
    # ailes : deux de chaque côté, membrane et nervures
    def aile(art, base, contour, veines):
        with m.art(art):
            m.plaque("aile", contour, .06)
            tube(m, "nervure", list(contour) + [contour[0]], .045, n=3)
            for v in veines:
                for dz in (.05,):
                    tube(m, "nervure", [V(p) + V((0, 0, dz)) for p in v], .032, n=3)

    with m.miroir():
        for dy, dz, ang in ((0, 0, 0), (.55, -.45, 1)):
            def P(x, y, s=ang):
                z = 3.55 + x * (.5 - s * .28)
                return (.55 + x, -.15 + y + s * .55, z - s * .25)
            ky = .9 if ang == 0 else .78
            aile("AileG", None, [P(0, 0), P(.6, -.38 * ky), P(1.45, -.5 * ky), P(1.45, .62 * ky), P(.6, .48 * ky), P(0, .2)],
                 ([P(0, .08), P(.7, .0), P(1.45, .02)], [P(.7, .0), P(1.1, -.34 * ky)], [P(.7, .0), P(1.15, .45 * ky)]))
            aile("BoutAileG" if ang == 0 else "AileG", None, [P(1.45, -.5 * ky), P(2.3, -.42 * ky), P(2.95, -.1 * ky), P(2.85, .42 * ky), P(2.25, .68 * ky), P(1.45, .62 * ky)],
                 ([P(1.45, .02), P(2.2, .1), P(2.9, .1 * ky)], [P(2.0, .08), P(2.35, -.4 * ky)], [P(1.8, .05), P(2.3, .66 * ky)]))

    # six pattes fines et articulées
    def patte(h, g, p):
        h, g, p = V(h), V(g), V(p)
        tube(m, "sombre", [h, h.lerp(g, .5), g], [.17, .2, .13], n=5)
        m.bloc("carapace", g, (.17, .17, .17), n=5)
        c = g.lerp(p, .65)
        tube(m, "carapace", [g, c], [.14, .09], n=5)
        m.bloc("sombre", c, (.12, .12, .12), n=4)
        tube(m, "noir", [c, p + V((0, 0, .1)), p + (p - g).normalized() * .1 + V((0, -.25, 0))], [.09, .08, .03], n=4)

    with m.miroir():
        with m.art("Corps"):
            patte((.45, -.55, 2.5), (1.35, -1.05, 2.0), (1.45, -1.65, .1))
            patte((.45, .45, 2.45), (1.6, 1.0, 2.1), (1.85, 1.55, .1))
        with m.art("SerreG"):
            patte((.6, -.05, 2.35), (1.75, -.1, 2.05), (2.05, -.25, .1))


THEME = "lumiere"
JEU = {"m1": "piqure", "allure": "glissant", "cone": {"variante": "onde", "effet": "etourdit"}, "charge": {"variante": "plongeon"}}
