"""Décor des biomes froids et cristallins d'Orrevane (Blender 5.3, bpy) : glace, cristaux, sel, cairns, cabanes, ponts, os.

Usage (toujours via le limiteur) :
    bash tools/blender_run.sh art/blender/carte/glace_cristaux.py -- --fast
    bash tools/blender_run.sh art/blender/carte/glace_cristaux.py -- --only serac_grand,cabane_trappeur_a --no-render
Options : --only a,b  --no-render  --fast (aperçu basse définition)  --out-preview <png> (aperçu ailleurs)

Sortie : art/export/carte/glace_cristaux/<nom>.glb + <nom>_LOD1.glb + manifeste.json, art/preview/carte/glace_cristaux.png.
1 unité = 1 stud, base à z = 0, Z vers le haut (GLB : Y haut). Une pièce = un matériau uniforme, sans texture.
Pièces : Ice (translucide en jeu), Rock, RockB, Snow, Glow (Neon), Wood, Accent.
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
BLENDER = os.path.dirname(HERE)
ART = os.path.dirname(BLENDER)
sys.path.insert(0, BLENDER)
from common import reset  # noqa: E402
import trees  # noqa: E402
from trees import Part, export_glb, frame, instantiate  # noqa: E402

OUT = os.path.join(ART, "export", "carte", "glace_cristaux")
PREVIEW = os.path.join(ART, "preview", "carte", "glace_cristaux.png")
MANIFEST = os.path.join(OUT, "manifeste.json")
PART_MAX = 10000
MODEL_MAX = 20000
TAU = math.tau
Z = Vector((0, 0, 1))

COL = {
    "Ice": (150, 206, 242), "Snow": (240, 247, 252), "Rock": (128, 126, 134), "RockB": (96, 96, 108),
    "Glow": (128, 226, 255), "Wood": (124, 88, 58), "Accent": (34, 88, 190),
}
MODELS = []


def reg(name, fn, biomes, notes, colors=None):
    MODELS.append({"name": name, "fn": fn, "biomes": biomes, "notes": notes, "colors": colors or {}})


class Parts(dict):
    """Dictionnaire de pièces créées à la demande : P["Ice"], P["Glow"]..."""

    def __init__(self, colors):
        super().__init__()
        self.colors = colors

    def __missing__(self, key):
        p = Part(key, tuple(self.colors[key]))
        self[key] = p
        return p


def build(spec):
    rng = random.Random(f"{spec['name']}-1")
    P = Parts({**COL, **spec["colors"]})
    spec["fn"](P, rng)
    return P


# ----------------------------------------------------------------------------------------------
# Outils géométriques
# ----------------------------------------------------------------------------------------------


def fbm(p, off, octaves=3):
    a, s, f, tot = 1.0, 0.0, 1.0, 0.0
    for _ in range(octaves):
        s += a * noise.noise(p * f + off)
        tot += a
        a *= 0.5
        f *= 2.0
    return s / tot


def smooth(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def newell(pts):
    n = Vector((0, 0, 0))
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        n += Vector(((a.y - b.y) * (a.z + b.z), (a.z - b.z) * (a.x + b.x), (a.x - b.x) * (a.y + b.y)))
    return n


def poly_out(part, pts, outward):
    """Polygone dont la normale regarde du côté de `outward` (face simple, sommets propres)."""
    pts = [Vector(p) for p in pts]
    n = newell(pts)
    if n.length < 1e-8:
        return
    if n.dot(outward) < 0:
        pts.reverse()
    part.poly(pts)


class Solid:
    """Volume à sommets partagés (normales recalculées), recopié ensuite dans une pièce."""

    def __init__(self):
        self.bm = bmesh.new()

    def v(self, p):
        return self.bm.verts.new(Vector(p))

    def f(self, vs):
        try:
            return self.bm.faces.new(vs)
        except ValueError:
            return None

    def loft(self, rings, cap0=False, cap1=False, closed=True):
        vr = [[self.v(p) for p in ring] for ring in rings]
        for a, b in zip(vr, vr[1:]):
            na, nb = len(a), len(b)
            m = na if closed else na - 1
            if na == nb and na > 1:
                for k in range(m):
                    j = (k + 1) % na
                    self.f((a[k], a[j], b[j], b[k]))
            elif nb == 1:
                for k in range(m):
                    self.f((a[k], a[(k + 1) % na], b[0]))
            elif na == 1:
                for k in range(m):
                    self.f((b[(k + 1) % nb], b[k], a[0]))
        if cap0 and len(vr[0]) >= 3:
            self.f(vr[0][::-1])
        if cap1 and len(vr[-1]) >= 3:
            self.f(vr[-1])
        return vr

    def fix(self):
        bm = self.bm
        loose = [v for v in bm.verts if not v.link_faces]
        if loose:
            bmesh.ops.delete(bm, geom=loose, context="VERTS")
        if bm.faces:
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
        bm.normal_update()
        return self

    def xf(self, M):
        for v in self.bm.verts:
            v.co = M @ v.co
        self.bm.normal_update()
        return self

    def minz(self):
        return min((v.co.z for v in self.bm.verts), default=0.0)

    def ground(self, z=0.0):
        d = z - self.minz()
        for v in self.bm.verts:
            v.co.z += d
        return self

    def commit(self, part, M=None):
        vm = {v: part.bm.verts.new(M @ v.co if M is not None else v.co) for v in self.bm.verts}
        for f in self.bm.faces:
            try:
                part.bm.faces.new([vm[v] for v in f.verts])
            except ValueError:
                pass
        self.bm.free()


def hull(points, dissolve=2.5):
    s = Solid()
    vs = [s.v(p) for p in points]
    try:
        res = bmesh.ops.convex_hull(s.bm, input=vs)
    except Exception:  # noqa: BLE001
        s.bm.free()
        return None
    junk = [g for g in res.get("geom_interior", []) + res.get("geom_unused", []) if isinstance(g, bmesh.types.BMVert)]
    junk = list(set(junk))
    if junk:
        bmesh.ops.delete(s.bm, geom=junk, context="VERTS")
    if dissolve and s.bm.faces:
        try:
            bmesh.ops.dissolve_limit(s.bm, angle_limit=math.radians(dissolve), verts=s.bm.verts[:], edges=s.bm.edges[:])
        except Exception:  # noqa: BLE001
            pass
    return s.fix()


def blob_pts(rng, n, rx, ry, rz, rough=0.22, lift=0.55, flat=True):
    pts = []
    for _ in range(n):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        k = 1 + rng.uniform(-rough, rough)
        p = Vector((d.x * rx * k, d.y * ry * k, d.z * rz * k + rz * lift))
        if flat and p.z < 0:
            p.z = 0.0
        pts.append(p)
    return pts


def place(solid, loc=(0, 0, 0), rotz=0.0, tilt=(0.0, 0.0)):
    M = Matrix.Translation(loc) @ Matrix.Rotation(rotz, 4, "Z") @ Matrix.Rotation(tilt[0], 4, "X") @ Matrix.Rotation(tilt[1], 4, "Y")
    return solid.xf(M)


def block(rng, rx, ry, rz, n=14, rough=0.24, lift=0.55, flat=True):
    return hull(blob_pts(rng, n, rx, ry, rz, rough, lift, flat))


def slab_hull(rng, rx, ry, rz, n=10, rough=0.16):
    """Dalle aplatie à facettes (pierres de cairn, plaques)."""
    return hull(blob_pts(rng, n, rx, ry, rz, rough, 0.5, False))


def tube_solid(rng, pts, radii, sides=6, caps=(True, True), wob=0.0, tip=False):
    """Tube à rayon variable le long d'une polyligne (repère transporté), volume fermé."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    side = tans[0].orthogonal().normalized()
    s = Solid()
    rings = []
    jk = [rng.uniform(-0.15, 0.15) for _ in range(sides)]
    for i in range(n):
        t = tans[i]
        side = (side - t * side.dot(t)).normalized()
        other = t.cross(side)
        r = radii[i] if isinstance(radii, (list, tuple)) else radii
        rings.append([pts[i] + (side * math.cos((k + jk[k]) / sides * TAU) + other * math.sin((k + jk[k]) / sides * TAU)) * max(r, 0.01)
                      * (1 + rng.uniform(-wob, wob)) for k in range(sides)])
    if tip:
        rings.append([pts[-1] + tans[-1] * max(radii[-1] if isinstance(radii, (list, tuple)) else radii, 0.05) * 1.1])
    s.loft(rings, cap0=caps[0], cap1=(caps[1] and not tip))
    return s.fix()


def obox(part, c, ex, ey, ez, sx, sy, sz):
    """Boîte orientée (axes unitaires ex, ey, ez), 12 triangles, normales sortantes."""
    c = Vector(c)
    pts = {}
    for i in (-1, 1):
        for j in (-1, 1):
            for k in (-1, 1):
                pts[(i, j, k)] = c + ex * (i * sx / 2) + ey * (j * sy / 2) + ez * (k * sz / 2)
    for axis in range(3):
        for sgn in (-1, 1):
            quad = []
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                key = [0, 0, 0]
                key[axis] = sgn
                key[(axis + 1) % 3] = a
                key[(axis + 2) % 3] = b
                quad.append(pts[tuple(key)])
            out = quad[0] - c
            poly_out(part, quad, sum(quad, Vector()) / 4 - c if out.length > 0 else out)


def abox(part, c, size, rotz=0.0):
    ex, ey = Vector((math.cos(rotz), math.sin(rotz), 0)), Vector((-math.sin(rotz), math.cos(rotz), 0))
    obox(part, c, ex, ey, Z, *size)


# ----------------------------------------------------------------------------------------------
# Décors de surface : neige, fissures, glaçons, éclats
# ----------------------------------------------------------------------------------------------


def snow_layer(solid, part, rng, thick, min_nz=0.5):
    """Neige posée sur les faces tournées vers le haut : coussin à facettes, bord effilé."""
    bm = solid.bm
    region = [f for f in bm.faces if f.normal.z >= min_nz and f.calc_area() > 1e-3]
    if not region:
        return
    rset = set(region)
    vn = {}
    for f in region:
        for v in f.verts:
            vn[v] = vn.get(v, Vector()) + f.normal
    vs, vnorm = {}, {}
    for v, n in vn.items():
        boundary = any(f not in rset for f in v.link_faces)
        vs[v] = 0.0 if boundary else thick * rng.uniform(0.7, 1.25)
        vnorm[v] = (n.normalized() + Z * 0.6).normalized()
    emid = {}
    for f in region:
        fv = list(f.verts)
        n = len(fv)
        interior = sum(1 for v in fv if vs[v] > 0)
        c = f.calc_center_median() + f.normal * thick * rng.uniform(1.0, 1.7) * (1.0 if interior else 0.6)
        for i in range(n):
            a, b = fv[i], fv[(i + 1) % n]
            e = bm.edges.get((a, b))
            if e not in emid:
                inner = e is not None and all(ff in rset for ff in e.link_faces) and len(e.link_faces) == 2
                sh = (vs[a] + vs[b]) * 0.5 * 1.25 if inner else 0.0
                nn = (vnorm[a] + vnorm[b]).normalized()
                emid[e] = (a.co + b.co) * 0.5 + nn * sh
            pa = a.co + vnorm[a] * vs[a]
            pb = b.co + vnorm[b] * vs[b]
            pm = emid[e]
            part.poly([c, pa, pm])
            part.poly([c, pm, pb])


def snow_patches(solid, part, rng, thick, prob, nz_lo=0.12, nz_hi=0.5):
    """Neige collée par plaques sur les faces obliques."""
    for f in solid.bm.faces:
        if nz_lo <= f.normal.z < nz_hi and f.calc_area() > 0.8 and rng.random() < prob:
            fv = [v.co for v in f.verts]
            c = f.calc_center_median() + f.normal * thick * rng.uniform(0.9, 1.5)
            for i in range(len(fv)):
                part.poly([c, fv[i], fv[(i + 1) % len(fv)]])


def spike_into(part, rng, base, tip, r, sides=4):
    base, tip = Vector(base), Vector(tip)
    ax = tip - base
    L = ax.length
    if L < 1e-4:
        return
    axn = ax / L
    u, v = frame(axn)
    s = Solid()
    rings = []
    for t, rs in ((0.0, 1.0), (0.4, 0.62), (0.75, 0.3)):
        a0 = rng.uniform(0, 0.4)
        rings.append([base + axn * L * t + (u * math.cos(a0 + k / sides * TAU) + v * math.sin(a0 + k / sides * TAU)) * r * rs * rng.uniform(0.85, 1.1)
                      for k in range(sides)])
    rings.append([tip])
    s.loft(rings, cap0=True)
    s.fix().commit(part)


def icicles(solid, part, rng, n, length, radius, max_nz=-0.25):
    faces = [f for f in solid.bm.faces if f.normal.z <= max_nz and f.calc_area() > 0.5 and f.calc_center_median().z > 0.8]
    if not faces:
        return 0
    w = [f.calc_area() * (-f.normal.z) for f in faces]
    for _ in range(n):
        f = rng.choices(faces, w)[0]
        vs = [v.co for v in f.verts]
        p = f.calc_center_median().lerp(rng.choice(vs), rng.random() * 0.9)
        L = length * rng.uniform(0.35, 1.0)
        r = radius * rng.uniform(0.6, 1.1) * (0.5 + 0.5 * L / length)
        lean = Vector((rng.gauss(0, 0.12), rng.gauss(0, 0.12), 0)) * L
        spike_into(part, rng, p + Vector((0, 0, r * 0.4)), p + lean - Z * L, r, rng.choice((3, 4, 4, 5)))
    return n


def cracks(solid, part, rng, n, length, width=0.1, lift=0.035, side_only=True):
    """Fissures : rubans en zigzag posés sur les facettes (pièce Accent)."""
    faces = [f for f in solid.bm.faces if f.calc_area() > 1.2 and (abs(f.normal.z) <= 0.9 or not side_only) and f.calc_center_median().z > 0.3]
    if not faces:
        return
    w = [f.calc_area() for f in faces]
    for _ in range(n):
        f = rng.choices(faces, w)[0]
        nrm = f.normal
        area = f.calc_area()
        c = f.calc_center_median()
        tvec = frame(nrm)[0]
        ang = rng.uniform(0, TAU)
        d = Matrix.Rotation(ang, 3, nrm) @ tvec
        L = min(length * rng.uniform(0.5, 1.0), math.sqrt(area) * 0.45)
        segs = rng.randint(4, 6)
        p = c + Matrix.Rotation(rng.uniform(0, TAU), 3, nrm) @ tvec * math.sqrt(area) * 0.12
        left, right = [], []
        for i in range(segs + 1):
            taper = 1 - abs(2 * i / segs - 1) ** 1.5
            wd = width * (0.25 + 0.75 * taper)
            sd = nrm.cross(d).normalized()
            left.append(p + sd * wd + nrm * lift)
            right.append(p - sd * wd + nrm * lift)
            d = (Matrix.Rotation(rng.uniform(-0.7, 0.7), 3, nrm) @ d).normalized()
            p = p + d * (L / segs)
        for i in range(segs):
            poly_out(part, [left[i], left[i + 1], right[i + 1], right[i]], nrm)


def embed_rocks(solid, P, rng, n, size, zmin=0.2, zmax=0.7):
    """Blocs de roche pris dans la glace (moraine gelée) : à demi enfoncés dans une facette."""
    top = max((v.co.z for v in solid.bm.verts), default=1.0)
    faces = [f for f in solid.bm.faces if abs(f.normal.z) < 0.5 and zmin * top < f.calc_center_median().z < zmax * top and f.calc_area() > 2]
    for _ in range(n):
        if not faces:
            return
        f = rng.choice(faces)
        r = size * rng.uniform(0.6, 1.2)
        s = hull(blob_pts(rng, 11, r, r * rng.uniform(0.7, 1.1), r * 0.8, 0.28, 0.0, False))
        if s is None:
            continue
        place(s, f.calc_center_median() - f.normal * r * 0.25 + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * r * 0.2, rng.uniform(0, TAU))
        s.commit(P[rng.choice(("Rock", "Rock", "RockB"))])


