"""Buissons « lot C » d'Orrevane : feuilles individuelles à nervure, rameaux d'ordre 3, fleurs et baies en géométrie fine.

Usage (depuis la racine du dépôt) :
    bash tools/blender_run.sh art/blender/carte/buissons_c.py -- --fast
    bash tools/blender_run.sh art/blender/carte/buissons_c.py -- --only rhododendron,laurier --no-render
Options : --only <types ou noms>, --no-render, --fast (rendu basse qualité), --cols N, --w N, --h N, --prev-out <png>.

8 types x 3 variantes = 24 modèles `BuissonC_<type>_<NN>.glb` + `_LOD1.glb` (~30 % des triangles).
Pièces (une couleur uniforme chacune) : Trunk (bois, épines, tiges mortes), Foliage_A (feuilles sombres : dessous, intérieur),
Foliage_B (feuilles claires : dessus, extérieur), Accent (fleurs, baies).
Feuilles = cartes à nervure centrale en relief (creux en V), double face (copie inversée). 1 unité = 1 stud, base à z = 0, Z haut.
Budget : 2000 triangles (LOD0), LOD1 = 30 % du LOD0. Graine = nom du modèle (même GLB à chaque exécution).
"""
import json
import math
import os
import random
import sys

from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))  # art/blender
import trees  # noqa: E402
from common import reset  # noqa: E402
from trees import Part, UP, export_glb, frame, grow, instantiate, pick, tube  # noqa: E402

ART = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ART, "export", "carte", "buissons_c")
PREVIEW = os.path.join(ART, "preview", "carte", "buissons_c.png")
BUDGET = 2000
FILL = 1975  # cible de remplissage LOD0 (marge sous le plafond)
LOD_RATIO = 0.30
TAU = math.tau
PIECES = ("Trunk", "Foliage_A", "Foliage_B", "Accent")
LIGHT = Vector((0.4, -0.5, 0.77)).normalized()


# ------------------------------------------------------------------------------------------ primitives


def tri(part, a, b, c, nref, two=False):
    """Triangle orienté vers nref ; two = copie inversée (visible des deux côtés)."""
    if (b - a).cross(c - a).dot(nref) < 0:
        b, c = c, b
    part.bm.faces.new([part.v(a), part.v(b), part.v(c)])
    if two:
        part.bm.faces.new([part.v(a), part.v(c), part.v(b)])


def leaf(part, rng, p, d, n, L, hw, prof, fold, droop, two=True):
    """Feuille à contour propre : base, stations (t, largeur relative) et pointe. Nervure centrale = creux en V (bords relevés).
    Triangles : 4 par station (8 avec 2 stations), doublés si double face."""
    d = Vector(d).normalized()
    n = n - d * n.dot(d)
    n = n.normalized() if n.length > 1e-4 else d.orthogonal().normalized()
    s = d.cross(n)

    def P(t, side, w):
        j = rng.uniform(0.92, 1.08) if side else 1.0
        q = p + d * (L * t) + s * (side * hw * w * j) + n * (fold * hw * w * abs(side))
        q.z = max(q.z - droop * L * t * t, 0.04)
        return q

    base = P(0, 0, 0)
    rows = [(P(t, -1, w), P(t, 0, w), P(t, 1, w)) for t, w in prof]
    tip = P(1, 0, 0)
    tip.z = max(tip.z - droop * L * 0.12, 0.04)
    tri(part, base, rows[0][0], rows[0][1], n, two)
    tri(part, base, rows[0][1], rows[0][2], n, two)
    for (l0, c0, r0), (l1, c1, r1) in zip(rows, rows[1:]):
        tri(part, l0, c0, c1, n, two)
        tri(part, l0, c1, l1, n, two)
        tri(part, c0, r0, r1, n, two)
        tri(part, c0, r1, c1, n, two)
    lk, ck, rk = rows[-1]
    tri(part, lk, tip, ck, n, two)
    tri(part, ck, tip, rk, n, two)


def ribbon(part, rng, pts, radii, two=True):
    """Rameau fin : ruban plat double face (4 triangles par segment)."""
    t0 = (pts[-1] - pts[0]).normalized()
    w = t0.orthogonal().normalized()
    a = rng.uniform(0, TAU)
    w = w * math.cos(a) + t0.cross(w) * math.sin(a)
    for i in range(len(pts) - 1):
        q0 = max(radii[i], 0.018)
        q1 = max(radii[i + 1], 0.012)
        a0, b0, a1, b1 = pts[i] + w * q0, pts[i] - w * q0, pts[i + 1] + w * q1, pts[i + 1] - w * q1
        nn = (pts[i + 1] - pts[i]).cross(w)
        tri(part, a0, b0, b1, nn, two)
        tri(part, a0, b1, a1, nn, two)


def thorn(part, rng, p, d, L, w):
    u, v = frame(d)
    a = rng.uniform(0, TAU)
    u = u * math.cos(a) + v * math.sin(a)
    tri(part, p + u * w, p - u * w, p + d * L, u.cross(d), True)


def petal(part, c, axis, side, r, hwid, nref, two):
    """Pétale : losange base-flancs-pointe (2 triangles)."""
    mid = c + axis * r * 0.55
    left, right, tip = mid + side * hwid, mid - side * hwid, c + axis * r
    tri(part, c, left, tip, nref, two)
    tri(part, c, tip, right, nref, two)


