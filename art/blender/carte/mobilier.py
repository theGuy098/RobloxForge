"""Mobilier urbain et decor de ville d'Orrevane : fontaines, puits, statues, etals, lampadaires, ponts, remparts...

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/mobilier.py -- --fast
    bash tools/blender_run.sh art/blender/carte/mobilier.py -- --only fontaine_dragon,puits_pierre --no-render
    bash tools/blender_run.sh art/blender/carte/mobilier.py

Options : --only a,b  --no-render  --fast (detail reduit, rendu rapide)  --prev-out <png>  --cols N

Sortie : art/export/carte/mobilier/<nom>.glb + <nom>_LOD1.glb + manifeste.json, art/preview/carte/mobilier.png.
Pieces (une piece = un materiau uniforme, sans texture) : Stone, Wood, Trim (fer, bronze), Glass (eau, vitre),
Glow (lueur), Accent (mousse, marchandises, feuillage...), Wall (marbre, enduit), Roof (toit, toile).
1 unite = 1 stud, Z haut, base a z = 0, centre en (0, 0), face avant vers -Y.
Modules (ponts, remparts) : se posent bout a bout le long de X ; la longueur de module est dans le manifeste.

Technique : profils de revolution (lathe) pour vasques, colonnes, tonneaux ; balayages (sweep) pour fers, cordes,
dragon ; extrusions de profils pour toits en bardeaux et voussoirs ; nappes epaisses (cloth) pour draperies,
toiles et cordes ; blocs de pierre individuels ; bruit mathutils pour rochers et usure.
Graine par modele : random.Random("<nom>-1").
"""
import json
import math
import os
import random
import sys
import time

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
sys.path.insert(0, BLENDER_DIR)
from common import reset, srgb_to_linear  # noqa: E402
from trees import Part, export_glb, instantiate  # noqa: E402

ART = os.path.dirname(BLENDER_DIR)
OUT = os.path.join(ART, "export", "carte", "mobilier")
PREVIEW = os.path.join(ART, "preview", "carte", "mobilier.png")
TAU = math.tau
PI = math.pi
PART_TRI_LIMIT = 10000
MODEL_TRI_LIMIT = 20000

PAL = {
    "Stone": (146, 139, 128), "Wall": (214, 204, 180), "Wood": (124, 88, 56), "Trim": (58, 60, 68),
    "Glass": (104, 176, 206), "Glow": (255, 198, 106), "Accent": (160, 66, 52), "Roof": (150, 78, 56),
}
PIECES = tuple(PAL)

TEMPERE = ["prairie_vallonnee", "bocage_agricole", "foret_feuillus", "foret_coniferes", "vallee_fluviale",
           "marais_tempere", "lande_bruyere", "falaises_calcaires"]
FROID = ["taiga", "toundra", "glacier", "hauts_pics_enneiges", "foret_givree", "fjords"]
ARIDE = ["desert_dunes", "desert_rocheux", "canyons_mesas", "savane", "steppe", "oasis", "salines"]
TROPIC = ["jungle", "mangrove", "foret_bambous", "archipel_tropical", "foret_nuages"]
VOLCAN = ["volcan_actif", "plaine_cendres", "champs_geothermiques", "plateau_foudroye", "foret_petrifiee"]
COTE = ["cote_rocheuse", "plages_dunes_cotieres", "recifs", "lacs_altitude"]
SOUS = ["grottes_cristallines", "gouffres_profonds"]
FANTA = ["foret_champignons", "bois_feerique", "iles_flottantes", "terres_corrompues", "champ_bataille_ancien"]
TOUS = TEMPERE + FROID + ARIDE + TROPIC + VOLCAN + COTE + SOUS + FANTA
VILLE = TEMPERE + ["taiga", "toundra", "fjords", "steppe", "savane", "oasis", "cote_rocheuse", "plages_dunes_cotieres",
                   "lacs_altitude", "foret_nuages", "archipel_tropical", "bois_feerique", "champ_bataille_ancien"]

# ----------------------------------------------------------------------------------------------
# Outils numeriques
# ----------------------------------------------------------------------------------------------


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def bez(p0, p1, p2, t):
    a, b = Vector(p0).lerp(p1, t), Vector(p1).lerp(p2, t)
    return a.lerp(b, t)


def bez3(p0, p1, p2, p3, t):
    return bez(p0, p1, p2, t).lerp(bez(p1, p2, p3, t), t)


def curve(f, n):
    return [f(i / n) for i in range(n + 1)]


def _strip(bm, a, b):
    if len(a) == 1 and len(b) == 1:
        return
    if len(a) == 1:
        for k in range(len(b)):
            bm.faces.new((a[0], b[(k + 1) % len(b)], b[k]))
    elif len(b) == 1:
        for k in range(len(a)):
            bm.faces.new((b[0], a[k], a[(k + 1) % len(a)]))
    else:
        n = len(a)
        for k in range(n):
            j = (k + 1) % n
            bm.faces.new((a[k], a[j], b[j], b[k]))


class _At:
    def __init__(self, m, t):
        self.m, self.t = m, t

    def __enter__(self):
        self.old = self.m.mat
        self.m.mat = self.old @ self.t
        return self.m

    def __exit__(self, *a):
        self.m.mat = self.old


def euler(rx=0.0, ry=0.0, rz=0.0):
    return Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X")


class M:
    """Constructeur de modele : un Part par piece, primitives orientables par pile de transformations (at)."""

    def __init__(self, name, q=1.0):
        self.name, self.q = name, q
        self.rgb = dict(PAL)
        self.parts = {}
        self.mat = Matrix.Identity(4)
        self.rng = random.Random(f"{name}-1")

    # -- infrastructure
    def col(self, **kw):
        self.rgb.update(kw)

    def part(self, key):
        assert key in PAL, f"piece inconnue {key}"
        if key not in self.parts:
            self.parts[key] = Part(key, self.rgb[key])
        return self.parts[key].bm

    def n(self, k):
        """Nombre de cotes ajuste a la qualite."""
        return k if k <= 6 else max(6, int(round(k * self.q)))

    def at(self, loc=(0, 0, 0), rz=0.0, rx=0.0, ry=0.0, s=1.0):
        return _At(self, Matrix.Translation(loc) @ euler(rx, ry, rz) @ Matrix.Scale(s, 4))

    def mirror(self, axis=0):
        d = [1, 1, 1, 1]
        d[axis] = -1
        return _At(self, Matrix.Diagonal(d))

    def _v(self, bm, p):
        return bm.verts.new(self.mat @ Vector(p))

    # -- primitives
    def box(self, key, c, size, rz=0.0, rx=0.0, ry=0.0, taper=1.0, bev=0.0, shear=(0.0, 0.0)):
        bm = self.part(key)
        hx, hy, hz = size[0] / 2, size[1] / 2, size[2] / 2
        tx, ty = (taper, taper) if not isinstance(taper, (tuple, list)) else taper
        R = euler(rx, ry, rz).to_3x3()
        c = Vector(c)
        loc = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
               (-hx * tx + shear[0], -hy * ty + shear[1], hz), (hx * tx + shear[0], -hy * ty + shear[1], hz),
               (hx * tx + shear[0], hy * ty + shear[1], hz), (-hx * tx + shear[0], hy * ty + shear[1], hz)]
        vs = [self._v(bm, c + R @ Vector(p)) for p in loc]
        for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            bm.faces.new([vs[i] for i in f])
        if bev > 0 and self.q >= 1.0:
            edges = list({e for v in vs for e in v.link_edges})
            bmesh.ops.bevel(bm, geom=edges, offset=min(bev, min(size) * 0.3), offset_type="OFFSET", segments=1,
                            affect="EDGES")

    def beam(self, key, a, b, w, t, up=(0, 0, 1), taper=1.0, bev=0.0):
        """Poutre de a vers b, largeur w (selon up x axe), epaisseur t."""
        bm = self.part(key)
        a, b = Vector(a), Vector(b)
        ax = b - a
        if ax.length < 1e-6:
            return
        ax.normalize()
        up = Vector(up)
        side = ax.cross(up)
        if side.length < 1e-4:
            side = ax.orthogonal()
        side.normalize()
        u2 = side.cross(ax).normalized()
        vs = []
        for e, s in ((a, 1.0), (b, taper)):
            for sw, st in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                vs.append(self._v(bm, e + side * (sw * w * s / 2) + u2 * (st * t * s / 2)))
        for f in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
            bm.faces.new([vs[i] for i in f])
        if bev > 0 and self.q >= 1.0:
            edges = list({e for v in vs for e in v.link_edges})
            bmesh.ops.bevel(bm, geom=edges, offset=min(bev, min(w, t) * 0.3), offset_type="OFFSET", segments=1,
                            affect="EDGES")

    def lathe(self, key, prof, sides=16, c=(0, 0, 0), rot=(0, 0, 0), closed=False, fr=None, shift=None,
              scale=(1, 1, 1), phase=0.0, cap=True):
        """Revolution. prof = [(r, z)...]. r = 0 -> sommet unique. fr(theta, z) -> multiplicateur de rayon."""
        bm = self.part(key)
        n = self.n(sides)
        T = Matrix.Translation(c) @ euler(*rot) @ Matrix.Diagonal((*scale, 1))
        rings = []
        for r, z in prof:
            sx, sy = shift(z) if shift else (0.0, 0.0)
            if r < 1e-5 and not closed:
                rings.append([self._v(bm, T @ Vector((sx, sy, z)))])
                continue
            ring = []
            for k in range(n):
                th = phase + k / n * TAU
                rr = r * (fr(th, z) if fr else 1.0)
                ring.append(self._v(bm, T @ Vector((math.cos(th) * rr + sx, math.sin(th) * rr + sy, z))))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            _strip(bm, a, b)
        if closed:
            _strip(bm, rings[-1], rings[0])
        elif cap:
            for ring in (rings[0], rings[-1]):
                if len(ring) > 2:
                    bm.faces.new(ring)

    def torus(self, key, c, R, r, sides=16, rs=6, rot=(0, 0, 0), scale=(1, 1, 1)):
        prof = [(R + r * math.cos(i / rs * TAU), r * math.sin(i / rs * TAU)) for i in range(rs)]
        self.lathe(key, prof, sides, c, rot, closed=True, scale=scale)

    def cone(self, key, c, r, h, sides=8, rot=(0, 0, 0), r2=0.0):
        self.lathe(key, [(r, 0), (r2, h)], sides, c, rot)

    def sweep(self, key, pts, radii, sides=6, ratio=1.0, cap=True, up=None):
        """Tube a rayon variable le long d'une polyligne (transport parallele). radii : nombre ou liste."""
        bm = self.part(key)
        pts = [Vector(p) for p in pts]
        npt = len(pts)
        if not isinstance(radii, (list, tuple)):
            radii = [radii] * npt
        n = self.n(sides) if sides > 6 else sides
        tans = []
        for i in range(npt):
            t = pts[min(i + 1, npt - 1)] - pts[max(i - 1, 0)]
            tans.append(t.normalized() if t.length > 1e-9 else Vector((0, 0, 1)))
        t0 = tans[0]
        if up is not None and abs(Vector(up).normalized().dot(t0)) < 0.99:
            u = (Vector(up) - t0 * Vector(up).dot(t0)).normalized()
        else:
            u = t0.orthogonal().normalized()
        rings = []
        for i in range(npt):
            if i > 0:
                u = tans[i - 1].rotation_difference(tans[i]).to_matrix() @ u
                u = (u - tans[i] * u.dot(tans[i])).normalized()
            v = tans[i].cross(u)
            ring = []
            for k in range(n):
                th = k / n * TAU
                ring.append(self._v(bm, pts[i] + (u * math.cos(th) + v * (math.sin(th) * ratio)) * radii[i]))
            rings.append(ring)
        for a, b in zip(rings, rings[1:]):
            _strip(bm, a, b)
        if cap and radii[0] > 1e-5:
            bm.faces.new(rings[0])
        if cap and radii[-1] > 1e-5:
            bm.faces.new(rings[-1])

    def tube(self, key, a, b, r1, r2=None, sides=8, ratio=1.0):
        self.sweep(key, [a, b], [r1, r1 if r2 is None else r2], sides, ratio)

    def blob(self, key, c, r, lat=6, lon=10, rough=0.0, seed=0, rot=(0, 0, 0), flat_bottom=None):
        """Ellipsoide (demi-axes r) eventuellement cabosse."""
        prof = [(math.sin(PI * k / lat), -math.cos(PI * k / lat)) for k in range(lat + 1)]
        prof[0] = (0.0, -1.0)
        prof[-1] = (0.0, 1.0)
        off = Vector((seed * 1.7, seed * 3.1, seed * 0.9))
        fr = None
        if rough:
            def fr(th, z):  # noqa: E306
                return 1 + noise.noise(Vector((math.cos(th), math.sin(th), z)) * 1.6 + off) * rough
        self.lathe(key, prof, lon, c, rot, fr=fr, scale=tuple(r))

    def extrude(self, key, loop, d, bevel=0.0):
        """Prisme : contour ferme (points 3D) pousse de d."""
        bm = self.part(key)
        d = Vector(d)
        bot = [self._v(bm, p) for p in loop]
        top = [self._v(bm, Vector(p) + d) for p in loop]
        n = len(loop)
        for k in range(n):
            j = (k + 1) % n
            bm.faces.new((bot[k], bot[j], top[j], top[k]))
        bm.faces.new(bot)
        bm.faces.new(list(reversed(top)))

    def loft(self, key, rings, closed=False, cap=True):
        """Surface entre contours (listes de points de meme taille)."""
        bm = self.part(key)
        vr = [[self._v(bm, p) for p in ring] for ring in rings]
        for a, b in zip(vr, vr[1:]):
            _strip(bm, a, b)
        if closed:
            _strip(bm, vr[-1], vr[0])
        elif cap:
            bm.faces.new(vr[0])
            bm.faces.new(vr[-1])

    def cloth(self, key, grid, thick=0.2):
        """Nappe epaisse fermee (draperie, toile, banniere) : grid[i][j] = Vector."""
        bm = self.part(key)
        rows, cols = len(grid), len(grid[0])
        top, bot = [], []
        for i in range(rows):
            tr, br = [], []
            for j in range(cols):
                du = grid[i][min(j + 1, cols - 1)] - grid[i][max(j - 1, 0)]
                dv = grid[min(i + 1, rows - 1)][j] - grid[max(i - 1, 0)][j]
                nrm = du.cross(dv)
                nrm = nrm.normalized() * (thick / 2) if nrm.length > 1e-9 else Vector((0, 0, thick / 2))
                tr.append(self._v(bm, grid[i][j] + nrm))
                br.append(self._v(bm, grid[i][j] - nrm))
            top.append(tr)
            bot.append(br)
        for i in range(rows - 1):
            for j in range(cols - 1):
                bm.faces.new((top[i][j], top[i][j + 1], top[i + 1][j + 1], top[i + 1][j]))
                bm.faces.new((bot[i][j], bot[i + 1][j], bot[i + 1][j + 1], bot[i][j + 1]))
        for j in range(cols - 1):
            bm.faces.new((top[0][j], bot[0][j], bot[0][j + 1], top[0][j + 1]))
            bm.faces.new((top[-1][j], top[-1][j + 1], bot[-1][j + 1], bot[-1][j]))
        for i in range(rows - 1):
            bm.faces.new((top[i][0], top[i + 1][0], bot[i + 1][0], bot[i][0]))
            bm.faces.new((top[i][-1], bot[i][-1], bot[i + 1][-1], top[i + 1][-1]))

    def rock(self, key, c, size, seed=0, rough=0.3, sub=1, rz=0.0, floor=None):
        bm = self.part(key)
        geom = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
        off = Vector((seed * 2.3, seed * 1.1, seed * 3.7))
        c = Vector(c)
        R = Matrix.Rotation(rz, 3, "Z")
        for v in geom["verts"]:
            d = v.co.normalized()
            k = 1 + noise.noise(d * 1.3 + off) * rough * 1.6 + noise.noise(d * 3.1 + off) * rough * 0.5
            p = Vector((d.x * size[0] * k, d.y * size[1] * k, d.z * size[2] * k))
            if floor is not None and p.z < floor:
                p.z = floor
            v.co = self.mat @ (c + R @ p)

    def studs(self, key, pts, r=0.12, normal=(0, -1, 0), h=None):
        """Clous / rivets : petits cones orientes."""
        nrm = Vector(normal).normalized()
        h = h or r * 0.9
        for p in pts:
            self.cone(key, p, r, h, 5, rot=_rot_to(nrm))

    # -- finition
    def finish(self):
        for key, pt in self.parts.items():
            pt.rgb = self.rgb[key]
            bm = pt.bm
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
            bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="EAR_CLIP")
        return self.parts


def _rot_to(nrm):
    """Euler (rx, ry, rz) qui envoie +Z sur nrm."""
    q = Vector((0, 0, 1)).rotation_difference(Vector(nrm).normalized())
    e = q.to_euler("XYZ")
    return (e.x, e.y, e.z)


def rz_of(a):
    """Rotation autour de Z qui oriente +X vers l'angle a (pour poser des elements radiaux)."""
    return a


# ----------------------------------------------------------------------------------------------
# Compositions reutilisables
# ----------------------------------------------------------------------------------------------


def block_ring(m, key, r0, thick, z0, rows, rh, n, seed=0, bev=0.07, gap=0.94, tone=0.1):
    """Mur circulaire en blocs individuels (appareil en quinconce)."""
    rng = random.Random(seed)
    for row in range(rows):
        off = (row % 2) * 0.5
        for k in range(n):
            th = (k + off) / n * TAU
            arc = TAU * r0 / n
            hh = rh * (0.93 + rng.random() * 0.07)
            m.box(key, (math.cos(th) * r0, math.sin(th) * r0, z0 + row * rh + rh / 2),
                  (thick * (0.94 + rng.random() * tone), arc * gap, hh * 0.97), rz=th + rng.uniform(-0.02, 0.02), bev=bev)


def block_wall(m, key, x0, x1, y, z0, rows, rh, nx, thick=0.5, seed=0, bev=0.0, facing=-1, gap=0.95):
    """Parement de blocs en relief sur un plan y = const (appareil en quinconce)."""
    rng = random.Random(seed)
    w = (x1 - x0) / nx
    for row in range(rows):
        off = (row % 2) * 0.5
        for k in range(nx + 1):
            xa = x0 + (k - 0.5 + off) * w
            xb = xa + w
            xa, xb = max(xa, x0), min(xb, x1)
            if xb - xa < w * 0.3:
                continue
            m.box(key, ((xa + xb) / 2, y + facing * thick * 0.5 * rng.uniform(0.6, 1.0), z0 + row * rh + rh / 2),
                  ((xb - xa) * gap, thick, rh * 0.93), bev=bev)


def pedestal(m, w, d, h, key="Stone", trim="Wall", plaque=True, z0=0.0):
    """Socle a moulures : retourne la hauteur du dessus."""
    t = h * 0.14
    m.box(key, (0, 0, z0 + t / 2), (w + 2.4, d + 2.4, t), bev=0.18)
    m.box(key, (0, 0, z0 + t + t * 0.3), (w + 1.5, d + 1.5, t * 0.6), bev=0.12)
    top = z0 + h - t * 1.1
    m.box(key, (0, 0, (z0 + t * 1.3 + top) / 2), (w, d, top - z0 - t * 1.3), bev=0.1)
    m.box(trim, (0, 0, top + t * 0.25), (w + 1.1, d + 1.1, t * 0.5), bev=0.1)
    m.box(trim, (0, 0, top + t * 0.7), (w + 1.7, d + 1.7, t * 0.4), bev=0.12)
    m.box(key, (0, 0, top + t * 1.05), (w + 0.6, d + 0.6, t * 0.3), bev=0.06)
    if plaque:
        m.box("Trim", (0, -d / 2 - 0.05, z0 + h * 0.5), (w * 0.62, 0.22, h * 0.34), bev=0.05)
        for sx in (-1, 1):
            for sz in (-1, 1):
                m.studs("Trim", [(sx * w * 0.27, -d / 2 - 0.15, z0 + h * 0.5 + sz * h * 0.13)], 0.11)
    return z0 + h


def crate(m, c, s, rz=0.0, key="Wood", goods=None):
    """Caisse a lattes : cadre, panneaux, clous, croix de renfort."""
    c = Vector(c)
    R = Matrix.Rotation(rz, 3, "Z")
    sx, sy, sz = (s, s, s) if not isinstance(s, (tuple, list)) else s
    t = min(sx, sy, sz) * 0.11
    m.box(key, c, (sx * 0.93, sy * 0.93, sz * 0.93), rz=rz)
    for ax in (-1, 1):
        for az in (-1, 1):
            m.box(key, c + R @ Vector((ax * (sx / 2 - t / 2), az * (sy / 2 - t / 2), 0)), (t, t, sz), rz=rz, bev=0.03)
            m.box(key, c + R @ Vector((0, ax * (sy / 2 - t / 2), az * (sz / 2 - t / 2))), (sx, t, t), rz=rz, bev=0.03)
            m.box(key, c + R @ Vector((ax * (sx / 2 - t / 2), 0, az * (sz / 2 - t / 2))), (t, sy, t), rz=rz, bev=0.03)
    for side in (-1, 1):
        a = c + R @ Vector((-sx * 0.4, side * sy * 0.5, -sz * 0.4))
        b = c + R @ Vector((sx * 0.4, side * sy * 0.5, sz * 0.4))
        m.beam(key, a, b, t * 0.9, t * 0.7)
        m.studs("Trim", [c + R @ Vector((sx * 0.4 * k, side * (sy * 0.5 + t * 0.35), sz * 0.4 * k)) for k in (-1, 1)],
                0.09, normal=R @ Vector((0, side, 0)))
    if goods:
        goods(c + Vector((0, 0, sz * 0.46)), R)


def barrel(m, c, h=3.6, r=1.55, rz=0.0, rot=(0, 0, 0), hoops=(0.14, 0.34, 0.66, 0.86), key="Wood"):
    """Tonneau a douelles : renflement, cerceaux fer, fond creux."""
    def prof(k):
        z = h * k
        return r * (0.78 + 0.22 * math.sin(PI * (0.08 + 0.84 * k))), z
    pts = [prof(i / 7) for i in range(8)]
    pts[0] = (pts[0][0], 0.0)
    pts[-1] = (pts[-1][0], h)
    nst = 12

    def stave(th, z):
        return 1.0 - 0.018 * abs(math.sin(th * nst / 2))
    with m.at(c, rz=rz, rx=rot[0], ry=rot[1]):
        m.lathe(key, pts + [(pts[-1][0] - 0.28, h), (pts[-1][0] - 0.34, h - 0.2), (0, h - 0.2)], 24, fr=stave)
        for k in hoops:
            rr = prof(k)[0]
            m.lathe("Trim", [(rr - 0.08, h * k - 0.1), (rr + 0.1, h * k - 0.1), (rr + 0.1, h * k + 0.1),
                             (rr - 0.08, h * k + 0.1)], 24, closed=True)
        m.cone(key, (r * 0.95, 0, h * 0.52), 0.14, 0.22, 6, rot=(0, PI / 2, 0))


def sack(m, c, r=1.0, key="Wall", rz=0.0, seed=1):
    """Sac de toile noue : corps cabosse + col."""
    c = Vector(c)
    m.blob(key, c + Vector((0, 0, r * 0.75)), (r * 0.8, r * 0.7, r * 0.78), 5, 9, rough=0.12, seed=seed)
    m.lathe(key, [(r * 0.34, r * 1.38), (r * 0.18, r * 1.5), (r * 0.3, r * 1.72), (r * 0.22, r * 1.8)], 7, c)


def lantern(m, c, h=3.0, r=0.85, sides=6, key_glow="Glow", top=True):
    """Lanterne : fond et toit en fer, montants, vitres, coeur lumineux."""
    c = Vector(c)
    m.lathe("Trim", [(r * 0.5, 0), (r * 0.9, 0.15), (r * 0.95, 0.35), (r * 0.8, 0.45)], sides, c)
    for k in range(sides):
        th = (k + 0.5) / sides * TAU
        a = c + Vector((math.cos(th) * r * 0.82, math.sin(th) * r * 0.82, 0.4))
        b = c + Vector((math.cos(th) * r * 0.82, math.sin(th) * r * 0.82, h - 0.5))
        m.tube("Trim", a, b, 0.07, 0.07, 4)
    m.lathe("Glass", [(r * 0.8, 0.45), (r * 0.8, h - 0.5), (r * 0.74, h - 0.5), (r * 0.74, 0.45)], sides, c, closed=True)
    m.blob(key_glow, c + Vector((0, 0, h * 0.5)), (r * 0.42, r * 0.42, h * 0.3), 4, 7)
    if top:
        m.lathe("Trim", [(r * 0.98, h - 0.5), (r * 1.0, h - 0.35), (r * 0.5, h + 0.2), (r * 0.18, h + 0.55),
                         (r * 0.1, h + 0.9)], sides, c)
        m.torus("Trim", c + Vector((0, 0, h + 1.05)), 0.22, 0.06, 8, 4, rot=(PI / 2, 0, 0))


def scroll(m, key, c, r0, r1, turns, plane=(0, 0), r_tube=0.1, start=0.0, n=14, direction=1, sides=5):
    """Volute de fer forge dans un plan (plane = (axe u, axe v) parmi 0,1,2)."""
    c = Vector(c)
    pts = []
    for i in range(n + 1):
        t = i / n
        a = start + direction * t * turns * TAU
        r = lerp(r0, r1, t)
        p = [0.0, 0.0, 0.0]
        p[plane[0]] = math.cos(a) * r
        p[plane[1]] = math.sin(a) * r
        pts.append(c + Vector(p))
    m.sweep(key, pts, [r_tube * (1 - 0.35 * i / n) for i in range(n + 1)], sides)
    return pts


