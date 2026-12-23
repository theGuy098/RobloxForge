"""Nature « premium » : arbres, buissons, rochers low poly peints (agent nature_premium). Blender 5.3 (bpy).

Usage (Git Bash, racine du dépôt) :
    bash tools/verrou_blender.sh "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --python art/blender/carte/nature_premium.py -- --pilot Arbre_chataignier_01
    ... -- --lot arbres_1 --only Arbre_noyer,Arbre_charme      (lot : GLB + planche + json)
    ... -- --all                                                (tous les lots)
Sorties : art/export/premium/nature_premium/<lot>.glb + <lot>.json ; art/preview/premium/nature_premium/<lot>.png

Principe : silhouette nette en masses facettées (octaèdre/icosaèdre subdivisés, sommets bruités, ombrage plat),
3 tons par feuillage peints dans la géométrie (Foliage_A sombre, Foliage_B moyen, Accent clair = faces
tournées vers le soleil), tronc lisse à empattement + racines + charpentières. Pièces nommées comme l'existant :
Trunk, Foliage_A, Foliage_B, Accent (arbres, buissons) ; Rock, RockB, Moss/Snow/Sand (rochers).
1 unité = 1 stud, pied en z=0 (racines à -0,4), Z haut. La taille cible vient des manifestes de art/export/carte.
"""
import glob
import json
import math
import os
import random
import re
import sys
import colorsys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
OUT = os.path.join(ROOT, "art", "export", "premium", "nature_premium")
PREV = os.path.join(ROOT, "art", "preview", "premium", "nature_premium")
SRC = os.path.join(ROOT, "art", "export", "carte")
TAU = math.tau
LDIR = Vector((0.40, -0.35, 0.85)).normalized()  # soleil « peint » (Blender, Z haut)
MAX_TREE, MIN_TREE = 700, 300
FOL = ("Foliage_A", "Foliage_B", "Accent")


# ---------------------------------------------------------------------------------------------- géométrie
class Mdl:
    def __init__(self, name):
        self.name = name
        self.t = {}

    def tri(self, role, a, b, c, ref=None):
        n = (b - a).cross(c - a)
        if n.length < 1e-7:
            return
        if ref is not None and n.dot((a + b + c) / 3 - ref) < 0:
            b, c = c, b
        if callable(role):
            role = role(((b - a).cross(c - a)).normalized(), (a.z + b.z + c.z) / 3)
        self.t.setdefault(role, []).append((a, b, c))

    def count(self):
        return sum(len(v) for v in self.t.values())

    def bbox(self):
        pts = [p for v in self.t.values() for tr in v for p in tr]
        lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
        hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
        return lo, hi

    def xform(self, fn):
        for r in self.t:
            self.t[r] = [tuple(fn(p) for p in tr) for tr in self.t[r]]


def _sub(v, f):
    cache, nv, nf = {}, list(v), []

    def mid(i, j):
        k = (min(i, j), max(i, j))
        if k not in cache:
            nv.append(((v[i] + v[j]) / 2).normalized())
            cache[k] = len(nv) - 1
        return cache[k]

    for a, b, c in f:
        ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
        nf += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
    return nv, nf


def _topo():
    t = (1 + 5 ** 0.5) / 2
    iv = [Vector(x).normalized() for x in [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t),
                                          (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]]
    jf = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
          (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    ov = [Vector(x) for x in [(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)]]
    of = [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)]
    d = {("ico", 0): (iv, jf), ("octa", 0): (ov, of)}
    d[("ico", 1)] = _sub(*d[("ico", 0)])
    d[("octa", 1)] = _sub(*d[("octa", 0)])
    return d


SPH = _topo()
KIND_TRIS = {("octa", 0): 8, ("ico", 0): 20, ("octa", 1): 32, ("ico", 1): 80}


def tone_fol(zlo, zhi, hi=0.74, lo=0.20, bias=0.0, roles=FOL):
    def f(n, z):
        d = n.dot(LDIR) + bias + 0.22 * ((z - zlo) / max(zhi - zlo, 1e-3) - 0.5)
        return roles[2] if d > hi else (roles[1] if d > lo else roles[0])
    return f


def blob(m, rng, c, rad, kind, lvl, jit, tone, yaw=0.0, tilt=(0.0, 0.0), zmin=None):
    v0, f0 = SPH[(kind, lvl)]
    rot = Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(tilt[0], 3, "X") @ Matrix.Rotation(tilt[1], 3, "Y")
    P = []
    for vv in v0:
        k = 1 + jit * (rng.random() * 2 - 1)
        p = rot @ Vector((vv.x * rad[0] * k, vv.y * rad[1] * k, vv.z * rad[2] * k)) + c
        if zmin is not None and p.z < zmin:
            p.z = zmin
        P.append(p)
    for a, b, d in f0:
        pa, pb, pc = P[a], P[b], P[d]
        n = (pb - pa).cross(pc - pa)
        if n.length < 1e-7:
            continue
        if n.dot((pa + pb + pc) / 3 - c) < 0:
            pb, pc = pc, pb
            n = -n
        m.tri(tone(n.normalized(), (pa.z + pb.z + pc.z) / 3), pa, pb, pc)


def tube(m, role, pts, radii, sides=6, squash=1.0, phase=0.0, twist=0.35, cap_end=True, cap_start=False, flute=0.0):
    n = len(pts)
    rings = []
    for i in range(n):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = Vector((1, 0, 0)) if abs(d.x) < 0.9 else Vector((0, 1, 0))
        u = d.cross(a).normalized()
        w = d.cross(u) * squash
        ph = phase + i * twist
        rings.append([pts[i] + (u * math.cos(ph + TAU * k / sides) + w * math.sin(ph + TAU * k / sides)) * radii[i] * (1 - flute * (k % 2)) for k in range(sides)])
    for i in range(n - 1):
        ref = (pts[i] + pts[i + 1]) / 2
        for k in range(sides):
            k2 = (k + 1) % sides
            a, b, c, d = rings[i][k], rings[i][k2], rings[i + 1][k2], rings[i + 1][k]
            m.tri(role, a, b, c, ref)
            m.tri(role, a, c, d, ref)
    if cap_end and radii[-1] > 0.02:
        for k in range(sides):
            m.tri(role, rings[-1][k], rings[-1][(k + 1) % sides], pts[-1], pts[-2])
    if cap_start:
        for k in range(sides):
            m.tri(role, rings[0][k], rings[0][(k + 1) % sides], pts[0], pts[1])
    return rings