def flower(part, rng, c, nrm, r, petals=5, cup=0.35, pw=0.36, two=True, a0=None):
    """Fleur à pétales individuels (2 triangles par pétale), évasée vers nrm."""
    nrm = Vector(nrm).normalized()
    u, v = frame(nrm)
    a0 = rng.uniform(0, TAU) if a0 is None else a0
    for i in range(petals):
        ang = a0 + i * TAU / petals
        out = u * math.cos(ang) + v * math.sin(ang)
        axis = (out * (1 - cup) + nrm * cup).normalized()
        petal(part, c, axis, nrm.cross(out).normalized(), r * rng.uniform(0.92, 1.08), r * pw, nrm, two)


def camellia(part, rng, c, nrm, r, two=True):
    """Camélia : couronne externe de 5 pétales + cœur de 5 pétales dressés."""
    a0 = rng.uniform(0, TAU)
    flower(part, rng, c, nrm, r, 5, 0.25, 0.42, two, a0)
    flower(part, rng, c + Vector(nrm).normalized() * r * 0.1, nrm, r * 0.62, 5, 0.8, 0.4, False, a0 + math.pi / 5)


def berry(part, rng, c, r):
    """Baie : octaèdre légèrement irrégulier (8 triangles), pas de tétraèdre."""
    ex = [Vector((1, 0, 0)), Vector((-1, 0, 0)), Vector((0, 1, 0)), Vector((0, -1, 0)), Vector((0, 0, 1)), Vector((0, 0, -1))]
    sc = [rng.uniform(0.9, 1.1) for _ in ex]
    pts = [c + e * r * s * (0.85 if abs(e.z) > 0.5 else 1.0) for e, s in zip(ex, sc)]
    for i in (0, 1):
        for j in (2, 3):
            for k in (4, 5):
                tri(part, pts[i], pts[j], pts[k], (pts[i] + pts[j] + pts[k]) / 3 - c)


def bell(part, rng, p, down, r, L):
    """Clochette de bruyère : cône évasé à 5 pans (5 triangles), ouverte."""
    u, v = frame(down)
    a0 = rng.uniform(0, TAU)
    ring = [p + down * L + (u * math.cos(a0 + i * TAU / 5) + v * math.sin(a0 + i * TAU / 5)) * r for i in range(5)]
    for i in range(5):
        tri(part, p, ring[i], ring[(i + 1) % 5], (ring[i] + ring[(i + 1) % 5]) / 2 - p - down * L * 0.5)


def plume(part, rng, p, d, L, w):
    """Aiguilles de bruyère : 3 lames fines rayonnantes (6 triangles, double face)."""
    u, v = frame(d)
    a0 = rng.uniform(0, TAU)
    for i in range(3):
        a = a0 + i * TAU / 3
        out = u * math.cos(a) + v * math.sin(a)
        e = p + (d * 0.8 + out * 0.5).normalized() * L * rng.uniform(0.85, 1.1)
        side = d.cross(out).normalized() * w
        tri(part, p + side, p - side, e, out, True)


def vperp(axis, n):
    n = n - axis * n.dot(axis)
    return n.normalized() if n.length > 1e-3 else axis.orthogonal().normalized()


# ------------------------------------------------------------------------------------------ conteneur et bois


class Bush:
    def __init__(self, name, spec, lod, budget):
        self.name, self.spec, self.lod, self.budget = name, spec, lod, budget
        self.rng = random.Random(name)
        self.parts = {k: Part(k, tuple(spec["col"][k])) for k in PIECES}
        self.slots = []  # (pos, tangent, order, t, bout?)

    def tris(self):
        return sum(p.tris() for p in self.parts.values())

    def verts(self):
        return [v.co.copy() for p in self.parts.values() for v in p.bm.verts]


def cget(cfg, key, order, default=0.0):
    v = cfg.get(key, default)
    return v[min(order, len(v) - 1)] if isinstance(v, list) else v


def branch(B, start, d, L, r0, order, pending):
    rng, cfg, lod = B.rng, B.spec["cfg"], B.lod
    maxo = 2 if lod else 3
    nseg = int(cget(cfg, "nseg", order, 2))
    if lod:
        nseg = max(2, nseg - 1)
    pts, radii = grow(rng, start, d, L, r0, r0 * cfg.get("taper", 0.4), nseg, cget(cfg, "trop", order), cget(cfg, "wig", order, 0.08))
    for q in pts[1:]:
        q.z = max(q.z, 0.05)
    wood = B.parts["Trunk"]
    if order == 0:
        tube(wood, pts, radii, 3, True)
    elif order == 1:
        tube(wood, pts, radii, 3, True)
    else:
        ribbon(wood, rng, pts, radii)
    pb, kids, ratio = cget(cfg, "pb", order, 0.8), int(cget(cfg, "kids", order, 1)), cget(cfg, "ratio", order, 0.6)
    for k in range(1, nseg + 1):
        tan = (pts[k] - pts[k - 1]).normalized()
        B.slots.append((pts[k], tan, order, k / nseg, k == nseg))
        if order < maxo and k < nseg:
            u, v = frame(tan)
            az0 = rng.uniform(0, TAU)
            for j in range(kids):
                if rng.random() > pb * (0.8 if lod else 1.0):
                    continue
                az = az0 + j * TAU / max(kids, 1) + rng.uniform(-0.4, 0.4)
                a = math.radians(rng.uniform(*cfg["ang"]))
                cd = tan * math.cos(a) + (u * math.cos(az) + v * math.sin(az)) * math.sin(a)
                cd.z += cfg.get("ub", 0.3)
                cd.normalize()
                cL = L * ratio * (1.0 - 0.4 * k / nseg) * rng.uniform(0.85, 1.15)
                pending.append((pts[k].copy(), cd, cL, max(radii[k] * 0.7, 0.028), order + 1))


