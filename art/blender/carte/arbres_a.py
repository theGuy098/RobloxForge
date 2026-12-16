"""Arbres feuillus tempérés et fruitiers, lot A de la refonte de la carte (Blender 5.3, bpy).

Usage :
    bash tools/blender_run.sh art/blender/carte/arbres_a.py -- --fast
    bash tools/blender_run.sh art/blender/carte/arbres_a.py -- --only noyer,orme --no-render
Options : --only a,b  --no-render  --fast  --png <chemin>  (aperçu ailleurs que dans art/preview/carte)

6 espèces x 3 graines = 18 modèles, nouvelles par rapport à art/export/arbres (chêne, hêtre, bouleau, érables,
pommier, cerisier, tilleul, saule... déjà pris). Réutilise trees.py comme bibliothèque (non modifié) : Part, Tree, grow,
tube, sample, add_roots, instantiate, export_glb, render_grid. Ajoute : feuilles individuelles à contour (lobées, érable,
composées, lancéolées) posées en grappes, rameaux visibles dans l'amas, nœuds et crêtes d'écorce en relief, accents.

Pièces : Trunk, Foliage_A (sombre), Foliage_B (clair), Accent (fleurs, noix, samares, chandelles, champignons).
1 unité = 1 stud, Z haut, pied à z = 0 (racines enfoncées sous le sol). LOD1 : même squelette, ~30 % des triangles.
"""
import json
import math
import os
import random
import sys
import time

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.dirname(HERE)
REPO = os.path.dirname(os.path.dirname(BLENDER_DIR))
sys.path.insert(0, BLENDER_DIR)
import trees as TR  # noqa: E402
from common import reset  # noqa: E402
from trees import (CORE_TRIS, UP, Part, Tree, add_roots, ellipsoid_area, export_glb, frame, grow,  # noqa: E402,F401
                   instantiate, lobe_core, pick, rot_about, sample, tube)

OUT = os.path.join(REPO, "art", "export", "carte", "arbres_a")
PREVIEW = os.path.join(REPO, "art", "preview", "carte", "arbres_a.png")
TAU = math.tau
LOD_RATIO = 0.30
MAX_PART, MAX_MODEL = 10000, 20000

# ----------------------------------------------------------------------------------------------
# Feuilles : contours 2D triangulés une fois (ear clipping), instanciés ensuite en 3D
# ----------------------------------------------------------------------------------------------


def _cross(o, a, b):
    return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])


def _in_tri(p, a, b, c):
    return _cross(a, b, p) >= -1e-9 and _cross(b, c, p) >= -1e-9 and _cross(c, a, p) >= -1e-9


def ear_clip(pts):
    """Triangulation d'un polygone simple anti-horaire (liste de (x, y, z)) -> liste d'indices."""
    idx, res, guard = list(range(len(pts))), [], 0
    while len(idx) > 3 and guard < 400:
        guard += 1
        for i in range(len(idx)):
            a, b, c = idx[i - 1], idx[i], idx[(i + 1) % len(idx)]
            if _cross(pts[a], pts[b], pts[c]) <= 1e-9:
                continue
            if any(_in_tri(pts[j], pts[a], pts[b], pts[c]) for j in idx if j not in (a, b, c)):
                continue
            res.append((a, b, c))
            idx.pop(i)
            break
    res.append(tuple(idx))
    return res


def _area(pts):
    return abs(sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts)))) / 2


def _leaflet(base, ang, length, width):
    d = (math.sin(ang), math.cos(ang))
    q = (-d[1], d[0])
    b = (base[0], base[1], 0.0)
    pts = [b, (base[0] + d[0] * length * 0.42 + q[0] * width, base[1] + d[1] * length * 0.42 + q[1] * width, 0.04),
           (base[0] + d[0] * length, base[1] + d[1] * length, 0.0),
           (base[0] + d[0] * length * 0.42 - q[0] * width, base[1] + d[1] * length * 0.42 - q[1] * width, 0.04)]
    if _area_signed(pts) < 0:
        pts.reverse()
    return pts


def _area_signed(pts):
    return sum(pts[i][0] * pts[(i + 1) % len(pts)][1] - pts[(i + 1) % len(pts)][0] * pts[i][1] for i in range(len(pts))) / 2


