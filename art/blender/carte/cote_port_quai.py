"""Lot 1, suite : quai modulaire, entrepôt à palan, grande grue à roues, chaîne du port et ses deux tours.

Modules de quai : largeur 24, profondeur 16, dessus à z = 12, mer du côté -Y. Eau haute vers z = 8,5, eau basse vers z = 3.
"""
import math

from mathutils import Vector

import cote_port_formes as F
import cote_port_mareval as M
from cote_port_outils import PI, TAU, lerp, rot

HQ = 12.0


# -- quai ------------------------------------------------------------------------------------------


def parement(a, x0, x1, z0, z1, y=0.0, fruit=0.06, rang=1.75, lg=3.4, p="Stone"):
    """Mur de gros blocs en relief (face -Y), légèrement en fruit : chaque bloc a son épaisseur."""
    H = z1 - z0
    a.face(p, [(x0, y - fruit * H, z0), (x1, y - fruit * H, z0), (x1, y, z1), (x0, y, z1)], (0, -1, 0))
    if not a.d:
        return
    n = max(1, round(H / rang))
    for i in range(n):
        u, v = lerp(z0, z1, i / n), lerp(z0, z1, (i + 1) / n)
        yy = y - fruit * (z1 - (u + v) / 2)
        m = max(1, round((x1 - x0) / lg))
        w, dec = (x1 - x0) / m, 0.5 * (i % 2)
        for k in range(m + (1 if dec else 0)):
            s, t = max(x0, x0 + (k - dec) * w), min(x1, x0 + (k + 1 - dec) * w)
            e = a.u(0.12, 0.42)
            a.boite(p, ((s + t) / 2, yy - e / 2 + 0.05, (u + v) / 2), (t - s - 0.12, e + 0.1, v - u - 0.12), rot(math.degrees(fruit)), j=0.04, sans="y+")


def dalles(a, x0, x1, y0, y1, z, pas=3.0, p="Stone"):
    """Dallage de quai : grandes dalles usées, à joints décalés."""
    if not a.d:
        a.face(p, [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], (0, 0, 1))
        return
    a.face(p, [(x0, y0, z - 0.2), (x1, y0, z - 0.2), (x1, y1, z - 0.2), (x0, y1, z - 0.2)], (0, 0, 1))
    n = max(1, round((y1 - y0) / pas))
    for i in range(n):
        v0, v1 = lerp(y0, y1, i / n), lerp(y0, y1, (i + 1) / n)
        m = max(1, round((x1 - x0) / (pas * 1.4)))
        w, dec = (x1 - x0) / m, 0.5 * (i % 2)
        for k in range(m + (1 if dec else 0)):
            s, t = max(x0, x0 + (k - dec) * w), min(x1, x0 + (k + 1 - dec) * w)
            dz = a.u(-0.05, 0.04)
            a.boite(p, ((s + t) / 2, (v0 + v1) / 2, z - 0.2 + dz), (t - s - 0.09, v1 - v0 - 0.09, 0.4), j=0.02, sans="z-", haut=(t - s - 0.2, v1 - v0 - 0.2))


def margelle(a, x0, x1, y, z, lg=4.0, p="Stone"):
    """Pierres de couronnement arrondies au bord du quai."""
    n = max(1, round((x1 - x0) / lg)) if a.d else 1
    for i in range(n):
        s, t = lerp(x0, x1, i / n) + 0.05, lerp(x0, x1, (i + 1) / n) - 0.05
        c = [(y + 1.5, z - 1.0), (y - 0.45, z - 1.0), (y - 0.45, z - 0.15), (y - 0.15, z + 0.12), (y + 1.5, z + 0.12)]
        dz = a.u(-0.04, 0.05) * a.d
        a.extrude(p, [(s, u, v + dz) for u, v in c], (t - s, 0, 0))


def bitte(a, x, y, z, e=1.0, corde=True):
    """Bitte d'amarrage en fonte, col creusé, cordage enroulé."""
    a.revol("Trim", (x, y, z), [(0.95 * e, 0), (0.95 * e, 0.25 * e), (0.62 * e, 0.4 * e), (0.5 * e, 1.3 * e), (0.95 * e, 1.75 * e), (0.95 * e, 2.05 * e), (0.55 * e, 2.4 * e), (0, 2.5 * e)], 12)
    if corde and a.d:
        pts = [(x + 0.68 * e * math.cos(k * 0.75), y + 0.68 * e * math.sin(k * 0.75), z + (0.5 + 0.03 * k) * e) for k in range(26)]
        a.tube("Rope", pts, 0.11, 4)


def anneau(a, x, y, z, r=0.62):
    a.boite("Trim", (x, y - 0.1, z + r), (0.5, 0.2, 0.5), sans="y+")
    a.tube("Trim", [(x + r * math.sin(TAU * k / 10), y - 0.28, z + r * math.cos(TAU * k / 10)) for k in range(10)], 0.1, 5, ferme=True)


def defense(a, x, y, z0, z1, r=0.6):
    """Pieu de défense en bois, tête cerclée, base verdie."""
    a.tube("Wood", [(x, y - 0.9, z0), (x + a.u(-.1, .1), y - 0.6, (z0 + z1) / 2), (x, y - 0.35, z1)], lambda t: r * (1.08 - 0.16 * t), 9)
    a.revol("Trim", (x, y - 0.38, z1 - 1.0), [(r * 1.0, 0), (r * 1.06, 0.05), (r * 1.06, 0.45), (r * 1.0, 0.5)], 9)


def marnage(a, x0, x1, y, n, zmax=7.6, fruit=0.06):
    """Algues et balanes sur la hauteur que la marée découvre."""
    F.algues(a, [(x, y - 0.32 - fruit * (HQ - z), z) for x, z in ((a.u(x0 + .3, x1 - .3), a.u(2.0, zmax)) for _ in range(n))], h=(0.9, 2.2), l=0.55)
    F.coquillages(a, [(x, y - 0.3 - fruit * (HQ - z), z) for x, z in ((a.u(x0 + .5, x1 - .5), a.u(0.6, zmax + 0.8)) for _ in range(n))], (0, -1, 0.05), p="Sail")


def flanc_quai(a, x, y0=-8, y1=8, s=1, z=HQ):
    a.face("Stone", [(x, y0 - 0.7, 0), (x, y1, 0), (x, y1, z), (x, y0, z)], (s, 0, 0))


def quai_droit(a):
    parement(a, -12, 12, 0, HQ - 0.9, -8)
    dalles(a, -12, 12, -6.6, 8, HQ)
    margelle(a, -12, 12, -8, HQ)
    for s in (-1, 1):
        flanc_quai(a, s * 12, s=s)
    a.face("Stone", [(-12, 8, 0), (12, 8, 0), (12, 8, HQ), (-12, 8, HQ)], (0, 1, 0))
    for x in (-9.5, 0, 9.5):
        defense(a, x, -8.2, 0, HQ + 0.9)
    for x in (-5, 5):
        bitte(a, x, -5.2, HQ, corde=x < 0)
        anneau(a, x, -8.45, 8.6)
    # échelle de fer
    for s in (-1, 1):
        a.poutre("Trim", (2.7 + s * 0.8, -8.95, 1), (2.7 + s * 0.8, -8.75, HQ + 0.2), 0.16, 0.16)
        a.tube("Trim", [(2.7 + s * 0.8, -8.75, HQ), (2.7 + s * 0.8, -8.5, HQ + 1.9), (2.7 + s * 0.8, -7.2, HQ + 1.9), (2.7 + s * 0.8, -6.8, HQ)], 0.11, 5)
    for i in range(11 if a.d else 4):
        z = 1.3 + i * (1.02 if a.d else 2.8)
        a.poutre("Trim", (1.9, -8.95 + 0.018 * z, z), (3.5, -8.95 + 0.018 * z, z), 0.14)
    marnage(a, -12, 12, -8, 34)
    F.glene(a, 8.4, -3.2, HQ + 0.05, 1.3, 4, 0.16)
    a.col((0, 0, HQ / 2), (24, 16, HQ))
    a.point("amarre", "amarre", -5, -8.5, HQ)


