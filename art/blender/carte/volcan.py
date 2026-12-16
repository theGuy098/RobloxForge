"""Décor des biomes volcaniques d'Orrevane : 36 modèles procéduraux (Blender 5.3, bpy).

Usage (toujours via le limiteur) :
    bash tools/blender_run.sh art/blender/carte/volcan.py -- --fast
    bash tools/blender_run.sh art/blender/carte/volcan.py -- --only volcan_cone_150,forge_naturelle --no-render

Options : --only a,b (noms exacts ou préfixes) · --no-render · --fast (pas de LOD, aperçu réduit).
Sorties : art/export/carte/volcan/<nom>.glb, <nom>_LOD1.glb, manifeste.json ; art/preview/carte/volcan.png.

Convention : 1 unité = 1 stud, Z haut, origine au centre de la base (base à z = 0).
Pièces (une pièce = un matériau uniforme, nœuds nommés) :
    Rock, RockB   masses de roche (deux tons)      Glow    lave, braises (Neon en jeu)
    Accent        soufre, dépôts minéraux, cristaux  Ash     cendre, suie
    Sand          travertin, sable brûlé            Glass   verre de foudre, eau (translucide en jeu)
    Snow          vapeur, jet blanc
Les cônes : le nombre du nom (150, 400, 900) est le diamètre de base en studs, hauteur ~ 0,5 x diamètre.
"""
import json
import math
import os
import random
import struct
import sys
import zlib

import bmesh
import bpy
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from common import reset  # noqa: E402
from trees import Part, export_glb, grow, instantiate, rot_about, sample, tetra, tube  # noqa: E402

ART = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ART, "export", "carte", "volcan")
PREVIEW = os.path.join(ART, "preview", "carte", "volcan.png")
TAU = math.tau
PIECE_MAX, MODEL_MAX = 10000, 20000

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
FAST = "--fast" in ARGS
NO_RENDER = "--no-render" in ARGS
ONLY = set(ARGS[ARGS.index("--only") + 1].split(",")) if "--only" in ARGS else None
NO_MANIFEST = "--no-manifest" in ARGS
if "--prev" in ARGS:
    PREVIEW = ARGS[ARGS.index("--prev") + 1]

PAL = {
    "Rock": (56, 50, 54), "RockB": (74, 66, 62), "Glow": (255, 112, 24), "Accent": (226, 198, 46),
    "Ash": (82, 78, 78), "Sand": (218, 202, 168), "Glass": (96, 186, 196), "Snow": (244, 244, 248),
}

# ----------------------------------------------------------------------------------------------
# Outils
# ----------------------------------------------------------------------------------------------


class Model:
    def __init__(self, name, biomes, notes, pal=None):
        self.name, self.biomes, self.notes = name, biomes, notes
        self.rng = random.Random(f"{name}-1")
        self.seed = (zlib.crc32(name.encode()) % 997) / 7.0
        self.pal = dict(PAL)
        self.pal.update(pal or {})
        self.parts = {}

    def P(self, k):
        if isinstance(k, Part):
            return k
        if k not in self.parts:
            self.parts[k] = Part(k, self.pal[k])
        return self.parts[k]


def ss(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def fbm(x, y=0.0, z=0.0, sd=0.0, octv=3, gain=0.5):
    off = Vector((sd * 1.31, sd * 2.17, sd * 0.73))
    a, f, tot, norm = 1.0, 1.0, 0.0, 0.0
    for _ in range(octv):
        tot += a * noise.noise(Vector((x * f, y * f, z * f)) + off)
        norm += a
        a *= gain
        f *= 2.07
    return tot / norm


def angdiff(a, b):
    return (a - b + math.pi) % TAU - math.pi


def newell(pts):
    n = Vector()
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        n.x += (a.y - b.y) * (a.z + b.z)
        n.y += (a.z - b.z) * (a.x + b.x)
        n.z += (a.x - b.x) * (a.y + b.y)
    return n


def face(part, pts, ref=None, up=False):
    """Polygone orienté : up = normale vers le haut ; ref = normale à l'opposé du point ref."""
    pts = [Vector(p) for p in pts]
    n = newell(pts)
    if n.length < 1e-6:
        return
    if up:
        if n.z < 0:
            pts.reverse()
    elif ref is not None:
        c = sum(pts, Vector()) / len(pts)
        if n.dot(c - ref) < 0:
            pts.reverse()
    part.poly(pts)


def rock(M, part, c, r, squash=0.75, rough=0.3, sub=1, stretch=(1.0, 1.0), yaw=0.0, sink=0.3,
         top=None, thr=0.6, alt=None):
    """Rocher à facettes (icosphère bruitée, fond plat). top : pièce des faces tournées vers le haut ; alt : (pièce, proba)."""
    rng = M.rng
    P = M.P(part)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=1.0)
    sd = rng.uniform(0, 50)
    cs, sn = math.cos(yaw), math.sin(yaw)
    cc = Vector(c)
    pos = {}
    for v in bm.verts:
        d = v.co.normalized()
        k = 1 + rng.uniform(-rough, rough) * 0.55 + noise.noise(d * 1.8 + Vector((sd, sd, sd))) * rough
        p = Vector((d.x * k * stretch[0], d.y * k * stretch[1], max(d.z * k * squash, -sink * squash)))
        p = Vector((p.x * cs - p.y * sn, p.x * sn + p.y * cs, p.z))
        pos[v] = cc + p * r
    for f in bm.faces:
        pts = [pos[v] for v in f.verts]
        tgt = P
        if top is not None or alt is not None:
            n = newell(pts).normalized()
            if top is not None and n.z > thr:
                tgt = M.P(top)
            elif alt is not None and rng.random() < alt[1]:
                tgt = M.P(alt[0])
        face(tgt, pts, ref=cc)
    bm.free()


def prism(M, part, a, b, r, sides=6, jit=0.06, r2=None, slant=0.0, ang0=0.0, caps=(True, True), apex=None):
    """Prisme/tronc de cône de a vers b (colonne basaltique, cristal, os). apex : pointe au lieu du chapeau."""
    rng = M.rng
    P = M.P(part)
    a, b = Vector(a), Vector(b)
    t = (b - a)
    if t.length < 1e-6:
        return None
    t.normalize()
    u = t.orthogonal().normalized()
    v = t.cross(u)
    ra, rb = [], []
    rr2 = r if r2 is None else r2
    for k in range(sides):
        ang = ang0 + TAU * k / sides
        d = u * math.cos(ang) + v * math.sin(ang)
        j = 1 + rng.uniform(-jit, jit)
        ra.append(a + d * r * j)
        rb.append(b + d * rr2 * j + t * (slant * r * math.cos(ang - 0.7)))
    for k in range(sides):
        j = (k + 1) % sides
        P.poly([ra[k], ra[j], rb[j], rb[k]])
    if apex is not None:
        ap = Vector(apex)
        for k in range(sides):
            P.poly([rb[k], rb[(k + 1) % sides], ap])
    elif caps[1]:
        P.poly(rb)
    if caps[0]:
        P.poly(list(reversed(ra)))
    return ra, rb


def ring_pts(cx, cy, z, rx, ry, n, fn=None, th0=0.0):
    out = []
    for k in range(n):
        a = th0 + TAU * k / n
        m = fn(a) if fn else 1.0
        out.append(Vector((cx + math.cos(a) * rx * m, cy + math.sin(a) * ry * m, z)))
    return out


def polar_patch(M, cx, cy, rmax, nr, ns, zfn, colfn, ragged=0.0, sd=0.0):
    """Disque polaire (sol, monticule) : zfn(r, th) -> z ; colfn(centre) -> nom de pièce."""
    nr, ns = nr * 2, int(ns * 1.5)  # maillage fin : bords de patchs de teinte moins marqués
    rings = []
    for k in range(nr + 1):
        r = rmax * k / nr
        ring = []
        for j in range(ns):
            th = TAU * j / ns
            m = 1 + ragged * (k / nr) ** 2 * fbm(math.cos(th) * 1.5, math.sin(th) * 1.5, 0.3, sd, 3) * 2
            rr = r * m
            ring.append(Vector((cx + math.cos(th) * rr, cy + math.sin(th) * rr, zfn(rr, th))))
        rings.append(ring)
    for k in range(nr):
        for j in range(ns):
            jj = (j + 1) % ns
            if k == 0:
                pts = [rings[0][j], rings[1][j], rings[1][jj]]
            else:
                pts = [rings[k][j], rings[k + 1][j], rings[k + 1][jj], rings[k][jj]]
            c = sum(pts, Vector()) / len(pts)
            face(M.P(colfn(c)), pts, up=True)


def grid_surface(M, xs, ys, hfn, colfn):
    V = [[Vector((x, y, hfn(x, y))) for y in ys] for x in xs]
    for i in range(len(xs) - 1):
        for j in range(len(ys) - 1):
            pts = [V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]]
            c = sum(pts, Vector()) / 4
            face(M.P(colfn(c, pts)), pts, up=True)


def blob(M, part, c, r, rough=0.22, sub=1):
    rock(M, part, c, r, squash=1.0, rough=rough, sub=sub, sink=5.0)


def ring_flat(M, part, c, r_in, r_out, n=28, both=True, sd=0.0):
    c = Vector(c)
    for k in range(n):
        a0, a1 = TAU * k / n, TAU * (k + 1) / n
        pts = [c + Vector((math.cos(a0) * r_in, math.sin(a0) * r_in, 0)), c + Vector((math.cos(a0) * r_out, math.sin(a0) * r_out, 0)),
               c + Vector((math.cos(a1) * r_out, math.sin(a1) * r_out, 0)), c + Vector((math.cos(a1) * r_in, math.sin(a1) * r_in, 0))]
        face(M.P(part), pts, up=True)
        if both:
            face(M.P(part), [p - Vector((0, 0, 0.05)) for p in reversed(pts)])


def blob_poly(M, part, c, r, n=6, stretch=(1.0, 1.0), z=0.0, yaw=0.0):
    """Plaque plane irrégulière, normale vers le haut."""
    rng = M.rng
    pts = []
    for k in range(n):
        a = yaw + TAU * k / n + rng.uniform(-0.25, 0.25)
        rr = r * rng.uniform(0.65, 1.15)
        pts.append(Vector((c[0] + math.cos(a) * rr * stretch[0], c[1] + math.sin(a) * rr * stretch[1], c[2] + z)))
    face(M.P(part), pts, up=True)


def extents(parts):
    pts = [v.co for p in parts.values() if not p.empty() for v in p.bm.verts]
    mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return [round(mx.x - mn.x, 1), round(mx.y - mn.y, 1), round(mx.z - mn.z, 1)], mn, mx


# ----------------------------------------------------------------------------------------------
# Cônes volcaniques
# ----------------------------------------------------------------------------------------------


