"""Socle du domaine val_daube_nature : formes, modèles, export, manifeste, rendus.

1 unité = 1 stud, Z vers le haut (GLB : Y vers le haut). Une forme = `Maille` (tableau de points + faces) que l'on
transforme, bruite ou allège librement avant de la verser dans une pièce d'un `Modele`.
"""
import json
import math
import os
import random
import sys
import zlib

import bpy  # avant bmesh : bpy est ici un module Python
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

ICI = os.path.dirname(os.path.abspath(__file__))
ART = os.path.dirname(os.path.dirname(ICI))
sys.path.insert(0, os.path.join(os.path.dirname(ICI), "batiments"))
import textures  # noqa: E402

SORTIE = os.path.join(ART, "export", "carte", "val_daube_nature")
APERCU = os.path.join(ART, "preview", "carte")
TEXTURES = os.environ.get("RF_TEXTURES", os.path.join(ART, "export", "batiments", "textures"))
TAU = math.tau
PIECE_MAX, PIECES_MAX = 10000, 8
DOUBLES = ("Foliage", "Herbe", "Fleur")  # pièces de feuilles : cartes déjà à deux faces

# Palette du domaine (R, V, B). Val d'Aube : blé, vert ombré, lanterne. Sylve : mousse, bleu-vert, luciole.
IVOIRE, IVOIRE_B = (214, 201, 172), (170, 155, 129)
METAL, OR_MAT = (138, 126, 108), (172, 138, 76)
TERRE, MOUSSE = (100, 80, 58), (104, 118, 66)
BOIS, BOIS_GRIS, BOIS_NOIR = (128, 92, 60), (140, 124, 102), (58, 50, 46)
PIERRE, PIERRE_B = (164, 154, 134), (128, 120, 106)
LUEUR, LUCIOLE = (255, 206, 128), (206, 236, 140)


def graine(nom):
    return random.Random(zlib.crc32(nom.encode()))


# ------------------------------------------------------------------ bruit vectorisé

def _h(i, j, k, s):
    n = (i * 374761393 + j * 668265263 + k * 2147483647 + s * 974634533) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 32767.5 - 1


def bruit(P, echelle=1.0, s=0, oct_=3):
    """Bruit lisse -1..1 aux points P (n, 3) ; `echelle` = taille des taches en studs."""
    P = np.asarray(P, float) / echelle
    tot, amp, norme = np.zeros(len(P)), 1.0, 0.0
    for o in range(oct_):
        q = P * 2 ** o + 31.7 * o
        i = np.floor(q).astype(np.int64)
        f = q - i
        f = f * f * (3 - 2 * f)
        v = 0
        for a in (0, 1):
            for b in (0, 1):
                for c in (0, 1):
                    w = (f[:, 0] if a else 1 - f[:, 0]) * (f[:, 1] if b else 1 - f[:, 1]) * (f[:, 2] if c else 1 - f[:, 2])
                    v = v + w * _h(i[:, 0] + a, i[:, 1] + b, i[:, 2] + c, s + o)
        tot += v * amp
        norme += amp
        amp *= 0.5
    return tot / norme * 1.6


def lisse(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def bosse(x, c, l):
    return np.exp(-((np.asarray(x, float) - c) / l) ** 2)


# ------------------------------------------------------------------ mailles

class Maille:
    boite = None  # (matrice, taille) si la maille est une boîte : sa collision exacte

    def __init__(self, V, F):
        self.V = np.asarray(V, float).reshape(-1, 3)
        self.F = [tuple(int(i) for i in f) for f in F]

    def copie(self):
        return Maille(self.V.copy(), list(self.F))

    def va(self, m):
        """Applique une matrice (4x4 ou 3x3)."""
        m = m.to_4x4()
        if self.boite:
            self.boite = (m @ self.boite[0], self.boite[1])
        a = np.array(m)
        self.V = self.V @ a[:3, :3].T + a[:3, 3]
        if m.determinant() < 0:
            self.F = [f[::-1] for f in self.F]
        return self

    def place(self, p=(0, 0, 0), rz=0.0, rx=0.0, ry=0.0, e=1.0):
        s = e if isinstance(e, (tuple, list)) else (e, e, e)
        return self.va(Matrix.Translation(p) @ Euler((rx, ry, rz)).to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1)))

    def triangles(self):
        return sum(len(f) - 2 for f in self.F)

    def normales(self):
        T = np.array([(f[0], f[i], f[i + 1]) for f in self.F for i in range(1, len(f) - 1)])
        a, b, c = self.V[T[:, 0]], self.V[T[:, 1]], self.V[T[:, 2]]
        n = np.cross(b - a, c - a)
        N = np.zeros_like(self.V)
        for i in range(3):
            np.add.at(N, T[:, i], n)
        return N / np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)

    def bruite(self, amp, echelle, s=0, oct_=3, selon_normale=True):
        d = bruit(self.V, echelle, s, oct_) * amp
        self.V = self.V + (self.normales() * d[:, None] if selon_normale else
                           np.stack([d, bruit(self.V, echelle, s + 7, oct_) * amp, bruit(self.V, echelle, s + 13, oct_) * amp], 1))
        return self

    def eclats(self, amp=0.5, echelle=5.0, s=0, seuil=0.35):
        """Creuse des éclats : là où un bruit dépasse le seuil, la surface rentre."""
        d = np.clip(bruit(self.V, echelle, s, 2) - seuil, 0, 1) * amp / (1 - seuil)
        self.V = self.V - self.normales() * d[:, None]
        return self

    def plus(self, *autres):
        for m in autres:
            n = len(self.V)
            self.V = np.concatenate([self.V, m.V])
            self.F += [tuple(i + n for i in f) for f in m.F]
        return self

    def bvh(self):
        return BVHTree.FromPolygons([Vector(p) for p in self.V], self.F)

    def alleger(self, cible):
        """Réduit à environ `cible` triangles (Decimate) : le détail reste où la forme change."""
        n = self.triangles()
        if n <= cible:
            return self
        def regle(o):
            o.modifiers.new("d", "DECIMATE").ratio = cible / n
        return self._modifie(regle)

    def refaire(self, maille, cible):
        """Refait la peau par voxels : plus aucun repli ni croisement (formes taillées puis bruitées), puis allège."""
        def regle(o):
            r = o.modifiers.new("r", "REMESH")
            r.mode, r.voxel_size = "VOXEL", maille
        return self._modifie(regle).alleger(cible)

    def _modifie(self, regle):
        me = bpy.data.meshes.new("tmp")
        me.from_pydata(self.V.tolist(), [], self.F)
        o = bpy.data.objects.new("tmp", me)
        bpy.context.scene.collection.objects.link(o)
        regle(o)
        e = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
        m2 = e.to_mesh()
        co = np.empty(len(m2.vertices) * 3)
        m2.vertices.foreach_get("co", co)
        F = [tuple(p.vertices) for p in m2.polygons]
        e.to_mesh_clear()
        bpy.data.objects.remove(o)
        bpy.data.meshes.remove(me)
        self.V, self.F = co.reshape(-1, 3), F
        return self

    def couper(self, z, dessous=True, axe=(0, 0, 1)):
        """Supprime ce qui est sous z (jamais vu)."""
        bm = bmesh.new()
        vs = [bm.verts.new(p) for p in self.V]
        for f in self.F:
            try:
                bm.faces.new([vs[i] for i in f])
            except ValueError:
                pass
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z), plane_no=axe,
                               clear_inner=dessous, clear_outer=not dessous)
        bm.verts.index_update()
        self.V = np.array([v.co for v in bm.verts]).reshape(-1, 3)
        self.F = [tuple(v.index for v in f.verts) for f in bm.faces]
        bm.free()
        return self


