"""Outils de modelage de la faune : un animal = pieces par couple (articulation, role de couleur).

Repere Blender (identique a art/blender/monsters.py) : Z haut, l'animal regarde vers -Y, sa gauche est +X.
On dessine en metres, puis `Animal.finish` met a l'echelle (1 unite = 1 stud), pose les pieds sur Z = 0
et centre la boite sur X = Y = 0 (Racine = sol, centre).
Pieces nommees `Monstre_<id>__<Articulation>__<role>` (contrat docs/monstres/contrat_modeles.md).
"""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

import sys, os  # noqa: E401
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from common import material  # noqa: E402

QUADRUPEDE = (
    ["Bassin", "Colonne", "Poitrine", "Cou", "Tete", "Machoire", "Queue1", "Queue2"]
    + [n + c for c in "GD" for n in ("EpauleAv", "CoudeAv", "PatteAv", "HancheAr", "GenouAr", "PatteAr")]
)
VOLANT = ["Corps", "Tete", "AileG", "BoutAileG", "AileD", "BoutAileD", "SerreG", "SerreD"]
SQUELETTES = {"Quadrupede": QUADRUPEDE, "Volant": VOLANT}
MAX_PIECES = 40


def lerp(a, b, t):
    return a + (b - a) * t


def interp(secs, key_index, value):
    """Section interpolee (liste de n-uplets triee par la colonne key_index, croissante ou decroissante)."""
    for s0, s1 in zip(secs, secs[1:]):
        lo, hi = sorted((s0[key_index], s1[key_index]))
        if lo - 1e-9 <= value <= hi + 1e-9:
            span = s1[key_index] - s0[key_index]
            t = 0 if abs(span) < 1e-9 else (value - s0[key_index]) / span
            return tuple(lerp(a, b, t) for a, b in zip(s0, s1))
    raise ValueError("valeur hors des sections")


