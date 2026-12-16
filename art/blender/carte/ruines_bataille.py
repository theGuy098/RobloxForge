"""Decor du champ de bataille ancien et des ruines d'Orrevane (Blender 5.3, bpy), ~45 modeles.

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/ruines_bataille.py -- --fast
    bash tools/blender_run.sh art/blender/carte/ruines_bataille.py -- --only epee_geante_droite,crane_titan --no-render
    bash tools/blender_run.sh art/blender/carte/ruines_bataille.py

Options : --only a,b  --no-render  --fast (detail reduit, rendu rapide)  --prev-out <png>  --cols N

Sortie : art/export/carte/ruines_bataille/<nom>.glb + <nom>_LOD1.glb + manifeste.json,
         art/preview/carte/ruines_bataille.png.
Pieces (une piece = un materiau uniforme, sans texture) : Stone, Rock, Wood, Trim (metal), Accent (rouille,
mousse, etoffe), Glow (runes faibles), Wall. Teinte finale par biome en jeu.
1 unite = 1 stud, Z haut, base du modele a z = 0.

Techniques : sweep (lofting d'anneaux le long d'un chemin) pour lames, os, colonnes, poutres ; blocs arrondis a
facettes et ebrechures ; plaques d'epaisseur variable pour les fers de hache ; etoffe dechiree epaissie ;
runes en traits ; maconnerie par anneaux a joints decales. Graine par modele : random.Random("<nom>-<n>").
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
from common import reset, srgb_to_linear  # noqa: E402
from trees import Part, export_glb, instantiate  # noqa: E402

ART = os.path.dirname(BLENDER_DIR)
OUT = os.path.join(ART, "export", "carte", "ruines_bataille")
PREVIEW = os.path.join(ART, "preview", "carte", "ruines_bataille.png")
TAU = math.tau
PART_TRI_LIMIT = 10000

BASE = dict(Stone=(160, 154, 142), Rock=(112, 108, 100), Wood=(112, 82, 54), Trim=(124, 129, 136),
            Accent=(150, 88, 52), Glow=(104, 214, 196), Wall=(142, 136, 124))
BONE = (214, 205, 182)
MOSS = (84, 122, 54)

# ----------------------------------------------------------------------------------------------
# Numerique
# ----------------------------------------------------------------------------------------------


def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def fbm3(p, seed, octaves=2):
    o = Vector((seed * 17.3 + 0.37, seed * 5.1 + 0.11, seed * 9.7 + 0.53))
    s = tot = 0.0
    a = f = 1.0
    for _ in range(octaves):
        s += a * noise.noise(p * f + o)
        tot += a
        a *= 0.5
        f *= 2.1
    return s / tot


def h01(*k):
    h = 2166136261
    for x in k:
        h = ((h ^ (int(x) & 0xFFFFFFFF)) * 16777619) & 0xFFFFFFFF
    return h / 4294967295.0


def T(loc=(0, 0, 0), yaw=0.0, tilt=0.0, roll=0.0):
    """Matrice : translation @ Rz(yaw) @ Rx(tilt) @ Ry(roll) (angles en degres)."""
    return (Matrix.Translation(loc) @ Matrix.Rotation(math.radians(yaw), 4, "Z")
            @ Matrix.Rotation(math.radians(tilt), 4, "X") @ Matrix.Rotation(math.radians(roll), 4, "Y"))


def V(*a):
    return Vector(a)


# ----------------------------------------------------------------------------------------------
# Modele : pieces, contexte de transformation, budget
# ----------------------------------------------------------------------------------------------


class Mdl:
    def __init__(self, name, pal, q):
        self.name, self.pal, self.q = name, pal, q
        self.parts = {}

    def bm(self, key):
        if key not in self.parts:
            self.parts[key] = Part(key, self.pal[key])
        return self.parts[key].bm

    def n(self, x, lo=3):
        return max(lo, int(round(x * self.q)))

    @contextmanager
    def xf(self, m):
        marks = {k: len(p.bm.verts) for k, p in self.parts.items()}
        yield
        for k, p in self.parts.items():
            p.bm.verts.ensure_lookup_table()
            vs = p.bm.verts[marks.get(k, 0):]
            if vs:
                bmesh.ops.transform(p.bm, matrix=m, verts=vs)

    def finish(self, center=False):
        pts = [v.co for p in self.parts.values() for v in p.bm.verts]
        zmin = min(c.z for c in pts)
        dx = dy = 0.0
        if center:
            xs = [c.x for c in pts]
            ys = [c.y for c in pts]
            dx, dy = -(min(xs) + max(xs)) / 2, -(min(ys) + max(ys)) / 2
        for p in self.parts.values():
            for v in p.bm.verts:
                v.co += Vector((dx, dy, -zmin))


def merge(bm, tb):
    vm = {v: bm.verts.new(v.co) for v in tb.verts}
    for f in tb.faces:
        vs = [vm[v] for v in f.verts]
        try:
            bm.faces.new(vs)
        except ValueError:
            pass
    tb.free()


def face(bm, vs):
    out = []
    for v in vs:
        if not out or out[-1] is not v:
            out.append(v)
    if len(out) > 1 and out[0] is out[-1]:
        out.pop()
    if len(out) < 3 or len(set(out)) != len(out):
        return None
    try:
        return bm.faces.new(out)
    except ValueError:
        return None


def quad(bm, pts, two=False):
    vs = [bm.verts.new(p) for p in pts]
    face(bm, vs)
    if two:
        face(bm, [bm.verts.new(p) for p in reversed(pts)])


# ----------------------------------------------------------------------------------------------
# Sweep (lofting) et sections
# ----------------------------------------------------------------------------------------------


def circ(r, n=8, ph=0.0):
    return [(r * math.cos(ph + k / n * TAU), r * math.sin(ph + k / n * TAU)) for k in range(n)]


def ell(rx, ry, n=10, ph=0.0, f=None):
    out = []
    for k in range(n):
        th = ph + k / n * TAU
        m = f(th) if f else 1.0
        out.append((rx * m * math.cos(th), ry * m * math.sin(th)))
    return out


def rrect(w, h, c):
    c = min(c, w * 0.9, h * 0.9)
    return [(w - c, -h), (w, -h + c), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c), (-w + c, -h)]


def sweep(bm, pts, sec, up=(0, 0, 1), cap0=True, cap1=True, apex1=0.0, apex0=0.0):
    """Anneaux le long de `pts`. sec(i, t) -> [(x, y[, dz])] CCW vu depuis +tangente. Retourne les anneaux."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    side = Vector(up).cross(tans[0])
    if side.length < 1e-4:
        side = tans[0].orthogonal()
    side.normalize()
    rings = []
    for i in range(n):
        t = tans[i]
        side = side - t * side.dot(t)
        if side.length < 1e-6:
            side = t.orthogonal()
        side.normalize()
        oth = t.cross(side)
        row = []
        for q in sec(i, i / max(n - 1, 1)):
            p = pts[i] + side * q[0] + oth * q[1]
            if len(q) > 2:
                p = p + t * q[2]
            row.append(bm.verts.new(p))
        rings.append(row)
    m = len(rings[0])
    for i in range(n - 1):
        a, b = rings[i], rings[i + 1]
        for k in range(m):
            j = (k + 1) % m
            face(bm, (a[k], a[j], b[j], b[k]))
    if apex0:
        ap = bm.verts.new(pts[0] - tans[0] * apex0)
        for k in range(m):
            face(bm, (rings[0][(k + 1) % m], rings[0][k], ap))
    elif cap0:
        face(bm, list(reversed(rings[0])))
    if apex1:
        ap = bm.verts.new(pts[-1] + tans[-1] * apex1)
        for k in range(m):
            face(bm, (rings[-1][k], rings[-1][(k + 1) % m], ap))
    elif cap1:
        face(bm, rings[-1])
    return rings


def line(a, b, n):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / (n - 1)) for i in range(n)]


def arc_path(c, r, a0, a1, n, plane="xz", rz=None):
    """Points d'un arc (degres) autour de c dans le plan xz ou yz ou xy."""
    c = Vector(c)
    out = []
    for i in range(n):
        a = math.radians(lerp(a0, a1, i / (n - 1)))
        x, y = r * math.cos(a), (rz if rz else r) * math.sin(a)
        out.append(c + (Vector((x, 0, y)) if plane == "xz" else Vector((0, x, y)) if plane == "yz" else Vector((x, y, 0))))
    return out


def cone(bm, a, b, r, n=5):
    a, b = Vector(a), Vector(b)
    t = (b - a).normalized()
    s = t.orthogonal().normalized()
    o = t.cross(s)
    ring = [bm.verts.new(a + (s * math.cos(k / n * TAU) + o * math.sin(k / n * TAU)) * r) for k in range(n)]
    ap = bm.verts.new(b)
    for k in range(n):
        face(bm, (ring[k], ring[(k + 1) % n], ap))
    face(bm, list(reversed(ring)))


def grid_faces(bm, G, nref, close_j=False):
    a, b = G[0][0].co, G[1][0].co
    c = G[0][1].co
    flip = (b - a).cross(c - a).dot(nref) < 0
    for i in range(len(G) - 1):
        for j in range(len(G[0]) - (0 if close_j else 1)):
            jj = (j + 1) % len(G[0])
            q = [G[i][j], G[i + 1][j], G[i + 1][jj], G[i][jj]]
            face(bm, q[::-1] if flip else q)


# ----------------------------------------------------------------------------------------------
# Blocs, boules, plaques, etoffe, runes
# ----------------------------------------------------------------------------------------------


def block(bm, rng, c, size, yaw=0.0, tilt=0.0, roll=0.0, sub=1, rough=0.03, rnd=6.0, chips=2, chipd=1.0, xf=None):
    """Bloc de pierre arrondi, bruite, a coins ebreches (plans de coupe)."""
    tb = bmesh.new()
    bmesh.ops.create_cube(tb, size=2.0)
    if sub > 0:
        bmesh.ops.subdivide_edges(tb, edges=tb.edges[:], cuts=sub, use_grid_fill=True)
    cuts = []
    for _ in range(chips):
        d = Vector((rng.choice((-1, 1)) * rng.uniform(0.6, 1.2), rng.choice((-1, 1)) * rng.uniform(0.6, 1.2),
                    rng.choice((-1, 1)) * rng.uniform(0.6, 1.2))).normalized()
        cuts.append((d, rng.uniform(0.82, 1.15) * chipd))
    seed = rng.random() * 90
    sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
    smin = min(sx, sy, sz)
    for v in tb.verts:
        p = v.co.copy()
        nm = (abs(p.x) ** rnd + abs(p.y) ** rnd + abs(p.z) ** rnd) ** (1.0 / rnd)
        if nm > 1:
            p /= nm
        for d, off in cuts:
            s = p.dot(d) - off
            if s > 0:
                p -= d * s
        v.co = Vector((p.x * sx, p.y * sy, p.z * sz))
    if rough:
        tb.normal_update()
        disp = [fbm3(v.co * (1.2 / max(smin, 0.5)), seed, 2) * rough * smin * 2 for v in tb.verts]
        for v, d in zip(tb.verts, disp):
            v.co += v.normal * d
    bmesh.ops.transform(tb, matrix=(xf if xf is not None else T(c, yaw, tilt, roll)), verts=tb.verts)
    merge(bm, tb)


def ico(bm, rng, c, r, sub=2, rough=0.12, freq=1.2, yaw=0.0, tilt=0.0, roll=0.0, fn=None):
    """Ellipsoide bruite ; fn(dir, k) -> multiplicateur de rayon supplementaire."""
    tb = bmesh.new()
    bmesh.ops.create_icosphere(tb, subdivisions=sub, radius=1.0)
    rx, ry, rz = r if isinstance(r, (tuple, list)) else (r, r, r)
    seed = rng.random() * 60
    for v in tb.verts:
        d = v.co.copy()
        k = 1 + rough * fbm3(d * freq, seed, 2)
        if fn:
            k *= fn(d)
        v.co = Vector((d.x * rx * k, d.y * ry * k, d.z * rz * k))
    bmesh.ops.transform(tb, matrix=T(c, yaw, tilt, roll), verts=tb.verts)
    merge(bm, tb)


def gem(bm, c, r, sy=1.0):
    """Octaedre allonge (gemme, rune-cristal)."""
    c = Vector(c)
    pts = [c + V(r, 0, 0), c + V(0, r * 0.6, 0), c + V(-r, 0, 0), c + V(0, -r * 0.6, 0)]
    top, bot = bm.verts.new(c + V(0, 0, r * 1.5 * sy)), bm.verts.new(c - V(0, 0, r * 1.5 * sy))
    ring = [bm.verts.new(p) for p in pts]
    for k in range(4):
        face(bm, (ring[k], ring[(k + 1) % 4], top))
        face(bm, (ring[(k + 1) % 4], ring[k], bot))


def plate(bm, P, Th, n, centre):
    """Plaque d'epaisseur variable. P[i][j] points moyens, Th[i][j] demi-epaisseur (0 = tranchant), n normale."""
    n = Vector(n).normalized()
    ni, nj = len(P), len(P[0])
    top = [[None] * nj for _ in range(ni)]
    bot = [[None] * nj for _ in range(ni)]
    for i in range(ni):
        for j in range(nj):
            p = Vector(P[i][j])
            top[i][j] = bm.verts.new(p + n * Th[i][j])
            bot[i][j] = top[i][j] if Th[i][j] < 1e-4 else bm.verts.new(p - n * Th[i][j])
    grid_faces(bm, top, n)
    grid_faces(bm, bot, -n)
    ctr = Vector(centre)

    def bridge(A, B):
        for k in range(len(A) - 1):
            vs = [A[k], A[k + 1], B[k + 1], B[k]]
            mid = sum((v.co for v in vs), Vector()) / 4
            out = mid - ctr
            q = [v for i2, v in enumerate(vs) if i2 == 0 or v is not vs[i2 - 1]]
            if len(q) < 3:
                continue
            nn = (vs[1].co - vs[0].co).cross(vs[3].co - vs[0].co)
            if nn.length < 1e-9:
                nn = (vs[2].co - vs[1].co).cross(vs[0].co - vs[1].co)
            if nn.dot(out - n * out.dot(n)) < 0:
                vs = vs[::-1]
            face(bm, vs)
    bridge([top[0][j] for j in range(nj)], [bot[0][j] for j in range(nj)])
    bridge([top[ni - 1][j] for j in range(nj)], [bot[ni - 1][j] for j in range(nj)])
    bridge([top[i][0] for i in range(ni)], [bot[i][0] for i in range(ni)])
    bridge([top[i][nj - 1] for i in range(ni)], [bot[i][nj - 1] for i in range(ni)])


def cloth(bm, rng, O, U, Vv, w, h, nu, nv, wave=1.0, tear=2.0, thick=0.18, holes=3, hang=0.0, seed=0):
    """Etoffe dechiree epaissie : grille (U x V), bord bas et cotes en dents, trous, ondulation, plis."""
    O, U, Vv = Vector(O), Vector(U).normalized(), Vector(Vv).normalized()
    N = U.cross(Vv).normalized()
    jag = [rng.uniform(0, tear) for _ in range(nu)]
    side = [rng.uniform(0, tear * 0.6) for _ in range(nv)]
    hole_c = [(rng.uniform(0.15, 0.85) * nu, rng.uniform(0.25, 0.9) * nv, rng.uniform(0.7, 1.6)) for _ in range(holes)]

    def alive(i, j):
        if j < jag[i] * (1.0 + 0.5 * math.sin(i * 0.9)) or j > nv - 1:
            return False
        if i < side[j] * 0.7 or (nu - 1 - i) < side[nv - 1 - j] * 0.7:
            return False
        return all((i + 0.5 - hx) ** 2 + (j + 0.5 - hy) ** 2 > hr * hr for hx, hy, hr in hole_c)

    def pos(i, j):
        u, v = i / nu, j / nv
        wob = fbm3(V(u * 3.1, v * 2.3, 0.0), seed, 2) * wave
        fold = math.sin(u * TAU * 2.5 + v * 1.7) * wave * 0.5
        sag = (1 - v) * hang * math.sin(u * math.pi)
        return O + U * (w * u) + Vv * (h * v) + N * (wob + fold + sag * 0.0)
    topv, botv, dedges = {}, {}, set()
    cells = [(i, j) for i in range(nu) for j in range(nv) if alive(i, j)]

    def corner(i, j):
        if (i, j) not in topv:
            p = pos(i, j)
            topv[(i, j)] = bm.verts.new(p + N * thick / 2)
            botv[(i, j)] = bm.verts.new(p - N * thick / 2)
        return topv[(i, j)], botv[(i, j)]
    for i, j in cells:
        cs = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
        face(bm, [corner(*c)[0] for c in cs])
        face(bm, [corner(*c)[1] for c in reversed(cs)])
        for a, b in zip(cs, cs[1:] + cs[:1]):
            dedges.add((a, b))
    for a, b in dedges:
        if (b, a) not in dedges:
            face(bm, [topv[b], topv[a], botv[a], botv[b]])


GLYPH_BR = [(0.25, 1), (0.5, 1), (0.75, 1), (1.0, 1), (0.25, -1), (0.5, -1), (0.75, -1), (1.0, -1)]


def rune_glyph(bm, rng, O, U, Vv, N, gw, gh, sw, off):
    """Une rune : hampe verticale + 2 ou 3 branches obliques, traits plats legerement en relief."""
    O, U, Vv, N = Vector(O), Vector(U), Vector(Vv), Vector(N)
    strokes = [((0.5, 0.0), (0.5, 1.0))]
    for v0, side in rng.sample(GLYPH_BR, rng.choice((2, 3))):
        strokes.append(((0.5, v0), (0.5 + 0.5 * side, max(0.0, min(1.0, v0 + rng.choice((-0.3, 0.0, 0.3)))))))
    for (u0, v0), (u1, v1) in strokes:
        a = O + U * (u0 * gw) + Vv * (v0 * gh) + N * off
        b = O + U * (u1 * gw) + Vv * (v1 * gh) + N * off
        d = (b - a)
        if d.length < 1e-6:
            continue
        pp = N.cross(d).normalized() * sw
        quad(bm, [a - pp, a + pp, b + pp, b - pp], two=True)


def runes(bm, rng, O, U, Vv, N, count, gw, gh, gap, sw, off=0.1, along="v"):
    O, U, Vv = Vector(O), Vector(U), Vector(Vv)
    for i in range(count):
        o = O + (Vv * (i * (gh + gap)) if along == "v" else U * (i * (gw + gap)))
        rune_glyph(bm, rng, o, U, Vv, N, gw, gh, sw, off)


def spikes_ring(bm, c, r, n, h, rr_, z=0.0, up=(0, 0, 1)):
    for k in range(n):
        a = k / n * TAU
        p = Vector(c) + V(math.cos(a) * r, math.sin(a) * r, z)
        cone(bm, p, p + Vector((math.cos(a) * 0.4, math.sin(a) * 0.4, 1)).normalized() * h, rr_, 4)


# ----------------------------------------------------------------------------------------------
# Poutres, planches, rondins, amas, tertres
# ----------------------------------------------------------------------------------------------


def beam(bm, rng, a, b, w, h, up=(0, 0, 1), brk_a=0.0, brk_b=0.0, c=0.25, twist=0.0, rough=0.06, nseg=None):
    """Poutre a section rectangulaire chanfreinee ; bouts brises en esquilles (brk > 0 = amplitude)."""
    a, b = Vector(a), Vector(b)
    ln = (b - a).length
    n = nseg or max(3, int(ln / max(w, h, 1.0) / 1.6) + 2)
    pts = [a.lerp(b, i / (n - 1)) for i in range(n)]
    seed = rng.random() * 50
    jit_a = [rng.uniform(0, 1) for _ in range(8)]
    jit_b = [rng.uniform(0, 1) for _ in range(8)]

    def sec(i, t):
        s = 1.0 + rough * fbm3(V(t * 9, 0, 0), seed, 2)
        pr = rrect(w * s, h * s, c * min(w, h))
        if twist:
            ca, sa = math.cos(twist * t), math.sin(twist * t)
            pr = [(x * ca - y * sa, x * sa + y * ca) for x, y in pr]
        out = []
        for k, (x, y) in enumerate(pr):
            dz = 0.0
            if brk_a and i == 0:
                dz = -brk_a * jit_a[k] * max(w, h) * 2.0
                x, y = x * 0.82, y * 0.82
            elif brk_a and i == 1:
                dz = -brk_a * jit_a[k] * max(w, h) * 0.5
            if brk_b and i == n - 1:
                dz = brk_b * jit_b[k] * max(w, h) * 2.0
                x, y = x * 0.82, y * 0.82
            elif brk_b and i == n - 2:
                dz = brk_b * jit_b[k] * max(w, h) * 0.5
            out.append((x, y, dz) if dz else (x, y))
        return out
    return sweep(bm, pts, sec, up=up)


def nail(bm, p, n, r=0.35, h=0.3):
    p, n = Vector(p), Vector(n).normalized()
    cone(bm, p, p + n * h, r, 4)


def mound(M, rng, key, R, H, cx=0.0, cy=0.0, stones=8, stone_key="Stone", sub=3, flat=0.0):
    """Tertre de terre bossele avec cailloux : coupe nette au sol (z >= 0)."""
    bm = M.bm(key)
    tb = bmesh.new()
    bmesh.ops.create_icosphere(tb, subdivisions=sub, radius=1.0)
    seed = rng.random() * 40
    ry = R * rng.uniform(0.85, 1.0)
    for v in tb.verts:
        d = v.co.copy()
        k = 1 + 0.28 * fbm3(d * 1.6, seed, 3)
        z = d.z * H * k
        v.co = Vector((d.x * R * k + cx, d.y * ry * k + cy, max(z, 0.0) if flat == 0 else max(z, 0.0) * 0.7))
    tb.verts.ensure_lookup_table()
    dead = [f for f in tb.faces if all(v.co.z < 1e-5 for v in f.verts)]
    bmesh.ops.delete(tb, geom=dead, context="FACES")
    merge(bm, tb)
    sb = M.bm(stone_key)
    for _ in range(M.n(stones, 2)):
        a = rng.uniform(0, TAU)
        r = R * rng.uniform(0.55, 1.12)
        s = H * rng.uniform(0.18, 0.55)
        block(sb, rng, V(cx + math.cos(a) * r, cy + math.sin(a) * r * ry / R, s * 0.12), (s * rng.uniform(1.0, 1.7), s * rng.uniform(0.9, 1.4), s * rng.uniform(0.6, 1.1)),
              yaw=rng.uniform(0, 360), tilt=rng.uniform(-14, 14), sub=1, rough=0.06, chips=3)


def rubble(M, rng, key, c, rad, n, smin, smax, zc=0.0, sub=1, flat=True):
    bm = M.bm(key)
    for _ in range(M.n(n, 1)):
        a = rng.uniform(0, TAU)
        r = rad * math.sqrt(rng.random())
        s = rng.uniform(smin, smax)
        block(bm, rng, V(c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, zc + s * 0.18), (s * rng.uniform(0.9, 1.5), s * rng.uniform(0.8, 1.3), s * rng.uniform(0.5, 0.9)),
              yaw=rng.uniform(0, 360), tilt=rng.uniform(-18, 18), roll=rng.uniform(-18, 18), sub=sub, rough=0.07, chips=3)


# ----------------------------------------------------------------------------------------------
# Registre des modeles
# ----------------------------------------------------------------------------------------------
MODELS = []


def model(name, biomes, notes, pal=None, cat="divers", center=False):
    def deco(fn):
        MODELS.append(dict(name=name, fn=fn, biomes=biomes, notes=notes, pal=dict(BASE, **(pal or {})), cat=cat, center=center))
        return fn
    return deco


BATAILLE = ["champ_bataille_ancien", "terres_corrompues", "plaine_cendres", "lande_bruyere", "plateau_foudroye"]
CONFINS = ["champ_bataille_ancien", "terres_corrompues", "plateau_foudroye", "foret_petrifiee", "desert_rocheux"]
RUINES = ["champ_bataille_ancien", "prairie_vallonnee", "lande_bruyere", "desert_rocheux", "steppe", "falaises_calcaires"]

# ----------------------------------------------------------------------------------------------
# Armes geantes
# ----------------------------------------------------------------------------------------------
ARMES_PAL = dict(Trim=(120, 127, 138), Accent=(146, 86, 50), Wood=(104, 76, 50), Rock=(112, 106, 96), Stone=(150, 144, 132))


def make_chips(rng, n, t0, t1, hl=(0.02, 0.05), depth=(0.08, 0.26)):
    """Ebrechures en dents de scie le long d'un tranchant : fn(cote, t) -> fraction de largeur perdue."""
    ch = [(rng.choice((-1, 1)), rng.uniform(t0, t1), rng.uniform(*hl) * (t1 - t0 + 0.2), rng.uniform(*depth)) for _ in range(n)]

    def fn(side, t):
        best = 0.0
        for s, c, hl_, d in ch:
            if s != side:
                continue
            dt = t - c
            if -hl_ < dt < 0:
                f = 1 + dt / hl_
            elif 0 <= dt < hl_ * 0.3:
                f = 1 - dt / (hl_ * 0.3)
            else:
                continue
            best = max(best, d * f)
        return best
    return fn


