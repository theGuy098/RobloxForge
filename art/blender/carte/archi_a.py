"""Kits d'architecture modulaires d'Orrevane, serie A : Marches Sylvestres, Cote des Brisants,
Couronne Blanche, Terres de Braise (Blender 5.3, bpy, 100 % procedural).

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/archi_a.py -- --fast
    bash tools/blender_run.sh art/blender/carte/archi_a.py -- --style sylvestres --only sylvestres_maison --no-render
    bash tools/blender_run.sh art/blender/carte/archi_a.py

Options : --only a,b  --style slug[,slug]  --no-render  --fast  --prev-out <png>  --modules-sheet <png>  --cols N

Sortie : art/export/carte/archi_a/<nom>.glb + <nom>_LOD1.glb + manifeste.json ; art/preview/carte/archi_a.png.

Convention : 1 unite = 1 stud, Z haut, origine au coin bas (x=0, y=0, z=0). Murs le long de +X, face exterieure
sur le plan y=0 (facade vers -Y), interieur vers +Y, epaisseur 2. Grille horizontale 8 studs, etage 12 studs.
Les rotations d'assemblage se font par pas de 90 degres autour de Z (voir manifeste, champ "assemblage").
Pieces (6 au plus par modele) : Wall, Roof, Wood, Stone, Trim, Glass, Glow, Accent (voir styles).
"""
import json
import math
import os
import random
import sys
import time
from contextlib import contextmanager

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
sys.path.insert(0, BLENDER_DIR)
from common import reset  # noqa: E402
from trees import Part, export_glb, instantiate  # noqa: E402

ART = os.path.dirname(BLENDER_DIR)
OUT = os.path.join(ART, "export", "carte", "archi_a")
PREVIEW = os.path.join(ART, "preview", "carte", "archi_a.png")
PART_LIMIT, MODEL_LIMIT = 10000, 20000
CELL, STOREY, WT = 8.0, 12.0, 2.0
TAU = math.tau
RAD = math.radians


def V(p):
    return Vector(p)


def newell(pts):
    n = Vector((0, 0, 0))
    for i, p in enumerate(pts):
        q = pts[(i + 1) % len(pts)]
        n.x += (p.y - q.y) * (p.z + q.z)
        n.y += (p.z - q.z) * (p.x + q.x)
        n.z += (p.x - q.x) * (p.y + q.y)
    return n


def span_at(poly, axis, val):
    xs = []
    n = len(poly)
    for i in range(n):
        p, q = poly[i], poly[(i + 1) % n]
        s0, s1 = p[axis] - val, q[axis] - val
        if s0 == 0 and s1 == 0:
            xs += [p[1 - axis], q[1 - axis]]
        elif s0 * s1 <= 0 and s0 != s1:
            t = s0 / (s0 - s1)
            xs.append(p[1 - axis] + (q[1 - axis] - p[1 - axis]) * t)
    return (min(xs), max(xs)) if xs else None


# ----------------------------------------------------------------------------------------------
# Modele : pieces + pile de transformations + primitives
# ----------------------------------------------------------------------------------------------


