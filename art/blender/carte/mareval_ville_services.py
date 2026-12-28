"""Lot B : la criée, la forge du port, l'écurie, l'hospice, le poste de garde et la maison d'Oreline."""
import math

import cote_port_formes as F
import cote_port_mareval as M
import cote_port_meubles as B
import cote_port_quai as Q
import mareval_ville_maisons as H
import mareval_ville_outils as V
from cote_port_outils import PI, TAU, lerp, rot
from mathutils import Vector

W = M.V
niveau = H.niveau


def arche(a, x, l, h, arc, z=0.5):
    """Grande baie toujours ouverte : l'encadrement de porte sans vantail ni entrée au manifeste."""
    V.porte_libre(a, x, l=l, h=h, arc=arc, z=z, visitable=True, marche=False)
    a.portes.pop()


def ancre(a, x, y, z, e=1.0, pente=12.0, rz=0.0):
    """Grosse ancre à jas, appuyée : origine au diamant, le bas."""
    with a.at(x, y, z, rz=rz, rx=-pente, e=e):
        a.poutre("Trim", (0, 0, 0.3), (0, 0, 8.2), 0.6, 0.6, ch=0.15)
        a.poutre("Wood", (-2.3, -0.1, 7.2), (2.3, -0.1, 7.2), 0.6, 0.55, ch=0.1)
        bras = [(3.0 * math.cos(t), 0, 2.9 + 2.6 * math.sin(t)) for t in [PI * (1.08 + 0.84 * i / 10) for i in range(11)]]
        a.tube("Trim", bras, lambda t: 0.45 - 0.22 * abs(2 * t - 1), 7)
        for s in (-1, 1):
            u, v = bras[0 if s < 0 else -1][0], bras[0 if s < 0 else -1][2]
            a.extrude("Trim", [(u - 0.9 * s, -0.15, v - 0.2), (u + 0.35 * s, -0.15, v - 0.4), (u - 0.1 * s, -0.15, v + 1.4)], (0, 0.3, 0))
        a.tube("Trim", [(0.75 * math.cos(k * TAU / 10), 0, 8.9 + 0.75 * math.sin(k * TAU / 10)) for k in range(10)], 0.17, 5, ferme=True)


def chaine(a, pts, L=1.3, l=0.85, r=0.15):
    """Maillons alternés le long d'une ligne."""
    pts = [Vector(q) for q in pts]
    if a.loin:
        return
    reste, k = 0.0, 0
    for p0, p1 in zip(pts, pts[1:]):
        d = p1 - p0
        lg = d.length
        d.normalize()
        u = d.orthogonal().normalized()
        t = reste
        while t < lg:
            c = p0 + d * t
            v = u if k % 2 else d.cross(u)
            a.tube("Trim", [c + d * (L / 2 * math.cos(i * TAU / 8)) + v * (l / 2 * math.sin(i * TAU / 8)) for i in range(8)], r, 4, ferme=True)
            t += L * 0.7
            k += 1
        reste = t - lg


def mur_cote(a, w, s):
    return a.at(s * (w / 2 - 0.9), 0, 0, rz=-90 * s)


# ------------------------------------------------------------------------------------------------ criée