def curve(p0, p1, bend, n):
    return [p0.lerp(p1, i / (n - 1)) + bend * math.sin(math.pi * i / (n - 1)) for i in range(n)]


# ---------------------------------------------------------------------------------------------- arbres
def trunk_build(m, rng, h, r0, rtop, lean, flare, nroot, sides=6, bend=0.6, ang0=None, rings=5, roles="Trunk", root_reach=1.9):
    ang = rng.random() * TAU if ang0 is None else ang0
    la = Vector((math.cos(ang), math.sin(ang), 0)) * lean * h
    pts, rad = [], []
    for i in range(rings):
        t = i / (rings - 1)
        z = -0.4 + (h + 0.4) * t
        off = la * t * t + Vector((math.cos(ang + 1.6), math.sin(ang + 1.6), 0)) * bend * math.sin(t * math.pi * 1.4)
        pts.append(Vector((off.x, off.y, z)))
        fl = 1 + (flare - 1) * max(0.0, 1 - t * 4.0) ** 2.2
        rad.append((r0 + (rtop - r0) * t ** 0.85) * fl)
    tube(m, roles, pts, rad, sides, phase=ang, twist=0.28, cap_end=False)
    for k in range(nroot):
        a = ang + TAU * (k + rng.random() * 0.5) / nroot
        d = Vector((math.cos(a), math.sin(a), 0))
        p0 = pts[0] * 0 + d * r0 * 0.5 + Vector((0, 0, 1.6 + rng.random() * 0.9))
        p1 = d * (r0 * root_reach) + Vector((0, 0, -0.45))
        tube(m, roles, [p0, (p0 + p1) / 2 + Vector((0, 0, 0.25)), p1], [r0 * 0.5, r0 * 0.36, r0 * 0.12], 4, twist=0.5)
    return pts, rad


def limb(m, rng, pts, rad, tz, target, sides=5, roles="Trunk"):
    """Charpentière : du tronc (hauteur tz) vers `target`."""
    z = pts[0].z
    idx = min(range(len(pts)), key=lambda i: abs(pts[i].z - tz))
    p0 = pts[idx].copy()
    p0.z = tz
    r0 = max(rad[idx] * 0.78, 0.3)
    p2 = p0.lerp(target, 0.88)
    mid = p0.lerp(p2, 0.5) + Vector((0, 0, 0.5 + 0.12 * (p2 - p0).length))
    tube(m, roles, [p0, mid, p2], [r0, r0 * 0.66, r0 * 0.3], sides, twist=0.4)


def choose_detail(descs, budget_lo, budget_hi, fixed):
    """descs : liste de dicts {prio, big}. Retourne (kind, lvl) par clump ; ajuste au budget."""
    lad = [("octa", 0), ("ico", 0), ("octa", 1), ("ico", 1)]
    lv = [2 if d.get("big") is not True else 2 for d in descs]
    for i, d in enumerate(descs):
        lv[i] = 0 if d.get("core") else 2
    tot = lambda: fixed + sum(KIND_TRIS[lad[x]] for x in lv)
    order = sorted(range(len(descs)), key=lambda i: -descs[i]["prio"])
    guard = 0
    while tot() > budget_hi and guard < 200:
        guard += 1
        i = next((j for j in reversed(order) if lv[j] > 0 and not descs[j].get("core")), None)
        if i is None:
            break
        if lv[i] > 1 and sum(1 for x in lv if x == lv[i]) > 0:
            lv[i] -= 1
        else:
            lv[i] = 0
    while tot() < budget_lo:
        i = next((j for j in order if lv[j] < 3 and not descs[j].get("core")), None)
        if i is None or tot() + 48 > budget_hi:
            break
        lv[i] = 3
        if tot() > budget_hi:
            lv[i] = 2
            break
    return [lad[x] for x in lv]


