"""Arbres de la carte, lot C (Blender 5.3, bpy) : baobab, banian, ceiba, arbre-lumiere, arbre petrifie, bambou.

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/arbres_c.py -- --fast
    bash tools/blender_run.sh art/blender/carte/arbres_c.py -- --only baobab,bambou --no-render

Options : --only a,b (especes), --no-render (pas d'apercu), --fast (apercu basse qualite), --cols N, --prev chemin.png.
Sorties : art/export/carte/arbres_c/Arbre_<espece>_<NN>.glb (+ _LOD1.glb), manifeste.json,
          art/preview/carte/arbres_c.png.

Reutilise art/blender/trees.py (Part, Tree, grow, sample, lobe_core, instantiate, export_glb, render_grid...).
Ajoute : tubes a ecorce en relief, contreforts (ailerons), feuilles individuelles pliees (simples et
digitees), lianes, epines, cristaux, eclats et rochers a facettes.
Pieces : Trunk, Foliage_A (sombre), Foliage_B (clair), Accent, Glow. Pas de texture, pas de vertex color.
1 unite = 1 stud, pied en (0, 0, 0), Z vers le haut. Graine par modele : "<espece>-<n>".
"""
import json
import math
import os
import random
import sys
import time
import zlib

import bmesh  # noqa: F401  (utilise via Part.bm)
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
BLEND = os.path.dirname(HERE)
sys.path.insert(0, BLEND)
import trees as TR  # noqa: E402
from common import reset  # noqa: E402
from trees import (UP, Part, Tree, add_roots, ellipsoid_area, export_glb, frame, grow, lobe_core,  # noqa: E402
                   rot_about, sample, tetra)

ART = os.path.dirname(BLEND)
OUT = os.path.join(ART, "export", "carte", "arbres_c")
PREVIEW = os.path.join(ART, "preview", "carte", "arbres_c.png")
MANIFEST = os.path.join(OUT, "manifeste.json")
TAU = math.tau
MAX_PIECE, MAX_MODEL = 10000, 20000

# ----------------------------------------------------------------------------------------------
# Outils
# ----------------------------------------------------------------------------------------------


def hn(salt, *a):
    """Bruit pseudo-aleatoire deterministe dans [-1, 1] (independant de l'etat du RNG)."""
    s = salt
    for i, x in enumerate(a):
        s += x * (12.9898 + 7.233 * i)
    h = math.sin(s) * 43758.5453
    return (h - math.floor(h)) * 2 - 1


def sd(T, n):
    """Nombre de faces d'un tube : reduit en LOD1."""
    return n if T.lod == 0 else max(3, round(n * 0.6))


def rtube(T, part, pts, radii, sides, fn=None, tip=True):
    """Tube a rayon variable ; fn(k, i, phi, t) -> facteur de rayon (relief d'ecorce)."""
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    side = tans[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        t = tans[i]
        side = (side - t * side.dot(t)).normalized()
        other = t.cross(side)
        ring = []
        for k in range(sides):
            phi = k / sides * TAU
            f = fn(k, i, phi, i / max(n - 1, 1)) if fn else 1.0
            ring.append(part.v(pts[i] + (side * math.cos(phi) + other * math.sin(phi)) * max(radii[i] * f, 0.02)))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            part.face((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
    if tip:
        top = part.v(pts[-1] + tans[-1] * max(radii[-1], 0.05) * 0.8)
        for k in range(sides):
            part.face((rings[-1][k], rings[-1][(k + 1) % sides], top))
    return rings


def ridge_fn(T, amp):
    salt = T.salt
    return lambda k, i, phi, t: 1 + amp * hn(salt, k, i)


def limb(T, part, start, d, L, r0, r1, nseg, trop, wig, sides, ridge=0.06):
    """Branche : grow + tube a relief. Retourne (pts, radii)."""
    pts, radii = grow(T.rng, start, d, L, r0, r1, nseg, trop, wig)
    rtube(T, part, pts, radii, sd(T, sides), ridge_fn(T, ridge) if ridge else None)
    return pts, radii


def spindle(part, p, axis, length, r, sides=5, mid=0.45):
    """Fuseau (2 cones) : fruit, gousse, cristal, lanterne. 2 x sides triangles."""
    a = Vector(axis).normalized()
    u, v = frame(a)
    p = Vector(p)
    top, bot = part.v(p + a * length), part.v(p)
    ring = [part.v(p + a * length * mid + (u * math.cos(k / sides * TAU) + v * math.sin(k / sides * TAU)) * r) for k in range(sides)]
    for k in range(sides):
        j = (k + 1) % sides
        part.face((top, ring[k], ring[j]))
        part.face((bot, ring[j], ring[k]))


def cone(part, p, axis, length, r, sides=3):
    """Cone ouvert (epine, eclat) : sides triangles, base enterree."""
    a = Vector(axis).normalized()
    u, v = frame(a)
    base = [part.v(Vector(p) + (u * math.cos(k / sides * TAU) + v * math.sin(k / sides * TAU)) * r) for k in range(sides)]
    top = part.v(Vector(p) + a * length)
    for k in range(sides):
        part.face((base[k], base[(k + 1) % sides], top))


def splinter(part, c, r, h, rng, lean=0.5, sides=4):
    """Eclat de bois ou de pierre : pyramide inclinee dont la base est enterree dans la cassure."""
    c = Vector(c)
    off = Vector((rng.gauss(0, lean), rng.gauss(0, lean), 0))
    base = [part.v(c + Vector((math.cos(k / sides * TAU + 0.4) * r, math.sin(k / sides * TAU + 0.4) * r, 0))) for k in range(sides)]
    top = part.v(c + Vector((0, 0, h)) + off * h * 0.35)
    for k in range(sides):
        part.face((base[k], base[(k + 1) % sides], top))


def rock(part, c, rx, ry, rz, rng):
    """Rocher a facettes : icosaedre (20 triangles) deforme."""
    res = bmesh.ops.create_icosphere(part.bm, subdivisions=1, radius=1.0)
    for v in res["verts"]:
        j = rng.uniform(0.72, 1.25)
        v.co = Vector(c) + Vector((v.co.x * rx * j, v.co.y * ry * j, v.co.z * rz * j))


def flower(part, p, n, s, petals=5, lift=0.25):
    """Fleur etoilee a petales pointus : 2 x petals triangles, face visible vers n."""
    n = Vector(n).normalized()
    u, v = frame(n)
    c = part.v(Vector(p) + n * s * lift)
    ring = []
    for k in range(petals * 2):
        a = k / (petals * 2) * TAU
        rr = s if k % 2 == 0 else s * 0.42
        ring.append(part.v(Vector(p) + (u * math.cos(a) + v * math.sin(a)) * rr))
    for k in range(len(ring)):
        part.face((c, ring[k], ring[(k + 1) % len(ring)]))


def leaf_v(part, p, v, nn, s, w, fold):
    """Feuille pliee de 4 triangles : base, deux flancs, nervure relevee, pointe. v = direction, nn = face visible."""
    v = Vector(v).normalized()
    nn = Vector(nn)
    nn = (nn - v * nn.dot(v))
    nn = nn.normalized() if nn.length > 1e-4 else v.orthogonal().normalized()
    ll = v.cross(nn).normalized()
    nn = ll.cross(v)
    m = p + v * (0.45 * s)
    wd = w * s
    b, mr, ml = part.v(p), part.v(m + ll * wd), part.v(m - ll * wd)
    mm, tp = part.v(m + nn * (fold * s)), part.v(p + v * s)
    part.face((b, mr, mm))
    part.face((b, mm, ml))
    part.face((mm, mr, tp))
    part.face((mm, tp, ml))


def leaf(part, rng, p, o, s, w=0.34, droop=0.35, out=0.45, fold=0.16):
    """Feuille posee en p, face visible vers o (normale de l'amas), pointe vers l'exterieur et un peu vers le bas."""
    o = Vector(o).normalized()
    r = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1)))
    r = r - o * r.dot(o)
    if r.length < 1e-4:
        r = o.orthogonal()
    v = (r.normalized() * 0.8 + o * out + Vector((0, 0, -droop))).normalized()
    leaf_v(part, p, v, o, s, w, fold)