def criee(a):
    """Halle aux poissons ouverte sur le quai : piliers de granit, charpente, pignons de planches, lanternon."""
    X, Y0, Y1 = 24.0, -13.0, 13.0
    # plateforme et quai de déchargement, un seul niveau à z 0,5
    a.boite("Stone", (0, -4.0, -1.55), (2 * X + 4, 38.0, 3.0))
    B.dallage(a, -X - 2, X + 2, -13.6, 15.0, 0.5, 4.4)
    F.planches(a, "Wood", -X - 2, X + 2, -23.0, -13.6, 0.5, 1.5, 0.4, sens="y", sans="")
    a.col((0, -4.0, -1.25), (2 * X + 4, 38.0, 3.5))
    a.poutre("Wood", (-X - 2, -23.3, 0.1), (X + 2, -23.3, 0.1), 0.8, 0.8, ch=0.15)
    for i in range(7):
        x = -X + 8 * i
        a.poutre("Wood", (x, -23.8, -3.0), (x, -23.8, 1.2), 0.9, 0.9, ch=0.2)
    for x in (-22, -10, 10, 22):
        Q.bitte(a, x, -21.6, 0.5, 0.8)
        a.col((x, -21.6, 1.6), (1.6, 1.6, 2.2))
    # piliers, sablières, aisseliers
    xs = (-X + 1, -8.0, 8.0, X - 1)
    for x in xs:
        for y in (Y0, Y1):
            a.boite("Stone", (x, y, 1.4), (2.6, 2.6, 1.8), j=0.05, sans="z-")
            for i in range(6):
                a.boite("Stone", (x, y, 3.1 + i * 1.55), (1.7 + 0.15 * (i % 2), 1.7 + 0.15 * (i % 2), 1.5), j=0.03)
            a.boite("Stone", (x, y, 12.0), (2.4, 2.4, 0.7), j=0.03)
            a.boite("Wood", (x, y, 13.1), (1.1, 1.1, 1.6))
            for s in (-1, 1):
                if abs(x + 3 * s) < X:
                    a.poutre("Wood", (x + s * 0.5, y, 11.4), (x + s * 3.4, y, 14.2), 0.6, 0.6, ch=0.1)
            a.col((x, y, 6.9), (2.6, 2.6, 12.8))
        a.poutre("Wood", (x, Y0, 14.4), (x, Y1, 14.4), 0.9, 1.0, ch=0.14)          # entraits
        a.poutre("Wood", (x, 0, 14.4), (x, 0, 22.4), 0.7, 0.7)
        for s in (-1, 1):
            a.poutre("Wood", (x, 0, 15.6), (x, s * 6.4, 18.0), 0.5, 0.5)
            a.poutre("Wood", (x, s * 14.0, 14.6), (x, 0, 22.8), 0.6, 0.7)
    for y in (Y0, Y1):
        a.poutre("Wood", (-X, y, 14.4), (X, y, 14.4), 1.1, 1.1, ch=0.16)
    # toit long à deux pans, pignons clos aux deux bouts
    a.pan("Roof", (-X - 1.6, -16.4, 13.6), (X + 1.6, -16.4, 13.6), (X + 1.6, 0, 23.6), (-X - 1.6, 0, 23.6), 1.5, 1.9, sous=0.4)
    a.pan("Roof", (X + 1.6, 16.4, 13.6), (-X - 1.6, 16.4, 13.6), (-X - 1.6, 0, 23.6), (X + 1.6, 0, 23.6), 1.5, 1.9, sous=0.4)
    a.poutre("Accent", (-X - 1.8, 0, 23.8), (X + 1.8, 0, 23.8), 1.3, 0.6, ch=0.2)
    for s in (-1, 1):
        a.rampe((0, s * 16.4, 13.6), (0, 0, 23.6), 2 * X + 3.2)
        x = s * (X - 0.6)
        a.extrude("Wall", [(x - 0.3, -13.6, 14.6), (x - 0.3, 13.6, 14.6), (x - 0.3, 0, 23.0)], (0.6, 0, 0))
        if a.d:
            for i in range(15):
                y = -12.6 + i * 1.8
                zh = 23.0 - abs(y) * 0.62 - 0.2
                a.boite("Wood", (x + s * 0.34, y, (14.6 + zh) / 2), (0.24, 1.66, zh - 14.6), j=0.03)
        for u in (-16.4, 16.4):
            a.poutre("Wood", (s * (X + 1.7), u, 13.4), (s * (X + 1.7), 0, 23.5), 0.35, 0.9)
    # lanternon de cuivre
    for x in (-3.4, 3.4):
        for y in (-2.4, 2.4):
            a.boite("Wood", (x, y, 24.0), (0.5, 0.5, 6.0))
    a.boite("Glow", (0, 0, 24.6), (5.4, 3.4, 2.4))
    for s in (-1, 1):
        a.pan("Accent", *(((-4.4, -3.4, 26.8), (4.4, -3.4, 26.8), (4.4, 0, 29.4), (-4.4, 0, 29.4)) if s < 0 else ((4.4, 3.4, 26.8), (-4.4, 3.4, 26.8), (-4.4, 0, 29.4), (4.4, 0, 29.4))), 1.3, 1.2, ep=0.12, sous=0.25, manque=0)
        a.extrude("Wood", [(s * 3.6, -2.6, 26.8), (s * 3.6, 2.6, 26.8), (s * 3.6, 0, 29.0)], (0.3 * s, 0, 0))
    a.revol("Accent", (0, 0, 29.4), [(0.4, 0), (0.55, 0.5), (0.1, 1.0), (0.07, 2.8), (0, 3.0)], 7)
    # étals de pierre inclinés, poissons, paniers
    for x in (-16.0, 16.0):
        for y in (-6.0, 6.0):
            for s in (-1, 1):
                a.boite("Stone", (x + s * 3.8, y, 1.8), (0.9, 3.0, 2.6), sans="z-")
            a.boite("Stone", (x, y, 3.35), (9.6, 3.6, 0.5), j=0.04)
            a.boite("Wood", (x, y - 1.75, 3.7), (9.6, 0.25, 0.5))
            if a.d:
                for i in range(14):
                    F.poisson(a, x - 4.4 + (i % 7) * 1.3, y - 0.8 + 1.5 * (i // 7), 3.75, a.u(1.3, 1.9), rz=a.u(-25, 25), incl=0, p=("Wall", "Accent")[i % 3 == 0])
            a.col((x, y, 2.1), (9.6, 3.6, 3.2))
            F.caisse(a, x + 5.9, y + 0.4, 0.5, (1.8, 2.2, 1.4), rz=8)
            a.col((x + 5.9, y + 0.4, 1.2), (2.0, 2.4, 1.4))
    # la grande balance à fléau
    a.boite("Stone", (0, 4.0, 1.0), (3.6, 3.6, 1.0), j=0.05, sans="z-")
    a.poutre("Wood", (0, 4.0, 1.4), (0, 4.0, 10.4), 0.9, 0.9, ch=0.15)
    a.poutre("Trim", (-4.6, 4.0, 10.0), (4.6, 4.0, 10.0), 0.35, 0.45)
    a.revol("Accent", (0, 4.0, 10.3), [(0.55, 0), (0.6, 0.4), (0.1, 0.9), (0, 1.4)], 8)
    for s, z in ((-1, 4.2), (1, 4.8)):
        x = s * 4.4
        a.revol("Accent", (x, 4.0, z), [(0.2, 0), (1.6, 0.25), (1.9, 0.7), (1.7, 0.7), (0.0, 0.3)], 12)
        for k in range(3):
            t = TAU * k / 3 + 0.4
            a.tube("Trim", [(x + 1.75 * math.cos(t), 4.0 + 1.75 * math.sin(t), z + 0.65), (x, 4.0, 10.0)], 0.07, 4)
        a.col((x, 4.0, z + 0.4), (3.8, 3.8, 0.9))
    for i in range(3):
        a.boite("Trim", (2.6 + i * 0.9, 1.6, 0.9 + 0.12 * (2 - i)), (0.7 - i * 0.12, 0.7 - i * 0.12, 0.8 - i * 0.2))
    a.col((0, 4.0, 5.9), (1.2, 1.2, 10.8)), a.col((0, 4.0, 1.0), (3.6, 3.6, 1.0))
    # estrade du crieur et cloche
    a.boite("Wood", (0, 11.4, 2.0), (7.0, 3.0, 3.0), j=0.03, sans="z-")
    a.boite("Wood", (0, 11.4, 3.65), (7.6, 3.4, 0.3))
    F.garde_corps(a, (-3.6, 9.9, 3.8), (3.6, 9.9, 3.8), 2.6)
    a.col((0, 11.4, 2.15), (7.6, 3.4, 3.3))
    a.poutre("Trim", (2.6, 12.6, 3.8), (2.6, 12.6, 8.6), 0.25), a.poutre("Trim", (2.6, 12.6, 8.6), (2.6, 11.2, 8.8), 0.2)
    a.revol("Accent", (2.6, 11.2, 7.4), [(0.85, 0), (0.6, 0.25), (0.5, 0.9), (0.15, 1.2), (0, 1.25)], 10)
    # potence de déchargement, filet et marchandises sur le quai
    a.poutre("Wood", (-18.0, -20.5, 0.5), (-18.0, -20.5, 12.0), 1.1, 1.1, ch=0.2)
    a.poutre("Wood", (-18.0, -19.5, 11.4), (-18.0, -27.0, 12.6), 0.8, 0.9, ch=0.12)
    a.poutre("Wood", (-18.0, -20.5, 7.0), (-18.0, -24.0, 11.8), 0.5, 0.5)
    F.poulie(a, -18.0, -26.6, 11.2, 0.6)
    F.corde(a, (-18.0, -26.6, 11.2), (-18.0, -26.6, 5.0)), F.croc(a, -18.0, -26.6, 5.2)
    a.col((-18.0, -20.5, 6.2), (1.2, 1.2, 11.6))
    for x, y in ((-13.0, -19.0), (-11.0, -18.4), (13.0, -19.4), (19.0, -17.6)):
        F.tonneau(a, x, y, 0.5, 1.1, 2.8)
        a.col((x, y, 1.9), (2.1, 2.1, 2.8))
    for x, y, r in ((15.6, -19.0, 12), (-4.0, -20.0, -20), (21.0, -20.4, 40)):
        F.casier(a, x, y, 0.5, rz=r)
        a.col((x, y, 1.4), (3.4, 2.4, 1.8), rz=r)
    F.glene(a, -21.0, -18.0, 0.5, 1.3, 4, 0.16)
    for x in (-16.0, 0.0, 16.0):
        a.poutre("Trim", (x, -13.0, 13.9), (x, -13.0, 12.6), 0.1)
        F.lanterne(a, x, -13.0, 12.7, 1.1)
        a.poutre("Trim", (x, 13.0, 13.9), (x, 13.0, 12.6), 0.1)
        F.lanterne(a, x, 13.0, 12.7, 1.1)
    for i in range(10):                                             # poissons pendus à la sablière arrière
        x = -20 + i * 1.3 if i < 5 else 14 + (i - 5) * 1.3
        a.poutre("Wood", (x, 12.6, 13.9), (x, 12.6, 12.3), 0.07)
        F.poisson(a, x, 12.6, 12.3, 1.8)
    a.point("entree", "marche", 0, -16, 0.5), a.point("milieu", "marche", 0, -3, 0.5), a.point("arriere", "marche", -16, 11, 0.5)
    a.point("crieur", "pnj", -5.6, 9.6, 0.5, regard="-Y"), a.point("poissonniere", "pnj", -16, 0, 0.5, regard="-Y")


# ------------------------------------------------------------------------------------------------ forge


def forge(a):
    """Forge du port : grande arche ouverte, deux souches, ancres et chaînes en façade."""
    w = 28
    V.etages(a, w, [niveau(0, 16, "pierre", V.T(-3.0, 0.5, 13, 9, 3.6), W(9.4, 4, 3.4, 5.4)),
                    niveau(16, 9, "planches", *[W(x, 2.2, 3.2, 4.4, tour=None, appui="Wood") for x in (-8, 0, 8)], y=-14.6)], visite=(0,),
             dos={0: [W(-8, 6, 3, 5, tour=None)]})
    arche(a, -3.0, 13, 9, 3.6)
    M.socle(a, w, sauf=((-10.8, 4.8),))
    F.corbeaux(a, (-13, -8, -3, 2, 7, 13), -14, 16, 0.6)
    a.poutre("Wood", (-14, -14.5, 16.2), (14, -14.5, 16.2), 0.6, 1.0, ch=0.1)
    V.toit_long(a, w, 25, 39, ya=-14.6, deb=1.4)
    F.cheminee(a, -9.6, 7, 28, 20, l=4.6, p=3.6, pots=2, fume=True)
    F.cheminee(a, 9.0, -2, 33, 10, pots=1)
    F.lucarne(a, 2.0, -12.4, 26.8, 5.0, 5.4, 7.0)
    ancre(a, 8.6, -16.3, 0, 1.0, 14)
    ancre(a, 12.0, -16.0, 0, 0.8, 16, rz=-8)
    a.col((10.2, -15.7, 4.2), (7.2, 2.6, 8.4))
    for x in (-12.2, -11.0):
        chaine(a, [(x, -14.35, 13.6), (x + 0.2, -14.5, 7.0), (x, -15.0, 1.2), (x + 1.0, -16.6, 0.3)])
    a.poutre("Trim", (-12.8, -14.6, 13.7), (-10.4, -14.6, 13.7), 0.35)
    F.glene(a, -11.6, -18.0, 0, 1.3, 4, 0.22, p="Trim")
    a.col((-11.6, -14.9, 6.0), (2.6, 1.6, 12.0))
    F.enseigne(a, -12.6, -14, 14.8, F.motif_ancre, lg=3.8, l=3.2)
    V.fondation(a, w)
    V.col_coquille(a, w, 16, portes=[(-3.0, 13, 10.5)])
    a.col((0, 0, 20.5), (w, 28, 9))
    V.col_toit_long(a, w, 25, 39, y0=-16.0)


def forge_int(a):
    X = 13.1
    B.dallage(a, -X, X, -13.1, 13.1, 0.5, 4.0)
    B.plafond(a, -X, X, -13.1, 13.1, 15.4)
    F.planches(a, "Wood", -X, X, -13.1, 13.1, 16.0, 2.2, 0.3)
    B.solives(a, -X, X, -11.5, 11.5, 15.4, 5)
    # foyer, hotte et soufflet
    a.boite("Stone", (-8.4, 9.6, 2.1), (6.4, 4.4, 3.2), j=0.06, sans="z-")
    a.boite("Trim", (-8.4, 9.4, 3.8), (4.6, 3.0, 0.3))
    if a.d:
        for i in range(16):
            a.boite("Glow" if i % 3 else "Trim", (-8.4 + a.u(-1.7, 1.7), 9.4 + a.u(-1, 1), 4.05), (0.6, 0.6, 0.4), rot(0, 0, a.u(0, 90)), j=0.1)
    a.boite("Stone", (-8.4, 10.2, 10.4), (6.6, 4.2, 4.6), haut=(3.4, 3.0), j=0.04)
    a.boite("Stone", (-8.4, 10.6, 14.0), (3.4, 3.0, 2.8))
    for x in (-11.2, -5.6):
        a.poutre("Trim", (x, 7.8, 3.6), (x, 8.2, 8.2), 0.3)
    a.col((-8.4, 9.6, 7.9), (6.8, 4.4, 14.8))
    a.point("foyer", "feu", -8.4, 7.6, 5.0, portee=24, couleur=[255, 132, 48])
    with a.at(-2.8, 10.4, 0.5):
        for i, z in enumerate((1.4, 2.6, 3.8)):
            a.extrude("Wood" if i != 1 else "Accent", [(-2.0, -0.5, z), (0.8, -1.4, z), (2.0, 0, z), (0.8, 1.4, z), (-2.0, 0.5, z)], (0, 0, 0.45 if i != 1 else 1.2))
        a.tube("Trim", [(-1.9, 0, 3.0), (-3.4, -0.4, 3.0)], 0.3, 6)
        for x in (-1.0, 1.4):
            a.boite("Wood", (x, 0, 0.7), (0.5, 2.2, 1.4), sans="z-")
        a.col((-0.2, 0, 2.2), (4.4, 2.9, 4.4))
    # enclume sur billot
    with a.at(-3.2, 1.6, 0.5):
        a.revol("Wood", (0, 0, 0), [(1.3, 0), (1.1, 0.4), (1.05, 1.9)], 10)
        a.boite("Trim", (0, 0, 2.15), (1.8, 1.2, 0.5), haut=(1.0, 0.8))
        a.boite("Trim", (-0.1, 0, 2.8), (2.4, 1.1, 0.8), j=0.02)
        a.poutre("Trim", (1.1, 0, 2.95), (2.8, 0, 3.0), 0.8, 0.5, l2=0.12, h2=0.14)
        a.boite("Glow", (-0.3, 0, 3.28), (1.6, 0.3, 0.18), rot(0, 0, 15))
        a.col((0, 0, 1.7), (2.8, 2.2, 3.4))
    # bac de trempe, râtelier d'outils, chaînes au mur, ancre en chantier
    a.boite("Stone", (4.0, 10.8, 1.6), (5.0, 2.8, 2.2), j=0.05, sans="z-")
    a.boite("Trim", (4.0, 10.8, 2.75), (4.2, 2.0, 0.12))
    a.col((4.0, 10.8, 1.6), (5.0, 2.8, 2.2))
    with a.at(X, 0, 0, rz=-90):
        a.boite("Wood", (-2.0, -0.2, 7.6), (10.0, 0.4, 0.5)), a.boite("Wood", (-2.0, -0.2, 5.0), (10.0, 0.4, 0.5))
        for i in range(9):
            x = -6.4 + i * 1.1
            a.poutre("Wood" if i % 2 else "Trim", (x, -0.55, 7.8), (x, -0.55, 4.6 + 0.4 * (i % 3)), 0.2)
            a.boite("Trim", (x, -0.6, 4.5 + 0.4 * (i % 3)), (0.8 if i % 2 else 0.3, 0.45, 0.45 if i % 2 else 0.9))
        B.table(a, -2.0, -1.6, 0.5, 9.0, 2.4, 3.2, tourne=False)
    with a.at(-X, 0, 0, rz=90):
        for x in (-9.0, -6.6, -4.2):
            a.boite("Trim", (x, -0.2, 11.0), (0.5, 0.4, 0.5))
            chaine(a, [(x, -0.55, 11.0), (x, -0.6, 3.0), (x + 0.6, -1.4, 0.8)])
    with a.at(8.0, -2.0, 0.5, rz=25):
        for x in (-2.6, 2.6):
            a.boite("Wood", (x, 0, 0.8), (0.7, 3.6, 1.6), j=0.04, sans="z-")
        with a.at(-4.4, 0, 2.1, ry=90):
            ancre(a, 0, 0, 0, 0.9, 0)
        a.col((-0.4, 0, 1.8), (9.0, 5.6, 2.6))
    for x, y in ((-10.4, -9.6), (10.4, 10.4)):
        F.tonneau(a, x, y, 0.5, 1.1, 2.8)
        a.col((x, y, 1.9), (2.1, 2.1, 2.8))
    for x, y in ((-4, -5), (5, 4)):
        B.suspension(a, x, y, 15.2, 3.6, 1.1)
    a.point("entree", "marche", -3, -7, 0.5), a.point("fond", "marche", 0.5, 7, 0.5)
    a.point("forgeron", "pnj", -3.2, 4.6, 0.5, regard="-Y")


# ------------------------------------------------------------------------------------------------ écurie


def ecurie(a):
    """Écurie de louage : porte charretière, fenil sous pignon, poutre à foin."""
    w = 30
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(-2.0, 0.5, 10, 9, 2.6), W(-11, 5.4, 3.0, 3.6), W(8.4, 5.4, 3.0, 3.6), W(12.2, 5.4, 2.4, 3.6)),
                    niveau(15, 9, "chaux", W(-10, 2.4, 3, 4), W(10, 2.4, 3, 4))], visite=(0,), dos={0: [W(-9, 6, 3, 4, tour=None), W(9, 6, 3, 4, tour=None)]})
    arche(a, -2.0, 10, 9, 2.6)
    M.socle(a, w, sauf=((-8.0, 4.0),))
    M.bandeau(a, w, 15, -14)
    F.colombage(a, -15, 15, 15, 24, -14.0, (-14.6, -7.4, -4, 0, 4, 7.4, 14.6), croix=((-7.0, -4.4), (4.4, 7.0)))
    for s in (-1, 1):                                               # vantaux rabattus, scellés contre le mur
        with a.at(-2.0 + s * 9.0, -14.5, 0.5):
            for i in range(5):
                a.boite("Wood", (-1.9 + i * 0.95, 0, 4.6), (0.9, 0.3, 9.2), j=0.02)
            for z in (2.0, 7.4):
                a.boite("Trim", (0, -0.2, z), (4.4, 0.12, 0.4))
        a.col((-2.0 + s * 9.0, -14.5, 5.1), (4.8, 0.6, 9.2))
    prof = [(-15, 24), (0, 40)]
    H.toit_front(a, w, 24, prof, baies=[])
    F.porte(a, 0, 26.0, 5.0, 7.0, y=-14, tour="Stone", marche=False, pp="Accent")
    M.palan(a, 0, -14, 37.6, av=4.6, chute=6.0, charge="")
    with a.at(0, -18.1, 27.6):
        a.boite("Accent", (0, 0, 0), (2.6, 1.8, 1.7), j=0.3)
    F.enseigne(a, 9.8, -14, 14.2, F.motif_cle)
    F.potence(a, -10.6, -14, 12.6, lg=2.0), F.potence(a, 6.6, -14, 12.6, lg=2.0)
    # abreuvoir, botte de foin
    a.boite("Stone", (10.0, -16.0, 1.4), (7.0, 2.6, 2.0), j=0.06)
    a.boite("Trim", (10.0, -16.0, 2.45), (6.2, 1.9, 0.12))
    a.col((10.0, -16.0, 1.2), (7.0, 2.6, 2.4))
    for x, y, z in ((-12.6, -16.0, 0), (-10.0, -16.4, 0), (-11.4, -16.1, 1.8)):
        a.boite("Accent", (x, y, z + 0.9), (2.5, 1.8, 1.8), rot(0, 0, a.u(-8, 8)), j=0.15)
        a.col((x, y, z + 0.9), (2.6, 1.9, 1.8))
    V.fondation(a, w)
    V.col_coquille(a, w, 15, portes=[(-2.0, 10, 10.0)])
    a.col((0, 0, 19.5), (w, 28, 9))
    H.col_toit(a, w, prof)


