"""Buissons « biomes spéciaux » d'Orrevane (lot B) : tiges, rameaux ramifiés et feuilles individuelles.

Usage (depuis la racine du dépôt) :
    bash tools/blender_run.sh art/blender/carte/buissons_b.py -- --fast
    bash tools/blender_run.sh art/blender/carte/buissons_b.py -- --only fougeres,givre --no-render
Options : --only <types ou noms>, --no-render, --fast (rendu basse qualité), --cols N, --prev-out <png>.

8 types x 3 variantes = 24 modèles `BuissonB_<type>_<NN>.glb` + `_LOD1.glb` (~30 % des triangles).
Pièces (une couleur uniforme chacune) : Trunk, Foliage_A (sombre), Foliage_B (clair), Accent (fleurs, fruits), Glow (cristaux).
1 unité = 1 stud, base à z = 0, Z haut. Budget : 1500 triangles (LOD1 : 500 au plus). Graine = nom du modèle.
"""
import json
import math
import os
import random
import sys

from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))  # art/blender
import bushes  # noqa: E402
import trees  # noqa: E402
from common import reset  # noqa: E402
from trees import Part, UP, export_glb, frame, grow, instantiate, pick, rot_about, sample, tube  # noqa: E402

ART = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ART, "export", "carte", "buissons_b")
PREVIEW = os.path.join(ART, "preview", "carte", "buissons_b.png")
BUDGET, LOD_BUDGET, LOD_MAX = 1500, 450, 500
TAU = math.tau
PIECES = ("Trunk", "Foliage_A", "Foliage_B", "Accent", "Glow")


# ------------------------------------------------------------------------------------------ géométrie

SHAPES = {  # demi-profil (t le long de l'axe, w demi-largeur relative) ; base (0,0) et pointe (1,0) implicites
    "lance": [(0.40, 1.0)],
    "lance4": [(0.22, 0.75), (0.62, 0.8)],
    "oval": [(0.2, 0.85), (0.55, 1.0)],
    "needle": [(0.25, 0.6)],
    "serr": [(0.3, 0.95), (0.55, 0.45), (0.75, 0.8)],
    "tropic": [(0.12, 0.55), (0.4, 1.0), (0.75, 0.8)],
    "pad": [(0.2, 0.95), (0.78, 0.82)],
    "agave": [(0.28, 0.9), (0.7, 0.55)],
    "spine": [(0.1, 1.0)],
}


def leaf(part, p, d, n, L, W, shape="lance", two=True, droop=0.0, rng=None):
    """Feuille polygonale posée en p, axe d, normale avant ~n, longueur L, demi-largeur W (2 triangles par point de profil)."""
    d = Vector(d).normalized()
    s = d.cross(n)
    if s.length < 1e-4:
        s = d.orthogonal()
    s.normalize()
    prof = SHAPES[shape]

    def pt(t, w):
        j = rng.uniform(0.9, 1.1) if rng else 1.0
        q = p + d * (L * t) + s * (W * w * j) + Vector((0, 0, -droop * L * t * t))
        q.z = max(q.z, 0.03)
        return q

    pts = [Vector(p)] + [pt(t, -w) for t, w in prof] + [pt(1.0, 0)] + [pt(t, w) for t, w in reversed(prof)]
    part.poly(pts, two)


def leaf_tris(shape, two):
    return len(SHAPES[shape]) * 2 * (2 if two else 1)


def thorn(part, p, d, L, w, rng):
    """Épine : un triangle double face planté en p."""
    u, v = frame(d)
    a = rng.uniform(0, TAU)
    u = u * math.cos(a) + v * math.sin(a)
    part.poly([p + u * w, p - u * w, p + d * L], True)


def crystal(part, p, d, L, w, rng):
    """Cristal : bipyramide à 3 pans (6 triangles) pointant selon d."""
    u, v = frame(d)
    a0 = rng.uniform(0, TAU)
    ring = [part.v(p + (u * math.cos(a0 + i * TAU / 3) + v * math.sin(a0 + i * TAU / 3)) * w) for i in range(3)]
    top, bot = part.v(p + d * L), part.v(p - d * L * 0.3)
    for i in range(3):
        j = (i + 1) % 3
        part.face((ring[i], ring[j], top))
        part.face((ring[j], ring[i], bot))


def star(part, p, n, r, rng, petals=5):
    """Fleur à 5 pétales, polygone de 10 points (8 triangles) tourné vers n."""
    u, v = frame(n)
    a0 = rng.uniform(0, TAU)
    pts = []
    for i in range(petals * 2):
        ang = a0 + i * math.pi / petals
        rad = r if i % 2 == 0 else r * 0.42
        pts.append(p + (u * math.cos(ang) + v * math.sin(ang)) * rad)
    part.poly(pts, False)


def bell(part, p, s, rng):
    """Clochette / baie : tétraèdre (4 triangles)."""
    trees.tetra(part, p, s, rng)


COST = {"bell": 4, "star": 8, "quad": 2, "berry": 4}


def vperp(n):
    """Projection de la verticale sur le plan perpendiculaire à n (normale avant d'une feuille)."""
    v = UP - n * UP.dot(n)
    return v.normalized() if v.length > 1e-3 else n.orthogonal().normalized()


# ------------------------------------------------------------------------------------------ conteneur


class Bush:
    def __init__(self, name, spec, lod):
        self.name, self.spec, self.lod = name, spec, lod
        self.rng = random.Random(name)  # même graine pour LOD0 et LOD1 (structure voisine)
        self.k = 0.3 if lod else 1.0
        self.ls = 1.3 if lod else 1.0
        self.budget = LOD_BUDGET if lod else BUDGET
        self.parts = {k: Part(k, tuple(spec["col"][k])) for k in PIECES}

    def p(self, key, default=None):
        return pick(self.rng, self.spec.get(key, default))

    def tris(self):
        return sum(p.tris() for p in self.parts.values())

    def verts(self):
        return [v.co.copy() for p in self.parts.values() for v in p.bm.verts]


def n_(T, x, mn=1):
    return max(mn, int(round(pick(T.rng, x) * T.k)))


# ------------------------------------------------------------------------------------------ ramification


def cget(cfg, key, order, default=0.0):
    v = cfg.get(key, default)
    if isinstance(v, list):
        return v[min(order, len(v) - 1)]
    return v