# x droite, y vers la pointe, z = creux de la feuille (cuvette légère)
_OUTLINES = {
    "oval": [(0, -0.5, 0), (0.5, 0.1, 0.05), (0, 1.0, 0), (-0.5, 0.1, 0.05)],
    "lance": [(0, -0.5, 0), (0.24, 0.45, 0.03), (0, 1.7, 0), (-0.24, 0.45, 0.03)],
    "lobed": [(0, -0.5, 0), (0.62, 0.0, 0.07), (0.26, 0.32, 0.02), (0, 1.0, 0), (-0.26, 0.32, 0.02), (-0.62, 0.0, 0.07)],
    "serr": [(0, -0.5, 0), (0.5, -0.05, 0.06), (0.36, 0.38, 0.03), (0.1, 0.55, 0.0), (0, 1.0, 0), (-0.3, 0.42, 0.02), (-0.5, -0.05, 0.06)],
    "maple": [(0, -0.45, 0), (0.55, -0.12, 0.08), (0.26, 0.1, 0.02), (0.64, 0.52, 0.07), (0.2, 0.4, 0.02), (0, 1.05, 0.0),
              (-0.2, 0.4, 0.02), (-0.64, 0.52, 0.07), (-0.26, 0.1, 0.02), (-0.55, -0.12, 0.08)],
    "flower": [(math.sin(k / 10 * TAU) * (1.0 if k % 2 == 0 else 0.5), math.cos(k / 10 * TAU) * (1.0 if k % 2 == 0 else 0.5), 0.0)
               for k in range(9, -1, -1)],
}
LEAF = {}  # nom -> (liste de (contour, triangles), triangles par feuille, aire unitaire)
for _k, _o in _OUTLINES.items():
    LEAF[_k] = ([(_o, ear_clip(_o))], len(_o) - 2, _area(_o))
_pin = [_leaflet((0, 0.0), 0.95, 0.85, 0.3), _leaflet((0, 0.0), -0.95, 0.85, 0.3),
        _leaflet((0, 0.42), 0.95, 0.9, 0.3), _leaflet((0, 0.42), -0.95, 0.9, 0.3),
        _leaflet((0, 0.84), 0.0, 1.0, 0.3)]
LEAF["pinnate"] = ([(p, ear_clip(p)) for p in _pin], 2 * len(_pin), sum(_area(p) for p in _pin) * 0.9)


def put_shape(part, rng, kind, p, n, s, tilt_max=0.55):
    """Pose un contour (feuille, fleur) en p, normale ~n, échelle s ; renvoie la normale finale."""
    shapes = LEAF[kind][0]
    u, v = frame(n)
    a = rng.uniform(0, TAU)
    u, v = u * math.cos(a) + v * math.sin(a), v * math.cos(a) - u * math.sin(a)
    t = rng.uniform(-tilt_max, tilt_max)
    nn = n.normalized()
    v, nn = v * math.cos(t) - nn * math.sin(t), nn * math.cos(t) + v * math.sin(t)
    for outline, tris in shapes:
        vs = [part.v(p + u * (x * s) + v * (y * s) + nn * (z * s)) for x, y, z in outline]
        for a_, b_, c_ in tris:
            part.face((vs[a_], vs[b_], vs[c_]))
    return nn


# ----------------------------------------------------------------------------------------------
# Détails d'écorce, racines, accents
# ----------------------------------------------------------------------------------------------


def bump(part, p, out, size):
    """Nœud d'écorce en relief : petite pyramide à 5 côtés (5 triangles)."""
    u, v = frame(out)
    ring = [part.v(p + (u * math.cos(k / 5 * TAU) + v * math.sin(k / 5 * TAU)) * size - out * size * 0.25) for k in range(5)]
    apex = part.v(p + out * size * 0.85)
    for k in range(5):
        part.face((ring[k], ring[(k + 1) % 5], apex))


def octa(part, p, s):
    pts = [p + Vector((s, 0, 0)), p + Vector((-s, 0, 0)), p + Vector((0, s, 0)), p + Vector((0, -s, 0)), p + Vector((0, 0, s * 1.1)),
           p + Vector((0, 0, -s * 1.1))]
    vs = [part.v(q) for q in pts]
    for f in ((0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)):
        part.face([vs[i] for i in f])


def cone(part, p, up, r, h, sides=6):
    u, v = frame(up)
    ring = [part.v(p + (u * math.cos(k / sides * TAU) + v * math.sin(k / sides * TAU)) * r) for k in range(sides)]
    apex = part.v(p + up * h)
    for k in range(sides):
        part.face((ring[k], ring[(k + 1) % sides], apex))


def bracket(part, p, out, s):
    """Champignon-console : demi-disque épais (double face) planté sur le tronc."""
    u, v = frame(out)
    pts = [part.v(p - out * 0.05)] + [part.v(p + (u * math.sin(a) * s) + out * math.cos(a) * s * 0.8) for a in (-1.4, -0.7, 0, 0.7, 1.4)]
    for k in range(1, 5):
        part.face((pts[0], pts[k], pts[k + 1]), True)