def build_cone(name, size, segs, n1, n2, n_flows, n_bombs, n_vents, n_cracks, biomes):
    M = Model(name, biomes, f"Cône volcanique : {size} studs de diamètre de base, hauteur ~{round(size * 0.5)}. "
                            "Cratère avec lac de lave (Glow), coulées en rubans plats (Glow), strates Rock/RockB, "
                            "cendres (Ash) sur les flancs bas et la lèvre, soufre (Accent) dans le cratère.")
    rng, sd = M.rng, M.seed
    R = size / 2
    H = size * 0.5
    Rc = 0.17 * R
    D = 0.2 * H
    nb = max(6, n1 // 3)
    band = H / nb
    a_notch = rng.uniform(0, TAU)
    gf = 2.2 + size / 400
    dp = 0.045 * R
    eps = 0.010 * R

    def prof(r):
        if r >= Rc:
            u = (r - Rc) / (R - Rc)
            return H * (0.8 * (1 - u) ** 1.3 + 0.2 * (1 - u))
        return H - D * (1 - (r / Rc) ** 2.2)

    def surf(th, r):
        cx_, sy_ = math.cos(th), math.sin(th)
        z = prof(r)
        if r < Rc * 0.98:
            z += fbm(cx_ * r / R * 4, sy_ * r / R * 4, 0.5, sd, 2) * 0.03 * H
            z -= 0.07 * H * math.exp(-(angdiff(th, a_notch) / 0.2) ** 2) * math.exp(-((r - Rc) / (0.10 * R)) ** 2)
            return Vector((r * cx_, r * sy_, z))
        t = min(1.0, (r - Rc) / (R - Rc))
        o = 1 + 0.16 * (1 - ss(0.0, 0.9, r / R)) * fbm(cx_ * 1.1, sy_ * 1.1, 0.4, sd, 3) * 2.2
        rr = r * o
        gs = ss(0.02, 0.18, t) * (1 - ss(0.7, 1.0, t))
        g = abs(noise.noise(Vector((cx_ * gf, sy_ * gf, t * 1.8)) + Vector((sd, sd * 0.5, sd * 1.7))))
        gr = max(0.0, 1 - g / 0.15) ** 2
        rr -= gr * gs * dp
        z -= gr * gs * dp * 0.5
        fr = (z / band) % 1.0
        rr += (fr - 0.5) * band * 0.2 * ss(0.04, 0.2, t) * (1 - ss(0.8, 1.0, t))
        rr += 0.05 * R * gs * fbm(cx_ * 2.2, sy_ * 2.2, t * 1.5, sd + 9, 2) * 2
        z -= 0.07 * H * math.exp(-(angdiff(th, a_notch) / 0.2) ** 2) * math.exp(-((r - Rc) / (0.10 * R)) ** 2)
        z += fbm(cx_ * rr / R * 3, sy_ * rr / R * 3, z / H * 2.0, sd + 3.0, 3) * 0.045 * H * (1 - ss(0.85, 1.0, t))
        return Vector((rr * cx_, rr * sy_, max(z, 0.0)))

    radii = [Rc + (R - Rc) * ((n1 - i) / n1) ** 1.35 for i in range(n1)]
    radii += [Rc * ((n2 - i) / n2) for i in range(n2)]
    radii.append(0.0)
    grid = []
    for r in radii:
        if r == 0.0:
            grid.append([surf(0.0, 0.0)] * segs)
        else:
            grid.append([surf(TAU * j / segs, r) for j in range(segs)])

    def col(c):
        rc = math.hypot(c.x, c.y)
        t = (rc - Rc) / (R - Rc)
        n1_ = fbm(c.x / R * 1.6, c.y / R * 1.6, c.z / H * 1.2, sd + 7, 2)
        if rc < Rc * 0.97:
            if c.z < H - D * 0.86:
                return "Rock"
            return "Accent" if n1_ > 0.08 else ("RockB" if n1_ > -0.06 else "Rock")
        if abs(rc - Rc) < 0.05 * R:
            return "Ash"
        if t > 0.4 and n1_ + 0.25 * t > 0.3:
            return "Ash"
        th = math.atan2(c.y, c.x)
        g = abs(noise.noise(Vector((math.cos(th) * gf, math.sin(th) * gf, min(1.0, max(0.0, t)) * 1.8)) + Vector((sd, sd * 0.5, sd * 1.7))))
        return "RockB" if g > 0.2 else "Rock"

    for k in range(len(radii) - 1):
        for j in range(segs):
            jj = (j + 1) % segs
            if radii[k + 1] == 0.0:
                pts = [grid[k][j], grid[k][jj], grid[k + 1][j]]
            else:
                pts = [grid[k][j], grid[k][jj], grid[k + 1][jj], grid[k + 1][j]]
            c = sum(pts, Vector()) / len(pts)
            face(M.P(col(c)), pts, up=True)

    # lave : rubans plats qui suivent la surface
    def flow(th0, r0, r1, w0, steps, wig=1.0, bias=0.0, so=0.0, branch=True, lift=1.0, crust=True):
        pts, ths = [], []
        for i in range(steps + 1):
            u = i / steps
            r = r0 + (r1 - r0) * u
            th = th0 + bias * u + wig * 0.5 * fbm(u * 2.2, so, 0.5, sd + 11, 2) * u ** 0.5 + 0.05 * wig * math.sin(u * 11 + so) * u
            w = w0 * (0.7 + 0.5 * ss(0, 0.5, u)) * (1 + 0.7 * ss(0.8, 1.0, u)) * (1 - 0.82 * ss(0.94, 1.0, u))
            d = (w / 2) / max(r, 1e-3)
            e = eps * lift
            nrm = Vector((math.cos(th) * 0.3, math.sin(th) * 0.3, 1)).normalized()
            pts.append((surf(th - d, r) + nrm * e, surf(th, r) + nrm * e * 1.5, surf(th + d, r) + nrm * e, nrm * e))
            ths.append((th, r))
        G = M.P("Glow")
        for i in range(steps):
            a, b = pts[i], pts[i + 1]
            face(G, [a[0], a[1], b[1], b[0]], up=True)
            face(G, [a[1], a[2], b[2], b[1]], up=True)
            if crust and 0.1 < i / steps < 0.9 and rng.random() < 0.2:
                lf = a[3] * 0.9
                face(M.P("RockB"), [(a[0] + a[1]) / 2 + lf, (a[1] + a[2]) / 2 + lf, (b[1] + b[2]) / 2 + lf, (b[0] + b[1]) / 2 + lf], up=True)
        if branch and steps >= 8:
            for fr_ in (0.4, 0.62):
                if rng.random() < 0.8:
                    i = int(steps * fr_)
                    sgn = rng.choice((-1, 1))
                    th_i, r_i = ths[i]
                    flow(th_i, r_i, r_i + (r1 - r_i) * rng.uniform(0.45, 0.8), w0 * 0.55, max(6, steps // 2),
                         wig=1.4, bias=sgn * rng.uniform(0.12, 0.3), so=rng.uniform(0, 9), branch=False)

    for k in range(n_flows):
        th0 = a_notch if k == 0 else a_notch + (k * TAU / n_flows) + rng.uniform(-0.3, 0.3)
        flow(th0, Rc * 0.7, Rc + (R - Rc) * rng.uniform(0.55, 0.95), 0.07 * R, n1 + 10, wig=1.0, bias=rng.uniform(-0.2, 0.2), so=k * 3.1)
    for k in range(n_cracks):
        th0 = rng.uniform(0, TAU)
        flow(th0, Rc * 1.4, Rc * 1.4 + (R - Rc) * rng.uniform(0.2, 0.45), 0.022 * R, 10, wig=2.6, so=k * 5.3, branch=False, crust=False, lift=0.6)

    # lac de lave du cratère
    rl = 0.62 * Rc
    zl = prof(rl) + eps * 0.8
    lake = [Vector((math.cos(a) * rl * (1 + 0.12 * fbm(math.cos(a) * 2, math.sin(a) * 2, 0.2, sd, 2) * 2),
                    math.sin(a) * rl * (1 + 0.12 * fbm(math.cos(a) * 2, math.sin(a) * 2, 0.2, sd, 2) * 2), zl)) for a in (TAU * k / 36 for k in range(36))]
    for k in range(36):
        face(M.P("Glow"), [lake[k], lake[(k + 1) % 36], Vector((0, 0, zl))], up=True)
    for _ in range(3):
        a = rng.uniform(0, TAU)
        blob_poly(M, "RockB", (math.cos(a) * rl * 0.4, math.sin(a) * rl * 0.4, zl), rl * 0.18, 5, z=eps * 0.4)

    # dents de lèvre, bombes, évents secondaires
    for k in range(n_bombs // 2 + 6):
        th = TAU * k / (n_bombs // 2 + 6) + rng.uniform(-0.2, 0.2)
        p = surf(th, Rc * 1.0)
        rock(M, "Rock" if k % 2 else "RockB", p, R * rng.uniform(0.014, 0.03), squash=1.6, rough=0.4, sub=1, stretch=(1, 0.8), yaw=th)
    for k in range(n_bombs):
        th = rng.uniform(0, TAU)
        rp = R * rng.uniform(0.8, 1.12)
        z = surf(th, rp).z if rp <= R * 0.99 else 0.0
        rock(M, "Rock" if rng.random() < 0.6 else "RockB", (math.cos(th) * rp, math.sin(th) * rp, z), R * rng.uniform(0.012, 0.035),
             squash=0.7, rough=0.45, sub=1, yaw=th)
    for k in range(n_vents):
        th = rng.uniform(0, TAU)
        p = surf(th, R * rng.uniform(0.5, 0.7))
        h, rb, rt = 0.08 * R, 0.07 * R, 0.025 * R
        a_ = p - Vector((0, 0, 0.02 * R))
        b_ = p + Vector((0, 0, h))
        prism(M, "Rock", a_, b_, rb, sides=9, jit=0.12, r2=rt, caps=(False, False))
        crater = [b_ + Vector((math.cos(a) * rt * 0.8, math.sin(a) * rt * 0.8, 0.01)) for a in (TAU * q / 9 for q in range(9))]
        face(M.P("Glow"), crater, up=True)
    return M


# ----------------------------------------------------------------------------------------------
# Rivière et cascade de lave
# ----------------------------------------------------------------------------------------------

BANK = [(0.0, -0.55), (0.5, 0.35), (1.6, 2.1), (3.0, 3.3), (4.5, 3.5), (7.0, 2.2), (10.0, 1.1), (13.0, 0.45), (16.0, 0.0)]


def bank_z(d):
    if d <= 0:
        return BANK[0][1]
    for (d0, z0), (d1, z1) in zip(BANK, BANK[1:]):
        if d <= d1:
            return z0 + (z1 - z0) * (d - d0) / (d1 - d0)
    return 0.0


def build_river(name, curve_deg):
    M = Model(name, ["volcan_actif", "plaine_cendres"],
              "Module de rivière de lave, 48 studs de long, 44 de large : bords identiques aux deux extrémités (lave 12 de large, "
              "berges de basalte, Glow au niveau z = 0,3), se raccorde bout à bout" + (f" ; arc de {curve_deg} degrés." if curve_deg else "."))
    rng, sd = M.rng, M.seed
    L, HW0 = 48.0, 6.0
    ns = 48
    ang = math.radians(curve_deg)
    Rcv = L / ang if curve_deg else 0

    def center(s):
        if not curve_deg:
            return Vector((s, 0, 0)), Vector((1, 0, 0))
        phi = s / Rcv
        return (Vector((Rcv * math.sin(phi), Rcv * (1 - math.cos(phi)) - Rcv * (1 - math.cos(ang / 2)) / 2, 0)),
                Vector((math.cos(phi), math.sin(phi), 0)))

    secs = []
    for i in range(ns + 1):
        u = i / ns
        s = -L / 2 + L * u
        w = ss(0, 0.1, u) * ss(0, 0.1, 1 - u)
        hw = HW0 + w * (1.3 * fbm(s * 0.09, 0, 0, sd, 2) * 2 + 0.8 * fbm(s * 0.3, 5, 0, sd, 2) * 2)
        p, t = center(s)
        n = Vector((-t.y, t.x, 0))
        secs.append((p, n, hw, w, s))
    # terrain : de la berge gauche (y positif) à la berge droite
    cols = []
    ds = [0.0, 0.5, 1.1, 1.6, 2.3, 3.0, 3.7, 4.5, 5.7, 7.0, 8.5, 10.0, 11.5, 13.0, 14.5, 16.0]
    rows = []
    for (p, n, hw, w, s) in secs:
        row = []
        for side in (1, -1):
            for d in (list(reversed(ds)) if side == 1 else ds):
                dd = d + (w * rng.uniform(-0.25, 0.25) if 0.4 < d < 15 else 0.0)
                z = bank_z(d) * (1 + w * 0.25 * fbm(s * 0.2, d * 0.3, 1.0, sd, 2) * 2) + w * 0.5 * fbm(s * 0.35, d * 0.4, 2.0, sd, 3)
                row.append((p + n * side * (hw + dd) + Vector((0, 0, z)), d))
        rows.append(row)
    # chaque rangée = gauche (d 16 -> 0) puis droite (d 0 -> 16) ; on saute le lit sous la lave
    nk = len(ds)

    def tcol(c, d):
        q = fbm(c.x * 0.05, c.y * 0.05, c.z * 0.08, sd + 1, 1)
        if d < 1.6:
            return "Rock"
        if d < 8:
            return "RockB" if q > 0.05 else "Rock"
        return "Ash" if q > 0.1 else ("Rock" if q > -0.12 else "RockB")

    for i in range(ns):
        for k in range(2 * nk - 1):
            if k == nk - 1:
                continue
            a, b, c2, d2 = rows[i][k][0], rows[i][k + 1][0], rows[i + 1][k + 1][0], rows[i + 1][k][0]
            dd = min(rows[i][k][1], rows[i][k + 1][1])
            cen = (a + b + c2 + d2) / 4
            face(M.P(tcol(cen, dd)), [a, b, c2, d2], up=True)
    # lave : bande centrale plate
    G = M.P("Glow")
    lrows = []
    for (p, n, hw, w, s) in secs:
        hl = hw + 0.5
        lrows.append([p + n * (f * hl) + Vector((0, 0, 0.3 + w * 0.1 * fbm(s * 0.4, f * 3, 0.5, sd, 2) * 2)) for f in (-1, -0.5, 0, 0.5, 1)])
    for i in range(ns):
        for k in range(4):
            face(G, [lrows[i][k], lrows[i][k + 1], lrows[i + 1][k + 1], lrows[i + 1][k]], up=True)
    # croûtes flottantes
    for _ in range(16):
        s = rng.uniform(-L / 2 + 4, L / 2 - 4)
        p, t = center(s)
        n = Vector((-t.y, t.x, 0))
        hw = HW0
        cpos = p + n * rng.uniform(-hw * 0.7, hw * 0.7)
        blob_poly(M, "RockB" if rng.random() < 0.5 else "Rock", (cpos.x, cpos.y, 0.3), rng.uniform(0.8, 1.9), 6, stretch=(1.5, 1.0), z=0.14, yaw=math.atan2(t.y, t.x))
    # fissures incandescentes sur les crêtes + rochers de berge
    for side in (1, -1):
        i = 1
        while i < ns - 1:
            if rng.random() < 0.3:
                ln = rng.randint(2, 4)
                for q in range(i, min(ns - 1, i + ln)):
                    ka = (nk - 1 - 5) if side == 1 else (nk + 5)
                    a, b = rows[q][ka][0], rows[q + 1][ka][0]
                    nn = secs[q][1]
                    wv = Vector((nn.x, nn.y, 0)) * 0.22
                    face(G, [a - wv + Vector((0, 0, 0.12)), a + wv + Vector((0, 0, 0.12)), b + wv + Vector((0, 0, 0.12)), b - wv + Vector((0, 0, 0.12))], up=True)
                i += ln
            i += 1
        for _ in range(22):
            s = rng.uniform(-L / 2 + 3, L / 2 - 3)
            p, t = center(s)
            n = Vector((-t.y, t.x, 0))
            dist = HW0 + rng.uniform(2.5, 9.0)
            q = p + n * side * dist
            rock(M, "Rock" if rng.random() < 0.6 else "RockB", (q.x, q.y, bank_z(dist - HW0) - 0.2), rng.uniform(0.9, 2.3), squash=0.75, rough=0.4, sub=1,
                 yaw=rng.uniform(0, TAU), alt=("Ash", 0.2))
    return M


def build_cascade(name, steps, meander):
    M = Model(name, ["volcan_actif", "plaine_cendres"],
              f"Module de chute de lave, 48 x 44 studs : plateau amont (raccord au module rivière, z de référence +{sum(d for _, d in steps)}), "
              "falaise striée, ruban Glow qui suit la paroi, bassin Glow au pied avec éclaboussures et blocs. Sens d'écoulement : +X.")
    rng, sd = M.rng, M.seed
    xl = steps[-1][0]
    xs = sorted(set([round(-24 + i * 1.0, 3) for i in range(49)] +
                    [round(sx + d, 3) for sx, _ in steps for d in (-4, -2.5, -1.2, -0.4, 0.4, 1.2, 2.5, 4)]))
    xs = [x for x in xs if -24 <= x <= 24]
    ys = [-22 + i * 1.0 for i in range(45)]
    pool_c = (xl + 6.5, 0.0)

    def yc(x):
        return meander * math.sin(x * 0.11 + 0.5) * ss(-22, -8, x)

    def hw(x):
        return 6.0 - 1.4 * ss(xl - 9, xl, x) * (1 - ss(xl, xl + 3, x))

    def hbase(x, y):
        xe = x + 1.3 * fbm(y * 0.2, 0.7, 0.0, sd, 3) * 2 + 0.9 * abs(noise.noise(Vector((y * 0.55, 0.3, sd))))
        return sum(dr * (1 - ss(sx - 1.7, sx + 2.0, xe)) for sx, dr in steps)

    def bf(x):
        return 1 - ss(xl - 5, xl + 2, x)

    def h(x, y):
        z = hbase(x, y)
        d = abs(y - yc(x)) - hw(x)
        z += bank_z(d) * bf(x)
        win = ss(-24, -19, x) * (1 - ss(19, 24, x))
        z += fbm(x * 0.15, y * 0.15, 0.0, sd + 2, 3) * 1.8 * win
        if x > xl:
            z -= 0.9 * math.exp(-(((x - pool_c[0]) / 9.0) ** 2 + ((y - yc(xl)) / 7.5) ** 2))
        return z

    band = sum(d for _, d in steps) / 6

    def colfn(c, pts):
        q = fbm(c.x * 0.05, c.y * 0.05, c.z * 0.04, sd + 4, 1)
        zr = max(p.z for p in pts) - min(p.z for p in pts)
        if zr > 3.0:
            return "RockB" if math.floor(c.y / 2.2 + 0.7 * q) % 2 else "Rock"
        if c.z < 1.6 and q > 0.1:
            return "Ash"
        return "RockB" if math.floor(c.z / band + 0.8 * q) % 2 else "Rock"

    grid_surface(M, xs, ys, h, colfn)
    G = M.P("Glow")
    xr = [x for x in xs if x <= xl + 6.5]
    rows = []
    for x in xr:
        c = yc(x)
        wd = hw(x) + 0.5 + 2.2 * ss(xl + 1, xl + 5, x)
        row = []
        for f in (-1, -0.5, 0, 0.5, 1):
            y = c + f * wd
            ye = c + f * min(wd, hw(x))
            z = h(x, ye)
            hx = (h(x + 0.3, ye) - h(x - 0.3, ye)) / 0.6
            hy = (h(x, ye + 0.3) - h(x, ye - 0.3)) / 0.6
            nrm = Vector((-hx, -hy, 1)).normalized()
            lift = 0.45 + 0.4 * bf(x) + 0.5 * ss(xl, xl + 5, x)
            row.append(Vector((x, y, z)) + nrm * lift)
        rows.append(row)
    for i in range(len(xr) - 1):
        for k in range(4):
            face(G, [rows[i][k], rows[i + 1][k], rows[i + 1][k + 1], rows[i][k + 1]], up=True)
    # bassin de lave au pied
    rim = lambda a: 1 + 0.16 * fbm(math.cos(a) * 1.7, math.sin(a) * 1.7, 0.4, sd, 2) * 2  # noqa: E731
    pool = ring_pts(pool_c[0] + 1.5, yc(xl), 0.4, 8.2, 6.8, 28, rim)
    for k in range(28):
        face(G, [pool[k], pool[(k + 1) % 28], Vector((pool_c[0] + 1.5, yc(xl), 0.4))], up=True)
    for _ in range(4):
        a = rng.uniform(0, TAU)
        blob_poly(M, "RockB", (pool_c[0] + 1.5 + math.cos(a) * 3.5, yc(xl) + math.sin(a) * 3, 0.4), rng.uniform(0.8, 1.5), 5, z=0.14)
    for _ in range(12):
        a = rng.uniform(0, TAU)
        rock(M, "Rock" if rng.random() < 0.6 else "RockB", (pool_c[0] + 1.5 + math.cos(a) * 9.6 * rim(a), yc(xl) + math.sin(a) * 8.0 * rim(a), 0.0),
             rng.uniform(0.9, 2.4), squash=0.8, rough=0.4, sub=1, yaw=a, alt=("Ash", 0.15))
    for _ in range(12):
        a = rng.uniform(0, TAU)
        tetra(G, Vector((pool_c[0] - 1 + math.cos(a) * rng.uniform(3, 7), yc(xl) + math.sin(a) * rng.uniform(2, 6), rng.uniform(1.2, 5.0))), rng.uniform(0.25, 0.55), rng)
    for _ in range(10):
        x = rng.uniform(-22, xl - 6)
        side = rng.choice((-1, 1))
        y = yc(x) + side * (hw(x) + rng.uniform(2.5, 10.0))
        rock(M, "Rock" if rng.random() < 0.6 else "RockB", (x, y, h(x, y) - 0.2), rng.uniform(0.9, 2.2), squash=0.75, rough=0.4, sub=1, yaw=rng.uniform(0, TAU), alt=("Ash", 0.2))
    return M


# ----------------------------------------------------------------------------------------------
# Fumerolles, geysers, bassins
# ----------------------------------------------------------------------------------------------


def chimney(M, cx, cy, H, rx0, ry0, rx1, ry1, sides=10, levels=9, lean=(0, 0), sulfur=0.5, glow=True, z0=0.0, seedoff=0.0,
            crystals=14, drips=4, flare=1.8, rocks=7):
    rng, sd = M.rng, M.seed + seedoff
    rings, cents = [], []
    for i in range(levels + 1):
        t = i / levels
        f = (1 - t) ** flare
        rx, ry = rx1 + (rx0 - rx1) * f, ry1 + (ry0 - ry1) * f
        c = Vector((cx + lean[0] * t ** 1.6, cy + lean[1] * t ** 1.6, z0 + H * t))
        saw = 0.07 * (((t * levels * 0.5) % 1.0) - 0.5)
        ring = []
        for k in range(sides):
            a = TAU * k / sides
            m = 1 + 0.16 * fbm(math.cos(a) * 1.4, math.sin(a) * 1.4, t * 3.0, sd, 3) * 2 + saw + (0.05 if k % 2 else 0.0)
            ring.append(Vector((c.x + math.cos(a) * rx * m, c.y + math.sin(a) * ry * m, c.z)))
        rings.append(ring)
        cents.append(c)
    thr = 0.30 - sulfur * 0.3
    for i in range(levels):
        t = (i + 0.5) / levels
        for k in range(sides):
            j = (k + 1) % sides
            pts = [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]
            c = sum(pts, Vector()) / 4
            q = fbm(c.x * 0.06, c.y * 0.06, c.z * 0.1, sd + 3, 1)
            if t > 0.3 and q > thr:
                part = "Accent"
            else:
                part = "RockB" if q > 0.04 else "Rock"
            face(M.P(part), pts, ref=Vector((cents[i].x, cents[i].y, c.z)))
    top = rings[-1]
    ct = cents[-1]
    sc = lambda ring, c, f, dz: [c + (p - c) * f + Vector((0, 0, dz)) for p in ring]  # noqa: E731
    i1 = sc(top, ct, 0.66, -0.02 * H)
    i2 = sc(top, ct, 0.56, -0.28 * max(H, 4))
    for k in range(sides):
        j = (k + 1) % sides
        M.P("Accent").poly([top[k], top[j], i1[j], i1[k]])
        M.P("Rock").poly([i1[k], i1[j], i2[j], i2[k]])
        M.P("Glow" if glow else "Rock").poly([i2[k], i2[j], ct + Vector((0, 0, -0.34 * max(H, 4)))])
    s = min(rx1, ry1) / 2.2
    for _ in range(crystals):
        k = rng.randrange(sides)
        base = (top[k] + i1[k]) / 2
        out = (top[k] - ct)
        out.z = 0
        d = (out.normalized() * rng.uniform(0.1, 0.7) + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 1.0))).normalized()
        prism(M, "Accent", base, base + d * rng.uniform(0.7, 1.8) * s, rng.uniform(0.15, 0.32) * s, sides=4, jit=0.1, r2=0.04 * s, ang0=rng.uniform(0, 1))
    for _ in range(drips):
        k = rng.randrange(sides)
        j = (k + 1) % sides
        for i in range(levels - 1, max(levels - 1 - rng.randint(2, 4), 0), -1):
            pts = []
            for p in (rings[i + 1][k], rings[i + 1][j], rings[i][j], rings[i][k]):
                o = p - Vector((cents[i].x, cents[i].y, p.z))
                pts.append(p + o * 0.05 + o.normalized() * 0.1)
            face(M.P("Accent"), pts, ref=Vector((cents[i].x, cents[i].y, pts[0].z)))
    for _ in range(rocks):
        a = rng.uniform(0, TAU)
        rr = max(rx0, ry0) * rng.uniform(1.0, 1.4)
        rock(M, "Rock" if rng.random() < 0.6 else "RockB", (cx + math.cos(a) * rr, cy + math.sin(a) * rr, z0 - 0.1), max(rx0, ry0) * rng.uniform(0.16, 0.3),
             squash=0.7, rough=0.4, sub=2, yaw=a, alt=("Accent", 0.07))
    for _ in range(rocks * 2):
        a = rng.uniform(0, TAU)
        rr = max(rx0, ry0) * rng.uniform(0.9, 1.7)
        rock(M, "Rock" if rng.random() < 0.6 else "RockB", (cx + math.cos(a) * rr, cy + math.sin(a) * rr, z0), max(rx0, ry0) * rng.uniform(0.04, 0.09), squash=0.6, rough=0.5, sub=1, yaw=a, alt=("Accent", 0.2))
    for _ in range(3):
        a = rng.uniform(0, TAU)
        rr = max(rx0, ry0) * rng.uniform(0.9, 1.5)
        blob_poly(M, "Accent", (cx + math.cos(a) * rr, cy + math.sin(a) * rr, z0), max(rx0, ry0) * rng.uniform(0.3, 0.55), 6, z=0.07)


def mound(M, cx, cy, R, Hm, terr=5, cols=("Sand", "RockB", "Accent"), sd=0.0, ns=36, nr=12):
    step = Hm / terr

    def zf(r, th):
        u = min(1.0, r / R)
        z = Hm * (1 - u ** 1.4)
        zq = (math.floor(z / step) + ss(0.0, 0.5, (z / step) % 1.0)) * step
        return max(0.0, zq + fbm(math.cos(th) * 2, math.sin(th) * 2, u * 2, sd, 2) * 0.3)

    def cf(c):
        q = fbm(c.x * 0.08, c.y * 0.08, c.z * 0.2, sd + 5, 1)
        r = math.hypot(c.x - cx, c.y - cy) / R
        if r > 0.82:
            return "Rock" if q < 0.1 else cols[1]
        k = int(c.z / step)
        return cols[2] if (k % 4 == 3 and q > 0.2) else (cols[0] if (k % 2 == 0 and q > -0.05) else cols[1])

    polar_patch(M, cx, cy, R, nr, ns, zf, cf, ragged=0.07, sd=sd)


def pool(M, cx, cy, zrim, rx, ry, rim_h=1.4, rim_w=1.1, scallop=9, zones=None, wall=("Accent", "Sand"), inner="Sand", ground=None, n=30, foot=1.4):
    """Bassin à rebord de travertin : parois, lèvre, eau (zones concentriques de pièces)."""
    rng, sd = M.rng, M.seed + cx * 0.13 + cy * 0.07
    ph = rng.uniform(0, TAU)

    def m(a):
        return 1 + 0.07 * math.cos(scallop * a + ph) + 0.05 * fbm(math.cos(a) * 1.5, math.sin(a) * 1.5, 0.2, sd, 2) * 2

    zones = zones or [(0.0, "Glass")]
    zw = zrim - 0.5

    def ringat(scale_x, scale_y, z, shrink=0.0):
        out = []
        for k in range(n):
            a = TAU * k / n
            mm = m(a)
            gz = z if ground is None else ground(cx + math.cos(a) * rx * mm, cy + math.sin(a) * ry * mm)
            out.append(Vector((cx + math.cos(a) * (rx * scale_x * mm - shrink), cy + math.sin(a) * (ry * scale_y * mm - shrink),
                               gz if z is None else z if gz is None else z)))
        return out

    base = []
    for k in range(n):
        a = TAU * k / n
        mm = m(a)
        gx, gy = cx + math.cos(a) * rx * mm * 1.12, cy + math.sin(a) * ry * mm * 1.12
        gz = (ground(gx, gy) if ground else zrim - rim_h - foot)
        base.append(Vector((gx, gy, min(gz, zrim - rim_h * 0.6))))
    mid = ringat(1.06, 1.06, zrim - rim_h * 0.45)
    topo = ringat(1.0, 1.0, zrim)
    topi = ringat(1.0, 1.0, zrim, shrink=rim_w)
    low = ringat(1.0, 1.0, zw - 0.35, shrink=rim_w + 0.5)
    for k in range(n):
        j = (k + 1) % n
        M.P(wall[0]).poly([base[k], base[j], mid[j], mid[k]])
        M.P(wall[1]).poly([mid[k], mid[j], topo[j], topo[k]])
        M.P(wall[1]).poly([topo[k], topo[j], topi[j], topi[k]])
        M.P(inner).poly([topi[k], topi[j], low[j], low[k]])
    # eau : zones concentriques à bord irrégulier
    c = Vector((cx, cy, zw))
    fr = [z[0] for z in zones] + [1.0]
    ringsw = []
    for q, f in enumerate(fr):
        ring = []
        for k in range(n):
            a = TAU * k / n
            mm = m(a)
            wob = 1 + (0.06 * fbm(math.cos(a) * 2 + q, math.sin(a) * 2, 0.7, sd, 2) * 2 if 0 < q < len(fr) - 1 else 0)
            rxw, ryw = (rx * mm - rim_w - 0.5) * f * wob, (ry * mm - rim_w - 0.5) * f * wob
            ring.append(Vector((cx + math.cos(a) * rxw, cy + math.sin(a) * ryw, zw + 0.03 * q)))
        ringsw.append(ring)
    for q in range(len(zones)):
        part = zones[q][1]
        for k in range(n):
            j = (k + 1) % n
            if q == 0:
                face(M.P(part), [ringsw[1][k], ringsw[1][j], c], up=True)
            else:
                face(M.P(part), [ringsw[q][k], ringsw[q][j], ringsw[q + 1][j], ringsw[q + 1][k]], up=True)
    return zrim


def build_fumerolle(name, variant):
    notes = {"cheminee": "Cheminée de pierre haute (22 studs) à dépôts de soufre (Accent), bouche à braises (Glow), cristaux et traînées de soufre.",
             "double": "Deux cheminées de hauteurs différentes sur un monticule de dépôts, soufre et braises.",
             "fissure": "Crête de fissure à lèvres encroûtées de soufre (18 studs de long), fente incandescente et trois petits évents."}[variant]
    M = Model(name, ["volcan_actif", "champs_geothermiques", "plaine_cendres"], notes)
    rng, sd = M.rng, M.seed
    if variant == "cheminee":
        chimney(M, 0, 0, 22, 5.0, 4.6, 2.4, 2.2, sides=22, levels=28, lean=(1.5, -0.8), sulfur=0.55, crystals=60, drips=12, rocks=14)
    elif variant == "double":
        mound(M, 0, 0, 11.5, 2.4, terr=4, cols=("Sand", "RockB", "Accent"), sd=sd)
        chimney(M, -3.2, -0.5, 14, 3.8, 3.5, 1.9, 1.8, sides=20, levels=22, lean=(-0.8, 0.6), sulfur=0.6, z0=1.4, crystals=26, drips=7, rocks=5, seedoff=1)
        chimney(M, 4.4, 1.8, 8.5, 2.9, 2.7, 1.6, 1.5, sides=18, levels=18, lean=(0.7, 0.3), sulfur=0.7, z0=1.2, crystals=30, drips=7, rocks=6, seedoff=2)
    else:
        mound(M, 0, 0, 14, 1.2, terr=3, cols=("RockB", "Rock", "Accent"), sd=sd)
        chimney(M, 0, 0, 4.5, 11.5, 3.9, 8.0, 1.7, sides=30, levels=8, sulfur=0.85, flare=1.2, crystals=50, drips=10, rocks=8, z0=0.5)
        for k in range(3):
            chimney(M, rng.uniform(-9, 9), rng.uniform(-6, 6) + (6 if k % 2 else -6), 2.4, 1.7, 1.6, 0.9, 0.85, sides=7, levels=3, sulfur=0.8, crystals=5, drips=1, rocks=2, seedoff=k + 3, z0=0.3)
    return M


def jet(M, c, H, r0, plume):
    rng = M.rng
    n = 9
    for i in range(n):
        t = i / (n - 1)
        blob(M, "Snow", (c[0] + rng.uniform(-0.3, 0.3), c[1] + rng.uniform(-0.3, 0.3), c[2] + t * H), r0 * (1 + 0.9 * t) * rng.uniform(0.9, 1.1), 0.25)
    for _ in range(7):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(0.3, 1.0) * plume
        blob(M, "Snow", (c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr, c[2] + H + rng.uniform(-0.3, 1.6) * plume * 0.4), plume * rng.uniform(0.55, 0.85), 0.28)
    for _ in range(14):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(1.6, 1.2 * plume + 2)
        tetra(M.P("Snow"), Vector((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr, c[2] + rng.uniform(0.3, 1.0) * H)), rng.uniform(0.18, 0.4), rng)


def build_geyser(name, variant):
    pal = {"Accent": (236, 150, 46), "RockB": (128, 110, 96)}
    if variant == "eruption":
        M = Model(name, ["champs_geothermiques"], "Geyser en éruption : monticule de travertin en terrasses, bouche d'eau (Glass), jet de vapeur (Snow) de 34 studs de haut.", pal)
        sd = M.seed
        mound(M, 0, 0, 14, 4.8, terr=5, sd=sd)
        chimney(M, 0, 0, 1.8, 3.4, 3.2, 2.2, 2.1, sides=10, levels=3, sulfur=0.15, glow=False, z0=4.2, crystals=0, drips=0, rocks=0, flare=1.0)
        jet(M, (0, 0, 5.2), 22, 1.3, 4.2)
    else:
        M = Model(name, ["champs_geothermiques"], "Cratère de geyser dormant : grande vasque (Glass) à lèvre de travertin, dômes bouillonnants et panaches de vapeur (Snow).", pal)
        sd, rng = M.seed, M.rng
        mound(M, 0, 0, 16, 1.6, terr=3, sd=sd)
        pool(M, 0, 0, 2.2, 9.2, 8.2, rim_h=1.5, rim_w=1.6, scallop=11, zones=[(0.0, "Glass"), (0.7, "Sand")], wall=("Accent", "Sand"), inner="Accent", foot=1.8)
        for k in range(5):
            a = TAU * k / 5 + rng.uniform(-0.3, 0.3)
            rr = rng.uniform(0.5, 4.2)
            blob(M, "Snow", (math.cos(a) * rr, math.sin(a) * rr * 0.9, 1.9), rng.uniform(0.7, 1.4), 0.2)
        for k in range(3):
            a = TAU * k / 3 + 0.4
            for q in range(3):
                blob(M, "Snow", (math.cos(a) * 3.2 + rng.uniform(-0.4, 0.4), math.sin(a) * 3.0, 3.8 + q * 2.6), 1.5 + q * 0.6, 0.3)
        for _ in range(6):
            a = rng.uniform(0, TAU)
            rock(M, "RockB", (math.cos(a) * 17, math.sin(a) * 17, 0.0), rng.uniform(0.9, 1.9), squash=0.6, rough=0.4, yaw=a, alt=("Accent", 0.25))
    return M


def build_bassin(name, variant):
    pal = {"Accent": (236, 150, 46), "Sand": (236, 226, 204), "Glass": (70, 196, 206), "RockB": (122, 102, 90)}
    notes = {"terrasses": "Cinq vasques de travertin étagées sur une pente douce (Sand, parois orange Accent, eau Glass), sol brûlé et tapis minéraux.",
             "prismatique": "Grande source circulaire : lèvre de travertin, eau Glass au centre, anneaux de dépôts Sand puis Accent.",
             "chapelet": "Chapelet de quatre vasques de tailles différentes reliées par des seuils, évent fumant et blocs."}[variant]
    M = Model(name, ["champs_geothermiques"], notes, pal)
    rng, sd = M.rng, M.seed

    def ground_col(c):
        q = fbm(c.x * 0.06, c.y * 0.06, 0.3, sd + 2, 1)
        return "Accent" if q > 0.34 else ("Sand" if q > 0.24 else ("Rock" if q < -0.12 else "RockB"))

    if variant == "terrasses":
        slope = lambda x, y: -0.16 * x  # noqa: E731
        polar_patch(M, 0, 0, 26, 18, 64, lambda r, th: slope(r * math.cos(th), r * math.sin(th)) + fbm(math.cos(th) * 2, math.sin(th) * 2, r * 0.1, sd, 2) * 0.5, ground_col, ragged=0.05, sd=sd)
        for i in range(5):
            x = -20.8 + 10.4 * i
            pool(M, x, rng.uniform(-1.2, 1.2), slope(x, 0) + 1.6, 5.4, 8.6, rim_h=1.5, rim_w=0.9, scallop=7, ground=lambda gx, gy: slope(gx, gy) - 0.2, n=26)
    elif variant == "prismatique":
        polar_patch(M, 0, 0, 25, 16, 64, lambda r, th: fbm(math.cos(th) * 2, math.sin(th) * 2, r * 0.1, sd, 2) * 0.4, ground_col, ragged=0.05, sd=sd)
        pool(M, 0, 0, 1.5, 17.5, 16.5, rim_h=1.3, rim_w=1.5, scallop=13, zones=[(0.0, "Glass"), (0.42, "Sand"), (0.7, "Accent")], wall=("Rock", "Sand"), inner="Accent", n=44, foot=1.3)
        for _ in range(8):
            a = rng.uniform(0, TAU)
            rock(M, "RockB" if rng.random() < 0.5 else "Rock", (math.cos(a) * 21.5, math.sin(a) * 21.5, 0), rng.uniform(1.0, 2.2), squash=0.6, rough=0.4, yaw=a, alt=("Accent", 0.2))
    else:
        polar_patch(M, 0, 0, 25, 16, 60, lambda r, th: fbm(math.cos(th) * 2, math.sin(th) * 2, r * 0.1, sd, 2) * 0.4, ground_col, ragged=0.05, sd=sd)
        spec = [(-14, 5, 6.0, 4.6, 1.9), (-5, -3, 4.2, 3.6, 1.5), (4, 3, 5.6, 4.4, 1.3), (13, -4, 3.8, 3.2, 1.0)]
        for x, y, rx, ry, z in spec:
            pool(M, x, y, z, rx, ry, rim_h=1.2, rim_w=0.9, scallop=8, n=24, zones=[(0.0, "Glass"), (0.6, "Sand")] if rx > 5 else None)
        for a, b in zip(spec, spec[1:]):
            mx, my, mz = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, min(a[4], b[4]) - 0.4
            blob_poly(M, "Sand", (mx, my, mz), 2.2, 7, stretch=(1.6, 1.0), z=0.05)
            rock(M, "Sand", (mx, my, mz - 0.2), 1.3, squash=0.5, rough=0.3, sub=1)
        chimney(M, 20, 8, 3.2, 2.0, 1.9, 1.2, 1.1, sides=8, levels=4, sulfur=0.7, crystals=6, drips=2, rocks=3, seedoff=4)
        for _ in range(7):
            a = rng.uniform(0, TAU)
            rock(M, "Rock" if rng.random() < 0.6 else "RockB", (math.cos(a) * rng.uniform(16, 22), math.sin(a) * rng.uniform(10, 18), 0), rng.uniform(0.9, 2.0), squash=0.6, rough=0.4, yaw=a)
    return M


# ----------------------------------------------------------------------------------------------
# Basalte, obsidienne
# ----------------------------------------------------------------------------------------------


def hex_column(M, x, y, z0, h, r, tilt=(0.0, 0.0), broken=False, cap=("Rock", "RockB")):
    rng = M.rng
    a = Vector((x, y, z0))
    segs = 1 if h < 5 else rng.choice((1, 2, 2, 3))
    cuts = [0.0] + sorted(rng.uniform(0.3, 0.75) for _ in range(segs - 1)) + [1.0]
    off = Vector((0, 0, 0))
    for q in range(segs):
        lo = a + Vector((tilt[0] * h * cuts[q], tilt[1] * h * cuts[q], h * cuts[q])) + off
        hi = a + Vector((tilt[0] * h * cuts[q + 1], tilt[1] * h * cuts[q + 1], h * cuts[q + 1])) + off
        last = q == segs - 1
        part = cap[0] if (q + int(x + y)) % 3 else cap[1]
        prism(M, part, lo, hi, r, sides=6, jit=0.05, slant=rng.uniform(-0.45, 0.45) if last else 0.0, ang0=0.0, caps=(False, True))
        off = off + Vector((rng.uniform(-0.12, 0.12) * r, rng.uniform(-0.12, 0.12) * r, 0))


def build_basalte(name, variant):
    notes = {"a": "Orgue de basalte : amas dense de colonnes hexagonales (jusqu'à 17 studs), jointures décalées, éboulis et lichens de soufre.",
             "b": "Mur de colonnes basaltiques inclinées en croissant (24 studs de large), colonnes tombées et éclats au pied.",
             "bloc": "Gros bloc de basalte fracturé, formé de blocs anguleux, strates et lichens (Accent)."}[variant]
    M = Model(name, ["volcan_actif", "plaine_cendres", "plateau_foudroye", "champs_geothermiques"], notes, {"Accent": (196, 170, 60), "RockB": (86, 80, 82)})
    rng, sd = M.rng, M.seed
    if variant in ("a", "b"):
        r = 1.5
        pos = []
        if variant == "a":
            for i in range(-5, 6):
                for j in range(-5, 6):
                    x, y = (i + 0.5 * (j % 2)) * r * 1.72, j * r * 1.5
                    d = math.hypot(x, y)
                    if d < 9.5 * (1 + 0.15 * fbm(x * 0.2, y * 0.2, 0, sd, 2) * 2):
                        pos.append((x, y, max(2.0, 17 - d * 1.55 + rng.uniform(-2.2, 2.2))))
            tilt = lambda x, y: (x * 0.004, y * 0.004)  # noqa: E731
        else:
            for i in range(-8, 9):
                for row in range(3):
                    a = i * 0.13
                    rad = 15 + row * 3.1
                    x, y = math.sin(a) * rad, -math.cos(a) * rad + 15 + (0.8 if row % 2 else 0)
                    pos.append((x, y, max(1.5, 13 - abs(i) * 1.15 - row * 2.0 + rng.uniform(-1.5, 1.5))))
            tilt = lambda x, y: (-x * 0.012 + 0.04, 0.05)  # noqa: E731
        for x, y, h in pos:
            hex_column(M, x, y, -0.4, h, r * rng.uniform(0.93, 1.05), tilt(x, y), cap=("Rock", "RockB"))
            if rng.random() < 0.3:
                rock(M, "Accent", (x + rng.uniform(-0.4, 0.4), y + rng.uniform(-0.4, 0.4), h - 0.3), 0.45, squash=0.25, rough=0.3, sub=0)
        ext = 10.5 if variant == "a" else 19
        for _ in range(5):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(ext * 0.7, ext * 1.05) if variant == "a" else rng.uniform(4, 13)
            x, y = (math.cos(a) * rr, math.sin(a) * rr) if variant == "a" else (rng.uniform(-14, 14), rng.uniform(-5, 3))
            p0 = Vector((x, y, 1.0))
            d = Vector((math.cos(a), math.sin(a), 0.04))
            prism(M, "Rock" if rng.random() < 0.6 else "RockB", p0, p0 + d * rng.uniform(4, 8), r * 0.95, sides=6, jit=0.06, slant=0.3, caps=(True, True))
        for _ in range(12):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(ext * 0.55, ext * 1.2) if variant == "a" else rng.uniform(3, 12)
            x, y = (math.cos(a) * rr, math.sin(a) * rr) if variant == "a" else (rng.uniform(-16, 16), rng.uniform(-6, 2))
            rock(M, "Rock" if rng.random() < 0.6 else "RockB", (x, y, 0), rng.uniform(0.6, 1.6), squash=0.7, rough=0.45, yaw=a, alt=("Ash", 0.2))
    else:
        rock(M, "Rock", (0, 0, 0), 7.5, squash=0.8, rough=0.38, sub=2, stretch=(1.15, 1.0), alt=("RockB", 0.3))
        for k in range(7):
            a = TAU * k / 7 + rng.uniform(-0.3, 0.3)
            rr = rng.uniform(4.5, 7.5)
            rock(M, "RockB" if k % 2 else "Rock", (math.cos(a) * rr, math.sin(a) * rr, rng.uniform(0.0, 2.5)), rng.uniform(2.6, 4.2), squash=0.85, rough=0.4, sub=1, yaw=a, alt=("Rock", 0.25))
        for _ in range(5):
            rock(M, "Rock", (rng.uniform(-3, 3), rng.uniform(-3, 3), 5.5), rng.uniform(2.2, 3.4), squash=0.8, rough=0.4, sub=1, alt=("Accent", 0.05))
        for _ in range(10):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(9, 14)
            rock(M, "Rock" if rng.random() < 0.6 else "RockB", (math.cos(a) * rr, math.sin(a) * rr, 0), rng.uniform(0.7, 1.9), squash=0.7, rough=0.45, yaw=a, alt=("Ash", 0.2))
    return M


def shard(M, base, d, h, r, part_lo, part_hi, sides=5):
    base = Vector(base)
    d = Vector(d).normalized()
    mid = base + d * h * 0.68
    top = base + d * h
    ra, rb = prism(M, part_lo, base, mid, r, sides=sides, jit=0.0, r2=r * 0.78, ang0=0.3, caps=(False, False))
    u = d.orthogonal().normalized()
    apex = top + u * r * 0.25
    for k in range(sides):
        j = (k + 1) % sides
        M.P(part_hi).poly([rb[k], rb[j], apex])


def build_obsidienne(name, variant):
    pal = {"Rock": (26, 24, 36), "RockB": (66, 62, 96), "Accent": (120, 110, 150)}
    notes = {"eclats": "Grappe d'éclats d'obsidienne (jusqu'à 16 studs), pointes à reflets RockB, esquilles au sol.",
             "dalle": "Grande dalle d'obsidienne brisée : face supérieure brillante (RockB), éclats dressés et esquilles."}[variant]
    M = Model(name, ["volcan_actif", "plateau_foudroye", "plaine_cendres"], notes, pal)
    rng = M.rng
    if variant == "eclats":
        rock(M, "Rock", (0, 0, 0), 2.6, squash=0.55, rough=0.35, sub=1)
        for k in range(10):
            a = TAU * k / 10 + rng.uniform(-0.2, 0.2)
            tilt = rng.uniform(0.15, 0.7)
            d = Vector((math.cos(a) * tilt, math.sin(a) * tilt, 1.0))
            rr = rng.uniform(0.3, 1.6)
            shard(M, (math.cos(a) * rr, math.sin(a) * rr, -0.2), d, rng.uniform(5.5, 16) * (1.0 if k else 1.1), rng.uniform(0.9, 1.7), "Rock", "RockB")
        for _ in range(14):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(2.5, 6.5)
            rock(M, "Rock" if rng.random() < 0.6 else "RockB", (math.cos(a) * rr, math.sin(a) * rr, 0), rng.uniform(0.3, 0.8), squash=0.6, rough=0.6, sub=0, yaw=a)
    else:
        rock(M, "Rock", (0, 0, 0), 9.0, squash=0.38, rough=0.3, sub=2, stretch=(1.35, 1.0), top="RockB", thr=0.72)
        rock(M, "Rock", (-2.5, 2.0, 2.4), 4.0, squash=0.45, rough=0.3, sub=1, stretch=(1.2, 0.9), top="RockB", thr=0.7)
        for k in range(7):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(5, 10)
            d = Vector((-math.cos(a) * 0.3, -math.sin(a) * 0.3, 1.0))
            shard(M, (math.cos(a) * rr, math.sin(a) * rr * 0.75, 0.2), d, rng.uniform(3, 8), rng.uniform(0.6, 1.2), "Rock", "RockB", sides=4)
        for _ in range(16):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(11, 17)
            rock(M, "Rock" if rng.random() < 0.6 else "RockB", (math.cos(a) * rr * 1.2, math.sin(a) * rr, 0), rng.uniform(0.4, 1.2), squash=0.5, rough=0.6, sub=0, yaw=a)
    return M


# ----------------------------------------------------------------------------------------------
# Foudre : fulgurites, pitons
# ----------------------------------------------------------------------------------------------


def fulgur(M, start, d, L, r, depth, flat=False):
    rng = M.rng
    pts, radii = grow(rng, start, d, L, r, r * 0.55, 6, 0.0 if flat else 0.015, 0.24)
    radii = [a * (1 + 0.28 * math.sin(i * 2.3 + rng.uniform(0, 3))) for i, a in enumerate(radii)]
    tube(M.P("Glass"), pts, radii, 6, tip=True)
    if depth > 0:
        for _ in range(rng.choice((2, 2, 3))):
            u = rng.uniform(0.3, 0.85)
            p, tan, rad = sample(pts, radii, u)
            ax = rot_about(tan.orthogonal().normalized(), tan, rng.uniform(0, TAU))
            dd = rot_about(tan, ax, math.radians(rng.uniform(28, 60)))
            if flat:
                dd.z *= 0.1
            else:
                dd = (dd + Vector((0, 0, 0.18))).normalized()
            fulgur(M, p, dd, L * rng.uniform(0.5, 0.68), r * 0.66, depth - 1, flat)


def build_fulgurite(name, variant):
    pal = {"Glass": (170, 188, 170), "Sand": (178, 150, 112), "Ash": (60, 56, 56)}
    notes = {"arbre": "Fulgurite ramifiée (tubes de verre de foudre, 15 studs) dressée sur un monticule de sable vitrifié.",
             "touffe": "Touffe de cinq fulgurites courtes sortant d'un sable brûlé fissuré.",
             "reseau": "Réseau de fulgurites couché sur le sable : branches étalées en étoile, partiellement affleurantes."}[variant]
    M = Model(name, ["plateau_foudroye", "desert_rocheux", "plaine_cendres"], notes, pal)
    rng, sd = M.rng, M.seed
    R = 8.0 if variant != "reseau" else 14.0

    def zf(r, th):
        return max(0.0, (1.2 if variant != "reseau" else 0.5) * (1 - (r / R) ** 1.6)) + fbm(math.cos(th) * 2, math.sin(th) * 2, r * 0.2, sd, 2) * 0.25

    def cf(c):
        q = fbm(c.x * 0.07, c.y * 0.07, 0.3, sd + 1, 1)
        return "Ash" if q > 0.3 else "Sand"

    polar_patch(M, 0, 0, R, 8, 32, zf, cf, ragged=0.1, sd=sd)
    if variant == "arbre":
        fulgur(M, Vector((0, 0, -1.5)), Vector((0.1, 0.05, 1)), 15.0, 1.1, 3)
    elif variant == "touffe":
        for k in range(5):
            a = TAU * k / 5 + rng.uniform(-0.3, 0.3)
            rr = 0 if k == 0 else rng.uniform(1.2, 3.8)
            d = Vector((math.cos(a) * 0.35, math.sin(a) * 0.35, 1))
            fulgur(M, Vector((math.cos(a) * rr, math.sin(a) * rr, -1.0)), d, rng.uniform(5, 9.5), rng.uniform(0.55, 0.85), 2)
    else:
        for k in range(6):
            a = TAU * k / 6 + rng.uniform(-0.25, 0.25)
            d = Vector((math.cos(a), math.sin(a), 0.03))
            fulgur(M, Vector((0, 0, 0.35)), d, rng.uniform(9, 12), 0.62, 2, flat=True)
    for _ in range(8):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(R * 0.3, R * 0.9)
        rock(M, "Ash", (math.cos(a) * rr, math.sin(a) * rr, 0.3), rng.uniform(0.3, 0.7), squash=0.5, rough=0.5, sub=0)
    return M


def build_piton(name, variant):
    pal = {"Rock": (70, 64, 66), "RockB": (118, 104, 92), "Ash": (34, 30, 32), "Glass": (190, 206, 190)}
    notes = {"a": "Piton rocheux de 46 studs fendu par la foudre : fente brûlée (Ash) avec lueur (Glow), veine de verre de foudre (Glass) en zigzag, éclats au pied.",
             "b": "Deux pitons jumeaux (34 et 26 studs) pontés par une arche de verre fondu (Glass), flancs calcinés (Ash), fente incandescente."}[variant]
    M = Model(name, ["plateau_foudroye"], notes, pal)
    rng, sd = M.rng, M.seed

    def spire(cx, cy, H, r0, r1, lean, th_c, cleft_amp, sides=22, levels=22, sdo=0.0):
        nb = max(6, levels // 2)
        band = H / nb

        def sp(t, th):
            r = r0 * (1 - t) ** 0.75 + r1
            z = H * t
            fr = (z / band) % 1.0
            flute = abs(noise.noise(Vector((math.cos(th) * 3.2, math.sin(th) * 3.2, t * 0.8 + sd)))) 
            m = 1 + 0.22 * fbm(math.cos(th) * 1.3, math.sin(th) * 1.3, t * 2.4, sd + sdo, 3) * 2 + 0.05 * (fr - 0.5) - 0.16 * (1 - min(1.0, flute / 0.25)) ** 2
            cf = cleft_amp * math.exp(-(angdiff(th, th_c) / 0.2) ** 2) * ss(0.02, 0.2, t) * (1 - ss(0.72, 0.96, t))
            rr = r * m * (1 - cf)
            return Vector((cx + lean[0] * t ** 1.6 + math.cos(th) * rr, cy + lean[1] * t ** 1.6 + math.sin(th) * rr, z))

        rings = [[sp(i / levels, TAU * k / sides) for k in range(sides)] for i in range(levels + 1)]
        for i in range(levels):
            for k in range(sides):
                j = (k + 1) % sides
                pts = [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]
                thm = TAU * (k + 0.5) / sides
                if abs(angdiff(thm, th_c)) < 0.36 and 0.03 < (i + 0.5) / levels < 0.8:
                    part = "Ash"
                else:
                    q = fbm(thm * 0.9, i * 0.25, 0.0, sd + sdo + 2, 1)
                    part = "RockB" if q > 0.06 else "Rock"
                face(M.P(part), pts, ref=Vector((cx, cy, pts[0].z)))
        top = rings[-1]
        c = sum(top, Vector()) / sides
        for k in range(sides):
            face(M.P("Rock"), [top[k], top[(k + 1) % sides], c + Vector((0, 0, r1 * 1.6 + 0.6))], ref=Vector((cx, cy, c.z - 3)))
        # lueur dans la fente
        G = M.P("Glow")
        pts = []
        for i in range(2, int(levels * 0.62)):
            t = i / levels
            p = sp(t, th_c)
            nrm = Vector((math.cos(th_c), math.sin(th_c), 0))
            side = Vector((-math.sin(th_c), math.cos(th_c), 0))
            w = 0.5 + 0.35 * math.sin(i * 1.7)
            pts.append((p + nrm * 0.3 - side * w, p + nrm * 0.3 + side * w))
        for a, b in zip(pts, pts[1:]):
            face(G, [a[0], a[1], b[1], b[0]], ref=Vector((cx, cy, a[0].z)))
        # veine de verre en zigzag
        vp = []
        for i in range(levels * 2 + 1):
            t = 1 - i / (levels * 2) * 0.97
            th = th_c + 1.0 + 0.4 * math.sin(i * 1.9) + 0.1 * i / 4
            p = sp(t, th)
            o = Vector((p.x - cx - lean[0] * t ** 1.6, p.y - cy - lean[1] * t ** 1.6, 0))
            vp.append(p + (o.normalized() * 0.25 if o.length > 1e-3 else Vector()))
        tube(M.P("Glass"), vp, [0.4 * (1 - i / len(vp) * 0.4) for i in range(len(vp))], 5, tip=False)
        return sp

    if variant == "a":
        spire(0, 0, 46, 7.5, 1.6, (2.5, 1.0), -1.3, 0.8)
        rr0 = 6.5
    else:
        sp1 = spire(-5.5, 0, 34, 6.2, 1.4, (-2.0, 0.8), -1.6, 0.78, sdo=1.0)
        sp2 = spire(5.5, 1.5, 26, 5.2, 1.2, (1.6, -0.5), -1.2, 0.7, sides=18, levels=18, sdo=2.0)
        a, b = sp1(0.52, 0.0), sp2(0.7, math.pi)
        mid = (a + b) / 2 + Vector((0, 0, 3.0))
        pts = [a, (a + mid) / 2 + Vector((0, 0, 1.2)), mid, (b + mid) / 2 + Vector((0, 0, 1.0)), b]
        tube(M.P("Glass"), pts, [0.9, 1.2, 1.35, 1.2, 0.9], 6, tip=False)
        rr0 = 8.5
    for _ in range(8):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(rr0, rr0 + 7)
        p0 = Vector((math.cos(a) * rr, math.sin(a) * rr, 0.8))
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.08))
        prism(M, "Rock" if rng.random() < 0.5 else "RockB", p0, p0 + d.normalized() * rng.uniform(3, 7), rng.uniform(0.9, 1.7), sides=6, jit=0.12, slant=0.4)
    for _ in range(18):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(rr0 - 1.5, rr0 + 11)
        rock(M, "Rock" if rng.random() < 0.55 else "RockB", (math.cos(a) * rr, math.sin(a) * rr, 0), rng.uniform(0.7, 2.4), squash=0.75, rough=0.42, yaw=a, alt=("Ash", 0.25))
    return M


def build_aimantee(name, variant):
    pal = {"Rock": (52, 50, 58), "RockB": (92, 86, 98), "Glow": (110, 190, 255), "Accent": (160, 78, 54), "Ash": (40, 36, 38)}
    notes = {"a": "Bloc aimanté de 12 studs en lévitation à 3 studs du sol, anneaux d'énergie (Glow bleu), filons de minerai (Accent), satellites flottants.",
             "b": "Totem de quatre dalles aimantées superposées en apesanteur (1,2 stud d'écart), anneaux Glow entre les dalles, socle brûlé."}[variant]
    M = Model(name, ["plateau_foudroye", "volcan_actif"], notes, pal)
    rng, sd = M.rng, M.seed
    polar_patch(M, 0, 0, 11, 6, 28, lambda r, th: -0.35 * (1 - ss(0, 6, r)) + fbm(math.cos(th) * 2, math.sin(th) * 2, r * 0.2, sd, 2) * 0.25,
                lambda c: "Ash" if math.hypot(c.x, c.y) < 8 else "Rock", ragged=0.1, sd=sd)
    if variant == "a":
        rock(M, "Rock", (0, 0, 9.4), 6.0, squash=0.95, rough=0.34, sub=3, stretch=(1.0, 0.9), sink=3.0, alt=("RockB", 0.3))
        for _ in range(40):
            rock(M, "Accent", (rng.uniform(-3.5, 3.5), rng.uniform(-3.5, 3.5), rng.uniform(5.5, 13.5)), 0.7, squash=0.25, rough=0.3, sub=0, sink=3.0)
        for zz, a0, a1 in ((0.1, 6.6, 7.5), (1.2, 5.8, 6.2), (3.0, 4.4, 4.9), (15.5, 3.6, 4.0), (17.0, 2.4, 2.7)):
            ring_flat(M, "Glow", (0, 0, zz), a0, a1, 72)
        for k in range(18):
            a = TAU * k / 18 + rng.uniform(-0.2, 0.2)
            rr = rng.uniform(7, 12)
            rock(M, "Rock" if k % 2 else "RockB", (math.cos(a) * rr, math.sin(a) * rr, rng.uniform(3, 16)), rng.uniform(0.4, 1.7), squash=0.8, rough=0.45, sub=1, sink=3.0, alt=("Glow", 0.1))
        for k in range(10):
            a = TAU * k / 10 + 0.6
            rock(M, "RockB" if k % 2 else "Rock", (math.cos(a) * 9.5, math.sin(a) * 9.5, 0), rng.uniform(1.0, 2.2), squash=0.6, rough=0.4, sub=1, yaw=a, alt=("Accent", 0.1))
        for _ in range(30):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(3, 10.5)
            rock(M, "Rock", (math.cos(a) * rr, math.sin(a) * rr, 0), rng.uniform(0.2, 0.55), squash=0.6, rough=0.5, sub=1, yaw=a)
    else:
        z = 0.8
        for i, r in enumerate((4.6, 3.8, 3.0, 2.2)):
            rock(M, "Rock" if i % 2 == 0 else "RockB", (rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), z + r * 0.4), r, squash=0.4, rough=0.3, sub=2, sink=3.0, yaw=rng.uniform(0, TAU),
                 top="RockB" if i % 2 == 0 else "Rock", thr=0.8, alt=("Accent", 0.06))
            ring_flat(M, "Glow", (0, 0, z + r * 0.8 + 0.5), r * 0.9, r * 1.1, 64)
            z += r * 0.8 + 2.4
        ring_flat(M, "Glow", (0, 0, 0.12), 5.4, 6.0, 72)
        for k in range(16):
            a = TAU * k / 16 + 0.3
            rock(M, "Rock" if k % 2 else "RockB", (math.cos(a) * rng.uniform(6.8, 9.5), math.sin(a) * rng.uniform(6.8, 9.5), 0), rng.uniform(0.7, 2.0), squash=0.7, rough=0.4, sub=1, yaw=a, alt=("Ash", 0.2))
        for k in range(14):
            a = rng.uniform(0, TAU)
            rock(M, "Rock" if k % 2 else "RockB", (math.cos(a) * rng.uniform(4, 9), math.sin(a) * rng.uniform(4, 9), rng.uniform(2, 12)), rng.uniform(0.3, 0.8), squash=0.8, rough=0.45, sub=1, sink=3.0, alt=("Glow", 0.1))
    return M


