"""Lot 2 : lieux uniques de la côte. Capitainerie et bureau du passeur, auberge du port, chantier naval, Sémaphore de Haut-Vent."""
import math

from mathutils import Vector

import cote_port_formes as F
import cote_port_mareval as M
import cote_port_meubles as B
import cote_port_quai as Q
from cote_port_mareval import V
from cote_port_outils import PI, TAU, lerp, rot

RZ = {"s": 0, "e": 90, "n": 180, "o": 270}


def bloc(a, cx, cy, lx, ly, z, h, baies, fini="pierre", visite=False, ep=0.9, col=False, dessus=False):
    """Étage rectangulaire à quatre murs. baies = {côté: [baies]} ; x d'une baie se lit le long du mur, vu du dehors."""
    p = {"pierre": "Stone", "chaux": "Wall", "ardoise": "Wall", "planches": "Wood"}[fini]
    for c, rz in RZ.items():
        l, d = (lx, ly) if c in "sn" else (ly, lx)
        with a.at(cx, cy, 0, rz=rz):
            bs = [{**b, "z": b["z"] + z} for b in baies.get(c, [])]
            tr = M.trous(bs)
            a.mur(p, -l / 2, l / 2, z + h, ep, tr, z0=z, y=-d / 2, dos=visite, dessus=dessus, bouts=False, joue="Stone" if fini in ("pierre", "chaux") else p)
            if a.d and fini == "ardoise":
                M.essentes(a, "Roof", -l / 2, l / 2, z, z + h, -d / 2, [(t[0] - .3, t[1] + .3, t[2] - .3, t[3] + .3, t[4]) for t in tr], rang=1.3, larg=1.5)
            if a.d and fini == "planches":
                M.bardage(a, "Wood", -l / 2, l / 2, z, z + h, -d / 2, tr, larg=1.5)
            for b in bs:
                M.baie(a, b, -d / 2, "Glass" if visite else "Glow")
            if col:
                murs_col(a, -l / 2, l / 2, -d / 2, z, h, ep, [t for t, b in zip(tr, bs) if b["t"] in ("porte", "arche")])


def murs_col(a, x0, x1, y, z, h, ep, portes):
    x = x0
    for t in sorted(portes):
        if t[0] - x > 0.1:
            a.col(((x + t[0]) / 2, y + ep / 2, z + h / 2), (t[0] - x, ep, h))
        ht = t[3] + (t[4] or 0) * 0.6
        a.col(((t[0] + t[1]) / 2, y + ep / 2, (ht + z + h) / 2), (t[1] - t[0], ep, z + h - ht))
        if t[2] - z > 0.05:
            a.col(((t[0] + t[1]) / 2, y + ep / 2, (z + t[2]) / 2), (t[1] - t[0], ep, t[2] - z))
        x = t[1]
    a.col(((x + x1) / 2, y + ep / 2, z + h / 2), (x1 - x, ep, h))


def plancher(a, x0, x1, y0, y1, z, trou=None, sens="y", ep=1.0, solives=6, sols="x"):
    """Plancher d'étage (dessus à z) avec trémie facultative (xa, xb, ya, yb) : planches, sous-face, poutres, collisions."""
    rs = [(x0, x1, y0, y1)]
    if trou:
        xa, xb, ya, yb = trou
        rs = [r for r in ((x0, xa, y0, y1), (xb, x1, y0, y1), (xa, xb, y0, ya), (xa, xb, yb, y1)) if r[1] - r[0] > 0.05 and r[3] - r[2] > 0.05]
        for q in ((xa, ya, xb, ya), (xa, yb, xb, yb), (xa, ya, xa, yb), (xb, ya, xb, yb)):
            a.poutre("Wood", (q[0], q[1], z - 0.6), (q[2], q[3], z - 0.6), 0.5, 1.1)
    for r in rs:
        F.planches(a, "Wood", *r, z, 1.4, 0.25, sens=sens)
        B.plafond(a, *r, z - ep / 2)
        a.col(((r[0] + r[1]) / 2, (r[2] + r[3]) / 2, z - ep / 2), (r[1] - r[0], r[3] - r[2], ep))
    if solives:
        L = (y1 - y0) if sols == "x" else (x1 - x0)
        for i in range(solives):
            t = (i + .5) / solives
            if sols == "x":
                y = y0 + L * t
                xs = [(x0, x1)] if not trou or not ya < y < yb else [(x0, xa), (xb, x1)]
                for u, v in xs:
                    if v - u > 1:
                        a.poutre("Wood", (u, y, z - ep / 2 - .6), (v, y, z - ep / 2 - .6), 0.9, 1.2, ch=.12)


def croupe(a, cx, cy, lx, ly, z, h, deb=1.2, rang=1.5, larg=1.8, faite="Accent"):
    """Toit à quatre pans (faîtage suivant x si lx > ly), arêtiers de cuivre."""
    X, Y = lx / 2 + deb, ly / 2 + deb
    f = max(0.0, X - Y)
    g = max(0.0, Y - X)
    A_, B_, C, D = (-X, -Y, z), (X, -Y, z), (X, Y, z), (-X, Y, z)
    P, R = ((-f, 0, z + h), (f, 0, z + h)) if lx >= ly else ((0, -g, z + h), (0, g, z + h))
    with a.at(cx, cy):
        if lx >= ly:
            pans = ((A_, B_, R, P), (B_, C, R, R), (C, D, P, R), (D, A_, P, P))
            ar = ((A_, P), (B_, R), (C, R), (D, P))
        else:
            pans = ((A_, B_, P, P), (B_, C, R, P), (C, D, R, R), (D, A_, P, R))
            ar = ((A_, P), (B_, P), (C, R), (D, R))
        for q in pans:
            a.pan("Roof", *q, rang, larg, sous=0.4)
        for u, v in ar:
            a.poutre(faite, Vector(u) + Vector((0, 0, .25)), Vector(v) + Vector((0, 0, .3)), 0.7, 0.4, haut=(0, 0, 1))
        a.poutre(faite, Vector(P) + Vector((-.3, 0, .35)), Vector(R) + Vector((.3, 0.01, .35)), 0.9, 0.6, ch=0.15)


def chaines(a, cx, cy, lx, ly, z, h, p="Stone", pas=1.5):
    """Pierres d'angle harpées aux quatre coins."""
    if not a.d:
        return
    n = max(1, round(h / pas))
    for sx in (-1, 1):
        for sy in (-1, 1):
            for i in range(n):
                u, v = (2.3, 1.4) if i % 2 else (1.4, 2.3)
                a.boite(p, (cx + sx * (lx / 2 - u / 2 + .16), cy + sy * (ly / 2 - v / 2 + .16), z + h * (i + .5) / n), (u, v, h / n - .1), j=.03, sans="z- z+")


def cordon(a, cx, cy, lx, ly, z, p="Stone", h=.7, s=.5):
    for c, rz in RZ.items():
        l, d = (lx, ly) if c in "sn" else (ly, lx)
        with a.at(cx, cy, 0, rz=rz):
            a.poutre(p, (-l / 2 - s, -d / 2 - s / 2 + .1, z), (l / 2 + s, -d / 2 - s / 2 + .1, z), s + .2, h, ch=.12)


# -- capitainerie ----------------------------------------------------------------------------------

CB = (-5, 0, 34, 26)            # corps : centre x, y, longueur, profondeur
CT = (17, -5, 12, 12)           # tour des marées
CESC = (-14.5, 7.4, 6.9, 12.1)  # trémie : x0, y0, x1, y1


