"""Decor des biomes arides d'Orrevane (Blender 5.3, bpy) : cactus, squelettes, ruines ensablees, dunes,
falaises troglodytes, termitieres, kourganes, yourtes et tentes, enclos, oasis, epaves, obelisques, croutes de sel.

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/aride.py -- --fast
    bash tools/blender_run.sh art/blender/carte/aride.py -- --only yourte_nomade_a,puits_oasis --no-render
    bash tools/blender_run.sh art/blender/carte/aride.py

Options : --only a,b  --no-render  --fast (detail reduit, rendu rapide)  --prev-out <png>  --cols N

Sortie : art/export/carte/aride/<Nom>.glb + <Nom>_LOD1.glb + manifeste.json, art/preview/carte/aride.png.
Pieces (une piece = un materiau uniforme, sans texture ni vertex color), au plus 6 par modele :
    Sand (sable, terre, paille, herbe seche)   Rock / RockB (gres : deux tons, strates)   Wood (bois)
    Wall (briques de terre, enduit)   Roof (toile, feutre)   Trim (os, fer, cordes, epines)
    Accent (fleurs, ocre, tapis, tuiles)   Moss (chair verte des cactus et plantes)
1 unite = 1 stud, Z haut, pied du modele a z = 0, centre en (0, 0).
Graine par modele : random.Random("<nom>-1") ; meme graine = meme GLB.
"""
import json
import math
import os
import random
import sys
import time
import zlib

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
sys.path.insert(0, BLENDER_DIR)
from common import reset, srgb_to_linear  # noqa: E402
from trees import Part, export_glb, instantiate  # noqa: E402

ART = os.path.dirname(BLENDER_DIR)
OUT = os.path.join(ART, "export", "carte", "aride")
PREVIEW = os.path.join(ART, "preview", "carte", "aride.png")
TAU = math.tau
PI = math.pi
PART_TRI_LIMIT = 10000
MODEL_TRI_LIMIT = 20000
Z = Vector((0, 0, 1))
FAST = False

# ---------------------------------------------------------------------------------------------
# Palettes de reference (teintees ensuite par biome via Color)
# ---------------------------------------------------------------------------------------------
SAND = (226, 200, 146)
SAND_D = (190, 158, 108)
ROCK = (198, 128, 80)
ROCK_B = (156, 92, 58)
STONE = (190, 176, 150)
STONE_B = (150, 136, 112)
WOOD = (122, 84, 54)
WALL = (214, 176, 128)
CANVAS = (228, 214, 184)
BONE = (236, 228, 206)
IRON = (74, 70, 72)
GREEN = (86, 140, 72)
SPINE = (240, 230, 196)

BIOME_SLUGS = set("""prairie_vallonnee bocage_agricole foret_feuillus foret_coniferes vallee_fluviale marais_tempere
lande_bruyere falaises_calcaires taiga toundra glacier hauts_pics_enneiges foret_givree fjords desert_dunes
desert_rocheux canyons_mesas savane steppe oasis salines jungle mangrove foret_bambous archipel_tropical
foret_nuages volcan_actif plaine_cendres champs_geothermiques plateau_foudroye foret_petrifiee cote_rocheuse
plages_dunes_cotieres recifs lacs_altitude grottes_cristallines gouffres_profonds foret_champignons bois_feerique
iles_flottantes terres_corrompues champ_bataille_ancien""".split())
ALLOWED_PARTS = {"Sand", "Rock", "RockB", "Wood", "Wall", "Roof", "Trim", "Accent", "Moss"}


def D(n, lo=3):
    """Detail : reduit en mode --fast."""
    return max(lo, int(n * 0.6)) if FAST else n


# ---------------------------------------------------------------------------------------------
# Outils numeriques
# ---------------------------------------------------------------------------------------------
def clamp(x, a=0.0, b=1.0):
    return a if x < a else b if x > b else x


def sstep(a, b, x):
    t = clamp((x - a) / (b - a)) if b != a else 0.0
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def nz(x, y, z, s=0):
    return noise.noise(Vector((x + s * 13.17, y + s * 7.31, z + s * 3.77)))


def fbm(x, y, z, s=0, octaves=3):
    a, f, t, norm = 1.0, 1.0, 0.0, 0.0
    for i in range(octaves):
        t += a * nz(x * f, y * f, z * f, s + i * 5)
        norm += a
        a *= 0.5
        f *= 2.03
    return t / norm


def ridged(x, y, z, s=0, octaves=3):
    """Arete de bruit : 1 sur les crêtes, 0 dans les creux."""
    a, f, t, norm = 1.0, 1.0, 0.0, 0.0
    for i in range(octaves):
        t += a * (1 - abs(nz(x * f, y * f, z * f, s + i * 7)) * 1.6)
        norm += a
        a *= 0.5
        f *= 2.1
    return clamp(t / norm, 0, 1)


def rotx(a):
    return Matrix.Rotation(a, 3, "X")


def roty(a):
    return Matrix.Rotation(a, 3, "Y")


def rotz(a):
    return Matrix.Rotation(a, 3, "Z")


# ---------------------------------------------------------------------------------------------
# Modele : un ensemble de pieces
# ---------------------------------------------------------------------------------------------
class Model:
    def __init__(self, name, pal, smooth=()):
        self.name = name
        self.rng = random.Random(f"{name}-1")
        self.s = zlib.crc32(name.encode()) % 991
        assert set(pal) <= ALLOWED_PARTS, pal
        self.p = {k: Part(k, rgb, k in smooth) for k, rgb in pal.items()}

    def __getitem__(self, k):
        return self.p[k]

    def uni(self, a, b):
        return self.rng.uniform(a, b)


def pad_pal(**kw):
    return dict(kw)


# ---------------------------------------------------------------------------------------------
# Primitives : toutes ecrivent directement dans un Part (bmesh) ; les solides sont orientes vers l'exterieur
# ---------------------------------------------------------------------------------------------
def mkface(part, vs, hint=None):
    out = []
    for v in vs:
        if not out or out[-1] is not v:
            out.append(v)
    if len(out) > 1 and out[0] is out[-1]:
        out.pop()
    if len(out) < 3:
        return None
    try:
        f = part.bm.faces.new(out)
    except ValueError:
        return None
    if hint is not None:
        f.normal_update()
        if f.normal.dot(hint) < 0:
            f.normal_flip()
    return f


def orient(part, faces):
    fl = [f for f in faces if f is not None and f.is_valid]
    if fl:
        bmesh.ops.recalc_face_normals(part.bm, faces=fl)


def verts_faces(vs):
    return list({f for v in vs for f in v.link_faces})


def pv(part, p):
    return part.bm.verts.new(p)


def poly(part, pts, hint=None):
    return mkface(part, [pv(part, p) for p in pts], hint)


def quad(part, a, b, c, d, hint=None):
    return poly(part, [a, b, c, d], hint)


def box(part, c, size, yaw=0.0, rot=None, jit=0.0, rng=None):
    """Boite centree en c ; jit = bruit sur les sommets (taille de pierre taillee a la main)."""
    m = Matrix.Translation(Vector(c)) @ Matrix.Rotation(yaw, 4, "Z")
    if rot is not None:
        m = m @ rot.to_4x4()
    m = m @ Matrix.Diagonal((size[0], size[1], size[2], 1))
    r = bmesh.ops.create_cube(part.bm, size=1.0, matrix=m)
    vs = r["verts"]
    if jit and rng is not None:
        for v in vs:
            v.co += Vector((rng.uniform(-jit, jit), rng.uniform(-jit, jit), rng.uniform(-jit, jit)))
    orient(part, verts_faces(vs))
    return vs


def beam(part, a, b, w, t=None, up=(0, 0, 1), jit=0.0, rng=None):
    """Poutre de a vers b, section w x t (t = w par defaut)."""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-5:
        return []
    x = d / L
    y = Vector(up).cross(x)
    if y.length < 1e-3:
        y = Vector((0, 1, 0)).cross(x)
    y.normalize()
    z = x.cross(y)
    c = (a + b) / 2
    m = Matrix(((x.x, y.x, z.x, c.x), (x.y, y.y, z.y, c.y), (x.z, y.z, z.z, c.z), (0, 0, 0, 1)))
    m = m @ Matrix.Diagonal((L, w, t if t is not None else w, 1))
    r = bmesh.ops.create_cube(part.bm, size=1.0, matrix=m)
    vs = r["verts"]
    if jit and rng is not None:
        for v in vs:
            v.co += Vector((rng.uniform(-jit, jit), rng.uniform(-jit, jit), rng.uniform(-jit, jit)))
    orient(part, verts_faces(vs))
    return vs


def lathe(part, rows, sides=12, c=(0, 0, 0), yaw=0.0, mod=None, caps=(True, True), sc=(1.0, 1.0), shear=(0.0, 0.0),
          zmod=None):
    """Solide de revolution. rows = [(z, r)] ; mod(a, z, i) -> facteur de rayon ; sc = echelle x,y ; shear = deport par z."""
    bm = part.bm
    cx, cy, cz = c
    rings = []
    for i, (z, r) in enumerate(rows):
        if r < 1e-4:
            rings.append([bm.verts.new((cx + shear[0] * z, cy + shear[1] * z, cz + z))] * sides)
            continue
        ring = []
        for k in range(sides):
            a = k / sides * TAU
            rr = r * (mod(a, z, i) if mod else 1.0)
            zz = z + (zmod(a, z, i) if zmod else 0.0)
            ring.append(bm.verts.new((cx + shear[0] * z + math.cos(a + yaw) * rr * sc[0],
                                      cy + shear[1] * z + math.sin(a + yaw) * rr * sc[1], cz + zz)))
        rings.append(ring)
    faces = []
    for i in range(len(rows) - 1):
        for k in range(sides):
            j = (k + 1) % sides
            faces.append(mkface(part, [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]))
    if caps[0] and rows[0][1] > 1e-4:
        faces.append(mkface(part, rings[0]))
    if caps[1] and rows[-1][1] > 1e-4:
        faces.append(mkface(part, rings[-1]))
    orient(part, faces)
    return rings


def sweep(part, pts, radii, sides=8, mod=None, caps=("dome", "dome"), flat=1.0):
    """Tube a rayon variable le long d'une polyligne. Retourne (anneaux, reperes)."""
    bm = part.bm
    pts = [Vector(p) for p in pts]
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    side = tans[0].orthogonal().normalized()
    rings, frames = [], []
    for i in range(n):
        t = tans[i]
        side = (side - t * side.dot(t)).normalized()
        oth = t.cross(side)
        ring = []
        for k in range(sides):
            a = k / sides * TAU
            rr = max(radii[i], 0.02) * (mod(a, i) if mod else 1.0)
            ring.append(bm.verts.new(pts[i] + side * math.cos(a) * rr + oth * math.sin(a) * rr * flat))
        rings.append(ring)
        frames.append((t, side, oth))
    faces = []
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            faces.append(mkface(part, [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]))
    for e, d in ((0, -1), (n - 1, 1)):
        kind = caps[0 if e == 0 else 1]
        if kind is None:
            continue
        t, side, oth = frames[e]
        r = max(radii[e], 0.02)
        if kind == "flat":
            faces.append(mkface(part, rings[e]))
        else:
            r2 = [bm.verts.new(pts[e] + t * d * r * 0.5 + side * math.cos(k / sides * TAU) * r * 0.68
                               + oth * math.sin(k / sides * TAU) * r * 0.68 * flat) for k in range(sides)]
            ap = bm.verts.new(pts[e] + t * d * r * 0.86)
            for k in range(sides):
                j = (k + 1) % sides
                faces.append(mkface(part, [rings[e][k], rings[e][j], r2[j], r2[k]]))
                faces.append(mkface(part, [r2[k], r2[j], ap]))
    orient(part, faces)
    return rings, frames


def cyl(part, a, b, r1, r2, sides=8, caps=True):
    return sweep(part, [a, b], [r1, r2], sides=sides, caps=("flat", "flat") if caps else (None, None))


def blob(part, c, radii, sub=2, rough=0.2, seed=0, floor=None, freq=1.6, rot=None, post=None):
    """Ellipsoide cabosse (icosphere + bruit)."""
    g = bmesh.ops.create_icosphere(part.bm, subdivisions=sub, radius=1.0)
    vs = g["verts"]
    c = Vector(c)
    for v in vs:
        d = v.co.normalized()
        k = 1 + nz(d.x * freq, d.y * freq, d.z * freq, seed) * rough
        p = Vector((d.x * radii[0] * k, d.y * radii[1] * k, d.z * radii[2] * k))
        if rot is not None:
            p = rot @ p
        p += c
        if post is not None:
            p = post(p)
        if floor is not None and p.z < floor:
            p.z = floor
        v.co = p
    return vs