def bark_details(T):
    """Crêtes longitudinales et nœuds d'écorce (relief du tronc), seulement en modèle complet."""
    if T.lod or not T.barks:
        return
    s, det, tr = T.spec, T.det, T.parts["Trunk"]
    tot_len = sum(len(b[0]) * b[2] for b in T.barks)
    nr, nk = s.get("ridges", 10), s.get("knots", 12)
    for pts, radii, wgt in T.barks:
        share = len(pts) * wgt / tot_len
        for _ in range(round(nr * share)):
            t0 = det.uniform(0.08, 0.62)
            seg = [sample(pts, radii, t0 + k * 0.1) for k in range(4)]
            ang = det.uniform(0, TAU)
            q, rr = [], []
            for p, tan, r in seg:
                side = (Vector((1, 0, 0)) - tan * tan.x).normalized()
                q.append(p + rot_about(side, tan, ang) * r * 0.97)
                rr.append(r * 0.13)
            rr[0], rr[-1] = rr[0] * 0.5, rr[-1] * 0.45
            tube(tr, q, rr, 3)
        for _ in range(round(nk * share)):
            p, tan, r = sample(pts, radii, det.uniform(0.05, 0.85))
            side = (Vector((1, 0, 0)) - tan * tan.x).normalized()
            out = rot_about(side, tan, det.uniform(0, TAU))
            bump(tr, p + out * r * 0.97, out, r * det.uniform(0.16, 0.3))


def add_accent(T):
    acc = T.spec.get("accent")
    if not acc or not T.lobes:
        if acc and acc["kind"] == "champi":
            pass
        else:
            return
    det, part = T.det, T.parts["Accent"]
    kind, n = acc["kind"], pick(det, acc["n"])
    if T.lod:
        n = max(2, int(n * 0.45))
    size = acc.get("size", 0.5)
    if kind == "champi":
        for pts, radii, _ in T.barks[:1]:
            for _ in range(n):
                p, tan, r = sample(pts, radii, det.uniform(0.1, 0.7))
                out = rot_about((Vector((1, 0, 0)) - tan * tan.x).normalized(), tan, det.uniform(0, TAU))
                bracket(part, p + out * r * 0.95, out, size * det.uniform(0.7, 1.3))
        return
    for i in range(n):
        c, rx, ry, rz = T.lobes[det.randrange(len(T.lobes))] if kind != "candle" else max(T.lobes, key=lambda L: L[0].z + det.random() * 9)
        if kind == "candle":
            d = Vector((det.gauss(0, 0.45), det.gauss(0, 0.45), 1)).normalized()
        elif kind in ("noix", "samare"):
            d = Vector((det.gauss(0, 1), det.gauss(0, 1), det.gauss(0, 0.5) - 0.55)).normalized()
        else:
            d = Vector((det.gauss(0, 1), det.gauss(0, 1), det.gauss(0, 0.7))).normalized()
        p = c + Vector((d.x * rx, d.y * ry, d.z * rz)) * (1.18 if kind == "fleur" else 1.03)
        nrm = Vector((d.x / rx, d.y / ry, d.z / rz)).normalized()
        if kind == "fleur":
            put_shape(part, det, "oval" if T.lod else "flower", p, nrm, size * det.uniform(0.8, 1.2), 0.3)
        elif kind == "noix":
            octa(part, p, size * det.uniform(0.85, 1.15))
        elif kind == "samare":
            for _ in range(2 if not T.lod else 1):
                put_shape(part, det, "lance", p + Vector((det.gauss(0, 0.25), det.gauss(0, 0.25), -det.random() * 0.3)), Vector((0, 0, 1)),
                          size * det.uniform(0.7, 1.1), 0.6)
        elif kind == "candle":
            cone(part, p - UP * 0.3, UP, size * 0.3, size * det.uniform(1.0, 1.6), 5 if not T.lod else 4)


def accent_cost(T):
    return T.parts["Accent"].tris()


# ----------------------------------------------------------------------------------------------
# Feuillage : cœurs + grappes de feuilles + rameaux dans l'amas
# ----------------------------------------------------------------------------------------------


def fill_leaves(T):
    s, det = T.spec, T.det
    A, B, tr = T.parts["Foliage_A"], T.parts["Foliage_B"], T.parts["Trunk"]
    kind = s.get("leaf", "oval")
    if T.lod and kind != "lance":
        kind = "oval"
    ltris, larea = LEAF[kind][1], LEAF[kind][2]
    lobes = T.lobes
    cover = s.get("cover", 1.6)
    ntw = 0 if T.lod else s.get("ntw", 3)
    twig_cost = 15 * ntw * len(lobes)
    left = T.budget - T.tris() - len(lobes) * CORE_TRIS - twig_cost - 30
    areas = [ellipsoid_area(rx, ry, rz) for _, rx, ry, rz in lobes]
    tot = sum(areas)
    smax_abs = s.get("leaf_max", 1.6)
    for (c, rx, ry, rz), ar in zip(lobes, areas):
        n = max(5, int(left / ltris * ar / tot))
        r = (rx + ry) / 2
        sz = math.sqrt(cover * ar / (n * larea))
        sz = max(r * 0.16, min(sz, r * 0.8, smax_abs * (1.5 if T.lod else 1.0)))
        lobe_core(A, det, c, rx * 0.6, ry * 0.6, rz * 0.6)
        placed, group = 0, 0
        while placed < n:
            d = Vector((det.gauss(0, 1), det.gauss(0, 1), det.gauss(0, 1))).normalized()
            if d.z < -0.3 and det.random() < 0.35:
                d.z = -d.z
            g = det.choice((2, 3, 3, 4)) if not T.lod else 1  # grappes : quelques feuilles voisines autour d'une direction
            for _ in range(g):
                if placed >= n:
                    break
                dd = (d + Vector((det.gauss(0, 0.22), det.gauss(0, 0.22), det.gauss(0, 0.22)))).normalized() if g > 1 else d
                k = det.uniform(0.9, 1.1)
                p = c + Vector((dd.x * rx, dd.y * ry, dd.z * rz)) * k
                nrm = Vector((dd.x / rx, dd.y / ry, dd.z / rz)).normalized()
                lit = (nrm.z > 0.12 or det.random() < 0.12) and det.random() < 0.92
                put_shape(B if lit else A, det, kind, p, nrm, sz * det.uniform(0.82, 1.18))
                placed += 1
        for _ in range(ntw):  # rameaux fins visibles entre les feuilles
            dd = Vector((det.gauss(0, 1), det.gauss(0, 1), det.gauss(0, 0.8))).normalized()
            e = c + Vector((dd.x * rx, dd.y * ry, dd.z * rz)) * 1.0
            st = c + Vector((det.gauss(0, 0.2) * rx, det.gauss(0, 0.2) * ry, 0))
            m = st.lerp(e, 0.5) + Vector((0, 0, 0.1 * r))
            w = max(0.07, r * 0.035)
            tube(tr, [st, m, e], [w, w * 0.75, w * 0.4], 3)