def hand(part, rng, p, o, s, w=0.22, droop=0.3, out=0.4, fold=0.14):
    """Feuille digitee : 3 folioles en eventail (12 triangles)."""
    o = Vector(o).normalized()
    r = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1)))
    r = r - o * r.dot(o)
    if r.length < 1e-4:
        r = o.orthogonal()
    v = (r.normalized() * 0.8 + o * out + Vector((0, 0, -droop))).normalized()
    nn = o - v * o.dot(v)
    nn = nn.normalized() if nn.length > 1e-4 else v.orthogonal().normalized()
    for ang, k in ((-0.65, 0.84), (0.0, 1.0), (0.65, 0.84)):
        leaf_v(part, p, rot_about(v, nn, ang), nn, s * k, w, fold)


LEAF_TRIS = {"simple": 4, "hand": 12}


def lobe_core_lod(part, rng, c, rx, ry, rz):
    """Coeur d'amas simplifie (octaedre, 8 triangles) pour le LOD1."""
    top, bot = part.v(c + Vector((0, 0, rz))), part.v(c + Vector((0, 0, -rz * 0.8)))
    off = rng.uniform(0, TAU)
    ring = [part.v(c + Vector((math.cos(off + k * TAU / 4) * rx, math.sin(off + k * TAU / 4) * ry, 0))) for k in range(4)]
    for k in range(4):
        j = (k + 1) % 4
        part.face((top, ring[k], ring[j]))
        part.face((bot, ring[j], ring[k]))


def foliage(T, lobes, tris, leaf_len, kind="simple", w=0.34, droop=0.35, out=0.45, fold=0.16, maxmul=2.2, core=0.72):
    """Amas : coeur bosselé (32 tri) + feuilles individuelles pliees posees a la surface (dessus clair, dessous sombre)."""
    if not lobes:
        return
    A, B, rng = T.parts["Foliage_A"], T.parts["Foliage_B"], T.lrng
    k = 1.0 if T.lod == 0 else 0.3
    ls = 1.0 if T.lod == 0 else 1.45
    areas = [ellipsoid_area(rx, ry, rz) for _, rx, ry, rz in lobes]
    tot = sum(areas) or 1.0
    fn = hand if kind == "hand" else leaf
    for (c, rx, ry, rz), ar in zip(lobes, areas):
        n = max(5, int(tris * k / LEAF_TRIS[kind] * ar / tot))
        (lobe_core if T.lod == 0 else lobe_core_lod)(A, rng, c, rx * core, ry * core, rz * core)
        s = min(max(leaf_len * ls, math.sqrt(4.5 * ar / n)), leaf_len * ls * maxmul)
        for _ in range(n):
            d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
            if d.z < -0.25 and rng.random() < 0.6:
                d.z = -d.z
            p = c + Vector((d.x * rx, d.y * ry, d.z * rz)) * rng.uniform(0.82, 1.1)
            o = Vector((d.x / rx, d.y / ry, d.z / rz)).normalized()
            part = B if (o.z > 0.1 or rng.random() < 0.12) and rng.random() < 0.9 else A
            fn(part, rng, p, o, s * rng.uniform(0.8, 1.2), w, droop, out, fold)


def liana(T, start, length, r=0.09, leaves=3, lsize=1.0):
    """Liane pendante (tube a 3 faces, pieces Foliage_A) avec quelques feuilles."""
    A, B, rng = T.parts["Foliage_A"], T.parts["Foliage_B"], T.drng
    pts = [Vector(start)]
    n = 5
    for _ in range(n):
        pts.append(pts[-1] + Vector((rng.gauss(0, 0.22), rng.gauss(0, 0.22), -length / n)))
    rtube(T, A, pts, [r, r * 0.9, r * 0.8, r * 0.7, r * 0.6, r * 0.5], 3)
    for _ in range(leaves):
        i = rng.randint(1, n)
        o = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.4)))
        leaf(B if rng.random() < 0.6 else A, rng, pts[i], o, lsize * rng.uniform(0.8, 1.2), 0.4, 0.5, 0.5, 0.16)


def root_flares(T, part, R, count, reach, rmul=0.4, z0=(1.0, 2.0)):
    """Racines apparentes en arc, arrondies et a relief (remplace add_roots, dont les pointes ressemblent a des epines)."""
    rng = T.rng
    a0 = rng.uniform(0, TAU)
    for k in range(count):
        a = a0 + k * TAU / count + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        far, zz = R * rng.uniform(*reach), R * rng.uniform(*z0)
        pts = [d * R * 0.5 + Vector((0, 0, zz)), d * (R * 0.95 + far * 0.25) + Vector((0, 0, zz * 0.62)),
               d * (R + far * 0.55) + Vector((0, 0, zz * 0.25)), d * (R + far * 0.85) + Vector((0, 0, -0.1)),
               d * (R + far * 1.1) + Vector((0, 0, -0.5))]
        rm = R * rmul
        rtube(T, part, pts, [rm, rm * 0.85, rm * 0.62, rm * 0.42, rm * 0.3], sd(T, 6), ridge_fn(T, 0.08), tip=False)