def ramify(T, start, d, L, r0, cfg, order, slots, pending):
    """Une tige ; ses rameaux sont mis en file (pending) et construits niveau par niveau (budget de bois réparti).
    slots : (point, tangente, ordre, t, bout?) = emplacements de feuilles/fleurs."""
    rng = T.rng
    maxo = len(cfg["nseg"]) - 1
    if T.lod:
        maxo = min(maxo, 2)
    nseg = int(cget(cfg, "nseg", order))
    if T.lod:
        nseg = max(2, nseg - 1)
    pts, radii = grow(rng, start, d, L, r0, r0 * cfg.get("taper", 0.4), nseg, cget(cfg, "trop", order), cget(cfg, "wig", order, 0.08))
    for q in pts[1:]:
        q.z = max(q.z, 0.05)
    tube(T.parts["Trunk"], pts, radii, 3 if (T.lod or order > 0) else cfg.get("sides", 4))
    pb, kids, ratio = cget(cfg, "pb", order), int(cget(cfg, "kids", order, 1)), cget(cfg, "ratio", order, 0.6)
    for k in range(1, nseg + 1):
        tan = (pts[k] - pts[k - 1]).normalized()
        slots.append((pts[k], tan, order, k / nseg, k == nseg))
        if order < maxo and k < nseg:
            u, v = frame(tan)
            az0 = rng.uniform(0, TAU)
            for j in range(kids):
                if rng.random() > pb * (0.75 if T.lod else 1.0):
                    continue
                az = az0 + j * math.pi
                a = math.radians(rng.uniform(*cfg["ang"]))
                cd = tan * math.cos(a) + (u * math.cos(az) + v * math.sin(az)) * math.sin(a)
                cd.z += cfg.get("ub", 0.3)
                cd.normalize()
                cL = L * ratio * (1.0 - 0.45 * k / nseg) * rng.uniform(0.85, 1.15)
                pending.append((pts[k].copy(), cd, cL, max(radii[k] * 0.72, 0.03), order + 1))


def grow_wood(T, roots, cfg, cap):
    slots, level = [], roots
    while level:
        nxt = []
        if level[0][4] > 0:
            T.rng.shuffle(level)
        for start, d, L, r0, order in level:
            if order > 0 and T.tris() > cap:
                continue
            ramify(T, start, d, L, r0, cfg, order, slots, nxt)
        level = nxt
    return slots


def place_leaf(T, sl, j, lf, mult, H):
    rng = T.rng
    p, d, _, _, _ = sl
    u, v = frame(d)
    az = rng.uniform(0, TAU)
    if lf.get("pair"):
        az = (az if j % 2 == 0 else az + math.pi) if j < 2 else az
    perp = u * math.cos(az) + v * math.sin(az)
    a = math.radians(rng.uniform(*lf["ang"]))
    ld = d * math.cos(a) + perp * math.sin(a)
    ld.z += lf.get("lift", 0.0)
    ld.normalize()
    n = vperp(ld)
    L = pick(rng, lf["L"]) * T.ls * mult
    f = max(0.0, min(1.0, p.z / H))
    pbv = lf.get("pb", (0.25, 0.8))
    part = T.parts["Foliage_B" if rng.random() < pbv[0] + (pbv[1] - pbv[0]) * f else "Foliage_A"]
    leaf(part, p, ld, n, L, L * lf["W"], lf["shape"], True, lf.get("droop", 0.0), rng)
    if lf.get("rib"):
        s = ld.cross(n).normalized() * 0.035 * T.ls
        e = p + ld * L * 0.92 + Vector((0, 0, -lf.get("droop", 0.0) * L * 0.85))
        T.parts["Trunk"].poly([p + s, p - s, e], True)


