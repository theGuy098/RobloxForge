"""Ponts de route au niveau A (demande 26) : arc de pierre, bois couvert, suspendu à pylônes, gué, pont de lianes, radeau-bac.

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/ponts_route.py -- [--only a,b]          exporte GLB, LOD1 et manifeste
    sh tools/blender/file4.sh art/blender/carte/ponts_route.py -- --marche              essai de marche sur les assemblages
    sh tools/blender/file4.sh art/blender/carte/ponts_route.py -- --planche [--cases 0,3]
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- ponts_route

Repère : axe du pont le long de X, z = 0 au niveau de la route sur les berges (bac et gué : voir `eau` au manifeste).
S'appuie sur brechemoulin_outils.py (lu, jamais modifié).
"""
import json
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
import brechemoulin_outils as B  # noqa: E402
from mathutils import Matrix, Vector  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

O = B.O
DOMAINE = B.DOMAINE = O.DOMAINE = "ponts_route"
SORTIE = B.SORTIE = O.SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = B.BROUILLON = O.BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/ponts_route"
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp, TAU = B.lerp, math.tau

TEINTES = dict(
    Taille=((206, 196, 172), "Pierre"), TailleB=((188, 178, 156), "Pierre"), TailleC=((222, 214, 190), "Pierre"), Coiffe=((232, 224, 200), "Pierre"),
    Pave=((158, 148, 132), "Pave"), PaveB=((138, 130, 118), "Pave"),
    Planche=((166, 128, 88), "Planches"), PlancheB=((146, 110, 76), "Planches"),
    Rondin=((108, 80, 56), "Bois"), Poutre=((92, 68, 50), "Bois"),
    Tuile=((132, 92, 66), "Toit"), TuileB=((112, 80, 60), "Toit"),
    Corde=((196, 168, 116), "Corde"), Liane=((104, 122, 64), "Liane"), Feuille=((112, 148, 70), "Liane"),
    Fer=((76, 74, 76), "Fer"), Lueur=((236, 178, 96), "Glow"),
    _matieres=dict(Pierre=("Limestone", "pierre_lisse"), Pave=("Cobblestone", "pierre_champs"), Planches=("WoodPlanks", "parquet"), Bois=("Wood", "bois"),
                   Toit=("WoodPlanks", "bois"), Corde=("Fabric", None), Liane=("Fabric", None), Fer=("Metal", "metal_martele"), Glow=("Neon", None)),
    _mousse=0.0, _usure=.9, _ao=.5)

MODELES = []


def modele(nom, type_, notes, prof, raccords, **plus):
    def deco(fn):
        MODELES.append(dict(nom=nom, fn=fn, type=type_, notes=notes, prof=prof, raccords=raccords, plus=plus))
        return fn
    return deco