def grille_maille(P, ferme=False):
    """P (nv, nu, 3) -> maille ; ferme = la direction u boucle."""
    nv, nu = P.shape[:2]
    F = []
    for j in range(nv - 1):
        for i in range(nu if ferme else nu - 1):
            a, b = i, (i + 1) % nu
            F.append((j * nu + a, j * nu + b, (j + 1) * nu + b, (j + 1) * nu + a))
    return Maille(P.reshape(-1, 3), F)


def section(rx, ry, e=2.0, n=24, a0=0.0):
    """Superellipse (e = 2 ellipse, 4 rectangle arrondi), sens trigonométrique."""
    t = a0 + np.arange(n) * TAU / n
    c, s = np.cos(t), np.sin(t)
    k = (np.abs(c) ** e + np.abs(s) ** e) ** (-1 / e)
    return np.stack([rx * k * c, ry * k * s], 1), t


def interp(cles, n):
    """Interpolation douce (Catmull-Rom monotone simplifiée) de lignes [(z, a, b...)] en n lignes régulières."""
    K = np.array(cles, float)
    t = np.linspace(0, len(K) - 1, n)
    i = np.clip(t.astype(int), 0, len(K) - 2)
    f = (t - i)[:, None]
    p0, p1, p2, p3 = K[np.maximum(i - 1, 0)], K[i], K[i + 1], K[np.minimum(i + 2, len(K) - 1)]
    m1, m2 = np.where((p1 - p0) * (p2 - p1) > 0, (p2 - p0) / 2, 0), np.where((p2 - p1) * (p3 - p2) > 0, (p3 - p1) / 2, 0)
    return (2 * f**3 - 3 * f**2 + 1) * p1 + (f**3 - 2 * f**2 + f) * m1 + (-2 * f**3 + 3 * f**2) * p2 + (f**3 - f**2) * m2


def fourreau(cles, n=32, nz=24, e=2.6, relief=None, bouts=True):
    """Volume en sections le long de Z. cles : [(z, rx, ry, cx, cy)] ; relief(angle, t) = saillie en studs."""
    K = interp(cles, nz)
    P = np.empty((nz, n, 3))
    for j, (z, rx, ry, cx, cy) in enumerate(K):
        s, t = section(rx, ry, e, n)
        if relief is not None:
            r = np.linalg.norm(s, axis=1, keepdims=True)
            s = s * (1 + np.asarray(relief(t, j / (nz - 1))).reshape(-1, 1) / np.maximum(r, 0.01))
        P[j, :, 0], P[j, :, 1], P[j, :, 2] = s[:, 0] + cx, s[:, 1] + cy, z
    m = grille_maille(P, True)
    if bouts:
        m.F += [tuple(range(n))[::-1], tuple(range((nz - 1) * n, nz * n))]
    return m


def coque(P, ep, masque=None):
    """Plaque épaisse tirée d'une grille P (nv, nu, 3), normale vers l'extérieur ; masque (nv-1, nu-1) = cases enlevées (cassure)."""
    nv, nu = P.shape[:2]
    m = grille_maille(P)
    N = m.normales()
    F = [f for k, f in enumerate(m.F) if masque is None or not masque.reshape(-1)[k]]
    n = len(m.V)
    bord = {}
    for f in F:
        for a, b in zip(f, f[1:] + f[:1]):
            if (b, a) in bord:
                del bord[(b, a)]
            else:
                bord[(a, b)] = 1
    G = F + [tuple(i + n for i in f[::-1]) for f in F] + [(b, a, a + n, b + n) for a, b in bord]
    r = Maille(np.concatenate([m.V, m.V - N * ep]), G)
    return compacter(r)


def compacter(m):
    u = sorted({i for f in m.F for i in f})
    c = {a: b for b, a in enumerate(u)}
    m.V, m.F = m.V[u], [tuple(c[i] for i in f) for f in m.F]
    return m


def tube(pts, r, n=8, bouts=True, plat=1.0):
    """Tube le long de points ; r = nombre, liste ou fonction de t. plat < 1 écrase la section."""
    P = np.asarray(pts, float)
    N = len(P)
    rr = [r(i / (N - 1)) for i in range(N)] if callable(r) else ([r] * N if np.isscalar(r) else r)
    ref, G = None, np.empty((N, n, 3))
    for i in range(N):
        d = Vector(P[min(i + 1, N - 1)] - P[max(i - 1, 0)])
        d = d.normalized() if d.length > 1e-9 else Vector((0, 0, 1))
        ref = d.orthogonal() if ref is None else ref - d * ref.dot(d)
        ref.normalize()
        q = d.cross(ref)
        for j in range(n):
            a = TAU * j / n
            G[i, j] = P[i] + np.array(ref * math.cos(a) + q * math.sin(a) * plat) * rr[i]
    m = grille_maille(G, True)
    if bouts:
        m.F += [tuple(range(n))[::-1], tuple(range((N - 1) * n, N * n))]
    return m


