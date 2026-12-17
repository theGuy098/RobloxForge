"""Decor des biomes fantastiques et souterrains d'Orrevane (Blender 5.3, bpy).

Usage (depuis la racine du depot, Git Bash, toujours via le limiteur) :
    bash tools/blender_run.sh art/blender/carte/fantastique.py -- --fast
    bash tools/blender_run.sh art/blender/carte/fantastique.py -- --only champi_pois_geant --no-render
    bash tools/blender_run.sh art/blender/carte/fantastique.py

Options : --only a,b  --no-render  --fast (detail reduit, rendu rapide)  --prev-out <png>  --cols N  --debug-back

Sortie : art/export/carte/fantastique/<nom>.glb + <nom>_LOD1.glb + manifeste.json, art/preview/carte/fantastique.png.
1 unite = 1 stud, Z haut, base a z = 0 (stalactites : ancrage au plafond a z = 0, elles pendent vers -Z).
Pieces (une piece = un materiau uniforme, sans texture) : Trunk, Foliage_A, Foliage_B, Accent, Glow, Rock, RockB, Moss.
Technique : lathe et lofts de profils (chapeaux, pieds, iles), lamelles en eventail de faces, racines en tubes balayes,
enveloppes convexes pour les blocs, bruit mathutils multi-octaves, peau de mousse recopiee sur les faces hautes.
Graine par modele : random.Random("<nom>-1").
"""
import bisect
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
OUT = os.path.join(ART, "export", "carte", "fantastique")
PREVIEW = os.path.join(ART, "preview", "carte", "fantastique.png")
TAU = math.tau
PART_TRI_LIMIT = 10000
MODEL_TRI_LIMIT = 20000

COL = {
    "Trunk": (226, 208, 196), "Foliage_A": (196, 150, 170), "Foliage_B": (126, 66, 132), "Accent": (232, 214, 222),
    "Glow": (186, 112, 255), "Rock": (112, 108, 116), "RockB": (84, 80, 92), "Moss": (78, 118, 80),
}
SMOOTH_DEFAULT = ("Trunk", "Foliage_A", "Foliage_B", "Moss")
MODELS = []


def reg(name, fn, biomes, notes, colors=None, smooth=None, size=None):
    MODELS.append({"name": name, "fn": fn, "biomes": biomes, "notes": notes, "colors": colors or {},
                   "smooth": SMOOTH_DEFAULT if smooth is None else tuple(smooth)})


class Parts(dict):
    def __init__(self, colors, smooth):
        super().__init__()
        self.colors, self.smooth = colors, smooth

    def __missing__(self, key):
        p = Part(key, tuple(self.colors[key]), smooth=key in self.smooth)
        self[key] = p
        return p


# ----------------------------------------------------------------------------------------------
# Outils de base
# ----------------------------------------------------------------------------------------------
def V(x=0.0, y=0.0, z=0.0):
    return Vector((x, y, z))


def noise_off(rng):
    return V(rng.uniform(0, 90), rng.uniform(0, 90), rng.uniform(0, 90))


def fbm(p, octaves=3):
    a, s, f, tot = 1.0, 0.0, 1.0, 0.0
    for _ in range(octaves):
        s += a * noise.noise(p * f)
        tot += a
        a *= 0.5
        f *= 2.0
    return s / tot


def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def dirv(th, z=0.0):
    return V(math.cos(th), math.sin(th), z)


def cr(pts, n):
    """Spline Catmull-Rom sur des points (tuples ou Vector), n echantillons."""
    pts = [Vector(p) for p in pts]
    m = len(pts) - 1
    out = []
    for i in range(n):
        f = i / (n - 1) * m
        k = min(int(f), m - 1)
        t = f - k
        p0, p1, p2, p3 = pts[max(k - 1, 0)], pts[k], pts[k + 1], pts[min(k + 2, m)]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    return out


def prof_fn(ctrl):
    smp = cr([(a, b) for a, b in ctrl], 160)
    us, zs, mx = [], [], -1.0
    for p in smp:
        mx = max(mx, p.x)
        us.append(mx)
        zs.append(p.y)

    def f(u):
        u = min(max(u, 0.0), 1.0)
        i = bisect.bisect_left(us, u)
        if i <= 0:
            return zs[0]
        if i >= len(us):
            return zs[-1]
        t = (u - us[i - 1]) / max(us[i] - us[i - 1], 1e-9)
        return zs[i - 1] * (1 - t) + zs[i] * t
    return f


def fc(P, vs):
    try:
        return P.bm.faces.new(vs)
    except ValueError:
        return None


def loft(P, rings, closed=True, cap0=False, cap1=False):
    """Rings de points (liste de listes de Vector). Du bas vers le haut, theta anti-horaire : normales vers l'exterieur."""
    vr = [[P.v(p) for p in ring] for ring in rings]
    for a, b in zip(vr, vr[1:]):
        na, nb = len(a), len(b)
        if na == nb and na > 1:
            for k in range(na if closed else na - 1):
                j = (k + 1) % na
                fc(P, (a[k], a[j], b[j], b[k]))
        elif nb == 1 and na > 1:
            for k in range(na):
                fc(P, (a[k], a[(k + 1) % na], b[0]))
        elif na == 1 and nb > 1:
            for k in range(nb):
                fc(P, (b[(k + 1) % nb], b[k], a[0]))
    if cap0 and len(vr[0]) >= 3:
        fc(P, vr[0][::-1])
    if cap1 and len(vr[-1]) >= 3:
        fc(P, vr[-1])
    return vr


def lathe(P, prof, sides, fn=None, base=None, cap0=False, cap1=False):
    base = base if base is not None else V()
    rings = []
    for i, (r, z) in enumerate(prof):
        if r < 1e-6:
            rings.append([base + (fn(0.0, r, z, i) if fn else V(0, 0, z))])
            continue
        ring = []
        for k in range(sides):
            th = k / sides * TAU
            ring.append(base + (fn(th, r, z, i) if fn else V(r * math.cos(th), r * math.sin(th), z)))
        rings.append(ring)
    return loft(P, rings, cap0=cap0, cap1=cap1)


def sheet(P, nu, nv, fn, flip=False):
    """Grille (nu+1) x (nv+1) ; normale = e_u x e_v (flip inverse)."""
    rows = [[fn(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)]
    vr = [[P.v(p) for p in row] for row in rows]
    for a, b in zip(vr, vr[1:]):
        for i in range(nu):
            q = (a[i], a[i + 1], b[i + 1], b[i])
            fc(P, q[::-1] if flip else q)
    return vr


def sweep(P, pts, radii, sides=6, mod=None, tip=True, cap0=True, flat=1.0, twist=0.0):
    pts = [Vector(p) for p in pts]
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    u = tans[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        t = tans[i]
        u = u - t * u.dot(t)
        u = u.normalized() if u.length > 1e-6 else t.orthogonal().normalized()
        w = t.cross(u)
        ring = []
        for k in range(sides):
            a = k / sides * TAU + twist * i
            r = max(radii[i], 0.01)
            if mod:
                r = mod(i, a, r)
            ring.append(pts[i] + (u * math.cos(a) + w * math.sin(a) * flat) * r)
        rings.append(ring)
    vr = loft(P, rings, cap0=cap0, cap1=not tip)
    if tip:
        apex = P.v(pts[-1] + tans[-1] * max(radii[-1], 0.05) * 0.9)
        for k in range(sides):
            fc(P, (vr[-1][k], vr[-1][(k + 1) % sides], apex))
    return vr


def hull(P, pts):
    vs = [P.v(p) for p in pts]
    res = bmesh.ops.convex_hull(P.bm, input=vs)
    junk = list({id(g): g for g in res.get("geom_interior", []) + res.get("geom_unused", [])}.values())
    junk = list(set(junk))
    if junk:
        bmesh.ops.delete(P.bm, geom=junk, context="VERTS")
    return vs


def block(P, rng, c, h, rot=None, bev=0.0, jit=0.0):
    """Bloc chanfreine (enveloppe convexe de 24 points) ; h = demi-dimensions."""
    c = Vector(c)
    h = Vector(h)
    b = min(bev, min(h) * 0.9)
    pts = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                for k in range(3 if b > 0 else 1):
                    p = V(sx * h.x, sy * h.y, sz * h.z)
                    if b > 0:
                        p[k] -= sx * b if k == 0 else (sy * b if k == 1 else sz * b)
                    if jit:
                        p += V(rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)) * jit
                    pts.append((rot @ p if rot is not None else p) + c)
    return hull(P, pts)


def blob(P, rng, c, size, sub=2, rough=0.22, o=None, zmin=None):
    s = size if isinstance(size, (tuple, list)) else (size, size, size)
    g = bmesh.ops.create_icosphere(P.bm, subdivisions=sub, radius=1.0)
    o = o if o is not None else noise_off(rng)
    for v in g["verts"]:
        d = v.co.normalized()
        k = 1 + rough * fbm(d * 1.7 + o, 2) * 1.4
        p = V(d.x * s[0] * k, d.y * s[1] * k, d.z * s[2] * k)
        if zmin is not None and p.z < zmin:
            p.z = zmin
        v.co = Vector(c) + p
    return g["verts"]


def rock(P, rng, c, size, sub=2, rough=0.25, cuts=5, cutd=0.72, zmin=-0.4, o=None):
    s = size if isinstance(size, (tuple, list)) else (size, size, size)
    g = bmesh.ops.create_icosphere(P.bm, subdivisions=sub, radius=1.0)
    o = o if o is not None else noise_off(rng)
    planes = []
    for _ in range(cuts):
        n = V(rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.8)).normalized()
        planes.append((n, cutd * rng.uniform(0.75, 1.0)))
    for v in g["verts"]:
        d = v.co.normalized()
        p = d * (1 + rough * fbm(d * 1.5 + o, 3) * 1.5)
        for n, dd in planes:
            sd = p.dot(n)
            if sd > dd:
                p -= n * (sd - dd)
        p = V(p.x * s[0], p.y * s[1], p.z * s[2])
        if zmin is not None and p.z < zmin * s[2]:
            p.z = zmin * s[2]
        v.co = Vector(c) + p
    return g["verts"]


