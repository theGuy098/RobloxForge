"""Tour de la Guilde des Lames d'Azur : deux lames de cristal vrillées, repaire d'une guilde d'aventuriers fortunée.

sh tools/blender/blender --background --python art/blender/batiments/tour_guilde.py -- [--rapide | --rendu a,b | --final]

Plan en V. Chaque aile est une lame de verre à facettes ; entre elles, une faille vitrée ferme l'atrium. Repère d'aile : s = distance à l'étrave (pointe du V, côté mât), d = distance vers l'atrium depuis la façade
extérieure ; sg = +1 aile Est (x > 0), -1 aile Ouest. t = distance à l'étrave le long de l'axe (y = A - t).
Avant d'une pièce = -Y local.
"""
import math
import os
import random
import sys

import bpy  # noqa: F401  (avant bmesh)
import bmesh
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import commun  # noqa: E402
import details as D  # noqa: E402

A = 600.0             # y de l'étrave
W = 130.0             # profondeur d'une aile, galerie comprise
GAL = 100.0           # début de la galerie
L0 = 780.0            # longueur d'aile au sol
HV = 1080.0           # hauteur du toit de l'atrium : au-dessus, les lames se séparent
F = 80.0              # hauteur d'étage
N = 13                # niveaux 0 à 12
ILE_Z, Z0 = 10.0, 12.0
CI, RI = 150.0, 540.0  # centre y et rayon de l'île
S0 = 225.0            # début des salles
C30, S30, T30 = math.cos(math.pi / 6), 0.5, math.tan(math.pi / 6)
RT, RR = 70.0, 190.0  # restaurant : centre (t) et rayon
PS, PD, PR = 762.0, 65.0, 92.0  # plateforme : centre (s, d) et rayon
ASC = 285.0           # s des ascenseurs

bat = commun.Batiment("tour_guilde", "Tour de la Guilde des Lames d'Azur", (1120, 1500), (2, 2))

bat.angle_lisse = 38
for cle, rgb, mat, tr, refl, tex in [
    # structure et sols
    ("Nacre", (240, 242, 244), "SmoothPlastic", 0, 0.03, "metal_blanc"), ("Blanc", (240, 243, 246), "SmoothPlastic", 0, 0, "metal_blanc"),
    ("Lisse", (240, 242, 244), "SmoothPlastic", 0, 0.03, "platre"),
    ("Marbre", (232, 227, 218), "Marble", 0, 0, "marbre"), ("MarbreB", (246, 246, 246), "Marble", 0, 0.03, "marbre"),
    ("BleuM", (34, 62, 122), "Marble", 0, 0.03, "marbre"), ("Noir", (92, 100, 122), "Marble", 0, 0.03, "marbre_noir"),
    ("Dalle", (240, 236, 228), "Marble", 0, 0.03, "dallage"), ("Lagune", (150, 186, 202), "Marble", 0, 0.03, "dallage"),
    ("Mosaique", (70, 168, 186), "Marble", 0, 0.03, "mosaique"), ("Turquoise", (54, 160, 168), "Marble", 0, 0, "marbre"),
    ("Pierre", (206, 200, 188), "Limestone", 0, 0, "pierre_lisse"), ("Sombre", (66, 72, 88), "Slate", 0, 0, "pierre_sombre"),
    ("Parquet", (138, 88, 56), "WoodPlanks", 0, 0, "parquet"),
    # métaux et bois
    ("Or", (244, 200, 112), "Metal", 0, 0.1, "metal_martele"), ("Cisele", (242, 196, 108), "Metal", 0, 0.1, "or_cisele"),
    ("Acier", (164, 176, 192), "Metal", 0, 0.05, "metal_brosse"), ("Metal", (182, 188, 198), "Metal", 0, 0.05, "metal_martele"),
    ("Bois", (122, 74, 46), "Wood", 0, 0, "bois"), ("Sculpte", (128, 78, 48), "Wood", 0, 0, "bois_sculpte"),
    # étoffes, cuirs, papier
    ("Bleu", (30, 58, 122), "Fabric", 0, 0, "tissu_damas"), ("Azur", (38, 78, 156), "Fabric", 0, 0, "tissu_damas"),
    ("Rouge", (142, 28, 42), "Fabric", 0, 0, "tissu_damas"), ("Lin", (238, 234, 224), "Fabric", 0, 0, "tissu_damas"),
    ("Cuir", (132, 76, 48), "Leather", 0, 0, "cuir"), ("CuirB", (44, 64, 112), "Leather", 0, 0, "cuir"),
    ("CuirR", (132, 40, 42), "Leather", 0, 0, "cuir"), ("CuirV", (44, 88, 70), "Leather", 0, 0, "cuir"),
    ("Papier", (238, 224, 192), "SmoothPlastic", 0, 0, "papier"), ("Peau", (226, 176, 140), "SmoothPlastic", 0, 0, "platre"),
    # bêtes
    ("Pelage", (178, 122, 80), "Fabric", 0, 0, "fourrure"), ("Plume", (238, 226, 200), "Fabric", 0, 0, "plumes"),
    ("PlumeB", (166, 112, 66), "Fabric", 0, 0, "plumes"), ("Ecaille", (52, 128, 138), "Slate", 0, 0, "ecailles"),
    ("Os", (238, 226, 198), "Limestone", 0, 0, "ivoire"),
    # verre, eau, végétaux
    ("Verre", (132, 192, 238), "Glass", 0.76, 0.1, None), ("VerreB", (62, 138, 224), "Glass", 0.62, 0.12, None), ("VerreF", (22, 92, 196), "Glass", 0.46, 0.14, None),
    ("Eau", (58, 168, 188), "Glass", 0.38, 0.1, "verre_souffle"), ("Filet", (206, 238, 244), "Glass", 0.3, 0.05, None),
    ("Feuille", (74, 128, 66), "LeafyGrass", 0, 0, None), ("Feuille2", (112, 156, 78), "LeafyGrass", 0, 0, None),
    ("Gazon", (92, 146, 78), "LeafyGrass", 0, 0, "feuillage"), ("Haie", (58, 112, 66), "LeafyGrass", 0, 0, "feuillage"),
    ("Ecorce", (128, 98, 74), "Wood", 0, 0, "ecorce"), ("Terre", (78, 58, 44), "Slate", 0, 0, "pierre_lisse"),
    ("NeonT", (96, 226, 236), "Neon", 0, 0, None), ("NeonOr", (255, 212, 138), "Neon", 0, 0, None),
    ("NeonFeu", (255, 112, 38), "Neon", 0, 0, None), ("NeonV", (128, 235, 140), "Neon", 0, 0, None),
]:
    bat.materiau(cle, rgb, mat, tr, refl, 1.6 if mat == "Neon" else 0, texture=tex)


# --- outils de géométrie ------------------------------------------------------
BRUTS = {"squelette_dragon"}          # pièces laissées telles quelles (déjà proches de 10 000 triangles)


def pave(bm, m, sx, sy, sz, b=None):
    """Boîte aux arêtes abattues, centrée sur l'origine de m."""
    b = min(b or 0.14, 0.22 * min(sx, sy, sz))
    d = (sx / 2, sy / 2, sz / 2)
    v = {}
    for i in (-1, 1):
        for j in (-1, 1):
            for k in (-1, 1):
                s_ = (i, j, k)
                for a in range(3):
                    v[s_, a] = bm.verts.new(m @ Vector([s_[c] * (d[c] - (0 if c == a else b)) for c in range(3)]))
    for a in range(3):
        o, p = (a + 1) % 3, (a + 2) % 3
        for e in (-1, 1):
            def co(x, y):
                t = [0, 0, 0]
                t[a], t[o], t[p] = e, x, y
                return tuple(t)
            f = [v[co(x, y), a] for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            bm.faces.new(f if e > 0 else f[::-1])
            # chanfrein entre la face a (signe e) et la face o (signe g)
            for g in (-1, 1):
                q = [v[co(g, -1), a], v[co(g, 1), a], v[co(g, 1), o], v[co(g, -1), o]]
                bm.faces.new(q if e * g < 0 else q[::-1])
    for i in (-1, 1):
        for j in (-1, 1):
            for k in (-1, 1):
                t = [v[(i, j, k), a] for a in range(3)]
                bm.faces.new(t if i * j * k > 0 else t[::-1])


class Q:
    """Enveloppe courte autour d'un Kit ; `m` = repère courant pour les sous-objets."""

    def __init__(self, nom, fichier):
        self.nom = nom
        self.k = bat.kits[nom] if nom in bat.kits else bat.kit(nom, fichier)
        self.m, self.a = Matrix.Identity(4), 0.0
        self.fin = fichier not in ("enveloppe", "exterieur") and nom not in BRUTS

    def place(self, mat):
        """Reste-t-il des triangles pour détailler cette matière ?"""
        return self.fin and len(self.k.bm(mat).faces) < 3600

    def tr(self, x=0, y=0, z=0, deg=0):
        self.a = math.radians(deg)
        self.m = Matrix.Translation((x, y, z)) @ Matrix.Rotation(self.a, 4, "Z")
        return self

    def b(self, mat, x, y, z, sx, sy, sz, deg=0, tilt=0):
        """Boîte : centre x, y ; z = dessous. tilt : bascule autour de X (degrés)."""
        c = self.m @ Vector((x, y, z + sz / 2))
        if min(sx, sy, sz) >= 0.22 and mat[:4] not in ("Verr", "Neon") and self.place(mat):
            r = Matrix.Rotation(self.a + math.radians(deg), 4, "Z")
            pave(self.k.bm(mat), Matrix.Translation(c) @ (r @ Matrix.Rotation(math.radians(tilt), 4, "X") if tilt else r), sx, sy, sz)
            return
        self.k.box(mat, None, c, (sx, sy, sz), self.a + math.radians(deg),
                   Matrix.Rotation(math.radians(tilt), 4, "X") if tilt else None)

    def t(self, mat, a, b, r1, r2=None, n=8):
        if self.place(mat) and n > 4:
            n = max(n, 14 if max(r1, r2 or 0) > 0.4 else 9)
        self.k.tube(mat, None, self.m @ Vector(a), self.m @ Vector(b), r1, r1 if r2 is None else r2, n)

    def p(self, mat, pts, r, n=6):
        """Tube continu le long d'une polyligne ; r = rayon ou liste de rayons."""
        pts = [self.m @ Vector(p) for p in pts]
        rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        if self.place(mat) and n > 4:
            n = max(n, 12 if max(rs) > 0.4 else 8)
        bm = self.k.bm(mat)
        prec, cote = None, None
        d0 = (pts[1] - pts[0]).normalized()
        cote = d0.orthogonal().normalized()
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            cote = (cote - d * cote.dot(d)).normalized()
            o = d.cross(cote)
            an = [bm.verts.new(p + (cote * math.cos(u) + o * math.sin(u)) * rs[i])
                  for u in (j / n * math.tau for j in range(n))]
            if prec:
                for j in range(n):
                    q = (j + 1) % n
                    bm.faces.new((prec[j], prec[q], an[q], an[j]))
            else:
                bm.faces.new(list(reversed(an)))
            prec = an
        bm.faces.new(prec)

    def l(self, mat, profil, x=0, y=0, z=0, n=12, deg=0):
        """Révolution : profil [(rayon, z)] parcouru de bas en haut par l'extérieur."""
        bm = self.k.bm(mat)
        prec = None
        if self.place(mat) and n > 5 and not deg:
            n = max(n, 32 if max(p[0] for p in profil) > 2.5 else 20 if max(p[0] for p in profil) > 0.5 else 12)
        for r, h in profil:
            r = max(r, 0.02)
            an = [bm.verts.new(self.m @ Vector((x + r * math.cos(u), y + r * math.sin(u), z + h)))
                  for u in (j / n * math.tau + math.radians(deg) for j in range(n))]
            if prec:
                for j in range(n):
                    q = (j + 1) % n
                    bm.faces.new((prec[j], prec[q], an[q], an[j]))
            else:
                bm.faces.new(list(reversed(an)))
            prec = an
        bm.faces.new(prec)

    def o(self, mat, profil, x=0, y=0, z=0, n=16, ey=1.0, amp=0.0, plis=0, avance=0.0):
        """Tour ovale ; amp et plis : ondulation croissante vers le bas ; avance : décalage en y par unité de hauteur."""
        bm = self.k.bm(mat)
        prec = None
        h0, h1 = profil[0][1], profil[-1][1]
        for r, h in profil:
            f = 1 - (h - h0) / (h1 - h0)
            an = []
            for j in range(n):
                u = j / n * math.tau
                q_ = max(r, 0.02) * (1 + amp * f * math.cos(plis * u))
                an.append(bm.verts.new(self.m @ Vector((x + q_ * math.cos(u), y + q_ * ey * math.sin(u) + avance * h, z + h))))
            if prec:
                for j in range(n):
                    w = (j + 1) % n
                    bm.faces.new((prec[j], prec[w], an[w], an[j]))
            else:
                bm.faces.new(list(reversed(an)))
            prec = an
        bm.faces.new(prec)

    def s(self, mat, x, y, z, r, ex=1, ey=1, ez=1, sub=1, deg=0, tilt=0):
        m = (self.m @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(deg), 4, "Z")
             @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Diagonal((r * ex, r * ey, r * ez, 1)))
        if self.place(mat):
            sub = max(sub, 3 if r > 1.4 else 2 if r > 0.25 else 1)
        bmesh.ops.create_icosphere(self.k.bm(mat), subdivisions=sub, radius=1, matrix=m)

    def e(self, mat, pts, vec):
        """Polygone plan extrudé selon vec, orienté automatiquement vers l'extérieur."""
        bm = self.k.bm(mat)
        pts = [self.m @ Vector(p) for p in pts]
        vec = self.m.to_3x3() @ Vector(vec)
        nor = Vector((0, 0, 0))
        for i, p in enumerate(pts):
            nor += p.cross(pts[(i + 1) % len(pts)])
        if nor.dot(vec) < 0:
            pts.reverse()
        a = [bm.verts.new(p) for p in pts]
        b = [bm.verts.new(p + vec) for p in pts]
        n = len(pts)
        bm.faces.new(list(reversed(a)))
        bm.faces.new(b)
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))

    def nappe(self, mat, grille, vers):
        """Grille de points ; faces tournées vers le point ou la direction `vers(p)`."""
        bm = self.k.bm(mat)
        g = [[self.m @ Vector(p) for p in li] for li in grille]
        v = [[bm.verts.new(p) for p in li] for li in g]
        i, j = len(g) // 2, len(g[0]) // 2
        i, j = min(i, len(g) - 2), min(j, len(g[0]) - 2)
        nor = (g[i][j + 1] - g[i][j]).cross(g[i + 1][j] - g[i][j])
        sens = nor.dot(Vector(vers)) > 0
        for i in range(len(g) - 1):
            for j in range(len(g[0]) - 1):
                q = [v[i][j], v[i][j + 1], v[i + 1][j + 1], v[i + 1][j]]
                bm.faces.new(q if sens else q[::-1])

    def c(self, x, y, z, sx, sy, sz, deg=0):
        """Collision : centre x, y ; z = dessous."""
        self.k.col((x, y, z + sz / 2), (sx, sy, sz), math.radians(deg))


# Profil des tranches de lame : hauteur -> (s de l'arête extérieure, s de l'arête intérieure). Les deux arêtes avancent
# et reculent en opposition : la tranche se vrille et déborde de l'aplomb.
PROFIL = {1: [(0, 790, 780), (960, 640, 640), (HV, 640, 640)], -1: [(0, 790, 780), (960, 700, 700), (HV, 690, 690)]}


def arete(sg, h, v):
    """s de la tranche à la hauteur h ; v = 0 arête extérieure (d = -4), v = 1 arête intérieure (d = W)."""
    pr = PROFIL[sg]
    for (h0, o0, i0), (h1, o1, i1) in zip(pr, pr[1:]):
        if h <= h1:
            f = (h - h0) / (h1 - h0)
            return (o0 + (o1 - o0) * f) * (1 - v) + (i0 + (i1 - i0) * f) * v
    return pr[-1][1] * (1 - v) + pr[-1][2] * v

def pos(sg, s, d):
    return sg * (s * S30 - d * C30), A - (s * C30 + d * S30)


def cap(sg, fs, fd):
    """Rotation (degrés) d'une pièce dont l'avant regarde la direction locale (fs, fd) de l'aile."""
    return math.degrees(math.atan2(-(fs * C30 + fd * S30), sg * (fs * S30 - fd * C30))) + 90


def zn(k):
    return Z0 + F * k


LK = {sg: [min(arete(sg, F * k, 0), arete(sg, F * k, 1)) for k in range(N + 1)] for sg in (1, -1)}
QK = {sg: [int(S0) + 20 * int((LK[sg][k] - S0 - 2) / 20) for k in range(N)] for sg in (1, -1)}  # fin des dalles de série
X0 = L0 * S30 - W * C30
PROUE = 10.0          # avancée de la faille en son milieu


def faille(u, h=0.0):
    """Ligne de base du mur-rideau de la faille : u de -1 (aile Ouest) à 1 (aile Est)."""
    a, b = Vector(pos(1, arete(1, h, 1), W)), Vector(pos(-1, arete(-1, h, 1), W))
    m = (a + b) / 2 - Vector((0, PROUE))
    c = m.lerp(a if u > 0 else b, abs(u))
    return Vector((c.x, c.y, Z0 + h))

def wb(q, mat, sg, s0, s1, d0, d1, z0, z1, o):
    """Boîte alignée sur une aile, dans un kit dont l'origine est posée en o."""
    if s1 - s0 < 0.15:
        return
    x, y = pos(sg, (s0 + s1) / 2, (d0 + d1) / 2)
    q.b(mat, x - o[0], y - o[1], z0, s1 - s0, d1 - d0, z1 - z0, math.degrees(math.atan2(-C30, sg * S30)))


def wcol(sg, s0, s1, d0, d1, z0, z1):
    x, y = pos(sg, (s0 + s1) / 2, (d0 + d1) / 2)
    bat.col((x, y, (z0 + z1) / 2), (s1 - s0, d1 - d0, z1 - z0), math.atan2(-C30, sg * S30))


# =============================================================================
# STRUCTURE
# =============================================================================
def dalle(nom, long, sol, motif):
    q = Q(nom, "structure")
    m = long / 2
    q.b(sol, 0, 50, -2, long, 100, 2)
    q.b("Marbre", 0, 115, -2, long, 30, 2)
    q.b("Marbre", 0, 65, -3, long, 130, 0.95)
    for y in (98.6, 103, 126):
        q.b("Or", 0, y, 0, long, 0.8, 0.06)
    # plafond de l'étage inférieur : nervures et lignes de lumière
    for y in (4, 34, 66, 97):
        q.b("Marbre", 0, y, -5, long, 2.4, 2.1)
    if long == 40:
        q.b("Marbre", 0, 50, -5, 2.4, 91, 2.1)
        for y in (19, 50, 82):
            for x in (-10, 10):
                q.b("NeonOr", x, y, -3.4, 0.9, 20, 0.45)
    q.b("NeonOr", 0, 112, -3.4, long, 1.2, 0.45)
    if motif == "carre":
        for y in range(10, 98, 20):
            for x in range(int(-m) + 10, int(m), 20):
                q.e("Marbre", [(x - 6, y, 0), (x, y - 6, 0), (x + 6, y, 0), (x, y + 6, 0)], (0, 0, 0.06))
    elif motif == "lames":
        for i in range(8):
            q.b("Or", -m + 5 * i + 2.5 if long == 40 else -m + 2.5 * i + 1.25, 50, 0, 0.18, 94, 0.05)
    elif motif == "bande":
        for y in (8, 50, 92):
            q.b("Or", 0, y, 0, long, 1.2, 0.06)
        for y in (29, 71):
            q.e("Marbre", [(-m + 2, y, 0), (0, y - 12, 0), (m - 2, y, 0), (0, y + 12, 0)], (0, 0, 0.06))
    elif motif == "grille":
        for y in range(10, 98, 20):
            q.b("Or", 0, y, 0, long, 0.35, 0.05)
        q.b("Or", 0, 50, 0, 0.35, 92, 0.05)


SOLS = {"marbre": ("Lagune", "carre"), "bois": ("Bois", "lames"), "bleu": ("Bleu", "bande"),
        "rouge": ("Rouge", "bande"), "sombre": ("Sombre", "grille")}
for n_, (m_, mo_) in SOLS.items():
    dalle(f"dalle_{n_}", 40, m_, mo_)
dalle("dalle_bord", 20, "Marbre", "carre")


q = Q("facade_attique", "structure")          # frise vitrée sous le toit, au-dessus du dernier étage
q.b("Nacre", 0, 1.5, -4, 40, 4, 10)
q.b("Nacre", 0, 1.5, 34, 40, 4, 6.4)
q.b("VerreB", 0, 1.5, 6, 40, 0.5, 28)
for i in range(4):
    q.e("Nacre", [(-20 + 10 * i, 0, 6), (-17 + 10 * i, 0, 6), (-12 + 10 * i + 2, 0, 34), (-15 + 10 * i + 2, 0, 34)], (0, 2.8, 0))
q.b("NeonOr", 0, 6, 33, 38, 5, 1)


def facade(nom, genre):
    q = Q(nom, "structure")
    q.b("Nacre", 0, 1.5, -4, 40, 3, 9)
    q.b("Nacre", 0, -2, -4, 40, 4, 4.2)          # nez de dalle saillant
    q.b("Nacre", -20, -1.4, -4, 2.6, 3, 80)            # pilastre
    if genre == "pleine":
        q.b("Nacre", 0, 1.6, 5, 40, 2.6, 71)
        for x in (-13.5, 0, 13.5):
            q.b("Bleu", x, 3.1, 7, 11, 0.5, 66)
        c_ = [(-18.4, 0.4, 6), (0, 0.4, 6), (18.4, 0.4, 6), (18.4, 0.4, 41), (18.4, 0.4, 76), (0, 0.4, 76), (-18.4, 0.4, 76), (-18.4, 0.4, 41)]
        for i in range(8):       # relief plissé : étoile à huit pans, creux et arêtes alternés
            a, b = Vector(c_[i]), Vector(c_[(i + 1) % 8])
            som = Vector((0, -5.5, 41))
            m = (a + b) / 2 * 0.5 + som * 0.5 + Vector((0, 3.4, 0))
            for t in ((a, m, som), (m, b, som), (a, b, m)):
                q.e("Nacre", t, (0, 0.8, 0))
        return
    if genre == "porte":
        for x in (-14, 14):
            q.b("Nacre", x, 1.5, 5, 12, 3, 27)
        q.b("Nacre", 0, 1.5, 32, 40, 3, 5)
        for x in (-8.6, 8.6):
            q.b("Or", x, 1.5, 0, 1.2, 4.4, 32)
        q.b("Or", 0, 1.5, 32, 18.4, 4.4, 1.2)
        k = 37
    else:
        k = 5
    for x in (-19.4, 19.4):
        q.b("Nacre", x, 1.5, k, 1.2, 3, 76 - k)
    for x in (-10, 0, 10):
        q.b("Nacre", x, 1.5, k, 0.8, 2.2, 76 - k)
    for z in (28, 52):
        if z > k:
            q.b("Nacre", 0, 1.5, z, 40, 2, 0.8)
    q.b("VerreB" if genre == "bleue" else "Verre", 0, 1.5, k, 40, 0.5, 76 - k)
    q.b("NeonOr", 0, 9, 72, 38, 11, 1)                # rive de plafond éclairée, lisible de loin


facade("facade_baie", "baie")
facade("facade_bleue", "bleue")
facade("facade_pleine", "pleine")
facade("facade_porte", "porte")


def balcon(nom, long, porte=False):
    """Rive de galerie : garde-corps de verre, vagues dorées. Avant = atrium."""
    q = Q(nom, "structure")
    n = int(long * 0.8)
    xs = [-long / 2 + i * long / n for i in range(n + 1)]
    for mat, y, ep, bas, amp, ph in (("Or", -2.2, 0.9, -6.6, 2.4, 0), ("Bleu", -1.4, 1.2, -11, 2.8, 2.2)):
        pts = [(xs[0], y, -0.2)] + [(x, y, bas + amp * math.sin(math.tau * x / 20 + ph)) for x in xs] + [(xs[-1], y, -0.2)]
        q.e(mat, pts, (0, ep, 0))
    q.b("NeonT", 0, -2.3, -1, long, 0.4, 0.5)
    q.b("Or", 0, -0.6, -0.2, long, 2.6, 0.5)
    zones = [(-long / 2, -10), (10, long / 2)] if porte else [(-long / 2, long / 2)]
    for a, b in zones:
        q.b("Verre", (a + b) / 2, 0.6, 0.3, b - a, 0.3, 3.3)
        q.b("Or", (a + b) / 2, 0.6, 3.7, b - a, 0.8, 0.5)
        for x in ([a + 0.4, b - 0.4] if porte else [i * 10 + 5 - long / 2 for i in range(int(long / 10))]):
            q.b("Or", x, 0.6, 0.3, 0.6, 0.6, 3.5)


balcon("balcon_40", 40)
balcon("balcon_20", 20)
balcon("balcon_porte", 40, True)


def arcade(nom, long):
    """Entre galerie et salle : piles nacrées, arc tendu, frise dorée. Se pose à d = GAL."""
    q = Q(nom, "structure")
    m, e = long / 2, 2.6
    for x in (-m + e / 2, m - e / 2):
        q.b("Nacre", x, 0, 0, e, 4, 60)
        xi = x - math.copysign(0.2, x)
        q.b("Or", xi, 0, 0, e + 0.4, 4.6, 1.6)
        q.b("Or", xi, 0, 46, e + 0.4, 4.6, 0.8)
        for y in (-2.1, 2.1):
            q.b("Bleu", x, y, 3, e * 0.45, 0.3, 42)
    pts = [(-m, -1.4, 75), (-m, -1.4, 46)]
    r = m - e
    pts += [(-r * math.cos(u), -1.4, 46 + 21 * math.sin(u) ** 0.8) for u in (math.pi * i / 14 for i in range(1, 14))]
    # moitiés gauche et droite pour garder des polygones simples
    haut = len(pts) // 2 + 1
    q.e("Nacre", [(-m, -1.4, 75), (-m, -1.4, 46), (-r, -1.4, 46)] + pts[2:9] + [(0, -1.4, 75)], (0, 2.8, 0))
    q.e("Nacre", [(0, -1.4, 75)] + pts[8:] + [(r, -1.4, 46), (m, -1.4, 46), (m, -1.4, 75)], (0, 2.8, 0))
    arc = [(-r * math.cos(u), 0, 46 + 21 * math.sin(u) ** 0.8) for u in (math.pi * i / 14 for i in range(15))]
    for y in (-1.7, 1.7):
        q.p("Or", [(x, y, z - 0.2) for x, _, z in arc], 0.5, 4)
        q.b("Or", 0, y, 71, long, 0.5, 0.7)


arcade("arcade_40", 40)
arcade("arcade_20", 20)


def mur(nom, long, porte=False):
    q = Q(nom, "structure")
    m = long / 2
    if porte:
        for x in (-(m + 7) / 2, (m + 7) / 2):
            q.b("Nacre", x, 0, 0, m - 7, 2.4, 75)
        q.b("Nacre", 0, 0, 20, 14, 2.4, 55)
        for y in (-1.3, 1.3):
            for x in (-7.4, 7.4):
                q.b("Or", x, y, 0, 1, 0.6, 20.8)
            q.b("Or", 0, y, 20, 15.8, 0.6, 1)
            q.l("Or", [(0, -0.4), (2.4, -0.4), (2.4, 0.4), (0, 0.4)], 0, y, 25, 4)
        # vantail ouvert contre le mur, côté salle
        q.b("Bois", -8.6, 7.6, 0.2, 0.7, 11.5, 19)
        for x in (-8.98, -8.22):
            for z, h_ in ((1.4, 5), (7.6, 10.4)):
                q.b("Bleu", x, 7.6, z, 0.12, 9.4, h_)
                for zz in (z - 0.2, z + h_ - 0.1):
                    q.b("Or", x, 7.6, zz, 0.26, 10, 0.35)
                for yy in (2.8, 12.4):
                    q.b("Or", x, yy, z, 0.26, 0.35, h_)
            c_ = x + math.copysign(0.05, x + 8.6)
            q.e("Or", [(c_, 7.6, 9.2), (c_, 9.4, 12.8), (c_, 7.6, 16.4), (c_, 5.8, 12.8)], (math.copysign(0.12, x + 8.6), 0, 0))
            q.s("Or", c_ + math.copysign(0.4, x + 8.6), 12, 7, 0.45)
        zones = [(-(m + 9) / 2, m - 11)] + [((m + 9) / 2, m - 11)]
        q.c(-(m + 7) / 2, 0, 0, m - 7, 2.4, 75)
        q.c((m + 7) / 2, 0, 0, m - 7, 2.4, 75)
        q.c(0, 0, 20, 14, 2.4, 55)
    else:
        q.b("Nacre", 0, 0, 0, long, 2.4, 75)
        zones = [(-m / 2, m - 3), (m / 2, m - 3)]
        q.c(0, 0, 0, long, 2.4, 75)
    for y in (-1.25, 1.25):
        q.b("Or", 0, y, 0 if not porte else 71, long, 0.3, 1.2)
        q.b("Or", 0, y, 58, long, 0.4, 0.7)
        for x, w in zones:
            q.b("Bleu", x, y, 4, w, 0.35, 50)
            q.b("Or", x, y * 1.06, 4, w, 0.35, 0.5)
            q.b("Or", x, y * 1.06, 53.6, w, 0.35, 0.5)


mur("mur_40", 40)
mur("mur_20", 20)
mur("mur_porte_40", 40, True)

# cloison entre deux salles : 97 de profondeur, rose des vents en relief sur les deux faces
q = Q("cloison", "structure")
q.b("Nacre", 0, 0, 0, 97, 2, 75)
q.c(0, 0, 0, 97, 2, 75)
for y in (-1.05, 1.05):
    v = 0.35 if y > 0 else -0.35
    for x in (-37, 37):
        q.b("Bleu", x, y, 4, 18, 0.35, 64)
    q.b("Bleu", 0, y, 4, 46, 0.35, 64)
    for z in (2.4, 69):
        q.b("Or", 0, y, z, 97, 0.5, 0.9)
    for i in range(8):
        u = i * math.pi / 4
        r = 17 if i % 2 == 0 else 10
        c, s = math.cos(u), math.sin(u)
        q.e("Or", [(0, y + v * 0.5, 42), (-s * 2.4 + c * 4, y + v * 0.5, 42 + c * 2.4 + s * 4), (c * r, y + v * 0.5, 42 + s * r),
                   (s * 2.4 + c * 4, y + v * 0.5, 42 - c * 2.4 + s * 4)], (0, v, 0))
    q.p("Or", [(19 * math.cos(u), y + v * 0.6, 42 + 19 * math.sin(u)) for u in (math.tau * i / 28 for i in range(29))], 0.4, 4)

# noyau : dalle en cerf-volant percée par l'escalier, origine sur l'axe à t = 186
q = Q("noyau_dalle", "structure")


def yt(t):
    return 186.0 - t


q.e("Marbre", [(-107, 0, -3), (107, 0, -3), (112, yt(195), -3), (0, yt(260), -3), (-112, yt(195), -3)], (0, 0, 3))
for sg in (1, -1):
    q.e("Marbre", [(sg * 44, yt(80), -3), (sg * 46, yt(80), -3), (sg * 107, 0, -3), (sg * 44, 0, -3)], (0, 0, 3))
for r, ma in ((26, "Bleu"), (23.5, "Or"), (22.5, "Turquoise")):
    q.l(ma, [(r, 0), (r, 0.06 + (26 - r) * 0.02)], 0, yt(222), 0, 24)
for i in range(8):
    u = i * math.pi / 4
    r = 21 if i % 2 == 0 else 13
    c, s = math.cos(u), math.sin(u)
    y0 = yt(222)
    q.e("Or", [(0, y0, 0.14), (c * 5 - s * 3, y0 + s * 5 + c * 3, 0.14), (c * r, y0 + s * r, 0.14), (c * 5 + s * 3, y0 + s * 5 - c * 3, 0.14)], (0, 0, 0.1))
q.b("Or", 0, 0.6, 0, 12, 0.8, 4)   # garde-corps du jour central
q.l("NeonOr", [(9, 0), (9, 0.4)], 0, yt(222), -3.5, 16)

q = Q("noyau_murs", "structure")
for sg in (1, -1):
    q.b("Nacre", sg * 44, 48, -3, 2, 96, 80)
    for i in range(5):
        for e in (1, -1):
            q.b("Bleu", sg * 44 + e * 1.05, 10 + 19 * i, 5, 0.4, 14, 58)
            q.b("Or", sg * 44 + e * 1.15, 19.5 + 19 * i, 1, 0.5, 0.8, 70)
    q.b("Or", sg * 44, 0.2, -3, 2.8, 1.2, 80)
q.b("Nacre", 0, 95, -3, 90, 2, 80)
q = Q("volee", "structure")   # 36 de large, monte de 40 vers +Y sur 70
for i in range(40):
    q.b("Marbre", 0, 1.75 * i + 0.875, i - 0.6, 36, 1.85, 1.6)
    q.b("Bleu", 0, 1.75 * i + 0.95, i + 0.98, 18, 1.55, 0.08)
q.e("Nacre", [(-17, -0.5, -0.6), (-17, 1.5, -0.6), (-17, 70, 38.4), (-17, 70, 36.2), (-17, 2, -2.4), (-17, -0.5, -2.4)], (34, 0, 0))
for x in (-18, 18):
    q.e("Nacre", [(x - 0.5, 0, 0), (x - 0.5, 70, 40), (x - 0.5, 70, 43), (x - 0.5, 0, 3)], (1, 0, 0))
    q.t("Or", (x, 0, 4), (x, 70, 44), 0.6, n=6)
    for i in range(8):
        y = 1 + i * 9.7
        q.t("Or", (x, y, y * 4 / 7 + 2.5), (x, y, y * 4 / 7 + 4), 0.35, n=5)
q.k.col_rampe((0, -0.9, 0), (0, 69.1, 40), 36, 1.5)
for x in (-18, 18):
    q.k.col_rampe((x, 0, 4.6), (x, 70, 44.6), 1, 6)

q = Q("palier", "structure")   # origine à t = 116, z du palier ; s'étend vers +Y
q.b("Marbre", 0, 12.5, -3, 86, 25, 3)
q.b("Bleu", 0, 12, 0, 60, 14, 0.06)
q.b("Or", 0, 0.5, 0, 12, 0.8, 4)
for y in (5.5, 18.5):
    q.b("Or", 0, y, 0.02, 60, 0.6, 0.08)
q.b("NeonOr", 0, 12, -3.4, 60, 1.2, 0.5)
q.c(0, 12.5, -3, 86, 25, 3)
q.c(0, 0.5, 0, 12, 1.2, 5)

# étrave : habillage de la pointe du V sur toute la hauteur
q = Q("etrave", "structure")
for h in range(0, 1120, 80):
    s = 26
    H_ = 78.5 if h < 1040 else 41
    pts = [(0, 6), (s * S30 + 3, -s * C30 + 1.5), (s * S30 - 3, -s * C30 - 2), (-s * S30 + 3, -s * C30 - 2), (-s * S30 - 3, -s * C30 + 1.5)]
    q.e("Nacre", [(x, y, h - 4) for x, y in pts], (0, 0, H_))
    q.e("Nacre", [(x * 1.06, y * 1.06, h - 4 + H_) for x, y in pts], (0, 0, 1.5))


# --- facettes : verre simple, pans blancs, nervures -------------------------------
BLEUS = ("Verre", "VerreB", "Verre")


ORNE = {}            # poutres maîtresses blanches à orner (phase 2) : pièce -> [(a, b, rayon)]


def facettes(q, G, dehors, boucle=False, saut=(), grosse=2.4, fine=0.5, div=3, neon=0.0, phase=0, ep=0.8,
             bande=None, aretes=None, teintes=BLEUS, genre=None, creux=0.3):
    """Nappe pliée en triangles, une seule épaisseur. bande(i, j) = valeur constante le long d'un pli : nervure maîtresse toutes les 4.
    genre(i, j, t) : v verre, p pan blanc plissé, a pan blanc percé, r pan percé et vitré, o ouvert (poutres seules).
    aretes = {colonne: rayon} pour les grandes arêtes blanches."""
    faits, aretes = set(), aretes or {}

    def tube(mat, a, b, r, n):
        cle = (mat, *sorted((tuple(round(v, 1) for v in a), tuple(round(v, 1) for v in b))))
        if cle not in faits and (b - a).length > (4 if mat == "Blanc" else 0.5):
            faits.add(cle)
            if mat == "Nacre" and (b - a).length > 24:
                ORNE.setdefault(q.nom, []).append((q.m @ a, q.m @ b, r))
            q.t(mat, a, b, r, n=n)
    nc = len(G[0]) if boucle else len(G[0]) - 1
    for i in range(len(G) - 1):
        for j in range(nc):
            if (i, j) in saut:
                continue
            j1 = (j + 1) % len(G[0])
            a, b, c, d = G[i][j], G[i][j1], G[i + 1][j1], G[i + 1][j]
            ia, ib, ic, id_ = (i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)
            tris, idx = (((a, b, d), (b, c, d)), ((ia, ib, id_), (ib, ic, id_))) if (i + j + phase) % 2 else (((a, b, c), (a, c, d)), ((ia, ib, ic), (ia, ic, id_)))
            for t, tri in enumerate(tris):
                nor = (tri[1] - tri[0]).cross(tri[2] - tri[0])
                if nor.length < 1:
                    continue
                nor.normalize()
                cen = (tri[0] + tri[1] + tri[2]) / 3
                if nor.dot(Vector(dehors(cen))) < 0:
                    nor = -nor
                val = [bande(*z_) for z_ in idx[t]] if bande else None
                g = genre(i, j, t) if genre else "v"
                te = int((sum(val) / 3 + 24) // 2) if bande else 3 * i + 2 * j + 4 * t
                verre = teintes[te % len(teintes)]
                if g == "v":
                    q.e(verre, tri, nor * -ep)
                elif g == "p":              # pyramide basse : trois pans qui accrochent la lumière
                    som = cen + nor * min(9, (tri[1] - tri[0]).length * 0.07)
                    for x in range(3):
                        q.e("Nacre", (tri[x], tri[(x + 1) % 3], som), nor * -1.2)
                elif g in "ar":
                    inte = [p.lerp(cen, creux) + nor * 1.4 for p in tri]
                    for x in range(3):
                        y = (x + 1) % 3
                        n2 = (tri[y] - tri[x]).cross(inte[x] - tri[x]).normalized()
                        n2 = n2 if n2.dot(nor) > 0 else -n2
                        q.e("Nacre", (tri[x], tri[y], inte[y], inte[x]), n2 * -1.6)
                    if g == "r":
                        q.e(verre, [p - nor * 0.5 for p in inte], nor * -ep)
                for x, y in ((0, 1), (1, 2), (2, 0)):
                    pli = bande and val[x] == val[y] and val[x] % 4 == 0
                    cx, cy = idx[t][x][1], idx[t][y][1]
                    r_ = aretes.get(cx) if cx == cy else None
                    r_ = r_ or (grosse * 1.9 if pli else grosse)
                    tube("Nacre", tri[x], tri[y], r_, 8 if r_ > grosse else 6)
                    if neon and (pli or (not bande and (i + j + x) % 3 == 0)):
                        tube("NeonT", tri[x] + nor * r_, tri[y] + nor * r_, neon, 4)
                if g == "v":
                    for m in range(1, div):
                        f = m / div
                        for x in range(3):
                            p0, p1, p2 = tri[x], tri[(x + 1) % 3], tri[(x + 2) % 3]
                            tube("Blanc", p0.lerp(p1, f) + nor * 0.2, p0.lerp(p2, f) + nor * 0.2, fine, 4)


def ruban(q, gauche, centre, droite_, l0, l1, dehors, relief=3.0):
    """Grande arête blanche pliée, continue sur toute la hauteur ; largeur de l0 (bas) à l1 (haut) de chaque côté."""
    n = len(centre) - 1
    for cote in (gauche, droite_):
        if cote is None:
            continue
        for i in range(n):
            w0, w1 = l0 + (l1 - l0) * i / n, l0 + (l1 - l0) * (i + 1) / n
            c0, c1 = centre[i], centre[i + 1]
            a0, a1 = c0 + (cote[i] - c0).normalized() * w0, c1 + (cote[i + 1] - c1).normalized() * w1
            for tri in ((c0, a0, a1), (c0, a1, c1)):
                nor = (tri[1] - tri[0]).cross(tri[2] - tri[0])
                if nor.length < 0.5:
                    continue
                nor.normalize()
                if nor.dot(Vector(dehors(sum(tri, Vector()) / 3))) < 0:
                    nor = -nor
                q.e("Nacre", [p + nor * relief for p in tri], nor * -(relief + 1))
            q.t("Nacre", a0, a1, 1.6, n=6)
    for i in range(n):
        f = 1 + 0.4 * (l0 + (l1 - l0) * i / n) / 26
        q.t("Nacre", centre[i], centre[i + 1], relief * 1.15 * f, n=8)


LR = {1: (30, 13), -1: (15, 34)}        # largeur des rubans des lames, au sol et au toit : l'une s'affine, l'autre s'élargit


# --- lames : proue vitrée au bout de chaque aile, exosquelette blanc sur la grande façade ------------------
def P3(sg, s, d, h):
    return Vector((*pos(sg, s, d), Z0 + h))


def droite(p, q_, h, h1):
    f = min(1, max(0, h / h1))
    return tuple(a + (b - a) * f for a, b in zip(p, q_))


HP = {1: 960.0, -1: HV}                                  # hauteur de la proue : la lame Est s'interrompt à la terrasse
EP = {1: ((862, -10), (642, -6)), -1: ((836, -8), (968, -84))}       # arête extérieure : (s, d) au sol, au sommet
TP_ = {1: ((880, 180), (644, 134)), -1: ((826, 148), (930, 286))}     # arête intérieure


def coupe_proue(sg, h):
    """Section de la proue : façade, arête extérieure, pli, arête intérieure, faille."""
    e_, t_ = droite(*EP[sg], h, HP[sg]), droite(*TP_[sg], h, HP[sg])
    m = ((e_[0] + t_[0]) / 2 + 26 * (e_[0] - arete(sg, h, 0)) / 80, (e_[1] + t_[1]) / 2)
    return [(arete(sg, max(h, 0), 0), 0), e_, m, t_, (arete(sg, max(h, 0), 1), W)]


def proue(sg, nom):
    q = Q(nom, "enveloppe")
    o = Vector((*pos(sg, 780, 60), 0))
    hs = [-2, 160, 320, 480, 640, 800, 960] + ([HV] if sg < 0 else [])
    G = [[P3(sg, s, d, h) - o for s, d in coupe_proue(sg, h)] for h in hs]
    c0 = P3(sg, 640, 75, 0) - o
    ban = (lambda i, j: i - j) if sg > 0 else (lambda i, j: i + j)

    def genre(i, j, t):
        v = int(i + j if sg < 0 else i - j + 9) % 5
        return "p" if v == 2 and t == (i + j) % 2 and j < 3 else "r" if v == 0 and t != (i + j) % 2 and j == 0 else "v"
    facettes(q, G, lambda c: (c - c0) * Vector((1, 1, 0)), bande=ban, aretes={0: 2.2, 4: 4}, neon=0.9, grosse=1.7, fine=0.45, div=3,
             genre=genre, teintes=("Verre", "Verre", "VerreB"), creux=0.36)
    for j in (1, 3):
        ruban(q, *[[li[j + v] for li in G] for v in (-1, 0, 1)], *LR[sg], lambda c: (c - c0) * Vector((1, 1, 0)))
    for i in range(1, 13 if sg < 0 else 9):       # cristaux dorés suspendus dans le vide de la proue
        h = 80 * i + 20
        (s0_, d0_), (s1_, d1_), (s2_, d2_) = (arete(sg, h, 0), 0), coupe_proue(sg, h)[2], (arete(sg, h, 1), W)
        for v in (0.14, 0.38, 0.62, 0.86):
            for f in ((0.35, 0.72) if s1_ - s0_ > 90 else (0.5,)):
                a_ = s0_ + (s2_ - s0_) * v
                s_ = a_ + (s1_ - 26 - a_) * f
                d_ = d0_ + (d2_ - d0_) * v + (12 if v > 0.5 else -6) * f
                c_ = P3(sg, s_, d_, h + 18 * ((i + int(v * 8)) % 3)) - o
                q.l("NeonOr", [(0.2, -9), (4, 0), (0.2, 13)], c_.x, c_.y, c_.z, 6)
                q.t("Nacre", c_ + Vector((0, 0, 13)), c_ + Vector((0, 0, 56)), 0.35, n=4)
    if sg < 0:
        a, b = G[-1][3], G[-1][4]
        q.e("Nacre", [a, b, P3(sg, COLS[2] * arete(sg, HV, 1), W, HV) - o], (0, 0, 2))          # sous-face du porte-à-faux
        q.e("Nacre", [G[-1][0], G[-1][1], P3(sg, *rive(sg, HV)[2], HV) - o, P3(sg, rive(sg, HV)[2][0], 0, HV) - o], (0, 0, 2))
    else:
        r_ = rive(sg, HV)[2]
        q.e("Nacre", [P3(sg, *r_, HV) - o, P3(sg, 640, -4, HV) - o, P3(sg, 640, 0.5, HV) - o, P3(sg, r_[0], 0.5, HV) - o], (0, 0, 2))


COLS = (0, 0.22, 0.42)
FR = {1: (0.30, 0.66), -1: (0.66, 0.30)}     # position du mégapilier oblique, au sol et au sommet
PROF = {1: (-52, -104), -1: (-52, -84)}


def rive(sg, h):
    """Nœuds de l'exosquelette à la hauteur h : (s, d) de l'étrave au bout de l'aile. Le nœud 0 est sur l'axe, en y = A + 22."""
    f = droite(FR[sg], (FR[sg][1], FR[sg][0]), h, HV) if False else (FR[sg][0] + (FR[sg][1] - FR[sg][0]) * max(0, h) / HV,)
    so = arete(sg, max(0, h), 0)
    dr = PROF[sg][0] + (PROF[sg][1] - PROF[sg][0]) * max(0, h) / HV
    r_ = (f[0] * so, dr)
    d0 = (-22 * C30, -22 * S30)
    return [d0, ((d0[0] + r_[0]) / 2, (d0[1] + r_[1]) / 2 - 6), r_, ((r_[0] + so) / 2, (dr - 9) / 2 - 6), (so, -9)]


def exo(sg, nom):
    """Exosquelette ouvert, sans vitre : mégapilier oblique, poutres, pans percés, arbres porteurs au pied."""
    q = Q(nom, "enveloppe")
    o = Vector((*pos(sg, 400, 0), 0))
    hs = [160, 320, 480, 640, 800, 960, HV]
    G = [[P3(sg, s, d, h) - o for s, d in rive(sg, h)] for h in hs]
    for li, h in zip(G, hs):
        li[0] = Vector((0, A + 22, Z0 + h)) - o
    dehors = Vector((sg * C30, S30, 0))

    def genre(i, j, t):
        v = int(((i - j) if sg > 0 else (i + j)) + 12) % 4
        return "a" if v == 0 and t == (i + j) % 2 else "o"
    ban = (lambda i, j: i - j) if sg > 0 else (lambda i, j: i + j)
    facettes(q, G, lambda c: dehors, bande=ban, aretes={0: 5, 4: 5}, grosse=2.4, neon=0.9, genre=genre, saut={(4, 0)}, creux=0.4)
    ruban(q, *[[li[2 + v] for li in G] for v in (-1, 0, 1)], *((24, 15) if sg > 0 else (14, 24)), lambda c: dehors)
    ruban(q, None, [li[0] for li in G], [li[1] for li in G], 26, 18, lambda c: dehors)
    for li, h in zip(G, hs):                             # tirants vers les planchers
        for j in (1, 2, 3):
            s = rive(sg, h)[j][0]
            q.t("Nacre", li[j], P3(sg, s, -0.5, h) - o, 2, n=6)
    pied = [P3(sg, s, d * 0.8, -2) - o for s, d in rive(sg, 0)]
    pied[0] = Vector((0, A + 22, Z0 - 2)) - o
    for j in range(5):                                   # arbres porteurs
        if j in (0, 4):
            q.t("Nacre", pied[j], G[0][j], 9 if j == 0 else 5, n=8)
            continue
        fut = pied[j].lerp(G[0][j], 0.34)
        q.p("Nacre", [pied[j], pied[j].lerp(fut, 0.15), fut], [10, 7, 5.6], 8)
        for cible, r_ in ((G[0][j], 4), ((G[0][j] + G[0][j - 1]) / 2, 3.2), ((G[0][j] + G[0][j + 1]) / 2, 3.2)):
            m = fut.lerp(cible, 0.5) + (Vector((0, 0, 16)) if cible is not G[0][j] else Vector((0, 0, 0)))
            q.p("Nacre", [fut, m, cible], [5, r_ + 0.5, r_ * 0.8], 8)
        for f in (0.25, 0.75):
            for v in (-1, 1):
                a = (G[0][j] + G[0][j + v]) / 2
                q.t("Nacre", fut.lerp(a, 0.5) + Vector((0, 0, 16)), G[0][j].lerp(G[0][j + v], f), 1.6, n=6)


for sg_, n_ in ((1, "est"), (-1, "ouest")):
    proue(sg_, f"proue_{n_}")
    exo(sg_, f"exostructure_{n_}")

# --- pointes : deux prismes de hauteurs et d'inclinaisons opposées, planchers blancs éclairés à l'intérieur --------
POINTE = {1: (770, -60, 17, 9, 42, 1640, 34), -1: (392, 52, 20, 12, -46, 1372, 30)}      # centre (s, d), demi-axes, torsion, hauteur, pente


def pointe_base(sg):
    r_ = rive(sg, HV)[2]
    e_, t_ = ((640, -4), (640, W)) if sg > 0 else ((740, EP[sg][1][1]), (740, 240))      # à l'Ouest, retrait : terrasse plantée
    return [P3(sg, *r_, HV), P3(sg, *e_, HV), P3(sg, *t_, HV), P3(sg, COLS[2] * arete(sg, HV, 1), W, HV)]


def pointe_haut(sg):
    cs, cd, a, b, tw, h, pente = POINTE[sg]
    c, t = math.cos(math.radians(tw)), math.sin(math.radians(tw))
    return [P3(sg, cs + x * c - y * t, cd + x * t + y * c, h + pente * x / a) for x, y in ((-a, -b), (a, -b), (a, b), (-a, b))]


def coin(sg, f, j):
    return pointe_base(sg)[j].lerp(pointe_haut(sg)[j], f)


def pointe(sg, nom):
    q = Q(nom, "enveloppe")
    o = Vector((*pos(sg, 500, 40), 0))
    nr = 5 if sg > 0 else 3
    G = []
    for i in range(nr + 1):
        li = []
        for j in range(4):
            a, b = coin(sg, i / nr, j), coin(sg, i / nr, (j + 1) % 4)
            li += [a - o, a.lerp(b, 1 / 3) - o, a.lerp(b, 2 / 3) - o]
        G.append(li)
    cen = [sum(li, Vector()) / 12 for li in G]

    def deh(c):
        i = min(range(nr + 1), key=lambda i: abs(cen[i].z - c.z))
        return (c - cen[i]) * Vector((1, 1, 0))
    ban = (lambda i, j: i - j) if sg > 0 else (lambda i, j: i + j)
    facettes(q, G, deh, boucle=True, bande=ban, neon=0.9, grosse=1.7, fine=0.4, div=2, creux=0.34,
             genre=lambda i, j, t: "p" if ((i - j) if sg > 0 else (i + j)) % 6 in (0, 1) else "v", teintes=("Verre", "Verre", "VerreB"))
    for j, l0 in ((0, 15 if sg > 0 else 24), (3, LR[sg][1]), (6, LR[sg][1]), (9, 10)):
        ruban(q, *[[li[(j + v) % 12] for li in G] for v in (-1, 0, 1)], l0, 4, deh)
    facettes(q, [G[-1], [coin(sg, 1.0, 1) - o + Vector((0, 0, 78 if sg > 0 else 46))] * 12], lambda c: (0, 0, 1), boucle=True, grosse=1.5, genre=lambda i, j, t: "p")
    n = int((POINTE[sg][5] - HV) // 62)                  # niveaux intérieurs, visibles à travers le verre
    for k in range(n):
        f = (k * 62 + 4) / (POINTE[sg][5] - HV)
        li = [coin(sg, f, j) - o for j in range(4)]
        c = sum(li, Vector()) / 4
        z = Z0 + HV + 4 + 62 * k
        pts = [c.lerp(p, 0.93) * Vector((1, 1, 0)) + Vector((0, 0, z)) for p in li]
        q.e("Nacre", pts, (0, 0, 4))
        q.p("NeonOr", [c.lerp(p, 0.8) * Vector((1, 1, 0)) + Vector((0, 0, z - 0.8)) for p in li + li[:1]], 1.5, 4)
        q.t("Nacre", c * Vector((1, 1, 0)) + Vector((0, 0, z)), c * Vector((1, 1, 0)) + Vector((0, 0, z + 62)), max(2, 9 * (1 - f)), n=8) if k < n - 1 else None


q = Q("terrasse_haute", "enveloppe")          # toit-jardin de la lame Ouest, devant la pointe
OT = Vector((*pos(-1, 840, 80), Z0 + HV + 2.3))
hp = [P3(-1, s, d, HV + 2.3) - OT for s, d in ((738, -84), EP[-1][1], coupe_proue(-1, HV)[2], TP_[-1][1], (738, 239.5))]
q.e("Nacre", hp, (0, 0, 4))
cp = sum(hp, Vector()) / 5
for a, b in zip(hp[:-1], hp[1:]):
    a, b = a.lerp(cp, 0.05), b.lerp(cp, 0.05)
    q.t("Nacre", a + Vector((0, 0, 9)), b + Vector((0, 0, 9)), 1, n=6)
    for i in range(9):
        q.t("Nacre", a.lerp(b, i / 8) + Vector((0, 0, 3)), a.lerp(b, i / 8) + Vector((0, 0, 9)), 0.6, n=5)
    a, b = a.lerp(cp, 0.1), b.lerp(cp, 0.1)
    dg = math.degrees(math.atan2(b.y - a.y, b.x - a.x))
    m = (a + b) / 2
    q.b("Nacre", m.x, m.y, 4, (b - a).length * 0.86, 12, 3, dg)
    q.b("Haie", m.x, m.y, 7, (b - a).length * 0.84, 10.5, 4, dg)
q.p("NeonOr", [p.lerp(cp, 0.03) + Vector((0, 0, 4.3)) for p in hp], 0.8, 4)


pointe(1, "pointe_est")
pointe(-1, "pointe_ouest")


# --- bouts d'aile : planchers, garde-corps sur la proue, vitrage simple au-dessus de la terrasse -------------------
def oaile(sg):
    return pos(sg, 480, 0)


MURS_PLEINS = {(k, sg) for k in (7, 8, 9) for sg in (1, -1)} | {(10, 1), (11, 1)}


def bout_aile(sg, nom):
    q = Q(nom, "enveloppe")
    o = oaile(sg)

    def P(s, d, h):
        x, y = pos(sg, s, d)
        return (x - o[0], y - o[1], Z0 + h)

    def V(h, v, s=0.0, bas=0.0):
        return P(arete(sg, h, v) + s, (W if h else W) * v, h + bas)
    ex = Vector((sg * S30, -C30, 0))
    inn = Vector((-sg * C30, -S30, 0))
    for k in range(14):
        h0, h1 = F * k, min(F * (k + 1), HV)
        so0, so1 = arete(sg, h0, 0), arete(sg, h1, 0)
        if True:         # écoinçon dans le plan de la façade
            m = 25 + 40 * int((min(so0, so1) - 25) / 40)
            q.e("Verre", [P(m, 1.2, h0), P(so0, 1.2, h0), P(so1, 1.2, h1), P(m, 1.2, h1)], inn * 0.5)
            wb(q, "Nacre", sg, m, so0, 0, 3, Z0 + h0 - 4, Z0 + h0 + 5, o)
            s = m + 0.6
            while s < min(so0, so1) - 2:
                wb(q, "Nacre", sg, s - 0.5, s + 0.5, 0.4, 2.8, Z0 + h0 + 5, Z0 + h1 - 4, o)
                s += 10
            wb(q, "NeonOr", sg, m, so1 - 2, 4, 6, Z0 + h1 - 8, Z0 + h1 - 7, o)
        if k < 13 and h0 < HP[sg]:            # garde-corps ouvert sur la proue vitrée
            for j in range(17):
                q.t("Nacre", V(h0, j / 16, -1), V(h0, j / 16, -1, 4), 0.35, n=5)
            q.t("Nacre", V(h0, 0, -1, 4), V(h0, 1, -1, 4), 0.6, n=6)
            sf = min(so0, arete(sg, h0, 1), so1, arete(sg, h1, 1))
            for a in (10, 34, 58):
                wb(q, "NeonOr", sg, sf - a - 9, sf - a, 8, W - 8, Z0 + h1 - 9 + (k == 12) * 30, Z0 + h1 - 8 + (k == 12) * 30, o)
            q.t("NeonOr", V(h0, 0, 0.4, -5), V(h0, 1, 0.4, -5), 0.9, n=5)
            continue
        porte = sg > 0 and k == 12
        if h0 >= HP[sg]:
            for v0, v1, b0, b1 in ((0, 0.3, 0, 1), (0.7, 1, 0, 1), (0.3, 0.7, 0.5, 1)) if porte else ((0, 1, 0, 1),):
                a, b = h0 + (h1 - h0) * b0, h0 + (h1 - h0) * b1
                q.e("Verre", [V(a, v0), V(a, v1), V(b, v1), V(b, v0)], ex * -0.6)
            for j in range(11):
                if porte and j in (4, 5, 6):
                    q.t("Nacre", V(h0 + 40, j / 10), V(h1, j / 10), 0.7, n=5)
                else:
                    q.t("Nacre", V(h0, j / 10), V(h1, j / 10), 3 if j in (0, 10) else 0.8, n=6)
            for b in (0, 1):
                if not (porte and b == 0):
                    q.t("Nacre", V(h0 + (h1 - h0) * b, 0), V(h0 + (h1 - h0) * b, 1), 2.4, n=6)
    if sg > 0:             # cadre de la porte de la terrasse
        for d in (37.6, 92):
            q.t("Nacre", P(640, d, 960), P(640, d, 1000), 1.8, n=6)
        q.t("Nacre", P(640, 36, 1000), P(640, 94, 1000), 1.8, n=6)
    for k in range(N):
        s0, l0 = QK[sg][k], LK[sg][k]
        O_, I_ = arete(sg, F * k, 0), arete(sg, F * k, 1)
        a, b, c, d = P(s0, 0.5, F * k - 3), P(O_, 0.5, F * k - 3), P(I_, W, F * k - 3), P(s0, W, F * k - 3)
        q.e("Marbre", [a, b, c, d], (0, 0, 3))
        q.t("Nacre", P(O_, 0, F * k - 1.6), P(I_, W, F * k - 1.6), 2.8, n=6)
        for dd in (98.6, 103, 126):
            wb(q, "Or", sg, s0, O_ + (I_ - O_) * (dd + 4) / 134 - 1.5, dd - 0.4, dd + 0.4, zn(k), zn(k) + 0.06, o)
        if k:
            wb(q, "Or", sg, s0, I_ - 1, W - 0.9, W - 0.1, zn(k) + 3.7, zn(k) + 4.2, o)
            wb(q, "Verre", sg, s0, I_ - 1, W - 0.75, W - 0.45, zn(k), zn(k) + 3.7, o)
            wb(q, "Nacre", sg, s0, I_ - 1, W - 0.1, W + 1.1, zn(k) - 8, zn(k) - 0.2, o)
            wb(q, "Or", sg, s0, I_ - 1, W + 1.1, W + 2, zn(k) - 5, zn(k) - 0.2, o)
        if (k, sg) in MURS_PLEINS:       # fin du mur de galerie jusqu'à la tranche
            e_ = min(arete(sg, F * k + t, (GAL + 4) / 134) - 1 for t in (0, 20, 40, 60, 75))
            wb(q, "Nacre", sg, s0, e_, GAL - 1.2, GAL + 1.2, zn(k), zn(k) + 75, o)
            wb(q, "Or", sg, s0, e_, GAL - 1.4, GAL + 1.4, zn(k), zn(k) + 1.2, o)
            wb(q, "Bleu", sg, s0 + 1, e_ - 1, GAL - 1.5, GAL + 1.5, zn(k) + 4, zn(k) + 54, o)


bout_aile(1, "bout_aile_est")
bout_aile(-1, "bout_aile_ouest")

# --- loggias plantées, posées en diagonale sur la façade --------------------------------------------------------------
q = Q("loggia", "enveloppe")
q.b("Nacre", 0, -8, -4, 40, 16, 4)
q.b("Nacre", 0, -15.4, 0, 40, 1.2, 1)
q.b("Nacre", 0, -15.4, 4, 40, 1.6, 0.8)
for i in range(11):
    q.b("Nacre", -18 + 3.6 * i, -15.4, 1, 0.6, 0.6, 3)
q.b("Nacre", 0, -3.2, 0, 36, 4.4, 2.4)
r_ = random.Random("loggia")
for i in range(9):
    x = -16 + 4 * i
    q.s("Haie", x, -3.2, 3.6, 2.6 + r_.random() * 1.2, 2.2, 2.2 + r_.random() * 1.6)
    if i % 2:
        q.s("Feuille", x + 1, -13.2, 0.6, 2.2, 1.3, 1.2)
for x in (-20, 20):
    q.e("Nacre", [(x - 0.8, 0, -4), (x - 0.8, -16, -4), (x - 0.8, 0, -18)], (1.6, 0, 0))

# --- faille : grande verrière plissée, en retrait entre les deux lames ---------------------------------
OV = -170.0
HF = [100 + (HV - 100) * i / 12 for i in range(13)]
NU = 8
G = []
for i, h in enumerate(HF):
    li = []
    for j in range(NU + 1):
        p = faille(2 * j / NU - 1, h)
        if 0 < j < NU and 0 < i < 12:
            p = p + Vector((0, 30 if (i + j) % 2 else -34, 0))
        li.append(p)
    G.append(li)


def genre_faille(i0):
    def g(i, j, t):
        v = i + i0 + abs(j + 0.5 - 4) - 0.5              # chevrons
        return "r" if int(v) % 6 == 3 and t == (1 if j < 4 else 0) else "v"
    return g


for nom, tr_, i0 in (("faille", G[6:], 6), ("faille_bas", G[:7], 0)):
    q = Q(nom, "enveloppe")
    q.tr(0, -OV, 0)
    facettes(q, tr_, lambda c: (0, -1, 0), grosse=1.8, fine=0.45, div=2, neon=0.9, ep=0.7, bande=lambda i, j, i0=i0: i + i0 + abs(j - 4), aretes={4: 3},
             teintes=("Verre", "Verre", "Verre", "VerreB", "Verre", "VerreF"), genre=genre_faille(i0))
for sg in (1, -1):         # soubassement vitré de part et d'autre du portail
    us = [sg * (44 / X0 + (1 - 44 / X0) * i / 3) for i in range(4)]
    facettes(q, [[faille(u, h) for u in us] for h in (0, 100)], lambda c: (0, -1, 0), grosse=2, fine=0.45, div=4, teintes=("Verre",), ep=0.7)

# --- verrière de l'atrium, au pied des deux pointes ------------------------------------
q = Q("verriere", "enveloppe")
q.tr(0, -OV, 0)
S1, S2 = COLS[2] * arete(1, HV, 0), COLS[2] * arete(-1, HV, 0)
R1, R2 = Vector((0, A - 150, Z0 + 1150)), Vector((0, A - 470, Z0 + 1240))
KE, KO = P3(1, S1, W, HV), P3(-1, S2, W, HV)
D_ = Vector((0, A + 22, Z0 + HV))
RE, RO = P3(1, *rive(1, HV)[2], HV), P3(-1, *rive(-1, HV)[2], HV)
contour = [G[12][j] for j in range(NU, -1, -1)] + [P3(-1, S2 + (arete(-1, HV, 1) - S2) * f, W, HV) for f in (0.5, 0)]
contour2 = [KO, RO, RO.lerp(D_, 0.5), D_, D_.lerp(RE, 0.5), RE, KE]
contour3 = [P3(1, S1 + (arete(1, HV, 1) - S1) * f, W, HV) for f in (0, 0.5, 1)]
for li, som in ((contour, R2), (contour2, R1), (contour3, R2)):
    facettes(q, [li, [som] * len(li)], lambda c: (0, 0, 1), grosse=2, fine=0.45, div=4, ep=0.7, teintes=("Verre",))
for a in (KO, KE):
    facettes(q, [[a, R1], [R2, R2]], lambda c: (0, 0, 1), grosse=2, fine=0.45, div=4, ep=0.7, teintes=("Verre",))

# --- anneau céleste porté par les deux pointes ------------------------------------------
CA = Vector((22, 128, Z0 + 1446))
q = Q("anneau_celeste", "enveloppe")
RA = 132.0
incl = Matrix.Rotation(math.radians(-14), 3, "Z") @ Matrix.Rotation(math.radians(12), 3, "Y")


def ra(u, r_, y=0.0):
    return incl @ Vector((r_ * math.cos(u), y, r_ * math.sin(u)))


tours_ = [math.tau * i / 48 for i in range(49)]
q.p("Nacre", [ra(u, RA) for u in tours_], 10, 6)
for r_, y, e_, ma in ((RA - 11.5, 0, 1.4, "NeonT"), (RA + 10.6, 0, 0.9, "NeonT")):
    q.p(ma, [ra(u, r_, y) for u in tours_], e_, 5)
tilt = Matrix.Rotation(math.radians(62), 3, "Z") @ Matrix.Rotation(math.radians(24), 3, "X")
q.p("Nacre", [tilt @ Vector(((RA - 26) * math.cos(u), 0, (RA - 26) * math.sin(u))) for u in tours_], 4.5, 6)       # second cercle, croisé
q.p("NeonOr", [tilt @ Vector(((RA - 31.2) * math.cos(u), 0, (RA - 31.2) * math.sin(u))) for u in tours_], 0.9, 4)
for (r0, z0), (r1, z1) in (((0.3, -84), (34, 4)), ((34, 4), (0.3, 104))):      # grand cristal suspendu
    for i in range(6):
        u, w = math.tau * i / 6, math.tau * (i + 1) / 6
        f_ = [Vector((r_ * math.cos(v), r_ * math.sin(v), z)) for r_, v, z in ((r0, u, z0), (r0, w, z0), (r1, w, z1), (r1, u, z1))]
        q.e(("Verre", "VerreB", "VerreF")[i % 3], f_, Vector((math.cos((u + w) / 2), math.sin((u + w) / 2), 0)) * -1.0)
        q.t("Nacre", f_[0], f_[3], 1.2, n=5)
q.p("Nacre", [(34 * math.cos(u), 34 * math.sin(u), 4) for u in (math.tau * i / 6 for i in range(7))], 1.4, 5)
q.l("NeonT", [(0.3, -46), (12, 0), (0.3, 56)], n=6)
for u, z in ((90, 102), (270, -82)):          # suspentes du cristal
    q.t("Nacre", ra(math.radians(u), RA - 8), (0, 0, z), 1.6, n=6)


def bras_anneau(cible, u, r0=10.0, r1=6.0):
    """Bras blanc, d'une arête de lame à l'anneau (angle u)."""
    a, b = ra(u, RA + 2), Vector(cible) - CA
    m = (a + b) / 2 + Vector((0, 0, -14))
    q.p("Nacre", [b, m, a], [r0, r0 * 0.8, r1], 8)
    q.p("NeonT", [b + Vector((0, -r0, 0)), m + Vector((0, -r0 * 0.85, 0)), a + Vector((0, -r1 - 0.6, 0))], 0.8, 4)


bras_anneau(coin(1, 0.45, 3), math.radians(-22))
bras_anneau(coin(1, 0.66, 3), math.radians(24))
bras_anneau(coin(-1, 0.72, 2), math.radians(206))
bras_anneau(coin(-1, 0.97, 2), math.radians(176))
for u in (-62, -118):         # berceau, depuis le faîte de la verrière
    bras_anneau(R2 + Vector((0, 60, 2)), math.radians(u), 7, 6)

# --- portail : 56 x 64 d'ouverture ----------------------------------------------
YP = faille(0).y
q = Q("portail", "structure")
for x in (-38, 38):
    q.b("Nacre", x, 0, -2, 20, 26, 104)
    q.b("VerreB", x, -13.1, 6, 11, 0.6, 84)
    q.b("Or", x, -13.4, 4, 13, 0.7, 1.2)
    q.b("Or", x, -13.4, 90, 13, 0.7, 1.2)
    q.b("NeonT", x, -13.5, 12, 0.8, 0.5, 72)
    q.b("Or", x - math.copysign(9.6, x), 0, 0, 1.4, 27, 64)
for n_ in range(3):         # portail monumental : trois lancettes blanches emboîtées, sur quatre étages
    y, b_, e_, h_ = -16 - 20 * n_, 58 + 17 * n_, 15 + 2 * n_, 215 + 62 * n_
    for sx in (-1, 1):
        g_ = [(sx * b_, -2), (sx * (b_ + e_), -2), (sx * (b_ + e_ * 0.6), h_ * 0.42), (0, h_), (0, h_ - 34), (sx * (b_ - 5), h_ * 0.4)]
        q.e("Nacre", [(x, y, z) for x, z in (g_[0], g_[1], g_[2], g_[5])], (0, -9, 0))
        q.e("Nacre", [(x, y, z) for x, z in (g_[5], g_[2], g_[3], g_[4])], (0, -9, 0))
        q.p("NeonT", [(x, y - 9.4, z) for x, z in (g_[0], g_[5], g_[4])], 0.7, 4)
        q.e("Nacre", [(sx * (b_ + e_ + 1), y + 1, -2), (sx * (b_ - 1), y + 1, -2), (sx * (b_ - 1), y - 10, -2), (sx * (b_ + e_ + 1), y - 10, -2)], (0, 0, 7))
        q.c(sx * (b_ + e_ / 2), y - 4.5, -2, e_ + 2, 11, 80)
for (r0, z0), (r1, z1) in (((0.2, 118), (9, 142)), ((9, 142), (0.2, 172))):          # cristal suspendu au portail
    for i in range(6):
        u, w = math.tau * i / 6, math.tau * (i + 1) / 6
        f_ = [Vector((r * math.cos(v), -40 + r * math.sin(v), z)) for r, v, z in ((r0, u, z0), (r0, w, z0), (r1, w, z1), (r1, u, z1))]
        q.e(("Verre", "VerreB", "VerreF")[i % 3], f_, Vector((math.cos((u + w) / 2), math.sin((u + w) / 2), 0)) * -0.5)
        q.t("Nacre", f_[0], f_[3], 0.5, n=5)
q.l("NeonT", [(0.2, 126), (4, 142), (0.2, 160)], 0, -40, 0, 6)
q.t("Nacre", (0, -40, 172), (0, -40, 246), 0.6, n=5)
q.b("Nacre", 0, 0, 64, 58, 26, 38)
q.b("Or", 0, 0, 63, 56, 27, 1.4)
for r, y, m_ in ((15, -13.2, "Bleu"), (15.8, -13.05, "Or")):
    q.e(m_, [(r * math.cos(math.tau * i / 24), y, 84 + r * math.sin(math.tau * i / 24)) for i in range(24)], (0, -0.6 if m_ == "Bleu" else -0.4, 0))
for sx, inc, h_, ma in ((1, 0.3, 25, "Turquoise"), (-1, -0.24, 20, "Marbre")):       # emblème : deux lames croisées
    c_, s_ = math.cos(math.pi / 2 - inc), math.sin(math.pi / 2 - inc)
    bx = -sx * 2.6
    pts = [(bx - c_ * 3, 73 - s_ * 1), (bx + c_ * h_ * 0.55 + s_ * 2.6, 73 + s_ * h_ * 0.55 - c_ * 2.6), (bx + c_ * h_, 73 + s_ * h_), (bx + c_ * h_ * 0.55 - s_ * 2.6, 73 + s_ * h_ * 0.55 + c_ * 2.6)]
    q.e(ma, [(x, -13.8, z) for x, z in pts], (0, -0.8 if sx > 0 else -1.4, 0))
# auvent à facettes, porté par deux béquilles
G = [[Vector((x, -13, 74 + (6 if i % 2 else 0))) for i, x in enumerate((-44, -22, 0, 22, 44))],
     [Vector((x, y, z)) for x, y, z in ((-50, -42, 80), (-24, -50, 90), (0, -56, 78), (24, -50, 90), (50, -42, 80))],
     [Vector((x, y, z)) for x, y, z in ((-34, -62, 90), (-14, -74, 88), (0, -92, 100), (14, -74, 88), (34, -62, 90))]]
facettes(q, G, lambda c: (0, 0, 1), grosse=1.1, fine=0.25, div=3, neon=0.35, ep=0.6)
for x in (-36, 36):
    q.p("Nacre", [(x * 0.75, -64, 88), (x * 1.05, -52, 44), (x * 1.1, -56, -2)], [1.4, 2.4, 1.6], 8)
    q.p("Nacre", [(x * 0.6, -66, 90), (x, -13, 101)], 0.8, 6)
for x in (-27, 27):       # vantaux ouverts
    q.b("Verre", x, 21, 1, 1, 26, 56)
    q.b("Or", x, 21, 0.4, 1.6, 27, 1.4)
    q.b("Or", x, 21, 57, 1.6, 27, 1.4)
    q.b("Or", x, 9.4, 20, 2.4, 1.2, 14)
q.e("Marbre", [(-44, -13, -2), (44, -13, -2), (52, -40, -2), (-52, -40, -2)], (0, 0, 1.99))
q.b("Rouge", 0, -13, 0.02, 24, 52, 0.08)
q.k.lumiere((0, -30, 56), portee=60, intensite=2)
for x in (-38, 38):
    q.c(x, 0, -2, 20, 26, 104)
    q.c(x * 1.1, -56, -2, 5, 5, 60)
q.c(0, 0, 64, 58, 26, 38)
for x in (-27, 27):
    q.c(x, 21, 0, 1.4, 27, 58)
q.c(0, -14, -3, 100, 52, 3)
q.k.col_rampe((0, -54, -2), (0, -40, 0), 100, 1)
for i in range(3):
    q.b("Marbre", 0, -40 - 4.6 * i - 2.3, -2, 104, 4.6, 1.5 - 0.5 * i)


# --- plateforme d'envol -------------------------------------------------------------
def rondelle(cx, cy, z, r, ep, n=24, col=bat.col):
    """Plancher circulaire : n/2 boîtes tournées dont l'union est le polygone à n côtés d'apothème r."""
    for i in range(n // 2):
        col((cx, cy, z - ep / 2), (2 * r, 2 * r * math.tan(math.pi / n), ep), math.tau * i / n)


q = Q("plateforme", "structure")   # origine au centre, avant = vers l'aile (-Y)
R = PR / math.cos(math.pi / 24)
ECLAT = [(-40, -104), (40, -104), (108, -60), (96, 30), (30, 190), (-70, 110), (-112, 10), (-100, -70)]
q.e("Nacre", [(x, y, -5) for x, y in ECLAT], (0, 0, 4.95))
q.e("Sombre", [(x * 0.95, y * 0.95, -0.2) for x, y in ECLAT], (0, 0, 0.2))
for k_ in (0.9, 0.93):
    q.p("NeonT" if k_ < 0.92 else "Or", [(x * k_, y * k_, 0) for x, y in ECLAT + ECLAT[:1]], 0.35, 4)
facettes(q, [[Vector((x, y, -5)) for x, y in ECLAT], [Vector((x * 0.62 + (8 if i % 2 else -6), y * 0.62 - 8, -48 - 16 * (i % 2))) for i, (x, y) in enumerate(ECLAT)], [Vector((0, -10, -150))] * 8],
         lambda c: (c.x, c.y, -40), boucle=True, grosse=1.8, neon=0.6, genre=lambda i, j, t: "p")
for r0, r1, ma in ((78, 75, "NeonT"), (52, 50, "Or"), (30, 28.6, "Or")):
    for i in range(24):
        a, b = math.tau * i / 24, math.tau * (i + 1) / 24
        q.e(ma, [(r * math.cos(u), r * math.sin(u), 0) for r, u in ((r0, a), (r0, b), (r1, b), (r1, a))], (0, 0, 0.1))
for i in range(16):
    u = i * math.pi / 8
    r = 48 if i % 4 == 0 else 38 if i % 2 == 0 else 26
    c, s = math.cos(u), math.sin(u)
    q.e("Or" if i % 2 == 0 else "Azur", [(c * 4, s * 4, 0), (c * 10 - s * 5, s * 10 + c * 5, 0), (c * r, s * r, 0), (c * 10 + s * 5, s * 10 - c * 5, 0)],
        (0, 0, 0.14 if i % 2 == 0 else 0.1))
for (x0, y0), (x1, y1) in zip(ECLAT[1:], ECLAT[2:] + ECLAT[:1]):      # garde-corps, ouvert côté tour
    x0, y0, x1, y1 = (0.985 * v for v in (x0, y0, x1, y1))
    w, dg = math.hypot(x1 - x0, y1 - y0), math.degrees(math.atan2(y1 - y0, x1 - x0))
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    q.b("Verre", cx, cy, 0, w, 0.4, 3.6, dg)
    q.b("Nacre", cx, cy, 3.6, w, 1, 0.6, dg)
    q.c(cx, cy, 0, w, 1.2, 5, dg)
    n_ = int(w // 14)
    for i in range(n_ + 1):
        q.b("Nacre", x0 + (x1 - x0) * i / n_, y0 + (y1 - y0) * i / n_, 0, 0.9, 0.9, 4, dg)
D_PL = PS - LK[1][12]
q.b("Nacre", 0, -(PR + D_PL) / 2 + 4, -5, 50, D_PL - PR + 20, 4.95)
q.b("Azur", 0, -(PR + D_PL) / 2 + 4, 0, 20, D_PL - PR + 14, 0.06)
for x in (-24.4, 24.4):
    q.b("Verre", x, -(PR + D_PL) / 2 + 4, 0, 0.4, D_PL - PR + 13, 3.6)
    q.b("Or", x, -(PR + D_PL) / 2 + 4, 3.6, 0.9, D_PL - PR + 13, 0.6)
    q.c(x, -(PR + D_PL) / 2 + 4, 0, 1.2, D_PL - PR + 13, 5)
q.c(0, -(PR + D_PL) / 2 + 4, -3, 50, D_PL - PR + 20, 3)
for i in range(6):
    u = math.tau * i / 6
    q.k.lumiere((70 * math.cos(u), 70 * math.sin(u), 8), (150, 230, 240), 50, 1.2)


# --- restaurant suspendu --------------------------------------------------------------
def phim(r):
    return math.radians(150) - math.asin(min(1, 35 / r))


def anneau(r, z, n=36, marge=0.0):
    p = phim(r) - marge
    return [(r * math.sin(-p + 2 * p * i / n), r * math.cos(-p + 2 * p * i / n), z) for i in range(n + 1)]


q = Q("restaurant_coque", "enveloppe")    # origine au centre, z du plancher ; prisme de verre en porte-à-faux
PRISME = [(math.radians(a), r_) for a, r_ in ((-139, 191), (-105, 218), (-62, 232), (-15, 218), (26, 318), (64, 226), (105, 216), (139, 191))]


def contour_r(k, z, dz=0.0):
    """Contour du prisme (de façade à façade par l'arrière), dilaté de k, à la hauteur z."""
    li = [Vector((r_ * k * math.sin(a), r_ * k * math.cos(a), z + (dz if i % 2 else -dz))) for i, (a, r_) in enumerate(PRISME)]
    for i in (0, -1):
        a, r_ = PRISME[i]
        li[i] = Vector((r_ * math.sin(a), r_ * math.cos(a), z))
    return li


SOL_R = contour_r(1, 0)
q.e("Nacre", [(p_.x, p_.y, -3) for p_ in SOL_R] + [(0, RT, -3)], (0, 0, 2.95))
q.e("Bois", [(p_.x * 0.985, p_.y * 0.985, -0.2) for p_ in SOL_R] + [(0, RT, -0.2)], (0, 0, 0.2))
q.e("Nacre", [(p_.x, p_.y, 44) for p_ in contour_r(1.0, 0)] + [(0, RT, 44)], (0, 0, 1.5))
facettes(q, [contour_r(1, -1), contour_r(1.07, 20), contour_r(0.99, 46)], lambda c: (c.x, c.y, 0), grosse=1.3, fine=0.3, div=3, neon=0.4, ep=0.6, teintes=("Verre",))
facettes(q, [contour_r(0.99, 46), [Vector((p_.x * 0.55, p_.y * 0.55 + 22, 70 + 10 * (i % 2))) for i, p_ in enumerate(SOL_R)], [Vector((0, RT + 1, 78))] * 8], lambda c: (0, 0.2, 1), grosse=1.5, genre=lambda i, j, t: "p")
facettes(q, [contour_r(1, -2), [Vector((p_.x * 0.6, p_.y * 0.6 + 16, -52 - 18 * (i % 2))) for i, p_ in enumerate(SOL_R)], [Vector((0, RT + 1, -205))] * 8], lambda c: (c.x, c.y, -80), grosse=1.8, neon=0.6, genre=lambda i, j, t: "p")
q.nappe("Or", [anneau(r, 0.07) for r in (150, 151.2)], (0, 0, 1))
q.nappe("Or", [anneau(r, 0.07) for r in (100, 101.2)], (0, 0, 1))
q.nappe("Azur", [anneau(r, 0.09) for r in (112, 138)], (0, 0, 1))
for r, z in ((150, 43.6), (100, 43.6), (60, 43.6)):
    q.p("NeonOr", anneau(r, z, 30), 0.8, 4)

# --- sol de l'atrium --------------------------------------------------------------------
OAT = A - 560.0
q = Q("sol_atrium", "structure")
q.tr(0, -OAT, 0)
bord = [(faille(u).x, faille(u).y - 0.5) for u in (1, 0, -1)]
q.e("Marbre", [(0, A - 259, -2)] + [(x, y, -2) for x, y in bord], (0, 0, 2))
q.b("Marbre", 0, A - 139, -2, 86, 94, 2)       # sous l'escalier
CF = 560.0                                       # t du centre de la mosaïque
for i, (r, ma) in enumerate(((150, "Or"), (148, "Bleu"), (122, "Or"), (120.5, "Marbre"), (96, "Or"), (94.5, "Turquoise"), (62, "Or"), (60.5, "Marbre"))):
    q.l(ma, [(r, 0), (r, 0.04 + 0.05 * i)], 0, A - CF, 0, 48)
for i in range(32):
    u = i * math.pi / 16
    c, s = math.cos(u), math.sin(u)
    r = 147 if i % 4 == 0 else 118 if i % 2 == 0 else 93
    y0 = A - CF
    q.e("Or" if i % 2 == 0 else "Bleu", [(c * 40, y0 + s * 40, 0.4), (c * 70 - s * 6, y0 + s * 70 + c * 6, 0.4), (c * r, y0 + s * r, 0.4), (c * 70 + s * 6, y0 + s * 70 - c * 6, 0.4)],
        (0, 0, 0.1 if i % 2 == 0 else 0.07))
for t0, t1 in ((262, 404), (716, 790)):
    q.b("Rouge", 0, A - (t0 + t1) / 2, 0.02, 24, t1 - t0, 0.1)
    for x in (-13, 13):
        q.b("Or", x, A - (t0 + t1) / 2, 0.02, 1.4, t1 - t0, 0.12)

q = Q("colonne_atrium", "structure")   # toute la hauteur de l'atrium
q.l("Bleu", [(9, 0), (9, 3), (7.5, 5), (7.5, 14), (6.4, 16)], n=12)
q.l("Or", [(8, 14), (8.4, 15.5), (7, 17), (5, 26), (4.6, 900), (6.5, 930), (8.5, 950), (8.5, 957), (5, 960)], n=14)
for k in range(1, 12):
    q.l("Nacre", [(5, -9), (6.3, -7), (6.3, -2), (5, 0)], 0, 0, F * k, 14)
for i in range(4):
    u = math.pi / 4 + i * math.pi / 2
    q.b("NeonOr", 4.9 * math.cos(u), 4.9 * math.sin(u), 28, 0.5, 0.5, 860, math.degrees(u))
q.l("NeonOr", [(0, 0), (4, 0), (6, 8), (0, 16)], 0, 0, 960, 8)
q.c(0, 0, 0, 13, 13, 18)

q = Q("gaine_ascenseur", "structure")   # origine au centre de la gaine ; avant = atrium
HG = F * 12 + 26
for x in (-12, 12):
    for y in (-12, 12):
        q.b("Or", x, y, 0, 1.2, 1.2, HG)
    q.b("NeonT", x * 1.06, 0, 0, 0.4, 0.8, HG)
q.b("Or", 0, 0, HG, 27, 27, 2)
q.l("Or", [(9, 0), (9, 4), (3, 7)], 0, 0, HG + 2, 10)
for k in range(0, 13):
    for z in ((F * k - 1.5,) if k else ()) + (F * k + 24,):
        for x in (-12, 12):
            q.b("Or", x, 0, z, 0.8, 24, 0.8)
        q.b("Or", 0, -12, z, 24, 0.8, 0.8)
for x in (-12, 12):
    q.b("Verre", x, 0, 0.3, 0.4, 23, 10)
    q.c(x, 0, 0, 1.2, 25, 11)
q.b("Verre", 0, -12, 0.3, 23, 0.4, 10)
q.c(0, -12, 0, 25, 1.2, 11)

# repères lus par le script des ascenseurs : médaillons symétriques au plafond du noyau
for n_, m_ in (("repere_ascenseur_o", "Or"), ("repere_ascenseur_x", "Turquoise")):
    q = Q(n_, "structure")
    q.b(m_, 0, 0, -0.1, 3, 3, 0.2)

# --- île, lagon, pont --------------------------------------------------------------------
q = Q("ile", "exterieur")
RP = RI / math.cos(math.pi / 24)
q.l("Pierre", [(RP + 18, -11), (RP + 8, -5), (RP, -4), (RP, -0.6), (RP - 0.1, -0.1)], n=24, deg=7.5)
q.l("Pierre", [(RP - 1, -0.2), (RP - 1, 0)], n=24, deg=7.5)
for r0 in (150, 250, 350):
    q.p("Or", [(r0 * math.cos(u), r0 * math.sin(u), 0) for u in (math.tau * i / 48 for i in range(49))], 0.12, 4)
for a, b, ma, h in ((RI - 14, RI - 16, "Or", 0.08), (RI - 60, RI - 62, "Or", 0.08)):
    for i in range(24):
        u, v = math.tau * (i - 0.5) / 24, math.tau * (i + 0.5) / 24
        q.e(ma, [(r / math.cos(math.pi / 24) * math.cos(w), r / math.cos(math.pi / 24) * math.sin(w), 0) for r, w in ((a, u), (a, v), (b, v), (b, u))], (0, 0, h))
for i in range(24):          # pelouses entre deux allées
    u, v = math.tau * (i - 0.4) / 24, math.tau * (i + 0.4) / 24
    if i in (17, 18, 19):
        continue
    q.e("Feuille", [(r * math.cos(w), r * math.sin(w), 0) for r, w in ((RI - 22, u), (RI - 22, v), (RI - 54, v), (RI - 54, u))], (0, 0, 0.3))
for i in range(5):           # parvis : allée pavée
    y = -RI + 24 + i * 34
    q.b("Turquoise", 0, y, 0, 60, 26, 0.07)
    q.b("Or", 0, y, 0.07, 44, 1.2, 0.05)
for x in (-34, 34):
    q.b("Or", x, -RI + 94, 0, 1.4, 170, 0.1)

q = Q("pavage", "exterieur")        # carreau de parvis 46 x 46 posé sur la pierre
for x in (-1, 1):
    q.b("Or", x * 22.6, 0, -0.05, 0.8, 46, 0.12)
    q.b("Or", 0, x * 22.6, -0.05, 44.4, 0.8, 0.12)
for x in (-11, 11):
    for y in (-11, 11):
        q.e("Marbre", [(x - 10, y, -0.05), (x, y - 10, -0.05), (x + 10, y, -0.05), (x, y + 10, -0.05)], (0, 0, 0.12))
        q.b("Turquoise", x, y, 0.02, 7, 7, 0.1)
q.l("Marbre", [(8, -0.05), (8, 0.1)], n=20)
q.l("Bleu", [(6.4, 0), (6.4, 0.14)], n=20)
etoile_sol = [(5.6 if i % 2 == 0 else 2.2, i * math.pi / 8) for i in range(16)]
q.e("Or", [(a * math.cos(b), a * math.sin(b), 0.05) for a, b in etoile_sol], (0, 0, 0.13))

q = Q("miroir_eau", "exterieur")    # long bassin de parvis 24 x 96, jets et vasques
q.b("Marbre", 0, 0, -0.2, 24, 96, 0.7)
for x in (-11, 11):
    q.b("Marbre", x, 0, 0.5, 2, 96, 1.4)
    q.b("Or", x, 0, 1.9, 1, 95, 0.1)
    q.b("NeonT", x * 0.9, 0, 0.8, 0.3, 90, 0.3)
for y in (-47, 47):
    q.b("Marbre", 0, y, 0.5, 20, 2, 1.4)
q.b("Bleu", 0, 0, 0.5, 20, 92, 0.1)
q.b("Eau", 0, 0, 1.1, 20, 92, 0.3)
for y in (-32, 0, 32):
    q.l("Marbre", [(2.6, 0.5), (2.2, 1.8), (0.8, 2.4), (0.7, 4), (3, 5), (3.2, 5.6), (2.8, 5.6)], 0, y, 0, 14)
    q.l("Or", [(0.5, 5.2), (0.7, 6.2), (0.1, 8)], 0, y, 0, 8)
    for i in range(6):
        u = i * math.pi / 3
        q.p("Eau", [(0.3 * math.cos(u), y + 0.3 * math.sin(u), 7.6), (2.4 * math.cos(u), y + 2.4 * math.sin(u), 11), (4.6 * math.cos(u), y + 4.6 * math.sin(u), 9), (6 * math.cos(u), y + 6 * math.sin(u), 1.4)], [0.12, 0.22, 0.3, 0.45], 5)
q.c(0, 0, -0.2, 24, 96, 2.1)

q = Q("parterre", "exterieur")      # carré de jardin 38 x 38 : haies basses, gazon, fleurs
q.b("Pierre", 0, 0, -0.4, 38, 38, 1)
q.b("Feuille", 0, 0, 0.6, 36.4, 36.4, 0.3)
r = random.Random("parterre")
for i in range(4):
    a = math.radians(90 * i)
    q.tr(0, 0, 0, 90 * i)
    for x in (-10.5, 10.5):
        q.b("Haie", x, -16.6, 0.8, 12, 2, 2.4)
    q.b("Haie", 7, -7, 0.8, 10, 1.6, 1.6, 45)
    q.l("Pierre", [(1, 0.8), (1.2, 2.4), (1.5, 3)], 17, -17, 0, 8)
    q.s("Haie", 17, -17, 4.4, 1.9)
    for j in range(7):
        q.s(("Rouge", "Papier")[(i + j) % 2], r.uniform(3, 14), r.uniform(-13, -9), 1.5, 0.75)
q.tr()
q.l("Pierre", [(3, 0.8), (3, 1.6), (1, 2), (0.8, 4), (2.6, 5), (2.8, 5.6)], n=12)
q.s("Haie", 0, 0, 6.6, 2.4)
q.c(0, 0, -0.4, 38, 38, 1.2)

q = Q("lagon", "exterieur")
q.b("Eau", 0, 0, 1.2, 1104, 1484, 0.6)
for x in (-555, 555):
    q.b("Pierre", x, 0, -1, 10, 1500, 3.5)
q.b("Pierre", 0, 745, -1, 1100, 10, 3.5)
for x in (-1, 1):
    q.b("Pierre", x * 291, -745, -1, 518, 10, 3.5)

q = Q("balustrade_ile", "exterieur")
LB = 2 * RI * math.tan(math.pi / 24)
q.b("Marbre", 0, 0, 0, LB, 2.4, 0.8)
q.b("Marbre", 0, 0, 3.6, LB, 2, 0.9)
for i in range(24):
    x = -LB / 2 + LB * (i + 0.5) / 24
    q.l("Marbre", [(0.6, 0.7), (1, 1.6), (0.5, 3), (0.8, 3.7)], x, 0, 0, 6)
for x in (-LB / 2, 0, LB / 2):
    q.b("Marbre", x, 0, 0, 4, 4, 5.4)
    q.b("Or", x, 0, 5.4, 4.6, 4.6, 0.5)
q.c(0, 0, 0, LB, 2.4, 5.5)

q = Q("pont", "exterieur")    # travée de 60 dans l'axe Y, tablier à z = 0
q.b("Nacre", 0, 0, -3, 64, 60, 2.9)
q.b("Marbre", 0, 0, -0.1, 62, 60, 0.1)
q.b("Bleu", 0, 0, 0, 26, 60, 0.06)
for x in (-14, 14):
    q.b("Or", x, 0, 0, 1, 60, 0.08)
for sg in (1, -1):
    x = 31 * sg
    q.b("Nacre", x, 0, 0, 1.6, 60, 1)
    q.b("Verre", x, 0, 1, 0.4, 60, 2.8)
    q.b("Or", x, 0, 3.8, 1.2, 60, 0.6)
    q.b("NeonT", x + sg * 1.4, 0, -1, 0.4, 60, 0.6)
    q.p("Nacre", [(x, -30, -8), (x, -20, -4.4), (x, 0, -3), (x, 20, -4.4), (x, 30, -8)], 1.6, 6)
    q.b("Nacre", x, -30, -10, 7, 7, 13)
    q.b("Or", x, -30, 3, 8, 8, 0.7)
    q.p("Nacre", [(x, -30, 3), (x + sg * 3, -30, 14), (x, -30, 24), (x - sg * 9, -30, 28)], [1.2, 0.9, 0.7, 0.4], 7)
    q.s("NeonOr", x - sg * 9, -30, 27, 1.7)
    q.c(x, 0, 0, 1.6, 60, 5)
    q.k.lumiere((x - sg * 9, -30, 25), portee=45)
q.c(0, 0, -3, 64, 60, 3)

q = Q("balustrade_courte", "exterieur")
q.b("Marbre", 0, 0, 0, 39, 2.4, 0.8)
q.b("Marbre", 0, 0, 3.6, 39, 2, 0.9)
for i in range(7):
    q.l("Marbre", [(0.6, 0.7), (1, 1.6), (0.5, 3), (0.8, 3.7)], -15 + 5 * i, 0, 0, 6)
for x in (-17.5, 17.5):
    q.b("Marbre", x, 0, 0, 4, 4, 5.4)
    q.b("Or", x, 0, 5.4, 4.6, 4.6, 0.5)
q.c(0, 0, 0, 39, 2.4, 5.5)

q = Q("rampe_pont", "exterieur")    # descente vers la rive : 57 de long pour 10 de haut, vers -Y
q.e("Marbre", [(-32, 0, 0), (-32, 0, -10), (-32, -57, -10)], (64, 0, 0))
q.e("Bleu", [(-13, 0, 0.06), (-13, 0, -0.5), (-13, -57, -10.4), (-13, -57, -9.94)], (26, 0, 0))
for x in (-31, 31):
    q.e("Nacre", [(x - 0.8, 0, 5), (x - 0.8, 0, 0), (x - 0.8, -57, -10), (x - 0.8, -57, -5)], (1.6, 0, 0))
    q.t("Or", (x, 0, 5.2), (x, -57, -4.8), 0.9, n=6)
    q.b("Marbre", x, -53, -10, 8, 8, 9)
    q.b("Or", x, -53, -1, 9, 9, 0.8)
    q.k.col_rampe((x, -57, -5), (x, 0, 5), 1.6, 5)
    q.c(x, -53, -10, 8, 8, 9)
q.k.col_rampe((0, -57, -10), (0, 0, 0), 64, 2)



# =============================================================================
# MOBILIER (avant = -Y, origine au sol)
# =============================================================================
def siege(q, x, y, deg, haut="Azur", bois="Bois", dos=5.0):
    """Chaise d'apparat tournée vers -Y local : pieds tournés, assise bombée, dossier galbé et fronton."""
    k, m = q.k, q.m @ Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(deg), 4, "Z")
    for s in (-1, 1):
        D.tour(k, bois, [(.13, 0), (.2, .14), (.1, .4), (.2, 1.05), (.15, 1.55)], 6, m @ Matrix.Translation((s * .92, -.9, 0)), bouchons=False)
        D.tube(k, bois, [m @ Vector(p) for p in ((s * .95, 1.35, 0), (s * .97, 1.0, 1.7), (s * .98, 1.12, 3.4), (s * .84, 1.42, dos))], .15, 5)
        D.bille(k, bois, (s * .84, 1.42, dos + .12), .24, 6, m)
    D.boite(k, bois, (0, 0, 1.68), (2.2, 2.15, .32), .05, m=m)
    D.grille(k, haut, lambda u, v: ((u - .5) * 2.05, (v - .5) * 2.0, 1.8 + .46 * (1 - abs(2 * u - 1) ** 5) ** .5 * (1 - abs(2 * v - 1) ** 5) ** .5), 6, 5, m)
    h0, h1 = 2.5, dos - .25
    f = lambda u, v, e: ((u - .5) * (1.75 - .2 * v), 1.05 + .34 * v ** 2 - e * (.12 + .2 * math.sin(math.pi * u) ** .5 * math.sin(math.pi * v) ** .5), h0 + (h1 - h0) * v)
    D.grille(k, haut, lambda u, v: f(u, v, 1), 4, 5, m)
    D.grille(k, bois, lambda u, v: f(1 - u, v, -.8), 2, 3, m)
    D.grille(k, bois, lambda u, v: ((u - .5) * 1.95, 1.3 - .16 * math.sin(math.pi * v), dos - .3 + (.35 + .42 * math.sin(math.pi * u)) * v), 6, 2, m)


def livres(q, x0, x1, y, z, h, r, prof=1.3, mats=("CuirB", "CuirR", "Cuir")):
    """Rangée de vrais livres : dos bombé, nerfs dorés, tranche de papier."""
    x = x0
    while x < x1 - 0.5:
        w = r.uniform(0.5, 1.05)
        if r.random() < 0.93:
            D.livre(q.k, r.choice(mats), "Papier", "Cisele", x, y - prof * .45, z, w * .94, h * r.uniform(0.7, 0.96), prof, q.m, 0, 2)
        x += w


def epee(q, x, y, z, long, incl=0, lame="Acier"):
    """Épée verticale pointe en bas (plan XZ) : lame à arête, garde courbe, fusée torsadée, pommeau godronné."""
    k = q.k
    m = q.m @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(incl), 4, "Y")
    bm = k.bm(lame)
    ann = [[bm.verts.new(m @ Vector(p)) for p in ((-l, 0, h), (0, -.13 * e, h), (l, 0, h), (0, .13 * e, h))] for l, e, h in ((.02, .1, 0), (.26, .8, .8), (.34, 1, long * .55), (.4, 1, long))]
    for a, b in zip(ann, ann[1:]):
        for i in range(4):
            bm.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]))
    D.tube(k, "Cisele", [m @ Vector(p) for p in ((-1.25, 0, long - .28), (-.7, 0, long - .02), (0, -.02, long + .08), (.7, 0, long - .02), (1.25, 0, long - .28))], lambda t: .11 + .11 * abs(2 * t - 1) ** 2, 6)
    D.tour(k, "Cuir", [(.15, long + .1), (.19, long + .35), (.14, long + .6), (.19, long + .9), (.14, long + 1.25)], 6, m, bouchons=False)
    D.tour(k, "Cisele", [(.14, long + 1.2), (.32, long + 1.42), (.3, long + 1.66), (.001, long + 1.85)], 8, m, bouchons=False)


def hache(q, x, y, z, long, incl=0):
    k = q.k
    m = q.m @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(incl), 4, "Y")
    D.tour(k, "Bois", [(.16, 0), (.2, .2), (.13, .6), (.15, long * .5), (.13, long)], 6, m)
    D.tour(k, "Cisele", [(.001, long + .9), (.3, long + .2), (.3, long - .1), (.17, long - .2)][::-1], 8, m, bouchons=False)
    D.tour(k, "Cisele", [(.17, long - 2.3), (.28, long - 2.2), (.28, long - 1.9), (.17, long - 1.8)], 8, m, bouchons=False)
    for s in (1, -1):                        # fer en croissant, tranchant aminci
        f = lambda u, v, e: (s * (.1 + v * (1.75 + .35 * math.sin(math.pi * u))), e * (.17 * (1 - v) ** .7 + .012), long - 1.05 + (u - .5) * (1.0 + 1.9 * v ** 1.6))
        D.grille(k, "Acier", lambda u, v: f(u if s > 0 else 1 - u, v, -1), 6, 3, m)
        D.grille(k, "Acier", lambda u, v: f(1 - u if s > 0 else u, v, 1), 6, 3, m)


def disque(q, mat, x, y, z, r, ep, n=16):
    """Disque vertical (plan XZ), saillie ep vers -Y."""
    q.e(mat, [(x + r * math.cos(u), y, z + r * math.sin(u)) for u in (math.tau * i / n for i in range(n))], (0, -ep, 0))


def bouclier(q, x, y, z, r, mat="Azur"):
    k = q.k
    m = q.m @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    D.tour(k, "Cisele", [(r, 0), (r * 1.02, .12), (r * .98, .3), (r * .86, .34), (r * .84, .2)], 24, m, bouchons=False)
    D.tour(k, mat, [(r * .87, .2), (r * .6, .42), (r * .3, .54)], 24, m, bouchons=False)
    D.tour(k, "Cisele", [(r * .34, .48), (r * .33, .62), (r * .2, .66), (r * .17, .9), (.001, 1.05)], 16, m, lambda a, t, z: .82 + .18 * abs(math.cos(4 * a)) if t < .5 else 1, bouchons=False)
    for i in range(8):
        a = math.tau * i / 8
        D.tube(k, "Cisele", [m @ Vector((p * r * math.cos(a), p * r * math.sin(a), h)) for p, h in ((.3, .58), (.6, .46), (.86, .3))], .05 * r, 4, bouts=False)


def chope(q, x, y, z):
    m = q.m @ Matrix.Translation((x, y, z))
    D.tour(q.k, "Cisele", [(.24, 0), (.22, .06), (.07, .14), (.09, .34), (.3, .5), (.36, .72), (.33, 1.0), (.27, .98), (.2, .6)], 8, m, bouchons=False)


def etoile(q, mat, x, y, z, r, ep, n=8, creux=0.35):
    """Étoile verticale (plan XZ) en éventail de losanges."""
    for i in range(n):
        u = math.tau * i / n + math.pi / 2
        l_ = r if i % 2 == 0 else r * 0.62
        a = math.pi / n
        q.e(mat, [(x, y, z), (x + r * creux * math.cos(u - a), y, z + r * creux * math.sin(u - a)), (x + l_ * math.cos(u), y, z + l_ * math.sin(u)),
                  (x + r * creux * math.cos(u + a), y, z + r * creux * math.sin(u + a))], (0, -ep, 0))


def embleme(q, y, z, e, ep=0.4):
    """Emblème de la guilde : deux lames de cristal croisées dans un anneau d'or."""
    for sx, inc, h, ma, k in ((1, 0.34, 11.5, "Papier", 1.0), (-1, -0.28, 9.4, "Papier", 1.6)):
        ux, uz = math.sin(inc), math.cos(inc)
        bx, bz = -sx * 1.7 * e, z
        q.e(ma, [(bx - ux * e, y, bz - uz * e), (bx + ux * h * 0.55 * e + uz * 1.15 * e, y, bz + uz * h * 0.55 * e - ux * 1.15 * e), (bx + ux * h * e, y, bz + uz * h * e),
                 (bx + ux * h * 0.55 * e - uz * 1.15 * e, y, bz + uz * h * 0.55 * e + ux * 1.15 * e)], (0, -ep * k, 0))
    q.p("Or", [(5.2 * e * math.cos(u), y - ep / 2, z + 4.6 * e + 5.2 * e * math.sin(u)) for u in (math.tau * i / 20 for i in range(21))], 0.3 * e, 5)


q = Q("banniere_sol", "decor")      # oriflamme sur hampe, 22 de haut
q.l("Marbre", [(2, 0), (2, 0.8), (0.5, 1.4)], n=8)
q.t("Or", (0, 0, 1), (0, 0, 22), 0.3, n=6)
q.t("Or", (-3.6, 0, 20.6), (3.6, 0, 20.6), 0.22, n=5)
q.s("Or", 0, 0, 22.4, 0.7)
q.e("Azur", [(-3.2, -0.2, 20.5), (3.2, -0.2, 20.5), (3.2, -0.2, 8), (0, -0.2, 5), (-3.2, -0.2, 8)], (0, -0.2, 0))
embleme(q, -0.4, 11.4, 0.6, 0.12)
q.c(0, 0, 0, 3, 3, 12)

# --- accueil -----------------------------------------------------------------
def dos(q, y, w, h, z0=0.0):
    """Habille l'arrière d'un meuble : panneau bleu, cadre doré, étoile et losanges."""
    q.b("Bleu", 0, y + 0.1, z0 + 0.4, w - 0.8, 0.2, h - 0.8)
    for z in (z0 + 0.2, z0 + h - 0.6):
        q.b("Or", 0, y + 0.16, z, w, 0.34, 0.4)
    for x in (-w / 2 + 0.2, w / 2 - 0.2):
        q.b("Or", x, y + 0.16, z0 + 0.2, 0.4, 0.34, h - 0.4)
    c, r_ = z0 + h / 2, min(w, h) * 0.3
    pts = []
    for i in range(16):
        u, v = math.tau * i / 16, r_ * (1 if i % 4 == 0 else 0.55 if i % 4 == 2 else 0.26)
        pts.append((v * math.sin(u), c + v * math.cos(u)))
    for i in range(16):
        (x0, z1), (x1, z2) = pts[i], pts[(i + 1) % 16]
        q.e("Or", [(0, y + 0.2, c), (x0, y + 0.2, z1), (x1, y + 0.2, z2)], (0, 0.16, 0))
    for sx in (-1, 1):
        x = sx * w * 0.38
        q.e("Or", [(x, y + 0.2, c - h * 0.2), (x + w * 0.035, y + 0.2, c), (x, y + 0.2, c + h * 0.2), (x - w * 0.035, y + 0.2, c)], (0, 0.14, 0))


q = Q("comptoir", "mobilier")      # comptoir des quêtes, 26 de large
for i in range(7):
    u = math.radians(-60 + 20 * i)
    x, y = 13 * math.sin(u), 7 - 9 * math.cos(u)
    d = math.degrees(math.atan2(9 * math.sin(u), 13 * math.cos(u)))
    q.b("Nacre", x, y, 0, 5, 2.4, 3.6, d)
    q.b("Or", x, y, 0, 5.1, 2.7, 0.5, d)
    q.b("Bois", x, y, 3.6, 5.2, 3.2, 0.35, d)
    q.b("Azur", x * 1.02, y - 1.24, 0.9, 3.4, 0.2, 2.2, d)
for x, d in ((-6, 12), (1, -5), (7, 20)):
    q.b("Papier", x, -0.4 + abs(x) * 0.12, 3.96, 2, 1.4, 0.18, d)
    q.b("Cuir", x, -0.4 + abs(x) * 0.12, 3.95, 2.2, 1.6, 0.1, d)
q.l("Or", [(0.8, 0), (0.7, 0.2), (0.6, 0.7), (0.15, 0.9)], 3.8, -1.2, 3.95, 8)
siege(q, -4, 6, 0)
siege(q, 4, 6, 0)
q.c(0, -0.6, 0, 20, 4, 5)
for x in (-10.5, 10.5):
    q.c(x, 3, 0, 4, 5, 5)

q = Q("tableau_primes", "mobilier")   # tableau d'affichage 24 x 18, primes épinglées
r = random.Random("primes")
q.b("Bois", 0, 0.4, 3, 24, 0.8, 15)
for x in (-12, 12):
    q.b("Or", x, 0.2, 0, 1, 1.6, 20)
    q.s("Or", x, 0.2, 20.6, 0.9)
q.b("Or", 0, 0.2, 18, 25, 1.4, 0.8)
q.b("Or", 0, 0.2, 2.6, 25, 1.4, 0.7)
q.b("Bleu", 0, 0, 18.8, 14, 1, 3)
etoile(q, "Or", 0, -0.5, 20.3, 1.3, 0.2)
for i in range(7):
    for j in range(4):
        if r.random() < 0.9:
            x, z = -10 + 3.3 * i + r.uniform(-0.4, 0.4), 3.8 + 3.5 * j + r.uniform(-0.3, 0.3)
            w, h = r.uniform(1.8, 2.7), r.uniform(2.2, 3.1)
            q.b("Papier", x, -0.05, z, w, 0.12, h)
            q.b("Rouge", x, -0.14, z + h * 0.52, w * 0.55, 0.1, h * 0.32)
            q.b("Or", x, -0.16, z + h - 0.35, 0.3, 0.2, 0.3)
dos(q, 0.8, 23, 15, 3)
q.c(0, 0.2, 0, 25, 1.6, 20)

q = Q("borne_quetes", "mobilier")     # borne holographique
q.l("Nacre", [(1.6, 0), (1.6, 0.4), (0.7, 1), (0.6, 3), (1.3, 3.6)], n=10)
q.b("Bleu", 0, -0.2, 3.6, 3.2, 1.8, 0.25, tilt=25)
q.b("NeonT", 0, 0.2, 5, 3.4, 0.08, 2.4)
q.b("Or", 0, 0.25, 4.9, 3.7, 0.12, 0.15)
q.b("Or", 0, 0.25, 7.4, 3.7, 0.12, 0.15)
q.c(0, 0, 0, 3, 3, 7)

# --- sièges et tables -----------------------------------------------------------
q = Q("canape", "mobilier")           # canapé courbe et table basse
for i in range(5):
    u = math.radians(-52 + 26 * i)
    x, y, d = 7 * math.sin(u), 7 * math.cos(u) - 2, -math.degrees(u)
    q.b("Azur", x, y, 0.6, 3.3, 2.8, 1.4, d)
    q.b("Azur", x * 1.2, y + 1.4 * math.cos(u), 0.6, 3.7, 0.9, 3.6, d)
    q.b("Or", x, y, 0.2, 3.3, 2.6, 0.4, d)
    if i in (0, 2, 4):
        q.b("Rouge", x * 1.08, y + 0.7 * math.cos(u), 2, 1.5, 0.6, 1.5, d, tilt=-14)
q.l("Or", [(1.5, 0), (0.4, 0.3), (0.4, 1.5), (1.8, 1.7)], 0, 0, 0, 10)
q.l("Marbre", [(2.6, 1.7), (2.6, 2)], 0, 0, 0, 14)
chope(q, 0.8, 0.5, 2)
chope(q, -0.9, -0.3, 2)
q.b("Papier", 0.2, -1.2, 2, 1.4, 0.9, 0.1, 20)
q.c(0, 5, 0, 12, 3.5, 3)

q = Q("fauteuil", "mobilier")
q.b("Cuir", 0, 0, 0.5, 3, 3, 1.5)
q.b("Cuir", 0, 1.5, 0.5, 3.4, 0.8, 4.6, tilt=-8)
for x in (-1.7, 1.7):
    q.b("Cuir", x, 0, 0.5, 0.7, 3.2, 2.5)
    q.b("Or", x, -1.6, 0.4, 0.75, 0.15, 2.6)
q.b("Or", 0, 0, 0.2, 3.6, 3, 0.3)

q = Q("banc", "mobilier")             # banc de galerie, 10 de large
q.b("Azur", 0, 0, 1.5, 10, 2.6, 0.6)
q.b("Or", 0, 0, 1.1, 10.2, 2.8, 0.4)
for x in (-4, 4):
    q.b("Marbre", x, 0, 0, 1.2, 2.4, 1.1)
    q.l("Azur", [(0.6, 0), (0.6, 1.2)], x * 1.12, 0, 2.1, 8)
q.c(0, 0, 0, 10, 2.6, 2.1)

q = Q("table_ronde", "mobilier")      # table de taverne, 6 sièges, repas servi
q.l("Or", [(2.2, 0), (0.6, 0.6), (0.5, 2.6), (1.6, 3.2)], n=8)
q.l("Bois", [(4.2, 3.2), (4.4, 3.35), (4.4, 3.6), (4.2, 3.6)], n=18)
for i in range(6):
    u = i * math.pi / 3
    siege(q, 5.6 * math.sin(u), -5.6 * math.cos(u), 180 + math.degrees(u))
    chope(q, 3 * math.sin(u + 0.3), -3 * math.cos(u + 0.3), 3.6)
    q.l("Papier", [(0.4, 0), (0.75, 0.12), (0.7, 0.14)], 3.1 * math.sin(u - 0.1), -3.1 * math.cos(u - 0.1), 3.6, 7)
q.s("Cuir", 0, 0, 4, 0.9, 1.3, 1, 0.6)
q.c(0, 0, 0, 8, 8, 3.6)

q = Q("table_banquet", "mobilier")    # longue table de 24, bancs, chandeliers
q.b("Bois", 0, 0, 3.1, 24, 5, 0.5)
q.b("Rouge", 0, 0, 3.6, 22, 1.8, 0.06)
for x in (-9.5, 0, 9.5):
    q.b("Or", x, 0, 0, 0.8, 3.6, 3.1)
for y in (-4.4, 4.4):
    q.b("Bois", 0, y, 1.6, 23, 1.7, 0.4)
    for x in (-9, 0, 9):
        q.b("Bois", x, y, 0, 0.6, 1.4, 1.6)
r = random.Random("banquet")
for i in range(9):
    for y in (-1.8, 1.8):
        x = -10.4 + 2.6 * i
        q.l("Papier", [(0.4, 0), (0.72, 0.1), (0.7, 0.13)], x, y, 3.6, 7)
        if r.random() < 0.7:
            chope(q, x + 1.1, y + r.uniform(-0.2, 0.2), 3.6)
for x in (-6, 6):
    q.s("Cuir", x, 0, 4, 0.8, 1.4, 1, 0.6)
    q.l("Or", [(0.6, 0), (0.15, 0.2), (0.12, 1.6), (0.3, 1.7)], x / 3, 0, 3.6, 7)
    q.t("NeonOr", (x / 3, 0, 5.3), (x / 3, 0, 6), 0.13, 0.05, 5)
q.c(0, 0, 0, 24, 5, 3.6)

q = Q("table_jeu", "mobilier")        # table de cartes octogonale
q.l("Bois", [(2, 0), (0.7, 0.6), (0.7, 2.8), (4.4, 3.2), (4.4, 3.7), (3.9, 3.7)], n=8)
q.l("Azur", [(3.9, 3.6), (3.9, 3.76)], n=8)
r = random.Random("jeu")
for i in range(4):
    u = i * math.pi / 2
    siege(q, 6 * math.sin(u), -6 * math.cos(u), 180 + math.degrees(u), "Rouge")
    for j in range(3):
        q.b("Papier", 2.6 * math.sin(u) + 0.6 * (j - 1) * math.cos(u), -2.6 * math.cos(u) + 0.6 * (j - 1) * math.sin(u), 3.76, 0.5, 0.8, 0.05, math.degrees(u) + 10 * (j - 1))
    q.l("Or", [(0.35, 0), (0.35, r.uniform(0.3, 0.9))], 1.5 * math.sin(u + 0.7), -1.5 * math.cos(u + 0.7), 3.74, 7)
q.c(0, 0, 0, 8, 8, 3.7)

q = Q("bar", "mobilier")              # bar de 20, tabourets, étagère à bouteilles
q.b("Nacre", 0, 0, 0, 20, 2.6, 3.8)
q.b("Bois", 0, -0.2, 3.8, 20, 3.6, 0.4)
q.b("NeonOr", 0, -1.36, 0.6, 19, 0.15, 0.3)
for x in range(-9, 10, 3):
    q.b("Or", x, -1.4, 0.2, 0.35, 0.2, 3.6)
for i in range(6):
    x = -8.4 + 3.36 * i
    q.l("Or", [(1, 0), (0.2, 0.2), (0.2, 2.4)], x, -4, 0, 7)
    q.l("Rouge", [(1.05, 2.4), (1.1, 2.8), (0.9, 3)], x, -4, 0, 9)
    chope(q, x + 0.8, -0.6, 4.2)
q.b("Bois", 0, 7.4, 0, 20, 1, 15)
for x in (-9.7, 9.7):
    q.b("Or", x, 6.4, 0, 0.6, 2.4, 16)
r = random.Random("bouteilles")
for z in (3.4, 6.4, 9.4, 12.4):
    q.b("Bois", 0, 6.2, z, 19.4, 1.8, 0.3)
    x = -9
    while x < 9:
        rr, h = r.uniform(0.25, 0.42), r.uniform(1.1, 1.8)
        q.l(r.choice(("Rouge", "Or", "NeonOr")), [(rr, 0), (rr, h * 0.55), (rr * 0.35, h * 0.72), (rr * 0.35, h)], x, 6.1, z + 0.3, 6)
        x += r.uniform(0.9, 1.3)
q.b("NeonOr", 0, 6.7, 15, 19, 0.4, 0.3)
q.c(0, 0, 0, 20, 3, 4.2)
q.c(0, 7, 0, 20, 3, 16)

q = Q("tonneaux", "mobilier")
for x, z in ((-3, 0), (3, 0), (0, 4.6)):
    q.m = Matrix.Translation((x, 0, z + 2.7)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    q.l("Bois", [(2.1, -3.2), (2.7, -1.2), (2.7, 1.2), (2.1, 3.2)], n=12)
    for h in (-2.4, -1.1, 1, 2.3):
        q.l("Or", [(2.4, h), (2.78, h + 0.05), (2.78, h + 0.35), (2.4, h + 0.4)], n=12)
    q.tr()
    q.t("Or", (x, -3.1, z + 1.6), (x, -4, z + 1.4), 0.2, n=5)
q.b("Bois", 0, 0, 0, 11, 1, 0.7)
q.c(0, 0, 0, 11, 6, 8)

q = Q("cuisine", "mobilier")          # piano de cuisson, hotte, casseroles : 18 de large
q.b("Metal", 0, 0, 0, 18, 5, 3.4)
q.b("Marbre", 0, 0, 3.4, 18.4, 5.4, 0.3)
for x in (-6, 0, 6):
    q.b("NeonFeu", x, -2.55, 1, 3.4, 0.2, 1.5)
    q.l("Metal", [(1.2, 0), (1.3, 1.4), (1.1, 1.4)], x, 0.6, 3.7, 10)
    q.b("Or", x, -2.6, 2.7, 3, 0.3, 0.2)
q.e("Metal", [(-9, 2.6, 11), (9, 2.6, 11), (4, 2.6, 17), (-4, 2.6, 17)], (0, -5, 0))
q.b("Metal", 0, 0.6, 17, 4, 4, 58)
q.b("Or", 0, -2.5, 10.6, 18.4, 0.4, 0.6)
q.b("Azur", 0, 2.6, 3.7, 18, 0.3, 7.4)
q.t("Or", (-8.6, 2, 9), (8.6, 2, 9), 0.14, n=5)
for i in range(9):
    x = -8 + 2 * i
    q.t("Metal", (x, 2, 9), (x, 2, 7.6), 0.1, n=4)
    disque(q, ("Metal", "Or")[i % 2], x, 2.1, 7, 0.75, 0.3, 9)
q.c(0, 0, 0, 18, 5.4, 5)

q = Q("cheminee", "mobilier")         # âtre sur mur de marbre, 18 x 30
q.b("Marbre", 0, 2.5, 0, 18, 3, 30)
q.b("Sombre", 0, 0.9, 2, 11, 0.6, 7)
for x in (-7.6, 7.6):
    q.b("Nacre", x, 0, 0, 3, 4, 12)
    q.b("Or", x, -0.1, 11, 3.4, 4.4, 1)
q.b("Nacre", 0, 0, 10, 18.6, 4.4, 2.4)
q.b("Bois", 0, -0.4, 0, 18, 5, 1.2)
r = random.Random("feu")
for i in range(9):
    q.l("NeonFeu", [(0.6, 0), (0.8, 0.8), (0.05, r.uniform(2, 4.4))], r.uniform(-4, 4), r.uniform(-0.6, 0.3), 2, 5)
for i in range(4):
    q.t("Bois", (-4 + i, -0.8, 1.6), (4 - i, 0.4, 2), 0.5, n=6)
disque(q, "Or", 0, 0.95, 20, 5, 0.4, 8)
epee(q, 0, 0.2, 14.5, 10)
q.k.lumiere((0, -4, 5), (255, 140, 60), 40, 1.8)
q.c(0, 1, 0, 18.6, 6, 14)

q = Q("tapis_bleu", "mobilier")
q.b("Or", 0, 0, 0.05, 24, 16, 0.08)
q.b("Azur", 0, 0, 0.05, 22.6, 14.6, 0.13)
q.e("Or", [(-9, 0, 0.15), (0, -6, 0.15), (9, 0, 0.15), (0, 6, 0.15)], (0, 0, 0.06))
q.e("Azur", [(-7, 0, 0.18), (0, -4.6, 0.18), (7, 0, 0.18), (0, 4.6, 0.18)], (0, 0, 0.07))
q = Q("tapis_rouge", "mobilier")
q.b("Or", 0, 0, 0.05, 24, 16, 0.08)
q.b("Rouge", 0, 0, 0.05, 22.6, 14.6, 0.13)
for x in (-7, 0, 7):
    q.e("Or", [(x - 2.6, 0, 0.15), (x, -5, 0.15), (x + 2.6, 0, 0.15), (x, 5, 0.15)], (0, 0, 0.07))

# --- armes et armures --------------------------------------------------------------
q = Q("ratelier", "mobilier")         # râtelier 16 x 13
q.b("Bois", 0, 0.5, 0, 16, 0.8, 13)
q.b("Bois", 0, -1, 0, 16, 2.2, 1)
q.b("Or", 0, -0.2, 7.4, 16, 0.7, 0.4)
q.b("Or", 0, 0.2, 13, 16.6, 1.5, 0.5)
for i in range(4):
    epee(q, -6.8 + 1.9 * i, -0.6, 1.1, 6 + (i % 2))
for i in range(3):
    hache(q, 2 + 2.6 * i, -0.7, 1, 9)
for i in range(3):
    q.t("Bois", (6.9 - 0.5 * i, -1.4 - 0.2 * i, 1), (6.9 - 0.5 * i, -0.2, 11), 0.13, n=5)
    q.l("Metal", [(0.05, 0), (0.35, 0.4), (0.02, 1.8)], 6.9 - 0.5 * i, -0.2, 11, 5)
dos(q, 0.9, 16, 12.6)
bouclier(q, -4, 0.05, 10.4, 1.7)
q.c(0, 0, 0, 16, 3, 13)

q = Q("armure", "mobilier")           # armure complète sur socle
q.l("Marbre", [(2.2, 0), (2.2, 0.6), (1.8, 0.9)], n=8)
for s in (-1, 1):
    q.t("Metal", (s * 0.6, 0, 0.9), (s * 0.55, 0, 3.6), 0.36, 0.48, 7)
    q.b("Metal", s * 0.6, -0.25, 0.9, 0.7, 1.3, 0.45)
    q.s("Or", s * 0.58, -0.3, 2.4, 0.4)
    q.s("Metal", s * 1.35, 0, 5.8, 0.75, 1, 1, 0.8)
    q.t("Metal", (s * 1.5, 0, 5.6), (s * 1.3, -0.7, 3.9), 0.36, 0.3, 6)
    q.s("Metal", s * 1.2, -0.8, 3.7, 0.4)
q.l("Metal", [(0.75, 3.4), (0.8, 4), (1.15, 5.4), (1, 6.1), (0.4, 6.4)], n=9)
q.l("Or", [(0.7, 3.8), (0.95, 3.9), (0.95, 4.1), (0.8, 4.2)], n=9)
q.l("Metal", [(0.5, 6.4), (0.68, 6.7), (0.68, 7.4), (0.4, 7.9), (0.05, 8)], n=8)
q.p("Azur", [(0, 0, 7.9), (0, 0.5, 8.7), (0, 1.3, 8.4), (0, 1.6, 7.3)], [0.2, 0.42, 0.4, 0.1], 5)
q.e("Azur", [(-1.1, 0.75, 6), (1.1, 0.75, 6), (1.6, 1.3, 1.3), (-1.6, 1.3, 1.3)], (0, 0.15, 0))
epee(q, 0, -1.3, 0.9, 3.4)
q.c(0, 0, 0, 4, 4, 8)

q = Q("vitrine", "mobilier")          # vitrine d'arme légendaire
q.b("Nacre", 0, 0, 0, 6, 4, 3)
q.b("Or", 0, 0, 3, 6.3, 4.3, 0.3)
q.b("Azur", 0, 0, 3.3, 5.6, 3.6, 0.5)
epee(q, 0, 0, 3.8, 5.4, lame="NeonT")
for x in (-2.9, 2.9):
    for y in (-1.9, 1.9):
        q.b("Or", x, y, 3.3, 0.2, 0.2, 8)
    q.b("Verre", x, 0, 3.3, 0.12, 3.6, 8)
for y in (-1.9, 1.9):
    q.b("Verre", 0, y, 3.3, 5.6, 0.12, 8)
q.b("Or", 0, 0, 11.3, 6.3, 4.3, 0.5)
q.c(0, 0, 0, 6.3, 4.3, 11.8)

q = Q("mur_boucliers", "mobilier")    # panoplie murale 20 x 24, dos au mur
q.b("Bleu", 0, -0.3, 2, 20, 0.6, 24)
for z in (1.6, 26):
    q.b("Or", 0, -0.4, z, 21, 1, 0.6)
for x, z, r_, m_ in ((0, 17, 4.4, "Rouge"), (-6.4, 8, 2.6, "Azur"), (6.4, 8, 2.6, "Azur"), (0, 6.6, 2.4, "Rouge"), (-7, 21, 2, "Rouge"), (7, 21, 2, "Rouge")):
    bouclier(q, x, -0.6, z, r_, m_)
for s in (-1, 1):
    hache(q, s * 5.5, -0.85, 12, 10, s * 35)

q = Q("coffre", "mobilier")           # coffre d'aventurier entrouvert, pièces d'or
q.b("Bois", 0, 0, 0, 5, 3.2, 2)
q.e("Bois", [(-2.5, 1.6, 2.1), (-2.5, 1.9, 4.4), (-2.5, 1.2, 4.9), (-2.5, 0.2, 4.8), (-2.5, 0.9, 2.3)], (5, 0, 0))
for x in (-2, 0, 2):
    q.b("Or", x, 0, 0, 0.4, 3.4, 2.1)
q.b("Or", 0, -1.65, 1.2, 1, 0.25, 0.9)
r = random.Random("or")
q.s("Or", 0, -0.1, 1.8, 1.4, 1.5, 0.9, 0.55)
for i in range(12):
    q.l("Or", [(0.24, 0), (0.24, 0.1)], r.uniform(-1.9, 1.9), r.uniform(-1.2, 1), 2 + r.uniform(0.1, 0.6), 6, deg=i * 20)
for i in range(3):
    q.s("Rouge", -1 + i, -0.6, 2.7, 0.28)
q.c(0, 0, 0, 5, 3.2, 3)

q = Q("tas_or", "mobilier")           # monceau de pièces, coupes et gemmes, 14 de diamètre
r = random.Random("tas")
q.l("Or", [(7, 0), (5.6, 1), (3.8, 2.6), (1.8, 4), (0.4, 4.4)], n=16)
for i in range(90):
    u, d = r.uniform(0, math.tau), r.uniform(0.5, 7.2)
    q.l("Or", [(0.4, 0), (0.4, 0.16)], d * math.cos(u), d * math.sin(u), max(0, 4.4 - 0.62 * d) + r.uniform(0, 0.25), 6)
for i in range(9):
    u, d = r.uniform(0, math.tau), r.uniform(2, 5)
    z = 4.4 - 0.62 * d
    if i % 2:
        q.l("Or", [(0.6, 0), (0.2, 0.3), (0.2, 1), (0.8, 1.6), (0.9, 2.4), (0.7, 2.4)], d * math.cos(u), d * math.sin(u), z, 8)
    else:
        q.s(("Rouge", "NeonT")[i % 4 // 2], d * math.cos(u), d * math.sin(u), z + 0.4, 0.7)
epee(q, 1.2, -0.6, 2.4, 5, incl=12)
q.c(0, 0, 0, 9, 9, 3)

q = Q("etagere_lingots", "mobilier")  # rayonnage du coffre-fort 14 x 14
for x in (-6.8, 6.8):
    q.b("Sombre", x, 0, 0, 0.6, 3, 14)
q.b("Sombre", 0, 1.4, 0, 14, 0.3, 14)
for j, z in enumerate((0.4, 3.8, 7.2, 10.6)):
    q.b("Sombre", 0, 0, z, 13.4, 3, 0.3)
    for i in range(6):
        x = -5.6 + 2.25 * i
        if (i + j) % 4 == 3:
            q.b("Azur", x, 0, z + 0.3, 1.8, 1.8, 1.6)
            q.s("NeonT", x, 0, z + 2.1, 0.45)
        else:
            for a, c_ in ((-0.45, 0), (0.45, 0), (0, 0.6)):
                q.e("Or", [(x + a - 0.42, -1.1, z + 0.3 + c_), (x + a + 0.42, -1.1, z + 0.3 + c_), (x + a + 0.3, -1.1, z + 0.85 + c_), (x + a - 0.3, -1.1, z + 0.85 + c_)], (0, 2.2, 0))
q.b("Or", 0, 0, 14, 14.4, 3.6, 0.4)
q.c(0, 0, 0, 14, 3, 14)

q = Q("porte_coffre", "mobilier")     # porte ronde de coffre-fort, ouverte ; mur de 40 x 75
for s in (-1, 1):
    pts = [(s * 20, -2, 0), (s * 20, -2, 34), (0, -2, 34), (0, -2, 26)] + [(s * 12 * math.sin(u), -2, 14 + 12 * math.cos(u)) for u in (math.pi * i / 14 for i in range(1, 10))] + [(s * 8, -2, 0)]
    q.e("Sombre", pts, (0, 4, 0))
    q.c(s * 14, 0, 0, 12, 4, 34)
    for i in range(5):
        for y in (-2.2, 2.2):
            q.s("Or", s * 17.6, y, 4 + 6.4 * i, 0.8)
for y in (-2.2, 2.2):
    q.p("Or", [(12.4 * math.sin(u), y, 14 + 12.4 * math.cos(u)) for u in (math.radians(-138 + 276 * i / 24) for i in range(25))], 0.8, 6)
q.b("Sombre", 0, 0, 34, 40, 4, 41)
for z in (34, 54, 72):
    q.b("Or", 0, 0, z, 40, 4.6, 1)
for x in (-13, 0, 13):
    etoile(q, "Or", x, -2, 45, 5.4, 0.5)
q.c(0, 0, 25, 40, 4, 50)
q.m = Matrix.Translation((14, -12, 14)) @ Matrix.Rotation(math.pi / 2, 4, "Y")   # battant
q.l("Metal", [(11, -1.4), (12, -1), (12, 1), (11, 1.4)], n=24)
q.l("Or", [(6, -1.9), (6, 1.9)], n=16)
q.l("Sombre", [(5, -2.1), (5, 2.1)], n=16)
for i in range(8):
    u = i * math.pi / 4
    q.t("Metal", (5 * math.cos(u), 5 * math.sin(u), -1.7), (13 * math.cos(u), 13 * math.sin(u), -0.2), 0.5, n=6)
q.t("Or", (0, 0, -3.6), (0, 0, 3.6), 0.5, n=8)
for i in range(3):
    u = i * math.pi / 3
    q.t("Or", (-3.4 * math.cos(u), -3.4 * math.sin(u), -3.4), (3.4 * math.cos(u), 3.4 * math.sin(u), -3.4), 0.25, n=5)
q.tr()
q.b("Metal", 14, -2.4, 4, 2, 2, 20)
q.c(14, -12, 0, 4, 22, 26)

# --- forge ----------------------------------------------------------------------------
q = Q("fourneau", "mobilier")         # grand fourneau de forge, conduit jusqu'au plafond
q.l("Sombre", [(8, 0), (8, 2), (7, 3), (7, 12), (5, 18), (2.4, 22), (2.4, 75)], n=12)
q.l("Or", [(6.6, 12), (7.6, 12.2), (7.6, 13.2), (6.4, 13.5)], n=12)
q.l("Or", [(2.2, 40), (3, 40.2), (3, 41.5), (2.2, 41.8)], n=12)
q.b("Metal", 0, -6.6, 2.6, 8, 2.4, 8)
q.b("NeonFeu", 0, -7.9, 3.6, 5.6, 0.3, 5)
for i in range(4):
    q.b("Sombre", -2.1 + 1.4 * i, -8.1, 3.4, 0.35, 0.35, 5.4)
q.b("Metal", 0, -9.4, 0, 9, 4, 2.2)
for s in (-1, 1):
    q.p("Or", [(s * 6, 0, 4), (s * 10, 0, 6), (s * 10, 0, 18), (s * 4, 0, 20)], 0.9, 7)
    q.b("NeonFeu", s * 7, 0, 5, 0.5, 2, 5)
q.k.lumiere((0, -12, 8), (255, 130, 50), 50, 2.2)
q.c(0, 0, 0, 14, 14, 22)
q.c(0, -9, 0, 9, 5, 3)

q = Q("enclume", "mobilier")
q.l("Bois", [(1.9, 0), (1.7, 1.8)], n=9)
q.b("Metal", 0, 0, 1.8, 2, 1.4, 0.5)
q.b("Metal", 0, 0, 2.3, 1.2, 1, 0.6)
q.b("Metal", 0.2, 0, 2.9, 3, 1.5, 0.7)
q.t("Metal", (-1.2, 0, 3.3), (-3, 0, 3.45), 0.55, 0.08, 7)
q.b("NeonFeu", 0.6, 0, 3.6, 2.4, 0.3, 0.16, 12)
q.t("Bois", (1, -0.6, 3.8), (2.8, -1.4, 3.9), 0.14, n=5)
q.b("Metal", 1, -0.6, 3.6, 0.7, 1.4, 0.7, 20)
q.c(0, 0, 0, 3, 2, 3.6)

q = Q("etabli", "mobilier")           # établi 14, outils, pièces d'armure
q.b("Bois", 0, 0, 3, 14, 4, 0.6)
for x in (-6.3, 0, 6.3):
    q.b("Metal", x, 0, 0, 0.8, 3.4, 3)
q.b("Bois", 0, 0.2, 0.8, 13, 3, 0.3)
q.b("Bois", 0, 1.9, 3.6, 14, 0.3, 6.4)
for i in range(8):
    x = -6 + 1.7 * i
    q.t("Bois", (x, 1.6, 6), (x, 1.6, 8.4), 0.13, n=5)
    q.b("Metal", x, 1.6, 8.2, 0.9 + 0.3 * (i % 3), 0.35, 0.5)
q.s("Metal", -4.5, 0, 4.2, 0.9, 1, 1, 0.9)
bouclier(q, 4.4, 1.5, 4.9, 1.2)
q.b("Metal", 0, -0.4, 3.6, 3.6, 0.5, 0.14, 15)
for i in range(3):
    q.b("Cuir", -4 + 3.6 * i, 0.2, 1.1, 2.4, 2, 1.4)
dos(q, 2.05, 14, 6.4, 3.6)
q.c(0, 0, 0, 14, 4, 5)

q = Q("bras_forge", "mobilier")       # bras articulé et enclume à induction
q.l("Nacre", [(4, 0), (4, 1.2), (3, 2)], n=12)
q.l("Or", [(3.1, 1.1), (4.2, 1.2), (4.2, 1.7), (3.1, 1.8)], n=12)
q.p("Nacre", [(0, 0, 2), (0, 1.5, 8), (0, 0.5, 14)], [1.8, 1.4, 1.2], 9)
q.p("Nacre", [(0, 0.5, 14), (0, -5, 16), (0, -10, 12)], [1.3, 1, 0.8], 9)
for p_, r_ in (((0, 0.5, 14), 1.8), ((0, -10, 12), 1.2), ((0, 1.5, 8), 1.7)):
    q.s("Or", *p_, r_)
q.t("Metal", (0, -10, 11), (0, -10, 8), 0.8, 0.3, 8)
q.l("Nacre", [(4, 0), (4, 2.6), (3.4, 3)], 0, -11, 0, 10)
q.l("NeonFeu", [(2.4, 2.9), (2.4, 3.3)], 0, -11, 0, 10)
q.b("Metal", 0, -11, 3.3, 5, 0.7, 0.2, 25)
q.c(0, 0, 0, 7, 7, 10)
q.c(0, -11, 0, 7, 7, 3.4)

# --- alchimie et soins ------------------------------------------------------------------
q = Q("table_alchimie", "mobilier")
q.b("Marbre", 0, 0, 3, 14, 5, 0.5)
for x in (-6, 6):
    q.b("Bois", x, 0, 0, 1.4, 4.4, 3)
r = random.Random("alchimie")
for i in range(9):
    h = r.uniform(0.8, 1.4)
    q.l(r.choice(("NeonV", "NeonT", "Or")), [(0.5 * h, 0), (0.62 * h, 0.35 * h), (0.2 * h, 0.9 * h), (0.2 * h, 1.4 * h)], -6 + 1.5 * i, r.uniform(-1.6, 1.6), 3.5, 7)
q.p("Or", [(-5.6, 0.4, 3.5), (-5.6, 0.4, 7), (-3.8, 0.4, 7.6), (-2.6, 0.4, 5.4), (-2.6, 0.4, 4.6)], 0.16, 5)
q.s("NeonT", -5.6, 0.4, 5.4, 0.9)
q.b("Papier", 3.6, -1.2, 3.5, 1.9, 1.3, 0.16, 12)
q.c(0, 0, 0, 14, 5, 3.6)

q = Q("chaudron", "mobilier")         # chaudron monumental sur estrade, hotte dorée
q.l("Marbre", [(8, 0), (8, 1), (7, 1), (7, 2), (6.4, 2)], n=16)
q.l("Sombre", [(1.6, 2.4), (4, 3.2), (4.8, 5.2), (4.3, 7.2), (4.7, 7.8), (4.2, 7.8), (3.9, 7)], n=16)
q.l("NeonV", [(4, 7), (4, 7.2)], n=16)
for i in range(6):
    u = i * math.pi / 3
    q.t("Or", (4.6 * math.cos(u), 4.6 * math.sin(u), 5.6), (5.6 * math.cos(u), 5.6 * math.sin(u), 2), 0.4, 0.3, 6)
    q.s("NeonV", 2.6 * math.cos(u + 1), 2.6 * math.sin(u + 1), 7.3 + 0.2 * i, 0.5)
q.l("Or", [(5.6, 24), (6.2, 24.4), (3, 30), (1.2, 34), (1.2, 75)], n=14)
q.k.lumiere((0, 0, 11), (140, 255, 150), 45, 1.8)
q.c(0, 0, 0, 14, 14, 2)
q.c(0, 0, 0, 9.6, 9.6, 8)

q = Q("etagere_potions", "mobilier")  # étagère 14 x 16
for x in (-6.8, 6.8):
    q.b("Bois", x, 0, 0, 0.6, 2.6, 16)
q.b("Bois", 0, 1.2, 0, 13.6, 0.3, 16)
r = random.Random("potions")
for z in (0.4, 3.6, 6.8, 10, 13):
    q.b("Bois", 0, 0, z, 13.4, 2.4, 0.3)
    x = -6
    while x < 6.2:
        h = r.uniform(0.9, 1.5)
        q.l(r.choice(("NeonV", "NeonT", "Papier", "Or", "Papier")), [(0.42 * h, 0), (0.5 * h, 0.7 * h), (0.16 * h, h), (0.2 * h, 1.4 * h)], x, r.uniform(-0.4, 0.4), z + 0.3, 6)
        x += r.uniform(1.1, 1.7)
q.b("Or", 0, 0, 16, 14, 3.2, 0.6)
dos(q, 1.35, 13.6, 16)
q.c(0, 0, 0, 14, 3, 16)

q = Q("cuve", "mobilier")             # cuve à élixir lumineuse
q.l("Nacre", [(3.6, 0), (3.6, 1.4), (3, 2)], n=12)
q.l("Verre", [(2.9, 2), (2.9, 12)], n=12)
q.l("Nacre", [(3, 12), (3.6, 12.6), (3.6, 14), (1.4, 15), (1.4, 18)], n=12)
q.l("Or", [(3.4, 1.1), (3.9, 1.2), (3.9, 1.6), (3.2, 1.8)], n=12)
q.l("Or", [(3.2, 12.2), (3.9, 12.3), (3.9, 12.7), (3.4, 12.9)], n=12)
q.l("NeonV", [(0.9, 2.2), (0.9, 11.8)], n=8)
for i in range(5):
    q.p("NeonV", [(1.2 * math.cos(u + i), 1.2 * math.sin(u + i), 3 + 1.8 * i + u * 0.5) for u in (j * 0.8 for j in range(5))], 0.22, 4)
q.c(0, 0, 0, 6.6, 6.6, 14)

q = Q("lit_soin", "mobilier")         # lit d'infirmerie et paravent
q.b("Nacre", 0, 0, 0.8, 4.4, 8, 1)
q.b("Marbre", 0, 0, 1.8, 4, 7.6, 0.4)
q.b("Azur", 0, -1, 2.2, 4.1, 5.4, 0.15)
q.b("Marbre", 0, 2.8, 2.2, 2.8, 1.4, 0.5)
q.b("Nacre", 0, 4, 0, 4.6, 0.4, 5)
q.b("NeonT", 0, 3.75, 4.2, 3.6, 0.15, 0.3)
for x in (-1.9, 1.9):
    q.b("Nacre", x, -3.6, 0, 0.35, 0.35, 0.8)
q.b("Nacre", 4.4, 2.8, 0, 2, 2, 2.8)
q.l("NeonT", [(0.4, 0), (0.45, 0.6), (0.15, 0.9), (0.15, 1.3)], 4.4, 2.6, 2.8, 7)
for i in range(3):
    q.b("Azur", -4.6, -3 + 3 * i, 0.6, 0.2, 2.9, 6.4, 14 if i % 2 else -14)
q.c(0, 0, 0, 4.6, 8.4, 2.6)

# --- savoir et commandement ------------------------------------------------------------
q = Q("bibliotheque", "mobilier")     # travée de rayonnage 20 x 30
r = random.Random("livres")
for x in (-9.5, 9.5):
    q.b("Bois", x, 0, 0, 0.9, 3, 30)
    q.b("Or", x, -1.6, 0, 0.5, 0.3, 30)
q.b("Bois", 0, 1.3, 0, 19, 0.4, 30)
q.b("Bois", 0, -0.2, 0, 20, 3.2, 1.2)
q.b("Bois", 0, -0.2, 29.4, 20, 3.8, 1)
q.b("Or", 0, -0.2, 30.4, 20, 4.2, 0.4)
for i in range(8):
    z = 1.2 + 3.5 * i
    if i:
        q.b("Bois", 0, 0, z - 0.25, 18.2, 2.4, 0.25)
    livres(q, -9, 9, 0, z, 3, r)
dos(q, 1.5, 19.6, 28.6, 1)
q.c(0, 0, 0, 20, 3.4, 30)

q = Q("echelle", "mobilier")
for x in (-1.1, 1.1):
    q.t("Bois", (x, -4, 0), (x, 0, 24), 0.22, n=6)
for i in range(12):
    q.t("Or", (-1.1, -3.8 + i * 0.33, 1.4 + 2 * i), (1.1, -3.8 + i * 0.33, 1.4 + 2 * i), 0.13, n=5)

q = Q("bureau", "mobilier")           # bureau, siège, grimoire, lampe, plans
q.b("Bois", 0, 0, 3.1, 9, 4.4, 0.45)
for x in (-3.4, 3.4):
    q.b("Bois", x, 0, 0, 1.8, 4, 3.1)
    for z in (0.5, 1.4, 2.3):
        q.b("Or", x, 2.02, z, 0.7, 0.2, 0.2)
siege(q, 0, 3.6, 0, "Azur", dos=6)
q.b("Papier", 0.4, 0.4, 3.55, 2.2, 1.5, 0.2, 6)
q.b("Papier", -2.4, -0.4, 3.55, 2.6, 1.8, 0.06, -14)
q.l("Or", [(0.6, 0), (0.12, 0.2), (0.12, 1.4)], 3.6, -1, 3.55, 7)
q.l("NeonOr", [(0.9, 1.3), (0.4, 2.1)], 3.6, -1, 3.55, 8)
livres(q, -4.2, -1.6, -1.6, 3.55, 1.4, random.Random("bureau"), 0.9, ("CuirB", "CuirV"))
q.c(0, 0, 0, 9, 4.4, 3.6)

q = Q("table_holo", "mobilier")       # grande table de guerre holographique, 26 x 16
q.b("Nacre", 0, 0, 0, 22, 12, 1)
q.b("Bleu", 0, 0, 1, 20, 10, 1.6)
q.e("Nacre", [(-13, -6, 2.6), (-11, -8, 2.6), (11, -8, 2.6), (13, -6, 2.6), (13, 6, 2.6), (11, 8, 2.6), (-11, 8, 2.6), (-13, 6, 2.6)], (0, 0, 0.8))
q.b("Or", 0, 0, 3.2, 23, 13.4, 0.28)
q.b("Bleu", 0, 0, 3.3, 22, 12.4, 0.26)
hz = {(i, j): 4.4 + 2.6 * math.exp(-((i - 7) ** 2 + (j - 7) ** 2) / 9) + 3.4 * math.exp(-((i - 16) ** 2 + (j - 5) ** 2) / 7) + 0.4 * math.sin(i * 1.3 + j)
      for i in range(23) for j in range(13)}
for i in range(0, 23, 2):
    q.p("NeonT", [(i - 11, j - 6, hz[i, j]) for j in range(13)], 0.07, 3)
for j in range(0, 13, 2):
    q.p("NeonT", [(i - 11, j - 6, hz[i, j]) for i in range(23)], 0.07, 3)
for x, y in ((-8, -3), (-1, 3), (8, 3), (1, -4)):
    q.t("NeonOr", (x, y, 4.4), (x, y, 7.4), 0.09, n=4)
    q.e("NeonOr", [(x, y, 7.4), (x, y, 6.3), (x + 1.6, y, 6.85)], (0, 0.08, 0))
for s in (-1, 1):
    q.b("NeonT", 0, s * 8.02, 2.8, 20, 0.1, 0.3)
q.k.lumiere((0, 0, 11), (120, 230, 245), 45, 1.6)
q.c(0, 0, 0, 26, 16, 3.5)

q = Q("console", "mobilier")          # poste de commandement, 3 écrans
q.b("Nacre", 0, 0, 0, 12, 3, 3)
q.b("Bleu", 0, -0.6, 3, 11.4, 3.4, 0.35, tilt=14)
for i in range(10):
    q.b("NeonT", -5 + 1.1 * i, -1.2, 3.12, 0.7, 0.6, 0.16)
for x, d in ((-4.4, 18), (0, 0), (4.4, -18)):
    y = 1.4 - abs(x) * 0.12
    q.b("Bleu", x, y, 4.6, 4.2, 0.3, 3.4, d)
    q.b("NeonT", x, y - 0.22, 4.9, 3.6, 0.12, 0.25, d)
    q.b("NeonT", x, y - 0.22, 5.6, 2.4, 0.12, 1.6, d)
    q.t("Nacre", (x, y, 3), (x, y, 4.8), 0.2, n=5)
siege(q, -2.6, -4, 180, "Azur", "Nacre")
siege(q, 2.6, -4, 180, "Azur", "Nacre")
q.c(0, 0, 0, 12, 4, 7)

q = Q("table_conseil", "mobilier")    # table annulaire du conseil et 12 sièges à haut dossier
for i in range(24):
    u, v = math.tau * i / 24, math.tau * (i + 1) / 24
    for ma, r0, r1, z, h in (("Bois", 7, 11.4, 3.1, 0.6), ("Or", 8.9, 9.3, 3.7, 0.08)):
        q.e(ma, [(r * math.cos(w), r * math.sin(w), z) for r, w in ((r0, u), (r1, u), (r1, v), (r0, v))], (0, 0, h))
    if i % 2:
        q.b("Or", 9.2 * math.cos(u), 9.2 * math.sin(u), 0, 2.4, 0.8, 3.1, math.degrees(u))
for i in range(12):
    u = i * math.pi / 6
    siege(q, 13.6 * math.cos(u), 13.6 * math.sin(u), math.degrees(u) - 90, "Azur", "Or", 7.4)
    q.b("Papier", 10.2 * math.cos(u), 10.2 * math.sin(u), 3.72, 1.2, 1.7, 0.06, math.degrees(u) + 6)
q.l("Bois", [(4, 0), (4, 1), (3, 1.4)], n=16)
q.s("NeonT", 0, 0, 7, 2.6, sub=2)
q.p("Or", [(3.6 * math.cos(u), 3.6 * math.sin(u), 7 + 1.2 * math.sin(u)) for u in (math.tau * i / 24 for i in range(25))], 0.18, 5)
q.p("Or", [(3.3 * math.cos(u), 3.3 * math.sin(u), 7 - 1.8 * math.cos(u)) for u in (math.tau * i / 24 for i in range(25))], 0.18, 5)
q.t("Or", (0, 0, 1.4), (0, 0, 4.5), 0.5, 0.2, 8)
q.k.lumiere((0, 0, 11), (190, 230, 250), 45, 1.3)
for i in range(6):
    q.c(0, 0, 0, 22.4, 5.4, 3.8, 30 * i)

q = Q("trone", "mobilier")            # siège du maître de guilde sur trois degrés
for i in range(3):
    q.b("Marbre", 0, 1.5 * i, i, 22 - 4 * i, 16 - 3 * i, 1)
    q.b("Or", 0, 3 * i - 7.95, i + 0.7, 22 - 4 * i, 0.3, 0.25)
q.b("Azur", 0, 4, 3.4, 5, 4, 2)
q.b("Or", 0, 4, 3, 5.6, 4.4, 0.6)
q.e("Marbre", [(-3.4, 6, 3), (3.4, 6, 3), (4.6, 6, 15), (1.6, 6, 21), (0, 6, 24), (-1.6, 6, 21), (-4.6, 6, 15)], (0, 0.9, 0))
q.e("Azur", [(-2.4, 5.7, 5), (2.4, 5.7, 5), (3, 5.7, 14), (0, 5.7, 18), (-3, 5.7, 14)], (0, 0.5, 0))
for s in (-1, 1):
    q.b("Or", s * 3.1, 4, 5.4, 1, 4.6, 0.6)
    q.s("Or", s * 3.1, 1.6, 5.9, 0.7)
    q.p("Or", [(s * 3.6, 6.4, 3), (s * 5.4, 7, 14), (s * 9, 7.4, 22), (s * 7, 7.4, 17), (s * 5, 7, 9)], [0.5, 0.6, 0.15, 0.4, 0.3], 6)
    q.p("Or", [(s * 3, 6.4, 14), (s * 5, 7, 22), (s * 4, 7.4, 29)], [0.5, 0.4, 0.1], 6)
q.s("NeonT", 0, 5.8, 20.4, 0.9)
for i in range(3):
    q.c(0, 1.5 * i, i, 22 - 4 * i, 16 - 3 * i, 1)
q.c(0, 6, 3, 8, 3, 16)

q = Q("globe", "mobilier")            # sphère armillaire monumentale, 18 de haut
q.l("Marbre", [(5.4, 0), (5.4, 0.8), (4.4, 1.4), (1, 2), (0.8, 6)], n=14)
q.s("Turquoise", 0, 0, 10.5, 5, sub=2)
r = random.Random("continents")
for i in range(9):
    u, v = r.uniform(0, math.tau), r.uniform(-0.9, 0.9)
    q.s("Or", 4.2 * math.cos(u) * math.cos(v), 4.2 * math.sin(u) * math.cos(v), 10.5 + 4.2 * math.sin(v), r.uniform(1, 1.7))
for a_, b_ in ((0.25, 0), (1.2, 0.8), (1.5, 2.2)):
    q.p("Or", [Matrix.Rotation(b_, 3, "Z") @ Matrix.Rotation(a_, 3, "X") @ Vector((7 * math.cos(u), 7 * math.sin(u), 0)) + Vector((0, 0, 10.5)) for u in (math.tau * i / 28 for i in range(29))], 0.26, 5)
q.t("Or", (0, 0, 3), (0, 0, 18.6), 0.25, n=6)
q.c(0, 0, 0, 9, 9, 12)

q = Q("telescope", "mobilier")
q.l("Marbre", [(4.4, 0), (4.4, 1), (2, 1.6)], n=12)
for i in range(3):
    u = i * math.tau / 3
    q.t("Bois", (3 * math.cos(u), 3 * math.sin(u), 1), (0, 0, 9), 0.4, 0.3, 6)
q.t("Or", (0, 4.4, 5.4), (0, -9, 15), 1.3, 1.9, 12)
q.t("Azur", (0, 1.4, 7.6), (0, -5, 12.2), 1.75, 2, 12)
q.t("NeonT", (0, -9, 15), (0, -9.2, 15.14), 1.7, 1.7, 12)
q.c(0, 0, 0, 7, 7, 8)

# --- entraînement ---------------------------------------------------------------------------
q = Q("arene", "mobilier")            # ring circulaire de 60 de diamètre
R = 30 / math.cos(math.pi / 16)
q.l("Sombre", [(R, 0), (R, 1.6), (R - 1, 2)], n=16, deg=11.25)
q.l("Pierre", [(R - 2, 1.9), (R - 2, 2.05)], n=16, deg=11.25)
q.l("Or", [(12, 1.9), (12, 2.09)], n=24)
q.l("Pierre", [(11, 1.9), (11, 2.13)], n=24)
q.e("Or", [(0, -8, 2.1), (2, 0, 2.1), (0, 8, 2.1), (-2, 0, 2.1)], (0, 0, 0.09))
q.e("Or", [(-8, 0, 2.1), (0, -2, 2.1), (8, 0, 2.1), (0, 2, 2.1)], (0, 0, 0.12))
for i in range(16):
    u, v = math.tau * (i + 0.5) / 16, math.tau * (i + 1.5) / 16
    x, y, x2, y2 = 28.6 * math.cos(u), 28.6 * math.sin(u), 28.6 * math.cos(v), 28.6 * math.sin(v)
    q.t("Or", (x, y, 2), (x, y, 7), 0.5, 0.35, 7)
    q.s("NeonT", x, y, 7.4, 0.6)
    if i % 4 != 3:
        for z in (3.6, 5.2):
            q.p("Rouge", [(x, y, z), ((x + x2) / 2, (y + y2) / 2, z - 0.4), (x2, y2, z)], 0.17, 5)
for i in range(8):
    q.c(0, 0, 0, 60, 60 * math.tan(math.pi / 16), 2, 22.5 * i)

q = Q("gradins", "mobilier")          # tribune de 40
for i in range(4):
    q.b("Nacre", 0, 2.5 + 5 * i, 0, 38, 5, 2 * (i + 1))
    q.b("Azur", 0, 3.6 + 5 * i, 2 * (i + 1), 34, 2.2, 0.35)
    q.b("Or", 0, 0.06 + 5 * i, 2 * (i + 1) - 0.4, 38, 0.2, 0.45)
    q.c(0, 2.5 + 5 * i, 0, 38, 5, 2 * (i + 1))

q = Q("mannequin", "mobilier")        # mannequins d'entraînement
for x, y in ((-4, 0), (4, 0), (0, 5)):
    q.l("Bois", [(1.6, 0), (1.6, 0.5), (0.3, 0.8)], x, y, 0, 8)
    q.t("Bois", (x, y, 0.5), (x, y, 5.6), 0.22, n=6)
    q.l("Cuir", [(0.6, 2.8), (1, 3.4), (1.1, 5), (0.5, 5.6)], x, y, 0, 8)
    q.t("Bois", (x - 2, y - 0.2, 4.7), (x + 2, y - 0.2, 4.7), 0.22, n=6)
    q.s("Cuir", x, y, 6.4, 0.7)
    bouclier(q, x + 1.9, y - 0.4, 4.5, 0.9, "Rouge")
    q.c(x, y, 0, 2.4, 2.4, 6)

q = Q("cible", "mobilier")
for s in (-1, 1):
    q.t("Bois", (s * 2.4, 1, 0), (0, 0, 8), 0.25, n=5)
q.t("Bois", (0, 3, 0), (0, 0.4, 7), 0.25, n=5)
for i, ma in enumerate(("Papier", "Azur", "Papier", "Rouge", "Or")):
    disque(q, ma, 0, 0.2, 4.8, 2.5 - 0.5 * i, 0.5 + 0.1 * i)
for x, z in ((0.4, 5), (-0.8, 4.2), (1.2, 5.8)):
    q.t("Bois", (x, -0.3, z), (x + 0.1, -3, z + 0.15), 0.07, n=4)
    q.b("Rouge", x + 0.1, -2.9, z, 0.4, 0.5, 0.35)
q.c(0, 0.6, 0, 5, 2.4, 7)

# --- bains ---------------------------------------------------------------------------------------
q = Q("bassin", "mobilier")           # bassin de 60 x 40, margelle à degrés, vasque jaillissante
for x in (-28, 28):
    q.b("Marbre", x, 0, 0, 4, 40, 2)
for y in (-18, 18):
    q.b("Marbre", 0, y, 0, 52, 4, 2)
q.b("Bleu", 0, 0, 0, 52, 32, 0.12)
q.b("Eau", 0, 0, 1.3, 52, 32, 0.3)
for x in (-30.8, 30.8):
    q.b("Marbre", x, 0, 0, 1.6, 43.2, 1)
for y in (-20.8, 20.8):
    q.b("Marbre", 0, y, 0, 60, 1.6, 1)
for y in (-15.9, 15.9):
    q.b("NeonT", 0, y, 0.6, 51, 0.3, 0.3)
    q.b("Or", 0, y * 1.11, 2, 55, 0.5, 0.08)
q.l("Marbre", [(4, 0), (4, 2.6), (3.4, 3), (0.9, 3.4), (0.8, 7), (3, 8), (3.2, 8.6), (2.8, 8.6)], n=16)
q.l("Eau", [(2.8, 8.3), (2.8, 8.75)], n=16)
for i in range(8):
    u = i * math.pi / 4
    q.p("Eau", [(2.9 * math.cos(u), 2.9 * math.sin(u), 8.4), (5.4 * math.cos(u), 5.4 * math.sin(u), 7.6), (6.6 * math.cos(u), 6.6 * math.sin(u), 1.5)], [0.3, 0.4, 0.6], 5)
q.s("Or", 0, 0, 9.4, 1.1)
for x in (-28, 28):
    q.c(x, 0, 0, 4, 40, 2)
for y in (-18, 18):
    q.c(0, y, 0, 52, 4, 2)
q.c(0, 0, 0, 7, 7, 8)

q = Q("cascade", "mobilier")          # mur d'eau, 20 x 40
q.b("Marbre", 0, 1, 0, 20, 2, 40)
for x in (-9, 9):
    q.b("Or", x, -0.4, 0, 1.6, 1.4, 40)
r = random.Random("cascade")
for i in range(12):
    q.b("Eau", -7.4 + 1.35 * i, -0.4 - 0.3 * (i % 2), 1.4, 1.25, 0.5, r.uniform(34, 37))
q.b("Or", 0, -1, 37, 17, 3, 1)
q.b("Marbre", 0, -4, 0, 20, 8, 1.4)
q.b("Eau", 0, -4, 1.4, 18, 6, 0.25)
q.b("NeonT", 0, -0.9, 36.4, 15, 0.4, 0.4)
q.c(0, 0, 0, 20, 3, 40)
q.c(0, -4, 0, 20, 8, 1.6)

q = Q("transat", "mobilier")          # méridienne de bain, guéridon, serviettes
q.b("Bois", 0, 0.5, 0.9, 3.2, 6, 0.3)
q.b("Marbre", 0, 0.2, 1.2, 3, 5.2, 0.5)
q.b("Marbre", 0, 3.4, 1.4, 3, 3, 0.5, tilt=40)
for x in (-1.3, 1.3):
    for y in (-2, 3):
        q.b("Bois", x, y, 0, 0.3, 0.3, 1)
q.l("Or", [(0.9, 0), (0.2, 0.2), (0.2, 1.8), (1.1, 2)], 3.2, 1.4, 0, 9)
for i in range(3):
    q.b(("Azur", "Marbre", "Azur")[i], 3.2, 1.4, 2 + 0.3 * i, 1.4, 1, 0.28)
q.c(0, 0.8, 0, 3.2, 6.6, 1.8)

# --- chambres ----------------------------------------------------------------------------------------
q = Q("lit", "mobilier")              # lit double, tête haute, chevets, malle
q.b("Bois", 0, 0, 0.5, 6, 8.4, 1)
q.b("Marbre", 0, 0, 1.5, 5.6, 8, 0.7)
q.b("Azur", 0, -1.2, 1.7, 5.9, 5.8, 0.65)
q.b("Or", 0, 1.4, 1.75, 5.95, 0.6, 0.66)
for x in (-1.4, 1.4):
    q.b("Marbre", x, 3, 2.2, 2.3, 1.4, 0.6, tilt=-12)
q.b("Bois", 0, 4.4, 0, 9, 0.6, 9)
q.b("Azur", 0, 4.05, 2.4, 6, 0.3, 5.6)
q.b("NeonOr", 0, 4.1, 8.6, 7.4, 0.3, 0.25)
for x in (-4.7, 4.7):
    q.b("Bois", x, 3.2, 0, 1.9, 1.8, 2.4)
    q.l("Or", [(0.4, 0), (0.1, 0.2), (0.1, 0.8)], x, 3.2, 2.4, 6)
    q.l("NeonOr", [(0.6, 0.8), (0.35, 1.5)], x, 3.2, 2.4, 7)
q.b("Bois", 0, -5.6, 0, 4.6, 1.9, 1.9)
for x in (-1.5, 1.5):
    q.b("Or", x, -5.6, 0, 0.35, 2.05, 2)
q.c(0, -0.6, 0, 6.2, 10.6, 2.2)
q.c(0, 4.4, 0, 11, 2, 6)

q = Q("lit_maitre", "mobilier")       # lit à baldaquin sur estrade
q.b("Marbre", 0, 0, 0, 20, 20, 1)
q.b("Azur", 0, -2, 1, 16, 14, 0.06)
q.b("Bois", 0, 2, 1, 10, 11, 1.4)
q.b("Marbre", 0, 2, 2.4, 9.4, 10.4, 0.9)
q.b("Azur", 0, 0.4, 2.8, 9.8, 7.4, 0.7)
q.b("Or", 0, 4, 2.85, 9.9, 0.8, 0.7)
for x in (-2.4, 2.4):
    q.b("Marbre", x, 6, 3.3, 3.6, 1.8, 0.9, tilt=-12)
for x in (-5.6, 5.6):
    for y in (-4, 7.8):
        q.l("Or", [(0.7, 0), (0.35, 0.8), (0.3, 14), (0.7, 15)], x, y, 1, 8)
    q.b("Azur", x, 6, 2, 0.3, 3.2, 13.6)
    q.b("Azur", x, 3.4, 8, 0.3, 2.4, 7.6)
q.b("Bois", 0, 1.9, 16, 12.6, 13.2, 0.9)
q.b("Azur", 0, 1.9, 15.4, 12, 12.6, 0.6)
q.b("Or", 0, 1.9, 16.9, 13, 13.6, 0.4)
q.b("Bois", 0, 8, 1, 11, 0.7, 13)
etoile(q, "Or", 0, 7.65, 10, 3, 0.2)
q.l("Or", [(0.1, 0), (2.4, 0), (0.6, 3), (0.1, 5)], 0, 1.9, 17.2, 8)
for x in (-8, 8):
    q.b("Bois", x, 6.6, 1, 2.6, 2.4, 2.8)
    q.l("NeonOr", [(0.7, 0.6), (0.4, 1.8)], x, 6.6, 3.8, 8)
    q.l("Or", [(0.6, 0), (0.15, 0.2), (0.15, 0.7)], x, 6.6, 3.8, 7)
q.c(0, 0, 0, 20, 20, 1)
q.c(0, 2, 1, 10, 11, 2.6)
q.c(0, 8, 1, 11, 1.2, 12)

q = Q("armoire", "mobilier")          # armoire ouverte : capes, sacoche, épée
q.b("Bois", 0, 1.6, 0, 8, 0.4, 13)
for x in (-4, 0, 4):
    q.b("Bois", x, 0, 0, 0.4, 3.4, 13)
q.b("Bois", 0, 0, 12.8, 8.8, 4, 0.7)
q.b("Bois", 0, 0, 0, 8.4, 3.4, 0.8)
q.b("Or", 0, -0.1, 13.5, 9.2, 4.3, 0.3)
q.b("Bois", 2, -1.75, 0.8, 3.7, 0.3, 12)
q.b("Azur", 2, -1.95, 2, 2.6, 0.15, 9.6)
q.s("Or", 0.6, -2.1, 6, 0.25)
q.t("Or", (-3.8, 0, 11.4), (-0.2, 0, 11.4), 0.12, n=5)
for i, ma in enumerate(("Cuir", "Azur", "Cuir")):
    q.b(ma, -3.1 + 1.1 * i, 0, 4.4, 0.7, 2.2, 6.8)
q.b("Cuir", -2.4, -0.2, 0.8, 2, 1.6, 1.5)
dos(q, 1.8, 8, 12.6)
q.c(0, 0, 0, 8.8, 4, 13.5)


# --- monstres, trophées, montures --------------------------------------------------------------------
def crane(q, x, y, z, e):
    """Crâne de dragon tourné vers -Y, longueur ~ 10 e."""
    m0 = q.m
    q.m = m0 @ Matrix.Translation((x, y, z)) @ Matrix.Scale(e, 4)
    q.s("Os", 0, 0, 0, 2.4, 1, 1.2, 0.85, sub=2)
    q.e("Os", [(-1.7, -1, 0.6), (1.7, -1, 0.6), (0.9, -7, -0.5), (-0.9, -7, -0.5)], (0, 0, -1.2))
    q.s("Os", 0, -6.6, -0.7, 1.05, 1, 1, 0.8)
    q.e("Os", [(-1.6, 0.4, -2.2), (1.6, 0.4, -2.2), (0.7, -6.4, -3.4), (-0.7, -6.4, -3.4)], (0, 0, -0.7))
    for s in (-1, 1):
        q.s("Sombre", s * 1.45, -1.7, 0.75, 0.75)
        q.s("NeonFeu", s * 1.6, -2.1, 0.8, 0.32)
        q.s("Sombre", s * 0.5, -7.3, -0.4, 0.28)
        q.p("Os", [(s * 1.3, 0.8, 1.2), (s * 2.6, 3, 2.8), (s * 3, 6, 3), (s * 2.4, 8, 4.4)], [0.75 * e, 0.6 * e, 0.4 * e, 0.08 * e], 7)
        q.p("Os", [(s * 1.9, 0.8, 0), (s * 3.4, 2.4, 0.2), (s * 3.9, 4.4, 1)], [0.5 * e, 0.35 * e, 0.05 * e], 6)
        for i in range(6):
            q.t("Os", (s * (1.4 - 0.11 * i), -1.8 - 0.85 * i, -0.75), (s * (1.35 - 0.11 * i), -1.9 - 0.85 * i, -1.9 - 0.2 * (i % 2)), 0.24 * e, 0.03 * e, 5)
            q.t("Os", (s * (1.2 - 0.1 * i), -1.9 - 0.8 * i, -2.4), (s * (1.2 - 0.1 * i), -2 - 0.8 * i, -1.5), 0.2 * e, 0.03 * e, 5)
    q.m = m0


q = Q("trophee_dragon", "decor")      # tête de dragon murale (centre à z = 14)
q.e("Bois", [(-7, 0, 14), (-5, 0, 6), (0, 0, 2.6), (5, 0, 6), (7, 0, 14), (5, 0, 22), (0, 0, 25), (-5, 0, 22)], (0, -1.2, 0))
q.e("Or", [(-6, -1.2, 14), (-4.2, -1.2, 7), (0, -1.2, 4), (4.2, -1.2, 7), (6, -1.2, 14), (4.2, -1.2, 21), (0, -1.2, 23.4), (-4.2, -1.2, 21)], (0, -0.3, 0))
crane(q, 0, -4.4, 14, 1.5)

q = Q("crane_geant", "decor")         # crâne monumental sur socle
q.l("Marbre", [(14, 0), (14, 1), (12, 1.6), (12, 4), (12.6, 4.6)], n=20)
q.l("Or", [(11.8, 2), (12.4, 2.2), (12.4, 3.2), (11.8, 3.4)], n=20)
crane(q, 0, 4, 16, 3)
for s in (-1, 1):
    q.t("Or", (s * 3, 3, 4), (s * 3, 3, 12), 0.6, n=7)
q.t("Or", (0, -10, 4), (0, -10, 7), 0.6, n=7)
q.c(0, 0, 0, 24, 24, 5)
q.c(0, -1, 5, 14, 24, 18)

q = Q("monstre_vitrine", "decor")     # bête cornue naturalisée dans une cage de verre, 18 x 13
q.b("Marbre", 0, 0, 0, 18, 13, 2)
q.b("Or", 0, 0, 2, 18.4, 13.4, 0.3)
q.b("Marbre", 0, 0, 2.3, 16, 11, 0.4)
q.s("Pelage", 0, 1.4, 9, 3.6, 1, 1.35, 0.95, sub=2)
q.s("Pelage", 0, -2, 11.4, 3, 1.1, 1, 1, sub=2)
q.s("Pelage", 0, -4.8, 12, 1.7, 1, 1.2, 0.9, sub=2)
for s in (-1, 1):
    q.p("Pelage", [(s * 2.8, -2.4, 11), (s * 4.2, -3.2, 7), (s * 3.6, -4.4, 2.8)], [1.5, 1.2, 1], 7)
    q.p("Pelage", [(s * 2, 4, 8), (s * 3, 5, 5), (s * 2.4, 4.4, 2.8)], [1.6, 1.1, 0.9], 7)
    q.p("Os", [(s * 1.2, -4.6, 13), (s * 3.4, -5, 14.6), (s * 3.8, -6.6, 16.4)], [0.6, 0.45, 0.05], 6)
    q.s("NeonFeu", s * 0.75, -6.5, 12.5, 0.26)
    for i in range(3):
        q.t("Os", (s * (3 + 0.6 * i), -5.2, 3.2), (s * (3 + 0.6 * i), -6.2, 2.7), 0.24, 0.04, 5)
    q.t("Os", (s * 0.6, -6.6, 11.2), (s * 0.6, -6.8, 12), 0.18, 0.03, 5)
for i in range(5):
    q.t("Os", (0, -2 + 1.5 * i, 13.6 - 0.35 * i), (0, -1.4 + 1.5 * i, 15.4 - 0.5 * i), 0.5, 0.05, 5)
q.s("Os", 0, -6.1, 11.2, 0.95, 1, 1.3, 0.7, sub=2)                 # mufle
q.b("Rouge", 0, -6.7, 10.5, 1.3, 1, 0.35)
for s in (-1, 1):
    q.l("Pelage", [(0.7, 0), (0.35, 0.9), (0.02, 1.7)], s * 1.5, -3.8, 13, 6)       # oreilles
    for i in range(4):
        q.t("Os", (s * (1.4 + 0.5 * i), -1.6 + 1.5 * i, 13 - 0.4 * i), (s * (2.4 + 0.5 * i), -0.8 + 1.5 * i, 14.4 - 0.4 * i), 0.36, 0.04, 5)
q.p("Pelage", [(0, 5.6, 8.6), (1.2, 7, 7.4), (3.6, 6.8, 6.2), (5.6, 5.6, 7.4)], [0.9, 0.7, 0.5, 0.2], 6)
q.s("Os", 5.7, 5.5, 7.6, 0.7)
q.b("NeonOr", 0, 0, 20.05, 14, 1, 0.22)
q.b("NeonOr", 0, -5.6, 2.6, 14, 0.5, 0.25)
q.k.lumiere((0, -3, 18), portee=22, intensite=1.6)
for x in (-8.6, 8.6):
    for y in (-6, 6):
        q.b("Or", x, y, 2.3, 0.5, 0.5, 18)
    q.b("Verre", x, 0, 2.3, 0.2, 11.6, 18)
q.b("Verre", 0, 6, 2.3, 16.8, 0.2, 18)
for x in (-5.6, 5.6):                          # face avant ouverte : cordon doré
    q.l("Or", [(0.5, 2.3), (0.15, 2.7), (0.15, 6), (0.35, 6.4)], x, -6, 0, 8)
q.p("Rouge", [(-5.6 + 1.12 * i, -6, 5.9 - 1.1 * math.sin(math.pi * i / 10)) for i in range(11)], 0.18, 5)
q.b("Or", 0, 0, 20.3, 18.4, 13.4, 0.8)
q.b("Or", 0, -6.7, 0.6, 5, 0.2, 1.1)
q.c(0, 0, 0, 18.4, 13.4, 21)


def griffon(q, corps, aile):
    """Griffon debout tourné vers -Y, 9 au garrot."""
    q.s(corps, 0, 1.6, 6.6, 2.5, 0.95, 1.7, 1, sub=2)
    q.s(aile, 0, -2, 7.6, 2.3, 1, 1.1, 1.15, sub=2)
    q.p(aile, [(0, -2.6, 8.4), (0, -4, 10.6), (0, -4.4, 12.6)], [1.8, 1.3, 1.15], 8)
    q.s(aile, 0, -4.9, 13, 1.45, 0.95, 1.15, 1, sub=2)
    q.p("Or", [(0, -6, 13), (0, -7.4, 12.9), (0, -7.9, 11.9)], [0.75, 0.5, 0.06], 6)
    for s in (-1, 1):
        q.s("NeonOr", s * 1.05, -5.7, 13.4, 0.24)
        q.t(aile, (s * 0.8, -4.2, 14), (s * 1.2, -3.4, 15.8), 0.45, 0.05, 5)
        q.p(aile, [(s * 1.4, -2.6, 6.8), (s * 1.6, -3.4, 3.6), (s * 1.6, -3, 0.7)], [1, 0.6, 0.45], 7)
        q.p(corps, [(s * 1.5, 4, 6.4), (s * 1.8, 5.6, 3.8), (s * 1.8, 4.6, 0.8)], [1.5, 0.8, 0.5], 7)
        for i in range(3):
            q.t("Or", (s * 1.6 + 0.4 * (i - 1), -3, 0.5), (s * 1.6 + 0.7 * (i - 1), -4.4, 0.1), 0.3, 0.06, 5)
            q.t("Or", (s * 1.8 + 0.4 * (i - 1), 4.4, 0.5), (s * 1.8 + 0.6 * (i - 1), 3.2, 0.1), 0.3, 0.06, 5)
        for i in range(7):      # aile repliée, plumes étagées
            f = i / 6
            x = s * (2.1 + 0.18 * (6 - i))
            q.e(aile if i % 2 else corps, [(x, -2 + f, 9.8 - 0.4 * i), (x, 0.4 + f, 11.6 - 0.6 * i), (x, 7.4 + 1.6 * f, 11.2 - 1.2 * i), (x, 3 + f, 8.4 - 0.7 * i)], (s * 0.3, 0, 0))
    q.p(corps, [(0, 5.6, 7), (0, 8, 6.6), (0, 9.4, 4.4)], [0.5, 0.3, 0.25], 6)
    q.s(aile, 0, 9.6, 3.9, 0.7, 1, 1, 1.4)
    q.b("Azur", 0, 0.6, 8.9, 2.6, 2.8, 0.7)
    q.b("Or", 0, 0.6, 9.5, 1, 3, 0.35)


q = Q("griffon", "decor")
griffon(q, "Cuir", "Papier")
q.c(0, 1, 0, 5, 11, 10)

q = Q("statue_griffon", "decor")      # statue dorée sur piédestal
q.b("Marbre", 0, 0, 0, 12, 18, 2)
q.b("Marbre", 0, 0, 2, 10, 16, 7)
q.b("Or", 0, 0, 9, 10.8, 16.8, 0.8)
q.b("Bleu", 0, -8.1, 3.4, 6, 0.3, 4)
q.tr(0, 0, 9.8)
griffon(q, "Or", "Or")
q.tr()
q.c(0, 0, 0, 12, 18, 20)

q = Q("stalle", "mobilier")           # stalle de monture, 24 x 26, ouverte sur -Y
for x in (-11.4, 11.4):
    q.b("Bois", x, 2, 0, 1, 24, 8)
    q.b("Or", x, 2, 8, 1.2, 24.4, 0.6)
    q.l("Bois", [(1.2, 0), (1, 1), (1, 15), (1.2, 16)], x, -10, 0, 8)
    q.s("NeonOr", x, -10, 17, 1)
    q.c(x, 2, 0, 1.4, 25, 9)
q.b("Bois", 0, 14, 0, 24, 1, 12)
q.b("Azur", 0, 13.3, 3, 14, 0.3, 8)
q.p("Or", [(-11.4, -10, 15), (-6, -10, 18), (0, -10, 19), (6, -10, 18), (11.4, -10, 15)], 0.6, 6)
r = random.Random("paille")
q.b("Papier", 0, 3, 0.02, 21, 20, 0.3)
for i in range(30):
    q.b("Papier", r.uniform(-9, 9), r.uniform(-6, 11), 0.3, r.uniform(2, 3.4), 0.25, 0.16, r.uniform(0, 180))
q.l("Marbre", [(2, 0), (2.4, 1.8), (2.1, 1.8), (1.8, 1.4)], -8, 10.4, 0, 10)
q.b("Papier", 7.6, 10.6, 0, 5, 3, 2.6, 4)
q.c(0, 14, 0, 24, 1.4, 12)

q = Q("sellerie", "mobilier")         # selles, harnais, malles
q.b("Bois", 0, 1.4, 0, 16, 0.6, 12)
for i, x in enumerate((-5.2, 0, 5.2)):
    for z in (3, 7.6):
        q.t("Bois", (x, 1.2, z), (x, -2, z + 0.3), 0.4, n=6)
        q.s("Cuir", x, -0.6, z + 0.6, 1.5, 1, 1.1, 0.6)
        q.b("Or", x, -1.9, z + 0.9, 1.2, 0.3, 0.8)
        q.b("Azur", x, -0.6, z - 1.2, 3.1, 1.6, 1.5)
q.b("Or", 0, 1.2, 12, 16.6, 1.2, 0.4)
for x in (-5, 4):
    q.b("Cuir", x, -1.2, 0, 4.4, 2.4, 1.6)
q.c(0, 0, 0, 16, 4, 12)

# --- décor -------------------------------------------------------------------------------------------------
q = Q("lustre", "decor")              # suspendu : platine à z = 75, couronne vers 32
q.l("Or", [(0.1, 72), (1.6, 72), (2.4, 75), (0.1, 75)], n=10)
q.t("Or", (0, 0, 40), (0, 0, 73), 0.22, n=5)
for r_, z, n_ in ((8, 34, 12), (5, 38.5, 8)):
    q.p("Or", [(r_ * math.cos(u), r_ * math.sin(u), z) for u in (math.tau * i / 24 for i in range(25))], 0.4, 5)
    for i in range(n_):
        u = math.tau * i / n_
        x, y = r_ * math.cos(u), r_ * math.sin(u)
        q.l("NeonOr", [(0.05, -2.6), (0.5, -0.8), (0.4, 0.3), (0.05, 1.3)], x, y, z, 5)
        if i % 2 == 0:
            q.t("Or", (x, y, z), (0, 0, z + 8), 0.12, n=4)
q.l("Verre", [(0.1, 28), (1.6, 31), (2.2, 34), (1.2, 38), (0.4, 41)], n=10)
q.l("NeonOr", [(0.1, 30), (0.8, 32), (0.8, 35), (0.1, 37)], n=6)
q.k.lumiere((0, 0, 30), portee=60, intensite=2.2)

q = Q("vagues_plafond", "decor")      # rubans dorés et nacrés suspendus, 40 x 60, vers z = 58
for i in range(5):
    y0 = -26 + 13 * i
    for ma, dz, w, ph in (("Or", 0, 3, 0), ("Nacre", 2.6, 5, 0.9)):
        g = [[(-20 + 40 * j / 14, y0 + dy + 3.4 * math.sin(math.tau * j / 14 + ph), 58 + dz + 2.6 * math.sin(math.tau * j / 14 + ph + i * 0.7)) for j in range(15)] for dy in (-w / 2, w / 2)]
        q.nappe(ma, g, (0, 0, -1))
        q.nappe(ma, [[(x, y, z + 0.25) for x, y, z in li] for li in g], (0, 0, 1))
    for x in (-10, 10):
        q.t("Nacre", (x, y0, 58), (x, y0, 75), 0.12, n=4)

q = Q("pilier", "decor")              # colonne-arbre de salle, du sol au plafond
q.l("Bleu", [(3.6, 0), (3.6, 2), (2.8, 3)], n=10)
q.l("Nacre", [(2.6, 2.6), (2.1, 8), (1.9, 44), (2.4, 50)], n=10)
q.l("Or", [(2.2, 49), (3, 49.6), (3, 51), (2.2, 51.6)], n=10)
q.l("Or", [(2, 8), (2.9, 8.3), (2.9, 9.3), (2, 9.6)], n=10)
for i in range(8):
    u = i * math.pi / 4
    q.p("Nacre", [(1.4 * math.cos(u), 1.4 * math.sin(u), 50), (3.4 * math.cos(u), 3.4 * math.sin(u), 62), (12 * math.cos(u), 12 * math.sin(u), 75.5)], [1, 0.8, 0.6], 6)
q.l("NeonOr", [(1.8, 30), (2.25, 30.1), (2.25, 30.7), (1.8, 30.8)], n=10)
q.c(0, 0, 0, 5.4, 5.4, 76)

q = Q("lampadaire", "decor")
q.l("Or", [(1.2, 0), (1.2, 0.3), (0.25, 0.8), (0.2, 7)], n=8)
q.p("Or", [(0, 0, 7), (0, -0.4, 9), (0, -1.6, 9.8)], [0.2, 0.18, 0.14], 5)
q.s("NeonOr", 0, -1.8, 9, 0.95, sub=2)
q.k.lumiere((0, -2, 8), portee=34, intensite=1.3)
q.c(0, 0, 0, 1.6, 1.6, 8)

for n_, ma in (("banniere_bleue", "Azur"), ("banniere_rouge", "Rouge")):
    q = Q(n_, "decor")                # bannière murale 10 x 36, bas à z = 11
    q.t("Or", (-6, -1, 47), (6, -1, 47), 0.35, n=6)
    for x in (-6, 6):
        q.s("Or", x, -1, 47, 0.7)
    q.b("Or", 0, -0.5, 46.6, 1, 1.2, 0.8)
    q.e(ma, [(-5, -0.8, 46.8), (5, -0.8, 46.8), (5, -0.8, 17), (0, -0.8, 11), (-5, -0.8, 17)], (0, -0.25, 0))
    for s in (-1, 1):
        q.e("Or", [(s * 5, -1.05, 18.2), (s * 5, -1.05, 17), (0, -1.05, 11), (0, -1.05, 12.4)], (0, -0.12, 0))
    q.tr()
    embleme(q, -1.05, 28, 0.9, 0.12)

q = Q("grande_banniere", "decor")     # étendard d'atrium 26 x 150, accroché sous une galerie (haut à z = 0)
q.t("Or", (-15, 0, -1), (15, 0, -1), 0.8, n=8)
for x in (-15, 15):
    q.s("Or", x, 0, -1, 1.6)
for x in (-9, 9):
    q.b("Or", x, 1.4, -1.6, 1, 3, 1.2)
g = [[(x, -0.4 - 1.2 * math.sin(z * 0.09) - 0.5 * math.sin(x * 0.4 + z * 0.05), z) for x in (-13, -6.5, 0, 6.5, 13)] for z in range(-1, -142, -10)]
g.append([(-13, 0, -141.5), (-6.5, 0, -146), (0, 0, -152), (6.5, 0, -146), (13, 0, -141.5)])
q.nappe("Azur", g, (0, -1, 0))
q.nappe("Azur", [[(x, y + 0.4, z) for x, y, z in li] for li in g], (0, 1, 0))
for j in (0, 4):
    q.p("Or", [(li[j][0], li[j][1] + 0.2, li[j][2]) for li in g], 0.45, 4)
embleme(q, -2.7, -84, 2.7, 0.4)
etoile(q, "Or", 0, -2.6, -32, 8, 0.4)

def cape(q, mat, z0, z1, l0, l1, y0, y1, n=12):
    """Cape plissée, deux faces, du col (z1) au bas (z0)."""
    g = []
    for i in range(7):
        f = i / 6
        li = []
        for j in range(n + 1):
            v = j / n * 2 - 1
            w = l0 + (l1 - l0) * f ** 0.8
            y = y0 + (y1 - y0) * f ** 1.3 - 0.9 * v * v * (1 - 0.3 * f) + 0.32 * f * math.sin(v * 13)
            li.append((v * w, y, z1 + (z0 - z1) * f + 0.15 * math.cos(v * 13) * f))
        g.append(li)
    q.nappe(mat, g, (0, 1, 0))
    q.nappe(mat, [[(x * 0.97, y - 0.22, z) for x, y, z in li] for li in g], (0, -1, 0))
    for j in (0, n):
        q.p(mat, [(li[j][0] * 0.985, li[j][1] - 0.11, li[j][2]) for li in g], 0.13, 4)


def visage(k, mat, m, e=1.0, barbe=False, nu=26, nv=22, plat=1.0):
    """Tête humaine sculptée, regard vers -Y, demi-hauteur 1,1 e : front, arcades, yeux, nez, lèvres, menton."""
    g = lambda v, s: math.exp(-(v / s) ** 2)

    def f(u, v):
        t = 2 * u - 1
        a = math.pi * math.copysign(abs(t) ** 1.7, t)
        b = math.pi * (v - 0.5) * 0.999
        x, y, z = math.sin(a) * math.cos(b), -math.cos(a) * math.cos(b), math.sin(b) * 1.1
        x *= 0.80 - 0.20 * max(0, -z) ** 1.3 + 0.04 * max(0, z)
        y *= 0.93
        if y < 0.2:
            X, d = abs(x), 0.0
            d += 0.27 * g(x, 0.10 + 0.05 * max(0, 0.1 - z)) * max(0, min(1, (0.30 - z) / 0.48)) ** 1.2 * (1 if z > -0.22 else max(0, 1 - (-0.22 - z) / 0.07))
            d += 0.05 * g(X - 0.12, 0.05) * g(z + 0.18, 0.06)
            d -= 0.13 * g(X - 0.29, 0.15) * g(z - 0.13, 0.10)
            d += 0.09 * g(X - 0.29, 0.085) * g(z - 0.12, 0.055)
            d += 0.08 * g(z - 0.29, 0.06) * g(X - 0.26, 0.22)
            d += 0.075 * g(x, 0.19) * (g(z + 0.405, 0.04) + 1.1 * g(z + 0.505, 0.05)) - 0.05 * g(x, 0.22) * g(z + 0.455, 0.022)
            d += 0.11 * g(x, 0.2) * g(z + 0.78, 0.13) + 0.05 * g(X - 0.44, 0.15) * g(z + 0.12, 0.15)
            if barbe:
                d += (0.16 + 0.05 * math.sin(x * 38 + z * 6)) * max(0, min(1, (-0.55 - z) / 0.15)) * g(x, 0.5)
            y -= d * min(1, (0.2 - y) * 2)
        return (x * e, y * e * plat, z * e)
    D.grille(k, mat, f, nu, nv, m)


def figure(q, pose, mat, acc):
    """Statue de héros, 16 de haut, posée à z = 0, tournée vers -Y. mat = corps, acc = armure et attributs."""
    robe = pose == "mage"
    if robe:
        q.o(mat, [(2.5, 0), (2.3, 1), (1.75, 4.5), (1.35, 8.4), (1.2, 9.2)], n=30, ey=0.85, amp=0.13, plis=10)
        for sx in (-0.8, 0.8):
            q.s(mat, sx, -2.1, 0.3, 0.6, 0.8, 1.4, 0.6, sub=2)
    else:
        for sx in (-1, 1):
            dy = -0.9 if (pose == "archere" and sx < 0) else 0.0
            q.p(mat, [(sx * 0.75, 0, 8.4), (sx * 0.95, -0.25 + dy * 0.4, 6.2), (sx * 1.0, -0.4 + dy * 0.8, 4.4), (sx * 1.05, -0.05 + dy, 2.6), (sx * 1.1, 0.05 + dy, 0.7)],
                [1.0, 0.92, 0.66, 0.68, 0.42], 10)
            q.o(acc, [(0.5, 0.6), (0.72, 2.6), (0.78, 3.4), (0.6, 3.9)], sx * 1.05, -0.12 + dy, 0, 10)
            q.s(acc, sx * 1.0, -0.75 + dy * 0.8, 4.3, 0.55, 1, 0.7, 1.1, sub=2)
            q.s(mat, sx * 1.12, -0.55 + dy, 0.38, 0.62, 0.8, 1.7, 0.65, sub=2)
        q.o(mat, [(2.0, 5.4), (1.75, 6.8), (1.4, 8.4), (1.3, 9)], n=28, ey=0.82, amp=0.12, plis=9)
        for i in range(5):
            u = math.radians(-150 + 30 * i)
            q.e(acc, [(1.95 * math.cos(u) - 0.35, 1.62 * math.sin(u), 5.9), (1.95 * math.cos(u) + 0.35, 1.62 * math.sin(u), 5.9), (1.4 * math.cos(u) + 0.35, 1.2 * math.sin(u), 8.3), (1.4 * math.cos(u) - 0.35, 1.2 * math.sin(u), 8.3)], (0.12 * math.cos(u), -0.16, 0.02))
    # buste, ceinture, pectoraux
    q.o(mat, [(1.25, 8.4), (1.2, 9.2), (1.55, 10.4), (1.95, 11.8), (1.9, 12.6), (1.2, 13.2), (0.62, 13.5), (0.55, 14.2)], n=18, ey=0.68)
    q.o(acc, [(1.32, 8.5), (1.42, 8.6), (1.42, 9.05), (1.3, 9.15)], n=18, ey=0.76)
    q.s(acc, 0, -1.05, 8.85, 0.42, 1, 0.5, 1, sub=2)
    for sx in (-1, 1):
        q.s(mat if robe else acc, sx * 0.75, -0.85, 11.8, 0.85, 1, 0.55, 0.8, sub=2)
        q.s(acc, sx * 2.05, 0, 12.5, 0.95, 1, 1, 0.8, sub=2)
        q.s(acc, sx * 2.25, 0, 12.0, 0.8, 1, 1, 0.65, sub=2)
    # tête
    visage(q.k, mat, q.m @ Matrix.Translation((0, -0.15, 15.05)), 1.0, barbe=robe)
    if robe:
        q.o(mat, [(1.35, 13.4), (1.3, 14.4), (1.18, 15.4), (0.8, 16.3), (0.1, 16.9)], 0, 0.35, 0, 16, 0.95, 0.05, 6)
        q.o(mat, [(0.15, 12.2), (0.45, 13.4), (0.6, 14.4)], 0, -0.8, 0, 10, 0.5, 0.12, 5)
    elif pose == "archere":
        q.s(mat, 0, 0.15, 15.35, 0.98, 0.9, 1, 1.05, sub=2)
        q.p(mat, [(0, 0.9, 15.6), (0.3, 1.5, 14.6), (0.2, 1.5, 12.6), (0.5, 1.7, 10.8)], [0.5, 0.55, 0.45, 0.1], 7)
        q.p(acc, [(0.86 * math.cos(u), 0.98 * math.sin(u) - 0.1, 15.6) for u in (math.tau * i / 16 for i in range(17))], 0.1, 5)
    else:
        q.o(acc, [(1.02, 14.5), (1.06, 15.3), (0.98, 15.9), (0.6, 16.4), (0.1, 16.6)], 0, 0.22, 0, 16, 0.98)
        for sx in (-1, 1):
            q.e(acc, [(sx * 0.95, -0.9, 14.2), (sx * 0.95, 0, 14.0), (sx * 0.95, 0, 15.5), (sx * 0.9, -0.9, 15.5)], (-sx * 0.14, 0, 0))
        q.p(acc, [(0, -0.75, 16.2), (0, -0.2, 17.4), (0, 0.8, 17.6), (0, 1.7, 16.4), (0, 1.8, 14.6)], [0.12, 0.34, 0.4, 0.36, 0.08], 7)

    def bras(sx, coude, main):
        q.p(mat, [(sx * 1.95, 0, 12.4), coude, main], [0.72, 0.56, 0.36], 9)
        c_, m_ = Vector(coude), Vector(main)
        q.t(acc, c_.lerp(m_, 0.3), c_.lerp(m_, 0.86), 0.62, 0.46, 9)
        q.s(mat, *main, 0.46, sub=2)
        if robe:
            q.t(mat, c_.lerp(m_, 0.1), c_.lerp(m_, 0.8), 0.6, 0.95, 10)

    def lame(base, haut, l_=0.42):
        """Épée de `base` (pointe) à `haut` (garde)."""
        a_, b_ = Vector(base), Vector(haut)
        d_ = (b_ - a_).normalized()
        c_ = Vector((1, 0, 0)) if abs(d_.x) < 0.7 else Vector((0, 0, 1))
        c_ = (c_ - d_ * c_.dot(d_)).normalized()
        nz = d_.cross(c_)
        q.e(acc, [a_ - nz * 0.07, a_ + d_ * 1 + c_ * l_ - nz * 0.07, b_ + c_ * l_ - nz * 0.07, b_ - c_ * l_ - nz * 0.07, a_ + d_ * 1 - c_ * l_ - nz * 0.07], nz * 0.14)
        q.p(acc, [b_ - c_ * 1.5 + d_ * 0.3, b_, b_ + c_ * 1.5 + d_ * 0.3], 0.2, 6)
        q.t(acc, b_, b_ + d_ * 1.9, 0.18, n=7)
        q.s(acc, *(b_ + d_ * 2.1), 0.34, sub=2)

    if pose == "glaive":
        bras(1, (3.3, -0.2, 13.6), (3.1, -0.7, 16.2))
        lame((3.1, -0.9, 24.5), (3.1, -0.7, 16.8))
        bras(-1, (-3.0, -0.4, 10.6), (-2.5, -1.7, 9.6))
        q.m, m0 = q.m @ Matrix.Translation((-2.7, -2.0, 9.4)) @ Matrix.Rotation(math.pi / 2, 4, "X"), q.m
        q.l(acc, [(2.5, 0), (2.5, 0.16), (1.9, 0.42), (0.7, 0.62), (0.5, 0.95), (0.05, 1.1)], n=20)
        q.m = m0
    elif pose == "garde":
        lame((0, -2.1, 0), (0, -2.1, 8.2), 0.5)
        bras(1, (2.7, -0.8, 10.2), (0.35, -2.1, 9.3))
        bras(-1, (-2.7, -0.8, 10.2), (-0.35, -2.1, 10))
    elif pose == "archere":
        bras(-1, (-3.0, -1.6, 12.7), (-3.4, -3.9, 13.2))
        bras(1, (3.1, 0.5, 12.8), (1.0, -0.9, 13.2))
        arc = [(-3.4 + 0.1 * abs(t_), -4.0 + 1.9 * (t_ / 5.4) ** 2, 13.2 + t_) for t_ in (-5.4, -4, -2.4, 0, 2.4, 4, 5.4)]
        q.p(acc, arc, [0.1, 0.18, 0.26, 0.3, 0.26, 0.18, 0.1], 6)
        q.p(acc, [arc[0], (1.0, -0.9, 13.2), arc[-1]], 0.05, 4)
        q.t(acc, (1.0, -0.9, 13.2), (-3.7, -5.4, 13.2), 0.08, n=5)
        q.o(acc, [(0.55, 9.4), (0.7, 13.2)], 0.9, 1.3, 0, 9)
        for i in range(4):
            q.t(acc, (0.6 + 0.2 * i, 1.3, 13), (0.5 + 0.25 * i, 1.3, 14.4), 0.07, n=4)
    else:
        q.p(acc, [(3.3, -1.6, 0), (3.2, -1.6, 9), (3.1, -1.6, 16)], 0.2, 7)
        q.p(acc, [(3.1, -1.6, 15.8), (2.2, -1.6, 17), (2.6, -1.6, 18.6), (3.8, -1.6, 18.4), (4.1, -1.6, 17.2)], [0.2, 0.24, 0.2, 0.16, 0.05], 6)
        q.s("NeonT", 3.15, -1.6, 17.3, 0.62, sub=2)
        bras(1, (3.1, -0.4, 10.6), (3.2, -1.6, 11.2))
        bras(-1, (-3.0, -0.8, 10.8), (-2.6, -2.8, 12.2))
        q.s("NeonT", -2.6, -3.0, 13.2, 0.5, sub=2)
    if not robe:
        cape(q, mat, 0.9, 12.9, 1.9, 2.9, 1.15, 2.6)
    else:
        cape(q, mat, 0.3, 12.8, 1.8, 3.1, 1.3, 2.5)


def socle(q, r_=5.2):
    """Piédestal rond sculpté : tores, cannelures, guirlande dorée ; 7 de haut."""
    q.l("Marbre", [(r_, 0), (r_, 0.8), (r_ - 0.3, 1.1), (r_ - 0.6, 1.3)], n=24)
    q.o("Bleu", [(r_ - 1.1, 1.2), (r_ - 1.1, 5.6)], n=48, amp=0.0)
    for i in range(12):
        u = i * math.pi / 6
        q.t("Marbre", ((r_ - 1.05) * math.cos(u), (r_ - 1.05) * math.sin(u), 1.4), ((r_ - 1.05) * math.cos(u), (r_ - 1.05) * math.sin(u), 5.6), 0.32, n=6)
        q.p("Or", [((r_ - 0.75) * math.cos(u + v * math.pi / 6), (r_ - 0.75) * math.sin(u + v * math.pi / 6), 4.9 - 1.1 * math.sin(math.pi * v)) for v in (0, 0.25, 0.5, 0.75, 1)], 0.2, 5)
    q.l("Or", [(r_ - 1.2, 1.2), (r_ - 0.5, 1.4), (r_ - 0.5, 1.8), (r_ - 1.2, 2)], n=24)
    q.l("Marbre", [(r_ - 1.2, 5.5), (r_ - 0.4, 6), (r_ - 0.2, 6.5), (r_ - 0.5, 7), (0.5, 7.02)], n=24)


for n_, pose in (("statue_heros", "glaive"), ("statue_garde", "garde"), ("statue_archere", "archere"), ("statue_mage", "mage")):
    q = Q(n_, "decor")
    socle(q)
    q.m = Matrix.Translation((0, 0, 7)) @ Matrix.Scale(1.25, 4)
    figure(q, pose, "Marbre", "Or")
    q.tr()
    q.c(0, 0, 0, 9, 9, 22)

q = Q("buste", "decor")               # buste de héros sur colonne, 11 de haut
q.l("Marbre", [(1.7, 0), (1.7, 0.6), (1.1, 1), (1, 5), (1.5, 5.6), (1.5, 6)], n=10)
q.l("Or", [(0.8, 6), (1, 6.1), (0.5, 6.8)], n=8)
q.s("Marbre", 0, 0, 7.8, 1.5, 1.15, 0.7, 0.8)
q.l("Marbre", [(0.5, 8.2), (0.45, 9.4)], n=7)
q.s("Marbre", 0, -0.1, 10, 0.8, 0.9, 1, 1.15, sub=2)
q.p("Or", [(0.82 * math.cos(u), 0.85 * math.sin(u) - 0.1, 10.4) for u in (math.tau * i / 12 for i in range(13))], 0.12, 4)
q.c(0, 0, 0, 3.4, 3.4, 11)

q = Q("vase", "decor")                # grand vase de porcelaine bleue et or, 9 de haut
q.l("Marbre", [(1.6, 0), (1.6, 0.8)], n=10)
q.l("Bleu", [(1, 0.8), (1.4, 1.4), (2.3, 4), (2.1, 5.6), (1, 7), (0.9, 8), (1.5, 9), (1.2, 9)], n=14)
for z, r_ in ((1.6, 1.5), (4, 2.3), (6.9, 1.05), (8.8, 1.45)):
    q.l("Or", [(r_ - 0.3, z - 0.1), (r_ + 0.14, z), (r_ + 0.14, z + 0.25), (r_ - 0.3, z + 0.35)], n=14)
for i in range(7):
    u = i * 0.9
    q.p("Feuille", [(0, 0, 8.6), (0.8 * math.cos(u), 0.8 * math.sin(u), 11), (2 * math.cos(u), 2 * math.sin(u), 12.6)], [0.14, 0.12, 0.04], 4)
    q.s("Papier", 2 * math.cos(u), 2 * math.sin(u), 12.7, 0.55)
q.c(0, 0, 0, 4, 4, 9)

q = Q("vasque", "decor")              # fontaine d'intérieur, 14 de diamètre
q.l("Marbre", [(7, 0), (7, 1.8), (6.4, 2), (6, 2), (6, 0.8)], n=20)
q.l("Eau", [(6, 1.2), (6, 1.5)], n=20)
q.l("Marbre", [(1.6, 0.4), (0.9, 1.6), (0.8, 5), (3.2, 6.2), (3.4, 6.8), (3, 6.8)], n=16)
q.l("Eau", [(3, 6.4), (3, 6.9)], n=16)
q.l("Or", [(0.6, 6.8), (0.4, 8.4), (1.1, 9.2), (0.1, 11.4)], n=8)
for i in range(8):
    u = i * math.pi / 4
    q.p("Eau", [(3.1 * math.cos(u), 3.1 * math.sin(u), 6.7), (4.3 * math.cos(u), 4.3 * math.sin(u), 6), (4.8 * math.cos(u), 4.8 * math.sin(u), 1.4)], [0.16, 0.22, 0.34], 5)
q.l("NeonT", [(5.8, 0.9), (5.95, 1), (5.95, 1.2)], n=20)
q.c(0, 0, 0, 13, 13, 2)
q.c(0, 0, 0, 5, 5, 8)

q = Q("jardiniere", "decor")          # bac de marbre, plantes tropicales
q.l("Nacre", [(2.4, 0), (3.4, 1.4), (3.2, 3.4), (3.5, 3.8), (2.8, 3.8)], n=10)
q.l("Or", [(3, 1.1), (3.6, 1.4), (3.6, 1.8), (3, 2.1)], n=10)
r = random.Random("plante")
for i in range(16):
    u, h = i * 2.4, r.uniform(4, 9)
    c, s = math.cos(u), math.sin(u)
    d = r.uniform(2.4, 5)
    q.p("Feuille", [(c * 0.3, s * 0.3, 3.6), (c * d * 0.4, s * d * 0.4, 3.8 + h * 0.7), (c * d * 0.8, s * d * 0.8, 3.8 + h * 0.9), (c * d * 1.2, s * d * 1.2, 3.8 + h * 0.7)], [0.15, 0.75, 0.6, 0.05], 4)
q.c(0, 0, 0, 6, 6, 4)

q = Q("palmier", "decor")             # palmier de 30
q.p("Bois", [(0, 0, 0), (0.6, 0, 8), (1.6, 0, 17), (3, 0, 26)], [1.5, 1, 0.85, 0.7], 8)
r = random.Random("palme")
for i in range(22):
    u = i * math.tau / 13 + r.uniform(-0.15, 0.15) + (0.24 if i > 12 else 0)
    L = r.uniform(10, 13) if i < 13 else r.uniform(6, 9)
    up = r.uniform(1, 4) if i < 13 else r.uniform(5, 8)
    c, s = math.cos(u), math.sin(u)
    ax = [(3 + c * L * f, s * L * f, 26 + up * math.sin(math.pi * f) * 1.4 - 7 * f * f) for f in (0, 0.25, 0.5, 0.75, 1)]
    lw = (0.3, 1.7, 2, 1.4, 0.05)
    for e in (-1, 1):
        g = [ax, [(x - s * w * e, y + c * w * e, z - w * 0.45) for (x, y, z), w in zip(ax, lw)]]
        q.nappe("Feuille", g, (0, 0, 1))
        q.nappe("Feuille", [[(x, y, z - 0.1) for x, y, z in li] for li in g], (0, 0, -1))
for i in range(4):
    q.s("Bois", 3 + math.cos(i * 1.6), math.sin(i * 1.6), 25, 0.7)
q.c(0, 0, 0, 2.6, 2.6, 12)

q = Q("arbre", "decor")               # arbre d'ornement en bac, 28 de haut
q.l("Nacre", [(5, 0), (5.6, 1), (5.4, 2.4), (4.8, 2.4)], n=14)
q.p("Bois", [(0, 0, 2), (0.6, 0.3, 9), (-0.3, 0.6, 15)], [1.3, 0.9, 0.7], 8)
r = random.Random("arbre")
for i in range(7):
    u = i * math.tau / 7
    x, y, z = 6 * math.cos(u), 6 * math.sin(u), 17 + 3 * r.random()
    q.p("Bois", [(0, 0.4, 12), (x * 0.55, y * 0.55, 15), (x, y, z)], [0.6, 0.42, 0.2], 6)
    q.k.blob("Feuille", None, (x, y, z + 1), r.uniform(3.2, 4.2), 0.78, 0.36, sub=2, seed=i)
    q.k.blob("Haie", None, (x * 1.25, y * 1.25, z - 1.4), r.uniform(1.9, 2.6), 0.8, 0.4, sub=2, seed=i + 20)
for i in range(5):
    u = i * math.tau / 5 + 0.4
    q.k.blob("Feuille", None, (3.6 * math.cos(u), 3.6 * math.sin(u), 23 + 1.6 * r.random()), r.uniform(3, 3.8), 0.8, 0.36, sub=2, seed=i + 7)
    q.k.blob("Haie", None, (2.4 * math.cos(u + 1), 2.4 * math.sin(u + 1), 20), 3.6, 0.8, 0.36, sub=1, seed=i + 30)
q.k.blob("Feuille", None, (0, 0, 27), 3.6, 0.85, 0.36, sub=2, seed=13)
q.c(0, 0, 0, 10, 10, 2.6)
q.c(0, 0, 0, 2.6, 2.6, 14)

q = Q("massif", "decor")              # parterre fleuri 20 x 10, bordure
q.b("Marbre", 0, 0, 0, 20, 10, 1.2)
q.b("Feuille", 0, 0, 1.2, 18.6, 8.6, 0.5)
r = random.Random("fleurs")
for i in range(16):
    x, y = r.uniform(-8.4, 8.4), r.uniform(-3.4, 3.4)
    q.k.blob("Feuille", None, (x, y, 2), r.uniform(0.9, 1.7), 0.9, sub=1, seed=i)
    q.s(("Rouge", "Papier")[i % 2], x, y - 0.4, 3.2 + r.uniform(0, 0.8), 0.5)
    q.s(("Rouge", "Papier")[i % 2], x + 0.9, y + 0.6, 2.8 + r.uniform(0, 0.6), 0.42)
q.c(0, 0, 0, 20, 10, 1.7)


def bocal(q, L, P, z0, h, dos=False, n=22):
    """Intérieur d'aquarium : eau, poissons et coraux près des vitres."""
    q.b("Eau", 0, 0, z0, L, P, h)
    r = random.Random(f"poissons{L}")
    faces = (-1,) if dos else (-1, 1)
    for i in range(n):
        e = r.uniform(0.5, 1.1)
        x, y, z = r.uniform(-L / 2 + 4, L / 2 - 4), faces[i % len(faces)] * (P / 2 + 0.1), z0 + r.uniform(0.2, 0.9) * h
        s = r.choice((-1, 1))
        ma = ("Or", "Rouge", "Papier")[i % 3]
        q.s(ma, x, y, z, e, 1.7, 0.45, 0.9)
        q.e(ma, [(x - s * 1.5 * e, y, z), (x - s * 2.8 * e, y, z + 0.9 * e), (x - s * 2.8 * e, y, z - 0.9 * e)], (0, 0.15, 0))
    for i in range(int(L / 3.4)):
        x, y = -L / 2 + 2 + 3.4 * i, faces[i % len(faces)] * P / 2
        a = r.uniform(0.15, 0.42) * h
        if i % 3:
            q.p("Rouge", [(x, y, z0), (x + 0.8, y, z0 + a * 0.5), (x - 0.4, y, z0 + a)], [0.6, 0.45, 0.15], 5)
            q.p("Papier", [(x + 0.6, y, z0), (x + 2, y, z0 + a * 0.8)], [0.4, 0.12], 5)
        else:
            q.s("Papier", x, y, z0 + 0.6, 1.8, 1.2, 0.5, 0.8)


q = Q("aquarium", "decor")            # aquarium libre 52 x 12 x 28
q.b("Bleu", 0, 0, 0, 52, 12, 3)
q.b("Or", 0, 0, 3, 52.6, 12.6, 0.6)
q.b("Bleu", 0, 0, 25, 52, 12, 3)
q.b("Or", 0, 0, 24.4, 52.6, 12.6, 0.6)
bocal(q, 49, 9, 3.6, 20.8)
for x in (-25.4, 25.4):
    for y in (-5.4, 5.4):
        q.b("Or", x, y, 3.6, 1, 1, 21)
q.k.lumiere((0, -9, 14), (90, 210, 230), 50, 1.4)
q.c(0, 0, 0, 52, 12, 28)

# --- œuvres murales : dos au mur (y = 0), saillie vers -Y ------------------------------------------------
q = Q("aquarium_mural", "decor")      # 32 x 30, bas à z = 4
q.b("Bleu", 0, -1.6, 1, 34, 3.2, 3)
q.b("Bleu", 0, -1.6, 32, 34, 3.2, 3)
for z in (4, 31.4):
    q.b("Or", 0, -1.7, z, 34.4, 3.6, 0.6)
for x in (-16.4, 16.4):
    q.b("Or", x, -1.7, 1, 1.2, 3.6, 34)
q.tr(0, -1.5, 0)
bocal(q, 31.6, 2.4, 4.6, 26.8, True, 18)
q.tr()


def cadre(q, L, z0, h, fond, e=1.4):
    """Cadre doré : doucine, gorge, perles d'angle et palmettes au centre des côtés."""
    k = q.k
    D.boite(k, fond, (0, -.3, z0 + h / 2), (L + .4, .6, h + .4), 0, m=q.m)
    f = q.m @ Matrix.Translation((0, 0, z0 + h / 2)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    a, b = L / 2, h / 2
    D.moulure(k, "Cisele", [(e * 1.15, 0), (e * 1.15, .7), (e * .95, 1.25), (e * .7, 1.35), (e * .5, .95), (e * .3, 1.0), (e * .12, .75), (0, .55)], [(-a, -b, 0), (a, -b, 0), (a, b, 0), (-a, b, 0)], True, f)
    for sx in (-1, 1):
        for sy in (-1, 1):
            D.tour(k, "Cisele", [(e * .95, .9), (e * .95, 1.3), (e * .5, 1.6), (e * .4, 1.45), (.001, 1.9)], 12, f @ Matrix.Translation((sx * (a + e * .55), sy * (b + e * .55), 0)), lambda t, u, z: .8 + .2 * abs(math.cos(3 * t)) if u < .5 else 1, bouchons=False)


def fauteuil_ilot(q, x, y, deg, ma="Bleu"):
    m0 = q.m.copy()
    q.m = q.m @ Matrix.Translation((x, y, 0)) @ Matrix.Rotation(math.radians(deg), 4, "Z")
    q.b("Bois", 0, 0, 0, 3.6, 3.4, 0.5)
    q.b(ma, 0, -0.1, 0.5, 3.4, 3.2, 1.5)
    q.b(ma, 0, 1.5, 0.5, 3.6, 0.8, 4.4)
    for sx in (-1, 1):
        q.b(ma, sx * 1.75, 0, 0.5, 0.7, 3.4, 2.7)
    q.b("Or", 0, 1.5, 4.9, 3.8, 1, 0.25)
    q.m = m0


q = Q("ilot_salon", "mobilier")       # tapis rond, quatre fauteuils, guéridon et lampe
q.l("Rouge", [(11, 0.02), (11, 0.14)], n=24)
q.p("Or", [(10 * math.cos(u), 10 * math.sin(u), 0.14) for u in (math.tau * i / 24 for i in range(25))], 0.18, 4)
for i in range(4):
    u = math.radians(45 + 90 * i)
    fauteuil_ilot(q, 6.6 * math.cos(u), 6.6 * math.sin(u), math.degrees(u) - 90)
q.l("Marbre", [(1.6, 0.1), (0.5, 0.6), (0.5, 2.4), (2.8, 2.7), (2.8, 3)], n=12)
q.l("Or", [(0.6, 3), (0.2, 3.4), (0.2, 5.4)], n=8)
q.l("NeonOr", [(1.2, 5.2), (0.7, 6.6)], n=10)
for x, y, ma in ((-1.6, 0.8, "Papier"), (1.5, -1, "Turquoise")):
    q.b(ma, x, y, 3, 1.1, 0.8, 0.3, 30)
q.c(0, 0, 0, 5, 5, 3)
for i in range(4):
    u = math.radians(45 + 90 * i)
    q.c(6.6 * math.cos(u), 6.6 * math.sin(u), 0, 4, 4, 4, 45)

q = Q("ilot_expo", "mobilier")        # quatre vitrines basses autour d'une stèle
q.b("Bleu", 0, 0, 0.02, 24, 18, 0.1)
for y in (-8.4, 8.4):
    q.b("Or", 0, y, 0.12, 23, 0.4, 0.06)
q.b("Marbre", 0, 0, 0.1, 5, 5, 3)
q.b("Or", 0, 0, 3.1, 5.4, 5.4, 0.3)
for (r0, z0), (r1, z1) in (((0.05, 3.6), (1.5, 6.4)), ((1.5, 6.4), (0.05, 11))):       # grand cristal brut
    for i in range(6):
        u, w_ = math.tau * i / 6, math.tau * (i + 1) / 6
        q.e("Turquoise" if i % 2 else "NeonT", [(r0 * math.cos(u), r0 * math.sin(u), z0), (r0 * math.cos(w_), r0 * math.sin(w_), z0), (r1 * math.cos(w_), r1 * math.sin(w_), z1), (r1 * math.cos(u), r1 * math.sin(u), z1)],
            (-0.05 * math.cos((u + w_) / 2), -0.05 * math.sin((u + w_) / 2), 0))
for i, (x, y) in enumerate(((-8, -5), (8, -5), (8, 5), (-8, 5))):
    q.b("Bois", x, y, 0.1, 6, 3.6, 2.7)
    q.b("Or", x, y, 2.8, 6.3, 3.9, 0.25)
    q.b("Azur", x, y, 3.05, 5.6, 3.2, 0.12)
    q.b("Verre", x, y, 3.1, 5.8, 3.4, 1.7)
    for j in range(3):
        q.s(("Or", "Rouge", "Os")[(i + j) % 3], x - 1.7 + 1.7 * j, y, 3.7, 0.55)
    q.c(x, y, 0, 6.3, 3.9, 4.8)
q.c(0, 0, 0, 5.4, 5.4, 9)

q = Q("ilot_jardin", "mobilier")      # banquette circulaire autour d'un bac planté
q.l("Nacre", [(4.6, 0), (4.6, 2.6), (4.2, 2.8)], n=16)
q.l("Haie", [(4.1, 2.7), (3.4, 3.4), (0.1, 3.8)], n=12)
for i in range(7):
    u = math.tau * i / 7
    q.s("Feuille" if i % 2 else "Haie", 2.4 * math.cos(u), 2.4 * math.sin(u), 4.6, 1.5, 1, 1, 1.2)
q.p("Bois", [(0, 0, 3), (0.4, 0.2, 8), (0, 0, 12)], [0.7, 0.5, 0.3], 7)
for i in range(8):
    u, h_ = math.tau * i / 8, 12 + 1.6 * (i % 3)
    q.s("Feuille" if i % 3 else "Haie", 2.6 * math.cos(u), 2.6 * math.sin(u), h_, 2.3, 1, 1, 0.8)
q.s("Feuille", 0, 0, 16.4, 2.8)
for i in range(12):
    u = math.tau * i / 12
    if i % 3 == 0:
        continue
    q.b("Azur", 6.8 * math.cos(u), 6.8 * math.sin(u), 1.6, 3.3, 2.6, 0.7, math.degrees(u) + 90)
    q.b("Bois", 6.8 * math.cos(u), 6.8 * math.sin(u), 0, 3, 2, 1.6, math.degrees(u) + 90)
    q.b("Azur", 5.5 * math.cos(u), 5.5 * math.sin(u), 2.3, 2.8, 0.5, 2.6, math.degrees(u) + 90)
q.c(0, 0, 0, 10, 10, 6)

q = Q("muret_plante", "mobilier")    # muret-jardinière 24 x 6, bas-relief sur les deux faces
q.b("Nacre", 0, 0, 0, 24, 2.4, 5)
q.b("Or", 0, 0, 0, 24.4, 2.8, 0.5)
q.b("Or", 0, 0, 5, 24.4, 3, 0.35)
for sy in (-1, 1):
    for i in range(5):
        x = -9.2 + 4.6 * i
        q.b("Bleu", x, sy * 1.22, 0.9, 4, 0.12, 3.7)
        q.e("Or", [(x, sy * 1.28, 1.3), (x + 1.3, sy * 1.28, 2.75), (x, sy * 1.28, 4.2), (x - 1.3, sy * 1.28, 2.75)], (0, sy * 0.14, 0))
for i in range(12):
    q.s("Haie" if i % 2 else "Feuille", -10.4 + 1.9 * i, 0, 5.6, 1.3, 1, 0.9, 1 + 0.3 * (i % 3))
q.c(0, 0, 0, 24.4, 3, 6.5)

q = Q("fresque_cristal", "decor")      # 34 x 40 : la montagne aux cristaux, au-dessus d'une mer déchaînée
cadre(q, 34, 8, 40, "Bleu")
disque(q, "Or", 8, -0.6, 38, 5, 0.2, 20)
for i in range(12):
    u = i * math.pi / 6
    q.e("Or", [(8 + 6 * math.cos(u - 0.1), -0.6, 38 + 6 * math.sin(u - 0.1)), (8 + 6 * math.cos(u + 0.1), -0.6, 38 + 6 * math.sin(u + 0.1)), (8 + 8.6 * math.cos(u), -0.6, 38 + 8.6 * math.sin(u))], (0, -0.2, 0))
for x0, x1, xs, h, ma, ep in ((-16, 3, -9, 17, "Acier", 0.5), (0, 16, 10, 12, "Acier", 0.6), (-11, 11, -1, 14, "Sombre", 0.8)):
    q.e(ma, [(x0, -0.5, 20), (x1, -0.5, 20), (xs + 2, -0.5, 20 + h * 0.8), (xs, -0.5, 20 + h)], (0, -ep, 0))
    q.e("Papier", [(xs - (xs - x0) * 0.3, -0.5, 20 + h * 0.7), (xs, -0.5, 20 + h * 0.62), (xs + 3, -0.5, 20 + h * 0.7), (xs + 2, -0.5, 20 + h * 0.82), (xs, -0.5, 20 + h + 0.2)], (0, -ep - 0.2, 0))
for x, h, inc in ((-5, 9, -0.35), (-2.6, 13, -0.1), (0.4, 10, 0.18), (3, 7, 0.45)):         # bouquet de cristaux
    for sx, ma in ((-1, "Turquoise"), (1, "NeonT")):
        q.e(ma, [(x, -1.2, 21), (x + sx * 1.3, -1.2, 22), (x + inc * h + sx * 1.2, -1.2, 20 + h * 0.75), (x + inc * h * 1.2, -1.2, 21 + h)], (0, -0.5, 0))
for j, (ma, z, a, ep) in enumerate((("Azur", 21, 1.6, 0.9), ("Papier", 17.6, 1.3, 1.1), ("Azur", 16.4, 1.8, 1.3), ("Papier", 12.6, 1.3, 1.5), ("Azur", 11.6, 1.6, 1.7))):
    xs = [-17 + 34 * i / 24 for i in range(25)]
    q.e(ma, [(-17, -0.5, 8)] + [(17, -0.5, 8)] + [(x, -0.5, z + a * math.sin(x * 0.75 + j * 1.4)) for x in reversed(xs)], (0, -ep, 0))

q = Q("fresque_dragon", "decor")      # 34 x 40 : bas-relief doré, le héros face au dragon
cadre(q, 34, 8, 40, "Rouge")
corps = [(-13 + 1.2 * i, -1, 22 + 7 * math.sin(i * 0.42) + 0.5 * i) for i in range(20)]
q.p("Or", corps, [0.3 + 1.7 * math.sin(math.pi * min(1, (i + 1) / 19)) for i in range(20)], 7)
hx, _, hz_ = corps[-1]
q.e("Or", [(hx - 2, -0.6, hz_ - 1.4), (hx + 2, -0.6, hz_ - 3.6), (hx + 1.6, -0.6, hz_ - 1), (hx + 4, -0.6, hz_ + 1), (hx + 1, -0.6, hz_ + 2), (hx - 1, -0.6, hz_ + 4.4), (hx - 2, -0.6, hz_ + 1.6)], (0, -1.6, 0))
for i in range(5):
    a = math.radians(60 + 24 * i)
    q.e("Or", [(-1, -0.6, 30), (-1 + 15 * math.cos(a) - 1.5, -0.6, 30 + 15 * math.sin(a)), (-1 + 13 * math.cos(a + 0.36), -0.6, 30 + 12 * math.sin(a + 0.36))], (0, -0.5 - 0.12 * i, 0))
q.e("Or", [(-17, -0.5, 8), (17, -0.5, 8), (17, -0.5, 11), (9, -0.5, 13), (2, -0.5, 10.6), (-8, -0.5, 14), (-17, -0.5, 11.5)], (0, -1, 0))
q.e("Papier", [(6, -1, 12), (8.4, -1, 12), (8.2, -1, 18), (6.2, -1, 18)], (0, -0.8, 0))
q.s("Papier", 7.2, -1.4, 19.2, 1.1)
q.e("Papier", [(7.6, -1.6, 17), (8.2, -1.6, 16.6), (12, -1.6, 22.6), (11.6, -1.6, 22.8)], (0, -0.4, 0))
q.e("Papier", [(6.2, -1, 18), (3, -1, 12.6), (6, -1, 12)], (0, -0.5, 0))
disque(q, "Papier", 5.8, -1.7, 15.6, 1.6, 0.4)
etoile(q, "Or", -12, -0.6, 43, 3, 0.4)
etoile(q, "Or", 13, -0.6, 44, 2, 0.4)

q = Q("fresque_cite", "decor")        # 34 x 40 : la tour sur son île, lever de lune
cadre(q, 34, 8, 40, "Azur")
disque(q, "Papier", -8, -0.6, 38, 4.6, 0.25, 20)
r = random.Random("etoiles")
for i in range(12):
    etoile(q, "Or", r.uniform(-15, 15), -0.6, r.uniform(32, 46), r.uniform(0.5, 1.1), 0.2, 4)
for x, h, w in ((-14, 7, 3), (-10.5, 11, 3), (-6.4, 8, 4), (9, 9, 4), (13, 12, 3), (15.6, 7, 2.4)):
    q.b("Marbre", x, -0.9, 16, w, 0.7, h)
    q.e("Or", [(x - w / 2 - 0.2, -0.6, 16 + h), (x + w / 2 + 0.2, -0.6, 16 + h), (x, -0.6, 19 + h)], (0, -0.8, 0))
q.e("Marbre", [(1, -0.6, 15), (7, -0.6, 15), (9.4, -0.6, 27), (6, -0.6, 45), (3.4, -0.6, 30)], (0, -1.3, 0))
q.e("Bleu", [(2.4, -1.9, 16), (6, -1.9, 16), (7.6, -1.9, 27), (5.9, -1.9, 41), (4.4, -1.9, 30)], (0, -0.2, 0))
q.e("Marbre", [(-5, -0.6, 15), (0, -0.6, 15), (1, -0.6, 28), (-3, -0.6, 38), (-6.6, -0.6, 26)], (0, -1.1, 0))
q.e("Bleu", [(-4, -1.7, 16), (-1, -1.7, 16), (-0.2, -1.7, 27), (-2.9, -1.7, 34), (-5.2, -1.7, 26)], (0, -0.2, 0))
q.p("Or", [(1.6 + 3.4 * math.cos(u), -1.4, 39 + 3.4 * math.sin(u)) for u in (math.tau * i / 16 for i in range(17))], 0.35, 5)
q.e("Marbre", [(-17, -0.5, 13), (17, -0.5, 13), (12, -0.5, 16.4), (-12, -0.5, 16.4)], (0, -1, 0))
for j in range(3):
    q.b("Or", (-3, 4, 0)[j], -0.85, 9 + 1.5 * j, (22, 18, 26)[j], 0.5, 0.35)

q = Q("bas_relief_or", "decor")       # 34 x 40 : grande rose des vents dorée sur nacre
cadre(q, 34, 8, 40, "Turquoise")
etoile(q, "Or", 0, -0.6, 28, 15, 1, 16, 0.3)
etoile(q, "Marbre", 0, -1.6, 28, 9, 0.6, 8)
for r_ in (12.4, 15.6):
    q.p("Or", [(r_ * math.cos(u), -0.9, 28 + r_ * math.sin(u)) for u in (math.tau * i / 40 for i in range(41))], 0.45, 5)
q.s("Or", 0, -2.2, 28, 2, 1, 0.5, 1, sub=2)
for sx in (-1, 1):
    for sz in (-1, 1):
        for i in range(4):
            q.p("Or", [(sx * 16.4, -0.8, 28 + sz * (19 - 2 * i)), (sx * (13 - i), -1, 28 + sz * (17.6 - i)), (sx * (15 - 2.4 * i), -0.8, 28 + sz * 19.4)], 0.32, 4)

q = Q("tapisserie", "decor")          # 24 x 42 : arbre de vie brodé
q.t("Or", (-14, -1, 51), (14, -1, 51), 0.6, n=7)
for x in (-14, 14):
    q.s("Or", x, -1, 51, 1.2)
q.b("Rouge", 0, -0.7, 9, 24, 0.5, 42)
for x in (-11, 11):
    q.b("Or", x, -1, 9, 0.7, 0.2, 42)
for z in (10, 48.5):
    q.b("Or", 0, -1, z, 22.6, 0.2, 0.7)
q.p("Or", [(0, -1, 13), (0.6, -1, 20), (-0.4, -1, 28), (0, -1, 40)], [1.3, 0.9, 0.6, 0.2], 5)
r = random.Random("tapisserie")
for i in range(12):
    s = (-1) ** i
    z = 20 + 1.6 * i
    l_ = 8.6 - 0.42 * i
    q.p("Or", [(0, -1, z), (s * l_ * 0.6, -1, z + 2), (s * l_, -1, z + 5)], [0.35, 0.25, 0.1], 4)
    for j in range(3):
        q.s("Papier", s * l_ * (0.5 + 0.25 * j), -1.1, z + 1.6 + 1.8 * j, 0.9, 1, 0.3, 1.4)
for i in range(13):
    q.b("Or", -11.4 + 1.9 * i, -0.8, 7, 0.4, 0.3, 2)

for n_, robe, fond in (("portrait_a", "Rouge", "Bleu"), ("portrait_b", "Azur", "Cuir")):
    q = Q(n_, "decor")                # portrait en pied, cadre 14 x 22, bas à z = 8
    cadre(q, 14, 8, 22, fond, 1)
    q.e(robe, [(-4.6, -0.6, 8), (4.6, -0.6, 8), (3, -0.6, 17), (2.4, -0.6, 20.4), (-2.4, -0.6, 20.4), (-3, -0.6, 17)], (0, -0.5, 0))
    q.b("Or", 0, -1.15, 14.4, 5.6, 0.3, 0.7)
    for x in (-2.4, 2.4):
        q.s("Or", x, -1.1, 20, 1, 1.1, 0.4, 0.8)
    visage(q.k, "Peau", Matrix.Translation((0, -0.7, 23)), 1.7, barbe=n_ == "portrait_a", nu=20, nv=18, plat=0.8)
    if n_ == "portrait_a":
        q.e("Papier", [(-1.2, -1.5, 22.4), (1.2, -1.5, 22.4), (0, -1.5, 18.6)], (0, -0.2, 0))
        q.e("Or", [(-1.7, -1.1, 24.2), (1.7, -1.1, 24.2), (2, -1.1, 26), (1, -1.1, 25), (0, -1.1, 26.4), (-1, -1.1, 25), (-2, -1.1, 26)], (0, -0.4, 0))
    else:
        q.s("Or", 0, -0.9, 24, 1.9, 1, 0.3, 0.8, sub=2)
        q.p("Or", [(1.6, -1.1, 24), (2.4, -1.1, 21), (2, -1.1, 17)], [0.7, 0.6, 0.15], 5)
    epee(q, 3.4, -1.3, 9, 8, incl=-6)
    q.b("Or", 0, -0.7, 5, 6, 0.4, 1.4)

q = Q("niche", "decor")               # niche à statue dorée 16 x 40
q.b("Marbre", 0, -2.2, 0, 17, 4.4, 4.6)
for x in (-7, 7):
    q.l("Marbre", [(1.1, 4), (0.9, 5), (0.8, 27), (1.3, 28.4)], x, -1.6, 0, 9)
    q.l("Or", [(0.7, 28), (1.5, 28.4), (1.5, 29.4), (0.7, 29.6)], x, -1.6, 0, 9)
q.b("Bleu", 0, -0.25, 4, 13, 0.5, 26)
q.e("Marbre", [(-9, 0, 29.6), (9, 0, 29.6), (0, 0, 38)], (0, -3, 0))
q.e("Or", [(-5, -3, 30.8), (5, -3, 30.8), (0, -3, 35.6)], (0, -0.4, 0))
q.m = Matrix.Translation((0, -1.3, 4.6)) @ Matrix.Scale(1.05, 4)
figure(q, "garde", "Or", "Or")
q.tr()
q.b("NeonOr", 0, -0.7, 28.6, 11, 0.5, 0.4)
q.c(0, -1.4, 0, 17, 2.8, 12)

q = Q("carte_murale", "decor")        # 34 x 40 : carte du royaume en relief
cadre(q, 34, 8, 40, "Turquoise")
r = random.Random("carte")
for cx, cz, ra in ((-7, 34, 8), (6, 22, 9), (9, 41, 4), (-11, 16, 4.4)):
    q.e("Papier", [(cx + ra * r.uniform(0.75, 1.15) * math.cos(u), -0.6, max(9, min(47, cz + ra * r.uniform(0.7, 1.05) * math.sin(u)))) for u in (math.tau * i / 16 for i in range(16))], (0, -0.5, 0))
for i in range(14):
    x, z = r.choice(((-7, 34), (6, 22)))
    x, z = x + r.uniform(-4.6, 4.6), z + r.uniform(-4, 4)
    q.l("Bois", [(1, 0), (0.05, 1.5)], x, -1.1, z, 4)
q.p("Rouge", [(-12, -1.3, 17), (-8, -1.3, 24), (-6, -1.3, 32), (2, -1.3, 30), (6, -1.3, 22), (9, -1.3, 40)], 0.3, 4)
for x, z in ((-12, 17), (-6, 32), (6, 22), (9, 40)):
    q.s("Rouge", x, -1.5, z, 0.9)
etoile(q, "Or", 12, -0.6, 14, 4, 0.4)
for i in range(1, 5):
    q.b("Or", 0, -0.62, 8 + 8 * i, 34, 0.12, 0.14)
    q.b("Or", -17 + 6.8 * i, -0.62, 8, 0.14, 0.12, 40)

q = Q("fontaine", "decor")            # fontaine centrale, 60 de diamètre, 40 de haut
q.l("Marbre", [(30, 0), (30, 2.4), (29, 2.8), (26.5, 2.8), (26.5, 0.6)], n=32)
q.l("Bleu", [(26.4, 0.4), (26.4, 0.7)], n=32)
q.l("Eau", [(26.5, 1.8), (26.5, 2.1)], n=32)
q.l("Marbre", [(5, 0), (4, 3), (2.6, 6), (2.6, 10), (12, 13), (12.6, 14), (11.6, 14), (11, 13.4)], n=24)
q.l("Eau", [(11.4, 13.4), (11.4, 14.1)], n=24)
q.l("Or", [(12, 13.4), (13.2, 13.7), (12.5, 14.3)], n=24)
q.l("Marbre", [(2, 13), (1.6, 20), (6, 22), (6.4, 22.7), (5.6, 22.7)], n=18)
q.l("Eau", [(5.6, 22.3), (5.6, 22.8)], n=18)
q.l("Or", [(1.4, 22), (1, 27), (2.6, 30), (1, 33), (0.1, 40)], n=10)
for i in range(16):
    u = math.tau * i / 16
    c, s = math.cos(u), math.sin(u)
    q.p("Eau", [(12 * c, 12 * s, 13.8), (16 * c, 16 * s, 12.4), (18.4 * c, 18.4 * s, 2)], [0.35, 0.5, 0.8], 5)
    if i % 2:
        q.p("Eau", [(6 * c, 6 * s, 22.4), (8.4 * c, 8.4 * s, 21.4), (9.6 * c, 9.6 * s, 13.8)], [0.3, 0.4, 0.6], 5)
        q.p("Eau", [(24.4 * c, 24.4 * s, 3), (21 * c, 21 * s, 14), (15 * c, 15 * s, 19), (9.4 * c, 9.4 * s, 14)], [0.3, 0.35, 0.4, 0.5], 5)
        q.l("Or", [(1, 0), (0.8, 1), (0.3, 1.6)], 24.4 * c, 24.4 * s, 2, 7)
    q.b("NeonT", 26.2 * c, 26.2 * s, 1.2, 0.5, 5, 0.4, math.degrees(u))
q.k.lumiere((0, 0, 44), (150, 230, 245), 60, 2)
q.k.lumiere((0, -20, 8), (120, 225, 240), 45, 1.4)
for d in (0, 45, 90, 135):
    q.c(0, 0, 0, 58, 24, 2.9, d)
q.c(0, 0, 0, 8, 8, 14)

q = Q("table_resto", "mobilier")      # table dressée pour 4, nappe blanche
q.l("Marbre", [(3.7, 0.5), (3.4, 3.4), (3.4, 3.6)], n=14)
q.l("Or", [(3.3, 3.3), (3.55, 3.35), (3.3, 3.42)], n=14)
for i in range(4):
    u = i * math.pi / 2 + math.pi / 4
    siege(q, 5 * math.sin(u), -5 * math.cos(u), 180 + math.degrees(u), "Azur", "Or")
    q.l("Or", [(0.8, 0), (0.8, 0.06)], 2.3 * math.sin(u), -2.3 * math.cos(u), 3.6, 9)
    chope(q, 2.4 * math.sin(u + 0.45), -2.4 * math.cos(u + 0.45), 3.6)
q.l("NeonOr", [(0.3, 0), (0.2, 1.2), (0.03, 1.6)], 0, 0, 3.6, 6)
q.c(0, 0, 0, 6.6, 6.6, 3.6)

q = Q("piano", "mobilier")            # piano à queue sur podium
q.l("Marbre", [(11, 0), (11, 1), (10.6, 1.2)], n=20)
pts = [(-4, -4), (4, -4), (4, 0), (2.6, 2.4), (1.4, 5.6), (-1, 7), (-3.4, 6.4), (-4, 4.6)]
q.e("Sombre", [(x, y, 4) for x, y in pts], (0, 0, 1.6))
q.e("Or", [(x * 0.9, y * 0.9 + 0.2, 5.55) for x, y in pts], (0, 0, 0.12))
q.e("Sombre", [(-4, -1.8, 5.8), (-4, 5.6, 5.8), (2.4, 5.6, 10), (3.4, -1.8, 10.6)], (-0.15, 0, 0.3))
q.b("Papier", 0, -4.4, 4.4, 6.8, 1.4, 0.4)
q.b("Sombre", 0, -5.3, 3.9, 8, 0.4, 0.9)
for x, y in ((-3.4, -3.4), (3.4, -3.4), (-1.6, 5.6)):
    q.t("Or", (x, y, 1.2), (x, y, 4), 0.35, 0.45, 7)
q.b("Azur", 0, -7.4, 2.6, 4, 1.8, 0.5)
for x in (-1.6, 1.6):
    q.b("Sombre", x, -7.4, 1.2, 0.3, 1.4, 1.5)
q.c(0, 0, 0, 16, 16, 1.2)
q.c(0, 1, 0, 8, 10, 5.6)

# --- pièces monumentales uniques -------------------------------------------------------------------------------
HD = 330.0
q = Q("squelette_dragon", "decor")    # squelette suspendu dans l'atrium, tête vers l'entrée (-Y)


def epine(f):
    return Vector((26 * math.sin(f * 7), 130 - 250 * f, 30 * math.sin(f * 4.6) - 6 * f))


n = 60
q.p("Os", [epine(i / n) for i in range(n + 1)], [0.8 + 2.4 * math.sin(math.pi * min(1, i / n * 1.05)) for i in range(n + 1)], 7)
for i in range(3, n):
    p = epine(i / n)
    q.t("Os", p, p + Vector((0, 1.5, 3 + 4 * math.sin(math.pi * i / n))), 0.8, 0.1, 5)
for i in range(16):
    p = epine(0.36 + i * 0.022)
    r_ = 15 * math.sin(math.pi * (i + 3) / 21)
    for s in (-1, 1):
        q.p("Os", [p, p + Vector((s * r_, 0, -r_ * 0.35)), p + Vector((s * r_ * 1.05, -2, -r_ * 1.2)), p + Vector((s * r_ * 0.3, -3, -r_ * 1.8))], [0.9, 0.8, 0.6, 0.2], 5)
for s in (-1, 1):
    b = epine(0.66)
    e1, e2 = b + Vector((s * 40, 26, 34)), b + Vector((s * 86, 0, 52))
    q.p("Os", [b, b + Vector((s * 6, 4, -4)), e1, e2], [2, 2.6, 2, 1.6], 7)
    for x, y, z in ((150, -34, 26), (146, 20, 14), (122, 66, 2), (84, 88, -8)):
        q.p("Os", [e2, (e2 + b + Vector((s * x, y, z))) / 2 + Vector((0, 0, 10)), b + Vector((s * x, y, z))], [1.3, 1, 0.15], 5)
    for f_ in (0.68, 0.38):
        p = epine(f_)
        q.p("Os", [p, p + Vector((s * 14, 6, -20)), p + Vector((s * 18, -8, -42))], [2, 1.6, 1.2], 6)
        for j in range(4):
            q.p("Os", [p + Vector((s * 18, -8, -42)), p + Vector((s * (14 + 4 * j), -16, -46)), p + Vector((s * (12 + 5 * j), -21, -53))], [0.9, 0.7, 0.08], 5)
f1 = epine(1)
crane(q, f1.x, f1.y - 6, f1.z, 4.2)
YD = A - 540.0
for f_ in (0.1, 0.36, 0.62, 0.92):    # câbles tendus jusqu'aux rives des galeries du niveau 6
    p = epine(f_)
    t = A - (YD + p.y)
    for s in (-1, 1):
        q.t("Metal", p, (s * (t - 260) * T30, p.y + 1.5, zn(6) - 5 - HD), 0.35, n=4)

YL = A - 470.0
q = Q("lustre_geant", "decor")        # cascade de cristal suspendue sous la verrière
q.t("Or", (0, 0, 30), (0, 0, 292), 0.8, n=6)
for r_, z, n_ in ((46, 0, 32), (36, 16, 26), (25, 34, 20), (14, 54, 14)):
    q.p("Or", [(r_ * math.cos(u), r_ * math.sin(u), z) for u in (math.tau * i / 40 for i in range(41))], 1.1, 6)
    for i in range(n_):
        u = math.tau * i / n_
        x, y = r_ * math.cos(u), r_ * math.sin(u)
        h = 10 + 6 * math.sin(3 * u)
        q.l("NeonOr" if i % 2 else "Verre", [(0.1, -h), (1.4, -h * 0.35), (0.9, 0), (0.1, 1)], x, y, z, 6)
        if i % 4 == 0:
            q.t("Or", (x, y, z), (0, 0, z + 60), 0.3, n=4)
q.s("NeonOr", 0, 0, 30, 6, sub=2)
q.k.lumiere((0, 0, 0), portee=60, intensite=3)

q = Q("dirigeable", "exterieur")      # aéronef de la guilde, au mouillage près de la plateforme, 150 de long
q.m = Matrix.Rotation(math.pi / 2, 4, "X")
q.l("Azur", [(0.5, -75), (10, -66), (20, -44), (25, -10), (24, 18), (17, 48), (8, 68), (0.5, 76)], n=16)
for z, r_ in ((-44, 20.4), (-10, 25.4), (18, 24.4), (48, 17.4)):
    q.l("Or", [(r_ - 1.6, z - 1), (r_, z - 0.8), (r_, z + 0.8), (r_ - 1.6, z + 1)], n=16)
q.tr()
for i in range(4):
    u = math.pi / 4 + i * math.pi / 2
    c, s = math.cos(u), math.sin(u)
    q.e("Papier", [(c * 12, -48, s * 12), (c * 34, -66, s * 34), (c * 34, -80, s * 34), (c * 4, -72, s * 4)], (-s * 0.8, 0, c * 0.8))
q.e("Bois", [(-6, -24, -40), (6, -24, -40), (9, -24, -30), (-9, -24, -30)], (0, 52, 0))
q.e("Bois", [(-6, 28, -40), (6, 28, -40), (9, 28, -30), (-9, 28, -30)], (0, 10, 3))
for x in (-9, 9):
    q.b("Or", x, 2, -30, 0.6, 52, 0.6)
    for y in (-20, 0, 20):
        q.t("Metal", (x, y, -30), (x * 1.6, y, -16), 0.3, n=4)
        q.s("NeonOr", x, y, -34, 1)
    q.t("Metal", (x * 0.8, -20, -35), (x * 2, -24, -35), 0.6, n=5)
    q.b("Or", x * 2, -25, -41, 1.4, 0.4, 12)
    q.b("Or", x * 2, -25.4, -35.7, 12, 0.4, 1.4)
q.t("Metal", (0, 60, -10), (0, 116, -34), 0.4, n=5)


# =============================================================================
# POSE
# =============================================================================
FRESQUES = ["fresque_cristal", "fresque_dragon", "bas_relief_or", "fresque_cite", "carte_murale", "aquarium_mural", "tapisserie"]
COTES = ["portrait_a", "niche", "banniere_bleue", "portrait_b", "banniere_rouge"]
PETITS = ["jardiniere", "armure", "vase", "buste", "lampadaire"]
DIR = {"in": (0, 1), "out": (0, -1), "s+": (1, 0), "s-": (-1, 0)}
tour = {"f": 0, "c": 0}


def suivant(liste, cle):
    tour[cle] += 1
    return liste[(tour[cle] - 1) % len(liste)]


class Salle:
    """Portion d'aile entre s0 et s1 ; pose des pièces en repère (s relatif, d)."""

    def __init__(self, sg, k, s0, s1, nom, dernier):
        self.sg, self.k, self.s0, self.s1, self.nom, self.dernier = sg, k, s0, s1, nom, dernier
        self.L, self.z = s1 - s0, zn(k)
        self.nb = int(self.L // 40)

    def p(self, n, s, d, f="in", dz=0.0):
        """f : direction regardée par l'avant ('in' atrium, 'out' façade, 's+', 's-') ou angle en degrés depuis 'in' vers s+."""
        fs, fd = DIR[f] if isinstance(f, str) else (math.sin(math.radians(f)), math.cos(math.radians(f)))
        x, y = pos(self.sg, self.s0 + s, d)
        bat.poser(n, round(x, 2), round(y, 2), self.z + dz, round(cap(self.sg, fs, fd), 2))

    def r(self, n, debut, pas, nb, d, f="in"):
        for i in range(nb):
            self.p(n, debut + pas * i, d, f)

    def tapis(self, coul, s, d, f="in"):
        self.p(f"tapis_{coul}", s, d, f)

    def lustres(self, vagues=True, d=50):
        for i in range(self.nb):
            if i % 2 == 0:
                self.p("lustre", 40 * i + 20, d)
            elif vagues:
                self.p("vagues_plafond", 40 * i + 20, d)
        if self.nb % 2 == 0 and self.dernier:
            self.p("lustre", self.L - 6, d)

    def piliers(self, d=50, pas=80, debut=40):
        s = debut
        while s < self.L - 6:
            self.p("pilier", s, d)
            s += pas

    def murs(self, g=None, c=None, cotes=None):
        """Œuvres des murs de refend : g et d = pièce centrale (None : suivante, '' : rose des vents nue)."""
        for bout, cen in (("g", g), ("d", c)):
            if bout == "d" and self.dernier:
                continue
            s, f = (1.1, "s+") if bout == "g" else (self.L - 1.1, "s-")
            if cen is None:
                cen = suivant(FRESQUES, "f")
            if cen:
                self.p(cen, s, 50, f)
            co = cotes or suivant(COTES, "c")
            for d in (13, 87):
                self.p(co, s, d, f)

    def bordure(self, pieces=("jardiniere", "armure", "vase", "buste"), d=7, f="in"):
        """Le long des fenêtres, une pièce à chaque montant, un banc entre deux."""
        for i in range(self.nb + 1):
            s = min(self.L - 5, max(6, 40 * i))
            self.p(pieces[i % len(pieces)], s, d, f)

    def baies(self, pieces, d=8, f="in"):
        for i in range(self.nb):
            n = pieces[i % len(pieces)]
            if n:
                self.p(n, 40 * i + 20, d, f)

    def cimaise(self, interieur, exterieur=True, portes=()):
        """Œuvres sur le mur de galerie, côté salle et côté galerie, sur les travées sans porte."""
        for i in range(self.nb):
            if i in portes:
                continue
            if interieur:
                self.p(interieur[i % len(interieur)], 40 * i + 20, 98.6, "out")
            if exterieur:
                self.p(suivant(FRESQUES, "f"), 40 * i + 20, 101.4, "in")
                self.p("banc", 40 * i + 20, 106, "in")


# --- recettes de salles ----------------------------------------------------------------------------------
def quetes(R):
    R.murs("tapisserie", "carte_murale", "banniere_bleue")
    R.lustres()
    R.piliers(d=50, debut=40)
    for i in range(R.nb // 2):
        s = 40 + 80 * i
        R.p("comptoir", s, 72, "in")
        R.p("tableau_primes", s, 40, "in")
        R.p("tableau_primes", s, 37, "out")
        R.p("borne_quetes", s + 25, 88, "in")
        R.p("borne_quetes", s + 32, 88, "in")
        R.tapis("rouge", s + 40, 72, "s+")
        R.p("canape", s + 40, 20, "in")
        R.tapis("bleu", s, 18)
        R.r("fauteuil", s - 6, 12, 2, 18, "out")
        R.p("vitrine", s + 40, 44, "in")
        R.p("coffre", s + 14, 41, "in")
    R.bordure(("jardiniere", "armure", "statue_heros", "vase"))


def contrats(R):
    R.murs("bas_relief_or", None, "portrait_a")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p(("table_ronde", "bureau")[i % 2], s, 62, "in")
        R.p(("bureau", "table_ronde")[i % 2], s, 34, "in")
        R.tapis(("bleu", "rouge")[i % 2], s, 62)
        R.p(("coffre", "globe", "vitrine", "tableau_primes")[i % 4], s + 20, 48, "in")
    R.bordure(("bibliotheque", "bibliotheque", "bibliotheque"), 6)
    R.baies(("canape", "banc"), 16, "in")


def trophees(R):
    R.murs("fresque_dragon", "trophee_dragon", "banniere_rouge")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        if i % 4 == 1:
            R.p("crane_geant", s, 52, "in")
        elif i % 4 == 3:
            R.p("statue_griffon", s, 52, "in")
            R.tapis("rouge", s, 74)
        else:
            R.p("monstre_vitrine", s - 1, 70, "in")
            R.p("monstre_vitrine", s - 1, 32, "in")
        R.p(("vitrine", "banc")[i % 2], s + 20, 60, "in")
        R.p(("banc", "vitrine")[i % 2], s + 20, 36, "in")
        R.p("mur_boucliers", s + 20, 4.6, "in", 1)
    R.baies(("armure", "coffre", "ratelier", "vase"), 7)


def monstres(R):
    R.murs(None, None, "niche")
    R.lustres(d=78)
    R.p("crane_geant", 40, 50, "in")
    for i in range(1, R.nb):
        s = 40 * i + 20
        R.p("monstre_vitrine", s + 4, 46, ("in", "s+")[i % 2])
        R.p("banc", s, 66, "out")
        R.p("cuve", s - 16, 28, "in")
        R.p("cuve", s + 16, 24, "in")
        R.p(("etagere_potions", "vitrine")[i % 2], s, 78, "in")
    R.bordure(("armure", "vase", "buste"))


def taverne(R):
    R.murs("cheminee", "fresque_cristal", "banniere_rouge")
    R.lustres()
    R.piliers(d=50)
    for i in range(R.nb):
        s = 40 * i + 20
        if i % 4 == 1:
            R.p("bar", s - 10, 12, "in")
            R.p("bar", s + 10, 12, "in")
            R.p("table_ronde", s - 8, 44, 10)
            R.p("table_ronde", s + 9, 62, 40)
        elif i % 4 == 3:
            R.p("table_banquet", s, 40, "in")
            R.p("table_banquet", s, 58, "in")
            R.p("tonneaux", s, 10, "in")
        else:
            R.p("table_ronde", s - 9, 30, 15)
            R.p("table_ronde", s + 8, 46, 33)
            R.p("canape", s, 72, "out")
            R.tapis("rouge", s, 72)
            R.p("canape", s, 12, "in")
        R.p(("lampadaire", "jardiniere")[i % 2], s + 20, 84, "in")
    R.bordure(("tonneaux", "vase", "armure", "jardiniere"), 7)


def cuisines(R):
    R.murs(None, None, "portrait_b")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("cuisine", s - 9.5, 44, "in")
        R.p("cuisine", s + 9.5, 50, "out")
        R.p("table_banquet", s, 74, "in")
        R.p("etabli", s, 24, "in")
        R.p(("tonneaux", "etagere_potions")[i % 2], s + 20, 26, "in")
    R.baies(("tonneaux", "massif"), 8)
    R.bordure(("jardiniere", "vase"))


def salon_jeux(R):
    R.murs("fresque_cite", None, "portrait_a")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("table_jeu", s - 9, 68, 20 * i)
        R.p("table_jeu", s + 9, 48, 45)
        R.p(("canape", "piano")[i % 4 == 2], s, 26 if i % 4 == 2 else 20, "in")
        R.tapis(("bleu", "rouge")[i % 2], s, 22)
        R.p(("vasque", "statue_heros", "globe")[i % 3], s + 20, 58, "in")
        R.p("fauteuil", s - 16, 30, "s+")
        R.p("fauteuil", s + 15, 30, "s-")
    R.bordure(("jardiniere", "buste", "vase", "armure"))


def banquet(R):
    R.murs("fresque_dragon", None, "banniere_bleue")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for d in (28, 46, 64):
            R.p("table_banquet", s, d, "in")
        R.p("armure", s + 20, 82, "in")
    R.bordure(("jardiniere", "banc", "statue_heros"))
    R.baies(("tonneaux", "buste"), 8)


def armurerie(R):
    R.murs("mur_boucliers", None, "banniere_rouge")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("ratelier", s - 9, 42, "in")
        R.p("ratelier", s + 9, 42, "in")
        R.p("ratelier", s - 9, 38.6, "out")
        R.p("ratelier", s + 9, 38.6, "out")
        R.r("armure", s - 12, 8, 4, 66, "in")
        R.p("vitrine", s + 20, 54, "in")
        R.p(("coffre", "etabli", "mannequin")[i % 3], s, 20, "in")
        R.tapis("rouge", s, 80)
        R.p("mur_boucliers", s + 20, 4.6, "in", 1)
    R.baies(("armure", "coffre"), 7)


def boucliers(R):
    R.murs("fresque_dragon", None, "niche")
    R.lustres()
    R.p("statue_heros", 40, 50, "in")
    for i in range(R.nb):
        s = 40 * i + 20
        if i:
            R.p("statue_griffon" if i % 2 else "statue_heros", s, 50, "in")
        for a in (-12, 12):
            R.p("vitrine", s + a, 72, "in")
            R.p("armure", s + a, 26, "in")
        R.p("banc", s, 34, "in")
        R.p("mur_boucliers", s, 4.6, "in", 1)
        R.p("ratelier", s + 20, 60, "in")


def forge(R):
    R.murs("fresque_dragon", "mur_boucliers", "banniere_rouge")
    R.lustres(vagues=False, d=78)
    for i in range(R.nb):
        s = 40 * i + 20
        if i % 2 == 0:
            R.p("fourneau", s, 26, "in")
            R.p("enclume", s - 9, 46, "in")
            R.p("enclume", s + 9, 46, 20)
        else:
            R.p("bras_forge", s, 32, "in")
            R.p("etabli", s, 54, "in")
        R.p(("etabli", "ratelier")[i % 2], s, 72, "in")
        R.p(("tonneaux", "mannequin", "coffre")[i % 3], s + 20, 58, "in")
        R.p("ratelier", s + 20, 6, "in")
    R.baies(("etabli", "armure"), 8)


def runes(R):
    R.murs(None, None, "portrait_b")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("bras_forge", s, 58, "out")
        R.p("table_alchimie", s, 32, "in")
        R.p("vitrine", s + 20, 74, "in")
        R.p("cuve", s + 20, 40, "in")
        R.p("etabli", s, 82, "in")
    R.bordure(("etagere_potions", "armure"))
    R.baies(("etabli", "vase"), 8)


def arene(R):
    R.murs("mur_boucliers", "fresque_dragon", "banniere_rouge")
    R.lustres()
    c = min(160, R.L / 2)
    R.p("arene", c, 50, "in")
    for a in (-46, 46):
        R.p("gradins", c + a, 50, "s-" if a > 0 else "s+")
    for i in range(R.nb):
        s = 40 * i + 20
        if abs(s - c) > 80:
            R.p("mannequin", s, 62, "in")
            R.p("mannequin", s, 30, "in")
            R.p("ratelier", s, 44, "in")
            R.p("vitrine", s + 20, 74, "in")
    for a in (-52, 52):
        R.p("statue_heros", c + a, 82, "in")
        R.p("statue_griffon", c + a, 16, "in")
    R.bordure(("ratelier", "armure", "ratelier", "jardiniere"), 6)
    R.baies(("banc", "coffre"), 7)


def vestiaire(R):
    R.murs(None, None, "portrait_a")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for a in (-13, -4, 5, 14):
            R.p("armoire", s + a, 34, "in")
        R.p("banc", s - 8, 46, "in")
        R.p("banc", s + 8, 46, "in")
        R.p("mannequin", s, 72, "in")
        R.p("vasque", s + 20, 60, "in")
        R.tapis("rouge", s, 18)
    R.bordure(("armure", "jardiniere"))
    R.baies(("banc", "coffre"), 9)


def tir(R):
    R.murs("fresque_cristal", "bas_relief_or", "banniere_bleue")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for a in (-13, 0, 13):
            R.p("cible", s + a, 9, "in")
        R.p("ratelier", s - 10, 78, "out")
        R.p("banc", s + 8, 84, "out")
        R.tapis("rouge", s, 62)
        R.p(("mannequin", "coffre", "armure")[i % 3], s + 20, 70, "out")
        R.p(("tonneaux", "jardiniere")[i % 2], s + 20, 34, "in")


def dojo(R):
    R.murs(None, None, "niche")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for d in (30, 46, 62):
            R.tapis(("rouge", "bleu")[(i + d) % 2], s, d)
        R.p("mannequin", s, 74, "in")
        R.p("mannequin", s, 38, "in")
        R.p("ratelier", s + 20, 16, "in")
    R.baies(("vasque", "banc"), 10)
    R.bordure(("armure", "buste"))


def alchimie(R):
    R.murs("tapisserie", None, "portrait_b")
    R.lustres(vagues=False, d=80)
    for i in range(R.nb):
        s = 40 * i + 20
        if i % 3 == 1:
            R.p("chaudron", s, 46, "in")
        else:
            R.p("table_alchimie", s - 8, 36, "in")
            R.p("table_alchimie", s + 8, 56, "in")
        R.p("cuve", s - 14, 20, "in")
        R.p("cuve", s + 14, 20, "in")
        R.p("etagere_potions", s + 20, 60, "in")
        R.p("etagere_potions", s + 20, 57, "out")
        R.p("table_alchimie", s, 76, "in")
    R.bordure(("etagere_potions", "jardiniere"), 6)
    R.baies(("bureau", "massif"), 9)


def reserve(R):
    R.murs(None, None, "banniere_bleue")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for d in (28, 52, 76):
            R.p("etagere_potions", s - 8, d, "in")
            R.p("etagere_potions", s + 8, d, "in")
            R.p("etagere_potions", s, d - 3.2, "out")
        R.p("tonneaux", s + 20, 40, "in")
        R.p("coffre", s + 20, 66, "in")
    R.bordure(("jardiniere", "vase"))
    R.baies(("massif", "table_alchimie"), 9)


def infirmerie(R):
    R.murs(None, "fresque_cite", "portrait_a")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for a in (-11, 9):
            R.p("lit_soin", s + a, 10, "in")
            R.p("lit_soin", s + a, 52, "in")
        R.p("banc", s, 30, "in")
        R.p(("etagere_potions", "vasque")[i % 2], s + 20, 70, "in")
        R.p(("table_alchimie", "bureau")[i % 2], s, 78, "in")
        R.p("jardiniere", s + 20, 30, "in")


def serre(R):
    R.murs(None, None, "niche")
    R.lustres(d=60)
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("massif", s - 6, 22, "in")
        R.p("massif", s + 6, 44, "in")
        R.p("massif", s - 6, 66, "in")
        R.p(("arbre", "palmier")[i % 2], s + 14, 24, "in")
        R.p(("palmier", "arbre")[i % 2], s - 14, 45, "in")
        R.p("banc", s + 12, 68, "out")
        R.p("cuve", s + 20, 82, "in")
    R.baies(("vasque", "massif"), 9)


def bibli(R):
    R.murs("carte_murale", None, "portrait_b")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for a in (-10, 10):
            R.p("bibliotheque", s + a, 38, "in")
            R.p("bibliotheque", s + a, 34.5, "out")
        R.p("echelle", s + (6 if i % 2 else -6), 42.4, "in")
        R.p(("bureau", "table_jeu", "globe", "bureau")[i % 4], s, 66, "in")
        R.tapis(("bleu", "rouge")[i % 2], s, 66)
        R.p("lampadaire", s + 20, 60, "in")
        R.p("fauteuil", s - 14, 80, "out")
        R.p("fauteuil", s + 14, 80, "out")
        R.p("canape", s, 14, "in")
    R.bordure(("bibliotheque", "bibliotheque"), 6)


def cartes(R):
    R.murs("carte_murale", None, "banniere_bleue")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p(("table_holo", "globe")[i % 2], s, 56, "in")
        R.p("bureau", s - 9, 26, "in")
        R.p("bureau", s + 9, 26, "in")
        R.p("bibliotheque", s + 20, 40, "in")
        R.p("banc", s, 82, "out")
    R.bordure(("bibliotheque", "buste"), 6)
    R.baies(("telescope", "vase"), 12, "out")


def observatoire(R):
    R.murs("bas_relief_or", None, "portrait_a")
    R.lustres(d=78)
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("telescope", s, 20, "out")
        R.p(("globe", "table_conseil", "globe", "table_holo")[i % 4], s, 54, "in")
        R.p("bureau", s + 20, 36, "in")
        R.p("lampadaire", s + 20, 74, "in")
        R.p("banc", s, 80, "out")
    R.bordure(("buste", "vase", "jardiniere"))


def scriptorium(R):
    R.murs(None, None, "portrait_b")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for d in (24, 42, 60):
            R.p("bureau", s - 9, d, "in")
            R.p("bureau", s + 9, d, "in")
        R.p("bibliotheque", s, 78, "in")
        R.p("lampadaire", s + 20, 50, "in")
    R.bordure(("bibliotheque", "jardiniere"), 6)
    R.baies(("banc", "vase"), 7)


def guerre(R):
    R.murs("carte_murale", "fresque_dragon", "banniere_rouge")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        if i % 2 == 0:
            R.p("table_holo", s, 54, "in")
            for a in (-8, 0, 8):
                R.p("fauteuil", s + a, 68, "out")
                R.p("fauteuil", s + a, 40, "in")
        else:
            R.p("statue_heros", s, 54, "in")
            R.p("vitrine", s, 74, "in")
        R.p("console", s - 8, 16, "out")
        R.p("console", s + 8, 16, "out")
        R.p("armure", s + 20, 80, "in")
        R.p("ratelier", s + 20, 30, "in")
    R.bordure(("jardiniere", "buste"), 6)


def veille(R):
    R.murs(None, None, "banniere_bleue")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for d in (26, 48, 70):
            R.p("console", s - 8, d, "in")
            R.p("console", s + 8, d, "in")
        R.p("borne_quetes", s + 20, 60, "in")
        R.p("jardiniere", s + 20, 36, "in")
    R.bordure(("armure", "vase"))
    R.baies(("telescope", "banc"), 11, "out")


def conseil(R):
    R.murs("trone", "bas_relief_or", "banniere_bleue")
    R.lustres()
    c = R.L / 2
    R.p("table_conseil", c, 52, "in")
    if R.L > 230:
        R.p("table_conseil", c - 80, 52, "in")
        R.p("table_conseil", c + 80, 52, "in")
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("bibliotheque", s, 6, "in")
        R.p("armure", s + 20, 24, "in")
        R.p("buste", s, 84, "in")
        R.p("canape", s, 22, "in")
    R.bordure(("jardiniere", "vase"))


def serments(R):
    R.murs("fresque_dragon", None, "niche")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("banc", s - 8, 34, "in")
        R.p("banc", s + 8, 34, "in")
        R.p("banc", s - 8, 44, "in")
        R.p("banc", s + 8, 44, "in")
        R.p(("statue_heros", "vitrine", "statue_griffon")[i % 3], s, 66, "out")
        R.p("mur_boucliers", s + 20, 4.6, "in", 1)
        R.p("armure", s + 20, 56, "in")
    R.baies(("coffre", "vase"), 8)


def bains(R):
    R.murs("cascade", "cascade", "niche")
    R.lustres()
    n = max(1, int(R.L // 100))
    for i in range(n):
        s = R.L * (i + 0.5) / n
        R.p("bassin", s, 48, "in")
        for a in (-20, 0, 20):
            R.p("transat", s + a, 82, "in")
    for i in range(1, n):
        s = R.L * i / n
        R.p("vasque", s, 50, "in")
        R.p("palmier", s, 74, "in")
        R.p("statue_heros", s, 24, "in")
    R.bordure(("palmier", "jardiniere"), 9)
    R.baies(("transat", "massif"), 10, "in")


def repos(R):
    R.murs("aquarium_mural", None, "portrait_a")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("vasque", s, 52, "in")
        for a in (-12, -4, 6):
            R.p("transat", s + a, 74, "in")
            R.p("transat", s + a, 26, "out")
        R.p("armoire", s + 20, 40, "in")
        R.p("palmier", s + 20, 62, "in")
    R.bordure(("jardiniere", "vase"))
    R.baies(("massif", "massif"), 9)


def alcoves(R, larg, portes, bloc):
    """Chambres : refends tous les `larg`, une porte par chambre."""
    n = int(round(R.L / larg)) if not R.dernier else max(1, int(R.L // larg))
    for i in range(n):
        a = larg * i
        b = R.L if i == n - 1 else larg * (i + 1)
        if i:
            R.p("cloison", a, 50, "s+")
        bloc(R, i, a, b)


def chambre(R, i, a, b):
    w = b - a
    m = a + w / 2
    coul = ("bleu", "rouge")[i % 2]
    R.p("lit", m, 24, "in")
    R.tapis(coul, m, 40)
    R.p("lustre", m, 50)
    R.p("armoire", a + 3.4, 26, "s+")
    R.p("bureau", b - 7, 40, "s-")
    R.p("coffre", a + 4, 44, "s+")
    R.p("armure", b - 5, 24, "s-")
    R.p("ratelier", a + 2.6, 62, "s+")
    R.p("canape", b - 10, 66, "s-")
    R.p("jardiniere", b - 5, 88, "in")
    R.p("vase", a + 4, 8, "in")
    R.p("bibliotheque", m, 7, "in")
    R.p("jardiniere", b - 5, 8, "in")
    R.p(("fresque_cristal", "carte_murale", "fresque_cite", "tapisserie")[i % 4], a + 1.1, 42, "s+", 10)
    R.p(("portrait_a", "banniere_rouge")[i % 2], a + 1.1, 82, "s+")
    if b < R.L or not R.dernier:
        R.p(("fresque_dragon", "bas_relief_or")[i % 2], b - 1.1, 60, "s-", 10)
        R.p(("banniere_bleue", "portrait_b")[i % 2], b - 1.1, 26, "s-", 4)
    bat.point(f"Chambre {R.sg * R.k:+d}-{i + 1}", *pos(R.sg, R.s0 + m - 6, 84), R.z)


def suite(R, i, a, b):
    m = (a + b) / 2
    R.p("lit_maitre", a + 22, 26, "in")
    R.p("lustre", a + 22, 56)
    R.p("lustre", b - 20, 40)
    R.tapis("bleu", a + 22, 48)
    R.p("canape", b - 22, 26, "in")
    R.p("canape", b - 22, 48, "out")
    R.tapis("rouge", b - 22, 37)
    R.p("bureau", b - 10, 72, "s-")
    R.p("bibliotheque", b - 3, 46, "s-") if (b < R.L or not R.dernier) else R.p("telescope", b - 12, 50, "out")
    R.p("vasque", m, 62, "in")
    R.p("armoire", a + 3.4, 50, "s+")
    R.p("ratelier", a + 2.6, 68, "s+")
    R.p("armure", a + 5, 86, "in")
    R.p("coffre", a + 12, 80, "in")
    R.p("vitrine", b - 6, 88, "in")
    R.p("piano" if i % 2 else "table_ronde", m + 2, 32, "in")
    R.p("jardiniere", b - 5, 8, "in")
    R.p("palmier", a + 5, 8, "in")
    R.p("statue_heros", m, 9, "in")
    R.p(("fresque_cite", "fresque_cristal")[i % 2], a + 1.1, 32, "s+", 8)
    R.p("portrait_a", a + 1.1, 84, "s+")
    if b < R.L or not R.dernier:
        R.p("portrait_b", b - 1.1, 72, "s-")
        R.p(("aquarium_mural", "bas_relief_or")[i % 2], b - 1.1, 20, "s-")
    bat.point(f"Suite {R.sg * R.k:+d}-{i + 1}", *pos(R.sg, R.s0 + a + 14, 88), R.z)


def coffre_fort(R):
    R.murs("bas_relief_or", None, "niche")
    R.lustres()
    R.p("porte_coffre", 100, 50, "s-")
    for s, d in ((100, 14.6), (100, 85.4)):
        R.p("mur_20", s, d, "s-")
    wcol(R.sg, R.s0 + 98, R.s0 + 102, 1, 31, R.z, R.z + 40)
    wcol(R.sg, R.s0 + 98, R.s0 + 102, 69, 99, R.z, R.z + 40)
    for d in (14.6, 85.4):
        R.p("banniere_bleue", 98.7, d, "s-")
        R.p("banniere_bleue", 101.3, d, "s+")
    R.p("console", 46, 40, "s-")
    R.p("armure", 88, 78, "s-")
    R.p("armure", 88, 26, "s-")
    R.p("canape", 40, 22, "in")
    R.tapis("bleu", 40, 60)
    R.p("vitrine", 60, 74, "in")
    for i in range(3, R.nb + 1):
        s = 40 * i
        if s > R.L - 12:
            break
        R.p("tas_or", s, 60, "in")
        R.p("tas_or", s + 18, 34, 40)
        R.p("coffre", s + 10, 72, "in")
        R.p("coffre", s - 9, 44, 15)
        R.p("etagere_lingots", s, 8, "in")
        R.p("etagere_lingots", s + 16, 8, "in")
        R.p("etagere_lingots", s, 92, "out")
        R.p("vitrine", s + 18, 78, "in")
        R.p("statue_griffon", s, 24, "in") if i % 2 else R.p("statue_heros", s, 26, "in")


def lingots(R):
    R.murs(None, None, "portrait_a")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for d in (30, 56):
            R.p("etagere_lingots", s - 7, d, "in")
            R.p("etagere_lingots", s + 7, d, "in")
            R.p("etagere_lingots", s, d - 3.2, "out")
        R.p("tas_or", s, 74, "in")
        R.p("coffre", s + 20, 44, "in")
        R.p("armure", s + 20, 70, "in")
        R.p("etagere_lingots", s, 92, "out") if i != 1 else None
    R.bordure(("vase", "coffre"))
    R.baies(("etagere_lingots", "coffre"), 8)


def reliques(R):
    R.murs("aquarium_mural", None, "niche")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        for a, d in ((-12, 66), (0, 58), (12, 66), (-12, 30), (12, 30)):
            R.p("vitrine", s + a, d, "in")
        R.p(("statue_griffon", "globe", "crane_geant")[i % 3], s, 36 if i % 3 != 2 else 34, "in") if i % 3 != 2 else None
        R.p("banc", s, 78, "out")
        R.p("buste", s + 20, 46, "in")
        R.p("tas_or", s + 20, 20, "in")
    R.bordure(("armure", "buste"))
    R.baies(("coffre", "vase"), 8)


def banque(R):
    R.murs(None, None, "portrait_b")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("comptoir", s, 64, "in")
        R.p("etagere_lingots", s - 8, 38, "in")
        R.p("etagere_lingots", s + 8, 38, "in")
        R.p("bureau", s, 20, "in")
        R.p("lampadaire", s + 20, 78, "in")
        R.p("coffre", s + 20, 40, "in")
    R.bordure(("jardiniere", "vase"))
    R.baies(("banc", "buste"), 7)


def maitre(R):
    R.murs("cheminee", "tapisserie", "portrait_a")
    R.lustres()
    R.p("lit_maitre", 60, 24, "in")
    R.tapis("bleu", 60, 44)
    for i, (n, s, d, f) in enumerate([
            ("canape", 24, 56, "s-"), ("fauteuil", 20, 40, 60), ("fauteuil", 20, 72, 120), ("vasque", 100, 62, "in"), ("piano", 140, 30, "in"),
            ("canape", 140, 66, "out"), ("armoire", 90, 12, "in"), ("armoire", 100, 12, "in"), ("vitrine", 84, 78, "in"), ("vitrine", 116, 78, "in"),
            ("statue_griffon", 180, 46, "in"), ("table_ronde", 180, 74, "in"), ("coffre", 74, 48, "in"), ("tas_or", 48, 80, "in"), ("globe", 210, 60, "in"),
            ("telescope", 176, 16, "out"), ("bibliotheque", 116, 7, "in"), ("bibliotheque", 208, 7, "in"), ("armure", 40, 14, "in"), ("armure", 80, 14, "in"),
            ("palmier", 150, 8, "in"), ("bassin", 268, 48, "in"), ("transat", 256, 82, "in"), ("transat", 276, 82, "in"), ("statue_heros", 234, 14, "in")]):
        if s < R.L - 34 or n == "bassin" and R.L > 300:
            R.p(n, s, d, f)
    R.tapis("rouge", 140, 66)
    R.bordure(("jardiniere", "vase"))


def bureau_maitre(R):
    R.murs("trone", None, "banniere_bleue")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        if i == 0:
            R.tapis("bleu", s + 10, 50, "s+")
            R.p("armure", s + 4, 72, "s+")
            R.p("armure", s + 4, 28, "s+")
            continue
        R.p(("bureau", "table_holo")[i % 2], s, 56, "in")
        R.p("bibliotheque", s - 10, 7, "in")
        R.p("bibliotheque", s + 10, 7, "in")
        R.p("canape", s, 28, "in")
        R.p("vitrine", s + 20, 72, "in")
        R.p("globe", s + 20, 40, "in") if i == 2 else R.p("buste", s + 20, 40, "in")
        R.p("fauteuil", s, 76, "out")


def portraits(R):
    R.murs("fresque_cite", None, "portrait_b")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("cloison_basse", s, 50, "in")
        for a in (-13, 13):
            R.p("portrait_a", s + a, 51.2, "in", -4)
            R.p("portrait_b", s + a, 48.8, "out", -4)
        R.p("bas_relief_mini", s, 51.2, "in")
        R.p("bas_relief_mini", s, 48.8, "out")
        R.p("banc", s, 72, "out")
        R.p("banc", s, 28, "in")
        R.p(("statue_heros", "statue_griffon", "vasque")[i % 3], s + 20, 76, "in")
        R.p(("buste", "vase")[i % 2], s + 20, 26, "in")
    R.bordure(("jardiniere", "armure"))
    R.baies(("canape", "vitrine"), 13)


def salon_prive(R):
    R.murs("cheminee", None, "portrait_a")
    R.lustres()
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("canape", s, 58, "in")
        R.p("fauteuil", s - 7, 74, "out")
        R.p("fauteuil", s + 7, 74, "out")
        R.tapis("bleu", s, 64)
        R.p("tonneaux", s, 34, "in")
        R.p(("bar", "etagere_potions")[i % 2], s, 14, "in")
        R.p("lampadaire", s + 20, 60, "in")
        R.p("vitrine", s + 20, 38, "in")
    R.bordure(("tonneaux", "jardiniere"))


def hangar(R):
    R.murs("fresque_cite", None, "banniere_bleue")
    n = int((R.L - 80) // 26)
    for i in range(n):
        s = 26 + 26 * i
        R.p("stalle", s, 17, "in")
        if i % 3 != 2:
            R.p("griffon", s, 18, "in" if i % 2 else 12)
        R.p(("sellerie", "tonneaux", "coffre")[i % 3], s, 82, "out") if i % 2 == 0 else R.p("lampadaire", s, 84, "in")
    for i in range(R.nb - 1):
        s = 40 * i + 30
        R.tapis("rouge", s, 52, "s+")
        if i % 3 == 1:
            R.p("griffon", s, 64, "s+")
        elif i % 3 == 2:
            R.p("statue_griffon", s, 66, "s+")
    R.p("palmier", R.L - 14, 14, "in")
    R.p("palmier", R.L - 14, 116, "in")


def jardin(R):
    R.murs("bas_relief_or", None, "niche")
    for i in range(R.nb):
        s = 40 * i + 20
        R.p("massif", s - 8, 16, "in")
        R.p("massif", s + 10, 34, "in")
        R.p("massif", s - 8, 72, "in")
        R.p(("arbre", "palmier")[i % 2], s + 8, 18, "in")
        R.p(("palmier", "arbre")[i % 2], s - 12, 34, "in")
        R.p(("vasque", "statue_heros", "table_ronde")[i % 3], s + 4, 54, "in")
        R.p("banc", s + 12, 74, "out")
        R.p("lampadaire", s + 20, 60, "in")
        R.p("arbre", s + 18, 88, "in")
    R.bordure(("arbre", "palmier"), 8)


# œuvres et refends complémentaires
q = Q("cloison_basse", "structure")
q.b("Nacre", 0, 0, 0, 36, 2.2, 38)
q.b("Bleu", 0, 0, 2, 34, 2.4, 33)
for z in (0, 36.6):
    q.b("Or", 0, 0, z, 36.6, 2.8, 1.4)
q.c(0, 0, 0, 36, 2.4, 38)
q = Q("bas_relief_mini", "decor")
disque(q, "Or", 0, 0, 16, 5.4, 0.3, 20)
disque(q, "Turquoise", 0, -0.3, 16, 4.6, 0.2, 20)
etoile(q, "Or", 0, -0.5, 16, 4.4, 0.5)

# (niveau, aile) -> [(nom, travées ou None = jusqu'au bout, sol, façade de galerie, recette, travées à porte)]
AR, MU = "arcade", "mur"
PLAN = {
    (0, 1): [("Hall des quêtes", 8, "marbre", AR, quetes, ()), ("Salle des contrats", None, "bois", AR, contrats, ())],
    (0, -1): [("Salle des trophées", 8, "rouge", AR, trophees, ()), ("Ménagerie des vaincus", None, "sombre", AR, monstres, ())],
    (1, 1): [("Taverne du Lustre", 9, "bois", AR, taverne, ()), ("Cuisines", None, "marbre", AR, cuisines, ())],
    (1, -1): [("Salon des joueurs", 7, "bleu", AR, salon_jeux, ()), ("Salle de banquet", None, "bois", AR, banquet, ())],
    (2, 1): [("Armurerie", 8, "sombre", AR, armurerie, ()), ("Galerie des boucliers", None, "rouge", AR, boucliers, ())],
    (2, -1): [("Grande forge", 8, "sombre", AR, forge, ()), ("Atelier des runes", None, "sombre", AR, runes, ())],
    (3, 1): [("Arène d'entraînement", 8, "sombre", AR, arene, ()), ("Vestiaire des duellistes", None, "bois", AR, vestiaire, ())],
    (3, -1): [("Stand de tir", 7, "bois", AR, tir, ()), ("Dojo", None, "bois", AR, dojo, ())],
    (4, 1): [("Laboratoire d'alchimie", 8, "marbre", AR, alchimie, ()), ("Réserve d'ingrédients", None, "bois", AR, reserve, ())],
    (4, -1): [("Infirmerie", 7, "marbre", AR, infirmerie, ()), ("Serre médicinale", None, "marbre", AR, serre, ())],
    (5, 1): [("Bibliothèque tactique", 8, "bois", AR, bibli, ()), ("Cabinet des cartes", None, "bleu", AR, cartes, ())],
    (5, -1): [("Observatoire", 7, "bleu", AR, observatoire, ()), ("Scriptorium", None, "bois", AR, scriptorium, ())],
    (6, 1): [("Salle de guerre", 8, "bleu", AR, guerre, ()), ("Poste de veille", None, "sombre", AR, veille, ())],
    (6, -1): [("Salle du conseil", 7, "rouge", AR, conseil, ()), ("Salle des serments", None, "marbre", AR, serments, ())],
    (7, 1): [("Grands bains", 8, "marbre", MU, bains, (1, 6)), ("Vestiaire des bains", None, "bois", MU, vestiaire, (1,))],
    (7, -1): [("Bains de glace", 7, "marbre", MU, bains, (1, 5)), ("Salon de repos", None, "bois", MU, repos, (1,))],
    (8, 1): [("Dortoir de l'aile Est", None, "bois", MU, lambda R: alcoves(R, 40, (), chambre), "toutes")],
    (8, -1): [("Dortoir de l'aile Ouest", None, "bois", MU, lambda R: alcoves(R, 40, (), chambre), "toutes")],
    (9, 1): [("Suites de l'aile Est", None, "bleu", MU, lambda R: alcoves(R, 80, (), suite), "paires")],
    (9, -1): [("Suites de l'aile Ouest", None, "rouge", MU, lambda R: alcoves(R, 80, (), suite), "paires")],
    (10, 1): [("Coffre-fort", 7, "sombre", MU, coffre_fort, (0,)), ("Salle des lingots", None, "sombre", MU, lingots, (1,))],
    (10, -1): [("Galerie des reliques", 6, "bleu", AR, reliques, ()), ("Banque de la guilde", None, "marbre", AR, banque, ())],
    (11, 1): [("Suite du maître de guilde", 6, "bleu", MU, maitre, (2,)), ("Bureau du maître", None, "bois", MU, bureau_maitre, (1,))],
    (11, -1): [("Galerie des maîtres", 6, "rouge", AR, portraits, ()), ("Salon privé et cave", None, "bois", AR, salon_prive, ())],
    (12, 1): [("Hangar des griffons", None, "sombre", None, hangar, ())],
    (12, -1): [("Jardin céleste", None, "marbre", None, jardin, ())],
}

bat.point("Départ : rive, bout du pont", 0, -778, 0)
bat.point("Pont", 0, -540, ILE_Z)
bat.point("Parvis", 0, -300, ILE_Z)
bat.point("Portail", 0, YP, Z0)
bat.point("Atrium", 0, A - 640, Z0)

salles = []
for (k, sg), liste in PLAN.items():
    z = zn(k)

    def pw(n, s, d, f, dz=0.0):
        x, y = pos(sg, s, d)
        bat.poser(n, round(x, 2), round(y, 2), z + dz, round(cap(sg, *DIR[f]), 2))
    s0 = S0
    pw("cloison", S0, 50, "s+")
    pw(suivant(FRESQUES, "f"), S0 - 1.1, 60, "s-")     # face côté palier
    for i, (nom, nb, sol, fac, recette, portes) in enumerate(liste):
        s1 = QK[sg][k] if nb is None else s0 + 40 * nb
        dernier = nb is None
        R = Salle(sg, k, s0, s1, nom, dernier)
        salles.append(R)
        n40 = int((s1 - s0) // 40)
        reste = (s1 - s0) - 40 * n40
        if portes == "toutes":
            portes = tuple(range(n40))
        elif portes == "paires":
            portes = tuple(range(0, n40, 2))
        for j in range(n40):
            s = s0 + 40 * j + 20
            pw(f"dalle_{sol}", s, 0, "out")
            if fac == AR:
                pw("arcade_40", s, GAL, "in")
            elif fac == MU:
                pw("mur_porte_40" if j in portes else "mur_40", s, GAL, "in")
        if reste > 1:
            pw("dalle_bord", s1 - 10, 0, "out")
            if fac == AR:
                pw("arcade_20", s1 - 10, GAL, "in")
            elif fac == MU:
                pw("mur_20", s1 - 10, GAL, "in")
        if fac == MU:
            wcol(sg, s1 - 0.5, arete(sg, F * k, (GAL + 4) / 134), GAL - 1.2, GAL + 1.2, z, z + 60) if dernier else None
            alveoles = portes and len(portes) > 2
            R.cimaise(None if alveoles else ("tapisserie", "bas_relief_or", "fresque_cristal", "carte_murale"), True, portes)
            if alveoles and recette and k == 9:
                for j in range(1, n40, 2):
                    pw("tapisserie", s0 + 40 * j + 20, GAL - 1.4, "out")
        if not dernier:
            pw("cloison", s1, 50, "s+")
        recette(R)
        if portes and len(portes) <= 2:
            for j in portes:
                bat.point(nom if j == portes[0] else nom + " (2)", *pos(sg, s0 + 40 * j + 20, 88), z)
        elif not portes:
            bat.point(nom, *pos(sg, s0 + 60, 90), z)
            bat.point(nom + " (fond)", *pos(sg, s1 - 4, 92), z)
        s0 = s1
    # garde-corps, rive
    if k:
        s, j = S0, 0
        while s + 20 <= QK[sg][k]:
            if s + 40 <= QK[sg][k]:
                pw("balcon_porte" if j == 1 else "balcon_40", s + 20, W, "in")
                s += 40
            else:
                pw("balcon_20", s + 10, W, "in")
                s += 20
            j += 1
        for a, b in ((S0 - 2, ASC - 10), (ASC + 10, arete(sg, F * k, 1) + 1)):
            wcol(sg, a, b, W - 1.4, W - 0.2, z, z + 5)
    # porte palière de l'ascenseur (retrouvée par le script à sa position)
    x, y = pos(sg, ASC, W - 0.8)
    bat.col((x, y, z + 4.5), (20, 1.2, 9), math.atan2(-C30, sg * S30))
    # galerie : une pièce contre chaque pile, des portraits d'armes et bancs entre deux
    j = 0
    s = S0 + 40
    while s < QK[sg][k] - 4:
        n = ("armure", "jardiniere", "lampadaire", "buste", "lampadaire", "vase")[(j + k) % 6]
        pw(n, s, GAL + 5.4, "in")
        j += 1
        s += 40
    # planchers, murs extérieurs, bout d'aile
    lk = LK[sg][k]
    so, si, so1, si1 = arete(sg, F * k, 0), arete(sg, F * k, 1), arete(sg, F * (k + 1), 0), arete(sg, F * (k + 1), 1)
    wcol(sg, S0 - 1, lk, 0, W, z - 3, z)
    if abs(so - si) > 3:              # loge triangulaire contre la tranche vrillée
        for i in range(5):
            v0, v1 = i / 5, (i + 1) / 5
            sm = min(arete(sg, F * k, v0), arete(sg, F * k, v1))
            if sm > lk + 1:
                wcol(sg, lk - 1, sm, max(0, -4 + 134 * v0), -4 + 134 * v1, z - 3, z)
        a, b = Vector(pos(sg, so, -4)), Vector(pos(sg, si, W))
        n_ = Vector((b.y - a.y, a.x - b.x)).normalized()
        if n_.dot(Vector(pos(sg, 0, 60)) - a) < 0:
            n_ = -n_
        c = (a + b) / 2 + n_ * 15
        bat.col((c.x, c.y, z - 1.5), ((b - a).length, 30, 3), math.atan2(b.y - a.y, b.x - a.x))
    if k == 11:
        wcol(sg, 0, 157, 0, 3, z - 3, z + 77)
        wcol(sg, 173, max(so, so1) + 2, 0, 3, z - 3, z + 77)
        wcol(sg, 156, 174, 0, 3, z + 32, z + 77)
    else:
        wcol(sg, 0, max(so, so1) + 2, 0, 3, z - 3, z + 77)
    if (k, sg) == (12, 1):     # porte de la terrasse : d de 39 à 91
        wcol(sg, 639, 641, -4, 39, z - 1, z + 80)
        wcol(sg, 639, 641, 91, 131, z - 1, z + 80)
        wcol(sg, 639, 641, 39, 91, z + 40, z + 80)
    else:                      # tranche vitrée, inclinée et vrillée
        a, b = Vector((*pos(sg, so, -4), 0)), Vector((*pos(sg, si, W), 0))
        c = Vector((*pos(sg, (so1 + si1) / 2, 63), z + F))
        m_ = Vector((*pos(sg, (so + si) / 2, 63), z))
        rz = math.atan2(b.y - a.y, b.x - a.x)
        y_ = Vector((-math.sin(rz), math.cos(rz), 0))
        dn = (c - m_).dot(y_)
        ln = math.hypot(dn, F)
        e_ = 1 if y_.dot(Vector((*pos(sg, 0, 63), 0)) - m_) > 0 else -1     # épaisseur vers l'intérieur
        bat.col((m_ + c) / 2 + y_ * e_ * 1.2, ((b - a).length + 6, ln + 2, 2), rz, math.atan2(F, dn))
    wcol(sg, S0 - 1, S0 + 1, 1, 98, z, z + 40)

# --- façades en série --------------------------------------------------------------------------------
for sg in (1, -1):
    for k in range(N):
        s1 = min(arete(sg, F * k + 20 * i, 0) for i in range(5))
        for j in range(int((s1 - 25) // 40)):
            s = 25 + 40 * j + 20
            n = "facade_pleine" if j < 3 else "facade_baie"
            if k == 11 and j == 3:
                n = "facade_porte"
            x, y = pos(sg, s, 0)
            v = ((j - k) if sg > 0 else (j + k)) % 8
            if n == "facade_baie" and v in (3, 4, 7):       # losanges plus foncés, en diagonale
                n = "facade_bleue"
            bat.poser(n, round(x, 2), round(y, 2), zn(k), round(cap(sg, 0, -1), 2))
            if n.startswith("facade_b") and k and ((j - k) if sg > 0 else (j + k)) % 6 < 2 and not (k in (10, 11) and j < 6):
                bat.poser("loggia", round(x, 2), round(y, 2), zn(k), round(cap(sg, 0, -1), 2))
    for j in range(int((arete(sg, HV, 0) - 25) // 40)):
        bat.poser("facade_attique", *pos(sg, 45 + 40 * j, 0), zn(13), cap(sg, 0, -1))
    x, y = oaile(sg)
    n = "est" if sg > 0 else "ouest"
    bat.poser(f"bout_aile_{n}", x, y, 0)
    bat.poser(f"proue_{n}", *pos(sg, 780, 60), 0)
    bat.poser(f"exostructure_{n}", *pos(sg, 400, 0), 0)
    bat.poser(f"pointe_{n}", *pos(sg, 500, 40), 0)
    if sg < 0:
        bat.poser("terrasse_haute", *OT)
        for s, d in ((775, -45), (840, -40), (905, -30), (790, 20), (905, 60), (780, 90), (850, 120), (780, 160), (890, 180), (830, 190)):
            bat.poser("arbre", *pos(sg, s, d), Z0 + HV + 4, s * 7 % 360, 1.6)
        bat.poser("fontaine", *pos(sg, 850, 40), Z0 + HV + 4)
    cp = [Vector(pos(sg, *p)) for p in coupe_proue(sg, 0)]          # collisions de la proue au sol, jardin d'hiver
    for a, b in zip(cp, cp[1:]):
        c = (a + b) / 2
        bat.col((c.x, c.y, ILE_Z + 30), ((b - a).length + 2, 3, 62), math.atan2(b.y - a.y, b.x - a.x))
    for n, s, d in (("arbre", 822, 30), ("palmier", 826, 66), ("arbre", 822, 102), ("statue_griffon", 838, 134)) if sg > 0 else (("arbre", 818, 24), ("palmier", 822, 60), ("arbre", 816, 98), ("vasque", 815, 128)):
        bat.poser(n, *pos(sg, s, d), Z0)
    wcol(sg, 780, 860, 0, 150, ILE_Z - 2, Z0)
    for s, d in rive(sg, 0)[1:4]:
        x, y = pos(sg, s, d * 0.8)
        bat.col((x, y, ILE_Z + 20), (14, 14, 44), math.atan2(-C30, sg * S30))
bat.poser("etrave", 0, A, Z0)
bat.poser("faille", 0, OV, 0)
bat.poser("faille_bas", 0, OV, 0)
bat.poser("verriere", 0, OV, 0)
bat.poser("anneau_celeste", *CA)
bat.poser("portail", 0, YP, Z0)

# --- noyau : paliers, escaliers, flancs ----------------------------------------------------------------
CENTRES = ["vasque", "globe", "statue_heros", "statue_griffon"]
for k in range(N):
    z = zn(k)
    y186 = A - 186
    bat.poser("noyau_dalle", 0, y186, z) if k else None
    bat.col((0, A - 223, z - 1.5), (212, 74, 3))
    bat.poser("noyau_murs", 0, y186, z)
    for sg in (1, -1):
        bat.col((sg * 44, y186 + 48, z + 37), (2, 96, 80))
        for i in range(8):     # flancs du noyau
            t0 = 74 + 14 * i
            hw = min((t0 + 14) * T30 - 1, 108)
            bat.col((sg * (43 + hw) / 2, A - t0 - 7, z - 1.5), (hw - 43, 14, 3))
        n = ("statue_heros", "vasque", "vitrine", "statue_griffon", "globe")[(k + (sg > 0)) % 5]
        if k != 11:
            bat.poser(n, sg * 72, A - 160, z, 180 if n == "vasque" else 0)
            bat.poser(("tapis_bleu", "tapis_rouge")[k % 2], sg * 72, A - 160, z)
        bat.poser(("jardiniere", "vase")[k % 2], sg * 54, A - 118, z)
        bat.poser(suivant(["portrait_a", "niche", "portrait_b"], "c"), sg * 45.2, A - 160, z, 90 * sg)
        bat.poser("banc", sg * 48, A - 178, z, 90 * sg)
        bat.poser("jardiniere", sg * 96, A - 178, z)
        bat.poser(("banniere_bleue", "banniere_rouge")[k % 2], sg * 42.8, A - 160, z + (30 if sg < 0 else 40), -90 * sg)
        bat.poser("lampadaire", sg * 50, A - 188, z)
    bat.col((0, y186 + 95, z + 37), (90, 2, 80))
    bat.poser(CENTRES[k % 4], 0, A - 224, z)
    if k:
        bat.col((0, y186 + 0.6, z + 2.5), (12, 1.2, 5))
    if k < N - 1:
        bat.poser("volee", -24, y186, z)
        bat.poser("palier", 0, A - 116, z + 40)
        bat.poser("volee", 24, A - 116, z + 40, 180)
        bat.poser(FRESQUES[k % 6], 0, A - 92.1, z + 40)
        for x in (-28, 28):
            bat.poser(("portrait_a", "portrait_b")[(k + (x > 0)) % 2], x, A - 92.1, z + 40)
        for x in (-37, 37):
            bat.poser("lampadaire", x, A - 97, z + 40)
    else:
        bat.col((-24, y186 + 0.6, z + 2.5), (36, 1.2, 5))
        for x in (-34, -24, -14):
            bat.poser("jardiniere", x, y186 - 4, z)
    bat.point(f"Palier {k}", 30, A - 205, z)
    if k < N - 1:
        bat.point(f"Repos d'escalier {k}", 0, A - 104, z + 40)
    if k:
        for sg in (1, -1):
            bat.point(f"Galerie {k} {'Est' if sg > 0 else 'Ouest'}", *pos(sg, LK[sg][k] - 14, 118), z)
bat.col((0, A - 139, Z0 - 1.5), (86, 94, 3))
bat.poser("statue_griffon", 24, A - 172, Z0)
bat.poser("repere_ascenseur_o", 0, A - 200, zn(1) - 3)
bat.poser("repere_ascenseur_x", 60, A - 200, zn(1) - 3)

# --- atrium ------------------------------------------------------------------------------------------------
bat.poser("sol_atrium", 0, OAT, Z0)
for i in range(13):          # plancher de l'atrium
    t0 = 255 + 37.3 * i
    hw = max(8, (t0 + 37.3 - 260) * T30)
    bat.col((0, A - t0 - 18.7, Z0 - 1.5), (2 * hw, 37.4, 3))
tb = L0 * C30 + W * S30
for i in range(6):
    t0 = tb + PROUE * i / 6
    bat.col((0, A - t0 - PROUE / 12, Z0 - 1.5), (2 * X0 * (1 - i / 6), PROUE / 6 + 0.2, 3))
for sg in (1, -1):           # collisions de la faille au rez-de-chaussée
    a, b = faille(sg * 44 / X0), faille(sg)
    c = (a + b) / 2
    bat.col((c.x, c.y, Z0 + 48), ((b - a).length + 4, 2.4, 100), math.atan2(b.y - a.y, b.x - a.x))
for sg in (1, -1):
    x = sg * 45.5
    bat.col((x, YP + 1, Z0 + 45), (7, 3, 96))
bat.poser("fontaine", 0, A - CF, Z0)
for sg in (1, -1):
    for s in (365, 485, 575):
        bat.poser("colonne_atrium", *pos(sg, s, W + 8), Z0)
    bat.poser("gaine_ascenseur", *pos(sg, ASC, W + 13), Z0, cap(sg, 0, 1))
    bat.poser("aquarium", sg * 88, A - 742, Z0, 0)
    bat.poser("aquarium", sg * 128, A - 610, Z0, sg * 60)
    bat.poser("statue_heros", sg * 40, A - 715, Z0, 0)
    bat.poser("statue_griffon", sg * 40, A - 430, Z0, 0)
    bat.poser("comptoir", sg * 78, A - 690, Z0, sg * -20)
    bat.poser("crane_geant", sg * 185, A - 700, Z0, sg * 25)
    for x, t, n, d in ((150, 742, "canape", 0), (62, 520, "canape", 90), (62, 600, "canape", 90), (105, 660, "canape", 30), (200, 742, "canape", 0),
                       (52, 480, "arbre", 0), (52, 640, "arbre", 0), (118, 560, "palmier", 0), (165, 665, "palmier", 0), (225, 730, "palmier", 0), (90, 500, "palmier", 0),
                       (30, 340, "palmier", 0), (18, 300, "vase", 0), (60, 400, "arbre", 0), (30, 385, "banc", 90), (30, 470, "banc", 90), (40, 760, "jardiniere", 0),
                       (24, 660, "lampadaire", 0), (24, 700, "lampadaire", 0), (24, 380, "lampadaire", 0), (24, 340, "lampadaire", 0), (24, 420, "lampadaire", 0),
                       (92, 560, "vitrine", 90), (92, 590, "vitrine", 90), (92, 530, "vitrine", 90), (150, 700, "statue_heros", 0), (118, 700, "vasque", 0),
                       (70, 440, "armure", 0), (76, 460, "armure", 0), (64, 420, "armure", 0), (175, 720, "banc", 0), (60, 720, "massif", 0), (110, 720, "massif", 0),
                       (60, 670, "borne_quetes", 0), (66, 672, "borne_quetes", 0), (150, 610, "vase", 0), (210, 690, "jardiniere", 0), (240, 748, "vase", 0)):
        bat.poser(n, sg * x, A - t, Z0, sg * d)
    for k, s in ((3, 325), (3, 525), (5, 425), (7, 325), (7, 525), (9, 425), (11, 325), (11, 525)):
        bat.poser("grande_banniere", *pos(sg, s, W + 5), zn(k) - 12, cap(sg, 0, 1))
bat.poser("squelette_dragon", 0, YD, HD)
bat.poser("lustre_geant", 0, YL, zn(12) + 10)
bat.point("Atrium Est", 110, A - 640, Z0)
bat.point("Atrium Ouest", -110, A - 640, Z0)

# --- plateforme et dirigeable ---------------------------------------------------------------------------------
x, y = pos(1, PS, PD)
bat.poser("plateforme", x, y, zn(12), cap(1, -1, 0))
rondelle(x, y, zn(12), PR, 4)
bat.point("Plateforme d'envol", x, y, zn(12))
P12 = Salle(1, 12, PS, PS, "plateforme", True)
for s, d, n, f in ((30, 100, "griffon", "s+"), (-20, 120, "griffon", 40), (30, 20, "griffon", "s-"), (-60, 100, "coffre", "s-"), (-50, 20, "tonneaux", "in"),
                   (0, 142, "sellerie", "out"), (55, 40, "jardiniere", "in"), (55, 90, "jardiniere", "in"), (68, 65, "banc", "s-"), (-20, -8, "banc", "in"),
                   (20, -8, "lampadaire", "in"), (20, 138, "lampadaire", "out"), (-40, 128, "coffre", "out"), (-68, 35, "banniere_sol", "s+"), (-68, 95, "banniere_sol", "s+")):
    if n in bat.kits:
        P12.p(n, s, d, f)
bat.poser("dirigeable", *pos(1, PS + PR + 122, PD), zn(12) + 37, cap(1, 1, 0))

# --- restaurant ---------------------------------------------------------------------------------------------------
xr, yr, zr = 0, A - RT, zn(11)


def hors_tour_c(x, t):
    return abs(x) * C30 - t * S30 > 16


bat.poser("restaurant_coque", xr, yr, zr)
for sg in (1, -1):             # plancher : bandes parallèles aux façades, jamais à l'intérieur du V
    for i in range(16):
        h_ = math.sqrt(max(100, RR ** 2 - (RT * S30 + 10 * i + 5) ** 2))
        wcol(sg, RT * C30 - h_, RT * C30 + h_, -10 * (i + 1), -10 * i, zr - 3, zr)
for a, b in zip(SOL_R, SOL_R[1:]):          # vitrage et compléments de plancher
    m_ = (a + b) / 2
    rz = math.atan2(b.y - a.y, b.x - a.x)
    bat.col((xr + m_.x, yr + m_.y, zr + 21), ((b - a).length + 2, 2.4, 44), rz)
    n_ = -Vector((m_.x, m_.y, 0)).normalized()
    n_ = Vector((-math.sin(rz), math.cos(rz), 0)) * (1 if n_.dot(Vector((-math.sin(rz), math.cos(rz), 0))) > 0 else -1)
    if abs(a.x) > 60 or abs(b.x) > 60:
        c = m_ + n_ * 14
        if hors_tour_c(c.x + xr, A - yr - c.y):
            bat.col((xr + c.x, yr + c.y, zr - 1.5), ((b - a).length - 24, 28, 3), rz)
for d in (0.72, 0.84, 0.94):                 # proue du prisme
    a = SOL_R[4]
    bat.col((xr + a.x * d, yr + a.y * d, zr - 1.5), (150 * (1.06 - d) + 14, 44, 3), math.atan2(a.y, a.x) + math.pi / 2)
bat.poser("telescope", xr + SOL_R[4].x * 0.8, yr + SOL_R[4].y * 0.8, zr, 180 - 26)
bat.poser("statue_griffon", xr + SOL_R[4].x * 0.69, yr + SOL_R[4].y * 0.69, zr, 180 - 26)
for sx in (-1, 1):
    bat.poser("jardiniere", xr + SOL_R[4].x * 0.77 + sx * 20, yr + SOL_R[4].y * 0.77 - sx * 9, zr)


def hors_tour(x, t, marge):
    """Distance à la façade, côté extérieur du V."""
    return abs(x) * C30 - t * S30 > marge if t > 0 else True


r = random.Random("restaurant")
for ray, nb, liste in ((172, 34, ("table_resto",)), (140, 22, ("table_resto", "table_resto", "vasque", "table_resto", "arbre")), (104, 16, ("table_resto", "canape", "jardiniere", "table_ronde"))):
    for i in range(nb):
        u = math.tau * (i + 0.5) / nb
        x, y = xr + ray * math.sin(u), yr + ray * math.cos(u)
        t = A - y
        if hors_tour(x, t, 18) and not (120 < t < 172 and abs(x) < 125):
            n = liste[i % len(liste)]
            bat.poser(n, round(x, 1), round(y, 1), zr, -math.degrees(u) + (0 if n != "canape" else 180))
for i in range(24):
    u = math.tau * (i + 0.5) / 24
    x, y = xr + 187 * math.sin(u), yr + 187 * math.cos(u)
    if hors_tour(x, A - y, 8):
        bat.poser(("jardiniere", "lampadaire")[i % 2], round(x, 1), round(y, 1), zr, -math.degrees(u) + 180)
for sg in (1, -1):
    def pr(n, s, d, f, dz=0.0):
        bat.poser(n, *pos(sg, s, d), zr + dz, cap(sg, *DIR[f]))
    pr("bar", 95, -10, "out")
    pr("bar", 115, -10, "out")
    pr("piano" if sg > 0 else "aquarium", 60, -44 if sg > 0 else -30, "out")
    for s in (45, 125):
        pr("fresque_cristal" if s == 45 else "fresque_cite", s, -0.9, "out")
    pr("niche", 78, -0.9, "out")
    pr("statue_heros", 190, -14, "out")
    pr("jardiniere", 150, -5, "out")
    pr("jardiniere", 181, -5, "out")
    bat.point(f"Restaurant panoramique {'Est' if sg > 0 else 'Ouest'}", *pos(sg, 165, -40), zr)
bat.point("Restaurant panoramique (arrière)", 0, A + 78, zr)
for i in range(7):
    u = math.radians(-120 + 40 * i)
    x, y = xr + 122 * math.sin(u), yr + 122 * math.cos(u)
    if hors_tour(x, A - y, 14):
        bat.poser("lustre", x, y, zr - 31)

# --- île, pont, lagon -----------------------------------------------------------------------------------------------
bat.poser("lagon", 0, 0, 0)
for sx in (-555, 555):
    bat.col((sx, 0, 0.75), (10, 1500, 3.5))
bat.col((0, 745, 0.75), (1100, 10, 3.5))
for sx in (-291, 291):
    bat.col((sx, -745, 0.75), (518, 10, 3.5))
bat.poser("ile", 0, CI, ILE_Z)
rondelle(0, CI, ILE_Z, RI, 11)
for i in range(24):
    u = math.tau * i / 24 - math.pi / 2
    x, y = (RI - 1.5) * math.cos(u), CI + (RI - 1.5) * math.sin(u)
    if i == 0:
        continue
    bat.poser("balustrade_ile", x, y, ILE_Z, math.degrees(u) + 90)
for sx in (-1, 1):
    bat.poser("balustrade_courte", sx * 51.5, CI - RI + 1.5, ILE_Z)
    bat.poser("statue_griffon", sx * 42, CI - RI + 14, ILE_Z)
for i in range(5):
    bat.poser("pont", 0, CI - RI - 30 - 60 * i, ILE_Z)
yb = CI - RI - 300
bat.poser("rampe_pont", 0, yb, ILE_Z)
for i in range(48):          # couronne plantée
    u = math.tau * (i + 0.5) / 48
    x, y = 502 * math.cos(u), CI + 502 * math.sin(u)
    if y < -290 and abs(x) < 130:
        continue
    bat.poser("palmier" if i % 2 else "arbre", round(x, 1), round(y, 1), ILE_Z, 47 * i)
for sx in (-1, 1):
    for i in range(6):
        y = -372 + 30 * i
        bat.poser(("palmier", "statue_heros")[i % 2], sx * 46, y, ILE_Z, 0 if i % 2 else 90 * sx)
        bat.poser("lampadaire", sx * 38, y + 15, ILE_Z, 90 * sx)
    for x, y, n, d in ((76, -285, "miroir_eau", 0), (150, -290, "fontaine", 0), (205, -320, "arbre", 0), (110, -225, "massif", 0), (215, -270, "banc", 0), (225, -225, "statue_griffon", 0), (110, -340, "banc", 180), (115, -245, "banc", 90),
                       (300, -215, "vasque", 0), (290, -265, "arbre", 0), (340, -170, "palmier", 0), (400, -110, "statue_heros", 0), (440, 0, "vasque", 0), (430, 120, "arbre", 0),
                       (360, 60, "palmier", 0), (350, 160, "massif", 60), (330, 250, "statue_griffon", 90), (400, 230, "banc", 90), (290, 340, "vasque", 0), (330, 400, "arbre", 0),
                       (230, 430, "palmier", 0), (200, 520, "statue_heros", 180), (120, 560, "arbre", 0), (100, 630, "banc", 180), (260, 520, "massif", 120), (180, 600, "vasque", 0),
                       (420, 330, "palmier", 0), (300, 470, "banc", 45)):
        bat.poser(n, sx * x, y, ILE_Z, sx * d)
OBST = [(x, y) for n, x, y, z, *_ in bat.placements if z == ILE_Z and n in ("statue_heros", "statue_griffon", "vasque", "fontaine", "banc", "massif", "mat", "arbre", "palmier")]
nbp = 0
for sg in (1, -1):           # jardins à la française le long des ailes
    for i in range(12):
        for j in range(30):
            d, s = -(100 + 46 * i), -330 + 46 * j
            x, y = pos(sg, s, d)
            if sg * x < 27 or math.hypot(x, y - CI) > 462 or y < -215:
                continue
            if any(math.hypot(x - a, y - b) < (44 if abs(a) == 150 else 27) for a, b in OBST):
                bat.poser("pavage", round(x, 1), round(y, 1), ILE_Z, cap(sg, 0, -1))
                continue
            bat.poser("parterre", round(x, 1), round(y, 1), ILE_Z, cap(sg, 0, -1))
            nbp += 1
            if (i + j) % 3 == 0:
                bat.poser(("arbre", "palmier")[j % 2], round(x, 1), round(y + 6, 1), ILE_Z + 0.7, 50 * j)
for i in range(-9, 10):      # parvis pavé
    for j in range(5):
        x, y = 46 * i, -345 + 46 * j
        if abs(i) < 1 or math.hypot(x, y - CI) > 512 or y > -150 or abs(x) > 300:
            continue
        bat.poser("pavage", x, y, ILE_Z)
bat.point("Jardins de l'île (arrière)", 0, 668, ILE_Z)
bat.point("Jardins de l'île (Est)", 410, 170, ILE_Z)
bat.point("Jardins de l'île (Ouest)", -410, 170, ILE_Z)


# --- loges : les triangles vitrés au bout des étages --------------------------------------------------
for k in range(N):
    for sg in (1, -1):
        so, si = arete(sg, F * k, 0), arete(sg, F * k, 1)
        e_ = abs(so - si)
        if k == 0 or e_ < 28:
            continue
        d = 20 if so > si else 88 if (k, sg) in MURS_PLEINS else 112
        s = min(so, si) + e_ * 0.36
        n = ("telescope", "statue_heros", "vasque", "arbre", "statue_griffon")[k % 5] if e_ > 60 else ("jardiniere", "vase", "buste")[k % 3]
        bat.poser(n, *pos(sg, s, d), zn(k), cap(sg, 1, 0) if n == "telescope" else cap(sg, -1, 0))
        if e_ > 60:
            dd = 14 if d < 50 else -14
            bat.poser("jardiniere", *pos(sg, s - e_ * 0.12, d + dd * 1.4), zn(k))
            bat.poser("lampadaire", *pos(sg, s + e_ * 0.2, d - dd * 0.4 if d > 50 else 8), zn(k), cap(sg, -1, 0))

def dans_proue(x, y, m=20):
    for sg in (1, -1):
        t, xx = A - y, sg * x
        s_, d_ = t * C30 + xx * S30, t * S30 - xx * C30
        if 760 < s_ < 885 + m and -10 - m < d_ < 185 + m:
            return True
    return False


bat.placements[:] = [p for p in bat.placements if not (p[3] == ILE_Z and p[0] not in ("ile", "pont", "rampe_pont") and dans_proue(p[1], p[2]))]

# --- comblement : tout espace libre de plus de 40 x 40 studs reçoit un point d'intérêt --------------------------
def emprises():
    r = {}
    for nom, kit in bat.kits.items():
        v = [w.co for bm, _ in kit.groups.values() for w in bm.verts if 0.35 < w.co.z < 9]
        if v:
            r[nom] = (min(p.x for p in v), max(p.x for p in v), min(p.y for p in v), max(p.y for p in v))
    return r


def combler():
    emp, total = emprises(), 0
    par_z = {}
    for n, x, y, z, rot, e in bat.placements:
        if n in emp and not n.startswith(("facade", "bout_aile", "proue", "exo", "faille")):
            par_z.setdefault(round(z), []).append((n, x, y, rot, e))
    motifs = [("ilot_salon", None), ("statue_heros", "rouge"), ("ilot_expo", None), ("ilot_jardin", None), ("muret_plante", None), ("globe", "bleu"),
              ("ilot_salon", None), ("statue_griffon", "bleu"), ("ilot_expo", None), ("vasque", None), ("muret_plante", None), ("ilot_jardin", None)]
    im = 0
    for R in salles:
        if R.nom in ("Stand de tir",):
            continue
        ns, nd = int(R.L // 4), 21
        occ = [[False] * nd for _ in range(ns)]
        for n, x, y, rot, e in par_z.get(round(R.z), []):
            c, t = math.cos(math.radians(rot)), math.sin(math.radians(rot))
            x0, x1, y0, y1 = (v * e for v in emp[n])
            sd = []
            for px, py in ((x0, y0), (x1, y0), (x1, y1), (x0, y1)):
                wx, wy = x + px * c - py * t, y + px * t + py * c
                tt, xx = A - wy, R.sg * wx
                sd.append((tt * C30 + xx * S30 - R.s0, tt * S30 - xx * C30))
            a0, a1, b0, b1 = min(p[0] for p in sd), max(p[0] for p in sd), min(p[1] for p in sd), max(p[1] for p in sd)
            for i in range(max(0, int(a0 // 4)), min(ns, int(a1 // 4) + 1)):
                for j in range(max(0, int((b0 - 8) // 4)), min(nd, int((b1 - 8) // 4) + 1)):
                    occ[i][j] = True
        for _ in range(16):
            best = None
            dt = [[0 if occ[i][j] else 99 for j in range(nd)] for i in range(ns)]      # distance au premier meuble, en cases
            for i in range(ns):
                for j in range(nd):
                    for a, b in ((-1, 0), (-1, -1), (-1, 1), (0, -1)):
                        if 0 <= i + a and 0 <= j + b < nd:
                            dt[i][j] = min(dt[i][j], dt[i + a][j + b] + 1)
            for i in reversed(range(ns)):
                for j in reversed(range(nd)):
                    for a, b in ((1, 0), (1, 1), (1, -1), (0, 1)):
                        if i + a < ns and 0 <= j + b < nd:
                            dt[i][j] = min(dt[i][j], dt[i + a][j + b] + 1)
            for i in range(3, ns - 3):
                for j in range(3, nd - 2):
                    if not occ[i][j]:
                        cle = (min(dt[i][j], i + 1, ns - i), -abs(j - nd / 2))
                        if best is None or cle > best[0]:
                            best = (cle, i, j)
            if best is None or best[0][0] < 4:           # moins de 16 studs libres de chaque côté
                break
            _, i, j = best
            s_, d_ = 4 * i + 2, 8 + 4 * j + 2
            n, tapis = motifs[im % len(motifs)]
            im += 1
            if tapis:
                R.tapis(tapis, s_, d_)
            R.p(n, s_, d_, "in")
            if n == "muret_plante":
                R.p("canape", s_, d_ - 6, "out")
                R.p("buste", s_ + 15, d_, "in")
            elif not n.startswith("ilot"):
                for v in (-1, 1):
                    R.p(("jardiniere", "banc", "buste")[im % 3], s_ + 13 * v, d_, "in")
            total += 1
            for a in range(max(0, i - 3), min(ns, i + 4)):
                for b in range(max(0, j - 2), min(nd, j + 3)):
                    occ[a][b] = True
    print("COMBLEMENT", total, "compositions ajoutées")


combler()

HEROS, nh = ["statue_heros", "statue_garde", "statue_mage", "statue_archere"], 0
for i, p_ in enumerate(bat.placements):
    if p_[0] == "statue_heros":
        bat.placements[i] = (HEROS[(nh // 2) % 4], *p_[1:])   # par paires, pour garder la symétrie
        nh += 1


# =============================================================================
# VÉRIFICATIONS, VUES, EXPORT
# =============================================================================

# =============================================================================
# PHASE 2 : PIÈCES DÉTAILLÉES (même encombrement, mêmes collisions, mêmes lumières)
# =============================================================================
V3 = Vector
TAU = math.tau
FX = Matrix.Rotation(math.pi / 2, 4, "X")            # plan XY -> plan XZ, saillie vers -Y


def TR(x=0, y=0, z=0, deg=0):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(deg), 4, "Z")


def refaire(nom):
    """Vide la géométrie d'une pièce ; garde collisions et lumières."""
    k = bat.kits[nom]
    for bm, _ in k.groups.values():
        bm.free()
    k.groups.clear()
    return Q(nom, k.fichier)


def variante(nom, nouveau):
    a = bat.kits[nom]
    b = bat.kit(nouveau, a.fichier)
    b.collisions, b.lumieres = list(a.collisions), list(a.lumieres)
    return Q(nouveau, a.fichier)


def varier(nom, autres):
    """Répartit au hasard, de façon reproductible, les poses d'une pièce entre ses variantes."""
    r = random.Random("varier" + nom)
    choix = [nom, *autres]
    for i, p in enumerate(bat.placements):
        if p[0] == nom:
            bat.placements[i] = (r.choice(choix), *p[1:])


def changer(nom, **mats):
    """Change la matière d'une pièce sans toucher à sa forme."""
    g = bat.kits[nom].groups
    for a, b in mats.items():
        if a in g:
            assert b not in g, (nom, a, b)
            g[b] = g.pop(a)


def anneau_or(k, mat, r, z, e=0.16, n=32, m=None):
    D.tour(k, mat, [(r - e * .6, z - e), (r + e * .5, z - e * .9), (r + e, z), (r + e * .5, z + e * .9), (r - e * .6, z + e)], n, m, bouchons=False)


def rosace(k, mat, r, m, ep=0.2, nb=8, n=32):
    """Fleur ciselée à plat (plan XY de m, saillie +Z)."""
    D.tour(k, mat, [(r, 0), (r * .66, ep), (r * .28, ep * .6), (.001, ep * 1.6)], n, m,
           lambda a, t, z: .62 + .38 * abs(math.cos(nb / 2 * a)) ** .8 if t < .45 else 1, bouchons=False)


def petale(k, mat, l, w, m, ep=.25, n=4):
    """Pétale bombé à nervure (plan XY de m), pointe vers +Y."""
    f = lambda u, v: ((2 * u - 1) * w * math.sin(math.pi * (.08 + .92 * v)) ** .7, l * v, ep * (1 - (2 * u - 1) ** 2) * math.sin(math.pi * (.1 + .8 * v)) - .02)
    D.grille(k, mat, f, 2, n - 1, m)


def cadre_or(k, mat, lx, ly, m, s=0.3, h=0.22):
    """Moulure fine rectangulaire posée sur le plan XY de m."""
    a, b = lx / 2, ly / 2
    D.moulure(k, mat, [(0, 0), (s * .25, h * .7), (s * .5, h), (s * .75, h * .7), (s, 0)], [(-a, -b, 0), (a, -b, 0), (a, b, 0), (-a, b, 0)], True, m)


def volutes(k, mat, e, m, ep=0.09, n=12):
    """Deux volutes affrontées et une palmette (plan XZ de m, vers -Y), largeur 4 e."""
    for s in (-1, 1):
        D.spirale(k, mat, (s * 1.15 * e, 0, 0), .62 * e, 1.5, ep * e, m, s, 0 if s > 0 else math.pi, n)
        D.tube(k, mat, [(s * x * e, 0, z * e) for x, z in ((1.75, 0), (1.9, .5), (2.4, .75), (2.9, .6))], lambda t: ep * e * (1 - .7 * t), 6, m)
    D.acanthe(k, mat, 1.3 * e, .9 * e, (m or Matrix()) @ Matrix.Translation((0, 0, -.45 * e)), .12, 2, 4, 5)


def limbe(k, mat, p, az, L, l, montee, chute, m=None, nu=4, nv=8, dents=0.0, pli=0.25, dessous=None):
    """Feuille large arquée : part de p dans la direction az, monte puis retombe. Deux faces."""
    c, s = math.cos(az), math.sin(az)

    def f(u, v, dz=0.0):
        a = 2 * u - 1
        w = l / 2 * math.sin(math.pi * min(1, .06 + .94 * v ** .8)) ** .75 * (1 - dents * (v * nv % 1 > .5) * abs(a))
        r = L * (v - .18 * v * v)
        z = montee * math.sin(math.pi * .62 * v) - chute * v ** 2.6 - pli * w * (1 - abs(a)) + dz + .04 * l * math.sin(v * 17) * abs(a)
        return (p[0] + c * r - s * a * w, p[1] + s * r + c * a * w, p[2] + z)
    D.grille(k, mat, f, nu, nv, m)
    D.grille(k, dessous or mat, lambda u, v: f(1 - u, v, -.05), nu, nv, m)


def fleur(k, mat, coeur, c, r, m0=None, nb=6, incl=0.0, az=0.0, rangs=2):
    """Fleur ouverte à deux rangs de pétales creusés."""
    m = (m0 or Matrix()) @ Matrix.Translation(c) @ Matrix.Rotation(az, 4, "Z") @ Matrix.Rotation(incl, 4, "Y")
    for j, (e, h) in enumerate(((1.0, .25), (.62, .6))[:rangs]):
        for i in range(nb):
            a = TAU * (i + .5 * j) / nb
            q = m @ Matrix.Rotation(a, 4, "Z")
            f = lambda u, v, g=0: (r * e * v, (2 * u - 1) * r * e * .5 * math.sin(math.pi * (.12 + .8 * v)), r * (h * v ** 1.6 + .18 * abs(2 * u - 1) * v - g))
            D.grille(k, mat, f, 2, 2, q)
            D.grille(k, mat, lambda u, v: f(1 - u, v, .02), 2, 2, q)
    D.bille(k, coeur, (0, 0, r * .16), r * .22, 5, m)


def capiton(k, mat, L, P, z, h, nx, ny=2, m=None, nu=None, creux=.22):
    """Coussin capitonné posé à z."""
    D.grille(k, mat, lambda u, v: ((u - .5) * L, (v - .5) * P, z + h * (1 - abs(2 * u - 1) ** 9) ** .5 * (1 - abs(2 * v - 1) ** 6) ** .5
             * (1 - creux + creux * min(1, abs(math.sin(math.pi * nx * u)) ** .6 * .8 + abs(math.sin(math.pi * ny * v)) ** .6 * .4))), nu or nx * 6, 8, m)


# --- mobilier de circulation ---------------------------------------------------------------------
q = refaire("lampadaire")
k = q.k
D.tour(k, "MarbreB", [(1.35, 0), (1.35, .25), (1.2, .4), (1.05, .45), (1.05, .7), (.85, .95), (.7, 1.0)], 32)
D.tour(k, "Cisele", [(.62, .98), (.7, 1.1), (.42, 1.35), (.34, 1.7), (.62, 2.1), (.66, 2.45), (.46, 2.85), (.26, 3.1), (.36, 3.2), (.36, 3.35), (.22, 3.5)], 15,
       module=lambda a, t, z: 1 + (.10 * abs(math.sin(5 * a)) if 1.7 < z < 2.9 else 0))
D.tour(k, "Or", [(.2 - .05 * i / 11, 3.4 + 3.7 * i / 11) for i in range(12)], 6, module=lambda a, t, z: 1 + .22 * math.cos(4 * a - t * 16))
D.tour(k, "Cisele", [(.16, 7.0), (.34, 7.1), (.34, 7.25), (.2, 7.4), (.3, 7.6), (.62, 7.85), (.66, 8.0)], 16, bouchons=False)
for i in range(6):                                   # corolle de cristal doré autour de la flamme
    m = TR(0, 0, 7.6, 60 * i)
    D.acanthe(k, "Or", 1.7, .72, m @ Matrix.Translation((0, -.42, 0)), .5, 2, 3, 5)
    D.tube(k, "Or", [m @ V3(p) for p in ((0, -.6, .3), (0, -1.02, 1.1), (0, -.95, 2.1), (0, -.35, 2.95), (0, -.08, 3.1))], .055, 4)
D.tour(k, "NeonOr", [(.12, 7.75), (.48, 8.25), (.72, 9.05), (.5, 9.9), (.16, 10.5), (.001, 10.7)], 12, bouchons=False)
D.tour(k, "Cisele", [(.3, 10.5), (.34, 10.65), (.14, 10.85), (.2, 11.05), (.001, 11.5)], 10)

q = refaire("banc")
k = q.k
for s in (-1, 1):
    x = 4.1 * s
    for y in (-1, 1):
        D.tour(k, "Cisele", [(.22, 0), (.3, .12), (.16, .3), (.34, .75), (.2, 1.1), (.3, 1.3)], 10, TR(x, .95 * y), D.godrons(5, .1))
    D.boite(k, "MarbreB", (x, 0, 1.42), (1.1, 2.7, .28), .08)
    D.tour(k, "Azur", [(.62, -1.2), (.7, -1.05), (.7, 1.05), (.62, 1.2)], 14, TR(s * 4.75, 0, 2.75) @ FX)     # traversin roulé
    for y in (-1, 1):
        rosace(k, "Cisele", .55, TR(s * 4.75, 0, 2.75, 0 if y < 0 else 180) @ Matrix.Translation((0, -1.2, 0)) @ FX, .14, 6, 8)
D.boite(k, "MarbreB", (0, 0, 1.42), (9.6, 2.4, .3), .1)
D.moulure(k, "Cisele", [(0, 0), (.14, .05), (.1, .16), (.16, .28), (0, .32)], D.cadre_rect(0, 0, 9.6, 2.4, 1.3), True)
capiton(k, "Azur", 9.0, 2.35, 1.62, .72, 6, 2, nu=10)
for s in (-1, 1):
    for x, h in ((-3.1, .6), (0, 1.0), (3.1, .6)):
        for a in (-.9, 0, .9):
            petale(k, "Cisele", h, .2, TR(0, 0, 1.3, 0 if s < 0 else 180) @ Matrix.Translation((x, -1.22, 0)) @ FX @ Matrix.Rotation(math.pi + a, 4, "Z"), .12, 3)


def bac(k, r, h, m=None):
    """Bac rond en marbre à godrons, ceinture ciselée et quatre masques."""
    D.tour(k, "MarbreB", [(r * .62, 0), (r * .7, h * .05), (r * .7, h * .1), (r * .58, h * .16), (r * .74, h * .26), (r * .92, h * .5), (r * .98, h * .72), (r * .94, h * .86), (r * 1.06, h * .92),
                          (r * 1.08, h), (r * .92, h), (r * .88, h * .9)], 28, m, lambda a, t, z: 1 + (.05 * (abs(math.sin(10 * a)) - .5) if h * .2 < z < h * .6 else 0))
    D.tour(k, "Cisele", [(r * .96, h * .66), (r * 1.03, h * .69), (r * 1.03, h * .8), (r * .95, h * .84)], 28, m, bouchons=False)


def plante(q, genre, graine, z=3.7, e=1.0):
    k, r = q.k, random.Random(graine)
    if genre == 0:       # grandes palmes nervurées
        for i in range(15):
            az, L = i * 2.4 + r.uniform(-.2, .2), r.uniform(3.6, 5.6) * e
            haut = i / 15
            limbe(k, "Feuille" if i % 3 else "Feuille2", (.3 * math.cos(az), .3 * math.sin(az), z), az, L * (1.1 - .5 * haut), 1.5 * e, (2.4 + 4.6 * haut) * e, (2.2 - 1.2 * haut) * e, nu=4, nv=7)
    elif genre == 1:     # fougères : folioles fines le long d'une nervure
        for i in range(12):
            az, L, H = i * 2.4 + r.uniform(-.2, .2), r.uniform(3.6, 5) * e, r.uniform(2.4, 5.6) * e
            c, s = math.cos(az), math.sin(az)
            pt = lambda v: V3((c * L * v, s * L * v, z + H * math.sin(math.pi * .7 * v) - .8 * v ** 3))
            D.tube(k, "Feuille", [pt(v / 6) for v in range(7)], lambda t: .07 * (1 - .8 * t), 4)
            for j in range(1, 13):
                p, l_ = pt(j / 13), 1.5 * e * math.sin(math.pi * (j / 13) ** .7) + .25
                for g in (-1, 1):
                    d = V3((c * .55 - s * g, s * .55 + c * g, -.18)).normalized()
                    t = V3((c, s, .1)) * .2 * e
                    bm = k.bm("Feuille" if (i + j) % 2 else "Feuille2")
                    a, b, u, w = p, p + d * l_ * .5 + t + V3((0, 0, .1)), p + d * l_, p + d * l_ * .5 - t + V3((0, 0, .1))
                    v = [bm.verts.new(x) for x in (a, b, u, w)]
                    bm.faces.new(v)
                    v = [bm.verts.new(x - V3((0, 0, .03))) for x in (a, w, u, b)]
                    bm.faces.new(v)
    else:                # buisson fleuri
        for i in range(7):
            a, d, h = i * TAU / 7, r.uniform(.5, 1.9) * e, r.uniform(1.4, 4) * e
            D.feuilles(k, "Feuille" if i % 2 else "Feuille2", (d * math.cos(a), d * math.sin(a), z + h), 1.5 * e, 30, 1.1 * e, r)
            D.tube(k, "Feuille", [(0, 0, z), (d * .7 * math.cos(a), d * .7 * math.sin(a), z + h * .7), (d * math.cos(a), d * math.sin(a), z + h)], .08, 4)
    return r


for nom_, g_ in (("jardiniere", 0), ("jardiniere_2", 1), ("jardiniere_3", 2)):
    q = refaire(nom_) if not g_ else variante("jardiniere", nom_)
    bac(q.k, 3.3, 3.8)
    q.l("Terre" if g_ == 2 else "Haie" if g_ == 1 else "Terre", [(2.9, 3.5), (.1, 3.8)], n=16)
    r_ = plante(q, g_, "plante" + nom_)
    if g_ == 2:
        for i in range(9):
            a, d = r_.uniform(0, TAU), r_.uniform(.8, 2.9)
            fleur(q.k, "Papier", "Cisele", (d * math.cos(a), d * math.sin(a), 8.6 - .5 * d + r_.uniform(-.8, .5)), .6, incl=.5, az=a, nb=5, rangs=1)
varier("jardiniere", ["jardiniere_2", "jardiniere_3"])

for nom_, corps, fl in (("vase", "BleuM", "Papier"), ("vase_2", "MarbreB", "Rouge"), ("vase_3", "Turquoise", "Lin")):
    q = refaire(nom_) if nom_ == "vase" else variante("vase", nom_)
    k, r = q.k, random.Random(nom_)
    D.tour(k, "Cisele", [(1.7, 0), (1.7, .3), (1.5, .45), (1.1, .6), (.9, .9)], 20)
    p = [(.85, .8), (.8, 1.0), (1.2, 1.35), (1.8, 2.2), (2.25, 3.4), (2.35, 4.4), (2.15, 5.5), (1.5, 6.6), (1.0, 7.3), (.92, 7.9), (1.1, 8.5), (1.6, 9.0), (1.66, 9.15), (1.4, 9.15), (.95, 8.4)]
    D.tour(k, corps, p, 20, module=lambda a, t, z: 1 + (.05 * (abs(math.sin(9 * a)) - .5) if z < 3 else 0), bouchons=False)
    D.tour(k, "Cisele", [(2.3, 3.95), (2.42, 4.05), (2.44, 4.75), (2.24, 5.1)], 28, bouchons=False)
    anneau_or(k, "Cisele", 1.02, 7.25, .12, 18)
    for s in (-1, 1):
        D.tube(k, "Cisele", [(s * x, 0, z) for x, z in ((1.9, 5.7), (2.6, 5.9), (3.0, 6.7), (2.7, 7.7), (1.9, 8.1), (1.2, 7.7))], lambda t: .2 - .08 * abs(2 * t - 1), 6)
        D.spirale(k, "Cisele", (s * 2.45, 0, 7.3), .34, 1.3, .08, None, s, 0, 9)
    for i in range(7):
        a, h, d = i * TAU / 7 + r.uniform(-.2, .2), r.uniform(2.4, 4.4), r.uniform(.4, 2.1)
        c, s = math.cos(a), math.sin(a)
        D.tube(k, "Feuille", [(0, 0, 8.4), (c * d * .4, s * d * .4, 9 + h * .6), (c * d, s * d, 9 + h)], .06, 4)
        fleur(k, fl, "Cisele", (c * d, s * d, 9 + h), .95, incl=.35 * d, az=a, nb=6, rangs=1)
        limbe(k, "Feuille", (c * .5, s * .5, 8.8), a + .35, 2.3, .9, 1.5, 1.4, nu=2, nv=5)
varier("vase", ["vase_2", "vase_3"])


# --- arbres ----------------------------------------------------------------------------------------
def ramure(k, graine, etages, taille=1.25, nb=90):
    """Tronc noueux, branches, touffes de vraies feuilles sur un coeur sombre. etages : [(x, y, z, rayon)]."""
    r = random.Random(graine)
    for i, (x, y, z, ra) in enumerate(etages):
        k.blob("Haie", None, (x, y, z), ra * .62, .72, .3, sub=2, seed=i)
        D.feuilles(k, "Feuille" if i % 2 else "Feuille2", (x, y, z), ra * 1.06, nb, taille, r, .74)


for nom_, gr in (("arbre", 1), ("arbre_2", 2)):
    q = refaire(nom_) if gr == 1 else variante("arbre", nom_)
    k, r = q.k, random.Random(nom_)
    D.tour(k, "MarbreB", [(4.6, 0), (5.2, .25), (5.2, .6), (4.8, .85), (4.75, 1.7), (5.1, 1.95), (5.5, 2.2), (5.45, 2.5), (4.7, 2.5), (4.5, 2.0)], 40)
    D.tour(k, "Terre", [(4.6, 2.1), (.1, 2.5)], 20, bouchons=False)
    D.tour(k, "Cisele", [(4.7, .95), (4.86, 1.0), (4.86, 1.55), (4.72, 1.62)], 40, bouchons=False)
    tr = [(0, 0, 1.8), (.3, .1, 3.5), (.6, .3, 7), (.1, .6, 11), (-.3, .6, 15), (.2, .2, 20)] if gr == 1 else [(0, 0, 1.8), (-.4, .2, 3.5), (-1.0, .1, 7), (-.4, -.5, 11), (.5, -.2, 15), (.2, .3, 20)]
    D.tour(k, "Ecorce", [(2.3, 1.9), (1.7, 2.5), (1.35, 3.6)], 18, module=lambda a, t, z: 1 + .22 * math.cos(5 * a + gr) * (1 - t), bouchons=False)
    D.tube(k, "Ecorce", tr, lambda t: 1.3 - .75 * t, 12)
    et = [(0, 0, 25.4, 4.2)]
    for i in range(7):
        a = i * TAU / 7 + r.uniform(-.25, .25)
        d, z = r.uniform(5, 6.8), 16 + r.uniform(-.8, 3)
        D.tube(k, "Ecorce", [(0, .4, 10 + r.uniform(0, 3)), (d * .5 * math.cos(a), d * .5 * math.sin(a), z - 2.6), (d * math.cos(a), d * math.sin(a), z)], lambda t: .55 - .35 * t, 8)
        et.append((d * math.cos(a), d * math.sin(a), z + .8, r.uniform(3, 3.7)))
    for i in range(4):
        a = i * TAU / 4 + .5
        et.append((3.3 * math.cos(a), 3.3 * math.sin(a), 21.6 + r.uniform(-.5, 1.2), 3.5))
    ramure(k, nom_, et, 2.05, 41)
varier("arbre", ["arbre_2"])

q = refaire("palmier")
k, r = q.k, random.Random("palme")
ax = lambda t: V3((3 * t ** 1.6, 0, 26 * t))
n = 18
D.tube(k, "Ecorce", [ax(i / (2 * n)) for i in range(2 * n + 1)], lambda t: (1.35 - .65 * t + .5 * max(0, .06 - t) * 10) * (1.10 if round(t * 2 * n) % 2 else .92), 8)
for i in range(20):
    az = i * TAU / 13 + r.uniform(-.12, .12) + (.24 if i > 12 else 0)
    L, up = (r.uniform(10, 12.5), r.uniform(1.4, 4.4)) if i < 13 else (r.uniform(6, 9), r.uniform(6, 8.6))
    c, s = math.cos(az), math.sin(az)
    pt = lambda v: V3((3 + c * L * v, s * L * v, 26 + up * math.sin(math.pi * .75 * v) - 7.5 * v ** 2.4))
    D.tube(k, "Feuille2", [pt(j / 6) for j in range(7)], lambda t: .19 * (1 - .8 * t), 3)
    for j in range(2, 16):
        v = j / 16
        p, l_ = pt(v), 3.0 * math.sin(math.pi * min(1, v * .86 + .08)) ** .7
        for g in (-1, 1):
            d = V3((c * .75 - s * g, s * .75 + c * g, -.42)).normalized() * l_
            t = V3((c, s, 0)) * .25
            bm = k.bm("Feuille" if i % 3 else "Feuille2")
            for w in ((p - t, p + t, p + d), (p + t, p - t, p + d)):
                bm.faces.new([bm.verts.new(z_ + V3((0, 0, 0 if w[0] is not p else 0))) for z_ in w])
for i in range(6):
    D.bille(k, "Ecorce", (3 + .8 * math.cos(i), .8 * math.sin(i), 25.2 - .3 * (i % 2)), .55, 6)

for nom_, fl, gr in (("massif", ("Rouge", "Papier"), 1), ("massif_2", ("Lin", "Azur"), 2)):
    q = refaire(nom_) if gr == 1 else variante("massif", nom_)
    k, r = q.k, random.Random(nom_)
    D.boite(k, "MarbreB", (0, 0, .5), (19.4, 9.4, 1.0), .1)
    D.moulure(k, "MarbreB", D.corniche(.9, .5), D.cadre_rect(0, 0, 19.4, 9.4, .5), True)
    D.boite(k, "Terre", (0, 0, 1.3), (18.4, 8.4, .5), .1)
    for i in range(11):
        x, y = -8 + 1.6 * i, 2.6 * math.sin(i * 2.1 + gr)
        D.feuilles(k, "Feuille" if i % 2 else "Feuille2", (x, y, 2.0), 2.0, 40, 1.15, r, .7)
    for i in range(19):
        x, y = r.uniform(-8.6, 8.6), r.uniform(-3.6, 3.6)
        fleur(k, fl[i % 2], fl[(i + 1) % 2], (x, y, 3.2 + r.uniform(-.1, .8)), r.uniform(.45, .7), nb=5, incl=r.uniform(0, .6), az=r.uniform(0, TAU), rangs=1)
varier("massif", ["massif_2"])


# --- architecture intérieure -----------------------------------------------------------------------
def deux(y, x=0, z=0):
    """Repères des deux faces d'un mur : plan XY vertical, saillie vers l'extérieur."""
    return [TR(x, -y, z) @ FX, TR(0, 0, 0, 180) @ TR(-x, -y, z) @ FX]


PLINTHE = [(0, 0), (.55, 0), (.55, 1.3), (.4, 1.55), (.4, 1.75), (.2, 2.0), (.12, 2.3), (0, 2.3)]


def etoile_or(k, mat, r, m, ep=.3, n=8, creux=.34, court=.62):
    """Étoile facettée à arêtes vives (plan XY de m)."""
    bm = k.bm(mat)
    pts = []
    for i in range(2 * n):
        a = math.pi * i / n + math.pi / 2
        q_ = r * creux if i % 2 else r * (1 if i % 4 == 0 else court)
        pts.append((q_ * math.cos(a), q_ * math.sin(a), 0))
    c = m @ V3((0, 0, ep))
    for i in range(2 * n):
        bm.faces.new([bm.verts.new(m @ V3(pts[i])), bm.verts.new(m @ V3(pts[(i + 1) % (2 * n)])), bm.verts.new(c)])


def laurier(k, mat, r, m, n=9, l=.9):
    """Couronne ouverte de feuilles (plan XY de m)."""
    for s in (-1, 1):
        D.tube(k, mat, [(s * r * math.sin(a), -r * math.cos(a), .05) for a in (2.5 * i / 8 for i in range(9))], .07 * l, 4, m)
        for i in range(n):
            a = .2 + 2.3 * i / n
            for g in (-1, 1):
                q_ = m @ TR(s * r * math.sin(a), -r * math.cos(a), .06) @ Matrix.Rotation(s * a + (math.pi if s < 0 else 0) + s * g * .55, 4, "Z")
                bm = k.bm(mat)
                p = [(0, 0, 0), (.5 * l, .2 * l, .02), (l, 0, 0), (.5 * l, -.2 * l, .02), (.5 * l, 0, .14 * l)]
                v = [bm.verts.new(q_ @ V3(x)) for x in p]
                for a_, b_ in ((0, 3), (3, 2), (2, 1), (1, 0)):
                    bm.faces.new((v[a_], v[b_], v[4]))


def cristal(k, mat, l, w, m, ep=.4):
    """Lame de cristal à facettes, base à l'origine, pointe vers +Y du plan de m."""
    bm = k.bm(mat)
    p = [(0, -.06 * l, 0), (w, .42 * l, 0), (.55 * w, .78 * l, 0), (0, l, 0), (-.55 * w, .78 * l, 0), (-w, .42 * l, 0)]
    v = [bm.verts.new(m @ V3(x)) for x in p]
    a, b = bm.verts.new(m @ V3((.18 * w, .45 * l, ep))), bm.verts.new(m @ V3((-.12 * w, .72 * l, ep * .8)))
    for f in ((v[0], v[1], a), (v[1], v[2], a), (v[2], b, a), (v[2], v[3], b), (v[3], v[4], b), (v[4], v[5], b), (v[5], a, b), (v[5], v[0], a)):
        bm.faces.new(f)


def blason(k, e, m, or_="Cisele", lame_="Lin", couronne=True):
    """Armes de la guilde : deux lames de cristal croisées, anneau mouluré, lauriers. Rayon 5,6 e."""
    n = 18
    D.moulure(k, or_, [(-.32 * e, 0), (-.2 * e, .26 * e), (0, .34 * e), (.2 * e, .26 * e), (.32 * e, 0)], [(5.2 * e * math.cos(TAU * i / n), 5.2 * e * math.sin(TAU * i / n), 0) for i in range(n)], True, m)
    for s, inc, l in ((1, -.34, 9.6), (-1, .30, 8.2)):
        q_ = m @ TR(-s * 1.9 * e, -3.6 * e, (.1 if s > 0 else .35) * e) @ Matrix.Rotation(inc * 1.5, 4, "Z")
        cristal(k, lame_, l * .92 * e, .62 * e, q_, .5 * e)
        D.tube(k, or_, [q_ @ V3((u * e, v * e, .3 * e)) for u, v in ((-1.25, .35), (0, -.1), (1.25, .35))], .2 * e, 5)     # garde
        D.tube(k, or_, [q_ @ V3((0, -.1 * e, .3 * e)), q_ @ V3((0, -1.5 * e, .3 * e))], .17 * e, 5)
    if couronne:
        laurier(k, or_, 6.5 * e, m, 7, 1.6 * e)


def palmette(k, mat, h, m, nb=7, ep=.12, vol=True):
    """Éventail de pétales et deux volutes (plan XY de m), base à l'origine."""
    for i in range(nb):
        a = (i / (nb - 1) - .5) * 2.5
        petale(k, mat, h * (1 - .38 * abs(a) / 1.25), h * .11, m @ Matrix.Rotation(-a, 4, "Z"), ep * h)
    for s in (-1, 1) if vol else ():
        D.spirale(k, mat, (s * .34 * h, 0, .02 * h), .17 * h, 1.3, .045 * h, m @ Matrix.Rotation(-math.pi / 2, 4, "X"), s, 0 if s > 0 else math.pi, 8)


def ecoincon(k, mat, arc, haut, y):
    """Remplissage entre un arc [(x, z)] et une ligne haute, épais de 2 y."""
    bm = k.bm(mat)
    n = len(arc)
    A_, B_ = [[bm.verts.new((x, s * y, z)) for x, z in arc] for s in (-1, 1)], [[bm.verts.new((x, s * y, haut)) for x, z in arc] for s in (-1, 1)]
    for i in range(n - 1):
        for a in ((A_[0][i], A_[0][i + 1], B_[0][i + 1], B_[0][i]), (A_[1][i + 1], A_[1][i], B_[1][i], B_[1][i + 1]),
                  (A_[0][i + 1], A_[0][i], A_[1][i], A_[1][i + 1]), (B_[0][i], B_[0][i + 1], B_[1][i + 1], B_[1][i])):
            bm.faces.new(a)


def arcade2(nom, long):
    q = refaire(nom)
    k = q.k
    m, e = long / 2, 2.6
    r = m - e
    for s in (-1, 1):
        x = s * (m - e / 2)
        D.boite(k, "MarbreB", (x, 0, 23), (e, 3.6, 46), .12)
        D.boite(k, "BleuM", (x, 0, 1.0), (e + .1, 4.4, 2.0), .12)
        D.moulure(k, "Cisele", [(.42, 0), (.42, .25), (.2, .5), (.12, .9), (0, .9)], D.cadre_rect(x, 0, e - .02, 3.6, 2.0), True)
        D.moulure(k, "MarbreB", D.corniche(1.9, .75), D.cadre_rect(x, 0, e - .02, 3.6, 44.6), True)
        anneau = [(0, 0), (.16, .08), (.2, .22), (.16, .36), (0, .44)]
        D.moulure(k, "Cisele", anneau, D.cadre_rect(x, 0, e - .02, 3.6, 38.6), True)
        for f in deux(1.8, x):
            cadre_or(k, "Cisele", 1.55, 31, f @ Matrix.Translation((0, 20.6, 0)), .2, .16)
            rosace(k, "Cisele", .62, f @ Matrix.Translation((0, 20.6, 0)), .22, 6, 9)
            for i in (-1, 1):
                etoile_or(k, "Cisele", .55, f @ Matrix.Translation((0, 20.6 + 13.4 * i, 0)), .14, 4)
            palmette(k, "Cisele", 4.2, f @ Matrix.Translation((0, 39.7, 0)) @ Matrix.Diagonal((.42, 1, 1, 1)), 5, vol=False)
    arc = [(-r * math.cos(u), 46 + 21 * math.sin(u) ** 0.8) for u in (math.pi * i / 18 for i in range(19))]
    ecoincon(k, "MarbreB", [(-m, 46)] + arc + [(m, 46)], 75, 1.4)
    for f in deux(1.4):
        ch = [(x, z, 0) for x, z in arc]
        D.moulure(k, "MarbreB", [(0, 0), (0, .5), (-.5, .62), (-.9, .4), (-1.3, .5), (-1.6, .3), (-1.75, 0)], ch, False, f)
        D.tube(k, "Cisele", [(x, z + .1, .55) for x, z, _ in ch], .2, 4, f)
        D.moulure(k, "MarbreB", D.corniche(1.9, 1.1), [(-m, 73.1 - 0, 0), (m, 73.1, 0)], False, f @ Matrix.Rotation(0, 4, "X"), haut=(0, 0, 1)) if False else None
        D.moulure(k, "Cisele", [(0, 0), (.1, .16), (.3, .16), (.4, 0)], [(-m, 70.4, 0), (m, 70.4, 0)], False, f)
        D.moulure(k, "Cisele", [(0, 0), (.1, .16), (.3, .16), (.4, 0)], [(-m, 74, 0), (m, 74, 0)], False, f)
        etoile_or(k, "Cisele", 1.1, f @ Matrix.Translation((0, 72.2, 0)), .3)
        palmette(k, "Cisele", 4.6, f @ Matrix.Translation((0, 66.4, .5)), 7, .16, vol=False)     # clef
        if long > 30:
            for s in (-1, 1):
                D.tour(k, "BleuM", [(2.6, 0), (.001, .3)], 18, f @ Matrix.Translation((s * 14.4, 66.4, 0)), bouchons=False)
                D.moulure(k, "Cisele", [(0, 0), (.12, .3), (.32, .3), (.44, 0)], [(s * 14.4 + 2.5 * math.cos(TAU * i / 18), 66.4 + 2.5 * math.sin(TAU * i / 18), 0) for i in range(18)], True, f)
                etoile_or(k, "Cisele", 2.1, f @ Matrix.Translation((s * 14.4, 66.4, .25)), .35)
                for i in range(4):
                    etoile_or(k, "Cisele", .62, f @ Matrix.Translation((s * (4 + 4.2 * i), 72.2, 0)), .14, 4)


arcade2("arcade_40", 40)
arcade2("arcade_20", 20)


def balcon2(nom, long, porte=False):
    q = refaire(nom)
    k = q.k
    n = int(long * .9)
    xs = [-long / 2 + i * long / n for i in range(n + 1)]
    q.fin = False
    for mat, y, ep, bas, amp, ph in (("Cisele", -2.2, .9, -6.6, 2.4, 0), ("BleuM", -1.4, 1.2, -11, 2.8, 2.2)):
        va = [(x, y, bas + amp * math.sin(TAU * x / 20 + ph)) for x in xs]
        q.e(mat, [(xs[0], y, -.2)] + va + [(xs[-1], y, -.2)], (0, ep, 0))
        D.tube(k, "Cisele", [(x, y, z) for x, _, z in va], .28, 4, bouts=False)
    q.fin = True
    for i in range(int(long / 20)):                       # coquille dans chaque creux de vague
        x = -long / 2 + 5 + 20 * i
        D.tour(k, "Cisele", [(1.5, 0), (1.45, .2), (.3, .55), (.001, .6)], 12, TR(x + 10, -2.2, -3.1) @ FX, lambda a, t, z: .72 + .28 * abs(math.cos(4 * a)) if t < .5 else 1, bouchons=False)
    q.b("NeonT", 0, -2.3, -1, long, .4, .4)
    D.moulure(k, "Cisele", [(0, -.55), (.35, -.5), (.5, -.1), (.35, .25), (.5, .4), (0, .5)], [(-long / 2, -1.6, 0), (long / 2, -1.6, 0)])
    D.boite(k, "BleuM", (0, -.3, .1), (long, 2.6, .35), .06)
    for a, b in ([(-long / 2, -10), (10, long / 2)] if porte else [(-long / 2, long / 2)]):
        L = b - a
        D.moulure(k, "Cisele", [(-.3, 0), (-.42, .15), (-.42, .3), (-.2, .5), (.2, .5), (.42, .3), (.42, .15), (.3, 0), (-.3, 0)][::-1], [(a, .6, 3.75), (b, .6, 3.75)])
        D.boite(k, "Verre", ((a + b) / 2, .6, 2.0), (L, .14, 2.9), 0)
        nb = max(2, int(L / 6.6))
        for i in range(nb):
            x = a + (i + .5) * L / nb
            D.tour(k, "Cisele", [(.3, .28), (.14, .6), (.3, 1.5), (.13, 2.5), (.3, 3.75)], 6, TR(x, .6))
            for s in (-1, 1):
                D.tube(k, "Cisele", [(x + s * p, .42, z) for p, z in ((.15, .5), (.95, .8), (1.35, 1.6), (.9, 2.35), (.5, 1.9), (.8, 1.6))], lambda t: .1 * (1 - .4 * t), 3)


balcon2("balcon_40", 40)
balcon2("balcon_20", 20)
balcon2("balcon_porte", 40, True)


def panneau(k, f, x, z, w, h, fond="Bleu", coins=True):
    """Panneau de damas dans un cadre ciselé ; x, z = centre."""
    c = f @ Matrix.Translation((x, z, 0))
    D.boite(k, fond, (0, 0, .06), (w - .5, h - .5, .14), .04, m=c)
    cadre_or(k, "Cisele", w - .9, h - .9, c, .5, .34)
    if coins:
        for sx in (-1, 1):
            for sy in (-1, 1):
                rosace(k, "Cisele", .62, c @ Matrix.Translation((sx * (w / 2 - 1.5), sy * (h / 2 - 1.5), .12)), .22, 6, 9)


def mur2(nom, long, porte=False):
    q = refaire(nom)
    k = q.k
    m = long / 2
    if porte:
        for s in (-1, 1):
            D.boite(k, "MarbreB", (s * (m + 7) / 2, 0, 37.5), (m - 7, 2.4, 75), 0)
        D.boite(k, "MarbreB", (0, 0, 47.5), (14, 2.4, 55), 0)
        pz = [(-(m + 9) / 2, m - 11), ((m + 9) / 2, m - 11)]
        for f in deux(1.2):
            D.moulure(k, "Cisele", [(0, 0), (0, .5), (.3, .62), (.6, .4), (.95, .5), (1.2, .25), (1.3, 0)][::-1], [(7, 0, 0), (7, 20, 0), (-7, 20, 0), (-7, 0, 0)][::-1], False, f)
            D.moulure(k, "MarbreB", [(0, 0), (.3, .5), (.8, 1.0), (1.2, 1.15), (1.2, 0)], [(-9.4, 21.4, 0), (9.4, 21.4, 0)][::-1], False, f)
            blason(k, .52, f @ Matrix.Translation((0, 26.2, .1)), lame_="MarbreB")
            volutes(k, "Cisele", 1.5, f @ Matrix.Rotation(-math.pi / 2, 4, "X") @ Matrix.Translation((0, 0, 23.2)), .1)
        # vantail sculpté ouvert contre le mur
        D.boite(k, "Bois", (-8.6, 7.6, 9.7), (.6, 11.5, 19), .08)
        for s in (-1, 1):
            f = TR(-8.6, 7.6, 0, 90 * s) @ Matrix.Translation((0, -.3, 0)) @ FX
            for z, h_ in ((3.8, 5.2), (12.7, 11)):
                cadre_or(k, "Cisele", 9.2, h_, f @ Matrix.Translation((0, z, 0)), .4, .2)
                D.boite(k, "Bleu", (0, z, .03), (8.6, h_ - .6, .1), .03, m=f)
            blason(k, .52, f @ Matrix.Translation((0, 12.9, .1)), lame_="MarbreB", couronne=False)
            volutes(k, "Cisele", .8, f @ Matrix.Translation((0, 3.8, .1)) @ Matrix.Rotation(-math.pi / 2, 4, "X"), .12)
            D.tour(k, "Cisele", [(.5, 0), (.5, .12), (.2, .2), (.2, .5), (.42, .75), (.3, 1.0), (.001, 1.05)], 16, f @ Matrix.Translation((s * -4.9, 9.2, 0)))
    else:
        D.boite(k, "MarbreB", (0, 0, 37.5), (long, 2.4, 75), 0)
        pz = [(-m / 2, m - 3), (m / 2, m - 3)] if long > 30 else [(0, long - 3)]
    for f in deux(1.2):
        s_ = 1
        for x, w in pz:
            if w > 3:
                panneau(k, f, x, 29.5, w, 50)
                if w > 12:
                    etoile_or(k, "Cisele", 2.6, f @ Matrix.Translation((x, 46, .14)), .4)
        D.moulure(k, "Cisele", [(0, 0), (.12, .3), (.4, .42), (.6, .3), (.75, 0)][::-1], [(-m, 57.6, 0), (m, 57.6, 0)][::-1], False, f)
        D.moulure(k, "MarbreB", [(0, 0), (.2, .5), (.6, .6), (.9, 1.2), (1.6, 1.4), (2.0, 1.6), (2.0, 0)][::-1], [(-m, 71.5, 0), (m, 71.5, 0)][::-1], False, f)
    for a, b in ((([-m, -8.6], [8.6, m]) if porte else ([-m, m],))):
        D.moulure(k, "MarbreB", PLINTHE, [(a, -1.2, 0), (b, -1.2, 0)])
        D.moulure(k, "MarbreB", PLINTHE, [(b, 1.2, 0), (a, 1.2, 0)])


mur2("mur_40", 40)
mur2("mur_20", 20)
mur2("mur_porte_40", 40, True)

q = refaire("cloison")
k = q.k
D.boite(k, "MarbreB", (0, 0, 37.5), (97, 2, 75), 0)
for a, b in (((-48.5, -1, 0), (48.5, -1, 0)), ((48.5, 1, 0), (-48.5, 1, 0))):
    D.moulure(k, "MarbreB", PLINTHE, [a, b])
    D.moulure(k, "MarbreB", D.corniche(3.6, 2.2), [V3(a) + V3((0, 0, 71.4)), V3(b) + V3((0, 0, 71.4))])
    D.moulure(k, "Cisele", [(0, 0), (.3, .1), (.42, .35), (.3, .6), (0, .7)], [V3(a) + V3((0, 0, 69.6)), V3(b) + V3((0, 0, 69.6))])
for f in deux(1):
    for x in (-37, 37):
        panneau(k, f, x, 36, 19, 62)
    panneau(k, f, 0, 36, 48, 62)
    for x in (-26.2, 26.2):                                # pilastres plats entre panneaux
        D.boite(k, "MarbreB", (x, 36, .25), (2.6, 64, .5), .1, m=f)
        for z in (12, 36, 60):
            rosace(k, "Cisele", 1.0, f @ Matrix.Translation((x, z, .5)), .3, 6, 10)
    n = 24
    for r_ in (13.4, 17.2):
        D.moulure(k, "Cisele", [(0, 0), (.2, .4), (.5, .4), (.7, 0)], [(r_ * math.cos(TAU * i / n), 42 + r_ * math.sin(TAU * i / n), .1) for i in range(n)], True, f)
    etoile_or(k, "Cisele", 16.6, f @ Matrix.Translation((0, 42, .15)), 1.3, 8, .22, .6)
    etoile_or(k, "MarbreB", 9, f @ Matrix.Translation((0, 42, .9)) @ Matrix.Rotation(math.pi / 8, 4, "Z"), .8, 8, .26, .7)
    for i in range(16):
        etoile_or(k, "Cisele", .8, f @ Matrix.Translation((15.6 * math.cos(TAU * (i + .5) / 16), 42 + 15.6 * math.sin(TAU * (i + .5) / 16), .1)), .25, 4)


# --- sols et plafonds -------------------------------------------------------------------------------
def filet_sol(k, mat, x0, x1, y0, y1, e=.5, h=.07):
    """Cadre incrusté dans le sol."""
    for a, b, c, d in ((x0, x1, y0, y0 + e), (x0, x1, y1 - e, y1), (x0, x0 + e, y0, y1), (x1 - e, x1, y0, y1)):
        D.boite(k, mat, ((a + b) / 2, (c + d) / 2, h / 2 - .02), (b - a, d - c, h), 0)


def losange(k, mat, x, y, rx, ry, h, creux=0.0):
    q_ = [(x - rx, y, 0), (x, y - ry, 0), (x + rx, y, 0), (x, y + ry, 0)]
    bm = k.bm(mat)
    v = [bm.verts.new((a, b, h)) for a, b, _ in q_]
    if creux:
        w = [bm.verts.new((x + (a - x) * creux, y + (b - y) * creux, h)) for a, b, _ in q_]
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((v[i], v[j], w[j], w[i]))
    else:
        bm.faces.new(v)


def dalle2(nom, long, sol, motif):
    q = refaire(nom)
    k = q.k
    m = long / 2
    D.boite(k, sol, (0, 50, -1), (long, 100, 2), 0)
    D.boite(k, "Dalle", (0, 115, -1), (long, 30, 2), 0)
    D.boite(k, "MarbreB", (0, 65, -2.52), (long, 130, .95), 0)
    for y, w in ((1.2, 1), (98.4, 1.2), (102.6, .5), (126.4, .8)):
        D.boite(k, "Cisele", (0, y, .02), (long, w, .08), 0)
    # plafond de l'étage inférieur : caissons moulurés, rosaces, lignes de lumière
    pr = [(0, 0), (0, -1.1), (.35, -1.35), (.35, -2.1), (-.35 - 1.6, -2.1), (-.35 - 1.6, -1.35), (-1.6, -1.1), (-1.6, 0)][::-1]
    for y in (4, 34, 66, 97):
        D.moulure(k, "MarbreB", pr, [(-m, y - .8, -2.95), (m, y - .8, -2.95)])
    if long == 40:
        D.moulure(k, "MarbreB", pr, [(.8, 4.5, -2.95), (.8, 96, -2.95)])
        for y in (19, 50, 82):
            for x in (-10, 10):
                f = Matrix.Translation((x, y, -3.0)) @ Matrix.Rotation(math.pi, 4, "X")
                rosace(k, "Cisele", 2.6, f, .7, 6, 12)
                cadre_or(k, "Cisele", 16.5, 24, f, .4, .3)
                for s in (-1, 1):
                    q.b("NeonOr", x + s * 7.2, y, -3.35, .6, 22, .4)
    q.b("NeonOr", 0, 112, -3.4, long, 1.2, .45)
    for i in range(int(long / 10)):
        rosace(k, "Cisele", 1.2, Matrix.Translation((-m + 5 + 10 * i, 121, -3.0)) @ Matrix.Rotation(math.pi, 4, "X"), .4, 6, 12)
    # incrustations
    if motif == "carre":
        filet_sol(k, "Cisele", -m + 1.6, m - 1.6, 5, 95)
        for y in range(18, 90, 16):
            for s in ((-1, 1) if long == 40 else (0,)):
                x = s * 8
                losange(k, "Cisele", x, y, 7, 7, .06, .9)
                losange(k, "MarbreB", x, y, 5.4, 5.4, .05)
                losange(k, "Cisele", x, y, 1.6, 1.6, .08)
    elif motif == "lames":
        for y, w in ((4.6, .35), (6.6, .7), (93.4, .7), (95.4, .35)):
            D.boite(k, "Cisele", (0, y, .02), (long, w, .08), 0)
    elif motif == "bande":
        for y in (6, 8.4, 91.6, 94):
            D.boite(k, "Cisele", (0, y, .03), (long, .5, .1), 0)
        for y in (29, 71):
            losange(k, "Cisele", 0, y, m - 3, 12, .09, .92)
            losange(k, "Cisele", 0, y, m - 7, 8.6, .09, .95)
            losange(k, "Cisele", 0, y, 3.4, 2.4, .1, .4)
    else:
        filet_sol(k, "Cisele", -m, m, 5, 95, .4)
        for y in range(14, 95, 12):
            D.boite(k, "Cisele", (0, y, .02), (long, .22, .07), 0)
        for x in (-10, 10):
            D.boite(k, "Cisele", (x, 50, .02), (.22, 90, .07), 0)
            for y in range(14, 95, 12):
                losange(k, "Cisele", x, y, 1.1, 1.1, .08)


for n_, (s_, mo_) in {"marbre": ("Lagune", "carre"), "bois": ("Parquet", "lames"), "bleu": ("Bleu", "bande"), "rouge": ("Rouge", "bande"), "sombre": ("Noir", "grille")}.items():
    dalle2(f"dalle_{n_}", 40, s_, mo_)
dalle2("dalle_bord", 20, "Lagune", "carre")

# --- lustre à branches, 192 poses ---------------------------------------------------------------------
q = refaire("lustre")
k = q.k
D.tour(k, "Cisele", [(.3, 72), (1.0, 72.3), (1.4, 73.2), (2.4, 74), (2.6, 74.8), (2.6, 75)], 12)
for i in range(8):
    k_ = TR(0, 0, 44.2 + 3.6 * i, 90 * (i % 2))
    D.tube(k, "Cisele", [k_ @ V3((.65 * math.cos(a), 0, 2.05 * math.sin(a))) for a in (TAU * j / 6 for j in range(7))], .15, 3, bouts=False)
q.fin = False
q.t("Cisele", (0, 0, 70.5), (0, 0, 72.4), .2, n=6)
q.fin = True
D.tour(k, "Cisele", [(.3, 31.2), (.9, 31.6), (1.3, 32.6), (1.0, 33.8), (.5, 34.6), (.4, 36), (.9, 36.6), (1.1, 37.4), (.6, 38.2), (.35, 40), (.6, 41), (.3, 42.4)], 10, module=lambda a, t, z: 1 + .08 * abs(math.sin(4 * a)))
for r_, z, nb in ((8, 34, 12), (5, 38.5, 6)):
    D.moulure(k, "Cisele", [(-.25, -.45), (.2, -.45), (.32, 0), (.2, .45), (-.25, .45)], [(r_ * math.cos(TAU * i / 16), r_ * math.sin(TAU * i / 16), z) for i in range(16)], True)
    for i in range(nb):
        m = TR(0, 0, 0, 360 / nb * i)
        if i % 2 == 0 or nb < 10:
            D.tube(k, "Cisele", [m @ V3(p) for p in ((.6, 0, z - .8), (r_ * .35, 0, z - 2.2), (r_ * .75, 0, z - 1.8), (r_, 0, z - .2))], lambda t: .26 - .1 * t, 5)
        D.tour(k, "Cisele", [(.12, z + .4), (.7, z + .75), (.75, z + .95), (.3, z + 1.0)], 5, m @ TR(r_, 0), bouchons=False)
        D.tour(k, "NeonOr", [(.26, z + 1.0), (.4, z + 2.3), (.001, z + 3.8)], 5, m @ TR(r_, 0), bouchons=False)
        for j, (dx, l) in enumerate(((0, 2.4),)):                       # pendeloques taillées
            m2 = m @ Matrix.Rotation(dx * TAU / nb, 4, "Z") @ TR(r_, 0)
            D.tour(k, "Verre", [(.001, z - .7 - l), (.42, z - .7 - l * .7), (.3, z - .8), (.001, z - .5)], 5, m2, bouchons=False)
for i in range(8):                                                               # guirlandes de cristal
    a = TAU * i / 8
    D.tube(k, "Verre", [((8 - 7 * t) * math.cos(a), (8 - 7 * t) * math.sin(a), 34 + 7 * t - 3.2 * math.sin(math.pi * t)) for t in (0, .25, .5, .75, 1)], lambda t: .18, 3, bouts=False)
D.tour(k, "NeonOr", [(.001, 28.4), (.7, 29.6), (.9, 30.4), (.5, 31.3), (.001, 31.6)], 8, bouchons=False)
D.tour(k, "Verre", [(.001, 26.4), (1.0, 28.2), (1.7, 30), (1.5, 31.4), (.8, 32)], 8, bouchons=False)

# --- colonnes -------------------------------------------------------------------------------------------
q = refaire("colonne_atrium")
k = q.k
D.tour(k, "BleuM", [(9, 0), (9, 1.2), (8.5, 1.6), (8.5, 3.0), (8.0, 3.4), (7.4, 4.4), (7.2, 11), (7.6, 12), (7.6, 13)], 8, Matrix.Rotation(TAU / 16, 4, "Z"))
for i in range(8):
    f = TR(0, 0, 0, 45 * i) @ Matrix.Translation((0, -6.75, 7.6)) @ FX
    cadre_or(k, "Cisele", 4.4, 5.4, f, .3, .3)
    etoile_or(k, "Cisele", 1.7, f, .5)
D.tour(k, "Cisele", [(7.4, 12.9), (7.9, 13.2), (8.2, 13.9), (7.7, 14.6), (6.6, 15.0), (6.2, 15.8)], 48, module=D.godrons(24, .04), bouchons=False)
D.rang_feuilles(k, "Cisele", 10, 5.6, 14.6, 8, 3.8, .0, sortie=.3, lobes=4, nu=8, nv=10)
D.tour(k, "MarbreB", [(5.2 - .4 * i / 20, 14 + 914 * i / 20) for i in range(21)], 80, module=D.cannelures(16, .10), bouchons=False)
for i in range(4):
    a = TAU * (i + .5) / 4
    q.b("NeonOr", 5.0 * math.cos(a), 5.0 * math.sin(a), 28, .5, .5, 860, math.degrees(a))
for i in range(1, 12):
    z = F * i - 6
    D.tour(k, "Cisele", [(4.7, z - 4), (5.6, z - 3.4), (6.3, z - 2), (6.3, z + 1), (6.7, z + 2.4), (6.7, z + 4), (5.0, z + 5)], 32, bouchons=False)
    D.tour(k, "BleuM", [(6.35, z - 1.7), (6.5, z - 1.4), (6.5, z + .5), (6.35, z + .8)], 32, bouchons=False)
    D.rang_feuilles(k, "Cisele", 8, 4.7, z - 10.4, 7, 3.0, .5, sortie=.32, lobes=2, nu=2, nv=4)
D.tour(k, "Cisele", [(4.8, 926), (6.5, 934), (8.5, 948), (9, 951), (9, 956), (5, 960)], 48, module=D.godrons(16, .05))
D.rang_feuilles(k, "Cisele", 12, 5.2, 928, 20, 5, 0, sortie=.35, lobes=4, nu=6, nv=9)
D.tour(k, "NeonOr", [(.5, 958), (4, 960), (6, 968), (3, 973), (.01, 978)], 12)

q = refaire("pilier")
k = q.k
D.boite(k, "BleuM", (0, 0, .6), (7.6, 7.6, 1.2), .15)
D.boite(k, "BleuM", (0, 0, 4), (6.4, 6.4, 5.8), .15)
D.moulure(k, "MarbreB", D.corniche(1.2, .8), D.cadre_rect(0, 0, 6.4, 6.4, 6.6), True)
D.moulure(k, "MarbreB", [(.6, 0), (.6, .3), (.2, .8), (0, 1)], D.cadre_rect(0, 0, 6.4, 6.4, 1.2), True)
for i in range(4):
    f = TR(0, 0, 0, 90 * i) @ Matrix.Translation((0, -3.2, 4.4)) @ FX
    cadre_or(k, "Cisele", 4.8, 3.4, f, .3, .24)
    rosace(k, "Cisele", 1.2, f, .4, 8, 24)
D.tour(k, "Cisele", [(2.9, 7.8), (3.3, 8.1), (3.3, 8.7), (2.7, 9.0), (2.5, 9.6), (2.9, 10.0), (2.9, 10.4), (2.4, 10.7)], 40)
D.rang_feuilles(k, "Cisele", 8, 2.3, 10.4, 5.0, 1.9, 0, sortie=.25, lobes=3, nu=7, nv=9)
D.tour(k, "MarbreB", [(2.5 - .5 * (i / 8), 9 + 40 * i / 8) for i in range(9)], 96, module=D.cannelures(16, .1), bouchons=False)
D.tour(k, "NeonOr", [(2.1, 30), (2.5, 30.1), (2.5, 30.5), (2.1, 30.6)], 32, bouchons=False)
for z in (29.4, 31.2):
    anneau_or(k, "Cisele", 2.35, z, .3, 32)
D.tour(k, "Cisele", [(1.9, 48), (2.7, 48.5), (2.7, 49.3), (2.1, 49.8), (2.6, 53), (3.2, 54), (2.4, 54.6)], 40, bouchons=False)
D.rang_feuilles(k, "Cisele", 8, 2.1, 49.5, 5.4, 2.2, .5, sortie=.4, lobes=3, nu=8, nv=10)
for i in range(8):
    a = i * TAU / 8
    c, s = math.cos(a), math.sin(a)
    pts = [(1.4 * c, 1.4 * s, 50), (2.4 * c, 2.4 * s, 57), (4.4 * c, 4.4 * s, 64), (7.6 * c, 7.6 * s, 71), (12 * c, 12 * s, 75.5)]
    D.tube(k, "MarbreB", pts, lambda t: 1.0 - .35 * t, 10)
    D.tube(k, "Cisele", [(x * 1.0 + .0, y, z - .75) for x, y, z in pts[1:]], .22, 5)
    rosace(k, "Cisele", 1.7, Matrix.Translation((11.2 * c, 11.2 * s, 73.4)) @ Matrix.Rotation(math.pi, 4, "X"), .5, 6, 18)

# --- escalier, noyau -------------------------------------------------------------------------------------
q = refaire("volee")
k = q.k
for i in range(40):
    y, z = 1.75 * i, float(i)
    D.boite(k, "MarbreB", (0, y + .95, z + .2), (35.6, 1.8, 1.6), 0)
    D.moulure(k, "Cisele", [(0, -.16), (.12, -.12), (.16, 0), (.12, .06), (0, .08)], [(-17.6, y + .06, z + .92), (17.6, y + .06, z + .92)])
    D.boite(k, "Bleu", (0, y + .9, z + 1.03), (18, 1.7, .08), 0)
q.fin = False
q.e("MarbreB", [(-17, -.5, -.6), (-17, 1.5, -.6), (-17, 70, 38.4), (-17, 70, 36.2), (-17, 2, -2.4), (-17, -.5, -2.4)], (34, 0, 0))
q.fin = True
pen = Matrix.Rotation(math.atan2(4, 7), 4, "X")
for x in (-18, 18):
    D.moulure(k, "MarbreB", [(-.8, 0), (-.8, .5), (-.55, .7), (-.55, 1.4), (-.8, 1.6), (.8, 1.6), (.55, 1.4), (.55, .7), (.8, .5), (.8, 0)][::-1], [(x, 0, -.2), (x, 70, 39.8)], haut=(0, 0, 1))
    D.moulure(k, "Cisele", [(-.5, 0), (-.65, .3), (-.4, .65), (.4, .65), (.65, .3), (.5, 0)][::-1], [(x, 0, 4.2), (x, 70, 44.2)])
    for i in range(17):
        y = 2.2 + 4.1 * i
        D.tour(k, "Cisele", [(.35, 0), (.42, .2), (.18, .5), (.4, 1.2), (.34, 1.7), (.16, 2.3), (.3, 2.6), (.36, 2.9)], 12, TR(x, y, y * 4 / 7 + 1.4))
    for y in (0, 70):
        z = y * 4 / 7
        D.boite(k, "MarbreB", (x, y, z + 2.4), (2.2, 2.2, 5), .15) if y == 0 else None
        if y == 0:
            D.tour(k, "Cisele", [(.9, 4.9), (1.0, 5.2), (.5, 5.6), (.9, 6.2), (1.0, 6.8), (.6, 7.6), (.001, 8.4)], 20, TR(x, y), D.godrons(8, .12))

q = refaire("palier")
k = q.k
D.boite(k, "Dalle", (0, 12.5, -1.5), (86, 25, 3), 0)
D.boite(k, "Bleu", (0, 12, .06), (60, 13, .12), .03)
filet_sol(k, "Cisele", -30.5, 30.5, 5, 19, .5, .2)
for x in (-20, 0, 20):
    losange(k, "Cisele", x, 12, 8, 5, .16, .9)
    losange(k, "Cisele", x, 12, 2.4, 1.5, .17)
D.moulure(k, "Cisele", [(-.5, 0), (-.6, .3), (-.3, .6), (.3, .6), (.6, .3), (.5, 0)][::-1], [(-6, .5, 3.6), (6, .5, 3.6)])
for i in range(7):
    D.tour(k, "Cisele", [(.35, 0), (.42, .2), (.18, .6), (.42, 1.4), (.34, 2.1), (.16, 2.8), (.3, 3.2), (.36, 3.6)], 14, TR(-5.4 + 1.8 * i, .5))
q.b("NeonOr", 0, 12, -3.4, 60, 1.2, .5)

q = refaire("noyau_murs")
k = q.k
for s in (1, -1):
    D.boite(k, "MarbreB", (s * 44, 48, 37), (2, 96, 80), 0)
    for e in (1, -1):
        f = TR(s * 44, 48, 0, 90 * e) @ Matrix.Translation((0, -1, 0)) @ FX
        for i in range(5):
            panneau(k, f, -38 + 19 * i, 35, 15, 60, coins=False)
            etoile_or(k, "Cisele", 3, f @ Matrix.Translation((-38 + 19 * i, 52, .14)), .5)
        for i in range(6):
            D.boite(k, "MarbreB", (-47.5 + 19 * i, 36, .3), (1.8, 74, .6), .1, m=f)
        D.moulure(k, "MarbreB", [(0, 0), (.1, .7), (1.3, .7), (1.7, .5), (2, .3), (2.2, 0)][::-1], [(-48, 0, 0), (48, 0, 0)][::-1], False, f)
        D.moulure(k, "Cisele", [(0, 0), (.3, .7), (.8, .9), (1.4, 1.2), (2, 1.3), (2, 0)][::-1], [(-48, 72.6, 0), (48, 72.6, 0)][::-1], False, f)
    D.boite(k, "Cisele", (s * 44, .1, 37), (2.8, 1, 80), .1)
D.boite(k, "MarbreB", (0, 95, 37), (90, 2, 80), 0)
f = Matrix.Translation((0, 94, 0)) @ FX
for x in (-28.5, 28.5):
    panneau(k, f, x, 35, 24, 60)
panneau(k, f, 0, 35, 28, 60)
blason(k, 1.7, f @ Matrix.Translation((0, 38, .2)), lame_="MarbreB")
changer("noyau_dalle", Marbre="Dalle", Bleu="BleuM", Or="Cisele")
changer("sol_atrium", Marbre="Dalle", Bleu="BleuM", Or="Cisele")
changer("gaine_ascenseur", Or="Cisele")
k = bat.kits["sol_atrium"]                                    # couronnes incrustées autour de la fontaine
y0 = A - CF - OAT
for r_, nb, t in ((135, 32, 5), (108, 32, 4.2)):
    for i in range(nb):
        a = TAU * (i + .5) / nb
        etoile_or(k, "Cisele" if r_ > 120 else "BleuM", t, Matrix.Translation((r_ * math.cos(a), y0 + r_ * math.sin(a), .36)) @ Matrix.Rotation(a, 4, "Z"), .12, 4 if i % 2 else 8)
for r_ in (149.2, 121.4, 95.4, 61.4):
    D.moulure(k, "Cisele", [(-.6, .3), (-.3, .52), (.3, .52), (.6, .3)][::-1], [(r_ * math.cos(TAU * i / 96), y0 + r_ * math.sin(TAU * i / 96), 0) for i in range(96)], True)
for i in range(40):
    a = TAU * i / 40
    rosace(k, "Cisele", 2.0, Matrix.Translation((78 * math.cos(a), y0 + 78 * math.sin(a), .42)), .1, 6, 12)


# --- étendards --------------------------------------------------------------------------------------------
def drap(k, mat, L, z1, z0, pointe, m=None, y=0.0, plis=3, amp=.35, nx=24, nz=16, double=True):
    """Tissu suspendu, plis profonds, bas en pointe. Rend la fonction de surface."""
    def f(u, v):
        x = (u - .5) * L
        bas = z0 - pointe * (1 - abs(2 * u - 1))
        z = z1 + (bas - z1) * v
        return (x, y - amp * (.35 + .65 * v) * math.sin(TAU * plis * u + 1.3 * v) - .3 * amp * math.sin(9 * v), z)
    D.grille(k, mat, lambda u, v: f(u, 1 - v), nx, nz, m)
    if double:
        D.grille(k, mat, lambda u, v: tuple(V3(f(1 - u, 1 - v)) + V3((0, .12, 0))), nx, nz, m)
    return f


def frange(k, mat, f, nb, l, r=.16, m=None):
    """Glands le long du bas du drap."""
    for i in range(nb):
        p = V3(f((i + .5) / nb, 1))
        D.tour(k, mat, [(.001, -l), (r * 1.3, -l * .95), (r * .9, -l * .45), (r * 1.2, -l * .3), (r * .5, -l * .2), (r * .4, .1)], 6, (m or Matrix()) @ Matrix.Translation(p), bouchons=False)


def galon(k, mat, f, u, l, m=None, nz=16, d=.14):
    D.grille(k, mat, lambda a, v: tuple(V3(f(u + (a - .5) * l, 1 - v)) + V3((0, -d, 0))), 1, nz, m)


for n_, ma in (("banniere_bleue", "Azur"), ("banniere_rouge", "Rouge")):
    q = refaire(n_)
    k = q.k
    D.tube(k, "Cisele", [(-6, -1, 47), (6, -1, 47)], .3, 10)
    for s in (-1, 1):
        D.tour(k, "Cisele", [(.3, 0), (.5, .15), (.3, .4), (.62, .9), (.5, 1.4), (.001, 2.2)], 16, TR(s * 5.9, -1, 47) @ Matrix.Rotation(s * math.pi / 2, 4, "Y"), D.godrons(6, .12))
        D.tube(k, "Cisele", [(s * 6, -1, 46.6), (s * 5.2, -1.2, 44), (s * 5.4, -1.2, 42.6)], .1, 5)
        D.tour(k, "Cisele", [(.001, -1.8), (.34, -1.7), (.22, -.8), (.32, -.5), (.12, 0)], 10, TR(s * 5.4, -1.2, 42.6))
    f = drap(k, ma, 10, 46.8, 17, 6, y=-.9, plis=2.5, amp=.22, nx=20, nz=12, double=False)
    for u in (.05, .95):
        galon(k, "Cisele", f, u, .05, nz=12)
    D.tube(k, "Cisele", [tuple(V3(f(i / 16, .985)) + V3((0, -.1, 0))) for i in range(17)], .2, 5)
    frange(k, "Cisele", f, 13, 1.5, .2)
    blason(k, .62, TR(0, -1.25, 31) @ FX)
    etoile_or(k, "Cisele", 1.3, TR(0, -1.25, 42) @ FX, .3)

q = refaire("banniere_sol")
k = q.k
D.tour(k, "MarbreB", [(2, 0), (2, .4), (1.6, .7), (1.0, .9), (.8, 1.6), (.4, 2.0)], 32)
D.tour(k, "Cisele", [(.3, 1.8), (.3, 21.6), (.6, 21.8), (.6, 22.1), (.25, 22.4), (.5, 23), (.001, 24.6)], 12)
D.tube(k, "Cisele", [(-3.7, 0, 20.6), (3.7, 0, 20.6)], .2, 8)
for s in (-1, 1):
    D.bille(k, "Cisele", (s * 3.9, 0, 20.6), .4, 10)
f = drap(k, "Azur", 6.4, 20.5, 8, 3, y=-.4, plis=2, amp=.2, nx=14, nz=10)
frange(k, "Cisele", f, 9, 1, .15)
blason(k, .4, TR(0, -.72, 14.4) @ FX)

q = refaire("grande_banniere")
k = q.k
D.tube(k, "Cisele", [(-15, 0, -1), (15, 0, -1)], .8, 12)
for s in (-1, 1):
    D.tour(k, "Cisele", [(.8, 0), (1.5, .4), (.8, 1.2), (1.7, 2.4), (1.4, 4), (.001, 6.4)], 24, TR(s * 14.6, 0, -1) @ Matrix.Rotation(s * math.pi / 2, 4, "Y"), D.godrons(8, .12))
    D.boite(k, "Cisele", (s * 9, 1.4, -1), (1, 3, 1.2), .1)
    D.tube(k, "Cisele", [(s * 15.5, -.4, -2), (s * 14.2, -1.2, -12), (s * 14.8, -1.2, -20)], .28, 6)
    D.tour(k, "Cisele", [(.001, -6), (1.1, -5.6), (.7, -2.4), (1.0, -1.6), (.3, 0)], 12, TR(s * 14.8, -1.2, -20))
f = drap(k, "Azur", 26, -1, -141, 11, y=-.6, plis=3, amp=1.0, nx=36, nz=40)
for u in (.03, .07, .93, .97):
    galon(k, "Cisele", f, u, .022, nz=40, d=.2)
frange(k, "Cisele", f, 27, 4.5, .42)
blason(k, 1.75, TR(0, -2.0, -84) @ FX)
etoile_or(k, "Cisele", 6.5, TR(0, -2.0, -34) @ FX, .9)
for i in range(8):
    etoile_or(k, "Cisele", 1.5, TR(9 * math.sin(TAU * i / 8), -2.0, -34 + 9 * math.cos(TAU * i / 8)) @ FX, .4, 4)
for z in (-54, -112):
    volutes(k, "Cisele", 3.2, TR(0, -2.0, z), .1)


# --- poutres blanches : colliers d'assemblage, platines étoilées, rotules --------------------------------------
def vers(a, b):
    """Repère d'origine a dont Z suit b - a."""
    return Matrix.Translation(a) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()


def orner(nom):
    poses = [p for p in bat.placements if p[0] == nom]
    lot, i, q_, noeuds = 0, 0, None, set()
    for a, b, r in ORNE.get(nom, []):
        L = (b - a).length
        if q_ is None or (i % 10 == 0 and sum(len(f.verts) - 2 for f in q_.k.groups["Nacre"][0].faces) > 6500):
            lot += 1
            q_ = Q(f"{nom}_orne{lot}", bat.kits[nom].fichier)
            nom_l = f"{nom}_orne{lot}"
            q_.k.bm("Nacre")
            for p in poses:
                bat.placements.append((nom_l, *p[1:]))
        i += 1
        k = q_.k
        grand = r > 1.6
        for m, s in ((vers(a, b), 1), (vers(b, a), 1)):
            d = max(3.2 * r, 5)
            if grand:
                D.tour(k, "Nacre", [(r * .98, d), (r * 1.3, d + .3 * r), (r * 1.3, d + .9 * r), (r * 1.12, d + 1.1 * r), (r * 1.12, d + 1.7 * r), (r * .98, d + 2 * r)], 10, m, bouchons=False)
            else:
                D.tour(k, "Nacre", [(r * .98, d), (r * 1.35, d + .4 * r), (r * 1.35, d + 1.1 * r), (r * .98, d + 1.5 * r)], 8, m, bouchons=False)
        for p in (a, b):
            c = tuple(round(v, 0) for v in p)
            if c not in noeuds:
                noeuds.add(c)
                D.bille(k, "Nacre", p, r * 1.75, 10)


for n_ in list(ORNE):
    orner(n_)

q = Q("pied_arbre", "enveloppe")          # pied des piliers obliques : base moulurée, cannelures, couronne de palmettes
k = q.k
D.tour(k, "Nacre", [(15, 0), (15, 1.6), (14, 2.2), (14, 3.4), (12.8, 4), (12.2, 5), (13, 6), (13, 7), (11.4, 8), (10.6, 9.4)], 48, module=lambda a, t, z: 1 + (.03 * abs(math.sin(12 * a)) if 2 < z < 3.6 else 0))
for i in range(12):
    palmette(k, "Nacre", 7.6, TR(0, 0, 7.4, 30 * i) @ Matrix.Translation((0, -11.2, 0)) @ Matrix.Rotation(-.16, 4, "X") @ FX, 5, .14, vol=False)
    D.boite(k, "Nacre", tuple(TR(0, 0, 0, 30 * i + 15) @ V3((0, -10.4, 20))), (1.3, 1.2, 25), .3, rot=math.radians(30 * i + 15)) if False else None
D.tour(k, "Cisele", [(10.4, 9.2), (11.3, 9.5), (11.3, 10.3), (10.2, 10.7)], 48, module=D.godrons(24, .03), bouchons=False)
for sg_ in (1, -1):
    for j in (1, 2, 3):
        s_, d_ = rive(sg_, 0)[j]
        x_, y_ = pos(sg_, s_, d_ * .8)
        bat.poser("pied_arbre", x_, y_, Z0 - 2)


# --- façades vitrées : meneaux moulurés, colliers, frise de cristal ----------------------------------------------
def meneau(k, x, z0, z1, l, p, y=1.5):
    """Montant blanc en étrave, arête vive vers l'extérieur."""
    q_ = [(-l / 2, p / 2), (-l / 2, -p * .2), (-l * .22, -p * .32), (0, -p * .62), (l * .22, -p * .32), (l / 2, -p * .2), (l / 2, p / 2)]
    bm = k.bm("Nacre")
    a, b = [[bm.verts.new((x + u, y + v, z)) for u, v in q_] for z in (z0, z1)]
    for i in range(len(q_)):
        j = (i + 1) % len(q_)
        bm.faces.new((a[i], a[j], b[j], b[i]))


def facade2(nom, verre, porte=False):
    q = refaire(nom)
    k = q.k
    z0 = 37 if porte else 5
    D.boite(k, "Nacre", (0, 1.5, .5), (40, 3, 9), .15)
    D.moulure(k, "Nacre", [(0, 0), (.5, .1), (.9, .7), (1.7, 1.2), (2.1, 1.9), (3.4, 2.2), (3.6, 2.6), (3.6, 3.6), (3.2, 4.0), (0, 4.2)], [(-20, 0, -4), (20, 0, -4)])
    for i in range(5):                          # denticules sous le nez de dalle
        for j in range(4):
            D.boite(k, "Nacre", (-18.4 + 8 * i + 1.7 * j, -.55, -3.1), (.9, 1.0, .8), 0)
        etoile_or(k, "Nacre", 1.5, TR(-16 + 8 * i, 0, 2.6) @ FX, .5, 8)
    meneau(k, -20, -4, 76, 2.8, 5.2, 0)
    for z in (10, 40, 70):
        D.moulure(k, "Nacre", [(0, 0), (.28, .15), (.28, .5), (.12, .7), (.28, .9), (.28, 1.25), (0, 1.4)], [(-21.5, 2.6, z), (-21.5, -1.2, z), (-20, -3.4, z), (-18.5, -1.2, z), (-18.5, 2.6, z)])
    if porte:
        for x in (-14, 14):
            D.boite(k, "Nacre", (x, 1.5, 18.5), (12, 3, 27), .12)
            cadre_or(k, "Nacre", 9.5, 23, TR(x, 0, 18.5) @ FX, .5, .4)
            blason(k, .62, TR(x, -.05, 19) @ FX, "Nacre", "Nacre")
        D.boite(k, "Nacre", (0, 1.5, 34.5), (40, 3, 5), .12)
        for y in (-.1, 3.1):
            f = TR(0, y) @ FX if y < 1 else TR(0, y, 0, 180) @ FX
            D.moulure(k, "Cisele", [(0, 0), (0, .5), (.3, .62), (.6, .4), (.95, .5), (1.2, .25), (1.3, 0)][::-1], [(-8, 0, 0), (-8, 32, 0), (8, 32, 0), (8, 0, 0)], False, f)
            palmette(k, "Cisele", 3, f @ Matrix.Translation((0, 33, .2)), 7)
    for x in (-19.4, 19.4):
        D.boite(k, "Nacre", (x, 1.5, (z0 + 76) / 2), (1.2, 3, 76 - z0), .1)
    for x in (-10, 0, 10):
        meneau(k, x, z0, 76, .9, 2.4)
        for z in (28.4, 52.4):
            if z > z0:
                D.tour(k, "Nacre", [(1.2, 0), (1.25, .2), (.7, .45), (.45, .8), (.001, .9)], 8, TR(x, .1, z) @ FX, lambda a, t, z: 1 + .12 * math.cos(6 * a), bouchons=False)
    for z in (28.4, 52.4):
        if z > z0:
            D.moulure(k, "Nacre", [(0, -.45), (.5, -.35), (.75, 0), (.5, .35), (0, .45)], [(-19.4, .9, z), (19.4, .9, z)])
    for i in range(4):                          # réseau d'arcs croisés sous l'imposte
        x = -15 + 10 * i
        for s in (-1, 1):
            D.tube(k, "Nacre", [(x - s * 5, 1.3, 58), (x - s * 4.2, 1.2, 65), (x - s * 1.6, 1.1, 71), (x + s * 2.6, 1.2, 75.6)], .28, 4, bouts=False)
    q.fin = False
    q.b(verre, 0, 1.5, z0, 40, .5, 76 - z0)
    q.fin = True
    q.b("NeonOr", 0, 9, 72, 38, 11, 1)


facade2("facade_baie", "Verre")
facade2("facade_bleue", "VerreB")
facade2("facade_porte", "Verre", True)

# --- parvis, pont, bassins -----------------------------------------------------------------------------------------
q = refaire("pavage")
k = q.k
filet_sol(k, "Cisele", -23, 23, -23, 23, .8, .1)
filet_sol(k, "BleuM", -21.4, 21.4, -21.4, 21.4, 1.5, .08)
for x in (-11, 11):
    for y in (-11, 11):
        losange(k, "Cisele", x, y, 10, 10, .07, .94)
        losange(k, "MarbreB", x, y, 9.4, 9.4, .06)
        losange(k, "BleuM", x, y, 5.6, 5.6, .09)
        for i in range(4):
            etoile_or(k, "Cisele", 1.5, Matrix.Translation((x + 6.4 * math.cos(i * math.pi / 2), y + 6.4 * math.sin(i * math.pi / 2), .06)), .08, 4)
        etoile_or(k, "Cisele", 3.6, Matrix.Translation((x, y, .09)), .1, 8)
D.tour(k, "MarbreB", [(8, .0), (8, .12), (.01, .13)], 32, bouchons=False)
D.moulure(k, "Cisele", [(.35, 0), (.25, .18), (-.25, .18), (-.35, 0)], [(6.6 * math.cos(TAU * i / 32), 6.6 * math.sin(TAU * i / 32), 0) for i in range(32)], True)
etoile_or(k, "BleuM", 6, Matrix.Translation((0, 0, .13)), .07, 8)
etoile_or(k, "Cisele", 5, Matrix.Translation((0, 0, .16)) @ Matrix.Rotation(math.pi / 8, 4, "Z"), .1, 8, .24)


def bal(k, mat, x, y, z=0.0, h=3.0, n=10, r=.62):
    """Balustre en double poire."""
    D.tour(k, mat, [(r, 0), (r, .1 * h), (r * .5, .16 * h), (r * .62, .22 * h), (r * 1.05, .4 * h), (r * .8, .56 * h), (r * .42, .74 * h), (r * .5, .8 * h), (r * .78, .86 * h), (r * .9, .9 * h), (r * .9, h)], n, TR(x, y, z), bouchons=False)


def balustrade(nom, L, nb, des):
    q = refaire(nom)
    k = q.k
    D.boite(k, "MarbreB", (0, 0, .4), (L, 2.4, .8), .1)
    for y, d in ((-1, 1), (1, -1)):
        D.moulure(k, "MarbreB", [(0, 0), (.25, .1), (.4, .4), (.3, .6), (.45, .75), (.45, .95), (.2, 1.0), (-.8, 1.0)], [(-d * L / 2, y * .8, 3.55), (d * L / 2, y * .8, 3.55)])
    for i in range(nb):
        x = -L / 2 + L * (i + .5) / nb
        if min(abs(x - v) for v in des) > 2.3:
            bal(k, "MarbreB", x, 0, .78, 2.8, 10, .74)
    for x in des:
        D.boite(k, "MarbreB", (x, 0, 2.6), (3.6, 3.6, 5.2), .15)
        D.moulure(k, "MarbreB", D.corniche(.9, .45), D.cadre_rect(x, 0, 3.6, 3.6, 4.6), True)
        for i in range(4):
            f = TR(x, 0, 2.6, 90 * i) @ Matrix.Translation((0, -1.8, 0)) @ FX
            cadre_or(k, "Cisele", 2.5, 3.1, f, .2, .14)
            rosace(k, "Cisele", .85, f, .3, 8, 16)
        D.tour(k, "Cisele", [(.8, 5.4), (1.0, 5.6), (.5, 5.9), (.95, 6.5), (1.05, 7.0), (.75, 7.6), (.3, 8.1), (.001, 8.8)], 16, TR(x, 0), D.godrons(8, .1), bouchons=False)


balustrade("balustrade_ile", LB, 24, (-LB / 2 + 1.8, 0))
balustrade("balustrade_courte", 39, 14, (-17.5, 17.5))


def lanterne(k, m, e=1.0):
    """Lanterne de cristal à six pans, base à l'origine."""
    D.tour(k, "Cisele", [(.2 * e, -.6 * e), (.9 * e, -.2 * e), (1.0 * e, 0), (.8 * e, .1 * e)], 12, m)
    D.tour(k, "NeonOr", [(.35 * e, .1 * e), (.85 * e, .6 * e), (1.15 * e, 2.4 * e), (.8 * e, 2.9 * e)], 6, m)
    for i in range(6):
        a = TAU * i / 6
        D.tube(k, "Cisele", [m @ V3((r * e * math.cos(a), r * e * math.sin(a), z * e)) for r, z in ((.9, .05), (1.22, 1.2), (1.3, 2.4), (.95, 3.0))], .09 * e, 5)
    D.tour(k, "Cisele", [(1.35 * e, 2.9 * e), (1.4 * e, 3.05 * e), (.8 * e, 3.4 * e), (.5 * e, 4.0 * e), (.2 * e, 4.2 * e), (.3 * e, 4.5 * e), (.001, 5.2 * e)], 12, m)


q = refaire("pont")
k = q.k
D.boite(k, "Nacre", (0, 0, -1.6), (62, 60, 3), .1)
D.boite(k, "Dalle", (0, 0, .0), (60, 60, .1), 0)
D.boite(k, "Bleu", (0, 0, .06), (22, 60, .1), 0)
for x in (-1, 1):
    D.boite(k, "Cisele", (x * 11.6, 0, .07), (.9, 60, .14), .03)
    D.boite(k, "Cisele", (x * 9.6, 0, .1), (.3, 60, .08), 0)
    D.boite(k, "BleuM", (x * 14.5, 0, .05), (2.6, 60, .08), 0)
    D.boite(k, "Cisele", (x * 27, 0, .05), (.4, 60, .08), 0)
    for i in range(6):
        losange(k, "Cisele", x * 14.5, -25 + 10 * i, 1.0, 3.4, .11)
        etoile_or(k, "Cisele", 2.3, Matrix.Translation((x * 21, -25 + 10 * i, .06)), .06, 4 if i % 2 else 8)
for i in range(3):
    m = Matrix.Translation((0, -20 + 20 * i, .12))
    laurier(k, "Cisele", 4.4, m, 8, 1.5)
    etoile_or(k, "Cisele", 3, m, .06)
for sg in (1, -1):
    x = 31 * sg
    f = TR(x, 0, 0, 90 * sg)                              # f : avant (-Y local) vers l'extérieur du pont
    D.moulure(k, "Nacre", [(0, 0), (.4, .2), (.8, 1), (1.6, 1.6), (1.8, 2.6), (1.2, 3.0), (0, 3.2)], [(-30, 0, -3.2), (30, 0, -3.2)], False, f)
    D.boite(k, "Nacre", (x, 0, .5), (1.8, 60, 1), .1)
    for i in range(20):
        y = -30 + 60 * (i + .5) / 20
        if 1 < i < 19 or i == 1:
            bal(k, "Nacre", x, y, .95, 2.8, 8, .66)
    for s in (-1, 1):
        D.moulure(k, "Nacre", [(0, 0), (.3, .1), (.45, .4), (.3, .6), (.4, .8), (.2, 1.0), (-.7, 1.05)], [(-30, -.6, 3.7), (30, -.6, 3.7)], False, TR(x, 0, 0, 90 * s))
    D.moulure(k, "Cisele", [(.3, 0), (.25, .22), (-.25, .22), (-.3, 0)], [(-30, 0, 4.72), (30, 0, 4.72)], False, f)
    q.b("NeonT", x + sg * 1.9, 0, -2.4, .3, 60, .5)
    arc = [(-30 + 3 * i, -8.4 + 4.8 * math.sin(math.pi * i / 20)) for i in range(21)]       # arche nervurée
    for y_, r_ in ((-.2, 1.5), (-1.9, .45)):
        D.tube(k, "Nacre" if r_ > 1 else "Cisele", [f @ V3((a, y_, z)) for a, z in arc], r_, 10 if r_ > 1 else 6, bouts=False)
    for i in range(1, 10):
        a = -30 + 6 * i
        zb = -8.4 + 4.8 * math.sin(math.pi * i / 10)
        D.tube(k, "Nacre", [f @ V3((a, -.4, zb)), f @ V3((a, -.6, -3))], .5, 6)
    # pile : dé mouluré, mât torsadé, crosse feuillagée et lanterne
    D.boite(k, "Nacre", (x, -30, -3.5), (6.6, 6.6, 13), .3)
    D.moulure(k, "Nacre", D.corniche(1.4, .9), D.cadre_rect(x, -30, 6.6, 6.6, 2.2), True)
    D.moulure(k, "Nacre", [(1, 0), (1, .5), (.4, 1), (0, 1.2)], D.cadre_rect(x, -30, 6.6, 6.6, .0), True)
    for i in range(4):
        g = TR(x, -30, -4.4, 90 * i) @ Matrix.Translation((0, -3.3, 0)) @ FX
        cadre_or(k, "Cisele", 5, 6, g, .3, .25)
        etoile_or(k, "Cisele", 2, g, .45)
    m = TR(x, -30, 3.4)
    D.tour(k, "Cisele", [(2.4, .2), (2.5, .5), (1.5, .9), (1.2, 1.6), (1.7, 2.2), (1.7, 2.8), (1.0, 3.2)], 24, m, D.godrons(8, .07))
    D.tour(k, "Nacre", [(1.0 - .55 * i / 14, 3 + 14.5 * i / 14) for i in range(15)], 18, m, lambda a, t, z: 1 + .12 * math.cos(6 * a - 9 * t), bouchons=False)
    D.rang_feuilles(k, "Cisele", 6, .85, 3.1, 3.4, 1.3, 0, m, sortie=.3, lobes=3, nu=4, nv=7) if False else None
    for i in range(6):
        petale(k, "Cisele", 3.4, .55, m @ TR(0, 0, 3, 60 * i) @ Matrix.Translation((0, -1.0, 0)) @ Matrix.Rotation(-.14, 4, "X") @ FX, .3)
    for z in (10, 17):
        anneau_or(k, "Cisele", .8 if z < 12 else .55, z, .22, 20, m)
    v = lambda a, z: m @ V3((-sg * a, 0, z))
    D.tube(k, "Nacre", [v(*p) for p in ((0, 17), (.2, 20.4), (1.8, 23.4), (5, 24.6), (8, 23.6), (9, 21.8))], lambda t: .5 - .22 * t, 10)
    D.spirale(k, "Cisele", (0, 0, 0), 2.0, 1.6, .22, m @ Matrix.Translation((-sg * 3.2, 0, 21.4)), sg, math.pi / 2, 22)
    D.tube(k, "Cisele", [v(*p) for p in ((.3, 19), (1.6, 20.2), (3.1, 19.4))], .16, 6)
    lanterne(k, m @ Matrix.Translation((-sg * 9, 0, 17.4)), .92)
    q.p("Cisele", [tuple(v(9, 21.9)), tuple(v(9, 22.4))], .12, 5)

q = refaire("rampe_pont")
k = q.k
q.fin = False
q.e("Dalle", [(-32, 0, 0), (-32, 0, -10), (-32, -57, -10)], (64, 0, 0))
q.e("Bleu", [(-11, 0, .1), (-11, 0, -.5), (-11, -57, -10.4), (-11, -57, -9.9)], (22, 0, 0))
for x in (-12, 11.1):
    q.e("Cisele", [(x, 0, .16), (x, 0, -.5), (x, -57, -10.4), (x, -57, -9.84)], (.9, 0, 0))
for x in (-31, 31):
    q.e("MarbreB", [(x - 1, 0, 4.6), (x - 1, 0, 0), (x - 1, -57, -10), (x - 1, -57, -5.4)], (2, 0, 0))
    q.fin = True
    D.moulure(k, "MarbreB", [(.9, 0), (1.3, .3), (1.3, .7), (.9, 1), (-.9, 1), (-1.3, .7), (-1.3, .3), (-.9, 0)], [(x, -52, -4.7), (x, 0, 4.4)])
    D.boite(k, "MarbreB", (x, -53, -5.5), (8, 8, 9), .3)
    D.moulure(k, "MarbreB", D.corniche(1.4, .9), D.cadre_rect(x, -53, 8, 8, -1.6), True)
    D.moulure(k, "MarbreB", [(.9, 0), (.9, .8), (.3, 1.4), (0, 1.5)], D.cadre_rect(x, -53, 8, 8, -10), True)
    for i in range(4):
        g = TR(x, -53, -5.4, 90 * i) @ Matrix.Translation((0, -4, 0)) @ FX
        cadre_or(k, "Cisele", 6, 5, g, .35, .25)
        blason(k, .34, g, lame_="Cisele", couronne=False)
    q.fin = False

q = refaire("miroir_eau")
k = q.k
D.boite(k, "Mosaique", (0, 0, .15), (21, 93, .7), 0)
D.boite(k, "Eau", (0, 0, 1.25), (20, 92, .2), 0)
bord = [(1.5, 0), (1.5, .4), (1.1, .7), (1.1, 1.2), (1.5, 1.5), (1.6, 1.9), (1.3, 2.1), (-.7, 2.1), (-1, 1.9), (-1, 0)]
D.moulure(k, "MarbreB", bord, D.cadre_rect(0, 0, 21.4, 93.4, -.2), True)
D.moulure(k, "Cisele", [(.25, 0), (.2, .16), (-.2, .16), (-.25, 0)], D.cadre_rect(0, 0, 21.8, 93.8, 1.9), True)
for s in (-1, 1):
    for i in range(12):
        rosace(k, "Cisele", .55, TR(s * 11.8, -44 + 8 * i, .75, 90 * s) @ FX, .22, 6, 12)
    q.b("NeonT", s * 9.8, 0, .9, .25, 90, .25)
r = random.Random("nenuphar")
for y in (-32, 0, 32):
    m = TR(0, y)
    D.tour(k, "MarbreB", [(2.8, .3), (2.8, 1.4), (2.0, 1.8), (1.0, 2.3), (.8, 3.2), (.95, 3.6), (1.8, 4.2), (3.2, 4.9), (3.9, 5.7), (4.0, 6.0), (3.7, 6.0), (2.6, 5.4), (.6, 5.2)], 32, m, lambda a, t, z: 1 + (.06 * abs(math.sin(8 * a)) if 4 < z < 5.8 else 0))
    D.tour(k, "Eau", [(3.6, 5.8), (.01, 5.85)], 24, m, bouchons=False)
    D.tour(k, "Cisele", [(.6, 5.2), (.8, 6.2), (.4, 6.8), (.7, 7.4), (.35, 8.2), (.001, 9)], 16, m, D.godrons(8, .1), bouchons=False)
    for i in range(12):
        c, s = math.cos(TAU * i / 12), math.sin(TAU * i / 12)
        D.jet(k, "Eau", (.3 * c, y + .3 * s, 8.6), (5.8 * c, y + 5.8 * s, 1.4), 4.2, .1, 4, 8)
        D.jet(k, "Eau", (3.95 * c, y + 3.95 * s, 5.9), (5.0 * c, y + 5.0 * s, 1.4), .3, .07, 4, 5)
for i in range(16):
    x, y = r.uniform(-8.5, 8.5), r.uniform(-43, 43)
    if min(abs(y - v) for v in (-32, 0, 32)) > 7.5:
        D.tour(k, "Feuille", [(r.uniform(.9, 1.6), 1.38), (.02, 1.42)], 11, TR(x, y, 0, r.uniform(0, 360)), lambda a, t, z: .25 if a < .4 else 1, bouchons=False)
        if i % 2:
            fleur(k, "Papier", "Cisele", (x + .3, y, 1.45), .85, nb=7)

q = refaire("parterre")
k, r = q.k, random.Random("parterre2")
D.boite(k, "Gazon", (0, 0, .45), (36.6, 36.6, .8), .05)
D.moulure(k, "MarbreB", [(.7, 0), (.7, .5), (.4, .8), (.5, 1.05), (.2, 1.25), (-.5, 1.25), (-.6, 1)], D.cadre_rect(0, 0, 36.8, 36.8, -.4), True)
for i in range(4):
    m = TR(0, 0, 0, 90 * i)
    for x in (-10.4, 10.4):                                # haies taillées : volume texturé hérissé de vraies feuilles
        D.boite(k, "Haie", tuple(m @ V3((x, -16.4, 1.9))), tuple(abs(v) for v in m.to_3x3() @ V3((11.6, 1.7, 2.2))), .3)
        for j in range(5):
            D.feuilles(k, "Feuille" if j % 2 else "Feuille2", tuple(m @ V3((x - 4.6 + 2.3 * j, -16.4, 2.2))), 1.7, 4, 1.2, r, .85)
    c = m @ V3((16.6, -16.6, 0))
    D.tour(k, "MarbreB", [(1.3, .7), (1.3, 1), (.9, 1.2), (1.0, 1.5), (1.5, 2.3), (1.6, 2.8), (1.2, 2.8)], 12, Matrix.Translation(c), bouchons=False)
    k.blob("Haie", None, (c.x, c.y, 4.6), 1.5, 1, .15, sub=2, seed=i)
    D.feuilles(k, "Feuille", (c.x, c.y, 4.6), 2.0, 18, 1.3, r, 1)
    for j in range(5):
        a = math.radians(90 * i + 18 * j + 9)
        fleur(k, ("Rouge", "Papier")[i % 2], "Cisele", (11.2 * math.cos(a), 11.2 * math.sin(a), 1.7), .85, nb=6, incl=.3, az=a, rangs=1)
        limbe(k, "Feuille", (11.2 * math.cos(a), 11.2 * math.sin(a), .8), a + 1, 1.5, .7, .7, .6, nu=2, nv=3)
D.tour(k, "MarbreB", [(3.4, .8), (3.4, 1.4), (2.4, 1.8), (1.2, 2.3), (.9, 3.4), (1.5, 4), (2.8, 4.8), (3.2, 5.7), (2.8, 5.8)], 20, module=lambda a, t, z: 1 + (.06 * abs(math.sin(7 * a)) if 3.8 < z < 5.6 else 0))
D.tour(k, "Cisele", [(3.0, 5.0), (3.2, 5.1), (3.3, 5.5), (3.1, 5.6)], 20, bouchons=False)
for i in range(4):
    a = TAU * i / 4
    D.feuilles(k, "Feuille2" if i % 2 else "Feuille", (1.3 * math.cos(a), 1.3 * math.sin(a), 7.4), 2.0, 30, 1.3, r, .9)
for i in range(7):
    a = TAU * i / 7
    fleur(k, "Rouge", "Cisele", (1.9 * math.cos(a), 1.9 * math.sin(a), 8.2 + .8 * (i % 2)), .7, nb=6, incl=.6, az=a, rangs=1)
changer("ile", Feuille="Gazon", Or="Cisele", Pierre="Dalle", Turquoise="BleuM")
changer("lagon", Pierre="MarbreB")


# --- fontaines -------------------------------------------------------------------------------------------------------
def nappes(k, r0, z0, r1, z1, nb, e, dec=0.0, sel=lambda i: True):
    """Rideau de filets fins tombant d'une vasque dans l'autre."""
    for i in range(nb):
        if sel(i):
            a = TAU * (i + dec) / nb
            c, s = math.cos(a), math.sin(a)
            D.tube(k, "Eau", [((r0 + (r1 - r0) * t ** .6) * c, 0 + (r0 + (r1 - r0) * t ** .6) * s, z0 + (z1 - z0) * t ** 1.7) for t in (0, .2, .45, .7, 1)], lambda t: e * (1 - .45 * t), 4, bouts=False)


q = refaire("fontaine")
k = q.k
N8 = lambda a, t, z: 1
D.tour(k, "MarbreB", [(30, 0), (30, .5), (29.2, .9), (28.8, 1.2), (28.8, 2.1), (29.3, 2.4), (29.8, 2.7), (29.8, 3.0), (29.4, 3.15), (27, 3.15), (26.5, 2.9), (26.5, .4)], 72, bouchons=False)
D.tour(k, "Mosaique", [(26.6, .5), (.1, .52)], 48, bouchons=False)
D.tour(k, "Eau", [(26.5, 2.05), (.1, 2.1)], 48, bouchons=False)
D.moulure(k, "Cisele", [(.3, 0), (.2, .2), (-.2, .2), (-.3, 0)], [(28.2 * math.cos(TAU * i / 72), 28.2 * math.sin(TAU * i / 72), 3.12) for i in range(72)], True)
for i in range(24):
    f = TR(0, 0, 1.65, 15 * i) @ Matrix.Translation((0, -28.75, 0)) @ FX
    rosace(k, "Cisele", .8, f, .3, 8, 16)
    D.boite(k, "MarbreB", tuple(TR(0, 0, 1.6, 15 * i + 7.5) @ V3((0, -28.9, 0))), (1.4, .9, 1.7), .1, rot=math.radians(15 * i + 7.5))
k2 = Q("fontaine_haut", bat.kits["fontaine"].fichier).k
D.tour(k2, "MarbreB", [(6.4, .5), (6.4, 1.6), (5.6, 2.2), (5.0, 3.2), (3.6, 4.2), (2.9, 6), (3.3, 7), (3.3, 7.6), (2.6, 8.2), (2.8, 9.2), (5, 10.4), (9, 11.8), (11.8, 13), (12.6, 13.8), (12.6, 14.2), (12, 14.2), (10, 13), (2, 12.4)], 64,
       module=lambda a, t, z: 1 + (.045 * abs(math.sin(16 * a)) if 9.6 < z < 13.2 else 0), bouchons=False)
D.tour(k2, "Eau", [(11.8, 13.9), (.1, 13.95)], 40, bouchons=False)
D.tour(k2, "MarbreB", [(2.4, 12.6), (2.4, 14.6), (1.7, 15.4), (1.4, 17), (1.6, 18.4), (1.3, 19), (1.6, 19.8), (3, 20.6), (5.2, 21.6), (6.4, 22.4), (6.4, 22.8), (6, 22.8), (4, 21.8), (.5, 21.5)], 48, module=lambda a, t, z: 1 + (.05 * abs(math.sin(10 * a)) if 20.4 < z < 22.2 else 0), bouchons=False)
D.tour(k2, "Eau", [(5.9, 22.5), (.1, 22.55)], 32, bouchons=False)
D.tour(k2, "Cisele", [(12.3, 13.2), (12.95, 13.4), (12.95, 13.9), (12.5, 14.0)], 64, module=D.godrons(32, .02), bouchons=False)
D.rang_feuilles(k2, "Cisele", 8, 2.9, 6.6, 4.4, 2.4, 0, sortie=.45, lobes=4, nu=6, nv=9)
D.tour(k2, "Cisele", [(1.3, 21.5), (1.6, 23), (1.0, 24.2), (.8, 25.4), (1.6, 26.2), (1.7, 26.8), (.9, 27.4)], 28, module=D.godrons(8, .08))
for i in range(8):                                                   # bouquet de cristal au sommet
    m = TR(0, 0, 27, 45 * i) @ Matrix.Translation((0, -.7, 0)) @ Matrix.Rotation(-.32, 4, "X") @ FX
    cristal(k2, "Turquoise", 8.4 if i % 2 else 6, 1.0, m, .6)
    cristal(k2, "Turquoise", 8.4 if i % 2 else 6, 1.0, m @ Matrix.Rotation(math.pi, 4, "Y"), .5)
D.tour(k2, "NeonT", [(.4, 27), (.9, 31), (.5, 37), (.001, 41)], 6)
for i in range(8):                                                   # griffons-mascarons cracheurs : tête sculptée
    m = TR(0, 0, 0, 45 * i)
    visage(k2, "Cisele", m @ TR(0, -6.0, 3.0), 1.35, barbe=True, nu=18, nv=16)
    D.jet(k2, "Eau", tuple(m @ V3((0, -7.4, 2.7))), tuple(m @ V3((0, -14, 2.1))), 1.4, .16, 5, 8)
nappes(k2, 12.7, 14.1, 15.2, 2.2, 48, .13)
nappes(k2, 6.45, 22.7, 8.2, 14, 32, .1)
for i in range(24):
    c, s = math.cos(TAU * (i + .5) / 24), math.sin(TAU * (i + .5) / 24)
    D.jet(k2, "Eau", (25.4 * c, 25.4 * s, 3), (10 * c, 10 * s, 14), 7.5, .16, 5, 12)
    D.tour(k2, "Cisele", [(.7, 1.9), (.8, 2.3), (.4, 2.6), (.3, 3.1)], 10, TR(25.4 * c, 25.4 * s))
q2 = bat.kits["fontaine"]
for i in range(16):
    a = TAU * i / 16
    q.b("NeonT", 26.2 * math.cos(a), 26.2 * math.sin(a), 1.2, .4, 5, .4, math.degrees(a))
for p in [p for p in bat.placements if p[0] == "fontaine"]:
    bat.placements.append(("fontaine_haut", *p[1:]))

q = refaire("vasque")
k = q.k
D.tour(k, "MarbreB", [(7, 0), (7, .4), (6.5, .7), (6.5, 1.5), (6.9, 1.8), (7, 2.1), (6.7, 2.25), (5.9, 2.25), (5.8, .5)], 36, bouchons=False)
D.tour(k, "Mosaique", [(5.9, .55), (.1, .56)], 28, bouchons=False)
D.tour(k, "Eau", [(5.85, 1.5), (.1, 1.52)], 28, bouchons=False)
for i in range(12):
    rosace(k, "Cisele", .5, TR(0, 0, 1.1, 30 * i) @ Matrix.Translation((0, -6.45, 0)) @ FX, .2, 6, 9)
D.tour(k, "MarbreB", [(1.8, .5), (1.8, 1.4), (1.1, 1.9), (.8, 3), (1.0, 3.6), (.7, 4.2), (.9, 4.9), (2.2, 5.6), (3.3, 6.3), (3.5, 6.8), (3.2, 6.85), (2, 6.2), (.3, 6)], 28, module=lambda a, t, z: 1 + (.06 * abs(math.sin(8 * a)) if 4.8 < z < 6.6 else 0), bouchons=False)
D.tour(k, "Eau", [(3.1, 6.6), (.1, 6.62)], 24, bouchons=False)
anneau_or(k, "Cisele", .95, 3.6, .14, 24)
D.tour(k, "Cisele", [(.7, 6), (.9, 7), (.5, 7.6), (.8, 8.3), (.95, 9), (.6, 9.7), (.25, 10.2), (.001, 11)], 20, module=D.godrons(8, .1), bouchons=False)
nappes(k, 3.5, 6.75, 4.5, 1.55, 15, .06)
for i in range(8):
    c, s = math.cos(TAU * i / 8), math.sin(TAU * i / 8)
    D.jet(k, "Eau", (.2 * c, .2 * s, 10.6), (2.6 * c, 2.6 * s, 6.7), 1.6, .06, 3, 6)
q.l("NeonT", [(5.6, .9), (5.75, 1), (5.75, 1.2)], n=20)


# --- statues ----------------------------------------------------------------------------------------------------------
def socle2(k, r_, corps="BleuM"):
    D.tour(k, "MarbreB", [(r_, 0), (r_, .8), (r_ - .3, 1.05), (r_ - .3, 1.3), (r_ - .9, 1.7), (r_ - 1.05, 2.1)], 32)
    D.tour(k, corps, [(r_ - 1.05, 2.0), (r_ - 1.05, 5.4)], 32, bouchons=False)
    D.tour(k, "Cisele", [(r_ - 1.05, 1.9), (r_ - .75, 2.0), (r_ - .7, 2.25), (r_ - 1.05, 2.4)], 48, module=D.godrons(24, .015), bouchons=False)
    D.tour(k, "MarbreB", [(r_ - 1.1, 5.2), (r_ - .8, 5.4), (r_ - .7, 5.8), (r_ - .2, 6.2), (r_ - .1, 6.7), (r_ - .4, 7), (.01, 7.02)], 32, bouchons=False)
    for i in range(8):
        f = TR(0, 0, 0, 45 * i) @ Matrix.Translation((0, -(r_ - 1.0), 0)) @ FX
        a0 = math.pi / 8
        D.tube(k, "Cisele", [((r_ - .85) * math.sin(TAU * i / 8 + a0 * (2 * v - 1)), -(r_ - .85) * math.cos(TAU * i / 8 + a0 * (2 * v - 1)), 4.9 - 1.0 * math.sin(math.pi * v)) for v in (0, .17, .33, .5, .67, .83, 1)], lambda t: .1 + .12 * math.sin(math.pi * t), 6)
        rosace(k, "Cisele", .5, TR(0, 0, 4.95, 45 * i + 22.5) @ Matrix.Translation((0, -(r_ - 1.0), 0)) @ FX, .28, 6, 9)
        etoile_or(k, "Cisele", .75, f @ Matrix.Translation((0, 3.1, 0)), .2)


for n_, pose in (("statue_heros", "glaive"), ("statue_garde", "garde"), ("statue_archere", "archere"), ("statue_mage", "mage")):
    q = refaire(n_)
    socle2(q.k, 5.2)
    q.m = Matrix.Translation((0, 0, 7)) @ Matrix.Scale(1.25, 4)
    figure(q, pose, "MarbreB", "Cisele")
    q.tr()

for n_, coiffe in (("buste", 0), ("buste_2", 1), ("buste_3", 2)):
    q = refaire(n_) if not coiffe else variante("buste", n_)
    k = q.k
    D.tour(k, "MarbreB", [(1.7, 0), (1.7, .4), (1.45, .7), (1.3, .8), (1.3, 1.05), (1.05, 1.3)], 28)
    D.tour(k, "BleuM", [(1.02, 1.2), (.92, 5.0)], 28, module=D.cannelures(14, .07), bouchons=False)
    D.tour(k, "Cisele", [(1.0, 1.25), (1.18, 1.35), (1.18, 1.6), (1.0, 1.7)], 28, bouchons=False)
    D.tour(k, "MarbreB", [(.95, 4.9), (1.15, 5.1), (1.5, 5.5), (1.6, 5.8), (1.5, 6), (.01, 6.02)], 28, bouchons=False)
    D.tour(k, "Cisele", [(.8, 6), (.95, 6.15), (.55, 6.4), (.5, 6.7)], 20, bouchons=False)
    prof = [(0, .5), (.12, .95), (.35, 1.25), (.55, 1.62), (.66, 1.66), (.76, 1.15), (.84, .55), (.9, .4), (1, .38)]

    def torse(u, v, prof=prof):                                  # épaules drapées : plis en écharpe, poitrine, cou
        for (v0, r0), (v1, r1) in zip(prof, prof[1:]):
            if v <= v1 + 1e-6:
                t = (v - v0) / (v1 - v0)
                l_ = r0 + (r1 - r0) * t * t * (3 - 2 * t)
                break
        a = TAU * u
        x, y, z = l_ * math.cos(a), l_ * (.56 + .44 * max(0, v - .8) / .2) * math.sin(a), 6.5 + 3.1 * v
        drap = min(1, max(0, (.78 - v) / .1))
        p = drap * (.05 * math.sin(7.5 * (z + .75 * x)) + .10 * math.exp(-((abs(x) - .55) / .38) ** 2 - ((v - .42) / .16) ** 2) * (y < 0))
        return (x * (1 + p), y * (1 + p * 1.6) - .02, z)
    D.grille(k, "MarbreB", torse, 28, 18)
    D.tour(k, "Cisele", [(.3, 0), (.34, .06), (.2, .16), (.001, .2)], 14, TR(-.95, -.80, 8.35) @ FX, D.godrons(7, .1), bouchons=False)
    visage(k, "MarbreB", TR(0, -.12, 10.2), .92, barbe=coiffe == 1, nu=22, nv=18)
    m = TR(0, -.12, 10.2)
    if coiffe == 0:                                               # héros lauré
        for i in range(9):
            for s in (-1, 1):
                a = math.radians(14 + 17 * i)
                petale(k, "Cisele", .55, .13, m @ Matrix.Translation((s * .84 * math.sin(a), -.9 * math.cos(a) , .42 + .08 * math.sin(a))) @ Matrix.Rotation(s * a, 4, "Z") @ Matrix.Rotation(-s * 1.0, 4, "Y") @ FX, .1, 3)
        k.blob("MarbreB", None, (0, .12, 10.55), .86, .82, .16, sub=2, seed=3)
    elif coiffe == 1:                                             # vieux mage couronné
        D.tour(k, "Cisele", [(.8, .42), (.86, .5), (.84, .82), (.92, 1.0)], 24, m, lambda a, t, z: 1, bouchons=False)
        for i in range(8):
            petale(k, "Cisele", .7, .22, m @ TR(0, 0, .8, 45 * i) @ Matrix.Translation((0, -.84, 0)) @ FX, .1, 3)
        k.blob("MarbreB", None, (0, .25, 10.35), .9, 1.05, .2, sub=2, seed=5)
    else:                                                         # guerrière casquée
        D.tour(k, "Cisele", [(.95, .28), (.98, .5), (.93, .85), (.7, 1.2), (.35, 1.4), (.001, 1.46)], 24, m @ TR(0, .1), bouchons=False)
        D.tube(k, "Cisele", [m @ V3(p) for p in ((0, -.75, 1.1), (0, -.2, 1.75), (0, .6, 1.7), (0, 1.15, .8), (0, 1.1, -.3))], lambda t: .1 + .14 * math.sin(math.pi * t), 8)
        for s in (-1, 1):
            petale(k, "Cisele", 1.25, .3, m @ Matrix.Translation((s * .82, -.25, .5)) @ Matrix.Rotation(math.pi / 2 * s, 4, "Z") @ Matrix.Rotation(math.pi, 4, "X") @ FX, .1)
varier("buste", ["buste_2", "buste_3"])

q = refaire("niche")
k = q.k
f = Matrix.Translation((0, 0, 0)) @ FX
D.boite(k, "MarbreB", (0, -2.2, 2.3), (17, 4.4, 4.6), .15)
D.moulure(k, "MarbreB", D.corniche(1.2, .7), [(-8.5, 0, 3.4), (-8.5, -4.4, 3.4), (8.5, -4.4, 3.4), (8.5, 0, 3.4)])
cadre_or(k, "Cisele", 14, 2.2, TR(0, -4.4, 1.9) @ FX, .3, .22)
etoile_or(k, "Cisele", .9, TR(0, -4.4, 1.9) @ FX, .3)
for s in (-1, 1):
    volutes(k, "Cisele", .55, TR(s * 3.8, -4.45, 1.8), .13, 14)
    m = TR(s * 7, -1.6, 0)
    D.tour(k, "MarbreB", [(1.3, 4.5), (1.3, 4.9), (1.05, 5.2), (1.05, 5.5), (.86, 5.7)], 16, m, bouchons=False)
    D.tour(k, "MarbreB", [(.86, 5.7), (.76, 26.7)], 24, m, D.cannelures(12, .1), bouchons=False)
    D.tour(k, "Cisele", [(.74, 26.5), (.95, 26.7), (.8, 27), (1.0, 28.2), (1.4, 28.8), (1.5, 29.2), (.8, 29.4)], 14, m, bouchons=False)
    for i in range(6):
        petale(k, "Cisele", 2.0, .36, m @ TR(0, 0, 27, 60 * i) @ Matrix.Translation((0, -.78, 0)) @ Matrix.Rotation(-.22, 4, "X") @ FX, .25)
D.boite(k, "Azur", (0, -.25, 17), (13, .4, 26), .02)
D.moulure(k, "MarbreB", D.corniche(1.4, .8), [(-8.6, 0, 29.2), (-8.6, -2.8, 29.2), (8.6, -2.8, 29.2), (8.6, 0, 29.2)])
q.fin = False
q.e("MarbreB", [(-9, 0, 30.4), (9, 0, 30.4), (0, 0, 38)], (0, -2.6, 0))
q.fin = True
D.moulure(k, "Cisele", [(0, 0), (.15, .4), (.6, .5), (.8, 0)][::-1], [(9.4, 30.4, 2.6), (0, 38.3, 2.6), (-9.4, 30.4, 2.6)][::-1], False, f)
palmette(k, "Cisele", 4.4, f @ Matrix.Translation((0, 31.4, 2.6)), 7, .14)
rosace(k, "Cisele", 5.4, TR(0, -.42, 18.6) @ FX, .3, 16, 32)
q.m = Matrix.Translation((0, -1.3, 4.6)) @ Matrix.Scale(1.05, 4)
figure(q, "garde", "MarbreB", "Cisele")
q.tr()
q.b("NeonOr", 0, -.7, 28.6, 11, .5, .3)


# --- mobilier -----------------------------------------------------------------------------------------------
def pied_t(k, mat, x, y, h, r=.3, z=0.0, n=10, m=None):
    D.tour(k, mat, [(r * .7, 0), (r, h * .1), (r * .5, h * .24), (r * 1.1, h * .62), (r * .6, h * .82), (r, h)], n, (m or Matrix()) @ TR(x, y, z), bouchons=False)


def coussin(k, mat, L, P, h, m):
    """Coussin gonflé, coins pincés (deux faces, plan XY de m)."""
    for s in (1, -1):
        D.grille(k, mat, lambda u, v: ((u - .5) * L * (1 - .1 * math.sin(math.pi * v)) * s, (v - .5) * P * (1 - .1 * math.sin(math.pi * u)), s * h / 2 * (math.sin(math.pi * u) * math.sin(math.pi * v)) ** .45), 6, 6, m)


q = refaire("bibliotheque")
k = q.k
r = random.Random("livres2")
for x in (-9.5, 9.5):
    D.boite(k, "Bois", (x, 0, 15), (1, 3, 30), .08)
    f = TR(x, -1.5, 0) @ FX
    D.boite(k, "Bois", (0, 1.4, .15), (1.3, 2.8, .5), .08, m=f)
    D.tour(k, "Cisele", [(.3, 3), (.42, 3.1), (.42, 3.4), (.3, 3.5)], 10, TR(x, -1.6), bouchons=False)
    D.tour(k, "Bois", [(.32, 3.4), (.3, 26.4)], 12, TR(x, -1.6), D.cannelures(6, .16), bouchons=False)
    palmette(k, "Cisele", 2.1, f @ Matrix.Translation((0, 26.4, .3)) @ Matrix.Diagonal((.55, 1, 1, 1)), 5, vol=False)
D.boite(k, "Bois", (0, 1.3, 15), (19, .4, 30), 0)
D.boite(k, "Bois", (0, -.2, .6), (20, 3.2, 1.2), .1)
for y, d, z in ((-1.5, 1, 28.8),):
    D.moulure(k, "Bois", D.corniche(1.9, 1.1), [(-10, 1.4, z), (-10, y, z), (10, y, z), (10, 1.4, z)])
D.moulure(k, "Cisele", [(0, 0), (.25, .1), (.25, .4), (0, .5)], [(-9, -1.5, 28.2), (9, -1.5, 28.2)])
palmette(k, "Cisele", 3.4, TR(0, -1.9, 29.4) @ FX, 7, .14)
for i in range(5):
    rosace(k, "Cisele", .42, TR(-7.6 + 3.8 * i, -1.8, .6) @ FX, .16, 6, 10)
CU = ("CuirB", "CuirR", "Cuir")
for i in range(8):
    z = 1.2 + 3.5 * i
    if i:
        D.boite(k, "Bois", (0, -.1, z - .13), (18.2, 2.5, .26), 0)
    x, c_, n_ = -9.0, r.choice(CU), 0
    while x < 8.5:
        w = r.uniform(.85, 1.32)
        if n_ <= 0:
            c_, n_, h_ = r.choice(CU), r.randint(3, 8), r.uniform(2.1, 2.95)
        n_ -= 1
        if r.random() < .05:
            x += w
            continue
        if i < 2:
            D.livre(k, c_, "Papier", "Cisele", x, -.75, z, w * .95, h_ * r.uniform(.96, 1), 1.7, None, 0, 1)
        else:                                       # hors de portée : dos bombé et coiffe seulement
            pt = [(x, .9), (x, -.6), (x + w * .25, -.82), (x + w * .7, -.82), (x + w * .95, -.6), (x + w * .95, .9)]
            bm = k.bm(c_)
            a, b = [[bm.verts.new((u, v, zz)) for u, v in pt] for zz in (z, z + h_ * r.uniform(.95, 1))]
            for j in range(5):
                bm.faces.new((a[j], a[j + 1], b[j + 1], b[j]))
            bm.faces.new(b)
        x += w
dos(q, 1.5, 19.6, 28.6, 1)

q = refaire("etagere_potions")
k, r = q.k, random.Random("potions2")
for x in (-6.8, 6.8):
    D.boite(k, "Bois", (x, 0, 8), (.7, 2.8, 16), .08)
D.boite(k, "Bois", (0, 1.2, 8), (13.6, .3, 16), 0)
D.moulure(k, "Bois", D.corniche(1.4, .8), [(-7, 1.3, 15.2), (-7, -1.4, 15.2), (7, -1.4, 15.2), (7, 1.3, 15.2)])
palmette(k, "Cisele", 2.2, TR(0, -1.7, 15.6) @ FX, 7)
for z in (.4, 3.6, 6.8, 10, 13):
    D.boite(k, "Bois", (0, 0, z + .15), (13.4, 2.4, .3), 0)
    D.moulure(k, "Cisele", [(0, 0), (.1, .1), (0, .2)], [(-6.5, -1.2, z + .05), (6.5, -1.2, z + .05)])
    x = -6
    while x < 6.2:
        h, y = r.uniform(.95, 1.5), r.uniform(-.4, .3)
        ma, g = r.choice(("NeonV", "NeonT", "NeonT", "Verre")), r.randint(0, 2)
        p = ([(.4, 0), (.52, .3), (.5, .6), (.16, .95), (.17, 1.25)], [(.3, 0), (.34, .1), (.34, .9), (.15, 1.05), (.17, 1.35)], [(.18, 0), (.6, .16), (.35, .6), (.12, 1.0), (.18, 1.4)])[g]
        D.tour(k, ma, [(a * h, b * h) for a, b in p], 6, TR(x, y, z + .3), bouchons=False)
        D.tour(k, "Cisele", [(.2 * h, p[-1][1] * h - .06), (.22 * h, p[-1][1] * h + .1), (.001, p[-1][1] * h + .34)], 5, TR(x, y, z + .3), bouchons=False)
        x += r.uniform(1.15, 1.7)
dos(q, 1.35, 13.6, 16)

q = refaire("canape")
k = q.k
arc_ = lambda a, R: (R * math.sin(a), R * math.cos(a) - 2)
A0 = math.radians(66)
nb = 5
def bande(mat, prof, nu, f=None):
    """Profil [(rayon, z)] balayé le long de l'arc du canapé."""
    D.grille(k, mat, lambda u, v: (lambda i: (*arc_(-A0 + 2 * A0 * u, prof[i][0]), prof[i][1] + (f(u, i) if f else 0)))(min(len(prof) - 1, round(v * (len(prof) - 1)))), nu, len(prof) - 1)
bande("Bois", [(5.4, .55), (5.3, .8), (5.4, 1.1), (5.55, 1.15)][::1], 20)
bande("Azur", [(5.5, 1.1), (5.45, 1.5), (5.7, 1.95), (6.4, 2.12), (7.3, 2.05), (7.6, 1.9)], 30, lambda u, i: -.2 * (abs(math.sin(math.pi * nb * u)) < .16) if i > 1 else 0)
bande("Azur", [(7.5, 1.8), (7.45, 2.8), (7.7, 3.9), (8.1, 4.35), (8.5, 4.2)], 30, lambda u, i: -.12 * (abs(math.sin(math.pi * 2 * nb * u)) < .3))
bande("Azur", [(8.5, 4.3), (8.75, 3.6), (8.6, .8)], 20)
bande("Cisele", [(8.55, 4.12), (8.62, 4.5), (8.3, 4.62), (8.1, 4.36)][::-1], 16)
bande("Cisele", [(5.36, .5), (5.2, .62), (5.36, .76)], 14)
for i in range(6):
    a = -A0 * .94 + 2 * A0 * .94 * i / 5
    for R in (5.7, 8.3):
        pied_t(k, "Cisele", *arc_(a, R), .62, .24, n=5)
for s in (-1, 1):
    x, y = arc_(s * A0, 7.05)
    m = TR(x, y, 0, -s * math.degrees(A0))
    D.tour(k, "Azur", [(.62, -1.6), (.68, -1.4), (.68, 1.4), (.62, 1.6)], 14, m @ TR(0, 0, 2.75) @ FX)
    D.boite(k, "Azur", (0, 0, 1.6), (1.0, 3.1, 1.9), .12, m=m)
    rosace(k, "Cisele", .55, m @ TR(0, -1.6, 2.75) @ FX, .18, 6, 9)
for i, a in enumerate((-46, 2, 44)):
    a = math.radians(a)
    x, y = arc_(a, 7.05)
    coussin(k, "Rouge", 1.7, 1.7, .7, TR(x, y, 2.85, -math.degrees(a)) @ Matrix.Rotation(1.15, 4, "X") @ Matrix.Rotation(.25 * i, 4, "Z"))
D.tour(k, "Cisele", [(1.5, 0), (1.5, .15), (.6, .4), (.35, .8), (.55, 1.1), (.4, 1.4), (1.7, 1.72)], 14, module=lambda a, t, z: 1 + .08 * math.cos(5 * a))
D.tour(k, "MarbreB", [(2.4, 1.68), (2.65, 1.76), (2.68, 1.92), (2.55, 2.0), (.01, 2.01)], 20, bouchons=False)
D.tour(k, "Cisele", [(2.66, 1.74), (2.74, 1.8), (2.74, 1.86), (2.66, 1.9)], 20, bouchons=False)
chope(q, .8, .5, 2)
chope(q, -.9, -.3, 2)
D.livre(k, "Rouge", "Papier", "Cisele", 0, 0, 0, .3, 1.5, 1.1, TR(.4, -1.7, 2.02, 24) @ Matrix.Rotation(-math.pi / 2, 4, "Y") @ Matrix.Translation((-.0, 0, 0)), 0, 2) if False else None

for n_, cu in (("fauteuil", "Cuir"), ("fauteuil_2", "CuirB"), ("fauteuil_3", "CuirR")):
    q = refaire(n_) if cu == "Cuir" else variante("fauteuil", n_)
    k = q.k
    D.boite(k, "Bois", (0, 0, .85), (3.5, 3.2, .4), .08)
    for x in (-1.5, 1.5):
        for y in (-1.35, 1.35):
            pied_t(k, "Cisele", x, y, .68, .22, n=7)
    capiton(k, cu, 2.7, 3.0, 1.0, 1.05, 1, 1, TR(0, -.15), nu=8, creux=0)
    D.boite(k, cu, (0, -1.5, 1.35), (2.7, .3, .75), .1)
    # dossier capitonné à oreilles
    D.grille(k, cu, lambda u, v: ((u - .5) * (3.1 + .5 * v), 1.15 + .45 * v - 1.15 * abs(2 * u - 1) ** 4 * (.35 + .65 * v) - .28 * (abs(math.sin(math.pi * 4 * u + math.pi * (round(v * 9) // 3 % 2) / 2)) * abs(math.sin(math.pi * 3 * v))) ** .5 * (abs(2 * u - 1) < .8), 1.5 + 3.6 * v + .35 * v * math.sin(math.pi * u)), 16, 9)
    D.grille(k, cu, lambda u, v: ((.5 - u) * (3.3 + .5 * v), 1.55 + .5 * v - .9 * abs(2 * u - 1) ** 4 * (.35 + .65 * v), 1.0 + 4.25 * v + .35 * v * math.sin(math.pi * u)), 8, 3)
    D.tube(k, "Cisele", [((u - .5) * 3.75, 1.85 - 1.0 * abs(2 * u - 1) ** 4, 5.18 + .35 * math.sin(math.pi * u)) for u in (i / 12 for i in range(13))], .13, 5)
    for s in (-1, 1):                          # accotoirs roulés
        D.boite(k, cu, (s * 1.65, -.1, 1.75), (.6, 3.0, 1.5), .1)
        D.tour(k, cu, [(.36, -1.6), (.42, -1.45), (.42, 1.3), (.3, 1.4)], 12, TR(s * 1.72, 0, 2.62) @ FX)
        rosace(k, "Cisele", .36, TR(s * 1.72, -1.4, 2.62) @ FX @ Matrix.Translation((0, 0, .02)), .14, 6, 10)
varier("fauteuil", ["fauteuil_2", "fauteuil_3"])

q = refaire("coffre")
k, r = q.k, random.Random("or2")
D.boite(k, "Bois", (0, 0, 1.2), (5, 3.2, 1.9), .12)
D.moulure(k, "Cisele", [(.18, 0), (.18, .2), (.05, .34), (0, .34)], D.cadre_rect(0, 0, 5, 3.2, .18), True)
D.moulure(k, "Cisele", [(0, 0), (.12, .05), (.12, .25), (0, .3)], D.cadre_rect(0, 0, 5, 3.2, 1.9), True)
for x in (-2.2, 2.2):
    for y in (-1.3, 1.3):
        D.bille(k, "Cisele", (x, y, .22), .3, 8)
mc = Matrix.Translation((0, 1.5, 2.2)) @ Matrix.Rotation(-1.05, 4, "X")          # couvercle bombé, charnière arrière
for e_, ma, s in ((1.6, "Bois", 1), (1.42, "Rouge", -1)):
    D.grille(k, ma, lambda u, v: (s * (u - .5) * 5, -1.6 - e_ * math.cos(math.pi * v), .95 * e_ / 1.6 * math.sin(math.pi * v)), 1, 8, mc)
for x in (-2.5, 2.5):
    bm = k.bm("Bois")
    p = [bm.verts.new(mc @ V3((x, -1.6 - 1.6 * math.cos(math.pi * i / 8), .95 * math.sin(math.pi * i / 8)))) for i in range(9)]
    bm.faces.new(p)
for x in (-1.8, 0, 1.8):
    D.boite(k, "Cisele", (x, -1.62, 1.1), (.42, .1, 1.7), .03)
    D.grille(k, "Cisele", lambda u, v: (x + (u - .5) * .42, -1.6 - 1.68 * math.cos(math.pi * v), 1.0 * math.sin(math.pi * v)), 1, 8, mc)
    for z in (.6, 1.5):
        D.bille(k, "Cisele", (x, -1.68, z), .1, 6)
D.tour(k, "Cisele", [(.5, 0), (.5, .14), (.3, .22), (.12, .16)], 14, TR(0, -1.66, 1.45) @ FX)
D.grille(k, "Or", lambda u, v: ((u - .5) * 4.6, (v - .5) * 2.8, 2.05 + .75 * math.sin(math.pi * u) * math.sin(math.pi * v) + .07 * math.sin(u * 61 + v * 37)), 12, 8)
for i in range(14):
    x, y = r.uniform(-1.9, 1.9), r.uniform(-1.1, 1.0)
    z = 2.1 + .75 * math.sin(math.pi * (x / 4.6 + .5)) * math.sin(math.pi * (y / 2.8 + .5))
    D.tour(k, "Or", [(.22, 0), (.24, .03), (.22, .07)], 8, TR(x, y, z) @ Matrix.Rotation(r.uniform(-.7, .7), 4, "X") @ Matrix.Rotation(r.uniform(-.7, .7), 4, "Y"))
for i in range(4):
    D.tour(k, "Rouge", [(.001, -.26), (.26, .02), (.17, .16), (.001, .17)], 6, TR(-1.2 + .8 * i, -.6 + .3 * (i % 2), 2.85), bouchons=False)

q = refaire("vitrine")
k = q.k
D.boite(k, "MarbreB", (0, 0, 1.6), (5.6, 3.6, 2.8), .1)
D.moulure(k, "MarbreB", [(.35, 0), (.35, .35), (.2, .5), (.12, .7), (0, .75)], D.cadre_rect(0, 0, 5.6, 3.6, 0), True)
D.moulure(k, "Cisele", D.corniche(.7, .4), D.cadre_rect(0, 0, 5.6, 3.6, 2.75), True)
for i, (d_, l_) in enumerate(((1.8, 4.4), (2.8, 2.4), (1.8, 4.4), (2.8, 2.4))):
    f = TR(0, 0, 1.7, 90 * i) @ Matrix.Translation((0, -d_, 0)) @ FX
    cadre_or(k, "Cisele", l_, 1.6, f, .18, .13)
    etoile_or(k, "Cisele", .62, f, .16)
D.boite(k, "Azur", (0, 0, 3.6), (5.2, 3.2, .4), .1)
D.boite(k, "Azur", (0, .2, 4.2), (3.4, 1.4, .9), .2)
epee(q, 0, 0, 4.4, 4.6, lame="NeonT")
for x in (-2.85, 2.85):
    for y in (-1.85, 1.85):
        D.tour(k, "Cisele", [(.2, 3.3), (.2, 3.6), (.1, 3.8), (.1, 10.8), (.2, 11), (.2, 11.3)], 8, TR(x, y), bouchons=False)
    D.boite(k, "Verre", (x, 0, 7.3), (.1, 3.6, 7.8), 0)
for y in (-1.85, 1.85):
    D.boite(k, "Verre", (0, y, 7.3), (5.6, .1, 7.8), 0)
D.boite(k, "Cisele", (0, 0, 11.35), (5.9, 3.9, .3), .05)
D.moulure(k, "Cisele", D.corniche(.6, .35), D.cadre_rect(0, 0, 5.6, 3.6, 11.2), True)
D.tour(k, "Cisele", [(1.6, 11.7), (1.5, 11.9), (.5, 12.2), (.3, 12.5), (.5, 12.8), (.001, 13.3)], 16, bouchons=False)


# --- lits -------------------------------------------------------------------------------------------------------
def literie(k, L, P, z, couv, cy=0.0, m=None, oreillers=2):
    """Matelas, couette aux plis retombants, revers et oreillers gonflés ; tête vers +Y."""
    D.boite(k, "Lin", (0, cy, z + .45), (L - .3, P - .2, .9), .22, m=m)
    y0, y1 = cy - P / 2 - .12, cy + P * .22

    def couette(u, v):
        a = 2 * u - 1
        bord = max(0, abs(a) - .78) / .22
        x = math.copysign(min(abs(a) / .78, 1) * (L / 2 + .02) + .16 * bord ** .5 + .07 * bord * math.sin(v * 23), a)
        pied = max(0, .12 - v) / .12
        zz = z + 1.02 + .16 * math.sin(math.pi * u) + .05 * math.sin(u * 9 + v * 11) + .04 * math.sin(v * 19 - u * 5)
        return (x, y0 + (y1 - y0) * max(0, (v - .12) / .88) - .16 * pied ** .5, zz - 1.05 * max(bord, pied) ** 1.4)
    D.grille(k, couv, couette, 22, 12, m)
    D.grille(k, "Cisele", lambda u, v: tuple(V3(couette(u, .80 + .06 * v)) + V3((0, 0, .05))), 22, 1, m)
    D.grille(k, "Lin", lambda u, v: tuple(V3(couette(u, .9 + .1 * v)) + V3((0, .1 * v, .08 + .1 * math.sin(math.pi * v)))), 22, 3, m)
    for i in range(oreillers):
        x = (i - (oreillers - 1) / 2) * L / oreillers
        for mat, e, dy, inc in (("Lin", 1.0, .36, .45), (couv, .72, .27, .8)):
            coussin(k, mat, L / oreillers * .92 * e, 1.9 * e, .8, (m or Matrix()) @ TR(x, cy + P * dy, z + 1.35) @ Matrix.Rotation(inc, 4, "X"))


def lampe(k, x, y, z, e=1.0, m=None):
    """Lampe de chevet : pied balustre, abat-jour plissé lumineux."""
    m = (m or Matrix()) @ TR(x, y, z)
    D.tour(k, "Cisele", [(a * e, b * e) for a, b in ((.45, 0), (.45, .08), (.16, .2), (.3, .5), (.26, .75), (.09, .95), (.08, 1.3))], 10, m, bouchons=False)
    D.tour(k, "NeonOr", [(.68 * e, 1.05 * e), (.38 * e, 1.95 * e)], 16, m, lambda a, t, z: 1 + .05 * math.cos(8 * a), bouchons=False)
    D.tour(k, "Cisele", [(.69 * e, 1.0 * e), (.72 * e, 1.05 * e), (.69 * e, 1.1 * e)], 12, m, bouchons=False)
    D.bille(k, "Cisele", (0, 0, 2.05 * e), .1 * e, 6, m)


for n_, couv in (("lit", "Azur"), ("lit_2", "Rouge")):
    q = refaire(n_) if couv == "Azur" else variante("lit", n_)
    k = q.k
    D.boite(k, "Bois", (0, 0, .95), (6.3, 8.6, .8), .1)
    for y in (-1, 1):
        D.moulure(k, "Cisele", [(0, 0), (.12, .06), (.12, .2), (0, .26)], [(-y * 4.3, y * 3.15, .85)[::1], (y * 4.3, y * 3.15, .85)], False, TR(0, 0, 0, 90)) if False else None
    for x in (-2.8, 2.8):
        pied_t(k, "Cisele", x, -4, .62, .3)
        D.tour(k, "Bois", [(.36, .6), (.4, 1.4), (.22, 1.8), (.4, 2.4), (.34, 2.9), (.16, 3.1)], 12, TR(x * 1.08, -4.25), bouchons=False)
        D.bille(k, "Cisele", (x * 1.08, -4.25, 3.3), .34, 10)
    D.grille(k, "Bois", lambda u, v: ((u - .5) * 5.8, -4.35, 1.2 + (1.0 + .5 * math.sin(math.pi * u)) * v), 10, 1)
    D.grille(k, "Bois", lambda u, v: ((.5 - u) * 5.8, -4.12, 1.2 + (1.0 + .5 * math.sin(math.pi * u)) * v), 10, 1)
    D.tube(k, "Cisele", [((u - .5) * 5.9, -4.24, 2.25 + .5 * math.sin(math.pi * u)) for u in (i / 10 for i in range(11))], .14, 6)
    literie(k, 6, 8.2, 1.3, couv)
    # tête haute à fronton chantourné et capiton
    haut_ = lambda u: 7.2 + 1.9 * math.sin(math.pi * u) ** 2
    D.grille(k, "Bois", lambda u, v: ((u - .5) * 9, 4.1, haut_(u) * v), 18, 1)
    D.grille(k, "Bois", lambda u, v: ((.5 - u) * 9, 4.7, haut_(1 - u) * v), 18, 1)
    D.tube(k, "Cisele", [((u - .5) * 9.1, 4.35, haut_(u) + .05) for u in (i / 18 for i in range(19))], .26, 7)
    D.grille(k, couv, lambda u, v: ((u - .5) * 6.6, 4.05 - .42 * (abs(math.sin(math.pi * 6 * u)) * abs(math.sin(math.pi * 4 * v))) ** .45, 2.2 + 4.9 * v), 24, 16)
    cadre_or(k, "Cisele", 6.7, 5.0, TR(0, 4.05, 4.65) @ FX, .28, .3)
    palmette(k, "Cisele", 1.7, TR(0, 4.0, 7.35) @ FX, 7, .14)
    for s in (-1, 1):
        D.tour(k, "Bois", [(.45, 0), (.5, .3), (.34, .6), (.34, 6.4), (.5, 6.8), (.4, 7.2)], 12, TR(s * 4.5, 4.3), bouchons=False)
        D.tour(k, "Cisele", [(.3, 7.1), (.5, 7.5), (.42, 8.0), (.001, 8.6)], 12, TR(s * 4.5, 4.3), D.godrons(6, .1), bouchons=False)
        x = s * 4.7                                              # chevet à tiroirs
        D.boite(k, "Bois", (x, 3.0, 1.35), (1.9, 1.8, 2.0), .08)
        D.boite(k, "MarbreB", (x, 3.0, 2.42), (2.15, 2.05, .18), .05)
        for z in (.95, 1.75):
            cadre_or(k, "Cisele", 1.5, .62, TR(x, 2.1, z) @ FX, .09, .07)
            D.bille(k, "Cisele", (x, 2.02, z), .11, 6)
        lampe(k, x, 3.0, 2.5, .95)
    D.boite(k, "Bois", (0, -5.75, .95), (4.6, 1.9, 1.2), .1)          # banquette-malle au pied
    capiton(k, couv, 4.6, 1.9, 1.5, .55, 4, 1, TR(0, -5.75), nu=16)
    for x in (-1.5, 1.5):
        D.boite(k, "Cisele", (x, -6.72, .95), (.35, .08, 1.1), .02)
    if not q.k.lumieres:
        k.lumiere((0, 1, 8), portee=34, intensite=1.5)
varier("lit", ["lit_2"])

# --- bains -------------------------------------------------------------------------------------------------------
q = refaire("bassin")
k = q.k
D.boite(k, "Mosaique", (0, 0, .15), (53, 33, .3), 0)
D.boite(k, "Eau", (0, 0, 1.35), (52, 32, .2), 0)
D.moulure(k, "MarbreB", [(2.9, 0), (2.9, .8), (2.7, 1.0), (1.4, 1.05), (1.3, 1.2), (1.3, 1.6), (1.6, 1.8), (1.6, 2.05), (1.3, 2.2), (-2.0, 2.2), (-2.3, 2.0), (-2.3, 0)], D.cadre_rect(0, 0, 56.6, 36.6, 0), True)
D.moulure(k, "Cisele", [(.25, 0), (.2, .1), (-.2, .1), (-.25, 0)], D.cadre_rect(0, 0, 56, 36, 2.18), True)
for cx, cy, L_, d_ in ((0, -18.3 - 1.3, 52, 0), (0, 19.6, 52, 180), (-29.6, 0, 32, -90), (29.6, 0, 32, 90)):
    n = int(L_ / 6)
    for i in range(n):
        rosace(k, "Cisele", .32, TR(cx, cy, 1.4, d_) @ Matrix.Translation(((i - (n - 1) / 2) * 6, 0, 0)) @ FX, .14, 6, 10)
for y in (-15.7, 15.7):
    q.b("NeonT", 0, y, .6, 50, .25, .25)
D.tour(k, "MarbreB", [(4, .2), (4, 2.2), (3.6, 2.6), (3.1, 2.8), (1.6, 3.5), (1.0, 4.6), (1.3, 5.4), (.9, 6), (1.1, 6.6), (2.4, 7.4), (3.6, 8.2), (3.9, 8.7), (3.6, 8.75), (2, 8.0), (.3, 7.8)], 40, module=lambda a, t, z: 1 + (.06 * abs(math.sin(8 * a)) if 6.5 < z < 8.4 else 0), bouchons=False)
D.tour(k, "Eau", [(3.5, 8.45), (.1, 8.5)], 24, bouchons=False)
D.tour(k, "Cisele", [(.7, 7.8), (.9, 8.8), (.5, 9.4), (.9, 10.2), (1.0, 10.9), (.5, 11.7), (.001, 12.6)], 20, module=D.godrons(8, .1), bouchons=False)
nappes(k, 3.95, 8.7, 5.2, 1.45, 24, .06)
for i in range(8):
    c, s = math.cos(TAU * i / 8), math.sin(TAU * i / 8)
    D.jet(k, "Eau", (.2 * c, .2 * s, 12.2), (3 * c, 3 * s, 8.6), 1.8, .055, 4, 7)
    D.jet(k, "Eau", (25 * (1 if c > 0 else -1), 14 * s, 1.5), (8 * (1 if c > 0 else -1), 8 * s, 1.5), 4.4, .07, 4, 10)

q = refaire("cascade")
k, r = q.k, random.Random("cascade2")
D.boite(k, "MarbreB", (0, 1, 20), (20, 2, 40), 0)
D.boite(k, "Mosaique", (0, -.05, 19), (14.6, .2, 36), 0)
for s in (-1, 1):
    m = TR(s * 8.7, -.4)
    D.tour(k, "MarbreB", [(1.3, 0), (1.3, 1.2), (1.0, 1.8), (.9, 2.4)], 24, m, bouchons=False)
    D.tour(k, "MarbreB", [(.92, 2.4), (.8, 35)], 32, m, D.cannelures(12, .1), bouchons=False)
    D.tour(k, "Cisele", [(.8, 35), (1.1, 35.4), (.9, 36), (1.3, 37.4), (1.5, 38), (.8, 38.2)], 24, m, bouchons=False)
D.moulure(k, "MarbreB", D.corniche(2, 1.6), [(-10, 0, 38), (-10, -1.4, 38), (10, -1.4, 38), (10, 0, 38)])
D.boite(k, "Cisele", (0, -.9, 36.4), (15, 2.4, 1), .2)
for i in range(3):
    visage(k, "Cisele", TR(-4.6 + 4.6 * i, -1.9, 36.3), 1.0, barbe=True, nu=16, nv=14)
for i in range(46):                                                   # rideau de filets inégaux
    x = -7 + 14 * (i + .5) / 46
    y = -1.0 - r.uniform(0, .9)
    D.tube(k, "Eau", [(x, y, 36), (x + r.uniform(-.1, .1), y - .3, 24), (x + r.uniform(-.2, .2), y - .5, 12), (x + r.uniform(-.3, .3), y - .7, 1.5)], lambda t, e=r.uniform(.05, .16): e * (1 + .5 * t), 4, bouts=False)
D.moulure(k, "MarbreB", [(.3, 0), (.3, .3), (0, .6), (0, 1.1), (.3, 1.4), (.2, 1.65), (-1, 1.65), (-1, .2)], [(-9.7, 0, 0), (-9.7, -7.7, 0), (9.7, -7.7, 0), (9.7, 0, 0)])
D.boite(k, "Mosaique", (0, -3.8, .15), (18.6, 7, .3), 0)
D.boite(k, "Eau", (0, -3.8, 1.3), (18.4, 6.8, .2), 0)
q.b("NeonT", 0, -.9, 35.7, 14, .3, .3)

q = refaire("transat")
k = q.k
D.grille(k, "Lin", lambda u, v: ((u - .5) * 3, -2.6 + 6.6 * v, 1.55 + 2.2 * max(0, v - .58) ** 1.2 * 2 + .16 * abs(math.sin(math.pi * 8 * v)) ** .5 + .1 * math.sin(math.pi * u)), 6, 32)
for s in (-1, 1):
    D.tube(k, "Bois", [(s * 1.6, y, z) for y, z in ((-2.9, 1.5), (-2.6, 1.3), (1.2, 1.3), (2.6, 2.3), (4.1, 3.7), (4.4, 3.9))], .2, 8)
    for y in (-2.2, 1.4, 3.2):
        pied_t(k, "Bois", s * 1.55, y, 1.25 if y < 2 else 2.6, .2, n=8)
D.tour(k, "Azur", [(.4, -1.3), (.46, -1.2), (.46, 1.2), (.4, 1.3)], 12, TR(0, 3.7, 3.9, 90) @ FX)
D.tour(k, "Cisele", [(.9, 0), (.9, .1), (.3, .3), (.2, .9), (.35, 1.2), (.2, 1.6), (1.0, 1.85)], 16, TR(3.2, 1.4), bouchons=False)
D.tour(k, "MarbreB", [(1.1, 1.82), (1.2, 1.9), (1.15, 2.0), (.01, 2.01)], 20, TR(3.2, 1.4), bouchons=False)
for i in range(3):
    D.tour(k, ("Azur", "Lin", "Azur")[i], [(.24, -.55), (.26, -.5), (.26, .5), (.24, .55)], 10, TR(3.2 + .5 * (i - 1) * (i != 2), 1.4, 2.26 + .42 * (i == 2), 10) @ FX)


# --- portail : ébrasements de marbre à panneaux, encadrement ciselé --------------------------------------------
k = bat.kits["portail"]
changer("portail", Marbre="MarbreB", Bleu="BleuM", Or="Cisele")
bm = k.groups["Cisele"][0]                                   # les grands aplats d'or des jambages deviennent du marbre
faces = [f for f in bm.faces if all(abs(abs(v.co.x) - 28.4) < .8 and v.co.z < 64.2 and abs(v.co.y) < 13.7 for v in f.verts)
         or all(62.8 < v.co.z < 64.6 and abs(v.co.x) < 28.2 and abs(v.co.y) < 13.7 for v in f.verts)]
bmesh.ops.delete(bm, geom=faces, context="FACES")
for s in (-1, 1):
    D.boite(k, "MarbreB", (s * 28.4, 0, 31.8), (1.2, 26.6, 63.6), 0)
    f = TR(s * 27.8, 0, 0, 90 * -s) @ FX                     # face tournée vers le passage
    for z, h_ in ((9, 13), (30, 25), (52, 15)):
        cadre_or(k, "Cisele", 21, h_, f @ Matrix.Translation((0, z, 0)), .7, .5)
        D.boite(k, "BleuM", (0, z, .04), (19.6, h_ - 1.4, .12), 0, m=f)
    blason(k, 1.25, f @ Matrix.Translation((0, 30, .1)), lame_="MarbreB")
    for z in (9, 52):
        etoile_or(k, "Cisele", 4.2, f @ Matrix.Translation((0, z, .1)), .7)
    for y in (-13.3, 13.3):
        D.tube(k, "Cisele", [(s * 27.9, y, .2), (s * 27.9, y, 63)], .55, 10)
D.boite(k, "MarbreB", (0, 0, 63.7), (56, 26.6, .8), 0)
for i in range(4):
    f = Matrix.Translation((-20.4 + 13.6 * i, 0, 63.3)) @ Matrix.Rotation(math.pi, 4, "X")
    cadre_or(k, "Cisele", 11.6, 23, f, .6, .5)
    rosace(k, "Cisele", 3.6, f, .9, 10, 30)
for y in (-13.3, 13.3):
    D.tube(k, "Cisele", [(-27.9, y, 63.1), (27.9, y, 63.1)], .55, 10)
for s in (-1, 1):                                            # pylônes : socle, chapiteau, étoiles
    for z, pr in ((-2, [(1.6, 0), (1.6, 2.4), (1.0, 3.2), (1.2, 4.2), (.4, 5), (0, 5.4)]), (96, D.corniche(5, 2.6))):
        D.moulure(k, "Nacre", pr, D.cadre_rect(s * 38, 0, 20, 26, z), True)
    for z in (30, 60):
        etoile_or(k, "Nacre", 4.4, TR(s * 38, -13.2, z) @ FX, 1.1)


# --- armures, monstres, trophées -----------------------------------------------------------------------------
q = refaire("armure")
k = q.k
D.tour(k, "MarbreB", [(2.2, 0), (2.2, .35), (1.95, .55), (1.85, .8), (1.95, .9), (.01, .92)], 14, bouchons=False)
D.tour(k, "Cisele", [(1.98, .42), (2.1, .48), (2.05, .62), (1.9, .66)], 14, bouchons=False)
for s in (-1, 1):
    m = TR(s * .62, 0, .9, s * -10)
    D.tour(k, "Acier", [(.3, 0), (.24, .5), (.36, 1.1), (.27, 1.55), (.34, 1.7), (.36, 2.3), (.44, 3.0)], 8, m, bouchons=False)
    D.tour(k, "Cisele", [(.3, 1.42), (.46, 1.58), (.3, 1.78)], 9, m @ TR(0, -.06), bouchons=False)
    D.grille(k, "Acier", lambda u, v: ((.32 - .16 * v) * math.cos(math.pi * u), .2 - 1.25 * v, .02 + .42 * (1 - v) ** .6 * math.sin(math.pi * u) + .1 * math.sin(math.pi * u)), 6, 5, m)   # soleret articulé
    for i in range(3):                      # spalière à trois lames
        D.tour(k, "Acier" if i else "Cisele", [(.62 - .04 * i, 0), (.6 - .04 * i, .2), (.4, .42), (.001, .5)], 10, TR(s * (1.3 + .12 * i), 0, 5.75 - .2 * i) @ Matrix.Rotation(s * .5, 4, "Y"), bouchons=False)
    D.tube(k, "Acier", [(s * 1.4, 0, 5.6), (s * 1.62, .05, 4.7), (s * 1.3, -.5, 4.1), (s * .38, -1.15, 4.0)], lambda t: .32 - .1 * t, 7)
    D.tour(k, "Cisele", [(.3, -.16), (.44, 0), (.3, .16)], 8, TR(s * 1.6, .02, 4.68), bouchons=False)
    D.bille(k, "Acier", (s * .3, -1.2, 4.0 + .12 * s), .3, 7)
    for i in range(3):                      # tassettes
        a = math.radians(-90 + s * (18 + 30 * i))
        petale(k, "Acier" if i % 2 else "Cisele", 1.15, .32, TR(.8 * math.cos(a), .62 * math.sin(a), 3.95, math.degrees(a) + 90) @ Matrix.Rotation(-.22, 4, "X") @ FX @ Matrix.Rotation(math.pi, 4, "Z"), .2, 3)


def plastron(u, v):
    a, w = TAU * u, .68 + .5 * math.sin(math.pi * .5 * min(1, v * 1.35)) - .55 * max(0, v - .74) / .26
    y = math.sin(a) * (.62 + .16 * math.sin(math.pi * v))
    return (w * math.cos(a), y - (.16 * math.exp(-(math.cos(a) / .16) ** 2) * math.sin(math.pi * v) if y < 0 else 0), 3.85 + 2.35 * v)


D.grille(k, "Acier", plastron, 16, 6)
D.tour(k, "Cisele", [(.72, 3.75), (.86, 3.85), (.86, 4.05), (.76, 4.15)], 10, Matrix.Diagonal((1, .9, 1, 1)), bouchons=False)
etoile_or(k, "Cisele", .46, TR(0, -.9, 5.2) @ FX, .14)
D.tour(k, "Acier", [(.36, 6.1), (.42, 6.35), (.5, 6.6), (.56, 7.1), (.5, 7.55), (.28, 7.9), (.001, 8.0)], 10, bouchons=False)
D.grille(k, "Acier", lambda u, v: ((.62 - .1 * v) * math.sin((u - .5) * 2.5), -.12 - (.6 + .16 * (1 - abs(2 * u - 1))) * math.cos((u - .5) * 2.0) * (1 - .15 * v), 6.42 + .78 * v), 8, 3)
D.tube(k, "Cisele", [(.5 * math.sin(a), -.16 - .56 * math.cos(a), 7.26) for a in (-1.1, -.5, 0, .5, 1.1)], .06, 4)
D.tube(k, "Azur", [(0, -.25, 7.95), (0, .2, 8.75), (0, .95, 8.9), (0, 1.55, 8.1), (0, 1.6, 6.9)], lambda t: .12 + .32 * math.sin(math.pi * t ** .8), 7)
D.grille(k, "Azur", lambda u, v: ((u - .5) * (2.1 + 1.5 * v), .72 + .75 * v ** .7 + .14 * v * math.sin(TAU * 3 * u), 6.05 - 5.0 * v), 12, 3)
D.grille(k, "Azur", lambda u, v: ((.5 - u) * (2.1 + 1.5 * v), .78 + .75 * v ** .7 + .14 * v * math.sin(TAU * 3 * (1 - u)), 6.05 - 5.0 * v), 12, 3)
D.tour(k, "Acier", [(.02, .95), (.2, 1.4), (.22, 3.55)], 4, TR(0, -1.2), bouchons=False)
D.tube(k, "Cisele", [(-.75, -1.2, 3.5), (0, -1.2, 3.62), (.75, -1.2, 3.5)], .09, 5)
D.tour(k, "Cisele", [(.1, 3.6), (.1, 4.3), (.2, 4.45), (.001, 4.65)], 7, TR(0, -1.2), bouchons=False)


def surface(k, mat, axe, rayon, nu=22, nv=20, m=None, detail=None):
    """Volume organique : sections elliptiques le long d'un axe. axe(v) -> point ; rayon(v) -> (largeur, hauteur) ; detail(angle, v) ajoute une saillie."""
    P = [V3(axe(j / nv)) for j in range(nv + 1)]

    reps, c = [], None                       # repère transporté sans torsion le long de l'axe
    for j in range(nv + 1):
        d = (P[min(j + 1, nv)] - P[max(j - 1, 0)]).normalized()
        c = V3((1, 0, 0)) if c is None else c
        c = (c - d * c.dot(d)).normalized()
        h = c.cross(d)
        reps.append((c.copy(), h if h.z > 0 or abs(h.z) < .3 and h.y < 0 or j else -h))

    def f(u, v):
        j = min(nv, round(v * nv))
        c, h = reps[j]
        a = TAU * u
        l_, h_ = rayon(v) if 0 < j < nv else (.01, .01)
        e = 1 + (detail(a, v) if detail else 0)
        return tuple(P[j] + c * l_ * e * math.cos(a) + h * h_ * e * math.sin(a))
    D.grille(k, mat, f, nu, nv, m)


def interp(*pts):
    """Fonction lissée passant par (v, valeurs...)."""
    def f(v):
        for (a, *x), (b, *y) in zip(pts, pts[1:]):
            if v <= b + 1e-9:
                t = (v - a) / (b - a)
                t = t * t * (3 - 2 * t) if len(x) == 2 else t
                return tuple(i + (j - i) * t for i, j in zip(x, y))
        return tuple(pts[-1][1:])
    return f


def crane2(k, e, m, mural=False, n=1.0):
    """Crâne de dragon sculpté, vers -Y, longueur ~ 10 e : arcades, fosses, naseaux, deux rangs de crocs, cornes annelées."""
    m = m @ Matrix.Scale(e, 4)
    g = lambda v, s: math.exp(-(v / s) ** 2)
    r_ = interp((0, .3, .3), (.12, 2.2, 1.9), (.34, 2.3, 1.75), (.5, 1.5, 1.2), (.78, 1.05, .8), (.92, 1.15, .85), (1, .3, .3))
    surface(k, "Os", lambda v: (0, 2.2 - 10 * v, .5 - 1.1 * v), r_, int(28 * n), int(24 * n), m,
            lambda a, v: .22 * g(v - .36, .09) * g(math.sin(a) - .72, .22) - .34 * g(v - .43, .055) * g(math.sin(a) - .35, .3) + .14 * g(v - .22, .1) * g(math.sin(a), .4)
            + .1 * g(math.cos(a), .16) * (math.sin(a) > 0) * abs(math.sin(v * 24)) - .3 * g(v - .93, .03) * g(math.sin(a) - .55, .22))
    surface(k, "Os", lambda v: (0, 1.2 - 8.4 * v, -2.6 - 1.0 * v), interp((0, .5, .5), (.15, 1.7, .7), (.6, 1.0, .42), (.92, .95, .4), (1, .2, .2)), int(16 * n), int(14 * n), m, lambda a, v: .06 * math.sin(v * 40))
    for s in (-1, 1):
        D.bille(k, "NeonFeu", (s * 1.45, -2.1, .85), .42, 10, m)
        for (px, py, pz), L, c, ep in (((1.2, 1.2, 1.3), 1.0, (1.9, 3.6, 1.6), .72), ((1.9, .9, .2), .62, (2.4, 2.6, .5), .5), ((1.7, .4, -1.4), .4, (1.6, 2.0, -.6), .36)):
            if mural:
                c = (c[0] * 1.5, c[1] * .12, abs(c[2]) * 2.0 + 1.2)
            pt = [V3((s * (px + c[0] * L * (t + .3 * math.sin(math.pi * t))), py + c[1] * L * 1.6 * t, pz + c[2] * L * (t ** 1.8) * 1.3)) for t in (i / 14 for i in range(15))]
            D.tube(k, "Os", [m @ p for p in pt], lambda t, ep=ep: e * ep * (1 - .93 * t) * (1.0 + .1 * (round(t * 14) % 2)), 9 if n == 1 else 5)
        for i in range(8) if n == 1 else (0, 2, 5, 6):
            y = -2.4 - .72 * i
            w = 1.25 - .07 * i
            l_ = (1.5 if i in (5, 6) else .95) * (1 if i % 2 else .8)
            D.tour(k, "Os", [(.2, .25), (.17, -.1), (.08, -l_ * .7), (.001, -l_)][::-1], 6, m @ Matrix.Translation((s * w, y, -1.05)) @ Matrix.Rotation(.12 * s, 4, "Y"), bouchons=False)
            D.tour(k, "Os", [(.17, -.3), (.14, 0), (.001, l_ * .8)], 6, m @ Matrix.Translation((s * (w - .22), y + .3, -2.75 - .06 * i)), bouchons=False)
    for i in range(5):
        D.tour(k, "Os", [(.32, -.2), (.18, .5), (.001, 1.2 - .12 * i)], 6, m @ Matrix.Translation((0, 1.2 - 1.05 * i, 2.1 - .3 * i)) @ Matrix.Rotation(-.5, 4, "X"), bouchons=False)


q = refaire("trophee_dragon")
k = q.k
f = TR(0, 0, 14) @ FX
ecu = [(-7, 1), (-6.4, 8), (-3.6, 9.4), (0, 11.4), (3.6, 9.4), (6.4, 8), (7, 1), (5.6, -5.4), (3, -9), (0, -11.6), (-3, -9), (-5.6, -5.4)][::-1]
q.fin = False
q.e("Bois", [(x, 0, 14 + z) for x, z in ecu], (0, -1.0, 0))
q.e("Bleu", [(x * .84, -.9, 14 + z * .84) for x, z in ecu], (0, -.4, 0))
D.moulure(k, "Cisele", [(.5, 0), (.5, .9), (.2, 1.4), (-.2, 1.5), (-.6, 1.3), (-.8, 1)], [(x, z, 0) for x, z in ecu][::-1], True, f)
palmette(k, "Cisele", 3.2, f @ Matrix.Translation((0, 11, 1.2)))
D.tour(k, "Cisele", [(3.6, 1.2), (3.8, 1.8), (3.0, 2.3), (2.6, 2.2)], 32, f, D.godrons(16, .05), bouchons=False)
crane2(k, 1.35, TR(0, -4.6, 13), True)

q = refaire("crane_geant")
k = q.k
D.tour(k, "MarbreB", [(14, 0), (14, .7), (13.4, 1.1), (13, 1.7), (12.2, 2.0), (12, 2.4), (12, 3.6), (12.6, 4), (13, 4.4), (12.8, 4.7), (.01, 4.75)], 56, bouchons=False)
for i in range(24):
    rosace(k, "Cisele", .55, TR(0, 0, 3, 15 * i) @ Matrix.Translation((0, -12, 0)) @ FX, .2, 6, 10)
for s in (-1, 1):
    D.tour(k, "Cisele", [(1.2, 4.7), (1.2, 5), (.5, 5.6), (.4, 9), (.7, 9.6), (.9, 10.4)], 16, TR(s * 3, 2), bouchons=False)
D.tour(k, "Cisele", [(1.2, 4.7), (1.2, 5), (.5, 5.6), (.6, 6.6)], 16, TR(0, -11), bouchons=False)
crane2(k, 3, TR(0, 4, 16))

# bête cornue : volumes musclés et mèches de fourrure
cage = {c: g for c, g in bat.kits["monstre_vitrine"].groups.items()}
q = refaire("monstre_vitrine")
k = q.k
D.boite(k, "MarbreB", (0, 0, 1), (18, 13, 2), .15)
D.moulure(k, "Cisele", D.corniche(.8, .5), D.cadre_rect(0, 0, 18, 13, 1.7), True)
cadre_or(k, "Cisele", 6, 1.2, TR(0, -6.5, .95) @ FX, .2, .15)
D.grille(k, "Pierre", lambda u, v: ((u - .5) * 16.4, (v - .5) * 11.4, 2.5 + .7 * abs(math.sin(u * 7 + v * 5) * math.sin(v * 9 - u * 4)) * min(1, 8 * u, 8 - 8 * u, 8 * v, 8 - 8 * v)), 20, 14)
poil = lambda a, v: .05 * math.sin(9 * a + 25 * v) + .035 * math.sin(17 * a - 40 * v)
surface(k, "Pelage", interp((0, 0, 5.6, 7.2), (.25, 0, 3.6, 8.6), (.55, 0, 0, 10.2), (.8, 0, -2.6, 11.4), (1, 0, -4.4, 11.6)),
        interp((0, .4, .4), (.15, 2.6, 2.7), (.45, 2.9, 3.0), (.7, 3.7, 3.3), (.9, 2.4, 2.3), (1, 1.4, 1.5)), 30, 26, None, poil)
surface(k, "Pelage", interp((0, 0, -3.4, 12.2), (.4, 0, -5.2, 12.5), (.75, 0, -6.4, 11.9), (1, 0, -7.0, 11.5)), interp((0, 1.4, 1.5), (.35, 1.9, 1.8), (.7, 1.3, 1.15), (1, .7, .6)), 22, 14, None,
        lambda a, v: .16 * math.exp(-((v - .42) / .12) ** 2) * math.exp(-((math.sin(a) - .7) / .3) ** 2) + poil(a, v) * .6)
D.tour(k, "Noir", [(.55, 0), (.5, .25), (.001, .4)], 12, TR(0, -6.9, 11.8) @ FX, bouchons=False)
D.grille(k, "Rouge", lambda u, v: ((u - .5) * 1.7, -5.4 - 1.5 * v, 10.55 - .25 * math.sin(math.pi * u)), 6, 3)
surface(k, "Pelage", interp((0, 0, -4.2, 10.9), (.5, 0, -5.6, 10.1), (1, 0, -6.9, 10.1)), interp((0, 1.3, .8), (.6, 1.05, .5), (1, .5, .3)), 14, 8)
for s in (-1, 1):
    D.bille(k, "NeonFeu", (s * .8, -6.3, 12.85), .3, 10)
    D.tube(k, "Os", [(s * x, y, z) for x, y, z in ((1.0, -4.6, 13.6), (2.6, -4.6, 14.4), (3.9, -5.0, 15.4), (4.2, -6.2, 16.6), (3.6, -7.2, 17.2))], lambda t: .62 * (1 - .92 * t), 10)
    surface(k, "Pelage", interp((0, s * 2.6, -2.2, 12), (.3, s * 4.4, -2.8, 9.4), (.6, s * 4.5, -3.4, 6.2), (.85, s * 3.9, -4.4, 3.8), (1, s * 3.8, -5.0, 3.0)),
            interp((0, 1.6, 1.6), (.25, 1.65, 1.6), (.5, 1.05, 1.1), (.75, 1.2, 1.2), (1, .9, .8)), 16, 18, None, poil)
    surface(k, "Pelage", interp((0, s * 1.8, 3.6, 8.4), (.35, s * 3.2, 4.0, 6.2), (.65, s * 2.9, 5.2, 4.4), (1, s * 2.7, 3.8, 3.0)), interp((0, 1.8, 1.9), (.35, 1.7, 1.7), (.65, .95, .95), (1, .9, .7)), 16, 14, None, poil)
    for i in range(4):
        for x, y in ((3.8, -5.4), (2.7, 3.2)):
            D.tube(k, "Os", [(s * x + .5 * (i - 1.5), y, 3.3), (s * x + .62 * (i - 1.5), y - .8, 3.2), (s * x + .66 * (i - 1.5), y - 1.4, 2.7)], lambda t: .2 * (1 - .9 * t), 6)
    for i in range(5):
        l_ = .9 if i == 1 else .5
        D.tour(k, "Os", [(.001, -l_), (.13, 0)], 5, Matrix.Translation((s * (.95 - .12 * i), -5.7 - .3 * i, 11.05)), bouchons=False)
        D.tour(k, "Os", [(.12, 0), (.001, .6 if i == 2 else .35)], 5, Matrix.Translation((s * (.85 - .12 * i), -5.8 - .26 * i, 10.5)), bouchons=False)
    petale(k, "Pelage", 1.7, .5, Matrix.Translation((s * 1.5, -4.0, 13.2)) @ Matrix.Rotation(s * .8, 4, "Y") @ FX, .3)
r = random.Random("meches")
for i in range(110):                                    # crinière et mèches
    v = r.uniform(0, 1)
    a = r.gauss(math.pi / 2, .75)
    y, z = -4 + 8 * v, 11.8 - 2.6 * v
    R = 2.9 - .6 * abs(2 * v - .7)
    p = V3((R * math.cos(a), y, z - 1 + R * math.sin(a) * .85))
    petale(k, "Pelage", r.uniform(1.1, 2.0), .24, Matrix.Translation(p) @ Matrix.Rotation(-math.pi / 2 + a, 4, "Y") @ Matrix.Rotation(-r.uniform(.9, 1.25), 4, "X") @ Matrix.Rotation(math.pi / 2, 4, "X") , .12, 2)
for i in range(6):
    D.tour(k, "Os", [(.42, -.4), (.24, .7), (.001, 1.9 - .15 * i)], 7, Matrix.Translation((0, -2.6 + 1.5 * i, 14.2 - .62 * i)) @ Matrix.Rotation(-.45, 4, "X"), bouchons=False)
D.tube(k, "Pelage", [(0, 5.2, 7.4), (1.2, 6.4, 6.0), (3.2, 5.9, 4.8), (5.2, 5.2, 5.6)], lambda t: .7 - .4 * t, 10)
for x in (-8.6, 8.6):
    for y in (-6, 6):
        D.tour(k, "Cisele", [(.5, 2.2), (.5, 2.8), (.25, 3.1), (.25, 19.4), (.5, 19.8), (.5, 20.4)], 10, TR(x, y), bouchons=False)
    D.boite(k, "Verre", (x, 0, 11.3), (.15, 11.6, 18), 0)
D.boite(k, "Verre", (0, 6, 11.3), (16.8, .15, 18), 0)
for x in (-5.6, 5.6):
    D.tour(k, "Cisele", [(.55, 2.2), (.5, 2.5), (.15, 2.8), (.15, 5.7), (.32, 6), (.3, 6.4), (.001, 6.7)], 12, TR(x, -6), bouchons=False)
D.tube(k, "Rouge", [(-5.6 + .8 * i, -6, 5.9 - 1.2 * math.sin(math.pi * i / 14)) for i in range(15)], .17, 7)
D.boite(k, "Cisele", (0, 0, 20.5), (17.6, 12.6, .4), .1)
D.moulure(k, "Cisele", D.corniche(1.0, .6), D.cadre_rect(0, 0, 17.6, 12.6, 20.2), True)
q.b("NeonOr", 0, 0, 20.05, 14, 1, .22)
q.b("NeonOr", 0, -5.4, 2.6, 14, .4, .2)


def plume(k, mat, p, d, nor, L, w, m):
    """Plume : lame arrondie à rachis saillant, de p dans la direction d, face vers nor (deux faces)."""
    d = d.normalized()
    c = d.cross(nor).normalized()
    n = c.cross(d)
    for s in (1, -1):
        D.grille(k, mat, lambda u, v: tuple(p + d * L * v + c * s * (2 * u - 1) * w * min(1, .5 + 2 * v) * (1 - v ** 5) ** .5 + n * (s * .05 + .1 * (1 - abs(2 * u - 1)) * (1 - v) + .5 * v * v)), 2, 3, m)


def griffon2(k, corps, aile, m, simple=False):
    """Griffon debout : corps musclé, tête d'aigle, ailes à trois rangs de plumes, serres."""
    n = .7 if simple else 1
    S_ = lambda ma, a, r_, nu, nv, d=None: surface(k, ma, a, r_, int(nu * n), int(nv * n), m, d)
    S_(corps, interp((0, 0, 5.6, 6.8), (.3, 0, 3.6, 6.7), (.6, 0, .6, 6.6), (1, 0, -1.8, 7.3)), interp((0, .4, .4), (.2, 1.9, 2.0), (.5, 1.75, 1.8), (.8, 1.9, 2.1), (1, 1.7, 2.0)), 22, 18)
    S_(aile, interp((0, 0, .4, 7.0), (.3, 0, -2.0, 7.7), (.55, 0, -3.4, 9.6), (.8, 0, -4.3, 12.0), (1, 0, -4.7, 13)), interp((0, 1.6, 1.8), (.3, 2.0, 2.2), (.55, 1.55, 1.6), (.8, 1.1, 1.2), (1, 1.0, 1.0)), 22, 18, lambda a, v: .05 * math.sin(8 * a + 30 * v))
    S_(aile, interp((0, 0, -3.2, 13.2), (.45, 0, -4.7, 13.7), (.8, 0, -6.0, 13.3), (1, 0, -6.6, 13.0)), interp((0, .3, .3), (.35, 1.3, 1.25), (.75, .95, .9), (1, .55, .5)), 20, 12, lambda a, v: .14 * math.exp(-((v - .7) / .13) ** 2) * math.exp(-((math.sin(a) - .6) / .3) ** 2))
    D.tube(k, "Cisele", [m @ V3(p) for p in ((0, -6.1, 13.25), (0, -7.2, 13.3), (0, -7.95, 12.7), (0, -8.05, 11.8))], lambda t: .68 * (1 - .92 * t ** 1.4), 10)
    D.tube(k, "Cisele", [m @ V3(p) for p in ((0, -6.1, 12.5), (0, -7.0, 12.3), (0, -7.5, 12.1))], lambda t: .36 * (1 - .8 * t), 8)
    for s in (-1, 1):
        D.bille(k, "NeonOr", (s * .82, -5.75, 13.75), .22, 8, m)
        petale(k, aile, 1.9, .34, m @ Matrix.Translation((s * .85, -4.2, 14.3)) @ Matrix.Rotation(s * .3, 4, "Y") @ Matrix.Rotation(-.4, 4, "X") @ FX, .25)
        S_(aile, interp((0, s * 1.3, -2.2, 7.6), (.4, s * 1.7, -2.9, 5.2), (.7, s * 1.65, -3.6, 3.0), (1, s * 1.65, -3.2, .6)), interp((0, 1.1, 1.3), (.35, .85, .9), (.6, .5, .5), (1, .36, .36)), 12, 12)
        S_(corps, interp((0, s * 1.2, 4.0, 7), (.35, s * 1.8, 4.6, 5.2), (.62, s * 1.8, 6.0, 3.4), (.85, s * 1.8, 5.2, 1.3), (1, s * 1.8, 4.5, .6)), interp((0, 1.4, 1.7), (.3, 1.25, 1.5), (.6, .6, .62), (.85, .42, .42), (1, .6, .5)), 12, 14)
        for i in range(3):
            for y0, x0 in ((-3.3, 1.65), (4.2, 1.8)):
                D.tube(k, "Cisele", [m @ V3((s * x0 + a_ * (i - 1), y0 - b_, c_)) for a_, b_, c_ in ((.25, 0, .5), (.45, .8, .55), (.6, 1.3, .1))], lambda t: .24 * (1 - .85 * t), 6)
        D.tube(k, aile, [m @ V3(p) for p in ((s * 1.6, -2.2, 9), (s * 2.7, -.8, 11.4), (s * 2.9, 1.6, 12.2), (s * 2.6, 4.4, 11.8))], lambda t: .55 - .3 * t, 8)
        bras_ = [V3((s * a_, b_, c_)) for a_, b_, c_ in ((1.6, -2.2, 9), (2.7, -.8, 11.4), (2.9, 1.6, 12.4), (2.6, 4.4, 12.4))]
        for rang, (nb_, L, dx) in enumerate(((11, 7.4, 0), (10, 4.8, .22), (9, 2.8, .4))):
            for i in range(nb_):
                t = i / (nb_ - 1)
                g_ = min(2, int(t * 3))
                p = bras_[g_].lerp(bras_[g_ + 1], t * 3 - g_) + V3((s * dx, 0, 0))
                a = math.radians(-62 + 74 * t)
                plume(k, aile, p, V3((s * .10, math.cos(a), math.sin(a))), V3((s, 0, .1)), L * (.62 + .38 * t), .5 if rang else .56, m)
    D.tube(k, corps, [m @ V3(p) for p in ((0, 5.4, 7.2), (0, 7.6, 7.4), (0, 9, 6.2), (.3, 9.6, 4.6))], lambda t: .42 - .2 * t, 8)
    for i in range(6):
        petale(k, aile, 1.9, .4, m @ Matrix.Translation((.3, 9.6, 4.8)) @ Matrix.Rotation(TAU * i / 6, 4, "Z") @ Matrix.Rotation(-.35, 4, "X") @ FX @ Matrix.Rotation(math.pi, 4, "Z"), .3, 3)
    capiton(k, "Azur", 2.6, 3.0, 8.3, .7, 2, 2, m @ TR(0, 1.2), nu=8)
    D.tube(k, "Cisele", [m @ V3((1.95 * math.cos(a), 1.2, 6.8 + 2.0 * math.sin(a))) for a in (TAU * i / 16 for i in range(17))], .13, 5)


q = refaire("griffon")
griffon2(q.k, "Pelage", "Plume", Matrix())

q = refaire("statue_griffon")
k = q.k
D.boite(k, "MarbreB", (0, 0, 1), (12, 18, 2), .2)
D.moulure(k, "MarbreB", [(.9, 0), (.9, .5), (.5, .8), (.6, 1.2), (.1, 1.7), (0, 1.8)], D.cadre_rect(0, 0, 10, 16, 2), True)
D.boite(k, "MarbreB", (0, 0, 5.5), (10, 16, 7), .15)
D.moulure(k, "MarbreB", D.corniche(1.4, .9), D.cadre_rect(0, 0, 10, 16, 8.2), True)
D.boite(k, "MarbreB", (0, 0, 9.5), (11.4, 17.4, .5), .1)
for i in range(4):
    f = TR(0, 0, 5.8, 90 * i) @ Matrix.Translation((0, -(8 if i % 2 == 0 else 5), 0)) @ FX
    w = 7.6 if i % 2 == 0 else 13.4
    D.boite(k, "BleuM", (0, 0, .03), (w - .4, 3.6, .1), 0, m=f)
    cadre_or(k, "Cisele", w, 4, f, .3, .25)
    blason(k, .28, f @ Matrix.Translation((0, 0, .08)), couronne=False, lame_="MarbreB")
griffon2(k, "Cisele", "Cisele", TR(0, 0, 9.8), True)

# --- éclairage des chambres : grappe de lanternes de cristal --------------------------------------------------------
q = Q("grappe_lanternes", "mobilier")
k = q.k
D.tour(k, "Cisele", [(.4, 73.4), (1.8, 74), (2.2, 74.6), (2.2, 75)], 16, bouchons=False)
for i, (x, y, z) in enumerate(((0, 0, 25), (2.2, .6, 29), (-1.6, 1.8, 33), (-.8, -2.1, 37))):
    q.fin = False
    q.t("Cisele", (x, y, z + 5), (x * .5, y * .5, 74), .09, n=4)
    q.fin = True
    lanterne(k, TR(x, y, z), 1.05)
k.lumiere((0, 0, 22), portee=60, intensite=2.4)
for k_ in (8, 9):
    for sg_ in (1, -1):
        for R_ in [x for x in salles if x.k == k_ and x.sg == sg_]:
            for i in range(max(1, int(R_.L // 40))):
                x_, y_ = pos(sg_, R_.s0 + 20 + 40 * i, 60)
                bat.poser("grappe_lanternes", x_, y_, zn(k_), 0)


# --- meubles restants -----------------------------------------------------------------------------------------
q = refaire("bureau")
k, r = q.k, random.Random("bureau2")
D.boite(k, "Bois", (0, 0, 3.3), (9, 4.4, .4), .12)
D.moulure(k, "Cisele", [(0, 0), (.12, .06), (.12, .2), (0, .26)], D.cadre_rect(0, 0, 9, 4.4, 3.16), True)
D.boite(k, "CuirV", (0, .1, 3.51), (6.4, 3.2, .06), 0)
for x in (-3.4, 3.4):
    D.boite(k, "Bois", (x, 0, 1.75), (1.9, 3.9, 2.8), .08)
    for y in (-1.7, 1.7):
        pied_t(k, "Cisele", x * 1.2, y, .38, .16, n=5)
    for y, d in ((-1.95, 0), (1.95, 180)):
        f = TR(x, y, 0, d) @ FX
        for z in (.95, 1.8, 2.65):
            cadre_or(k, "Cisele", 1.6, .7, f @ Matrix.Translation((0, z, 0)), .09, .07)
            D.bille(k, "Cisele", (0, z, .1), .1, 6, f)
siege(q, 0, 3.6, 0, "Azur", dos=6)
lampe(k, 3.7, -1.1, 3.5, .95)
livres(q, -4.2, -1.8, -1.4, 3.52, 1.5, r, 1.0, ("CuirB", "CuirR"))
for s in (-1, 1):                                       # grimoire ouvert
    D.grille(k, "Papier", lambda u, v: (.5 + s * 1.15 * (u if s > 0 else 1 - u), .1 + 1.5 * v, 3.56 + .2 * math.sin(math.pi * min(1, .12 + .88 * (u if s > 0 else 1 - u)))), 5, 1)
D.boite(k, "CuirR", (.5, .85, 3.55), (2.5, 1.7, .05), 0)
D.tour(k, "Cisele", [(.22, 0), (.28, .08), (.2, .3), (.1, .34)], 8, TR(2.4, -.9, 3.5), bouchons=False)
D.tube(k, "Papier", [(2.4, -.9, 3.7), (2.6, -.95, 4.3), (2.95, -1.0, 4.8)], lambda t: .03 + .1 * math.sin(math.pi * t), 4)

q = refaire("armoire")
k = q.k
D.boite(k, "Bois", (0, 1.6, 6.5), (8, .4, 13), 0)
for x in (-4, 0, 4):
    D.boite(k, "Bois", (x, 0, 6.7), (.45, 3.4, 12.4), .06)
D.boite(k, "Bois", (0, 0, .5), (8.5, 3.5, .9), .1)
D.moulure(k, "Bois", D.corniche(1.4, .8), [(-4.2, 1.8, 12.4), (-4.2, -1.7, 12.4), (4.2, -1.7, 12.4), (4.2, 1.8, 12.4)])
D.boite(k, "Bois", (0, 0, 13.1), (8.4, 3.5, .5), 0)
palmette(k, "Cisele", 1.8, TR(0, -2.2, 13.2) @ FX, 7)
D.boite(k, "Bois", (2, -1.75, 6.8), (3.7, .3, 11.4), .06)
f = TR(2, -1.9, 0) @ FX
for z, h_ in ((3.2, 3.6), (8.8, 6.6)):
    cadre_or(k, "Cisele", 3, h_, f @ Matrix.Translation((0, z, 0)), .22, .16)
    D.boite(k, "Azur", (0, z, .02), (2.7, h_ - .3, .06), 0, m=f)
etoile_or(k, "Cisele", 1.0, f @ Matrix.Translation((0, 8.8, .05)), .2)
rosace(k, "Cisele", .8, f @ Matrix.Translation((0, 3.2, .05)), .2, 8, 14)
D.tour(k, "Cisele", [(.2, 0), (.12, .15), (.24, .4), (.001, .55)], 8, f @ Matrix.Translation((-1.7, 6.2, 0)), bouchons=False)
D.tube(k, "Cisele", [(-3.8, 0, 11.4), (-.2, 0, 11.4)], .1, 6)
for i, ma in enumerate(("Cuir", "Azur", "Rouge")):              # manteaux aux plis verticaux
    m = TR(-3.1 + 1.1 * i, 0)
    D.grille(k, ma, lambda u, v: ((.2 + .28 * v) * math.cos(TAU * u) * (1 + .3 * math.sin(TAU * 5 * u) * v), (.5 + .65 * min(1, 5 * v)) * math.sin(TAU * u), 11.0 - (6.2 - .5 * i) * v), 20, 5, m)
    D.tube(k, "Cisele", [m @ V3(p) for p in ((0, 0, 10.9), (0, 0, 11.4), (0, .12, 11.6))], .05, 4)
D.boite(k, "Cuir", (-2.2, -.2, 1.7), (2.6, 1.8, 1.5), .3)
D.tube(k, "Cisele", [(-2.8, -1.1, 2.3), (-2.6, -1.1, 2.9), (-1.8, -1.1, 2.9), (-1.6, -1.1, 2.3)], .1, 5)

q = refaire("globe")
k = q.k
D.tour(k, "MarbreB", [(5.4, 0), (5.4, .5), (5.0, .8), (4.9, 1.2), (3.4, 1.7), (2.2, 2.0)], 40)
D.tour(k, "Cisele", [(2.3, 1.9), (2.4, 2.2), (1.2, 2.7), (.8, 3.3), (1.3, 3.8), (.7, 4.4), (.5, 5.2)], 20, module=D.godrons(8, .08), bouchons=False)
D.rang_feuilles(k, "Cisele", 6, 1.1, 2.4, 2.4, 1.3, 0, sortie=.4, lobes=3, nu=4, nv=6)
co = lambda a, b: math.sin(2 * a + 1.2 * math.sin(3 * b)) * math.cos(2.2 * b + .6 * math.sin(3 * a)) + .45 * math.sin(5 * a + 2 * b) + .25 * math.sin(9 * b - 4 * a)


def terre(u, v, seuil, r0):
    a, b = TAU * u, math.pi * (v - .5) * .998
    h = max(0, co(a, b) - seuil)
    R = r0 + min(.34, h * .9)
    return (R * math.cos(b) * math.cos(a), R * math.cos(b) * math.sin(a), 10.5 + R * math.sin(b))


D.grille(k, "Turquoise", lambda u, v: terre(u, v, 99, 5.0), 32, 18)
D.grille(k, "Or", lambda u, v: terre(u, v, .28, 4.86), 48, 30)            # continents en relief d'or, sous la mer ailleurs
for a_, b_, R in ((.41, 0, 6.6), (1.2, .8, 7.0), (1.5, 2.2, 7.3)):
    m = Matrix.Translation((0, 0, 10.5)) @ Matrix.Rotation(b_, 4, "Z") @ Matrix.Rotation(a_, 4, "X")
    D.moulure(k, "Cisele", [(.16, -.34), (.2, 0), (.16, .34), (-.16, .34), (-.16, -.34)], [(R * math.cos(TAU * i / 40), R * math.sin(TAU * i / 40), 0) for i in range(40)], True, m)
D.tube(k, "Cisele", [(0, 0, 5), (0, 0, 18.4)], .22, 8)
D.tour(k, "Cisele", [(.3, 17.6), (.6, 18), (.3, 18.4), (.001, 19.4)], 12)

# --- tapis ---------------------------------------------------------------------------------------------------------
for n_, fond in (("tapis_bleu", "Azur"), ("tapis_rouge", "Rouge")):
    q = refaire(n_)
    k = q.k
    D.boite(k, fond, (0, 0, .1), (24, 16, .16), .03)
    for x0, y0, e in ((11.6, 7.6, .35), (10.6, 6.6, .9), (9.2, 5.2, .2)):
        filet_sol(k, "Cisele" if e < .8 else "Lin", -x0, x0, -y0, y0, e, .24)
    for i in range(9):
        for y in (-6.15, 6.15):
            losange(k, "Cisele", -8.8 + 2.2 * i, y, .7, .3, .26)
    for i in range(5):
        for x in (-10.15, 10.15):
            losange(k, "Cisele", x, -4.6 + 2.3 * i, .3, .7, .26)
    m = Matrix.Translation((0, 0, .19))
    losange(k, "Lin", 0, 0, 7.6, 4.6, .2, .9)
    losange(k, "Cisele", 0, 0, 6.4, 3.8, .2, .95)
    etoile_or(k, "Cisele", 2.7, m, .05)
    laurier(k, "Cisele", 3.1, m @ Matrix.Diagonal((1, .85, .3, 1)), 7, .9)
    for sx in (-1, 1):
        for sy in (-1, 1):
            etoile_or(k, "Lin", 1.2, m @ TR(sx * 6.8, sy * 3.4), .05, 4)
    for s in (-1, 1):                                    # franges
        for i in range(20):
            D.boite(k, "Lin", (s * 12.35, -7.6 + .8 * i, .06), (.7, .3, .08), 0)

# --- aquariums : coraux et poissons sculptés ------------------------------------------------------------------------
def poisson(k, mat, m, e, sens):
    """Poisson aplati : corps fuselé, nageoires en éventail, œil."""
    m = m @ Matrix.Diagonal((sens * e, 1, e, 1))
    surface(k, mat, lambda v: (1.7 - 3.2 * v, 0, .06 * math.sin(6 * v)), interp((0, .05, .1), (.25, .22, .72), (.5, .24, .85), (.85, .1, .22), (1, .05, .2)), 10, 8, m)
    for y in (-.03, .03):
        for a, b, c in (((-1.3, .1), (-2.7, 1.0), (-2.1, 0)), ((-1.3, -.1), (-2.1, 0), (-2.7, -1.0)), ((.5, .7), (-.9, 1.35), (-.8, .5)), ((.3, -.7), (-.7, -1.2), (-.6, -.5))):
            bm = k.bm("Cisele" if mat != "Cisele" else "Rouge")
            bm.faces.new([bm.verts.new(m @ V3((u, y, v))) for u, v in ((a, b, c) if y < 0 else (a, c, b))])
    for y in (-1, 1):
        D.bille(k, "Noir", (1.05, .2 * y, .16), .1, 5, m)


def corail(k, r, x, y, z, h):
    g = r.randint(0, 2)
    if g == 0:
        for i in range(6):
            a = r.uniform(-.8, .8)
            D.tube(k, "Rouge", [(x, y, z), (x + a * h * .35, y + r.uniform(-.3, .3), z + h * .5), (x + a * h * .6 + r.uniform(-.4, .4), y, z + h * r.uniform(.75, 1))], lambda t: .26 * (1 - .75 * t), 5)
    elif g == 1:
        for i in range(5):
            D.tour(k, "Lin", [(.2, 0), (.34, h * .35), (.42, h * .5), (.3, h * .48)], 8, TR(x + r.uniform(-1.2, 1.2), y + r.uniform(-.4, .4), z), bouchons=False)
    else:
        for i in range(7):
            u = x + r.uniform(-1, 1)
            D.grille(k, "Feuille", lambda a, v: (u + (a - .5) * .4 * (1 - v ** 3) + .35 * math.sin(v * 7 + i), y + .1 * i - .3, z + h * 1.2 * v), 1, 7)


for n_, L, P, z0, h, faces, dy, nb_ in (("aquarium", 49, 9, 3.6, 20.8, (-1, 1), 0, 26), ("aquarium_mural", 31.6, 2.4, 4.6, 26.8, (-1,), -1.5, 20)):
    q = refaire(n_)
    k, r = q.k, random.Random(n_ + "2")
    if n_ == "aquarium":
        for z in (1.5, 26.5):
            D.boite(k, "MarbreB", (0, 0, z), (52, 12, 3), .15)
            D.moulure(k, "Cisele", D.corniche(1.0, .6), D.cadre_rect(0, 0, 52, 12, 2.6 if z < 5 else 27), True)
        for x in (-25.2, 25.2):
            for y in (-5.2, 5.2):
                D.tour(k, "Cisele", [(1, 3.4), (1, 4), (.55, 4.6), (.5, 13), (.8, 14), (.5, 15), (.55, 23.4), (1, 24), (1, 25)], 16, TR(x, y), bouchons=False)
        for s in (0, 180):
            for i in range(5):
                rosace(k, "Cisele", .8, TR(0, 0, 1.3, s) @ Matrix.Translation((-20 + 10 * i, -6, 0)) @ FX, .3, 8, 16)
    else:
        for z in (2.4, 33.4):
            D.boite(k, "MarbreB", (0, -1.6, z), (34, 3.2, 3), .12)
        cadre_ = [(1.6, 0), (1.6, .9), (1.1, 1.6), (.5, 1.2), (0, 1.0)]
        D.moulure(k, "Cisele", cadre_, [(-15.9, -13.6, 0), (15.9, -13.6, 0), (15.9, 13.6, 0), (-15.9, 13.6, 0)], True, TR(0, -2.6, 18) @ FX)
    q.b("Eau", 0, dy, z0, L, P, h)
    for f_ in faces:
        y = dy + f_ * (P / 2 + .22)
        D.grille(k, "Pierre", lambda u, v: ((u - .5) * L * -f_, y + f_ * .5 * (1 - v) , z0 + (1.0 + .7 * math.sin(u * 23) * math.sin(u * 9)) * v), 40, 2)
        for i in range(int(L / 3.6)):
            corail(k, r, -L / 2 + 2 + 3.6 * i, y, z0, r.uniform(2.6, 8))
    for i in range(nb_):
        f_ = faces[i % len(faces)]
        poisson(k, ("Or", "Rouge", "Lin", "Azur")[i % 4], TR(r.uniform(-L / 2 + 4, L / 2 - 4), dy + f_ * (P / 2 + .25), z0 + r.uniform(.28, .93) * h), r.uniform(.6, 1.35), r.choice((-1, 1)))

# feuilles de l'arbre brodé : pétales nervurés au lieu de galets
k = bat.kits["tapisserie"]
k.groups.pop("Papier")[0].free()
for i in range(12):
    s, z, l_ = (-1) ** i, 20 + 1.6 * i, 8.6 - .42 * i
    for j in range(3):
        for a in (-.7, .5):
            petale(k, "Papier", 2.6, .6, TR(s * l_ * (.5 + .25 * j), -1.05, z + 1.6 + 1.8 * j) @ FX @ Matrix.Rotation(a - s * .5, 4, "Z"), .12, 3)


# --- proue Ouest : rives de plancher lumineuses, aussi vivantes la nuit que celles de l'Est ---------------------------
q = Q("rives_proue_ouest", "enveloppe")
OP = Vector((*pos(-1, 780, 60), 0))
for i in range(13):
    h = 80 * i + 72
    sec = [V3(P3(-1, s_, d_, h)) - OP for s_, d_ in coupe_proue(-1, h)]
    c_ = sum(sec, Vector()) / 5
    li = [p.lerp(c_, .16) for p in sec]
    q.p("Nacre", [p + V3((0, 0, 1.6)) for p in li], 1.3, 6)
    q.p("NeonOr", li, .8, 4)
    for a, b in zip(li, li[1:]):
        for t in ((.25, .75) if (b - a).length > 50 else (.5,)):
            p = a.lerp(b, t)
            D.tour(q.k, "NeonOr", [(.001, -13), (2.6, -6), (.001, 0)], 6, Matrix.Translation(p), bouchons=False)
bat.poser("rives_proue_ouest", *OP)

# --- matières restées simples ----------------------------------------------------------------------------------------------
for n_ in ("restaurant_coque", "plateforme"):
    g = bat.kits[n_].groups
    print("MATIERES", n_, list(g))
    if "Bois" in g and "Parquet" not in g:
        changer(n_, Bois="Parquet")
for n_ in list(bat.kits):                                     # dorures unies : même or ciselé partout
    k_ = bat.kits[n_]
    if k_.fichier in ("enveloppe", "exterieur", "structure") and "Or" in k_.groups and "Cisele" not in k_.groups:
        changer(n_, Or="Cisele")


# --- grands reliefs muraux : vrais modelés ------------------------------------------------------------------------------
def plaque(k, mat, x0, x1, z0, crete, y0, rel, nu=28, nv=6, deg=1.0):
    """Relief d'un seul tenant : bas à z0, crête(x), saillie rel(x, t) vers -Y."""
    D.grille(k, mat, lambda u, v: (x0 + (x1 - x0) * u, -y0 - rel(x0 + (x1 - x0) * u, v), z0 + (crete(x0 + (x1 - x0) * u) - z0) * v), nu, nv)


q = refaire("fresque_cristal")
k, r = q.k, random.Random("mont")
cadre(q, 34, 8, 40, "Bleu")
D.tour(k, "Cisele", [(5, 0), (4.6, .5), (3.6, .35), (.001, .9)], 32, TR(8, -.6, 38) @ FX, bouchons=False)
for i in range(16):
    petale(k, "Cisele", 4.6 if i % 2 else 3, .75, TR(8, -.62, 38) @ FX @ Matrix.Rotation(TAU * i / 16, 4, "Z") @ Matrix.Translation((0, 5.4, 0)), .4, 3)
for x0, x1, xs, h, ma, y in ((-16.8, 4, -8, 20, "Pierre", .6), (-2, 16.8, 9, 14, "Pierre", 1.0), (-13, 12, -1, 15, "Sombre", 1.5)):
    cr = lambda x, x0=x0, x1=x1, xs=xs, h=h: 18 + h * max(0, 1 - abs(x - xs) / ((xs - x0) if x < xs else (x1 - xs))) ** 1.15 + .9 * math.sin(3.1 * x) * math.sin(1.7 * x)
    rl = lambda x, v: .25 + 1.3 * (1 - v) + .5 * abs(math.sin(1.5 * x + 3 * v)) * (1 - .5 * v)
    plaque(k, ma, x0, x1, 17, cr, y, rl, 20, 5)
    D.grille(k, "Papier", lambda u, v, cr=cr, xs=xs, y=y: (xs + (u - .5) * 7, y * -1 - .1 - rl(xs + (u - .5) * 7, .7 + .3 * v), max(17.2, cr(xs + (u - .5) * 7) - (2.6 + 1.2 * abs(math.sin(6 * u * math.pi))) * (1 - v))), 12, 3)      # neige
for x, h, inc in ((-6, 9, .5), (-4.4, 12, .28), (-2.2, 15, .08), (.4, 12, -.2), (2.4, 8.6, -.45), (-.8, 8, .1), (4.2, 6, -.7)):
    cristal(k, "Turquoise", h, 1.35, TR(x, -3.1, 20) @ FX @ Matrix.Rotation(inc, 4, "Z"), 1.1)
cristal(k, "NeonT", 10, .7, TR(-1.6, -3.9, 20) @ FX, .8)
for j, (z, a, y) in enumerate(((21.5, 1.6, 2.4), (17.4, 1.9, 3.0), (13.4, 2.0, 3.6))):       # houle à crêtes d'écume enroulées
    cr = lambda x, z=z, a=a, j=j: z + a * abs(math.sin(.42 * x + 1.3 * j)) ** .7 + .4 * math.sin(1.9 * x)
    plaque(k, "Azur", -17, 17, 8, cr, y - 1.6, lambda x, v, j=j: 1.1 + .35 * math.sin(9 * v + .8 * x + j) + .6 * v ** 3, 24, 5)
    D.tube(k, "Papier", [(x, -y - .35, cr(x) + .05) for x in (-17 + 34 * i / 28 for i in range(29))], .3, 4)
    for i in range(5):
        x = -14 + 6.6 * i + 1.6 * j
        if abs(x) < 15.6:
            D.spirale(k, "Papier", (x, -y - .7, cr(x) + .1), 1.25, 1.3, .24, None, 1 if i % 2 else -1, 0, 8)

q = refaire("fresque_dragon")
k, r = q.k, random.Random("drag")
cadre(q, 34, 8, 40, "Rouge")
plaque(k, "Or", -17, 17, 8, lambda x: 12 + 1.6 * math.sin(.4 * x) + .6 * math.sin(1.7 * x), .4, lambda x, v: 2.4 - 1.5 * v + .4 * abs(math.sin(1.9 * x + 4 * v)), 30, 5)
corps = lambda v: (-14 + 21 * v + 1.5 * math.sin(9 * v), -1.9, 17 + 6.5 * math.sin(7.6 * v + .4) + 15 * v)
surface(k, "Ecaille", corps, lambda v: (max(.15 + 2.5 * math.sin(math.pi * min(1, v * .92 + .04)) ** 1.2, 1.3 * (v > .7)) * .8, max(.15 + 2.5 * math.sin(math.pi * min(1, v * .92 + .04)) ** 1.2, 1.3 * (v > .7))), 10, 26)
for i in range(16):                                    # crête dorsale
    v = .06 + .055 * i
    p, d = V3(corps(v)), (V3(corps(v + .02)) - V3(corps(v - .02))).normalized()
    n = V3((-d.z, 0, d.x))
    h = .15 + 2.5 * math.sin(math.pi * (v * .92 + .04)) ** 1.2
    D.tour(k, "Cisele", [(.38, -.3), (.2, .8), (.001, 1.7)], 5, vers(p + n * h * .92, p + n * (h + 2)), bouchons=False)
p = V3(corps(1))
crane2(k, .68, Matrix.Translation(p + V3((.5, -.6, .3))) @ Matrix.Rotation(math.radians(68), 4, "Z") @ Matrix.Rotation(.2, 4, "X"), True, .55)
for s, bx, bz, y in ((1, 2.6, 25.5, .9), (-1, -2.4, 24.5, 1.3)):              # ailes : doigts et membranes tendues
    base, doigts = V3((bx, -y, bz)), []
    for i in range(5):
        a = math.radians(62 + 25 * i) if s < 0 else math.radians(20 + 16 * i)
        L = (17, 17.5, 16, 13.5, 10)[i] * (1 if s < 0 else .62)
        e = V3((max(-16.4, min(16.4, bx + L * math.cos(a))), -y - .7, min(47.4, bz + L * math.sin(a))))
        doigts.append(e)
        D.tube(k, "Cisele", [base, base.lerp(e, .5) + V3((0, -.5, .9)), e], lambda t: .42 - .3 * t, 6)
    for e0, e1 in zip(doigts, doigts[1:]):
        D.grille(k, "CuirR", lambda u, v: tuple(base.lerp(e0.lerp(e1, u), v * (1 - .22 * math.sin(math.pi * u))) + V3((0, .5 * math.sin(math.pi * u) * v, 0))), 5, 5)
# le héros : cape, armure, lame levée, sur un rocher
mh = TR(9.4, -2.5, 12.6, 58) @ Matrix.Scale(.42, 4)
q.m = mh
q.fin = False
figure(q, "glaive", "Papier", "Cisele")
q.fin = True
q.tr()
for x, z, t in ((-12, 43, 2.6), (13.4, 44, 1.8), (-14, 33, 1.2), (14.6, 34, 1.3)):
    etoile_or(k, "Cisele", t, TR(x, -.6, z) @ FX, .4)

q = refaire("fresque_cite")
k, r = q.k, random.Random("cite")
cadre(q, 34, 8, 40, "Azur")
D.tour(k, "Papier", [(4.8, 0), (4.5, .7), (3, 1.2), (.001, 1.4)], 32, TR(-9, -.6, 39.5) @ FX, lambda a, t, z: 1 + .02 * math.sin(7 * a), bouchons=False)
D.moulure(k, "Cisele", [(.25, 0), (.2, .4), (-.2, .4), (-.25, 0)], [(6 * math.cos(TAU * i / 36), 6 * math.sin(TAU * i / 36), 0) for i in range(36)], True, TR(-9, -.6, 39.5) @ FX)
for i in range(16):
    etoile_or(k, "Cisele", r.uniform(.5, 1.2), TR(r.uniform(-1, 15.5), -.6, r.uniform(33, 46.4)) @ FX, .2, 4)
for x, h, w in ((-14.6, 8, 1.6), (-11.8, 13, 1.5), (-8.8, 9, 1.8), (-6.2, 6, 1.4), (9.8, 8, 1.6), (12.4, 14, 1.6), (15.2, 9, 1.5)):   # tours de la cité
    m = TR(x, -.7, 16)
    D.tour(k, "MarbreB", [(w * 1.1, 0), (w, .8), (w * .92, h * .8), (w * 1.2, h * .88), (w * 1.2, h)], 14, m, bouchons=False)
    D.tour(k, "Cisele", [(w * 1.4, h - .1), (w * .8, h + 1.8), (.25, h + 4), (.001, h + 5)], 14, m, bouchons=False)
    for j in range(int(h / 3)):
        D.boite(k, "NeonOr", tuple(m @ V3(((-.35, .3)[j % 2] * w, -w * .93, 2 + 2.6 * j))), (.4, .3, 1), 0)
for pts, ma in (([(1, 15), (7, 15), (9.6, 27), (6.2, 46), (3.2, 30)], 1), ([(-5, 15), (0, 15), (1.2, 28), (-3, 38.5), (-6.8, 26)], 0)):    # les deux lames de la tour
    c = (sum(x for x, _ in pts) / 5, sum(z for _, z in pts) / 5)
    bm = k.bm("Turquoise")
    for a, b in zip(pts, pts[1:] + pts[:1]):
        bm.faces.new([bm.verts.new(p) for p in ((a[0], -1.2, a[1]), (b[0], -1.2, b[1]), (c[0], -3.2, c[1]))])
        D.tube(k, "MarbreB", [(a[0], -1.2, a[1]), (b[0], -1.2, b[1])], .42, 6)
        D.tube(k, "MarbreB", [(a[0], -1.2, a[1]), (c[0], -3.2, c[1])], .26, 5)
    for t in (.3, .55, .8):
        li = [V3((c[0] + (x - c[0]) * t, -3.2 + 2 * t, c[1] + (z - c[1]) * t)) for x, z in pts]
        D.tube(k, "NeonOr" if t < .7 else "MarbreB", li + li[:1], .1, 4)
D.tube(k, "Cisele", [(1.6 + 3.4 * math.cos(u), -2.2, 41 + 3.4 * math.sin(u)) for u in (TAU * i / 28 for i in range(29))], .34, 8)
plaque(k, "Pierre", -16.8, 16.8, 13, lambda x: 16.6 + .5 * math.sin(1.3 * x), .4, lambda x, v: 2.6 - .8 * v + .5 * abs(math.sin(1.7 * x + 3 * v)), 34, 5)
for j, (z, y) in enumerate(((13.6, 2.6), (11, 3.0))):
    cr = lambda x, z=z, j=j: z + .5 * math.sin(.9 * x + 2 * j)
    plaque(k, "Azur", -17, 17, 8, cr, y - 1.4, lambda x, v: 1.2 + .25 * math.sin(8 * v + x), 34, 4)
    D.tube(k, "Papier", [(x, -y - .1, cr(x)) for x in (-17 + 34 * i / 34 for i in range(35))], .2, 4)

# --- loggias : balustres, consoles, vraies feuilles --------------------------------------------------------------------------
q = refaire("loggia")
k, r = q.k, random.Random("loggia2")
D.boite(k, "Nacre", (0, -8, -2), (40, 16, 4), .2)
D.moulure(k, "Nacre", [(0, 0), (.5, .2), (.9, 1.0), (.6, 1.4), (1.0, 1.9), (0, 2.2)], [(-20, 0, -2.4), (-20, -16, -2.4), (20, -16, -2.4), (20, 0, -2.4)])
D.boite(k, "Nacre", (0, -15.4, .4), (40, 1.4, .8), 0)
D.moulure(k, "Nacre", [(-.8, 0), (.7, 0), (.9, .4), (.6, .8), (-.6, .8), (-.8, 0)], [(-20, -15.4, 3.9), (20, -15.4, 3.9)])
for i in range(13):
    D.tour(k, "Nacre", [(.5, .8), (.28, 1.3), (.55, 2.1), (.25, 3.2), (.5, 3.9)], 6, TR(-18 + 3 * i, -15.4), bouchons=False)
D.boite(k, "Nacre", (0, -3.2, 1.2), (36, 4.4, 2.4), .2)
for i in range(9):
    D.feuilles(k, "Feuille" if i % 2 else "Feuille2", (-16 + 4 * i, -3.6, 3.6 + r.random()), 2.6, 13, 2.0, r, .8)
for x in (-20, 20):
    q.e("Nacre", [(x - .8, 0, -4), (x - .8, -14, -4), (x - .8, -8, -8), (x - .8, 0, -18)], (1.6, 0, 0))


def verifier_normales():
    """Chaque coque fermée doit avoir un volume positif, sinon elle serait invisible de dehors dans Studio."""
    for nom, k in bat.kits.items():
        for cle, (bm, _) in k.groups.items():
            vus, mal, total = set(), 0, 0
            for f0 in bm.faces:
                if f0 in vus:
                    continue
                pile, vol, ouvert = [f0], 0.0, False
                vus.add(f0)
                while pile:
                    f = pile.pop()
                    v = [w.co - f0.verts[0].co for w in f.verts]
                    for i in range(1, len(v) - 1):
                        vol += v[0].dot(v[i].cross(v[i + 1]))
                    for e in f.edges:
                        if len(e.link_faces) < 2:
                            ouvert = True
                        for g in e.link_faces:
                            if g not in vus:
                                vus.add(g)
                                pile.append(g)
                total += 1
                if not ouvert and vol < -1e-3:
                    mal += 1
            if mal:
                print(f"NORMALES {nom}/{cle} : {mal} coques retournées sur {total}")


def dans(sg, k, s, d, dz=6.0):
    x, y = pos(sg, s, d)
    return (x, y, zn(k) + dz)


SO = dict(ambiance=0.32, soleil=2.4)
EX = dict(ambiance=0.5, soleil=1.5)
VUES = {
    "exterieur_face": dict(camera=(0, -4000, 420), cible=(0, 100, 870), focale=38, **EX),
    "exterieur_aerien": dict(camera=(2750, -2750, 1450), cible=(0, 60, 870), focale=36, **EX),
    "exterieur_profil": dict(camera=(-3900, 100, 500), cible=(0, 180, 860), focale=38, **EX),
    "exterieur_nuit": dict(camera=(1900, -3300, 150), cible=(0, 60, 880), focale=36, ambiance=0.34, soleil=0.0, lumieres=480, nuit=True),
    "nuit_pont": dict(camera=(14, -660, ILE_Z + 9), cible=(0, 0, 380), focale=17, ambiance=0.34, soleil=0.0, lumieres=480, nuit=True),
    "detail_pont": dict(camera=(17, -640, ILE_Z + 7), cible=(-22, -560, ILE_Z + 10), focale=22, **EX),
    "detail_facade": dict(camera=(20, -230, Z0 + 8), cible=(-40, -90, Z0 + 46), focale=20, **EX),
    "detail_atrium": dict(camera=(27, A - 612, Z0 + 6), cible=(-7, A - 556, Z0 + 13), focale=20, lumieres=70, **SO),
    "raccord": dict(camera=(-720, 60, 1060), cible=(-440, -20, 1095), focale=32, **EX),
    "exterieur_arriere": dict(camera=(2200, 3450, 1350), cible=(0, 200, 850), focale=36, **EX),
    "dos_haut": dict(camera=(500, 1400, 1000), cible=(0, 600, 900), focale=30, **EX),
    "dos_bas": dict(camera=(-560, 1350, 420), cible=(0, 600, 420), focale=26, **EX),
    "faille_pied": dict(camera=(210, -560, 60), cible=(-30, 0, 330), focale=22, **EX),
    "lame_pres": dict(camera=(900, -350, 420), cible=(330, 60, 480), focale=30, **EX),
    "facade_pres": dict(camera=(820, 760, 420), cible=(250, 170, 440), focale=40, **EX),
    "pont": dict(camera=(14, -640, ILE_Z + 7), cible=(0, 0, 420), focale=17, **EX),
    "exterieur_parvis": dict(camera=(40, -480, 24), cible=(0, -150, 190), focale=20, **EX),
    "atrium_entree": dict(camera=(0, A - 772, Z0 + 14), cible=(0, A - 420, Z0 + 95), focale=17, lumieres=70, **SO),
    "atrium_haut": dict(camera=(-30, A - 690, Z0 + 6), cible=(0, A - 480, 560), focale=16, lumieres=70, **SO),
    "atrium_plongee": dict(camera=(30, A - 285, zn(9) + 12), cible=(0, A - 640, 60), focale=18, lumieres=70, **SO),
    "palier": dict(camera=(0, A - 252, zn(5) + 7), cible=(0, A - 120, zn(5) + 24), focale=18, lumieres=40, **SO),
    "escalier": dict(camera=(-26, A - 128, zn(3) + 50), cible=(26, A - 92, zn(3) + 58), focale=15, lumieres=40, **SO),
    "flanc": dict(camera=(66, A - 190, zn(4) + 6), cible=(62, A - 130, zn(4) + 10), focale=18, lumieres=40, **SO),
    "galerie": dict(camera=dans(1, 5, 560, 122, 7), cible=dans(1, 5, 300, 112, 12), focale=20, lumieres=50, **SO),
    "plateforme": dict(camera=dans(1, 12, PS - 78, PD + 55, 9), cible=dans(1, 12, PS + 90, PD - 20, 14), focale=20, **EX),
    "restaurant": dict(camera=(-150, A + 20, zn(11) + 9), cible=(60, A + 60, zn(11) + 14), focale=18, lumieres=50, **SO),
    "couronne": dict(camera=dans(-1, 12, 560, 112, 10), cible=(40, A - 330, zn(12) + 70), focale=17, lumieres=60, **SO),
}
for R_ in salles:     # une vue par salle, à hauteur de joueur
    cle = f"n{R_.k:02d}{'e' if R_.sg > 0 else 'o'}_{[x for x in salles if x.k == R_.k and x.sg == R_.sg].index(R_) + 1}"
    VUES[cle] = dict(camera=dans(R_.sg, R_.k, R_.s1 - 8, 91, 9), cible=dans(R_.sg, R_.k, R_.s0 + R_.L * 0.42, 42, 12), focale=17, lumieres=36, **SO)
for cle_, k_, sg_, w_ in (("n08e_1", 8, 1, 40), ("n08o_1", 8, -1, 40), ("n09e_1", 9, 1, 80), ("n09o_1", 9, -1, 80)):
    VUES[cle_] = dict(camera=dans(sg_, k_, S0 + (w_ - 12 if w_ == 80 else 22), 95 if w_ == 80 else 78, 8), cible=dans(sg_, k_, S0 + w_ * (0.3 if w_ == 80 else 0.62), 30, 6), focale=15, lumieres=36, **SO)
for k in range(N):    # coupes : on retire le plafond
    VUES[f"plan_{k:02d}"] = dict(camera=(0, 190, zn(k) + 1000), cible=(0, 190, zn(k)), ortho=1560, coupe=1000 - 32, res=(1280, 900), ambiance=0.9, lumieres=0)


FINALES = ["exterieur_face", "exterieur_aerien", "exterieur_profil", "exterieur_nuit", "pont", "facade_pres", "atrium_entree", "atrium_haut",
           "restaurant", "n00o_2", "n05e_1", "n07e_1", "n12o_1", "nuit_pont", "plan_01", "plan_07"]


def ciel(nuit=False):
    """Dégradé et nuages légers pour les rendus : le verre a quelque chose à refléter."""
    m = bpy.data.worlds.get("ciel") or bpy.data.worlds.new("ciel")
    m.use_nodes = True
    nt = m.node_tree
    for mat in bpy.data.materials:                 # la nuit, les plafonds chauds dominent
        d = bat.materiaux.get(mat.name.split(".")[0])
        if d and d["roblox"] == "Neon":
            b, chaud = mat.node_tree.nodes["Principled BSDF"], mat.name.startswith("NeonOr")
            b.inputs["Emission Strength"].default_value = (5 if chaud else 1.9) if nuit else 1.6
            if chaud:
                b.inputs["Emission Color"].default_value = (1, 0.5, 0.16, 1) if nuit else b.inputs["Base Color"].default_value
    if len(nt.nodes) > 2:
        nt.nodes.remove(nt.nodes["Background"].inputs["Color"].links[0].from_node)
        for n in list(nt.nodes):
            if n.type in ("TEX_COORD", "SEPXYZ", "TEX_NOISE", "VALTORGB"):
                nt.nodes.remove(n)
    co, se, no, ra_, mi = (nt.nodes.new("ShaderNode" + n) for n in ("TexCoord", "SeparateXYZ", "TexNoise", "ValToRGB", "ValToRGB"))
    mx = nt.nodes.new("ShaderNodeMix")
    mx.data_type = "RGBA"
    nt.links.new(co.outputs["Generated"], se.inputs[0])
    nt.links.new(se.outputs["Z"], ra_.inputs[0])
    e = ra_.color_ramp.elements
    e[0].position, e[0].color = 0.0, (0.028, 0.055, 0.15, 1) if nuit else (0.62, 0.74, 0.88, 1)
    e[1].position, e[1].color = 0.6, (0.006, 0.014, 0.05, 1) if nuit else (0.12, 0.30, 0.66, 1)
    no.inputs["Scale"].default_value, no.inputs["Detail"].default_value = 3.2, 5
    nt.links.new(co.outputs["Generated"], no.inputs["Vector"])
    nt.links.new(no.outputs[0], mi.inputs[0])
    e = mi.color_ramp.elements
    e[0].position, e[0].color = 0.52, (0, 0, 0, 1)
    e[1].position, e[1].color = 0.72, (0.03, 0.03, 0.03, 1) if nuit else (0.8, 0.8, 0.8, 1)
    nt.links.new(mi.outputs[0], mx.inputs[0])
    nt.links.new(ra_.outputs[0], mx.inputs[6])
    mx.inputs[7].default_value = (0.95, 0.96, 0.98, 1)
    nt.links.new(mx.outputs[2], nt.nodes["Background"].inputs["Color"])
    for n in ("Verre", "VerreB", "VerreF"):
        for mat in bpy.data.materials:
            if mat.name == n or mat.name.startswith(n + "."):
                mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.06


def _transparences(*_):
    bpy.context.scene.cycles.transparent_max_bounces = 48        # au-delà de 8 vitres traversées, le moteur rend du noir


bpy.app.handlers.render_pre.append(_transparences)


def rendre(noms, essai=True, prefixe=""):
    for n in noms:
        o = dict(VUES[n])
        ciel(o.pop("nuit", False))
        w = o.pop("res", (1280, 720))
        if essai:
            w = (w[0] // 2, w[1] // 2) if "--petit" in sys.argv else (w[0] * 3 // 4, w[1] * 3 // 4)
        cam, cib = o.pop("camera"), o.pop("cible")
        bat.rendre(f"{'essai_' if essai else prefixe}{n}.png", cam, cib, res=w, samples=(8 if "--petit" in sys.argv else 12) if essai else 24, **o)


def redresser():
    """Coques ouvertes (moulures, feuilles, reliefs) : retourne celles dont l'extérieur regarde la matière."""
    from mathutils.bvhtree import BVHTree
    total = 0
    for nom, k in bat.kits.items():
        vs, fs = [], []
        for bm, _ in k.groups.values():
            bm.verts.ensure_lookup_table()
            bm.verts.index_update()
            b = len(vs)
            vs += [v.co.copy() for v in bm.verts]
            fs += [[b + v.index for v in f.verts] for f in bm.faces]
        if not fs:
            continue
        arbre = BVHTree.FromPolygons(vs, fs)
        for mat, (bm, _) in k.groups.items():
            vus = set()
            for f0 in list(bm.faces):
                if f0 in vus:
                    continue
                vus.add(f0)
                ile, pile, ouverte = [f0], [f0], False
                while pile:
                    for e in pile.pop().edges:
                        lf = e.link_faces
                        if len(lf) < 2:
                            ouverte = True
                        for g in lf:
                            if g not in vus:
                                vus.add(g)
                                ile.append(g)
                                pile.append(g)
                if not ouverte:                  # coque fermée : volume signé
                    if len(ile) > 3:
                        o_, vol = ile[0].verts[0].co, 0.0
                        for f in ile:
                            p = [v.co - o_ for v in f.verts]
                            vol += sum(p[0].dot(p[i].cross(p[i + 1])) for i in range(1, len(p) - 1))
                        if vol < -1e-5:
                            bmesh.ops.reverse_faces(bm, faces=ile)
                            total += 1
                    continue
                pas, score, n = max(1, len(ile) // 24), 0, 0
                for f in ile[::pas]:
                    f.normal_update()
                    if f.normal.length < 0.5:
                        continue
                    c, d = f.calc_center_median(), []
                    for s in (1, -1):
                        h = arbre.ray_cast(c + f.normal * 0.004 * s, f.normal * s, 60)
                        d.append(h[3] if h[0] is not None else 1e9)
                    n += 1
                    score += (d[1] < d[0]) - (d[0] < d[1])
                if n and score < -0.34 * n:
                    bmesh.ops.reverse_faces(bm, faces=ile)
                    total += 1
    print("REDRESSE", total, "coques ouvertes retournées")


def lisser():
    """Construit les meshes (lissage géré par bat.angle_lisse) après avoir listé d'un coup les pièces trop lourdes."""
    if bat._meshes is None:
        redresser()
        for a, k in bat.kits.items():
            for c, (bm, _) in k.groups.items():
                n = sum(len(f.verts) - 2 for f in bm.faces)
                if n > commun.TRI_MAX:
                    print("TROP", a, c, n)
        bat.construire()


def planche(noms, fichier, pas, haut=None, focale=40):
    """Gros plan de pièces de kit alignées sur un dallage, vues à hauteur de joueur."""
    if "+" in noms[0]:
        noms = noms[0].split("+")
    for a in list(bat.kits):
        if a not in noms:
            del bat.kits[a]
    q = Q("fond_planche", "decor")
    q.b("Dalle", 0, 0, -0.56, pas * len(noms) + 60, 160, 0.5)
    L = pas * len(noms)
    bat.placements[:] = [(n, pas * (i - (len(noms) - 1) / 2), 0, 0, 0, 1) for i, n in enumerate(noms)] + [("fond_planche", 0, 0, 0, 0, 1)]
    lisser()
    print("PIECES", {n: (bat.triangles[n], [m[0] for m in bat._meshes[n]]) for n in noms})
    ciel()
    h = haut or L * 0.16
    bat.rendre(fichier, (-L * 0.12, -L * 1.0, h * 1.5), (0, 0, h), focale=focale, res=(1200, 560), samples=10, ambiance=0.55, soleil=2.0)


# --- ascenseurs : script serveur livré avec le plan ----------------------------------------------------
ASCENSEURS = r'''--!strict
-- Ascenseurs de la Tour de la Guilde des Lames d'Azur. A placer dans ServerScriptService, puis activer.
-- Deux cabines mobiles (une par aile). Les joueurs sont portes par la cabine : aucune teleportation.
local TweenService = game:GetService("TweenService")

local VITESSE = 46 -- studs par seconde
local ATTENTE = 5 -- secondes porte ouverte
local ETAGES = {
@ETAGES@
}
local GAINES = {
@GAINES@
}
local Z_REPERE = @ZR@
local Y_REPERE = @YR@

local tour = workspace:WaitForChild("tour_guilde", 120)
if not tour then
	warn("Ascenseurs : modele tour_guilde absent de Workspace")
	return
end
local o = tour:FindFirstChild("repere_ascenseur_o", true) :: BasePart?
local x = tour:FindFirstChild("repere_ascenseur_x", true) :: BasePart?
if not (o and x) then
	warn("Ascenseurs : pose d'abord tous les secteurs de la tour (reperes introuvables)")
	return
end
local axeX = ((x :: BasePart).Position - (o :: BasePart).Position).Unit
local repere = CFrame.fromMatrix((o :: BasePart).Position, axeX, Vector3.yAxis)

-- Coordonnees Blender de la tour (x, y, z vers le haut) vers le monde.
local function monde(bx: number, by: number, bz: number): Vector3
	return repere * Vector3.new(bx, bz - Z_REPERE, -(by - Y_REPERE))
end

local ancien = tour:FindFirstChild("Ascenseurs")
if ancien then
	ancien:Destroy()
end
local dossier = Instance.new("Folder")
dossier.Name = "Ascenseurs"
dossier.Parent = tour

local BLANC, BLEU, OR = Color3.fromRGB(232, 236, 242), Color3.fromRGB(58, 118, 196), Color3.fromRGB(200, 160, 72)

local function piece(nom: string, taille: Vector3, cf: CFrame, couleur: Color3, matiere: Enum.Material, transparence: number, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material, p.Transparency = nom, taille, cf, couleur, matiere, transparence
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored = true
	p.Parent = parent
	return p
end

local function texte(part: BasePart, face: Enum.NormalId, contenu: string)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	t.TextScaled, t.Font, t.TextColor3, t.Text = true, Enum.Font.GothamBold, Color3.new(1, 1, 1), contenu
	t.Parent = g
	g.Parent = part
end

-- Portes palieres invisibles posees par l'assembleur : on les retrouve par leur position.
local murs: { BasePart } = {}
for _, d in tour:GetDescendants() do
	if d:IsA("BasePart") and d.Name == "Collision" and math.abs(d.Size.Y - 9) < 0.2 and math.abs(d.Size.X - 20) < 0.2 then
		table.insert(murs, d)
	end
end
local function murPres(p: Vector3): BasePart?
	for _, m in murs do
		if (m.Position - p).Magnitude < 2 then
			return m
		end
	end
	return nil
end

local function creer(gaine: { x: number, y: number, dx: number, dy: number, nom: string })
	local modele = Instance.new("Model")
	modele.Name = "Ascenseur " .. gaine.nom
	modele.Parent = dossier

	-- Repere de la gaine : X le long de l'aile, Z vers l'atrium, Y vers le haut.
	local base = monde(gaine.x, gaine.y, 0)
	local versAtrium = (monde(gaine.x + gaine.dx, gaine.y + gaine.dy, 0) - base).Unit
	local lateral = Vector3.yAxis:Cross(versAtrium).Unit
	local function cadre(z: number): CFrame
		return CFrame.fromMatrix(monde(gaine.x, gaine.y, z), lateral, Vector3.yAxis, versAtrium)
	end

	-- Cabine : origine = dessus du plancher.
	local cabine = Instance.new("Model")
	cabine.Name = "Cabine"
	local depart = cadre(ETAGES[1].z + 1.2)
	local plancher = piece("Plancher", Vector3.new(22, 1, 22), depart * CFrame.new(0, -0.5, 0), BLANC, Enum.Material.Marble, 0, cabine)
	local function ajout(nom: string, taille: Vector3, pos: Vector3, couleur: Color3, matiere: Enum.Material, transparence: number): Part
		local p = piece(nom, taille, depart * CFrame.new(pos), couleur, matiere, transparence, cabine)
		p.Massless = true
		return p
	end
	ajout("Tapis", Vector3.new(16, 0.1, 16), Vector3.new(0, 0.05, 0), BLEU, Enum.Material.Fabric, 0)
	ajout("Vitre", Vector3.new(0.4, 11, 22), Vector3.new(-10.8, 5.5, 0), BLEU, Enum.Material.Glass, 0.65)
	ajout("Vitre", Vector3.new(0.4, 11, 22), Vector3.new(10.8, 5.5, 0), BLEU, Enum.Material.Glass, 0.65)
	ajout("Vitre", Vector3.new(21.2, 11, 0.4), Vector3.new(0, 5.5, 10.8), BLEU, Enum.Material.Glass, 0.65)
	ajout("Plafond", Vector3.new(22, 0.6, 22), Vector3.new(0, 11.3, 0), BLANC, Enum.Material.SmoothPlastic, 0)
	local lampe = ajout("Lampe", Vector3.new(12, 0.2, 12), Vector3.new(0, 10.9, 0), Color3.fromRGB(214, 240, 255), Enum.Material.Neon, 0)
	local lumiere = Instance.new("PointLight")
	lumiere.Range, lumiere.Brightness, lumiere.Color = 24, 1, lampe.Color
	lumiere.Parent = lampe
	local grille = ajout("Grille", Vector3.new(21.2, 9, 0.3), Vector3.new(0, 4.5, -10.8), OR, Enum.Material.Metal, 0.55)
	local afficheur = ajout("Afficheur", Vector3.new(10, 1.6, 0.2), Vector3.new(0, 9.9, 10.4), Color3.fromRGB(16, 30, 60), Enum.Material.SmoothPlastic, 0)
	texte(afficheur, Enum.NormalId.Front, ETAGES[1].nom)

	local etage, enRoute = 1, false
	local file: { number } = {}
	local function demander(i: number)
		if (i == etage and not enRoute) or table.find(file, i) then
			return
		end
		table.insert(file, i)
	end

	for i, e in ETAGES do -- panneau de boutons, sur la paroi laterale
		local colonne, rang = (i - 1) % 2, math.floor((i - 1) / 2)
		local b = ajout("Bouton " .. e.nom, Vector3.new(0.3, 1, 3.6), Vector3.new(10.4, 2.2 + rang * 1.15, colonne * 4 - 2), OR, Enum.Material.Metal, 0)
		b.CanCollide = false
		texte(b, Enum.NormalId.Left, e.nom)
		local clic = Instance.new("ClickDetector")
		clic.MaxActivationDistance = 24
		clic.Parent = b
		clic.MouseClick:Connect(function()
			demander(i)
		end)
	end

	-- Assemblage physique : tout est soude au plancher, guide par deux contraintes rigides.
	for _, p in cabine:GetChildren() do
		if p:IsA("BasePart") and p ~= plancher then
			local s = Instance.new("WeldConstraint")
			s.Part0, s.Part1 = plancher, p
			s.Parent = p
			p.Anchored = false
		end
	end
	local attache = Instance.new("Attachment")
	attache.Parent = plancher
	local guide = Instance.new("AlignPosition")
	guide.Mode, guide.Attachment0 = Enum.PositionAlignmentMode.OneAttachment, attache
	guide.RigidityEnabled, guide.Position = true, plancher.Position
	guide.Parent = plancher
	local droit = Instance.new("AlignOrientation")
	droit.Mode, droit.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, attache
	droit.RigidityEnabled, droit.CFrame = true, plancher.CFrame
	droit.Parent = plancher
	cabine.PrimaryPart = plancher
	cabine.Parent = modele
	plancher.Anchored = false
	plancher:SetNetworkOwner(nil)

	-- Paliers : seuil, vantaux coulissants, borne d'appel.
	local paliers: { { mur: BasePart?, vantaux: { { part: Part, ferme: CFrame, ouvert: CFrame } } } } = {}
	for i, e in ETAGES do
		local c = cadre(e.z)
		if i > 1 then
			piece("Seuil", Vector3.new(20, 0.6, 1.9), c * CFrame.new(0, -0.3, -12.05), OR, Enum.Material.Metal, 0, modele)
		end
		local palier = { mur = murPres((c * CFrame.new(0, 4.5, -13.8)).Position), vantaux = {} }
		for _, sens in { -1, 1 } do
			local ferme = c * CFrame.new(sens * 5, 4.5, -13.8)
			local v = piece("Vantail", Vector3.new(10, 9, 0.4), ferme, BLEU, Enum.Material.Glass, 0.45, modele)
			table.insert(palier.vantaux, { part = v, ferme = ferme, ouvert = ferme * CFrame.new(sens * 9.4, 0, 0) })
		end
		local borne = piece("Borne d'appel", Vector3.new(1, 4, 1), c * CFrame.new(12, 2, -17), OR, Enum.Material.Metal, 0, modele)
		local appel = Instance.new("ProximityPrompt")
		appel.ObjectText, appel.ActionText = "Ascenseur " .. gaine.nom, "Appeler"
		appel.MaxActivationDistance, appel.RequiresLineOfSight = 12, false
		appel.Parent = borne
		appel.Triggered:Connect(function()
			demander(i)
		end)
		paliers[i] = palier
	end

	local function porte(i: number, ouverte: boolean)
		local p = paliers[i]
		for _, v in p.vantaux do
			v.part.CanCollide = not ouverte
			TweenService:Create(v.part, TweenInfo.new(0.7), { CFrame = if ouverte then v.ouvert else v.ferme }):Play()
		end
		if p.mur then
			p.mur.CanCollide = not ouverte
		end
		grille.CanCollide = not ouverte
		grille.Transparency = if ouverte then 1 else 0.55
		task.wait(0.8)
	end

	local function ecrire(t: string)
		local gui = afficheur:FindFirstChildOfClass("SurfaceGui")
		local label = gui and gui:FindFirstChildOfClass("TextLabel")
		if label then
			label.Text = t
		end
	end

	task.spawn(function()
		porte(1, true)
		while modele.Parent do
			local suivant = table.remove(file, 1)
			if not suivant then
				task.wait(0.2)
				continue
			end
			if suivant ~= etage then
				enRoute = true
				porte(etage, false)
				ecrire("vers " .. ETAGES[suivant].nom)
				local but = (cadre(ETAGES[suivant].z + 1.2) * CFrame.new(0, -0.5, 0)).Position
				local duree = math.max(2.5, (but - guide.Position).Magnitude / VITESSE + 1)
				local trajet = TweenService:Create(guide, TweenInfo.new(duree, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Position = but })
				trajet:Play()
				trajet.Completed:Wait()
				etage = suivant
				ecrire(ETAGES[etage].nom)
				porte(etage, true)
				enRoute = false
			end
			task.wait(ATTENTE)
		end
	end)
end

for _, g in GAINES do
	creer(g)
end
'''
NOMS_ETAGES = ["Atrium", "Taverne", "Armes et forge", "Arène", "Alchimie", "Bibliothèque", "Conseil", "Bains", "Chambres", "Suites", "Trésor", "Maître de guilde", "Jardin et envol"]
gaines_ = []
for sg_, nom_ in ((1, "Est"), (-1, "Ouest")):
    (x0_, y0_), (x1_, y1_) = pos(sg_, ASC, W + 13), pos(sg_, ASC, W + 14)
    gaines_.append(f'\t{{ x = {x0_:.4f}, y = {y0_:.4f}, dx = {x1_ - x0_:.6f}, dy = {y1_ - y0_:.6f}, nom = "{nom_}" }},')
src_ = ASCENSEURS
for a, b in (("@ETAGES@", "\n".join(f'\t{{ z = {zn(k)}, nom = "{k} {n}" }},' for k, n in enumerate(NOMS_ETAGES))), ("@GAINES@", "\n".join(gaines_)),
             ("@ZR@", str(zn(1) - 3)), ("@YR@", str(A - 200))):
    src_ = src_.replace(a, b)
bat.script_studio("Ascenseurs", src_)


opt = commun.options()
if __name__ == "__main__" and "--piece" in sys.argv:     # --piece a,b,c pas
    i_ = sys.argv.index("--piece")
    planche(sys.argv[i_ + 1].split(","), "essai_pieces.png", float(sys.argv[i_ + 2]), *(float(v) for v in sys.argv[i_ + 3:]))
elif __name__ == "__main__":
    cols = bat.toutes_collisions()
    mp = {}
    for n_, *_ in bat.placements:
        mp[n_] = mp.get(n_, 0) + 1
    print("BUDGET kits", len(bat.kits), "poses", len(bat.placements), "meshparts", sum(len(bat.kits[a].groups) * b for a, b in mp.items()),
          "collisions", len(cols), "lumières", sum(len(bat.kits[a].lumieres) * b for a, b in mp.items()))
    if "--luau" in sys.argv:
        open("/tmp/claude-0/s/466780341681/scratchpad/tour_guilde/ascenseurs.luau", "w").write(src_)
    elif opt["rapide"]:
        redresser(); verifier_normales()
        lisser()
        if "--long2" in sys.argv:
            for a in ("arcade_40", "lustre", "bibliotheque", "balcon_40", "banc", "parterre", "lampadaire", "canape", "palmier", "cloison", "mur_porte_40", "niche", "vasque", "jardiniere", "coffre"):
                print("DET", a, [(m[0], sum(len(p.vertices) - 2 for p in m[1].polygons)) for m in bat._meshes[a]])
        print("TRIANGLES", sum(bat.triangles[a] * b for a, b in mp.items()), sorted(((bat.triangles[a] * b, a, b) for a, b in mp.items()), reverse=True)[:120 if "--long" in sys.argv else 12])
        bat.tester_marche(marge=70)
    elif opt["rendu"]:
        lisser()
        if opt["rendu"] == ["salles"]:
            opt["rendu"] = sorted(v for v in VUES if v[0] == "n" and v[1].isdigit())
        rendre(opt["rendu"], "--wip" not in sys.argv, "wip_")
    elif opt["final"] or "--export" in sys.argv:
        redresser()
        redresser(); verifier_normales()
        lisser()
        bat.exporter()
        bat.tester_marche(marge=70)
        if opt["final"]:
            rendre(FINALES, False)