# ----------------------------------------------------------------------------------------------
# Arbres pétrifiés, calcinés, souche, ossements, forge
# ----------------------------------------------------------------------------------------------


def bark(M, pts, radii, sides=16, ridge=0.2, rough=0.07, jag=None, ember=None, cols=("Rock", "RockB"), sd=0.0, notch=None,
         cap=("Accent", "RockB"), cap_bottom=False, flat_top=True):
    rng = M.rng
    n = len(pts)
    tans = [(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized() for i in range(n)]
    side = tans[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        t = tans[i]
        side = (side - t * side.dot(t)).normalized()
        other = t.cross(side)
        rad = max(radii[i], 0.08)
        ring = []
        for k in range(sides):
            a = TAU * k / sides
            m = 1.0 - ridge * (k % 2) + fbm(k * 0.9, i * 0.7, 0.0, sd, 2) * rough * 2
            if notch and notch[0] <= i <= notch[1] and k in notch[2]:
                m *= 0.72
            ring.append(pts[i] + (side * math.cos(a) + other * math.sin(a)) * rad * m)
        rings.append(ring)
    if jag:
        t = tans[-1]
        for k in range(sides):
            rings[-1][k] = rings[-1][k] + t * jag * radii[-1] * ((k * 7 % 5) / 4.0 * 1.1 + rng.uniform(0, 0.3))
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            if ember is not None and k % 2 == 1 and fbm(i * 0.45, k * 0.8, 1.3, sd + 5, 2) > ember:
                part = "Glow"
            else:
                part = cols[1] if ((k % 2 == 0) != (fbm(i * 0.3, k * 0.2, 0.5, sd + 2, 1) > 0.12)) else cols[0]
            M.P(part).poly([rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]])
    top = rings[-1]
    t = tans[-1]
    c0 = sum(top, Vector()) / sides
    if jag:
        inner = [c0 + (p - c0) * 0.62 - t * 0.2 * radii[-1] for p in top]
        center = c0 - t * 0.5 * radii[-1]
        for k in range(sides):
            j = (k + 1) % sides
            M.P(cap[0]).poly([top[k], top[j], inner[j], inner[k]])
            M.P(cap[1]).poly([inner[k], inner[j], center])
    elif flat_top:
        M.P(cols[0]).poly(top)
    if cap_bottom:
        M.P(cols[0]).poly(list(reversed(rings[0])))
    return rings, tans


def ring_cap(M, ring, t, fracs=(0.78, 0.55, 0.32), cols=("Accent", "RockB")):
    """Face de coupe avec cernes concentriques."""
    c0 = sum(ring, Vector()) / len(ring)
    prev = ring
    seq = [[c0 + (p - c0) * f for p in ring] for f in fracs]
    for q, nxt in enumerate(seq):
        part = cols[q % 2]
        for k in range(len(ring)):
            j = (k + 1) % len(ring)
            M.P(part).poly([prev[k], prev[j], nxt[j], nxt[k]])
        prev = nxt
    for k in range(len(ring)):
        M.P(cols[len(seq) % 2]).poly([prev[k], prev[(k + 1) % len(ring)], c0])


def stone_tree(M, H, R, lean, branches, cracks=(), flare=1.0, roots=5, ember=None, crystals=True, cap=("Accent", "RockB"), cols=("Rock", "RockB"),
               buried=0.5, frags=3, sd=0.0, notch=None):
    rng = M.rng
    nseg = 20
    pts, radii = grow(rng, (0, 0, -buried), Vector((lean[0], lean[1], 1.0)), H + buried, R, R * 0.5, nseg, 0.03, 0.05)
    radii = [r * (1 + flare * (1 - i / nseg) ** 3) for i, r in enumerate(radii)]
    cuts = [0] + [max(2, min(nseg - 2, round(f * nseg))) for f in cracks] + [nseg]
    shifts = [Vector((0, 0, 0))]
    for _ in cuts[1:-1]:
        shifts.append(shifts[-1] + Vector((rng.uniform(-0.14, 0.14) * R, rng.uniform(-0.14, 0.14) * R, 0)))
    for q in range(len(cuts) - 1):
        a, b = cuts[q], cuts[q + 1]
        sp = [p + shifts[q] for p in pts[a:b + 1]]
        last = q == len(cuts) - 2
        rings, tans = bark(M, sp, radii[a:b + 1], sides=24, ridge=0.2, jag=0.9 if last else None, ember=ember, cols=cols, sd=sd + q, cap=cap,
                           cap_bottom=q > 0, notch=notch if q == 0 else None)
        if not last and crystals:
            top = rings[-1]
            c0 = sum(top, Vector()) / len(top)
            for _ in range(16):
                p = c0 + (top[rng.randrange(len(top))] - c0) * rng.uniform(0.3, 0.8)
                d = (Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 1))).normalized()
                prism(M, "Accent", p, p + d * rng.uniform(0.8, 2.2), rng.uniform(0.22, 0.4), sides=4, jit=0.1, r2=0.08, ang0=rng.uniform(0, 1))
        if not last and not crystals:
            for k in range(0, 24, 3):
                tetra(M.P("Glow"), rings[-1][k] + Vector((0, 0, 0.1)), rng.uniform(0.15, 0.3), rng)
    if roots:
        for k in range(roots):
            a = TAU * k / roots + rng.uniform(-0.3, 0.3)
            d = Vector((math.cos(a), math.sin(a), 0))
            rp = [d * R * 0.5 + Vector((0, 0, R * 1.5)), d * R * 1.4 + Vector((0, 0, R * 0.6)), d * R * 2.1 + Vector((0, 0, -R * 0.2))]
            tube(M.P(cols[0] if k % 3 else cols[1]), rp, [R * 0.9, R * 0.62, R * 0.25], 7)
    for (t, az, el, L, rrel) in branches:
        pos, tan, rad = sample(pts, radii, t)
        qi = max(i for i, c in enumerate(cuts[:-1]) if c <= t * nseg)
        pos = pos + shifts[qi]
        e = math.radians(el)
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        bp, br = grow(rng, pos, d, L, rad * rrel, rad * rrel * 0.5, 9, 0.03, 0.07)
        bark(M, bp, br, sides=12, ridge=0.14, jag=0.8, ember=ember, cols=cols, sd=sd + 9, cap=cap)
        if rng.random() < 0.7:
            p2, t2, r2 = sample(bp, br, 0.55)
            d2 = (t2 + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 0.4))).normalized()
            sp2, sr2 = grow(rng, p2, d2, L * 0.28, r2 * 0.55, r2 * 0.3, 3, 0.0, 0.05)
            bark(M, sp2, sr2, sides=6, ridge=0.1, jag=0.7, ember=ember, cols=cols, sd=sd + 13, cap=cap)
    for _ in range(frags):
        a = rng.uniform(0, TAU)
        rr = R * rng.uniform(2.2, 4.0)
        rf = R * rng.uniform(0.25, 0.4)
        p0 = Vector((math.cos(a) * rr, math.sin(a) * rr, rf * 0.7))
        dd = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.05)).normalized()
        fp = [p0 + dd * (rng.uniform(2.0, 4.0) * i / 3) for i in range(4)]
        bark(M, fp, [rf, rf * 0.95, rf * 0.9, rf * 0.85], sides=8, ridge=0.12, jag=0.8, ember=ember, cols=cols, sd=sd + 21, cap=cap, cap_bottom=True)
    for _ in range(26):
        a = rng.uniform(0, TAU)
        rr = R * rng.uniform(1.8, 4.5)
        rock(M, cols[0] if rng.random() < 0.6 else cols[1], (math.cos(a) * rr, math.sin(a) * rr, 0), R * rng.uniform(0.12, 0.38), squash=0.7, rough=0.45, sub=2 if _ < 8 else 1, yaw=a,
             alt=("Accent", 0.18) if crystals else ("Ash", 0.3))


