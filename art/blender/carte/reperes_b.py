"""Repères géants d'Orrevane, série B : 5 modèles procéduraux (Blender 5.3, bpy).

Usage (toujours via le limiteur) :
    bash tools/blender_run.sh art/blender/carte/reperes_b.py -- --fast
    bash tools/blender_run.sh art/blender/carte/reperes_b.py -- --only souche_noyee,mont_ardent --no-render

Options : --only a,b (noms exacts) · --no-render · --fast (pas de LOD, aperçu réduit)
          --view nom[:azimut:élévation] (rendu de contrôle d'un modèle, dans le dossier --viewdir)
Sorties : art/export/carte/reperes_b/<nom>.glb, <nom>_LOD1.glb, manifeste.json ; art/preview/carte/reperes_b.png.

Convention : 1 unité = 1 stud, Z haut, origine au centre de la base (base à z = 0).
Pièces (une pièce = un matériau uniforme ; 6 au plus par modèle) :
    Rock, RockB  roches (deux tons)         Snow    neige, glace, cendre figée
    Stone        maçonnerie taillée          Wood    charpente, planches
    Trunk        écorce, racines, lianes     Foliage_A / Foliage_B  mousse et feuillage (sombre / clair)
    Trim         métal, ornements, cordages  Glow    lumière, runes, lave (Neon en jeu)
    Accent       champignons, glace, or, eau sacrée selon le modèle (voir manifeste)
Chaque modèle existe en version détaillée (jusqu'à 6 x 10 000 triangles) et en LOD1 (~2 000 triangles) lisible de loin.
"""
import json
import math
import os
import random
import struct
import sys
import time
import zlib

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from common import reset  # noqa: E402
from trees import Part, export_glb, instantiate  # noqa: E402

ART = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ART, "export", "carte", "reperes_b")
PREVIEW = os.path.join(ART, "preview", "carte", "reperes_b.png")
TAU = math.tau
PIECE_MAX, MODEL_MAX, LOD_TARGET = 10000, 60000, 2000

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
FAST = "--fast" in ARGS
NO_RENDER = "--no-render" in ARGS
ONLY = set(ARGS[ARGS.index("--only") + 1].split(",")) if "--only" in ARGS else None
VIEW = ARGS[ARGS.index("--view") + 1] if "--view" in ARGS else None
VIEWDIR = ARGS[ARGS.index("--viewdir") + 1] if "--viewdir" in ARGS else os.path.join(ART, "preview", "carte")
V = Vector


# ----------------------------------------------------------------------------------------------
# Modèle, maths, primitives (toutes orientées normale vers l'extérieur)
# ----------------------------------------------------------------------------------------------


class Model:
    def __init__(self, name, pal, lod=False):
        self.name, self.lod = name, lod
        self.rng = random.Random(f"{name}-1")
        self.seed = (zlib.crc32(name.encode()) % 997) / 7.0
        self.pal = pal
        self.parts = {}

    def P(self, k):
        if isinstance(k, Part):
            return k
        if k not in self.parts:
            self.parts[k] = Part(k, self.pal[k])
        return self.parts[k]

    def L(self, full, low):
        return low if self.lod else full


def ss(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def fbm(x, y=0.0, z=0.0, sd=0.0, octv=3, gain=0.5):
    off = V((sd * 1.31, sd * 2.17, sd * 0.73))
    a, f, tot, norm = 1.0, 1.0, 0.0, 0.0
    for _ in range(octv):
        tot += a * noise.noise(V((x * f, y * f, z * f)) + off)
        norm += a
        a *= gain
        f *= 2.07
    return tot / norm


def angdiff(a, b):
    return (a - b + math.pi) % TAU - math.pi


def newell(pts):
    n = V()
    for i in range(len(pts)):
        a, b = pts[i], pts[(i + 1) % len(pts)]
        n.x += (a.y - b.y) * (a.z + b.z)
        n.y += (a.z - b.z) * (a.x + b.x)
        n.z += (a.x - b.x) * (a.y + b.y)
    return n


def face(part, pts, ref=None, up=False, down=False, two=False):
    """Polygone orienté : up/down = normale vers le haut/bas ; ref = normale à l'opposé du point ref."""
    pts = [V(p) for p in pts]
    n = newell(pts)
    if n.length < 1e-7:
        return
    if up and n.z < 0 or down and n.z > 0:
        pts.reverse()
    elif ref is not None and not (up or down):
        c = sum(pts, V()) / len(pts)
        if n.dot(c - V(ref)) < 0:
            pts.reverse()
    part.poly(pts)
    if two:
        part.poly(list(reversed(pts)))


def rot_mat(yaw=0.0, pitch=0.0, roll=0.0):
    return Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(pitch, 3, "X") @ Matrix.Rotation(roll, 3, "Y")


def box(M, part, c, size, yaw=0.0, pitch=0.0, roll=0.0, taper=(1.0, 1.0), shift=(0.0, 0.0), rot=None):
    """Pavé (ou tronc de pyramide : taper = échelle du dessus, shift = décalage du dessus)."""
    P = M.P(part)
    R = rot if rot is not None else rot_mat(yaw, pitch, roll)
    sx, sy, sz = size[0] / 2, size[1] / 2, size[2] / 2
    c = V(c)
    pts = []
    for z, (tx, ty), (ox, oy) in ((-1, (1, 1), (0, 0)), (1, taper, shift)):
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            pts.append(c + R @ V((x * sx * tx + ox, y * sy * ty + oy, z * sz)))
    quads = ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))
    for q in quads:
        face(P, [pts[i] for i in q], ref=c)


def wedge_ring(M, part, c, r0, r1, a0, a1, z0, z1):
    """Secteur annulaire plein (marche d'escalier en colimaçon, dalle courbe)."""
    P = M.P(part)
    c = V(c)

    def pt(r, a, z):
        return c + V((math.cos(a) * r, math.sin(a) * r, z))
    p = [pt(r0, a0, z0), pt(r1, a0, z0), pt(r1, a1, z0), pt(r0, a1, z0),
         pt(r0, a0, z1), pt(r1, a0, z1), pt(r1, a1, z1), pt(r0, a1, z1)]
    ctr = sum(p, V()) / 8
    for q in ((0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        face(P, [p[i] for i in q], ref=ctr)


def rock(M, part, c, r, squash=0.75, rough=0.3, sub=1, stretch=(1.0, 1.0), yaw=0.0, sink=0.3,
         top=None, thr=0.6, alt=None, rng=None):
    """Rocher à facettes (icosphère bruitée, fond plat). top : pièce des faces tournées vers le haut ; alt : (pièce, proba)."""
    rng = rng or M.rng
    P = M.P(part)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub + 1, radius=1.0)
    sd = rng.uniform(0, 50)
    cs, sn = math.cos(yaw), math.sin(yaw)
    cc = V(c)
    pos = {}
    for v in bm.verts:
        d = v.co.normalized()
        k = 1 + rng.uniform(-rough, rough) * 0.55 + noise.noise(d * 1.8 + V((sd, sd, sd))) * rough
        p = V((d.x * k * stretch[0], d.y * k * stretch[1], max(d.z * k * squash, -sink * squash)))
        p = V((p.x * cs - p.y * sn, p.x * sn + p.y * cs, p.z))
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


def skin(P, rings, flip=False, closed=True):
    """Relie des anneaux successifs (du bas vers le haut, sens trigonométrique vu du dessus) : normale vers l'extérieur."""
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        n = len(a)
        last = n if closed else n - 1
        for k in range(last):
            j = (k + 1) % n
            q = [a[k], a[j], b[j], b[k]]
            P.poly(list(reversed(q)) if flip else q)


def cap(P, ring, up=True):
    face(P, ring, up=up, down=not up)


def ring_at(c, a, b, z, n, rx, ry=None, fn=None, th0=0.0):
    ry = rx if ry is None else ry
    out = []
    for k in range(n):
        t = th0 + TAU * k / n
        m = fn(t) if fn else 1.0
        out.append(V((c[0] + math.cos(t) * rx * m, c[1] + math.sin(t) * ry * m, z)))
    return out


def tube2(M, part, pts, radii, sides=6, rough=0.0, lobes=0, cap0=False, cap1=True, tip=0.0, rng=None, twist=0.0):
    """Tube à rayon variable ; rough = bruit radial ; lobes = nervures d'écorce ; tip = pointe émoussée au bout."""
    rng = rng or M.rng
    P = M.P(part)
    pts = [V(p) for p in pts]
    n = len(pts)
    tans = []
    for i in range(n):
        a, b = pts[max(i - 1, 0)], pts[min(i + 1, n - 1)]
        d = b - a
        tans.append(d.normalized() if d.length > 1e-9 else V((0, 0, 1)))
    side = tans[0].orthogonal().normalized()
    rings = []
    for i in range(n):
        t = tans[i]
        side = (side - t * side.dot(t))
        side = side.normalized() if side.length > 1e-9 else t.orthogonal().normalized()
        other = t.cross(side)
        ring = []
        for k in range(sides):
            ang = TAU * k / sides + twist * i
            m = 1.0
            if lobes:
                m += rough * math.cos(ang * lobes + i * 0.9)
            m += rng.uniform(-rough, rough) * 0.5
            ring.append(pts[i] + (side * math.cos(ang) + other * math.sin(ang)) * max(radii[i], 0.02) * m)
        rings.append(ring)
    skin(P, rings)
    if cap1:
        if tip > 0:
            top = pts[-1] + tans[-1] * max(radii[-1], 0.05) * tip
            for k in range(sides):
                P.poly([rings[-1][k], rings[-1][(k + 1) % sides], top])
        else:
            P.poly(rings[-1])
    if cap0:
        P.poly(list(reversed(rings[0])))
    return rings


def curve_pts(rng, start, d, length, nseg, tropism=0.0, wiggle=0.1):
    pts, d = [V(start)], V(d).normalized()
    step = length / nseg
    for _ in range(nseg):
        d = (d + V((rng.gauss(0, wiggle), rng.gauss(0, wiggle), rng.gauss(0, wiggle) + tropism))).normalized()
        pts.append(pts[-1] + d * step)
    return pts


def taper(r0, r1, n, pw=1.0):
    return [r0 + (r1 - r0) * (i / n) ** pw for i in range(n + 1)]


def card(M, part, c, u, v, two=True):
    """Losange de feuille centré en c : demi-axes u (long) et v (large)."""
    c, u, v = V(c), V(u), V(v)
    P = M.P(part)
    pts = [c + u, c + v, c - u, c - v]
    P.poly(pts)
    if two:
        P.poly(list(reversed(pts)))


def blade_card(M, part, base, d, length, width, bend=0.0, segs=2, two=True, side=None):
    """Brin / feuille longue : bande qui s'amincit en pointe, courbée vers le bas (bend)."""
    P = M.P(part)
    d = V(d).normalized()
    s = V(side) if side is not None else d.orthogonal().normalized()
    s = (s - d * s.dot(d)).normalized()
    pts_c, p = [], V(base)
    dd = d.copy()
    for i in range(segs + 1):
        pts_c.append(p.copy())
        p = p + dd * (length / segs)
        dd = (dd + V((0, 0, -bend / segs))).normalized()
    left, right = [], []
    for i, q in enumerate(pts_c):
        w = width * (1 - i / (segs + 1)) * (0.5 if i else 0.4)
        left.append(q + s * w)
        right.append(q - s * w)
    for i in range(segs):
        quad = [right[i], left[i], left[i + 1], right[i + 1]]
        if i == segs - 1:
            quad = [right[i], left[i], pts_c[-1] + dd * length * 0.12]
        P.poly(quad)
        if two:
            P.poly(list(reversed(quad)))


def clump(M, part, c, r, squash=0.8, rough=0.38, sub=1, cards=0, card_part=None, card_size=1.0, rng=None):
    """Masse de feuillage : rocher bruité + cartes déchiquetées en périphérie."""
    rng = rng or M.rng
    rock(M, part, c, r, squash=squash, rough=rough, sub=sub, sink=0.6, rng=rng)
    cp = card_part or part
    cc = V(c)
    for _ in range(cards):
        d = V((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1) * squash)).normalized()
        p = cc + V((d.x, d.y, d.z * squash)) * r * rng.uniform(0.85, 1.12)
        u = d.orthogonal().normalized()
        w = d.cross(u)
        s = r * 0.42 * card_size * rng.uniform(0.7, 1.25)
        card(M, cp, p, u * s, w * s * 0.5)