def plant_xf(L, tilt, yaw, flip=True):
    m = Matrix.Translation((0, 0, L)) @ Matrix.Rotation(math.pi, 4, "X") if flip else Matrix.Identity(4)
    return T((0, 0, 0), yaw, tilt) @ m


def patch(bm, rng, c, n, u, size, off=0.12, k=9):
    c, n = Vector(c), Vector(n).normalized()
    u = Vector(u)
    u = (u - n * u.dot(n)).normalized()
    v = n.cross(u)
    sx, sy = size * rng.uniform(0.8, 1.3), size * rng.uniform(0.6, 1.0)
    ring = [bm.verts.new(c + (u * math.cos(k2 / k * TAU) * sx + v * math.sin(k2 / k * TAU) * sy) * rng.uniform(0.6, 1.15) + n * off * 0.55)
            for k2 in range(k)]
    ctr = bm.verts.new(c + n * off * 1.6)
    for i in range(k):
        face(bm, (ring[i], ring[(i + 1) % k], ctr))


def cyl(bm, a, b, r1, r2, n=8, up=(0, 0, 1)):
    sweep(bm, [a, b], lambda i, t: circ(r1 if i == 0 else r2, n), up=up)


def band(bm, a, b, r, n=8, up=(0, 0, 1)):
    """Bague chanfreinee de a vers b."""
    a, b = Vector(a), Vector(b)
    pts = [a, a.lerp(b, 0.15), a.lerp(b, 0.85), b]
    rs = (r * 0.82, r, r, r * 0.82)
    sweep(bm, pts, lambda i, t: circ(rs[i], n), up=up)


def helix(bm, a, b, r, turns, nr, amp=0.13, n=12, up=(0, 1, 0), rng=None):
    """Enroulement de cuir en helice entre a et b."""
    a, b = Vector(a), Vector(b)
    pts = [a.lerp(b, i / (nr - 1)) for i in range(nr)]
    seed = rng.random() * 30 if rng else 1.0

    def sec(i, t):
        out = []
        for k in range(n):
            ang = k / n * TAU
            m = 1 + amp * math.cos(ang - TAU * turns * t) + 0.04 * fbm3(V(k * 0.7, t * 8, 0), seed, 1)
            out.append((r * m * math.cos(ang), r * m * math.sin(ang)))
        return out
    sweep(bm, pts, sec, up=up)


def shaft(bm, rng, p0, p1, r0, r1, n=8, nr=18, bow=0.0, bowdir=(1, 0, 0), up=(0, 1, 0)):
    p0, p1 = Vector(p0), Vector(p1)
    bd = Vector(bowdir).normalized()
    pts = [p0.lerp(p1, i / (nr - 1)) + bd * (bow * math.sin(math.pi * i / (nr - 1))) for i in range(nr)]
    seed = rng.random() * 30

    def sec(i, t):
        r = lerp(r0, r1, t) * (1 + 0.03 * fbm3(V(t * 14, 0, 0), seed, 2))
        return ell(r, r, n, 0.0, lambda th: 1 + 0.05 * math.sin(3 * th + i * 0.9))
    return sweep(bm, pts, sec, up=up)


def blade(M, rng, L, W, TH, t0=0.0, t1=1.0, jag0=False, jag1=False, nchips=7, nrust=9, nrunes=6, bend=0.0, fuller=0.2,
          taper=True, rscale=1.0):
    """Lame (plan XZ, epaisseur Y, de la garde z = L*t0 a la pointe z = L*t1), ebrechures, rouille, runes."""
    Tm, Ac, Gl = M.bm("Trim"), M.bm("Accent"), M.bm("Glow")
    chip = make_chips(rng, M.n(nchips, 2), t0 + 0.05 * (t1 - t0), t1 - 0.04, depth=(0.08, 0.3))
    seed = rng.random() * 60

    def wfun(t):
        tp = sstep(0.72, 1.0, t) ** 1.2 if (taper and not jag1) else 0.0
        return W * (1 - 0.07 * t) * (1 - 0.8 * tp)

    def thf(t):
        return TH * (1 - 0.25 * t) * (1 + 0.04 * fbm3(V(t * 20, 0, 0), seed, 1))

    def ytop(w, th, x):
        ax = abs(x)
        if ax < fuller * w:
            return 0.6 * th
        if ax < 0.62 * w:
            return lerp(0.6 * th, th, (ax - fuller * w) / ((0.62 - fuller) * w))
        return lerp(th, 0.0, (ax - 0.62 * w) / (0.38 * w))
    nr = M.n(max(30, int(L * (t1 - t0) * 0.8)), 8)
    pts = [V(bend * L * ((t0 + (t1 - t0) * i / (nr - 1)) ** 2), 0, L * (t0 + (t1 - t0) * i / (nr - 1))) for i in range(nr)]
    j0 = [rng.uniform(0, 1) for _ in range(10)]
    j1 = [rng.uniform(0, 1) for _ in range(10)]

    def sec(i, tt):
        t = t0 + (t1 - t0) * tt
        w, th = wfun(t), thf(t)
        wr, wl = w * (1 - chip(1, t)), w * (1 - chip(-1, t))
        fw = fuller * w
        s = [(wr, 0), (0.62 * wr, th), (fw, 0.6 * th), (-fw, 0.6 * th), (-0.62 * wl, th), (-wl, 0), (-0.62 * wl, -th), (-fw, -0.6 * th),
             (fw, -0.6 * th), (0.62 * wr, -th)]
        if (jag1 and i == nr - 1) or (jag0 and i == 0):
            jj = j1 if i == nr - 1 else j0
            sg = 1 if i == nr - 1 else -1
            s = [(x * 0.96, y, sg * (x / W * W * 0.9 + jj[k] * W * 0.9 + W * 0.3)) for k, (x, y) in enumerate(s)]
        elif (jag1 and i == nr - 2) or (jag0 and i == 1):
            jj = j1 if i == nr - 2 else j0
            sg = 1 if i == nr - 2 else -1
            s = [(x, y, sg * jj[k] * W * 0.25) for k, (x, y) in enumerate(s)]
        return s
    sweep(Tm, pts, sec, up=(0, 1, 0), cap0=True, cap1=True, apex1=(W * 0.5 if (taper and not jag1 and t1 >= 0.999) else 0.0))
    # rouille et runes
    for _ in range(M.n(nrust, 3)):
        t = rng.uniform(t0 + 0.03, t1 - 0.05)
        w, th = wfun(t), thf(t)
        x = rng.choice((-1, 1)) * rng.uniform(fuller + 0.12, 0.55) * w
        sd = rng.choice((-1, 1))
        dy = (ytop(w, th, x + 0.05) - ytop(w, th, x - 0.05)) / 0.1
        nn = V(-dy, sd, 0) if sd > 0 else V(-dy, sd, 0)
        nn = V(-dy * sd * (1 if sd > 0 else -1) * 0 - dy, sd, 0).normalized()
        patch(Ac, rng, V(x + bend * L * t * t, sd * ytop(w, th, x), L * t), nn, V(1, 0, 0), rng.uniform(0.5, 0.14 * W + 0.7), off=0.2)
    if nrunes:
        zs = [L * (t0 + (t1 - t0) * (0.14 + 0.62 * i / max(nrunes - 1, 1))) for i in range(nrunes)]
        for sd in (1, -1):
            for z in zs:
                t = z / L
                w, th = wfun(t), thf(t)
                gw = max(0.5, fuller * w * 1.2)
                gh = min(W * 0.75, (zs[1] - zs[0]) * 0.62 if len(zs) > 1 else W)
                rune_glyph(Gl, rng, V(-gw / 2 + bend * L * t * t, sd * 0.6 * th, z), V(1, 0, 0), V(0, 0, 1), V(0, sd, 0), gw, gh, max(0.12, W * 0.035), 0.16)


def build_sword(M, rng, L=105, W=5.2, TH=1.25, G=40, GW=15, droop=2.0, grip_r=1.3, nchips=7, nrust=9, nrunes=6, bend=0.0,
                tb=1.0, jag1=False, pommel_r=3.4, wings=False):
    Tm, Ac, Gl = M.bm("Trim"), M.bm("Accent"), M.bm("Glow")
    blade(M, rng, L, W, TH, 0.0, tb, jag1=jag1, nchips=nchips, nrust=nrust, nrunes=nrunes, bend=bend)
    # garde
    gp = [V(lerp(-GW, GW, i / 12), 0, droop * abs(2 * i / 12 - 1) ** 2.0) for i in range(13)]

    def gsec(i, t):
        e = abs(2 * t - 1)
        fl = 1 + 0.6 * sstep(0.76, 1.0, e)
        return rrect(1.7 * fl * (1 - 0.25 * e) + TH * 0.5, 1.15 * fl * (1 - 0.2 * e), 0.5)
    sweep(Tm, gp, gsec, up=(0, 0, 1))
    for sd in (-1, 1):
        ico(Tm, rng, V(sd * (GW + 0.8), 0, droop + 0.2), (1.9, 1.9, 1.7), 1, 0.15)
        patch(Ac, rng, V(sd * GW * rng.uniform(0.35, 0.8), 1.7 + TH * 0.5, droop * 0.3), V(0, 1, 0), V(1, 0, 0), 1.3, off=0.18)
    block(Tm, rng, V(0, 0, 0), (W * 1.7, TH * 3.0 + 1.0, 3.6), sub=1, rough=0.02, chips=2, chipd=1.0)
    gem(Gl, V(0, TH * 1.5 + 1.15, 0), 1.2)
    gem(Gl, V(0, -TH * 1.5 - 1.15, 0), 1.2)
    # poignee
    ng = M.n(58, 12)
    helix(Ac, V(0, 0, -1.8), V(0, 0, -(G - 4.5)), grip_r, 6, ng, rng=rng)
    band(Tm, V(0, 0, -1.6), V(0, 0, -3.4), grip_r * 1.55)
    band(Tm, V(0, 0, -(G - 5.5)), V(0, 0, -(G - 3.5)), grip_r * 1.5)
    # pommeau en roue facettee
    ico(Tm, rng, V(0, 0, -G + 0.5), (pommel_r, pommel_r * 0.7, pommel_r), 2, 0.1)
    band(Tm, V(0, -pommel_r * 0.55, -G + 0.5), V(0, pommel_r * 0.55, -G + 0.5), pommel_r * 0.5, 10, up=(0, 0, 1))
    gem(Gl, V(0, -pommel_r * 0.8, -G + 0.5), 0.7)
    patch(Ac, rng, V(0.4, pommel_r * 0.7, -G + 1), V(0, 1, 0), V(1, 0, 0), 0.9, off=0.16)


def finish_planted(M, rng, R, H, stones=9, cx=0.0, cy=0.0):
    mound(M, rng, "Rock", R, H, cx, cy, stones=stones, stone_key="Stone")


@model("epee_geante_droite", BATAILLE, "Epee geante plantee de 150 studs, lame ebrechee, rouille, runes sur la gouttiere.", ARMES_PAL, cat="arme_geante")
def m_epee_droite(M, rng):
    with M.xf(plant_xf(105, 9, 25)):
        build_sword(M, rng, L=105, W=5.2, TH=1.25, G=40, GW=15)
    finish_planted(M, rng, 17, 7.5)


@model("epee_geante_claymore", BATAILLE, "Claymore de 240 studs inclinee, quillons recourbes, grande lame fendue.", ARMES_PAL, cat="arme_geante")
def m_claymore(M, rng):
    with M.xf(plant_xf(170, 17, -35)):
        build_sword(M, rng, L=170, W=7.4, TH=1.6, G=66, GW=24, droop=-6.0, grip_r=1.9, nchips=10, nrust=14, nrunes=8, pommel_r=5.0, bend=0.012)
    finish_planted(M, rng, 28, 11, stones=12)


@model("epee_geante_brisee", BATAILLE + ["desert_rocheux"], "Epee geante brisee a mi-lame (110 studs), eclat de lame couche au sol.", ARMES_PAL, cat="arme_geante")
def m_epee_brisee(M, rng):
    L, W, TH = 120, 6.2, 1.4
    with M.xf(plant_xf(L * 0.58, 6, 100)):
        build_sword(M, rng, L=L, W=W, TH=TH, G=44, GW=17, tb=0.58, jag1=True, nchips=8, nrust=12, nrunes=4)
    finish_planted(M, rng, 18, 6.5)
    shard = Matrix.Translation((26, -14, TH * 1.05)) @ Matrix.Rotation(math.radians(-32), 4, "Z") @ Matrix.Rotation(math.radians(90), 4, "X") \
        @ Matrix.Translation((0, 0, -L * 0.62))
    with M.xf(shard):
        blade(M, rng, L, W, TH, 0.62, 1.0, jag0=True, nchips=4, nrust=5, nrunes=2)


@model("epees_croisees_geantes", BATAILLE, "Deux epees geantes croisees plantees (130 studs), garde a garde.", ARMES_PAL, cat="arme_geante")
def m_epees_croisees(M, rng):
    with M.xf(plant_xf(90, 14, 90)):
        build_sword(M, rng, L=90, W=4.6, TH=1.1, G=34, GW=13, nrust=8, nrunes=5)
    with M.xf(plant_xf(90, 15, -90) @ Matrix.Translation((0, 3, 0))):
        build_sword(M, rng, L=95, W=4.6, TH=1.1, G=34, GW=13, droop=-3.0, nrust=8, nrunes=5)
    finish_planted(M, rng, 16, 7.0, stones=10)


def axe_head(M, rng, base, dirx, up, L, Hh, th, key="Trim", nchips=5, shape="crescent", runes_n=2, nrust=4):
    """Fer de hache : plaque XZ d'epaisseur variable, tranchant ebreche (shape crescent ou barbue)."""
    bm = M.bm(key)
    base, dirx, up = Vector(base), Vector(dirx).normalized(), Vector(up).normalized()
    n = dirx.cross(up).normalized()
    ns, nrw = M.n(22, 8), 5
    chip = make_chips(rng, nchips, 0.08, 0.92, hl=(0.03, 0.07), depth=(0.06, 0.2))
    P, Th = [], []
    for i in range(ns):
        s = -1 + 2 * i / (ns - 1)
        t = i / (ns - 1)
        if shape == "crescent":
            ue = L * (0.66 + 0.34 * abs(s) ** 2.3) * (1 - chip(1, t))
            ve = Hh * s * (1.0 + 0.05 * math.sin(s * 9))
        else:  # barbue : le tranchant se prolonge vers le bas
            ue = L * (0.8 + 0.2 * math.sin(math.pi * (t * 0.9 + 0.05))) * (1 - 0.5 * sstep(0.7, 1.0, t)) * (1 - chip(1, t))
            ve = Hh * (s * 0.6 - 0.35 * sstep(-0.1, 1.0, s)) + Hh * 0.0
            ve = Hh * (1.0 - 1.9 * t) * (1 if shape == "barbue" else 1)
        ub, vb = 1.6, Hh * 0.2 * s if shape == "crescent" else Hh * 0.18 * (1 - 1.9 * t) * 0.9
        row, trow = [], []
        for j in range(nrw):
            r = j / (nrw - 1)
            u = lerp(ub, ue, r)
            v = lerp(vb, ve, r)
            row.append(base + dirx * u + up * v)
            trow.append(th * (1 - r ** 1.7) * (1.0 - 0.22 * abs(s)) + (0.0 if j < nrw - 1 else 0.0))
        P.append(row)
        Th.append(trow)
    plate(bm, P, Th, n, base + dirx * L * 0.4)
    gl = M.bm("Glow")
    for sd in (1, -1):
        for k in range(runes_n):
            gh = L * 0.12
            rune_glyph(gl, rng, base + dirx * (L * (0.22 + 0.2 * k)) + up * (-Hh * 0.18) + n * sd * th * 0.8, up, dirx, n * sd, Hh * 0.14, gh, 0.14, 0.12)
    ac = M.bm("Accent")
    for _ in range(M.n(nrust, 2)):
        sd = rng.choice((-1, 1))
        patch(ac, rng, base + dirx * rng.uniform(0.2, 0.6) * L + up * rng.uniform(-0.5, 0.5) * Hh + n * sd * th * 0.55, n * sd, dirx, rng.uniform(1.0, 2.6), off=0.2)


def spear_head(M, rng, base, axis, Lh, Wh, th, r_s, nchips=5, key="Trim"):
    bm = M.bm(key)
    base, axis = Vector(base), Vector(axis).normalized()
    chip = make_chips(rng, nchips, 0.25, 0.9, depth=(0.08, 0.25))
    nr = M.n(36, 10)
    pts = [base + axis * (Lh * i / (nr - 1)) for i in range(nr)]

    def sec(i, t):
        w = max(r_s, Wh * (math.sin(math.pi * min(1.0, t ** 0.8 * 0.98 + 0.03)) ** 0.85))
        w = max(w, r_s * (1 - t * 2))
        wr, wl = w * (1 - chip(1, t)), w * (1 - chip(-1, t))
        tt = max(th * (0.5 + 0.5 * math.sin(math.pi * t ** 0.7)), r_s * (1 - 3 * t))
        return [(wr, 0), (0.45 * wr, 0.7 * tt), (0, tt), (-0.45 * wl, 0.7 * tt), (-wl, 0), (-0.45 * wl, -0.7 * tt), (0, -tt), (0.45 * wr, -0.7 * tt)]
    sweep(bm, pts, sec, up=(0, 1, 0), apex1=Wh * 0.35)


@model("hache_geante_double", BATAILLE, "Hache geante a double fer (180 studs), tranchants ebreches, manche cercle, runes.", ARMES_PAL, cat="arme_geante")
def m_hache_double(M, rng):
    H = 150
    with M.xf(T((0, 0, 0), -20, 7)):
        shaft(M.bm("Wood"), rng, V(0, 0, 3), V(0, 0, H), 2.4, 1.9, n=10, nr=M.n(24), bow=1.2, bowdir=(0, 1, 0))
        helix(M.bm("Accent"), V(0, 0, 8), V(0, 0, 52), 2.8, 9, M.n(60), rng=rng)
        for z in (7, 53, 60, H - 34, H - 14):
            band(M.bm("Trim"), V(0, 0, z), V(0, 0, z + 2.2), 3.3, 10)
        for sd in (1, -1):
            axe_head(M, rng, V(0, 0, H - 24), V(sd, 0, 0), V(0, 0, 1), 44, 34, 4.2, nchips=6)
        cyl(M.bm("Trim"), V(0, 0, H - 40), V(0, 0, H - 8), 3.7, 3.7, 10)
        cone(M.bm("Trim"), V(0, 0, H + 1), V(0, 0, H + 26), 2.3, 6)
        band(M.bm("Trim"), V(0, 0, H - 1), V(0, 0, H + 2.0), 3.4, 10)
        # lanieres de cuir pendantes
        cloth(M.bm("Accent"), rng, V(3.0, -1.8, H - 62), V(0, 1, 0), V(0, 0, 1), 3.6, 20, 3, 12, wave=0.5, tear=2.0, holes=1, seed=3)
        cone(M.bm("Trim"), V(0, 0, 4), V(0, 0, -0.5), 1.6, 6)
    finish_planted(M, rng, 17, 6.0, stones=8)


@model("hache_geante_barbue", BATAILLE, "Hache barbue de 130 studs plantee tete en bas, lame a demi enterree, ebrechures.", ARMES_PAL, cat="arme_geante")
def m_hache_barbue(M, rng):
    H = 125
    with M.xf(T((0, 0, 0), 40, 11) @ Matrix.Translation((0, 0, 14))):
        shaft(M.bm("Wood"), rng, V(0, 0, -6), V(0, 0, H), 2.3, 1.7, n=10, nr=M.n(22), bow=-1.6, bowdir=(1, 0, 0))
        helix(M.bm("Accent"), V(0, 0, 70), V(0, 0, H - 4), 2.6, 7, M.n(46), rng=rng)
        band(M.bm("Trim"), V(0, 0, H - 2), V(0, 0, H + 2.5), 3.0, 10)
        ico(M.bm("Trim"), rng, V(0, 0, H + 4.5), (3.4, 3.4, 3.0), 2, 0.1)
        axe_head(M, rng, V(0, 0, 0), V(1, 0, 0), V(0, 0, 1), 40, 28, 3.2, nchips=7, shape="barbue", runes_n=2)
        cyl(M.bm("Trim"), V(0, 0, -2), V(0, 0, 20), 3.5, 3.5, 10)
        beam(M.bm("Trim"), rng, V(-4.5, 0, 6), V(-1, 0, 6), 1.2, 2.4, brk_a=0.0, c=0.3)
    finish_planted(M, rng, 20, 11, stones=11)


@model("lance_geante", BATAILLE + ["steppe"], "Lance geante de 260 studs plantee par le talon, fer feuille ebreche, banderole en lambeaux.", ARMES_PAL, cat="arme_geante")
def m_lance(M, rng):
    H = 215
    with M.xf(T((0, 0, 0), 15, 6)):
        shaft(M.bm("Wood"), rng, V(0, 0, 0), V(0, 0, H), 2.1, 1.6, n=10, nr=M.n(30), bow=2.4, bowdir=(0, 1, 0))
        helix(M.bm("Accent"), V(0, 0, 70), V(0, 0, 100), 2.3, 6, M.n(40), rng=rng)
        band(M.bm("Trim"), V(0, 0, H - 2), V(0, 0, H + 14), 2.4, 10)
        for z in (68, 101, 150):
            band(M.bm("Trim"), V(0, 0, z), V(0, 0, z + 2.0), 2.7, 10)
        spear_head(M, rng, V(0, 0, H + 12), V(0, 0, 1), 46, 8.0, 1.9, 2.0, nchips=6)
        for sd in (1, -1):
            beam(M.bm("Trim"), rng, V(sd * 2.2, 0, H - 26), V(sd * 2.2, 0, H + 12), 0.5, 0.3, c=0.1)
        # banderole
        cloth(M.bm("Accent"), rng, V(2.0, 0.2, H - 14), V(1, 0, 0.0), V(0, 0, 1), 34, 10, 22, 7, wave=1.1, tear=3.0, holes=3, seed=5)
        # fer de talon enterre
        cone(M.bm("Trim"), V(0, 0, 14), V(0, 0, 0), 2.2, 6)
        band(M.bm("Trim"), V(0, 0, 14), V(0, 0, 17), 2.7, 10)
    finish_planted(M, rng, 15, 6.5, stones=8)


@model("hallebarde_geante", BATAILLE, "Hallebarde geante de 200 studs : fer de hache, pointe et crochet, manche cercle.", ARMES_PAL, cat="arme_geante")
def m_hallebarde(M, rng):
    H = 160
    with M.xf(T((0, 0, 0), -50, 8)):
        shaft(M.bm("Wood"), rng, V(0, 0, 0), V(0, 0, H), 2.2, 1.8, n=10, nr=M.n(26), bow=1.8, bowdir=(1, 0, 0))
        helix(M.bm("Accent"), V(0, 0, 55), V(0, 0, 95), 2.5, 7, M.n(46), rng=rng)
        for z in (53, 96, H - 40):
            band(M.bm("Trim"), V(0, 0, z), V(0, 0, z + 2.0), 3.0, 10)
        cyl(M.bm("Trim"), V(0, 0, H - 38), V(0, 0, H + 2), 2.9, 2.5, 10)
        axe_head(M, rng, V(0, 0, H - 28), V(1, 0, 0), V(0, 0, 1), 36, 26, 2.6, nchips=6, runes_n=2)
        # crochet arriere recourbe
        pth = arc_path(V(-2.5, 0, H - 22), 12, 200, 35, 12, "xz")
        pth = [Vector((-2.5 - (p.x + 2.5 + 12 * math.cos(math.radians(200))) * 0 + (p.x - (-2.5)), 0, p.z)) for p in pth]
        sweep(M.bm("Trim"), [V(-2.5, 0, H - 20), V(-9, 0, H - 24), V(-16, 0, H - 22), V(-22, 0, H - 14), V(-25, 0, H - 4)],
              lambda i, t: rrect(1.1 * (1 - 0.7 * t) + 0.2, 1.9 * (1 - 0.65 * t) + 0.2, 0.3), up=(0, 1, 0), apex1=2.0)
        spear_head(M, rng, V(0, 0, H + 2), V(0, 0, 1), 36, 5.2, 1.6, 1.9, nchips=4)
        cone(M.bm("Trim"), V(0, 0, 4), V(0, 0, -0.5), 1.6, 6)
    finish_planted(M, rng, 15, 6.0, stones=8)