def quai_coin(a):
    """Angle saillant 16 x 16 : mer en -Y et en +X, tambour rond et borne-lanterne."""
    parement(a, -8, 4.5, 0, HQ - 0.9, -8)
    with a.at(0, 0, 0, rz=90):
        parement(a, -4.5, 8, 0, HQ - 0.9, -8)
    # tambour d'angle appareillé
    n = 12 if a.d else 6
    q = [(4.5 + 3.9 * math.cos(-PI / 2 + PI / 2 * i / n), -4.5 + 3.9 * math.sin(-PI / 2 + PI / 2 * i / n)) for i in range(n + 1)]
    for r_ in range(6 if a.d else 1):
        z0, z1 = (r_ * 1.85, r_ * 1.85 + 1.75) if a.d else (0, HQ - 0.9)
        e = a.u(0.0, 0.25) * a.d
        k = 1 + 0.03 * (6 - r_) / 6
        g = [[(4.5 + (x - 4.5) * k * (1 + e * .1), -4.5 + (y + 4.5) * k * (1 + e * .1), z) for x, y in q] for z in (z0, z1)]
        a.nappe("Stone", g, deux=False)
        if a.d:
            for i in range(n):
                p0, p1 = g[1][i], g[1][i + 1]
                a.face("Stone", [p0, p1, (4.5, -4.5, z1)], (0, 0, 1))
    top = [(-8, 8), (-8, -8)] + [(x * 1.03, y * 1.03) for x, y in q] + [(8, 8)]
    a.extrude("Stone", [(x, y, HQ - 0.95) for x, y in top], (0, 0, 0.75))
    dalles(a, -8, 6.6, -6.6, 8, HQ)
    for i in range(n):                                              # margelle courbe
        (x0, y0), (x1, y1) = q[i], q[i + 1]
        c = (4.5, -4.5)
        f = lambda x, y, k: (c[0] + (x - c[0]) * k, c[1] + (y - c[1]) * k)  # noqa: E731
        a.extrude("Stone", [(*f(x0, y0, 0.55), HQ - 0.6), (*f(x0, y0, 1.12), HQ - 0.6), (*f(x1, y1, 1.12), HQ - 0.6), (*f(x1, y1, 0.55), HQ - 0.6)], (0, 0, 0.72))
    a.face("Stone", [(4.5, -4.5, HQ + 0.1), (6.7, -4.5, HQ + 0.1), (6.1, -6.1, HQ + 0.1), (4.5, -6.7, HQ + 0.1)], (0, 0, 1))
    margelle(a, -8, 4.5, -8, HQ)
    with a.at(rz=90):
        margelle(a, -4.5, 8, -8, HQ)
    flanc_quai(a, -8, s=-1)
    a.face("Stone", [(-8, 8, 0), (8.6, 8, 0), (8, 8, HQ), (-8, 8, HQ)], (0, 1, 0))
    # borne-lanterne
    a.revol("Stone", (4.6, -4.6, HQ), [(1.5, 0), (1.5, 0.6), (1.1, 0.9), (0.85, 1.2), (0.75, 5.5), (1.15, 5.9), (1.15, 6.3), (0.4, 6.4)], 8, rot(0, 0, 22.5))
    a.tube("Trim", [(4.6, -4.6, HQ + 6.3), (4.6, -4.6, HQ + 11.4), (5.2, -5.2, HQ + 12.4), (6.0, -6.0, HQ + 12.2)], 0.16, 6)
    F.lanterne(a, 6.0, -6.0, HQ + 12.1, 1.35)
    bitte(a, -3.5, -5, HQ)
    bitte(a, 5, 3.5, HQ, corde=False)
    marnage(a, -8, 4, -8, 16)
    with a.at(rz=90):
        marnage(a, -4, 8, -8, 16)
        for x in (-2, 5):
            defense(a, x, -8.2, 0, HQ + 0.9)
    defense(a, -5.5, -8.2, 0, HQ + 0.9)
    a.col((0, 0, HQ / 2), (16, 16, HQ))


def quai_escalier(a):
    """Escalier d'embarquement creusé dans le quai, qui descend le long du mur jusqu'à la basse mer."""
    yr = -3.0                                                       # fond de l'encoche
    parement(a, -12, 12, 0, HQ - 0.9, yr, fruit=0)
    dalles(a, -12, 12, yr + 1.4, 8, HQ)
    margelle(a, -12, 12, yr, HQ)
    for s in (-1, 1):
        flanc_quai(a, s * 12, y0=yr, s=s)
    a.face("Stone", [(-12, 8, 0), (12, 8, 0), (12, 8, HQ), (-12, 8, HQ)], (0, 1, 0))
    n = 18 if a.d else 9                                            # marches de x = -8 (z 12) à x = 10 (z 3)
    x0, x1, zb = -8.0, 8.5, 2.4
    for i in range(n):
        u, v = lerp(x0, x1, i / n), lerp(x0, x1, (i + 1) / n)
        z = lerp(HQ, zb, (i + 1) / n)
        a.boite("Stone", ((u + v) / 2, (-8 + yr) / 2, z / 2), (v - u, 5.0, z), j=0.03 * a.d, sans="y+ z-")
        if a.d:
            a.boite("Stone", ((u + v) / 2, (-8.1 + yr) / 2, z - 0.1), (v - u + 0.16, 5.3, 0.24), j=0.02, sans="y+ z-")
    a.boite("Stone", (-10, -5.5, HQ / 2), (4, 5.0, HQ), sans="y+ z-")
    margelle(a, -12, -8, -8, HQ)
    dalles(a, -12, -8, -6.6, yr + 1.4, HQ)
    a.boite("Stone", (10.25, -5.5, zb / 2), (3.5, 5.0, zb), sans="y+ z-")
    a.boite("Stone", (10.25, -5.5, zb - 0.12), (3.7, 5.3, 0.3), j=0.03 * a.d, sans="z- y+")
    # main courante de corde dans des anneaux
    for i in range(6 if a.d else 3):
        t = i / (5 if a.d else 2)
        x, z = lerp(x0, x1, t), lerp(HQ, zb, t) + 3.4
        if z < HQ - 0.8:
            a.boite("Trim", (x, yr - 0.15, z), (0.35, 0.3, 0.5), sans="y+")
    F.corde(a, (-3.2, yr - 0.5, 12.0), (8.5, yr - 0.5, 5.8), 0.3, 0.16)
    a.poutre("Wood", (-8.4, -7.6, HQ), (-8.4, -7.6, HQ + 4.2), 0.7, 0.7, ch=0.12)
    a.revol("Trim", (-8.4, -7.6, HQ + 4.2), [(0.45, 0), (0.5, 0.15), (0.2, 0.5), (0, 0.6)], 6)
    F.potence(a, 9.8, yr - 0.1, HQ + 0.2 - 1.6, lg=2.0)
    anneau(a, 10.6, yr - 0.4, 6)
    bitte(a, -3, 1.4, HQ)
    F.algues(a, [(a.u(-1, 11.5), -8.2, a.u(1.0, 3.6)) for _ in range(20)], h=(0.8, 1.8), l=0.55)
    F.algues(a, [(a.u(4, 11.8), yr - 0.45, a.u(3.5, 7.5)) for _ in range(12)], h=(0.8, 1.8), l=0.5)
    F.coquillages(a, [(a.u(-6, 11.5), -8.06, a.u(0.4, 2.2)) for _ in range(26)], (0, -1, 0), p="Sail")
    a.col((0, 2.5, HQ / 2), (24, 11, HQ))
    a.col((-10, -5.5, HQ / 2), (4, 5, HQ))
    a.col((10.25, -5.5, zb / 2), (3.5, 5, zb))
    a.rampe((x1, -5.5, zb), (x0, -5.5, HQ), 5.0, 1.0)


