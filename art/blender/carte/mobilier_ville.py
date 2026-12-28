"""Mobilier de ville et de bord de route (demandes 29 et 32) : remplace art/export/carte/mobilier (modèles trop simples).

Usage (depuis la racine) :
    sh tools/blender/file4.sh art/blender/carte/mobilier_ville.py -- [--only a,b]     exporte GLB, LOD1 et manifeste
    sh tools/blender/file4.sh art/blender/carte/mobilier_ville.py -- --vues lot1|lot2|a,b     petit rendu de contrôle
    sh tools/blender/file4.sh art/blender/carte/mobilier_ville.py -- --planche
    sh tools/blender/file4.sh tools/blender/controle_studio.py -- mobilier_ville

Repère : studs, avant vers -Y, z = 0 au sol ; ce qui est planté descend à z = -1. Objets muraux : dos contre le plan y = 0.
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
DOMAINE = B.DOMAINE = O.DOMAINE = "mobilier_ville"
SORTIE = B.SORTIE = O.SORTIE = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = B.BROUILLON = O.BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/mobilier_ville"
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
lerp, TAU = B.lerp, math.tau

# clé : ((couleur), pièce). La couleur d'une pièce se change d'un bloc (habillages).
TEINTES = dict(
    Pierre=((198, 188, 166), "Pierre"), PierreB=((176, 167, 148), "Pierre"), PierreC=((216, 207, 184), "Pierre"), PierreS=((150, 142, 126), "Pierre"),
    Bois=((142, 104, 70), "Bois"), BoisB=((168, 128, 86), "Bois"), BoisS=((100, 74, 54), "Bois"), Coupe=((206, 166, 112), "Bois"),
    Tuile=((150, 90, 66), "Bois"), TuileB=((126, 78, 62), "Bois"), Corde=((190, 162, 112), "Bois"),
    Fer=((82, 80, 84), "Fer"), Lueur=((255, 190, 100), "Glow"), Eau=((112, 176, 190), "Eau"),
    Sac=((184, 158, 112), "ToileB"), Toile=((176, 74, 60), "Toile"), ToileB=((230, 216, 184), "ToileB"),
    Fruit=((206, 62, 48), "Marchandise"), Orange=((232, 144, 46), "Marchandise"), Vert=((132, 168, 70), "Marchandise"), Jaune=((232, 194, 72), "Marchandise"),
    Prune=((126, 76, 126), "Marchandise"), Bleu=((72, 108, 150), "Marchandise"), Argile=((188, 110, 74), "Marchandise"), Emaux=((88, 138, 130), "Marchandise"),
    Creme=((226, 210, 172), "Marchandise"), Osier=((170, 132, 80), "Marchandise"),
    Papier=((232, 218, 180), "Papier"), Encre=((120, 70, 58), "Papier"),
    Peint=((236, 222, 184), "Peint"),
    _matieres=dict(Pierre=("Limestone", "pierre_lisse"), Bois=("Wood", "bois"), Fer=("Metal", "metal_martele"), Glow=("Neon", None), Eau=("Glass", None),
                   Toile=("Fabric", None), ToileB=("Fabric", None), Marchandise=("SmoothPlastic", None), Papier=("SmoothPlastic", None),
                   Peint=("SmoothPlastic", None)),
    _mousse=0.0, _usure=.85, _ao=.5)

# seconde teinte de chaque pièce (habillage « b ») ; un modèle peut la remplacer
SECONDE = dict(Pierre=(164, 170, 180), Bois=(108, 82, 66), Fer=(88, 100, 92), Glow=(196, 224, 196), Eau=(96, 160, 150), Toile=(70, 106, 148),
               ToileB=(222, 198, 130), Marchandise=(236, 236, 214), Papier=(214, 222, 214), Peint=(214, 160, 86))

MODELES = []


def modele(nom, lot, type_, notes, sol=0.0, budget=2500, b=None, **plus):
    B.FERMES.add(nom)

    def deco(fn):
        MODELES.append(dict(nom=nom, lot=lot, fn=fn, type=type_, notes=notes, sol=sol, budget=budget, b=b or {}, plus=plus))
        return fn
    return deco


# ============================================================================================ formes communes
def boule(m, cle, x, y, z, r, n=6, e=1.0):
    if m.lod and r < .2:
        return
    n = 4 if m.lod else n
    P = [(x + k * r * math.cos(TAU * i / n), y + k * r * math.sin(TAU * i / n), z + h * r * e) for k, h in ((.55, -.82), (1, 0), (.55, .82)) for i in range(n)]
    F = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(2) for i in range(n)]
    m.ajoute(cle, P, F + [tuple(range(n))[::-1], tuple(range(2 * n, 3 * n))])


def tore(m, cle, x, y, z, r, ep, h, n=10):
    """Cercle plat fermé : rayon extérieur r, épaisseur ep, hauteur h."""
    m.tour(cle, [(r - ep, 0), (r, 0), (r, h), (r - ep, h), (r - ep, 0)], n, x, y, z, bouchons=False)


def lanterne(m, x, y, z, e=1.0, portee=20):
    """Lanterne à six pans, pied à (x, y, z) ; anneau de suspension à z + 2.0e."""
    with m.a(x, y, z, e=e):
        m.tour("Fer", [(.16, 0), (.56, .16), (.56, .3)], 6)
        m.tour("Lueur", [(.36, .28), (.48, 1.12)], 6)
        if not m.lod:
            for i in range(6):
                c, s = math.cos(TAU * i / 6), math.sin(TAU * i / 6)
                m.poutre("Fer", (.42 * c, .42 * s, .25), (.54 * c, .54 * s, 1.16), .08)
        m.tour("Fer", [(.5, 1.1), (.72, 1.2), (.2, 1.62), (.14, 1.82), (.04, 1.9)], 6)
        m.anneau("Fer", (0, 0, 2.0), .14, .045, 8, 4, "Y")
    m.lumiere(x, y, z + .75 * e, portee, 1.1, (255, 188, 110))


def tonneau(m, x, y, z=0.0, r=1.05, h=2.7):
    n = 7 if m.lod else 11
    m.tour("Bois", [(r * .84, 0), (r, h * .28), (r * 1.04, h * .5), (r, h * .72), (r * .84, h), (r * .72, h), (r * .72, h - .14)], n, x, y, z)
    for q, k in ((.08, .9), (.3, 1.02), (.7, 1.02), (.92, .9)):
        if not (m.lod and q in (.08, .92)):
            tore(m, "Fer", x, y, z + h * q - .09, r * k + .07, .18, .18, n)
    m.col((x, y, z + h / 2), (1.8 * r, 1.8 * r, h))


def caisse(m, x, y, z=0.0, t=(2.2, 2.0, 1.8), rz=0.0, col=True):
    dx, dy, dz = t
    with m.a(x, y, z, rz):
        m.biseau("BoisB", (0, 0, dz / 2), (dx - .16, dy - .16, dz - .08), .06)
        for sx in (-1, 1):
            for sy in (-1, 1):
                m.bc("BoisS", sx * (dx / 2 - .12), sy * (dy / 2 - .12), dz / 2, .24, .24, dz)
        if not m.lod:
            for sy in (-1, 1):
                for q in (.18, dz - .18):
                    m.bc("Bois", 0, sy * (dy / 2 - .06), q, dx - .2, .12, .26)
                m.poutre("Bois", (-dx / 2 + .25, sy * (dy / 2 - .05), .25), (dx / 2 - .25, sy * (dy / 2 - .05), dz - .25), .22, .1, haut=(0, 1, 0))
        if col:
            m.col((0, 0, dz / 2), t)


def roue(m, x, y, z, r=2.2):
    """Roue à rayons, axe le long de X."""
    k = 9 if m.lod else 16
    with m.a(x, y, z, 0, Matrix.Rotation(math.pi / 2, 4, "Y")):
        m.tour("Bois", [(r - .42, -.2), (r - .06, -.2), (r - .06, .2), (r - .42, .2), (r - .42, -.2)], k, bouchons=False)
        m.tour("Fer", [(r - .1, -.23), (r, -.23), (r, .23), (r - .1, .23), (r - .1, -.23)], k, bouchons=False)
        m.tour("BoisS", [(.22, -.48), (.42, -.3), (.42, .3), (.22, .48)], 8)
        for i in range(4 if m.lod else 8):
            a = TAU * i / (4 if m.lod else 8)
            m.poutre("BoisB", (.3 * math.cos(a), .3 * math.sin(a), 0), ((r - .3) * math.cos(a), (r - .3) * math.sin(a), 0), .24, .22)


def bloc_anneau(m, r0, r1, z0, z1, n, dec=0.0, cles=("Pierre", "PierreB", "PierreC"), jeu=.012, pans=1):
    """Assise circulaire de blocs taillés (secteurs fermés)."""
    n = max(6, n // 2) if m.lod else n
    for i in range(n):
        a, b = TAU * (i + dec) / n + jeu, TAU * (i + 1 + dec) / n - jeu
        A = [a, (a + b) / 2, b] if pans > 1 and not m.lod else [a, b]
        P = [(r * math.cos(t), r * math.sin(t)) for r in (r0, r1) for t in A]
        k = len(A)
        cle = m.rng.choice(cles)
        dz = 0 if m.lod else m.u(-.03, .03)
        Q = [(x, y, z0) for x, y in P] + [(x, y, z1 + dz) for x, y in P]
        F = []
        for j in range(k - 1):
            F += [(j + 1, j, k + j, k + j + 1), (2 * k + j, 2 * k + j + 1, 3 * k + j + 1, 3 * k + j),
                  (k + j + 1, k + j, 3 * k + j, 3 * k + j + 1), (j, j + 1, 2 * k + j + 1, 2 * k + j)]
        F += [(0, 2 * k, 3 * k, k), (k - 1, 2 * k - 1, 4 * k - 1, 3 * k - 1)]
        m.ajoute(cle, Q, F)


def toit_pans(m, x0, x1, demi, ze, zf, rangs=4, larg=1.2, y0=0.0):
    """Deux pans de bardeaux (faîtage le long de X), voligeage plein dessous."""
    for s in (-1, 1):
        p0, p1 = Vector((0, y0 + s * demi, ze)), Vector((0, y0, zf))
        n = Vector((0, s * (zf - ze), demi)).normalized()
        P = [(x, *(q + n * e)[1:]) for x in (x0 + .05, x1 - .05) for q, e in ((p0, -.14), (p1, -.14), (p1, .04), (p0, .04))]
        m.ajoute("BoisS", P, m.HEX)
        R = max(2, rangs // 2) if m.lod else rangs
        for k in range(R):
            a, b = p0.lerp(p1, k / R), p0.lerp(p1, min(1, (k + 1.12) / R))
            nx = 1 if m.lod else max(2, round((x1 - x0) / larg))
            w = (x1 - x0) / nx
            for i in range(nx):
                xa, xb = x0 + i * w + .02, x0 + (i + 1) * w - .02
                bas = a + (a - b).normalized() * (0 if m.lod else m.u(0, .12))
                Q = [(x, *(q + n * e)[1:]) for x in (xa, xb) for q, e in ((bas, .03), (b, .02), (b, .12), (bas, .27))]
                m.ajoute(m.rng.choice(("Tuile", "Tuile", "TuileB")), Q, m.HEX)
    m.poutre("BoisS", (x0 - .1, y0, zf + .12), (x1 + .1, y0, zf + .12), .42, .34)


# ================================================================================================ LOT 1
@modele("fontaine_vasques", 1, "fontaine", "Bassin octogonal, deux vasques et jets. Au centre d'une place (diamètre 14).", budget=6000)
def fontaine_vasques(m):
    oct8 = math.radians(22.5)
    with m.a(0, 0, 0, 22.5):
        bloc_anneau(m, 6.3, 7.4, 0, .45, 16, cles=("PierreB", "PierreS"))
        bloc_anneau(m, 5.5, 6.5, .45, 1.75, 8)
        bloc_anneau(m, 5.25, 6.85, 1.75, 2.2, 8, cles=("PierreC",), jeu=.006)
        m.tour("PierreS", [(5.6, 0), (5.6, .7)], 8)
    m.tour("Eau", [(5.62, .66), (5.62, 1.5)], 8, module=None, m=Matrix.Rotation(oct8, 4, "Z"))
    n = 8 if m.lod else 16
    m.tour("Pierre", [(1.9, .6), (1.9, 1.7), (1.5, 2.0), (1.0, 2.4), (.75, 3.2), (.95, 4.1), (1.3, 4.6)], n)
    m.tour("PierreC", [(1.2, 4.5), (2.3, 4.9), (3.15, 5.45), (3.35, 5.75), (3.1, 5.8), (2.7, 5.5), (.9, 5.35)], n + 4)
    m.tour("Eau", [(2.6, 5.4), (2.92, 5.68)], n)
    m.tour("Pierre", [(.95, 5.3), (.55, 6.0), (.45, 7.2), (.62, 7.7), (.9, 8.0)], n)
    m.tour("PierreC", [(.8, 7.9), (1.4, 8.25), (1.75, 8.65), (1.55, 8.7), (.55, 8.45)], n)
    m.tour("Eau", [(1.3, 8.45), (1.52, 8.62)], n)
    m.tour("Pierre", [(.5, 8.4), (.3, 8.9), (.55, 9.3), (.6, 9.6), (.25, 10.1), (.34, 10.35), (.06, 10.8)], 8)
    if not m.lod:
        for i in range(n):
            boule(m, "PierreS", 1.55 * math.cos(TAU * i / n), 1.55 * math.sin(TAU * i / n), 1.92, .18, 5)
    for k, (r0, z0, r1, z1) in enumerate(((3.15, 5.72, 4.35, 1.4), (1.6, 8.66, 2.45, 5.5))):
        for i in range(4):
            a = TAU * i / 4 + .4 + .79 * k
            c, s = math.cos(a), math.sin(a)
            pts = [(lerp(r0, r1, t) * c, lerp(r0, r1, t) * s, z0 + (z1 - z0) * t * t + .35 * t * (1 - t)) for t in (0, .2, .4, .6, .8, 1)]
            m.tube("Eau", pts, lambda t: .1 + .08 * t, 5)
            if not m.lod and k == 0:
                tore(m, "Eau", r1 * c, r1 * s, 1.47, .55, .22, .08, 10)
    m.col_disque(6.8, 0, 2.2)
    m.col_disque(1.3, 2.2, 8.0)
    m.point("son_eau", 0, 0, 4)


@modele("fontaine_murale", 1, "fontaine", "Fontaine adossée : dos au plan y = 0, coquille sculptée et bec de bronze. Contre un mur.", sol=1.0, budget=6000)
def fontaine_murale(m):
    for j in range(5):                                        # dosseret en assises
        z = -1 if j == 0 else .9 + (j - 1) * 1.45
        z1 = .9 + j * 1.45
        cuts = [-3.0, -1.0, 1.1, 3.0] if j % 2 else [-3.0, -1.9, .1, 1.9, 3.0]
        for a, b in zip(cuts, cuts[1:]):
            m.biseau(m.rng.choice(("Pierre", "Pierre", "PierreB")), ((a + b) / 2, -.45, (z + z1) / 2), (b - a - .04, .9, z1 - z - .04), .1)
    for s in (-1, 1):                                         # pilastres
        m.biseau("PierreC", (s * 3.15, -.65, .6), (1.0, 1.3, 3.2), .14)
        m.biseau("Pierre", (s * 3.15, -.55, 4.4), (.7, 1.1, 4.5), .12)
        m.biseau("PierreC", (s * 3.15, -.65, 6.85), (1.0, 1.3, .5), .12)
        boule(m, "PierreC", s * 3.15, -.65, 7.45, .42, 8)
    m.biseau("PierreC", (0, -.6, 6.95), (7.0, 1.3, .45), .14)
    K = 5 if m.lod else 11                                    # fronton en arc
    for i in range(K):
        a, b = math.pi * i / K + .008, math.pi * (i + 1) / K - .008
        Q = [(-r * math.cos(t), 7.1 + r * .62 * math.sin(t)) for r, t in ((1.9, a), (1.9, b), (2.9, b), (2.9, a))]
        P = [(x, y, z) for y in (-1.0, -.1) for x, z in Q]
        m.ajoute("PierreC" if i == K // 2 else "Pierre", P, m.HEX)
    m.plaque("PierreB", [(-1.95 * math.cos(math.pi * i / K), 7.1 + 1.95 * .62 * math.sin(math.pi * i / K)) for i in range(K + 1)], .5,
             Matrix.Translation((0, -.4, 0)))
    nc = 5 if m.lod else 9                                    # coquille
    for i in range(nc):
        a = math.pi * (i + .5) / nc
        m.poutre("PierreC", (0, -.98, 3.9), (-1.55 * math.cos(a), -1.02, 3.9 + 1.55 * math.sin(a)), .14, .2, haut=(0, 1, 0), fin=3.0)
    boule(m, "PierreC", 0, -1.0, 3.8, .55, 8)
    m.tube("Fer", [(0, -1.0, 3.6), (0, -1.6, 3.62), (0, -1.95, 3.4)], .17, 8)
    tore(m, "Fer", 0, -1.95, 3.24, .26, .1, .2, 8)
    m.tube("Eau", [(0, -1.95, 3.35), (0, -2.15, 2.9), (0, -2.3, 2.2), (0, -2.35, 1.5)], .13, 6)
    # bac : demi-octogone
    ext = [(-3.0, -.8), (-3.0, -2.4), (-1.7, -3.6), (1.7, -3.6), (3.0, -2.4), (3.0, -.8)]
    inte = [(-2.45, -.8), (-2.45, -2.15), (-1.45, -3.05), (1.45, -3.05), (2.45, -2.15), (2.45, -.8)]
    for i in range(5):
        q = [ext[i], ext[i + 1], inte[i + 1], inte[i]]
        m.hexa(m.rng.choice(("Pierre", "PierreB")), [(x, y, -1) for x, y in q], [(x, y, 1.75) for x, y in q])
        k = [(ext[j][0] * 1.07, ext[j][1] * 1.05 if ext[j][1] < -1 else ext[j][1]) for j in (i, i + 1)] + \
            [(inte[j][0] * .96, inte[j][1] * .97 if inte[j][1] < -1 else inte[j][1]) for j in (i + 1, i)]
        m.hexa("PierreC", [(x, y, 1.75) for x, y in k], [(x, y, 2.1) for x, y in k])
    fond = [(x * 1.02, y) for x, y in inte]
    for cle, z0, z1 in (("PierreS", -1, .5), ("Eau", .48, 1.5)):
        P = [(x, y, z) for z in (z0, z1) for x, y in fond]
        m.ajoute(cle, P, [(5, 4, 3, 2, 1, 0), (6, 7, 8, 9, 10, 11)] + [(i, (i + 1) % 6, (i + 1) % 6 + 6, i + 6) for i in range(6)])
    tore(m, "Eau", 0, -2.35, 1.46, .6, .2, .08)
    m.col((0, -.6, 4.0), (7.3, 1.3, 8.0))
    m.col((0, -3.2, 1.05), (5.6, .8, 2.1))
    for s in (-1, 1):
        m.col((s * 2.75, -1.9, 1.05), (.7, 2.2, 2.1))
    m.point("son_eau", 0, -2.3, 2)


@modele("puits_couvert", 1, "puits", "Margelle de pierre, treuil, seau et petit toit de bardeaux.", sol=1.0)
def puits_couvert(m):
    bloc_anneau(m, 2.05, 2.8, -1, .9, 10, 0, pans=2)
    bloc_anneau(m, 2.05, 2.75, .9, 2.0, 10, .5, pans=2)
    bloc_anneau(m, 1.9, 3.0, 2.0, 2.45, 8, .2, cles=("PierreC",), pans=2)
    m.tour("PierreS", [(2.15, -1), (2.15, .4)], 10)
    m.tour("Eau", [(2.12, .36), (2.12, .8)], 10)
    for s in (-1, 1):
        m.poutre("Bois", (s * 2.55, 0, -1), (s * 2.55, 0, 7.6), .55, .55)
        m.poutre("BoisS", (s * 2.55, 0, 5.8), (s * 1.4, 0, 7.3), .28)
    m.poutre("BoisS", (-3.3, 0, 7.4), (3.3, 0, 7.4), .45, .45)
    for s in (-1, 1):
        m.poutre("Bois", (s * 2.55, -1.9, 7.45), (s * 2.55, 1.9, 7.45), .3, .3)
    toit_pans(m, -3.6, 3.6, 2.5, 7.45, 9.5, 3, 1.45)
    for s in (-1, 1):
        for a, b in (((0, 7.5), (0, 9.4)),):
            m.poutre("BoisS", (s * 2.55, *a), (s * 2.55, *b), .3)
    m.cyl("BoisB", (-2.4, 0, 5.2), (2.4, 0, 5.2), .42, n=9)
    for i in range(1 if m.lod else 5):
        m.anneau("Corde", (-.45 + i * .2, 0, 5.2), .47, .1, 10, 4, "X")
    m.tube("Fer", [(2.6, 0, 5.2), (3.15, 0, 5.2), (3.15, -.75, 4.75), (3.65, -.75, 4.75)], .1, 5)
    m.tube("Corde", [(.1, -.47, 5.2), (.1, -.5, 4.4), (.1, -.47, 3.6)], .08, 4)
    m.tour("Bois", [(.5, 0), (.68, 1.0), (.58, 1.0), (.55, .85)], 8, .1, -.47, 2.45)
    tore(m, "Fer", .1, -.47, 3.15, .72, .12, .14, 8)
    m.anneau("Fer", (.1, -.47, 3.45), .62, .06, 8, 4, "Y", 0, math.pi)
    boule(m, "Fer", .1, -.47, 4.05, .14, 5)
    m.tube("Corde", [(.1, -.47, 3.6), (.1, -.47, 4.1)], .08, 4)
    m.col_disque(2.95, 0, 2.45)
    for s in (-1, 1):
        m.col((s * 2.55, 0, 4.9), (.6, .6, 5.0))
    m.col((0, 0, 8.4), (7.2, 5.0, 1.6))


# ------------------------------------------------------------------------------------------------ statues
def piedestal(m, h=3.6, w=4.4):
    m.biseau("PierreS", (0, 0, .35), (w + .9, w + .9, .7), .16)
    m.biseau("PierreB", (0, 0, .95), (w + .2, w + .2, .5), .18)
    m.biseau("Pierre", (0, 0, (1.2 + h - .5) / 2), (w - .5, w - .5, h - 1.7), .22)
    m.biseau("PierreC", (0, 0, h - .25), (w + .2, w + .2, .5), .16)
    if not m.lod:
        for s in (-1, 1):
            m.anneau("PierreC", (0, s * (w / 2 - .24), h * .52), .6, .11, 14, 4, "Y")
            boule(m, "PierreC", 0, s * (w / 2 - .25), h * .52, .25, 7)
    m.col((0, 0, h / 2), (w + .3, w + .3, h))


def ellipse(m, cle, profil, z=0.0, plat=.72, n=14, plis=0.0, k=9, x=0.0, y=0.0):
    """Révolution aplatie, avec plis de tissu en option."""
    with m.a(x, y, z, m=Matrix.Diagonal((1, plat, 1, 1))):
        m.tour(cle, profil, n if not m.lod else 8, module=(lambda a, t, q: 1 + plis * (1 - t * .7) * math.sin(k * a)) if plis else None)


def membre(m, cle, pts, r0, r1, n=8):
    m.tube(cle, pts, lambda t: lerp(r0, r1, t), n)


def tete(m, x, y, z, cle="Pierre"):
    m.tour(cle, [(.24, -.5), (.28, .2)], 8, x, y, z - .55)
    m.tour(cle, [(.26, -.5), (.5, -.3), (.6, .05), (.58, .35), (.42, .6), (.1, .72)], 12 if not m.lod else 8, x, y, z)
    if not m.lod:                                             # visage lisse : un nez et une arcade, aucun portrait
        m.hexa(cle, [(x - .1, y - .66, z - .08), (x + .1, y - .66, z - .08), (x + .08, y - .45, z - .08), (x - .08, y - .45, z - .08)],
               [(x - .05, y - .6, z + .18), (x + .05, y - .6, z + .18), (x + .06, y - .46, z + .2), (x - .06, y - .46, z + .2)])
        m.poutre(cle, (x - .36, y - .48, z + .24), (x + .36, y - .48, z + .24), .12, .1)


def cape(m, z0, z1, l0, l1, y0, y1, ep=.2, onde=.16):
    """Pan de tissu dans le dos, des épaules (z1, largeur l1) au bas (z0, largeur l0)."""
    nu, nv = (4, 2) if m.lod else (10, 6)
    P, F = [], []
    for j in range(nv + 1):
        t = j / nv
        for i in range(nu + 1):
            u = i / nu - .5
            P.append((u * lerp(l0, l1, t), lerp(y0, y1, t) - .9 * u * u * (1.6 - t) + onde * (1 - t) * math.sin(u * 22), lerp(z0, z1, t)))
    for j in range(nv):
        for i in range(nu):
            a = j * (nu + 1) + i
            F.append((a, a + 1, a + nu + 2, a + nu + 1))
    m.toile("PierreB", P, F, ep)


@modele("statue_gardien", 1, "statue", "Gardien à la lance et à l'écu (motif d'anneaux inventé) sur piédestal.", budget=6000,
        b=dict(Pierre=(112, 148, 128), Fer=(186, 150, 84)))
def statue_gardien(m):
    h = 3.6
    piedestal(m, h)
    z = h
    for s in (-1, 1):                                         # bottes et jambes
        m.biseau("PierreS", (s * .55, -.2, z + .22), (.65, 1.25, .44), .14)
        membre(m, "PierreB", [(s * .55, .05, z + .3), (s * .55, 0, z + 1.4), (s * .48, .05, z + 2.8)], .36, .42)
    ellipse(m, "Pierre", [(1.3, 0), (1.05, .9), (.82, 1.7), (.8, 1.95)], z + 1.9, plis=.07, n=20)
    ellipse(m, "PierreC", [(.86, 0), (.92, .12), (.86, .34)], z + 3.68)
    ellipse(m, "Pierre", [(.8, 0), (.95, .7), (1.1, 1.5), (.98, 1.95), (.45, 2.25)], z + 3.85, .66)
    cape(m, z + .45, z + 5.95, 2.9, 1.9, 1.35, .62)
    for s in (-1, 1):
        ellipse(m, "PierreC", [(.55, 0), (.5, .28), (.22, .5)], z + 5.55, .9, 10, x=s * 1.12)
        boule(m, "PierreC", s * .55, -.62, z + 5.75, .16, 6)
    tete(m, 0, -.05, z + 7.0)
    m.tour("PierreS", [(.66, 0), (.68, .18), (.62, .42), (.42, .72), (.1, .86)], 12, 0, 0, z + 7.12)
    tore(m, "PierreC", 0, 0, z + 7.1, .75, .16, .18, 12)
    m.plaque("PierreC", [(-.55, z + 7.75), (-.3, z + 8.3), (.2, z + 8.45), (.65, z + 8.0), (.3, z + 8.05), (.1, z + 7.9)], .18,
             Matrix.Rotation(math.pi / 2, 4, "Z"))
    lx, ly = 1.85, -.75                                       # lance tenue à droite, talon sur le piédestal
    m.cyl("Fer", (lx, ly, z), (lx, ly, z + 9.3), .13, n=8)
    m.tour("Fer", [(.14, 0), (.24, .12), (.12, .3)], 8, lx, ly, z + 9.1)
    m.plaque("Fer", [(-.08, 9.3), (-.38, 9.85), (0, 10.9), (.38, 9.85), (.08, 9.3)], .12, Matrix.Translation((lx, ly, z)))
    membre(m, "Pierre", [(1.15, 0, z + 5.6), (1.75, .1, z + 4.55), (1.82, -.55, z + 4.6)], .36, .24)
    boule(m, "PierreC", lx, ly, z + 4.65, .3, 8)
    membre(m, "Pierre", [(-1.15, 0, z + 5.6), (-1.7, -.1, z + 4.4), (-1.55, -.6, z + 3.85)], .36, .24)
    boule(m, "PierreC", -1.55, -.68, z + 3.8, .28, 8)
    ecu = [(-.95, 3.5), (.95, 3.5), (.85, 1.6), (0, .02), (-.85, 1.6)]
    with m.a(-1.6, -.98, z):
        m.plaque("PierreB", ecu, .28)
        m.plaque("PierreC", [(x * .78, 1.95 + (q - 1.95) * .8) for x, q in ecu], .14, Matrix.Translation((0, -.18, 0)))
        for q in (.85, 1.6, 2.35):
            for k in (-1, 1):
                m.poutre("PierreS", (k * .5, -.27, q), (0, -.27, q + .45), .15, .14, haut=(0, 1, 0))
    m.col((0, 0, h + 4.2), (3.8, 2.2, 8.4))


@modele("statue_musicienne", 1, "statue", "Musicienne à la flûte traversière, longue robe et châle, sur piédestal rond.", budget=6000,
        b=dict(Pierre=(112, 148, 128), Fer=(186, 150, 84)))
def statue_musicienne(m):
    h = 3.2
    bloc_anneau(m, .3, 3.2, 0, .6, 8, cles=("PierreS", "PierreB"))
    m.tour("Pierre", [(2.5, .55), (2.5, .9), (2.05, 1.2), (1.95, 2.55), (2.35, 2.85), (2.4, h), (.1, h + .02)], 16)
    if not m.lod:
        for i in range(8):
            a = TAU * (i + .5) / 8
            boule(m, "PierreC", 2.02 * math.cos(a), 2.02 * math.sin(a), 1.9, .24, 6)
    z = h
    ellipse(m, "Pierre", [(1.6, 0), (1.45, .5), (1.05, 1.8), (.78, 2.9), (.58, 3.7)], z, .8, 28, .09, 11)
    ellipse(m, "PierreC", [(.64, 0), (.68, .14), (.6, .3)], z + 3.55)
    ellipse(m, "Pierre", [(.6, 0), (.74, .7), (.86, 1.35), (.66, 1.75), (.3, 1.95)], z + 3.75, .7)
    for s in (-1, 1):
        m.biseau("PierreS", (s * .42, -1.05, z + .14), (.5, .9, .28), .1)
    tete(m, 0, -.08, z + 6.4)
    m.tour("PierreB", [(.4, -.15), (.66, .12), (.64, .45), (.42, .72), (.1, .82)], 12, 0, .1, z + 6.4)
    boule(m, "PierreB", 0, .68, z + 6.55, .42, 8)
    ellipse(m, "PierreB", [(.62, -.9), (.55, -.2), (.3, .3)], z + 6.4, .55, 10, y=.45)
    tore(m, "PierreC", 0, .05, z + 6.72, .68, .1, .14, 12)
    fz = z + 5.95                                             # flûte sous la bouche, vers sa droite
    m.cyl("Fer", (-.55, -.8, fz + .12), (2.15, -.92, fz - .28), .1, n=8)
    for s, main, coude in ((-1, (.3, -.88, fz - .02), (-.75, -.85, z + 4.35)), (1, (1.35, -.9, fz - .18), (1.55, -.45, z + 4.55))):
        membre(m, "Pierre", [(s * .82, .02, z + 5.25), coude, main], .3, .17)
        boule(m, "PierreC", *main, .2, 7)
        membre(m, "PierreC", [tuple(Vector((s * .82, .02, z + 5.25)).lerp(Vector(coude), q)) for q in (.55, 1.0)], .28, .34)
    cape(m, z + 1.5, z + 5.4, 2.3, 1.5, 1.15, .48, .16, .13)
    for s in (-1, 1):
        membre(m, "PierreB", [(s * .72, .45, z + 5.4), (s * .66, -.15, z + 5.55), (s * .2, -.66, z + 4.7), (0, -.7, z + 4.45)], .2, .17, 6)
    boule(m, "PierreC", 0, -.74, z + 4.5, .2, 7)
    m.col_disque(3.0, 0, h)
    m.col((0, 0, h + 3.6), (2.8, 2.2, 7.2))


# ------------------------------------------------------------------------------------------------ lumières
@modele("lampadaire_pierre_fer", 1, "lampadaire", "Fût de pierre, crosse de fer et lanterne suspendue.", sol=1.0)
def lampadaire(m):
    m.biseau("PierreB", (0, 0, 0), (2.0, 2.0, 2.0), .22)
    m.biseau("PierreC", (0, 0, 1.2), (1.5, 1.5, .45), .14)
    m.tour("Pierre", [(.62, 1.3), (.52, 2.0), (.42, 6.2), (.5, 6.4)], 8)
    m.tour("PierreC", [(.45, 6.3), (.7, 6.6), (.7, 6.9), (.3, 7.1)], 8)
    m.cyl("Fer", (0, 0, 7.0), (0, 0, 10.2), .2, .16, 8)
    boule(m, "Fer", 0, 0, 10.35, .28, 8)
    tore(m, "Fer", 0, 0, 7.6, .34, .2, .2, 8)
    m.tube("Fer", [(0, 0, 9.6), (0, -.7, 10.35), (0, -1.6, 10.4), (0, -2.1, 9.9), (0, -2.1, 9.55)], .13, 6)
    m.tube("Fer", [(0, 0, 7.9), (0, -.9, 8.3), (0, -1.25, 9.2), (0, -.8, 9.55), (0, -.55, 9.15), (0, -.85, 8.95)], .09, 5)
    m.poutre("Fer", (0, -1.05, 9.1), (0, -1.55, 10.4), .12)
    m.cyl("Fer", (0, -2.1, 9.58), (0, -2.1, 9.3), .05, n=6)
    lanterne(m, 0, -2.1, 7.34, 1.0, 24)
    m.col((0, 0, 4.0), (1.5, 1.5, 8.0))


@modele("lanterne_murale", 1, "lanterne", "Potence murale : dos au plan y = 0 ; poser le bas à 6 studs du sol.", hauteur_pose=6.0)
def lanterne_murale(m):
    m.biseau("Fer", (0, -.1, 2.3), (.9, .2, 2.6), .06)
    for q in (1.25, 3.35):
        for s in (-1, 1):
            boule(m, "Fer", s * .25, -.22, q, .12, 6)
    m.tube("Fer", [(0, -.15, 3.1), (0, -.9, 3.45), (0, -1.6, 3.3), (0, -1.75, 2.85)], .12, 6)
    m.tube("Fer", [(0, -.15, 1.4), (0, -.8, 1.9), (0, -1.15, 2.6), (0, -1.45, 3.32)], .09, 5)
    m.tube("Fer", [(0, -1.15, 2.6), (0, -.75, 2.95), (0, -.5, 2.65), (0, -.75, 2.45)], .07, 5)
    m.cyl("Fer", (0, -1.75, 2.9), (0, -1.75, 2.1), .05, n=6)
    lanterne(m, 0, -1.75, 0, 1.05, 18)
    m.point("fixation", 0, 0, 2.3)


@modele("lanterne_bois", 1, "lanterne", "Lanterne sur poteau de bois à bras, pour ruelles et villages.", sol=1.0)
def lanterne_bois(m):
    for i in range(3):
        a = TAU * i / 3 + .5
        m.pierre("PierreB", (.6 * math.cos(a), .6 * math.sin(a), .15), (.9, .8, .7), math.degrees(a))
    m.poutre("Bois", (0, 0, -1), (0, .05, 7.6), .65, .65, fin=.82, g=.02)
    m.tour("BoisS", [(.5, 0), (.5, .15), (.05, .55)], 4, 0, .05, 7.55)
    m.poutre("BoisS", (0, .35, 6.9), (0, -2.0, 6.9), .34, .4)
    m.poutre("BoisS", (0, -.1, 5.4), (0, -1.3, 6.8), .28)
    for q in (6.2, 3.2):
        if q > 4 or not m.lod:
            tore(m, "Fer", 0, .03, q, .46, .2, .2, 8)
    m.cyl("Fer", (0, -1.75, 6.75), (0, -1.75, 6.3), .05, n=6)
    lanterne(m, 0, -1.75, 4.32, 1.0, 18)
    m.col((0, 0, 3.8), (.8, .8, 7.6))


# ------------------------------------------------------------------------------------------------ bancs
def assises(m, z, xs=(-2.2, 0, 2.2), y=0.0):
    for i, x in enumerate(xs):
        m.point(f"assise_{i + 1}", x, y, z)


@modele("banc_pierre", 1, "banc", "Banc de pierre à pieds sculptés, trois places.", b=dict(Pierre=(196, 160, 136)))
def banc_pierre(m):
    for s in (-1, 1):
        x = s * 2.6
        prof = [(-.95, 0), (.95, 0), (.95, .28), (.55, .55), (.45, .95), (.75, 1.45), (-.75, 1.45), (-.45, .95), (-.55, .55), (-.95, .28)]
        m.plaque("PierreB", prof, .8, Matrix.Translation((x, 0, 0)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
        if not m.lod:
            for sx in (-1, 1):
                m.anneau("PierreC", (x + sx * .42, 0, .85), .26, .07, 10, 4, "X")
    for a, b in ((-3.6, -.02), (.02, 3.6)):
        m.biseau("PierreC", ((a + b) / 2, 0, 1.72), (b - a, 2.1, .56), .18)
    m.biseau("PierreS", (0, .05, .55), (4.6, .4, .3), .1)
    assises(m, 2.0)
    m.col((0, 0, 1.0), (7.2, 2.1, 2.0))


@modele("banc_bois", 1, "banc", "Banc à dossier : lattes de chêne sur piètements de fer.", b=dict(Bois=(88, 112, 96), Fer=(96, 82, 70)))
def banc_bois(m):
    for s in (-1, 1):
        x = s * 2.85
        m.tube("Fer", [(x, -.95, 0), (x, -.8, .8), (x, -.95, 1.72), (x, .75, 1.72)], .15, 6)
        m.tube("Fer", [(x, 1.15, 0), (x, .75, .9), (x, .75, 1.72), (x, 1.05, 2.9), (x, 1.25, 4.0)], .15, 6)
        m.tube("Fer", [(x, -.8, 1.7), (x, -.95, 2.55), (x, -.4, 2.8), (x, .5, 2.72), (x, .95, 2.75)], .12, 5)
        m.poutre("Fer", (x, -.82, .7), (x, .8, .8), .14)
    for i in range(3):
        m.biseau("Bois" if i % 2 else "BoisB", (0, -.72 + i * .62, 1.92), (6.6, .54, .22), .07)
    for i in range(3):
        y, z = .84 + i * .14, 2.55 + i * .6
        m.poutre("BoisB" if i % 2 else "Bois", (-3.3, y, z), (3.3, y, z), .2, .48, haut=(0, -.22, 1), g=.01)
    assises(m, 2.05, y=-.1)
    m.col((0, 0, 1.0), (6.6, 2.0, 2.0))
    m.col((0, 1.1, 3.0), (6.6, .5, 2.2))


# ------------------------------------------------------------------------------------------------ étals
def etal_base(m):
    for s in (-1, 1):
        m.poutre("Bois", (s * 3.9, -2.0, 0), (s * 3.9, -2.0, 7.0), .38)
        m.poutre("Bois", (s * 3.9, 2.0, 0), (s * 3.9, 2.0, 8.2), .38)
        m.poutre("BoisS", (s * 3.9, 2.0, 8.0), (s * 3.9, -2.95, 6.72), .24)
        m.poutre("BoisS", (s * 3.9, -2.0, 2.55), (s * 3.9, 2.0, 2.55), .24)
    for y, z in ((2.0, 7.95), (-2.0, 6.85)):
        m.poutre("BoisS", (-4.2, y, z), (4.2, y, z), .28)
    for i in range(3):                                        # plateau
        m.biseau("BoisB" if i % 2 else "Bois", (0, -1.55 + i * .9, 2.83), (8.3, .86, .28), .06)
    n = 3 if m.lod else 9                                     # devanture
    for i in range(n):
        w = 7.6 / n
        m.bc("Bois" if i % 2 else "BoisB", -3.8 + w * (i + .5), -1.9, 1.45, w - .06, .18, 2.4)
    m.poutre("BoisS", (-4.0, -2.03, .45), (4.0, -2.03, .45), .2, .3)
    n = 8                                                     # auvent rayé et festons
    for i in range(n):
        a, b = -4.6 + 9.2 * i / n, -4.6 + 9.2 * (i + 1) / n
        cle = "Toile" if i % 2 == 0 else "ToileB"
        prof = [(2.45, 8.38), (-.4, 7.55), (-3.25, 6.9)]
        for (y0, z0), (y1, z1) in zip(prof, prof[1:]):
            m.hexa(cle, [(a, y1, z1 - .14), (b, y1, z1 - .14), (b, y0, z0 - .14), (a, y0, z0 - .14)], [(a, y1, z1), (b, y1, z1), (b, y0, z0), (a, y0, z0)])
        c = (a + b) / 2
        m.plaque(cle, [(a, 6.92), (a, 6.25), (c - .25, 5.95), (c + .25, 5.95), (b, 6.25), (b, 6.92)], .14, Matrix.Translation((0, -3.2, 0)))
    m.col((0, -.7, 1.5), (8.4, 2.7, 3.0))
    for s in (-1, 1):
        m.col((s * 3.9, 2.0, 4.0), (.45, .45, 8.0))
    m.point("vendeur", 0, 1.9, 0)
    m.point("client", 0, -4.2, 0)


def cagette(m, x, y, z, w, d, h=.55, incl=0.0):
    with m.a(x, y, z, m=Matrix.Rotation(math.radians(incl), 4, "X")):
        m.bc("BoisB", 0, 0, .08, w, d, .16)
        for s in (-1, 1):
            m.bc("Bois", s * (w / 2 - .07), 0, h / 2, .14, d, h)
            m.bc("Bois", 0, s * (d / 2 - .07), h / 2, w, .14, h)


@modele("etal_fruits", 1, "etal", "Étal de fruits et légumes sous auvent rayé.")
def etal_fruits(m):
    etal_base(m)
    for i, (cle, r) in enumerate((("Fruit", .3), ("Orange", .31), ("Vert", .34), ("Jaune", .29))):
        x = -2.85 + i * 1.9
        cagette(m, x, -.75, 3.05, 1.75, 2.0, incl=14)
        with m.a(x, -.75, 3.05, m=Matrix.Rotation(math.radians(14), 4, "X")):
            for j in range(3):
                for k in range(3):
                    if m.lod and (j + k) % 2:
                        continue
                    boule(m, cle, -.52 + k * .52 + m.u(-.05, .05), -.6 + j * .58, .38 + m.u(0, .08), r, 5)
        m.poutre("BoisS", (x, -.1, 2.95), (x, -.1, 3.3), .5, .2)
    for x, cle in ((-2.3, "Prune"), (2.4, "Vert")):
        m.tour("Osier", [(.6, 0), (.85, .9), (.92, 1.0), (.72, 1.0)], 8, x, -2.95, 0)
        for dx, dy in ((.15, .1), (-.2, -.05)):
            boule(m, cle, x + dx, -2.95 + dy, 1.0, .42, 5, .85)
    caisse(m, -2.3, 1.0, 0, (2.0, 1.6, 1.4), 8, False)
    caisse(m, 2.4, .9, 0, (1.8, 1.6, 1.2), -6, False)


@modele("etal_etoffes", 1, "etal", "Étal d'étoffes : rouleaux empilés et lés suspendus.", b=dict(Toile=(94, 132, 92), ToileB=(224, 176, 120)))
def etal_etoffes(m):
    etal_base(m)
    cles = ["Prune", "Bleu", "Orange", "Vert", "Fruit", "Creme", "Jaune"]
    for i in range(4):
        x = -3.3 + i * 1.05
        for k, (dx, z, r) in enumerate(((0, 3.45, .5), (.52, 4.25, .46))):
            if k and i == 3:
                continue
            cle = cles[(i + 3 * k) % 7]
            m.cyl(cle, (x + dx, -1.75, z), (x + dx, .55, z), r, n=8)
            m.cyl("BoisS", (x + dx, -1.9, z), (x + dx, .7, z), .12, n=6)
    for i, cle in enumerate(("Bleu", "Creme", "Fruit", "Emaux")):      # piles pliées
        for k in range(4 - i % 2):
            m.biseau(cles[(i + k) % 7] if k % 2 else cle, (1.55 + (i % 2) * 1.55 + m.u(-.05, .05), -1.2 + (i // 2) * 1.2, 3.1 + k * .27),
                     (1.35, 1.0, .26), .07)
    m.poutre("BoisS", (-4.0, 1.75, 6.9), (4.0, 1.75, 6.9), .2)
    for i, cle in enumerate(("Bleu", "Orange", "Prune", "Vert")):
        x = -2.7 + i * 1.8
        nz = 2 if m.lod else 5
        P = [(x + u * .7 * (1 + .08 * math.sin(j)), 1.6 + .14 * math.sin(u * 5 + j), 6.95 - j * (2.6 + .5 * (i % 2)) / nz)
             for j in range(nz + 1) for u in (-1, -.33, .33, 1)]
        m.toile(cle, P, [(j * 4 + k, j * 4 + k + 1, j * 4 + k + 5, j * 4 + k + 4) for j in range(nz) for k in range(3)], .14)
    m.tour("Osier", [(.7, 0), (.95, 1.1), (1.0, 1.2), (.8, 1.2)], 8, 2.9, -2.95, 0)
    for k, (dx, dy) in enumerate(((0, 0), (.35, .25), (-.35, .2), (.1, -.35))):
        m.cyl(cles[k + 1], (2.9 + dx * .5, -2.95 + dy * .5, .5), (2.9 + dx * 1.5, -2.95 + dy * 1.5, 2.6 - k * .15), .25, n=7)


def pot(m, cle, x, y, z, e, forme=0, n=7):
    P = ([(.4, 0), (.68, .35), (.7, .7), (.4, 1.05), (.3, 1.3), (.42, 1.42), (.3, 1.42)],
         [(.45, 0), (.55, .1), (.82, .6), (.85, .75), (.72, .75), (.4, .35)],
         [(.3, 0), (.5, .25), (.55, .9), (.45, 1.35), (.24, 1.6), (.22, 1.95), (.36, 2.05), (.22, 2.05)])[forme]
    if m.lod:
        P = P[:-1:2] + [P[-1]]
    m.tour(cle, [(r * e, h * e) for r, h in P], n, x, y, z)


@modele("etal_poteries", 1, "etal", "Étal de potier : jarres, cruches, bols et étagère.", b=dict(Toile=(96, 130, 100), ToileB=(214, 196, 160)))
def etal_poteries(m):
    etal_base(m)
    for i, (x, y, f, e, cle) in enumerate(((-3.3, -.9, 2, .85, "Argile"), (-2.2, -1.4, 0, .9, "Emaux"), (-1.15, -.6, 1, .85, "Argile"),
                                           (.15, -1.2, 2, .9, "Creme"), (1.25, -.7, 0, 1.0, "Argile"), (2.3, -1.4, 1, .8, "Bleu"), (3.35, -.8, 0, .85, "Emaux"))):
        pot(m, cle, x, y, 2.95, e, f)
    m.bc("BoisB", 0, 1.8, 4.6, 7.7, 1.0, .18)
    for i in range(5):
        pot(m, ("Argile", "Emaux", "Bleu", "Creme")[i % 4], -2.9 + i * 1.45, 1.8, 4.68, .65, (i * 2) % 3, 6)
    for x, y, e, cle in ((-3.0, -2.95, 1.35, "Argile"), (-1.65, -3.1, .95, "Argile"), (3.0, -2.95, 1.2, "Emaux")):
        pot(m, cle, x, y, 0, e, 0, 8)
    for k in range(2):
        pot(m, "Creme", 1.7, -3.0, k * .35, .8, 1)
    m.tour("Osier", [(.9, 0), (1.05, .25), (.85, .3), (.1, .2)], 10, -.1, -3.0, 0)


@modele("panneau_affichage", 1, "panneau", "Panneau d'avis couvert, feuilles sans texte (le jeu pose les annonces par-dessus : point `affiche`).", sol=1.0)
def panneau_affichage(m):
    for s in (-1, 1):
        m.biseau("PierreB", (s * 3.3, 0, .1), (1.1, 1.1, .8), .14)
        m.poutre("Bois", (s * 3.3, 0, -1), (s * 3.3, 0, 7.6), .55)
        m.poutre("BoisS", (s * 3.3, 0, 1.3), (s * 2.3, 0, 2.6), .28)
    for i in range(5):
        m.biseau("BoisB" if i % 2 else "Bois", (0, 0, 3.0 + i * .8), (6.3, .3, .77), .06)
    for z in (2.45, 6.75):
        m.poutre("BoisS", (-3.4, 0, z), (3.4, 0, z), .5, .36)
    toit_pans(m, -4.0, 4.0, 1.25, 7.45, 8.6, 3, 1.1)
    for s in (-1, 1):
        m.poutre("BoisS", (s * 3.3, -1.0, 7.4), (s * 3.3, 1.0, 7.4), .25)
        m.poutre("BoisS", (s * 3.3, 0, 7.4), (s * 3.3, 0, 8.55), .3)
    for i, (x, z, w, h, a) in enumerate(((-2.0, 5.2, 1.7, 2.1, 4), (.1, 4.4, 1.9, 1.5, -3), (2.05, 5.0, 1.5, 2.0, -6), (-.3, 6.0, 1.3, .9, 7),
                                         (-2.1, 3.3, 1.2, 1.1, -8), (1.8, 3.25, 1.6, .95, 5))):
        with m.a(x, -.2 - .008 * i, z, m=Matrix.Rotation(math.radians(a), 4, "Y")):
            m.bc("Papier", 0, 0, 0, w, .09, h)
            boule(m, "Fer", 0, -.07, h / 2 - .14, .09, 5)
            if i % 2 == 0:
                m.tour("Encre", [(.2, 0), (.2, .08)], 8, w * .22, -.02, -h * .25, m=Matrix.Rotation(math.pi / 2, 4, "X"))
    m.col((0, 0, 4.0), (7.2, .7, 8.0))
    m.point("affiche", 0, -.3, 4.7)
    m.point("lecteur", 0, -3.0, 0)


# ================================================================================================ LOT 2
@modele("borne_pierre", 2, "borne", "Borne de route à tête ronde, repère gravé (chevrons et pastille).", sol=1.0, b=dict(Pierre=(184, 146, 122), Peint=(122, 168, 160)))
def borne(m):
    prof = [(-.95, -1), (.95, -1), (.82, 2.5)] + [(.82 * math.cos(math.pi * i / 8), 2.5 + .82 * math.sin(math.pi * i / 8)) for i in range(1, 8)] + [(-.82, 2.5)]
    m.plaque("Pierre", prof, 1.15)
    m.biseau("PierreB", (0, 0, .2), (2.3, 1.7, .55), .14)
    for q in (1.55, 2.05):
        m.plaque("Peint", [(-.45, q), (0, q + .34), (.45, q), (.45, q + .18), (0, q + .52), (-.45, q + .18)], .1, Matrix.Translation((0, -.6, 0)))
    m.tour("Peint", [(.24, 0), (.24, .1)], 10, 0, -.54, 2.95, m=Matrix.Rotation(math.pi / 2, 4, "X"))
    m.biseau("PierreC", (0, 0, 1.2), (1.95, 1.3, .26), .08)
    for i in range(7):
        a = TAU * i / 7 + .3
        m.pierre("PierreS", (1.35 * math.cos(a), 1.05 * math.sin(a), .12), (m.u(.55, .9), m.u(.45, .7), m.u(.35, .6)), m.u(0, 90))
    m.col((0, 0, 1.6), (1.9, 1.3, 3.2))


@modele("poteau_indicateur", 2, "panneau", "Trois flèches à pictogrammes (maison, montagne, eau) : tourner chaque direction au manifeste (`fleches`).",
        sol=1.0, fleches=[dict(pictogramme="maison", angle=0, hauteur=7.4), dict(pictogramme="montagne", angle=140, hauteur=6.1),
                          dict(pictogramme="eau", angle=-115, hauteur=4.8)])
def poteau_indicateur(m):
    for i in range(5):
        a = TAU * i / 5
        m.pierre("PierreB" if i % 2 else "PierreS", (.75 * math.cos(a), .75 * math.sin(a), .2), (1.0, .85, .8), math.degrees(a))
    m.poutre("Bois", (0, 0, -1), (0, 0, 8.3), .62, g=.015)
    m.tour("BoisS", [(.52, 0), (.52, .14), (.05, .6)], 4, 0, 0, 8.25, m=Matrix.Rotation(math.pi / 4, 4, "Z"))
    for k, (ang, z) in enumerate(((0, 7.4), (140, 6.1), (-115, 4.8))):
        with m.a(0, 0, z, ang):
            m.plaque("BoisB", [(-.45, -.55), (2.9, -.55), (3.7, 0), (2.9, .55), (-.45, .55), (-.15, 0)], .3, Matrix.Translation((0, -.4, 0)))
            boule(m, "Fer", 0, -.56, 0, .13, 6)
            ep, T = .44, Matrix.Translation((1.6, -.4, 0))
            if k == 0:
                m.plaque("Peint", [(-.5, -.38), (.5, -.38), (.5, .04), (.68, -.02), (0, .45), (-.68, -.02), (-.5, .04)], ep, T)
            elif k == 1:
                m.plaque("Peint", [(-.75, -.36), (.75, -.36), (.38, .22), (.2, .02), (-.14, .42)], ep, T)
            else:
                for q in (-.22, .2):
                    pts = [(.9, -.6, q), (1.25, -.6, q + .2), (1.6, -.6, q), (1.95, -.6, q + .2), (2.3, -.6, q)]
                    for yy in (-.58, -.22):
                        for a, b in zip(pts, pts[1:]):
                            m.poutre("Peint", (a[0], yy, a[2]), (b[0], yy, b[2]), .15, .15, haut=(0, 1, 0))
    m.col((0, 0, 4.2), (.8, .8, 8.4))


@modele("abri_voyageur", 2, "abri", "Abri de relais : banc, demi-cloisons, toit de bardeaux et lanterne.", sol=1.0)
def abri(m):
    for s in (-1, 1):
        for y, h in ((-3.0, 8.4), (3.0, 8.4)):
            m.biseau("PierreB", (s * 5.6, y, .05), (1.3, 1.3, .7), .16)
            m.poutre("BoisS", (s * 5.6, y, -1), (s * 5.6, y, h), .6)
        for y, d in ((-3.0, 1), (3.0, -1)):
            m.poutre("Bois", (s * 5.6, y, 6.9), (s * 5.6, y + d * 1.4, 8.2), .28)
        m.poutre("Bois", (s * 5.6, -3.0, 8.3), (s * 5.6, 3.0, 8.3), .4)
        m.poutre("Bois", (s * 5.6, -3.0, 3.6), (s * 5.6, 3.0, 3.6), .35)
        for i in range(3 if m.lod else 7):
            w = 5.4 / (3 if m.lod else 7)
            m.bc("BoisB" if i % 2 else "Bois", s * 5.6, -2.7 + w * (i + .5), 1.9, .2, w - .05, 3.2)
        m.poutre("Bois", (s * 5.6, 0, 8.4), (s * 5.6, 0, 10.5), .35)
        for d in (-1, 1):
            m.poutre("Bois", (s * 5.6, d * 3.4, 8.45), (s * 5.6, 0, 10.55), .3)
    for y in (-3.0, 3.0):
        m.poutre("BoisS", (-6.1, y, 8.3), (6.1, y, 8.3), .45)
    n = 8 if m.lod else 16
    for i in range(n):
        w = 11.2 / n
        h = 7.9 + (0 if m.lod else m.u(-.15, .1))
        m.bc("BoisB" if i % 3 == 1 else "Bois", -5.6 + w * (i + .5), 3.05, .25 + h / 2, w - .05, .24, h)
    toit_pans(m, -6.7, 6.7, 4.1, 8.15, 10.8, 4, 1.6)
    for i in range(2):
        m.biseau("BoisB", (0, 1.7 + i * .72, 1.9), (10.4, .66, .28), .07)
    for x in (-4.3, 0, 4.3):
        m.bc("BoisS", x, 2.05, .88, .45, 1.2, 1.76)
    assises(m, 2.05, (-3.2, 0, 3.2), 1.9)
    m.cyl("Fer", (0, -3.0, 8.2), (0, -3.0, 7.6), .06, n=6)
    lanterne(m, 0, -3.0, 5.64, 1.0, 18)
    m.col((0, 3.05, 4.2), (11.8, .5, 8.4))
    for s in (-1, 1):
        m.col((s * 5.6, 0, 1.9), (.5, 6.0, 3.8))
        m.col((s * 5.6, -3.0, 4.2), (.65, .65, 8.4))
    m.col((0, 2.05, 1.0), (10.4, 1.5, 2.0))
    m.col((0, 0, 9.4), (13.4, 8.2, .6))


@modele("abreuvoir", 2, "abreuvoir", "Auge de pierre alimentée par un bec de bois.", sol=1.0, b=dict(Pierre=(184, 146, 122)))
def abreuvoir(m):
    for x in (-2.6, 2.6):
        m.biseau("PierreB", (x, 0, 0), (1.3, 2.7, 2.0), .2)
    m.biseau("PierreB", (0, 0, 1.2), (7.6, 2.8, .45), .12)
    for s in (-1, 1):
        for a, b in ((-3.8, -.6), (-.6, 3.8)):
            m.biseau(m.rng.choice(("Pierre", "PierreC")), ((a + b) / 2, s * 1.2, 1.9), (b - a - .03, .48, 1.25), .12)
        m.biseau("Pierre", (s * 3.58, 0, 1.9), (.46, 1.95, 1.25), .1)
    m.bc("Eau", 0, 0, 1.68, 6.75, 1.95, .62)
    m.poutre("Bois", (-4.5, 0, -1), (-4.5, 0, 4.4), .7, g=.015)
    m.tour("BoisS", [(.56, 0), (.56, .15), (.05, .55)], 4, -4.5, 0, 4.35, m=Matrix.Rotation(math.pi / 4, 4, "Z"))
    m.tube("BoisS", [(-4.4, 0, 3.55), (-3.4, 0, 3.5), (-2.65, 0, 3.3)], .22, 6)
    tore(m, "Fer", -4.5, 0, 3.45, .55, .2, .2, 8)
    m.tube("Eau", [(-2.68, 0, 3.3), (-2.4, 0, 3.0), (-2.3, 0, 2.5), (-2.28, 0, 1.95)], .12, 6)
    m.col((0, 0, 1.25), (7.6, 2.9, 2.5))
    m.col((-4.5, 0, 2.2), (.8, .8, 4.4))


def buche(m, x, y, z, r, lg):
    n = 5 if m.lod else 7
    dy = m.u(-.18, .18)
    m.cyl("BoisS", (x, -lg / 2 + dy, z), (x, lg / 2 + dy, z), r, n=n, bouts=True)
    if not m.lod:
        for s in (-1, 1):
            m.cyl("Coupe", (x, s * (lg / 2 - .03) + dy, z), (x, s * (lg / 2 + .05) + dy, z), r * .8, n=n)


@modele("tas_de_bois", 2, "tas_bois", "Bûches empilées entre pieux, billot et hache.", b=dict(Bois=(150, 130, 112)))
def tas_de_bois(m):
    r = .48
    for j in range(5):
        for i in range(7 - (j % 2)):
            if j == 4 and i in (0, 5, 6):
                continue
            buche(m, -3.0 + i * .98 + (j % 2) * .49, 0, r * .95 + j * .84, r * m.u(.9, 1.08), 3.0)
    for s in (-1, 1):
        for y in (-.9, .9):
            m.poutre("Bois", (s * 3.65, y, 0), (s * 3.65, y, 3.9 + m.u(-.2, .3)), .34, g=.02)
        m.poutre("Bois", (s * 3.65, -.9, 3.0), (s * 3.65, .9, 3.0), .2)
    m.tour("BoisS", [(.95, 0), (.85, .2), (.82, 1.3)], 9, 4.9, -1.2, 0)
    m.tour("Coupe", [(.78, 0), (.76, .08)], 9, 4.9, -1.2, 1.28)
    m.poutre("BoisB", (4.9, -1.2, 1.7), (6.0, -1.7, 3.0), .18)
    m.plaque("Fer", [(-.5, 1.25), (.15, 1.25), (.3, 2.05), (-.35, 2.0)], .16, Matrix.Translation((4.98, -1.22, 0)))
    for i, (x, y) in enumerate(((3.0, -2.0), (-1.2, -2.1), (-2.2, -2.3))):
        with m.a(x, y, .24, 25 + 50 * i):
            m.hexa("Coupe", [(-.9, -.3, -.24), (.9, -.3, -.24), (.9, .3, -.24), (-.9, .3, -.24)],
                   [(-.9, -.03, .28), (.9, -.03, .28), (.9, .03, .28), (-.9, .03, .28)])
    m.col((0, 0, 2.1), (7.6, 3.1, 4.2))
    m.col((4.9, -1.2, .7), (1.8, 1.8, 1.4))


@modele("charrette", 2, "charrette", "Charrette à bras dételée, chargée de sacs ; brancards posés sur une chambrière.", b=dict(Bois=(120, 130, 120), ToileB=(172, 150, 118)))
def charrette(m):
    for s in (-1, 1):
        roue(m, s * 2.75, .5, 2.2, 2.2)
        m.poutre("BoisS", (s * 1.75, 4.0, 2.65), (s * 1.75, -3.6, 2.65), .36, .46)
        m.poutre("Bois", (s * 1.75, -3.4, 2.65), (s * 1.35, -7.6, 1.9), .32, .36, fin=.75)
        for q in (-3.3, .5, 3.8):
            m.poutre("BoisS", (s * 2.0, q, 2.6), (s * 2.3, q, 4.7), .24)
        for k in (0, 1):
            m.poutre("BoisB" if k else "Bois", (s * (2.12 + k * .11), -3.5, 3.55 + k * .75), (s * (2.12 + k * .11), 4.0, 3.55 + k * .75), .16, .5, g=.02)
    m.cyl("Fer", (-3.3, .5, 2.2), (3.3, .5, 2.2), .2, n=8)
    n = 1 if m.lod else 6
    for i in range(n):
        m.bc("BoisB" if i % 2 else "Bois", 0, -3.6 + (i + .5) * 7.6 / n, 2.95, 4.2, 7.6 / n - .05, .24)
    m.bc("BoisS", 0, 4.0, 3.6, 4.2, .22, 1.2)
    m.poutre("Bois", (-1.6, -7.3, 1.95), (1.6, -7.3, 1.95), .28)
    m.poutre("BoisS", (0, -7.3, 0), (0, -7.3, 1.95), .3)
    for i, (x, y, z, a) in enumerate(((-1.0, 2.6, 3.05, 8), (1.0, 2.5, 3.05, -12), (-.9, .6, 3.05, -5), (1.05, .5, 3.05, 10), (.05, 1.6, 3.6, 80))):
        with m.a(x, y, z, a):
            j = [m.u(.9, 1.1) for _ in range(10)]
            m.tour("Sac", [(.6, 0), (.92, .3), (.9, .85), (.55, 1.25), (.2, 1.4), (.34, 1.7), (.1, 1.62)], 6 if m.lod else 8,
                   module=lambda an, t, q: lerp(j[int(an / TAU * 10) % 10], 1, t))
            tore(m, "Corde", 0, 0, 1.34, .32, .14, .12, 8)
    tonneau(m, .2, -1.8, 3.05, .85, 2.0)
    m.collisions.pop()
    m.col((0, .4, 2.8), (6.0, 7.8, 4.0))
    m.col((0, -5.4, 2.0), (3.2, 4.0, .8))


@modele("barriere_champ", 2, "barriere", "Travée de 10 studs (x = -5 à 5), à répéter : un poteau à gauche seulement.", sol=1.0,
        raccords=[[-5, 0, 0], [5, 0, 0]], b=dict(Bois=(176, 164, 146)))
def barriere(m):
    for x, h in ((-4.75, 4.3), (0, 3.9)):
        m.poutre("BoisS", (x, 0, -1), (x + m.u(-.08, .08), 0, h), .55, .5, fin=.85, g=.02)
        m.tour("BoisB", [(.36, 0), (.05, .3)], 4, x, 0, h - .02, m=Matrix.Rotation(math.pi / 4, 4, "Z"))
    for k, z in enumerate((1.3, 2.45, 3.55)):
        m.poutre("Bois" if k % 2 else "BoisB", (-5.0, -.33, z + m.u(-.1, .1)), (5.0, -.33, z + m.u(-.1, .1)), .22, .42, g=.03, n=1)
        for x in (-4.75, 0):
            boule(m, "Fer", x, -.46, z, .1, 5)
    m.poutre("Bois", (-4.6, .3, 1.2), (-.2, .3, 3.5), .18, .36, haut=(0, 1, 0))
    m.poutre("Bois", (.2, .3, 3.5), (5.0, .3, 1.2), .18, .36, haut=(0, 1, 0))
    m.col((0, 0, 2.0), (10, .9, 4.0))


def pierres_seches(m, x0, x1, T=1.9, bouts=(False, False)):
    """Mur de pierres sèches le long de X, de x0 à x1 exactement."""
    z = -1.0
    for j, h in enumerate((1.6, .85, .8, .7)):
        x = x0
        while x < x1 - .05:
            lg = m.u(1.7, 2.9) if not (j % 2 == 1 and x == x0) else m.u(.9, 1.4)
            b = x1 if x1 - x - lg < .9 else x + lg
            w = T * (1 - .09 * j) * m.u(.9, 1.06)
            cle = m.rng.choice(("Pierre", "PierreB", "PierreB", "PierreS", "PierreC"))
            a_, b_ = x + .03 if x > x0 else x, b - .03 if b < x1 else b
            m.biseau(cle, ((a_ + b_) / 2, m.u(-.07, .07), z + h / 2), (b_ - a_, w, h + .06), .24)
            x = b
        z += h
    x = x0 + .1
    while x < x1 - .2:                                        # couronnement de pierres debout
        lg = min(m.u(.55, .95), x1 - .1 - x)
        if x1 - .1 - x - lg < .4:
            lg = x1 - .1 - x
        with m.a(x + lg / 2, m.u(-.06, .06), z + .25, m=Matrix.Rotation(math.radians(m.u(-9, 9)), 4, "Y")):
            m.biseau(m.rng.choice(("Pierre", "PierreB", "PierreS")), (0, 0, 0), (lg * .92, T * .62 * m.u(.85, 1.1), m.u(.65, .9)), .2)
        x += lg


@modele("muret_travee", 2, "muret", "Muret de pierres sèches, travée de 16 (x = -8 à 8), hauteur 3,4.", sol=1.0,
        raccords=[[-8, 0, 0], [8, 0, 0]], b=dict(Pierre=(176, 150, 128)))
def muret_travee(m):
    pierres_seches(m, -8, 8)
    m.col((0, 0, 1.7), (16, 1.9, 3.4))


@modele("muret_angle", 2, "muret", "Angle à 90 degrés : entrée en x = -4, sortie en y = 4.", sol=1.0, raccords=[[-4, 0, 0], [0, 4, 0]],
        b=dict(Pierre=(176, 150, 128)))
def muret_angle(m):
    pierres_seches(m, -4, -.9)
    with m.a(0, 0, 0, 90):
        pierres_seches(m, .9, 4)
    z = -1.0
    for h in (1.6, .85, .8, .7):
        m.biseau(m.rng.choice(("Pierre", "PierreB", "PierreC")), (0, 0, z + h / 2), (1.85, 1.85, h + .06), .26)
        z += h
    m.pierre("PierreS", (0, 0, 3.4), (1.6, 1.6, 1.0), 20)
    m.col((-1.55, 0, 1.7), (4.9, 1.9, 3.4))
    m.col((0, 2.45, 1.7), (1.9, 3.1, 3.4))


@modele("muret_bout", 2, "muret", "Bout de muret : raccord en x = -2, grosse pierre dressée à l'extrémité.", sol=1.0, raccords=[[-2, 0, 0]],
        b=dict(Pierre=(176, 150, 128)))
def muret_bout(m):
    pierres_seches(m, -2, 1.0)
    m.plaque("PierreB", [(.85, -1), (2.4, -1), (2.3, 3.2), (2.0, 4.1), (1.35, 4.35), (.95, 3.8)], 2.0)
    for i, (x, y) in enumerate(((2.75, -.6), (2.6, .8), (1.6, -1.25))):
        m.pierre("PierreS", (x, y, .2), (.8, .7, .6), 30 * i)
    m.col((.2, 0, 1.7), (4.4, 2.0, 3.4))


@modele("autel_route", 2, "autel", "Petit autel de bord de route : niche, anneau à la graine (motif inventé), offrandes.", sol=1.0,
        b=dict(Pierre=(184, 146, 122), Toile=(92, 140, 132)))
def autel(m):
    m.biseau("PierreS", (0, 0, -.25), (3.6, 2.8, 1.5), .2)
    m.biseau("PierreB", (0, -.1, .75), (2.8, 2.2, .55), .16)
    m.tour("Pierre", [(1.0, 1.0), (.75, 1.4), (.65, 2.4), (.95, 2.75)], 8)
    m.biseau("PierreC", (0, -.1, 2.95), (3.2, 2.3, .45), .12)
    m.biseau("Pierre", (0, .7, 4.55), (2.5, .45, 2.8), .1)
    for s in (-1, 1):
        m.biseau("Pierre", (s * 1.18, .05, 4.4), (.42, 1.2, 2.5), .1)
        m.biseau("PierreC", (s * 1.18, -.6, 5.62), (.6, .5, .28), .06)
    toit_pans(m, -1.95, 1.95, 1.45, 5.75, 7.0, 3, .75, .05)
    for s in (-1, 1):
        m.plaque("PierreB", [(-1.4, 0), (1.4, 0), (0, 1.24)], .3, Matrix.Translation((s * 1.2, .05, 5.74)) @ Matrix.Rotation(math.pi / 2, 4, "Z"))
    m.biseau("Pierre", (0, .1, 5.8), (2.8, 1.5, .24), .06)
    m.anneau("PierreC", (0, .42, 4.55), .78, .15, 8 if m.lod else 16, 5, "Y")
    m.tour("PierreC", [(.12, -.45), (.34, -.2), (.3, .05), (.05, .55)], 8, 0, .42, 4.5)
    m.poutre("PierreC", (0, .45, 3.1), (0, .45, 4.1), .16)
    for s in (-1, 1):
        m.poutre("PierreC", (0, .45, 4.1), (s * .62, .45, 4.3), .14, .12)
    m.tour("Bois", [(.22, 0), (.45, .3), (.36, .3), (.1, .15)], 8, -.55, -.6, 3.16)
    for i in range(3):
        boule(m, "Toile", -.55 + .18 * math.cos(i * 2.1), -.6 + .18 * math.sin(i * 2.1), 3.45, .15, 5)
    m.tour("PierreS", [(.28, 0), (.3, .1)], 8, .6, -.6, 3.16)
    m.tour("Lueur", [(.14, 0), (.16, .5), (.04, .8)], 6, .6, -.6, 3.24)
    m.lumiere(.6, -.6, 4.0, 10, .8)
    tore(m, "Toile", 0, 0, 2.3, .8, .16, .2, 8)
    for i, a in enumerate((-.45, .05, .5)):
        x, y = .82 * math.sin(a), -.82 * math.cos(a)
        P = [(x + u * .14 + .05 * j * (i - 1), y - .03 * j - .04, 2.4 - j * (.45 + .08 * i)) for j in range(4) for u in (-1, 1)]
        m.toile("Toile", P, [(j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2) for j in range(3)], .08)
    m.col((0, 0, 3.6), (3.4, 2.6, 7.2))
    m.point("priere", 0, -3.0, 0)


@modele("tonneaux_caisses", 2, "decor", "Groupe de tonneaux, caisses et sac.", b=dict(Bois=(108, 92, 82), Fer=(150, 110, 70), ToileB=(156, 168, 140)))
def tonneaux_caisses(m):
    tonneau(m, -2.0, .5)
    tonneau(m, -.1, 1.2, 0, .95, 2.45)
    caisse(m, 2.3, .6, 0, (2.3, 2.2, 1.9), 8)
    caisse(m, 2.2, .7, 1.9, (1.6, 1.6, 1.4), -16)
    caisse(m, .9, -1.2, 0, (1.7, 1.5, 1.2), -9)
    tonneau(m, -1.05, .85, 2.64, .72, 1.7)
    with m.a(-2.6, -1.3, 0, 25):
        m.tour("Sac", [(.65, 0), (.95, .35), (.9, .9), (.55, 1.35), (.22, 1.5), (.38, 1.82), (.12, 1.75)], 7 if m.lod else 10)
        tore(m, "Corde", 0, 0, 1.45, .34, .14, .12, 8)
        m.col((0, 0, .8), (1.6, 1.6, 1.6))


# ================================================================================================ export et contrôles
def arr(v, n=2):
    return [round(float(x), n) for x in v]


def flottants(m, sol, mural):
    """Îlots qui ne touchent ni le sol (ni le mur) ni un îlot déjà tenu : « rien qui flotte »."""
    ilots = []
    for P, F, *_ in m.mailles.values():
        pere = list(range(len(P)))

        def tete(i):
            while pere[i] != i:
                pere[i] = pere[pere[i]]
                i = pere[i]
            return i
        for a, b, c in F:
            pere[tete(b)] = tete(a)
            pere[tete(c)] = tete(a)
        par = {}
        for t in F:
            par.setdefault(tete(t[0]), []).append(t)
        for T in par.values():
            ids = sorted({i for t in T for i in t})
            num = {v: k for k, v in enumerate(ids)}
            V = [Vector(P[i]) for i in ids]
            T2 = [[num[i] for i in t] for t in T]
            Q = V + [(V[a] + V[b] + V[c]) / 3 for a, b, c in T2] + [(V[t[k]] + V[t[(k + 1) % 3]]) / 2 for t in T2 for k in range(3)]
            mn = Vector([min(v[i] for v in V) for i in range(3)])
            mx = Vector([max(v[i] for v in V) for i in range(3)])
            ilots.append((BVHTree.FromPolygons(V, T2), Q, mn, mx))
    tenu = [mn.z <= .12 or (mural and mx.y >= -.05) for _, _, mn, mx in ilots]
    pile = [i for i, t in enumerate(tenu) if t]
    while pile:
        i = pile.pop()
        a, Q, mn, mx = ilots[i]
        for j, (b, R, n0, n1) in enumerate(ilots):
            if tenu[j] or any(mn[k] > n1[k] + .09 or n0[k] > mx[k] + .09 for k in range(3)):
                continue
            if a.overlap(b) or any((h := b.find_nearest(q, .09))[0] is not None for q in Q) or any(a.find_nearest(q, .09)[0] is not None for q in R):
                tenu[j] = True
                pile.append(j)
    return [arr((ilots[i][2] + ilots[i][3]) / 2, 1) for i, t in enumerate(tenu) if not t]


def lire():
    return {e["nom"]: e for e in O.lire_manifeste().get("modeles", [])}


def produire(seuls):
    os.makedirs(SORTIE, exist_ok=True)
    anciens = lire()
    for r in MODELES:
        nom = r["nom"]
        if seuls and nom not in seuls:
            continue
        f = os.path.join(SORTIE, nom + ".glb")
        m, tri, (mn, mx) = B.exporter(nom, r["fn"], dict(TEINTES), f, prof=r["sol"])
        couleurs = {p: m.mailles[p][3] for p in tri}
        tot = sum(tri.values())
        mats = {m.mat_piece[k][0] for k in tri}
        e = dict(nom=nom, lot=r["lot"], type=r["type"], fichier=nom + ".glb", facade="-Y", enterre=r["sol"],
                 triangles=dict(total=tot, **tri), taille=arr([mx[i] - mn[i] for i in range(3)]), emprise=dict(min=arr(mn), max=arr(mx)),
                 couleurs_defaut={k: list(couleurs[k]) for k in tri}, matieres={k: m.mat_piece[k][0] for k in tri},
                 textures={k: "RF_" + m.mat_piece[k][1] for k in tri if m.mat_piece[k][1]}, notes=r["notes"])
        e["habillages"] = dict(a={k: list(couleurs[k]) for k in tri}, b={k: list(r["b"].get(k, SECONDE[k])) for k in tri})
        e["collisions"] = [dict(centre=arr(c), taille=arr(s), rot_z=round(math.degrees(rz), 2), pente=round(math.degrees(p), 2)) for c, s, rz, p in m.collisions]
        e["points"], e["lumieres"] = m.points, m.lumieres
        e.update(r["plus"])
        en_l_air = flottants(m, r["sol"], nom in ("lanterne_murale", "fontaine_murale"))
        ouverts = m.ouverts
        fl = f"{nom}_LOD1.glb"
        _, tl, _ = B.exporter(nom, r["fn"], dict(TEINTES), os.path.join(SORTIE, fl), 1, None, couleurs, prof=r["sol"])
        e["lod"] = [dict(fichier=fl, triangles=sum(tl.values()))]
        anciens[nom] = e
        alerte = ("" if tot <= r["budget"] else " HORS BUDGET") + ("" if len(mats) <= 4 else " TROP DE MATIERES") + \
                 (f" FLOTTE {en_l_air[:6]}" if en_l_air else "") + (f" OUVERTS {ouverts}" if ouverts else "")
        print(f"MODELE {nom:22s} {tot:5d} tri LOD {e['lod'][0]['triangles']:5d} {len(tri)}p z={mn[2]:.2f}..{mx[2]:.1f}{alerte}", flush=True)
        d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut, avant vers -Y (GLB : Y haut). z = 0 au sol ; `enterre` = profondeur sous le sol.",
                 angles="degres", rotation="rot_z tourne autour de la verticale ; pente tourne ensuite autour de l'axe X local de la boîte.",
                 couleurs="Couleur vue = couleur de la pièce (habillages.a ou .b) x couleur de sommet (COLOR_0, sRGB direct). Glow est un Neon, Eau en Glass (transparence 0,35).",
                 assemblages=dict(muret=["muret_travee", "muret_angle", "muret_bout"], barriere=["barriere_champ"]),
                 modeles=[anciens[q["nom"]] for q in MODELES if q["nom"] in anciens])
        with open(os.path.join(SORTIE, "manifeste.json"), "w", encoding="utf-8") as fm:
            json.dump(d, fm, indent=1, ensure_ascii=False)


# ================================================================================================ rendus
def poser(d, nom, x=0.0, y=0.0, z=0.0, rz=0.0, hab="a"):
    e = d[nom]
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(rz), 4, "Z")
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, nom + ".glb"))
    for o in [o for o in bpy.data.objects if o not in avant]:
        if o.type == "MESH":
            p = o.name.split(".")[0]
            o.data.color_attributes[0].name = "Color"
            o.data.materials.clear()
            tex = e["textures"].get(p)
            o.data.materials.append(O.matiere_blender(p, (tuple(e["habillages"][hab][p]), e["matieres"][p], tex[3:] if tex else None), False, True))
        if not o.parent:
            o.matrix_world = M @ o.matrix_world
    O.lampes([(M @ Vector(l["position"]), l) for l in e.get("lumieres", [])], k=.25)


def temoin(x, y, z=0.0):
    m = O.Modele("temoin", {"_ao": 0, "AccentB": (64, 110, 170), "Cire": (226, 182, 140)})
    for s in (-1, 1):
        m.bx("Charbon", s * .5 - .4, -.4, 0, .8, .8, 2.2)
        m.bx("AccentB", s * 1.35 - .32, -.35, 2.2, .64, .7, 1.95)
    m.bx("AccentB", -1.0, -.5, 2.2, 2.0, 1.0, 2.0)
    m.tour("Cire", [(.3, 0), (.62, .25), (.64, .9), (.35, 1.3)], 10, 0, 0, 4.2)
    m.finir()
    O.poser("temoin", O.vers_meshes(m), Matrix.Translation((x, y, z)))


def image(chemin, construire, res, fond=(132, 140, 96), tex="terre"):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cam, cible, foc = construire()
    O.ciel(False)
    O.sol("Sol_vue", fond, z=0.0, tex=tex)
    O.rendre(chemin, cam, cible, foc, res, 10, expo=.1)


def case(d, nom, res, ang=-28):
    """Un modèle seul avec le personnage, cadré sur sa taille."""
    f = os.path.join(BROUILLON, f"m_{nom}_{res[0]}.png")

    def c():
        e = d[nom]
        mn, mx = Vector(e["emprise"]["min"]), Vector(e["emprise"]["max"])
        mural = nom in ("lanterne_murale", "fontaine_murale")
        z = e.get("hauteur_pose", 0.0)
        poser(d, nom, 0, 0, z)
        if nom == "lanterne_murale":
            m = O.Modele("mur", {"_ao": 0, "Wall": (206, 196, 172)})
            m.bx("Wall", -3, 0, 0, 6, 1, 11)
            m.finir()
            O.poser("mur", O.vers_meshes(m))
        px = mn.x - 2.0 if not mural else -6.0 if nom == "fontaine_murale" else -4.0
        temoin(px, 0.0 if mural is False else -1.2)
        x0, x1 = min(px - 1.2, mn.x), mx.x
        haut = max(6.0, mx.z + z)
        c_ = Vector(((x0 + x1) / 2, (mn.y + mx.y) / 2, haut * .46))
        R = max((x1 - x0) * 1.02, haut * 1.4, (mx.y - mn.y) * 1.1)
        a, el = math.radians(ang), math.radians(14)
        cam = c_ + Vector((math.sin(a) * math.cos(el), -math.cos(a) * math.cos(el), math.sin(el))) * (R * 1.32 + 2)
        return cam, c_, 45
    image(f, c, res)
    return f


def coller(chemin, lignes):
    """lignes = [[fichier, ...], ...] de même largeur totale."""
    I = []
    for L in lignes:
        row = []
        for f in L:
            im = bpy.data.images.load(f)
            w, h = im.size
            a = np.empty(w * h * 4, "f")
            im.pixels.foreach_get(a)
            row.append(a.reshape(h, w, 4))
        I.append(row)
    W = max(sum(a.shape[1] for a in r) for r in I)
    H = sum(r[0].shape[0] for r in I)
    T = np.full((H, W, 4), 1, "f")
    y = H
    for r in I:
        y -= r[0].shape[0]
        x = 0
        for a in r:
            T[y:y + a.shape[0], x:x + a.shape[1]] = a
            x += a.shape[1]
    s = bpy.data.images.new("planche", W, H)
    s.pixels.foreach_set(T.ravel())
    s.filepath_raw, s.file_format = chemin, "PNG"
    s.save()
    print("PLANCHE", chemin)


def vues(quoi):
    os.makedirs(BROUILLON, exist_ok=True)
    noms = [r["nom"] for r in MODELES if quoi == f"lot{r['lot']}"] or quoi.split(",")
    d = lire()
    f = [case(d, n, (360, 300)) for n in noms]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    col = min(5, len(f))
    coller(os.path.join(BROUILLON, "vues.png"), [f[i:i + col] for i in range(0, len(f), col)])


def place(d):
    poser(d, "fontaine_vasques", 0, 2)
    poser(d, "etal_fruits", -18, 9, 0, 24)
    poser(d, "etal_etoffes", -7, 17, 0, 6, "b")
    poser(d, "etal_poteries", 18, 9, 0, -26)
    poser(d, "statue_gardien", 7, 18)
    poser(d, "statue_musicienne", -21, -4, 0, 30)
    poser(d, "puits_couvert", 19, -5, 0, -20)
    for x, y in ((-10, -8), (11, -9), (-13, 21), (15, 19)):
        poser(d, "lampadaire_pierre_fer", x, y, 0, 25 if x < 0 else -25)
    poser(d, "banc_pierre", -10, 2, 0, 90)
    poser(d, "banc_bois", 11, 1, 0, -90)
    poser(d, "panneau_affichage", -24, 7, 0, 55)
    poser(d, "fontaine_murale", 0, 27)
    m = O.Modele("mur", {"_ao": 0, "Wall": (214, 200, 170)})
    m.bx("Wall", -12, 27, 0, 24, 2, 11)
    m.finir()
    O.poser("mur", O.vers_meshes(m))
    poser(d, "lanterne_murale", -7, 27, 5.5)
    poser(d, "lanterne_murale", 7, 27, 5.5)
    poser(d, "tonneaux_caisses", -16, -10, 0, 20)
    poser(d, "lanterne_bois", 22, 3, 0, -60)
    for x, y in ((-3.5, -9), (-18, 4.5), (8, 6), (14, -3)):
        temoin(x, y)
    return (-9, -50, 24), (0, 6, 2.5), 34


def route(d):
    poser(d, "abri_voyageur", -10, 9, 0, 12)
    for x in (2, 18):
        poser(d, "muret_travee", x, 12)
    poser(d, "muret_angle", 30, 12, 0, 0)
    poser(d, "muret_bout", -25, 9, 0, 180)
    for i in range(3):
        poser(d, "barriere_champ", 30, 16 + 4 + 10 * i - 4, 0, 90)
    poser(d, "poteau_indicateur", 1, -2)
    poser(d, "borne_pierre", 8, -5, 0, -15)
    poser(d, "charrette", 14, 1, 0, 65)
    poser(d, "abreuvoir", -20, -3, 0, 20)
    poser(d, "autel_route", 8, 6)
    poser(d, "tas_de_bois", 23, 6, 0, -10)
    poser(d, "tonneaux_caisses", -2, 7, 0, -5)
    for x, y in ((-12, 1), (4, -5)):
        temoin(x, y)
    return (-8, -44, 18), (1, 5, 2), 36


def planche():
    os.makedirs(BROUILLON, exist_ok=True)
    d = lire()
    a, b = os.path.join(BROUILLON, "place.png"), os.path.join(BROUILLON, "route.png")
    image(a, lambda: place(d), (800, 540), (178, 166, 144), "pierre_champs")
    image(b, lambda: route(d), (800, 540), (150, 136, 100))
    f = [case(d, r["nom"], (320, 280)) for r in MODELES]
    vide = os.path.join(BROUILLON, "vide.png")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    v = bpy.data.images.new("vide", 320, 280)
    v.pixels.foreach_set(np.full(320 * 280 * 4, 1, "f"))
    v.filepath_raw, v.file_format = vide, "PNG"
    v.save()
    f += [vide] * (-len(f) % 5)
    coller(os.path.join(O.APERCU, DOMAINE + ".png"), [[a, b]] + [f[i:i + 5] for i in range(0, len(f), 5)])


if "--planche" in ARGS:
    planche()
elif "--vues" in ARGS:
    vues(ARGS[ARGS.index("--vues") + 1])
else:
    produire(ARGS[ARGS.index("--only") + 1].split(",") if "--only" in ARGS else None)