def octa(P, p, s, rng=None, sq=(1, 1, 1.5)):
    M = Matrix.Rotation(rng.uniform(0, TAU), 3, "Z") if rng else Matrix.Identity(3)
    px, nx = P.v(Vector(p) + M @ V(s * sq[0], 0, 0)), P.v(Vector(p) + M @ V(-s * sq[0], 0, 0))
    py, ny = P.v(Vector(p) + M @ V(0, s * sq[1], 0)), P.v(Vector(p) + M @ V(0, -s * sq[1], 0))
    T, B = P.v(Vector(p) + V(0, 0, s * sq[2])), P.v(Vector(p) + V(0, 0, -s * sq[2]))
    for f in ((px, py, T), (py, nx, T), (nx, ny, T), (ny, px, T), (py, px, B), (nx, py, B), (ny, nx, B), (px, ny, B)):
        fc(P, f)


def crystal(P, rng, base, d, L, r, sides=6, taper=0.92, jit=0.12, tipf=0.22):
    """Prisme a facettes et pointe a 3 pans. d = axe, base au point donne."""
    d = Vector(d).normalized()
    u = d.orthogonal().normalized()
    w = d.cross(u)
    base = Vector(base)
    off = rng.uniform(0, TAU)
    rings = []
    for z, rr in ((0.0, 1.0), (0.45, 1.0 * taper + 0.04), (1.0 - tipf, taper)):
        ring = []
        for k in range(sides):
            a = off + k / sides * TAU
            j = 1 + rng.uniform(-jit, jit)
            ring.append(base + d * (L * z) + (u * math.cos(a) + w * math.sin(a)) * r * rr * j)
        rings.append(ring)
    vr = loft(P, rings, cap0=True)
    tip = P.v(base + d * L + (u * rng.uniform(-0.25, 0.25) + w * rng.uniform(-0.25, 0.25)) * r)
    inner = [P.v(base + d * (L * (1 - tipf * 0.45)) + (u * math.cos(off + k / sides * TAU) + w * math.sin(off + k / sides * TAU)) * r * taper * 0.42) for k in range(sides)]
    loft_ring = vr[-1]
    for k in range(sides):
        j = (k + 1) % sides
        fc(P, (loft_ring[k], loft_ring[j], inner[j], inner[k]))
        fc(P, (inner[k], inner[j], tip))


def cluster(P, rng, c, n, lrange, rrange, spread=1.0, up=1.0, sides=6, tilt=0.55):
    for _ in range(n):
        a = rng.uniform(0, TAU)
        rr = spread * math.sqrt(rng.random())
        d = V(math.cos(a) * rng.uniform(0.05, tilt), math.sin(a) * rng.uniform(0.05, tilt), up).normalized()
        crystal(P, rng, Vector(c) + V(math.cos(a) * rr, math.sin(a) * rr, 0), d, rng.uniform(*lrange), rng.uniform(*rrange), sides)


def cover(src, dst, rng, o, nzmin=0.55, lift=0.3, thr=-0.12, fscale=0.09, nzmax=2.0):
    """Peau (mousse, calcite...) recopiee sur les faces tournees vers le haut de src ; bords poses sur la roche."""
    bm = src.bm
    bm.normal_update()
    sel = set()
    for f in bm.faces:
        n = f.normal
        if nzmin <= n.z <= nzmax and fbm(f.calc_center_median() * fscale + o, 2) > thr:
            sel.add(f)
    if not sel:
        return
    vmap = {}
    for f in sel:
        for v in f.verts:
            if v.index not in vmap:
                inner = all(lf in sel for lf in v.link_faces)
                k = lift * (0.7 + 0.6 * (0.5 + fbm(v.co * 0.35 + o, 2))) if inner else 0.0
                nrm = v.normal.copy()
                nrm.z = max(nrm.z, 0.2)
                vmap[v.index] = dst.v(v.co + nrm.normalized() * k)
    bm.verts.ensure_lookup_table()
    for f in sel:
        fc(dst, [vmap[v.index] for v in f.verts])


def retarget(src, dst, pred):
    """Deplace de src vers dst les faces qui verifient pred(face)."""
    bm = src.bm
    bm.normal_update()
    mv = [f for f in bm.faces if pred(f)]
    for f in mv:
        dst.face([dst.v(v.co) for v in f.verts])
    if mv:
        bmesh.ops.delete(bm, geom=mv, context="FACES_ONLY")
        clean(src)


def clean(P):
    loose = [v for v in P.bm.verts if not v.link_faces]
    if loose:
        bmesh.ops.delete(P.bm, geom=loose, context="VERTS")


def spores(P, rng, c, rad, n, size, z0, z1):
    for _ in range(n):
        a = rng.uniform(0, TAU)
        r = rad * math.sqrt(rng.random())
        s = size * rng.uniform(0.35, 1.0) ** 1.5 * 1.4
        octa(P, Vector(c) + V(r * math.cos(a), r * math.sin(a), rng.uniform(z0, z1)), s, rng, (0.8, 0.8, 1.5))


# ----------------------------------------------------------------------------------------------
# Champignons
# ----------------------------------------------------------------------------------------------
CAP_PROF = {
    "dome": [(0, 1.0), (0.12, 0.99), (0.3, 0.94), (0.5, 0.83), (0.7, 0.64), (0.85, 0.42), (0.95, 0.18), (1.0, 0.0)],
    "flat": [(0, 1.0), (0.05, 0.97), (0.12, 0.80), (0.22, 0.52), (0.4, 0.40), (0.62, 0.28), (0.82, 0.16), (1.0, 0.0)],
    "bell": [(0, 1.0), (0.25, 0.985), (0.5, 0.92), (0.7, 0.78), (0.85, 0.55), (0.94, 0.28), (1.0, 0.0)],
    "conic": [(0, 1.0), (0.2, 0.8), (0.5, 0.5), (0.8, 0.18), (1.0, 0.0)],
}


class Cap:
    def __init__(s, rng, o, co, R, H, kind, tilt=(0.0, 0.0), rim_wave=0.06, rim_n=5, ribs=(0, 0.0), thick=0.05, ur=0.45,
                 wall=0.0, gmax=0.3, umbo=0.0):
        s.o, s.co, s.R, s.H = o, Vector(co), R, H
        s.zp = prof_fn(CAP_PROF[kind])
        s.M = Matrix.Rotation(tilt[0], 3, "X") @ Matrix.Rotation(tilt[1], 3, "Y")
        s.rw, s.rn, s.rb, s.th, s.ur, s.wall, s.gmax, s.umbo = rim_wave, rim_n, ribs, thick, ur, wall, gmax, umbo
        s.ph = rng.uniform(0, TAU)

    def rimf(s, th):
        return 1 + s.rw * (1.1 * fbm(dirv(th) * 1.7 + s.o, 2) + 0.45 * math.sin(s.rn * th + s.ph))

    def G(s, p):
        return s.co + s.M @ p

    def rad(s, u, th):
        ru = u * (1 + (s.rimf(th) - 1) * u ** 3)
        if s.rb[0]:
            ru *= 1 + s.rb[1] * math.cos(s.rb[0] * th) * sstep(0.3, 0.95, u)
        return s.R * ru

    def outer(s, u, th):
        r = s.rad(u, th)
        z = s.H * s.zp(u)
        if s.umbo:
            z += s.umbo * s.H * math.exp(-(u / 0.16) ** 2)
        return V(r * math.cos(th), r * math.sin(th), z)

    def zpl(s, u):
        return -0.4 * s.th * s.H + s.H * s.ur * 0.28 * (1 - u) ** 1.5

    def zus(s, u):
        z = s.zpl(u) + s.H * (0.012 + s.ur * 0.55 * (1 - u) ** 1.2)
        if s.wall > 0:
            z = min(z, s.H * s.zp(u) - s.wall * (1 + 2.4 * (1 - s.zp(u))))
        return z

    def zfree(s, u):
        return max(s.zpl(u), s.zus(u) - s.gmax * s.H)

    def under(s, u, th):
        r = s.rad(u, th)
        return V(r * math.cos(th), r * math.sin(th), s.zus(u))

    def frame(s, u, th):
        """Point global, normale sortante, tangentes (radiale e_u, orthoortale e_t) du dessus."""
        e = 0.012
        p = s.G(s.outer(u, th))
        pu = s.G(s.outer(min(1.0, u + e), th)) - s.G(s.outer(max(0.0, u - e), th))
        pt = s.G(s.outer(u, th + 0.02)) - s.G(s.outer(u, th - 0.02))
        eu, et = pu.normalized(), pt.normalized()
        n = eu.cross(et)
        if n.z < 0:
            n = -n
        return p, n.normalized(), eu, et, pu.length / (2 * e), pt.length / 0.04


