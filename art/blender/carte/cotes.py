"""Decors des biomes cotiers, marecageux et fluviaux d'Orrevane (Blender 5.3, bpy), style Cote des Brisants.

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/cotes.py -- --fast
    bash tools/blender_run.sh art/blender/carte/cotes.py -- --only phare_tour_80,epave_sloop_30 --no-render
    bash tools/blender_run.sh art/blender/carte/cotes.py

Options : --only a,b  --no-render  --fast (detail reduit, rendu rapide)  --prev-out <png>  --cols N

Sortie : art/export/carte/cotes/<nom>.glb + <nom>_LOD1.glb + manifeste.json, art/preview/carte/cotes.png.
1 unite = 1 stud, Z haut, base a z = 0, emprise centree en (0, 0).

Pieces (une piece = un materiau uniforme, sans texture ni couleur de sommet, 6 au plus par modele) :
  batiments et mobilier : Wall, Roof, Wood, Stone, Trim (ferrures, cordages, bordures), Accent, Glow
  decors naturels      : Rock, RockB, Moss, Sand, Accent (ecume d'eau pour les cascades), Glow
  vegetation et bois mort : Trunk, Foliage_A, Foliage_B, Accent (compatibles avec les arbres)

Technique : lofts de sections (coques de navires par virures en relief, tours en assises d'appareil),
tubes a rayon variable (cordages, mats, roseaux), bois a planches et clous en relief, tuiles et bardeaux
en rangees, roches a facettes (icospheres bruitees et plans de coupe), strates et peau couvrante.
Graine par modele : random.Random("<nom>-1"). Meme graine = meme GLB.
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
OUT = os.path.join(ART, "export", "carte", "cotes")
PREVIEW = os.path.join(ART, "preview", "carte", "cotes.png")
TAU = math.tau
PI = math.pi
PART_TRI_LIMIT = 10000
MODEL_TRI_LIMIT = 20000
Z = Vector((0, 0, 1))

BASE = {
    "Wood": (122, 100, 76), "Stone": (138, 138, 134), "Wall": (222, 214, 196), "Roof": (72, 84, 100),
    "Trim": (58, 60, 66), "Accent": (190, 62, 48), "Glow": (255, 212, 120), "Glass": (150, 190, 210),
    "Rock": (112, 114, 116), "RockB": (84, 86, 92), "Moss": (82, 120, 58), "Sand": (216, 196, 152),
    "Trunk": (98, 82, 64), "Foliage_A": (58, 98, 46), "Foliage_B": (120, 160, 72),
}

BIOME_SLUGS = set("""prairie_vallonnee bocage_agricole foret_feuillus foret_coniferes vallee_fluviale marais_tempere
lande_bruyere falaises_calcaires taiga toundra glacier hauts_pics_enneiges foret_givree fjords desert_dunes
desert_rocheux canyons_mesas savane steppe oasis salines jungle mangrove foret_bambous archipel_tropical
foret_nuages volcan_actif plaine_cendres champs_geothermiques plateau_foudroye foret_petrifiee cote_rocheuse
plages_dunes_cotieres recifs lacs_altitude grottes_cristallines gouffres_profonds foret_champignons bois_feerique
iles_flottantes terres_corrompues champ_bataille_ancien""".split())

# ----------------------------------------------------------------------------------------------
# Outils numeriques
# ----------------------------------------------------------------------------------------------


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def fbm3(p, seed, octaves=3):
    o = Vector((seed * 17.3 + 0.37, seed * 5.1 + 0.11, seed * 9.7 + 0.53))
    s = tot = 0.0
    a = f = 1.0
    for _ in range(octaves):
        s += a * noise.noise(Vector(p) * f + o)
        tot += a
        a *= 0.5
        f *= 2.1
    return s / tot


def rotm(rx=0.0, ry=0.0, rz=0.0):
    return Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rx, 3, "X")


def basis(x, y, z):
    return Matrix((x, y, z)).transposed()


def frame_of(d, up=Z):
    """Matrice 3x3 dont la colonne X suit d, avec Z aussi proche que possible de up."""
    x = Vector(d).normalized()
    if abs(x.dot(up)) > 0.98:
        up = Vector((1, 0, 0)) if abs(x.x) < 0.9 else Vector((0, 1, 0))
    y = up.cross(x).normalized()
    zz = x.cross(y)
    return basis(x, y, zz)


def lerp(a, b, t):
    return a + (b - a) * t


def V(*a):
    return Vector(a)


# ----------------------------------------------------------------------------------------------
# Primitives (une piece = un mesh : toutes ecrivent dans une Part de trees.py)
# ----------------------------------------------------------------------------------------------

CUBE = [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]
CUBE_F = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]


def mkface(p, vs):
    try:
        return p.bm.faces.new(vs)
    except ValueError:
        return None


def box(p, c, s, rot=None, top=None, jit=0.0, rng=None):
    """Boite centree en c, dimensions s, rotation 3x3 rot. top = (sx, sy) : section haute reduite (tronc de pyramide)."""
    sx, sy, sz = s[0] / 2, s[1] / 2, s[2] / 2
    tx, ty = (top[0] / 2, top[1] / 2) if top else (sx, sy)
    R = rot if rot is not None else Matrix.Identity(3)
    c = Vector(c)
    vs = []
    for x, y, zz in CUBE:
        px, py = (sx, sy) if zz < 0 else (tx, ty)
        q = Vector((x * px, y * py, zz * sz))
        if jit:
            q += Vector((rng.uniform(-jit, jit) * px, rng.uniform(-jit, jit) * py, rng.uniform(-jit, jit) * sz))
        vs.append(p.v(c + R @ q))
    for f in CUBE_F:
        mkface(p, [vs[i] for i in f])


def beam(p, a, b, w, h, up=Z, top=None):
    """Poutre de a vers b, section w x h (h selon up)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    if d.length < 1e-6:
        return
    box(p, (a + b) / 2, (d.length, w, h), frame_of(d, up), top=top)


def oface(p, pts, away=None, toward=None):
    """Face orientee : sa normale s'eloigne du point away (ou va vers toward)."""
    vs = [Vector(q) for q in pts]
    n = Vector()
    for i in range(1, len(vs) - 1):
        n += (vs[i] - vs[0]).cross(vs[i + 1] - vs[0])
    if n.length < 1e-12:
        return None
    c = sum(vs, Vector()) / len(vs)
    if away is not None and (c - Vector(away)).dot(n) < 0:
        vs.reverse()
    elif toward is not None and (Vector(toward) - c).dot(n) < 0:
        vs.reverse()
    return mkface(p, [p.v(q) for q in vs])


def tube(p, a, b, r1, r2=None, sides=6, caps=True, rot0=0.0):
    """Tronc de cone de a vers b."""
    a, b = Vector(a), Vector(b)
    r2 = r1 if r2 is None else r2
    d = b - a
    if d.length < 1e-6:
        return
    axis = d.normalized()
    side = axis.orthogonal().normalized()
    other = axis.cross(side)
    rings = []
    for q, r in ((a, r1), (b, r2)):
        rings.append([p.v(q + (side * math.cos(rot0 + k / sides * TAU) + other * math.sin(rot0 + k / sides * TAU)) * r)
                      for k in range(sides)])
    for k in range(sides):
        j = (k + 1) % sides
        mkface(p, (rings[0][k], rings[0][j], rings[1][j], rings[1][k]))
    if caps:
        if r2 > 1e-4:
            mkface(p, rings[1])
        if r1 > 1e-4:
            mkface(p, list(reversed(rings[0])))


def cone(p, c, r, h, sides=6, axis=Z, base_cap=False):
    """Cone ou pyramide de centre de base c, hauteur h le long de axis."""
    axis = Vector(axis).normalized()
    c = Vector(c)
    side = axis.orthogonal().normalized()
    other = axis.cross(side)
    ring = [p.v(c + (side * math.cos(k / sides * TAU) + other * math.sin(k / sides * TAU)) * r) for k in range(sides)]
    ap = p.v(c + axis * h)
    for k in range(sides):
        mkface(p, (ring[k], ring[(k + 1) % sides], ap))
    if base_cap:
        mkface(p, list(reversed(ring)))


def ptube(p, pts, radii, sides=5, caps=True, closed=False, ref=None):
    """Tube a rayon variable le long d'une polyligne (cordages, mats tordus, branches, rails circulaires)."""
    pts = [Vector(q) for q in pts]
    n = len(pts)
    if n < 2:
        return
    if isinstance(radii, (int, float)):
        radii = [radii] * n
    tans = []
    for i in range(n):
        if closed:
            t = pts[(i + 1) % n] - pts[(i - 1) % n]
        else:
            t = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        tans.append(t.normalized() if t.length > 1e-9 else Vector((0, 0, 1)))
    side = (Vector(ref) if ref is not None else tans[0].orthogonal()).normalized()
    rings = []
    for i in range(n):
        t = tans[i]
        s2 = side - t * side.dot(t)
        side = s2.normalized() if s2.length > 1e-6 else t.orthogonal().normalized()
        other = t.cross(side)
        r = max(radii[i], 0.004)
        rings.append([p.v(pts[i] + (side * math.cos(k / sides * TAU) + other * math.sin(k / sides * TAU)) * r)
                      for k in range(sides)])
    m = n if closed else n - 1
    for i in range(m):
        i2 = (i + 1) % n
        for k in range(sides):
            j = (k + 1) % sides
            mkface(p, (rings[i][k], rings[i][j], rings[i2][j], rings[i2][k]))
    if caps and not closed:
        mkface(p, rings[-1])
        mkface(p, list(reversed(rings[0])))


def circle_pts(c, r, n, z=None, start=0.0, ang=None):
    c = Vector(c)
    return [Vector((c.x + math.cos(start + k / n * TAU) * (r if ang is None else r * ang(k / n * TAU)),
                    c.y + math.sin(start + k / n * TAU) * (r if ang is None else r * ang(k / n * TAU)),
                    c.z if z is None else z)) for k in range(n)]


def lathe(p, rows, sides, ang=None, c=(0, 0), closed_top=False):
    """Surface de revolution : rows = [(r, z)] du bas vers le haut (profil sens trigo exterieur) ;
    ang(th, z) multiplicateur du rayon. r < 1e-4 donne un sommet unique."""
    cx, cy = c
    rings = []
    for r, zz in rows:
        if r < 1e-4:
            rings.append([p.v((cx, cy, zz))])
            continue
        ring = []
        for k in range(sides):
            th = k / sides * TAU
            m = r * (ang(th, zz) if ang else 1.0)
            ring.append(p.v((cx + math.cos(th) * m, cy + math.sin(th) * m, zz)))
        rings.append(ring)
    for A, B in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            if len(A) == 1:
                mkface(p, (A[0], B[j], B[k]))
            elif len(B) == 1:
                mkface(p, (A[k], A[j], B[0]))
            else:
                mkface(p, (A[k], A[j], B[j], B[k]))
    return rings


def loft(p, sections, closed=True, cap0=True, cap1=True, away=None):
    """Loft de sections (listes de points de meme longueur). Anneaux trigo autour de la direction d'avance."""
    n = len(sections[0])
    rows = [[p.v(q) for q in s] for s in sections]
    m = n if closed else n - 1
    for A, B in zip(rows, rows[1:]):
        for k in range(m):
            j = (k + 1) % n
            mkface(p, (A[k], A[j], B[j], B[k]))
    if closed:
        for row, rev in ((rows[0], True), (rows[-1], False)):
            if (rev and not cap0) or (not rev and not cap1):
                continue
            ctr = p.v(sum((Vector(v.co) for v in row), Vector()) / n)
            for k in range(n):
                j = (k + 1) % n
                mkface(p, (ctr, row[j], row[k]) if rev else (ctr, row[k], row[j]))
    return rows


def grid(p, g, two=False, flip=False, skip=None):
    """Surface parametrique : g[i][j] = points. Quads (i,j)-(i,j+1)-(i+1,j+1)-(i+1,j)."""
    ni, nj = len(g), len(g[0])
    for i in range(ni - 1):
        for j in range(nj - 1):
            if skip and skip(i, j):
                continue
            q = [g[i][j], g[i][j + 1], g[i + 1][j + 1], g[i + 1][j]]
            if flip:
                q.reverse()
            mkface(p, [p.v(x) for x in q])
            if two:
                mkface(p, [p.v(x) for x in reversed(q)])


def nail(p, c, n=Z, r=0.07, h=0.07):
    cone(p, c, r, h, 4, n)


def rope_sag(a, b, drop, n=8):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / n) - Vector((0, 0, drop * 4 * (i / n) * (1 - i / n))) for i in range(n + 1)]


def rock(p, c, r, rng, sub=2, squash=1.0, rough=0.28, cuts=4, flat=None, seed=0, freq=1.6, rot=None, twist=0.0, nzs=0.7, ftop=None, dmin=0.6, dmax=0.84):
    """Roche a facettes : icosphere bruitee + plans de coupe. r = rayon ou (rx, ry, rz)."""
    if isinstance(r, (int, float)):
        r = (r, r, r * squash)
    tb = bmesh.new()
    g = bmesh.ops.create_icosphere(tb, subdivisions=sub, radius=1)
    off = Vector((seed * 1.7 + 0.3, seed * 3.1 + 0.7, seed * 0.9 + 0.1))
    planes = []
    for _ in range(cuts):
        n = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1) * nzs)).normalized()
        planes.append((n, rng.uniform(dmin, dmax)))
    c = Vector(c)
    for v in g["verts"]:
        d = v.co.normalized()
        k = 1 + noise.noise(d * freq + off) * rough
        q = d * k
        for n, dist in planes:
            s = q.dot(n)
            if s > dist:
                q = q - n * (s - dist)
        if flat is not None and q.z < -flat:
            q.z = -flat
        if ftop is not None and q.z > ftop:
            q.z = ftop
        q = Vector((q.x * r[0], q.y * r[1], q.z * r[2]))
        if rot is not None:
            q = rot @ q
        v.co = c + q
    emit(p, tb)


def emit(p, tb):
    m = {v: p.v(v.co) for v in tb.verts}
    for f in tb.faces:
        mkface(p, [m[v] for v in f.verts])
    tb.free()


def skin(src, dst, nz=0.45, lift=0.08, zmin=-1e9, zmax=1e9, keep=None, shrink=0.0, nzmax=2.0):
    """Copie dans dst (surface couvrante : mousse, sable) les faces de src tournees vers le haut."""
    src.bm.normal_update()
    out = []
    for f in src.bm.faces:
        if f.normal.z < nz or f.normal.z > nzmax:
            continue
        c = f.calc_center_median()
        if c.z < zmin or c.z > zmax:
            continue
        if keep and not keep(c):
            continue
        out.append(([v.co + f.normal * lift for v in f.verts], c))
    for pts, c in out:
        if shrink:
            pts = [c + (q - c) * (1 - shrink) for q in pts]
        mkface(dst, [dst.v(q) for q in pts])


def split_faces(src, dst, pred):
    """Deplace de src vers dst les faces pour lesquelles pred(centre, normale) est vrai."""
    src.bm.normal_update()
    sel = []
    for f in src.bm.faces:
        if pred(f.calc_center_median(), f.normal):
            sel.append(f)
    for f in sel:
        mkface(dst, [dst.v(v.co) for v in f.verts])
    if sel:
        bmesh.ops.delete(src.bm, geom=sel, context="FACES")


def displace(p, fn):
    """Deplace chaque sommet de la piece : fn(co, normale) -> nouveau co."""
    p.bm.normal_update()
    for v in p.bm.verts:
        v.co = fn(v.co.copy(), v.normal.copy())


# ----------------------------------------------------------------------------------------------
# Assemblage
# ----------------------------------------------------------------------------------------------


class Asm:
    def __init__(self, name, col=None):
        self.name = name
        self.col = dict(BASE)
        self.col.update(col or {})
        self.parts = {}

    def P(self, key):
        if key not in self.parts:
            self.parts[key] = Part(key, self.col[key])
        return self.parts[key]

    def xform(self, M, keys=None):
        for k, p in self.parts.items():
            if keys is None or k in keys:
                for v in p.bm.verts:
                    v.co = M @ v.co

    def bounds(self):
        pts = [v.co for p in self.parts.values() for v in p.bm.verts if True]
        xs, ys, zs = zip(*[(q.x, q.y, q.z) for q in pts])
        return min(xs), max(xs), min(ys), max(ys), min(zs), max(zs)


# ----------------------------------------------------------------------------------------------
# Composants communs : planches, toits, tonneaux, cordes
# ----------------------------------------------------------------------------------------------