def build_petrifie(name, variant):
    pal = {"Rock": (112, 98, 86), "RockB": (168, 148, 124), "Accent": (214, 120, 96), "Ash": (150, 140, 128)}
    notes = {"a": "Tronc pétrifié debout (24 studs), deux fractures décalées avec cristaux, trois branches cassées à coupe agatisée (Accent/RockB), racines de pierre.",
             "b": "Tronc pétrifié penché (20 studs) : encoche fissurée, grande branche arquée cassée, éclats au sol.",
             "c": "Tronc pétrifié couché (28 studs) : une extrémité sectionnée avec cernes concentriques, l'autre brisée, moignons de branches.",
             "d": "Souche géante pétrifiée (13 studs) : racines élargies, brèche béante, deux branches brisées dressées."}[variant]
    M = Model(name, ["foret_petrifiee"], notes, pal)
    rng, sd = M.rng, M.seed
    if variant == "a":
        stone_tree(M, 24, 2.7, (0.1, 0.05), [(0.55, 0.6, 52, 9, 0.4), (0.72, 2.9, 62, 7.5, 0.36), (0.84, 4.5, 48, 6, 0.32)], cracks=(0.35, 0.62), flare=1.0, sd=sd, frags=8)
    elif variant == "b":
        stone_tree(M, 20, 2.5, (0.5, 0.15), [(0.5, 0.2, 70, 13, 0.42), (0.7, 3.4, 50, 6.5, 0.34)], cracks=(0.45,), flare=1.1, sd=sd, notch=(4, 10, (3, 4, 5, 6, 7)), frags=8)
    elif variant == "d":
        stone_tree(M, 13, 4.4, (0.05, 0.1), [(0.55, 1.0, 40, 8, 0.42), (0.7, 4.2, 35, 6.5, 0.4)], cracks=(), flare=1.8, roots=7, sd=sd, notch=(0, 14, (2, 3, 4, 5, 6, 7, 8)), frags=9)
        G = M.P("Accent")
        for k in range(8):
            a = math.radians(rng.uniform(-30, 30)) + 3.2
            p = Vector((math.cos(a) * 3.5, math.sin(a) * 3.5, rng.uniform(0.5, 3.5)))
            prism(M, "Accent", p, p + Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 0.4)) * rng.uniform(1.2, 2.4), rng.uniform(0.25, 0.4), sides=4, jit=0.1, r2=0.07)
        del G
    else:
        R = 2.8
        L = 28.0
        pts = [Vector((-L / 2 + L * i / 20, 0.3 * math.sin(i * 0.35), R * 0.85 + 0.2 * math.sin(i * 0.25))) for i in range(21)]
        radii = [R * (1.0 - 0.18 * i / 20) * (1.5 if i == 0 else 1.0) for i in range(21)]
        rings, _ = bark(M, pts, radii, sides=24, ridge=0.13, jag=0.9, sd=sd, flat_top=False)
        # extrémité sciée : face de coupe orientée vers -X
        cutr = list(rings[0])
        c0 = sum(cutr, Vector()) / 24
        seq = [cutr] + [[c0 + (p - c0) * f for p in cutr] for f in (0.8, 0.6, 0.42, 0.24)]
        for q in range(len(seq) - 1):
            for k in range(24):
                j = (k + 1) % 24
                M.P("Accent" if q % 2 == 0 else "RockB").poly([seq[q][j], seq[q][k], seq[q + 1][k], seq[q + 1][j]])
        for k in range(24):
            M.P("RockB").poly([seq[-1][(k + 1) % 24], seq[-1][k], c0])
        for (u, az, L2) in ((0.3, 1.2, 5.5), (0.52, -1.1, 6.5), (0.74, 1.5, 4.5), (0.86, -0.7, 3.5)):
            p, t, r_ = sample(pts, radii, u)
            d = Vector((0.2 * math.cos(az), math.sin(az) * 0.7, 0.75)).normalized()
            bp, br = grow(rng, p + Vector((0, 0, r_ * 0.7)), d, L2, r_ * 0.4, r_ * 0.2, 8, 0.0, 0.07)
            bark(M, bp, br, sides=12, ridge=0.14, jag=0.8, sd=sd + 3)
        for _ in range(20):
            p = pts[rng.randrange(2, 19)] + Vector((rng.uniform(-0.8, 0.8), rng.uniform(-0.6, 0.6), R * 0.9))
            prism(M, "Accent", p, p + Vector((rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), 1)) * rng.uniform(0.8, 1.8), rng.uniform(0.22, 0.38), sides=4, jit=0.1, r2=0.07)
        for _ in range(30):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(5, 18)
            rock(M, "Rock" if rng.random() < 0.6 else "RockB", (math.cos(a) * rr * 1.0, math.sin(a) * rr * 0.4 + (4.5 if rng.random() < 0.5 else -4.5), 0), rng.uniform(0.5, 1.4), squash=0.7, rough=0.45, yaw=a)
    return M