def branch_tip_lobes(T, tips, lobe, squash, k_fill=0.0):
    for p, lr in tips:
        lr *= lobe
        T.lobes.append((p + UP * lr * squash * 0.3, lr, lr * T.rng.uniform(0.92, 1.08), lr * squash))


def sub_branch(T, part, bp, br, L, trop, sides=5, sub_mul=(0.5, 0.68)):
    rng = T.rng
    p2, t2, r2 = sample(bp, br, rng.uniform(0.42, 0.78))
    ax = rot_about(t2.orthogonal().normalized(), t2, rng.uniform(0, TAU))
    d2 = (rot_about(t2, ax, math.radians(rng.uniform(30, 55) * rng.choice((-1, 1)))) + Vector((0, 0, 0.25))).normalized()
    L2 = L * rng.uniform(*sub_mul)
    return limb(T, part, p2, d2, L2, r2 * 0.7, r2 * 0.18, 3, trop, 0.14, sides, 0.04)


# ----------------------------------------------------------------------------------------------
# Especes
# ----------------------------------------------------------------------------------------------


def build_baobab(T):
    """Baobab trapu : fut en bouteille a lobes fusionnes, grosses branches courtes en racines, petites couronnes plates."""
    s, rng, tr, acc = T.spec, T.rng, T.parts["Trunk"], T.parts["Accent"]
    R, H = T.p("R"), T.p("H")
    m = rng.choice((4, 5, 6))
    amp, tw, salt = rng.uniform(0.10, 0.15), rng.uniform(1.5, 3.0), T.salt
    lean = (rng.uniform(-1, 1) * 0.05, rng.uniform(-1, 1) * 0.05)
    n = 14 if T.lod == 0 else 8
    pts = [Vector((lean[0] * H * i / n, lean[1] * H * i / n, -0.6 + (H + 0.6) * i / n)) for i in range(n + 1)]

    def prof(t):
        return (1 + 0.34 * math.exp(-t * 8) + 0.12 * math.sin(math.pi * min(1, t * 1.4))) * (1 - 0.4 * t ** 2.2)

    radii = [R * prof(i / n) for i in range(n + 1)]
    fn = lambda k, i, phi, t: 1 + amp * math.cos(m * phi + tw * t) + 0.04 * hn(salt, k, i // 2) + 0.015 * math.sin(i * 2.1 + phi * 3)  # noqa: E731
    rtube(T, tr, pts, radii, sd(T, 16), fn)
    T.trunk_data = (pts, radii)
    top, rt = pts[-1], radii[-1]
    tips = []
    nb = T.p("nb")
    az0 = rng.uniform(0, TAU)
    for k in range(nb):
        az = az0 + k * TAU / nb + rng.uniform(-0.25, 0.25)
        e = math.radians(rng.uniform(34, 72))
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        pos = top + Vector((math.cos(az), math.sin(az), 0)) * rt * 0.78 - UP * rng.uniform(0.2, 1.4)
        L = T.p("reach")
        bp, br = limb(T, tr, pos, d, L, R * 0.3, R * 0.09, 5, 0.06, 0.18, 7, 0.07)
        tips.append((bp[-1], rng.uniform(2.3, 2.9)))
        for _ in range(2):
            sp, _r = sub_branch(T, tr, bp, br, L, 0.05, 4)
            tips.append((sp[-1], rng.uniform(1.9, 2.4)))
    tips.append((top + UP * 1.0, 2.4))
    branch_tip_lobes(T, tips, 1.0, 0.5)
    foliage(T, T.lobes, 4000, 1.25, "hand", 0.24, 0.3, 0.4, 0.14, maxmul=1.8)
    dr = T.drng
    k = 1.0 if T.lod == 0 else 0.4
    for _ in range(int(16 * k)):  # nodosites de l'ecorce
        h = dr.uniform(0.05, 0.82)
        p, _, r = sample(pts, radii, h)
        a = dr.uniform(0, TAU)
        rr = dr.uniform(0.5, 1.0)
        rock(tr, p + Vector((math.cos(a), math.sin(a), 0)) * r * 0.97, rr, rr, rr * 0.7, dr)
    for _ in range(int(9 * k) + 2):  # gousses pendantes
        c, rx, ry, rz = dr.choice(T.lobes[:-1])
        spindle(acc, c + Vector((dr.gauss(0, rx * 0.5), dr.gauss(0, ry * 0.5), -rz * 0.9)), (0, 0, -1), 1.6, 0.36, 5, 0.4)


def build_banian(T):
    """Banian : fut cannele, charpentieres horizontales tres longues, racines aeriennes en piliers, canopee plate."""
    s, rng, tr, acc = T.spec, T.rng, T.parts["Trunk"], T.parts["Accent"]
    R, H = T.p("R"), T.p("H")
    salt = T.salt
    d0 = Vector((rng.uniform(-1, 1) * 0.1, rng.uniform(-1, 1) * 0.1, 1))
    fh = 0.6
    pts, radii = grow(rng, (0, 0, -0.6), d0, H * fh + 0.6, R, R * 0.8, 6, 0.05, 0.05)
    fn = lambda k, i, phi, t: 1 + 0.17 * math.cos(7 * phi + 1.3 * t) + 0.05 * hn(salt, k, i // 2)  # noqa: E731
    rtube(T, tr, pts, [r * (1 + 0.5 * math.exp(-i * 0.9)) for i, r in enumerate(radii)], sd(T, 14), fn, tip=False)
    T.trunk_data = (pts, radii)
    root_flares(T, tr, R, 7, (0.9, 1.5), 0.42, (0.9, 1.6))
    base = pts[-1]
    n_lead = rng.choice((3, 4))
    a0 = rng.uniform(0, TAU)
    leaders = []
    for k in range(n_lead):
        az = a0 + k * TAU / n_lead + rng.uniform(-0.3, 0.3)
        e = math.radians(rng.uniform(22, 40))
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        lp, lr = limb(T, tr, base, d, H * rng.uniform(0.55, 0.75), R * 0.62, R * 0.3, 5, 0.1, 0.1, 8, 0.08)
        leaders.append((lp, lr))
    tips, bpts = [], []
    nb = T.p("nb")
    az = rng.uniform(0, TAU)
    for k in range(nb):
        lp, lr = leaders[k % n_lead]
        pos, tan, rad = sample(lp, lr, rng.uniform(0.3, 0.95))
        az += 2.4 + rng.uniform(-0.5, 0.5)
        e = math.radians(rng.uniform(64, 82))
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        L = T.p("reach")
        bp, br = limb(T, tr, pos, d, L, max(rad * 0.7, 0.4), 0.28, 6, 0.0, 0.1, 6, 0.06)
        tips.append((bp[-1], T.p("lobe")))
        p3, _, _ = sample(bp, br, 0.55)
        if rng.random() < 0.45:
            tips.append((p3, 2.6))
        bpts.append((bp, br))
        if k % 3 == 0:
            sub_branch(T, tr, bp, br, L, 0.0, 5, (0.4, 0.55))
        # racines aeriennes
        for j in range(3 if k < 6 else 2):
            p, _, rad_ = sample(bp, br, rng.uniform(0.35, 0.95))
            g = Vector((p.x + rng.gauss(0, 0.9), p.y + rng.gauss(0, 0.9), -0.4))
            thick = (k % 3 == 0 and j == 0)
            rp = [p.lerp(g, i / 4) + (Vector((rng.gauss(0, 0.3), rng.gauss(0, 0.3), 0)) if 0 < i < 4 else Vector()) for i in range(5)]
            if thick:
                rr = [0.45, 0.5, 0.6, 0.78, 1.05]
            else:
                rr = [0.2, 0.2, 0.24, 0.28, 0.4]
            rtube(T, tr, rp, rr, sd(T, 6), ridge_fn(T, 0.12), tip=False)
    for lp, lr in leaders:
        tips.append((lp[-1], 4.0))
    branch_tip_lobes(T, tips, 1.0, 0.36)
    foliage(T, T.lobes, 6200, 1.0, "simple", 0.38, 0.35, 0.45, 0.16)
    dr = T.drng
    k = 1.0 if T.lod == 0 else 0.3
    for _ in range(int(26 * k)):  # racines aeriennes fines (cheveux)
        bp, br = dr.choice(bpts)
        p, _, _ = sample(bp, br, dr.uniform(0.3, 0.95))
        ln = dr.uniform(3.0, 8.0)
        hp = [p, p + Vector((dr.gauss(0, 0.3), dr.gauss(0, 0.3), -ln * 0.5)), p + Vector((dr.gauss(0, 0.5), dr.gauss(0, 0.5), -ln))]
        rtube(T, tr, hp, [0.1, 0.07, 0.04], 3)
    for _ in range(int(10 * k) + 2):
        liana(T, dr.choice(T.lobes)[0] + Vector((dr.gauss(0, 2), dr.gauss(0, 2), -1.0)), dr.uniform(4, 8), 0.1, 3, 1.1)
    for _ in range(int(24 * k) + 4):  # figues
        c, rx, ry, rz = dr.choice(T.lobes)
        d = Vector((dr.gauss(0, 1), dr.gauss(0, 1), dr.gauss(0, 0.5) - 0.6)).normalized()
        tetra(acc, c + Vector((d.x * rx, d.y * ry, d.z * rz)) * 0.98, 0.3, dr)


def fin(T, part, az, R, ht, reach, thick, n=8, sway=0.0):
    """Contrefort : voile vertical (parois + arete haute) qui descend du fut jusqu'au sol en s'evasant."""
    d = Vector((math.cos(az), math.sin(az), 0))
    tg = Vector((-math.sin(az), math.cos(az), 0))
    TL, C, TRr, BL, BR = [], [], [], [], []
    for i in range(n + 1):
        s = i / n
        rad = R * 0.88 + (R * 0.12 + reach) * s ** 1.35
        z = ht * (1 - s) ** 1.7 + 0.1 * s
        th = thick * (0.3 + 0.7 * (1 - s) ** 0.8) + 0.12
        c = d * rad + tg * sway * math.sin(s * 3.2 + az) * s
        top = Vector((c.x, c.y, z))
        TL.append(part.v(top - tg * th))
        C.append(part.v(top + UP * th * 0.45))
        TRr.append(part.v(top + tg * th))
        BL.append(part.v(Vector((c.x - tg.x * th, c.y - tg.y * th, -0.5))))
        BR.append(part.v(Vector((c.x + tg.x * th, c.y + tg.y * th, -0.5))))
    for i in range(n):
        j = i + 1
        part.face((TL[i], BL[i], BL[j], TL[j]))
        part.face((TRr[i], TRr[j], BR[j], BR[i]))
        part.face((TL[i], TL[j], C[j], C[i]))
        part.face((C[i], C[j], TRr[j], TRr[i]))


def build_ceiba(T):
    """Ceiba geant : fut droit cuirasse d'epines, grands contreforts, couronne tres haute en parasol, lianes."""
    s, rng, tr, acc = T.spec, T.rng, T.parts["Trunk"], T.parts["Accent"]
    R, H = T.p("R"), T.p("H")
    salt = T.salt
    d0 = Vector((rng.uniform(-1, 1) * 0.04, rng.uniform(-1, 1) * 0.04, 1))
    pts, radii = grow(rng, (0, 0, -0.6), d0, H + 0.6, R, R * 0.62, 11, 0.03, 0.025)
    fn = lambda k, i, phi, t: 1 + 0.045 * hn(salt, k, i) + 0.03 * math.sin(i * 1.7 + phi * 2)  # noqa: E731
    rtube(T, tr, pts, [r * (1 + 0.45 * math.exp(-i * 0.8)) for i, r in enumerate(radii)], sd(T, 10), fn)
    T.trunk_data = (pts, radii)
    nf = rng.choice((5, 6))
    a0 = rng.uniform(0, TAU)
    for k in range(nf):
        fin(T, tr, a0 + k * TAU / nf + rng.uniform(-0.25, 0.25), R, T.p("fin_h"), T.p("fin_reach"), 0.75, 8, rng.uniform(-1.0, 1.0))
    # limbes en parasol
    tips = []
    nb = T.p("nb")
    az = rng.uniform(0, TAU)
    for k in range(nb):
        t = rng.uniform(0.8, 0.95)
        pos, tan, rad = sample(pts, radii, t)
        az += 2.4 + rng.uniform(-0.4, 0.4)
        e = math.radians(rng.uniform(74, 88))
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        L = T.p("reach")
        bp, br = limb(T, tr, pos, d, L, max(rad * 0.62, 0.5), 0.22, 5, 0.05, 0.08, 6, 0.05)
        tips.append((bp[-1], T.p("lobe")))
        sp, _r = sub_branch(T, tr, bp, br, L, 0.05, 4, (0.4, 0.55))
        tips.append((sp[-1], T.p("lobe") * 0.8))
    tips.append((pts[-1] + UP * 0.8, 5.0))
    branch_tip_lobes(T, tips, 1.0, 0.24)
    foliage(T, T.lobes, 5200, 1.7, "hand", 0.22, 0.25, 0.4, 0.14)
    dr = T.drng
    k = 1.0 if T.lod == 0 else 0.25
    for _ in range(int(70 * k) + 8):  # epines coniques du fut
        h = dr.uniform(0.04, 0.78)
        p, _, r = sample(pts, radii, h)
        a = dr.uniform(0, TAU)
        o = Vector((math.cos(a), math.sin(a), 0))
        cone(tr, p + o * r * 0.96, o + Vector((0, 0, 0.35)), dr.uniform(0.9, 1.5), 0.4, 3)
    for _ in range(int(9 * k) + 2):
        liana(T, dr.choice(T.lobes)[0] + Vector((dr.gauss(0, 2.5), dr.gauss(0, 2.5), -1.0)), dr.uniform(7, 14), 0.1, 3, 1.1)
    top_l = [lb for lb in T.lobes if True]
    for _ in range(int(16 * k) + 4):  # fleurs rouges
        c, rx, ry, rz = dr.choice(top_l)
        d = Vector((dr.gauss(0, 1), dr.gauss(0, 1), abs(dr.gauss(0, 1)) + 0.4)).normalized()
        flower(acc, c + Vector((d.x * rx, d.y * ry, d.z * rz)) * 1.03, d, 0.95, 5)


def build_lumiere(T):
    """Arbre-lumiere : fut spirale argente, trois brins entrelaces, branches en arcs retombants, fleurs et lucioles Glow."""
    s, rng, tr, A, B = T.spec, T.rng, T.parts["Trunk"], T.parts["Foliage_A"], T.parts["Foliage_B"]
    glow = T.parts["Glow"]
    R, H = T.p("R"), T.p("H")
    salt = T.salt
    n = 10
    a0, sw = rng.uniform(0, TAU), rng.uniform(1.2, 2.2)
    pts = []
    for i in range(n + 1):
        t = i / n
        pts.append(Vector((math.cos(a0 + 3.4 * t) * sw * t ** 1.3, math.sin(a0 + 3.4 * t) * sw * t ** 1.3, -0.6 + (H + 0.6) * t)))
    radii = [R * (1 + 0.55 * math.exp(-i * 0.7)) * (1 - 0.42 * (i / n)) for i in range(n + 1)]
    fn = lambda k, i, phi, t: 1 + 0.24 * math.cos(4 * phi - 7 * t) + 0.04 * hn(salt, k, i)  # noqa: E731
    rtube(T, tr, pts, radii, sd(T, 12), fn, tip=False)
    T.trunk_data = (pts, radii)
    root_flares(T, tr, R, 5, (1.0, 1.7), 0.4, (1.0, 1.6))
    base = pts[-1]
    nl = 3
    az0 = rng.uniform(0, TAU)
    tips, all_arch = [], []
    for k in range(nl):
        az = az0 + k * TAU / nl + rng.uniform(-0.3, 0.3)
        e = math.radians(rng.uniform(26, 42))
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        lp, lr = limb(T, tr, base, d, H * 0.55, R * 0.58, R * 0.22, 6, 0.09, 0.14, 7, 0.1)
        tips.append((lp[-1], 3.0))
        for j in range(4):
            pos, tan, rad = sample(lp, lr, 0.3 + 0.7 * (j + rng.uniform(0, 0.6)) / 4)
            baz = az + 2.4 * j + rng.uniform(-0.5, 0.5)
            be = math.radians(rng.uniform(50, 78))
            bd = Vector((math.sin(be) * math.cos(baz), math.sin(be) * math.sin(baz), math.cos(be)))
            L = T.p("reach")
            bp, br = limb(T, tr, pos, bd, L, max(rad * 0.55, 0.3), 0.1, 7, -0.2, 0.08, 5, 0.06)
            tips.append((bp[-1] - UP * 0.5, T.p("lobe")))
            if j % 2 == 0:
                p3, _, _ = sample(bp, br, 0.55)
                tips.append((p3, 1.9))
            all_arch.append((bp, br))
    T.lobes = []
    for p, lr in tips:
        T.lobes.append((p + UP * lr * 0.1, lr, lr * rng.uniform(0.92, 1.08), lr * 0.8))
    foliage(T, T.lobes, 5000, 1.1, "simple", 0.34, 0.6, 0.35, 0.18)
    dr = T.drng
    k = 1.0 if T.lod == 0 else 0.3
    for _ in range(int(26 * k) + 4):  # lanieres pendantes claires
        c, rx, ry, rz = dr.choice(T.lobes)
        a = dr.uniform(0, TAU)
        TR.strand(B, dr, c + Vector((math.cos(a) * rx * 0.9, math.sin(a) * ry * 0.9, -rz * 0.3)), dr.uniform(5.0, 10.0), 0.5)
    for _ in range(int(12 * k) + 3):  # lanternes : fil d'argent + goutte Glow
        c, rx, ry, rz = dr.choice(T.lobes)
        p = c + Vector((dr.gauss(0, rx * 0.5), dr.gauss(0, ry * 0.5), -rz * 0.7))
        ln = dr.uniform(1.6, 3.4)
        rtube(T, tr, [p, p - UP * ln * 0.5, p - UP * ln], [0.07, 0.06, 0.05], 3, tip=False)
        spindle(glow, p - UP * (ln + 1.2), (0, 0, 1), 1.8, 0.45, 5, 0.5)
    for _ in range(int(30 * k) + 4):  # fleurs lumineuses
        c, rx, ry, rz = dr.choice(T.lobes)
        d = Vector((dr.gauss(0, 1), dr.gauss(0, 1), abs(dr.gauss(0, 1)) + 0.2)).normalized()
        flower(glow, c + Vector((d.x * rx, d.y * ry, d.z * rz)) * 1.02, d, 1.6, 5)
    for _ in range(int(26 * k) + 3):  # lucioles
        c, rx, ry, rz = dr.choice(T.lobes)
        p = c + Vector((dr.gauss(0, rx * 1.1), dr.gauss(0, ry * 1.1), dr.uniform(-rz * 1.6, rz * 1.2)))
        spindle(glow, p, (0, 0, 1), 1.1, 0.42, 4, 0.5)


def build_petrifie(T):
    """Arbre petrifie : fut de pierre stratifie et fissure, cime et branches brisees en eclats, cristaux, gravats."""
    s, rng, tr, acc = T.spec, T.rng, T.parts["Trunk"], T.parts["Accent"]
    R, H = T.p("R"), T.p("H")
    salt = T.salt
    n = 18
    pts, radii = grow(rng, (0, 0, -0.6), Vector((rng.uniform(-1, 1) * 0.22, rng.uniform(-1, 1) * 0.22, 1)), H + 0.6, R, R * 0.62, n, 0.02, 0.09)
    sides = sd(T, 16)
    cracks = [(rng.randrange(sides), rng.uniform(0.4, 0.55), rng.uniform(0.04, 0.4), rng.uniform(0.5, 0.97)) for _ in range(5)]

    def fn(k, i, phi, t):
        f = 1 + 0.12 * hn(salt, k, i) + (0.09 if math.sin(i * 1.7 + 1.0) > 0.3 else -0.06)
        for ck, depth, z0, z1 in cracks:
            if k == ck and z0 < t < z1:
                f -= depth * math.sin(math.pi * (t - z0) / (z1 - z0)) ** 0.5
        return f

    rtube(T, tr, pts, [r * (1 + 0.5 * math.exp(-i * 0.8)) for i, r in enumerate(radii)], sides, fn)
    T.trunk_data = (pts, radii)
    root_flares(T, tr, R, 6, (1.3, 2.1), 0.5, (0.45, 0.8))
    top = pts[-1]
    for _ in range(6):  # cime brisee : eclats
        a = rng.uniform(0, TAU)
        rr = radii[-1] * rng.uniform(0.0, 0.7)
        splinter(tr, top + Vector((math.cos(a) * rr, math.sin(a) * rr, -0.5)), radii[-1] * rng.uniform(0.3, 0.5), rng.uniform(1.8, 5.0), rng, 0.6)
    stubs = []
    pos, tan, rad = sample(pts, radii, 0.52)  # grosse fourche cassee
    fa = rng.uniform(0, TAU)
    fd = Vector((math.sin(0.62) * math.cos(fa), math.sin(0.62) * math.sin(fa), math.cos(0.62)))
    fp, fr = limb(T, tr, pos, fd, H * 0.5, rad * 0.78, rad * 0.5, 6, 0.0, 0.1, 9, 0.12)
    for _ in range(5):
        splinter(tr, fp[-1] - (fp[-1] - fp[-2]).normalized() * 0.3, fr[-1] * rng.uniform(0.4, 0.8), rng.uniform(1.4, 3.4), rng, 0.6)
    stubs.append((fp[-1], (fp[-1] - fp[-2]).normalized()))
    nb = T.p("nb")
    az = rng.uniform(0, TAU)
    for k in range(nb):
        t = rng.uniform(0.3, 0.9)
        pos, tan, rad = sample(pts, radii, t)
        az += 2.4 + rng.uniform(-0.5, 0.5)
        e = math.radians(rng.uniform(55, 92))
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        L = T.p("reach") * (1.15 - 0.6 * t)
        bp, br = limb(T, tr, pos, d, L, max(rad * 0.62, 0.35), max(rad * 0.4, 0.3), 5, -0.03, 0.12, 6, 0.1)
        for _ in range(3):
            splinter(tr, bp[-1] - (bp[-1] - bp[-2]).normalized() * 0.3, br[-1] * rng.uniform(0.45, 0.8), rng.uniform(0.9, 2.2), rng, 0.5)
        stubs.append((bp[-1], (bp[-1] - bp[-2]).normalized()))
        if k % 2 == 0:  # fourche cassee
            sp, sr = sub_branch(T, tr, bp, br, L, -0.02, 5, (0.45, 0.65))
            splinter(tr, sp[-1], sr[-1] * 0.8, rng.uniform(0.8, 1.6), rng, 0.4)
    dr = T.drng
    k = 1.0 if T.lod == 0 else 0.35
    for _ in range(int(16 * k) + 2):  # plaques de pierre eclatee sur le fut
        p, _, r = sample(pts, radii, dr.uniform(0.08, 0.85))
        a = dr.uniform(0, TAU)
        rr = dr.uniform(0.6, 1.2)
        rock(tr, p + Vector((math.cos(a), math.sin(a), 0)) * r * 0.98, rr * 0.8, rr * 0.8, rr * 1.1, dr)
    for _ in range(int(16 * k) + 3):  # gravats a facettes
        a = dr.uniform(0, TAU)
        dist = R * dr.uniform(1.3, 3.6)
        rr = dr.uniform(0.5, 1.5)
        rock(tr, Vector((math.cos(a) * dist, math.sin(a) * dist, rr * 0.25)), rr, rr * dr.uniform(0.7, 1.1), rr * 0.6, dr)
    ang = dr.uniform(0, TAU)  # tronc tombe
    c0 = Vector((math.cos(ang) * R * 3.4, math.sin(ang) * R * 3.4, 0.9))
    dd = Vector((-math.sin(ang), math.cos(ang), 0.04)).normalized()
    ln = dr.uniform(4.5, 6.5)
    lg = [c0 + dd * ln * i / 3 for i in range(4)]
    rtube(T, tr, lg, [1.0, 0.95, 0.9, 0.8], sd(T, 8), lambda kk, i, phi, t: 1 + 0.12 * hn(salt, kk, i + 7), tip=True)
    for _ in range(3):
        splinter(tr, lg[0] - dd * 0.2, 0.55, dr.uniform(0.8, 1.6), dr, 0.4)
    for _ in range(int(18 * k) + 3):  # cristaux dans les fissures et sur les cassures
        if dr.random() < 0.6:
            h = dr.uniform(0.1, 0.8)
            p, _, r = sample(pts, radii, h)
            a = dr.uniform(0, TAU)
            o = Vector((math.cos(a), math.sin(a), 0))
            base = p + o * r * 0.95
            for _ in range(3):
                ax = (o * 1.0 + Vector((dr.gauss(0, 0.5), dr.gauss(0, 0.5), dr.uniform(0.0, 0.8)))).normalized()
                spindle(acc, base, ax, dr.uniform(0.9, 1.9), 0.26, 6 if T.lod == 0 else 4, 0.75)
        else:
            p, d = dr.choice(stubs)
            for _ in range(3):
                ax = (Vector((0, 0, 1)) + d * 0.3 + Vector((dr.gauss(0, 0.5), dr.gauss(0, 0.5), 0))).normalized()
                spindle(acc, p - d * 0.2, ax, dr.uniform(0.8, 1.7), 0.24, 6 if T.lod == 0 else 4, 0.75)


def build_bambou(T):
    """Bambou en touffe : chaumes segmentes (noeuds en collerette) arques vers l'exterieur, rameaux et feuilles lancees."""
    s, rng, tr, acc = T.spec, T.rng, T.parts["Trunk"], T.parts["Accent"]
    A, B, lr_ = T.parts["Foliage_A"], T.parts["Foliage_B"], T.lrng
    nc = T.p("culms")
    H = T.p("H")
    lod = T.lod
    tops = []
    for c in range(nc):
        rp, a = math.sqrt(rng.random()) * T.p("clump"), rng.uniform(0, TAU)
        out = Vector((math.cos(a), math.sin(a), 0))
        pos = Vector((out.x * rp, out.y * rp, -0.5))
        Hc = H * rng.uniform(0.62, 1.0)
        ni = max(6, int(Hc / 1.6))
        step = Hc / ni
        e = math.radians(rng.uniform(3, 12))
        d = (out * math.sin(e) + UP * math.cos(e)).normalized()
        bend = rng.uniform(0.45, 0.9)
        r0 = rng.uniform(0.2, 0.3)
        P, Rr, nodes = [pos.copy()], [r0 * 1.15], []
        for i in range(ni):
            t = (i + 1) / ni
            d = (d + out * bend * t * 0.28 + Vector((rng.gauss(0, 0.025), rng.gauss(0, 0.025), 0))).normalized()
            nxt = pos + d * step
            rad = r0 * (1 - 0.45 * t)
            if lod == 0:
                P += [pos + d * step * 0.12, pos + d * step * 0.6, pos + d * step * 0.92, nxt]
                Rr += [rad, rad * 0.93, rad, rad * 1.38]
            else:
                P.append(nxt)
                Rr.append(rad * 1.2)
            pos = nxt
            nodes.append((pos.copy(), d.copy(), t))
        rtube(T, tr, P, Rr, 5 if lod == 0 else 4, None)
        tops.append((pos.copy(), d.copy(), out))
        # rameaux et feuilles aux noeuds hauts
        lper = 5 if lod == 0 else 2
        lsz = 2.3 if lod == 0 else 3.1
        for (np_, nd, t) in nodes:
            if t < 0.58:
                continue
            for j in range(2):
                bd = (out * rng.uniform(0.3, 0.9) + Vector((rng.gauss(0, 0.6), rng.gauss(0, 0.6), 0.25))).normalized()
                ln = rng.uniform(1.3, 2.5) * (1.1 - 0.3 * t)
                tp = np_ + bd * ln
                if lod == 0:
                    rtube(T, tr, [np_, tp], [0.06, 0.035], 3, None)
                for q in range(lper):
                    v = rot_about(bd, UP, math.radians(lr_.uniform(-70, 70)))
                    v = (v + Vector((0, 0, lr_.uniform(-0.55, -0.1)))).normalized()
                    leaf_v(B if lr_.random() < 0.62 else A, tp, v, UP + Vector((lr_.gauss(0, 0.2), lr_.gauss(0, 0.2), 0)),
                           lsz * lr_.uniform(0.75, 1.15), 0.14, 0.1)
        # touffe sommitale
        for q in range(8 if lod == 0 else 3):
            v = rot_about(out + UP * 0.5, UP, math.radians(lr_.uniform(-150, 150)))
            v = (v * 0.8 + nd * 0.3 + Vector((0, 0, lr_.uniform(-0.5, 0.1)))).normalized()
            leaf_v(B if lr_.random() < 0.65 else A, pos, v, UP, (2.7 if lod == 0 else 3.7) * lr_.uniform(0.8, 1.15), 0.15, 0.1)
    T.trunk_data = None
    dr = T.drng
    for _ in range(4):  # jeunes pousses
        a = dr.uniform(0, TAU)
        rp = dr.uniform(0.4, T.p("clump") * 1.2)
        spindle(acc, Vector((math.cos(a) * rp, math.sin(a) * rp, -0.4)), UP + Vector((dr.gauss(0, 0.15), dr.gauss(0, 0.15), 0)), dr.uniform(2.2, 4.8), 0.3, 5, 0.3)


# ----------------------------------------------------------------------------------------------
# Catalogue
# ----------------------------------------------------------------------------------------------

SPECS = {
    "baobab": dict(builder=build_baobab, var=3, H=(11, 14), R=(3.5, 4.5), nb=(7, 9), reach=(9.0, 12.0),
                   trunk=(150, 124, 98), a=(86, 120, 50), b=(150, 180, 74), accent=dict(kind="fruit", rgb=(112, 86, 58)),
                   biomes=["savane", "desert_rocheux", "steppe", "oasis"],
                   notes="Fut en bouteille a lobes fusionnes, branches courtes en racines, gousses pendantes (Accent)."),
    "banian": dict(builder=build_banian, var=3, H=(9, 11), R=(2.2, 2.8), nb=(9, 11), reach=(12, 16), lobe=(3.8, 4.6),
                   trunk=(116, 92, 70), a=(30, 92, 52), b=(88, 160, 62), accent=dict(kind="fruit", rgb=(200, 90, 64)),
                   biomes=["jungle", "mangrove", "archipel_tropical", "foret_nuages"],
                   notes="Canopee plate tres large, racines aeriennes en piliers, lianes, figues (Accent)."),
    "ceiba": dict(builder=build_ceiba, var=3, H=(30, 38), R=(1.7, 2.1), nb=(6, 7), reach=(14, 19), lobe=(4.2, 5.2),
                  fin_h=(7, 11), fin_reach=(6.5, 9.0), trunk=(138, 118, 92), a=(30, 100, 52), b=(80, 164, 66),
                  accent=dict(kind="fleur", rgb=(222, 62, 92)), biomes=["jungle", "foret_nuages", "archipel_tropical"],
                  notes="Contreforts en voiles, fut epineux, couronne en parasol tres haute, lianes, fleurs rouges (Accent)."),
    "lumiere": dict(builder=build_lumiere, var=3, H=(16, 20), R=(1.2, 1.5), reach=(9, 12), lobe=(2.2, 2.7),
                    trunk=(212, 206, 228), a=(116, 188, 172), b=(212, 246, 230), accent=dict(kind="x", rgb=(255, 255, 255)),
                    glow=(255, 242, 156), biomes=["bois_feerique", "iles_flottantes", "foret_champignons"],
                    notes="Ecorce argentee en spirale, arcs retombants, lanternes, fleurs et lucioles en Glow."),
    "petrifie": dict(builder=build_petrifie, var=3, H=(14, 18), R=(2.4, 3.0), nb=(4, 5), reach=(6.5, 10.0),
                     trunk=(150, 138, 124), accent=dict(kind="x", rgb=(236, 170, 72)),
                     biomes=["foret_petrifiee", "plateau_foudroye", "terres_corrompues", "champ_bataille_ancien"],
                     notes="Pierre stratifiee et fissuree, cime et branches brisees, gravats, cristaux (Accent). Sans feuillage."),
    "bambou": dict(builder=build_bambou, var=3, H=(16, 22), culms=(10, 14), clump=(2.4, 3.0),
                   trunk=(132, 168, 66), a=(50, 128, 52), b=(120, 196, 72), accent=dict(kind="x", rgb=(214, 222, 140)),
                   biomes=["foret_bambous", "foret_nuages", "jungle"],
                   notes="Touffe de chaumes segmentes arques, rameaux et feuilles lancees, jeunes pousses (Accent)."),
}


def make_tree(sid, seed, lod=0):
    spec = SPECS[sid]
    T = Tree(sid, spec, seed)
    T.lod = lod
    T.salt = (zlib.crc32(f"{sid}-{seed}".encode()) % 997) * 0.371
    T.lrng = random.Random(f"{sid}-{seed}-leaf")
    T.drng = random.Random(f"{sid}-{seed}-deco")
    T.parts["Glow"] = Part("Glow", tuple(spec.get("glow", (255, 240, 150))))
    T.trunk_data = None
    T.lobes = []
    spec["builder"](T)
    return T


def dims(T):
    vs = [v.co for p in T.parts.values() for v in p.bm.verts]
    return [round(max(q[i] for q in vs) - min(q[i] for q in vs), 2) for i in range(3)]


def tri_report(T):
    tris = {k: p.tris() for k, p in T.parts.items() if not p.empty()}
    return {"total": sum(tris.values()), **tris}


# ----------------------------------------------------------------------------------------------
# Scene, export, rendu
# ----------------------------------------------------------------------------------------------


def opt(name, default=None):
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return a[a.index(name) + 1] if name in a else default


def flag(name):
    return name in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])