def tour(profil, n=16, module=None):
    """Révolution de [(rayon, z)]."""
    P = np.empty((len(profil), n, 3))
    t = np.arange(n) * TAU / n
    for j, (r, z) in enumerate(profil):
        k = r * (module(t, z) if module else 1)
        P[j, :, 0], P[j, :, 1], P[j, :, 2] = k * np.cos(t), k * np.sin(t), z
    m = grille_maille(P, True)
    if profil[0][0] > 0.01:
        m.F.append(tuple(range(n))[::-1])
    if profil[-1][0] > 0.01:
        m.F.append(tuple(range((len(profil) - 1) * n, len(profil) * n)))
    return m


def boite(t, biseau=0.0):
    """Boîte centrée ; biseau > 0 : arêtes abattues (44 triangles au lieu de 12). Garde sa boîte de collision."""
    m = _boite(t, biseau)
    m.boite = (Matrix.Identity(4), tuple(t))
    return m


def autour(m):
    """(matrice, taille) de la boîte qui serre une maille quelconque : droite tournée autour de Z, ou selon l'axe long."""
    if m.boite:
        q = m.boite[0]
        e = [q.to_3x3().col[i].length for i in range(3)]
        r = q.to_3x3().normalized().to_4x4()
        return Matrix.Translation(q.translation) @ r, [a * b for a, b in zip(m.boite[1], e)]
    c = m.V.mean(0)
    essais = [np.array(Matrix.Rotation(math.radians(a), 3, "Z")) for a in range(0, 90, 6)]
    _, _, W = np.linalg.svd(m.V - c, full_matrices=False)
    if np.linalg.det(W) < 0:
        W[2] *= -1
    essais.append(W.T)
    mieux = None
    for R in essais:
        q = (m.V - c) @ R
        a, b = q.min(0), q.max(0)
        v = float(np.prod(b - a + 0.05))
        if mieux is None or v < mieux[0] * 0.98:
            mieux = (v, R, a, b)
    _, R, a, b = mieux
    M = Matrix(R.tolist()).to_4x4()
    M.translation = Vector(c + R @ ((a + b) / 2))
    return M, list(b - a)


def _boite(t, biseau=0.0):
    x, y, z = t[0] / 2, t[1] / 2, t[2] / 2
    if biseau <= 0:
        V = [(a, b, c) for c in (-z, z) for a, b in ((-x, -y), (x, -y), (x, y), (-x, y))]
        return Maille(V, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    b = min(biseau, x * 0.9, y * 0.9, z * 0.9)
    V, idx = [], {}
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                for ax in range(3):
                    p = [sx * (x - b), sy * (y - b), sz * (z - b)]
                    p[ax] = (sx * x, sy * y, sz * z)[ax]
                    idx[sx, sy, sz, ax] = len(V)
                    V.append(p)
    F = []

    def f(ids):
        a, bb, c = (Vector(V[i]) for i in ids[:3])
        ctr = sum((Vector(V[i]) for i in ids), Vector()) / len(ids)
        F.append(tuple(ids) if (bb - a).cross(c - a).dot(ctr) > 0 else tuple(ids[::-1]))
    s = (-1, 1)
    for a in range(3):
        u, v = (a + 1) % 3, (a + 2) % 3

        def k(sa, su, sv, ax, a=a, u=u, v=v):
            q = [0, 0, 0]
            q[a], q[u], q[v] = sa, su, sv
            return idx[q[0], q[1], q[2], ax]
        for sa in s:
            f([k(sa, -1, -1, a), k(sa, 1, -1, a), k(sa, 1, 1, a), k(sa, -1, 1, a)])
        for su in s:
            for sv in s:
                f([k(-1, su, sv, u), k(1, su, sv, u), k(1, su, sv, v), k(-1, su, sv, v)])
    for sx in s:
        for sy in s:
            for sz in s:
                f([idx[sx, sy, sz, 0], idx[sx, sy, sz, 1], idx[sx, sy, sz, 2]])
    return Maille(V, F)


def pave(rng, l, w, h, b=0.14, jeu=0.05):
    """Pierre taillée dont seules les arêtes du dessus sont abattues (20 triangles) : marches, dalles, corbeaux."""
    x, y, z = l / 2, w / 2, h / 2
    V = [(a, c, q) for q, r in ((-z, 0), (z - b, 0), (z, b)) for a, c in ((-x + r, -y + r), (x - r, -y + r), (x - r, y - r), (-x + r, y - r))]
    m = Maille(V, [(3, 2, 1, 0), (8, 9, 10, 11)] + [(i + k, (i + 1) % 4 + k, (i + 1) % 4 + k + 4, i + k + 4) for k in (0, 4) for i in range(4)])
    m.V += np.array([[rng.uniform(-jeu, jeu) for _ in range(3)] for _ in m.V])
    m.boite = (Matrix.Identity(4), (l, w, h))
    return m


def planche(rng, l, w, ep, biseau=0.0, jeu=0.06):
    """Planche selon X, un peu tordue."""
    m = boite((l, w, ep), biseau)
    a, b, c = (rng.uniform(-jeu, jeu) for _ in range(3))
    u = m.V[:, 0] / l * 2
    m.V[:, 1] += u * a * w + u * u * b * w * 0.5
    m.V[:, 2] += u * m.V[:, 1] * c * 0.6
    m.V[:, 1] *= 1 + 0.06 * np.sin(u * 2 + a * 40)
    return m


def poutre(a, b, w, h=None, biseau=0.12, tour_=0.0):
    """Pièce de bois équarrie entre deux points."""
    a, b = Vector(a), Vector(b)
    d = b - a
    m = boite((d.length, w, h or w), biseau)
    r = d.to_track_quat("X", "Z").to_matrix().to_4x4()
    return m.va(Matrix.Translation((a + b) / 2) @ r @ Matrix.Rotation(tour_, 4, "X"))


def rondin(rng, a, b, r0, r1=None, n=7, noeuds=4, bout=True):
    """Bois rond irrégulier."""
    a, b = np.array(a, float), np.array(b, float)
    r1 = r0 if r1 is None else r1
    L = np.linalg.norm(b - a)
    P = [a + (b - a) * t + np.array([rng.uniform(-1, 1) for _ in range(3)]) * L * 0.012 * (0 < i < noeuds - 1)
         for i, t in enumerate(np.linspace(0, 1, noeuds))]
    m = tube(P, [(r0 + (r1 - r0) * i / (noeuds - 1)) * rng.uniform(0.9, 1.1) for i in range(noeuds)], n, bout)
    return m


_ICO = {}


def roche(rng, r, aplat=0.7, sub=2, rude=0.35, facettes=6, cible=None):
    """Pierre anguleuse : icosphère tranchée par quelques plans, bruitée. Pas une boule."""
    if sub not in _ICO:
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
        bm.verts.index_update()
        _ICO[sub] = (np.array([v.co for v in bm.verts]), [tuple(v.index for v in f.verts) for f in bm.faces])
        bm.free()
    V, F = _ICO[sub]
    V = V.copy()
    for _ in range(facettes):
        d = np.array([rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.8)])
        d /= np.linalg.norm(d)
        k = V @ d
        lim = rng.uniform(0.5, 0.82)
        V -= d * np.clip(k - lim, 0, None)[:, None]
    m = Maille(V, F)
    m.bruite(rude * 0.25, 0.9, rng.randrange(999), 2)
    m.V *= np.array([r * rng.uniform(0.85, 1.15), r * rng.uniform(0.85, 1.15), r * aplat])
    return m.alleger(cible) if cible else m