# ----------------------------------------------------------------------------------------------
# Squelette : tronc (fourche éventuelle), charpentières, rameaux, brindilles -> amas
# ----------------------------------------------------------------------------------------------


def flared(radii, flare):
    n = len(radii)
    return [r * (1 + flare * max(0.0, 1 - (i / (n - 1)) / 0.26) ** 2) for i, r in enumerate(radii)]


def build_crown(T):
    s, rng, tr = T.spec, T.rng, T.parts["Trunk"]
    det, lod = T.det, T.lod
    H, R = T.p("H"), T.p("R")
    lean, wig, flare = s.get("lean", 0.1), s.get("wig", 0.09), s.get("flare", 1.0)
    d0 = Vector((rng.uniform(-1, 1) * lean, rng.uniform(-1, 1) * lean, 1))
    fork = rng.random() < s.get("fork_p", 0)
    sd_t, sd_b = (7, 5) if not lod else (4, 3)
    spines = []
    if fork:
        fh = T.p("fork_h", (0.3, 0.4))
        pts, radii = grow(rng, (0, 0, -0.6), d0, H * fh + 0.6, R, R * 0.8, 9, 0.05, wig)
        n_lead = T.p("leaders", (2, 3))
        a0 = rng.uniform(0, TAU)
        base = pts[-1]
        le = s.get("lead_e", (24, 44))
        for k in range(n_lead):
            az = a0 + k * TAU / n_lead + rng.uniform(-0.35, 0.35)
            e = math.radians(rng.uniform(*le))
            d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
            L = H * (1 - fh) * rng.uniform(1.0, 1.25)
            lp, lr = grow(rng, base, d, L, R * rng.uniform(0.62, 0.78), R * 0.2, 6, s.get("lead_trop", 0.11), wig * 1.2)
            spines.append((lp, lr, s.get("lt0", 0.22)))
            tube(tr, lp, lr, sd_t)
            T.barks.append((lp, lr, 0.6))
        tube(tr, pts, flared(radii, flare), 9 if not lod else 6, tip=False)
        T.barks.append((pts, radii, 1.2))
    else:
        pts, radii = grow(rng, (0, 0, -0.6), d0, H + 0.6, R, R * s.get("taper", 0.45), 12, 0.05, wig)
        tube(tr, pts, flared(radii, flare), 9 if not lod else 6)
        T.barks.append((pts, radii, 1.0))
        spines.append((pts, radii, T.p("start", (0.35, 0.5))))
    T.trunk_data = T.barks[-1][:2] if not fork else (pts, radii)
    add_roots(T, R, s.get("roots", 5), s.get("root_mul", 0.5), s.get("root_reach", (1.1, 1.8)), s.get("root_z", (1.2, 1.9)), 5 if not lod else 4)
    if not lod:  # petites racines secondaires en relief
        a0 = det.uniform(0, TAU)
        for k in range(s.get("roots", 5)):
            a = a0 + (k + 0.5) * TAU / s.get("roots", 5)
            d = Vector((math.cos(a), math.sin(a), 0))
            tube(tr, [d * R * 0.6 + Vector((0, 0, R * 0.9)), d * R * 1.5 + Vector((0, 0, R * 0.25)), d * R * 2.1 + Vector((0, 0, -0.4))],
                 [R * 0.2, R * 0.12, R * 0.05], 4)

    nb_total, reach = T.p("nb"), T.p("reach")
    elev_top, elev_bot = s.get("elev", (40, 75))
    prof = s.get("profile", "round")
    lobe = T.p("lobe", (4, 5)) * TR.LOBE_K
    squash, btrop = s.get("squash", 0.65), s.get("btrop", 0.04)
    tips = []
    az = rng.uniform(0, TAU)
    for sp, sr, start in spines:
        nb = max(2, round(nb_total / len(spines))) if len(spines) > 1 else nb_total
        for k in range(nb):
            t0 = start if len(spines) == 1 else s.get("lt0", 0.22)
            tn = (k + rng.uniform(0.0, 0.7)) / nb
            t = t0 + (0.96 - t0) * tn
            pos, tan, rad = sample(sp, sr, t)
            az += 2.4 + rng.uniform(-0.5, 0.5)
            e = math.radians(elev_bot + (elev_top - elev_bot) * tn + rng.uniform(-8, 8))
            d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
            if prof == "cone":
                f = 1.05 - 0.6 * tn
            elif prof == "round":
                f = 0.62 + 0.55 * math.sin(math.pi * (0.1 + 0.85 * tn))
            elif prof == "vase":
                f = 0.5 + 0.7 * tn
            elif prof == "oval":
                f = 0.6 + 0.5 * math.sin(math.pi * (0.05 + 0.9 * tn))
            else:
                f = 1.0
            L = reach * f * rng.uniform(0.85, 1.12)
            r0 = max(rad * 0.62, 0.12)
            bp, br = grow(rng, pos, d, L, r0, r0 * 0.2, 5, btrop, 0.1)
            tube(tr, bp, br, sd_b)
            lr = lobe * rng.uniform(0.85, 1.15) * min(1.15, 0.7 + 0.45 * L / reach)
            tips.append((bp[-1], lr, d))
            for _ in range(pick(rng, s.get("nsub", (1, 2)))):
                u = rng.uniform(0.38, 0.85)
                p2, t2, r2 = sample(bp, br, u)
                ax = rot_about(t2.orthogonal().normalized(), t2, rng.uniform(0, TAU))
                d2 = (rot_about(t2, ax, math.radians(rng.uniform(32, 58) * rng.choice((-1, 1)))) + Vector((0, 0, 0.22))).normalized()
                L2 = L * T.p("sublen", (0.42, 0.6))
                sp2, sr2 = grow(rng, p2, d2, L2, r2 * 0.66, r2 * 0.16, 3, btrop, 0.1)
                tube(tr, sp2, sr2, 3 if lod else 4)
                tips.append((sp2[-1], lr * 0.82, d2))
                if not lod:  # ordre 3 : brindille (visible sur les bords de l'amas)
                    q, tq, rq = sample(sp2, sr2, det.uniform(0.4, 0.8))
                    ax3 = rot_about(tq.orthogonal().normalized(), tq, det.uniform(0, TAU))
                    d3 = (rot_about(tq, ax3, math.radians(det.uniform(30, 55))) + Vector((0, 0, 0.2))).normalized()
                    sp3, sr3 = grow(det, q, d3, L2 * 0.55, max(rq * 0.6, 0.06), 0.04, 2, 0.04, 0.1)
                    tube(tr, sp3, sr3, 3)
            if rng.random() < s.get("fill", 0.4):
                p3, _, _ = sample(bp, br, 0.55)
                tips.append((p3, lr * 0.7, d))
        tips.append((sp[-1], lobe * rng.uniform(0.9, 1.1), UP))
    for p, lr, d in tips:
        c = p + UP * lr * squash * 0.25
        T.lobes.append((c, lr, lr * rng.uniform(0.92, 1.08), lr * squash))
    if rng.random() < s.get("core", 0.0) and tips:
        cx = sum((p for p, _, _ in tips), Vector()) / len(tips)
        T.lobes.append((cx + Vector((0, 0, -lobe * 0.2)), lobe * 1.05, lobe * 1.05, lobe * squash * 1.1))