def scatter(P, rng, center, rmin, rmax, n, size, ice=0.5, rockb=0.3, ground=True, snow=True):
    """Éclats de glace et gravats tombés au pied d'un décor."""
    cx, cy = center
    for _ in range(n):
        a = rng.uniform(0, TAU)
        d = rng.uniform(rmin, rmax)
        r = size * rng.uniform(0.35, 1.0)
        s = hull(blob_pts(rng, 8, r, r * rng.uniform(0.6, 1.0), r * rng.uniform(0.5, 0.9), 0.3, 0.45, True))
        if s is None:
            continue
        place(s, (cx + math.cos(a) * d, cy + math.sin(a) * d, 0), rng.uniform(0, TAU))
        k = rng.random()
        if k < ice:
            if snow and r > size * 0.5 and rng.random() < 0.6:
                snow_layer(s, P["Snow"], rng, r * 0.12, 0.5)
            s.commit(P["Ice"])
        else:
            if snow and r > size * 0.5 and rng.random() < 0.5:
                snow_layer(s, P["Snow"], rng, r * 0.12, 0.5)
            s.commit(P["RockB" if rng.random() < rockb else "Rock"])


def roughen(solid, amp, cuts, off):
    """Glace par bruit : triangulation, subdivision puis déplacement des sommets le long de leur normale (base fixe)."""
    bm = solid.bm
    if cuts <= 0:
        return
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    bm.normal_update()
    for v in bm.verts:
        if v.co.z < 0.08:
            continue
        v.co += v.normal * (fbm(v.co * 0.32 + off, off, 3) * amp)
    bm.normal_update()


def solid_tris(s):
    return sum(len(f.verts) - 2 for f in s.bm.faces)


def finish_ice(P, rng, solids, thick, n_cracks=0, n_ici=0, ici_len=2.0, ici_r=0.3, crack_len=4.0, crack_w=0.1,
               snow_p=0.3, n_rocks=0, rock_size=1.0, min_nz=0.45, ice_part="Ice", budget=6500, rough_k=0.02):
    """Décore puis commit des volumes de glace : fissures, roches prises, bruit de facettes, neige, glaçons."""
    areas = [sum(f.calc_area() for f in s.bm.faces) for s in solids]
    tot = sum(areas) or 1.0
    base = sum(solid_tris(s) for s in solids)
    cuts = 2
    while cuts > 0 and base * (cuts + 1) ** 2 > budget:
        cuts -= 1
    off = Vector((rng.uniform(0, 50), rng.uniform(0, 50), rng.uniform(0, 50)))
    for s, ar in zip(solids, areas):
        share = ar / tot
        zs = [v.co for v in s.bm.verts]
        dim = max(max(q.x for q in zs) - min(q.x for q in zs), max(q.y for q in zs) - min(q.y for q in zs), max(q.z for q in zs) - min(q.z for q in zs))
        amp = max(0.04, min(0.8, rough_k * dim))
        c = int(round(n_cracks * share))
        if c:
            cracks(s, P["Accent"], rng, c, crack_len, crack_w, lift=amp * 1.5 + 0.04)
        k = int(round(n_rocks * share))
        if k:
            embed_rocks(s, P, rng, k, rock_size)
        th = max(thick, amp * 1.4)
        snow_layer(s, P["Snow"], rng, th, min_nz)
        if snow_p:
            snow_patches(s, P["Snow"], rng, th * 0.8, snow_p)
        roughen(s, amp, cuts if ar > 20 else min(cuts, 1), off)
        i = int(round(n_ici * share))
        if i:
            icicles(s, P["Ice"], rng, i, ici_len, ici_r)
    for s in solids:
        s.commit(P[ice_part])


# ----------------------------------------------------------------------------------------------
# Tours, cristaux, arcs
# ----------------------------------------------------------------------------------------------


def tower(rng, H, r, sides=6, rings=6, origin=(0, 0), lean=(0, 0), taper=0.45, bulge=0.0, rough=0.16, twist=0.4,
          top="peak", prof=None, cap_extra=0.14):
    """Tour à facettes : anneaux irréguliers et vrillés (sérac, flèche, stalagmite)."""
    s = Solid()
    a0 = rng.uniform(0, TAU)
    jk = [rng.uniform(-0.25, 0.25) for _ in range(sides)]
    rk = [rng.uniform(1 - rough, 1 + rough * 0.6) for _ in range(sides)]
    rr_list = []
    for i in range(rings):
        t = i / (rings - 1)
        z = H * t
        if 0 < i < rings - 1:
            z += rng.uniform(-0.3, 0.3) * H / (rings - 1)
        m = prof(t) if prof else (1 - taper * t ** 1.2) * (1 + bulge * math.sin(math.pi * t))
        m *= rng.uniform(0.92, 1.07) * (1 + (0.035 if i % 2 else -0.035))
        ox = origin[0] + lean[0] * z + rng.gauss(0, r * 0.03)
        oy = origin[1] + lean[1] * z + rng.gauss(0, r * 0.03)
        ring = []
        for k in range(sides):
            ang = a0 + twist * t + (k + jk[k]) / sides * TAU
            rad = r * m * rk[k] * rng.uniform(0.93, 1.07)
            zz = z
            if top == "chisel" and i == rings - 1:
                zz += H * 0.1 * (1 if math.cos(ang - a0) > 0 else -0.25)
            ring.append(Vector((ox + math.cos(ang) * rad, oy + math.sin(ang) * rad, zz)))
        rr_list.append(ring)
    if top == "peak":
        top_c = sum(rr_list[-1], Vector()) / sides
        rr_list.append([top_c + Z * H * cap_extra * rng.uniform(0.6, 1.4) + Vector((rng.gauss(0, r * 0.1), rng.gauss(0, r * 0.1), 0))])
    s.loft(rr_list, cap0=True, cap1=(top != "peak"))
    return s.fix()


def crystal(rng, base, axis, r, L, sides=6, tip=1.0, taper=0.1, chisel=0.3, bands=0, flat_top=False):
    """Prisme (hexagonal par défaut) à pointe biseautée : épaule, anneau de pointe irrégulier, sommet décalé."""
    base = Vector(base)
    axis = Vector(axis).normalized()
    u, v = frame(axis)
    jk = [rng.uniform(-0.2, 0.2) for _ in range(sides)]
    rk = [rng.uniform(0.9, 1.08) for _ in range(sides)]
    ph = rng.uniform(0, TAU)
    th = r * 1.5 * tip

    def ring(t, rs, zj=None):
        out = []
        for k in range(sides):
            a = (k + jk[k]) / sides * TAU
            out.append(base + axis * (t + (zj[k] if zj else 0.0)) + (u * math.cos(a) + v * math.sin(a)) * r * rs * rk[k])
        return out

    s = Solid()
    rings = [ring(0.0, 1 - taper), ring(L * 0.55, 1.0), ring(L, 0.98)]
    if flat_top:
        rings.append(ring(L + th * 0.18, 0.84, [rng.uniform(-0.1, 0.1) * th for _ in range(sides)]))
        rings.append(ring(L + th * 0.3, 0.58, [rng.uniform(-0.08, 0.08) * th for _ in range(sides)]))
        s.loft(rings, cap0=True, cap1=True)
    else:
        rings.append(ring(L + th * 0.5, 0.66, [rng.uniform(-0.2, 0.2) * th for _ in range(sides)]))
        rings.append([base + axis * (L + th) + (u * math.cos(ph) + v * math.sin(ph)) * r * chisel])
        s.loft(rings, cap0=True)
    for _ in range(bands):
        t0 = L * rng.uniform(0.18, 0.62)
        t1 = t0 + max(L * 0.035, r * 0.18)
        s.loft([ring(t0, 1.07), ring(t0 + (t1 - t0) * 0.15, 1.1), ring(t1, 1.04)], cap0=True, cap1=True)
    return s.fix()


def add_crystal(P, rng, base, axis, r, L, kind="ice", core=True, **kw):
    """Cristal Ice (avec cœur lumineux Glow visible par transparence) ou cristal Glow plein."""
    axis = Vector(axis).normalized()
    if kind == "glow":
        crystal(rng, base, axis, r, L, **kw).commit(P["Glow"])
        return
    crystal(rng, base, axis, r, L, **kw).commit(P["Ice"])
    if core and r > 0.55:
        crystal(rng, Vector(base) + axis * L * 0.06, axis, r * 0.46, L * 0.82, sides=6, tip=1.0, taper=0.0, chisel=0.1).commit(P["Glow"])


def cone_dir(rng, max_deg, min_deg=0.0, elev_min=0.12):
    for _ in range(20):
        a = math.radians(rng.uniform(min_deg, max_deg))
        az = rng.uniform(0, TAU)
        d = Vector((math.sin(a) * math.cos(az), math.sin(a) * math.sin(az), math.cos(a)))
        if d.z >= elev_min:
            return d
    return Z.copy()


def germ(P, rng, rx, ry, rz, snow=True, boulders=4, part="Rock"):
    """Germe rocheux d'un amas : masse à facettes, blocs, neige."""
    s = block(rng, rx, ry, rz, 18, 0.2, 0.5)
    if s is None:
        return
    if snow:
        snow_layer(s, P["Snow"], rng, max(0.12, rz * 0.1), 0.55)
        snow_patches(s, P["Snow"], rng, max(0.1, rz * 0.08), 0.3)
    s.commit(P[part])
    for _ in range(boulders):
        a = rng.uniform(0, TAU)
        d = max(rx, ry) * rng.uniform(0.85, 1.5)
        r = max(rx, ry) * rng.uniform(0.18, 0.4)
        b = block(rng, r, r * 0.8, r * 0.7, 10, 0.25, 0.45)
        if b is None:
            continue
        place(b, (math.cos(a) * d, math.sin(a) * d, 0), rng.uniform(0, TAU))
        if rng.random() < 0.6:
            snow_layer(b, P["Snow"], rng, r * 0.1, 0.5)
        b.commit(P["RockB" if rng.random() < 0.4 else "Rock"])


# ----------------------------------------------------------------------------------------------
# Champ de hauteur (langues de glace, congères)
# ----------------------------------------------------------------------------------------------


def hf_emit(zs, x0, y0, dx, dy, classify):
    nx, ny = len(zs) - 1, len(zs[0]) - 1
    for i in range(nx):
        for j in range(ny):
            a = Vector((x0 + i * dx, y0 + j * dy, zs[i][j]))
            b = Vector((x0 + (i + 1) * dx, y0 + j * dy, zs[i + 1][j]))
            c = Vector((x0 + (i + 1) * dx, y0 + (j + 1) * dy, zs[i + 1][j + 1]))
            d = Vector((x0 + i * dx, y0 + (j + 1) * dy, zs[i][j + 1]))
            tris = ((a, b, c), (a, c, d)) if abs(a.z - c.z) < abs(b.z - d.z) else ((a, b, d), (b, c, d))
            for t in tris:
                part = classify(t, i, j)
                if part is not None:
                    part.poly(list(t))


def tri_nz(t):
    n = (t[1] - t[0]).cross(t[2] - t[0])
    return n.z / n.length if n.length > 1e-9 else 1.0


def hf_walls(zs, x0, y0, dx, dy, part, rng, floor=0.0, jitter=0.0):
    """Falaise périphérique du champ de hauteur jusqu'au sol (z = floor)."""
    nx, ny = len(zs) - 1, len(zs[0]) - 1
    edges = []
    for i in range(nx):
        edges.append(((x0 + i * dx, y0, zs[i][0]), (x0 + (i + 1) * dx, y0, zs[i + 1][0]), Vector((0, -1, 0))))
        edges.append(((x0 + i * dx, y0 + ny * dy, zs[i][ny]), (x0 + (i + 1) * dx, y0 + ny * dy, zs[i + 1][ny]), Vector((0, 1, 0))))
    for j in range(ny):
        edges.append(((x0, y0 + j * dy, zs[0][j]), (x0, y0 + (j + 1) * dy, zs[0][j + 1]), Vector((-1, 0, 0))))
        edges.append(((x0 + nx * dx, y0 + j * dy, zs[nx][j]), (x0 + nx * dx, y0 + (j + 1) * dy, zs[nx][j + 1]), Vector((1, 0, 0))))
    for a, b, out in edges:
        a, b = Vector(a), Vector(b)
        fa = Vector((a.x, a.y, floor + (rng.uniform(0, jitter) if jitter else 0)))
        fb = Vector((b.x, b.y, floor + (rng.uniform(0, jitter) if jitter else 0)))
        poly_out(part, [a, b, fb, fa], out)


# ----------------------------------------------------------------------------------------------
# Export, LOD, manifeste, aperçu
# ----------------------------------------------------------------------------------------------


def tri_stats(P):
    return {k: p.tris() for k, p in P.items() if not p.empty()}


def bbox_of(P):
    pts = [v.co for p in P.values() for v in p.bm.verts]
    if not pts:
        return Vector((0, 0, 0)), Vector((1, 1, 1))
    lo = Vector((min(q.x for q in pts), min(q.y for q in pts), min(q.z for q in pts)))
    hi = Vector((max(q.x for q in pts), max(q.y for q in pts), max(q.z for q in pts)))
    return lo, hi


def mesh_tris(obj):
    return sum(len(p.vertices) - 2 for p in obj.data.polygons)


def make_lod():
    """Decimate sur chaque pièce de la scène ; renvoie les triangles par pièce après réduction."""
    stats = {}
    for obj in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        n = mesh_tris(obj)
        if n >= 60:
            mod = obj.modifiers.new("lod", "DECIMATE")
            mod.decimate_type = "COLLAPSE"
            mod.ratio = 0.3 if n > 300 else 0.5
            with bpy.context.temp_override(object=obj, active_object=obj, selected_objects=[obj]):
                bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.data.validate()
        stats[obj.name] = mesh_tris(obj)
    return stats