def wheel(m, c, r, thick=0.7, spokes=8, key="Wood", rot=(PI / 2, 0, 0)):
    """Roue a rayons, jante, cercle de fer, moyeu : axe selon Y par defaut."""
    with m.at(c, rx=rot[0], ry=rot[1], rz=rot[2]):
        m.torus(key, (0, 0, 0), r * 0.9, thick * 0.42, 16, 4)
        m.lathe("Trim", [(r * 0.95 - 0.03, -thick * 0.5), (r * 1.02, -thick * 0.5), (r * 1.02, thick * 0.5),
                         (r * 0.95 - 0.03, thick * 0.5)], 24, closed=True)
        m.lathe(key, [(r * 0.2, -thick * 0.8), (r * 0.26, -thick * 0.4), (r * 0.26, thick * 0.4), (r * 0.2, thick * 0.8)], 10)
        m.lathe("Trim", [(r * 0.1, -thick * 1.0), (r * 0.18, -thick * 0.8), (r * 0.18, thick * 0.8), (r * 0.1, thick * 1.0)], 8)
        for k in range(spokes):
            a = k / spokes * TAU
            d = Vector((math.cos(a), math.sin(a), 0))
            m.beam(key, d * r * 0.24, d * r * 0.88, thick * 0.34, thick * 0.34, up=(0, 0, 1))


def gable_profile(hw, z0, rise, rows=5, lip=0.35, t=0.22, thick=0.5):
    """Contour (y, z) d'un toit a deux pentes en bardeaux etages, faitage selon X."""
    left, right = [], []
    for i in range(rows):
        yi = hw * (1 - i / rows)
        zi = z0 + rise * i / rows
        yn = hw * (1 - (i + 1) / rows)
        zn = z0 + rise * (i + 1) / rows
        left += [(-(yi + lip), zi), (-(yi + lip), zi + t), (-yn, zn)]
        right += [(yn, zn), (yi + lip, zi + t), (yi + lip, zi)]
    top = z0 + rise
    under = [((hw + lip), z0), (0.0, top - thick)]
    under2 = [(-(hw + lip), z0)]
    return left[:-1] + [(0.0, top)] + right[1:] + under + under2


def gable(m, key, x0, x1, hw, z0, rise, rows=5, lip=0.35, t=0.22, thick=0.5):
    prof = gable_profile(hw, z0, rise, rows, lip, t, thick)
    m.extrude(key, [(x0, y, z) for y, z in prof], (x1 - x0, 0, 0))


def shingled_cone(r0, z0, h, rows=6, lip=0.3, t=0.2, tip=0.0):
    """Profil (r, z) en dents de scie pour un toit conique ou pyramidal a bardeaux."""
    pts = []
    for i in range(rows):
        ri = r0 * (1 - i / rows * (1 - tip))
        zi = z0 + h * i / rows
        rn = r0 * (1 - (i + 1) / rows * (1 - tip))
        zn = z0 + h * (i + 1) / rows
        pts += [(ri + lip, zi), (ri + lip, zi + t), (rn, zn)]
    return pts


def bowl_profile(R, depth, th=0.45):
    """Vasque : dessous, bord, interieur (dz relatifs)."""
    return [(0, 0), (R * 0.3, depth * 0.1), (R * 0.72, depth * 0.45), (R * 0.95, depth * 0.88), (R + 0.2, depth + 0.1),
            (R + 0.2, depth + 0.5), (R - th, depth + 0.5), (R - th - 0.1, depth * 0.88), (R * 0.7, depth * 0.45 + th * 0.5),
            (R * 0.3, depth * 0.1 + th), (0, th * 0.9 + depth * 0.05)]


def scallop(k, amp, zmin):
    return lambda th, z: 1.0 + amp * math.cos(k * th) * smooth(zmin - 0.6, zmin, z)


def crenels(m, key, x0, x1, y, z, depth, h, n, bev=0.08, gap=0.55):
    """Creneaux le long de X."""
    step = (x1 - x0) / n
    for i in range(n):
        m.box(key, (x0 + (i + 0.5) * step, y, z + h / 2), (step * gap, depth, h), bev=bev)


def voussoirs(m, key, cx, cz, r_in, r_out, depth, n, y, a0=0.0, a1=PI, bev=0.05, gap=0.96, rz=0.0):
    """Arc de blocs en coin (plan XZ), epaisseur selon Y."""
    for k in range(n):
        t0 = a0 + (a1 - a0) * k / n
        t1 = a0 + (a1 - a0) * (k + 1) / n
        pm = (t0 + t1) / 2
        w = (t1 - t0) * gap / 2
        pts = []
        for ang, rr in ((pm - w, r_in), (pm + w, r_in), (pm + w, r_out), (pm - w, r_out)):
            pts.append((cx + math.cos(ang) * rr, y - depth / 2, cz + math.sin(ang) * rr))
        m.extrude(key, pts, (0, depth, 0))


def mascaron(m, c, yaw, size=1.0, key="Wall", mane="Stone", spout=True):
    """Tete de lion en saillie (visage vers la direction yaw)."""
    with m.at(c, rz=yaw):
        s = size
        m.blob(key, (0, 0.0, 0), (0.9 * s, 0.7 * s, 0.95 * s), 5, 9)
        m.box(key, (0, 0.55 * s, -0.3 * s), (0.7 * s, 0.7 * s, 0.6 * s), taper=0.85, bev=0.05)
        m.box(key, (0, 0.62 * s, 0.35 * s), (1.3 * s, 0.25 * s, 0.22 * s), bev=0.03)
        for sx in (-1, 1):
            m.blob(key, (sx * 0.52 * s, 0.45 * s, 0.15 * s), (0.2 * s, 0.14 * s, 0.14 * s), 3, 6)
            m.cone(key, (sx * 0.62 * s, 0.1 * s, 0.7 * s), 0.18 * s, 0.4 * s, 5, rot=(0, sx * 0.4, 0))
        for k in range(14):
            a = k / 14 * TAU
            d = Vector((math.cos(a), 0, math.sin(a)))
            m.cone(mane, d * 1.0 * s, 0.32 * s, 0.65 * s, 5, rot=_rot_to(d + Vector((0, 0.2, 0))))
        if spout:
            m.lathe("Trim", [(0.28 * s, 0.8 * s), (0.25 * s, 1.05 * s), (0.34 * s, 1.15 * s), (0.2 * s, 1.15 * s)], 8,
                    (0, 0, -0.45 * s), rot=(-PI / 2, 0, 0))


MODELS = []


def model(name, cat, biomes, notes, **meta):
    def deco(fn):
        MODELS.append(dict(name=name, cat=cat, biomes=biomes, notes=notes, fn=fn, meta=meta))
        return fn
    return deco


# ----------------------------------------------------------------------------------------------
# Fontaines
# ----------------------------------------------------------------------------------------------

def water_disc(m, R, z, depth=0.35):
    prof = [(0, z - depth), (R, z - depth), (R, z), (R * 0.75, z + 0.04), (R * 0.45, z), (R * 0.2, z + 0.05), (0, z + 0.02)]
    m.lathe("Glass", prof, 20)


def stream(m, p0, p1, bulge=0.6, r=0.14, n=8, sides=5):
    p0, p1 = Vector(p0), Vector(p1)
    h = Vector((p1.x - p0.x, p1.y - p0.y, 0))
    out = h.normalized() if h.length > 1e-6 else Vector((1, 0, 0))
    pts = []
    for i in range(n + 1):
        t = i / n
        p = p0.lerp(p1, t)
        p.z = p0.z + (p1.z - p0.z) * t * t
        p += out * bulge * math.sin(PI * t * 0.85) * (1 - t)
        pts.append(p)
    m.sweep("Glass", pts, [r * (1 - 0.25 * i / n) for i in range(n + 1)], sides)


def tier(m, z0, R, depth, k=12, amp=0.05, key="Wall", th=0.45):
    m.lathe(key, [(r, z0 + dz) for r, dz in bowl_profile(R, depth, th)], 24, fr=scallop(k, amp, z0 + 0.3))
    zw = z0 + depth * 0.72
    water_disc(m, (R * 0.7 + (R - th - 0.1 - R * 0.7) * 0.6) * 0.97, zw, 0.25)
    return zw


def moss_patches(m, pts, size=0.8, seed=0):
    for i, p in enumerate(pts):
        m.rock("Accent", p, (size * 1.3, size, size * 0.4), seed + i, 0.25, 1)


@model("fontaine_vasque", "fontaines", VILLE, "Fontaine a trois vasques gadronnees sur bassin octogonal, quatre mascarons de lion, nappes et jets (eau = Glass), mousse (Accent), bronze (Trim).")
def fontaine_vasque(m):
    m.col(Wall=(224, 216, 198), Trim=(156, 112, 58), Accent=(86, 114, 58))
    m.lathe("Stone", [(0, 0), (14, 0), (14, 0.7), (13.3, 0.7), (13.3, 1.4), (0, 1.4)], 8, phase=PI / 8)
    basin = [(0, 1.4), (11.6, 1.4), (11.9, 3.6), (12.6, 4.1), (12.6, 4.7), (10.8, 4.7), (10.8, 4.4), (10.9, 3.9), (10.7, 2.4), (0, 2.4)]
    m.lathe("Stone", basin, 16, fr=scallop(8, 0.025, 4.2))
    water_disc(m, 10.7, 3.95)
    m.lathe("Stone", [(0, 2.4), (3.2, 2.4), (3.4, 2.9), (2.4, 3.4), (2.0, 4.0), (1.7, 4.6), (1.8, 5.4), (2.4, 5.8), (1.5, 6.2),
                      (1.5, 7.6), (2.2, 8.0), (2.2, 8.6)], 12)
    zA = tier(m, 8.5, 7.2, 2.0)
    m.lathe("Stone", [(0, 8.9), (1.7, 8.9), (1.3, 10.0), (1.1, 12.0), (1.9, 12.8), (1.9, 14.1)], 12)
    zB = tier(m, 14.0, 4.2, 1.5, k=10)
    m.lathe("Stone", [(0, 14.4), (1.1, 14.4), (0.9, 16.0), (1.2, 17.0), (1.4, 18.3)], 10)
    zC = tier(m, 18.2, 2.3, 1.0, k=8)
    m.lathe("Trim", [(0, 18.6), (0.9, 18.6), (0.6, 19.4), (0.8, 20.2), (0.5, 20.8), (0.0, 21.8)], 8)
    m.sweep("Glass", [(0, 0, 21.4), (0, 0, 23.5), (0, 0, 25.0)], [0.2, 0.17, 0.05], 6)
    for k in range(8):
        a = k / 8 * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        stream(m, d * 0.2 + Vector((0, 0, 25.0)), d * 2.0 + Vector((0, 0, zC)), 1.5, 0.09, 8, 4)
    for k in range(12):
        a = (k + 0.5) / 12 * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        stream(m, d * 2.4 + Vector((0, 0, 19.0)), d * 4.0 + Vector((0, 0, zB)), 0.5, 0.13)
        stream(m, d * 4.3 + Vector((0, 0, 15.3)), d * 6.0 + Vector((0, 0, zA)), 0.6, 0.15)
        stream(m, d * 7.4 + Vector((0, 0, 10.3)), d * 9.6 + Vector((0, 0, 3.97)), 0.8, 0.18)
    for k in range(4):
        a = k / 4 * TAU + PI / 8 * 0
        mascaron(m, (math.cos(a) * 12.0, math.sin(a) * 12.0, 3.0), a - PI / 2, 0.95, "Wall", "Stone")
        stream(m, (math.cos(a) * 12.9, math.sin(a) * 12.9, 2.5), (math.cos(a) * 13.9, math.sin(a) * 13.9, 0.2), 0.2, 0.15, 6)
    moss_patches(m, [(12.5 * math.cos(a), 12.5 * math.sin(a), 0.9) for a in (0.4, 1.7, 2.9, 4.4, 5.5)], 0.9, 3)
    moss_patches(m, [(8.3 * math.cos(a), 8.3 * math.sin(a), 8.9) for a in (0.9, 3.4)], 0.5, 9)


@model("fontaine_murale", "fontaines", VILLE, "Fontaine adossee : niche a voussoirs, coquille, mascaron, vasque et auge, pilastres cannelures, fronton.")
def fontaine_murale(m):
    m.col(Wall=(222, 212, 190), Accent=(86, 112, 58), Trim=(150, 108, 58))
    m.box("Stone", (0, 2.4, 7.0), (18, 2.8, 14), bev=0.2)
    block_wall(m, "Stone", -8.8, 8.8, 0.9, 0.3, 9, 1.5, 7, 0.35, seed=2)
    m.box("Wall", (0, 2.4, 14.8), (20.4, 3.6, 1.2), bev=0.15)
    m.box("Wall", (0, 2.4, 16.0), (19.4, 3.0, 0.8), bev=0.1)
    m.extrude("Wall", [(-9.4, 0.9, 16.4), (9.4, 0.9, 16.4), (0, 0.9, 20.6)], (0, 3.0, 0))
    m.extrude("Stone", [(-6.6, 0.7, 16.6), (6.6, 0.7, 16.6), (0, 0.7, 19.6)], (0, 0.3, 0))
    m.torus("Trim", (0, 0.6, 17.6), 1.0, 0.18, 14, 5, rot=(PI / 2, 0, 0))
    for k in range(12):
        a = k / 12 * TAU
        m.cone("Trim", (math.cos(a) * 1.3, 0.55, 17.6 + math.sin(a) * 1.3), 0.14, 0.9, 5, rot=_rot_to((math.cos(a), 0, math.sin(a))))
    voussoirs(m, "Stone", 0, 8.4, 3.9, 5.3, 1.0, 11, 1.0, 0, PI)
    m.box("Wall", (0, 0.9, 13.8), (1.2, 1.2, 1.6), bev=0.1)
    m.box("Stone", (-4.6, 1.4, 4.2), (1.4, 1.0, 8.4)), m.box("Stone", (4.6, 1.4, 4.2), (1.4, 1.0, 8.4))
    m.box("Stone", (0, 1.7, 8.8), (8.0, 0.6, 9.6), bev=0.05)
    m.lathe("Wall", [(0, 0), (1.6, 0.2), (3.0, 0.7), (3.6, 1.3), (3.4, 1.6), (0, 1.3)], 14, (0, 1.4, 12.2), rot=(PI / 2, 0, 0), fr=lambda th, z: 1 + 0.09 * math.cos(11 * th))
    mascaron(m, (0, 1.4, 8.6), PI, 1.3, "Wall", "Stone")
    for sx in (-1, 1):
        with m.at((sx * 7.7, 0.4, 0)):
            m.lathe("Wall", [(1.35, 0), (1.35, 0.5), (1.1, 0.7), (0.95, 1.2), (0.95, 12.6), (1.15, 12.9), (1.5, 13.4), (1.95, 14.0), (1.95, 14.4)], 14,
                    fr=lambda th, z: 1 - 0.05 * abs(math.sin(4.5 * th)) if 1.5 < z < 12.5 else 1.0)
            m.box("Wall", (0, 0, 14.3), (4.2, 4.2, 0.6), bev=0.08)
            m.lathe("Wall", [(0, 14.6), (0.9, 14.6), (0.7, 15.2), (0.4, 15.6), (0.0, 16.2)], 8)
    m.lathe("Wall", [(0, 0), (1.5, 0), (1.9, 0.6), (1.5, 1.6), (2.3, 2.2), (2.5, 2.8), (1.4, 3.2), (0.6, 3.6)], 10, (0, 0.9, 16.5))
    # vasque + auge
    m.box("Stone", (0, 0.2, 3.6), (3.4, 2.2, 4.4), taper=(1.0, 0.9), bev=0.15)
    m.lathe("Wall", [(r, 5.0 + dz) for r, dz in bowl_profile(4.0, 1.5, 0.4)], 16, (0, -1.4, 0), fr=scallop(9, 0.05, 5.3))
    with m.at((0, -1.4, 0)):
        water_disc(m, 3.15, 6.05, 0.2)
    stream(m, (0, 0.2, 8.0), (0, -1.1, 6.05), 0.3, 0.2, 7)
    m.box("Stone", (0, -3.6, 0.7), (17, 9.0, 1.4), bev=0.12)
    for sx in (-1, 1):
        m.box("Stone", (sx * 8.0, -3.6, 2.2), (1.4, 9.0, 3.2), bev=0.12)
    m.box("Stone", (0, -7.6, 2.2), (17, 1.4, 3.2), bev=0.12)
    m.box("Wall", (0, -7.6, 3.95), (17.6, 2.0, 0.5), bev=0.1)
    for sx in (-1, 1):
        m.box("Wall", (sx * 8.0, -3.6, 3.95), (2.0, 9.6, 0.5), bev=0.1)
        m.blob("Wall", (sx * 8.0, -7.6, 4.7), (0.8, 0.8, 0.8), 4, 8)
    m.box("Glass", (0, -3.4, 2.9), (14.4, 7.0, 0.3))
    for sx in (-3.2, 0, 3.2):
        stream(m, (sx, -3.4, 5.4), (sx, -4.8, 3.1), 0.3, 0.12, 6)
    moss_patches(m, [(-7.5, -8.2, 0.4), (6.5, -8.3, 0.4), (-9.0, 0.2, 0.4)], 0.9, 4)


@model("fontaine_statue", "fontaines", VILLE, "Bassin octogonal, socle a gradins et porteuse d'eau en marbre versant sa cruche (bronze) ; mousse.")
def fontaine_statue(m):
    m.col(Wall=(226, 220, 204), Trim=(150, 108, 58), Accent=(86, 112, 58))
    m.lathe("Stone", [(0, 0), (11, 0), (11, 0.6), (10.4, 0.6), (10.4, 1.2), (0, 1.2)], 8, phase=PI / 8)
    m.lathe("Stone", [(0, 1.2), (9.0, 1.2), (9.3, 3.0), (9.9, 3.4), (9.9, 3.9), (8.3, 3.9), (8.3, 3.6), (8.6, 3.3), (8.4, 2.2), (0, 2.2)], 8, phase=PI / 8)
    m.lathe("Wall", [(8.5, 3.9), (10.2, 3.9), (10.2, 4.15), (8.5, 4.15)], 8, closed=True, phase=PI / 8)
    water_disc(m, 8.3, 3.4)
    m.lathe("Stone", [(0, 2.2), (3.4, 2.2), (3.6, 3.0), (3.0, 3.4), (2.8, 5.0), (3.3, 5.4), (3.3, 5.9)], 12)
    for k in range(8):
        a = (k + 0.5) / 8 * TAU
        m.box("Wall", (math.cos(a) * 3.4, math.sin(a) * 3.4, 4.0), (1.0, 0.6, 1.6), rz=a, bev=0.05)
    pedestal_top = 5.9
    with m.at((0, 0, pedestal_top)):
        water_bearer(m, 12.0)
    for k in range(6):
        a = k / 6 * TAU + 0.3
        mascaron(m, (math.cos(a) * 9.55, math.sin(a) * 9.55, 2.9), a - PI / 2, 0.7, "Wall", "Stone", spout=False)
    moss_patches(m, [(10.5 * math.cos(a), 10.5 * math.sin(a), 0.8) for a in (0.2, 2.0, 3.6, 5.1)], 0.8, 6)
    stream(m, (3.1, -0.2, pedestal_top + 7.15), (3.7, -0.2, 3.5), 0.4, 0.17, 10)


# ----------------------------------------------------------------------------------------------
# Figures sculptees (statues) : tete, bras, robe a plis, cape
# ----------------------------------------------------------------------------------------------

def head(m, key, c, r, yaw=0.0, hair=None, tilt=0.0):
    with m.at(c, rz=yaw, rx=tilt):
        m.blob(key, (0, 0, 0), (r * 0.84, r * 0.94, r * 1.02), 5, 10)
        m.blob(key, (0, -r * 0.22, -r * 0.62), (r * 0.55, r * 0.58, r * 0.46), 4, 8)
        m.box(key, (0, -r * 0.9, -r * 0.12), (r * 0.17, r * 0.32, r * 0.5), taper=(0.6, 0.5))
        m.box(key, (0, -r * 0.8, r * 0.22), (r * 1.2, r * 0.18, r * 0.14))
        m.box(key, (0, -r * 0.78, -r * 0.46), (r * 0.36, r * 0.14, r * 0.1))
        for s in (-1, 1):
            m.blob(key, (s * r * 0.84, 0.05 * r, -r * 0.05), (r * 0.12, r * 0.18, r * 0.26), 3, 6)
        m.tube(key, (0, 0.1 * r, -r * 0.8), (0, 0.05 * r, -r * 1.5), r * 0.42, r * 0.5, 8)
        if hair:
            m.blob(hair, (0, r * 0.2, r * 0.18), (r * 0.9, r * 0.98, r * 0.95), 4, 9)


def arm(m, key, a, b, c, r=0.5, hand=True):
    a, b, c = Vector(a), Vector(b), Vector(c)
    m.sweep(key, [a, b], [r, r * 0.85], 7)
    m.blob(key, b, (r * 0.9, r * 0.9, r * 0.9), 3, 6)
    m.sweep(key, [b, c], [r * 0.85, r * 0.62], 7)
    if hand:
        m.blob(key, c, (r * 0.68, r * 0.55, r * 0.85), 3, 6)


def robe(m, key, hem_r, waist_r, h, k=9, amp=0.07, phase=0.0, sway=(0, 0), z0=0.0, scale=(1, 0.85, 1)):
    prof = [(0, 0), (hem_r, 0), (hem_r * 0.97, h * 0.05), (lerp(hem_r, waist_r, 0.3), h * 0.3),
            (lerp(hem_r, waist_r, 0.7), h * 0.7), (waist_r, h), (0, h)]
    fr = lambda th, z: 1 + amp * math.sin(k * th + phase + z * 0.35) * (1 - 0.5 * z / h) + amp * 0.35 * math.sin(2.3 * k * th + z) * (1 if z < h * 0.45 else 0.3)  # noqa: E731
    sh = lambda z: (sway[0] * z / h, sway[1] * z / h)  # noqa: E731
    m.lathe(key, prof, 28, (0, 0, z0), fr=fr, shift=sh, scale=scale)


def cloak(m, key, top_z, bot_z, half_top, half_bot, y0, rows=9, cols=13, fold=3.0, amp=0.5, flare=1.8, thick=0.3, sway=0.0, wrap=0.35):
    grid = []
    for i in range(rows):
        t = i / (rows - 1)
        z = lerp(top_z, bot_z, t)
        hw = lerp(half_top, half_bot, t)
        row = []
        for j in range(cols):
            u = j / (cols - 1) * 2 - 1
            x = u * hw + sway * t * t
            y = y0 + flare * t * t + amp * (0.15 + t) * math.sin(fold * PI * u + t * 1.3) - (u * u) * hw * wrap * (1 - 0.5 * t)
            row.append(Vector((x, y, z)))
        grid.append(row)
    m.cloth(key, grid, thick)


def jug(m, key, c, h, rot=(0, 0, 0), band="Trim"):
    with m.at(c, rx=rot[0], ry=rot[1], rz=rot[2]):
        m.lathe(key, [(0, 0), (h * 0.22, 0), (h * 0.34, h * 0.2), (h * 0.36, h * 0.45), (h * 0.24, h * 0.7), (h * 0.14, h * 0.82),
                      (h * 0.2, h * 0.92), (h * 0.21, h), (h * 0.12, h * 0.98), (h * 0.1, h * 0.84), (0, h * 0.84)], 14)
        m.torus(band, (0, 0, h * 0.46), h * 0.35, h * 0.025, 14, 4)
        m.torus(key, (h * 0.17, 0, h * 0.78), h * 0.19, h * 0.04, 8, 4, rot=(PI / 2, 0, 0))


def water_bearer(m, h=12.0):
    robe(m, "Wall", h * 0.2, h * 0.1, h * 0.58, k=10, amp=0.08, phase=0.5)
    m.lathe("Wall", [(h * 0.1, h * 0.58), (h * 0.105, h * 0.64), (h * 0.125, h * 0.72), (h * 0.11, h * 0.8), (h * 0.07, h * 0.84), (0, h * 0.85)], 14, scale=(1, 0.72, 1))
    m.torus("Wall", (0, 0, h * 0.6), h * 0.105, h * 0.018, 14, 4, scale=(1, 0.8, 1))
    head(m, "Wall", (0, -0.05, h * 0.935), h * 0.062, hair="Wall", yaw=0.2)
    m.sweep("Wall", [(0, 0.6, h * 0.97), (0.1, 1.2, h * 0.86), (0, 1.0, h * 0.72), (-0.1, 0.7, h * 0.62)], [h * 0.05, h * 0.045, h * 0.035, h * 0.02], 7)
    arm(m, "Wall", (-h * 0.12, 0, h * 0.79), (-h * 0.2, -0.4, h * 0.62), (-h * 0.11, -0.7, h * 0.56), h * 0.032)
    arm(m, "Wall", (h * 0.12, 0, h * 0.79), (h * 0.2, -0.5, h * 0.66), (h * 0.19, -0.9, h * 0.54), h * 0.032)
    jug(m, "Wall", (h * 0.185, -0.2, h * 0.5), 2.4, rot=(0, 0.9, 0))
    cloak(m, "Wall", h * 0.82, h * 0.1, h * 0.1, h * 0.2, h * 0.07, 8, 11, 3, 0.35, 1.3, 0.28, wrap=0.6)