def build_shrub(T):
    s, rng = T.spec, T.rng
    cfg, roots = s["cfg"], []
    ns = n_(T, s["stems"], 3)
    a0 = rng.uniform(0, TAU)
    for i in range(ns):
        az = a0 + i / ns * TAU + rng.uniform(-0.35, 0.35)
        lean = math.radians(rng.uniform(*s["lean"]))
        d = Vector((math.cos(az) * math.sin(lean), math.sin(az) * math.sin(lean), math.cos(lean)))
        sp = rng.uniform(0, s.get("spread", 0.3))
        roots.append((Vector((math.cos(az) * sp, math.sin(az) * sp, -0.15)), d, pick(rng, s["L"]) * rng.uniform(0.9, 1.1),
                      pick(rng, s["r0"]), 0))
    slots = grow_wood(T, roots, cfg, T.budget * s.get("wood", 0.5))
    H = max(max(sl[0].z for sl in slots), 1.0)
    order_tips = [sl for sl in slots if sl[4]]

    th = s.get("thorn")
    if th:
        cap = int(T.budget * th.get("share", 0.12) / 2)
        used = 0
        for sl in slots:
            if sl[2] >= th["order"] and used < cap and rng.random() < th["p"] * (0.8 if T.lod else 1):
                u, v = frame(sl[1])
                a = rng.uniform(0, TAU)
                out = u * math.cos(a) + v * math.sin(a)
                td = (out * 0.85 + sl[1] * 0.45 + Vector((0, 0, th.get("up", 0.15)))).normalized()
                thorn(T.parts[th.get("part", "Trunk")], sl[0], td, pick(rng, th["L"]) * T.ls, th["w"] * T.ls, rng)
                used += 1

    gl = s.get("glow")
    if gl:
        n = n_(T, gl["n"])
        cand = order_tips + [sl for sl in slots if not sl[4] and sl[2] >= 1]
        rng.shuffle(cand)
        for i in range(n):
            sl = cand[i % len(cand)]
            u, v = frame(sl[1])
            a = rng.uniform(0, TAU)
            out = u * math.cos(a) + v * math.sin(a)
            cd = (sl[1] * 0.7 + out * 0.5 + Vector((0, 0, 0.2))).normalized()
            crystal(T.parts["Glow"], sl[0] + out * 0.05, cd, pick(rng, gl["L"]) * T.ls, gl["w"] * T.ls, rng)

    ac = s.get("acc")
    if ac:
        cost = COST[ac["kind"]]
        n = min(n_(T, ac["n"]), int(T.budget * ac.get("share", 0.2) / cost))
        cand = order_tips + ([sl for sl in slots if not sl[4] and sl[2] >= 1 and sl[3] > 0.4] if ac.get("nodes") else [])
        rng.shuffle(cand)
        acc = T.parts["Accent"]
        for i in range(n):
            sl = cand[i % len(cand)]
            stack = i // len(cand)
            u, v = frame(sl[1])
            a = rng.uniform(0, TAU)
            out = u * math.cos(a) + v * math.sin(a)
            sz = ac["size"] * T.ls
            if ac["kind"] in ("bell", "berry"):
                q = sl[0] - sl[1] * stack * sz * 2.3 + out * (0.04 + 0.05 * rng.random())
                if ac["kind"] == "berry":
                    q = sl[0] + out * 0.12 + Vector((0, 0, -0.1))
                bell(acc, q, sz, rng)
            elif ac["kind"] == "star":
                star(acc, sl[0] + out * 0.06, (sl[1] + UP * 0.8 + out * 0.3).normalized(), sz, rng)
            else:
                trees.quad_card(acc, sl[0] + out * 0.05, (out + UP * 0.5).normalized(), sz, rng)

    lf = s.get("leaf")
    if lf:
        cand = [sl for sl in slots if sl[2] >= lf["order"]]
        items = [(sl, j) for sl in cand for j in range(lf["per"])]
        cost = leaf_tris(lf["shape"], True) + (2 if lf.get("rib") else 0) * 2
        left = int(min(T.budget - T.tris() - 10, T.budget * lf.get("share", 1.0)))
        afford = max(0, left // cost)
        mult = 1.0
        if len(items) > afford:
            rng.shuffle(items)
            mult = min(1.6, math.sqrt(len(items) / max(afford, 1)))
            items = items[:afford]
        for sl, j in items:
            place_leaf(T, sl, j, lf, mult, H)


# ------------------------------------------------------------------------------------------ fougères


def build_fern(T):
    s, rng = T.spec, T.rng
    tr, A, B, acc = T.parts["Trunk"], T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Accent"]
    crown = Vector((0, 0, 0))
    if s["arbo"]:
        h = T.p("trunk_h")
        pts, radii = grow(rng, Vector((0, 0, -0.2)), Vector((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), 1)), h,
                          s["tr"][0], s["tr"][1], 3 if T.lod else 4, 0, 0.05)
        tube(tr, pts, radii, 4 if T.lod else 5)
        for _ in range(n_(T, 6)):  # moignons des vieilles frondes
            p, _, r = sample(pts, radii, rng.uniform(0.2, 0.9))
            az = rng.uniform(0, TAU)
            d = Vector((math.cos(az), math.sin(az), -0.5)).normalized()
            tube(tr, [p + d * r * 0.7, p + d * (r + 0.4)], [0.09, 0.05], 3)
        crown = pts[-1]
    nf = n_(T, s["fronds"], 5)
    for i in range(nf):
        f = i / max(1, nf - 1)
        az = i * 2.399963 + rng.uniform(-0.2, 0.2)
        e = math.radians(s["elev"][0] + (s["elev"][1] - s["elev"][0]) * f ** 0.9 + rng.uniform(-6, 6))
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        L = T.p("flen") * rng.uniform(0.85, 1.15) * (0.72 + 0.32 * f)
        nseg = 3 if T.lod else 4
        pts, radii = grow(rng, crown + Vector((math.cos(az) * 0.1, math.sin(az) * 0.1, 0)), d, L, 0.07 * T.ls, 0.02, nseg, -s["arch"], 0.03)
        for q in pts[1:]:
            q.z = max(q.z, 0.2)
        tube(tr, pts, radii, 3)
        pairs = n_(T, s["pairs"], 4)
        fpart = B if rng.random() < 0.25 + 0.6 * (1 - f) else A
        side0 = Vector((-math.sin(az), math.cos(az), 0))
        for j in range(pairs):
            t = 0.1 + 0.88 * (j + 0.5) / pairs
            p, tan, _ = sample(pts, radii, t)
            side = side0 - tan * side0.dot(tan)
            side = side.normalized() if side.length > 1e-3 else side0
            ln = s["leaflet"] * L * math.sin(math.pi * (0.12 + 0.8 * t)) * T.ls * rng.uniform(0.9, 1.1)
            for sgn in (-1, 1):
                a = math.radians(rng.uniform(52, 72))
                ld = (side * sgn * math.cos(a) + tan * math.sin(a)).normalized()
                leaf(fpart, p, ld, vperp(ld), ln, ln * s["W"], "lance", True, 0.25, rng)
        tan = (pts[-1] - pts[-2]).normalized()
        tan.z = max(tan.z, 0.3)
        tan.normalize()
        leaf(fpart, pts[-1] - tan * 0.1, tan, vperp(tan), s["leaflet"] * L * 1.5 * T.ls, s["leaflet"] * L * 0.3 * T.ls,
             "lance", True, 0.2, rng)
    for _ in range(n_(T, s.get("crosiers", 3))):  # crosses (jeunes frondes enroulées)
        az = rng.uniform(0, TAU)
        p = crown + Vector((math.cos(az), math.sin(az), 0)) * 0.22
        out = Vector((math.cos(az), math.sin(az), 0))
        axis = out.cross(UP).normalized()
        d = UP.copy()
        pts = [p]
        for i in range(5):
            pts.append(pts[-1] + d * 0.24 * (1 - 0.1 * i))
            d = rot_about(d, axis, 0.55 + 0.12 * i)
        tube(acc, pts, [0.08, 0.07, 0.06, 0.05, 0.04, 0.03], 3)


# ------------------------------------------------------------------------------------------ cactus à raquettes