def write_manifest(entries):
    data = {}
    if os.path.exists(MANIFEST):
        with open(MANIFEST, encoding="utf-8") as f:
            data = json.load(f)
    old = {m["nom"]: m for m in data.get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    order = {s["name"]: i for i, s in enumerate(MODELS)}
    modeles = sorted(old.values(), key=lambda m: order.get(m["nom"], 999))
    data = {
        "version": 1,
        "domaine": "glace_cristaux",
        "unite": "1 unité = 1 stud, base en z = 0, Z haut dans Blender (GLB : Y haut)",
        "pieces": {"Ice": "glace, cristal, sel (translucide en jeu)", "Rock": "roche, os", "RockB": "roche, os, variation de ton",
                   "Snow": "neige", "Glow": "lumière (Neon)", "Wood": "bois", "Accent": "fissures, cordages, ferrures, pièce d'accent"},
        "modeles": modeles,
    }
    with open(MANIFEST, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


def tune_preview_materials(root):
    for o in bpy.context.scene.objects:
        if o.parent is not root or not o.data.materials:
            continue
        bsdf = o.data.materials[0].node_tree.nodes.get("Principled BSDF")
        if bsdf is None:
            continue
        nm = o.name.split(".")[0]
        if nm == "Ice":
            bsdf.inputs["Alpha"].default_value = 0.62
            bsdf.inputs["Roughness"].default_value = 0.12
        elif nm == "Glow":
            bsdf.inputs["Emission Color"].default_value = bsdf.inputs["Base Color"].default_value
            bsdf.inputs["Emission Strength"].default_value = 3.0
        elif nm == "Snow":
            bsdf.inputs["Roughness"].default_value = 0.95


def render_sheet(specs, path, cols, res, samples):
    """Planche : chaque modèle est mis à l'échelle dans sa case (aperçu seulement), étiquette dessous."""
    reset()
    scene = bpy.context.scene
    n = len(specs)
    rows = math.ceil(n / cols)
    C = 10.0
    gap = C * 1.9
    el = math.radians(36)
    for idx, spec in enumerate(specs):
        r, c = divmod(idx, cols)
        P = build(spec)
        lo, hi = bbox_of(P)
        dims = hi - lo
        fit = max(dims.x, dims.y, dims.z * 0.95, 1e-3)
        s = C * 0.9 / fit
        x, y = (c - (cols - 1) / 2) * C, (rows - 1 - r) * gap
        root = instantiate(P, spec["name"], (x - (lo.x + hi.x) / 2 * s, y - (lo.y + hi.y) / 2 * s, 0))
        root.scale = (s, s, s)
        tune_preview_materials(root)
        try:
            bpy.ops.object.text_add(location=(x, y - C * 0.55, 0.0), rotation=(math.radians(90) - el, 0, 0))
            t = bpy.context.object
            t.data.body = spec["name"]
            t.data.size = C * 0.085
            t.data.align_x = "CENTER"
            t.data.materials.append(trees.make_material("etiquette", (20, 24, 32)))
        except Exception:  # noqa: BLE001
            pass
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    try:
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
    except Exception:  # noqa: BLE001
        pass
    scene.cycles.transparent_max_bounces = 6
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.42, 0.58, 0.82, 1)
    bg.inputs["Strength"].default_value = 1.1
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(52), 0, math.radians(30))
    scene.collection.objects.link(sun)
    ground = bpy.data.meshes.new("sol")
    g = 4000
    ground.from_pydata([(-g, -g, 0), (g, -g, 0), (g, g, 0), (-g, g, 0)], [], [(0, 1, 2, 3)])
    ground.materials.append(trees.make_material("sol", (128, 136, 150)))
    scene.collection.objects.link(bpy.data.objects.new("sol", ground))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    ratio = res[0] / res[1]
    need_h = (rows - 1) * gap * math.sin(el) + C * math.cos(el) * 1.0 + C * 0.9
    cam.data.ortho_scale = max(cols * C * 1.03, ratio * need_h)
    cam.data.clip_end = 8000
    target = Vector((0, (rows - 1) * gap / 2, C * 0.25))
    cam.location = target + Vector((0, -math.cos(el), math.sin(el))) * 600
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def opt(argv, name, default=None):
    return argv[argv.index(name) + 1] if name in argv else default


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = set(opt(argv, "--only", "").split(",")) - {""}
    no_render, fast = "--no-render" in argv, "--fast" in argv
    out_prev = opt(argv, "--out-preview", PREVIEW)
    os.makedirs(OUT, exist_ok=True)
    sel = [s for s in MODELS if not only or s["name"] in only]
    if only and len(sel) != len(only):
        print("modèles inconnus :", only - {s["name"] for s in MODELS})
    t0 = time.time()
    entries = []
    for spec in sel:
        name = spec["name"]
        P = build(spec)
        tris = tri_stats(P)
        total = sum(tris.values())
        assert all(v <= PART_MAX for v in tris.values()), f"{name}: pièce > {PART_MAX} : {tris}"
        assert total <= MODEL_MAX, f"{name}: {total} triangles"
        assert len(tris) <= 6, f"{name}: {len(tris)} pièces"
        lo, hi = bbox_of(P)
        colors = {k: list(p.rgb) for k, p in P.items() if not p.empty()}
        reset()
        instantiate(P, name)
        for o in bpy.context.scene.objects:
            if o.type == "MESH" and o.data.validate(verbose="--verbose" in argv):
                print("  mesh corrigé par validate :", name, o.name)
        export_glb(os.path.join(OUT, name + ".glb"))
        lod = make_lod()
        export_glb(os.path.join(OUT, name + "_LOD1.glb"))
        size = [round(hi.x - lo.x, 2), round(hi.y - lo.y, 2), round(hi.z - lo.z, 2)]
        entries.append({
            "nom": name, "fichier": name + ".glb", "lod_fichier": name + "_LOD1.glb",
            "triangles": {**tris, "total": total}, "triangles_lod1": {**lod, "total": sum(lod.values())},
            "taille": size, "couleurs_defaut": colors, "biomes": spec["biomes"], "notes": spec["notes"],
        })
        print(f"{name:28s} {total:6d} tris (LOD1 {sum(lod.values()):5d})  taille {size}  {tris}")
    write_manifest(entries)
    tot = [e["triangles"]["total"] for e in entries]
    print(f"== {len(entries)} modèles, triangles max {max(tot)}, {time.time() - t0:.0f}s")
    gdir = opt(argv, "--groups-dir")
    if gdir:
        os.makedirs(gdir, exist_ok=True)
        size = int(opt(argv, "--group-size", 6))
        for k in range(0, len(sel), size):
            render_sheet(sel[k:k + size], os.path.join(gdir, f"g{k // size}.png"), 3, (1400, 800), 8)
            print("groupe", k // size, [m["name"] for m in sel[k:k + size]])
    if no_render or (only and "--out-preview" not in argv) or gdir and "--out-preview" not in argv:
        return
    os.makedirs(os.path.dirname(out_prev), exist_ok=True)
    cols = int(opt(argv, "--cols", 8 if len(sel) > 20 else max(1, min(5, len(sel)))))
    res, samples = ((1000, 560), 6) if fast else ((1600, 900), 32)
    render_sheet(sel, out_prev, cols, res, samples)
    print("aperçu", out_prev, f"{time.time() - t0:.0f}s")


# ==============================================================================================
# MODÈLES : glace
# ==============================================================================================


def cleaved_block(rng, rx, ry, rz, n=18, cuts=3, rough=0.2, lift=0.5):
    """Bloc à facettes nettes : points sur un ellipsoïde, plans de clivage qui rabotent les coins, enveloppe convexe."""
    pts = blob_pts(rng, n, rx, ry, rz, rough, lift, True)
    c0 = Vector((0, 0, rz * lift))
    for _ in range(cuts):
        nrm = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1) * 0.6)).normalized()
        if nrm.z < -0.3:
            nrm.z = -nrm.z
        d = max(rx, ry, rz) * rng.uniform(0.5, 0.78)
        for p in pts:
            s = (p - c0).dot(nrm)
            if s > d:
                p -= nrm * (s - d)
                if p.z < 0:
                    p.z = 0.0
    return hull(pts)


SERAC = {
    "petit": dict(H=(7, 10), r=(2.0, 2.8), sat=(1, 2), rings=5, sides=6, cracks=4, ici=5, debris=5, fins=0, rocks=0, slab=False),
    "moyen": dict(H=(16, 21), r=(4.2, 5.6), sat=(2, 3), rings=8, sides=7, cracks=12, ici=14, debris=9, fins=3, rocks=1, slab=True),
    "grand": dict(H=(36, 46), r=(8.5, 11), sat=(3, 5), rings=12, sides=9, cracks=28, ici=34, debris=18, fins=8, rocks=3, slab=True),
}


def serac(P, rng, size):
    c = SERAC[size]
    H, r = rng.uniform(*c["H"]), rng.uniform(*c["r"])
    solids = [tower(rng, H, r, c["sides"], c["rings"], lean=(rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1)), taper=0.5, bulge=0.15,
                    twist=0.5, top=rng.choice(("peak", "chisel")))]
    for _ in range(rng.randint(*c["sat"])):
        a, d = rng.uniform(0, TAU), r * rng.uniform(0.85, 1.3)
        solids.append(tower(rng, H * rng.uniform(0.35, 0.72), r * rng.uniform(0.45, 0.75), max(5, c["sides"] - 1), max(4, c["rings"] - 3),
                            origin=(math.cos(a) * d, math.sin(a) * d), lean=(math.cos(a) * rng.uniform(0, 0.12), math.sin(a) * rng.uniform(0, 0.12)),
                            taper=0.4, top=rng.choice(("peak", "chisel", "flat"))))
    for _ in range(c["fins"]):
        a, d = rng.uniform(0, TAU), r * 0.85
        solids.append(tower(rng, H * rng.uniform(0.3, 0.65), r * rng.uniform(0.17, 0.28), 5, 5, origin=(math.cos(a) * d, math.sin(a) * d),
                            lean=(-math.cos(a) * 0.1, -math.sin(a) * 0.1), taper=0.55))
    if c["slab"]:
        a = rng.uniform(0, TAU)
        s = slab_hull(rng, r * 0.9, r * 0.32, H * 0.27, 12)
        place(s, (math.cos(a) * r * 1.5, math.sin(a) * r * 1.5, 0), a + math.pi / 2, (math.radians(-28), 0))
        solids.append(s.ground())
    finish_ice(P, rng, solids, max(0.15, H * 0.012), c["cracks"], c["ici"], max(1.2, H * 0.09), max(0.14, r * 0.04), r * 0.6,
               n_rocks=c["rocks"], rock_size=r * 0.3)
    scatter(P, rng, (0, 0), r * 1.1, r * 2.6, c["debris"], r * 0.3)


BLOC = {
    "petit": dict(rx=(1.6, 2.2), rz=(1.4, 2.0), sats=1, cracks=2, debris=3, rocks=0),
    "moyen": dict(rx=(4.2, 5.4), rz=(3.5, 4.8), sats=2, cracks=7, debris=7, rocks=1),
    "grand": dict(rx=(9, 11), rz=(7, 9), sats=3, cracks=16, debris=14, rocks=2),
}


def bloc_glace(P, rng, size):
    c = BLOC[size]
    rx, rz = rng.uniform(*c["rx"]), rng.uniform(*c["rz"])
    main = cleaved_block(rng, rx, rx * rng.uniform(0.7, 0.95), rz, 22, 3)
    solids = [main]
    for _ in range(c["sats"]):
        a, d = rng.uniform(0, TAU), rx * rng.uniform(0.8, 1.2)
        s = cleaved_block(rng, rx * rng.uniform(0.35, 0.6), rx * rng.uniform(0.3, 0.5), rz * rng.uniform(0.4, 0.8), 14, 2)
        place(s, (math.cos(a) * d, math.sin(a) * d, 0), rng.uniform(0, TAU))
        solids.append(s)
    if size == "grand":
        s = slab_hull(rng, rx * 0.6, rx * 0.25, rz * 0.45, 12)
        place(s, (rx * 0.9, rx * 0.2, 0), rng.uniform(0, TAU), (math.radians(-24), 0))
        solids.append(s.ground())
        t = cleaved_block(rng, rx * 0.5, rx * 0.45, rz * 0.5, 14, 2)
        place(t, (-rx * 0.1, rx * 0.1, rz * 0.7), rng.uniform(0, TAU), (math.radians(8), math.radians(-6)))
        solids.append(t)
    finish_ice(P, rng, solids, max(0.1, rz * 0.035), c["cracks"], 0, 1, 0.1, rx * 0.6, n_rocks=c["rocks"], rock_size=rx * 0.22, snow_p=0.35)
    scatter(P, rng, (0, 0), rx * 1.0, rx * 2.2, c["debris"], rx * 0.25)


def arch(P, rng, span, height, thick, depth, asym=0.0, steps=28, sides=9, n_ici=26, n_cracks=14, foot_stones=6):
    """Arche de glace : anneaux irréguliers le long d'une demi-ellipse, pieds plats à z = 0, renflements, glaçons dessous."""
    s = Solid()
    jk = [rng.uniform(-0.2, 0.2) for _ in range(sides)]
    lumps = [(rng.uniform(0.2, 2.9), rng.uniform(0.15, 0.4), rng.uniform(0.12, 0.3)) for _ in range(5)]
    rings = []
    for i in range(steps + 1):
        th = math.pi * i / steps
        sx = 1 + asym * math.cos(th)
        cx, cz = span / 2 * math.cos(th) * sx, height * math.sin(th)
        dx = -span / 2 * math.sin(th) * sx - span / 2 * math.cos(th) * asym * math.sin(th)
        dz = height * math.cos(th)
        t = Vector((dx, 0, dz)).normalized()
        m = Vector((t.z, 0, -t.x))
        T = thick * (0.6 + 0.7 * (1 - math.sin(th)) ** 1.5)
        D = depth * (0.75 + 0.5 * (1 - math.sin(th)) ** 1.2)
        mult = 1 + sum(a * math.exp(-((th - t0) / w) ** 2) for t0, a, w in lumps)
        ring = []
        for k in range(sides):
            ph = (k + jk[k]) / sides * TAU
            rnd = 1.0 if i in (0, steps) else rng.uniform(0.88, 1.12)
            ring.append(Vector((cx, 0, cz)) + m * (T * math.cos(ph) * mult * rnd) + Vector((0, D * math.sin(ph) * mult * rnd, 0)))
        rings.append(ring)
    s.loft(rings, cap0=True, cap1=True)
    s.fix()
    solids = [s]
    for sgn in (-1, 1):
        for _ in range(2):
            b = cleaved_block(rng, thick * rng.uniform(0.9, 1.4), depth * rng.uniform(0.6, 0.9), height * rng.uniform(0.08, 0.16), 14, 2)
            place(b, (sgn * span / 2 * rng.uniform(0.9, 1.15) * (1 + asym * sgn), rng.uniform(-1, 1) * depth * 0.4, 0), rng.uniform(0, TAU))
            solids.append(b)
    finish_ice(P, rng, solids, max(0.25, thick * 0.1), n_cracks, n_ici, max(1.5, height * 0.12), 0.34, thick * 1.2, n_rocks=2,
               rock_size=thick * 0.35)
    for sgn in (-1, 1):
        scatter(P, rng, (sgn * span / 2, 0), thick * 1.2, thick * 3.2, foot_stones, thick * 0.35)
        frost(P, rng, (sgn * span / 2 * (1 + asym * sgn) + sgn * thick * 1.1, rng.uniform(-1, 1) * depth * 0.5, 0), 5, 3.0)


def frost(P, rng, loc, n, L, spread=55, glow=0.5):
    """Brin de cristaux de givre : petits prismes Glow et Ice qui sortent du sol."""
    for _ in range(n):
        d = cone_dir(rng, spread)
        ln = L * rng.uniform(0.35, 1.0)
        base = Vector(loc) + Vector((rng.gauss(0, L * 0.3), rng.gauss(0, L * 0.3), 0))
        add_crystal(P, rng, base - d * ln * 0.1, d, ln * 0.14, ln, "glow" if rng.random() < glow else "ice", core=False)


def tunnel(P, rng):
    """Tunnel de glace : voûte épaisse à nervures, deux bouches, glaçons au plafond, cristaux de givre dans les parois."""
    L, ns, na = 66.0, 26, 15
    Rin, Rout, hz = 9.5, 15.0, 0.82
    off = Vector((rng.uniform(0, 80), rng.uniform(0, 80), rng.uniform(0, 80)))
    s = Solid()
    o_v, i_v = [], []
    for i in range(ns):
        y = -L / 2 + L * i / (ns - 1)
        rib = 1 - 0.1 * max(0.0, math.cos(y * 0.55)) ** 3
        ri = Rin * (0.94 + 0.12 * fbm(Vector((0, y * 0.08, 0)), off)) * rib
        ro = Rout * (1 + 0.1 * fbm(Vector((3, y * 0.1, 1)), off))
        o_r, i_r = [], []
        for j in range(na):
            th = math.pi * j / (na - 1)
            e = 1.0 if j in (0, na - 1) else 1.0
            jo, ji = rng.uniform(0.93, 1.07), rng.uniform(0.95, 1.05)
            o_r.append(s.v((ro * math.cos(th) * jo * e, y, ro * hz * math.sin(th) * jo)))
            i_r.append(s.v((ri * math.cos(th) * ji, y, ri * hz * math.sin(th) * ji)))
        o_v.append(o_r)
        i_v.append(i_r)
    for i in range(ns - 1):
        for j in range(na - 1):
            s.f((o_v[i][j], o_v[i][j + 1], o_v[i + 1][j + 1], o_v[i + 1][j]))
            s.f((i_v[i][j], i_v[i][j + 1], i_v[i + 1][j + 1], i_v[i + 1][j]))
        for j in (0, na - 1):
            s.f((o_v[i][j], o_v[i + 1][j], i_v[i + 1][j], i_v[i][j]))
    for i in (0, ns - 1):
        for j in range(na - 1):
            s.f((o_v[i][j], o_v[i][j + 1], i_v[i][j + 1], i_v[i][j]))
    s.fix()
    # cristaux de givre dans les parois (avant commit : lecture des faces intérieures)
    inner = [f for f in s.bm.faces if math.hypot(f.calc_center_median().x, f.calc_center_median().z / hz) < Rin * 1.2 and f.calc_center_median().z > 1.5]
    for f in rng.sample(inner, min(16, len(inner))):
        c0, n0 = f.calc_center_median(), f.normal
        for _ in range(rng.randint(2, 4)):
            d = (n0 + Vector((rng.gauss(0, 0.35), rng.gauss(0, 0.35), rng.gauss(0, 0.35)))).normalized()
            ln = rng.uniform(1.6, 3.4)
            add_crystal(P, rng, c0 - d * ln * 0.15 + Vector((rng.gauss(0, 0.5), rng.gauss(0, 0.5), 0)), d, ln * 0.14, ln,
                        "glow" if rng.random() < 0.6 else "ice", core=False)
    finish_ice(P, rng, [s], 0.5, 26, 70, 3.6, 0.36, 5.0, snow_p=0.2, min_nz=0.4)
    # sol de neige tassée
    nx, ny = 8, 33
    dx, dy = Rin * 1.8 / nx, L / ny
    zs = [[0.1 + 0.28 * abs(fbm(Vector((i * dx * 0.2, j * dy * 0.2, 0)), off)) for j in range(ny + 1)] for i in range(nx + 1)]
    hf_emit(zs, -Rin * 0.9, -L / 2, dx, dy, lambda t, i, j: P["Snow"])
    for sgn in (-1, 1):
        scatter(P, rng, (0, sgn * (L / 2 + 3)), 3, Rout * 0.9, 12, 3.2)
        frost(P, rng, (rng.uniform(-6, 6), sgn * (L / 2 + 4), 0), 4, 3.5)