def hero(m, h=14.0):
    for s in (-1, 1):
        m.sweep("Wall", [(s * 0.95, -0.1, 0.6), (s * 1.0, -0.1, 3.2), (s * 1.05, -0.2, 5.4)], [0.62, 0.7, 0.8], 7)
        m.sweep("Trim", [(s * 0.95, -0.15, 0.5), (s * 1.0, -0.1, 3.5)], [0.72, 0.78], 7)
        m.box("Wall", (s * 0.95, -0.7, 0.3), (1.3, 2.4, 0.6), bev=0.1)
    m.lathe("Wall", [(0, 5.0), (2.2, 5.0), (2.5, 5.6), (2.35, 6.6), (1.7, 7.0), (0, 7.0)], 16, fr=lambda th, z: 1 + 0.06 * math.sin(10 * th))
    for k in range(10):
        a = k / 10 * TAU
        m.box("Trim", (math.cos(a) * 2.35, math.sin(a) * 2.0, 6.0), (0.75, 0.3, 1.3), rz=a - PI / 2 * 0 + 0.0, rx=0.12, bev=0.04)
    m.lathe("Trim", [(1.7, 7.0), (1.95, 8.2), (2.1, 9.4), (1.8, 10.4), (0.9, 10.8)], 14, scale=(1, 0.72, 1))
    m.torus("Trim", (0, 0, 7.1), 1.85, 0.2, 14, 4, scale=(1, 0.78, 1))
    for s in (-1, 1):
        m.blob("Trim", (s * 2.35, 0, 10.2), (1.0, 0.9, 0.75), 4, 8)
    m.tube("Wall", (0, 0, 10.5), (0, 0, 11.3), 0.5, 0.45, 8)
    head(m, "Wall", (0, -0.05, 12.15), 0.95)
    m.lathe("Trim", [(1.08, 11.9), (1.1, 12.5), (0.9, 13.0), (0.5, 13.3), (0, 13.4)], 12, (0, 0, 0))
    m.box("Trim", (0, -0.9, 12.3), (0.3, 0.3, 0.8))
    m.sweep("Trim", [(0, -0.9, 13.2), (0, 0, 14.4), (0, 1.2, 14.0), (0, 2.0, 12.4)], [0.18, 0.4, 0.4, 0.2], 6, 2.2)
    arm(m, "Wall", (2.4, 0, 10.2), (3.7, -0.5, 11.7), (4.0, -0.6, 13.0), 0.55)
    m.sweep("Trim", [(4.0, -0.6, 12.0), (4.0, -0.6, 19.2)], [0.18, 0.1], 6, 0.4)
    m.box("Trim", (4.0, -0.6, 12.5), (2.2, 0.35, 0.35), bev=0.08)
    m.blob("Trim", (4.0, -0.6, 11.7), (0.4, 0.4, 0.4), 3, 6)
    m.beam("Trim", (4.0, -0.6, 12.6), (4.0, -0.6, 19.6), 0.7, 0.18, up=(0, 1, 0), taper=0.35)
    arm(m, "Wall", (-2.4, 0, 10.2), (-3.0, -0.3, 8.6), (-2.9, -1.0, 7.7), 0.55)
    m.lathe("Trim", [(0, 0.55), (0.7, 0.65), (1.6, 0.2), (2.4, 0.0), (2.5, -0.25), (2.3, -0.25)], 18, (-3.4, -1.3, 8.4), rot=(PI / 2, 0, 0))
    m.torus("Trim", (-3.4, -1.55, 8.4), 2.4, 0.16, 18, 4, rot=(PI / 2, 0, 0))
    cloak(m, "Wall", 10.8, 0.6, 2.4, 3.8, 1.5, 10, 13, 3, 0.6, 2.2, 0.3, wrap=0.45)


def goddess(m, h=15.0):
    robe(m, "Wall", h * 0.22, h * 0.09, h * 0.6, k=12, amp=0.1, phase=0.2)
    m.lathe("Wall", [(h * 0.09, h * 0.6), (h * 0.1, h * 0.66), (h * 0.12, h * 0.74), (h * 0.1, h * 0.8), (h * 0.06, h * 0.84), (0, h * 0.85)], 14, scale=(1, 0.7, 1))
    m.torus("Wall", (0, 0, h * 0.62), h * 0.1, h * 0.016, 14, 4, scale=(1, 0.8, 1))
    head(m, "Wall", (0, -0.05, h * 0.935), h * 0.062, hair="Wall", yaw=-0.1, tilt=0.12)
    for s in (-1, 1):
        m.sweep("Wall", [(s * 0.8, 0.6, h * 0.96), (s * 1.4, 1.5, h * 0.84), (s * 1.9, 1.9, h * 0.68), (s * 1.5, 1.7, h * 0.52)], [0.5, 0.42, 0.32, 0.12], 7)
        arm(m, "Wall", (s * h * 0.115, 0, h * 0.8), (s * h * 0.2, -0.6, h * 0.9), (s * h * 0.16, -0.9, h * 1.02), 0.45)
        m.sweep("Wall", [(s * h * 0.12, 0, h * 0.8), (s * h * 0.22, -0.2, h * 0.7), (s * h * 0.3, 0.2, h * 0.52)], [0.7, 0.9, 1.1], 7)
    m.torus("Trim", (0, -1.0, h * 1.02), 1.0, 0.16, 14, 4, rot=(PI / 2, 0, 0), scale=(1.0, 1.0, 0.55))
    m.blob("Glow", (0, -1.0, h * 1.02 + 0.1), (0.62, 0.5, 0.62), 4, 8)
    m.torus("Trim", (0, 0.9, h * 0.935), 2.1, 0.12, 20, 4, rot=(PI / 2, 0, 0))
    for k in range(14):
        a = k / 14 * TAU
        m.cone("Trim", (math.cos(a) * 2.2, 0.9, h * 0.935 + math.sin(a) * 2.2), 0.1, 0.7, 5, rot=_rot_to((math.cos(a), 0, math.sin(a))))
    m.torus("Trim", (0, 0, h * 0.6), h * 0.11, 0.2, 14, 5, scale=(1, 0.8, 1))
    cloak(m, "Wall", h * 0.82, h * 0.06, h * 0.1, h * 0.3, h * 0.07, 10, 15, 4, 0.5, 2.0, 0.28, wrap=0.55)
    m.sweep("Wall", [(h * 0.1, -0.7, h * 0.74), (h * 0.04, -1.0, h * 0.5), (-h * 0.03, -0.9, h * 0.3), (-h * 0.02, -1.0, h * 0.1)], [0.22, 0.2, 0.2, 0.15], 6, 2.5)


def titan(m):
    R = m.rng
    m.col(Stone=(132, 128, 120), Accent=(84, 114, 56), Glow=(120, 220, 255))
    for i, (x, y, s) in enumerate(((-10, -12, 3.0), (3, -14, 2.2), (14, -6, 3.2), (-14, 4, 2.6), (9, 12, 3.0), (-3, 14, 2.4))):
        m.rock("Stone", (x, y, s * 0.3), (s * 1.3, s, s * 0.8), i + 3, 0.4, 2)
    for i, (x, y, z, s) in enumerate(((-9.5, -12, 2.6, 1.6), (13.5, -6, 2.9, 1.8), (-13, 4, 2.4, 1.4), (8.7, 12, 2.8, 1.6))):
        m.rock("Accent", (x, y, z), (s, s * 0.9, s * 0.4), i + 11, 0.3, 1)
    def B(c, r, seed=0, rough=0.1, lat=7, lon=12):  # noqa: E306
        m.blob("Stone", c, r, lat, lon, rough=rough, seed=seed)
    B((0, 1.5, 15), (7.2, 5.8, 5.2), 1)
    B((0, 0, 24), (7.4, 5.8, 8.8), 2)
    B((0, -2.4, 26), (5.8, 3.0, 5.4), 3, 0.06)
    m.torus("Stone", (0, 0, 19.5), 6.4, 0.9, 20, 5, scale=(1, 0.8, 1))
    for s in (-1, 1):
        B((s * 3.2, -4.2, 27), (3.0, 1.5, 2.4), 4, 0.06, 5, 9)
        B((s * 8.7, 0, 30.5), (3.8, 3.6, 3.5), 5 + s)
    m.sweep("Stone", [(0, -0.5, 30), (0, -1.5, 33), (0, -2.2, 34.5)], [2.8, 2.5, 2.2], 10)
    B((0, -2.5, 36.6), (3.5, 3.6, 4.2), 7, 0.07, 7, 12)
    B((0, -4.7, 33.4), (3.0, 2.0, 3.0), 8, 0.14, 6, 10)
    for k in range(7):
        m.cone("Stone", (-2.4 + k * 0.8, -5.8, 32.6 - abs(k - 3) * 0.5), 0.55, 2.2, 5, rot=(PI, 0, 0))
    m.box("Stone", (0, -5.6, 37.8), (7.4, 1.6, 1.3), bev=0.2)
    m.box("Stone", (0, -6.3, 36.2), (1.3, 1.5, 2.4), taper=(0.7, 0.6), bev=0.15)
    for s in (-1, 1):
        m.blob("Glow", (s * 1.4, -6.0, 37.0), (0.55, 0.25, 0.3), 3, 6)
        m.cone("Stone", (s * 3.0, -1.0, 40.0), 0.9, 4.8, 6, rot=(0, s * 0.5, 0))
    B((0, 2.8, 36.5), (4.2, 3.2, 4.4), 9, 0.12)
    for k in range(5):
        m.cone("Stone", (-2.8 + k * 1.4, 0, 40.2 + (2 - abs(k - 2)) * 0.3), 0.8, 2.0, 5)
    # jambes : gauche avancee, droite au sol
    m.sweep("Stone", [(-4.2, 1.0, 15.5), (-4.6, -3.5, 14.8), (-4.8, -8.0, 12.2)], [3.8, 3.5, 3.0], 10)
    B((-4.8, -8.2, 12.2), (3.1, 3.1, 3.1), 12, 0.06, 5, 9)
    m.sweep("Stone", [(-4.8, -8.2, 12.2), (-4.8, -9.0, 6.0), (-4.8, -9.2, 2.0)], [3.0, 2.6, 2.4], 10)
    B((-4.8, -10.5, 1.4), (3.2, 5.2, 1.5), 13, 0.08, 4, 9)
    m.sweep("Stone", [(4.2, 2.0, 15.0), (4.6, -0.5, 8.0), (4.8, -1.5, 2.8)], [3.8, 3.4, 3.0], 10)
    B((4.8, -1.8, 2.6), (3.0, 3.0, 2.6), 14, 0.06, 4, 9)
    m.sweep("Stone", [(4.8, -1.8, 2.6), (4.8, 4.0, 2.0), (4.8, 10.0, 1.6)], [2.6, 2.4, 2.0], 10)
    B((4.8, 11.0, 1.2), (2.2, 3.2, 1.2), 15, 0.08, 4, 9)
    # bras : gauche pose sur le genou, droit sur la lame plantee
    arm(m, "Stone", (-8.7, 0, 29.5), (-10.0, -4.0, 22.0), (-6.0, -8.0, 15.4), 3.0)
    B((-5.4, -8.6, 14.4), (2.8, 2.6, 2.2), 16, 0.1, 5, 9)
    arm(m, "Stone", (8.7, 0, 29.5), (11.8, -4.5, 22.0), (11.0, -9.4, 17.0), 3.0)
    B((11.0, -9.8, 16.2), (2.4, 2.4, 2.2), 17, 0.1, 5, 9)
    m.beam("Stone", (11.0, -9.8, 28.0), (11.0, -9.8, 0.0), 3.2, 1.2, up=(0, 1, 0), taper=1.0, bev=0.2)
    m.box("Stone", (11.0, -9.8, 17.8), (10.0, 1.6, 1.4), bev=0.2)
    m.box("Stone", (11.0, -9.8, 29.0), (1.4, 1.4, 2.4), bev=0.2)
    m.blob("Stone", (11.0, -9.8, 30.6), (1.3, 1.3, 1.3), 4, 8)
    for z in (6, 10, 14, 22):
        m.box("Glow", (11.0, -10.45, z), (0.5, 0.12, 1.4))
    for z in (21, 24, 27):
        m.box("Glow", (0, -5.35, z), (0.4, 0.12, 1.5), rx=0.0)
    cloak(m, "Stone", 20.5, 0.8, 5.5, 7.0, 7.2, 10, 15, 3, 0.8, 3.0, 0.9, wrap=0.2)
    for k in range(7):
        a = k / 7 * PI
        m.beam("Stone", (-7 + k * 2.3, -5.0, 19.2), (-7 + k * 2.3 + 0.4, -5.4, 14.3), 1.2, 0.5, up=(0, 1, 0), taper=0.8)


def lion(m):
    m.col(Wall=(204, 190, 160), Accent=(84, 112, 56))
    B = lambda c, r, s=0, ro=0.0, la=5, lo=10: m.blob("Wall", c, r, la, lo, rough=ro, seed=s)  # noqa: E731
    B((0, 3.4, 3.1), (2.3, 3.2, 2.6), 1, 0.05)
    B((0, 0.4, 4.0), (2.4, 3.0, 3.1), 2, 0.05)
    for s in (-1, 1):
        B((s * 2.2, 3.8, 2.0), (1.0, 2.4, 1.8), 3)
        m.sweep("Wall", [(s * 1.1, -1.2, 3.4), (s * 1.2, -3.0, 1.4), (s * 1.2, -4.4, 0.5)], [0.9, 0.8, 0.7], 8)
        B((s * 1.2, -4.8, 0.45), (0.9, 1.3, 0.5), 4)
        for k in (-1, 0, 1):
            m.cone("Wall", (s * 1.2 + k * 0.38, -5.9, 0.3), 0.14, 0.4, 4, rot=(PI / 2, 0, 0))
        B((s * 2.2, 5.6, 0.45), (0.9, 1.5, 0.5), 5)
    m.sweep("Wall", [(0, 5.8, 1.0), (0, 7.4, 1.0), (1.2, 8.4, 2.4), (0.2, 8.2, 4.2)], [0.34, 0.3, 0.28, 0.25], 6)
    B((0.2, 8.2, 4.5), (0.5, 0.6, 0.7), 6)
    m.sweep("Wall", [(0, -2.2, 5.4), (0, -3.0, 6.6), (0, -3.4, 7.2)], [1.4, 1.3, 1.2], 8)
    B((0, -3.6, 7.5), (1.35, 1.5, 1.4), 7)
    m.box("Wall", (0, -4.9, 6.9), (1.0, 1.2, 0.9), taper=0.85, bev=0.08)
    m.box("Wall", (0, -5.35, 7.35), (0.34, 0.5, 0.3))
    m.box("Wall", (0, -4.4, 7.8), (1.6, 0.4, 0.3))
    for k in range(18):
        a = k / 18 * TAU
        d = Vector((math.cos(a) * 1.0, 0.0, math.sin(a) * 1.0))
        base = Vector((0, -3.2, 7.2)) + d * 1.5
        m.cone("Wall", base, 0.55, 1.5, 5, rot=_rot_to(d + Vector((0, 0.55, 0))))
    for k in range(10):
        m.cone("Wall", (math.cos(k * 0.6 + 3.5) * 1.1, -2.2 + k * 0.1, 4.8 - k * 0.35), 0.5, 1.4, 5, rot=_rot_to((math.cos(k * 0.6 + 3.5), 0.2, -0.3)))
    for s in (-1, 1):
        B((s * 1.0, -3.4, 8.6), (0.35, 0.3, 0.4), 8)
    m.rock("Accent", (1.8, 3.0, 5.4), (1.0, 0.8, 0.3), 3, 0.25, 1)


def cavalier(m):
    m.col(Wall=(208, 200, 180), Trim=(150, 110, 60), Accent=(84, 112, 56))
    B = lambda c, r, s=0, ro=0.0, la=5, lo=10: m.blob("Wall", c, r, la, lo, rough=ro, seed=s)  # noqa: E731
    B((0, 2.8, 6.6), (2.3, 3.4, 2.6), 1, 0.03)
    B((0, -2.2, 7.0), (2.4, 3.3, 3.0), 2, 0.03)
    m.sweep("Wall", [(0, -3.0, 8.4), (0, -4.6, 10.8), (0, -5.4, 12.8)], [2.0, 1.5, 1.1], 9)
    B((0, -6.4, 13.6), (1.0, 2.0, 1.2), 3)
    B((0, -7.8, 12.8), (0.8, 1.0, 0.8), 4)
    for s in (-1, 1):
        m.cone("Wall", (s * 0.5, -5.4, 14.6), 0.3, 1.0, 5)
    for k in range(7):
        m.cone("Wall", (0.25, -3.5 - k * 0.3, 11.6 - k * 0.1 + 0.2 * k), 0.4, 1.7, 5, rot=(0, 1.2, 0))
    m.sweep("Wall", [(0, 5.8, 8.2), (0, 7.4, 6.2), (0.5, 8.0, 3.0), (0, 8.4, 1.4)], [0.5, 0.6, 0.45, 0.2], 7)
    for sx, y, up in ((-1, -3.0, 0), (1, -2.6, 1), (-1, 4.0, 0), (1, 4.0, 0)):
        top = Vector((sx * 1.2, y, 5.6))
        if up:
            m.sweep("Wall", [top, (sx * 1.3, y - 2.0, 5.0), (sx * 1.4, y - 3.0, 3.3)], [0.8, 0.55, 0.42], 8)
            B((sx * 1.4, y - 3.4, 3.1), (0.5, 0.6, 0.4), 5, 0, 3, 6)
        else:
            m.sweep("Wall", [top, (sx * 1.25, y + 0.3, 3.0), (sx * 1.3, y, 0.8)], [0.8, 0.5, 0.42], 8)
            B((sx * 1.3, y - 0.2, 0.45), (0.7, 0.9, 0.45), 6, 0, 3, 6)
    # cavalier
    B((0, 0.4, 10.0), (1.1, 0.9, 1.7), 7, 0.0)
    B((0, 0.3, 11.5), (1.7, 1.2, 1.4), 8, 0.0)
    m.sweep("Wall", [(-0.9, 0.3, 8.6), (-1.7, -0.9, 6.6), (-1.8, -1.0, 4.6)], [0.75, 0.6, 0.45], 7)
    m.sweep("Wall", [(0.9, 0.3, 8.6), (1.7, -0.9, 6.6), (1.8, -1.0, 4.6)], [0.75, 0.6, 0.45], 7)
    head(m, "Wall", (0, 0.2, 13.7), 0.85)
    m.lathe("Trim", [(0.95, 13.3), (0.98, 14.0), (0.8, 14.6), (0.4, 14.9), (0, 15.0)], 12, (0, 0.2, 0))
    m.sweep("Trim", [(0, -0.2, 14.9), (0, 0.6, 15.8), (0, 1.8, 14.4)], [0.16, 0.32, 0.16], 6, 2.0)
    arm(m, "Wall", (-1.5, 0.3, 12.0), (-2.0, -0.5, 10.4), (-1.0, -1.6, 10.2), 0.45)
    arm(m, "Wall", (1.5, 0.3, 12.0), (2.2, -0.6, 11.4), (2.3, -1.7, 11.6), 0.45)
    m.beam("Trim", (2.3, 3.4, 8.6), (2.3, -7.0, 14.6), 0.34, 0.34, taper=0.7)
    m.cone("Trim", (2.3, -7.0, 14.6), 0.5, 1.8, 6, rot=_rot_to((0, -10.4, 6.0)))
    m.box("Trim", (0, 0.4, 8.45), (3.0, 3.2, 0.4), bev=0.1)
    cloak(m, "Wall", 12.6, 5.2, 1.4, 2.2, 1.6, 8, 11, 2.5, 0.5, 2.6, 0.28, wrap=0.3)
    m.sweep("Trim", [(0, -4.0, 11.2), (-1.0, -2.0, 8.4), (-1.5, 0.4, 8.4)], [0.12, 0.12, 0.12], 5)


@model("fontaine_dragon", "fontaines", VILLE + ["jungle", "volcan_actif"], "Fontaine de place : bassin rond, ile rocheuse et dragon enroule crachant l'eau (ecailles, epines, ailes), jets et gargouilles.")
def fontaine_dragon(m):
    m.col(Accent=(90, 120, 62), Wall=(170, 160, 140), Trim=(150, 108, 58), Wood=(118, 90, 60))
    m.lathe("Stone", [(0, 0), (20, 0), (20, 1.0), (19, 1.0), (19, 2.0), (0, 2.0)], 24)
    m.lathe("Stone", [(0, 2.0), (17.0, 2.0), (17.4, 5.0), (18.4, 5.8), (18.4, 6.6), (15.8, 6.6), (15.8, 6.2), (16.4, 5.6), (16.0, 3.4), (0, 3.4)], 28, fr=scallop(14, 0.012, 5.5))
    water_disc(m, 16.0, 5.7, 0.4)
    for k in range(10):
        a = k / 10 * TAU
        m.box("Wall", (math.cos(a) * 17.2, math.sin(a) * 17.2, 6.8), (1.0, 1.5, 0.4), rz=a, bev=0.05)
        if k % 2 == 0:
            m.blob("Wall", (math.cos(a) * 17.4, math.sin(a) * 17.4, 7.5), (0.9, 0.9, 0.9), 4, 7)
    for i in range(7):
        a = i / 7 * TAU + 0.2
        m.rock("Stone", (math.cos(a) * 5.0, math.sin(a) * 5.0, 4.4), (3.2, 3.2, 3.0), i, 0.4, 2)
    m.rock("Stone", (0, 0, 6.0), (6.2, 6.0, 4.8), 9, 0.35, 2)
    m.rock("Stone", (-0.5, 0.4, 9.5), (4.4, 4.2, 3.2), 11, 0.35, 2)
    moss_patches(m, [(math.cos(a) * 5.2, math.sin(a) * 5.2, 7.2) for a in (0.5, 2.2, 3.8, 5.3)], 1.5, 5)
    # corps du dragon : spirale ascendante
    pts, rad = [], []
    N = 34
    for i in range(N + 1):
        t = i / N
        a = -0.6 + t * 4.4 * PI * 0.8
        rr = lerp(5.6, 2.2, t) + (0.7 * math.sin(t * 22))
        pts.append(Vector((math.cos(a) * rr, math.sin(a) * rr, 9.5 + t * 8.5 + 0.6 * math.sin(t * 15))))
        rad.append(lerp(1.7, 0.7, t) * (0.9 + 0.1 * math.sin(t * 40)) * (0.6 + 0.4 * smooth(0, 0.08, t)))
    m.sweep("Wall", pts, rad, 10)
    for i in range(1, N, 2):
        p = pts[i]
        tg = (pts[i + 1] - pts[i - 1]).normalized()
        out = Vector((p.x, p.y, 0)).normalized()
        up = tg.cross(out).normalized()
        m.cone("Trim", p + up * rad[i] * 0.85, rad[i] * 0.45, rad[i] * 1.5, 5, rot=_rot_to(up))
        m.box("Stone", p + out * rad[i] * 0.2 - up * rad[i] * 0.7, (rad[i] * 1.6, rad[i] * 1.6, rad[i] * 0.55), rz=math.atan2(tg.y, tg.x))
    tail = [pts[0] + Vector((0, 0, 0)), Vector((6.8, -1.0, 7.4)), Vector((9.0, 2.0, 6.4)), Vector((10.5, 5.5, 7.0))]
    m.sweep("Wall", [pts[0], pts[0] + Vector((1.5, -1.0, -1.0)), Vector((8.0, -1.0, 7.0)), Vector((11.0, 3.0, 6.2)), Vector((12.5, 7.0, 7.6))], [1.5, 1.3, 1.0, 0.6, 0.15], 9)
    for k in range(3):
        m.cone("Trim", (9.0 + k * 1.0, 1.5 + k * 1.8, 7.2), 0.3, 1.1, 5, rot=(0, 0, 0))
    # tete
    hp = pts[-1]
    tg = (pts[-1] - pts[-2]).normalized()
    head_c = hp + tg * 1.5 + Vector((0, 0, 0.6))
    ang = math.atan2(-hp.y, -hp.x) * 0 + math.atan2(tg.y, tg.x) - PI / 2
    with m.at(head_c, rz=ang, rx=-0.0):
        m.blob("Wall", (0, 0, 0), (1.5, 2.0, 1.2), 5, 10)
        m.box("Wall", (0, -2.2, -0.2), (1.5, 2.6, 0.9), taper=(0.8, 0.8), bev=0.1)
        m.box("Wall", (0, -2.0, -1.1), (1.4, 2.4, 0.5), rx=0.25, bev=0.05)
        for s in (-1, 1):
            m.cone("Trim", (s * 0.8, 0.8, 0.7), 0.3, 2.8, 5, rot=(-1.0, s * 0.25, 0))
            m.blob("Trim", (s * 1.0, -0.9, 0.55), (0.22, 0.3, 0.2), 3, 6)
            m.cone("Wall", (s * 1.3, 0.3, 0.1), 0.2, 1.2, 4, rot=(PI / 2, s * 1.3, 0))
        for k in range(6):
            m.cone("Trim", (-0.6 + k * 0.24, -3.2, -0.65), 0.1, 0.35, 4, rot=(PI, 0, 0))
        for k in range(5):
            m.cone("Trim", (0, 0.6 + k * 0.6, 0.9 - k * 0.05), 0.35, 1.0, 5)
        m.sweep("Glass", [(0, -3.4, -0.7), (0, -5.0, -1.0), (0, -7.0, -3.2), (0, -8.6, -7.6)], [0.4, 0.35, 0.3, 0.3], 7)
    # ailes
    for s in (-1, 1):
        base = pts[N - 8]
        fingers = []
        for f in range(4):
            fa = 0.2 + f * 0.42
            tipv = base + Vector((s * math.cos(fa) * 8.0, math.sin(fa) * 3.0 - 1, 3.0 + math.sin(fa) * 5.5))
            fingers.append(tipv)
            m.sweep("Wall", [base, base.lerp(tipv, 0.5) + Vector((0, 0, 0.8)), tipv], [0.38, 0.28, 0.1], 6)
        grid = []
        for r in range(2):
            grid.append([base.lerp(f_, 0.97 - 0.5 * r) if r == 0 else base.lerp(f_, 0.45) for f_ in fingers])
        m.cloth("Roof", [[base.lerp(f_, 0.97) for f_ in fingers], [base.lerp(f_, 0.4) for f_ in fingers]], 0.12)
    for k in range(4):
        a = k / 4 * TAU + 0.8
        d = Vector((math.cos(a), math.sin(a), 0))
        stream(m, d * 17.0 + Vector((0, 0, 6.0)), d * 15.0 + Vector((0, 0, 5.8)), 0.2, 0.2, 3)
    stream(m, Vector((0, 0, 0)) + head_c + Vector((0, 0, -9)) * 0 + Vector((0, 0, 0)), Vector((head_c.x * 1.1, head_c.y * 1.1, 5.8)), 0.0, 0.01, 2) if False else None