def crown_dome(m, rng, H, W, th, shape, tr, style_args, tone_zr):
    zb = H * th
    Hc = H - zb
    zc = zb + Hc * 0.5
    R = W / 2
    descs = []

    def add(az, dist, zf, rr, rz, prio, core=False, tilt=0.0):
        descs.append(dict(az=az, dist=dist, zf=zf, rr=rr, rz=rz, prio=prio, core=core, tilt=tilt))

    az0 = rng.random() * TAU
    if shape in ("round", "oval", "wide"):
        zs = {"round": (0.84, 0.68, 0.46, 0.22), "oval": (0.88, 0.70, 0.48, 0.24), "wide": (0.78, 0.60, 0.40, 0.20)}[shape]
        rrk = {"round": 0.235, "oval": 0.20, "wide": 0.26}[shape]
        ds = {"round": (0.46, 0.66, 0.56), "oval": (0.40, 0.52, 0.44), "wide": (0.52, 0.80, 0.70)}[shape]
        add(az0, 0.05, zs[0], rrk * 1.0, 0.30, 10)
        for k in range(4):
            add(az0 + TAU * k / 4 + rng.random() * 0.5, ds[0], zs[1], rrk * 0.95, 0.27, 7)
        for k in range(4):
            add(az0 + 0.7 + TAU * k / 4 + rng.random() * 0.5, ds[1], zs[2], rrk * 0.98, 0.26, 6)
        for k in range(3):
            add(az0 + 1.9 + TAU * k / 3 + rng.random() * 0.4, ds[2], zs[3], rrk * 0.85, 0.22, 4)
        add(0, 0.0, 0.5, 0.30, 0.34, 99, core=True)
    elif shape == "vase":
        add(az0, 0.10, 0.88, 0.24, 0.26, 10)
        for k in range(5):
            add(az0 + TAU * k / 5 + rng.random() * 0.4, 0.62, 0.70 + rng.random() * 0.1, 0.25, 0.26, 8)
        for k in range(4):
            add(az0 + 0.6 + TAU * k / 4 + rng.random() * 0.4, 0.82, 0.38, 0.24, 0.22, 5)
        for k in range(3):
            add(az0 + 1.6 + TAU * k / 3, 0.40, 0.55, 0.22, 0.26, 4)
        add(0, 0.0, 0.45, 0.22, 0.30, 99, core=True)
    kinds = choose_detail(descs, 300, 610, style_args["fixed"] + 40)
    jit = style_args.get("jit", 0.20)
    for d, (kd, lv) in zip(descs, kinds):
        c = Vector((math.cos(d["az"]) * d["dist"] * R * 0.85, math.sin(d["az"]) * d["dist"] * R * 0.85, zb + Hc * d["zf"]))
        rr = d["rr"] * W * (0.92 + 0.16 * rng.random())
        rad = (rr * (0.85 + 0.35 * rng.random()), rr * (0.85 + 0.35 * rng.random()), max(d["rz"] * Hc * 0.95, rr * 0.42))
        bias = 0.10 * (d["zf"] - 0.5) if not d["core"] else -0.3
        blob(m, rng, c, rad, kd, lv, jit, tone_fol(zb, H, bias=bias), yaw=rng.random() * TAU)
    for k in range(4):
        a = az0 + TAU * (k + rng.random() * 0.6) / 4
        zf = 0.40 + 0.40 * rng.random()
        c = Vector((math.cos(a) * R * 0.66, math.sin(a) * R * 0.66, zb + Hc * zf))
        rr = W * 0.11
        blob(m, rng, c, (rr * 1.2, rr, rr * 0.9), "octa", 0, 0.30, tone_fol(zb, H), yaw=rng.random() * TAU)
    return descs, zb, Hc


def crown_plates(m, rng, H, W, th, nplates, tone_zr, fixed, flatness=0.16, spread=0.0, jit=0.22):
    zb = H * th
    Hc = H - zb
    plates = []
    for i in range(nplates):
        t = i / max(nplates - 1, 1)
        z = zb + Hc * (0.10 + 0.74 * t)
        rr = W * 0.5 * (0.96 - 0.55 * t) * (0.9 + 0.2 * rng.random())
        off = Vector((rng.random() - 0.5, rng.random() - 0.5, 0)) * W * spread
        plates.append((Vector((off.x, off.y, z)), rr))
    return plates