def build_pads(T):
    s, rng = T.spec, T.rng
    A, B, sp, acc = T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Trunk"], T.parts["Accent"]
    depth = s["depth"] - 1 if T.lod else s["depth"]
    ends = []

    def pad(p, d, n, L, W, level):
        part = B if rng.random() < 0.35 + 0.1 * level else A
        leaf(part, p, d, n, L, W, "pad", True, 0.0, rng)
        s_ = d.cross(n).normalized()
        if not T.lod:
            for _ in range(3):  # touffes d'épines pâles
                q = p + d * L * rng.uniform(0.25, 0.85) + s_ * W * rng.uniform(-0.55, 0.55)
                thorn(sp, q + n * 0.02, (n + d * 0.5 + s_ * rng.uniform(-0.5, 0.5)).normalized(), 0.3, 0.035, rng)
        ends.append((p + d * L * 0.95, d, n, level))
        if level >= depth:
            return
        for _ in range(rng.choice([1, 2, 2, 3]) if level else 3):
            sign = rng.choice((-1, 1))
            cd = rot_about(d, n, math.radians(rng.uniform(15, 55)) * sign)
            if cd.z < 0.15:
                cd.z = 0.3
            cd.normalize()
            cn = n - cd * n.dot(cd)
            cn = cn.normalized() if cn.length > 1e-3 else cd.orthogonal().normalized()
            cn = rot_about(cn, cd, math.radians(rng.uniform(30, 100)))
            cp = p + d * L * rng.uniform(0.72, 0.95) + s_ * W * rng.uniform(-0.3, 0.3) * sign
            pad(cp, cd, cn, L * rng.uniform(0.82, 0.95), W * rng.uniform(0.85, 0.95), level + 1)

    nb = n_(T, s["base"], 1)
    for i in range(nb):
        az = i / nb * TAU + rng.uniform(-0.4, 0.4)
        r = 0.0 if nb == 1 else rng.uniform(0.5, 1.0)
        out = Vector((math.cos(az), math.sin(az), 0))
        d = (Vector((0, 0, 1)) + out * rng.uniform(0.1, 0.5)).normalized()
        pad(out * r + Vector((0, 0, -0.2)), d, (out - d * out.dot(d)).normalized(), T.p("L"), T.p("W"), 0)
    ac = s["acc"]
    last = [e for e in ends if e[3] >= depth - 1]
    rng.shuffle(last)
    for i in range(min(n_(T, ac["fruits"]), len(last) * 2)):
        p, d, n, _ = last[i % len(last)]
        bell(acc, p + n * 0.05 + (d.cross(n)) * rng.uniform(-0.3, 0.3), 0.15 * T.ls, rng)
    for i in range(n_(T, ac["flowers"], 0)):
        p, d, n, _ = last[(i + 3) % len(last)]
        star(acc, p + d * 0.1 + n * 0.12, (d + n * 0.6 + UP * 0.4).normalized(), ac["r"] * T.ls, rng)


# ------------------------------------------------------------------------------------------ rosettes (agave, bananier nain)


def edge_w(prof, t):
    pts = [(0.0, 0.0)] + list(prof) + [(1.0, 0.0)]
    for (t0, w0), (t1, w1) in zip(pts, pts[1:]):
        if t0 <= t <= t1:
            return w0 + (w1 - w0) * (t - t0) / max(t1 - t0, 1e-6)
    return 0.0


def build_rosette(T):
    s, rng = T.spec, T.rng
    tr, A, B, acc = T.parts["Trunk"], T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Accent"]
    ncl = n_(T, s.get("clusters", 1), 1)
    crowns = []
    for ci in range(ncl):
        sc = 1.0 if ci == 0 else s.get("pup", 0.5)
        ang = rng.uniform(0, TAU)
        r = 0.0 if ci == 0 else s.get("spread", 1.5) * rng.uniform(0.85, 1.2)
        ctr = Vector((math.cos(ang) * r, math.sin(ang) * r, 0))
        h = pick(rng, s.get("stem_h", 0)) * sc
        crown = ctr + Vector((0, 0, h))
        if h > 0.05:
            sr = s.get("stem_r", 0.3) * sc
            tube(tr, [ctr + Vector((0, 0, -0.2)), ctr + Vector((0.0, 0, h * 0.5)), crown], [sr, sr * 0.85, sr * 0.7], 5, tip=False)
        crowns.append(crown)
        for ri, (nl, lo, hi) in enumerate(s["rings"]):
            nl = n_(T, nl, 5)
            off = rng.uniform(0, TAU)
            for i in range(nl):
                az = off + i / nl * TAU + rng.uniform(-0.2, 0.2)
                e = math.radians(rng.uniform(lo, hi))
                d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
                L = pick(rng, s["L"]) * sc * (1.0 - 0.12 * ri) * T.ls if s.get("L_ring_down") else pick(rng, s["L"]) * sc * T.ls
                W = L * s["W"]
                n = vperp(d)
                p0 = crown + d * 0.05
                part = B if rng.random() < (0.65 if ri == 0 else 0.35) else A
                droop = s.get("droop", 0.0) * (0.4 + 0.6 * ri / max(1, len(s["rings"]) - 1))
                leaf(part, p0, d, n, L, W, s["shape"], True, droop, rng)
                sd = d.cross(n).normalized()
                tip = p0 + d * L + Vector((0, 0, -droop * L))
                if s.get("rib"):
                    ww = 0.04 * T.ls
                    tr.poly([p0 + sd * ww, p0 - sd * ww, p0 + d * L * 0.93 + Vector((0, 0, -droop * L * 0.86))], True)
                if s.get("tip_spine"):
                    thorn(tr, tip - d * 0.05, d, 0.32 * sc * T.ls, 0.06, rng)
                if s.get("teeth") and not T.lod:
                    for t in (0.35, 0.52, 0.68):
                        for sg in (-1, 1):
                            e0 = p0 + d * L * t + sd * sg * W * edge_w(SHAPES[s["shape"]], t) + Vector((0, 0, -droop * L * t * t))
                            tr.poly([e0 - d * 0.07, e0 + d * 0.06, e0 + sd * sg * 0.14 + d * 0.05], False)
    ms = s.get("mast")
    if ms and not T.lod:
        top = crowns[0] + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0))
        pts, radii = grow(rng, top, UP, pick(rng, ms["h"]), 0.17, 0.06, 6, 0.0, 0.04)
        tube(tr, pts, radii, 4)
        for k in range(3, 7):
            for j in range(2):
                p, tan, _ = sample(pts, radii, k / 6.0 - 0.02)
                az = rng.uniform(0, TAU) + j * math.pi
                out = Vector((math.cos(az), math.sin(az), 0))
                bd = (out * 0.9 + UP * 0.6).normalized()
                q = p + bd * 0.6
                tube(tr, [p, q], [0.06, 0.04], 3)
                for _ in range(3):
                    bell(acc, q + Vector((rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12), rng.uniform(-0.05, 0.2))), ms["r"], rng)
        for _ in range(3):
            bell(acc, pts[-1] + Vector((rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08), rng.uniform(0, 0.3))), ms["r"], rng)
    if s.get("bud") and not T.lod:  # régime / bourgeon pendant (bananier)
        c = crowns[0]
        for k in range(5):
            bell(acc, c + Vector((0.5, 0.2, -0.2 - 0.28 * k)) + Vector((0.08 * k, 0, 0)), 0.2, rng)


# ------------------------------------------------------------------------------------------ roseaux et joncs