def build_calcine(name, variant):
    pal = {"Rock": (34, 30, 30), "RockB": (84, 78, 76), "Glow": (255, 98, 20), "Ash": (132, 128, 126), "Accent": (60, 54, 52)}
    notes = {"a": "Tronc calciné debout (17 studs), écorce en plaques craquelées avec braises (Glow) dans les fissures, sommet brisé incandescent, cendres au pied.",
             "b": "Tronc calciné abattu (21 studs) et fendu : plaques d'écorce, braises entre les crevasses, branches brisées, cendres."}[variant]
    M = Model(name, ["plaine_cendres", "volcan_actif", "foret_petrifiee"], notes, pal)
    rng, sd = M.rng, M.seed
    polar_patch(M, 0, 0, 9 if variant == "a" else 13, 5, 26, lambda r, th: fbm(math.cos(th) * 2, math.sin(th) * 2, r * 0.2, sd, 2) * 0.25,
                lambda c: "Ash" if fbm(c.x * 0.07, c.y * 0.07, 0.2, sd, 1) > 0.12 else "Rock", ragged=0.12, sd=sd)
    if variant == "a":
        stone_tree(M, 17, 1.9, (0.25, 0.1), [(0.6, 0.8, 50, 6.5, 0.4), (0.78, 3.9, 58, 5, 0.36)], cracks=(0.5,), flare=0.9, roots=5, ember=0.3,
                   crystals=False, cap=("Glow", "Rock"), cols=("Rock", "RockB"), frags=3, sd=sd, buried=0.3)
    else:
        R = 2.0
        L = 21.0
        pts = [Vector((-L / 2 + L * i / 9, 0.35 * math.sin(i * 0.8), R * 0.8)) for i in range(10)]
        radii = [R * (1 - 0.2 * i / 9) for i in range(10)]
        bark(M, pts, radii, sides=12, ridge=0.18, jag=0.9, ember=0.3, cols=("Rock", "RockB"), cap=("Glow", "Rock"), sd=sd, flat_top=False, cap_bottom=False)
        for (u, az, L2) in ((0.25, 1.0, 5.5), (0.45, -1.2, 6.0), (0.7, 0.9, 4.5)):
            p, t, r_ = sample(pts, radii, u)
            d = Vector((0.25, math.sin(az) * 0.6, 0.8)).normalized()
            bp, br = grow(rng, p + Vector((0, 0, r_ * 0.6)), d, L2, r_ * 0.4, r_ * 0.18, 4, 0.0, 0.08)
            bark(M, bp, br, sides=7, ridge=0.14, jag=0.8, ember=0.32, cols=("Rock", "RockB"), cap=("Glow", "Rock"), sd=sd + 3)
        c0 = pts[0]
        M.P("Rock").poly([c0 + Vector((0, math.cos(a) * R, math.sin(a) * R)) for a in (TAU * k / 12 for k in range(12))][::-1])
        for _ in range(16):
            p = pts[rng.randrange(1, 9)] + Vector((rng.uniform(-0.5, 0.5), rng.uniform(-1.2, 1.2), R * 0.95))
            tetra(M.P("Glow"), p, rng.uniform(0.15, 0.3), rng)
        for _ in range(10):
            a = rng.uniform(0, TAU)
            rr = rng.uniform(3.5, 8)
            rock(M, "Rock" if rng.random() < 0.6 else "RockB", (math.cos(a) * rr, math.sin(a) * rr * 0.7, 0), rng.uniform(0.4, 1.0), squash=0.6, rough=0.5, yaw=a, alt=("Ash", 0.3))
    return M


