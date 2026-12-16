"""Decor tropical et humide d'Orrevane : bibliotheque procedurale (Blender 5.3, bpy).

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/tropical.py -- --fast
    bash tools/blender_run.sh art/blender/carte/tropical.py -- --only racine_geante_a,corail_table_a --no-render
    bash tools/blender_run.sh art/blender/carte/tropical.py

Options : --only a,b  --no-render  --fast (detail reduit)  --prev-out <png>  --cols N

Sortie : art/export/carte/tropical/<Nom>.glb + <Nom>_LOD1.glb + manifeste.json, art/preview/carte/tropical.png.
Pieces (une piece = un materiau uniforme, sans texture, au plus 6 par modele) :
Trunk, Foliage_A (sombre / dessous), Foliage_B (clair / dessus), Accent, Rock, RockB, Moss, Wood, Glow.
1 unite = 1 stud, Z haut, base du modele a z = 0, centre en (0, 0).

Technique : tubes a rayon variable le long de courbes de Bezier (racines, lianes, troncs, bambous), nappes de
feuilles et frondes (cartes pliees a double face : dessus en B, dessous en A), maillages bruites a facettes
pour les roches et les ruines, mousse recopiee en peau sur les faces tournees vers le haut.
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
sys.path.insert(0, HERE)
from common import reset  # noqa: E402
from trees import Part, export_glb, instantiate, lobe_cards, lobe_core  # noqa: E402
import rochers as RK  # noqa: E402  (outils de roche et de planche d'apercu, non modifie)

ART = os.path.dirname(BLENDER_DIR)
OUT = os.path.join(ART, "export", "carte", "tropical")
PREVIEW = os.path.join(ART, "preview", "carte", "tropical.png")
TAU = math.tau
Z = Vector((0, 0, 1))
PART_TRI_LIMIT = 10000
MODEL_TRI_LIMIT = 20000
BIOME_SLUGS = RK.BIOME_SLUGS

# ----------------------------------------------------------------------------------------------
# Petits outils
# ----------------------------------------------------------------------------------------------


def V(x=0.0, y=0.0, z=0.0):
    return Vector((x, y, z))


def N(q, n, lo=1):
    return max(lo, int(round(n * q)))


def lerp(a, b, t):
    return a + (b - a) * t


def smoothstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def nz3(p, seed=0.0, f=1.0):
    return noise.noise(Vector(p) * f + Vector((seed * 1.7 + 0.3, seed * 3.1 + 0.7, seed * 0.9 + 0.1)))


def newell(pts):
    n = Vector((0, 0, 0))
    for i, a in enumerate(pts):
        b = pts[(i + 1) % len(pts)]
        n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
    return n


def poly(part, pts, away=None, toward=None, up=None, two=False, part2=None):
    """Face orientee : normale s'eloignant de `away`, allant vers `toward`, ou du cote de `up`."""
    pts = [Vector(p) for p in pts]
    n = newell(pts)
    c = sum(pts, Vector((0, 0, 0))) / len(pts)
    flip = False
    if away is not None:
        flip = n.dot(c - Vector(away)) < 0
    elif toward is not None:
        flip = n.dot(Vector(toward) - c) < 0
    elif up is not None:
        flip = n.dot(up) < 0
    if flip:
        pts.reverse()
    part.poly(pts)
    if two:
        (part2 or part).poly(list(reversed(pts)))


def box(part, c, size, yaw=0.0, rot=None, top=1.0, rng=None, jit=0.0):
    """Pave (ou tronc de pyramide si top < 1), faces orientees vers l'exterieur, sommets legerement bruites."""
    sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
    m = Matrix.Translation(c) @ Matrix.Rotation(yaw, 4, "Z")
    if rot is not None:
        m = m @ rot
    loc = [(-sx, -sy, -sz), (sx, -sy, -sz), (sx, sy, -sz), (-sx, sy, -sz),
           (-sx * top, -sy * top, sz), (sx * top, -sy * top, sz), (sx * top, sy * top, sz), (-sx * top, sy * top, sz)]
    k = jit * min(size)
    v = []
    for p in loc:
        pv = Vector(p)
        if rng and k:
            pv += Vector((rng.uniform(-k, k), rng.uniform(-k, k), rng.uniform(-k, k)))
        v.append(m @ pv)
    ctr = m @ Vector((0, 0, 0))
    for idx in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        poly(part, [v[i] for i in idx], away=ctr)


def bez(ctrl, n):
    out = []
    for i in range(n + 1):
        t = i / n
        pts = [Vector(c) for c in ctrl]
        while len(pts) > 1:
            pts = [a.lerp(b, t) for a, b in zip(pts, pts[1:])]
        out.append(pts[0])
    return out


def cfn(x):
    return x if callable(x) else (lambda t, _x=x: _x)


def tube2(part, pts, radii, sides=6, bump=0.0, seed=0.0, f=0.3, tip=True, cap0=False, cap1=False, twist=0.0, flip=False):
    """Tube a rayon variable ; bump = relief d'ecorce (bruit par sommet). Renvoie les anneaux (listes de points)."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    side = tans[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        t = tans[i]
        side = side - t * side.dot(t)
        if side.length < 1e-6:
            side = t.orthogonal()
        side = side.normalized()
        other = t.cross(side)
        ring = []
        r = max(radii[i], 0.02)
        for k in range(sides):
            a = k / sides * TAU + twist * i
            d = side * math.cos(a) + other * math.sin(a)
            rr = r
            if bump:
                rr = r * (1 + bump * noise.noise(pts[i] * f + d * 0.9 + Vector((seed, seed * 0.5, seed * 0.3))))
            ring.append(pts[i] + d * rr)
        rings.append(ring)
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            qd = [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]
            part.poly(qd[::-1] if flip else qd)
    if tip and not flip:
        top = pts[-1] + tans[-1] * max(radii[-1], 0.05) * 0.8
        for k in range(sides):
            part.poly([rings[-1][k], rings[-1][(k + 1) % sides], top])
    if cap0:
        poly(part, rings[0], away=pts[0] + tans[0])
    if cap1:
        poly(part, rings[-1], away=pts[-1] - tans[-1])
    return rings


def taper(n, r0, r1, power=1.0):
    return [lerp(r0, r1, (i / n) ** power) for i in range(n + 1)]


def braid(part, path, nstr, rr, turns, r, sides=4, bump=0.0, seed=0.0):
    """Brins torsades autour d'un chemin (lianes, racines entrelacees)."""
    rr, r = cfn(rr), cfn(r)
    n = len(path)
    tans = [(path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized() for i in range(n)]
    for s in range(nstr):
        ph = s * TAU / nstr
        side = tans[0].orthogonal().normalized()
        pts = []
        for i in range(n):
            t = i / (n - 1)
            tn = tans[i]
            side = (side - tn * side.dot(tn)).normalized()
            other = tn.cross(side)
            a = ph + t * turns * TAU
            pts.append(path[i] + (side * math.cos(a) + other * math.sin(a)) * rr(t))
        tube2(part, pts, [r(i / (n - 1)) for i in range(n)], sides, bump=bump, seed=seed + s, tip=True)


def add_bm(part, bm, loc=(0, 0, 0), yaw=0.0, rot=None):
    m = Matrix.Translation(loc) @ Matrix.Rotation(yaw, 4, "Z")
    if rot is not None:
        m = m @ rot
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    for f in bm.faces:
        part.poly([m @ v.co for v in f.verts])
    bm.free()


def skin(P, src, dst, nz=0.5, off=0.1, nzv=0.2, f=0.15, seed=1, zmin=-1e9, zmax=1e9):
    """Peau (mousse) recopiee sur les faces de `src` tournees vers le haut."""
    bm = P[src].bm
    bm.normal_update()
    sd = seed % 97
    out = P[dst]
    for fc in list(bm.faces):
        c = fc.calc_center_median()
        if c.z < zmin or c.z > zmax:
            continue
        thr = nz + nzv * noise.noise(c * f + Vector((sd, 2.3, sd * 0.4)))
        if fc.normal.z > thr:
            o = off * (0.75 + 0.5 * noise.noise(c * 0.9 + Vector((1.1, sd, 0.3))))
            out.poly([v.co + fc.normal * o for v in fc.verts])


# ----------------------------------------------------------------------------------------------
# Vegetation : feuilles, frondes, lianes, champignons
# ----------------------------------------------------------------------------------------------


def leaf(part, base, d, L, W, droop=0.4, seg=4, fold=0.2, two=False, part2=None, up=Z, wp=0.8):
    """Feuille pliee en V le long de la nervure, retombante. Dessus dans `part`, dessous dans `part2`."""
    d = Vector(d).normalized()
    side = d.cross(up)
    if side.length < 1e-4:
        side = Vector((1, 0, 0))
    side.normalize()
    nrm = side.cross(d).normalized()
    if nrm.dot(up) < 0:
        nrm = -nrm
    st = []
    for i in range(seg + 1):
        t = i / seg
        c = Vector(base) + d * (L * t) - up * (droop * L * t * t)
        w = W * (math.sin(math.pi * min(1.0, t ** 0.75)) ** wp) + W * 0.03
        st.append((c - side * w, c + nrm * fold * w, c + side * w))
    for i in range(seg):
        a, b = st[i], st[i + 1]
        poly(part, [a[0], a[1], b[1], b[0]], up=nrm, two=two, part2=part2)
        poly(part, [a[1], a[2], b[2], b[1]], up=nrm, two=two, part2=part2)


def frond(pB, pA, base, d, L, W, droop, n=8, up=Z, rach=None):
    """Fronde de fougere : nervure arquee + folioles par paires (dessus B, dessous A)."""
    d = Vector(d).normalized()
    side = d.cross(up)
    if side.length < 1e-4:
        side = Vector((1, 0, 0))
    side.normalize()
    pts = [Vector(base) + d * (L * t) - up * (droop * L * t * t) for t in (i / n for i in range(n + 1))]
    if rach is not None:
        tube2(rach, pts, [0.16 * (1 - 0.7 * i / n) for i in range(n + 1)], 3, tip=False)
    for i in range(1, n + 1):
        t = i / n
        c = pts[i]
        tan = (pts[i] - pts[i - 1]).normalized()
        lw = W * (0.35 + 0.65 * math.sin(math.pi * min(1.0, 0.1 + 0.9 * t) * 0.9)) * (1 - 0.5 * t)
        nrm = side.cross(tan).normalized()
        if nrm.dot(up) < 0:
            nrm = -nrm
        for s in (-1, 1):
            q0 = c
            q1 = c + side * s * lw - up * lw * 0.22
            q2 = c + side * s * lw * 0.78 + tan * lw * 0.95 - up * lw * 0.28
            q3 = c + tan * lw * 0.7
            poly(pB, [q0, q1, q2, q3], up=nrm, two=True, part2=pA)


def fern_clump(pB, pA, rng, c, n, L, W=None, rach=None, spread=(0.15, 0.55), segs=6):
    W = W or L * 0.17
    for k in range(n):
        a = k / n * TAU + rng.uniform(-0.3, 0.3)
        el = rng.uniform(*spread)
        d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
        frond(pB, pA, c, d, L * rng.uniform(0.7, 1.1), W, rng.uniform(0.35, 0.8), segs, rach=rach)


def leaf_ring(pB, pA, rng, c, n, L, W, up_min=0.2, up_max=0.9, droop=0.5, seg=3):
    for k in range(n):
        a = k / n * TAU + rng.uniform(-0.3, 0.3)
        el = rng.uniform(up_min, up_max)
        d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)))
        leaf(pB, c, d, L * rng.uniform(0.75, 1.15), W, droop, seg, 0.2, two=True, part2=pA)


def blossom(part, p, r, rng, petals=5, tilt=Z):
    u = tilt.orthogonal().normalized()
    v = tilt.cross(u)
    a0 = rng.uniform(0, TAU)
    for k in range(petals):
        a = a0 + k / petals * TAU
        d = u * math.cos(a) + v * math.sin(a)
        d2 = u * math.cos(a + TAU / petals * 0.5) + v * math.sin(a + TAU / petals * 0.5)
        poly(part, [p, p + d * r * 0.7 + d2 * r * 0.18 + tilt * r * 0.15, p + d * r * 1.1 + tilt * r * 0.25,
                    p + d * r * 0.7 - d2 * r * 0.18 + tilt * r * 0.15], up=tilt, two=True)


def vine(pS, pLB, pLA, rng, top, length, r, sway=1.2, leaf_p=0.7, leaf_size=1.5, sides=4, flower=None, q=1.0):
    n = max(3, int(length / 3.6))
    ph = rng.uniform(0, TAU)
    amp = sway * rng.uniform(0.6, 1.2)
    pts = []
    for i in range(n + 1):
        t = i / n
        o = V(math.cos(ph + t * 2.3), math.sin(ph + t * 2.3), 0) * amp * math.sin(t * math.pi * 0.9)
        pts.append(Vector(top) + o + V(0, 0, -length * t))
    tube2(pS, pts, taper(n, r, r * 0.55), sides, tip=True)
    for i in range(1, n + 1):
        if rng.random() < leaf_p * q + 0.1:
            a = rng.uniform(0, TAU)
            d = V(math.cos(a), math.sin(a), rng.uniform(-0.7, -0.15))
            s = leaf_size * rng.uniform(0.7, 1.2)
            leaf(pLB, pts[i], d, s, s * 0.5, 0.5, 2, 0.15, two=True, part2=pLA)
    if flower is not None:
        blossom(flower, pts[-1] + V(0, 0, -0.3), rng.uniform(0.7, 1.1), rng)
    return pts


def bracket(part, rng, p, out, r):
    """Champignon-console (polypore) plaque sur un tronc : demi-disque a deux faces."""
    out = Vector(out).normalized()
    side = out.cross(Z).normalized()
    pts = [p + (out * math.cos(a) + side * math.sin(a)) * r * (0.85 + 0.15 * rng.random()) - Z * r * 0.12 * (1 - math.cos(a))
           for a in (lerp(-1.45, 1.45, i / 6) for i in range(7))]
    for i in range(6):
        poly(part, [p, pts[i], pts[i + 1]], up=Z, two=True)


def mushroom(pStem, pCap, c, h, r, sides=6):
    top = c + V(0, 0, h)
    tube2(pStem, [c, c + V(0, 0, h * 0.5), top], [r * 0.32, r * 0.26, r * 0.22], 5, tip=False)
    ring = [top + V(math.cos(k / sides * TAU) * r, math.sin(k / sides * TAU) * r, -r * 0.35) for k in range(sides)]
    apex = top + V(0, 0, r * 0.5)
    for k in range(sides):
        j = (k + 1) % sides
        poly(pCap, [ring[k], ring[j], apex], away=top - V(0, 0, 0.3))
        poly(pCap, [ring[k], ring[j], top], away=apex)


def tuft(part, rng, c, n, L, spread=1.2):
    for _ in range(n):
        a = rng.uniform(0, TAU)
        b = c + V(math.cos(a), math.sin(a), 0) * rng.uniform(0, spread)
        d = V(math.cos(a + 1.7), math.sin(a + 1.7), 0) * 0.28
        tip = b + V(math.cos(a), math.sin(a), 0) * L * 0.35 + V(0, 0, L * rng.uniform(0.7, 1.1))
        part.poly([b - d, b + d, tip])
        part.poly([b + d, b - d, tip])


# ----------------------------------------------------------------------------------------------
# Racines : ailettes (contreforts), nappes de racines
# ----------------------------------------------------------------------------------------------


def fin(part, rng, a, r0, L, H, w, nst=7, drop=2.0, seed=0.0):
    """Contrefort : aileron de bois vertical qui part du tronc (hauteur H) et plonge dans le sol sur L."""
    d = V(math.cos(a), math.sin(a), 0)
    n = V(-math.sin(a), math.cos(a), 0)
    secs = []
    for i in range(nst + 1):
        t = i / nst
        r = r0 + L * t
        h = H * (1 - t) ** drop * (1 + 0.12 * nz3(V(t * 4, a * 3, 0), seed)) + 0.25
        ww = w * (1 - 0.5 * t) * (1 + 0.15 * nz3(V(t * 3, a * 2, 1.0), seed))
        wob = nz3(V(t * 2.5, a, 2.0), seed) * w * 0.35
        prof = [(-ww, -0.4), (-ww * 0.92, h * 0.4), (-ww * 0.45, h * 0.88), (ww * 0.4, h), (ww * 0.9, h * 0.42), (ww, -0.4)]
        secs.append([d * r + n * (x + wob * (z / (h + 0.01))) + Z * z for x, z in prof])
    for i in range(nst):
        rc = r0 + L * (i + 0.5) / nst
        axis = d * rc
        for e in range(5):
            poly(part, [secs[i][e], secs[i][e + 1], secs[i + 1][e + 1], secs[i + 1][e]], away=axis)
    s = secs[-1]
    poly(part, s, away=d * (r0 + L * 0.5))
    return secs


def root_arc(part, rng, a, r_in, z_in, reach, r0, sides=6, swing=0.25, zs=(1.5, 6.0), bump=0.12, seed=0.0, n=9, bend=None):
    d = V(math.cos(a), math.sin(a), 0)
    nn = V(-math.sin(a), math.cos(a), 0)
    sw = rng.uniform(-swing, swing) * reach
    z1, z2 = rng.uniform(*zs), rng.uniform(*zs) * 0.5
    ctrl = [d * r_in + V(0, 0, z_in), d * (r_in + reach * 0.35) + V(0, 0, z1) + nn * sw * 0.5,
            d * (r_in + reach * 0.7) + V(0, 0, z2) + nn * sw, d * (r_in + reach) + V(0, 0, -0.6) + nn * sw * 1.1]
    pts = bez(ctrl, n)
    rad = [r0 * (1 - t) ** 0.7 + 0.18 for t in (i / n for i in range(n + 1))]
    tube2(part, pts, rad, sides, bump=bump, seed=seed, f=0.25, tip=True)
    return pts


def hanging_roots(part, rng, c, n, spread, length, r=0.18):
    for _ in range(n):
        a = rng.uniform(0, TAU)
        p = c + V(math.cos(a), math.sin(a), 0) * rng.uniform(0, spread)
        pts = [p + V(rng.gauss(0, 0.25) * k, rng.gauss(0, 0.25) * k, -length * rng.uniform(0.6, 1.0) * k / 4) for k in range(5)]
        tube2(part, pts, taper(4, r, r * 0.3), 4)


# ----------------------------------------------------------------------------------------------
# Registre des modeles, construction, export, LOD, manifeste
# ----------------------------------------------------------------------------------------------

MODELS = []


def model(name, cat, biomes, notes, pal, fn, **kw):
    for b in biomes:
        assert b in BIOME_SLUGS, f"{name}: biome inconnu {b}"
    assert len(pal) <= 6, f"{name}: plus de 6 pieces"
    MODELS.append(dict(name=name, cat=cat, biomes=biomes, notes=notes, pal=pal, fn=fn, kw=kw))


JUN = ["jungle", "foret_nuages"]
C_TRUNK, C_MOSS, C_FA, C_FB = (96, 68, 46), (76, 132, 52), (34, 96, 48), (90, 162, 60)
PAL_TREE = {"Trunk": C_TRUNK, "Moss": C_MOSS, "Foliage_A": C_FA, "Foliage_B": C_FB, "Accent": (232, 140, 48)}


def base_decor(P, rng, q, c, R, nf=6, nbr=8, nt=3):
    """Fougeres, champignons-consoles et tiges au pied d'un gros tronc de rayon R."""
    for _ in range(N(q, nf, 2)):
        a = rng.uniform(0, TAU)
        fern_clump(P["Foliage_B"], P["Foliage_A"], rng, c + V(math.cos(a), math.sin(a), 0) * R * rng.uniform(1.0, 2.2), N(q, 6, 3), rng.uniform(5, 8), segs=N(q, 6, 4))
    for _ in range(N(q, nbr, 2)):
        a = rng.uniform(0, TAU)
        bracket(P["Accent"], rng, c + V(math.cos(a) * R * 0.97, math.sin(a) * R * 0.97, rng.uniform(1.5, 12)), V(math.cos(a), math.sin(a), 0), rng.uniform(0.8, 1.6))
    for _ in range(nt):
        a = rng.uniform(0, TAU)
        tuft(P["Foliage_B"], rng, c + V(math.cos(a), math.sin(a), 0) * R * 1.4, N(q, 14, 6), 3.2, 3.5)


# ----------------------------------------------------------------------------------------------
# 1. Racines geantes et contreforts
# ----------------------------------------------------------------------------------------------