# ------------------------------------------------------------------------------------------------ formes communes
def rondin(m, a, b, r, n=9, cle="Rondin", fin=.9):
    """Fût à bouts chanfreinés, fermé."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    s = d.orthogonal().normalized()
    q = d.cross(s)
    n = 5 if m.lod else n
    c = min(r * .35, (b - a).length * .2)
    R = ((a, r * .7), (a + d * c, r), (b - d * c, r * fin), (b, r * fin * .7))
    P = [tuple(o + (s * math.cos(TAU * i / n) + q * math.sin(TAU * i / n)) * k) for o, k in R for i in range(n)]
    F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(3) for i in range(n)]
    m.ajoute(cle, P, F + [tuple(range(n))[::-1], tuple(range(3 * n, 4 * n))])


def prisme(m, cle, poly, y0, y1):
    """Contour (x, z) extrudé de y0 à y1 : volume fermé."""
    n = len(poly)
    P = [(x, y, z) for y in (y0, y1) for x, z in poly]
    m.ajoute(cle, P, [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i + n, (i + 1) % n + n, (i + 1) % n, i) for i in range(n)])


def bande(m, cle, bas, zt, y0, y1):
    """Massif à dessous profilé (x, z) et dessus plat : une bande fermée, sans grande face concave."""
    n = len(bas)
    P = [(x, y, z) for x, zb in bas for y, z in ((y0, zb), (y1, zb), (y1, zt), (y0, zt))]
    F = [(i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j) for i in range(n - 1) for j in range(4)]
    m.ajoute(cle, P, F + [(3, 2, 1, 0), tuple((n - 1) * 4 + j for j in range(4))])


def pierre(m, x0, x1, y0, y1, z0, z1, cle=None, b=.14):
    cle = cle or m.rng.choice(("Taille", "Taille", "TailleB", "TailleC"))
    m.biseau(cle, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), min(b, (z1 - z0) * .3, (x1 - x0) * .3))


def plancher(m, x0, x1, W, z=0.0, pas=1.5, ep=.5, z_de=None):
    """Planches en travers, dessus à z (ou z_de(x))."""
    n = max(1, round((x1 - x0) / (pas * (2 if m.lod else 1))))
    p = (x1 - x0) / n
    for i in range(n):
        x = x0 + p * (i + .5)
        h = z_de(x) if z_de else z
        a = math.atan2(z_de(x + p / 2) - z_de(x - p / 2), p) if z_de else 0
        with m.a(x, m.u(-.07, .07), h - ep / 2 - (i % 2) * .02, m=Matrix.Rotation(-a, 4, "Y")):
            m.biseau("Planche" if m.rng.random() < .75 else "PlancheB", (0, 0, 0), (p - .05, W + m.u(-.15, .15), ep), .06)


def paves(m, x0, x1, W, z, nx, ny, cle=("Pave", "PaveB"), h=.3, jeu=.14):
    """Dalles irrégulières en rangs décalés, dessus à z."""
    px = (x1 - x0) / nx
    for i in range(nx):
        Y = [-W / 2] + [-W / 2 + W / ny * (j + (i % 2) * .5 + m.u(-.15, .15)) for j in range(1 - i % 2, ny)] + [W / 2]
        for a, b in zip(Y, Y[1:]):
            m.biseau(m.rng.choice(cle), (x0 + px * (i + .5), (a + b) / 2, z - h / 2 - m.u(0, .03)), (px - jeu, b - a - jeu, h), .09)


def feuille(m, p, s=1.0):
    p = Vector(p)
    a = m.u(0, TAU)
    u = Vector((math.cos(a), math.sin(a), m.u(-.4, .1))) * .4 * s
    v = u.cross(Vector((0, 0, 1))).normalized() * .22 * s
    n = u.cross(v).normalized() * .05
    Q = [p, p + u * .5 + v, p + u, p + u * .5 - v, p + u * .5 + n, p + u * .5 - n]
    m.ajoute("Feuille", [tuple(q) for q in Q], [f for i in range(4) for f in ((i, (i + 1) % 4, 4), ((i + 1) % 4, i, 5))])


def lanterne(m, x, y, z):
    m.tour("Fer", [(.05, 0), (.5, .1), (.45, .25)], 6, x, y, z)
    m.tour("Lueur", [(.34, .2), (.42, .7), (.34, 1.1)], 6, x, y, z)
    m.tour("Fer", [(.45, 1.05), (.6, 1.15), (.05, 1.6)], 6, x, y, z)


# ================================================================================================ 1. arc de pierre
L_ARC, W_ARC, PIED = 40.0, 16.0, 24.0


def arc_z(x, demi=17.0, naissance=-17.0, fleche=13.5):
    return naissance + fleche * math.sqrt(max(0, 1 - (x / demi) ** 2))


def parapet_pierre(m, x0, x1, y):
    n = max(1, round((x1 - x0) / (8 if m.lod else 3.3)))
    p = (x1 - x0) / n
    for i in range(n):
        a = x0 + i * p
        pierre(m, a + .03, a + p - .03, y - .5, y + .5, -.1, 2.9)
        pierre(m, a + .01, a + p - .01, y - .7, y + .7, 2.9, 3.45, "Coiffe")
    m.col(((x0 + x1) / 2, y, 2.0), (x1 - x0, 1.4, 4.0))


@modele("pont_arc_travee", "arc_pierre", "Travée en arc de 40, tablier pavé de 16 à z = 0, demi-pile à chaque bout : répéter tous les 40 studs. Piles jusqu'à z = -24.",
        prof=PIED, raccords=[[-20, 0, 0], [20, 0, 0]], longueur=L_ARC, largeur=W_ARC)
def arc_travee(m):
    half, K = L_ARC / 2, 10 if m.lod else 24
    xs = [-17 * math.cos(math.pi * i / K) for i in range(K + 1)]
    bande(m, "TailleB", [(-half, -PIED), (-17.01, -PIED)] + [(x, arc_z(x)) for x in xs] + [(17.01, -PIED), (half, -PIED)], -.3, -8.9, 8.9)
    paves(m, -half, half, W_ARC, 0.0, 8 if m.lod else 24, 3 if m.lod else 8)
    n = 11 if m.lod else 23                                   # claveaux
    for s in (-1, 1):
        for i in range(n):
            t0, t1 = math.pi * i / n + .006, math.pi * (i + 1) / n - .006
            cle_voute = i == n // 2
            ep = 2.6 if cle_voute else 2.0 + .15 * (i % 2)
            A = [(-17 * math.cos(t), -17 + 13.5 * math.sin(t)) for t in (t0, t1)]
            C = [(-(17 + ep * .8) * math.cos(t), -17 + (13.5 + ep) * math.sin(t)) for t in (t0, t1)]
            quad = [A[0], A[1], C[1], C[0]]
            prisme(m, "Coiffe" if cle_voute else m.rng.choice(("Taille", "TailleC")), quad, *sorted((s * 8.7, s * (9.55 if cle_voute else 9.3))))
        z = -PIED + .1                                        # assises des tympans
        j = 0
        while z < -1.3:
            h = min(2.3 if not m.lod else 4.6, -1.2 - z)
            x = -half
            while x < half - .1:
                lg = m.u(3.0, 5.0) * (1.8 if m.lod else 1) * (1 if x > -half or not j % 2 else .55)
                b = half if half - x - lg < 2 else x + lg

                def libre(u):
                    return abs(u) >= 19.4 or (abs(u) < 17 and z > arc_z(u) + 2.7) or (abs(u) >= 17 and z > -15.5)
                c = (x + b) / 2
                if all(libre(u) for u in (x + .2, c, b - .2)) or (min(abs(x), abs(b)) >= 17):
                    pierre(m, x + .04, b - .04, *sorted((s * 8.75, s * 9.12)), z + .04, z + h - .04)
                x = b
            z, j = z + h, j + 1
        pierre(m, -half + .02, half - .02, *sorted((s * 8.6, s * 9.55)), -1.2, -.05, "Coiffe")   # bandeau
        parapet_pierre(m, -half, half, s * 8.6)
        for x, sg in ((-half, 1), (half, -1)):                 # demi avant-bec et pilastre
            for z0, z1 in ((-PIED, -17.6), (-17.6, -12.0)):
                P = [(x, s * 9.0, z0), (x + sg * 3.2, s * 9.0, z0), (x, s * 12.6, z0)]
                m.ajoute("TailleB", P + [(a, b, z1) for a, b, _ in P], ((0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)))
            P = [(x, s * 9.0, -12.0), (x + sg * 3.4, s * 9.0, -12.0), (x, s * 12.9, -12.0)]
            m.ajoute("Coiffe", P + [(x, s * 9.1, -9.6)], ((0, 2, 1), (0, 1, 3), (1, 2, 3), (2, 0, 3)))
            pierre(m, *sorted((x, x + sg * 1.6)), *sorted((s * 8.9, s * 10.0)), -12.0, -1.2, "TailleB")
            pierre(m, *sorted((x, x + sg * 1.1)), *sorted((s * 7.9, s * 9.6)), 3.2, 4.3, "Coiffe")
    m.col((0, 0, -1.5), (L_ARC, 18.4, 3.0))
    for x in (-18.5, 18.5):
        m.col((x, 0, (-PIED - 3) / 2), (3.0, 18.0, PIED - 3))
    for i in range(8):                                         # reins de la voûte
        a, b = -17 + i * 4.25, -12.75 + i * 4.25
        bas = max(arc_z(a), arc_z(b))
        if bas < -4:
            m.col(((a + b) / 2, 0, (bas - 3) / 2), (4.25, 18.0, -3 - bas))


@modele("pont_arc_culee", "arc_pierre", "Culée : raccord à la travée en x = 0, s'étend de 10 vers la berge (-X). La tourner de 180 à l'autre bout.",
        prof=PIED, raccords=[[0, 0, 0], [-10, 0, 0]], longueur=10.0, largeur=W_ARC)
def arc_culee(m):
    prisme(m, "TailleB", [(-10, -12), (-6, -PIED), (0, -PIED), (0, -.3), (-10, -.3)], -8.9, 8.9)
    paves(m, -10, 0, W_ARC, 0.0, 3 if m.lod else 6, 3 if m.lod else 8)
    for s in (-1, 1):
        z = -9.0
        while z < -1.3:
            for a, b in ((-9.95, -6.6), (-6.6, -3.1), (-3.1, -.05)):
                pierre(m, a + .04, b - .04, *sorted((s * 8.75, s * 9.12)), z + .04, min(z + 2.6, -1.2) - .04)
            z += 2.6
        pierre(m, -9.98, -.02, *sorted((s * 8.6, s * 9.55)), -1.2, -.05, "Coiffe")
        parapet_pierre(m, -9.0, 0, s * 8.6)
        x, y = -9.6, s * 8.9                                    # pilier d'entrée
        pierre(m, x - 1.3, x + 1.3, y - 1.3, y + 1.3, -1.0, 4.6, "TailleB", .2)
        pierre(m, x - 1.6, x + 1.6, y - 1.6, y + 1.6, 4.6, 5.3, "Coiffe", .2)
        m.tour("Coiffe", [(1.1, 0), (.5, .4), (.75, .8), (.7, 1.3), (.05, 1.7)], 8, x, y, 5.25)
        m.col((x, y, 2.5), (2.6, 2.6, 7.0))
    m.col((-5, 0, -1.5), (10.0, 18.4, 3.0)), m.col((-3, 0, -13), (6.0, 18.0, 20.0))


# ================================================================================================ 2. bois couvert
L_BOIS = 20.0


def toit_bois(m, x0, x1):
    ze, zf, ye = 14.0, 21.0, 11.2
    for s in (-1, 1):
        a, b = Vector((0, s * ye, ze - .3)), Vector((0, 0, zf))
        m.hexa("Poutre", [(x0, a.y, a.z), (x1, a.y, a.z), (x1, b.y, b.z), (x0, b.y, b.z)],
               [(x0, a.y, a.z + .35), (x1, a.y, a.z + .35), (x1, b.y, b.z + .35), (x0, b.y, b.z + .35)])
        rangs = 3 if m.lod else 8
        pente = math.atan2(zf - ze + .3, ye)
        lg = math.hypot(zf - ze + .3, ye) / rangs
        for j in range(rangs):
            c = a.lerp(b, (j + .5) / rangs) + Vector((0, 0, .5))
            n = 1 if m.lod else max(2, round((x1 - x0) / 2.6))
            X = [x0] + [lerp(x0, x1, i / n) + m.u(-.5, .5) for i in range(1, n)] + [x1]
            for u, v in zip(X, X[1:]):
                with m.a((u + v) / 2, c.y + m.u(-.08, .08), c.z, m=Matrix.Rotation(-s * (pente - .07), 4, "X")):
                    m.biseau("Tuile" if m.rng.random() < .7 else "TuileB", (0, 0, 0), (v - u - .04, lg + .35, .28), .05)
    m.poutre("Poutre", (x0, 0, zf + .55), (x1, 0, zf + .55), .9, .7)


def flanc_couvert(m, x0, x1, s):
    y = s * 8.6
    n = 1 if m.lod else round((x1 - x0) / 1.25)
    p = (x1 - x0) / n
    for i in range(n):
        m.biseau("Planche" if i % 3 else "PlancheB", (x0 + p * (i + .5), y + m.u(-.03, .03), 1.6), (p - .03, .4, 4.1 + m.u(-.1, .1)), .07)
    for z, h in ((3.85, .5), (.15, .45)):
        m.poutre("Poutre", (x0, s * 8.32, z), (x1, s * 8.32, z), .35, h)
        m.poutre("Poutre", (x0, s * 8.9, z), (x1, s * 8.9, z), .3, h)
    m.poutre("Poutre", (x0, y, 13.7), (x1, y, 13.7), .9, 1.0)
    m.col(((x0 + x1) / 2, y, 2.2), (x1 - x0, .8, 4.4))


def poteau_couvert(m, x, s):
    y = s * 8.75
    m.poutre("Rondin", (x, y, -1.4), (x, y, 14.0), .9, .9, g=.02)
    m.col((x, y, 9.0), (.9, .9, 9.6))
    for d in (-1, 1):
        m.poutre("Poutre", (x, y, 11.0), (x + d * 2.4, y, 13.5), .45, .45)


@modele("pont_couvert_travee", "bois_couvert", "Travée couverte de 20 : tablier de 16 à z = 0, hauteur libre 13, palée de pieux au milieu. Répéter tous les 20 studs.",
        prof=PIED, raccords=[[-10, 0, 0], [10, 0, 0]], longueur=L_BOIS, largeur=16.0)
def couvert_travee(m):
    plancher(m, -10, 10, 16.6)
    for y in (-7.0, -2.4, 2.4, 7.0):
        m.poutre("Poutre", (-10, y, -1.0), (10, y, -1.0), .8, 1.0)
    for s in (-1, 1):
        flanc_couvert(m, -10, 10, s)
        for x in (-7.5, -2.5, 2.5, 7.5):
            poteau_couvert(m, x, s)
        for a, b in ((-7.5, -2.5), (2.5, 7.5)):                  # croix de contreventement
            m.poutre("Poutre", (a, s * 8.75, 4.2), (b, s * 8.75, 13.2), .4, .4)
            m.poutre("Poutre", (b, s * 8.75, 4.2), (a, s * 8.75, 13.2), .36, .36)
        lanterne(m, 0, s * 7.9, 10.6)
        m.poutre("Fer", (0, s * 7.9, 12.1), (0, s * 8.0, 13.5), .12)
        rondin(m, (0, s * 8.0, -PIED), (0, s * 6.8, -1.6), .85)
        m.col((0, s * 7.4, -13), (2.2, 2.2, 22.0))
        m.poutre("Rondin", (0, s * 7.8, -16), (0, -s * 7.0, -3), .5, .5)
        for d in (-1, 1):
            m.poutre("Rondin", (0, s * 7.2, -7.5), (d * 7.0, s * 7.0, -1.2), .6, .6)
    m.poutre("Rondin", (0, -9.4, -2.0), (0, 9.4, -2.0), 1.1, 1.0)
    for x in (-7.5, -2.5, 2.5, 7.5):
        m.poutre("Poutre", (x, -9.2, 13.9), (x, 9.2, 13.9), .6, .7)
        m.poutre("Poutre", (x, 0, 13.9), (x, 0, 20.8), .5, .5)
    toit_bois(m, -10, 10)
    m.col((0, 0, -.75), (20.0, 17.4, 1.5))


@modele("pont_couvert_culee", "bois_couvert", "Portail et culée : raccord en x = 0, s'étend de 8 vers la berge (-X). La tourner de 180 à l'autre bout.",
        prof=PIED, raccords=[[0, 0, 0], [-8, 0, 0]], longueur=8.0, largeur=16.0)
def couvert_culee(m):
    plancher(m, -8, 0, 16.6)
    prisme(m, "TailleB", [(-8, -9), (-3, -PIED), (0, -PIED), (0, -.6), (-8, -.6)], -9.0, 9.0)
    for s in (-1, 1):
        z = -9.0
        while z < -1.0:
            for a, b in ((-7.95, -4.4), (-4.4, -.05)):
                pierre(m, a + .04, b - .04, *sorted((s * 8.8, s * 9.35)), z + .04, min(z + 2.6, -.55) - .04)
            z += 2.6
        flanc_couvert(m, -7, 0, s)
        poteau_couvert(m, -2.5, s)
        y = s * 8.9                                             # poteau de portail sur son dé
        pierre(m, -8.1, -5.9, y - 1.1, y + 1.1, -.8, 1.6, "Coiffe", .2)
        m.poutre("Rondin", (-7, y, 1.5), (-7, y, 14.2), 1.3, 1.3)
        m.col((-7, y, 7.2), (1.8, 2.0, 14.6))
        m.poutre("Poutre", (-7, y, 10.2), (-7, s * 5.4, 13.8), .7, .7)
        lanterne(m, -8.0, s * 7.9, 8.0)
        m.poutre("Fer", (-7.2, s * 8.6, 9.6), (-8.0, s * 7.9, 9.6), .15)
    m.poutre("Rondin", (-7, -9.8, 14.4), (-7, 9.8, 14.4), 1.3, 1.2)
    n = 6 if m.lod else 16                                      # pignon de planches
    p = 21.0 / n
    for i in range(n):
        y = -10.5 + p * (i + .5)
        h = 14.9 + 6.2 * max(0, 1 - (abs(y) + p / 2) / 11.2)
        m.hexa("PlancheB" if i % 2 else "Planche", [(-7.2, y - p / 2 + .02, 14.8), (-6.7, y - p / 2 + .02, 14.8), (-6.7, y + p / 2 - .02, 14.8), (-7.2, y + p / 2 - .02, 14.8)],
               [(-7.2, y - p / 2 + .02, h + .3), (-6.7, y - p / 2 + .02, h + .3), (-6.7, y + p / 2 - .02, h + .3), (-7.2, y + p / 2 - .02, h + .3)])
    for s in (-1, 1):
        m.poutre("Poutre", (-8.1, s * 11.3, 13.9), (-8.1, 0, 21.4), .4, .9)
    toit_bois(m, -8.0, 0)
    m.col((-4, 0, -.75), (8.0, 17.4, 1.5)), m.col((-2.5, 0, -12), (5.0, 18.0, 22.0)), m.col((-6.95, 0, 17.0), (.6, 14.0, 5.0))


# ================================================================================================ 3. suspendu à pylônes
Y_CABLE, H_PYL = 10.4, 26.0


@modele("pont_suspendu_travee", "suspendu", "Tablier de 20 (largeur 16, z = 0), garde-corps à croisillons. Répéter entre les deux pylônes (portées multiples de 40 pour les câbles).",
        prof=3.0, raccords=[[-10, 0, 0], [10, 0, 0]], longueur=20.0, largeur=16.0)
def suspendu_travee(m):
    plancher(m, -10, 10, 17.0)
    for s in (-1, 1):
        m.poutre("Poutre", (-10, s * 8.4, -.9), (10, s * 8.4, -.9), 1.0, 1.0)
        m.poutre("Poutre", (-10, s * 8.5, 4.0), (10, s * 8.5, 4.0), .6, .5)
        m.poutre("Poutre", (-10, s * 8.5, .35), (10, s * 8.5, .35), .45, .7)
        for x in (-7.5, -2.5, 2.5, 7.5):
            rondin(m, (x, s * 8.55, -1.4), (x, s * 8.55, 4.5), .34, 8)
        for a in (-10, -5, 0, 5):
            for d in (0, 1):
                m.poutre("Planche", (a + .1, s * 8.45, .6 if d else 3.75), (a + 4.9, s * 8.45, 3.75 if d else .6), .22, .34)
        m.col((0, s * 8.5, 2.2), (20.0, .7, 4.4))
    for x in (-7.5, -2.5, 2.5, 7.5):
        m.poutre("Rondin", (x, -9.3, -1.55), (x, 9.3, -1.55), .7, .7)
    m.col((0, 0, -.75), (20.0, 17.4, 1.5))


@modele("pont_suspendu_pylone", "suspendu", "Pylônes, haubans de retenue et massifs d'ancrage : raccord en x = 0 (axe des pylônes), berge vers -X sur 22. Tourner de 180 à l'autre bout.",
        prof=PIED, raccords=[[0, 0, 0], [-10, 0, 0]], longueur=10.0, largeur=16.0)
def suspendu_pylone(m):
    paves(m, -10, 0, 16.4, 0.0, 3 if m.lod else 6, 3 if m.lod else 7, h=.5)
    prisme(m, "TailleB", [(-10, -5), (-4, -PIED), (0, -PIED), (0, -.45), (-10, -.45)], -8.6, 8.6)
    for s in (-1, 1):
        y = s * Y_CABLE
        z = -PIED                                               # fût de pierre
        while z < 2.9:
            h = 4.4 if m.lod else 2.2
            k = 1 + max(0, -z) * .012
            h = min(h, 3.0 - z)
            pierre(m, -2.3 * k, 2.3 * k, y - 2.0 * k, y + 2.0 * k, z + .03, z + h - .03, None, .25)
            z += h
        pierre(m, -2.6, 2.6, y - 2.3, y + 2.3, 3.0, 3.7, "Coiffe", .2)
        for dx in (-1.1, 1.1):                                  # montants jumelés
            m.poutre("Rondin", (dx * 1.35, y, 3.6), (dx * .55, y, H_PYL - .6), 1.15, 1.15)
        for z in (9.0, 15.0, 21.0):
            m.poutre("Poutre", (-1.7, y, z), (1.7, y, z), 1.5, .7)
            m.anneau("Fer", (0, y, z + .6), 1.3, .14, 10, 4)
        pierre(m, -1.7, 1.7, y - 1.0, y + 1.0, H_PYL - .7, H_PYL, "Coiffe")
        m.tour("Fer", [(.75, 0), (.55, .5), (.7, .8), (.05, 1.6)], 8, 0, y, H_PYL - .05)
        m.col((0, y, (3.7 - PIED) / 2), (4.8, 4.2, PIED + 3.7)), m.col((0, y, 15), (2.8, 1.6, 23.0))
        m.tube("Corde", [(0, y, H_PYL - .2), (-9, y, 13.4), (-18, y, 2.0)], .38, 6)     # retenue
        pierre(m, -21.0, -16.0, y - 2.0, y + 2.0, -4.0, 2.0, "TailleB", .4)
        pierre(m, -20.4, -16.6, y - 1.5, y + 1.5, 2.0, 2.7, "Coiffe", .2)
        m.anneau("Fer", (-18, y, 2.7), .7, .18, 10, 4, axe="Y")
        m.col((-18.5, y, -.6), (5.0, 4.0, 6.6))
        for k in range(5):                                      # rambarde d'accès
            x = -9.4 + k * 2.2
            rondin(m, (x, s * 8.5, -.6), (x, s * 8.5, 4.5), .34, 8)
        for z in (2.2, 4.0):
            m.poutre("Poutre", (-10, s * 8.5, z), (-.2, s * 8.5, z), .4, .45)
        m.col((-5, s * 8.5, 2.2), (10.0, .7, 4.4))
    for z in (19.5, 24.0):
        m.poutre("Rondin", (0, -Y_CABLE, z), (0, Y_CABLE, z), 1.2, 1.2)
    for s in (-1, 1):
        m.poutre("Poutre", (0, s * Y_CABLE, 16.0), (0, s * 4.0, 19.5), .8, .8)
        m.poutre("Poutre", (0, s * 4.0, 19.5), (0, -s * 1.0, 24.0), .5, .5)
    m.col((-5, 0, -1.0), (10.0, 17.4, 2.0)), m.col((-2, 0, -13), (4.0, 17.0, 22.0))


def cables(m, S):
    def z(x):
        return 5.0 + (H_PYL - .2 - 5.0) * (2 * x / S) ** 2
    K = max(10, round(S / (10 if m.lod else 4)))
    for s in (-1, 1):
        m.tube("Corde", [(lerp(-S / 2, S / 2, i / K), s * Y_CABLE, z(lerp(-S / 2, S / 2, i / K))) for i in range(K + 1)], .42, 6)
        x = -S / 2 + 2.5
        while x < S / 2 - 1:
            m.tube("Corde", [(x, s * Y_CABLE, z(x)), (x, s * 8.85, -.9)], .14, 4)
            if not m.lod:
                m.anneau("Fer", (x, s * Y_CABLE, z(x)), .5, .11, 8, 3, axe="X")
                m.biseau("Fer", (x, s * 8.95, -.9), (.5, .35, .7), .08)
            x += 10.0 if m.lod else 5.0


for _S in (40, 80, 120, 160):
    modele(f"pont_suspendu_cables_{_S}", "suspendu", f"Câbles porteurs et suspentes pour une portée de {_S}, centrés sur le pont (aucune collision).",
           prof=3.0, raccords=[[-_S / 2, 0, 0], [_S / 2, 0, 0]], longueur=float(_S))(lambda m, S=_S: cables(m, S))


# ================================================================================================ 4. gué
EAU_GUE, FOND_GUE = -.4, -1.2


def bornes_gue(m, xs, z_de):
    for s in (-1, 1):
        y = s * 8.7
        for x in xs:
            h = z_de(x)
            rondin(m, (x, y, h - 2.5), (x + m.u(-.1, .1), y, 3.6 + m.u(-.15, .15)), .45, 8)
            m.anneau("Corde", (x, y, 2.9), .5, .12, 8, 3)
            m.pierre("TailleB", (x, y + s * .3, h + .1), (1.9, 1.8, 1.2), m.u(0, 90))


def corde_gue(m, x0, x1, xs):
    pts = [x0] + list(xs) + [x1]
    for s in (-1, 1):
        for a, b in zip(pts, pts[1:]):
            m.tube("Corde", [(a, s * 8.7, 2.9), ((a + b) / 2, s * 8.7, 2.45), (b, s * 8.7, 2.9)], .16, 4)


def bordure(m, x0, x1, z_de):
    n = 3 if m.lod else max(2, round((x1 - x0) / 2.4))
    for s in (-1, 1):
        for i in range(n):
            x = x0 + (x1 - x0) * (i + .5) / n
            m.pierre("Taille" if i % 2 else "TailleB", (x, s * 8.6, z_de(x) + .2), ((x1 - x0) / n * .96, 1.3, 1.1), m.u(-4, 4), .05)


@modele("gue_travee", "gue", "Gué de 20 : lit dallé de 16 à z = -1,2 (eau à z = -0,4), pas japonais à y = -5 (dessus z = 0,15). Répéter tous les 20.",
        prof=6.0, raccords=[[-10, 0, FOND_GUE], [10, 0, FOND_GUE]], longueur=20.0, largeur=16.0, eau=EAU_GUE)
def gue_travee(m):
    prisme(m, "PaveB", [(-10, -5.5), (10, -5.5), (10, FOND_GUE - .15), (-10, FOND_GUE - .15)], -9.2, 9.2)
    paves(m, -10, 10, 16.4, FOND_GUE, 5 if m.lod else 9, 3 if m.lod else 6, h=.4, jeu=.2)
    for x in (-8.0, -4.0, 0.0, 4.0, 8.0):
        K = 7
        r = [(1.75 * m.u(.88, 1.0), TAU * i / K + m.u(-.2, .2)) for i in range(K)]
        P = [(x + d * math.cos(a), -5.0 + d * math.sin(a), z) for z, k in ((-1.4, 1.0), (.15, .9)) for d, a in ((q * k, w) for q, w in r)]
        m.ajoute("Taille", P, [tuple(range(K))[::-1], tuple(range(K, 2 * K))] + [(i, (i + 1) % K, (i + 1) % K + K, i + K) for i in range(K)])
        m.col((x, -5.0, (FOND_GUE + .15) / 2), (2.9, 2.9, .15 - FOND_GUE))
    bornes_gue(m, (-5.0, 5.0), lambda x: FOND_GUE)
    corde_gue(m, -10, 10, (-5.0, 5.0))
    bordure(m, -10, 10, lambda x: FOND_GUE)
    for s in (-1, 1):
        for _ in range(3 if m.lod else 7):
            m.pierre("TailleB", (m.u(-9, 9), s * m.u(9.6, 11.0), -2.0), (m.u(1.2, 2.6), m.u(1.2, 2.2), m.u(1.0, 2.0)), m.u(0, 90))
        m.col((0, s * 8.7, 1.1), (20.0, .8, 4.6))
    m.col((0, 0, FOND_GUE - 1.5), (20.0, 18.4, 3.0))


@modele("gue_rampe", "gue", "Descente de 10 du gué : raccord au lit en x = 0 (z = -1,2), rive en x = -10 (z = 0). La tourner de 180 à l'autre bout.",
        prof=6.0, raccords=[[0, 0, FOND_GUE], [-10, 0, 0]], longueur=10.0, largeur=16.0, eau=EAU_GUE)
def gue_rampe(m):
    def z(x):
        return FOND_GUE * (x + 10) / 10
    prisme(m, "PaveB", [(-10, -5.5), (0, -5.5), (0, FOND_GUE - .15), (-10, -.15)], -9.2, 9.2)
    a = math.atan2(1.2, 10)
    with m.a(-10, 0, 0, m=Matrix.Rotation(a, 4, "Y")):
        paves(m, 0, math.hypot(10, 1.2), 16.4, 0.0, 3 if m.lod else 5, 3 if m.lod else 6, h=.4, jeu=.2)
    for x in (-6.0, -2.0):
        m.pierre("Taille", (x, -5.0, (z(x) - .2 + .15) / 2), (3.3, 3.1, .15 - z(x) + .2), m.u(-8, 8), .03)
        m.col((x, -5.0, (z(x) + .15) / 2), (2.9, 2.9, .15 - z(x)))
    bornes_gue(m, (-9.2,), z)
    corde_gue(m, -9.2, 0, ())
    bordure(m, -10, 0, z)
    for s in (-1, 1):
        m.col((-5, s * 8.7, 1.1), (10.0, .8, 4.6))
    m.col_rampe((-10, 0, 0), (0, 0, FOND_GUE), 18.4, 3.0)


# ================================================================================================ 5. lianes
W_LIANE = 8.0


def lianes(m, L):
    sag = min(5.0, L / 22)

    def z(x):
        return -sag * (1 - (2 * x / L) ** 2)
    n = round(L / (3.0 if m.lod else 1.25 if L <= 80 else 1.7))
    p = L / n
    for i in range(n):
        x = -L / 2 + p * (i + .5)
        a = math.atan2(z(x + p / 2) - z(x - p / 2), p)
        with m.a(x, m.u(-.12, .12), z(x) - .2, m.u(-1.5, 1.5), Matrix.Rotation(-a, 4, "Y")):
            if m.lod or L > 80:
                m.bc("Planche" if i % 3 else "PlancheB", 0, 0, 0, p - .08, W_LIANE + m.u(-.3, .5), .4, g=.03)
            else:
                m.biseau("Planche" if i % 3 else "PlancheB", (0, 0, 0), (p - .08, W_LIANE + m.u(-.3, .5), .4), .1)
    K = max(10, round(L / (10 if m.lod else 5)))
    X = [-L / 2 + L * i / K for i in range(K + 1)]
    for s in (-1, 1):
        y = s * (W_LIANE / 2 + .25)
        for h, r in ((-.65, .34), (4.0, .26), (2.0, .14)):
            m.tube("Liane", [(x, y + s * (.25 if h > 0 else 0), z(x) + h + (m.u(-.05, .05) if h > 0 else 0)) for x in X], r, 5 if h != 2.0 else 3)
        pas = 4.0 if m.lod else 2.0 if L <= 80 else 3.0
        k = round(L / pas)
        for i in range(k):
            a, b = -L / 2 + L * i / k, -L / 2 + L * (i + 1) / k
            m.tube("Corde", [(a, y, z(a) - .6), ((a + b) / 2, y + s * .15, z((a + b) / 2) + 2.0), (b, y + s * .25, z(b) + 4.0)], .09, 3)
            m.tube("Corde", [(b, y, z(b) - .6), ((a + b) / 2, y + s * .15, z((a + b) / 2) + 2.0), (a, y + s * .25, z(a) + 4.0)], .09, 3)
        for i in range(0 if m.lod else round(L / 2.6)):          # feuilles et vrilles pendantes
            x = m.u(-L / 2 + 1, L / 2 - 1)
            h = m.rng.choice((4.0, 4.0, 2.0, -.6))
            yy = y + s * .4
            feuille(m, (x, yy, z(x) + h), 1.6), feuille(m, (x + .3, yy, z(x) + h - .15), 1.2)
            if i % 5 == 0:
                lg = m.u(2.0, 4.5)
                m.tube("Liane", [(x, yy, z(x) - .6), (x + .2, yy + s * .2, z(x) - .6 - lg / 2), (x, yy, z(x) - .6 - lg)], .08, 3)
                feuille(m, (x, yy, z(x) - .6 - lg), 1.3)
        for e in (-1, 1):                                        # troncs d'amarrage
            x = e * (L / 2 + .4)
            rondin(m, (x, s * 5.6, -7.0), (x + e * .3, s * 5.0, 5.6), .95, 9, fin=.75)
            for h in (3.9, 4.3, -.4):
                m.anneau("Corde", (x + e * .2, s * 5.05 if h > 0 else s * 5.3, h), .95, .16, 9, 3)
            m.tube("Liane", [(x + e * .3, s * 5.0, 4.9), (x + e * 3.5, s * 5.9, 2.0), (x + e * 6.0, s * 6.4, -.8)], .24, 4)
            for j in range(0 if m.lod else 4):
                a = m.u(0, TAU)
                m.tube("Liane", [(x, s * 5.6, .9), (x + math.cos(a) * 1.3, s * 5.6 + math.sin(a) * 1.3, .1), (x + math.cos(a) * 2.2, s * 5.6 + math.sin(a) * 2.2, -.7)], .26, 4)
                feuille(m, (x + e * .2, s * (5.0 + 1.0), m.u(3.0, 5.0)), 2.0)
            m.col((x + e * .15, s * 5.3, -.7), (1.8, 1.8, 12.6))
    seg = max(8, round(L / 6))
    for i in range(seg):
        a, b = -L / 2 + L * i / seg, -L / 2 + L * (i + 1) / seg
        m.col_rampe((a, 0, z(a)), (b, 0, z(b)), W_LIANE + .6, .8)
        for s in (-1, 1):
            m.col_rampe((a - .2, s * 4.45, z(a) + 4.2), (b + .2, s * 4.45, z(b) + 4.2), .5, 4.8)


for _L in (40, 80, 120, 160):
    modele(f"pont_lianes_{_L}", "lianes", f"Pont de lianes de {_L}, tablier de 8, flèche {min(5.0, _L / 22):.1f} ; amarres aux deux bouts.",
           prof=8.0, raccords=[[-_L / 2, 0, 0], [_L / 2, 0, 0]], longueur=float(_L), largeur=W_LIANE)(lambda m, L=_L: lianes(m, L))


# ================================================================================================ 6. radeau-bac
PONT_BAC = 1.0


def potelet(m, x, y, z0, h=4.4):
    rondin(m, (x, y, z0), (x, y, PONT_BAC + h), .38, 8)


def garde(m, x0, x1, y, xs, z0):
    for x in xs:
        potelet(m, x, y, z0)
    for h in (2.1, 4.0):
        m.poutre("Poutre", (x0, y, PONT_BAC + h), (x1, y, PONT_BAC + h), .35, .45)
    for a, b in zip(xs, xs[1:]):
        m.tube("Corde", [(a, y, PONT_BAC + 1.9), ((a + b) / 2, y, PONT_BAC + .3), (b, y, PONT_BAC + 1.9)], .12, 4)
        m.tube("Corde", [(a, y, PONT_BAC + .3), ((a + b) / 2, y, PONT_BAC + 1.9), (b, y, PONT_BAC + .3)], .1, 3)
    m.col(((x0 + x1) / 2, y, PONT_BAC + 2.2), (x1 - x0, .7, 4.4))


@modele("radeau_bac", "bac", "Radeau de 20 x 16, pont à z = 1 (eau à z = 0). Avance le long de X ; le câble passe à y = -9,4, z = 4,5. Bouts ouverts pour monter.",
        prof=2.0, raccords=[[-10, 0, PONT_BAC], [10, 0, PONT_BAC]], longueur=20.0, largeur=16.0, eau=0.0)
def radeau(m):
    for i in range(9):
        y = -7.6 + 1.9 * i
        rondin(m, (-10 + m.u(0, .25), y, -.35), (10 - m.u(0, .25), y, -.35), .98, 10, "Rondin", 1.0)
    for x in (-8.0, 0.0, 8.0):
        m.poutre("Poutre", (x, -8.6, .45), (x, 8.6, .45), 1.2, .4)
    plancher(m, -10, 10, 16.4, PONT_BAC, 1.4, .4)
    for x in (-9.0, 9.0):
        for y in (-8.0, 8.0):
            m.anneau("Corde", (x, y, .0), 1.1, .18, 10, 4, axe="X")
    for s in (-1, 1):
        garde(m, -9.4, 9.4, s * 7.9, [-9.0, -4.5, 0.0, 4.5, 9.0], -.4)
        m.poutre("Poutre", (s * 9.75, -8.0, PONT_BAC - .15), (s * 9.75, 8.0, PONT_BAC - .15), .5, .35)
    for x in (-6.0, 6.0):                                        # potences à poulie
        m.poutre("Rondin", (x, -7.9, PONT_BAC), (x, -9.4, 4.9), .55, .55)
        m.anneau("Fer", (x, -9.4, 4.5), .55, .2, 10, 4, axe="X")
    rondin(m, (-7.0, 6.6, PONT_BAC + .35), (6.5, 6.6, PONT_BAC + .35), .2, 7, "Planche")
    for x, y in ((6.0, 6.2), (7.4, 6.6)):
        m.tour("Planche", [(.7, 0), (.95, .9), (.7, 1.8)], 8 if m.lod else 10, x - 14, y, PONT_BAC)
        m.col((x - 14, y, PONT_BAC + .9), (1.8, 1.8, 1.8))
    m.col((0, 0, PONT_BAC - .7), (20.0, 17.0, 1.4))


def embarcadere(m, variante):
    plancher(m, -16, 0, 16.4, PONT_BAC, 1.4, .45)
    a = math.atan2(1.0, 6.0)
    with m.a(-22, 0, 0, m=Matrix.Rotation(-a, 4, "Y")):
        plancher(m, 0, math.hypot(6, 1), 16.4, 0.0, 1.5, .4)
    for y in (-7.4, -2.5, 2.5, 7.4):
        m.poutre("Poutre", (-16, y, PONT_BAC - .9), (-.1, y, PONT_BAC - .9), .7, .9)
        m.poutre("Poutre", (-21.8, y, -.7), (-16, y, PONT_BAC - .9), .6, .7)
    for x in (-15.0, -8.0, -1.0):
        for y in (-7.4, 0.0, 7.4):
            rondin(m, (x, y, -10.0), (x, y, PONT_BAC - 1.0), .7, 8)
        m.poutre("Rondin", (x, -8.4, -.9), (x, 8.4, -.9), .5, .6)
        m.col((x, 0, -4.8), (1.4, 15.8, 9.6))
    for s in (-1, 1):
        garde(m, -16.0, -.4, s * 7.9, [-15.6, -10.6, -5.6, -.8], -1.6)
    rondin(m, (-2.5, -9.4, -10), (-2.5, -9.4, 5.4), .75, 9)        # amarre du câble
    for z in (4.2, 4.6):
        m.anneau("Corde", (-2.5, -9.4, z), .8, .18, 10, 4)
    m.poutre("Poutre", (-2.5, -9.4, 2.0), (-2.5, -7.8, 1.2), .5, .5)
    m.col((-2.5, -9.4, 1.0), (1.5, 1.5, 9.0))
    if variante == "depart":
        rondin(m, (-15.6, 7.9, .5), (-15.6, 7.9, 8.6), .45, 8)
        m.poutre("Poutre", (-15.6, 7.9, 8.2), (-15.6, 5.9, 8.2), .35, .35)
        lanterne(m, -15.6, 6.1, 6.3)
        for x, y, h in ((-13.6, 6.4, 2.0), (-11.6, 6.6, 1.5), (-13.4, 6.2, 3.3)):
            z0 = PONT_BAC + (2.0 if h > 3 else 0)
            h = 1.3 if h > 3 else h
            m.biseau("PlancheB", (x, y, z0 + h / 2), (1.8, 1.6, h), .14, m.u(-10, 10))
            for dz in (.3, h - .3):
                m.biseau("Poutre", (x, y, z0 + dz), (1.9, 1.7, .22), .05)
        m.col((-12.6, 6.5, PONT_BAC + 1.6), (4.0, 2.0, 3.2))
    else:
        for x, y in ((-14.0, 6.4), (-12.0, 6.5), (-13.0, 4.9)):
            m.tour("Planche", [(.7, 0), (.98, 1.0), (.7, 2.0)], 10, x, y, PONT_BAC)
            for h in (.45, 1.5):
                m.anneau("Fer", (x, y, PONT_BAC + h), .9, .08, 10, 3)
        m.col((-13.0, 5.9, PONT_BAC + 1.0), (3.6, 3.0, 2.0))
        for k in range(4):
            m.anneau("Corde", (-13.0, -5.5, PONT_BAC + .15 + .22 * k), 1.2 - .12 * k, .16, 12, 4)
    m.col((-8, 0, PONT_BAC - .7), (16.0, 17.0, 1.4))
    m.col_rampe((-22, 0, 0), (-16, 0, PONT_BAC), 16.6, 1.0)


for _v, _n in (("depart", "avec lanterne et caisses"), ("arrivee", "avec tonneaux et cordages")):
    modele(f"bac_embarcadere_{_v}", "bac", f"Embarcadère {_n} : bord du radeau en x = 0, rive en x = -22 (z = 0), pont à z = 1. Celui d'en face se tourne de 180.",
           prof=10.0, raccords=[[0, 0, PONT_BAC], [-22, 0, 0]], longueur=22.0, largeur=16.0, eau=0.0)(lambda m, v=_v: embarcadere(m, v))


@modele("bac_cable", "bac", "Tronçon de câble de 20, à y = -9,4, z = 4,5 : répéter entre les deux amarres (aucune collision).",
        prof=2.0, raccords=[[-10, -9.4, 4.5], [10, -9.4, 4.5]], longueur=20.0, eau=0.0)
def bac_cable(m):
    m.tube("Corde", [(x, -9.4, 4.5 - .3 * (1 - (x / 10) ** 2)) for x in (-10, -6.6, -3.3, 0, 3.3, 6.6, 10)], .22, 6)
    for x in (-5.0, 5.0):
        m.anneau("Corde", (x, -9.4, 4.27), .28, .1, 8, 3, axe="X")


# ================================================================================================ assemblages
def assemblage(type_, S):
    """Pièces d'un pont de portée S, centré sur l'origine : [(modèle, x, y, z, rz)]."""
    def bouts(nom, x=S / 2):
        return [(nom, -x, 0, 0, 0), (nom, x, 0, 0, 180)]

    def suite(nom, L):
        return [(nom, -S / 2 + L * (i + .5), 0, 0, 0) for i in range(round(S / L))]
    if type_ == "arc_pierre":
        return bouts("pont_arc_culee") + suite("pont_arc_travee", 40)
    if type_ == "bois_couvert":
        return bouts("pont_couvert_culee") + suite("pont_couvert_travee", 20)
    if type_ == "suspendu":
        return bouts("pont_suspendu_pylone") + suite("pont_suspendu_travee", 20) + [(f"pont_suspendu_cables_{S}", 0, 0, 0, 0)]
    if type_ == "gue":
        return bouts("gue_rampe") + suite("gue_travee", 20)
    if type_ == "lianes":
        return [(f"pont_lianes_{S}", 0, 0, 0, 0)]
    # bac : radeau à quai au départ, câble sur toute la traversée
    q = [("bac_embarcadere_depart", -S / 2, 0, 0, 0), ("bac_embarcadere_arrivee", S / 2, 0, 0, 180), ("radeau_bac", -S / 2 + 10, 0, 0, 0)]
    return q + suite("bac_cable", 20)


PORTEES = dict(arc_pierre=(40, 80, 120, 160), bois_couvert=(40, 60, 80, 100, 120, 140, 160), suspendu=(40, 80, 120, 160),
               gue=(40, 60, 80, 100, 120, 140, 160), lianes=(40, 80, 120, 160), bac=(20, 40, 80, 120, 160))


def arr(v, n=2):
    return [round(float(x), n) for x in v]


def entree(r, m, tri, bo):
    mn, mx = bo
    e = dict(nom=r["nom"], type=r["type"], fichier=r["nom"] + ".glb", facade="-Y", axe="X", visitable=False, triangles=dict(total=sum(tri.values()), **tri),
             taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)), couleurs_defaut={k: list(m.mailles[k][3]) for k in tri},
             couleurs_moyennes={k: list(m.mailles[k][4]) for k in tri}, matieres={k: m.mat_piece[k][0] for k in tri},
             textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]}, raccords=r["raccords"], notes=r["notes"])
    e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
    e.update(r["plus"])
    return e


def produire(seuls):
    os.makedirs(SORTIE, exist_ok=True)
    anciens = {x["nom"]: x for x in O.lire_manifeste().get("modeles", [])}
    for r in MODELES:
        nom = r["nom"]
        if seuls and not any(nom.startswith(s) for s in seuls):
            continue
        f = os.path.join(SORTIE, nom + ".glb")
        m, tri, bo = B.exporter(nom, r["fn"], dict(TEINTES), f, prof=r["prof"])
        e = entree(r, m, tri, bo)
        ko = os.path.getsize(f) // 1024
        _, tl, _ = B.exporter(nom, r["fn"], dict(TEINTES), os.path.join(SORTIE, nom + "_LOD1.glb"), 1, None, {p: m.mailles[p][3] for p in tri}, prof=r["prof"])
        e["lod"] = [dict(fichier=nom + "_LOD1.glb", triangles=sum(tl.values()))]
        anciens[nom] = e
        print(f"MODELE {nom:26s} {sum(tri.values()):6d} max {max(tri.values()):5d} LOD1 {sum(tl.values()):5d} {ko:4d} Ko {len(tri)}p {len(m.collisions)}col ouverts={m.ouverts}", flush=True)
    ass = {t: {str(S): [dict(piece=n, position=[x, y, z], rot_z=rz) for n, x, y, z, rz in assemblage(t, S)] for S in P} for t, P in PORTEES.items()}
    d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, axe des ponts le long de X (GLB : Y haut). z = 0 au niveau de la route ; bac et gué : champ `eau`.",
             angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
             couleurs="Couleur vue = couleurs_defaut de la pièce x couleur de sommet (COLOR_0, sRGB direct).",
             assemblages=ass, modeles=[anciens[r["nom"]] for r in MODELES if r["nom"] in anciens])
    with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8") as f:
        json.dump(d, f, indent=1, ensure_ascii=False)


# ================================================================================================ essai de marche
def boites(d):
    """Collisions d'un assemblage en un seul maillage (sommets, faces)."""
    par = {e["nom"]: e for e in d}
    def monter(pieces):
        V, F = [], []
        for q in pieces:
            M = Matrix.Translation(q["position"]) @ Matrix.Rotation(math.radians(q["rot_z"]), 4, "Z")
            for c in par[q["piece"]]["collisions"]:
                T = M @ Matrix.Translation(c["centre"]) @ Matrix.Rotation(math.radians(c["rot_z"]), 4, "Z") @ Matrix.Rotation(math.radians(c["pente"]), 4, "X")
                h = [v / 2 for v in c["taille"]]
                b = len(V)
                V += [T @ Vector((sx * h[0], sy * h[1], sz * h[2])) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]
                F += [[b + i for i in f] for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3))]
        return BVHTree.FromPolygons(V, F)
    return monter