def build_tree(nm, H, W, sp, rng):
    """Retourne Mdl. H = hauteur totale cible, W = diamètre moyen de couronne."""
    m = Mdl(nm)
    style = sp["style"]
    tr = sp.get("tr", 0.045) * W * 1.2
    th = sp.get("th", 0.3)
    lean = sp.get("lean", 0.04) * (0.5 + rng.random())
    if style == "dome":
        pts_h = H * th + (H - H * th) * 0.5
        multi = sp.get("stems", 0)
        if multi:
            base = Mdl("tmp")
            descs_dummy = None
            pts, rad = trunk_build(m, rng, H * th * 0.8, tr * 0.9, tr * 0.55, lean, 1.4, 3, sides=5, rings=3)
            ang = rng.random() * TAU
            for k in range(multi):
                a = ang + TAU * k / multi
                d = Vector((math.cos(a), math.sin(a), 0))
                p0 = Vector((0, 0, H * th * 0.35))
                p1 = d * (W * 0.20) + Vector((0, 0, H * th * 0.95))
                p2 = d * (W * 0.26) + Vector((0, 0, H * 0.62))
                tube(m, "Trunk", [p0, p1, p2], [tr * 0.52, tr * 0.38, tr * 0.2], 5, twist=0.5)
            fixed = m.count()
        else:
            pts, rad = trunk_build(m, rng, pts_h, tr, tr * 0.55, lean, sp.get("flare", 2.0), sp.get("nroot", 4), sides=sp.get("sides", 6),
                                   rings=5, root_reach=sp.get("rr", 2.1), bend=sp.get("bend", 1.1))
            fixed = m.count() + sp.get("limbs", 3) * 25
        descs, zb, Hc = crown_dome(m, rng, H, W, th, sp["shape"], tr, dict(fixed=fixed, jit=sp.get("jit", 0.2)), None)
        if not multi:
            lows = [d for d in descs if not d["core"] and d["zf"] < 0.5]
            rng.shuffle(lows)
            R = W / 2
            for d in lows[: sp.get("limbs", 3)]:
                tgt = Vector((math.cos(d["az"]) * d["dist"] * R * 0.85, math.sin(d["az"]) * d["dist"] * R * 0.85, zb + Hc * d["zf"]))
                limb(m, rng, pts, rad, zb * (0.82 + 0.2 * rng.random()), tgt)
    elif style == "plates":
        n = sp.get("n", 3)
        pts, rad = trunk_build(m, rng, H * 0.82, tr, tr * 0.5, lean, sp.get("flare", 1.5), 4, sides=6, rings=6, bend=sp.get("bend", 1.2))
        plates = crown_plates(m, rng, H, W, th, n, None, 0, spread=sp.get("spread", 0.12))
        zb = H * th
        for i, (c, rr) in enumerate(plates):
            thick = H * sp.get("thick", 0.07)
            tn = tone_fol(zb, H, bias=0.12 * i / max(n - 1, 1))
            blob(m, rng, c, (rr, rr * (0.85 + 0.2 * rng.random()), thick), "ico", 1, 0.2, tn, yaw=rng.random() * TAU)
            for k in range(2 if n <= 3 else 1):
                a = rng.random() * TAU
                cc = c + Vector((math.cos(a) * rr * 0.55, math.sin(a) * rr * 0.55, thick * 0.6))
                blob(m, rng, cc, (rr * 0.42, rr * 0.42, thick * 0.9), "octa", 1, 0.2, tn, yaw=rng.random() * TAU)
            if i < n - 1 or True:
                tgt = Vector((c.x * 0.8, c.y * 0.8, c.z - thick * 0.3))
                limb(m, rng, pts, rad, max(c.z - H * 0.14, zb * 0.9), tgt, sides=4)
    elif style == "cone":
        T = sp.get("tiers", 7)
        z0 = H * th
        pts, rad = trunk_build(m, rng, H * 0.84, tr, tr * 0.25, lean, 1.5, 4, sides=6, rings=5, bend=sp.get("bend", 0.3))
        asym = sp.get("asym", 0.0)
        ang_w = rng.random() * TAU
        for i in range(T):
            t = i / (T - 1)
            R = W / 2 * (1 - t) ** 0.85 * (0.96 + 0.1 * rng.random()) + 0.35
            th_i = (H - z0) / T * sp.get("tall", 1.75)
            zc = z0 + (H - z0 - th_i * 0.6) * t
            ph = rng.random() * TAU
            nn = sp.get("n", 7)
            ctr = Vector((math.cos(ang_w) * asym * R * 0.4, math.sin(ang_w) * asym * R * 0.4, 0)) * (0.3 + t)
            ring = []
            for k in range(2 * nn):
                a = ph + TAU * k / (2 * nn)
                rr = R * (1.0 if k % 2 == 0 else 0.72) * (0.92 + 0.16 * rng.random())
                ring.append(Vector((math.cos(a) * rr, math.sin(a) * rr, zc - (th_i * 0.10 if k % 2 == 0 else 0))) + ctr)
            apex = Vector((ctr.x, ctr.y, zc + th_i))
            cen = Vector((ctr.x, ctr.y, zc + th_i * 0.16))
            tn = tone_fol(z0, H, bias=0.1 * t, hi=0.82, lo=0.25)
            for k in range(2 * nn):
                a, b = ring[k], ring[(k + 1) % (2 * nn)]
                n_ = (b - a).cross(apex - a)
                if n_.dot((a + b + apex) / 3 - Vector((ctr.x, ctr.y, zc))) < 0:
                    b, a = a, b
                    n_ = (b - a).cross(apex - a)
                m.tri(tn(n_.normalized(), (a.z + b.z + apex.z) / 3), a, b, apex)
                m.tri("Foliage_A", a, b, cen, Vector((ctr.x, ctr.y, zc + th_i)))
    elif style == "mop":
        pts, rad = trunk_build(m, rng, H * th, tr, tr * 0.85, lean, 1.7, 5, sides=7, rings=4, bend=0.5)
        zb = H * th
        Hc = H - zb
        tn = tone_fol(zb, H, bias=0.1)
        blob(m, rng, Vector((0, 0, zb + Hc * 0.06)), (W * 0.30, W * 0.30, Hc * 0.14), "ico", 1, 0.18, tn, yaw=rng.random() * TAU)
        blob(m, rng, Vector((0, 0, zb + Hc * 0.42)), (W * 0.12, W * 0.12, Hc * 0.22), "octa", 0, 0.2, tone_fol(zb, H, bias=0.1))
        for k in range(9):
            a = TAU * k / 9 + rng.random() * 0.4
            d = Vector((math.cos(a), math.sin(a), 0))
            r1 = W * 0.10
            phi = 0.35 + 0.45 * rng.random()
            p0 = Vector((d.x * r1, d.y * r1, zb + Hc * 0.08))
            p3 = p0 + Vector((d.x * math.sin(phi), d.y * math.sin(phi), math.cos(phi))) * Hc * 0.62
            sh = curve(p0, p3, Vector((0, 0, 0)), 3)
            tube(m, "Trunk" if k % 3 == 0 else "Foliage_A", sh, [W * 0.03, W * 0.026, W * 0.014], 4, twist=0.4)
            blob(m, rng, p0.lerp(p3, 0.62), (W * 0.15, W * 0.15, Hc * 0.27), "octa", 1, 0.25, tone_fol(zb, H, bias=0.02), yaw=a, tilt=(0, phi))
    return m


# ---------------------------------------------------------------------------------------------- espèces
TREE_SP = {
    "noyer": dict(style="dome", shape="round", th=0.28, tr=0.050, limbs=3, flare=1.8, jit=0.2),
    "marronnier": dict(style="dome", shape="round", th=0.28, tr=0.040, limbs=3),
    "chataignier": dict(style="dome", shape="wide", th=0.36, tr=0.066, limbs=3, flare=2.0, sides=7),
    "charme": dict(style="dome", shape="oval", th=0.26, tr=0.050, limbs=3, sides=7),
    "frene": dict(style="dome", shape="oval", th=0.40, tr=0.044, limbs=2),
    "orme": dict(style="dome", shape="vase", th=0.38, tr=0.045, limbs=3),
    "aulne": dict(style="dome", shape="oval", th=0.30, tr=0.045, limbs=2),
    "erable_lobes": dict(style="dome", shape="round", th=0.30, tr=0.045, limbs=3, jit=0.24),
    "noisetier_arbre": dict(style="dome", shape="vase", th=0.30, tr=0.045, stems=4),
    "if_millenaire": dict(style="dome", shape="wide", th=0.10, tr=0.10, limbs=2, sides=8, flare=1.6, nroot=5, jit=0.16),
    "saule_tetard": dict(style="mop", th=0.34, tr=0.085),
    "pin_noir_v2": dict(style="plates", th=0.52, tr=0.040, n=3, thick=0.07, spread=0.16),
    "pin_noir": dict(style="plates", th=0.50, tr=0.040, n=3, thick=0.08, spread=0.2, bend=1.6),
    "cedre_etage": dict(style="plates", th=0.30, tr=0.040, n=4, thick=0.06, spread=0.05),
    "pin_cembro": dict(style="cone", th=0.12, tr=0.045, tiers=8, n=7, tall=1.8),
    "epicea_tempete_v2": dict(style="cone", th=0.10, tr=0.040, tiers=9, n=7, tall=1.7, asym=1.2, bend=0.6),
}