# ----------------------------------------------------------------------------------------------


@model("abreuvoir", "fontaines", TEMPERE + ["steppe", "savane", "toundra", "taiga"], "Abreuvoir de pierre monobloc avec bec verseur de fer, barre d'attache, bloc de montee et paille.")
def abreuvoir(m):
    m.col(Accent=(176, 150, 84), Trim=(54, 56, 62))
    m.box("Stone", (0, 0, 1.0), (9.6, 3.4, 2.0), bev=0.25)
    m.box("Stone", (0, 0, 2.35), (10.2, 4.0, 0.7), bev=0.2)
    m.box("Glass", (0, 0, 2.65), (8.4, 2.2, 0.3))
    for sx in (-1, 1):
        m.box("Stone", (sx * 3.6, 0, 0.35), (1.8, 4.2, 0.7), bev=0.1)
    m.box("Stone", (0, 3.2, 3.2), (1.6, 1.4, 5.0), bev=0.15)
    m.box("Stone", (0, 2.9, 5.8), (2.2, 2.0, 0.7), bev=0.15)
    m.sweep("Trim", [(0, 3.0, 5.0), (0, 1.8, 5.0), (0, 1.0, 4.4), (0, 0.8, 3.0)], [0.35, 0.35, 0.3, 0.3], 7)
    m.sweep("Glass", [(0, 0.8, 3.0), (0, 0.8, 2.7)], [0.18, 0.2], 5)
    for sx in (-1, 1):
        m.beam("Wood", (sx * 5.6, -1.8, 0), (sx * 5.6, -1.8, 4.6), 0.7, 0.7, bev=0.1)
        m.sweep("Trim", [(sx * 5.6, -1.8, 4.9), (sx * 5.6, -2.3, 4.9)], [0.35, 0.35], 6)
    m.beam("Wood", (-5.6, -1.8, 4.2), (5.6, -1.8, 4.2), 0.6, 0.6, bev=0.08)
    for k in range(4):
        m.torus("Trim", (-3.0 + k * 2.0, -1.8, 4.2), 0.42, 0.07, 8, 4, rot=(0, PI / 2, 0))
    for k in range(3):
        m.box("Stone", (6.8 + 0.3 * k, -0.4 + 0.0, 0.5 + k * 0.5), (2.2 - k * 0.5, 2.8, 0.9), bev=0.1)
    for i in range(14):
        a = m.rng.uniform(0, TAU)
        m.beam("Accent", (-8 + m.rng.uniform(-1, 1), -4.0 + math.sin(a), 0.2), (-8 + math.cos(a) * 1.4, -4.0 + math.sin(a) * 1.4, 0.7 + m.rng.uniform(0, 0.4)), 0.12, 0.08)


@model("fontaine_bassin_jets", "fontaines", VILLE, "Bassin rectangulaire a margelle, vingt jets paraboliques et quatre poteaux a boules, gradins d'angle.")
def fontaine_jets(m):
    m.col(Wall=(224, 218, 200), Accent=(86, 112, 58))
    m.box("Stone", (0, 0, 0.6), (24, 15, 1.2), bev=0.2)
    for sx, sy, w, d in ((0, -6.2, 21, 1.8), (0, 6.2, 21, 1.8), (-9.6, 0, 1.8, 10.5), (9.6, 0, 1.8, 10.5)):
        m.box("Stone", (sx, sy, 2.2), (w, d, 2.0), bev=0.15)
        m.box("Wall", (sx, sy, 3.4), (w + 0.6, d + 0.6, 0.5), bev=0.1)
    m.box("Stone", (0, 0, 1.5), (18, 11, 0.6))
    m.box("Glass", (0, 0, 2.5), (17.6, 11.2, 0.45))
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Stone", (sx * 11.2, sy * 7.2, 2.4), (2.6, 2.6, 4.8), bev=0.18)
            m.box("Wall", (sx * 11.2, sy * 7.2, 5.1), (3.2, 3.2, 0.6), bev=0.12)
            m.lathe("Wall", [(0, 5.4), (1.0, 5.4), (0.8, 6.0), (1.1, 6.8), (0.9, 7.4), (0, 7.8)], 10, (sx * 11.2, sy * 7.2, 0))
    for i, x in enumerate(range(-7, 8, 2)):
        for y, hgt in ((-2.4, 6.0), (2.4, 6.0), (0, 8.0)):
            if y == 0 and i % 2:
                continue
            h2 = hgt - abs(x) * 0.12
            stream(m, (x, y, 2.5 + h2), (x, y + (1.6 if y <= 0 else -1.6), 2.6), 0.0, 0.1, 9, 4)
            m.sweep("Glass", [(x, y, 2.4), (x, y, 2.4 + h2)], [0.15, 0.07], 5)
    for sx in (-1, 1):
        for k in range(4):
            m.box("Stone", (sx * (12.0 + k * 0.0), 0, 0.25 + k * 0.0), (1.0, 1.0, 0.5)) if False else None
    for k in range(3):
        m.box("Stone", (0, -9.5 - k * 0.6, 0.35 + (2 - k) * 0.0 + 0.0), (8.0 + k * 3, 1.0, 0.7 - k * 0.2), bev=0.1)
    moss_patches(m, [(-6, -7.2, 3.8), (8, 7.0, 3.9), (-10.8, 0.5, 3.9)], 0.8, 8)


# ----------------------------------------------------------------------------------------------
# Puits
# ----------------------------------------------------------------------------------------------

def bucket(m, c, h=1.6, r=0.9):
    m.lathe("Wood", [(r * 0.8, 0), (r, h * 0.5), (r * 1.08, h), (r * 0.95, h), (r * 0.72, 0.15)], 12, c, closed=False)
    for z in (0.25, 0.75):
        m.lathe("Trim", [(r * (0.84 + 0.24 * z) - 0.04, h * z - 0.06), (r * (0.84 + 0.24 * z) + 0.07, h * z - 0.06), (r * (0.84 + 0.24 * z) + 0.07, h * z + 0.06), (r * (0.84 + 0.24 * z) - 0.04, h * z + 0.06)], 12, c, closed=True)
    m.torus("Trim", Vector(c) + Vector((0, 0, h)), r * 1.0, 0.05, 12, 4, rot=(PI / 2, 0, 0), scale=(1, 1, 0.9))


@model("puits_pierre", "puits", VILLE, "Puits en blocs de pierre appareilles, margelle, deux poteaux, poulie, corde et seau ; mousse (Accent).")
def puits_pierre(m):
    m.col(Accent=(86, 112, 56), Wall=(200, 190, 166))
    block_ring(m, "Stone", 3.6, 1.5, 0.0, 4, 0.95, 14, seed=3)
    m.lathe("Wall", [(2.7, 3.8), (4.7, 3.8), (4.8, 4.1), (4.6, 4.45), (2.8, 4.45), (2.7, 4.2)], 20, closed=True, fr=lambda th, z: 1 + 0.012 * math.cos(14 * th))
    m.lathe("Stone", [(2.9, 0.1), (2.9, 3.8)], 16, cap=False)
    m.lathe("Glass", [(0, 0.9), (2.8, 0.9), (2.8, 1.15), (1.4, 1.2), (0, 1.15)], 14)
    for sx in (-1, 1):
        m.box("Stone", (sx * 5.4, 0, 0.5), (2.0, 2.0, 1.0), bev=0.12)
        m.beam("Wood", (sx * 5.4, 0, 0.9), (sx * 5.4, 0, 11.4), 0.9, 0.9, bev=0.1)
        m.beam("Wood", (sx * 5.4, 0, 8.0), (sx * 3.6, 0, 11.0), 0.5, 0.5, bev=0.06)
    m.beam("Wood", (-6.2, 0, 11.3), (6.2, 0, 11.3), 1.0, 1.0, bev=0.1)
    m.studs("Trim", [(-5.4, -0.55, 11.3), (5.4, -0.55, 11.3), (-5.4, -0.55, 8.0), (5.4, -0.55, 8.0)], 0.16)
    m.torus("Trim", (0, 0, 10.2), 0.7, 0.12, 12, 4, rot=(PI / 2, 0, 0))
    m.lathe("Trim", [(0.25, -0.35), (0.5, -0.2), (0.5, 0.2), (0.25, 0.35)], 10, (0, 0, 10.2), rot=(PI / 2, 0, 0))
    m.beam("Trim", (0, 0, 10.9), (0, 0, 11.3), 0.25, 0.25)
    m.sweep("Wood", [(0.62, 0, 10.2), (0.64, 0, 8.0), (0.7, 0, 5.4), (0.7, 0, 4.2)], [0.13] * 4, 5)
    m.sweep("Wood", [(-0.62, 0, 10.2), (-0.8, 0, 11.0), (-2.0, 0, 11.0)], [0.13] * 3, 5)
    bucket(m, (0.7, 0, 3.6))
    moss_patches(m, [(3.0, -3.6, 3.7), (-4.2, 1.8, 3.6), (0.5, -4.5, 0.5)], 0.7, 2)


@model("puits_bois", "puits", TEMPERE + ["taiga", "toundra", "foret_givree", "steppe", "marais_tempere"], "Puits a caisson de rondins entrecroises, treuil a manivelle, seau cercle de fer, couvercle de planches.")
def puits_bois(m):
    m.col(Accent=(82, 110, 52))
    for i in range(7):
        z = 0.5 + i * 0.95
        ln = 6.6 - (0.0)
        for s in (-1, 1):
            m.sweep("Wood", [(-ln / 2, s * 2.5, z), (ln / 2, s * 2.5, z)], [0.5] * 2, 8) if i % 2 == 0 else m.sweep("Wood", [(s * 2.5, -ln / 2, z), (s * 2.5, ln / 2, z)], [0.5] * 2, 8)
            for e in (-1, 1):
                a = (e * ln / 2, s * 2.5, z) if i % 2 == 0 else (s * 2.5, e * ln / 2, z)
                m.torus("Wood", a, 0.0, 0.0, 4, 3) if False else None
    m.box("Glass", (0, 0, 1.6), (4.2, 4.2, 0.3))
    for sx in (-1, 1):
        m.beam("Wood", (sx * 3.8, 0.0, 0), (sx * 1.6, 0, 11.0), 0.8, 0.8, bev=0.08)
        m.beam("Wood", (sx * 3.8, -0.6, 0), (sx * 1.6, -0.6, 11.0), 0.5, 0.5)
        m.beam("Wood", (sx * 3.8, 0.6, 0), (sx * 1.6, 0.6, 11.0), 0.5, 0.5)
    m.beam("Wood", (-2.2, 0, 11.0), (2.2, 0, 11.0), 0.9, 0.9, bev=0.08)
    m.beam("Wood", (-3.0, 0, 5.0), (3.0, 0, 5.0), 0.5, 0.5)
    m.tube("Wood", (-3.9, 0, 8.0), (3.9, 0, 8.0), 0.55, 0.55, 10)
    for k in range(6):
        m.torus("Wood", (-1.0 + k * 0.4, 0, 8.0), 0.62, 0.1, 10, 4, rot=(0, PI / 2, 0))
    m.sweep("Trim", [(4.4, 0, 8.0), (4.4, 0, 8.0)], [0.2, 0.2], 6) if False else None
    m.beam("Trim", (3.9, 0, 8.0), (4.6, 0, 8.0), 0.3, 0.3)
    m.beam("Trim", (4.6, 0, 8.0), (4.6, -1.8, 8.0), 0.3, 0.3)
    m.tube("Wood", (4.6, -1.8, 8.0), (4.6, -3.0, 8.0), 0.3, 0.3, 6)
    m.sweep("Wood", [(0.2, 0, 7.4), (0.2, 0, 5.0), (0.3, 0, 3.8)], [0.12] * 3, 5)
    bucket(m, (0.3, 0, 3.0))
    for k in range(4):
        m.box("Wood", (-3.6 + k * 1.2, -4.6, 0.25), (1.1, 3.0, 0.35), rz=0.05 * (k - 1.5), bev=0.04)
    for p in ((-3.6, -1.4), (3.3, 2.4), (0.4, -3.4)):
        m.rock("Stone", (p[0] * 1.5, p[1] * 1.5 - 1, 0.3), (1.2, 1.0, 0.6), int(p[0] * 7), 0.3, 1)
    moss_patches(m, [(2.5, -2.6, 6.9), (-2.5, 2.6, 3.3), (2.6, 1.0, 5.0)], 0.5, 3)
    m.studs("Trim", [(sx * 3.8, -0.9, 3.0 + k) for sx in (-1, 1) for k in range(3)], 0.12)


@model("puits_couvert", "puits", VILLE, "Puits a toit hexagonal en bardeaux sur six poteaux, margelle de pierre, treuil, chaine et seau, lanterne.")
def puits_couvert(m):
    m.col(Roof=(112, 70, 58), Accent=(86, 112, 56))
    block_ring(m, "Stone", 3.9, 1.5, 0.0, 4, 0.9, 16, seed=7)
    m.lathe("Stone", [(3.1, 3.6), (5.0, 3.6), (5.1, 3.9), (4.9, 4.2), (3.2, 4.2), (3.1, 3.9)], 16, closed=True)
    m.lathe("Glass", [(0, 1.0), (3.1, 1.0), (3.1, 1.25), (0, 1.3)], 14)
    for k in range(6):
        a = k / 6 * TAU
        p = Vector((math.cos(a) * 4.4, math.sin(a) * 4.4, 0))
        m.beam("Wood", p + Vector((0, 0, 4.1)), p + Vector((0, 0, 11.0)), 0.8, 0.8, bev=0.08)
        m.beam("Wood", p + Vector((0, 0, 4.1)), p + Vector((0, 0, 4.9)), 1.1, 1.1, bev=0.08)
        a2 = a + TAU / 12
        q = Vector((math.cos(a + TAU / 6) * 4.4, math.sin(a + TAU / 6) * 4.4, 0))
        m.beam("Wood", p + Vector((0, 0, 10.4)), q + Vector((0, 0, 10.4)), 0.6, 0.7, bev=0.06)
        m.beam("Wood", p + Vector((0, 0, 9.0)), (p + q) / 2 + Vector((0, 0, 10.4)), 0.4, 0.4)
    m.lathe("Roof", shingled_cone(6.6, 11.0, 5.6, 7, 0.4, 0.22), 6, phase=PI / 6)
    m.lathe("Trim", [(0, 16.6), (0.3, 16.6), (0.2, 17.2), (0.5, 17.6), (0.1, 18.4), (0, 18.9)], 8)
    m.tube("Wood", (-4.4, 0, 8.4), (4.4, 0, 8.4), 0.5, 0.5, 10)
    for k in range(5):
        m.torus("Wood", (-0.8 + k * 0.4, 0, 8.4), 0.58, 0.1, 10, 4, rot=(0, PI / 2, 0))
    m.beam("Trim", (4.4, 0, 8.4), (5.2, 0, 8.4), 0.25, 0.25)
    m.beam("Trim", (5.2, 0, 8.4), (5.2, -1.6, 8.4), 0.25, 0.25)
    m.sweep("Trim", [(0.2, 0, 7.8), (0.25, 0, 6.5), (0.2, 0, 5.5), (0.25, 0, 4.6)], [0.09] * 4, 5)
    bucket(m, (0.25, 0, 3.8))
    lantern(m, (0, 0, 10.0), 1.4, 0.45, 6, top=False) if False else None
    m.sweep("Trim", [(0, 3.0, 10.9), (0, 3.0, 10.0)], [0.06, 0.06], 4)
    moss_patches(m, [(4.2, -2.6, 3.8), (-3.0, 3.5, 4.1)], 0.6, 5)


# ----------------------------------------------------------------------------------------------
# Statues
# ----------------------------------------------------------------------------------------------

@model("statue_heros", "statues", VILLE + ["champ_bataille_ancien"], "Heros en marbre sur socle a plaque : cuirasse, jambieres, casque a crete, epee levee (bronze), bouclier, cape drapee.")
def statue_heros(m):
    m.col(Wall=(218, 212, 196), Trim=(150, 108, 56), Stone=(138, 132, 122))
    top = pedestal(m, 8.0, 8.0, 5.0)
    with m.at((0, 0, top)):
        hero(m)


@model("statue_deesse", "statues", VILLE + ["bois_feerique", "oasis"], "Deesse en marbre aux bras leves, diademe de lumiere (Glow), halo a rayons de bronze, robe a plis et voile, socle rond a degres.")
def statue_deesse(m):
    m.col(Wall=(228, 224, 212), Trim=(158, 118, 60), Stone=(142, 136, 126))
    m.lathe("Stone", [(0, 0), (6.4, 0), (6.4, 0.6), (5.7, 0.6), (5.7, 1.2), (0, 1.2)], 20)
    m.lathe("Stone", [(0, 1.2), (4.0, 1.2), (4.2, 1.7), (3.4, 2.0), (3.3, 4.6), (3.9, 5.0), (4.2, 5.5), (0, 5.5)], 20, fr=lambda th, z: 1 - 0.04 * abs(math.sin(5 * th)) if 2.2 < z < 4.4 else 1.0)
    m.torus("Trim", (0, 0, 3.0), 3.5, 0.18, 20, 4)
    for k in range(8):
        a = k / 8 * TAU
        m.blob("Wall", (math.cos(a) * 3.35, math.sin(a) * 3.35, 3.7), (0.55, 0.55, 0.8), 3, 6)
    with m.at((0, 0, 5.5)):
        goddess(m)


@model("statue_titan", "statues", VILLE + ["champ_bataille_ancien", "terres_corrompues", "canyons_mesas", "hauts_pics_enneiges"], "Titan agenouille de 41 studs, sculpte dans la roche : barbe, couronne d'epines, epee plantee, pagne de pierre, yeux et runes (Glow), mousse.")
def statue_titan(m):
    titan(m)


@model("statue_lion", "statues", VILLE + ["savane"], "Lion assis en calcaire sur socle : crinière en pointes, griffes, queue enroulee, mousse.")
def statue_lion(m):
    top = pedestal(m, 7.0, 15.0, 4.5)
    with m.at((0, 0, top)):
        lion(m)


@model("statue_cavalier", "statues", VILLE + ["champ_bataille_ancien"], "Cavalier a la lance sur cheval cabre : selle, harnais, cape au vent, casque a crete (bronze), long socle.")
def statue_cavalier(m):
    top = pedestal(m, 9.0, 21.0, 5.0)
    with m.at((0, 0.5, top)):
        cavalier(m)



# ----------------------------------------------------------------------------------------------
# Etals de marche
# ----------------------------------------------------------------------------------------------

def stall(m, goods, n=8, W=10.4, back_h=9.0, front_h=6.9, counter_z=3.4, posts_key="Wood"):
    rng = m.rng
    hw = W / 2
    for sx in (-1, 1):
        m.beam("Wood", (sx * hw, 3.3, 0), (sx * hw, 3.3, back_h), 0.6, 0.6, bev=0.08)
        m.beam("Wood", (sx * hw, -4.0, 0), (sx * hw, -4.0, front_h), 0.55, 0.55, bev=0.08)
        m.beam("Wood", (sx * hw, 3.3, back_h), (sx * hw, -4.0, front_h), 0.5, 0.5, bev=0.06)
        m.beam("Wood", (sx * hw, -4.0, front_h - 1.6), (sx * (hw - 1.4), -4.0, front_h), 0.3, 0.3)
        m.box("Wood", (sx * hw, -4.0, 0.2), (0.95, 0.95, 0.4), bev=0.06)
    m.beam("Wood", (-hw, 3.3, back_h - 0.2), (hw, 3.3, back_h - 0.2), 0.45, 0.45)
    m.beam("Wood", (-hw, -4.0, front_h - 0.2), (hw, -4.0, front_h - 0.2), 0.45, 0.45)
    # comptoir : caisson + plateau en planches
    m.box("Wood", (0, -2.0, counter_z / 2 - 0.2), (W - 0.8, 2.7, counter_z - 0.4), bev=0.08)
    for i in range(7):
        x = -hw + 0.6 + i * (W - 1.2) / 6
        m.box("Wood", (x, -3.38, counter_z / 2 - 0.2), (0.12, 0.1, counter_z - 0.9), shear=(0, 0)) if False else None
    for i in range(6):
        m.box("Wood", (0, -3.28, 0.7 + i * 0.45), (W - 1.0, 0.18, 0.4), rz=0, bev=0.03)
    for i in range(4):
        m.box("Wood", (0, -3.0 + i * 0.95, counter_z + 0.0), (W + 0.3, 0.9, 0.3), bev=0.05)
    m.studs("Trim", [(x, -3.45, counter_z - 0.7) for x in (-hw + 0.5, hw - 0.5)], 0.14)
    # etagere arriere
    m.box("Wood", (0, 2.9, 4.7), (W - 0.5, 0.9, 0.3), bev=0.04)
    m.box("Wood", (0, 3.1, 6.5), (W - 0.5, 0.5, 0.3), bev=0.04)
    # toile rayee en pente
    w = W / n
    for i in range(n):
        x0, x1 = -hw - 0.45 + i * (W + 0.9) / n, -hw - 0.45 + (i + 1) * (W + 0.9) / n
        key = "Roof" if i % 2 == 0 else "Wall"
        grid = []
        for r in range(5):
            t = r / 4
            row = []
            for xx in (x0, (x0 + x1) / 2, x1):
                y = lerp(3.7, -4.6, t)
                z = lerp(back_h + 0.15, front_h + 0.1, t) - 0.28 * math.sin(PI * t) + 0.18 * (1 - abs((xx - (x0 + x1) / 2) / ((x1 - x0) / 2 + 1e-9)))
                row.append(Vector((xx, y, z)))
            grid.append(row)
        m.cloth(key, grid, 0.2)
        zf = front_h + 0.1 - 0.0
        m.extrude(key, [(x0 + 0.03, -4.55, zf - 0.1), (x1 - 0.03, -4.55, zf - 0.1), ((x0 + x1) / 2, -4.55, zf - 1.3)], (0, -0.2, 0))
    goods(m, rng)


def _fruit_pile(m, c, n, r, key="Accent", rng=None):
    rng = rng or m.rng
    for i in range(n):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(0, r)
        m.blob(key, (c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr * 0.6, c[2] + (1 - rr / r) * 0.5), (0.34, 0.34, 0.32), 3, 6)


def basket(m, c, r=1.1, h=0.9):
    m.lathe("Wood", [(r * 0.8, 0), (r, h), (r * 1.05, h), (r * 0.95, h), (r * 0.7, 0.1)], 12, c)
    m.torus("Wood", Vector(c) + Vector((0, 0, h)), r, 0.07, 12, 4)


@model("etal_fruits", "etals", VILLE, "Etal de fruits : cageots, paniers et pyramides de pommes, toile rayee a festons.")
def etal_fruits(m):
    m.col(Roof=(168, 62, 48), Wall=(232, 222, 196), Accent=(200, 62, 44))

    def goods(m, rng):
        for i, x in enumerate((-3.4, 0, 3.4)):
            basket(m, (x, -2.0, 3.55), 1.2, 0.8)
            for k in range(3):
                for j in range(3 - k):
                    for l in range(3 - k):
                        m.blob("Accent", (x - (2 - k) * 0.36 + j * 0.72, -2.0 - (2 - k) * 0.36 + l * 0.72 - 0.0, 4.35 + k * 0.5), (0.4, 0.4, 0.38), 3, 6) if (k == 0 and i != 1) or k > 0 else None
        m.box("Wood", (0, -2.0, 3.55), (0.1, 0.1, 0.1)) if False else None
        for sx in (-1, 1):
            crate(m, (sx * 7.0, -1.0, 1.2), 2.4, 0.2 * sx)
            _fruit_pile(m, (sx * 7.0, -1.0, 2.3), 7, 0.8)
        for k in range(8):
            m.tube("Wood", (-4.5 + k * 1.3, 3.2, 6.8), (-4.5 + k * 1.3, 3.2, 6.0), 0.04, 0.04, 4)
            m.blob("Accent", (-4.5 + k * 1.3, 3.2, 5.8), (0.35, 0.35, 0.3), 3, 6)
        m.beam("Trim", (-4.5, -2.6, 5.6), (4.5, -2.6, 5.6), 0.1, 0.1) if False else None
        m.box("Wood", (-4.3, -3.55, 3.8), (1.8, 0.1, 0.8), bev=0.03)
    stall(m, goods)


@model("etal_poisson", "etals", TEMPERE + ["fjords", "cote_rocheuse", "plages_dunes_cotieres", "archipel_tropical", "lacs_altitude", "mangrove"], "Etal du poissonnier : bac de glace (Glass), poissons alignes et suspendus, seaux, toile bleue.")
def etal_poisson(m):
    m.col(Roof=(66, 106, 132), Wall=(226, 224, 210), Accent=(150, 168, 178))

    def fish(c, ang=0.0, s=1.0):
        with m.at(c, rz=ang, s=s):
            m.blob("Accent", (0, 0, 0), (0.95, 0.28, 0.3), 4, 8)
            m.extrude("Accent", [(-0.9, 0, 0.0), (-1.5, 0, 0.45), (-1.5, 0, -0.45)], (0, 0.08, 0))
            m.extrude("Accent", [(0.1, 0, 0.25), (-0.3, 0, 0.7), (-0.4, 0, 0.25)], (0, 0.06, 0))

    def goods(m, rng):
        m.box("Trim", (0, -2.0, 3.75), (8.6, 2.0, 0.5), bev=0.06)
        m.box("Glass", (0, -2.0, 4.1), (8.2, 1.7, 0.35))
        for row in range(2):
            for k in range(6):
                fish((-3.4 + k * 1.35, -2.5 + row * 1.0, 4.45), rng.uniform(-0.4, 0.4) + (0 if row else 0.2), 0.95)
        for sx in (-1, 1):
            for k in range(3):
                m.beam("Wood", (sx * 3.8 + k * sx * 0.7, 3.0, 8.5), (sx * 3.8 + k * sx * 0.7, 3.0, 6.9), 0.07, 0.07)
                fish((sx * 3.8 + k * sx * 0.7, 3.0, 6.3 - k * 0.2), PI / 2, 0.7)
        barrel(m, (-6.7, -1.5, 0), 3.0, 1.3)
        barrel(m, (6.6, -1.2, 0), 3.0, 1.3, key="Wood")
        m.lathe("Trim", [(0.7, 0), (0.9, 1.2), (0.8, 1.2), (0.6, 0.1)], 10, (-6.7, -1.5, 3.0))
        for k in range(5):
            fish((6.6 + math.cos(k) * 0.5, -1.2 + math.sin(k) * 0.5, 3.1 + k * 0.1), k * 1.3, 0.55)
        m.torus("Trim", (0, -3.5, 3.6), 0.0, 0.0, 4, 3) if False else None
    stall(m, goods)