def cale(a):
    """Cale de halage : pente pavée de 24 x 40 vers -Y, rails de bois, cabestan en haut."""
    L0, L1 = -32.0, 8.0                                             # bas (z 0) -> haut (z 12)
    ys = -4.0

    def z(y):
        return HQ if y > ys else max(0.0, HQ * (y - L0) / (ys - L0))
    dalles(a, -12, 12, ys, 8, HQ)
    n, m = (14, 7) if a.d else (1, 1)
    pe = math.degrees(math.atan2(HQ, ys - L0))
    a.solide("Stone", [(-10.4, L0, 0), (10.4, L0, 0), (10.4, ys, HQ - .3), (-10.4, ys, HQ - .3), (-10.4, L0, 0), (10.4, L0, 0), (10.4, ys, 0), (-10.4, ys, 0)], [(0, 1, 2, 3)])
    a.face("Stone", [(-10.4, L0 + .2, 0.05), (10.4, L0 + .2, 0.05), (10.4, ys, HQ), (-10.4, ys, HQ)], (0, -0.4, 1))
    if a.d:
        for i in range(n):
            u, v = lerp(L0, ys, i / n), lerp(L0, ys, (i + 1) / n)
            for k in range(m):
                x = -10.4 + 20.8 * (k + 0.5 + (0.5 if i % 2 else 0)) / (m + 0.5)
                a.boite("Stone", (x, (u + v) / 2, (z(u) + z(v)) / 2 + 0.02), (20.8 / (m + .5) - 0.12, (v - u) / math.cos(math.radians(pe)) - 0.12, 0.45), rot(pe), j=0.05, sans="z-")
    for s in (-1, 1):                                               # joues de la cale
        with a.at(s * 11.2, 0, 0):
            c = [(8, 0), (L0 - 0.5, 0), (L0 - 0.5, 1.3), (ys, HQ + 0.6), (ys + 1.5, HQ + 0.6), (ys + 1.5, HQ), (8, HQ)]
            a.extrude("Stone", [(-0.8, u, v) for u, v in c], (1.6, 0, 0))
            for i in range(8 if a.d else 0):
                u, v = lerp(L0, ys, i / 8), lerp(L0, ys, (i + 1) / 8)
                a.boite("Stone", (0, (u + v) / 2, (lerp(1.3, HQ + .6, i / 8) + lerp(1.3, HQ + .6, (i + 1) / 8)) / 2 + 0.1), (2.0, (v - u) * 1.06, 0.55), rot(math.degrees(math.atan2(HQ - .7, ys - L0))), j=0.05)
    for x in (-4, 4):                                               # rails suiffés et traverses
        a.poutre("Wood", (x, L0 + 0.5, 0.75), (x, ys + 3, HQ + 1.4), 0.9, 0.9, ch=0.14)
    for i in range(10 if a.d else 4):
        y = lerp(L0 + 1.5, ys, i / (9 if a.d else 3))
        a.boite("Wood", (0, y, z(y) + 0.45), (11, 1.0, 0.6), rot(pe), j=0.05 * a.d)
    # cabestan à barres
    a.revol("Wood", (0, 4.2, HQ), [(1.7, 0), (1.7, 0.4), (1.15, 0.7), (0.95, 2.4), (1.25, 3.2), (1.35, 3.3), (1.35, 4.1), (0.8, 4.4), (0, 4.5)], 12, mod=(lambda t, zz: 1 - 0.09 * (round(t / TAU * 12) % 2) * (0.6 < zz < 3)) if a.d else None)
    for k in range(4 if a.d else 2):
        c, s = math.cos(k * PI / 4 + .3), math.sin(k * PI / 4 + .3)
        a.poutre("Wood", (-4.0 * c, 4.2 - 4.0 * s, HQ + 3.7), (4.0 * c, 4.2 + 4.0 * s, HQ + 3.7), 0.36)
    a.tube("Rope", [(1.05 * math.cos(k * 0.7), 4.2 + 1.05 * math.sin(k * .7), HQ + 1.0 + 0.045 * k) for k in range(30)] + [(1.0, 1, HQ + 1.6), (0.6, -6, HQ + 0.2), (0, -22, z(-22) + 1.2)], 0.17, 5)
    F.algues(a, [(a.u(-9.8, 9.8), y, z(y) + 0.35) for y in (a.u(L0 + 1, L0 + 17) for _ in range(34))], h=(0.5, 1.3), l=0.6, vers=(0, -1, 0))
    F.coquillages(a, [(s * 10.3, y, z(y) + a.u(0.3, 1.0)) for s in (-1, 1) for y in (a.u(L0 + 1, L0 + 16) for _ in range(8))], (0, 0, 1), p="Sail")
    a.face("Stone", [(-12, 8, 0), (12, 8, 0), (12, 8, HQ), (-12, 8, HQ)], (0, 1, 0))
    a.col((0, 2, HQ / 2), (24, 12, HQ))
    a.rampe((0, L0, 0), (0, ys, HQ), 20.8, 1.5)
    for s in (-1, 1):
        a.rampe((s * 11.2, L0, 1.3), (s * 11.2, ys, HQ + 0.6), 1.6, 3)
    a.col((0, 4.2, HQ + 2.2), (2.8, 2.8, 4.4))


# -- entrepôt ----------------------------------------------------------------------------------------