def capitainerie(a):
    """Chaux et craie, tour des marées à grand cadran de cuivre, mât de pavillons. Deux portes : la capitainerie, et celle du passeur."""
    cx, cy, lx, ly = CB
    porte = dict(t="porte", x=-9, z=0.5, l=5.0, h=8.6, arc=1.6, enreg=True, angle=100)
    pp = dict(t="porte", x=9.5, z=0.5, l=4.4, h=8.6, angle=80, pp="Accent")
    g = lambda x, z=4, **k: V(x, z, 3.4, 5.8, arc=1.2, **k)  # noqa: E731
    bloc(a, cx, cy, lx, ly, 0, 15.5, {"s": [porte, g(-2.2), g(3.6), pp], "o": [g(-6), g(2)], "n": [g(-11), g(11)], "e": []}, "pierre", True, col=True)
    bloc(a, cx, cy, lx, ly, 15.5, 14.5, {"s": [g(x, 3.8, volets="Accent") for x in (-13, -6.5, 0, 6.5)], "o": [g(-6, 3.8, volets="Accent"), g(4, 3.8, volets="Accent")],
                                        "n": [g(-12, 5), g(12, 5)], "e": [g(8, 3.8)]}, "chaux", True, col=True)
    chaines(a, cx, cy, lx, ly, 16, 14)
    with a.at(cx, 0):
        M.socle(a, lx, -13, 2.4, sauf=((-11.5, -6.5), (7.3, 11.7)))
        M.bandeau(a, lx, 15.5, -13)
    cordon(a, cx, cy, lx, ly, 30, h=1.0, s=.9)
    croupe(a, cx, cy, lx, ly, 30.4, 14.5)
    for x in (-15, -5, 5):
        F.lucarne(a, x, -13.2, 31.4, 4.2, 5, 6.5, forme="cuivre")
    F.cheminee(a, -12, 5, 36, 14)
    F.cheminee(a, 3.5, 5, 36, 14, pots=3, l=3.4)
    # tour
    tx, ty, tl, _ = CT
    bs = {"s": [g(0, 5)], "e": [g(0, 5)]}
    bloc(a, tx, ty, tl, tl, 0, 17, bs, "pierre")
    bloc(a, tx, ty, tl, tl, 17, 17, {"s": [g(0, 5)], "e": [g(0, 5)], "n": [g(0, 6)]}, "pierre")
    bloc(a, tx, ty, tl, tl, 34, 14, {}, "chaux")
    chaines(a, tx, ty, tl, tl, 0, 48, pas=1.8)
    cordon(a, tx, ty, tl, tl, 17)
    cordon(a, tx, ty, tl, tl, 34)
    cordon(a, tx, ty, tl, tl, 48, h=1.2, s=1.1)
    for rz in (0, 90, 180, 270):                                    # quatre cadrans de marée
        with a.at(tx, ty, 41, rz=rz):
            y = -tl / 2
            if rz in (0, 90) or not a.d:
                a.revol("Glow", (0, y - .15, 0), [(3.6, 0), (3.6, .1), (0, .1)], 20, rot(90))
                a.revol("Accent", (0, y, 0), [(3.5, -.1), (4.4, -.1), (4.6, .3), (4.2, .6), (3.6, .4), (3.5, -.1)], 24, rot(90))
                if a.d:
                    for i in range(12):
                        t = TAU * i / 12
                        a.poutre("WoodB", (2.9 * math.sin(t), y - .28, 2.9 * math.cos(t)), (3.4 * math.sin(t), y - .28, 3.4 * math.cos(t)), .28 if i % 3 == 0 else .16, .1, haut=(0, 1, 0))
                    # la mer du cadran : vague de cuivre qui monte et descend
                    pts = [(-2.9 + 5.8 * i / 12, y - .3, -.9 + .28 * math.sin(i * 1.5)) for i in range(13)]
                    a.extrude("Accent", pts + [(2.0, y - .3, -2.7), (0, y - .3, -3.3), (-2.0, y - .3, -2.7)], (0, -.12, 0), (False, True))
                a.poutre("Trim", (0, y - .5, 0), (1.5, y - .5, 2.2), .4, .12, haut=(0, 1, 0), l2=.1)
                a.poutre("Trim", (0, y - .55, 0), (-1.0, y - .55, 1.1), .5, .12, haut=(0, 1, 0), l2=.16)
    # couronnement : balustrade, petit toit de cuivre, mât à vergue et pavillons
    with a.at(tx, ty):
        for rz in (0, 90, 180, 270):
            with a.at(rz=rz):
                F.garde_corps(a, (-6.6, -6.6, 48.6), (6.6, -6.6, 48.6), 3.2, "Accent", 1.3, col=False)
        a.boite("Stone", (0, 0, 48.6), (13, 13, .5), sans="z-")
        a.revol("Accent", (0, 0, 48.8), [(4.6, 0), (4.6, .5), (3.2, 2.6), (1.4, 5.0), (.9, 5.4), (.9, 6.2)], 8, rot(0, 0, 22.5))
        a.tube("Wood", [(0, 0, 54), (0, 0, 80)], lambda t: .55 - .3 * t, 8)
        a.poutre("Wood", (-6.5, -.4, 68), (6.5, -.4, 68), .4, .4, ch=.08)
        a.tube("Rope", [(-6.2, -.4, 68), (0, 0, 74.5), (6.2, -.4, 68)], .08, 4)
        for sx, sy in ((-6, -6), (6, -6), (6, 6), (-6, 6)):
            a.tube("Rope", [(sx, sy, 49), (0, 0, 70)], .1, 4)
        for i, (x, co) in enumerate(((-6, "Accent"), (-3.4, "Sail"), (3.4, "WoodB"), (6, "Accent"))):
            for k in range(2 if a.d else 1):
                z = 67 - k * 3.4
                gr = [[(x + u * 3.0, -.4 + .35 * math.sin(u * 5 + i + k) * u, z - v * 2.4 - .5 * u * u) for u in (0, .33, .66, 1)] for v in (0, 1)]
                a.nappe(("Accent", "Sail", "WoodB")[(i + k) % 3], gr)
        a.revol("Accent", (0, 0, 80), [(.3, 0), (.5, .4), (0, .9)], 7)
        a.col((0, 0, 24), (tl, tl, 48))
    a.col((cx, cy, 36), (lx - 6, ly - 6, 12))
    # la porte du passeur : lanterne à verre vert, banc, anneau à mules, enseigne
    F.potence(a, 7.6, -13, 12, e=1.2)
    F.enseigne(a, 1.4, -13, 13.4, lambda q: motif_barque(q))
    F.potence(a, -18.6, -13, 12)
    B.banc(a, -1.6, -14.6, 0, 5)
    for x in (12.4, 14.6):
        F.caisse(a, x, -12.6, 0, (2, 2, 1.9), 12 * x)
    F.tonneau(a, 16.8, -12.8, 0)
    # tableau des départs
    a.boite("Stone", (cx, cy, 0.22), (lx - 1.6, ly - 1.6, 0.44), sans="z-")
    a.col((cx, cy, 0.25), (lx, ly, 0.5))
    a.point("etal_passeur", "pnj", 5.4, -16, 0, regard="-Y")


def motif_barque(a, p="Accent"):
    a.extrude(p, [(-1.0, 0, -.1), (-.7, 0, -.55), (.6, 0, -.55), (1.05, 0, 0)], (0, -.14, 0), (False, True))
    a.extrude(p, [(-.05, 0, .05), (-.05, 0, 1.0), (.75, 0, .05)], (0, -.12, 0), (False, True))
    a.extrude(p, [(-.2, 0, .05), (-.2, 0, .8), (-.75, 0, .05)], (0, -.12, 0), (False, True))