def build_pollard(T):
    """Saule têtard : tronc court et renflé, tête couronnée de rejets droits (balai)."""
    s, rng, tr = T.spec, T.rng, T.parts["Trunk"]
    det, lod = T.det, T.lod
    H, R = T.p("H"), T.p("R")
    lean = s.get("lean", 0.12)
    d0 = Vector((rng.uniform(-1, 1) * lean, rng.uniform(-1, 1) * lean, 1))
    pts, _ = grow(rng, (0, 0, -0.6), d0, H + 0.6, R, R, 9, 0.0, 0.05)
    prof = [1.0, 0.92, 0.86, 0.83, 0.85, 0.92, 1.05, 1.22, 1.3, 0.9]
    radii = flared([R * p for p in prof], s.get("flare", 1.0))
    tube(tr, pts, radii, 10 if not lod else 6)
    T.barks.append((pts, [R * p for p in prof], 1.0))
    T.trunk_data = (pts, [R * p for p in prof])
    add_roots(T, R, s.get("roots", 6), s.get("root_mul", 0.5), s.get("root_reach", (1.1, 1.8)), s.get("root_z", (1.2, 1.9)), 5 if not lod else 4)
    top, rt = pts[-1], R * 1.2
    n = T.p("sprouts")
    a0 = rng.uniform(0, TAU)
    lobe = T.p("lobe", (1.4, 1.8))
    for k in range(n):
        az = a0 + k * TAU / n * 1.0 + rng.uniform(-0.25, 0.25)
        rho = rt * rng.uniform(0.1, 0.9)
        st = top + Vector((math.cos(az) * rho, math.sin(az) * rho, -0.3))
        e = math.radians(14 + 42 * (rho / rt) + rng.uniform(-6, 6))
        d = Vector((math.sin(e) * math.cos(az), math.sin(e) * math.sin(az), math.cos(e)))
        L = T.p("slen")
        sp, sr = grow(rng, st, d, L, 0.34, 0.07, 5, 0.12, 0.07)
        tube(tr, sp, sr, 4 if not lod else 3)
        for t in (0.72, 0.97):
            c, tan, _ = sample(sp, sr, t)
            w = lobe * rng.uniform(0.85, 1.15) * (1.0 if t < 0.9 else 0.85)
            T.lobes.append((c + Vector((0, 0, 0.3)), w, w, w * rng.uniform(1.7, 2.1)))
        if not lod and det.random() < 0.8:  # rejet latéral
            q, tq, rq = sample(sp, sr, det.uniform(0.3, 0.55))
            ax = rot_about(tq.orthogonal().normalized(), tq, det.uniform(0, TAU))
            d2 = (rot_about(tq, ax, math.radians(det.uniform(35, 55))) + Vector((0, 0, 0.3))).normalized()
            sp2, sr2 = grow(det, q, d2, L * 0.4, 0.14, 0.04, 3, 0.1, 0.08)
            tube(tr, sp2, sr2, 3)


