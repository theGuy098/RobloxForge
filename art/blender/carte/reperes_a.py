"""Reperes geants d'Orrevane, serie A (Blender 5.3, bpy) : 5 modeles uniques visibles de tres loin.

Usage (depuis la racine du depot, Git Bash) :
    bash tools/blender_run.sh art/blender/carte/reperes_a.py -- --fast
    bash tools/blender_run.sh art/blender/carte/reperes_a.py -- --only phare_brisants --no-render
    bash tools/blender_run.sh art/blender/carte/reperes_a.py

Options : --only a,b  --no-render  --fast (detail reduit, rendu rapide)  --prev-out <png>
          --view <nom>[:azimut_deg[:elevation_deg[:zoom[:cx,cy,cz]]]]  rendu d'un seul modele (controle visuel, ecrit dans --prev-out)

Modeles (nom de fichier = nom du noeud racine) :
    Repere_ArbreMonde      Val d'Aube, 900 studs   Trunk Foliage_A Foliage_B Wood Glow Accent
    Repere_CimeHerons      Marches Sylvestres, 450 Trunk Foliage_A Foliage_B Wood Accent Glow
    Repere_PharBrisants    Cote des Brisants, 220  Wall Stone Rock Trim Accent Glow
    Repere_KourganeKhan    Steppes d'Ocre, 180     Rock Stone Moss Wood Trim Accent
    Repere_SphingeSable    Mer de Sable, 260       Stone RockB Sand Trim Accent Glow
Chaque modele est exporte en version complete (<= 6 pieces de 10 000 triangles) et en `_LOD1` (~2 000 triangles, construit
a part par simplification structurelle : memes silhouettes, memes graines de structure, detail supprime).

Sortie : art/export/carte/reperes_a/*.glb + manifeste.json, art/preview/carte/reperes_a.png.
1 unite = 1 stud, Z haut, base a z = 0 au centre de la base, face avant vers -Y. Une piece = un materiau uniforme, sans texture.
Graines : random.Random("<nom>-1") (structure, identique en LOD) et random.Random("<nom>-detail").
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
from common import reset, srgb_to_linear  # noqa: E402
from trees import Part, export_glb, instantiate, lobe_core, lobe_cards, ellipsoid_area, strand, quad_card, grow, sample  # noqa: E402
from rochers import facets, fissures, ledges, fbm3, smooth as sstep  # noqa: E402

ART = os.path.dirname(BLENDER_DIR)
OUT = os.path.join(ART, "export", "carte", "reperes_a")
PREVIEW = os.path.join(ART, "preview", "carte", "reperes_a.png")
TAU = math.tau
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
PART_TRI_LIMIT = 10000
LOD_TARGET = 2000

# ----------------------------------------------------------------------------------------------
# Kit : conteneur de pieces + generateurs de formes
# ----------------------------------------------------------------------------------------------


class Kit:
    """Pieces d'un modele. `rs` tire la structure (identique en LOD), `rng` tire le detail."""

    def __init__(self, name, spec, lod=False, q=1.0):
        self.name, self.lod, self.q = name, lod, q
        self.rs = random.Random(f"{name}-1")
        self.rng = random.Random(f"{name}-detail")
        self.P = {k: Part(k, rgb, sm) for k, (rgb, sm) in spec.items()}

    def n(self, k, lo=1):
        return max(lo, int(round(k * self.q)))

    def sd(self, s):
        """Nombre de faces d'une section : moitie en LOD, reduit en mode rapide."""
        return max(4, int(round(s * (0.5 if self.lod else (1.0 if self.q >= 0.7 else 0.75)))))

    def tris(self):
        return {k: p.tris() for k, p in self.P.items() if not p.empty()}


def dbg(tag, K):
    if '--debug' in sys.argv:
        print('   dbg', tag, K.tris())


def smoothstep(a, b, x):
    return sstep(a, b, x)


def interp(table, x):
    """Interpolation lissee d'une table [(x, y)] triee."""
    if x <= table[0][0]:
        return table[0][1]
    for (x0, y0), (x1, y1) in zip(table, table[1:]):
        if x <= x1:
            t = (x - x0) / (x1 - x0)
            t = t * t * (3 - 2 * t)
            return y0 + (y1 - y0) * t
    return table[-1][1]


def catmull(pts, per=6):
    """Spline de Catmull-Rom passant par pts ; per points par segment."""
    pts = [Vector(p) for p in pts]
    out = []
    ext = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for k in range(per):
            t = k / per
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(pts[-1])
    return out


def lerp_list(vals, n):
    """n valeurs reparties lineairement sur la liste vals."""
    out = []
    for i in range(n):
        f = i / max(n - 1, 1) * (len(vals) - 1)
        j = min(int(f), len(vals) - 2)
        out.append(vals[j] + (vals[j + 1] - vals[j]) * (f - j))
    return out


def basis(fwd, up=Z):
    ax = Vector(fwd).normalized()
    ay = Vector(up).cross(ax)
    if ay.length < 1e-6:
        ay = Y.cross(ax)
    ay.normalize()
    return ax, ay, ax.cross(ay)


FACES = {
    "t": ((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)),
    "b": ((-1, -1, -1), (-1, 1, -1), (1, 1, -1), (1, -1, -1)),
    "px": ((1, -1, -1), (1, 1, -1), (1, 1, 1), (1, -1, 1)),
    "nx": ((-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)),
    "py": ((1, 1, -1), (-1, 1, -1), (-1, 1, 1), (1, 1, 1)),
    "ny": ((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)),
}


def box(p, c, h, fwd=X, up=Z, faces="t,b,px,nx,py,ny", ts=(1.0, 1.0), shear=None):
    """Boite orientee : demi-tailles h = (le long de fwd, lateral, vertical). ts : echelle du dessus (affutage)."""
    ax, ay, az = basis(fwd, up)
    c = Vector(c)
    hx, hy, hz = h
    cache = {}

    def vt(sx, sy, sz):
        k = (sx, sy, sz)
        if k not in cache:
            kx, ky = (ts if sz > 0 else (1.0, 1.0))
            q = c + ax * (hx * kx * sx) + ay * (hy * ky * sy) + az * (hz * sz)
            if shear is not None and sz > 0:
                q = q + shear
            cache[k] = p.v(q)
        return cache[k]
    for f in faces.split(","):
        p.face([vt(*s) for s in FACES[f.strip()]])


def tube(p, pts, radii, sides=8, bark=0.0, seed=0.0, lobes=5, twist=0.0, cap0=False, cap1=True, tip=0.0, squash=1.0):
    """Tube a rayon variable le long d'une polyligne. bark : relief d'ecorce (cannelures + bruit)."""
    pts = [Vector(q) for q in pts]
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    side = tans[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        t = tans[i]
        side = (side - t * side.dot(t)).normalized()
        other = t.cross(side)
        r = max(radii[i], 0.01)
        ring = []
        for k in range(sides):
            th = k / sides * TAU
            m = 1.0
            if bark:
                m += bark * (0.55 * math.cos(lobes * th + twist * i) + 0.45 * noise.noise(Vector((math.cos(th) * 1.7 + seed, math.sin(th) * 1.7, i * 0.35 + seed * 0.7))))
            ring.append(p.v(pts[i] + (side * math.cos(th) + other * math.sin(th) * squash) * r * m))
        rings.append(ring)
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            p.face((rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]))
    if cap1:
        if tip > 0:
            apex = p.v(pts[-1] + tans[-1] * max(radii[-1], 0.05) * tip)
        else:
            apex = p.v(pts[-1])
        for k in range(sides):
            p.face((rings[-1][k], rings[-1][(k + 1) % sides], apex))
    if cap0:
        ctr = p.v(pts[0])
        for k in range(sides):
            p.face((rings[0][(k + 1) % sides], rings[0][k], ctr))
    return rings