def boards(pw, pn, x0, x1, y0, y1, zc, rng, bw=0.62, th=0.2, along="x", lmin=2.4, lmax=4.6, nails=True, warp=0.012,
           skipfn=None, gap=0.05, tone=None):
    """Plancher : rangees de planches (butees decalees), clous en relief a chaque bout. Retourne le nombre de planches."""
    n = 0
    if along == "x":
        lo, hi, a0, a1 = x0, x1, y0, y1
    else:
        lo, hi, a0, a1 = y0, y1, x0, x1
    rows = max(1, int(round((a1 - a0) / bw)))
    w = (a1 - a0) / rows
    for r in range(rows):
        a = a0 + (r + 0.5) * w
        pos = lo - rng.uniform(0, lmin * 0.8)
        while pos < hi - 0.05:
            ln = rng.uniform(lmin, lmax)
            s, e = max(pos, lo), min(pos + ln, hi)
            pos += ln + gap
            if e - s < 0.3:
                continue
            m = (s + e) / 2
            c = (m, a, zc) if along == "x" else (a, m, zc)
            if skipfn and skipfn(c):
                continue
            size = (e - s - gap, w - gap, th) if along == "x" else (w - gap, e - s - gap, th)
            zj = rng.uniform(-0.025, 0.025)
            box(pw, (c[0], c[1], c[2] + zj), size, rotm(rz=rng.uniform(-warp, warp)))
            n += 1
            if nails and pn is not None:
                for end in (s + 0.22, e - 0.22):
                    for off in (-w * 0.28, w * 0.28):
                        pc = (end, a + off, zc + th / 2 + zj) if along == "x" else (a + off, end, zc + th / 2 + zj)
                        nail(pn, (pc[0], pc[1], pc[2] - 0.01), Z, 0.065, 0.06)
    return n


def gable_roof(pr, ptrim, x0, x1, ym, half, ze, pitch, rng, oh=0.7, rows=7, cols=9, thick=0.16, gap=0.05, rake=0.5, tile_jit=0.02,
               ridge=True):
    """Toit a deux pans (faitage selon x) en rangees de tuiles ou bardeaux qui se chevauchent.
    pitch en radians ; half = demi-largeur du mur ; ze = hauteur de l'egout du mur."""
    cp, sp = math.cos(pitch), math.sin(pitch)
    run = half + oh
    Ls = run / cp
    xl0, xl1 = x0 - rake, x1 + rake
    cw = (xl1 - xl0) / cols
    for s in (-1, 1):
        base = Vector((0, ym + s * run, ze - oh * math.tan(pitch)))
        d = Vector((0, -s * cp, sp))
        R = rotm(rx=-s * pitch)
        for i in range(rows):
            t = (i + 0.5) / rows
            ln = Ls / rows * 1.22
            lift = 0.035 * (i % 2) + 0.012 * i / rows
            off = cw * 0.5 * (i % 2)
            for k in range(cols + (1 if i % 2 else 0)):
                cx = xl0 + (k + 0.5) * cw - off
                if cx - cw / 2 < xl0 - 0.01 and cx + cw / 2 < xl0 + cw * 0.3:
                    continue
                xa, xb = max(cx - cw / 2, xl0), min(cx + cw / 2, xl1)
                if xb - xa < 0.12:
                    continue
                c = base + d * (Ls * t) + Vector((0, 0, 0)) + (R @ Vector((0, 0, thick / 2 + lift)))
                c.x = (xa + xb) / 2
                zj = rng.uniform(-tile_jit, tile_jit)
                box(pr, c + R @ Vector((0, 0, zj)), (xb - xa - gap, ln, thick), R @ rotm(rz=rng.uniform(-0.01, 0.01)))
        if ridge:
            rc = Vector((0, ym + s * 0.18, ze + half * math.tan(pitch) + 0.05))
            box(ptrim, Vector(((xl0 + xl1) / 2, rc.y, rc.z + 0.12)), (xl1 - xl0 + 0.1, 0.5, 0.26), rotm(rx=-s * pitch * 0.3))
        # rives
        for xx in (xl0, xl1):
            c = base + d * (Ls / 2) + R @ Vector((0, 0, thick + 0.12))
            c.x = xx
            box(ptrim, c, (0.14, Ls * 1.02, 0.26), R)


def prism_yz(p, pts2, x0, x1):
    """Prisme : polygone (y, z) extrude de x0 a x1."""
    ring0 = [p.v((x0, y, zz)) for y, zz in pts2]
    ring1 = [p.v((x1, y, zz)) for y, zz in pts2]
    n = len(pts2)
    cy = sum(q[0] for q in pts2) / n
    cz = sum(q[1] for q in pts2) / n
    ctr = Vector(((x0 + x1) / 2, cy, cz))
    for k in range(n):
        j = (k + 1) % n
        oface(p, [ring0[k].co, ring0[j].co, ring1[j].co, ring1[k].co], away=ctr)
    oface(p, [v.co for v in ring0], away=ctr)
    oface(p, [v.co for v in ring1], away=ctr)
    for v in ring0 + ring1:
        p.bm.verts.remove(v)


def barrel(pw, ptrim, c, h=2.2, r=0.95, rng=None, sides=14, lying=None, lid=True):
    """Tonneau : douelles en relief (lathe), cerceaux (Trim), fond a planches. lying = rotation 3x3 eventuelle."""
    rows = [(0.0, 0.0), (r * 0.72, 0.0), (r * 0.84, h * 0.06), (r * 0.97, h * 0.28), (r, h * 0.5), (r * 0.97, h * 0.72),
            (r * 0.84, h * 0.94), (r * 0.72, h), (0.0, h)]
    tmp = Part("t", (0, 0, 0))
    ang = lambda th, zz: 1.0 - 0.022 * (int(th / TAU * sides + 0.5) % 2)  # noqa: E731
    lathe(tmp, rows, sides, ang)
    hoops = Part("h", (0, 0, 0))
    for fz, w in ((0.14, 0.09), (0.34, 0.1), (0.66, 0.1), (0.86, 0.09)):
        rr = r * (1 - 0.0 - ((abs(fz - 0.5) / 0.5) ** 2) * 0.13 + 0.03)
        lathe(hoops, [(rr - 0.02, h * fz - h * w), (rr + 0.06, h * fz - h * w * 0.7), (rr + 0.06, h * fz + h * w * 0.7),
                      (rr - 0.02, h * fz + h * w)], sides)
    # fond : 3 planches en relief
    top = Part("top", (0, 0, 0))
    for k in range(-2, 3):
        box(top, (k * r * 0.3, 0, h + 0.03), (r * 0.28, r * 1.5 * math.sqrt(max(0.1, 1 - (k * 0.32) ** 2)), 0.08))
    for src, dst in ((tmp, pw), (hoops, ptrim), (top, pw)):
        for f in src.bm.faces:
            q = [v.co.copy() for v in f.verts]
            pts = [Vector(c) + ((lying @ (x - Vector((0, 0, h / 2))) + Vector((0, 0, h / 2))) if lying is not None else x) for x in q]
            mkface(dst, [dst.v(x) for x in pts])
    for src in (tmp, hoops, top):
        src.bm.free()