def ecurie_int(a):
    X = 14.1
    B.dallage(a, -X, X, -13.1, 13.1, 0.5, 3.4)
    B.plafond(a, -X, X, -13.1, 13.1, 14.4)
    F.planches(a, "Wood", -X, X, -13.1, 13.1, 15.0, 2.4, 0.3)
    B.solives(a, -X, X, -11.5, 11.5, 14.4, 5)

    def box(x0, x1):
        for x in (x0, x1):
            if abs(x) < X - 0.5:
                for i in range(5):
                    a.boite("Wood", (x, 8.6, 1.3 + i * 1.0), (0.4, 9.0, 0.9), j=0.03)
                a.poutre("Wood", (x, 4.0, 0.5), (x, 4.0, 14.4), 0.8, 0.8, ch=0.12)
                a.col((x, 8.6, 3.4), (0.8, 9.2, 5.8)), a.col((x, 4.0, 7.4), (0.8, 0.8, 13.8))
        xm, lg = (x0 + x1) / 2, x1 - x0 - 1.0
        a.boite("Wood", (xm, 12.3, 3.2), (lg, 1.4, 1.2), haut=(lg, 1.7))                # mangeoire
        for i in range(int(lg / 0.6)):                                                  # râtelier
            x = x0 + 0.8 + i * 0.6
            a.poutre("Wood", (x, 13.0, 5.0), (x, 11.6, 7.8), 0.14)
        a.poutre("Wood", (x0, 11.6, 7.9), (x1, 11.6, 7.9), 0.3)
        a.col((xm, 12.2, 4.4), (lg, 1.8, 7.4))
        for k in range(14 if a.d else 3):                                               # litière
            a.boite("Accent", (a.u(x0 + 0.8, x1 - 0.8), a.u(5.4, 11), 0.6), (a.u(1.2, 2.2), 0.3, 0.14), rot(0, 0, a.u(0, 180)))
    for x0, x1 in ((-X, -7.0), (-7.0, 0.0), (0.0, 7.0), (7.0, X)):
        box(x0, x1)
    # sellerie, foin, seaux
    with a.at(X, 0, 0, rz=-90):
        for x in (-6.0, -2.6, 0.8):
            a.poutre("Wood", (x, 0, 6.0), (x, -1.8, 6.0), 0.4)
            a.boite("Trim", (x, -1.2, 6.4), (1.8, 1.4, 0.5), haut=(1.0, 0.8))
            a.tube("Rope", [(x - 0.7, -1.0, 6.4), (x - 0.9, -0.9, 4.0), (x, -0.9, 3.2), (x + 0.9, -0.9, 4.0), (x + 0.7, -1.0, 6.4)], 0.1, 4)
    for x, y, z in ((-11.8, -9.4, 0.5), (-9.0, -10.4, 0.5), (-10.6, -9.8, 2.3), (-11.8, -6.6, 0.5)):
        a.boite("Accent", (x, y, z + 0.9), (2.6, 2.2, 1.8), rot(0, 0, a.u(-10, 10)), j=0.18)
        a.col((x, y, z + 0.9), (2.7, 2.3, 1.8))
    for x, y in ((11.6, -10.6), (10.2, -9.2)):
        a.revol("Wood", (x, y, 0.5), [(0.6, 0), (0.8, 1.4), (0.68, 1.4), (0.5, 0.2)], 9)
        a.col((x, y, 1.2), (1.6, 1.6, 1.4))
    chaine(a, [(-7.0, 3.5, 6.6), (-6.4, 3.4, 3.2)])
    for x, y in ((-6, -4), (7, -2), (-2, 6)):
        B.suspension(a, x, y, 14.2, 3.0, 1.1)
    a.point("entree", "marche", -2, -7, 0.5), a.point("box", "marche", -3.5, 7, 0.5)
    a.point("palefrenier", "pnj", 4.0, -2.0, 0.5, regard="-Y")