@model("marteau_geant", BATAILLE, "Marteau de guerre geant (140 studs) plante tete en bas, tete bosselee, pointe et runes.", ARMES_PAL, cat="arme_geante")
def m_marteau(M, rng):
    H = 110
    with M.xf(T((0, 0, 0), 70, 13) @ Matrix.Translation((0, 0, 17))):
        shaft(M.bm("Wood"), rng, V(0, 0, 0), V(0, 0, H), 2.6, 2.0, n=10, nr=M.n(20), bow=1.4, bowdir=(0, 1, 0))
        helix(M.bm("Accent"), V(0, 0, 55), V(0, 0, H - 6), 3.1, 8, M.n(52), rng=rng)
        band(M.bm("Trim"), V(0, 0, H - 4), V(0, 0, H + 3.0), 3.6, 10)
        ico(M.bm("Trim"), rng, V(0, 0, H + 5.5), (3.8, 3.8, 3.2), 2, 0.1)
        Tm = M.bm("Trim")
        block(Tm, rng, V(0, 0, 0), (36, 17, 17), sub=2, rough=0.025, chips=5, rnd=5.0)
        for sd in (-1, 1):
            block(Tm, rng, V(sd * 18.5, 0, 0), (4.2, 19.5, 19.5), sub=1, rough=0.02, chips=3, rnd=5.0)
        cone(Tm, V(-20, 0, 0), V(-44, 0, 0), 5.8, 6)
        for k, (y, z) in enumerate([(1, 1), (-1, 1), (1, -1), (-1, -1)]):
            nail(Tm, V(21, y * 6, z * 6), V(1, 0, 0), 1.7, 1.4)
        cyl(Tm, V(0, 0, -11), V(0, 0, 13), 3.5, 3.3, 10)
        gl = M.bm("Glow")
        for sd in (1, -1):
            runes(gl, rng, V(-12, sd * 8.7, -2.8), V(1, 0, 0), V(0, 0, 1), V(0, sd, 0), 3, 3.4, 5.6, 1.6, 0.34, off=0.1, along="u")
        ac = M.bm("Accent")
        for _ in range(M.n(7, 3)):
            sd = rng.choice((-1, 1))
            patch(ac, rng, V(rng.uniform(-14, 14), sd * 8.5, rng.uniform(-6, 6)), V(0, sd, 0), V(1, 0, 0), rng.uniform(1.5, 3.2), off=0.25)
    finish_planted(M, rng, 20, 12, stones=11)


def round_shield(M, rng, R, tilt, yaw, planks=7, nr=None):
    """Grand bouclier rond : face de planches, bossage, jante metallique ebrechee, rivets, runes."""
    wd, tm, ac, gl = M.bm("Wood"), M.bm("Trim"), M.bm("Accent"), M.bm("Glow")
    n = nr or M.n(30, 12)
    seed = rng.random() * 40
    bites = [(rng.uniform(0, TAU), rng.uniform(0.07, 0.16), rng.uniform(0.07, 0.15)) for _ in range(3)]

    def edge(th):
        e = 0.0
        for a, w, d in bites:
            da = abs(math.atan2(math.sin(th - a), math.cos(th - a)))
            if da < w:
                e = max(e, d * (1 - da / w))
        return 1 - e
    face_v, back_v = [], []
    G = [[None] * n for _ in range(n)]
    Bk = [[None] * n for _ in range(n)]
    for i in range(n):
        for j in range(n):
            x, z = -1 + 2 * i / (n - 1), -1 + 2 * j / (n - 1)
            px, pz = x * math.sqrt(max(0.0, 1 - z * z / 2)), z * math.sqrt(max(0.0, 1 - x * x / 2))
            rho = math.hypot(px, pz)
            th = math.atan2(pz, px)
            k = 1.0 - (1 - edge(th)) * sstep(0.55, 1.0, rho)
            gx = px * R * k
            gz = pz * R * k
            u = (x * 0.5 + 0.5) * planks
            fr = u - math.floor(u)
            groove = 0.55 if (fr < 0.06 or fr > 0.94) else 0.0
            dish = -3.2 * (1 - rho ** 2) + 3.4 * sstep(0.88, 1.0, rho) + groove * 0 - 0.5 * groove
            dent = fbm3(V(gx * 0.07, 0, gz * 0.07), seed, 3) * 1.1
            G[i][j] = bm_v = wd.verts.new((gx, -(2.8 + dish) + dent * 0.6, gz))
            Bk[i][j] = wd.verts.new((gx * 0.99, 3.0 - 1.2 * (1 - rho ** 2) + dent * 0.2, gz * 0.99))
    grid_faces(wd, G, V(0, -1, 0))
    grid_faces(wd, Bk, V(0, 1, 0))
    # raccord de bord
    for i in range(n - 1):
        for (a, b, c, d) in ((G[i][0], G[i + 1][0], Bk[i + 1][0], Bk[i][0]), (G[i + 1][n - 1], G[i][n - 1], Bk[i][n - 1], Bk[i + 1][n - 1])):
            face(wd, (a, b, c, d))
    for j in range(n - 1):
        for (a, b, c, d) in ((G[0][j + 1], G[0][j], Bk[0][j], Bk[0][j + 1]), (G[n - 1][j], G[n - 1][j + 1], Bk[n - 1][j + 1], Bk[n - 1][j])):
            face(wd, (a, b, c, d))
    # jante metallique le long du bord (suit l'ebrechure)
    m = M.n(56, 24)
    ring = []
    for a in range(m):
        th = a / m * TAU
        rr_ = R * (1 - (1 - edge(th)) * 1.0) * 1.0
        ring.append(V(math.cos(th) * rr_, 0.2, math.sin(th) * rr_))
    ring.append(ring[0])
    sweep(tm, ring, lambda i, t: rrect(0.95, 3.7, 0.4), up=(0, 1, 0), cap0=False, cap1=False)
    # bossage
    ico(tm, rng, V(0, -6.4, 0), (R * 0.2, R * 0.12, R * 0.2), 2, 0.05, tilt=0)
    band(tm, V(0, -4.4, 0), V(0, -5.2, 0), R * 0.24, 14, up=(1, 0, 0))
    # rivets le long de la jante
    for a in range(M.n(24, 10)):
        th = (a + 0.5) / M.n(24, 10) * TAU
        rr_ = R * (edge(th) - 0.07)
        p = V(math.cos(th) * rr_, -3.1 + 3.2, math.sin(th) * rr_)
        nail(tm, p + V(0, -2.2, 0), V(0, -1, 0), 0.8, 0.8)
    # sangles croisees
    for ang in (35, -35):
        aa = math.radians(ang)
        d = V(math.cos(aa), 0, math.sin(aa))
        beam(tm, rng, d * -R * 0.92 + V(0, -3.0, 0), d * R * 0.92 + V(0, -3.0, 0), 1.6, 0.55, up=(0, -1, 0), c=0.15, rough=0.02, nseg=M.n(14, 6))
    # runes en couronne autour du bossage
    for k in range(9):
        a = k / 9 * TAU
        c = V(math.cos(a) * R * 0.46, -4.2, math.sin(a) * R * 0.46)
        rad = V(math.cos(a), 0, math.sin(a))
        tan = V(-math.sin(a), 0, math.cos(a))
        rune_glyph(gl, rng, c - tan * 1.0, tan, rad, V(0, -1, 0), 2.0, R * 0.13, 0.22, 0.16)
    for _ in range(M.n(9, 3)):
        th = rng.uniform(0, TAU)
        rr_ = R * rng.uniform(0.3, 0.8)
        patch(ac, rng, V(math.cos(th) * rr_, -3.4, math.sin(th) * rr_), V(0, -1, 0), V(1, 0, 0), rng.uniform(2, R * 0.12), off=0.3)


@model("bouclier_geant_rond", BATAILLE, "Bouclier rond geant (90 studs) fiche sur la tranche, planches, bossage, jante ebrechee, runes.", ARMES_PAL, cat="arme_geante")
def m_bouclier_rond(M, rng):
    R = 42
    with M.xf(T((0, 0, 0), 15, -14) @ Matrix.Translation((0, 0, R - 2))):
        round_shield(M, rng, R, 0, 0)
    finish_planted(M, rng, 30, 9, stones=12)


@model("bouclier_geant_ecu", BATAILLE, "Ecu geant (120 studs) fiche en terre, enfonce a demi, fente et clous.", dict(ARMES_PAL, Wood=(96, 70, 48)), cat="arme_geante")
def m_bouclier_ecu(M, rng):
    wd, tm, ac, gl = M.bm("Wood"), M.bm("Trim"), M.bm("Accent"), M.bm("Glow")
    Hs, Ws = 60, 36
    nu, nv = M.n(18, 8), M.n(26, 10)
    seed = rng.random() * 40

    def outline(v):  # demi-largeur en fonction de v (0 pointe, 1 haut)
        if v > 0.55:
            return Ws * (1 - 0.18 * sstep(0.55, 1.0, v) * 0.0) * (1 - 0.1 * (v - 0.55) ** 2)
        return Ws * math.sin(math.pi / 2 * (v / 0.55) ** 0.75) ** 0.9
    G = [[None] * nv for _ in range(nu)]
    B = [[None] * nv for _ in range(nu)]
    for i in range(nu):
        for j in range(nv):
            v = j / (nv - 1)
            s = -1 + 2 * i / (nu - 1)
            x = s * outline(v) * (1 if v < 0.97 else 0.9)
            z = v * Hs * 2 - 0 + (0.0)
            top = 0.97 + 0.03
            zz = v * 2 * Hs
            rr_ = abs(s)
            curve = -4.5 * (1 - s * s) + 2.2 * sstep(0.7, 1.0, rr_) - 1.5 * abs(v - 0.5)
            dent = fbm3(V(x * 0.06, 0, zz * 0.06), seed, 3) * 1.0
            fr = (s * 0.5 + 0.5) * 6
            fr -= math.floor(fr)
            gr = -0.5 if (fr < 0.05 or fr > 0.95) else 0.0
            G[i][j] = wd.verts.new((x, -3.0 - curve * 0.6 + gr + dent * 0.5, zz))
            B[i][j] = wd.verts.new((x * 0.99, 3.0 - curve * 0.3, zz))
    grid_faces(wd, G, V(0, -1, 0))
    grid_faces(wd, B, V(0, 1, 0))
    for i in range(nu - 1):
        face(wd, (G[i][0], G[i + 1][0], B[i + 1][0], B[i][0]))
        face(wd, (G[i + 1][nv - 1], G[i][nv - 1], B[i][nv - 1], B[i + 1][nv - 1]))
    for j in range(nv - 1):
        face(wd, (G[0][j + 1], G[0][j], B[0][j], B[0][j + 1]))
        face(wd, (G[nu - 1][j], G[nu - 1][j + 1], B[nu - 1][j + 1], B[nu - 1][j]))
    rim = []
    for v in [k / (nv - 1) for k in range(nv)]:
        rim.append(V(-outline(v), 0.0, v * 2 * Hs))
    top_edge = [V(lerp(-outline(1.0), outline(1.0), k / 12), 0.0, 2 * Hs) for k in range(1, 12)]
    loop = rim + top_edge + [V(outline(v), 0, v * 2 * Hs) for v in reversed([k / (nv - 1) for k in range(nv)])]
    loop.append(loop[0])
    sweep(tm, loop, lambda i, t: rrect(0.9, 3.6, 0.4), up=(0, 1, 0), cap0=False, cap1=False)
    # croix et chevron metalliques
    beam(tm, rng, V(0, -5.4, 6), V(0, -5.4, 2 * Hs - 8), 2.2, 0.6, up=(1, 0, 0), c=0.15, rough=0.02, nseg=M.n(18, 6))
    beam(tm, rng, V(-Ws * 0.8, -4.9, 2 * Hs * 0.64), V(Ws * 0.8, -4.9, 2 * Hs * 0.64), 2.0, 0.6, up=(0, 1, 0), c=0.15, rough=0.02, nseg=M.n(14, 6))
    ico(tm, rng, V(0, -6.2, Hs * 1.28), (7, 3.2, 7), 2, 0.05)
    gem(gl, V(0, -9.0, Hs * 1.28), 1.6)
    for k in range(M.n(18, 8)):
        v = 0.08 + 0.86 * k / (M.n(18, 8) - 1)
        for sd in (-1, 1):
            nail(tm, V(sd * (outline(v) - 2.2), -3.6 + 0.0, v * 2 * Hs), V(0, -1, 0), 0.7, 0.8)
    runes(gl, rng, V(-4.0, -6.4, Hs * 0.2), V(1, 0, 0), V(0, 0, 1), V(0, -1, 0), 3, 2.6, 6.0, 2.2, 0.3)
    # fente de coup d'epee
    quad(ac, [V(-Ws * 0.55, -5.2, Hs * 1.1), V(-Ws * 0.2, -5.2, Hs * 0.9), V(Ws * 0.15, -5.2, Hs * 0.72), V(-Ws * 0.18, -5.2, Hs * 0.8)], two=True)
    for _ in range(M.n(8, 3)):
        patch(ac, rng, V(rng.uniform(-Ws * 0.6, Ws * 0.6), -5.0, rng.uniform(Hs * 0.3, Hs * 1.7)), V(0, -1, 0), V(1, 0, 0), rng.uniform(1.5, 3.8), off=0.3)
    # plante : bascule de la pointe vers le sol, legerement inclinee
    xf = T((0, 0, 0), -25, -10)
    for p in M.parts.values():
        bmesh.ops.transform(p.bm, matrix=xf, verts=p.bm.verts)
    finish_planted(M, rng, 28, 10, stones=10)

# ----------------------------------------------------------------------------------------------
# Squelettes de titans
# ----------------------------------------------------------------------------------------------
OS_PAL = dict(Stone=BONE, Rock=(112, 98, 78), Accent=MOSS, Wall=(120, 100, 78), Wood=(92, 70, 48), Trim=(38, 32, 30))


def ico_tb(rng, c, r, sub=3, rough=0.1, freq=1.2, fn=None, xf=None):
    tb = bmesh.new()
    bmesh.ops.create_icosphere(tb, subdivisions=sub, radius=1.0)
    rx, ry, rz = r if isinstance(r, (tuple, list)) else (r, r, r)
    seed = rng.random() * 60
    for v in tb.verts:
        d = v.co.copy()
        k = 1 + rough * fbm3(d * freq, seed, 2)
        if fn:
            k *= fn(d)
        v.co = Vector((d.x * rx * k, d.y * ry * k, d.z * rz * k))
    bmesh.ops.transform(tb, matrix=(xf if xf is not None else Matrix.Translation(c)), verts=tb.verts)
    return tb


def crack_tb(tb, rng, count, length, width, depth):
    tb.normal_update()
    verts = list(tb.verts)
    for _ in range(count):
        v0 = rng.choice(verts)
        n0 = v0.normal.copy()
        t = n0.cross(Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1)))).normalized()
        m = n0.cross(t).normalized()
        c0 = v0.co.copy()
        k = rng.uniform(0.15, 0.4) / max(width, 1e-3)
        wig = width * rng.uniform(0.6, 1.4)
        mv = []
        for v in verts:
            q = v.co - c0
            al = q.dot(t)
            if abs(al) > length or abs(q.dot(n0)) > length * 0.5:
                continue
            ac = q.dot(m) - wig * math.sin(al * k * 0.5)
            w = width * (0.6 + 0.4 * noise.noise(Vector((al * 0.1, ac * 0.1, 3.1))))
            if abs(ac) < w:
                mv.append((v, v.normal * (depth * (1 - abs(ac) / w) * (1 - abs(al) / length) ** 0.6)))
        for v, dv in mv:
            v.co -= dv


def chop_tb(tb, rng, n, d, depth_tol=0.0):
    """Plan de coupe : aplatit les sommets au-dela du plan (cassure franche)."""
    n = Vector(n).normalized()
    for v in tb.verts:
        s = v.co.dot(n) - d
        if s > 0:
            v.co -= n * s


def bone(bm, rng, pts, r0, r1, n=8, k0=1.55, k1=1.55, belly=0.14, brk1=0.0, ends=True, seed=None, M=None):
    pts = [Vector(p) for p in pts]
    L = sum((pts[i + 1] - pts[i]).length for i in range(len(pts) - 1))
    sd = rng.random() * 30
    jit = [rng.uniform(0, 1) for _ in range(n)]
    last = len(pts) - 1

    def sec(i, t):
        r = lerp(r0, r1, t) * (1 - belly * math.sin(math.pi * t))
        fl = 1 + (k0 - 1) * math.exp(-t * L / (r0 * 2.6)) + (k1 - 1) * math.exp(-(1 - t) * L / (r1 * 2.6))
        r *= fl * (1 + 0.06 * fbm3(V(t * 11, 0, 0), sd, 2))
        out = []
        for k in range(n):
            th = k / n * TAU
            x, y = r * math.cos(th) * 1.0, r * math.sin(th) * 0.82
            if brk1 and i >= last - 1:
                dz = brk1 * r * jit[k] * (2.4 if i == last else 0.6)
                out.append((x * (0.85 if i == last else 1), y * (0.85 if i == last else 1), dz))
            else:
                out.append((x, y))
        return out
    sweep(bm, pts, sec, up=(0, 1, 0))


def knob(bm, rng, c, r, sub=2):
    ico(bm, rng, c, r, sub, 0.12, 1.5)


def curve_pts(a, b, bow, n, bowdir):
    a, b = Vector(a), Vector(b)
    bd = Vector(bowdir).normalized()
    return [a.lerp(b, i / (n - 1)) + bd * bow * math.sin(math.pi * i / (n - 1)) for i in range(n)]


def teeth_row(bm, rng, pts, size, inward, up_dir, skip=0.0):
    for i, p in enumerate(pts):
        if rng.random() < skip:
            continue
        s = size * rng.uniform(0.8, 1.15) * (1.5 if i in (2, len(pts) - 3) else 1.0)
        a = Vector(p)
        ud = Vector(up_dir)
        sweep(bm, [a, a + ud * s * 0.6, a + ud * s], lambda ii, t: rrect(s * 0.28 * (1 - 0.35 * t), s * 0.2 * (1 - 0.3 * t), 0.2),
              up=(0, 1, 0), apex1=s * 0.12, cap0=False)


def skull(M, rng, S, jaw_open=8.0, horns=True, broken=True):
    st, ro, ac = M.bm("Stone"), M.bm("Trim"), M.bm("Accent")
    sub = 4 if M.q > 0.8 else 3
    ev = [Vector((sx * 0.52, -0.83, -0.02)).normalized() for sx in (-1, 1)]

    def cfn(d):
        k = 1.0
        k -= 0.12 * sstep(-0.1, -0.9, d.z)
        k += 0.10 * sstep(0.3, 0.8, -d.y) * sstep(0.45, 0.0, abs(d.z - 0.12))   # arcade sourciliere
        k -= 0.08 * sstep(0.5, 0.9, abs(d.x)) * sstep(0.1, -0.5, d.y)
        for e in ev:
            k -= 0.62 * sstep(0.90, 0.985, d.dot(e))
        return k
    tb = ico_tb(rng, (0, 0.06 * S, 0.56 * S), (0.37 * S, 0.43 * S, 0.37 * S), sub, 0.04, 1.5, cfn)
    crack_tb(tb, rng, 3, 0.3 * S, 0.012 * S, 0.02 * S)
    if broken:
        chop_tb(tb, rng, (0.5, 0.3, 0.8), 0.34 * S + 0.56 * S * 0.8 * 0.5 + 0.0)
    merge(st, tb)
    for sx in (-1, 1):  # globes sombres au fond des orbites
        ico(ro, rng, V(sx * 0.2 * S, -0.17 * S, 0.55 * S), (0.085 * S, 0.085 * S, 0.085 * S), 2, 0.05)
    # museau
    def mfn(d):
        return 1 - 0.55 * sstep(0.9, 0.985, d.dot(Vector((0, -1, 0.1)).normalized())) * 0 - 0.25 * sstep(-0.1, -0.9, d.z)
    tb = ico_tb(rng, (0, -0.36 * S, 0.29 * S), (0.18 * S, 0.22 * S, 0.15 * S), sub - 1, 0.06, 1.5, mfn)
    crack_tb(tb, rng, 1, 0.12 * S, 0.01 * S, 0.015 * S)
    merge(st, tb)
    ico(ro, rng, V(0, -0.5 * S, 0.30 * S), (0.04 * S, 0.03 * S, 0.07 * S), 1, 0.05)  # narines
    # pommettes
    for sx in (-1, 1):
        sweep(st, [V(sx * 0.27 * S, -0.43 * S, 0.37 * S), V(sx * 0.37 * S, -0.3 * S, 0.37 * S), V(sx * 0.4 * S, -0.1 * S, 0.43 * S), V(sx * 0.36 * S, 0.06 * S, 0.44 * S)],
              lambda i, t: ell(0.035 * S * (1.2 - 0.4 * t), 0.028 * S, 7), up=(0, 0, 1))
    # dents superieures
    arc = [V(math.sin(a) * 0.19 * S, -0.5 * S - (math.cos(a) - 1) * 0.07 * S - 0.0, 0.14 * S) for a in [(-1 + 2 * i / 12) * 1.15 for i in range(13)]]
    teeth_row(st, rng, arc, 0.07 * S, 0, (0, 0, -1), 0.12)
    # machoire
    jx = Matrix.Translation((0, 0.12 * S, 0.14 * S)) @ Matrix.Rotation(math.radians(jaw_open), 4, "X") @ Matrix.Translation((0, -0.12 * S, -0.14 * S))
    with M.xf(jx):
        jp = [V(-0.3 * S, 0.12 * S, 0.17 * S), V(-0.31 * S, 0.1 * S, 0.06 * S), V(-0.25 * S, -0.1 * S, 0.035 * S), V(-0.14 * S, -0.34 * S, 0.04 * S), V(0, -0.41 * S, 0.045 * S),
              V(0.14 * S, -0.34 * S, 0.04 * S), V(0.25 * S, -0.1 * S, 0.035 * S), V(0.31 * S, 0.1 * S, 0.06 * S), V(0.3 * S, 0.12 * S, 0.17 * S)]
        sweep(st, jp, lambda i, t: rrect(0.04 * S * (1 + 0.3 * math.sin(t * math.pi)), 0.04 * S, 0.3), up=(0, 0, 1))
        arc2 = [V(math.sin(a) * 0.17 * S, -0.34 * S - (math.cos(a) - 1) * 0.08 * S, 0.075 * S) for a in [(-1 + 2 * i / 11) * 1.1 for i in range(12)]]
        teeth_row(st, rng, arc2, 0.065 * S, 0, (0, 0, 1), 0.2)
    if horns:
        for sx in (-1, 1):
            pts = [V(sx * 0.3 * S, 0.0, 0.78 * S), V(sx * 0.46 * S, 0.02 * S, 0.9 * S), V(sx * 0.5 * S, 0.1 * S, 1.0 * S), V(sx * 0.4 * S, 0.12 * S, 1.12 * S)]
            sweep(st, pts, lambda i, t: ell(0.07 * S * (1 - 0.8 * t) + 0.01 * S, 0.06 * S * (1 - 0.8 * t) + 0.01 * S, 8, 0.0, lambda th: 1 + 0.1 * math.sin(5 * th)), up=(0, 1, 0), apex1=0.05 * S)
    for _ in range(M.n(6, 2)):
        a = rng.uniform(0, TAU)
        patch(ac, rng, V(math.cos(a) * 0.3 * S, 0.06 * S + math.sin(a) * 0.3 * S, 0.7 * S + rng.uniform(0, 0.2) * S), V(0, 0, 1), V(1, 0, 0), 0.05 * S, off=0.25)


@model("crane_titan", BATAILLE + ["terres_corrompues"], "Crane de titan de 140 studs, orbites creuses, cornes, machoire entrouverte, fissures, mousse.", OS_PAL, cat="squelette_titan")
def m_crane_titan(M, rng):
    S = 120
    with M.xf(T((0, 0, 0), 30, 0)):
        skull(M, rng, S)
    mound(M, rng, "Rock", 55, 9, cx=-10, cy=-10, stones=8, stone_key="Rock")


@model("crane_titan_penche", BATAILLE, "Crane de titan couche sur le flanc (110 studs), ccorne brisee, machoire detachee a cote.", OS_PAL, cat="squelette_titan")
def m_crane_penche(M, rng):
    S = 95
    with M.xf(T((0, 0, 20), 100, 0, 62)):
        skull(M, rng, S, jaw_open=2.0, horns=False)
    # machoire detachee
    jp = [V(-0.3 * S, 0.12 * S, 0.17 * S), V(-0.31 * S, 0.1 * S, 0.06 * S), V(-0.25 * S, -0.1 * S, 0.035 * S), V(-0.14 * S, -0.34 * S, 0.04 * S), V(0, -0.41 * S, 0.045 * S),
          V(0.14 * S, -0.34 * S, 0.04 * S), V(0.25 * S, -0.1 * S, 0.035 * S), V(0.31 * S, 0.1 * S, 0.06 * S), V(0.3 * S, 0.12 * S, 0.17 * S)]
    with M.xf(T((70, -30, 6), 215, 0, 0) @ Matrix.Rotation(math.radians(80), 4, "Z") @ Matrix.Identity(4)):
        sweep(M.bm("Stone"), jp, lambda i, t: rrect(0.04 * S * (1 + 0.3 * math.sin(t * math.pi)), 0.04 * S, 0.3), up=(0, 0, 1))
        arc2 = [V(math.sin(a) * 0.17 * S, -0.34 * S - (math.cos(a) - 1) * 0.08 * S, 0.06 * S) for a in [(-1 + 2 * i / 11) * 1.1 for i in range(12)]]
        teeth_row(M.bm("Stone"), rng, arc2, 0.065 * S, 0, (0, 0, 1), 0.3)
    mound(M, rng, "Rock", 50, 7, cx=0, cy=0, stones=9, stone_key="Rock")