def capitainerie_int(a):
    """Rez : salle des douanes à l'ouest, bureau du passeur à l'est (cloison, double fond). Étage : salle des cartes."""
    x0, x1, y0, y1 = -21.1, 11.1, -12.1, 12.1
    ex0, ey0, ex1, ey1 = CESC
    B.dallage(a, x0, x1, y0, y1, 0.5, 3.4)
    plancher(a, x0, x1, y0, y1, 15.5, (ex0, ex1, ey0, ey1))
    B.plafond(a, x0, x1, y0, y1, 29.8)
    B.solives(a, x0, x1, y0 + 1, y1 - 1, 29.8, 6)
    with a.at(ex0, (ey0 + ey1) / 2, 0, rz=-90):
        F.escalier(a, -2.3, 2.3, 0, .5, ex1 - ex0, 15.5, garde="d")
    F.garde_corps(a, (ex0, ey0 - .1, 15.5), (ex1, ey0 - .1, 15.5))
    F.garde_corps(a, (ex0 - .1, ey0, 15.5), (ex0 - .1, ey1, 15.5))
    # cloison du passeur : x = 1.2, porte à y = -4
    with a.at(1.2, 0, 0, rz=-90):
        t = [(1.6, 6.4, 0.5, 9.2, 0)]
        a.mur("Wood", -7.2, 12.1, 14.4, .4, t, z0=.5, y=0, dessus=False)
        M.bardage(a, "Wood", -7.2, 12.1, .5, 14.4, 0, t, 1.5, .14)
        murs_col(a, -7.2, 12.1, 0, .5, 14, .4, t)
    # salle des douanes : long comptoir, guichets grillagés, balance, casiers à courrier
    with a.at(-9.6, 1.6, 0.5):
        for i in range(10):
            a.boite("Wood", (-6.8 + i * 1.5, -1.0, 1.75), (1.42, .22, 3.3), j=.015)
            if i < 9:
                a.boite("Accent", (-6.05 + i * 1.5, -1.16, 1.9), (.18, .12, 2.6), sans="y+")
        a.boite("Wood", (0, 0, 3.6), (15.6, 2.7, .36), j=.02)
        a.poutre("Accent", (-7.7, -1.1, .3), (7.7, -1.1, .3), .3, .5)
        for x in (-7.6, -2.6, 2.6, 7.6):
            a.poutre("Wood", (x, .2, 3.7), (x, .2, 9.2), .4, .4, ch=.08)
        a.poutre("Wood", (-7.8, .2, 9.2), (7.8, .2, 9.2), .7, .7, ch=.12)
        for i in range(30):
            x = -7.4 + i * .51
            if not -1.4 < x < 1.4:
                a.poutre("Trim", (x, .2, 5.6), (x, .2, 9), .1)
        a.poutre("Trim", (-7.6, .2, 5.6), (-1.5, .2, 5.6), .16)
        a.poutre("Trim", (1.5, .2, 5.6), (7.6, .2, 5.6), .16)
        B.bougie(a, -4, -.4, 3.8)
        B.livres(a, 3.6, 5.4, .5, 3.8)
        a.boite("Sail", (-5.4, -.4, 3.83), (1.5, 1.1, .06), rot(0, 0, 9), sans="z-")
        a.boite("Sail", (4.6, -.6, 3.83), (1.3, 1.0, .06), rot(0, 0, -7), sans="z-")
        a.col((0, 0, 4.4), (15.6, 2.7, 8.8))
    with a.at(x0, 0, 0, rz=90):
        B.rayon(a, 9.8, -.8, .5, 4.4, 10, 1.4, 6, contenu="livres")
        B.carte_murale(a, -2, -.05, 7.4, 4.4, 3.6)
        B.banc(a, -9.4, -1.0, .5, 4.4)
    B.tapis(a, -14, -7.4, .5, 6, 7)
    for i, (x, y) in enumerate(((-19, -10.4), (-18.6, -8.0), (-6, -10.8))):
        F.caisse(a, x, y, .5, (2.2, 2.2, 2), 15 * i)
    F.sac(a, -3.8, -10.8, .5)
    for x in (-15, -5):
        B.suspension(a, x, -5, 13.6, 3.2, 1.25)
    # bureau du passeur (Orsa Venn) : table de pilotage, hamac, sacoches, trappe entrouverte sous le tapis
    B.table(a, 6.6, -2.6, .5, 6, 3.4)
    B.chaise(a, 6.6, .0, .5)
    B.bougie(a, 4.4, -3.2, 4.0)
    a.boite("Sail", (6.8, -2.8, 4.03), (3.0, 2.0, .05), rot(0, 0, 4), sans="z-")
    a.tube("Accent", [(5.9, -2.6, 4.1), (6.4, -2.4, 4.5), (6.9, -2.7, 4.1)], .06, 4)
    B.bouteille(a, 8.6, -2.0, 4.0)
    B.bol(a, 8.9, -3.2, 4.0, .32)
    with a.at(x1, 0, 0, rz=-90):
        B.rayon(a, 0.4, -.8, .5, 6.4, 9.6, 1.4, 5)
        B.carte_murale(a, 8.2, -.05, 8, 4.6, 3.8)
    B.coffre(a, 9.6, 5.4, .5, rz=-90)
    a.boite("Wood", (4.6, 4.6, .56), (3.4, 3.4, .22), rot(0, -9), sans="z-")      # la trappe
    a.boite("WoodB", (4.6, 4.6, .52), (4.0, 4.0, .06), sans="z-")
    a.tube("Trim", [(5.6 + .3 * math.cos(TAU * i / 7), 4.6 + .3 * math.sin(TAU * i / 7), .98) for i in range(7)], .05, 4, ferme=True)
    g = [[(lerp(2.4, 10.6, u), lerp(-10.8, -8.6, v), 7.6 - 3.2 * math.sin(PI * u) - 1.0 * math.sin(PI * v) * math.sin(PI * u)) for v in (0, .25, .5, .75, 1)] for u in [i / 10 for i in range(11)]]
    a.nappe("Sail", g)                                              # hamac tendu devant la fenêtre
    for u in (0, 1):
        for v in range(5):
            a.tube("Rope", [g[-u][v], (1.4 if not u else 11.1, -9.7, 9.0)], .05, 3)
    B.suspension(a, 6.4, -2, 13.6, 3.8, 1.2)
    # étage : salle des cartes
    with a.at(-5, -2.4, 15.5):
        B.table(a, 0, 0, 0, 12, 6)
        a.boite("Sail", (0, 0, 3.54), (10.6, 5, .06), sans="z-")
        for i in range(3):                                          # la côte en relief
            pts = [(-4.6 + 9.2 * k / 12, -1.6 + i * 1.3 + .5 * math.sin(k * 1.1 + i), 3.6) for k in range(13)]
            a.tube("Wood" if i % 2 else "Accent", pts, .06, 3)
        for x, y, r in ((-3, .8, 20), (1.2, -.6, -30), (3.4, 1.0, 70), (-.4, 1.4, 120)):      # petits navires de plomb
            with a.at(x, y, 3.6, rz=r):
                a.extrude("Trim", [(-.4, .1, 0), (.3, .1, 0), (.5, .1, .22), (-.45, .1, .22)], (0, -.2, 0))
                a.extrude("Sail", [(-.1, 0, .25), (.25, 0, .25), (-.1, 0, .85)], (0, -.04, 0))
        B.bougie(a, 4.8, -1.9, 3.5)
        B.bougie(a, -4.9, 1.9, 3.5)
        for x, y, r in ((-3, -4.2, 180), (2.6, -4.3, 175), (0, 4.2, 5)):
            B.chaise(a, x, y, 0, r)
    B.tapis(a, -5, -2.4, 15.5, 17, 11)
    with a.at(x0, 0, 0, rz=90):
        B.rayon(a, -10, -.8, 15.5, 3.6, 9, 1.4, 5, contenu="livres")
        B.rayon(a, 10, -.8, 15.5, 3.8, 9, 1.4, 5, contenu="livres")
    with a.at(x1, 0, 0, rz=-90):
        B.cheminee_int(a, 0, 0, 15.5, 29.8, l=6, marmite=False)
    with a.at(0, y1, 0, rz=0):
        B.carte_murale(a, -3, -.05, 23, 9, 5)
    # longue-vue sur trépied devant la fenêtre
    for k in range(3):
        t = TAU * k / 3
        a.poutre("Wood", (-17.6 + 1.2 * math.cos(t), -8.6 + 1.2 * math.sin(t), 15.5), (-17.6, -8.6, 19.8), .18)
    a.tube("Accent", [(-17.8, -6.8, 19.5), (-17.6, -8.6, 20.0), (-17.4, -10.8, 20.5)], lambda t: .22 + .12 * t, 8)
    B.suspension(a, -9, -2.4, 29.2, 5, 1.3)
    B.suspension(a, -1, -2.4, 29.2, 5, 1.3)
    a.point("passeur_orsa_venn", "pnj", 6.6, 1.4, .5, regard="-Y")
    a.point("trappe", "interaction", 4.6, 4.6, .5)
    a.point("douanier", "pnj", -9.6, 4.2, .5, regard="-Y")
    a.point("capitaine_du_port", "pnj", -8.4, 3.0, 15.5, regard="-Y")


# -- auberge ------------------------------------------------------------------------------------------


def etrave(a, x, y, z, rz):
    """Demi-proue de navire encastrée dans l'angle, beaupré, mouette sculptée et fanal : l'enseigne de l'auberge."""
    with a.at(x, y, z, rz=rz):                                      # l'avant pointe vers -Y
        n, m = (7, 8) if a.d else (3, 4)

        def P(u, v, s):                                             # u : bas -> haut, v : arrière -> étrave
            l = (1.4 + 3.6 * u ** .7) * (1 - v ** 2.2)
            return (s * l, -1 - v * (5.5 + 5.0 * u ** 1.3), -7 + 12.5 * u + 1.3 * v * v * u)
        for s in (-1, 1):
            for i in range(n):
                for k in range(m):
                    q = [P(i / n, k / m, s), P(i / n, (k + 1) / m, s), P((i + 1) / n, (k + 1) / m, s), P((i + 1) / n, k / m, s)]
                    e = Vector((s * .14, -.05, 0))
                    q[0], q[1] = Vector(q[0]) + e, Vector(q[1]) + e
                    a.face("WoodB", q, (s, -.4, 0))
                    a.face("WoodB", [q[0], q[1], q[1] - e, q[0] - e], (0, 0, -1))
            a.tube("Accent", [Vector(P(1, k / m, s)) + Vector((s * .1, 0, .1)) for k in range(m + 1)], .32, 5)
            a.tube("Accent", [Vector(P(.62, k / m, s)) + Vector((s * .2, 0, 0)) for k in range(m + 1)], .2, 5)
        a.face("Wood", [P(.9, k / m, 1) for k in range(m + 1)] + [P(.9, k / m, -1) for k in range(m - 1, -1, -1)], (0, 0, 1))
        a.tube("Wood", [Vector(P(u, 1, 1)) + Vector((0, -.2, 0)) for u in (0, .25, .5, .75, 1)], .4, 6)
        a.tube("Wood", [(0, -3, 4.6), (0, -11.5, 8.4), (0, -19.5, 11.6)], lambda t: .55 - .28 * t, 7)
        a.tube("Rope", [(0, -19.2, 11.6), (0, -10.6, 1.4)], .1, 4)
        # mouette aux ailes levées
        c = Vector((0, -11.6, 4.4))
        a.revol("Sail", c, [(0, -1.9), (.55, -1.3), (.9, -.2), (.75, .8), (.42, 1.4), (.5, 1.9), (.36, 2.3), (0, 2.5)], 9, rot(38))
        a.revol("Accent", c + Vector((0, -1.75, 1.7)), [(.2, 0), (.12, .5), (0, 1.0)], 6, rot(100))
        for s in (-1, 1):
            for k in range(6 if a.d else 3):
                t = k / 5
                b0 = c + Vector((s * .6, .2 + .2 * k, .5))
                a.poutre("Sail", b0, c + Vector((s * (3.9 - 1.4 * t), 1.5 + 2.4 * t, 4.6 - 2.6 * t)), .6, .12, haut=(0, 1, .2), l2=.25)
        F.lanterne(a, 0, -19.3, 11.4, 1.9)