def build_souche():
    pal = {"Rock": (34, 30, 30), "RockB": (84, 78, 76), "Glow": (255, 98, 20), "Ash": (132, 128, 126), "Accent": (60, 54, 52)}
    M = Model("souche_fendue", ["plaine_cendres", "volcan_actif", "foret_petrifiee"],
              "Souche calcinée fendue en trois éclats divergents (5 à 7 studs), braises (Glow) au cœur de la fente, racines et cendres.", pal)
    rng, sd = M.rng, M.seed
    polar_patch(M, 0, 0, 8, 4, 24, lambda r, th: fbm(math.cos(th) * 2, math.sin(th) * 2, r * 0.2, sd, 2) * 0.2,
                lambda c: "Ash" if fbm(c.x * 0.07, c.y * 0.07, 0.2, sd, 1) > 0.12 else "Rock", ragged=0.12, sd=sd)
    for k in range(3):
        a = TAU * k / 3 + 0.5
        base = Vector((math.cos(a) * 1.0, math.sin(a) * 1.0, -0.4))
        lean = Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, 1.0))
        hh = rng.uniform(4.8, 7.2)
        pts, radii = grow(rng, base, lean, hh, 2.1, 1.3, 5, 0.0, 0.05)
        bark(M, pts, radii, sides=9, ridge=0.2, jag=1.1, ember=0.28, cols=("Rock", "RockB"), cap=("Glow", "Rock"), sd=sd + k, cap_bottom=True)
    for k in range(5):
        a = TAU * k / 5 + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a), math.sin(a), 0))
        tube(M.P("Rock" if k % 2 else "RockB"), [d * 1.5 + Vector((0, 0, 1.8)), d * 3.5 + Vector((0, 0, 0.7)), d * 5.5 + Vector((0, 0, -0.3))], [1.0, 0.6, 0.2], 6)
    blob_poly(M, "Glow", (0, 0, 0.6), 1.1, 6)
    for _ in range(10):
        tetra(M.P("Glow"), Vector((rng.uniform(-1.2, 1.2), rng.uniform(-1.2, 1.2), rng.uniform(0.6, 2.4))), rng.uniform(0.15, 0.32), rng)
    for _ in range(9):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(3.5, 7)
        rock(M, "Rock" if rng.random() < 0.6 else "RockB", (math.cos(a) * rr, math.sin(a) * rr, 0), rng.uniform(0.35, 0.9), squash=0.6, rough=0.5, yaw=a, alt=("Ash", 0.3))
    return M