def hsv_adj(rgb, ds=1.0, vmin=0.0, dv=0.0, dh=0.0, vmax=1.0):
    h, s, v = colorsys.rgb_to_hsv(*(c / 255 for c in rgb))
    h = (h + dh) % 1
    s = min(0.92, s * ds)
    v = min(vmax, max(vmin, v + dv))
    return [round(c * 255) for c in colorsys.hsv_to_rgb(h, s, v)]


def tree_palette(old, conif=False):
    vm = 0.60 if conif else 0.70

    def g(c):  # conifères : on ramène le vert-bleu (cyan) vers un vert sapin
        if not conif:
            return c
        h, s_, v = colorsys.rgb_to_hsv(*(x / 255 for x in c))
        return [round(x * 255) for x in colorsys.hsv_to_rgb(min(h, 0.37), s_, v)]

    A = hsv_adj(g(old["Foliage_A"]), 1.25 if conif else 1.10, 0.38, vmax=0.5)
    B = hsv_adj(g(old["Foliage_B"]), 1.30 if conif else 1.05, 0.46, vmax=vm)
    ac = hsv_adj(g(old["Foliage_B"]), 0.80 if conif else 0.72, 0.0, 0.14 if conif else 0.10, -0.02, vmax=0.78 if conif else 0.84)
    tk = hsv_adj(old["Trunk"], 1.05, 0.40)
    return {"Trunk": tk, "Foliage_A": A, "Foliage_B": B, "Accent": ac}


# --- buissons
BUSH_SP = {
    "eglantier": dict(kind="arch", flower=True), "bruyere": dict(kind="low", flower=True), "the": dict(kind="mound", flower=True),
    "myrtilles": dict(kind="low", flower=True), "troene": dict(kind="mound", flower=True), "laurier": dict(kind="mound", flower=True),
    "rhododendron": dict(kind="mound", flower=True), "buisson_ardent": dict(kind="arch", flower=True), "houx": dict(kind="spiky", flower=True),
    "rosier_sauvage": dict(kind="arch", flower=True), "framboisier": dict(kind="arch", flower=True, upright=True),
    "noisetier": dict(kind="mound", flower=True, stem=True), "genet": dict(kind="arch", flower=True, upright=True),
    "buis": dict(kind="low", flower=False), "aubepine": dict(kind="mound", flower=True, stem=True), "lilas": dict(kind="mound", flower=True, stem=True),
}


def tetra(m, rng, p, s, role="Accent"):
    d = [Vector((1, 1, 1)), Vector((1, -1, -1)), Vector((-1, 1, -1)), Vector((-1, -1, 1))]
    v = [p + x.normalized() * s for x in d]
    for a, b, c in [(0, 1, 2), (0, 3, 1), (0, 2, 3), (1, 3, 2)]:
        m.tri(role, v[a], v[b], v[c], p)


def surface_pts(m, rng, n, roles=("Foliage_B", "Accent")):
    tr = [t for r in roles for t in m.t.get(r, [])]
    out = []
    for _ in range(n):
        if not tr:
            break
        a, b, c = rng.choice(tr)
        nrm = (b - a).cross(c - a).normalized()
        out.append(((a + b + c) / 3, nrm))
    return out


def build_bush(nm, X, Z, H, sp, rng):
    m = Mdl(nm)
    k = sp["kind"]
    flower = sp.get("flower")
    R = max(X, Z) / 2
    if k in ("mound", "spiky", "low"):
        stem_h = H * 0.18 if sp.get("stem") else 0
        if stem_h:
            tube(m, "Trunk", [Vector((0, 0, -0.3)), Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), stem_h * 0.5)),
                              Vector((rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), stem_h * 1.05))], [R * 0.13, R * 0.10, R * 0.06], 5, twist=0.4)
        hb = H - stem_h
        low = k == "low"
        tn = tone_fol(0, H, hi=0.50, lo=0.0, roles=("Foliage_A", "Foliage_B", "Foliage_B") if flower else FOL)
        base_kind, base_lv = ("ico", 1)
        blob(m, rng, Vector((0, 0, stem_h + hb * 0.45)), (X * 0.46, Z * 0.46, hb * (0.40 if low else 0.50)), base_kind, base_lv, 0.20 if k != "spiky" else 0.34, tn,
             yaw=rng.random() * TAU, zmin=-0.2 if not stem_h else None)
        nsat = 3
        for i in range(nsat):
            a = rng.random() * TAU + i * TAU / nsat
            c = Vector((math.cos(a) * X * 0.30, math.sin(a) * Z * 0.30, stem_h + hb * (0.30 + 0.30 * rng.random())))
            blob(m, rng, c, (X * 0.27, Z * 0.27, hb * 0.30), "octa", 1 if i < 2 else 0, 0.26 if k != "spiky" else 0.38, tn, yaw=rng.random() * TAU, zmin=-0.2 if not stem_h else None)
    else:  # arch : cannes arquées
        n = 4
        up = sp.get("upright")
        tn = tone_fol(0, H, hi=0.50, lo=0.0, roles=("Foliage_A", "Foliage_B", "Foliage_B"))
        for i in range(int(n)):
            a = TAU * i / n + rng.random() * 0.6
            d = Vector((math.cos(a), math.sin(a), 0))
            reach = R * (0.35 if up else 0.7) * (0.8 + 0.4 * rng.random())
            top = Vector((d.x * reach, d.y * reach, H * (0.92 if up else 0.78) * (0.8 + 0.25 * rng.random())))
            p0 = Vector((d.x * R * 0.08, d.y * R * 0.08, -0.25))
            pts = curve(p0, top, Vector((d.x * R * 0.18, d.y * R * 0.18, H * 0.18)), 4)
            tube(m, "Trunk", pts, [R * 0.05, R * 0.04, R * 0.03, R * 0.015], 3, twist=0.6, cap_end=False)
            blob(m, rng, pts[3], (R * 0.34, R * 0.34, R * 0.28 if not up else R * 0.34), "ico", 0, 0.26, tn, yaw=rng.random() * TAU)
            if i % 2 == 0:
                blob(m, rng, pts[2], (R * 0.22, R * 0.22, R * 0.2), "octa", 0, 0.28, tn, yaw=rng.random() * TAU)
        blob(m, rng, Vector((0, 0, H * 0.28)), (R * 0.34, R * 0.34, H * 0.22), "octa", 0, 0.25, tn)
    if flower:
        for p, nrm in surface_pts(m, rng, 6, ("Foliage_B",)):
            tetra(m, rng, p + nrm * 0.10, max(R * 0.11, 0.13))
    return m