# ----------------------------------------------------------------------------------------------
# Espèces (grammaire de docs/arbres.md section 2 + leaf, cover, ridges, knots, ntw, lead_e, lead_trop)
# ----------------------------------------------------------------------------------------------

SPECIES = {
    "noyer": dict(
        style="broad", var=3, budget=14500, H=(13, 15), R=(1.7, 2.1), flare=1.5, roots=7, root_mul=0.55, root_reach=(1.2, 2.0), lean=0.1,
        wig=0.08, fork_p=0.9, fork_h=(0.28, 0.36), lt0=0.4, leaders=(2, 3), lead_e=(30, 50), nb=(8, 9), start=(0.5, 0.6), elev=(50, 86), reach=(8, 10),
        profile="round", btrop=0.05, nsub=(2, 3), sublen=(0.45, 0.6), lobe=(3.4, 4.0), squash=0.55, fill=0.45, core=0.6,
        leaf="lobed", cover=1.7, ridges=14, knots=16, ntw=3, trunk=(116, 88, 62), a=(30, 84, 30), b=(110, 182, 50),
        accent=dict(kind="noix", n=(12, 18), rgb=(126, 138, 52), size=0.4),
        biomes=["bocage_agricole", "foret_feuillus", "prairie_vallonnee"],
        notes="Dôme large sur tronc court et trapu, fourche basse en V, écorce sillonnée, noix vertes en Accent."),
    "orme": dict(
        style="broad", var=3, budget=14000, H=(18, 21), R=(1.3, 1.6), flare=1.1, roots=6, lean=0.12, wig=0.09, fork_p=1.0, fork_h=(0.36, 0.46),
        leaders=(3, 3), lead_e=(18, 34), lead_trop=0.1, lt0=0.3, nb=(15, 16), start=(0.3, 0.4), elev=(80, 20), reach=(8.5, 10.5), profile="vase", btrop=-0.05,
        nsub=(1, 2), sublen=(0.42, 0.58), lobe=(3.6, 4.1), squash=0.55, fill=0.3, core=0.3, leaf="serr", cover=2.0, ridges=16, knots=14, ntw=2,
        trunk=(128, 98, 70), a=(44, 104, 28), b=(140, 192, 48),
        biomes=["vallee_fluviale", "foret_feuillus", "bocage_agricole"],
        notes="Silhouette en vase : tronc qui se divise haut en trois maîtres-brins dressés, couronne large en parasol aux bords retombants."),
    "frene": dict(
        style="broad", var=3, budget=14800, H=(20, 24), R=(1.1, 1.35), flare=0.9, roots=5, lean=0.05, wig=0.05, fork_p=0.0, nb=(11, 13),
        start=(0.3, 0.38), elev=(28, 68), reach=(5.5, 7.5), profile="oval", btrop=0.07, nsub=(1, 2), sublen=(0.45, 0.6), lobe=(2.9, 3.4),
        squash=0.6, fill=0.35, core=0.5, leaf="pinnate", cover=1.5, leaf_max=1.35, ridges=18, knots=16, ntw=2,
        trunk=(156, 146, 130), a=(76, 134, 54), b=(150, 196, 72),
        accent=dict(kind="samare", n=(16, 24), rgb=(214, 196, 120), size=0.7),
        biomes=["foret_feuillus", "vallee_fluviale", "falaises_calcaires"],
        notes="Haut tronc droit clair à crêtes en losanges, houppier ovale et aéré à feuilles composées, grappes de samares en Accent."),
    "marronnier": dict(
        style="broad", var=3, budget=13600, H=(15, 18), R=(1.5, 1.8), flare=1.0, roots=6, lean=0.04, wig=0.05, fork_p=0.1, fork_h=(0.3, 0.4),
        nb=(11, 13), start=(0.3, 0.36), elev=(46, 84), reach=(6.5, 8.5), profile="cone", btrop=0.05, nsub=(1, 2), sublen=(0.45, 0.6),
        lobe=(3.3, 3.9), squash=0.42, fill=0.2, core=0.3, leaf="maple", cover=1.55, leaf_max=1.9, ridges=12, knots=14, ntw=3,
        trunk=(112, 86, 64), a=(24, 98, 38), b=(70, 164, 48),
        accent=dict(kind="candle", n=(22, 30), rgb=(250, 238, 236), size=1.7),
        biomes=["prairie_vallonnee", "bocage_agricole", "foret_feuillus"],
        notes="Pyramide d'étages plats à grandes feuilles palmées, chandelles de fleurs blanches en Accent."),
    "poirier_fleurs": dict(
        style="broad", var=3, budget=12000, H=(7.5, 9.5), R=(0.9, 1.1), flare=1.1, roots=5, lean=0.2, wig=0.1, fork_p=0.6, fork_h=(0.3, 0.4),
        leaders=(2, 3), lead_e=(20, 36), nb=(6, 7), start=(0.4, 0.5), elev=(26, 64), reach=(3.6, 4.6), profile="oval", btrop=0.06,
        nsub=(2, 3), sublen=(0.45, 0.6), lobe=(2.3, 2.8), squash=0.8, fill=0.5, core=0.6, leaf="oval", cover=1.5, leaf_max=0.9, ridges=10, knots=10,
        ntw=3, trunk=(90, 66, 54), a=(88, 142, 62), b=(156, 204, 94),
        accent=dict(kind="fleur", n=(110, 140), rgb=(255, 246, 250), size=0.95),
        biomes=["bocage_agricole", "prairie_vallonnee", "bois_feerique"],
        notes="Petit arbre fruitier ovale et dressé, tronc sombre noueux, couvert de fleurs blanches à cinq pétales en Accent."),
    "saule_tetard": dict(
        style="pollard", var=3, budget=13200, H=(5.0, 6.2), R=(1.6, 1.9), flare=1.0, roots=6, root_mul=0.34, root_reach=(0.9, 1.4), lean=0.12,
        sprouts=(17, 21), slen=(8.0, 11.0), lobe=(1.25, 1.55), leaf="lance", cover=1.5, leaf_max=1.0, ridges=18, knots=14, ntw=2,
        trunk=(108, 92, 70), a=(100, 140, 62), b=(172, 202, 96),
        accent=dict(kind="champi", n=(10, 16), rgb=(232, 212, 168), size=0.55),
        biomes=["vallee_fluviale", "marais_tempere", "bocage_agricole"],
        notes="Têtard : tronc court, très épais et creusé, tête en boule d'où jaillit un balai de rejets droits à feuilles lancéolées, champignons-consoles en Accent."),
}