def lathe(p, rows, sides, mult=None, cxy=None, cap_top=True, cap_bot=False, apex=None):
    """Surface de revolution autour de Z : rows = [(z, r)] ; mult(th, z) module le rayon ; cxy(z) decale l'axe."""
    rings = []
    for z, r in rows:
        cx, cy = cxy(z) if cxy else (0.0, 0.0)
        ring = []
        for k in range(sides):
            th = k / sides * TAU
            m = r * (mult(th, z) if mult else 1.0)
            ring.append(p.v((cx + math.cos(th) * m, cy + math.sin(th) * m, z)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            p.face((a[k], a[j], b[j], b[k]))
    if cap_top:
        zt = rows[-1][0]
        cx, cy = cxy(zt) if cxy else (0.0, 0.0)
        top = p.v((cx, cy, zt + (apex or 0.0)))
        for k in range(sides):
            p.face((rings[-1][k], rings[-1][(k + 1) % sides], top))
    if cap_bot:
        zb = rows[0][0]
        cx, cy = cxy(zb) if cxy else (0.0, 0.0)
        bot = p.v((cx, cy, zb))
        for k in range(sides):
            p.face((rings[0][(k + 1) % sides], rings[0][k], bot))
    return rings


def ribbon(p, pts, widths, normals, two=False):
    """Bande qui suit pts ; normals[i] = face visible ; la bande est large de widths[i] dans le plan tangent."""
    n = len(pts)
    pts = [Vector(q) for q in pts]
    L, R = [], []
    for i in range(n):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        s = Vector(normals[i]).cross(d).normalized()
        L.append(pts[i] + s * widths[i] * 0.5)
        R.append(pts[i] - s * widths[i] * 0.5)
    for i in range(n - 1):
        p.poly([R[i], R[i + 1], L[i + 1], L[i]], two_sided=two)


def quad(p, a, b, c, d, two=False):
    p.poly([Vector(a), Vector(b), Vector(c), Vector(d)], two_sided=two)


def fan_disc(p, c, r, sides, z_off=0.0, up=True, jitter=None, rng=None):
    c = Vector(c)
    ring = []
    for k in range(sides):
        th = k / sides * TAU
        m = r * (1 + (rng.uniform(-jitter, jitter) if jitter else 0.0))
        ring.append(c + Vector((math.cos(th) * m, math.sin(th) * m, z_off)))
    for k in range(sides):
        j = (k + 1) % sides
        p.poly([c + Vector((0, 0, z_off)), ring[k], ring[j]] if up else [c + Vector((0, 0, z_off)), ring[j], ring[k]])
    return ring


def cone(p, c, r, h, sides, up=Z, bottom=True):
    ax, ay, az = basis(up, X if abs(Vector(up).normalized().x) < 0.9 else Y)
    c = Vector(c)
    ring = [p.v(c + (ay * math.cos(k / sides * TAU) + az * math.sin(k / sides * TAU)) * r) for k in range(sides)]
    apex = p.v(c + ax * h)
    ctr = p.v(c)
    for k in range(sides):
        j = (k + 1) % sides
        p.face((ring[k], ring[j], apex))
        if bottom:
            p.face((ring[j], ring[k], ctr))


def gem(p, c, rx, ry, rz_up, rz_dn, sides=6, rng=None, jit=0.0, up_part=None):
    """Bipyramide (lanterne, cristal, dome de feuillage) ; up_part recoit la moitie haute si fourni."""
    c = Vector(c)
    ring = []
    for k in range(sides):
        th = k / sides * TAU
        f = 1 + (rng.uniform(-jit, jit) if rng and jit else 0.0)
        ring.append(c + Vector((math.cos(th) * rx * f, math.sin(th) * ry * f, 0)))
    top, bot = c + Vector((0, 0, rz_up)), c - Vector((0, 0, rz_dn))
    hi = up_part or p
    for k in range(sides):
        j = (k + 1) % sides
        hi.poly([ring[k], ring[j], top])
        p.poly([ring[j], ring[k], bot])


def lump_rock(p, rng, c, rx, ry, rz, sub=1, rough=0.25, cut=0.0, facet=4, seed=0.0, ground=None):
    """Bloc de roche facette ajoute a la piece p (icosphere + bruit + plans de coupe)."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    c = Vector(c)
    sd = rng.random() * 50 + seed
    for v in bm.verts:
        d = v.co.copy()
        k = 1 + rough * fbm3(d * 1.4, sd, 3)
        v.co = Vector((d.x * rx * k, d.y * ry * k, d.z * rz * k))
    if cut:
        for v in bm.verts:
            if v.co.z < -rz * cut:
                v.co.z = -rz * cut
    if facet:
        S = max(rx, ry, rz)
        facets(bm, rng, facet, fs=S * 0.8, depth=S * 0.12, local=False, tilt=0.5)
    ap = Matrix.Translation(c)
    for f in bm.faces:
        vs = [ap @ v.co for v in f.verts]
        if ground is not None:
            vs = [Vector((q.x, q.y, max(q.z, ground))) for q in vs]
        p.poly(vs)
    bm.free()


def stone_block(p, c, h, fwd=X, rng=None, jit=0.08, faces="t,b,px,nx,py,ny", ts=(1, 1)):
    """Bloc de maconnerie legerement irregulier (boite aux aretes decalees)."""
    ax, ay, az = basis(fwd, Z)
    c = Vector(c)
    hx, hy, hz = h
    cache = {}

    def vt(sx, sy, sz):
        k = (sx, sy, sz)
        if k not in cache:
            kx, ky = (ts if sz > 0 else (1.0, 1.0))
            j = Vector((rng.uniform(-jit, jit) * hx, rng.uniform(-jit, jit) * hy, rng.uniform(-jit, jit) * hz)) if rng else Vector()
            cache[k] = p.v(c + ax * (hx * kx * sx + j.x) + ay * (hy * ky * sy + j.y) + az * (hz * sz + j.z))
        return cache[k]
    for f in faces.split(","):
        p.face([vt(*s) for s in FACES[f.strip()]])


def lantern(K, c, s, sides=6, hang=0.0):
    """Lanterne lumineuse (piece Glow) ; hang > 0 ajoute une chaine (piece Wood ou Trim si presente)."""
    G = K.P["Glow"]
    gem(G, c, s * 0.5, s * 0.5, s * 0.75, s * 0.6, sides=sides)
    if hang > 0:
        host = K.P.get("Wood") or K.P.get("Trim")
        if host is not None and not K.lod:
            box(host, Vector(c) + Vector((0, 0, s * 0.75 + hang * 0.5)), (s * 0.035, s * 0.035, hang * 0.5), faces="px,py,nx,ny")


def dome(K, c, rx, ry, rz, seg=8, jit=0.12):
    """Plaque de feuillage simplifiee (LOD) : moitie haute Foliage_B, moitie basse Foliage_A."""
    gem(K.P["Foliage_A"], c, rx, ry, rz * 0.7, rz * 0.6, sides=seg, rng=K.rs, jit=jit, up_part=K.P["Foliage_B"])


def add_plate(K, lumps, c, rx, nl=3, flat=0.36):
    """Plaque de feuillage : un amas aplati + nl-1 amas satellites (liste lumps : (centre, rx, ry, rz))."""
    rs = K.rs
    c = Vector(c)
    lumps.append((c, rx, rx * rs.uniform(0.82, 1.0), rx * flat))
    for _ in range(nl - 1):
        a = rs.uniform(0, TAU)
        d = rx * rs.uniform(0.45, 0.7)
        rr = rx * rs.uniform(0.5, 0.72)
        lumps.append((c + Vector((math.cos(a) * d, math.sin(a) * d, rs.uniform(-0.05, 0.12) * rx)), rr, rr * rs.uniform(0.85, 1.0), rr * flat * rs.uniform(0.9, 1.1)))


def foliage_fill(K, lumps, budget, cs=(0.16, 0.55)):
    """Pose coeur + cartes-feuilles sur chaque amas (budget de triangles partage au prorata de la surface)."""
    A, B, rng = K.P["Foliage_A"], K.P["Foliage_B"], K.rng
    if K.lod:
        for c, rx, ry, rz in lumps:
            dome(K, c, rx, ry, rz)
        return
    left = budget - len(lumps) * 40
    areas = [ellipsoid_area(rx, ry, rz) for _, rx, ry, rz in lumps]
    tot = sum(areas)
    for (c, rx, ry, rz), ar in zip(lumps, areas):
        n = max(10, min(int(left / 2 * ar / tot), 400))
        lump_body(K, c, rx * 0.9, ry * 0.9, rz * 0.95)
        lobe_cards(A, B, rng, c, rx, ry, rz, n, 0.07, 0.36)


def lump_body(K, c, rx, ry, rz, seg=10):
    """Corps plein d'un amas : calotte haute claire (Foliage_B), flanc et dessous sombres (Foliage_A), 40 triangles."""
    A, B, rng = K.P["Foliage_A"], K.P["Foliage_B"], K.rng
    c = Vector(c)
    off = rng.uniform(0, TAU)

    def ring(zf, rf):
        return [c + Vector((math.cos(off + k / seg * TAU) * rx * rf * rng.uniform(0.9, 1.1), math.sin(off + k / seg * TAU) * ry * rf * rng.uniform(0.9, 1.1), rz * zf)) for k in range(seg)]
    r1, r2 = ring(0.62, 0.8), ring(0.0, 1.0)
    top, bot = c + Vector((0, 0, rz * 0.95)), c - Vector((0, 0, rz * 0.75))
    for k in range(seg):
        j = (k + 1) % seg
        B.poly([r1[k], r1[j], top])
        B.poly([r2[k], r2[j], r1[j], r1[k]])
        A.poly([r2[j], r2[k], bot])


def bridge(K, a, b, width, sag, plank=4.0, rail=4.0, lanterns=0, part="Wood", lamp=1.6):
    """Pont de cordes : tablier de planches en chaînette, deux mains courantes, poteaux, lanternes eventuelles."""
    W = K.P[part]
    a, b = Vector(a), Vector(b)
    L = (b - a).length
    n = max(2, int(L / plank))
    if K.lod:
        n = 4
    pt = lambda t: a.lerp(b, t) - Z * (sag * 4 * t * (1 - t))  # noqa: E731
    horiz = Vector((b.x - a.x, b.y - a.y, 0))
    side = Z.cross(horiz).normalized() if horiz.length > 1e-6 else X
    if K.lod:
        pts = [pt(i / n) for i in range(n + 1)]
        ribbon(W, pts, [width] * (n + 1), [Z] * (n + 1))
        return
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        p0, p1 = pt(t0), pt(t1)
        tan = (p1 - p0)
        box(W, (p0 + p1) * 0.5, (tan.length * 0.46, width * 0.5, 0.35), fwd=tan, faces="t,py,ny")
    ne = max(3, n // 4)
    hts = rail
    for sgn in (-1, 1):
        pts = [pt(i / ne) + side * (width * 0.5 * sgn) + Z * hts for i in range(ne + 1)]
        tube(W, pts, [0.24] * (ne + 1), 4, cap0=False, cap1=False)
        for i in range(0, ne + 1):
            q = pt(i / ne) + side * (width * 0.5 * sgn)
            box(W, q + Z * hts * 0.5, (0.24, 0.24, hts * 0.5), faces="px,py")
    for i in range(lanterns):
        t = (i + 0.5) / lanterns
        lantern(K, pt(t) + side * (width * 0.5) + Z * (hts + lamp * 0.8), lamp, hang=1.0)
        lantern(K, pt(t) - side * (width * 0.5) + Z * (hts + lamp * 0.8), lamp, hang=1.0)


def deck_disc(K, c, r, sides=12, thick=1.3, part="Wood", rail=True, struts=None, lamps=0):
    """Plateforme circulaire : dessus, tranche, garde-corps et poteaux."""
    W = K.P[part]
    c = Vector(c)
    if K.lod:
        fan_disc(W, c, r, 8)
        return
    rim = fan_disc(W, c, r, sides)
    low = [Vector(q) - Z * thick for q in rim]
    for k in range(sides):
        j = (k + 1) % sides
        W.poly([rim[k], low[k], low[j], rim[j]])
    fan_disc(W, c - Z * thick, r * 0.97, sides, up=False)
    if rail:
        post = []
        for k in range(sides):
            if k % 2 == 0 or sides <= 8:
                q = rim[k]
                box(W, q + Z * 2.2, (0.28, 0.28, 2.2), faces="t,px,nx,py,ny")
                post.append(q + Z * 4.2)
        post.append(post[0])
        tube(W, post, [0.2] * len(post), 4, cap1=False)
    for i in range(lamps):
        q = rim[(i * sides) // max(lamps, 1)]
        lantern(K, q + Z * 5.4, 1.5, hang=0.8)
    for s in (struts or []):
        tube(W, [c - Z * thick + (Vector(s) - c).normalized() * 0.0, Vector(s)], [0.5, 0.9], 4, cap1=False)


def hut(K, c, r, h, yaw=0.0, door=True, part="Wood", glow=True):
    """Cabane ronde : murs, toit conique a debord, porte, fenetres lumineuses."""
    W = K.P[part]
    c = Vector(c)
    sides = 8 if K.lod else 10
    tube(W, [c, c + Z * h], [r, r * 0.95], sides, cap1=False)
    cone(W, c + Z * h, r * 1.45, r * 1.15, sides, bottom=not K.lod)
    if K.lod:
        return
    d = Vector((math.cos(yaw), math.sin(yaw), 0))
    if door:
        box(W, c + d * (r * 0.96) + Z * (h * 0.38), (0.35, r * 0.28, h * 0.38), fwd=d, faces="px,t")
    if glow:
        G = K.P["Glow"]
        for k in (-1, 1):
            a = yaw + k * 1.25
            e = Vector((math.cos(a), math.sin(a), 0))
            box(G, c + e * (r * 0.97) + Z * (h * 0.62), (0.3, r * 0.16, h * 0.17), fwd=e, faces="px")
    for k in range(3):
        a = yaw + 2.2 + k * 1.3
        e = Vector((math.cos(a), math.sin(a), 0))
        box(W, c + e * r * 0.99 + Z * h * 0.3, (0.3, 0.3, h * 0.3), fwd=e, faces="px,t")
    tube(W, [c + Z * (h + r * 1.15), c + Z * (h + r * 1.15 + h * 0.5)], [0.25, 0.2], 4)


def rotate_model(K, ang, about=Vector((0, 0, 0))):
    m = Matrix.Rotation(ang, 3, "Z")
    for p in K.P.values():
        for v in p.bm.verts:
            v.co = m @ (v.co - about) + about


def bounds(K):
    pts = [v.co for p in K.P.values() for v in p.bm.verts]
    xs, ys, zs = zip(*[(q.x, q.y, q.z) for q in pts])
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def fit_height(K, target):
    b = bounds(K)
    s = target / b[5]
    for p in K.P.values():
        for v in p.bm.verts:
            v.co *= s
    return s


def center_xy(K, cx=None, cy=None):
    b = bounds(K)
    dx = -(cx if cx is not None else (b[0] + b[1]) / 2)
    dy = -(cy if cy is not None else (b[2] + b[3]) / 2)
    for p in K.P.values():
        for v in p.bm.verts:
            v.co.x += dx
            v.co.y += dy


def loft(p, sts, sides=8, cap0=True, cap1=True):
    """Section elliptique variable : sts = [(centre, u, v, ru, rv)] avec u x v = sens de progression."""
    rings = []
    for c, u, v, ru, rv in sts:
        c = Vector(c)
        rings.append([p.v(c + Vector(u) * (math.cos(k / sides * TAU) * ru) + Vector(v) * (math.sin(k / sides * TAU) * rv)) for k in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            p.face((a[k], a[j], b[j], b[k]))
    if cap1:
        ctr = p.v(sts[-1][0])
        for k in range(sides):
            p.face((rings[-1][k], rings[-1][(k + 1) % sides], ctr))
    if cap0:
        ctr = p.v(sts[0][0])
        for k in range(sides):
            p.face((rings[0][(k + 1) % sides], rings[0][k], ctr))
    return rings


def loft_path(p, pts, radii_u, radii_v, sides=8, up_hint=Y, **kw):
    """Loft le long d'une polyligne avec u = up_hint (lateral) et v = t x u."""
    pts = [Vector(q) for q in pts]
    sts = []
    for i, c in enumerate(pts):
        t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        u = (up_hint - t * up_hint.dot(t)).normalized()
        sts.append((c, u, t.cross(u), radii_u[i], radii_v[i]))
    return loft(p, sts, sides, **kw)


GLYPHS = [
    [[(0, .5), (.3, .85), (.7, .85), (1, .5), (.7, .15), (.3, .15), (0, .5)], [(.45, .5), (.55, .5)]],
    [[(0, .25), (.2, .55), (.4, .25), (.6, .55), (.8, .25), (1, .55)], [(0, .6), (.2, .9), (.4, .6), (.6, .9), (.8, .6), (1, .9)]],
    [[(.5, .55), (.7, .7), (.5, .95), (.3, .7), (.5, .55), (.5, 0)], [(.2, .35), (.8, .35)]],
    [[(0, .15), (.5, .85), (1, .15)], [(.5, .85), (.5, 0)]],
    [[(.5, .85), (.82, .7), (.85, .35), (.5, .15), (.15, .35), (.18, .7), (.5, .85)], [(.5, .45), (.5, .55)]],
    [[(.5, 0), (.5, 1)], [(.2, .85), (.8, .85)], [(.25, .65), (.75, .65)], [(.3, .45), (.7, .45)]],
    [[(0, .1), (0, .5), (.35, .5), (.35, .9), (.7, .9), (.7, .5), (1, .5), (1, .1)]],
    [[(.1, .1), (.5, .9), (.9, .1), (.1, .1)], [(.5, .1), (.5, .45)]],
]


def glyph(p, origin, ux, uy, n, kind, size, w=0.9, lift=0.5):
    """Gravure (incrustation fine) : polylignes du glyphe `kind` posees sur le plan (ux, uy) de normale n."""
    for line in GLYPHS[kind % len(GLYPHS)]:
        pts = [Vector(origin) + Vector(ux) * (x * size) + Vector(uy) * (y * size) + Vector(n) * lift for x, y in line]
        ribbon(p, pts, [w] * len(pts), [n] * len(pts))


class Xf:
    """Transformation locale -> monde (translation, lacet, echelle) pour modeler une statue dans son propre repere."""

    def __init__(self, loc, yaw, s):
        self.loc, self.m, self.s = Vector(loc), Matrix.Rotation(yaw, 3, "Z"), s

    def p(self, *v):
        v = Vector(v[0]) if len(v) == 1 else Vector(v)
        return self.loc + self.m @ (v * self.s)

    def d(self, *v):
        v = Vector(v[0]) if len(v) == 1 else Vector(v)
        return self.m @ v


def spiral_stair(K, cen, rad, z0, z1, a0, rise, part="Wood", rail_part="Wood", width=11.6, tread=5.2, lamp_every=24, struts=True):
    """Escalier en colimacon autour d'un axe ; retourne la liste des centres de marches."""
    W, R_ = K.P[part], K.P[rail_part]
    rs_ = rise if not K.lod else rise * 5
    count = int((z1 - z0) / rs_)
    a, z = a0, z0
    rail, centers = [], []
    for i in range(count):
        r = rad(z)
        c = cen(z)
        cc = Vector((c.x + math.cos(a) * r, c.y + math.sin(a) * r, z))
        tan = Vector((-math.sin(a), math.cos(a), 0))
        centers.append(cc)
        if not K.lod:
            box(W, cc - Z * rs_ * 0.7, (tread * 0.56, width / 2, rs_ * 0.7), fwd=tan, faces="t,ny,nx")
            if i % 3 == 0:
                out = Vector((math.cos(a), math.sin(a), 0))
                q = cc + out * (width / 2 - 0.4)
                box(R_, q + Z * 2.3, (0.3, 0.3, 2.3), faces="px,py,t")
                rail.append(q + Z * 4.4)
                if lamp_every and i % lamp_every == 0 and "Glow" in K.P:
                    lantern(K, q + Z * 6.5, 1.9, hang=1.0)
                if struts and i % 9 == 0:
                    tube(W, [cc - Z * rs_ * 1.2 + out * 4.5, cen(z - 14) + out * (r - width) - Z * 14], [0.5, 0.9], 4, cap1=False)
        a += tread / r
        z += rs_
    if K.lod and len(centers) > 1:
        ribbon(W, centers, [width] * len(centers), [Z] * len(centers))
    if rail:
        tube(R_, rail, [0.25] * len(rail), 4, cap1=False)
    return centers, a


def heron(K, base, yaw, s):
    """Heron geant stylise (piece Accent) : pattes, corps, cou en S, tete, bec, ailes repliees, queue."""
    C = K.P["Accent"]
    if K.lod:
        return
    m = Matrix.Rotation(yaw, 3, "Z")
    P = lambda x, y, z: Vector(base) + m @ Vector((x * s, y * s, z * s))  # noqa: E731
    for sy in (-1, 1):
        tube(C, [P(0, sy * .05, 0), P(.01, sy * .05, .22), P(0, sy * .05, .44)], [.014 * s, .011 * s, .016 * s], 4, cap0=True)
    loft_path(C, [P(-.2, 0, .55), P(-.05, 0, .55), P(.1, 0, .58), P(.19, 0, .64)], [.05 * s, .1 * s, .09 * s, .05 * s], [.06 * s, .1 * s, .09 * s, .05 * s], 6, up_hint=m @ Y)
    neck = [P(.14, 0, .62), P(.2, 0, .72), P(.15, 0, .84), P(.22, 0, .95), P(.29, 0, 1.0)]
    tube(C, neck, [.028 * s, .022 * s, .02 * s, .02 * s, .024 * s], 5, cap1=True)
    cone(C, P(.29, 0, 1.0), .018 * s, .17 * s, 4, up=m @ Vector((1, 0, -.12)))
    for sy in (-1, 1):
        box(C, P(0, sy * .095, .56), (.17 * s, .018 * s, .065 * s), fwd=m @ X, up=Z, ts=(0.8, 1.0))
    box(C, P(-.28, 0, .52), (.12 * s, .03 * s, .02 * s), fwd=m @ Vector((1, 0, -.15)))


def nest(K, c, r, eggs=3):
    """Nid geant : cuvette de brindilles tressees (Wood) + oeufs (Accent) + brindilles saillantes."""
    W, C, rng = K.P["Wood"], K.P["Accent"], K.rng
    c = Vector(c)
    sides = 8 if K.lod else 14
    rows = [(0.0, r * 0.45), (r * 0.12, r * 0.85), (r * 0.3, r * 1.0), (r * 0.46, r * 0.92)] if not K.lod else [(0, r * 0.5), (r * 0.4, r)]
    ring = lathe(W, [(c.z + z, rr) for z, rr in rows], sides, mult=lambda th, z: 1 + 0.08 * noise.noise(Vector((math.cos(th) * 2 + c.x, math.sin(th) * 2 + c.y, z * 0.3))),
                 cxy=lambda z: (c.x, c.y), cap_top=False, cap_bot=True)
    if K.lod:
        return
    fan_disc(W, c + Z * r * 0.2, r * 0.6, sides, up=True)
    for _ in range(K.n(14)):
        a = rng.uniform(0, TAU)
        d = Vector((math.cos(a), math.sin(a), 0))
        e = c + d * r * 0.95 + Z * r * rng.uniform(0.15, 0.45)
        tube(W, [e - d * r * 0.2, e + d * r * rng.uniform(0.25, 0.5) + Z * r * rng.uniform(-0.1, 0.25)], [r * 0.045, r * 0.02], 4)
    for i in range(eggs):
        a = i * TAU / eggs + 0.5
        gem(C, c + Vector((math.cos(a) * r * 0.25, math.sin(a) * r * 0.25, r * 0.28)), r * 0.13, r * 0.1, r * 0.17, r * 0.1, sides=6)


# ----------------------------------------------------------------------------------------------
# 1. L'Arbre-Monde (Val d'Aube, 900 studs)
# ----------------------------------------------------------------------------------------------

SPEC_AM = {"Trunk": ((108, 78, 52), True), "Foliage_A": ((38, 112, 40), False), "Foliage_B": ((116, 192, 58), False),
           "Wood": ((156, 112, 66), False), "Glow": ((255, 206, 96), False), "Accent": ((248, 216, 206), False)}


def ring_deck(K, zc, cen, ri, ro, sectors=32, lamps=6, th0=0.0):
    """Terrasse annulaire autour du tronc : dessus, tranche, dessous, garde-corps, poteaux, lanternes, jambes de force."""
    W = K.P["Wood"]
    c = cen(zc)
    if K.lod:
        sectors = 12
    inner = [c + Vector((math.cos(th0 + k / sectors * TAU) * ri, math.sin(th0 + k / sectors * TAU) * ri, 0)) for k in range(sectors)]
    outer = [c + Vector((math.cos(th0 + k / sectors * TAU) * ro, math.sin(th0 + k / sectors * TAU) * ro, 0)) for k in range(sectors)]
    th = 1.6
    for k in range(sectors):
        j = (k + 1) % sectors
        quad(W, inner[k], outer[k], outer[j], inner[j])
        if K.lod:
            continue
        quad(W, outer[k] - Z * th, outer[j] - Z * th, outer[j], outer[k])
        quad(W, inner[k] - Z * th, inner[j] - Z * th, outer[j] - Z * th, outer[k] - Z * th)
    if K.lod:
        return outer
    rail = []
    for k in range(sectors):
        q = outer[k] - (outer[k] - c).normalized() * 0.9
        if k % 4 == 0:
            box(W, q + Z * 2.3, (0.32, 0.32, 2.3), faces="px,py")
        rail.append(q + Z * 4.4)
        if lamps and k % max(1, sectors // lamps) == 0:
            lantern(K, q + Z * 6.4, 1.9, hang=1.2)
    rail.append(rail[0])
    tube(W, rail, [0.26] * len(rail), 4, cap1=False)
    for k in range(0, sectors, 4):
        d = (outer[k] - c).normalized()
        tube(W, [outer[k] - Z * th - d * 1.5, c + d * ri * 0.92 - Z * 30], [0.8, 1.6], 4, cap1=False)
    return outer


def build_arbre_monde(K):
    rs, rng = K.rs, K.rng
    T, W, G, A, B, C = (K.P[k] for k in ("Trunk", "Wood", "Glow", "Foliage_A", "Foliage_B", "Accent"))
    NR = 6
    a0 = rs.uniform(0, TAU)
    prof = [(-8, 138), (25, 108), (80, 80), (180, 64), (330, 53), (450, 44), (560, 35), (680, 25), (790, 14), (870, 5)]
    tr = lambda z: interp(prof, z)  # noqa: E731

    def cen(z):
        f = smoothstep(0, 300, z)
        return Vector((18 * f * math.sin(z / 300 + 0.5), 13 * f * math.sin(z / 230 + 2.0), z))

    def bark(th, z):
        zz = max(z, 0)
        return (1 + 0.075 * math.cos(9 * th + z * 0.011) + 0.055 * noise.noise(Vector((math.cos(th) * 1.6 + 3.1, math.sin(th) * 1.6, z / 80.0)))
                + 0.30 * math.exp(-zz / 95) * max(0.0, math.cos(NR * (th - a0))) ** 3)

    def surf(z, th, off=0.0):
        c = cen(z)
        r = tr(z) * bark(th, z) + off
        return Vector((c.x + math.cos(th) * r, c.y + math.sin(th) * r, z))

    # --- tronc (lathe cannele, contreforts en pied) ---
    zs = [-8.0]
    while zs[-1] < 872:
        zs.append(min(zs[-1] + (10 + max(zs[-1], 0) * 0.03) * (5 if K.lod else 1), 872))
    lathe(T, [(z, tr(z)) for z in zs], K.sd(24), mult=bark, cxy=lambda z: (cen(z).x, cen(z).y), apex=16)

    # --- racines-contreforts et racines-arches ---
    R0 = tr(120)
    for k in range(NR):
        a = a0 + k * TAU / NR
        d = Vector((math.cos(a), math.sin(a), 0))
        s = rs.uniform(0.9, 1.15)
        ctrl = [d * R0 * 0.5 + Z * 170, d * (R0 + 10) + Z * 115, d * (R0 + 60 * s) + Z * 62, d * (R0 + 120 * s) + Z * 26,
                d * (R0 + 190 * s) + Z * 5, d * (R0 + 250 * s) - Z * 10]
        path = catmull(ctrl, per=1 if K.lod else 3)
        tube(T, path, lerp_list([34 * s, 30 * s, 24 * s, 17 * s, 11 * s, 6], len(path)), K.sd(8), bark=0.14, seed=k * 3.1)
    if not K.lod:
        for k in (0, 2, 4):
            am = a0 + (k + 0.5) * TAU / NR
            D = R0 + 175 + 12 * k
            w = 0.2 + 0.02 * k
            path, radii = [], []
            for i in range(11):
                ph = i / 10 * math.pi
                ang = am + math.cos(ph) * -w
                dist = D - 40 * math.sin(ph)
                path.append(Vector((math.cos(ang) * dist, math.sin(ang) * dist, -8 + math.sin(ph) * (92 - 8 * k))))
                radii.append(11 + 8 * abs(math.cos(ph)))
            tube(T, path, radii, K.sd(8), bark=0.14, seed=k + 7.0, cap0=True)
            apex = path[5]
            tube(T, [Vector((math.cos(am), math.sin(am), 0)) * R0 * 0.7 + Z * 105, apex * 0.5 + Vector((math.cos(am), math.sin(am), 0)) * R0 * 0.45 + Z * 60, apex],
                 [14, 9, 7], K.sd(6), bark=0.12, seed=k * 5.5)
        for i in range(9):
            z = rng.uniform(25, 430)
            th = rng.uniform(0, TAU)
            r = rng.uniform(6, 16) * (1.4 - z / 700)
            lump_rock(T, rng, surf(z, th, -r * 0.2), r, r * 0.85, r * 1.2, sub=1, rough=0.3, facet=0)

    # --- porte du tronc ---
    th_d = a0 + 1.5 * TAU / NR
    od = Vector((math.cos(th_d), math.sin(th_d), 0))
    tg = Vector((-math.sin(th_d), math.cos(th_d), 0))
    P0 = surf(26, th_d, 0.2)
    if not K.lod:
        arc = [P0 + tg * math.cos(ph) * 13 + Z * (17 + math.sin(ph) * 13) + od * 1.2 for ph in [i / 8 * math.pi for i in range(9)]]
        tube(T, arc, [2.8] * 9, 6, bark=0.1, cap0=True, cap1=True)
        for sgn in (-1, 1):
            tube(T, [P0 + tg * 13 * sgn + od * 1.2 - Z * 3, P0 + tg * 13 * sgn + od * 1.2 + Z * 17], [3.2, 2.8], 6, bark=0.1, cap0=True, cap1=False)
        for i in range(-3, 4):
            x = i * 3.4
            if abs(x) > 12:
                continue
            hh = 17 + math.sqrt(max(144 - x * x, 1))
            box(W, P0 + tg * x + Z * hh * 0.5 + od * 0.4, (0.5, 1.75, hh * 0.5), fwd=od, faces="px,t")
        for zz in (8, 20):
            box(W, P0 + Z * zz + od * 1.0, (0.3, 13, 0.9), fwd=od, faces="px,t")
        for sgn in (-1, 1):
            lantern(K, P0 + tg * 19 * sgn + Z * 22 + od * 4, 3.2, hang=2.0)

    # --- escalier en colimacon (marches de 2,6 studs) autour du tronc ---
    ZP0 = 338.0
    th_s = th_d + 0.55
    rise = 2.6 if not K.lod else 14.0
    count = int((ZP0 - 3) / rise)
    rad = lambda z: tr(z) * 1.05 + 18 + 110 * math.exp(-z / 40)  # noqa: E731
    a, z = th_s, 3.0
    rail_pts = []
    st_pts = []
    for i in range(count):
        r = rad(z)
        c = cen(z)
        cc = Vector((c.x + math.cos(a) * r, c.y + math.sin(a) * r, z))
        tan = Vector((-math.sin(a), math.cos(a), 0))
        if K.lod:
            st_pts.append(cc)
        else:
            box(W, cc - Z * rise * 0.7, (2.9, 5.8, rise * 0.7), fwd=tan, faces="t,ny,nx")
            if i % 3 == 0:
                out = Vector((math.cos(a), math.sin(a), 0))
                q = cc + out * 5.4
                box(W, q + Z * 2.3, (0.3, 0.3, 2.3), faces="t,px,nx,py,ny")
                rail_pts.append(q + Z * 4.4)
                if i % 24 == 0:
                    lantern(K, q + Z * 6.5, 1.9, hang=1.2)
                if i % 9 == 0:
                    tube(W, [cc - Z * rise * 1.2 + out * 4.5, cen(z - 14) + Vector((math.cos(a), math.sin(a), 0)) * tr(z) * 0.85 - Z * 14], [0.5, 0.9], 4, cap1=False)
        a += 5.4 / r
        z += rise
    if K.lod and len(st_pts) > 1:
        ribbon(W, st_pts, [11] * len(st_pts), [Z] * len(st_pts))
    if rail_pts:
        tube(W, rail_pts, [0.25] * len(rail_pts), 4, cap1=False)

    dbg('stair', K)
    # --- terrasses annulaires ---
    decks = {}
    for zc in (ZP0, 560.0, 752.0):
        ro = tr(zc) * 1.12 + 32 - (zc - 338) * 0.03
        decks[zc] = ring_deck(K, zc, cen, tr(zc) * 0.96, ro, sectors=32 if zc == ZP0 else 24, lamps=6 if zc == ZP0 else 4)

    # --- couronne : branches par etages, plaques de feuillage, plateformes ---
    tiers = [(365, 7, 270, 0.10, 95), (480, 6, 225, 0.14, 82), (585, 5, 175, 0.18, 70), (685, 4, 120, 0.22, 56), (775, 3, 70, 0.30, 42)]
    lumps = []
    plats = []  # (centre, tier, angle, rayon)
    for ti, (zt, n, reach, elev, prx) in enumerate(tiers):
        ta = rs.uniform(0, TAU)
        for k in range(n):
            a = ta + (k + rs.uniform(-0.25, 0.25)) * TAU / n
            dh = Vector((math.cos(a), math.sin(a), 0))
            d = dh + Z * (elev * rs.uniform(0.7, 1.3))
            L = reach * rs.uniform(0.88, 1.12)
            base = cen(zt) + dh * tr(zt) * 0.55 + Z * rs.uniform(-12, 12)
            r0 = tr(zt) * 0.34
            pts, radii = grow(rs, base, d, L, r0, r0 * 0.16, 9, tropism=0.012, wiggle=0.07)
            keep = not K.lod or ti < 3
            if keep:
                sel = pts[::5] if K.lod else pts
                rr = radii[::5] if K.lod else radii
                if K.lod and sel[-1] != pts[-1]:
                    sel, rr = sel + [pts[-1]], rr + [radii[-1]]
                tube(T, sel, rr, K.sd(8) if not K.lod else 4, bark=0.1, seed=ti * 7.0 + k, cap0=False, cap1=True)
            E = pts[-1]
            add_plate(K, lumps, E + Z * prx * 0.12, prx * rs.uniform(0.9, 1.12), nl=3 if ti < 2 else 2)
            if ti < 3 and rs.random() < 0.7:
                p5, t5, r5 = sample(pts, radii, 0.55)
                add_plate(K, lumps, p5 + Z * prx * 0.2, prx * 0.6, nl=2)
            if rs.random() < 0.85:
                tt = rs.uniform(0.45, 0.72)
                pS, tS, rS = sample(pts, radii, tt)
                ang = rs.choice((-1, 1)) * rs.uniform(0.6, 1.0)
                dd = Matrix.Rotation(ang, 3, "Z") @ Vector((tS.x, tS.y, 0.0))
                dd = (dd.normalized() + Z * 0.3).normalized()
                p2, r2 = grow(rs, pS, dd, L * 0.4, rS * 0.5, rS * 0.1, 4, tropism=0.01, wiggle=0.08)
                if keep and not K.lod:
                    tube(T, p2, r2, K.sd(6), bark=0.1, seed=ti + k * 1.7)
                add_plate(K, lumps, p2[-1] + Z * prx * 0.1, prx * rs.uniform(0.5, 0.7), nl=2)
            if ti < 4 and k % 2 == 0:
                pP, tP, rP = sample(pts, radii, 0.5)
                plats.append((pP + Z * (rP * 0.85), ti, a, 15 - ti * 1.6))
    # sommet : plaques autour de la fleche
    ctop = cen(840)
    add_plate(K, lumps, ctop + Z * 25, 52, nl=3)
    for i in range(3):
        aa = i * TAU / 3 + 0.5
        add_plate(K, lumps, ctop + Vector((math.cos(aa) * 42, math.sin(aa) * 42, -40)), 36, nl=2)

    dbg('rings+branches', K)
    # plateformes de branches, cabanes
    for i, (pc, ti, a, r) in enumerate(plats):
        deck_disc(K, pc, r, sides=12, lamps=2 if ti < 2 else 0)
        if i % 2 == 0 and ti < 3:
            hut(K, pc + Z * 0.1, r * 0.46, 8.0, yaw=a + math.pi, glow=True)
    dbg('plats+huts', K)
    # ponts : terrasse -> plateformes d'etage 0, etage n -> etage n-1, voisines d'un meme etage
    bridges = set()
    tier0 = [p for p in plats if p[1] == 0]
    for pc, ti, a, r in tier0:
        dirh = Vector((pc.x - cen(ZP0).x, pc.y - cen(ZP0).y, 0)).normalized()
        A_ = decks[ZP0][int(((math.atan2(dirh.y, dirh.x)) % TAU) / TAU * len(decks[ZP0]))] + Z * 0.3 if not K.lod else cen(ZP0) + dirh * 70
        B_ = pc - dirh * r + Z * 0.3
        bridge(K, A_, B_, 7.0, min((A_ - B_).length * 0.05, 7), lanterns=2)
    for ti in range(1, 5):
        lo = [p for p in plats if p[1] == ti - 1]
        for pc, t_, a, r in [p for p in plats if p[1] == ti][:2]:
            if not lo:
                continue
            q = min(lo, key=lambda p: (p[0] - pc).length)
            dv = pc - q[0]
            if dv.length > 280 or dv.length < 30:
                continue
            h = Vector((dv.x, dv.y, 0)).normalized()
            bridge(K, q[0] + h * q[3] + Z * 0.3, pc - h * r + Z * 0.3, 6.0, min(dv.length * 0.03, 5), lanterns=1, plank=3.6)
    for ti in range(0, 2):
        row = sorted([p for p in plats if p[1] == ti], key=lambda p: p[2])
        for p1, p2 in zip(row, row[1:]):
            dv = p2[0] - p1[0]
            if 25 < dv.length < 190:
                h = Vector((dv.x, dv.y, 0)).normalized()
                bridge(K, p1[0] + h * p1[3] + Z * 0.3, p2[0] - h * p2[3] + Z * 0.3, 6.0, min(dv.length * 0.07, 9), lanterns=1)

    dbg('bridges', K)
    # --- cascades de seve (Glow) ---
    if True:
        for i, (dth, zt) in enumerate(((1.0, 540), (2.3, 470), (3.7, 420), (5.1, 380))):
            th = th_d + dth
            step = 80 if K.lod else 13
            zz = zt
            pts, wds, nrm = [], [], []
            while zz > 12:
                tt = th + 0.45 * math.sin(zz / 85 + i)
                pts.append(surf(zz, tt, 1.1))
                nrm.append(Vector((math.cos(tt), math.sin(tt), 0)))
                wds.append(2.2 + 4.5 * (1 - zz / zt) ** 1.5 + (1.0 if i % 2 else 0))
                zz -= step
            ribbon(G, pts, wds, nrm)
            fan_disc(G, surf(0, th, 20 + 6 * i) + Z * 0.6, 12 + 2 * i, 6 if K.lod else 10, z_off=0.0)
        if not K.lod:
            for pc, ti, a, r in plats[:6]:
                dh = Vector((math.cos(a), math.sin(a), 0))
                top = pc + dh * (r * 0.7) - Z * 1.3
                n = 9
                fall = [top + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), -i * 8.0)) for i in range(n)]
                ribbon(G, fall, [2.4] * n, [dh] * n, two=True)

    # --- feuillage ---
    foliage_fill(K, [l for l in lumps if not K.lod or l[1] >= 38], int(18000 * K.q))
    if not K.lod:
        for _ in range(K.n(520)):
            c, rx, ry, rz = lumps[rng.randrange(len(lumps))]
            d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), abs(rng.gauss(0, 0.8)) + 0.3)).normalized()
            quad_card(C, Vector(c) + Vector((d.x * rx, d.y * ry, d.z * rz)) * 1.05, d, rng.uniform(2.4, 4.2), rng)
        for _ in range(K.n(70)):
            c, rx, ry, rz = lumps[rng.randrange(len(lumps))]
            aa = rng.uniform(0, TAU)
            strand(B, rng, Vector(c) + Vector((math.cos(aa) * rx * 0.8, math.sin(aa) * ry * 0.8, -rz * 0.55)), rng.uniform(22, 55), 1.6)

    # --- balise sommitale ---
    top = cen(872) + Z * 12
    tube(W, [cen(850), top + Z * 10], [3.2, 1.8], 6)
    box(W, top + Z * 12, (8, 8, 1.2), faces="t,b,px,nx,py,ny")
    lantern(K, top + Z * 25, 17, sides=6, hang=0.0)



# ----------------------------------------------------------------------------------------------
# 2. Cime des Herons (Marches Sylvestres, 450 studs)
# ----------------------------------------------------------------------------------------------

SPEC_CH = {"Trunk": ((116, 96, 74), True), "Foliage_A": ((30, 88, 54), False), "Foliage_B": ((92, 154, 72), False),
           "Wood": ((146, 106, 66), False), "Accent": ((240, 238, 228), False), "Glow": ((255, 214, 120), False)}


def build_cime(K):
    rs, rng = K.rs, K.rng
    T, W, G, A, B, C = (K.P[k] for k in ("Trunk", "Wood", "Glow", "Foliage_A", "Foliage_B", "Accent"))
    a0 = rs.uniform(0, TAU)
    ZF = 175.0
    prof = [(-6, 64), (22, 46), (70, 34), (130, 29), (ZF, 26), (ZF + 14, 23)]
    tr = lambda z: interp(prof, z)  # noqa: E731
    cen = lambda z: Vector((8 * math.sin(z / 90 + 0.7), 6 * math.sin(z / 70 + 1.3), z))  # noqa: E731
    NR = 5

    def bark(th, z):
        return (1 + 0.07 * math.cos(8 * th + z * 0.02) + 0.06 * noise.noise(Vector((math.cos(th) * 1.5 + 9.1, math.sin(th) * 1.5, z / 40.0)))
                + 0.35 * math.exp(-max(z, 0) / 40) * max(0.0, math.cos(NR * (th - a0))) ** 3)

    def surf(z, th, off=0.0):
        c = cen(z)
        r = tr(z) * bark(th, z) + off
        return Vector((c.x + math.cos(th) * r, c.y + math.sin(th) * r, z))

    zs = [-6.0]
    while zs[-1] < ZF + 14:
        zs.append(min(zs[-1] + (6 + max(zs[-1], 0) * 0.03) * (4 if K.lod else 1), ZF + 14))
    lathe(T, [(z, tr(z)) for z in zs], K.sd(20), mult=bark, cxy=lambda z: (cen(z).x, cen(z).y), apex=6)
    R0 = tr(60)
    for k in range(NR):
        a = a0 + k * TAU / NR
        d = Vector((math.cos(a), math.sin(a), 0))
        s = rs.uniform(0.9, 1.15)
        ctrl = [d * R0 * 0.5 + Z * 90, d * (R0 + 6) + Z * 60, d * (R0 + 36 * s) + Z * 34, d * (R0 + 80 * s) + Z * 12, d * (R0 + 130 * s) - Z * 6]
        path = catmull(ctrl, per=1 if K.lod else 3)
        tube(T, path, lerp_list([22 * s, 18 * s, 13 * s, 8 * s, 4], len(path)), K.sd(7), bark=0.14, seed=k * 2.3)
    if not K.lod:
        for i in range(7):
            z = rng.uniform(20, 160)
            th = rng.uniform(0, TAU)
            r = rng.uniform(4, 9)
            lump_rock(T, rng, surf(z, th, -r * 0.2), r, r * 0.85, r * 1.2, sub=1, rough=0.3, facet=0)
        th_d = a0 + 0.5 * TAU / NR
        od = Vector((math.cos(th_d), math.sin(th_d), 0))
        tg = Vector((-math.sin(th_d), math.cos(th_d), 0))
        P0 = surf(14, th_d, 0.2)
        arc = [P0 + tg * math.cos(ph) * 7 + Z * (9 + math.sin(ph) * 7) + od for ph in [i / 8 * math.pi for i in range(9)]]
        tube(T, arc, [1.8] * 9, 5, bark=0.1, cap0=True)
        for sgn in (-1, 1):
            tube(T, [P0 + tg * 7 * sgn + od - Z * 2, P0 + tg * 7 * sgn + od + Z * 9], [2.0, 1.8], 5, cap0=True, cap1=False)
        for i in range(-2, 3):
            x = i * 2.8
            hh = 9 + math.sqrt(max(49 - x * x, 1))
            box(W, P0 + tg * x + Z * hh * 0.5 + od * 0.4, (0.4, 1.4, hh * 0.5), fwd=od, faces="px,t")
        for sgn in (-1, 1):
            lantern(K, P0 + tg * 11 * sgn + Z * 13 + od * 3, 2.2, hang=1.5)
    else:
        th_d = a0 + 0.5 * TAU / NR
    # escalier
    rad = lambda z: tr(z) * 1.05 + 15 + 70 * math.exp(-z / 35)  # noqa: E731
    spiral_stair(K, cen, rad, 3.0, ZF - 13, th_d + 0.5, 2.6, width=10.0, tread=4.6)
    ro = tr(ZF - 13) * 1.12 + 30
    deck = ring_deck(K, ZF - 13, cen, tr(ZF - 13) * 0.96, ro, sectors=28, lamps=5)
    # chefs de file : trois fuseaux qui s'ecartent en V, branches laterales, plaques
    lumps = []
    plats = []
    nests = []
    top_pts = []
    F = cen(ZF)
    leaders = []
    for i in range(3):
        a = a0 + 0.6 + i * TAU / 3 + rs.uniform(-0.2, 0.2)
        dh = Vector((math.cos(a), math.sin(a), 0))
        pts, radii = grow(rs, F + dh * 2, dh * 0.42 + Z, 290 * rs.uniform(0.92, 1.08), 20, 3.5, 11, tropism=0.02, wiggle=0.05)
        leaders.append((a, dh, pts, radii))
        sel = pts[::3] + ([pts[-1]] if len(pts) % 3 != 1 else []) if K.lod else pts
        rr = radii[::3] + ([radii[-1]] if len(pts) % 3 != 1 else []) if K.lod else radii
        tube(T, sel, rr, 4 if K.lod else K.sd(9), bark=0.1, seed=i * 4.0)
        top_pts.append(pts[-1])
        add_plate(K, lumps, pts[-1] + Z * 14, rs.uniform(82, 96), nl=3)
        for t in (0.18, 0.3, 0.45, 0.62, 0.78):
            if rs.random() < 0.85:
                pS, tS, rS = sample(pts, radii, t)
                ang = rs.uniform(-1, 1) + math.atan2(dh.y, dh.x)
                dd = Vector((math.cos(ang), math.sin(ang), 0.2 + 0.1 * rs.random()))
                L = 200 * (1 - t * 0.5)
                p2, r2 = grow(rs, pS, dd, L, rS * 0.5, rS * 0.1, 6, tropism=0.01, wiggle=0.07)
                if not K.lod:
                    tube(T, p2, r2, K.sd(6), bark=0.1, seed=t * 11 + i)
                add_plate(K, lumps, p2[-1] + Z * 10, rs.uniform(54, 72), nl=2)
                if t < 0.5 and rs.random() < 0.7:
                    pm, tm, rm = sample(p2, r2, 0.55)
                    add_plate(K, lumps, pm + Z * 8, rs.uniform(28, 38), nl=2)
        pP, tP, rP = sample(pts, radii, 0.3)
        plats.append((pP + Z * (rP * 0.9), a))
        pN, tN, rN = sample(pts, radii, 0.52)
        nests.append((pN + Z * (rN * 0.9), a))
    # plateformes sur les fuseaux, cabanes, ponts
    for i, (pc, a) in enumerate(plats):
        deck_disc(K, pc, 17, sides=12, lamps=2)
        hut(K, pc + Z * 0.1, 7.5, 8.0, yaw=a + math.pi)
    for i in range(3):
        p1, p2 = plats[i][0], plats[(i + 1) % 3][0]
        h = Vector((p2.x - p1.x, p2.y - p1.y, 0)).normalized()
        bridge(K, p1 + h * 17 + Z * 0.3, p2 - h * 17 + Z * 0.3, 7.0, min((p2 - p1).length * 0.05, 8), lanterns=2)
        if not K.lod:
            pass
    for i, (pc, a) in enumerate(nests):
        nest(K, pc + Z * 0.4, 13)
        lantern(K, pc + Vector((math.cos(a) * 16, math.sin(a) * 16, 6)), 2.2, hang=1.5)
        heron(K, pc + Z * 5.5 + Vector((math.cos(a + 0.4) * 3, math.sin(a + 0.4) * 3, 0)), a + 0.5, 40)
    # passerelles en fer a cheval entre les nids et la terrasse basse
    for i, (pc, a) in enumerate(nests):
        q = deck[(i * 9 + 3) % len(deck)] if not K.lod else cen(ZF - 13) + Vector((math.cos(a), math.sin(a), 0)) * 50
        h = Vector((pc.x - q.x, pc.y - q.y, 0)).normalized()
        if (pc - q).length < 300:
            bridge(K, q + h * 0.5 + Z * 0.3, pc - h * 14 + Z * 0.3, 6.0, 6, lanterns=1, plank=3.6)
    for k in range(3):
        c = top_pts[k]
        if not K.lod:
            heron(K, c + Vector((0, 0, 24)) + Vector((rs.uniform(-12, 12), rs.uniform(-12, 12), 0)), rs.uniform(0, TAU), 36)
    add_plate(K, lumps, F + Z * 60, 44, nl=2)
    foliage_fill(K, lumps, int(17000 * K.q))
    if not K.lod:
        for _ in range(K.n(110)):
            c, rx, ry, rz = lumps[rng.randrange(len(lumps))]
            aa = rng.uniform(0, TAU)
            strand(B, rng, Vector(c) + Vector((math.cos(aa) * rx * 0.8, math.sin(aa) * ry * 0.8, -rz * 0.55)), rng.uniform(14, 40), 1.3)
    lantern(K, top_pts[0] + Z * 40, 9, hang=0.0)



# ----------------------------------------------------------------------------------------------
# 3. Phare des Brisants (Cote des Brisants, 220 studs)
# ----------------------------------------------------------------------------------------------

SPEC_PH = {"Wall": ((238, 234, 224), False), "Stone": ((154, 150, 142), False), "Rock": ((96, 100, 106), False),
           "Trim": ((38, 40, 46), False), "Accent": ((196, 54, 44), False), "Glow": ((255, 232, 150), False)}


def gable(p, c, hx, hy, hz, yaw=0.0, over=1.6, bottom=False):
    """Toit a deux pans : faitage le long de x local, egouts a z = c.z, faitage a c.z + hz."""
    m = Matrix.Rotation(yaw, 3, "Z")
    c = Vector(c)
    X_, Y_ = hx + over * 0.5, hy + over
    P = lambda x, y, z: c + m @ Vector((x, y, z))  # noqa: E731
    p.poly([P(-X_, -Y_, 0), P(X_, -Y_, 0), P(X_, 0, hz), P(-X_, 0, hz)])
    p.poly([P(X_, Y_, 0), P(-X_, Y_, 0), P(-X_, 0, hz), P(X_, 0, hz)])
    p.poly([P(hx, -hy, 0), P(hx, hy, 0), P(hx, 0, hz * 0.96)])
    p.poly([P(-hx, hy, 0), P(-hx, -hy, 0), P(-hx, 0, hz * 0.96)])


def build_phare(K):
    rs, rng = K.rs, K.rng
    Wl, S, Rk, Tm, Ac, G = (K.P[k] for k in ("Wall", "Stone", "Rock", "Trim", "Accent", "Glow"))
    lod = K.lod
    tr = lambda z: interp([(4, 36), (12, 34.5), (24, 28.2), (40, 23.6), (100, 19.6), (152, 17.2)], z)  # noqa: E731
    sub = 0 if lod else 2
    # --- recif ---
    lump_rock(Rk, rng, (0, 0, 2), 96, 84, 24, sub=sub, rough=0.2, facet=0 if lod else 10, ground=0)
    n = 6 if lod else 17
    for i in range(n):
        a = i * TAU / n + rs.uniform(-0.2, 0.2)
        d = rs.uniform(70, 125)
        big = i % 6 == 2
        rx = rs.uniform(13, 28) * (0.7 if big else 1)
        h = rs.uniform(30, 44) if big else rs.uniform(9, 20)
        lump_rock(Rk, rng, (math.cos(a) * d, math.sin(a) * d * 0.9, h * 0.15), rx, rx * rs.uniform(0.8, 1.1), h, sub=0 if lod else 1, rough=0.3, facet=0 if lod else 5, ground=0)
    if not lod:
        for i in range(9):
            a = rs.uniform(0, TAU)
            lump_rock(Rk, rng, (math.cos(a) * rs.uniform(40, 85), math.sin(a) * rs.uniform(40, 75), 14), rs.uniform(5, 10), rs.uniform(5, 10), rs.uniform(3, 6), sub=1, rough=0.35, facet=2, ground=0)
    # --- soubassement et fut ---
    blk = lambda th, z: 1 + (0.012 if int(th / TAU * 28 + 0.5 * (int(z / 4) % 2)) % 2 else -0.01)  # noqa: E731
    lathe(S, [(0, 38), (4, 36), (12, 34.5), (24, 28.2)], K.sd(28), mult=None if lod else blk, cap_top=False)
    if lod:
        lathe(S, [(0, 38), (24, 28.2)], 12, cap_top=False)
    bands = [(24, 58, Wl), (58, 86, Ac), (86, 114, Wl), (114, 136, Ac), (136, 152, Wl)]
    for za, zb, part in bands:
        if lod:
            rows = [(za, tr(za)), (zb, tr(zb))]
        else:
            rows, z = [], za
            while z < zb - 0.8:
                rows += [(z, tr(z) * 0.978), (z + 0.7, tr(z + 0.7))]
                z += 4.0
            rows.append((zb, tr(zb) * 0.978))
        lathe(part, rows, K.sd(28), cap_top=False)
        if not lod and za > 24:
            ring = [Vector((math.cos(k / 24 * TAU) * (tr(za) + 0.5), math.sin(k / 24 * TAU) * (tr(za) + 0.5), za)) for k in range(25)]
            tube(Tm, ring, [0.6] * 25, 4, cap1=False)
    # fenetres en spirale
    if not lod:
        for i in range(8):
            z = 36 + i * 15
            a = -1.2 + i * 1.35
            od = Vector((math.cos(a), math.sin(a), 0))
            tg = Vector((-math.sin(a), math.cos(a), 0))
            q = od * (tr(z) - 0.3) + Z * z
            box(Tm, q + od * 0.5, (0.5, 1.3, 3.2), fwd=od, faces="px")
            box(S, q + od * 0.3 - Z * 3.5, (1.0, 2.5, 0.45), fwd=od, faces="t,px,py,ny")
            for sg in (-1, 1):
                box(S, q + tg * 1.8 * sg + od * 0.2, (0.6, 0.55, 3.4), fwd=od, faces="px,t,py,ny")
            box(S, q + Z * 3.6 + od * 0.2, (0.7, 2.5, 0.55), fwd=od, faces="px,t,py,ny")
            if i % 3 == 1:
                lantern(K, q + od * 2.6 + tg * 4.5 + Z * 1.5, 1.7)
    # porte du fut (niveau de la galerie)
    # --- escalier exterieur en pierre ---
    cen0 = lambda z: Vector((0, 0, z))  # noqa: E731
    spiral_stair(K, cen0, lambda z: max(tr(z), 28) + 3.9, 12.0, 150.0, -1.05, 2.6, part="Stone", rail_part="Trim", width=7.0, tread=4.4, lamp_every=0, struts=False)
    # --- galerie ---
    lathe(S, [(140, 17.4), (145, 20.5), (149, 24.5), (152.2, 26.6)], K.sd(28), cap_top=False)
    lathe(S, [(152.2, 17.3), (152.2, 26.6)], K.sd(28), cap_top=False)
    lathe(S, [(152.2, 13), (158, 11.6)], K.sd(16), cap_top=True)
    if not lod:
        for k in range(14):
            a = k / 14 * TAU
            box(S, Vector((math.cos(a) * 21.5, math.sin(a) * 21.5, 144.5)), (1.0, 1.7, 3.2), fwd=Vector((math.cos(a), math.sin(a), 0)), ts=(1.0, 1.0))
        ring_hi = [Vector((math.cos(k / 28 * TAU) * 25.8, math.sin(k / 28 * TAU) * 25.8, 156.9)) for k in range(29)]
        ring_lo = [q - Z * 2.4 for q in ring_hi]
        tube(Tm, ring_hi, [0.42] * 29, 4, cap1=False)
        tube(Tm, ring_lo, [0.3] * 29, 4, cap1=False)
        for k in range(28):
            box(Tm, ring_lo[k] - Z * 0.1 - (ring_lo[k] - Vector((0, 0, ring_lo[k].z))).normalized() * 0.0 + Z * 0.0, (0.3, 0.3, 2.4), faces="px,nx,py,ny", up=Z) if False else None
            q = Vector((ring_hi[k].x, ring_hi[k].y, 154.5))
            box(Tm, q, (0.3, 0.3, 2.4), faces="px,nx,py,ny")
        for k in range(0, 28, 7):
            lantern(K, Vector((ring_hi[k].x, ring_hi[k].y, 160.5)), 2.4, hang=0.0)
    # --- lanterne ---
    lathe(G, [(158.6, 8.5), (183.5, 8.5)], 12, cap_top=True, cap_bot=False)
    if not lod:
        for k in range(12):
            a = (k + 0.5) / 12 * TAU
            box(Tm, Vector((math.cos(a) * 8.9, math.sin(a) * 8.9, 171)), (0.36, 0.36, 12.8), faces="px,nx,py,ny,t")
        for zz in (158.8, 171.0, 183.6):
            ring = [Vector((math.cos(k / 12 * TAU) * 8.9, math.sin(k / 12 * TAU) * 8.9, zz)) for k in range(13)]
            tube(Tm, ring, [0.5] * 13, 4, cap1=False)
    lathe(Ac, [(184, 11.8), (185.2, 12.5), (187.2, 10.6), (191, 7.6), (195, 4.2), (198.5, 1.6)], K.sd(16), apex=2.0)
    gem(Tm, Vector((0, 0, 200.5)), 2.0, 2.0, 2.2, 2.0, sides=6)
    tube(Tm, [Vector((0, 0, 201)), Vector((0, 0, 220))], [0.7, 0.3], 4)
    if not lod:
        box(Tm, Vector((0, 0, 212)), (5.5, 0.25, 1.0), faces="t,b,px,nx,py,ny", ts=(0.7, 1.0))
        box(Tm, Vector((-5.8, 0, 212)), (1.2, 0.25, 1.8), faces="t,b,px,nx,py,ny")
    # --- annexe (maison du gardien) ---
    ya = 200.0 / 180 * math.pi
    ca = Vector((math.cos(ya) * 49, math.sin(ya) * 49, 0))
    if not lod:
        yaw = ya + math.pi / 2
        m = Matrix.Rotation(yaw, 3, "Z")
        box(Wl, ca + Z * 8, (13, 9, 8.5), fwd=m @ X, faces="t,px,nx,py,ny")
        gable(Ac, ca + Z * 16.4, 13, 9, 7.5, yaw=yaw)
        door = m @ Vector((0, -9.05, 0)) + ca
        box(Tm, door + Z * 5.6, (0.5, 2.6, 5.6), fwd=(m @ -Y), faces="px")
        for sx in (-6.5, 6.5):
            wp = ca + m @ Vector((sx, -9.1, 9.5))
            box(G, wp, (0.35, 1.7, 2.0), fwd=(m @ -Y), faces="px")
            box(Tm, wp, (0.5, 2.5, 2.8), fwd=(m @ -Y), faces="px")
        box(S, ca + m @ Vector((6, 2, 21)), (2.0, 2.0, 5.0), fwd=m @ X, faces="t,px,nx,py,ny")
        for sx in (-1, 1):
            box(S, ca + m @ Vector((sx * 9.5, -10.5, 1.2)), (3.2, 1.2, 1.2), fwd=m @ X, faces="t,px,nx,py,ny")
        lantern(K, door + m @ Vector((0, -3.5, 12)), 2.2, hang=0.0)
    else:
        box(Wl, ca + Z * 8, (13, 9, 8.5), faces="t,px,nx,py,ny")
        gable(Ac, ca + Z * 16.4, 13, 9, 7.5, yaw=0.0)
    # --- bollards et bornes d'amarrage ---
    if not lod:
        for i in range(5):
            a = -1.9 + i * 0.35
            q = Vector((math.cos(a) * 58, math.sin(a) * 52, 6.0))
            tube(Tm, [q - Z * 4, q + Z * 2.4], [1.1, 0.9], 6)
            box(S, q - Z * 3, (2.2, 2.2, 3.0), faces="t,px,nx,py,ny")




# ----------------------------------------------------------------------------------------------
# 4. Kourgane du Premier Khan (Steppes d'Ocre, 180 studs)
# ----------------------------------------------------------------------------------------------

SPEC_KK = {"Rock": ((142, 136, 124), False), "Stone": ((184, 174, 150), False), "Moss": ((140, 152, 74), False),
           "Wood": ((120, 88, 58), False), "Trim": ((210, 166, 66), False), "Accent": ((178, 52, 40), False)}


def balbal(K, c, h, yaw):
    """Stele anthropomorphe de la steppe : pilier taille, tete, bras replies tenant une coupe."""
    S, Tm = K.P["Stone"], K.P["Trim"]
    c = Vector(c)
    d = Vector((math.cos(yaw), math.sin(yaw), 0))
    box(S, c + Z * h * 0.45, (h * 0.17, h * 0.12, h * 0.45), fwd=d, ts=(0.8, 0.85))
    if K.lod:
        return
    gem(S, c + Z * h * 1.0, h * 0.12, h * 0.1, h * 0.14, h * 0.03, sides=6)
    box(S, c + d * (h * 0.14) + Z * h * 0.6, (h * 0.05, h * 0.15, h * 0.04), fwd=d)
    box(Tm, c + d * (h * 0.2) + Z * h * 0.64, (h * 0.04, h * 0.04, h * 0.05), fwd=d, ts=(1.3, 1.3))
    box(Tm, c + d * (h * 0.172) + Z * h * 0.36, (h * 0.02, h * 0.13, h * 0.02), fwd=d, faces="px")


def statue_cavalier(K, xf):
    """Statue-cavalier en pierre taillee (cheval au pas, patte avant levee, cavalier a haut bonnet, etendard)."""
    S, Tm, Ac = K.P["Stone"], K.P["Trim"], K.P["Accent"]
    s = xf.s
    lod = K.lod
    sd = lambda n: max(4, n // 2) if lod else n  # noqa: E731

    def loftp(part, pts, ru, rv, sides, up=Y):
        loft_path(part, [xf.p(q) for q in pts], [r * s for r in ru], [r * s for r in rv], sd(sides), up_hint=xf.d(up))

    def limb(part, pts, rad, sides=6, **kw):
        tube(part, [xf.p(q) for q in pts], [r * s for r in rad], sd(sides), **kw)
    loftp(S, [(-21, 0, 37), (-14, 0, 37.5), (-4, 0, 37), (6, 0, 38), (14, 0, 39), (19, 0, 40)], [5.5, 8, 8.8, 8.5, 7.5, 6], [7, 10.5, 11.5, 11, 9.5, 8], 8)
    loftp(S, [(15, 0, 41), (21, 0, 50), (27, 0, 58), (32, 0, 63)], [6.5, 5.5, 4.6, 4.0], [8, 6.5, 5.2, 4.4], 7)
    loftp(S, [(31, 0, 62), (38, 0, 59), (45, 0, 53)], [3.8, 3.2, 2.6], [5, 4, 3.2], 6)
    limb(S, [(-14, 5, 33), (-11, 5.5, 21), (-16, 5.5, 14), (-14, 5.5, 5), (-13, 5.5, 0.6)], [5, 3.6, 2.6, 2.4, 2.5])
    limb(S, [(-14, -5, 33), (-11, -5.5, 21), (-16, -5.5, 14), (-14, -5.5, 5), (-13, -5.5, 0.6)], [5, 3.6, 2.6, 2.4, 2.5])
    limb(S, [(13, 5, 33), (14, 5.5, 20), (14, 5.5, 7), (15, 5.5, 0.6)], [4.2, 3.2, 2.4, 2.5])
    limb(S, [(13, -5, 33), (21, -5.5, 26), (18, -5.5, 17), (23, -5.5, 14)], [4.2, 3.2, 2.4, 2.5])
    limb(S, [(-21, 0, 40), (-29, 0, 32), (-33, 0, 19)], [3, 2.4, 1.5], 5)
    # cavalier
    loftp(S, [(-1, 0, 53), (-0.5, 0, 62), (0, 0, 70.5)], [5.5, 6, 7.5], [4, 4, 4.5], 7)
    gem(S, xf.p(1, 0, 77.5), 4.2 * s, 4.2 * s, 4.6 * s, 4.0 * s, sides=sd(7))
    cone(S, xf.p(1, 0, 80.5), 5.3 * s, 9 * s, sd(8), up=xf.d(Z))
    for sg in (-1, 1):
        limb(S, [(0, sg * 5, 53), (7, sg * 8, 48), (5, sg * 8.5, 38)], [3.6, 3.0, 2.2])
    limb(S, [(0, 6.5, 70), (6, 9.5, 64), (14, 5.5, 58)], [2.6, 2.2, 1.9], 5)
    limb(S, [(0, -6.5, 70), (6, -11, 70), (10, -11, 79)], [2.6, 2.2, 1.9], 5)
    limb(Tm, [(10, -11, 58), (10, -11, 100)], [0.9, 0.8], 5)
    cone(Tm, xf.p(10, -11, 100), 1.8 * s, 8 * s, 4, up=xf.d(Z))
    box(Tm, xf.p(0, 0, 53.4), (8.5 * s, 9.6 * s, 0.9 * s), fwd=xf.d(X), faces="t,px,nx,py,ny")
    if lod:
        return
    for sg in (-1, 1):
        box(Tm, xf.p(1, sg * 9.5, 46.5), (7 * s, 0.6 * s, 5.5 * s), fwd=xf.d(X))
        limb(Tm, [(43, sg * 1.5, 52), (28, sg * 4, 55), (15, 5.5 * sg, 57)], [0.35, 0.3, 0.3], 3)
        box(Tm, xf.p(36, sg * 3.6, 60), (0.6 * s, 0.4 * s, 3 * s), fwd=xf.d(X))
        cone(S, xf.p(31, sg * 2.2, 66), 1.1 * s, 4 * s, 4, up=xf.d(Z))
        box(S, xf.p(-14, sg * 5.5, 0.9), (3.0 * s, 2.5 * s, 1.0 * s), fwd=xf.d(X))
        box(S, xf.p(14.5, sg * 5.5, 0.9), (3.0 * s, 2.5 * s, 1.0 * s), fwd=xf.d(X))
    box(S, xf.p(45, 0, 52), (2.2 * s, 2.6 * s, 2.6 * s), fwd=xf.d(X), ts=(0.8, 0.8))
    box(Tm, xf.p(42, 0, 54.4), (0.6 * s, 3.0 * s, 0.5 * s), fwd=xf.d(X))
    gem(Tm, xf.p(17, 0, 40), 2.2 * s, 2.2 * s, 2.6 * s, 2.4 * s, sides=6)
    for i in range(6):
        t = i / 5
        a = Vector((15 + 16 * t, 0, 41 + 21 * t)) + Vector((0, 0, 4.8 - 0.8 * t))
        box(Ac, xf.p(a), (0.9 * s, 0.9 * s, 2.1 * s), fwd=xf.d(Vector((1, 0, -0.6))), ts=(0.7, 0.7))
    limb(Tm, [(1, 0, 80.5), (1, 0, 80.5)], [0.1, 0.1], 3) if False else None
    ring = [xf.p(1 + math.cos(k / 9 * TAU) * 5.4, math.sin(k / 9 * TAU) * 5.4, 81.2) for k in range(10)]
    tube(Tm, ring, [0.7 * s] * 10, 4, cap1=False)
    box(S, xf.p(5.3, 0, 77), (1.3 * s, 0.8 * s, 1.5 * s), fwd=xf.d(X))
    box(Tm, xf.p(-3, -6, 62), (1.4 * s, 1.4 * s, 5 * s), fwd=xf.d(X), up=xf.d(Vector((0, -0.2, 1))))
    for sg in (-1, 1):
        quad(S, xf.p(-1, sg * 7, 70), xf.p(-3, 0, 71), xf.p(-13, 0, 45), xf.p(-12, sg * 9, 47), two=True)
    for i in range(5):
        y = -11 + (i - 2) * 0.7
        pts = [xf.p(10.4, y, 98 - 4.5 * j) + xf.d(Vector((math.sin(j * 1.1 + i) * 1.2, 0, 0))) * s for j in range(5)]
        ribbon(Ac, pts, [1.3 * s] * 5, [xf.d(Vector((1, 0, 0)))] * 5, two=True)
    box(Tm, xf.p(10, -11, 98.5), (0.4 * s, 4 * s, 0.4 * s), fwd=xf.d(X))


def build_kourgane(K):
    rs, rng = K.rs, K.rng
    Rk, S, Ms, W, Tm, Ac = (K.P[k] for k in ("Rock", "Stone", "Moss", "Wood", "Trim", "Accent"))
    lod = K.lod
    H, R = 62.0, 135.0

    def mz(x, y):
        r = math.hypot(x, y)
        f = max(0.0, math.cos(min(max(r - 26, 0) / (R - 26), 1.0) * math.pi / 2)) ** 1.3
        return H * f + 3.0 * fbm3(Vector((x / 38, y / 38, 0.4)), 3.7, 2) * f * (1 if r > 28 else 0)

    NJ, NS = (5, 16) if lod else (16, 44)
    rings = []
    for j in range(1, NJ + 1):
        r = R * (j / NJ) ** 0.92
        rings.append([Ms.v((math.cos(k / NS * TAU) * r, math.sin(k / NS * TAU) * r, mz(math.cos(k / NS * TAU) * r, math.sin(k / NS * TAU) * r))) for k in range(NS)])
    ctr = Ms.v((0, 0, H))
    for k in range(NS):
        j = (k + 1) % NS
        Ms.face((ctr, rings[0][k], rings[0][j]))
    for a, b in zip(rings, rings[1:]):
        for k in range(NS):
            j = (k + 1) % NS
            Ms.face((a[k], b[k], b[j], a[j]))
    # bordure de pierres couchees, menhirs
    gap = lambda a: abs((a + math.pi / 2 + math.pi) % TAU - math.pi) < 0.2  # noqa: E731
    n = 10 if lod else 30
    for i in range(n):
        a = i * TAU / n + rs.uniform(-0.04, 0.04)
        if gap(a):
            continue
        d = Vector((math.cos(a), math.sin(a), 0))
        t = Vector((-d.y, d.x, 0))
        c = d * 121
        hz = rs.uniform(5, 9.5)
        box(Rk, Vector((c.x, c.y, mz(c.x, c.y) - 1 + hz)), (rs.uniform(5, 8), 3.4, hz), fwd=t, ts=(0.8, 0.7), shear=d * rs.uniform(0.5, 2.5))
    nm = 5 if lod else 10
    for i in range(nm):
        a = i * TAU / nm + 0.3
        if gap(a):
            continue
        d = Vector((math.cos(a), math.sin(a), 0))
        t = Vector((-d.y, d.x, 0))
        c = d * rs.uniform(84, 94)
        hz = rs.uniform(13, 21)
        w = rs.uniform(4.6, 6.4)
        lean = rs.uniform(-3, 3)
        zb = mz(c.x, c.y) - 3
        box(Rk, Vector((c.x, c.y, zb + hz)), (w, w * 0.62, hz), fwd=t, ts=(0.5, 0.62), shear=d * lean + Z * 0)
        if not lod:
            lump_rock(Rk, rng, Vector((c.x, c.y, zb + 2 * hz + 0.5)) + d * lean, w * 0.55, w * 0.4, w * 0.6, sub=1, rough=0.25, facet=2)
            for f, kind in ((0.62, i), (0.3, i + 3)):
                hyf = w * 0.62 * (1 + (0.62 - 1) * f) + lean * f
                glyph(Tm, Vector((c.x, c.y, zb)) + Z * (2 * hz * f) + d * (hyf) - t * (w * (1 - 0.5 * f) * 0.5), t, Z, d, kind, w * 1.0, w=0.7, lift=0.4)
    # escalier de la procession
    ns = 8 if lod else 33
    for i in range(ns):
        r = 125 - i * (97 / ns)
        z = mz(0, -r)
        box(S, Vector((0, -r, z - 1.4)), (1.8 * (97 / ns) / 3.1 + 0.8, 11, 3.2), fwd=-Y, faces="t,px")
        if not lod:
            for sg in (-1, 1):
                box(S, Vector((sg * 12.6, -r, z + 0.3)), (1.9, 1.0, 3.8), fwd=-Y, faces="t,px,nx,py,ny")
            if i % 3 == 1:
                for sg in (-1, 1):
                    balbal(K, Vector((sg * 18, -r, z - 1)), 11, math.pi / 2 * (-1) if sg > 0 else -math.pi / 2)
    if not lod:
        for i in range(7):
            for sg in (-1, 1):
                balbal(K, Vector((sg * 22, -(142 + i * 14), 0)), 13.5, -math.pi / 2)
    # plateforme sommitale et soubassement
    zt = H + 0.6
    fan_disc(S, Vector((0, 0, zt)), 30, 8 if lod else 20)
    if not lod:
        for k in range(20):
            a = k / 20 * TAU
            box(S, Vector((math.cos(a) * 29.4, math.sin(a) * 29.4, zt + 0.8)), (4.4, 1.9, 1.5), fwd=Vector((-math.sin(a), math.cos(a), 0)))
    box(S, Vector((0, 0, zt + 3.5)), (22, 22, 3.5))
    box(S, Vector((0, 0, zt + 10.5)), (16.5, 16.5, 3.5), ts=(0.95, 0.95))
    zb = zt + 14.0
    box(S, Vector((0, 0, zb + 1.0)), (16, 16, 1.0), faces="t,px,nx,py,ny")
    if not lod:
        box(Tm, Vector((0, 0, zt + 10.5)), (16.9, 16.9, 0.9), faces="px,nx,py,ny")
        for i in range(-3, 4):
            glyph(Tm, Vector((i * 5.6 - 2.2, -22.3, zt + 1.4)), X, Z, -Y, i + 2, 4.4, w=0.5, lift=0.2)
    zb += 2.0
    # palissade de pieux, mats, etendards
    for k in range(10 if lod else 26):
        a = k / (10 if lod else 26) * TAU
        if gap(a) or abs(((a + math.pi / 2 + math.pi) % TAU) - math.pi) < 0.35:
            continue
        q = Vector((math.cos(a) * 34, math.sin(a) * 34, zt))
        tube(W, [q, q + Z * (rs.uniform(10, 14))], [1.1, 0.95], 5 if not lod else 4, tip=1.8)
    for k in range(4):
        a = k * TAU / 4 + 0.78
        q = Vector((math.cos(a) * 40, math.sin(a) * 40, zt))
        tube(W, [q, q + Z * 22, q + Z * 46], [1.0, 0.8, 0.6], 4 if lod else 5, tip=1.2)
        if not lod:
            cone(Tm, q + Z * 46, 1.6, 7, 4)
            d = Vector((math.cos(a + 0.4), math.sin(a + 0.4), 0))
            pts = [q + Z * (42 - 0.3 * j) + d * (j * 3.2) + Vector((0, 0, math.sin(j * 1.3 + k) * 1.2)) for j in range(6)]
            nrm = d.cross(Z).normalized()
            ribbon(Ac, pts, [7 - 1.0 * j for j in range(6)], [nrm] * 6, two=True)
    statue_cavalier(K, Xf((0, 0, zb), -math.pi / 2 + 0.38, 1.05))
    # blocs eboules au pied
    if not lod:
        for i in range(8):
            a = rs.uniform(0, TAU)
            if gap(a):
                continue
            lump_rock(Rk, rng, Vector((math.cos(a) * rs.uniform(128, 150), math.sin(a) * rs.uniform(128, 150), 0)), rs.uniform(4, 9), rs.uniform(4, 8), rs.uniform(3, 6), sub=1, rough=0.3, facet=2, ground=-0.5)


# ----------------------------------------------------------------------------------------------
# 5. Sphinge Ensablee (Mer de Sable, 260 studs)
# ----------------------------------------------------------------------------------------------

SPEC_SP = {"Stone": ((218, 180, 122), False), "RockB": ((172, 130, 84), False), "Sand": ((236, 210, 154), False),
           "Trim": ((208, 168, 64), False), "Accent": ((44, 98, 160), False), "Glow": ((120, 238, 224), False)}


def build_sphinge(K):
    rs, rng = K.rs, K.rng
    S, Rb, Sd, Tm, Ac, G = (K.P[k] for k in ("Stone", "RockB", "Sand", "Trim", "Accent", "Glow"))
    lod = K.lod
    st = [(-215, 34, 42, 34), (-190, 56, 66, 42), (-140, 68, 76, 52), (-80, 66, 72, 56), (-20, 62, 68, 62), (40, 60, 66, 70), (85, 56, 62, 82)]
    xs = [q[0] for q in st]

    def prof(x):
        x = max(xs[0], min(xs[-1], x))
        for a, b in zip(st, st[1:]):
            if x <= b[0]:
                t = (x - a[0]) / (b[0] - a[0])
                return tuple(a[i] + (b[i] - a[i]) * t for i in (1, 2, 3))
        return st[-1][1:]

    def flank(x, z):
        ru, rv, zc = prof(x)
        return ru * math.sqrt(max(0.0, 1 - ((z - zc) / rv) ** 2))
    loft_path(S, [Vector((q[0], 0, q[3])) for q in st], [q[1] for q in st], [q[2] for q in st], K.sd(12), up_hint=Y)
    for sy in (-1, 1):
        lump_rock(S, rng, (-150, sy * 56, 52), 58, 32, 52, sub=0 if lod else 1, rough=0.12, facet=0 if lod else 3)
        tube(S, [Vector(q) for q in [(55, sy * 48, 85), (110, sy * 44, 50), (165, sy * 40, 26), (205, sy * 38, 14)]], [30, 25, 22, 20], K.sd(9))
        lump_rock(S, rng, (222, sy * 38, 12), 36, 23, 17, sub=0 if lod else 1, rough=0.1, facet=0 if lod else 3, ground=0)
        if not lod:
            for k in range(4):
                gem(S, Vector((252, sy * 38 + (k - 1.5) * 10.5, 7)), 6.5, 5.3, 8, 0, sides=6)
    tube(S, [Vector(q) for q in [(-212, 0, 26), (-234, 30, 22), (-212, 66, 20), (-170, 78, 18)]], [10, 9, 8, 7], K.sd(6))
    # cou et tete
    loft_path(S, [Vector(q) for q in [(80, 0, 95), (95, 0, 130), (106, 0, 165)]], [50, 40, 34], [46, 38, 32], K.sd(10), up_hint=Y)
    lump_rock(S, rng, (110, 0, 200), 40, 36, 50, sub=0 if lod else 2, rough=0.06, facet=0 if lod else 2)
    lump_rock(S, rng, (140, 0, 180), 24, 25, 17, sub=0 if lod else 1, rough=0.08, facet=0)
    box(S, Vector((158, 0, 190)), (7, 5, 12), ts=(0.6, 0.7))
    rp = lambda z: interp([(215, 38), (226, 40.5), (240, 37.5), (252, 26), (260, 10), (264, 2)], z)  # noqa: E731
    lathe(S, [(z, rp(z)) for z in (222, 228, 234, 240, 246, 252, 258, 262)], K.sd(16), cxy=lambda z: (110, 0), apex=3)
    for sy in (-1, 1):
        up_ = Vector((0, sy * 0.28, 1)).normalized()
        c = Vector((100, sy * 46, 176))
        box(S, c, (10, 5, 36), fwd=X, up=up_)
        if not lod:
            for k in range(6):
                box(Ac, c + up_ * (k * 12 - 30), (10.3, 5.4, 2.4), fwd=X, up=up_)
    box(S, Vector((70, 0, 188)), (12, 32, 34))
    if not lod:
        for z0 in (228, 236, 244):
            lathe(Ac, [(z0, rp(z0) * 1.025), (z0 + 3, rp(z0 + 3) * 1.025)], 16, cxy=lambda z: (110, 0), cap_top=False)
        for sy in (-1, 1):
            gem(G, Vector((147, sy * 16, 208)), 2.4, 6.2, 3.4, 3.2, sides=4)
            box(Tm, Vector((147, sy * 16, 213.5)), (2.2, 8.5, 1.3), fwd=X, up=Z)
            box(Tm, Vector((147.5, sy * 21, 206)), (1.8, 1.0, 5.5), fwd=X)
        box(Rb, Vector((151, 0, 175.5)), (1.8, 12, 0.9))
        box(Tm, Vector((150, 0, 158)), (5, 5, 19), ts=(0.7, 0.7))
        tube(Tm, [Vector(q) for q in [(152, 0, 216), (158, 0, 226), (156, 0, 236), (160, 0, 243)]], [2.6, 2.2, 2.0, 1.6], 5)
        gem(Tm, Vector((160, 0, 246)), 3.4, 4.0, 4.5, 2.0, sides=6)
        gem(G, Vector((152, 0, 150)), 4.5, 4.5, 6, 6, sides=4)
        lathe(Tm, [(148, 50), (152, 58), (158, 62.5), (166, 56)], 18, cxy=lambda z: (96, 0), cap_top=False)
        lathe(Ac, [(155.5, 60.6), (158.5, 62.9)], 18, cxy=lambda z: (96, 0), cap_top=False)
    # gravures : rangees de glyphes incrustes le long des flancs
    if not lod:
        for sy in (-1, 1):
            for z0, kind0 in ((60, 0), (80, 3)):
                for i, x in enumerate(range(-195, 62, 17)):
                    f = flank(x, z0 + 5)
                    if f < 20:
                        continue
                    glyph(Tm, Vector((x - 6 * sy, sy * (flank(x, z0 + 5) + 0.3), z0)), X * sy, Z, Vector((0, sy, 0)), kind0 + i, 11, w=0.9)
            for z0 in (50, 98):
                pts = [Vector((x, sy * (flank(x, z0) + 0.4), z0)) for x in range(-200, 70, 18)]
                ribbon(Tm, pts, [1.2] * len(pts), [Vector((0, sy, 0))] * len(pts))
    # avant-cour : dalle, marches, obelisque brise, colonnes, blocs tombes
    box(Rb, Vector((300, 0, 3)), (70, 105, 3.0), faces="t,px,py,ny,nx")
    for i in range(3):
        box(Rb, Vector((368 + i * 7, 0, 1.6 - i * 0.4)), (4.5, 40 - i * 4, 1.6 - i * 0.2), faces="t,px")
    if not lod:
        for i, x in enumerate(range(262, 340, 12)):
            glyph(Tm, Vector((x, -104.4, 4.6)), X, Z, -Y, i, 8, w=0.7, lift=0.2)
    box(S, Vector((290, 150, 40)), (7, 7, 40), ts=(0.6, 0.6))
    box(S, Vector((290, 150, 83)), (4.2, 4.2, 4), ts=(0.0001, 0.0001)) if False else None
    for i, (x, y, h) in enumerate(((270, -135, 36), (300, -148, 22), (260, 130, 14), (320, 60, 28))):
        tube(S, [Vector((x, y, 3)), Vector((x, y, 3 + h))], [8, 7.2], K.sd(10))
        if not lod:
            tube(Rb, [Vector((x, y, 3 + h)), Vector((x + 3, y, 6 + h))], [8, 6], K.sd(10), cap0=False)
    if not lod:
        for i in range(14):
            x, y = rs.uniform(150, 360), rs.uniform(-170, 170)
            if abs(y) < 55 and x < 280:
                continue
            a = rs.uniform(0, TAU)
            hx, hy, hz = rs.uniform(5, 12), rs.uniform(4, 9), rs.uniform(3, 7)
            box(S if i % 2 else Rb, Vector((x, y, hz * 0.4)), (hx, hy, hz), fwd=Vector((math.cos(a), math.sin(a), 0)), up=Vector((rs.uniform(-.25, .25), rs.uniform(-.25, .25), 1)))
        # eclats de roche
        for i in range(10):
            lump_rock(Rb, rng, (rs.uniform(-260, 300), rs.uniform(-200, 200), 0), rs.uniform(5, 12), rs.uniform(5, 10), rs.uniform(3, 8), sub=1, rough=0.3, facet=2, ground=0)
    # sable : champ de hauteur (dunes, derive contre le flanc, ondulations) qui ensable le corps
    NR_, NS_ = (7, 20) if lod else (28, 60)

    def hsand(x, y):
        e = math.sqrt(((x - 40) / 400) ** 2 + (y / 290) ** 2)
        f = 1 - smoothstep(0.78, 1.0, e)
        h = 9 + 15 * fbm3(Vector((x / 110, y / 110, 1.1)), 4.4, 3) + 3.0 * math.sin(x * 0.07 + y * 0.03 + 1.7 * noise.noise(Vector((x / 80, y / 80, 0.0))))
        h += 70 * math.exp(-((y + 66) / 56) ** 2) * smoothstep(-235, -140, x) * (1 - smoothstep(-30, 75, x))
        h += 46 * math.exp(-((y - 70) / 44) ** 2) * smoothstep(-220, -120, x) * (1 - smoothstep(-60, 30, x))
        h += 18 * math.exp(-(((x + 230) / 50) ** 2 + (y / 90) ** 2))
        h -= 14 * math.exp(-(((x - 260) / 85) ** 2 + (y / 100) ** 2))
        return max(0.0, h * f)
    rings = []
    for j in range(1, NR_ + 1):
        u = (j / NR_) ** 0.85
        ring = []
        for k in range(NS_):
            th = k / NS_ * TAU
            x, y = 40 + u * 405 * math.cos(th), u * 295 * math.sin(th)
            ring.append(Sd.v((x, y, hsand(x, y))))
        rings.append(ring)
    ctr = Sd.v((40, 0, hsand(40, 0)))
    for k in range(NS_):
        Sd.face((ctr, rings[0][k], rings[0][(k + 1) % NS_]))
    for a_, b_ in zip(rings, rings[1:]):
        for k in range(NS_):
            j = (k + 1) % NS_
            Sd.face((a_[k], b_[k], b_[j], a_[j]))


# #@@BUILDERS@@

# ----------------------------------------------------------------------------------------------
# Registre, export, LOD, manifeste, apercu
# ----------------------------------------------------------------------------------------------

MODELS = [
    dict(name="Repere_ArbreMonde", label="Arbre-Monde 900", spec=SPEC_AM, build=build_arbre_monde, height=900.0, region="val_d_aube",
         biomes=["prairie_vallonnee", "bocage_agricole", "foret_feuillus", "vallee_fluviale"], fb=18000,
         notes="Arbre colossal : tronc cannele a racines-arches et contreforts, couronne en 5 etages de plaques, terrasses, ponts de cordes, cabanes, escalier en colimacon (marches de 2,6), cascades de seve Glow."),
]
MODELS.append(dict(name="Repere_CimeHerons", label="Cime des Herons 450", spec=SPEC_CH, build=build_cime, height=450.0, region="marches_sylvestres",
                   biomes=["foret_feuillus", "foret_coniferes", "taiga"],
                   notes="Arbre geant : tronc a contreforts, escalier en colimacon, terrasse a la fourche, trois fuseaux en V, plaques de feuillage, nids de brindilles, herons geants, passerelles, cabanes."))
MODELS.append(dict(name="Repere_PharBrisants", label="Phare des Brisants 220", spec=SPEC_PH, build=build_phare, height=220.0, region="cote_des_brisants",
                   biomes=["cote_rocheuse", "recifs", "plages_dunes_cotieres", "fjords"],
                   notes="Tour a bandes blanches et rouges sur un recif : soubassement en pierre, assises en relief, fenetres en spirale, escalier exterieur en colimacon, galerie a balustrade, lanterne Glow, toit, girouette, maison du gardien."))
MODELS.append(dict(name="Repere_KourganeKhan", label="Kourgane du Khan 180", spec=SPEC_KK, build=build_kourgane, height=180.0, region="steppes_d_ocre",
                   biomes=["steppe", "savane", "prairie_vallonnee"],
                   notes="Tertre monumental couvert d'herbe, bordure de pierres couchees, menhirs graves, escalier de procession borde de steles anthropomorphes (balbals), palissade, etendards, statue-cavalier en pierre sur soubassement a incrustations d'or."))
MODELS.append(dict(name="Repere_SphingeSable", label="Sphinge Ensablee 260", spec=SPEC_SP, build=build_sphinge, height=260.0, region="mer_de_sable",
                   biomes=["desert_dunes", "desert_rocheux", "salines"], rot=-math.pi / 2, center=(None, None),
                   notes="Statue colossale de lionne a coiffe rayee, a demi enfouie : derive de sable contre le flanc, pattes et griffes, tete aux yeux Glow, collier, glyphes incrustes le long des flancs, avant-cour dallee, obelisque et colonnes brisees."))
# #@@MODELS@@


def build_model(m, fast, lod):
    q = 0.6 if fast else 1.0
    for _ in range(6):
        K = Kit(m["name"], m["spec"], lod=lod, q=q)
        m["build"](K)
        if m.get("rot"):
            rotate_model(K, m["rot"])
        if m.get("center"):
            center_xy(K, *m["center"])
        fit_height(K, m["height"]) if m.get("fit", True) else None
        tris = K.tris()
        if lod or (max(tris.values()) <= PART_TRI_LIMIT):
            return K, tris, q
        q *= 0.85
        print(f"   budget depasse {tris}, q={q:.2f}")
    raise RuntimeError(m["name"] + ": budget impossible")


def snapshot(K):
    return {k: (p.rgb, [[tuple(v.co) for v in f.verts] for f in p.bm.faces]) for k, p in K.P.items() if not p.empty()}


def bbox_of(snap):
    pts = [c for _, faces in snap.values() for f in faces for c in f]
    xs, ys, zs = zip(*pts)
    return (min(xs), max(xs), min(ys), max(ys), min(zs), max(zs))


def export_k(K, name, fname):
    reset()
    instantiate(K.P, name)
    export_glb(os.path.join(OUT, fname))


def update_manifest(entries, partial):
    path = os.path.join(OUT, "manifeste.json")
    old = {}
    if partial and os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            old = {e["nom"]: e for e in json.load(f).get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    data = {"version": 1, "domaine": "reperes_a", "unite": "1 unite = 1 stud, pied en (0,0,0), Z haut dans Blender (GLB : Y haut), face avant vers -Y",
            "pieces": {"Trunk": "tronc, branches, racines", "Foliage_A": "feuillage sombre", "Foliage_B": "feuillage clair", "Wood": "charpente, ponts, escaliers",
                       "Accent": "fleurs, nids, oiseaux, bandes peintes, etoffes", "Glow": "lumieres (futur Neon)", "Wall": "mur", "Stone": "pierre taillee",
                       "Rock": "roche brute", "RockB": "roche, autre ton", "Moss": "couvert herbeux", "Sand": "sable", "Trim": "ferrures, metal, ornements"},
            "modeles": [old[m["name"]] for m in MODELS if m["name"] in old]}
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)


def make_scene(res, samples):
    reset()
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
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
    gm = bpy.data.meshes.new("sol")
    s = 20000
    gm.from_pydata([(-s, -s, -0.2), (s, -s, -0.2), (s, s, -0.2), (-s, s, -0.2)], [], [(0, 1, 2, 3)])
    mat = bpy.data.materials.new("sol")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*[srgb_to_linear(v / 255) for v in (150, 146, 128)], 1)
    gm.materials.append(mat)
    scene.collection.objects.link(bpy.data.objects.new("sol", gm))
    return scene


def place(snap, name, loc, scale, center):
    parts = {}
    for k, (rgb, faces) in snap.items():
        pt = Part(k, rgb)
        for f in faces:
            pt.poly([Vector(((x - center[0]) * scale, (y - center[1]) * scale, z * scale)) for x, y, z in f])
        parts[k] = pt
    root = instantiate(parts, name, loc)
    for ob in root.children:
        if ob.name.startswith("Glow") and ob.data.materials:
            bsdf = ob.data.materials[0].node_tree.nodes["Principled BSDF"]
            col = bsdf.inputs["Base Color"].default_value
            bsdf.inputs["Emission Color"].default_value = col
            bsdf.inputs["Emission Strength"].default_value = 3.0


def label(text, loc, size):
    cu = bpy.data.curves.new("t_" + text, "FONT")
    cu.body = text
    cu.size = size
    cu.align_x = "CENTER"
    ob = bpy.data.objects.new("t_" + text, cu)
    ob.location = loc
    ob.rotation_euler = (math.radians(70), 0, 0)
    mat = bpy.data.materials.new("txt")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.01, 0.01, 0.01, 1)
    cu.materials.append(mat)
    bpy.context.scene.collection.objects.link(ob)