def feuille(l, w, pli=0.25, courbe=0.3):
    """Feuille double face, pliée sur sa nervure, selon +X, dos vers le haut (8 triangles)."""
    V = [(0, 0, 0), (l * 0.45, w / 2, pli * w), (l * 0.45, -w / 2, pli * w), (l * 0.5, 0, 0), (l, 0, -courbe * l)]
    return deux_faces(V, [(0, 3, 1), (3, 4, 1), (0, 2, 3), (3, 2, 4)])


def deux_faces(V, F):
    """Carte à deux faces : l'envers a ses propres points, sinon Blender le retire comme un doublon."""
    n = len(V)
    return Maille(list(V) + list(V), F + [tuple(i + n for i in f[::-1]) for f in F])


def brin(l, w, courbe=0.35, n=2):
    """Brin d'herbe double face, dressé, qui retombe vers +X."""
    V, F = [], []
    for i in range(n):
        t = i / n
        V += [(courbe * l * t * t, -w / 2 * (1 - 0.35 * t), l * t * (1 - 0.15 * courbe * t)),
              (courbe * l * t * t, w / 2 * (1 - 0.35 * t), l * t * (1 - 0.15 * courbe * t))]
    V.append((courbe * l, 0, l * (1 - 0.2 * courbe)))
    for i in range(n - 1):
        F.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
    F.append((2 * n - 2, 2 * n - 1, 2 * n))
    return deux_faces(V, F)


# ------------------------------------------------------------------ faces étanches (Roblox ne dessine pas l'envers)

def ilots(n, T):
    """Numéro d'îlot de chaque face (faces reliées par un sommet)."""
    p = list(range(n))

    def r(i):
        while p[i] != i:
            p[i] = p[p[i]]
            i = p[i]
        return i
    for f in T:
        a = r(int(f[0]))
        for v in f[1:]:
            p[r(int(v))] = a
    return np.unique([r(int(f[0])) for f in T], return_inverse=True)[1]


def epurer(m, diag, garde):
    """Retire les plus petits îlots (diagonale < diag) pour les vues lointaines, sans descendre sous `garde` triangles."""
    il = ilots(len(m.V), m.F)
    par = {}
    for k, f in zip(il, m.F):
        par.setdefault(k, []).append(f)
    t = sorted((float(np.linalg.norm(np.ptp(m.V[sorted({i for f in fs for i in f})], axis=0))), k) for k, fs in par.items())
    reste = m.triangles()
    sauf = set()
    for d, k in t[:-1]:
        c = sum(len(f) - 2 for f in par[k])
        if d >= diag or reste - c < garde:
            break
        reste -= c
        sauf.add(k)
    return compacter(Maille(m.V, [f for k, f in zip(il, m.F) if k not in sauf])) if sauf else m


def trianguler(m, cartes=False):
    me = bpy.data.meshes.new("t")
    me.from_pydata(m.V.tolist(), [], m.F)
    me.validate()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.dissolve_degenerate(bm, dist=1e-4, edges=bm.edges)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    # même sens pour toutes les faces d'un îlot ; les cartes à deux faces ne sont pas touchées
    cles = {}
    for f in bm.faces:
        cles.setdefault(frozenset(v for v in f.verts), []).append(f)
    seules = [l[0] for l in cles.values() if len(l) == 1]
    if not cartes:
        bmesh.ops.recalc_face_normals(bm, faces=seules)
    bm.to_mesh(me)
    bm.free()
    me.validate()
    V = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", V)
    T = np.empty(len(me.polygons) * 3, dtype=np.int64)
    me.polygons.foreach_get("vertices", T)
    bpy.data.meshes.remove(me)
    V, T = V.reshape(-1, 3), T.reshape(-1, 3)
    aire = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1)
    return V, T[aire > 1e-6]


def _dirs(m):
    return [Vector((math.cos(a) * math.cos(h), math.sin(a) * math.cos(h), math.sin(h)))
         for h, k in ((-0.5, 6 * m), (0.05, 10 * m), (0.12, 8 * m), (0.5, 8 * m), (1.0, 5 * m)) for a in (np.arange(k) + h) * TAU / k] + [Vector((0.01, 0.02, 1)).normalized()]