AX, AY = 22.0, 14.0             # demi-dimensions de l'auberge


def auberge(a):
    """L'Ancre dormante : rez de craie, étage à pans de bois en encorbellement, grand toit percé de lucarnes, proue en enseigne."""
    g = lambda x, **k: V(x, 3.8, 4.6, 6.0, arc=1.4, carreaux=(3, 3), **k)  # noqa: E731
    pte = dict(t="porte", x=-3, z=.5, l=5.6, h=8.6, arc=1.8, enreg=True, angle=105)
    bloc(a, 0, 0, 2 * AX, 2 * AY, 0, 15.5, {"s": [g(-15.5), g(-9.2), pte, g(4.4), g(11.6)], "o": [g(-7), g(7)], "e": [g(-1), g(8)],
                                            "n": [V(-12, 4.6), dict(t="porte", x=4, z=.5, l=4.6, h=8.2), V(14, 4.6)]}, "pierre", True, col=True)
    e = 1.4
    X, Y = AX + e, AY + e
    f = lambda x, **k: V(x, 3.6, 3.2, 5.8, tour=None, appui="Wood", **k)  # noqa: E731
    bs = {"s": [f(-17.6), f(-10.6, volets="Accent"), f(-3.2, volets="Accent"), f(4.0, volets="Accent"), f(11.2, volets="Accent")], "o": [f(-8), f(0), f(8)], "e": [f(-3), f(6)], "n": [f(-14), f(0), f(14)]}
    bloc(a, 0, 0, 2 * X, 2 * Y, 15.5, 14, bs, "chaux", True, col=True)
    for c, rz in RZ.items():
        l, d = (X, Y) if c in "sn" else (Y, X)
        with a.at(rz=rz):
            nb = round(l / 1.9)
            F.corbeaux(a, [lerp(-l + 1, l - 1, i / (nb - 1)) for i in range(nb)], -d + e, 15.5, e, l=.7)
            a.poutre("Wood", (-l, -d + .15, 15.9), (l, -d + .15, 15.9), .7, 1.2, ch=.14)
            a.face("Wood", [(-l, -d + e, 15.5), (l, -d + e, 15.5), (l, -d, 15.5), (-l, -d, 15.5)], (0, 0, -1))
            po, dc, tv = [-l + .5, l - .5], [], []
            for b in bs[c]:
                po += [b["x"] - 2.2, b["x"] + 2.2]
            po = sorted(po)
            for u, v in zip(po, po[1:]):
                if v - u > 4.6:
                    po.append((u + v) / 2)
                elif 1.2 < v - u < 3.6 and c in "so":
                    dc.append((u + .3, v - .3))
            F.colombage(a, -l, l, 16.4, 29.6, -d, po, decharge=dc, traverses=((-l, l, 18.7),))
    croupe(a, 0, 0, 2 * X, 2 * Y, 29.4, 21, deb=1.6, rang=1.6, larg=2.0)
    for x in (-13, -4.4, 4.4, 13):
        F.lucarne(a, x, -14.6, 31.6, 4.4, 5, 7.0)
    F.lucarne(a, 0, -8.8, 40.2, 3.6, 4, 5.0)
    F.cheminee(a, 15, 3, 35, 20, l=3.8, p=2.8, pots=3, fume=True)
    F.cheminee(a, -14, 5, 38, 15)
    M.socle(a, 2 * AX, -AY, 2.6, sauf=((-5.9, -.1),))
    etrave(a, AX - .6, -AY + .6, 20.5, 45)
    for x in (-6.6, .8):
        F.potence(a, x, -AY, 12.6, e=1.2)
    F.enseigne(a, -12.4, -AY, 14.2, F.motif_chope, lg=3.8, l=3.4)
    F.potence(a, 17, -AY, 12.4)
    # terrasse : tables, bancs, tonneaux
    for x in (7.6, 16.4):
        B.table(a, x, -19.4, 0, 5.6, 2.8, tourne=False)
        B.banc(a, x, -21.6, 0, 5)
        B.banc(a, x, -17.2, 0, 5)
        B.bougie(a, x + 1, -19.4, 3.5)
    F.tonneau(a, -19.6, -16.2, 0)
    F.tonneau(a, -17.0, -16.0, 0, 1.1, 2.8)
    if a.d:
        F.filet(a, [(-22.6, -14.6, 14.6), (-14.6, -14.6, 14.6), (-15.4, -15.4, 9.8), (-21.6, -15.4, 9.4)], 8, 6, .5, l=.1, flotteurs=6, bruit=.12)
    a.boite("Stone", (0, 0, .22), (2 * AX - 1.6, 2 * AY - 1.6, .44), sans="z-")
    a.col((0, 0, .25), (2 * AX, 2 * AY, .5))
    a.col((0, 0, 30), (2 * X, 2 * Y, 1.0))
    a.col((0, 0, 38), (30, 16, 15))