def marche():
    """Marche d'un bout à l'autre sur les boîtes : sol partout (ressaut <= 2), tête libre, garde-corps des deux côtés."""
    d = O.lire_manifeste()
    monter = boites(d["modeles"])
    total = []
    for type_, cas in d["assemblages"].items():
        for S, pieces in cas.items():
            if type_ == "bac" and S != "20":
                continue                                        # traversée : le radeau fait la liaison
            arbre = monter(pieces)
            par = {e["nom"]: e for e in d["modeles"]}
            X = []
            for q in pieces:
                e = par[q["piece"]]
                c = math.cos(math.radians(q["rot_z"]))
                X += [q["position"][0] + c * e["emprise"]["min"][0], q["position"][0] + c * e["emprise"]["max"][0]]
            fin = dict(arc_pierre=10, bois_couvert=8, suspendu=10, gue=10, lianes=0, bac=22)[type_]
            x0, x1 = -float(S) / 2 - fin + .3, float(S) / 2 + fin - .3
            larg = dict(lianes=3.0, bac=3.4).get(type_, 6.8)          # bac : caisses et tonneaux sur un bord
            for y in (-larg, -larg / 2, 0.0, larg / 2, larg):
                if type_ == "gue" and y == -larg:
                    continue
                x, prec, defauts, pente = x0, None, [], 0.0
                while x <= x1:
                    z = 6.0 if prec is None else prec + 3.0
                    h = arbre.ray_cast(Vector((x, y, z)), Vector((0, 0, -1)), 12)
                    if h[0] is None:
                        defauts.append(f"trou x={x:.1f}")
                        x += .25
                        continue
                    zs = h[0].z
                    if prec is not None:
                        pente = max(pente, abs(zs - prec))
                        if abs(zs - prec) > 2.0:
                            defauts.append(f"ressaut {zs - prec:+.1f} x={x:.1f}")
                    if arbre.ray_cast(Vector((x, y, zs + .1)), Vector((0, 0, 1)), 7.0)[0] is not None:
                        defauts.append(f"obstacle x={x:.1f} z={zs:.1f}")
                    prec = zs
                    x += .25
                if y == 0.0:
                    g = []
                    x = -float(S) / 2 + .3
                    while x <= float(S) / 2 - .3:
                        h = arbre.ray_cast(Vector((x, 0, 6)), Vector((0, 0, -1)), 14)
                        if h[0] is not None and type_ != "bac":
                            for s in (-1, 1):
                                if arbre.ray_cast(Vector((x, 0, h[0].z + 2.5)), Vector((0, s, 0)), 12)[0] is None:
                                    g.append(f"sans garde-corps x={x:.1f} côté {s}")
                        x += .5
                    defauts += g
                print(f"MARCHE {type_:13s} {S:>3s} y={y:+.1f} ressaut max {pente:.2f} {'ok' if not defauts else defauts[:4]}", flush=True)
                total += defauts
    print("MARCHE défauts :", len(total))