# --- rochers
def rock_tone(cap):
    def f(n, z):
        if n.z > 0.64:
            return cap or "Rock"
        return "Rock" if n.dot(LDIR) > 0.18 else "RockB"
    return f


def build_rock(nm, X, Z, H, cap, rng):
    m = Mdl(nm)
    tn = rock_tone(cap)
    name = nm
    if name.startswith("menhir"):
        tilt = 0.20 if "incline" in name else 0.04
        a = rng.random() * TAU
        d = Vector((math.cos(a), math.sin(a), 0))
        pts = [Vector((0, 0, -0.4)), d * H * tilt * 0.25 + Vector((0, 0, H * 0.33)), d * H * tilt * 0.6 + Vector((0, 0, H * 0.66)),
               d * H * tilt + Vector((0, 0, H * 0.95))]
        rad = [X * 0.52, X * 0.50, X * 0.42, X * 0.30]
        rings = tube(m, "Rock", pts, rad, 6, squash=0.62, phase=a, twist=0.5, cap_end=False)
        top = rings[-1]
        apex = pts[-1] + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), H * 0.07))
        for i in range(6):
            p, q = top[i], top[(i + 1) % 6]
            nrm = (q - p).cross(apex - p)
            if nrm.dot((p + q + apex) / 3 - pts[-2]) < 0:
                p, q = q, p
                nrm = -nrm
            m.tri(cap or "Rock", p, q, apex)
        # retoner les faces : bas sombre, flancs éclairés
        m.t["RockB"] = [t for t in m.t.pop("Rock", [])]
        keep, dark = [], []
        for t in m.t["RockB"]:
            nrm = (t[1] - t[0]).cross(t[2] - t[0]).normalized()
            (keep if nrm.dot(LDIR) > 0.12 else dark).append(t)
        m.t["Rock"], m.t["RockB"] = keep, dark
        if "incline" in name:
            for i in range(3):
                aa = rng.random() * TAU
                blob(m, rng, Vector((math.cos(aa) * X * 0.9, math.sin(aa) * X * 0.9, 0.3)), (X * 0.22, X * 0.2, X * 0.18), "ico", 0, 0.3, tn, zmin=-0.1)
        else:
            blob(m, rng, Vector((X * 0.5, -X * 0.3, 0.3)), (X * 0.3, X * 0.25, X * 0.22), "ico", 0, 0.3, tn, zmin=-0.1)
        return m
    if name.startswith("dalles"):
        z = 0.0
        for i, s in enumerate((1.0, 0.72, 0.46)):
            th_ = H * (0.30 if i < 2 else 0.26)
            sx, sz = X * 0.5 * s, Z * 0.5 * s * (0.9 + 0.2 * rng.random())
            off = Vector((rng.uniform(-1, 1) * X * 0.05, rng.uniform(-1, 1) * Z * 0.05, 0))
            ph = rng.random() * TAU
            top = [Vector((math.cos(ph + TAU * k / 7) * sx * rng.uniform(0.82, 1.0), math.sin(ph + TAU * k / 7) * sz * rng.uniform(0.82, 1.0), z + th_ + rng.uniform(-0.15, 0.15))) + off for k in range(7)]
            bot = [Vector((p.x * 1.05, p.y * 1.05, z)) for p in top]
            ctr = Vector((off.x, off.y, z + th_ + 0.1))
            for k in range(7):
                k2 = (k + 1) % 7
                m.tri("Rock" if k % 2 else "RockB", bot[k], bot[k2], top[k2], ctr * 0 + Vector((off.x, off.y, z + th_ / 2)))
                m.tri("Rock" if k % 2 else "RockB", bot[k], top[k2], top[k], Vector((off.x, off.y, z + th_ / 2)))
                m.tri(cap or "Rock", top[k], top[k2], ctr, ctr - Vector((0, 0, 3)))
            z += th_ * 0.92
        return m
    if name.startswith("eboulis"):
        big = 2
        for i in range(6):
            t = i / 6
            a = rng.random() * TAU
            dist = (0.1 + 0.8 * rng.random()) ** 0.8
            c = Vector((math.cos(a) * X * 0.42 * dist, math.sin(a) * Z * 0.42 * dist, 0))
            s = (0.34 if i < big else 0.2 + 0.1 * rng.random()) * min(X, Z)
            hh = H * (0.8 if i < big else 0.45 + 0.2 * rng.random())
            blob(m, rng, c + Vector((0, 0, hh * 0.35)), (s, s * 0.9, hh * 0.6), "ico", 1 if i < big else 0, 0.26, tn, yaw=rng.random() * TAU, zmin=-0.15)
        return m
    # rocher_gros / moyen / petit
    small = name.startswith("rocher_petit")
    hh = H
    blob(m, rng, Vector((0, 0, hh * 0.36)), (X * 0.46, Z * 0.46, hh * 0.64), "ico", 1, 0.30, tn, yaw=rng.random() * TAU, zmin=-0.12)
    ns = 1 if small else 2
    for i in range(ns):
        a = rng.random() * TAU + i * 2.4
        c = Vector((math.cos(a) * X * 0.36, math.sin(a) * Z * 0.36, hh * 0.15))
        blob(m, rng, c, (X * 0.22, Z * 0.22, hh * 0.30), "octa" if not small else "ico", 1 if not small else 0, 0.28, tn, yaw=rng.random() * TAU, zmin=-0.12)
    if not small:
        for i in range(2):
            a = rng.random() * TAU
            blob(m, rng, Vector((math.cos(a) * X * 0.55, math.sin(a) * Z * 0.55, 0.2)), (X * 0.08, X * 0.07, X * 0.06), "ico", 0, 0.3, tn, zmin=-0.1)
    return m