def etancher(G, z0, diag, max_votes=60, strict=False):
    """Tourne chaque îlot vers le dehors et double les faces dont l'envers se voit.

    Îlot fermé : signe du volume. Îlot ouvert : des rayons partent des deux côtés de ses faces, le dehors est le côté d'où
    ils s'échappent ; s'ils s'échappent aussi de l'autre côté, la face reçoit son envers (nappes, rubans, tubes ouverts).
    strict : même les îlots fermés sont testés face par face (versions lointaines, où l'allègement retourne des faces).
    """
    dirs = _dirs(3 if strict else 1)
    opaques = [(V, T) for p, (V, T) in G.items() if not p.startswith(DOUBLES)]
    if not opaques:
        return G
    dec = np.cumsum([0] + [len(V) for V, _ in opaques])
    tout = BVHTree.FromPolygons(np.concatenate([V for V, _ in opaques]).tolist(),
                                np.concatenate([T + d for (_, T), d in zip(opaques, dec)]).tolist(), epsilon=0.0)

    def fuite(c, n, stop=False):
        """Nombre de rayons libres du côté n (ceux qui plongent dans le sol ne comptent pas)."""
        k = 0
        o = Vector(c) + n * 0.004
        for d in dirs:
            if d.dot(n) < 0.12 or (d.z < 0 and o.z < z0 + 2):
                continue
            if tout.ray_cast(o, d, diag * 2)[0] is None:
                k += 1
                if stop:
                    return 1
        return k
    for p, (V, T) in list(G.items()):
        if p.startswith(DOUBLES) or not len(T):
            continue
        il = ilots(len(V), T)
        A, B, C = V[T[:, 0]], V[T[:, 1]], V[T[:, 2]]
        nn = np.cross(B - A, C - A)
        aire = np.linalg.norm(nn, axis=1)
        nn = nn / np.maximum(aire, 1e-12)[:, None]
        ctr = (A + B + C) / 3
        vol = np.einsum("ij,ij->i", A, np.cross(B, C))
        E = np.sort(np.stack([T, np.roll(T, -1, 1)], 2).reshape(-1, 2), 1)
        _, inv, nb = np.unique(E, axis=0, return_inverse=True, return_counts=True)
        ouvert = (nb[inv.reshape(-1)] != 2).reshape(-1, 3).any(1)
        jumelles = np.unique(np.sort(T, 1), axis=0, return_inverse=True, return_counts=True)
        jum = jumelles[2][jumelles[1].reshape(-1)] > 1
        ordre = np.argsort(il, kind="stable")
        lim = np.flatnonzero(np.diff(il[ordre])) + 1
        plus = []
        for ids in np.split(ordre, lim):
            if jum[ids].any():
                continue
            if not ouvert[ids].any():
                c0 = V[T[ids[0], 0]]
                v = np.einsum("ij,ij->i", A[ids] - c0, np.cross(B[ids] - c0, C[ids] - c0)).sum()
                if v < 0:
                    T[ids] = T[ids][:, ::-1]
                if strict:
                    s = -1 if v < 0 else 1
                    plus += [(i, -s) for i in ids if any(q[2] > z0 - 0.5 and fuite(q, Vector(nn[i]) * -s, True)
                                                     for q in (ctr[i], *(ctr[i] * 0.3 + X[i] * 0.7 for X in (A, B, C))))]
                continue
            votes = ids if len(ids) <= max_votes else ids[np.argsort(-aire[ids])[np.linspace(0, len(ids) - 1, max_votes).astype(int)]]
            pour = contre = 0.0
            for i in votes:
                n = Vector(nn[i])
                pour += fuite(ctr[i], n) * aire[i] ** 0.5
                contre += fuite(ctr[i], -n) * aire[i] ** 0.5
            s = 1
            if contre > pour:
                T[ids] = T[ids][:, ::-1]
                s = -1
            if min(pour, contre) > 0 or len(ids) > max_votes:
                for i in ids:
                    if ctr[i, 2] > z0 - 0.5 and fuite(ctr[i], Vector(nn[i]) * -s, True):
                        plus.append((i, -s))
        if plus:
            i = np.array([a for a, _ in plus])
            n = nn[i] * np.array([b for _, b in plus])[:, None]
            Vn = (V[T[i]] + n[:, None, :] * 0.03).reshape(-1, 3)
            u, inv = np.unique(np.round(Vn, 4), axis=0, return_inverse=True)
            T2 = inv.reshape(-1, 3)[:, ::-1] + len(V)
            V, T = np.concatenate([V, u]), np.concatenate([T, T2])
        G[p] = (V, T)
    return G


# ------------------------------------------------------------------ modèle