def m_racine_a(P, rng, q, H=34, R=5.2, nfin=6, seed=0.0):
    T = P["Trunk"]
    n = N(q, 10, 6)
    pts = [V(rng.gauss(0, 0.12) * i, rng.gauss(0, 0.12) * i, -0.6 + (H + 0.6) * i / n) for i in range(n + 1)]
    rad = [R * (1 + 0.9 * math.exp(-3.4 * i / n)) * (1 - 0.3 * i / n) for i in range(n + 1)]
    tube2(T, pts, rad, N(q, 12, 8), bump=0.08, seed=seed, f=0.22, tip=False, cap1=True)
    a0 = rng.uniform(0, TAU)
    for k in range(nfin):
        a = a0 + k * TAU / nfin + rng.uniform(-0.25, 0.25)
        fin(T, rng, a, R * 0.6, rng.uniform(13, 20), rng.uniform(13, 22), rng.uniform(0.9, 1.5), nst=N(q, 8, 5), seed=seed + k)
    for k in range(N(q, 8, 4)):
        root_arc(T, rng, a0 + (k + 0.5) * TAU / 8 + rng.uniform(-0.2, 0.2), R * 0.9, rng.uniform(3, 8), rng.uniform(14, 28), rng.uniform(0.9, 1.6),
                 sides=N(q, 6, 4), seed=seed + 9 + k, n=N(q, 9, 5))
    hanging_roots(T, rng, V(0, 0, 11), N(q, 8, 3), R * 0.9, 5)
    skin(P, "Trunk", "Moss", nz=0.42, off=0.16, nzv=0.28, f=0.1, seed=seed + 3)
    base_decor(P, rng, q, V(0, 0, 0), R, nf=5, nbr=9)


def m_racine_b(P, rng, q, R=27, H=15, n=6, seed=0.0):
    T = P["Trunk"]
    s = N(q, 8, 5)
    sp = [V(rng.gauss(0, 0.1), rng.gauss(0, 0.1), -0.5 + 11.5 * i / s) for i in range(s + 1)]
    tube2(T, sp, [4.6 - 1.3 * i / s + 1.8 * math.exp(-i) for i in range(s + 1)], N(q, 10, 7), bump=0.1, seed=seed, f=0.25, tip=False, cap1=True)
    for k in range(N(q, 7, 4)):  # eclats du sommet brise
        a = k / 7 * TAU + 0.3
        base = V(math.cos(a) * 2.8, math.sin(a) * 2.8, 11.2)
        tube2(T, [base, base + V(math.cos(a) * 0.4, math.sin(a) * 0.4, rng.uniform(1.5, 3.5))], [0.7, 0.12], 4, tip=False)
    a0 = rng.uniform(0, TAU)
    for k in range(n):
        a = a0 + k * TAU / n + rng.uniform(-0.2, 0.2)
        d, nn = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0)
        Rk = R * rng.uniform(0.8, 1.1)
        Hk = H * rng.uniform(0.85, 1.25)
        path = bez([d * 3.0 + V(0, 0, 6.5), d * Rk * 0.3 + V(0, 0, Hk * 1.6), d * Rk * 0.7 + V(0, 0, Hk * 1.1) + nn * 3, d * Rk + V(0, 0, -0.6) + nn * 2], N(q, 16, 9))
        if k % 2 == 0:
            braid(T, path, 2, lambda t: 0.9 * (1 - t) + 0.3, 1.6, lambda t: 1.35 * (1 - t) ** 0.6 + 0.3, sides=N(q, 6, 4), bump=0.14, seed=seed + k)
        else:
            tube2(T, path, [2.4 * (1 - t) ** 0.6 + 0.4 for t in (i / (len(path) - 1) for i in range(len(path)))], N(q, 7, 5), bump=0.14, seed=seed + k, f=0.2)
        j = len(path) // 2
        sub = bez([path[j], path[j] + d * 3 + V(0, 0, -2), path[j] + d * 6 + nn * 4 + V(0, 0, -path[j].z + 0.5)], 6)
        tube2(T, sub, taper(6, 0.9, 0.2), 5, bump=0.12, seed=seed + 20 + k)
    skin(P, "Trunk", "Moss", nz=0.4, off=0.15, nzv=0.3, f=0.1, seed=seed + 5)
    base_decor(P, rng, q, V(0, 0, 0), 5, nf=7, nbr=8, nt=4)
    for _ in range(N(q, 5, 2)):  # petits rejets sur les arches
        a = rng.uniform(0, TAU)
        leaf_ring(P["Foliage_B"], P["Foliage_A"], rng, V(math.cos(a), math.sin(a), 0) * R * 0.45 + V(0, 0, H * 1.1), N(q, 6, 3), 4, 1.8)


def m_contrefort(P, rng, q, seed=0.0):
    T = P["Trunk"]
    n = N(q, 8, 5)
    pts = [V(rng.gauss(0, 0.08) * i, rng.gauss(0, 0.08) * i, -0.5 + 23 * i / n) for i in range(n + 1)]
    tube2(T, pts, [4.2 * (1 + 0.8 * math.exp(-3 * i / n)) for i in range(n + 1)], N(q, 12, 8), bump=0.08, seed=seed, f=0.25, tip=False, cap1=True)
    a0 = rng.uniform(0, TAU)
    for k in range(3):
        fin(T, rng, a0 + k * TAU / 3, 2.5, 15, 15 + 3 * k, 1.3, nst=N(q, 8, 5), seed=seed + k)
    for k in range(N(q, 5, 3)):
        root_arc(T, rng, a0 + (k + 0.5) * TAU / 5, 4.0, rng.uniform(3, 6), rng.uniform(10, 17), 1.2, sides=N(q, 6, 4), seed=seed + 7 + k, n=N(q, 8, 5))
    skin(P, "Trunk", "Moss", nz=0.42, off=0.14, nzv=0.28, f=0.12, seed=seed)
    base_decor(P, rng, q, V(0, 0, 0), 4.0, nf=4, nbr=6, nt=2)


def m_portail_racines(P, rng, q, H=22, gap=10, seed=0.0):
    T = P["Trunk"]
    for s in (-1, 1):
        for layer in range(2):
            g = gap + layer * 2.2
            path = bez([V(s * (g + 3), layer * 3 - 1.5, -0.6), V(s * (g + 0.5), layer * 1.5, H * 0.55), V(s * g * 0.55, layer, H * 1.12 + layer), V(0, layer * 0.8, H + layer * 1.5)],
                       N(q, 16, 9))
            braid(T, path, 3, lambda t: 1.6 * (1 - t) + 0.7, 1.4 + layer * 0.6, lambda t: 1.2 * (1 - 0.5 * t) ** 1.2 + 0.35,
                  sides=N(q, 5, 4), bump=0.14, seed=seed + s + layer)
        for k in range(N(q, 3, 2)):
            fin(T, rng, math.atan2(rng.uniform(-1, 1) - 0.3, s), gap + 1.5, rng.uniform(8, 13), rng.uniform(6, 10), 1.0, nst=5, seed=seed + k + s * 5)
        for k in range(N(q, 3, 2)):
            root_arc(T, rng, math.atan2(rng.uniform(-0.8, 0.8), s), gap + 2, rng.uniform(2, 5), rng.uniform(7, 14), 1.1, sides=5, seed=seed + 11 + k)
    hanging_roots(T, rng, V(0, 0, H * 0.95), N(q, 14, 6), 5, 7, 0.22)
    skin(P, "Trunk", "Moss", nz=0.45, off=0.14, nzv=0.28, f=0.12, seed=seed + 2)
    FA, FB = P["Foliage_A"], P["Foliage_B"]
    for k in range(N(q, 6, 3)):
        vine(FA, FB, FA, rng, V(rng.uniform(-gap * 0.7, gap * 0.7), rng.uniform(-1, 1), H * 0.95), rng.uniform(5, 12), 0.2, 0.9, 0.7, 1.4, 4, P["Accent"] if k % 2 else None, q)
    for s in (-1, 1):
        base_decor(P, rng, q, V(s * (gap + 3), 0, 0), 3.0, nf=3, nbr=3, nt=1)


model("racine_geante_a", "racines", JUN + ["mangrove"], "Base de tronc geant de 34 studs : 6 contreforts en ailerons, racines arquees, mousse, consoles de champignon.",
      PAL_TREE, m_racine_a)
model("racine_geante_b", "racines", JUN + ["mangrove"], "Souche brisee de 11 studs et 6 grandes racines en arches (jusqu'a 20 studs de haut), a poser en cluster.",
      PAL_TREE, m_racine_b)
model("contrefort_module", "racines", JUN, "Module de pied d'arbre (tronc de 22 studs, 3 ailerons, 5 racines) a empiler sous un tronc.",
      PAL_TREE, m_contrefort)
model("portail_racines", "racines", JUN, "Passage naturel : deux piliers de racines tressees qui se rejoignent a 22 studs.",
      PAL_TREE, m_portail_racines)

# ----------------------------------------------------------------------------------------------
# 2. Lianes : rideaux et ponts
# ----------------------------------------------------------------------------------------------

PAL_LIANE = {"Trunk": (92, 66, 46), "Foliage_A": (30, 88, 44), "Foliage_B": (92, 168, 62), "Accent": (240, 120, 170)}