def render_sheet(items, path, fast):
    """Planche : modeles ramenes a la meme hauteur apparente (tailles reelles dans le libelle et le manifeste)."""
    res = (1100, 620) if fast else (1600, 900)
    scene = make_scene(res, 6 if fast else 22)
    T = 10.0
    cell = T * 1.5
    n = len(items)
    rowsplit = [3, n - 3] if n > 3 else [n]
    el = math.radians(26)
    rowgap = T * 1.25 / math.sin(el)
    i = 0
    for r, cnt in enumerate(rowsplit):
        for c in range(cnt):
            nm, lab, snap, box_ = items[i]
            i += 1
            s = T / max(box_[5], (box_[1] - box_[0]) * 0.7, (box_[3] - box_[2]) * 0.7)
            x0 = (c - (cnt - 1) / 2) * cell
            y0 = -r * rowgap
            place(snap, nm, (x0, y0, 0), s, ((box_[0] + box_[1]) / 2, (box_[2] + box_[3]) / 2))
            label(lab, (x0, y0 - T * 0.32, 0.0), 0.62)
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(3 * cell * 1.02, (len(rowsplit) * T * 1.25 + T * 0.3) * res[0] / res[1])
    tgt = Vector((0, -(len(rowsplit) - 1) * rowgap / 2, T * 0.5 - (len(rowsplit) - 1) * T * 0.25))
    cam.location = tgt + Vector((0, -math.cos(el), math.sin(el))) * 300
    cam.rotation_euler = (tgt - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 2000
    scene.collection.objects.link(cam)
    scene.camera = cam
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def render_view(snap, name, box_, path, az, el, zoom, fast, center=None):
    """Vue de controle d'un seul modele (perspective), a l'echelle reelle."""
    res = (1100, 620) if fast else (1600, 900)
    scene = make_scene(res, 8 if fast else 24)
    place(snap, name, (0, 0, 0), 1.0, ((box_[0] + box_[1]) / 2, (box_[2] + box_[3]) / 2))
    size = max(box_[5], box_[1] - box_[0], box_[3] - box_[2])
    tgt = Vector(center) if center else Vector((0, 0, box_[5] * 0.45))
    dist = size * 1.5 / zoom
    a, e = math.radians(az), math.radians(el)
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.lens = 40
    cam.data.clip_end = 100000
    cam.data.clip_start = 0.5
    cam.location = tgt + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist
    cam.rotation_euler = (tgt - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def cli():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []

    def val(n, d=None):
        return a[a.index(n) + 1] if n in a and a.index(n) + 1 < len(a) else d
    only = {s for s in (val("--only") or "").split(",") if s}
    return dict(only=only or None, no_render="--no-render" in a, fast="--fast" in a, prev=val("--prev-out", PREVIEW), view=val("--view"))


def main():
    t0 = time.time()
    opt = cli()
    os.makedirs(OUT, exist_ok=True)
    names = [m["name"] for m in MODELS]
    short = {m["name"].split("_", 1)[1].lower(): m["name"] for m in MODELS}
    only = None
    if opt["only"]:
        only = {short.get(s.lower(), s) for s in opt["only"]}
        assert only <= set(names), f"modeles inconnus : {sorted(only - set(names))}"
    if opt["view"]:
        parts = opt["view"].split(":")
        m = next(mm for mm in MODELS if mm["name"] == short.get(parts[0].lower(), parts[0]))
        K, tris, q = build_model(m, opt["fast"], lod="lod" in parts[0].lower() or "--lod" in sys.argv)
        snap = snapshot(K)
        f = lambda i, d: float(parts[i]) if len(parts) > i and parts[i] else d  # noqa: E731
        cen = tuple(float(x) for x in parts[4].split(",")) if len(parts) > 4 else None
        render_view(snap, m["name"], bbox_of(snap), opt["prev"], f(1, 20), f(2, 18), f(3, 1.0), opt["fast"], cen)
        print("vue", opt["prev"], tris)
        return
    entries, sheet = [], []
    for m in MODELS:
        if only and m["name"] not in only:
            continue
        t1 = time.time()
        K, tris, q = build_model(m, opt["fast"], lod=False)
        snap = snapshot(K)
        box_ = bbox_of(snap)
        colors = {k: list(p.rgb) for k, p in K.P.items() if not p.empty()}
        export_k(K, m["name"], m["name"] + ".glb")
        KL, ltris, _ = build_model(m, opt["fast"], lod=True)
        export_k(KL, m["name"], m["name"] + "_LOD1.glb")
        total = sum(tris.values())
        entries.append({
            "nom": m["name"], "fichier": m["name"] + ".glb", "lod_fichier": m["name"] + "_LOD1.glb", "region": m["region"],
            "triangles": {"total": total, **tris}, "triangles_lod1": {"total": sum(ltris.values()), **ltris},
            "taille": [round(box_[1] - box_[0], 1), round(box_[3] - box_[2], 1), round(box_[5] - box_[4], 1)],
            "couleurs_defaut": colors, "biomes": m["biomes"], "notes": m["notes"] + (" [mode rapide]" if opt["fast"] else ""),
        })
        sheet.append((m["name"], m["label"], snap, box_))
        print(f"{m['name']:22s} {total:6d} tris (max piece {max(tris.values())})  LOD {sum(ltris.values()):5d}  taille {entries[-1]['taille']}  {tris}  {time.time() - t1:4.1f}s", flush=True)
    update_manifest(entries, partial=bool(only))
    print(f"== {len(entries)} modeles, {time.time() - t0:.0f}s")
    if not opt["no_render"]:
        if only and len(sheet) != len(MODELS):
            print("planche non regeneree (--only) ; utiliser --view pour un controle")
        else:
            render_sheet(sheet, opt["prev"], opt["fast"])
            print("apercu", opt["prev"], f"{time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