def stalagmites(P, rng, variant):
    def prof_for(ph, bump):
        return lambda t: max(0.05, (1 - t) ** 0.8 * (1 + bump * math.sin(t * 10 + ph)) * (1 + 0.55 * max(0.0, 1 - t / 0.12) ** 2))

    solids = []
    if variant == "a":
        for i in range(8):
            a = rng.uniform(0, TAU)
            d = 0.0 if i == 0 else rng.uniform(2.5, 7.5)
            H = rng.uniform(19, 23) if i == 0 else rng.uniform(4.5, 15)
            r0 = H * rng.uniform(0.08, 0.13)
            solids.append(tower(rng, H, r0, 6, 12, origin=(math.cos(a) * d, math.sin(a) * d), lean=(rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05)),
                                prof=prof_for(rng.uniform(0, 6), 0.16), top="peak", cap_extra=0.02, twist=0.5))
        apron = (8.5, 7.0, 1.0)
    elif variant == "b":
        solids.append(tower(rng, 31, 3.3, 7, 16, lean=(0.03, -0.02), prof=prof_for(1.0, 0.12), top="peak", cap_extra=0.02, twist=2.4))
        for _ in range(6):
            a = rng.uniform(0, TAU)
            z0 = rng.uniform(4, 15)
            ln = rng.uniform(7, 13)
            s = tower(rng, ln, rng.uniform(0.7, 1.1), 5, 8, origin=(math.cos(a) * 1.6, math.sin(a) * 1.6), lean=(math.cos(a) * 0.5, math.sin(a) * 0.5),
                      prof=prof_for(rng.uniform(0, 6), 0.1), top="peak", cap_extra=0.02)
            place(s, (0, 0, z0), 0)
            solids.append(s)
        apron = (6.5, 6.0, 1.3)
    else:
        for k, (rx, z0) in enumerate(((11.5, 0.0), (8.8, 1.5), (6.4, 3.0), (4.3, 4.5))):
            s = cleaved_block(rng, rx, rx * rng.uniform(0.85, 1.0), 1.7, 16, 1, 0.12, 0.5)
            place(s, (rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), z0), rng.uniform(0, TAU))
            solids.append(s)
        for _ in range(7):
            a, d = rng.uniform(0, TAU), rng.uniform(0, 3.2)
            H = rng.uniform(4, 11)
            solids.append(tower(rng, H, H * rng.uniform(0.1, 0.14), 6, 9, origin=(math.cos(a) * d, math.sin(a) * d), prof=prof_for(rng.uniform(0, 6), 0.15),
                                top="peak", cap_extra=0.02))
            for v in solids[-1].bm.verts:
                v.co.z += 6.0
        apron = None
    finish_ice(P, rng, solids, 0.28, 6 if variant != "c" else 10, 0, 1, 0.1, 3.0, snow_p=0.2, min_nz=0.55)
    if apron:
        s = cleaved_block(rng, apron[0], apron[1], apron[2], 18, 2, 0.2, 0.4)
        snow_layer(s, P["Snow"], rng, 0.3, 0.5)
        s.commit(P["Ice"])
    scatter(P, rng, (0, 0), 6, 13, 12, 1.6, ice=0.55)
    frost(P, rng, (rng.uniform(-3, 3), -8, 0), 5, 2.6)
    frost(P, rng, (rng.uniform(-3, 3), 8, 0), 4, 2.2)


def langue(P, rng, L):
    """Langue de glace modulaire (L studs) : profil de bord commun aux deux extrémités, crevasses, séracs, moraine."""
    W = {60: 34.0, 90: 42.0, 120: 50.0}[L]
    nx, ny = int(W / 1.3), int(L / 1.3)
    dx, dy = W / nx, L / ny
    x0, y0 = -W / 2, -L / 2
    off = Vector((rng.uniform(0, 60), rng.uniform(0, 60), rng.uniform(0, 60)))
    Hm = {60: 7.0, 90: 8.5, 120: 10.0}[L]

    def prof(x):
        return Hm * max(0.0, 1 - (abs(2 * x / W)) ** 2.2) ** 0.7 + 0.9

    cvs = []
    for _ in range(L // 16):
        cvs.append((rng.uniform(-W * 0.1, W * 0.1), rng.uniform(-L / 2 + 11, L / 2 - 11), rng.uniform(-0.6, 0.6), rng.uniform(0.3, 0.46) * W,
                    rng.uniform(1.0, 1.8), rng.uniform(3.6, 5.4), rng.uniform(0, 6.3)))

    def carve(x, y):
        best = 0.0
        for cx, cy, ang, hl, w, dep, ph in cvs:
            ca, sa = math.cos(ang), math.sin(ang)
            sx, sy = x - cx, y - cy
            sa_ = sx * ca + sy * sa
            q = -sx * sa + sy * ca + 1.4 * math.sin(sa_ * 0.35 + ph)
            sn = abs(sa_) / hl
            if sn >= 1:
                continue
            ww = w * (1 - sn ** 2) ** 0.5 + 0.4
            u = abs(q) / ww
            if u < 1.0:
                best = max(best, dep * (1 - sn ** 2) ** 0.6 * (1 - u))
        return best

    def hz(x, y):
        we = smooth(0, 7, min(y - y0, y0 + L - y))
        base = prof(x)
        rough = base * (0.82 + 0.3 * fbm(Vector((x * 0.05, y * 0.05, 0)), off)) + 2.4 * (1 - abs(noise.noise(Vector((x * 0.06, y * 0.17, 1)) + off))) ** 2
        h = base + (rough - base) * we
        if we > 0:
            h -= carve(x, y) * we
        return max(0.45, h)

    zs = [[hz(x0 + i * dx, y0 + j * dy) for j in range(ny + 1)] for i in range(nx + 1)]

    def classify(t, i, j):
        c = (t[0] + t[1] + t[2]) / 3
        nz = tri_nz(t)
        we = smooth(0, 7, min(c.y - y0, y0 + L - c.y))
        if carve(c.x, c.y) * we > 0.5:
            return P["Accent"]
        if nz > 0.8 and fbm(Vector((c.x * 0.05, c.y * 0.05, 3)), off) > -0.3:
            return P["Snow"]
        return P["Ice"]

    hf_emit(zs, x0, y0, dx, dy, classify)
    hf_walls(zs, x0, y0, dx, dy, P["Ice"], rng, 0.0, 0.3)
    solids = []
    for _ in range(L // 7):
        x, y = rng.uniform(-W * 0.38, W * 0.38), rng.uniform(-L / 2 + 14, L / 2 - 14)
        H = rng.uniform(4.5, 12.0)
        s = tower(rng, H, H * rng.uniform(0.2, 0.32), 6, 6, origin=(x, y), lean=(rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1)), top="chisel")
        for v in s.bm.verts:
            v.co.z += hz(x, y) - 0.5
        solids.append(s)
    finish_ice(P, rng, solids, 0.2, len(solids) * 3, len(solids) * 4, 2.0, 0.2, 2.0)
    for _ in range(L // 9):
        side = rng.choice((-1, 1))
        x = side * W * rng.uniform(0.36, 0.5)
        y = rng.uniform(-L / 2 + 6, L / 2 - 6)
        r = rng.uniform(0.8, 2.3)
        b = block(rng, r, r * 0.8, r * 0.75, 11, 0.28, 0.45)
        if b:
            place(b, (x, y, max(0.0, hz(x, y) - 0.7)), rng.uniform(0, TAU))
            snow_layer(b, P["Snow"], rng, r * 0.1, 0.5)
            b.commit(P["RockB" if rng.random() < 0.4 else "Rock"])


def iceberg(P, rng, variant):
    solids = []
    if variant == "a":
        step = lambda t: 1.0 - 0.1 * t - (0.13 if t > 0.5 else 0) - (0.12 if t > 0.78 else 0)  # noqa: E731
        solids.append(tower(rng, 21, 18, 11, 9, lean=(0.05, -0.03), prof=step, top="flat", twist=0.3, rough=0.2))
        for _ in range(4):
            a, d = rng.uniform(0, TAU), rng.uniform(17, 26)
            s = cleaved_block(rng, rng.uniform(4, 8), rng.uniform(3, 6), rng.uniform(3, 8), 16, 3)
            place(s, (math.cos(a) * d, math.sin(a) * d, 0), rng.uniform(0, TAU))
            solids.append(s)
        s = slab_hull(rng, 9, 3.5, 6, 14)
        place(s, (-17, 8, 0), 0.6, (math.radians(-32), 0))
        solids.append(s.ground())
        extra = dict(n_cracks=26, n_ici=16)
    elif variant == "b":
        solids.append(cleaved_block(rng, 16, 12, 8, 22, 3))
        for i in range(5):
            a, d = i * TAU / 5 + rng.uniform(-0.3, 0.3), rng.uniform(2, 9)
            H = rng.uniform(20, 44) if i else 46
            solids.append(tower(rng, H, rng.uniform(3.6, 5.6), 7, 9, origin=(math.cos(a) * d, math.sin(a) * d),
                                lean=(rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08)), taper=0.7, top="chisel", twist=0.8))
        extra = dict(n_cracks=30, n_ici=24)
    else:
        solids.append(tower(rng, 30, 9, 8, 10, origin=(-7, 0), lean=(0.2, 0.02), taper=0.45, top="chisel", twist=0.4))
        solids.append(tower(rng, 26, 8, 8, 9, origin=(7, 1), lean=(-0.18, 0.0), taper=0.4, top="peak", twist=-0.5))
        solids.append(cleaved_block(rng, 17, 11, 7, 20, 3))
        for _ in range(3):
            a, d = rng.uniform(0, TAU), rng.uniform(16, 24)
            s = cleaved_block(rng, rng.uniform(3, 6), rng.uniform(3, 5), rng.uniform(3, 7), 14, 2)
            place(s, (math.cos(a) * d, math.sin(a) * d, 0), rng.uniform(0, TAU))
            solids.append(s)
        extra = dict(n_cracks=24, n_ici=26)
    finish_ice(P, rng, solids, 0.5, extra["n_cracks"], extra["n_ici"], 3.0, 0.3, 6.0, snow_p=0.35, n_rocks=2, rock_size=2.0)
    scatter(P, rng, (0, 0), 16, 30, 14, 3.0, ice=0.85)


# ----------------------------------------------------------------------------------------------
# Enregistrement (suite des modèles plus bas)
# ----------------------------------------------------------------------------------------------
FROID_HAUT = ["glacier", "hauts_pics_enneiges"]
reg("serac_petit", lambda P, r: serac(P, r, "petit"), ["glacier", "hauts_pics_enneiges", "fjords", "lacs_altitude"], "Petit sérac de 7 à 10 studs : tour à facettes, satellites, neige, fissures, glaçons.")
reg("serac_moyen", lambda P, r: serac(P, r, "moyen"), ["glacier", "hauts_pics_enneiges", "fjords", "lacs_altitude"], "Sérac moyen de 16 à 21 studs, nageoires de glace et dalle appuyée.")
reg("serac_grand", lambda P, r: serac(P, r, "grand"), ["glacier", "hauts_pics_enneiges", "fjords"], "Grand sérac de 36 à 46 studs, moraine prise dans la glace, 8 nageoires.")
reg("bloc_glace_petit", lambda P, r: bloc_glace(P, r, "petit"), ["glacier", "hauts_pics_enneiges", "foret_givree", "toundra", "lacs_altitude"], "Bloc de glace de 4 studs, plans de clivage.")
reg("bloc_glace_moyen", lambda P, r: bloc_glace(P, r, "moyen"), ["glacier", "hauts_pics_enneiges", "foret_givree", "toundra", "lacs_altitude"], "Bloc de glace de 10 studs avec blocs satellites.")
reg("bloc_glace_grand", lambda P, r: bloc_glace(P, r, "grand"), ["glacier", "hauts_pics_enneiges", "toundra", "lacs_altitude"], "Bloc de glace de 20 studs, dalle et bloc posé en équilibre.")
reg("arche_glace_a", lambda P, r: arch(P, r, 34, 22, 3.6, 4.2), FROID_HAUT, "Arche de glace de 34 studs de portée, pieds plats à z = 0, glaçons sous la voûte.")
reg("arche_glace_b", lambda P, r: arch(P, r, 52, 30, 5.0, 6.5, asym=0.18, steps=32, sides=10, n_ici=34, n_cracks=20), FROID_HAUT + ["fjords"], "Grande arche asymétrique de 52 studs.")
reg("tunnel_glace", tunnel, FROID_HAUT, "Tunnel de glace de 66 studs, nervures, cristaux de givre Glow dans les parois, sol de neige.")
reg("stalagmites_glace_a", lambda P, r: stalagmites(P, r, "a"), ["grottes_cristallines", "glacier"], "Groupe de 8 stalagmites de glace de 5 à 23 studs.")
reg("stalagmites_glace_b", lambda P, r: stalagmites(P, r, "b"), ["grottes_cristallines", "glacier"], "Flèche vrillée de 31 studs avec 6 éperons.")
reg("stalagmites_glace_c", lambda P, r: stalagmites(P, r, "c"), ["grottes_cristallines", "glacier", "hauts_pics_enneiges"], "Cascade gelée en terrasses couronnée de pointes.")
reg("langue_glace_60", lambda P, r: langue(P, r, 60), FROID_HAUT, "Module de langue de glace 34 x 60, crevasses (Accent), séracs, moraine. Profil de bord commun aux deux extrémités.")
reg("langue_glace_90", lambda P, r: langue(P, r, 90), FROID_HAUT, "Module de langue de glace 42 x 90.")
reg("langue_glace_120", lambda P, r: langue(P, r, 120), FROID_HAUT, "Module de langue de glace 50 x 120.")
reg("iceberg_a", lambda P, r: iceberg(P, r, "a"), ["fjords", "lacs_altitude", "glacier"], "Iceberg tabulaire à terrasses, base au niveau de l'eau (à enfoncer d'environ 25 % en jeu).")
reg("iceberg_b", lambda P, r: iceberg(P, r, "b"), ["fjords", "lacs_altitude", "glacier"], "Iceberg à cinq aiguilles, jusqu'à 46 studs.")
reg("iceberg_c", lambda P, r: iceberg(P, r, "c"), ["fjords", "lacs_altitude", "glacier"], "Iceberg fracturé : deux tours en V sur un socle.")



# ==============================================================================================
# MODÈLES : cristaux, sel
# ==============================================================================================


def axis_dir(rng, tilt_deg, az=None):
    a = math.radians(tilt_deg)
    az = rng.uniform(0, TAU) if az is None else az
    return Vector((math.sin(a) * math.cos(az), math.sin(a) * math.sin(az), math.cos(a)))


def givre(P, rng, variant):
    """Amas de cristaux de givre lumineux : prismes Glow et Ice autour d'un germe rocheux."""
    if variant == "a":
        germ(P, rng, 4.6, 4.2, 1.7, True, 4)
        for i in range(18):
            a = i / 18 * TAU + rng.uniform(-0.12, 0.12)
            ln = rng.uniform(3.0, 6.5)
            ax = Vector((math.cos(a) * math.sin(math.radians(rng.uniform(52, 76))), math.sin(a) * math.sin(math.radians(rng.uniform(52, 76))), 0.42))
            ax.normalize()
            add_crystal(P, rng, Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, 1.0)), ax, ln * 0.13, ln, "glow" if i % 3 == 0 else "ice", bands=1)
        for _ in range(5):
            ln = rng.uniform(6.5, 10)
            add_crystal(P, rng, Vector((rng.gauss(0, 0.9), rng.gauss(0, 0.9), 1.3)), axis_dir(rng, 14), ln * 0.12, ln,
                        "glow" if rng.random() < 0.5 else "ice", bands=2)
    else:
        germ(P, rng, 5.6, 5.0, 3.0, True, 5)
        for i in range(11):
            ln = rng.uniform(8, 17) if i else 18
            add_crystal(P, rng, Vector((rng.gauss(0, 1.6), rng.gauss(0, 1.6), 2.4)), axis_dir(rng, 8 if not i else rng.uniform(14, 36)), ln * 0.1, ln,
                        "glow" if i % 4 == 1 else "ice", bands=2)
    frost(P, rng, (0, 0, 0.5), 16, 1.6, 80, 0.55)
    scatter(P, rng, (0, 0), 5, 9, 8, 1.0, ice=0.7)