def build_ossements():
    pal = {"Rock": (46, 40, 38), "RockB": (208, 196, 174), "Glow": (255, 110, 30), "Ash": (92, 88, 86), "Accent": (150, 130, 100)}
    M = Model("ossements_brules", ["plaine_cendres", "volcan_actif", "foret_petrifiee", "plateau_foudroye"],
              "Dépouille d'une grande bête : cage thoracique à demi effondrée (RockB os, Rock calciné), colonne, crâne à crocs et cornes, os épars, sol brûlé (Ash) et braises.", pal)
    rng, sd = M.rng, M.seed
    polar_patch(M, 0, 0, 17, 7, 36, lambda r, th: fbm(math.cos(th) * 2, math.sin(th) * 2, r * 0.2, sd, 2) * 0.25,
                lambda c: "Ash" if fbm(c.x * 0.06, c.y * 0.06, 0.2, sd, 1) > 0.1 else "Rock", ragged=0.12, sd=sd)

    def bone(pts, radii, sides=6, charred=0.5):
        k = rng.randint(1, max(1, len(pts) - 2))
        if rng.random() < charred:
            tube(M.P("RockB"), pts[:k + 1], radii[:k + 1], sides, tip=False)
            tube(M.P("Rock"), pts[k:], radii[k:], sides, tip=True)
        else:
            tube(M.P("RockB"), pts, radii, sides, tip=True)

    # colonne
    ns = 19
    sp = []
    for i in range(ns):
        x = -11 + i * 1.2
        z = 5.0 - 3.6 * ss(0.55, 1.0, abs(x) / 11) + (0.3 * math.sin(i))
        sp.append(Vector((x, 1.0 * math.sin(i * 0.5), z)))
    for i, p in enumerate(sp):
        r = 0.9 * (1 - 0.35 * i / ns)
        prism(M, "RockB" if i % 3 else "Rock", p - Vector((0.55, 0, 0)), p + Vector((0.55, 0, 0)), r, sides=10, jit=0.08)
        for sg in (1, -1):
            prism(M, "RockB", p + Vector((0, sg * r * 0.8, 0.1)), p + Vector((0.1, sg * (r + 0.9), 0.5)), 0.22, sides=5, jit=0.1, r2=0.1)
        prism(M, "RockB" if i % 4 else "Rock", p, p + Vector((0.1, 0, 1.8 - 0.6 * i / ns)), 0.32, sides=7, jit=0.1, r2=0.1)
    # côtes
    for i in range(3, 15):
        p = sp[i]
        Ry = 3.6 + math.sin((i - 3) / 11 * math.pi) * 1.8
        Rz = max(2.4, p.z * 0.85)
        for s in (1, -1):
            collapsed = rng.random() < 0.3
            psi_max = rng.uniform(1.1, 1.75)
            rp, rr = [], []
            for q in range(9):
                psi = psi_max * q / 8
                y = s * Ry * math.sin(psi)
                z = p.z - Rz * (1 - math.cos(psi))
                v = Vector((p.x + 0.35 * math.sin(psi), p.y + y, z))
                if collapsed:
                    v = Vector((v.x, p.y + s * (Ry * 1.2) * psi / psi_max, max(0.6, p.z - (p.z - 0.6) * psi / psi_max * 1.1)))
                rp.append(v)
                rr.append(0.42 * (1 - 0.55 * q / 8))
            bone(rp, rr, 6, 0.5)
    # crâne
    sx = 13.2
    rock(M, "RockB", (sx, 0, 2.2), 2.4, squash=0.8, rough=0.2, sub=2, stretch=(1.4, 0.85), sink=0.8, alt=("Rock", 0.2))
    prism(M, "RockB", Vector((sx + 1.8, 0, 1.9)), Vector((sx + 5.6, 0, 1.5)), 1.1, sides=5, jit=0.05, r2=0.65, ang0=0.3)
    prism(M, "Rock", Vector((sx + 1.5, 0, 1.0)), Vector((sx + 5.4, 0, 0.5)), 0.7, sides=5, jit=0.05, r2=0.45, ang0=0.3)
    for s in (1, -1):
        for q in range(6):
            x = sx + 2.0 + q * 0.7
            prism(M, "RockB", Vector((x, s * 0.65, 1.3)), Vector((x + 0.1, s * 0.65, 0.35)), 0.2, sides=4, jit=0.05, r2=0.04)
        rock(M, "Rock", (sx + 0.9, s * 1.45, 2.6), 0.62, squash=0.8, rough=0.2, sub=0, sink=2.0)
        hp = [Vector((sx - 0.6, s * 1.5, 3.2)), Vector((sx - 1.6, s * 2.6, 4.6)), Vector((sx - 1.2, s * 3.2, 6.4)), Vector((sx - 0.3, s * 3.0, 7.6))]
        tube(M.P("RockB"), hp, [0.55, 0.42, 0.3, 0.12], 5, tip=True)
    # os épars
    for _ in range(9):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(6, 15)
        p0 = Vector((math.cos(a) * rr, math.sin(a) * rr * 0.8, 0.5))
        d = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)).normalized()
        L = rng.uniform(3, 5.5)
        tube(M.P("RockB" if rng.random() < 0.6 else "Rock"), [p0, p0 + d * L * 0.5, p0 + d * L], [0.4, 0.3, 0.4], 6, tip=False)
        rock(M, "RockB", p0, 0.7, squash=0.8, rough=0.2, sub=1, sink=1.5)
        rock(M, "RockB", p0 + d * L, 0.65, squash=0.8, rough=0.2, sub=1, sink=1.5)
    for _ in range(10):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(2, 11)
        tetra(M.P("Glow"), Vector((math.cos(a) * rr, math.sin(a) * rr * 0.8, 0.25)), rng.uniform(0.15, 0.3), rng)
    for _ in range(30):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(8, 16)
        rock(M, "Rock" if rng.random() < 0.6 else "Ash", (math.cos(a) * rr, math.sin(a) * rr * 0.8, 0), rng.uniform(0.4, 1.0), squash=0.6, rough=0.5, yaw=a)
    return M


def build_forge():
    pal = {"Rock": (44, 40, 46), "RockB": (86, 78, 84), "Accent": (196, 98, 52), "Ash": (70, 66, 68), "Glow": (255, 120, 26)}
    M = Model("forge_naturelle", ["volcan_actif"],
              "Forge naturelle : arche de basalte (colonnes hexagonales rayonnantes sur trois rangées), chambre de braises (Glow), cheminée de tirage, enclume de roche et minerai (Accent).", pal)
    rng, sd = M.rng, M.seed
    polar_patch(M, 0, 0, 20, 8, 36, lambda r, th: fbm(math.cos(th) * 2, math.sin(th) * 2, r * 0.15, sd, 2) * 0.3 - 0.15,
                lambda c: "Ash" if fbm(c.x * 0.06, c.y * 0.06, 0.2, sd, 1) > 0.15 else "Rock", ragged=0.08, sd=sd)
    a_, b_ = 6.0, 8.0
    n = 12
    for row, y in enumerate((-3.6, 0.0, 3.6)):
        for i in range(n):
            ph = (i + 0.5 + (0.5 if row == 1 else 0.0) * (1 if i < n - 1 else 0)) * math.pi / n
            inner = Vector((a_ * math.cos(ph), y + rng.uniform(-0.15, 0.15), b_ * math.sin(ph)))
            nrm = Vector((math.cos(ph) / a_, 0, math.sin(ph) / b_)).normalized()
            L = 4.3 + rng.uniform(-0.8, 1.6) + (1.0 if ph < 0.5 or ph > math.pi - 0.5 else 0)
            part = "RockB" if rng.random() < 0.3 else "Rock"
            prism(M, part, inner - nrm * 0.2, inner + nrm * L, 1.45, sides=6, jit=0.05, slant=rng.uniform(-0.4, 0.4), ang0=rng.uniform(0, 1))
    for s in (-1, 1):
        for q in range(7):
            x = s * (a_ + 3.2 + q * 1.35 * 0.0 + rng.uniform(-0.5, 5.0))
            y = rng.uniform(-5.0, 5.0)
            hex_column(M, x, y, -0.4, rng.uniform(2.5, 8.5), rng.uniform(1.1, 1.5), (s * 0.02, 0.0))
    # braises dans la chambre
    G = M.P("Glow")
    bed = ring_pts(0, 0, 0.3, 4.6, 4.2, 22, lambda a: 1 + 0.18 * fbm(math.cos(a) * 2, math.sin(a) * 2, 0.5, sd, 2) * 2)
    for k in range(22):
        face(G, [bed[k], bed[(k + 1) % 22], Vector((0, 0, 0.3))], up=True)
    for _ in range(26):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(0, 4.4)
        tetra(G, Vector((math.cos(a) * rr, math.sin(a) * rr * 0.9, 0.5 + rng.uniform(0, 0.5))), rng.uniform(0.22, 0.5), rng)
    for k in range(10):
        a = TAU * k / 10
        rock(M, "RockB", (math.cos(a) * 5.0, math.sin(a) * 4.6, 0), rng.uniform(0.6, 1.1), squash=0.6, rough=0.4, yaw=a)
    # veines incandescentes sur la voûte
    for ph in (0.7, 1.4, 2.2):
        for yy in (-2.0, 2.0):
            p = Vector((a_ * math.cos(ph), yy, b_ * math.sin(ph)))
            nrm = Vector((-math.cos(ph) / a_, 0, -math.sin(ph) / b_)).normalized()
            tdir = Vector((-a_ * math.sin(ph), 0, b_ * math.cos(ph))).normalized()
            w = Vector((0, 0.35, 0))
            q0, q1 = p - tdir * 1.2 + nrm * 0.45, p + tdir * 1.2 + nrm * 0.45
            face(G, [q0 - w, q0 + w, q1 + w, q1 - w], ref=Vector((0, 0, b_ * 0.4)) + Vector((0, 0, 0)) * 0 - Vector((0, 0, 6)))
    chimney(M, 0, 0, 3.6, 2.8, 2.5, 1.9, 1.7, sides=9, levels=4, sulfur=0.3, z0=11.6, crystals=8, drips=2, rocks=0, flare=1.2)
    # enclume et minerai
    prism(M, "RockB", Vector((0, -9.0, -0.2)), Vector((0, -9.0, 1.6)), 2.5, sides=6, jit=0.04, r2=2.2, slant=0.1)
    prism(M, "Rock", Vector((0, -9.0, 1.6)), Vector((0, -9.0, 2.4)), 3.0, sides=6, jit=0.04, r2=2.4, slant=0.0)
    for _ in range(6):
        tetra(M.P("Accent"), Vector((rng.uniform(-1.6, 1.6), -9.0 + rng.uniform(-1.6, 1.6), 2.7)), rng.uniform(0.25, 0.5), rng)
    for _ in range(14):
        a = rng.uniform(0, TAU)
        rr = rng.uniform(10, 17)
        rock(M, "Rock" if rng.random() < 0.6 else "RockB", (math.cos(a) * rr, math.sin(a) * rr * 0.8, 0), rng.uniform(0.6, 1.7), squash=0.65, rough=0.45, yaw=a, alt=("Accent", 0.15))
    return M