def auberge_int(a):
    """Grande salle haute à galerie : bar en coque, âtre, tableau de contrats, estrade de la chanteuse, trois couchettes à l'étage."""
    x0, x1, y0, y1 = -21.1, 21.1, -13.1, 13.1
    X, Y = 22.5, 14.5
    F.planches(a, "Wood", x0, x1, y0, y1, .5, 1.6, .2, sens="x")
    ym = 2.0                                                        # bord de la galerie
    tr = (16.4, x1, -13.0, 9.4)
    # galerie : au-dessus du fond de la salle, plus un retour devant l'escalier
    plancher(a, x0, x1, ym, y1, 15.5, (tr[0], x1, ym, tr[3]), solives=5)
    F.escalier(a, tr[0] + .1, x1 - .1, -12.0, .5, tr[3], 15.5, garde="g")
    F.garde_corps(a, (x0, ym + .2, 15.5), (tr[0], ym + .2, 15.5))
    F.garde_corps(a, (tr[0] - .1, ym, 15.5), (tr[0] - .1, tr[3] - .2, 15.5))
    for x in (-14, -4.5, 5, 14.6):                                  # poteaux de galerie, anciens mâts cerclés
        a.revol("Wood", (x, ym + .5, .5), [(.85, 0), (.85, .5), (.62, .8), (.56, 13), (.85, 13.8), (.95, 14.4)], 10)
        for z in (3, 7.5, 12):
            a.revol("Trim", (x, ym + .5, z), [(.6, 0), (.68, .05), (.68, .4), (.6, .45)], 10, bouts=False)
        a.col((x, ym + .5, 8), (1.4, 1.4, 15))
    a.poutre("Wood", (x0, ym + .5, 14.6), (tr[0], ym + .5, 14.6), 1.0, 1.0, ch=.15)
    B.plafond(a, -X, X, -Y, Y, 29.4)
    B.solives(a, -X, X, -Y + 1, Y - 1, 29.4, 6, s=1.1, h=1.5)
    for x in (-11, 0, 11):
        a.poutre("Wood", (x, -Y, 28), (x, Y, 28), 1.3, 1.5, ch=.2)
    # bar : flanc de barque retourné, tireuses, étagère à bouteilles
    with a.at(-10.5, 7.4, .5):
        n = 14
        for i in range(5):
            for k in range(n):
                u0, u1 = -1 + 2 * k / n, -1 + 2 * (k + 1) / n
                yy = lambda u, i_=i: -(.5 + 1.5 * (1 - abs(u) ** 2.4)) - .12 * (4 - i_)  # noqa: E731
                a.face("WoodB", [(u0 * 7, yy(u0) - .12, i * .72), (u1 * 7, yy(u1) - .12, i * .72), (u1 * 7, yy(u1), (i + 1) * .72), (u0 * 7, yy(u0), (i + 1) * .72)], (0, -1, 0))
                a.face("WoodB", [(u0 * 7, yy(u0) - .12, i * .72), (u1 * 7, yy(u1) - .12, i * .72), (u1 * 7, yy(u1), i * .72), (u0 * 7, yy(u0), i * .72)], (0, 0, -1))
        top = [(-7.4, .6)] + [(u * 7.3, -(.9 + 1.5 * (1 - abs(u) ** 2.4))) for u in [-1 + k / 6 for k in range(13)]] + [(7.4, .6)]
        a.extrude("Wood", [(x, y, 3.6) for x, y in top], (0, 0, .34))
        a.tube("Accent", [(x, y - .05, 3.55) for x, y in top[1:-1]], .13, 5)
        for x in (-3, -2, 2.4):
            a.revol("Accent", (x, -.6, 3.9), [(.2, 0), (.16, .2), (.12, 1.2), (.24, 1.3), (.1, 1.6), (0, 1.9)], 7)
            a.tube("Accent", [(x, -.6, 5.0), (x, -1.2, 5.0), (x, -1.25, 4.7)], .07, 4)
        for x in (-5, 0, .8, 4.6):
            B.bol(a, x, -1.6 + .1 * abs(x), 3.95, .26)
        B.bougie(a, 5.6, -.4, 3.95)
        a.col((0, -.6, 2), (14.4, 3, 4))
        for x in (-5.2, -2.4, .4, 3.2):
            B.tabouret(a, x, -3.8 + .06 * abs(x), 0, 2.4, p="WoodB")
    with a.at(0, y1, 0):
        B.rayon(a, -14.2, -.8, .5, 6, 11, 1.4, 6, contenu="bouteilles")
        B.rayon(a, -7.4, -.8, .5, 6, 11, 1.4, 6, contenu="bouteilles")
        for i in range(3):
            F.tonneau(a, -1.6 + i * 2.9, -1.8, .9, 1.3, 3.2, couche=0)
            a.boite("Wood", (-1.6 + i * 2.9, -1.8, .7), (2.0, 2.6, .5))
            a.revol("Accent", (-1.6 + i * 2.9, -3.4, 1.4), [(.12, 0), (.12, .5), (0, .55)], 5, rot(90))
        a.col((1.3, -1.8, 2), (9, 3.4, 3.4))
        B.tableau_contrats(a, 11.0, 0, 3.4, 7.4, 5.2)
        F.lanterne(a, 11.0, -1.0, 11.0, 1.0)
    # âtre monumental à l'est... contre le mur ouest, bancs clos
    with a.at(x0, -4.5, 0, rz=90):
        B.cheminee_int(a, 0, 0, .5, 29.4, l=9, prof=2.8)
        F.poisson(a, -1.6, -2.8, 6.9, 3.2, p="Accent", incl=0)
        for s in (-1, 1):
            B.banc(a, s * 3.0, -5.6, .5, 4.2, rz=90)
    # estrade de la chanteuse, près de la fenêtre
    a.boite("Wood", (9.5, -10.6, .95), (9, 4.6, .9), j=.04, sans="z-")
    a.poutre("Accent", (5, -8.3, 1.25), (14, -8.3, 1.25), .2, .3)
    B.tabouret(a, 9.5, -10.6, 1.4)
    B.bougie(a, 5.8, -9.0, 1.4, 1.4)
    B.bougie(a, 13.2, -9.0, 1.4, 1.4)
    a.col((9.5, -10.6, .95), (9, 4.6, .9))
    # tables rondes et longues
    for x, y, r in ((-11, -8.8, 8), (-12.4, -1.4, -5), (6.2, -3.0, 4)):
        B.table(a, x, y, .5, 6.4, 3.4, rz=r)
        for s in (-1, 1):
            B.banc(a, x, y + s * 2.7, .5, 5.4, rz=r, p="WoodB")
        B.bougie(a, x + 1.2, y, 4.0, feu=x > 0)
        B.bol(a, x - 1.6, y + .7, 4.0, .4)
        B.bol(a, x + .2, y - .8, 4.0, .36)
        B.bouteille(a, x - .4, y + .5, 4.0, .9)
    # grand lustre : roue de gouvernail
    with a.at(-3, -5, 21.5):
        a.tube("Trim", [(0, 0, 6.6), (0, 0, 0)], .09, 4)
        a.tube("Wood", [(3.6 * math.cos(TAU * i / 20), 3.6 * math.sin(TAU * i / 20), 0) for i in range(20)], .3, 6, ferme=True)
        for k in range(8):
            t = TAU * k / 8
            a.tube("Wood", [(0, 0, 0), (4.9 * math.cos(t), 4.9 * math.sin(t), 0)], lambda q: .16 + .1 * math.sin(q * 9), 5)
            B.bougie(a, 3.6 * math.cos(t), 3.6 * math.sin(t), .3, .7, feu=k == 0)
        a.revol("Accent", (0, 0, -.4), [(.7, 0), (.9, .4), (.5, .8), (0, 1)], 10)
        a.point("lustre", "feu", 0, 0, 1, portee=45, couleur=[255, 176, 84])
    B.tapis(a, -3, -9.6, .5, 6.4, 5.4)
    # galerie : trois couchettes séparées par des toiles
    for i, x in enumerate((-17.4, -8.2, 1.0)):
        B.lit(a, x, 8.9, 15.5)
        B.coffre(a, x + 3.8, 11.6, 15.5, l=2.8, p="WoodB")
        if i:
            gt = [[(x - 4.0 + .16 * math.sin(k * 2.2), lerp(6.4, 13.0, k / 9), z) for k in range(10)] for z in (25, 16.4)]
            a.nappe("Sail", gt)
            a.poutre("Wood", (x - 4, 6.2, 25.1), (x - 4, 13.2, 25.1), .24)
        B.bougie(a, x + 3.4, 11.4, 17.2, feu=i == 1)
    with a.at(0, y1, 0):
        B.rayon(a, 9.6, -.6, 15.5, 7, 8, 1.4, 4, contenu="livres")
    B.table(a, 9.6, 6.6, 15.5, 4.6, 3)
    B.chaise(a, 9.6, 9.0, 15.5)
    F.filet(a, [(-20, -12, 27.4), (-6, -12, 27.4), (-6, -3, 27.4), (-20, -3, 27.4)], 10, 6, 2.0, l=.1)
    a.point("aubergiste", "pnj", -10.5, 9.4, .5, regard="-Y")
    a.point("estrade", "scene", 9.5, -10.2, 1.4)
    a.point("tableau_contrats", "interaction", 11, 10.8, .5)
    a.point("devant_tableau", "marche", 11, 10.4, .5)
    a.point("galerie", "marche", -4, 4.4, 15.5)
    a.point("chambre", "marche", 9, 4.2, 15.5)


# -- chantier naval ------------------------------------------------------------------------------------


class Coque:
    """Carène paramétrique : t 0 (poupe) à 1 (étrave), u 0 (quille) à 1 (pavois)."""

    def __init__(self, L=54.0, B=15.0, H=13.5):
        self.L, self.B, self.H = L, B, H

    def pt(self, t, u, s, e=0.0):
        larg = self.B / 2 * (math.sin(PI * min(1, .16 + .84 * t) ** .78) ** .72 if t < .999 else 0)
        fin = .55 + .45 * math.sin(PI * min(1, max(0, .1 + .9 * t))) ** .5
        q = u ** (0.42 / fin * (1.0 + 1.5 * max(0, t - .72) / .28 + .9 * max(0, .22 - t) / .22))
        zq = 1.2 + 5.5 * max(0, t - .8) ** 2 * 6 + 2.0 * max(0, .12 - t) * 6
        zh = self.H * (1 + .30 * (2 * t - .9) ** 2 * (1.1 if t > .45 else 1.0))
        x = (t - .5) * self.L + (3.2 * u if t > .9 else 0) * (t - .9) * 10
        return Vector((x, s * (larg * q + e), lerp(zq, zh, u)))