def grotte(P, rng, fam):
    """Cristaux géants de grottes cristallines : quatre familles de forme (prisme, aiguille, gerbe, trapu)."""
    if fam == "prisme":
        germ(P, rng, 7.5, 6.5, 3.0, True, 5)
        add_crystal(P, rng, Vector((0, 0, 1.4)), axis_dir(rng, 6), 3.7, 33, bands=3)
        for _ in range(5):
            ln = rng.uniform(14, 24)
            a = rng.uniform(0, TAU)
            add_crystal(P, rng, Vector((math.cos(a) * 3.2, math.sin(a) * 3.2, 1.2)), axis_dir(rng, rng.uniform(18, 42), a), ln * 0.11, ln,
                        "glow" if rng.random() < 0.3 else "ice", bands=2)
        for _ in range(9):
            ln = rng.uniform(4, 9)
            a = rng.uniform(0, TAU)
            add_crystal(P, rng, Vector((math.cos(a) * 5.2, math.sin(a) * 5.2, 0.8)), axis_dir(rng, rng.uniform(30, 60), a), ln * 0.13, ln,
                        "glow" if rng.random() < 0.5 else "ice", core=False)
    elif fam == "aiguille":
        germ(P, rng, 4.5, 4.0, 2.2, True, 3)
        for i in range(22):
            ln = rng.uniform(16, 38)
            a = i / 22 * TAU * 2.3 + rng.uniform(-0.3, 0.3)
            r = rng.uniform(0.55, 1.15)
            add_crystal(P, rng, Vector((math.cos(a) * 1.4, math.sin(a) * 1.4, 1.0)), axis_dir(rng, rng.uniform(4, 44), a), r, ln,
                        "glow" if i % 5 == 3 else "ice", bands=1, tip=1.7, chisel=0.55, taper=0.0)
    elif fam == "gerbe":
        germ(P, rng, 5.8, 5.2, 3.6, True, 5)
        c = Vector((0, 0, 3.4))
        for i in range(28):
            d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), abs(rng.gauss(0, 0.9)) + 0.2)).normalized()
            ln = rng.uniform(7, 13)
            add_crystal(P, rng, c + d * 1.2, d, ln * 0.12, ln, "glow" if i % 3 == 0 else "ice", bands=1)
    else:
        germ(P, rng, 8.0, 7.0, 3.0, True, 5)
        for i in range(7):
            ln = rng.uniform(6.5, 13.5)
            a = rng.uniform(0, TAU)
            d = rng.uniform(0, 3.8)
            add_crystal(P, rng, Vector((math.cos(a) * d, math.sin(a) * d, 1.2)), axis_dir(rng, rng.uniform(4, 36), a), rng.uniform(3.0, 4.6), ln,
                        "glow" if i % 4 == 2 else "ice", bands=3, tip=0.55, taper=0.0, flat_top=(i % 3 == 0))
        for sgn in (-1, 1):
            a = rng.uniform(0, math.pi) + (0 if sgn > 0 else math.pi)
            add_crystal(P, rng, Vector((math.cos(a) * 3, math.sin(a) * 3, 1.5)), Vector((math.cos(a), math.sin(a), 0.16)), 2.2, 11, "ice", tip=0.7)
    frost(P, rng, (0, 0, 0.3), 10, 2.0, 80, 0.5)
    scatter(P, rng, (0, 0), 6, 13, 8, 1.4, ice=0.6)


def sq_ring(rng, z, half, jit=0.0):
    h = half
    return [Vector((-h + rng.uniform(-jit, jit), -h + rng.uniform(-jit, jit), z)), Vector((h + rng.uniform(-jit, jit), -h + rng.uniform(-jit, jit), z)),
            Vector((h + rng.uniform(-jit, jit), h + rng.uniform(-jit, jit), z)), Vector((-h + rng.uniform(-jit, jit), h + rng.uniform(-jit, jit), z))]


def hopper_cube(rng, a, h, hopper=True):
    """Cristal de sel cubique : arêtes chanfreinées, face supérieure en entonnoir à gradins."""
    s = Solid()
    j = a * 0.012
    if hopper:
        rings = [sq_ring(rng, 0, a / 2 * 0.94, j), sq_ring(rng, h * 0.06, a / 2, j), sq_ring(rng, h * 0.96, a / 2, j), sq_ring(rng, h, a * 0.44, j),
                 sq_ring(rng, h, a * 0.34, j), sq_ring(rng, h * 0.86, a * 0.34, j), sq_ring(rng, h * 0.86, a * 0.23, j),
                 sq_ring(rng, h * 0.72, a * 0.23, j), sq_ring(rng, h * 0.72, a * 0.11, j)]
    else:
        rings = [sq_ring(rng, 0, a / 2 * 0.94, j), sq_ring(rng, h * 0.06, a / 2, j), sq_ring(rng, h * 0.94, a / 2, j), sq_ring(rng, h, a * 0.43, j)]
    s.loft(rings, cap0=True, cap1=True)
    return s.fix()


def ziggurat(rng, a, H, steps):
    s = Solid()
    rings = []
    for k in range(steps):
        half = a / 2 * (1 - 0.15 * k)
        rings.append(sq_ring(rng, H * k / steps, half, a * 0.01))
        rings.append(sq_ring(rng, H * (k + 1) / steps - (0.0 if k < steps - 1 else H * 0.02), half, a * 0.01))
    rings.append(sq_ring(rng, H, a / 2 * (1 - 0.15 * steps) * 0.7, 0.0))
    s.loft(rings, cap0=True, cap1=True)
    return s.fix()


def hex_plate(rng, size, t):
    s = Solid()
    jk = [rng.uniform(-0.05, 0.05) for _ in range(6)]

    def ring(z, k):
        return [Vector((math.cos((i + jk[i]) / 6 * TAU) * size * k, math.sin((i + jk[i]) / 6 * TAU) * size * k, z)) for i in range(6)]

    s.loft([ring(0, 1.0), ring(t * 0.15, 1.0), ring(t, 0.96), ring(t * 1.04, 0.84), ring(t * 0.6, 0.8)], cap0=True, cap1=True)
    return s.fix()


def sel(P, rng, variant):
    """Cristaux de sel des salines (pièce Ice, blancs) : cubes en entonnoir, tours à gradins, croûte polygonale."""
    if variant == "a":
        s = slab_hull(rng, 8, 7, 0.7, 14, 0.1)
        s.ground()
        s.commit(P["Rock"])
        top = []
        for i in range(13):
            a = rng.uniform(1.5, 4.4)
            ang, d = rng.uniform(0, TAU), rng.uniform(0, 5.0)
            x, y = math.cos(ang) * d, math.sin(ang) * d
            z = 0.3
            if top and rng.random() < 0.3:
                bx, by, bz, ba = rng.choice(top)
                x, y, z, a = bx + rng.uniform(-0.8, 0.8), by + rng.uniform(-0.8, 0.8), bz - 0.3, ba * 0.6
            c = hopper_cube(rng, a, a * rng.uniform(0.85, 1.1), a > 2.0)
            place(c, (x, y, z), rng.uniform(0, TAU), (math.radians(rng.uniform(-9, 9)), math.radians(rng.uniform(-9, 9))))
            top.append((x, y, z + a, a))
            c.commit(P["Ice"])
        for _ in range(7):
            ang, d = rng.uniform(0, TAU), rng.uniform(5, 8.5)
            a = rng.uniform(0.7, 1.4)
            c = hopper_cube(rng, a, a, False)
            place(c, (math.cos(ang) * d, math.sin(ang) * d, 0.1), rng.uniform(0, TAU))
            c.commit(P["Ice"])
    elif variant == "b":
        s = slab_hull(rng, 7, 6, 0.6, 14, 0.1)
        s.ground()
        s.commit(P["Rock"])
        for i in range(6):
            a = rng.uniform(0, TAU)
            d = 0.0 if i == 0 else rng.uniform(2.0, 4.6)
            H = rng.uniform(12, 15) if i == 0 else rng.uniform(5, 11)
            z = ziggurat(rng, rng.uniform(2.4, 3.6) if i else 4.2, H, rng.randint(4, 6))
            place(z, (math.cos(a) * d, math.sin(a) * d, 0.2), rng.uniform(0, TAU), (math.radians(rng.uniform(-4, 4)), math.radians(rng.uniform(-4, 4))))
            z.commit(P["Ice"])
        for _ in range(8):
            a, d = rng.uniform(0, TAU), rng.uniform(4.5, 8)
            c = hopper_cube(rng, rng.uniform(0.8, 1.8), 1.2, False)
            place(c, (math.cos(a) * d, math.sin(a) * d, 0.1), rng.uniform(0, TAU))
            c.commit(P["Ice"])
    else:
        base = slab_hull(rng, 9.5, 9.0, 0.55, 18, 0.06)
        base.ground()
        base.commit(P["Rock"])
        size = 2.15
        for q in range(-2, 3):
            for r in range(max(-2, -q - 2), min(2, -q + 2) + 1):
                x = size * 1.75 * (q + r / 2)
                y = size * 1.52 * r
                if math.hypot(x, y) > 9.4:
                    continue
                pl = hex_plate(rng, size * rng.uniform(0.9, 1.02), rng.uniform(0.5, 1.1))
                place(pl, (x + rng.gauss(0, 0.12), y + rng.gauss(0, 0.12), 0.35 + rng.uniform(-0.1, 0.1)), rng.uniform(0, TAU),
                      (math.radians(rng.uniform(-6, 6)), math.radians(rng.uniform(-6, 6))))
                pl.commit(P["Ice"])
        for _ in range(7):
            a, d = rng.uniform(0, TAU), rng.uniform(0, 7.5)
            c = hopper_cube(rng, rng.uniform(0.9, 1.9), 1.4, rng.random() < 0.5)
            place(c, (math.cos(a) * d, math.sin(a) * d, 1.3), rng.uniform(0, TAU), (math.radians(rng.uniform(-8, 8)), math.radians(rng.uniform(-8, 8))))
            c.commit(P["Ice"])
    # coulées de sel teintées (Accent) posées sur la croûte
    for _ in range(7):
        a, d = rng.uniform(0, TAU), rng.uniform(1.5, 7.0)
        pts = [Vector((math.cos(a) * d + math.cos(k / 7 * TAU) * rng.uniform(0.5, 1.4), math.sin(a) * d + math.sin(k / 7 * TAU) * rng.uniform(0.4, 1.1), 0.33))
               for k in range(7)]
        poly_out(P["Accent"], pts, Z)


# ==============================================================================================
# MODÈLES : cairns, cabanes, ponts
# ==============================================================================================


def cairn(P, rng, size):
    grand = size == "grand"
    levels = 12 if grand else 6
    base = 3.4 if grand else 1.9
    z = 0.0
    if grand:
        for i in range(8):
            a = i / 8 * TAU + rng.uniform(-0.2, 0.2)
            b = cleaved_block(rng, rng.uniform(2.4, 3.4), rng.uniform(2.0, 3.0), rng.uniform(1.6, 2.4), 16, 2)
            place(b, (math.cos(a) * 4.6, math.sin(a) * 4.6, 0), rng.uniform(0, TAU))
            snow_layer(b, P["Snow"], rng, 0.12, 0.85)
            b.commit(P["RockB" if i % 3 == 0 else "Rock"])
    top_xy = (0.0, 0.0)
    for i in range(levels):
        t = i / (levels - 1)
        r = base * (1 - 0.62 * t) * rng.uniform(0.88, 1.1)
        h = r * rng.uniform(0.38, 0.55)
        st = slab_hull(rng, r, r * rng.uniform(0.75, 1.0), h, 14, 0.15)
        x, y = rng.gauss(0, r * 0.1), rng.gauss(0, r * 0.1)
        place(st, (x, y, 0), rng.uniform(0, TAU), (math.radians(rng.uniform(-5, 5)), math.radians(rng.uniform(-5, 5))))
        st.ground(z)
        top = max(v.co.z for v in st.bm.verts)
        snow_layer(st, P["Snow"], rng, max(0.05, r * 0.05), 0.85)
        st.commit(P["RockB" if i % 3 == 1 else "Rock"])
        z += (top - z) * 0.8
        top_xy = (x, y)
    if grand:
        zt = z + 0.4
        pole = tube_solid(rng, [(top_xy[0], top_xy[1], zt - 4.5), (top_xy[0] + 0.15, top_xy[1], zt + 3), (top_xy[0] + 0.3, top_xy[1] - 0.1, zt + 9.5)],
                          [0.4, 0.34, 0.22], 7, wob=0.05, tip=True)
        pole.commit(P["Wood"])
        for k, zz in enumerate((zt + 0.8, zt + 1.7, zt + 7.8)):
            x = top_xy[0] + 0.3 * (zz - zt) / 9.5
            ring = [(x + math.cos(a) * 0.5, top_xy[1] + math.sin(a) * 0.5, zz + a * 0.07) for a in [i / 10 * TAU * 1.15 for i in range(11)]]
            tube_solid(rng, ring, 0.09, 4).commit(P["Accent"])
        # fanion : ruban ondulé à bord déchiqueté
        x0, y0, z0 = top_xy[0] + 0.3 * 8.9 / 9.5, top_xy[1] - 0.1, zt + 9.0
        up, lo = [], []
        for i in range(8):
            t = i / 7
            w = 1.2 * (1 - t * 0.85)
            xx = x0 + 0.1 + t * 4.2
            yy = y0 + math.sin(t * 5.2) * 0.45
            up.append(Vector((xx, yy, z0 + w * 0.5 + math.sin(t * 6) * 0.1)))
            lo.append(Vector((xx, yy, z0 - w * 0.5 + math.sin(t * 6) * 0.1 - (0.15 if i % 2 else 0))))
        for i in range(7):
            P["Accent"].poly([up[i], up[i + 1], lo[i + 1], lo[i]], True)
        for _ in range(5):
            a, d = rng.uniform(0, TAU), rng.uniform(5.8, 8.5)
            r = rng.uniform(0.5, 1.3)
            b = block(rng, r, r * 0.8, r * 0.7, 10, 0.3, 0.4)
            place(b, (math.cos(a) * d, math.sin(a) * d, 0), rng.uniform(0, TAU))
            snow_layer(b, P["Snow"], rng, 0.1, 0.5)
            b.commit(P["Rock"])
    scatter(P, rng, (0, 0), base * 1.0, base * 2.4, 6 if grand else 4, base * 0.2, ice=0.0, rockb=0.4)


def log_seg(P, rng, part, a, b, r, sides=6):
    a, b = Vector(a), Vector(b)
    n = max(2, int((b - a).length / 4) + 2)
    pts = [a.lerp(b, i / n) for i in range(n + 1)]
    radii = [r * rng.uniform(0.96, 1.05) for _ in pts]
    tube_solid(rng, pts, radii, sides, wob=0.03).commit(part)