def mushroom(P, rng, o, base, H, sr, R, capH, kind="dome", *, lean=(0.0, 0.0), tilt=(0.0, 0.0), q=1.0, sides=40, rows=22,
             ngill=80, gsegs=5, gills=True, ring=0.0, spots=0, spot_size=(0.05, 0.1), scales=0, rays=0, rim_wave=0.06,
             ribs=(0, 0.0), umbo=0.0, thick=0.05, ur=0.45, wall=0.0, gmax=0.3, drops=0, spore_n=0, roots=6, mossn=0,
             sprof=None, flakes=0, stem_sides=24, stem_rows=16, rim_n=5, glow_gills=False, spore_col=True, ring_w=3.0,
             stemkey="Trunk", capkey="Foliage_B", underkey="Foliage_A", dotkey="Accent", glowkey="Glow", mosskey="Moss"):
    S = lambda n, m=4: max(m, int(round(n * q)))  # noqa: E731
    base = Vector(base)
    z0 = H - capH
    lx, ly = lean
    off = lambda z: V(lx, ly, 0) * (min(z, z0) / max(z0, 1e-6)) ** 1.7  # noqa: E731
    co = base + off(z0) + V(0, 0, z0)
    cap = Cap(rng, o, co, R, capH, kind, tilt, rim_wave, rim_n, ribs, thick, ur, wall, gmax, umbo)
    u_st = min(0.45, sr * 1.08 / R)
    top_pt = cap.G(V(0, 0, cap.zus(u_st) + 0.06 * capH))
    SP = prof_fn(sprof or [(0, 1.9), (0.06, 1.5), (0.2, 1.05), (0.55, 0.9), (0.9, 1.0), (1.0, 1.08)])
    # ---- pied
    n = S(stem_rows, 6)
    pts, rad = [], []
    for i in range(n + 1):
        t = i / n
        z = z0 * t
        sw = V(fbm(V(t * 2.0, 0.3, 0) + o, 2), fbm(V(0.3, t * 2.0, 1) + o, 2), 0) * sr * 0.28 * math.sin(math.pi * t)
        pts.append(base + off(z) + V(0, 0, z) + sw)
        rad.append(sr * SP(t * 0.97))
    pts.append(top_pt)
    rad.append(sr * SP(1.0))
    sph = rng.uniform(0, TAU)

    def smod(i, a, r):
        t = i / max(n, 1)
        return r * (1 + 0.045 * math.sin(7 * a + sph + 2.0 * t) + 0.05 * fbm(V(math.cos(a), math.sin(a), t * 3.0) * 1.3 + o, 2)
                    + 0.03 * math.sin(15 * a + 5.0 * t))
    sweep(P[stemkey], pts, rad, S(stem_sides, 8), smod, tip=False)
    # ecailles basses (flocons)
    for _ in range(S(flakes, 0) if flakes else 0):
        t = rng.uniform(0.02, 0.3)
        a = rng.uniform(0, TAU)
        i = min(int(t * n), n - 1)
        c = pts[i].lerp(pts[i + 1], t * n - i)
        r = sr * SP(t) * 1.04
        w = sr * rng.uniform(0.06, 0.12)
        h = sr * rng.uniform(0.15, 0.3)
        ea = V(-math.sin(a), math.cos(a), 0)
        rd = V(math.cos(a), math.sin(a), 0)
        p = c + rd * r
        fc(P[stemkey], (P[stemkey].v(p - ea * w), P[stemkey].v(p + ea * w), P[stemkey].v(p + V(0, 0, h) + rd * h * 0.45)))
    # ---- anneau (jupe)
    if ring > 0:
        zr = H * ring
        tr = max(0.02, min(0.97, zr / z0 if z0 else 0.5))
        rs = sr * SP(tr)
        i = min(int(tr * n), n - 1)
        cc = pts[i].lerp(pts[i + 1], tr * n - i)
        rr = rs * ring_w
        prof = [(rs * 1.0, -0.15 * rs), (rr * 0.75, -0.75 * rs), (rr, -1.1 * rs), (rr * 0.99, -0.95 * rs), (rr * 0.72, -0.42 * rs), (rs * 1.03, 0.25 * rs)]
        ph2 = rng.uniform(0, TAU)

        def rfn(th, r, z, k):
            wgt = sstep(1.5, 2.5, k) if k < 3 else 1.0 - 0.0 * (k - 3)
            pl = 1 + 0.09 * math.cos(18 * th + ph2) * wgt + 0.14 * fbm(dirv(th) * 2.0 + o, 2) * wgt
            return V(r * pl * math.cos(th), r * pl * math.sin(th), z + (0.12 * rs * math.cos(18 * th + ph2) if k in (2, 3) else 0))
        lathe(P[stemkey], prof, S(44, 14), rfn, base=cc)
    # ---- racines et mousse
    for k in range(S(roots, 0) if roots else 0):
        a = k / max(roots, 1) * TAU + rng.uniform(-0.3, 0.3)
        d = dirv(a)
        L = sr * rng.uniform(2.0, 3.4)
        r0 = sr * rng.uniform(0.28, 0.45)
        rp = [base + d * sr * 0.7 + V(0, 0, sr * 0.55)]
        for j in range(1, 7):
            tt = j / 6
            wig = V(fbm(V(j * 0.7, k, 0) + o, 2), fbm(V(k, j * 0.7, 3) + o, 2), 0) * sr * 0.35
            rp.append(base + d * (sr * 0.7 + L * tt) + wig + V(0, 0, sr * 0.55 * (1 - tt) ** 1.4 - sr * 0.12 * tt))
        sweep(P[stemkey], rp, [r0 * (1 - 0.9 * j / 6) for j in range(7)], 5)
    for k in range(S(mossn, 0) if mossn else 0):
        a = k / max(mossn, 1) * TAU + rng.uniform(-0.4, 0.4)
        c = base + dirv(a) * sr * rng.uniform(1.35, 2.2)
        sz = sr * rng.uniform(0.45, 0.8)
        blob(P[mosskey], rng, c + V(0, 0, sz * 0.1), (sz, sz * rng.uniform(0.8, 1.1), sz * 0.4), 2, 0.25, zmin=-sz * 0.15)
    # ---- dessous du chapeau : coque + lamelles
    Pu, Pc = P[underkey], P[capkey]
    nth = S(sides, 12)
    ths = [k / nth * TAU for k in range(nth)]
    m_under = S(8, 3)
    us = [u_st + (1 - u_st) * (i / m_under) ** 0.8 for i in range(m_under + 1)]
    loft(Pu, [[cap.G(cap.under(u, th)) for th in ths] for u in us])
    # bord
    rim = [[cap.G(cap.under(1.0, th)) for th in ths],
           [cap.G(V(cap.rad(1.0, th) * 1.014 * math.cos(th), cap.rad(1.0, th) * 1.014 * math.sin(th), cap.zus(1.0) * 0.5))
            for th in ths]]
    # ---- dessus : du bord vers l'apex
    nrow = S(rows, 8)
    us2 = [math.cos(i / nrow * math.pi / 2) for i in range(nrow + 1)]
    rings = list(rim)
    for u in us2:
        rings.append([cap.G(cap.outer(u, th)) for th in ths] if u > 1e-4 else [cap.G(cap.outer(0, 0))])
    loft(Pc, rings)
    # ---- lamelles
    if gills:
        ng = S(ngill, 10)
        gs = S(gsegs, 3)
        gk = P[glowkey] if glow_gills else Pu
        for k in range(ng):
            th = (k + rng.uniform(-0.3, 0.3)) / ng * TAU
            dth = 0.34 / ng * TAU * 0.5 * 0.5
            ra = [u_st * 1.05 + (0.985 - u_st * 1.05) * (i / gs) for i in range(gs + 1)]
            tp, bt = [], []
            for u in ra:
                zu = cap.zus(u)
                zf = cap.zfree(u) + 0.025 * capH * fbm(V(u * 6, th * 2, 0) + o, 2)
                zf = min(zf, zu - 0.005 * capH)
                tp.append(cap.under(u, th))
                bt.append(V(tp[-1].x, tp[-1].y, zf))
            tg = V(-math.sin(th), math.cos(th), 0) * (R * 0.0025 + 0.02)
            vt1 = [gk.v(cap.G(p + tg)) for p in tp]
            vb1 = [gk.v(cap.G(p + tg)) for p in bt]
            vt2 = [gk.v(cap.G(p - tg)) for p in tp]
            vb2 = [gk.v(cap.G(p - tg)) for p in bt]
            for i in range(gs):
                fc(gk, (vt1[i], vt1[i + 1], vb1[i + 1], vb1[i]))
                fc(gk, (vt2[i], vb2[i], vb2[i + 1], vt2[i + 1]))
                fc(gk, (vb1[i], vb1[i + 1], vb2[i + 1], vb2[i]))
            fc(gk, (vb2[-1], vb1[-1], vt1[-1], vt2[-1]))
    # ---- decor du dessus
    nrm_cache = {}

    def surf(u, th, lift=0.0):
        p, nn, eu, et, lu, lt = cap.frame(u, th)
        return p + nn * lift, nn, eu, et, lu, lt

    Pd = P[dotkey]
    for _ in range(S(spots, 0) if spots else 0):
        u = rng.uniform(0.08, 0.93) ** 0.8
        th = rng.uniform(0, TAU)
        p, nn, eu, et, lu, lt = surf(u, th)
        s = R * rng.uniform(*spot_size) * (1.0 - 0.35 * u)
        pos = []
        for k in range(10):
            a = k / 10 * TAU
            uu = min(0.995, max(0.01, u + s * math.cos(a) / lu))
            tt = th + s * math.sin(a) / max(lt * (uu / max(u, 1e-3)), 1e-3) * 1.0
            q_, nn2, *_ = cap.frame(uu, tt)
            pos.append(q_ + nn2 * s * 0.06)
        apex = Pd.v(p + nn * s * 0.5)
        vs = [Pd.v(x) for x in pos]
        for k in range(10):
            fc(Pd, (vs[k], vs[(k + 1) % 10], apex))
    for _ in range(S(scales, 0) if scales else 0):
        u = rng.uniform(0.12, 0.95)
        th = rng.uniform(0, TAU)
        p, nn, eu, et, lu, lt = surf(u, th)
        w = R * rng.uniform(0.006, 0.013) * (0.6 + u)
        h = w * rng.uniform(1.2, 2.0)
        fc(Pd, (Pd.v(p + et * w), Pd.v(p - et * w), Pd.v(p + nn * h * 0.3 + eu * h * 1.3)))
        fc(Pd, (Pd.v(p - et * w), Pd.v(p + et * w), Pd.v(p + nn * h * 0.5 + eu * h * 0.2 + V(0, 0, 0))))
    for k in range(S(rays, 0) if rays else 0):
        th = k / max(rays, 1) * TAU + rng.uniform(-0.05, 0.05)
        u0, u1 = rng.uniform(0.08, 0.2), rng.uniform(0.5, 0.9)
        m = 5
        L_, R_ = [], []
        for i in range(m + 1):
            u = lerp(u0, u1, i / m)
            p, nn, eu, et, lu, lt = surf(u, th, R * 0.004)
            w = R * 0.014 * (1 - 0.8 * i / m)
            L_.append(Pd.v(p - et * w))
            R_.append(Pd.v(p + et * w))
        for i in range(m):
            fc(Pd, (R_[i], L_[i], L_[i + 1], R_[i + 1]))
    if umbo and dotkey:
        p, nn, eu, et, lu, lt = surf(0.0, 0.0, R * 0.003)
        ringv = []
        for k in range(14):
            a = k / 14 * TAU
            uu = 0.12 * (1 + 0.15 * math.sin(3 * a))
            ringv.append(Pd.v(cap.G(cap.outer(uu, a) + V(0, 0, R * 0.004))))
        apex = Pd.v(cap.G(cap.outer(0.0, 0.0) + V(0, 0, R * 0.004)))
        for k in range(14):
            fc(Pd, (ringv[k], ringv[(k + 1) % 14], apex))
    # ---- gouttes lumineuses sous le bord, spores
    Pg = P[glowkey]
    for k in range(S(drops, 0) if drops else 0):
        th = k / max(drops, 1) * TAU + rng.uniform(-0.1, 0.1)
        top = cap.G(cap.under(0.99, th))
        ln = capH * rng.uniform(0.08, 0.2)
        bot = top + V(0, 0, -ln)
        sweep(Pg, [top, top.lerp(bot, 0.5) + V(0.0, 0, 0), bot], [R * 0.004 + 0.03, R * 0.003 + 0.03, R * 0.003 + 0.02], 4, tip=False)
        blob(Pg, rng, bot + V(0, 0, -R * 0.012), (R * 0.016, R * 0.016, R * 0.024), 1, 0.12)
    if spore_n:
        spores(Pg, rng, base + off(z0) * 0.5, R * 1.25, S(spore_n, 8), max(0.25, H * 0.0095), H * 0.1, H * 1.18)
    return cap