_orig_instantiate = TR.instantiate


def instantiate_glow(parts, name, loc=(0, 0, 0)):
    """Comme trees.instantiate, avec une emission sur Glow (apercu uniquement)."""
    root = _orig_instantiate(parts, name, loc)
    for ch in root.children:
        if ch.name.startswith("Glow"):
            bsdf = ch.data.materials[0].node_tree.nodes.get("Principled BSDF")
            if bsdf is not None:
                bsdf.inputs["Emission Color"].default_value = bsdf.inputs["Base Color"].default_value
                bsdf.inputs["Emission Strength"].default_value = 3.0
    return root


def export_model(parts, name):
    reset()
    TR.instantiate(parts, name)
    os.makedirs(OUT, exist_ok=True)
    export_glb(os.path.join(OUT, name + ".glb"))


def render_stitched(out, items):
    """Trois bandeaux (deux especes chacun, a l'echelle) empiles en une planche 1600 x 900."""
    import numpy as np
    rows = [("baobab", "petrifie"), ("bambou", "lumiere"), ("banian", "ceiba")]
    tmp = []
    for i, pair in enumerate(rows):
        sel = [it for it in items if it[1].rsplit("_", 1)[0] in pair]
        path = os.path.join(os.path.dirname(out), f"_tmp_arbres_c_{i}.png")
        TR.render_grid(path, sel, cols=len(sel), res=(1600, 300), samples=16)
        tmp.append(path)
    arrs = []
    for path in tmp:
        img = bpy.data.images.load(path)
        w, h = img.size
        a = np.empty(w * h * 4, dtype=np.float32)
        img.pixels.foreach_get(a)
        arrs.append(a.reshape(h, w, 4))
    full = np.concatenate(arrs[::-1], axis=0)
    h, w = full.shape[:2]
    res = bpy.data.images.new("planche", w, h)
    res.pixels.foreach_set(full.ravel())
    res.filepath_raw = out
    res.file_format = "PNG"
    res.save()
    for path in tmp:
        os.remove(path)