def split_gaps(lo, hi, gaps):
    segs, cur = [], lo
    for g0, g1 in sorted(gaps):
        if g0 > cur:
            segs.append((cur, g0))
        cur = max(cur, g1)
    if cur < hi:
        segs.append((cur, hi))
    return segs


def cabane(P, rng, big):
    W, D = (10.0, 13.0) if not big else (12.0, 16.0)
    hw, hd = W / 2, D / 2
    rl, pitch = 0.62, 1.05
    nw = 7 if not big else 8
    zt = rl + (nw - 1) * pitch + rl
    th = math.radians(32)
    tn = math.tan(th)
    DOOR_H = 5.4
    win_y = [-hd * 0.45, hd * 0.4] if not big else [-hd * 0.5, 0.0, hd * 0.5]
    wood = P["Wood"]
    # murs en rondins à encoches : une assise = 4 rondins, une paire dépasse aux angles
    for i in range(nw):
        z = rl + i * pitch
        ex_x = 0.9 if i % 2 == 0 else -rl * 0.7
        ex_y = 0.9 if i % 2 == 1 else -rl * 0.7
        for sy in (-1, 1):
            segs = [(-(hw + ex_x), hw + ex_x)]
            if sy == -1 and z < DOOR_H:
                segs = split_gaps(-(hw + ex_x), hw + ex_x, [(-1.55, 1.55)])
            for a, b in segs:
                log_seg(P, rng, wood, (a, sy * hd, z), (b, sy * hd, z), rl * rng.uniform(0.97, 1.04))
        for sx in (-1, 1):
            gaps = [(wy - 1.25, wy + 1.25) for wy in win_y] if 2.9 < z < 5.2 else []
            for a, b in split_gaps(-(hd + ex_y), hd + ex_y, gaps):
                log_seg(P, rng, wood, (sx * hw, a, z), (sx * hw, b, z), rl * rng.uniform(0.97, 1.04))
    # pignons : rondins de plus en plus courts jusqu'au faîtage
    z_eave = zt - 0.3
    j = 0
    while True:
        z = rl + (nw + j) * pitch
        hl = (hw + 1.2) - (z + rl - z_eave) / tn
        if hl < 0.7:
            break
        for sy in (-1, 1):
            log_seg(P, rng, wood, (-hl, sy * hd, z), (hl, sy * hd, z), rl * rng.uniform(0.97, 1.03))
        j += 1
    z_r = z_eave + (hw + 1.2) * tn
    log_seg(P, rng, wood, (0, -(hd + 1.4), z_r + 0.1), (0, hd + 1.4, z_r + 0.1), 0.5, 7)
    for s in (-1, 1):
        for fx in (0.45, 0.8):
            log_seg(P, rng, wood, (s * hw * fx, -(hd + 1.5), z_eave + (hw + 1.2 - hw * fx) * tn - 0.35),
                    (s * hw * fx, hd + 1.5, z_eave + (hw + 1.2 - hw * fx) * tn - 0.35), 0.3, 6)
        log_seg(P, rng, wood, (s * (hw + 0.8), -(hd + 1.4), z_eave + 0.3), (s * (hw + 0.8), hd + 1.4, z_eave + 0.3), 0.36, 6)
    # toit : planches chevauchantes, neige, glaçons à l'égout
    m = 9
    Ls = (hw + 1.2) / math.cos(th)
    Ylen = hd + 1.1
    for s in (-1, 1):
        up = Vector((-s * math.cos(th), 0, math.sin(th)))
        nrm = Vector((s * math.sin(th), 0, math.cos(th)))
        eave = Vector((s * (hw + 1.2), 0, z_eave))
        for jr in range(m):
            u = (jr + 0.5) / m * Ls
            y = -Ylen
            while y < Ylen - 0.5:
                ln = min(rng.uniform(1.5, 2.6), Ylen - y)
                c = eave + up * u + nrm * (0.11 + 0.07 * (jr % 2)) + Vector((0, y + ln / 2, 0))
                obox(wood, c, Vector((0, 1, 0)), up, nrm, ln - 0.06, Ls / m * 1.13, 0.22)
                y += ln
        nu, ny = 7, 16
        pts = {}
        for iu in range(nu + 1):
            for iy in range(ny + 1):
                u, y = iu / nu * Ls, -Ylen + iy / ny * 2 * Ylen
                edge = min(iy, ny - iy) / (ny / 2)
                th_s = (0.18 + 0.55 * max(0, fbm(Vector((u * 0.4, y * 0.3, s)), Vector((3, 4, 5))) + 0.5)) * (0.35 + 0.65 * smooth(0, 0.35, edge))
                th_s *= (1.35 if iu == 0 else 1.0) * (1 + 0.5 * smooth(0.6, 1.0, iu / nu))
                pts[(iu, iy)] = eave + up * u + nrm * (0.3 + th_s) + Vector((0, y, 0))
        for iu in range(nu):
            for iy in range(ny):
                poly_out(P["Snow"], [pts[(iu, iy)], pts[(iu + 1, iy)], pts[(iu + 1, iy + 1)], pts[(iu, iy + 1)]], nrm)
        for _ in range(11):
            y = rng.uniform(-Ylen + 0.5, Ylen - 0.5)
            p = eave + Vector((s * 0.1, y, 0.0))
            ln = rng.uniform(0.7, 2.4)
            spike_into(P["Ice"], rng, p + Vector((0, 0, 0.2)), p + Vector((s * 0.08, 0, -ln)), rng.uniform(0.1, 0.2), 4)
    # porte
    dy = -hd + 0.1
    for k in range(5):
        c = (-1.1 + k * 0.55, dy, 2.7)
        obox(wood, c, Vector((1, 0, 0)), Vector((0, 1, 0)), Z, 0.5, 0.22, 5.1)
    for zz in (1.1, 4.3):
        abox(wood, (0, dy - 0.15, zz), (2.7, 0.14, 0.3))
        abox(P["Accent"], (-1.3, dy - 0.28, zz), (1.0, 0.1, 0.2))
    abox(P["Accent"], (0.85, dy - 0.2, 2.6), (0.18, 0.14, 0.18))
    for sx in (-1, 1):
        abox(wood, (sx * 1.75, -hd - 0.12, 2.8), (0.32, 0.6, 5.6))
    abox(wood, (0, -hd - 0.12, 5.7), (3.8, 0.6, 0.38))
    st = slab_hull(rng, 1.9, 1.0, 0.35, 10, 0.1)
    place(st, (0, -hd - 1.3, 0), 0.05)
    st.ground()
    snow_layer(st, P["Snow"], rng, 0.1, 0.5)
    st.commit(P["Rock"])
    # fenêtres : cadre, vitre chaude (Glow), croisillon, volets, ferrures
    for sx in (-1, 1):
        for wy in win_y:
            x = sx * (hw - 0.05)
            abox(P["Glow"], (x, wy, 4.05), (0.06, 2.0, 1.75))
            abox(wood, (sx * (hw + 0.06), wy, 4.05), (0.14, 0.12, 1.9))
            abox(wood, (sx * (hw + 0.06), wy, 4.05), (0.14, 2.15, 0.12))
            for zz in (3.1, 5.0):
                abox(wood, (sx * (hw + 0.05), wy, zz), (0.3, 2.7, 0.2))
            for sy in (-1, 1):
                abox(wood, (sx * (hw + 0.05), wy + sy * 1.3, 4.05), (0.28, 0.16, 2.1))
                rz = math.radians(70) * sy * sx
                abox(wood, (sx * (hw + 0.55), wy + sy * (1.3 + 0.55), 4.05), (0.14, 1.15, 2.0), rotz=rz)
                abox(P["Accent"], (sx * (hw + 0.2), wy + sy * 1.3, 4.9), (0.34, 0.18, 0.1))
    # fondations, cheminée, détails
    perim = [(-hw, -hd, 1, 0, W), (-hw, hd, 1, 0, W), (-hw, -hd, 0, 1, D), (hw, -hd, 0, 1, D)]
    for x, y, ux, uy, ln in perim:
        n = int(ln / 2.2)
        for k in range(n + 1):
            b = cleaved_block(rng, rng.uniform(0.9, 1.45), rng.uniform(0.8, 1.2), rng.uniform(0.5, 0.9), 12, 1)
            place(b, (x + ux * ln * k / n, y + uy * ln * k / n, -0.15), rng.uniform(0, TAU))
            if rng.random() < 0.6:
                snow_layer(b, P["Snow"], rng, 0.07, 0.55)
            b.commit(P["Rock"])
    cx, cy = 0.0, hd + 1.9
    ztop = z_r + 1.8
    nb = 9
    for i in range(nb):
        t = i / (nb - 1)
        zz = ztop * t
        for ox, oy in ((-0.6, -0.5), (0.6, 0.5)) if i < nb - 2 else ((0, 0),):
            b = cleaved_block(rng, 1.15 - 0.28 * t, 1.05 - 0.25 * t, ztop / nb * 0.7, 12, 1)
            place(b, (cx + ox * (1 - t * 0.5) + rng.gauss(0, 0.08), cy + oy * (1 - t * 0.5), zz), rng.uniform(0, TAU))
            if i == nb - 1:
                snow_layer(b, P["Snow"], rng, 0.12, 0.5)
            b.commit(P["Rock"])
    abox(P["Accent"], (cx, cy, ztop + 0.55), (0.9, 0.9, 0.1))
    # lanterne
    abox(P["Glow"], (2.15, -hd - 0.5, 4.6), (0.38, 0.38, 0.5))
    abox(P["Accent"], (2.15, -hd - 0.5, 4.88), (0.5, 0.5, 0.08))
    abox(P["Accent"], (2.15, -hd - 0.5, 4.32), (0.5, 0.5, 0.08))
    abox(wood, (2.15, -hd - 0.1, 4.95), (0.14, 0.9, 0.14))
    # souche et hache
    tube_solid(rng, [(-hw - 1.8, -hd - 1.5, -0.1), (-hw - 1.8, -hd - 1.5, 1.15)], [0.95, 0.85], 9, wob=0.05).commit(wood)
    tube_solid(rng, [(-hw - 1.8, -hd - 1.5, 1.14), (-hw - 1.8, -hd - 1.5, 1.2)], [0.8, 0.8], 9).commit(P["Snow"])
    abox(wood, (-hw - 1.5, -hd - 1.5, 1.7), (0.1, 0.1, 1.1), 0.3)
    abox(P["Accent"], (-hw - 1.55, -hd - 1.5, 2.1), (0.5, 0.12, 0.38), 0.3)
    # tas de bois
    for row in range(4):
        for k in range(6 - row):
            y = -hd + 1.3 + 0.7 * k + 0.35 * row
            tube_solid(rng, [(-hw - 2.6, y, 0.36 + row * 0.62), (-hw - 0.5, y, 0.36 + row * 0.62)], 0.34, 6, wob=0.04).commit(wood)
    sn = cleaved_block(rng, 1.2, 2.2, 0.35, 10, 0, 0.1, 0.5)
    place(sn, (-hw - 1.6, -hd + 3.0, 2.8))
    sn.commit(P["Snow"])
    if big:
        for k in range(5):
            abox(wood, (-3 + k * 1.5, -hd - 2.0, 0.7), (1.4, 3.6, 0.2))
        for k in range(3):
            abox(wood, (-3 + k * 3, -hd - 3.6, 0.2), (7.0, 0.5, 0.2))
        for sx in (-1, 1):
            tube_solid(rng, [(sx * 3.2, -hd - 3.4, 0), (sx * 3.2, -hd - 3.4, 6.8)], [0.4, 0.34], 6, wob=0.04).commit(wood)
            tube_solid(rng, [(sx * 3.2, -hd - 3.2, 5.6), (sx * 1.8, -hd - 0.4, 6.7)], 0.2, 5).commit(wood)
        tube_solid(rng, [(-3.8, -hd - 3.4, 6.8), (3.8, -hd - 3.4, 6.8)], 0.42, 6, wob=0.04).commit(wood)
        sn2 = cleaved_block(rng, 3.8, 0.7, 0.35, 10, 0, 0.1, 0.5)
        place(sn2, (0, -hd - 3.4, 7.15))
        sn2.commit(P["Snow"])
        for sx in (-1, 1):
            for dxr in (-1, 1):
                tube_solid(rng, [(sx * 6.5 + dxr * 1.4, hd * 0.2 - 4, 0), (sx * 6.5 + dxr * 0.3, hd * 0.2 - 4, 5.2)], 0.17, 5).commit(wood)
        tube_solid(rng, [(-7.8, hd * 0.2 - 4, 5.0), (-5.2, hd * 0.2 - 4, 5.0)], 0.16, 5).commit(wood)
        for k in range(3):
            x = -7.3 + k * 0.9
            pts = [Vector((x, hd * 0.2 - 4, 5.0)), Vector((x + 0.45, hd * 0.2 - 4, 5.0)), Vector((x + 0.7, hd * 0.2 - 4, 3.6)),
                   Vector((x + 0.5, hd * 0.2 - 4, 2.4)), Vector((x + 0.2, hd * 0.2 - 4, 2.0)), Vector((x - 0.15, hd * 0.2 - 4, 2.7)), Vector((x - 0.1, hd * 0.2 - 4, 3.9))]
            P["Accent"].poly(pts, True)


def rope_pts(a, b, sag, n=12):
    a, b = Vector(a), Vector(b)
    return [a.lerp(b, i / n) - Z * (sag * 4 * (i / n) * (1 - i / n)) for i in range(n + 1)]


def lift_all(P, dz=None):
    lo, _ = bbox_of(P)
    d = -lo.z if dz is None else dz
    for p in P.values():
        for v in p.bm.verts:
            v.co.z += d


def pont_module(P, rng):
    Lm, Wd, npl = 16.0, 5.6, 16
    pitch = Lm / npl
    for i in range(npl):
        y = -Lm / 2 + (i + 0.5) * pitch
        w = Wd * rng.uniform(0.96, 1.0)
        abox(P["Wood"], (rng.uniform(-0.05, 0.05), y, -0.12 + rng.uniform(-0.03, 0.02)), (w, pitch * rng.uniform(0.82, 0.9), 0.24), rng.gauss(0, 0.02))
        for sx in (-1, 1):
            for dy in (-0.25, 0.25):
                nx_, ny_ = sx * (w / 2 - 0.45), y + dy
                spike_into(P["Accent"], rng, (nx_, ny_, 0.1), (nx_, ny_, 0.2), 0.07, 3)
        if rng.random() < 0.4:
            sw = rng.uniform(1.2, 3.0)
            sn = cleaved_block(rng, sw, pitch * 0.45, 0.07, 8, 0, 0.1, 0.5)
            place(sn, (rng.uniform(-1.8, 1.8), y, 0.11), rng.gauss(0, 0.1))
            sn.commit(P["Snow"])
    for sx in (-1, 1):
        tube_solid(rng, [(sx * 1.9, -Lm / 2 - 0.1, -0.6), (sx * 1.9, Lm / 2 + 0.1, -0.6)], 0.3, 6, wob=0.03).commit(P["Wood"])
        for sy in (-1, 1):
            x, y = sx * (Wd / 2 + 0.15), sy * (Lm / 2 - 0.3)
            tube_solid(rng, [(x, y, -0.9), (x, y, 3.6)], [0.3, 0.26], 7, wob=0.04).commit(P["Wood"])
            cap = cleaved_block(rng, 0.42, 0.42, 0.18, 9, 0, 0.1, 0.5)
            place(cap, (x, y, 3.55))
            cap.commit(P["Snow"])
            tube_solid(rng, [(x, y, 1.9), (x, y, 2.1)], 0.37, 7).commit(P["Accent"])
        top = rope_pts((sx * (Wd / 2 + 0.15), -Lm / 2 + 0.3, 3.4), (sx * (Wd / 2 + 0.15), Lm / 2 - 0.3, 3.4), 0.9, 16)
        tube_solid(rng, top, 0.14, 5, wob=0.05).commit(P["Accent"])
        mid = rope_pts((sx * (Wd / 2 + 0.15), -Lm / 2 + 0.3, 1.7), (sx * (Wd / 2 + 0.15), Lm / 2 - 0.3, 1.7), 0.5, 14)
        tube_solid(rng, mid, 0.1, 4, wob=0.05).commit(P["Accent"])
        for k in range(1, 8):
            t = (k * 2 * pitch - Lm / 2 + 0.3) / (Lm - 0.6) + 0.5 * 0
            y = -Lm / 2 + k * 2 * pitch - pitch * 0.5 + 0.5 * pitch
            tt = (y + Lm / 2 - 0.3) / (Lm - 0.6)
            if not 0.04 < tt < 0.96:
                continue
            zt = 3.4 - 0.9 * 4 * tt * (1 - tt)
            tube_solid(rng, [(sx * (Wd / 2 + 0.15), y, 0.1), (sx * (Wd / 2 + 0.15), y, zt)], 0.055, 4).commit(P["Accent"])
            if rng.random() < 0.6:
                spike_into(P["Ice"], rng, (sx * (Wd / 2 + 0.15), y + 0.15, zt - 0.05), (sx * (Wd / 2 + 0.15), y + 0.15, zt - rng.uniform(0.5, 1.4)), 0.07, 4)
        cab = rope_pts((sx * 2.4, -Lm / 2, -0.7), (sx * 2.4, Lm / 2, -0.7), 2.0, 14)
        tube_solid(rng, cab, 0.2, 5, wob=0.04).commit(P["Accent"])
        for k in range(1, 7):
            tt = k / 7
            p = Vector(cab[int(tt * 14)])
            tube_solid(rng, [(sx * 1.9, p.y, -0.6), (sx * 2.4, p.y, p.z)], 0.05, 4).commit(P["Accent"])