# ================================================================================================ planche
EAU, HERBE = (84, 128, 132), (132, 146, 90)


class Vue:
    def __init__(self):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        d = O.lire_manifeste()
        self.d = {e["nom"]: e for e in d["modeles"]}
        self.ass = d["assemblages"]

    def poser(self, nom, x=0, y=0, z=0, rz=0):
        e = self.d[nom]
        M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
        avant = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, nom + ".glb"))
        for o in [o for o in bpy.data.objects if o not in avant]:
            if o.type == "MESH":
                p = o.name.split(".")[0]
                o.data.color_attributes[0].name = "Color"
                o.data.materials.clear()
                tex = e["textures"].get(p)
                o.data.materials.append(O.matiere_blender(p, (tuple(e["couleurs_defaut"][p]), e["matieres"][p], tex[3:] if tex else None), False, True))
            if not o.parent:
                o.matrix_world = M @ o.matrix_world

    def pont(self, t, S, y=0.0):
        for q in self.ass[t][str(S)]:
            x, yy, z = q["position"]
            self.poser(q["piece"], x, yy + y, z, q["rot_z"])

    def temoin(self, x, y, z=0.0):
        m = O.Modele("temoin", {"_ao": 0})
        m.tour("AccentB", [(.5, 0), (.8, 1.7), (1.0, 3.6), (.55, 4.1), (.35, 4.25), (.62, 4.6), (.65, 5.1), (.3, 5.5)], 12, 0, 0, 0)
        m.finir()
        O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))