# ------------------------------------------------------------------------------------------------ hospice


def motif_bol(a, p="Accent"):
    a.extrude(p, [(-0.9, 0, 0.05), (0.9, 0, 0.05), (0.55, 0, -0.55), (-0.55, 0, -0.55)], (0, -0.14, 0), (False, True))
    for u in (-0.35, 0.3):
        a.tube("Sail", [(u, -0.1, 0.2), (u + 0.2, -0.1, 0.45), (u - 0.05, -0.1, 0.65), (u + 0.15, -0.1, 0.9)], 0.07, 4)


def hospice(a):
    """Hospice des gens de mer : longue façade calme à la chaux, porte au centre, banc."""
    w = 30
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(0, 0.5, 7, 9, 2.6), *[W(x, 4.2, 3.0, 5.6, arc=1.2) for x in (-11.4, -6.8, 6.8, 11.4)]),
                    niveau(15, 12, "chaux", *[W(x, 3.0, 2.8, 5.4, volets="Accent") for x in (-11.4, -5.7, 0, 5.7, 11.4)]),
                    niveau(27, 10, "chaux", *[W(x, 2.4, 2.6, 4.4, volets="Accent") for x in (-11.4, -5.7, 0, 5.7, 11.4)])], visite=(0,),
             dos={0: [W(-9, 4.5, 3, 5, tour=None), W(9, 4.5, 3, 5, tour=None)]})
    V.porte_libre(a, 0, l=7, arc=2.6, visitable=True, pp="Accent")
    M.socle(a, w, sauf=((-4.8, 4.8),))
    H.chaines_angle(a, w, 2.6, 36.6)
    M.bandeau(a, w, 15, -14)
    M.bandeau(a, w, 37, -14, h=0.9, s=0.8)
    V.toit_long(a, w, 37, 52, deb=1.3)
    for x in (-8, 8):
        F.lucarne(a, x, -12.0, 38.6, 4.6, 5.2, 7.0, forme="cuivre")
    F.cheminee(a, -10.5, 3, 45, 11), F.cheminee(a, 10.5, 3, 45, 11)
    for x in (-2.8, 2.8):                                           # clocheton à lanterne sur le faîte, sans cloche
        for y in (-1.6, 1.6):
            a.boite("Wood", (x * 0.8, y, 53.6), (0.45, 0.45, 4.6))
    a.boite("Glow", (0, 0, 54.0), (3.2, 2.0, 2.4))
    a.revol("Accent", (0, 0, 55.8), [(3.6, 0), (2.6, 0.8), (1.0, 2.0), (0.3, 3.4), (0.1, 4.6), (0, 4.8)], 8)
    F.enseigne(a, 9.2, -14, 14.4, motif_bol)
    for x in (-5.6, 5.6):
        F.potence(a, x, -14, 12.2, lg=1.8)
    for x in (-9.2, 9.2):
        B.banc(a, x, -15.8, 0, 6.4, h=2.0)
        a.col((x, -15.8, 1.1), (6.4, 1.6, 2.2))
    for x in (-13.6, 13.6):
        V.pot(a, x, -15.4, 0, 1.3)
        a.col((x, -15.4, 0.8), (2.0, 2.0, 1.6))
    V.fondation(a, w)
    V.col_coquille(a, w, 15, portes=[(0, 7, 10.0)])
    a.col((0, 0, 26), (w, 28, 22))
    V.col_toit_long(a, w, 37, 52, y0=-15.3)