def spine_pts(h, bend, n):
    return [V(0, bend * math.sin(math.pi * i / (n - 1)) * 1.0 + 0.0, h * i / (n - 1)) for i in range(n)]


def rib_pts(W, D, z0, droop, phi1, side, n, spine_y=0.0):
    pts = []
    for i in range(n):
        f = i / (n - 1)
        ph = phi1 * f
        pts.append(V(side * (3.5 + W * math.sin(ph) ** 0.9), spine_y - D * (1 - math.cos(ph)) * 0.5 * (1 + 0.0), z0 - droop * math.sin(ph * 0.6) ** 1.2))
    return pts


@model("cage_thoracique_titan", BATAILLE, "Cage thoracique de titan (160 studs) : colonne, 10 paires de cotes dont plusieurs rompues, sternum, claviculess.", OS_PAL, cat="squelette_titan")
def m_cage(M, rng):
    st, ac = M.bm("Stone"), M.bm("Accent")
    nrb = 8
    H = 150
    sp = spine_pts(H + 10, 4, M.n(22, 8))
    # vertebres
    nv = M.n(15, 6)
    for i in range(nv):
        z = 4 + (H + 4) * i / (nv - 1)
        y = 4 * math.sin(math.pi * z / (H + 10))
        ico(st, rng, V(0, y, z), (5.2, 4.6, 4.0), 1, 0.08)
        cone(st, V(0, y + 3, z), V(0, y + 12, z - 5), 2.3, 5)
        for sx in (-1, 1):
            beam(st, rng, V(sx * 3, y + 1.5, z), V(sx * 9.5, y + 3.5, z + 1), 1.2, 1.0, c=0.3, rough=0.1, nseg=3)
    ids = list(range(nrb))
    broken = {2: 0.55, 3: 0.7, 5: 0.45, 6: 0.8}
    missing = {(1, 1), (4, -1), (7, 1)}
    for i in ids:
        f = i / (nrb - 1)
        z0 = 22 + f * 104
        W = 28 + 38 * math.sin(math.pi * (0.18 + 0.75 * f)) + 6
        D = 26 + 30 * math.sin(math.pi * (0.15 + 0.7 * f))
        for sd in (-1, 1):
            if (i, sd) in missing:
                continue
            ph1 = math.pi * 0.86
            frac = broken.get(i, 1.0) if (sd == (1 if i % 2 else -1) or i == 6) else 1.0
            nrr = M.n(14, 6)
            n_used = max(4, int(nrr * frac))
            pts = rib_pts(W, D, z0, 34 - 10 * f, ph1 * frac, sd, n_used, 4)
            r0 = 3.4 - 1.0 * f
            bone(st, rng, pts, r0, r0 * 0.7, 7, 1.5, 1.1, 0.0, brk1=(0.9 if frac < 1.0 else 0.0))
            if frac >= 1.0:
                # cartilage costal : lien vers le sternum
                pass
    # sternum
    pts = [V(0, 4 - 26 - 28 * math.sin(math.pi * 0.5) * 0.7 + 8 - 18, 12 + i * 11) for i in range(12)]
    pts = [V(0, -27 + 0.0, 14 + 11 * i) for i in range(11)]
    sweep(st, pts, lambda i, t: rrect(4.6 * (1.15 - 0.5 * t) * (1 + 0.15 * math.sin(t * 9)), 1.6, 0.35), up=(1, 0, 0), apex1=3.0)
    # clavicules
    for sd in (-1, 1):
        bone(st, rng, [V(sd * 5, -24, 126), V(sd * 25, -22, 132), V(sd * 48, -6, 128), V(sd * 62, 6, 126)], 1.9, 1.7, 8, 1.4, 1.5, 0.05)
    # omoplate tombee
    P = [[V(-9 + 18 * j / 4, 0, 40 * i / 5 * (1 - 0.5 * (j / 4)) + (0)) for j in range(5)] for i in range(6)]
    Th = [[0.5 + 1.2 * math.sin(math.pi * j / 4) * math.sin(math.pi * (i + 0.5) / 6) for j in range(5)] for i in range(6)]
    with M.xf(T((58, 26, 2), 70, 78, 0)):
        plate(st, P, Th, (0, 1, 0), V(0, 0, 15))
    # morceaux de cotes au sol
    for k in range(M.n(5, 2)):
        a = rng.uniform(0, TAU)
        c = V(math.cos(a) * 62, math.sin(a) * 50, 1.6)
        d = V(math.cos(a + 1.5), math.sin(a + 1.5), 0)
        bone(st, rng, [c, c + d * 12 + V(0, 0, 1), c + d * 26 + V(0, 0, 0.5)], 2.0, 1.5, 7, 1.0, 1.0, 0.0, brk1=0.8)
    mound(M, rng, "Rock", 36, 7, cx=0, cy=6, stones=10, stone_key="Rock")
    for _ in range(M.n(10, 3)):
        a = rng.uniform(0, TAU)
        patch(ac, rng, V(math.cos(a) * 26, 6 + math.sin(a) * 20, 6), V(0, 0, 1), V(1, 0, 0), rng.uniform(3, 6), off=0.4)


@model("colonne_vertebrale_titan", BATAILLE, "Colonne vertebrale de titan (190 studs) emergeant du sol en arc, vertebres a apophyses.", OS_PAL, cat="squelette_titan")
def m_colonne_vert(M, rng):
    st, ac = M.bm("Stone"), M.bm("Accent")
    nv = M.n(22, 8)
    pts = []
    for i in range(nv):
        t = i / (nv - 1)
        pts.append(V(lerp(-85, 90, t), 0.0, 10 + 42 * math.sin(math.pi * t) ** 0.9 - (i % 2) * 0.4))
    for i, p in enumerate(pts):
        t = i / (nv - 1)
        tn = (pts[min(i + 1, nv - 1)] - pts[max(i - 1, 0)]).normalized()
        r = 9.5 * (1 - 0.35 * t) * (1.1 if i % 2 else 1.0)
        ang = math.degrees(math.atan2(tn.z, tn.x))
        with M.xf(Matrix.Translation(p) @ Matrix.Rotation(math.radians(-ang), 4, "Y")):
            ico(st, rng, V(0, 0, 0), (r * 0.7, r, r * 0.85), 2, 0.1)
            band(st, V(-r * 0.7, 0, 0), V(r * 0.7, 0, 0), r * 0.88, 10, up=(0, 0, 1))
            cone(st, V(0, 0, r * 0.4), V(-r * 0.4, 0, r * 2.4), r * 0.35, 5)
            for sd in (-1, 1):
                beam(st, rng, V(0, sd * r * 0.6, 0), V(0, sd * r * 1.9, r * 0.35), r * 0.17, r * 0.14, c=0.3, rough=0.1, nseg=4)
        if i < nv - 1 and i % 2 == 0:
            ico(st, rng, p.lerp(pts[i + 1], 0.5) + V(0, 0, 0), (r * 0.3, r * 0.55, r * 0.5), 1, 0.15)
    ac_n = M.n(12, 4)
    for _ in range(ac_n):
        p = rng.choice(pts)
        patch(ac, rng, p + V(rng.uniform(-4, 4), rng.uniform(-6, 6), 6), V(0, 0, 1), V(1, 0, 0), rng.uniform(2, 5), off=0.5)
    mound(M, rng, "Rock", 22, 8, cx=-85, cy=0, stones=7, stone_key="Rock")
    mound(M, rng, "Rock", 22, 8, cx=90, cy=0, stones=7, stone_key="Rock")
    mound(M, rng, "Rock", 14, 5, cx=2, cy=8, stones=4, stone_key="Rock")


def finger(bm, rng, base, d, lens, r, curl, up=(0, 0, 1)):
    p = Vector(base)
    d = Vector(d).normalized()
    pts = [p]
    for L in lens:
        d = (d + Vector(up) * -curl).normalized()
        p = p + d * L
        pts.append(p)
    for i in range(len(pts) - 1):
        bone(bm, rng, [pts[i], pts[i + 1]], r * (1 - 0.15 * i), r * (1 - 0.15 * (i + 1)), 6, 1.5, 1.4, 0.0)
        knob(bm, rng, pts[i + 1], r * 1.25 * (1 - 0.12 * i), 1)