class Modele:
    """mats : {piece: (rgb, matière Roblox, texture ou None)}. La variante Studio s'appelle RF_<texture>."""

    def __init__(self, nom, mats, lisse_=35):
        self.nom, self.mats, self.angle = nom, mats, lisse_
        self.rng = graine(nom)
        self.g = {}
        self.collisions, self.points, self.info = [], {}, {}
        self.strict = False  # teste aussi chaque face des volumes fermés (formes bruitées qui se replient)
        self.lointain = {}  # pièce -> maille simple qui la remplace dans la version _LOD2

    def met(self, piece, *mailles):
        assert piece in self.mats, piece
        for m in mailles:
            self.g.setdefault(piece, []).append(m)
        return mailles[0]

    def piece(self, nom):
        return Maille(np.zeros((0, 3)), []).plus(*self.g.get(nom, []))

    def col(self, c, t, rz=0.0, rx=0.0, ry=0.0):
        """Boîte de collision ; rotations en radians, ordre Rz Ry Rx."""
        self.colm(Matrix.Translation(c) @ Euler((rx, ry, rz)).to_matrix().to_4x4(), t)

    def colm(self, m, t):
        q = m.to_quaternion()
        self.collisions.append(dict(centre=[round(v, 2) for v in m.translation], taille=[round(v, 2) for v in t],
                                    quat_wxyz=[round(v, 4) for v in q]))

    def solide(self, piece, *mailles, serre=0.0):
        """Verse des mailles et leur boîte de collision exacte ; serre = retrait pour les formes rondes."""
        for m in mailles:
            self.met(piece, m)
            q, t = autour(m)
            self.colm(q, [max(0.2, v - serre) for v in t])
        return mailles[0]

    def zone(self, dedans, x0, y0, x1, y1, z, ep, pas=1.0):
        """Sol plat (dessus à z) de forme quelconque : rectangles qui couvrent dedans(x, y)."""
        nx, ny = round((x1 - x0) / pas), round((y1 - y0) / pas)
        g = np.array([[dedans(x0 + (i + 0.5) * pas, y0 + (j + 0.5) * pas) for j in range(ny)] for i in range(nx)], bool)
        while g.any():
            mieux = (0,)
            for i, j in np.argwhere(g):
                h = ny
                for k in range(i, nx):
                    if not g[k, j]:
                        break
                    n = 0
                    while n < h and j + n < ny and g[k, j + n]:
                        n += 1
                    h = n
                    if (k - i + 1) * h > mieux[0]:
                        mieux = ((k - i + 1) * h, i, j, k + 1, j + h)
            _, i, j, k, h = mieux
            g[i:k, j:h] = False
            if mieux[0] * pas * pas >= 1.5:
                self.col((x0 + (i + k) / 2 * pas, y0 + (j + h) / 2 * pas, z - ep / 2), ((k - i) * pas, (h - j) * pas, ep))

    def rampe(self, a, b, largeur, ep=1.0):
        """Rampe : la surface de marche passe par a et b."""
        a, b = Vector(a), Vector(b)
        d = b - a
        r = d.to_track_quat("Y", "Z").to_matrix().to_4x4()
        self.colm(Matrix.Translation((a + b) / 2) @ r @ Matrix.Translation((0, 0, -ep / 2)), (largeur, d.length, ep))

    def objets(self, facteur=1.0, epure=0.0):
        """Verse les pièces dans la scène : allégées, étanches vues du dehors (voir `etancher`)."""
        racine = bpy.data.objects.new(self.nom, None)
        bpy.context.scene.collection.objects.link(racine)
        diag = float(np.linalg.norm(np.subtract(*self.bornes()[::-1])))
        G = {}
        for piece in self.g:
            m = self.piece(piece)
            if not m.F:
                continue
            if epure and piece in self.lointain:
                G[piece] = trianguler(self.lointain[piece].copie())
                continue
            n = m.triangles()
            if epure:
                m = epurer(m, diag * epure, n * facteur * 0.6)
            if facteur < 1:
                m.alleger(max(12, n * facteur))
            G[piece] = trianguler(m, piece.startswith(DOUBLES))
        etancher(G, self.info.get("niveau_sol", 0.0), diag, strict=self.strict or facteur < 1)
        r = {}
        for piece, (V, T) in G.items():
            n = len(T)
            assert n <= PIECE_MAX, f"{self.nom}/{piece} : {n} triangles"
            me = bpy.data.meshes.new(piece)
            me.from_pydata(V.tolist(), [], T.tolist())
            me.shade_smooth()
            me.set_sharp_from_angle(angle=math.radians(self.angle))
            mat = bpy.data.materials.get(piece) or bpy.data.materials.new(piece)
            me.materials.append(mat)
            o = bpy.data.objects.new(piece, me)
            bpy.context.scene.collection.objects.link(o)
            o.parent = racine
            r[piece] = n
        assert 0 < len(r) <= PIECES_MAX, f"{self.nom} : {len(r)} pièces"
        return racine, r

    def bornes(self):
        V = np.concatenate([m.V for l in self.g.values() for m in l])
        return V.min(0), V.max(0)

    def poser_au_sol(self):
        """Met la base à z = 0 ; rend le décalage appliqué (à noter comme niveau_sol s'il y a une partie enterrée)."""
        dz = -self.bornes()[0][2]
        self.decaler(dz)
        return dz

    def decaler(self, dz):
        vus = set()
        for l in (*self.g.values(), list(self.lointain.values())):
            for m in l:
                if id(m) not in vus:
                    m.V[:, 2] += dz
                    vus.add(id(m))
        for c in self.collisions:
            c["centre"][2] = round(c["centre"][2] + dz, 2)
        for p in self.points.values():
            p[2] = round(p[2] + dz, 2)


def vider():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if not bpy.context.scene.world:
        bpy.context.scene.world = bpy.data.worlds.new("ciel")


def ecrire_glb(chemin):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=chemin, export_format="GLB", use_selection=True, export_yup=True,
                              export_texcoords=False, export_animations=False, export_image_format="NONE")