def coil(p, c, r, turns, rr, sides=4, rng=None, z0=0.0):
    """Rouleau de cordage pose a plat."""
    pts = []
    n = turns * 12
    for i in range(n + 1):
        t = i / 12
        th = i / 12 * TAU
        rad = r * (1 - 0.34 * (i / max(n, 1)))
        pts.append(Vector((c[0] + math.cos(th) * rad, c[1] + math.sin(th) * rad, c[2] + z0 + rr * 1.6 * (i // 12))))
    ptube(p, pts, rr, sides)


def net(p, a, b, c, d, nu, nv, sag, r=0.035, rng=None, droop=0.0):
    """Filet : nappe de cordes entre 4 coins (a, b en haut ; c, d en bas), mailles en losange."""
    a, b, c, d = map(Vector, (a, b, c, d))

    def P(u, v):
        top = a.lerp(b, u)
        bot = d.lerp(c, u)
        q = top.lerp(bot, v)
        q.z -= sag * math.sin(u * PI) * (1 - v * 0.4)
        q.y += droop * math.sin(u * PI) * math.sin(v * PI)
        return q
    for i in range(nu + 1):
        ptube(p, [P(i / nu, j / nv) for j in range(nv + 1)], r, 3, caps=False)
    for j in range(nv + 1):
        ptube(p, [P(i / nu, j / nv) for i in range(nu + 1)], r, 3, caps=False)


def lbox(p, o, rot, lc, size, top=None):
    """Boite dans un repere local (origine o, rotation rot) : lc centre local, size dimensions locales."""
    box(p, Vector(o) + rot @ Vector(lc), size, rot, top=top)


def window(a, K, o, th, w=1.0, h=1.6, shutters=True, glow=True, sill=True, wood=False):
    """Fenetre sur un mur : o = point du mur (centre de la fenetre), th = angle de la normale sortante autour de Z."""
    R = rotm(rz=th)
    t = a.P(K["trim"])
    lbox(t, o, R, (0.06, 0, h / 2 + 0.07), (0.3, w + 0.3, 0.14))
    lbox(t, o, R, (0.06, 0, -h / 2 - 0.07), (0.3, w + 0.3, 0.14))
    for s in (-1, 1):
        lbox(t, o, R, (0.06, s * (w / 2 + 0.07), 0), (0.3, 0.14, h + 0.28))
    lbox(t, o, R, (0.12, 0, 0), (0.1, w, 0.08))
    lbox(t, o, R, (0.12, 0, 0), (0.1, 0.08, h))
    if glow and "glow" in K:
        lbox(a.P(K["glow"]), o, R, (-0.02, 0, 0), (0.12, w, h))
    if sill:
        lbox(a.P(K.get("sill", K["base"])), o, R, (0.2, 0, -h / 2 - 0.25), (0.6, w + 0.7, 0.16))
    if shutters:
        sp = a.P(K["door"])
        for s in (-1, 1):
            lbox(sp, o, R, (0.1, s * (w / 2 + w * 0.3 + 0.12), 0), (0.1, w * 0.6, h + 0.1))
            for fz in (-0.28, 0.28):
                lbox(t, o, R, (0.17, s * (w / 2 + w * 0.3 + 0.12), fz * h), (0.05, w * 0.6, 0.08))


def door(a, K, o, th, w=2.0, h=3.6, rng=None, arch=True, steps=True):
    R = rotm(rz=th)
    t = a.P(K["trim"])
    d = a.P(K["door"])
    n = 5
    for i in range(n):
        lbox(d, o, R, (0.0, -w / 2 + (i + 0.5) * w / n, h / 2), (0.16, w / n - 0.03, h - 0.06 * (i % 2)))
    for s in (-1, 1):
        lbox(t, o, R, (0.08, s * (w / 2 + 0.16), h / 2 + 0.1), (0.3, 0.32, h + 0.25))
    lbox(t, o, R, (0.08, 0, h + 0.2), (0.3, w + 0.8, 0.36))
    for fz in (0.22, 0.52, 0.8):
        lbox(t, o, R, (0.1, -0.1, h * fz), (0.05, w * 0.82, 0.12))
        lbox(t, o, R, (0.1, -w * 0.4, h * fz), (0.09, 0.2, 0.2))
    ring = [Vector((0.12, w * 0.3 + math.cos(k / 8 * TAU) * 0.13, h * 0.45 + math.sin(k / 8 * TAU) * 0.13)) for k in range(8)]
    ptube(t, [Vector(o) + R @ q for q in ring], 0.025, 4, closed=True)
    if steps:
        sp = a.P(K["base"])
        for i in range(3):
            lbox(sp, o, R, (0.45 + i * 0.55, 0, 0.14 - i * 0.0 + (2 - i) * 0.0 - 0.0 + 0.0 - (i * 0.0)), (1.0 - i * 0.0, w + 0.8 + (2 - i) * 0.5, 0.28))


def cottage(a, K, c, size, th, pitch, rng, base_h=1.4, chimney=True, rows=7, cols=9, win=2, door_on=True, oh=0.8):
    """Maison simple : socle, murs, toit a deux pans, cheminee, fenetres, porte. c = centre du socle (z = sol)."""
    w, d, h = size
    R = rotm(rz=th)
    c = Vector(c)
    base, wall = a.P(K["base"]), a.P(K["wall"])
    lbox(base, c, R, (0, 0, base_h / 2), (w + 0.5, d + 0.5, base_h))
    for i in range(int(w / 1.6)):                       # joints de pierre en relief sur le socle
        lbox(base, c, R, (-w / 2 + 0.8 + i * 1.6, -(d + 0.5) / 2 - 0.04, base_h * 0.5), (1.3, 0.1, base_h * 0.72))
    lbox(wall, c, R, (0, 0, base_h + h / 2), (w, d, h))
    for sx in (-1, 1):                                  # chaines d'angle
        for sy in (-1, 1):
            for i in range(int(h / 1.1)):
                ww = 0.75 if i % 2 else 0.55
                lbox(a.P(K["base"]), c, R, (sx * (w / 2), sy * (d / 2), base_h + 0.55 + i * 1.1), (ww, ww, 0.9))
    tmp = Asm("tmp")
    # toit : calcule dans le repere local puis tourne
    rp, tp = Part("rp", (0, 0, 0)), Part("tp", (0, 0, 0))
    gable_roof(rp, tp, -w / 2, w / 2, 0, d / 2, base_h + h, pitch, rng, oh=oh, rows=rows, cols=cols)
    gp = Part("gp", (0, 0, 0))
    rh = d / 2 * math.tan(pitch)
    for xx in (-w / 2, w / 2):
        prism_yz(gp, [(-d / 2, base_h + h), (d / 2, base_h + h), (0, base_h + h + rh)], xx - 0.18, xx + 0.18)
    for src, dst in ((rp, a.P(K["roof"])), (tp, a.P(K["trim"])), (gp, wall)):
        for f in src.bm.faces:
            mkface(dst, [dst.v(c + R @ v.co) for v in f.verts])
        src.bm.free()
    if chimney:
        lbox(a.P(K["base"]), c, R, (w * 0.28, d * 0.12, base_h + h + rh * 0.6), (1.5, 1.5, rh * 1.6 + 1.5), top=(1.3, 1.3))
        lbox(a.P(K["trim"]), c, R, (w * 0.28, d * 0.12, base_h + h + rh * 1.6 + 1.0), (1.9, 1.9, 0.3))
    # fenetres et porte sur la facade -y et le pignon +x
    ny = th - PI / 2
    if door_on:
        door(a, K, c + R @ Vector((-w * 0.2, -d / 2 - 0.02, base_h)), ny, w=1.7, h=3.0, rng=rng)
    for i in range(win):
        wx = w * (0.28 + 0.22 * i) if door_on else (-w * 0.25 + i * w * 0.5)
        window(a, K, c + R @ Vector((wx, -d / 2 - 0.02, base_h + h * 0.55)), ny, 1.1, 1.5)
    window(a, K, c + R @ Vector((w / 2 + 0.02, 0, base_h + h * 0.55)), th, 1.1, 1.5)
    return rh


def ring_rail(p, cx, cy, r, z, h, n=24, shape=None, post_r=0.085, rail_r=0.06, posts_every=1):
    for k in range(0, n, posts_every):
        th = k / n * TAU
        m = r * (shape(th) if shape else 1.0)
        x, y = cx + math.cos(th) * m, cy + math.sin(th) * m
        tube(p, (x, y, z), (x, y, z + h), post_r, post_r, 4)
    for hh in (h * 0.38, h):
        pts = []
        for k in range(n):
            th = k / n * TAU
            m = r * (shape(th) if shape else 1.0)
            pts.append(Vector((cx + math.cos(th) * m, cy + math.sin(th) * m, z + hh)))
        ptube(p, pts, rail_r, 4, closed=True)


def octa(th):
    return math.cos(PI / 8) / math.cos((th % (PI / 4)) - PI / 8)


def courses(a, partfn, rfn, z0, z1, ch, sides, rng, shape=None, groove=0.07, edge=0.04, jit=0.02, cxy=(0, 0)):
    """Fut en assises : chaque assise = bande bombee avec joints verticaux en creux, decalee d'une assise a l'autre."""
    z, ci = z0, 0
    while z < z1 - 0.05:
        zt = min(z + ch * rng.uniform(0.94, 1.06), z1)
        if z1 - zt < ch * 0.45:
            zt = z1
        zm = (z + zt) / 2
        p = partfn(z, ci)
        jl = [rng.uniform(-jit, jit) for _ in range(sides)]

        def ang(th, zz, ci=ci, zm=zm, jl=jl):
            k = int(round(th / TAU * sides)) % sides
            m = shape(th) if shape else 1.0
            if abs(zz - zm) < 1e-9:
                return m * (1 - edge * ((k + ci) % 2) + jl[k])
            return m
        lathe(p, [(rfn(z) - groove, z), (rfn(zm), zm), (rfn(zt) - groove, zt)], sides, ang, c=cxy)
        z, ci = zt, ci + 1
    return ci


def lantern(a, cx, cy, z, r, h, roof_h, Kp, nm=8, dome=True, lens=True):
    """Lanterne : socle, lentille Glow a anneaux, meneaux, toit (dome ou cone), boule et paratonnerre."""
    t, g, rf = a.P(Kp["trim"]), a.P("Glow"), a.P(Kp["roof"])
    lathe(t, [(r * 1.28, z), (r * 1.28, z + 0.45), (r * 1.1, z + 0.62), (r * 1.1, z + 0.95), (r * 1.04, z + 1.0)], 24, c=(cx, cy))
    zb = z + 0.95
    rows = [(r * 0.2, zb)]
    n = 16
    for i in range(n + 1):
        u = i / n
        rr = r * 0.78 * (1 + 0.07 * (1 if i % 2 else -1)) * (0.92 + 0.08 * math.sin(u * PI))
        rows.append((rr, zb + h * u))
    rows.append((r * 0.2, zb + h))
    lathe(g, rows, 20, c=(cx, cy))
    for k in range(nm):
        th = (k + 0.5) / nm * TAU
        x, y = cx + math.cos(th) * r, cy + math.sin(th) * r
        tube(t, (x, y, zb), (x, y, zb + h), 0.13, 0.13, 4)
    for hh in (0.0, h * 0.5, h):
        ptube(t, circle_pts((cx, cy), r, 24, zb + hh), 0.1, 4, closed=True)
    zt = zb + h
    lathe(t, [(r * 1.32, zt), (r * 1.32, zt + 0.25), (r * 1.15, zt + 0.5)], 24, c=(cx, cy))
    # toit
    rows = [(r * 1.5, zt + 0.2)]
    for i in range(1, 9):
        u = i / 8
        if dome:
            rows.append((r * 1.5 * math.cos(u * PI / 2 * 0.97) ** 0.9 + 0.001, zt + 0.2 + roof_h * math.sin(u * PI / 2 * 0.97) ** 1.2))
        else:
            rows.append((r * 1.5 * (1 - u) ** 0.95, zt + 0.2 + roof_h * u))
    rows[-1] = (0.0, rows[-1][1])
    lathe(rf, rows, 24, c=(cx, cy))
    for k in range(12):                             # nervures du toit
        th = k / 12 * TAU
        pts = [Vector((cx + math.cos(th) * rr * 1.04, cy + math.sin(th) * rr * 1.04, zz + 0.04)) for rr, zz in rows[:-1]]
        ptube(t, pts, 0.07, 4, caps=False)
    top = rows[-1][1]
    tube(t, (cx, cy, top - 0.1), (cx, cy, top + roof_h * 0.45 + 1.0), 0.07, 0.03, 4)
    rock_ball = [(0.001, top - 0.1), (r * 0.26, top + 0.1), (r * 0.3, top + 0.35), (r * 0.2, top + 0.6), (0.001, top + 0.7)]
    lathe(t, rock_ball, 10, c=(cx, cy))
    return top


def boulder_ring(a, key, cx, cy, r0, r1, n, rng, size=(1.4, 3.2), zsink=0.45, flat=0.5, sub=1):
    p = a.P(key)
    for k in range(n):
        th = k / n * TAU + rng.uniform(-0.2, 0.2)
        rr = rng.uniform(r0, r1)
        s = rng.uniform(*size)
        rock(p, (cx + math.cos(th) * rr, cy + math.sin(th) * rr, s * (0.55 - zsink)), (s * 1.15, s, s * 0.75), rng, sub=sub,
             cuts=4, flat=flat, seed=k + 3)


# ----------------------------------------------------------------------------------------------
# Phares
# ----------------------------------------------------------------------------------------------


def build_phare_trapu(a, rng, q):
    K = dict(wall="Wall", base="Stone", roof="Roof", trim="Trim", door="Accent", glow="Glow", sill="Stone")
    st, wl, ac, tr = a.P("Stone"), a.P("Wall"), a.P("Accent"), a.P("Trim")
    zg = 28.0
    rfn = lambda z: 7.4 - (z - 3.0) * (7.4 - 5.3) / (zg - 3.0)  # noqa: E731
    lathe(st, [(10.4, 0.0), (10.4, 1.2), (9.2, 2.0), (8.2, 3.2), (7.6, 3.2)], 28)
    lathe(st, [(8.6, 3.0), (8.6, 3.2), (7.7, 3.2)], 28)
    courses(a, lambda z, ci: st if z < 13 else (ac if 24.4 <= z < 27 else wl), rfn, 3.0, zg, 1.25, 24, rng, groove=0.07, edge=0.05)
    # bandeau en pierre sous la galerie
    lathe(st, [(rfn(zg) + 0.2, zg - 0.9), (rfn(zg) + 0.8, zg - 0.9), (rfn(zg) + 0.8, zg - 0.45), (rfn(zg) + 1.3, zg - 0.2)], 24)
    # galerie
    lathe(tr, [(rfn(zg) - 0.1, zg - 0.3), (rfn(zg) + 2.3, zg - 0.3), (rfn(zg) + 2.3, zg), (rfn(zg) - 0.1, zg)], 28)
    for k in range(20):
        th = k / 20 * TAU
        x, y = math.cos(th) * (rfn(zg) + 1.0), math.sin(th) * (rfn(zg) + 1.0)
        box(st, (x, y, zg - 0.9), (1.5, 0.5, 1.2), rotm(rz=th), top=(0.9, 0.5))
    ring_rail(tr, 0, 0, rfn(zg) + 2.1, zg, 1.5, n=24)
    top = lantern(a, 0, 0, zg, 3.0, 4.6, 4.8, K, dome=False)
    # porte et fenetres
    door(a, K, V(0, -rfn(1.0) - 0.15, 3.2), -PI / 2, w=2.0, h=3.9, rng=rng)
    for i, zz in enumerate((9.0, 14.5, 19.5, 24.0)):
        th = -PI / 2 + (i + 1) * 1.4
        r = rfn(zz) + 0.05
        o = V(math.cos(th) * r, math.sin(th) * r, zz)
        R = rotm(rz=th)
        lbox(tr, o, R, (0.05, 0, 0), (0.3, 0.75, 2.2))
        lbox(a.P("Stone"), o, R, (0.12, 0, -1.25), (0.7, 1.3, 0.2))
        lbox(a.P("Stone"), o, R, (0.12, 0, 1.25), (0.5, 1.2, 0.3))
    # bande d'appareil : chainage de pierre blanche
    boulder_ring(a, "Stone", 0, 0, 10.5, 13.5, 11, rng, (1.4, 3.0))
    # maison du gardien
    cottage(a, K, V(15.5, 0.5, 0), (11, 8, 5.5), 0.0, 0.55, rng, base_h=1.2, rows=int(6 * q + 1), cols=8)
    # mur de cour bas reliant la maison au phare
    for i in range(7):
        box(st, (9.6 + i * 0.1, -4.3 + i * 1.4 * 0.0 - 0.0, 0.0 + 1.0), (0.1, 0.1, 0.1))
    return top


def build_phare_tour(a, rng, q):
    K = dict(wall="Wall", base="Stone", roof="Roof", trim="Trim", door="Accent", glow="Glow", sill="Stone")
    st, wl, ac, tr = a.P("Stone"), a.P("Wall"), a.P("Accent"), a.P("Trim")
    z0, zg = 4.5, 62.0
    rfn = lambda z: 6.4 - (z - z0) * (6.4 - 4.0) / (zg - z0)  # noqa: E731
    lathe(st, [(11.0, 0.0), (11.0, 1.4), (9.6, 2.4), (8.0, 4.5), (7.0, 4.5)], 32, ang=lambda th, zz: octa(th))
    cnt = {}

    def pick(z, ci):
        band = int((z - z0) // 7.6)
        return ac if band % 2 == 0 else wl
    courses(a, pick, rfn, z0, zg, 1.3, 32, rng, shape=octa, groove=0.06, edge=0.035, jit=0.015)
    # contreforts
    for k in range(4):
        th = k * PI / 2 + PI / 8
        R = rotm(rz=th)
        lbox(st, V(0, 0, 0), R, (8.4, 0, 4.0), (2.6, 2.4, 8.0), top=(1.2, 1.6))
    # galerie de service a mi-hauteur
    zs = 38.0
    for (zz, rr) in ((zs, rfn(zs)), (zg, rfn(zg))):
        lathe(tr, [(rr - 0.1, zz - 0.3), (rr + 2.2, zz - 0.3), (rr + 2.2, zz), (rr - 0.1, zz)], 32, ang=lambda th, zz: octa(th))
        for k in range(16):
            th = k / 16 * TAU
            m = (rr + 0.9) * octa(th)
            box(st, (math.cos(th) * m, math.sin(th) * m, zz - 0.85), (1.4, 0.5, 1.1), rotm(rz=th), top=(0.9, 0.5))
        ring_rail(tr, 0, 0, rr + 2.05, zz, 1.45, n=32, shape=octa, posts_every=2)
    top = lantern(a, 0, 0, zg, 3.1, 5.6, 4.8, K, dome=True)
    # porte, fenetres
    door(a, K, V(0, -rfn(5.0) * octa(-PI / 2) * 0.93 - 0.1, 4.6), -PI / 2, w=2.2, h=4.0, rng=rng)
    nwin = 0
    for zz in (13.0, 19.0, 25.0, 31.0, 44.0, 50.0, 56.0):
        th = PI / 8 + (nwin % 8) * PI / 4 + 0.0
        nwin += 3
        rr = rfn(zz) * math.cos(PI / 8) + 0.02
        o = V(math.cos(th) * rr, math.sin(th) * rr, zz)
        window(a, K, o, th, 0.9, 1.9, shutters=False, glow=True)
    # maison du gardien et passage couvert
    cottage(a, K, V(0.5, -15.0, 0), (13, 8.5, 5.8), 0.0, 0.58, rng, base_h=1.3, rows=int(6 * q + 1), cols=9, door_on=False, win=3)
    box(wl, (0, -9.2, 3.2), (4.0, 6.4, 5.2))
    gable = Part("g", (0, 0, 0))
    box(tr, (0, -9.2, 6.0), (4.8, 6.8, 0.3))
    boulder_ring(a, "Stone", 0, 0, 12.0, 16.0, 12, rng, (1.6, 3.6))
    return top


def build_phare_fer(a, rng, q):
    K = dict(wall="Wall", base="Stone", roof="Roof", trim="Trim", door="Accent", glow="Glow", sill="Stone")
    st, wl, ac, tr = a.P("Stone"), a.P("Wall"), a.P("Accent"), a.P("Trim")
    zg, nb, nl = 97.0, 8, 8
    rl = lambda z: 11.0 - (z / zg) * (11.0 - 4.6)  # noqa: E731
    lathe(st, [(15.5, 0.0), (15.5, 2.0), (14.0, 3.0), (6.0, 3.0)], 8, ang=lambda th, zz: octa(th))
    for k in range(nl):
        th = k / nl * TAU + PI / 8
        R = rotm(rz=th)
        lbox(st, V(0, 0, 0), R, (rl(0) + 0.2, 0, 3.8), (3.2, 3.2, 1.8), top=(2.4, 2.4))
        for dy in (-0.9, 0.9):
            for dx in (-0.9, 0.9):
                lbox(tr, V(0, 0, 0), R, (rl(0) + dx * 0.0 + 0.2 + dx, dy, 4.9), (0.28, 0.28, 0.5))
    pts_at = lambda z: [V(math.cos(k / nl * TAU + PI / 8) * rl(z) / math.cos(PI / 8) * 1.0, math.sin(k / nl * TAU + PI / 8) * rl(z) / math.cos(PI / 8), z) for k in range(nl)]  # noqa: E731
    zs = [4.7 + i * (zg - 4.7) / nb for i in range(nb + 1)]
    for k in range(nl):
        pts = []
        rads = []
        for z in [4.7 + i * (zg - 4.7) / 16 for i in range(17)]:
            pts.append(pts_at(z)[k])
            rads.append(0.62 - 0.27 * z / zg)
        ptube(tr, pts, rads, 5)
    for z in zs:
        pz = pts_at(z)
        ptube(tr, pz, 0.3 - 0.1 * z / zg, 4, closed=True)
    for i in range(nb):
        p0, p1 = pts_at(zs[i]), pts_at(zs[i + 1])
        for k in range(nl):
            k2 = (k + 1) % nl
            ptube(tr, [p0[k], p1[k2]], 0.17, 4)
            ptube(tr, [p0[k2], p1[k]], 0.17, 4)
        # plateformes (rayons) un niveau sur deux
        if i % 2 == 0:
            for k in range(nl):
                beam(tr, V(0, 0, zs[i]), p0[k], 0.3, 0.3)
            for k in range(nl):
                th = k / nl * TAU
                pass
    # colonne centrale (escalier)
    rc = 2.4
    courses(a, lambda z, ci: ac if (z > 88) else wl, lambda z: rc - 0.4 * z / zg, 3.0, zg, 3.0, 20, rng, groove=0.05, edge=0.02)
    for i in range(14):                                # fenetres de l'escalier
        zz = 8 + i * 6.3
        th = (i * 2.1) % TAU
        r = rc - 0.4 * zz / zg + 0.03
        R = rotm(rz=th)
        lbox(tr, V(math.cos(th) * r, math.sin(th) * r, zz), R, (0.05, 0, 0), (0.3, 0.6, 1.5))
    # escalier en colimacon exterieur (limon)
    spiral = []
    for i in range(0, 61):
        u = i / 60
        th = u * TAU * 5.2
        spiral.append(V(math.cos(th) * (rc + 0.9 - 0.2 * u * 2), math.sin(th) * (rc + 0.9 - 0.2 * u * 2), 4.0 + u * (zg - 6.0)))
    ptube(tr, spiral, 0.22, 4, caps=False)
    for i in range(0, 61, 2):
        c = spiral[i]
        box(tr, c, (1.4, 0.55, 0.12), rotm(rz=math.atan2(c.y, c.x)))
    # galerie, lanterne
    rr = 7.6
    lathe(tr, [(rr - 0.2, zg - 0.4), (rr + 1.5, zg - 0.4), (rr + 1.5, zg), (rr - 0.2, zg)], 24)
    for k in range(24):
        th = k / 24 * TAU
        tube(tr, (math.cos(th) * 6.2, math.sin(th) * 6.2, zg - 0.4), (math.cos(th) * 7.3, math.sin(th) * 7.3, zg - 2.4), 0.14, 0.14, 4)
    ring_rail(tr, 0, 0, rr + 1.3, zg, 1.5, n=24)
    top = lantern(a, 0, 0, zg, 3.6, 7.0, 5.6, K, dome=True)
    lathe(ac, [(3.2, zg - 0.0), (3.2, zg + 0.9)], 20)
    # abri du gardien au pied
    cottage(a, K, V(13.0, -14.0, 0), (9, 7, 4.6), 0.4, 0.5, rng, base_h=1.1, rows=int(5 * q + 1), cols=7, win=1)
    return top


# ----------------------------------------------------------------------------------------------
# Coques de navires (lofting de sections, virures en relief, couples) : epaves, barques
# ----------------------------------------------------------------------------------------------


class Hull:
    """Coque : stations t (0 poupe, 1 proue) x parametre u (0 quille, 1 plat-bord), cote side = -1 / +1.
    x = (t - 0.5) L ; y = largeur ; z = hauteur. Section en U (bouchain arrondi)."""

    def __init__(s, L, B, D, N, R, rise_bow=0.5, rise_st=0.3, kbow=0.45, kst=0.2, tr=0.55, th=0.12):
        s.L, s.B, s.D, s.N, s.R, s.rb, s.rs, s.kb, s.ks, s.tr, s.th = L, B, D, N, R, rise_bow, rise_st, kbow, kst, tr, th
        s.cache = {}

    def hb(s, t):
        u = 2 * t - 1
        if u >= 0:
            w = (1 - u ** 2.3) ** 0.6
        else:
            w = s.tr + (1 - s.tr) * (1 - (-u) ** 2.2) ** 0.6
        return max(s.B / 2 * w, s.B * 0.02)

    def zg(s, t):
        return s.D * (1 + s.rs * (1 - t) ** 2.0 + s.rb * t ** 2.4)

    def zk(s, t):
        u = 2 * t - 1
        return s.D * (s.kb * max(0.0, u) ** 3 + s.ks * max(0.0, -u) ** 3)

    def raw(s, t, u, side):
        phi = u * PI / 2
        zk, zg = s.zk(t), s.zg(t)
        return Vector(((t - 0.5) * s.L, side * s.hb(t) * math.sin(phi) ** 0.9, zk + (zg - zk) * (1 - math.cos(phi))))

    def pt(s, t, u, side, off=0.0):
        key = (round(t, 5), round(u, 5), side, round(off, 4))
        if key in s.cache:
            return s.cache[key]
        P = s.raw(t, u, side)
        if off != 0.0:
            e = 2e-3
            du = s.raw(t, min(u + e, 1), side) - s.raw(t, max(u - e, 0), side)
            dt = s.raw(min(t + e, 1), u, side) - s.raw(max(t - e, 0), u, side)
            n = dt.cross(du)
            if n.length < 1e-9:
                n = Vector((0, side, 0))
            n.normalize()
            if (P - s.center(t)).dot(n) < 0:
                n = -n
            P = P + n * off
        s.cache[key] = P
        return P

    def center(s, t):
        return Vector(((t - 0.5) * s.L, 0, s.zk(t) + (s.zg(t) - s.zk(t)) * 0.62))

    def width_at(s, t, z):
        zk, zg = s.zk(t), s.zg(t)
        if z <= zk:
            return 0.0
        if z >= zg:
            return s.hb(t)
        lo, hi = 0.0, 1.0
        for _ in range(18):
            mid = (lo + hi) / 2
            if s.raw(t, mid, 1).z < z:
                lo = mid
            else:
                hi = mid
        return s.raw(t, (lo + hi) / 2, 1).y


def hull_build(a, H, rng, brk=None, ribs=2, rib_keep=1.0, nails=True, clinker=True, deck=None, transom=True, seed=1):
    """Construit la coque dans a (Wood, Trim). brk = (lo, hi, bite) : hauteur de rupture des virures en fraction de u."""
    wd, tr = a.P("Wood"), a.P("Trim")
    N, R, th = H.N, H.R, H.th
    ubk = {-1: [], 1: []}
    for side in (-1, 1):
        for i in range(N):
            if brk is None:
                ubk[side].append(1.0)
                continue
            lo, hi, bite = brk
            t = (i + 0.5) / N
            v = lo + (hi - lo) * (0.5 + 0.5 * fbm3((t * 3.1, side * 2.0, 0.5), seed + 4))
            if bite:
                tc, wd_, dep = bite[0] * (1 if side == bite[3] else 0.0) + (-9 if side != bite[3] else 0.0), bite[1], bite[2]
                v = min(v, 1 - dep * smooth(wd_, 0.0, abs(t - bite[0])) if side == bite[3] else v)
            ubk[side].append(max(0.12, min(1.0, v)))
    ti = th * 0.5
    for side in (-1, 1):
        for i in range(N):
            t0, t1, tm = i / N, (i + 1) / N, (i + 0.5) / N
            for j in range(R):
                ua, ub = j / R + (0.014 if j else 0.0), (j + 1) / R
                if ub > ubk[side][i] + 1e-6:
                    continue
                # outer plank
                o = [H.pt(t0, ua, side, th), H.pt(t1, ua, side, th), H.pt(t1, ub, side, th), H.pt(t0, ub, side, th)]
                ctr = H.center(tm)
                oface(wd, o, away=ctr)
                pc = H.pt(tm, (ua + ub) / 2, side, th)
                b0 = [H.pt(t0, ua, side, 0), H.pt(t1, ua, side, 0), H.pt(t1, ua, side, th), H.pt(t0, ua, side, th)]
                oface(wd, b0, away=pc)
                top = j == R - 1 or (j + 1) / R + 1e-6 > ubk[side][i] + 1e-9 or (j + 2) / R > ubk[side][i] + 1e-6
                if top:
                    b1 = [H.pt(t0, ub, side, th), H.pt(t1, ub, side, th), H.pt(t1, ub, side, -ti), H.pt(t0, ub, side, -ti)]
                    oface(wd, b1, away=pc)
                # inner skin
                inn = [H.pt(t0, j / R, side, -ti), H.pt(t1, j / R, side, -ti), H.pt(t1, ub, side, -ti), H.pt(t0, j / R, side, -ti) * 0 + H.pt(t0, ub, side, -ti)]
                oface(wd, inn, toward=ctr)
                # extremites de virures : clous et petits joints verticaux
                if nails and i % 2 == 0 and j % 1 == 0:
                    pn = H.pt(t0, (ua + ub) / 2, side, th)
                    nrm = (pn - ctr).normalized()
                    for du in (-0.28, 0.28):
                        pq = H.pt(t0 + 0.002, ua + (ub - ua) * (0.5 + du), side, th)
                        cone(tr, pq, 0.06, 0.07, 4, (pq - ctr).normalized())
                if i % 3 == 1 and rng.random() < 0.8:       # joint de bout (lisse) en relief
                    pq = H.pt(t1, (ua + ub) / 2, side, th)
                    nrm = (pq - ctr).normalized()
                    box(wd, pq + nrm * 0.015, (0.05, 0.05, (ub - ua) * H.D * 1.1), frame_of(nrm))
    # quille, etrave et etambot
    ptube(wd, [H.pt(i / N, 0.0, 1, th * 1.4) for i in range(N + 1)], H.D * 0.07 + 0.12, 4)
    ptube(wd, [H.pt(1.0, k / 8, 1, 0.0) + Vector((0.12, 0, 0)) for k in range(9)], H.D * 0.06 + 0.12, 4)
    # couples (membrures) apparentes au-dessus de la rupture
    cnt = 0
    for i in range(1, N, ribs):
        ub = min(1.0, max(ubk[-1][i - 1], ubk[1][i - 1], ubk[-1][min(i, N - 1)], ubk[1][min(i, N - 1)]) + 0.18)
        if rng.random() > rib_keep:
            ub = max(0.2, ub - rng.uniform(0.25, 0.5))
        t = i / N
        rr = 0.12 + H.D * 0.022
        pts = []
        for k in range(10, -1, -1):
            pts.append(H.pt(t, ub * k / 10, -1, -ti))
        for k in range(1, 11):
            pts.append(H.pt(t, ub * k / 10, 1, -ti))
        ptube(wd, pts, rr, 4, ref=Vector((1, 0, 0)))
        cnt += 1
    # tableau arriere (virures horizontales)
    if transom:
        for j in range(R):
            ua, ub = j / R + 0.01, (j + 1) / R
            pL0, pR0, pL1, pR1 = H.pt(0, ua, -1, th), H.pt(0, ua, 1, th), H.pt(0, ub, -1, th), H.pt(0, ub, 1, th)
            ref = H.center(0.3)
            if ub <= min(ubk[-1][0], ubk[1][0]) + 1e-6:
                for q in (ua, ub):
                    pass
                oface(wd, [pL0 - Vector((th, 0, 0)), pR0 - Vector((th, 0, 0)), pR1 - Vector((th, 0, 0)), pL1 - Vector((th, 0, 0))], away=ref)
                for pp in (pL0, pR0):
                    cone(tr, pp * 0.5 + (pL1 if pp is pL0 else pR1) * 0.5 - Vector((th, 0, 0)), 0.06, 0.07, 4, (-1, 0, 0))
    return ubk


def deck_build(a, H, rng, zd, t0, t1, keep=None, plank_w=0.7, th=0.16):
    wd, tr = a.P("Wood"), a.P("Trim")
    x0, x1 = (t0 - 0.5) * H.L, (t1 - 0.5) * H.L
    n = int((x1 - x0) / plank_w)
    for k in range(n):
        x = x0 + (k + 0.5) * plank_w
        t = x / H.L + 0.5
        if keep and not keep(t, x):
            continue
        yw = H.width_at(t, zd - 0.2) * 0.97
        if yw < 0.3:
            continue
        # deux planches par rangee si large
        parts_ = 2 if yw > 4 else 1
        L1 = yw * 2 / parts_
        for q in range(parts_):
            yc = -yw + L1 * (q + 0.5) + rng.uniform(-0.04, 0.04)
            box(wd, (x, yc, zd), (plank_w - 0.06, L1 - 0.05, th), rotm(rz=rng.uniform(-0.01, 0.01)))
            for sy in (-1, 1):
                nail(tr, (x, yc + sy * (L1 / 2 - 0.25), zd + th / 2 - 0.01), Z, 0.06, 0.06)
        if k % 3 == 0:
            box(wd, (x, 0, zd - 0.28), (0.35, yw * 2, 0.3))          # barrot


def sail(a, p0, p1, down, hs, rng, belly=0.6, tear=0.5, ni=9, nj=12, fold=0.12, seed=3, nrm=None):
    """Voile en lambeaux : nappe pendue a une vergue p0-p1, bord inferieur dechire, deux faces."""
    ac, tr = a.P("Accent"), a.P("Trim")
    p0, p1, down = Vector(p0), Vector(p1), Vector(down).normalized()
    nrm = Vector(nrm) if nrm is not None else (p1 - p0).cross(down).normalized()
    g = []
    for i in range(ni + 1):
        row = []
        for j in range(nj + 1):
            u, v = j / nj, i / ni
            q = p0.lerp(p1, u) + down * hs * v * (1 - 0.12 * math.sin(u * PI))
            q += nrm * (belly * math.sin(u * PI) * math.sin(v * PI * 0.9) + fold * math.sin(u * 17 + seed) * v)
            row.append(q)
        g.append(row)
    cut = []
    for j in range(nj):
        c = 0.0
        if rng.random() < tear:
            c = rng.uniform(0.15, 0.6)
        cut.append(c)
    grid(ac, g, two=True, skip=lambda i, j: (i / ni) > 1 - cut[j] + 0.0001 and i > 0)
    # ralingues et rabans de ris
    for i in (0, ni):
        pass
    ptube(tr, [g[0][j] for j in range(nj + 1)], 0.07, 4, caps=False)
    for j in (0, nj, nj // 3, 2 * nj // 3):
        ptube(tr, [g[i][j] for i in range(int(ni * (1 - cut[min(j, nj - 1)] * 0.9)) + 1)], 0.05, 3, caps=False)
    for k in range(4):                                                 # rabans pendants
        j = rng.randint(1, nj - 1)
        a0 = g[1][j]
        ptube(tr, [a0, a0 + down * rng.uniform(1.0, 3.0) + nrm * 0.3, a0 + down * rng.uniform(2.0, 4.0) + nrm * 0.7], 0.04, 3)


def mast(a, base, h, r, brk_h, lean, rng, rings=3, splinters=True):
    """Mat de bois a section variable, fut brise a brk_h, echarde, avec frettes de fer."""
    wd, tr = a.P("Wood"), a.P("Trim")
    base = Vector(base)
    pts, rad = [], []
    n = 8
    for i in range(n + 1):
        u = i / n
        pts.append(base + Vector((lean[0] * u * u * brk_h, lean[1] * u * u * brk_h, brk_h * u)))
        rad.append(r * (1 - 0.35 * u * brk_h / h))
    ptube(wd, pts, rad, 8, caps=False)
    for k in range(1, rings + 1):
        i = int(n * k / (rings + 1))
        ptube(tr, circle_pts(pts[i], rad[i] * 1.08, 10, pts[i].z), 0.07, 4, closed=True)
    top = pts[-1]
    if splinters:
        for k in range(5):
            th = k / 5 * TAU + rng.uniform(-0.3, 0.3)
            ln = rng.uniform(0.7, 2.6) * r * 2
            p0 = top + Vector((math.cos(th) * rad[-1] * 0.6, math.sin(th) * rad[-1] * 0.6, -rng.uniform(0.0, 0.8)))
            tube(wd, p0, p0 + Vector((math.cos(th) * 0.3, math.sin(th) * 0.3, ln)), rad[-1] * 0.28, 0.01, 4)
    return pts


def ground_pile(a, rng, cx, cy, rx, ry, n, kinds, zbase=0.0, boards_n=0):
    """Debris au sol : planches, barils, caisses, rouleaux de cordage (monde)."""
    wd, tr = a.P("Wood"), a.P("Trim")
    for i in range(n):
        th = rng.uniform(0, TAU)
        rr = math.sqrt(rng.random())
        x, y = cx + math.cos(th) * rx * rr, cy + math.sin(th) * ry * rr
        k = rng.choice(kinds)
        if k == "plank":
            ln = rng.uniform(2.0, 6.0)
            R = rotm(rx=rng.uniform(-0.15, 0.15), ry=rng.uniform(-0.12, 0.12), rz=rng.uniform(0, TAU))
            box(wd, (x, y, zbase + 0.25), (ln, rng.uniform(0.5, 0.8), 0.16), R)
            for e in (-1, 1):
                nail(tr, Vector((x, y, zbase + 0.25)) + R @ Vector((e * (ln / 2 - 0.3), 0, 0.09)), Z, 0.06, 0.06)
        elif k == "barrel":
            barrel(wd, tr, (x, y, zbase), 1.8, 0.8, rng, lying=rotm(rx=PI / 2 if rng.random() < 0.5 else 0, rz=rng.uniform(0, TAU)) if rng.random() < 0.5 else None)
        elif k == "crate":
            s = rng.uniform(1.2, 1.9)
            R = rotm(rz=rng.uniform(0, TAU))
            box(wd, (x, y, zbase + s / 2), (s, s, s), R)
            for sx in (-1, 1):
                for sy in (-1, 1):
                    box(tr, Vector((x, y, zbase + s / 2)) + R @ Vector((sx * s / 2, sy * s / 2, 0)), (0.1, 0.1, s * 1.02), R)
        elif k == "coil":
            coil(tr, (x, y, zbase), rng.uniform(0.8, 1.2), 3, 0.07, 4, rng)
        elif k == "rib":
            L = rng.uniform(3, 6)
            pts = [Vector((x, y, zbase + 0.3)) + rotm(rz=th) @ Vector((u * L, 0, 0.9 * math.sin(u * 2.4) * 1.2 * 0 + 1.6 * (u - 0.5) ** 2 * 3)) for u in (k_ / 6 - 0.5 for k_ in range(7))]
            ptube(wd, pts, 0.2, 4)


def sand_mound(a, cx, cy, rx, ry, h, rng, rot=0.0, seed=1, n=24):
    sd = a.P("Sand")
    ca, sa = math.cos(rot), math.sin(rot)

    def ang(th, z):
        x, y = math.cos(th) / rx, math.sin(th) / ry
        e = 1.0 / math.sqrt(x * x + y * y)
        return e * (1 + 0.14 * fbm3((math.cos(th) * 1.3, math.sin(th) * 1.3, z * 0.1), seed))
    rows = [(1.0, 0.0), (0.94, h * 0.18), (0.8, h * 0.5), (0.58, h * 0.82), (0.32, h * 0.97), (0.0, h)]
    lathe(sd, rows, n, ang, c=(cx, cy))


def build_wreck(a, rng, q, sp):
    L, B, D = sp["L"], sp["B"], sp["D"]
    N = max(8, int(sp["N"] * (0.7 + 0.3 * q)))
    Rr = max(4, int(sp["R"] * (0.8 + 0.2 * q)))
    H = Hull(L, B, D, N, Rr, sp.get("rb", 0.5), sp.get("rs", 0.3), th=0.09 + D * 0.014)
    seed = sp.get("seed", 1)
    ubk = hull_build(a, H, rng, brk=sp.get("brk"), ribs=sp.get("ribs", 2), rib_keep=sp.get("rib_keep", 0.8), seed=seed)
    wd, tr, ac = a.P("Wood"), a.P("Trim"), a.P("Accent")
    zd = sp["zd"]
    if sp.get("deck"):
        t0, t1 = sp["deck"]
        deck_build(a, H, rng, zd, t0, t1, keep=lambda t, x: fbm3((x * 0.2, 0.3, 0.5), seed) > sp.get("deck_break", -0.15))
    # sabords et tableau arriere
    for (t, u) in sp.get("ports", []):
        for side in (-1, 1):
            if u > ubk[side][min(N - 1, int(t * N))]:
                continue
            P_ = H.pt(t, u, side, H.th * 1.1)
            n = (P_ - H.center(t)).normalized()
            R_ = frame_of(n)
            for dx, dy, w_, h_ in ((0, 0, 0.12, 1.5), ):
                pass
            for sy in (-0.6, 0.6):
                box(tr, P_ + R_ @ Vector((0, sy, 0)), (0.12, 0.14, 1.2), R_)
            for sz in (-0.65, 0.65):
                box(tr, P_ + R_ @ Vector((0, 0, sz)), (0.12, 1.5, 0.14), R_)
    for k in range(sp.get("stern_windows", 0)):
        y = (k - (sp["stern_windows"] - 1) / 2) * 1.8
        zz = H.zg(0) * 0.78
        for s_ in (-0.7, 0.7):
            box(tr, (-L / 2 - H.th - 0.08, y + s_, zz), (0.12, 0.14, 1.3), None)
        for s_ in (-0.65, 0.65):
            box(tr, (-L / 2 - H.th - 0.08, y, zz + s_), (0.12, 1.5, 0.14), None)
    # gouvernail
    if sp.get("rudder"):
        rz0 = H.zk(0)
        box(wd, (-L / 2 - H.th - 0.7, 0.4, rz0 + H.D * 0.55), (0.35, 0.9, H.D * 1.1 + 0.8), rotm(rz=0.15, ry=0.05))
        for k in range(3):
            box(tr, (-L / 2 - H.th - 0.5, 0.4, rz0 + H.D * (0.2 + 0.35 * k)), (0.7, 0.2, 0.1), None)
    # mats
    masts = []
    for (t, hm, rm, brk_h, lean) in sp.get("masts", []):
        x = (t - 0.5) * L
        base = Vector((x, 0, zd))
        pts = mast(a, base, hm, rm, brk_h, lean, rng)
        masts.append((base, hm, rm, brk_h, lean, pts))
        # haubans
        for sd in (-1, 1):
            yb = H.width_at(t, zd) * 0.98
            for dz in (0.55, 0.8):
                tz = min(brk_h * dz, brk_h * 0.9)
                top = pts[min(len(pts) - 1, int(len(pts) * tz / brk_h))]
                for dx in (-1.2, 1.2):
                    ptube(tr, rope_sag(top, Vector((x + dx, sd * yb, zd + 0.1)), 0.5 + rng.uniform(0, 0.8), 6), 0.05, 3)
    # vergues et voiles restantes
    for (mi, zr, ln, tilt, sh) in sp.get("yards", []):
        base, hm, rm, brk_h, lean, pts = masts[mi]
        top = pts[min(len(pts) - 1, int(len(pts) * zr))]
        cz = top.z
        d = Vector((0, math.cos(tilt), math.sin(tilt)))
        p0, p1 = top - d * ln / 2, top + d * ln / 2
        beam(wd, p0, p1, 0.32, 0.32)
        for e in (p0, p1):
            tube(wd, e, e + (e - top).normalized() * 0.6, 0.18, 0.1, 5)
        ptube(tr, circle_pts(top, 0.4, 8, cz), 0.07, 4, closed=True)
        if sh:
            sail(a, p0, p1, Vector((0, -math.sin(tilt) * 0.0, -1)), sh, rng, belly=0.8, tear=0.55, seed=mi + seed)
    # beaupre
    if sp.get("bowsprit"):
        b0 = H.pt(1.0, 0.8, 1, 0) * Vector((1, 0, 1)) + Vector((0, 0, H.zg(1) * 0.85))
        tube(wd, (L / 2 - 2.0, 0, H.zg(1) * 0.8), (L / 2 + sp["bowsprit"], 0, H.zg(1) * 0.8 + sp["bowsprit"] * 0.42), 0.35, 0.18, 6)
        ptube(tr, circle_pts((L / 2 + 1.5, 0, H.zg(1) * 0.8 + 0.63), 0.42, 8, H.zg(1) * 0.8 + 0.63), 0.07, 4, closed=True)
    # figure de proue
    if sp.get("figurehead"):
        fz = H.zg(1) * 0.78
        fx = L / 2 + 0.6
        rock(wd, (fx + 1.2, 0, fz + 0.4), (0.9, 0.55, 0.9), rng, sub=1, rough=0.2, cuts=2)
        rock(wd, (fx + 0.4, 0, fz - 0.3), (1.3, 0.5, 0.7), rng, sub=1, rough=0.2, cuts=2)
        cone(wd, (fx + 1.8, 0, fz + 0.3), 0.3, 0.9, 5, (1, 0, 0.2))
    # canons
    for (t, sd) in sp.get("cannons", []):
        x = (t - 0.5) * L
        y = sd * H.width_at(t, zd + 0.5) * 0.62
        box(wd, (x, y, zd + 0.4), (1.3, 0.9, 0.5))
        tube(tr, (x - 1.0, y, zd + 0.95), (x + 1.3, y, zd + 0.85), 0.36, 0.28, 8)
        ptube(tr, circle_pts((x + 0.1, y, zd + 0.9), 0.0, 4, zd + 0.9), 0.01, 3)
    return H, ubk, masts


def finish_wreck(a, H, rng, sp, masts, heel, pitch, mound_h):
    """Penche et enterre la coque, ajoute sable, algues, debris au sol, mats tombes."""
    L, D = H.L, H.D
    M = Matrix.Rotation(heel, 4, "X") @ Matrix.Rotation(pitch, 4, "Y")
    a.xform(M)
    bz = min(v.co.z for p in a.parts.values() for v in p.bm.verts)
    lift = D * 0.12 - bz
    T = Matrix.Translation((0, 0, lift))
    a.xform(T)
    W = lambda v: T @ (M @ Vector(v))  # noqa: E731
    sand_mound(a, 0, 0, L * 0.54, H.B * 0.62 + D * 0.3, mound_h * 0.7, rng, seed=sp.get("seed", 1))
    sand_mound(a, -L * 0.3, H.B * 0.55, L * 0.16, H.B * 0.3, mound_h * 0.7, rng, seed=7)
    sand_mound(a, L * 0.3, -H.B * 0.55, L * 0.14, H.B * 0.28, mound_h * 0.55, rng, seed=9)
    # algues sur la coque basse
    skin(a.P("Wood"), a.P("Moss"), nz=-2.0, nzmax=0.3, lift=0.06, zmax=D * 0.32 + lift, shrink=0.15, keep=lambda c: fbm3((c.x * 0.25, c.y * 0.25, c.z * 0.4), 2) > 0.05)
    # mats et vergues tombes, voile etalee au sol
    for (base, hm, rm, brk_h, lean, pts) in masts:
        if sp.get("fallen") and rng.random() < 0.8:
            b = W(base)
            ang = rng.uniform(0, TAU)
            tipx, tipy = b.x + math.cos(ang) * (hm - brk_h) * 0.9 + 4, b.y + math.sin(ang) * (hm - brk_h) * 0.9 + 8
            mid = Vector(((b.x + tipx) / 2, (b.y + tipy) / 2, b.z * 0.4 + 1.3))
            seg = [b + Vector((0, 0, 0.3)), mid, Vector((tipx, tipy, 0.55 + rm * 0.7))]
            ptube(a.P("Wood"), [seg[0].lerp(seg[1], k / 5) if k <= 5 else seg[1].lerp(seg[2], (k - 5) / 5) for k in range(11)],
                  [rm * 0.85 * (1 - 0.3 * k / 10) for k in range(11)], 7)
    ground_pile(a, rng, 0, 0, L * 0.55, H.B * 1.0, sp.get("debris", 8), sp.get("kinds", ["plank", "plank", "barrel", "crate", "coil", "rib"]), 0.0)


def wreck_sloop(a, rng, q):
    sp = dict(L=30, B=8.5, D=4.0, N=16, R=7, rb=0.45, rs=0.22, seed=3, zd=2.1, deck=(0.05, 0.46), ribs=2, rib_keep=0.8,
              brk=(0.4, 0.95, (0.62, 0.3, 0.5, -1)), rudder=True, bowsprit=5.5, ports=[], stern_windows=2, fallen=True, debris=9,
              masts=[(0.42, 27.0, 0.5, 13.0, (0.18, 0.04))], yards=[(0, 0.82, 11.0, 0.25, 8.0)], cannons=[], deck_break=-0.2)
    H, ubk, masts = build_wreck(a, rng, q, sp)
    finish_wreck(a, H, rng, sp, masts, heel=-0.3, pitch=0.05, mound_h=1.6)


def wreck_barque(a, rng, q):
    sp = dict(L=14, B=4.8, D=2.2, N=11, R=5, rb=0.35, rs=0.1, seed=5, zd=1.2, deck=None, ribs=2, rib_keep=0.7,
              brk=(0.35, 0.9, (0.45, 0.35, 0.6, -1)), rudder=False, bowsprit=0, stern_windows=0, fallen=False, debris=6,
              masts=[(0.45, 9.0, 0.28, 4.2, (0.1, 0.1))], yards=[], kinds=["plank", "plank", "rib", "coil", "barrel"])
    H, ubk, masts = build_wreck(a, rng, q, sp)
    wd = a.P("Wood")
    for t in (0.3, 0.52, 0.72):                              # bancs
        yw = H.width_at(t, 1.2) * 0.98
        box(wd, ((t - 0.5) * H.L, 0, 1.2), (0.9, yw * 2, 0.16))
    finish_wreck(a, H, rng, sp, masts, heel=-0.42, pitch=0.08, mound_h=0.9)
    # rames
    for k in range(2):
        a0 = V(rng.uniform(-3, 3), rng.uniform(3.5, 5.5) * (1 if k else -1), 0.3)
        beam(wd, a0, a0 + V(rng.uniform(-1, 1), 0, 0) + V(3.3, 1.5, 0.45), 0.16, 0.16)
        box(wd, a0 + V(3.5, 1.6, 0.5), (1.3, 0.5, 0.06), rotm(rz=0.4))


def wreck_galion(a, rng, q):
    sp = dict(L=60, B=15, D=7.0, N=22, R=9, rb=0.5, rs=0.6, seed=11, zd=4.2, deck=(0.05, 0.62), ribs=2, rib_keep=0.8,
              brk=(0.38, 1.0, (0.45, 0.35, 0.6, -1)), rudder=True, bowsprit=10, figurehead=True, stern_windows=4, fallen=True,
              debris=12, ports=[(0.3, 0.46), (0.42, 0.46), (0.54, 0.46), (0.66, 0.46)],
              masts=[(0.62, 38.0, 0.7, 21.0, (0.05, 0.1)), (0.38, 46.0, 0.8, 14.0, (-0.1, 0.0))],
              yards=[(0, 0.7, 15.0, 0.18, 12.0), (0, 0.95, 11.0, -0.2, 0)],
              cannons=[(0.5, 1), (0.58, 1), (0.42, -1)], deck_break=-0.3)
    H, ubk, masts = build_wreck(a, rng, q, sp)
    finish_wreck(a, H, rng, sp, masts, heel=-0.28, pitch=0.04, mound_h=2.6)


def wreck_vaisseau(a, rng, q):
    sp = dict(L=100, B=24, D=11.0, N=26, R=11, rb=0.5, rs=0.75, seed=17, zd=6.4, deck=(0.04, 0.7), ribs=2, rib_keep=0.8,
              brk=(0.34, 1.0, (0.5, 0.4, 0.7, 1)), rudder=True, bowsprit=14, figurehead=True, stern_windows=5, fallen=True,
              debris=14, ports=[(0.2, 0.42), (0.3, 0.42), (0.4, 0.42), (0.5, 0.42), (0.6, 0.42), (0.7, 0.42), (0.8, 0.42)],
              masts=[(0.78, 60.0, 0.95, 24.0, (0.05, 0.12)), (0.5, 70.0, 1.1, 38.0, (0.0, -0.1)), (0.24, 55.0, 0.9, 16.0, (-0.1, 0.08))],
              yards=[(0, 0.7, 20.0, 0.16, 16.0), (1, 0.55, 26.0, -0.12, 20.0), (1, 0.9, 18.0, 0.2, 0), (2, 0.8, 16.0, -0.2, 10.0)],
              cannons=[(0.45, 1), (0.52, -1), (0.6, 1), (0.66, -1), (0.35, 1)], deck_break=-0.35)
    H, ubk, masts = build_wreck(a, rng, q, sp)
    finish_wreck(a, H, rng, sp, masts, heel=-0.22, pitch=0.03, mound_h=3.6)


WRECK_MARK = True


# ----------------------------------------------------------------------------------------------
# Ports : pontons, pilotis, cabanes, barques, ancres, bouees, tonneaux, caisses
# ----------------------------------------------------------------------------------------------


def pile(a, x, y, z0, z1, r, rng, moss=True, rope=False):
    """Pilotis : poteau rond avec ecorce rainuree, tete biseautee, collier de fer, algues en pied."""
    wd, tr = a.P("Wood"), a.P("Trim")
    pts = [V(x + rng.uniform(-0.05, 0.05), y + rng.uniform(-0.05, 0.05), z0 + (z1 - z0) * k / 6) for k in range(7)]
    ptube(wd, pts, [r * (1.12 - 0.12 * k / 6) for k in range(7)], 7, caps=False, ref=V(1, 0, 0))
    cone(wd, V(pts[-1].x, pts[-1].y, z1), r * 0.9, r * 0.45, 7)
    ptube(tr, circle_pts((x, y), r * 1.12, 8, z1 - 0.5), 0.05, 4, closed=True)
    for k in range(4):
        th = rng.uniform(0, TAU)
        tube(wd, (x + math.cos(th) * r * 0.98, y + math.sin(th) * r * 0.98, z0 + (z1 - z0) * 0.3),
             (x + math.cos(th) * r * 1.05, y + math.sin(th) * r * 1.05, z0 + (z1 - z0) * 0.3 + 1.6), 0.07, 0.03, 3)
    if moss:
        a.P("Moss")
        rows = [(r * 1.16, z0), (r * 1.28, z0 + 0.5), (r * 1.2, z0 + 0.95), (r * 1.14, z0 + 1.3)]
        lathe(a.P("Moss"), rows, 8, lambda th, zz: 1 + 0.12 * math.sin(th * 3 + x), c=(x, y))


def build_ponton(a, rng, q, kind="droit"):
    wd, tr, mo, ac = a.P("Wood"), a.P("Trim"), a.P("Moss"), a.P("Accent")
    zd, W = 4.0, 5.0
    L = 16.0
    if kind == "droit":
        segs = [((-L / 2, L / 2), (-W / 2, W / 2))]
        posts = [(x, y) for x in (-7.5, -2.5, 2.5, 7.5) for y in (-W / 2 + 0.3, W / 2 - 0.3)]
    elif kind == "angle":
        segs = [((-6, 6), (-W / 2, W / 2)), ((-W / 2 + 0.0 - 6 + 5.0 - 5.0, W / 2 - 6 + 0.0), (W / 2, 12.0))]
        segs = [((-6.0, 6.0 + 0.0), (-W / 2, W / 2)), ((6.0 - W, 6.0), (W / 2, 12.0 + W / 2))]
        posts = [(x, y) for x in (-5.5, -0.5, 5.5) for y in (-W / 2 + 0.3, W / 2 - 0.3)] + [(6.0 - W + 0.3, y) for y in (4.0, 9.0, 14.0)] + [(5.7, y) for y in (4.0, 9.0, 14.0)]
    else:  # embarcadere en T
        segs = [((-12, 12), (-W / 2, W / 2)), ((-W / 2, W / 2), (W / 2, 18.0)), ((-12, 12), (18.0, 18.0 + W))]
        posts = [(x, y) for x in (-11.5, -6, 0, 6, 11.5) for y in (18.2, 22.8)] + [(-2.2, y) for y in (4, 9, 14)] + [(2.2, y) for y in (4, 9, 14)] + [(x, y) for x in (-9, -3, 3, 9) for y in (-2.2, 2.2)]
    for (xa, xb), (ya, yb) in segs:
        boards(wd, tr, xa, xb, ya, yb, zd, rng, bw=0.66, th=0.22, along="x" if (xb - xa) >= (yb - ya) else "y", lmin=2.2, lmax=4.4)
        # longerons et traverses
        for yy in (ya + 0.6, (ya + yb) / 2, yb - 0.6):
            if (xb - xa) >= (yb - ya):
                box(wd, ((xa + xb) / 2, yy, zd - 0.5), (xb - xa, 0.4, 0.5))
        for xx in [xa + 0.5 + i * 2.5 for i in range(int((xb - xa) / 2.5))]:
            if (xb - xa) >= (yb - ya):
                box(wd, (xx, (ya + yb) / 2, zd - 0.95), (0.4, yb - ya + 0.5, 0.4))
            else:
                box(wd, ((xa + xb) / 2, ya + (xx - xa), zd - 0.95), (xb - xa + 0.5, 0.4, 0.4))
        if (xb - xa) < (yb - ya):
            for yy in (xa + 0.6, xb - 0.6):
                box(wd, (yy, (ya + yb) / 2, zd - 0.5), (0.4, yb - ya, 0.5))
    for (x, y) in posts:
        pile(a, x, y, 0.0, zd + 1.3, 0.42, rng, moss=q > 0.7)
        cone(tr, V(x, y, zd + 1.0), 0.0, 0.0, 4)
        # entretoise en croix entre pilotis voisins
    # cordage de main courante entre poteaux d'angle
    rail = [(p_x, p_y) for (p_x, p_y) in posts if abs(p_y) > W / 2 - 0.4 or kind == "t"][:0]
    # amarres, bittes, rouleaux de corde, filet, tonneaux, caisses
    for bx in ((-6, 2.0), (6, -2.0)) if kind != "angle" else ((0, 2.0), (4, -2.0)):
        tube(wd, (bx[0], bx[1], zd + 0.11), (bx[0], bx[1], zd + 0.9), 0.32, 0.26, 8)
        lathe(tr, [(0.36, zd + 0.88), (0.36, zd + 0.98), (0.2, zd + 1.05)], 8, c=bx)
        coil(tr, (bx[0] + 0.8, bx[1] + 0.3, zd + 0.11), 0.7, 2, 0.06, 4, rng)
    barrel(wd, tr, (L / 2 - 2.0 if kind == "droit" else 3.0, 1.4, zd + 0.11), 2.1, 0.95, rng)
    barrel(wd, tr, (L / 2 - 3.3 if kind == "droit" else 4.3, 1.7, zd + 0.11), 2.1, 0.95, rng, lying=rotm(rx=PI / 2, rz=0.4))
    # filet jete sur un bord
    ya = -W / 2
    net(tr, (-3, -W / 2 + 0.4, zd + 0.15), (2.5, -W / 2 + 0.4, zd + 0.15), (2.8, -W / 2 + 1.6, zd + 0.2), (-3.0, -W / 2 + 1.7, zd + 0.2), 8, 4, 0.1, 0.03, rng)
    # cordages tendus entre pilotis
    pr = [p_ for p_ in posts if p_[1] < 0]
    pr.sort()
    top = zd + 1.15
    for p0, p1 in zip(pr, pr[1:]):
        if abs(p1[0] - p0[0]) < 6 and abs(p1[1] - p0[1]) < 1:
            ptube(tr, rope_sag(V(p0[0], p0[1], top), V(p1[0], p1[1], top), 0.35, 7), 0.07, 4)
    # lanterne a la tete d'un poteau
    lx, ly = posts[0]
    tube(wd, (lx, ly, zd + 1.3), (lx, ly, zd + 3.4), 0.12, 0.1, 5)
    beam(wd, V(lx, ly, zd + 3.3), V(lx + 0.9, ly, zd + 3.3), 0.1, 0.1)
    box(tr, (lx + 0.9, ly, zd + 3.0), (0.5, 0.5, 0.15))
    box(a.P("Glow"), (lx + 0.9, ly, zd + 2.7), (0.3, 0.3, 0.45))
    cone(tr, V(lx + 0.9, ly, zd + 3.1), 0.38, 0.28, 4)
    # algues sur le bord d'eau
    return None


def ponton_droit(a, rng, q):
    build_ponton(a, rng, q, "droit")


def ponton_angle(a, rng, q):
    build_ponton(a, rng, q, "angle")


def ponton_t(a, rng, q):
    build_ponton(a, rng, q, "t")


def pilotis_groupe(a, rng, q):
    wd, tr, mo = a.P("Wood"), a.P("Trim"), a.P("Moss")
    base = [(0, 0), (2.6, 0.4), (-2.4, 0.9), (1.2, -2.5), (-1.0, -2.2), (3.6, -2.2), (-3.8, -1.4), (0.2, 2.6)]
    hs = [11, 9, 12, 8.5, 10, 7, 9.5, 8]
    for (x, y), h in zip(base, hs):
        pile(a, x + rng.uniform(-0.2, 0.2), y + rng.uniform(-0.2, 0.2), 0.0, h, rng.uniform(0.4, 0.55), rng)
        # coquillages / balanes a mi-hauteur
        for k in range(6):
            th = rng.uniform(0, TAU)
            cone(a.P("Sand"), V(x + math.cos(th) * 0.5, y + math.sin(th) * 0.5, rng.uniform(0.5, 3.5)), 0.12, 0.14, 5, (math.cos(th), math.sin(th), 0.1))
    # entretoises et liens de corde
    for (i, j) in ((0, 1), (0, 2), (1, 5), (3, 4), (2, 6), (0, 7)):
        zz = min(hs[i], hs[j]) - 2.0
        beam(wd, V(base[i][0], base[i][1], zz), V(base[j][0], base[j][1], zz + 0.6), 0.32, 0.32)
        for e in (i, j):
            ptube(tr, circle_pts(base[e], 0.55, 8, zz + 0.1), 0.06, 4, closed=True)
    # filet pendu
    net(tr, (-2.4, 0.9, hs[2] - 1), (2.6, 0.4, hs[1] - 1), (2.4, 0.2, 3.0), (-2.2, 0.6, 3.0), 9, 7, 0.9, 0.035, rng, droop=0.4)
    # bouee fixee en tete
    rock(a.P("Accent"), (-3.8, -1.4, hs[6] + 0.7), (0.7, 0.7, 0.8), rng, sub=1, rough=0.05, cuts=0)
    boulder_ring(a, "Sand", 0, 0, 3.5, 5.5, 7, rng, (0.8, 1.6), flat=0.4)


def sa(a):
    return a


def cabane_pilotis(a, rng, q, marais=False):
    wd, tr, wl, rf, ac, gl = a.P("Wood"), a.P("Trim"), a.P("Wall"), a.P("Roof"), a.P("Accent"), a.P("Glow")
    zp = 6.2
    W, D = (11.0, 8.5) if not marais else (9.5, 8.0)
    # pilotis et contreventement
    pos = [(x, y) for x in (-W / 2 + 0.5, 0, W / 2 - 0.5) for y in (-D / 2 + 0.5, D / 2 - 0.5)] + [(-W / 2 + 0.5, 0), (W / 2 - 0.5, 0)]
    for k, (x, y) in enumerate(pos):
        lean = (rng.uniform(-0.25, 0.25) if marais else 0.0)
        pile(a, x + lean, y, 0.0, zp + 0.2, 0.42, rng, moss=False)
    for (x0, y0, x1, y1) in ((-W / 2 + 0.5, -D / 2 + 0.5, 0, D / 2 - 0.5), (0, -D / 2 + 0.5, W / 2 - 0.5, D / 2 - 0.5)):
        beam(wd, V(x0, y0, 0.8), V(x1, y1, zp - 0.8), 0.3, 0.3)
        beam(wd, V(x0, y1, 0.8), V(x1, y0, zp - 0.8), 0.3, 0.3)
    for z in (2.2, 4.0):
        for y in (-D / 2 + 0.5, D / 2 - 0.5):
            beam(wd, V(-W / 2 + 0.5, y, z), V(W / 2 - 0.5, y, z + 0.1), 0.3, 0.3)
    # plateforme
    for xx in [-W / 2 - 0.5 + i * 2.4 for i in range(int(W / 2.4) + 1)]:
        box(wd, (xx + 0.3, 0, zp - 0.3), (0.4, D + 3.4, 0.5))
    boards(wd, tr, -W / 2 - 1.8, W / 2 + 1.8, -D / 2 - 1.6, D / 2 + 1.6, zp + 0.1, rng, bw=0.62, th=0.2, along="x", lmin=2.2, lmax=3.6)
    # cabine
    cw, cd, ch = W - 2.2, D - 2.4, 5.2 if not marais else 4.8
    c0 = V(-0.2, 0.0, zp + 0.2)
    # bardage a clin : planches horizontales en relief
    nrow = int(ch / 0.55)
    for i in range(nrow):
        z = c0.z + 0.28 + i * (ch / nrow)
        for (cx_, cy_, sx_, sy_) in ((c0.x, c0.y - cd / 2, cw, 0.22), (c0.x, c0.y + cd / 2, cw, 0.22), (c0.x - cw / 2, c0.y, 0.22, cd), (c0.x + cw / 2, c0.y, 0.22, cd)):
            box(wl, (cx_, cy_, z + 0.05 * (i % 2)), (sx_ + (0.2 if sx_ < 1 else 0), sy_ + (0.2 if sy_ < 1 else 0), ch / nrow * 0.98))
    box(wl, (c0.x, c0.y, c0.z + ch / 2), (cw - 0.1, cd - 0.1, ch))
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube(wd, (c0.x + sx * cw / 2, c0.y + sy * cd / 2, c0.z), (c0.x + sx * cw / 2, c0.y + sy * cd / 2, c0.z + ch), 0.17, 0.17, 4)
    # toit : bardeaux (cabane) ou chaume (marais)
    pitch = 0.62 if not marais else 0.82
    rp, tp = Part("r", (0, 0, 0)), Part("t", (0, 0, 0))
    if not marais:
        gable_roof(rf and rp, tp, c0.x - cw / 2, c0.x + cw / 2, c0.y, cd / 2, c0.z + ch, pitch, rng, oh=0.9, rows=int(8 * q + 1), cols=11, thick=0.17, rake=0.7)
    else:
        gable_roof(rp, tp, c0.x - cw / 2, c0.x + cw / 2, c0.y, cd / 2, c0.z + ch, pitch, rng, oh=1.2, rows=int(10 * q + 2), cols=14, thick=0.34, rake=0.9, gap=0.0, tile_jit=0.09)
    for src, dst in ((rp, rf), (tp, wd)):
        for f in src.bm.faces:
            mkface(dst, [dst.v(v.co) for v in f.verts])
        src.bm.free()
    rh = cd / 2 * math.tan(pitch)
    for xx in (c0.x - cw / 2 - 0.1, c0.x + cw / 2 + 0.1):
        prism_yz(wl, [(c0.y - cd / 2, c0.z + ch), (c0.y + cd / 2, c0.z + ch), (c0.y, c0.z + ch + rh)], xx - 0.12, xx + 0.12)
    # cheminee
    tube(a.P("Stone") if False else wd, (c0.x + cw * 0.3, c0.y + 0.6, c0.z + ch + 1.5), (c0.x + cw * 0.3, c0.y + 0.6, c0.z + ch + rh + 1.8), 0.6, 0.5, 6)
    # porte, fenetres
    K = dict(wall="Wall", base="Wood", roof="Roof", trim="Trim", door="Accent", glow="Glow", sill="Wood")
    door(a, K, V(c0.x - cw * 0.25, c0.y - cd / 2 - 0.1, c0.z), -PI / 2, w=1.8, h=3.3, rng=rng, steps=False)
    window(a, K, V(c0.x + cw * 0.22, c0.y - cd / 2 - 0.1, c0.z + 2.6), -PI / 2, 1.3, 1.4)
    window(a, K, V(c0.x + cw / 2 + 0.1, c0.y, c0.z + 2.6), 0.0, 1.2, 1.4)
    window(a, K, V(c0.x - cw / 2 - 0.1, c0.y, c0.z + 2.6), PI, 1.2, 1.4, shutters=False)
    # garde-corps, echelle, ponton d'acces
    for sx_, sy_, ex_, ey_ in ((-W / 2 - 1.7, -D / 2 - 1.5, W / 2 + 1.7, -D / 2 - 1.5), (-W / 2 - 1.7, D / 2 + 1.5, W / 2 + 1.7, D / 2 + 1.5), (-W / 2 - 1.7, -D / 2 - 1.5, -W / 2 - 1.7, D / 2 + 1.5)):
        n_ = 6
        for k in range(n_ + 1):
            x_, y_ = sx_ + (ex_ - sx_) * k / n_, sy_ + (ey_ - sy_) * k / n_
            if abs(x_ - (c0.x - cw * 0.25)) < 1.5 and y_ < 0:
                continue
            tube(wd, (x_, y_, zp + 0.2), (x_, y_, zp + 1.9), 0.1, 0.1, 4)
        ptube(wd, [V(sx_ + (ex_ - sx_) * k / n_, sy_ + (ey_ - sy_) * k / n_, zp + 1.9) for k in range(n_ + 1)], 0.09, 4)
        ptube(tr, [V(sx_ + (ex_ - sx_) * k / n_, sy_ + (ey_ - sy_) * k / n_, zp + 1.0) for k in range(n_ + 1)], 0.045, 3)
    lx = c0.x - cw * 0.25
    for z in [0.5 + i * 0.75 for i in range(int((zp - 0.2) / 0.75))]:
        box(wd, (lx - 1.0 - 0.0, -D / 2 - 1.7 - 0.0 - 0.0, z), (0.14, 0.14, 0.14))
    for s_ in (-1, 1):
        beam(wd, V(lx + s_ * 0.45, -D / 2 - 3.3, 0.2), V(lx + s_ * 0.45, -D / 2 - 1.6, zp + 0.3), 0.14, 0.14)
    for i in range(int(zp / 0.7)):
        z = 0.8 + i * 0.7
        y = -D / 2 - 3.3 + (z / zp) * 1.7
        box(wd, (lx, y, z), (1.0, 0.1, 0.1))
    # filet seche, nasses, lanterne, poisson seche
    net(tr, (-W / 2 - 1.6, -D / 2 - 1.5, zp + 3.0), (-W / 2 - 1.6, D / 2 + 1.5, zp + 3.0), (-W / 2 - 1.6, D / 2 + 1.0, zp + 0.6), (-W / 2 - 1.6, -D / 2 - 1.0, zp + 0.6), 10, 5, 0.4, 0.03, rng, droop=0.0)
    for k in range(4):
        tube(wd, (-W / 2 - 1.7, -D / 2 - 1.5 + k * 4.5, zp + 0.1), (-W / 2 - 1.7, -D / 2 - 1.5 + k * 4.5, zp + 3.1), 0.12, 0.12, 4)
    for k in range(5):
        rock(ac, (c0.x - cw / 2 + 0.8 + k * 1.4, -D / 2 - 0.35, zp + 3.2 + rng.uniform(-0.2, 0.0)), (0.12, 0.18, 0.6), rng, sub=1, rough=0.1, cuts=0)
        tube(tr, (c0.x - cw / 2 + 0.8 + k * 1.4, -D / 2 - 0.35, zp + 3.9), (c0.x - cw / 2 + 0.8 + k * 1.4, -D / 2 - 0.35, zp + 3.5), 0.015, 0.015, 3)
    beam(tr, V(c0.x - cw / 2 + 0.2, -D / 2 - 0.35, zp + 3.9), V(c0.x + cw / 2 - 0.2, -D / 2 - 0.35, zp + 3.9), 0.05, 0.05)
    box(tr, (c0.x + cw * 0.38, -D / 2 - 0.4, zp + 3.4), (0.45, 0.45, 0.6))
    box(gl, (c0.x + cw * 0.38, -D / 2 - 0.4, zp + 3.4), (0.3, 0.3, 0.4))
    ptube(tr, [V(c0.x + cw * 0.38, -D / 2 - 0.4, zp + 3.7), V(c0.x + cw * 0.38, -D / 2 - 0.4, zp + 4.3)], 0.03, 3)
    # barque amarree sous la plateforme et marches
    barrel(wd, tr, (W / 2 + 0.8, -D / 2 - 0.2, zp + 0.3), 2.0, 0.85, rng)


def cabane_pecheur(a, rng, q):
    cabane_pilotis(a, rng, q, False)


def cabane_marais(a, rng, q):
    cabane_pilotis(a, rng, q, True)
    # passerelle de planches vers la rive et lanterne suspendue
    wd, tr = a.P("Wood"), a.P("Trim")
    pts = [V(-8.0 - 1.0 * k, -4.5 - 3.2 * k, 6.1 - 0.35 * k) for k in range(5)]
    for k, p_ in enumerate(pts):
        box(wd, p_ + V(-0.0, 0, -0.0), (3.4, 1.4, 0.2), rotm(rz=0.5 + rng.uniform(-0.1, 0.1)))
        if k % 2 == 0:
            tube(wd, p_ + V(0.8, -0.9, -0.2), V(p_.x + 0.8, p_.y - 0.9, 0.0), 0.2, 0.22, 5)




def crate(a, c, s, rng, rot=None):
    """Caisse : montants d'angle, lattes en relief sur chaque face, couvercle, diagonales, clous."""
    wd, tr = a.P("Wood"), a.P("Trim")
    R = rot if rot is not None else Matrix.Identity(3)
    c = Vector(c)
    sx, sy, sz = s
    box(wd, c, (sx - 0.1, sy - 0.1, sz - 0.1), R)
    for ax in (-1, 1):
        for ay in (-1, 1):
            box(wd, c + R @ V(ax * (sx / 2 - 0.1), ay * (sy / 2 - 0.1), 0), (0.22, 0.22, sz), R)
    nl = max(3, int(sz / 0.5))
    for face in (0, 1, 2, 3):
        d = [(0, -1), (0, 1), (-1, 0), (1, 0)][face]
        w = sx if face < 2 else sy
        for i in range(nl):
            zz = -sz / 2 + (i + 0.5) * sz / nl
            off = V(d[0] * (sx / 2 + 0.01 if d[0] else 0), d[1] * (sy / 2 + 0.01 if d[1] else 0), zz)
            size = (w - 0.4, 0.07, sz / nl - 0.07) if face < 2 else (0.07, w - 0.4, sz / nl - 0.07)
            box(wd, c + R @ off, size, R)
    for ax in (-1, 1):                                  # diagonale sur la face avant
        pass
    beam(wd, c + R @ V(-sx / 2 + 0.3, -sy / 2 - 0.05, -sz / 2 + 0.3), c + R @ V(sx / 2 - 0.3, -sy / 2 - 0.05, sz / 2 - 0.3), 0.18, 0.06, up=R @ Z)
    box(wd, c + R @ V(0, 0, sz / 2 + 0.04), (sx + 0.1, sy + 0.1, 0.1), R)
    for ax in (-1, 1):
        for ay in (-1, 1):
            nail(tr, c + R @ V(ax * (sx / 2 - 0.2), ay * (sy / 2 - 0.2), sz / 2 + 0.09), R @ Z, 0.07, 0.07)
    for sg in (-1, 1):
        box(tr, c + R @ V(sg * (sx / 2 - 0.45), -sy / 2 - 0.04, 0), (0.1, 0.1, sz + 0.05), R)


def sack(p, tie, c, r, rng):
    rock(p, c, (r, r * 0.8, r * 0.7), rng, sub=2, rough=0.14, cuts=1, flat=0.55, seed=rng.randint(1, 50))
    cone(tie, V(c[0], c[1], c[2] + r * 0.5), r * 0.24, r * 0.5, 5)
    ptube(tie, circle_pts((c[0], c[1]), r * 0.25, 6, c[2] + r * 0.58), 0.04, 3, closed=True)


def tonneaux_port(a, rng, q):
    wd, tr, ac = a.P("Wood"), a.P("Trim"), a.P("Accent")
    for k in range(5):
        for j in range(2):
            box(wd, (-5.0 + k * 2.4, -2.5, 0.12), (2.2, 6.0, 0.24)) if j == 0 and k % 2 == 0 else None
    for k in range(3):
        box(wd, (0, -3.8 + k * 3.0, 0.1), (12.0, 0.8, 0.2))
    pos = [(-3.8, -1.6), (-1.7, -1.9), (0.5, -1.7), (2.7, -2.0), (-2.7, 0.6), (-0.6, 0.5), (1.7, 0.3), (3.8, 0.0)]
    for i, (x, y) in enumerate(pos):
        barrel(wd, tr, (x, y, 0.2), 2.5, 1.0, rng)
        if i in (0, 3):
            lathe(ac, [(0.99, 0.2 + 1.4), (1.03, 0.2 + 1.45), (1.03, 0.2 + 1.9), (0.99, 0.2 + 1.95)], 14, c=(x, y))
    barrel(wd, tr, (-1.7, -1.9, 2.7), 2.5, 1.0, rng)
    barrel(wd, tr, (0.5, 1.9, 0.5), 2.5, 1.0, rng, lying=rotm(rx=PI / 2, rz=0.3))
    barrel(wd, tr, (3.2, 2.7, 0.5), 2.5, 1.0, rng, lying=rotm(rx=PI / 2, rz=-0.5))
    # douelles brisees, bonde, cordage
    for k in range(5):
        th = rng.uniform(0, TAU)
        box(wd, (-6.3 + math.cos(th), 1.5 + math.sin(th), 0.15), (rng.uniform(1.2, 2.2), 0.28, 0.1), rotm(rz=th))
    coil(tr, (-5.0, 2.5, 0.0), 0.9, 3, 0.07, 4, rng)
    cone(tr, V(-6.2, -1.5, 0.0), 0.0, 0.0, 4)
    box(ac, (-6.0, -0.2, 0.4), (0.12, 1.1, 0.8))
    box(tr, (-6.0, -0.2, 0.9), (0.14, 0.14, 0.1))


def caisses_port(a, rng, q):
    wd, tr, ac, wl = a.P("Wood"), a.P("Trim"), a.P("Accent"), a.P("Wall")
    box(wd, (0, 0, 0.12), (10.0, 6.4, 0.24))
    for k in range(4):
        box(wd, (-4.0 + k * 2.6, 0, 0.35), (0.7, 6.6, 0.22))
    s = 2.3
    crate(a, V(-3.2, -1.2, 0.24 + s / 2 + 0.2), (s, s, s), rng)
    crate(a, V(-0.8, -1.3, 0.24 + s / 2 + 0.2), (s, s, s), rng, rotm(rz=0.08))
    crate(a, V(-2.0, -1.2, 0.24 + s * 1.5 + 0.2), (s, s, s), rng, rotm(rz=-0.06))
    crate(a, V(-3.0, 1.6, 0.24 + 1.1 + 0.2), (2.0, 2.0, 2.2), rng, rotm(rz=0.2))
    crate(a, V(1.9, 1.5, 0.24 + 0.9 + 0.2), (3.0, 2.0, 1.8), rng, rotm(rz=-0.12))
    crate(a, V(3.3, -1.4, 0.24 + 1.0 + 0.2), (2.0, 2.0, 2.0), rng, rotm(rz=0.3))
    for i, (x, y, z) in enumerate(((1.6, -1.3, 0.55), (2.5, -1.0, 0.55), (1.9, -2.2, 0.5), (2.2, -1.5, 1.2), (0.2, 1.8, 0.5))):
        sack(wl, ac, (x, y, z + 0.2), 0.9, rng)
    # bache jetee
    g = []
    for i in range(7):
        row = []
        for j in range(9):
            x = 0.2 + i * 0.75
            y = 1.0 - j * 0.0 + (j - 4) * 0.55
            z = 3.4 - abs(j - 4) * 0.42 - i * 0.3 + 0.12 * math.sin(i * 1.9 + j * 1.3)
            row.append(V(x - 0.5, y - 1.2, max(z, 0.35)))
        g.append(row)
    grid(ac, g, two=True)
    for k in range(3):
        ptube(tr, rope_sag(V(0.0, -3.0 + k * 3.0, 0.4), V(5.0, -3.0 + k * 3.0, 0.4), 0.0, 4), 0.06, 4)
    coil(tr, (4.0, 2.4, 0.24), 1.0, 3, 0.07, 4, rng)
    box(wd, (-4.4, 2.4, 0.8), (0.1, 1.8, 1.2), rotm(rz=0.1))
    box(ac, (-4.34, 2.4, 0.9), (0.03, 1.4, 0.5), rotm(rz=0.1))


def boat_build(a, rng, L, B, D, N, R, th, rb, rs, tr_, mast_h=0.0, seats=3, oars=2):
    H = Hull(L, B, D, N, R, rb, rs, kbow=0.3, kst=0.2, tr=tr_, th=th)
    hull_build(a, H, rng, brk=None, ribs=1, rib_keep=1.0, nails=True, seed=2)
    wd, tr, ac = a.P("Wood"), a.P("Trim"), a.P("Accent")
    ptube(ac, [H.pt(i / N, 1.0, 1, th * 1.2) + V(0, 0, 0.0) for i in range(N + 1)], 0.1, 4, caps=False)
    ptube(ac, [H.pt(i / N, 1.0, -1, th * 1.2) for i in range(N + 1)], 0.1, 4, caps=False)
    ptube(wd, [H.pt(i / N, 1.0, 1, 0.0) + V(0, 0, 0.1) for i in range(N + 1)], th + 0.1, 4, caps=False)
    ptube(wd, [H.pt(i / N, 1.0, -1, 0.0) + V(0, 0, 0.1) for i in range(N + 1)], th + 0.1, 4, caps=False)
    ts = [0.3 + 0.4 * k / max(seats - 1, 1) for k in range(seats)] if seats > 1 else [0.5]
    for t in ts:
        zz = H.zg(t) * 0.62
        yw = H.width_at(t, zz) * 0.98
        box(wd, ((t - 0.5) * L, 0, zz), (0.8, yw * 2, 0.16))
        for sd in (-1, 1):
            box(wd, ((t - 0.5) * L, sd * (yw - 0.2), zz - 0.3), (0.5, 0.16, 0.5))
    # fond a claire-voie
    for k in range(int(L * 0.5)):
        t = 0.2 + 0.6 * k / max(1, int(L * 0.5) - 1)
        box(wd, ((t - 0.5) * L, 0, H.zk(t) + 0.2), (0.5, H.width_at(t, H.zk(t) + 0.6) * 1.5, 0.08))
    # tolets et avirons
    for t in ts[:max(1, oars)]:
        for sd in (-1, 1):
            yw = H.width_at(t, H.zg(t) * 0.99)
            P_ = V((t - 0.5) * L, sd * yw, H.zg(t))
            tube(tr, P_, P_ + V(0, 0, 0.5), 0.07, 0.07, 4)
            ptube(tr, [P_ + V(0, 0, 0.5), P_ + V(0, sd * 0.1, 0.6), P_ + V(0, sd * 0.25, 0.5)], 0.05, 4)
    for sd in range(oars):
        sg = 1 if sd == 0 else -1
        t = ts[min(sd, len(ts) - 1)]
        a0 = V((t - 0.5) * L - 0.6, sg * (H.width_at(t, 1.0) * 0.7), H.zg(t) * 0.7)
        d = V(0.35, sg * 0.9, 0.35).normalized()
        tube(wd, a0 - d * 2.0, a0 + d * L * 0.4, 0.1, 0.07, 5)
        box(wd, a0 + d * (L * 0.4 + 0.7), (1.5, 0.3, 0.05), frame_of(d))
        tube(tr, a0 - d * 2.0, a0 - d * 2.5, 0.12, 0.12, 5)
    coil(tr, ((ts[0] - 0.5) * L + 0.3, 0.5, H.zk(0.3) + 0.28), 0.5, 3, 0.05, 4, rng)
    return H


def barque_pecheur(a, rng, q):
    H = boat_build(a, rng, 12, 4.4, 1.9, 12, 5, 0.1, 0.45, 0.12, 0.55)
    wd, tr, ac, sd_ = a.P("Wood"), a.P("Trim"), a.P("Accent"), a.P("Sand")
    # mat demonte, voile roulee, caisse, nasse
    beam(wd, V(-4.5, 0.4, 1.0), V(4.0, -0.5, 1.2), 0.2, 0.2)
    tube(ac, V(-4.0, 0.5, 1.1), V(2.5, -0.1, 1.15), 0.28, 0.28, 8)
    for k in range(4):
        ptube(tr, circle_pts(V(-3.0 + k * 1.6, 0.4 - k * 0.15, 1.1), 0.0, 4, 1.1), 0.01, 3)
    crate(a, V(3.1, 0.5, 1.15), (1.3, 1.1, 0.8), rng)
    for k in range(3):
        rock(ac, (-1.0 + k * 0.8, 0.7, 0.55), (0.35, 0.12, 0.1), rng, sub=1, rough=0.05, cuts=0)
    # lanterne a l'etrave
    box(tr, (5.0, 0.0, 2.7), (0.4, 0.4, 0.55)); box(a.P("Glow"), (5.0, 0.0, 2.7), (0.26, 0.26, 0.4))
    tube(wd, V(5.0, 0.0, 2.0), V(5.0, 0.0, 2.4), 0.07, 0.07, 4)
    # berceau et rouleaux sur la plage
    a.xform(Matrix.Translation((0, 0, 0.9)))
    for x in (-3.6, 0.0, 3.6):
        tube(wd, V(x, -2.8, 0.55), V(x, 2.8, 0.55), 0.5, 0.5, 7)
        for sd in (-1, 1):
            box(wd, (x, sd * 1.5, 0.9), (0.5, 0.35, 1.0), rotm(rx=sd * 0.4))
    sand_mound(a, 0, 0, 8.0, 4.4, 0.35, rng, seed=3)


def canoe_8(a, rng, q):
    H = boat_build(a, rng, 8.0, 1.7, 0.95, 10, 4, 0.06, 0.95, 0.95, 0.04, seats=3, oars=0)
    wd, tr, ac = a.P("Wood"), a.P("Trim"), a.P("Accent")
    for sd in (-1, 1):                                     # pagaies
        base = V(rng.uniform(-1, 1), sd * 2.0, 0.2)
        tube(wd, base, base + V(0.2, 0, 2.2), 0.06, 0.06, 5)
        box(wd, base + V(0.25, 0, -0.45), (0.5, 0.05, 1.0), None)
    for t in (0.18, 0.82):                                 # bosses en bout
        ptube(ac, circle_pts(H.pt(t, 0.7, 1, 0.1) * Vector((1, 0, 1)) + V(0, 0, 0), 0.25, 6, H.zg(t) * 0.8), 0.04, 3, closed=True)
    ptube(tr, [H.pt(0.0, 1.0, 1, 0.1), H.pt(0.0, 1.0, -1, 0.1)], 0.05, 3, caps=False)
    a.xform(Matrix.Translation((0, 0, 0.6)))
    for x in (-2.0, 2.0):
        tube(wd, V(x, -1.8, 0.3), V(x, 1.8, 0.3), 0.3, 0.3, 6)
    sand_mound(a, 0, 0, 5.0, 2.4, 0.3, rng, seed=4)


def ancre_12(a, rng, q):
    tr, wd, ac, sd, mo = a.P("Trim"), a.P("Wood"), a.P("Accent"), a.P("Sand"), a.P("Moss")
    H = 11.0
    # verge (fut) a section variable, bagues
    pts = [V(0, 0, 0.9 + k * (H - 0.9) / 10) for k in range(11)]
    ptube(tr, pts, [0.55 - 0.15 * k / 10 for k in range(11)], 6, caps=True)
    for k in (2, 5, 8):
        ptube(tr, circle_pts(pts[k], 0.62 - 0.012 * k * 2, 10, pts[k].z), 0.1, 4, closed=True)
    # jas en bois et ferrures
    beam(wd, V(-3.6, 0, 9.6), V(3.6, 0, 9.6), 0.5, 0.5)
    for sg in (-1, 1):
        box(tr, (sg * 3.7, 0, 9.6), (0.3, 0.7, 0.7))
        for k in range(3):
            ptube(tr, circle_pts(V(sg * (0.9 + k * 0.8), 0, 9.6), 0.0, 4, 9.6), 0.01, 3)
        box(tr, (sg * (1.2 + 0.0), 0, 9.6), (0.2, 0.62, 0.62))
    # organeau (anneau)
    ring = []
    for k in range(14):
        th = k / 14 * TAU
        ring.append(V(math.cos(th) * 1.15, 0, H + 0.2 + 1.0 + math.sin(th) * 1.15 - 1.0))
    ptube(tr, ring, 0.2, 5, closed=True)
    # bras courbes et pattes
    for sg in (-1, 1):
        arm = []
        for k in range(14):
            u = k / 13
            ang = u * 1.15
            arm.append(V(sg * (math.sin(ang) * 4.6 + 0.0), 0, 1.4 + (1 - math.cos(ang)) * 4.6 * 0.95))
        ptube(tr, arm, [0.5 - 0.15 * k / 13 for k in range(14)], 6)
        e = arm[-1]
        d = (arm[-1] - arm[-3]).normalized()
        n = V(0, 1, 0)
        w = d.cross(n)
        fl = [e - d * 0.9 + n * 1.1, e - d * 0.9 - n * 1.1, e + d * 1.5, ]
        # patte : triangle epais
        pts3 = [e + n * 1.2 - d * 1.2, e - n * 1.2 - d * 1.2, e + d * 1.6]
        for z in (-0.12, 0.12):
            pass
        top = [p_ + w * 0.14 for p_ in pts3]
        bot = [p_ - w * 0.14 for p_ in pts3]
        c0 = sum(pts3, V(0, 0, 0)) / 3
        oface(tr, top, away=c0 - w); oface(tr, bot, away=c0 + w)
        for i in range(3):
            j = (i + 1) % 3
            oface(tr, [top[i], top[j], bot[j], bot[i]], away=c0)
        ptube(tr, [e - d * 1.0, e + d * 0.3], 0.18, 4)
    rock(tr, (0, 0, 1.1), (1.0, 0.8, 0.9), rng, sub=1, rough=0.1, cuts=3)
    # chaine
    pos = V(1.1, 0, H + 0.2 - 1.0)
    link = []
    cur = V(1.15, 0, H - 0.5)
    pts = [cur]
    for k in range(14):
        pts.append(V(1.15 + k * 0.5 + (k * k) * 0.02, 0.4 * math.sin(k * 0.7), max(0.3, H - 0.5 - k * 0.9 + (k * k) * 0.0 - (0.0))))
    for k, pcur in enumerate(pts):
        if k + 1 >= len(pts):
            break
        d = (pts[k + 1] - pcur)
        m = (pts[k + 1] + pcur) / 2
        dn = d.normalized()
        s_ = dn.orthogonal().normalized() if k % 2 else dn.cross(V(0, 1, 0)).normalized()
        if k % 2 == 0:
            s_ = V(0, 1, 0)
        o = dn.cross(s_)
        loop = [m + dn * math.cos(i / 10 * TAU) * 0.55 + s_ * math.sin(i / 10 * TAU) * 0.3 for i in range(10)]
        ptube(tr, loop, 0.1, 4, closed=True)
    # cordage enroule autour de la verge
    helix = [V(math.cos(i * 0.6) * 0.62, math.sin(i * 0.6) * 0.62, 6.0 + i * 0.1) for i in range(30)]
    ptube(ac, helix, 0.1, 4)
    # tilt, sable, algues
    a.xform(Matrix.Rotation(0.2, 4, "Y") @ Matrix.Rotation(0.1, 4, "X"))
    bz = min(v.co.z for p in a.parts.values() for v in p.bm.verts)
    a.xform(Matrix.Translation((0, 0, -bz + 0.2)))
    sand_mound(a, 0.6, 0.0, 7.0, 4.5, 1.6, rng, seed=2)
    skin(tr, mo, nz=-2.0, nzmax=0.6, lift=0.05, zmax=3.5, shrink=0.2, keep=lambda c: fbm3((c.x * 0.5, c.y * 0.5, c.z * 0.5), 3) > -0.1)


def bouee_cloche(a, rng, q):
    ac, tr, gl, sd, wl = a.P("Accent"), a.P("Trim"), a.P("Glow"), a.P("Sand"), a.P("Wall")
    rows = [(0.01, 0.0), (2.4, 0.0), (3.0, 0.6), (3.2, 1.5), (3.0, 2.4), (2.2, 3.2), (1.5, 3.6), (0.01, 3.6)]
    lathe(ac, rows, 20, lambda th, z: 1.0)
    for z0, z1 in ((1.0, 1.35), (2.2, 2.5)):
        lathe(wl, [(3.25, z0), (3.3, z0 + 0.05), (3.3, z1 - 0.05), (3.25, z1)], 20) if z0 < 1.5 else None
    ptube(tr, circle_pts((0, 0), 3.2, 24, 1.5), 0.12, 4, closed=True)
    ptube(tr, circle_pts((0, 0), 1.6, 18, 3.6), 0.14, 4, closed=True)
    for k in range(4):                                  # oreilles de manutention
        th = k / 4 * TAU + 0.4
        ptube(tr, [V(math.cos(th) * 3.2, math.sin(th) * 3.2, 1.0), V(math.cos(th) * 3.8, math.sin(th) * 3.8, 1.3), V(math.cos(th) * 3.2, math.sin(th) * 3.2, 1.7)], 0.12, 4)
    legs = []
    for k in range(4):
        th = k / 4 * TAU + PI / 4
        b = V(math.cos(th) * 1.5, math.sin(th) * 1.5, 3.6)
        t_ = V(math.cos(th) * 0.5, math.sin(th) * 0.5, 11.5)
        ptube(tr, [b, b.lerp(t_, 0.5), t_], [0.2, 0.17, 0.14], 4)
        legs.append((b, t_))
    for z in (5.5, 7.8, 10.0):
        f = (z - 3.6) / 7.9
        r = 1.5 + (0.5 - 1.5) * f
        pts = [V(math.cos(k / 4 * TAU + PI / 4) * r * 1.0, math.sin(k / 4 * TAU + PI / 4) * r, z) for k in range(4)]
        ptube(tr, pts, 0.1, 4, closed=True)
        for k in range(4):
            ptube(tr, [pts[k], V(pts[(k + 1) % 4].x, pts[(k + 1) % 4].y, z + 2.0 if z < 10 else z + 1.0)], 0.07, 4)
    # cloche
    ptube(tr, [V(0, 0, 8.3), V(0, 0, 7.4)], 0.07, 4)
    lathe(tr, [(0.01, 7.45), (0.7, 7.3), (1.1, 6.5), (1.4, 5.9), (1.45, 5.7), (1.2, 5.75), (1.0, 6.4), (0.01, 7.1)], 14)
    tube(tr, V(0, 0, 5.8), V(0, 0.0, 5.0), 0.1, 0.1, 5)
    rock(tr, (0, 0, 4.9), (0.25, 0.25, 0.3), rng, sub=1, rough=0.05, cuts=0)
    # lanterne
    lathe(tr, [(0.9, 11.4), (0.9, 11.6), (0.6, 11.8)], 8)
    lathe(gl, [(0.01, 11.7), (0.55, 11.8), (0.6, 12.8), (0.01, 13.0)], 8)
    for k in range(8):
        th = k / 8 * TAU
        tube(tr, (math.cos(th) * 0.7, math.sin(th) * 0.7, 11.6), (math.cos(th) * 0.55, math.sin(th) * 0.55, 13.0), 0.06, 0.05, 4)
    lathe(ac, [(0.9, 13.0), (0.8, 13.3), (0.3, 13.9), (0.01, 14.0)], 8)
    tube(tr, V(0, 0, 14.0), V(0, 0, 15.2), 0.05, 0.02, 4)
    # sable, galets, algues
    a.xform(Matrix.Translation((0, 0, 0.7)))
    sand_mound(a, 0, 0, 5.5, 5.5, 1.2, rng, seed=8)
    for k in range(5):
        th = k * 1.3
        rock(a.P("Sand"), (math.cos(th) * 4.5, math.sin(th) * 4.5, 0.3), (0.6, 0.5, 0.35), rng, sub=1, cuts=3)
    a.P("Moss")
    lathe(a.P("Moss"), [(2.6, 0.7), (3.15, 1.1), (3.15, 1.5), (2.6, 1.55)], 20, lambda th, z: 1 + 0.06 * math.sin(th * 7))


def bouees_flotteurs(a, rng, q):
    ac, wl, tr, sd = a.P("Accent"), a.P("Wall"), a.P("Trim"), a.P("Sand")
    for i, (x, y, r, col) in enumerate(((-3, 0, 1.4, ac), (-0.5, -2.4, 1.2, wl), (2.5, 0.2, 1.5, ac), (0.5, 2.4, 1.1, wl), (-2.2, 2.7, 0.9, ac), (5.0, -2.2, 1.0, wl), (3.2, 3.0, 1.2, ac))):
        rock(col, (x, y, r * 0.95), r, rng, sub=2, rough=0.03, cuts=0, seed=i)
        for k in range(3):                                 # cordes de ceinture
            ptube(tr, circle_pts((x, y), r * (1.0 - 0.0), 14, r * 0.95 + (k - 1) * 0.0) if False else
                  [V(x + math.cos(t_) * r * math.cos(k * 0.5 - 0.4 + 0.0) * 1.03, y + math.sin(t_) * r * math.cos(k * 0.5 - 0.4) * 1.03, r * 0.95 + r * math.sin(k * 0.5 - 0.4) * 1.0)
                   for t_ in [j * TAU / 14 for j in range(14)]], 0.05, 4, closed=True)
        ptube(tr, [V(x, y, r * 1.9), V(x, y, r * 2.25)], 0.08, 4)
        ptube(tr, [V(x + math.cos(t_) * 0.3, y + math.sin(t_) * 0.3, r * 2.2) for t_ in [j * TAU / 8 for j in range(8)]], 0.07, 4, closed=True)
    net(tr, (-6, -3.5, 0.5), (7, -3.5, 0.5), (7.5, 4.5, 0.12), (-6.5, 4.5, 0.12), 14, 9, 0.0, 0.04, rng)
    coil(tr, (-4.5, -3.0, 0.1), 1.3, 3, 0.08, 4, rng)
    a.xform(Matrix.Translation((0, 0, 0.35)))
    sand_mound(a, 0.5, 0.4, 8.0, 5.8, 0.55, rng, seed=5)


# ===== MAIN =====
# ----------------------------------------------------------------------------------------------
# Production, export, LOD, manifeste, apercu
# ----------------------------------------------------------------------------------------------


def build_model(m, fast):
    q = 0.6 if fast else 1.0
    for attempt in range(5):
        rng = random.Random(f"{m['name']}-1")
        a = Asm(m["name"], m.get("col"))
        m["fn"](a, rng, q)
        if not a.parts:
            raise RuntimeError(m["name"] + " vide")
        bz = min(v.co.z for p in a.parts.values() for v in p.bm.verts)
        bx0, bx1, by0, by1, _, _ = a.bounds()
        a.xform(Matrix.Translation((-(bx0 + bx1) / 2, -(by0 + by1) / 2, -bz)))
        tris = {k: p.tris() for k, p in a.parts.items() if not p.empty()}
        assert len(tris) <= 6, f"{m['name']}: {len(tris)} pieces"
        if max(tris.values()) <= PART_TRI_LIMIT and sum(tris.values()) <= MODEL_TRI_LIMIT:
            return a.parts, tris, q
        q *= 0.78
        print(f"   budget depasse ({sum(tris.values())}), q={q:.2f}")
    raise RuntimeError(f"{m['name']}: budget impossible")


def snapshot(parts):
    return {k: (p.rgb, [[tuple(v.co) for v in f.verts] for f in p.bm.faces]) for k, p in parts.items() if not p.empty()}


def bbox_of(snap):
    pts = [c for _, faces in snap.values() for f in faces for c in f]
    xs, ys, zs = zip(*pts)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def make_lod(root, ratio=0.3):
    tris = {}
    for ob in list(root.children):
        n0 = len(ob.data.polygons)
        goal = max(int(n0 * ratio), 8)
        r = ratio
        best = None
        for it in range(5):
            mod = ob.modifiers.new("lod", "DECIMATE")
            mod.decimate_type = "COLLAPSE"
            mod.ratio = max(0.01, min(1.0, r))
            bpy.context.view_layer.update()
            ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
            me = bpy.data.meshes.new_from_object(ev)
            ob.modifiers.remove(mod)
            me.calc_loop_triangles()
            cnt = len(me.loop_triangles)
            best = me
            if cnt <= goal * 1.12 or it == 4:
                break
            bpy.data.meshes.remove(me)
            r *= goal / max(cnt, 1) * 0.95
        old = ob.data
        ob.data = best
        bpy.data.meshes.remove(old)
        best.validate()
        best.calc_loop_triangles()
        tris[ob.name] = len(best.loop_triangles)
    return tris


def export_model(m, parts, lod=True):
    name = m["name"]
    reset()
    root = instantiate(parts, name)
    export_glb(os.path.join(OUT, name + ".glb"))
    lt = {}
    if lod:
        lt = make_lod(root)
        export_glb(os.path.join(OUT, name + "_LOD1.glb"))
    return lt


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
        "version": 1, "domaine": "cotes",
        "unite": "1 unite = 1 stud, base a z = 0, emprise centree en (0,0), Z haut dans Blender (GLB : Y haut)",
        "pieces": {"Wall": "murs, enduit, sacs", "Roof": "toiture (ardoise, tuiles, chaume)", "Wood": "bois sale (planches, pilotis, coques)",
                   "Stone": "pierre appareillee", "Trim": "ferrures, fer, cordages, bordures", "Accent": "couleur d'accent (portes, voiles, fleurs, ecume d'eau)",
                   "Glow": "parties lumineuses (futur Neon)", "Rock": "roche", "RockB": "roche, autre ton", "Moss": "mousse, algues",
                   "Sand": "sable", "Trunk": "ecorce, bois mort", "Foliage_A": "vegetation sombre", "Foliage_B": "vegetation claire"},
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
    reset()
    scene = bpy.context.scene
    cellx, celly, target = 11.5, 12.6, 9.6
    rows = math.ceil(len(items) / cols)
    for i, (name, snap, box_) in enumerate(items):
        r, c = divmod(i, cols)
        x0 = (c - (cols - 1) / 2) * cellx
        y0 = ((rows - 1) / 2 - r) * celly
        dx, dy, dz = box_[1] - box_[0], box_[3] - box_[2], box_[5] - box_[4]
        s = target / max(dx, dy, dz * 0.95, 1e-6)
        cx, cy = (box_[0] + box_[1]) / 2, (box_[2] + box_[3]) / 2
        parts = {}
        for k, (rgb, faces) in snap.items():
            pt = Part(k, rgb)
            for f in faces:
                pt.poly([Vector(((x - cx) * s, (y - cy) * s, z * s)) for x, y, z in f])
            parts[k] = pt
        instantiate(parts, name, (x0, y0, 0))
        label(name, (x0, y0 - 5.2, 0.3), 0.5)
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
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.42, 0.62, 0.9, 1)
    bg.inputs["Strength"].default_value = 1.0
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(48), 0, math.radians(32))
    scene.collection.objects.link(sun)
    gme = bpy.data.meshes.new("sol")
    s = 500
    gme.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("sol")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (150, 150, 138)], 1)
    gme.materials.append(gm)
    scene.collection.objects.link(bpy.data.objects.new("sol", gme))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    el = math.radians(32)
    width = cols * cellx
    vert = (rows * celly * math.sin(el) + target * math.cos(el)) * 0.98
    cam.data.ortho_scale = max(width * 1.03, vert * res[0] / res[1])
    tp = Vector((0, 0.3, target * 0.3))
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
    return dict(only=only or None, no_render="--no-render" in a, fast="--fast" in a, prev=val("--prev-out", PREVIEW), cols=int(val("--cols", 8)))


def main():
    t0 = time.time()
    opt = cli()
    os.makedirs(OUT, exist_ok=True)
    names = [m["name"] for m in MODELS]
    assert len(set(names)) == len(names), "noms en double"
    for m in MODELS:
        assert set(m["biomes"]) <= BIOME_SLUGS, m["name"]
    if opt["only"]:
        assert not (opt["only"] - set(names)), f"inconnus : {sorted(opt['only'] - set(names))}"
    entries, sheet = [], []
    for m in MODELS:
        if opt["only"] and m["name"] not in opt["only"]:
            continue
        t1 = time.time()
        parts, tris, q = build_model(m, opt["fast"])
        snap = snapshot(parts)
        box_ = bbox_of(snap)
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
        print(f"{m['name']:26s} {total:6d} tris  LOD {sum(lod.values()):5d} ({sum(lod.values()) / total:.0%})  taille {entries[-1]['taille']}  {tris}  {time.time() - t1:4.1f}s", flush=True)
    update_manifest(entries, partial=bool(opt["only"]))
    print(f"== {len(entries)} modeles, max {max(e['triangles']['total'] for e in entries)} triangles, {time.time() - t0:.0f}s")
    if not opt["no_render"]:
        render_sheet(sheet, opt["prev"], opt["cols"], opt["fast"])
        print("apercu", opt["prev"], f"{time.time() - t0:.0f}s")


MODELS = []


def model(name, cat, fn, biomes, notes, col=None):
    MODELS.append(dict(name=name, cat=cat, fn=fn, biomes=biomes, notes=notes, col=col))


# ===== REGISTRY =====

model("phare_trapu_40", "phare", build_phare_trapu, ["cote_rocheuse"], "Phare rond trapu, pierre et chaux, toit d'ardoise.")
model("phare_tour_80", "phare", build_phare_tour, ["cote_rocheuse", "falaises_calcaires"], "Tour octogonale a bandes rouges.")
model("phare_fer_120", "phare", build_phare_fer, ["cote_rocheuse", "fjords"], "Phare de fer ajoure.")
model("epave_barque_14", "epave", wreck_barque, ["cote_rocheuse", "plages_dunes_cotieres"], "Petite epave de barque.")
model("epave_sloop_30", "epave", wreck_sloop, ["cote_rocheuse", "plages_dunes_cotieres"], "Epave de sloop, mat brise.")
model("epave_galion_60", "epave", wreck_galion, ["recifs", "cote_rocheuse"], "Epave de galion.")
model("epave_vaisseau_100", "epave", wreck_vaisseau, ["recifs", "plages_dunes_cotieres"], "Epave de vaisseau de ligne.")
model("ponton_droit_16", "ponton", ponton_droit, ["cote_rocheuse", "vallee_fluviale", "lacs_altitude", "marais_tempere"], "Module de ponton droit 16 x 5, pilotis, cordages, tonneaux, filet, lanterne.")
model("ponton_angle_12", "ponton", ponton_angle, ["cote_rocheuse", "vallee_fluviale", "lacs_altitude"], "Module de ponton en angle droit.")
model("ponton_embarcadere_24", "ponton", ponton_t, ["cote_rocheuse", "fjords", "plages_dunes_cotieres"], "Embarcadere en T avec bittes et lanterne.")
model("pilotis_groupe", "ponton", pilotis_groupe, ["cote_rocheuse", "mangrove", "marais_tempere", "recifs"], "Groupe de pilotis, balanes, entretoises, filet.")
model("cabane_pecheur_pilotis", "cabane", cabane_pecheur, ["cote_rocheuse", "vallee_fluviale", "lacs_altitude", "fjords"], "Cabane de pecheur sur pilotis, bardeaux, filets, poissons secs.")
model("cabane_marais_pilotis", "cabane", cabane_marais, ["marais_tempere", "mangrove"], "Cabane de marais, toit de chaume epais, pilotis de travers.")
model("barque_pecheur_12", "bateau", barque_pecheur, ["cote_rocheuse", "plages_dunes_cotieres", "vallee_fluviale"], "Barque de peche a clin tiree sur la plage : bancs, avirons, nasse, lanterne.")
model("canoe_8", "bateau", canoe_8, ["vallee_fluviale", "lacs_altitude", "marais_tempere", "mangrove"], "Canoe sur tasseaux avec pagaies.")
model("ancre_12", "ancre", ancre_12, ["cote_rocheuse", "plages_dunes_cotieres", "recifs"], "Grande ancre a jas de bois plantee dans le sable, chaine et cordage.")
model("bouee_cloche_15", "bouee", bouee_cloche, ["cote_rocheuse", "recifs", "plages_dunes_cotieres"], "Bouee a cloche et feu sur sa tour d'acier.")
model("bouees_flotteurs", "bouee", bouees_flotteurs, ["cote_rocheuse", "plages_dunes_cotieres", "archipel_tropical"], "Tas de flotteurs et filet echoues.")
model("tonneaux_port", "port", tonneaux_port, ["cote_rocheuse", "plages_dunes_cotieres", "vallee_fluviale"], "Palette de tonneaux de port, debout, couches et empiles.")
model("caisses_port", "port", caisses_port, ["cote_rocheuse", "plages_dunes_cotieres", "vallee_fluviale"], "Caisses, sacs, bache et cordages sur palette.")

if __name__ == "__main__":
    main()