def hospice_int(a):
    X = H.salle(a, 30)
    for s in (-1, 1):                                               # deux rangs de lits, rideaux sur tringle
        for y in (-7.4, 0.6, 8.6):
            B.lit(a, s * (X - 3.8), y, 0.5, rz=90 * s, l=3.8, L=7.0, couv="Accent")
            a.point("lit", "lit", s * (X - 3.8), y, 2.5)
        for y in (-3.4, 4.6):
            for i in range(7):
                a.boite("Sail", (s * (X - 1.0 - i * 0.55), y + 0.14 * (i % 2), 6.2), (0.55, 0.14, 7.0))
            a.poutre("Trim", (s * X, y, 9.8), (s * (X - 6.6), y, 9.8), 0.16)
            a.col((s * (X - 2.6), y, 6.2), (3.8, 0.4, 7.0))
    with a.at(0, 13.1, 0):
        B.cheminee_int(a, 0, 0, 0.5, 13.9, l=7.0)
    B.table(a, 0, 1.0, 0.5, 8.0, 3.2, rz=90)
    for y in (-2, 1.0, 4.0):
        B.bol(a, -0.6, y, 4.0), B.bol(a, 0.7, y + 0.8, 4.0)
    for s in (-1, 1):
        B.banc(a, s * 2.9, 1.0, 0.5, 7.0, rz=90)
    B.bougie(a, 0, -0.6, 4.0, 1.1)
    for y in (-6, 5):
        B.suspension(a, 0, y, 14.2, 3.4, 1.2)
    a.point("soignante", "pnj", -4.6, -3.0, 0.5, regard="-Y"), a.point("fond", "marche", 4.8, 8.0, 0.5)