def build_reeds(T):
    s, rng = T.spec, T.rng
    tr, A, B, acc = T.parts["Trunk"], T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Accent"]
    rad = T.p("rad")
    for _ in range(n_(T, s["n"], 8)):
        az = rng.uniform(0, TAU)
        r = rng.random() ** 0.7 * rad
        base = Vector((math.cos(az) * r, math.sin(az) * r, -0.2))
        w = s["w"] * T.ls * rng.uniform(0.8, 1.2)
        L = T.p("len") * rng.uniform(0.55, 1.1)
        tip = bushes.blade(B if rng.random() < 0.4 else A, rng, base, az + rng.uniform(-0.6, 0.6), L, w, rng.uniform(0.05, 0.3), rng.uniform(0.15, 0.5))
        if s.get("rush") and rng.random() < 0.75:
            for k in range(2):
                bell(acc, tip + Vector((rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1), -0.25 - 0.22 * k)), 0.09 * T.ls, rng)
    for _ in range(n_(T, s.get("culms", 0), 0)):
        az = rng.uniform(0, TAU)
        r = rng.random() ** 0.8 * rad * 0.8
        base = Vector((math.cos(az) * r, math.sin(az) * r, -0.2))
        H = T.p("len") * rng.uniform(0.8, 1.05)
        pts, radii = grow(rng, base, Vector((rng.gauss(0, 0.12), rng.gauss(0, 0.12), 1)), H, 0.075 * T.ls, 0.04, 3, 0.0, 0.03)
        tube(tr, pts, radii, 3)
        for k in (1, 2):
            for _j in range(1 if T.lod else 2):
                bushes.blade(B if rng.random() < 0.5 else A, rng, pts[k], rng.uniform(0, TAU), H * 0.42, 0.17 * T.ls,
                             math.radians(rng.uniform(50, 75)), rng.uniform(0.3, 0.7))
        tan = (pts[-1] - pts[-2]).normalized()
        for k in range(2):
            ld = (tan + Vector((math.cos(k * 2.1 + az), math.sin(k * 2.1 + az), 0)) * 0.35).normalized()
            leaf(acc, pts[-1], ld, vperp(ld), 1.3 * T.ls, 0.11 * T.ls, "lance", True, 0.5, rng)
    for _ in range(n_(T, s.get("cattails", 0), 0)):
        az = rng.uniform(0, TAU)
        r = rng.random() * rad * 0.8
        h = T.p("len") * rng.uniform(0.8, 1.0)
        a = Vector((math.cos(az) * r, math.sin(az) * r, -0.2))
        top = a + Vector((rng.gauss(0, 0.2), rng.gauss(0, 0.2), h))
        tube(tr, [a, a.lerp(top, 0.5), top - Vector((0, 0, 0.9))], [0.06, 0.05, 0.05], 3, tip=False)
        tube(acc, [top - Vector((0, 0, 0.95)), top - Vector((0, 0, 0.05))], [0.17 * T.ls, 0.15 * T.ls], 5)
        leaf(tr, top - Vector((0, 0, 0.05)), UP, vperp(UP), 0.7, 0.04, "lance", True, 0, rng)


# ------------------------------------------------------------------------------------------ définitions

BUILDERS = {"shrub": build_shrub, "fern": build_fern, "pads": build_pads, "rosette": build_rosette, "reeds": build_reeds}


def col(t, a, b, acc, glow=(255, 255, 255)):
    return {"Trunk": t, "Foliage_A": a, "Foliage_B": b, "Accent": acc, "Glow": glow}


def cfg(**kw):
    base = dict(nseg=[3, 3, 2], pb=[0.9, 0.85, 0.6], kids=[2, 2, 1], ratio=[0.65, 0.6], ang=(30, 55), ub=0.35,
                trop=[0.08, 0.1, 0.1], wig=[0.07, 0.09, 0.09], taper=0.38)
    base.update(kw)
    return base


MODELS = []


def M(typ, nn, kind, biomes, notes, **spec):
    MODELS.append(dict(name=f"BuissonB_{typ}_{nn:02d}", type=typ, kind=kind, biomes=biomes, notes=notes, spec=dict(spec)))


# 1. fougères -------------------------------------------------------------------------------------------
FER_ARBO = dict(arbo=True, trunk_h=(1.9, 2.6), tr=(0.4, 0.27), fronds=(10, 11), elev=(10, 78), flen=(3.2, 3.8), leaflet=0.27, pairs=(10, 11),
                arch=0.3, W=0.18, crosiers=3)
FER_COM = dict(arbo=False, fronds=(13, 14), elev=(15, 72), flen=(2.4, 3.0), leaflet=0.27, pairs=(8, 9), arch=0.25, W=0.18, crosiers=3)
M("fougeres", 1, "fern", ["jungle", "foret_nuages", "archipel_tropical", "foret_bambous"], "Fougère arborescente : stipe fibreux, couronne de grandes frondes pennées.",
  col=col((92, 62, 44), (34, 100, 46), (86, 172, 66), (160, 204, 96)), **FER_ARBO)
M("fougeres", 2, "fern", ["foret_feuillus", "foret_coniferes", "taiga", "marais_tempere", "vallee_fluviale"], "Fougère commune en touffe, frondes arquées.",
  col=col((80, 70, 48), (42, 110, 50), (98, 178, 72), (160, 204, 96)), **FER_COM)
M("fougeres", 3, "fern", ["foret_feuillus", "bois_feerique", "foret_nuages", "marais_tempere"], "Osmonde : frondes plus dressées et folioles larges.",
  col=col((84, 66, 46), (48, 114, 52), (110, 184, 80), (170, 210, 100)),
  **dict(FER_COM, fronds=(12, 13), elev=(8, 58), flen=(2.7, 3.3), leaflet=0.3, pairs=(8, 9), arch=0.32))

# 2. lande : bruyère, ajonc ------------------------------------------------------------------------------
HEATH = dict(wood=0.42, stems=(6, 7), lean=(8, 38), L=(2.0, 2.8), r0=(0.07, 0.1), spread=0.35,
             cfg=cfg(pb=[0.95, 0.9, 0.7], ratio=[0.7, 0.6], ang=(25, 50), ub=0.45, trop=[0.08, 0.1, 0.1], wig=[0.06, 0.08, 0.08]),
             leaf=dict(order=1, per=3, shape="needle", L=(0.42, 0.58), W=0.3, ang=(30, 70), lift=0.15),
             acc=dict(kind="bell", n=90, size=0.07, share=0.24, nodes=True))
M("lande", 1, "shrub", ["lande_bruyere", "toundra", "falaises_calcaires", "cote_rocheuse"], "Bruyère : tiges ligneuses ramifiées, aiguilles, clochettes pourpres.",
  col=col((84, 60, 46), (66, 94, 58), (116, 150, 84), (176, 80, 176)), **HEATH)