def m_rideau(P, rng, q, Hh=40, W=26, seed=0.0):
    T, FA, FB, AC = P["Trunk"], P["Foliage_A"], P["Foliage_B"], P["Accent"]
    n = N(q, 10, 6)
    beam = [V(-W / 2 - 2 + (W + 4) * i / n, rng.gauss(0, 0.4), Hh + 1.0 * math.sin(i / n * math.pi) + rng.gauss(0, 0.3)) for i in range(n + 1)]
    tube2(T, beam, [1.3 * (1 - 0.3 * abs(2 * i / n - 1)) for i in range(n + 1)], 7, bump=0.12, seed=seed, tip=True)
    for s in (-1, 1):
        e = beam[0] if s < 0 else beam[-1]
        tube2(T, bez([e, e + V(s * 2, 1, 3), e + V(s * 3.5, 2, 6)], 4), taper(4, 1.0, 0.3), 5, bump=0.1, seed=seed + s)
    for i in range(N(q, 7, 3)):
        c = beam[min(n, 1 + i * n // 7)] + V(0, 0, 0.8)
        leaf_ring(FB, FA, rng, c, N(q, 5, 3), 3.5, 1.5)
    nv = N(q, int(W * 0.85), 8)
    rr = 0.2 + 0.004 * Hh
    for i in range(nv):
        x = -W / 2 + W * (i + 0.5) / nv + rng.uniform(-0.4, 0.4)
        L = (Hh - 0.6) * rng.uniform(0.5, 1.0) * (1 - 0.3 * abs(x) / (W / 2))
        vine(FA, FB, FA, rng, V(x, rng.uniform(-0.6, 0.6), Hh - 0.3), L, rr * rng.uniform(0.8, 1.3), 1.3, 0.75, 1.5 + Hh / 40, 4, AC if i % 3 == 0 else None, q)
    for k in range(3):  # grosses lianes tressees sur toute la hauteur
        x = -W * 0.28 + k * W * 0.28
        path = bez([V(x, 0, Hh - 0.3), V(x + 2, 1.5, Hh * 0.65), V(x - 2, -1.5, Hh * 0.35), V(x + 1, 0.5, 0.8)], N(q, 14, 8))
        braid(FA, path, 3, 0.35, 5, lambda t: 0.3 * (1 - 0.3 * t), sides=4)
        for j in range(1, len(path), 2):
            a = rng.uniform(0, TAU)
            leaf(FB, path[j], V(math.cos(a), math.sin(a), -0.2), 2.4, 1.2, 0.5, 2, 0.15, two=True, part2=FA)


def m_pont_lianes(P, rng, q, L=40, W=6, sag=2.5, z0=9.0, spans=1, seed=0.0):
    WD, T, FA, FB, MO, AC = P["Wood"], P["Trunk"], P["Foliage_A"], P["Foliage_B"], P["Moss"], P["Accent"]
    span = L / spans

    def dz(x):
        k = min(spans - 1, int((x + L / 2) / span))
        u = (x - (-L / 2 + span * (k + 0.5))) / (span / 2)
        return z0 - sag * (1 - u * u)

    def slope(x):
        return (dz(x + 0.1) - dz(x - 0.1)) / 0.2

    npl = int(L / 1.05)
    for i in range(npl):
        x = -L / 2 + (i + 0.5) * L / npl
        if rng.random() < 0.05:
            continue
        box(WD, V(x, rng.uniform(-0.15, 0.15), dz(x)), (0.95, W * rng.uniform(0.93, 1.0), 0.32), yaw=rng.uniform(-0.05, 0.05),
            rot=Matrix.Rotation(-math.atan(slope(x)), 4, "Y"), rng=rng, jit=0.04)
    m = N(q, int(L / 2.2), 12)
    xs = [-L / 2 + L * i / m for i in range(m + 1)]
    for sy in (-1, 1):
        braid(T, [V(x, sy * W * 0.5, dz(x) + 3.4 - 0.35 * (dz(x) - z0 + sag)) for x in xs], 2, 0.16, 6, 0.2, sides=4)
        braid(T, [V(x, sy * W * 0.42, dz(x) - 0.35) for x in xs], 2, 0.2, 5, 0.26, sides=4)
        for x in xs[1:-1:2]:
            tube2(T, [V(x, sy * W * 0.5, dz(x) + 3.4 - 0.35 * (dz(x) - z0 + sag)), V(x, sy * W * 0.5, dz(x) + 0.2)], [0.14, 0.12], 3, tip=False)
    for i in range(0, npl, 3):
        x = -L / 2 + (i + 0.5) * L / npl
        tube2(T, [V(x, -W * 0.55, dz(x) + 0.1), V(x, W * 0.55, dz(x) + 0.1)], [0.14, 0.14], 3, tip=False)
    posts = [-L / 2 - 1.5, L / 2 + 1.5] + [-L / 2 + span * k for k in range(1, spans)]
    for px in posts:
        for sy in (-1, 1):
            ex = px if abs(px) > L / 2 else px
            tube2(WD, [V(ex, sy * (W * 0.5 + 0.8), -0.5), V(ex + (0.6 if px < 0 else -0.6) * (abs(px) > L / 2), sy * (W * 0.5 + 0.4), z0 + 5)],
                  [1.1, 0.8], N(q, 7, 5), bump=0.12, seed=seed + px, tip=True)
        box(WD, V(px, 0, z0 + 4.4), (0.7, W + 2.2, 0.7))
        for sy in (-1, 1):
            hanging = V(px, sy * (W * 0.5 + 0.5), z0 + 4.2)
            vine(FA, FB, FA, rng, hanging, rng.uniform(3, 5), 0.18, 0.5, 0.8, 1.5, 4, AC, q)
    if spans > 1:  # plate-forme de relais
        for px in posts[2:]:
            box(WD, V(px, 0, z0 - 0.4), (7, W + 1.2, 0.5))
            for sy in (-1, 1):
                tube2(WD, [V(px - 2.5, sy * 3, z0), V(px - 2.5, sy * 3, -0.5)], [0.6, 0.8], 5, tip=False)
                tube2(WD, [V(px + 2.5, sy * 3, z0), V(px + 2.5, sy * 3, -0.5)], [0.6, 0.8], 5, tip=False)
    skin(P, "Wood", "Moss", nz=0.7, off=0.1, nzv=0.2, f=0.2, seed=seed)
    for k in range(N(q, 14, 5)):
        x = rng.uniform(-L / 2, L / 2)
        sy = rng.choice((-1, 1))
        leaf_ring(FB, FA, rng, V(x, sy * W * 0.5, dz(x) + 3.2), N(q, 4, 2), 2.6, 1.1)


model("rideau_lianes_20", "lianes", JUN + ["mangrove"], "Rideau de lianes de 20 studs sous une branche de 26 studs de large (suspendre sous la canopee).",
      PAL_LIANE, m_rideau, Hh=20, W=22)
model("rideau_lianes_40", "lianes", JUN + ["foret_nuages"], "Rideau de lianes de 40 studs, lianes tressees et fleurs roses.", PAL_LIANE, m_rideau, Hh=40, W=26)
model("rideau_lianes_60", "lianes", JUN + ["foret_nuages"], "Grand rideau de lianes de 60 studs pour les falaises et les grands arbres.", PAL_LIANE, m_rideau, Hh=60, W=30)
PAL_PONT = {"Wood": (150, 110, 70), "Trunk": (104, 78, 50), "Foliage_A": (30, 88, 44), "Foliage_B": (92, 168, 62), "Moss": C_MOSS, "Accent": (240, 120, 170)}
model("pont_lianes_a", "lianes", JUN + ["foret_nuages"], "Pont de lianes et de planches de 40 studs (largeur 6), 9 studs au-dessus du sol, axe X.",
      PAL_PONT, m_pont_lianes, L=40, W=6, sag=2.6, z0=9.0)
model("pont_lianes_b", "lianes", JUN + ["foret_nuages"], "Pont de lianes de 56 studs en deux travees avec plate-forme de relais, axe X.",
      PAL_PONT, m_pont_lianes, L=56, W=5, sag=3.2, z0=12.0, spans=2)

# ----------------------------------------------------------------------------------------------
# 3. Troncs couches moussus
# ----------------------------------------------------------------------------------------------

PAL_TRONC = {"Trunk": (92, 64, 44), "Moss": (72, 128, 50), "Wood": (178, 136, 88), "Foliage_A": C_FA, "Foliage_B": C_FB, "Accent": (236, 150, 60)}


def wood_cap(P, rng, c, nrm, ring, depth=0.6):
    """Face coupee : anneaux de croissance concentriques en creux."""
    W_ = P["Wood"]
    nrm = Vector(nrm).normalized()
    cur = ring
    for s, dd in ((0.78, depth * 0.3), (0.55, -depth * 0.1), (0.3, depth * 0.35)):
        nxt = [c + (p - c) * s + nrm * dd for p in ring]
        for k in range(len(ring)):
            j = (k + 1) % len(ring)
            poly(W_, [cur[k], cur[j], nxt[j], nxt[k]], away=c - nrm * 4)
        cur = nxt
    top = c + nrm * depth * 0.5
    for k in range(len(ring)):
        poly(W_, [cur[k], cur[(k + 1) % len(ring)], top], away=c - nrm * 4)


def log_piece(P, rng, q, x0, x1, r0, r1, yaw, e0, e1, seed, y0=0.0):
    T, WD = P["Trunk"], P["Wood"]
    n = N(q, int(abs(x1 - x0) / 3.2), 6)
    sides = N(q, 12, 8)
    m = Matrix.Rotation(yaw, 3, "Z")
    pts, rad = [], []
    for i in range(n + 1):
        t = i / n
        r = lerp(r0, r1, t) * (1 + 0.04 * nz3(V(t * 5, seed, 0)))
        pts.append(m @ V(lerp(x0, x1, t), y0 + 0.5 * nz3(V(t * 3, seed, 1)), r * 0.78))
        rad.append(r)
    rings = tube2(T, pts, rad, sides, bump=0.09, seed=seed, f=0.2, tip=False)
    for end, (idx, sgn) in zip((e0, e1), ((0, -1), (n, 1))):
        c, ring = pts[idx], rings[idx]
        dirx = m @ V(sgn, 0, 0)
        if end == "root":
            for _ in range(N(q, 12, 6)):
                a = rng.uniform(0, TAU)
                d = (dirx * 0.7 + V(0, math.cos(a), math.sin(a)) * 0.9 + V(0, 0, 0.1)).normalized()
                p0 = c + V(0, math.cos(a), math.sin(a)) * r0 * 0.5
                path = bez([p0, p0 + d * 4, p0 + d * rng.uniform(7, 11) + V(0, 0, -rng.uniform(1, 3) - p0.z * 0.5)], 6)
                tube2(T, path, taper(6, rng.uniform(1.0, 1.5), 0.2), 5, bump=0.12, seed=seed + a)
            poly(T, ring, away=c - dirx * 2)
        elif end == "cut":
            wood_cap(P, rng, c, dirx, ring)
        elif end == "splinter":
            wood_cap(P, rng, c - dirx * 0.8, dirx, [c - dirx * 0.8 + (p - c) * 0.9 for p in ring], 0.3)
            for k, p in enumerate(ring):
                ln = rng.uniform(1.0, 4.5) if k % 2 == 0 else rng.uniform(0.3, 1.5)
                tube2(WD, [p, p + dirx * ln + (c - p) * 0.15], [0.55, 0.06], 4, tip=False)
        elif end == "hollow":
            ri = [c + (p - c) * 0.66 for p in ring]
            for k in range(sides):
                poly(WD, [ring[k], ring[(k + 1) % sides], ri[(k + 1) % sides], ri[k]], away=c - dirx * 4)
            L_in = min(16, abs(x1 - x0) * 0.4)
            inward = -dirx
            ip = [c + inward * (L_in * i / 5) for i in range(6)]
            tube2(WD, ip, [rad[idx] * 0.66 * (1 - 0.1 * i / 5) for i in range(6)], sides, bump=0.05, seed=seed, tip=False, flip=True)
            end_c = ip[-1]
            poly(WD, [end_c + (p - c) * 0.58 for p in ring], toward=c)
    return pts, rad


def log_decor(P, rng, q, pts, rad, seed):
    n = len(pts) - 1
    for k in range(N(q, 4, 2)):  # chicots de branches cassees
        t = rng.uniform(0.15, 0.85)
        i = min(n - 1, int(t * n))
        p, r = pts[i], rad[i]
        a = rng.uniform(0.3, 2.8)
        d = V(rng.uniform(-0.4, 0.4), math.cos(a), math.sin(a)).normalized()
        tube2(P["Trunk"], [p + d * r * 0.9, p + d * (r + 2.5)], [0.8, 0.55], 5, tip=False, cap1=True)
        poly(P["Wood"], [p + d * (r + 2.5) + V(math.cos(b), 0, math.sin(b)) * 0.45 for b in (k2 / 5 * TAU for k2 in range(5))], away=p)
    skin(P, "Trunk", "Moss", nz=0.35, off=0.15, nzv=0.3, f=0.12, seed=seed)
    for k in range(N(q, 10, 4)):
        i = rng.randint(1, n - 1)
        a = rng.uniform(0.2, math.pi - 0.2)
        d = V(0, math.cos(a), math.sin(a))
        bracket(P["Accent"], rng, pts[i] + d * rad[i] * 0.97, d, rng.uniform(0.7, 1.4))
    for k in range(N(q, 4, 2)):
        i = rng.randint(1, n - 1)
        fern_clump(P["Foliage_B"], P["Foliage_A"], rng, pts[i] + V(rng.uniform(-1, 1), rng.uniform(-0.6, 0.6), rad[i] * 0.95), N(q, 6, 3), rng.uniform(4, 6), segs=N(q, 6, 4))
    for k in range(N(q, 4, 2)):
        i = rng.randint(1, n - 1)
        c = pts[i] + V(rng.uniform(-1, 1), rng.uniform(-1.5, 1.5), rad[i] * 0.9)
        for _ in range(3):
            mushroom(P["Wood"], P["Accent"], c + V(rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 0), rng.uniform(0.6, 1.4), rng.uniform(0.5, 1.0))


def m_tronc(P, rng, q, L=40, r0=3.4, r1=2.6, e0="root", e1="splinter", seed=0.0):
    pts, rad = log_piece(P, rng, q, -L / 2, L / 2, r0, r1, 0.0, e0, e1, seed)
    log_decor(P, rng, q, pts, rad, seed)


def m_tronc_brise(P, rng, q, seed=0.0):
    a = log_piece(P, rng, q, -17, -1.5, 3.9, 3.6, 0.0, "root", "splinter", seed)
    b = log_piece(P, rng, q, 1.5, 13, 3.5, 3.0, 0.22, "splinter", "cut", seed + 1, y0=-1.0)
    log_decor(P, rng, q, *a, seed)
    log_decor(P, rng, q, *b, seed + 1)


model("tronc_couche_a", "troncs", JUN + ["foret_nuages"], "Tronc couche de 40 studs (rayon 3), motte de racines d'un cote, cassure en echardes de l'autre, mousse, consoles.",
      PAL_TRONC, m_tronc, L=40, r0=3.4, r1=2.6)
model("tronc_couche_b", "troncs", JUN + ["mangrove"], "Tronc brise en deux troncons de 15 et 12 studs, cassure fraiche, motte de racines.", PAL_TRONC, m_tronc_brise)
model("tronc_couche_c", "troncs", JUN + ["foret_nuages"], "Tronc creux de 56 studs (rayon 5) : une extremite ouverte forme un tunnel de 16 studs praticable.",
      PAL_TRONC, m_tronc, L=56, r0=5.2, r1=4.4, e0="hollow", e1="cut")

# ----------------------------------------------------------------------------------------------
# 4. Souches geantes creuses
# ----------------------------------------------------------------------------------------------


def m_souche(P, rng, q, R=9.0, H=11.0, door=4, doorh=0.45, spiral=False, seed=0.0):
    T, WD, MO, FA, FB, AC = P["Trunk"], P["Wood"], P["Moss"], P["Foliage_A"], P["Foliage_B"], P["Accent"]
    Nc = N(q, 28, 16)
    nr = N(q, 7, 5)
    kd = int(0.75 * Nc)
    dcols = set(range(kd - door // 2, kd + door - door // 2))
    rd = max(1, int(nr * doorh))
    ph = rng.uniform(0, TAU)
    ztop = [H * (0.82 + 0.2 * rng.random() + (0.2 if k % 5 == 0 else 0.0)) for k in range(Nc)]

    def r_out(th, zf):
        lump = 1 + 0.3 * abs(math.cos(2.5 * th + ph)) ** 3 * math.exp(-zf * 3)
        return R * (1 + 0.55 * math.exp(-zf * 5)) * (1 - 0.1 * zf) * lump * (1 + 0.05 * nz3(V(math.cos(th) * 3, math.sin(th) * 3, zf * 4), seed))

    def r_in(zf):
        return R * 0.72 * (1 + 0.05 * zf)

    O, I = [], []
    for i in range(nr + 1):
        zf = i / nr
        ro, ri = [], []
        for k in range(Nc):
            th = k / Nc * TAU
            z = zf * ztop[k]
            ridge = 1 + 0.03 * (k % 2)
            ro.append(V(math.cos(th), math.sin(th), 0) * r_out(th, zf) * ridge + V(0, 0, z))
            ri.append(V(math.cos(th), math.sin(th), 0) * r_in(zf) + V(0, 0, z))
        O.append(ro)
        I.append(ri)
    for i in range(nr):
        for k in range(Nc):
            j = (k + 1) % Nc
            if k in dcols and i < rd:
                continue
            poly(T, [O[i][k], O[i][j], O[i + 1][j], O[i + 1][k]], away=V(0, 0, O[i][k].z))
            poly(WD, [I[i][k], I[i][j], I[i + 1][j], I[i + 1][k]], toward=V(0, 0, I[i][k].z))
    for k in range(Nc):
        j = (k + 1) % Nc
        poly(WD, [O[nr][k], O[nr][j], I[nr][j], I[nr][k]], up=Z)
        poly(WD, [I[0][k], I[0][j], V(0, 0, 0.5)], up=Z)
    dc = V(0, -R * 0.9, H * doorh * 0.5)
    kl, kr = min(dcols), max(dcols) + 1
    for i in range(rd):
        for kk in (kl, kr % Nc):
            poly(WD, [O[i][kk], O[i + 1][kk], I[i + 1][kk], I[i][kk]], toward=dc)
    for k in dcols:
        j = (k + 1) % Nc
        poly(WD, [O[rd][k], O[rd][j], I[rd][j], I[rd][k]], toward=dc)
        poly(WD, [O[0][k], O[0][j], I[0][j], I[0][k]], up=Z)
    # escalier exterieur en spirale
    if spiral:
        ns = N(q, 18, 8)
        for j in range(ns):
            th = -math.pi / 2 + 0.55 + j * 0.27
            zf = (0.8 + j * H * 0.86 / ns) / H
            ro = r_out(th, min(zf, 1)) + 1.5
            box(WD, V(math.cos(th) * ro, math.sin(th) * ro, zf * H), (3.6, 2.4, 0.5), yaw=th, rng=rng, jit=0.03)
            if j % 3 == 0:
                tube2(WD, [V(math.cos(th) * (ro + 1.6), math.sin(th) * (ro + 1.6), zf * H - 3.5), V(math.cos(th) * (ro + 1.6), math.sin(th) * (ro + 1.6), zf * H)], [0.35, 0.3], 4, tip=False)
    for k in range(N(q, 7, 4)):
        root_arc(T, rng, k / 7 * TAU + rng.uniform(-0.2, 0.2), R * 1.15, rng.uniform(2, 4), rng.uniform(R * 1.0, R * 1.9), R * 0.16, sides=N(q, 6, 4), seed=seed + k, n=N(q, 8, 5))
    for k in range(N(q, 5, 3)):  # lames de bois eclatees au sommet
        a = rng.uniform(0, TAU)
        top = V(math.cos(a) * R * 0.82, math.sin(a) * R * 0.82, H * 1.0)
        tube2(WD, [top, top + V(0, 0, rng.uniform(1.5, 3.5))], [0.6, 0.06], 4, tip=False)
    skin(P, "Trunk", "Moss", nz=0.4, off=0.16, nzv=0.3, f=0.12, seed=seed)
    skin(P, "Wood", "Moss", nz=0.6, off=0.12, nzv=0.3, f=0.14, seed=seed + 1)
    for _ in range(N(q, 3, 2)):
        a = rng.uniform(0, TAU)
        fern_clump(FB, FA, rng, V(math.cos(a), math.sin(a), 0) * R * 0.4 + V(0, 0, 0.5), N(q, 6, 3), 4.5, segs=N(q, 6, 4))
    for _ in range(N(q, 5, 2)):
        a = rng.uniform(0, TAU)
        mushroom(WD, AC, V(math.cos(a), math.sin(a), 0) * R * 0.5 + V(0, 0, 0.5), rng.uniform(0.8, 1.8), rng.uniform(0.6, 1.2))
    for _ in range(N(q, 4, 2)):
        a = rng.uniform(0, TAU)
        fern_clump(FB, FA, rng, V(math.cos(a), math.sin(a), 0) * R * 1.5, N(q, 5, 3), 4.5, segs=N(q, 6, 4))
        bracket(AC, rng, V(math.cos(a), math.sin(a), 0) * R * 1.05 + V(0, 0, rng.uniform(2, 5)), V(math.cos(a), math.sin(a), 0), 1.1)
    for k in range(N(q, 4, 2)):
        a = rng.uniform(0, TAU)
        vine(FA, FB, FA, rng, V(math.cos(a) * R * 0.85, math.sin(a) * R * 0.85, H * 0.9), rng.uniform(4, H), 0.16, 0.5, 0.7, 1.4, 4, None, q)


PAL_SOUCHE = {"Trunk": (92, 64, 44), "Wood": (170, 128, 82), "Moss": C_MOSS, "Foliage_A": C_FA, "Foliage_B": C_FB, "Accent": (236, 90, 70)}
model("souche_creuse_a", "souches", JUN + ["foret_nuages", "mangrove"], "Souche creuse de 18 studs de diametre, 11 de haut, porte basse, interieur praticable.",
      PAL_SOUCHE, m_souche, R=9, H=11)
model("souche_creuse_b", "souches", JUN + ["foret_nuages"], "Grande souche creuse de 30 studs de diametre, 20 de haut, escalier en spirale exterieur, large porte.",
      PAL_SOUCHE, m_souche, R=14, H=20, door=6, doorh=0.4, spiral=True)

# ----------------------------------------------------------------------------------------------
# 5. Temples envahis
# ----------------------------------------------------------------------------------------------

PAL_TEMPLE = {"Rock": (138, 136, 120), "RockB": (104, 108, 98), "Moss": C_MOSS, "Trunk": (94, 68, 46), "Foliage_A": (42, 108, 54), "Accent": (214, 170, 70)}
TMP = ["jungle", "foret_nuages", "mangrove", "archipel_tropical"]


def rect_ring(w, d, mw, md, z=0.0):
    pts = []
    for (x0, y0, x1, y1, m) in ((-w, -d, w, -d, mw), (w, -d, w, d, md), (w, d, -w, d, mw), (-w, d, -w, -d, md)):
        for i in range(m):
            t = i / m
            pts.append(V(lerp(x0, x1, t), lerp(y0, y1, t), z))
    return pts


def make_deform(wear=0.25, f=0.18, chips=(), seed=0.0):
    def dfn(p):
        p = p + V(nz3(p, seed, f), nz3(p, seed + 3, f), nz3(p, seed + 7, f) * 0.5) * wear
        for cc, rad, dep in chips:
            dist = (p - cc).length
            if dist < rad:
                k = 1 - dist / rad
                dn = V(-cc.x, -cc.y, 0)
                if dn.length > 1e-6:
                    p = p + dn.normalized() * dep * k
                p = p - V(0, 0, dep * 0.8 * k)
        return p
    return dfn


def tier(P, rng, c, w0, d0, w1, d1, h, courses, blk=5.0, keys=("Rock", "RockB"), frac=0.35, deform=None, yaw=0.0, cap=True, seed=0):
    g = 0.03 * min(w0, d0, h * 2)
    rows = [(0.0, g)]
    for j in range(courses):
        rows += [((j + 0.08) / courses, 0.0), ((j + 0.92) / courses, 0.0), ((j + 1) / courses, g)]
    rot = Matrix.Rotation(yaw, 3, "Z")
    mw, md = max(2, math.ceil(2 * w0 / blk)), max(2, math.ceil(2 * d0 / blk))
    rings = []
    for zf, ins in rows:
        ring = []
        for p in rect_ring(lerp(w0, w1, zf) - ins, lerp(d0, d1, zf) - ins, mw, md):
            p = V(p.x, p.y, h * zf)
            if deform:
                p = deform(p)
            ring.append(rot @ p + c)
        rings.append(ring)
    for i in range(len(rows) - 1):
        cs = i // 3
        for k in range(len(rings[i])):
            j = (k + 1) % len(rings[i])
            key = keys[1] if ((cs * 7 + k * 13 + cs * k * 3 + seed) % 10) < frac * 10 else keys[0]
            poly(P[key], [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]], away=V(c.x, c.y, rings[i][k].z))
    if cap:
        top = rings[-1]
        ctr = sum(top, V()) / len(top)
        inner = [ctr + (p - ctr) * 0.55 for p in top]
        for k in range(len(top)):
            j = (k + 1) % len(top)
            poly(P[keys[0]], [top[k], top[j], inner[j], inner[k]], up=Z)
            poly(P[keys[0]], [inner[k], inner[j], ctr], up=Z)


def stone(P, rng, c, size, yaw=0.0, key=None, top=1.0, frac=0.35, rot=None):
    box(P[key or ("RockB" if rng.random() < frac else "Rock")], c, size, yaw, rot, top, rng, 0.03)


def rubble(P, rng, q, c, R, n, size):
    for _ in range(N(q, n, 2)):
        a = rng.uniform(0, TAU)
        s = size * rng.uniform(0.4, 1.0)
        bm = RK.rock_chunk(rng, s)
        add_bm(P["RockB" if rng.random() < 0.3 else "Rock"], bm, c + V(math.cos(a), math.sin(a), 0) * R * rng.uniform(0.2, 1.0), rng.uniform(0, TAU))


def cover_ruin(P, rng, q, seed, roots=0, rcenter=None, rR=10, rH=20, vines=0, clumps=0, cH=20):
    FA, T = P["Foliage_A"], P["Trunk"]
    skin(P, "Rock", "Moss", nz=0.62, off=0.2, nzv=0.3, f=0.09, seed=seed)
    skin(P, "RockB", "Moss", nz=0.62, off=0.2, nzv=0.3, f=0.09, seed=seed + 4)
    c = rcenter or V()
    for k in range(roots):
        a = rng.uniform(0, TAU)
        d = V(math.cos(a), math.sin(a), 0)
        path = bez([c + d * rR * 0.4 + V(0, 0, rH), c + d * rR * 0.9 + V(0, 0, rH * 0.65) + V(-d.y, d.x, 0) * 2, c + d * rR * 1.05 + V(0, 0, rH * 0.3), c + d * rR * 1.3 + V(0, 0, -0.5)], N(q, 12, 7))
        if k % 2:
            braid(T, path, 2, 0.7, 2, lambda t: 0.9 * (1 - 0.6 * t) + 0.25, sides=5, bump=0.12, seed=seed + k)
        else:
            tube2(T, path, [1.3 * (1 - 0.7 * i / (len(path) - 1)) + 0.25 for i in range(len(path))], N(q, 6, 4), bump=0.14, seed=seed + k)
    for k in range(vines):
        a = rng.uniform(0, TAU)
        vine(FA, FA, FA, rng, c + V(math.cos(a), math.sin(a), 0) * rR * rng.uniform(0.3, 1.0) + V(0, 0, cH * rng.uniform(0.6, 1.0)), rng.uniform(5, cH * 0.7), 0.16, 0.7, 0.7, 1.5, 4, None, q)
    for k in range(clumps):
        a = rng.uniform(0, TAU)
        leaf_ring(FA, FA, rng, c + V(math.cos(a), math.sin(a), 0) * rR * rng.uniform(0.2, 1.0) + V(0, 0, cH * rng.uniform(0.1, 1.0)), N(q, 6, 3), 4, 1.8)


def m_pyramide(P, rng, q, nt=5, half=28, th=8.0, setback=5.5, ruin=0.0, courses=5, stair_w=9.0, seed=0, tree=False):
    AC = P["Accent"]
    halves = [half - setback * j for j in range(nt)]
    slope = setback * 0.76
    blk = 5.0 / max(q, 0.6) ** 0.5
    for j in range(nt):
        chips = []
        if ruin:
            for _ in range(int(2 + ruin * 5)):
                a = rng.choice([(1, 1), (-1, 1), (1, -1), (-1, -1)])
                chips.append((V(a[0] * halves[j], a[1] * halves[j], rng.uniform(0, th)), rng.uniform(4, 8) * (0.6 + ruin), rng.uniform(1.0, 3.0) * (0.5 + ruin)))
        tier(P, rng, V(0, 0, th * j), halves[j], halves[j], halves[j] - slope, halves[j] - slope, th, courses, blk=blk, deform=make_deform(0.18 + ruin * 0.2, 0.15, chips, seed + j), seed=seed + j)

    def half_at(z):
        j = min(nt - 1, int(z / th))
        return halves[j] - slope * ((z - th * j) / th)
    ns = int(nt * th)
    for i in range(ns):
        if ruin and rng.random() < ruin * 0.25:
            continue
        z = i + 0.5
        h_ = half_at(z)
        stone(P, rng, V(rng.uniform(-0.1, 0.1), -h_ + 0.2, z), (stair_w, 1.9, 1.0))
        for s in (-1, 1):
            stone(P, rng, V(s * (stair_w / 2 + 0.7), -h_ + 0.2, z + 0.5), (1.4, 1.9, 2.0), key="RockB")
        if i % 4 == 2:
            box(AC, V(0, -h_ - 0.78, z + 0.45), (stair_w * 0.35, 0.16, 0.14))
    topz = th * nt
    ht = halves[-1] - slope
    sh = 7.0
    if not ruin or ruin < 0.5:
        for sx in (-1, 1):
            stone(P, rng, V(sx * (ht * 0.55), 0, topz + sh / 2), (2.2, ht * 1.1, sh))
        stone(P, rng, V(0, ht * 0.55, topz + sh / 2), (ht * 1.1, 2.0, sh))
        for sx in (-1, 1):
            stone(P, rng, V(sx * ht * 0.48, -ht * 0.55, topz + sh / 2), (ht * 0.32, 2.0, sh), key="RockB")
        stone(P, rng, V(0, -ht * 0.55, topz + sh - 0.8), (ht * 1.1, 2.4, 1.6), key="RockB")
        for lv, (sx, sz) in enumerate(((1.35, 1.2), (1.1, 1.0), (0.8, 0.9))):
            stone(P, rng, V(0, 0, topz + sh + 0.6 + lv * 1.1), (ht * 2 * sx * 0.62, ht * 2 * sx * 0.62, sz), key="RockB")
        box(AC, V(0, 0, topz + sh + 4.4), (1.6, 1.6, 2.6), top=0.2)
        for sx in (-1, 1):
            for sy in (-1, 1):
                box(AC, V(sx * ht * 0.9, sy * ht * 0.9, topz + 1.1), (1.1, 1.1, 2.2), top=0.5)
    else:
        rubble(P, rng, q, V(0, 0, topz), ht, 14, 4.5)
        for sx in (-1, 1):
            stone(P, rng, V(sx * ht * 0.55, ht * 0.4, topz + 2.8), (2.2, ht * 0.5, 5.6))
    rubble(P, rng, q, V(0, 0, 0), half * 1.25, 14, 5)
    if tree:
        trunk = bez([V(3, 2, topz - 1), V(5, 4, topz + 12), V(1, 3, topz + 24), V(-2, 0, topz + 34)], N(q, 10, 6))
        braid(P["Trunk"], trunk, 3, 0.8, 1.2, lambda t: 2.0 * (1 - 0.5 * t), sides=N(q, 6, 4), bump=0.1, seed=seed)
        cA = P["Foliage_A"]
        for k in range(N(q, 14, 6)):
            a = rng.uniform(0, TAU)
            leaf_ring(cA, cA, rng, V(math.cos(a) * 9, math.sin(a) * 9, topz + 32 + rng.uniform(-3, 5)), N(q, 5, 3), 7, 3.2)
    cover_ruin(P, rng, q, seed, roots=N(q, 9, 4), rcenter=V(0, 0, 0), rR=half * 0.92, rH=th * nt * 0.9, vines=N(q, 10, 4), clumps=N(q, 14, 5), cH=th * nt)


model("pyramide_degres_a", "temples", TMP, "Pyramide a 5 degres de 56 studs de cote et 47 de haut, escalier axial, sanctuaire sommital, racines et mousse.",
      PAL_TEMPLE, m_pyramide, nt=5, half=28, th=8.0, setback=5.5, courses=5, seed=3)
model("pyramide_degres_b", "temples", TMP, "Pyramide a 7 degres de 84 studs de cote et 56 de haut, sommet effondre, arbre sur la plate-forme.",
      PAL_TEMPLE, m_pyramide, nt=7, half=42, th=8.0, setback=5.6, ruin=0.7, courses=5, stair_w=11.0, seed=11, tree=True)

def column(P, rng, q, c, r, h, key="Rock", broken=0.0, sides=10, cap=True):
    """Fut a tambours (anneaux), base et chapiteau carres."""
    n = max(3, int(h / 2.6))
    top = h * (1 - broken)
    pts = [c + V(rng.uniform(-0.08, 0.08) * (i > 0), rng.uniform(-0.08, 0.08) * (i > 0), top * i / n) for i in range(n + 1)]
    rad = [r * (1 - 0.1 * i / n) * (1.1 if i % 2 == 0 else 1.0) for i in range(n + 1)]
    tube2(P[key], pts, rad, sides, bump=0.05, seed=c.x, tip=False, cap1=True)
    box(P[key], c + V(0, 0, 0.5), (r * 2.7, r * 2.7, 1.0), jit=0.02, rng=rng)
    if cap and broken == 0.0:
        box(P["RockB"], c + V(0, 0, h + 0.5), (r * 3.0, r * 3.0, 1.0), top=1.15, rng=rng, jit=0.02)
        box(P["RockB"], c + V(0, 0, h - 0.4), (r * 2.4, r * 2.4, 0.8))


def m_facade(P, rng, q, seed=5):
    AC = P["Accent"]
    tier(P, rng, V(0, 0, 0), 31, 17, 30, 16, 3.0, 2, blk=5.5 / max(q, 0.6) ** 0.5, deform=make_deform(0.12, 0.2, (), seed), seed=seed)
    for i in range(5):  # perron
        stone(P, rng, V(0, -17.5 - i * 0.9, 3.0 - i * 0.55 - 0.3), (22, 1.9, 0.6 + i * 0.55 + 0.4))
    for s in (-1, 1):  # pylones lateraux
        tier(P, rng, V(s * 20, 0, 3.0), 8, 8, 6.4, 6.6, 25, 6, blk=4.5 / max(q, 0.6) ** 0.5,
             deform=make_deform(0.2, 0.15, ((V(-s * 6.4, -6, 22), 6, 2.5 if s < 0 else 0.6),), seed + s), seed=seed + s)
        for gx in range(2):
            for gz in range(3):
                box(P["RockB"], V(s * 20 + (gx - 0.5) * 4.6, -8.1, 9 + gz * 5.8), (3.4, 0.6, 4.4), rng=rng, jit=0.03)
                if (gx + gz) % 2 == 0:
                    box(AC, V(s * 20 + (gx - 0.5) * 4.6, -8.5, 9 + gz * 5.8), (1.5, 0.2, 2.2), top=0.8)
        stone(P, rng, V(s * 20, 0, 28.9), (17.6, 17.6, 1.4), key="RockB")
    for i, x in enumerate((-9, -3, 3, 9)):
        column(P, rng, q, V(x, -11, 3.0), 1.5, 19, broken=0.0 if i != 0 else 0.0)
    stone(P, rng, V(0, -11, 24.2), (23, 3.6, 2.4), key="RockB")
    for i in range(9):
        box(AC, V(-10.5 + i * 2.6, -13.0, 24.2), (1.2, 0.3, 1.2), top=0.7)
    for (x0, x1) in ((-12.5, -3.2), (3.2, 12.5)):  # mur de fond
        stone(P, rng, V((x0 + x1) / 2, -2, 17), (x1 - x0, 3.0, 28))
    stone(P, rng, V(0, -2, 22), (6.6, 3.0, 11))
    for s in (-1, 1):
        stone(P, rng, V(s * 3.5, -2.2, 14), (1.4, 3.4, 22), key="RockB")
    stone(P, rng, V(0, -2.2, 9.4), (8.2, 3.4, 1.4), key="RockB")
    rubble(P, rng, q, V(0, -20, 3), 22, 18, 3.5)
    cover_ruin(P, rng, q, seed, roots=N(q, 7, 3), rcenter=V(-20, -2, 0), rR=8, rH=28, vines=N(q, 10, 4), clumps=N(q, 14, 5), cH=30)


def m_escalier(P, rng, q, ns=28, W=34.0, seed=7):
    AC = P["Accent"]
    rise, run = 0.7, 1.5
    for i in range(ns):
        if 8 < i < 24 and rng.random() < 0.08:
            continue
        sz = (W + rng.uniform(-0.3, 0.3), run * (ns - i) + 1.0, rise * (i + 1))
        box(P["RockB" if rng.random() < 0.3 else "Rock"], V(0, -(ns * run) / 2 + (i * run) + sz[1] / 2 - 1.0 + 0.0, sz[2] / 2), sz, 0.0, None, 1.0, rng, 0.012)
        if i % 3 == 1:
            box(AC, V(0, -(ns * run) / 2 + i * run + 0.2, rise * (i + 1) + 0.04), (3.4, 0.3, 0.08))
    top = rise * ns
    for s in (-1, 1):
        for i in range(0, ns, 2):
            h_ = rise * (i + 1)
            stone(P, rng, V(s * (W / 2 + 1.3), -(ns * run) / 2 + i * run + run, (h_ + 3.0) / 2), (2.6, run * 2.1, h_ + 3.0), key="RockB")
        for k in range(3):
            stone(P, rng, V(s * (W / 2 + 1.3), -ns * run / 2 + 2 + k * 2.2, 3.4 + k * 0.3), (2.0, 1.8, 1.2 + k * 0.5), 0.2 * k)
    zz = top
    tier(P, rng, V(0, ns * run / 2 + 6, zz - 0.2), W / 2 + 3, 7, W / 2 + 2.4, 6.6, 3.0, 2, blk=5.0, deform=make_deform(0.12, 0.2, (), seed), seed=seed)
    for x in (-12, -4, 4, 12):
        column(P, rng, q, V(x, ns * run / 2 + 7, zz + 2.8), 1.4, 9 if abs(x) < 8 else 6, broken=0.0 if abs(x) < 8 else 0.4)
    for s in (-1, 1):  # gardiens a l'entree
        tier(P, rng, V(s * (W / 2 + 4.5), -ns * run / 2 - 3, 0), 3, 3, 2.4, 2.4, 5.5, 3, blk=3.0, seed=seed)
        box(AC, V(s * (W / 2 + 4.5), -ns * run / 2 - 3, 5.8), (2.0, 2.0, 0.6), top=0.4)
    rubble(P, rng, q, V(0, -ns * run / 2 - 4, 0), 26, 14, 3.5)
    cover_ruin(P, rng, q, seed, roots=N(q, 8, 3), rcenter=V(0, 5, 0), rR=20, rH=top, vines=N(q, 8, 3), clumps=N(q, 12, 5), cH=top + 6)
    FA, T = P["Foliage_A"], P["Trunk"]
    for k in range(N(q, 5, 2)):  # racines qui traversent les marches
        x = rng.uniform(-W * 0.4, W * 0.4)
        pts = []
        for i in range(0, ns, 2):
            pts.append(V(x + 1.6 * math.sin(i * 0.4 + k) + rng.gauss(0, 0.2), -(ns * run) / 2 + i * run + 0.5, rise * (i + 1) + 0.35))
        tube2(T, pts, [0.7 - 0.3 * i / len(pts) for i in range(len(pts))], 5, bump=0.18, seed=seed + k, tip=True)


def m_idole(P, rng, q, seed=9):
    GL = P["Glow"]
    tier(P, rng, V(0, 0, 0), 9, 9, 7.2, 7.2, 6.0, 3, blk=3.5, deform=make_deform(0.12, 0.25, (), seed), seed=seed)
    stone(P, rng, V(0, 0, 8.0), (12, 8.5, 4.2), top=0.9)
    for s in (-1, 1):
        stone(P, rng, V(s * 3.6, -5.2, 8.0), (3.8, 4.4, 3.4))
        stone(P, rng, V(s * 5.2, -1.0, 12.0), (3.0, 3.6, 7.0), top=0.85)
        stone(P, rng, V(s * 4.6, -4.4, 11.0), (2.8, 5.2, 2.6))
        stone(P, rng, V(s * 3.9, -6.2, 9.9), (3.0, 3.2, 1.6), key="RockB")
    stone(P, rng, V(0, 0, 14.2), (9.4, 6.4, 9.0), top=0.88)
    for s in (-1, 1):
        stone(P, rng, V(s * 4.9, 0, 18.4), (3.4, 4.4, 2.6), top=0.8, key="RockB")
    stone(P, rng, V(0, 0, 18.9), (3.6, 3.6, 1.6), key="RockB")
    for i in range(7):  # collier
        a = lerp(-1.1, 1.1, i / 6)
        stone(P, rng, V(math.sin(a) * 4.0, -3.35 - 0.3 * math.cos(a), 17.0 - abs(a) * 1.6), (1.3, 0.8, 1.3), key="RockB")
    for i in range(5):
        box(GL, V(-3.0 + i * 1.5, -3.5, 13.2), (0.55, 0.22, 2.4 - 0.4 * abs(i - 2)))
    stone(P, rng, V(0, -0.2, 22.8), (7.0, 6.2, 7.0), top=0.95)
    stone(P, rng, V(0, -3.3, 23.9), (7.8, 1.5, 1.3), key="RockB")
    stone(P, rng, V(0, -3.5, 22.4), (1.5, 2.0, 3.2))
    for s in (-1, 1):
        box(GL, V(s * 1.9, -3.55, 23.4), (1.5, 0.5, 0.9))
        sd = V(s * 3.6, 0, 22.6)
        tube2(P["Rock"], [sd, sd + V(s * 0.7, 0, 0)], [1.5, 1.5], 8, tip=False, cap1=True, cap0=True)
    stone(P, rng, V(0, -3.4, 20.9), (4.4, 1.0, 1.0), key="RockB")
    for i in range(4):
        stone(P, rng, V(-1.5 + i, -3.55, 21.5), (0.55, 0.5, 0.7), key="Rock")
    for k, (sw, sh_) in enumerate(((8.2, 1.6), (6.8, 1.6), (5.2, 1.5))):
        stone(P, rng, V(0, 0, 26.7 + k * 1.5), (sw, sw * 0.88, sh_), key="RockB" if k % 2 == 0 else "Rock")
    for i in range(7):
        a = i / 7 * TAU
        box(P["Rock"], V(math.cos(a) * 3.1, math.sin(a) * 2.8, 32.2), (1.1, 1.1, 3.6 + (i % 2) * 1.4), top=0.2, rng=rng, jit=0.04)
    rubble(P, rng, q, V(0, 0, 0), 12, 8, 3)
    cover_ruin(P, rng, q, seed, roots=N(q, 5, 3), rcenter=V(0, 0, 0), rR=6, rH=24, vines=N(q, 6, 3), clumps=N(q, 8, 4), cH=26)


def m_arche(P, rng, q, seed=13):
    AC = P["Accent"]
    for s in (-1, 1):
        tier(P, rng, V(s * 9.5, 0, 0), 3.6, 3.6, 3.0, 3.0, 24, 8, blk=3.2, deform=make_deform(0.16, 0.2, ((V(-s * 3, -3, 20), 4, 1.5),), seed + s), seed=seed + s)
        box(P["RockB"], V(s * 9.5, 0, 0.7), (8.6, 8.6, 1.4), top=0.92, rng=rng, jit=0.02)
    for j in range(6):
        wdt = (j + 1) * 1.45 + 0.9
        for s in (-1, 1):
            xo = s * (9.5 - 3.0 + wdt / 2)
            stone(P, rng, V(xo, 0, 24 + 1.1 + j * 2.2), (wdt, 6.4 - j * 0.2, 2.2), key="RockB" if j % 2 else "Rock")
    stone(P, rng, V(0, 0, 24 + 1.1 + 6 * 2.2), (3.4, 5.6, 2.4), key="RockB")
    box(AC, V(0, -3.3, 24 + 1.1 + 5 * 2.2), (1.7, 0.3, 1.7), top=0.6)
    for i in range(5):
        box(AC, V(-8 + i * 0.4 - 9.5, -3.7, 6 + i * 3.4), (0.4, 0.2, 1.6))
        box(AC, V(8 - i * 0.4 + 9.5 - 19, -3.7, 6 + i * 3.4), (0.4, 0.2, 1.6))
    rubble(P, rng, q, V(0, -3, 0), 14, 12, 3.5)
    cover_ruin(P, rng, q, seed, roots=N(q, 6, 3), rcenter=V(0, 0, 0), rR=9, rH=26, vines=N(q, 9, 4), clumps=N(q, 10, 4), cH=36)


def m_colonnes(P, rng, q, seed=17):
    tier(P, rng, V(0, 0, 0), 16, 11, 15.4, 10.5, 2.4, 2, blk=4.0, deform=make_deform(0.14, 0.2, (), seed), seed=seed)
    for i, (x, y, h_, br) in enumerate(((-10, -3, 16, 0.0), (-3, -4, 12, 0.35), (4, -3, 9, 0.55), (11, -4, 14, 0.2), (-9, 5, 7, 0.6), (3, 5, 15, 0.1))):
        column(P, rng, q, V(x, y, 2.4), 1.4, h_, broken=br)
    stone(P, rng, V(-6.8, -3.4, 18.6), (10, 3.4, 2.0), key="RockB", rot=Matrix.Rotation(0.08, 3, "Y").to_4x4())
    for k in range(4):
        tube2(P["Rock"], [V(-12 + k * 2.6, -10, 1.4), V(-12 + k * 2.6 + 2.4, -10.4, 1.4)], [1.4, 1.4], 9, tip=False, cap0=True, cap1=True)
    for k in range(3):
        box(P["Accent"], V(-9 + k * 9, -8.2, 2.6), (1.4, 0.2, 0.2))
    rubble(P, rng, q, V(0, 0, 0), 14, 12, 3.2)
    cover_ruin(P, rng, q, seed, roots=N(q, 4, 2), rcenter=V(2, 2, 0), rR=9, rH=14, vines=N(q, 6, 3), clumps=N(q, 10, 4), cH=14)


PAL_IDOLE = dict(PAL_TEMPLE)
PAL_IDOLE.pop("Accent")
PAL_IDOLE["Glow"] = (110, 255, 190)
model("facade_temple", "temples", TMP, "Facade de temple de 62 studs : deux pylones a reliefs de 29 studs, quatre colonnes, porte, perron, racines.",
      PAL_TEMPLE, m_facade)
model("escalier_temple", "temples", TMP, "Grand escalier de 34 studs de large, 28 marches (19 studs), parapets, terrasse a colonnes, racines sur les marches.",
      PAL_TEMPLE, m_escalier)
model("idole_geante", "temples", TMP, "Idole assise de 36 studs de haut sur piedestal : visage a yeux lumineux (Glow), coiffe a pointes, runes.",
      PAL_IDOLE, m_idole)
model("arche_temple", "temples", TMP, "Arche a encorbellement de 38 studs de haut, deux piles de 24 studs, clef de voute doree.", PAL_TEMPLE, m_arche)
model("colonnes_ruinees", "temples", TMP, "Terrasse de six colonnes brisees (7 a 16 studs) et tambours tombes.", PAL_TEMPLE, m_colonnes)

# ----------------------------------------------------------------------------------------------
# 6. Bambou : ponts, sanctuaire, terrasses
# ----------------------------------------------------------------------------------------------

PAL_BAMBOU = {"Wood": (178, 170, 96), "Accent": (196, 60, 52), "Foliage_A": (46, 112, 50), "Foliage_B": (116, 176, 70), "Rock": (128, 126, 114), "Moss": C_MOSS}
BAM = ["foret_bambous", "jungle", "archipel_tropical"]


def culm(part, base, d, L, r, node=3.0, sides=5):
    """Chaume de bambou : tige a noeuds renfles tous les `node` studs."""
    d = Vector(d).normalized()
    base = Vector(base)
    n = max(1, int(L / node))
    pts, rad = [], []
    for i in range(n + 1):
        s = min(L, i * L / n)
        p = base + d * s
        if 0 < i < n:
            pts += [p - d * 0.14, p, p + d * 0.14]
            rad += [r, r * 1.22, r]
        else:
            pts.append(p)
            rad.append(r * (1.1 if i == 0 else 0.92))
    tube2(part, pts, rad, sides, tip=False, cap0=True, cap1=True)


def lash(part, p, d, r):
    d = Vector(d).normalized()
    tube2(part, [p - d * 0.2, p + d * 0.2], [r * 1.4, r * 1.4], 5, tip=False, cap0=True, cap1=True)


def m_pont_bambou(P, rng, q, L=30.0, W=5.0, z0=4.2, seed=0):
    WD, AC, FA, FB, RO, MO = P["Wood"], P["Accent"], P["Foliage_A"], P["Foliage_B"], P["Rock"], P["Moss"]
    hump = lambda x: 0.6 * (1 - (2 * x / L) ** 2)  # noqa: E731
    for k in range(7):
        y = -W / 2 + 0.45 + k * (W - 0.9) / 6
        pts = [V(-L / 2 + L * i / 10, y, z0 + hump(-L / 2 + L * i / 10)) for i in range(11)]
        for a, b in zip(pts, pts[1:]):
            culm(WD, a, b - a, (b - a).length, 0.42, 5.0)
    xs = [-L / 2 + 1.5 + i * 3.0 for i in range(int(L / 3.0))]
    for x in xs:
        culm(WD, V(x, -W / 2 - 0.4, z0 - 0.6 + hump(x)), V(0, 1, 0), W + 0.8, 0.5, 5.0)
        for sy in (-1, 1):
            lash(AC, V(x, sy * (W / 2 - 0.1), z0 - 0.3 + hump(x)), V(1, 0, 0), 0.5)
    for x in (-L / 2 + 3, -L / 4, 0, L / 4, L / 2 - 3):
        for sy in (-1, 1):
            h_ = z0 + hump(x)
            culm(WD, V(x - 0.8, sy * W * 0.5, -0.3), V(0.8, -sy * 0.3, h_ + 0.3), math.hypot(0.8, h_ + 0.3), 0.55, 4.0)
            culm(WD, V(x + 0.8, sy * W * 0.5, -0.3), V(-0.8, -sy * 0.3, h_ + 0.3), math.hypot(0.8, h_ + 0.3), 0.55, 4.0)
            lash(AC, V(x, sy * (W * 0.5 - 0.1), h_ * 0.97), V(0, 0, 1), 0.55)
        culm(WD, V(x, -W * 0.5 - 0.4, 1.8), V(0, 1, 0), W + 0.8, 0.45, 5.0)
    px = [-L / 2 + 0.5 + i * (L - 1) / 6 for i in range(7)]
    for sy in (-1, 1):
        for x in px:
            culm(WD, V(x, sy * (W / 2 - 0.1), z0 + hump(x) - 0.3), V(0, 0, 1), 4.2, 0.4, 2.1)
            lash(AC, V(x, sy * (W / 2 - 0.1), z0 + hump(x) + 1.6), V(0, 0, 1), 0.4)
        for zz in (1.4, 3.0):
            for a, b in zip(px, px[1:]):
                culm(WD, V(a, sy * (W / 2 - 0.1), z0 + hump(a) + zz), V(b - a, 0, hump(b) - hump(a)), b - a, 0.28, 3.0)
        for a, b in zip(px, px[1:]):
            culm(WD, V(a, sy * (W / 2 - 0.1), z0 + hump(a) + 0.3), V(b - a, 0, hump(b) - hump(a) + 2.6), math.hypot(b - a, 2.6), 0.2, 3.0)
    for x in (-L / 2 - 2.5, L / 2 + 2.5):
        bm = RK.boulder_bm(rng, (4.5, 4.2, 2.0), sub=2, lump=0.2, cut=0.5, facet=8)
        add_bm(RO, bm, V(x, 0, 0.2), rng.uniform(0, TAU))
    skin(P, "Rock", "Moss", nz=0.5, off=0.15, nzv=0.3, f=0.2, seed=seed)
    for x in (px[0], px[-1], px[3]):
        for sy in (-1, 1):
            leaf_ring(FB, FA, rng, V(x, sy * W / 2, z0 + hump(x) + 4.0), N(q, 6, 3), 3.2, 0.9)
    for k in range(N(q, 5, 2)):
        x = rng.uniform(-L / 2, L / 2)
        leaf_ring(FB, FA, rng, V(x, rng.choice((-1, 1)) * W * 0.5, z0 + hump(x) - 1.5), N(q, 4, 2), 2.5, 0.8, 0.0, 0.3, 0.8)
    for x in (-5.0, 7.0):  # lanternes
        box(AC, V(x, W / 2 - 0.1, z0 + hump(x) + 3.4), (0.7, 0.7, 0.9), top=0.7)


def m_sanctuaire(P, rng, q, seed=3):
    WD, AC, FA, FB, RO, MO = P["Wood"], P["Accent"], P["Foliage_A"], P["Foliage_B"], P["Rock"], P["Moss"]
    S = 7.0
    zf = 3.2
    for sx in (-1, 0, 1):
        for sy in (-1, 0, 1):
            culm(WD, V(sx * S * 0.9, sy * S * 0.9, -0.3), Z, zf + 0.7, 0.55, 2.0)
    for k in range(14):
        box(WD, V(-S + 0.5 + k * (2 * S - 1) / 13, 0, zf + 0.15), (0.85, 2 * S + 0.6, 0.3), rng=rng, jit=0.03)
    for sx in (-1, 1):
        culm(WD, V(sx * S, -S - 0.3, zf), V(0, 2 * S + 0.6, 0), 2 * S + 0.6, 0.45, 3.5)
    for sy in (-1, 1):
        culm(WD, V(-S - 0.3, sy * S, zf), V(2 * S + 0.6, 0, 0), 2 * S + 0.6, 0.45, 3.5)
    for sx in (-1, 1):
        for sy in (-1, 1):
            culm(WD, V(sx * (S - 0.4), sy * (S - 0.4), zf), Z, 9.5, 0.6, 3.2)
    for zz in (zf + 3.2, zf + 7.5):
        for sx in (-1, 1):
            culm(WD, V(sx * (S - 0.4), -S + 0.4, zz), V(0, 2 * S - 0.8, 0), 2 * S - 0.8, 0.32, 3.0)
        for sy in (-1, 1):
            culm(WD, V(-S + 0.4, sy * (S - 0.4), zz), V(2 * S - 0.8, 0, 0), 2 * S - 0.8, 0.32, 3.0)
    for k in range(8):  # treillis lateral
        for sx in (-1, 1):
            y0 = -S + 0.9 + k * (2 * S - 1.8) / 8
            culm(WD, V(sx * (S - 0.4), y0, zf + 0.5), V(0, 1.7, 2.4), 2.9, 0.16, 3.0)
            culm(WD, V(sx * (S - 0.4), y0 + 1.7, zf + 0.5), V(0, -1.7, 2.4), 2.9, 0.16, 3.0)
    eaves, zr, ridge = 11.0, zf + 7.8, zf + 14.0
    for face in range(4):
        yaw = face * math.pi / 2
        rot = Matrix.Rotation(yaw, 3, "Z")
        nrows = N(q, 8, 5)
        for j in range(nrows):
            u = j / nrows
            hw = eaves * (1 - u)
            nb = max(2, int(2 * hw / 1.5))
            for i in range(nb):
                x = -hw + (i + 0.5) * 2 * hw / nb
                pos = V(x * 1.0, -eaves * (1 - u) - 0.2 * 0, lerp(zr, ridge, u))
                d = V(0.0, -(eaves - 0) * 0.5, -(ridge - zr) * 0.55).normalized() + V(0, 0, 0)
                leaf(FB if (i + j) % 2 else FA, rot @ pos, rot @ d, 3.4, 1.0, 0.1, 2, 0.1, two=True, part2=FA)
    box(AC, V(0, 0, ridge + 0.7), (1.4, 1.4, 2.2), top=0.2)
    for k in range(10):
        a = k / 10 * TAU
        box(AC, V(math.cos(a) * (eaves - 0.5), math.sin(a) * (eaves - 0.5), zr - 1.0), (0.45, 0.45, 1.2 + (k % 3) * 0.4), top=0.5)
    for i in range(6):
        stone_ = RK.rock_chunk(rng, 2.0)
        add_bm(RO, stone_, V(-4 + i * 1.6, -S - 4.5 - (i % 2) * 0.6, 0), rng.uniform(0, 6))
    for i in range(5):
        box(RO, V(0, -S - 0.6 - (4 - i) * 0.9, zf * (i + 1) / 5 - 0.2), (4.0, 1.4, zf * (i + 1) / 5), rng=rng, jit=0.03)
    for sx in (-1, 1):  # portique d'entree
        culm(WD, V(sx * 4.2, -S - 8, -0.4), Z, 9.0, 0.5, 3.0)
    culm(WD, V(-5.5, -S - 8, 8.4), V(1, 0, 0), 11, 0.42, 3.0)
    culm(WD, V(-4.5, -S - 8, 6.8), V(1, 0, 0), 9, 0.3, 3.0)
    for sx in (-1, 1):
        lash(AC, V(sx * 4.2, -S - 8, 7.0), Z, 0.5)
    for k in range(5):
        tube2(AC, [V(-3 + k * 1.5, -S - 8, 6.8), V(-3 + k * 1.5, -S - 8, 5.2 - (k % 2) * 0.6)], [0.07, 0.07], 3, tip=False)
        box(AC, V(-3 + k * 1.5, -S - 8, 4.8 - (k % 2) * 0.6), (0.5, 0.15, 0.9))
    bm = RK.boulder_bm(rng, (2.0, 2.0, 2.6), sub=2, lump=0.12, cut=0.5, facet=5)
    add_bm(RO, bm, V(7.5, -S - 5, 0), 0.3)
    skin(P, "Rock", "Moss", nz=0.5, off=0.15, nzv=0.3, f=0.2, seed=seed)
    for k in range(N(q, 5, 3)):
        a = rng.uniform(0, TAU)
        fern_clump(FB, FA, rng, V(math.cos(a), math.sin(a), 0) * rng.uniform(S + 3, S + 7), N(q, 5, 3), 4, segs=5)


def m_terrasse_bambou_a(P, rng, q, S=12.0, zf=6.0, seed=5):
    WD, AC, FA, FB, RO, MO = P["Wood"], P["Accent"], P["Foliage_A"], P["Foliage_B"], P["Rock"], P["Moss"]
    gp = [-S + 1.2 + i * (2 * S - 2.4) / 3 for i in range(4)]
    for x in gp:
        for y in gp:
            culm(WD, V(x, y, -0.4), Z, zf + 0.5, 0.6, 3.0)
    for zz in (1.6, 4.0):
        for a in gp:
            culm(WD, V(gp[0], a, zz), V(gp[-1] - gp[0], 0, 0), gp[-1] - gp[0], 0.34, 3.0)
            culm(WD, V(a, gp[0], zz + 0.3), V(0, gp[-1] - gp[0], 0), gp[-1] - gp[0], 0.34, 3.0)
    for k in range(3):
        for s in (-1, 1):
            culm(WD, V(gp[k], gp[0] - 0.4 if s < 0 else gp[-1] + 0.4, 0.2), V(gp[k + 1] - gp[k], 0, 3.8), math.hypot(gp[1] - gp[0], 3.8), 0.22, 3.0)
    for x in gp:
        for y in gp[:1] + gp[-1:]:
            lash(AC, V(x, y, 1.6), Z, 0.6)
    for k in range(int(2 * S / 1.1)):
        box(WD, V(-S + 0.55 + k * 1.1, 0, zf + 0.15), (0.95, 2 * S, 0.3), rng=rng, jit=0.02)
    for sx in (-1, 1):
        for i in range(8):
            culm(WD, V(sx * (S - 0.2), -S + 0.4 + i * 3.4, zf), Z, 3.6, 0.35, 1.8)
        for zz in (1.5, 3.2):
            culm(WD, V(sx * (S - 0.2), -S, zf + zz), V(0, 2 * S, 0), 2 * S, 0.25, 3.0)
    for i in range(8):
        culm(WD, V(-S + 0.4 + i * 3.1, S - 0.2, zf), Z, 3.6, 0.35, 1.8)
    for zz in (1.5, 3.2):
        culm(WD, V(-S, S - 0.2, zf + zz), V(2 * S, 0, 0), 2 * S, 0.25, 3.0)
    for i in range(8):
        box(RO, V(0, -S - 1.0 - (7 - i) * 0.8, zf * (i + 1) / 8 - 0.1), (5.0, 1.2, zf * (i + 1) / 8), rng=rng, jit=0.03)
    for k in range(3):
        c = V(-S + 3 + k * 7.5, S - 2.0, zf + 0.9)
        box(WD, c, (3.0, 1.4, 1.2), rng=rng, jit=0.02)
        fern_clump(FB, FA, rng, c + V(0, 0, 0.6), N(q, 5, 3), 3.0, segs=5)
    for sx in (-1, 1):
        culm(WD, V(sx * (S - 0.2), -S + 0.2, zf), Z, 7.0, 0.4, 3.5)
        box(AC, V(sx * (S - 0.2), -S + 0.2, zf + 7.4), (0.9, 0.9, 1.1), top=0.7)
    skin(P, "Rock", "Moss", nz=0.5, off=0.14, nzv=0.3, f=0.2, seed=seed)
    for x in gp[::3]:
        for y in gp[::3]:
            leaf_ring(FB, FA, rng, V(x, y, 0.2), N(q, 6, 3), 4.5, 1.2)


def m_terrasse_bambou_b(P, rng, q, seed=6):
    WD, AC, FA, FB, RO, MO = P["Wood"], P["Accent"], P["Foliage_A"], P["Foliage_B"], P["Rock"], P["Moss"]
    tier(P, rng, V(0, 12, 0), 18, 4, 17.2, 3.4, 14.0, 7, blk=4.2 / max(q, 0.6) ** 0.5, keys=("Rock", "Rock"), deform=make_deform(0.2, 0.15, (), seed), seed=seed)
    for lv in range(3):
        zf = 3.0 + lv * 3.4
        y0 = -4.0 + lv * 5.2
        for x in (-12, -4, 4, 12):
            for dy in (0.0, 4.0):
                culm(WD, V(x, y0 + dy, -0.3), Z, zf + 0.4, 0.5, 3.0)
        for k in range(int(26 / 1.05)):
            box(WD, V(-13 + k * 1.05, y0 + 2.0, zf + 0.1), (0.92, 5.2, 0.26), rng=rng, jit=0.02)
        for zz in (1.2, 2.4):
            culm(WD, V(-13, y0 - 0.5, zf + zz), V(26, 0, 0), 26, 0.22, 3.0)
        for i in range(9):
            culm(WD, V(-13 + i * 3.25, y0 - 0.5, zf), Z, 2.6, 0.28, 1.4)
        for i in range(5):
            box(RO, V(-3 + i * 0.1, y0 - 3.2 - (4 - i) * 0.5 * 0, zf - 1.6 + i * 0.7), (3.4, 0.9, 0.7), rng=rng, jit=0.03)
        for k in range(N(q, 4, 2)):
            fern_clump(FB, FA, rng, V(rng.uniform(-11, 11), y0 + 3.2, zf + 0.5), N(q, 5, 3), 2.8, segs=5)
        for k in range(3):
            lash(AC, V(-9 + k * 9, y0 - 0.5, zf + 2.4), V(0, 1, 0), 0.4)
        for i in range(0, 26, 2):
            lash(AC, V(-13 + i, y0 - 0.5, zf + 1.2), Z, 0.3)
    for k in range(3):  # gouttiere de bambou
        culm(WD, V(-8, 9.5, 12.0 - k * 1.3), V(0.4, -1, -0.12), 7, 0.45, 3.5)
    skin(P, "Rock", "Moss", nz=0.45, off=0.16, nzv=0.3, f=0.15, seed=seed)
    for k in range(N(q, 6, 3)):
        leaf_ring(FB, FA, rng, V(rng.uniform(-14, 14), -9 + rng.uniform(0, 2), 0.3), N(q, 6, 3), 4.5, 1.2)
    for s in (-1, 1):
        for k in range(N(q, 5, 3)):
            vine(FA, FB, FA, rng, V(s * rng.uniform(5, 17), 9, 14), rng.uniform(4, 10), 0.14, 0.5, 0.7, 1.4, 4, None, q)


model("pont_bambou", "bambou", BAM, "Pont de bambou de 30 studs sur chevalets croises, rambardes, ligatures rouges, deux socles de pierre.",
      PAL_BAMBOU, m_pont_bambou)
model("sanctuaire_bambou", "bambou", BAM, "Pavillon de bambou sur pilotis (14 studs de cote, 17 de haut), toit de chaume a quatre pans, portique et perron.",
      PAL_BAMBOU, m_sanctuaire)
model("terrasse_bambou_a", "bambou", BAM, "Terrasse de bambou de 24 x 24 studs a 6 studs du sol, rambardes, escalier de pierre, jardinieres.",
      PAL_BAMBOU, m_terrasse_bambou_a)
model("terrasse_bambou_b", "bambou", BAM, "Trois terrasses de bambou en gradins devant un mur de soutenement de pierre moussue de 14 studs.",
      PAL_BAMBOU, m_terrasse_bambou_b)

# ----------------------------------------------------------------------------------------------
# 7. Cascades modulaires : levre rocheuse et bassin
# ----------------------------------------------------------------------------------------------

PAL_CASCADE = {"Rock": (122, 120, 108), "RockB": (88, 90, 84), "Moss": C_MOSS, "Accent": (214, 238, 246), "Foliage_A": C_FA, "Foliage_B": C_FB}
CAS = ["jungle", "foret_nuages", "lacs_altitude", "foret_bambous"]


def m_cascade(P, rng, q, W=36.0, D=24.0, H=18.0, steps=1, chans=((0.0, 4.5),), seed=2):
    RO, RB, MO, AC, FA, FB = P["Rock"], P["RockB"], P["Moss"], P["Accent"], P["Foliage_A"], P["Foliage_B"]
    nx, ny = N(q, 64, 30), N(q, 44, 22)
    x0, x1, y0, y1 = -W / 2 - 7, W / 2 + 7, -D * 0.62, D * 0.55
    sd = seed * 3.7

    def cut(x, y):
        c = 0.0
        for cx, cw in chans:
            c = max(c, smoothstep(cw * 1.5, cw * 0.55, abs(x - cx + 1.2 * math.sin(y * 0.2))))
        return c

    def zf(x, y):
        lipy = 1.2 * nz3(V(x * 0.08, sd, 0))
        u = (lipy - y) / (D * 0.5)
        if steps == 1:
            f = smoothstep(0.0, 0.34, u) * 0.92 + smoothstep(0.34, 0.9, u) * 0.08
        else:
            f = smoothstep(0.0, 0.2, u) * 0.5 + smoothstep(0.34, 0.54, u) * 0.42 + smoothstep(0.6, 1.0, u) * 0.08
        z = H * (1 - f)
        z -= cut(x, y) * (2.4 if u < 0 else 1.0) * (z > 1.0)
        z *= 1 - smoothstep(W / 2 - 1.0, W / 2 + 7, abs(x))
        z *= 1 - smoothstep(D * 0.18, D * 0.55, y)
        z += RK.fbm3(V(x, y, 0) / 6.0, sd, 3) * 0.9 * min(1.0, z / 4)
        return max(0.0, z)

    bm = bmesh.new()
    grid = []
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            x, y = lerp(x0, x1, i / nx), lerp(y0, y1, j / ny)
            row.append(bm.verts.new((x, y, zf(x, y))))
        grid.append(row)
    for j in range(ny):
        for i in range(nx):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    RK.triangulate(bm)
    RK.ledges(bm, H / 7.0, H * 0.08)
    RK.facets(bm, rng, N(q, 26, 10), fs=H * 0.45, depth=H * 0.05, local=True)
    RK.fissures(bm, rng, N(q, 8, 3), H * 0.9, H * 0.025, H * 0.05, vertical=True)
    RK.ground(bm)
    bm.normal_update()
    for f in bm.faces:
        c = f.calc_center_median()
        key = RB if int((c.z + 2 * nz3(c, sd, 0.1)) / 3.4) % 3 == 0 else RO
        key.poly([v.co.copy() for v in f.verts])
        if f.normal.z > 0.52 + 0.3 * nz3(c, sd + 2, 0.12) and c.z > 0.3 and cut(c.x, c.y) < 0.2:
            MO.poly([v.co + f.normal * 0.2 for v in f.verts])
    bm.free()
    for cx, cw in chans:  # nappe d'eau
        pts = []
        nseg = N(q, 34, 18)
        for i in range(nseg + 1):
            y = lerp(D * 0.5, y0 + D * 0.03, i / nseg)
            xx = cx - 1.2 * math.sin(y * 0.2)
            z = zf(xx, y)
            z_prev = zf(xx, y + 0.8)
            slopeface = abs(z_prev - z) > 1.2
            pts.append(V(xx + 0.4 * nz3(V(y, 0, sd), 1, 0.2), y - (0.9 if slopeface else 0.0), z + 0.55))
        for i in range(nseg):
            a, b = pts[i], pts[i + 1]
            w_a = cw * (0.9 + 0.1 * math.sin(i * 0.7))
            w_b = cw * (0.9 + 0.1 * math.sin((i + 1) * 0.7))
            poly(AC, [a - V(w_a, 0, 0), a + V(w_a, 0, 0), b + V(w_b, 0, 0), b - V(w_b, 0, 0)], up=V(0, -1, 1), two=True)
        base = pts[-1]
        for k in range(N(q, 3, 2)):  # ecume au pied
            r = cw * (1.2 + 0.5 * k)
            ring = [V(base.x + math.cos(a) * r * (1 + 0.2 * nz3(V(a, k, 0), 2)), base.y - 1.5 + math.sin(a) * r * 0.8 * (1 + 0.2 * nz3(V(a, k, 3), 2)), 0.45 + 0.05 * k) for a in (i / 14 * TAU for i in range(14))]
            poly(AC, ring, up=Z, two=True)
    for k in range(N(q, 7, 3)):
        a = rng.uniform(0, TAU)
        fx, fy = rng.uniform(-W / 2 + 2, W / 2 - 2), rng.uniform(y0 + 3, D * 0.3)
        if cut(fx, fy) < 0.2:
            fern_clump(FB, FA, rng, V(fx, fy, zf(fx, fy) + 0.2), N(q, 5, 3), rng.uniform(3, 5), segs=5)
    for _ in range(N(q, 12, 5)):
        a = rng.uniform(-1, 1)
        s = rng.uniform(1.5, 4.5)
        bm2 = RK.rock_chunk(rng, s)
        px, py = a * (W / 2 + 4), y0 + rng.uniform(0, 8)
        add_bm(RB if rng.random() < 0.3 else RO, bm2, V(px, py, 0), rng.uniform(0, TAU))
    for _ in range(N(q, 4, 2)):
        px, py = rng.uniform(-W / 2, W / 2), rng.uniform(0, D * 0.3)
        vine(FA, FB, FA, rng, V(px, py, zf(px, py) + 0.5), rng.uniform(3, 6), 0.14, 0.4, 0.7, 1.4, 4, None, q)


def m_bassin(P, rng, q, R=22.0, seed=4):
    RO, RB, MO, AC, FA, FB = P["Rock"], P["RockB"], P["Moss"], P["Accent"], P["Foliage_A"], P["Foliage_B"]
    nr, ns = N(q, 12, 7), N(q, 56, 28)
    sd = seed * 2.3

    def zr(r, th):
        rim = 3.4 * math.exp(-(((r - R * 0.96) / (R * 0.17)) ** 2)) * (1 + 0.45 * nz3(V(math.cos(th) * 2, math.sin(th) * 2, sd)))
        out = 0.0
        floor = 0.3 + 0.25 * RK.fbm3(V(r * math.cos(th), r * math.sin(th), 0) / 5, sd, 2)
        inner = floor * (1 - smoothstep(R * 0.7, R * 0.9, r))
        notch = 1 - 0.8 * math.exp(-(((th - math.pi / 2) / 0.22) ** 2)) * smoothstep(R * 0.8, R * 0.9, r)
        return max(0.0, (inner + rim * notch + out) * (1 - smoothstep(R * 1.15, R * 1.5, r)))

    bm = bmesh.new()
    ring_ = [[bm.verts.new((0, 0, zr(0, 0)))]]
    rmax = R * 1.5
    for i in range(1, nr + 1):
        r = rmax * (i / nr) ** 0.9
        ring_.append([bm.verts.new((r * math.cos(k / ns * TAU), r * math.sin(k / ns * TAU), zr(r, k / ns * TAU))) for k in range(ns)])
    for k in range(ns):
        bm.faces.new((ring_[0][0], ring_[1][k], ring_[1][(k + 1) % ns]))
    for i in range(1, nr):
        for k in range(ns):
            j = (k + 1) % ns
            bm.faces.new((ring_[i][k], ring_[i + 1][k], ring_[i + 1][j], ring_[i][j]))
    RK.triangulate(bm)
    RK.facets(bm, rng, N(q, 14, 5), fs=4.0, depth=0.5, local=True)
    RK.ground(bm)
    bm.normal_update()
    for f in bm.faces:
        if f.normal.z < 0:
            f.normal_flip()
    bm.normal_update()
    for f in bm.faces:
        c = f.calc_center_median()
        key = RB if nz3(c, sd, 0.3) > 0.25 else RO
        key.poly([v.co.copy() for v in f.verts])
        if f.normal.z > 0.5 + 0.3 * nz3(c, sd + 3, 0.15) and c.z > 0.9:
            MO.poly([v.co + f.normal * 0.18 for v in f.verts])
    bm.free()
    wr = R * 0.9
    for rr_, zz in ((wr, 1.8), (wr * 0.7, 1.84), (wr * 0.4, 1.86)):
        ring = [V(math.cos(a) * rr_ * (1 + 0.04 * nz3(V(a, rr_, sd), 1, 0.9)), math.sin(a) * rr_ * (1 + 0.04 * nz3(V(a, rr_, sd), 2, 0.9)), zz) for a in (i / 40 * TAU for i in range(40))]
        poly(AC, ring, up=Z, two=True)
    for _ in range(N(q, 18, 8)):
        a = rng.uniform(0, TAU)
        s = rng.uniform(2.5, 6.5)
        bm2 = RK.rock_chunk(rng, s)
        add_bm(RB if rng.random() < 0.3 else RO, bm2, V(math.cos(a), math.sin(a), 0) * R * rng.uniform(0.95, 1.25), rng.uniform(0, TAU))
    for k in range(N(q, 9, 4)):
        a = rng.uniform(0, TAU)
        fern_clump(FB, FA, rng, V(math.cos(a), math.sin(a), 0) * R * rng.uniform(1.0, 1.3) + V(0, 0, 0.5), N(q, 6, 3), rng.uniform(3.5, 6), segs=5)
    for k in range(N(q, 5, 3)):  # nenuphars simples
        a = rng.uniform(0, TAU)
        c = V(math.cos(a), math.sin(a), 1.95) * R * rng.uniform(0.1, 0.6)
        ring = [c + V(math.cos(t) * 1.8, math.sin(t) * 1.8, 0) for t in (i / 10 * TAU for i in range(10))]
        poly(FB, ring, up=Z, two=True, part2=FA)
    for cc in (V(0, R * 0.8, 1.9),):  # ecume d'arrivee
        for k in range(3):
            ring = [cc + V(math.cos(a) * (3 + k * 1.5), math.sin(a) * (2.6 + k * 1.2), 0.04 * k) for a in (i / 12 * TAU for i in range(12))]
            poly(AC, ring, up=Z, two=True)


model("cascade_levre_a", "cascades", CAS, "Levre rocheuse de cascade, 50 studs de large, 18 de haut, un chenal d'eau (ruban Accent a teinter, Transparency en jeu), ecume au pied.",
      PAL_CASCADE, m_cascade, W=36, D=24, H=18, steps=1, chans=((0.0, 4.5),), seed=2)
model("cascade_levre_b", "cascades", CAS, "Levre rocheuse en deux gradins, 70 studs de large, 28 de haut, deux chenaux d'eau, ecume au pied.",
      PAL_CASCADE, m_cascade, W=56, D=32, H=28, steps=2, chans=((-11.0, 4.0), (12.0, 5.5)), seed=5)
model("bassin_cascade", "cascades", CAS, "Bassin de reception de 44 studs de diametre : margelle rocheuse, eau (disques Accent), rochers, fougeres, arrivee d'eau cote +Y.",
      PAL_CASCADE, m_bassin, R=22)

# ----------------------------------------------------------------------------------------------
# 8. Fougeres arborescentes (foret de nuages)
# ----------------------------------------------------------------------------------------------

PAL_FOUGERE = {"Trunk": (104, 78, 52), "Moss": (84, 140, 62), "Foliage_A": (30, 92, 56), "Foliage_B": (96, 170, 70), "Accent": (240, 128, 56)}
NUA = ["foret_nuages", "jungle"]


def crozier(part, c, d, r, turns=1.3):
    pts = []
    side = d.cross(Z).normalized() if abs(d.z) < 0.95 else V(1, 0, 0)
    for i in range(9):
        t = i / 8
        a = t * turns * TAU
        rr = r * (1 - 0.75 * t)
        pts.append(c + d * (r * 2.4 * t * (1 - 0.3 * t)) + side * math.sin(a) * rr + Z * (1 - math.cos(a)) * rr * 0.9)
    tube2(part, pts, taper(8, 0.22, 0.08), 4, tip=True)


def fern_tree(P, rng, q, base, H, R, nfr, flen, seed, lean=0.12):
    T, FA, FB, AC, MO = P["Trunk"], P["Foliage_A"], P["Foliage_B"], P["Accent"], P["Moss"]
    n = max(6, int(H / 1.3))
    a = rng.uniform(0, TAU)
    pts = [base + V(math.cos(a) * lean * H * (i / n) ** 1.6, math.sin(a) * lean * H * (i / n) ** 1.6, H * i / n) for i in range(n + 1)]
    rad = [R * (1 + 0.5 * math.exp(-4 * i / n)) * (1 + 0.1 * math.sin(i * 2.1)) * (1 + 0.25 * (i / n)) for i in range(n + 1)]
    tube2(T, pts, rad, N(q, 8, 6), bump=0.18, seed=seed, f=0.4, tip=False, cap1=True)
    top = pts[-1]
    for i in range(N(q, 10, 4)):  # cicatrices foliaires
        t = rng.uniform(0.1, 0.95)
        k = int(t * n)
        aa = rng.uniform(0, TAU)
        dd = V(math.cos(aa), math.sin(aa), 0)
        bracket(AC, rng, pts[k] + dd * rad[k], dd, R * 0.55)
    for k in range(nfr):
        az = k * 2.4 + rng.uniform(-0.2, 0.2)
        tk = k / nfr
        el = math.radians(lerp(72, 6, tk ** 0.8))
        d = V(math.cos(az) * math.cos(el), math.sin(az) * math.cos(el), math.sin(el))
        frond(FB, FA, top - V(0, 0, 0.3), d, flen * lerp(0.75, 1.05, tk), flen * 0.19, lerp(0.15, 0.95, tk), N(q, 9, 6), rach=T)
    for k in range(3):
        crozier(AC, top + V(0, 0, 0.3), V(math.cos(k * 2.1) * 0.35, math.sin(k * 2.1) * 0.35, 1.0).normalized(), R * 0.8)
    for k in range(N(q, 6, 3)):  # frondes mortes pendantes
        az = rng.uniform(0, TAU)
        tube2(T, [top - V(0, 0, 0.5 + k * 0.7), top + V(math.cos(az) * 2.0, math.sin(az) * 2.0, -2.0 - k * 0.7 - 1)], [0.2, 0.1], 3, tip=False)
    return pts, rad


def m_fougere(P, rng, q, H=18.0, R=1.1, nfr=16, flen=14.0, extra=(), mossy=False, seed=0):
    pts, rad = fern_tree(P, rng, q, V(), H, R, nfr, flen, seed)
    for k, (dx, dy, h2) in enumerate(extra):
        fern_tree(P, rng, q, V(dx, dy, 0), h2, R * 0.75, max(8, int(nfr * 0.7)), flen * 0.8, seed + 1 + k, 0.08)
    FA, FB, AC = P["Foliage_A"], P["Foliage_B"], P["Accent"]
    skin(P, "Trunk", "Moss", nz=-0.2 if mossy else 0.1, off=0.18, nzv=0.35, f=0.3, seed=seed)
    for k in range(N(q, 4, 2)):
        fern_clump(FB, FA, rng, V(rng.uniform(-3, 3), rng.uniform(-3, 3), 0.2), N(q, 5, 3), 4.5, segs=5)
    if mossy:
        for k in range(N(q, 6, 3)):
            i = rng.randint(2, len(pts) - 2)
            leaf_ring(AC, AC, rng, pts[i] + V(0, 0, 0.1), N(q, 5, 3), 1.8, 0.5)
        for k in range(N(q, 8, 3)):
            i = rng.randint(len(pts) // 2, len(pts) - 1)
            vine(FA, FB, FA, rng, pts[i] + V(rng.uniform(-1, 1), rng.uniform(-1, 1), 0), rng.uniform(4, 9), 0.1, 0.4, 0.4, 1.0, 3, None, q)


model("fougere_arbre_a", "fougeres", NUA, "Fougere arborescente de 18 studs : fut a cicatrices, couronne de 16 frondes arquees, crosses.",
      PAL_FOUGERE, m_fougere, H=18, R=1.1, nfr=16, flen=14)
model("fougere_arbre_b", "fougeres", NUA, "Fougere arborescente de 28 studs, couronne de 22 frondes, tronc moussu et epiphytes.",
      PAL_FOUGERE, m_fougere, H=28, R=1.6, nfr=22, flen=18, mossy=True, seed=2)
model("fougere_arbre_c", "fougeres", NUA, "Trois fougeres geantes accolees (45, 34 et 27 studs), troncs moussus, rideaux de mousse pendants.",
      PAL_FOUGERE, m_fougere, H=45, R=2.5, nfr=24, flen=24, extra=((7, 3, 34), (-6, 5, 27)), mossy=True, seed=5)

# ----------------------------------------------------------------------------------------------
# 9. Nenuphars, grandes feuilles, fleurs geantes
# ----------------------------------------------------------------------------------------------

PAL_NENU = {"Foliage_A": (30, 92, 56), "Foliage_B": (80, 160, 72), "Accent": (246, 150, 190), "Glow": (255, 224, 90)}
HUM = ["jungle", "mangrove", "marais_tempere", "archipel_tropical", "foret_nuages"]


def pad(P, rng, c, R, notch=0.14, nr=5, ns=26, seed=0.0):
    FA, FB = P["Foliage_A"], P["Foliage_B"]

    def zz(r, th):
        t = r / R
        return 0.12 + 0.55 * smoothstep(0.8, 1.0, t) - 0.12 * (1 - t) + 0.07 * math.cos(th * 14) * t + 0.08 * nz3(V(r * math.cos(th), r * math.sin(th), 0), seed, 0.4)

    th0 = rng.uniform(0, TAU)
    for i in range(nr):
        for k in range(ns):
            ths = [th0 + notch + (k / ns) * (TAU - 2 * notch), th0 + notch + ((k + 1) / ns) * (TAU - 2 * notch)]
            r0, r1 = R * i / nr, R * (i + 1) / nr
            pts = [V(r * math.cos(t), r * math.sin(t), zz(r, t)) + c for r, t in ((r0, ths[0]), (r1, ths[0]), (r1, ths[1]), (r0, ths[1]))]
            if i == 0:
                pts = [pts[0], pts[1], pts[2]]
            poly(FB, pts, up=Z, two=True, part2=FA)
    for k in range(ns):
        ta = th0 + notch + (k / ns) * (TAU - 2 * notch)
        tb = th0 + notch + ((k + 1) / ns) * (TAU - 2 * notch)
        a = c + V(R * math.cos(ta), R * math.sin(ta), zz(R, ta))
        b = c + V(R * math.cos(tb), R * math.sin(tb), zz(R, tb))
        poly(FB, [a, b, b + V(0, 0, -0.5), a + V(0, 0, -0.5)], away=c, two=True, part2=FA)


def lotus(P, rng, c, r, layers=3):
    AC, GL = P["Accent"], P["Glow"]
    for lay in range(layers):
        npet = 8 - lay
        el = math.radians(20 + lay * 22)
        for k in range(npet):
            a = k / npet * TAU + lay * 0.4
            d = V(math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el))
            leaf(AC, c + V(0, 0, 0.1 * lay), d, r * (1 - 0.12 * lay), r * 0.38, -0.25, 3, 0.3, two=True)
    for k in range(10):
        a = k / 10 * TAU
        tube2(GL, [c + V(0, 0, 0.1), c + V(math.cos(a) * r * 0.25, math.sin(a) * r * 0.25, r * 0.55)], [0.08, 0.14], 3, tip=True)


def m_nenuphar(P, rng, q, group=False, seed=1):
    AC = P["Accent"]
    if not group:
        pad(P, rng, V(0, 0, 0.3), 9.0, ns=N(q, 28, 14), nr=N(q, 5, 3), seed=seed)
        lotus(P, rng, V(1.2, 0.8, 0.55), 3.6)
        return
    for k, (x, y, R) in enumerate(((0, 0, 7.5), (11, 3, 5.5), (-9, 4, 6.0), (4, -10, 6.5), (-5, -8, 4.0))):
        pad(P, rng, V(x, y, 0.3), R, ns=N(q, 22, 12), nr=N(q, 4, 3), seed=seed + k)
    lotus(P, rng, V(1, 0.5, 0.55), 2.8, 2)
    lotus(P, rng, V(11.5, 3.2, 0.5), 2.0, 2)
    for k, (x, y) in enumerate(((16, -3), (-14, -2), (8, -15), (-2, 9))):
        st = P["Foliage_A"]
        tube2(st, [V(x, y, 0.1), V(x, y, 2.5 + k)], [0.2, 0.15], 4, tip=False)
        for j in range(5):
            a = j / 5 * TAU
            leaf(AC, V(x, y, 2.4 + k), V(math.cos(a) * 0.5, math.sin(a) * 0.5, 1.0), 1.8, 0.6, -0.2, 2, 0.2, two=True)


def blade(P, rng, base, d_az, Rl, tilt, droop, seed):
    """Grande feuille en coeur (colocase) : limbe polaire plie sur la nervure, veines en relief."""
    FA, FB = P["Foliage_A"], P["Foliage_B"]
    rot = Matrix.Rotation(d_az, 3, "Z") @ Matrix.Rotation(-tilt, 3, "Y")
    nrr, nss = 5, 26

    def pt(r, th):
        t = r / Rl
        lx, ly = r * math.cos(th), r * math.sin(th)
        lz = -droop * t * t * 1.4 + 0.2 * abs(ly) / Rl * Rl * 0.0 + 0.12 * Rl * abs(math.sin(th)) * t * 0.3 + 0.18 * math.cos(9 * th) * t + 0.06 * Rl * nz3(V(lx, ly, 0), seed, 0.15)
        return base + rot @ V(lx, ly, lz)

    def rr(th):
        return Rl * (0.75 * max(0.0, math.cos(th / 2)) ** 0.9 + 0.35 * math.exp(-(((abs(th) - 2.5) / 0.45) ** 2)))

    for k in range(nss):
        ta = -math.pi + 0.08 + (k / nss) * (TAU - 0.16)
        tb = -math.pi + 0.08 + ((k + 1) / nss) * (TAU - 0.16)
        for i in range(nrr):
            f0, f1 = i / nrr, (i + 1) / nrr
            quad = [pt(rr(ta) * f0, ta), pt(rr(ta) * f1, ta), pt(rr(tb) * f1, tb), pt(rr(tb) * f0, tb)]
            if i == 0:
                quad = quad[1:]
            poly(FB, quad, up=Z, two=True, part2=FA)


def m_grande_feuille(P, rng, q, seed=3):
    FA = P["Foliage_A"]
    for k, (x, y, h_, R, az) in enumerate(((0, 0, 14, 8.0, -1.2), (6, 4, 10, 6.5, 0.6), (-6, 3, 12, 7.0, 2.3), (3, -6, 8, 5.5, -2.4), (-3, -5, 6, 4.5, 3.9))):
        lean = V(math.cos(az) * 1.5, math.sin(az) * 1.5, 0)
        stalk = bez([V(x, y, -0.3), V(x, y, h_ * 0.5) + lean * 0.3, V(x, y, h_) + lean], 6)
        tube2(FA, stalk, taper(6, 0.5, 0.28), N(q, 6, 4), bump=0.06, seed=k, tip=False, cap1=True)
        blade(P, rng, stalk[-1], az, R, math.radians(24), 0.45 * R, seed + k)
    for k in range(3):
        a = k * 2.1
        crozier(FA, V(math.cos(a) * 2, math.sin(a) * 2, 0), V(0.2, 0.1, 1).normalized(), 1.0)


def petal_cluster(P, rng, c, n, L, W, el0, el1, droop, key, two=True):
    for k in range(n):
        a = k / n * TAU
        el = math.radians(lerp(el0, el1, 0.5))
        d = V(math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el))
        leaf(P[key], c, d, L, W, droop, 4, 0.35, two=two)


def m_fleur_a(P, rng, q, seed=2):
    AC, TR, FB, FA = P["Accent"], P["Trunk"], P["Foliage_B"], P["Foliage_A"]
    petal_cluster(P, rng, V(0, 0, 0.5), 5, 8.5, 4.2, 25, 25, 0.12, "Accent")
    rows = [(2.2, 0.3), (3.0, 1.8), (2.5, 2.8), (1.7, 2.4), (1.0, 1.7)]
    prev = None
    for a, b in zip(rows, rows[1:]):
        for k in range(14):
            t0, t1 = k / 14 * TAU, (k + 1) / 14 * TAU
            poly(TR, [V(math.cos(t0) * a[0], math.sin(t0) * a[0], a[1]), V(math.cos(t1) * a[0], math.sin(t1) * a[0], a[1]), V(math.cos(t1) * b[0], math.sin(t1) * b[0], b[1]), V(math.cos(t0) * b[0], math.sin(t0) * b[0], b[1])], away=V(0, 0, 1.6))
    for k in range(14):
        t0, t1 = k / 14 * TAU, (k + 1) / 14 * TAU
        poly(TR, [V(math.cos(t0), math.sin(t0), 1.7), V(math.cos(t1), math.sin(t1), 1.7), V(0, 0, 0.9)], up=Z)
    for k in range(11):
        a = k / 11 * TAU
        tube2(TR, [V(math.cos(a) * 1.3, math.sin(a) * 1.3, 1.8), V(math.cos(a) * 1.1, math.sin(a) * 1.1, 3.6)], [0.18, 0.05], 4, tip=True)
    for k in range(N(q, 26, 10)):  # verrues claires
        a, r = rng.uniform(0, TAU), rng.uniform(2.8, 8.0)
        c = V(math.cos(a) * r, math.sin(a) * r, 0.5 + 0.25 * (r / 8) + 0.9 * math.sin(math.pi * r / 8.5) * 0 + 0.55)
        poly(FB, [c + V(math.cos(t) * 0.45, math.sin(t) * 0.45, 0) for t in (i / 6 * TAU for i in range(6))], up=Z)
    for k in range(5):
        a = k / 5 * TAU + 0.6
        d = V(math.cos(a), math.sin(a), 0)
        leaf(FA, V(0, 0, 0.1) + d * 10, d, 6, 2.0, 0.3, 3, 0.3, two=True, part2=FA)
    for k, (x, y) in enumerate(((13, 6), (-12, -7))):
        for j in range(5):
            a = j / 5 * TAU
            leaf(AC, V(x, y, 0.2), V(math.cos(a) * 0.6, math.sin(a) * 0.6, 1.0), 2.4, 0.9, -0.1, 2, 0.3, two=True)
        poly(TR, [V(x + math.cos(t) * 0.7, y + math.sin(t) * 0.7, 0.3) for t in (i / 6 * TAU for i in range(6))], up=Z)


def m_fleur_b(P, rng, q, H=20.0, seed=3):
    FA, FB, AC, GL = P["Foliage_A"], P["Foliage_B"], P["Accent"], P["Glow"]
    st = bez([V(0, 0, -0.3), V(0.6, 0.2, H * 0.5), V(-0.8, 0.5, H)], 8)
    tube2(FA, st, taper(8, 0.55, 0.35), 6, bump=0.05, seed=seed, tip=False, cap1=True)
    for k in range(7):
        a = k * 0.9
        z = 1.5 + k * 1.2
        sp = bez([V(0, 0, z), V(math.cos(a) * 2, math.sin(a) * 2, z + 1.5), V(math.cos(a) * 5, math.sin(a) * 5, z + 0.8)], 4)
        leaf(FB, sp[0], V(math.cos(a), math.sin(a), 0.5), 8.0 - 0.5 * k, 2.0, 0.55, 4, 0.2, two=True, part2=FA)
    top = st[-1]
    petal_cluster(P, rng, top, 6, 7.0, 2.8, 52, 52, -0.15, "Accent")
    for k in range(6):
        a = k / 6 * TAU + 0.5
        d = V(math.cos(a), math.sin(a), 0.5).normalized()
        leaf(AC, top, d, 5.2, 2.0, -0.3, 3, 0.3, two=True)
    for k in range(9):
        a = k / 9 * TAU
        tip = top + V(math.cos(a) * 1.2, math.sin(a) * 1.2, 5.5 + 0.6 * (k % 2))
        tube2(GL, [top + V(0, 0, 0.3), top + V(math.cos(a) * 0.5, math.sin(a) * 0.5, 3.0), tip], [0.06, 0.06, 0.09], 3, tip=True)
        box(GL, tip, (0.5, 0.5, 0.5), top=0.5)
    for k in range(2):  # boutons
        a = k * 3.1 + 1.0
        bud = V(math.cos(a) * 5, math.sin(a) * 5, 0)
        tube2(FA, [bud, bud + V(0, 0, 6), bud + V(math.cos(a), math.sin(a), 8)], [0.2, 0.15, 0.2], 4, tip=False)
        for j in range(4):
            leaf(AC, bud + V(math.cos(a), math.sin(a), 8), V(math.cos(j * 1.6) * 0.3, math.sin(j * 1.6) * 0.3, 1), 2.8, 0.9, 0.0, 2, 0.3, two=True)


PAL_FLEUR_A = {"Accent": (190, 40, 50), "Trunk": (70, 38, 34), "Foliage_B": (236, 214, 176), "Foliage_A": (34, 90, 48)}
PAL_FLEUR_B = {"Foliage_A": (34, 94, 50), "Foliage_B": (84, 164, 62), "Accent": (250, 120, 160), "Glow": (255, 224, 90)}
model("nenuphar_geant", "nenuphars", HUM, "Feuille de nenuphar de 18 studs de diametre, bord releve, fente, veines, fleur de lotus (Accent) et coeur Glow.",
      PAL_NENU, m_nenuphar)
model("groupe_nenuphars", "nenuphars", HUM, "Groupe de cinq nenuphars (8 a 15 studs), deux fleurs, quatre boutons sur tige.", PAL_NENU, m_nenuphar, group=True, seed=4)
model("grande_feuille", "fleurs", HUM, "Touffe de cinq feuilles geantes en coeur (jusqu'a 14 studs de haut, limbes de 16 studs), crosses.",
      {"Foliage_A": (30, 92, 56), "Foliage_B": (70, 154, 64)}, m_grande_feuille)
model("fleur_geante_a", "fleurs", HUM, "Fleur charnue au sol de 24 studs (type rafflesie) : cinq petales, coupe sombre a cornes, verrues claires, deux boutons.",
      PAL_FLEUR_A, m_fleur_a)
model("fleur_geante_b", "fleurs", HUM, "Fleur en trompette de 28 studs de haut sur tige, feuilles, etamines Glow, deux boutons.", PAL_FLEUR_B, m_fleur_b)

# ----------------------------------------------------------------------------------------------
# 10. Mangrove : ponton, epave, palétuviers a echasses
# ----------------------------------------------------------------------------------------------

PAL_PONTON = {"Wood": (140, 104, 66), "Trunk": (82, 60, 42), "Moss": (66, 120, 56), "Accent": (196, 170, 120), "Foliage_A": (34, 92, 54), "Glow": (255, 200, 110)}
MAN = ["mangrove", "archipel_tropical", "marais_tempere"]


def m_ponton(P, rng, q, L=36.0, W=6.0, z0=3.0, seed=2):
    WD, T, MO, AC, FA, GL = P["Wood"], P["Trunk"], P["Moss"], P["Accent"], P["Foliage_A"], P["Glow"]
    npl = int(L / 1.1)
    for i in range(npl):
        if 6 < i < npl - 4 and rng.random() < 0.07:
            continue
        x = -L / 2 + (i + 0.5) * L / npl
        box(WD, V(x, rng.uniform(-0.1, 0.1), z0 + rng.uniform(-0.03, 0.05)), (1.0, W * rng.uniform(0.95, 1.0), 0.3), rng.uniform(-0.02, 0.02), None, 1.0, rng, 0.03)
        if i % 3 == 0:
            for sy in (-1, 1):
                box(AC, V(x, sy * (W / 2 - 0.4), z0 + 0.17), (0.2, 0.2, 0.06))
    for sy in (-1, 1):
        box(T, V(0, sy * (W / 2 - 0.9), z0 - 0.45), (L + 1, 0.6, 0.55), rng=rng, jit=0.02)
    for px in [-L / 2 + 1.5 + i * 4.5 for i in range(int(L / 4.5))]:
        for sy in (-1, 1):
            lean = rng.uniform(-0.08, 0.08)
            tube2(T, [V(px, sy * (W / 2 - 0.5), -1.4), V(px + lean * 5, sy * (W / 2 - 0.5), z0 + 1.2)], [0.8, 0.65], 7, bump=0.1, seed=px, tip=False, cap1=True)
            tube2(MO, [V(px, sy * (W / 2 - 0.5), 0.2), V(px, sy * (W / 2 - 0.5), 1.4)], [0.95, 0.9], 7, bump=0.2, seed=px + 1, tip=False)
            for k in range(3):
                a = rng.uniform(0, TAU)
                vine(FA, FA, FA, rng, V(px + math.cos(a) * 0.7, sy * (W / 2 - 0.5) + math.sin(a) * 0.7, 1.6), rng.uniform(1.5, 3), 0.08, 0.2, 0.0, 0.5, 3, None, q)
        if rng.random() < 0.6:
            for k in range(3):
                tube2(T, [V(px, -W / 2 + 0.4, z0 - 0.5), V(px + 1.0 * k - 1, -W / 2 - 2.5, -1.0)], [0.25, 0.2], 4, tip=False)
    ps = [-L / 2 + 0.5 + i * (L - 1) / 6 for i in range(7)]
    for x in ps:
        tube2(T, [V(x, W / 2 - 0.1, z0), V(x, W / 2 - 0.1, z0 + 2.4)], [0.28, 0.24], 5, tip=False, cap1=True)
    for a, b in zip(ps, ps[1:]):
        pts = bez([V(a, W / 2 - 0.1, z0 + 2.2), V((a + b) / 2, W / 2 - 0.1, z0 + 1.2), V(b, W / 2 - 0.1, z0 + 2.2)], 4)
        tube2(AC, pts, [0.1] * 5, 4, tip=False)
    for k in range(2):  # tonneaux
        c = V(-L / 2 + 3 + k * 1.6, -W / 2 + 1.3, z0 + 0.15)
        tube2(WD, [c, c + V(0, 0, 0.8), c + V(0, 0, 1.6)], [0.85, 1.05, 0.85], 8, tip=False, cap0=True, cap1=True)
        for zz in (0.3, 1.3):
            tube2(AC, [c + V(0, 0, zz - 0.07), c + V(0, 0, zz + 0.07)], [1.0, 1.0], 8, tip=False, cap0=True, cap1=True)
    box(WD, V(-L / 2 + 3.4, 0.8, z0 + 0.95), (1.8, 1.8, 1.6), 0.3, None, 1.0, rng, 0.02)
    box(WD, V(-L / 2 + 3.5, 0.9, z0 + 2.45), (1.4, 1.4, 1.4), 0.7, None, 1.0, rng, 0.02)
    c = V(L / 2 - 4, 1.2, z0 + 0.2)
    sp = [c + V(math.cos(t * 5) * (1.2 - 0.3 * t), math.sin(t * 5) * (1.2 - 0.3 * t), 0.18 * t * 3) for t in (i / 24 for i in range(25))]
    tube2(AC, sp, [0.17] * 25, 4, tip=False)
    for sx in (L / 2 - 0.4,):
        tube2(T, [V(sx, 0, z0), V(sx, 0, z0 + 0.9)], [0.5, 0.45], 6, tip=False, cap1=True)
    lp = V(L / 2 - 6, -W / 2 + 0.5, z0)
    tube2(T, [lp, lp + V(0, 0, 7)], [0.35, 0.25], 5, tip=False, cap1=True)
    tube2(T, [lp + V(0, 0, 6.6), lp + V(0, 1.4, 7.0)], [0.15, 0.12], 4, tip=False)
    box(GL, lp + V(0, 1.5, 6.5), (0.7, 0.7, 0.9), top=0.6)
    skin(P, "Wood", "Moss", nz=0.7, off=0.08, nzv=0.2, f=0.3, seed=seed)
    for k in range(N(q, 16, 6)):
        x = rng.uniform(-L / 2, L / 2)
        sy = rng.choice((-1, 1))
        vine(FA, FA, FA, rng, V(x, sy * W / 2, z0 - 0.2), rng.uniform(1.5, 3.5), 0.07, 0.3, 0.2, 0.7, 3, None, q)


def hexa(part, v):
    c = sum(v, V()) / len(v)
    for idx in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        poly(part, [v[i] for i in idx], away=c)


def m_epave(P, rng, q, L=28.0, B=4.6, D=5.0, z0=0.4, seed=4):
    WD, T, MO, AC, FA, RO = P["Wood"], P["Trunk"], P["Moss"], P["Accent"], P["Foliage_A"], P["Rock"]
    bm = RK.boulder_bm(rng, (L * 0.62, B * 2.4, 2.6), sub=2, lump=0.15, cut=0.55, facet=8)
    add_bm(RO, bm, V(0, 0, 0))
    ns = N(q, 12, 8)

    def sec(i, u):
        x = -L / 2 + L * i / ns
        t = abs(2 * i / ns - 1)
        b = B * (1 - t ** 2.4) * 0.92 + 0.3
        d = D * (0.55 + 0.45 * t ** 1.6) + 0.1
        return x, b, d, z0 + lerp(0.0, 1.0, t ** 2.0) * 1.5

    def pt(i, u, s):
        x, b, d, zb = sec(i, u)
        return V(x, s * b * math.sin(u * math.pi / 2) ** 0.85, zb + d * (1 - math.cos(u * math.pi / 2)) * (1 if True else 1))

    stakes = N(q, 8, 6)
    for i in range(ns + 1):
        for s in (-1, 1):
            pts = [pt(i, k / 8, s) for k in range(9)]
            if (i * 3 + s) % 7 == 0 and s > 0:
                pts = pts[:5]
            tube2(WD, pts, [0.26] * len(pts), 4, tip=False)
    for j in range(stakes):
        for i in range(ns):
            for s in (-1, 1):
                u0, u1 = j / stakes, (j + 1) / stakes
                miss = 0.0 if j < 2 else (0.2 + 0.5 * (j / stakes))
                if s > 0:
                    miss += 0.15
                if rng.random() < miss * (0.6 + 0.6 * abs(math.sin(i * 1.3))):
                    continue
                a, b = pt(i, u0, s), pt(i + 1, u0, s)
                c, d = pt(i + 1, u1, s), pt(i, u1, s)
                cen = V((a.x + c.x) / 2, 0, (a.z + c.z) / 2 + 1.5)
                n = (b - a).cross(d - a)
                if n.dot(V((a.x + c.x) / 2, (a.y + c.y) / 2, (a.z + c.z) / 2) - cen) < 0:
                    n = -n
                n = n.normalized() * 0.28
                v = [a, b, c, d, a - n, b - n, c - n, d - n]
                hexa(WD, v)
    keel = [V(-L / 2 - 1.0 + 0.0, 0, z0 + 4.4), V(-L / 2 + 3, 0, z0 + 0.6), V(0, 0, z0 - 0.1), V(L / 2 - 3, 0, z0 + 0.6), V(L / 2 + 0.5, 0, z0 + 4.9)]
    tube2(T, bez(keel, 12), [0.45] * 13, 5, tip=False)
    for i in range(0, ns + 1, 2):
        x, b, d, zb = sec(i, 1)
        if i > ns // 2 + 1:
            continue
        box(WD, V(x, 0, zb + d * 0.78), (0.5, 2 * b * 0.9, 0.3), rng=rng, jit=0.02)
    mast = [V(2.0, 0, z0 + 1.5), V(1.0, 0.6, z0 + 9), V(-1.5, 1.4, z0 + 17)]
    tube2(WD, bez(mast, 6), taper(6, 0.5, 0.25), 6, bump=0.06, seed=seed, tip=True)
    tube2(WD, [V(1.4, 0.4, z0 + 12), V(-1.5, 5.6, z0 + 8.5)], [0.25, 0.18], 5, tip=True)
    for k in range(N(q, 7, 4)):
        t = k / 7
        x0 = lerp(1.3, -0.8, t)
        w = 1.0 + rng.uniform(0, 1.5)
        top = V(x0 + 0.1, 0.5 + 0.5 * t * 2, z0 + 13.0 - 0.5 * t)
        poly(AC, [top, top + V(0.2, 3.0 + t, -0.4), top + V(0.2 + rng.uniform(-0.5, 0.5), 3.0 + t, -rng.uniform(4, 8)), top + V(0, 0, -rng.uniform(5, 9))], up=V(1, 0, 0), two=True)
    for k in range(N(q, 8, 4)):
        a = rng.uniform(0, TAU)
        root_arc(T, rng, a, rng.uniform(1, 5), rng.uniform(3, 7), rng.uniform(5, 12), 0.7, sides=5, seed=seed + k, n=7)
    hanging_roots(T, rng, V(0, 0, z0 + 5), N(q, 8, 4), 7, 3.5, 0.12)
    skin(P, "Wood", "Moss", nz=0.55, off=0.1, nzv=0.25, f=0.25, seed=seed)
    skin(P, "Trunk", "Moss", nz=0.4, off=0.1, nzv=0.25, f=0.25, seed=seed + 1)
    for k in range(N(q, 10, 4)):
        x = rng.uniform(-L / 2, L / 2)
        vine(FA, FA, FA, rng, V(x, rng.choice((-1, 1)) * sec(int((x + L / 2) / L * ns), 1)[1], z0 + D * 0.9), rng.uniform(2, 4), 0.07, 0.3, 0.2, 0.8, 3, None, q)


def stilt_tree(P, rng, q, c, H, nroot, reach, R, seed):
    T, FA, FB, AC, MO, RO = P["Trunk"], P["Foliage_A"], P["Foliage_B"], P["Accent"], P["Moss"], P["Rock"]
    n = N(q, 8, 5)
    a0 = rng.uniform(0, TAU)
    pts = [c + V(math.cos(a0) * 0.9 * (i / n) ** 1.5, math.sin(a0) * 0.9 * (i / n) ** 1.5, 4.0 + (H - 4.0) * i / n) for i in range(n + 1)]
    tube2(T, pts, taper(n, R, R * 0.7), N(q, 8, 6), bump=0.12, seed=seed, f=0.3, tip=False, cap1=True)
    for k in range(nroot):
        a = k / nroot * TAU + rng.uniform(-0.25, 0.25)
        d, nn = V(math.cos(a), math.sin(a), 0), V(-math.sin(a), math.cos(a), 0)
        zs = rng.uniform(3.5, 9.5)
        dist = reach * rng.uniform(0.6, 1.15)
        sw = rng.uniform(-2.0, 2.0)
        p0 = c + d * R * 0.6 + V(0, 0, zs)
        ctrl = [p0, p0 + d * dist * 0.3 + V(0, 0, 2.2) + nn * sw * 0.4, c + d * dist * 0.72 + V(0, 0, 2.4) + nn * sw, c + d * dist + V(0, 0, -0.5) + nn * sw * 1.1]
        path = bez(ctrl, N(q, 9, 5))
        tube2(T, path, [R * 0.55 * (1 - t) ** 0.6 + 0.2 for t in (i / (len(path) - 1) for i in range(len(path)))], N(q, 6, 4), bump=0.16, seed=seed + k, f=0.35)
        if rng.random() < 0.55:
            j = len(path) // 2
            sub = bez([path[j], path[j] + d * 1.5 + nn * 1.5 + V(0, 0, 0.4), path[j] + d * 3 + nn * 3 + V(0, 0, -path[j].z + 0.0)], 4)
            tube2(T, sub, taper(4, 0.4, 0.15), 4, bump=0.1, seed=seed + 40 + k)
    for k in range(N(q, 36, 10)):
        a, r = rng.uniform(0, TAU), rng.uniform(R * 1.2, reach * 1.1)
        p = c + V(math.cos(a) * r, math.sin(a) * r, 0)
        tube2(T, [p + V(0, 0, -0.3), p + V(0, 0, rng.uniform(0.8, 2.3))], [0.2, 0.08], 4, tip=True)
    for k in range(4):
        lc = c + V(math.cos(k * 1.6 + a0) * 4.5, math.sin(k * 1.6 + a0) * 4.5, H + 2.0 + (k % 2) * 1.5)
        lobe_core(FA, rng, lc, 4.0, 4.0, 2.6)
        lobe_cards(FA, FB, rng, lc, 5.6, 5.6, 3.4, N(q, 40, 14), 0.2, 0.55)
    lc = c + V(0, 0, H + 3.0)
    lobe_core(FA, rng, lc, 4.5, 4.5, 3.0)
    lobe_cards(FA, FB, rng, lc, 6.2, 6.2, 3.8, N(q, 44, 16), 0.2, 0.55)
    for k in range(N(q, 12, 5)):
        a = rng.uniform(0, TAU)
        p = c + V(math.cos(a) * rng.uniform(1, 5), math.sin(a) * rng.uniform(1, 5), H + 1.0)
        tube2(AC, [p, p + V(0, 0, -rng.uniform(2.0, 3.6))], [0.1, 0.04], 4, tip=True)


def m_paletuvier(P, rng, q, H=15.0, nroot=14, reach=14.0, R=1.5, trees=((0, 0),), seed=3):
    RO, MO, T = P["Rock"], P["Moss"], P["Trunk"]
    ext = max(math.hypot(x, y) for x, y in trees) + reach
    bm = RK.boulder_bm(rng, (ext * 1.05, ext * 1.05, 1.2), sub=3, lump=0.2, cut=0.5, facet=10)
    add_bm(RO, bm, V(0, 0, -0.2))
    for k, (x, y) in enumerate(trees):
        stilt_tree(P, rng, q, V(x, y, 0), H * (1 - 0.12 * k), nroot, reach * (1 - 0.1 * k), R, seed + k * 7)
    skin(P, "Trunk", "Moss", nz=-0.8, off=0.1, nzv=0.25, f=0.3, seed=seed, zmax=1.8)


model("ponton_mangrove", "mangrove", MAN, "Ponton de 36 studs sur pilotis moussus, planches usees, garde-corps de corde, tonneaux, caisses, lanterne (Glow).",
      PAL_PONTON, m_ponton)
model("epave_mangrove", "mangrove", MAN + ["recifs"], "Epave de 28 studs a demi enlisee : membrures, bordages manquants, mat brise, voile en lambeaux, racines.",
      {"Wood": (126, 94, 62), "Trunk": (88, 64, 44), "Moss": (66, 120, 56), "Accent": (206, 196, 168), "Foliage_A": (34, 92, 54), "Rock": (140, 126, 96)}, m_epave)
PAL_PALETUVIER = {"Trunk": (88, 62, 42), "Foliage_A": (30, 96, 52), "Foliage_B": (84, 164, 62), "Accent": (150, 170, 60), "Moss": (66, 120, 56), "Rock": (108, 96, 76)}
model("paletuvier_echasses_a", "mangrove", MAN, "Palétuvier de 15 studs sur 14 racines-echasses (portee 14 studs), pneumatophores, propagules, boue.",
      PAL_PALETUVIER, m_paletuvier)
model("paletuviers_grappe_b", "mangrove", MAN, "Grappe de trois palétuviers (14, 12 et 11 studs) aux racines entrelacees sur un banc de vase de 40 studs.",
      PAL_PALETUVIER, m_paletuvier, H=14, nroot=10, reach=11.0, R=1.3, trees=((-8, -2), (7, 4), (0, -9)), seed=9)

# ----------------------------------------------------------------------------------------------
# 11. Recifs : coraux (branchu, en table, cerveau) et coquillages geants
# ----------------------------------------------------------------------------------------------

REC = ["recifs", "archipel_tropical"]
PAL_CORAIL = {"Rock": (196, 184, 150), "RockB": (150, 140, 120), "Accent": (240, 110, 90), "Moss": (60, 130, 90)}


def coral_branch(part, rng, p, d, L, r, depth, spread, sides=5):
    mid = p + d * L * 0.5 + V(rng.gauss(0, 0.12), rng.gauss(0, 0.12), 0) * L
    end = p + d * L + V(rng.gauss(0, 0.1), rng.gauss(0, 0.1), 0.05) * L
    tube2(part, [p, mid, end], [r, r * 0.88, r * 0.76], sides, tip=(depth == 0))
    if depth <= 0:
        return
    nd = rng.choice((2, 2, 3))
    for k in range(nd):
        a = rng.uniform(0, TAU) if nd == 3 else (k * math.pi + rng.uniform(-0.5, 0.5))
        ax = (end - p).normalized()
        side = ax.orthogonal().normalized()
        side = side * math.cos(a) + ax.cross(side) * math.sin(a)
        d2 = (ax * math.cos(spread) + side * math.sin(spread) + V(0, 0, 0.18)).normalized()
        coral_branch(part, rng, end, d2, L * rng.uniform(0.68, 0.8), r * 0.74, depth - 1, spread, sides)


def reef_base(P, rng, c, R, h):
    bm = RK.boulder_bm(rng, (R, R, h), sub=2, lump=0.25, cut=0.55, facet=8)
    add_bm(P["Rock"], bm, c, rng.uniform(0, TAU))
    for _ in range(4):
        bm = RK.rock_chunk(rng, R * 0.35)
        a = rng.uniform(0, TAU)
        add_bm(P["RockB"], bm, c + V(math.cos(a), math.sin(a), 0) * R * 1.0, rng.uniform(0, TAU))


def m_corail_branchu(P, rng, q, ntrunk=5, L=4.5, depth=4, spread=0.62, R=7.0, seed=1):
    reef_base(P, rng, V(), R, 2.0)
    d = max(2, depth - (0 if q >= 1 else 1))
    for k in range(ntrunk):
        a = k / ntrunk * TAU + rng.uniform(-0.3, 0.3)
        p = V(math.cos(a), math.sin(a), 0) * rng.uniform(0.5, R * 0.45) + V(0, 0, 0.8)
        dd = V(math.cos(a) * 0.35, math.sin(a) * 0.35, 1.0).normalized()
        coral_branch(P["Accent"], rng, p, dd, L, 0.9, d, spread, N(q, 5, 4))
    MO = P["Moss"]
    for k in range(N(q, 10, 4)):
        a = rng.uniform(0, TAU)
        leaf(MO, V(math.cos(a), math.sin(a), 0.3) * R * rng.uniform(0.7, 1.2), V(math.cos(a) * 0.3, math.sin(a) * 0.3, 1), 3.0, 0.5, 0.35, 3, 0.1, two=True)


def m_corail_table(P, rng, q, R=10.0, stem=5.0, plates=((1.0, 0.0),), seed=2):
    AC, RB = P["Accent"], P["RockB"]
    reef_base(P, rng, V(), R * 0.5, 2.0)
    tube2(P["Rock"], bez([V(0, 0, 0.3), V(0.6, 0.3, stem * 0.5), V(0, 0, stem)], 5), [1.6, 1.1, 1.0, 0.9, 1.0, 1.4][:6], 7, bump=0.15, seed=seed, tip=False)
    for pi_, (scale, dz) in enumerate(plates):
        Rp = R * scale
        z0 = stem + dz
        ns, nr = N(q, 36, 20), N(q, 6, 4)
        ph = rng.uniform(0, TAU)

        def edge(th, _R=Rp):
            return _R * (1 + 0.1 * math.cos(7 * th + ph) + 0.05 * nz3(V(math.cos(th) * 2, math.sin(th) * 2, pi_), seed))

        def zz(r, th, _R=Rp, _z=z0):
            t = r / _R
            return _z + 0.8 * t * t - 0.35 * t + 0.16 * math.cos(20 * th) * t + 0.4 * nz3(V(r * math.cos(th), r * math.sin(th), 0), seed, 0.25)

        def P3(i, k):
            th = k / ns * TAU
            r = edge(th) * i / nr
            return V(r * math.cos(th), r * math.sin(th), zz(r, th))
        for i in range(nr):
            for k in range(ns):
                k1 = (k + 1) % ns
                quad = [P3(i, k), P3(i + 1, k), P3(i + 1, k1), P3(i, k1)]
                if i == 0:
                    quad = quad[1:]
                poly(AC, quad, up=Z)
                if i >= 1:
                    thick = [q_ - V(0, 0, 0.45) for q_ in quad]
                    poly(RB, thick, up=-Z)
        for k in range(ns):  # tranche
            k1 = (k + 1) % ns
            a, b = P3(nr, k), P3(nr, k1)
            poly(RB, [a, b, b - V(0, 0, 0.45), a - V(0, 0, 0.45)], away=V(0, 0, z0))
        for k in range(0, ns, 2):  # lamelles sous le plateau
            th = k / ns * TAU
            for i in range(2, nr):
                a, b = P3(i, k), P3(i + 1, k)
                poly(RB, [a - V(0, 0, 0.45), b - V(0, 0, 0.45), b - V(0, 0, 1.3), a - V(0, 0, 0.85)], away=V(0, 0, z0), two=True)


def m_corail_cerveau(P, rng, q, doms=((0, 0, 7.5, 5.5), (9, 3, 4.5, 3.4), (-7, 5, 4.0, 3.0)), seed=3):
    AC = P["Accent"]
    reef_base(P, rng, V(), 11.0, 1.6)
    sub = 4 if q >= 1 else 3
    for di, (x, y, R, Hh) in enumerate(doms):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
        for v in bm.verts:
            d = v.co.normalized()
            if d.z < -0.1:
                d.z = -0.1
            p = V(d.x * R, d.y * R, d.z * Hh)
            n1 = noise.noise(p * 0.32 + V(seed + di, 0.3, 0.7))
            n2 = noise.noise(p * 0.7 + V(seed * 2, di, 1.3))
            val = abs(n1 + 0.35 * n2)
            groove = 1 - smoothstep(0.0, 0.1, val)
            ridge = smoothstep(0.1, 0.3, val)
            off = (-0.55 * groove + 0.18 * ridge) * (1 if d.z > -0.05 else 0.2)
            v.co = p + d * off
        add_bm(AC, bm, V(x, y, 0.3), rng.uniform(0, TAU))
    MO = P["Moss"]
    for k in range(N(q, 8, 3)):
        a = rng.uniform(0, TAU)
        leaf(MO, V(math.cos(a), math.sin(a), 0.2) * rng.uniform(9, 13), V(math.cos(a) * 0.3, math.sin(a) * 0.3, 1), 3.5, 0.5, 0.35, 3, 0.1, two=True)


def m_conque(P, rng, q, R=6.0, turns=3.2, seed=4):
    AC, RB, RO = P["Accent"], P["RockB"], P["Rock"]
    bm = RK.boulder_bm(rng, (R * 1.9, R * 1.7, 1.2), sub=2, lump=0.2, cut=0.55, facet=6)
    add_bm(RO, bm, V(0, 0, -0.3), 0.2)
    n = N(q, 64, 36)
    pts, rad = [], []
    zt = R * 2.0
    for i in range(n + 1):
        t = i / n
        s = math.exp(-2.4 * (1 - t))
        ph = t * turns * TAU
        hr = R * 0.62 * s
        pts.append(V(math.cos(ph) * hr, math.sin(ph) * hr, R * 0.9 + (zt - R * 0.9) * (1 - s) ** 0.9 * 1.0 * (1 - t) ** 0.0 * (1 - s)) if False else V(math.cos(ph) * hr, math.sin(ph) * hr, 1.6 + zt * (1 - s) ** 1.2))
        rad.append(R * 0.55 * s + 0.12)
    ex = []
    for k in range(1, 4):  # evasement de la levre
        ph = turns * TAU + k * 0.12
        ex.append((V(math.cos(ph) * R * 0.62, math.sin(ph) * R * 0.62, 1.6 - k * 0.05), R * (0.55 + 0.1 * k)))
    pts += [e[0] for e in ex]
    rad += [e[1] for e in ex]
    rings = tube2(AC, pts, rad, 14, bump=0.07, seed=seed, f=0.35, tip=True, twist=0.0)
    for i in range(n // 3, n, 3):  # epines d'epaule
        r_ = rings[i]
        p0 = (r_[0] + r_[1]) / 2
        c = pts[i]
        tip = p0 + (p0 - c).normalized() * rad[i] * 0.7 + V(0, 0, rad[i] * 0.25)
        poly(AC, [r_[-1], r_[0], tip], away=c)
        poly(AC, [r_[0], r_[1], tip], away=c)
    last = rings[-1]
    c_end = pts[-1]
    inner = [c_end + (p - c_end) * 0.78 for p in last]
    for k in range(14):
        poly(RB, [last[k], last[(k + 1) % 14], inner[(k + 1) % 14], inner[k]], away=c_end - (pts[-1] - pts[-2]) * 3)
    ip = [pts[-1 - j] for j in range(0, 12)]
    tube2(RB, ip, [rad[-1 - j] * 0.78 * (0.95 ** j) for j in range(12)], 14, tip=False, flip=True)


def m_peigne(P, rng, q, R=9.0, seed=5):
    AC, RB, GL, RO = P["Accent"], P["RockB"], P["Glow"], P["Rock"]
    bm = RK.boulder_bm(rng, (R * 1.5, R * 1.4, 1.4), sub=2, lump=0.2, cut=0.5, facet=6)
    add_bm(RO, bm, V(0, 0, 0.0), 0.5)
    nrib, nr = N(q, 22, 12), N(q, 7, 4)
    D = R * 0.32
    zbase = D + 0.5
    ph = rng.uniform(0, TAU)

    def surf(r, u, sgn):
        th = (u - 0.5) * 2.0 * 1.15
        edge = R * (1 + 0.05 * abs(math.cos(nrib * 0.5 * th * 2.0 + ph)))
        rr = edge * r
        x, y = rr * math.sin(th), rr * math.cos(th)
        ribs = 0.35 * math.cos(nrib * th * 1.5) * r
        dome = D * math.sin(math.pi * min(1.0, r) ** 0.7) * (1 - 0.35 * abs(th))
        return V(x, y, sgn * (dome + ribs * 0.4))

    def valve(sgn, rot, up_outer):
        for i in range(nr):
            for k in range(nrib):
                a, b = i / nr, (i + 1) / nr
                u0, u1 = k / nrib, (k + 1) / nrib
                quad = [surf(a, u0, sgn), surf(b, u0, sgn), surf(b, u1, sgn), surf(a, u1, sgn)]
                if i == 0:
                    quad = quad[1:]
                quad = [rot @ p + V(0, -R * 0.45, zbase) for p in quad]
                if up_outer:
                    poly(AC, quad, up=Z, two=True, part2=RB)
                else:
                    poly(RB, quad, up=Z, two=True, part2=AC)
    valve(-1, Matrix.Identity(3), False)
    valve(1, Matrix.Rotation(math.radians(-38), 3, "X"), True)
    for s in (-1, 1):
        box(RB, V(s * R * 0.14, -R * 0.45, zbase - 0.1), (R * 0.2, R * 0.12, D * 0.3), top=0.8)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=R * 0.17)
    add_bm(GL, bm, V(0, R * 0.12, zbase - D * 0.55 + R * 0.12))
    for k in range(N(q, 6, 3)):
        a = rng.uniform(0, TAU)
        leaf(P["Moss"], V(math.cos(a), math.sin(a), 0.2) * R * rng.uniform(1.1, 1.5), V(0.1, 0.1, 1), 3.2, 0.5, 0.3, 3, 0.1, two=True)


model("corail_branchu_a", "recifs", REC, "Corail branchu de 18 studs : cinq troncs, quatre generations de ramifications arrondies, socle de sable, algues.",
      {**PAL_CORAIL}, m_corail_branchu)
PAL_CORAIL_B = {"Rock": (200, 188, 156), "RockB": (150, 140, 120), "Accent": (255, 170, 60), "Moss": (60, 130, 90)}
model("corail_branchu_b", "recifs", REC, "Corail en bois de cerf de 22 studs : trois troncs, ramifications ecartees et hautes.", PAL_CORAIL_B, m_corail_branchu,
      ntrunk=3, L=6.0, depth=4, spread=0.42, R=6.0, seed=6)
model("corail_table_a", "recifs", REC, "Corail en table de 20 studs de diametre a 6 studs du fond, dessus (Accent), dessous a lamelles (RockB), fut de pierre.",
      {**PAL_CORAIL, "Accent": (120, 120, 230)}, m_corail_table)
model("corail_table_b", "recifs", REC, "Deux tables de corail superposees (24 et 14 studs) a 7 et 12 studs du fond.", {**PAL_CORAIL, "Accent": (230, 100, 170)},
      m_corail_table, R=12.0, stem=6.5, plates=((1.0, 0.0), (0.55, 5.5)), seed=8)
model("corail_cerveau_a", "recifs", REC, "Groupe de trois corail-cerveaux (15, 9 et 8 studs) aux circonvolutions en creux.", {**PAL_CORAIL, "Accent": (232, 200, 90)},
      m_corail_cerveau)
model("coquillage_conque", "recifs", REC + ["cote_rocheuse", "plages_dunes_cotieres"], "Conque spiralee de 14 studs, epines d'epaule, levre evasee, interieur clair (RockB), socle de sable.",
      {"Accent": (240, 190, 150), "RockB": (252, 214, 206), "Rock": (214, 196, 150)}, m_conque)
model("coquillage_peigne", "recifs", REC + ["cote_rocheuse", "plages_dunes_cotieres"], "Coquille Saint-Jacques ouverte de 18 studs, 22 cotes, perle lumineuse (Glow) dans la valve basse.",
      {"Accent": (236, 120, 100), "RockB": (250, 226, 214), "Glow": (255, 250, 230), "Rock": (214, 196, 150), "Moss": (60, 130, 90)}, m_peigne)
# @@MODELES@@


def build_model(m, fast):
    q = 0.6 if fast else 1.0
    for _ in range(5):
        rng = random.Random(f"{m['name']}-1")
        P = {k: Part(k, tuple(rgb)) for k, rgb in m["pal"].items()}
        m["fn"](P, rng, q, **m["kw"])
        tris = {k: p.tris() for k, p in P.items() if not p.empty()}
        if max(tris.values()) <= PART_TRI_LIMIT and sum(tris.values()) <= MODEL_TRI_LIMIT:
            return P, tris, q
        q *= 0.8
        print(f"   budget depasse ({sum(tris.values())}), reduction du detail q={q:.2f}", flush=True)
    raise RuntimeError(f"{m['name']}: budget de triangles impossible a tenir")


def mesh_tris(me):
    me.calc_loop_triangles()
    return len(me.loop_triangles)


def thin_mesh(ob, target):
    """Retire les plus petites faces jusqu'a la cible (reste de decimation pour les cartes de feuillage)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    faces = sorted(bm.faces, key=lambda f: f.calc_area())
    kill = max(0, len(faces) - target)
    bmesh.ops.delete(bm, geom=faces[:kill], context="FACES")
    for v in [v for v in bm.verts if not v.link_faces]:
        bm.verts.remove(v)
    bm.to_mesh(ob.data)
    bm.free()


def make_lod(root, ratio=0.3):
    tris = {}
    bpy.context.view_layer.update()
    for ob in list(root.children):
        n0 = mesh_tris(ob.data)
        target = max(6, int(n0 * ratio))
        cur = n0
        for _ in range(3):
            if cur <= target * 1.08:
                break
            mod = ob.modifiers.new("lod", "DECIMATE")
            mod.decimate_type = "COLLAPSE"
            mod.ratio = max(0.03, min(0.95, target / cur))
            bpy.context.view_layer.update()
            ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
            me = bpy.data.meshes.new_from_object(ev)
            ob.modifiers.remove(mod)
            old = ob.data
            ob.data = me
            bpy.data.meshes.remove(old)
            me.name = ob.name
            nxt = mesh_tris(me)
            if nxt >= cur:
                break
            cur = nxt
        if cur > target * 1.12:
            thin_mesh(ob, target)
        tris[ob.name] = mesh_tris(ob.data)
    return tris


def export_model(m, parts):
    name = m["name"]
    reset()
    root = instantiate(parts, name)
    export_glb(os.path.join(OUT, name + ".glb"))
    lod = make_lod(root)
    export_glb(os.path.join(OUT, name + "_LOD1.glb"))
    return lod


PIECES_DOC = {
    "Trunk": "bois : troncs, racines, lianes epaisses, pilotis",
    "Foliage_A": "feuillage sombre : dessous des feuilles, tiges de lianes",
    "Foliage_B": "feuillage clair : dessus des feuilles",
    "Accent": "fleurs, champignons, fruits, cordages, corail, coquille, ecume",
    "Rock": "pierre, boue, sable, socle", "RockB": "pierre ou calcaire d'un autre ton",
    "Moss": "mousse et algues couvrantes", "Wood": "planches, bambou, bois travaille", "Glow": "elements lumineux (futur Neon)",
}


def update_manifest(entries, partial):
    path = os.path.join(OUT, "manifeste.json")
    old = {}
    if partial and os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = {e["nom"]: e for e in json.load(f).get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    order = [mm["name"] for mm in MODELS]
    data = {
        "version": 1, "domaine": "tropical",
        "unite": "1 unite = 1 stud, pied en (0,0,0), Z haut dans Blender (GLB : Y haut)",
        "pieces": PIECES_DOC,
        "modeles": [old[n] for n in order if n in old],
    }
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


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
        snap = RK.snapshot(parts)
        box_ = RK.bbox_of(snap)
        colors = {k: list(p.rgb) for k, p in parts.items() if not p.empty()}
        lod = export_model(m, parts)
        total = sum(tris.values())
        entries.append({
            "nom": m["name"], "categorie": m["cat"], "fichier": m["name"] + ".glb", "lod_fichier": m["name"] + "_LOD1.glb",
            "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(lod.values()), **lod},
            "taille": [round(box_[1] - box_[0], 1), round(box_[3] - box_[2], 1), round(box_[5] - box_[4], 1)],
            "couleurs_defaut": colors, "biomes": m["biomes"], "notes": m["notes"] + (" [mode rapide]" if opt["fast"] else ""),
        })
        sheet.append((m["name"], snap, box_))
        print(f"{m['name']:24s} {total:6d} tris  LOD {sum(lod.values()):5d} ({100 * sum(lod.values()) / total:3.0f}%)  taille {entries[-1]['taille']}  {tris}  {time.time() - t1:4.1f}s", flush=True)
    update_manifest(entries, partial=bool(opt["only"]))
    print(f"== {len(entries)} modeles, max {max(e['triangles']['total'] for e in entries)} triangles, {time.time() - t0:.0f}s", flush=True)
    if not opt["no_render"]:
        RK.render_sheet(sheet, opt["prev"], opt["cols"], opt["fast"])
        print("apercu", opt["prev"], f"{time.time() - t0:.0f}s", flush=True)


if __name__ == "__main__":
    main()