def entrepot(a):
    """Entrepôt de négoce : trois portes hautes superposées sous une guérite de levage, arcade de chargement."""
    w, p2 = 44, 17
    ar = [dict(t="arche", x=x, z=0.3, l=8.4, h=7.4, arc=4.0) for x in (-14.5, 0, 14.5)]
    hautes = lambda z, v=(-17.6, -11.4, 11.4, 17.6): [M.V(x, z, 3.0, 4.6, arc=1.1) for x in v]  # noqa: E731
    z1, z2, z3, zt = 16, 30, 43, 43
    mur = [(0, 16, "pierre", ar), (16, 14, "pierre", hautes(4.4)), (30, 13, "pierre", hautes(3.8))]
    for z, h, fi, b in mur:
        with a.at(0, 0, 0):
            tr = [*b]
            if z:
                tr.append(dict(t="porte", x=0, z=0.8, l=6.0, h=7.6, arc=1.6, tour="Stone", marche=False, pp="Accent"))
            M.facade(a, w, z, h, -p2, fi, tr)
        for s in (-1, 1):                                           # longs pans : contreforts et baies
            with a.at(0, 0, 0, rz=s * 90):
                b2 = [M.V(x, z + 4.4, 2.8, 5, arc=1.0, **({} if a.d else {})) for x in (-9, 0, 9)] if z else []
                a.mur("Stone", -p2, p2, z + h, 0.9, M.trous(b2), z0=z, y=-w / 2, dos=False, dessus=False, bouts=False)
                for q in b2:
                    M.baie(a, q, -w / 2, "Glow")
        with a.at(rz=180):
            b2 = [M.V(x, z + 4.4, 3, 5, arc=1.0) for x in (-14, -5, 5, 14)] if z else [dict(t="arche", x=0, z=0.3, l=9, h=8, arc=3.6)]
            a.mur("Stone", -w / 2, w / 2, z + h, 0.9, M.trous(b2), z0=z, y=-p2, dos=False, dessus=False, bouts=False)
            for q in b2:
                M.baie(a, q, -p2, "Glow")
    a.boite("Stone", (0, 0, 0.15), (w - 1, 2 * p2 - 1, 0.3), sans="z-")
    # grandes portes à deux vantaux dans les arcades
    for x in (-14.5, 0, 14.5):
        for (yy, s_) in ((-p2 + 0.6, 1),) + (((p2 - 0.6, -1),) if x == 0 else ()):
            with a.at(x if s_ > 0 else 0, yy, 0.3, rz=0 if s_ > 0 else 180):
                n = 8 if a.d else 1
                for i in range(n):
                    lg = 8.4 if s_ > 0 else 9
                    xm = -lg / 2 + lg * (i + 0.5) / n
                    hh = 7.2 + 3.9 * (math.sqrt(max(0, 1 - (xm / (lg / 2)) ** 2)) if a.d else 1)
                    a.boite("Accent", (xm, 0, hh / 2), (lg / n - 0.07, 0.4, hh), j=0.03 * a.d, sans="z-")
                if a.d:
                    for s in (-1, 1):
                        for z in (1.4, 6.4):
                            a.boite("Trim", (s * 2.2, -0.28, z), (3.7, 0.16, 0.45), sans="y+")
                        a.poutre("Wood", (s * 0.5, -0.28, 1.7), (s * 3.9, -0.28, 6.0), 0.5, 0.2, haut=(0, 1, 0))
                    a.boite("Trim", (0, -0.45, 4), (3.0, 0.3, 0.5))
        if a.d:
            pin, pex = F.arc_pts(x - 4.2, x + 4.2, 7.7, 4, 9), F.arc_pts(x - 5.7, x + 5.7, 7.7, 5.7, 9)
            for i in range(9):
                q = [pin[i], pin[i + 1], pex[i + 1], pex[i]]
                a.extrude("Stone", [(u, -p2, v) for u, v in q], (0, -0.4 - (0.35 if i == 4 else 0.12 * (i % 2)), 0), (False, True))
    M.socle(a, w, -p2, 2.6, sauf=((-18.8, -10.2), (-4.3, 4.3), (10.2, 18.8)))
    # contreforts à glacis
    for x in (-21.2, -7.3, 7.3, 21.2):
        a.solide("Stone", [(x - 1.1, -p2 - 1.6, 0), (x + 1.1, -p2 - 1.6, 0), (x + 1.1, -p2, 0), (x - 1.1, -p2, 0), (x - .9, -p2 - .5, 29), (x + .9, -p2 - .5, 29), (x + .9, -p2, 31), (x - .9, -p2, 31)],
                 [(0, 1, 5, 4), (1, 2, 6, 5), (3, 0, 4, 7), (4, 5, 6, 7)])
        if a.d:
            for i in range(9):
                z = 1.6 + i * 3.0
                a.boite("Stone", (x, -p2 - lerp(1.7, .6, z / 29) / 2 - 0.12, z), (2.4 + a.u(0, .3), lerp(1.7, .6, z / 29) + 0.2, 1.3), j=0.05, sans="y+")
    for z in (16, 30):
        M.bandeau(a, w, z, -p2)
        F.tirants(a, [(-14.5, z + 0.1), (14.5, z + 0.1)], -p2 - 0.5, p="Trim", s=1.3)
    # pignon et toit
    g = [(-22, 43), (-22, 45), (-18, 45), (-18, 49.4), (-13, 49.4), (-13, 54.4), (-8, 54.4), (-8, 59.4), (-4, 59.4), (-4, 63), (4, 63), (4, 59.4), (8, 59.4), (8, 54.4), (13, 54.4), (13, 49.4), (18, 49.4), (18, 45), (22, 45), (22, 43)]
    b = [M.V(-9, 45.4, 3, 4.6, arc=1.2), M.V(9, 45.4, 3, 4.6, arc=1.2)]
    a.mur("Stone", -22, 22, g, 1.2, M.trous(b + [dict(t="p", x=0, z=43.8, l=6, h=7.6, arc=1.6)]), z0=43, y=-p2, bouts=False)
    a.redents("Stone", g, 1.2, -p2)
    for (u0, v0), (u1, v1) in zip(g, g[1:]):
        if u1 - u0 > 0.1:
            a.boite("Stone", ((u0 + u1) / 2, -p2 + 0.6, v0 + 0.25), (u1 - u0 + 0.5, 1.9, 0.55), j=0.03 * a.d)
    for q in b:
        M.baie(a, q, -p2, "Glow")
    F.porte(a, 0, 43.8, 6, 7.6, 1.6, y=-p2, pp="Accent", tour="Stone", marche=False)
    M.toit_pignon(a, w, -p2 + 1.2, p2 + 0.4, [(-22, 43), (0, 61.4)], rang=1.7, larg=1.9)
    with a.at(rz=180):
        a.mur("Stone", -22, 22, [(-22, 43), (0, 61.2), (22, 43)], 0.9, [], z0=43, y=-p2, dos=False, dessus=False, bouts=False)
    # guérite de levage : charpente couverte, tambour, poulies, charge
    y = -p2
    for s in (-1, 1):
        a.poutre("Wood", (s * 4.0, y, 53.4), (s * 4.0, y - 6.5, 53.4), 0.9, 1.1, ch=0.14)
        a.poutre("Wood", (s * 4.0, y, 47.6), (s * 4.0, y - 5.4, 53.0), 0.7, 0.8, ch=0.1)
        a.poutre("Wood", (s * 4.0, y - 5.9, 53.4), (s * 4.0, y - 5.9, 59.4), 0.7, 0.7, ch=0.1)
        a.poutre("Wood", (s * 4.0, y - 0.3, 53.4), (s * 4.0, y - 0.3, 59.4), 0.7, 0.7)
        a.pan("Roof", *(((5.2, y - 7.4, 58.9), (5.2, y + 4, 58.9), (0, y + 4, 64.6), (0, y - 7.4, 64.6)) if s > 0 else ((-5.2, y + 4, 58.9), (-5.2, y - 7.4, 58.9), (0, y - 7.4, 64.6), (0, y + 4, 64.6))), rang=1.3, larg=1.5, sous=0.3)
        if a.d:
            for i in range(5):
                a.boite("Wood", (s * 4.0, y - 0.9 - i * 1.05, 55.2), (0.25, 0.95, 3.2), j=0.03)
    a.poutre("Accent", (0, y - 7.5, 64.8), (0, y + 4, 64.8), 0.9, 0.5, ch=0.15)
    F.planches(a, "Wood", -4.4, 4.4, y - 6.6, y, 54.2, 1.0, 0.35, sens="x", sans="")
    a.revol("Wood", (-3.6, y - 3.6, 57), [(0.8, 0), (0.8, 7.2)], 10, rot(0, 90))
    a.tube("Rope", [(-1.6 + 0.12 * k, y - 3.6 + 0.95 * math.cos(k * .8), 57 + 0.95 * math.sin(k * .8)) for k in range(28 if a.d else 8)], 0.13, 4)
    a.poutre("Wood", (0, y - 2, 58.6), (0, y - 9.4, 58.6), 0.9, 1.1, ch=0.14)
    F.poulie(a, 0, y - 8.6, 57.1, 0.8)
    for d in (-0.45, 0.45):
        a.tube("Rope", [(d, y - 8.6, 57.1), (d * 0.3, y - 8.6, 26.5)], 0.1, 4)
    F.croc(a, 0, y - 8.6, 26.8, 1.3)
    with a.at(0, y - 8.6, 18.0, rz=18):
        F.caisse(a, 0, 0, 0, (4.4, 3.4, 3.0))
        F.caisse(a, 0.4, 0.2, 3.05, (2.8, 2.4, 2.2), rz=12)
        for s in (-1, 1):
            a.tube("Rope", [(s * 2.3, 0, 0), (s * 2.3, 0, 3), (0, 0, 7.4)], 0.09, 4)
    # quai de chargement et vie
    for x in (-7.3, 7.3):
        F.potence(a, x, -p2 - 1.2, 13.4, lg=2.8, e=1.25)
    F.tonneau(a, 19.6, -p2 - 3.2, 0)
    F.tonneau(a, 16.9, -p2 - 3.8, 0, 1.1, 2.9)
    F.tonneau(a, 18.6, -p2 - 6.2, 0, 1.15, 3.0, couche=70)
    F.caisse(a, -19, -p2 - 3.4, 0, (3, 3, 2.8), 8)
    F.caisse(a, -18.6, -p2 - 3.2, 2.85, (2.3, 2.3, 2), 30)
    F.sac(a, -15.8, -p2 - 3.0, 0)
    F.sac(a, -14.6, -p2 - 4.4, 0, penche=-20, rz=40)
    a.moellons("Stone", -20, 20, 17, 42, -p2 - 0.05, 10, 0.16)
    a.col((0, 0, 21.5), (w, 2 * p2, 43))
    a.col((0, 0, 48), (30, 2 * p2, 12))