def build(sid, seed, lod=False, budget=None):
    spec = SPECIES[sid]
    T = Tree(sid, spec, seed)
    T.budget = budget or spec["budget"]
    T.det = random.Random(f"{sid}-{seed}-det")
    T.lod = lod
    T.barks = []
    T.trunk_data = None
    (build_pollard if spec["style"] == "pollard" else build_crown)(T)
    bark_details(T)
    add_accent(T)
    fill_leaves(T)
    return T


# ----------------------------------------------------------------------------------------------


def extents(parts):
    vs = [v.co for p in parts.values() for v in p.bm.verts]
    xs, ys, zs = [q.x for q in vs], [q.y for q in vs], [q.z for q in vs]
    return [round(max(xs) - min(xs), 2), round(max(ys) - min(ys), 2), round(max(zs), 2)]


def render_sheet(path, items, cols, res=(1600, 900), samples=20, elev=11):
    """Planche de contact orthographique : une rangée par variante, dalle grise sous chaque rangée, ciel bleu."""
    pmax = lambda f: max(f(v.co) for parts, _ in items for p in parts.values() for v in p.bm.verts)  # noqa: E731
    diam = 2 * pmax(lambda c: math.hypot(c.x, c.y))
    hgt = pmax(lambda c: c.z)
    n = len(items)
    rows = math.ceil(n / cols)
    cw, ch = diam * 0.82 + 1.5, hgt * 1.08
    if "--fast" in sys.argv:
        samples, res = 6, (1100, 620)
    reset()
    scene = bpy.context.scene
    for i, (parts, name) in enumerate(items):
        r, c = divmod(i, cols)
        x = (c - (cols - 1) / 2) * cw
        z = (rows - 1 - r) * ch
        instantiate(parts, name, (x, 0, z))
    for r in range(rows):
        z = (rows - 1 - r) * ch
        slab = bpy.data.meshes.new("dalle")
        w = cols * cw / 2 + 2
        slab.from_pydata([(-w, -9, z - 0.8), (w, -9, z - 0.8), (w, 9, z - 0.8), (-w, 9, z - 0.8), (-w, -9, z), (w, -9, z), (w, 9, z), (-w, 9, z)], [],
                         [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5)])
        slab.materials.append(TR.make_material("dalle", (118, 114, 106)))
        scene.collection.objects.link(bpy.data.objects.new("dalle", slab))
    scene.render.engine = "CYCLES"
    scene.view_settings.view_transform = "Standard"
    scene.cycles.samples = samples
    scene.cycles.device = "CPU"
    scene.render.resolution_x, scene.render.resolution_y = res
    world = bpy.data.worlds.new("ciel")
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.2, 0.5, 0.95, 1)
    bg.inputs["Strength"].default_value = 1.1
    scene.world = world
    sun = bpy.data.objects.new("soleil", bpy.data.lights.new("soleil", "SUN"))
    sun.data.energy = 3.0
    sun.data.angle = 0.1
    sun.rotation_euler = (math.radians(52), 0, math.radians(35))
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
    cam.data.type = "ORTHO"
    tw, th = cols * cw, rows * ch
    cam.data.ortho_scale = max(tw * 1.02, th * 1.03 * res[0] / res[1])
    el = math.radians(elev)
    target = Vector((0, 0, (rows - 1) * ch / 2 + hgt * 0.5))
    cam.location = target + Vector((0, -math.cos(el), math.sin(el))) * 400
    cam.data.clip_end = 2000
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def opt(name, default=None):
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    return a[a.index(name) + 1] if name in a else default