def coque(a, L=54.0, haut_bord=0.62):
    """Coque sur tins : quille, étrave, couples nus, bordé posé jusqu'aux deux tiers, le reste attend ses planches."""
    C = Coque(L)
    # bordé
    n, m = (22, 11) if a.d else (9, 4)
    for s in (-1, 1):
        for i in range(m):
            for k in range(n):
                t0, t1 = .035 + .955 * k / n, .035 + .955 * (k + 1) / n
                lim = haut_bord + .16 * math.sin(k * 1.9 + s) - .22 * (k / n)
                if s < 0 and .30 < k / n < .55:
                    lim -= .22
                u0, u1 = i / m, (i + 1) / m
                if u1 > lim + .05 and a.d:
                    continue
                if not a.d and u0 > .55:
                    continue
                q = [C.pt(t0, u0, s, .2), C.pt(t1, u0, s, .2), C.pt(t1, u1, s, .06), C.pt(t0, u1, s, .06)]
                a.face("Wood", q, (0, s, -.3))
                a.face("Wood", [q[0], q[1], C.pt(t1, u0, s), C.pt(t0, u0, s)], (0, 0, -1))
                a.face("Wood", [C.pt(t0, u0, s, -.12), C.pt(t1, u0, s, -.12), C.pt(t1, u1, s, -.12), C.pt(t0, u1, s, -.12)], (0, -s, .3))
                if a.d and (i + 1.5) / m > lim:
                    a.face("Wood", [q[2], q[3], C.pt(t0, u1, s, -.12), C.pt(t1, u1, s, -.12)], (0, 0, 1))
                    a.face("Wood", [q[1], q[2], C.pt(t1, u1, s, -.12), C.pt(t1, u0, s, -.12)], (1, 0, 0))
                    a.face("Wood", [q[0], q[3], C.pt(t0, u1, s, -.12), C.pt(t0, u0, s, -.12)], (-1, 0, 0))
    # couples
    nc = 23 if a.d else 9
    for k in range(nc):
        t = .05 + .9 * k / (nc - 1)
        pts = [C.pt(t, u, s, -.35) for s, us in ((-1, (1.04, .8, .55, .3, .12, .03)), (1, (.03, .12, .3, .55, .8, 1.04))) for u in us]
        for q0, q1 in zip(pts, pts[1:]):
            d = (q1 - q0).normalized()
            a.poutre("Wood", q0 - d * .12, q1 + d * .12, .55, .75, haut=(1, 0, 0))
    # quille, étrave, étambot, tableau
    a.poutre("Wood", (-L / 2 + .6, 0, .75), (L * .32, 0, .75), 1.0, 1.3, ch=.15)
    et = [C.pt(t, 0, 1, 0) for t in (.80, .86, .92, .97)] + [C.pt(1, u, 1, 0) for u in (.15, .35, .6, .85, 1.08)]
    for q0, q1 in zip(et, et[1:]):
        a.poutre("Wood", q0, q1 + (q1 - q0) * .06, 1.0, 1.5, haut=(0, 1, 0))
    a.poutre("Wood", (-L / 2 + 1.2, 0, 1), (-L / 2 - .4, 0, 14), 1.1, 1.3, ch=.15)
    for u in ((.35, .5, .66, .82, .98) if a.d else (.5, .95)):
        q = C.pt(.05, u, 1)
        a.poutre("Wood", (q.x, -q.y, q.z), (q.x, q.y, q.z), .5, .7, haut=(1, 0, 0))
    a.revol("Trim", (-L / 2 + 1.2, 0, 13.2), [(.9, 0), (.9, .8)], 8)
    # préceintes ployées, barrots de pont, quelques planches de pont
    for s in (-1, 1):
        a.tube("Wood", [C.pt(.05 + .93 * i / 18, 1.0, s, .1) for i in range(19)], .38, 5)
        a.tube("Wood", [C.pt(.05 + .93 * i / 18, .78, s, .15) for i in range(19)], .28, 4)
    for k in range(15 if a.d else 5):
        t = .1 + .78 * k / (14 if a.d else 4)
        q = C.pt(t, .8, 1, -.5)
        a.poutre("Wood", (q.x, -q.y, q.z), (q.x, q.y, q.z), .5, .6)
    zp = C.pt(.3, .8, 1).z + .45
    for i in range(6 if a.d else 1):
        a.boite("Wood", (-15 + a.u(-1, 1), -3 + i * 1.15 if a.d else 0, zp), (a.u(13, 17), 1.05 if a.d else 7, .22), j=.03)
    # tins, accores
    for k in range(9 if a.d else 4):
        x = -L / 2 + 3 + k * (L * .8) / (8 if a.d else 3)
        a.boite("Wood", (x, 0, .35), (1.4, 5.4, .7), j=.06 * a.d, sans="z-")
    for k in range(7 if a.d else 3):
        t = .14 + .72 * k / (6 if a.d else 2)
        for s in (-1, 1):
            q = C.pt(t, .5, s, .3)
            a.poutre("Wood", (q.x, q.y + s * 7.0, .2), (q.x, q.y, q.z), .55, .55, ch=.08)
            a.boite("Wood", (q.x, q.y + s * 7.2, .3), (1.6, 1.8, .6), j=.05 * a.d, sans="z-")
            if a.d:
                a.boite("Wood", (q.x, q.y + s * .15, q.z), (1.4, .5, 1.1), rot(s * -20))
    a.col((-2, 0, 8), (L * .82, 12, 14))