class Animal:
    def __init__(self, ident, morpho, palette):
        self.id = ident
        self.model = "Monstre_" + ident
        self.morpho = morpho
        self.palette = dict(palette)  # role -> (r, g, b) 0..255
        self.groups = {}
        self.pivots = {}
        self.xf = Matrix.Identity(4)

    # ---------------------------------------------------------------- repere local
    def P(self, p):
        return self.xf @ Vector(p)

    def local(self, matrix):
        return _Local(self, matrix)

    def pivot(self, art, p):
        self.pivots[art] = self.P(p).copy()

    def bm(self, art, role):
        assert role in self.palette, "role sans couleur : %s" % role
        key = (art, role)
        if key not in self.groups:
            self.groups[key] = bmesh.new()
        return self.groups[key]

    # ---------------------------------------------------------------- primitives
    def loft(self, art, role, secs, sides=7, c0=0.5, c1=0.5, rot=0.0, t0=None, t1=None):
        """Tube elliptique a travers des sections (x, y, z, ra, rb).

        `role` : un nom, ou f(theta, i, n) -> nom (theta : 0 = cote, 90 degres = dessus). c0/c1 : longueur du bout
        arrondi en fraction du rayon (0 = bout plat, None = extremite ouverte, cachee dans la piece voisine).
        """
        pts = [self.P(s[:3]) for s in secs]
        n = len(secs)
        total = pts[-1] - pts[0]
        if abs(total.x) > 0.6 * total.length:
            b0 = Vector((0, 0, 1))
        elif abs(total.z) > 0.6 * total.length:
            b0 = Vector((0, 1, 0))
        else:
            b0 = Vector((0, 0, 1))
        rings = []
        tangents = []
        for i in range(n):
            if i == 0:
                t = pts[1] - pts[0]
            elif i == n - 1:
                t = pts[-1] - pts[-2]
            else:
                t = pts[i + 1] - pts[i - 1]
            if i == 0 and t0 is not None:
                t = self.xf.to_3x3() @ Vector(t0)
            if i == n - 1 and t1 is not None:
                t = self.xf.to_3x3() @ Vector(t1)
            t.normalize()
            tangents.append(t)
            b = (b0 - t * b0.dot(t))
            if b.length < 1e-6:
                b = Vector((0, 1, 0))
            b.normalize()
            a = b.cross(t).normalized()
            if a.x < 0 or (abs(a.x) < 1e-6 and a.y < 0):
                a = -a
            ring = []
            for k in range(sides):
                th = rot + math.tau * k / sides
                ring.append(pts[i] + a * (secs[i][3] * math.cos(th)) + b * (secs[i][4] * math.sin(th)))
            rings.append(ring)
        # role -> facette
        def pick(i, k):
            if callable(role):
                th = math.degrees(rot + math.tau * (k + 0.5) / sides)
                return role(th, i, n - 1)
            return role

        for i in range(n - 1):
            for k in range(sides):
                k2 = (k + 1) % sides
                r = pick(i, k)
                bm = self.bm(art, r)
                quad = [rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]]
                self._face(bm, quad)
        for end, cap, idx in ((0, c0, 0), (1, c1, n - 1)):
            if cap is None:
                continue
            r = pick(0 if end == 0 else n - 2, 0)
            if callable(role):
                r = role(90.0, idx if idx == 0 else n - 1, n - 1)
            bm = self.bm(art, r)
            ring = rings[idx]
            if cap > 0:
                rad = (secs[idx][3] + secs[idx][4]) / 2
                direction = -tangents[idx] if end == 0 else tangents[idx]
                tip = pts[idx] + direction * (cap * rad)
                for k in range(sides):
                    self._face(bm, [ring[k], ring[(k + 1) % sides], tip])
            else:
                self._face(bm, list(ring))

    @staticmethod
    def _face(bm, points):
        try:
            bm.faces.new([bm.verts.new(p) for p in points])
        except ValueError:
            pass

    def ell(self, art, role, c, r, sub=1, rot=None):
        """Ellipsoide (icosphere) de centre c, demi-axes r = (rx, ry, rz) ; rot : matrice 3x3/4x4 locale."""
        bm = self.bm(art, role)
        m = Matrix.Translation(self.P(c))
        if rot is not None:
            m = m @ (self.xf.to_3x3() @ Matrix(rot).to_3x3()).to_4x4()
        else:
            m = m @ self.xf.to_3x3().to_4x4()
        m = m @ Matrix.Diagonal((r[0], r[1], r[2], 1))
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1, matrix=m)

    def gem(self, art, role, c, r, normal, depth=0.35):
        """Facette sombre a fleur de peau (oeil, narine) : icosphere minimale aplatie le long de `normal`."""
        n = Vector(normal).normalized()
        z = n
        x = z.orthogonal().normalized()
        y = z.cross(x)
        rot = Matrix((x, y, z)).transposed()
        self.ell(art, role, c, (r, r, r * depth), sub=0, rot=rot)

    def finish(self, k):
        """Echelle, pose au sol, centrage ; renvoie {(art, role): (obj_data_verts...)} via meshes Blender."""
        allv = [v.co.copy() for bm in self.groups.values() for v in bm.verts]
        lo = Vector((min(v.x for v in allv), min(v.y for v in allv), min(v.z for v in allv)))
        hi = Vector((max(v.x for v in allv), max(v.y for v in allv), max(v.z for v in allv)))
        shift = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))
        self.k, self.shift = k, shift
        def tr(p):
            return (p - shift) * k
        for bm in self.groups.values():
            for v in bm.verts:
                v.co = tr(v.co)
        for art in self.pivots:
            self.pivots[art] = tr(self.pivots[art])
        self.pivots["Racine"] = Vector((0, 0, 0))
        out = {}
        for (art, role), bm in sorted(self.groups.items()):
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bmesh.ops.triangulate(bm, faces=bm.faces)
            out[(art, role)] = bm
        return out

    def check(self):
        arts = list(SQUELETTES[self.morpho])
        manque = [a for a in arts if a not in self.pivots]
        assert not manque, "%s : pivots manquants %s" % (self.id, manque)


class _Local:
    def __init__(self, animal, matrix):
        self.a, self.m = animal, Matrix(matrix)

    def __enter__(self):
        self.old = self.a.xf
        self.a.xf = self.old @ self.m
        return self.a

    def __exit__(self, *exc):
        self.a.xf = self.old


def rot_x(deg):
    return Matrix.Rotation(math.radians(deg), 4, "X")


def rot_y(deg):
    return Matrix.Rotation(math.radians(deg), 4, "Y")


def rot_z(deg):
    return Matrix.Rotation(math.radians(deg), 4, "Z")


def move(*p):
    return Matrix.Translation(p)


def two_tone(limit):
    """Role `ventre` sous la ligne de flanc (sin theta < -limit), `corps` ailleurs."""
    def f(th, i, n):
        return "ventre" if math.sin(math.radians(th)) < -limit else "corps"
    return f


def tip_roles(base, tip, start):
    """`tip` a partir de la fraction `start` de la longueur (bout de museau, de queue, de patte)."""
    def f(th, i, n):
        return tip if n and i / n >= start else base
    return f