def firefly(P, rng, c, s, yaw=0.0, glowkey="Glow", bodykey="Trunk", wingkey="Foliage_B"):
    """Luciole : tete, thorax, abdomen lumineux, deux ailes, pattes et antennes."""
    c = Vector(c)
    M = Matrix.Rotation(yaw, 3, "Z")
    ax = M @ V(1, 0, 0)
    ay = M @ V(0, 1, 0)
    blob(P[bodykey], rng, c + ax * s * 0.95, (s * 0.38, s * 0.34, s * 0.34), 1, 0.08)
    blob(P[bodykey], rng, c + ax * s * 0.1, (s * 0.52, s * 0.4, s * 0.38), 1, 0.08)
    blob(P[glowkey], rng, c - ax * s * 0.95 + V(0, 0, -s * 0.12), (s * 0.78, s * 0.45, s * 0.42), 1, 0.06)
    for sd in (1, -1):
        w = [c + ax * s * 0.2 + V(0, 0, s * 0.3), c + ax * s * (0.5) + ay * sd * s * 1.2 + V(0, 0, s * 0.9),
             c - ax * s * 0.3 + ay * sd * s * 1.7 + V(0, 0, s * 1.1), c - ax * s * 0.8 + ay * sd * s * 1.0 + V(0, 0, s * 0.6)]
        pw = P[wingkey]
        vs = [pw.v(p) for p in w]
        fc(pw, vs if sd > 0 else vs[::-1])
        fc(pw, vs[::-1] if sd > 0 else vs)
        for k in range(3):
            lg = c + ax * s * (0.5 - 0.35 * k) + ay * sd * s * 0.22 - V(0, 0, s * 0.2)
            sweep(P[bodykey], [lg, lg + ay * sd * s * 0.4 + V(0, 0, -s * 0.5), lg + ay * sd * s * 0.55 + V(0, 0, -s * 1.0)],
                  [s * 0.05, s * 0.04, s * 0.025], 3)
        an = c + ax * s * 1.25 + V(0, 0, s * 0.2)
        sweep(P[bodykey], [an, an + ax * s * 0.5 + ay * sd * s * 0.3 + V(0, 0, s * 0.5), an + ax * s * 0.8 + ay * sd * s * 0.6 + V(0, 0, s * 0.7)],
              [s * 0.05, s * 0.035, s * 0.02], 3)


# ----------------------------------------------------------------------------------------------
# Production : modeles
# ----------------------------------------------------------------------------------------------

def m_lamelles(P, rng, q):
    o = noise_off(rng)
    mushroom(P, rng, o, (0, 0, 0), 90, 5.6, 40, 25, "dome", q=q, sides=64, rows=26, ngill=92, gsegs=6, ring=0.52, scales=300,
             rim_wave=0.07, spore_n=70, roots=8, mossn=7, lean=(3.0, 1.5), tilt=(0.05, -0.04), flakes=60, stem_sides=26, stem_rows=18)


reg("champi_lamelles_geant", m_lamelles, ["foret_champignons", "bois_feerique"],
    "Champignon geant 90 studs a chapeau a lamelles, jupe au pied, ecailles (Accent), spores Glow violettes.",
    {"Trunk": (226, 208, 194), "Foliage_A": (206, 150, 176), "Foliage_B": (122, 62, 130), "Accent": (216, 176, 214)})


def m_pois(P, rng, q):
    o = noise_off(rng)
    mushroom(P, rng, o, (0, 0, 0), 70, 5.0, 32, 22, "dome", q=q, sides=60, rows=24, ngill=70, gsegs=5, spots=64, spot_size=(0.05, 0.11),
             rim_wave=0.05, spore_n=60, roots=8, mossn=6, lean=(-2.0, 2.5), tilt=(-0.05, 0.05), flakes=90, stem_sides=26, stem_rows=16, thick=0.07)


reg("champi_pois_geant", m_pois, ["foret_champignons", "bois_feerique"],
    "Champignon geant 70 studs a chapeau a pois (Accent), pied ecailleux, lamelles, spores Glow.",
    {"Trunk": (238, 228, 210), "Foliage_A": (240, 214, 200), "Foliage_B": (198, 54, 92), "Accent": (252, 240, 226)})


def m_parasol(P, rng, q):
    o = noise_off(rng)
    mushroom(P, rng, o, (0, 0, 0), 150, 4.2, 52, 13, "flat", q=q, sides=64, rows=26, ngill=110, gsegs=7, ring=0.66, rays=44, umbo=0.18,
             rim_wave=0.08, ur=0.22, gmax=0.6, spore_n=70, roots=7, mossn=5, lean=(5.0, -3.0), tilt=(0.03, 0.06), stem_sides=22, stem_rows=22,
             sprof=[(0, 2.4), (0.05, 1.5), (0.3, 1.0), (0.7, 0.8), (1.0, 0.95)], ring_w=2.6, rim_n=7)


reg("champi_parasol_geant", m_parasol, ["foret_champignons", "bois_feerique"],
    "Champignon geant 150 studs en parasol : pied tres haut et fin, jupe, chapeau plat a umbo et rayons (Accent).",
    {"Trunk": (232, 222, 200), "Foliage_A": (244, 232, 214), "Foliage_B": (214, 188, 156), "Accent": (130, 90, 74)})


def m_cloche(P, rng, q):
    o = noise_off(rng)
    mushroom(P, rng, o, (0, 0, 0), 60, 4.6, 17, 36, "bell", q=q, sides=56, rows=28, ngill=60, gsegs=4, rim_wave=0.04, ribs=(14, 0.05),
             wall=1.1, gmax=0.34, ur=0.3, drops=22, spore_n=60, roots=7, mossn=6, lean=(1.5, 2.0), stem_sides=22, stem_rows=12, flakes=40,
             glow_gills=False, rim_n=6)


reg("champi_cloche_geant", m_cloche, ["foret_champignons", "bois_feerique"],
    "Champignon geant 60 studs en cloche creuse cannelee, lamelles internes, gouttes de spores Glow sous le bord.",
    {"Trunk": (216, 226, 214), "Foliage_A": (176, 220, 214), "Foliage_B": (64, 146, 160), "Accent": (230, 250, 240)})