def grow_wood(B, cap):
    s, rng = B.spec, B.rng
    ns = pick(rng, s["stems"])
    if B.lod:
        ns = max(3, int(ns * 0.7))
    a0 = rng.uniform(0, TAU)
    level = []
    for i in range(ns):
        az = a0 + i / ns * TAU + rng.uniform(-0.35, 0.35)
        lean = math.radians(rng.uniform(*s["lean"]))
        d = Vector((math.cos(az) * math.sin(lean), math.sin(az) * math.sin(lean), math.cos(lean)))
        sp = rng.uniform(0.0, s.get("spread", 0.3))
        level.append((Vector((math.cos(az) * sp, math.sin(az) * sp, -0.05)), d, pick(rng, s["L"]) * rng.uniform(0.9, 1.1), pick(rng, s["r0"]), 0))
    while level:
        nxt = []
        if level[0][4] > 0:
            rng.shuffle(level)
        for start, d, L, r0, order in level:
            if order > 0 and B.tris() > cap * (0.55, 0.82, 1.0)[min(order, 3) - 1]:
                continue
            branch(B, start, d, L, r0, order, nxt)
        level = nxt


def add_thorns(B):
    th = B.spec.get("thorn")
    if not th:
        return
    rng = B.rng
    n = int(th["n"] * (0.3 if B.lod else 1))
    cand = [sl for sl in B.slots if sl[2] <= 1]
    for _ in range(n):
        if not cand:
            break
        p, tan, _, _, _ = rng.choice(cand)
        u, v = frame(tan)
        a = rng.uniform(0, TAU)
        out = u * math.cos(a) + v * math.sin(a)
        td = (out * 0.85 + tan * 0.35).normalized()
        thorn(B.parts["Trunk"], rng, p, td, pick(rng, th["L"]), th["w"])


def add_dead(B):
    """Tiges mortes : cannes nues, grises, fourchues, dans les creux."""
    rng, n = B.rng, B.spec.get("dead", 2)
    if B.lod:
        n = min(n, 1)
    wood = B.parts["Trunk"]
    for _ in range(n):
        az = rng.uniform(0, TAU)
        lean = math.radians(rng.uniform(28, 55))
        d = Vector((math.cos(az) * math.sin(lean), math.sin(az) * math.sin(lean), math.cos(lean)))
        L = pick(rng, B.spec["L"]) * rng.uniform(0.55, 0.8)
        pts, radii = grow(rng, Vector((math.cos(az) * 0.15, math.sin(az) * 0.15, -0.05)), d, L, 0.055, 0.02, 3, -0.04, 0.12)
        tube(wood, pts, radii, 3, True)
        if not B.lod:
            q = Vector(pts[2])
            fd = (pts[3] - pts[2]).normalized() + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), -0.2))
            fp, fr = grow(rng, q, fd.normalized(), L * 0.35, 0.03, 0.012, 2, -0.05, 0.1)
            ribbon(wood, rng, fp, fr)


# ------------------------------------------------------------------------------------------ fleurs et baies


def acc_slots(B, orders=(1, 2, 3), tips_first=True):
    sl = [s for s in B.slots if s[2] in orders]
    B.rng.shuffle(sl)
    H = max(s[0].z for s in B.slots)
    sl.sort(key=lambda s: -(s[0].z / H + (0.6 if (s[4] and tips_first) else 0.0) + B.rng.uniform(0, 0.5)))
    return sl


def out_dir(B, tan):
    """Direction vers l'extérieur/haut pour poser une fleur."""
    a = B.rng.uniform(0, TAU)
    u, v = frame(tan)
    return (u * math.cos(a) + v * math.sin(a) + tan * 0.4 + UP * 0.9).normalized()