def pont_poteau(P, rng):
    for i in range(8):
        a = i / 8 * TAU + rng.uniform(-0.2, 0.2)
        b = cleaved_block(rng, rng.uniform(1.6, 2.4), rng.uniform(1.4, 2.1), rng.uniform(1.0, 1.7), 14, 2)
        place(b, (math.cos(a) * 3.6 * (1 if i % 2 else 1.25), math.sin(a) * 2.4, 0), rng.uniform(0, TAU))
        snow_layer(b, P["Snow"], rng, 0.12, 0.5)
        b.commit(P["RockB" if i % 3 == 0 else "Rock"])
    for sx in (-1, 1):
        tube_solid(rng, [(sx * 3.0, 0, -0.4), (sx * 2.6, 0, 6.0), (sx * 2.1, 0, 13.0)], [0.85, 0.65, 0.5], 8, wob=0.05, tip=True).commit(P["Wood"])
        for zz in (4.5, 9.5, 12.4):
            x = sx * (3.0 - 0.9 * zz / 13)
            ring = [(x + math.cos(a) * 0.82, math.sin(a) * 0.82, zz + a * 0.05) for a in [i / 12 * TAU * 1.12 for i in range(13)]]
            tube_solid(rng, ring, 0.1, 4).commit(P["Accent"])
    for zz in (4.5, 9.5):
        tube_solid(rng, [(-3.5 + 0.9 * zz / 13, 0.1, zz), (3.5 - 0.9 * zz / 13, 0.1, zz)], 0.38, 6, wob=0.04).commit(P["Wood"])
    tube_solid(rng, [(-2.9, -0.2, 4.5), (2.4, -0.2, 9.5)], 0.26, 5).commit(P["Wood"])
    tube_solid(rng, [(2.9, -0.2, 4.5), (-2.4, -0.2, 9.5)], 0.26, 5).commit(P["Wood"])
    for k in range(10):
        zz = 1.2 + k * 1.1
        x = 3.0 - 0.9 * zz / 13 - 0.4
        tube_solid(rng, [(-x, 0.35, zz), (x, 0.35, zz)], 0.12, 4).commit(P["Wood"])
    abox(P["Wood"], (0, 0, 13.2), (6.0, 0.9, 0.55))
    for sx in (-1, 1):
        for sy in (-1, 1):
            tube_solid(rng, rope_pts((sx * 2.1, 0, 13.0), (sx * 2.4, sy * 15, 0.4), 1.2, 16), 0.2, 5, wob=0.04).commit(P["Accent"])
            for k in range(3):
                tube_solid(rng, [(sx * 2.2, sy * 0.8 * (k + 1), 12.9 - 0.25 * k), (sx * 2.5, sy * 0.8 * (k + 1), 12.4 - 0.25 * k)], 0.09, 4).commit(P["Accent"])
    for zz in (4.5, 9.5):
        sn = cleaved_block(rng, 3.4, 0.55, 0.3, 10, 0, 0.1, 0.5)
        place(sn, (0, 0.1, zz + 0.4))
        sn.commit(P["Snow"])
    for sx in (-1, 1):
        cap = cleaved_block(rng, 0.8, 0.8, 0.4, 9, 0, 0.1, 0.5)
        place(cap, (sx * 2.1, 0, 12.9))
        cap.commit(P["Snow"])
    for _ in range(9):
        zz = rng.choice((4.5, 9.5))
        x = rng.uniform(-2.8, 2.8)
        spike_into(P["Ice"], rng, (x, 0.1, zz - 0.3), (x, 0.1, zz - 0.3 - rng.uniform(0.6, 1.8)), 0.12, 4)
    scatter(P, rng, (0, 0), 4, 7, 6, 1.0, ice=0.2)


def pont_ancrage(P, rng):
    for i in range(7):
        a = rng.uniform(math.radians(40), math.radians(140))
        b = cleaved_block(rng, rng.uniform(2.4, 3.6), rng.uniform(2.2, 3.2), rng.uniform(1.8, 3.0), 16, 2)
        place(b, (math.cos(a) * rng.uniform(1, 6) + 0, 3.5 + math.sin(a) * 4, 0), rng.uniform(0, TAU))
        snow_layer(b, P["Snow"], rng, 0.2, 0.5)
        b.commit(P["RockB" if i % 3 == 0 else "Rock"])
    tube_solid(rng, [(-4.6, 2.2, 3.6), (4.6, 2.2, 3.6)], 0.62, 7, wob=0.04).commit(P["Wood"])
    for sx in (-1, 1):
        tube_solid(rng, [(sx * 3.4, 2.2, 0), (sx * 3.4, 2.2, 4.0)], [0.5, 0.42], 7, wob=0.04).commit(P["Wood"])
        pts = [(sx * (2.4 + 0.5 * math.cos(k * 0.9)) * 0.0 + sx * 3.4 + math.cos(k * 0.8) * 0.0, 2.2 + math.cos(k * 0.9) * 0.6, 3.6 - 3.3 * k / 22 + math.sin(k * 0.9) * 0.6)
               for k in range(22)]
        tube_solid(rng, pts, 0.14, 4).commit(P["Accent"])
    for k in range(6):
        abox(P["Wood"], (0, -3.2 - k * 0.95, 0.15 + (5 - k) * 0.0 + max(0, 5 - k) * 0.04), (5.6, 0.82, 0.22), rng.gauss(0, 0.02))
    for sx in (-1, 1):
        tube_solid(rng, [(sx * 2.9, -8.0, 0), (sx * 2.9, -8.0, 3.6)], [0.3, 0.26], 7, wob=0.04).commit(P["Wood"])
        tube_solid(rng, rope_pts((sx * 3.4, 2.2, 3.7), (sx * 2.9, -8.0, 3.4), 0.7, 14), 0.14, 5).commit(P["Accent"])
    for k in range(6):
        a = rng.uniform(-0.4, 0.4)
        tube_solid(rng, [(-3.5 + k * 1.4, -11.2 + rng.uniform(-0.3, 0.3), -0.3), (-3.5 + k * 1.4 + a, -11.2 + 0.9, 1.2)], 0.22, 5, tip=True).commit(P["Wood"])
    for k in range(4):
        ring = [(math.cos(a) * 1.5, -13.5 + math.sin(a) * 1.5, 0.18 + k * 0.22) for a in [i / 14 * TAU for i in range(15)]]
        tube_solid(rng, ring, 0.2, 5).commit(P["Accent"])
    for _ in range(5):
        a, d = rng.uniform(0, TAU), rng.uniform(9, 14)
        b = block(rng, 0.9, 0.7, 0.6, 9, 0.3, 0.4)
        place(b, (math.cos(a) * d, math.sin(a) * d - 3, 0), rng.uniform(0, TAU))
        snow_layer(b, P["Snow"], rng, 0.08, 0.5)
        b.commit(P["Rock"])
    for _ in range(8):
        x = rng.uniform(-4.4, 4.4)
        spike_into(P["Ice"], rng, (x, 2.2, 3.0), (x, 2.2, 3.0 - rng.uniform(0.5, 1.5)), 0.12, 4)
    scatter(P, rng, (0, -3), 7, 12, 5, 1.0, ice=0.25)


# ==============================================================================================
# MODÈLES : os géants, congères
# ==============================================================================================


def vertebra(P, rng, c, r, ln, tilt=(0.0, 0.0), rotz=0.0, spine=1.0, buried=0.0):
    """Vertèbre géante : corps à bourrelets, apophyse épineuse, deux apophyses transverses, canal sombre."""
    s = Solid()
    sides = 9
    rings = []
    for t, k in ((0, 0.86), (0.12, 1.0), (0.5, 0.84), (0.88, 1.0), (1.0, 0.86)):
        rings.append([Vector((math.cos(i / sides * TAU) * r * k * rng.uniform(0.95, 1.05), t * ln - ln / 2,
                              math.sin(i / sides * TAU) * r * k * 0.82 * rng.uniform(0.95, 1.05))) for i in range(sides)])
    s.loft(rings, cap0=True, cap1=True)
    s.fix()
    place(s, c, rotz, tilt)
    snow_layer(s, P["Snow"], rng, 0.1, 0.8)
    s.commit(P["Rock"])
    parts = []
    sp = hull([Vector((-0.35 * r * 0.35, -ln * 0.4, 0)), Vector((0.35 * r * 0.35, -ln * 0.4, 0)), Vector((-0.2 * r * 0.35, ln * 0.3, 0)),
               Vector((0.2 * r * 0.35, ln * 0.3, 0)), Vector((-0.2 * r * 0.35, -ln * 0.1, r * 1.9 * spine)), Vector((0.2 * r * 0.35, -ln * 0.1, r * 1.9 * spine)),
               Vector((0, ln * 0.2, r * 1.7 * spine)), Vector((0, -ln * 0.35, r * 1.2 * spine))])
    if sp:
        place(sp, (0, 0, r * 0.55))
        parts.append(sp)
    for sg in (-1, 1):
        w = hull([Vector((sg * r * 0.6, -ln * 0.3, -r * 0.1)), Vector((sg * r * 0.6, ln * 0.3, -r * 0.1)), Vector((sg * r * 1.9, -ln * 0.15, r * 0.1)),
                  Vector((sg * r * 1.9, ln * 0.15, r * 0.1)), Vector((sg * r * 0.6, 0, r * 0.35)), Vector((sg * r * 2.1, 0, r * 0.28))])
        if w:
            parts.append(w)
    for pp in parts:
        place(pp, c, rotz, tilt)
        pp.commit(P["RockB"])
    cn = Solid()
    cn.loft([[Vector((math.cos(i / 8 * TAU) * r * 0.34, -ln / 2 - 0.05, r * 0.5 + math.sin(i / 8 * TAU) * r * 0.26)) for i in range(8)],
             [Vector((math.cos(i / 8 * TAU) * r * 0.34, -ln / 2 + 0.05, r * 0.5 + math.sin(i / 8 * TAU) * r * 0.26)) for i in range(8)]], cap0=True, cap1=True)
    cn.fix()
    place(cn, c, rotz, tilt)
    cn.commit(P["Accent"])


def os_cotes(P, rng):
    """Cage thoracique géante : 7 paires de côtes arquées, têtes articulaires, vertèbres à demi enterrées, extrémités brisées."""
    n, sp = 7, 3.5
    for i in range(n):
        y = (i - (n - 1) / 2) * sp
        size = 0.55 + 0.45 * math.sin(math.pi * (i + 0.7) / (n + 0.4))
        Wr, Hr = 11.5 * size, 15.5 * size
        for sg in (-1, 1):
            broke = rng.random() < 0.25
            gmax = rng.uniform(0.85, 1.15) if broke else rng.uniform(1.4, 1.5)
            m = 15
            pts, radii = [], []
            for k in range(m + 1):
                g = gmax * k / m
                t = k / m
                pts.append((sg * Wr * math.cos(g), y + 1.6 * t * t * sg * 0.5 + 0.6 * math.sin(t * 5 + i), Hr * math.sin(g)))
                radii.append((1.0 * size + 0.15) * (1 - 0.68 * t) * (1 + 0.1 * math.sin(t * 17 + sg)))
            rib = tube_solid(rng, pts, radii, 7, wob=0.05, tip=not broke)
            snow_layer(rib, P["Snow"], rng, 0.1, 0.75)
            rib.commit(P["Rock"])
            head = block(rng, 1.4 * size + 0.4, 1.2 * size + 0.4, 1.1 * size + 0.3, 12, 0.2, 0.5)
            place(head, (sg * Wr, y, 0), rng.uniform(0, TAU))
            head.commit(P["RockB"])
            if broke:
                e = Vector(pts[-1])
                tan = (Vector(pts[-1]) - Vector(pts[-2])).normalized()
                tube_solid(rng, [e + tan * 0.03, e + tan * 0.1], radii[-1] * 0.62, 7).commit(P["Accent"])
        if i % 2 == 0:
            vertebra(P, rng, (0, y, 0.2), 1.9 * size + 0.6, 2.6, (rng.uniform(-0.1, 0.1), 0), rng.uniform(-0.2, 0.2), 1.3)
    scatter(P, rng, (0, 0), 3, 15, 10, 1.5, ice=0.0, rockb=0.5)