def m_grappe(P, rng, q):
    o = noise_off(rng)
    base = V(0, 0, 0)
    specs = [((0, 0), 100, 4.6, 30, 19, 60, 14), ((13, 3), 78, 3.6, 22, 15, 14, 8), ((-12, 6), 70, 3.4, 20, 14, 14, 8),
             ((4, -14), 56, 3.0, 17, 12, 12, 7), ((-8, -12), 46, 2.6, 15, 11, 12, 6), ((20, -6), 38, 2.4, 13, 9, 10, 5),
             ((-21, -3), 34, 2.2, 12, 9, 10, 5), ((12, 15), 30, 2.0, 11, 8, 10, 5), ((-3, 17), 26, 1.8, 10, 8, 8, 4)]
    kinds = ["dome", "dome", "conic", "dome", "dome", "conic", "dome", "dome", "conic"]
    for i, ((x, y), H, sr, R, capH, ng, _) in enumerate(specs):
        big = i == 0
        mushroom(P, rng, o + V(i * 7.3, 0, 0), V(x, y, 0), H, sr, R, capH, kinds[i], q=q * (1.0 if big else 0.7), sides=48 if big else 30,
                 rows=22 if big else 12, ngill=ng if big else 0, gills=big, spots=22 if i in (0, 3, 6) else 0, spot_size=(0.05, 0.1),
                 scales=60 if i in (1, 4) else 0, spore_n=36 if big else 4, roots=4 if big else 2, mossn=3 if big else 0,
                 lean=(rng.uniform(-3, 3), rng.uniform(-3, 3)), tilt=(rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1)),
                 stem_sides=22 if big else 12, stem_rows=14 if big else 8, flakes=20 if big else 0, ring=0.45 if i == 1 else 0.0)
    for k in range(14):
        a = rng.uniform(0, TAU)
        r = rng.uniform(4, 24)
        blob(P["Moss"], rng, V(math.cos(a) * r, math.sin(a) * r, 0.4), (rng.uniform(2, 4.5),) * 2 + (1.6,), 2, 0.3, zmin=-0.4)
    for k in range(10):
        a = k / 10 * TAU + rng.uniform(-0.3, 0.3)
        d = dirv(a)
        pts = [d * 4 + V(0, 0, 3.0)] + [d * (4 + j * 3.2) + V(math.sin(j + k) * 1.4, math.cos(j * 1.3) * 1.4, 2.8 * (1 - j / 6) ** 1.5 - 0.3) for j in range(1, 7)]
        sweep(P["Trunk"], pts, [2.0 * (1 - 0.88 * j / 6) for j in range(7)], 6)


reg("champi_grappe_geante", m_grappe, ["foret_champignons"],
    "Grappe geante de 9 champignons (100 a 26 studs) sur un tapis de mousse et de racines, pois et ecailles.",
    {"Trunk": (230, 212, 196), "Foliage_A": (222, 180, 190), "Foliage_B": (178, 80, 120), "Accent": (246, 226, 216)})


# ---------------------------------------------------------------------------------------------- petits decors
def tuft(P, rng, c, n, h, w=0.32, spread=0.9):
    for _ in range(n):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(0, spread)
        b = Vector(c) + V(math.cos(a) * rr, math.sin(a) * rr, 0)
        d = dirv(rng.uniform(0, TAU))
        ht = h * rng.uniform(0.6, 1.2)
        t = V(-d.y, d.x, 0) * w
        bl, br = P.v(b - t), P.v(b + t)
        ml, mr = P.v(b + d * ht * 0.12 + V(0, 0, ht * 0.5) - t * 0.6), P.v(b + d * ht * 0.12 + V(0, 0, ht * 0.5) + t * 0.6)
        tip = P.v(b + d * ht * 0.4 + V(0, 0, ht))
        for f in ((bl, br, mr, ml), (ml, mr, tip)):
            fc(P, f)
            fc(P, f[::-1])


def ribbon(P, pts, widths, up=None, nu=2, ridge=0.0, two=False, thick=0.05):
    """Ruban le long d'une polyligne ; face visible = +normale (up), face arriere si two."""
    pts = [Vector(p) for p in pts]
    up = up or V(0, 0, 1)
    n = len(pts)
    rings, rings2 = [], []
    for i in range(n):
        f = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        r = f.cross(up)
        if r.length < 1e-4:
            r = f.cross(V(1, 0, 0))
        r.normalize()
        nn = r.cross(f)
        row = [pts[i] + r * ((k / nu - 0.5) * 2 * widths[i]) + nn * (ridge * widths[i] * (1 - abs(k / nu * 2 - 1))) for k in range(nu + 1)]
        rings.append(row)
        rings2.append([p - nn * thick for p in row][::-1])
    loft(P, rings, closed=False)
    if two:
        loft(P, rings2, closed=False)


def leaf(P, rng, p0, d, L, w, droop=0.6, nseg=5):
    d = Vector(d).normalized()
    pts = [p0 + d * L * (i / nseg) + V(0, 0, L * (0.25 * math.sin(i / nseg * 1.6) - droop * (i / nseg) ** 2.2)) for i in range(nseg + 1)]
    ws = [w * math.sin(math.pi * min(1, (i + 0.35) / (nseg + 0.2))) ** 0.8 + 0.02 for i in range(nseg + 1)]
    ribbon(P, pts, ws, nu=2, ridge=0.22, two=True, thick=0.04)


def m_petit_amas(P, rng, q):
    o = noise_off(rng)
    for i in range(7):
        a = rng.uniform(0, TAU)
        r = rng.uniform(0.8, 3.6) if i else 0
        H = rng.uniform(3.5, 8.5) if i else 11
        R = H * rng.uniform(0.36, 0.5)
        mushroom(P, rng, o + V(i * 5, 0, 0), V(math.cos(a) * r, math.sin(a) * r, 0), H, H * 0.075, R, R * rng.uniform(0.5, 0.7),
                 rng.choice(["dome", "dome", "conic"]), q=q, sides=28, rows=12, ngill=36, gsegs=4, gills=i < 3, spots=8 if i % 2 == 0 else 0,
                 spot_size=(0.07, 0.14), roots=3, mossn=0, lean=(rng.uniform(-1, 1) * H * 0.12, rng.uniform(-1, 1) * H * 0.12),
                 tilt=(rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12)), stem_sides=12, stem_rows=7, spore_n=6 if i == 0 else 0, rim_wave=0.08)
    for k in range(9):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(2.5, 6)
        blob(P["Moss"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0.1), (rng.uniform(1.2, 2.6),) * 2 + (0.7,), 2, 0.3, zmin=-0.2)
    for k in range(5):
        a = rng.uniform(0, TAU)
        tuft(P["Moss"], rng, V(math.cos(a) * 4.5, math.sin(a) * 4.5, 0), 6, 1.4)


reg("champi_petit_amas", m_petit_amas, ["foret_champignons", "bois_feerique"],
    "Amas de 7 petits champignons (3 a 11 studs) avec mousse et brins d'herbe.",
    {"Foliage_B": (176, 96, 66), "Foliage_A": (226, 196, 170), "Trunk": (236, 222, 198), "Accent": (250, 236, 214)})


def m_ombrelle(P, rng, q):
    o = noise_off(rng)
    for i, (x, y, H) in enumerate(((0, 0, 15), (4.5, 2.5, 11), (-3.8, 3.2, 8.5), (1.2, -4.5, 6))):
        R = H * 0.46
        mushroom(P, rng, o + V(i * 5, 0, 0), V(x, y, 0), H, H * 0.035 + 0.12, R, R * 0.28, "flat", q=q, sides=34, rows=14, ngill=48,
                 gsegs=4, gills=True, ring=0.52, rays=10 if i < 2 else 0, umbo=0.16, ur=0.22, gmax=0.6, roots=3, mossn=0,
                 lean=(rng.uniform(-1, 1) * H * 0.1, rng.uniform(-1, 1) * H * 0.1), tilt=(rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1)),
                 stem_sides=10, stem_rows=9, spore_n=10 if i == 0 else 0, sprof=[(0, 2.4), (0.05, 1.5), (0.3, 1.0), (0.7, 0.8), (1.0, 0.95)],
                 ring_w=2.4, rim_n=7)
    for k in range(8):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(1.5, 5.5)
        blob(P["Moss"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0.1), (rng.uniform(1.0, 2.2),) * 2 + (0.6,), 2, 0.3, zmin=-0.2)
    tuft(P["Moss"], rng, V(0, 0, 0), 14, 1.6, spread=6)


reg("champi_petit_ombrelle", m_ombrelle, ["foret_champignons", "bois_feerique"],
    "Quatre coulemelles : pieds fins annelés, chapeaux plats a umbo, lamelles (6 a 15 studs).",
    {"Foliage_B": (206, 176, 138), "Foliage_A": (244, 230, 210), "Trunk": (236, 224, 204), "Accent": (122, 84, 68)})