M("lande", 2, "shrub", ["lande_bruyere", "falaises_calcaires", "cote_rocheuse", "steppe"], "Ajonc épineux : rameaux anguleux, épines vertes, fleurs jaunes.",
  col=col((86, 64, 40), (40, 80, 42), (84, 128, 48), (252, 212, 30)), wood=0.42, stems=(6, 7), lean=(15, 50), L=(2.2, 2.9), r0=(0.09, 0.12), spread=0.3,
  cfg=cfg(pb=[0.95, 0.95, 0.85], ang=(42, 72), ub=0.15, trop=[0.0, 0.0, 0.0], wig=[0.09, 0.1, 0.1]),
  leaf=dict(order=1, per=2, shape="spine", L=(0.55, 0.9), W=0.07, ang=(40, 80), lift=0.1, pb=(0.3, 0.7)),
  acc=dict(kind="star", n=36, size=0.17, share=0.2, nodes=True))
M("lande", 3, "shrub", ["lande_bruyere", "toundra", "hauts_pics_enneiges", "lacs_altitude"], "Bruyère fleurie, port plus bas et étalé.",
  col=col((88, 64, 50), (72, 98, 64), (124, 156, 92), (230, 110, 150)),
  **dict(HEATH, stems=(7, 8), lean=(25, 55), L=(1.6, 2.3), acc=dict(kind="bell", n=110, size=0.07, share=0.3, nodes=True)))

# 3. steppe : sauge, armoise, garrigue --------------------------------------------------------------------
M("steppe", 1, "shrub", ["steppe", "desert_rocheux", "savane", "canyons_mesas"], "Sauge : tiges ligneuses, feuilles ovales grises par paires, épis violets.",
  col=col((112, 96, 76), (100, 128, 102), (156, 180, 150), (124, 104, 204)), stems=(7, 8), lean=(25, 55), L=(1.7, 2.3), r0=(0.06, 0.09), spread=0.3,
  cfg=cfg(nseg=[3, 2], pb=[0.85, 0.0], ratio=[0.6], ang=(35, 60), ub=0.4, trop=[0.05, 0.05], wig=[0.07, 0.08]),
  leaf=dict(order=0, per=3, pair=True, shape="oval", L=(0.5, 0.8), W=0.4, ang=(65, 95), lift=0.2, droop=0.2, pb=(0.2, 0.75)),
  acc=dict(kind="bell", n=40, size=0.1, share=0.14, nodes=False))
M("steppe", 2, "shrub", ["steppe", "salines", "desert_dunes", "desert_rocheux"], "Armoise : feuilles argentées découpées, petits capitules jaunes.",
  col=col((120, 104, 84), (118, 140, 112), (186, 198, 164), (232, 200, 80)), stems=(8, 9), lean=(10, 38), L=(2.0, 2.7), r0=(0.06, 0.09), spread=0.3,
  cfg=cfg(nseg=[3, 2, 2], pb=[0.9, 0.7, 0.0], ratio=[0.6, 0.55], ang=(25, 50), ub=0.45, trop=[0.06, 0.06, 0.06], wig=[0.07, 0.08, 0.08]),
  leaf=dict(order=1, per=2, shape="serr", L=(0.6, 0.85), W=0.34, ang=(25, 65), lift=0.25, pb=(0.25, 0.8)),
  acc=dict(kind="bell", n=34, size=0.1, share=0.1, nodes=True))
M("steppe", 3, "shrub", ["steppe", "savane", "falaises_calcaires", "canyons_mesas"], "Garrigue : romarin en dôme, aiguilles par paires, fleurs bleutées.",
  col=col((106, 84, 60), (62, 100, 58), (112, 142, 74), (120, 150, 230)), stems=(9, 10), lean=(30, 65), L=(1.5, 2.1), r0=(0.06, 0.09), spread=0.4,
  cfg=cfg(nseg=[3, 2, 2], pb=[0.9, 0.8, 0.0], ratio=[0.6, 0.55], ang=(30, 55), ub=0.3, trop=[0.06, 0.06, 0.06], wig=[0.08, 0.09, 0.09]),
  leaf=dict(order=1, per=2, pair=True, shape="needle", L=(0.55, 0.8), W=0.18, ang=(40, 85), lift=0.1, pb=(0.2, 0.7)),
  acc=dict(kind="star", n=24, size=0.17, share=0.14, nodes=True))

# 4. succulentes : cactus à raquettes, agave ----------------------------------------------------------------
PAD_COL = col((238, 228, 190), (46, 116, 78), (92, 170, 100), (240, 80, 120))
M("succulentes", 1, "pads", ["desert_dunes", "desert_rocheux", "canyons_mesas", "savane"], "Cactus buissonnant à raquettes, touffes d'épines, fruits rouges.",
  col=PAD_COL, depth=4, base=2, L=(1.35, 1.55), W=(0.62, 0.72), acc=dict(fruits=7, flowers=2, r=0.32))
M("succulentes", 2, "rosette", ["desert_rocheux", "canyons_mesas", "steppe", "plateau_foudroye"], "Agave bleuté : rosette de feuilles charnues dentées, pointe épineuse.",
  col=col((110, 62, 52), (60, 114, 108), (118, 176, 150), (250, 220, 80)), rings=[(8, 12, 26), (10, 36, 56), (12, 62, 80)], L=(2.1, 2.8), W=0.17,
  shape="agave", droop=0.12, tip_spine=True, teeth=True, clusters=1, L_ring_down=True)
M("succulentes", 3, "rosette", ["desert_dunes", "desert_rocheux", "savane", "volcan_actif"], "Agave en fleur : hampe florale à grappes jaunes, deux rejets.",
  col=col((118, 70, 54), (70, 120, 100), (130, 182, 146), (252, 214, 70)), rings=[(7, 12, 26), (9, 36, 56), (10, 62, 80)], L=(1.8, 2.3), W=0.17,
  shape="agave", droop=0.12, tip_spine=True, teeth=False, clusters=3, pup=0.45, spread=2.0, L_ring_down=True, mast=dict(h=(4.2, 5.0), r=0.12))

# 5. givre ----------------------------------------------------------------------------------------------------
FROST = dict(wood=0.78, stems=(8, 9), lean=(15, 50), L=(2.7, 3.5), r0=(0.09, 0.12), spread=0.35,
             cfg=cfg(nseg=[3, 3, 2], pb=[0.95, 0.9, 0.75], ratio=[0.68, 0.6], ang=(30, 60), ub=0.25, trop=[0.04, 0.0, 0.0], wig=[0.08, 0.13, 0.15]),
             leaf=dict(order=1, per=1, shape="needle", L=(0.36, 0.55), W=0.22, ang=(30, 80), lift=0.0, share=0.14, pb=(0.9, 1.0)),
             glow=dict(n=22, L=(0.4, 0.75), w=0.13))