# ------------------------------------------------------------------------------------------------ poste de garde


def poste(a):
    """Poste de garde : tour carrée de granit, chemin de ronde sur corbeaux, râtelier de piques."""
    w = 20
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(3.4, 0.5, 6, 9, 1.8), W(-5.2, 5.4, 2.4, 3.8)),
                    niveau(15, 14, "pierre", W(-5, 3.6, 2.6, 5, arc=1.0), W(5, 3.6, 2.6, 5, arc=1.0)),
                    niveau(29, 11, "pierre", W(0, 2.8, 2.6, 4.6, arc=1.0))], visite=(0,), dos={0: [W(-5, 6, 2.4, 4, tour=None)]})
    V.porte_libre(a, 3.4, arc=1.8, visitable=True)
    M.socle(a, w, sauf=((0.2, 6.6),))
    H.chaines_angle(a, w, 2.6, 39)
    M.bandeau(a, w, 15, -14)
    F.corbeaux(a, [-9.2 + 18.4 * i / 6 for i in range(7)], -14, 40, 1.6, p="Stone", l=1.0, h=2.6)
    a.boite("Stone", (0, -14.6, 40.6), (w, 2.6, 1.2))
    a.boite("Stone", (0, 0.7, 40.2), (w, 26.6, 0.4))
    for i in range(5):
        x = -8.4 + i * 4.2
        a.boite("Stone", (x, -15.3, 42.6), (2.6, 1.0, 2.8), j=0.03)
    for s in (-1, 1):
        for i in range(6):
            a.boite("Stone", (s * 9.5, -10.4 + i * 4.8, 42.2), (1.0, 2.8, 3.4), j=0.03)
        a.boite("Stone", (s * 9.5, 0.6, 40.9), (1.0, 26.4, 1.0))
    a.boite("Stone", (0, 13.4, 42.0), (w, 1.0, 3.2))
    # guérite couverte sur la plateforme
    a.mur("Wall", -6, 6, 49, 0.8, M.trous([dict(t="fen", x=0, z=42.5, l=4, h=4)]), z0=40.4, y=-7, dos=False)
    M.baie(a, dict(t="fen", x=0, z=42.5, l=4, h=4), -7, "Glow")
    for s in (-1, 1):
        a.face("Wall", [(s * 6, -7, 40.4), (s * 6, 7, 40.4), (s * 6, 7, 49), (s * 6, -7, 49)], (s, 0, 0))
    a.face("Wall", [(-6, 7, 40.4), (6, 7, 40.4), (6, 7, 49), (-6, 7, 49)], (0, 1, 0))
    with a.at(0, 0, 0):
        r = 9.6
        a.revol("Roof", (0, 0, 48.8), [(r, 0), (r * 0.62, 4.0), (r * 0.3, 7.6), (0.3, 10.4), (0, 10.6)], 4, rot(0, 0, 45))
    a.revol("Accent", (0, 0, 59.2), [(0.4, 0), (0.55, 0.5), (0.1, 1.1), (0.08, 6.4), (0, 6.6)], 7)
    a.extrude("Accent", [(0.1, 0, 65.4), (5.0, 0, 64.6), (3.6, 0, 63.6), (5.0, 0, 62.6), (0.1, 0, 62.4)], (0, 0.2, 0))
    # bannière unie, râtelier, brasero
    for i in range(4):
        a.boite("Accent", (-5.2 + 0.0, -14.35 - 0.06 * (i % 2), 26.5 - i * 2.6), (3.6, 0.2, 2.6))
    a.poutre("Trim", (-7.4, -14.5, 28.0), (-3.0, -14.5, 28.0), 0.25)
    for z in (1.6, 6.4):
        a.poutre("Wood", (-9.2, -15.2, z), (-2.0, -15.2, z), 0.4)
    for x in (-9.0, -2.2):
        a.poutre("Wood", (x, -15.2, 0), (x, -15.2, 7.0), 0.5)
    for i in range(6):
        x = -8.0 + i * 1.05
        a.poutre("Wood", (x, -15.6, 0), (x, -15.1, 10.0), 0.22)
        a.poutre("Trim", (x, -15.1, 10.0), (x, -15.04, 11.6), 0.5, 0.12, l2=0.05, h2=0.05)
    a.col((-5.6, -15.3, 5.6), (7.8, 1.2, 11.2))
    for k in range(3):
        t = TAU * k / 3
        a.poutre("Trim", (8.4 + 1.1 * math.cos(t), -16.6 + 1.1 * math.sin(t), 0), (8.4, -16.6, 3.2), 0.22)
    a.revol("Trim", (8.4, -16.6, 3.0), [(0.4, 0), (1.1, 1.0), (1.2, 1.3), (0.95, 1.3), (0.0, 0.8)], 9)
    a.revol("Glow", (8.4, -16.6, 3.9), [(0.9, 0), (0.55, 0.7), (0, 1.8)], 7)
    a.point("brasero", "feu", 8.4, -16.6, 5.2, portee=20, couleur=[255, 150, 60])
    a.col((8.4, -16.6, 2.4), (2.4, 2.4, 4.8))
    F.potence(a, -1.4, -14, 12.4, lg=2.2)
    V.fondation(a, w)
    V.col_coquille(a, w, 15, portes=[(3.4, 6, 9.5)])
    a.col((0, 0, 27.5), (w, 28, 25))
    a.col((0, 0, 44.6), (12, 14, 9.2))
    a.col((0, -15.0, 42.0), (w, 1.8, 4)), a.col((0, 13.4, 42), (w, 1.0, 4))
    for s in (-1, 1):
        a.col((s * 9.5, 0, 42), (1.0, 28, 4))