def m_mycelium(P, rng, q):
    o = noise_off(rng)
    nodes = []
    HALF = 22

    def cord(p, d, L, r, depth):
        n = max(5, int(9 * q))
        pts = [Vector(p)]
        for i in range(n):
            d = (d + V(rng.gauss(0, 0.33), rng.gauss(0, 0.33), 0)).normalized()
            nx = pts[-1] + d * (L / n)
            nx.x = max(-HALF, min(HALF, nx.x))
            nx.y = max(-HALF, min(HALF, nx.y))
            nx.z = r * 0.55 + 0.3 * (1 + fbm(nx * 0.3 + o, 2))
            pts.append(nx)
        sweep(P["Trunk"], pts, [r * (1 - 0.85 * i / n) + 0.05 for i in range(n + 1)], 5)
        nodes.append(pts[-1])
        if depth > 0:
            for t in (0.4, 0.75):
                i = int(t * n)
                bd = Matrix.Rotation(rng.choice((-1, 1)) * rng.uniform(0.6, 1.1), 3, "Z") @ (pts[i + 1] - pts[i]).normalized()
                cord(pts[i], bd, L * 0.62, r * 0.6, depth - 1)
                nodes.append(pts[i])
    for k in range(7):
        cord(V(0, 0, 0.5), dirv(k / 7 * TAU + rng.uniform(-0.2, 0.2)), 22, 0.85, 2)
    blob(P["Trunk"], rng, V(0, 0, 0.4), (2.6, 2.6, 1.3), 2, 0.3, zmin=-0.2)
    for k in range(16):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(1, HALF - 3)
        s = rng.uniform(2.5, 5.5)
        blob(P["Moss"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0.1), (s, s * rng.uniform(0.7, 1.1), 0.55), 2, 0.3, zmin=-0.2)
    for k, nd in enumerate(rng.sample(nodes, min(len(nodes), 38))):
        s = rng.uniform(0.25, 0.7)
        blob(P["Glow"], rng, nd + V(0, 0, s * 0.5), (s, s, s * 0.9), 1, 0.12)
    for k, nd in enumerate(rng.sample(nodes, min(len(nodes), 15))):
        H = rng.uniform(1.8, 5.2)
        R = H * rng.uniform(0.4, 0.55)
        mushroom(P, rng, o + V(k, 0, 0), V(nd.x, nd.y, 0), H, H * 0.07, R, R * 0.6, rng.choice(["dome", "conic"]), q=q, sides=14, rows=7,
                 gills=False, spots=3 if k % 3 == 0 else 0, spot_size=(0.1, 0.16), roots=0, stem_sides=7, stem_rows=5,
                 lean=(rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4)), spore_n=0)
    for k in range(10):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(2, HALF - 2)
        tuft(P["Moss"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0), 6, 1.2)
    spores(P["Glow"], rng, V(0, 0, 0), HALF * 0.9, int(30 * q) + 6, 0.35, 1.0, 9.0)


reg("mycelium_reseau", m_mycelium, ["foret_champignons", "bois_feerique", "grottes_cristallines"],
    "Dalle 44x44 : reseau de cordons mycéliens ramifies, noeuds bioluminescents Glow, petits champignons, coussins de mousse.",
    {"Trunk": (210, 196, 178), "Foliage_B": (150, 92, 150), "Foliage_A": (214, 190, 210), "Accent": (240, 224, 236)})


def bracket(P, rng, o, base_c, a, rr, keyb="Foliage_B", keyu="Foliage_A", keye="Accent", ridges=5):
    d = dirv(a)
    t = V(-d.y, d.x, 0)
    nu, nv = 14, 7
    th = lambda rho: 0.17 * rr * (1 - rho ** 2) + 0.03 * rr  # noqa: E731

    def pt(u, v, top):
        psi = (u - 0.5) * 2 * 1.38
        rho = 0.06 + 0.94 * v
        x = rho * rr * math.cos(psi) * (1 + 0.1 * fbm(V(psi * 2, rho * 3, 0) + o, 2))
        y = rho * rr * 1.18 * math.sin(psi)
        z = -0.15 * rr * rho + (th(rho) + 0.018 * rr * math.sin(rho * ridges * TAU)) * (1 if top else 0)
        return Vector(base_c) + d * (x + 0.6) + t * y + V(0, 0, z)
    sheet(P[keyb], nu, nv, lambda u, v: pt(u, v, True), flip=True)
    sheet(P[keyu], nu, nv, lambda u, v: pt(u, v, False))
    edge = lambda u, v: (pt(u, 1.0, False) if v < 0.5 else pt(u, 1.0, True))  # noqa: E731
    sheet(P[keye], nu, 1, edge)


def m_etagere(P, rng, q):
    o = noise_off(rng)
    H, R = 17, 5.3
    ph = rng.uniform(0, TAU)
    prof = [(R * 1.9, 0.0), (R * 1.5, 1.0), (R * 1.14, 2.4), (R * 1.0, 5.5), (R * 0.97, 9), (R * 1.03, 12.5), (R * 0.9, H)]

    def fn(th, r, z, i):
        bark = 1 + 0.07 * math.sin(9 * th + z * 0.15) + 0.1 * fbm(V(math.cos(th) * 1.5, math.sin(th) * 1.5, z * 0.18) + o, 2)
        flare = 1 + 0.5 * max(0, math.cos(5 * th + ph)) ** 3 * (1 - sstep(0, 6, z))
        jag = 2.2 * (0.5 + fbm(dirv(th) * 2.4 + o, 2)) if i == len(prof) - 1 else 0
        return V(r * bark * flare * math.cos(th), r * bark * flare * math.sin(th), z + jag)
    ring_n = int(40 * q) + 8
    prof2 = []
    for a_, b_ in zip(prof, prof[1:]):
        prof2 += [a_, ((a_[0] + b_[0]) / 2, (a_[1] + b_[1]) / 2)]
    prof2.append(prof[-1])
    prof = prof2
    lathe(P["Trunk"], prof, ring_n, fn, cap1=True)
    for k in range(7):
        a = rng.uniform(0, TAU)
        z = rng.uniform(1.0, H - 2)
        sweep(P["Trunk"], [dirv(a) * R * 0.95 + V(0, 0, z), dirv(a) * R * 1.05 + V(0, 0, z - 1.5), dirv(a + 0.15) * R * 1.0 + V(0, 0, z - 3.0)],
              [0.35, 0.28, 0.12], 4)
    zs = [3.2, 6.4, 9.2, 12.4]
    for k, z in enumerate(zs):
        a = k * 2.4 + rng.uniform(0, 0.8)
        bracket(P, rng, o + V(k * 3, 0, 0), V(0, 0, z) + dirv(a) * R * 0.9, a, rng.uniform(3.2, 5.2) * (1.15 - 0.1 * k))
        if k < 3:
            bracket(P, rng, o + V(k * 3, 4, 0), V(0, 0, z - 1.0) + dirv(a + 2.5) * R * 0.95, a + 2.5, rng.uniform(1.8, 3.0))
    for k in range(5):
        a = rng.uniform(0, TAU)
        blob(P["Moss"], rng, dirv(a) * R * 1.45 + V(0, 0, 0.2), (rng.uniform(1.2, 2.2),) * 2 + (0.6,), 2, 0.3, zmin=-0.2)
    blob(P["Moss"], rng, V(0, 0, H - 0.5), (R * 0.75, R * 0.7, 0.7), 2, 0.3, zmin=-0.2)
    tuft(P["Moss"], rng, V(0, 0, H - 0.3), 8, 1.4, spread=R * 0.6)
    spores(P["Glow"], rng, V(0, 0, 0), 6, int(16 * q) + 4, 0.3, 2, 16)


reg("champi_etagere", m_etagere, ["foret_champignons", "bois_feerique", "marais_tempere"],
    "Souche de 17 studs couverte de polypores en etageres (dessus, pores, bord Accent), mousse et spores Glow.",
    {"Trunk": (96, 74, 62), "Foliage_B": (176, 108, 62), "Foliage_A": (238, 220, 190), "Accent": (248, 238, 214), "Glow": (186, 112, 255)})


def m_cercle_champi(P, rng, q):
    o = noise_off(rng)
    N = 22
    for i in range(N):
        a = i / N * TAU + rng.uniform(-0.1, 0.1)
        r = 13 + rng.gauss(0, 0.8)
        big = i % 7 == 3
        H = rng.uniform(7, 10) if big else rng.uniform(2.2, 5.5)
        R = H * rng.uniform(0.38, 0.52)
        mushroom(P, rng, o + V(i * 3, 0, 0), V(math.cos(a) * r, math.sin(a) * r, 0), H, H * 0.07, R, R * 0.62, rng.choice(["dome", "dome", "conic"]),
                 q=q, sides=18 if big else 13, rows=9 if big else 6, gills=False, spots=5 if i % 2 == 0 else 0, spot_size=(0.09, 0.15),
                 roots=2 if big else 0, lean=(rng.uniform(-1, 1) * H * 0.12, rng.uniform(-1, 1) * H * 0.12),
                 tilt=(rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15)), stem_sides=8, stem_rows=5, mossn=0)
    for k in range(34):
        a = rng.uniform(0, TAU)
        rr = rng.choice([rng.uniform(0, 11.5), rng.uniform(14.5, 17)])
        tuft(P["Moss"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0), 7, 1.3)
    for k in range(14):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(0, 17)
        blob(P["Moss"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0.05), (rng.uniform(1, 2.2),) * 2 + (0.4,), 2, 0.3, zmin=-0.1)
    spores(P["Glow"], rng, V(0, 0, 0), 14, int(46 * q) + 8, 0.3, 0.5, 8)


reg("cercle_fees_champignons", m_cercle_champi, ["bois_feerique", "foret_champignons"],
    "Anneau de 22 champignons (2 a 10 studs) de 26 studs de diametre, herbe et spores Glow au-dessus du cercle.",
    {"Foliage_B": (210, 70, 90), "Foliage_A": (246, 226, 214), "Trunk": (244, 234, 218), "Accent": (255, 248, 238)})