class Model:
    def __init__(self, S, name, hi=True, q=1.0):
        self.S, self.name, self.hi, self.q = S, name, hi, q
        self.cs = 1.0 / math.sqrt(q)
        self.rng = random.Random(f"{name}-1")
        self.parts = {k: Part(k, rgb) for k, rgb in S.palette.items()}
        self.stack = [Matrix.Identity(4)]
        self.anchors = {}

    @property
    def m(self):
        return self.stack[-1]

    @contextmanager
    def at(self, x=0.0, y=0.0, z=0.0, rz=0.0, rx=0.0, ry=0.0, pivot=None):
        t = Matrix.Translation((x, y, z))
        r = Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X")
        if pivot:
            r = Matrix.Translation((pivot[0], pivot[1], 0)) @ r @ Matrix.Translation((-pivot[0], -pivot[1], 0))
        self.stack.append(self.m @ t @ r)
        try:
            yield
        finally:
            self.stack.pop()

    @contextmanager
    def frame(self, origin, n, u):
        n = Vector(n).normalized()
        u = Vector(u)
        u = (u - n * u.dot(n)).normalized()
        y = n.cross(u)
        o = Vector(origin)
        f = Matrix(((u.x, y.x, n.x, o.x), (u.y, y.y, n.y, o.y), (u.z, y.z, n.z, o.z), (0, 0, 0, 1)))
        self.stack.append(self.m @ f)
        try:
            yield
        finally:
            self.stack.pop()

    def P(self, k):
        if k in self.parts:
            return self.parts[k]
        return self.parts[self.S.alias[k]]

    def poly(self, k, pts, n=None):
        pts = [Vector(p) for p in pts]
        nn = newell(pts)
        if nn.length < 1e-9:
            return
        if n is not None and nn.dot(Vector(n)) < 0:
            pts.reverse()
        part = self.P(k)
        m = self.m
        try:
            part.bm.faces.new([part.bm.verts.new(m @ p) for p in pts])
        except ValueError:
            pass

    def solid(self, k, pts, faces):
        pts = [Vector(p) for p in pts]
        c = sum(pts, Vector()) / len(pts)
        for f in faces:
            fp = [pts[i] for i in f]
            n = newell(fp)
            fc = sum(fp, Vector()) / len(fp)
            self.poly(k, fp, n if n.dot(fc - c) >= 0 else -n)

    def bx(self, k, x0, x1, y0, y1, z0, z1, skip=()):
        F = {"-y": ([(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], (0, -1, 0)),
             "+y": ([(x1, y1, z0), (x0, y1, z0), (x0, y1, z1), (x1, y1, z1)], (0, 1, 0)),
             "-x": ([(x0, y1, z0), (x0, y0, z0), (x0, y0, z1), (x0, y1, z1)], (-1, 0, 0)),
             "+x": ([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], (1, 0, 0)),
             "+z": ([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], (0, 0, 1)),
             "-z": ([(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)], (0, 0, -1))}
        for name, (pts, n) in F.items():
            if name not in skip:
                self.poly(k, pts, n)

    def beam(self, k, a, b, w, d, ref=(0, 1, 0)):
        a, b = Vector(a), Vector(b)
        ax = b - a
        if ax.length < 1e-6:
            return
        ax.normalize()
        e1 = Vector(ref)
        e1 -= ax * e1.dot(ax)
        if e1.length < 1e-6:
            e1 = ax.orthogonal()
        e1.normalize()
        e2 = ax.cross(e1).normalized()
        pts = []
        for end in (a, b):
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                pts.append(end + e1 * sx * d / 2 + e2 * sy * w / 2)
        self.solid(k, pts, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])

    def tube(self, k, a, b, r0, r1=None, sides=6, caps=(True, True), jit=0.0):
        a, b = Vector(a), Vector(b)
        r1 = r0 if r1 is None else r1
        ax = (b - a)
        if ax.length < 1e-6:
            return
        ax.normalize()
        u = ax.orthogonal().normalized()
        v = ax.cross(u)
        rings = []
        for p, r in ((a, r0), (b, r1)):
            ring = []
            for i in range(sides):
                t = i / sides * TAU
                rr = r * (1 + (self.rng.uniform(-jit, jit) if jit else 0))
                ring.append(p + (u * math.cos(t) + v * math.sin(t)) * rr)
            rings.append(ring)
        for i in range(sides):
            j = (i + 1) % sides
            t = (i + 0.5) / sides * TAU
            self.poly(k, [rings[0][i], rings[0][j], rings[1][j], rings[1][i]], u * math.cos(t) + v * math.sin(t))
        if caps[0]:
            self.poly(k, rings[0], -ax)
        if caps[1]:
            self.poly(k, rings[1], ax)

    def prism_x(self, k, x0, x1, sec):
        """Extrusion le long de X d'une section convexe [(y, z), ...]."""
        pts = [(x0, y, z) for y, z in sec] + [(x1, y, z) for y, z in sec]
        n = len(sec)
        faces = [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        self.solid(k, pts, faces)

    def mound(self, k, c, rx, ry, h, sides=7, rings=2, jit=0.22):
        rng = self.rng
        c = Vector(c)
        rg = []
        for i in range(rings):
            phi = i / rings * math.pi / 2
            ring = []
            for j in range(sides):
                th = j / sides * TAU + rng.uniform(-0.15, 0.15)
                f = math.cos(phi) * (1 + rng.uniform(-jit, jit))
                ring.append(c + Vector((math.cos(th) * rx * f, math.sin(th) * ry * f, math.sin(phi) * h * (1 + rng.uniform(-jit, jit)))))
            rg.append(ring)
        top = c + Vector((rng.uniform(-0.1, 0.1) * rx, 0, h))
        for i in range(rings - 1):
            for j in range(sides):
                jj = (j + 1) % sides
                self.poly(k, [rg[i][j], rg[i][jj], rg[i + 1][jj], rg[i + 1][j]], (0, 0, 1))
        for j in range(sides):
            self.poly(k, [rg[-1][j], rg[-1][(j + 1) % sides], top], (0, 0, 1))

    def crack(self, k, x, z, y, length=3.0, w=0.1, ang=-80):
        rng = self.rng
        p = Vector((x, y, z))
        d = Vector((math.cos(RAD(ang)), 0, math.sin(RAD(ang))))
        n = max(2, int(length / 0.8))
        for _ in range(n):
            d2 = Vector((math.cos(RAD(ang + rng.uniform(-35, 35))), 0, math.sin(RAD(ang + rng.uniform(-35, 35))))) * (length / n)
            q = p + d2
            nx = Vector((0, 0, 1)).cross(d2).normalized() if False else Vector((d2.z, 0, -d2.x)).normalized() * w
            self.poly(k, [p - nx, p + nx, q + nx, q - nx], (0, -1, 0))
            p = q

    def bevel_block(self, k, x0, x1, z0, z1, y, prot, g=0.14, bev=0.12, full=True):
        """Bloc en pillow : face avant en retrait + biseaux (haut, bas ; cotes si full)."""
        a0, a1, b0, b1 = x0 + g / 2, x1 - g / 2, z0 + g / 2, z1 - g / 2
        f0, f1, c0, c1 = a0 + bev, a1 - bev, b0 + bev, b1 - bev
        if f1 <= f0 or c1 <= c0:
            return
        yf = y - prot
        self.poly(k, [(f0, yf, c0), (f1, yf, c0), (f1, yf, c1), (f0, yf, c1)], (0, -1, 0))
        self.poly(k, [(a0, y, b1), (a1, y, b1), (f1, yf, c1), (f0, yf, c1)], (0, -1, 1))
        self.poly(k, [(a1, y, b0), (a0, y, b0), (f0, yf, c0), (f1, yf, c0)], (0, -1, -1))
        if full:
            self.poly(k, [(a0, y, b0), (a0, y, b1), (f0, yf, c1), (f0, yf, c0)], (-1, -1, 0))
            self.poly(k, [(a1, y, b1), (a1, y, b0), (f1, yf, c0), (f1, yf, c1)], (1, -1, 0))

    def blocks(self, k, x0, x1, z0, z1, y, prot=0.3, bw=(1.8, 3.4), bh=(1.0, 1.5), g=0.14, bev=0.12):
        rng = self.rng
        cs = self.cs
        z = z0
        row = 0
        while z < z1 - 0.2:
            h = min(rng.uniform(*bh) * cs, z1 - z)
            if z1 - (z + h) < 0.6 * bh[0]:
                h = z1 - z
            x = x0 - (rng.uniform(0, bw[0]) if row % 2 else 0)
            while x < x1 - 0.05:
                w = rng.uniform(*bw) * cs
                xa, xb = max(x, x0), min(x + w, x1)
                if x1 - xb < 0.5 * bw[0]:
                    xb = x1
                if xb - xa > 0.35:
                    self.bevel_block(k, xa, xb, z, z + h, y, prot * rng.uniform(0.6, 1.25), g, bev, self.hi)
                x = xb if xb >= x1 else x + w
            z += h
            row += 1

    def planks(self, k, x0, x1, z0, z1, y, d=0.35, pw=0.9, gap=0.08, nails=True):
        rng = self.rng
        n = max(1, int(round((x1 - x0) / (pw * self.cs))))
        w = (x1 - x0) / n
        for i in range(n):
            ya = y - rng.uniform(0, 0.08)
            za1 = z1 - (rng.uniform(0, 0.25) if i % 2 else 0)
            xa, xb = x0 + i * w + gap / 2, x0 + (i + 1) * w - gap / 2
            self.bx(k, xa, xb, ya, ya + d, z0, za1, skip=("-z", "+x", "-x") if not self.hi else ("-z",))
            if nails and self.hi:
                for zz in (z0 + 0.5, z1 - 0.5):
                    xm = (xa + xb) / 2
                    self.poly(k, [(xm - 0.1, ya - 0.04, zz - 0.1), (xm + 0.1, ya - 0.04, zz - 0.1),
                                  (xm + 0.1, ya - 0.04, zz + 0.1), (xm - 0.1, ya - 0.04, zz + 0.1)], (0, -1, 0))

    # ---------------- toits : tuiles individuelles sur un plan ----------------
    def tiles(self, k, pts, nhint, spec, underlay=True):
        P = [Vector(p) for p in pts]
        n = newell(P)
        if n.length < 1e-9:
            return
        n.normalize()
        if n.dot(Vector(nhint)) < 0:
            n = -n
        u = Vector((0, 0, 1)).cross(n)
        if u.length < 1e-6:
            u = Vector((1, 0, 0))
        u.normalize()
        v = n.cross(u)
        P0 = P[0]
        poly = [((p - P0).dot(u), (p - P0).dot(v)) for p in P]
        bmin, bmax = min(b for a, b in poly), max(b for a, b in poly)
        rng = self.rng
        cs = self.cs
        tw, ex = spec["tw"] * cs, spec["exp"] * cs
        th = ex + spec.get("ov", 0.5) * ex
        lift, gap, jit, shape = spec["lift"], spec.get("gap", 0.08), spec.get("jit", 0.15), spec.get("shape", "square")

        def Q(a, b, o):
            return P0 + u * a + v * b + n * o
        if underlay:
            self.poly(k, [p - n * 0.1 for p in P], n)
        nrows = int(math.ceil((bmax - bmin) / ex - 1e-6))
        for r in range(nrows):
            b0 = bmin + r * ex
            b1 = min(b0 + th, bmax)
            lo = span_at(poly, 1, b0 + 0.02)
            hi = span_at(poly, 1, min(b0 + ex, bmax) - 0.02)
            if not lo or not hi:
                continue
            amin, amax = max(lo[0], hi[0]), min(lo[1], hi[1])
            if amax - amin < 0.4:
                continue
            off = (r % 2) * 0.5 * tw + rng.uniform(-0.1, 0.1) * tw
            e = amin + (off % tw if off % tw > 0.3 else off % tw + tw)
            edges = [amin]
            while e < amax - 0.3:
                edges.append(e)
                e += tw * rng.uniform(1 - jit, 1 + jit)
            edges.append(amax)
            for i in range(len(edges) - 1):
                a0, a1 = edges[i] + gap / 2, edges[i + 1] - gap / 2
                if a1 - a0 < 0.2:
                    continue
                v0, v1 = span_at(poly, 0, a0 + 0.02), span_at(poly, 0, a1 - 0.02)
                if not v0 or not v1:
                    continue
                bt = min(b1, v0[1], v1[1])
                bb = max(b0, v0[0], v1[0])
                if bt - bb < 0.2:
                    continue
                lf = lift * rng.uniform(0.75, 1.3)
                am = (a0 + a1) / 2
                if shape == "pointed":
                    pt = min(0.34 * (bt - bb), 0.9)
                    out = [Q(a0, bb + pt, lf), Q(am, bb, lf * 0.9), Q(a1, bb + pt, lf)]
                elif shape == "round":
                    pt = min(0.3 * (bt - bb), 0.8)
                    w_ = a1 - a0
                    out = [Q(a0, bb + pt, lf), Q(a0 + 0.2 * w_, bb + 0.2 * pt, lf), Q(am, bb, lf),
                           Q(a1 - 0.2 * w_, bb + 0.2 * pt, lf), Q(a1, bb + pt, lf)]
                else:
                    out = [Q(a0, bb, lf), Q(a1, bb, lf)]
                self.poly(k, out + [Q(a1, bt, 0), Q(a0, bt, 0)], n)
                if self.hi:
                    for j in range(len(out) - 1):
                        self.poly(k, [out[j], out[j + 1], out[j + 1] - n * lf, out[j] - n * lf], -v)

    def scatter(self, pts, count):
        P = [Vector(p) for p in pts]
        res = []
        for _ in range(count):
            i = self.rng.randrange(1, len(P) - 1)
            r1, r2 = self.rng.random(), self.rng.random()
            if r1 + r2 > 1:
                r1, r2 = 1 - r1, 1 - r2
            res.append(P[0] + (P[i] - P[0]) * r1 + (P[i + 1] - P[0]) * r2)
        return res


def roof_normal_hint(pts):
    n = newell([Vector(p) for p in pts])
    return n if n.z >= 0 else -n


# ----------------------------------------------------------------------------------------------
# Style de base : structure partagee, ornements par hooks
# ----------------------------------------------------------------------------------------------


class Style:
    slug = nom = region = ""
    palette, alias, biomes = {}, {}, []
    ov = 2.0           # debord d'avant-toit
    zb = 2.0           # hauteur du soubassement
    jet = 0.0          # encorbellement des etages
    pitch_ = {16: 1.0, 24: 0.9}
    roof_spec = dict(tw=1.5, exp=1.4, ov=0.5, lift=0.3, shape="square")
    win = (2.3, 5.3, 9.5)        # x0 relatif au centre, z0, z1 ; largeur = 2*(4-x0)
    door = (1.7, 0.6, 10.0)
    wood, iron, stone = "Wood", "Trim", "Stone"
    wall_k = "Wall"
    tag = ""
    stair_k, stair_solid, rail_iron, chimney_h = "Wood", False, False, 11.0

    def door_standalone(self, M):
        hx0, hx1, hz0, hz1 = 4 - self.door[0] * 1.35, 4 + self.door[0] * 1.35, self.door[1], self.door[2]
        M.poly("Wood", [(hx0, 1.7, hz0), (hx1, 1.7, hz0), (hx1, 1.7, hz1), (hx0, 1.7, hz1)], (0, -1, 0))
        self.door_unit(M, hx0, hx1, hz0, hz1, 0.0)
        self.frame(M, 8, "door", True, 0.0, (hx0, hx1, hz0, hz1))

    def window_standalone(self, M):
        wx = self.win[0]
        hole = (wx, 8 - wx, self.win[1], self.win[2])
        M.poly("Wood", [(hole[0], 1.7, hole[2]), (hole[1], 1.7, hole[2]), (hole[1], 1.7, hole[3]), (hole[0], 1.7, hole[3])], (0, -1, 0))
        self.window_unit(M, hole[0], hole[1], hole[2], hole[3], 0.0)

    def extra_modules(self):
        return []

    def buildings(self):
        return {}

    def pitch(self, span):
        return self.pitch_[24 if span > 16 else 16]

    # --- hooks a surcharger ---
    def fill(self, M, x0, x1, z0, z1, y):
        M.bx(self.wall_k, x0, x1, y, y + 1.8, z0, z1)

    def plinth(self, M, x0, x1, y):
        M.bx(self.stone, x0, x1, y - 0.15, y + 1.9, 0, self.zb)
        M.blocks(self.stone, x0, x1, 0, self.zb, y - 0.15, 0.25)

    def frame(self, M, w, kind, ground, y, hole):
        pass

    def window_unit(self, M, x0, x1, z0, z1, y):
        M.poly("Glass", [(x0, y + 0.9, z0), (x1, y + 0.9, z0), (x1, y + 0.9, z1), (x0, y + 0.9, z1)], (0, -1, 0))

    def door_unit(self, M, x0, x1, z0, z1, y):
        M.planks(self.wood, x0, x1, z0, z1, y + 0.7)

    def eave(self, M, x0, x1, y, z, side):
        M.bx(self.wood, x0, x1, y - 0.3, y + 0.15, z - 0.7, z + 0.3)

    def ridge(self, M, x0, x1, y, H):
        M.prism_x("Roof", x0, x1, [(y - 0.9, H - 0.45), (y + 0.9, H - 0.45), (y, H + 0.4)])

    def gable(self, M, span, y, H):
        M.poly(self.wall_k, [(0, y + 0.2, STOREY), (span, y + 0.2, STOREY), (span / 2, y + 0.2, STOREY + H)], (0, -1, 0))
        for sx in (0, 1):
            xa, xb = (0, span / 2) if sx == 0 else (span, span / 2)
            M.beam(self.wood, (xa, y, STOREY), (xb, y, STOREY + H), 0.7, 1.0)

    def roof_plane(self, M, pts, nh):
        M.tiles("Roof", pts, nh, self.roof_spec)

    def corner_post(self, M, ground, y):
        zb = self.zb if ground else 0
        M.bx(self.wood, 0, 0.9, y - 0.5, y + 0.9, zb, STOREY)

    # --- structure ---
    def wall(self, M, w, kind="plain", ground=True):
        jet = 0.0 if ground else self.jet
        y = -jet
        zb = self.zb if ground else 0.0
        hole = None
        if kind == "window":
            wx = self.win[0] * w / 8
            hole = (wx, w - wx, self.win[1], self.win[2])
        elif kind == "door" and ground:
            hole = (w / 2 - self.door[0] * 1.35, w / 2 + self.door[0] * 1.35, self.door[1], self.door[2])
        rects = [(0, w, zb, STOREY)]
        if hole:
            hx0, hx1, hz0, hz1 = hole
            rects = [(0, hx0, zb, STOREY), (hx1, w, zb, STOREY), (hx0, hx1, max(zb, hz1), STOREY)]
            if hz0 > zb:
                rects.append((hx0, hx1, zb, hz0))
        for r in rects:
            if r[3] - r[2] > 0.05 and r[1] - r[0] > 0.05:
                self.fill(M, r[0], r[1], r[2], r[3], y)
        if ground:
            segs = [(0, w)] if not (hole and kind == "door") else [(0, hole[0]), (hole[1], w)]
            for a, b in segs:
                self.plinth(M, a, b, y)
        if hole:
            hx0, hx1, hz0, hz1 = hole
            M.poly("Wood", [(hx0, y + 1.7, hz0), (hx1, y + 1.7, hz0), (hx1, y + 1.7, hz1), (hx0, y + 1.7, hz1)], (0, -1, 0))
            (self.door_unit if kind == "door" else self.window_unit)(M, hx0, hx1, hz0, hz1, y)
        self.frame(M, w, kind, ground, y, hole)

    def corner(self, M, ground=True):
        jet = 0.0 if ground else self.jet
        self.wall(M, CELL, "plain", ground)
        with M.at(0, CELL, 0, rz=-math.pi / 2):
            self.wall(M, CELL, "plain", ground)
        self.corner_post(M, ground, -jet)

    def pignon(self, M, span, ground=False):
        jet = 0.0 if ground else self.jet
        for i in range(int(span // CELL)):
            with M.at(i * CELL):
                self.wall(M, CELL, "window", ground)
        self.gable(M, span, -jet, self.pitch(span) * span / 2)

    # --- toits ---
    def roof_droit(self, M, span, length=8.0, e0=0.0, e1=0.0):
        s = self.pitch(span)
        ov = self.ov
        H = s * span / 2
        x0, x1 = -e0, length + e1
        south = [(x0, -ov, -s * ov), (x1, -ov, -s * ov), (x1, span / 2, H), (x0, span / 2, H)]
        north = [(x1, span + ov, -s * ov), (x0, span + ov, -s * ov), (x0, span / 2, H), (x1, span / 2, H)]
        self.roof_plane(M, south, (0, -s, 1))
        self.roof_plane(M, north, (0, s, 1))
        self.eave(M, x0, x1, -ov, -s * ov, -1)
        self.eave(M, x0, x1, span + ov, -s * ov, 1)
        self.ridge(M, x0, x1, span / 2, H)

    def roof_croupe(self, M, span=16.0):
        s = self.pitch(span)
        ov = self.ov
        H = s * span / 2
        h = span / 2
        self.roof_plane(M, [(-ov, -ov, -s * ov), (h, -ov, -s * ov), (h, h, H)], (0, -s, 1))
        self.roof_plane(M, [(h, span + ov, -s * ov), (-ov, span + ov, -s * ov), (h, h, H)], (0, s, 1))
        self.roof_plane(M, [(-ov, span + ov, -s * ov), (-ov, -ov, -s * ov), (h, h, H)], (-s, 0, 1))
        self.eave(M, -ov, h, -ov, -s * ov, -1)
        self.eave(M, -ov, h, span + ov, -s * ov, 1)
        M.beam(self.wood, (-0.3, -ov, -s * ov), (h, h, H), 0.8, 0.8, ref=(0, 0, 1))
        M.beam(self.wood, (-0.3, span + ov, -s * ov), (h, h, H), 0.8, 0.8, ref=(0, 0, 1))

    def roof_angle(self, M, span=16.0):
        """Coude de toit 16 x 16 : faîtage en L (vers +X et +Y), croupes sur -X et -Y, noue au coin interieur."""
        s = self.pitch(span)
        h = span / 2
        H = s * h
        ov = self.ov
        o = (h, h, H)
        a = -ov
        d = -s * ov
        faces = [[(a, a, d), (h, a, d), o], [(a, a, d), o, (a, h, d)],
                 [(h, a, d), (span, a, d), (span, h, H), o],
                 [(a, h, d), o, (h, span, H), (a, span, d)],
                 [o, (span, h, H), (span, span, 0)], [o, (span, span, 0), (h, span, H)]]
        for f in faces:
            self.roof_plane(M, f, roof_normal_hint(f))
        self.eave(M, a, span, a, d, -1)
        M.beam(self.wood, (a, a, d), o, 0.8, 0.8, ref=(0, 0, 1))
        M.beam(self.wood, o, (span, h, H), 0.9, 0.9, ref=(0, 0, 1))
        M.beam(self.wood, o, (h, span, H), 0.9, 0.9, ref=(0, 0, 1))
        M.beam(self.wood, o, (span, span, 0), 0.7, 0.7, ref=(0, 0, 1))
        M.anchors["fumee"] = [h, h, H]


# ----------------------------------------------------------------------------------------------
# === STYLES SUITE ===
# ----------------------------------------------------------------------------------------------


# ---- modules communs (escalier, balcon, cheminee, enseigne, cloture, lucarne) ----


def common_stairs(M, S):
    """Escalier exterieur 16 x 4, monte de 12 le long de +X ; mur d'attache a y = 4."""
    k, n = S.stair_k, 10
    run, rise = 1.4, 1.2
    for i in range(n):
        M.bx(k, i * run, (i + 1) * run + (0.0 if i < n - 1 else 2.0), 0.4, 3.6, (i + 1) * rise - 0.35, (i + 1) * rise)
        M.bx(k, i * run, (i + 1) * run, 0.4, 3.6, 0.0 if S.stair_solid else i * rise, (i + 1) * rise - 0.35)
    for y in (0.4, 3.2):
        M.beam(S.wood, (0, y + 0.2, 0.0), (n * run, y + 0.2, n * rise - 0.4), 0.7, 0.5, ref=(1, 0, 0))
    for i in range(0, n + 1, 2):
        x = min(i * run, 14.0)
        z0 = i * rise
        M.bx(S.iron if S.rail_iron else S.wood, x - 0.2, x + 0.2, 0.0, 0.4, z0, z0 + 3.4)
    M.beam(S.iron if S.rail_iron else S.wood, (0, 0.2, 3.4), (n * run, 0.2, n * rise + 2.2), 0.4, 0.5, ref=(0, 1, 0))
    for x in (16 - 0.2,):
        M.bx(S.wood, x - 0.2, x + 0.2, 0, 0.4, 12, 15.4)
    M.bx(S.iron if S.rail_iron else S.wood, 13.6, 16, 0.0, 0.4, 14.9, 15.3)
    if M.hi:
        for i in range(1, n, 2):
            M.bx(S.wood, i * run + 0.5, i * run + 0.7, 0.0, 0.2, i * rise + 0.6, i * rise + 3.2)


def common_balcon(M, S):
    """Balcon 8 x 4 ; mur d'attache a y = 4, plancher a z = 0."""
    M.bx(S.wood, 0, 8, 0.0, 4.0, 0.0, 0.6, skip=("+z",))
    M.planks(S.wood, 0.1, 7.9, 0.2, 4.0, 0.6, d=0.0001, pw=0.8, nails=False) if False else None
    for i in range(10):
        M.bx(S.wood, 0.1 + i * 0.78, 0.1 + i * 0.78 + 0.7, 0.05, 3.95, 0.6, 0.72)
    ir = S.iron if S.rail_iron else S.wood
    for x in (0.2, 7.8):
        M.bx(S.wood, x - 0.25, x + 0.25, 0.0, 0.5, 0.6, 4.4)
    M.bx(ir, 0, 8, 0.0, 0.5, 4.2, 4.6)
    M.bx(ir, 0, 8, 0.0, 0.5, 0.6, 0.9)
    for x in (0.2, 7.8):
        M.bx(ir, x - 0.2, x + 0.2, 0.0, 4.0, 4.2, 4.6)
        M.bx(ir, x - 0.2, x + 0.2, 0.0, 4.0, 0.6, 0.9)
    nb = 11 if M.hi else 5
    for i in range(nb):
        x = 0.8 + i * (6.4 / (nb - 1))
        M.bx(ir, x - 0.15, x + 0.15, 0.05, 0.45, 0.9, 4.2)
    for y in (2.0, 3.8):
        for x in (0.0, 7.6):
            M.bx(S.wood, x, x + 0.4, y - 0.2, y + 0.2, 0.9, 4.2)
    for x in (1.0, 7.0):
        M.beam(S.wood, (x, 0.5, -0.1), (x, 3.9, -2.8), 0.5, 0.6, ref=(1, 0, 0))


def common_dormer(M, S, patch=True):
    s = S.pitch(16)
    wd0, wd1, e, g = 1.5, 6.5, 5.2, 2.5
    xm = (wd0 + wd1) / 2
    yE, yR = e / s, (e + g) / s
    if patch:
        pl = [(-1, -2.5, -2.5 * s), (9, -2.5, -2.5 * s), (9, 6.5, 6.5 * s), (-1, 6.5, 6.5 * s)]
        S.roof_plane(M, pl, (0, -s, 1))
    wk = S.wall_k
    hx0, hx1, hz0, hz1 = 2.7, 5.3, 1.4, 4.2
    M.bx(wk, wd0, hx0, -0.1, 0.9, 0, e)
    M.bx(wk, hx1, wd1, -0.1, 0.9, 0, e)
    M.bx(wk, hx0, hx1, -0.1, 0.9, hz1, e)
    M.bx(wk, hx0, hx1, -0.1, 0.9, 0, hz0)
    M.poly(wk, [(wd0, -0.1, e), (wd1, -0.1, e), (xm, -0.1, e + g)], (0, -1, 0))
    S.window_unit(M, hx0, hx1, hz0, hz1, -0.1)
    M.poly("Wood", [(hx0, 1.0, hz0), (hx1, 1.0, hz0), (hx1, 1.0, hz1), (hx0, 1.0, hz1)], (0, -1, 0))
    for x, nx in ((wd0, -1), (wd1, 1)):
        M.poly(wk, [(x, -0.1, 0), (x, -0.1, e), (x, yE, e)], (nx, 0, 0))
    oe = 0.7
    M.roof_dormer = True
    L = [(wd0 - oe, -oe, e - oe), (xm, -oe, e + g), (xm, yR + 0.6, e + g), (wd0 - oe, yE + 0.6, e - oe)]
    R = [(wd1 + oe, yE + 0.6, e - oe), (xm, yR + 0.6, e + g), (xm, -oe, e + g), (wd1 + oe, -oe, e - oe)]
    S.roof_plane(M, L, roof_normal_hint(L))
    S.roof_plane(M, R, roof_normal_hint(R))
    M.prism_x(S.wood, 0, 0, [(0, 0), (0, 1), (1, 1)]) if False else None
    M.beam(S.wood, (wd0 - oe, -oe, e - oe), (xm, -oe, e + g), 0.5, 0.5, ref=(0, 1, 0))
    M.beam(S.wood, (wd1 + oe, -oe, e - oe), (xm, -oe, e + g), 0.5, 0.5, ref=(0, 1, 0))
    M.beam(S.wood, (xm, -oe, e + g), (xm, yR + 0.6, e + g), 0.7, 0.7, ref=(1, 0, 0))


def common_sign(M, S):
    """Enseigne en potence 4 x 3 ; mur d'attache a y = 4, console a z = 0..."""
    ir = S.iron
    M.bx(ir, 0, 0.5, 3.4, 4.0, 1.0, 5.6)
    M.beam(ir, (0.25, 3.7, 5.0), (0.25, 0.4, 5.0), 0.35, 0.35, ref=(1, 0, 0))
    M.beam(ir, (0.25, 3.7, 2.4), (0.25, 1.6, 4.9), 0.3, 0.3, ref=(1, 0, 0))
    for y in (0.8, 2.6):
        M.beam(ir, (0.25, y, 4.9), (0.25, y, 4.2), 0.12, 0.12, ref=(1, 0, 0))
    S.sign_board(M)
    S.anchors_sign = True


def common_fence(M, S):
    S.fence_geo(M)


def common_chimney(M, S):
    S.chimney_geo(M)
    M.anchors["fumee"] = [2.0, 2.0, S.chimney_h]


# ---- Marches Sylvestres : colombage, bardeaux tres pentus, souches et passerelles ----


class Sylvestres(Style):
    slug, nom, region = "sylvestres", "Marches Sylvestres", "marches_sylvestres"
    palette = {"Wall": (218, 198, 156), "Roof": (104, 76, 54), "Wood": (66, 44, 30),
               "Stone": (108, 104, 98), "Glass": (156, 204, 198), "Accent": (92, 132, 58)}
    alias = {"Trim": "Stone", "Glow": "Glass"}
    biomes = ["foret_feuillus", "foret_coniferes", "bois_feerique", "foret_champignons", "marais_tempere"]
    ov, zb, jet = 2.2, 2.0, 0.9
    pitch_ = {16: 1.75, 24: 1.5}
    roof_spec = dict(tw=1.5, exp=1.25, ov=0.7, lift=0.34, shape="pointed", jit=0.2, gap=0.09)
    iron, stone, wood = "Stone", "Stone", "Wood"
    stair_k, stair_solid, rail_iron = "Wood", False, False
    chimney_h = 11.0
    tag = "colombage sombre sur platre creme, bardeaux tres pentus, encorbellements, volets ouverts"

    def fill(self, M, x0, x1, z0, z1, y):
        M.bx("Wall", x0, x1, y + 0.2, y + 1.9, z0, z1)
        if M.hi and M.rng.random() < 0.3 and x1 - x0 > 2 and z1 - z0 > 4:
            M.crack("Stone", M.rng.uniform(x0 + 0.8, x1 - 0.8), z1 - 0.3, y + 0.17, M.rng.uniform(2.0, 3.8))

    def plinth(self, M, x0, x1, y):
        M.bx("Stone", x0, x1, y - 0.15, y + 1.9, 0, self.zb)
        M.blocks("Stone", x0, x1, 0, self.zb, y - 0.15, 0.28, bw=(1.6, 3.0), bh=(0.9, 1.1))
        if M.hi:
            for _ in range(2):
                x = M.rng.uniform(x0 + 0.5, max(x0 + 0.6, x1 - 0.5))
                M.mound("Accent", (x, y - 0.35, self.zb - 0.1), 0.9, 0.5, 0.45)

    def frame(self, M, w, kind, ground, y, hole):
        W = "Wood"
        zb = self.zb if ground else 0.0
        f0, f1 = y - 0.45, y + 0.6
        M.bx(W, 0, w, f0, f1, zb, zb + 0.85)
        M.bx(W, 0, w, f0 - 0.05, f1 + 0.05, 11.0, 12.0)
        for x in (0, w - 0.55):
            M.bx(W, x, x + 0.55, f0, f1, zb, 11.0)
        if not ground:
            M.bx(W, 0, w, y - 0.55, y + 0.7, 0.0, 0.2)
            if M.hi:
                for x in (1.0, w - 1.0):
                    M.beam(W, (x, y - 0.1, -0.05), (x, y + 1.0, -2.0), 0.55, 0.6, ref=(1, 0, 0))
        zt = zb + 0.85
        if kind == "plain":
            xc = w / 2
            M.bx(W, xc - 0.28, xc + 0.28, f0, f1, zt, 11.0)
            M.bx(W, 0, w, f0, f1, 6.7, 7.5)
            M.beam(W, (0.55, y + 0.1, zt), (xc - 0.28, y + 0.1, 6.7), 0.5, 0.9)
            M.beam(W, (w - 0.55, y + 0.1, zt), (xc + 0.28, y + 0.1, 6.7), 0.5, 0.9)
            M.beam(W, (xc - 0.28, y + 0.1, 7.5), (0.55, y + 0.1, 11.0), 0.5, 0.9)
            M.beam(W, (xc + 0.28, y + 0.1, 7.5), (w - 0.55, y + 0.1, 11.0), 0.5, 0.9)
        elif kind == "window":
            hx0, hx1, hz0, hz1 = hole
            for x in (hx0 - 0.5, hx1):
                M.bx(W, x, x + 0.5, f0, f1, zt, 11.0)
            M.bx(W, hx0 - 0.5, hx1 + 0.5, f0, f1, hz1, hz1 + 0.75)
            M.beam(W, (0.55, y + 0.1, zt), (hx0 - 0.5, y + 0.1, hz0 - 0.4), 0.45, 0.9)
            M.beam(W, (w - 0.55, y + 0.1, zt), (hx1 + 0.5, y + 0.1, hz0 - 0.4), 0.45, 0.9)
            M.beam(W, (0.55, y + 0.1, 11.0), (hx0 - 0.5, y + 0.1, hz1 + 0.75), 0.45, 0.9)
            M.beam(W, (w - 0.55, y + 0.1, 11.0), (hx1 + 0.5, y + 0.1, hz1 + 0.75), 0.45, 0.9)
        else:
            hx0, hx1, hz0, hz1 = hole
            for x in (hx0 - 0.6, hx1):
                M.bx(W, x, x + 0.6, f0, f1, hz0, 11.0)
            M.bx(W, hx0 - 0.6, hx1 + 0.6, f0, f1, hz1, hz1 + 0.9)
            M.beam(W, (0.55, y + 0.1, zt), (hx0 - 0.6, y + 0.1, 8.0), 0.45, 0.9)
            M.beam(W, (w - 0.55, y + 0.1, zt), (hx1 + 0.6, y + 0.1, 8.0), 0.45, 0.9)

    def window_unit(self, M, x0, x1, z0, z1, y):
        W = "Wood"
        M.bx(W, x0 - 0.3, x1 + 0.3, y - 0.75, y + 0.5, z0 - 0.5, z0 + 0.05)
        M.bx(W, x0 - 0.1, x0 + 0.35, y - 0.3, y + 0.9, z0, z1)
        M.bx(W, x1 - 0.35, x1 + 0.1, y - 0.3, y + 0.9, z0, z1)
        M.bx(W, x0, x1, y - 0.3, y + 0.9, z1 - 0.3, z1)
        M.poly("Glass", [(x0, y + 0.9, z0), (x1, y + 0.9, z0), (x1, y + 0.9, z1), (x0, y + 0.9, z1)], (0, -1, 0))
        xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
        M.bx(W, xm - 0.14, xm + 0.14, y + 0.55, y + 0.85, z0, z1)
        M.bx(W, x0, x1, y + 0.55, y + 0.85, zm - 0.14, zm + 0.14)
        if M.hi:
            for fx in (0.5, 0.25, 0.75):
                x = x0 + (x1 - x0) * fx
                M.bx("Stone", x - 0.04, x + 0.04, y + 0.7, y + 0.82, z0, z1)
        for sx, xa in ((-1, x0 - 1.85), (1, x1 + 0.15)):
            M.planks(W, xa, xa + 1.7, z0, z1, y - 0.9, d=0.3, pw=0.55)
            for z in (z0 + 0.6, z1 - 0.6):
                M.bx("Stone", xa, xa + 1.7, y - 1.25, y - 1.2 + 0.0, z - 0.1, z + 0.1) if False else M.bx(W, xa - 0.05, xa + 1.75, y - 1.05, y - 0.62, z - 0.2, z + 0.2)
        M.bx(W, x0 - 0.2, x1 + 0.2, y - 1.45, y - 0.3, z0 - 1.4, z0 - 0.55, skip=("+z",))
        for i in range(3 if M.hi else 2):
            xx = x0 + (i + 0.5) * (x1 - x0) / (3 if M.hi else 2)
            M.mound("Accent", (xx, y - 0.9, z0 - 0.55), 0.7, 0.55, 0.75)

    def door_unit(self, M, x0, x1, z0, z1, y):
        W = "Wood"
        M.planks(W, x0 + 0.2, x1 - 0.2, z0, z1 - 0.3, y + 0.7, d=0.35, pw=0.8)
        for z in (2.2, 5.0, 8.4):
            M.bx("Stone", x0 + 0.2, x1 - 0.8, y + 0.28, y + 0.38, z - 0.18, z + 0.18) if False else M.bx("Stone", x0 + 0.2, x1 - 1.2, y + 0.5, y + 0.66, z - 0.2, z + 0.2)
            M.bx("Stone", x0 + 0.2, x0 + 0.5, y + 0.5, y + 0.66, z - 0.45, z + 0.45)
        M.bx("Stone", x1 - 1.4, x1 - 1.0, y + 0.5, y + 0.66, 4.7, 5.1)
        M.bx(W, x0 - 0.1, x1 + 0.1, y - 0.2, y + 0.9, z1 - 0.3, z1 + 0.2)
        M.beam(W, (x0, y + 0.1, 8.4), (x0 + 1.5, y + 0.1, z1 + 0.1), 0.45, 0.8)
        M.beam(W, (x1, y + 0.1, 8.4), (x1 - 1.5, y + 0.1, z1 + 0.1), 0.45, 0.8)
        M.bx("Stone", x0 - 0.7, x1 + 0.7, y - 2.0, y + 0.8, 0.0, 0.35)
        M.bx("Stone", x0 - 0.2, x1 + 0.2, y - 1.2, y + 0.8, 0.35, 0.7)
        # auvent de bardeaux
        zt = z1 + 0.9
        L = [(x0 - 1.0, y - 2.2, zt - 0.5), (x1 + 1.0, y - 2.2, zt - 0.5), (x1 + 1.0, y + 0.5, zt + 1.7), (x0 - 1.0, y + 0.5, zt + 1.7)]
        self.roof_plane(M, L, (0, -1, 1))
        for x in (x0 - 0.7, x1 + 0.7):
            M.beam(W, (x, y - 2.0, zt - 0.5), (x, y + 0.3, zt - 0.1 - 1.2 * 0), 0.4, 0.4, ref=(1, 0, 0))
            M.beam(W, (x, y - 1.9, zt - 0.7), (x, y + 0.1, zt - 2.4), 0.4, 0.4, ref=(1, 0, 0))

    def eave(self, M, x0, x1, y, z, side):
        M.bx("Wood", x0, x1, y - 0.3 * 1 + (0.3 if side > 0 else 0) - (0 if side < 0 else 0.0), y + 0.15 + (0.3 if side > 0 else 0), z - 0.8, z + 0.35)
        if M.hi:
            x = x0 + 1.0
            while x < x1 - 0.3:
                M.beam("Wood", (x, y + side * 0.1, z + 0.05), (x, y + side * 0.1 + (-side) * 0.0, z + 0.05), 0.0, 0.0) if False else None
                x += 2.0

    def gable(self, M, span, y, H):
        yf = y + 0.2
        M.poly("Wall", [(0, yf, STOREY), (span, yf, STOREY), (span / 2, yf, STOREY + H)], (0, -1, 0))
        W = "Wood"
        z0 = STOREY
        for xa in (0, span):
            M.beam(W, (xa, y + 0.05, z0), (span / 2, y + 0.05, z0 + H), 0.8, 1.1)
        M.bx(W, 0, span, y - 0.3, y + 0.7, z0 - 0.05, z0 + 0.7)
        M.bx(W, span / 2 - 0.3, span / 2 + 0.3, y - 0.3, y + 0.7, z0, z0 + H * 0.82)
        zc = z0 + H * 0.45
        hw = span / 2 * (1 - 0.45)
        M.bx(W, span / 2 - hw, span / 2 + hw, y - 0.3, y + 0.7, zc, zc + 0.6)
        for sx in (-1, 1):
            M.beam(W, (span / 2 + sx * 0.3, y + 0.05, z0 + H * 0.45), (span / 2 + sx * (hw - 0.2), y + 0.05, z0 + 0.7), 0.45, 0.9)
        zw = z0 + H * 0.22
        r = 1.5
        M.tube("Wood", (span / 2, y - 0.2, zw), (span / 2, y + 0.5, zw), r + 0.35, r + 0.35, sides=8, caps=(True, False)) if False else None
        ring = [(span / 2 + math.cos(i / 8 * TAU) * r, zw + math.sin(i / 8 * TAU) * r) for i in range(8)]
        M.poly("Glass", [(a, y + 0.75, b) for a, b in ring], (0, -1, 0))
        for i in range(8):
            a, b = ring[i], ring[(i + 1) % 8]
            M.beam(W, (a[0], y + 0.2, a[1]), (b[0], y + 0.2, b[1]), 0.5, 0.9)
        M.bx(W, span / 2 - r, span / 2 + r, y + 0.4, y + 0.7, zw - 0.1, zw + 0.1)
        M.bx(W, span / 2 - 0.1, span / 2 + 0.1, y + 0.4, y + 0.7, zw - r, zw + r)
        s = H / (span / 2)
        for sx in (0, 1):
            xa = -0.0 if sx == 0 else span
            xb = span / 2
            M.beam(W, (xa - (1.2 if sx == 0 else -1.2), y - 0.9, z0 - s * 1.2 + 0.2), (xb, y - 0.9, z0 + H + 0.25), 0.9, 0.35, ref=(0, 1, 0))
        if M.hi:
            M.mound("Accent", (span * 0.2, y - 0.3, z0 + 0.7), 1.3, 0.5, 0.5)

    def sign_board(self, M):
        M.bx("Wood", 0.1, 0.4, 0.8, 2.6, 1.4, 4.2) if False else None
        M.bx("Wood", 0.05, 0.45, 0.9, 3.2, 1.2, 4.2)
        M.bx("Wood", 0.0, 0.5, 0.8, 3.3, 3.9, 4.3)
        M.bx("Accent", 0.45, 0.62, 1.4, 2.7, 2.3, 3.5)
        M.bx("Stone", 0.45, 0.6, 1.9, 2.2, 2.6, 3.1)


    def extra_modules(self):
        return [("souche", lambda M: stump(M, self, 8.0, 10.0), "module", (2, 2, 1), "souche geante (rayon 8, haut 10) portant une plateforme : socle des maisons arboricoles"),
                ("passerelle", lambda M: bridge(M, self), "module", (1, 1, 1), "passerelle de 8 de long, 4 de large, cordes et garde-corps ; se raccorde bout a bout le long de +X")]

    def buildings(self):
        return {
            "maison": dict(W=3, D=2, F=2, pat="wpw", dormers=[1], chimneys=[(0.68, 0.5)], door=1,
                           notes="maison a colombage de 24 x 16, deux niveaux, etage en encorbellement, lucarne et cheminee de pierre"),
            "grande_maison": dict(W=4, D=3, F=2, pat="wwp", dormers=[1, 3], chimneys=[(0.3, 0.5), (0.8, 0.5)], door=2,
                                  attach=[("balcon", 8, -4.9, 12, 0), ("balcon", 16, -4.9, 12, 0)],
                                  notes="grande maison de 32 x 24, portee 24, deux balcons d'etage, deux lucarnes, deux cheminees"),
            "boutique": dict(W=3, D=2, F=2, pat="wwp", door=1, chimneys=[(0.2, 0.5)], all_windows=True,
                             attach=[("enseigne", 18, -4.0, 6, 0), ("escalier", 28.0, 0, 0, 90)],
                             notes="boutique-atelier de 24 x 16 : enseigne en potence, escalier exterieur vers l'etage"),
            "maison_souche": dict(special="souche", notes="maison arboricole sur souche geante de rayon 13, reliee par une passerelle ; repere des Marches Sylvestres"),
        }

    def fence_geo(self, M):
        for i in range(5):
            x = 0.4 + i * 1.8
            h = 3.6 + M.rng.uniform(-0.2, 0.3)
            M.beam("Wood", (x, 0.5, 0), (x, 0.5, h), 0.7, 0.7, ref=(0, 1, 0))
            M.poly("Wood", [(x - 0.35, 0.15, h), (x + 0.35, 0.15, h), (x, 0.15, h + 0.7)], (0, -1, 0))
        for z in (1.0, 2.4):
            M.bx("Wood", 0, 8, 0.85, 1.2, z, z + 0.4)
        if M.hi:
            M.mound("Accent", (2.6, 0.2, 0.0), 1.2, 0.5, 0.7)

    def chimney_geo(self, M):
        M.bx("Stone", 0, 4, 0, 4, 0, 1.2)
        M.blocks("Stone", 0.3, 3.7, 0.0, 9.5, -0.0, 0.0) if False else None
        for (a, b, c, d, nz) in ((0.4, 3.6, 0.4, 0.4, (0, -1, 0)),):
            pass
        M.bx("Stone", 0.4, 3.6, 0.4, 3.6, 1.2, 9.4)
        for (ax, y) in ((0, 0.4), (1, 3.6)):
            pass
        M.blocks("Stone", 0.4, 3.6, 1.2, 9.4, 0.4, 0.25, bw=(1.0, 1.8), bh=(0.8, 1.1))
        M.bx("Stone", -0.2, 4.2, -0.2, 4.2, 9.4, 10.3)
        M.bx("Stone", 0.5, 3.5, 0.5, 3.5, 10.3, 11.0)
        M.bx("Wood", 0.9, 3.1, 0.9, 3.1, 11.0, 11.4)
        if M.hi:
            M.mound("Accent", (1.0, 0.3, 1.2), 1.0, 0.5, 0.6)
            M.mound("Accent", (3.2, 3.8, 9.45), 0.9, 0.5, 0.45)



def stump(M, S, r=8.0, h=10.0, cx=None, cy=None):
    cx = r if cx is None else cx
    cy = r if cy is None else cy
    rng = M.rng
    sides = 14 if M.hi else 9
    for i in range(sides):
        a0, a1 = i / sides * TAU, (i + 1) / sides * TAU
        am = (a0 + a1) / 2
        k0, k1, km = [1 + rng.uniform(-0.05, 0.05) for _ in range(3)]
        top = h * (1 + rng.uniform(-0.03, 0.03))
        for (z0, z1, rb, rt) in ((0, h * 0.45, r * 1.12, r * 0.98), (h * 0.45, top, r * 0.98, r * 0.93)):
            pts = [(cx + math.cos(a) * rr * kk, cy + math.sin(a) * rr * kk, z) for (a, rr, kk, z) in
                   ((a0, rb, k0, z0), (a1, rb, k1, z0), (a1, rt, k1, z1), (a0, rt, k0, z1))]
            M.poly("Wood", pts, (math.cos(am), math.sin(am), 0))
    ring = [(cx + math.cos(i / sides * TAU) * r * 0.93, cy + math.sin(i / sides * TAU) * r * 0.93, h) for i in range(sides)]
    M.poly("Wood", ring, (0, 0, 1))
    for i in range(sides):
        a = (i + 0.5) / sides * TAU
        if M.hi or i % 2 == 0:
            M.beam("Wood", (cx + math.cos(a) * r * 0.97, cy + math.sin(a) * r * 0.97, 0.6),
                   (cx + math.cos(a) * r * 1.02, cy + math.sin(a) * r * 1.02, h - 0.4), 0.8, 0.7, ref=(math.cos(a), math.sin(a), 0))
    for i in range(6):
        a = i / 6 * TAU + 0.3
        M.tube("Wood", (cx + math.cos(a) * r * 0.8, cy + math.sin(a) * r * 0.8, 2.6),
               (cx + math.cos(a) * r * 1.55, cy + math.sin(a) * r * 1.55, -0.2), 1.5, 0.45, sides=5, caps=(False, True), jit=0.1)
    for i in range(5 if M.hi else 2):
        a = rng.uniform(0, TAU)
        M.mound("Accent", (cx + math.cos(a) * r * 1.0, cy + math.sin(a) * r * 1.0, rng.uniform(1.5, 5.0)), 1.6, 1.2, 0.8)
    for i in range(4):
        a = i / 4 * TAU + 0.8
        M.mound("Accent", (cx + math.cos(a) * r * 0.6, cy + math.sin(a) * r * 0.6, h), 1.6, 1.3, 0.35)


def bridge(M, S):
    rng = M.rng
    n = 10
    for i in range(n):
        M.bx("Wood", i * 0.8 + 0.03, i * 0.8 + 0.77, 0.0, 4.0, 0.0, 0.35)
        if M.hi and i % 3 == 1:
            M.bx("Wood", i * 0.8 + 0.1, i * 0.8 + 0.7, 0.0, 4.0, 0.35, 0.37)
    for y in (0.1, 3.5):
        M.bx("Wood", 0, 8, y, y + 0.4, -0.5, 0.0)
    for x in (0.2, 4.0, 7.8):
        for y in (0.0, 3.7):
            M.bx("Wood", x - 0.2, x + 0.2, y, y + 0.3, 0, 4.2)
    for y in (0.15, 3.85):
        for z0, dz in ((1.3, 0.0), (3.6, 0.0)):
            prev = (0.0, z0 + 0.3)
            for j in range(1, 5):
                x = j * 2.0
                zz = z0 + 0.3 - 0.28 * math.sin(math.pi * (x % 4.0) / 4.0 if j % 2 else 0.0) if False else z0 + (0.3 if j % 2 == 0 else -0.2)
                M.beam("Wood", (prev[0], y, prev[1]), (x, y, zz), 0.16, 0.16, ref=(0, 1, 0))
                prev = (x, zz)
    if M.hi:
        for x in (2.0, 6.0):
            for y in (0.15, 3.85):
                M.beam("Wood", (x, y, 3.4), (x, y, 1.2), 0.12, 0.12)
        M.mound("Accent", (1.4, 0.1, 0.3), 1.0, 0.5, 0.35)
        M.mound("Accent", (6.4, 3.9, 0.3), 1.0, 0.5, 0.35)
    for x in (1.2, 6.8):
        M.beam("Wood", (x, 2.0, -0.5), (x, 2.0, -3.0), 0.5, 3.6, ref=(0, 1, 0)) if False else None


def souche_house(M, S, plan):
    stump(M, S, 13.0, 10.0, 12.0, 8.0)
    house = dict(W=3, D=2, F=1, pat="wpw", door=1, dormers=[1], chimneys=[(0.7, 0.5)])
    with M.at(0, 0, 10.0):
        assemble(M, S, house)
    with M.at(24.0, 4.0, 10.0):
        bridge(M, S)
    with M.at(32.0, 4.0, 10.0):
        bridge(M, S)
    M.anchors["fumee"] = M.anchors.get("fumee", [17, 8, 36])


Sylvestres.special = lambda self, M, plan: souche_house(M, self, plan)


# ----------------------------------------------------------------------------------------------
# === STYLES SUITE (suite) ===
# ----------------------------------------------------------------------------------------------



def drum(M, k, cx, cy, r, z0, z1, sides=10, bk=None, prot=0.3, bw=(1.6, 2.6), bh=(1.0, 1.4)):
    """Tour polygonale avec blocs en relief sur chaque face (si bk)."""
    ap = r * math.cos(math.pi / sides)
    fw = 2 * r * math.sin(math.pi / sides)
    for i in range(sides):
        a0, a1 = i / sides * TAU, (i + 1) / sides * TAU
        am = (a0 + a1) / 2
        p0 = (cx + math.cos(a0) * r, cy + math.sin(a0) * r)
        p1 = (cx + math.cos(a1) * r, cy + math.sin(a1) * r)
        M.poly(k, [(p0[0], p0[1], z0), (p1[0], p1[1], z0), (p1[0], p1[1], z1), (p0[0], p0[1], z1)], (math.cos(am), math.sin(am), 0))
        if bk:
            with M.at(cx + ap * math.cos(am) + fw / 2 * math.sin(am), cy + ap * math.sin(am) - fw / 2 * math.cos(am), 0, rz=am + math.pi / 2):
                M.blocks(bk, 0, fw, z0, z1, 0.0, prot, bw, bh)
    ring = [(cx + math.cos(i / sides * TAU) * r, cy + math.sin(i / sides * TAU) * r, z1) for i in range(sides)]
    M.poly(k, ring, (0, 0, 1))
    return ap


def face_at(M, cx, cy, r, sides, i):
    ap = r * math.cos(math.pi / sides)
    am = (i + 0.5) / sides * TAU
    return ap, am


# ---- Cote des Brisants : pierre grise, ardoise, bois sale, ports et tours de guet ----


class Brisants(Style):
    slug, nom, region = "brisants", "Côte des Brisants", "cote_des_brisants"
    palette = {"Wall": (138, 140, 142), "Stone": (216, 212, 198), "Roof": (72, 88, 106),
               "Wood": (112, 92, 72), "Glass": (138, 184, 202), "Glow": (255, 200, 100)}
    alias = {"Trim": "Wood", "Accent": "Wall"}
    biomes = ["cote_rocheuse", "falaises_calcaires", "plages_dunes_cotieres", "recifs", "archipel_tropical"]
    ov, zb, jet = 1.7, 2.4, 0.0
    pitch_ = {16: 1.0, 24: 0.85}
    roof_spec = dict(tw=1.7, exp=1.15, ov=0.6, lift=0.2, shape="square", jit=0.15, gap=0.1)
    wood, iron, stone = "Wood", "Wood", "Stone"
    stair_k, stair_solid, rail_iron = "Stone", True, True
    chimney_h = 11.8
    tag = "pierre grise appareillee, chaines d'angle calcaires, ardoise, bois sale, lanternes, quais"

    def fill(self, M, x0, x1, z0, z1, y):
        M.bx("Wall", x0, x1, y + 0.1, y + 1.9, z0, z1)
        M.blocks("Wall", x0, x1, z0, z1, y + 0.1, 0.32)

    def plinth(self, M, x0, x1, y):
        M.bx("Stone", x0, x1, y - 0.2, y + 1.9, 0, self.zb)
        M.blocks("Stone", x0, x1, 0, self.zb, y - 0.2, 0.25, bw=(1.8, 3.2), bh=(1.0, 1.2))

    def frame(self, M, w, kind, ground, y, hole):
        zb = self.zb if ground else 0.0
        M.bx("Stone", 0, w, y - 0.5, y + 1.9, 11.2, 12.0)
        M.bx("Stone", 0, w, y - 0.75, y + 1.9, 11.75, 12.1)
        z, i = zb, 0
        while z < 11.1:
            h = 1.6 if i % 2 else 1.1
            L = 1.5 if i % 2 else 0.9
            h = min(h, 11.2 - z)
            for xa in (0, w - L):
                M.bevel_block("Stone", xa, xa + L, z, z + h, y - 0.05, 0.5, 0.12, 0.1, M.hi)
            z += h
            i += 1
        if hole:
            hx0, hx1, hz0, hz1 = hole
            if kind == "window":
                for sx in (hx0 - 0.5, hx1):
                    M.bx("Stone", sx, sx + 0.5, y - 0.45, y + 0.6, hz0 - 0.3, hz1 + 0.5)
                M.bx("Stone", hx0 - 0.7, hx1 + 0.7, y - 0.6, y + 0.6, hz1, hz1 + 0.8)
                M.bx("Stone", hx0 - 0.8, hx1 + 0.8, y - 0.9, y + 0.6, hz0 - 0.55, hz0)
            else:
                for sx in (hx0 - 0.7, hx1):
                    M.bx("Stone", sx, sx + 0.7, y - 0.5, y + 0.7, hz0, hz1 + 1.0)
                M.bx("Stone", hx0 - 0.9, hx1 + 0.9, y - 0.6, y + 0.7, hz1, hz1 + 1.1)

    def window_unit(self, M, x0, x1, z0, z1, y):
        W = "Wood"
        M.poly("Glass", [(x0, y + 0.9, z0), (x1, y + 0.9, z0), (x1, y + 0.9, z1), (x0, y + 0.9, z1)], (0, -1, 0))
        xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
        M.bx(W, xm - 0.14, xm + 0.14, y + 0.5, y + 0.85, z0, z1)
        M.bx(W, x0, x1, y + 0.5, y + 0.85, zm - 0.14, zm + 0.14)
        for xa in (x0 - 1.9, x1 + 0.1):
            M.planks(W, xa, xa + 1.8, z0 - 0.2, z1 + 0.2, y - 0.4, d=0.3, pw=0.6)
            for z in (z0 + 0.5, z1 - 0.5):
                M.bx(W, xa - 0.05, xa + 1.85, y - 0.55, y - 0.1, z - 0.2, z + 0.2)
        if M.hi:
            M.bx(W, x0 - 0.3, x1 + 0.3, y - 1.2, y - 0.55, z0 - 1.3, z0 - 0.6)

    def door_unit(self, M, x0, x1, z0, z1, y):
        W = "Wood"
        M.planks(W, x0, x1, z0, z1, y + 0.8, d=0.35, pw=0.85)
        for z in (2.0, 5.2, 8.2):
            M.bx(W, x0, x1, y + 0.45, y + 0.62, z - 0.22, z + 0.22)
        M.bx(W, (x0 + x1) / 2 + 0.6, (x0 + x1) / 2 + 1.0, y + 0.45, y + 0.62, 4.6, 5.2)
        M.bx("Stone", x0 - 1.4, x1 + 1.4, y - 2.2, y + 0.8, 0.0, 0.4)
        M.bx("Stone", x0 - 0.7, x1 + 0.7, y - 1.3, y + 0.8, 0.4, 0.8)
        xl = x1 + 1.5
        M.bx(W, xl - 0.1, xl + 0.1, y - 1.4, y - 1.2, 8.2, 9.8)
        M.bx(W, xl - 0.1, xl + 0.1, y - 1.4, y - 0.4, 9.6, 9.8)
        M.bx("Glow", xl - 0.45, xl + 0.45, y - 1.9, y - 1.0, 7.0, 8.2)
        M.bx(W, xl - 0.55, xl + 0.55, y - 2.0, y - 0.9, 8.2, 8.5)

    def eave(self, M, x0, x1, y, z, side):
        M.bx("Wood", x0, x1, y - 0.25 + (0.25 if side > 0 else 0), y + 0.15 + (0.25 if side > 0 else 0), z - 0.6, z + 0.3)

    def ridge(self, M, x0, x1, y, H):
        M.prism_x("Roof", x0, x1, [(y - 0.8, H - 0.4), (y + 0.8, H - 0.4), (y + 0.35, H + 0.35), (y - 0.35, H + 0.35)])
        M.prism_x("Stone", x0, x1, [(y - 0.25, H + 0.3), (y + 0.25, H + 0.3), (y + 0.25, H + 0.5), (y - 0.25, H + 0.5)])

    def gable(self, M, span, y, H):
        yf = y + 0.2
        z0 = STOREY
        M.poly("Wall", [(0, yf, z0), (span, yf, z0), (span / 2, yf, z0 + H)], (0, -1, 0))
        for xa in (0, span):
            M.beam("Stone", (xa, y - 0.1, z0), (span / 2, y - 0.1, z0 + H), 0.8, 1.2)
        s = H / (span / 2)
        zz = z0 + 0.5
        while M.hi:
            hw = span / 2 - (zz - z0 + 1.2) / s
            if hw < 1.8:
                break
            for xa in (span / 2 - hw, span / 2 + hw - 1.6):
                M.bevel_block("Wall", xa, xa + 1.6, zz, zz + 1.1, yf, 0.3, 0.12, 0.1, False)
            zz += 1.3
        r, zw = 1.5, z0 + H * 0.3
        ring = [(span / 2 + math.cos(i / 8 * TAU) * r, zw + math.sin(i / 8 * TAU) * r) for i in range(8)]
        M.poly("Glass", [(a, y + 0.75, b) for a, b in ring], (0, -1, 0))
        for i in range(8):
            a, b = ring[i], ring[(i + 1) % 8]
            M.beam("Stone", (a[0], y + 0.1, a[1]), (b[0], y + 0.1, b[1]), 0.55, 1.0)
        M.bx("Wood", span / 2 - r, span / 2 + r, y + 0.4, y + 0.7, zw - 0.1, zw + 0.1)
        M.bx("Wood", span / 2 - 0.1, span / 2 + 0.1, y + 0.4, y + 0.7, zw - r, zw + r)

    def sign_board(self, M):
        M.bx("Wood", 0.0, 0.5, 0.9, 3.3, 1.0, 4.4)
        for z0, z1, y0, y1 in ((1.5, 3.9, 1.95, 2.25), (3.3, 3.6, 1.5, 2.7), (1.5, 1.8, 1.3, 2.9)):
            M.bx("Stone", 0.45, 0.65, y0, y1, z0, z1)
        M.beam("Stone", (0.55, 1.0, 1.7), (0.55, 1.9, 2.3), 0.3, 0.2, ref=(1, 0, 0))
        M.beam("Stone", (0.55, 3.0, 1.7), (0.55, 2.2, 2.3), 0.3, 0.2, ref=(1, 0, 0))

    def fence_geo(self, M):
        M.bx("Wall", 0, 8, 0.2, 1.4, 0, 2.2)
        M.blocks("Wall", 0, 8, 0, 2.2, 0.2, 0.25)
        M.bx("Stone", -0.1, 8.1, 0.0, 1.6, 2.2, 2.6)
        for x in (0.3, 4, 7.7):
            M.tube("Wood", (x, 0.8, 2.6), (x, 0.8, 5.0), 0.35, 0.3, sides=6)
        M.beam("Wood", (0.3, 0.8, 4.5), (4, 0.8, 3.9), 0.16, 0.16, ref=(0, 1, 0))
        M.beam("Wood", (4, 0.8, 3.9), (7.7, 0.8, 4.5), 0.16, 0.16, ref=(0, 1, 0))

    def chimney_geo(self, M):
        M.bx("Stone", 0, 4, 0, 4, 0, 1.0)
        M.bx("Wall", 0.3, 3.7, 0.3, 3.7, 1.0, 9.6)
        M.blocks("Wall", 0.3, 3.7, 1.0, 9.6, 0.3, 0.25, bw=(1.0, 1.7), bh=(0.9, 1.1))
        M.bx("Stone", -0.2, 4.2, -0.2, 4.2, 9.6, 10.4)
        for (a, b) in ((0.5, 1.4), (2.6, 3.5)):
            M.bx("Wall", a, b, 0.5, 3.5, 10.4, 11.4)
            M.bx("Wall", 0.5, 3.5, a, b, 10.4, 11.4)
        M.bx("Stone", 0.4, 3.6, 0.4, 3.6, 11.4, 11.8)

    def extra_modules(self):
        return [("quai", lambda M: quay(M, self), "module", (1, 2, 1), "quai de port 8 x 16, planches sur pieux, bollards et corde")]

    def buildings(self):
        return {
            "maison": dict(W=3, D=2, F=2, pat="wpw", chimneys=[(0.8, 0.5)], dormers=[], door=1,
                           notes="maison de pierre grise a chaines d'angle calcaires, ardoise, lanterne a la porte"),
            "grande_maison": dict(W=4, D=3, F=2, pat="wwp", chimneys=[(0.25, 0.5), (0.75, 0.5)], door=2,
                                  attach=[("balcon", 16, -4.0, 12, 0)],
                                  notes="maison d'armateur 32 x 24 : portee 24, balcon d'etage, deux cheminees"),
            "entrepot": dict(W=5, D=2, F=2, pat="pwp", chimneys=[], door=2, extras=warehouse_extras,
                             attach=[("escalier", 44.0, 0, 0, 90)],
                             notes="entrepot de port 40 x 16 : grue de hissage au pignon, escalier exterieur"),
            "tour_guet": dict(special="tour", notes="tour de guet a lanterne lumineuse (piece Glow) sur un petit quai ; repere cotier"),
        }

    def special(self, M, plan):
        lighthouse(M, self)


def warehouse_extras(M, S, plan):
    x = 8 * plan["W"]
    M.beam("Wood", (x - 1.0, 8.0, 25.5), (x + 7.5, 8.0, 25.5), 0.8, 0.8, ref=(0, 0, 1))
    M.beam("Wood", (x + 0.5, 8.0, 18.5), (x + 6.8, 8.0, 25.2), 0.6, 0.6, ref=(0, 1, 0))
    M.tube("Wood", (x + 7.5, 7.3, 24.6), (x + 7.5, 8.7, 24.6), 0.7, 0.7, sides=8)
    M.beam("Wood", (x + 7.5, 8.0, 24.0), (x + 7.5, 8.0, 16.0), 0.1, 0.1)
    M.bx("Wood", x + 6.7, x + 8.3, 7.2, 8.8, 13.6, 16.0)
    for z in (14.4, 15.2):
        M.bx("Wood", x + 6.65, x + 8.35, 7.15, 8.85, z, z + 0.15)


def quay(M, S):
    for i in range(20):
        M.bx("Wood", 0.0, 8.0, i * 0.8 + 0.03, i * 0.8 + 0.77, 3.0, 3.45)
    M.bx("Wood", -0.1, 0.5, 0, 16, 2.4, 3.6)
    M.bx("Wood", 7.5, 8.1, 0, 16, 2.4, 3.6)
    for y in (0.4, 5.6, 10.8, 15.6):
        for x in (0.1, 7.9):
            M.tube("Wood", (x, y, 0), (x, y, 3.0), 0.55, 0.5, sides=6)
    for y in (3.0, 13.0):
        M.tube("Wood", (7.0, y, 3.45), (7.0, y, 4.8), 0.5, 0.42, sides=8)
        M.tube("Wood", (7.0, y, 4.8), (7.0, y, 5.1), 0.7, 0.7, sides=8)
    M.beam("Wood", (7.0, 3.0, 4.2), (7.0, 13.0, 3.9), 0.16, 0.16, ref=(1, 0, 0))
    if M.hi:
        M.tube("Wood", (1.5, 6.0, 3.45), (1.5, 6.0, 5.2), 1.0, 1.0, sides=8)
        for z in (3.9, 4.8):
            M.tube("Wood", (1.5, 6.0, z - 0.1), (1.5, 6.0, z + 0.1), 1.08, 1.08, sides=8)
        M.bx("Wood", 2.6, 4.2, 9.0, 10.6, 3.45, 5.0)


def lighthouse(M, S):
    cx = cy = 12.0
    drum(M, "Stone", cx, cy, 11.0, 0, 3.0, 10, bk="Stone", prot=0.3)
    drum(M, "Wall", cx, cy, 8.0, 3.0, 40.0, 10, bk="Wall", prot=0.3)
    for z in (3.0, 14.0, 26.0, 38.0):
        drum(M, "Stone", cx, cy, 8.5, z, z + 0.8, 10)
    for z, ii in ((10, 3), (18, 6), (24, 9), (31, 2), (34, 7)):
        ap, am = face_at(M, cx, cy, 8.0, 10, ii)
        with M.at(cx + (ap + 0.35) * math.cos(am), cy + (ap + 0.35) * math.sin(am), z, rz=am + math.pi / 2):
            M.bx("Stone", -0.9, 0.9, -0.4, 0.2, -0.3, 3.4)
            M.bx("Glass", -0.6, 0.6, 0.0, 0.1, 0.0, 3.0)
    ap, am = face_at(M, cx, cy, 8.0, 10, 8)
    with M.at(cx + (ap + 0.2) * math.cos(am), cy + (ap + 0.2) * math.sin(am), 3.0, rz=am + math.pi / 2):
        M.bx("Stone", -2.6, 2.6, -1.4, 0.4, 0.0, 0.5)
        M.bx("Stone", -2.2, -1.5, -0.8, 0.4, 0.5, 6.4)
        M.bx("Stone", 1.5, 2.2, -0.8, 0.4, 0.5, 6.4)
        M.bx("Stone", -2.2, 2.2, -0.8, 0.4, 6.4, 7.2)
        M.bx("Wood", -1.5, 1.5, -0.4, 0.2, 0.5, 6.4)
        M.bx("Wood", 0.9, 1.1, -0.9, -0.45, 3.0, 3.6)
    drum(M, "Stone", cx, cy, 10.0, 40.0, 41.6, 10)
    for i in range(10):
        a = i / 10 * TAU
        px, py = cx + math.cos(a) * 9.6, cy + math.sin(a) * 9.6
        M.bx("Wood", px - 0.2, px + 0.2, py - 0.2, py + 0.2, 41.6, 44.4)
        a1 = (i + 1) / 10 * TAU
        M.beam("Wood", (px, py, 44.2), (cx + math.cos(a1) * 9.6, cy + math.sin(a1) * 9.6, 44.2), 0.3, 0.4, ref=(0, 0, 1))
    drum(M, "Wall", cx, cy, 5.2, 41.6, 49.0, 8)
    M.tube("Glow", (cx, cy, 42.6), (cx, cy, 48.0), 2.6, 2.6, sides=8)
    for i in range(8):
        ap, am = face_at(M, cx, cy, 5.2, 8, i)
        with M.at(cx + (ap + 0.15) * math.cos(am), cy + (ap + 0.15) * math.sin(am), 42.6, rz=am + math.pi / 2):
            M.bx("Glass", -1.3, 1.3, 0.0, 0.1, 0.0, 5.0)
    drum(M, "Stone", cx, cy, 6.0, 49.0, 50.0, 8)
    ring = [(cx + math.cos(i / 8 * TAU) * 6.4, cy + math.sin(i / 8 * TAU) * 6.4) for i in range(8)]
    for i in range(8):
        a, b = ring[i], ring[(i + 1) % 8]
        M.poly("Roof", [(a[0], a[1], 50.0), (b[0], b[1], 50.0), (cx, cy, 60.0)], ((a[0] + b[0]) / 2 - cx, (a[1] + b[1]) / 2 - cy, 1.3))
    M.tube("Wood", (cx, cy, 60.0), (cx, cy, 63.0), 0.3, 0.1, sides=5)
    M.anchors["lumiere"] = [cx, cy, 45.3]
    with M.at(24.0, 4.0, 0):
        quay(M, S)
    for i in range(7):
        a = i / 7 * TAU + 0.4
        M.mound("Stone", (cx + math.cos(a) * 12.5, cy + math.sin(a) * 12.5, 0.0), 3.4, 3.0, 2.2, sides=6)


def snow_cap(M, pts, nh, depth=0.9, shrink=0.86):
    """Couche de neige epaisse (piece Accent) posee sur un pan : tronc de pyramide."""
    P = [Vector(p) for p in pts]
    n = newell(P)
    if n.dot(Vector(nh)) < 0:
        n = -n
    n.normalize()
    c = sum(P, Vector()) / len(P)
    low = [c + (p - c) * shrink + n * 0.15 for p in P]
    top = [c + (p - c) * (shrink - 0.1) + n * depth for p in P]
    k = len(P)
    faces = [tuple(range(k)), tuple(range(k, 2 * k))] + [(i, (i + 1) % k, k + (i + 1) % k, k + i) for i in range(k)]
    M.solid("Accent", low + top, faces)
    if M.hi:
        for i in range(k):
            a, b = low[i], low[(i + 1) % k]
            q = a + (b - a) * 0.5
            M.mound("Accent", q - Vector((0, 0, 0.1)), 0.9, 0.9, 0.55, sides=6, rings=2)


# ---- Couronne Blanche : rondins lourds, dalles de pierre, neige, forteresses de col ----


class Couronne(Style):
    slug, nom, region = "couronne", "Couronne Blanche", "couronne_blanche"
    palette = {"Wood": (128, 86, 52), "Roof": (118, 122, 130), "Stone": (150, 152, 158),
               "Trim": (54, 56, 62), "Glass": (176, 214, 230), "Accent": (244, 248, 255)}
    alias = {"Wall": "Wood", "Glow": "Glass"}
    biomes = ["taiga", "toundra", "hauts_pics_enneiges", "fjords", "glacier", "foret_givree", "lacs_altitude"]
    ov, zb, jet = 2.6, 2.0, 0.0
    pitch_ = {16: 0.6, 24: 0.52}
    roof_spec = dict(tw=3.1, exp=2.0, ov=0.45, lift=0.5, shape="square", jit=0.3, gap=0.16)
    win = (2.0, 6.0, 10.0)
    door = (1.7, 0.6, 8.0)
    wood, iron, stone, wall_k = "Wood", "Trim", "Stone", "Wood"
    stair_k, stair_solid, rail_iron = "Stone", True, False
    chimney_h = 11.4
    tag = "rondins lourds a entailles d'angle, dalles de pierre chargees de neige, ferrures noires, forteresses de col"

    def fill(self, M, x0, x1, z0, z1, y):
        n = max(1, int(round((z1 - z0) / 2.0)))
        rh = (z1 - z0) / n
        M.bx("Wood", x0, x1, y + 0.9, y + 1.9, z0, z1)
        for i in range(n):
            zc = z0 + (i + 0.5) * rh
            r = rh / 2 * 1.04
            M.tube("Wood", (x0, y + r - 0.12, zc), (x1, y + r - 0.12, zc), r, r, sides=8 if M.hi else 6, jit=0.03 if M.hi else 0)

    def plinth(self, M, x0, x1, y):
        M.bx("Stone", x0, x1, y - 0.2, y + 1.9, 0, self.zb)
        M.blocks("Stone", x0, x1, 0, self.zb, y - 0.2, 0.3, bw=(2.0, 3.6), bh=(1.0, 1.3))

    def frame(self, M, w, kind, ground, y, hole):
        zb = self.zb if ground else 0.0
        n = int(round((STOREY - zb) / 2.0))
        for i in range(n):
            zc = zb + (i + 0.5) * (STOREY - zb) / n
            r = (STOREY - zb) / n / 2 * 1.04
            for xe in (0.0, w):
                yy = y + r + (0.35 if i % 2 else -0.05)
                M.tube("Wood", (xe - 0.9, yy, zc), (xe + 0.9, yy, zc), r, r, sides=8 if M.hi else 6)
        if hole and kind == "door":
            hx0, hx1, hz0, hz1 = hole
            M.bx("Wood", hx0 - 0.7, hx0, y - 0.5, y + 0.8, hz0, hz1 + 1.0)
            M.bx("Wood", hx1, hx1 + 0.7, y - 0.5, y + 0.8, hz0, hz1 + 1.0)
            M.bx("Wood", hx0 - 0.9, hx1 + 0.9, y - 0.5, y + 0.8, hz1, hz1 + 1.1)

    def window_unit(self, M, x0, x1, z0, z1, y):
        W = "Wood"
        M.bx(W, x0 - 0.5, x0, y - 0.35, y + 0.9, z0 - 0.4, z1 + 0.4)
        M.bx(W, x1, x1 + 0.5, y - 0.35, y + 0.9, z0 - 0.4, z1 + 0.4)
        M.bx(W, x0 - 0.5, x1 + 0.5, y - 0.35, y + 0.9, z1, z1 + 0.5)
        M.bx(W, x0 - 0.6, x1 + 0.6, y - 0.6, y + 0.9, z0 - 0.5, z0)
        M.poly("Glass", [(x0, y + 0.9, z0), (x1, y + 0.9, z0), (x1, y + 0.9, z1), (x0, y + 0.9, z1)], (0, -1, 0))
        xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
        M.bx("Trim", xm - 0.1, xm + 0.1, y + 0.55, y + 0.85, z0, z1)
        M.bx("Trim", x0, x1, y + 0.55, y + 0.85, zm - 0.1, zm + 0.1)
        for xa in (x0 - 1.7, x1 + 0.2):
            M.planks(W, xa, xa + 1.5, z0 - 0.2, z1 + 0.3, y - 0.9, d=0.3, pw=0.5)
            for z in (z0 + 0.4, z1 - 0.4):
                M.bx("Trim", xa - 0.05, xa + 1.55, y - 1.0, y - 0.6, z - 0.15, z + 0.15)

    def door_unit(self, M, x0, x1, z0, z1, y):
        M.planks("Wood", x0, x1, z0, z1, y + 0.75, d=0.4, pw=0.85)
        for z in (1.6, 4.0, 6.4):
            M.bx("Trim", x0, x1, y + 0.4, y + 0.58, z - 0.22, z + 0.22)
        M.bx("Trim", (x0 + x1) / 2 + 0.5, (x0 + x1) / 2 + 0.9, y + 0.35, y + 0.58, 3.4, 4.2)
        M.bx("Stone", x0 - 1.2, x1 + 1.2, y - 2.0, y + 0.8, 0.0, 0.5)
        M.bx("Stone", x0 - 0.5, x1 + 0.5, y - 1.2, y + 0.8, 0.5, 1.0)

    def eave(self, M, x0, x1, y, z, side):
        yy = y + (0.3 if side > 0 else 0)
        M.bx("Wood", x0, x1, yy - 0.3, yy + 0.3, z - 0.9, z + 0.35)
        if M.hi:
            x = x0 + 1.5
            while x < x1 - 0.6:
                M.tube("Wood", (x, yy + side * 0.9, z - 0.2), (x, yy + 0.2, z - 0.2), 0.45, 0.45, sides=6)
                x += 3.0

    def ridge(self, M, x0, x1, y, H):
        M.tube("Wood", (x0, y, H + 0.25), (x1, y, H + 0.25), 0.8, 0.8, sides=7)
        M.mound("Accent", ((x0 + x1) / 2, y, H + 0.5), (x1 - x0) / 2 - 0.4, 1.4, 0.9, sides=8, rings=2)

    def roof_plane(self, M, pts, nh):
        M.tiles("Roof", pts, nh, self.roof_spec)
        snow_cap(M, pts, nh, 0.8, 0.88)

    def gable(self, M, span, y, H):
        z0 = STOREY
        s = H / (span / 2)
        zz = z0
        while True:
            hw = span / 2 - (zz + 1.0 - z0) / s
            if hw < 1.3:
                break
            M.tube("Wood", (span / 2 - hw, y + 1.0, zz + 1.0), (span / 2 + hw, y + 1.0, zz + 1.0), 1.0, 1.0, sides=7)
            zz += 2.0
        M.poly("Wood", [(0, y + 0.9, z0), (span, y + 0.9, z0), (span / 2, y + 0.9, z0 + H)], (0, -1, 0))
        for xa in (0, span):
            M.beam("Wood", (xa, y - 0.4, z0 - 0.3), (span / 2, y - 0.4, z0 + H + 0.1), 0.9, 0.9)
        M.tube("Wood", (span / 2, y - 0.3, z0 + H - 0.5), (span / 2, y - 1.2, z0 + H + 0.9), 0.45, 0.3, sides=5)

    def sign_board(self, M):
        M.bx("Wood", 0.0, 0.5, 0.8, 3.4, 1.2, 4.2)
        M.bx("Trim", 0.45, 0.62, 1.9, 2.3, 1.6, 3.9)
        M.bx("Trim", 0.45, 0.62, 1.4, 2.8, 3.3, 3.9)

    def fence_geo(self, M):
        for i in range(8):
            x = 0.5 + i * 1.0
            h = 4.4 + M.rng.uniform(-0.3, 0.3)
            M.tube("Wood", (x, 0.6, 0), (x, 0.6, h), 0.5, 0.45, sides=6 if M.hi else 5, caps=(False, False))
            M.poly("Wood", [(x - 0.47, 0.6, h), (x + 0.47, 0.6, h), (x, 0.6, h + 1.0)], (0, -1, 0))
        for z in (1.3, 3.0):
            M.bx("Trim", 0, 8, 0.0, 0.25, z, z + 0.3)
        M.mound("Accent", (2.0, 0.4, 0.0), 2.4, 1.0, 0.8)

    def chimney_geo(self, M):
        M.bx("Stone", 0, 4.4, 0, 4.4, 0, 1.2)
        M.bx("Stone", 0.4, 4.0, 0.4, 4.0, 1.2, 10.0)
        M.blocks("Stone", 0.4, 4.0, 1.2, 10.0, 0.4, 0.28, bw=(1.2, 2.0), bh=(1.0, 1.4))
        M.bx("Stone", -0.2, 4.6, -0.2, 4.6, 10.0, 10.9)
        M.bx("Trim", 0.8, 3.6, 0.8, 3.6, 10.9, 11.4)
        M.mound("Accent", (2.2, 2.2, 10.9), 2.6, 2.6, 0.7, sides=8)

    def extra_modules(self):
        return [("rempart_droit", lambda M: rampart(M, self, 0.0), "module", (1, 1, 1), "rempart creneles de 8 x 4 x 16, chemin de ronde, meurtrieres"),
                ("rempart_pente", lambda M: rampart(M, self, 4.0), "module", (1, 1, 1), "rempart qui epouse la crete : monte de 4 sur 8 (pente 27 degres)"),
                ("rempart_angle", lambda M: rampart_corner(M, self), "module", (1, 1, 1), "angle de rempart 8 x 8 (coin exterieur a l'origine)"),
                ("tour_rempart", lambda M: wall_tower(M, self), "module", (2, 2, 3), "tour carree de rempart 16 x 16 x 32, creneaux, bandes de fer")]

    def buildings(self):
        return {
            "chalet": dict(W=3, D=2, F=1, pat="wpw", chimneys=[(0.75, 0.5)], door=1, notes="chalet alpin de rondins lourds, toit de dalles charge de neige, cheminee de pierre"),
            "grand_chalet": dict(W=4, D=3, F=2, pat="wwp", chimneys=[(0.3, 0.5), (0.75, 0.5)], door=2, attach=[("balcon", 16, -4.0, 12, 0)],
                                 notes="halle de bois 32 x 24, deux niveaux, balcon d'etage, deux cheminees"),
            "scierie": dict(W=4, D=2, F=1, pat="pwp", chimneys=[], door=2, extras=sawmill_extras, notes="atelier-scierie : pile de grumes, chevalet et scie"),
            "forteresse_col": dict(special="forteresse", notes="forteresse de col : porte entre deux tours, remparts creneles, donjon de pierre"),
        }

    def special(self, M, plan):
        fortress(M, self)


def sawmill_extras(M, S, plan):
    for i in range(3):
        for j in range(4 - i):
            y = -9.0 + j * 2.1 + i * 1.05
            M.tube("Wood", (4.0, y, 1.05 + i * 1.85), (14.0, y, 1.05 + i * 1.85), 1.0, 1.0, sides=7)
    M.bx("Wood", 18.0, 30.0, -8.0, -6.5, 3.2, 3.8)
    for x in (18.5, 29.5):
        for y in (-8.0, -6.5):
            M.bx("Wood", x - 0.3, x + 0.3, y, y + 0.5, 0, 3.4)
    M.tube("Wood", (18.2, -7.3, 4.4), (29.8, -7.3, 4.4), 1.0, 1.0, sides=7)
    M.bx("Trim", 22.0, 26.0, -7.5, -7.1, 3.8, 6.6)
    for i in range(10):
        x = 22.2 + i * 0.4
        M.poly("Trim", [(x, -7.52, 6.6), (x + 0.2, -7.52, 6.3), (x + 0.4, -7.52, 6.6)], (0, -1, 0))
    M.mound("Accent", (9.0, -6.0, 6.6), 5.5, 3.0, 0.5)


def merlons(M, k, x0, x1, y0, y1, z, snow=True):
    n = max(1, int((x1 - x0) / 2.0))
    w = (x1 - x0) / n
    for i in range(n):
        if i % 2 == 0:
            M.bx(k, x0 + i * w, x0 + (i + 1) * w, y0, y1, z, z + 2.2)
            if snow:
                M.mound("Accent", (x0 + (i + 0.5) * w, (y0 + y1) / 2, z + 2.2), w / 2 + 0.15, (y1 - y0) / 2 + 0.2, 0.7, sides=6)


def rampart(M, S, rise):
    """Mur 8 long (x), epaisseur 4 (y 0..4), hauteur 14, chemin de ronde, creneaux cote -Y ; rise = pente."""
    def Z(x):
        return rise * x / 8.0
    for i in range(4):
        xa, xb = 2.0 * i, 2.0 * (i + 1)
        z0, z1 = Z(xa), Z(xb)
        M.solid("Stone", [(xa, 0, 0), (xb, 0, 0), (xb, 4, 0), (xa, 4, 0), (xa, 0, 14 + z0), (xb, 0, 14 + z1), (xb, 4, 14 + z1), (xa, 4, 14 + z0)],
                [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
    rng = M.rng
    z, row = 0.0, 0
    while z < 13.5:
        h = rng.uniform(1.3, 1.9)
        x = -rng.uniform(0, 2.0) * (row % 2)
        while x < 8.0:
            w = rng.uniform(2.2, 3.8)
            xa, xb = max(x, 0), min(x + w, 8)
            if xb - xa > 0.4 and (M.hi or row % 2 == 0):
                zz = z + Z((xa + xb) / 2)
                M.bevel_block("Stone", xa, xb, zz, min(zz + h, 14 + Z((xa + xb) / 2) - 0.1), 0.0, 0.3 * rng.uniform(0.7, 1.2), 0.16, 0.12, M.hi)
            x += w
        z += h
        row += 1
    for i in range(4):
        xa, xb = 2.0 * i, 2.0 * (i + 1)
        zt = 14 + Z((xa + xb) / 2)
        if i % 2 == 0:
            M.beam("Stone", (xa, 0.7, zt + 1.1), (xb, 0.7, zt + 1.1 + rise / 4.0), 2.2, 1.2, ref=(0, 1, 0))
            M.mound("Accent", ((xa + xb) / 2, 0.7, zt + 2.2), 1.2, 0.8, 0.6, sides=6)
    M.beam("Stone", (0, 3.4, 14.5), (8, 3.4, 14.5 + rise), 0.8, 0.8, ref=(0, 1, 0))
    M.mound("Accent", (4.0, 2.0, 14.0 + Z(4.0)), 3.4, 1.4, 0.5, sides=7)
    for xm in (2.0, 6.0):
        M.bx("Trim", xm - 0.3, xm + 0.3, -0.35, -0.2, 6.0 + Z(xm), 8.4 + Z(xm))


def rampart_corner(M, S):
    M.bx("Stone", 0, 8, 0, 4, 0, 14)
    M.bx("Stone", 0, 4, 4, 8, 0, 14)
    M.blocks("Stone", 0, 8, 0, 14, 0.0, 0.3, bw=(2.2, 3.6), bh=(1.3, 1.9))
    with M.at(0, 8, 0, rz=-math.pi / 2):
        M.blocks("Stone", 0, 8, 0, 14, 0.0, 0.3, bw=(2.2, 3.6), bh=(1.3, 1.9))
    for (x, y, dx, dy) in ((0.0, 0.0, 2.0, 2.0), (3.0, 0.0, 2.0, 2.0), (6.0, 0.0, 2.0, 2.0), (0.0, 3.0, 2.0, 2.0), (0.0, 6.0, 2.0, 2.0)):
        M.bx("Stone", x, x + dx, y, y + dy, 14.0, 16.2)
        M.mound("Accent", (x + 1.0, y + 1.0, 16.2), 1.2, 1.2, 0.7, sides=6)
    M.mound("Accent", (2.4, 2.4, 14.0), 2.2, 2.2, 0.5, sides=7)


def wall_tower(M, S):
    M.bx("Stone", 0, 16, 0, 16, 0, 28)
    for r in (0, 90, 180, 270):
        with M.at(0, 0, 0, rz=math.radians(r), pivot=(8, 8)):
            M.blocks("Stone", 0, 16, 0, 28, 0.0, 0.3, bw=(2.4, 4.0), bh=(1.4, 2.0))
            M.bx("Stone", 4.0, 6.0, -0.4, 0.2, 12.0, 15.0)
            M.bx("Glass", 4.5, 5.5, 0.1, 0.25, 12.4, 14.6)
            M.bx("Trim", 7.5, 8.5, -0.5, -0.3, 18.0, 25.0)
    M.bx("Stone", -1.0, 17.0, -1.0, 17.0, 28.0, 30.0)
    for r in (0, 90, 180, 270):
        with M.at(0, 0, 0, rz=math.radians(r), pivot=(8, 8)):
            merlons(M, "Stone", -1.0, 17.0, -1.0, 0.8, 30.0)
    M.bx("Accent", 0.0, 16.0, 0.0, 16.0, 30.0, 30.6)
    M.mound("Accent", (8, 8, 30.6), 6.0, 6.0, 1.2, sides=8)


def fortress(M, S):
    with M.at(0, 0, 0):
        wall_tower(M, S)
    with M.at(40, 0, 0):
        wall_tower(M, S)
    M.bx("Stone", 16, 40, 2, 14, 0, 18)
    M.blocks("Stone", 16, 40, 0, 18, 2.0, 0.3, bw=(2.4, 4.0), bh=(1.4, 2.0))
    M.bx("Stone", 15.5, 40.5, 1.5, 14.5, 18, 19.0)
    merlons(M, "Stone", 16, 40, 1.5, 3.0, 19.0)
    for xa in (19.8, 36.2):
        M.bx("Stone", xa - 0.9, xa + 0.9, 1.4, 2.4, 0, 10.5)
    M.bx("Stone", 20.0, 36.0, 1.4, 2.4, 10.0, 11.0)
    M.bx("Wood", 21.0, 35.0, 1.6, 2.0, 0.0, 9.2)
    for i in range(9):
        M.bx("Trim", 21.4 + i * 1.5, 21.8 + i * 1.5, 1.2, 1.5, 0.0, 9.0)
    for z in (2.5, 6.0):
        M.bx("Trim", 21.0, 35.0, 1.1, 1.5, z, z + 0.4)
    for i in range(3):
        with M.at(-8.0 * (i + 1), 0, 0):
            rampart(M, S, 0.0)
        with M.at(56 + 8.0 * i, 0, 0):
            rampart(M, S, 0.0)
    with M.at(20, 16, 0):
        M.bx("Stone", 0, 16, 0, 12, 0, 30)
        M.blocks("Stone", 0, 16, 0, 30, 0.0, 0.3, bw=(2.4, 4.0), bh=(1.4, 2.0))
        merlons(M, "Stone", 0, 16, 0, 1.6, 30.0)
        M.mound("Accent", (8, 6, 30.0), 6.4, 4.4, 1.0, sides=8)
        M.bx("Trim", 7, 9, -0.4, -0.2, 10, 24)


# ---- Terres de Braise : basalte noir, toles cuivrees, forges et hauts-fourneaux ----


class Braise(Style):
    slug, nom, region = "braise", "Terres de Braise", "terres_de_braise"
    palette = {"Wall": (46, 46, 54), "Stone": (122, 74, 58), "Roof": (200, 112, 66),
               "Trim": (74, 66, 66), "Glass": (240, 156, 80), "Glow": (255, 120, 40)}
    alias = {"Wood": "Trim", "Accent": "Glow"}
    biomes = ["volcan_actif", "plaine_cendres", "champs_geothermiques", "plateau_foudroye", "foret_petrifiee"]
    ov, zb, jet = 1.4, 2.0, 0.0
    pitch_ = {16: 0.8, 24: 0.7}
    roof_spec = dict(tw=2.2, exp=4.0, ov=0.35, lift=0.3, shape="square", jit=0.08, gap=0.26)
    win = (3.0, 5.0, 9.0)
    door = (1.6, 0.6, 9.5)
    wood, iron, stone, wall_k = "Trim", "Trim", "Stone", "Wall"
    stair_k, stair_solid, rail_iron = "Wall", True, True
    chimney_h = 14.3
    tag = "colonnes de basalte hexagonales, bandes de fer, toles de cuivre, fissures et fournaises Glow, hautes cheminees"

    def fill(self, M, x0, x1, z0, z1, y):
        M.bx("Wall", x0, x1, y + 0.9, y + 1.9, z0, z1)
        n = max(1, int(round((x1 - x0) / 1.7)))
        w = (x1 - x0) / n
        rng = M.rng
        for i in range(n):
            cx = x0 + (i + 0.5) * w
            pr = rng.uniform(0.0, 0.45)
            top = z1 - (rng.uniform(0, 0.3) if M.hi else 0)
            M.tube("Wall", (cx, y + 0.85 - pr * 0.6, z0), (cx, y + 0.85 - pr * 0.6, top), w / 2 * 1.0, sides=6, caps=(False, True))
        if M.hi and z1 - z0 > 4:
            M.crack("Glow", rng.uniform(x0 + 0.5, x1 - 0.5), z1 - 0.5, y - 0.1, rng.uniform(2.5, 5.0), 0.12)

    def plinth(self, M, x0, x1, y):
        M.bx("Stone", x0, x1, y - 0.3, y + 1.9, 0, self.zb)
        M.blocks("Stone", x0, x1, 0, self.zb, y - 0.3, 0.3, bw=(1.8, 2.8), bh=(0.9, 1.1))

    def frame(self, M, w, kind, ground, y, hole):
        zb = self.zb if ground else 0.0
        for z in ((4.3, 9.8) if kind != "window" else (3.6, 10.6)):
            M.bx("Trim", 0, w, y - 0.75, y + 0.2, z, z + 0.5)
            if M.hi:
                for x in (0.5, w - 0.5, w / 2):
                    M.bx("Trim", x - 0.18, x + 0.18, y - 0.9, y - 0.75, z + 0.1, z + 0.4)
        M.bx("Trim", 0, w, y - 0.8, y + 1.9, 11.4, 12.0)
        for xe in (0, w - 0.6):
            M.bx("Trim", xe, xe + 0.6, y - 0.8, y + 1.0, zb, 11.4)
        if hole:
            hx0, hx1, hz0, hz1 = hole
            if kind == "window":
                M.bx("Trim", hx0 - 0.4, hx1 + 0.4, y - 0.85, y + 0.3, hz1, hz1 + 0.6)
                M.bx("Trim", hx0 - 0.4, hx1 + 0.4, y - 0.85, y + 0.3, hz0 - 0.5, hz0)
                for sx in (hx0 - 0.4, hx1):
                    M.bx("Trim", sx, sx + 0.4, y - 0.85, y + 0.3, hz0 - 0.5, hz1 + 0.6)
            else:
                for sx in (hx0 - 0.7, hx1):
                    M.bx("Stone", sx, sx + 0.7, y - 0.8, y + 0.7, hz0, hz1 + 0.7)
                M.bx("Stone", hx0 - 0.9, hx1 + 0.9, y - 0.8, y + 0.7, hz1, hz1 + 0.9)

    def window_unit(self, M, x0, x1, z0, z1, y):
        M.poly("Glass", [(x0, y + 0.9, z0), (x1, y + 0.9, z0), (x1, y + 0.9, z1), (x0, y + 0.9, z1)], (0, -1, 0))
        for i in range(1, 5):
            x = x0 + (x1 - x0) * i / 5
            M.bx("Trim", x - 0.1, x + 0.1, y + 0.3, y + 0.6, z0, z1)
        M.bx("Trim", x0, x1, y + 0.3, y + 0.6, (z0 + z1) / 2 - 0.1, (z0 + z1) / 2 + 0.1)

    def door_unit(self, M, x0, x1, z0, z1, y):
        M.planks("Trim", x0, x1, z0, z1, y + 0.8, d=0.4, pw=1.1)
        for z in (1.8, 4.8, 7.8):
            M.bx("Trim", x0, x1, y + 0.4, y + 0.6, z - 0.3, z + 0.3)
        xm = (x0 + x1) / 2
        M.bx("Glow", xm - 0.9, xm + 0.9, y + 0.35, y + 0.55, 5.6, 6.0)
        M.bx("Stone", x0 - 1.4, x1 + 1.4, y - 2.0, y + 0.8, 0.0, 0.4)
        M.bx("Stone", x0 - 0.7, x1 + 0.7, y - 1.2, y + 0.8, 0.4, 0.8)
        for xl in (x0 - 1.6, x1 + 1.6):
            M.bx("Trim", xl - 0.1, xl + 0.1, y - 1.2, y - 0.5, 9.2, 9.4)
            M.bx("Glow", xl - 0.4, xl + 0.4, y - 1.7, y - 0.9, 8.0, 9.2)

    def eave(self, M, x0, x1, y, z, side):
        yy = y + (0.2 if side > 0 else 0)
        M.bx("Trim", x0, x1, yy - 0.2, yy + 0.2, z - 0.5, z + 0.3)

    def ridge(self, M, x0, x1, y, H):
        M.prism_x("Roof", x0, x1, [(y - 1.0, H - 0.5), (y + 1.0, H - 0.5), (y + 0.4, H + 0.6), (y - 0.4, H + 0.6)])
        M.prism_x("Trim", x0, x1, [(y - 0.3, H + 0.55), (y + 0.3, H + 0.55), (y + 0.3, H + 0.8), (y - 0.3, H + 0.8)])

    def gable(self, M, span, y, H):
        yf = y + 0.4
        z0 = STOREY
        M.poly("Wall", [(0, yf, z0), (span, yf, z0), (span / 2, yf, z0 + H)], (0, -1, 0))
        n = int(span / 1.8)
        for i in range(n):
            cx = (i + 0.5) * span / n
            hh = H * (1 - abs(cx - span / 2) / (span / 2)) - 0.4
            if hh > 0.8:
                M.tube("Wall", (cx, yf - 0.1, z0), (cx, yf - 0.1, z0 + hh), 0.8, sides=6, caps=(False, True))
        for xa in (0, span):
            M.beam("Trim", (xa, y - 0.2, z0), (span / 2, y - 0.2, z0 + H), 0.7, 1.0)
        zw = z0 + H * 0.3
        M.bx("Glow", span / 2 - 0.5, span / 2 + 0.5, y + 0.2, y + 0.5, zw - 1.0, zw + 1.0)
        M.bx("Trim", span / 2 - 0.9, span / 2 + 0.9, y - 0.4, y + 0.6, zw + 1.0, zw + 1.4)

    def sign_board(self, M):
        M.bx("Trim", 0.0, 0.5, 0.8, 3.4, 1.4, 4.2)
        M.bx("Glow", 0.45, 0.6, 1.8, 2.4, 1.6, 3.0)
        M.bx("Roof", 0.45, 0.6, 1.2, 3.0, 3.0, 3.9)

    def fence_geo(self, M):
        for x in (0.4, 4.0, 7.6):
            M.tube("Wall", (x, 0.5, 0), (x, 0.5, 4.2), 0.8, 0.7, sides=6)
            if M.hi:
                M.mound("Glow", (x, 0.5, 4.2), 0.35, 0.35, 0.3, sides=5)
        for z in (1.2, 2.8):
            M.bx("Trim", 0.4, 7.6, 0.35, 0.65, z, z + 0.3)
        nb = 8 if M.hi else 4
        for i in range(1, nb):
            x = 0.4 + i * 7.2 / nb
            M.bx("Trim", x - 0.1, x + 0.1, 0.35, 0.65, 0.2, 3.9)

    def chimney_geo(self, M):
        M.bx("Stone", 0, 4.6, 0, 4.6, 0, 1.2)
        M.bx("Stone", 0.4, 4.2, 0.4, 4.2, 1.2, 12.0)
        M.blocks("Stone", 0.4, 4.2, 1.2, 12.0, 0.4, 0.28, bw=(1.0, 1.6), bh=(0.8, 1.0))
        for z in (3.0, 7.0, 11.0):
            M.bx("Trim", 0.2, 4.4, 0.2, 4.4, z, z + 0.5)
        M.bx("Trim", -0.1, 4.7, -0.1, 4.7, 12.0, 12.8)
        M.bx("Stone", 0.5, 4.1, 0.5, 4.1, 12.8, 14.0)
        M.bx("Glow", 1.0, 3.6, 1.0, 3.6, 13.9, 14.3)

    def extra_modules(self):
        return [("rempart_basalte", lambda M: basalt_wall(M, self), "module", (1, 1, 1), "rempart de colonnes de basalte 8 x 4 x 16, creneaux, fissures Glow"),
                ("bassin_trempe", lambda M: quench(M, self), "module", (1, 1, 1), "bac de trempe rempli de braise (Glow), enclume et cercles de fer")]

    def buildings(self):
        return {
            "maison": dict(W=3, D=2, F=1, pat="wpw", roof="hip", chimneys=[(0.5, 0.5)], door=1, notes="maison de basalte a toit de cuivre en croupe, haute cheminee a braise"),
            "grande_maison": dict(W=4, D=2, F=2, pat="wpw", roof="hip", chimneys=[(0.3, 0.5), (0.7, 0.5)], door=2, attach=[("balcon", 16, -4.0, 12, 0)],
                                  notes="maison de maitre de forge 32 x 16 : deux niveaux, croupes, balcon de fer, deux cheminees"),
            "forge": dict(W=4, D=2, F=1, pat="pwp", roof="hip", chimneys=[(0.25, 0.5)], door=2, extras=forge_extras,
                          notes="forge 32 x 16 : fournaise Glow visible, auvent d'enclume, grande cheminee fumante"),
            "haut_fourneau": dict(special="fourneau", notes="haut-fourneau : tour conique a cerclages de fer, rampe de chargement, tuyeres Glow, cheminee fumante"),
        }

    def special(self, M, plan):
        furnace(M, self)


def forge_extras(M, S, plan):
    for x in (6.0, 26.0):
        M.bx("Trim", x - 0.35, x + 0.35, -7.0, -6.3, 0, 8.0)
    M.beam("Trim", (6.0, -6.7, 8.0), (26.0, -6.7, 8.0), 0.6, 0.6, ref=(0, 0, 1))
    pts = [(5.0, -7.6, 7.6), (27.0, -7.6, 7.6), (27.0, 0.0, 10.0), (5.0, 0.0, 10.0)]
    M.tiles("Roof", pts, (0, -1, 1), S.roof_spec)
    M.bx("Stone", 12.0, 20.0, -6.0, -2.5, 0, 3.2)
    M.bx("Glow", 13.2, 18.8, -6.05, -5.9, 0.9, 2.2)
    M.bx("Trim", 12.8, 19.2, -6.2, -5.8, 2.2, 2.6)
    M.bx("Trim", 12.0, 20.0, -6.1, -2.5, 3.2, 3.5)
    M.bx("Trim", 23.0, 25.4, -6.0, -4.0, 0, 2.6)
    M.bx("Trim", 22.6, 25.8, -6.2, -3.8, 2.6, 3.4)
    M.bx("Trim", 24.0, 24.8, -4.4, -3.4, 3.4, 3.8)
    M.bx("Glow", 14.0, 18.0, -5.8, -3.4, 3.5, 3.7)


def basalt_wall(M, S):
    M.bx("Wall", 0, 8, 1.0, 4.0, 0, 14)
    for x in range(5):
        cx = 0.8 + x * 1.6
        M.tube("Wall", (cx, 0.7, 0), (cx, 0.7, 14.0 - M.rng.uniform(0, 0.4)), 0.95, sides=6, caps=(False, True))
    for z in (4.5, 10.0):
        M.bx("Trim", -0.1, 8.1, -0.5, 4.1, z, z + 0.5)
    M.bx("Trim", -0.2, 8.2, -0.6, 4.2, 13.6, 14.3)
    for i in range(4):
        M.tube("Wall", (1.0 + i * 2.0, 0.8, 14.3), (1.0 + i * 2.0, 0.8, 16.6), 0.9, 0.75, sides=6)
    for i in range(3):
        M.crack("Glow", 1.4 + i * 2.6, 13.0, -0.7, M.rng.uniform(4.0, 7.0), 0.13)
    M.bx("Glow", 3.7, 4.3, -0.7, -0.55, 8.0, 10.5)


def quench(M, S):
    M.bx("Stone", 0, 8, 0, 6, 0, 2.6, skip=("+z",))
    M.poly("Glow", [(0.8, 0.8, 2.3), (7.2, 0.8, 2.3), (7.2, 5.2, 2.3), (0.8, 5.2, 2.3)], (0, 0, 1))
    for (a, b, c, d) in ((0, 8, 0, 0.8), (0, 8, 5.2, 6), (0, 0.8, 0.8, 5.2), (7.2, 8, 0.8, 5.2)):
        M.bx("Stone", a, b, c, d, 2.6, 3.0)
    for z in (0.6, 1.6):
        M.bx("Trim", -0.1, 8.1, -0.1, 6.1, z, z + 0.3)
    M.bx("Trim", 2.0, 4.4, 7.0, 9.0, 0, 2.8)
    M.bx("Trim", 1.6, 4.8, 6.8, 9.2, 2.8, 3.6)
    M.bx("Trim", 2.8, 3.6, 7.4, 8.0, 3.6, 4.0)
    M.bx("Trim", 6.0, 7.0, 7.5, 8.5, 0, 3.4)
    M.beam("Trim", (6.5, 8.0, 3.4), (6.5, 4.0, 3.9), 0.3, 0.3, ref=(1, 0, 0))


def furnace(M, S):
    cx = cy = 12.0
    drum(M, "Stone", cx, cy, 11.0, 0, 6.0, 8, bk="Stone", prot=0.3)
    rings = [(6.0, 9.2), (14.0, 8.0), (22.0, 6.8), (30.0, 5.6), (38.0, 4.8)]
    for (z0, r0), (z1, r1) in zip(rings, rings[1:]):
        M.tube("Wall", (cx, cy, z0), (cx, cy, z1), r0, r1, sides=8, caps=(False, False))
        M.tube("Trim", (cx, cy, z1 - 0.9), (cx, cy, z1 + 0.5), r1 + 0.35, r1 + 0.3, sides=8, caps=(False, True))
    M.tube("Trim", (cx, cy, 6.0), (cx, cy, 7.4), 9.6, 9.5, sides=8, caps=(False, True))
    M.tube("Wall", (cx, cy, 38.0), (cx, cy, 40.0), 4.8, 4.8, sides=8, caps=(False, False))
    M.tube("Trim", (cx, cy, 40.0), (cx, cy, 41.0), 7.4, 7.4, sides=8)
    for i in range(8):
        a, a1 = i / 8 * TAU, (i + 1) / 8 * TAU
        px, py = cx + math.cos(a) * 7.2, cy + math.sin(a) * 7.2
        M.bx("Trim", px - 0.2, px + 0.2, py - 0.2, py + 0.2, 41.0, 44.2)
        M.beam("Trim", (px, py, 44.0), (cx + math.cos(a1) * 7.2, cy + math.sin(a1) * 7.2, 44.0), 0.3, 0.3, ref=(0, 0, 1))
    M.tube("Glow", (cx, cy, 40.8), (cx, cy, 41.3), 3.4, 3.4, sides=8)
    M.tube("Stone", (cx, cy, 41.0), (cx, cy, 52.0), 2.6, 2.0, sides=8, caps=(False, False))
    M.tube("Trim", (cx, cy, 51.0), (cx, cy, 52.8), 2.7, 2.7, sides=8, caps=(False, True))
    M.tube("Glow", (cx, cy, 52.7), (cx, cy, 53.1), 1.6, 1.6, sides=8)
    M.anchors["fumee"] = [cx, cy, 53.2]
    for i in (1, 3, 5, 7):
        a = (i + 0.5) / 8 * TAU
        px, py = cx + math.cos(a) * 9.9, cy + math.sin(a) * 9.9
        M.bx("Trim", px - 0.7, px + 0.7, py - 0.7, py + 0.7, 8.0, 9.2)
        qx, qy = cx + math.cos(a) * 10.7, cy + math.sin(a) * 10.7
        M.bx("Glow", qx - 0.3, qx + 0.3, qy - 0.3, qy + 0.3, 8.4, 8.8)
    ap, am = face_at(M, cx, cy, 11.0, 8, 5)
    with M.at(cx + (ap + 0.2) * math.cos(am), cy + (ap + 0.2) * math.sin(am), 0.0, rz=am + math.pi / 2):
        M.bx("Trim", -3.2, 3.2, -1.2, 0.5, 0.0, 6.2)
        M.bx("Glow", -2.2, 2.2, -1.25, -1.15, 0.5, 4.8)
        M.bx("Stone", -3.6, 3.6, -3.0, 0.5, 0.0, 0.6)
        M.bx("Glow", -1.0, 1.0, -4.6, -1.2, 0.0, 0.25)
    M.beam("Trim", (cx + 12.0, cy - 15.0, 0.5), (cx + 6.0, cy - 4.0, 40.6), 3.6, 0.8, ref=(0, 0, 1))
    M.beam("Wall", (cx + 12.0, cy - 15.0, 0.2), (cx + 6.0, cy - 4.0, 40.2), 3.8, 0.8, ref=(0, 0, 1))
    for t in (0.2, 0.5, 0.8):
        p = Vector((cx + 12.0, cy - 15.0, 0.0)).lerp(Vector((cx + 6.0, cy - 4.0, 40.0)), t)
        M.bx("Trim", p.x - 0.4, p.x + 0.4, p.y - 0.4, p.y + 0.4, 0, p.z)
    for i in range(6):
        a = i / 6 * TAU + 0.5
        M.mound("Wall", (cx + math.cos(a) * 12.8, cy + math.sin(a) * 12.8, 0), 2.6, 2.2, 1.8, sides=6)
        if i % 2 == 0:
            M.mound("Glow", (cx + math.cos(a) * 12.8, cy + math.sin(a) * 12.8, 0.9), 0.9, 0.8, 1.0, sides=5)

# ----------------------------------------------------------------------------------------------
# Catalogue, assemblage des batiments
# ----------------------------------------------------------------------------------------------


def catalog(S):
    """nom court -> (fonction(M), type, emprise grille (x, y, niveaux), notes)."""
    c = {}

    def add(n, fn, typ, grid, notes):
        c[n] = (fn, typ, grid, notes)
    for suf, g in (("", True), ("_etage", False)):
        add("mur_droit" + suf, lambda M, g=g: S.wall(M, 8, "plain", g), "module", (1, 1, 1), "mur plein de 8 x 12" + (" (etage)" if not g else " (rez-de-chaussee)"))
        add("mur_fenetre" + suf, lambda M, g=g: S.wall(M, 8, "window", g), "module", (1, 1, 1), "mur avec fenetre")
        add("mur_angle" + suf, lambda M, g=g: S.corner(M, g), "module", (1, 1, 1), "angle en L : jambes le long de +X et +Y, coin exterieur a l'origine")
    add("mur_porte", lambda M: S.wall(M, 8, "door", True), "module", (1, 1, 1), "mur avec porte")
    add("pignon_16", lambda M: S.pignon(M, 16, False), "module", (2, 1, 2), "mur pignon d'etage, portee 16 ; le toit s'appuie a z = 12")
    add("pignon_24", lambda M: S.pignon(M, 24, False), "module", (3, 1, 2), "mur pignon d'etage, portee 24")
    add("toit_droit_16", lambda M: S.roof_droit(M, 16), "module", (1, 2, 1), "toit a deux pans, faite le long de X, portee 16, 8 de long ; origine sur le haut du mur")
    add("toit_droit_24", lambda M: S.roof_droit(M, 24), "module", (1, 3, 1), "toit a deux pans, portee 24")
    add("toit_croupe_16", lambda M: S.roof_croupe(M, 16), "module", (1, 2, 1), "extremite en croupe (cote -X), portee 16")
    add("toit_angle_16", lambda M: S.roof_angle(M, 16), "module", (2, 2, 1), "coude de toit en L : faitage vers +X et +Y, croupes sur -X et -Y, noue au coin interieur")
    add("lucarne", lambda M: common_dormer(M, S, True), "module", (1, 1, 1), "lucarne posee sur un pan de toit (avec morceau de pan) ; origine sur le plan du pan")
    add("porte", lambda M: S.door_standalone(M), "module", (1, 1, 1), "porte seule avec encadrement et perron, a poser dans un trou de mur")
    add("fenetre", lambda M: S.window_standalone(M), "module", (1, 1, 1), "fenetre seule avec encadrement et volets")
    add("escalier", lambda M: common_stairs(M, S), "module", (2, 1, 1), "escalier exterieur, monte de 12 le long de +X ; mur d'attache a y = 4")
    add("balcon", lambda M: common_balcon(M, S), "module", (1, 1, 1), "balcon 8 x 4 ; mur d'attache a y = 4 ; plancher a z = 0")
    add("cheminee", lambda M: common_chimney(M, S), "module", (1, 1, 1), "cheminee 4 x 4 a poser au faite (base enterree dans le toit)")
    add("enseigne", lambda M: common_sign(M, S), "module", (1, 1, 1), "enseigne en potence ; mur d'attache a y = 4")
    add("cloture", lambda M: common_fence(M, S), "module", (1, 1, 1), "cloture de 8")
    for n, fn, typ, grid, notes in S.extra_modules():
        add(n, fn, typ, grid, notes)
    for n, plan in S.buildings().items():
        add(n, (lambda M, plan=plan: assemble(M, S, plan)), "batiment", (plan.get("W", 4), plan.get("D", 2), plan.get("F", 1)), plan.get("notes", ""))
    return c


def assemble(M, S, plan):
    if plan.get("special"):
        return S.special(M, plan)
    W, D, F = plan["W"], plan["D"], plan["F"]
    hip = plan.get("roof") == "hip"
    span = D * CELL
    rng = random.Random(M.name + "-plan")
    dc = plan.get("door", 1)
    cat = catalog_cache(S)
    pat = plan.get("pat", "wp")
    for f in range(F):
        z = STOREY * f
        ground = f == 0
        top = f == F - 1
        gable_ends = (not hip) and top
        for i in range(W):
            if (i in (0, W - 1)) and not gable_ends:
                continue
            for side in ("S", "N"):
                if ground and side == "S" and i == dc:
                    kind = "door"
                else:
                    kind = "window" if pat[(i + f + (side == "N")) % len(pat)] == "w" else "plain"
                    if kind == "plain" and plan.get("all_windows"):
                        kind = "window"
                if side == "S":
                    with M.at(CELL * i, 0, z):
                        S.wall(M, CELL, kind, ground)
                else:
                    with M.at(CELL * (i + 1), CELL * D, z, rz=math.pi):
                        S.wall(M, CELL, kind, ground)
        if not gable_ends:
            for (x, y, r) in ((0, 0, 0), (CELL * W, 0, 90), (CELL * W, CELL * D, 180), (0, CELL * D, 270)):
                with M.at(x, y, z, rz=RAD(r)):
                    S.corner(M, ground)
            for j in range(1, D - 1):
                for (x, y, r, jj) in ((CELL * W, CELL * j, 90, j), (0, CELL * (j + 1), -90, j)):
                    kind = "window" if rng.random() < 0.6 else "plain"
                    with M.at(x, y, z, rz=RAD(r)):
                        S.wall(M, CELL, kind, ground)
        else:
            with M.at(CELL * W, 0, z, rz=math.pi / 2):
                S.pignon(M, span, ground)
            with M.at(0, span, z, rz=-math.pi / 2):
                S.pignon(M, span, ground)
    zr = STOREY * F
    s = S.pitch(span)
    H = s * span / 2
    if hip:
        assert span == 16
        for i in range(1, W - 1):
            with M.at(CELL * i, 0, zr):
                S.roof_droit(M, span)
        with M.at(0, 0, zr):
            S.roof_croupe(M, span)
        with M.at(CELL * W, span, zr, rz=math.pi):
            S.roof_croupe(M, span)
    else:
        for i in range(W):
            with M.at(CELL * i, 0, zr):
                S.roof_droit(M, span, 8, 1.4 if i == 0 else 0, 1.4 if i == W - 1 else 0)
    for i in plan.get("dormers", ()):
        y0 = 2.6
        with M.at(CELL * i, y0, zr + s * y0):
            common_dormer(M, S, False)
    for (fx, fy) in plan.get("chimneys", ()):
        with M.at(fx * CELL * W - 2, fy * span - 2, zr + H - 7.0):
            S.chimney_geo(M)
        M.anchors.setdefault("fumee", [fx * CELL * W, fy * span, zr + H + 4.5])
    for (mod, x, y, z, r) in plan.get("attach", ()):
        with M.at(x, y, z, rz=RAD(r)):
            cat[mod][0](M)
    if plan.get("extras"):
        plan["extras"](M, S, plan)


_CAT = {}


def catalog_cache(S):
    if S.slug not in _CAT:
        _CAT[S.slug] = catalog(S)
    return _CAT[S.slug]


# ----------------------------------------------------------------------------------------------
# Construction, LOD, manifeste, planche
# ----------------------------------------------------------------------------------------------

STYLES = [Sylvestres(), Brisants(), Couronne(), Braise()]


def build_parts(S, name, fn, hi, q):
    M = Model(S, name, hi, q)
    fn(M)
    return M


def build_model(S, name, fn, fast):
    q = 0.6 if fast else 1.0
    for _ in range(6):
        M = build_parts(S, name, fn, True, q)
        tris = {k: p.tris() for k, p in M.parts.items() if not p.empty()}
        if max(tris.values()) <= PART_LIMIT and sum(tris.values()) <= MODEL_LIMIT:
            return M, tris, q
        for p in M.parts.values():
            p.bm.free()
        q *= 0.75
        print(f"   budget depasse ({sum(tris.values())}), q={q:.2f}")
    raise RuntimeError(f"{name}: budget impossible")


def snapshot(parts):
    return {k: (p.rgb, [[tuple(v.co) for v in f.verts] for f in p.bm.faces]) for k, p in parts.items() if not p.empty()}


def bbox_of(snap):
    pts = [c for _, faces in snap.values() for f in faces for c in f]
    xs, ys, zs = zip(*pts)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def decimate_root(root, ratio):
    tris = {}
    bpy.context.view_layer.update()
    for ob in list(root.children):
        if ratio < 0.97:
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
        ob.data.calc_loop_triangles()
        tris[ob.name] = len(ob.data.loop_triangles)
    return tris


def export_all(S, name, fn, M, tris, q, fast):
    snap = snapshot(M.parts)
    reset()
    root = instantiate(M.parts, name)
    export_glb(os.path.join(OUT, name + ".glb"))
    total = sum(tris.values())
    L = build_parts(S, name, fn, False, q * 0.45)
    ltri = sum(p.tris() for p in L.parts.values() if not p.empty())
    reset()
    root = instantiate(L.parts, name)
    bpy.context.view_layer.update()
    target = 0.30 * total
    ratio = target / ltri if ltri > 0.36 * total else 1.0
    lod = decimate_root(root, ratio)
    export_glb(os.path.join(OUT, name + "_LOD1.glb"))
    return snap, lod, M.anchors


def label(text, loc, size):
    cu = bpy.data.curves.new("t_" + text, "FONT")
    cu.body = text
    cu.size = size
    cu.align_x = "CENTER"
    ob = bpy.data.objects.new("t_" + text, cu)
    ob.location = loc
    ob.rotation_euler = (math.radians(90), 0, 0)
    mat = bpy.data.materials.new("txt")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.01, 0.01, 0.01, 1)
    cu.materials.append(mat)
    bpy.context.scene.collection.objects.link(ob)


def render_sheet(items, path, cols, fast, yaw=-32):
    from common import srgb_to_linear
    reset()
    scene = bpy.context.scene
    cellx, celly, target = 12.0, 12.0, 10.2
    rows = math.ceil(len(items) / cols)
    th = RAD(yaw)
    for i, (name, snap, box) in enumerate(items):
        r, c = divmod(i, cols)
        x0 = (c - (cols - 1) / 2) * cellx
        y0 = ((rows - 1) / 2 - r) * celly
        cx, cy = (box[0] + box[1]) / 2, (box[2] + box[3]) / 2
        dx, dy, dz = box[1] - box[0], box[3] - box[2], box[5] - box[4]
        s = target / max(math.hypot(dx, dy), dz * 1.15, 1e-6)
        parts = {}
        for k, (rgb, faces) in snap.items():
            pt = Part(k, rgb)
            for f in faces:
                pts = []
                for x, y, z in f:
                    px, py = x - cx, y - cy
                    pts.append(Vector(((px * math.cos(th) - py * math.sin(th)) * s, (px * math.sin(th) + py * math.cos(th)) * s, z * s)))
                pt.poly(pts)
            parts[k] = pt
        instantiate(parts, name, (x0, y0, 0))
        label(name.replace("_", " "), (x0, y0 - 5.6, 0.1), 0.62)
    res = (1600, 900)
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 6 if fast else 24
    try:
        scene.cycles.use_denoising = True
    except Exception:  # noqa: BLE001
        pass
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.45, 0.62, 0.9, 1)
    bg.inputs["Strength"].default_value = 1.0
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.4
    sun.rotation_euler = (math.radians(46), 0, math.radians(28))
    scene.collection.objects.link(sun)
    gm = bpy.data.meshes.new("sol")
    g = 500
    gm.from_pydata([(-g, -g, 0), (g, -g, 0), (g, g, 0), (-g, g, 0)], [], [(0, 1, 2, 3)])
    mt = bpy.data.materials.new("sol")
    mt.use_nodes = True
    mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (150, 150, 128)], 1)
    gm.materials.append(mt)
    scene.collection.objects.link(bpy.data.objects.new("sol", gm))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    el = math.radians(32)
    width = cols * cellx
    vert = (rows * celly * math.sin(el) + target * math.cos(el)) * 1.05
    cam.data.ortho_scale = max(width * 1.02, vert * res[0] / res[1])
    tp = Vector((0, 0, target * 0.2))
    cam.location = tp + Vector((0, -math.cos(el), math.sin(el))) * 300
    cam.rotation_euler = (tp - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 1500
    scene.collection.objects.link(cam)
    scene.camera = cam
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def cli():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def val(n, d=None):
        return a[a.index(n) + 1] if n in a and a.index(n) + 1 < len(a) else d
    sp = lambda s: {x for x in (s or "").split(",") if x} or None  # noqa: E731
    return dict(only=sp(val("--only")), style=sp(val("--style")), no_render="--no-render" in a, fast="--fast" in a,
                prev=val("--prev-out", PREVIEW), mods=val("--modules-sheet"), cols=int(val("--cols", 4)))


def write_manifest(entries, partial):
    path = os.path.join(OUT, "manifeste.json")
    old = {}
    if partial and os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = {e["nom"]: e for e in json.load(f).get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    order = []
    for S in STYLES:
        order += [f"{S.slug}_{n}" for n in catalog_cache(S)]
    modeles = [old[n] for n in order if n in old]
    data = {
        "version": 1, "domaine": "archi_a",
        "unite": "1 unite = 1 stud, origine au coin bas (x=0,y=0,z=0), Z haut dans Blender (GLB : Y haut)",
        "grille": {"horizontale": 8, "verticale": 4, "etage": 12, "epaisseur_mur": 2,
                   "note": "emprise_grille = [cellules X, cellules Y, niveaux] ; murs le long de +X, face exterieure sur y=0 (facade vers -Y)"},
        "assemblage": {"rotations": "multiples de 90 degres autour de Z ; sud: at(8i,0) rz=0, est: at(8W,8j) rz=90, nord: at(8(i+1),8D) rz=180, ouest: at(0,8(j+1)) rz=-90",
                       "angles": "SO rz=0 en (0,0) ; SE rz=90 en (8W,0) ; NE rz=180 en (8W,8D) ; NO rz=270 en (0,8D)",
                       "toits": "origine du toit au sommet du mur (z = 12 x etages), debord d'avant-toit au dela de l'emprise",
                       "pieces_modules_attaches": "escalier, balcon, enseigne : mur d'attache a y = profondeur du module"},
        "pieces": {"Wall": "murs, remplissages", "Roof": "couverture", "Wood": "bois", "Stone": "pierre",
                   "Trim": "ferrures, bordures", "Glass": "vitrage", "Glow": "pieces lumineuses (Neon)", "Accent": "mousse, neige, details"},
        "styles": [{"slug": S.slug, "nom": S.nom, "region": S.region, "pieces": list(S.palette), "alias_pieces": S.alias,
                    "signature": S.tag} for S in STYLES],
        "modeles": modeles,
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


def main():
    t0 = time.time()
    opt = cli()
    os.makedirs(OUT, exist_ok=True)
    entries, sheet_b, sheet_m = [], [], []
    for S in STYLES:
        if opt["style"] and S.slug not in opt["style"]:
            continue
        for short, (fn, typ, grid, notes) in catalog_cache(S).items():
            name = f"{S.slug}_{short}"
            if opt["only"] and name not in opt["only"] and short not in opt["only"]:
                continue
            t1 = time.time()
            M, tris, q = build_model(S, name, fn, opt["fast"])
            snap, lod, anchors = export_all(S, name, fn, M, tris, q, opt["fast"])
            box = bbox_of(snap)
            total = sum(tris.values())
            e = {"nom": name, "type": typ, "style": S.slug, "fichier": name + ".glb", "lod_fichier": name + "_LOD1.glb",
                 "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(lod.values()), **lod},
                 "taille": [round(box[1] - box[0], 1), round(box[3] - box[2], 1), round(box[5] - box[4], 1)],
                 "bbox_min": [round(box[0], 1), round(box[2], 1), round(box[4], 1)],
                 "emprise_grille": list(grid), "couleurs_defaut": {k: list(p.rgb) for k, p in M.parts.items() if k in tris},
                 "biomes": S.biomes, "notes": notes + (" [mode rapide]" if opt["fast"] else "")}
            if anchors:
                e["points_attache"] = anchors
            entries.append(e)
            (sheet_b if typ == "batiment" else sheet_m).append((name, snap, box))
            print(f"{name:34s} {total:6d} tris  LOD {sum(lod.values()):5d}  taille {e['taille']}  {time.time() - t1:4.1f}s", flush=True)
    write_manifest(entries, partial=bool(opt["only"] or opt["style"]))
    mx = max(e["triangles"]["total"] for e in entries)
    print(f"== {len(entries)} modeles, max {mx} triangles, {time.time() - t0:.0f}s")
    if not opt["no_render"]:
        if sheet_b:
            render_sheet(sheet_b, opt["prev"], opt["cols"], opt["fast"])
            print("apercu", opt["prev"], f"{time.time() - t0:.0f}s")
        if opt["mods"] and sheet_m:
            render_sheet(sheet_m, opt["mods"], 6, opt["fast"], yaw=-32)
            print("planche modules", opt["mods"])


if __name__ == "__main__":
    main()