def main():
    t0 = time.time()
    only = set(opt("--only", "").split(",")) - {""} if opt("--only") else None
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(PREVIEW), exist_ok=True)
    modeles = []
    for sid, spec in SPECS.items():
        if only and sid not in only:
            continue
        for seed in range(1, spec["var"] + 1):
            name = f"Arbre_{sid}_{seed:02d}"
            T = make_tree(sid, seed, 0)
            tr = tri_report(T)
            assert tr["total"] <= MAX_MODEL, f"{name} : {tr['total']} triangles"
            for k, v in tr.items():
                assert k == "total" or v <= MAX_PIECE, f"{name}/{k} : {v} triangles"
            size = dims(T)
            colors = {k: list(p.rgb) for k, p in T.parts.items() if not p.empty()}
            export_model(T.parts, name)
            L = make_tree(sid, seed, 1)
            trl = tri_report(L)
            export_model(L.parts, name + "_LOD1")
            modeles.append({"nom": name, "fichier": name + ".glb", "lod_fichier": name + "_LOD1.glb", "espece": sid, "graine": seed,
                            "triangles": tr, "triangles_lod1": trl, "taille": size, "couleurs_defaut": colors,
                            "biomes": spec["biomes"], "notes": spec["notes"]})
            print(f"{name:24s} {tr['total']:6d} tris  LOD1 {trl['total']:5d} ({trl['total'] / tr['total']:.0%})  taille {size}  "
                  f"{ {k: v for k, v in tr.items() if k != 'total'} }", flush=True)
    # manifeste (fusion avec l'existant si --only)
    old = []
    if only and os.path.exists(MANIFEST):
        with open(MANIFEST, encoding="utf-8") as f:
            old = [m for m in json.load(f).get("modeles", []) if m["espece"] not in only]
    data = {"version": 1, "domaine": "arbres_c", "unite": "1 unite = 1 stud, pied en (0,0,0), Z haut dans Blender (GLB : Y haut)",
            "pieces": {"Trunk": "bois, pierre, chaumes, racines, epines", "Foliage_A": "feuillage sombre, lianes",
                       "Foliage_B": "feuillage clair", "Accent": "fruits, fleurs, gousses, cristaux, pousses",
                       "Glow": "lucioles, fleurs et lanternes lumineuses (futur Neon)"},
            "modeles": sorted(old + modeles, key=lambda m: m["nom"])}
    with open(MANIFEST, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    tmax = max(m["triangles"]["total"] for m in modeles)
    print(f"== {len(modeles)} modeles, triangles max {tmax}, {time.time() - t0:.0f} s", flush=True)
    if flag("--no-render"):
        return
    TR.instantiate = instantiate_glow
    items = []
    for m in sorted(modeles, key=lambda m: m["nom"]):
        T = make_tree(m["espece"], m["graine"], 0)
        items.append((T.parts, m["nom"].replace("Arbre_", "")))
    out = opt("--prev", PREVIEW)
    if flag("--fast") or only:
        TR.render_grid(out, items, cols=int(opt("--cols", 9)), res=(1600, 900), samples=16)
    else:
        render_stitched(out, items)
    print("apercu", opt("--prev", PREVIEW), f"{time.time() - t0:.0f} s", flush=True)


if __name__ == "__main__":
    main()