def stone_slab(P, rng, c, w, d, h, tilt=(0.0, 0.0), yaw=0.0, jag=0.2):
    M = Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(tilt[0], 3, "X") @ Matrix.Rotation(tilt[1], 3, "Y")
    pts = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            pts.append(V(sx * w, sy * d, 0))
            pts.append(V(sx * w * 1.04, sy * d * 1.04, h * 0.35))
            pts.append(V(sx * w * 0.8, sy * d * 0.78, h * 0.78 + rng.uniform(-jag, jag) * h))
            pts.append(V(sx * w * 0.5 + rng.uniform(-0.2, 0.2) * w, sy * d * 0.45, h * rng.uniform(0.94, 1.08)))
    return hull(P, [Vector(c) + M @ p for p in pts]), M


def rune(P, rng, c, right, up, size, strokes=4, w=0.06):
    n = right.cross(up).normalized()
    for _ in range(strokes):
        a = Vector(c) + right * rng.uniform(-1, 1) * size + up * rng.uniform(-1, 1) * size
        ang = rng.choice([0, math.pi / 2, math.pi / 4, -math.pi / 4])
        dv = (right * math.cos(ang) + up * math.sin(ang)) * size * rng.uniform(0.5, 1.2)
        b = a + dv
        pw = (n.cross(dv)).normalized() * size * w
        fc(P, (P.v(a - pw), P.v(a + pw), P.v(b + pw), P.v(b - pw)))
    ang = 0
    ringp = [Vector(c) + right * math.cos(k / 12 * TAU) * size * 0.35 + up * math.sin(k / 12 * TAU) * size * 0.35 for k in range(12)]
    for k in range(12):
        a_, b_ = ringp[k], ringp[(k + 1) % 12]
        pw = n.cross(b_ - a_).normalized() * size * w
        fc(P, (P.v(a_ - pw), P.v(a_ + pw), P.v(b_ + pw), P.v(b_ - pw)))


def m_cercle_pierres(P, rng, q):
    o = noise_off(rng)
    N = 8
    for i in range(N):
        a = i / N * TAU + rng.uniform(-0.1, 0.1)
        r = 11 + rng.gauss(0, 0.5)
        c = dirv(a) * r
        h = rng.uniform(8, 13)
        w = rng.uniform(1.5, 2.2)
        tilt = (rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08))
        stone_slab(P["Rock"], rng, c, w, w * 0.55, h, tilt, a + math.pi / 2, 0.12)
        # base : dalle et blocs
        for k in range(3):
            aa = a + rng.uniform(-0.6, 0.6)
            rock(P["RockB"], rng, dirv(aa) * (r + rng.uniform(-1.4, 1.4)), (rng.uniform(0.7, 1.4),) * 2 + (0.6,), 1, 0.3, 3, 0.7, -0.3)
        inward = (-dirv(a))
        right = V(-inward.y, inward.x, 0)
        rune(P["Glow"], rng, c + inward * (w * 0.58 + 0.03) + V(0, 0, h * 0.55), right, V(0, 0, 1), w * 0.8, 3)
        # petits champignons a leur pied
        for k in range(2):
            aa = a + rng.uniform(-0.4, 0.4)
            pp = dirv(aa) * (r + rng.uniform(1.2, 2.6))
            Hh = rng.uniform(1.4, 2.6)
            mushroom(P, rng, o + V(i, k, 0), pp, Hh, Hh * 0.08, Hh * 0.45, Hh * 0.3, "dome", q=q, sides=10, rows=5, gills=False, roots=0,
                     stem_sides=6, stem_rows=4, capkey="Accent", underkey="Accent", dotkey="Accent", stemkey="Trunk")
    # dalle centrale et cristaux
    rock(P["RockB"], rng, V(0, 0, 0), (3.0, 3.0, 0.7), 2, 0.2, 4, 0.7, -0.2)
    cluster(P["Glow"], rng, V(0, 0, 0.3), 7, (1.8, 4.2), (0.25, 0.5), 1.4, tilt=0.5)
    for k in range(18):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(0, 14)
        tuft(P["Moss"], rng, V(math.cos(a) * rr, math.sin(a) * rr, 0), 6, 1.2)
    cover(P["Rock"], P["Moss"], rng, o, 0.7, 0.18, -0.1, 0.12)
    spores(P["Glow"], rng, V(0, 0, 0), 11, int(30 * q) + 6, 0.28, 0.6, 12)


reg("cercle_fees_pierres", m_cercle_pierres, ["bois_feerique"],
    "Cercle de 8 pierres dressees (8 a 13 studs, runes Glow), dalle centrale, cristaux Glow, petits champignons Accent.",
    {"Rock": (122, 120, 116), "RockB": (92, 90, 90), "Accent": (230, 110, 140), "Trunk": (236, 226, 208), "Glow": (150, 240, 200)})


def m_balise_a(P, rng, q):
    o = noise_off(rng)
    for k in range(4):
        a = k * 1.7 + rng.uniform(0, 0.6)
        rock(P["Rock"], rng, dirv(a) * rng.uniform(1.6, 3.0), (rng.uniform(1.4, 2.4), rng.uniform(1.4, 2.4), rng.uniform(0.9, 1.6)), 2, 0.3, 4, 0.7, -0.3)
    rock(P["RockB"], rng, V(0, 0, 0), (3.2, 3.2, 1.2), 2, 0.25, 4, 0.7, -0.3)
    cover(P["Rock"], P["Moss"], rng, o, 0.45, 0.25)
    pts = cr([V(0, 0, 0.5), V(1.6, 0.6, 8), V(-1.3, 1.1, 17), V(0.9, -0.6, 25), V(0, 0, 29)], 16)
    rad = [0.95 * (1 - 0.6 * i / 15) for i in range(16)]
    sweep(P["Trunk"], pts, rad, 8, lambda i, a, r: r * (1 + 0.08 * math.sin(5 * a + i * 0.7)), tip=False)
    for k in range(7):
        t = 0.1 + 0.11 * k
        i = int(t * 15)
        d = dirv(k * 2.4 + 0.5)
        leaf(P["Foliage_B"], rng, pts[i] + d * 0.7, d, 5.5 - 0.35 * k, 1.0 + 0.1 * (6 - k), 0.5)
    top = pts[-1]
    R0 = 3.3
    blob(P["Glow"], rng, top + V(0, 0, R0 * 0.9), (R0, R0, R0 * 1.1), 2, 0.1)
    for k in range(7):
        a = k / 7 * TAU
        d = dirv(a)
        sp = [top + V(0, 0, R0 * 0.15) + d * 0.5, top + V(0, 0, R0 * 0.4) + d * (R0 * 1.15), top + V(0, 0, R0 * 1.5) + d * (R0 * 1.25), top + V(0, 0, R0 * 2.1) + d * (R0 * 0.85)]
        ribbon(P["Foliage_B"], sp, [0.55, 1.2, 1.25, 0.3], up=d, nu=2, ridge=0.25, two=True)
    for k in range(6):
        a = k / 6 * TAU + 0.3
        st = top + V(0, 0, R0 * 0.2) + dirv(a) * R0 * 0.6
        sweep(P["Glow"], [st, st + dirv(a) * 0.5 + V(0, 0, -2.2), st + dirv(a) * 0.7 + V(0, 0, -4.5)], [0.1, 0.08, 0.05], 3)
        blob(P["Glow"], rng, st + dirv(a) * 0.7 + V(0, 0, -4.9), (0.28, 0.28, 0.4), 1, 0.1)
    for k in range(6):
        a = k / 6 * TAU + rng.uniform(0, 0.8)
        rr = rng.uniform(7, 12)
        firefly(P, rng, top + V(math.cos(a) * rr, math.sin(a) * rr, rng.uniform(-2, 7)), rng.uniform(0.7, 1.05), a + 1.2)
    spores(P["Glow"], rng, top, 14, int(40 * q) + 8, 0.28, -3, 8)
    for k in range(6):
        a = rng.uniform(0, TAU)
        tuft(P["Moss"], rng, dirv(a) * 3.4, 6, 1.4)


reg("luciole_balise_a", m_balise_a, ["bois_feerique", "foret_champignons"],
    "Balise : tige de 30 studs portant un bulbe Glow dans une corolle, six lucioles en orbite et spores.",
    {"Glow": (255, 236, 130), "Trunk": (96, 130, 84), "Foliage_B": (88, 160, 96), "Foliage_A": (200, 236, 255)})