@model("etal_tissus", "etals", VILLE, "Etal du drapier : rouleaux d'etoffe en pile, pieces suspendues, perche et balance.")
def etal_tissus(m):
    m.col(Roof=(70, 100, 130), Wall=(236, 226, 200), Accent=(150, 70, 100))

    def goods(m, rng):
        for i, x in enumerate((-3.6, -1.2, 1.2, 3.6)):
            for k in range(2 if i % 2 else 3):
                m.tube("Accent", (x - 1.0, -2.0 + k * 0.1, 3.9 + k * 0.62), (x + 1.0, -2.0 + k * 0.1, 3.9 + k * 0.62), 0.5, 0.5, 10)
                m.torus("Wall", (x + 1.0, -2.0 + k * 0.1, 3.9 + k * 0.62), 0.28, 0.1, 8, 4, rot=(0, PI / 2, 0))
        m.beam("Wood", (-hw_, 2.8, 7.2), (hw_, 2.8, 7.2), 0.2, 0.2) if False else None
        m.tube("Wood", (-4.6, 2.6, 7.4), (4.6, 2.6, 7.4), 0.14, 0.14, 6)
        for i, x in enumerate((-3.6, -1.3, 1.2, 3.5)):
            grid = []
            for r in range(6):
                t = r / 5
                grid.append([Vector((x + (u - 1) * 0.8 + 0.1 * math.sin(r + u * 2) * t, 2.6 + 0.3 * math.sin(u * 2.5 + r * 0.7) * t, 7.3 - t * 3.0)) for u in range(3)])
            m.cloth("Accent" if i % 2 == 0 else "Wall", grid, 0.1)
        m.tube("Trim", (6.8, -1.5, 3.6), (6.8, -1.5, 5.2), 0.1, 0.1, 5)
        m.beam("Trim", (5.9, -1.5, 5.2), (7.7, -1.5, 5.2), 0.12, 0.12)
        for s in (-1, 1):
            m.lathe("Trim", [(0.02, 0), (0.5, 0.0), (0.5, 0.1)], 8, (6.8 + s * 0.9, -1.5, 4.4))
    hw_ = 5
    stall(m, goods)


@model("etal_armes", "etals", VILLE + ["champ_bataille_ancien"], "Etal d'armurier : epees et haches sur rateliers, boucliers peints, heaumes, enclumette.")
def etal_armes(m):
    m.col(Roof=(92, 60, 50), Wall=(200, 190, 166), Accent=(150, 54, 44))

    def goods(m, rng):
        for i, x in enumerate((-3.6, -1.2, 1.2, 3.6)):
            m.beam("Trim", (x, -1.6, 3.65), (x + 0.5, -1.4, 6.6), 0.3, 0.1, up=(0, 1, 0), taper=0.3)
            m.box("Trim", (x, -1.62, 3.9), (1.3, 0.2, 0.2))
            m.beam("Wood", (x, -1.6, 3.4), (x, -1.6, 3.95), 0.2, 0.2)
        for x in (-2.4, 2.4):
            m.lathe("Trim", [(0, 0.45), (0.5, 0.5), (1.1, 0.2), (1.7, 0.0), (1.7, -0.2), (1.5, -0.2)], 14, (x, 2.8, 5.6), rot=(PI / 2 * -1 + PI, 0, 0))
            m.lathe("Accent", [(0.0, 0.35), (1.35, 0.1), (1.4, 0.0), (0, 0.0)], 14, (x, 2.7, 5.6), rot=(-PI / 2, 0, 0))
        for sx in (-1, 1):
            m.lathe("Trim", [(0.7, 0), (0.8, 0.5), (0.7, 0.95), (0.35, 1.2), (0, 1.25)], 10, (sx * 6.5, -2.0, 3.55))
            m.box("Trim", (sx * 6.5, -2.7, 4.2), (0.8, 0.12, 0.15))
        m.box("Stone", (-6.6, -0.5, 0.5), (1.8, 1.6, 1.0), bev=0.1) if False else None
        m.box("Wood", (0, -2.9, 3.62), (8.0, 0.4, 0.08)) if False else None
        m.box("Trim", (0, 0.0, 4.1), (2.6, 1.1, 0.7), bev=0.1)
        m.box("Trim", (-1.9, 0.0, 4.55), (1.6, 0.9, 0.35), taper=(0.5, 0.9))
        m.box("Wood", (0, 0.0, 3.58), (1.2, 0.8, 0.2))
        for k in range(3):
            m.beam("Wood", (-5.0 + k * 0.5, 0.8, 0.1), (-4.6 + k * 0.5, 1.4, 4.4), 0.25, 0.25) if False else None
        for k in range(5):
            m.beam("Trim", (-5.2 + k * 0.4, 2.6, 4.8), (-5.2 + k * 0.4, 2.6, 7.4), 0.14, 0.05, up=(0, 1, 0))
    stall(m, goods)


@model("etal_herbes", "etals", VILLE + ["bois_feerique", "foret_champignons", "jungle"], "Etal d'herboriste : bottes d'herbes suspendues, flacons (Glass), mortier, sacs et bocaux.")
def etal_herbes(m):
    m.col(Roof=(84, 112, 70), Wall=(226, 216, 190), Accent=(86, 130, 60), Glass=(150, 200, 170))

    def goods(m, rng):
        for i in range(12):
            x = -4.8 + i * 0.87
            m.tube("Trim", (x, 2.7, 7.5), (x, 2.7, 6.9), 0.04, 0.04, 4) if False else None
            m.sweep("Accent", [(x, 2.9, 6.8), (x + 0.1, 2.9, 5.8), (x - 0.15, 2.95, 4.9)], [0.04, 0.3, 0.1], 5)
            m.blob("Accent", (x, 2.9, 5.0), (0.35, 0.3, 0.55), 3, 6, rough=0.2, seed=i)
        for i, x in enumerate((-4.2, -2.6, -1.0, 0.6, 2.2, 3.8)):
            h = 0.9 + 0.3 * (i % 3)
            m.lathe("Glass", [(0.28, 0), (0.45, 0.25), (0.45, h * 0.6), (0.2, h * 0.85), (0.14, h * 1.2), (0.0, h * 1.2)], 9, (x, -2.4 + (i % 2) * 0.8, 3.55))
            m.cone("Wood", (x, -2.4 + (i % 2) * 0.8, 3.55 + h * 1.15), 0.17, 0.3, 6)
        m.lathe("Wall", [(0.5, 0), (0.9, 0.2), (1.0, 0.9), (1.1, 1.0), (0.85, 1.0), (0.7, 0.4), (0, 0.4)], 12, (6.5, -2.2, 3.55)) if False else None
        m.lathe("Trim", [(0, 0), (0.5, 0.0), (0.9, 0.2), (1.0, 0.8), (1.1, 0.9), (0.8, 0.9), (0.7, 0.4), (0, 0.35)], 12, (6.6, -2.0, 3.55))
        m.tube("Trim", (6.6, -2.0, 4.0), (6.9, -2.0, 5.2), 0.14, 0.12, 6)
        for sx in (-6.4, 6.4):
            sack(m, (sx, -0.2, 0.0), 1.15, "Wall", seed=int(sx))
        sack(m, (-6.4, 1.2, 0), 1.0, "Wall", seed=3)
        m.beam("Wood", (-2, -3.5, 3.5), (2, -3.5, 3.5), 0.1, 0.1) if False else None
        for k, x in enumerate((-3.0, 0.0, 3.0)):
            m.lathe("Wood", [(0.5, 0), (0.55, 0.7), (0.48, 0.7), (0.0, 0.5)], 9, (x, 1.4, 3.55))
            m.blob("Accent", (x, 1.4, 4.35), (0.4, 0.4, 0.3), 3, 6, rough=0.2, seed=k)
    stall(m, goods)


@model("etal_boulanger", "etals", VILLE, "Etal de boulanger : miches, baguettes et pretzels sur planches, paniers, sacs de farine, toile creme.")
def etal_boulanger(m):
    m.col(Roof=(196, 150, 70), Wall=(240, 232, 208), Accent=(196, 140, 70))

    def goods(m, rng):
        for i, x in enumerate((-4.0, -1.6, 0.8, 3.2)):
            m.box("Wood", (x, -2.0, 3.6), (2.0, 1.8, 0.14), bev=0.03)
            for k in range(3):
                m.blob("Accent", (x - 0.55 + k * 0.55, -2.2 + (k % 2) * 0.3, 3.95), (0.38, 0.5, 0.3), 3, 8, rough=0.12, seed=i * 4 + k)
        for k in range(5):
            m.blob("Accent", (-5.4 + 0.2 * k, 2.2, 4.0 + 0.0), (0.18, 1.6, 0.18), 3, 7, rot=(0, 0, 0.3 + 0.1 * k)) if False else None
            m.sweep("Accent", [(-5.4 + k * 0.5, 2.0, 3.6), (-5.2 + k * 0.5, 2.6, 5.2)], [0.2, 0.2], 7)
        for k in range(5):
            m.torus("Accent", (3.0 + k * 0.62, 2.7, 4.1 + 0.15 * (k % 2)), 0.24, 0.09, 8, 4, rot=(PI / 2, 0, 0))
        for sx in (-1, 1):
            basket(m, (sx * 6.7, -1.6, 0), 1.3, 1.1)
            for k in range(3):
                m.blob("Accent", (sx * 6.7 + (k - 1) * 0.5, -1.6, 1.2), (0.45, 0.45, 0.3), 3, 7, rough=0.1, seed=k)
        sack(m, (5.0, 1.2, 0), 1.2, "Wall", seed=2)
        sack(m, (6.4, 1.6, 0), 1.0, "Wall", seed=5)
        m.sweep("Wood", [(-4.0, 3.0, 6.4), (-4.0, 3.0, 5.4)], [0.05, 0.05], 4)
        m.box("Wood", (0, 3.1, 6.6), (3.0, 0.15, 0.7), bev=0.03)
        m.blob("Accent", (0, 3.0, 6.6), (0.5, 0.1, 0.3), 3, 8)
    stall(m, goods)


# ----------------------------------------------------------------------------------------------
# Eclairage
# ----------------------------------------------------------------------------------------------

def lamp_base(m, r=1.6):
    m.lathe("Stone", [(r * 1.1, 0), (r * 1.1, 0.5), (r * 0.85, 0.7), (r * 0.8, 1.6), (r * 0.6, 1.9), (r * 0.5, 2.2)], 8, phase=PI / 8)
    m.lathe("Trim", [(r * 0.45, 2.2), (r * 0.55, 2.5), (r * 0.4, 2.9), (r * 0.3, 3.2)], 12)


def fer_pole(m, h, r0=0.38, r1=0.2, z0=3.0):
    def fl(th, z):
        return 1 - 0.05 * abs(math.sin(4 * th))
    m.lathe("Trim", [(r0, z0), (r0 * 0.85, z0 + 1.0), (r1 * 1.3, z0 + (h - z0) * 0.5), (r1, h - 0.6), (r1 * 1.5, h - 0.4), (r1 * 1.1, h)], 12, fr=fl)
    for z in (z0 + 0.4, z0 + (h - z0) * 0.5, h - 1.2):
        m.torus("Trim", (0, 0, z), r1 * 1.4, 0.1, 12, 4)


@model("lampadaire_fer", "eclairage", VILLE, "Lampadaire de fer forge : piedestal de pierre, fut cannele, volutes, lanterne vitree a coeur lumineux (Glow).")
def lampadaire_fer(m):
    lamp_base(m)
    fer_pole(m, 11.0)
    for s in (-1, 1):
        scroll(m, "Trim", (s * 0.9, 0, 8.6), 0.9, 0.2, 1.4, (0, 2), 0.1, start=PI if s > 0 else 0, direction=s)
        scroll(m, "Trim", (s * 0.6, 0, 6.0), 0.6, 0.15, 1.2, (0, 2), 0.08, start=0 if s > 0 else PI, direction=-s)
    m.lathe("Trim", [(0.2, 11.0), (1.0, 11.2), (1.1, 11.6), (0.8, 11.7)], 8)
    lantern(m, (0, 0, 11.6), 3.4, 1.0, 6, key_glow="Glow")
    m.box("Trim", (0, 0, 11.9), (0.1, 0.1, 0.1)) if False else None


@model("lampadaire_double", "eclairage", VILLE, "Lampadaire a deux bras de fer a volutes, deux lanternes suspendues vitrees, fut cannele sur socle de pierre.")
def lampadaire_double(m):
    lamp_base(m, 1.9)
    fer_pole(m, 13.5, 0.5, 0.26)
    for s in (-1, 1):
        p = [Vector((0, 0, 11.4)), Vector((s * 1.4, 0, 12.2)), Vector((s * 2.8, 0, 12.0)), Vector((s * 3.6, 0, 11.4))]
        m.sweep("Trim", [bez3(*p, t / 8) for t in range(9)], [0.16] * 9, 6)
        scroll(m, "Trim", (s * 1.5, 0, 10.0), 1.3, 0.2, 1.3, (0, 2), 0.1, start=0.6 * s, direction=-s)
        m.sweep("Trim", [(s * 3.6, 0, 11.4), (s * 3.6, 0, 11.0)], [0.08, 0.08], 5)
        lantern(m, (s * 3.6, 0, 8.4), 2.6, 0.85, 6)
    m.lathe("Trim", [(0.3, 13.5), (0.6, 13.8), (0.2, 14.6), (0.05, 15.4)], 8)
    m.blob("Trim", (0, 0, 14.0), (0.5, 0.5, 0.5), 3, 8)


@model("lanterne_murale", "eclairage", VILLE, "Potence murale de fer a volutes portant une lanterne suspendue, plaque d'ancrage sur pan de mur.")
def lanterne_murale(m):
    m.box("Wall", (0, 1.2, 4.5), (5.0, 1.2, 9.0), bev=0.15)
    block_wall(m, "Stone", -2.4, 2.4, 0.55, 0.2, 8, 1.1, 3, 0.25, seed=4)
    m.box("Trim", (0, 0.45, 5.5), (1.2, 0.3, 2.6), bev=0.06)
    m.studs("Trim", [(0, 0.25, 4.5), (0, 0.25, 6.5)], 0.14)
    p = [Vector((0, 0.3, 6.8)), Vector((0, -1.6, 8.2)), Vector((0, -3.6, 8.2)), Vector((0, -4.4, 7.4))]
    m.sweep("Trim", [bez3(*p, t / 8) for t in range(9)], [0.16] * 9, 6)
    m.beam("Trim", (0, 0.3, 5.8), (0, -3.2, 8.0), 0.18, 0.14)
    scroll(m, "Trim", (0, -1.2, 6.4), 1.1, 0.2, 1.3, (1, 2), 0.1, start=PI / 2, direction=1)
    m.sweep("Trim", [(0, -4.4, 7.4), (0, -4.4, 7.0)], [0.08, 0.08], 5)
    lantern(m, (0, -4.4, 4.4), 2.6, 0.85, 6, top=True)


@model("lanterne_pierre", "eclairage", ["foret_bambous", "jungle", "archipel_tropical", "bois_feerique", "oasis", "prairie_vallonnee", "vallee_fluviale"], "Lanterne de pierre a toit retrousse : socle, fut, chambre a feu lumineuse (Glow), chapeau a coussinets.")
def lanterne_pierre(m):
    m.col(Stone=(150, 146, 136))
    m.lathe("Stone", [(2.2, 0), (2.2, 0.5), (1.5, 0.8), (1.1, 1.0), (1.1, 4.4), (1.5, 4.7), (1.9, 5.1)], 8, phase=PI / 8)
    m.lathe("Stone", [(2.4, 5.1), (2.4, 5.5), (1.2, 5.7)], 8, phase=PI / 8)
    m.box("Glow", (0, 0, 6.6), (1.7, 1.7, 1.6))
    for sx, sy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        m.box("Stone", (sx * 1.05, sy * 1.05, 6.6), (0.5, 0.5, 1.8), bev=0.06)
    m.box("Stone", (0, 0, 7.7), (3.4, 3.4, 0.5), bev=0.08)
    m.lathe("Stone", [(3.9, 7.9), (3.9, 8.2), (2.6, 9.2), (1.2, 9.8), (0.9, 10.1)], 8, phase=PI / 8, fr=lambda th, z: 1 + 0.12 * abs(math.cos(2 * th)) * smooth(7.9, 9.0, 9.2 - z + 7.9))
    for k in range(4):
        a = k * PI / 2 + PI / 4
        m.cone("Stone", (math.cos(a) * 3.7, math.sin(a) * 3.7, 8.2), 0.5, 0.9, 5, rot=(0, 0, 0))
    m.blob("Stone", (0, 0, 10.3), (0.8, 0.8, 0.8), 4, 8)
    m.cone("Stone", (0, 0, 10.9), 0.35, 1.2, 6)
    m.rock("Stone", (1.8, -2.3, 0.4), (0.9, 0.7, 0.5), 3, 0.3, 1)


@model("brasero", "eclairage", VILLE + ["toundra", "glacier", "taiga"], "Brasero de fer sur trepied : cuve a ajours, braises et bois (Glow), pieds a volutes, pierres de calage.")
def brasero(m):
    for k in range(3):
        a = k / 3 * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        m.sweep("Trim", [d * 2.6 + Vector((0, 0, 0.1)), d * 2.0 + Vector((0, 0, 2.0)), d * 1.4 + Vector((0, 0, 3.6))], [0.28, 0.24, 0.22], 6)
        m.rock("Stone", d * 3.0 + Vector((0, 0, 0.3)), (0.9, 0.7, 0.4), k, 0.3, 1)
        m.torus("Trim", d * 1.8 + Vector((0, 0, 2.2)), 0.5, 0.07, 8, 4, rot=(PI / 2, 0, a))
    m.torus("Trim", (0, 0, 1.6), 1.9, 0.1, 14, 4)
    m.lathe("Trim", [(0, 3.4), (1.8, 3.5), (2.6, 4.6), (3.0, 5.6), (3.3, 5.8), (3.3, 5.5), (2.8, 5.45), (2.4, 4.6), (1.6, 3.9), (0, 3.85)], 14, fr=lambda th, z: 1 + (0.0 if z < 4.0 else 0.0))
    m.torus("Trim", (0, 0, 4.4), 2.3, 0.1, 14, 4)
    m.blob("Glow", (0, 0, 5.3), (2.4, 2.4, 0.7), 3, 10, rough=0.2, seed=2)
    for k in range(4):
        a = k * 1.7
        m.sweep("Wood", [(math.cos(a) * 1.8, math.sin(a) * 1.8, 5.1), (math.cos(a) * 0.5, math.sin(a) * 0.5, 5.7)], [0.32, 0.28], 6)
    for k in range(5):
        a = k * 1.3
        m.cone("Glow", (math.cos(a) * 0.9, math.sin(a) * 0.9, 5.4), 0.4, 1.6 + 0.4 * (k % 2), 4, rot=(0, 0, 0))


# ----------------------------------------------------------------------------------------------
# Bancs
# ----------------------------------------------------------------------------------------------

@model("banc_bois", "bancs", TEMPERE + ["taiga", "toundra", "foret_givree", "steppe", "foret_nuages"], "Banc de parc : lattes chanfreinees, dossier galbe, accoudoirs, pieds de fer a volutes, vis apparentes.")
def banc_bois(m):
    for y in (-0.9, 0.0, 0.9):
        m.box("Wood", (0, y, 2.0), (7.4, 0.8, 0.34), bev=0.06)
    for i in range(4):
        z = 3.1 + i * 0.62
        m.box("Wood", (0, 1.25 + i * 0.12, z), (7.4, 0.28, 0.5), bev=0.05, rx=-0.18)
    for sx in (-1, 1):
        x = sx * 3.2
        m.sweep("Trim", [(x, -1.1, 0.0), (x, -1.0, 1.7)], [0.22, 0.2], 6)
        m.sweep("Trim", [(x, 1.1, 0.0), (x, 1.1, 1.7), (x, 1.5, 3.0), (x, 1.8, 4.9)], [0.22, 0.2, 0.18, 0.16], 6)
        m.box("Trim", (x, 0.0, 1.78), (0.36, 2.8, 0.24), bev=0.04)
        m.box("Trim", (x, 0.0, 0.1), (0.5, 3.0, 0.2), bev=0.04)
        scroll(m, "Trim", (x, -0.4, 0.95), 0.6, 0.12, 1.2, (1, 2), 0.09, start=0.0, direction=1)
        m.sweep("Trim", [(x + sx * 0.35, 1.1, 3.4), (x + sx * 0.4, -0.8, 3.0), (x + sx * 0.3, -1.1, 2.1)], [0.12] * 3, 6)
        m.box("Wood", (sx * 3.8, 0.0, 3.0), (0.5, 2.4, 0.22), bev=0.05)
        m.studs("Trim", [(x + sx * 0.2, -0.9, 2.18), (x + sx * 0.2, 0.9, 2.18)], 0.1, normal=(0, 0, 1))
    m.studs("Trim", [(-3.4 + i * 1.7, -1.3, 2.0) for i in range(5)], 0.08, normal=(0, -1, 0))


@model("banc_pierre", "bancs", VILLE + ["desert_rocheux", "canyons_mesas"], "Banc de pierre massif : deux piles sculptees a volutes et pattes de lion, dalle epaisse, mousse.")
def banc_pierre(m):
    m.col(Accent=(86, 112, 56))
    for sx in (-1, 1):
        x = sx * 3.0
        m.box("Stone", (x, 0, 0.35), (1.8, 2.8, 0.7), bev=0.12)
        m.box("Stone", (x, 0, 1.4), (1.2, 2.2, 1.6), bev=0.12, taper=(1.0, 0.9))
        m.box("Stone", (x, 0, 2.4), (1.6, 2.6, 0.5), bev=0.1)
        for sy in (-1, 1):
            m.blob("Stone", (x, sy * 1.2, 1.2), (0.7, 0.55, 0.7), 4, 8, rough=0.04)
            m.cone("Stone", (x, sy * 1.5, 0.8), 0.28, 0.6, 5, rot=(sy * 1.0, 0, 0)) if False else None
        m.box("Stone", (x + sx * 0.5, 0, 3.4), (0.7, 2.2, 1.8), bev=0.12)
    m.box("Stone", (0, 0, 2.95), (7.4, 2.4, 0.55), bev=0.15)
    m.box("Stone", (0, 1.0, 4.0), (6.2, 0.6, 1.6), bev=0.12, rx=-0.1)
    m.box("Stone", (0, -0.9, 3.35), (7.0, 0.3, 0.2), bev=0.05)
    moss_patches(m, [(-1.5, 0.2, 3.25), (2.4, 0.6, 3.25), (3.6, 0.0, 0.7)], 0.55, 2)
    m.studs("Stone", [(-3.0, -1.25, 1.4), (3.0, -1.25, 1.4)], 0.2)


@model("banc_fer", "bancs", VILLE + ["bois_feerique"], "Banc de jardin en fer forge : assise et dossier a lattes de bois, montants a volutes et palmettes.")
def banc_fer(m):
    for i in range(7):
        m.box("Wood", (0, -0.9 + i * 0.3, 2.0 + 0.0), (6.8, 0.22, 0.18), bev=0.03)
    for i in range(4):
        m.box("Wood", (0, 1.3 + i * 0.08, 2.9 + i * 0.7), (6.8, 0.14, 0.4), bev=0.03, rx=-0.15)
    for sx in (-1, 1):
        x = sx * 3.2
        for dx in (0, sx * 0.25):
            pass
        m.sweep("Trim", [(x, -1.3, 0.0), (x, -1.2, 1.2), (x, -1.0, 1.9)], [0.14] * 3, 6)
        m.sweep("Trim", [(x, 1.3, 0.0), (x, 1.2, 1.9), (x, 1.5, 3.2), (x, 1.8, 5.0)], [0.14, 0.14, 0.12, 0.12], 6)
        m.sweep("Trim", [(x, -1.0, 1.9), (x, 0.0, 1.9), (x, 1.2, 1.9)], [0.12] * 3, 6)
        scroll(m, "Trim", (x, -0.2, 0.9), 0.55, 0.1, 1.4, (1, 2), 0.08, start=0, direction=1)
        scroll(m, "Trim", (x, 0.8, 0.9), 0.5, 0.1, 1.3, (1, 2), 0.08, start=PI, direction=-1)
        m.sweep("Trim", [(x + sx * 0.3, 1.4, 3.1), (x + sx * 0.45, 0.2, 3.0), (x + sx * 0.3, -1.2, 2.0)], [0.1] * 3, 6)
        m.blob("Trim", (x, 1.8, 5.2), (0.28, 0.28, 0.28), 3, 7)
        for k in range(3):
            a = k * 0.8 - 0.8
            m.cone("Trim", (x + 0.0, 1.8 + math.sin(a) * 0.4, 5.3), 0.1, 0.5, 4, rot=(a, 0, 0)) if False else None
        m.extrude("Trim", [(x - 0.12, 1.6, 4.1), (x + 0.12, 1.6, 4.1), (x + 0.12, 1.9, 4.9), (x - 0.12, 1.9, 4.9)], (0, 0.0, 0.0)) if False else None