def extents(parts):
    pts = [v.co for p in parts.values() if not p.empty() for v in p.bm.verts]
    mn = V((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    mx = V((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return [round(mx.x - mn.x, 1), round(mx.y - mn.y, 1), round(mx.z - mn.z, 1)], mn, mx


def surface_grid(P_of, rings, closed=True, flip=False):
    """Maillage polaire à pièces variables : rings[i][k] sommets ; P_of(quad_pts) -> pièce."""
    for i in range(len(rings) - 1):
        a, b = rings[i], rings[i + 1]
        n = len(a)
        for k in range(n if closed else n - 1):
            j = (k + 1) % n
            q = [a[k], a[j], b[j], b[k]]
            part = P_of(q)
            if part is not None:
                part.poly(list(reversed(q)) if flip else q)


def ribbon(M, part, path, widths, up=V((0, 0, 1)), lift=0.0, two=False):
    """Ruban posé le long d'une polyligne (normale vers le haut)."""
    P = M.P(part)
    n = len(path)
    L, R = [], []
    for i in range(n):
        a, b = path[max(i - 1, 0)], path[min(i + 1, n - 1)]
        t = (b - a).normalized()
        s = t.cross(up).normalized() if t.cross(up).length > 1e-6 else V((1, 0, 0))
        L.append(path[i] + s * widths[i] / 2 + up * lift)
        R.append(path[i] - s * widths[i] / 2 + up * lift)
    for i in range(n - 1):
        q = [R[i], L[i], L[i + 1], R[i + 1]]
        face(P, q, up=True) if not two else (P.poly(q), P.poly(list(reversed(q))))


def lantern(M, c, s=1.0, hang=0.0, wood="Wood"):
    """Lanterne : cadre de bois + noyau Glow, suspendue (corde de longueur hang)."""
    c = V(c)
    if hang:
        box(M, wood, c + V((0, 0, hang / 2 + 1.7 * s)), (0.22 * s, 0.22 * s, hang))
    box(M, wood, c + V((0, 0, 1.55 * s)), (2.0 * s, 2.0 * s, 0.35 * s), taper=(0.6, 0.6))
    box(M, wood, c + V((0, 0, -1.5 * s)), (2.0 * s, 2.0 * s, 0.35 * s))
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        box(M, wood, c + V((sx * 0.85 * s, sy * 0.85 * s, 0)), (0.3 * s, 0.3 * s, 3.0 * s))
    box(M, "Glow", c, (1.4 * s, 1.4 * s, 2.5 * s))


def shelf_fungus(M, base, out, size, top_part="Accent", under_part="Glow", n=9, rng=None):
    """Champignon en console collé à une paroi : base = point sur la paroi, out = direction horizontale vers l'extérieur."""
    rng = rng or M.rng
    base, out = V(base), V((out[0], out[1], 0)).normalized()
    tan = out.cross(V((0, 0, 1)))
    up = V((0, 0, 1))
    rim_t, rim_b = [], []
    for k in range(n):
        a = -math.pi / 2 + math.pi * k / (n - 1)
        rr = size * (0.85 + 0.15 * rng.random()) * (0.55 + 0.45 * math.cos(a))
        p = base + out * rr * 1.0 + tan * size * 1.2 * math.sin(a)
        rim_t.append(p - up * size * 0.05)
        rim_b.append(p - up * size * 0.2)
    apex = base + up * size * 0.25
    under = base - up * size * 0.18
    Pt, Pu = M.P(top_part), M.P(under_part)
    for k in range(n - 1):
        face(Pt, [apex, rim_t[k], rim_t[k + 1]], ref=base - up * size)
        face(Pt, [rim_t[k], rim_b[k], rim_b[k + 1], rim_t[k + 1]], ref=base)
        face(Pu, [under, rim_b[k], rim_b[k + 1]], down=True)


def mushroom(M, c, r, h, cap="Accent", stem="Wood", glow_under=False, tilt=0.0, rng=None):
    rng = rng or M.rng
    c = V(c)
    Ps = M.P(stem)
    ring0 = [c + V((math.cos(TAU * k / 5) * r * 0.22, math.sin(TAU * k / 5) * r * 0.22, 0)) for k in range(5)]
    ring1 = [c + V((math.cos(TAU * k / 5) * r * 0.17 + tilt * h * 0.3, math.sin(TAU * k / 5) * r * 0.17, h * 0.85)) for k in range(5)]
    skin(Ps, [ring0, ring1])
    cc = c + V((tilt * h * 0.3, 0, h * 0.85))
    rim = [cc + V((math.cos(TAU * k / 8) * r, math.sin(TAU * k / 8) * r, -r * 0.08 * rng.random())) for k in range(8)]
    apex = cc + V((0, 0, r * 0.55))
    Pc = M.P(cap)
    for k in range(8):
        face(Pc, [apex, rim[k], rim[(k + 1) % 8]], ref=cc - V((0, 0, r)))
        if glow_under:
            face(M.P("Glow"), [cc, rim[k], rim[(k + 1) % 8]], down=True)


# ----------------------------------------------------------------------------------------------
# 1. Souche Noyée (Basses-Fanges)
# ----------------------------------------------------------------------------------------------

PAL_SOUCHE = {"Trunk": (84, 66, 52), "Wood": (150, 112, 70), "Foliage_A": (50, 88, 56), "Foliage_B": (112, 156, 70),
              "Accent": (206, 84, 62), "Glow": (196, 255, 150)}


def build_souche(lod=False):
    M = Model("souche_noyee", PAL_SOUCHE, lod)
    rng = M.rng
    sd = M.seed
    NT, NZ = M.L(64, 24), M.L(18, 7)
    ROOTN = 8
    lob_th = [TAU * i / ROOTN + rng.uniform(-0.1, 0.1) for i in range(ROOTN)]
    DOOR_TH = -math.pi / 2

    def lobe(th):
        s = 0.0
        for t0 in lob_th:
            d = abs(angdiff(th, t0))
            s = max(s, max(0.0, 1 - d / 0.44) ** 1.5)
        return s

    def Rout(z, th):
        base = 62 + 3 * math.sin(z / 38 + sd) + 25 * math.exp(-z / 25)
        fl = 1 + 0.4 * lobe(th) * math.exp(-z / 48)
        ridge = 0.035 * math.sin(th * 20 + 2.4 * fbm(th * 2, z / 50, 0, sd) + z * 0.012) + 0.03 * fbm(th * 5, z / 18, 1.0, sd)
        return base * fl * (1 + ridge)

    def Rin(z, th):
        return 44 + 8 * math.sin(math.pi * min(max(z, 0), 200) / 200) + 2.0 * fbm(th * 3, z / 25, 2.0, sd) - 3 * math.exp(-z / 15)

    spikes = [(math.radians(200), 40, 0.2), (math.radians(168), 24, 0.13), (math.radians(236), 20, 0.12), (math.radians(20), 12, 0.2),
              (math.radians(100), 16, 0.1)]

    def Htop(th):
        h = 150 + 12 * math.cos(th - 3.6) + 6 * fbm(th * 5, 0, 0, sd + 3)
        for t0, a, w in spikes:
            h += a * max(0.0, 1 - abs(angdiff(th, t0)) / w) ** 1.3
        h -= 40 * max(0.0, 1 - abs(angdiff(th, math.radians(300))) / 0.17) ** 1.2
        return h + 5 * math.sin(th * 41 + sd)

    # --- stair parameters (needed for the windows)
    RISE = 1.5
    Z0 = 5.0
    STEPS = 108
    DTH = TAU * 1.25 / STEPS
    TH0 = DOOR_TH + 0.62

    def stair_theta(z):
        return TH0 + (z - Z0) / RISE * DTH

    windows = [(stair_theta(zs), zs + 15, 12.0, 20.0) for zs in (34, 66, 98, 130, 160) if Htop(stair_theta(zs)) > zs + 15 + 18]
    door = (DOOR_TH, 0.0, 26.0, 43.0)

    def hole(zc, thc, Rc):
        for th, z, w, h in [door] + windows:
            if abs(angdiff(thc, th)) * Rc < w / 2 and abs(zc - z) < h / 2 + (0.0 if z > 1 else h / 2):
                return True
        return False

    zr = [(i / NZ) ** 1.3 for i in range(NZ + 1)]
    outer, inner = [], []
    for i in range(NZ + 1):
        ro, ri = [], []
        for k in range(NT):
            th = TAU * k / NT
            z = zr[i] * Htop(th)
            R1, R2 = Rout(z, th), Rin(z, th)
            ro.append(V((math.cos(th) * R1, math.sin(th) * R1, z)))
            ri.append(V((math.cos(th) * R2, math.sin(th) * R2, z)))
        outer.append(ro)
        inner.append(ri)
    Tr = M.P("Trunk")
    masked = set()
    for i in range(NZ):
        for k in range(NT):
            j = (k + 1) % NT
            zc = (outer[i][k].z + outer[i + 1][j].z) / 2
            thc = TAU * (k + 0.5) / NT
            Rc = (outer[i][k].xy.length + 5)
            if hole(zc, thc, Rc):
                masked.add((i, k))
    for i in range(NZ):
        for k in range(NT):
            if (i, k) in masked:
                continue
            j = (k + 1) % NT
            Tr.poly([outer[i][k], outer[i][j], outer[i + 1][j], outer[i + 1][k]])
            Tr.poly([inner[i][k], inner[i + 1][k], inner[i + 1][j], inner[i][j]])
    # reveals around openings
    for (i, k) in masked:
        j = (k + 1) % NT
        for (di, dk, e) in ((0, -1, "l"), (0, 1, "r"), (-1, 0, "b"), (1, 0, "t")):
            ni, nk = i + di, (k + dk) % NT
            if ni < 0 or ni >= NZ or (ni, nk) in masked:
                continue
            if e == "l":
                a, b = k, k
                q = [outer[i][a], outer[i + 1][a], inner[i + 1][a], inner[i][a]]
            elif e == "r":
                a = j
                q = [outer[i][a], outer[i + 1][a], inner[i + 1][a], inner[i][a]]
            elif e == "b":
                q = [outer[i][k], outer[i][j], inner[i][j], inner[i][k]]
            else:
                q = [outer[i + 1][k], outer[i + 1][j], inner[i + 1][j], inner[i + 1][k]]
            ref = (outer[ni][nk] + inner[ni + 1][(nk + 1) % NT]) / 2
            face(Tr, q, ref=ref)
    # broken rim (2 rows)
    mid = []
    for k in range(NT):
        o, n_ = outer[NZ][k], inner[NZ][k]
        m = (o + n_) / 2 + V((0, 0, 1.2 + 2.4 * abs(fbm(k * 0.4, 0, 0, sd))))
        mid.append(m)
    for k in range(NT):
        j = (k + 1) % NT
        face(Tr, [outer[NZ][k], outer[NZ][j], mid[j], mid[k]], up=True)
        face(Tr, [mid[k], mid[j], inner[NZ][j], inner[NZ][k]], up=True)

    # --- roots
    def lobe_root(th, big=True):
        z0 = M.L(56, 56)
        r0 = Rout(z0, th) * 0.92
        rend = rng.uniform(120, 170) if big else rng.uniform(95, 135)
        n = M.L(14, 6)
        pts = []
        wob = rng.uniform(-0.18, 0.18)
        for s in range(n + 1):
            u = s / n
            r = r0 + (rend - r0) * u ** 0.75
            z = z0 * (1 - u) ** 1.7 - 6 * u
            a = th + wob * math.sin(u * 3.1)
            pts.append(V((math.cos(a) * r, math.sin(a) * r, z)))
        return pts

    for th in lob_th:
        pts = lobe_root(th)
        n = len(pts) - 1
        tube2(M, "Trunk", pts, taper(15, 2.2, n, 0.8), sides=M.L(6, 4), rough=0.18, lobes=3, cap1=True, tip=0.6)
        if not lod:
            for _ in range(3):
                u = rng.uniform(0.35, 0.8)
                p = pts[int(u * n)]
                a = math.atan2(p.y, p.x) + rng.choice((-1, 1)) * rng.uniform(0.25, 0.6)
                d = V((math.cos(a), math.sin(a), -0.15))
                bp = curve_pts(rng, p, d, rng.uniform(26, 48), 7, tropism=-0.03, wiggle=0.16)
                for q in bp:
                    q.z = max(q.z, -3.0 + (q - p).length * 0.0)
                tube2(M, "Trunk", bp, taper(max(1.6, 5.2 * (1 - u)), 0.5, 7), sides=4, rough=0.15, tip=0.5)
    for i in range(M.L(8, 0)):
        th = lob_th[i % ROOTN] + TAU / (2 * ROOTN) + rng.uniform(-0.05, 0.05)
        z0 = rng.uniform(78, 112)
        r0 = Rout(z0, th) * 0.96
        rend = rng.uniform(108, 150)
        ctrl = V((math.cos(th) * (r0 + (rend - r0) * 0.55), math.sin(th) * (r0 + (rend - r0) * 0.55), z0 + 20))
        p0 = V((math.cos(th) * r0, math.sin(th) * r0, z0))
        p2 = V((math.cos(th + rng.uniform(-0.2, 0.2)) * rend, math.sin(th + rng.uniform(-0.2, 0.2)) * rend, -5))
        pts = []
        for s in range(11):
            u = s / 10
            pts.append(p0 * (1 - u) ** 2 + ctrl * 2 * u * (1 - u) + p2 * u * u)
        tube2(M, "Trunk", pts, taper(6.5, 2.4, 10), sides=5, rough=0.16, lobes=2, tip=0.5)

    # --- interior : floor, stairs, landings, beams, bridge
    Pw = M.P("Wood")
    if not lod:
        x = -40.0
        while x < 40:
            half = math.sqrt(max(1.0, 42.0 ** 2 - x * x)) * 0.97
            box(M, "Wood", (x + 1.9, 0, 3.4), (3.7, half * 2, 1.2))
            x += 4.0
        for s in range(STEPS):
            th = TH0 + s * DTH
            z = Z0 + s * RISE
            ro = Rin(z, th) + 2.0
            ri = ro - 11.5
            landing = any(abs(s * RISE + Z0 - (zw - 15)) < 5.2 for _, zw, _, _ in windows)
            if landing:
                ri = ro - 20
            wedge_ring(M, "Wood", (0, 0, 0), ri, ro, th, th + DTH * 1.12, z - 4.5, z)
            if s % 4 == 0:
                box(M, "Wood", (math.cos(th) * (ri + 0.5), math.sin(th) * (ri + 0.5), z + 2.4), (0.8, 0.8, 4.8), yaw=th)
                if s % 12 == 0:
                    lantern(M, (math.cos(th) * (ri + 0.5), math.sin(th) * (ri + 0.5), z + 7.6), 0.8)
        rail = []
        for s in range(0, STEPS, 2):
            th = TH0 + s * DTH
            z = Z0 + s * RISE
            ri = Rin(z, th) + 2.0 - 11.5
            rail.append(V((math.cos(th) * (ri + 0.5), math.sin(th) * (ri + 0.5), z + 4.8)))
        tube2(M, "Wood", rail, [0.45] * len(rail), sides=4, cap1=True)
        # beams across, rope-bridge walkway at mid-height
        for zb, phi in ((70, 0.5), (120, 2.2), (166, 1.0)):
            ra, rb = Rin(zb, phi) + 3, Rin(zb, phi + math.pi) + 3
            a = V((math.cos(phi) * ra, math.sin(phi) * ra, zb))
            b = V((math.cos(phi + math.pi) * rb, math.sin(phi + math.pi) * rb, zb))
            mid = (a + b) / 2
            yaw = math.atan2((b - a).y, (b - a).x) - math.pi / 2
            box(M, "Wood", mid, (5.5, (b - a).length, 5.0), yaw=yaw)
            box(M, "Wood", mid + V((0, 0, -4.8)), (2.6, (b - a).length * 0.5, 2.6), yaw=yaw, taper=(0.4, 1.0))
            for t in (0.3, 0.5, 0.7):
                lantern(M, a + (b - a) * t - V((0, 0, 11.5)), 1.0, hang=8.0)
        zb, phi = 120, 2.2
        a = V((math.cos(phi) * (Rin(zb, phi) + 2), math.sin(phi) * (Rin(zb, phi) + 2), zb + 3.2))
        b = V((math.cos(phi + math.pi) * (Rin(zb, phi + math.pi) + 2), math.sin(phi + math.pi) * (Rin(zb, phi + math.pi) + 2), zb + 3.2))
        L = (b - a).length
        yaw = math.atan2((b - a).y, (b - a).x) - math.pi / 2
        t = 0.0
        while t < L:
            p = a + (b - a) * (t / L)
            box(M, "Wood", p, (9.5, 1.9, 0.5), yaw=yaw + rng.uniform(-0.02, 0.02))
            t += 2.1
        for sgn in (-1, 1):
            off = V((math.cos(yaw), math.sin(yaw), 0)) * 4.8 * sgn
            for t in (0.0, 0.25, 0.5, 0.75, 1.0):
                p = a + (b - a) * t + off
                box(M, "Wood", p + V((0, 0, 2.2)), (0.6, 0.6, 4.4))
            box(M, "Wood", (a + b) / 2 + off + V((0, 0, 4.2)), (0.5, L, 0.5), yaw=yaw)

    # --- openings frames, balconies
    for th, z, w, h in windows + [door]:
        isd = z < 1
        Rw = Rout(z + h / 2, th) + 1.0
        ux, uy = math.cos(th), math.sin(th)
        tx, ty = -uy, ux
        zc = z + (h / 2 if isd else 0)
        for sgn in (-1, 1):
            box(M, "Wood", (ux * Rw + tx * sgn * (w / 2 + 0.9), uy * Rw + ty * sgn * (w / 2 + 0.9), zc), (1.8, 2.6, h + 3), yaw=th - math.pi / 2)
        box(M, "Wood", (ux * Rw, uy * Rw, zc + h / 2 + 1.2), (w + 5.5, 2.8, 2.6), yaw=th - math.pi / 2)
        if isd:
            box(M, "Wood", (ux * (Rw + 1), uy * (Rw + 1), zc + h / 2 + 3.5), (w + 8, 3.2, 1.6), yaw=th - math.pi / 2, taper=(0.82, 1.0))
        else:
            box(M, "Wood", (ux * Rw, uy * Rw, zc - h / 2 - 0.6), (w + 4, 3.2, 1.5), yaw=th - math.pi / 2)
            if not lod:
                bx, by = ux * (Rw + 4.2), uy * (Rw + 4.2)
                box(M, "Wood", (bx, by, zc - h / 2 - 1.9), (w + 6, 8.0, 0.9), yaw=th - math.pi / 2)
                for sgn in (-1, 1):
                    box(M, "Wood", (ux * (Rw + 7.6) + tx * sgn * (w / 2 + 2.6), uy * (Rw + 7.6) + ty * sgn * (w / 2 + 2.6), zc - h / 2 + 0.7), (0.6, 0.6, 3.2))
                    lantern(M, (ux * (Rw + 7.6) + tx * sgn * (w / 2 + 2.6), uy * (Rw + 7.6) + ty * sgn * (w / 2 + 2.6), zc - h / 2 + 4.0), 0.75)
                box(M, "Wood", (ux * (Rw + 7.6), uy * (Rw + 7.6), zc - h / 2 + 2.0), (w + 5.6, 0.5, 0.5), yaw=th - math.pi / 2)

    # --- dock
    if not lod:
        for s in range(22):
            y = -(Rout(0, DOOR_TH) - 2 + s * 3.0)
            x = 3.0 * math.sin(s * 0.28)
            box(M, "Wood", (x, y, 0.7), (14.5, 2.6, 0.55), yaw=0.04 * math.sin(s))
            if s % 3 == 0:
                for sgn in (-1, 1):
                    box(M, "Wood", (x + sgn * 7.2, y, -1.2), (0.9, 0.9, 5.2))
        box(M, "Wood", (0, -(Rout(0, DOOR_TH) + 30), 0.2), (0.7, 70, 0.8))
        for s, sgn in ((6, -1), (6, 1), (14, -1), (14, 1), (21, -1), (21, 1)):
            y = -(Rout(0, DOOR_TH) - 2 + s * 3.0)
            x = 3.0 * math.sin(s * 0.28) + sgn * 7.4
            box(M, "Wood", (x, y, 3.0), (1.1, 1.1, 6.0))
            lantern(M, (x, y, 7.4), 0.9)
    else:
        box(M, "Wood", (0, -(Rout(0, DOOR_TH) + 32), 0.7), (14, 66, 1.0))

    # --- fungi (shelf brackets on trunk & stair wall), mushrooms at the base
    for _ in range(M.L(46, 12)):
        th = rng.uniform(0, TAU)
        z = rng.uniform(8, 150) if rng.random() < 0.8 else rng.uniform(150, 195)
        z = min(z, Htop(th) - 6)
        if any(abs(angdiff(th, w[0])) * 70 < 12 and abs(z - w[1]) < 14 for w in windows + [door]):
            continue
        R = Rout(z, th) - 0.3
        shelf_fungus(M, (math.cos(th) * R, math.sin(th) * R, z), (math.cos(th), math.sin(th)), rng.uniform(4.0, 10.5), rng=rng)
    if not lod:
        for _ in range(26):
            th = rng.uniform(0, TAU)
            z = rng.uniform(10, 150)
            R = Rin(z, th) - 0.3
            shelf_fungus(M, (math.cos(th) * R, math.sin(th) * R, z), (-math.cos(th), -math.sin(th)), rng.uniform(3.5, 8), rng=rng)
        for _ in range(34):
            a = rng.uniform(0, TAU)
            r = rng.uniform(78, 150)
            c0 = V((math.cos(a) * r, math.sin(a) * r, 0))
            for _ in range(rng.randint(2, 4)):
                mushroom(M, c0 + V((rng.uniform(-3, 3), rng.uniform(-3, 3), 0)), rng.uniform(1.4, 4.0), rng.uniform(2.5, 6.5),
                         cap="Glow" if rng.random() < 0.22 else "Accent", glow_under=False, tilt=rng.uniform(-0.3, 0.3))
    else:
        for a in (0.5, 2.0, 3.6, 5.0):
            mushroom(M, (math.cos(a) * 100, math.sin(a) * 100, 0), 7, 12)

    # --- moss, vines, ferns, reeds, sapling
    for k in range(0, NT, M.L(2, 3)):
        th = TAU * k / NT
        top = V((math.cos(th) * (Rout(Htop(th), th) * 0.55 + Rin(Htop(th), th) * 0.45), math.sin(th) * (Rout(Htop(th), th) * 0.55 + Rin(Htop(th), th) * 0.45), Htop(th) + 1.2))
        r1 = rng.uniform(3.2, 6.8)
        clump(M, "Foliage_A", top + V((0, 0, 0.4)), r1, squash=0.55, rough=0.36, sub=0, cards=M.L(3, 0), card_part="Foliage_B", rng=rng)
        if rng.random() < 0.7:
            clump(M, "Foliage_B", top + V((rng.uniform(-2, 2), rng.uniform(-2, 2), r1 * 0.35)), r1 * 0.7, squash=0.5, rough=0.34, sub=0, rng=rng)
    for lt in lob_th:
        for u in (0.15, 0.35, 0.55, 0.75):
            R = Rout(u * 50, lt) * 0.9 + u * 55
            clump(M, "Foliage_A", V((math.cos(lt) * R, math.sin(lt) * R, max(0.5, 38 * (1 - u) ** 1.7))) + V((0, 0, 4.5 * (1 - u) + 0.6)),
                  rng.uniform(4.5, 8.0) * (1.1 - 0.4 * u), squash=0.45, rough=0.34, sub=0, rng=rng)
    nv = M.L(70, 16)
    for _ in range(nv):
        th = rng.uniform(0, TAU)
        zt = Htop(th) - 1.0
        ln = rng.uniform(22, 90)
        nseg = M.L(5, 3)
        w = rng.uniform(1.2, 2.8)
        pts = []
        for s in range(nseg + 1):
            z = max(2.0, zt - ln * s / nseg)
            R = Rout(z, th) + 0.7 + 0.6 * math.sin(s * 1.3)
            pts.append(V((math.cos(th) * R, math.sin(th) * R, z)))
        tg = V((-math.sin(th), math.cos(th), 0))
        Pf = M.P("Foliage_A")
        for s in range(nseg):
            wa, wb = w * (1 - 0.7 * s / nseg), w * (1 - 0.7 * (s + 1) / nseg)
            q = [pts[s] - tg * wa / 2, pts[s] + tg * wa / 2, pts[s + 1] + tg * wb / 2, pts[s + 1] - tg * wb / 2]
            Pf.poly(q)
            Pf.poly(list(reversed(q)))
        if not lod and rng.random() < 0.6:
            for s in range(1, nseg + 1, 2):
                nrm = V((math.cos(th), math.sin(th), 0))
                card(M, "Foliage_B", pts[s] + nrm * 0.6, V((0, 0, -1.4)) + tg * 0.8, tg * 1.0 + nrm * 0.5)
    for _ in range(M.L(40, 6)):
        th = rng.uniform(0, TAU)
        z = Htop(th) + 0.5
        Rm = (Rout(z, th) + Rin(z, th)) / 2
        base = V((math.cos(th) * Rm, math.sin(th) * Rm, z))
        for f in range(M.L(7, 3)):
            a = TAU * f / 7 + rng.uniform(-0.2, 0.2)
            d = V((math.cos(a) * 0.8, math.sin(a) * 0.8, 0.9))
            blade_card(M, "Foliage_B", base, d, rng.uniform(5, 10), 1.8, bend=0.9, segs=2)
    if not lod:
        for _ in range(70):
            a = rng.uniform(0, TAU)
            r = rng.uniform(72, 168)
            if abs(angdiff(a, DOOR_TH)) < 0.12 and r < 160:
                continue
            base = V((math.cos(a) * r, math.sin(a) * r, 0))
            for _ in range(rng.randint(4, 7)):
                d = V((rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), 1.0))
                blade_card(M, "Foliage_B", base + V((rng.uniform(-1.5, 1.5), rng.uniform(-1.5, 1.5), 0)), d, rng.uniform(5, 14), 1.1, bend=0.45, segs=2)
        # sapling growing on the broken crown
        th = math.radians(200)
        z = Htop(th) - 22
        Rm = Rout(z, th) - 2
        base = V((math.cos(th) * Rm, math.sin(th) * Rm, z))
        pts = curve_pts(rng, base, (0.7, 0.2, 1.0), 22, 6, tropism=0.05, wiggle=0.08)
        tube2(M, "Trunk", pts, taper(2.0, 0.6, 6), sides=5, rough=0.1, tip=0.5)
        clump(M, "Foliage_B", pts[-1] + V((0, 0, 4)), 7.5, squash=0.8, rough=0.4, sub=1, cards=14, card_part="Foliage_A", rng=rng)
    return M


# ----------------------------------------------------------------------------------------------
# Terrains (maillages de hauteur) partagés par le volcan et le pic
# ----------------------------------------------------------------------------------------------


def polar_terrain(M, radii, ns, hfn, pick):
    """Disque polaire : hfn(r, th) -> z ; pick(centre, normale, r, th) -> nom de pièce ou None."""
    rings = []
    for r in radii:
        rings.append([V((math.cos(TAU * k / ns) * r, math.sin(TAU * k / ns) * r, hfn(r, TAU * k / ns))) for k in range(ns)])
    for i in range(len(radii) - 1):
        for k in range(ns):
            j = (k + 1) % ns
            if radii[i] == 0:
                q = [rings[0][0], rings[1][k], rings[1][j]]
            else:
                q = [rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k]]
            c = sum(q, V()) / len(q)
            n = newell(q)
            if n.length < 1e-6:
                continue
            n.normalize()
            if n.z < 0:
                q.reverse()
                n = -n
            th = TAU * (k + 0.5) / ns
            part = pick(c, n, (radii[i] + radii[i + 1]) / 2, th)
            if part:
                M.P(part).poly(q)
    return rings


def build_mont(lod=False):
    pal = {"Rock": (48, 40, 44), "RockB": (104, 78, 66), "Snow": (126, 120, 118), "Stone": (150, 126, 104),
           "Trim": (54, 48, 58), "Glow": (255, 110, 22)}
    M = Model("mont_ardent", pal, lod)
    rng = M.rng
    sd = M.seed
    R, RIM, FLOOR = 950.0, 125.0, 585.0
    thc, RC = -1.15, 420.0

    def zrim(th):
        return 700 + 14 * fbm(th * 2.5, 0, 0, sd) + 10 * math.sin(th * 3 + 1.0) - 26 * max(0.0, 1 - abs(angdiff(th, -0.2)) / 0.35)

    def base(r, th):
        u = max(0.0, (r - RIM) / (R - RIM))
        return zrim(th) * (1 - u ** 0.85) ** 1.9 if u < 1 else 0.0

    zterr = base(RC, thc) - 4.0

    def hfn(r, th):
        if r < RIM:
            t = r / RIM
            z = FLOOR + (zrim(th) - FLOOR) * ss(0.55, 1.0, t) ** 1.4
            return z + 3 * fbm(math.cos(th) * r / 25, math.sin(th) * r / 25, 0, sd) * (1 - ss(0.5, 0.9, t))
        u = min(1.0, (r - RIM) / (R - RIM))
        z = base(r, th)
        gul = 1 - abs(math.sin(th * 7 + 2.6 * fbm(th * 1.5, u * 2.5, 0, sd + 1)))
        z += 150 * ss(0.01, 0.25, u) * (1 - u) ** 1.5 * (gul - 0.55)
        z += 26 * (1 - u) ** 0.9 * fbm(math.cos(th) * r / 160, math.sin(th) * r / 160, z / 90, sd + 2, 3) * ss(0.0, 0.12, u)
        z += 3.5 * fbm(math.cos(th) * r / 28, math.sin(th) * r / 28, 0.5, sd + 5, 2)
        arc = r * angdiff(th, thc)
        dist = math.hypot(r - RC, arc)
        w = 1 - ss(95, 160, dist)
        z = lerp(z, zterr, w)
        return max(z, 0.0)

    def pick(c, n, r, th):
        z = c.z
        if r < RIM * 0.62:
            return None  # lac de lave : Glow posé au-dessus
        if z > 570 and n.z > 0.6:
            return "Snow"
        band = fbm(c.x / 260, c.y / 260, z / 120, sd + 7)
        if r > 600 and n.z > 0.85 and fbm(c.x / 150, c.y / 150, 1.0, sd + 2) > 0.3:
            return "Snow"
        if n.z < 0.62 or band < 0.08:
            return "Rock"
        return "RockB"

    ns = M.L(88, 40)
    radii = [0, 36, 72, 100, 118, RIM] + [RIM + (R - RIM) * (i / M.L(50, 22)) ** 0.85 for i in range(1, M.L(50, 22) + 1)]
    polar_terrain(M, radii, ns, hfn, pick)

    # lac de lave et croûte
    Pg = M.P("Glow")
    n = M.L(36, 14)
    ring = []
    for k in range(n):
        a = TAU * k / n
        rr = 78 * (1 + 0.1 * fbm(math.cos(a) * 2, math.sin(a) * 2, 0, sd))
        ring.append(V((math.cos(a) * rr, math.sin(a) * rr, FLOOR + 3.5)))
    for k in range(n):
        face(Pg, [V((0, 0, FLOOR + 3.5)), ring[k], ring[(k + 1) % n]], up=True)
    for _ in range(M.L(9, 2)):
        a, rr = rng.uniform(0, TAU), rng.uniform(10, 55)
        rock(M, "Rock", (math.cos(a) * rr, math.sin(a) * rr, FLOOR + 3), rng.uniform(6, 13), squash=0.35, rough=0.3, sub=0, sink=0)

    # coulées de lave : rubans le long de la pente
    nfl = M.L(9, 6)
    for f in range(nfl):
        th = TAU * f / nfl + rng.uniform(-0.15, 0.15)
        if abs(angdiff(th, thc)) < 0.45:
            continue
        steps = M.L(46, 16)
        pts, widths = [], []
        th_c = th
        rend = rng.uniform(560, 900)
        for s in range(steps + 1):
            u = s / steps
            r = RIM + 4 + (rend - RIM) * u ** 0.92
            th_c += rng.gauss(0, 0.006)
            pts.append(V((math.cos(th_c) * r, math.sin(th_c) * r, hfn(r, th_c) + 1.6)))
            widths.append(lerp(24, 8, ss(0, 0.6, u)) * (1 + 1.4 * ss(0.86, 1.0, u)) * (1 + 0.25 * math.sin(s * 1.7 + f)))
        ribbon(M, "Glow", pts, widths, lift=0.0)
        if not lod:
            for _ in range(2):
                s0 = rng.randint(6, steps - 14)
                b = [pts[s0]]
                a = th_c
                d = rng.choice((-1, 1)) * 0.0035
                for s in range(1, 9):
                    r = pts[s0].xy.length + s * 12
                    aa = math.atan2(pts[s0].y, pts[s0].x) + d * s * 12
                    b.append(V((math.cos(aa) * r, math.sin(aa) * r, hfn(r, aa) + 1.6)))
                ribbon(M, "Glow", b, [9 - s * 0.7 for s in range(9)])
    # fissures lumineuses sur la lèvre
    for _ in range(M.L(14, 0)):
        a = rng.uniform(0, TAU)
        pts = [V((math.cos(a + 0.004 * s) * (RIM - 8 + s * 7), math.sin(a + 0.004 * s) * (RIM - 8 + s * 7), 0)) for s in range(7)]
        for p in pts:
            p.z = hfn(p.xy.length, math.atan2(p.y, p.x)) + 1.2
        ribbon(M, "Glow", pts, [3.2 - s * 0.35 for s in range(7)])

    # blocs et bombes volcaniques sur les flancs
    for _ in range(M.L(110, 16)):
        a = rng.uniform(0, TAU)
        r = rng.uniform(150, 880)
        if abs(r - RC) < 90 and abs(angdiff(a, thc)) * r < 110:
            continue
        s = rng.uniform(3, 14) * (1.5 if r > 600 else 1)
        rock(M, rng.choice(("Rock", "RockB")), (math.cos(a) * r, math.sin(a) * r, hfn(r, a)), s, squash=0.7, rough=0.34, sub=0, sink=0.5,
             top="Snow" if rng.random() < 0.3 else None)

    # volutes de cendre figées au-dessus du cratère
    nb = M.L(12, 7)
    for i in range(nb):
        t = i / (nb - 1)
        ang = t * 5.2 + 0.4
        cr = 20 + 40 * math.sin(t * 3.0) + t * 40
        c = V((math.cos(ang) * cr, math.sin(ang) * cr, 690 + t * 330))
        rad = 40 + 78 * math.sin(min(1, t * 1.15) * math.pi * 0.85) * (0.6 + 0.6 * t) + 14
        rock(M, "Snow", c, rad, squash=0.78, rough=0.36, sub=M.L(2, 0), sink=0.0, rng=rng)
        if not lod:
            for _ in range(2):
                a2 = rng.uniform(0, TAU)
                rock(M, "Snow", c + V((math.cos(a2) * rad * 0.8, math.sin(a2) * rad * 0.8, rng.uniform(-10, 20))), rad * rng.uniform(0.3, 0.5), squash=0.8,
                     rough=0.35, sub=1, sink=0.0, rng=rng)
    # --- forge-citadelle
    dout = V((math.cos(thc), math.sin(thc), 0))
    tan = V((-math.sin(thc), math.cos(thc), 0))
    Cc = V((math.cos(thc) * RC, math.sin(thc) * RC, zterr))

    SC = 1.9

    def bx(M_, part, c, size, **kw):
        box(M_, part, c, tuple(v * SC for v in size), **kw)

    def CL(a, b, z):
        return Cc + dout * (a * SC) + tan * (b * SC) + V((0, 0, z * SC))

    def B(part, a, b, z, sa, sb, sz, **kw):
        bx(M, part, CL(a, b, z + sz / 2), (sa, sb, sz), yaw=thc, **kw)

    B("Stone", 0, 0, -22, 150, 200, 24.0)  # socle / soubassement
    for i in range(M.L(9, 3)):
        B("Stone", 0, 0, -22 - (i + 1) * 6.0, 150 + i * 3.0, 200 + i * 3.0, 6.0)
    # courtines et créneaux
    for side, (a0, b0, sa, sb) in enumerate(((-70, 0, 6, 190), (70, 0, 6, 190), (0, -95, 140, 6), (0, 95, 140, 6))):
        B("Stone", a0, b0, 2, sa, sb, 22)
        if not lod:
            n = int((sb if sa < sb else sa) // 11)
            for k in range(n):
                off = -((sb if sa < sb else sa) / 2) + 5.5 + k * 11
                if k % 2 == 0:
                    if sa < sb:
                        B("Stone", a0, b0 + off, 24, 8, 7, 7)
                    else:
                        B("Stone", a0 + off, b0, 24, 7, 8, 7)
    # porte-fortin (côté aval, a>0)
    B("Stone", 72, 0, 2, 26, 54, 38)
    B("Trim", 72, 0, 40, 30, 58, 8, taper=(0.7, 0.8))
    B("Glow", 85.2, 0, 8, 1.2, 14, 22)
    if not lod:
        B("Trim", 85.5, 0, 6, 1.0, 20, 26)
        for sgn in (-1, 1):
            B("Stone", 74, sgn * 30, 2, 12, 10, 52)
            B("Trim", 74, sgn * 30, 54, 16, 14, 14, taper=(0.1, 0.1))
    # tours d'angle
    for ai, bi in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        p = CL(ai * 70, bi * 95, 0)
        hh = 54 + 12 * (ai > 0)
        tube2(M, "Stone", [p, p + V((0, 0, hh * SC))], [15 * SC, 13.5 * SC], sides=M.L(12, 6), rough=0.0, cap1=True)
        tube2(M, "Trim", [p + V((0, 0, hh * SC)), p + V((0, 0, (hh + 24) * SC))], [18.5 * SC, 1.8 * SC], sides=M.L(12, 6), cap1=True)
        if not lod:
            for z in (14, 30, 46):
                a = rng.uniform(0, TAU)
                bx(M, "Glow", p + V((math.cos(a) * 13.6 * SC, math.sin(a) * 13.6 * SC, z * SC)), (1.4, 4.0, 6), yaw=a)
            tube2(M, "Trim", [p + V((0, 0, (hh - 2) * SC)), p + V((0, 0, hh * SC))], [17.6 * SC, 17.6 * SC], sides=12)
    # halle de forge + toit
    B("Stone", -8, 0, 2, 78, 124, 40)
    B("Trim", -8, 0, 42, 92, 138, 26, taper=(0.55, 0.06))
    if not lod:
        for sgn in (-1, 1):
            B("Trim", -8, sgn * 70, 42, 90, 3, 5)
        for k in range(8):
            B("Stone", 31.6 + 0.6, -50 + k * 14.5, 12, 1.6, 4.2, 18)
            B("Glow", 32.5, -50 + k * 14.5, 14, 1.0, 3.0, 12)
        for k in range(5):
            B("Trim", -8, -52 + k * 26, 66, 88, 1.8, 2.2, taper=(0.9, 1.0))
    # grande cheminée
    for i in range(M.L(5, 3)):
        B("Stone", -34, 40, 2 + i * 16, 22 - i * 1.4, 22 - i * 1.4, 16)
    B("Trim", -34, 40, 82, 22, 22, 6)
    B("Glow", -34, 40, 88, 12, 12, M.L(18, 8))
    B("Glow", 20, 0, 42, 4, 30, 18)  # bouche d'aération incandescente
    # canal de lave traversant la cour
    for k in range(M.L(14, 4)):
        B("Glow", -62 + k * 10, 62 * 0.0 + 10 * math.sin(k * 0.7), 1.2, 10.5, 6, 1.2)
    # escalier en lacets descendant le flanc
    if not lod:
        ang0 = thc
        for zz, sgn in ((0, 1), (1, -1), (2, 1)):
            pass
        pa = V((Cc.x + dout.x * 85 * SC, Cc.y + dout.y * 85 * SC, 0))
        pos = V(pa)
        side = 1
        for leg in range(4):
            for s in range(9):
                tdir = tan * side
                step = dout * 9.0 + tdir * 9.0
                pos = pos + step
                r = pos.xy.length
                zh = hfn(r, math.atan2(pos.y, pos.x))
                bx(M, "Stone", V((pos.x, pos.y, zh + 0.6)), (7, 5, 1.6), yaw=thc + side * 0.8)
                bx(M, "Stone", V((pos.x, pos.y, zh - 2.0)), (7.5, 5.5, 2.5), yaw=thc + side * 0.8)
            side = -side
    # chaînes et tuyaux Trim de la cour
        for k in range(6):
            a = -50 + k * 20
            p0, p1 = CL(60, a, 38), CL(30, a + 6, 38)
            tube2(M, "Trim", [p0, (p0 + p1) / 2 + V((0, 0, -9)), p1], [1.4, 1.4, 1.4], sides=4)
    return M


# ----------------------------------------------------------------------------------------------
# 3. Pic Sans-Nom (Couronne Blanche)
# ----------------------------------------------------------------------------------------------


def build_pic(lod=False):
    pal = {"Rock": (70, 72, 82), "RockB": (120, 116, 118), "Snow": (244, 247, 252), "Accent": (150, 214, 240),
           "Wood": (122, 90, 58), "Glow": (110, 255, 200)}
    M = Model("pic_sans_nom", pal, lod)
    rng = M.rng
    sd = M.seed
    G = 1000.0
    peaks = [(0, 0, 800, 560, 1.35), (-330, 120, 560, 330, 1.3), (300, -170, 500, 330, 1.25), (150, 330, 380, 260, 1.2), (-180, -300, 330, 230, 1.2)]

    def ridged(x, y, z, o=3):
        t, a, f = 0.0, 1.0, 1.0
        for i in range(o):
            n = 1 - abs(noise.noise(V((x * f, y * f, z * f)) + V((sd, sd * 2, sd * 3))))
            t += a * n * n
            a *= 0.5
            f *= 2.1
        return t / (2 - 2 ** (1 - o) * 2 / 2) if False else t * 0.6

    def hfn(x, y):
        h = 0.0
        for (px, py, ph, pr, pw) in peaks:
            ang = math.atan2(y - py, x - px)
            d = math.hypot(x - px, y - py) / (pr * (1 + 0.22 * math.sin(ang * 3 + px * 0.01) + 0.12 * math.sin(ang * 5 + 1 + py * 0.01)))
            if d < 1:
                h = max(h, ph * (1 - d ** 1.0) ** pw)
        r = math.hypot(x, y)
        h += (ridged(x / 150, y / 150, h / 220) - 0.3) * 0.34 * (h + 50) ** 0.9 * ss(0, 120, h) * 0.8
        h += 4 * fbm(x / 22, y / 22, 0.3, sd) * ss(0, 80, h)
        edge = 1 - ss(G * 0.62, G * 0.98, max(abs(x), abs(y)))
        edge2 = 1 - ss(G * 0.8, G * 1.0, math.hypot(x, y))
        return max(0.0, h * min(edge, edge2 ** 0.5)) if h > 0 else 0.0

    def pick(c, n, r, th):
        z = c.z
        slope = n.z
        wob = fbm(c.x / 55, c.y / 55, z / 60, sd + 3)
        if z > 140 + 40 * wob and slope > 0.52 - 0.0004 * z:
            if slope < 0.74 and wob > 0.3 and z < 560:
                return "Accent"
            return "Snow"
        if slope > 0.9 and z < 130:
            return "Snow" if wob > -0.1 and z > 40 else "RockB"
        return "RockB" if fbm(c.x / 40, c.y / 40, z / 20, sd + 9) > 0.05 else "Rock"

    N = M.L(80, 30)
    xs = [-G + 2 * G * i / N for i in range(N + 1)]
    grid = [[V((x, y, hfn(x, y))) for y in xs] for x in xs]
    for i in range(N):
        for j in range(N):
            q = [grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]]
            if max(p.z for p in q) < 0.05:
                continue
            for tri in ((q[0], q[1], q[2]), (q[0], q[2], q[3])):
                c = sum(tri, V()) / 3
                n = newell(list(tri)).normalized()
                pts = list(tri) if n.z > 0 else list(reversed(tri))
                n = n if n.z > 0 else -n
                part = pick(c, n, 0, 0)
                if part:
                    M.P(part).poly(pts)

    def ground(x, y):
        return hfn(x, y)

    # Arêtes : blocs de roche et gendarmes sur les crêtes
    for _ in range(M.L(70, 10)):
        pk = rng.choice(peaks[:4])
        a = rng.uniform(0, TAU)
        d = pk[3] * rng.uniform(0.05, 0.55)
        x, y = pk[0] + math.cos(a) * d, pk[1] + math.sin(a) * d
        z = ground(x, y)
        if z < 120:
            continue
        s = rng.uniform(6, 24)
        rock(M, rng.choice(("Rock", "RockB")), (x, y, z), s, squash=rng.uniform(0.9, 1.7), rough=0.4, sub=0, sink=0.5, top="Snow", thr=0.55)
    # séracs de glace
    for _ in range(M.L(34, 4)):
        a = rng.uniform(0, TAU)
        d = rng.uniform(260, 600)
        x, y = math.cos(a) * d, math.sin(a) * d
        z = ground(x, y)
        if z < 80 or z > 520:
            continue
        base = V((x, y, z - 1))
        for k in range(rng.randint(2, 4)):
            o = V((rng.uniform(-8, 8), rng.uniform(-8, 8), 0))
            h = rng.uniform(14, 34)
            r = rng.uniform(4, 9)
            tilt = V((rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), 0))
            a0 = base + o
            ring0 = [a0 + V((math.cos(TAU * s / 5) * r, math.sin(TAU * s / 5) * r, 0)) for s in range(5)]
            ring1 = [p + V((0, 0, h * 0.8)) + tilt * h * 0.4 + V((math.cos(TAU * s / 5) * -r * 0.4, math.sin(TAU * s / 5) * -r * 0.4, 0)) * 0 for s, p in enumerate(ring0)]
            skin(M.P("Accent"), [ring0, ring1])
            tip = a0 + V((0, 0, h)) + tilt * h * 0.5
            for s in range(5):
                M.P("Accent").poly([ring1[s], ring1[(s + 1) % 5], tip])

    # --- cairns
    def cairn(c, s):
        c = V(c)
        z = 0.0
        n = rng.randint(5, 8)
        for k in range(n):
            r = s * (1.0 - k / (n + 1.5)) * rng.uniform(0.85, 1.15)
            rock(M, rng.choice(("RockB", "Rock")), c + V((rng.uniform(-s * 0.15, s * 0.15), rng.uniform(-s * 0.15, s * 0.15), z)), r,
                 squash=0.5, rough=0.22, sub=0, sink=0.0, rng=rng)
            z += r * 0.75
    for _ in range(M.L(12, 3)):
        a = rng.uniform(0, TAU)
        d = rng.uniform(40, 130)
        x, y = peaks[0][0] + math.cos(a) * d * 1.5, peaks[0][1] + math.sin(a) * d * 1.5
        z = ground(x, y)
        if z > 300:
            cairn((x, y, z - 0.5), rng.uniform(3, 6))
    # grand cairn sommital
    cairn((peaks[0][0], peaks[0][1], ground(0, 0) - 1.0), 13)
    box(M, "Wood", (0, 0, ground(0, 0) + 52), (1.0, 1.0, 36))
    box(M, "Wood", (0, 0, ground(0, 0) + 60), (13, 1.0, 1.0))
    box(M, "Snow", (6.0, 0, ground(0, 0) + 56), (11, 0.4, 7), taper=(1.0, 1.0))

    # --- ponts suspendus
    def bridge(pa, pb, sag=12.0, w=5.0):
        pa, pb = V(pa), V(pb)
        L = (pb - pa).length
        d = (pb - pa).normalized()
        yaw = math.atan2(d.y, d.x)
        side = V((-d.y, d.x, 0)).normalized()
        n = int(L / 5.0)
        n = M.L(n, max(6, n // 3))
        for sgn in (-1, 1):
            for end in (pa, pb):
                rock(M, "RockB", end + side * sgn * w * 0.5, 4.2, squash=0.9, rough=0.3, sub=0, sink=0.4, rng=rng)
        P = M.P("Wood")
        prev = None
        cables = {-1: [], 1: [], 0: []}
        for i in range(n + 1):
            t = i / n
            p = pa.lerp(pb, t) - V((0, 0, sag * 4 * t * (1 - t)))
            cables[0].append(p)
            for sgn in (-1, 1):
                cables[sgn].append(p + side * sgn * (w / 2) + V((0, 0, 4.6)))
            if i < n:
                q = pa.lerp(pb, (i + 0.5) / n) - V((0, 0, sag * 4 * ((i + 0.5) / n) * (1 - (i + 0.5) / n)))
                tilt = math.atan2(-(sag * 4 * (1 - 2 * t)), L) * 0
                box(M, "Wood", q, (4.0, w, 0.5), yaw=yaw, pitch=0.0)
            if i % 3 == 0 and not lod:
                for sgn in (-1, 1):
                    tube2(M, "Wood", [p + side * sgn * (w / 2), p + side * sgn * (w / 2) + V((0, 0, 4.6))], [0.22, 0.22], sides=3)
        for sgn in (-1, 1):
            tube2(M, "Wood", cables[sgn][::2] + ([cables[sgn][-1]] if len(cables[sgn]) % 2 == 0 else []), [0.4] * (len(cables[sgn]) // 2 + 2), sides=3)
        tube2(M, "Wood", [p - V((0, 0, 0.7)) for p in cables[0]][::2] + [cables[0][-1] - V((0, 0, 0.7))], [0.45] * (len(cables[0]) // 2 + 2), sides=3)
        for end, sg in ((pa, 1), (pb, -1)):
            for sgn in (-1, 1):
                b = end + side * sgn * (w / 2)
                box(M, "Wood", b + V((0, 0, 3.6)), (0.9, 0.9, 7.2))
                box(M, "Wood", b + V((0, 0, 7.4)), (1.4, 1.4, 0.5))

    def pnt(x, y, dz=0.4):
        return (x, y, hfn(x, y) + dz)

    bridge(pnt(*peaks[0][:2], 0.0) if False else pnt(40, 12, 0.5), pnt(-250, 110, 0.5), sag=26, w=5.4)
    bridge(pnt(100, -10, 0.5), pnt(262, -150, 0.5), sag=20, w=5.0)
    if not lod:
        bridge(pnt(-262, 128, 0.5), pnt(-120, -230, 0.5), sag=18, w=4.6)
        bridge(pnt(130, 100, 0.5), pnt(160, 290, 0.5), sag=10, w=4.6)

    # --- drapeaux de prière (rubans Wood/Glow) sur le pont principal : petits fanions
    if not lod:
        for _ in range(26):
            a = rng.uniform(0, TAU)
            d = rng.uniform(5, 40)
            x, y = math.cos(a) * d, math.sin(a) * d
            z = ground(x, y)
            box(M, "Glow", (x, y, z + 3), (0.25, 3.2, 2.2), yaw=a)

    # --- aurore : rideaux de Glow au-dessus du sommet
    nsheet = M.L(5, 3)
    for s in range(nsheet):
        phi = s * 0.55 + 0.2
        cx, cy = math.cos(phi) * 120 + (s - 2) * 40, math.sin(phi) * 120
        cols = M.L(34, 12)
        top_pts, bot_pts = [], []
        for k in range(cols + 1):
            t = k / cols
            lx = (t - 0.5) * 620
            wav = 80 * math.sin(t * 5.2 + s * 1.3) + 30 * math.sin(t * 13 + s)
            pos = V((cx + math.cos(phi + math.pi / 2) * lx + math.cos(phi) * wav, cy + math.sin(phi + math.pi / 2) * lx + math.sin(phi) * wav, 0))
            zb = 900 + s * 55 + 40 * math.sin(t * 7 + s)
            top_pts.append(pos + V((0, 0, zb + 130 + 60 * math.sin(t * 3.1 + s))))
            bot_pts.append(pos + V((0, 0, zb)))
        for k in range(cols):
            if rng.random() < 0.18 and not lod:
                continue
            q = [bot_pts[k], bot_pts[k + 1], top_pts[k + 1], top_pts[k]]
            M.P("Glow").poly(q)
            M.P("Glow").poly(list(reversed(q)))
    # lueur au sommet : cristaux de glace sur la pointe
    top = ground(0, 0)
    for k in range(M.L(7, 3)):
        a = TAU * k / 7
        base = V((math.cos(a) * 5.0, math.sin(a) * 5.0, top - 2))
        h = rng.uniform(12, 24)
        ring0 = [base + V((math.cos(TAU * s / 4) * 2.4, math.sin(TAU * s / 4) * 2.4, 0)) for s in range(4)]
        tip = base + V((math.cos(a) * 3.5, math.sin(a) * 3.5, h))
        for s in range(4):
            M.P("Accent").poly([ring0[s], ring0[(s + 1) % 4], tip])
    return M


# ----------------------------------------------------------------------------------------------
# 4. Temple-Colosse (Verte Demesure)
# ----------------------------------------------------------------------------------------------


def blocks(M, part, c0, sx, sy, sz, nz, rng, yaw=0.0, gap=0.5, taper=(1.0, 1.0), pitch=0.0, lod=False):
    """Mur en assises : nz couches de pierre légèrement décalées (rendu de maçonnerie à grande échelle)."""
    h = sz / nz
    for i in range(nz):
        j = (rng.uniform(-0.8, 0.8)) if not lod else 0.0
        t = i / max(1, nz - 1)
        box(M, part, V(c0) + V((0, 0, h * (i + 0.5))), (sx * (1 + j * 0.01), sy * (1 + 0.012 * (i % 2)), h - gap), yaw=yaw)


def build_temple(lod=False):
    pal = {"Stone": (150, 142, 122), "Trunk": (82, 62, 44), "Foliage_A": (36, 92, 46), "Foliage_B": (96, 168, 62),
           "Accent": (64, 190, 196), "Glow": (255, 214, 96)}
    M = Model("temple_colosse", pal, lod)
    rng = M.rng
    S = "Stone"
    nl = lambda a, b: M.L(a, b)  # noqa: E731

    def mb(c, size, **kw):
        box(M, S, c, size, **kw)

    # plinthe à gradins (face à -Y) et escalier monumental
    for i in range(nl(5, 3)):
        w, d = 330 - i * 16, 370 - i * 16
        mb((0, 10, 5.0 + i * 10.0), (w, d, 10.0))
        if not lod:
            for k in range(int(w // 26)):
                mb((-w / 2 + 13 + k * 26, 10 - d / 2 - 0.5, 5.0 + i * 10.0), (24.5, 1.4, 7.4))
    for s in range(nl(18, 8)):
        mb((0, -178 - (18 - s) * 3.6 - 6, 2.0 + s * 2.6), (70 - s * 0.4, 3.8, 4.0 + s * 0.0))
    for sgn in (-1, 1):
        mb((sgn * 41, -218, 14), (9, 64, 28), taper=(0.8, 0.9))
        mb((sgn * 41, -244, 34), (8, 8, 22))
        lamp_z = 48
        box(M, "Glow", (sgn * 41, -244, lamp_z), (5, 5, 6))
    zp = 50.0  # dessus de la plinthe

    # throne : dossier, accoudoirs, assise
    mb((0, 70, zp + 24), (230, 150, 48), taper=(0.96, 0.98))  # assise
    mb((0, 125, zp + 130), (200, 36, 200), taper=(1.0, 1.0))  # dossier
    for i, (w, hh) in enumerate(((190, 20), (150, 18))):
        mb((0, 125, zp + 232 + i * 17), (w, 36 - i * 6, hh), taper=(0.9, 1.0))
    if not lod:
        for k in range(7):
            mb((-84 + k * 28, 125, zp + 262), (10, 8, 26 + 14 * (3 - abs(3 - k))), taper=(0.1, 0.1))
        for k in range(5):
            for z in (zp + 80, zp + 130, zp + 180):
                mb((-90 + k * 45, 106.6, z), (30, 1.2, 30), taper=(0.9, 0.9))
    # jambes : cuisses (assise vers l'avant), tibias (verticaux), pieds
    for sgn in (-1, 1):
        x = sgn * 52
        mb((x, 8, zp + 70 + 0), (62, 150, 40), taper=(0.96, 0.9))  # cuisse
        mb((x, -70, zp + 72), (58, 30, 50), taper=(1.0, 0.9))  # genou
        mb((x, -62, zp + 40), (50, 40, 80))  # tibia
        mb((x, -80, zp + 8), (58, 66, 16), taper=(1.0, 0.9))  # pied
        for t in range(5):
            mb((x - 21 + t * 10.5, -118, zp + 8 + (2 - abs(2 - t)) * 0.0), (9, 12, 12 - abs(2 - t) * 1.2), taper=(0.7, 0.7))
        # sangles / bracelets sculptés
        for z in (zp + 50, zp + 62):
            mb((x, -62, z), (53, 44, 3))
    # tronc
    mb((0, 70, zp + 110), (150, 82, 136), taper=(1.1, 0.92))  # bassin
    mb((0, 66, zp + 200), (172, 84, 70), taper=(1.18, 0.96))  # poitrail
    mb((0, 60, zp + 245), (190, 70, 22))  # épaules
    for sgn in (-1, 1):
        rock(M, S, (sgn * 108, 62, zp + 240), 20, squash=1.1, rough=0.16, sub=1, rng=rng)
        # bras : haut du bras, avant-bras sur les genoux, mains
        mb((sgn * 108, 66, zp + 188), (30, 34, 86), taper=(0.9, 0.9))
        mb((sgn * 100, 20, zp + 122), (30, 100, 30), pitch=0.5)
        mb((sgn * 70, -40, zp + 100), (38, 34, 14), taper=(1.0, 1.0))
        for k in range(4):
            mb((sgn * 70 + (k - 1.5) * 8.4, -54, zp + 100), (7, 22, 8), taper=(0.85, 0.6))
        mb((sgn * 86, -42, zp + 100), (9, 22, 8))
    # tête et visage (regard vers -Y)
    hz = zp + 262
    mb((0, 60, hz - 5), (34, 34, 16), taper=(1.1, 1.1))  # cou
    H0 = hz + 5
    mb((0, 62, H0 + 40), (68, 66, 82), taper=(0.92, 0.9))  # crâne
    mb((0, 30, H0 + 36), (56, 4, 56), taper=(0.9, 0.9))  # plan du visage
    mb((0, 28.5, H0 + 54), (62, 6, 7))  # arcade sourcilière
    for sgn in (-1, 1):
        box(M, "Glow", (sgn * 12, 25.8, H0 + 45), (11, 2.2, 5.2))  # yeux
        mb((sgn * 12, 26.8, H0 + 50.5), (13, 4, 3), roll=sgn * 0.12)  # paupière
        mb((sgn * 27, 40, H0 + 38), (7, 8, 22))  # oreilles
        mb((sgn * 22, 26.4, H0 + 33), (13, 4, 8), taper=(1.0, 0.8))  # pommette
    mb((0, 24.0, H0 + 37), (8, 12, 28), taper=(0.5, 0.9))  # arête du nez
    mb((0, 20.8, H0 + 27), (13, 8, 7), taper=(0.9, 0.7))  # bout du nez
    for sgn in (-1, 1):
        mb((sgn * 4.6, 20.8, H0 + 26), (4.2, 6, 4.6))
    mb((0, 25.4, H0 + 18.0), (26, 4, 4.4))  # lèvre sup
    mb((0, 25.2, H0 + 13.5), (24, 4, 4.4))  # lèvre inf
    mb((0, 26.4, H0 + 5.5), (20, 5, 9), taper=(0.8, 1.0))  # menton
    mb((0, 24.0, H0 - 5.0), (14, 8, 20), taper=(0.6, 0.9))  # barbe stylisée
    # coiffe en gradins + disque
    for i, (w, d, hh) in enumerate(((78, 74, 12), (68, 66, 12), (56, 56, 12), (44, 44, 12))):
        mb((0, 62, H0 + 83 + i * 12), (w, d, hh), taper=(0.96, 0.96))
    box(M, "Glow", (0, 40, H0 + 88), (14, 2.2, 14), yaw=0.0, roll=0.785)
    mb((0, 62, H0 + 134), (28, 28, 14), taper=(0.6, 0.6))
    if not lod:
        for k in range(9):
            mb((-32 + k * 8, 28, H0 + 71), (4, 6, 12), taper=(0.5, 0.5))  # frange de la coiffe
        for sgn in (-1, 1):
            mb((sgn * 36, 62, H0 + 50), (7, 38, 70), taper=(0.7, 0.9))  # lappets
    # --- escalier en gradins sur la jambe gauche puis le flanc, jusqu'à l'épaule et la tête
    if not lod:
        for s in range(26):
            t = s / 25
            mb((-80 - 14 + 0 * t, -112 + s * 6.5, zp + 6 + s * 2.2), (12, 6.8, 4.2 + 2.4))
        mb((-96, 66, zp + 62), (34, 54, 6))  # palier flanc
        for s in range(14):
            mb((-100, 34 + s * 2.6, zp + 66 + s * 7.5), (20, 3.2, 3.4 + 7.5))
        mb((-114, 70, zp + 176), (28, 60, 5))
        for s in range(12):
            mb((-108 + s * 2.2, 48 + s * 1.2, zp + 180 + s * 6.8), (14, 5, 3.2 + 6.8))
        mb((-84, 62, zp + 266), (40, 40, 5))  # replat de l'épaule
        for s in range(12):
            mb((-64 + s * 2.0, 46 + s * 1.0, zp + 268 + s * 3.8), (12, 6, 4.0))
        mb((0, 62, H0 + 142), (32, 32, 3))
    # bassins : devant et sur les genoux (eau = Accent)
    for (cx, cy, w, d, z) in ((-92, -250, 78, 70, 0.0), (92, -250, 78, 70, 0.0), (0, -300, 120, 46, 0.0)):
        mb((cx, cy, z + 3), (w + 8, d + 8, 6))
        box(M, "Accent", (cx, cy, z + 5.6), (w, d, 1.6))
        for k in range(int(w // 12)):
            mb((cx - w / 2 + 6 + k * 12, cy + d / 2 + 6, z + 8), (10, 2.2, 5))
        if not lod:
            box(M, "Glow", (cx, cy, z + 6.8), (6, 6, 1.4))
            mb((cx, cy, z + 7.5), (14, 14, 5), taper=(0.7, 0.7))
    for sgn in (-1, 1):
        mb((sgn * 130, -40, zp + 4), (46, 90, 8))
        box(M, "Accent", (sgn * 130, -40, zp + 8.6), (36, 80, 1.4))
    # cascade qui coule du bassin des genoux
    box(M, "Accent", (0, -250 + 28, 10), (6, 2, 8), taper=(1.0, 1.0))
    # colonnes de galerie rompues autour de la plinthe
    for k in range(nl(8, 3)):
        a = math.pi * (0.1 + 0.9 * k / 7) + math.pi * 0.0
        x, y = math.cos(a) * 240 * (1 if k % 2 else -1) * 0.7, 120 + math.sin(a) * 140
        if abs(x) < 100 and y < -60:
            continue
        hh = rng.uniform(40, 110)
        tube2(M, S, [V((x, y, zp - 2)), V((x, y, zp + hh))], [8, 7], sides=nl(8, 5), rough=0.0, cap1=True)
        mb((x, y, zp + hh + 2), (19, 19, 4))
        mb((x, y, zp + 1), (20, 20, 4))
    # --- végétation : racines, lianes, mousse
    Pt = M.P("Trunk")
    body = [V((-82, 60, zp + 236)), V((82, 60, zp + 236)), V((-50, 30, H0 + 80)), V((50, 30, H0 + 80)),
            V((0, 62, H0 + 148)), V((-110, 70, zp + 215)), V((110, 70, zp + 215)), V((-60, -62, zp + 90)), V((60, -62, zp + 90))]
    for i, p0 in enumerate(body):
        for r_i in range(nl(3, 1)):
            pts = [p0 + V((rng.uniform(-8, 8), rng.uniform(-3, 3), 0))]
            d = V((rng.uniform(-0.3, 0.3), rng.uniform(-0.5, 0.3), -1.0))
            cur = pts[0]
            L = rng.uniform(60, 190)
            n = nl(9, 4)
            for s in range(n):
                d = (d + V((rng.gauss(0, 0.16), rng.gauss(0, 0.12), 0.0))).normalized()
                cur = cur + d * (L / n)
                if cur.y < 20 and abs(cur.x) < 40 and cur.z > zp + 270:
                    cur.y = 20
                pts.append(cur)
                if cur.z < 2:
                    cur.z = 2
                    break
            rad = rng.uniform(1.6, 4.5)
            tube2(M, "Trunk", pts, taper(rad, rad * 0.2, len(pts) - 1), sides=nl(5, 3), rough=0.14, lobes=2, tip=0.5, rng=rng)
    # grosses racines enlaçant la plinthe et les jambes
    for k in range(nl(14, 5)):
        a = rng.uniform(0, TAU)
        r0 = rng.uniform(60, 120)
        top = V((math.cos(a) * r0 * 1.4, math.sin(a) * r0 + 30, rng.uniform(zp + 20, zp + 120)))
        pts = [top]
        cur = top
        d = V((math.cos(a) * 0.4, math.sin(a) * 0.4, -1.0)).normalized()
        for s in range(nl(8, 4)):
            d = (d + V((rng.gauss(0, 0.18), rng.gauss(0, 0.18), 0.0))).normalized()
            cur = cur + d * 22
            pts.append(cur)
        pts = [V((p.x, p.y, max(p.z, -3 + (len(pts) - i) * 0.5))) for i, p in enumerate(pts)]
        tube2(M, "Trunk", pts, taper(rng.uniform(5, 9), 1.5, len(pts) - 1), sides=nl(6, 4), rough=0.2, lobes=3, tip=0.5, rng=rng)
    # mousse et feuillage en masses sur reliefs
    spots = [(-100, 62, zp + 250, 18), (100, 62, zp + 250, 18), (0, 64, H0 + 148, 22), (-28, 62, H0 + 88, 16), (28, 62, H0 + 88, 16),
             (-110, -20, zp + 160, 16), (110, -20, zp + 160, 16), (-50, -70, zp + 100, 16), (50, -70, zp + 100, 16),
             (0, 125, zp + 270, 24), (-90, 125, zp + 250, 14), (90, 125, zp + 250, 14), (-60, 70, zp + 156, 14), (60, 70, zp + 156, 14)]
    for (x, y, z, r) in spots:
        for _ in range(nl(2, 1)):
            clump(M, "Foliage_A", V((x + rng.uniform(-8, 8), y + rng.uniform(-8, 8), z + rng.uniform(0, 6))), r * rng.uniform(0.7, 1.2), squash=0.6,
                  rough=0.4, sub=nl(1, 0), cards=nl(10, 0), card_part="Foliage_B", rng=rng)
        clump(M, "Foliage_B", V((x, y, z + r * 0.5)), r * 0.7, squash=0.6, rough=0.4, sub=nl(1, 0), cards=nl(6, 0), rng=rng)
    for _ in range(nl(60, 10)):
        a = rng.uniform(0, TAU)
        d = rng.uniform(150, 260)
        x, y = math.cos(a) * d, math.sin(a) * d * 0.9 + 20
        clump(M, "Foliage_A", V((x, y, 4)), rng.uniform(8, 20), squash=0.6, rough=0.42, sub=nl(1, 0), cards=nl(8, 0), card_part="Foliage_B", rng=rng)
    # lianes pendantes (rubans)
    for _ in range(nl(90, 14)):
        pt = rng.choice(body)
        x = pt.x + rng.uniform(-20, 20)
        y = pt.y + rng.uniform(-14, 4)
        z0 = pt.z + rng.uniform(-10, 18)
        ln = rng.uniform(30, 120)
        w = rng.uniform(1.3, 3.2)
        n = nl(6, 3)
        pts = [V((x + math.sin(s * 1.2 + x) * 1.5, y, z0 - ln * s / n)) for s in range(n + 1)]
        Pf = M.P("Foliage_A")
        for s in range(n):
            wa, wb = w * (1 - 0.6 * s / n), w * (1 - 0.6 * (s + 1) / n)
            q = [pts[s] - V((wa / 2, 0, 0)), pts[s] + V((wa / 2, 0, 0)), pts[s + 1] + V((wb / 2, 0, 0)), pts[s + 1] - V((wb / 2, 0, 0))]
            Pf.poly(q)
            Pf.poly(list(reversed(q)))
            if not lod and s % 2 == 1:
                card(M, "Foliage_B", pts[s] + V((0, -0.8, 0)), V((1.8, 0, -0.6)), V((0, 0.5, 1.0)))
    return M


# ----------------------------------------------------------------------------------------------
# 5. Epee du Titan (Confins Brises)
# ----------------------------------------------------------------------------------------------

RUNE_STROKES = [((0, -1), (0, 1)), ((-0.6, 0.2), (0.6, 0.2)), ((-0.5, -1), (0.5, 0.0)), ((-0.5, 1), (0.5, 0.1)), ((-0.6, -0.6), (0.0, 0.1)),
                ((0.0, 1), (0.6, 0.3)), ((-0.5, -0.9), (0.5, -0.9)), ((-0.4, 0.9), (0.4, 0.9)), ((0.5, -1), (0.5, 0.2))]


def build_epee(lod=False):
    pal = {"Trim": (66, 72, 86), "Stone": (138, 128, 114), "Rock": (60, 54, 56), "RockB": (112, 94, 80),
           "Accent": (232, 186, 70), "Glow": (120, 230, 255)}
    M = Model("epee_du_titan", pal, lod)
    rng = M.rng
    sd = M.seed
    TILT = math.radians(18)
    R = Matrix.Rotation(TILT, 3, "Y")
    OFF = R @ V((0, 0, 64))

    def W(p):
        return R @ V(p) - OFF

    def WB(part, lc, size, ang=0.0, taper=(1.0, 1.0), roll=0.0):
        box(M, part, W(lc), size, rot=R @ Matrix.Rotation(ang, 3, "Z") @ Matrix.Rotation(roll, 3, "Y"), taper=taper)

    ZB, ZG, ZH, ZP = 520.0, 550.0, 650.0, 692.0
    wmax, tt = 38.0, 7.0
    # --- lame : anneaux le long de l'axe, bords ébréchés, cassure
    zs = [0.0, 18, 40, 64]
    n_st = M.L(34, 12)
    zs += [64 + (ZB + 4 - 64) * i / n_st for i in range(1, n_st + 1)]
    chips = {}

    def wfn(z, side):
        w = wmax * (0.55 + 0.45 * ss(0, 64, z)) * (1 - 0.1 * ss(300, 520, z))
        if z < 64:
            w *= 0.35 + 0.65 * ss(0, 64, z) ** 0.7
        k = int(z // 14)
        key = (k, side)
        if key not in chips:
            chips[key] = rng.uniform(0, 1)
        if chips[key] > 0.8 and z > 90:
            w *= 1 - 0.1 * chips[key]
        if side < 0 and 330 < z < 392:  # grand éclat manquant
            w *= 1 - 0.55 * math.sin((z - 330) / 62 * math.pi) ** 0.8
        if side > 0 and 150 < z < 186:
            w *= 1 - 0.28 * math.sin((z - 150) / 36 * math.pi)
        return w

    def section(z):
        wl, wr = wfn(z, -1), wfn(z, 1)
        t = tt * (0.45 + 0.55 * ss(0, 40, z))
        pr = [(wr, 0), (0.7 * wr, t), (0.18 * wr, t), (0.12 * wr, 0.6 * t), (-0.12 * wl, 0.6 * t), (-0.18 * wl, t), (-0.7 * wl, t), (-wl, 0),
              (-0.7 * wl, -t), (-0.18 * wl, -t), (-0.12 * wl, -0.6 * t), (0.12 * wr, -0.6 * t), (0.18 * wr, -t), (0.7 * wr, -t)]
        return [W(V((x, y, z))) for x, y in pr]

    rings = [section(z) for z in zs]
    Pb = M.P("Trim")
    skin(Pb, rings)
    tipc = W(V((0, 0, -10)))
    for k in range(len(rings[0])):
        Pb.poly([rings[0][(k + 1) % 14], rings[0][k], tipc])
    Pb.poly(rings[-1])
    # --- runes dans la gorge + grandes gravures sur les méplats
    def glyph(cx, z, size, sidey, yoff, w3=0.8):
        k = rng.randint(2, 4)
        for st in rng.sample(RUNE_STROKES, k):
            (x0, z0), (x1, z1) = st
            a0 = V((cx + x0 * size * 0.55, 0, z + z0 * size * 0.5))
            a1 = V((cx + x1 * size * 0.55, 0, z + z1 * size * 0.5))
            d = a1 - a0
            L = d.length
            ang = math.atan2(d.x, d.z)
            mid = (a0 + a1) / 2 + V((0, sidey * yoff, 0))
            box(M, "Glow", W(mid), (w3, 0.7, L + w3), rot=R @ Matrix.Rotation(-ang, 3, "Y"))

    zr = 74.0
    while zr < ZB - 20:
        for sy in (-1, 1):
            glyph(0.0, zr, 9.5, sy, 0.6 * tt * (0.45 + 0.55) + 0.25, 1.0)
        zr += M.L(17.0, 60.0)
    if not lod:
        zr = 100.0
        while zr < ZB - 30:
            for sy in (-1, 1):
                for sx in (-1, 1):
                    if rng.random() < 0.7:
                        glyph(sx * 0.46 * wmax, zr, 14, sy, tt + 0.25, 1.2)
            zr += 52.0
        # gravures en frise sur les bords
        for sy in (-1, 1):
            for z in range(80, 500, 11):
                if rng.random() < 0.55:
                    for sx in (-1, 1):
                        box(M, "Glow", W(V((sx * 0.84 * wmax, sy * 0.15 * tt, z))), (1.0, 0.5, 4.0), rot=R)
    # fissures lumineuses (zigzags sur la lame)
    for _ in range(M.L(13, 5)):
        z0 = rng.uniform(80, 480)
        x = rng.uniform(-0.6, 0.6) * wmax
        sy = rng.choice((-1, 1))
        for s in range(rng.randint(4, 8)):
            nx = max(-0.65 * wmax, min(0.65 * wmax, x + rng.uniform(-9, 9)))
            nz = z0 + rng.uniform(7, 16) * rng.choice((1, 1, -1))
            if abs(nx) < 0.18 * wmax:
                nx = math.copysign(0.2 * wmax, nx or 1)
            a0, a1 = V((x, 0, z0)), V((nx, 0, nz))
            d = a1 - a0
            if d.length > 0.5:
                ang = math.atan2(d.x, d.z)
                box(M, "Glow", W((a0 + a1) / 2 + V((0, sy * (tt + 0.1), 0))), (1.0 * (1.2 - s * 0.1), 0.6, d.length + 0.4), rot=R @ Matrix.Rotation(-ang, 3, "Y"))
            x, z0 = nx, nz
    # --- garde : barre de pierre aux quillons relevés, filigrane d'or
    gz = ZB + 14
    WB("Stone", V((0, 0, gz)), (86, 52, 34), taper=(0.92, 0.92))
    for sgn in (-1, 1):
        for i in range(M.L(6, 3)):
            x = sgn * (60 + i * 26)
            WB("Stone", V((x, 0, gz + i * i * 1.6)), (30 - i * 2.2, 46 - i * 4.4, 30 - i * 3.2), roll=sgn * 0.12 * i * 0.2)
            if i < 5:
                WB("Accent", V((x, 0, gz + i * i * 1.6 + 15 - i * 1.6 + 0.4)), (22 - i * 2, 6, 1.2))
        WB("Stone", V((sgn * (60 + 6 * 26), 0, gz + 62)), (12, 22, 38), taper=(0.3, 0.4))
        WB("Accent", V((sgn * (60 + 6 * 26), 0, gz + 82)), (5, 8, 10), taper=(0.1, 0.1))
    for sgn in (-1, 1):
        WB("Stone", V((sgn * 30, sgn * 0, gz - 24)), (24, 30, 24), taper=(0.7, 0.8))
    WB("Accent", V((0, 0, gz + 17.5)), (64, 54, 2.0))
    WB("Accent", V((0, 27, gz)), (30, 2.0, 24))
    WB("Accent", V((0, -27, gz)), (30, 2.0, 24))
    if not lod:
        for sgn in (-1, 1):
            for k in range(7):
                WB("Glow", V((sgn * (60 + k * 26), 24 - k * 1.2, gz + k * k * 1.6 + 4)), (3.0, 0.9, 3.0 - k * 0.2))
                WB("Glow", V((sgn * (60 + k * 26), -(24 - k * 1.2), gz + k * k * 1.6 + 4)), (3.0, 0.9, 3.0 - k * 0.2))
    # --- plate-forme horizontale posée sur la garde (monde)
    gw = W(V((0, 0, gz + 16)))
    deck_z = gw.z + 12.0
    dx, dy = 250.0, 130.0
    # remplace le sol incliné de la garde par un plancher plat sur piliers
    box(M, "Stone", (gw.x, gw.y, deck_z), (dx, dy, 8))
    box(M, "Stone", (gw.x, gw.y, deck_z - 7), (dx - 20, dy - 14, 6), taper=(0.9, 0.9))
    for i in range(M.L(10, 4)):
        box(M, "Stone", (gw.x - dx / 2 + 12.5 + i * 25, gw.y + dy / 2 + 0.6, deck_z + 5), (22, 2.4, 3.5))
        box(M, "Stone", (gw.x - dx / 2 + 12.5 + i * 25, gw.y - dy / 2 - 0.6, deck_z + 5), (22, 2.4, 3.5))
    for sgn in (-1, 1):
        for j in range(3):
            box(M, "Stone", (gw.x + sgn * (dx / 2 + 0.6), gw.y - dy / 2 + 15 + j * 50, deck_z + 5), (2.4, 44, 3.5))
    for i in range(M.L(11, 5)):
        x = gw.x - dx / 2 + 6 + i * (dx - 12) / 10
        for sy in (-1, 1):
            box(M, "Stone", (x, gw.y + sy * (dy / 2 - 3), deck_z + 11), (4.2, 4.2, 18), taper=(0.8, 0.8))
            box(M, "Stone", (x, gw.y + sy * (dy / 2 - 3), deck_z + 21), (6.4, 6.4, 3.0))
    for sy in (-1, 1):
        box(M, "Stone", (gw.x, gw.y + sy * (dy / 2 - 3), deck_z + 23.6), (dx, 3.4, 3.0))
    for sgn in (-1, 1):
        box(M, "Stone", (gw.x + sgn * (dx / 2 - 3), gw.y, deck_z + 23.6), (3.4, dy, 3.0))
        box(M, "Stone", (gw.x + sgn * (dx / 2 - 3), gw.y, deck_z + 11), (4.2, dy - 8, 18), taper=(0.6, 1.0)) if False else None
    # supports en arbalétrier sous la plate-forme
    for sgn in (-1, 1):
        a = W(V((sgn * 88, 0, gz - 6)))
        b = V((gw.x + sgn * 80, gw.y, deck_z - 10))
        mid = (a + b) / 2
        dv = b - a
        ang = math.atan2(dv.x, dv.z)
        box(M, "Stone", mid, (14, 18, dv.length), rot=Matrix.Rotation(-ang, 3, "Y"))
    # brasiers sur la plate-forme
    for sx in (-1, 1):
        for sy in (-1, 1):
            p = V((gw.x + sx * (dx / 2 - 14), gw.y + sy * (dy / 2 - 14), deck_z + 4))
            box(M, "Stone", p + V((0, 0, 7)), (10, 10, 14), taper=(1.3, 1.3))
            box(M, "Glow", p + V((0, 0, 18)), (8.5, 8.5, 9), taper=(0.5, 0.5))
    # --- poignée enroulée, pommeau
    ZGR = ZG
    P_grip = [W(V((0, 0, z))) for z in (ZGR, (ZGR + ZH) / 2, ZH)]
    tube2(M, "Trim", P_grip, [10, 9.2, 10], sides=M.L(10, 6), cap1=True, cap0=True)
    nb = M.L(12, 4)
    for i in range(nb):
        z = ZGR + 6 + i * (ZH - ZGR - 12) / (nb - 1)
        tube2(M, "Accent" if i % 4 == 0 else "Stone", [W(V((0, 0, z))), W(V((0, 0, z + 5.0)))], [11.8, 11.8], sides=M.L(10, 6), cap0=True)
    WB("Stone", V((0, 0, ZH + 8)), (44, 44, 16), taper=(1.1, 1.1))
    WB("Accent", V((0, 0, ZH + 17)), (48, 48, 4))
    rock(M, "Stone", W(V((0, 0, ZP))), 37, squash=0.92, rough=0.1, sub=M.L(2, 1), sink=3.0)
    rock(M, "Glow", W(V((0, -30, ZP + 4))) , 11, squash=1.0, rough=0.05, sub=1, sink=3.0)
    WB("Accent", V((0, 0, ZP + 36)), (14, 14, 8), taper=(0.6, 0.6))
    WB("Accent", V((0, 0, ZP - 6)), (80, 4, 7), taper=(1, 1))
    WB("Accent", V((0, 0, ZP - 6)), (4, 80, 7), taper=(1, 1))

    # --- terre soulevée autour du point d'impact + fissures
    LIP, RD = 70.0, 360.0

    def hground(r, th):
        lip = 22 * math.exp(-((r - LIP) / 28) ** 2) * (0.7 + 0.5 * fbm(math.cos(th) * 2, math.sin(th) * 2, 0, sd))
        base = -0.5 + 5 * fbm(math.cos(th) * r / 70, math.sin(th) * r / 70, 0, sd + 3) * ss(30, 200, r)
        crater = -6 * math.exp(-(r / 40) ** 2)
        return lip + base + crater + 7 * math.exp(-((r - 150) / 26) ** 2) * fbm(th * 3, r / 50, 1.0, sd)

    def gpick(c, n, r, th):
        if r < 130 and fbm(c.x / 25, c.y / 25, 0, sd + 4) > -0.15:
            return "Rock"
        return "RockB" if fbm(c.x / 45, c.y / 45, 0, sd + 6) > -0.05 else "Rock"

    radii = [0, 22, 46, 62, 78, 96, 120, 150] + [150 + (RD - 150) * i / M.L(8, 4) for i in range(1, M.L(8, 4) + 1)]
    polar_terrain(M, radii, M.L(72, 28), hground, gpick)
    for k in range(M.L(14, 6)):
        th = TAU * k / M.L(14, 6) + rng.uniform(-0.1, 0.1)
        c = V((math.cos(th) * 84, math.sin(th) * 84, 14))
        out = V((math.cos(th), math.sin(th), 0))
        tl = out.cross(V((0, 0, 1)))
        sx, sy, sz = rng.uniform(22, 40), rng.uniform(18, 34), rng.uniform(8, 14)
        rot = rot_mat(th) @ Matrix.Rotation(rng.uniform(0.3, 0.7), 3, "Y") @ Matrix.Rotation(rng.uniform(-0.2, 0.2), 3, "X")
        box(M, "Rock", c, (sx, sy, sz), rot=rot)
        if not lod:
            box(M, "RockB", c + V((0, 0, sz * 0.5 + 0.2)) + out * 4, (sx * 0.7, sy * 0.6, 2.0), rot=rot)
    for _ in range(M.L(40, 6)):
        a = rng.uniform(0, TAU)
        r = rng.uniform(40, 130)
        rock(M, rng.choice(("Rock", "RockB")), (math.cos(a) * r, math.sin(a) * r, hground(r, a)), rng.uniform(3, 12), squash=0.8, rough=0.35, sub=0, sink=0.4)
    for k in range(M.L(10, 6)):
        th = TAU * k / 10 + rng.uniform(-0.2, 0.2)
        pts, wd = [], []
        a = th
        for s in range(M.L(14, 6) + 1):
            r = 36 + s * (240 / M.L(14, 6)) * rng.uniform(0.85, 1.1)
            a += rng.gauss(0, 0.05)
            pts.append(V((math.cos(a) * r, math.sin(a) * r, hground(r, a) + 0.9)))
            wd.append(max(0.8, 4.2 * (1 - s / (M.L(14, 6) + 1)) * rng.uniform(0.7, 1.2)))
        ribbon(M, "Glow", pts, wd)
    # --- ruines : colonnes, arcs, murs, escaliers, au pied de la lame
    def column(x, y, h, r=7.0, broken=True, fall=0.0):
        z0 = hground(math.hypot(x, y), math.atan2(y, x))
        pts = [V((x, y, z0 - 1)), V((x, y, z0 + h))]
        if fall:
            d = V((math.cos(fall), math.sin(fall), 0))
            pts = [V((x, y, z0 + r)), V((x, y, z0 + r)) + d * h]
        tube2(M, "Stone", pts, [r, r * 0.88], sides=M.L(10, 6), rough=0.07, lobes=M.L(10, 0) and 5, cap1=True, cap0=not fall)
        if not fall:
            box(M, "Stone", V((x, y, z0 + 2)), (r * 2.9, r * 2.9, 4))
            if not broken:
                box(M, "Stone", V((x, y, z0 + h + 2)), (r * 2.9, r * 2.9, 4))
            if broken and not lod:
                rock(M, "Stone", (x + rng.uniform(-r, r), y + rng.uniform(-r, r), z0 + h), r * 0.8, squash=0.7, rough=0.4, sub=0, sink=0.3)

    for k in range(M.L(26, 9)):
        a = rng.uniform(0, TAU)
        r = rng.uniform(150, 330)
        x, y = math.cos(a) * r, math.sin(a) * r
        column(x, y, rng.uniform(22, 96), r=rng.uniform(5.5, 9), broken=rng.random() < 0.8, fall=rng.uniform(0, TAU) if rng.random() < 0.2 else 0.0)
    for (ax, ay, yaw) in ((-210, 140, 0.4), (190, -220, 2.2), (-60, -260, 1.3)):
        z0 = hground(math.hypot(ax, ay), math.atan2(ay, ax))
        dvec = V((math.cos(yaw), math.sin(yaw), 0))
        for sgn in (-1, 1):
            p = V((ax, ay, 0)) + dvec * sgn * 26
            tube2(M, "Stone", [V((p.x, p.y, z0 - 1)), V((p.x, p.y, z0 + 64))], [8.4, 7.4], sides=M.L(10, 6), cap1=True, cap0=True)
            box(M, "Stone", V((p.x, p.y, z0 + 66)), (20, 20, 6))
        box(M, "Stone", V((ax, ay, z0 + 73)), (78, 17, 9), yaw=yaw + math.pi / 2 - math.pi / 2)
        if not lod:
            for kk in range(5):
                box(M, "Stone", V((ax, ay, z0 + 81)) + dvec * (-24 + kk * 12), (10.5, 15, 8.6 - abs(2 - kk) * 1.0), yaw=yaw)
            box(M, "Glow", V((ax, ay, z0 + 90)), (9, 4, 6), yaw=yaw)
    for (wx, wy, yaw) in ((120, 250, 0.2), (-280, -80, 1.6), (260, 40, 2.6), (-130, 290, 3.0), (0, -320, 0.0)):
        L = rng.uniform(50, 110)
        z0 = hground(math.hypot(wx, wy), math.atan2(wy, wx))
        for cidx in range(M.L(5, 2)):
            ln = L * (1 - cidx * 0.15) * rng.uniform(0.85, 1.0)
            box(M, "Stone", V((wx, wy, z0 + 3.2 + cidx * 6.4)), (ln, 8.0, 6.0), yaw=yaw + cidx * 0.02)
            if not lod:
                for q in range(int(ln // 14)):
                    off = -ln / 2 + 7 + q * 14
                    box(M, "Stone", V((wx + math.cos(yaw) * off, wy + math.sin(yaw) * off, z0 + 3.2 + cidx * 6.4)), (0.9, 8.4, 6.2), yaw=yaw + math.pi / 2 * 0)
    for _ in range(M.L(30, 4)):
        a = rng.uniform(0, TAU)
        r = rng.uniform(120, 340)
        rock(M, "Stone", (math.cos(a) * r, math.sin(a) * r, hground(r, a)), rng.uniform(3, 10), squash=0.6, rough=0.3, sub=0, sink=0.4)
    # éclats de lame plantés
    for k in range(M.L(6, 3)):
        a = rng.uniform(0, TAU)
        r = rng.uniform(90, 200)
        z0 = hground(r, a)
        base = V((math.cos(a) * r, math.sin(a) * r, z0 - 2))
        h = rng.uniform(26, 60)
        w = rng.uniform(8, 16)
        lean = V((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), 0))
        sdv = V((-math.sin(a), math.cos(a), 0))
        p0, p1 = base - sdv * w, base + sdv * w
        tip = base + V((0, 0, h)) + lean * h * 0.4
        mid0, mid1 = p0 + V((0, 0, h * 0.5)) + lean * h * 0.15, p1 + V((0, 0, h * 0.65)) + lean * h * 0.2
        face(M.P("Trim"), [p0, p1, mid1, tip, mid0], ref=base + V((0, 0, h * 0.3)) + lean * 20)
        face(M.P("Trim"), [p0, mid0, tip, mid1, p1], ref=base + V((0, 0, h * 0.3)) - lean * 20)
        if not lod:
            box(M, "Glow", (base + tip) / 2 + V((0, 0, 0)), (0.6, 0.6, h * 0.4), rot=Matrix.Rotation(0, 3, "Z"))
    return M


# ----------------------------------------------------------------------------------------------
# Export, vérification, rendu
# ----------------------------------------------------------------------------------------------

REGISTRY = [
    ("souche_noyee", build_souche, ["marais_tempere", "mangrove", "foret_champignons"],
     "Souche Noyée (Basses-Fanges) : souche colossale creuse (~200 studs), racines plongeant dans l'eau, porte et dock, "
     "escalier en colimaçon intérieur, passerelle et poutres, fenêtres à balcon, champignons en console et lanternes (Glow), mousse (Foliage_A/B)."),
    ("mont_ardent", build_mont, ["volcan_actif", "plaine_cendres", "champs_geothermiques"], ""),
    ("pic_sans_nom", build_pic, ["hauts_pics_enneiges", "glacier", "taiga"], ""),
    ("temple_colosse", build_temple, ["jungle", "foret_nuages", "bois_feerique"], ""),
    ("epee_du_titan", build_epee, ["terres_corrompues", "champ_bataille_ancien", "plateau_foudroye"], ""),
]
REGISTRY = [r for r in REGISTRY if r[1] is not None]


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


def export_model(name, fn, biomes, notes, lod_build=True):
    M = fn(False)
    parts = {k: p for k, p in M.parts.items() if not p.empty()}
    tri = {k: p.tris() for k, p in parts.items()}
    total = sum(tri.values())
    for k, v in tri.items():
        assert v <= PIECE_MAX, f"{name}/{k}: {v} triangles (> {PIECE_MAX})"
    assert len(parts) <= 6, f"{name}: {len(parts)} pièces {list(parts)}"
    size, mn, mx = extents(parts)
    colors = {k: list(p.rgb) for k, p in parts.items()}
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".glb")
    reset()
    instantiate(parts, name)
    export_glb(path)
    entry = {"nom": name, "fichier": name + ".glb", "lod_fichier": None, "triangles": {**tri, "total": total}, "taille": size,
             "couleurs_defaut": colors, "biomes": biomes, "notes": notes}
    if lod_build:
        L = fn(True)
        lparts = {k: p for k, p in L.parts.items() if not p.empty()}
        assert set(lparts) <= set(parts) | set(lparts), name
        lclone = clone_parts(lparts)
        ltotal = sum(p.tris() for p in lclone.values())
        reset()
        instantiate(lclone, name)
        if ltotal > LOD_TARGET * 1.25:
            decimate_scene(LOD_TARGET / ltotal)
        lpath = os.path.join(OUT, name + "_LOD1.glb")
        export_glb(lpath)
        entry["lod_fichier"] = name + "_LOD1.glb"
        entry["lod_avant_decimation"] = ltotal
    return entry


def verify(entry):
    """Relit les GLB : noms de pièces, triangles, cohérence avec ce qui a été construit."""
    tris, root = read_glb(os.path.join(OUT, entry["fichier"]))
    assert root == [entry["nom"]], (entry["nom"], root)
    for k, v in entry["triangles"].items():
        if k != "total":
            assert tris.get(k) == v, (entry["nom"], k, tris.get(k), v)
    if entry["lod_fichier"]:
        lt, lroot = read_glb(os.path.join(OUT, entry["lod_fichier"]))
        assert lroot == [entry["nom"]] and set(lt) <= set(tris), (entry["nom"], lt)
        entry["triangles_lod1"] = {**lt, "total": sum(lt.values())}
        assert entry["triangles_lod1"]["total"] <= 2600, entry["triangles_lod1"]


def glow_emission(objs, strength=3.0):
    for o in objs:
        if o.type == "MESH":
            for slot in o.material_slots:
                mat = slot.material
                if mat and mat.use_nodes and (o.name.startswith("Glow") or mat.name.startswith("Glow")):
                    b = mat.node_tree.nodes.get("Principled BSDF")
                    if b:
                        b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value
                        b.inputs["Emission Strength"].default_value = strength


def set_world_light(scene, ground_size, ground_rgb=(0.30, 0.34, 0.24), samples=20, res=(1600, 900), sun=3.2, bg=(0.5, 0.62, 0.82)):
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    b = world.node_tree.nodes["Background"]
    b.inputs["Color"].default_value = (*bg, 1)
    b.inputs["Strength"].default_value = 1.0
    scene.world = world
    s = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    s.data.energy = sun
    s.rotation_euler = (math.radians(48), 0, math.radians(30))
    scene.collection.objects.link(s)
    ground = bpy.data.meshes.new("sol")
    g = ground_size
    ground.from_pydata([(-g, -g, -0.05), (g, -g, -0.05), (g, g, -0.05), (-g, g, -0.05)], [], [(0, 1, 2, 3)])
    gm = bpy.data.materials.new("sol")
    gm.use_nodes = True
    gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*ground_rgb, 1)
    ground.materials.append(gm)
    scene.collection.objects.link(bpy.data.objects.new("sol", ground))


def bounds(objs):
    mn = V((1e9, 1e9, 1e9))
    mx = V((-1e9, -1e9, -1e9))
    for o in objs:
        if o.type == "MESH":
            for c in o.bound_box:
                w = o.matrix_world @ V(c)
                mn = V((min(mn.x, w.x), min(mn.y, w.y), min(mn.z, w.z)))
                mx = V((max(mx.x, w.x), max(mx.y, w.y), max(mx.z, w.z)))
    return mn, mx


def render_sheet(entries, path):
    reset()
    scene = bpy.context.scene
    cols = len(entries)
    rows = 2 if all(e["lod_fichier"] for e in entries) else 1
    cell = 12.0
    for r_ in range(rows):
        for idx, e in enumerate(entries):
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, e["fichier"] if r_ == 0 else e["lod_fichier"]))
            new = [o for o in bpy.data.objects if o not in before]
            bpy.context.view_layer.update()
            mn, mx = bounds(new)
            s = min(cell * 0.9 / max(mx.x - mn.x, mx.y - mn.y, 0.01), cell * 1.5 / max(mx.z - mn.z, 0.01))
            gx, gy = (idx - (cols - 1) / 2) * cell, (rows - 1 - r_) * cell * 1.0
            holder = bpy.data.objects.new("h", None)
            scene.collection.objects.link(holder)
            for o in new:
                if o.parent is None:
                    o.parent = holder
            holder.scale = (s, s, s)
            holder.location = (gx - s * (mn.x + mx.x) / 2, gy - s * (mn.y + mx.y) / 2, -s * mn.z)
            glow_emission(new)
            if r_ == 0:
                try:
                    txt = bpy.data.curves.new("t", "FONT")
                    txt.body = e["nom"] + (f"  {e['triangles']['total'] // 1000}k tri" if e["triangles"]["total"] > 1000 else "")
                    txt.size = 0.55
                    txt.align_x = "CENTER"
                    to = bpy.data.objects.new("t", txt)
                    to.location = (gx, gy - cell * 0.52, 0.05)
                    scene.collection.objects.link(to)
                    tm = bpy.data.materials.new("txt")
                    tm.diffuse_color = (0.02, 0.02, 0.02, 1)
                    txt.materials.append(tm)
                except Exception:  # noqa: BLE001
                    pass
    set_world_light(scene, 400, samples=6 if FAST else 24, res=(960, 540) if FAST else (1600, 900))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(cols * cell * 1.0, rows * cell * 1.78 * 1.02)
    cam.data.clip_end = 1000
    el = math.radians(28)
    target = V((0, (rows - 1) * cell / 2 - 1.0, 3.2))
    cam.location = target + V((0, -math.cos(el), math.sin(el))) * 200
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    os.makedirs(os.path.dirname(path), exist_ok=True)
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def render_view(spec, lod=False):
    """--view nom:azimut:élévation[:distance:tx:ty:tz] : rendu perspective de contrôle d'un GLB exporté."""
    f = spec.split(":")
    name = f[0]
    az = math.radians(float(f[1])) if len(f) > 1 else 0.0
    el = math.radians(float(f[2])) if len(f) > 2 else 20.0
    reset()
    scene = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, name + ("_LOD1" if lod else "") + ".glb"))
    objs = list(bpy.data.objects)
    bpy.context.view_layer.update()
    glow_emission(objs, 4.0)
    mn, mx = bounds(objs)
    ext = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z)
    dist = float(f[3]) if len(f) > 3 else ext * 1.5
    tgt = V((float(f[4]), float(f[5]), float(f[6]))) if len(f) > 6 else V(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, (mn.z + mx.z) / 2))
    set_world_light(scene, 6000, samples=14, res=(1280, 800), sun=3.4)
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.lens = 40
    cam.data.clip_end = 20000
    cam.data.clip_start = 0.5
    cam.location = tgt + V((math.sin(az) * math.cos(el), -math.cos(az) * math.cos(el), math.sin(el))) * dist
    cam.rotation_euler = (tgt - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    os.makedirs(VIEWDIR, exist_ok=True)
    out = os.path.join(VIEWDIR, f"view_{name}{'_lod' if lod else ''}_{int(math.degrees(az))}_{int(math.degrees(el))}.png")
    if "--cull" in ARGS:
        scene.render.engine = "BLENDER_WORKBENCH"
        scene.display.shading.light = "STUDIO"
        scene.display.shading.color_type = "MATERIAL"
        scene.display.shading.show_backface_culling = True
        for o in objs:
            if o.type == "MESH":
                for sl in o.material_slots:
                    if sl.material:
                        sl.material.use_backface_culling = True
        out = out.replace(".png", "_cull.png")
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("vue", out)


def main():
    t0 = time.time()
    if VIEW:
        for spec in VIEW.split(","):
            render_view(spec, lod="--lod" in ARGS)
        return
    entries = []
    for name, fn, biomes, notes in REGISTRY:
        if ONLY and name not in ONLY:
            continue
        t1 = time.time()
        e = export_model(name, fn, biomes, notes, lod_build=not FAST or "--lod" in ARGS)
        verify(e)
        entries.append(e)
        lod = e.get("triangles_lod1", {}).get("total", "-")
        print(f"{name:16s} {e['triangles']['total']:6d} tris  LOD1 {lod!s:>5} (brut {e.get('lod_avant_decimation', '-')})  taille {e['taille']}  "
              f"({time.time() - t1:.1f}s)  { {k: v for k, v in e['triangles'].items() if k != 'total'} }")
    mpath = os.path.join(OUT, "manifeste.json")
    data = {}
    if os.path.exists(mpath):
        with open(mpath, encoding="utf-8") as f:
            data = json.load(f)
    old = {m["nom"]: m for m in data.get("modeles", [])}
    for e in entries:
        if e["nom"] in old and not e["lod_fichier"] and old[e["nom"]].get("lod_fichier"):
            e["lod_fichier"] = old[e["nom"]]["lod_fichier"]
            e["triangles_lod1"] = old[e["nom"]].get("triangles_lod1")
        old[e["nom"]] = e
    order = [r[0] for r in REGISTRY]
    data = {"domaine": "reperes_b", "unite": "1 unité = 1 stud, origine au centre de la base (z = 0), Z haut dans Blender (GLB : Y haut)",
            "pieces": PIECES_DOC, "modeles": [old[n] for n in order if n in old]}
    with open(mpath, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    tot = [e["triangles"]["total"] for e in entries]
    print(f"== {len(entries)} modèles, triangles max {max(tot) if tot else 0}, {time.time() - t0:.0f}s")
    if not NO_RENDER and entries:
        allm = [m for m in data["modeles"] if m["lod_fichier"] or True]
        render_sheet(allm, PREVIEW)
        print("aperçu", PREVIEW, f"{time.time() - t0:.0f}s")


PIECES_DOC = {
    "Rock": "roche sombre (masse)", "RockB": "roche, variation de ton", "Snow": "neige, glace, cendre figée (grise pour le volcan)",
    "Stone": "maçonnerie taillée", "Wood": "charpente, planches, marches", "Trunk": "écorce, racines, lianes",
    "Foliage_A": "mousse, feuillage sombre", "Foliage_B": "feuillage clair", "Trim": "métal, ornements, cordages, toitures",
    "Glow": "lumière, runes, lave, aurore (Neon en jeu)", "Accent": "champignons, glace, or, eau sacrée selon le modèle (voir notes)",
}

if __name__ == "__main__":
    main()