def m_balise_b(P, rng, q):
    o = noise_off(rng)
    for k in range(6):
        a = k * 1.1
        rock(P["Rock"], rng, dirv(a) * rng.uniform(0.8, 2.2) + V(0, 0, k * 0.5), (rng.uniform(1.2, 2.2),) * 2 + (rng.uniform(0.9, 1.5),), 2, 0.3, 4, 0.7, -0.3)
    cover(P["Rock"], P["Moss"], rng, o, 0.45, 0.25)
    chain = cr([V(0, 0, 3.5), V(0.7, 0.3, 9), V(-0.5, 0.2, 15), V(0.2, -0.3, 20)], 10)
    sweep(P["Trunk"], chain, [0.28] * 10, 5, tip=False)
    for i in range(1, 9):
        blob(P["Trunk"], rng, chain[i] + V(0, 0, 0), (0.45, 0.3, 0.45), 1, 0.05)
    c = V(0.2, -0.3, 25)
    blob(P["Glow"], rng, c, (3.0, 3.0, 3.0), 2, 0.28)
    for k in range(5):
        a = k / 5 * TAU
        crystal(P["Glow"], rng, c + dirv(a, 0.1).normalized() * 2.6, dirv(a, 0.1), 2.4, 0.5, 5)
    for k in range(9):
        a = k / 9 * TAU + rng.uniform(-0.2, 0.2)
        rr = rng.uniform(6, 11)
        firefly(P, rng, c + V(math.cos(a) * rr, math.sin(a) * rr, math.sin(a * 2) * 3), rng.uniform(0.75, 1.1), a + math.pi / 2)
    for k in range(60):
        t = k / 60
        a = t * TAU * 2.6
        rr = 2 + t * 10
        octa(P["Glow"], c + V(math.cos(a) * rr, math.sin(a) * rr, t * 9 - 3), 0.14 + 0.16 * (1 - t), rng, (0.8, 0.8, 1.5))
    for k in range(7):
        a = rng.uniform(0, TAU)
        tuft(P["Moss"], rng, dirv(a) * 3, 6, 1.4)


reg("luciole_balise_b", m_balise_b, ["bois_feerique", "foret_champignons", "iles_flottantes"],
    "Balise en essaim : cairn, chaine, noyau Glow a 25 studs, neuf lucioles en orbite et spirale de lueurs.",
    {"Glow": (255, 214, 110), "Foliage_A": (196, 230, 255), "Trunk": (60, 50, 44), "Rock": (118, 114, 112)})

# @@MODELES@@


# ----------------------------------------------------------------------------------------------
# Export, LOD, manifeste, apercu
# ----------------------------------------------------------------------------------------------
def build_model(m, fast):
    q = 0.62 if fast else 1.0
    for _ in range(6):
        rng = random.Random(f"{m['name']}-1")
        P = Parts({**COL, **m["colors"]}, m["smooth"])
        m["fn"](P, rng, q)
        for p in P.values():
            clean(p)
        tris = {k: p.tris() for k, p in P.items() if not p.empty()}
        if tris and max(tris.values()) <= PART_TRI_LIMIT and sum(tris.values()) <= MODEL_TRI_LIMIT and len(tris) <= 6:
            return P, tris, q
        assert len(tris) <= 6, f"{m['name']}: {len(tris)} pieces {sorted(tris)}"
        for p in P.values():
            p.bm.free()
        q *= 0.82
        print(f"   budget depasse ({sum(tris.values())}), q={q:.2f}")
    raise RuntimeError(f"{m['name']}: budget impossible")


def snapshot(P):
    return {k: (p.rgb, p.smooth, p.bm.copy()) for k, p in P.items() if not p.empty()}


def bbox_snap(snap):
    pts = [v.co for _, _, bm in snap.values() for v in bm.verts]
    xs, ys, zs = zip(*[(p.x, p.y, p.z) for p in pts])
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


def export_model(name, P):
    reset()
    root = instantiate(P, name)
    export_glb(os.path.join(OUT, name + ".glb"))
    lod = make_lod(root)
    export_glb(os.path.join(OUT, name + "_LOD1.glb"))
    return lod


def update_manifest(entries, partial):
    path = os.path.join(OUT, "manifeste.json")
    old = {}
    if partial and os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = {e["nom"]: e for e in json.load(f).get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    data = {
        "version": 1, "domaine": os.path.basename(OUT),
        "unite": "1 unite = 1 stud, base en z=0 (Blender, Z haut ; GLB : Y haut). Stalactites : ancrage au plafond a z=0, pendent vers -Z",
        "pieces": {"Trunk": "pieds, racines, cordes, bois", "Foliage_A": "dessous, lamelles, ailes", "Foliage_B": "chapeaux, feuillage",
                   "Accent": "pois, ecailles, cristaux sombres, minerai, eau", "Glow": "lumineux (Neon) : spores, cristaux, runes",
                   "Rock": "roche", "RockB": "roche, autre ton", "Moss": "mousse, herbe"},
        "modeles": [old[m["name"]] for m in MODELS if m["name"] in old],
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


def label(text, loc, size):
    cu = bpy.data.curves.new("t_" + text, "FONT")
    cu.body, cu.size, cu.align_x = text, size, "CENTER"
    ob = bpy.data.objects.new("t_" + text, cu)
    ob.location = loc
    ob.rotation_euler = (math.radians(90), 0, 0)
    mat = bpy.data.materials.new("txt")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.9, 0.9, 0.9, 1)
    cu.materials.append(mat)
    bpy.context.scene.collection.objects.link(ob)


def tune_materials(debug_back):
    for ob in bpy.data.objects:
        if ob.type != "MESH":
            continue
        for mat in ob.data.materials:
            bsdf = mat.node_tree.nodes.get("Principled BSDF")
            if bsdf is None:
                continue
            if ob.name.startswith("Glow"):
                base = bsdf.inputs["Base Color"].default_value
                bsdf.inputs["Emission Color"].default_value = base
                bsdf.inputs["Emission Strength"].default_value = 5.0
            if debug_back:
                nt = mat.node_tree
                geo = nt.nodes.new("ShaderNodeNewGeometry")
                em = nt.nodes.new("ShaderNodeEmission")
                em.inputs["Color"].default_value = (1, 0, 0, 1)
                mix = nt.nodes.new("ShaderNodeMixShader")
                out = nt.nodes["Material Output"]
                nt.links.new(geo.outputs["Backfacing"], mix.inputs["Fac"])
                nt.links.new(bsdf.outputs["BSDF"], mix.inputs[1])
                nt.links.new(em.outputs["Emission"], mix.inputs[2])
                nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])


def render_sheet(items, path, cols, fast, debug_back=False):
    reset()
    scene = bpy.context.scene
    cellx, celly, target = 11.5, 15.5, 8.6
    rows = math.ceil(len(items) / cols)
    for i, (name, snap, box) in enumerate(items):
        r, c = divmod(i, cols)
        x0 = (c - (cols - 1) / 2) * cellx
        y0 = ((rows - 1) / 2 - r) * celly
        dx, dy, dz = box[1] - box[0], box[3] - box[2], box[5] - box[4]
        s = target / max(dx, dy, dz * 0.9, 1e-6)
        cx, cy = (box[0] + box[1]) / 2, (box[2] + box[3]) / 2
        parts = {}
        for k, (rgb, smooth, bm) in snap.items():
            pt = Part(k, rgb, smooth)
            pt.bm.free()
            pt.bm = bm.copy()
            bmesh.ops.transform(pt.bm, matrix=Matrix.Translation((0, 0, 0)) @ Matrix.Diagonal((s, s, s, 1)) @ Matrix.Translation((-cx, -cy, 0)),
                                verts=pt.bm.verts)
            parts[k] = pt
        instantiate(parts, name, (x0, y0, 0))
        label(name, (x0, y0 - 5.3, 0.3), 0.5)
    res = (1600, 900)
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 6 if fast else 22
    try:
        scene.cycles.use_denoising = True
    except Exception:  # noqa: BLE001
        pass
    scene.render.resolution_x, scene.render.resolution_y = res
    tune_materials(debug_back)
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.22, 0.26, 0.42, 1)
    bg.inputs["Strength"].default_value = 0.85
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(48), 0, math.radians(32))
    scene.collection.objects.link(sun)
    gme = bpy.data.meshes.new("sol")
    sz = 400
    gme.from_pydata([(-sz, -sz, -0.02), (sz, -sz, -0.02), (sz, sz, -0.02), (-sz, sz, -0.02)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("sol")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (92, 90, 100)], 1)
    gme.materials.append(gm)
    scene.collection.objects.link(bpy.data.objects.new("sol", gme))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    el = math.radians(34)
    width = cols * cellx
    vert = (rows * celly * math.sin(el) + target * math.cos(el)) * 1.04
    cam.data.ortho_scale = max(width * 1.03, vert * res[0] / res[1])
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
    return dict(only=only or None, no_render="--no-render" in a, fast="--fast" in a, prev=val("--prev-out", PREVIEW),
                cols=int(val("--cols", 8)), back="--debug-back" in a)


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
        P, tris, q = build_model(m, opt["fast"])
        snap = snapshot(P)
        box = bbox_snap(snap)
        colors = {k: list(p.rgb) for k, p in P.items() if not p.empty()}
        lod = export_model(m["name"], P)
        total = sum(tris.values())
        entries.append({
            "nom": m["name"], "fichier": m["name"] + ".glb", "lod_fichier": m["name"] + "_LOD1.glb",
            "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(lod.values()), **lod},
            "taille": [round(box[1] - box[0], 1), round(box[3] - box[2], 1), round(box[5] - box[4], 1)],
            "couleurs_defaut": colors, "biomes": m["biomes"], "notes": m["notes"] + (" [mode rapide]" if opt["fast"] else ""),
        })
        sheet.append((m["name"], snap, box))
        print(f"{m['name']:26s} {total:6d} tris  LOD {sum(lod.values()):5d}  taille {entries[-1]['taille']}  {tris}  {time.time() - t1:4.1f}s", flush=True)
    update_manifest(entries, partial=bool(opt["only"]))
    print(f"== {len(entries)} modeles, max {max(e['triangles']['total'] for e in entries)} triangles, {time.time() - t0:.0f}s")
    if not opt["no_render"]:
        render_sheet(sheet, opt["prev"], opt["cols"], opt["fast"], opt["back"])
        print("apercu", opt["prev"], f"{time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