# ----------------------------------------------------------------------------------------------
# Tonneaux, caisses, charrettes
# ----------------------------------------------------------------------------------------------

@model("tonneau", "stockage", TOUS, "Tonneau a douelles cannelees, quatre cerceaux de fer, fond creux, bonde et robinet, marque a la craie.")
def tonneau(m):
    m.col(Accent=(214, 206, 184))
    barrel(m, (0, 0, 0), 4.0, 1.7)
    m.cone("Trim", (0, -1.7, 2.0), 0.2, 0.7, 6, rot=(PI / 2 * 1, 0, 0) if False else (PI / 2, 0, 0))
    m.sweep("Trim", [(0, -2.3, 2.1), (0, -2.8, 2.1), (0, -2.9, 1.7)], [0.12, 0.1, 0.1], 5)
    m.box("Accent", (0.5, -1.72, 3.0), (0.9, 0.06, 0.12)) if False else None
    m.box("Accent", (0.6, -1.68, 2.9), (0.9, 0.05, 0.14), rx=-0.15)
    m.box("Accent", (0.5, -1.7, 2.6), (0.5, 0.05, 0.14), rx=-0.15)
    m.studs("Trim", [(-0.8 + k * 0.4, -1.7, 3.2) for k in range(5)], 0.06) if False else None


@model("tonneaux_pile", "stockage", TOUS, "Pile de six tonneaux couches (3-2-1) sur chantier de bois, cales en coin et sangle de fer.")
def tonneaux_pile(m):
    m.col(Accent=(214, 206, 184))
    L = 4.0
    for row, (n, z) in enumerate(((3, 1.65), (2, 4.65), (1, 7.55))):
        for i in range(n):
            x = (i - (n - 1) / 2) * 3.5
            barrel(m, (x, -L / 2, z), L, 1.65, rot=(-PI / 2, 0, 0))
    for sx in (-1, 1):
        for y in (-1.2, 1.2):
            m.box("Wood", (sx * 5.8, y, 0.5), (0.8, 0.8, 1.0), bev=0.06)
        m.box("Wood", (sx * 5.8, 0, 1.2), (1.0, 3.6, 0.4), bev=0.06)
        m.extrude("Wood", [(sx * 5.2, -2.2, 0), (sx * 6.4, -2.2, 0), (sx * 5.2, -2.2, 1.6)], (0, 4.4, 0))
    m.beam("Trim", (-5.0, -2.1, 1.8), (5.0, -2.1, 6.8), 0.3, 0.1, up=(0, 1, 0)) if False else None