def poste_int(a):
    X = H.salle(a, 20, "dalles")
    # cellule à barreaux au fond à gauche
    for x in [-X + 0.3 + i * 0.85 for i in range(11)]:
        a.poutre("Trim", (x, 4.0, 0.5), (x, 4.0, 14.4), 0.24)
    for y in [4.8 + i * 0.85 for i in range(10)]:
        a.poutre("Trim", (-0.3, y, 0.5), (-0.3, y, 14.4), 0.24)
    for z in (1.2, 9.0):
        a.poutre("Trim", (-X, 4.0, z), (-0.3, 4.0, z), 0.35)
        a.poutre("Trim", (-0.3, 4.0, z), (-0.3, 13.1, z), 0.35)
    a.col(((-X - 0.3) / 2, 4.0, 7.4), (X - 0.3, 0.5, 13.8)), a.col((-0.3, 8.6, 7.4), (0.5, 9.2, 13.8))
    B.lit(a, -X + 3.9, 10.6, 0.5, rz=90, l=3.4, L=6.8)
    with a.at(X, 0, 0, rz=-90):
        a.boite("Wood", (-3.0, -0.4, 2.0), (8.0, 0.8, 0.5)), a.boite("Wood", (-3.0, -0.3, 8.0), (8.0, 0.6, 0.5))
        for i in range(7):
            x = -6.2 + i * 1.05
            a.poutre("Wood", (x, -0.9, 0.5), (x, -0.6, 10.4), 0.2)
            a.poutre("Trim", (x, -0.6, 10.4), (x, -0.58, 11.8), 0.45, 0.12, l2=0.05, h2=0.05)
        a.col((-3.0, -0.7, 6.0), (8.0, 1.4, 11.0))
    B.table(a, -3.4, -4.0, 0.5, 6.0, 3.4)
    for y in (-1.4, -6.6):
        B.banc(a, -3.4, y, 0.5, 5.4)
    B.bougie(a, -4.8, -4.0, 4.0), B.bol(a, -2.6, -3.6, 4.0), B.bol(a, -3.8, -4.8, 4.0)
    a.boite("Sail", (-1.6, -4.4, 4.05), (1.8, 1.3, 0.05), rot(0, 0, 10))
    B.coffre(a, -X + 1.6, -8.0, 0.5, rz=90)
    F.tonneau(a, 7.4, 10.8, 0.5, 1.1, 2.8)
    a.col((7.4, 10.8, 1.9), (2.1, 2.1, 2.8))
    for x, y in ((-3, -4), (4, 6)):
        B.suspension(a, x, y, 14.2, 3.4, 1.1)
    a.point("garde", "pnj", 2.6, -0.6, 0.5, regard="-Y"), a.point("cellule", "marche", 2.0, 8.0, 0.5)


# ------------------------------------------------------------------------------------------------ Oreline


def oreline(a):
    """La maison d'Oreline, marchande : devanture cintrée, balcon, haut pignon et girouette en bateau."""
    w = 22
    V.etages(a, w, [niveau(0, 15, "pierre", V.T(-6.0, 0.5, 6, 9, 2.0), W(4.8, 3.4, 8.6, 6.4, carreaux=(5, 3), arc=2.0)),
                    niveau(15, 14, "chaux", W(-6, 0.8, 3.4, 8.0, arc=1.2), W(0, 0.8, 3.4, 8.0, arc=1.2), W(6, 0.8, 3.4, 8.0, arc=1.2)),
                    niveau(29, 11, "chaux", W(-5, 2.6, 3.2, 5, volets="Accent"), W(5, 2.6, 3.2, 5, volets="Accent"))], visite=(0,),
             dos={0: [W(6.4, 4.5, 3, 5, tour=None)]})
    V.porte_libre(a, -6.0, arc=2.0, visitable=True, pp="Accent")
    M.socle(a, w, sauf=((-9.2, -2.8),))
    H.chaines_angle(a, w, 2.6, 39.4)
    H.balcon(a, -9.0, 9.0, 15.5, 2.4)
    M.bandeau(a, w, 29, -14, h=0.6, s=0.35)
    M.bandeau(a, w, 40, -14, h=0.9, s=0.7)
    prof = [(-11, 40), (-6, 49), (0, 58)]
    H.toit_front(a, w, 40, prof, y0=-15.8, baies=[dict(t="rond", x=0, z=45.6, l=3.6, h=3.6)])
    with a.at(0, -15.8, 58.2):                                      # girouette : une petite voile
        a.poutre("Trim", (0, 0, 0), (0, 0, 4.6), 0.2)
        a.extrude("Trim", [(-2.0, 0, 2.0), (2.0, 0, 2.0), (1.3, 0, 1.2), (-1.4, 0, 1.2)], (0, 0.18, 0))
        a.extrude("Accent", [(0.15, 0.02, 2.3), (1.7, 0.02, 2.3), (0.15, 0.02, 4.8)], (0, 0.14, 0))
    F.cheminee(a, 5.8, 5, 47, 13)
    F.enseigne(a, 10.2, -14, 14.0, V.motif_voile, lg=3.6)
    F.potence(a, -10.2, -14, 12.0, lg=2.0)
    for x in (-7.4, 0, 7.4):
        V.pot(a, x, -15.6, 15.5, 0.9)
    for x, y in ((1.6, -15.6), (4.0, -15.9)):
        F.tonneau(a, x, y, 0, 0.95, 2.4)
    F.sac(a, 6.4, -15.4, 0, 1.0, 2.0), F.sac(a, 8.2, -15.6, 0, 0.9, 1.8, rz=40)
    a.col((4.6, -15.7, 1.2), (8.8, 2.2, 2.4))
    V.fondation(a, w)
    V.col_coquille(a, w, 15, portes=[(-6.0, 6, 9.5)])
    a.col((0, 0, 27.5), (w, 28, 25))
    H.col_toit(a, w, prof)