def exporter(M, biomes, notes="", lod=0.3, usage="", lod2=0.05, **extra):
    """Écrit <nom>.glb, <nom>_LOD1.glb, <nom>_LOD2.glb et rend la fiche du manifeste."""
    os.makedirs(SORTIE, exist_ok=True)
    f = dict(nom=M.nom, fichier=f"{M.nom}.glb", lod_fichier=None)
    for suf, k in (("", 1.0), ("_LOD1", lod), ("_LOD2", lod2)):
        if not k:
            continue
        vider()
        _, tri = M.objets(k, 0.05 if suf == "_LOD2" else 0.0)
        ecrire_glb(os.path.join(SORTIE, f"{M.nom}{suf}.glb"))
        tri["total"] = sum(tri.values())
        f["triangles" + suf.lower()] = tri
        if suf:
            f["lod_fichier" if suf == "_LOD1" else "lod2_fichier"] = f"{M.nom}{suf}.glb"
    a, b = M.bornes()
    f["taille"] = [round(float(v), 1) for v in b - a]
    f["facade"] = "-Y (Roblox : +Z)"
    f["emprise"] = [round(float(b[0] - a[0]), 1), round(float(b[1] - a[1]), 1)]
    f["bornes"] = [[round(float(v), 2) for v in a], [round(float(v), 2) for v in b]]
    f["pieces"] = {p: dict(couleur=list(M.mats[p][0]), matiere=(textures.TEXTURES[M.mats[p][2]][0] if M.mats[p][2] else M.mats[p][1]),
                           variante=f"RF_{M.mats[p][2]}" if M.mats[p][2] else None) for p in f["triangles"] if p != "total"}
    f["biomes"], f["usage"], f["notes"] = biomes, usage, notes
    if M.collisions:
        f["collisions"] = M.collisions
    if M.points:
        f["points"] = {k: [round(float(x), 2) for x in v] for k, v in M.points.items()}
    f.update(M.info)
    f.update(extra)
    ko = [os.path.getsize(os.path.join(SORTIE, f[k])) // 1024 for k in ("fichier", "lod_fichier", "lod2_fichier") if f.get(k)]
    print(f"EXPORT {M.nom:30s} {tri_txt(f['triangles'])} | LOD {f.get('triangles_lod1', {}).get('total', '-')} / {f.get('triangles_lod2', {}).get('total', '-')} | {f['taille']} | {ko} Ko", flush=True)
    ecrire_fiche(f)
    return f


def tri_txt(t):
    return f"{t['total']:6d} " + " ".join(f"{k}:{v}" for k, v in t.items() if k != "total")


def ecrire_fiche(f):
    chemin = os.path.join(SORTIE, "manifeste.json")
    d = json.load(open(chemin, encoding="utf-8")) if os.path.exists(chemin) else {}
    m = {x["nom"]: x for x in d.get("modeles", [])}
    m[f["nom"]] = f
    d = dict(domaine="val_daube_nature", unite="1 unité = 1 stud, Z haut dans Blender (GLB : Y haut) ; origine au centre de l'ancrage, base à z = 0",
             angles="degres", repere="positions de ce fichier en repère Blender (x, y, z) ; Roblox = (x, z, -y)",
             champs=dict(niveau_sol="hauteur, dans le modèle, où doit tomber le sol du terrain (0 si absent) : le reste est enterré",
                         variante="MaterialVariant installée par tools/studio (textures des bâtiments)",
                         collisions="boîtes invisibles : centre, taille, quat_wxyz (repère Blender)"),
             modeles=[m[k] for k in sorted(m)])
    t = json.dumps(d, ensure_ascii=False, indent=1, default=float)      # le texte d'abord : un échec ne vide pas le fichier
    with open(chemin, "w", encoding="utf-8", newline="\n") as h:
        h.write(t)


# ------------------------------------------------------------------ rendu (toujours depuis les GLB écrits)

def lin(c):
    c /= 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


BRUME = None  # (couleur linéaire, distance de départ, distance pleine, force max)


def matiere(cle, rgb, matiere_, texture, brume=True):
    nom = f"{cle}_{'_'.join(map(str, rgb))}_{texture or matiere_}"
    mat = bpy.data.materials.get(nom)
    if mat:
        return mat
    mat = bpy.data.materials.new(nom)
    mat.use_nodes = True
    n, li = mat.node_tree.nodes, mat.node_tree.links
    b = n["Principled BSDF"]
    coul = (*[lin(v) for v in rgb], 1)
    b.inputs["Base Color"].default_value = coul
    b.inputs["Roughness"].default_value = 0.8
    if matiere_ == "Neon":
        b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = coul, 1.8  # proche du néon de Roblox
    if matiere_ == "Glass":
        b.inputs["Alpha"].default_value, b.inputs["Roughness"].default_value = 0.3, 0.15
    if texture:
        studs, force = textures.TEXTURES[texture][1:]
        co, ma = n.new("ShaderNodeTexCoord"), n.new("ShaderNodeMapping")
        ma.inputs["Scale"].default_value = (1 / studs,) * 3
        li.new(co.outputs["Object"], ma.inputs["Vector"])

        def image(s):
            t = n.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(os.path.join(TEXTURES, f"{texture}_{s}.png"), check_existing=True)
            t.image.colorspace_settings.name = "sRGB" if s == "couleur" else "Non-Color"
            t.projection, t.projection_blend = "BOX", 0.2
            li.new(ma.outputs["Vector"], t.inputs["Vector"])
            return t.outputs["Color"]
        mul = n.new("ShaderNodeMix")
        mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
        mul.inputs["Factor"].default_value = 1
        e = [s for s in mul.inputs if s.type == "RGBA"]
        e[1].default_value = coul
        li.new(image("couleur"), e[0])
        li.new([s for s in mul.outputs if s.type == "RGBA"][0], b.inputs["Base Color"])
        li.new(image("rugosite"), b.inputs["Roughness"])
        bo = n.new("ShaderNodeBump")
        bo.inputs["Strength"].default_value, bo.inputs["Distance"].default_value = 0.8, force * studs / 256
        li.new(image("hauteur"), bo.inputs["Height"])
        li.new(bo.outputs["Normal"], b.inputs["Normal"])
    if matiere_ == "Metal":
        b.inputs["Metallic"].default_value = 0.55
        if not texture:
            b.inputs["Roughness"].default_value = 0.5
    if matiere_ != "Glass":  # comme Roblox : l'envers des faces ne se dessine pas
        geo, tr, mi = n.new("ShaderNodeNewGeometry"), n.new("ShaderNodeBsdfTransparent"), n.new("ShaderNodeMixShader")
        li.new(geo.outputs["Backfacing"], mi.inputs[0])
        li.new(b.outputs["BSDF"], mi.inputs[1])
        li.new(tr.outputs["BSDF"], mi.inputs[2])
        li.new(mi.outputs["Shader"], n["Material Output"].inputs["Surface"])
        b = mi
    if BRUME and brume:
        c, d0, d1, k = BRUME
        cam, mr, em, mx = n.new("ShaderNodeCameraData"), n.new("ShaderNodeMapRange"), n.new("ShaderNodeEmission"), n.new("ShaderNodeMixShader")
        mr.inputs["From Min"].default_value, mr.inputs["From Max"].default_value, mr.inputs["To Max"].default_value = d0, d1, k
        em.inputs["Color"].default_value = (*c, 1)
        li.new(cam.outputs["View Distance"], mr.inputs["Value"])
        li.new(mr.outputs["Result"], mx.inputs["Fac"])
        li.new(b.outputs[0], mx.inputs[1])
        li.new(em.outputs["Emission"], mx.inputs[2])
        li.new(mx.outputs["Shader"], n["Material Output"].inputs["Surface"])
    return mat


_CACHE = {}


def importer(nom, lod=False, dossier=None):
    """Lit un GLB du domaine et rend [(pièce, mesh)] ; les matières d'aperçu viennent du manifeste."""
    k = (nom, lod)
    if k in _CACHE:
        return _CACHE[k]
    fiche = {x["nom"]: x for x in json.load(open(os.path.join(SORTIE, "manifeste.json"), encoding="utf-8"))["modeles"]}[nom]
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, nom + ("" if not lod else "_LOD2" if lod == 2 else "_LOD1") + ".glb"))
    r = []
    bpy.context.view_layer.update()
    for o in [o for o in bpy.data.objects if o not in avant]:
        if o.type == "MESH":
            p = o.name.split(".")[0]
            d = fiche["pieces"][p]
            me = o.data
            me.transform(o.matrix_world)
            me.materials.clear()
            me.materials.append(matiere(p, tuple(d["couleur"]), d["matiere"] if p != "Glow" else "Neon", (d["variante"] or "")[3:] or None))
            r.append((p, me))
    for o in [o for o in bpy.data.objects if o not in avant]:
        bpy.data.objects.remove(o)
    _CACHE[k] = r
    return r