def boite_vue(x0, x1, y0, y1, z0, z1, rgb=(128, 126, 90)):
    me = bpy.data.meshes.new("berge")
    P = [(x, y, z) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
    me.from_pydata(P, [], [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    me.materials.append(O.matiere_blender("berge", (rgb, "Ground", "terre"), False))
    o = bpy.data.objects.new("berge", me)
    bpy.context.scene.collection.objects.link(o)


def berges(S, fond, z=0.0, large=45):
    for s in (-1, 1):
        a, b = s * (S / 2 + .2), s * (S / 2 + 70)
        boite_vue(min(a, b), max(a, b), -large, large, fond, z - .55)


def c_arc(v):
    v.pont("arc_pierre", 80), berges(80, -20), v.temoin(-30, -3)
    return (-80, -100, 26), (0, 0, -6), 40, -18.0


def c_arc_pont(v):
    v.pont("arc_pierre", 40), berges(40, -20), v.temoin(-13, -2), v.temoin(-2, 3)
    return (-37, -3.5, 10), (0, 0, 1.5), 28, -18.0


def c_couvert(v):
    v.pont("bois_couvert", 60), berges(60, -20), v.temoin(-37, -3)
    return (-76, -62, 26), (-4, 0, 3), 40, -18.0


def c_couvert_dedans(v):
    v.pont("bois_couvert", 40), berges(40, -20), v.temoin(-9, -2), v.temoin(6, 3)
    return (-34, -3, 8), (0, 0, 7), 24, -18.0


def c_suspendu(v):
    v.pont("suspendu", 80), berges(80, -20), v.temoin(-30, -3)
    return (-84, -84, 32), (-4, 0, 5), 38, -18.0


def c_suspendu_pont(v):
    v.pont("suspendu", 40), berges(40, -20), v.temoin(-13, -3)
    return (-44, -6, 13), (0, 0, 7), 26, -18.0


def c_gue(v):
    v.pont("gue", 40), v.temoin(-8, -5, .15), v.temoin(6, 2, -1.2)
    for s in (-1, 1):
        a, b = s * 30, s * 80
        boite_vue(min(a, b), max(a, b), -40, 40, -6, -.05)
    return (-44, -36, 20), (0, 0, -1), 40, EAU_GUE


def c_lianes(v):
    v.pont("lianes", 80), berges(80, -20, -.0, 30), v.temoin(-24, 0, -3.0)
    return (-72, -52, 20), (0, 0, -2), 38, -18.0


def c_lianes_pont(v):
    v.pont("lianes", 40), berges(40, -20), v.temoin(-9, 0, -1.6)
    return (-28, -4, 8), (0, 0, 0), 28, -18.0


def c_bac(v):
    v.pont("bac", 80), v.temoin(-30, -2, 1.0), v.temoin(-46, 2, 1.0)
    for s in (-1, 1):
        a, b = s * 60, s * 110
        boite_vue(min(a, b), max(a, b), -40, 40, -6, -.05)
    return (-78, -62, 30), (-18, 0, 0), 38, 0.0


def c_radeau(v):
    v.pont("bac", 20), v.temoin(-6, -2, 1.0), v.temoin(3, 2, 1.0)
    return (-34, -36, 19), (-6, 0, 2), 40, 0.0


def c_ensemble(v):
    for i, (t, S) in enumerate((("arc_pierre", 160), ("bois_couvert", 100), ("suspendu", 120), ("lianes", 120))):
        v.pont(t, S, y=i * 62)
    berges(0, -26, -26, 1)
    v.temoin(0, 0, 0)
    return (-190, -150, 90), (0, 80, -4), 40, -18.0


CASES = [c_arc, c_arc_pont, c_couvert, c_couvert_dedans, c_suspendu, c_suspendu_pont, c_gue, c_lianes, c_lianes_pont, c_bac, c_radeau, c_ensemble]


def planche():
    lw, lh = 520, 360
    os.makedirs(BROUILLON, exist_ok=True)
    f = [os.path.join(BROUILLON, f"case_{i}.png") for i in range(len(CASES))]
    choix = [int(k) for k in ARGS[ARGS.index("--cases") + 1].split(",")] if "--cases" in ARGS else range(len(CASES))
    for i in choix:
        v = Vue()
        cam, cible, foc, eau = CASES[i](v)
        O.ciel(False)
        O.sol("Eau", EAU, z=eau, tex=None)
        O.rendre(f[i], cam, cible, foc, (lw, lh), 10)
    if not all(os.path.exists(q) for q in f):
        return
    lignes = len(CASES) // 3
    T = np.full((lignes * lh, 3 * lw, 4), 1, "f")
    for i, q in enumerate(f):
        im = bpy.data.images.load(q)
        a = np.empty(lw * lh * 4, "f")
        im.pixels.foreach_get(a)
        y = (lignes - 1 - i // 3) * lh
        T[y:y + lh, (i % 3) * lw:(i % 3 + 1) * lw] = a.reshape(lh, lw, 4)
    s = bpy.data.images.new("planche", 3 * lw, lignes * lh)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = os.path.join(O.APERCU, DOMAINE + ".png"), "PNG"
    s.save()
    print("PLANCHE", s.filepath_raw)


if "--planche" in ARGS:
    planche()
elif "--marche" in ARGS:
    marche()
else:
    produire(ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