# ---------------------------------------------------------------------------------------------- tâches
def load_manifests():
    d = {}
    for f in glob.glob(os.path.join(SRC, "*", "manifeste.json")):
        for mo in json.load(open(f, encoding="utf-8"))["modeles"]:
            d[mo["nom"]] = mo
    return d


MAN = None
REP_SCALE = {"colonnade_ruinee": 0.217, "arc_brise": 0.276, "rempart_tour": 0.81, "statue_sans_tete": 0.096, "chariot_renverse": 0.28, "cairn_tombe_epee": 0.147}
REPERES = {"colonnade_ruinee", "arc_brise", "rempart_tour", "statue_sans_tete", "chariot_renverse", "cairn_tombe_epee"}


def species_of(nom):
    for key in sorted(TREE_SP, key=len, reverse=True):
        if nom.startswith("Arbre_" + key + "_") and re.fullmatch(r"\d+", nom[len("Arbre_" + key + "_"):]):
            return "tree", key
    m = re.fullmatch(r"(?:BuissonC|Buisson)_(.+)_\d+", nom)
    if m and m.group(1) in BUSH_SP:
        return "bush", m.group(1)
    if re.match(r"(rocher_|menhir_|eboulis_|dalles_)", nom):
        return "rock", nom
    if nom in REPERES:
        return "repere", nom
    return None, None


def fit(m, tx, tz, th):
    """Ajuste l'emprise (moyenne x/z) et la hauteur, sans dépasser un facteur 0,8 à 1,3."""
    lo, hi = m.bbox()
    ex, ey, ez = hi.x - lo.x, hi.y - lo.y, hi.z - lo.z
    sxy = max(0.8, min(1.3, (tx + tz) / 2 / max((ex + ey) / 2, 1e-3)))
    sz = max(0.8, min(1.3, th / max(ez, 1e-3)))
    cx, cy = (hi.x + lo.x) / 2, (hi.y + lo.y) / 2
    m.xform(lambda p: Vector(((p.x - cx) * sxy, (p.y - cy) * sxy, p.z * sz)))


def make_model(nom):
    global MAN
    MAN = MAN or load_manifests()
    mo = MAN[nom]
    kind, key = species_of(nom)
    rng = random.Random(nom)
    X, A, B = mo["taille"]
    old = mo["couleurs_defaut"]
    if kind == "tree":
        H, W = A, (X + B) / 2
        m = build_tree(nom, H, W, TREE_SP[key], rng)
        fit(m, X, B, H)
        pal = tree_palette(old, TREE_SP[key]["style"] in ("cone", "plates"))
    elif kind == "bush":
        Z, H = A, B
        m = build_bush(nom, X, Z, H, BUSH_SP[key], rng)
        fit(m, X, Z, H)
        pal = {"Trunk": hsv_adj(old["Trunk"], 1.0, 0.36), "Foliage_A": hsv_adj(old["Foliage_A"], 1.12, 0.32), "Foliage_B": hsv_adj(old["Foliage_B"], 1.05, 0.46),
               "Accent": old.get("Accent", hsv_adj(old["Foliage_B"], 0.8, 0, 0.17, -0.025))}
    elif kind == "rock":
        Z, H = A, B
        cap = next((r for r in ("Moss", "Snow", "Sand") if r in old), None)
        m = build_rock(nom, X, Z, H, cap, rng)
        fit(m, X, Z, H)
        pal = {r: old[r] for r in old}
        pal["RockB"] = old.get("RockB", hsv_adj(old["Rock"], 1.1, 0, -0.18))
    elif kind == "repere":
        import reperes_premium as RP
        m, pal = RP.build(nom, rng, mo)
    else:
        raise KeyError(nom)
    return m, pal, kind


# ---------------------------------------------------------------------------------------------- Blender : scène, matériaux, export, rendu
def lin(c):
    c /= 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def mat(name, rgb):
    mt = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mt.use_nodes = True
    b = mt.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (lin(rgb[0]), lin(rgb[1]), lin(rgb[2]), 1)
    b.inputs["Roughness"].default_value = 0.92
    return mt