def os_crane(P, rng):
    """Crâne colossal d'une bête de la toundra : crête sagittale, orbites et narine sombres, défenses annelées, mâchoire dentée."""
    m, ln = 14, 25.0
    z0 = 2.3
    wt = [(0.0, 4.6), (0.15, 5.6), (0.35, 5.2), (0.6, 3.5), (0.8, 2.7), (1.0, 2.2)]
    ht = [(0.0, 5.6), (0.15, 6.8), (0.35, 6.0), (0.6, 4.4), (0.8, 3.4), (1.0, 3.0)]

    def lerp_tab(tab, s):
        for (a, va), (b, vb) in zip(tab, tab[1:]):
            if a <= s <= b:
                return va + (vb - va) * (s - a) / (b - a)
        return tab[-1][1]

    sk = Solid()
    rings = []
    ph = [rng.uniform(0.95, 1.05) for _ in range(12)]
    for i in range(m):
        s = i / (m - 1)
        y = -ln / 2 + ln * s
        w, h = lerp_tab(wt, s), lerp_tab(ht, s)
        ring = []
        for k in range(12):
            a = k / 12 * TAU
            x = math.cos(a) * w * ph[k] * rng.uniform(0.97, 1.03)
            zz = z0 + h / 2 + math.sin(a) * h / 2 * rng.uniform(0.97, 1.03)
            if k == 3:
                zz += 1.3 * (1 - s) ** 1.2 + 0.2
            ring.append(Vector((x, y, zz)))
        rings.append(ring)
    sk.loft(rings, cap0=True, cap1=True)
    sk.fix()
    snow_layer(sk, P["Snow"], rng, 0.18, 0.8)
    cracks(sk, P["Accent"], rng, 14, 3.0, 0.08)
    sk.commit(P["Rock"])
    for sg in (-1, 1):
        s_e = 0.4
        w, h = lerp_tab(wt, s_e), lerp_tab(ht, s_e)
        ey = -ln / 2 + ln * s_e
        sock = hull(blob_pts(rng, 14, 1.1, 1.7, 1.5, 0.1, 0.0, False))
        place(sock, (sg * w * 0.9, ey, z0 + h * 0.62), 0.0)
        sock.commit(P["Accent"])
        brow = hull(blob_pts(rng, 12, 0.9, 2.2, 0.7, 0.12, 0.0, False))
        place(brow, (sg * w * 0.86, ey, z0 + h * 0.62 + 1.55), 0.0, (0, sg * 0.25))
        brow.commit(P["RockB"])
    wn, hn = lerp_tab(wt, 1.0), lerp_tab(ht, 1.0)
    nas = hull(blob_pts(rng, 12, 1.0, 0.8, 0.9, 0.12, 0.0, False))
    place(nas, (0, ln / 2 - 0.1, z0 + hn * 0.55))
    nas.commit(P["Accent"])
    for sg in (-1, 1):
        sy = -ln / 2 + ln * 0.78
        pts, radii = [], []
        for k in range(17):
            t = k / 16
            pts.append((sg * (wn + 0.5 + 3.4 * math.sin(t * 1.5)), sy + 10.5 * math.sin(t * 1.55) * 0.9, z0 + 1.2 - 3.0 * math.sin(t * 2.6) + 8.0 * t ** 2.2))
            radii.append(1.35 * (1 - 0.9 * t ** 0.9) * (1 + 0.07 * math.sin(t * 48)))
        tu = tube_solid(rng, pts, radii, 8, wob=0.03, tip=True)
        snow_layer(tu, P["Snow"], rng, 0.12, 0.62)
        tu.commit(P["RockB"])
    for sg in (-1, 1):
        pts = [(sg * 4.4, -ln / 2 + 3.5, 1.15), (sg * 3.7, -ln / 2 + 9, 1.05), (sg * 2.5, ln / 2 - 5, 1.0), (sg * 1.3, ln / 2 - 0.6, 1.05)]
        smooth_pts = []
        for i in range(len(pts) - 1):
            for k in range(4):
                smooth_pts.append(Vector(pts[i]).lerp(Vector(pts[i + 1]), k / 4))
        smooth_pts.append(Vector(pts[-1]))
        tube_solid(rng, smooth_pts, 0.95, 7, wob=0.04).commit(P["Rock"])
        for k in range(6):
            t = 0.12 + k * 0.15
            idx = int(t * (len(smooth_pts) - 1))
            p = smooth_pts[idx]
            spike_into(P["RockB"], rng, p + Vector((0, 0, 0.5)), p + Vector((0, 0, 0.5 + rng.uniform(1.4, 2.1))), 0.34, 4)
    tube_solid(rng, [(-1.3, ln / 2 - 0.5, 1.05), (1.3, ln / 2 - 0.5, 1.05)], 0.8, 7).commit(P["Rock"])
    scatter(P, rng, (0, 0), 8, 16, 8, 1.4, ice=0.0, rockb=0.5)


def os_vertebres(P, rng):
    """Colonne vertébrale couchée (8 vertèbres décroissantes à demi enterrées) et fémur géant à têtes articulaires."""
    n = 8
    y = -14.0
    for i in range(n):
        t = i / (n - 1)
        r = 3.3 * (1 - 0.45 * t)
        ln = 2.8 * (1 - 0.3 * t)
        x = math.sin(t * 3.0) * 2.4
        vertebra(P, rng, (x, y, r * 0.55), r, ln, (math.radians(rng.uniform(-8, 8)), math.radians(rng.uniform(-8, 8))), math.sin(t * 3.0) * 0.35, 1.0)
        y += ln + 0.45 + 0.2 * (1 - t)
    for k in range(2):
        pts = [(9.5 + k * 2.2, -9 + k * 3, 1.5), (10.0 + k * 2.2, -3 + k * 3, 1.3), (10.4 + k * 2.2, 3 + k * 3, 1.5), (10.8 + k * 2.2, 8 + k * 3, 1.7)]
        if k == 0:
            sm = [Vector(pts[0]).lerp(Vector(pts[1]), i / 3) for i in range(3)] + [Vector(pts[1]).lerp(Vector(pts[2]), i / 3) for i in range(3)] + [Vector(pts[2]).lerp(Vector(pts[3]), i / 3) for i in range(4)]
            radii = [1.35 - 0.25 * math.sin(i / 9 * math.pi) * 0.0 - 0.45 * math.sin(i / 9 * math.pi) for i in range(10)]
            fem = tube_solid(rng, sm, [max(0.8, r) for r in radii], 8, wob=0.04)
            snow_layer(fem, P["Snow"], rng, 0.16, 0.5)
            fem.commit(P["Rock"])
            for end, sgn in ((sm[0], -1), (sm[-1], 1)):
                for off in (0.0, 0.9):
                    hd_ = block(rng, 1.8, 1.7, 1.7, 14, 0.12, 0.5)
                    place(hd_, (end.x + off * 0.5, end.y + sgn * 0.8, 0.0), rng.uniform(0, TAU))
                    hd_.commit(P["RockB"])
            tube_solid(rng, [sm[-1] + Vector((0, 1.0, 0)), sm[-1] + Vector((0, 1.06, 0))], 0.8, 7).commit(P["Accent"])
    scatter(P, rng, (0, 0), 6, 16, 9, 1.3, ice=0.0, rockb=0.5)


def congere(P, rng, variant):
    """Congère sculptée par le vent : crête asymétrique, vaguelettes de sastrugi, croûte de glace, pierres affleurantes."""
    off = Vector((rng.uniform(0, 50), rng.uniform(0, 50), rng.uniform(0, 50)))
    if variant == "a":
        W, L, cell, Hm = 20.0, 34.0, 0.9, 5.2

        def hz(x, y):
            u, v = x / (W / 2), y / (L / 2)
            if abs(u) >= 1 or abs(v) >= 1:
                return 0.0
            cr = -0.25 + 0.1 * math.sin(v * 3.0)
            prof = max(0.0, 1 - ((u - cr) / (1 - cr)) ** 2) ** 0.9 if u > cr else max(0.0, 1 - ((u - cr) / (1 + cr)) ** 2) ** 0.6
            h = Hm * prof * max(0.0, 1 - v * v) ** 0.9 * (0.85 + 0.3 * fbm(Vector((x * 0.08, y * 0.08, 0)), off))
            rip = 0.14 * math.sin(y * 2.9 + x * 0.9 + 4 * fbm(Vector((x * 0.1, y * 0.1, 1)), off)) * smooth(0, 0.6, h)
            return max(0.0, h + rip)
    else:
        W, L, cell, Hm = 26.0, 24.0, 0.9, 5.6

        def hz(x, y):
            if abs(x) > W / 2 - 0.01 or abs(y) > L / 2 - 0.01:
                return 0.0
            rr = math.hypot(x / 11.0, (y - 1.0) / 9.0)
            wake = smooth(-0.5, 0.35, (y - 1.0) / 9.0)
            h = Hm * math.exp(-((rr - 0.74) / 0.3) ** 2) * (0.3 + 0.7 * wake) * (1 + 0.5 * max(0.0, (y - 1.0) / 9.0))
            h *= (1 - (abs(x) / (W / 2)) ** 3) * (1 - (abs(y) / (L / 2)) ** 3) * (0.88 + 0.25 * fbm(Vector((x * 0.09, y * 0.09, 0)), off))
            rip = 0.12 * math.sin(math.atan2(y - 1, x) * 7 + rr * 9) * smooth(0, 0.5, h)
            return max(0.0, h + rip)

    nx, ny = int(W / cell), int(L / cell)
    dx, dy = W / nx, L / ny
    x0, y0 = -W / 2, -L / 2
    zs = [[hz(x0 + i * dx, y0 + j * dy) for j in range(ny + 1)] for i in range(nx + 1)]

    def classify(t, i, j):
        c = (t[0] + t[1] + t[2]) / 3
        if max(v.z for v in t) < 0.02:
            return None
        if tri_nz(t) > 0.9 and fbm(Vector((c.x * 0.12, c.y * 0.12, 5)), off) > 0.2:
            return P["Ice"]
        return P["Snow"]

    hf_emit(zs, x0, y0, dx, dy, classify)
    if variant == "b":
        b = cleaved_block(rng, 4.6, 4.0, 5.0, 22, 3, 0.18, 0.5)
        place(b, (0, 1.0, -0.4), 0.3)
        snow_layer(b, P["Snow"], rng, 0.3, 0.5)
        snow_patches(b, P["Snow"], rng, 0.2, 0.35)
        b.commit(P["Rock"])
        for _ in range(4):
            a = rng.uniform(0, TAU)
            s = block(rng, 1.3, 1.1, 1.0, 11, 0.28, 0.4)
            place(s, (math.cos(a) * 6.5, 1 + math.sin(a) * 5.5, -0.2), rng.uniform(0, TAU))
            s.commit(P["RockB"])
    for _ in range(5):
        x, y = rng.uniform(-W * 0.35, W * 0.35), rng.uniform(-L * 0.35, L * 0.35)
        z = hz(x, y)
        if z < 1.0:
            continue
        r = rng.uniform(0.6, 1.3)
        s = block(rng, r, r * 0.8, r * 0.7, 10, 0.3, 0.3)
        place(s, (x, y, z - r * 0.55), rng.uniform(0, TAU))
        s.commit(P["RockB" if rng.random() < 0.4 else "Rock"])
    for _ in range(10):
        x, y = rng.uniform(-W * 0.3, W * 0.3), rng.uniform(-L * 0.35, L * 0.35)
        z = hz(x, y)
        if z < 1.4:
            continue
        sh = hull([Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.8, 0.8), 0)), Vector((0.1, 0.9, 0.2)), Vector((-0.15, -0.9, 0.2)),
                   Vector((0.1, 0.2, rng.uniform(0.9, 1.6))), Vector((0.2, -0.3, 0)), Vector((-0.2, 0.5, 0))])
        if sh:
            place(sh, (x, y, z - 0.15), rng.uniform(0, TAU), (rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3)))
            sh.commit(P["Ice"])


# ----------------------------------------------------------------------------------------------
# Enregistrement (suite)
# ----------------------------------------------------------------------------------------------
BOIS_CF = {"Ice": (232, 232, 226), "Accent": (214, 160, 150), "Rock": (150, 128, 108)}
OS = {"Rock": (226, 218, 196), "RockB": (188, 176, 150), "Accent": (46, 38, 34), "Snow": (240, 246, 250)}
BIOMES_FROID = ["glacier", "hauts_pics_enneiges", "foret_givree", "toundra", "taiga"]
reg("givre_amas_a", lambda P, r: givre(P, r, "a"), ["foret_givree", "taiga", "toundra", "glacier", "hauts_pics_enneiges"], "Rosace basse de cristaux de givre lumineux (Glow) sur germe rocheux, 18 prismes couchés et 5 dressés.")
reg("givre_amas_b", lambda P, r: givre(P, r, "b"), ["foret_givree", "taiga", "toundra", "glacier"], "Gerbe haute de givre lumineux, jusqu'à 18 studs.")
reg("cristal_grotte_prisme", lambda P, r: grotte(P, r, "prisme"), ["grottes_cristallines"], "Famille prisme : colonne centrale de 33 studs, satellites, petits cristaux, coeurs Glow visibles par la glace translucide.",
    {"Ice": (150, 150, 240), "Glow": (120, 230, 255), "Accent": (70, 60, 150)})
reg("cristal_grotte_aiguille", lambda P, r: grotte(P, r, "aiguille"), ["grottes_cristallines"], "Famille aiguille : 22 aiguilles fines de 16 à 38 studs en éventail.",
    {"Ice": (150, 150, 240), "Glow": (120, 230, 255), "Accent": (70, 60, 150)})
reg("cristal_grotte_gerbe", lambda P, r: grotte(P, r, "gerbe"), ["grottes_cristallines"], "Famille gerbe : 28 cristaux rayonnant d'une géode.",
    {"Ice": (150, 150, 240), "Glow": (120, 230, 255), "Accent": (70, 60, 150)})
reg("cristal_grotte_trapu", lambda P, r: grotte(P, r, "trapu"), ["grottes_cristallines"], "Famille trapue : gros prismes à pointe courte, bandes de croissance, deux cristaux couchés.",
    {"Ice": (150, 150, 240), "Glow": (120, 230, 255), "Accent": (70, 60, 150)})
reg("sel_cubes", lambda P, r: sel(P, r, "a"), ["salines"], "Amas de cristaux de sel cubiques en entonnoir (pièce Ice, blanche) sur croûte, coulées teintées (Accent).", BOIS_CF)
reg("sel_tours", lambda P, r: sel(P, r, "b"), ["salines"], "Tours de sel à gradins de 5 à 15 studs.", BOIS_CF)
reg("sel_croute", lambda P, r: sel(P, r, "c"), ["salines"], "Croûte de sel en plaques hexagonales à rebord relevé et cubes.", BOIS_CF)
reg("cairn_petit", lambda P, r: cairn(P, r, "petit"), ["hauts_pics_enneiges", "toundra", "glacier", "taiga"], "Cairn de six pierres plates, neige.",
    {"Rock": (130, 128, 134), "RockB": (96, 98, 108)})
reg("cairn_grand", lambda P, r: cairn(P, r, "grand"), ["hauts_pics_enneiges", "toundra", "glacier", "taiga"], "Grand cairn de repère : couronne de blocs, 12 pierres, mât, ligatures et fanion (Accent).",
    {"Rock": (130, 128, 134), "RockB": (96, 98, 108), "Accent": (196, 52, 44)})
reg("cabane_trappeur_a", lambda P, r: cabane(P, r, False), ["taiga", "foret_givree", "toundra", "lacs_altitude"], "Cabane de trappeur 10 x 13 en rondins à encoches, pignons, toit de planches enneigé, cheminée de pierre, fenêtres lumineuses (Glow), tas de bois, souche et hache.",
    {"Glow": (255, 196, 110), "Accent": (60, 56, 60), "Wood": (122, 86, 56)})
reg("cabane_trappeur_b", lambda P, r: cabane(P, r, True), ["taiga", "foret_givree", "toundra", "lacs_altitude"], "Grande cabane 12 x 16 avec porche, séchoir à peaux (Accent), trois fenêtres par côté.",
    {"Glow": (255, 196, 110), "Accent": (130, 82, 56), "Wood": (122, 86, 56)})
reg("pont_suspendu_module", lambda P, r: (pont_module(P, r), lift_all(P)), ["hauts_pics_enneiges", "glacier", "fjords", "taiga"], "Module de pont suspendu 16 x 5,6 : 16 planches, longerons, 4 poteaux, mains courantes, suspentes, câbles porteurs (Accent). Point bas des câbles à z = 0, tablier à z = 2,7 environ (soustraire en jeu), modules aboutables sur l'axe Y.",
    {"Accent": (150, 120, 84)})
reg("pont_suspendu_poteau", pont_poteau, ["hauts_pics_enneiges", "glacier", "fjords", "taiga"], "Pylône en A de 13 studs sur socle de pierres : traverses, croix de Saint-André, échelle, selle et haubans (Accent).",
    {"Accent": (150, 120, 84)})
reg("pont_suspendu_ancrage", pont_ancrage, ["hauts_pics_enneiges", "glacier", "fjords", "taiga"], "Ancrage de pont : lest de roches, poutre d'amarrage enroulée de cordage, rampe de planches, piquets et rouleau de corde.",
    {"Accent": (150, 120, 84)})
reg("os_cotes", os_cotes, ["toundra", "glacier", "champ_bataille_ancien"], "Cage thoracique géante de 7 paires de côtes (jusqu'à 15 studs), vertèbres à demi enterrées, extrémités brisées (moelle Accent).", OS)
reg("os_crane", os_crane, ["toundra", "glacier", "champ_bataille_ancien"], "Crâne colossal de 25 studs : crête, orbites sombres, défenses annelées, mâchoire dentée.", OS)
reg("os_vertebres", os_vertebres, ["toundra", "glacier", "champ_bataille_ancien"], "Colonne de 8 vertèbres décroissantes et fémur géant.", OS)
reg("congere_a", lambda P, r: congere(P, r, "a"), ["glacier", "toundra", "taiga", "foret_givree", "hauts_pics_enneiges"], "Congère de 20 x 34 : crête sous le vent, sastrugi, croûte de glace, éclats et pierres.")
reg("congere_b", lambda P, r: congere(P, r, "b"), ["glacier", "toundra", "taiga", "foret_givree", "hauts_pics_enneiges"], "Congère en croissant derrière un rocher de 26 x 24.")


if __name__ == "__main__":
    main()