# -- grande grue --------------------------------------------------------------------------------------


def roue(a, x, y, z, r, l, rz=0.0, ray=8):
    """Roue de marche : deux jantes, rayons croisés, lattes. Axe suivant x."""
    n = 20 if a.d else 10
    with a.at(x, y, z, rz=rz):
        for s in (-1, 1):
            for rr, e in ((r, 0.55), (r * 0.86, 0.3)) if a.d else ((r, 0.55),):
                pts = [(s * l / 2, rr * math.cos(TAU * i / n), rr * math.sin(TAU * i / n)) for i in range(n)]
                for i in range(n):
                    a.poutre("Wood", pts[i], pts[(i + 1) % n], 0.4, e, haut=(1, 0, 0))
            for k in range(ray // 2):
                t = PI * k / (ray // 2) + 0.2
                a.poutre("Wood", (s * l / 2, -r * math.cos(t), -r * math.sin(t)), (s * l / 2, r * math.cos(t), r * math.sin(t)), 0.36, 0.5, haut=(1, 0, 0))
        for i in range(n * 2 if a.d else n):
            t = TAU * i / (n * 2 if a.d else n)
            c, s = math.cos(t), math.sin(t)
            a.boite("Wood", (0, r * 0.97 * c, r * 0.97 * s), (l, 0.18, 0.62 if a.d else 1.6), rot(math.degrees(t)), sans="x- x+")
        a.revol("Trim", (-l / 2 - 0.5, 0, 0), [(0.7, 0), (0.7, l + 1)], 10, rot(0, 90))


def grande_grue(a):
    """Grue de quai à deux roues de marche : socle de pierre, corps de charpente couvert d'ardoise, longue volée."""
    # tambour de pierre
    n = 16
    for i in range(6 if a.d else 1):
        z0, z1 = (i * 2.0, i * 2.0 + 1.9) if a.d else (0, 12)
        r = 9.6 - 0.12 * i + a.u(-.1, .1)
        a.revol("Stone", (0, 0, z0), [(r, 0), (r, z1 - z0 - 0.15), (r - 0.15, z1 - z0)], n, rot(0, 0, 11 * (i % 2)))
    a.revol("Stone", (0, 0, 12), [(10.4, 0), (10.6, 0.2), (10.6, 0.8), (10.2, 1.0)], n)
    a.mur("Stone", -3.2, 3.2, 11.4, 1.6, [(-2.3, 2.3, 0.3, 8.6, 1.6)], y=-10.4, dos=False)
    F.porte(a, 0, 0.3, 4.6, 8.3, 1.6, y=-10.4, prof=1.2, tour=None)
    # couronne tournante
    a.revol("Wood", (0, 0, 13), [(8.6, 0), (8.8, 0.2), (8.8, 1.2), (8.2, 1.5)], n)
    if a.d:
        for i in range(24):
            t = TAU * i / 24
            a.boite("Trim", (8.75 * math.cos(t), 8.75 * math.sin(t), 13.7), (0.5, 0.7, 0.8), rot(0, 0, math.degrees(t)))
    zb, zh, hx, hy = 14.5, 38.0, 6.0, 7.5
    # charpente : quatre poteaux, croix, planchers
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.poutre("Wood", (sx * hx, sy * hy, zb), (sx * hx * .92, sy * hy * .92, zh), 1.3, 1.3, ch=0.2)
        a.poutre("Wood", (sx * hx, -hy - 1, zb + 0.6), (sx * hx, hy + 1, zb + 0.6), 1.2, 1.4, ch=0.18)
        a.poutre("Wood", (sx * hx, -hy, 26), (sx * hx, hy, 26), 0.9, 1.1)
        for z0, z1 in ((15.5, 25.6), (26.4, 37.4)):
            a.poutre("Wood", (sx * hx, -hy, z0), (sx * hx * .96, hy, z1), 0.6, 0.8)
            a.poutre("Wood", (sx * hx, hy, z0), (sx * hx * .96, -hy, z1), 0.6, 0.8)
    for sy in (-1, 1):
        for z in (zb + 0.6, 26, 37.4):
            a.poutre("Wood", (-hx, sy * hy * .96, z), (hx, sy * hy * .96, z), 0.9, 1.1)
    F.planches(a, "Wood", -hx, hx, -hy, hy, 15.6, 1.2, 0.4, sans="")
    # corps haut habillé d'ardoise, percé de lucarnes éclairées
    for s, (l, d) in ((0, (hx, hy)), (90, (hy, hx)), (180, (hx, hy)), (270, (hy, hx))):
        with a.at(rz=s):
            t = [(-1.4, 1.4, 31.4, 35.0)] if s in (0, 90, 270) else []
            a.mur("Wood", -l, l, zh, 0.4, t, z0=28.0, y=-d, dos=False, dessus=False, bouts=False)
            if a.d:
                M.essentes(a, "Roof", -l, l, 28.0, zh, -d, [(-1.8, 1.8, 31, 35.4, 0)] if t else [], rang=1.3, larg=1.5)
            for q in t:
                F.fenetre(a, 0, 31.4, 2.8, 3.6, y=-d, prof=0.3, tour=None, appui="Wood", carreaux=(2, 2))
            a.face("Wood", [(-l, -d, 28), (l, -d, 28), (l * .9, 0, 28), (-l * .9, 0, 28)], (0, 0, -1))
    # toit en bâtière cassée
    for s in (-1, 1):
        for (x0, z0), (x1, z1) in (((7.4, 37.2), (4.6, 44.6)), ((4.6, 44.6), (0, 49.0))):
            q = [(s * x0, -9.4, z0), (s * x0, 9.4, z0), (s * x1, 9.4, z1), (s * x1, -9.4, z1)]
            a.pan("Roof", *(q if s > 0 else (q[1], q[0], q[3], q[2])), rang=1.3, larg=1.5, sous=0.35)
    for y in (-8.6, 8.6):
        a.extrude("Wood", [(-6.8, y, 37.4), (6.8, y, 37.4), (4.2, y, 44.2), (0, y, 48.4), (-4.2, y, 44.2)], (0, 0.4 if y < 0 else -0.4, 0))
        if a.d:
            for i in range(9):
                x = -6 + i * 1.5
                a.boite("Wood", (x, y * 1.03, (37.6 + min(48, 48.6 - abs(x) * 1.6)) / 2), (1.38, 0.22, min(48, 48.6 - abs(x) * 1.6) - 37.6), j=0.03)
    a.poutre("Accent", (0, -9.6, 49.2), (0, 9.6, 49.2), 1.2, 0.6, ch=0.2)
    a.revol("Accent", (0, 9.2, 49.4), [(0.6, 0), (0.3, 0.6), (0.6, 1.2), (0.1, 2), (0.06, 4.4), (0, 4.5)], 7)
    # roues de marche de part et d'autre, axe traversant
    for s in (-1, 1):
        roue(a, s * 8.4, 2.4, 22.0, 6.4, 2.6)
    a.poutre("Trim", (-10.4, 2.4, 22), (10.4, 2.4, 22), 0.7, 0.7, ch=0.15)
    a.revol("Wood", (-4.6, 2.4, 22), [(1.5, 0), (1.5, 0.3), (1.0, 0.4), (1.0, 8.8), (1.5, 8.9), (1.5, 9.2)], 12, rot(0, 90))
    a.tube("Rope", [(-3 + 0.24 * k, 2.4 + 1.15 * math.cos(k * .8), 22 + 1.15 * math.sin(k * .8)) for k in range(26 if a.d else 8)], 0.16, 4)
    # volée : deux longues poutres jumelles haubanées
    pied, tete = Vector((0, -6.0, 27.0)), Vector((0, -33.0, 62.0))
    for s in (-1, 1):
        a.poutre("Wood", pied + Vector((s * 2.6, 0, 0)), tete + Vector((s * 0.9, 0, 0)), 1.2, 1.6, ch=0.2, l2=0.9, h2=1.1)
    for i in range(1, 7 if a.d else 3):
        t = i / (7 if a.d else 3)
        q = pied.lerp(tete, t)
        e = lerp(2.6, 0.9, t)
        a.poutre("Wood", q + Vector((-e, 0, 0)), q + Vector((e, 0, 0)), 0.5, 0.6)
        if a.d and i < 6:
            q2, e2 = pied.lerp(tete, t + 1 / 7), lerp(2.6, 0.9, t + 1 / 7)
            a.poutre("Wood", q + Vector((-e, 0, 0)), q2 + Vector((e2, 0, 0)), 0.34)
    for t, y0, z0 in ((0.52, -7.4, 38.5), (0.98, 6.5, 48.6)):
        for s in (-1, 1):
            q = pied.lerp(tete, t) + Vector((s * lerp(2.6, .9, t), 0, 0.6))
            a.tube("Rope", [q, (s * 2.4, y0, z0)], 0.15, 5)
    for s in (-1, 1):
        a.poutre("Wood", (s * 3.4, -7.2, 27.5), (s * 2.0, *pied.lerp(tete, 0.36)[1:]), 0.8, 0.9)
    a.boite("Trim", tete + Vector((0, 0, 0)), (2.9, 1.6, 1.8), rot(-52))
    F.poulie(a, 0, -33.6, 61.0, 1.3, ax="x")
    F.poulie(a, 0, -33.6, 26.4, 1.0, ax="x")
    for d in (-0.7, 0, 0.7):
        a.tube("Rope", [(0, -33.6 + d, 61), (0, -33.6 + d * .8, 26.6)], 0.13, 4)
    a.tube("Rope", [(0, -33, 62.4), pied + Vector((0, 1, 2)), (0, 2.4, 23.2)], 0.15, 4)
    F.croc(a, 0, -33.6, 25.4, 1.9)
    with a.at(0, -33.6, 12.6, rz=25):                               # filet de tonneaux
        for x, y, z in ((-1.5, -0.8, 1), (1.5, -0.8, 1), (0, 1.5, 1), (0, 0, 4)):
            F.tonneau(a, x, y, z, 1.25, 3.0)
        for k in range(8 if a.d else 4):
            t = TAU * k / (8 if a.d else 4)
            c, s = math.cos(t), math.sin(t)
            a.tube("Rope", [(0, 0, 0.4), (2.4 * c, 2.4 * s, 0.6), (3.0 * c, 3.0 * s, 2.6), (2.0 * c, 2.0 * s, 6.4), (0, 0, 10.4)], 0.09, 4)
        for z, r in ((1.6, 2.9), (4.0, 2.75)):
            a.tube("Rope", [(r * math.cos(TAU * k / 12), r * math.sin(TAU * k / 12), z) for k in range(12)], 0.08, 4, ferme=True)
    # contrepoids et timon d'orientation à l'arrière
    a.boite("Stone", (0, 10.4, 17.6), (8, 3.4, 4.2), j=0.12 * a.d)
    for s in (-1, 1):
        a.poutre("Trim", (s * 2.6, 10.4, 15.3), (s * 2.6, 10.4, 20), 0.5, 3.7, haut=(0, 1, 0))
        a.poutre("Wood", (s * 4.8, 7, 15.6), (s * 1.0, 19.5, 5.2), 0.7, 0.8, ch=0.1)
    a.poutre("Wood", (-3.6, 19.3, 5.2), (3.6, 19.3, 5.2), 0.6)
    for x, y in ((-6.4, -8.9), (6.4, -8.9)):
        F.lanterne(a, x, y, 37.0, 1.35)
    for i in range(3):
        F.sac(a, 11.5 + i * 1.7, -4 + (i % 2) * 1.2, 0)
    F.glene(a, -12.6, -4.5, 0, 1.5, 4, 0.18)
    a.col((0, 0, 6.5), (17, 17, 13))
    a.col((0, 0, 27), (12, 15, 25))
    a.point("charge", "charge", 0, -33.6, 13)


# -- chaîne et tours -----------------------------------------------------------------------------------


def fut(a, r0, r1, z0, z1, ca=2.0, n=14, p="Stone", creux=0.12):
    """Fût de tour à assises en relief, blocs décalés."""
    nb = max(1, round((z1 - z0) / ca)) if a.d else 1
    for i in range(nb):
        u, v = lerp(z0, z1, i / nb), lerp(z0, z1, (i + 1) / nb)
        r, q = lerp(r0, r1, i / nb), lerp(r0, r1, (i + 1) / nb)
        d = a.u(-0.08, 0.08) * a.d
        a.revol(p, (0, 0, u), [(r + d, 0), (q + d, v - u - creux * a.d)] + ([(q + d - 0.14, v - u)] if a.d else []), n, rot(0, 0, (180 / n) * (i % 2)))
        if a.d and i % 2 == 0:                                      # blocs saillants
            for k in range(4):
                t = TAU * (k + a.u(0, .6)) / 4
                a.boite(p, ((r + .05) * math.cos(t), (r + .05) * math.sin(t), (u + v) / 2), (0.5, a.u(1.6, 2.8), (v - u) * 0.8), rot(0, 0, math.degrees(t)), j=0.06)


def meurtriere(a, t, r, z, h=4.0):
    with a.at(rz=math.degrees(t) + 90):
        a.boite("Stone", (0, -r - 0.1, z), (2.2, 0.7, h + 1.4), j=0.04 * a.d, sans="y+")
        a.boite("Glow", (0, -r - 0.42, z), (0.55, 0.1, h), sans="y+")
        a.boite("Stone", (0, -r - 0.62, z - h / 2 - 0.3), (2.6, 0.7, 0.4), sans="y+")


def base_tour(a, r):
    """Pied battu par la mer : empattement, algues, enrochements."""
    a.revol("Stone", (0, 0, 0), [(r + 2.6, 0), (r + 2.3, 2.2), (r + 1.0, 5.0), (r + 0.2, 6.4)], 14)
    if a.d:
        for i in range(20):
            t = TAU * i / 20 + a.u(-.1, .1)
            k = a.u(1.3, 2.4)
            a.boite("Stone", ((r + 3.0) * math.cos(t), (r + 3.0) * math.sin(t), k * 0.42), (k * 1.3, k * 1.1, k * 0.95), rot(a.u(-20, 20), a.u(-20, 20), a.u(0, 90)), j=k * 0.16)
    for i in range(30):
        t, z = a.u(0, TAU), a.u(1.5, 6.5)
        rr = r + lerp(2.45, 0.4, min(1, z / 6.4))
        F.algues(a, [(rr * math.cos(t), rr * math.sin(t), z)], h=(0.8, 1.8), l=0.55, vers=(math.cos(t), math.sin(t), 0)) if a.d or i % 3 == 0 else None


def chainon(a, p, d, haut, L=3.6, l=2.1, r=0.34):
    """Maillon à étai le long de d."""
    d = Vector(d).normalized()
    s = d.cross(Vector(haut)).normalized()
    n = 12 if a.d else 6
    pts = []
    for i in range(n):
        t = TAU * i / n
        c, q = math.cos(t), math.sin(t)
        pts.append(Vector(p) + d * (math.copysign(abs(c) ** 0.7, c) * L / 2) + s * (math.copysign(abs(q) ** 0.8, q) * l / 2))
    a.tube("Trim", pts, r, 6, ferme=True)
    if a.d:
        a.tube("Trim", [Vector(p) - s * l * .45, Vector(p) + s * l * .45], r * 0.7, 5)


def ligne_chaine(a, p0, p1, mou, L=3.6):
    p0, p1 = Vector(p0), Vector(p1)
    N = 60
    P = [p0.lerp(p1, i / N) - Vector((0, 0, mou * 4 * (i / N) * (1 - i / N))) for i in range(N + 1)]
    lg = sum((P[i + 1] - P[i]).length for i in range(N))
    pas = L * 0.72
    nb = max(1, round(lg / pas))
    ac, k = 0.0, 0
    for i in range(N):
        s = (P[i + 1] - P[i]).length
        while k < nb and ac + s >= (k + 0.5) * lg / nb:
            t = ((k + 0.5) * lg / nb - ac) / s
            chainon(a, P[i].lerp(P[i + 1], t), P[i + 1] - P[i], (0, 0, 1) if k % 2 else (0, 1, 0.001), L)
            k += 1
        ac += s


def chaine(a):
    """Travée de chaîne de 48 studs, posée sur des flotteurs de troncs ; origine = milieu, eau à z = 2."""
    z = 5.4
    ligne_chaine(a, (-24, 0, z), (24, 0, z), 0.0)
    for x in (-16, 0, 16):
        for dy in (-2.0, 0, 2.0):
            a.tube("Wood", [(x + dy, -6.6 + a.u(-.6, .6), 2.0), (x + dy, 0, 2.1), (x + dy, 6.6 + a.u(-.6, .6), 2.0)], lambda t: 1.05 - 0.15 * t, 9)
        for y in (-4.6, 4.6):
            a.poutre("Trim", (x - 3.2, y, 3.1), (x + 3.2, y, 3.1), 0.5, 0.3)
        a.boite("Wood", (x, 0, 3.6), (3.4, 2.6, 1.2), j=0.06 * a.d)
        F.algues(a, [(x + a.u(-3, 3), s * 6.4, 1.8) for s in (-1, 1) for _ in range(6)], h=(1.0, 1.8), l=0.5)
        F.coquillages(a, [(x + a.u(-3, 3), a.u(-6, 6), 3.05) for _ in range(12)], (0, 0, 1), p="Sail")
        a.col((x, 0, 2.2), (6.4, 13.4, 2.2))
    a.col((0, 0, z), (48, 1.6, 2.4))


def ecubier(a, r, z):
    """Bouche de la chaîne dans la tour, encadrée de fer, côté +X."""
    with a.at(rz=90):
        a.revol("Trim", (0, -r - 0.6, z), [(1.5, -0.6), (2.3, -0.6), (2.5, 0), (2.3, 0.7), (1.5, 0.5), (1.4, -0.4), (1.5, -0.6)], 14, rot(90))
        a.face("Trim", [(1.5 * math.cos(TAU * i / 12), -r - 0.3, z + 1.5 * math.sin(TAU * i / 12)) for i in range(12)], (0, -1, 0))


def tour_treuil(a):
    """Tour ouest : salle du treuil ouverte sur la passe, grand fanal au sommet."""
    r = 9.0
    base_tour(a, r)
    fut(a, r, r - 0.7, 6.2, 34)
    ecubier(a, r - 0.2, 14)
    ligne_chaine(a, (9.6, 0, 14), (22, 0, 5.4), 1.2)
    for t in (PI * 0.9, PI * 1.5, PI * 0.45):
        meurtriere(a, t, r - 0.45, 24)
    with a.at(0, 0, 0):
        a.mur("Stone", -3.6, 3.6, 17.5, 2.6, [(-2.3, 2.3, 6.5, 15.1, 1.4)], z0=2, y=-r - 0.9, dos=False)
        F.porte(a, 0, 6.5, 4.6, 8.6, 1.4, y=-r - 0.9, prof=1.0, enreg=True)
        a.boite("Stone", (0, -r - 3.2, 3.2), (7, 5, 6.4), j=0.05 * a.d)
        for i in range(5):
            a.boite("Stone", (-4.6 - i * 1.25, -r - 3.2, (5.2 - i * 1.15) / 2), (1.35, 4.4, 5.2 - i * 1.15), j=0.04 * a.d)
        F.potence(a, 3.2, -r - 0.8, 14.6)
    # encorbellement, salle du treuil à piliers
    F_ = 12
    a.revol("Stone", (0, 0, 34), [(r - 0.7, 0), (r + 1.3, 1.8), (r + 1.3, 3.0), (r + 0.6, 3.1)], F_ + 2)
    if a.d:
        for i in range(18):
            t = TAU * i / 18
            a.boite("Stone", ((r + .5) * math.cos(t), (r + .5) * math.sin(t), 34.6), (1.9, 0.8, 1.7), rot(0, 0, math.degrees(t)), j=0.04)
    zt = 37
    for i in range(8):
        t = TAU * (i + 0.5) / 8
        c, s = math.cos(t), math.sin(t)
        with a.at(c * (r - 0.2), s * (r - 0.2), zt, rz=math.degrees(t)):
            a.boite("Stone", (0, 0, 5.5), (1.9, 2.3, 11), j=0.05 * a.d, sans="z- z+")
            if a.d:
                for k in range(5):
                    a.boite("Stone", (0, 0, 1.2 + k * 2.2), (2.2, 2.6, 0.95), j=0.05)
        t2 = TAU * i / 8
        with a.at(math.cos(t2) * (r - 0.4), math.sin(t2) * (r - 0.4), zt, rz=math.degrees(t2) + 90):
            a.boite("Stone", (0, 0, 1.4), (6.0, 0.9, 2.8), j=0.04 * a.d, sans="z-")
            for q, (u, v) in enumerate(zip(F.arc_pts(-2.7, 2.7, 8.0, 2.4, 6 if a.d else 3), F.arc_pts(-2.7, 2.7, 8.0, 2.4, 6 if a.d else 3)[1:])):
                a.extrude("Stone", [(u[0], -0.7, u[1]), (v[0], -0.7, v[1]), (v[0], -0.7, 11.4), (u[0], -0.7, 11.4)], (0, 1.4, 0))
    a.revol("Stone", (0, 0, zt - 0.2), [(r + 0.6, 0), (r + 0.6, 0.3)], 14)
    # treuil : tambour vertical, chaîne enroulée, barres
    a.revol("Wood", (0, 0, zt), [(3.2, 0), (3.2, 0.8), (2.2, 1.1), (2.0, 5.2), (2.8, 6.0), (2.8, 6.8), (0, 7.0)], 12)
    for k in range(3 if a.d else 2):
        c, s = math.cos(k * PI / 3 + .5), math.sin(k * PI / 3 + .5)
        a.poutre("Wood", (-6.4 * c, -6.4 * s, zt + 5.6), (6.4 * c, 6.4 * s, zt + 5.6), 0.55, 0.55, ch=0.1)
    if a.d:
        for k in range(14):
            t = k * 0.95
            chainon(a, (2.75 * math.cos(t), 2.75 * math.sin(t), zt + 1.6 + k * 0.2), (-math.sin(t), math.cos(t), 0.1), (0, 0, 1) if k % 2 else (math.cos(t), math.sin(t), 0), 2.9, 1.6, 0.26)
    # toit de cuivre et fanal de port
    a.revol("Stone", (0, 0, zt + 11.2), [(r + 0.4, 0), (r + 1.2, 0.5), (r + 1.2, 1.2), (r + 0.8, 1.4)], 16)
    a.revol("Accent", (0, 0, zt + 12.4), [(r + 1.9, -0.3), (r + 2.0, 0), (r - 1.6, 3.2), (r - 4.2, 6.4), (3.4, 8.6), (3.4, 9.4)], 16, mod=(lambda t, z: 1 + 0.02 * (round(t / TAU * 16) % 2)) if a.d else None)
    zl = zt + 21.8
    a.revol("Glow", (0, 0, zl), [(1.6, 0), (2.4, 0.6), (2.4, 4.6), (1.8, 5.2)], 8)
    for i in range(8):
        t = TAU * i / 8
        a.poutre("Accent", (2.7 * math.cos(t), 2.7 * math.sin(t), zl - 0.2), (2.7 * math.cos(t), 2.7 * math.sin(t), zl + 5.2), 0.34)
    a.revol("Accent", (0, 0, zl + 5.0), [(3.3, 0), (3.4, 0.3), (2.4, 1.4), (1.0, 2.6), (0.4, 3.0), (0.7, 3.6), (0.12, 4.4), (0.1, 8.0), (0, 8.1)], 12)
    a.point("fanal_treuil", "feu", 0, -3.5, zl + 3, portee=60, couleur=[255, 176, 84])
    a.col((0, 0, zt / 2), (17, 17, zt))
    a.col((0, 0, zt + 13), (18, 18, 4))
    a.point("treuil", "interaction", 0, 0, zt)


def tour_cloche(a):
    """Tour est, plus ancienne : couronne à moitié tombée, charpente de cloche refaite en bois flotté."""
    r = 8.4
    base_tour(a, r)
    fut(a, r, r - 0.8, 6.2, 30, ca=2.2)
    with a.at(rz=180):
        ecubier(a, r - 0.2, 14)
        ligne_chaine(a, (9.0, 0, 14), (21.4, 0, 5.4), 1.2)
    for t in (PI * 0.3, PI * 1.5, PI * 1.15):
        meurtriere(a, t, r - 0.6, 21)
    a.mur("Stone", -3.4, 3.4, 13.2, 2.4, [(-2.3, 2.3, 2.4, 11.0, 1.2)], z0=0, y=-r - 1.6, dos=False)
    F.porte(a, 0, 2.4, 4.6, 8.6, 1.2, y=-r - 1.6, prof=1.0, enreg=True)
    for i in range(3):
        a.boite("Stone", (0, -r - 2.4 - i * 1.1, 1.1 - i * 0.36), (7 + i * .8, 1.8, 2.2 - i * 0.7), j=0.05 * a.d, sans="z-")
    F.potence(a, -3.0, -r - 1.5, 11.6)
    # couronne ruinée : créneaux intacts d'un côté, brèche de l'autre
    n = 16
    for i in range(n):
        t = TAU * i / n
        k = 0.5 + 0.5 * math.cos(t - PI * 1.35)                     # 1 = intact, 0 = brèche
        h = 1.2 + 6.4 * k ** 0.6 + (1.8 if i % 2 and k > 0.45 else 0) + a.u(-.4, .4)
        with a.at((r - 1.3) * math.cos(t), (r - 1.3) * math.sin(t), 30, rz=math.degrees(t)):
            a.boite("Stone", (0, 0, h / 2), (1.9, 2 * PI * (r - 1.3) / n + 0.15, h), j=0.10 * a.d, sans="" if a.loin else "z-")
            if a.d:
                for q in range(int(h / 1.7)):
                    a.boite("Stone", (0.15, a.u(-.3, .3), 0.8 + q * 1.7), (2.0, a.u(1.6, 2.6), 1.2), j=0.06)
    a.revol("Stone", (0, 0, 29.6), [(r - 0.8, 0), (r - 0.8, 0.6)], 14)
    # beffroi de bois et cloche de cuivre
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.poutre("Wood", (sx * 3.9, sy * 3.9, 30), (sx * 2.7, sy * 2.7, 45.5), 0.95, 0.95, ch=0.14)
        a.poutre("Wood", (sx * 3.5, -3.5, 35), (sx * 3.0, 3.1, 42), 0.5, 0.6)
        a.poutre("Wood", (sx * 3.5, 3.5, 35), (sx * 3.0, -3.1, 42), 0.5, 0.6)
        a.poutre("Wood", (sx * 2.9, -3.6, 43.6), (sx * 2.9, 3.6, 43.6), 0.7, 0.8)
        a.poutre("Wood", (-3.4, sx * 3.4, 36), (3.4, sx * 3.4, 36), 0.6, 0.7)
    a.poutre("Wood", (-3.6, 0, 44.4), (3.6, 0, 44.4), 0.9, 1.0, ch=0.14)
    a.revol("Accent", (0, 0, 37.6), [(2.3, 0), (2.5, 0.15), (2.35, 0.7), (1.8, 1.8), (1.55, 3.4), (1.35, 4.4), (0.8, 5.2), (0.35, 5.4), (0.35, 6.4)], 16)
    a.revol("Trim", (0, 0, 36.2), [(0.0, 0), (0.55, 0.3), (0.55, 0.8), (0.15, 1.2), (0.12, 3)], 8)
    a.tube("Rope", [(0, 0, 36.4), (0.3, -0.4, 33.6), (0, -1.2, 30.4)], 0.12, 4)
    for s in range(4):
        with a.at(rz=90 * s):
            a.pan("Roof", (-4.6, -4.6, 45.2), (4.6, -4.6, 45.2), (0, 0, 54), (0, 0, 54), 1.25, 1.5, sous=0.3)
            a.poutre("Accent", (-4.7, -4.7, 45.2), (0, 0, 54.2), 0.5, 0.4)
    a.revol("Accent", (0, 0, 53.8), [(0.6, 0), (0.35, 0.7), (0.7, 1.3), (0.1, 2.2), (0.08, 5), (0, 5.1)], 7)
    F.lanterne(a, 2.6, -3.9, 43.4, 1.3)
    a.col((0, 0, 15), (15.6, 15.6, 30))
    for i in range(8):
        t = TAU * i / 8
        if math.cos(t - PI * 1.35) > -0.5:
            a.col(((r - 1.3) * math.cos(t), (r - 1.3) * math.sin(t), 32.5), (1.9, 5.6, 5), rz=math.degrees(t))
    a.point("cloche", "interaction", 0, -2.4, 30.2)