def oreline_int(a):
    X = H.salle(a, 22)
    # comptoir de marchande
    a.boite("Wood", (2.6, 2.0, 3.65), (10.0, 2.6, 0.35), j=0.03)
    for i in range(7):
        a.boite("Wood", (-1.8 + i * 1.45, 1.1, 2.0), (1.38, 0.3, 3.0), j=0.03, sans="z-")
    for x in (-2.2, 7.4):
        a.boite("Wood", (x, 2.0, 2.0), (0.35, 2.2, 3.0))
    a.col((2.6, 2.0, 2.1), (10.0, 2.6, 3.4))
    B.livres(a, -1.6, -0.2, 2.0, 3.82)
    a.boite("Sail", (1.2, 1.6, 3.86), (2.0, 1.4, 0.06), rot(0, 0, -8))
    B.bougie(a, 3.2, 2.2, 3.82, 0.9)
    a.revol("Accent", (6.0, 2.0, 3.82), [(0.5, 0), (0.45, 0.12), (0.12, 0.25), (0.1, 1.9), (0, 2.0)], 9)
    a.poutre("Accent", (4.9, 2.0, 5.6), (7.1, 2.0, 5.5), 0.12)
    for x in (4.9, 7.1):
        a.revol("Accent", (x, 2.0, 4.5), [(0.1, 0), (0.45, 0.1), (0.55, 0.24), (0, 0.1)], 9)
        a.tube("Rope", [(x, 2.0, 4.7), (x, 2.0, 5.55)], 0.04, 3)
    # au mur du fond : marchandises et la maquette du bateau de son père
    with a.at(0, 13.1, 0):
        B.rayon(a, -7.0, -0.9, 0.5, 5.6, 9.4, 1.6, 4, contenu="pots")
        B.rayon(a, 4.0, -0.9, 0.5, 5.6, 9.4, 1.6, 4)
        a.boite("Wood", (-1.6, -0.9, 6.4), (4.8, 1.8, 0.35))
        F.corbeaux(a, (-3.4, 0.2), 0, 6.2, 1.2, l=0.4, h=1.6)
        a.extrude("Wood", [(-3.4, -1.1, 7.2), (0.0, -1.1, 7.2), (0.6, -1.1, 8.0), (-3.7, -1.1, 7.9)], (0, 0.7, 0))
        a.boite("Wood", (-1.6, -0.75, 6.9), (2.6, 0.5, 0.6))
        for x, h in ((-2.6, 3.0), (-0.9, 3.6)):
            a.poutre("Wood", (x, -0.75, 8.0), (x, -0.75, 8.0 + h), 0.12)
            a.extrude("Sail", [(x - 0.8, -0.8, 8.5), (x + 0.8, -0.8, 8.5), (x + 0.6, -0.8, 7.6 + h), (x - 0.6, -0.8, 7.6 + h)], (0, 0.08, 0))
        B.carte_murale(a, -1.6, -0.05, 11.8, 4.6, 2.6)
    for x, y in ((8.4, -9.6), (8.6, -6.6), (6.2, -10.4)):
        F.caisse(a, x, y, 0.5, (2.4, 2.4, 2.2), rz=a.u(-12, 12))
        a.col((x, y, 1.6), (2.6, 2.6, 2.2))
    for x, y in ((-8.2, 4.0), (-8.6, 6.4), (-7.0, 5.4)):
        F.sac(a, x, y, 0.5, 1.0, 2.4)
    a.col((-7.9, 5.2, 1.7), (3.8, 4.2, 2.4))
    with a.at(-X, 0, 0, rz=90):
        B.cheminee_int(a, -5.0, 0, 0.5, 13.9, l=5.4)
    B.table(a, -4.0, -5.0, 0.5, 3.6, 3.0)
    B.chaise(a, -4.0, -2.8, 0.5), B.chaise(a, -4.0, -7.2, 0.5, rz=180)
    B.bol(a, -3.4, -4.6, 4.0), B.bouteille(a, -4.6, -5.4, 4.0)
    B.tapis(a, 1.4, -6.0, 0.5, 5.0, 6.0)
    for x, y in ((-3, -4), (2.6, 4)):
        B.suspension(a, x, y, 14.2, 3.4, 1.1)
    a.point("oreline", "pnj", 2.6, 5.2, 0.5, regard="-Y"), a.point("fond", "marche", -2.0, 9.0, 0.5)
    a.point("comptoir", "interaction", 2.6, 0.0, 0.5)


def _s(nom, titre, fn, interieur, coul, notes, **k):
    V.modele(nom, titre, "B", "lieu", fn, notes, coul=coul, alias=V.BATI, max_pieces=8, visitable=True, interieur=interieur, **k)


_s("mareval_criee", "La criée", criee, None, {"Stone": V.GRANIT, "Wall": (170, 160, 140), "Accent": (116, 160, 148)},
   "Halle ouverte de 52 studs avec quai de déchargement côté -Y (mer). Sol à z 0,5.", plus={"entree": {"pos": [0, -19, 0.5]}})
_s("mareval_forge", "La forge du port", forge, forge_int, {"Stone": V.GRANIT_B, "Accent": (150, 92, 70)},
   "Largeur 28. Arche toujours ouverte, sans vantail.", plus={"largeur": 28, "entree": {"pos": [-3, -18, 0]}})
_s("mareval_ecurie", "L'écurie", ecurie, ecurie_int, {"Stone": V.GRANIT_R, "Wall": V.CREME, "Accent": (190, 156, 92)},
   "Largeur 30. Porte charretière toujours ouverte, quatre stalles.", plus={"largeur": 30, "entree": {"pos": [-2, -18, 0]}})
_s("mareval_hospice", "L'hospice", hospice, hospice_int, {"Stone": V.GRANIT, "Wall": (222, 220, 208), "Accent": (100, 136, 150)},
   "Largeur 30. Six lits, grand âtre.", plus={"largeur": 30})
_s("mareval_poste_de_garde", "Le poste de garde", poste, poste_int, {"Stone": V.GRANIT_B, "Accent": (156, 72, 64)},
   "Largeur 20. Tour carrée, cellule au rez.", plus={"largeur": 20}, ratio2=0.18)
_s("mareval_maison_oreline", "La maison d'Oreline", oreline, oreline_int, {"Stone": V.GRANIT, "Wall": (212, 168, 118), "Accent": (60, 122, 128)},
   "Largeur 22. Boutique de la marchande Oreline.", plus={"largeur": 22})