def add_accents(B, cap):
    a = B.spec.get("acc")
    if not a:
        return
    rng, part, kind = B.rng, B.parts["Accent"], a["kind"]
    sl = acc_slots(B, a.get("orders", (1, 2, 3)))
    k = 0.5 if B.lod else 1.0
    n = max(1, int(pick(rng, a["n"]) * k))
    r = a["r"] * (1.25 if B.lod else 1.0)
    start = B.tris()
    i = 0
    while n > 0 and sl and B.tris() - start < cap:
        p, tan, _, _, _ = sl[i % len(sl)]
        i += 1
        nrm = out_dir(B, tan)
        if kind == "flower":
            flower(part, rng, p + nrm * 0.04, nrm, r * rng.uniform(0.9, 1.15), a.get("petals", 5), a.get("cup", 0.35), a.get("pw", 0.36), True)
            n -= 1
        elif kind == "camellia":
            camellia(part, rng, p + nrm * 0.04, nrm, r * rng.uniform(0.9, 1.15), not B.lod)
            n -= 1
        elif kind == "truss":  # bouquet : dôme de fleurs en entonnoir
            m = 4 if B.lod else a.get("m", 7)
            base = p + Vector((0, 0, 0.12)) + nrm * 0.1
            for j in range(m):
                phi = j * 2.399 + rng.uniform(0, 0.5)
                h = 1 - (j + 0.5) / m * 0.85
                dr = Vector((math.sqrt(1 - h * h) * math.cos(phi), math.sqrt(1 - h * h) * math.sin(phi), h))
                flower(part, rng, base + dr * a["R"], dr, r * rng.uniform(0.85, 1.1), 5, 0.55, 0.38, False)
            n -= 1
        elif kind == "panicle":  # grappe conique de petites fleurs à 4 pétales
            m = 6 if B.lod else a.get("m", 12)
            base = p + Vector((0, 0, 0.08))
            axis = (nrm * 0.5 + UP).normalized()
            Lp = a["R"]
            tri(B.parts["Foliage_B"], base + frame(axis)[0] * 0.025, base - frame(axis)[0] * 0.025, base + axis * Lp, frame(axis)[1], True)
            for j in range(m):
                t = (j + 0.6) / m
                ph = j * 2.399
                u, v = frame(axis)
                off = (u * math.cos(ph) + v * math.sin(ph)) * Lp * 0.32 * (1 - t) ** 0.7
                c = base + axis * Lp * t + off
                flower(part, rng, c, (off.normalized() * 0.6 + axis * 0.5) if off.length > 1e-3 else axis, r * (1.15 - 0.45 * t), 4, 0.4, 0.42, False)
            n -= 1
        elif kind == "berries":  # grappe de baies sur pédoncule
            m = rng.randint(*a["m"]) if not B.lod else 3
            ctr = p + Vector((0, 0, -0.12)) + nrm * 0.05
            tri(B.parts["Trunk"], p, p + Vector((0.02, 0.02, 0)), ctr, UP, True) if not B.lod else None
            for j in range(m):
                off = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 0.7) - 0.2)).normalized() * a["spread"] * rng.uniform(0.5, 1.0)
                berry(part, rng, ctr + off, r * rng.uniform(0.85, 1.1))
            n -= 1
        elif kind == "bells":  # clochettes pendantes le long d'un rameau
            m = 3 if B.lod else 4
            for j in range(m):
                q = p + tan * (-0.05 * j) + Vector((rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), 0))
                bell(part, rng, q, Vector((rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), -1)).normalized(), r, r * 1.6)
            n -= 1


# ------------------------------------------------------------------------------------------ feuilles


def leaf_cost(B):
    lf = B.spec["leaf"]
    if lf["kind"] == "plume":
        return 6
    st = 1 if (B.lod or lf.get("one")) else len(lf["prof"])
    if lf["kind"] == "compound":
        return (3 if B.lod else lf.get("nl", 5)) * 8 + 4
    return 8 * st


def choose_part(B, pos, H, R):
    exp = 0.55 * max(0.0, min(1.0, pos.z / H)) + 0.45 * min(1.0, math.hypot(pos.x, pos.y) / R)
    pb = max(0.04, min(0.96, 0.05 + 1.0 * exp ** 1.1))
    return B.parts["Foliage_B" if B.rng.random() < pb else "Foliage_A"]