def chantier(a):
    """Halle ouverte du chantier : fermes de charpente, toit troué, passerelles, scie de long, étuve, bigue. La coque se pose au centre."""
    hx, hy, he = 34, 17, 26                                         # demi-longueur (x), demi-largeur, égout
    nb = 6
    for i in range(nb):
        x = lerp(-hx, hx, i / (nb - 1))
        for s in (-1, 1):
            a.boite("Stone", (x, s * hy, .9), (3.0, 3.0, 1.8), j=.08 * a.d, haut=(2.3, 2.3), sans="z-")
            a.poutre("Wood", (x, s * hy, 1.6), (x, s * hy, he), 1.5, 1.5, ch=.22)
            a.poutre("Wood", (x, s * hy, he - 8), (x, s * (hy - 7), he + 1.2), .9, 1.0, ch=.12)
            a.col((x, s * hy, 13), (2, 2, 26))
            if i < nb - 1:
                x2 = lerp(-hx, hx, (i + 1) / (nb - 1))
                a.poutre("Wood", (x, s * hy, he - 5), (x + 4.2, s * hy, he - .4), .7, .8)
                a.poutre("Wood", (x2, s * hy, he - 5), (x2 - 4.2, s * hy, he - .4), .7, .8)
        a.poutre("Wood", (x, -hy - .8, he + 1.4), (x, hy + .8, he + 1.4), 1.2, 1.6, ch=.18)
        for s in (-1, 1):
            a.poutre("Wood", (x, s * (hy + .6), he + 1.6), (x, 0, he + 17.6), 1.0, 1.3)
            a.poutre("Wood", (x, 0, he + 5), (x, s * 9, he + 9.4), .7, .8)
        a.poutre("Wood", (x, 0, he + 2), (x, 0, he + 17.6), 1.0, 1.0)
    for s in (-1, 1):
        a.poutre("Wood", (-hx - 2, s * hy, he + .3), (hx + 2, s * hy, he + .3), 1.2, 1.3, ch=.16)
        for k in range(1, 5 if a.d else 3):
            t = k / (5 if a.d else 3)
            a.poutre("Wood", (-hx - 2, s * lerp(hy + 1, 0, t), he + 1.9 + 16 * t), (hx + 2, s * lerp(hy + 1, 0, t), he + 1.9 + 16 * t), .55, .7)
        # couverture par travées ; deux travées laissent voir les liteaux
        for i in range(nb - 1):
            u, v = lerp(-hx - 2, hx + 2, i / (nb - 1)), lerp(-hx - 2, hx + 2, (i + 1) / (nb - 1))
            h0 = 0.0
            if (i, s) in ((3, -1), (1, 1)):
                h0 = .45
                for k in range(8 if a.d else 2):
                    t = .06 + .4 * k / 8
                    a.poutre("Wood", (u, s * lerp(hy + 2.4, 0, t), he + 1.0 + 18 * t), (v, s * lerp(hy + 2.4, 0, t), he + 1.0 + 18 * t), .3, .24)
            q = [(u, s * lerp(hy + 2.4, 0, h0), he + 1.2 + 17.6 * h0), (v, s * lerp(hy + 2.4, 0, h0), he + 1.2 + 17.6 * h0), (v, 0, he + 18.8), (u, 0, he + 18.8)]
            a.pan("Roof", *(q if s < 0 else (q[1], q[0], q[3], q[2])), rang=1.9, larg=2.2, sous=.3, manque=.03)
        # passerelle haute le long de la coque
        F.planches(a, "Wood", -hx, hx, *((s * hy - 5, s * hy - .8) if s > 0 else (s * hy + .8, s * hy + 5)), 13, 1.4, .3, sens="x", sans="", lg=(8, 13))
        for i in range(nb):
            x = lerp(-hx, hx, i / (nb - 1))
            a.poutre("Wood", (x, s * hy, 12.3), (x, s * (hy - 5.2), 12.3), .7, .9)
            a.poutre("Wood", (x, s * (hy - .5), 8), (x, s * (hy - 4.6), 12), .5, .6)
        F.garde_corps(a, (-hx, s * (hy - 5), 13), (hx, s * (hy - 5), 13), 3.4, pas=2.2)
        a.col((0, s * (hy - 2.9), 12.85), (2 * hx, 4.2, .3))
    a.poutre("Accent", (-hx - 2.2, 0, he + 19.1), (hx + 2.2, 0, he + 19.1), 1.3, .7, ch=.2)
    # pignon de poupe bardé, percé d'une grande lucarne
    with a.at(hx + .6, 0, 0, rz=90):
        prof = [(-hy - .8, he + 1.6), (0, he + 18), (hy + .8, he + 1.6)]
        a.mur("Wood", -hy - .8, hy + .8, prof, .4, [(-3.4, 3.4, he + 4, he + 9, 2.4)], z0=he + 1.2, y=0, bouts=False)
        if a.d:
            for i in range(24):
                x = -hy + (i + .5) * 2 * hy / 24
                zt = he + 17.4 - abs(x) * .96
                zb = he + 11.6 if abs(x) < 3.6 else he + 1.2 + a.u(-.4, .2)
                if zt - zb > .5:
                    a.boite("Wood", (x, -.14, (zt + zb) / 2), (1.34, .26, zt - zb), j=.04, sans="y+")
    # escalier vers la passerelle
    with a.at(12, -hy - 3.2, 0, rz=90):
        F.escalier(a, -2, 2, 0, 0, 18, 13, garde="g")
    F.planches(a, "Wood", -10.6, -6, -hy - 5.2, -hy + 1, 13, 1.2, .3, sans="")
    a.col((-8.3, -hy - 2.1, 12.85), (4.6, 6.4, .3))
    for x in (-10.2, -6.4):
        a.poutre("Wood", (x, -hy - 4.8, 0), (x, -hy - 4.8, 12.7), .7, .7, ch=.1)
    # établi, scie de long sur tréteaux, étuve à plier les planches, forge à clous
    with a.at(-22, -hy - 8, 0, rz=8):
        for x in (-5, 5):
            for s in (-1, 1):
                a.poutre("Wood", (x + s * 1.6, -1.6, 0), (x, 0, 5.6), .5)
                a.poutre("Wood", (x + s * 1.6, 1.6, 0), (x, 0, 5.6), .5)
        a.tube("Wood", [(-9, 0, 6.6), (9, .2, 6.7)], 1.15, 9)
        a.boite("Trim", (1.4, 0, 6.4), (.12, .5, 8.4))
        for z in (2.2, 10.6):
            a.poutre("Wood", (1.4, -1.6, z), (1.4, 1.6, z), .26)
        a.col((0, 0, 4), (18, 3, 8))
    with a.at(24, -hy - 7, 0, rz=-6):
        a.boite("Stone", (0, 0, .8), (4, 3.4, 1.6), j=.08)
        a.boite("Wood", (0, 0, 3.0), (17, 2.0, 1.8), j=.05)
        for x in (-7, -3.5, 3.5, 7):
            a.boite("Trim", (x, 0, 3), (.4, 2.2, 2.0))
            if abs(x) > 5:
                a.poutre("Wood", (x, -.8, 0), (x, -.6, 2.2), .4)
                a.poutre("Wood", (x, .8, 0), (x, .6, 2.2), .4)
        a.boite("Glow", (0, -1.75, .9), (1.8, .1, .9), sans="y+")
        a.point("etuve", "feu", 0, -3, 1.5, portee=20, couleur=[255, 150, 70])
        a.point("vapeur", "fumee", 8.5, 0, 4)
        a.col((0, 0, 2), (17, 3.4, 4))
    for i in range(9 if a.d else 3):                                # pile de bordages
        a.boite("Wood", (24 + a.u(-.6, .6), hy + 6 + (i % 3) * 1.6, .3 + (i // 3) * .55), (16, 1.4, .45), rot(0, 0, a.u(-2, 2)), j=.03)
    for i in range(3):
        a.tube("Wood", [(-28 + a.u(-1, 1), hy + 6 + i * 2.4, 1.1), (-8 + a.u(-1, 1), hy + 6 + i * 2.4, 1.1)], 1.1, 9)
    a.tube("Wood", [(-28, hy + 7.2, 3.0), (-8, hy + 7.2, 3.0)], 1.05, 9)
    for x in (-hx, 0, hx):
        for s in (-1, 1):
            F.lanterne(a, x + (1.6 if x <= 0 else -1.6), s * (hy - 1.4), 22, 1.4)
    # palan roulant sous le faîte
    a.poutre("Wood", (-12, 0, he + 3.2), (-12, 0, he + 1.4), 1, 1)
    F.poulie(a, -12, 0, he - .6, 1.1)
    for d in (-.6, .6):
        a.tube("Rope", [(-12 + d, 0, he - .6), (-12 + d * .4, 0, 20)], .12, 4)
    F.croc(a, -12, 0, 20.4, 1.7)
    a.point("maitre_charpentier", "pnj", -14, -hy - 6, 0, regard="-Y")
    a.point("passerelle", "marche", 0, -hy + 3, 13)
    a.point("coque", "ancrage", 0, 0, 0)
    a.porte = {"pos": [16, -hy - 9, 0], "largeur": 30, "hauteur": 24, "regard": "-Y"}


# -- sémaphore ------------------------------------------------------------------------------------------

SH, SV = 8.0, 11.0              # demi-côté de la tour, montée par volée


def semaphore(a):
    """Sémaphore de Haut-Vent : tour carrée de craie, escalier qui l'enroule par dehors, plate-forme, mât à bras articulés (pièces à part)."""
    g = lambda z, **k: V(0, z, 2.8, 5, arc=1.1, **k)  # noqa: E731
    porte = dict(t="porte", x=5.0, z=.3, l=4.6, h=8.4)
    ht = 4 * SV
    # fenêtres placées hors du passage de l'escalier
    bloc(a, 0, 0, 2 * SH, 2 * SH, 0, 22, {"s": [porte, V(-3.4, 14.6, 2.8, 4.6, arc=1)], "e": [V(3.4, 1.8 + 1.4, 2.8, 4.6)], "n": [V(3.2, 5.4, 2.8, 4.8, arc=1)], "o": [V(3.4, 8.6, 2.8, 4.8, arc=1)]}, "pierre")
    bloc(a, 0, 0, 2 * SH, 2 * SH, 22, 22, {"s": [V(3.4, 13.6 - 6, 2.8, 4.6, arc=1)], "e": [V(3.0, 13, 2.8, 4.6, arc=1)], "n": [V(-3.4, 2.4, 2.8, 4.6, arc=1)], "o": [V(-3.4, 4.4, 2.8, 4.6, arc=1)]}, "chaux")
    chaines(a, 0, 0, 2 * SH, 2 * SH, 0, ht, pas=1.8)
    cordon(a, 0, 0, 2 * SH, 2 * SH, 22, h=.8, s=.35)
    cordon(a, 0, 0, 2 * SH, 2 * SH, ht - 1.5, h=1.0, s=.5)
    for rz in (0, 90, 180, 270):
        with a.at(rz=rz):
            M.socle(a, 2 * SH, -SH, 2.2, sauf=((2.6, 7.4),) if rz == 0 else ())
    # volées : quatre côtés, palier à chaque angle ; départ au sol à l'angle sud-est, vers l'ouest
    lg, r = 4.6, SH
    for k in range(4):
        z0, z1 = SV * k, SV * (k + 1)
        with a.at(rz=-90 * k):                                      # façade -Y : on monte de x = +r à x = -r
            with a.at(r - .2, -r - lg / 2 - .1, 0, rz=90):
                F.escalier(a, -lg / 2, lg / 2, 0, z0, 2 * r - .4, z1, garde="g")
            # palier d'angle
            F.planches(a, "Wood", -r - lg - .1, -r + .2, -r - lg - .1, -r + .2 if k < 3 else -r, z1, 1.2, .35, sans="")
            a.col((-r - lg / 2, -r - lg / 2, z1 - .2), (lg + .3, lg + .3, .4))
            F.garde_corps(a, (-r - lg, -r - lg, z1), (-r + .1, -r - lg, z1))
            F.garde_corps(a, (-r - lg, -r - lg, z1), (-r - lg, -r + .1, z1))
            for x in (-r + .4, -r - lg + .3):                       # jambes de force
                a.poutre("Wood", (-r - .1, -r - .1, z1 - 6.5), (x if x < -r else -r - .1, -r - lg + .4, z1 - .5), .7, .8, ch=.1)
            a.poutre("Wood", (-r - .1, -r - .1, z1 - 6.5), (-r - lg + .4, -r - lg + .4, z1 - .5), .8, .9, ch=.1)
            a.poutre("Wood", (-r - .1, -r - .1, z1 - 6.5), (-r - lg + .4, -r - .1, z1 - .5), .7, .8, ch=.1)
            for t in (.3, .65):
                x, zz = lerp(r, -r, t), lerp(z0, z1, t)
                if zz > 2.5:
                    a.poutre("Wood", (x, -r - .1, zz - 4.4), (x, -r - lg + .2, zz - .9), .6, .7)
                    a.poutre("Wood", (x, -r, zz - .7), (x, -r - lg, zz - .7), .5, .6)
    # plate-forme de guet : le dernier palier donne dessus
    z = ht
    F.planches(a, "Wood", -r - .1, r + 1.2, -r - 1.2, r + 1.2, z, 1.5, .4, sans="")
    a.boite("Stone", (0, 0, z - .8), (2 * r + 1.2, 2 * r + 1.2, .9))
    a.col((0, 0, z / 2 - .2), (2 * r, 2 * r, z - .4))
    a.col((.6, 0, z - .2), (2 * r + 1.2, 2 * r + 2.4, .4))
    F.planches(a, "Wood", r - 4.6, r - .1, -r - lg - .1, -r - 1.2, z, 1.2, .35, sans="")            # passage du dernier palier à la plate-forme
    a.col((r - 2.3, -r - 3, z - .2), (4.8, lg - .8, .4))
    F.garde_corps(a, (r - 4.6, -r - lg, z), (r, -r - lg, z))
    F.garde_corps(a, (r - 4.6, -r - lg, z), (r - 4.6, -r - 1.1, z))
    a.poutre("Wood", (r - 4.2, -r - .1, z - 6), (r - 4.2, -r - lg + .3, z - .5), .7, .8, ch=.1)
    F.garde_corps(a, (-r + .1, -r - 1.1, z), (r - 4.6, -r - 1.1, z))
    F.garde_corps(a, (r + 1.1, -r + .4, z), (r + 1.1, r + 1.1, z))
    F.garde_corps(a, (r + 1.1, r + 1.1, z), (-r + .1, r + 1.1, z))
    # guérite du guetteur : cuivre et ardoise, table de signaux
    with a.at(3.6, 3.6, 0):
        bloc(a, 0, 0, 7, 7, z, 9, {"s": [dict(t="fen", x=0, z=3, l=4.4, h=4, tour=None, appui="Wood", carreaux=(3, 2))], "o": [dict(t="porte", x=0, z=.1, l=4, h=8, tour=None, marche=False, pp="Accent")],
                                   "e": [V(0, 3, 4, 4, tour=None, appui="Wood")]}, "planches")
        croupe(a, 0, 0, 7, 7, z + 9, 5, deb=.9, rang=1.2, larg=1.4)
        a.col((0, 0, z + 5), (7, 7, 10))
    F.lanterne(a, -.6, .0, z + 8.6, 1.2)
    # mât : poteau de chêne cerclé, échelle, haubans ; pivot du régulateur en haut
    mx, my, hm = -4.2, -1.5, 26.0
    a.tube("Wood", [(mx, my, z), (mx, my, z + hm)], lambda t: .95 - .35 * t, 10)
    for k in range(5):
        a.revol("Trim", (mx, my, z + 1 + k * 5.4), [(1.0 - .07 * k, 0), (1.06 - .07 * k, .1), (1.06 - .07 * k, .6), (1.0 - .07 * k, .7)], 10, bouts=False)
    for s in (-1, 1):
        a.poutre("Trim", (mx + s * .7, my + .95, z), (mx + s * .5, my + .75, z + hm - 1), .16)
    for i in range(18 if a.d else 5):
        zz = z + 1.2 + i * (1.35 if a.d else 5)
        a.poutre("Trim", (mx - .7, my + .9, zz), (mx + .7, my + .9, zz), .14)
    for x, y in ((r + .8, -r - .8), (r + .8, r + .8), (-r + .4, r + .8), (-r + .4, -r - .8)):
        a.tube("Rope", [(x, y, z + .4), (mx, my, z + hm - 3)], .11, 4)
    a.revol("Accent", (mx, my - 1.6, z + hm), [(0, 0), (.9, .1), (.9, .5), (.55, .8), (.55, 2.6), (.9, 2.8), (0, 3.0)], 12, rot(-90))
    a.revol("Accent", (mx, my, z + hm + .2), [(.7, 0), (.8, .5), (.3, 1.2), (.1, 4.4), (0, 4.5)], 8)
    # manivelle de commande et cordes de renvoi
    a.boite("Wood", (mx, my - 1.6, z + 2.2), (1.6, 1.4, 4.4), j=.03, sans="z-")
    a.tube("Trim", [(mx - 1.6 + 1.3 * math.cos(TAU * i / 14), my - 2.5, z + 3.6 + 1.3 * math.sin(TAU * i / 14)) for i in range(14)], .13, 5, ferme=True)
    for k in range(3):
        c, s = math.cos(PI * k / 3), math.sin(PI * k / 3)
        a.poutre("Trim", (mx - 1.6 - 1.7 * c, my - 2.5, z + 3.6 - 1.7 * s), (mx - 1.6 + 1.7 * c, my - 2.5, z + 3.6 + 1.7 * s), .13)
    for d in (-.5, .5):
        a.tube("Rope", [(mx + d, my - 1.3, z + 4.2), (mx + d, my - 1.0, z + hm - .5)], .07, 4)
    F.potence(a, 1.4, -SH, 11.6)
    a.point("pivot_regulateur", "pivot", mx, my - 2.2, z + hm, axe="Y")
    a.point("plateforme", "marche", -2, -5.6, z)
    a.point("guetteur", "pnj", .4, -5.2, z, regard="-Y")
    a.point("vue", "vue", 6, -8, z)
    a.porte = {"pos": [r + 4, -r - lg / 2 - .1, 0], "largeur": lg, "hauteur": 8, "regard": "+X"}


def persienne(a, x0, x1, l, p="Wood"):
    """Bras à persiennes (dans le plan XZ) : cadre et lames inclinées, qui offrent peu de prise au vent."""
    for s in (-1, 1):
        a.poutre(p, (x0, 0, s * l / 2), (x1, 0, s * l / 2), .5, .34)
    for x in (x0, x1):
        a.poutre(p, (x, 0, -l / 2), (x, 0, l / 2), .5, .34, haut=(1, 0, 0))
    n = max(2, round((x1 - x0) / .7)) if a.d else max(2, round((x1 - x0) / 2))
    for i in range(n):
        x = lerp(x0, x1, (i + .5) / n)
        a.boite(p, (x, 0, 0), (.62 if a.d else 1.8, .12, l - .3), rot(0, 0, 28))


def regulateur(a):
    """Grand bras (18 studs), origine au pivot ; les deux indicateurs tournent en x = -9 et x = +9."""
    for s in (-1, 1):
        with a.at(rz=0 if s > 0 else 180):
            persienne(a, 1.3, 8.1, 1.9)
    a.poutre("WoodB", (-9.4, 0, 0), (9.4, 0, 0), .42, .5)
    a.revol("Accent", (0, .5, 0), [(0, 0), (1.3, 0), (1.3, .3), (.7, .5), (.7, .9), (0, 1.0)], 14, rot(90))
    for s in (-1, 1):
        a.revol("Accent", (s * 9, .35, 0), [(0, 0), (.75, 0), (.75, .2), (.4, .7), (0, .75)], 10, rot(90))
    a.point("pivot_gauche", "pivot", -9, -.6, 0, axe="Y")
    a.point("pivot_droit", "pivot", 9, -.6, 0, axe="Y")


def indicateur(a):
    """Petit bras (6 studs) à contrepoids, origine au pivot."""
    persienne(a, .9, 6.0, 1.5, "WoodB")
    a.poutre("Trim", (0, 0, 0), (-2.6, 0, 0), .2, .24)
    a.revol("Trim", (-2.8, 0, 0), [(0, -.55), (.45, -.35), (.6, 0), (.45, .35), (0, .55)], 9)
    a.revol("Accent", (0, .3, 0), [(0, 0), (.6, 0), (.6, .4), (0, .6)], 10, rot(90))
    F.lanterne(a, 5.6, 0, -.8, .9)