def realize(m, pal, loc, parent_name):
    root = bpy.data.objects.new(parent_name, None)
    bpy.context.scene.collection.objects.link(root)
    root.location = loc
    for role, tris in m.t.items():
        if not tris:
            continue
        verts, faces = [], []
        for t in tris:
            i = len(verts)
            verts += [tuple(p) for p in t]
            faces.append((i, i + 1, i + 2))
        me = bpy.data.meshes.new(f"{m.name}_{role}")
        me.from_pydata(verts, [], faces)
        me.update()
        me.materials.append(mat(f"{m.name}_{role}", pal.get(role, [200, 0, 200])))
        ob = bpy.data.objects.new(role, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.parent = root
    return root


def human(loc, k=1.0):
    parts = [((0, 0, 1.0), (0.5, 0.3, 2.0), (70, 80, 110)), ((0, 0, 2.9), (0.8, 0.8, 1.8), (200, 150, 110)), ((0, 0, 4.4), (0.8, 0.8, 0.8), (230, 190, 150)),
             ((-0.65, 0, 2.7), (0.35, 0.35, 1.8), (200, 150, 110)), ((0.65, 0, 2.7), (0.35, 0.35, 1.8), (200, 150, 110))]
    m = Mdl("humain")
    for c, s, col in parts:
        sx, sy, sz = s[0] * k / 2, s[1] * k / 2, s[2] * k / 2
        cv = Vector(c) * k
        corners = [cv + Vector((x * sx, y * sy, z * sz)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        for a, b, c2, d in [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]:
            m.tri("H", corners[a], corners[b], corners[c2], cv)
            m.tri("H", corners[a], corners[c2], corners[d], cv)
    r = realize(m, {"H": [90, 110, 170]}, loc, "humain")
    return r


def setup_scene(res):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 20
    sc.cycles.device = "CPU"
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("ciel")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (0.55, 0.72, 0.95, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.9
    sc.world = w
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (-LDIR).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(sun)
    g = bpy.data.meshes.new("sol")
    s = 3000
    g.from_pydata([(-s, -s, 0), (s, -s, 0), (s, s, 0), (-s, s, 0)], [], [(0, 1, 2, 3)])
    g.materials.append(mat("sol", [112, 150, 82]))
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("sol", g))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.clip_end = 5000
    bpy.context.scene.collection.objects.link(cam)
    sc.camera = cam
    return cam


def shoot(cam, pos, target, lens, path):
    cam.data.lens = lens
    cam.location = pos
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def stitch(paths, out, cols):
    imgs = [bpy.data.images.load(p) for p in paths]
    w, h = imgs[0].size
    rows = (len(imgs) + cols - 1) // cols
    big = bpy.data.images.new("planche", w * cols, h * rows)
    px = [0.0] * (w * cols * h * rows * 4)
    for i, im in enumerate(imgs):
        data = list(im.pixels)
        cx, ry = i % cols, rows - 1 - i // cols
        for y in range(h):
            s = y * w * 4
            d = ((ry * h + y) * w * cols + cx * w) * 4
            px[d:d + w * 4] = data[s:s + w * 4]
    big.pixels = px
    big.filepath_raw = out
    big.file_format = "PNG"
    big.save()


def export_lot(root_objs, path):
    bpy.ops.object.select_all(action="DESELECT")
    for r in root_objs:
        r.select_set(True)
        for c in r.children:
            c.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True)


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def pilot(nom):
    clear()
    m, pal, kind = make_model(nom)
    os.makedirs(PREV, exist_ok=True)
    lo, hi = m.bbox()
    realize(m, pal, (0, 0, 0), "Carte_" + nom)
    W = max(hi.x - lo.x, hi.y - lo.y)
    hu = human(Vector((-W * 0.55 - 1, -W * 0.15, 0)))
    cam = setup_scene((600, 560))
    H = hi.z
    tgt = (0, 0, H * 0.45)
    d = max(W, H) * 1.7
    tmp = []
    views = [((0, -d, H * 0.5), tgt, 50), ((d * 0.72, -d * 0.72, H * 0.62), tgt, 50), ((-4, -(25 + W / 2), 6), (0, 0, H * 0.4), 28)]
    for i, (p, t, ln) in enumerate(views):
        f = os.path.join(PREV, f"_p{i}.png")
        shoot(cam, p, t, ln, f)
        tmp.append(f)
    stitch(tmp, os.path.join(PREV, f"pilote_{nom}.png"), 3)
    for f in tmp:
        os.remove(f)
    return m


def lot(name, noms):
    clear()
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(PREV, exist_ok=True)
    roots, rep, cursor = [], {}, 0.0
    cols = 4
    cell = 0
    places = []
    sizes = []
    models = []
    for nom in noms:
        m, pal, kind = make_model(nom)
        lo, hi = m.bbox()
        models.append((nom, m, pal, kind, lo, hi))
        sizes.append(max(hi.x - lo.x, hi.y - lo.y))
    step = max(sizes) + 5
    for i, (nom, m, pal, kind, lo, hi) in enumerate(models):
        loc = Vector(((i % cols) * step, -(i // cols) * step, 0))
        roots.append(realize(m, pal, loc, "Carte_" + nom))
        rep[nom] = dict(triangles={r: len(t) for r, t in m.t.items()}, total=m.count(), taille=[round(hi.x - lo.x, 2), round(hi.z - lo.z, 2), round(hi.y - lo.y, 2)],
                        couleurs=pal, famille=kind)
    json.dump(rep, open(os.path.join(OUT, f"{name}.json"), "w", encoding="utf-8"), indent=1)
    export_lot(roots, os.path.join(OUT, f"{name}.glb"))
    rows = (len(models) + cols - 1) // cols
    ncol = min(cols, len(models))
    human(Vector((-step * 0.5, -step * 0.35, 0)))
    for i, (nom, m, pal, kind, lo, hi) in enumerate(models):
        if kind == "repere":
            human(Vector(((i % cols) * step + (hi.x - lo.x) * 0.6, -(i // cols) * step - (hi.y - lo.y) * 0.5, 0)), 1 / REP_SCALE[nom])
    mx = max(h.z for *_, h in models)
    el = math.radians(42)
    gw = (ncol + 0.6) * step
    ph = (rows * step * math.sin(el) + mx * math.cos(el)) * 1.12
    wpx = 1100
    cam = setup_scene((wpx, max(300, min(1300, int(wpx * ph / gw)))))
    cx, cy = (ncol - 1) * step / 2, -(rows - 1) * step / 2
    tgt = Vector((cx, cy, mx * 0.3))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = gw
    pos = tgt + Vector((0, -math.cos(el), math.sin(el))) * 800
    cam.location = pos
    cam.rotation_euler = (tgt - pos).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.render.filepath = os.path.join(PREV, f"{name}.png")
    bpy.ops.render.render(write_still=True)
    return rep


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if "--pilot" in a:
        for nm in a[a.index("--pilot") + 1].split(","):
            m = pilot(nm)
            print("PILOT", m.name, m.count(), {r: len(t) for r, t in m.t.items()})
    elif "--plan" in a:
        for pl in json.load(open(a[a.index("--plan") + 1], encoding="utf-8")):
            rep = lot(pl["name"], pl["noms"])
            for k, v in rep.items():
                print("LOT", pl["name"], k, v["total"], v["triangles"])
    elif "--lot" in a:
        name = a[a.index("--lot") + 1]
        noms = a[a.index("--noms") + 1].split(",")
        rep = lot(name, noms)
        for k, v in rep.items():
            print("LOT", name, k, v["total"], v["triangles"])


if __name__ == "__main__":
    main()