def one_leaf(B, sl, idx, H, R, az_extra=0.0):
    rng, lf = B.rng, B.spec["leaf"]
    p, tan, order, t, tip = sl
    u, v = frame(tan)
    az = idx * 2.399 + az_extra + rng.uniform(-0.5, 0.5)
    out = u * math.cos(az) + v * math.sin(az)
    a = math.radians(rng.uniform(*lf["ang"]))
    if tip and rng.random() < 0.6:
        a *= 0.35
    axis = tan * math.cos(a) + out * math.sin(a)
    axis.z += lf.get("lift", 0.1)
    axis.normalize()
    nrm = vperp(axis, UP * 0.85 + LIGHT * 0.25 + out * 0.15)
    L = pick(rng, lf["L"]) * (1.28 if B.lod else 1.0) * 1.25 * rng.uniform(0.9, 1.1)
    part = choose_part(B, p, H, R)
    if lf["kind"] == "simple":
        prof = lf["prof"][:1] if (B.lod or lf.get("one")) else lf["prof"]
        if (B.lod or lf.get("one")) and len(lf["prof"]) > 1:
            prof = [lf["prof"][len(lf["prof"]) // 2 if len(lf["prof"]) % 2 else 0]]
            prof = [(sum(q[0] for q in lf["prof"]) / len(lf["prof"]), max(q[1] for q in lf["prof"]))]
        leaf(part, rng, p, axis, nrm, L, L * lf["W"], prof, lf.get("fold", 0.12), lf.get("droop", 0.1))
    elif lf["kind"] == "compound":
        nl = 3 if B.lod else lf.get("nl", 5)
        side = axis.cross(nrm).normalized()
        sp = L * 0.9
        spots = [(1.0, 0.0)] + [(0.62 - 0.28 * (j // 2), (1 if j % 2 == 0 else -1)) for j in range(nl - 1)]
        pts = [p, p + axis * sp * 0.5, p + axis * sp]
        ribbon(B.parts["Trunk"], rng, pts, [0.02, 0.016, 0.012]) if not B.lod else None
        for tt, sd in spots:
            base = p + axis * sp * tt
            la = (axis + side * sd * 0.85).normalized() if sd else axis
            la.z += 0.05
            leaf(part, rng, base, la.normalized(), nrm, lf["LL"] * 1.25 * rng.uniform(0.9, 1.1) * (1.25 if B.lod else 1), lf["LL"] * 1.25 * lf["W"] * (1.25 if B.lod else 1),
                 lf["prof"][:1], lf.get("fold", 0.12), lf.get("droop", 0.1))
    elif lf["kind"] == "plume":
        plume(part, rng, p, (axis * 0.8 + tan * 0.6).normalized(), L, lf["W"])


def fill_leaves(B):
    lf, rng = B.spec["leaf"], B.rng
    cost = leaf_cost(B)
    H = max(max(s[0].z for s in B.slots), 1.0)
    R = max(max(math.hypot(s[0].x, s[0].y) for s in B.slots), 0.5)
    lo = min(lf["order"], max(s[2] for s in B.slots))
    slots = [s for s in B.slots if s[2] >= lo]
    rng.shuffle(slots)
    slots.sort(key=lambda s: 0 if s[4] else 1)  # bouts de rameaux d'abord
    per = max(1, lf.get("per", 1))
    idx = 0
    passes = 0
    while B.tris() + cost <= B.budget and passes < 12:
        placed = False
        for sl in slots:
            for j in range(per):
                if B.tris() + cost > B.budget:
                    return
                one_leaf(B, sl, idx, H, R, math.pi * j if lf.get("opp") else j * 2.1)
                idx += 1
                placed = True
        passes += 1
        if not placed:
            return


def build(name, spec, lod, budget):
    B = Bush(name, spec, lod, budget)
    grow_wood(B, budget * spec.get("wood", 0.3) * 0.72 * (1.5 if lod else 1.0))
    add_thorns(B)
    add_dead(B)
    add_accents(B, budget * spec["acc"]["share"] if spec.get("acc") else 0)
    fill_leaves(B)
    return B


# ------------------------------------------------------------------------------------------ espèces


def col(t, a, b, acc):
    return {"Trunk": t, "Foliage_A": a, "Foliage_B": b, "Accent": acc}


def cfg(**kw):
    base = dict(nseg=[3, 2, 2, 1], pb=[0.95, 0.85, 0.8, 0.7], kids=[2, 2, 2, 1], ratio=[0.62, 0.6, 0.55], ang=(30, 55), ub=0.3,
                trop=[0.06, 0.08, 0.08, 0.06], wig=[0.06, 0.08, 0.09, 0.09], taper=0.42)
    base.update(kw)
    return base


MODELS = []


def M(typ, nn, biomes, notes, **spec):
    MODELS.append(dict(name=f"BuissonC_{typ}_{nn:02d}", type=typ, biomes=biomes, notes=notes, spec=dict(spec)))


# 1. troène ---------------------------------------------------------------------------------------------------------------
PRIVET = dict(stems=(5, 6), lean=(6, 28), L=(2.4, 3.0), r0=(0.1, 0.13), spread=0.4, wood=0.3, dead=2, cfg=cfg(),
              leaf=dict(kind="simple", order=2, per=2, opp=True, prof=[(0.36, 1.0)], L=(0.6, 0.8), W=0.28, ang=(35, 70), lift=0.1, droop=0.12, fold=0.16))
PRIV_B = ["prairie_vallonnee", "bocage_agricole", "foret_feuillus", "vallee_fluviale"]
M("troene", 1, PRIV_B, "Troène commun : feuilles ovales opposées, grappes coniques de fleurs blanches.",
  col=col((98, 76, 58), (34, 90, 46), (84, 152, 62), (246, 240, 224)), acc=dict(kind="panicle", n=(5, 6), r=0.1, R=0.7, m=12, share=0.15), **PRIVET)
M("troene", 2, PRIV_B, "Troène en baies : grappes de baies noir bleuté, feuillage sombre.",
  col=col((92, 72, 56), (28, 80, 44), (72, 140, 58), (40, 36, 64)), acc=dict(kind="berries", n=(7, 8), r=0.08, m=(4, 6), spread=0.2, share=0.15),
  **dict(PRIVET, stems=(6, 7), L=(2.2, 2.8)))
M("troene", 3, PRIV_B, "Troène doré : feuillage jaune-vert, fleurs crème.",
  col=col((104, 82, 58), (74, 120, 44), (150, 192, 66), (250, 244, 214)), acc=dict(kind="panicle", n=(4, 5), r=0.1, R=0.65, m=11, share=0.12),
  **dict(PRIVET, L=(2.6, 3.2)))

# 2. églantier ------------------------------------------------------------------------------------------------------------
ROSE = dict(stems=(5, 6), lean=(14, 38), L=(2.5, 3.0), r0=(0.09, 0.12), spread=0.45, wood=0.3, dead=2, thorn=dict(n=18, L=(0.12, 0.2), w=0.04),
            cfg=cfg(ratio=[0.6, 0.55, 0.5], ang=(28, 58), ub=0.12, trop=[0.04, -0.05, -0.09, -0.1], wig=[0.05, 0.07, 0.08, 0.08]),
            leaf=dict(kind="compound", order=2, per=1, nl=3, prof=[(0.45, 1.0)], L=(0.85, 1.05), LL=0.34, W=0.4, ang=(35, 75), lift=0.15, droop=0.12, fold=0.14))
ROSE_B = ["bocage_agricole", "prairie_vallonnee", "foret_feuillus", "lande_bruyere", "falaises_calcaires"]
M("eglantier", 1, ROSE_B, "Églantier : cannes arquées épineuses, feuilles composées, fleurs roses à cinq pétales.",
  col=col((112, 68, 58), (44, 102, 52), (96, 158, 70), (240, 132, 172)), acc=dict(kind="flower", n=(11, 13), r=0.4, cup=0.3, pw=0.4, share=0.2), **ROSE)
M("eglantier", 2, ROSE_B, "Églantier rose vif, port plus étalé.",
  col=col((108, 62, 56), (40, 96, 50), (90, 150, 66), (226, 84, 140)), acc=dict(kind="flower", n=(10, 12), r=0.42, cup=0.3, pw=0.4, share=0.2),
  **dict(ROSE, stems=(5, 6), lean=(20, 44), L=(2.4, 2.9)))
M("eglantier", 3, ROSE_B, "Églantier à cynorrhodons : baies rouges oblongues, quelques fleurs pâles.",
  col=col((116, 72, 60), (48, 104, 54), (100, 160, 72), (214, 52, 44)), acc=dict(kind="berries", n=(9, 10), r=0.1, m=(3, 5), spread=0.22, share=0.2),
  **ROSE)

# 3. buisson ardent -------------------------------------------------------------------------------------------------------
PYRA = dict(stems=(6, 7), lean=(8, 32), L=(2.5, 3.1), r0=(0.09, 0.12), spread=0.4, wood=0.3, dead=2, thorn=dict(n=14, L=(0.14, 0.24), w=0.04),
            cfg=cfg(ang=(32, 58), ub=0.3),
            leaf=dict(kind="simple", order=2, per=2, opp=True, prof=[(0.58, 1.0)], L=(0.5, 0.65), W=0.3, ang=(35, 75), lift=0.1, droop=0.1, fold=0.15))
PYRA_B = ["bocage_agricole", "falaises_calcaires", "cote_rocheuse", "steppe", "foret_feuillus"]
M("buisson_ardent", 1, PYRA_B, "Buisson ardent : tiges épineuses, petites feuilles luisantes, grappes de baies rouges.",
  col=col((100, 76, 58), (30, 84, 44), (72, 142, 56), (224, 46, 30)), acc=dict(kind="berries", n=(12, 14), r=0.09, m=(5, 6), spread=0.24, share=0.2), **PYRA)
M("buisson_ardent", 2, PYRA_B, "Buisson ardent orangé.",
  col=col((96, 74, 56), (34, 88, 46), (78, 148, 58), (242, 130, 32)), acc=dict(kind="berries", n=(12, 14), r=0.09, m=(5, 6), spread=0.24, share=0.2),
  **dict(PYRA, stems=(7, 8), L=(2.3, 2.9)))
M("buisson_ardent", 3, PYRA_B, "Buisson ardent jaune d'or.",
  col=col((102, 80, 60), (36, 90, 44), (82, 150, 56), (246, 196, 40)), acc=dict(kind="berries", n=(12, 14), r=0.09, m=(5, 6), spread=0.24, share=0.2),
  **dict(PYRA, lean=(14, 40)))

# 4. rhododendron ---------------------------------------------------------------------------------------------------------
RHODO = dict(stems=(5, 6), lean=(10, 34), L=(2.0, 2.5), r0=(0.14, 0.18), spread=0.4, wood=0.26, dead=2,
             cfg=cfg(nseg=[3, 2, 2, 1], kids=[2, 2, 2, 1], pb=[0.95, 0.9, 0.8, 0.6], ratio=[0.6, 0.55, 0.5], ang=(30, 55), ub=0.3, taper=0.5, sides=5),
             leaf=dict(kind="simple", order=1, per=3, prof=[(0.28, 0.85), (0.66, 0.8)], L=(1.05, 1.4), W=0.26, ang=(55, 85), lift=0.12, droop=0.28, fold=0.15))
RHODO_B = ["foret_nuages", "foret_coniferes", "taiga", "lacs_altitude", "fjords", "bois_feerique"]
M("rhododendron", 1, RHODO_B, "Rhododendron : grandes feuilles lisses coriaces, bouquets de fleurs en entonnoir.",
  col=col((92, 68, 56), (22, 74, 48), (54, 126, 68), (206, 66, 156)), acc=dict(kind="truss", n=(3, 4), r=0.34, R=0.5, m=7, share=0.22), **RHODO)
M("rhododendron", 2, RHODO_B, "Rhododendron blanc rosé.",
  col=col((96, 72, 58), (24, 78, 50), (60, 132, 72), (246, 224, 232)), acc=dict(kind="truss", n=(3, 4), r=0.34, R=0.5, m=7, share=0.22),
  **dict(RHODO, stems=(6, 7), L=(1.9, 2.3)))
M("rhododendron", 3, RHODO_B, "Rhododendron rouge sombre.",
  col=col((88, 64, 54), (20, 70, 46), (50, 120, 64), (206, 36, 64)), acc=dict(kind="truss", n=(3, 4), r=0.34, R=0.5, m=7, share=0.22),
  **dict(RHODO, L=(1.9, 2.3)))

# 5. laurier --------------------------------------------------------------------------------------------------------------
LAUREL = dict(stems=(6, 7), lean=(6, 28), L=(2.5, 3.1), r0=(0.1, 0.13), spread=0.4, wood=0.28, dead=2, cfg=cfg(ang=(32, 55), ub=0.32),
              leaf=dict(kind="simple", order=2, per=2, prof=[(0.45, 1.0)], L=(0.95, 1.2), W=0.2, ang=(35, 75), lift=0.12, droop=0.12, fold=0.2))
LAUR_B = ["cote_rocheuse", "oasis", "bocage_agricole", "archipel_tropical", "vallee_fluviale"]
M("laurier", 1, LAUR_B, "Laurier : feuilles lancéolées brillantes, baies noires.",
  col=col((92, 70, 52), (26, 84, 48), (90, 160, 66), (46, 28, 62)), acc=dict(kind="berries", n=(8, 10), r=0.08, m=(3, 4), spread=0.18, share=0.1), **LAUREL)
M("laurier", 2, LAUR_B, "Laurier fleuri : ombelles jaune pâle.",
  col=col((96, 72, 54), (30, 88, 50), (96, 166, 68), (238, 224, 120)), acc=dict(kind="flower", n=(12, 14), r=0.12, cup=0.4, pw=0.45, petals=4, share=0.1),
  **dict(LAUREL, stems=(6, 7), L=(2.3, 2.9)))
M("laurier", 3, LAUR_B, "Laurier large : feuilles plus longues, baies vertes et violettes.",
  col=col((90, 68, 50), (24, 80, 46), (84, 154, 62), (90, 44, 100)), acc=dict(kind="berries", n=(8, 9), r=0.08, m=(3, 4), spread=0.18, share=0.1),
  **dict(LAUREL, L=(2.7, 3.3), leaf=dict(LAUREL["leaf"], L=(1.1, 1.35), W=0.19)))

# 6. thé / camélia ------------------------------------------------------------------------------------------------------
CAM = dict(stems=(5, 6), lean=(8, 30), L=(2.0, 2.6), r0=(0.1, 0.13), spread=0.4, wood=0.26, dead=2,
           cfg=cfg(ang=(30, 55), ub=0.3),
           leaf=dict(kind="simple", order=2, per=2, prof=[(0.3, 0.8), (0.64, 0.88)], L=(0.75, 0.95), W=0.27, ang=(40, 80), lift=0.1, droop=0.15, fold=0.16))
CAM_B = ["jungle", "foret_nuages", "bois_feerique", "archipel_tropical", "foret_bambous"]
M("the", 1, CAM_B, "Camélia rose : feuilles ovales vernissées, fleurs doubles.",
  col=col((96, 74, 56), (22, 72, 46), (62, 126, 62), (240, 118, 150)), acc=dict(kind="camellia", n=(5, 6), r=0.42, share=0.22), **CAM)
M("the", 2, CAM_B, "Camélia blanc.",
  col=col((100, 78, 58), (24, 76, 48), (66, 130, 64), (248, 242, 238)), acc=dict(kind="camellia", n=(5, 6), r=0.42, share=0.22), **CAM)
M("the", 3, CAM_B, "Théier : petites feuilles serrées, fleurs blanches à cinq pétales.",
  col=col((104, 82, 60), (34, 90, 46), (88, 150, 58), (250, 246, 236)), acc=dict(kind="flower", n=(14, 16), r=0.26, cup=0.35, pw=0.42, share=0.14),
  **dict(CAM, stems=(7, 8), L=(1.8, 2.3), leaf=dict(kind="simple", order=2, per=2, opp=True, prof=[(0.5, 1.0)], L=(0.5, 0.65), W=0.3, ang=(40, 80), lift=0.1,
                                                      droop=0.14, fold=0.16)))

# 7. bruyère arborescente -----------------------------------------------------------------------------------------------
BRUY = dict(stems=(10, 12), lean=(4, 28), L=(1.9, 2.5), r0=(0.06, 0.08), spread=0.4, wood=0.3, dead=3,
            cfg=cfg(nseg=[3, 2, 2, 1], kids=[3, 3, 2, 2], pb=[0.95, 0.9, 0.85, 0.8], ratio=[0.6, 0.5, 0.45], ang=(18, 42), ub=0.5,
                    trop=[0.05, 0.08, 0.08, 0.06], wig=[0.05, 0.07, 0.09, 0.09], taper=0.35),
            leaf=dict(kind="plume", order=1, per=3, L=(0.55, 0.75), W=0.07, ang=(20, 55), lift=0.2))
BRUY_B = ["lande_bruyere", "toundra", "cote_rocheuse", "falaises_calcaires", "foret_coniferes"]
M("bruyere", 1, BRUY_B, "Bruyère arborescente : touffe dense d'aiguilles, clochettes blanches.",
  col=col((98, 72, 54), (62, 92, 50), (112, 152, 66), (244, 238, 226)), acc=dict(kind="bells", n=(34, 40), r=0.07, orders=(2, 3), share=0.16), **BRUY)
M("bruyere", 2, BRUY_B, "Bruyère rose pâle.",
  col=col((94, 68, 52), (60, 90, 52), (108, 150, 68), (236, 164, 196)), acc=dict(kind="bells", n=(36, 42), r=0.07, orders=(2, 3), share=0.16),
  **dict(BRUY, stems=(11, 12)))
M("bruyere", 3, BRUY_B, "Bruyère lilas, port plus bas.",
  col=col((100, 74, 56), (66, 94, 54), (116, 154, 70), (178, 130, 216)), acc=dict(kind="bells", n=(36, 42), r=0.07, orders=(2, 3), share=0.16),
  **dict(BRUY, lean=(14, 40), L=(1.7, 2.2)))

# 8. myrtilles ----------------------------------------------------------------------------------------------------------
BLUE = dict(stems=(9, 11), lean=(8, 32), L=(1.7, 2.2), r0=(0.06, 0.08), spread=0.45, wood=0.3, dead=2,
            cfg=cfg(ratio=[0.6, 0.55, 0.5], ang=(30, 58), ub=0.3, taper=0.4),
            leaf=dict(kind="simple", order=2, per=2, opp=True, prof=[(0.5, 1.0)], L=(0.42, 0.55), W=0.34, ang=(40, 80), lift=0.1, droop=0.1, fold=0.16))
BLUE_B = ["taiga", "foret_coniferes", "toundra", "foret_givree", "lacs_altitude"]
M("myrtilles", 1, BLUE_B, "Myrtillier : petites feuilles ovales, baies bleu-nuit en grappes.",
  col=col((128, 72, 58), (48, 108, 56), (104, 168, 70), (58, 80, 176)), acc=dict(kind="berries", n=(10, 12), r=0.1, m=(4, 6), spread=0.2, share=0.2), **BLUE)
M("myrtilles", 2, BLUE_B, "Myrtillier aux baies bleu poudré.",
  col=col((122, 70, 56), (52, 112, 58), (110, 172, 74), (110, 134, 204)), acc=dict(kind="berries", n=(10, 12), r=0.1, m=(4, 6), spread=0.2, share=0.2),
  **dict(BLUE, stems=(10, 12)))
M("myrtilles", 3, BLUE_B, "Myrtillier sombre, baies presque noires.",
  col=col((120, 66, 54), (44, 100, 54), (98, 160, 68), (46, 52, 130)), acc=dict(kind="berries", n=(10, 12), r=0.1, m=(4, 6), spread=0.2, share=0.2),
  **dict(BLUE, lean=(14, 40), L=(1.5, 2.0)))


# ------------------------------------------------------------------------------------------ export / rendu


def make(m):
    B0 = build(m["name"], m["spec"], 0, FILL)
    t0 = B0.tris()
    B1 = build(m["name"], m["spec"], 1, int(round(t0 * LOD_RATIO)))
    return B0, B1


def sizes(B):
    vs = B.verts()
    xs, ys, zs = [v.x for v in vs], [v.y for v in vs], [v.z for v in vs]
    return [round(max(xs) - min(xs), 2), round(max(ys) - min(ys), 2), round(max(zs), 2)], round(min(zs), 2)


def render_sheet(path, items, cols, res, samples=24):
    import bpy
    ext = []
    for parts, _ in items:
        vs = [v.co for p in parts.values() for v in p.bm.verts]
        ext.append((max(math.hypot(q.x, q.y) for q in vs), max(q.z for q in vs)))
    spacing = max(e[0] for e in ext) * 2.0 + 0.5
    hmax = max(e[1] for e in ext)
    rstep = max(spacing * 0.85, hmax * 1.2)
    reset()
    scene = bpy.context.scene
    rows = math.ceil(len(items) / cols)
    for i, (parts, name) in enumerate(items):
        r, c = divmod(i, cols)
        instantiate(parts, name, ((c - (cols - 1) / 2) * spacing, ((rows - 1) / 2 - r) * rstep, 0))
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 8 if "--fast" in sys.argv else samples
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
    cam.data.ortho_scale = max(width * 1.03, depth * 1.08 * ratio)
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
    out = opt(a, "--out", OUT)
    os.makedirs(out, exist_ok=True)
    os.makedirs(os.path.dirname(prev), exist_ok=True)
    entries, items, bad = [], [], []
    for m in MODELS:
        if only and m["type"] not in only and m["name"] not in only:
            continue
        T0, T1 = make(m)
        tr0 = {k: p.tris() for k, p in T0.parts.items() if not p.empty()}
        tr1 = {k: p.tris() for k, p in T1.parts.items() if not p.empty()}
        t0, t1 = sum(tr0.values()), sum(tr1.values())
        size, foot = sizes(T0)
        if t0 > BUDGET or t1 > 0.34 * t0 or not (2.0 <= size[2] <= 6.2):
            bad.append(f"{m['name']} : {t0} tris, LOD1 {t1}, hauteur {size[2]}")
        cols = {k: list(m["spec"]["col"][k]) for k in tr0}
        for T, suffix in ((T0, ""), (T1, "_LOD1")):
            reset()
            instantiate(T.parts, m["name"] + suffix)
            export_glb(os.path.join(out, m["name"] + suffix + ".glb"))
        entries.append({"nom": m["name"], "fichier": m["name"] + ".glb", "lod_fichier": m["name"] + "_LOD1.glb",
                        "triangles": {"total": t0, **tr0}, "triangles_lod1": {"total": t1, **tr1}, "taille": size,
                        "couleurs_defaut": cols, "biomes": m["biomes"], "notes": m["notes"]})
        print(f"{m['name']:28s} {t0:5d} tris (LOD1 {t1:4d} = {t1 / t0:4.0%})  taille={size}  pied={foot}  {tr0}")
        items.append((build(m["name"], m["spec"], 0, FILL).parts, m["name"].replace("BuissonC_", "")))
    if not entries:
        print("aucun modèle")
        return
    mpath = os.path.join(out, "manifeste.json")
    data = {}
    if os.path.exists(mpath):
        with open(mpath, encoding="utf-8") as f:
            data = json.load(f)
    old = {e["nom"]: e for e in data.get("modeles", [])}
    for e in entries:
        old[e["nom"]] = e
    order = [m["name"] for m in MODELS]
    data.update({
        "version": 1, "domaine": "buissons_c",
        "unite": "1 unité = 1 stud, base à z = 0, Z haut dans Blender (GLB : Y haut)",
        "pieces": {"Trunk": "tiges, rameaux, épines, tiges mortes (couleur de bois)", "Foliage_A": "feuilles sombres (dessous, intérieur)",
                   "Foliage_B": "feuilles claires (dessus, extérieur)", "Accent": "fleurs et baies"},
        "modeles": [old[n] for n in order if n in old],
    })
    with open(mpath, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    tot = [e["triangles"]["total"] for e in entries]
    print(f"== {len(entries)} modèles, triangles min {min(tot)} max {max(tot)}")
    if bad:
        print("ATTENTION : " + "; ".join(bad))
    if not no_render:
        render_sheet(prev, items, int(opt(a, "--cols", 8)), (int(opt(a, "--w", 1600)), int(opt(a, "--h", 900))))
        print("aperçu", prev)
    assert not bad, "contrôles échoués"


if __name__ == "__main__":
    main()