M("givre", 1, "shrub", ["glacier", "foret_givree", "toundra", "taiga"], "Buisson de givre : branches nues grises, quelques aiguilles gelées, cristaux Glow bleutés.",
  col=col((138, 124, 120), (150, 184, 206), (226, 240, 248), (180, 220, 255), (120, 200, 255)), **FROST)
M("givre", 2, "shrub", ["hauts_pics_enneiges", "glacier", "fjords", "lacs_altitude"], "Givre dense : plus de rameaux, cristaux plus nombreux.",
  col=col((128, 118, 118), (146, 180, 204), (220, 238, 248), (180, 220, 255), (110, 190, 255)),
  **dict(FROST, stems=(9, 10), L=(2.3, 3.1), glow=dict(n=28, L=(0.35, 0.65), w=0.12)))
M("givre", 3, "shrub", ["foret_givree", "taiga", "toundra", "glacier"], "Givre élancé : tiges hautes, cristaux longs.",
  col=col((142, 128, 124), (156, 190, 210), (230, 242, 250), (180, 220, 255), (130, 210, 255)),
  **dict(FROST, stems=(7, 8), lean=(8, 32), L=(3.4, 4.4), glow=dict(n=18, L=(0.55, 0.95), w=0.13)))

# 6. tropical ---------------------------------------------------------------------------------------------------
HIBISCUS = dict(stems=(5, 6), lean=(12, 40), L=(2.2, 3.0), r0=(0.12, 0.16), spread=0.4,
                cfg=cfg(nseg=[3, 2], pb=[0.9, 0.0], kids=[2, 1], ratio=[0.6], ang=(35, 55), ub=0.4, trop=[0.06, 0.04], wig=[0.06, 0.08], taper=0.45, sides=5),
                leaf=dict(order=0, per=2, share=0.62, shape="tropic", L=(0.95, 1.35), W=0.34, ang=(40, 85), lift=0.1, droop=0.3, rib=True, pb=(0.3, 0.8)),
                acc=dict(kind="star", n=11, size=0.42, share=0.14, nodes=False))
M("tropical", 1, "shrub", ["jungle", "archipel_tropical", "mangrove", "oasis"], "Hibiscus : tiges épaisses, grandes feuilles nervurées, fleurs rouges.",
  col=col((112, 82, 58), (28, 106, 54), (74, 170, 76), (255, 70, 90)), **HIBISCUS)
M("tropical", 2, "rosette", ["jungle", "archipel_tropical", "foret_nuages", "mangrove"], "Bananier nain : trois pseudo-troncs, grandes palmes arquées, régime.",
  col=col((120, 150, 70), (36, 114, 56), (88, 180, 78), (250, 214, 60)), clusters=3, pup=0.9, spread=1.1, stem_h=(1.3, 1.9), stem_r=0.24,
  rings=[(4, 8, 26), (5, 38, 62)], L=(3.5, 4.3), W=0.19, shape="tropic", droop=0.6, rib=True, bud=True)
M("tropical", 3, "shrub", ["jungle", "foret_nuages", "oasis", "archipel_tropical"], "Hibiscus jaune, port plus buissonnant.",
  col=col((106, 78, 54), (32, 112, 58), (82, 176, 80), (255, 200, 40)),
  **dict(HIBISCUS, stems=(6, 7), lean=(18, 50), L=(1.9, 2.6), acc=dict(kind="star", n=12, size=0.4, share=0.16, nodes=False)))

# 7. roseaux et joncs ---------------------------------------------------------------------------------------------
M("roseaux", 1, "reeds", ["marais_tempere", "vallee_fluviale", "mangrove", "oasis"], "Roseaux : chaumes avec feuilles aux nœuds, panicules plumeuses.",
  col=col((120, 104, 66), (88, 120, 58), (150, 178, 80), (196, 170, 120)), n=(24, 26), rad=(1.5, 1.9), len=(5.6, 6.8), w=0.19, culms=9, cattails=0)
M("roseaux", 2, "reeds", ["marais_tempere", "lacs_altitude", "vallee_fluviale", "salines"], "Joncs : brins fins et longs, épillets bruns.",
  col=col((120, 104, 66), (80, 118, 64), (136, 170, 84), (120, 80, 50)), n=(40, 44), rad=(1.4, 1.8), len=(3.6, 5.0), w=0.09, culms=0, cattails=0, rush=True)
M("roseaux", 3, "reeds", ["marais_tempere", "mangrove", "vallee_fluviale", "plages_dunes_cotieres"], "Roseaux et massettes brunes.",
  col=col((118, 102, 64), (92, 124, 60), (154, 180, 82), (112, 72, 44)), n=(26, 28), rad=(1.5, 1.9), len=(5.2, 6.4), w=0.18, culms=4, cattails=7)

# 8. épineux corrompu -------------------------------------------------------------------------------------------------
CORR = dict(wood=0.5, stems=(5, 6), lean=(25, 70), L=(2.1, 2.8), r0=(0.11, 0.14), spread=0.35,
            cfg=cfg(nseg=[4, 3, 2], pb=[0.9, 0.85, 0.7], ratio=[0.62, 0.55], ang=(40, 75), ub=0.0, trop=[0.1, -0.08, -0.12], wig=[0.3, 0.32, 0.3], taper=0.4, sides=4),
            thorn=dict(order=0, p=0.9, L=(0.55, 0.95), w=0.075, share=0.22),
            leaf=dict(order=2, per=1, shape="lance", L=(0.55, 0.85), W=0.3, ang=(40, 90), lift=-0.1, share=0.2, pb=(0.1, 0.4)),
            acc=dict(kind="berry", n=7, size=0.12, share=0.05, nodes=True),
            glow=dict(n=5, L=(0.45, 0.8), w=0.11))
M("epineux", 1, "shrub", ["terres_corrompues", "champ_bataille_ancien", "plaine_cendres", "gouffres_profonds"], "Épineux tordu : cannes noueuses hérissées d'épines, cristaux violets discrets.",
  col=col((98, 64, 96), (96, 56, 120), (150, 96, 176), (230, 70, 120), (176, 96, 255)), **CORR)
