"""Selvent, lot 3 : l'enclos de clan (dépendance, priorité 1).

    sh tools/blender/file4.sh art/blender/carte/selvent_lot3.py -- [--vite]

Socle : selvent_lot1.py (lu, jamais modifié). Les autres entrées du manifeste sont conservées. Vu dans la planche cantelame_lot3.png.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import selvent_lot1 as S  # noqa: E402
from selvent_lot1 import ARGS, Vector, corde, piquet, selle_sur_treteau  # noqa: E402

S.MODELES.clear()
RX, RY, OUVERTURE = 20.0, 16.0, 8.0          # demi-axes de l'ovale et demi-largeur de l'entrée


def pt(a, z=0.0, k=0.0):
    """Point de l'ovale (angle en degrés, -90 = façade), décalé de k vers l'extérieur."""
    a = math.radians(a)
    n = Vector((math.cos(a) / RX, math.sin(a) / RY, 0)).normalized()
    return Vector((RX * math.cos(a), RY * math.sin(a), z)) + n * k


@S.modele("selvent_enclos_clan", "dependance", "Enclos ovale de branches tressées, ouvert en façade, râtelier à fourrage, piquet d'attache, auge et selle.", ouvert=True, maxi=14000)
def enclos(m):
    demi = math.degrees(math.asin(OUVERTURE / RX))
    a0, a1 = -90 + demi, 270 - demi
    n = {0: 46, 1: 23, 2: 12}[m.lod]
    angles = [a0 + (a1 - a0) * i / n for i in range(n + 1)]
    for i, a in enumerate(angles):                              # pieux, hauteurs inégales
        h = 7.0 if i in (0, n) else m.u(5.6, 6.5)
        r = .48 if i in (0, n) else .3
        m.cyl("Wood", tuple(pt(a, -1.2)), tuple(pt(a, h, m.u(-.2, .2))), r, r * .6, 6 if not m.lod else 4)
    rangs = {0: 9, 1: 4, 2: 2}[m.lod]
    for j in range(rangs):                                      # branches tressées : dedans, dehors
        z = .7 + j * (4.4 / max(1, rangs - 1))
        pts = [tuple(pt(a, z + m.u(-.18, .18), (.42 if (i + j) % 2 else -.42) if 0 < i < n else 0)) for i, a in enumerate(angles)]
        cle = ("WoodB", "Wood", "Sol")[j % 3]
        if m.lod:
            for p, q in zip(pts, pts[1:]):
                m.poutre(cle, p, q, .5, 4.4 / rangs * (.9 if m.lod == 2 else .6))
        else:
            m.tube(cle, pts, .24, 4)
    for i in range(0 if m.lod else 30):                         # brindilles en bataille au sommet
        a = m.u(a0 + 3, a1 - 3)
        m.poutre("WoodB", tuple(pt(a, 4.6)), tuple(pt(a + m.u(-4, 4), m.u(5.8, 6.8), m.u(-.6, .6))), .14, fin=.4)
    for i in range(24):                                         # collisions
        b, c = a0 + (a1 - a0) * i / 24, a0 + (a1 - a0) * (i + 1) / 24
        p, q = pt(b), pt(c)
        m.col((*((p + q) / 2).xy, 2.6), ((q - p).length + .3, 1.1, 5.6), math.degrees(math.atan2(q.y - p.y, q.x - p.x)))
    for a in (a0, a1):                                          # les deux poteaux d'entrée et leurs rubans
        p = pt(a)
        m.anneau("Corde", (p.x, p.y, 5.8), .5, .12, 9, 4)
        m.toile("Ruban", [(p.x, p.y - .55, 5.9), (p.x + .5, p.y - .7, 5.8), (p.x + .9, p.y - .8, 3.6), (p.x + .35, p.y - .75, 3.8)], [(0, 1, 2, 3)], .1)
    # râtelier à fourrage contre le fond
    for x in (-6.0, 0.0, 6.0):
        for y in (9.6, 12.4):
            m.poutre("Wood", (x, y, -.6), (x, y, 4.6 if y > 11 else 2.2), .4)
    m.poutre("WoodB", (-6.6, 9.4, 3.6), (6.6, 9.4, 3.6), .35), m.poutre("WoodB", (-6.6, 12.4, 4.6), (6.6, 12.4, 4.6), .35), m.poutre("WoodB", (-6.6, 11.0, 1.6), (6.6, 11.0, 1.6), .35)
    for i in range(13):
        x = -6.0 + i
        m.poutre("WoodB", (x, 11.0, 1.5), (x, 9.4, 3.7), .18)
    for i in range(70 if not m.lod else 8):
        x = m.u(-5.6, 5.6)
        m.poutre("Paille", (x, 11.2 + m.u(-.3, .5), 1.8 + m.u(0, .8)), (x + m.u(-.9, .9), 9.4 + m.u(-.6, 1.0), 3.0 + m.u(0, 1.4)), .14 if not m.lod else .9, fin=.5)
    m.col((0, 11.0, 2.3), (13.2, 3.4, 4.8))
    # piquet d'attache et longe
    m.cyl("Wood", (3.0, -1.0, -1.2), (3.0, -1.0, 3.6), .55, .42, 8), m.anneau("Trim", (3.0, -1.0, 2.8), .55, .12, 10, 4)
    m.col((3.0, -1.0, 1.8), (1.1, 1.1, 3.6))
    corde(m, (3.4, -1.0, 2.8), (7.4, -3.0, .25), .12, 1.0, n=8)
    if not m.lod:
        m.anneau("Corde", (7.9, -3.3, .2), .8, .14, 12, 4), m.anneau("Corde", (7.9, -3.3, .42), .6, .13, 12, 4)
    # auge de planches
    with m.a(-13.0, 1.0, 0, 80):
        for s in (-1, 1):
            m.bx("WoodB", -4.0, s * 1.0 - .2, .5, 8.0, .4, 1.4, .03), m.bx("WoodB", s * 4.0 - .2, -1.0, .5, .4, 2.0, 1.4, .03)
            m.poutre("Wood", (s * 3.0, -1.4, -.3), (s * 3.0, 1.4, .7), .4), m.poutre("Wood", (s * 3.0, 1.4, -.3), (s * 3.0, -1.4, .7), .4)
        m.bx("Wood", -4.0, -1.0, .5, 8.0, 2.0, .3), m.bx("Indigo", -3.8, -.8, .8, 7.6, 1.6, .7)
        m.col((0, 0, 1.0), (8.4, 2.4, 2.0))
    selle_sur_treteau(m, 13.0, 3.0, 0, 70), m.col((13.0, 3.0, 1.8), (3.6, 3.6, 3.6))
    for x, y in ((-7, -6), (8, 6), (-3, 5), (11, -7)):
        for i in range(26 if not m.lod else 0):
            a, r = m.u(0, 6.3), m.u(0, 2.2)
            q = Vector((x + r * math.cos(a), y + r * math.sin(a), .06 + m.u(0, .1)))
            m.poutre("Paille", tuple(q), tuple(q + Vector((m.u(-.8, .8), m.u(-.8, .8), m.u(0, .1)))), .14, .07)
    for x, y in ((-21.4, -5), (21.4, 6), (6, 17.3)):
        piquet(m, x, y, 30)
    m.point("entree", 0, -19.0, 0), m.point("piquet", 3.0, -4.0, 0), m.point("ratelier", 0, 7.0, 0)


if __name__ == "__main__":
    S.produire(None, 3, "--vite" in ARGS)
