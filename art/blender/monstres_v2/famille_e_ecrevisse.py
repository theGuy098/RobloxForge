"""Chaîne bestiaire_e : ecrevisse_cristalline (Crustace), sculptée avec sculpture_b + anatomie_b (sans les modifier)."""
import math

from mathutils import Vector as V

from anatomie_b import gueule


def ecrevisse_cristalline(m):
    for r, c, mat in (("ivoire", (250, 240, 214), "SmoothPlastic"), ("corps", (37, 73, 250), "SmoothPlastic"), ("dos", (22, 40, 160), "SmoothPlastic"),
                      ("clair", (190, 168, 255), "SmoothPlastic"), ("cristal", (180, 250, 37), "SmoothPlastic"), ("bouche", (120, 22, 92), "SmoothPlastic"),
                      ("oeil", (190, 255, 50), "Neon")):
        m.couleur(r, c, mat)
    m.pivot("Corps", (0, 0, 1.05))
    m.pivot("Tete", (0, -1.05, 1.2))
    peau = lambda f: "clair" if f.h < -0.45 else "dos" if f.h > 0.72 else "corps"  # noqa: E731
    with m.art("Corps"):
        m.loft([((0, 0.8, 1.0), 0.7, 0.56), ((0, 0.25, 1.08), 0.98, 0.8, 0.6), ((0, -0.45, 1.12), 1.04, 0.84, 0.62), ((0, -1.05, 1.12), 0.86, 0.66, 0.5)], peau, n=10, phase=0.5, bruit=0.03)
        # queue : anneaux qui se recouvrent, puis éventail relevé à bord vert acide
        ligne = [(0.85, 1.0), (1.3, 0.98), (1.75, 0.95), (2.2, 1.0), (2.6, 1.16), (2.9, 1.45)]
        for k in range(5):
            (y0, z0), (y1, z1) = ligne[k], ligne[k + 1]
            r = 0.78 - 0.09 * k
            m.loft([((0, y0 - 0.18, z0), r * 0.84, r * 0.62), ((0, (y0 + y1) / 2, (z0 + z1) / 2), r * 1.0, r * 0.76), ((0, y1, z1), r * 1.06, r * 0.82, r * 0.7)],
                   lambda f: "clair" if f.h < -0.5 else "dos" if f.i == 1 and f.h > -0.1 else "corps", n=8, phase=0.5, debut="rien", fin="plat")
        for x in (-2, -1, 0, 1, 2):
            d = V((x * 0.42, 0.75 - abs(x) * 0.12, 0.85)).normalized()
            b = V((x * 0.14, 2.86, 1.4))
            m.loft([(b, 0.16, 0.09), (b + d * 0.6, 0.34, 0.1), (b + d * 1.05, 0.32, 0.07), (b + d * 1.28, 0.12, 0.04)], lambda f: "dos" if f.i == 0 else "clair" if f.i == 1 else "cristal", n=6,
                   debut="rien", fin="plat", cote=(1, 0, -x * 0.35))
        # géode de cristaux sur le dos : socle bleu nuit, prismes lavande à pointe vert acide
        p0, _ = m.surface((0, 0.15, 5), (0, 0, -1))
        m.loft([(p0 - V((0, 0, 0.2)), 0.85, 0.62), (p0 + V((0, 0, 0.1)), 0.68, 0.5)], "dos", n=8, debut="rien", fin="plat")
        for dx, dy, h, tilt, r in ((0, 0, 1.55, (0, 0.12, 1), 0.2), (0.32, 0.28, 1.15, (0.45, 0.2, 1), 0.17), (-0.32, 0.28, 1.25, (-0.45, 0.2, 1), 0.18),
                                   (0.38, -0.22, 0.95, (0.55, -0.3, 1), 0.16), (-0.38, -0.22, 1.0, (-0.55, -0.3, 1), 0.16), (0, 0.58, 0.85, (0, 0.75, 1), 0.15),
                                   (0.12, -0.45, 0.6, (0.2, -0.8, 1), 0.12)):
            b = p0 + V((dx, dy, 0.08))
            d = V(tilt).normalized()
            m.loft([(b - d * 0.2, r * 0.9, r * 0.9), (b + d * h * 0.55, r, r), (b + d * h, 0, 0)], lambda f: "cristal" if f.i == 1 else "clair", n=6, phase=0.5, debut="rien", fin="pointe")
        # trois coquillages rayés accrochés à la carapace, et des épines
        for x, y, tilt in ((0.78, 0.55, (0.7, 0.2, 1)), (-0.8, -0.1, (-0.7, 0.0, 1)), (0.8, -0.55, (0.6, -0.4, 1))):
            p, nrm = m.surface((x, y, 5), (0, 0, -1))
            d = (nrm + V(tilt).normalized() * 0.8).normalized()
            m.loft([(p - d * 0.08, 0.38, 0.38), (p + d * 0.14, 0.36, 0.36), (p + d * 0.3, 0.29, 0.29), (p + d * 0.45, 0.22, 0.22), (p + d * 0.58, 0.14, 0.14), (p + d * 0.7, 0, 0)],
                   lambda f: "clair" if f.i % 2 == 0 else "dos", n=8, debut="rien", fin="pointe", bruit=0.03)
        with m.miroir():
            for y in (-0.8, -0.25, 0.3, 0.85):
                p, nrm = m.surface((0.55, y, 5), (0, 0, -1))
                m.corne("dos", [p - nrm * 0.1, p + (nrm + V((0.6, 0, 0.2))).normalized() * 0.35, p + (nrm + V((1.0, 0.25, 0.1))).normalized() * 0.78], 0.15, n=4)
    # tête : face large, rostre, gueule ouverte à mâchoire séparée, yeux acides sur pédoncules
    haut = [((0, -0.95, 1.36), 0.8, 0.5), ((0, -1.45, 1.42), 0.8, 0.5, 0.3), ((0, -1.95, 1.34), 0.6, 0.38, 0.24), ((0, -2.3, 1.26), 0.4, 0.26, 0.18)]
    bas = [((0, -1.2, 0.98), 0.66, 0.12, 0.26), ((0, -1.65, 0.96), 0.55, 0.1, 0.23), ((0, -2.05, 0.98), 0.36, 0.08, 0.17)]
    gueule(m, haut, bas, (0, -1.2, 1.05), 0.5, lambda f: "bouche" if f.h < -0.62 and f.i else "dos" if f.h > 0.62 else "corps", lambda f: "bouche" if f.h > 0.62 else "corps",
           dents_haut=((0.95, 0.75, 0.3), (0.78, 0.9, 0.22), (0.6, 0.92, 0.2)), dents_bas=((0.95, 0.65, 0.26), (0.7, 0.85, 0.2), (0.5, 0.88, 0.18)), r_dent=0.1, art_bas="Tete", langue=None)
    m.pivot("Tete", (0, -1.05, 1.2))
    with m.art("Tete"):
        m.corne("dos", [(0, -1.5, 1.74), (0, -2.2, 1.9), (0, -2.85, 2.3)], 0.22, n=5)                                                   # rostre
        with m.miroir():
            m.loft([((0.4, -1.5, 1.55), 0.2, 0.2), ((0.56, -1.68, 1.92), 0.24, 0.24), ((0.58, -1.72, 2.05), 0.3, 0.3)], "corps", n=7, debut="rien", fin="rond")   # pédoncule
            m.oeil((0.6, -1.95, 2.05), (0.3, -0.95, 0.12), 0.32, 0.33, incl=0.34, iris="oeil", contour="dos", pupille="dos")
            m.loft([((0.22, -2.0, 2.2), 0.1, 0.08), ((0.6, -1.9, 2.4), 0.22, 0.12), ((1.0, -1.5, 2.45), 0.09, 0.08)], "dos", n=6, cote=(0, 1, 0))
            m.loft([(p, r, r) for p, r in (((0.34, -1.9, 1.5), 0.1), ((0.75, -2.35, 1.9), 0.08), ((1.4, -2.3, 2.7), 0.065), ((2.1, -1.5, 3.2), 0.05), ((2.75, -0.2, 3.3), 0.0))],
                   "dos", n=5, debut="rien", fin="pointe")                                                                              # antennes

    def pince(c, s, k, long):
        ep, co, po = V((s * 0.7, -0.95, 1.1)), V((s * 1.55, -1.3, 1.45)), V((s * 1.75, -1.9, 1.7))
        bras, main = "PinceBras" + c, "PinceMain" + c
        m.pivot(bras, ep)
        m.pivot(main, po)
        with m.art(bras):
            m.loft([(ep - V((s * 0.2, 0, 0)), 0.24, 0.24), (ep.lerp(co, 0.55), 0.33, 0.33), (co, 0.28, 0.28)], "corps", n=7, cote=(0, 1, 0), bruit=0.04)
            m.loft([(co, 0.26, 0.26), (co.lerp(po, 0.5), 0.37, 0.37), (po, 0.27, 0.27)], "corps", n=7, bruit=0.04)
            m.corne("corps", [co + V((s * 0.1, 0.1, 0.1)), co + V((s * 0.5, 0.15, 0.4))], 0.17, n=4)
            m.corne("corps", [co.lerp(po, 0.5) + V((s * 0.1, 0, 0.3)), co.lerp(po, 0.5) + V((s * 0.3, -0.1, 0.7))], 0.13, n=4)
        with m.art(main):
            d = V((s * 0.1, -0.92, 0.3)).normalized()
            lat = V((s, 0, 0))
            z = V((0, 0.3, 0.95)).normalized()

            def q(a, b, h):
                return po + (d * a * long + lat * b + z * h) * k
            m.loft([(q(-0.1, 0, 0), 0.25 * k, 0.25 * k), (q(0.35, 0, 0), 0.42 * k, 0.55 * k), (q(0.85, 0, -0.05), 0.44 * k, 0.66 * k), (q(1.15, 0, -0.2), 0.34 * k, 0.44 * k)],
                   lambda f: "clair" if f.h < -0.55 else "corps", n=8, phase=0.5, bruit=0.04)
            m.loft([(q(0.95, 0, -0.32), 0.3 * k, 0.32 * k), (q(1.45, 0, -0.42), 0.26 * k, 0.27 * k), (q(1.95, 0, -0.2), 0.15 * k, 0.16 * k), (q(2.25, 0, 0.1), 0, 0)],
                   lambda f: "cristal" if f.i >= 2 else "clair" if f.i == 1 else "corps", n=7, debut="rien", fin="pointe", bruit=0.03)
            m.loft([(q(0.85, 0, 0.42), 0.28 * k, 0.27 * k), (q(1.25, 0, 0.9), 0.28 * k, 0.27 * k), (q(1.75, 0, 0.96), 0.16 * k, 0.17 * k), (q(2.15, 0, 0.58), 0, 0)],
                   lambda f: "cristal" if f.i >= 2 else "clair" if f.i == 1 else "corps", n=7, debut="rien", fin="pointe", bruit=0.03)
            for a, h, sens, L in ((1.25, -0.2, 1, 0.26), (1.55, -0.17, 1, 0.22), (1.8, -0.12, 1, 0.18), (1.3, 0.66, -1, 0.24), (1.6, 0.74, -1, 0.2), (1.85, 0.7, -1, 0.17)):
                m.crocs("clair", [q(a, 0, h)], z * sens, L * k, 0.12 * k)
    pince("G", 1, 1.15, 1.0)
    pince("D", -1, 1.0, 0.95)
    with m.miroir():
        for n, y, dy in zip(("P1", "P2", "P3"), (-0.35, 0.1, 0.5), (-0.55, 0.0, 0.6)):
            h, g, p = V((0.75, y, 0.8)), V((1.5, y + dy * 0.5, 1.12)), V((2.0, y + dy * 1.1, 0.1))
            m.pivot2(n + "Cuisse", h)
            m.pivot2(n + "Tarse", g)
            with m.art(n + "CuisseG"):
                m.loft([(h - V((0.15, 0, 0)), 0.2, 0.2), (h.lerp(g, 0.5), 0.26, 0.26), (g, 0.19, 0.19)], "corps", n=6, cote=(0, 1, 0), bruit=0.04)
            with m.art(n + "TarseG"):
                m.loft([(g + (g - p) * 0.08, 0.21, 0.21), (g.lerp(p, 0.45), 0.25, 0.25), (p + V((0, 0, 0.14)), 0.17, 0.17)], "clair", n=6, fin="rond", cote=(0, 1, 0), bruit=0.04)
                m.griffe("clair", p + V((0.05, -0.05, 0.12)), (0.5, -0.7, -0.35), 0.4, 0.14, n=4, chute=0.2)
    return m