M("epineux", 2, "shrub", ["terres_corrompues", "foret_petrifiee", "champ_bataille_ancien", "plaine_cendres"], "Épineux tordu, port plus ouvert et épines longues.",
  col=col((92, 60, 90), (92, 54, 116), (146, 92, 172), (226, 64, 116), (170, 90, 250)),
  **dict(CORR, stems=(6, 7), L=(2.4, 3.2), thorn=dict(order=0, p=0.95, L=(0.7, 1.15), w=0.08, share=0.25), glow=dict(n=4, L=(0.5, 0.85), w=0.11)))
M("epineux", 3, "shrub", ["terres_corrompues", "gouffres_profonds", "plaine_cendres", "foret_petrifiee"], "Épineux compact et dense, tiges tombantes.",
  col=col((102, 66, 98), (100, 58, 124), (154, 100, 180), (236, 76, 126), (186, 100, 255)),
  **dict(CORR, stems=(7, 8), lean=(35, 80), L=(1.8, 2.4), glow=dict(n=6, L=(0.4, 0.7), w=0.1)))


# ------------------------------------------------------------------------------------------ construction / export


def build(m, lod):
    T = Bush(m["name"], m["spec"], lod)
    BUILDERS[m["kind"]](T)
    return T


def sizes(T):
    vs = T.verts()
    xs, ys, zs = [v.x for v in vs], [v.y for v in vs], [v.z for v in vs]
    return [round(max(xs) - min(xs), 2), round(max(ys) - min(ys), 2), round(max(zs), 2)], round(min(zs), 2)


def render_sheet(path, items, cols, res, samples=24):
    """Planche orthographique serrée (cadrage sur les buissons, pas sur la grille générique de trees.render_grid)."""
    import bpy
    ext = []
    for parts, _ in items:
        vs = [v.co for p in parts.values() for v in p.bm.verts]
        ext.append((max(math.hypot(q.x, q.y) for q in vs), max(q.z for q in vs)))
    spacing = max(e[0] for e in ext) * 2.0 + 0.6
    hmax = max(e[1] for e in ext)
    rstep = max(spacing * 0.9, hmax * 1.25)
    reset()
    scene = bpy.context.scene
    rows = math.ceil(len(items) / cols)
    for i, (parts, name) in enumerate(items):
        r, c = divmod(i, cols)
        instantiate(parts, name, ((c - (cols - 1) / 2) * spacing, ((rows - 1) / 2 - r) * rstep, 0))
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    if "--fast" in sys.argv:
        samples = 8
    scene.cycles.samples = samples
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.35, 0.58, 0.92, 1)
    bg.inputs["Strength"].default_value = 1.0
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(50), 0, math.radians(30))
    scene.collection.objects.link(sun)
    g = bpy.data.meshes.new("sol")
    big = 500
    g.from_pydata([(-big, -big, 0), (big, -big, 0), (big, big, 0), (-big, big, 0)], [], [(0, 1, 2, 3)])
    g.materials.append(trees.make_material("sol", (112, 108, 96)))
    scene.collection.objects.link(bpy.data.objects.new("sol", g))
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    el = math.radians(32)
    ratio = res[0] / res[1]
    width = cols * spacing
    depth = rows * rstep * math.sin(el) + hmax * math.cos(el)
    cam.data.ortho_scale = max(width * 1.04, depth * 1.08 * ratio)
    target = Vector((0, 0, hmax * 0.3))
    cam.location = target + Vector((0, -math.cos(el), math.sin(el))) * 60
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 500
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def opt(a, name, default=None):
    return a[a.index(name) + 1] if name in a else default


def main():
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = set(opt(a, "--only", "").split(",")) - {""}
    no_render = "--no-render" in a
    prev = opt(a, "--prev-out", PREVIEW)
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(prev), exist_ok=True)
    entries, items, bad = [], [], []
    for m in MODELS:
        if only and m["type"] not in only and m["name"] not in only:
            continue
        T0, T1 = build(m, 0), build(m, 1)
        tr0 = {k: p.tris() for k, p in T0.parts.items() if not p.empty()}
        tr1 = {k: p.tris() for k, p in T1.parts.items() if not p.empty()}
        t0, t1 = sum(tr0.values()), sum(tr1.values())
        if t0 > BUDGET or t1 > LOD_MAX:
            bad.append(f"{m['name']} : {t0} / LOD1 {t1}")
        size, foot = sizes(T0)
        cols = {k: list(m["spec"]["col"][k]) for k in tr0}
        for T, suffix in ((T0, ""), (T1, "_LOD1")):
            reset()
            instantiate(T.parts, m["name"] + suffix)
            export_glb(os.path.join(OUT, m["name"] + suffix + ".glb"))
        entries.append({"nom": m["name"], "fichier": m["name"] + ".glb", "lod_fichier": m["name"] + "_LOD1.glb",
                        "triangles": {"total": t0, **tr0}, "triangles_lod1": {"total": t1, **tr1}, "taille": size,
                        "couleurs_defaut": cols, "biomes": m["biomes"], "notes": m["notes"]})
        print(f"{m['name']:26s} {t0:5d} tris (LOD1 {t1:4d})  taille={size}  pied={foot}  {tr0}")
        items.append((build(m, 0).parts, m["name"].replace("BuissonB_", "")))
    if not entries:
        print("aucun modèle")
        return
    mpath = os.path.join(OUT, "manifeste.json")
    data = {}
    if os.path.exists(mpath):
        with open(mpath, encoding="utf-8") as f:
            data = json.load(f)
    old = {e["nom"]: e for e in data.get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    order = [m["name"] for m in MODELS]
    data.update({
        "version": 1, "domaine": "buissons_b",
        "unite": "1 unité = 1 stud, base à z = 0, Z haut dans Blender (GLB : Y haut)",
        "pieces": {"Trunk": "tiges, rameaux, épines (couleur de bois)", "Foliage_A": "feuillage sombre", "Foliage_B": "feuillage clair",
                   "Accent": "fleurs, fruits, épillets", "Glow": "cristaux lumineux (futur Neon)"},
        "modeles": [old[n] for n in order if n in old],
    })
    with open(mpath, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    tot = [e["triangles"]["total"] for e in entries]
    assert not bad, "budget dépassé : " + "; ".join(bad)
    print(f"== {len(entries)} modèles, triangles min {min(tot)} max {max(tot)}")
    if not no_render:
        render_sheet(prev, items, int(opt(a, "--cols", 6)), (int(opt(a, "--w", 1600)), int(opt(a, "--h", 900))))
        print("aperçu", prev)


if __name__ == "__main__":
    main()