def hfield(part, xs, ys, fn, hint=Z, pick=None):
    """Champ de hauteur. pick(cx, cy, cz) -> Part cible facultatif."""
    H = [[fn(x, y) for x in xs] for y in ys]
    cache = {}

    def vert(pt, i, j):
        key = (pt.name, i, j)
        if key not in cache:
            cache[key] = pt.bm.verts.new((xs[i], ys[j], H[j][i]))
        return cache[key]

    for j in range(len(ys) - 1):
        for i in range(len(xs) - 1):
            tgt = part
            if pick is not None:
                tgt = pick((xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2,
                           (H[j][i] + H[j][i + 1] + H[j + 1][i] + H[j + 1][i + 1]) / 4)
            mkface(tgt, [vert(tgt, i, j), vert(tgt, i + 1, j), vert(tgt, i + 1, j + 1), vert(tgt, i, j + 1)], hint)
    return H


def tuft(part, p, n, length, rng, prongs=3, width=0.16):
    """Epines : petits triangles qui partent de p dans la direction n."""
    n = Vector(n).normalized()
    u = n.orthogonal().normalized()
    v = n.cross(u)
    for k in range(prongs):
        a = rng.uniform(0, TAU)
        spread = rng.uniform(0.25, 0.7)
        d = (n + (u * math.cos(a) + v * math.sin(a)) * spread).normalized()
        tip = Vector(p) + d * length * rng.uniform(0.7, 1.1)
        w = (u * math.cos(a + 1.57) + v * math.sin(a + 1.57)) * width
        mkface(part, [pv(part, Vector(p) + w), pv(part, Vector(p) - w), pv(part, tip)], d)


def stud(part, p, n, s=0.18, h=0.12):
    """Clou ou rivet : petite pyramide posee sur la face de normale n."""
    n = Vector(n).normalized()
    u = n.orthogonal().normalized()
    v = n.cross(u)
    p = Vector(p)
    base = [p + (u * a + v * b) * s for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    ap = pv(part, p + n * h)
    vs = [pv(part, q) for q in base]
    fl = [mkface(part, [vs[k], vs[(k + 1) % 4], ap]) for k in range(4)]
    orient(part, fl)


def flower(part, p, n, r, rng, petals=6, rise=0.35):
    """Fleur : petales en losange evases + coeur."""
    p = Vector(p)
    n = Vector(n).normalized()
    u = n.orthogonal().normalized()
    v = n.cross(u)
    a0 = rng.uniform(0, TAU)
    for k in range(petals):
        a = a0 + k / petals * TAU
        d = u * math.cos(a) + v * math.sin(a)
        side = n.cross(d) * r * 0.3
        base = p + d * r * 0.12
        mid = p + d * r * 0.55 + n * r * rise * 0.5
        tip = p + d * r * 1.0 + n * r * rise
        mkface(part, [pv(part, base), pv(part, mid + side), pv(part, tip), pv(part, mid - side)], n)
        mkface(part, [pv(part, base), pv(part, mid - side), pv(part, tip), pv(part, mid + side)], -n)


def rubble(m, part, n, cx, cy, spread, size, rng=None, rough=0.3, zmax=0.0):
    rng = rng or m.rng
    for _ in range(n):
        a = rng.uniform(0, TAU)
        d = spread * math.sqrt(rng.random())
        s = size * rng.uniform(0.45, 1.1)
        blob(part, (cx + math.cos(a) * d, cy + math.sin(a) * d, s * 0.25 + zmax), (s * rng.uniform(0.9, 1.4), s * rng.uniform(0.8, 1.2), s * 0.62),
             sub=1, rough=rough, seed=rng.randint(0, 99), floor=0.0, rot=rotz(rng.uniform(0, TAU)))


def drift(part, c, rx, ry, h, seed, sub=2, rot=None):
    """Banc de sable : demi-ellipsoide aplati, bord au sol."""
    return blob(part, (c[0], c[1], 0), (rx, ry, h), sub=D(sub, 1), rough=0.16, seed=seed, floor=0.0, rot=rot, freq=1.2)


def redistribute(tmp, targets, pickfn):
    """Repartit les faces de `tmp` dans `targets` selon pickfn(centre) -> indice."""
    for f in tmp.bm.faces:
        c = f.calc_center_median()
        tgt = targets[pickfn(c)]
        mkface(tgt, [tgt.bm.verts.new(v.co) for v in f.verts], f.normal)
    tmp.bm.clear()


def strata_pick(period, seed, warp=1.6, freq=0.08, frac_b=0.4):
    """Indice 0/1 selon la bande de strate (Rock / RockB)."""
    def pick(c):
        band = math.floor((c.z + warp * nz(c.x * freq, c.y * freq, 0, seed)) / period)
        return 1 if ((band * 2654435761 + seed * 40503) % 1000) / 1000 < frac_b else 0
    return pick


def import_parts(dst, src, M=None, shift=(0, 0, 0)):
    """Copie les faces d'un Model dans un autre, avec matrice 3x3 M et decalage."""
    sh = Vector(shift)
    for k, sp in src.p.items():
        if k not in dst.p:
            continue
        tp = dst.p[k]
        cache = {}
        for f in sp.bm.faces:
            vs = []
            for v in f.verts:
                if v not in cache:
                    co = (M @ v.co if M is not None else v.co.copy()) + sh
                    cache[v] = tp.bm.verts.new(co)
                vs.append(cache[v])
            try:
                nf = tp.bm.faces.new(vs)
                nf.normal_update()
            except ValueError:
                pass
        sp.bm.clear()


def lines_between(lo, hi, step, extra):
    ex = sorted({round(e, 4) for e in extra if lo + 1e-3 < e < hi - 1e-3})
    n = max(1, int(round((hi - lo) / step)))
    base = [lo + (hi - lo) * i / n for i in range(1, n)]
    base = [b for b in base if all(abs(b - e) > step * 0.45 for e in ex)]
    return [lo] + sorted(base + ex) + [hi]


def facade(pick, us, vs, surf, openings, depth, rim, back, rng):
    """Surface quadrillee `surf(u, v) -> (P, inward)` percee d'ouvertures (u0, u1, v0, v1) avec ebrasements et fond."""
    pos = {}

    def P(i, j):
        if (i, j) not in pos:
            pos[(i, j)] = surf(us[i], vs[j])
        return pos[(i, j)]

    vc = {}

    def vert(part, i, j):
        key = (part.name, i, j)
        if key not in vc:
            vc[key] = part.bm.verts.new(P(i, j)[0])
        return vc[key]

    def inside(uc, vcc):
        return any(o[0] < uc < o[1] and o[2] < vcc < o[3] for o in openings)

    for j in range(len(vs) - 1):
        for i in range(len(us) - 1):
            uc, vcc = (us[i] + us[i + 1]) / 2, (vs[j] + vs[j + 1]) / 2
            if inside(uc, vcc):
                continue
            part = pick(uc, vcc)
            hint = -P(i, j)[1]
            mkface(part, [vert(part, i, j), vert(part, i + 1, j), vert(part, i + 1, j + 1), vert(part, i, j + 1)], hint)
    infos = []
    for (u0, u1, v0, v1) in openings:
        iu0, iu1 = min(range(len(us)), key=lambda k: abs(us[k] - u0)), min(range(len(us)), key=lambda k: abs(us[k] - u1))
        jv0, jv1 = min(range(len(vs)), key=lambda k: abs(vs[k] - v0)), min(range(len(vs)), key=lambda k: abs(vs[k] - v1))
        loop = [(i, jv0) for i in range(iu0, iu1 + 1)] + [(iu1, j) for j in range(jv0 + 1, jv1 + 1)] + \
               [(i, jv1) for i in range(iu1 - 1, iu0 - 1, -1)] + [(iu0, j) for j in range(jv1 - 1, jv0, -1)]
        fronts = [P(i, j)[0] for i, j in loop]
        inward = P(iu0, jv0)[1]
        backs = [P(i, j)[0] + P(i, j)[1] * (depth * rng.uniform(0.9, 1.12)) for i, j in loop]
        cen = sum(fronts, Vector()) / len(fronts)
        for k in range(len(loop)):
            k2 = (k + 1) % len(loop)
            pts = [fronts[k], fronts[k2], backs[k2], backs[k]]
            qc = sum(pts, Vector()) / 4
            poly(rim, pts, cen - qc)
        poly(back, backs, -inward)
        infos.append({"front": fronts, "back": backs, "center": cen, "inward": inward, "u": (u0, u1), "v": (v0, v1),
                      "depth": depth})
    return infos


def finish(m):
    """Pose au sol (z >= 0), recentre en xy, nettoie."""
    xs, ys, zs = [], [], []
    for p in m.p.values():
        for v in p.bm.verts:
            if v.co.z < 0:
                v.co.z = 0.0
            xs.append(v.co.x)
            ys.append(v.co.y)
            zs.append(v.co.z)
    if xs:
        cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        for p in m.p.values():
            for v in p.bm.verts:
                v.co.x -= cx
                v.co.y -= cy
    return m


# =============================================================================================
# CACTUS
# =============================================================================================
def ribbed(m, pts, radii, ribs, amp, spine_step=2, spine_len=0.9, caps=("dome", "dome"), flat=1.0, spines=True):
    """Colonne a cotes (Moss) avec touffes d'epines sur les aretes (Trim)."""
    spc = 3
    sides = ribs * spc

    def mod(a, i):
        return 1 - amp + amp * abs(math.cos(ribs * a / 2)) ** 0.55

    rings, frames = sweep(m["Moss"], pts, radii, sides, mod, caps, flat)
    if spines:
        for i in range(1, len(pts) - (1 if caps[1] else 0), spine_step):
            for j in range(ribs):
                v = rings[i][j * spc]
                n = (v.co - Vector(pts[i])).normalized()
                tuft(m["Trim"], v.co, n + Vector((0, 0, 0.18)), spine_len, m.rng, 3)
    return rings


def arm_path(base, d, out_len, rb, up_len, steps=5):
    base, d = Vector(base), Vector(d).normalized()
    pts = [base, base + d * out_len * 0.5]
    for k in range(1, steps + 1):
        th = k / steps * PI / 2
        pts.append(base + d * (out_len * 0.5 + rb * math.sin(th)) + Z * (rb * (1 - math.cos(th))))
    top = pts[-1]
    pts += [top + Z * up_len * 0.4, top + Z * up_len * 0.75, top + Z * up_len]
    return pts


def cactus_ground(m, rx, seed):
    drift(m["Sand"], (0, 0), rx, rx * 0.9, 0.7, seed, sub=2)
    rubble(m, m["Rock"], 4, 0, 0, rx * 0.9, 0.9)


def build_cactus_colonne():
    m = Model("cactus_colonne", {"Moss": GREEN, "Trim": SPINE, "Accent": (232, 96, 122), "Sand": SAND, "Rock": ROCK}, smooth=("Moss",))
    rng = m.rng
    H = 30.0
    n = 11
    pts = [Vector((math.sin(i * 0.5) * 0.35, math.cos(i * 0.4) * 0.3, H * i / (n - 1))) for i in range(n)]
    radii = [2.7 * (1 + 0.28 * (1 - i / (n - 1)) ** 4) * (0.82 if i == n - 1 else 1) for i in range(n)]
    ribbed(m, pts, radii, 12, 0.2)
    tips = [pts[-1] + Z * radii[-1]]
    for z0, ang, ol, up in ((10.5, 0.2, 6.5, 9.0), (15.0, 3.5, 5.5, 7.5)):
        b = Vector((pts[3][0], pts[3][1], z0))
        d = Vector((math.cos(ang), math.sin(ang), 0))
        ap = arm_path(b, d, ol, 3.0, up)
        ribbed(m, ap, [1.75] * (len(ap) - 1) + [1.45], 9, 0.2, spine_len=0.8)
        tips.append(ap[-1] + Z * 1.5)
    for t in tips:
        flower(m["Accent"], t, Vector((0, 0, 1)), 1.6, rng)
    cactus_ground(m, 5.5, m.s)
    return m


def build_cactus_candelabre():
    m = Model("cactus_candelabre", {"Moss": (74, 128, 84), "Trim": SPINE, "Accent": (214, 70, 60), "Sand": SAND, "Rock": ROCK}, smooth=("Moss",))
    rng = m.rng
    ribbed(m, [(0, 0, 0), (0, 0, 3), (0, 0, 6.5)], [3.0, 2.7, 2.4], 8, 0.3, spine_len=1.0)
    tips = []
    na = 7
    for i in range(na):
        ang = i / na * TAU + rng.uniform(-0.2, 0.2)
        d = Vector((math.cos(ang), math.sin(ang), 0))
        z0 = rng.uniform(2.5, 6.0)
        ap = arm_path((0, 0, z0), d, rng.uniform(4.5, 7.0), rng.uniform(2.0, 3.0), rng.uniform(7, 16))
        r = rng.uniform(1.35, 1.9)
        ribbed(m, ap, [r] * (len(ap) - 1) + [r * 0.8], 6, 0.3, spine_len=0.9)
        tips.append(ap[-1])
    for t in tips:
        if rng.random() < 0.6:
            blob(m["Accent"], t + Z * 1.9, (0.7, 0.7, 0.9), sub=1, rough=0.1, seed=rng.randint(0, 50))
    cactus_ground(m, 7.5, m.s)
    return m


def build_cactus_raquettes():
    m = Model("cactus_raquettes", {"Moss": (92, 146, 90), "Trim": SPINE, "Accent": (214, 52, 82), "Sand": SAND, "Rock": ROCK}, smooth=("Moss",))
    rng = m.rng
    rx, ry, rz = 2.7, 0.62, 3.5

    def pad(joint, R, size, depth):
        cen = joint + R @ Vector((0, 0, rz * size * 0.88))
        blob(m["Moss"], cen, (rx * size, ry * size, rz * size), sub=D(2, 1), rough=0.05, seed=rng.randint(0, 80), rot=R, freq=1.2)
        for _ in range(D(16, 6)):
            d = Vector((rng.uniform(-0.8, 0.8), rng.choice((-1, 1)), rng.uniform(-0.8, 0.8)))
            d = Vector((d.x, d.y * 1.4, d.z)).normalized()
            p = cen + R @ Vector((d.x * rx * size, d.y * ry * size, d.z * rz * size))
            tuft(m["Trim"], p, R @ d, 0.75 * size, rng, 3)
        if depth < 3:
            for sd in (-1, 1):
                if depth == 0 or rng.random() < 0.82:
                    cj = cen + R @ Vector((sd * 0.5 * rx * size, 0, 0.85 * rz * size))
                    R2 = R @ roty(sd * rng.uniform(0.35, 0.75)) @ rotz(rng.uniform(-0.6, 0.6)) @ rotx(rng.uniform(-0.3, 0.3))
                    pad(cj, R2, size * rng.uniform(0.78, 0.9), depth + 1)
        else:
            for sd in (-1, 1):
                if rng.random() < 0.8:
                    fp = cen + R @ Vector((sd * 0.45 * rx * size, 0, 0.95 * rz * size))
                    blob(m["Accent"], fp + Z * 0.5, (0.75, 0.75, 1.05), sub=1, rough=0.1, seed=rng.randint(0, 50), rot=R)

    pad(Vector((0, 0, 0)), roty(0.08), 1.0, 0)
    cactus_ground(m, 7.0, m.s)
    return m


def build_cactus_boule():
    m = Model("cactus_boule", {"Moss": (80, 134, 76), "Trim": (244, 226, 170), "Accent": (246, 200, 52), "Sand": SAND, "Rock": ROCK}, smooth=("Moss",))
    rng = m.rng
    R, Hh = 4.4, 7.4
    ribs = 14
    rows = []
    nr = 11
    for i in range(nr):
        t = i / (nr - 1)
        rows.append((t * Hh, R * (0.28 + 0.72 * math.sin(PI * (0.06 + 0.86 * t)) ** 0.75)))
    rows += [(Hh - 0.5, R * 0.34), (Hh - 1.0, R * 0.15), (Hh - 1.25, 0)]
    spc = 3

    def mod(a, z, i):
        return 0.86 + 0.14 * abs(math.cos(ribs * a / 2)) ** 0.55

    rings = lathe(m["Moss"], rows, ribs * spc, mod=mod, caps=(True, False))
    for i in range(2, nr + 1, 1):
        for j in range(ribs):
            v = rings[i][j * spc]
            n = Vector((v.co.x, v.co.y, 0)).normalized() + Vector((0, 0, 0.35 if i > nr - 3 else 0.05))
            tuft(m["Trim"], v.co, n, 1.0, rng, 3, 0.2)
    for k in range(7):
        a = k / 7 * TAU
        flower(m["Accent"], (math.cos(a) * 1.35, math.sin(a) * 1.35, Hh - 0.7), Vector((math.cos(a) * 0.25, math.sin(a) * 0.25, 1)), 0.95, rng, 6, 0.4)
    cactus_ground(m, 6.0, m.s)
    return m


def build_cactus_fleuri():
    m = Model("cactus_fleuri", {"Moss": (96, 150, 92), "Trim": SPINE, "Accent": (240, 96, 150), "Sand": SAND, "Rock": ROCK}, smooth=("Moss",))
    rng = m.rng
    for (x, y, H, r, lean) in ((0, 0, 16, 1.9, 0.05), (3.2, 1.0, 11, 1.5, 0.12), (-2.8, -1.6, 8.5, 1.3, -0.1), (1.2, -3.0, 6, 1.1, 0.08)):
        n = 7
        pts = [Vector((x + lean * H * i / (n - 1) + math.sin(i + x) * 0.15, y + math.cos(i * 0.7) * 0.15, H * i / (n - 1))) for i in range(n)]
        rad = [r * (1 + 0.15 * (1 - i / (n - 1)) ** 3) * (0.85 if i == n - 1 else 1) for i in range(n)]
        rings = ribbed(m, pts, rad, 9, 0.2, spine_len=0.8, spine_step=2)
        nf = 5 if H > 10 else 3
        for _ in range(nf):
            i = rng.randint(max(2, n - 4), n - 2)
            j = rng.randrange(9) * 3
            v = rings[i][j]
            nrm = (v.co - pts[i]).normalized()
            flower(m["Accent"], v.co + nrm * 0.1, nrm + Vector((0, 0, 0.5)), rng.uniform(1.0, 1.5), rng, 7, 0.4)
        flower(m["Accent"], pts[-1] + Z * rad[-1] * 0.9, Z, 1.4, rng, 8, 0.4)
    cactus_ground(m, 6.5, m.s)
    return m


def build_cactus_amas_fleuri():
    m = Model("cactus_amas_fleuri", {"Moss": (88, 140, 80), "Trim": SPINE, "Accent": (250, 120, 70), "Sand": SAND, "Rock": ROCK}, smooth=("Moss",))
    rng = m.rng
    pos = [(0, 0, 3.0), (3.6, 1.2, 2.3), (-3.2, 1.6, 2.2), (1.4, -3.4, 2.5), (-2.2, -3.0, 1.7), (4.4, -2.2, 1.6), (-0.8, 3.8, 1.5)]
    ribs, spc = 11, 3
    for (x, y, R) in pos:
        rows = [(0, R * 0.55)] + [(R * 1.6 * t, R * (0.5 + 0.5 * math.sin(PI * (0.1 + 0.8 * t)) ** 0.7)) for t in (0.2, 0.45, 0.7, 0.95)]
        Hh = R * 1.6
        rows += [(Hh - 0.1, R * 0.3), (Hh - 0.35, 0)]
        mod = lambda a, z, i: 0.86 + 0.14 * abs(math.cos(ribs * a / 2)) ** 0.55
        rings = lathe(m["Moss"], rows, ribs * spc, c=(x, y, 0), mod=mod, caps=(True, False))
        for i in (1, 2, 3, 4):
            for j in range(ribs):
                v = rings[i][j * spc]
                n = Vector((v.co.x - x, v.co.y - y, 0.1)).normalized()
                tuft(m["Trim"], v.co, n, 0.55, rng, 2, 0.12)
        flower(m["Accent"], (x, y, Hh + 0.1), Z, R * 0.95, rng, 9, 0.55)
        if R > 2:
            flower(m["Accent"], (x + R * 0.7, y, Hh * 0.8), (1, 0, 0.6), R * 0.6, rng, 7, 0.4)
    cactus_ground(m, 8.0, m.s)
    return m


# =============================================================================================
# SQUELETTES
# =============================================================================================
def bone_pal():
    return {"Trim": BONE, "RockB": (58, 46, 40), "Sand": SAND, "Rock": ROCK}


def long_bone(part, a, b, r, rng):
    a, b = Vector(a), Vector(b)
    d = b - a
    pts = [a + d * t for t in (0.0, 0.1, 0.5, 0.9, 1.0)]
    sweep(part, pts, [r * 1.35, r * 0.95, r * 0.72, r * 0.95, r * 1.35], sides=6, caps=("dome", "dome"))
    for e in (a, b):
        blob(part, e, (r * 1.6, r * 1.5, r * 1.5), sub=1, rough=0.18, seed=rng.randint(0, 60))


def ribcage(m, x0, n, step, Ry, Rz, zc, r, rng, broken=0.3, max_th=0.86):
    part = m["Trim"]
    for i in range(n):
        x = x0 + i * step
        t = (i + 0.5) / n
        s = 0.5 + 0.5 * math.sin(PI * t) ** 0.7
        for sd in (-1, 1):
            th_end = max_th * PI * (rng.uniform(0.45, 0.95) if rng.random() < broken else 1.0)
            K = 9
            pts, rad = [], []
            for k in range(K + 1):
                th = th_end * k / K
                pts.append(Vector((x + 0.3 * step * math.sin(th), sd * Ry * s * math.sin(th), zc + Rz * s * math.cos(th))))
                rad.append(r * (1 - 0.55 * k / K))
            sweep(part, pts, rad, sides=5, caps=(None, "dome"))
    return lambda x: zc + Rz * (0.5 + 0.5 * math.sin(PI * clamp((x - x0) / (n * step))) ** 0.7)


def spine_chain(m, x0, x1, ztop, r, rng, spacing=None, process=True):
    part = m["Trim"]
    spacing = spacing or r * 2.6
    n = max(2, int(abs(x1 - x0) / spacing))
    for i in range(n + 1):
        x = lerp(x0, x1, i / n)
        z = ztop(x) + r * 0.2
        blob(part, (x, 0, z), (spacing * 0.42, r * 1.5, r * 1.25), sub=1, rough=0.2, seed=rng.randint(0, 60))
        if process:
            beam(part, (x, 0, z + r * 0.5), (x + 0.1 * r, 0, z + r * 2.4), r * 0.55, r * 0.3)


def skull_beast(m, c, scale, yaw, horns="ox", tusks=False):
    part, dark = m["Trim"], m["RockB"]
    rng = m.rng
    R3 = rotz(yaw)

    def T(p):
        return Vector(c) + R3 @ (Vector(p) * scale)

    blob(part, T((0, 0, 1.2)), (1.5 * scale, 1.1 * scale, 1.0 * scale), sub=D(2, 1), rough=0.12, seed=3, rot=R3)
    sweep(part, [T((1.0, 0, 1.0)), T((2.6, 0, 0.8)), T((4.3, 0, 0.55))], [0.95 * scale, 0.72 * scale, 0.5 * scale], sides=7, caps=(None, "flat"), flat=0.85)
    for sd in (-1, 1):
        sweep(part, [T((0.9, sd * 0.5, 0.05)), T((2.4, sd * 0.42, 0.0)), T((3.9, sd * 0.3, 0.15))], [0.4 * scale, 0.34 * scale, 0.26 * scale], sides=5, caps=("dome", "flat"))
        blob(dark, T((0.95, sd * 0.88, 1.4)), (0.34 * scale, 0.18 * scale, 0.36 * scale), sub=1, rough=0.05, seed=4, rot=R3)
        for k in range(6):
            x = 2.3 + k * 0.28
            box(part, T((x, sd * 0.36, 0.38)), (0.16 * scale, 0.1 * scale, 0.3 * scale), yaw=yaw)
        if horns == "ox":
            pts = [T((0.2, sd * 0.85, 1.85)), T((0.2, sd * 1.9, 2.15)), T((0.55, sd * 2.9, 2.8)), T((1.1, sd * 3.3, 3.8)), T((1.5, sd * 3.2, 4.6))]
            sweep(part, pts, [0.42 * scale, 0.36 * scale, 0.28 * scale, 0.2 * scale, 0.1 * scale], sides=6, caps=("flat", "dome"), flat=0.85)
        elif horns == "lyre":
            pts = [T((0.2, sd * 0.6, 2.0)), T((0.1, sd * 0.9, 3.2)), T((-0.2, sd * 1.5, 4.4)), T((0.2, sd * 1.7, 5.4)), T((0.8, sd * 1.4, 6.2))]
            sweep(part, pts, [0.3 * scale, 0.26 * scale, 0.2 * scale, 0.14 * scale, 0.06 * scale], sides=6, caps=("flat", "dome"))
        if tusks:
            pts = [T((3.7, sd * 0.45, 0.1)), T((4.6, sd * 0.9, -0.5)), T((5.6, sd * 1.2, 0.0)), T((6.4, sd * 1.2, 1.1)), T((6.6, sd * 1.0, 2.0))]
            sweep(part, pts, [0.42 * scale, 0.36 * scale, 0.28 * scale, 0.18 * scale, 0.05 * scale], sides=6, caps=("flat", "dome"))
    blob(dark, T((4.25, 0, 0.7)), (0.22 * scale, 0.4 * scale, 0.22 * scale), sub=1, rough=0.05, seed=5, rot=R3)
    # arcade zygomatique
    for sd in (-1, 1):
        sweep(part, [T((2.2, sd * 0.55, 0.7)), T((1.4, sd * 1.05, 0.9)), T((0.7, sd * 1.0, 1.0))], [0.2 * scale] * 3, sides=5, caps=("dome", "dome"))


def build_squelette_bete():
    m = Model("squelette_bete", bone_pal())
    rng = m.rng
    drift(m["Sand"], (-1.5, 0), 10.5, 6.2, 2.1, m.s)
    drift(m["Sand"], (7.8, 0.6), 4.0, 3.4, 1.0, m.s + 1)
    ztop = ribcage(m, -4.2, 10, 0.72, 2.2, 2.7, 3.5, 0.2, rng)
    spine_chain(m, -10.5, 4.8, lambda x: max(ztop(x), 3.6) if -4.2 < x < 3 else 3.5 - 0.06 * abs(x + 6), 0.38, rng)
    # bassin
    for sd in (-1, 1):
        sweep(m["Trim"], [Vector((-8.4, sd * 0.4, 3.2)), Vector((-8.8, sd * 1.7, 2.2)), Vector((-8.0, sd * 2.5, 0.9))], [0.5, 0.42, 0.3], sides=5, caps=("dome", "dome"))
        long_bone(m["Trim"], (-6.8, sd * 1.8, 0.7), (-6.0 + sd, sd * 4.8, 0.5), 0.25, rng)
    long_bone(m["Trim"], (-1.5, 3.0, 0.9), (1.4, 5.4, 2.6), 0.32, rng)
    long_bone(m["Trim"], (2.2, -3.2, 0.5), (4.6, -5.5, 0.8), 0.3, rng)
    long_bone(m["Trim"], (-12.5, 1.2, 0.5), (-10.2, 0.2, 0.9), 0.14, rng)
    skull_beast(m, (7.4, 0.2, 0.9), 1.0, 0.4, "ox")
    rubble(m, m["Rock"], 5, 0, 0, 9, 0.8)
    return m


def build_squelette_gazelle():
    m = Model("squelette_gazelle", bone_pal())
    rng = m.rng
    drift(m["Sand"], (-0.5, 0), 6.5, 4.4, 1.5, m.s)
    ztop = ribcage(m, -2.6, 8, 0.52, 1.5, 1.9, 2.5, 0.13, rng, broken=0.4)
    spine_chain(m, -6.0, 3.0, lambda x: 2.5 + (ztop(x) - 2.5 if -2.6 < x < 1.6 else -0.05 * abs(x)), 0.26, rng)
    for sd in (-1, 1):
        long_bone(m["Trim"], (-5.0, sd * 1.5, 1.6), (-4.0, sd * 3.2, 0.5), 0.2, rng)
        long_bone(m["Trim"], (-4.0, sd * 3.2, 0.5), (-1.4, sd * 5.4, 0.35), 0.15, rng)
        long_bone(m["Trim"], (1.8, sd * 1.4, 1.5), (2.8, sd * 3.2, 0.4), 0.15, rng)
        long_bone(m["Trim"], (2.8, sd * 3.2, 0.4), (4.6, sd * 5.0, 0.3), 0.12, rng)
    skull_beast(m, (4.8, -1.8, 0.4), 0.62, -0.7, "lyre")
    rubble(m, m["Rock"], 3, 0, 0, 5, 0.6)
    return m


def human_skull(m, c, scale, yaw, tilt=0.0):
    part, dark = m["Trim"], m["RockB"]
    rng = m.rng
    R3 = rotz(yaw) @ roty(tilt)

    def T(p):
        return Vector(c) + R3 @ (Vector(p) * scale)

    blob(part, T((0, 0, 2.4)), (2.4 * scale, 1.95 * scale, 2.25 * scale), sub=D(3, 2), rough=0.07, seed=7, rot=R3)
    blob(part, T((1.55, 0, 1.15)), (1.25 * scale, 1.45 * scale, 1.3 * scale), sub=D(2, 1), rough=0.1, seed=8, rot=R3)
    for sd in (-1, 1):
        blob(dark, T((2.15, sd * 0.85, 2.15)), (0.55 * scale, 0.62 * scale, 0.72 * scale), sub=1, rough=0.06, seed=9, rot=R3)
        sweep(part, [T((1.8, sd * 1.4, 1.5)), T((1.0, sd * 1.95, 1.8)), T((0.0, sd * 2.0, 1.9))], [0.28 * scale] * 3, sides=5, caps=("dome", "dome"))
        blob(part, T((0.4, sd * 1.95, 1.6)), (0.5 * scale, 0.3 * scale, 0.45 * scale), sub=1, rough=0.1, seed=10, rot=R3)
    blob(dark, T((2.7, 0, 1.45)), (0.4 * scale, 0.32 * scale, 0.55 * scale), sub=1, rough=0.05, seed=11, rot=R3)
    n = 12
    for k in range(n):
        y = (k - (n - 1) / 2) * 0.2
        box(part, T((2.7 - abs(y) * 0.45, y * 1.0, 0.52)), (0.22 * scale, 0.19 * scale, 0.5 * scale), yaw=yaw)
    # mandibule en U
    U = [(0.3, -1.7, 0.7), (1.2, -1.5, 0.15), (2.2, -0.85, -0.1), (2.55, 0.0, -0.15), (2.2, 0.85, -0.1), (1.2, 1.5, 0.15), (0.3, 1.7, 0.7)]
    sweep(part, [T(p) for p in U], [0.5 * scale] * 7, sides=6, caps=("dome", "dome"), flat=0.8)
    for k in range(10):
        y = (k - 4.5) * 0.19
        box(part, T((2.45 - abs(y) * 0.5, y, 0.05)), (0.2 * scale, 0.17 * scale, 0.36 * scale), yaw=yaw)


def build_squelette_geant():
    m = Model("squelette_geant", bone_pal())
    rng = m.rng
    drift(m["Sand"], (4.5, 0), 17.0, 9.0, 4.0, m.s)
    drift(m["Sand"], (-12.0, 0), 7.5, 6.0, 2.0, m.s + 1)
    ztop = ribcage(m, -1.0, 8, 1.75, 5.2, 5.8, 5.6, 0.55, rng, broken=0.35)
    spine_chain(m, -5, 18, lambda x: max(ztop(x), 5.6) - 0.5 if -1 < x < 13 else 5.6, 0.95, rng)
    # sternum
    for k in range(6):
        box(m["Trim"], (0.3 + k * 2.0, 0, 0.9), (1.6, 1.2, 0.5), yaw=0.04 * k, jit=0.1, rng=rng)
    human_skull(m, (-11.0, 0.0, 0.8), 1.6, 0.35, 0.18)
    # bras et main
    long_bone(m["Trim"], (4.0, 7.5, 1.4), (12.5, 10.0, 1.2), 0.55, rng)
    long_bone(m["Trim"], (12.5, 10.0, 1.2), (19.5, 11.2, 0.8), 0.42, rng)
    long_bone(m["Trim"], (12.8, 10.6, 1.0), (19.6, 12.6, 0.6), 0.34, rng)
    blob(m["Trim"], (21.2, 12.4, 0.9), (1.5, 1.8, 0.8), sub=1, rough=0.2, seed=2)
    for k in range(5):
        a = -0.5 + k * 0.28
        p0 = Vector((22.2, 12.4 + (k - 2) * 0.85, 0.7))
        pts = [p0, p0 + Vector((2.0 * math.cos(a), 1.0 * math.sin(a * 2), 0.0)), p0 + Vector((3.6 * math.cos(a), 2.2 * math.sin(a * 2), 0.1))]
        sweep(m["Trim"], pts, [0.34, 0.28, 0.2], sides=5, caps=("dome", "dome"))
    long_bone(m["Trim"], (8.0, -7.0, 1.4), (17.0, -9.0, 0.9), 0.75, rng)
    rubble(m, m["Rock"], 6, 4, 0, 14, 1.0)
    return m


def build_cotes_geantes():
    m = Model("cotes_geantes", bone_pal())
    rng = m.rng
    drift(m["Sand"], (0, 0), 16.0, 12.0, 3.0, m.s)
    n = 8
    zt = []
    for i in range(n):
        x = (i - (n - 1) / 2) * 3.6
        t = (i + 0.5) / n
        s = 0.62 + 0.38 * math.sin(PI * t) ** 0.6
        lean = 0.5 * (i - n / 2) / n
        end = rng.choice((1.0, 1.0, 0.82, 0.66))
        for sd in (-1, 1):
            K = 12
            pts, rad = [], []
            for k in range(K + 1):
                ang = k / K * end * PI
                pts.append(Vector((x + lean * 3 * math.sin(ang) + 0.5 * math.sin(ang * 2) * sd,
                                   sd * (2.0 + 8.5 * s * math.sin(ang)), 0.3 + 15.0 * s * (0.5 + 0.5 * math.cos(ang)))))
                rad.append(1.25 * s * (1 - 0.65 * k / K) + 0.12)
            sweep(m["Trim"], pts, rad, sides=6, caps=(None, "dome"))
        blob(m["Trim"], (x, 0, 15.2 * s + 0.4), (1.4, 2.2, 1.3), sub=1, rough=0.2, seed=i)
        beam(m["Trim"], (x, 0, 15.5 * s), (x, 0, 15.5 * s + 3.2), 0.8, 0.35)
    # vertebre geante et cote tombee
    blob(m["Trim"], (14.0, 7.0, 1.7), (2.6, 2.6, 1.8), sub=2, rough=0.18, seed=5)
    blob(m["RockB"], (14.0, 7.0, 2.0), (1.0, 1.0, 1.7), sub=1, rough=0.1, seed=6)
    long_bone(m["Trim"], (-15, -9, 1.0), (-5.5, -11.5, 1.8), 0.9, rng)
    rubble(m, m["Rock"], 5, 0, 0, 14, 1.2)
    return m


def build_crane_geant():
    m = Model("crane_geant", bone_pal())
    rng = m.rng
    drift(m["Sand"], (1.0, 0), 20.0, 14.0, 5.0, m.s)
    skull_beast(m, (-12.0, 0.0, 3.4), 4.6, 0.25, "ox", tusks=True)
    for k in range(4):
        x = -10 + k * 3.2
        box(m["Trim"], (x, 0, 0), (1.5, 1.2, 0.6), jit=0.1, rng=rng)
    for sd in (-1, 1):
        for k in range(3):
            box(m["Trim"], (-4.0 + k * 1.4, sd * 1.0, 1.7), (1.1, 0.8, 1.6), jit=0.1, rng=rng)
    long_bone(m["Trim"], (6, 6.5, 1.0), (14.5, 9.0, 1.4), 0.8, rng)
    long_bone(m["Trim"], (8, -6.5, 1.0), (16.5, -8.5, 1.2), 0.7, rng)
    rubble(m, m["Rock"], 6, 0, 0, 14, 1.3)
    return m


# =============================================================================================
# RUINES ENSABLEES
# =============================================================================================
def ruin_pal():
    return {"Rock": STONE, "RockB": STONE_B, "Sand": SAND, "Trim": (176, 152, 118), "Accent": (74, 142, 150)}


def block_run(m, a, b, height, thick, ch, top=None, base_z=0.0, skip=None, jit=0.07):
    """Mur en assises de blocs le long de a -> b. top(x) = hauteur max locale (mur ecrete) ; skip(x) -> True : trouee."""
    rng = m.rng
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    dirv = d / L
    yaw = math.atan2(d.y, d.x)
    nc = int(height / ch + 0.01)
    for c in range(nc):
        pos = -rng.uniform(0.2, 1.8) if c % 2 else 0.0
        while pos < L:
            ln = rng.uniform(2.0, 3.7)
            x0, x1 = max(0.0, pos), min(L, pos + ln)
            pos += ln
            if x1 - x0 < 0.7:
                continue
            mid = (x0 + x1) / 2
            if skip and skip(mid):
                continue
            lim = top(mid) if top else height
            zlo = c * ch
            if zlo >= lim:
                continue
            hh = min(ch, lim - zlo)
            if hh < 0.45:
                continue
            ctr = a + dirv * mid
            part = m["RockB"] if rng.random() < 0.3 else m["Rock"]
            box(part, (ctr.x, ctr.y, base_z + zlo + hh / 2), (x1 - x0 - 0.06, thick + rng.uniform(-0.15, 0.15), hh - 0.04), yaw=yaw + rng.uniform(-0.02, 0.02), jit=jit, rng=rng)


def glyph_row(m, a, b, z, n, size, off, part="Trim", skip=None):
    """Frise de motifs en relief (grecques) le long de a -> b, du cote +normale."""
    rng = m.rng
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    dirv = d / L
    nrm = Vector((-dirv.y, dirv.x, 0))
    yaw = math.atan2(d.y, d.x)
    for k in range(n):
        x = (k + 0.5) / n * L
        if skip and skip(x):
            continue
        c = a + dirv * x + nrm * off
        t = k % 4
        if t == 0:
            box(m[part], (c.x, c.y, z), (size * 1.3, 0.14, size * 0.22), yaw=yaw)
            box(m[part], (c.x + dirv.x * size * 0.55, c.y + dirv.y * size * 0.55, z + size * 0.3), (size * 0.22, 0.14, size * 0.8), yaw=yaw)
        elif t == 1:
            box(m[part], (c.x, c.y, z), (size * 0.8, 0.14, size * 0.8), yaw=yaw)
        elif t == 2:
            box(m[part], (c.x, c.y, z), (size * 1.3, 0.14, size * 0.22), yaw=yaw)
            box(m[part], (c.x - dirv.x * size * 0.55, c.y - dirv.y * size * 0.55, z - size * 0.3), (size * 0.22, 0.14, size * 0.8), yaw=yaw)
        else:
            box(m[part], (c.x, c.y, z), (size * 0.22, 0.14, size * 1.2), yaw=yaw)


def fallen_blocks(m, n, cx, cy, spread, size):
    rng = m.rng
    for _ in range(n):
        a = rng.uniform(0, TAU)
        d = spread * math.sqrt(rng.random())
        sx, sy, sz = size * rng.uniform(0.8, 1.7), size * rng.uniform(0.6, 1.0), size * rng.uniform(0.5, 0.8)
        part = m["RockB"] if rng.random() < 0.3 else m["Rock"]
        box(part, (cx + math.cos(a) * d, cy + math.sin(a) * d, sz * 0.4), (sx, sy, sz), yaw=rng.uniform(0, PI),
            rot=rotx(rng.uniform(-0.25, 0.25)) @ roty(rng.uniform(-0.25, 0.25)), jit=0.1, rng=rng)


def column(m, c, h, r, broken=False, flutes=10, cap=True, lean=0.0):
    rng = m.rng
    cx, cy = c
    box(m["Rock"], (cx, cy, 0.45), (r * 2.9, r * 2.9, 0.9), yaw=rng.uniform(-0.1, 0.1), jit=0.06, rng=rng)
    rows = [(0.9, r * 1.18), (1.25, r * 1.06), (1.5, r)]
    lathe(m["RockB"], rows, flutes * 2, c=(cx, cy, 0), yaw=0.0, caps=(False, True))
    z0 = 1.5
    nd = max(1, int(round((h - 2.2) / 2.6)))
    seg = (h - 2.2) / nd
    sp = strata_pick(2.0, m.s)

    def mod(a, z, i):
        return 1 - 0.07 * (1 - abs(math.cos(flutes * a / 2)) ** 0.5)

    for k in range(nd):
        zb = z0 + k * seg
        sh = (rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1))
        rb = r * (1 - 0.1 * k / max(nd, 1))
        rt = r * (1 - 0.1 * (k + 1) / max(nd, 1))
        last = k == nd - 1
        part = m["RockB"] if rng.random() < 0.25 else m["Rock"]
        zm = (lambda a, z, i: (rng.uniform(-0.7, 0.2) * (1 if i == 1 else 0))) if (last and broken) else None
        lathe(part, [(zb, rb), (zb + seg, rt)], flutes * 2, c=(cx + sh[0] + lean * zb, cy + sh[1], 0), mod=mod, caps=(True, True), zmod=zm)
    zt = z0 + nd * seg
    if cap and not broken:
        lathe(m["Rock"], [(zt, r * 0.95), (zt + 0.5, r * 1.12), (zt + 0.9, r * 1.35)], flutes * 2, c=(cx, cy, 0), shear=(lean, 0))
        box(m["RockB"], (cx + lean * (zt + 1.1), cy, zt + 1.15), (r * 3.0, r * 3.0, 0.5), jit=0.05, rng=rng)
    return zt


def lying_drum(m, c, r, length, yaw, tilt=0.0, flutes=10):
    d = Vector((math.cos(yaw), math.sin(yaw), math.sin(tilt)))
    a = Vector(c) - d * length / 2
    b = Vector(c) + d * length / 2
    sweep(m["Rock"], [a, b], [r, r], sides=flutes * 2, mod=lambda ang, i: 1 - 0.07 * (1 - abs(math.cos(flutes * ang / 2)) ** 0.5), caps=("flat", "flat"))


def wedge(part, c, r_in, r_out, a0, a1, depth, jit=0.0, rng=None):
    """Voussoir : portion d'anneau dans le plan XZ centree en c, epaisse selon Y."""
    vs = []
    for r, a in ((r_in, a0), (r_out, a0), (r_out, a1), (r_in, a1)):
        for yy in (-depth / 2, depth / 2):
            p = Vector((c[0] + math.cos(a) * r, c[1] + yy, c[2] + math.sin(a) * r))
            if jit and rng:
                p += Vector((rng.uniform(-jit, jit), rng.uniform(-jit, jit), rng.uniform(-jit, jit)))
            vs.append(pv(part, p))
    idx = [(0, 2, 4, 6), (1, 7, 5, 3), (0, 1, 3, 2), (2, 3, 5, 4), (4, 5, 7, 6), (6, 7, 1, 0)]
    fl = [mkface(part, [vs[i] for i in q]) for q in idx]
    orient(part, fl)


def build_ruine_mur_sable():
    m = Model("ruine_mur_sable", ruin_pal())
    rng = m.rng
    L = 28.0
    prof = [rng.uniform(3.5, 9.5) for _ in range(9)]

    def top(x):
        t = x / L * 8
        i = int(min(7, t))
        return lerp(prof[i], prof[i + 1], t - i) * (1.0 - 0.0)

    door = (11.0, 14.4)
    block_run(m, (-L / 2, 0, 0), (L / 2, 0, 0), 11, 2.6, 1.3, top=lambda x: top(x), skip=lambda x: door[0] < x < door[1] and False)
    # retour d'equerre avec porte
    block_run(m, (-L / 2, 0, 0), (-L / 2, 12, 0), 8, 2.4, 1.3, top=lambda x: 7.5 * (1 - x / 14) + 1.5, skip=lambda x: 4.6 < x < 8.0)
    # linteau de la porte et ecoincons
    box(m["Rock"], (-L / 2, 6.3, 6.3), (2.9, 4.2, 1.0), jit=0.06, rng=rng)
    # fenetres : niches
    for x in (-6.5, 3.5):
        box(m["RockB"], (x, 0, 5.8), (2.4, 2.9, 0.5), jit=0.05, rng=rng)
    glyph_row(m, (-L / 2 + 1, -1.38, 0), (L / 2 - 1, -1.38, 0), 4.0, 18, 0.9, 0.0, skip=lambda x: False)
    glyph_row(m, (-L / 2 + 1, 1.38, 0), (L / 2 - 1, 1.38, 0), 3.6, 14, 0.9, 0.0)
    for k in range(5):
        x = -L / 2 + 3 + k * 5.6
        box(m["Trim"], (x, 0, top(x + L / 2) + 0.2), (1.6, 3.0, 0.4), jit=0.08, rng=rng)
    fallen_blocks(m, 10, 0, -4.5, 7.5, 1.7)
    fallen_blocks(m, 6, 2, 4.5, 6.0, 1.5)
    drift(m["Sand"], (-3, -3.2), 16.0, 4.6, 3.6, m.s)
    drift(m["Sand"], (4, 3.6), 14.0, 4.0, 3.0, m.s + 1)
    drift(m["Sand"], (-L / 2, 6), 5.0, 8.0, 2.8, m.s + 2)
    return m


def build_ruine_colonnes_sable():
    m = Model("ruine_colonnes_sable", ruin_pal())
    rng = m.rng
    hs = [15.0, 11.0, 17.0, 6.5, 13.0, 8.5]
    br = [False, True, False, True, False, True]
    tops = []
    for i, (h, b) in enumerate(zip(hs, br)):
        x = (i - 2.5) * 6.8
        tops.append(column(m, (x, 0), h, 1.45, broken=b, lean=rng.uniform(-0.01, 0.01)))
    # architrave posee sur deux colonnes
    for (i, j) in ((0, 1), (2, 3)):
        pass
    xa = -2.5 * 6.8
    z = tops[0] + 1.5
    box(m["Rock"], (xa + 3.4, 0, z + 0.7), (8.0, 2.2, 1.4), jit=0.05, rng=rng)
    box(m["Trim"], (xa + 3.4, -1.15, z + 0.7), (7.8, 0.2, 0.5))
    glyph_row(m, (xa - 0.6, -1.25, 0), (xa + 7.4, -1.25, 0), z + 0.7, 8, 0.9, 0.0)
    box(m["RockB"], (xa + 3.4, 0, z + 1.65), (8.2, 2.4, 0.5), jit=0.05, rng=rng)
    xb = 0.5 * 6.8
    z2 = tops[3 - 1] + 1.5
    box(m["Rock"], (xb + 1.0, 0, z2 + 0.7), (5.6, 2.2, 1.4), yaw=0.04, jit=0.06, rng=rng)
    # plateforme : deux marches partielles
    for k, (w, d, zc) in enumerate(((46.0, 7.0, 0.35), (44.0, 5.4, 0.8))):
        for s in range(int(w // 3.2)):
            x = -w / 2 + s * 3.2 + 1.6
            if rng.random() < 0.8 - 0.1 * k:
                box(m["RockB"] if rng.random() < 0.3 else m["Rock"], (x, 3.4 * (1 - k * 0.2) * (-1 if k == 0 else -1) - 0.2, zc - 0.1 * (1 - k)), (3.1, d * (0.55 if k == 0 else 0.4) + 0.3, 0.7 + 0.5 * k * 0.0), jit=0.06, rng=rng)
    # tambours tombes
    lying_drum(m, (-9.0, -4.8, 1.3), 1.4, 5.0, 0.25)
    lying_drum(m, (6.5, -5.2, 1.2), 1.4, 3.2, -0.5)
    lying_drum(m, (14.0, 4.5, 1.2), 1.4, 4.2, 1.1)
    for x in (-3.0, 10.0):
        lathe(m["Rock"], [(0, 1.7), (0.7, 1.6), (1.1, 1.9)], 20, c=(x, -6.0, 0.6), caps=(True, True))
    fallen_blocks(m, 9, 0, -2, 18, 1.4)
    drift(m["Sand"], (-8, -2.5), 14.0, 5.0, 3.6, m.s)
    drift(m["Sand"], (12, 2.5), 12.0, 5.0, 3.0, m.s + 1)
    drift(m["Sand"], (0, 4.5), 22.0, 3.2, 1.6, m.s + 2)
    return m


def build_ruine_arche_sable():
    m = Model("ruine_arche_sable", ruin_pal())
    rng = m.rng
    R_in, thick, dep = 5.0, 2.4, 3.6
    hp = 9.0
    for sd in (-1, 1):
        x = sd * (R_in + thick / 2)
        top = hp if sd == 1 else hp - 2.2
        for c in range(int(top / 1.5) + 1):
            h = min(1.5, top - c * 1.5)
            if h < 0.4:
                break
            box(m["RockB"] if rng.random() < 0.3 else m["Rock"], (x + rng.uniform(-0.08, 0.08), 0, c * 1.5 + h / 2), (thick + 0.5 + rng.uniform(-0.1, 0.1), dep, h - 0.05), jit=0.07, rng=rng)
        box(m["Trim"], (x, -dep / 2 - 0.05, 3.2), (thick + 0.7, 0.16, 0.5))
    nv = 11
    for k in range(nv):
        a0, a1 = PI - PI * k / nv, PI - PI * (k + 1) / nv
        if k in (9, 10):
            continue
        part = m["RockB"] if k % 4 == 1 else m["Rock"]
        wedge(part, (0, 0, hp), R_in, R_in + thick + (0.5 if k == 5 else 0.0), a1 + 0.012, a0 - 0.012, dep, jit=0.05, rng=rng)
    # mur au-dessus de l'arc, partiel
    for k in range(3):
        box(m["Rock"], (-3.4 + k * 3.0, 0, hp + R_in + thick + 0.6 + (0.3 if k == 1 else 0)), (2.9, dep, 1.4 - 0.4 * k), jit=0.07, rng=rng)
    for x in (-3.0, 1.0):
        box(m["RockB"], (x, 0, hp + R_in + thick + 1.7), (2.5, dep - 0.4, 1.0), jit=0.07, rng=rng)
    glyph_row(m, (-(R_in + thick + 0.4), -dep / 2 - 0.1, 0), (-R_in - 0.2, -dep / 2 - 0.1, 0), 6.5, 4, 0.9, 0.0)
    # colonne a cote
    column(m, (-12.5, 0), 7.5, 1.3, broken=True)
    # blocs tombes (claveaux)
    for k in range(3):
        wedge(m["Rock"], (rng.uniform(5, 9), -4 - k * 1.3, 1.0), 0.0, 2.4, 0.2 * k, 0.2 * k + 0.55, 3.0, jit=0.1, rng=rng)
    fallen_blocks(m, 9, 2, -4, 9, 1.6)
    drift(m["Sand"], (-8, 1), 9.0, 5.5, 4.2, m.s)
    drift(m["Sand"], (8, 0), 10.0, 6.0, 2.8, m.s + 1)
    drift(m["Sand"], (0, -5), 14.0, 3.0, 1.2, m.s + 2)
    return m


def build_ruine_escalier_sable():
    m = Model("ruine_escalier_sable", ruin_pal())
    rng = m.rng
    n, w, run, rise = 15, 12.0, 1.9, 0.8
    for k in range(n):
        top = (k + 1) * rise
        y = k * run
        if k > 12:
            continue
        for s in range(4):
            x = -w / 2 + (s + 0.5) * w / 4
            if rng.random() < 0.9 or k < 6:
                part = m["RockB"] if rng.random() < 0.2 else m["Rock"]
                hh = top - rng.uniform(0, 0.25 if k > 8 else 0.05)
                box(part, (x + rng.uniform(-0.05, 0.05), y, hh / 2), (w / 4 - 0.06, run - 0.05, hh), jit=0.05, rng=rng)
        if k % 3 == 0:
            glyph_row(m, (-w / 2 + 0.4, y - run / 2 - 0.05, 0), (w / 2 - 0.4, y - run / 2 - 0.05, 0), top - 0.25, 8, 0.4, 0.0)
    # murs de cote en pente
    for sd in (-1, 1):
        x = sd * (w / 2 + 0.7)
        nb = 13
        for k in range(nb):
            if sd == -1 and k in (6, 7, 10):
                continue
            top = (k + 1) * rise + 1.8 - (k * 0.12 if sd == 1 else 0.3 * k)
            box(m["Rock"] if k % 3 else m["RockB"], (x, k * run, top / 2), (1.5, run - 0.04, top), jit=0.07, rng=rng)
        box(m["Trim"], (x, 0.5, 2.5), (1.7, 1.0, 0.5))
    # palier et colonnes
    for sd in (-1, 1):
        column(m, (sd * 4.0, 13 * run + 1.0), 4.6 if sd == -1 else 8.5, 1.1, broken=True)
    box(m["Rock"], (0, 13 * run + 1.4, 10.6), (7.0, 2.4, 0.8), yaw=0.05, jit=0.05, rng=rng)
    for k in range(3):
        box(m["RockB"], (-3.0 + k * 3.0, 13 * run + 2.5, 11.0 + 0.0), (2.7, 4.5, 1.0), jit=0.06, rng=rng)
    fallen_blocks(m, 12, 0, 8, 12, 1.5)
    drift(m["Sand"], (0, -2.0), 11.0, 8.0, 3.4, m.s)
    drift(m["Sand"], (-6, 8), 5.0, 9.0, 2.6, m.s + 1)
    drift(m["Sand"], (7, 18), 6.0, 7.0, 3.6, m.s + 2)
    return m


def build_ruine_pylone_sable():
    m = Model("ruine_pylone_sable", ruin_pal())
    rng = m.rng
    # deux tours en fruit
    for sd in (-1, 1):
        H = 18.0 if sd == 1 else 12.0
        x = sd * 8.5
        rows = [(0, 7.0), (H * 0.5, 6.0), (H, 5.2)]
        sp = strata_pick(1.4, m.s)
        tmp = Part("tmp", ROCK)
        lathe(tmp, rows, 4, c=(x, 0, 0), yaw=PI / 4, sc=(1.0, 0.8), zmod=(lambda a, z, i: rng.uniform(-0.5, 0.0) if (sd == -1 and i == 2) else 0.0))
        redistribute(tmp, [m["Rock"], m["RockB"]], lambda c: 1 if (c.z * 2.0) % 3.0 > 2.0 else 0)
        # joints de blocs
        for zz in range(1, int(H), 2):
            box(m["RockB"], (x, 0, zz + 0.0), (13.4 - zz * 0.22 + 0.2, 10.8 - zz * 0.18 + 0.1, 0.2))
        for zz in (H * 0.7,):
            glyph_row(m, (x - 4.6, -5.0, 0), (x + 4.6, -5.0, 0), zz, 8, 0.9, -0.55)
        box(m["Trim"], (x, 0, H + 0.2), (11.4, 9.4, 0.7), jit=0.05, rng=rng)
    # lintel et passage
    box(m["Rock"], (0, 0, 13.0), (13.0, 5.6, 2.2), jit=0.06, rng=rng)
    box(m["Trim"], (0, -2.9, 13.0), (12.8, 0.3, 0.8))
    glyph_row(m, (-6, -3.1, 0), (6, -3.1, 0), 13.0, 9, 1.0, 0.0)
    box(m["RockB"], (1.5, 0, 14.4), (7.0, 5.0, 0.7), yaw=0.08, jit=0.05, rng=rng)
    # montants de porte
    for sd in (-1, 1):
        box(m["Rock"], (sd * 4.2, 0, 5.5), (1.8, 5.2, 11), jit=0.05, rng=rng)
    fallen_blocks(m, 14, 0, -7, 12, 1.8)
    drift(m["Sand"], (0, -1), 24.0, 9.0, 4.5, m.s)
    drift(m["Sand"], (-12, 6), 6.0, 5.0, 4.5, m.s + 1)
    drift(m["Sand"], (12, 5), 5.0, 6.0, 2.8, m.s + 2)
    return m


# =============================================================================================
# DUNES EN MODULES
# =============================================================================================
def dune_part_picker(m, thr, seed, scale=0.07):
    def pick(cx, cy, cz):
        return m["RockB"] if (cz > 0.9 and nz(cx * scale, cy * scale, 0, seed) > thr) else m["Sand"]
    return pick


def ridge_prof(d, H, Wl, Wr):
    """Profil d'une dune : d < 0 versant au vent (doux), d > 0 versant sous le vent (raide)."""
    if d < 0:
        return H * math.exp(-((-d) / Wl) ** 1.35)
    return H * math.exp(-(d / Wr) ** 2.4)


def ripple(x, y, seed, amp, k=2.6):
    return amp * math.sin((y * k + 3.0 * fbm(x * 0.05, y * 0.05, 0, seed, 2)) * 1.9 + x * 0.12)


def dune_pal():
    return {"Sand": SAND, "RockB": SAND_D, "Rock": ROCK}


def dune_grid(W, Dp, step):
    nx, ny = int(W / step), int(Dp / step)
    return [-W / 2 + i * W / nx for i in range(nx + 1)], [-Dp / 2 + j * Dp / ny for j in range(ny + 1)]


def build_dune_crete_longue():
    m = Model("dune_crete_longue", dune_pal())
    s = m.s
    W, Dp = 64.0, 44.0
    xs, ys = dune_grid(W, Dp, D(1.1) if not FAST else 1.8)

    def fn(x, y):
        cy = 3.0 * math.sin(x * 0.1 + 1.0) + 1.6 * math.sin(x * 0.23)
        env = sstep(-W / 2, -W / 2 + 18, x) * sstep(W / 2, W / 2 - 18, x) * sstep(Dp / 2, Dp / 2 - 6, abs(y))
        H = 10.5 * (1 + 0.22 * math.sin(x * 0.15 + 2)) * env
        d = y - cy
        h = ridge_prof(d, H, 11.0, 4.6)
        if d < 0 and h > 0.6:
            h += ripple(x, y, s, 0.22) * (h / 10)
        h += 0.3 * fbm(x * 0.1, y * 0.1, 1, s) * env
        return max(0.0, h)

    hfield(m["Sand"], xs, ys, fn, pick=dune_part_picker(m, 0.6, s))
    for (x, y) in ((-26, 18), (24, -17), (-8, -19), (14, 19)):
        rubble(m, m["Rock"], 3, x, y, 3.0, 0.6)
    return m


def build_dune_barkhane():
    m = Model("dune_barkhane", dune_pal())
    s = m.s
    W, Dp = 60.0, 48.0
    xs, ys = dune_grid(W, Dp, 1.8 if FAST else 1.1)

    def fn(x, y):
        cy = 0.021 * x * x - 8.0
        Hm = 12.0 * max(0.0, 1 - (x / 27.0) ** 2) ** 0.8
        d = y - cy
        h = ridge_prof(d, Hm, 6.0 + Hm * 1.1, 2.4 + Hm * 0.55)
        if d < 0 and h > 0.5:
            h += ripple(x, y, s, 0.2) * (h / 12)
        return max(0.0, h * sstep(Dp / 2, Dp / 2 - 5, abs(y)) * sstep(W / 2, W / 2 - 3, abs(x)))

    hfield(m["Sand"], xs, ys, fn, pick=dune_part_picker(m, 0.6, s))
    rubble(m, m["Rock"], 4, 20, -20, 3.0, 0.5)
    return m


def build_dune_etoile():
    m = Model("dune_etoile", dune_pal())
    s = m.s
    W, Dp = 60.0, 60.0
    xs, ys = dune_grid(W, Dp, 2.0 if FAST else 1.2)
    arms = [(math.radians(a + 15), 0) for a in (90, 210, 330)]

    def fn(x, y):
        tot = 0.0
        for ang, _ in arms:
            ux, uy = math.cos(ang), math.sin(ang)
            sd = x * ux + y * uy
            pd = -x * uy + y * ux
            hs = 13.0 * max(0.0, 1 - sd / 29.0) ** 1.25 * (sstep(-9.0, 1.0, sd))
            wd = 4.2 + 3.0 * clamp(1 - sd / 28)
            tot += math.exp(0.55 * hs * math.exp(-(abs(pd) / wd) ** 1.55))
        h = math.log(tot) / 0.55 - math.log(3) / 0.55 if tot > 0 else 0
        h = max(0.0, h * 1.0)
        env = sstep(W / 2, W / 2 - 6, math.hypot(x, y) * 0.9)
        return h * env + 0.18 * fbm(x * 0.2, y * 0.2, 2, s) * (1 if h > 1 else 0)

    hfield(m["Sand"], xs, ys, fn, pick=dune_part_picker(m, 0.6, s))
    return m


def build_dune_ondulee():
    m = Model("dune_ondulee", dune_pal())
    s = m.s
    W, Dp = 64.0, 44.0
    xs, ys = dune_grid(W, Dp, 1.8 if FAST else 1.1)

    def fn(x, y):
        env = sstep(W / 2, W / 2 - 10, abs(x)) * sstep(Dp / 2, Dp / 2 - 8, abs(y))
        a = ridged(x * 0.04, y * 0.07, 0, s, 2) ** 1.6 * 6.0
        b = 1.8 * (0.5 + 0.5 * math.sin(y * 0.55 + 4 * fbm(x * 0.03, y * 0.03, 3, s, 2) + x * 0.06))
        r = ripple(x, y, s + 3, 0.18) * 0.7
        return max(0.0, (a + b + r) * env)

    hfield(m["Sand"], xs, ys, fn, pick=dune_part_picker(m, 0.5, s))
    for (x, y) in ((-26, -15), (27, 16)):
        rubble(m, m["Rock"], 4, x, y, 3.0, 0.7)
    return m


#@@MODELS


# =============================================================================================
# KOURGANES, TERTRES, PIERRES DRESSEES
# =============================================================================================
def menhir(m, c, h, w, lean=0.0, yaw=0.0, marks=True, part=None):
    rng = m.rng
    s = m.s
    tmp = Part("tmp", ROCK)
    rows = [(0, w * 1.15), (h * 0.2, w), (h * 0.55, w * 0.88), (h * 0.85, w * 0.7), (h, w * 0.45)]

    def mod(a, z, i):
        return 1 + 0.16 * nz(math.cos(a) * 1.5 + c[0], math.sin(a) * 1.5 + c[1], z * 0.3, s)

    lathe(tmp, rows, 7, c=(c[0], c[1], 0), yaw=yaw, mod=mod, shear=(lean, lean * 0.4), sc=(1.0, 0.62),
          zmod=lambda a, z, i: (0.5 * math.cos(a - yaw) * w * 0.4 if i == 4 else 0.0))
    redistribute(tmp, [m["Rock"], m["RockB"]], lambda cc: 1 if (cc.z * 1.4 + c[0]) % 3.0 > 2.2 else 0)
    if marks and "Accent" in m.p:
        # signes ocre peints sur la face avant
        fx, fy = c[0] + lean * h * 0.4, c[1] - w * 0.62 - 0.05
        for k in range(3):
            zz = h * (0.35 + 0.15 * k)
            box(m["Accent"], (fx, fy, zz), (w * 0.9, 0.08, 0.14), yaw=yaw * 0)
            box(m["Accent"], (fx + (k - 1) * w * 0.3, fy, zz + 0.4), (0.14, 0.08, 0.7))


def build_kourgane_tertre():
    m = Model("kourgane_tertre", {"Moss": (126, 138, 70), "Rock": STONE, "RockB": STONE_B, "Sand": SAND_D, "Accent": (178, 62, 40), "Wood": WOOD})
    rng, s = m.rng, m.s
    R, Hm = 19.0, 7.5
    rows = []
    for i in range(10):
        t = i / 9
        rows.append((Hm * (1 - (1 - t) ** 2.0) if False else Hm * math.sin(t * PI / 2) ** 1.0, R * math.cos(t * PI / 2) ** 0.85 * 1.0 + 0.0))
    rows = [(Hm * math.sin(t * PI / 2), R * math.cos(t * PI / 2) ** 0.9) for t in [i / 9 * 0.97 for i in range(10)]]
    rows[-1] = (rows[-1][0], max(0.01, rows[-1][1]))
    lathe(m["Moss"], rows, D(28, 14), mod=lambda a, z, i: 1 + 0.07 * fbm(math.cos(a) * 2, math.sin(a) * 2, z * 0.2, s, 3), caps=(True, True))
    # bordure en blocs
    nb = 22
    for k in range(nb):
        a = k / nb * TAU
        box(m["RockB"] if k % 3 == 0 else m["Rock"], (math.cos(a) * (R + 0.4), math.sin(a) * (R + 0.4), 0.55), (3.0, 1.9, 1.1 + rng.uniform(0, 0.5)), yaw=a + PI / 2, jit=0.1, rng=rng)
    # cercle de pierres dressees
    n = 9
    for k in range(n):
        a = k / n * TAU + 0.2
        if k == 0:
            continue
        r = R + 5.0
        h = rng.uniform(5.5, 9.0)
        menhir(m, (math.cos(a) * r, math.sin(a) * r), h, rng.uniform(1.1, 1.5), lean=rng.uniform(-0.08, 0.08), yaw=a)
    # porche d'entree
    ax = -PI / 2
    for sd in (-1, 1):
        menhir(m, (sd * 2.6, -R - 5.0), 10.5, 1.5, lean=-sd * 0.02)
    box(m["Rock"], (0, -R - 5.0, 11.0), (8.4, 2.2, 1.4), yaw=0.03, jit=0.1, rng=rng)
    # chemin de terre
    for k in range(10):
        box(m["Sand"], (rng.uniform(-1.4, 1.4), -R + 1.0 - k * 1.1, 0.06), (rng.uniform(2.5, 3.4), 1.6, 0.14), yaw=rng.uniform(-0.2, 0.2), jit=0.05, rng=rng)
    # cairn et mat a banderole au sommet
    for k in range(18):
        a = rng.uniform(0, TAU)
        d = rng.uniform(0, 2.4) * (1 - k / 22)
        blob(m["Rock"] if k % 3 else m["RockB"], (math.cos(a) * d, math.sin(a) * d, Hm - 0.4 + k * 0.1), (1.3, 1.2, 0.8), sub=1, rough=0.3, seed=k, floor=Hm - 0.6)
    beam(m["Wood"], (0, 0, Hm), (0.2, 0, Hm + 11.0), 0.45, 0.45)
    for k in range(3):
        poly(m["Accent"], [(0.2, 0.2, Hm + 10.5 - k * 1.2), (0.2, 0.2, Hm + 10.0 - k * 1.2), (3.6 - k * 0.3, 0.9 + k * 0.3, Hm + 9.4 - k * 1.2), (3.2 - k * 0.3, 0.7, Hm + 10.3 - k * 1.2)], Vector((0, -1, 0)))
        poly(m["Accent"], [(0.2, 0.2, Hm + 10.5 - k * 1.2), (3.2 - k * 0.3, 0.7, Hm + 10.3 - k * 1.2), (3.6 - k * 0.3, 0.9 + k * 0.3, Hm + 9.4 - k * 1.2), (0.2, 0.2, Hm + 10.0 - k * 1.2)], Vector((0, 1, 0)))
    rubble(m, m["Rock"], 6, 0, 0, R + 6, 1.1)
    return m


def build_tertre_cairn():
    m = Model("tertre_cairn", {"Rock": STONE, "RockB": STONE_B, "Wood": WOOD, "Trim": (176, 150, 110), "Accent": (196, 52, 48), "Sand": SAND_D})
    rng, s = m.rng, m.s
    levels = [(0.0, 8.0, 14), (1.8, 6.4, 11), (3.5, 4.8, 8), (5.0, 3.1, 5), (6.2, 1.6, 2)]
    for z0, R, n in levels:
        for k in range(D(n * 2, 5)):
            a = rng.uniform(0, TAU)
            d = R * math.sqrt(rng.random()) * 0.85
            sz = rng.uniform(1.3, 2.3)
            blob(m["RockB"] if rng.random() < 0.35 else m["Rock"], (math.cos(a) * d, math.sin(a) * d, z0 + sz * 0.4), (sz * 1.2, sz, sz * 0.7), sub=1, rough=0.3, seed=rng.randint(0, 90), rot=rotz(a), floor=0.0)
    # perche centrale avec cordons de fanions
    top = 8.2
    beam(m["Wood"], (0.3, 0, 4.0), (0.0, 0.2, top + 9.0), 0.5, 0.5, jit=0.03, rng=rng)
    for k in range(4):
        beam(m["Wood"], (math.cos(k * PI / 2 + 0.4) * 0.8, math.sin(k * PI / 2 + 0.4) * 0.8, top - 2), (math.cos(k * PI / 2 + 0.4) * 5, math.sin(k * PI / 2 + 0.4) * 5, 1.0), 0.28, 0.28)
    # cordes et fanions
    for k in range(4):
        a = k * PI / 2 + 0.4
        p0 = Vector((0, 0.2, top + 8.5))
        p1 = Vector((math.cos(a) * 10, math.sin(a) * 10, 1.4))
        pts = [p0.lerp(p1, t) - Vector((0, 0, math.sin(t * PI) * 1.2)) for t in [i / 8 for i in range(9)]]
        sweep(m["Trim"], pts, [0.07] * 9, sides=3, caps=(None, None))
        for i in range(1, 8):
            p = pts[i]
            q = pts[i + 1]
            poly(m["Accent"] if i % 2 else m["Trim"], [p, q, (p + q) / 2 - Vector((0, 0, 1.2))], Vector((-math.sin(a), math.cos(a), 0)))
            poly(m["Accent"] if i % 2 else m["Trim"], [q, p, (p + q) / 2 - Vector((0, 0, 1.2))], Vector((math.sin(a), -math.cos(a), 0)))
    menhir(m, (9.5, -3.0), 8.5, 1.3, lean=0.1, marks=False)
    rubble(m, m["Rock"], 8, 0, 0, 11, 1.0)
    drift(m["Sand"], (0, 0), 12.0, 12.0, 0.35, s)
    return m


def build_pierres_dressees():
    m = Model("pierres_dressees", {"Rock": STONE, "RockB": STONE_B, "Moss": (130, 142, 74), "Accent": (180, 64, 42), "Sand": SAND_D})
    rng, s = m.rng, m.s
    hs = [11.0, 8.0, 13.5, 7.0, 10.0, 9.0, 12.0]
    for k, h in enumerate(hs):
        x = (k - 3) * 6.2
        y = 2.8 * math.sin(k * 1.1)
        if k == 4:
            continue
        menhir(m, (x, y), h, rng.uniform(1.2, 1.7), lean=rng.uniform(-0.05, 0.05), yaw=rng.uniform(0, 1))
    # un menhir tombe
    tmp = Part("tmp", ROCK)
    lathe(tmp, [(0, 1.5), (3, 1.3), (6, 1.1), (9, 0.6)], 7, c=(0, 0, 0), sc=(1.0, 0.65))
    for f in tmp.bm.faces:
        pass
    tm = Model("tmp2", {"Rock": ROCK})
    tm["Rock"].bm.clear()
    for f in tmp.bm.faces:
        mkface(tm["Rock"], [tm["Rock"].bm.verts.new(v.co) for v in f.verts], f.normal)
    tmp.bm.clear()
    import_parts(m, tm, rotx(PI / 2) @ rotz(0.5), (4.5, -7.0, 1.3))
    for k in range(60):
        x = rng.uniform(-24, 24)
        y = rng.uniform(-9, 9)
        tuft(m["Moss"], (x, y, 0.1), Vector((0, 0, 1)), rng.uniform(1.0, 2.2), rng, 4, 0.12)
    for k in range(10):
        blob(m["RockB"], (rng.uniform(-22, 22), rng.uniform(-8, 8), 0.3), (rng.uniform(0.8, 1.6),) * 2 + (0.6,), sub=1, rough=0.3, seed=k, floor=0.0)
    drift(m["Sand"], (0, 0), 27.0, 11.0, 0.3, s)
    return m


# =============================================================================================
# YOURTES ET TENTES NOMADES
# =============================================================================================
def nomad_pal():
    return {"Wall": (232, 222, 196), "Roof": CANVAS, "Wood": WOOD, "Trim": (150, 112, 74), "Accent": (176, 48, 44), "Sand": SAND}


def rug(m, c, w, d, yaw, z=0.1):
    rng = m.rng
    box(m["Accent"], (c[0], c[1], z), (w, d, 0.16), yaw=yaw)
    for sd in (-1, 1):
        off = Vector((-math.sin(yaw), math.cos(yaw), 0)) * sd * (d / 2 - 0.35)
        box(m["Trim"], (c[0] + off.x, c[1] + off.y, z + 0.02), (w * 0.96, 0.28, 0.2), yaw=yaw)
    for k in range(3):
        box(m["Trim"], (c[0], c[1], z + 0.04), (w * (0.62 - k * 0.17), d * (0.5 - k * 0.14), 0.2), yaw=yaw + PI / 4 * 0 + 0.0) if k % 2 == 0 else None
    for k in range(int(w / 0.55)):
        xx = -w / 2 + (k + 0.5) * w / int(w / 0.55)
        for sd in (-1, 1):
            p = Vector((c[0], c[1], z)) + Vector((math.cos(yaw), math.sin(yaw), 0)) * xx + Vector((-math.sin(yaw), math.cos(yaw), 0)) * sd * (d / 2 + 0.18)
            box(m["Trim"], (p.x, p.y, 0.06), (0.14, 0.4, 0.1), yaw=yaw)


def stake(m, p, lean_to, h=1.2):
    p = Vector(p)
    d = (Vector(lean_to) - p)
    d.z = 0
    d = d.normalized() if d.length > 1e-3 else Vector((1, 0, 0))
    beam(m["Wood"], p - d * 0.25 - Z * 0.4, p + d * 0.6 + Z * h, 0.26, 0.26, jit=0.02, rng=m.rng)


def rope(part, a, b, sag=0.3, r=0.07, n=6):
    a, b = Vector(a), Vector(b)
    pts = [a.lerp(b, i / n) - Vector((0, 0, math.sin(i / n * PI) * sag)) for i in range(n + 1)]
    sweep(part, pts, [r] * (n + 1), sides=3, caps=(None, None))


def build_yourte(name, R, Hw, Hr, big):
    m = Model(name, nomad_pal())
    rng, s = m.rng, m.s
    folds = 14 if not big else 20
    # sol de poussiere
    lathe(m["Sand"], [(0, R + 3.6), (0.12, R + 3.0)], 18, mod=lambda a, z, i: 1 + 0.12 * nz(math.cos(a) * 2, math.sin(a) * 2, 0, s), caps=(True, True))
    # mur de feutre avec plis
    def modw(a, z, i):
        return 1 + 0.025 * math.sin(a * folds) + 0.012 * nz(math.cos(a) * 3, math.sin(a) * 3, z, s)
    lathe(m["Wall"], [(0, R), (Hw * 0.5, R * 1.02), (Hw, R)], folds * 2, mod=modw, caps=(True, False))
    # chevrons du toit (bouts de perches debordant)
    nr = folds * 2
    for k in range(nr):
        a = k / nr * TAU
        beam(m["Wood"], (math.cos(a) * (R - 0.6), math.sin(a) * (R - 0.6), Hw - 0.1), (math.cos(a) * (R + 0.7), math.sin(a) * (R + 0.7), Hw - 0.35), 0.22, 0.22)
    # toit conique en feutre
    rows = [(Hw - 0.3, R + 0.7), (Hw + Hr * 0.35, R * 0.78), (Hw + Hr * 0.7, R * 0.4), (Hw + Hr, R * 0.2)]
    seam = folds

    def modr(a, z, i):
        return 1 + 0.03 * math.sin(a * seam) + 0.015 * nz(math.cos(a) * 3, math.sin(a) * 3, z, s + 2)
    lathe(m["Roof"], rows, seam * 2, mod=modr, caps=(False, False))
    for k in range(0, seam):
        a = k / seam * TAU
        pts = []
        for (z, r) in rows:
            rr = r * 1.04
            pts.append(Vector((math.cos(a) * rr, math.sin(a) * rr, z + 0.08)))
        sweep(m["Trim"], pts, [0.09] * len(pts), sides=3, caps=(None, None))
    # couronne (tono) et croisillons
    zc = Hw + Hr
    lathe(m["Wood"], [(zc - 0.2, R * 0.2 + 0.3), (zc + 0.25, R * 0.2 + 0.1), (zc + 0.55, R * 0.2 - 0.1)], 14, caps=(False, False))
    box(m["Wood"], (0, 0, zc + 0.35), (R * 0.4, 0.28, 0.28))
    box(m["Wood"], (0, 0, zc + 0.35), (0.28, R * 0.4, 0.28))
    # rabat de feutre sur le trou de fumee, tire a cote
    poly(m["Roof"], [(R * 0.3, -R * 0.1, zc + 0.5), (R * 0.9, -R * 0.35, zc - 0.3), (R * 1.0, R * 0.2, zc - 0.5), (R * 0.4, R * 0.25, zc + 0.5)], Vector((0.3, 0, 1)))
    poly(m["Roof"], [(R * 0.4, R * 0.25, zc + 0.46), (R * 1.0, R * 0.2, zc - 0.54), (R * 0.9, -R * 0.35, zc - 0.34), (R * 0.3, -R * 0.1, zc + 0.46)], Vector((0, 0, -1)))
    # cordes de ceinture
    for zz in (Hw * 0.3, Hw * 0.75):
        lathe(m["Trim"], [(zz - 0.12, R * 1.02), (zz, R * 1.02 + 0.14), (zz + 0.12, R * 1.02)], folds * 2, caps=(False, False))
    # porte peinte face -Y
    dw, dh = (2.4, 3.0) if not big else (3.2, 3.9)
    yf = -(R * 1.02) - 0.1
    for sd in (-1, 1):
        box(m["Wood"], (sd * (dw / 2 + 0.3), yf, dh / 2), (0.55, 0.7, dh + 0.3), jit=0.02, rng=rng)
    box(m["Wood"], (0, yf, dh + 0.3), (dw + 1.4, 0.7, 0.55), jit=0.02, rng=rng)
    box(m["Wood"], (0, yf + 0.1, 0.2), (dw + 1.2, 0.8, 0.4))
    box(m["Accent"], (0, yf + 0.1, dh / 2), (dw, 0.3, dh - 0.2))
    for k in range(3):
        box(m["Wood"], (0, yf - 0.1, dh * (0.25 + 0.25 * k)), (dw - 0.1, 0.1, 0.18))
    for z_ in (0.4, 0.75):
        poly(m["Trim"], [(-dw * 0.28, yf - 0.16, dh * z_), (0, yf - 0.16, dh * z_ + dw * 0.28), (dw * 0.28, yf - 0.16, dh * z_), (0, yf - 0.16, dh * z_ - dw * 0.28)], Vector((0, -1, 0)))
    # tapis devant
    rug(m, (0, yf - 2.6), dw + 2.6, 3.8, 0.0)
    # piquets et haubans
    for k in range(8):
        a = k / 8 * TAU + 0.3
        p = Vector((math.cos(a) * (R + 2.4), math.sin(a) * (R + 2.4), 0.0))
        stake(m, p, (0, 0, 0))
        rope(m["Trim"], (math.cos(a) * (R + 0.6), math.sin(a) * (R + 0.6), Hw - 0.3), p + Z * 1.1, 0.35)
    if big:
        # auvent devant la porte
        for sd in (-1, 1):
            beam(m["Wood"], (sd * 3.4, yf - 4.6, 0), (sd * 3.4, yf - 4.6, 5.0), 0.34, 0.34, jit=0.02, rng=rng)
            beam(m["Wood"], (sd * 3.4, yf - 4.6, 5.0), (sd * 3.2, yf + 0.2, Hw + 0.5), 0.3, 0.3)
        P = [(-3.8, yf - 4.8, 5.1), (3.8, yf - 4.8, 5.1), (3.6, yf + 0.3, Hw + 0.6), (-3.6, yf + 0.3, Hw + 0.6)]
        poly(m["Roof"], P, Vector((0, -0.3, 1)))
        poly(m["Roof"], [(x, y, z - 0.12) for x, y, z in reversed(P)], Vector((0, 0.3, -1)))
        for k in range(8):
            xx = -3.8 + k * 7.6 / 7
            poly(m["Accent"], [(xx, yf - 4.8, 5.1), (xx + 0.95, yf - 4.8, 5.1), (xx + 0.47, yf - 4.85, 4.3)], Vector((0, -1, 0)))
        # frise peinte autour du haut du mur
        for k in range(36):
            a = k / 36 * TAU
            if abs(math.sin(a / 2 + PI / 2 * 0) ) < 0.0:
                continue
            box(m["Accent"], (math.cos(a) * (R * 1.03), math.sin(a) * (R * 1.03), Hw - 0.55), (0.9, 0.18, 0.5), yaw=a + PI / 2)
        # selle et jarre
        box(m["Wood"], (R + 1.8, 1.0, 0.9), (1.2, 1.2, 1.8), jit=0.1, rng=rng)
    return m


def build_yourte_nomade_a():
    return build_yourte("yourte_nomade_a", 5.4, 3.5, 2.5, False)


def build_yourte_nomade_b():
    return build_yourte("yourte_nomade_b", 7.6, 4.3, 3.4, True)


def cloth(part, fn, nu, nv, hint_fn, thick=0.1):
    """Nappe de toile double face : fn(u, v) -> point, u,v dans [0,1]."""
    V = [[Vector(fn(i / nu, j / nv)) for i in range(nu + 1)] for j in range(nv + 1)]
    for j in range(nv):
        for i in range(nu):
            pts = [V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]]
            h = hint_fn(sum(pts, Vector()) / 4)
            poly(part, pts, h)
            poly(part, [p - h.normalized() * thick for p in pts], -h)


def build_tente_toile_a():
    m = Model("tente_toile_a", nomad_pal())
    rng, s = m.rng, m.s
    L, Wd, Hr, Hw = 13.0, 8.0, 6.2, 1.5
    lathe(m["Sand"], [(0, 11.0), (0.12, 10.4)], 16, sc=(1.0, 0.8), mod=lambda a, z, i: 1 + 0.12 * nz(math.cos(a) * 2, math.sin(a) * 2, 0, s))
    sag = 0.5

    def roof(sd):
        def fn(u, v):
            x = -L / 2 + u * L
            ridge = Hr - sag * math.sin(u * PI)
            zz = lerp(ridge, Hw, v ** 1.05) + 0.16 * math.sin(u * PI * 7) * v
            return (x, sd * v * Wd / 2, zz)
        return fn
    for sd in (-1, 1):
        cloth(m["Roof"], roof(sd), D(10, 6), 4, lambda c, sd=sd: Vector((0, sd * 0.6, 1)))
        for k in range(1, 7):
            x = -L / 2 + k * L / 7
            pts = [Vector(roof(sd)(k / 7, v / 5)) + Vector((0, 0, 0.1)) for v in range(6)]
            sweep(m["Trim"], pts, [0.1] * 6, sides=3, caps=(None, None))
        pts = [Vector(roof(sd)(u / 10, 0.93)) + Vector((0, 0, 0.1)) for u in range(11)]
        sweep(m["Accent"], pts, [0.28] * 11, sides=4, caps=(None, None), flat=0.4)
        # paroi basse verticale festonnee
        def wall(u, v, sd=sd):
            x = -L / 2 + u * L
            return (x, sd * Wd / 2, v * Hw - 0.35 * (0.5 + 0.5 * math.sin(u * PI * 9)) * (1 - v) * 0.0 - 0.3 * (1 - v) * (0.5 + 0.5 * math.sin(u * PI * 9)))
        cloth(m["Roof"], wall, D(10, 6), 1, lambda c, sd=sd: Vector((0, sd, 0)))
    # pans avant et arriere en pignon
    for sx in (-1, 1):
        x = sx * L / 2
        P = [(x, -Wd / 2, Hw), (x, Wd / 2, Hw), (x, 0, Hr)]
        poly(m["Roof"], P, Vector((sx, 0, 0)))
        poly(m["Roof"], [(x - sx * 0.1, py, pz) for _, py, pz in reversed(P)], Vector((-sx, 0, 0)))
    # mats et faitiere
    for sx in (-1, 1):
        x = sx * (L / 2 + 0.1)
        beam(m["Wood"], (x, 0, 0), (x, 0, Hr + 0.5), 0.4, 0.4, jit=0.02, rng=rng)
        for sd in (-1, 1):
            beam(m["Wood"], (x - sx * 0.1, sd * Wd / 2, 0), (x, 0, Hr - 0.5), 0.22, 0.22)
        poly(m["Trim"], [(x, -0.3, Hr + 0.9), (x, 0.3, Hr + 0.9), (x, 0, Hr + 1.5)], Vector((sx, 0, 0)))
    beam(m["Wood"], (-L / 2, 0, Hr + 0.05), (L / 2, 0, Hr + 0.05), 0.3, 0.3)
    # entree : ouverture noire, rabats attaches
    box(m["Accent"], (L / 2 + 0.05, 0, 2.2), (0.2, 2.6, 4.2))
    for sd in (-1, 1):
        poly(m["Wall"], [(L / 2 + 0.2, sd * 1.3, 4.3), (L / 2 + 0.2, sd * 3.9, 2.6), (L / 2 + 0.6, sd * 4.1, 0.0), (L / 2 + 0.3, sd * 1.3, 0.1)], Vector((1, 0, 0)))
        poly(m["Wall"], [(L / 2 + 0.3, sd * 1.3, 0.1), (L / 2 + 0.6, sd * 4.1, 0.0), (L / 2 + 0.2, sd * 3.9, 2.6), (L / 2 + 0.2, sd * 1.3, 4.3)], Vector((-1, 0, 0)))
    box(m["Wood"], (L / 2 + 0.3, 0, 4.6), (0.3, 3.0, 0.3))
    rug(m, (L / 2 + 3.4, 0), 4.0, 6.0, PI / 2)
    # piquets et haubans
    for k in range(int(L / 2.6) + 1):
        x = -L / 2 + k * L / int(L / 2.6)
        for sd in (-1, 1):
            p = Vector((x, sd * (Wd / 2 + 1.6), 0))
            stake(m, p, (x, 0, 0))
            rope(m["Trim"], (x, sd * Wd / 2, Hw + 0.2), p + Z * 1.0, 0.25)
    for sx in (-1, 1):
        p = Vector((sx * (L / 2 + 3.2), 0, 0))
        stake(m, p, (0, 0, 0))
        rope(m["Trim"], (sx * L / 2, 0, Hr + 0.4), p + Z * 1.0, 0.6)
    # coussins et coffre
    box(m["Wood"], (-L / 2 - 1.8, 2.0, 0.9), (1.8, 1.2, 1.8), jit=0.03, rng=rng)
    for k in range(3):
        blob(m["Accent"], (L / 2 + 3.2 + k * 0.4, -3.4 + k * 0.6, 0.45), (0.8, 0.6, 0.4), sub=1, rough=0.1, seed=k, floor=0.0)
    return m


def build_tente_toile_b():
    m = Model("tente_toile_b", nomad_pal())
    rng, s = m.rng, m.s
    H, R = 9.5, 7.0
    lathe(m["Sand"], [(0, 12.0), (0.12, 11.4)], 18, mod=lambda a, z, i: 1 + 0.12 * nz(math.cos(a) * 2, math.sin(a) * 2, 0, s))
    n = 18
    # cloche : plis entre rayons, bord festonne
    def cone(u, v):
        a = u * TAU
        scal = 0.5 + 0.5 * math.cos(a * 9)
        r = lerp(0.35, R, v) + 0.0
        z = lerp(H, 0.9, v ** 0.9) - (0.5 * (1 - v) * 0) + 0.28 * scal * v
        hem = 0.6 * (0.5 + 0.5 * math.sin(a * 9 + 1)) * (v ** 8)
        return (math.cos(a) * r, math.sin(a) * r, z - hem)
    # 4 secteurs : un releve en auvent (porte) ; on garde la cloche entiere et on releve par mats
    cloth(m["Roof"], lambda u, v: cone(u * 0.8 + 0.1, v), D(36, 18) if False else 28, 5, lambda c: Vector((c.x, c.y, 0.7)))
    # secteur releve en auvent
    def flap(u, v):
        a = -PI / 2 + (u - 0.5) * 1.0
        r = lerp(0.35 + 2.0, R + 4.0, v)
        z = lerp(H * 0.6, 3.6, v) + 0.2 * math.sin(u * PI)
        return (math.cos(a) * r, math.sin(a) * r, z)
    cloth(m["Roof"], flap, 8, 4, lambda c: Vector((c.x, c.y, 1.0)))
    for sd in (-1, 1):
        a = -PI / 2 + sd * 0.5
        top = Vector((math.cos(a) * (R + 4.0), math.sin(a) * (R + 4.0), 0))
        beam(m["Wood"], top, top + Z * 3.8, 0.34, 0.34, jit=0.02, rng=rng)
        stake(m, top + Vector((math.cos(a) * 2.0, math.sin(a) * 2.0, 0)), top)
        rope(m["Trim"], top + Z * 3.7, top + Vector((math.cos(a) * 2.0, math.sin(a) * 2.0, 1.0)), 0.3)
    # mat central, fleuron
    beam(m["Wood"], (0, 0, 0), (0, 0, H + 1.4), 0.5, 0.5, jit=0.02, rng=rng)
    blob(m["Trim"], (0, 0, H + 1.7), (0.55, 0.55, 0.65), sub=1, rough=0.1, seed=3)
    poly(m["Accent"], [(0, 0.2, H + 1.2), (0, 0.2, H + 0.5), (2.6, 0.8, H - 0.2), (2.4, 0.7, H + 0.9)], Vector((0, -1, 0)))
    poly(m["Accent"], [(0, 0.2, H + 0.5), (0, 0.2, H + 1.2), (2.4, 0.7, H + 0.9), (2.6, 0.8, H - 0.2)], Vector((0, 1, 0)))
    # intérieur visible sous l'auvent : tapis, coussins, table basse
    rug(m, (0, -R * 0.6 - 1.2), 7.0, 5.0, 0.0)
    box(m["Wood"], (0, -R * 0.55 - 1.0, 0.7), (2.4, 1.6, 0.25), jit=0.02, rng=rng)
    for sx in (-1, 1):
        for sy in (-1, 1):
            beam(m["Wood"], (sx * 1.0, -R * 0.55 - 1.0 + sy * 0.6, 0.0), (sx * 1.0, -R * 0.55 - 1.0 + sy * 0.6, 0.6), 0.2, 0.2)
    for k in range(4):
        blob(m["Accent"], (-3 + k * 2.0, -R * 0.55 - 3.4, 0.4), (0.9, 0.7, 0.4), sub=1, rough=0.1, seed=k, floor=0.0)
    # haubans
    for k in range(8):
        a = k / 8 * TAU + 0.2
        if abs(math.sin(a + PI / 2)) > 0.85 and math.sin(a) < 0:
            continue
        p = Vector((math.cos(a) * (R + 2.6), math.sin(a) * (R + 2.6), 0))
        stake(m, p, (0, 0, 0))
        rope(m["Trim"], (math.cos(a) * (R - 0.3), math.sin(a) * (R - 0.3), 1.2), p + Z * 1.1, 0.3)
    return m


# =============================================================================================
# STEPPE : ENCLOS ET ABREUVOIR
# =============================================================================================
def build_enclos_steppe():
    m = Model("enclos_steppe", {"Wood": WOOD, "Trim": (170, 140, 96), "Rock": STONE, "Sand": SAND_D, "Accent": (186, 56, 44), "RockB": STONE_B})
    rng, s = m.rng, m.s
    path = [Vector(p) for p in ((-16, 0), (-8, 0.8), (0, 0), (8, -0.6), (16, 0), (16, 8), (16, 16))]
    posts = []
    for i in range(len(path) - 1):
        a, b = path[i], path[i + 1]
        n = max(1, int((b - a).length / 3.0))
        for k in range(n + (1 if i == len(path) - 2 else 0)):
            p = a.lerp(b, k / n)
            posts.append(p)
    gate = (-1.2, 1.2)
    for p in posts:
        h = rng.uniform(4.4, 5.4)
        lean = Vector((rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), 0))
        top = Vector((p.x, p.y, h)) + lean
        beam(m["Wood"], (p.x, p.y, -0.2), top, 0.55, 0.55, jit=0.05, rng=rng)
        # tete taillee en biseau et entaille
        beam(m["Wood"], top - Z * 0.05, top + Z * 0.5 + Vector((0.1, 0, 0)), 0.42, 0.42)
        for zz in (1.5, 3.0, 4.4):
            lathe(m["Trim"], [(zz - 0.12, 0.34), (zz, 0.38), (zz + 0.12, 0.34)], 6, c=(p.x, p.y, 0), caps=(False, False)) if False else None
    for i in range(len(path) - 1):
        a, b = path[i], path[i + 1]
        if i == 2:
            continue
        for zz in (1.4, 2.9, 4.2):
            pts = [Vector((lerp(a.x, b.x, t), lerp(a.y, b.y, t), zz - 0.22 * math.sin(t * PI))) for t in [j / 6 for j in range(7)]]
            sweep(m["Wood"], pts, [0.26 + rng.uniform(-0.04, 0.04)] * 7, sides=5, caps=("flat", "flat"))
        for t in (0.25, 0.5, 0.75):
            p = a.lerp(b, t)
            rope(m["Trim"], (p.x, p.y + 0.3, 1.5), (p.x, p.y + 0.3, 4.4), 0.0, 0.06, 2)
    # portail avec diagonale
    g0, g1 = path[2], path[3]
    for sd in (0, 1):
        pass
    beam(m["Wood"], (-1.2, 0.0, 0.4), (1.2, 0.0, 4.2), 0.3, 0.3)
    for zz in (0.7, 2.2, 3.8):
        beam(m["Wood"], (-1.2, 0.0, zz), (1.2, 0.0, zz), 0.3, 0.3)
    # cairns de pierres aux angles
    for p in (path[0], path[4], path[6]):
        for k in range(8):
            a = rng.uniform(0, TAU)
            blob(m["Rock"] if k % 3 else m["RockB"], (p.x + math.cos(a) * 1.2, p.y + math.sin(a) * 1.2, 0.6 + (k // 4) * 0.8), (1.0, 0.9, 0.6), sub=1, rough=0.3, seed=k, floor=0.0)
    # foin au sol et rubans de couleur
    for k in range(30):
        x, y = rng.uniform(-14, 14), rng.uniform(-6, 12)
        tuft(m["Sand"], (x, y, 0.1), Vector((0, 0, 1)), rng.uniform(0.9, 1.8), rng, 4, 0.14)
    for p in posts[::3]:
        poly(m["Accent"], [(p.x, p.y - 0.35, 4.5), (p.x, p.y - 0.35, 4.0), (p.x + 0.4, p.y - 0.6, 3.1), (p.x + 0.3, p.y - 0.5, 4.2)], Vector((0, -1, 0)))
    drift(m["Sand"], (0, 4), 22.0, 14.0, 0.25, s)
    return m


def build_abreuvoir_steppe():
    m = Model("abreuvoir_steppe", {"Wood": WOOD, "Trim": IRON, "Rock": STONE, "RockB": STONE_B, "Sand": SAND_D, "Accent": (66, 120, 150)})
    rng, s = m.rng, m.s
    L, W, Hh = 11.0, 3.6, 2.2
    # fond et flancs en planches, bouts epais
    box(m["Wood"], (0, 0, 1.2), (L, W - 0.2, 0.5), jit=0.03, rng=rng)
    for sd in (-1, 1):
        n = 3
        for k in range(n):
            box(m["Wood"], (0, sd * (W / 2 - 0.2 - 0.02 * k), 0.9 + k * 0.78), (L - 0.1 + rng.uniform(-0.1, 0.1), 0.4, 0.74), yaw=0.0, jit=0.03, rng=rng)
    for sx in (-1, 1):
        box(m["Wood"], (sx * (L / 2 - 0.35), 0, 1.45), (0.7, W, 2.2), jit=0.04, rng=rng)
        for zz in (0.8, 2.0):
            box(m["Trim"], (sx * (L / 2 - 1.6), 0, zz), (0.22, W + 0.36, 0.32))
            for sd in (-1, 1):
                stud(m["Trim"], (sx * (L / 2 - 1.6), sd * (W / 2 + 0.2), zz), (0, sd, 0), 0.14, 0.1)
    # eau (fine nappe) en Accent
    box(m["Accent"], (0, 0, 1.95), (L - 1.2, W - 0.9, 0.12))
    # pieds en pierre
    for sx in (-1, 1):
        blob(m["Rock"], (sx * 3.8, 0, 0.5), (1.5, 2.4, 0.7), sub=1, rough=0.25, seed=sx + 2, floor=0.0)
    # bouts de planches, seau, corde
    lathe(m["Wood"], [(0, 0.6), (0.9, 0.8), (1.0, 0.0)], 8, c=(L / 2 + 2.6, 1.8, 0))
    sweep(m["Trim"], [Vector((L / 2 + 1.8, 1.8, 0.9)), Vector((L / 2 + 2.6, 1.8, 1.6)), Vector((L / 2 + 3.4, 1.8, 0.9))], [0.06] * 3, sides=3, caps=(None, None))
    # boue pietinee
    drift(m["Sand"], (0, 0), 10.5, 6.0, 0.35, s)
    for k in range(7):
        a = rng.uniform(0, TAU)
        box(m["RockB"], (math.cos(a) * rng.uniform(3, 8), math.sin(a) * rng.uniform(3, 5), 0.2), (rng.uniform(0.5, 1.2), 0.6, 0.35), yaw=rng.uniform(0, PI))
    return m


# =============================================================================================
# OASIS : PUITS ET JARDINS
# =============================================================================================
def oasis_pal():
    return {"Rock": STONE, "RockB": STONE_B, "Wood": WOOD, "Trim": IRON, "Sand": SAND, "Accent": (56, 140, 160)}


def build_puits_oasis():
    m = Model("puits_oasis", oasis_pal())
    rng, s = m.rng, m.s
    R = 3.4
    nb = 14
    for c in range(4):
        for k in range(nb):
            a = (k + 0.5 * (c % 2)) / nb * TAU
            part = m["RockB"] if rng.random() < 0.3 else m["Rock"]
            hh = 0.95 + rng.uniform(-0.05, 0.05)
            box(part, (math.cos(a) * R, math.sin(a) * R, c * 1.0 + 0.5), (1.55, 2.0 * PI * R / nb, hh), yaw=a, jit=0.07, rng=rng)
    for k in range(nb):
        a = k / nb * TAU
        box(m["Rock"], (math.cos(a) * (R + 0.1), math.sin(a) * (R + 0.1), 4.2), (2.3, 2.0 * PI * R / nb + 0.15, 0.5), yaw=a + 0.02, jit=0.06, rng=rng)
    for k in range(nb * 2):
        a = k / (nb * 2) * TAU
        box(m["Accent"], (math.cos(a) * (R + 0.8), math.sin(a) * (R + 0.8), 2.6), (0.12, 0.8, 0.6), yaw=a)
    lathe(m["RockB"], [(1.0, R - 0.8), (4.0, R - 0.8)], 14, caps=(False, False))
    for st in range(2):
        r = R + 2.3 + st * 1.5
        n = nb + 4 + st * 4
        for k in range(n):
            a = k / n * TAU
            box(m["Rock"] if k % 3 else m["RockB"], (math.cos(a) * r, math.sin(a) * r, 0.2 + (1 - st) * 0.25), (1.6, 2.0 * PI * r / n + 0.1, 0.5 + (1 - st) * 0.5), yaw=a, jit=0.07, rng=rng)
    for sd in (-1, 1):
        beam(m["Wood"], (0, sd * R, 4.4), (0, sd * (R + 0.2), 11.0), 0.6, 0.6, jit=0.03, rng=rng)
        beam(m["Wood"], (sd * 2.2, sd * (R + 0.6), 4.4), (0, sd * R, 9.5), 0.4, 0.4)
    beam(m["Wood"], (0, -R, 11.0), (0, R, 11.0), 0.6, 0.6, jit=0.03, rng=rng)
    cyl(m["Wood"], (0, -R + 0.6, 8.8), (0, R - 0.6, 8.8), 0.75, 0.75, 9)
    for sd in (-1, 1):
        cyl(m["Trim"], (0, sd * (R - 0.55), 8.8), (0, sd * (R - 0.4), 8.8), 0.9, 0.9, 8)
    beam(m["Wood"], (0, R + 0.3, 8.8), (1.7, R + 1.4, 7.4), 0.28, 0.28)
    blob(m["Wood"], (1.9, R + 1.55, 7.2), (0.35, 0.35, 0.35), sub=1, rough=0.1, seed=1)
    for sd in (-1, 1):
        poly(m["Wood"], [(-2.6, sd * (R + 1.2), 10.2), (2.6, sd * (R + 1.2), 10.2), (2.6, 0, 12.4), (-2.6, 0, 12.4)], Vector((0, sd * 0.7, 1)))
        poly(m["Wood"], [(-2.6, 0, 12.3), (2.6, 0, 12.3), (2.6, sd * (R + 1.2), 10.1), (-2.6, sd * (R + 1.2), 10.1)], Vector((0, -sd * 0.7, -1)))
    for k in range(8):
        x = -2.4 + k * 0.69
        for sd in (-1, 1):
            beam(m["Wood"], (x, sd * (R + 1.3), 10.1), (x, sd * 0.05, 12.45), 0.3, 0.2)
    sweep(m["Trim"], [Vector((0, -0.4, 8.2)), Vector((0.05, -0.3, 6.0)), Vector((0.0, -0.2, 4.2))], [0.08] * 3, sides=3, caps=(None, None))
    lathe(m["Wood"], [(3.4, 0.6), (4.4, 0.75), (4.5, 0.75)], 8, c=(0, -0.2, 0), caps=(True, False))
    for k in range(5):
        a = rng.uniform(0, TAU)
        d = rng.uniform(7.5, 10)
        blob(m["Rock"], (math.cos(a) * d, math.sin(a) * d, 0.4), (0.9, 0.8, 0.5), sub=1, rough=0.3, seed=k, floor=0.0)
    drift(m["Sand"], (0, 0), 12.0, 12.0, 0.35, s)
    drift(m["Sand"], (-5, 6), 4.0, 3.0, 1.4, s + 1)
    return m


def crop_rows(m, x0, x1, y0, y1, n, rng, flowers=False):
    for r in range(n):
        y = lerp(y0, y1, (r + 0.5) / n)
        blob(m["Sand"], ((x0 + x1) / 2, y, 0.0), ((x1 - x0) / 2, 0.55, 0.45), sub=1, rough=0.1, seed=r, floor=0.0)
        nl = int((x1 - x0) / 0.9)
        for k in range(nl):
            x = x0 + (k + 0.5) * (x1 - x0) / nl
            tuft(m["Moss"], (x + rng.uniform(-0.2, 0.2), y, 0.3), Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 1)), rng.uniform(0.9, 1.6), rng, 3, 0.2)
            if flowers and rng.random() < 0.3:
                flower(m["Accent"], (x, y, 1.1), Z, 0.45, rng, 5, 0.3)


def garden_pal():
    return {"Wall": WALL, "Rock": STONE, "Moss": (80, 142, 70), "Accent": (232, 116, 150), "Sand": SAND, "Wood": WOOD}


def build_jardin_oasis_muret():
    m = Model("jardin_oasis_muret", garden_pal())
    rng, s = m.rng, m.s
    L, Hh, T = 26.0, 4.6, 1.8
    gap = (-2.6, 2.6)
    for (x0, x1) in ((-L / 2, gap[0]), (gap[1], L / 2)):
        n = max(2, int((x1 - x0) / 1.7))
        for k in range(n):
            xa = x0 + k * (x1 - x0) / n
            xb = xa + (x1 - x0) / n
            hh = Hh + rng.uniform(-0.15, 0.1) - (1.4 if (x0 > 0 and k == n - 1) else 0.0)
            box(m["Wall"], ((xa + xb) / 2, 0, hh / 2), (xb - xa - 0.04, T + rng.uniform(-0.1, 0.1), hh), jit=0.1, rng=rng)
            box(m["Rock"], ((xa + xb) / 2, 0, hh + 0.2), (xb - xa + 0.1, T + 0.6, 0.45), jit=0.07, rng=rng)
            if k % 2 == 0:
                box(m["Accent"], ((xa + xb) / 2, -T / 2 - 0.05, hh - 0.9), ((xb - xa) * 0.7, 0.1, 0.6))
    for x in (-L / 2, -8.0, 8.0, L / 2, gap[0] - 0.6, gap[1] + 0.6):
        box(m["Wall"], (x, 0, (Hh + 1.1) / 2), (1.5, T + 1.0, Hh + 1.1), jit=0.1, rng=rng)
        box(m["Rock"], (x, 0, Hh + 1.3), (1.8, T + 1.3, 0.5), jit=0.06, rng=rng)
    nv = 9
    for k in range(nv):
        a0, a1 = PI - PI * k / nv, PI - PI * (k + 1) / nv
        wedge(m["Rock"], (0, 0, Hh - 1.4), 2.6, 3.7, a1 + 0.01, a0 - 0.01, T + 0.8, jit=0.03, rng=rng)
    for sd in (-1, 1):
        box(m["Rock"], (sd * 3.1, 0, (Hh - 1.4) / 2), (1.1, T + 0.8, Hh - 1.4), jit=0.05, rng=rng)
    box(m["Wood"], (-1.6, -1.5, 1.6), (2.2, 0.2, 3.2), yaw=-1.0, jit=0.02, rng=rng)
    for k in range(50):
        x = rng.choice([rng.uniform(-L / 2, -3.5), rng.uniform(3.5, L / 2)])
        z = rng.uniform(0.6, Hh)
        blob(m["Moss"], (x, -T / 2 - 0.2, z), (0.5, 0.2, 0.5), sub=1, rough=0.3, seed=k)
    for k in range(10):
        flower(m["Accent"], (rng.uniform(-L / 2, L / 2), -T / 2 - 0.45, rng.uniform(1.0, Hh - 0.4)), (0, -1, 0), 0.5, rng, 5, 0.2)
    for k in range(14):
        x = rng.uniform(-L / 2, L / 2)
        blob(m["Moss"], (x, -T / 2 - 0.9, 0.5), (0.9, 0.8, 0.8), sub=1, rough=0.35, seed=k, floor=0.0)
    drift(m["Sand"], (0, -1.5), L / 2 + 1, 3.0, 0.45, s)
    return m


def build_jardin_oasis_canal():
    m = Model("jardin_oasis_canal", {"Rock": STONE, "RockB": (110, 100, 84), "Moss": (80, 142, 70), "Accent": (232, 116, 150), "Sand": SAND, "Wood": WOOD})
    rng, s = m.rng, m.s
    L = 30.0
    n = int(L / 2.2)
    for sd in (-1, 1):
        for k in range(n):
            x = -L / 2 + (k + 0.5) * L / n
            box(m["Rock"] if rng.random() > 0.3 else m["RockB"], (x, sd * 2.1, 0.55), (L / n - 0.08, 1.2, 1.1 + rng.uniform(-0.05, 0.1)), jit=0.06, rng=rng)
    box(m["RockB"], (0, 0, 0.12), (L, 3.0, 0.24))
    for k in range(18):
        blob(m["Rock"], (rng.uniform(-L / 2, L / 2), rng.uniform(-1, 1), 0.2), (0.4, 0.3, 0.2), sub=1, rough=0.3, seed=k, floor=0.2)
    for sd in (-1, 1):
        box(m["Wood"], (4.0, sd * 1.7, 1.6), (0.5, 0.5, 3.2), jit=0.03, rng=rng)
    box(m["Wood"], (4.0, 0, 3.2), (0.5, 4.2, 0.45), jit=0.03, rng=rng)
    box(m["Wood"], (4.0, 0, 0.9), (0.2, 3.0, 1.2))
    box(m["Wood"], (4.0, 0, 3.8), (0.3, 0.3, 1.0))
    for k in range(6):
        box(m["Wood"], (-8.0, -1.4 + k * 0.56, 1.35), (2.6, 0.5, 0.2), jit=0.02, rng=rng)
    for sd in (-1, 1):
        beam(m["Wood"], (-9.4, sd * 1.1, 0.8), (-9.4, sd * 1.1, 1.3), 0.28, 0.28)
    for sd in (-1, 1):
        for blk in range(3):
            x0 = -L / 2 + 1.0 + blk * 10.0
            x1 = x0 + 8.0
            y0, y1 = (3.1, 8.8) if sd == 1 else (-8.8, -3.1)
            box(m["Sand"], ((x0 + x1) / 2, (y0 + y1) / 2, 0.12), (x1 - x0, y1 - y0, 0.24), jit=0.04, rng=rng)
            crop_rows(m, x0 + 0.5, x1 - 0.5, y0 + 0.4, y1 - 0.4, 4, rng, flowers=(blk == 1))
            for sx in (x0, x1):
                box(m["RockB"], (sx, (y0 + y1) / 2, 0.35), (0.5, y1 - y0, 0.7), jit=0.04, rng=rng)
    blob(m["Moss"], (-13.5, 5.0, 2.0), (2.0, 2.0, 1.6), sub=2, rough=0.3, seed=2, floor=0.4)
    beam(m["Wood"], (-13.5, 5.0, 0), (-13.5, 5.0, 1.4), 0.45, 0.45)
    return m


def build_jardin_oasis_parterre():
    m = Model("jardin_oasis_parterre", garden_pal())
    rng, s = m.rng, m.s
    S = 16.0
    for (cx, cy, yaw) in ((0, -S / 2, 0.0), (0, S / 2, 0.0), (-S / 2, 0, PI / 2), (S / 2, 0, PI / 2)):
        spans = [(-S / 2, -2.2), (2.2, S / 2)] if (cx == 0 and cy == -S / 2) else [(-S / 2, S / 2)]
        for (a, b) in spans:
            n = max(2, int((b - a) / 1.8))
            for k in range(n):
                t0 = a + k * (b - a) / n
                t1 = t0 + (b - a) / n
                tm = (t0 + t1) / 2
                px, py = (tm, cy) if yaw == 0 else (cx, tm)
                hh = 1.9 + rng.uniform(-0.1, 0.15)
                sx, sy = ((t1 - t0 - 0.04), 1.1) if yaw == 0 else (1.1, (t1 - t0 - 0.04))
                box(m["Wall"], (px, py, hh / 2), (sx, sy, hh), jit=0.07, rng=rng)
                box(m["Rock"], (px, py, hh + 0.15), (sx + 0.08 if yaw == 0 else 1.5, 1.5 if yaw == 0 else sy + 0.08, 0.35), jit=0.05, rng=rng)
    box(m["Sand"], (0, 0, 0.1), (S - 1.2, 2.2, 0.2))
    box(m["Sand"], (0, 0, 0.1), (2.2, S - 1.2, 0.2))
    for k in range(16):
        a = k / 16 * TAU
        box(m["Rock"], (math.cos(a) * 2.2, math.sin(a) * 2.2, 0.45), (0.9, 2.0 * PI * 2.2 / 16 + 0.1, 0.9), yaw=a, jit=0.05, rng=rng)
    lathe(m["Accent"], [(0.2, 1.7), (0.6, 1.7)], 14, caps=(True, False))
    for (sx, sy) in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        x0, x1 = (1.6, 7.2) if sx == 1 else (-7.2, -1.6)
        y0, y1 = (1.6, 7.2) if sy == 1 else (-7.2, -1.6)
        box(m["Sand"], ((x0 + x1) / 2, (y0 + y1) / 2, 0.14), (x1 - x0, y1 - y0, 0.28), jit=0.04, rng=rng)
        crop_rows(m, x0 + 0.4, x1 - 0.4, y0 + 0.4, y1 - 0.4, 4, rng, flowers=(sx * sy > 0))
    for k in range(4):
        x = -6.0 + k * 4.0
        beam(m["Wood"], (x, 6.4, 0), (x, 6.4, 5.0), 0.3, 0.3)
        beam(m["Wood"], (x, 6.4, 5.0), (x, 3.4, 5.4), 0.25, 0.25)
    beam(m["Wood"], (-6, 3.4, 5.4), (6, 3.4, 5.4), 0.25, 0.25)
    beam(m["Wood"], (-6, 6.4, 5.0), (6, 6.4, 5.0), 0.25, 0.25)
    for k in range(26):
        blob(m["Moss"], (rng.uniform(-6.5, 6.5), rng.uniform(3.4, 6.4), rng.uniform(4.6, 5.3)), (0.7, 0.7, 0.35), sub=1, rough=0.3, seed=k)
    drift(m["Sand"], (0, 0), S / 2 + 2.5, S / 2 + 2.5, 0.2, s)
    return m


# =============================================================================================
# EPAVES DE CARAVANE
# =============================================================================================
def wheel(sub, c, r, spokes=10, broken=0, tilt=None):
    """Roue a rayons dans le plan XZ local (axe Y), centre c ; tilt = rotation 3x3."""
    w = Model("w", {"Wood": WOOD, "Trim": IRON})
    w.rng = sub.rng
    for k in range(spokes):
        if k < broken:
            continue
        a = k / spokes * TAU
        beam(w["Wood"], (0, 0, 0), (math.cos(a) * (r - 0.3), 0, math.sin(a) * (r - 0.3)), 0.34, 0.34)
    for k in range(12):
        if broken and k in (3, 4):
            continue
        a0, a1 = k / 12 * TAU, (k + 1) / 12 * TAU
        beam(w["Wood"], (math.cos(a0) * r, 0, math.sin(a0) * r), (math.cos(a1) * r, 0, math.sin(a1) * r), 0.85, 0.7, up=(0, 1, 0))
    if not broken:
        sweep(w["Trim"], [Vector((math.cos(k / 24 * TAU) * (r + 0.45), 0, math.sin(k / 24 * TAU) * (r + 0.45))) for k in range(25)], [0.16] * 25, sides=4, caps=(None, None))
    cyl(w["Wood"], (0, -0.7, 0), (0, 0.7, 0), 0.85, 0.85, 8)
    cyl(w["Trim"], (0, -0.82, 0), (0, 0.82, 0), 0.38, 0.38, 6)
    import_parts(sub, w, tilt if tilt is not None else Matrix.Identity(3), c)


def cart():
    """Chariot a ridelles construit dans un sous-modele (pieces Wood, Trim, Roof, Accent)."""
    sub = Model("cart_a", {"Wood": WOOD, "Trim": IRON, "Roof": CANVAS, "Accent": (170, 44, 40)})
    rng = sub.rng
    L, W = 11.0, 5.6
    zb = 3.0
    n = 10
    for k in range(n):
        box(sub["Wood"], (-L / 2 + (k + 0.5) * L / n, 0, zb), (L / n - 0.06, W, 0.35), jit=0.03, rng=rng)
    for sd in (-1, 1):
        beam(sub["Wood"], (-L / 2, sd * 1.8, zb - 0.4), (L / 2, sd * 0.6, zb - 0.4), 0.45, 0.45, jit=0.02, rng=rng)
        for k in range(4):
            if rng.random() < 0.2 and sd == 1:
                continue
            box(sub["Wood"], (0.0, sd * (W / 2 - 0.15), zb + 0.7 + k * 0.62), (L - rng.uniform(0, 3.0 if k == 3 else 0.2), 0.3, 0.55), jit=0.03, rng=rng)
        for xx in (-L / 2 + 0.3, 0, L / 2 - 0.3):
            beam(sub["Wood"], (xx, sd * (W / 2 - 0.15), zb), (xx, sd * (W / 2 - 0.15), zb + 3.0), 0.4, 0.4, jit=0.02, rng=rng)
            stud(sub["Trim"], (xx, sd * (W / 2 + 0.07), zb + 2.4), (0, sd, 0), 0.16, 0.1)
    box(sub["Wood"], (-L / 2, 0, zb + 1.2), (0.3, W, 2.4), jit=0.03, rng=rng)
    for k in range(3):
        x = -L / 2 + 1.4 + k * 2.7
        pts = [Vector((x, math.cos(t) * (W / 2 - 0.1), zb + 2.7 + math.sin(t) * 2.8)) for t in [PI * i / 8 for i in range(9)]]
        if k == 2:
            pts = pts[:5]
        sweep(sub["Wood"], pts, [0.17] * len(pts), sides=4, caps=("flat", "flat"))
    for (x0, x1) in ((-L / 2 + 1.4, -L / 2 + 4.1), (-L / 2 + 4.1, -L / 2 + 6.8)):
        P1 = [(x0, -2.6, zb + 2.7), (x1, -2.6, zb + 2.7), (x1, -0.5, zb + 5.5), (x0, 0.2, zb + 5.3)]
        poly(sub["Roof"], P1, Vector((0, -0.3, 1)))
        poly(sub["Roof"], [(a, b, c - 0.1) for a, b, c in reversed(P1)], Vector((0, 0.3, -1)))
    poly(sub["Roof"], [(-L / 2 + 1.4, 2.7, zb + 2.7), (-L / 2 + 2.6, 2.7, zb + 2.7), (-L / 2 + 2.2, 3.4, zb - 0.6), (-L / 2 + 1.0, 3.6, zb - 0.9)], Vector((0, 1, 0.3)))
    poly(sub["Roof"], [(-L / 2 + 1.0, 3.6, zb - 0.9), (-L / 2 + 2.2, 3.4, zb - 0.6), (-L / 2 + 2.6, 2.7, zb + 2.7), (-L / 2 + 1.4, 2.7, zb + 2.7)], Vector((0, -1, -0.3)))
    beam(sub["Wood"], (L / 2, 0, zb - 0.4), (L / 2 + 5.5, 0, zb - 0.9), 0.5, 0.5, jit=0.04, rng=rng)
    for k in range(3):
        sweep(sub["Trim"], [Vector((L / 2 + 5.2, 0, zb - 0.9)), Vector((L / 2 + 5.8, 0.3 * k, zb - 1.8 - 0.2 * k)), Vector((L / 2 + 6.5, 0.6 * k, 0.4))], [0.08] * 3, sides=3, caps=(None, None))
    for x in (-L / 2 + 1.6, L / 2 - 1.8):
        cyl(sub["Wood"], (x, -W / 2 - 0.6, zb - 1.2), (x, W / 2 + 0.6, zb - 1.2), 0.38, 0.38, 6)
    for x, sd in ((-L / 2 + 1.6, -1), (-L / 2 + 1.6, 1), (L / 2 - 1.8, 1)):
        wheel(sub, (x, sd * (W / 2 + 0.9), zb - 1.2), 2.9)
    for (x, y, sx, sy, sz) in ((-1.0, -0.8, 2.2, 1.8, 1.6), (2.3, 0.9, 1.8, 1.8, 1.4)):
        box(sub["Wood"], (x, y, zb + 0.2 + sz / 2), (sx, sy, sz), yaw=rng.uniform(-0.3, 0.3), jit=0.05, rng=rng)
    blob(sub["Accent"], (-3.6, 1.0, zb + 0.8), (1.2, 0.9, 0.7), sub=1, rough=0.2, seed=1)
    return sub


def ground_lift(m):
    zs = [v.co.z for p in m.p.values() for v in p.bm.verts]
    lift = -min(zs)
    for p in m.p.values():
        for v in p.bm.verts:
            v.co.z += lift


def build_carcasse_chariot_a():
    m = Model("carcasse_chariot_a", {"Wood": WOOD, "Trim": IRON, "Roof": CANVAS, "Accent": (170, 44, 40), "Sand": SAND})
    rng, s = m.rng, m.s
    sub = cart()
    sub.rng = rng
    wheel(sub, (-6.5, -9.0, 0.6), 2.9, broken=2, tilt=rotx(PI / 2 - 0.14))
    import_parts(m, sub, rotx(-0.2) @ roty(0.05), (0, 0, 0))
    ground_lift(m)
    for k in range(5):
        a = rng.uniform(0, TAU)
        box(m["Wood"], (math.cos(a) * rng.uniform(7, 11), math.sin(a) * rng.uniform(4, 7), 0.25), (rng.uniform(1.2, 2.5), 0.5, 0.3), yaw=rng.uniform(0, PI), jit=0.04, rng=rng)
    drift(m["Sand"], (1.0, 4.2), 9.0, 4.5, 2.4, s)
    drift(m["Sand"], (-7.0, -3.0), 5.0, 4.0, 1.0, s + 1)
    drift(m["Sand"], (6, -2.0), 5.0, 3.5, 0.9, s + 2)
    return m


def build_carcasse_chariot_b():
    m = Model("carcasse_chariot_b", {"Wood": WOOD, "Trim": IRON, "Roof": CANVAS, "Accent": (170, 44, 40), "Sand": SAND})
    rng, s = m.rng, m.s
    sub = cart()
    import_parts(m, sub, rotx(PI / 2 + 0.1) @ rotz(0.4), (0, 0, 0))
    ground_lift(m)
    for k in range(9):
        a = rng.uniform(0, TAU)
        d = rng.uniform(6, 13)
        x, y = math.cos(a) * d, math.sin(a) * d
        r = rng.random()
        if r < 0.4:
            box(m["Wood"], (x, y, 0.8), (1.6, 1.4, 1.5), yaw=rng.uniform(0, PI), rot=rotx(rng.uniform(-0.3, 0.3)), jit=0.06, rng=rng)
        elif r < 0.7:
            blob(m["Roof"], (x, y, 0.6), (1.3, 0.8, 0.7), sub=1, rough=0.2, seed=k, floor=0.0)
        elif r < 0.85:
            lathe(m["Wood"], [(0, 0.7), (0.5, 0.95), (1.5, 0.95), (2.0, 0.7)], 9, c=(x, y, 0))
            lathe(m["Trim"], [(0.5, 0.97), (0.62, 0.99), (0.74, 0.97)], 9, c=(x, y, 0), caps=(False, False))
        else:
            blob(m["Accent"], (x, y, 0.5), (1.6, 0.7, 0.45), sub=1, rough=0.25, seed=k, floor=0.0)
    drift(m["Sand"], (0, 3), 10.0, 6.0, 2.8, s)
    drift(m["Sand"], (-6, -4), 6.0, 4.0, 1.2, s + 1)
    return m


# =============================================================================================
# OBELISQUES
# =============================================================================================
def obelisk_glyphs(part, zs, rb, rt, H, z0, lean, brk_top=None):
    for fidx in range(4):
        ang = fidx * PI / 2
        nrm = Vector((math.cos(ang), math.sin(ang), 0))
        tan = Vector((-math.sin(ang), math.cos(ang), 0))
        for k, z in enumerate(zs):
            t = (z - z0) / H
            half = lerp(rb, rt, t) * 0.7071
            c = nrm * (half + 0.06) + Vector((lean * (z - z0), 0, 0))
            kind = k % 3
            if kind == 0:
                box(part, (c.x, c.y, z), (0.14, half * 0.7, 0.4), yaw=ang)
                box(part, (c.x, c.y, z + 0.7), (0.14, 0.4, 1.0), yaw=ang)
            elif kind == 1:
                box(part, (c.x, c.y, z), (0.14, half * 0.9, 0.3), yaw=ang)
                box(part, (c.x + tan.x * half * 0.3, c.y + tan.y * half * 0.3, z + 0.65), (0.14, 0.35, 0.9), yaw=ang)
            else:
                box(part, (c.x, c.y, z), (0.14, half * 0.5, half * 0.5), yaw=ang, rot=rotx(0.78))


def obelisk_pal():
    return {"Rock": STONE, "RockB": STONE_B, "Trim": (84, 70, 58), "Accent": (216, 168, 62), "Sand": SAND}


def obelisk_base(m):
    rng = m.rng
    for k, (w, h, z) in enumerate(((11.0, 1.2, 0.0), (8.6, 1.2, 1.2), (6.8, 1.0, 2.4))):
        box(m["Rock"] if k != 1 else m["RockB"], (0, 0, z + h / 2), (w, w, h), jit=0.06, rng=rng)


def build_obelisque_balise():
    m = Model("obelisque_balise", obelisk_pal())
    rng, s = m.rng, m.s
    H, rb, rt, lean = 34.0, 3.9, 2.5, 0.04
    z0 = 3.4
    obelisk_base(m)
    tmp = Part("tmp", ROCK)
    lathe(tmp, [(z0, rb), (z0 + H * 0.5, lerp(rb, rt, 0.5)), (z0 + H, rt)], 4, yaw=PI / 4, shear=(lean, 0))
    redistribute(tmp, [m["Rock"], m["RockB"]], lambda cc: 1 if ((cc.z - z0) // 3.4) % 5 == 4 else 0)
    for fidx in range(4):
        ang = fidx * PI / 2
        nrm = Vector((math.cos(ang), math.sin(ang), 0))
        for k in range(1, int(H / 3.4)):
            z = z0 + 3.4 * k
            half = lerp(rb, rt, (z - z0) / H) * 0.7071
            c = nrm * (half + 0.05) + Vector((lean * (z - z0), 0, 0))
            box(m["Trim"], (c.x, c.y, z), (0.12, half * 1.96, 0.14), yaw=ang)
    obelisk_glyphs(m["Trim"], [z0 + 3.5 + k * 2.6 for k in range(10) if z0 + 3.5 + k * 2.6 < z0 + H - 3], rb, rt, H, z0, lean)
    zt = z0 + H
    lathe(m["Accent"], [(zt, rt), (zt + 3.6, 0.0)], 4, yaw=PI / 4, shear=(lean, 0))
    lathe(m["Trim"], [(zt - 0.3, rt * 1.05), (zt, rt * 1.05), (zt + 0.3, rt)], 4, yaw=PI / 4, shear=(lean, 0), caps=(False, False))
    for k in range(10):
        z = rng.uniform(1.0, H - 4) + z0
        half = lerp(rb, rt, (z - z0) / H) * 1.414
        a = rng.choice((PI / 4, 3 * PI / 4, 5 * PI / 4, 7 * PI / 4))
        blob(m["RockB"], (math.cos(a) * half * 0.98 + lean * (z - z0), math.sin(a) * half * 0.98, z), (0.35, 0.35, 0.5), sub=1, rough=0.3, seed=k)
    rubble(m, m["Rock"], 5, 0, 0, 8, 0.9)
    drift(m["Sand"], (0, 0), 8.5, 8.5, 1.1, s)
    drift(m["Sand"], (4, -2), 4.0, 3.0, 2.0, s + 1)
    return m


def build_obelisque_brise():
    m = Model("obelisque_brise", obelisk_pal())
    rng, s = m.rng, m.s
    Hs, rb, rt = 14.0, 3.9, 3.1
    z0 = 3.4
    obelisk_base(m)
    tmp = Part("tmp", ROCK)
    lathe(tmp, [(z0, rb), (z0 + Hs * 0.5, (rb + rt) / 2), (z0 + Hs, rt)], 4, yaw=PI / 4, zmod=lambda a, z, i: (rng.uniform(-2.2, 0.4) if i == 2 else 0.0))
    redistribute(tmp, [m["Rock"], m["RockB"]], lambda cc: 1 if ((cc.z - z0) // 3.4) % 5 == 4 else 0)
    obelisk_glyphs(m["Trim"], [z0 + 2.6 + k * 2.6 for k in range(4)], rb, rt, Hs, z0, 0.0)
    sub = Model("sub", {"Rock": STONE, "RockB": STONE_B, "Trim": (84, 70, 58), "Accent": (216, 168, 62)})
    tmp2 = Part("tmp", ROCK)
    L = 17.0
    lathe(tmp2, [(0, 3.4), (L * 0.5, 3.0), (L, 2.5)], 4, yaw=PI / 4, zmod=lambda a, z, i: (rng.uniform(0, 1.6) if i == 0 else 0.0))
    redistribute(tmp2, [sub["Rock"], sub["RockB"]], lambda cc: 1 if (cc.z // 3.4) % 5 == 4 else 0)
    lathe(sub["Accent"], [(L, 2.5), (L + 3.4, 0.0)], 4, yaw=PI / 4)
    lathe(sub["Trim"], [(L - 0.3, 2.6), (L, 2.6), (L + 0.3, 2.5)], 4, yaw=PI / 4, caps=(False, False))
    obelisk_glyphs(sub["Trim"], [2.0 + k * 2.8 for k in range(5)], 3.4, 2.5, L, 0.0, 0.0)
    import_parts(m, sub, rotz(-0.7) @ roty(PI / 2 - 0.22), (8.5, -9.0, 3.4))
    fallen_blocks(m, 9, 4, -4, 12, 1.5)
    rubble(m, m["Rock"], 7, 0, 0, 10, 1.1)
    rubble(m, m["RockB"], 6, 4, -4, 9, 0.8)
    drift(m["Sand"], (0, 0), 9.0, 9.0, 1.5, s)
    drift(m["Sand"], (11, -9), 7.0, 5.0, 1.8, s + 1)
    return m


# =============================================================================================
# CROUTES DE SEL CRAQUELEES
# =============================================================================================
def clip_poly(pts, nrm, d):
    """Garde la partie de pts telle que nrm.p <= d."""
    out = []
    n = len(pts)
    for i in range(n):
        a, b = pts[i], pts[(i + 1) % n]
        da, db = nrm[0] * a[0] + nrm[1] * a[1] - d, nrm[0] * b[0] + nrm[1] * b[1] - d
        if da <= 0:
            out.append(a)
        if (da < 0 < db) or (db < 0 < da):
            t = da / (da - db)
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def build_salt(name, W, Dp, cell, raised, tufts):
    m = Model(name, {"Rock": (238, 236, 226), "RockB": (196, 190, 176), "Sand": (134, 112, 90)})
    rng, s = m.rng, m.s
    cols, rows = int(W / cell), int(Dp / cell)
    pts = {}
    for j in range(-1, rows + 2):
        for i in range(-1, cols + 2):
            pts[(i, j)] = (-W / 2 + (i + 0.5) * W / cols + rng.uniform(-0.38, 0.38) * cell, -Dp / 2 + (j + 0.5) * Dp / rows + rng.uniform(-0.38, 0.38) * cell)
    box(m["Sand"], (0, 0, 0.1), (W, Dp, 0.2))
    for j in range(rows):
        for i in range(cols):
            p = pts[(i, j)]
            pl = [(-W / 2, -Dp / 2), (W / 2, -Dp / 2), (W / 2, Dp / 2), (-W / 2, Dp / 2)]
            for di in (-1, 0, 1):
                for dj in (-1, 0, 1):
                    if (di == 0 and dj == 0) or len(pl) < 3:
                        continue
                    q = pts[(i + di, j + dj)]
                    nrm = (q[0] - p[0], q[1] - p[1])
                    ln = math.hypot(*nrm)
                    nrm = (nrm[0] / ln, nrm[1] / ln)
                    pl = clip_poly(pl, nrm, nrm[0] * (p[0] + q[0]) / 2 + nrm[1] * (p[1] + q[1]) / 2)
            if len(pl) < 3:
                continue
            cx = sum(x for x, _ in pl) / len(pl)
            cy = sum(y for _, y in pl) / len(pl)
            gap = 0.28 + rng.uniform(0, 0.12)

            def shrink(poly_, amt):
                out = []
                for x, y in poly_:
                    dx, dy = x - cx, y - cy
                    ln = math.hypot(dx, dy) or 1
                    k = max(0.0, (ln - amt) / ln)
                    out.append((cx + dx * k, cy + dy * k))
                return out
            outer = shrink(pl, gap)
            inner = shrink(outer, 0.45)
            h = 0.55 + rng.uniform(0, 0.35) + raised * rng.random()
            curl = 0.25 + raised * 0.35 * rng.random()
            tl = (rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05))

            def zo(x, y):
                return h + curl + tl[0] * (x - cx) + tl[1] * (y - cy)

            def zi(x, y):
                return h + tl[0] * (x - cx) + tl[1] * (y - cy) - 0.06
            n = len(outer)
            oV = [pv(m["RockB"], (x, y, zo(x, y))) for x, y in outer]
            iV = [pv(m["RockB"], (x, y, zi(x, y))) for x, y in inner]
            bV = [pv(m["RockB"], (x, y, 0.1)) for x, y in outer]
            for k in range(n):
                k2 = (k + 1) % n
                mkface(m["RockB"], [oV[k], oV[k2], bV[k2], bV[k]], Vector((outer[k][0] - cx, outer[k][1] - cy, 0)))
                mkface(m["RockB"], [oV[k], oV[k2], iV[k2], iV[k]], Vector((0, 0, 1)))
            mkface(m["Rock"], [pv(m["Rock"], (x, y, zi(x, y))) for x, y in inner], Vector((0, 0, 1)))
            if tufts and rng.random() < 0.45:
                for _ in range(rng.randint(1, 3)):
                    a = rng.uniform(0, TAU)
                    d_ = rng.uniform(0, 0.5) * cell * 0.4
                    px, py = cx + math.cos(a) * d_, cy + math.sin(a) * d_
                    z = zi(px, py)
                    lathe(m["Rock"], [(z, rng.uniform(0.2, 0.4)), (z + rng.uniform(0.5, 1.3), 0.0)], 5, c=(px, py, 0), yaw=rng.uniform(0, 1), shear=(rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2)))
    return m


def build_croute_sel_a():
    return build_salt("croute_sel_a", 44.0, 36.0, 7.0 if FAST else 5.6, 0.2, False)


def build_croute_sel_b():
    return build_salt("croute_sel_b", 44.0, 36.0, 4.5 if FAST else 3.0, 0.55, True)



# =============================================================================================
# ARCHE DE GRES, FALAISES TROGLODYTES, TERMITIERES
# =============================================================================================
def sandstone_pal():
    return {"Rock": ROCK, "RockB": ROCK_B, "Sand": SAND}


def ledge_fn(z, period, amp, seed, warp=1.8):
    f = ((z + warp * nz(0, 0, z * 0.1, seed)) / period) % 1.0
    return -amp * sstep(0.62, 1.0, f) + amp * 0.5 * (1 - f)


def superell(a, n=4.0):
    return 1.0 / (abs(math.cos(a)) ** n + abs(math.sin(a)) ** n) ** (1.0 / n)


def build_arche_gres():
    m = Model("arche_gres", sandstone_pal())
    rng, s = m.rng, m.s
    a, b, z0 = 15.0, 15.0, 7.0
    pts, rx, ry = [], [], []
    for z in (0.0, 3.5):
        pts.append(Vector((-a, 0, z)))
    N = 16
    for k in range(N + 1):
        t = PI - PI * k / N
        pts.append(Vector((a * math.cos(t), 0, z0 + b * math.sin(t) * 0.0 + b * math.sin(t))))
    for z in (3.5, 0.0):
        pts.append(Vector((a, 0, z)))
    n = len(pts)
    tmp = Part("tmp", ROCK)
    # largeur (profondeur Y) et epaisseur dans le plan
    radii_y, radii_p = [], []
    for i, p in enumerate(pts):
        arcness = clamp((p.z - 3.0) / 14.0)
        crown = math.sin(clamp((i - 2) / N) * PI) if 2 <= i <= N + 2 else 0.0
        radii_y.append(lerp(10.0, 6.6, crown))
        radii_p.append(lerp(5.0, 3.4, crown))
    # sweep manuel : section superelliptique, plan XZ
    rings = []
    sides = 16
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        side = Vector((0, 1, 0))
        oth = t.cross(side)
        ring = []
        for k in range(sides):
            ang = k / sides * TAU
            e = superell(ang, 3.2)
            q = side * math.cos(ang) * radii_y[i] * e + oth * math.sin(ang) * radii_p[i] * e
            w = p + q
            w.z += 0
            h = fbm(w.x * 0.09, w.y * 0.09, w.z * 0.09, s, 3)
            nrm = q.normalized()
            w += nrm * (1.7 * h + ledge_fn(w.z, 3.8, 0.9, s))
            ring.append(tmp.bm.verts.new(w))
        rings.append(ring)
    fl = []
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            fl.append(mkface(tmp, [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]))
    fl.append(mkface(tmp, rings[0]))
    fl.append(mkface(tmp, rings[-1]))
    orient(tmp, fl)
    # pitons de renfort
    for (x, y, h, r) in ((-19.5, 6, 9.0, 4.2), (19.0, -5, 6.5, 3.6)):
        rows = [(0, r * 1.2), (h * 0.3, r), (h * 0.7, r * 0.9), (h, r * 0.6)]
        lathe(tmp, rows, 14, c=(x, y, 0), mod=lambda ang, z, i: 1 + 0.2 * fbm(math.cos(ang) * 2, math.sin(ang) * 2, z * 0.2, s + 3) + ledge_fn(z, 2.6, 0.12, s) * 0.3)
    redistribute(tmp, [m["Rock"], m["RockB"]], strata_pick(3.2, s, frac_b=0.42))
    for k in range(7):
        x = rng.uniform(-9, 9)
        blob(m["RockB"] if k % 2 else m["Rock"], (x, rng.uniform(-3, 3), 7 + 15 * math.sin(clamp((x + 15) / 30) * PI) * 0.0 + 0.0), (2.0, 2.0, 1.2), sub=1, rough=0.35, seed=k, floor=0.0)
    rubble(m, m["Rock"], 8, 0, 0, 20, 1.6)
    rubble(m, m["RockB"], 5, 0, 0, 22, 1.2)
    drift(m["Sand"], (-15, 0), 9.0, 11.0, 3.4, s)
    drift(m["Sand"], (15, 0), 9.0, 11.0, 2.8, s + 1)
    drift(m["Sand"], (0, -6), 18.0, 3.5, 1.1, s + 2)
    return m


def opening_fit(m, info, kind, rng, balcony=False, awning=None):
    """Garnit une ouverture : cadre, porte ou volets, linteau, seuil, enduit."""
    u0, u1 = info["u"]
    v0, v1 = info["v"]
    w, h = u1 - u0, v1 - v0
    inward = info["inward"]
    t = Z.cross(inward).normalized()
    yaw = math.atan2(t.y, t.x)
    cen = info["center"]
    fy = cen.copy()
    floor_c = Vector((fy.x, fy.y, v0))
    wood, rock = m["Wood"], m["Rock"]
    dp = info["depth"]
    # enduit autour
    if "Wall" in m.p:
        pc = cen + inward * -0.25
        if rng.random() < 0.6:
            box(m["Wall"], (pc.x, pc.y, (v0 + v1) / 2 + 0.2), (w + 1.5, 0.4, h + 0.9), yaw=yaw, jit=0.1, rng=rng)
    # cadre
    jam = cen + inward * -0.3
    for sd in (-1, 1):
        box(wood, (jam.x + t.x * sd * (w / 2 + 0.2), jam.y + t.y * sd * (w / 2 + 0.2), (v0 + v1) / 2), (0.5, 0.55, h + 0.6), yaw=yaw, jit=0.03, rng=rng)
    box(wood, (jam.x, jam.y, v1 + 0.3), (w + 1.5, 0.6, 0.6), yaw=yaw, jit=0.03, rng=rng)
    box(rock, (jam.x, jam.y - 0.5, v1 + 0.95), (w + 2.4, 1.4, 0.6), yaw=yaw, jit=0.08, rng=rng)
    box(rock, (jam.x, jam.y - 0.55, v0 - 0.15), (w + 1.4, 1.5, 0.5), yaw=yaw, jit=0.06, rng=rng)
    P = cen + inward * dp * 0.5
    if kind == "door":
        nb = 5
        bw = w / nb
        for k in range(nb):
            x = (k - (nb - 1) / 2) * bw
            hh = h - 0.3 - rng.uniform(0, 0.15)
            box(wood, (P.x + t.x * x, P.y + t.y * x, v0 + hh / 2), (bw - 0.05, 0.3, hh), yaw=yaw, jit=0.02, rng=rng)
        for zz in (v0 + h * 0.2, v0 + h * 0.75):
            box(m["Trim"] if "Trim" in m.p else wood, (P.x - inward.x * 0.2, P.y - inward.y * 0.2, zz), (w - 0.1, 0.12, 0.35), yaw=yaw)
            for k in range(nb):
                x = (k - (nb - 1) / 2) * bw
                stud(m["Trim"] if "Trim" in m.p else wood, (P.x + t.x * x - inward.x * 0.27, P.y + t.y * x - inward.y * 0.27, zz), -inward, 0.12, 0.1)
        box(wood, (P.x - inward.x * 0.2 + t.x * w * 0.3, P.y - inward.y * 0.2 + t.y * w * 0.3, v0 + h * 0.5), (0.25, 0.14, 0.5), yaw=yaw)
    else:
        for sd in (-1, 1):
            op = sd == 1
            ang = 1.15 if op else 0.0
            hinge = P + t * sd * (w / 2)
            leaf = w / 2
            if op:
                c = hinge - t * sd * leaf / 2 * math.cos(ang) - inward * leaf / 2 * math.sin(ang)
                box(wood, (c.x, c.y, (v0 + v1) / 2), (leaf, 0.2, h - 0.15), yaw=yaw - sd * ang * 0 + ang * sd * -1)
            else:
                c = hinge - t * sd * leaf / 2
                box(wood, (c.x, c.y, (v0 + v1) / 2), (leaf - 0.05, 0.2, h - 0.15), yaw=yaw)
                box(wood, (c.x, c.y - inward.y * 0.12, (v0 + v1) / 2), (leaf - 0.2, 0.08, 0.2), yaw=yaw)
    return P


def stair_up(m, x_start, x_end, z_top, y_front, rng, width=3.4, rise=0.72):
    n = max(2, int(z_top / rise))
    d = (x_end - x_start) / n
    for k in range(n):
        x = x_start + d * (k + 0.5)
        top = (k + 1) * z_top / n
        box(m["Rock"] if k % 5 else m["RockB"], (x, y_front, top / 2), (abs(d) + 0.04, width, top), jit=0.05, rng=rng)
        # garde-corps taille dans la roche (cote exterieur)
        ph = top + 1.0 + rng.uniform(-0.1, 0.1)
        box(m["RockB"], (x, y_front - width / 2 - 0.2, ph / 2), (abs(d) + 0.04, 0.6, ph), jit=0.05, rng=rng)


def build_cliff(name, W, H, D, openings, stairs, extra, pal, awning_parts=False):
    m = Model(name, pal)
    rng, s = m.rng, m.s
    sp = strata_pick(3.4, s, frac_b=0.4)

    def surf(u, v):
        e_side = min(u + W / 2 * 0.93, W / 2 * 0.93 - u)
        taper = (1 - clamp(e_side / 5.0)) ** 2 * 5.8
        top = (1 - clamp((H - v) / 5.0)) ** 2 * 4.0
        y = 2.3 * fbm(u * 0.11, 0, v * 0.11, s, 3) + ledge_fn(v, 4.2, 0.9, s) + 0.5 * nz(u * 0.45, 0, v * 0.45, s + 1) + taper + top
        return Vector((u, y, v)), Vector((0, 1, 0))

    ops = [(o["u"] - o["w"] / 2, o["u"] + o["w"] / 2, o["v"], o["v"] + o["h"]) for o in openings]
    step = 2.6 if FAST else 1.7
    us = lines_between(-W / 2 * 0.93, W / 2 * 0.93, step, [x for o in ops for x in (o[0], o[1])])
    vs = lines_between(0.0, H, step, [x for o in ops for x in (o[2], o[3])])
    rockp = lambda u, v: m["RockB"] if sp(Vector((u, 0, v))) else m["Rock"]
    infos = facade(rockp, us, vs, surf, ops, 3.6, m["RockB"], m["Trim"] if "Trim" in m.p else m["Wood"], rng)
    tmp = Part("tmp", ROCK)

    def mod(a, z, i):
        return superell(a, 6.0) * (1 + 0.05 * fbm(math.cos(a) * 2, math.sin(a) * 2, z * 0.1, s + 5, 2)) + ledge_fn(z, 4.2, 0.9, s) * 0.02

    rows = [(0, 1.04), (H * 0.35, 1.0), (H * 0.7, 0.99), (H, 0.97), (H + 0.8, 0.94), (H + 1.6, 0.86), (H + 2.2, 0.7)]
    lathe(tmp, rows, 40 if not FAST else 24, c=(0, D / 2 + 1.2, 0), mod=mod, sc=(W / 2, D / 2))
    redistribute(tmp, [m["Rock"], m["RockB"]], strata_pick(3.4, s, frac_b=0.4))
    for o, info in zip(openings, infos):
        opening_fit(m, info, o["kind"], rng)
    for st in stairs:
        stair_up(m, st["x0"], st["x1"], st["z"], -1.4, rng)
    extra(m, infos, openings)
    # blocs et sable au pied
    rubble(m, m["Rock"], 8, 0, -3, W * 0.45, 1.8)
    rubble(m, m["RockB"], 6, 0, -2, W * 0.5, 1.3)
    for k in range(5):
        x = (k - 2) * W / 5.2 + rng.uniform(-2, 2)
        drift(m["Sand"], (x, -4.5), W / 8 + rng.uniform(0, 3), 5.0, rng.uniform(1.4, 3.2), s + k)
    for k in range(4):
        x = rng.uniform(-W / 2.4, W / 2.4)
        blob(m["RockB"], (x, D / 2 + 1.2, H + 1.5), (3.5, 3.0, 1.4), sub=1, rough=0.3, seed=k, floor=H)
    return m


def balcony(m, x, z, width, depth, y0, rng, posts=True, ground_z=0.0):
    """Balcon en planches sur poteaux, avec garde-corps."""
    n = int(width / 0.9)
    for k in range(n):
        xx = x - width / 2 + (k + 0.5) * width / n
        box(m["Wood"], (xx, y0 - depth / 2, z - 0.15), (width / n - 0.05, depth, 0.28), jit=0.02, rng=rng)
    for sd in (-1, 1):
        box(m["Wood"], (x + sd * width / 2, y0 - depth, z - 0.3), (0.35, 0.35, 0.3))
        if posts:
            beam(m["Wood"], (x + sd * (width / 2 - 0.3), y0 - depth + 0.3, ground_z), (x + sd * (width / 2 - 0.3), y0 - depth + 0.3, z - 0.3), 0.5, 0.5, jit=0.02, rng=rng)
            beam(m["Wood"], (x + sd * (width / 2 - 0.3), y0 - depth + 0.3, z - 3.0), (x + sd * (width / 2 - 0.3), y0 - 0.5, z - 0.4), 0.3, 0.3)
        beam(m["Wood"], (x + sd * width / 2, y0 - 0.2, z), (x + sd * width / 2, y0 - 0.2, z + 1.5), 0.3, 0.3)
    for k in range(5):
        xx = x - width / 2 + k * width / 4
        beam(m["Wood"], (xx, y0 - depth, z), (xx, y0 - depth, z + 1.4), 0.25, 0.25)
    beam(m["Wood"], (x - width / 2, y0 - depth, z + 1.4), (x + width / 2, y0 - depth, z + 1.4), 0.34, 0.3)
    beam(m["Wood"], (x - width / 2, y0 - depth, z + 0.7), (x + width / 2, y0 - depth, z + 0.7), 0.22, 0.2)


def ladder(m, x, y, z0, z1, rng, w=1.2):
    for sd in (-1, 1):
        beam(m["Wood"], (x + sd * w / 2, y, z0), (x + sd * w / 2, y + 0.3, z1), 0.25, 0.25)
    for k in range(int((z1 - z0) / 0.8)):
        zz = z0 + 0.5 + k * 0.8
        beam(m["Wood"], (x - w / 2, y + 0.15, zz), (x + w / 2, y + 0.15, zz), 0.2, 0.2)


def awning(m, x, z, width, depth, y0, rng, part="Roof"):
    P = m[part]
    pts = [(x - width / 2, y0, z), (x + width / 2, y0, z), (x + width / 2, y0 - depth, z - 1.4), (x - width / 2, y0 - depth, z - 1.4)]
    poly(P, pts, Vector((0, -0.4, 1)))
    poly(P, [(px, py, pz - 0.1) for px, py, pz in pts], Vector((0, 0.4, -1)))
    for sd in (-1, 1):
        beam(m["Wood"], (x + sd * width / 2, y0 - depth, 0), (x + sd * width / 2, y0 - depth, z - 1.4), 0.3, 0.3)
    for k in range(6):
        xx = x - width / 2 + k * width / 5
        poly(P, [(xx, y0 - depth, z - 1.4), (xx + width / 10, y0 - depth, z - 1.4), (xx + width / 20, y0 - depth - 0.05, z - 2.0)], Vector((0, -1, 0)))


def build_falaise_troglodyte_a():
    W, H, D = 46.0, 30.0, 22.0
    ops = [
        dict(kind="door", u=-9.0, v=0.0, w=3.4, h=5.8), dict(kind="door", u=9.5, v=0.0, w=3.2, h=5.4),
        dict(kind="win", u=-1.0, v=7.8, w=2.2, h=2.8), dict(kind="win", u=15.5, v=8.6, w=2.0, h=2.6),
        dict(kind="door", u=-4.0, v=13.0, w=3.2, h=5.4), dict(kind="win", u=4.0, v=14.5, w=2.2, h=2.8),
        dict(kind="win", u=10.0, v=15.0, w=2.2, h=2.8), dict(kind="win", u=16.5, v=15.5, w=2.0, h=2.6),
        dict(kind="win", u=-10.5, v=14.8, w=2.0, h=2.6), dict(kind="win", u=-14.0, v=22.5, w=2.2, h=2.8),
        dict(kind="win", u=3.0, v=22.0, w=2.2, h=3.0), dict(kind="door", u=-20.5, v=14.0, w=2.8, h=5.0),
    ]

    def extra(m, infos, openings):
        rng = m.rng
        balcony(m, -4.0, 13.0, 8.0, 4.6, -1.0, rng, ground_z=0.0)
        awning(m, 9.5, 6.8, 6.0, 3.6, -1.4, rng, "Wall")
        ladder(m, 4.0, -1.8, 0.0, 14.0, rng)
        # bandeau d'ocre / motifs peints (Trim)
        for k in range(10):
            box(m["Trim"], (-18 + k * 2.2, -1.0, 10.2), (1.2, 0.16, 0.3), yaw=0.0)
        for k in range(8):
            box(m["Trim"], (6.0 + k * 1.3, -1.0, 19.2), (0.5, 0.16, 0.5), yaw=0.0)
        # tonneaux et jarres au pied de la porte
        for (x, y) in ((-12.5, -3.0), (-6.0, -3.4), (12.5, -3.0)):
            lathe(m["Wood"], [(0, 0.7), (0.6, 0.95), (1.2, 0.95), (1.8, 0.7)], 10, c=(x, y, 0))
            lathe(m["Trim"], [(0.4, 0.97), (0.55, 0.99), (0.7, 0.97)], 10, c=(x, y, 0), caps=(False, False))

    return build_cliff("falaise_troglodyte_a", W, H, D, ops, [dict(x0=-22.0, x1=-8.4, z=13.0)] if False else [], extra, {"Rock": ROCK, "RockB": ROCK_B, "Sand": SAND, "Wood": WOOD, "Wall": WALL, "Trim": (96, 78, 66)})


def build_falaise_troglodyte_b():
    W, H, D = 58.0, 40.0, 26.0
    ops = [
        dict(kind="door", u=-18.0, v=0.0, w=3.4, h=6.0), dict(kind="door", u=2.0, v=0.0, w=3.6, h=6.2), dict(kind="door", u=20.0, v=0.0, w=3.2, h=5.6),
        dict(kind="win", u=-10.0, v=2.4, w=2.0, h=2.6), dict(kind="win", u=11.0, v=2.2, w=2.0, h=2.6),
        dict(kind="win", u=-5.0, v=10.5, w=2.2, h=2.8), dict(kind="door", u=-14.0, v=11.0, w=3.2, h=5.4), dict(kind="win", u=6.0, v=11.0, w=2.2, h=2.8),
        dict(kind="win", u=14.0, v=10.5, w=2.2, h=2.8), dict(kind="door", u=24.0, v=11.0, w=3.0, h=5.0),
        dict(kind="door", u=-2.0, v=20.5, w=3.4, h=5.8), dict(kind="win", u=-12.0, v=21.0, w=2.2, h=3.0), dict(kind="win", u=9.0, v=21.0, w=2.2, h=3.0),
        dict(kind="win", u=18.0, v=21.5, w=2.0, h=2.6), dict(kind="win", u=-20.0, v=21.0, w=2.0, h=2.6),
        dict(kind="win", u=-6.0, v=30.5, w=2.2, h=2.8), dict(kind="win", u=4.0, v=31.0, w=2.2, h=3.0), dict(kind="win", u=14.0, v=30.0, w=2.0, h=2.6),
    ]

    def extra(m, infos, openings):
        rng = m.rng
        balcony(m, -14.0, 11.0, 6.4, 4.0, -1.0, rng)
        balcony(m, -2.0, 20.5, 8.0, 4.4, -1.0, rng)
        balcony(m, 24.0, 11.0, 5.6, 3.6, -1.0, rng)
        awning(m, 2.0, 7.4, 7.0, 3.8, -1.4, rng)
        awning(m, 20.0, 7.0, 6.0, 3.4, -1.4, rng)
        ladder(m, -8.0, -1.8, 0.0, 11.0, rng)
        ladder(m, 9.0, -1.8, 11.0, 20.6, rng)
        # annexe batie en briques de terre contre la falaise
        box(m["Wall"], (-26.0, -3.2, 3.4), (11.0, 7.5, 6.8), jit=0.15, rng=rng)
        box(m["Wall"], (-26.0, -3.2, 7.1), (11.8, 8.3, 0.7), jit=0.1, rng=rng)
        box(m["Rock"], (-26.0, -3.2, 7.6), (12.4, 8.9, 0.4), jit=0.06, rng=rng)
        for k in range(7):
            x = -30.5 + k * 1.5
            beam(m["Wood"], (x, -7.8, 6.3), (x, -6.4, 6.3), 0.34, 0.34)
        box(m["Wood"], (-26.0, -7.0, 2.3), (2.4, 0.3, 4.6))
        box(m["Wood"], (-30.5, -7.0, 3.8), (1.5, 0.3, 1.6))
        # escalier taille le long de la facade vers le palier du 2e niveau
        stair_up(m, 8.0, 17.0, 11.0, -1.8, rng, 3.0, 0.8)
        for k in range(12):
            box(m["Wall"], (-12.0 + k * 1.4, -1.0, 15.6), (0.9, 0.3, 0.9), yaw=0.0)
        for (x, y) in ((8.5, -4.2), (-5.0, -4.0), (26.0, -3.6)):
            lathe(m["Wood"], [(0, 0.7), (0.6, 0.95), (1.2, 0.95), (1.8, 0.7)], 10, c=(x, y, 0))

    pal = {"Rock": (206, 138, 92), "RockB": (164, 98, 66), "Sand": SAND, "Wood": WOOD, "Wall": (226, 190, 140), "Roof": (196, 74, 58)}
    return build_cliff("falaise_troglodyte_b", W, H, D, ops, [], extra, pal)


def build_pilier_troglodyte():
    m = Model("pilier_troglodyte", {"Rock": ROCK, "RockB": ROCK_B, "Sand": SAND, "Wood": WOOD, "Wall": WALL, "Trim": (96, 78, 66)})
    rng, s = m.rng, m.s
    H = 34.0
    R0 = 9.5

    def rad(v):
        t = v / H
        return R0 * (1.25 - 0.55 * t - 0.2 * t * t) * (1 + 0.04 * math.sin(v * 0.8)) + ledge_fn(v, 4.0, 0.7, s)

    ang0, ang1 = -1.9, 1.9
    ops_a = [(-0.18, 0.18, 0.0, 6.0), (-0.9, -0.6, 9.5, 12.3), (0.55, 0.85, 9.0, 11.8), (-0.12, 0.2, 15.0, 20.4),
             (-0.8, -0.5, 22.0, 24.6), (0.35, 0.65, 23.0, 25.8), (-0.05, 0.2, 27.0, 29.6)]
    arcs = [ang0, ang1]
    # u en radians ; epaisseur de lignes en angle
    us = lines_between(ang0, ang1, 0.17 if not FAST else 0.26, [x for o in ops_a for x in o[:2]])
    vs = lines_between(0.0, H, 1.8 if not FAST else 2.8, [x for o in ops_a for x in o[2:]])

    def surf(u, v):
        edge = min(u - ang0, ang1 - u)
        k = (1 - clamp(edge / 0.45)) ** 2 * 3.0
        r = rad(v) - k + 1.4 * fbm(math.cos(u) * 3, math.sin(u) * 3, v * 0.12, s, 3) + 0.4 * nz(u * 5, 0, v * 0.5, s + 1)
        outward = Vector((math.cos(u + PI / 2), math.sin(u + PI / 2), 0))
        outward = Vector((math.sin(u), -math.cos(u), 0))
        return Vector((outward.x * r, outward.y * r, v)), -outward

    sp = strata_pick(3.2, s, frac_b=0.4)
    rockp = lambda u, v: m["RockB"] if sp(Vector((u * 5, 0, v))) else m["Rock"]
    infos = facade(rockp, us, vs, surf, ops_a, 3.0, m["RockB"], m["Trim"], rng)
    tmp = Part("tmp", ROCK)
    rows = [(v, (rad(v) - 1.8) / R0) for v in (0, 4, 8, 12, 16, 20, 24, 28, H)]
    lathe(tmp, rows, 28, c=(0, 0, 0), sc=(R0, R0), mod=lambda a, z, i: 1 + 0.06 * fbm(math.cos(a) * 2, math.sin(a) * 2, z * 0.1, s + 4, 2))
    # chapeau de mesa en surplomb
    lathe(tmp, [(H - 0.8, (rad(H) - 1.0) / R0 * 1.0), (H, 1.18 * rad(H) / R0 * 1.0), (H + 1.8, 1.2 * rad(H) / R0), (H + 3.4, 1.05 * rad(H) / R0), (H + 4.2, 0.8 * rad(H) / R0)], 28, sc=(R0, R0),
          mod=lambda a, z, i: 1 + 0.12 * fbm(math.cos(a) * 3, math.sin(a) * 3, z * 0.2, s + 6, 2))
    redistribute(tmp, [m["Rock"], m["RockB"]], strata_pick(3.2, s, frac_b=0.4))
    for o, info in zip(ops_a, infos):
        u0, u1, v0, v1 = o
        kind = "door" if (v1 - v0) > 4.5 else "win"
        fake = dict(info)
        w = abs(u1 - u0) * rad(v0) * 0.95
        fake["u"] = (0, w)
        fake["v"] = (v0, v1)
        opening_fit(m, fake, kind, rng)
    # escalier en colimacon externe
    nst = 40
    for k in range(nst):
        a = -1.5 + k * 0.075
        v = 0.7 + k * 0.62
        if v > 21:
            break
        r = rad(v) + 1.2
        x, y = math.sin(a) * r, -math.cos(a) * r
        box(m["Rock"] if k % 4 else m["RockB"], (x, y, v / 2), (2.4, 3.0, v), yaw=a, jit=0.05, rng=rng)
        pr = r + 1.9
        box(m["RockB"], (math.sin(a) * pr, -math.cos(a) * pr, v + 0.5), (0.9, 0.5, 1.0), yaw=a)
    # balcon au niveau de la porte haute
    balcony(m, 0.0, 15.0, 6.0, 3.6, -rad(15.0) + 1.0, rng, posts=False)
    for (x, y) in ((6.0, -11.0), (-4.0, -12.0)):
        lathe(m["Wood"], [(0, 0.7), (0.6, 0.95), (1.2, 0.95), (1.8, 0.7)], 10, c=(x, y, 0))
    rubble(m, m["Rock"], 10, 0, 0, 14, 1.8)
    rubble(m, m["RockB"], 6, 0, 0, 15, 1.4)
    drift(m["Sand"], (0, -8), 12.0, 7.0, 2.2, s)
    drift(m["Sand"], (-9, 4), 7.0, 8.0, 2.8, s + 1)
    drift(m["Sand"], (9, 3), 7.0, 8.0, 1.8, s + 2)
    return m


def build_termitiere_cathedrale():
    m = Model("termitiere_cathedrale", {"Rock": (176, 112, 74), "RockB": (132, 80, 54), "Sand": SAND})
    rng, s = m.rng, m.s
    tmp = Part("tmp", ROCK)
    towers = [(0, 0, 30.0, 6.2)] + [(math.cos(a) * d, math.sin(a) * d, h, r) for a, d, h, r in
                                    ((0.4, 6.0, 20.0, 3.8), (1.9, 5.2, 24.0, 4.0), (3.4, 6.4, 16.0, 3.4), (4.6, 5.0, 21.0, 3.6), (5.6, 7.0, 13.0, 3.2))]
    for k, (x, y, h, r) in enumerate(towers):
        rows = []
        n = 12
        for i in range(n + 1):
            t = i / n
            prof = (1 - t) ** 1.25 * (1 + 0.55 * math.exp(-t * 7)) + 0.07
            rows.append((t * h, r * prof * (1.0 if i < n else 0.0)))
        rows[-1] = (h, 0.0)

        def mod(a, z, i, x=x, y=y, k=k, r=r):
            c, sn = math.cos(a), math.sin(a)
            rg = ridged(c * 1.6 + x * 0.1, sn * 1.6 + y * 0.1, z * 0.14, s + k, 2)
            pit = 1 - 0.18 * sstep(0.55, 0.8, nz(c * 3 + x, sn * 3 + y, z * 0.5, s + 9 + k))
            fins = 1 + 0.2 * max(0.0, math.cos(5 * a + k)) ** 3
            return (0.8 + 0.3 * rg) * pit * fins
        lathe(tmp, rows, D(22, 12), c=(x, y, 0), mod=mod, yaw=k)
    # ailerons de ventilation
    for k in range(7):
        a = k / 7 * TAU + 0.2
        h = rng.uniform(8, 15)
        for sd in (0,):
            beam(tmp, (math.cos(a) * 5.0, math.sin(a) * 5.0, 0.5), (math.cos(a) * 1.5, math.sin(a) * 1.5, h), 1.0, 0.45, jit=0.15, rng=rng) if False else None
    redistribute(tmp, [m["Rock"], m["RockB"]], lambda c: 1 if nz(c.x * 0.12, c.y * 0.12, c.z * 0.25, s) > 0.12 else 0)
    # tunnels : trous sombres (RockB) au pied
    for k in range(9):
        a = rng.uniform(0, TAU)
        r = 7.6 - 0.0
        blob(m["RockB"], (math.cos(a) * 6.4, math.sin(a) * 6.4, rng.uniform(0.6, 2.4)), (1.2, 1.2, 0.9), sub=1, rough=0.2, seed=k, floor=0.0)
    rubble(m, m["RockB"], 8, 0, 0, 9, 1.0)
    drift(m["Sand"], (0, 0), 12.0, 11.0, 1.3, s)
    drift(m["Sand"], (-8, 5), 5.0, 4.0, 1.0, s + 1)
    return m


def build_termitiere_amas():
    m = Model("termitiere_amas", {"Rock": (186, 126, 82), "RockB": (140, 88, 58), "Sand": SAND, "Moss": (150, 140, 84)})
    rng, s = m.rng, m.s
    tmp = Part("tmp", ROCK)
    for k, (x, y, h, r) in enumerate(((0, 0, 9.0, 3.6), (6.5, 2.0, 6.0, 2.8), (-5.5, 3.5, 7.5, 3.0), (3.0, -6.0, 5.0, 2.4), (-4.0, -5.5, 4.0, 2.2), (10.0, -4.0, 3.2, 1.9), (-9.5, -1.0, 3.6, 2.0))):
        rows = [(0, r * 1.45), (h * 0.12, r * 1.0), (h * 0.45, r * 0.8), (h * 0.8, r * 0.5), (h, 0.0)]

        def mod(a, z, i, k=k, x=x, y=y):
            rg = ridged(math.cos(a) * 1.4 + x * 0.1, math.sin(a) * 1.4 + y * 0.1, z * 0.2, s + k, 2)
            return 0.82 + 0.3 * rg + 0.08 * nz(math.cos(a) * 4 + x, math.sin(a) * 4, z, s)
        lathe(tmp, rows, D(18, 10), c=(x, y, 0), mod=mod, yaw=k * 1.3)
    redistribute(tmp, [m["Rock"], m["RockB"]], lambda c: 1 if nz(c.x * 0.15, c.y * 0.15, c.z * 0.3, s) > 0.1 else 0)
    for k in range(40):
        a = rng.uniform(0, TAU)
        d = rng.uniform(4, 12)
        p = Vector((math.cos(a) * d, math.sin(a) * d, 0.1))
        tuft(m["Moss"], p, Vector((0, 0, 1)), rng.uniform(1.2, 2.4), rng, 4, 0.12)
    drift(m["Sand"], (0, 0), 14.0, 10.0, 0.9, s)
    return m



# =============================================================================================
# CATALOGUE + EXPORT + APERCU  (le catalogue est complete plus bas via REG.append)
# =============================================================================================
REG = []


def reg(fn, cat, biomes, notes):
    assert set(biomes) <= BIOME_SLUGS, biomes
    REG.append({"name": fn.__name__[6:], "cat": cat, "fn": fn, "biomes": biomes, "notes": notes})


CACT = ["desert_dunes", "desert_rocheux", "canyons_mesas", "savane"]
reg(build_cactus_colonne, "cactus", CACT, "Saguaro a deux bras, cotes et epines (Trim), fleurs en couronne. Moss = chair verte.")
reg(build_cactus_candelabre, "cactus", CACT, "Candelabre a sept bras, aretes vives.")
reg(build_cactus_raquettes, "cactus", ["desert_rocheux", "canyons_mesas", "savane", "steppe"], "Figuier de barbarie : raquettes en cascade, fruits Accent.")
reg(build_cactus_boule, "cactus", CACT, "Cactus tonneau a cotes, couronne de fleurs Accent.")
reg(build_cactus_fleuri, "cactus", ["desert_rocheux", "canyons_mesas", "savane", "oasis"], "Touffe de colonnes fleuries (Accent).")
reg(build_cactus_amas_fleuri, "cactus", ["desert_rocheux", "canyons_mesas", "savane", "steppe"], "Amas de petits cactus boules en fleurs (Accent).")
BONES = ["desert_dunes", "desert_rocheux", "savane", "steppe", "salines", "canyons_mesas"]
reg(build_squelette_bete, "os", BONES, "Squelette de boeuf a demi ensable. Trim = os, RockB = orbites.")
reg(build_squelette_gazelle, "os", BONES, "Squelette de gazelle a cornes en lyre.")
reg(build_squelette_geant, "os", ["desert_dunes", "desert_rocheux", "salines", "champ_bataille_ancien"], "Geant couche : crane, cotes, bras et main, a demi ensable.")
reg(build_cotes_geantes, "os", ["desert_dunes", "desert_rocheux", "salines"], "Cotes de leviathan dressees hors du sable (arche de 15 studs).")
reg(build_crane_geant, "os", ["desert_dunes", "desert_rocheux", "salines", "canyons_mesas"], "Crane de bete geante a defenses, ensable.")
RUIN = ["desert_dunes", "desert_rocheux", "canyons_mesas", "savane"]
reg(build_ruine_mur_sable, "ruine", RUIN, "Mur ecrete avec retour et porte, frise en relief, blocs tombes.")
reg(build_ruine_colonnes_sable, "ruine", RUIN, "Colonnade brisee, architrave, stylobate, tambours tombes.")
reg(build_ruine_arche_sable, "ruine", RUIN, "Arche en voussoirs partiellement effondree.")
reg(build_ruine_escalier_sable, "ruine", RUIN, "Grand escalier a murs de cote, palier a colonnes, a demi enfoui.")
reg(build_ruine_pylone_sable, "ruine", RUIN, "Porte monumentale a deux tours en fruit, linteau et frise.")
DUN = ["desert_dunes", "plages_dunes_cotieres"]
reg(build_dune_crete_longue, "dune", DUN, "Module de dune a crete sinueuse, rides, bords a 0 pour raccord.")
reg(build_dune_barkhane, "dune", DUN, "Module de dune en croissant (barkhane).")
reg(build_dune_etoile, "dune", DUN, "Module de dune etoile a trois bras.")
reg(build_dune_ondulee, "dune", DUN + ["desert_rocheux"], "Module de sable ondule bas.")


reg(build_arche_gres, "gres", ["canyons_mesas", "desert_rocheux", "savane"], "Arche naturelle de gres a strates, piliers annexes, eboulis.")
TROG = ["canyons_mesas", "desert_rocheux", "oasis"]
reg(build_falaise_troglodyte_a, "troglodyte", TROG, "Falaise habitee : portes, fenetres, enduit, balcon, echelle, auvent.")
reg(build_falaise_troglodyte_b, "troglodyte", TROG, "Grande falaise a trois niveaux, balcons, escalier taille, annexe en briques.")
reg(build_pilier_troglodyte, "troglodyte", TROG, "Pilier de gres creuse : portes, fenetres, escalier en colimacon, balcon.")
reg(build_termitiere_cathedrale, "termitiere", ["savane", "desert_rocheux"], "Termitiere cathedrale a six fleches, tunnels au pied.")
reg(build_termitiere_amas, "termitiere", ["savane", "steppe"], "Amas de petites termitieres et herbe seche (Moss).")
STEP = ["steppe", "savane", "champ_bataille_ancien"]
reg(build_kourgane_tertre, "tertre", STEP, "Kourgane herbeux : bordure de blocs, cercle de menhirs, porche, mat a fanions.")
reg(build_tertre_cairn, "tertre", STEP + ["desert_rocheux"], "Cairn de pierres avec perche, cordons de fanions et menhir penche.")
reg(build_pierres_dressees, "tertre", STEP, "Alignement de menhirs peints a l'ocre, un tombe.")
reg(build_yourte_nomade_a, "nomade", ["steppe", "savane", "desert_rocheux"], "Yourte de feutre : toit conique, cordes, porte peinte, tapis, piquets.")
reg(build_yourte_nomade_b, "nomade", ["steppe", "savane"], "Grande yourte a auvent, frise peinte.")
reg(build_tente_toile_a, "nomade", ["steppe", "desert_dunes", "desert_rocheux", "savane"], "Tente a faitiere, rabats noues, piquets, tapis.")
reg(build_tente_toile_b, "nomade", ["desert_dunes", "oasis", "steppe"], "Tente cloche a auvent releve, coussins, table basse.")
reg(build_enclos_steppe, "steppe", STEP, "Enclos de pieux et lisses avec portail et cairns d'angle.")
reg(build_abreuvoir_steppe, "steppe", STEP + ["oasis"], "Abreuvoir en planches cerclees de fer, seau, boue pietinee.")
reg(build_puits_oasis, "oasis", ["oasis", "desert_dunes"], "Puits de pierre a treuil, toit de planches, emmarchement circulaire.")
reg(build_jardin_oasis_muret, "oasis", ["oasis"], "Mur de briques de terre avec porte en arc, vigne, arbustes.")
reg(build_jardin_oasis_canal, "oasis", ["oasis"], "Canal d'irrigation a vanne et pont, planches cultivees.")
reg(build_jardin_oasis_parterre, "oasis", ["oasis"], "Jardin clos en quatre carres, bassin central, treille.")
EP = ["desert_dunes", "desert_rocheux", "steppe", "salines", "savane"]
reg(build_carcasse_chariot_a, "epave", EP, "Chariot incline, roue arrachee, cerceaux et toile en lambeaux.")
reg(build_carcasse_chariot_b, "epave", EP, "Chariot renverse et cargaison eparpillee.")
reg(build_obelisque_balise, "repere", ["desert_dunes", "desert_rocheux", "savane", "canyons_mesas"], "Obelisque-balise de 34 studs, glyphes, pyramidion dore.")
reg(build_obelisque_brise, "repere", ["desert_dunes", "desert_rocheux", "salines", "savane"], "Obelisque brise, troncon tombe.")
reg(build_croute_sel_a, "sel", ["salines"], "Croute de sel en grandes plaques craquelees.")
reg(build_croute_sel_b, "sel", ["salines"], "Croute de sel en petites plaques relevees, cristaux.")
#@@REGS


def snapshot(m):
    return {k: (p.rgb, [[tuple(v.co) for v in f.verts] for f in p.bm.faces]) for k, p in m.p.items() if len(p.bm.faces)}


def bbox_of(snap):
    pts = [c for _, faces in snap.values() for f in faces for c in f]
    xs, ys, zs = zip(*pts)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def part_tris(m):
    return {k: sum(len(f.verts) - 2 for f in p.bm.faces) for k, p in m.p.items() if len(p.bm.faces)}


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
        me.name = ob.name
        me.validate()
        me.calc_loop_triangles()
        tris[ob.name] = len(me.loop_triangles)
    return tris


def export_model(name, m):
    reset()
    root = instantiate(m.p, name)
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
    order = [r["name"] for r in REG]
    data = {
        "version": 1, "domaine": "aride",
        "unite": "1 unite = 1 stud, pied en (0,0,0), Z haut dans Blender (GLB : Y haut)",
        "pieces": {"Sand": "sable, terre, paille, herbe seche", "Rock": "gres ou pierre (ton principal)", "RockB": "second ton de pierre, orbites, creux",
                   "Wood": "bois", "Wall": "briques de terre, enduit, feutre de mur", "Roof": "toile ou feutre de toit",
                   "Trim": "os, fer, cordes, epines, frises", "Accent": "fleurs, ocre, tapis, tuiles", "Moss": "chair verte des cactus et plantes"},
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
    cellx, celly, target = 11.5, 15.0, 8.6
    rows = math.ceil(len(items) / cols)
    for i, (name, snap, box_) in enumerate(items):
        r, c = divmod(i, cols)
        x0 = (c - (cols - 1) / 2) * cellx
        y0 = ((rows - 1) / 2 - r) * celly
        dx, dy, dz = box_[1] - box_[0], box_[3] - box_[2], box_[5] - box_[4]
        sc = target / max(dx, dy, dz * 0.9, 1e-6)
        cx, cy = (box_[0] + box_[1]) / 2, (box_[2] + box_[3]) / 2
        parts = {}
        for k, (rgb, faces) in snap.items():
            pt = Part(k, rgb)
            for f in faces:
                pt.poly([Vector(((x - cx) * sc, (y - cy) * sc, z * sc)) for x, y, z in f])
            parts[k] = pt
        instantiate(parts, name, (x0, y0, 0))
        label(name, (x0, y0 - 5.6, 0.4), 0.5)
    res = (1600, 900)
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 6 if fast else 16
    try:
        scene.cycles.use_denoising = True
    except Exception:  # noqa: BLE001
        pass
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.5, 0.66, 0.92, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(48), 0, math.radians(32))
    scene.collection.objects.link(sun)
    me = bpy.data.meshes.new("sol")
    s_ = 500
    me.from_pydata([(-s_, -s_, -0.15), (s_, -s_, -0.15), (s_, s_, -0.15), (-s_, s_, -0.15)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("sol")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (150, 138, 112)], 1)
    me.materials.append(gm)
    scene.collection.objects.link(bpy.data.objects.new("sol", me))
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
    return dict(only=only or None, no_render="--no-render" in a, fast="--fast" in a, prev=val("--prev-out", PREVIEW), cols=int(val("--cols", 9)))


def main():
    global FAST
    t0 = time.time()
    opt = cli()
    FAST = opt["fast"]
    os.makedirs(OUT, exist_ok=True)
    names = [r["name"] for r in REG]
    assert len(set(names)) == len(names), "noms en double"
    if opt["only"]:
        assert not (opt["only"] - set(names)), f"modeles inconnus : {sorted(opt['only'] - set(names))}"
    entries, sheet = [], []
    for r in REG:
        if opt["only"] and r["name"] not in opt["only"]:
            continue
        t1 = time.time()
        m = finish(r["fn"]())
        assert m.name == r["name"], (m.name, r["name"])
        tris = part_tris(m)
        total = sum(tris.values())
        assert len(tris) <= 6, f"{m.name}: {len(tris)} pieces"
        assert all(t <= PART_TRI_LIMIT for t in tris.values()) and total <= MODEL_TRI_LIMIT, f"{m.name}: budget {tris}"
        colors = {k: list(p.rgb) for k, p in m.p.items() if len(p.bm.faces)}
        snap = snapshot(m)
        box_ = bbox_of(snap)
        lod = export_model(m.name, m)
        entries.append({
            "nom": m.name, "categorie": r["cat"], "fichier": m.name + ".glb", "lod_fichier": m.name + "_LOD1.glb",
            "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(lod.values()), **lod},
            "taille": [round(box_[1] - box_[0], 1), round(box_[3] - box_[2], 1), round(box_[5] - box_[4], 1)],
            "couleurs_defaut": colors, "biomes": r["biomes"], "notes": r["notes"] + (" [mode rapide]" if FAST else ""),
        })
        sheet.append((m.name, snap, box_))
        print(f"{m.name:26s} {total:6d} tris  LOD {sum(lod.values()):5d}  taille {entries[-1]['taille']}  {tris}  {time.time() - t1:4.1f}s", flush=True)
    update_manifest(entries, partial=bool(opt["only"]))
    print(f"== {len(entries)} modeles, max {max(e['triangles']['total'] for e in entries)} triangles, {time.time() - t0:.0f}s")
    if not opt["no_render"]:
        render_sheet(sheet, opt["prev"], opt["cols"], FAST)
        print("apercu", opt["prev"], f"{time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