def main():
    t_start = time.time()
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    only = set(opt("--only").split(",")) if "--only" in a else None
    no_render = "--no-render" in a
    png = opt("--png", PREVIEW)
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(os.path.dirname(png), exist_ok=True)
    modeles, to_render = [], []
    for sid, spec in SPECIES.items():
        if only and sid not in only:
            continue
        for seed in range(1, spec["var"] + 1):
            name = f"Arbre_{sid}_{seed:02d}"
            full = build(sid, seed)
            tris = {k: p.tris() for k, p in full.parts.items() if not p.empty()}
            total = sum(tris.values())
            assert total <= MAX_MODEL and max(tris.values()) <= MAX_PART, f"{name}: {total} {tris}"
            size = extents(full.parts)
            colors = {k: list(p.rgb) for k, p in full.parts.items() if not p.empty()}
            lod = build(sid, seed, True, int(total * LOD_RATIO))
            ltris = {k: p.tris() for k, p in lod.parts.items() if not p.empty()}
            ltot = sum(ltris.values())
            reset()
            instantiate(full.parts, name)
            export_glb(os.path.join(OUT, name + ".glb"))
            reset()
            instantiate(lod.parts, name + "_LOD1")
            export_glb(os.path.join(OUT, name + "_LOD1.glb"))
            modeles.append({
                "nom": name, "fichier": name + ".glb", "lod_fichier": name + "_LOD1.glb", "espece": sid, "graine": seed,
                "triangles": {"total": total, **tris}, "triangles_lod1": {"total": ltot, **ltris}, "taille": size,
                "couleurs_defaut": colors, "biomes": spec["biomes"], "notes": spec["notes"],
            })
            to_render.append((sid, seed))
            print(f"{name:26s} {total:6d} tris (LOD1 {ltot:5d}, {ltot / total:4.0%})  taille={size}  {tris}", flush=True)
    path = os.path.join(OUT, "manifeste.json")
    data = {}
    if os.path.exists(path):
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
    old = [m for m in data.get("modeles", []) if m["nom"] not in {x["nom"] for x in modeles}]
    data.update({"domaine": "arbres_a", "unite": "1 unité = 1 stud, pied en (0,0,0) ; taille = [étendue x, étendue y, hauteur] (axes Blender, Z haut ; GLB : Y haut)",
                 "pieces": {"Trunk": "bois : tronc, branches, racines, nœuds d'écorce", "Foliage_A": "feuillage sombre (dessous, cœurs)",
                            "Foliage_B": "feuillage clair (dessus)", "Accent": "fleurs, noix, samares, chandelles, champignons"}})
    data["modeles"] = sorted(old + modeles, key=lambda m: m["nom"])
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
    print(f"== {len(modeles)} modèles, triangles max {max(m['triangles']['total'] for m in modeles)}, génération {time.time() - t_start:.0f} s", flush=True)
    if no_render:
        return
    items = []
    for sid, seed in to_render:
        items.append((build(sid, seed).parts, f"{sid}_{seed:02d}"))
    render_sheet(png, items, int(opt("--cols", 6 if len(items) > 6 else len(items))), (1600, 900), int(opt("--samples", 20)), float(opt("--elev", 11)))
    print(f"aperçu {png}  durée totale {time.time() - t_start:.0f} s")


if __name__ == "__main__":
    main()