# ----------------------------------------------------------------------------------------------
# Registre
# ----------------------------------------------------------------------------------------------

REGISTRY = [
    ("volcan_cone_150", lambda: build_cone("volcan_cone_150", 150, 60, 28, 8, 3, 10, 0, 6, ["volcan_actif", "plaine_cendres"])),
    ("volcan_cone_400", lambda: build_cone("volcan_cone_400", 400, 84, 40, 10, 4, 18, 2, 8, ["volcan_actif", "plaine_cendres"])),
    ("volcan_cone_900", lambda: build_cone("volcan_cone_900", 900, 100, 48, 12, 5, 26, 4, 10, ["volcan_actif"])),
    ("lave_riviere_droite", lambda: build_river("lave_riviere_droite", 0)),
    ("lave_riviere_courbe", lambda: build_river("lave_riviere_courbe", 55)),
    ("lave_cascade_simple", lambda: build_cascade("lave_cascade_simple", [(0.0, 18.0)], 0.0)),
    ("lave_cascade_double", lambda: build_cascade("lave_cascade_double", [(-10.0, 9.0), (6.0, 9.0)], 3.5)),
    ("fumerolle_cheminee", lambda: build_fumerolle("fumerolle_cheminee", "cheminee")),
    ("fumerolle_double", lambda: build_fumerolle("fumerolle_double", "double")),
    ("fumerolle_fissure", lambda: build_fumerolle("fumerolle_fissure", "fissure")),
    ("geyser_eruption", lambda: build_geyser("geyser_eruption", "eruption")),
    ("geyser_cratere", lambda: build_geyser("geyser_cratere", "cratere")),
    ("bassin_terrasses", lambda: build_bassin("bassin_terrasses", "terrasses")),
    ("bassin_prismatique", lambda: build_bassin("bassin_prismatique", "prismatique")),
    ("bassin_chapelet", lambda: build_bassin("bassin_chapelet", "chapelet")),
    ("basalte_colonnes_a", lambda: build_basalte("basalte_colonnes_a", "a")),
    ("basalte_colonnes_b", lambda: build_basalte("basalte_colonnes_b", "b")),
    ("basalte_bloc", lambda: build_basalte("basalte_bloc", "bloc")),
    ("obsidienne_eclats", lambda: build_obsidienne("obsidienne_eclats", "eclats")),
    ("obsidienne_dalle", lambda: build_obsidienne("obsidienne_dalle", "dalle")),
    ("fulgurite_arbre", lambda: build_fulgurite("fulgurite_arbre", "arbre")),
    ("fulgurite_touffe", lambda: build_fulgurite("fulgurite_touffe", "touffe")),
    ("fulgurite_reseau", lambda: build_fulgurite("fulgurite_reseau", "reseau")),
    ("piton_foudroye_a", lambda: build_piton("piton_foudroye_a", "a")),
    ("piton_foudroye_b", lambda: build_piton("piton_foudroye_b", "b")),
    ("roche_aimantee_a", lambda: build_aimantee("roche_aimantee_a", "a")),
    ("roche_aimantee_b", lambda: build_aimantee("roche_aimantee_b", "b")),
    ("tronc_petrifie_a", lambda: build_petrifie("tronc_petrifie_a", "a")),
    ("tronc_petrifie_b", lambda: build_petrifie("tronc_petrifie_b", "b")),
    ("tronc_petrifie_c", lambda: build_petrifie("tronc_petrifie_c", "c")),
    ("tronc_petrifie_d", lambda: build_petrifie("tronc_petrifie_d", "d")),
    ("tronc_calcine_a", lambda: build_calcine("tronc_calcine_a", "a")),
    ("tronc_calcine_b", lambda: build_calcine("tronc_calcine_b", "b")),
    ("souche_fendue", build_souche),
    ("ossements_brules", build_ossements),
    ("forge_naturelle", build_forge),
]

# ----------------------------------------------------------------------------------------------
# Export, relecture, aperçu
# ----------------------------------------------------------------------------------------------


def clone_parts(parts, weld=True):
    out = {}
    for k, p in parts.items():
        if p.empty():
            continue
        q = Part(p.name, p.rgb, p.smooth)
        q.bm = p.bm.copy()
        if weld:
            bmesh.ops.remove_doubles(q.bm, verts=q.bm.verts[:], dist=0.03)
        out[k] = q
    return out


def decimate_scene(ratio):
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes:
        m = o.modifiers.new("dec", "DECIMATE")
        m.decimate_type = "COLLAPSE"
        m.ratio = ratio
        m.use_collapse_triangulate = True
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    for o in meshes:
        ev = o.evaluated_get(dg)
        new = bpy.data.meshes.new_from_object(ev)
        o.modifiers.clear()
        o.data = new


def read_glb(path):
    with open(path, "rb") as f:
        data = f.read()
    magic, _, length = struct.unpack_from("<4sII", data, 0)
    assert magic == b"glTF" and length == len(data), path
    clen, _ = struct.unpack_from("<II", data, 12)
    js = json.loads(data[20:20 + clen])
    tris = {}
    for node in js["nodes"]:
        if "mesh" in node:
            t = 0
            for prim in js["meshes"][node["mesh"]]["primitives"]:
                acc = js["accessors"][prim["indices"]] if "indices" in prim else js["accessors"][prim["attributes"]["POSITION"]]
                t += acc["count"] // 3
            tris[node["name"]] = tris.get(node["name"], 0) + t
    root = [js["nodes"][i]["name"] for i in js["scenes"][0]["nodes"]]
    return tris, root


def export_model(M, lod):
    parts = {k: p for k, p in M.parts.items() if not p.empty()}
    tri = {k: p.tris() for k, p in parts.items()}
    total = sum(tri.values())
    for k, v in tri.items():
        assert v <= PIECE_MAX, f"{M.name}/{k}: {v} triangles (> {PIECE_MAX})"
    assert len(parts) <= 6, f"{M.name}: {len(parts)} pièces"
    assert total <= MODEL_MAX, f"{M.name}: {total} triangles (> {MODEL_MAX})"
    size, mn, mx = extents(parts)
    colors = {k: list(p.rgb) for k, p in parts.items()}
    lod_clone = clone_parts(parts) if lod else None
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, M.name + ".glb")
    reset()
    instantiate(parts, M.name)
    export_glb(path)
    entry = {"nom": M.name, "fichier": M.name + ".glb", "lod_fichier": None, "triangles": {**tri, "total": total}, "taille": size,
             "couleurs_defaut": colors, "biomes": M.biomes, "notes": M.notes}
    if lod:
        lpath = os.path.join(OUT, M.name + "_LOD1.glb")
        reset()
        instantiate(lod_clone, M.name)
        decimate_scene(0.3)
        export_glb(lpath)
        entry["lod_fichier"] = M.name + "_LOD1.glb"
    return entry


def verify(entry):
    """Relit les GLB : noms de pièces, triangles, cohérence avec ce qui a été construit."""
    tris, root = read_glb(os.path.join(OUT, entry["fichier"]))
    assert root == [entry["nom"]], (entry["nom"], root)
    for k, v in entry["triangles"].items():
        if k != "total":
            assert tris.get(k) == v, (entry["nom"], k, tris.get(k), v)
    out = {"lod": None}
    if entry["lod_fichier"]:
        lt, lroot = read_glb(os.path.join(OUT, entry["lod_fichier"]))
        assert lroot == [entry["nom"]] and set(lt) == set(tris), (entry["nom"], lt)
        entry["triangles_lod1"] = {**lt, "total": sum(lt.values())}
    return out


def render_sheet(entries, path):
    reset()
    scene = bpy.context.scene
    cols = min(6, max(1, len(entries)))
    rows = math.ceil(len(entries) / cols)
    cell = 12.0
    gap = cell * 1.5
    for idx, e in enumerate(entries):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, e["fichier"]))
        new = [o for o in bpy.data.objects if o not in before]
        bpy.context.view_layer.update()
        mn = Vector((1e9, 1e9, 1e9))
        mx = Vector((-1e9, -1e9, -1e9))
        for o in new:
            if o.type == "MESH":
                for c in o.bound_box:
                    w = o.matrix_world @ Vector(c)
                    mn = Vector((min(mn.x, w.x), min(mn.y, w.y), min(mn.z, w.z)))
                    mx = Vector((max(mx.x, w.x), max(mx.y, w.y), max(mx.z, w.z)))
        s = min(cell * 0.86 / max(mx.x - mn.x, mx.y - mn.y, 0.01), gap * 0.5 / max(mx.z - mn.z, 0.01))
        r, c_ = divmod(idx, cols)
        gx, gy = (c_ - (cols - 1) / 2) * cell, (rows - 1 - r) * gap
        holder = bpy.data.objects.new("h", None)
        scene.collection.objects.link(holder)
        for o in new:
            if o.parent is None:
                o.parent = holder
        holder.scale = (s, s, s)
        holder.location = (gx - s * (mn.x + mx.x) / 2, gy - s * (mn.y + mx.y) / 2, -s * mn.z)
        for o in new:
            if o.type == "MESH":
                for slot in o.material_slots:
                    mat = slot.material
                    if mat and mat.use_nodes and (o.name.startswith("Glow") or mat.name.startswith("Glow")):
                        b = mat.node_tree.nodes.get("Principled BSDF")
                        if b:
                            b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value
                            b.inputs["Emission Strength"].default_value = 3.0
        try:
            txt = bpy.data.curves.new("t", "FONT")
            txt.body = e["nom"]
            txt.size = 0.62
            txt.align_x = "CENTER"
            to = bpy.data.objects.new("t", txt)
            to.location = (gx, gy - cell * 0.52, 0.05)
            scene.collection.objects.link(to)
            tm = bpy.data.materials.new("txt")
            tm.diffuse_color = (0.02, 0.02, 0.02, 1)
            txt.materials.append(tm)
        except Exception:  # noqa: BLE001
            pass
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 6 if FAST else 20
    scene.view_settings.view_transform = "Standard"
    res = (960, 540) if FAST else (1600, 900)
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.5, 0.62, 0.82, 1)
    bg.inputs["Strength"].default_value = 1.0
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.2
    sun.rotation_euler = (math.radians(48), 0, math.radians(30))
    scene.collection.objects.link(sun)
    ground = bpy.data.meshes.new("sol")
    g = 400
    ground.from_pydata([(-g, -g, -0.02), (g, -g, -0.02), (g, g, -0.02), (-g, g, -0.02)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("sol")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.36, 0.32, 0.28, 1)
    ground.materials.append(gm)
    scene.collection.objects.link(bpy.data.objects.new("sol", ground))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(cols, 3) * cell * 1.1
    cam.data.clip_end = 1000
    el = math.radians(40)
    target = Vector((0, (rows - 1) * gap / 2 - 1.0, 4.0))
    cam.location = target + Vector((0, -math.cos(el), math.sin(el))) * 200
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    import time
    t0 = time.time()
    entries = []
    for name, fn in REGISTRY:
        if ONLY and not any(name == o or name.startswith(o) for o in ONLY):
            continue
        t1 = time.time()
        M = fn()
        e = export_model(M, lod=not FAST)
        verify(e)
        entries.append(e)
        lod = e.get("triangles_lod1", {}).get("total", "-")
        print(f"{name:24s} {e['triangles']['total']:6d} tris  LOD1 {lod!s:>6}  taille {e['taille']}  ({time.time() - t1:.1f}s)  {list(e['triangles'])[:-1]}")
    if not NO_MANIFEST:
        mpath = os.path.join(OUT, "manifeste.json")
        data = {}
        if os.path.exists(mpath):
            with open(mpath, encoding="utf-8") as f:
                data = json.load(f)
        old = {m["nom"]: m for m in data.get("modeles", [])}
        for e in entries:
            if FAST and e["nom"] in old and old[e["nom"]].get("lod_fichier"):
                e["lod_fichier"] = old[e["nom"]]["lod_fichier"]
                e["triangles_lod1"] = old[e["nom"]].get("triangles_lod1")
            old[e["nom"]] = e
        order = [n for n, _ in REGISTRY]
        data = {"domaine": "volcan", "unite": "1 unité = 1 stud, origine au centre de la base (z = 0), Z haut dans Blender (GLB : Y haut)",
                "pieces": {"Rock": "roche sombre", "RockB": "roche, variation de ton", "Glow": "lave, braises (Neon en jeu)", "Accent": "soufre, dépôts minéraux, cristaux",
                           "Ash": "cendre, suie", "Sand": "travertin, sable brûlé", "Glass": "verre de foudre, eau", "Snow": "vapeur"},
                "modeles": [old[n] for n in order if n in old]}
        with open(mpath, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=1, ensure_ascii=False)
    tot = [e["triangles"]["total"] for e in entries]
    print(f"== {len(entries)} modèles, triangles max {max(tot) if tot else 0}, {time.time() - t0:.0f}s")
    if not NO_RENDER and entries:
        render_sheet(entries[:18], PREVIEW)
        if len(entries) > 18:
            render_sheet(entries[18:], PREVIEW.replace(".png", "_2.png"))
        print("aperçu", PREVIEW, f"{time.time() - t0:.0f}s")


if __name__ == "__main__":
    main()
