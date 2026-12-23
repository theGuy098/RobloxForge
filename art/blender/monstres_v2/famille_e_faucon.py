"""Chaîne bestiaire_e : faucon_des_digues (Volant), sculpté avec sculpture_b + anatomie_b (sans les modifier)."""
import math  # noqa: F401

from mathutils import Vector as V

from anatomie_b import gueule, meche, plume
from sculpture_b import courbe


def faucon_des_digues(m):
    for r, c, mat in (("ivoire", (250, 240, 214), "SmoothPlastic"), ("sombre", (28, 30, 66), "SmoothPlastic"), ("corps", (31, 146, 204), "SmoothPlastic"),
                      ("dos", (16, 70, 138), "SmoothPlastic"), ("clair", (143, 161, 217), "SmoothPlastic"), ("rouge", (250, 37, 72), "SmoothPlastic"),
                      ("bouche", (150, 26, 64), "SmoothPlastic"), ("oeil", (255, 214, 40), "Neon")):
        m.couleur(r, c, mat)
    m.pivot("Corps", (0, 0.1, 2.8))
    m.pivot("Tete", (0, -0.8, 3.1))
    with m.art("Corps"):
        m.loft([((0, 1.3, 2.85), 0.22, 0.2), ((0, 0.75, 2.85), 0.58, 0.52), ((0, 0.05, 2.82), 0.88, 0.82), ((0, -0.55, 2.98), 0.82, 0.8), ((0, -0.95, 3.2), 0.5, 0.5)],
               lambda f: "clair" if f.h < -0.3 else "dos" if f.h > 0.3 and f.i % 2 else "corps", n=10, bruit=0.05)
        for k in range(5):                                                              # queue baguée en éventail
            x = (k - 2) / 2
            plume(m, lambda f: "rouge" if f.i == 2 else "clair" if f.i == 1 else "dos", (x * 0.22, 1.2, 2.88 - abs(x) * 0.1), (x * 0.5, 1, -0.12), 1.1 - abs(x) * 0.2, 0.34, 0.08,
                  (1, 0, -x * 0.4), tombe=0.2)
        with m.miroir():
            for x, z, L in ((0.0, 2.8, 0.75), (0.42, 2.95, 0.8), (0.3, 2.5, 0.65), (0.6, 2.7, 0.6)):    # plastron de plumes
                meche(m, "clair", (x, -0.82 + x * 0.35, z), (x * 0.5, 0.1, -1), L, 0.28, 0.14, cote=(1, x * 0.6, 0), n=4)
    # long cou en S, bagué
    ligne = courbe([((0, -0.55, 2.95), 0.5, 0.5), ((0, -1.05, 3.35), 0.38, 0.4), ((0, -1.45, 3.85), 0.32, 0.34), ((0, -1.5, 4.3), 0.34, 0.36)], 3)
    with m.art("Tete"):
        m.loft(ligne, lambda f: "clair" if f.h < -0.35 else ("corps", "dos")[f.i % 2], n=8, debut="rond", fin="rond", bruit=0.05)
        haut = [((0, -1.15, 4.5), 0.5, 0.46), ((0, -1.65, 4.62), 0.64, 0.54, 0.4), ((0, -2.15, 4.58), 0.52, 0.44, 0.3), ((0, -2.6, 4.44), 0.36, 0.34, 0.22),
                ((0, -2.95, 4.2), 0.22, 0.24, 0.18), ((0, -3.05, 3.8), 0, 0)]
        bas = [((0, -1.7, 4.22), 0.44, 0.12, 0.26), ((0, -2.15, 4.18), 0.36, 0.1, 0.24), ((0, -2.55, 4.1), 0.24, 0.08, 0.16)]
        gueule(m, haut, bas, (0, -1.7, 4.3), 0.5,
               lambda f: "bouche" if f.h < -0.62 and f.i >= 1 else "sombre" if f.i >= 4 else "clair" if f.i == 3 else "rouge" if f.i == 2 else "corps",
               lambda f: "bouche" if f.h > 0.62 else "sombre" if f.i >= 2 else "clair",
               dents_haut=((0.4, 0.86, 0.22), (0.52, 0.86, 0.22), (0.64, 0.86, 0.2)), dents_bas=((0.42, 0.8, 0.2), (0.64, 0.8, 0.18)), r_dent=0.08,
               art_bas="Tete", fin="pointe", langue="rouge")
        m.pivot("Tete", (0, -0.8, 3.1))
        m.pivots.pop("Machoire", None)
        for k, (x, L, z) in enumerate(((0, 1.2, 0.95), (0.26, 1.0, 0.7), (-0.26, 1.0, 0.7))):          # crête cramoisie de la nuque
            plume(m, lambda f: "rouge" if f.i else "dos", (x, -1.2, 4.95), (x * 1.5, 0.9, z), L, 0.2, 0.09, (0.3, 0, 0) if k == 0 else (0.6, 0.6, 0), tombe=0.3)
        with m.miroir():
            m.oeil((0.52, -2.0, 4.72), (0.75, -0.62, 0.15), 0.3, 0.3, incl=0.35)
            m.loft([((0.18, -2.3, 4.98), 0.1, 0.08), ((0.52, -2.05, 5.0), 0.2, 0.12), ((0.8, -1.6, 4.95), 0.1, 0.08)], "dos", n=6, cote=(0, 1, 0))     # arcade dure
            m.loft([((0.5, -2.1, 4.45), 0.12, 0.1), ((0.6, -1.85, 4.15), 0.16, 0.1), ((0.62, -1.5, 3.8), 0.1, 0.08), ((0.6, -1.25, 3.55), 0, 0)], "rouge", n=5, debut="rien", fin="pointe",
                   cote=(0, 1, 0))                                                                                                   # moustache cramoisie
    # ailes balayées vers l'arrière, abaissées : couvertures, rémiges, bouts cramoisis
    with m.miroir():
        e, c, b = V((0.65, 0.05, 3.1)), V((1.75, 0.3, 3.4)), V((2.7, 0.85, 3.05))
        m.pivot2("Aile", e)
        m.pivot2("BoutAile", c)
        with m.art("AileG"):
            m.loft([(e - V((0.25, 0, 0.1)), 0.42, 0.36), (e.lerp(c, 0.4), 0.42, 0.34), (c, 0.32, 0.28)], lambda f: "dos" if f.i == 0 else "corps", n=6, cote=(0, 1, 0), bruit=0.05)
            for k in range(4):
                p = e.lerp(c, 0.12 + k * 0.27) + V((0, 0.12, -0.05))
                plume(m, "dos", p, (0.3 + 0.12 * k, 0.8, -0.5 + 0.05 * k), 1.5 + 0.06 * k, 0.4, 0.07, (1, 0, 0.5))
                plume(m, "corps", p + V((0, 0.0, 0.1)), (0.25 + 0.12 * k, 0.8, -0.38), 0.85, 0.36, 0.09, (1, 0, 0.5))
        with m.art("BoutAileG"):
            m.loft([(c - (b - c) * 0.1, 0.25, 0.22), (b, 0.14, 0.13)], "corps", n=6, cote=(0, 1, 0))
            for k in range(5):
                p = c.lerp(b, 0.1 + k * 0.22) + V((0, 0.08, 0))
                plume(m, lambda f: "rouge" if f.i == 2 else "dos", p, (0.55 + 0.25 * k, 0.75 - 0.08 * k, -0.45 + 0.1 * k), 1.6 + 0.08 * k, 0.36, 0.06, (0.8, -0.3, 0.6))
            for k in range(3):
                plume(m, "corps", c.lerp(b, 0.15 + k * 0.35) + V((0, 0.02, 0.1)), (0.5 + 0.3 * k, 0.75, -0.3 + 0.1 * k), 0.8, 0.3, 0.08, (0.8, -0.3, 0.6))

    # pattes cramoisies puissantes, serres sombres
    def patte(art, s):
        h, a, p = V((s * 0.42, -0.05, 2.35)), V((s * 0.38, -0.25, 1.75)), V((s * 0.38, -0.3, 1.1))
        m.pivot(art, h)
        with m.art(art):
            m.loft([(h + V((0, 0, 0.35)), 0.34, 0.42), (h, 0.4, 0.46), (h.lerp(a, 0.45), 0.26, 0.28)], "corps", n=6, fin="rond", bruit=0.05)
            m.loft([(h.lerp(a, 0.3), 0.21, 0.21), (a + (h - a) * 0.12, 0.2, 0.2), (a, 0.26, 0.26), (a + (p - a) * 0.15, 0.2, 0.2), (p, 0.2, 0.18)], "rouge", n=6, debut="rien", fin="rond")
            for k in (-1, 0, 1):
                d = (V((0.05 * s, -1, 0)) + V((k * 0.5, 0, 0))).normalized()
                m.loft([(p, 0.15, 0.12), (p + d * 0.45, 0.16, 0.11), (p + d * 0.7, 0.11, 0.09)], "rouge", n=5, debut="rien", fin="rond")
                m.griffe("sombre", p + d * 0.66, d, 0.4, 0.14, n=4, chute=0.3)
            m.griffe("sombre", p + V((0, 0.05, 0)), V((0, 1, -0.1)), 0.34, 0.1, n=4, chute=0.2)
    patte("SerreG", 1)
    patte("SerreD", -1)
    return m