@model("bras_titan", BATAILLE + ["desert_rocheux"], "Bras de titan (240 studs) : humerus, cubitus, radius, main aux cinq doigts, gisant a demi enfoui.", OS_PAL, cat="squelette_titan")
def m_bras(M, rng):
    st, ac = M.bm("Stone"), M.bm("Accent")
    z = 7.0
    hum = [V(-110, 8, z + 4), V(-80, 4, z + 5), V(-50, 0, z + 3), V(-26, -3, z + 3)]
    bone(st, rng, hum, 8.5, 7.0, 10, 1.7, 1.6, 0.18)
    knob(st, rng, V(-112, 8, z + 4), 14, 3)
    knob(st, rng, V(-24, -3, z + 3), 11, 2)
    # avant-bras : cubitus + radius
    ulna = [V(-24, 5, z + 3), V(0, 7, z + 2.5), V(30, 4, z + 2.5), V(55, 0, z + 2)]
    radi = [V(-24, -9, z + 3), V(0, -9, z + 2.5), V(28, -10, z + 2.5), V(52, -6, z + 2)]
    bone(st, rng, ulna, 6.2, 4.4, 9, 1.8, 1.5, 0.2, brk1=0.0)
    bone(st, rng, radi, 4.2, 5.2, 9, 1.5, 1.7, 0.2)
    knob(st, rng, V(55, 0, z + 2), 8.5, 2)
    # carpe
    for i in range(M.n(6, 3)):
        a = i / 5 * 2.0
        ico(st, rng, V(62 + (i % 3) * 5, -9 + 4.4 * (i // 3) * 2 + (i % 2) * 2, z + 3), (4.6, 4.2, 3.4), 1, 0.2)
    # metacarpiens et doigts
    for k in range(5):
        y = -17 + k * 8.2
        base = V(65 + (2 - abs(k - 2)) * 0.5, y * 0.9, z + 2.8)
        d = V(1, (k - 2) * 0.13, 0)
        if k == 0:
            base = V(60, -19, z + 2.5)
            d = V(0.7, -0.7, 0)
        finger(st, rng, base, d, [19, 12, 10] if k else [14, 12], 2.3 if k else 2.7, 0.03 + 0.04 * (k % 2))
    # un doigt brise
    bone(st, rng, [V(88, 10, z + 5), V(96, 14, z + 3), V(104, 15, z + 1.5)], 1.7, 1.2, 6, 1.0, 1.0, 0.0, brk1=1.0)
    mound(M, rng, "Rock", 34, 6, cx=-100, cy=4, stones=8, stone_key="Rock")
    mound(M, rng, "Rock", 24, 4, cx=10, cy=-14, stones=6, stone_key="Rock")
    for _ in range(M.n(10, 3)):
        patch(ac, rng, V(rng.uniform(-110, 70), rng.uniform(-8, 12), z + 9), V(0, 0, 1), V(1, 0, 0), rng.uniform(2.5, 5), off=0.5)


@model("cote_titan_arc", BATAILLE, "Deux cotes de titan dressees en arc (120 studs), vertebres isolees, ossements epars.", OS_PAL, cat="squelette_titan")
def m_cote_arc(M, rng):
    st, ac = M.bm("Stone"), M.bm("Accent")
    for k, (y, z, bw, brk) in enumerate([(-14, 0, 1.0, 0.0), (14, 0, 0.85, 1.0)]):
        pts = []
        n = M.n(16, 8)
        for i in range(n):
            f = i / (n - 1) * (1 if not brk else 0.78)
            a = math.radians(14 + 150 * f)
            pts.append(V(-40 + 90 * (1 - math.cos(a)) * 0.5 * bw * 0 + (-40 * bw * math.cos(a)) + 0, y + 3 * math.sin(f * 4), 6 + 100 * bw * math.sin(a) ** 1.1))
        bone(st, rng, pts, 4.8 * bw, 2.9 * bw, 8, 1.7, 1.1, 0.06, brk1=brk * 1.1)
        knob(st, rng, pts[0], 7.5 * bw, 2)
        ico(st, rng, V(pts[0].x - 4, y, 5), (9, 8, 7), 1, 0.15)
    for k in range(M.n(5, 2)):
        a = rng.uniform(0, TAU)
        ico(st, rng, V(math.cos(a) * 48, math.sin(a) * 36, 2.0), (6, 5, 3.6), 1, 0.18, yaw=rng.uniform(0, 360))
    mound(M, rng, "Rock", 70, 6, cx=-3, cy=0, stones=9, stone_key="Rock")

# ----------------------------------------------------------------------------------------------
# Palissades, tranchees, chariots, banderoles
# ----------------------------------------------------------------------------------------------
BOIS_PAL = dict(Wood=(108, 80, 54), Accent=(160, 134, 88), Trim=(112, 116, 124), Rock=(104, 90, 70), Stone=(128, 122, 110))


def log_post(M, rng, x, y, h, r, lean=(0, 0), tip=True, broken=0.0, tilt_deg=0.0):
    """Pieu ecorce : tige conique, rainures d'ecorce, pointe taillee en biseau, cerclages de corde."""
    wd, ac = M.bm("Wood"), M.bm("Accent")
    nr = M.n(7, 4)
    n = M.n(8, 5)
    sd = rng.random() * 30
    base = V(x, y, -0.5)
    top = V(x + lean[0] * h, y + lean[1] * h, h)
    pts = [base.lerp(top, i / (nr - 1)) for i in range(nr)]
    jit = [rng.uniform(0, 1) for _ in range(n)]
    last = nr - 1

    def sec(i, t):
        rr_ = r * (1 - 0.18 * t) * (1 + 0.07 * fbm3(V(t * 6, x * 0.1, y * 0.1), sd, 2))
        out = []
        for k in range(n):
            th = k / n * TAU
            m = 1 + 0.09 * math.sin(th * 3 + 1.3 + t * 2) + 0.05 * (1 if k % 2 else -1)
            p = [rr_ * m * math.cos(th), rr_ * m * math.sin(th)]
            if broken and i >= last - 1:
                dz = broken * r * 3.2 * jit[k] * (1 if i == last else 0.25)
                out.append((p[0], p[1], dz))
            else:
                out.append((p[0], p[1]))
        return out
    sweep(wd, pts, sec, up=(0, 1, 0), apex1=(0 if broken else (r * 1.6 if tip else 0)), cap1=bool(broken))
    return pts


def lash(M, rng, p0, p1, r, turns=3):
    a, b = Vector(p0), Vector(p1)
    helix(M.bm("Accent"), a, b, r, 2, M.n(8, 5), amp=0.12, n=6, up=(0, 1, 0), rng=rng)


@model("palissade_droite", RUINES + BATAILLE, "Module de palissade de 40 studs : 11 pieux tailles, 2 lisses clouees, ligatures, pieds caillouteux.", BOIS_PAL, cat="palissade")
def m_palissade(M, rng):
    wd, tm = M.bm("Wood"), M.bm("Trim")
    N = 11
    H = 22
    for i in range(N):
        x = -20 + 40 * i / (N - 1) + rng.uniform(-0.6, 0.6)
        h = H * rng.uniform(0.9, 1.08)
        log_post(M, rng, x, rng.uniform(-0.5, 0.5), h, 1.7 * rng.uniform(0.9, 1.15), lean=(rng.uniform(-0.03, 0.03), 0))
    for z in (6.5, 15.0):
        beam(wd, rng, V(-21, 2.6, z), V(21, 2.6, z + 0.4), 1.2, 0.9, c=0.3, rough=0.06, nseg=M.n(18, 6))
        for i in range(N):
            x = -20 + 40 * i / (N - 1)
            nail(tm, V(x, 3.6, z + 0.2), V(0, 1, 0), 0.4, 0.5)
            lash(M, rng, V(x, 0, z - 1.3), V(x, 0, z + 1.3), 1.9)
    for sd in (-1, 1):  # contreforts obliques
        beam(wd, rng, V(sd * 12, 3.4, 15), V(sd * 12 + sd * 6, 11, 0), 1.0, 1.0, c=0.3, nseg=5)
    rubble(M, rng, "Rock", (0, 0), 20, 12, 0.8, 2.6)
    for i in range(M.n(6, 2)):
        ico(M.bm("Rock"), rng, V(rng.uniform(-22, 22), rng.uniform(-3, 4), 0.2), (2.8, 2.2, 1.0), 1, 0.2)


@model("palissade_brisee", RUINES + BATAILLE, "Palissade de 40 studs enfoncee : pieux couches, rompus a des hauteurs variees, lisse tombee.", BOIS_PAL, cat="palissade")
def m_palissade_brisee(M, rng):
    wd, tm = M.bm("Wood"), M.bm("Trim")
    N = 11
    for i in range(N):
        x = -20 + 40 * i / (N - 1) + rng.uniform(-0.7, 0.7)
        if i in (3, 4, 8):
            # pieu tombe
            a = rng.uniform(-30, 30)
            with M.xf(T((x + 3, rng.uniform(5, 12), 1.8), a, 82, 0)):
                log_post(M, rng, 0, 0, 20 * rng.uniform(0.7, 1.0), 1.7, tip=True, broken=0.7 if i == 4 else 0)
        else:
            h = rng.choice((22, 18, 9, 14, 23, 6)) if i not in (0, 10) else 22
            log_post(M, rng, x, rng.uniform(-0.5, 0.5), h, 1.7 * rng.uniform(0.9, 1.15), lean=(rng.uniform(-0.12, 0.12), rng.uniform(-0.05, 0.05)), broken=(1.0 if h < 20 else 0.0))
    beam(wd, rng, V(-21, 2.6, 6.5), V(-4, 2.6, 6.8), 1.2, 0.9, brk_b=1.0, nseg=M.n(10, 5))
    beam(wd, rng, V(9, 2.6, 15.0), V(21, 2.4, 14.8), 1.2, 0.9, brk_a=1.0, nseg=M.n(8, 4))
    with M.xf(T((-2, 9, 1.0), 12, 4, 0)):
        beam(wd, rng, V(-8, 0, 0), V(8, 0, 0), 1.2, 0.9, brk_a=1.0, brk_b=1.0, nseg=7)
    for i in range(M.n(8, 3)):
        x = rng.uniform(-22, 22)
        nail(tm, V(x, 2.6, 7.2), V(0, 1, 0), 0.4, 0.5)
    rubble(M, rng, "Rock", (0, 4), 22, 14, 0.8, 3.0)
    for i in range(M.n(8, 3)):  # eclats de bois
        a = rng.uniform(0, 360)
        beam(wd, rng, V(rng.uniform(-18, 18), rng.uniform(-3, 12), 0.5), V(rng.uniform(-18, 18), rng.uniform(-3, 12), 0.7), 0.3, 0.3, c=0.2, nseg=3)


@model("palissade_angle", RUINES + BATAILLE, "Angle de palissade a 90 degres, avec poteau d'angle haut et plateforme de guet effondree.", BOIS_PAL, cat="palissade")
def m_palissade_angle(M, rng):
    wd, tm = M.bm("Wood"), M.bm("Trim")
    H = 22
    for leg in (0, 1):
        with M.xf(T((0, 0, 0), 90 * leg)):
            for i in range(1, 7):
                x = 4 + 38 * i / 6
                log_post(M, rng, x - 4, 0, H * rng.uniform(0.88, 1.05), 1.7, lean=(0, rng.uniform(-0.03, 0.03)))
            for z in (6.5, 15):
                beam(wd, rng, V(0, 2.6, z), V(38, 2.6, z + 0.3), 1.2, 0.9, nseg=M.n(14, 5))
    log_post(M, rng, 0, 0, 36, 2.6, lean=(0.02, 0.02))
    # plateforme de guet
    for dx, dy in ((-3, -3), (6, -3), (-3, 6)):
        pass
    for i in range(6):
        with M.xf(T((0, 0, 0), 0)):
            if i in (1, 4):
                continue
            beam(wd, rng, V(-1, i * 1.5 + 0.5 - 3, 24 + (i % 2) * 0.1), V(9, i * 1.5 + 0.5 - 3, 24 + (i % 2) * 0.1), 0.9, 0.5, c=0.2, nseg=4)
    beam(wd, rng, V(-2, 7, 21), V(-2, 7, 36) + V(6, 3, 0), 0.8, 0.8, nseg=4)
    with M.xf(T((4, 8, 2.0), 30, 80, 0)):
        beam(wd, rng, V(0, 0, 0), V(9, 0, 0), 0.9, 0.5, brk_b=1.0, nseg=4)
    rubble(M, rng, "Rock", (8, 8), 24, 12, 0.8, 2.8)
    for i in range(M.n(5, 2)):
        nail(tm, V(rng.uniform(0, 30), 2.6, 7), V(0, 1, 0), 0.4, 0.5)


def sandbag(bm, rng, c, size, yaw):
    ico(bm, rng, c, (size * 1.0, size * 0.62, size * 0.42), 1, 0.13, yaw=yaw)


def trench_module(M, rng, corner=False, length=44):
    rk, wd, ac, tm = M.bm("Rock"), M.bm("Wood"), M.bm("Accent"), M.bm("Trim")
    nx, ny = M.n(30, 12), M.n(20, 10)
    seed = rng.random() * 50
    Wd = 17.0

    def hf(x, y):
        a = abs(y)
        bank = 6.8 * sstep(5.2, 8.5, a) * (1 - 0.65 * sstep(11, 17, a))
        n = fbm3(V(x * 0.08, y * 0.08, 0), seed, 3)
        z = bank + n * 1.1 * sstep(4.5, 8, a) + 0.25 * fbm3(V(x * 0.4, y * 0.4, 1), seed, 1)
        return max(z, 0.0) if a > 4.6 else n * 0.15
    G = [[None] * ny for _ in range(nx)]
    for i in range(nx):
        for j in range(ny):
            x = -length / 2 + length * i / (nx - 1)
            y = -Wd + 2 * Wd * j / (ny - 1)
            G[i][j] = rk.verts.new((x, y, hf(x, y)))
    grid_faces(rk, G, V(0, 0, 1))
    # fond de tranchee : caillebotis
    for i in range(M.n(14, 6)):
        x = -length / 2 + 1 + length * i / M.n(14, 6)
        beam(wd, rng, V(x, -3.6, 0.5), V(x, 3.6, 0.5), 1.3, 0.3, c=0.2, nseg=3)
    # parois : planches verticales soutenues par des poteaux
    for sd in (-1, 1):
        for i in range(M.n(11, 5)):
            x = -length / 2 + 2 + (length - 4) * i / (M.n(11, 5) - 1)
            h = rng.uniform(5.2, 7.0)
            tilt = rng.uniform(-4, 4)
            with M.xf(T((x, sd * 5.1, 0), 0, 0)):
                beam(wd, rng, V(0, 0, 0), V(0, sd * 0.4, h), 1.5, 0.4, up=(1, 0, 0), brk_b=(0.8 if rng.random() < 0.25 else 0), c=0.15, rough=0.06, nseg=4)
        for i in range(M.n(5, 3)):
            x = -length / 2 + 4 + (length - 8) * i / (M.n(5, 3) - 1)
            beam(wd, rng, V(x, sd * 4.6, 0), V(x, sd * 4.6, 7.6), 0.7, 0.7, c=0.3, nseg=3)
            beam(wd, rng, V(x, sd * 4.6, 7.0), V(x, sd * 7.5, 7.4), 0.5, 0.5, c=0.3, nseg=3)
        for z in (2.6, 5.2):
            beam(wd, rng, V(-length / 2 + 1, sd * 5.0, z), V(length / 2 - 1, sd * 5.0, z), 0.4, 0.5, c=0.2, nseg=M.n(10, 4), up=(0, 1, 0))
    # marche de tir + sacs de terre sur la berge ouest
    for i in range(M.n(14, 6)):
        x = -length / 2 + 2 + (length - 4) * i / (M.n(14, 6) - 1)
        sandbag(ac, rng, V(x, 7.8, 7.0 + (i % 2) * 0.6), 2.6, rng.uniform(-14, 14))
        if i % 3 != 2:
            sandbag(ac, rng, V(x + 0.8, 7.9, 9.2), 2.2, rng.uniform(-14, 14))
    for i in range(M.n(5, 2)):
        x = -length / 2 + 4 + (length - 8) * i / 4
        sandbag(ac, rng, V(x, -8.0, 7.2), 2.5, rng.uniform(-20, 20))
    # chevaux de frise sur la berge opposee
    for i in range(M.n(3, 2)):
        x = -length / 2 + 8 + (length - 16) * i / 2
        with M.xf(T((x, -11.5, 3.2), rng.uniform(-25, 25))):
            beam(wd, rng, V(-5, 0, 0), V(5, 0, 0), 0.8, 0.8, c=0.3, nseg=4)
            for k in range(M.n(5, 3)):
                cone(tm, V(-4 + 2 * k, 0, 0), V(-4 + 2 * k, 3.6, 3.4), 0.45, 4)
                cone(tm, V(-4 + 2 * k, 0, 0), V(-4 + 2 * k, -3.6, 3.4), 0.45, 4)
    rubble(M, rng, "Rock", (0, 0), 14, 9, 0.5, 1.5, zc=0.5)
    for _ in range(M.n(34, 10)):
        sd = rng.choice((-1, 1))
        x = rng.uniform(-length / 2 + 2, length / 2 - 2)
        y = sd * rng.uniform(8.5, 14)
        ico(rk, rng, V(x, y, hf(x, y) + 0.1), (rng.uniform(1.2, 3.2), rng.uniform(1.0, 2.6), rng.uniform(0.8, 1.8)), 1, 0.3, yaw=rng.uniform(0, 360))
    for _ in range(M.n(8, 3)):
        sd = rng.choice((-1, 1))
        x = rng.uniform(-length / 2 + 3, length / 2 - 3)
        y = sd * rng.uniform(7.5, 11)
        block(M.bm("Stone"), rng, V(x, y, hf(x, y) + 0.5), (rng.uniform(2.5, 4.5), rng.uniform(2, 3.5), rng.uniform(1.5, 2.5)), yaw=rng.uniform(0, 360), sub=msub(M) if False else 0, rough=0.08, chips=3)


@model("tranchee_droite", BATAILLE, "Module de tranchee de 44 studs (remblai de 7 studs), parois de planches, caillebotis, sacs, chevaux de frise.", BOIS_PAL, cat="tranchee", center=True)
def m_tranchee(M, rng):
    trench_module(M, rng)


@model("tranchee_effondree", BATAILLE, "Tranchee de 44 studs effondree : eboulis dans le fond, parois brisees, planches couchees.", BOIS_PAL, cat="tranchee", center=True)
def m_tranchee_eff(M, rng):
    trench_module(M, rng)
    rk, wd = M.bm("Rock"), M.bm("Wood")
    for _ in range(M.n(10, 4)):
        x = rng.uniform(-18, 18)
        mound(M, rng, "Rock", rng.uniform(3, 6), rng.uniform(2.5, 4.5), cx=x, cy=rng.uniform(-3, 3), stones=2, sub=2)
    for _ in range(M.n(6, 2)):
        with M.xf(T((rng.uniform(-16, 16), rng.uniform(-3, 3), 3.0), rng.uniform(0, 180), rng.uniform(-30, 30), rng.uniform(-30, 30))):
            beam(wd, rng, V(-4, 0, 0), V(4, 0, 0), 1.4, 0.4, brk_a=1.0, brk_b=1.0, nseg=4)


# ---------------------------------------------------------------- chariots


def wheel(M, rng, R, thick, spokes=10, missing=(), tyre_gap=None, hub=2.8):
    """Roue dans le plan XZ, axe Y."""
    wd, tm = M.bm("Wood"), M.bm("Trim")
    nr = M.n(36, 14)
    ring = [V(math.cos(k / nr * TAU) * R, 0, math.sin(k / nr * TAU) * R) for k in range(nr + 1)]
    sweep(wd, ring, lambda i, t: rrect(thick * 0.5, 1.5, 0.45), up=(0, 1, 0), cap0=False, cap1=False)
    # bandage de fer (interrompu)
    if tyre_gap is None:
        ring2 = ring
    else:
        a0, a1 = tyre_gap
        ring2 = [V(math.cos(math.radians(a)) * (R + 1.3), 0, math.sin(math.radians(a)) * (R + 1.3)) for a in [a1 + (360 - (a1 - a0)) * k / (nr - 1) for k in range(nr)]]
    sweep(tm, ring2, lambda i, t: rrect(thick * 0.5 + 0.25, 0.45, 0.2), up=(0, 1, 0), cap0=True, cap1=True)
    for k in range(spokes):
        if k in missing:
            continue
        a = k / spokes * TAU + 0.1
        d = V(math.cos(a), 0, math.sin(a))
        beam(wd, rng, d * hub * 0.8, d * (R - 0.8), 0.55, 0.8, up=(0, 1, 0), c=0.3, rough=0.05, nseg=4, brk_b=0.0)
    cyl(wd, V(0, -thick * 0.9, 0), V(0, thick * 0.9, 0), hub, hub, 10)
    band(tm, V(0, -thick * 0.95, 0), V(0, -thick * 0.45, 0), hub * 1.22, 10, up=(1, 0, 0))
    band(tm, V(0, thick * 0.45, 0), V(0, thick * 0.95, 0), hub * 1.22, 10, up=(1, 0, 0))
    cyl(tm, V(0, -thick * 1.0, 0), V(0, -thick * 1.4, 0), hub * 0.55, hub * 0.5, 8)


def cart_body(M, rng, L, W, torn=True, plank_gaps=(), cover=True):
    wd, tm, ac = M.bm("Wood"), M.bm("Trim"), M.bm("Accent")
    # plancher
    for i in range(M.n(9, 4)):
        y = -W + 2 * W * (i + 0.5) / M.n(9, 4)
        if i in plank_gaps:
            continue
        beam(wd, rng, V(-L, y, 0), V(L, y, 0), W / M.n(9, 4) * 0.92, 0.5, c=0.2, rough=0.05, nseg=M.n(7, 3))
    for x in (-L * 0.8, 0, L * 0.8):
        beam(wd, rng, V(x, -W - 0.4, -1.3), V(x, W + 0.4, -1.3), 0.9, 0.8, up=(1, 0, 0), c=0.3, nseg=4)
    # ridelles
    for sd in (-1, 1):
        for z in (1.8, 4.0):
            beam(wd, rng, V(-L, sd * W, z), V(L * (1 if (sd > 0 or z < 3) else 0.35), sd * W, z), 0.5, 0.9, up=(0, 1, 0), c=0.25, nseg=M.n(8, 4),
                 brk_b=(1.0 if (sd < 0 and z > 3) else 0.0))
        for k in range(M.n(6, 3)):
            x = -L + 2 * L * k / (M.n(6, 3) - 1)
            beam(wd, rng, V(x, sd * W, 0), V(x, sd * W, 5.2 if not (sd < 0 and k > 3) else 3.0), 0.7, 0.8, c=0.3, nseg=3, brk_b=(1.0 if (sd < 0 and k > 3) else 0))
            nail(tm, V(x, sd * (W + 0.9), 4.0), V(0, sd, 0), 0.35, 0.4)
    # arceaux de la bache + toile dechiree
    for k in range(3):
        x = -L * 0.6 + k * L * 0.6
        pts = [V(x, -W, 4.5)] + [V(x, W * math.cos(a), 4.5 + 7.5 * math.sin(a)) for a in [math.radians(180 - 180 * i / 10) for i in range(1, 10)]] + [V(x, W, 4.5)]
        if k == 1:
            pts = pts[:6]
        bone_ = sweep(wd, pts, lambda i, t: circ(0.55, 6), up=(1, 0, 0), cap0=True, cap1=True)
    if cover:
        cloth(ac, rng, V(-L * 0.6, -W * 0.96, 5.5), V(1, 0, 0), V(0, 0.55, 0.9), L * 1.25, W * 1.9, M.n(14, 6), M.n(10, 5), wave=0.7, tear=2.4, holes=3, seed=2, thick=0.18)


@model("chariot_guerre_brise", BATAILLE + ["steppe"], "Chariot de guerre de 40 studs : essieu rompu, roue manquante, bache dechiree, timon casse, fleches fichees.", BOIS_PAL, cat="chariot", center=True)
def m_chariot(M, rng):
    wd, tm, ac = M.bm("Wood"), M.bm("Trim"), M.bm("Accent")
    L, W, R = 13.5, 6.8, 7.2
    with M.xf(T((0, 0, 7.6), 0, 6.0, 0)):
        cart_body(M, rng, L, W, plank_gaps=(3,))
    # essieu et roue gauche (cote +y) restante ; l'autre est manquante
    beam(wd, rng, V(-1.0, -W - 2.5, 7.0 - 1.4), V(-1.0, W + 6, 7.0 - 1.4), 1.0, 1.0, c=0.3, brk_a=1.0, nseg=6)
    with M.xf(T((-1, W + 5, 7.2), 0, 0, 0)):
        wheel(M, rng, R, 1.8, 10, missing=(2, 7), tyre_gap=(40, 115))
    # roue tombee a plat
    with M.xf(T((16, -16, 1.2), 25, 90, 0) @ Matrix.Rotation(math.radians(8), 4, "X")):
        wheel(M, rng, R, 1.8, 10, missing=(1,), tyre_gap=None)
    # timon brise
    beam(wd, rng, V(L, 0, 5.5), V(L + 20, 0.5, 1.4), 1.0, 1.1, brk_b=1.0, nseg=6)
    beam(wd, rng, V(L + 11, 0.5, 3.0), V(L + 15, 7.0, 0.9), 0.5, 0.5, brk_b=1.0, nseg=3)
    for i in range(M.n(5, 2)):  # fleches fichees
        a = V(rng.uniform(-10, 10), W + 0.8, rng.uniform(3, 7))
        with M.xf(T(a, rng.uniform(80, 100), rng.uniform(-60, -30), 0)):
            beam(wd, rng, V(0, 0, 0), V(0, 0, 11), 0.14, 0.14, c=0.3, nseg=3)
            cone(tm, V(0, 0, 0), V(0, 0, -1.2), 0.35, 4)
            cloth(ac, rng, V(0, -0.1, 8), V(0, 0, 0), V(0, 0, 1), 0.0, 0.0, 1, 1, holes=0) if False else None
    ico(ac, rng, V(4, 0, 4.3), (2.8, 2.2, 1.4), 1, 0.2)
    rubble(M, rng, "Rock", (0, 0), 16, 8, 0.5, 1.6)
    mound(M, rng, "Rock", 9, 2.4, cx=14, cy=-14, stones=2, sub=2)


@model("chariot_renverse", BATAILLE + ["steppe"], "Chariot de guerre de 36 studs renverse sur le flanc : roues en l'air, caisse eventree, chargement epars.", BOIS_PAL, cat="chariot", center=True)
def m_chariot_renv(M, rng):
    wd, tm, ac = M.bm("Wood"), M.bm("Trim"), M.bm("Accent")
    L, W, R = 13.5, 6.8, 7.2
    with M.xf(T((0, 0, 0), 0, 0, 0) @ Matrix.Translation((0, 0, W + 1.5)) @ Matrix.Rotation(math.radians(-82), 4, "X") @ Matrix.Rotation(math.radians(3), 4, "Y")):
        cart_body(M, rng, L, W, plank_gaps=(2, 5), cover=False)
    # roues dressees (axe sensiblement vertical)
    for sd, sp in ((1, (3,)), (-1, (0, 6))):
        pass
    with M.xf(T((0, W + 3, 11.5), 0, 0, 0) @ Matrix.Rotation(math.radians(82), 4, "X")):
        pass
    for sx, miss in ((-5, (1, 5)), (6, (3,))):
        with M.xf(T((sx, -7.5, 8.2), rng.uniform(-8, 8), 0, 0) @ Matrix.Rotation(math.radians(-80), 4, "X") @ Matrix.Rotation(math.radians(rng.uniform(0, 36)), 4, "Y")):
            wheel(M, rng, R, 1.8, 10, missing=miss, tyre_gap=(30, 90) if sx < 0 else None)
    beam(wd, rng, V(-4, -4, 7.8), V(4, -4, 7.8), 0.9, 0.9, brk_a=1.0, brk_b=1.0, nseg=4)
    with M.xf(T((L + 2, 6, 1.0), -20, 85, 0)):
        beam(wd, rng, V(0, 0, 0), V(18, 0, 0), 1.0, 1.1, brk_b=1.0, nseg=6)
    for i in range(M.n(5, 2)):  # tonneaux et sacs
        a = rng.uniform(0, TAU)
        c = V(-12 + math.cos(a) * 9, 10 + math.sin(a) * 6, 2.3)
        with M.xf(T(c, rng.uniform(0, 360), 90 if i % 2 else 0, 0)):
            sweep(wd, [V(0, 0, -2.3), V(0, 0, -1.2), V(0, 0, 0), V(0, 0, 1.2), V(0, 0, 2.3)], lambda ii, t: circ(1.5 + 0.55 * math.sin(math.pi * t), 9), up=(1, 0, 0))
            band(tm, V(0, 0, -1.6), V(0, 0, -1.2), 2.05, 9)
            band(tm, V(0, 0, 1.2), V(0, 0, 1.6), 2.05, 9)
    for i in range(M.n(4, 2)):
        sandbag(ac, rng, V(rng.uniform(-18, 4), rng.uniform(8, 16), 1.5), 3.0, rng.uniform(0, 180))
    cloth(ac, rng, V(-12, 2, 2.0), V(1, 0, 0), V(0, 1, 0.1), 18, 9, M.n(12, 6), M.n(8, 4), wave=0.4, tear=2.2, holes=2, seed=7, thick=0.2)
    rubble(M, rng, "Rock", (0, 4), 20, 8, 0.5, 1.6)


# ---------------------------------------------------------------- banderoles


def banner_pole(M, rng, H, lean, yaw, flag=True, cw=26, ch=34, seed=4, double=False):
    wd, tm, ac, gl = M.bm("Wood"), M.bm("Trim"), M.bm("Accent"), M.bm("Glow")
    with M.xf(T((0, 0, 0), yaw + 90, lean)):
        shaft(wd, rng, V(0, 0, -2), V(0, 0, H), 1.45, 1.1, n=8, nr=M.n(16), bow=0.7, bowdir=(1, 0, 0))
        for z in (H * 0.35, H * 0.7, H - 2):
            band(tm, V(0, 0, z), V(0, 0, z + 1.4), 1.9, 9)
        cone(tm, V(0, 0, H + 1), V(0, 0, H + 12), 1.3, 6)
        ico(tm, rng, V(0, 0, H + 0.4), (2.2, 2.2, 1.7), 1, 0.08)
        top = H - 6
        beam(wd, rng, V(-0.5, -cw * 0.55, top), V(-0.5, cw * 0.55, top), 0.6, 0.6, c=0.3, nseg=5, brk_b=(1.0 if flag else 0.0))
        if flag:
            cloth(ac, rng, V(0.4, -cw * 0.5, top - ch), V(0, 1, 0), V(0, 0, 1), cw, ch - 0.6, M.n(16, 7), M.n(22, 8), wave=1.5, tear=4.0, holes=4, seed=seed, thick=0.22)
            # emblème : chevron et rune
            for k in range(3):
                z = top - ch * 0.22 - k * 3.2
                quad(gl, [V(0.8, -cw * 0.3, z), V(0.8, 0, z - 4.6), V(0.8, cw * 0.3, z), V(0.8, cw * 0.3, z + 1.2), V(0.8, 0, z - 3.4), V(0.8, -cw * 0.3, z + 1.2)][:4], two=True) if False else None
            rune_glyph(gl, rng, V(0.9, -2.0, top - ch * 0.55), V(0, 1, 0), V(0, 0, 1), V(1, 0, 0), 4.0, 8.0, 0.4, 0.1)
            for k in range(M.n(6, 3)):
                y = -cw * 0.5 + (k + 0.5) * cw / M.n(6, 3)
                helix(ac, V(0.2, y, top - 0.5), V(0.2, y + 0.4, top - 4.5 - rng.uniform(0, 2)), 0.28, 2, 5, amp=0.2, n=5, up=(1, 0, 0), rng=rng)
        for k in range(2):
            ico(tm, rng, V(0, (-1 if k == 0 else 1) * cw * 0.57, top), (0.9, 0.9, 0.9), 1, 0.05)


@model("banniere_dechiree", BATAILLE + RUINES, "Banniere de 70 studs plantee de guingois, toile dechiree et trouee, rune, franges, pointe de fer.", BOIS_PAL, cat="banniere", center=True)
def m_banniere(M, rng):
    banner_pole(M, rng, 70, 8, 20)
    mound(M, rng, "Rock", 7, 3, stones=6, sub=2)
    for _ in range(M.n(3, 1)):
        pass


@model("banniere_double_dechiree", BATAILLE, "Deux hampes de banniere (80 et 60 studs) pieds a pied, l'une a terre, toiles en lambeaux.", BOIS_PAL, cat="banniere", center=True)
def m_banniere_double(M, rng):
    banner_pole(M, rng, 80, -6, 10, seed=9, cw=30, ch=38)
    with M.xf(T((14, 0, 0), 0, 0, 0)):
        banner_pole(M, rng, 60, 18, 190, seed=11, cw=22, ch=26)
    mound(M, rng, "Rock", 10, 3.0, cx=7, stones=7, sub=2)

# ----------------------------------------------------------------------------------------------
# Armures geantes, machines de siege, cairns
# ----------------------------------------------------------------------------------------------
ARM_PAL = dict(Trim=(118, 124, 134), Stone=(96, 100, 110), Accent=(142, 84, 50), Rock=(36, 32, 34), Wood=(100, 74, 50), Glow=(104, 214, 196), Wall=(88, 92, 102))


def dome_shell(M, rng, c, R, scale, zcut, key="Trim", dark="Rock", fn=None, sub=3, xf=None):
    """Coque ouverte vers le bas (z < zcut supprime) + coque interieure sombre (on voit l'interieur creux)."""
    tb = ico_tb(rng, (0, 0, 0), (R * scale[0], R * scale[1], R * scale[2]), sub, 0.03, 1.4, fn)
    crack_tb(tb, rng, 2, R * 0.5, R * 0.02, R * 0.03)
    dead = [f for f in tb.faces if all(v.co.z < zcut for v in f.verts)]
    bmesh.ops.delete(tb, geom=dead, context="FACES")
    tb.verts.ensure_lookup_table()
    inner = bmesh.new()
    vm = {v: inner.verts.new(v.co * 0.93) for v in tb.verts}
    for f in tb.faces:
        try:
            inner.faces.new([vm[v] for v in reversed(f.verts)])
        except ValueError:
            pass
    m = xf if xf is not None else Matrix.Translation(c)
    bmesh.ops.transform(tb, matrix=m, verts=tb.verts)
    bmesh.ops.transform(inner, matrix=m, verts=inner.verts)
    merge(M.bm(key), tb)
    merge(M.bm(dark), inner)


def helmet(M, rng, R, xf, plume=True, nrivets=22):
    """Heaume : calotte, visiere a fentes, gorgerin, crete, rivets. Repere local : face vers -Y, base z=0."""
    tm, ro, ac, gl = M.bm("Trim"), M.bm("Rock"), M.bm("Accent"), M.bm("Glow")

    def hf(d):
        k = 1.0
        k += 0.06 * sstep(0.2, 0.8, -d.y) * sstep(-0.1, 0.3, d.z)
        k -= 0.2 * sstep(0.1, 0.9, -d.y) * sstep(0.15, -0.05, abs(d.z + 0.1) - 0.1) * 0.0
        slit = sstep(0.22, 0.12, abs(d.z - 0.06)) * sstep(0.45, 0.75, -d.y)
        return k - 0.07 * slit
    with M.xf(xf):
        dome_shell(M, rng, (0, 0, 0), R, (0.9, 1.0, 1.05), R * 0.05, fn=hf, sub=4 if M.q > 0.8 else 3, xf=Matrix.Translation((0, 0, R * 0.12)))
        # fentes de visiere : bandes sombres
        for k in range(3):
            z = R * (0.15 + 0.13 * k)
            quad(ro, [V(-R * 0.5, -R * 0.93 + abs(k - 1) * 0.0, z), V(R * 0.5, -R * 0.93, z), V(R * 0.5, -R * 0.93, z + R * 0.06), V(-R * 0.5, -R * 0.93, z + R * 0.06)], two=True)
        # arete de visiere et bandeaux de renfort
        ring = [V(math.sin(a) * R * 0.91, -math.cos(a) * R * 0.99, R * (0.56 + 0.0 * a)) for a in [(-1 + 2 * i / 14) * 1.35 for i in range(15)]]
        sweep(tm, ring, lambda i, t: rrect(R * 0.05, R * 0.03, 0.3), up=(0, 0, 1), cap0=True, cap1=True)
        # crete en arete
        n = M.n(16, 7)
        pts = [V(0, -R * 0.55 * math.cos(math.pi * (i / (n - 1) * 0.9 + 0.05)) + 0.0, R * (0.13 + 1.07 * math.sin(math.pi * (i / (n - 1) * 0.9 + 0.05)))) for i in range(n)]
        pts = [V(0, R * 0.85 * math.cos(math.pi * (0.06 + 0.88 * i / (n - 1))), R * 0.12 + R * 1.12 * math.sin(math.pi * (0.06 + 0.88 * i / (n - 1)))) for i in range(n)]
        sweep(tm, pts, lambda i, t: rrect(R * 0.045, R * 0.09 * (1 - 0.2 * abs(2 * t - 1)), 0.4), up=(1, 0, 0))
        # rivets sur les bandeaux
        for k in range(M.n(nrivets, 8)):
            a = (-1 + 2 * k / (M.n(nrivets, 8) - 1)) * 1.35
            p = V(math.sin(a) * R * 0.9, -math.cos(a) * R * 0.98, R * 0.57)
            nail(tm, p, V(math.sin(a), -math.cos(a), 0.3), R * 0.018, R * 0.025)
        # joues
        for sx in (-1, 1):
            tbp = ico_tb(rng, (0, 0, 0), (R * 0.07, R * 0.42, R * 0.4), 2, 0.05, 1.4, None, T((sx * R * 0.9, -R * 0.18, R * 0.35), 0, 0, 0))
            merge(tm, tbp)
        # gorgerin
        pts = [V(0, 0, R * 0.12 - i * R * 0.07) for i in range(4)]
        for i in range(M.n(4, 2)):
            ico(tm, rng, V(0, 0, R * (0.2 - 0.07 * i)), (R * (0.9 - 0.03 * i), R * (0.98 - 0.03 * i), R * 0.07), 2, 0.03)
        # plumet dechire
        if plume:
            cloth(ac, rng, V(0, -R * 0.1, R * 1.1), V(0, 1, 0), V(0, 0, 1), R * 0.9, R * 0.6, M.n(10, 5), M.n(9, 5), wave=R * 0.06, tear=2.5, holes=2, seed=2, thick=R * 0.01)
        # rune lumineuse au front
        rune_glyph(gl, rng, V(-R * 0.08, -R * 0.99, R * 0.68), V(1, 0, 0), V(0, 0, 1), V(0, -1, 0), R * 0.16, R * 0.18, R * 0.018, R * 0.01)


@model("casque_geant", BATAILLE, "Heaume geant de 90 studs couche sur le flanc : visiere a fentes, crete, rivets, gorgerin, plumet dechire, bosses.", ARM_PAL, cat="armure_geante", center=True)
def m_casque(M, rng):
    helmet(M, rng, 44, T((0, 0, 3), -28, 0, 0))
    mound(M, rng, "Rock", 42, 5, cx=0, cy=4, stones=6, sub=2)


def plate_ico(M, rng, c, r, yaw=0.0, tilt=0.0, roll=0.0, rivets=0, key="Trim", fn=None, sub=2, rim=True):
    tm = M.bm(key)
    tb = ico_tb(rng, c, r, sub, 0.035, 1.4, fn, T(c, yaw, tilt, roll))
    crack_tb(tb, rng, 1, max(r) * 0.5, max(r) * 0.02, max(r) * 0.03)
    merge(tm, tb)
    for k in range(M.n(rivets, 0)):
        a = k / max(rivets, 1) * TAU
        p = T(c, yaw, tilt, roll) @ V(math.cos(a) * r[0] * 0.8, r[1] * 0.0, math.sin(a) * r[2] * 0.8)


@model("armure_geante_agenouillee", BATAILLE + ["desert_rocheux"], "Armure geante vide agenouillee (140 studs) : plastron, epaulieres, tassettes, cnemides, heaume pose, epee plantee entre les mains.", ARM_PAL, cat="armure_geante", center=True)
def m_armure_vide(M, rng):
    tm, ac, st, wd = M.bm("Trim"), M.bm("Accent"), M.bm("Stone"), M.bm("Wood")
    # jambes : genou au sol et pied en avant
    def thigh(sx, fwd):
        a = V(sx * 17, 10, 52)
        b = V(sx * 17, -26 * fwd, 30 + (0 if fwd else -26))
        return a, b
    # genou droit au sol, gauche leve
    # cuisses
    for sx, kneel in ((1, True), (-1, False)):
        hip = V(sx * 16, 26, 56)
        knee = V(sx * 18, -22, 7) if kneel else V(sx * 18, -22, 40)
        ankle = V(sx * 18, 30, 5) if kneel else V(sx * 19, -30, 6)
        for a, b, r0, r1 in ((hip, knee, 17, 13), (knee, ankle, 12, 9)):
            n = M.n(6, 4)
            pts = [a.lerp(b, i / (n - 1)) for i in range(n)]
            sweep(tm, pts, lambda i, t, r0=r0, r1=r1: ell(lerp(r0, r1, t) * (1 + 0.12 * math.sin(math.pi * t)), lerp(r0, r1, t) * 0.9, 12, 0.0, lambda th: 1 + 0.05 * math.sin(4 * th)),
                  up=(1, 0, 0))
        # genouillere
        ico(tm, rng, knee + V(0, -8, 0), (11, 8, 11), 2, 0.06)
        cone(tm, knee + V(0, -12, 0), knee + V(0, -20, 0), 3.4, 6)
        # solleret
        ico(tm, rng, ankle + V(0, -4 if not kneel else 4, 0), (9, 19, 6), 2, 0.07)
        band(tm, V(ankle.x - 6, ankle.y - 4, ankle.z + 8), V(ankle.x + 6, ankle.y - 4, ankle.z + 8), 5, 8, up=(0, 1, 0)) if False else None
    # tassettes (lames de ceinture)
    for i in range(M.n(5, 3)):
        ico(tm, rng, V(0, 26 - i * 0.5, 62 - i * 3.5), (30 - i * 1.0, 19, 3.6), 2, 0.04)
    # plastron avec arete mediane
    def cfn(d):
        return 1.0 + 0.1 * sstep(0.5, 1.0, -d.y) * sstep(0.35, 0.0, abs(d.x)) * 2.5 - 0.1 * sstep(0.4, 1.0, d.y)
    plate_ico(M, rng, V(0, 26, 92), (31, 21, 30), 0, 6, 0, fn=cfn, sub=3 if M.q > 0.8 else 2)
    plate_ico(M, rng, V(0, 26, 75), (27, 19, 14), 0, 4, 0, sub=2)
    band(tm, V(-28, 4, 66), V(28, 4, 66), 5.5, 8, up=(0, 1, 0)) if False else None
    # dos, trou de lance dans le plastron : disque sombre
    ro = M.bm("Rock")
    quad(ro, [V(-4, 4.2, 98), V(5, 4.0, 102), V(4, 4.0, 91), V(-3, 4.1, 90)], two=True)
    # epaulieres
    for sx in (-1, 1):
        ico(tm, rng, V(sx * 38, 26, 112), (17, 15, 10), 2, 0.05, tilt=8)
        for k in range(M.n(3, 2)):
            ico(tm, rng, V(sx * (40 + k * 2.0), 26, 108 - k * 4), (16 - k, 14, 3.5), 2, 0.04)
        # bras vers l'epee
        pts = [V(sx * 40, 26, 100), V(sx * 30, 8, 82), V(sx * 14, -12, 70)]
        sweep(tm, pts, lambda i, t: ell(10 - 3 * t, 9 - 2 * t, 10), up=(0, 0, 1))
        ico(tm, rng, V(sx * 11, -14, 68), (9, 9, 9), 2, 0.1)
    # heaume pose devant
    helmet(M, rng, 17, T((0, -50, 0), 160, 0, 0), plume=False, nrivets=12) if False else None
    helmet(M, rng, 18, T((46, -40, 0), -40, 0, 14), plume=True, nrivets=14)
    # epee plantee devant
    with M.xf(T((0, -16, 0), 0, 0, 0) @ Matrix.Translation((0, 0, 0)) @ Matrix.Rotation(math.radians(180), 4, "X") @ Matrix.Translation((0, 0, 0)) @ Matrix.Identity(4)):
        pass
    with M.xf(T((0, -16, 62), 0, 0, 0) @ Matrix.Rotation(math.radians(180), 4, "X") @ Matrix.Scale(0.62, 4)):
        build_sword(M, rng, L=95, W=5.0, TH=1.2, G=34, GW=14, nrust=6, nrunes=3, nchips=5)
    # cape en lambeaux
    cloth(ac, rng, V(-26, 44, 12), V(1, 0, 0), V(0, -0.1, 1), 52, 84, M.n(14, 6), M.n(14, 6), wave=1.8, tear=4.5, holes=3, seed=6, thick=0.4)
    mound(M, rng, "Stone", 44, 4.0, cx=0, cy=2, stones=7, sub=2)


# ---------------------------------------------------------------- machines de siege


@model("catapulte_ruinee", BATAILLE + ["steppe"], "Catapulte a torsion en ruine (65 studs) : cadre, treuil, bras rompu, godet, cordages, pierres de jet, roue manquante.", BOIS_PAL, cat="siege", center=True)
def m_catapulte(M, rng):
    wd, tm, ac, rk = M.bm("Wood"), M.bm("Trim"), M.bm("Accent"), M.bm("Rock")
    z0 = 8.0
    for sd in (-1, 1):
        beam(wd, rng, V(-30, sd * 13, z0), V(32, sd * 13, z0), 2.6, 2.6, c=0.3, rough=0.05, nseg=M.n(14, 5), brk_b=(0.0 if sd > 0 else 1.0))
    for x in (-24, -6, 14, 28):
        beam(wd, rng, V(x, -14.5, z0 + 0.3), V(x, 14.5, z0 + 0.3), 1.8, 2.2, up=(1, 0, 0), c=0.3, nseg=5)
    # montants avant (A) et axe de torsion
    for sd in (-1, 1):
        beam(wd, rng, V(2, sd * 13, z0), V(8, sd * 13, z0 + 32), 2.0, 2.0, c=0.3, nseg=6, brk_b=(0.0 if sd > 0 else 0.0))
        beam(wd, rng, V(14, sd * 13, z0), V(8, sd * 13, z0 + 32), 2.0, 2.0, c=0.3, nseg=6)
        for k in range(M.n(5, 3)):
            nail(tm, V(7 + 0, sd * 15.3, z0 + 6 + k * 5), V(0, sd, 0), 0.5, 0.6)
    beam(wd, rng, V(8, -14.5, z0 + 32), V(8, 14.5, z0 + 32), 1.6, 1.6, up=(1, 0, 0), nseg=5)
    # faisceaux de cordes de torsion
    for sd in (-1, 1):
        for z in (z0 + 14, z0 + 20):
            cyl(wd, V(6, sd * 13, z), V(6, sd * 8.5, z), 3.0, 3.0, 8)
            helix(ac, V(6, sd * 12.8, z), V(6, sd * 8.6, z), 3.3, 5, M.n(14, 6), amp=0.15, n=9, up=(0, 0, 1), rng=rng)
    # bras de jet : couche, rompu, avec godet
    arm = [V(8, 0, z0 + 20), V(-6, 0, z0 + 24), V(-18, 0, z0 + 22.5), V(-30, 0, z0 + 17)]
    sweep(wd, arm, lambda i, t: rrect(1.7 * (1 - 0.2 * t), 2.2 * (1 - 0.3 * t), 0.3), up=(0, 1, 0))
    ico(tm, rng, V(8, 0, z0 + 20), (3.2, 3.8, 3.2), 1, 0.05)
    sweep(wd, [V(8, 0, z0 + 20), V(22, 0, z0 + 34), V(36, 0, z0 + 52), V(41, 0, z0 + 66)], lambda i, t: rrect(1.7 * (1 - 0.35 * t) + 0.1, 2.2 * (1 - 0.4 * t) + 0.1, 0.3), up=(0, 1, 0), brk1=0) if False else None
    arm2 = [V(8, 0, z0 + 20), V(22, 0, z0 + 33), V(34, 0, z0 + 46)]
    beam(wd, rng, arm2[0], arm2[2], 1.7, 2.2, up=(0, 1, 0), brk_b=1.0, c=0.3, nseg=6)
    # godet
    with M.xf(T((-30, 0, z0 + 17), 0, 0, 0)):
        sweep(wd, [V(0, 0, 0), V(0, 0, -1.6), V(0, 0, -3.2)], lambda i, t: circ(5.5 * (1 - 0.4 * t) + 0.4, 10), up=(1, 0, 0), cap1=True)
        band(tm, V(0, 0, 0), V(0, 0, 1.6), 5.9, 10)
        for k in range(M.n(5, 3)):
            a = k / 5 * TAU
            beam(wd, rng, V(math.cos(a) * 5.5, math.sin(a) * 5.5, 0), V(math.cos(a) * 6.4, math.sin(a) * 6.4, 5), 0.45, 0.45, nseg=3, c=0.3)
    # treuil et cremaillere
    cyl(wd, V(-24, -11, z0 + 6), V(-24, 11, z0 + 6), 3.4, 3.4, 10)
    band(tm, V(-24, -11, z0 + 6), V(-24, -9.5, z0 + 6), 4.0, 10, up=(0, 1, 0))
    for k in range(M.n(10, 5)):
        a = k / 10 * TAU
        cone(tm, V(-24, -10.8, z0 + 6) + V(math.cos(a) * 3.8, 0, math.sin(a) * 3.8), V(-24, -10.8, z0 + 6) + V(math.cos(a) * 5.2, 0, math.sin(a) * 5.2), 0.5, 4)
    helix(ac, V(-24, -8, z0 + 6), V(-24, 8, z0 + 6), 3.6, 12, M.n(30, 10), amp=0.18, n=9, up=(0, 0, 1), rng=rng)
    for sd in (-1, 1):
        beam(wd, rng, V(-24, sd * 11.5, z0 + 0.5), V(-24, sd * 11.5, z0 + 6.8), 1.2, 1.2, nseg=3, c=0.3)
    # cordage pendant
    cloth(ac, rng, V(-24, -1.5, z0 - 5), V(0, 1, 0), V(0.1, 0, 1), 3.0, 22, 3, 12, wave=0.8, tear=2.4, holes=0, seed=3, thick=0.5)
    # roues : une en place, une couchee, une manquante
    with M.xf(T((20, 15.2, 6.2), 0, 0, 0)):
        wheel(M, rng, 7.4, 2.2, 8, missing=(2,), tyre_gap=(30, 120))
    with M.xf(T((-18, -26, 2.4), 35, 88, 0)):
        wheel(M, rng, 7.4, 2.2, 8, missing=(5, 6), tyre_gap=None)
    for sd, x in ((1, -22),):
        pass
    # pierres de jet
    for i in range(M.n(5, 2)):
        a = rng.uniform(0, TAU)
        r = rng.uniform(5.5, 8.5)
        block(rk, rng, V(-46 + math.cos(a) * 4 * i, -20 + i * 7, r * 0.55), (r * 1.4, r * 1.4, r * 1.1), yaw=rng.uniform(0, 360), sub=1, rough=0.1, chips=4, rnd=3.0)
    rubble(M, rng, "Rock", (0, 0), 38, 10, 0.8, 2.6)
    beam(wd, rng, V(-12, 18, 1.2), V(8, 24, 1.4), 1.4, 1.4, brk_a=1.0, brk_b=1.0, nseg=5)


@model("belier_ruine", BATAILLE, "Bélier de siege sous mantelet (60 studs) : toit de planches troue, tronc cercle, tete de fer en museau, chaines, roues.", BOIS_PAL, cat="siege", center=True)
def m_belier(M, rng):
    wd, tm, ac, rk = M.bm("Wood"), M.bm("Trim"), M.bm("Accent"), M.bm("Rock")
    z0 = 5.0
    L, W = 28, 11
    for sd in (-1, 1):
        beam(wd, rng, V(-L, sd * W, z0), V(L, sd * W, z0), 1.6, 1.6, c=0.3, nseg=M.n(10, 4))
        for x in (-L + 1, -L / 3, L / 3, L - 1):
            beam(wd, rng, V(x, sd * W, z0), V(x, sd * (W - 1.2), z0 + 15.5), 1.3, 1.3, c=0.3, nseg=4, brk_b=(1.0 if (sd < 0 and x > 10) else 0.0))
    for x in (-L + 1, -L / 3, L / 3):
        beam(wd, rng, V(x, -W + 1.2, z0 + 15.5), V(x, 0, z0 + 21.5), 1.2, 1.2, c=0.3, nseg=4)
        beam(wd, rng, V(x, W - 1.2, z0 + 15.5), V(x, 0, z0 + 21.5), 1.2, 1.2, c=0.3, nseg=4)
    beam(wd, rng, V(-L, 0, z0 + 21.5), V(L * 0.55, 0, z0 + 21.5), 1.3, 1.3, up=(0, 1, 0), c=0.3, nseg=M.n(10, 4))
    # planches du toit (plusieurs manquantes)
    npl = M.n(16, 6)
    for sd in (-1, 1):
        for i in range(npl):
            if (sd, i) in ((1, 3), (1, 4), (-1, 9), (1, 10), (1, 13)) and rng.random() < 1.1:
                continue
            x = -L + 2 * L * (i + 0.5) / npl
            beam(wd, rng, V(x, sd * (W + 1.8), z0 + 14.5), V(x + rng.uniform(-0.2, 0.2), 0.2 * sd, z0 + 22.4), 1.5, 0.5, up=(1, 0, 0) if False else (0, 0, 1), c=0.2, rough=0.04, nseg=4,
                 brk_b=(1.0 if rng.random() < 0.12 else 0.0))
    for i in range(M.n(14, 6)):
        sd = rng.choice((-1, 1))
        nail(tm, V(rng.uniform(-L, L), sd * rng.uniform(2, W), z0 + 22.0 - abs(rng.uniform(0, 1)) * 0.0), V(0, sd * 0.3, 1), 0.3, 0.4)
    # peaux de protection dechirees
    cloth(ac, rng, V(-L * 0.7, W + 1.9, z0 + 14.2), V(1, 0, 0), V(0, -0.35, 0.94), L * 1.0, 13, M.n(14, 6), M.n(8, 4), wave=0.6, tear=2.6, holes=3, seed=5, thick=0.2)
    # bélier suspendu par chaines
    for x in (-8, 8):
        for sd in (-1, 1):
            pts = [V(x, sd * 1.8, z0 + 21.3), V(x + 0.3, sd * 1.8, z0 + 17), V(x - 0.3, sd * 1.8, z0 + 12.5), V(x, sd * 1.8, z0 + 8.8)]
            for i in range(len(pts) - 1):
                ico(tm, rng, pts[i].lerp(pts[i + 1], 0.5), (0.8, 0.35, 1.5), 1, 0.05)
    sweep(wd, [V(-L - 6, 0, z0 + 8), V(-10, 0, z0 + 8), V(L - 4, 0, z0 + 8)], lambda i, t: ell(3.4, 3.4, 12, 0.0, lambda th: 1 + 0.06 * math.sin(5 * th)), up=(0, 0, 1))
    for z in (-14, -2, 10, 22, 30):
        band(tm, V(L * z / 30 * 0 + z - 4, 0, z0 + 8), V(z - 2.4, 0, z0 + 8), 3.9, 12, up=(0, 0, 1)) if False else None
    for x in (-18, -4, 10, 22):
        cyl(tm, V(x, 0, z0 + 8), V(x + 2.0, 0, z0 + 8), 3.95, 3.95, 12, up=(0, 0, 1)) if False else band(tm, V(x, 0, z0 + 8), V(x + 2.2, 0, z0 + 8), 3.95, 12, up=(0, 0, 1))
    # tete de fer : museau a cornes
    with M.xf(T((L - 3, 0, z0 + 8), 0, 0, 0)):
        sweep(tm, [V(0, 0, 0), V(4, 0, 0.4), V(9, 0, 0.6), V(15, 0, 0)], lambda i, t: ell(4.4 * (1 - 0.35 * t), 3.9 * (1 - 0.35 * t) * (1 + 0.15 * math.sin(6 * t)), 12, 0.0, lambda th: 1 + 0.08 * math.sin(4 * th)), up=(0, 0, 1), apex1=3.0)
        for sd in (-1, 1):
            sweep(tm, [V(5, sd * 3.8, 1.0), V(8, sd * 7.5, 3.5), V(5, sd * 10.5, 7.0), V(1, sd * 10.5, 10.5)], lambda i, t: circ(1.7 * (1 - 0.8 * t) + 0.2, 7), up=(0, 0, 1), apex1=0.8)
        for k in range(M.n(6, 3)):
            nail(tm, V(1.5 + k * 1.5, 0, 4.2), V(0, 0, 1), 0.35, 0.4)
    # roues pleines
    for x in (-18, 18):
        for sd in (-1, 1):
            if (x, sd) == (18, -1):
                continue
            with M.xf(T((x, sd * (W + 2), 5.4), 0, 0, 0)):
                wheel(M, rng, 5.4, 2.0, 8, missing=((3,) if x < 0 else ()), tyre_gap=None)
    with M.xf(T((16, -W - 8, 2.2), 30, 86, 0)):
        wheel(M, rng, 5.4, 2.0, 8, missing=(1, 2), tyre_gap=(0, 100))
    rubble(M, rng, "Rock", (0, 0), 36, 10, 0.8, 2.6)
    for i in range(M.n(3, 2)):  # planches arrachees
        with M.xf(T((rng.uniform(-30, 30), rng.uniform(-24, 24), 0.8), rng.uniform(0, 180), 90, 0)):
            beam(wd, rng, V(0, 0, 0), V(rng.uniform(8, 14), 0, 0.5), 1.5, 0.5, brk_a=1.0, brk_b=1.0, nseg=4, c=0.2)


# ---------------------------------------------------------------- cairns


def cairn(M, rng, R, H, layers, key="Stone", gap=0.8):
    for l in range(layers):
        f = l / (layers - 1)
        rr_ = R * (1 - f) ** 0.8 * (1 - 0.1 * f) + 1.0
        z = H * f ** 0.9 * 0.82
        sz = lerp(R * 0.3, R * 0.16, f)
        cnt = max(4, int(M.q * (math.tau * rr_ / (sz * 1.4))))
        for k in range(cnt):
            a = k / cnt * TAU + rng.uniform(-0.15, 0.15) + l * 0.4
            r = rr_ * rng.uniform(0.7, 1.0) if l < layers - 1 else rng.uniform(0, 2)
            s = sz * rng.uniform(0.7, 1.25)
            block(M.bm(key if rng.random() < 0.75 else "Rock"), rng, V(math.cos(a) * r, math.sin(a) * r, z + s * 0.35), (s * rng.uniform(1.1, 1.7), s * rng.uniform(0.9, 1.4), s * rng.uniform(0.65, 1.0)),
                  yaw=rng.uniform(0, 360), tilt=rng.uniform(-14, 14), roll=rng.uniform(-14, 14), sub=(1 if M.q > 0.8 else 0), rough=0.07, chips=3)


@model("cairn_tombe_epee", BATAILLE + ["lande_bruyere", "toundra"], "Cairn de 30 studs coiffe d'une epee fichee et d'un heaume : pierres a facettes, mousse, offrande de bois.", dict(Stone=(150, 146, 138), Rock=(110, 108, 102), Trim=(122, 128, 138), Accent=(84, 122, 54), Wood=(108, 80, 54)), cat="cairn")
def m_cairn_epee(M, rng):
    cairn(M, rng, 17, 13, 5)
    ac = M.bm("Accent")
    with M.xf(T((1, -1, 35), 14, 7, 0) @ Matrix.Rotation(math.radians(180), 4, "X") @ Matrix.Scale(0.3, 4)):
        build_sword(M, rng, L=105, W=5.2, TH=1.25, G=40, GW=15, nrust=7, nrunes=4, nchips=5)
    helmet(M, rng, 5.0, T((-6, -6, 9.5), 200, 0, 0), plume=False, nrivets=10)
    for _ in range(M.n(9, 4)):
        a = rng.uniform(0, TAU)
        patch(ac, rng, V(math.cos(a) * rng.uniform(6, 16), math.sin(a) * rng.uniform(6, 16), rng.uniform(1, 6)), V(0, 0, 1), V(1, 0, 0), rng.uniform(1.5, 3.0), off=0.4)
    # dalle de dedicace devant
    block(M.bm("Stone"), rng, V(0, -19, 2.4), (11, 2.2, 5), yaw=0, tilt=-8, sub=1, rough=0.04, chips=3)
    runes(M.bm("Glow"), rng, V(-3.6, -20.4, 1.0), V(1, 0, 0), V(0, 0, 1), V(0, -1, 0), 3, 1.9, 2.9, 0.4, 0.17, off=0.12, along="u")
    for _ in range(M.n(4, 2)):
        bone(M.bm("Stone"), rng, [V(rng.uniform(-20, 20), -23 + rng.uniform(0, 3), 0.9), V(rng.uniform(-20, 20), -23, 1.1)], 0.7, 0.6, 6, 1.4, 1.4, 0.0) if False else None
    rubble(M, rng, "Rock", (0, 0), 26, 12, 0.6, 2.2)


@model("cairn_tombe_grand", BATAILLE, "Grand cairn de 50 studs : lance plantee, ecu appuye, banderole dechiree, tertre et pierres couchees.", dict(Stone=(150, 146, 138), Rock=(110, 108, 102), Trim=(122, 128, 138), Accent=(150, 90, 54), Wood=(108, 80, 54)), cat="cairn")
def m_cairn_grand(M, rng):
    cairn(M, rng, 27, 22, 7)
    wd, tm, ac = M.bm("Wood"), M.bm("Trim"), M.bm("Accent")
    with M.xf(T((-2, 2, 18), 12, 5, 0)):
        shaft(wd, rng, V(0, 0, -6), V(0, 0, 46), 0.9, 0.7, n=8, nr=M.n(10), bow=0.5)
        spear_head(M, rng, V(0, 0, 44), V(0, 0, 1), 14, 2.6, 0.7, 0.8, nchips=4)
        cloth(ac, rng, V(0.8, 0.1, 22), V(1, 0, 0), V(0, 0, 1), 14, 18, M.n(10, 5), M.n(10, 5), wave=1.2, tear=3.0, holes=3, seed=8, thick=0.2)
    # ecu appuye
    with M.xf(T((10, -12, 6), 40, -22, 0) @ Matrix.Scale(0.28, 4)):
        round_shield(M, rng, 28, 0, 0)
    # pierres de tertre autour
    for k in range(M.n(8, 4)):
        a = k / 8 * TAU
        block(M.bm("Rock"), rng, V(math.cos(a) * 33, math.sin(a) * 29, 2.0), (rng.uniform(5, 9), rng.uniform(4, 7), rng.uniform(3, 6)), yaw=math.degrees(a), sub=1, rough=0.08, chips=3)
    mound(M, rng, "Rock", 36, 3.0, stones=0, sub=2)
    # pierre dressee gravee
    block(M.bm("Stone"), rng, V(0, -29, 5), (14, 3.4, 10), tilt=-6, sub=1, rough=0.03, chips=3)
    runes(M.bm("Glow"), rng, V(-5.4, -31.1, 2.2), V(1, 0, 0), V(0, 0, 1), V(0, -1, 0), 4, 2.2, 4.6, 0.6, 0.2, off=0.12, along="u")
    for _ in range(M.n(14, 5)):
        a = rng.uniform(0, TAU)
        patch(M.bm("Accent"), rng, V(math.cos(a) * rng.uniform(8, 24), math.sin(a) * rng.uniform(8, 24), rng.uniform(1, 12)), V(0, 0, 1), V(1, 0, 0), rng.uniform(2, 4), off=0.4)

# ----------------------------------------------------------------------------------------------
# Ruines antiques : maconnerie, colonnes, arcs, escaliers, statues, ponts
# ----------------------------------------------------------------------------------------------
RUIN_PAL = dict(Stone=(176, 168, 150), Wall=(150, 142, 126), Rock=(118, 108, 92), Accent=(88, 124, 58), Trim=(110, 114, 122), Wood=(104, 78, 52), Glow=(104, 214, 196))


def msub(M, want=1):
    return want if M.q > 0.75 else 0


def broken_top(rng, h, amp, f=0.09, steps=True):
    sd = rng.random() * 40

    def top(x):
        n = 0.5 + 0.5 * fbm3(V(x * f, sd, 0.0), sd, 2)
        t = h * (1 - amp * n)
        if steps:
            t = math.floor(t / 2.6) * 2.6 + 2.0
        return t
    return top


def masonry(M, rng, key, w, h, th, ch=2.6, bw=5.0, top=None, holes=None, jitter=0.3, skip=0.0, y0=0.0, z0=0.0, sub=None, chips=2, rough=0.025):
    bm = M.bm(key)
    sub = msub(M) if sub is None else sub
    nrow = int(h / ch) + 1
    cnt = 0
    for r in range(nrow):
        z = z0 + r * ch
        x = -w / 2 - (bw * 0.5 if r % 2 else 0) - rng.uniform(0, bw * 0.3)
        while x < w / 2:
            bwid = bw * rng.uniform(0.75, 1.3)
            lo, hi = max(x, -w / 2), min(x + bwid, w / 2)
            x += bwid
            if hi - lo < 0.9:
                continue
            xc = (lo + hi) / 2
            zt = top(xc) if top else h
            if z - z0 >= zt - 0.4:
                continue
            hh = min(ch * rng.uniform(0.92, 1.0), zt - (z - z0))
            zc = z + hh / 2
            if holes and (holes(xc, zc) or (holes(lo + 0.3, zc) and holes(hi - 0.3, zc))):
                continue
            if skip and rng.random() < skip * (z / max(h, 1)):
                continue
            block(bm, rng, V(xc, y0 + rng.uniform(-jitter, jitter), zc), ((hi - lo) * 0.97, th * rng.uniform(0.92, 1.0), hh * 0.96), yaw=rng.uniform(-1.2, 1.2),
                  tilt=rng.uniform(-0.8, 0.8), sub=sub, rough=rough, chips=chips, rnd=6.0)
            cnt += 1
    return cnt


def moss_on(M, rng, n, xr, yr, zr, size=(1.5, 4.0), nrm=(0, 0, 1)):
    ac = M.bm("Accent")
    for _ in range(M.n(n, 2)):
        patch(ac, rng, V(rng.uniform(*xr), rng.uniform(*yr), rng.uniform(*zr)), V(*nrm), V(1, 0, 0), rng.uniform(*size), off=0.35)


def voussoirs(M, rng, key, cx, cz, Rin, thick, depth, a0, a1, n, missing=(), sub=None, gap=0.96):
    """Claveaux d'un arc dans le plan XZ (centre cx, cz), de a0 a a1 degres (90 = clef), profondeur depth selon Y."""
    bm = M.bm(key)
    sub = msub(M) if sub is None else sub
    out = []
    for i in range(n):
        if i in missing:
            continue
        a = lerp(a0, a1, (i + 0.5) / n)
        Rm = Rin + thick / 2
        wtan = math.radians(abs(a1 - a0) / n) * Rm * gap * (1 + 0.05 * thick / Rm)
        xf = Matrix.Translation((cx + Rm * math.cos(math.radians(a)), 0, cz + Rm * math.sin(math.radians(a)))) @ Matrix.Rotation(math.radians(90 - a), 4, "Y")
        block(bm, rng, V(0, 0, 0), (wtan, depth * rng.uniform(0.94, 1.0), thick * rng.uniform(0.94, 1.02)), sub=sub, rough=0.02, chips=2, rnd=7.0, xf=xf)
        out.append(a)
    return out


def fluted(bm, rng, r, z0, z1, flutes=12, nrg=3, brk=0.0, ph=0.0, entasis=0.05, cx=0.0, cy=0.0, lean=(0.0, 0.0), n3=3):
    """Fut cannele (tambour) de z0 a z1 ; brk > 0 casse le haut en dents."""
    n = flutes * n3
    jit = [rng.uniform(0, 1) for _ in range(n)]
    pts = [V(cx + lean[0] * (z0 + (z1 - z0) * i / (nrg - 1)), cy + lean[1] * (z0 + (z1 - z0) * i / (nrg - 1)), z0 + (z1 - z0) * i / (nrg - 1)) for i in range(nrg)]

    def sec(i, t):
        out = []
        for k in range(n):
            th = k / n * TAU + ph
            m = 1.0 - 0.075 * (0.5 + 0.5 * math.cos(flutes * th)) ** 1.5 * 2.0
            rr_ = r * m * (1 + entasis * math.sin(math.pi * t))
            x, y = rr_ * math.cos(th), rr_ * math.sin(th)
            if brk and i == nrg - 1:
                out.append((x * 0.93, y * 0.93, brk * r * 1.5 * jit[k]))
            else:
                out.append((x, y))
        return out
    sweep(bm, pts, sec, up=(0, 1, 0))


def column(M, rng, key, c, r, H, flutes=12, broken=None, base=True, cap=True, lean=(0, 0), drums=None):
    """Colonne : socle, base a tores, fut cannele en tambours, chapiteau dorique. broken : hauteur conservee (None = entiere)."""
    bm = M.bm(key)
    cx, cy = c
    zb = 0.0
    if base:
        block(bm, rng, V(cx, cy, r * 0.2), (r * 2.9, r * 2.9, r * 0.4 + 0.2), sub=msub(M), rough=0.02, chips=2, rnd=7.0)
        band(bm, V(cx, cy, r * 0.4), V(cx, cy, r * 0.75), r * 1.32, 14)
        band(bm, V(cx, cy, r * 0.75), V(cx, cy, r * 0.98), r * 1.12, 14)
        zb = r * 1.0
    zt = H - (r * 0.9 if cap else 0)
    if broken is not None:
        zt = min(zt, broken)
    nd = drums or max(2, int((zt - zb) / (r * 2.6)))
    ph = rng.uniform(0, TAU)
    for d in range(nd):
        za = zb + (zt - zb) * d / nd
        zb2 = zb + (zt - zb) * (d + 1) / nd
        last = d == nd - 1
        fluted(bm, rng, r * (1 - 0.18 * (za - zb) / max(H, 1)), za + 0.05, zb2 - 0.05, 12, 3, brk=(0.7 if (last and broken is not None) else 0.0), ph=ph + d * 0.04,
               cx=cx + rng.uniform(-0.08, 0.08) * (1 if d else 0), cy=cy, lean=lean)
        if not last:
            band(bm, V(cx + lean[0] * zb2, cy + lean[1] * zb2, zb2 - 0.2), V(cx + lean[0] * zb2, cy + lean[1] * zb2, zb2 + 0.2), r * 0.88, 14)
    if cap and broken is None:
        zc = H - r * 0.9
        band(bm, V(cx, cy, zc), V(cx, cy, zc + r * 0.25), r * 0.88, 14)
        sweep(bm, [V(cx, cy, zc + r * 0.25), V(cx, cy, zc + r * 0.65)], lambda i, t: circ(r * (0.88 + 0.45 * t), 14), up=(0, 1, 0))
        block(bm, rng, V(cx, cy, H - r * 0.12), (r * 2.9, r * 2.9, r * 0.28), sub=msub(M), rough=0.02, chips=3, rnd=7.0)


def stylobate(M, rng, key, w, d, steps=2, h=2.0, ox=0.0, oy=0.0, sub=None):
    for s in range(steps):
        sx, sy = w - 2 * (steps - 1 - s) * 2.2 * (-1) * 0 - s * 3.4, d - s * 3.4
        nx = max(1, int(sx / 9))
        for i in range(nx):
            block(M.bm(key), rng, V(ox + (-sx / 2 + sx * (i + 0.5) / nx), oy, h * s + h / 2), (sx / nx * 0.985, sy, h * 0.97), sub=(msub(M) if sub is None else sub), rough=0.02, chips=2, rnd=7.0)


@model("colonne_cannelee_haute", RUINES, "Colonne cannelee de 62 studs sur gradins : socle a tores, tambours, chapiteau dorique, chapiteau ebreche, mousse.", RUIN_PAL, cat="ruine", center=True)
def m_colonne_haute(M, rng):
    stylobate(M, rng, "Wall", 22, 22, 3, 2.0)
    with M.xf(Matrix.Translation((0, 0, 6.0))):
        column(M, rng, "Stone", (0, 0), 4.8, 56, lean=(0.012, 0.006))
        block(M.bm("Stone"), rng, V(0.6, 0.4, 56.5), (3.6, 7.5, 3.0), yaw=14, tilt=4, sub=msub(M), rough=0.04, chips=4, rnd=6.0)
    moss_on(M, rng, 14, (-8, 8), (-8, 8), (2, 6), (1.5, 3.5))
    rubble(M, rng, "Rock", (0, 0), 15, 10, 0.8, 2.4)
    ico(M.bm("Accent"), rng, V(-3, -3, 7.5), (2.4, 2.0, 1.2), 1, 0.3)


@model("colonnade_ruinee", RUINES, "Colonnade de 5 fut (jusqu'a 50 studs) sur stylobate dallee : architrave partielle, futs rompus, tambours roules.", RUIN_PAL, cat="ruine", center=True)
def m_colonnade(M, rng):
    stylobate(M, rng, "Wall", 96, 24, 2, 2.0)
    zb = 4.0
    specs = [(-40, 48, None), (-20, 50, 30.0), (0, 50, None), (20, 50, 13.0), (40, 50, 40.0)]
    for x, H, brk in specs:
        with M.xf(Matrix.Translation((0, 0, zb))):
            column(M, rng, "Stone", (x, 0), 3.9, H, broken=brk, lean=(0.0, rng.uniform(-0.01, 0.01)))
    for a, b in ((-40, 0), (0, 0)):
        pass
    with M.xf(Matrix.Translation((0, 0, zb + 50 - 0.2))):
        for x0, x1 in ((-43, -17), (-3, 3)):
            block(M.bm("Stone"), rng, V((x0 + x1) / 2, 0, 1.6), (x1 - x0, 6.8, 3.2), sub=msub(M), rough=0.02, chips=4, rnd=6.0)
            block(M.bm("Stone"), rng, V((x0 + x1) / 2, 0, 4.2), (x1 - x0 - 1.5, 6.0, 2.0), sub=msub(M), rough=0.02, chips=3, rnd=6.0)
    for k in range(M.n(5, 2)):  # tambours roules
        x, y = rng.uniform(-45, 45), rng.uniform(-22, -14)
        with M.xf(T((x, y, 3.0 + 3.9), rng.uniform(0, 360), 90, 0)):
            fluted(M.bm("Stone"), rng, 3.9, -3.2, 3.2, 12, 2)
    for k in range(M.n(3, 2)):
        block(M.bm("Stone"), rng, V(rng.uniform(-30, 30), rng.uniform(-18, -14), 5.5), (9, 6, 4), yaw=rng.uniform(0, 360), sub=msub(M), rough=0.04, chips=4)
    moss_on(M, rng, 16, (-44, 44), (-10, 10), (3.5, 5), (1.8, 4))
    rubble(M, rng, "Rock", (0, 0), 50, 16, 0.8, 2.6)


@model("colonne_brisee_couchee", RUINES, "Colonne de 70 studs renversee, rompue en cinq tambours disjoints avec chapiteau, socle encore dresse.", RUIN_PAL, cat="ruine", center=True)
def m_colonne_couchee(M, rng):
    r = 4.6
    st = M.bm("Stone")
    block(st, rng, V(-30, 0, 1.1), (14, 14, 2.2), sub=msub(M), rough=0.02, chips=3, rnd=7.0)
    band(st, V(-30, 0, 2.2), V(-30, 0, 3.4), r * 1.35, 14)
    band(st, V(-30, 0, 3.4), V(-30, 0, 4.6), r * 1.12, 14)
    fluted(st, rng, r * 0.98, 4.6, 8.0, 12, 2, brk=1.0)
    x = -16
    for d in range(5):
        ln = rng.uniform(10, 15)
        y = rng.uniform(-2, 2) + d * 1.0
        with M.xf(T((x + ln / 2, y, r * 0.95), rng.uniform(-9, 9) - d * 3, 90, 0) @ Matrix.Rotation(math.radians(rng.uniform(0, 30)), 4, "Z")):
            fluted(st, rng, r * (1 - 0.01 * d), -ln / 2, ln / 2, 12, 3, brk=(0.8 if d == 4 else 0.0), ph=rng.uniform(0, 6))
        x += ln + rng.uniform(0.6, 2.4)
    with M.xf(T((x + 4, 6, 5.2), 30, 86, 0)):
        band(st, V(0, 0, -3), V(0, 0, -1.8), r * 0.88, 14)
        sweep(st, [V(0, 0, -1.8), V(0, 0, -0.5)], lambda i, t: circ(r * (0.88 + 0.45 * t), 14), up=(0, 1, 0))
        block(st, rng, V(0, 0, 0.9), (r * 2.9, r * 2.9, r * 0.5), sub=msub(M), rough=0.02, chips=3, rnd=7.0)
    moss_on(M, rng, 12, (-30, 40), (-6, 8), (2, 8), (1.5, 3.5))
    rubble(M, rng, "Rock", (8, 2), 36, 12, 0.7, 2.2)


@model("arc_brise", RUINES, "Arc de pierre brise (46 studs) : deux piles en grand appareil, claveaux d'un cote, clef tombee au sol.", RUIN_PAL, cat="ruine", center=True)
def m_arc_brise(M, rng):
    Rin, cz = 14.0, 26.0
    for sd in (-1, 1):
        with M.xf(Matrix.Translation((sd * 21, 0, 0))):
            top = broken_top(rng, 40, 0.0 if sd < 0 else 0.35) if sd > 0 else (lambda x: 40.0)
            masonry(M, rng, "Wall", 12, 40, 10, 2.6, 5.0, top=top, chips=2)
        block(M.bm("Stone"), rng, V(sd * 21, 0, 1.2), (15, 13, 2.4), sub=msub(M), rough=0.02, chips=3)
    voussoirs(M, rng, "Stone", 0, cz, Rin, 4.4, 9.5, 0, 180, 17, missing=(9, 10, 11, 12, 13, 14, 15))
    voussoirs(M, rng, "Wall", 0, cz, Rin + 4.4, 3.6, 9.0, 0, 180, 21, missing=(11, 12, 13, 14, 15, 16, 17, 18, 19, 20))
    block(M.bm("Stone"), rng, V(8, -12, 2.5), (5.2, 9.8, 5.2), yaw=24, tilt=12, sub=msub(M), rough=0.03, chips=4)
    for k in range(M.n(5, 2)):
        block(M.bm("Stone"), rng, V(rng.uniform(4, 28), rng.uniform(-14, 14), 2.0), (rng.uniform(4, 8), rng.uniform(4, 8), rng.uniform(3, 5)), yaw=rng.uniform(0, 360), tilt=rng.uniform(-20, 20),
              sub=msub(M), rough=0.04, chips=4)
    moss_on(M, rng, 12, (-26, 26), (-6, 6), (3, 20), (1.5, 3.5))
    rubble(M, rng, "Rock", (10, 0), 22, 14, 0.8, 2.6)


@model("escalier_ruine", RUINES, "Escalier monumental de 14 marches (34 de large, 36 de haut) : marches ebreches et decalees, joues brisees.", RUIN_PAL, cat="ruine", center=True)
def m_escalier(M, rng):
    st = M.bm("Stone")
    n = 14
    rise, run, W = 2.6, 5.0, 34
    sub = msub(M)
    for i in range(n):
        y = i * run
        z = (i + 1) * rise
        nx = 3
        for k in range(nx):
            if rng.random() < 0.12 and i > 3:
                continue
            w = W / nx
            sink = rng.uniform(0, 0.5) if rng.random() < 0.2 else 0.0
            block(st, rng, V(-W / 2 + w * (k + 0.5), y, z / 2 - sink * 0.5), (w * 0.985, run * 0.99 + rng.uniform(0, 0.4), z - sink), tilt=rng.uniform(-0.6, 0.6),
                  roll=rng.uniform(-0.5, 0.5), sub=sub, rough=0.018, chips=2, rnd=7.0)
    Ly = n * run
    for sd in (-1, 1):
        dmg = 0.55 if sd > 0 else 0.2
        sdn = rng.random() * 30

        def wtop(x, dmg=dmg, sdn=sdn):
            f = (x + Ly / 2) / run
            return (f + 1) * rise + 4.0 - dmg * 16 * (0.5 + 0.5 * fbm3(V(x * 0.1, sdn, 0), sdn, 2))
        with M.xf(Matrix.Translation((sd * (W / 2 + 3.5), Ly / 2 - run / 2, 0)) @ Matrix.Rotation(math.radians(90), 4, "Z")):
            masonry(M, rng, "Wall", Ly, (n + 1) * rise + 5, 6.0, 2.6, 5.0, top=wtop, chips=2)
    block(st, rng, V(-6, 4, 8), (8, 5, 3.2), yaw=22, tilt=18, roll=-10, sub=sub, rough=0.04, chips=4)
    moss_on(M, rng, 18, (-16, 16), (0, 70), (4, 34), (1.8, 4))
    rubble(M, rng, "Rock", (0, 6), 24, 14, 0.8, 2.6)


def statue_headless(M, rng, S=1.0, xf=None):
    st, wl, ac = M.bm("Stone"), M.bm("Wall"), M.bm("Accent")
    # socle
    block(wl, rng, V(0, 0, 3.0), (26, 26, 6.0), sub=msub(M), rough=0.02, chips=3, rnd=7.0)
    block(wl, rng, V(0, 0, 8.0), (22, 22, 4.0), sub=msub(M), rough=0.02, chips=3, rnd=7.0)
    z0 = 10.0
    # jupe / robe a plis
    n = 22
    ph = rng.uniform(0, TAU)
    pts = [V(0, 0, z0 + 30 * i / 5) for i in range(6)]

    def robe(i, t):
        r = lerp(8.6, 5.4, t ** 0.8)
        return [(r * (1 + 0.12 * math.cos(9 * k / n * TAU + ph + t * 1.5) * (1 - 0.5 * t)) * math.cos(k / n * TAU), r * 0.9 * (1 + 0.12 * math.cos(9 * k / n * TAU + ph + t * 1.5) * (1 - 0.5 * t)) * math.sin(k / n * TAU)) for k in range(n)]
    sweep(st, pts, robe, up=(0, 1, 0))
    band(st, V(0, 0, z0 + 28), V(0, 0, z0 + 30), 5.9, 16)
    # torse cuirasse
    tb = ico_tb(rng, (0, 0, 0), (6.4, 4.6, 9.0), 2, 0.03, 1.4, lambda d: 1 + 0.08 * sstep(0.5, 1.0, -d.y) * sstep(0.3, 0.0, abs(d.x)), Matrix.Translation((0, 0, z0 + 38.5)))
    crack_tb(tb, rng, 1, 8, 0.3, 0.5)
    merge(st, tb)
    for k in range(M.n(4, 2)):
        ico(st, rng, V(0, -1, z0 + 31.5 + k * 1.0), (6.8 - 0.2 * k, 5.0, 0.8), 1, 0.03)
    # epaules et bras : gauche leve sur l'ecu, droit rompu au coude
    ico(st, rng, V(-7.5, 0, z0 + 45.5), (3.6, 3.4, 3.2), 1, 0.05)
    ico(st, rng, V(7.5, 0, z0 + 45.5), (3.6, 3.4, 3.2), 1, 0.05)
    sweep(st, [V(-7.8, 0, z0 + 44), V(-9.5, -1.5, z0 + 38), V(-9.5, -5, z0 + 33)], lambda i, t: ell(2.4 - 0.3 * t, 2.2 - 0.3 * t, 8), up=(0, 0, 1))
    sweep(st, [V(7.8, 0, z0 + 44), V(9.8, -1.2, z0 + 39), V(10.4, -3, z0 + 37)], lambda i, t: ell(2.4 - 0.3 * t, 2.2 - 0.3 * t, 8) if i < 2 else [(x * 0.8, y * 0.8, rng.uniform(0, 1.6)) for x, y in ell(2.1, 1.9, 8)], up=(0, 0, 1))
    # ecu au bras gauche
    with M.xf(T((-12.5, -6, z0 + 33), 20, 0, 0)):
        tb = ico_tb(rng, (0, 0, 0), (1.3, 6.2, 8.4), 2, 0.03, 1.4, None, Matrix.Identity(4))
        merge(st, tb)
    # cou rompu : moignon
    sweep(st, [V(0, 0, z0 + 47), V(0, 0, z0 + 50.5)], lambda i, t: [(2.6 * math.cos(k / 9 * TAU) * 0.9, 2.6 * math.sin(k / 9 * TAU) * 0.9, (rng.uniform(0, 1.4) if i else 0)) for k in range(9)], up=(0, 1, 0))
    # tete tombee, au pied
    with M.xf(T((13, -9, 1.0), 40, 0, 0)):
        pass
    with M.xf(Matrix.Translation((14, -14, 3.6)) @ Matrix.Rotation(math.radians(60), 4, "Z") @ Matrix.Rotation(math.radians(-70), 4, "X")):
        tb = ico_tb(rng, (0, 0, 0), (4.6, 5.6, 6.2), 2, 0.04, 1.4, lambda d: 1 + 0.12 * sstep(0.5, 1.0, -d.y) * sstep(0.3, -0.1, d.z) - 0.1 * sstep(-0.4, -1, d.z), Matrix.Identity(4))
        crack_tb(tb, rng, 2, 6, 0.3, 0.6)
        merge(st, tb)
        cone(st, V(0, -4.6, 0.3), V(0, -7.2, -0.8), 1.0, 4)
        for sx in (-1, 1):
            ico(M.bm("Rock"), rng, V(sx * 1.9, -4.3, 1.8), (0.9, 0.5, 0.6), 1, 0.05)
    # epee brisee au pied
    with M.xf(T((-14, -10, 2.4), 70, 88, 0)):
        beam(M.bm("Trim"), rng, V(0, 0, 0), V(9, 0, 0), 0.9, 0.35, brk_b=1.0, nseg=4)
    moss_on(M, rng, 12, (-10, 10), (-10, 10), (6, 14), (1.5, 3), nrm=(0, -1, 0))
    rubble(M, rng, "Rock", (0, 0), 20, 10, 0.8, 2.2)


@model("statue_sans_tete", RUINES + BATAILLE, "Statue de guerrier decapite (60 studs) : cuirasse, robe a plis, bras droit rompu, tete et epee brisee au pied du socle.", RUIN_PAL, cat="ruine", center=True)
def m_statue(M, rng):
    statue_headless(M, rng)


@model("dalle_gravee", RUINES + BATAILLE + ["terres_corrompues"], "Grande dalle commemorative (50 x 34 studs) a demi enfoncee : bordure en relief, spirale de runes faibles, fissures.", RUIN_PAL, cat="ruine", center=True)
def m_dalle(M, rng):
    st, gl = M.bm("Stone"), M.bm("Glow")
    with M.xf(T((0, 0, 0), 0, -14, 0)):
        nx = 3
        for k in range(nx):
            block(st, rng, V(-16.5 + 16.5 * k, 0, 17.0), (16.2, 4.4, 34), tilt=0, sub=msub(M), rough=0.015, chips=3, rnd=9.0)
        # bordure en relief
        for z in (0.8, 33.2):
            beam(st, rng, V(-24.5, -2.7, z), V(24.5, -2.7, z), 1.0, 0.8, up=(0, 1, 0), c=0.2, rough=0.02, nseg=M.n(8, 4))
        for x in (-24.2, 24.2):
            beam(st, rng, V(x, -2.7, 0.8), V(x, -2.7, 33.2), 1.0, 0.8, up=(0, 1, 0), c=0.2, rough=0.02, nseg=M.n(8, 4))
        # spirale de traits lumineux
        pts = []
        nsp = M.n(46, 18)
        for i in range(nsp):
            a = i / (nsp - 1) * TAU * 2.2
            r = 2 + 12 * i / (nsp - 1)
            pts.append(V(math.cos(a) * r * 1.4, -2.8, 17 + math.sin(a) * r))
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            d = b - a
            pp = V(-d.z, 0, d.x).normalized() * 0.28
            quad(gl, [a - pp, a + pp, b + pp, b - pp], two=True)
        # lignes de runes de part et d'autre
        for row, z in enumerate((29.0, 5.0)):
            for k in range(M.n(11, 5)):
                rune_glyph(gl, rng, V(-20 + k * 3.7, -2.8, z - 1.7), V(1, 0, 0), V(0, 0, 1), V(0, -1, 0), 2.2, 3.4, 0.2, 0.12)
        # fissures : bandes sombres en creux
        for _ in range(M.n(3, 1)):
            x0 = rng.uniform(-20, 20)
            quad(M.bm("Rock"), [V(x0, -2.35, 34), V(x0 + 0.6, -2.35, 34), V(x0 + rng.uniform(-6, 6), -2.35, 8), V(x0 - 0.2, -2.35, 8)], two=True)
    # fragment tombe
    block(st, rng, V(30, -14, 2.2), (14, 10, 4.4), yaw=30, tilt=6, sub=msub(M), rough=0.03, chips=4)
    rubble(M, rng, "Rock", (0, -6), 28, 14, 0.6, 2.4)
    moss_on(M, rng, 10, (-24, 24), (-4, -1), (1, 12), (1.5, 3.5), nrm=(0, -1, 0))


@model("mur_fenetre_ruine", RUINES, "Pan de mur de 60 studs : fenetre en arc brisee, porte basse, contrefort, sommet erode, lierre.", RUIN_PAL, cat="ruine", center=True)
def m_mur_fenetre(M, rng):
    W, H, Th = 60, 36, 7
    cxw, czw, rw = -10, 22, 5.0

    def holes(x, z):
        win = (x - cxw) ** 2 + (z - czw) ** 2 < rw ** 2 or (abs(x - cxw) < rw and czw - 8 < z < czw)
        door = abs(x - 16) < 5 and z < 15 or ((x - 16) ** 2 + (z - 15) ** 2 < 25 and z >= 15)
        return win or door
    top = broken_top(rng, H, 0.55, 0.06)
    masonry(M, rng, "Wall", W, H, Th, 2.6, 5.0, top=top, holes=holes, chips=2, skip=0.04)
    voussoirs(M, rng, "Stone", cxw, czw, rw, 2.2, Th + 1.2, 0, 180, 9, missing=(0,))
    block(M.bm("Stone"), rng, V(cxw, 0, czw - 8.5), (rw * 2 + 2.6, Th + 1.8, 1.2), sub=msub(M), rough=0.02, chips=2)
    voussoirs(M, rng, "Stone", 16, 15, 5.0, 2.2, Th + 1.2, 0, 180, 9, missing=(8,))
    for sd in (-1, 1):
        block(M.bm("Stone"), rng, V(16 + sd * 7.7, 0, 7.5), (2.8, Th + 1.5, 15), sub=msub(M), rough=0.02, chips=2)
    # contrefort
    masonry(M, rng, "Wall", 8, 24, 8, 2.6, 4.0, top=lambda x: 20.0 + 3.0 * math.sin(x), y0=0.0) if False else None
    with M.xf(Matrix.Translation((-26, -7.5, 0))):
        masonry(M, rng, "Wall", 7.5, 26, 8, 2.6, 4.0, top=broken_top(rng, 26, 0.35, 0.3), chips=2)
    moss_on(M, rng, 16, (-28, 28), (-4.5, 4.5), (3, 34), (1.8, 4), nrm=(0, -1, 0))
    rubble(M, rng, "Rock", (0, -8), 30, 16, 0.8, 3.0)
    for k in range(M.n(5, 2)):
        block(M.bm("Wall"), rng, V(rng.uniform(-30, 30), rng.uniform(-14, -6), 2.2), (rng.uniform(4, 7), rng.uniform(3, 5), rng.uniform(2.5, 4)), yaw=rng.uniform(0, 360), tilt=rng.uniform(-14, 14),
              sub=msub(M), rough=0.04, chips=3)


@model("rempart_bresche", RUINES + BATAILLE, "Rempart de 80 studs a creneaux, bresche centrale effondree en talus d'eboulis, tourelle d'escalier et chemin de ronde.", RUIN_PAL, cat="ruine", center=True)
def m_rempart(M, rng):
    W, H, Th = 80, 28, 9
    gap = lambda x: abs(x - 6) < 11  # noqa: E731

    def top(x):
        if gap(x):
            d = abs(x - 6)
            return 3.0 + 22.0 * sstep(5, 11, d) * 0.9 + 1.5 * fbm3(V(x * 0.3, 1, 0), 3, 1)
        return H - 2.6
    masonry(M, rng, "Wall", W, H, Th, 2.6, 5.0, top=top, chips=2, skip=0.03)
    # creneaux : merlons sur la partie intacte
    for x in range(-38, 40, 7):
        if gap(x) or gap(x + 3):
            continue
        block(M.bm("Wall"), rng, V(x + 1.5 if True else x, -2.6, H - 0.6 + 2.0), (3.6, 3.2, 5.2), sub=msub(M), rough=0.02, chips=2, rnd=7.0)
        block(M.bm("Wall"), rng, V(x + 1.5, 3.2, H - 0.6 + 2.0), (3.6, 3.2, 5.2), sub=msub(M), rough=0.02, chips=2, rnd=7.0)
    # chemin de ronde : dalles
    for x in range(-38, 40, 7):
        if gap(x) or gap(x + 3):
            continue
        block(M.bm("Stone"), rng, V(x + 1.5, 0.3, H - 1.0), (6.7, 9.4, 1.4), sub=msub(M), rough=0.015, chips=2, rnd=8.0)
    # talus d'eboulis dans la bresche
    for _ in range(M.n(40, 12)):
        x = rng.gauss(6, 7)
        y = rng.uniform(-18, 10)
        zz = max(0.8, 20 * math.exp(-((x - 6) / 12) ** 2) * (1 - abs(y + 4) / 26))
        s = rng.uniform(2, 5.2)
        block(M.bm("Rock" if rng.random() < 0.45 else "Wall"), rng, V(x, y, zz * rng.uniform(0.1, 0.9)), (s * 1.3, s, s * 0.8), yaw=rng.uniform(0, 360), tilt=rng.uniform(-30, 30), roll=rng.uniform(-30, 30),
              sub=msub(M), rough=0.06, chips=3)
    # tourelle d'escalier a droite
    with M.xf(Matrix.Translation((32, 3.5, 0))):
        n = 26
        for r in range(11):
            cnt = M.n(11, 6)
            for k in range(cnt):
                if r > 8 and k % 2 == 0:
                    continue
                a = (k + (r % 2) * 0.5) / cnt * TAU
                block(M.bm("Wall"), rng, V(math.cos(a) * 6.5, math.sin(a) * 6.5 + 8, r * 2.7 + 1.35), (4.0, 4.2, 2.6), yaw=math.degrees(a), sub=0, rough=0.02, chips=1)
    moss_on(M, rng, 18, (-38, 38), (-5, 5), (4, 26), (2, 4.5), nrm=(0, -1, 0))
    rubble(M, rng, "Rock", (0, -4), 44, 18, 0.8, 3.0)


def tower_round(M, rng, R, H, th, brk, c=(0, 0), ch=2.8, bw=4.4, win=None, sub=0):
    """Tour ronde en anneaux de moellons ; brk(a) -> hauteur conservee a l'angle a (rad)."""
    wl = M.bm("Wall")
    n = int(H / ch) + 1
    for r in range(n):
        cnt = max(8, int(M.q * math.tau * R / bw))
        for k in range(cnt):
            a = (k + (r % 2) * 0.5) / cnt * TAU
            zt = brk(a)
            z = r * ch
            if z >= zt - 0.4:
                continue
            if win and win(a, z):
                continue
            hh = min(ch * 0.97, zt - z)
            xf = Matrix.Translation((c[0] + R * math.cos(a), c[1] + R * math.sin(a), z + hh / 2)) @ Matrix.Rotation(a, 4, "Z")
            block(wl, rng, V(0, 0, 0), (th, math.tau * R / cnt * 0.97, hh), sub=sub, rough=0.02, chips=2, rnd=6.0, xf=xf)
    # parement interieur sombre a hauteur de tour
    if True:
        pass


@model("porte_col_ruinee", CONFINS + ["falaises_calcaires", "hauts_pics_enneiges"], "Porte fortifiee de col en ruine (100 x 60 studs) : deux tours rondes dont l'une ecroulee, arc de passage brise, herse tordue, courtines.", RUIN_PAL, cat="ruine", center=True)
def m_porte_col(M, rng):
    wl, st, tm, wd = M.bm("Wall"), M.bm("Stone"), M.bm("Trim"), M.bm("Wood")
    Rt, Ht = 13.0, 62.0
    sd_ = rng.random() * 10
    brk_l = lambda a: Ht * 0.97 if True else 0  # noqa: E731
    brk_r = lambda a: max(10.0, 28 + 24 * math.cos(a - 0.5) * 0.9 + 10 * fbm3(V(math.cos(a) * 2, math.sin(a) * 2, 1), sd_, 2))  # noqa: E731
    tower_round(M, rng, Rt, Ht, 5.0, lambda a: Ht * (0.93 + 0.07 * math.sin(a * 3)), c=(-32, 0), win=lambda a, z: abs(z - 38) < 3.0 and abs(math.sin(a - math.pi * 1.5)) < 0.09 * 0 + 0.07 and math.sin(a) < -0.9)
    tower_round(M, rng, Rt, Ht, 5.0, brk_r, c=(32, 0))
    # creneaux de la tour intacte
    for k in range(M.n(10, 5)):
        a = k / 10 * TAU
        xf = Matrix.Translation((-32 + (Rt + 1.2) * math.cos(a), (Rt + 1.2) * math.sin(a), Ht * 0.97 + 1.8)) @ Matrix.Rotation(a, 4, "Z")
        block(wl, rng, V(0, 0, 0), (6.5, 4.6, 5.0), sub=0, rough=0.02, chips=2, rnd=6.0, xf=xf)
    ring_top = [V(-32 + (Rt + 0.2) * math.cos(k / 20 * TAU), (Rt + 0.2) * math.sin(k / 20 * TAU), Ht * 0.97 + 0.6) for k in range(21)]
    sweep(st, ring_top, lambda i, t: rrect(3.2, 0.9, 0.3), up=(0, 0, 1), cap0=False, cap1=False)
    # courtines (murs de liaison)
    for sd in (-1, 1):
        for (x0, x1) in ((-90, -45), (45, 90)) if False else (((-62, -44),) if sd < 0 else ((44, 64),)):
            xm = (x0 + x1) / 2
            top = broken_top(rng, 36, 0.4 if sd > 0 else 0.15, 0.1)
            with M.xf(Matrix.Translation((xm, 0, 0))):
                masonry(M, rng, "Wall", x1 - x0, 36, 8, 2.6, 5.0, top=top, chips=2)
    # arc de passage et mur de gorge (porte), partiellement ruines
    Rin, cz = 12.5, 24.0
    masonry(M, rng, "Wall", 44, 46, 9, 2.6, 5.0, top=lambda x: 46 - 20 * sstep(4, 14, x) * 0.0 - (0 if x < 8 else 6 + 12 * sstep(8, 18, x)) + 1.0,
            holes=lambda x, z: (x * x + (z - cz) ** 2 < Rin ** 2 and z >= cz) or (abs(x) < Rin and z < cz), chips=2, skip=0.05)
    voussoirs(M, rng, "Stone", 0, cz, Rin, 3.4, 10.4, 0, 180, 17, missing=(0, 1, 2, 3, 4))
    block(st, rng, V(9, -16, 2.6), (6.2, 10.4, 5.2), yaw=24, tilt=14, sub=msub(M), rough=0.03, chips=4)
    block(st, rng, V(-10, -20, 3.0), (7, 9, 5.5), yaw=-60, tilt=-12, sub=msub(M), rough=0.03, chips=4)
    # herse : barreaux de fer, tordue et rompue
    for k in range(M.n(11, 5)):
        x = -11 + 22 * k / (M.n(11, 5) - 1)
        zt = 31 - (4 if k % 3 == 0 else 0) + (3 if k in (4, 5) else 0)
        if k in (7,):
            continue
        ztop = 40 if k not in (2, 9) else 34
        beam(tm, rng, V(x, -2.5, 2.0 + (4 if k in (3, 8) else 0)), V(x + (1.5 if k in (3, 4) else 0), -2.5 + (2 if k == 4 else 0), ztop), 0.55, 0.55, c=0.3, nseg=M.n(8, 3), brk_b=(0.8 if k in (2, 9) else 0.0))
        cone(tm, V(x, -2.5, 2.0 + (4 if k in (3, 8) else 0)), V(x, -2.5, 0.0), 0.55, 4)
    for z in (12, 24, 34):
        beam(tm, rng, V(-11, -2.0, z), V(11, -2.0, z + (1.5 if z == 24 else 0)), 0.5, 0.5, up=(0, 1, 0), c=0.3, nseg=M.n(10, 4))
    # eboulis et vantail de porte brise
    with M.xf(T((0, -14, 0.8), 15, 86, 0)):
        for k in range(M.n(5, 3)):
            beam(wd, rng, V(-4, k * 2.0 - 4, 0), V(4 + rng.uniform(-1, 1), k * 2.0 - 4, 0), 1.0, 0.5, brk_a=0.8, brk_b=0.8, nseg=3)
    for _ in range(M.n(30, 10)):
        a = rng.uniform(0, TAU)
        r = rng.uniform(14, 34)
        s = rng.uniform(2.5, 6)
        block(M.bm("Rock" if rng.random() < 0.4 else "Wall"), rng, V(32 + math.cos(a) * r * 0.8, math.sin(a) * r * 0.8, s * 0.3), (s * 1.3, s, s * 0.8), yaw=rng.uniform(0, 360), tilt=rng.uniform(-20, 20), sub=0, rough=0.06, chips=3)
    moss_on(M, rng, 20, (-60, 60), (-12, 12), (4, 50), (2, 5), nrm=(0, -1, 0))
    for s0 in (-1, 1):
        pass
    rubble(M, rng, "Rock", (0, -6), 62, 18, 0.8, 3.2)


# ---------------------------------------------------------------- ponts


def bridge(M, rng, spans, Ru, pier_w, W, deck_z, parapet=True, broken=None, nwall_th=None):
    """Pont a arches (axe X) : piles + tympans en moellons perces + claveaux + tablier dalle + parapets."""
    Ltot = spans * (2 * Ru + pier_w) + pier_w
    x_start = -Ltot / 2
    cz = deck_z - 3.0 - Ru - 3.6   # centre des arches (nait au-dessus de la base)
    cz = 8.0
    centers = [x_start + pier_w + Ru + i * (2 * Ru + pier_w) for i in range(spans)]
    top_h = deck_z

    def holes(x, z):
        for c in centers:
            if (x - c) ** 2 + (z - cz) ** 2 < Ru ** 2 and z >= cz:
                return True
            if abs(x - c) < Ru and z < cz:
                return True
        return False
    brk = broken(rng) if broken else None
    masonry(M, rng, "Wall", Ltot, deck_z - 2.0, W - 2.4, 2.6, 5.4, top=(brk[0] if brk else None), holes=holes, chips=2, sub=msub(M))
    for i, c in enumerate(centers):
        miss = brk[1].get(i, ()) if brk else ()
        voussoirs(M, rng, "Stone", c, cz, Ru, 3.0, W - 1.2, 0, 180, 15, missing=miss)
    # avant-becs triangulaires sur les piles
    for k in range(spans + 1):
        x = x_start + pier_w / 2 + k * (2 * Ru + pier_w)
        for sd in (-1, 1):
            if brk and k in brk[2]:
                continue
            sweep(M.bm("Stone"), [V(x, sd * (W / 2 - 0.4), 0.0), V(x, sd * (W / 2 + 4.0), 0.0), V(x, sd * (W / 2 + 4.0), 0.0)] if False else
                  [V(x, sd * (W / 2 - 0.6), 0), V(x, sd * (W / 2 - 0.6), cz - 1.0)], lambda i, t: rrect(pier_w * 0.5, 1.2, 0.3), up=(0, 1, 0), apex0=0)
            cone(M.bm("Stone"), V(x, sd * (W / 2 - 0.6), 0.2), V(x, sd * (W / 2 + 4.2), 0.2), pier_w * 0.45, 4)
    # tablier : dalles
    ns = int(Ltot / 6)
    for i in range(ns):
        x = x_start + Ltot * (i + 0.5) / ns
        if brk and brk[3](x):
            continue
        for sy in (-1, 1):
            block(M.bm("Stone"), rng, V(x, sy * W / 4, deck_z - 0.6), (Ltot / ns * 0.985, W / 2 * 0.99, 1.4), tilt=rng.uniform(-0.8, 0.8), sub=msub(M), rough=0.015, chips=2, rnd=8.0)
    # parapets
    if parapet:
        for sy in (-1, 1):
            for i in range(ns):
                x = x_start + Ltot * (i + 0.5) / ns
                if brk and brk[3](x):
                    continue
                if rng.random() < 0.18:
                    continue
                h = 4.0 if rng.random() > 0.3 else 2.2
                block(M.bm("Wall"), rng, V(x, sy * (W / 2 - 0.9), deck_z + h / 2 - 0.2), (Ltot / ns * 0.97, 1.8, h), sub=msub(M), rough=0.02, chips=3, rnd=7.0)
    return Ltot, centers, cz


@model("pont_antique_arches", RUINES + ["vallee_fluviale", "falaises_calcaires"], "Pont antique de 110 studs a trois arches : piles a avant-becs, tympans en moellons, tablier dalle, parapets ebreches.", RUIN_PAL, cat="pont", center=True)
def m_pont(M, rng):
    Ltot, centers, cz = bridge(M, rng, 3, 12.0, 6.0, 22.0, 26.0)
    moss_on(M, rng, 18, (-50, 50), (-9, 9), (26, 28), (2, 4.5))
    moss_on(M, rng, 10, (-50, 50), (-11.2, -11.0), (3, 20), (2, 4), nrm=(0, -1, 0))
    rubble(M, rng, "Rock", (0, 0), 46, 12, 0.8, 2.6)
    for c in centers:
        for sy in (-1, 1):
            ico(M.bm("Rock"), rng, V(c + rng.uniform(-5, 5), sy * 15, 0.3), (4.2, 3.2, 1.2), 1, 0.3)


@model("pont_effondre", RUINES + ["vallee_fluviale", "foret_petrifiee"], "Pont de 80 studs effondre en son milieu : deux arches restantes, claveaux et dalles tombes, parapets rompus.", RUIN_PAL, cat="pont", center=True)
def m_pont_eff(M, rng):
    def broken(rg):
        sd = rg.random() * 30
        # arche 1 (centrale) manque partiellement ; l'arche 2 est a demi ecroulee
        def top(x):
            if -6 < x < 16:
                return 9.0 + 3 * fbm3(V(x * 0.3, 1, 2), sd, 1) + 0.0
            if 16 <= x < 26:
                return 9.0 + (x - 16) * 1.6
            return 24.0
        return top, {1: tuple(range(5, 15)), 0: ()}, (), (lambda x: -10 < x < 22)
    Ltot, centers, cz = bridge(M, rng, 3, 11.0, 6.0, 20.0, 24.0, broken=broken)
    for _ in range(M.n(18, 6)):
        x = rng.uniform(-30, 26)
        s = rng.uniform(2, 5.5)
        block(M.bm("Stone" if rng.random() < 0.5 else "Wall"), rng, V(x, rng.uniform(-12, 12), s * 0.4), (s * 1.5, s * 1.2, s), yaw=rng.uniform(0, 360), tilt=rng.uniform(-30, 30), roll=rng.uniform(-30, 30),
              sub=msub(M), rough=0.05, chips=3)
    moss_on(M, rng, 12, (-44, -8), (-9, 9), (24, 26), (2, 4))
    rubble(M, rng, "Rock", (0, 0), 44, 14, 0.8, 2.8)

# ----------------------------------------------------------------------------------------------
# Production, export, LOD, manifeste, apercu
# ----------------------------------------------------------------------------------------------
MODEL_TRI_LIMIT = 20000


def build_model(m, fast):
    """Construit les pieces d'un modele ; reduit le detail si le budget est depasse."""
    q = 0.6 if fast else 1.0
    for _ in range(6):
        rng = random.Random(f"{m['name']}-1")
        M = Mdl(m["name"], m["pal"], q)
        m["fn"](M, rng)
        M.finish(center=m["center"])
        tris = {k: p.tris() for k, p in M.parts.items() if not p.empty()}
        if max(tris.values()) <= PART_TRI_LIMIT and sum(tris.values()) <= MODEL_TRI_LIMIT and len(tris) <= 6:
            return M.parts, tris, q
        for p in M.parts.values():
            p.bm.free()
        print(f"   budget depasse ({sum(tris.values())}, {len(tris)} pieces), q {q:.2f} -> {q * 0.8:.2f}", flush=True)
        q *= 0.8
    raise RuntimeError(f"{m['name']}: budget de triangles impossible a tenir")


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


def export_model(m, parts):
    name = m["name"]
    reset()
    root = instantiate(parts, name)
    export_glb(os.path.join(OUT, name + ".glb"))
    lod = make_lod(root)
    export_glb(os.path.join(OUT, name + "_LOD1.glb"))
    return lod


def update_manifest(entries, partial):
    path = os.path.join(OUT, "manifeste.json")
    data = {}
    if partial and os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    old = {e["nom"]: e for e in data.get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    order = [mm["name"] for mm in MODELS]
    data = {
        "version": 1,
        "domaine": "ruines_bataille",
        "unite": "1 unite = 1 stud, pied en (0,0,0), Z haut dans Blender (GLB : Y haut)",
        "pieces": {"Stone": "pierre taillee, os, dalles", "Rock": "roche brute, tertres, gravats", "Wood": "bois : hampes, poutres, planches",
                   "Trim": "metal : lames, ferrures, cerclages", "Accent": "rouille, cuir, etoffe, mousse",
                   "Glow": "runes faibles (futur Neon)", "Wall": "maconnerie, murs"},
        "modeles": [old[n] for n in order if n in old],
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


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


def render_sheet(items, path, cols, fast):
    """Planche : chaque modele est ramene a la meme taille apparente (la taille reelle est dans le manifeste)."""
    reset()
    scene = bpy.context.scene
    cellx, celly, target = 11.5, 16.5, 8.2
    rows = math.ceil(len(items) / cols)
    for i, (name, snap, box) in enumerate(items):
        r, c = divmod(i, cols)
        x0 = (c - (cols - 1) / 2) * cellx
        y0 = ((rows - 1) / 2 - r) * celly
        dx, dy, dz = box[1] - box[0], box[3] - box[2], box[5] - box[4]
        s = target / max(dx, dy, dz * 0.95, 1e-6)
        cx, cy = (box[0] + box[1]) / 2, (box[2] + box[3]) / 2
        parts = {}
        for k, (rgb, faces) in snap.items():
            pt = Part(k, rgb)
            for f in faces:
                pt.poly([Vector(((x - cx) * s, (y - cy) * s, z * s)) for x, y, z in f])
            parts[k] = pt
        # le Glow est rendu emissif pour la lisibilite
        instantiate(parts, name, (x0, y0, 0))
        label(f"{name} {max(dx, dy, dz):.0f}", (x0, y0 - 4.3, 0.2), 0.5)
    for ob in bpy.data.objects:
        if ob.name == "Glow" or ob.name.startswith("Glow"):
            m = ob.data.materials[0]
            bs = m.node_tree.nodes["Principled BSDF"]
            bs.inputs["Emission Color"].default_value = bs.inputs["Base Color"].default_value
            bs.inputs["Emission Strength"].default_value = 1.6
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
    ground_me = bpy.data.meshes.new("sol")
    s = 400
    ground_me.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("sol")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (150, 142, 120)], 1)
    ground_me.materials.append(gm)
    scene.collection.objects.link(bpy.data.objects.new("sol", ground_me))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    el = math.radians(30)
    width = cols * cellx
    vert = (rows * celly * math.sin(el) + target * math.cos(el)) * 1.04
    cam.data.ortho_scale = max(width * 1.03, vert * res[0] / res[1])
    target_pt = Vector((0, 0, target * 0.18))
    cam.location = target_pt + Vector((0, -math.cos(el), math.sin(el))) * 200
    cam.rotation_euler = (target_pt - cam.location).to_track_quat("-Z", "Y").to_euler()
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
    return dict(only=only or None, no_render="--no-render" in a, fast="--fast" in a, prev=val("--prev-out", PREVIEW),
                cols=int(val("--cols", 9)), noexport="--no-export" in a)


def main():
    t0 = time.time()
    opt = cli()
    os.makedirs(OUT, exist_ok=True)
    names = [m["name"] for m in MODELS]
    assert len(set(names)) == len(names), "noms en double"
    if opt["only"]:
        unknown = opt["only"] - set(names)
        assert not unknown, f"modeles inconnus : {sorted(unknown)}"
    entries, sheet = [], []
    for m in MODELS:
        if opt["only"] and m["name"] not in opt["only"]:
            continue
        t1 = time.time()
        parts, tris, q = build_model(m, opt["fast"])
        snap = snapshot(parts)
        box = bbox_of(snap)
        colors = {k: list(p.rgb) for k, p in parts.items() if not p.empty()}
        if opt["noexport"]:
            lod = {}
            for p in parts.values():
                p.bm.free()
        else:
            lod = export_model(m, parts)
        total = sum(tris.values())
        entries.append({
            "nom": m["name"], "categorie": m["cat"], "fichier": m["name"] + ".glb", "lod_fichier": m["name"] + "_LOD1.glb",
            "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(lod.values()), **lod},
            "taille": [round(box[1] - box[0], 1), round(box[3] - box[2], 1), round(box[5] - box[4], 1)],
            "couleurs_defaut": colors, "biomes": m["biomes"], "notes": m["notes"] + (" [mode rapide]" if opt["fast"] else ""),
        })
        sheet.append((m["name"], snap, box))
        print(f"{m['name']:28s} {total:6d} tris  LOD {sum(lod.values()):5d}  taille {entries[-1]['taille']}  {tris}  {time.time() - t1:4.1f}s", flush=True)
    if not opt["noexport"]:
        update_manifest(entries, partial=bool(opt["only"]))
    print(f"== {len(entries)} modeles, max {max(e['triangles']['total'] for e in entries)} triangles, {time.time() - t0:.0f}s", flush=True)
    if not opt["no_render"]:
        render_sheet(sheet, opt["prev"], min(opt["cols"], len(sheet)), opt["fast"])
        print("apercu", opt["prev"], f"{time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