@model("caisse", "stockage", TOUS, "Caisse de marchandise a cadre et lattes, couvercle entrouvert, croix de renfort, clous, poignees de corde, pommes.")
def caisse(m):
    m.col(Accent=(188, 64, 44))
    crate(m, (0, 0, 1.7), 3.4, 0.05)
    m.box("Wood", (0.4, -0.2, 3.5), (3.4, 3.0, 0.28), rz=0.12, rx=0.05, bev=0.04)
    for i in range(6):
        a = i * 1.1
        m.blob("Accent", (-0.6 + (i % 3) * 0.8, -0.4 + (i // 3) * 0.9, 3.35), (0.4, 0.4, 0.38), 3, 6)
    for sx in (-1, 1):
        m.sweep("Wood", [(sx * 1.4, -1.74, 2.3), (sx * 1.0, -2.0, 2.2), (sx * 0.6, -1.74, 2.3)], [0.07] * 3, 5)
    m.box("Trim", (0, -1.72, 1.1), (1.4, 0.05, 0.5)) if False else None


@model("caisses_pile", "stockage", TOUS, "Empilement de caisses de tailles variees, sacs de toile noues, jarre ; la plus haute est cerclee de fer.")
def caisses_pile(m):
    m.col(Wall=(214, 202, 172), Accent=(176, 150, 100))
    crate(m, (-1.4, 0, 1.6), 3.2, 0.08)
    crate(m, (2.4, 0.4, 1.3), (2.6, 3.0, 2.6), -0.1)
    crate(m, (-1.0, 0.2, 4.7), 2.8, 0.35)
    crate(m, (3.0, 0.2, 3.9), 2.2, 0.5)
    sack(m, (-4.6, -1.2, 0), 1.3, "Wall", seed=1)
    sack(m, (-4.2, 0.8, 0), 1.2, "Wall", seed=2)
    sack(m, (-4.5, -0.1, 1.6), 1.0, "Wall", seed=3)
    m.lathe("Accent", [(0.55, 0), (1.2, 0.9), (1.4, 2.0), (0.9, 2.9), (0.55, 3.2), (0.7, 3.4), (0.55, 3.4)], 12, (4.7, -1.9, 0))
    m.torus("Trim", (4.7, -1.9, 3.2), 0.65, 0.07, 10, 4)
    m.sweep("Trim", [(-2.6, -1.62, 3.2), (-2.6, -1.62, 4.0)], [0.1, 0.1], 5)
    m.beam("Trim", (-2.4, -1.65, 3.0), (-2.4, 1.65, 3.0), 0.12, 0.12) if False else None


@model("charrette", "chariots", TEMPERE + ["steppe", "savane", "taiga", "toundra"], "Charrette a bras : caisson de planches, deux roues a rayons et cercle de fer, brancards, chargement de sacs, tonnelet et cageot.")
def charrette(m):
    m.col(Wall=(212, 200, 170), Accent=(182, 152, 96))
    for y in (-2.0, 2.0):
        wheel(m, (0, y * 1.28, 2.6), 2.6, 0.7)
    m.tube("Trim", (0, -4.2, 2.6), (0, 4.2, 2.6), 0.22, 0.22, 8)
    m.box("Wood", (0, 0, 3.4), (8.0, 4.6, 0.4), bev=0.06)
    for sy in (-1, 1):
        for i in range(3):
            m.box("Wood", (0, sy * 2.35, 3.9 + i * 0.5), (8.0, 0.22, 0.46), bev=0.03)
    for sx in (-1, 1):
        for i in range(3):
            m.box("Wood", (sx * 4.0, 0, 3.9 + i * 0.5), (0.22, 4.6, 0.46), bev=0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.beam("Wood", (sx * 3.9, sy * 2.3, 3.4), (sx * 3.9, sy * 2.3, 5.5), 0.4, 0.4, bev=0.05)
    m.beam("Wood", (-4.0, -1.9, 3.1), (-11.0, -1.1, 3.0), 0.4, 0.3) if False else None
    for sy in (-1, 1):
        m.beam("Wood", (3.0, sy * 1.7, 3.0), (-11.0, sy * 1.0, 3.6), 0.45, 0.35, bev=0.04)
    m.beam("Wood", (-11.0, -1.0, 3.6), (-11.0, 1.0, 3.6), 0.35, 0.35)
    for sy in (-1, 1):
        m.beam("Trim", (-9.2, sy * 1.15, 2.0), (-9.2, sy * 1.15, 3.3), 0.2, 0.2) if False else None
    m.beam("Wood", (6.2, -2.0, 0.0), (6.2, 2.0, 0.0), 0.1, 0.1) if False else None
    sack(m, (-1.8, -0.9, 3.6), 1.4, "Wall", seed=1)
    sack(m, (0.6, 0.9, 3.6), 1.3, "Wall", seed=2)
    sack(m, (-0.9, 0.9, 5.1), 1.0, "Wall", seed=3)
    barrel(m, (2.4, -0.4, 3.6), 2.2, 0.9)
    crate(m, (2.7, 1.5, 4.6), 1.9, 0.2)
    m.sweep("Accent", [(-3.5, -1.5, 3.7), (0.0, 0.0, 6.3), (3.3, 1.7, 3.7)], [0.1, 0.1, 0.1], 5)


@model("charrette_foin", "chariots", TEMPERE + ["steppe", "savane", "bocage_agricole"], "Chariot de foin a quatre roues : plateau, ridelles a claire-voie, gros chargement de foin hirsute ; timon et fourche.")
def charrette_foin(m):
    m.col(Accent=(200, 172, 84))
    for sx, y in ((-4.0, 1), (4.0, 1), (-4.0, -1), (4.0, -1)):
        wheel(m, (sx * 1.0 if sx else 0, y * 3.6, 2.0 if sx > 0 else 2.4), 2.2 if sx > 0 else 2.4, 0.7)
    m.tube("Trim", (-4, -4.0, 2.4), (-4, 4.0, 2.4), 0.2, 0.2, 8)
    m.tube("Trim", (4, -4.0, 2.0), (4, 4.0, 2.0), 0.2, 0.2, 8)
    m.box("Wood", (0, 0, 3.5), (13.0, 7.0, 0.5), bev=0.08)
    for sy in (-1, 1):
        for i in range(3):
            m.box("Wood", (0, sy * 3.4, 4.3 + i * 0.7), (13.0, 0.22, 0.4), bev=0.03)
        for k in range(6):
            m.beam("Wood", (-6.0 + k * 2.4, sy * 3.4, 3.7), (-6.0 + k * 2.4, sy * 3.4, 6.0), 0.35, 0.3, bev=0.04)
    for i in range(14):
        a = i * 0.9
        m.blob("Accent", ((i % 5 - 2) * 2.0 + math.sin(a) * 0.5, ((i // 5) - 1) * 1.8, 6.0 + 0.8 * math.sin(i) + 1.0), (2.2, 1.9, 1.5), 4, 8, rough=0.3, seed=i)
    m.blob("Accent", (0, 0, 7.4), (5.2, 2.8, 1.6), 4, 10, rough=0.3, seed=21)
    for k in range(22):
        a = k * 2.399
        d = Vector((math.cos(a) * 4.6 * (0.3 + (k % 7) / 8), math.sin(a) * 2.6 * (0.3 + (k % 5) / 6), 8.4 - (k % 4) * 0.6))
        m.cone("Accent", d, 0.12, 1.4, 4, rot=(math.sin(a) * 0.7, math.cos(a) * 0.7, 0))
    m.beam("Wood", (6.0, 0, 3.0), (14.5, 0, 2.2), 0.6, 0.5, bev=0.05)
    m.beam("Wood", (-6.0, 0, 3.0), (-13.0, 0, 2.2), 0.6, 0.5, bev=0.05) if False else None
    m.sweep("Trim", [(14.5, 0, 2.5), (14.9, 0, 2.5)], [0.25, 0.25], 6)
    m.beam("Wood", (3.0, -3.7, 8.0), (5.0, -3.9, 4.0), 0.14, 0.14) if False else None
    m.sweep("Wood", [(6.0, -3.9, 4.0), (6.4, -3.9, 9.0)], [0.12, 0.1], 6)
    for k in range(3):
        m.sweep("Trim", [(6.4 + (k - 1) * 0.35, -3.9, 9.0), (6.4 + (k - 1) * 0.35, -3.9, 10.2)], [0.06, 0.04], 4)


# ----------------------------------------------------------------------------------------------
# Panneaux, bornes, enseignes
# ----------------------------------------------------------------------------------------------

def arrow_board(m, c, length, h, direction, yaw, key="Wood"):
    with m.at(c, rz=yaw):
        s = direction
        pts = [(-s * length / 2, -0.15, -h / 2), (s * (length / 2 - h * 0.6), -0.15, -h / 2), (s * length / 2, -0.15, 0),
               (s * (length / 2 - h * 0.6), -0.15, h / 2), (-s * length / 2, -0.15, h / 2)]
        m.extrude(key, pts, (0, -0.35, 0))
        m.extrude("Trim", [(x * 1.0, 0.1, z * 1.0) for x, _, z in [(p[0] * 0.98, 0, p[2] * 0.98) for p in pts]], (0, 0.18, 0)) if False else None
        for i in range(4):
            w = (length - h * 0.9) * (0.35 + 0.13 * ((i * 3) % 4))
            m.box("Trim", (-s * (length / 2 - h * 0.3 - w / 2) * 1.0 + s * 0.0, -0.62, h * 0.22 - (i % 2) * h * 0.4), (w, 0.1, h * 0.12)) if i < 2 else None
        m.studs("Trim", [(-s * (length / 2 - 0.35), -0.55, h / 2 - 0.3), (-s * (length / 2 - 0.35), -0.55, -h / 2 + 0.3)], 0.12)
        m.box("Trim", (-s * (length / 2 - 0.8), -0.5, 0), (0.18, 0.1, h), bev=0.02)


@model("panneau_route", "signalisation", TOUS, "Poteau de carrefour : trois planches fleches ferrees aux inscriptions gravees, toit a bardeaux, base de pierres, gaine de fer.")
def panneau_route(m):
    for i, (a, b, s) in enumerate(((0.0, 0.8, 0.5), (1.2, 1.4, 0.4), (2.4, 1.1, 0.5), (3.6, 1.6, 0.35), (5.0, 1.2, 0.4))):
        m.rock("Stone", (math.cos(a) * 1.6, math.sin(a) * 1.6, 0.4), (0.9, 0.8, 0.55), i, 0.3, 1)
    m.sweep("Wood", [(0, 0, 0), (0, 0, 6.0), (0, 0, 12.6)], [0.62, 0.52, 0.46], 8)
    for z in (1.4, 6.0):
        m.torus("Trim", (0, 0, z), 0.62, 0.09, 10, 4)
    for z, ln, yaw, d in ((10.2, 6.6, 0.3, 1), (8.0, 5.6, -0.5, -1), (5.8, 6.0, 1.2, 1)):
        arrow_board(m, (0, 0, z), ln, 1.6, d, yaw)
    m.lathe("Roof", shingled_cone(1.6, 12.4, 1.4, 2, 0.15, 0.12), 4, phase=PI / 4)
    m.blob("Trim", (0, 0, 14.0), (0.2, 0.2, 0.2), 3, 6)
    m.beam("Wood", (0, 0, 3.0), (-1.7, -0.9, 0.2), 0.4, 0.4, bev=0.04) if False else None
    moss_patches(m, [(1.2, 0.6, 0.55)], 0.5, 1)


@model("borne_milliaire", "signalisation", TOUS, "Borne milliaire de pierre : fut tronconique, chapiteau arrondi, bandeaux graves, numero en creux, mousse.")
def borne_milliaire(m):
    m.col(Accent=(86, 112, 56))
    m.box("Stone", (0, 0, 0.6), (3.8, 3.8, 1.2), bev=0.2)
    m.lathe("Stone", [(1.7, 1.2), (1.45, 4.5), (1.5, 5.0), (1.2, 5.3)], 10, fr=lambda th, z: 1 + 0.02 * math.sin(7 * th))
    m.lathe("Stone", [(1.2, 5.3), (1.5, 5.5), (1.5, 5.9), (1.3, 6.1), (1.0, 6.5), (0.5, 6.9), (0, 7.0)], 10)
    m.box("Wall", (0, -1.4, 3.4), (1.5, 0.12, 2.2), bev=0.04) if False else None
    for i, w in enumerate((0.9, 0.5, 0.7)):
        m.box("Trim", (0, -1.52, 3.9 - i * 0.55), (w, 0.1, 0.25), bev=0.0)
    m.box("Trim", (0, -1.52, 4.8), (1.2, 0.1, 0.12))
    m.torus("Stone", (0, 0, 5.1), 1.45, 0.1, 10, 4)
    moss_patches(m, [(0.8, 1.0, 1.25), (-1.4, -0.4, 0.2)], 0.55, 1)
    m.rock("Accent", (1.0, -1.2, 3.0), (0.4, 0.15, 0.9), 2, 0.2, 1)


def sign_board(m, w, h, y0, z0, icon):
    """Enseigne suspendue : bras de fer a volutes, chaines, planche decoupee, icone en relief des deux cotes."""
    m.box("Wall", (0, 0.9, z0 + 1.0), (3.2, 1.6, 6.6), bev=0.1)
    m.box("Trim", (0, 0.0, z0 + 1.0), (0.7, 0.4, 2.0), bev=0.04)
    m.studs("Trim", [(0, -0.22, z0 + 0.3), (0, -0.22, z0 + 1.7)], 0.12)
    p = [Vector((0, 0.1, z0 + 0.4)), Vector((0, -2.0, z0 + 0.8)), Vector((0, -4.5, z0 + 0.8)), Vector((0, y0 - w / 2 - 0.4, z0 + 0.5))]
    m.sweep("Trim", [bez3(*p, t / 10) for t in range(11)], [0.2] * 11, 6)
    scroll(m, "Trim", (0, -1.4, z0 + 0.0), 1.2, 0.2, 1.4, (1, 2), 0.14, start=PI / 2, direction=1)
    m.sweep("Trim", [(0, y0 - w / 2 - 0.4, z0 + 0.5), (0, y0 - w / 2 - 0.9, z0 + 0.9), (0, y0 - w / 2 - 1.1, z0 + 0.4)], [0.12] * 3, 5)
    for yy in (y0 - w / 2 + 0.5, y0 + w / 2 - 0.5):
        m.sweep("Trim", [(0, yy, z0 + 0.85), (0, yy, z0 - 0.5)], [0.07, 0.07], 5)
        m.torus("Trim", (0, yy, z0 - 0.35), 0.18, 0.05, 8, 4, rot=(0, PI / 2, 0))
    zc = z0 - 0.7 - h / 2
    pts = [(0.0, y0 - w / 2, zc - h * 0.3), (0.0, y0 - w / 2 + 0.5, zc - h * 0.5), (0.0, y0 + w / 2 - 0.5, zc - h * 0.5), (0.0, y0 + w / 2, zc - h * 0.3),
           (0.0, y0 + w / 2, zc + h * 0.35), (0.0, y0 + w / 2 - 0.9, zc + h * 0.5), (0.0, y0, zc + h * 0.42), (0.0, y0 - w / 2 + 0.9, zc + h * 0.5), (0.0, y0 - w / 2, zc + h * 0.35)]
    m.extrude("Wood", [(-0.22, y, z) for _, y, z in pts], (0.44, 0, 0))
    rim = [(x, y * 1.0, z) for x, y, z in pts]
    for sx in (-1, 1):
        for a, b in zip(rim, rim[1:] + rim[:1]):
            m.beam("Trim", (sx * 0.27, a[1], a[2]), (sx * 0.27, b[1], b[2]), 0.16, 0.1, up=(1, 0, 0))
    for sgn in (1, -1):
        with m.mirror(0) if sgn < 0 else m.at():
            icon(m, 0.24, y0, zc, w, h)


@model("enseigne_auberge", "enseignes", VILLE, "Enseigne d'auberge ferronnee : chope ecumante et epis sur planche decoupee, bras a volutes, plaque d'ancrage murale.")
def enseigne_auberge(m):
    m.col(Accent=(222, 168, 60), Roof=(122, 70, 40))

    def icon(m, x, y0, zc, w, h):
        m.lathe("Accent", [(0.9, 0), (1.0, 1.6), (0.95, 1.8), (0.0, 1.8)], 10, (x, y0, zc - 1.2), rot=(0, 0, 0), scale=(0.35, 1, 1))
        m.lathe("Wall", [(0.0, 1.8), (0.95, 1.8), (1.05, 2.1), (0.7, 2.4), (0.3, 2.35), (0, 2.2)], 10, (x, y0, zc - 1.2), scale=(0.35, 1, 1))
        m.torus("Accent", (x, y0 + 1.15, zc - 0.4), 0.45, 0.1, 8, 4, rot=(0, PI / 2, 0))
        m.box("Roof", (x, y0 - 1.0, zc + 1.6), (0.12, 2.2, 0.35), bev=0.0) if False else None
    sign_board(m, 6.0, 5.6, -7.6, 8.0, icon)


@model("enseigne_forgeron", "enseignes", VILLE, "Enseigne de forgeron : enclume et marteau en fer sur planche, bras ferronne, chaines et plaque murale.")
def enseigne_forgeron(m):
    m.col(Accent=(222, 168, 60))

    def icon(m, x, y0, zc, w, h):
        m.box("Trim", (x, y0, zc - 1.0), (0.45, 2.4, 0.5), bev=0.04)
        m.box("Trim", (x, y0 - 0.2, zc - 0.6), (0.45, 3.2, 0.5), bev=0.04)
        m.box("Trim", (x, y0, zc - 1.5), (0.45, 1.4, 0.5), bev=0.04)
        m.cone("Trim", (x, y0 + 1.9, zc - 0.6), 0.25, 1.2, 6, rot=(0, 0, PI / 2 * 0) if False else (-PI / 2, 0, 0))
        m.beam("Trim", (x, y0 - 0.9, zc + 0.8), (x, y0 + 0.9, zc + 1.6), 0.3, 0.3)
        m.box("Trim", (x, y0 + 1.3, zc + 1.7), (0.5, 1.0, 0.9), bev=0.05)
        m.beam("Accent", (x, y0 - 0.9, zc + 0.8), (x, y0 - 0.9, zc + 0.9), 0.1, 0.1) if False else None
        for k in range(5):
            m.cone("Accent", (x, y0 - 1.6 + k * 0.1, zc + 0.9 + k * 0.4), 0.14, 0.4, 4, rot=(0, 0.0, 0.0))
    sign_board(m, 6.0, 5.6, -7.6, 8.0, icon)


@model("enseigne_apothicaire", "enseignes", VILLE, "Enseigne d'apothicaire : fiole (Glass) sur mortier en relief, feuille de soin, planche decoupee et bras a volutes.")
def enseigne_apothicaire(m):
    m.col(Accent=(86, 150, 80), Glass=(110, 200, 190))

    def icon(m, x, y0, zc, w, h):
        m.lathe("Accent", [(0.0, 0), (1.1, 0.0), (1.2, 0.6), (0.9, 0.8), (0.0, 0.8)], 10, (x, y0, zc - 1.9), scale=(0.3, 1, 1))
        m.lathe("Glass", [(0.0, 0), (0.9, 0.0), (1.1, 0.8), (0.9, 1.6), (0.45, 2.1), (0.3, 3.0), (0.4, 3.1), (0.0, 3.1)], 10, (x, y0, zc - 1.1), scale=(0.3, 1, 1))
        m.blob("Accent", (x, y0 + 0.0, zc + 0.2), (0.18, 0.6, 0.5), 3, 6) if False else None
        m.extrude("Accent", [(x, y0 - 1.1, zc + 1.5), (x, y0 - 0.3, zc + 2.0), (x, y0 + 0.9, zc + 1.6), (x, y0 + 0.2, zc + 1.0)], (0.1, 0, 0))
    sign_board(m, 5.6, 6.0, -7.4, 8.0, icon)


@model("enseigne_boulanger", "enseignes", VILLE, "Enseigne de boulanger : miche et epi de ble en relief, planche decoupee, bras ferronne a volutes.")
def enseigne_boulanger(m):
    m.col(Accent=(214, 156, 70), Roof=(180, 130, 60))

    def icon(m, x, y0, zc, w, h):
        m.blob("Accent", (x, y0, zc - 1.0), (0.4, 1.9, 1.0), 4, 10, rough=0.08, seed=3)
        for k in range(3):
            m.box("Wood", (x + 0.2, y0 - 0.9 + k * 0.9, zc - 0.65), (0.1, 0.12, 0.7), rx=0.5, bev=0.0) if False else None
            m.extrude("Wood", [(x + 0.3, y0 - 1.0 + k * 0.9, zc - 0.6), (x + 0.3, y0 - 0.8 + k * 0.9, zc - 0.6), (x + 0.3, y0 - 0.45 + k * 0.9, zc - 1.2), (x + 0.3, y0 - 0.65 + k * 0.9, zc - 1.2)], (0.1, 0, 0))
        m.sweep("Accent", [(x, y0, zc + 0.1), (x, y0, zc + 2.0)], [0.08, 0.05], 5)
        for k in range(5):
            for s in (-1, 1):
                m.blob("Accent", (x, y0 + s * 0.22, zc + 0.6 + k * 0.32), (0.12, 0.12, 0.22), 3, 5, rot=(0, 0, 0))
    sign_board(m, 5.6, 5.8, -7.4, 8.0, icon)


# ----------------------------------------------------------------------------------------------
# Ponts (modules a poser bout a bout le long de X)
# ----------------------------------------------------------------------------------------------

@model("pont_pierre_arc", "ponts", TEMPERE + ["fjords", "cote_rocheuse", "lacs_altitude", "steppe"], "Module de pont de pierre en arc (28 x 13 x 13) : voussoirs, clef, parapets a chaperon, parement appareille ; bout a bout sur piles de 8 studs.", extra=" Longueur de module : 28 studs (axe X).")
def pont_pierre_arc(m):
    m.col(Accent=(84, 112, 54), Wall=(190, 182, 164))
    prof = [(-14, 0), (-10, 0)] + [(math.cos(a) * 10, 0.5 + math.sin(a) * 10) for a in [PI - PI * i / 20 for i in range(21)]] + [(10, 0), (14, 0), (14, 12.5), (-14, 12.5)]
    m.extrude("Stone", [(x, -5.4, z) for x, z in prof], (0, 10.8, 0))
    for sy in (-1, 1):
        yf = sy * 5.5
        voussoirs(m, "Wall", 0, 0.5, 10.0, 11.5, 0.9, 17, yf + sy * 0.15, 0, PI)
        m.box("Wall", (0, yf + sy * 0.15, 12.1), (28.2, 0.9, 0.6), bev=0.08)
        block_wall(m, "Wall", -13.9, -11.6, yf + sy * 0.2, 0.2, 11, 1.1, 1, 0.3, seed=1, facing=sy)
        block_wall(m, "Wall", 11.6, 13.9, yf + sy * 0.2, 0.2, 11, 1.1, 1, 0.3, seed=2, facing=sy)
        m.box("Stone", (0, sy * 5.7, 13.6), (28.0, 1.1, 2.0), bev=0.1)
        m.box("Wall", (0, sy * 5.7, 14.8), (28.0, 1.5, 0.5), bev=0.08)
        for sx in (-1, 1):
            m.box("Stone", (sx * 13.4, sy * 5.7, 14.2), (1.5, 1.7, 3.4), bev=0.12)
            m.box("Wall", (sx * 13.4, sy * 5.7, 16.1), (1.9, 2.1, 0.5), bev=0.1)
    m.box("Wall", (0, 0, 12.6), (28, 10.8, 0.3), bev=0.05)
    for r in range(10):
        for c in range(14):
            if (r + c) % 3 == 0:
                m.box("Stone", (-13 + c * 2.0 + (r % 2), -4.6 + r * 1.02, 12.85), (1.7, 0.9, 0.2), bev=0.04)
    moss_patches(m, [(-9, -5.9, 0.9), (9.5, 5.9, 0.8), (0, -5.95, 1.0), (-12, 5.9, 6.0)], 0.8, 5)


@model("pont_bois_couvert", "ponts", TEMPERE + ["taiga", "fjords", "foret_givree", "vallee_fluviale"], "Module de pont de bois couvert (24 x 12 x 17) : fermes en treillis, tablier a lames, toit a bardeaux, chevrons apparents ; bout a bout.", extra=" Longueur de module : 24 studs (axe X).")
def pont_bois_couvert(m):
    m.col(Roof=(120, 70, 50), Accent=(84, 110, 52), Stone=(140, 134, 122))
    for sx in (-1, 1):
        m.box("Stone", (sx * 11.2, 0, 1.5), (3.2, 10.4, 3.0), bev=0.15)
    for i in range(20):
        m.box("Wood", (-11.4 + i * 1.2, 0, 3.2), (1.12, 9.6, 0.5), bev=0.04)
    for y in (-4.0, -2.0, 0, 2.0, 4.0):
        m.beam("Wood", (-12.0, y, 2.5), (12.0, y, 2.5), 0.7, 0.7, bev=0.05)
    for sy in (-1, 1):
        y = sy * 4.8
        m.beam("Wood", (-12, y, 3.6), (12, y, 3.6), 0.8, 0.8, bev=0.06)
        m.beam("Wood", (-12, y, 10.8), (12, y, 10.8), 0.8, 0.8, bev=0.06)
        for k in range(9):
            x = -12 + k * 3.0
            m.beam("Wood", (x, y, 3.6), (x, y, 10.8), 0.7, 0.7, bev=0.05)
            if k < 8:
                a, b = ((x, y, 3.8), (x + 3.0, y, 10.6)) if k % 2 == 0 else ((x, y, 10.6), (x + 3.0, y, 3.8))
                m.beam("Wood", a, b, 0.55, 0.5, bev=0.04)
            m.studs("Trim", [(x, y + sy * 0.45, 4.2), (x, y + sy * 0.45, 10.2)], 0.14, normal=(0, sy, 0))
        for r in range(3):
            m.box("Wood", (0, sy * 5.0, 5.2 + r * 0.9), (23.6, 0.2, 0.7), bev=0.03)
    for k in range(9):
        x = -12 + k * 3.0
        m.beam("Wood", (x, -4.8, 10.9), (x, 0, 14.1), 0.5, 0.5, bev=0.04)
        m.beam("Wood", (x, 4.8, 10.9), (x, 0, 14.1), 0.5, 0.5, bev=0.04)
        m.beam("Wood", (x, -4.8, 10.9), (x, 4.8, 10.9), 0.55, 0.55, bev=0.04)
    gable(m, "Roof", -12.6, 12.6, 5.6, 10.9, 4.0, rows=5, lip=0.6, t=0.25, thick=0.6)
    moss_patches(m, [(-10.5, 3.5, 3.2), (8.0, -3.5, 3.6)], 0.7, 2)


@model("pont_bois_simple", "ponts", TEMPERE + ["taiga", "toundra", "marais_tempere", "mangrove", "jungle", "foret_bambous"], "Module de passerelle de bois (20 x 9 x 8) : planches clouees, longerons, garde-corps a lisses, chevalets en A, croix de Saint-Andre.", extra=" Longueur de module : 20 studs (axe X).")
def pont_bois_simple(m):
    m.col(Accent=(84, 110, 52))
    rng = m.rng
    for i in range(18):
        m.box("Wood", (-9.5 + i * 1.12, rng.uniform(-0.1, 0.1), 6.3 + rng.uniform(-0.02, 0.02)), (1.0, 7.6, 0.38), rz=rng.uniform(-0.02, 0.02), bev=0.04)
        m.studs("Trim", [(-9.5 + i * 1.12, y, 6.52) for y in (-3.3, 3.3)], 0.1, normal=(0, 0, 1))
    for y in (-3.2, 0, 3.2):
        m.beam("Wood", (-10, y, 5.5), (10, y, 5.5), 0.8, 0.8, bev=0.06)
    for sy in (-1, 1):
        for k in range(6):
            x = -9 + k * 3.6
            m.beam("Wood", (x, sy * 3.9, 5.8), (x, sy * 3.9, 9.2), 0.55, 0.55, bev=0.05)
        m.beam("Wood", (-10, sy * 3.9, 9.3), (10, sy * 3.9, 9.3), 0.5, 0.45, bev=0.04)
        m.beam("Wood", (-10, sy * 3.9, 7.7), (10, sy * 3.9, 7.7), 0.4, 0.35, bev=0.04)
        for k in range(5):
            x0 = -9 + k * 3.6
            m.beam("Wood", (x0, sy * 4.0, 6.0), (x0 + 3.6, sy * 4.0, 9.0), 0.25, 0.2)
            m.beam("Wood", (x0, sy * 4.0, 9.0), (x0 + 3.6, sy * 4.0, 6.0), 0.25, 0.2)
    for x in (-8.0, 0.0, 8.0):
        for sy in (-1, 1):
            m.beam("Wood", (x - 0.9, sy * 3.2, 0.0), (x, sy * 3.2, 5.5), 0.8, 0.8, bev=0.06)
            m.beam("Wood", (x + 0.9, sy * 3.2, 0.0), (x, sy * 3.2, 5.5), 0.8, 0.8, bev=0.06)
            m.rock("Stone", (x, sy * 3.2, 0.2), (1.8, 1.3, 0.5), int(x) + 3, 0.25, 1)
        m.beam("Wood", (x, -3.2, 2.0), (x, 3.2, 3.2), 0.3, 0.3)
        m.beam("Wood", (x, -3.2, 3.2), (x, 3.2, 2.0), 0.3, 0.3)
    moss_patches(m, [(-4, 0, 6.55), (6, -2.5, 6.55), (-8, 3.0, 6.55)], 0.6, 6)


@model("pont_suspendu", "ponts", ["jungle", "foret_nuages", "canyons_mesas", "gouffres_profonds", "hauts_pics_enneiges", "fjords", "iles_flottantes", "bois_feerique", "archipel_tropical", "foret_bambous"], "Module de pont suspendu a cordes (24 x 6 x 9) : lames de bois sur cables, main courante et filets, suspentes ; se relie au pylone.", extra=" Longueur de module : 24 studs (axe X).")
def pont_suspendu(m):
    m.col(Wood=(130, 94, 60), Accent=(180, 150, 100))
    rng = m.rng

    def sag(x, a):
        return -a * (1 - (x / 12) ** 2)
    for i in range(26):
        x = -11.7 + i * 0.94
        m.box("Wood", (x, rng.uniform(-0.05, 0.05), 3.4 + sag(x, 1.0)), (0.75, 4.2, 0.28), rz=rng.uniform(-0.04, 0.04), bev=0.04)
    xs = [-12 + 24 * t / 12 for t in range(13)]
    for sy in (-1, 1):
        m.sweep("Accent", [(x, sy * 2.2, 3.2 + sag(x, 1.0)) for x in xs], [0.14] * 13, 6)
        m.sweep("Accent", [(x, sy * 2.3, 6.6 + sag(x, 0.4)) for x in xs], [0.16] * 13, 6)
        for k in range(13):
            x = -12 + 2.0 * k
            m.sweep("Accent", [(x, sy * 2.2, 3.2 + sag(x, 1.0)), (x, sy * 2.3, 6.6 + sag(x, 0.4))], [0.07, 0.07], 5)
        for z in (4.4, 5.5):
            m.sweep("Accent", [(x, sy * 2.25, z + sag(x, 0.8)) for x in xs], [0.06] * 13, 4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.beam("Wood", (sx * 12, sy * 2.2, 2.0), (sx * 12, sy * 2.2, 7.4), 0.55, 0.55, bev=0.05)
            m.blob("Wood", (sx * 12, sy * 2.2, 7.6), (0.38, 0.38, 0.38), 3, 6)
        m.beam("Wood", (sx * 12, -2.2, 3.1), (sx * 12, 2.2, 3.1), 0.5, 0.5, bev=0.04)


@model("pont_suspendu_pylone", "ponts", ["jungle", "foret_nuages", "canyons_mesas", "gouffres_profonds", "hauts_pics_enneiges", "fjords", "iles_flottantes", "bois_feerique", "archipel_tropical", "foret_bambous"], "Pylone du pont suspendu : deux montants de bois a entretoises sur piles de pierre, selles de cables, base maconnee et tablier de raccord.")
def pont_suspendu_pylone(m):
    m.col(Accent=(180, 150, 100), Wood=(130, 94, 60))
    m.box("Stone", (0, 0, 1.2), (7.0, 8.0, 2.4), bev=0.2)
    block_wall(m, "Stone", -3.4, 3.4, -4.0, 0.0, 3, 0.8, 4, 0.3, seed=1)
    for sy in (-1, 1):
        y = sy * 2.4
        m.box("Stone", (0, y, 4.0), (2.4, 2.0, 3.2), taper=0.85, bev=0.12)
        m.beam("Wood", (0, y, 5.2), (0, y, 22.0), 1.7, 1.7, bev=0.1, taper=0.8)
        m.box("Wood", (0, y, 22.3), (2.4, 2.4, 0.6), bev=0.1)
        m.torus("Trim", (0, y, 8.0), 1.0, 0.1, 10, 4)
        m.torus("Trim", (0, y, 16.0), 0.9, 0.1, 10, 4)
        m.cone("Trim", (0, y, 22.6), 0.6, 2.2, 6)
        for sx in (-1, 1):
            pts = [bez(Vector((0, y, 22.6)), Vector((sx * 6, y, 20.0)), Vector((sx * 12, y, 6.6)), t / 10) for t in range(11)]
            m.sweep("Accent", pts, [0.2] * 11, 6)
    for z in (6.0, 12.0, 19.0):
        m.beam("Wood", (0, -2.4, z), (0, 2.4, z), 1.2, 0.9, bev=0.05)
    m.beam("Wood", (0, -2.4, 6.0), (0, 2.4, 12.0), 0.5, 0.5)
    m.beam("Wood", (0, 2.4, 6.0), (0, -2.4, 12.0), 0.5, 0.5)
    m.beam("Wood", (0, -2.4, 12.0), (0, 2.4, 19.0), 0.5, 0.5)
    m.beam("Wood", (0, 2.4, 12.0), (0, -2.4, 19.0), 0.5, 0.5)
    m.box("Wood", (0, 0, 2.7), (8.0, 4.8, 0.4), bev=0.05)
    for sx in (-1, 1):
        m.box("Wood", (sx * 5.2, 0, 3.0), (3.0, 4.4, 0.3))


# ----------------------------------------------------------------------------------------------
# Remparts et porte
# ----------------------------------------------------------------------------------------------

def merlons(m, x0, x1, y, z, n, depth=1.4, h=2.6, key="Stone"):
    step = (x1 - x0) / n
    for i in range(n):
        xc = x0 + (i + 0.5) * step
        m.box(key, (xc, y, z + h / 2), (step * 0.58, depth, h), bev=0.1)
        m.box(key, (xc, y, z + h + 0.12), (step * 0.66, depth + 0.3, 0.3), bev=0.05, taper=0.95)


@model("rempart_droit", "remparts", VILLE + ["champ_bataille_ancien"], "Module de rempart (24 x 7 x 18) : parement appareille, chemin de ronde, merlons, corbeaux, contreforts ; bout a bout.", extra=" Longueur de module : 24 studs (axe X).")
def rempart_droit(m):
    m.col(Wall=(176, 168, 152), Stone=(150, 143, 130), Accent=(84, 110, 52))
    m.box("Wall", (0, 0, 7.0), (24, 5.6, 14.0), taper=(1.0, 0.94), bev=0.2)
    m.box("Wall", (0, 0, 0.7), (24, 6.8, 1.4), bev=0.2)
    for sy in (-1, 1):
        block_wall(m, "Stone", -11.9, 11.9, sy * 2.85, 1.4, 11, 1.05, 6, 0.3, seed=5 + sy, facing=sy)
    m.box("Stone", (0, 0, 14.3), (24, 7.0, 0.7), bev=0.12)
    for k in range(13):
        for sy in (-1, 1):
            m.box("Stone", (-12 + k * 2.0, sy * 3.0, 13.4), (1.0, 1.0, 1.4), bev=0.08, taper=(1.0, 0.7))
    for sy in (-1, 1):
        merlons(m, -12, 12, sy * 3.1, 14.65, 6)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Wall", (sx * 7.6, sy * 3.7, 4.0), (2.4, 1.6, 8.0), taper=(0.8, 0.5), bev=0.12)
    moss_patches(m, [(-9.5, -3.2, 1.0), (4.0, -3.2, 1.2), (10.0, 3.2, 1.0)], 0.9, 4)
    for i in range(10):
        m.box("Wood", (-10.8 + i * 2.4, 0, 14.72), (2.2, 2.2, 0.12), bev=0.02)


@model("rempart_tour", "remparts", VILLE + ["champ_bataille_ancien"], "Tour de rempart ronde (diam. 18, haut. 42) : parement en anneaux, meurtrieres, couronne a creneaux, toit conique a bardeaux, hourd de bois.")
def rempart_tour(m):
    m.col(Wall=(176, 168, 152), Stone=(150, 143, 130), Roof=(130, 74, 54))
    m.lathe("Wall", [(0, 0), (8.6, 0), (8.6, 1.2), (8.0, 1.6), (7.6, 10.0), (7.4, 21.0), (8.6, 22.0), (8.6, 23.0), (0, 23.0)], 20)
    for row in range(16):
        n = 18
        for k in range(n):
            th = (k + (row % 2) * 0.5) / n * TAU
            r = lerp(8.0, 7.55, min(1.0, row / 9)) if row < 9 else 7.5
            m.box("Stone", (math.cos(th) * (r + 0.15), math.sin(th) * (r + 0.15), 2.0 + row * 1.2 + 0.55), (0.35, TAU * r / n * 0.9, 1.05), rz=th)
    for k in range(5):
        th = k / 5 * TAU + 0.3
        m.box("Trim", (math.cos(th) * 7.7, math.sin(th) * 7.7, 12.0 + (k % 2) * 4), (0.3, 0.3, 2.4), rz=th)
    for k in range(16):
        th = k / 16 * TAU
        m.box("Stone", (math.cos(th) * 9.0, math.sin(th) * 9.0, 25.0), (1.4, TAU * 9.0 / 16 * 0.55, 2.6), rz=th, bev=0.1)
    for k in range(8):
        th = k / 8 * TAU
        m.beam("Wood", (math.cos(th) * 7.9, math.sin(th) * 7.9, 23.2), (math.cos(th) * 7.9, math.sin(th) * 7.9, 27.6), 0.7, 0.7, bev=0.06)
    m.lathe("Roof", shingled_cone(9.6, 27.0, 11.0, 9, 0.5, 0.22), 16)
    m.lathe("Trim", [(0, 38.0), (0.25, 38.0), (0.2, 40.0), (0.8, 40.6), (0.0, 42.0)], 8)
    m.sweep("Trim", [(0, 0, 40.0), (0.2, 0, 41.2), (1.8, 0, 41.4)], [0.08] * 3, 5)
    m.box("Wood", (0, -7.7, 3.3), (3.2, 0.5, 5.2), bev=0.1)
    m.box("Trim", (0, -8.0, 3.3), (3.4, 0.2, 0.3))
    m.studs("Trim", [(x, -8.05, z) for x in (-1.0, 1.0) for z in (1.2, 3.3, 5.0)], 0.13)


@model("porte_ville", "remparts", VILLE + ["champ_bataille_ancien"], "Porte de ville (46 x 20 x 44) : deux tours a cones, arc a voussoirs, vantaux cloutes a bandes de fer, herse levee, machicoulis, braseros (Glow).")
def porte_ville(m):
    m.col(Wall=(176, 168, 152), Stone=(150, 143, 130), Roof=(120, 70, 54), Glow=(255, 190, 90))
    for sx in (-1, 1):
        cx = sx * 15.5
        m.lathe("Wall", [(0, 0), (8.6, 0), (8.6, 1.4), (7.8, 1.8), (7.6, 26.0), (8.8, 27.0), (8.8, 28.0), (0, 28.0)], 16, (cx, 0, 0))
        for row in range(8):
            n = 12
            for k in range(n):
                th = (k + (row % 2) * 0.5) / n * TAU
                m.box("Stone", (cx + math.cos(th) * 7.9, math.sin(th) * 7.9, 2.0 + row * 1.7 + 0.8), (0.32, TAU * 7.8 / n * 0.9, 1.5), rz=th)
        for k in range(14):
            th = k / 14 * TAU
            m.box("Stone", (cx + math.cos(th) * 9.0, math.sin(th) * 9.0, 29.4), (1.3, TAU * 9.0 / 14 * 0.55, 2.4), rz=th, bev=0.08)
        m.lathe("Roof", shingled_cone(9.6, 29.4, 11.0, 8, 0.5, 0.22), 14, (cx, 0, 0))
        m.lathe("Trim", [(0, 40.4), (0.25, 40.4), (0.2, 42.0), (0.7, 42.6), (0.0, 44.0)], 8, (cx, 0, 0))
        for z in (10.0, 18.0):
            m.box("Trim", (cx, -7.9, z), (0.3, 0.3, 2.4))
    m.box("Wall", (0, 0, 14.0), (22, 15.0, 28.0), bev=0.2)
    for sy in (-1, 1):
        block_wall(m, "Stone", -10.9, 10.9, sy * 7.55, 0.5, 12, 2.2, 5, 0.3, seed=7 + sy, facing=sy)
        voussoirs(m, "Stone", 0, 10.0, 5.2, 6.8, 1.2, 15, sy * 7.8, 0, PI)
    m.box("Stone", (0, -7.8, 17.6), (2.0, 1.6, 2.0), bev=0.1)
    m.box("Stone", (0, 0, 29.2), (24, 15.6, 0.8), bev=0.1)
    m.box("Stone", (0, -7.9, 27.0), (24, 1.4, 1.0), bev=0.1)
    for k in range(13):
        m.box("Stone", (-11 + k * 1.84, -8.2, 25.4), (0.9, 1.0, 1.7), bev=0.06, taper=(1.0, 0.7))
    merlons(m, -12, 12, -7.3, 29.6, 8, 1.4, 2.4)
    merlons(m, -12, 12, 7.3, 29.6, 8, 1.4, 2.4)
    for sx in (-1, 1):
        m.box("Wood", (sx * 2.6, -6.6, 5.0), (5.0, 0.7, 10.0), bev=0.08)
        for z in (2.0, 5.0, 8.0):
            m.beam("Trim", (sx * 0.2, -7.05, z), (sx * 5.0, -7.05, z), 0.3, 0.12, up=(0, -1, 0))
        m.studs("Trim", [(sx * (0.5 + 0.9 * i), -7.1, 1.4 + 1.5 * j) for i in range(5) for j in range(6)], 0.1)
        m.torus("Trim", (sx * 1.0, -7.15, 4.8), 0.55, 0.1, 10, 4, rot=(PI / 2, 0, 0))
    for i in range(6):
        m.beam("Trim", (-4.4 + i * 1.76, -3.8, 10.5), (-4.4 + i * 1.76, -3.8, 17.0), 0.22, 0.22)
        m.cone("Trim", (-4.4 + i * 1.76, -3.8, 10.5), 0.14, 0.7, 4, rot=(PI, 0, 0))
    for z in (11.0, 13.0, 15.0):
        m.beam("Trim", (-5.0, -3.8, z), (5.0, -3.8, z), 0.2, 0.2)
    for sx in (-1, 1):
        m.box("Stone", (sx * 11.2, -9.4, 5.4), (2.4, 2.4, 1.0), bev=0.1)
        m.torus("Trim", (sx * 11.2, -9.4, 6.1), 1.0, 0.12, 10, 4)
        m.blob("Glow", (sx * 11.2, -9.4, 6.5), (0.95, 0.95, 0.5), 3, 8)


@model("escalier_monumental", "architecture", VILLE + ["champ_bataille_ancien"], "Escalier monumental (36 x 30 x 15) : 28 marches, balustrades a balustres tournes, piles a urnes et braseros (Glow), mousse.")
def escalier_monumental(m):
    m.col(Wall=(214, 206, 186), Accent=(84, 110, 52), Glow=(255, 190, 90))
    n, run, rise = 28, 0.95, 0.5
    for i in range(n):
        m.box("Stone", (0, 13.0 - i * run, (i + 1) * rise / 2), (30.0, run * 1.02, (i + 1) * rise), bev=0.06)
    for sx in (-1, 1):
        x = sx * 16.0
        m.extrude("Stone", [(x - 1.1, y, z) for y, z in ((13.9, 0.0), (13.9, 4.2), (13.9 - n * run, 4.2 + n * rise - 1.0), (13.9 - n * run, 0.0))], (2.2, 0, 0))
        m.extrude("Wall", [(x - 1.3, y, z) for y, z in ((14.0, 4.2), (14.0, 4.7), (14.0 - n * run, 4.7 + n * rise - 1.0), (14.0 - n * run, 4.2 + n * rise - 1.0))], (2.6, 0, 0))
        for k in range(1, n // 2):
            i = k * 2 - 1
            m.lathe("Wall", [(0.0, 0), (0.45, 0.0), (0.38, 0.5), (0.55, 1.1), (0.4, 1.8), (0.5, 2.3), (0.0, 2.3)], 8, (x, 13.0 - i * run, 4.7 + (i + 0.5) * rise - 1.0 - 1.0 + 0.0 - 0.0 + 0.0 - 0.0 + 0.0 - 0.0 + 0.5))
        m.box("Stone", (x, 14.2, 3.2), (3.2, 3.0, 6.4), bev=0.15)
        m.box("Wall", (x, 14.2, 6.6), (3.8, 3.6, 0.5), bev=0.1)
        m.lathe("Trim", [(0, 6.9), (1.5, 6.9), (1.2, 7.8), (1.6, 8.6), (1.3, 8.6), (0.0, 8.0)], 10, (x, 14.2, 0))
        m.blob("Glow", (x, 14.2, 8.9), (1.1, 1.1, 0.7), 3, 8, rough=0.15, seed=3)
    m.box("Stone", (0, 15.2, 0.4), (36, 3.0, 0.8), bev=0.1)
    moss_patches(m, [(-6, 9.0, 1.6), (9, 2.0, 4.6), (-12, -4.0, 8.0), (3, -9.0, 10.6)], 1.0, 3)


# ----------------------------------------------------------------------------------------------
# Tombes, mausolee, kiosque
# ----------------------------------------------------------------------------------------------

@model("tombe_croix", "funeraire", TEMPERE + ["champ_bataille_ancien", "terres_corrompues", "foret_givree", "toundra"], "Tombe a croix celtique : dalle bordee, soubassement a degres, croix de pierre a anneau, lierre et mousse.")
def tombe_croix(m):
    m.col(Accent=(70, 100, 50))
    m.box("Stone", (0, 1.2, 0.3), (4.0, 7.0, 0.6), bev=0.12)
    for sx in (-1, 1):
        m.box("Stone", (sx * 1.8, 1.2, 0.8), (0.4, 7.2, 0.7), bev=0.08)
    m.box("Stone", (0, 3.6, 0.8), (4.0, 0.4, 0.7), bev=0.08)
    m.box("Stone", (0, -1.2, 0.8), (4.0, 0.4, 0.7), bev=0.08)
    m.box("Stone", (0, -0.2, 1.1), (3.2, 2.2, 1.0), bev=0.12)
    m.box("Stone", (0, -0.2, 2.0), (2.4, 1.6, 0.8), bev=0.1)
    m.box("Stone", (0, -0.2, 6.0), (0.9, 0.9, 7.4), bev=0.1, taper=0.82)
    m.box("Stone", (0, -0.2, 7.4), (4.6, 0.9, 0.9), bev=0.1)
    m.torus("Stone", (0, -0.2, 7.85), 1.35, 0.26, 16, 4, rot=(PI / 2, 0, 0))
    m.box("Stone", (0, -1.05, 1.1), (1.8, 0.06, 0.5))
    for i, (x, y) in enumerate(((-1.6, 3.2), (1.5, 1.0), (-1.4, -0.8), (0.2, 3.4))):
        m.rock("Accent", (x, y, 0.75), (0.9, 0.7, 0.3), i, 0.3, 1)
    m.sweep("Accent", [(0.5, -0.8, 2.4), (0.6, -0.7, 4.0), (0.3, -0.7, 5.4), (0.5, -0.7, 6.6)], [0.14, 0.12, 0.1, 0.08], 5)
    for k in range(10):
        m.blob("Accent", (0.45 + 0.14 * math.sin(k), -0.78, 2.5 + k * 0.42), (0.3, 0.1, 0.22), 3, 5)
    m.rock("Stone", (-2.6, 5.2, 0.35), (0.8, 0.6, 0.4), 3, 0.3, 1)


@model("tombe_stele", "funeraire", TEMPERE + ["champ_bataille_ancien", "terres_corrompues", "foret_givree", "toundra", "desert_rocheux"], "Stele funeraire a sommet arrondi : epitaphe en lignes, croix a anneau, dalle et petit autel de bougie (Glow), mousse.")
def tombe_stele(m):
    m.col(Glow=(255, 200, 110), Accent=(70, 100, 50), Trim=(96, 92, 88))
    m.box("Stone", (0, 1.4, 0.35), (3.6, 6.0, 0.7), bev=0.1)
    m.box("Stone", (0, 0, 0.9), (3.0, 1.4, 0.5), bev=0.1)
    pts = [(-1.2, 0.0)] + [(math.cos(a) * 1.2, 4.4 + math.sin(a) * 1.2) for a in [PI - PI * i / 10 for i in range(11)]] + [(1.2, 0.0)]
    m.extrude("Stone", [(x, -0.4, z + 1.1) for x, z in pts], (0, 0.8, 0))
    for i, w in enumerate((1.5, 1.8, 1.2, 1.6)):
        m.box("Trim", (0, -0.45, 4.2 - i * 0.6), (w, 0.08, 0.2))
    m.torus("Stone", (0, -0.45, 6.3), 0.5, 0.1, 12, 4, rot=(PI / 2, 0, 0))
    m.box("Trim", (0, -0.47, 6.3), (0.14, 0.05, 0.7))
    m.box("Trim", (0, -0.47, 6.3), (0.7, 0.05, 0.14))
    m.box("Stone", (0, -2.2, 0.95), (1.6, 1.0, 0.5), bev=0.08)
    m.lathe("Wall", [(0.3, 1.2), (0.3, 1.9), (0.0, 1.9)], 8, (0, -2.2, 0))
    m.blob("Glow", (0, -2.2, 2.1), (0.16, 0.16, 0.28), 3, 6)
    for i, (x, y) in enumerate(((-1.4, 2.8), (1.3, 3.8), (-1.3, 0.2))):
        m.rock("Accent", (x, y, 0.8), (0.8, 0.6, 0.25), i, 0.3, 1)


@model("sarcophage", "funeraire", TEMPERE + ["desert_dunes", "desert_rocheux", "champ_bataille_ancien", "terres_corrompues", "oasis"], "Sarcophage de pierre au gisant sculpte : cuve a reliefs, couvercle entrouvert, pieds, mousse.")
def sarcophage(m):
    m.col(Accent=(80, 106, 50), Wall=(190, 182, 164))
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.box("Stone", (sx * 3.4, sy * 1.5, 0.5), (1.2, 1.0, 1.0), bev=0.12)
    m.box("Stone", (0, 0, 2.2), (9.0, 4.0, 2.4), bev=0.2, taper=(0.98, 0.95))
    for k in range(5):
        m.box("Wall", (-3.2 + k * 1.6, -2.05, 2.2), (1.2, 0.18, 1.5), bev=0.04)
    m.box("Wall", (0, 0, 3.55), (9.6, 4.6, 0.5), bev=0.12)
    with m.at((0.6, 0.0, 3.8), rz=0.08):
        m.box("Stone", (0, 0, 0.5), (9.6, 4.4, 1.0), bev=0.18, taper=(0.92, 0.82))
        m.blob("Wall", (-3.2, 0, 1.3), (1.0, 0.8, 0.7), 4, 8)
        m.blob("Wall", (-1.0, 0, 1.2), (1.3, 1.0, 0.45), 4, 8)
        m.sweep("Wall", [(0.2, 0, 1.1), (2.0, 0, 1.0), (3.6, 0, 1.0)], [0.42, 0.38, 0.3], 7)
        m.box("Wall", (3.9, 0, 1.0), (0.8, 0.6, 0.5), bev=0.05)
        for sy in (-1, 1):
            m.sweep("Wall", [(-1.6, sy * 0.8, 1.2), (-0.4, sy * 0.5, 1.3), (0.6, sy * 0.15, 1.2)], [0.3, 0.27, 0.22], 6)
    moss_patches(m, [(-2.6, -2.0, 1.2), (3.0, 1.9, 4.3), (-1.0, 1.9, 4.3)], 0.7, 7)


@model("mausolee", "funeraire", VILLE + ["champ_bataille_ancien", "terres_corrompues"], "Mausolee a portique (28 x 22 x 26) : soubassement a degres, six colonnes cannelees, fronton, porte de bronze, lampes (Glow), toit a bardeaux.")
def mausolee(m):
    m.col(Wall=(214, 208, 192), Stone=(150, 144, 132), Trim=(120, 94, 56), Roof=(110, 120, 110), Glow=(150, 230, 255), Accent=(80, 104, 52))
    for i in range(4):
        m.box("Stone", (0, -1.0, 0.4 + i * 0.8), (28 - i * 2.4, 22 - i * 2.4, 0.8), bev=0.1)
    z0 = 3.2
    m.box("Wall", (0, 3.0, z0 + 6.0), (18.0, 12.0, 12.0), bev=0.15)
    block_wall(m, "Stone", -8.9, 8.9, -3.05, z0 + 0.2, 9, 1.2, 6, 0.25, seed=2)
    for k in range(6):
        with m.at((-8.0 + k * 3.2, -5.6, z0)):
            m.lathe("Wall", [(1.0, 0), (1.0, 0.4), (0.8, 0.6), (0.7, 0.9), (0.7, 11.2), (0.9, 11.5), (1.2, 12.0)], 12,
                    fr=lambda th, z: 1 - 0.07 * abs(math.sin(5 * th)) if 1.0 < z < 11.0 else 1.0)
            m.box("Wall", (0, 0, 12.2), (2.8, 2.8, 0.7), bev=0.08)
    m.box("Wall", (0, -5.6, z0 + 12.9), (19.8, 3.6, 1.2), bev=0.1)
    m.box("Stone", (0, -5.6, z0 + 13.8), (20.6, 4.4, 0.6), bev=0.1)
    m.extrude("Wall", [(-10.0, -7.7, z0 + 14.1), (10.0, -7.7, z0 + 14.1), (0, -7.7, z0 + 18.6)], (0, 5.6, 0))
    m.extrude("Stone", [(-8.0, -7.8, z0 + 14.7), (8.0, -7.8, z0 + 14.7), (0, -7.8, z0 + 17.8)], (0, 0.15, 0))
    m.blob("Glow", (0, -8.0, z0 + 15.9), (0.9, 0.2, 0.9), 3, 8)
    m.box("Wall", (0, 3.0, z0 + 12.4), (18.6, 12.6, 0.8), bev=0.08)
    with m.at((0, 3.0, 0), rz=PI / 2):
        gable(m, "Roof", -6.6, 6.6, 9.6, z0 + 12.8, 4.4, rows=5, lip=0.5, t=0.2, thick=0.5)
    m.box("Trim", (0, -2.9, z0 + 3.6), (4.4, 0.5, 7.2), bev=0.1)
    for sx in (-1, 1):
        m.box("Trim", (sx * 1.1, -3.2, z0 + 3.6), (2.1, 0.1, 6.6))
        m.studs("Trim", [(sx * (0.4 + 0.5 * i), -3.3, z0 + 1.0 + j * 1.2) for i in range(3) for j in range(5)], 0.1)
        m.lathe("Wall", [(0, 0), (0.8, 0), (0.5, 0.6), (0.9, 1.4), (0.8, 2.0), (0.0, 2.0)], 8, (sx * 11.5, -8.6, 3.2))
        m.blob("Glow", (sx * 11.5, -8.6, 5.5), (0.5, 0.5, 0.6), 3, 6)
    m.box("Wall", (0, -3.1, z0 + 7.5), (5.2, 0.6, 0.6), bev=0.05)
    moss_patches(m, [(-9, -9.0, 0.9), (10, -4.0, 0.9), (0, -10.0, 0.9)], 1.0, 2)


@model("kiosque", "architecture", VILLE, "Kiosque octogonal a musique (20 x 20 x 26) : estrade a degres, huit poteaux de fer, balustrade ajouree, toit a bardeaux, lanterne (Glow) et girouette.")
def kiosque(m):
    m.col(Wall=(236, 230, 214), Roof=(86, 120, 104), Wood=(146, 100, 62), Trim=(60, 70, 66))
    m.lathe("Wall", [(0, 0), (10.0, 0), (10.0, 0.7), (9.0, 0.7), (9.0, 1.4), (0, 1.4)], 8, phase=PI / 8)
    m.lathe("Wood", [(0, 1.4), (8.6, 1.4), (8.6, 1.9), (0, 1.9)], 8, phase=PI / 8)
    R = 7.8
    for k in range(8):
        a = k / 8 * TAU + PI / 8
        c = Vector((math.cos(a) * R, math.sin(a) * R, 0))
        a2 = a + TAU / 8
        n = Vector((math.cos(a2) * R, math.sin(a2) * R, 0))
        m.lathe("Trim", [(0.55, 1.9), (0.55, 2.5), (0.3, 2.9), (0.25, 11.6), (0.45, 12.0), (0.7, 12.4)], 8, c)
        m.torus("Trim", c + Vector((0, 0, 7.5)), 0.35, 0.08, 8, 4)
        if k != 0:
            for i in range(1, 8):
                m.lathe("Wall", [(0, 2.0), (0.28, 2.0), (0.2, 2.6), (0.32, 3.2), (0.2, 3.9), (0.28, 4.0), (0, 4.0)], 6, c.lerp(n, i / 8))
            m.beam("Wall", c + Vector((0, 0, 4.15)), n + Vector((0, 0, 4.15)), 0.5, 0.35, up=(0, 0, 1), bev=0.05)
            m.beam("Wall", c + Vector((0, 0, 1.95)), n + Vector((0, 0, 1.95)), 0.5, 0.25, up=(0, 0, 1))
        m.beam("Wall", c + Vector((0, 0, 12.2)), n + Vector((0, 0, 12.2)), 0.9, 0.9, bev=0.08)
        for j in range(4):
            m.blob("Trim", c.lerp(n, (j + 0.5) / 4) + Vector((0, 0, 11.3)), (0.28, 0.28, 0.4), 3, 6)
        m.sweep("Trim", [c + Vector((0, 0, 10.6)), (c + n) / 2 * 0.98 + Vector((0, 0, 9.9)), n + Vector((0, 0, 10.6))], [0.07] * 3, 4)
    m.lathe("Roof", shingled_cone(10.2, 12.9, 6.6, 7, 0.5, 0.22), 8, phase=PI / 8)
    m.lathe("Trim", [(0, 19.5), (0.9, 19.5), (0.7, 20.1), (0.6, 21.0), (0.25, 21.6)], 8)
    lantern(m, (0, 0, 21.6), 2.0, 0.7, 6, top=False)
    m.sweep("Trim", [(0, 0, 23.6), (0, 0, 25.6)], [0.06, 0.05], 4)
    m.extrude("Trim", [(0, 0, 24.8), (1.6, 0, 25.0), (1.9, 0, 24.6), (1.6, 0, 24.3), (0, 0, 24.5)], (0.0, 0.08, 0.0))
    for i in range(3):
        m.box("Wall", (0, -(9.3 + (2 - i) * 0.55), 0.3 + i * 0.45), (4.0, 0.7, 0.6), bev=0.04)


# ----------------------------------------------------------------------------------------------
# Plantes en pots
# ----------------------------------------------------------------------------------------------

def pot(m, r, h, key="Stone"):
    m.lathe(key, [(r * 0.7, 0), (r * 0.9, h * 0.15), (r, h * 0.55), (r * 1.1, h * 0.88), (r * 1.2, h), (r * 1.2, h + 0.35), (r * 0.98, h + 0.35), (r * 0.95, h * 0.95)], 14,
            fr=lambda th, z: 1 + 0.025 * math.cos(8 * th))
    m.lathe("Wood", [(0, h * 0.9), (r * 0.96, h * 0.9), (r * 0.96, h + 0.2), (0, h + 0.25)], 12)


@model("arbre_pot", "vegetation", VILLE, "Arbre en pot de pierre : tronc noueux, houppier en masses cabossees a feuilles en cartes, fruits (Roof), tuteur de bois.")
def arbre_pot(m):
    m.col(Accent=(78, 126, 52), Wood=(110, 80, 52), Roof=(210, 70, 60))
    pot(m, 2.0, 2.6)
    m.sweep("Wood", [(0, 0, 3.0), (0.2, 0.1, 5.0), (-0.1, 0, 7.0), (0.0, 0.2, 8.4)], [0.55, 0.45, 0.38, 0.3], 8)
    for dx, dy in ((1.6, 0.4), (-1.4, -0.6), (0.2, 1.5)):
        m.sweep("Wood", [(0, 0.1, 6.4), (dx * 0.5, dy * 0.5, 7.6), (dx, dy, 8.6)], [0.22, 0.18, 0.12], 6)
    rng = m.rng
    cl = [((0, 0, 11.0), (3.6, 3.4, 2.8)), ((-2.4, 0.4, 9.2), (2.6, 2.6, 2.2)), ((2.3, -0.4, 9.4), (2.6, 2.5, 2.2)), ((0.3, 2.1, 9.3), (2.4, 2.3, 2.0)),
          ((0.1, -2.2, 9.6), (2.4, 2.3, 2.0)), ((0.2, 0.2, 12.6), (2.4, 2.4, 1.7))]
    for i, (c, r) in enumerate(cl):
        m.blob("Accent", c, r, 5, 9, rough=0.18, seed=i + 2)
        for k in range(8):
            d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), abs(rng.gauss(0, 1)) * 0.6 + 0.2)).normalized()
            p = Vector(c) + Vector((d.x * r[0], d.y * r[1], d.z * r[2])) * 1.05
            u = d.orthogonal().normalized()
            m.extrude("Accent", [p + u * 0.7, p + d.cross(u) * 0.35, p - u * 0.7, p - d.cross(u) * 0.35], d * 0.12)
    for k in range(7):
        a = k * 0.9 + 0.3
        m.blob("Roof", (math.cos(a) * 3.2, math.sin(a) * 3.0, 9.3 + (k % 3) * 0.9), (0.32, 0.32, 0.32), 3, 6)
    m.beam("Wood", (2.6, -1.5, 2.8), (2.0, -1.2, 8.0), 0.18, 0.18)


@model("arbre_pot_topiaire", "vegetation", VILLE, "Topiaire en spirale dans une vasque de pierre sur pied : cone a gradins de feuillage, boule sommitale, filet de bronze enroule.")
def arbre_pot_topiaire(m):
    m.col(Accent=(66, 112, 52), Trim=(150, 108, 58))
    m.lathe("Stone", [(1.3, 0), (1.5, 0.3), (1.0, 0.8), (0.8, 2.0), (1.2, 2.4)], 12)
    m.lathe("Stone", [(0, 2.4), (2.2, 2.4), (2.4, 3.0), (2.6, 4.2), (2.8, 4.8), (2.8, 5.1), (2.4, 5.1), (2.3, 4.8)], 14, fr=lambda th, z: 1 + 0.02 * math.cos(8 * th))
    m.lathe("Wood", [(0, 4.6), (2.3, 4.6), (2.3, 5.0), (0, 5.1)], 12)
    m.tube("Wood", (0, 0, 5.0), (0, 0, 6.5), 0.35, 0.3, 6)
    for i in range(9):
        r = lerp(3.0, 0.9, i / 9)
        m.blob("Accent", (math.cos(i * 2.4) * 0.35, math.sin(i * 2.4) * 0.35, 6.4 + i * 1.15), (r, r, 0.95), 4, 10, rough=0.12, seed=i)
    m.blob("Accent", (0, 0, 17.0), (1.2, 1.2, 1.2), 4, 9, rough=0.1, seed=11)
    m.sweep("Trim", [(math.cos(t * 3.0 * TAU) * lerp(3.4, 1.0, t), math.sin(t * 3.0 * TAU) * lerp(3.4, 1.0, t), 6.8 + t * 9.8) for t in [i / 36 for i in range(37)]], [0.09] * 37, 5)
    m.torus("Trim", (0, 0, 2.9), 2.4, 0.1, 14, 4)
    m.torus("Trim", (0, 0, 4.4), 2.7, 0.1, 14, 4)


@model("jardiniere", "vegetation", VILLE, "Jardiniere de bois cerclee de fer, pieds et frises de planches ; touffes de feuillage et fleurs (rouges : Roof, blanches : Wall).")
def jardiniere(m):
    m.col(Accent=(80, 128, 54), Roof=(214, 72, 74), Wall=(240, 232, 214))
    rng = m.rng
    m.box("Wood", (0, 0, 1.3), (7.0, 2.2, 1.9), bev=0.08)
    for i in range(5):
        m.box("Wood", (0, -1.12, 0.6 + i * 0.4), (6.8, 0.1, 0.36), bev=0.02)
    for sx in (-1, 1):
        m.box("Wood", (sx * 3.0, 0, 0.3), (0.8, 2.0, 0.6), bev=0.05)
        m.beam("Trim", (sx * 2.2, -1.2, 0.3), (sx * 2.2, -1.2, 2.3), 0.3, 0.1, up=(0, -1, 0))
        m.studs("Trim", [(sx * 2.2, -1.28, 0.7), (sx * 2.2, -1.28, 1.9)], 0.1)
    m.box("Wood", (0, 0, 2.35), (7.4, 2.6, 0.25), bev=0.05)
    for i in range(9):
        x = -3.0 + i * 0.75
        m.blob("Accent", (x, rng.uniform(-0.4, 0.4), 3.2), (0.7, 0.6, 0.8), 4, 7, rough=0.2, seed=i)
        for k in range(3):
            a = rng.uniform(0, TAU)
            m.cone("Accent", (x + math.cos(a) * 0.3, math.sin(a) * 0.3, 2.6), 0.18, 1.6, 4, rot=(math.sin(a) * 0.5, math.cos(a) * 0.5, 0))
        key = "Roof" if i % 2 == 0 else "Wall"
        m.sweep("Accent", [(x, 0, 3.2), (x + 0.1, 0.1, 4.0)], [0.05, 0.05], 4)
        m.blob(key, (x + 0.1, 0.1, 4.2), (0.42, 0.42, 0.25), 3, 7)
        m.blob(key, (x - 0.3, 0.4, 3.8), (0.3, 0.3, 0.2), 3, 6)
    for i in range(6):
        m.sweep("Accent", [(-3.2 + i * 1.3, -1.2, 2.3), (-3.2 + i * 1.3 + 0.1, -1.7, 1.6), (-3.2 + i * 1.3 - 0.1, -1.9, 0.8)], [0.12, 0.1, 0.05], 5)


# ==== PRODUCTION ============================================================================

def snapshot(parts):
    snap = {}
    for k, p in parts.items():
        if p.empty():
            continue
        snap[k] = (p.rgb, [[tuple(v.co) for v in f.verts] for f in p.bm.faces])
    return snap


def bbox_of(snap):
    pts = [c for _, faces in snap.values() for f in faces for c in f]
    xs, ys, zs = zip(*pts)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def build_model(md, fast):
    q = 0.7 if fast else 1.0
    for _ in range(5):
        m = M(md["name"], q)
        md["fn"](m)
        parts = m.finish()
        tris = {k: p.tris() for k, p in parts.items() if not p.empty()}
        assert len(tris) <= 6, f"{md['name']}: {len(tris)} pieces {sorted(tris)}"
        if max(tris.values()) <= PART_TRI_LIMIT and sum(tris.values()) <= MODEL_TRI_LIMIT:
            return parts, tris
        q *= 0.8
        print(f"   budget depasse ({sum(tris.values())}), q={q:.2f}")
    raise RuntimeError(f"{md['name']}: budget impossible")


def make_lod(root, ratio=0.3):
    tris = {}
    bpy.context.view_layer.update()
    for ob in list(root.children):
        mod = ob.modifiers.new("lod", "DECIMATE")
        mod.decimate_type = "COLLAPSE"
        mod.ratio = ratio
        bpy.context.view_layer.update()
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
        me = bpy.data.meshes.new_from_object(ev)
        ob.modifiers.remove(mod)
        old = ob.data
        ob.data = me
        bpy.data.meshes.remove(old)
        me.validate()
        me.calc_loop_triangles()
        tris[ob.name] = len(me.loop_triangles)
    return tris


def glow_materials():
    for mat in bpy.data.materials:
        if mat.name.startswith("Glow") and mat.use_nodes:
            b = mat.node_tree.nodes["Principled BSDF"]
            b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value
            b.inputs["Emission Strength"].default_value = 3.0
        if mat.name.startswith("Glass") and mat.use_nodes:
            mat.node_tree.nodes["Principled BSDF"].inputs["Alpha"].default_value = 0.7


def export_model(md, parts):
    reset()
    root = instantiate(parts, md["name"])
    export_glb(os.path.join(OUT, md["name"] + ".glb"))
    lod = make_lod(root)
    export_glb(os.path.join(OUT, md["name"] + "_LOD1.glb"))
    return lod


def label(text, loc, size):
    cu = bpy.data.curves.new("t_" + text, "FONT")
    cu.body, cu.size, cu.align_x = text, size, "CENTER"
    ob = bpy.data.objects.new("t_" + text, cu)
    ob.location = loc
    ob.rotation_euler = (math.radians(90), 0, 0)
    mat = bpy.data.materials.new("txt")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.01, 0.01, 0.01, 1)
    cu.materials.append(mat)
    bpy.context.scene.collection.objects.link(ob)


def render_sheet(items, path, cols, fast):
    reset()
    scene = bpy.context.scene
    cellx, celly, target = 11.5, 15.0, 9.0
    rows = math.ceil(len(items) / cols)
    for i, (name, snap, box) in enumerate(items):
        r, c = divmod(i, cols)
        x0 = (c - (cols - 1) / 2) * cellx
        y0 = ((rows - 1) / 2 - r) * celly
        dx, dy, dz = box[1] - box[0], box[3] - box[2], box[5] - box[4]
        s = target / max(dx * 0.85, dy * 0.85, dz * 0.95, 1e-6)
        cx, cy = (box[0] + box[1]) / 2, (box[2] + box[3]) / 2
        parts = {}
        for k, (rgb, faces) in snap.items():
            pt = Part(k, rgb)
            for f in faces:
                pt.poly([Vector(((x - cx) * s, (y - cy) * s, z * s)) for x, y, z in f])
            parts[k] = pt
        root = instantiate(parts, name, (x0, y0, 0))
        root.rotation_euler.z = math.radians(-28)
        label(name, (x0, y0 - 5.6, 0.2), 0.52)
    glow_materials()
    res = (1600, 900)
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 6 if fast else 18
    try:
        scene.cycles.use_denoising = True
    except Exception:  # noqa: BLE001
        pass
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.35, 0.58, 0.95, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(48), 0, math.radians(32))
    scene.collection.objects.link(sun)
    gm_me = bpy.data.meshes.new("sol")
    sz = 400
    gm_me.from_pydata([(-sz, -sz, 0), (sz, -sz, 0), (sz, sz, 0), (-sz, sz, 0)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("sol")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (168, 164, 148)], 1)
    gm_me.materials.append(gm)
    scene.collection.objects.link(bpy.data.objects.new("sol", gm_me))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    el = math.radians(34)
    vert = (rows * celly * math.sin(el) + target * math.cos(el)) * 1.04
    cam.data.ortho_scale = max(cols * cellx * 1.03, vert * res[0] / res[1])
    tp = Vector((0, 0, target * 0.18))
    cam.location = tp + Vector((0, -math.cos(el), math.sin(el))) * 200
    cam.rotation_euler = (tp - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 1000
    scene.collection.objects.link(cam)
    scene.camera = cam
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def cli():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def val(n, d=None):
        return a[a.index(n) + 1] if n in a and a.index(n) + 1 < len(a) else d
    only = {s for s in (val("--only") or "").split(",") if s}
    return dict(only=only or None, no_render="--no-render" in a, fast="--fast" in a, prev=val("--prev-out", PREVIEW), cols=int(val("--cols", 9)))


def main():
    t0 = time.time()
    opt = cli()
    os.makedirs(OUT, exist_ok=True)
    names = [md["name"] for md in MODELS]
    assert len(set(names)) == len(names), "noms en double"
    if opt["only"]:
        unknown = opt["only"] - set(names)
        assert not unknown, f"modeles inconnus : {sorted(unknown)}"
    entries, sheet = [], []
    for md in MODELS:
        if opt["only"] and md["name"] not in opt["only"]:
            continue
        assert set(md["biomes"]) <= set(TOUS), md["name"]
        t1 = time.time()
        parts, tris = build_model(md, opt["fast"])
        snap = snapshot(parts)
        box = bbox_of(snap)
        colors = {k: list(p.rgb) for k, p in parts.items() if not p.empty()}
        lod = export_model(md, parts)
        total = sum(tris.values())
        entries.append({
            "nom": md["name"], "categorie": md["cat"], "fichier": md["name"] + ".glb", "lod_fichier": md["name"] + "_LOD1.glb",
            "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(lod.values()), **lod},
            "taille": [round(box[1] - box[0], 1), round(box[3] - box[2], 1), round(box[5] - box[4], 1)],
            "couleurs_defaut": colors, "biomes": sorted(set(md["biomes"])), "notes": md["notes"] + md["meta"].get("extra", "") + (" [mode rapide]" if opt["fast"] else ""),
        })
        sheet.append((md["name"], snap, box))
        print(f"{md['name']:26s} {total:6d} tris  LOD {sum(lod.values()):5d}  taille {entries[-1]['taille']}  {tris}  {time.time() - t1:4.1f}s", flush=True)
    path = os.path.join(OUT, "manifeste.json")
    old = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = {e["nom"]: e for e in json.load(f).get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    data = {
        "version": 1, "domaine": "mobilier",
        "unite": "1 unite = 1 stud, pied en (0,0,0), Z haut dans Blender (GLB : Y haut), face avant vers -Y",
        "pieces": {"Stone": "pierre", "Wood": "bois", "Trim": "fer, bronze, ferrures", "Glass": "eau et vitres", "Glow": "lueur (futur Neon)",
                   "Accent": "mousse, marchandises, feuillage, cordes", "Wall": "marbre, enduit, mur", "Roof": "toit, toile"},
        "modeles": [old[n] for n in names if n in old],
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    print(f"== {len(entries)} modeles, max {max(e['triangles']['total'] for e in entries)} triangles, {time.time() - t0:.0f}s")
    if not opt["no_render"]:
        render_sheet(sheet, opt["prev"], opt["cols"], opt["fast"])
        print("apercu", opt["prev"], f"{time.time() - t0:.0f}s")


main()