def poser(nom, p=(0, 0, 0), rz=0.0, e=1.0, lod=False):
    m = Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(e, 4)
    for piece, me in importer(nom, lod):
        o = bpy.data.objects.new(f"{nom}_{piece}", me)
        o.matrix_world = m
        bpy.context.scene.collection.objects.link(o)


def ajouter(maille, rgb, matiere_="Grass", texture=None, lisse_=True):
    me = bpy.data.meshes.new("libre")
    me.from_pydata(maille.V.tolist(), [], maille.F)
    if lisse_:
        me.shade_smooth()
    me.materials.append(matiere("libre", rgb, matiere_, texture))
    o = bpy.data.objects.new("libre", me)
    bpy.context.scene.collection.objects.link(o)
    return o


def sol(rayon=600, rgb=(122, 140, 78), z=0.0, texture="gazon", relief=0.0):
    n = 80
    g = np.linspace(-rayon, rayon, n)
    X, Y = np.meshgrid(g, g)
    P = np.stack([X, Y, np.zeros_like(X)], 2)
    if relief:
        P[:, :, 2] = bruit(P.reshape(-1, 3), rayon / 3).reshape(n, n) * relief
    P[:, :, 2] += z
    return ajouter(grille_maille(P), rgb, "Grass", texture)


def rendre(fichier, camera, cible, focale=35, res=(1280, 720), samples=16, soleil=3.2, angle=(50, 0, -40), couleur=(1, 0.93, 0.8),
           ciel=((0.36, 0.52, 0.80), (0.80, 0.84, 0.86)), ambiance=0.8, lampes=(), doux=1.0):
    sc = bpy.context.scene
    sc.render.engine, sc.cycles.device, sc.cycles.samples = "CYCLES", "CPU", samples
    sc.render.threads_mode, sc.render.threads = "FIXED", 2
    sc.cycles.use_denoising, sc.cycles.max_bounces, sc.cycles.transparent_max_bounces = True, 3, 8
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    w = sc.world
    w.use_nodes = True
    n, li = w.node_tree.nodes, w.node_tree.links
    n.clear()
    co, se, ra, bg, ou = (n.new(t) for t in ("ShaderNodeTexCoord", "ShaderNodeSeparateXYZ", "ShaderNodeValToRGB", "ShaderNodeBackground", "ShaderNodeOutputWorld"))
    li.new(co.outputs["Generated"], se.inputs[0])
    li.new(se.outputs["Z"], ra.inputs[0])
    ra.color_ramp.elements[0].position, ra.color_ramp.elements[1].position = 0.0, 0.45
    ra.color_ramp.elements[0].color, ra.color_ramp.elements[1].color = (*ciel[1], 1), (*ciel[0], 1)
    li.new(ra.outputs["Color"], bg.inputs["Color"])
    bg.inputs["Strength"].default_value = ambiance
    li.new(bg.outputs[0], ou.inputs[0])
    d = bpy.data.lights.new("soleil", "SUN")
    d.energy, d.color, d.angle = soleil, couleur, math.radians(doux)
    o = bpy.data.objects.new("soleil", d)
    o.rotation_euler = Euler([math.radians(a) for a in angle])
    sc.collection.objects.link(o)
    for p, c, e in lampes:
        d = bpy.data.lights.new("l", "POINT")
        d.energy, d.color, d.shadow_soft_size = e, tuple(lin(v) for v in c), 0.6
        q = bpy.data.objects.new("l", d)
        q.location = p
        sc.collection.objects.link(q)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.location = camera
    cam.data.lens, cam.data.clip_start, cam.data.clip_end = focale, 0.2, 30000
    cam.rotation_euler = (Vector(cible) - Vector(camera)).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.filepath = fichier if os.path.isabs(fichier) else os.path.join(APERCU, fichier)
    bpy.ops.render.render(write_still=True)
    print("RENDU", sc.render.filepath, flush=True)


def scene_neuve():
    _CACHE.clear()
    vider()


def joueur(p, rz=0.0):
    """Mannequin de 5 studs, pour l'échelle dans les aperçus seulement."""
    corps = Maille(np.zeros((0, 3)), []).plus(
        boite((2, 1, 2), 0.15).place((0, 0, 3)), boite((0.95, 1, 2), 0.12).place((-0.5, 0, 1)), boite((0.95, 1, 2), 0.12).place((0.5, 0, 1)),
        boite((0.9, 0.95, 2), 0.12).place((-1.5, 0, 3)), boite((0.9, 0.95, 2), 0.12).place((1.5, 0, 3)), boite((1.2, 1.2, 1.2), 0.3).place((0, 0, 4.6)))
    ajouter(corps.place(p, rz), (150, 70, 60), "SmoothPlastic", None, False)
